// theone-voice: offline dictation service for theOne.
// Session D-Bus service org.theone.voice, object /org/theone/voice. Listens to the
// microphone, cuts speech into phrases at pauses and sends each phrase's text as soon
// as Moonshine (via sherpa-onnx) has it. Also downloads, checks and deletes the models.
// Quits after 60 s idle, which frees the model; D-Bus starts it again on the next call.
#include <QCoreApplication>
#include <QCryptographicHash>
#include <QDBusConnection>
#include <QDBusContext>
#include <QDBusMessage>
#include <QDir>
#include <QFile>
#include <QHash>
#include <QNetworkAccessManager>
#include <QNetworkReply>
#include <QProcess>
#include <QStandardPaths>
#include <QThread>
#include <QTimer>
#include <QVariantMap>

#include <pulse/error.h>
#include <pulse/simple.h>

#include <algorithm>
#include <atomic>
#include <cmath>
#include <cstring>
#include <deque>
#include <memory>
#include <string>
#include <vector>

#include "sherpa-onnx/c-api/c-api.h"

namespace {

const int kRate = 16000;
const int kChunk = kRate / 10;              // 100 ms
const int kPreRoll = 2;                     // chunks kept before speech starts
const int kEndSilence = 6;                  // 0.6 s of quiet ends a phrase
const int kMinSpeech = 3;                   // shorter bursts wait to join the next phrase
const int kMinAlone = 2;                    // shortest burst sent when dictation ends
const int kMaxChunks = 200;                 // 20 s: split long speech anyway
const int kNoiseWindow = 50;                // background level = quietest chunk of the last 5 s
const int kStartSilence = 50;               // 5 s to start speaking
const int kStopSilence = 30;                // then 3 s without speech ends dictation
const int kJoinGap = 10;                    // a phrase after less than 1 s of quiet continues the last one
const int kIdleExit = 60 * 1000;
const int kStallTimeout = 30 * 1000;       // a download that sends nothing for this long fails

#ifdef THEONE_VOICE_MODELS_URL
const char *const kBaseUrl = THEONE_VOICE_MODELS_URL;  // test builds only
#else
const char *const kBaseUrl = "https://github.com/imaxeon-anik/theone/releases/download/voice-models/";
#endif

struct ModelInfo {
    const char *lang;
    const char *file;
    qint64 size;
    const char *sha256;
};

const ModelInfo kModels[] = {
    {"en", "moonshine-tiny-en.tar.xz", 27721996,
     "f71fcb098c9926399ddaa66549abb74a77c6c647f9ccff55c2e3d45e5e7939c3"},
};

const char *const kModelFiles[] = {"encoder_model.ort", "decoder_model_merged.ort", "tokens.txt"};

const ModelInfo *findModel(const QString &lang) {
    for (const ModelInfo &m : kModels)
        if (lang == QLatin1String(m.lang))
            return &m;
    return nullptr;
}

QString voiceDir() {
    return QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation)
           + QStringLiteral("/theone-keyboard/voice");
}

QString modelDir(const QString &lang) { return voiceDir() + QLatin1Char('/') + lang; }

bool hasModelFiles(const QString &dir) {
    for (const char *f : kModelFiles)
        if (!QFile::exists(dir + QLatin1Char('/') + QLatin1String(f)))
            return false;
    return true;
}

double rms(const short *s, int n) {
    double sum = 0;
    for (int i = 0; i < n; ++i)
        sum += double(s[i]) * s[i];
    return std::sqrt(sum / n);
}

class Recognizer {
public:
    explicit Recognizer(const std::string &dir) {
        encoder_ = dir + "/encoder_model.ort";
        decoder_ = dir + "/decoder_model_merged.ort";
        tokens_ = dir + "/tokens.txt";
        SherpaOnnxOfflineRecognizerConfig config;
        std::memset(&config, 0, sizeof(config));
        config.feat_config.sample_rate = kRate;
        config.feat_config.feature_dim = 80;
        config.model_config.moonshine.encoder = encoder_.c_str();
        config.model_config.moonshine.merged_decoder = decoder_.c_str();
        config.model_config.tokens = tokens_.c_str();
        config.model_config.num_threads = 2;
        config.model_config.provider = "cpu";
        config.decoding_method = "greedy_search";
        rec_ = SherpaOnnxCreateOfflineRecognizer(&config);
    }
    ~Recognizer() {
        if (rec_)
            SherpaOnnxDestroyOfflineRecognizer(rec_);
    }
    bool ok() const { return rec_ != nullptr; }

