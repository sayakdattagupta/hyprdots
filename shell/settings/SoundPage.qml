import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.common
import qs.drop

Page {
    id: page
    name: "Sound"
    onVisibleChanged: if (visible) Tone.load()
    Setting { title: "Devices and volume"; words: "speakers headphones microphone output input bluetooth mixer mute"
              below: Loader { width: parent.width; active: page.visible; visible: active; sourceComponent: Sound { width: parent?.width ?? 0 } } }
    Setting {
        id: noise
        readonly property var n: Tone.s.noise ?? ({ on: false, strength: 50 })
        readonly property string command: "sudo pacman -S noise-suppression-for-voice"
        title: "Remove noise from the microphone"; words: "fan keyboard background suppression calls rnnoise voice"
        tip: "For calls and recordings. The stricter it is, the more a quiet voice may be cut off"
        about: Tone.s.ready === false ? "Needs a package. Run:  " + command : ""
        Button { visible: Tone.s.ready === false; filled: true; text: "Copy"; onClicked: Quickshell.clipboardText = noise.command }
        Choices { visible: noise.n.on; options: [{ value: 20, text: "Light" }, { value: 50, text: "Normal" }, { value: 85, text: "Strict" }]; value: noise.n.strength; onChosen: v => Tone.run("noise", ["noise", v]) }
        Toggle { visible: Tone.s.ready ?? false; anchors.verticalCenter: parent.verticalCenter; on: noise.n.on; enabled: !Tone.busy; onToggled: on => Tone.run("noise", ["noise", on ? "on" : "off"]) }
    }
    Setting {
        id: eq
        title: "Equaliser"; tip: "Every device keeps its own"; words: "bass treble equalizer sound music tone"
        available: Tone.device !== ""
        about: { const d = Pipewire.defaultAudioSink; return d ? (d.description || d.name).replace(/^Built-in Audio /, "") : "" }
        property var gains: Tone.now.gains
        readonly property var kept: Tone.now.gains
        onKeptChanged: gains = kept
        readonly property var presets: [
            { text: "Flat", gains: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0] }, { text: "Bass", gains: [6, 5, 3.5, 1.5, 0, 0, 0, 0, 0, 0] }, { text: "Treble", gains: [0, 0, 0, 0, 0, 0.5, 2, 3.5, 5, 6] },
            { text: "Voice", gains: [-3, -2, -1, 0, 1.5, 3, 3.5, 2.5, 1, 0] }, { text: "Warm", gains: [3, 3, 2, 1, 0, 0, -1, -2, -3, -3] }, { text: "Laptop speakers", gains: [-6, -3, 2, 3, 1, 0, 1, 2, 2, 1] }]
        property Sender sender: Sender { command: v => [Run.root + "/bin/sound", "eq", Tone.device, ...v] }
        function keep(list) { gains = list; Tone.run("gains", ["eq", Tone.device, ...list, "keep"]) }
        Toggle { on: Tone.now.on; enabled: !Tone.busy; onToggled: on => Tone.run("eq", ["eq", Tone.device, on ? "on" : "off"]) }
        below: [
            Label { visible: Tone.error !== ""; width: parent.width; wrapMode: Text.Wrap; text: Tone.error; color: Theme.urgent; font.pixelSize: Theme.smallPx },
            Flow {
                width: parent.width; spacing: 8; visible: Tone.now.on
                Repeater {
                    model: eq.presets
                    Button {
                        required property var modelData
                        readonly property bool on: modelData.gains.every((g, i) => g === eq.gains[i])
                        filled: true; text: modelData.text; color: on ? Theme.accent : Theme.alpha(Theme.overlay, 0.45); ink: on ? Theme.onAccent : Theme.fg
                        onClicked: eq.keep(modelData.gains)
                    }
                }
            },
            Row {
                width: parent.width; visible: Tone.now.on; topPadding: 6
                Repeater {
                    model: ["31", "62", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]
                    EqBand {
                        required property string modelData
                        required property int index
                        width: parent.width / 10; text: modelData; value: eq.gains[index] ?? 0
                        onMoved: v => eq.sender.send(eq.gains.map((g, i) => i === index ? v : g))
                        onReleased: eq.keep(eq.gains.map((g, i) => i === index ? held : g))
                    }
                }
            }
        ]
    }
}
