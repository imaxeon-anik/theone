import QtQuick 2.0
import QtQml 2.2
import Sailfish.Silica 1.0
import Nemo.Configuration 1.0
import Nemo.DBus 2.0

// Settings -> System -> theOne keyboard
Page {
    id: page

    property bool active: false
    property bool switching: false
    readonly property var modes: ["off", "silica"]
    // The keyboard's languages (its own table is Languages.js in the keyboard module).
    readonly property var languageCodes: ["en", "de", "fr", "es", "it", "pt", "nl", "sv", "da", "nb", "fi", "ru", "uk"]
    readonly property var languageNames: ({
        en: "English", de: "Deutsch", fr: "Français", es: "Español", it: "Italiano",
        pt: "Português (Brasil)", nl: "Nederlands", sv: "Svenska", da: "Dansk", nb: "Norsk bokmål", fi: "Suomi",
        ru: "Русский", uk: "Українська"
    })
    readonly property var enabledLanguages: {
        var out = [], parts = String(languages.value).split(",")
        for (var i = 0; i < parts.length; ++i)
            if (languageCodes.indexOf(parts[i]) >= 0 && out.indexOf(parts[i]) < 0)
                out.push(parts[i])
        return out.length > 0 ? out : ["en"]
    }
    function toggleLanguage(code) {
        var list = enabledLanguages.slice()
        var i = list.indexOf(code)
        if (i >= 0) {
            if (list.length === 1)
                return              // one language always stays on
            list.splice(i, 1)
        } else {
            list.push(code)
        }
        languages.value = list.join(",")
    }
    // Learned words are in the keyboard's own database, which this page can't open: the
    // keyboard puts their count in dconf, and Forget counts .../forget up for it to act on.
    // Words still in the old dconf keys (until 0.9.8, before the keyboard moved them) count
    // too, and Forget empties those keys as well.
    property int legacyRevision: 0
    readonly property int learnedCount: {
        legacyRevision
        var n = Number(learnedCountValue.value) || 0
        for (var i = 0; i < learnedValues.count; ++i) {
            try {
                n += Object.keys(JSON.parse(String(learnedValues.objectAt(i).value)).w || {}).length
            } catch (e) {
            }
        }
        return n
    }
    function forgetLearned() {
        forgetValue.value = (Number(forgetValue.value) || 0) + 1
        learnedCountValue.value = 0
        for (var i = 0; i < learnedValues.count; ++i)
            learnedValues.objectAt(i).value = ""
    }

    // theOne is on when Maliit's config names it as the active plugin.
    function readActive() {
        var xhr = new XMLHttpRequest()
        xhr.onreadystatechange = function() {
            if (xhr.readyState === XMLHttpRequest.DONE)
                page.active = /active=theone\.qml/.test(xhr.responseText || "")
        }
        xhr.open("GET", "file://" + StandardPaths.home + "/.config/maliit.org/server.conf")
        xhr.send()
    }

    function setActive(on) {
        switching = true
        active = on
        // theone-keyboard@on.service / @off.service run `theone-keyboard on|off`.
        systemd.call("StartUnit", ["theone-keyboard@" + (on ? "on" : "off") + ".service", "replace"])
        recheck.restart()
    }

    Component.onCompleted: {
        readActive()
        dbusDaemon.call("ListActivatableNames", undefined, function (names) {
            page.voiceInstalled = names.indexOf("org.theone.voice") >= 0
        })
    }
    onStatusChanged: if (status === PageStatus.Activating) readActive()

    // Voice typing (the theone-keyboard-voice package): its service downloads and deletes each
    // language's model. voiceInfo[code]: { state: unavailable | available | downloading |
    // installed, size, received, error }.
    property bool voiceInstalled: false
    property var voiceInfo: ({})
    function setVoice(code, changes) {
        var all = {}, one = {}
        for (var c in voiceInfo)
            all[c] = voiceInfo[c]
        for (var k in all[code] || {})
            one[k] = all[code][k]
        for (var n in changes)
            one[n] = changes[n]
        all[code] = one
        voiceInfo = all
    }
    function readVoice(code) {
        voiceLink.item.call("Model", [code], function (m) { page.setVoice(code, m) })
    }
    function megabytes(bytes) {
        return Math.round(bytes / 1e6) + " MB"
    }
    function voiceText(code) {
        var v = voiceInfo[code]
        if (!v)
            return ""                     // the service hasn't answered yet
        if (v.state === "unavailable")
            return "Voice typing: not available yet"
        if (v.state === "downloading")
            return "Voice typing: downloading " + Math.floor(100 * (v.received || 0) / v.size) + "%"
        if (v.state === "installed")
            return "Voice typing: installed (" + megabytes(v.size) + " download)"
        return v.error ? "Voice typing: download failed (" + v.error + ")" : "Voice typing: " + megabytes(v.size) + " download"
    }

    DBusInterface {
        id: dbusDaemon
        service: "org.freedesktop.DBus"
        path: "/org/freedesktop/DBus"
        iface: "org.freedesktop.DBus"
    }

    Loader {
        id: voiceLink
        active: page.voiceInstalled
        sourceComponent: DBusInterface {
            service: "org.theone.voice"
            path: "/org/theone/voice"
            iface: "org.theone.voice"
            signalsEnabled: true
            function modelChanged(code, state) {
                page.setVoice(code, { state: state })
                page.readVoice(code)
            }
            function progress(code, received, total) {
                page.setVoice(code, { state: "downloading", received: received, error: "" })
            }
            function downloadFailed(code, reason) {
                page.setVoice(code, { error: reason })
            }
        }
        onLoaded: {
            for (var i = 0; i < page.languageCodes.length; ++i)
                page.readVoice(page.languageCodes[i])
        }
    }

    DBusInterface {
        id: systemd
        bus: DBus.SessionBus
        service: "org.freedesktop.systemd1"
        path: "/org/freedesktop/systemd1"
        iface: "org.freedesktop.systemd1.Manager"
    }

    Timer {
        id: recheck
        interval: 1500
        onTriggered: { page.switching = false; page.readActive() }
    }

    ConfigurationValue {
        id: ambience
        key: "/apps/theone-keyboard/ambience"
        defaultValue: "off"
    }

    ConfigurationValue {
        id: themeFont
        key: "/apps/theone-keyboard/sailfish-font"
        defaultValue: true
    }

    ConfigurationValue {
        id: wideKeys
        key: "/apps/theone-keyboard/wide-keys"
        defaultValue: false
    }

    ConfigurationValue {
        id: autoCorrect
        key: "/apps/theone-keyboard/auto-correct"
        defaultValue: true
    }

    ConfigurationValue {
        id: customKeys
        key: "/apps/theone-keyboard/custom-keys"
        defaultValue: false
    }

    ConfigurationValue {
        id: customKeysChars
        key: "/apps/theone-keyboard/custom-keys-chars"
        defaultValue: ",.?!'-"
    }

    ConfigurationValue {
        id: tallKeys
        key: "/apps/theone-keyboard/tall-keys"
        defaultValue: false
    }

    ConfigurationValue {
        id: swipe
        key: "/apps/theone-keyboard/swipe"
        defaultValue: false
    }

    ConfigurationValue {
        id: clipHistory
        key: "/apps/theone-keyboard/clipboard-history"
        defaultValue: 1
    }

    ConfigurationValue {
        id: background
        key: "/apps/theone-keyboard/background"
        defaultValue: -1
    }

    ConfigurationValue {
        id: compact
        key: "/apps/theone-keyboard/compact"
        defaultValue: false
    }

    ConfigurationValue {
        id: emojiKey
        key: "/apps/theone-keyboard/emoji-key"
        defaultValue: true
    }

    ConfigurationValue {
        id: keyVibration
        key: "/apps/theone-keyboard/key-vibration"
        defaultValue: true
    }

    ConfigurationValue {
        id: languages
        key: "/apps/theone-keyboard/languages"
        defaultValue: "en"
    }

    ConfigurationValue {
        id: learnedCountValue
        key: "/apps/theone-keyboard/learned-count"
        defaultValue: 0
    }
    ConfigurationValue {
        id: forgetValue
        key: "/apps/theone-keyboard/forget"
        defaultValue: 0
    }
    Instantiator {
        id: learnedValues
        model: page.languageCodes
        onObjectAdded: page.legacyRevision++
        delegate: ConfigurationValue {
            key: modelData === "en" ? "/apps/theone-keyboard/learned" : "/apps/theone-keyboard/learned-" + modelData
            defaultValue: ""
            onValueChanged: page.legacyRevision++
        }
    }

    RemorsePopup { id: remorse }

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        Column {
            id: column
            width: parent.width

            PageHeader {
                title: "theOne keyboard"
                // @VERSION@ is filled in when the package is built.
                description: "Version @VERSION@"
            }

            TextSwitch {
                text: "Use theOne keyboard"
                description: page.active
                             ? "theOne is your keyboard."
                             : "The Sailfish keyboard is in use."
                automaticCheck: false
                checked: page.active
                busy: page.switching
                onClicked: if (!page.switching) page.setActive(!page.active)
            }

            SectionHeader { text: "Look" }

            ComboBox {
                id: modeBox
                label: "Style"
                currentIndex: Math.max(0, page.modes.indexOf(String(ambience.value)))
                description: [
                    "Dark rounded keys on a solid background.",
                    "See-through keys in your ambience's colours."
                ][currentIndex]
                menu: ContextMenu {
                    MenuItem { text: "theOne Classic"; onClicked: ambience.value = "off" }
                    MenuItem { text: "Sailfish"; onClicked: ambience.value = "silica" }
                }
            }

            TextSwitch {
                visible: String(ambience.value) === "silica"
                text: "Sailfish font"
                description: checked ? "Letters use Sailfish's own font."
                                     : "Letters keep theOne's own font (Inter)."
                automaticCheck: false
                checked: themeFont.value !== false
                onClicked: themeFont.value = !checked
            }

            Slider {
                visible: String(ambience.value) === "silica"
                width: parent.width
                label: "Background"
                minimumValue: 0
                maximumValue: 100
                stepSize: 5
                // Unset: where the designed default sits (82%, or 72% in light ambiences).
                value: Number(background.value) >= 0 ? Number(background.value)
                     : (Theme.colorScheme === Theme.DarkOnLight ? 30 : 55)
                valueText: value === 0 ? "See-through" : value === 100 ? "Solid" : Math.round(value) + "%"
                onDownChanged: if (!down) background.value = Math.round(value)
            }

            ComboBox {
                label: "Key size"
                currentIndex: wideKeys.value !== true ? 0 : tallKeys.value === true ? 2 : 1
                description: currentIndex === 2 ? "Bigger keys and a slightly taller keyboard."
                           : currentIndex === 1 ? "Bigger keys, narrower gaps."
                           : "Keys and gaps as designed."
                menu: ContextMenu {
                    MenuItem { text: "Standard"; onClicked: { wideKeys.value = false; tallKeys.value = false } }
                    MenuItem { text: "Wide"; onClicked: { wideKeys.value = true; tallKeys.value = false } }
                    MenuItem { text: "Wide + Tall"; onClicked: { wideKeys.value = true; tallKeys.value = true } }
                }
            }

            TextSwitch {
                text: "Compact layout"
                description: checked
                             ? (page.enabledLanguages.length > 1
                                ? "Shorter keyboard. Swipe on the space bar to switch language."
                                : "Shorter keyboard.")
                             : "A strip below the keys, as on iOS."
                automaticCheck: false
                checked: compact.value === true
                onClicked: compact.value = !checked
            }

            TextSwitch {
                text: "Emoji key"
                automaticCheck: false
                checked: emojiKey.value !== false
                onClicked: emojiKey.value = !checked
            }

            SectionHeader { text: "Typing" }

            TextSwitch {
                text: "Swipe typing"
                description: checked
                             ? "Slide across the letters to write a word. Backspace right after removes it."
                             : "Tap keys only."
                automaticCheck: false
                checked: swipe.value === true
                onClicked: swipe.value = !checked
            }

            TextSwitch {
                text: "Key vibration"
                description: checked
                             ? "Follows the phone's touch-vibration setting."
                             : "The keyboard never vibrates."
                automaticCheck: false
                checked: keyVibration.value !== false
                onClicked: keyVibration.value = !checked
            }

            TextSwitch {
                text: "Auto-Correction"
                description: checked
                             ? "Fixes typos when you type a space or punctuation."
                             : "Never changes your words. Suggestions still show."
                automaticCheck: false
                checked: autoCorrect.value !== false
                onClicked: autoCorrect.value = !checked
            }

            TextSwitch {
                text: "Custom keys"
                description: "A row of your own keys instead of the suggestion bar. Suggestions are not shown; autocorrect still works if Auto-Correction is on."
                automaticCheck: false
                checked: customKeys.value === true
                onClicked: customKeys.value = !checked
            }

            TextField {
                id: customKeysField
                visible: customKeys.value === true
                width: parent.width
                label: "Keys"
                placeholderText: ",.?!'-"
                inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                Component.onCompleted: text = String(customKeysChars.value)
                onTextChanged: customKeysChars.value = text
                EnterKey.iconSource: "image://theme/icon-m-enter-close"
                EnterKey.onClicked: focus = false
            }

            Label {
                visible: customKeys.value === true
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                color: Theme.secondaryHighlightColor
                font.pixelSize: Theme.fontSizeExtraSmall
                text: "Up to 6 single characters, like , . ? !. Empty uses the default keys. Special keys (Tab, arrows) are not supported yet."
            }

            Slider {
                width: parent.width
                label: "Clipboard history"
                minimumValue: 1
                maximumValue: 5
                stepSize: 1
                value: Math.max(1, Math.min(5, Number(clipHistory.value) || 1))
                valueText: value <= 1 ? "Off" : Math.round(value) + " items"
                onDownChanged: if (!down) clipHistory.value = Math.round(value)
            }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                color: Theme.secondaryHighlightColor
                font.pixelSize: Theme.fontSizeExtraSmall
                text: "Hold the Paste chip for earlier copies. Swipe it to paste and delete a copy (passwords). "
                      + "Kept in memory only, never shown in password fields. A copy another app clears leaves it too. "
                      + "Of copies made while the keyboard is closed, only the latest is kept."
            }

            SectionHeader { text: "Languages" }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                color: Theme.highlightColor
                font.pixelSize: Theme.fontSizeSmall
                text: page.enabledLanguages.length > 1 && compact.value === true
                      ? "Swipe on the space bar to switch language."
                      : page.enabledLanguages.length > 1
                      ? "Tap the globe to switch language, or hold it to pick one."
                      : "Turn on more than one to switch between them."
            }

            Label {
                visible: page.voiceInstalled
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                color: Theme.secondaryHighlightColor
                linkColor: Theme.primaryColor
                font.pixelSize: Theme.fontSizeExtraSmall
                textFormat: Text.StyledText
                text: "Voice typing: download a language's model, then tap the mic key. It runs on the phone, "
                      + "offline; audio is never saved. Models used: "
                      + "<a href=\"https://github.com/imaxeon-anik/theone/blob/main/docs/voice-models.md\">voice-models.md</a>"
                onLinkActivated: Qt.openUrlExternally(link)
            }

            Repeater {
                model: page.languageCodes
                delegate: Column {
                    width: parent.width
                    readonly property var voice: page.voiceInfo[modelData] || {}

                    TextSwitch {
                        text: page.languageNames[modelData]
                        description: page.voiceInstalled ? page.voiceText(modelData) : ""
                        automaticCheck: false
                        checked: page.enabledLanguages.indexOf(modelData) >= 0
                        // The last language that is on can't be turned off.
                        enabled: !checked || page.enabledLanguages.length > 1
                        onClicked: page.toggleLanguage(modelData)
                    }
                    Button {
                        visible: page.voiceInstalled && voice.state !== undefined && voice.state !== "unavailable"
                        x: Theme.horizontalPageMargin + Theme.itemSizeExtraSmall - Theme.paddingLarge
                        preferredWidth: Theme.buttonWidthSmall
                        text: voice.state === "downloading" ? "Cancel" : voice.state === "installed" ? "Delete" : "Download"
                        onClicked: {
                            var code = modelData
                            if (voice.state === "downloading")
                                voiceLink.item.call("Cancel", [code])
                            else if (voice.state === "installed")
                                remorse.execute("Deleting the voice model", function() { voiceLink.item.call("Delete", [code]) })
                            else
                                voiceLink.item.call("Download", [code])
                        }
                    }
                }
            }

            SectionHeader { text: "Suggestions" }

            Label {
                x: Theme.horizontalPageMargin
                width: parent.width - 2 * x
                wrapMode: Text.Wrap
                color: Theme.highlightColor
                font.pixelSize: Theme.fontSizeSmall
                text: page.learnedCount === 0
                      ? "No words remembered yet."
                      : (page.learnedCount === 1 ? "1 word" : page.learnedCount + " words") + " remembered for suggestions."
            }

            Item { width: 1; height: Theme.paddingLarge }

            Button {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Forget remembered words"
                enabled: page.learnedCount > 0
                onClicked: remorse.execute("Forgetting remembered words", function() { page.forgetLearned() })
            }
        }

        VerticalScrollDecorator {}
    }
}
