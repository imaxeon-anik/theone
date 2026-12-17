import QtQuick 2.6
import "."   // the FeedbackLog singleton next to this file
// Stand-in for QtFeedback's ThemeEffect: counts the pulses it is asked to play.
QtObject {
    property var effect
    function play() { FeedbackLog.count++ }
}
