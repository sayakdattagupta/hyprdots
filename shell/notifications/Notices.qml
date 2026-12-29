pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Notifications

// takes notifications from programs, keeps the last 30
Singleton {
    id: root
    property var popups: []     // newest first: { key, notification or null, app, title, body, icon, image, urgency, count, value, until }
    property var history: []    // the same, newest first
    property int nextKey: 1

    function seconds(urgency: int): int { return urgency === NotificationUrgency.Critical ? 0 : urgency === NotificationUrgency.Low ? 4 : 8 }
    function tag(n: var): string { return n.hints["x-canonical-private-synchronous"] ?? n.hints["x-dunst-stack-tag"] ?? "" }

    function add(entry: var): void {
        // the same text again counts up, the same tag replaces
        const same = popups.find(p => p.app === entry.app && (entry.tag ? p.tag === entry.tag : p.title === entry.title && p.body === entry.body))
        if (same) {
            entry.count = entry.tag ? 1 : same.count + 1
            drop(same, false)
        }
        popups = [entry, ...popups]
        if (popups.length > 5) drop(popups[popups.length - 1], true)
    }
    function local(title: string, body: string): void {
        add({ key: nextKey++, notification: null, app: "hyprdots", tag: title, title, body, icon: "", image: "", urgency: 1, count: 1, value: -1, seconds: 8 })
    }
    function drop(entry: var, keep: bool): void {
        if (!popups.some(p => p.key === entry.key)) return
        popups = popups.filter(p => p.key !== entry.key)
        if (keep) history = [Object.assign({}, entry, { notification: null }), ...history].slice(0, 30)
        if (entry.notification) entry.notification.dismiss()
    }
    function closeAll(): void { for (const p of [...popups].reverse()) drop(p, true) }
    function last(): void {
        if (!history.length) return
        const [entry, ...rest] = history
        history = rest
        popups = [Object.assign({}, entry, { key: nextKey++, seconds: 8 }), ...popups].slice(0, 5)
    }

    NotificationServer {
        keepOnReload: false
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        actionsSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true
            const entry = {
                key: root.nextKey++, notification: n, app: n.appName, tag: root.tag(n), title: n.summary, body: n.body,
                icon: n.appIcon, image: n.image, urgency: n.urgency, count: 1, value: n.hints["value"] ?? -1,
                seconds: n.expireTimeout > 0 ? n.expireTimeout : n.expireTimeout === 0 ? 0 : root.seconds(n.urgency)
            }
            // the program took it back, or sent a new version of it
            n.closed.connect(() => { entry.notification = null; root.drop(entry, true) })
            root.add(entry)
        }
    }

    GlobalShortcut { appid: "hyprdots"; name: "notifications-close"; description: "Close all notifications"; onPressed: root.closeAll() }
    GlobalShortcut { appid: "hyprdots"; name: "notifications-last"; description: "Last notification again"; onPressed: root.last() }
}
