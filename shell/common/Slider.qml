import QtQuick
import qs.common

// drag, click or scroll. moved() while it changes, released() when you let go
Item {
    id: root
    property real from: 0
    property real to: 100
    property real step: 1
    property real jump: 5          // scrolling and arrow keys
    property real value: 0         // what is set elsewhere, ignored while dragging
    property bool dim: false
    property bool wheel: true      // off where the page itself scrolls
    property real held: 0
    property bool settling: false  // after letting go, until the outside value has caught up
    readonly property bool dragging: area.pressed
    readonly property real shown: dragging || settling ? held : value
    readonly property real part: Math.max(0, Math.min(1, (shown - from) / (to - from)))
    signal moved(real value)
    signal released(real value)

    implicitWidth: 200
    implicitHeight: 24
    opacity: enabled ? 1 : 0.4

    function snap(v) { return Math.max(from, Math.min(to, Math.round(v / step) * step)) }
    function take(v) { v = snap(v); if (v === held && (dragging || settling)) return; held = v; moved(v) }
    function settle() { settling = true; quiet.restart() }
    function nudge(steps) { held = shown; settling = true; take(shown + steps * jump); released(held); quiet.restart() }
    // with the keyboard: released() comes when the keys rest, not for every step
    function steer(event: var): bool {
        const by = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Minus]: -1, [Qt.Key_Plus]: 1 }[event.key]
        if (!by || event.modifiers & Qt.ControlModifier) return false
        held = shown; settling = true; take(shown + by * jump * (event.modifiers & Qt.ShiftModifier ? 3 : 1)); quiet.restart(); rest.restart()
        return true
    }
    Timer { id: rest; interval: 300; onTriggered: root.released(root.held) }
    onValueChanged: if (settling && Math.abs(value - held) < step) settling = false
    Timer { id: quiet; interval: 1500; onTriggered: root.settling = false }

    Rectangle {
        width: parent.width; height: 6; anchors.verticalCenter: parent.verticalCenter
        color: Theme.overlay; radius: Theme.round ? 3 : 0
        Rectangle { width: knob.x + knob.width / 2; height: 6; radius: parent.radius; color: root.dim ? Theme.muted : Theme.accent }
    }
    Rectangle {
        id: knob
        x: root.part * (root.width - width); anchors.verticalCenter: parent.verticalCenter
        width: Theme.round ? 16 : 10; height: Theme.round ? 16 : 20; radius: Theme.round ? 8 : 0
        scale: area.pressed ? 1.15 : area.containsMouse ? 1.08 : 1
        Behavior on scale { NumberAnimation { duration: Theme.fade } }
        color: root.dim ? Theme.fgDim : Theme.round ? Theme.accent : Theme.fg
        border { width: Theme.round ? 3 : 0; color: Theme.bg }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        preventStealing: true
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        property real turned: 0
        function at(x) { return root.from + (x - 5) / (root.width - 10) * (root.to - root.from) }
        onPressed: mouse => { root.held = root.value; root.take(at(mouse.x)) }
        onPositionChanged: mouse => { if (pressed) root.take(at(mouse.x)) }
        onReleased: { root.settle(); root.released(root.held) }
        onCanceled: { root.settle(); root.released(root.held) }   // something took the pointer away: keep what you see
        onWheel: wheel => {
            if (!root.wheel) { wheel.accepted = false; return }
            turned += wheel.angleDelta.y
            const steps = Math.trunc(turned / 120)
            if (steps) { turned -= steps * 120; root.nudge(steps) }
        }
    }
}