    std::string transcribe(const std::vector<float> &samples) {
        const SherpaOnnxOfflineStream *stream = SherpaOnnxCreateOfflineStream(rec_);
        SherpaOnnxAcceptWaveformOffline(stream, kRate, samples.data(), int32_t(samples.size()));
        SherpaOnnxDecodeOfflineStream(rec_, stream);
        const SherpaOnnxOfflineRecognizerResult *r = SherpaOnnxGetOfflineStreamResult(stream);
        std::string text = r && r->text ? r->text : "";
        SherpaOnnxDestroyOfflineRecognizerResult(r);
        SherpaOnnxDestroyOfflineStream(stream);
        return text;
    }

private:
    std::string encoder_, decoder_, tokens_;
    const SherpaOnnxOfflineRecognizer *rec_ = nullptr;
};

// The phone's microphone is very quiet: each phrase is scaled so its peak reaches 0.6.
std::vector<float> normalise(const std::vector<short> &pcm) {
    int peak = 1;
    for (short s : pcm)
        peak = std::max(peak, std::abs(int(s)));
    const float gain = 0.6f / peak;
    std::vector<float> out(pcm.size());
    for (size_t i = 0; i < pcm.size(); ++i)
        out[i] = pcm[i] * gain;
    return out;
}

}  // namespace

// Microphone capture and recognition run here, off the D-Bus thread.
class Listener : public QThread {
    Q_OBJECT
public:
    explicit Listener(QObject *parent) : QThread(parent) {}

    // Only while not busy.
    void begin(const QString &lang) {
        wait();                            // the previous run may still be returning
        lang_ = lang;
        stop_ = false;
        done_ = false;
        start();
    }
    void stop() { stop_ = true; }
    void unload() { rec_.reset(); }
    bool busy() const { return isRunning() && !done_; }

signals:
    void listening();
    void phrase(const QString &text, bool joined);
    void stopped(const QString &reason);

protected:
    void run() override {
        const QString reason = listen();
        done_ = true;
        emit stopped(reason);
    }

private:
    QString listen() {
        pa_sample_spec spec;
        spec.format = PA_SAMPLE_S16LE;
        spec.rate = kRate;
        spec.channels = 1;
        pa_buffer_attr attr;
        attr.maxlength = attr.tlength = attr.prebuf = attr.minreq = uint32_t(-1);
        attr.fragsize = kChunk * sizeof(short);
        int err = 0;
        // Sailfish's default source can be source.null; the phone microphone is primary_input.
        pa_simple *mic = pa_simple_new(nullptr, "theOne", PA_STREAM_RECORD, "source.primary_input",
                                       "dictation", &spec, nullptr, &attr, &err);
        if (!mic)
            mic = pa_simple_new(nullptr, "theOne", PA_STREAM_RECORD, nullptr, "dictation",
                                &spec, nullptr, &attr, &err);
        if (!mic)
            return QStringLiteral("error: microphone: ") + QString::fromUtf8(pa_strerror(err));
        // The microphone fills its buffer while the model loads.
        if (!rec_ || recLang_ != lang_) {
            rec_.reset(new Recognizer(modelDir(lang_).toStdString()));
            recLang_ = lang_;
            if (!rec_->ok()) {
                rec_.reset();
                pa_simple_free(mic);
                return QStringLiteral("error: could not load the model");
            }
        }

        QString reason = QStringLiteral("tap");
        std::vector<short> chunk(kChunk), phrase;
        std::vector<std::vector<short>> preroll;
        std::deque<double> recent;
        bool live = false;                 // the microphone has woken up
        bool speaking = false;
        bool heard = false;
        int quiet = 0, loud = 0, chunks = 0, silent = 0;
        int gap = -1;                      // quiet chunks since the last phrase was sent; -1: none yet
        bool joined = false;               // the phrase being heard came after a short pause

        auto finish = [&](int minLoud) {
            const int ended = quiet;
            speaking = false;
            quiet = 0;
            if (loud < minLoud)
                return;                    // keep it for the next phrase
            const QString text = QString::fromStdString(rec_->transcribe(normalise(phrase))).trimmed();
            if (!text.isEmpty()) {
                emit this->phrase(text, joined);
                gap = ended;
            }
            phrase.clear();
            loud = chunks = 0;
        };

        while (!stop_) {
            if (pa_simple_read(mic, chunk.data(), kChunk * sizeof(short), &err) < 0) {
                reason = QStringLiteral("error: microphone: ") + QString::fromUtf8(pa_strerror(err));
                break;
            }
            const double level = rms(chunk.data(), kChunk);
            if (!live) {
                if (level == 0)
                    continue;              // exact zeros while the microphone starts
                live = true;
                emit listening();
            }
            recent.push_back(std::max(level, 1.0));
            if (int(recent.size()) > kNoiseWindow)
                recent.pop_front();
            const double noise = *std::min_element(recent.begin(), recent.end());
            const bool voiced = level > std::max(25.0, noise * 4);
            silent = voiced ? 0 : silent + 1;
            if (!speaking) {
                if (silent >= (heard ? kStopSilence : kStartSilence)) {
                    reason = QStringLiteral("silence");
                    break;
                }
                preroll.push_back(chunk);
                if (int(preroll.size()) > kPreRoll)
                    preroll.erase(preroll.begin());
                if (!voiced) {
                    if (gap >= 0)
                        ++gap;
                    continue;
                }
                speaking = true;
                if (phrase.empty())
                    joined = gap >= 0 && gap < kJoinGap;
                for (const auto &c : preroll)
                    phrase.insert(phrase.end(), c.begin(), c.end());
                preroll.clear();
            } else {
                phrase.insert(phrase.end(), chunk.begin(), chunk.end());
            }
            ++chunks;
            if (voiced) {
                ++loud;
                quiet = 0;
                heard = heard || loud >= kMinSpeech;   // not a click when the mic wakes
            } else if (++quiet >= kEndSilence) {
                finish(kMinSpeech);
            }
            if (chunks >= kMaxChunks)
                finish(0);
        }
        if (!phrase.empty())
            finish(kMinAlone);
        pa_simple_free(mic);
        return reason;
    }

