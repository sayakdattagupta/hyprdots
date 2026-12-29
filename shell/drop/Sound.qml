import QtQuick
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.common

Column {
    id: root
    width: 340
    readonly property var nodes: Pipewire.nodes.values.filter(n => n.audio)
    readonly property var sinks: nodes.filter(n => n.type === PwNodeType.AudioSink && usable(n, Pipewire.defaultAudioSink))
    readonly property var sources: nodes.filter(n => n.type === PwNodeType.AudioSource && usable(n, Pipewire.defaultAudioSource))
    readonly property var apps: nodes.filter(n => n.type === PwNodeType.AudioOutStream && name(n))
    property var unplugged: []     // sockets with nothing in them. PipeWire's own list does not say, so ask pactl when a device comes or goes

    PwObjectTracker { objects: Pipewire.nodes.values.filter(n => n.audio) }
    function usable(n, now) { return n === now || !unplugged.includes(n.name) }
    function name(n) { return n.properties["application.name"] || n.properties["media.name"] || n.description || n.name }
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
        else if (event.key === Qt.Key_M) output.mute()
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
            text: (on ? "● " : "○ ") + root.device(modelData)
            ink: on ? Theme.accent : Theme.fg
            onClicked: list.picked(modelData)
        }
    }

    Head { text: "Output" }
    VolumeLine { id: output; node: Pipewire.defaultAudioSink; visible: enabled }
    Devices { model: root.sinks; now: Pipewire.defaultAudioSink; onPicked: node => Pipewire.preferredDefaultAudioSink = node }
    Item { width: 1; height: 10 }
    Head { text: "Microphone"; visible: root.sources.length > 0 }
    VolumeLine { node: Pipewire.defaultAudioSource; mic: true; visible: enabled }
    Devices { model: root.sources; now: Pipewire.defaultAudioSource; onPicked: node => Pipewire.preferredDefaultAudioSource = node }
    Item { width: 1; height: 10; visible: root.apps.length > 0 }
    Head { text: "Apps"; visible: root.apps.length > 0 }
    Repeater {
        model: root.apps
        Column {
            required property var modelData
            width: root.width
            Label { x: 6; width: parent.width - 6; height: 24; text: root.name(modelData); elide: Text.ElideRight }
            VolumeLine { node: modelData }
        }
    }
    Item { width: 1; height: 8 }
    Button { width: root.width; stretch: true; text: "Open mixer"; ink: Theme.fgDim; onClicked: { Drops.close(); Run.command(["pavucontrol"], "") } }
}
