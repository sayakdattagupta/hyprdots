pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Services.UPower
import qs.notifications

// tells when the battery gets low: at 20, 10 and 5 percent, once each until it is plugged in again. upower switches the laptop off at 2
Singleton {
    id: root
    readonly property var battery: UPower.displayDevice
    readonly property bool there: battery?.isLaptopBattery ?? false
    readonly property int percent: Math.round((battery?.percentage ?? 0) * 100)
    readonly property bool away: UPower.onBattery
    property int told: 100
    onThereChanged: look()
    onPercentChanged: look()
    onAwayChanged: look()
    function look(): void { if (there) check(percent, away, battery?.timeToEmpty ?? 0) }
    function check(percent: int, away: bool, seconds: real): void {
        if (!away) {
            told = 100
            const old = Notices.popups.find(p => p.tag === "battery")
            if (old) Notices.drop(old, false)
            return
        }
        const level = percent <= 0 ? 100 : percent <= 5 ? 5 : percent <= 10 ? 10 : percent <= 20 ? 20 : 100      // 0: not known yet
        if (level >= told) return
        told = level
        const minutes = Math.round(seconds / 60)
        Notices.add({ key: Notices.nextKey++, notification: null, app: "hyprdots", tag: "battery", title: level === 5 ? "Plug in now, " + percent + "% left" : "Battery low, " + percent + "% left",
                      body: level === 5 ? "The laptop switches off at 2%" : minutes > 1 && minutes < 600 ? "About " + (minutes >= 60 ? Math.floor(minutes / 60) + " h " + String(minutes % 60).padStart(2, "0") + " min" : minutes + " min") : "",
                      icon: "", image: "", urgency: level === 5 ? NotificationUrgency.Critical : NotificationUrgency.Normal, count: 1, value: -1, seconds: level === 5 ? 0 : level === 10 ? 30 : 12, time: Date.now(), actions: false })
    }
}
