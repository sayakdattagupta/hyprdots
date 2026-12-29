import QtQuick
import qs.common

// a piece of the bar with its own background. In the full and floating bar the background belongs to the bar
Rectangle {
    id: root
    default property alias content: row.data
    property alias spacing: row.spacing
    property real pad: 0
    readonly property bool alone: Theme.barStyle === "islands"
    height: Theme.barHeight
    width: row.implicitWidth + 2 * pad
    visible: row.implicitWidth > 0
    color: alone ? Theme.bar : "transparent"
    radius: Math.min(Theme.radius, height / 2)
    border { width: alone && Theme.thin ? 1 : 0; color: Theme.alpha(Theme.overlay, 0.55) }
    Behavior on width { NumberAnimation { duration: Theme.fade; easing.type: Easing.OutCubic } }
    clip: true
    Row { id: row; x: root.pad; height: parent.height }
}
