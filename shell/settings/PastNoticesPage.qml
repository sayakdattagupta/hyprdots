import QtQuick
import Quickshell
import qs.common
import qs.notifications

Page {
    id: page
    name: "Notifications"
    Setting { title: "Delete automatically after"; words: "notification history keep old clear"; KeepFor { value: Notices.days; onChosen: v => Notices.days = v } }
    Setting {
        title: "Delete older than"; words: "notification history clean clear remove"
        KeepFor { id: age; never: false; value: 7; onChosen: v => value = v }
        SureButton { label: "Delete"; onConfirmed: Notices.older(age.value) }
    }
    PastList {
        visible: page.current && !page.query
        noun: "notifications"; hint: "Search notifications"; empty: "No notifications"; rich: true
        items: visible ? Notices.history.map(h => ({ key: h.key, time: h.time, title: h.title, body: h.body, kind: Notices.kind(h), source: Notices.nameOf(h), file: h.file ?? "", copy: Notices.hasCopy(h), app: !h.file && !h.copy && Notices.canOpen(h),
            icon: h.icon ? (h.icon[0] === "/" ? "file://" + h.icon : Quickshell.iconPath(h.icon, true)) : "", hay: (h.title + " " + h.body + " " + h.app + " " + Notices.nameOf(h) + " " + Notices.kind(h)).toLowerCase() })).sort((a, b) => b.time - a.time || b.key - a.key) : []
        sources: true; bySource: Notices.byApp; onGrouped: on => Notices.byApp = on
        onRemoved: keys => Notices.remove(keys)
        onWiped: Notices.remove(Notices.history.map(h => h.key))
        onCopied: key => { const h = Notices.history.find(h => h.key === key); if (h) Notices.copyAgain(h) }
        onReached: key => { const h = Notices.history.find(h => h.key === key); if (h) Notices.open(h) }
        onOpened: what => Run.script("open", what)
    }
}
