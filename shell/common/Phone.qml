pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.common
import qs.notifications

// what can be done with an Android phone on the cable. bin/phone does the work
Singleton {
    id: root
    property var s: ({})               // { phone: { name, debug, files, webcam }, known, tools, running, set }
    readonly property var phone: s.phone ?? null
    readonly property var known: s.known ?? null       // read once USB debugging was allowed: { name, android, sdk, webcam, picky, battery }
    readonly property bool debug: phone?.debug ?? false
    readonly property var running: s.running ?? []
    readonly property var set: s.set ?? ({})
    property var apps: []
    property string busy: ""
    property string error: ""
    property string status: ""
    property int viewers: 0            // the settings page shows errors itself, otherwise they are a notification
    onPhoneChanged: if (!phone) { apps = []; error = status = "" }

    // sdk: the oldest Android it works with
    readonly property var all: [
        { what: "screen", text: "Screen", name: "Phone screen", words: "mirror cast scrcpy share control display", debug: true },
        { what: "camera", text: "Camera", name: "Phone camera", words: "webcam scrcpy video", debug: true, sdk: 31 },
        { what: "mic", text: "Microphone", name: "Phone as microphone", words: "mic voice call", debug: true, sdk: 30 },
        { what: "sound", text: "Sound", name: "Phone sound on the laptop", words: "audio music speaker", debug: true, sdk: 30 },
        { what: "record", text: "Record", name: "Record the phone", words: "video capture screen", debug: true },
        { what: "shot", text: "Screenshot", name: "Screenshot of the phone", words: "picture capture", debug: true },
        { what: "input", text: "Keyboard and mouse", name: "Type on the phone", words: "keyboard mouse control otg", debug: false },
        { what: "photos", text: "Import photos", name: "Import photos from the phone", words: "pictures videos copy dcim camera", debug: false }]
    readonly property var actions: phone ? all.filter(a => (debug || !a.debug) && !(a.sdk && known && known.sdk < a.sdk) && (a.what !== "photos" || phone.files)) : []
    function isOn(what: string): bool { return running.includes(what) }

    function load(): void { Run.job(["phone", "json"], "", (ok, text) => { if (ok) try { s = JSON.parse(text) } catch (e) {} }) }
    function job(name: string, words: var, done: var): void {
        if (busy) return
        busy = name; error = status = ""
        if (words[0] !== "photos" && words[0] !== "stop" && words[1] !== "input") ask.restart()
        Run.job(["phone", ...words], "", (ok, text) => {
            ask.stop(); busy = ""; status = ""
            if (!ok) { error = text.trim(); if (!viewers) Notices.local("Phone", error) }
            else if (done) done(text)
            load()
        })
    }
    Timer { id: ask; interval: 2500; onTriggered: { root.status = "Unlock the phone and allow USB debugging on it"; if (!root.viewers) Notices.local("Phone", root.status) } }
    function act(what: string): void {
        if (what === "photos") return photos()
        if (isOn(what)) return job(what, ["stop", what], null)
        if (what === "shot") return job(what, ["shot"], null)
        job(what, ["start", what], what === "mic" ? () => { if (viewers) status = "Choose “Phone microphone” in the call"; else Notices.local("Phone", "Choose “Phone microphone” in the call") } : null)
    }
    function open(app: string): void { job("app", ["start", "app", app], null) }
    function connect(): void { job("connect", ["connect"], null) }
    function list(): void { job("apps", ["apps"], text => { try { apps = JSON.parse(text) } catch (e) {} }) }
    function webcam(on: bool): void { job("webcam", ["webcam", on ? "on" : "off"], null) }
    function choose(name: string, value: string): void { s = Object.assign({}, s, { set: Object.assign({}, set, { [name]: value }) }); Run.job(["phone", "set", name, value], "", null) }

    // photos can take a while, so they say how far they are
    property int nth: 0
    property int count: 0
    function photos(): void { if (busy) return; busy = "photos"; error = status = ""; nth = count = 0; copy.running = true }
    Process {
        id: copy
        command: [Run.root + "/bin/phone", "photos"]
        property int copied: 0
        onStarted: copied = 0
        stdout: SplitParser { onRead: line => { const m = line.split(" ").map(Number); if (line.startsWith("progress ")) { root.nth = m[1]; root.count = m[2] } else if (line.startsWith("done ")) copy.copied = m[1] } }
        stderr: StdioCollector { id: said }
        onExited: code => Qt.callLater(() => {
            root.busy = ""
            const text = code === 0 ? (copy.copied ? copy.copied + (copy.copied === 1 ? " photo or video" : " photos and videos") + " copied to Pictures/Phone" : "No new photos") : said.text.trim().split("\n").pop() || "The photos could not be copied"
            if (code === 0) root.status = text; else root.error = text
            if (!root.viewers) Notices.local("Phone", text)
        })
    }

    Connections { target: External; function onListed() { root.load() } }
    FileView {     // changes when something of it starts or ends
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/hyprdots/phone-active"
        watchChanges: true; printErrors: false
        onFileChanged: { reload(); root.load() }
    }
}
