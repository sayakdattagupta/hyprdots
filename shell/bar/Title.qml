import QtQuick
import Quickshell.Hyprland
import qs.common

BarLabel {
    property real room: 400
    readonly property var window: Hyprland.activeToplevel
    readonly property string full: window && window.workspace?.focused ? window.title : ""
    visible: full !== ""
    text: full.length > 50 ? full.slice(0, 50) + "…" : full
    color: Theme.fgDim
    height: parent?.height ?? 0
    leftPadding: 8; rightPadding: 14
    width: Math.min(implicitWidth, Math.max(0, room))
    elide: Text.ElideRight
}
