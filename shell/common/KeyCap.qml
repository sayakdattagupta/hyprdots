import QtQuick
import qs.common

// one key, drawn like a key
Rectangle {
    property string text
    readonly property bool plain: text === "…"
    width: Math.max(26, label.implicitWidth + 14); height: 24
    radius: Theme.radiusSmall
    color: plain ? "transparent" : Theme.alpha(Theme.overlay, 0.55)
    border { width: plain ? 0 : 1; color: Theme.overlay }
    Label { id: label; anchors.centerIn: parent; text: parent.text; font.pixelSize: Theme.smallPx }
}
