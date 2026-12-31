import QtQuick
import qs.common

// mute, slider and percentage of one device or program
Item {
    id: root
    required property var node
    property bool mic: false
    property alias slider: slider
    property alias button: mute.filled   // looks like a button
    readonly property var audio: node?.audio ?? null
    readonly property bool muted: audio?.muted ?? false
    readonly property int percent: Math.round((audio?.volume ?? 0) * 100)
    width: parent?.width ?? 0; height: 30
    enabled: audio !== null

    function toggle() { if (audio) audio.muted = !audio.muted }
    function nudge(by) { slider.nudge(by) }
    Button {
        id: mute
        width: 32; height: 28; anchors.verticalCenter: parent.verticalCenter
        text: root.mic ? (root.muted ? Theme.ic.mic_off : Theme.ic.mic) ?? "" : (root.muted ? Theme.ic.mute : slider.shown < 50 ? Theme.ic.vol_low : Theme.ic.vol) ?? ""
        ink: root.muted ? Theme.urgent : Theme.accent
        onClicked: root.toggle()
    }
    Slider {
        id: slider
        anchors { left: mute.right; right: number.left; leftMargin: 8; rightMargin: 4; verticalCenter: parent.verticalCenter }
        value: Math.min(100, root.percent)
        dim: root.muted
        onMoved: v => { if (!root.audio) return; if (root.muted) root.audio.muted = false; root.audio.volume = v / 100 }
    }
    Label { id: number; anchors.right: parent.right; width: 46; height: parent.height; horizontalAlignment: Text.AlignRight; color: Theme.fgDim
            text: (slider.dragging || slider.settling ? Math.round(slider.shown) : root.percent) + "%" }
}
