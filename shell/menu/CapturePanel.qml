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
    help: [[["P"], "Picture"], [["V"], "Video"], [["T"], "Text"], ...(stops ? [] : [[["S"], "Screen"], [["W"], "Window"], [["A"], "Area"], ...(video ? [[["B"], "Webcam"]] : []), ...(by.length ? [[["K"], "Keyboard or pointer"]] : []),
        ...(video ? [[["L"], "System sound"], [["M"], "Microphone"], ...(webcam ? [] : [[["F"], "Webcam in the corner"]])] : words ? [] : [[["D"], "Edit first"]]), [["C"], "Pick a colour"]])]

    property var saved: ({})
    readonly property var now: Object.assign({ mode: "picture", picture: "area", text: "area", video: "screen", draw: false, sound: true, voice: false, pointer: true, face: false, by: "pointer", cam_sound: false, cam_voice: true }, saved)
    readonly property bool words: now.mode === "text"
    property var languages: ({ now: "", all: [] })      // for reading text, only a choice when there are several
    readonly property bool video: now.mode === "video"
    readonly property string what: now[now.mode]
    readonly property bool webcam: video && what === "camera"
    function key(name: string): string { return webcam && (name === "sound" || name === "voice") ? "cam_" + name : name }   // talking into the camera needs other sound
    property string camera: ""      // its name, empty when there is none
    readonly property bool recording: Privacy.recording !== null
    readonly property bool stops: video && recording      // there is only one recording at a time
    readonly property var rows: stops ? ["mode"] : webcam ? ["mode", "what", "sound", "voice"] : video ? ["mode", "what", ...by, "sound", "voice", "pointer", "face"] : words ? ["mode", "what", ...by, ...(languages.all.length > 1 ? ["language"] : [])] : ["mode", "what", ...by, "draw"]
    readonly property var by: what === "window" || what === "area" ? ["by"] : []
    signal ask(string kind, var words)      // choose the window or area with the keyboard, then run this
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
    readonly property var modes: [{ value: "picture", text: "Picture" }, { value: "video", text: "Video" }, { value: "text", text: "Text" }]
    function speak(code: string): void { languages = { now: code, all: languages.all }; Run.job(["read-text", "language", code], "", null) }
    readonly property var targets: [{ value: "screen", text: "Screen" }, { value: "window", text: "Window" }, { value: "area", text: "Area" }, ...(video ? [{ value: "camera", text: "Webcam" }] : [])]
    function change(by: int): void {
        if (row === "language") { const all = languages.all.map(l => l.value); return speak(all[(all.indexOf(languages.now) + by + all.length) % all.length]) }
        if (row === "by") return put("by", now.by === "keys" ? "pointer" : "keys")
        if (row !== "mode" && row !== "what") return flip(row)
        const list = (row === "mode" ? modes : targets).map(o => o.value), key = row === "mode" ? "mode" : now.mode
        put(key, list[(list.indexOf(now[key]) + by + list.length) % list.length])
    }

    PwObjectTracker { objects: [Pipewire.defaultAudioSource] }
    readonly property var mic: Pipewire.defaultAudioSource
    readonly property string about: ({
        picture: {}, text: {},
        video: { camera: camera || "Not found" }
    })[now.mode][what] ?? ""
    readonly property string summary: {
        if (stops) return "Stop recording   " + Privacy.clock()
        if (words) return "Copy text"
        if (!video) return "Take screenshot"
        return "Start recording"
    }

    function present(): void { at = 0; Run.job(["read-text", "languages"], "", (ok, text) => { if (ok) languages = JSON.parse(text) }); Run.job(["record", "which-camera"], "", (ok, text) => camera = ok ? text.trim().split("\t")[1] || "Webcam" : ""); show(); keys.forceActiveFocus() }
    // it starts once this window is gone, or it would be in the picture
    property var waiting: null
    onBackingWindowVisibleChanged: if (!backingWindowVisible && waiting) { const words = waiting; waiting = null; Qt.callLater(() => Run.script(...words)) }
    function later(...words): void { waiting = words; hideNow() }
    function go(): void {
        const later = !stops && by.length && now.by === "keys" ? (...words) => { hideNow(); ask(what, words) } : root.later
        if (stops) later("record", "stop")
        else if (video) later("record", what, ...["sound", "voice"].filter(k => now[key(k)]), ...(webcam || now.pointer ? [] : ["nopointer"]), ...(now.face && !webcam ? ["face"] : []))
        else if (words) later("shot", { screen: "screen", window: "choose", area: "pick" }[what], "text")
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
                if (Hints.key(event)) return
                switch (event.key) {
                case Qt.Key_Escape: root.hide(); break
                case Qt.Key_Return: case Qt.Key_Enter: root.go(); break
                case Qt.Key_Down: case Qt.Key_Tab: root.at = (Math.min(root.at, n - 1) + 1) % n; break
                case Qt.Key_Up: case Qt.Key_Backtab: root.at = (Math.min(root.at, n - 1) + n - 1) % n; break
                case Qt.Key_Left: root.change(-1); break
                case Qt.Key_Right: case Qt.Key_Space: root.change(1); break
                case Qt.Key_P: root.put("mode", "picture"); break
                case Qt.Key_V: root.put("mode", "video"); break
                case Qt.Key_T: root.put("mode", "text"); break
                case Qt.Key_S: root.put(root.now.mode, "screen"); break
                case Qt.Key_W: root.put(root.now.mode, "window"); break
                case Qt.Key_A: root.put(root.now.mode, "area"); break
                case Qt.Key_B: if (root.video) root.put("video", "camera"); break
                case Qt.Key_F: if (root.video && !root.webcam) root.flip("face"); break
                case Qt.Key_D: if (!root.words) root.put("draw", !root.now.draw); break
                case Qt.Key_L: root.flip("sound"); break
                case Qt.Key_M: root.flip("voice"); break
                case Qt.Key_K: if (root.by.length) root.put("by", root.now.by === "keys" ? "pointer" : "keys"); break
                case Qt.Key_C: root.later("pick-color"); break
                default: return
                }
                event.accepted = true
            }
        }
        Line { key: "mode"; title: "Capture"; Choices { options: root.modes; value: root.now.mode; onChosen: v => root.put("mode", v) } }
        Line { key: "what"; title: "Source"; note: root.about; Choices { options: root.targets; value: root.what; onChosen: v => root.put(root.now.mode, v) } }
        Line { key: "by"; title: "Select with"; Choices { options: [{ value: "pointer", text: "Pointer" }, { value: "keys", text: "Keyboard" }]; value: root.now.by; onChosen: v => root.put("by", v) } }
        Line { key: "language"; title: "Language"; Choices { options: root.languages.all; value: root.languages.now; onChosen: v => root.speak(v) } }
        Switch { key: "draw"; title: "Edit before copying" }
        Switch { key: "sound"; title: "System sound" }
        Switch { key: "voice"; title: "Microphone"
                 readonly property bool silent: root.now[root.key("voice")] === true && (root.mic?.audio?.muted ?? false)
                 note: !root.mic ? "Not found" : silent ? "Muted" : root.mic.description || root.mic.name
                 noteInk: silent ? Theme.warn : Theme.fgDim }
        Switch { key: "pointer"; title: "Mouse pointer" }
        Switch { key: "face"; title: "Webcam in the corner"
                 readonly property bool taken: Privacy.cameras.length > 0
                 note: !root.camera ? "Not found" : taken ? "In use by " + Privacy.cameras.join(", ") : ""; noteInk: taken && root.camera ? Theme.warn : Theme.fgDim }
        Item { width: 1; height: 6 }
        Rectangle {
            width: parent.width; height: 42
            color: root.stops ? Theme.urgent : Theme.accent
            opacity: press.containsMouse ? 0.88 : 1
            Label { anchors.centerIn: parent; color: Theme.onAccent; text: (root.stops ? Theme.ic.stop : root.video ? Theme.ic.record : root.words ? Theme.ic.clipboard : Theme.ic.crop ?? "") + "  " + root.summary }
            MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.go() }
        }
        Item {
            width: parent.width; height: 30
            Button { anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: (Theme.ic.pipette ?? "") + "  Pick a colour"; ink: Theme.fgDim; onClicked: root.later("pick-color") }
        }
    }
}
