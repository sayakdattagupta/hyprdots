import QtQuick
import Quickshell.Hyprland
import qs.common

Row {
    id: root
    required property string screenName
    property string mode: ""
    readonly property bool dots: Theme.t.ws_style === "dots"
    height: parent.height

    Connections {
        target: Hyprland
        function onRawEvent(event) { if (event.name === "submap") root.mode = event.data }
    }
    Repeater {
        model: Hyprland.workspaces.values.filter(w => w.id > 0 && w.monitor?.name === root.screenName).sort((a, b) => a.id - b.id)
        Rectangle {
            required property var modelData
            readonly property bool here: modelData.focused
            height: root.height
            width: number.implicitWidth + 14
            color: modelData.urgent ? Theme.urgent : here && !root.dots ? Theme.accent : "transparent"
            Label {
                id: number
                anchors.centerIn: parent
                text: root.dots ? (parent.here ? Theme.ic.ws_active : Theme.ic.ws_occupied) : modelData.name
                color: modelData.urgent ? Theme.onAccent : parent.here ? (root.dots ? Theme.accent : Theme.onAccent) : Theme.fgDim
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + modelData.id + " })")
            }
        }
    }
    Rectangle {
        visible: root.mode !== ""
        height: root.height; width: modeText.implicitWidth + 16
        color: Theme.warn
        Label { id: modeText; anchors.centerIn: parent; text: root.mode; color: Theme.onAccent }
    }
}