    QString lang_, recLang_;
    std::unique_ptr<Recognizer> rec_;
    std::atomic<bool> stop_{false};
    std::atomic<bool> done_{true};
};

struct Fetch {
    explicit Fetch(const QString &path) : file(path), hash(QCryptographicHash::Sha256) {}
    QNetworkReply *reply = nullptr;
    QFile file;
    QCryptographicHash hash;
    QTimer stall;                          // Qt 5.6 has no transfer timeout of its own
    qint64 received = 0;
    int percent = -1;
    QString error;
};

class Service : public QObject, protected QDBusContext {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.theone.voice")
public:
    Service() : listener_(new Listener(this)) {
        connect(listener_, &Listener::listening, this, [this]() { tell(QStringLiteral("Listening"), {}); });
        connect(listener_, &Listener::phrase, this, [this](const QString &text, bool joined) {
            tell(QStringLiteral("Phrase"), {text, joined});
        });
        connect(listener_, &Listener::stopped, this, [this](const QString &reason) {
            touch();
            tell(QStringLiteral("Stopped"), {reason});
        });
        idle_.setSingleShot(true);
        idle_.setInterval(kIdleExit);
        connect(&idle_, &QTimer::timeout, this, [this]() {
            if (listener_->isRunning() || !fetches_.isEmpty())
                touch();
            else
                QCoreApplication::quit();
        });
        touch();
        publishModels();
    }

    // state: unavailable | available | downloading | installed; size: download bytes.
    Q_SCRIPTABLE QVariantMap Model(const QString &lang) {
        touch();
        QVariantMap r;
        const ModelInfo *m = findModel(lang);
        r[QStringLiteral("state")] = state(lang);
        if (m)
            r[QStringLiteral("size")] = m->size;
        if (Fetch *f = fetches_.value(lang))
            r[QStringLiteral("received")] = f->received;
        return r;
    }

