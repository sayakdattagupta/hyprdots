import QtQuick
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.common

Column {
    id: root
    width: 400
    readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio || Privacy.isMic(n))
    readonly property var sinks: nodes.filter(n => n.type === PwNodeType.AudioSink && !Outputs.isMulti(n) && (usable(n, Pipewire.defaultAudioSink) || Outputs.several && Outputs.chosen.includes(n.name)))
    readonly property var sources: nodes.filter(n => Privacy.isMic(n) && usable(n, Pipewire.defaultAudioSource))
    property var unplugged: []     // sockets with nothing in them. PipeWire's own list does not say, so ask pactl when a device comes or goes

    PwObjectTracker { objects: Pipewire.nodes.values }
    function usable(n, now) { return n === now || !unplugged.includes(n.name) }
    function device(n) {
        const text = (n.description || n.nickname || n.name).replace(/^Built-in Audio /, "")
        return text.charAt(0).toUpperCase() + text.slice(1)
    }
    Process {
        id: ports
        command: ["sh", "-c", "pactl -f json list sinks; echo; pactl -f json list sources"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const out = []
                for (const part of text.split("\n").filter(l => l.startsWith("["))) {
                    try {
                        for (const d of JSON.parse(part)) {
                            const port = (d.ports ?? []).find(p => p.name === d.active_port)
                            if (port?.availability === "not available") out.push(d.name)
                        }
                    } catch (e) {}
                }
                root.unplugged = out
            }
        }
    }
    Process {   // plugging in headphones changes a port, not the list of devices
        command: ["pactl", "subscribe"]
        running: true
        stdout: SplitParser { onRead: line => { if (/ on (card|sink|source) #/.test(line)) soon.restart() } }
    }
    Timer { id: soon; interval: 150; onTriggered: ports.running = true }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Left || event.key === Qt.Key_Down) output.nudge(-1)
        else if (event.key === Qt.Key_Right || event.key === Qt.Key_Up) output.nudge(1)
        else if (event.key === Qt.Key_M) output.toggle()
        else return
        event.accepted = true
    }

    component Devices: Repeater {
        id: list
        property var now
        signal picked(var node)
        Button {
            required property var modelData
            readonly property bool on: modelData === list.now
            width: root.width; stretch: true
            text: Theme.bullet(on) + root.device(modelData)
            ink: on ? Theme.accent : Theme.fg
            onClicked: list.picked(modelData)
        }
    }

    Head { text: "Output" }
    VolumeLine { id: output; node: Pipewire.defaultAudioSink; visible: enabled }
    Devices { model: Outputs.several ? [] : root.sinks; now: Pipewire.defaultAudioSink; onPicked: node => Pipewire.preferredDefaultAudioSink = node }
    // several at once: tick the devices, each has its own volume. The slider above is for all of them together
    Repeater {
        model: Outputs.several ? root.sinks : []
        Column {
            id: one
            required property var modelData
            readonly property bool on: Outputs.chosen.includes(modelData.name)
            width: root.width
            Button {
                width: root.width; stretch: true; enabled: !Outputs.busy
                text: Theme.bullet(one.on) + root.device(one.modelData); ink: one.on ? Theme.accent : Theme.fg
                onClicked: Outputs.toggle(one.modelData.name)
            }
            VolumeLine { visible: one.on; node: one.modelData; button: true }
        }
    }
    Head {
        visible: root.sinks.length > 1 || Outputs.several
        text: "Play on several devices"; hasSwitch: true; on: Outputs.several
        onToggled: on => {
            if (!on) return Outputs.stop()
            // with two devices there is nothing to choose
            const now = Pipewire.defaultAudioSink?.name
            Outputs.start(root.sinks.length === 2 ? root.sinks.map(n => n.name) : [now])
        }
    }
    Label { visible: text !== ""; width: root.width; wrapMode: Text.Wrap; text: Outputs.error; color: Theme.urgent; font.pixelSize: Theme.smallPx }
    Item { width: 1; height: 10; visible: Media.streams.length + Media.silent.length > 0 }
    Head { text: "Playing"; visible: Media.streams.length + Media.silent.length > 0 }
    Repeater { model: Media.streams; AppSound { required property var modelData; node: modelData; player: Media.player(modelData) } }
    Repeater { model: Media.silent; AppSound { required property var modelData; player: modelData } }
    Component.onCompleted: Hyprland.refreshToplevels()   // for the titles of windows
    Item { width: 1; height: 10 }
    Head { text: "Microphone"; visible: root.sources.length > 0 }
    VolumeLine { node: Pipewire.defaultAudioSource; mic: true; visible: enabled }
    Devices { model: root.sources; now: Pipewire.defaultAudioSource; onPicked: node => Pipewire.preferredDefaultAudioSource = node }
    Item { width: 1; height: 8 }
    Button { width: root.width; stretch: true; text: "Open mixer"; ink: Theme.fgDim; onClicked: { Drops.close(); Run.command(["pavucontrol"], "") } }
}
