import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import qs.common

// shows the new value after a volume, brightness or keyboard light key
PanelWindow {
    id: root
    property string what: ""
    property int brightness: 0
    property var light: ({ level: 0, max: 3 })
    readonly property var sink: Pipewire.defaultAudioSink?.audio ?? null
    readonly property var mic: Pipewire.defaultAudioSource?.audio ?? null
    PwObjectTracker { objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource] }

    readonly property bool off: what === "volume" ? sink?.muted ?? false : what === "microphone" ? mic?.muted ?? false : false
    readonly property int value: what === "volume" ? Math.round((sink?.volume ?? 0) * 100) : what === "microphone" ? Math.round((mic?.volume ?? 0) * 100)
                                 : what === "brightness" ? brightness : Math.round(light.level / Math.max(1, light.max) * 100)
    readonly property string glyph: (what === "volume" ? (off ? Theme.ic.mute : value < 50 ? Theme.ic.vol_low : Theme.ic.vol) : what === "microphone" ? (off ? Theme.ic.mic_off : Theme.ic.mic)
                                     : what === "brightness" ? Theme.ic.bright : Theme.ic.keyboard) ?? ""
    readonly property string words: off ? "Muted" : what === "keyboard" ? (light.max === 3 ? ["Off", "Low", "Mid", "High"][light.level] : light.level + " of " + light.max) : value + "%"

    function show(kind) {
        const name = Hyprland.focusedMonitor?.name
        if (box.gone) screen = Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0]
        what = kind; box.shown = true; rest.restart()
        if (kind === "brightness") again.restart()
    }
    function look() { Run.job(["brightness"], "", (ok, text) => { if (ok) brightness = parseInt(text) || brightness }) }
    Timer { id: rest; interval: 1300; onTriggered: box.shown = false }
    Timer { id: again; interval: 40; onTriggered: { root.look(); if (rest.running) late.restart() } }
    Timer { id: late; interval: 120; onTriggered: root.look() }   // when the key is held the last step comes a little later

    visible: !box.gone || box.shown
    color: "transparent"
    anchors { bottom: true }
    margins { bottom: 80 }
    exclusionMode: ExclusionMode.Ignore
    implicitWidth: 380; implicitHeight: 120
    mask: Region {}
    WlrLayershell.namespace: "hyprdots-osd"
    WlrLayershell.layer: WlrLayer.Overlay

    Panel {
        id: box
        shown: false
        from: 1
        pad: 14
        anchors.centerIn: parent
        width: 320; height: 58
        Label { id: symbol; width: 30; height: parent.height; text: root.glyph; color: root.off ? Theme.muted : Theme.accent }
        Rectangle {
            anchors { left: symbol.right; leftMargin: 6; right: number.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            height: 6; color: Theme.overlay
            Rectangle { width: parent.width * Math.min(100, root.value) / 100; height: 6; color: root.off ? Theme.muted : root.value > 100 ? Theme.urgent : Theme.accent
                        Behavior on width { NumberAnimation { duration: Theme.fade } } }
        }
        Label { id: number; anchors.right: parent.right; width: 62; height: parent.height; horizontalAlignment: Text.AlignRight; text: root.words }
    }
    Connections { target: Privacy; function onKeyboardLight(level, max) { root.light = { level, max }; root.show("keyboard") } }
    component Key: GlobalShortcut { appid: "hyprdots" }
    Key { name: "show-volume"; description: "Show the volume"; onPressed: root.show("volume") }
    Key { name: "show-microphone"; description: "Show the microphone"; onPressed: root.show("microphone") }
    Key { name: "show-brightness"; description: "Show the brightness"; onPressed: root.show("brightness") }
    Key { name: "media-play"; description: "Play or pause"; onPressed: Media.main?.togglePlaying() }
    Key { name: "media-next"; description: "Next track"; onPressed: Media.main?.next() }
    Key { name: "media-previous"; description: "Previous track"; onPressed: Media.main?.previous() }
}
