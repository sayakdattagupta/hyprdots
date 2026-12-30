import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.common
import qs.drop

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
                onClosed: Drops.bar = ""
                menu: icon.modelData.menu
                anchor { item: icon; edges: Theme.barBottom ? Edges.Top : Edges.Bottom; gravity: Theme.barBottom ? Edges.Top : Edges.Bottom }
            }
            MouseArea {
                function steer(event: var): bool {
                    if (![Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) return false
                    const item = icon.modelData
                    if (event.isAutoRepeat) return true
                    if (event.modifiers & Qt.ShiftModifier || item.onlyMenu) { if (item.hasMenu) menu.open() }
                    else Drops.leave(() => item.activate())
                    return true
                }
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
