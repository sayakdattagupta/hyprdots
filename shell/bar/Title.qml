import QtQuick
import Quickshell.Hyprland
import qs.common

Label {
    property real room: 400
    readonly property var window: Hyprland.activeToplevel
    readonly property string full: window && window.workspace?.focused ? window.title : ""
    text: full.length > 50 ? full.slice(0, 50) + "…" : full
    color: Theme.fgDim
    height: parent.height
    width: Math.min(implicitWidth, Math.max(0, room))
    elide: Text.ElideRight
}
