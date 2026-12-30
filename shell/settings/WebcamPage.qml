import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// see yourself before a call. The camera is only on while "Show picture" is, bin/webcam sends the frames and nothing is stored
Page {
    id: page
    name: "Webcam"
    property var cameras: []
    property bool looked: false
    property string device: ""
    property string size: ""
    property bool mirrored: true
    property bool on: false
    property string error: ""
    property int fps: 0
    // two pictures take turns: the next frame loads in the back, or there would be a gap between two of them
    property Image front: null
    function show(frame: string): void { (front === first ? second : first).source = frame }
    function shown(image: Image): void {
        if (image.status !== Image.Ready && image.status !== Image.Error || !on || image.source == "") return
        if (image.status === Image.Ready) front = image
        stream.write("n\n")
    }
    readonly property var camera: cameras.find(c => c.device === device) ?? cameras[0] ?? null
    readonly property var sizes: camera?.sizes ?? []
    readonly property string chosen: sizes.some(s => s.size === size) ? size : (sizes.find(s => s.size === "1280x720") ?? sizes[0])?.size ?? ""
    onVisibleChanged: if (visible) load(); else on = false
    Component.onCompleted: if (visible) load()
    Component.onDestruction: on = false
    function load(): void { Run.job(["webcam", "json"], "", (ok, text) => { looked = true; if (ok) try { cameras = JSON.parse(text) } catch (e) {} }) }
    function start(): void { error = ""; fps = 0; first.source = second.source = ""; front = null; stream.command = [Run.root + "/bin/webcam", "preview", camera.device, chosen]; stream.running = true }
    onOnChanged: { Privacy.testing = on; if (on) start(); else stream.running = false }
    // another camera or size: once more from the start
    function again(): void { if (on) { restart = true; stream.running = false } }
    property bool restart: false
    Process {
        id: stream
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                if (!page.on) return
                if (line.startsWith("f ")) page.show("data:image/jpeg;base64," + line.slice(2))
                else if (line.startsWith("i ")) try { const i = JSON.parse(line.slice(2)); if (i.fps !== undefined) page.fps = i.fps; if (i.over) page.error = "Off after five minutes" } catch (e) {}
            }
        }
        stderr: StdioCollector { id: said }
        onExited: code => Qt.callLater(() => {
            if (page.restart) { page.restart = false; if (page.on) page.start(); return }
            if (!page.on) return
            if (code !== 0) page.error = said.text.trim().split("\n").pop() || "The camera gives no picture"
            page.on = false; page.load()
        })
    }

    readonly property real shape: { const [w, h] = (chosen || "16x9").split("x").map(Number); return h / w }
    component Frame: Image { anchors.fill: parent; visible: page.front === this; cache: false; mirror: page.mirrored; fillMode: Image.PreserveAspectFit; onStatusChanged: page.shown(this) }

    Setting {
        title: page.camera?.name ?? (page.looked ? "No webcam found" : "Webcam"); words: "webcam camera test video call picture preview"
        about: page.on && page.fps ? page.fps + " pictures per second" : page.camera && page.camera.users.length ? "In use by " + page.camera.users.join(", ") : ""
        tip: "Nothing is stored. The camera goes off when you leave this page, and after five minutes"
        Button { visible: page.camera !== null; filled: true; color: page.on ? Theme.alpha(Theme.overlay, 0.45) : Theme.accent; ink: page.on ? Theme.fg : Theme.onAccent; text: page.on ? "Stop" : "Show picture"; onClicked: page.on = !page.on }
        below: [
            Label { visible: page.error !== ""; width: parent.width; wrapMode: Text.Wrap; text: page.error; color: Theme.urgent; font.pixelSize: Theme.smallPx },
            Rectangle {
                visible: page.on; width: parent.width; height: Math.round(width * page.shape); color: "#000000"
                onVisibleChanged: if (visible) Settings.unfolded(this)
                Label { anchors.centerIn: parent; visible: page.front === null; text: "…"; color: Theme.muted }
                Frame { id: first }
                Frame { id: second }
            }
        ]
    }
    Setting { title: "Camera"; words: "webcam infrared choose"; available: page.cameras.length > 1
              Choices { options: page.cameras.map(c => ({ value: c.device, text: c.infrared ? "Infrared" : c.name })); value: page.camera?.device; onChosen: v => { page.device = v; page.again() } } }
    Setting {
        title: "Resolution"; words: "webcam size quality hd"; available: page.sizes.length > 1
        below: Pick { width: parent.width; label: "Try with"; options: page.sizes.map(s => ({ value: s.size, text: s.size.replace("x", " × ") + ", " + s.fps + " fps" })); value: page.chosen; onChosen: v => { page.size = v; page.again() } }
    }
    Setting { title: "Mirrored"; tip: "Like in a mirror. The others in a call see you the right way round"; words: "webcam flip"; available: page.camera !== null; Toggle { on: page.mirrored; onToggled: on => page.mirrored = on } }
}
