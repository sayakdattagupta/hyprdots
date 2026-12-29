import QtQuick
import Quickshell.Hyprland
import qs.common

Row {
    id: root
    required property string screenName
    property string mode: ""
    readonly property bool dots: Theme.t.ws_style === "dots"
    readonly property real inset: Theme.round ? 3 : 0
    height: parent?.height ?? 0
    leftPadding: inset; rightPadding: inset
    spacing: Theme.round ? 2 : 0

    Connections {
        target: Hyprland
        function onRawEvent(event) { if (event.name === "submap") root.mode = event.data }
    }
    Repeater {
        model: Hyprland.workspaces.values.filter(w => w.id > 0 && w.monitor?.name === root.screenName).sort((a, b) => a.id - b.id)
        Item {
            id: item
            required property var modelData
            readonly property bool here: modelData.focused
            height: root.height
            width: Theme.round ? Math.max(number.implicitWidth + 16, here && !root.dots ? 36 : 26) : number.implicitWidth + 16
            Behavior on width { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } }
            Rectangle {
                anchors { fill: parent; topMargin: root.inset; bottomMargin: root.inset }
                radius: Math.min(Theme.radius, height / 2)
                color: item.modelData.urgent ? Theme.urgent : item.here && !root.dots ? Theme.accent : area.containsMouse ? Theme.hover : "transparent"
                Behavior on color { ColorAnimation { duration: Theme.fade } }
            }
            Label {
                id: number
                anchors.centerIn: parent
                text: root.dots ? (item.here ? Theme.ic.ws_active : Theme.ic.ws_occupied) : item.modelData.name
                font { pixelSize: Theme.fontPx - 1; bold: item.here && !root.dots }
                color: item.modelData.urgent ? Theme.onAccent : item.here ? (root.dots ? Theme.accent : Theme.onAccent) : Theme.fgDim
            }
            MouseArea {
                id: area
                anchors { fill: parent; topMargin: Theme.barBottom ? 0 : -Theme.barMargin; bottomMargin: Theme.barBottom ? -Theme.barMargin : 0 }
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + item.modelData.id + " })")
            }
        }
    }
    Item {
        visible: root.mode !== ""
        height: root.height; width: modeText.implicitWidth + 20
        Rectangle { anchors { fill: parent; topMargin: root.inset; bottomMargin: root.inset } radius: Math.min(Theme.radius, height / 2); color: Theme.warn }
        Label { id: modeText; anchors.centerIn: parent; text: root.mode; color: Theme.onAccent; font.pixelSize: Theme.fontPx - 1 }
    }
}
