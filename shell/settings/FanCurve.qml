import QtQuick
import qs.common

// eight points to drag: temperature to the right, fan speed up. The red line is the least the firmware allows
Item {
    id: root
    property string curve          // "50:0 57:8 ..."
    property var points: parse(curve)
    readonly property var least: [[70, 24], [80, 29], [90, 52], [100, 78]]
    property int held: -1
    property real now: 0           // temperature right now
    readonly property bool fine: least.every(([t, p]) => at(t) >= p)
    signal changed(string curve)
    implicitHeight: 230
    onCurveChanged: if (held < 0) points = parse(curve)
    onPointsChanged: paper.requestPaint()
    onNowChanged: paper.requestPaint()

    function parse(text) { return (text || "").split(" ").map(p => p.split(":").map(Number)).filter(p => p.length === 2) }
    function at(t) {
        const c = points
        if (!c.length) return 0
        if (t <= c[0][0]) return c[0][1]
        for (let i = 1; i < c.length; i++) if (t <= c[i][0]) return c[i - 1][1] + (c[i][1] - c[i - 1][1]) * (t - c[i - 1][0]) / (c[i][0] - c[i - 1][0])
        return c[c.length - 1][1]
    }
    readonly property real leftPad: 44
    readonly property real wide: width - leftPad - 12
    readonly property real tall: height - 34
    function px(t) { return leftPad + (t - 20) / 80 * wide }
    function py(p) { return 8 + (100 - p) / 100 * tall }

    Canvas {
        id: paper
        anchors.fill: parent
        onWidthChanged: requestPaint()
        Connections { target: Theme; function onTChanged() { paper.requestPaint() } }
        onPaint: {
            const c = getContext("2d")
            c.reset()
            c.lineWidth = 1; c.strokeStyle = Theme.overlay; c.fillStyle = Theme.muted; c.font = (Theme.fontPx - 4) + "px '" + Theme.font + "'"
            for (let p = 0; p <= 100; p += 25) { c.beginPath(); c.moveTo(root.leftPad, root.py(p)); c.lineTo(root.leftPad + root.wide, root.py(p)); c.stroke(); c.fillText(p + "%", 2, root.py(p) + 4) }
            for (let t = 20; t <= 100; t += 20) { c.beginPath(); c.moveTo(root.px(t), root.py(0)); c.lineTo(root.px(t), root.py(100)); c.stroke(); c.fillText(t + "°", root.px(t) - 10, root.height - 6) }
            if (root.now > 20) { c.strokeStyle = Theme.muted; c.beginPath(); c.moveTo(root.px(root.now), root.py(0)); c.lineTo(root.px(root.now), root.py(100)); c.stroke() }
            c.strokeStyle = Theme.urgent; c.setLineDash([4, 4]); c.beginPath()
            root.least.forEach(([t, p], i) => i ? c.lineTo(root.px(t), root.py(p)) : c.moveTo(root.px(t), root.py(p))); c.stroke(); c.setLineDash([])
            if (!root.points.length) return
            c.strokeStyle = root.fine ? Theme.accent : Theme.urgent; c.lineWidth = 2; c.beginPath()
            c.moveTo(root.px(20), root.py(root.points[0][1]))
            for (const [t, p] of root.points) c.lineTo(root.px(t), root.py(p))
            c.lineTo(root.px(100), root.py(root.points[root.points.length - 1][1])); c.stroke()
        }
    }
    Repeater {
        model: root.points.length
        Rectangle {
            id: dot
            required property int index
            readonly property var p: root.points[index] ?? [0, 0]
            x: root.px(p[0]) - 7; y: root.py(p[1]) - 7
            width: 14; height: 14; radius: Theme.radius ? 7 : 0
            color: area.containsMouse || area.pressed ? Theme.accent : Theme.bg
            border { width: 2; color: root.fine ? Theme.accent : Theme.urgent }
            MouseArea {
                id: area
                anchors { fill: parent; margins: -5 }
                hoverEnabled: true; preventStealing: true; cursorShape: Qt.SizeAllCursor
                onPressed: root.held = dot.index
                onPositionChanged: mouse => {
                    if (!pressed) return
                    const at = mapToItem(root, mouse.x, mouse.y), i = dot.index, next = root.points.map(q => [...q])
                    const lowT = i ? next[i - 1][0] + 1 : 20, highT = i < 7 ? next[i + 1][0] - 1 : 100
                    const lowP = i ? next[i - 1][1] : 0, highP = i < 7 ? next[i + 1][1] : 100
                    next[i] = [Math.max(lowT, Math.min(highT, Math.round(20 + (at.x - root.leftPad) / root.wide * 80))),
                               Math.max(lowP, Math.min(highP, Math.round(100 - (at.y - 8) / root.tall * 100)))]
                    root.points = next
                }
                onReleased: {
                    root.held = -1
                    if (root.fine) root.changed(root.points.map(q => q.join(":")).join(" "))
                }
            }
            Label { visible: area.containsMouse || area.pressed; anchors { bottom: parent.top; bottomMargin: 4; horizontalCenter: parent.horizontalCenter } text: dot.p[0] + "° " + dot.p[1] + "%"; font.pixelSize: Theme.fontPx - 3 }
        }
    }
    Label { visible: !root.fine && root.held < 0; anchors { right: parent.right; bottom: parent.bottom; bottomMargin: 26; rightMargin: 14 }
            text: "Below the red line, not saved"; color: Theme.urgent; font.pixelSize: Theme.fontPx - 3 }
}
