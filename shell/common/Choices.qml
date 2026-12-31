import QtQuick
import qs.common

// a few options next to each other, the chosen one is filled. options: [{ value, text }]. Without enough room they go into more lines
Rectangle {
    id: root
    property var options: []
    property var value
    signal chosen(var value)
    readonly property var wide: { const now = metrics.height + metrics.averageCharacterWidth; return now > 0 ? options.map(o => Math.ceil(metrics.advanceWidth(o.text)) + 20) : [] }      // measured again with another font
    readonly property real line: wide.reduce((all, w) => all + w, 0)
    readonly property real want: line
    implicitWidth: Math.min(line, Room.of(root)); implicitHeight: flow.height
    color: Theme.alpha(Theme.overlay, 0.45); radius: Theme.radiusSmall
    opacity: enabled ? 1 : 0.4
    FontMetrics { id: metrics; font.family: Theme.font; font.pixelSize: Theme.fontPx }
    Flow {
        id: flow
        width: root.width
        Repeater {
            model: root.options
            Rectangle {
                required property var modelData
                required property int index
                readonly property bool on: modelData.value === root.value
                width: root.wide[index] ?? 0; height: 28; radius: Theme.radiusSmall
                color: on ? Theme.accent : area.containsMouse ? Theme.hover : "transparent"
                Label { id: label; anchors.centerIn: parent; text: modelData.text; color: parent.on ? Theme.onAccent : Theme.fg }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: if (!parent.on) root.chosen(modelData.value) }
            }
        }
    }
}