    Q_SCRIPTABLE void Download(const QString &lang) {
        touch();
        const ModelInfo *m = findModel(lang);
        if (!m || fetches_.contains(lang) || hasModelFiles(modelDir(lang)))
            return;
        QDir().mkpath(voiceDir());
        Fetch *f = new Fetch(modelDir(lang) + QStringLiteral(".download"));
        if (!f->file.open(QIODevice::WriteOnly | QIODevice::Truncate)) {
            delete f;
            emit DownloadFailed(lang, QStringLiteral("cannot write to ") + voiceDir());
            return;
        }
        QNetworkRequest request(QUrl(QLatin1String(kBaseUrl) + QLatin1String(m->file)));
        request.setAttribute(QNetworkRequest::FollowRedirectsAttribute, true);
        f->reply = net_.get(request);
        f->reply->setReadBufferSize(256 * 1024);   // otherwise Qt may hold the whole download in memory
        fetches_.insert(lang, f);
        connect(f->reply, &QNetworkReply::readyRead, this, [this, lang]() { receive(lang); });
        connect(f->reply, &QNetworkReply::finished, this, [this, lang]() { received(lang); });
        f->stall.setSingleShot(true);
        f->stall.setInterval(kStallTimeout);
        connect(&f->stall, &QTimer::timeout, this, [f]() {
            f->error = QStringLiteral("no data for 30 s");
            QMetaObject::invokeMethod(f->reply, "abort", Qt::QueuedConnection);   // abort deletes f and this timer
        });
        f->stall.start();
        emit ModelChanged(lang, state(lang));
    }

    Q_SCRIPTABLE void Cancel(const QString &lang) {
        touch();
        Fetch *f = fetches_.value(lang);
        if (f && f->reply && f->reply->isRunning())
            f->reply->abort();
    }

    Q_SCRIPTABLE void Delete(const QString &lang) {
        touch();
        if (!findModel(lang) || fetches_.contains(lang))
            return;
        if (listener_->isRunning()) {
            listener_->stop();
            listener_->wait();
        }
        listener_->unload();
        QDir(modelDir(lang)).removeRecursively();
        publishModels();
        emit ModelChanged(lang, state(lang));
    }

    // Starts dictation; false if it is already running or the model is missing. Only the
    // caller hears what is said, and only it can stop it.
    Q_SCRIPTABLE bool Start(const QString &lang) {
        touch();
        if (listener_->busy() || state(lang) != QLatin1String("installed"))
            return false;
        listener_->wait();
        QCoreApplication::sendPostedEvents(this, QEvent::MetaCall);   // the last run's Stopped goes to its own caller
        client_ = calledFromDBus() ? message().service() : QString();
        listener_->begin(lang);
        return true;
    }

    // Ends dictation after the current phrase is turned into text.
    Q_SCRIPTABLE void Stop() {
        touch();
        if (calledFromDBus() && message().service() != client_)
            return;
        listener_->stop();
    }

signals:
    Q_SCRIPTABLE void ModelChanged(const QString &lang, const QString &state);
    Q_SCRIPTABLE void Progress(const QString &lang, qlonglong received, qlonglong total);
    Q_SCRIPTABLE void DownloadFailed(const QString &lang, const QString &reason);
    // Sent only to the caller of Start (see tell()); declared so they show in introspection.
    Q_SCRIPTABLE void Listening();
    // joined: it came after a short pause, so it likely continues the sentence.
    Q_SCRIPTABLE void Phrase(const QString &text, bool joined);
    // reason: tap | silence | error: ...
    Q_SCRIPTABLE void Stopped(const QString &reason);

private:
    void touch() { idle_.start(); }

    // A signal to the caller of Start alone, not broadcast: other programs can't listen in.
    void tell(const QString &name, const QVariantList &args) {
        if (client_.isEmpty())
            return;
        QDBusMessage m = QDBusMessage::createTargetedSignal(client_, QStringLiteral("/org/theone/voice"),
                                                            QStringLiteral("org.theone.voice"), name);
        m.setArguments(args);
        QDBusConnection::sessionBus().send(m);
    }

    QString state(const QString &lang) const {
        if (!findModel(lang))
            return QStringLiteral("unavailable");
        if (fetches_.contains(lang))
            return QStringLiteral("downloading");
        return QLatin1String(hasModelFiles(modelDir(lang)) ? "installed" : "available");
    }

    void receive(const QString &lang) {
        Fetch *f = fetches_.value(lang);
        const qint64 total = findModel(lang)->size;
        f->stall.start();
        const QByteArray data = f->reply->readAll();
        f->received += data.size();
        if (f->received > total)
            f->error = QStringLiteral("the download is damaged");
        else if (f->file.write(data) != data.size())
            f->error = QStringLiteral("not enough space");
        if (!f->error.isEmpty()) {
            f->reply->abort();             // runs received() now; f is gone after this
            return;
        }
        f->hash.addData(data);
        const int percent = int(f->received * 100 / total);
        if (percent != f->percent) {
            f->percent = percent;
            emit Progress(lang, f->received, total);
        }
    }

