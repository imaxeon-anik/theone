import QtQuick 2.6
import QtFeedback 5.0

// Key vibration through Sailfish's feedback service, which applies the system's
// touch-vibration setting itself: with that off, nothing vibrates. Loaded through
// a Loader so the keyboard still runs where QtFeedback is missing.
Item {
    ThemeEffect {
        id: press
        effect: ThemeEffect.PressWeak
    }
    function play() {
        press.play()
    }
}
