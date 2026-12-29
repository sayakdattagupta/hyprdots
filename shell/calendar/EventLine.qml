import QtQuick
import qs.common

// one event in a list: its calendar's colour, title, time and place
Item {
    id: root
    required property var event
    required property string day
    signal clicked()
    readonly property bool over: !event.allDay && (day < Dates.today || day === Dates.today && event.last === day && event.to <= Dates.minute && event.end !== "00:00")
    width: parent?.width ?? 0; height: 44
    opacity: over ? 0.5 : 1
    Rectangle { anchors.fill: parent; color: area.containsMouse ? Theme.hover : Theme.card }
    Rectangle { width: 3; height: parent.height; color: Dates.colour(root.event.cal) }
    Label { x: 12; y: 3; width: parent.width - 20; height: 21; text: root.event.title; elide: Text.ElideRight }
    Label { x: 12; y: 22; width: parent.width - 20; height: 18; text: [Dates.when(root.event, root.day), root.event.place.replace(/\s+/g, " ")].filter(t => t).join("   "); color: Theme.fgDim; font.pixelSize: Theme.smallPx; elide: Text.ElideRight }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
