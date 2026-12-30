import QtQuick
import qs.common

// the glass of the scanner, small, with a frame around what is scanned. Drag to draw a new one, or drag its inside, edges and corners
Item {
    id: root
    property var area: [0, 0, 100, 150]      // left, top, width, height in millimetres
    property real glassWidth: 210
    property real glassHeight: 297
    property string picture: ""
    signal changed(var area)
    readonly property real k: Math.min(300 / glassWidth, 420 / glassHeight)
    property var now: area
    property bool carried: false
    onAreaChanged: if (!hand.pressed && !carried) now = area
    width: Math.round(glassWidth * k); height: Math.round(glassHeight * k)
    function put(l: real, t: real, w: real, b: real): void {
        w = Math.max(10, Math.min(glassWidth, w)); b = Math.max(10, Math.min(glassHeight, b))
        now = [Math.max(0, Math.min(glassWidth - w, l)), Math.max(0, Math.min(glassHeight - b, t)), w, b].map(v => Math.round(v * 2) / 2)
    }
    // Enter takes the frame, arrows move it, with shift they change its size, Enter puts it down
    function steer(event: var): bool {
        const enter = [Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)
        if (!carried) { if (enter && !event.isAutoRepeat) carried = true; return enter }
        const [dx, dy] = { [Qt.Key_Left]: [-2, 0], [Qt.Key_Right]: [2, 0], [Qt.Key_Up]: [0, -2], [Qt.Key_Down]: [0, 2] }[event.key] ?? [0, 0]
        if (dx || dy) { if (event.modifiers & Qt.ShiftModifier) put(now[0], now[1], Math.min(glassWidth - now[0], now[2] + dx), Math.min(glassHeight - now[1], now[3] + dy)); else put(now[0] + dx, now[1] + dy, now[2], now[3]) }
        else if (event.key === Qt.Key_Escape) { carried = false; now = area }
        else if (enter || event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) { carried = false; changed(now); return enter }
        return true
    }

    Rectangle { anchors.fill: parent; color: Theme.alpha(Theme.overlay, 0.35); border { width: 1; color: Theme.overlay } }
    Image { anchors.fill: parent; source: root.picture ? "file://" + root.picture : ""; fillMode: Image.Stretch; asynchronous: true; cache: false }
    Repeater {   // darker around it
        model: [[0, 0, root.width, frame.y], [0, frame.y + frame.height, root.width, root.height - frame.y - frame.height], [0, frame.y, frame.x, frame.height], [frame.x + frame.width, frame.y, root.width - frame.x - frame.width, frame.height]]
        Rectangle { required property var modelData; x: modelData[0]; y: modelData[1]; width: modelData[2]; height: modelData[3]; color: Qt.rgba(0, 0, 0, 0.55) }
    }
    Rectangle {
        id: frame
        x: root.now[0] * root.k; y: root.now[1] * root.k; width: root.now[2] * root.k; height: root.now[3] * root.k
        color: "transparent"; border { width: root.carried ? 3 : 2; color: Theme.accent }
        Rectangle { anchors { fill: parent; margins: parent.border.width } color: "transparent"; border { width: 1; color: Qt.rgba(0, 0, 0, 0.7) } }   // to be seen on white paper too
        Repeater { model: 4; Rectangle { required property int index; width: 8; height: 8; color: Theme.accent; x: index % 2 ? parent.width - width : 0; y: index > 1 ? parent.height - height : 0 } }
    }
    MouseArea {
        id: hand
        anchors.fill: parent; hoverEnabled: true; preventStealing: true
        property var grip: null
        property var from: null
        property point start
        function at(x: real, y: real): var {      // what is under the pointer: edges, the inside, or nothing
            const near = 9, l = Math.abs(x - frame.x) < near, r = Math.abs(x - frame.x - frame.width) < near, t = Math.abs(y - frame.y) < near, b = Math.abs(y - frame.y - frame.height) < near
            const inX = x > frame.x - near && x < frame.x + frame.width + near, inY = y > frame.y - near && y < frame.y + frame.height + near
            if (!inX || !inY) return { fresh: true }
            return l || r || t || b ? { l: l && !r, r, t: t && !b, b } : { move: true }
        }
        readonly property var over: containsMouse && !pressed ? at(mouseX, mouseY) : grip
        cursorShape: !over || over.fresh ? Qt.CrossCursor : over.move ? Qt.SizeAllCursor : (over.l || over.r) && (over.t || over.b) ? (over.l === over.t ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor) : over.l || over.r ? Qt.SizeHorCursor : Qt.SizeVerCursor
        onPressed: mouse => { grip = at(mouse.x, mouse.y); start = Qt.point(mouse.x, mouse.y); from = root.now }
        onPositionChanged: mouse => {
            if (!pressed || !grip) return
            const dx = (mouse.x - start.x) / root.k, dy = (mouse.y - start.y) / root.k, [l, t, w, b] = from
            if (grip.move) return root.put(l + dx, t + dy, w, b)
            const x = Math.max(0, Math.min(root.width, mouse.x)) / root.k, y = Math.max(0, Math.min(root.height, mouse.y)) / root.k
            if (grip.fresh) { if (Math.abs(dx) + Math.abs(dy) < 4) return; const sx = start.x / root.k, sy = start.y / root.k; return root.put(Math.min(sx, x), Math.min(sy, y), Math.abs(x - sx), Math.abs(y - sy)) }
            const left = grip.l ? Math.min(x, l + w - 10) : l, upper = grip.t ? Math.min(y, t + b - 10) : t
            root.put(left, upper, (grip.r ? Math.max(x, l + 10) : l + w) - left, (grip.b ? Math.max(y, t + 10) : t + b) - upper)
        }
        onReleased: { grip = null; root.changed(root.now) }
    }
}
