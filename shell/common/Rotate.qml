pragma Singleton
import QtQuick
import Quickshell
import qs.common

// another wallpaper after a while. bin/wallpaper knows when it is time and says when to ask again. "On unlock" is in bin/idle
Singleton {
    readonly property string every: Theme.t.wallpaper_change ?? "off"
    onEveryChanged: look()
    Component.onCompleted: look()
    function look(): void {
        timer.stop()
        if (every !== "off" && every !== "unlock") Run.job(["wallpaper", "auto", "time"], "", (ok, text) => { const s = Number(text.trim()); if (ok && s > 0) { timer.interval = s * 1000 + 500; timer.restart() } })
    }
    Timer { id: timer; onTriggered: look() }
}
