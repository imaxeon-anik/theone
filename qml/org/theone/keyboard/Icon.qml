import QtQuick 2.6

// Vector icons drawn on a canvas so no image plugins are needed.
// Each icon is designed in its own small box (refW x refH, reference units) and scaled.
Canvas {
    id: icon

    property string name: ""          // shift | shiftOn | capsLock | backspace | return | emoji | search | globe | clipboard | cut | copy | clock | mic
    property color color: "#ffffff"
    property color cutout: "#1f1f1f"  // face details of the emoji icon
    property real scaleFactor: 1

    readonly property var boxes: ({
        "shift": [28, 25], "shiftOn": [28, 25], "capsLock": [28, 27],
        "backspace": [29, 25], "return": [28, 25], "emoji": [39, 39], "search": [18, 18],
        "globe": [34, 34], "clipboard": [22, 27], "cut": [26, 26], "copy": [24, 26],
        "clock": [26, 26], "mic": [22, 32]
    })
    readonly property var box: boxes[name] || [24, 24]

    width: Math.ceil(box[0] * scaleFactor) + 4
    height: Math.ceil(box[1] * scaleFactor) + 4

    onNameChanged: requestPaint()
    onColorChanged: requestPaint()
    onScaleFactorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    // A canvas skips its first draw while hidden. The clock is created hidden.
    onVisibleChanged: if (visible) requestPaint()

    function arrowPath(ctx, stemBottom) {
        // Upward block arrow: head 28 wide, stem 12 wide.
        ctx.beginPath()
        ctx.moveTo(14, 1.2)
        ctx.lineTo(26.8, 13.2)
        ctx.lineTo(20, 13.2)
        ctx.lineTo(20, stemBottom)
        ctx.lineTo(8, stemBottom)
        ctx.lineTo(8, 13.2)
        ctx.lineTo(1.2, 13.2)
        ctx.closePath()
    }

    onPaint: {
        var ctx = getContext("2d")
        ctx.reset()
        ctx.save()
        ctx.translate(2, 2)
        ctx.scale(scaleFactor, scaleFactor)
        ctx.lineJoin = "round"
        ctx.lineCap = "round"
        ctx.strokeStyle = color
        ctx.fillStyle = color

        if (name === "shift" || name === "shiftOn") {
            arrowPath(ctx, 23.4)
            ctx.lineWidth = 2.6
            ctx.stroke()
            if (name === "shiftOn")
                ctx.fill()
        } else if (name === "capsLock") {
            arrowPath(ctx, 18.6)
            ctx.lineWidth = 2.6
            ctx.stroke()
            ctx.fill()
            ctx.fillRect(7.4, 22.6, 13.2, 3.6)
        } else if (name === "backspace") {
            ctx.lineWidth = 2.4
            var r = 3.4
            ctx.beginPath()
            ctx.moveTo(1.4, 12.5)
            ctx.lineTo(9.0, 1.4)
            ctx.lineTo(27.6 - r, 1.4)
            ctx.arcTo(27.6, 1.4, 27.6, 1.4 + r, r)
            ctx.lineTo(27.6, 23.6 - r)
            ctx.arcTo(27.6, 23.6, 27.6 - r, 23.6, r)
            ctx.lineTo(9.0, 23.6)
            ctx.closePath()
            ctx.stroke()
            ctx.lineWidth = 2.6
            ctx.beginPath()
            ctx.moveTo(13.6, 7.6)
            ctx.lineTo(22.6, 17.4)
            ctx.moveTo(22.6, 7.6)
            ctx.lineTo(13.6, 17.4)
            ctx.stroke()
        } else if (name === "return") {
            ctx.lineWidth = 2.4
            var rr = 3
            ctx.beginPath()
            ctx.moveTo(18.4, 1.6)
            ctx.lineTo(26.4 - rr, 1.6)
            ctx.arcTo(26.4, 1.6, 26.4, 1.6 + rr, rr)
            ctx.lineTo(26.4, 16.2 - rr)
            ctx.arcTo(26.4, 16.2, 26.4 - rr, 16.2, rr)
            ctx.lineTo(2.0, 16.2)
            ctx.moveTo(9.2, 9.0)
            ctx.lineTo(2.0, 16.2)
            ctx.lineTo(9.2, 23.4)
            ctx.stroke()
        } else if (name === "search") {
            // magnifying glass
            ctx.lineWidth = 2.2
            ctx.beginPath()
            ctx.arc(7.4, 7.4, 6.2, 0, Math.PI * 2, false)
            ctx.stroke()
            ctx.lineWidth = 2.6
            ctx.beginPath()
            ctx.moveTo(12.0, 12.0)
            ctx.lineTo(16.8, 16.8)
            ctx.stroke()
        } else if (name === "globe") {
            // outline, meridian, equator and two parallels
            ctx.lineWidth = 2.2
            ctx.beginPath()
            ctx.arc(17, 17, 15.6, 0, Math.PI * 2, false)
            ctx.stroke()
            ctx.beginPath()
            ctx.ellipse(10.2, 1.4, 13.6, 31.2)
            ctx.stroke()
            ctx.beginPath()
            ctx.moveTo(17, 1.4)
            ctx.lineTo(17, 32.6)
            ctx.moveTo(1.4, 17)
            ctx.lineTo(32.6, 17)
            ctx.moveTo(4.0, 9.4)
            ctx.lineTo(30.0, 9.4)
            ctx.moveTo(4.0, 24.6)
            ctx.lineTo(30.0, 24.6)
            ctx.stroke()
        } else if (name === "cut") {
            // scissors: two finger rings and two crossing blades
            ctx.lineWidth = 2.2
            ctx.beginPath()
            ctx.arc(6.0, 20.0, 4.2, 0, Math.PI * 2, false)
            ctx.stroke()
            ctx.beginPath()
            ctx.arc(20.0, 20.0, 4.2, 0, Math.PI * 2, false)
            ctx.stroke()
            ctx.beginPath()
            ctx.moveTo(8.6, 16.6)
            ctx.lineTo(19.6, 1.6)
            ctx.moveTo(17.4, 16.6)
            ctx.lineTo(6.4, 1.6)
            ctx.stroke()
        } else if (name === "copy") {
            // two sheets: the back one peeks out above and to the left
            ctx.lineWidth = 2.2
            ctx.beginPath()
            ctx.moveTo(1.2, 16.0)
            ctx.lineTo(1.2, 4.4)
            ctx.arcTo(1.2, 1.2, 4.4, 1.2, 3.2)
            ctx.lineTo(14.0, 1.2)
            ctx.stroke()
            ctx.beginPath()
            ctx.roundedRect(6.8, 6.8, 15.8, 18.0, 3, 3)
            ctx.stroke()
        } else if (name === "clipboard") {
            // board with a clip on top
            ctx.lineWidth = 2.2
            ctx.beginPath()
            ctx.roundedRect(1.4, 4.0, 19.2, 21.6, 3, 3)
            ctx.stroke()
            ctx.beginPath()
            ctx.roundedRect(6.2, 1.2, 9.6, 5.6, 1.6, 1.6)
            ctx.fill()
        } else if (name === "mic") {
            // capsule, the cradle under it, stem and base
            ctx.beginPath()
            ctx.roundedRect(6, 1.2, 10, 18.6, 5, 5)
            ctx.fill()
            ctx.lineWidth = 2.2
            ctx.beginPath()
            ctx.arc(11, 12.4, 8.6, 0, Math.PI, false)
            ctx.moveTo(11, 21)
            ctx.lineTo(11, 29.6)
            ctx.moveTo(6.4, 29.6)
            ctx.lineTo(15.6, 29.6)
            ctx.stroke()
        } else if (name === "clock") {
            // Circle, hands at about 10:10, same idea as the iPhone recents icon.
            ctx.lineWidth = 2.2
            ctx.beginPath()
            ctx.arc(13, 13, 11.2, 0, Math.PI * 2, false)
            ctx.stroke()
            ctx.beginPath()
            ctx.moveTo(13, 13)
            ctx.lineTo(13 - 4.3, 13 - 2.5)
            ctx.moveTo(13, 13)
            ctx.lineTo(13 + 6.1, 13 - 3.5)
            ctx.stroke()
        } else if (name === "emoji") {
            ctx.beginPath()
            ctx.arc(19.5, 19.5, 19.5, 0, Math.PI * 2, false)
            ctx.fill()
            ctx.fillStyle = cutout
            // eyes
            ctx.beginPath()
            ctx.ellipse(11.4, 9.2, 4.0, 6.6)   // x, y, w, h (bounding box)
            ctx.fill()
            ctx.beginPath()
            ctx.ellipse(23.6, 9.2, 4.0, 6.6)
            ctx.fill()
            // wide open grin
            ctx.beginPath()
            ctx.moveTo(6.6, 20.6)
            ctx.lineTo(32.4, 20.6)
            ctx.arc(19.5, 20.6, 12.9, 0, Math.PI, false)
            ctx.closePath()
            ctx.fill()
            // teeth
            ctx.fillStyle = color
            ctx.beginPath()
            ctx.moveTo(9.4, 22.6)
            ctx.lineTo(29.6, 22.6)
            ctx.lineTo(28.6, 25.4)
            ctx.lineTo(10.4, 25.4)
            ctx.closePath()
            ctx.fill()
        }
        ctx.restore()
    }
}
