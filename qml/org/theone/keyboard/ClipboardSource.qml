import QtQuick 2.6
import Sailfish.Silica 1.0

// The system clipboard, for the paste chip. Loaded through its own Loader so the
// keyboard (and its theme) still run where Silica or its Clipboard is missing.
Item {
    readonly property string text: Clipboard.text || ""
    function set(text) {
        Clipboard.text = text
    }
    function clear() {
        Clipboard.text = ""
    }
}
