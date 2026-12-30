import QtQuick
import qs.common

Page {
    id: page
    name: "Date and time"
    property var s: ({})
    property var zones: []
    property bool choosing: false
    property string busy: ""
    property string error: ""
    onVisibleChanged: if (visible) load(); else choosing = false
    Component.onCompleted: if (visible) load()
    function load(): void { Run.job(["clock", "json"], "", (ok, text) => { if (ok) try { s = JSON.parse(text) } catch (e) {} }) }
    function run(what: string, words: var): void {
        if (busy) return
        busy = what; error = ""
        Run.job(["clock", ...words], "", (ok, text) => { busy = ""; if (!ok) error = text.trim(); Date.timeZoneUpdated(); load() })
    }
    onChoosingChanged: if (choosing && !zones.length) Run.job(["clock", "zones"], "", (ok, text) => { if (ok) try { zones = JSON.parse(text) } catch (e) {} })
    // the clock in the bar is a line of theme.conf: weekday, date and time
    readonly property string format: Theme.t.clock_format ?? ""
    readonly property bool weekday: /%[aA]/.test(format)
    readonly property bool date: /%[dejmbBF]/.test(format)
    readonly property bool seconds: /%[STr]/.test(format)
    function shape(o: var): void {
        const v = Object.assign({ weekday, date, seconds, twelve: Theme.twelve }, o)
        const day = [v.weekday ? "%a" : "", v.date ? "%d %b" : ""].filter(x => x).join(" ")
        const time = (v.twelve ? "%l:%M" : "%H:%M") + (v.seconds ? ":%S" : "") + (v.twelve ? " %p" : "")
        Run.job(["theme-set", "CLOCK_FORMAT", (day ? day + "  " : "") + time, "CLOCK_FORMAT_ALT", "%Y-%m-%d  " + (v.twelve ? "%l:%M:%S %p" : "%H:%M:%S")], "", (ok, text) => { if (!ok) error = text.trim() })
    }
    Label { visible: page.error !== ""; width: parent.width; wrapMode: Text.Wrap; text: page.error; color: Theme.urgent }
    Setting {
        title: "Time zone"; words: "clock city country utc travel"
        Button { filled: true; text: page.busy === "zone" ? "…" : page.choosing ? "Close" : (page.s.zone ?? "…").replace(/_/g, " ").replace(/\//g, ", "); onClicked: page.choosing = !page.choosing }
        below: Loader { width: parent.width; active: page.choosing; visible: active; sourceComponent: FindList { items: page.zones; now: page.s.zone; onChosen: v => { const p = page; p.choosing = false; if (v !== p.s.zone) p.run("zone", ["zone", v]) } } }
    }
    Setting { title: "Set the clock automatically"; words: "internet ntp synchronise"; about: page.s.auto && !page.s.synced ? "Not in step yet" : ""; available: page.s.can ?? true
              Toggle { on: page.s.auto ?? false; enabled: !page.busy; onToggled: on => page.run("auto", ["auto", on ? "on" : "off"]) } }
    Setting { title: "Hours"; words: "12 24 am pm format clock"; Choices { options: [{ value: false, text: "24" }, { value: true, text: "12" }]; value: Theme.twelve; onChosen: v => page.shape({ twelve: v }) } }
    Setting { title: "Weekday in the bar"; words: "clock day"; Toggle { on: page.weekday; onToggled: on => page.shape({ weekday: on }) } }
    Setting { title: "Date in the bar"; words: "clock"; Toggle { on: page.date; onToggled: on => page.shape({ date: on }) } }
    Setting { title: "Seconds in the bar"; words: "clock"; Toggle { on: page.seconds; onToggled: on => page.shape({ seconds: on }) } }
}
