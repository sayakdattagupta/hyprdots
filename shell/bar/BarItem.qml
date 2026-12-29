import QtQuick
import qs.common

// symbol and text in the bar, with clicks and scrolling
Item {
    id: root
    property bool shown: true
    property string glyph
    property color glyphColor: Theme.accent
    property string text
    property color textColor: Theme.fg
    signal clicked(int button)
    signal scrolled(int steps)

    implicitWidth: row.implicitWidth
    implicitHeight: Theme.barHeight

    Row {
        id: row
        height: parent.height
        spacing: 8
        Label { visible: text !== ""; text: root.glyph; color: root.glyphColor; height: parent.height }
        Label { visible: text !== ""; text: root.text; color: root.textColor; height: parent.height }
    }
    MouseArea {
        anchors { fill: parent; leftMargin: -5; rightMargin: -5 }
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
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
