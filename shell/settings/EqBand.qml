import QtQuick
import qs.common

// one band of the equaliser: drag it, or press Enter and use up and down
Item {
    id: root
    property string text
    property real value: 0
    property real most: 12
    property bool carried: false       // with the keyboard
    property real held: 0
    readonly property bool dragging: area.pressed || carried
    readonly property real shown: dragging ? held : value
    readonly property real mid: track.y + track.height / 2
    signal moved(real value)
    signal released()
    function take(v) { v = Math.max(-most, Math.min(most, Math.round(v * 2) / 2)); if (v !== held) { held = v; moved(v) } }
    function steer(event: var): bool {
        const enter = [Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)
        if (!carried) { if (enter && !event.isAutoRepeat) { held = value; carried = true } return enter }
        const by = { [Qt.Key_Up]: 1, [Qt.Key_Down]: -1 }[event.key] ?? 0
        if (by) take(held + by)
        else if (enter || [Qt.Key_Escape, Qt.Key_Tab, Qt.Key_Backtab, Qt.Key_Left, Qt.Key_Right].includes(event.key)) { released(); carried = false; return enter || event.key === Qt.Key_Escape }
        return true
    }
    implicitHeight: 190
    Label { width: parent.width; height: 20; horizontalAlignment: Text.AlignHCenter; text: root.dragging || area.containsMouse || root.shown !== 0 ? (root.shown > 0 ? "+" : "") + root.shown : ""; font.pixelSize: Theme.smallPx; color: Theme.fgDim }
    Rectangle { id: track; anchors.horizontalCenter: parent.horizontalCenter; y: 24; width: 6; height: 138; color: Theme.overlay }
    Rectangle { x: track.x; width: 6; color: Theme.accent; y: Math.min(root.mid, knob.y + knob.height / 2); height: Math.abs(root.mid - knob.y - knob.height / 2) }
    Rectangle { id: knob; anchors.horizontalCenter: parent.horizontalCenter; width: 22; height: 10; color: root.dragging ? Theme.accent : Theme.fg; y: root.mid - height / 2 - root.shown / root.most * (track.height - height) / 2 }
    Label { width: parent.width; y: 168; height: 20; horizontalAlignment: Text.AlignHCenter; text: root.text; font.pixelSize: Theme.smallPx; color: Theme.fgDim }
    MouseArea {
        id: area
        anchors { fill: track; leftMargin: -14; rightMargin: -14; topMargin: -6; bottomMargin: -6 }
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor; preventStealing: true
        function at(y) { root.take((track.height / 2 - (y - 6)) / ((track.height - knob.height) / 2) * root.most) }
        onPressed: mouse => { root.held = root.value; at(mouse.y) }
        onPositionChanged: mouse => { if (pressed) at(mouse.y) }
        onReleased: root.released()
        onDoubleClicked: { root.take(0); root.released() }
    }
}
