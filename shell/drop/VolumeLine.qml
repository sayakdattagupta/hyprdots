import QtQuick
import qs.common

// mute, slider and percentage of one device or program
Item {
    id: root
    required property var node
    property bool mic: false
    readonly property var audio: node?.audio ?? null
    readonly property bool muted: audio?.muted ?? false
    readonly property int percent: Math.round((audio?.volume ?? 0) * 100)
    width: parent?.width ?? 0; height: 30
    enabled: audio !== null

    function mute() { if (audio) audio.muted = !audio.muted }
    function nudge(by) { slider.nudge(by) }
    Button {
        id: button
        width: 30; height: parent.height
        text: root.mic ? (root.muted ? Theme.ic.mic_off : Theme.ic.mic) ?? "" : (root.muted ? Theme.ic.mute : slider.shown < 50 ? Theme.ic.vol_low : Theme.ic.vol) ?? ""
        ink: root.muted ? Theme.urgent : Theme.accent
        onClicked: root.mute()
    }
    Slider {
        id: slider
        anchors { left: button.right; right: number.left; leftMargin: 8; rightMargin: 4; verticalCenter: parent.verticalCenter }
        value: Math.min(100, root.percent)
        dim: root.muted
        onMoved: v => { if (!root.audio) return; if (root.muted) root.audio.muted = false; root.audio.volume = v / 100 }
    }
    Label { id: number; anchors.right: parent.right; width: 46; height: parent.height; horizontalAlignment: Text.AlignRight; color: Theme.fgDim
            text: (slider.dragging || slider.settling ? Math.round(slider.shown) : root.percent) + "%" }
}
