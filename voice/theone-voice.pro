TEMPLATE = app
TARGET = theone-voice
CONFIG += c++14 console link_pkgconfig
CONFIG -= app_bundle
QT = core dbus network
PKGCONFIG += libpulse-simple

# sherpa-onnx header and libraries: run scripts/fetch_sherpa.sh first.
SHERPA = $$PWD/sherpa-onnx
INCLUDEPATH += $$SHERPA/include
LIBS += -L$$SHERPA/lib -lsherpa-onnx-c-api

# Test builds only: qmake MODELS_URL=http://127.0.0.1:8765/
!isEmpty(MODELS_URL): DEFINES += THEONE_VOICE_MODELS_URL=\\\"$$MODELS_URL\\\"

SOURCES += theone-voice.cpp

LIBDIR = $$[QT_INSTALL_LIBS]/theone-keyboard
QMAKE_RPATHDIR += $$LIBDIR
target.path = /usr/libexec/theone-keyboard
sherpa.files = $$SHERPA/lib/libsherpa-onnx-c-api.so $$SHERPA/lib/libonnxruntime.so
sherpa.path = $$LIBDIR
sherpa.CONFIG += no_check_exist
dbus.files = org.theone.voice.service
dbus.path = /usr/share/dbus-1/services
INSTALLS += target sherpa dbus
