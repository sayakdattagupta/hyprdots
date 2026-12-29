pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.common
import qs.notifications

// everything the scripts know about the laptop. Looks only while something shows it
Singleton {
    id: root
    property var s: ({})             // bin/laptop state
    property var r: ({})             // bin/laptop readings
    property int watchers: 0         // open windows that show the state
    property int readers: 0          // and those that show the readings
    property string busy: ""         // which setting is being changed
    property string error: ""
    readonly property bool ready: s.sleep !== undefined

    property bool looking: false
    property bool reading: false
    function refresh(): void {
        if (looking) return
        looking = true
        Run.job(["laptop", "state"], "", (ok, text) => { looking = false; if (ok && !holding) { try { s = JSON.parse(text) } catch (e) {} } })
    }
    function measure(): void {
        if (reading) return
        reading = true
        Run.job(["laptop", "readings"], "", (ok, text) => { reading = false; if (ok) { try { r = JSON.parse(text) } catch (e) {} } })
    }
    onWatchersChanged: if (watchers > 0) refresh()
    onReadersChanged: if (readers > 0) measure()
    Timer { interval: 2500; repeat: true; running: root.watchers > 0; onTriggered: root.refresh() }
    Timer { interval: 2000; repeat: true; running: root.readers > 0; onTriggered: root.measure() }

    // run(what is busy, [script, arguments], what it will look like): shows the result at once and corrects it if it failed.
    // While something is still being applied the next change waits, only the newest of the same kind
    property bool holding: false
    property var pending: []
    function run(key: string, words: var, soon: var): void {
        if (soon) { holding = true; s = Object.assign({}, s, soon) }
        const kind = words.slice(0, words[1] === "change" ? 4 : 2).join(" ")
        pending = pending.filter(p => p.kind !== kind).concat({ key, words, kind })
        next()
    }
    function next(): void {
        if (busy || !pending.length) return
        const [job, ...rest] = pending
        pending = rest
        busy = job.key; error = ""; holding = true
        Run.job(job.words, "", (ok, text) => {
            busy = ""
            if (!ok) {
                error = text
                if (watchers === 0) Notices.local("Settings", text)
            }
            if (pending.length) return next()
            holding = false
            looking = false
            refresh()
        })
    }

    // --- battery, in words
    readonly property var battery: UPower.displayDevice
    readonly property int percent: Math.round((battery?.percentage ?? 0) * 100)
    readonly property real watts: Math.abs(battery?.changeRate ?? 0)
    readonly property string power: {
        const state = battery?.state
        if (state === UPowerDeviceState.Discharging) return watts > 0.1 ? "Using " + watts.toFixed(1) + " W" : "On battery"
        if (state === UPowerDeviceState.Charging && watts > 0.1) return "Charging at " + watts.toFixed(1) + " W"
        return UPower.onBattery ? "On battery" : "Plugged-in"
    }
    readonly property string left: {
        const state = battery?.state
        const time = state === UPowerDeviceState.Discharging ? battery.timeToEmpty : state === UPowerDeviceState.Charging ? battery.timeToFull : 0
        if (!(time > 60)) return ""
        const h = Math.floor(time / 3600), m = Math.round(time % 3600 / 60)
        return h + "h " + String(m).padStart(2, "0") + "m " + (state === UPowerDeviceState.Discharging ? "left" : "to full")
    }

    // --- sliders
    property Sender light: Sender { command: v => [Run.root + "/bin/brightness", String(v)] }
    property Sender warmth: Sender { command: v => [Run.root + "/bin/night", ...v] }
    function setLight(v: int): void { light.send(v); s = Object.assign({}, s, { light: v }) }
    function dragWarmth(k: int): void { warmth.send(["preview", String(k)]) }
    function keepWarmth(k: int): void { warmth.send([String(k)]); s = Object.assign({}, s, { warmth: k, night: s.night === "auto" ? "auto" : String(k) }) }
    // a screen setting that could go wrong: asks, and goes back by itself
    signal ask(string what)
    function tryScreen(what: string, value: string): void {
        if (busy) return
        busy = what; error = ""
        Run.job(["screen-try", what, value], "", (ok, text) => { busy = ""; ask(""); if (!ok) error = text
            else if (/^same/.test(text) && Math.abs(parseFloat(value.replace(",", ".")) - parseFloat(text.slice(5))) > 0.01) error = value + " would be blurry on this screen, the nearest sharp scale is " + text.slice(5).trim()
            refresh(); next() })
        question.what = what === "scale" ? "Keep this scale?" : "Keep this refresh rate?"
        question.restart()
    }
    Timer { id: question; property string what; interval: 400; onTriggered: if (root.busy === "scale" || root.busy === "refresh") root.ask(what) }
}