    void received(const QString &lang) {
        Fetch *f = fetches_.value(lang);
        if (!f || !f->reply)
            return;
        const ModelInfo *m = findModel(lang);
        if (f->error.isEmpty() && f->reply->error() == QNetworkReply::NoError) {
            receive(lang);
            if (!fetches_.contains(lang))
                return;
        }
        QNetworkReply *reply = f->reply;
        f->reply = nullptr;
        f->stall.stop();
        reply->deleteLater();
        f->file.close();
        QString error = f->error;
        if (error.isEmpty() && reply->error() == QNetworkReply::OperationCanceledError)
            error = QStringLiteral("cancelled");
        else if (error.isEmpty() && reply->error() != QNetworkReply::NoError)
            error = reply->errorString();
        else if (error.isEmpty() && (f->received != m->size
                                     || f->hash.result().toHex() != QByteArray(m->sha256)))
            error = QStringLiteral("the download is damaged");
        if (error.isEmpty())
            unpack(lang);
        else
            done(lang, error);
    }

    // The archive holds the model files, LICENSE and SOURCE.
    void unpack(const QString &lang) {
        Fetch *f = fetches_.value(lang);
        const QString tmp = modelDir(lang) + QStringLiteral(".new");
        QDir(tmp).removeRecursively();
        QDir().mkpath(tmp);
        QProcess *tar = new QProcess(this);
        connect(tar, static_cast<void (QProcess::*)(int, QProcess::ExitStatus)>(&QProcess::finished), this,
                [this, lang, tar, tmp](int code, QProcess::ExitStatus status) {
                    tar->deleteLater();
                    QString error;
                    if (status != QProcess::NormalExit || code != 0 || !hasModelFiles(tmp))
                        error = QStringLiteral("could not unpack the model");
                    else if (!QDir(modelDir(lang)).removeRecursively() || !QDir().rename(tmp, modelDir(lang)))
                        error = QStringLiteral("could not install the model");
                    QDir(tmp).removeRecursively();
                    done(lang, error);
                });
        tar->start(QStringLiteral("tar"), {QStringLiteral("-xJf"), f->file.fileName(), QStringLiteral("-C"),
                                           tmp, QStringLiteral("--no-same-owner")});
        if (!tar->waitForStarted()) {
            tar->deleteLater();
            QDir(tmp).removeRecursively();
            done(lang, QStringLiteral("could not unpack the model"));
        }
    }

    void done(const QString &lang, const QString &error) {
        Fetch *f = fetches_.take(lang);
        QFile::remove(f->file.fileName());
        delete f;
        touch();
        if (!error.isEmpty() && error != QLatin1String("cancelled"))
            emit DownloadFailed(lang, error);
        publishModels();
        emit ModelChanged(lang, state(lang));
    }

    // The keyboard shows its mic key from this dconf list, without starting this service.
    void publishModels() {
        QStringList langs;
        for (const ModelInfo &m : kModels)
            if (hasModelFiles(modelDir(QLatin1String(m.lang))))
                langs << QLatin1String(m.lang);
        const QString key = QStringLiteral("/apps/theone-keyboard/voice-models");
        const QString value = QLatin1Char('\'') + langs.join(QLatin1Char(',')) + QLatin1Char('\'');
        QProcess read;
        read.start(QStringLiteral("dconf"), {QStringLiteral("read"), key});
        read.waitForFinished(2000);
        if (QString::fromUtf8(read.readAllStandardOutput()).trimmed() != value)
            QProcess::execute(QStringLiteral("dconf"), {QStringLiteral("write"), key, value});
    }

    Listener *listener_;
    QString client_;                       // the caller of Start (a D-Bus unique name)
    QNetworkAccessManager net_;
    QHash<QString, Fetch *> fetches_;
    QTimer idle_;
};

int main(int argc, char **argv) {
    QCoreApplication app(argc, argv);
    Service service;
    QDBusConnection bus = QDBusConnection::sessionBus();
    if (!bus.registerObject(QStringLiteral("/org/theone/voice"), &service,
                            QDBusConnection::ExportScriptableInvokables | QDBusConnection::ExportScriptableSignals)
        || !bus.registerService(QStringLiteral("org.theone.voice"))) {
        qWarning("theone-voice: could not register on the session bus");
        return 1;
    }
    return app.exec();
}

#include "theone-voice.moc"
