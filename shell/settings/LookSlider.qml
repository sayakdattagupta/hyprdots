import QtQuick
import qs.common

// a setting of the look with a slider: shows the change while you drag, saves it when you let go
Setting {
    id: root
    required property string key
    property real from: 0
    property real to: 100
    property real step: 1
    property var show: v => String(v)
    property var pack: v => v       // from the slider to theme.conf
    property var unpack: v => v
    property bool dim: false
    property bool live: true
    Label { text: root.show(slider.shown); color: Theme.fgDim }
    below: Slider {
        id: slider
        width: parent.width; wheel: false
        from: root.from; to: root.to; step: root.step; jump: root.step; dim: root.dim
        value: root.unpack(LookState.number(root.key))
        function clean(v) { return Math.round(root.pack(v) * 1000) / 1000 }
        onMoved: v => { if (root.live) LookState.preview(root.key, clean(v)) }
        onReleased: v => LookState.set({ [root.key]: clean(v) })
    }
}
