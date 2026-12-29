import QtQuick
import QtQuick.Effects
import qs.common

// the box every menu, dropdown and notification is drawn in: background, line, shadow and how it moves
Item {
    id: root
    property bool shown: true
    property int from: 0           // where it slides in from: -1 above, 1 below
    property color line: Theme.lineColor
    property real pad: 18
    readonly property real inset: pad + Theme.line
    readonly property bool gone: opacity === 0
    default property alias content: inner.data
    property alias inner: inner

    opacity: shown ? 1 : 0
    scale: Theme.motion === "popin" && !shown ? 0.95 : 1
    transform: Translate {
        y: Theme.motion === "slide" && !root.shown ? root.from * 14 : 0
        Behavior on y { NumberAnimation { duration: Theme.slow; easing.type: Theme.curve; easing.overshoot: Theme.overshoot } }
    }
    Behavior on opacity { id: fading; NumberAnimation { duration: Theme.fade; easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: Theme.slow; easing.type: Theme.curve; easing.overshoot: Theme.overshoot } }
    function hideNow() { fading.enabled = false; shown = false; fading.enabled = true }

    RectangularShadow {
        anchors.fill: back
        visible: Theme.shadow
        radius: back.radius; blur: 28; spread: 0; offset: Qt.vector2d(0, 8)
        color: Qt.rgba(0, 0, 0, 0.36)
    }
    Rectangle {
        id: back
        anchors.fill: parent
        color: Theme.popup
        border { width: Theme.line; color: root.line }
        radius: Theme.radius
    }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; hoverEnabled: true }   // nothing falls through
    Item { id: inner; anchors { fill: parent; margins: root.inset } }
}
