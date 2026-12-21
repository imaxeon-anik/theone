// theOne: Maliit input method plugin entry point.
// Installed to %{_libdir}/maliit/plugins/theone.qml; the keyboard itself lives in the
// org.theone.keyboard QML module under /usr/share/maliit/plugins.
import QtQuick 2.6
import com.meego.maliitquick 1.0
import Nemo.DBus 2.0
import org.theone.keyboard 1.0

Item {
    id: root

    width: MInputMethodQuick.screenWidth
    height: MInputMethodQuick.screenHeight

    readonly property int angle: MInputMethodQuick.appOrientation
    readonly property bool landscape: angle === 90 || angle === 270

    Item {
        id: canvas
        width: root.landscape ? root.height : root.width
        height: root.landscape ? root.width : root.height
        anchors.centerIn: parent
        rotation: root.angle

        Keyboard {
            id: keyboard
            width: parent.width
            maxHeight: canvas.height * (root.landscape ? 0.6 : 0.42)
            y: MInputMethodQuick.active ? canvas.height - height : canvas.height
            visible: MInputMethodQuick.active || slide.running
            Behavior on y { NumberAnimation { id: slide; duration: 180; easing.type: Easing.OutQuad } }

            actionLabel: MInputMethodQuick.actionKeyOverride ? MInputMethodQuick.actionKeyOverride.label : ""
            actionHighlighted: MInputMethodQuick.actionKeyOverride ? MInputMethodQuick.actionKeyOverride.highlighted : false
            actionEnabled: MInputMethodQuick.actionKeyOverride ? MInputMethodQuick.actionKeyOverride.enabled : true
            // No suggestions or autocorrect in passwords, URLs, e-mail and number fields.
            hiddenText: MInputMethodQuick.hiddenText
            predictions: !MInputMethodQuick.hiddenText
                         && MInputMethodQuick.contentType === Maliit.FreeTextContentType
                         && MInputMethodQuick.predictionEnabled !== false
            urlField: !MInputMethodQuick.hiddenText && MInputMethodQuick.contentType === Maliit.UrlContentType

            onCommit: MInputMethodQuick.sendCommit(forApp(text), replaceStart, replaceLength)
            onBackspace: MInputMethodQuick.sendKey(Qt.Key_Backspace, 0, "\b", Maliit.KeyClick)
            onActionKey: MInputMethodQuick.activateActionKey()
            onCursorStep: MInputMethodQuick.sendKey(direction < 0 ? Qt.Key_Left : Qt.Key_Right,
                                                    0, "", Maliit.KeyClick)
            onOpenSettings: {
                MInputMethodQuick.userHide()
                settingsUi.call("showPage", ["system_settings/system/theone_keyboard"])
            }
            onCursorLine: MInputMethodQuick.sendKey(direction < 0 ? Qt.Key_Up : Qt.Key_Down,
                                                    0, "", Maliit.KeyClick)
            onContextWanted: root.syncContext(true)
            onHeightChanged: root.updateRegion()
            onVoiceStop: if (voice.item) voice.item.call("Stop", undefined)
        }
    }

    // Dictation: the voice service (theone-voice, started by D-Bus) is only called while the
    // mic is on, so the keyboard never starts it otherwise.
    Loader {
        id: voice
        active: keyboard.voiceState !== ""
        sourceComponent: DBusInterface {
            service: "org.theone.voice"
            path: "/org/theone/voice"
            iface: "org.theone.voice"
            signalsEnabled: true
            function listening() { keyboard.voiceListening() }
            // A phrase that arrives after the keyboard was hidden has nowhere sensible to go.
            function phrase(text, joined) {
                if (MInputMethodQuick.active)
                    keyboard.voicePhrase(text, joined)
            }
            function stopped(reason) { keyboard.voiceStopped(reason) }
            Component.onCompleted: call("Start", [keyboard.language], function (ok) {
                if (!ok)
                    keyboard.voiceStopped("error: could not start")
            }, function (name, message) {
                if (name === "org.freedesktop.DBus.Error.ServiceUnknown")
                    keyboard.voiceUnavailable()
                else
                    keyboard.voiceStopped("error: " + message)
            })
        }
    }

    function updateRegion() {
        var r = Qt.rect(0, 0, 0, 0)
        if (MInputMethodQuick.active)
            r = canvas.mapToItem(root, 0, canvas.height - keyboard.height, canvas.width, keyboard.height)
        MInputMethodQuick.setInputMethodArea(r)
        MInputMethodQuick.setScreenRegion(r)
    }

    function updateAutoCaps() {
        // Sailfish sometimes reports auto-capitals as off for a moment while a normal text
        // field opens. Fields that really want no capitals (user names, keys) also turn
        // suggestions off, so only a field that does both is left in lower case.
        var allowed = (MInputMethodQuick.autoCapitalizationEnabled
                       || MInputMethodQuick.predictionEnabled !== false)
                && !MInputMethodQuick.hiddenText
                && MInputMethodQuick.contentType === Maliit.FreeTextContentType
        var start = false
        if (allowed) {
            if (MInputMethodQuick.surroundingTextValid) {
                var before = MInputMethodQuick.surroundingText.substring(0, MInputMethodQuick.cursorPosition)
                start = /^\s*$/.test(before) || /[.!?]\s+$/.test(before) || /\n\s*$/.test(before)
            } else {
                start = keyboard.recent === "" || /[.!?]\s$/.test(keyboard.recent)
            }
        }
        keyboard.log("autocaps: allowed " + allowed + ", start " + start + ", contentType "
                     + MInputMethodQuick.contentType + ", autoCap " + MInputMethodQuick.autoCapitalizationEnabled
                     + ", prediction " + MInputMethodQuick.predictionEnabled
                     + ", hidden " + MInputMethodQuick.hiddenText
                     + ", textValid " + MInputMethodQuick.surroundingTextValid
                     + ", before " + JSON.stringify(MInputMethodQuick.surroundingText.substring(0, MInputMethodQuick.cursorPosition).slice(-12)))
        keyboard.applyAutoCaps(start)
    }

    function syncContext(force) {
        if (!MInputMethodQuick.surroundingTextValid)
            return
        var text = MInputMethodQuick.surroundingText, pos = MInputMethodQuick.cursorPosition
        keyboard.syncContext(text.substring(0, pos), text.substring(pos), force)
    }

    // The selected text, for the edit bar. Maliit reports the selection's other end as
    // anchorPosition; where it is missing (or no text is reported) there is no edit bar.
    function updateSelection() {
        var a = MInputMethodQuick.anchorPosition
        var c = MInputMethodQuick.cursorPosition
        var len = MInputMethodQuick.surroundingText.length
        // Positions outside the reported text (a selection beyond the paragraph the editor
        // reports) would copy only part of it: no edit bar then.
        if (a === undefined || a < 0 || a === c || !MInputMethodQuick.surroundingTextValid
                || a > len || c < 0 || c > len) {
            keyboard.selectedText = ""
            return
        }
        keyboard.selectedText = MInputMethodQuick.surroundingText.substring(Math.min(a, c), Math.max(a, c))
    }

    function pageForContent() {
        var t = MInputMethodQuick.contentType
        return t === Maliit.NumberContentType ? "numpad"
             : t === Maliit.PhoneNumberContentType ? "phonepad" : "letters"
    }

    Connections {
        target: MInputMethodQuick
        onActiveChanged: {
            if (MInputMethodQuick.active) {
                keyboard.log("shown: contentType " + MInputMethodQuick.contentType
                             + ", hiddenText " + MInputMethodQuick.hiddenText
                             + ", predictionEnabled " + MInputMethodQuick.predictionEnabled
                             + ", predictions " + keyboard.predictions
                             + ", ambience " + keyboard.ambienceMode + " " + keyboard.ambienceColor
                             + ", theme " + keyboard.themeStatus
                             + ", anchor " + MInputMethodQuick.anchorPosition)
                keyboard.reset()
                keyboard.page = root.pageForContent()
                root.updateSelection()
                root.syncContext(true)
                root.updateAutoCaps()
                settle.restart()
            } else {
                keyboard.stopVoice()
                keyboard.endAllTouches()
                keyboard.flush(true)
            }
            root.updateRegion()
        }
        onAppOrientationChanged: root.updateRegion()
        // Sailfish sends the field's type and settings just after activating the keyboard,
        // so decide capitals again when they arrive.
        onContentTypeChanged: {
            keyboard.page = root.pageForContent()
            root.updateAutoCaps()
        }
        onHiddenTextChanged: root.updateAutoCaps()
        onSurroundingTextValidChanged: { root.syncContext(true); root.updateAutoCaps() }
        onInputMethodReset: {
            keyboard.recent = ""
            keyboard.resetWord()
            root.syncContext(true)
        }
        // Selection first, so the word tracking knows whether text is selected.
        onSurroundingTextChanged: { root.updateSelection(); root.syncContext(false); root.updateAutoCaps() }
        onCursorPositionChanged: { root.updateSelection(); root.syncContext(false); root.updateAutoCaps() }
        onAutoCapitalizationChanged: root.updateAutoCaps()
    }

    // Not every Maliit reports the anchor; ignore the signal where it does not exist.
    Connections {
        target: MInputMethodQuick
        ignoreUnknownSignals: true
        onAnchorPositionChanged: root.updateSelection()
    }

    // And once more after the editor has settled, in case a value arrived without a signal.
    Timer {
        id: settle
        interval: 120
        onTriggered: if (MInputMethodQuick.active) root.updateAutoCaps()
    }

    onWidthChanged: updateRegion()
    onHeightChanged: updateRegion()
    Component.onCompleted: updateRegion()

    // Sailfish Settings, to open the keyboard's page (hold the globe or emoji key).
    DBusInterface {
        id: settingsUi
        service: "com.jolla.settings"
        path: "/com/jolla/settings/ui"
        iface: "com.jolla.settings.ui"
    }
}
