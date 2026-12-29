import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.common

Row {
    id: root
    spacing: 10
    leftPadding: 10; rightPadding: 10
    height: Theme.barHeight
    readonly property bool shown: SystemTray.items.values.length > 0

    Repeater {
        model: SystemTray.items
        IconImage {
            id: icon
            required property var modelData
            anchors.verticalCenter: parent.verticalCenter
            implicitSize: Math.round(Theme.barHeight * 0.6)
            source: modelData.icon
            QsMenuAnchor {
                id: menu
                menu: icon.modelData.menu
                anchor { item: icon; edges: Theme.barBottom ? Edges.Top : Edges.Bottom; gravity: Theme.barBottom ? Edges.Top : Edges.Bottom }
            }
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                onClicked: mouse => {
                    const item = icon.modelData
                    if (mouse.button === Qt.MiddleButton) item.secondaryActivate()
                    else if (mouse.button === Qt.RightButton || item.onlyMenu) { if (item.hasMenu) menu.open() }
                    else item.activate()
                }
                onWheel: wheel => icon.modelData.scroll(wheel.angleDelta.y, false)
            }
        }
    }
}
