pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.common

// who is using the microphone, the camera and the screen right now
Singleton {
    id: root
    readonly property var links: Pipewire.linkGroups.values.filter(l => l.source && l.target)
    PwObjectTracker { objects: [...root.links, ...root.links.map(l => l.source), ...root.links.map(l => l.target)] }

    function program(node: var): string { if (/gpu-screen-rec/.test((node.properties["application.name"] ?? "") + node.name)) return "Your recording"; return node.properties["application.name"] || node.properties["application.process.binary"] || node.description || node.name }
    // also the virtual ones that noise filters make
    function isMic(node: var): bool { return node.type === PwNodeType.AudioSource || /^Audio\/Source/.test(node.properties["media.class"] ?? "") }
    function live(l: var): bool { return l.state === PwLinkState.Active }

    // --- microphone: a real one, not a recording of what is being played, and not the level meters of a mixer
    readonly property var micLinks: links.filter(l => live(l) && isMic(l.source) && l.target.name !== "hyprdots_mic_in" && (l.target.properties["media.class"] ?? "") === "Stream/Input/Audio"
                                                      && l.target.properties["stream.monitor"] !== "true" && !/peak detect/i.test(l.target.properties["media.name"] ?? ""))
    readonly property var mics: micLinks.map(l => ({ name: program(l.target), node: l.target })).filter((m, i, all) => all.findIndex(o => o.node === m.node) === i)
    readonly property bool micMuted: Pipewire.defaultAudioSource?.audio?.muted ?? false

    // --- camera: programs that open it themselves, and programs that get it through PipeWire
    property var holders: []
    property bool testing: false      // the picture in the settings, ffmpeg opens it
    readonly property var viaPipewire: links.filter(l => live(l) && /^(v4l2|libcamera)_input/.test(l.source.name ?? "")).map(l => program(l.target))
    readonly property var cameras: [...new Set([...holders.filter(n => !/^(pipewire|wireplumber)$/.test(n)).map(nice), ...viaPipewire])]
    function nice(name: string): string { return testing && name === "ffmpeg" ? "Webcam test" : /^gpu-screen-rec/.test(name) ? "Your recording" : DesktopEntries.heuristicLookup(name)?.name ?? name }

    // --- screen: shared through the portal, or copied by a program all the time
    readonly property var viaPortal: links.filter(l => live(l) && /xdph|xdg-desktop-portal/.test((l.source.name ?? "") + (l.source.description ?? ""))).map(l => program(l.target)).filter(n => !/Your recording|gsr/i.test(n))   // our own recording has its own sign
    property int casts: 0
    property bool copied: false
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            // the window that is being recorded was closed: nothing more to come
            if (event.name === "closewindow" && root.recording?.window && event.data.replace(/^0x/, "") === root.recording.window) Run.script("record", "stop")
            if (event.name !== "screencast") return
            root.casts = Math.max(0, root.casts + (event.data.startsWith("1") ? 1 : -1))
            settle.restart()
        }
    }
    Timer { id: settle; interval: 1200; onTriggered: root.copied = root.casts > 0 }   // a screenshot is over by then
    readonly property bool shared: viaPortal.length > 0 || (copied && recording?.what !== "window")
    readonly property var viewers: viaPortal.length ? [...new Set(viaPortal)] : ["A program"]

    // --- our own recording, see bin/record
    property var recording: null   // { start, what, window, file }
    property int seconds: 0
    function clock(): string { return Math.floor(seconds / 60) + ":" + String(seconds % 60).padStart(2, "0") }
    FileView {
        id: record
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/hyprdots/recording"
        watchChanges: true; printErrors: false
        onFileChanged: reload()
        onLoaded: { try { root.recording = JSON.parse(text()) } catch (e) { root.recording = null } root.tick() }
        onLoadFailed: root.recording = null
    }
    Component.onCompleted: Run.job(["record", "init"], "", () => record.reload())   // the file has to be there to be watched
    function tick(): void { if (recording) seconds = Math.max(0, Math.round(Date.now() / 1000 - recording.start)) }
    Timer { interval: 1000; repeat: true; running: root.recording !== null; onTriggered: root.tick() }

    // --- the helper that watches the devices
    signal keyboardLight(int level, int max)
    Process {
        id: helper
        command: [Run.root + "/bin/watch-devices"]
        running: true
        stdout: SplitParser {
            onRead: line => {
                let news
                try { news = JSON.parse(line) } catch (e) { return }
                if (news.camera) root.holders = news.camera
                if (news.keyboard !== undefined) root.keyboardLight(news.keyboard, news.max)
            }
        }
        onExited: again.start()
    }
    Timer { id: again; interval: 5000; onTriggered: helper.running = true }
}
