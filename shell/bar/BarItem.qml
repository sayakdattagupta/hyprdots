import QtQuick
import qs.common
import qs.drop

// symbol and text in the bar, with clicks and scrolling
Item {
    id: root
    property bool shown: true
    property string glyph
    property color glyphColor: Theme.accent
    property string text
    property color textColor: Theme.fg
    property bool active: false    // its dropdown is open
    property color lit: Theme.hover
    signal clicked(int button)
    signal scrolled(int steps)

    // Enter: left click. Shift+Enter: right click. M: middle click. Up and down: the wheel
    function steer(event: var): bool {
        if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) { if (!event.isAutoRepeat) { const right = event.modifiers & Qt.ShiftModifier; Drops.leave(() => clicked(right ? Qt.RightButton : Qt.LeftButton)) } }
        else if (event.key === Qt.Key_M) clicked(Qt.MiddleButton)
        else if (event.key === Qt.Key_Up || event.key === Qt.Key_Down) scrolled(event.key === Qt.Key_Up ? 1 : -1)
        else return false
        return true
    }
    implicitWidth: row.implicitWidth + 20
    implicitHeight: Theme.barHeight

    Rectangle {
        anchors { fill: parent; margins: Theme.round ? 3 : 0 }
        radius: Math.min(Theme.radius, height / 2)
        color: root.lit
        opacity: area.containsMouse || root.active ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.fade } }
    }
    Row {
        id: row
        anchors.horizontalCenter: parent.horizontalCenter
        height: parent.height
        spacing: 8
        BarLabel { visible: text !== ""; text: root.glyph; color: root.glyphColor; height: parent.height; font.pixelSize: Theme.barPx + 1 }
        BarLabel { visible: text !== ""; text: root.text; color: root.textColor; height: parent.height }
    }
    MouseArea {
        id: area
        // up to the edge of the screen, so it is easy to hit
        anchors { fill: parent; topMargin: Theme.barBottom ? 0 : -Theme.barMargin; bottomMargin: Theme.barBottom ? -Theme.barMargin : 0 }
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        property int turned: 0
        onClicked: mouse => root.clicked(mouse.button)
        onWheel: wheel => {   // touchpads send many small steps
            turned += wheel.angleDelta.y
            const steps = Math.trunc(turned / 120)
            if (steps) { turned -= steps * 120; root.scrolled(steps) }
        }
    }
}
