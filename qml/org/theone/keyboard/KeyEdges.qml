import QtQuick 2.6

// The Sailfish-style edges of a key, as the canvas draws them for the main keys: thin sides,
// and top and bottom lines that fade out towards the corners. For keys drawn outside that
// canvas (the custom keys row).
Item {
    property color edge: "white"
    property color side: "transparent"
    property real ew: 1          // the edge width
    property real r: 10          // the key's corner radius: the sides stop short of it
    anchors.fill: parent

    Rectangle { x: 0; y: r; width: ew; height: Math.max(0, parent.height - 2 * r); color: side }
    Rectangle { x: parent.width - ew; y: r; width: ew; height: Math.max(0, parent.height - 2 * r); color: side }
    Repeater {
        model: 2
        // Qt 5.6 has no horizontal gradients: a vertical one, turned on its side.
        delegate: Rectangle {
            width: ew
            height: parent.width
            x: (parent.width - width) / 2
            y: (index === 0 ? ew / 2 : parent.height - ew / 2) - height / 2
            rotation: 90
            gradient: Gradient {
                GradientStop { position: 0.12; color: Qt.rgba(edge.r, edge.g, edge.b, 0) }
                GradientStop { position: 0.5; color: edge }
                GradientStop { position: 0.88; color: Qt.rgba(edge.r, edge.g, edge.b, 0) }
            }
        }
    }
}
