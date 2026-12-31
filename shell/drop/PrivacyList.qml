import QtQuick
import Quickshell.Services.Pipewire
import qs.common

// what the indicators in the bar stand for
Column {
    id: root
    width: 380
    spacing: 4
    component Line: Item {
        id: line
        property string glyph
        property color ink: Theme.fg
        property string text
        property string note
        property string action
        signal acted()
        width: root.width; height: 34
        Label { width: 26; height: parent.height; text: line.glyph; color: line.ink }
        Label { x: 30; width: parent.width - 30 - side.width - 8; height: parent.height; text: line.text; elide: Text.ElideRight }
        Row {
            id: side
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 12
            Label { height: 28; text: line.note; color: Theme.fgDim }
            Button { visible: line.action !== ""; filled: true; text: line.action; onClicked: line.acted() }
        }
    }
    Head { text: "In use" }
    Line { visible: Privacy.recording !== null; glyph: Theme.ic.record ?? ""; ink: Theme.urgent; text: "Recording " + ({ window: "a window", area: "an area", camera: "the webcam" }[Privacy.recording?.what] ?? "the screen"); note: Privacy.clock(); action: "Stop"; onActed: { Drops.close(); Run.script("record", "stop") } }
    Repeater { model: Privacy.shared ? Privacy.viewers : []; Line { required property string modelData; glyph: Theme.ic.share ?? ""; ink: Theme.urgent; text: modelData; note: "sees the screen" } }
    Repeater { model: Privacy.cameras; Line { required property string modelData; glyph: Theme.ic.camera ?? ""; ink: Theme.ok; text: modelData; note: "camera" } }
    Repeater {
        model: Privacy.mics
        Line {
            required property var modelData
            readonly property var audio: modelData.node?.audio ?? null
            glyph: (audio?.muted || Privacy.micMuted ? Theme.ic.mic_off : Theme.ic.mic) ?? ""; ink: audio?.muted || Privacy.micMuted ? Theme.muted : Theme.warn
            text: modelData.name; note: "microphone"
            action: audio ? (audio.muted ? "Unmute" : "Mute") : ""
            onActed: audio.muted = !audio.muted
        }
    }
    Repeater {
        model: Phone.running.filter(w => w !== "input")
        Line {
            required property string modelData
            glyph: Theme.ic.phone ?? ""; ink: Theme.fg
            text: ({ screen: "Phone screen", app: "Phone app", camera: "Phone camera", mic: "Phone microphone", sound: "Phone sound", record: "Recording the phone" })[modelData] ?? ""
            action: "Stop"; onActed: Phone.job(modelData, ["stop", modelData], null)
        }
    }
    Status { text: Phone.running.length || Privacy.recording || Privacy.shared || Privacy.cameras.length || Privacy.mics.length ? "" : "Nothing any more" }
}
