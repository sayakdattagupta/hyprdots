import QtQuick
import qs.common

// how full something is. parts: [{ size, color }], or one value
Rectangle {
    id: root
    property real total: 1
    property var parts: []
    width: parent?.width ?? 0; height: 10
    color: Theme.alpha(Theme.overlay, 0.6)
    Row {
        Repeater { model: root.parts; Rectangle { required property var modelData; height: root.height; width: Math.max(modelData.size > 0 ? 2 : 0, root.width * Math.min(1, modelData.size / Math.max(1, root.total))); color: modelData.color } }
    }
}
