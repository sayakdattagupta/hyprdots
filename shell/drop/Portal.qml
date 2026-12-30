pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import qs.common
import qs.notifications

// networks that want a login on a web page, in a hostel or hotel. NetworkManager finds out, bin/portal opens the page
Singleton {
    id: root
    readonly property string name: Nets.card?.networks.values.find(n => n.connected)?.name ?? ""
    readonly property var state: Networking.connectivity
    readonly property bool blocked: name !== "" && (state === NetworkConnectivity.Limited || state === NetworkConnectivity.None)
    // some networks just block everything. With an address given for them that means the same
    readonly property bool wants: name !== "" && state === NetworkConnectivity.Portal || blocked && !!pages[name]
    property bool needed: false        // both only after a moment, right after connecting it is always like that
    property bool offline: false
    onWantsChanged: sooner.restart()
    onBlockedChanged: sooner.restart()
    onNameChanged: { needed = offline = false; sooner.restart() }
    Timer { id: sooner; interval: root.wants && !root.blocked ? 1200 : root.blocked ? 6000 : 0; onTriggered: { root.needed = root.wants; root.offline = root.blocked && !root.wants } }

    onNeededChanged: {
        const old = Notices.popups.find(p => p.tag === "login")
        if (old) Notices.drop(old, false)
        if (needed) Notices.add({ key: Notices.nextKey++, app: "hyprdots", tag: "login", title: "Log in to " + name, body: "There is no internet before that", icon: "", image: "", urgency: 1, count: 1, value: -1, seconds: 0,
                                  time: Date.now(), actions: false, notification: { actions: [{ identifier: "login", text: "Log in", invoke: () => root.log() }], dismiss: () => {} } })
    }
    function log(): void { Run.script("portal", "open", ...(pages[name] ? [pages[name]] : [])) }
    // it looks again by itself only every few minutes
    Timer { interval: 10000; repeat: true; running: root.needed && Networking.canCheckConnectivity; onTriggered: Networking.checkConnectivity() }

    // --- addresses you gave: { network: address }
    property var pages: ({})
    function keep(network: string, address: string): string {      // what is kept of it, or nothing if it is not one
        let page = address.trim()
        if (page && !/^https?:\/\//i.test(page)) page = "http://" + page
        if (page && !/^https?:\/\/[^\s"'<>]+$/i.test(page)) return ""
        const all = Object.assign({}, pages)
        if (page) all[network] = page; else delete all[network]
        pages = all
        file.setText(JSON.stringify(all))
        return page
    }
    FileView { id: file; path: Quickshell.statePath("logins.json"); blockLoading: true; printErrors: false; onLoaded: { try { root.pages = JSON.parse(text()) } catch (e) {} } }
}
