import QtQuick 2.0
import QtQml 2.2
import Sailfish.Silica 1.0
import Nemo.Configuration 1.0
import Nemo.DBus 2.0

// Settings -> System -> theOne keyboard: the on/off switch and a row per sub-page
// (Appearance, Typing, Clipboard, Languages & downloads, Suggestions, About).
Page {
    id: page

    // Filled in when the package is built.
    readonly property string version: "@VERSION@"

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

    Component.onCompleted: readActive()
    onStatusChanged: if (status === PageStatus.Activating) readActive()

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
        // Not "background": on the sub-pages Silica's Page.background would hide that name.
        id: backgroundLevel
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

    readonly property string styleName: String(ambience.value) === "silica" ? "Sailfish" : "theOne Classic"
    readonly property string keySizeName: wideKeys.value !== true ? "Standard" : tallKeys.value === true ? "Wide + Tall" : "Wide"
    readonly property string learnedText: learnedCount === 0 ? "No words remembered yet"
                                        : learnedCount === 1 ? "1 word remembered"
                                        : learnedCount + " words remembered"
    // The grey line under each row of the main page, in row order.
    readonly property var summaries: [
        [styleName, keySizeName].concat(compact.value === true ? ["Compact"] : []).join(" · "),
        "Swipe " + (swipe.value === true ? "on" : "off") + " · Auto-Correction " + (autoCorrect.value !== false ? "on" : "off"),
        Number(clipHistory.value) > 1 ? Math.min(5, Number(clipHistory.value)) + " items" : "Off",
        enabledLanguages.map(function (c) { return languageNames[c] }).join(", "),
        learnedText,
        "Version " + version
    ]

    SilicaFlickable {
        anchors.fill: parent
        contentHeight: column.height + Theme.paddingLarge

        Column {
            id: column
            width: parent.width

            PageHeader { title: "theOne keyboard" }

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

            Item { width: 1; height: Theme.paddingMedium }

            // The rows stay put; only their summaries follow the settings (a model that changed
            // with them would rebuild every row, even mid-tap).
            Repeater {
                model: [
                    { title: "Appearance", icon: "image://theme/icon-m-ambience", target: appearancePage },
                    { title: "Typing", icon: "image://theme/icon-m-keyboard", target: typingPage },
                    { title: "Clipboard", icon: "image://theme/icon-m-clipboard", target: clipboardPage },
                    { title: "Languages & downloads", icon: "image://theme/icon-m-region", target: languagesPage },
                    { title: "Suggestions", icon: "image://theme/icon-m-favorite", target: suggestionsPage },
                    { title: "About", icon: "image://theme/icon-m-about", target: aboutPage }
                ]
                delegate: BackgroundItem {
                    id: navItem
                    width: column.width
                    height: Math.max(Theme.itemSizeMedium, navText.height + 2 * Theme.paddingMedium)
                    onClicked: pageStack.animatorPush(modelData.target)

                    HighlightImage {
                        id: navIcon
                        x: Theme.horizontalPageMargin
                        // A fixed slot, so a row lines up with the others even if its icon is missing.
                        width: Theme.iconSizeMedium
                        height: Theme.iconSizeMedium
                        fillMode: Image.PreserveAspectFit
                        anchors.verticalCenter: parent.verticalCenter
                        source: modelData.icon
                        highlighted: navItem.highlighted
                    }
                    Column {
                        id: navText
                        anchors {
                            left: navIcon.right
                            leftMargin: Theme.paddingLarge
                            right: parent.right
                            rightMargin: Theme.horizontalPageMargin
                            verticalCenter: parent.verticalCenter
                        }
                        Label {
                            width: parent.width
                            text: modelData.title
                            truncationMode: TruncationMode.Fade
                            color: navItem.highlighted ? Theme.highlightColor : Theme.primaryColor
                        }
                        Label {
                            width: parent.width
                            text: page.summaries[index]
                            truncationMode: TruncationMode.Fade
                            font.pixelSize: Theme.fontSizeExtraSmall
                            color: navItem.highlighted ? Theme.secondaryHighlightColor : Theme.secondaryColor
                        }
                    }
                }
            }
        }

        VerticalScrollDecorator {}
    }

    Component {
        id: appearancePage
        Page {
            SilicaFlickable {
                anchors.fill: parent
                contentHeight: appearanceColumn.height + Theme.paddingLarge

                Column {
                    id: appearanceColumn
                    width: parent.width

                    PageHeader { title: "Appearance" }

                    ComboBox {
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
                        value: Number(backgroundLevel.value) >= 0 ? Number(backgroundLevel.value)
                             : (Theme.colorScheme === Theme.DarkOnLight ? 30 : 55)
                        valueText: value === 0 ? "See-through" : value === 100 ? "Solid" : Math.round(value) + "%"
                        onDownChanged: if (!down) backgroundLevel.value = Math.round(value)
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
                }

                VerticalScrollDecorator {}
            }
        }
    }

    Component {
        id: typingPage
        Page {
            SilicaFlickable {
                anchors.fill: parent
                contentHeight: typingColumn.height + Theme.paddingLarge

                Column {
                    id: typingColumn
                    width: parent.width

                    PageHeader { title: "Typing" }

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
                }

                VerticalScrollDecorator {}
            }
        }
    }

    Component {
        id: clipboardPage
        Page {
            SilicaFlickable {
                anchors.fill: parent
                contentHeight: clipboardColumn.height + Theme.paddingLarge

                Column {
                    id: clipboardColumn
                    width: parent.width

                    PageHeader { title: "Clipboard" }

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
                }

                VerticalScrollDecorator {}
            }
        }
    }

    Component {
        id: languagesPage
        Page {
            SilicaFlickable {
                anchors.fill: parent
                contentHeight: languagesColumn.height + Theme.paddingLarge

                Column {
                    id: languagesColumn
                    width: parent.width

                    PageHeader { title: "Languages & downloads" }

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

                    Repeater {
                        model: page.languageCodes
                        delegate: TextSwitch {
                            text: page.languageNames[modelData]
                            automaticCheck: false
                            checked: page.enabledLanguages.indexOf(modelData) >= 0
                            // The last language that is on can't be turned off.
                            enabled: !checked || page.enabledLanguages.length > 1
                            onClicked: page.toggleLanguage(modelData)
                        }
                    }
                }

                VerticalScrollDecorator {}
            }
        }
    }

    Component {
        id: suggestionsPage
        Page {
            RemorsePopup { id: remorse }

            SilicaFlickable {
                anchors.fill: parent
                contentHeight: suggestionsColumn.height + Theme.paddingLarge

                Column {
                    id: suggestionsColumn
                    width: parent.width

                    PageHeader { title: "Suggestions" }

                    Label {
                        x: Theme.horizontalPageMargin
                        width: parent.width - 2 * x
                        wrapMode: Text.Wrap
                        color: Theme.highlightColor
                        font.pixelSize: Theme.fontSizeSmall
                        text: page.learnedCount === 0 ? "No words remembered yet."
                                                      : page.learnedText + " for suggestions."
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
    }

    Component {
        id: aboutPage
        Page {
            SilicaFlickable {
                anchors.fill: parent
                contentHeight: aboutColumn.height + Theme.paddingLarge

                Column {
                    id: aboutColumn
                    width: parent.width
                    spacing: Theme.paddingMedium

                    PageHeader { title: "About" }

                    Label {
                        x: Theme.horizontalPageMargin
                        width: parent.width - 2 * x
                        horizontalAlignment: Text.AlignHCenter
                        color: Theme.highlightColor
                        font.pixelSize: Theme.fontSizeExtraLarge
                        font.family: Theme.fontFamilyHeading
                        text: "theOne keyboard"
                    }

                    Label {
                        x: Theme.horizontalPageMargin
                        width: parent.width - 2 * x
                        horizontalAlignment: Text.AlignHCenter
                        color: Theme.secondaryHighlightColor
                        font.pixelSize: Theme.fontSizeSmall
                        text: "Version " + page.version
                    }

                    Label {
                        x: Theme.horizontalPageMargin
                        width: parent.width - 2 * x
                        wrapMode: Text.Wrap
                        color: Theme.highlightColor
                        font.pixelSize: Theme.fontSizeSmall
                        text: "An iOS-style on-screen keyboard for Sailfish OS, with word suggestions, "
                              + "Auto-Correction, swipe typing, emoji search and clipboard history in "
                              + page.languageCodes.length + " languages. Choose its own dark look or a "
                              + "Sailfish style that follows your ambience."
                    }

                    SectionHeader { text: "Creator" }

                    Repeater {
                        model: [
                            { title: "imaxeon-anik", url: "https://github.com/imaxeon-anik" },
                            { section: "Source code", title: "imaxeon-anik/theone", url: "https://github.com/imaxeon-anik/theone" }
                        ]
                        delegate: Column {
                            width: aboutColumn.width

                            SectionHeader {
                                visible: modelData.section !== undefined
                                text: modelData.section || ""
                            }

                            BackgroundItem {
                                id: linkItem
                                width: parent.width
                                height: Theme.itemSizeMedium
                                onClicked: Qt.openUrlExternally(modelData.url)

                                Column {
                                    x: Theme.horizontalPageMargin
                                    width: parent.width - 2 * x
                                    anchors.verticalCenter: parent.verticalCenter
                                    Label {
                                        width: parent.width
                                        text: modelData.title
                                        truncationMode: TruncationMode.Fade
                                        color: linkItem.highlighted ? Theme.highlightColor : Theme.primaryColor
                                    }
                                    Label {
                                        width: parent.width
                                        text: modelData.url.replace("https://", "")
                                        truncationMode: TruncationMode.Fade
                                        font.pixelSize: Theme.fontSizeExtraSmall
                                        color: linkItem.highlighted ? Theme.secondaryHighlightColor : Theme.secondaryColor
                                    }
                                }
                            }
                        }
                    }

                    Label {
                        x: Theme.horizontalPageMargin
                        width: parent.width - 2 * x
                        wrapMode: Text.Wrap
                        color: Theme.secondaryHighlightColor
                        font.pixelSize: Theme.fontSizeExtraSmall
                        text: "Open source under the MIT licence. An independent project, not affiliated with Apple."
                    }
                }

                VerticalScrollDecorator {}
            }
        }
    }
}
