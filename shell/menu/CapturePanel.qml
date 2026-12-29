import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import qs.common

// picture or video, of what, with which sound. Everything goes with everything, and it remembers the last choice
Overlay {
    id: root
    WlrLayershell.namespace: "hyprdots-capture"
    boxWidth: 620

    property var saved: ({})
    readonly property var now: Object.assign({ mode: "picture", picture: "area", video: "screen", draw: false, sound: true, voice: false, pointer: true, face: false, cam_sound: false, cam_voice: true }, saved)
    readonly property bool video: now.mode === "video"
    readonly property string what: now[now.mode]
    readonly property bool webcam: video && what === "camera"
    function key(name: string): string { return webcam && (name === "sound" || name === "voice") ? "cam_" + name : name }   // talking into the camera needs other sound
    property string camera: ""      // its name, empty when there is none
    readonly property bool recording: Privacy.recording !== null
    readonly property bool stops: video && recording      // there is only one recording at a time
    readonly property var rows: stops ? ["mode"] : webcam ? ["mode", "what", "sound", "voice"] : video ? ["mode", "what", "sound", "voice", "pointer", "face"] : ["mode", "what", "draw"]
    property int at: 0
    readonly property string row: rows[Math.min(at, rows.length - 1)]

    FileView {
        id: file
        path: Quickshell.statePath("capture.json")
        blockLoading: true; printErrors: false
        onLoaded: { try { root.saved = JSON.parse(text()) } catch (e) {} }
    }
    function put(key: string, value: var): void { saved = Object.assign({}, saved, { [key]: value }); file.setText(JSON.stringify(saved)) }
    function flip(key: string): void { put(root.key(key), !now[root.key(key)]) }
    readonly property var modes: [{ value: "picture", text: "Picture" }, { value: "video", text: "Video" }]
    readonly property var targets: [{ value: "screen", text: "Screen" }, { value: "window", text: "Window" }, { value: "area", text: "Area" }, ...(video ? [{ value: "camera", text: "Webcam" }] : [])]
    function change(by: int): void {
        if (row !== "mode" && row !== "what") return flip(row)
        const list = (row === "mode" ? modes : targets).map(o => o.value), key = row === "mode" ? "mode" : now.mode
        put(key, list[(list.indexOf(now[key]) + by + list.length) % list.length])
    }

    PwObjectTracker { objects: [Pipewire.defaultAudioSource] }
    readonly property var mic: Pipewire.defaultAudioSource
    readonly property string about: ({
        picture: { screen: "Everything on this screen", window: "Click the window", area: "Drag, or click a window" },
        video: { screen: "Everything on this screen", window: "Click it. Works out of sight too", area: "Drag. It stays in that place", camera: camera || "There is none" }
    })[now.mode][what]
    readonly property string summary: {
        if (stops) return "Stop the recording   " + Privacy.clock()
        const thing = { screen: "the screen", window: "a window", area: "an area", camera: "the webcam" }[what]
        if (!video) return "Take a picture of " + thing + (now.draw ? " and draw on it" : "")
        const extra = [now[key("sound")] ? "sound" : "", now[key("voice")] ? "microphone" : "", now.face && !webcam ? "webcam" : ""].filter(t => t).join(", ").replace(/, ([^,]*)$/, " and $1")
        return "Record " + thing + (extra ? " with " + extra : " without sound")
    }

    function present(): void { at = 0; Run.job(["record", "which-camera"], "", (ok, text) => camera = ok ? text.trim().split("\t")[1] || "Webcam" : ""); show(); keys.forceActiveFocus() }
    // it starts once this window is gone, or it would be in the picture
    property var waiting: null
    onBackingWindowVisibleChanged: if (!backingWindowVisible && waiting) { const words = waiting; waiting = null; Qt.callLater(() => Run.script(...words)) }
    function later(...words): void { waiting = words; hideNow() }
    function go(): void {
        if (stops) later("record", "stop")
        else if (video) later("record", what, ...["sound", "voice"].filter(k => now[key(k)]), ...(webcam || now.pointer ? [] : ["nopointer"]), ...(now.face && !webcam ? ["face"] : []))
        else later("shot", { screen: "screen", window: "choose", area: "pick" }[what], ...(now.draw ? ["draw"] : []))
    }

    component Line: Rectangle {
        id: line
        property string key
        property string title
        property string note
        property color noteInk: Theme.fgDim
        default property alias control: side.data
        visible: root.rows.includes(key)
        width: parent?.width ?? 0; height: note ? 52 : 42
        color: root.row === key ? Theme.hover : "transparent"
        HoverHandler { onHoveredChanged: if (hovered) root.at = root.rows.indexOf(line.key) }
        Column {
            anchors { left: parent.left; leftMargin: 12; verticalCenter: parent.verticalCenter }
            width: parent.width - side.childrenRect.width - 36
            Label { text: line.title }
            Label { visible: text !== ""; width: parent.width; text: line.note; color: line.noteInk; font.pixelSize: Theme.smallPx; elide: Text.ElideRight }
        }
        Item { id: side; anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter } width: childrenRect.width; height: childrenRect.height }
    }
    component Switch: Line {
        id: sw
        Toggle { on: root.now[root.key(sw.key)] === true; onToggled: root.flip(sw.key) }
    }

    Column {
        width: parent.width
        spacing: 4
        Item {
            id: keys
            width: 1; height: 0
            focus: true
            Keys.onPressed: event => {
                const n = root.rows.length
                switch (event.key) {
                case Qt.Key_Escape: root.hide(); break
                case Qt.Key_Return: case Qt.Key_Enter: root.go(); break
                case Qt.Key_Down: case Qt.Key_Tab: root.at = (Math.min(root.at, n - 1) + 1) % n; break
                case Qt.Key_Up: case Qt.Key_Backtab: root.at = (Math.min(root.at, n - 1) + n - 1) % n; break
                case Qt.Key_Left: root.change(-1); break
                case Qt.Key_Right: case Qt.Key_Space: root.change(1); break
                case Qt.Key_P: root.put("mode", "picture"); break
                case Qt.Key_V: root.put("mode", "video"); break
                case Qt.Key_S: root.put(root.now.mode, "screen"); break
                case Qt.Key_W: root.put(root.now.mode, "window"); break
                case Qt.Key_A: root.put(root.now.mode, "area"); break
                case Qt.Key_B: if (root.video) root.put("video", "camera"); break
                case Qt.Key_F: if (root.video && !root.webcam) root.flip("face"); break
                case Qt.Key_D: root.put("draw", !root.now.draw); break
                case Qt.Key_L: root.flip("sound"); break
                case Qt.Key_M: root.flip("voice"); break
                case Qt.Key_C: root.later("pick-color"); break
                default: return
                }
                event.accepted = true
            }
        }
        Line { key: "mode"; title: "Capture"; Choices { options: root.modes; value: root.now.mode; onChosen: v => root.put("mode", v) } }
        Line { key: "what"; title: "What"; note: root.about; Choices { options: root.targets; value: root.what; onChosen: v => root.put(root.now.mode, v) } }
        Switch { key: "draw"; title: "Draw on it"; note: "Arrows, text, blur, before it is copied" }
        Switch { key: "sound"; title: "Laptop sound"; note: "Everything that is playing" }
        Switch { key: "voice"; title: "Microphone"
                 readonly property bool silent: root.now[root.key("voice")] === true && (root.mic?.audio?.muted ?? false)
                 note: !root.mic ? "There is none" : silent ? "It is muted right now" : root.mic.description || root.mic.name
                 noteInk: silent ? Theme.warn : Theme.fgDim }
        Switch { key: "pointer"; title: "Mouse pointer" }
        Switch { key: "face"; title: "Webcam in the corner"
                 readonly property bool taken: Privacy.cameras.length > 0
                 note: !root.camera ? "There is none" : taken ? "In use by " + Privacy.cameras.join(", ") : "Bottom right, a quarter of the width"; noteInk: taken && root.camera ? Theme.warn : Theme.fgDim }
        Item { width: 1; height: 6 }
        Rectangle {
            width: parent.width; height: 42
            color: root.stops ? Theme.urgent : Theme.accent
            opacity: press.containsMouse ? 0.88 : 1
            Label { anchors.centerIn: parent; color: Theme.onAccent; text: (root.stops ? Theme.ic.stop : root.video ? Theme.ic.record : Theme.ic.crop ?? "") + "  " + root.summary }
            MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.go() }
        }
        Item {
            width: parent.width; height: 30
            Label { anchors { left: parent.left; verticalCenter: parent.verticalCenter } color: Theme.muted; font.pixelSize: Theme.smallPx; text: root.stops ? "Enter stops it" : "Enter starts  ·  arrows change" }
            Button { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: (Theme.ic.pipette ?? "") + "  Pick a colour"; ink: Theme.fgDim; onClicked: root.later("pick-color") }
        }
    }
}
