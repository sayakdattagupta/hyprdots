pragma Singleton
import QtQuick
import Quickshell
import qs.common

// what the pages about the system share: updates, and a look for new ones once a day
Singleton {
    id: root
    property var updates: ({})
    property bool checking: false
    property string error: ""
    readonly property int waiting: (updates.updates ?? []).length
    function load(): void { Run.job(["updates", "json"], "", (ok, text) => { if (ok) try { updates = JSON.parse(text) } catch (e) {} }) }
    function check(): void {
        if (checking) return
        checking = true; error = ""
        Run.job(["updates", "check"], "", (ok, text) => { checking = false; if (!ok) error = text.trim(); load() })
    }
    // in a terminal: you see what happens, and the password stays between you and sudo
    function terminal(...words): void { Run.task(["env", "HYPRDOTS_WAIT=1", Run.root + "/bin/" + words[0], ...words.slice(1)]) }
    Timer {
        interval: 600000; running: true; repeat: true
        onTriggered: { interval = 3600000; Run.job(["updates", "check", "daily"], "", null) }
    }

    function size(b: real): string { return b >= 1e12 ? (b / 1e12).toFixed(1) + " TB" : b >= 1e10 ? Math.round(b / 1e9) + " GB" : b >= 1e9 ? (b / 1e9).toFixed(1) + " GB" : b >= 1e6 ? Math.round(b / 1e6) + " MB" : Math.round(b / 1e3) + " KB" }
    function day(t: real): string {
        const d = new Date(t * 1000), now = new Date(), days = Math.round((new Date(now.getFullYear(), now.getMonth(), now.getDate()) - new Date(d.getFullYear(), d.getMonth(), d.getDate())) / 86400000)
        return (days === 0 ? "Today" : days === 1 ? "Yesterday" : Qt.formatDate(d, d.getFullYear() === now.getFullYear() ? "d MMM" : "d MMM yyyy")) + ", " + Qt.formatTime(d, "HH:mm")
    }
}
