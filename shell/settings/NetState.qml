pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// what the network pages show: the connection, firewall, DNS, VPN and saved networks. bin/network and bin/wifi do the work
Singleton {
    id: root
    property int viewers: 0         // pages that are being looked at, nothing runs without one
    property var s: ({})
    property var saved: []          // saved Wi-Fi networks with their options
    property string opened: ""      // the one whose options are open
    property string busy: ""        // what is being changed right now
    property var errors: ({})       // by card, shown where the button was pressed
    readonly property var net: s.net ?? null
    readonly property var wall: s.firewall ?? ({})

    property int loading: 0
    function load(): void {
        if (loading) return
        loading = 2
        Run.job(["network", "json"], "", (ok, text) => { loading--; if (ok) try { s = JSON.parse(text) } catch (e) {} })
        Run.job(["wifi", "json"], "", (ok, text) => { loading--; if (ok) try { saved = JSON.parse(text) } catch (e) {} })
    }
    function run(card: string, what: string, words: var, input: string, then: var): void {
        if (busy) return
        busy = what; errors = Object.assign({}, errors, { [card]: "" })
        Run.job(words, input, (ok, text) => {
            busy = ""
            if (!ok) errors = Object.assign({}, errors, { [card]: text.trim() })
            else if (then) then(text)
            load()
        })
    }
    onViewersChanged: if (viewers) load(); else opened = ""
    // connections also change without us
    Process {
        command: ["nmcli", "monitor"]
        running: root.viewers > 0
        stdout: SplitParser { onRead: () => soon.restart() }
    }
    Timer { id: soon; interval: 600; onTriggered: if (!root.busy) root.load() }
    // the options of a saved network, from anywhere
    function options(name: string): void {
        Settings.reveal("Wi-Fi", "Saved networks")
        opened = saved.find(n => n.name === name)?.uuid ?? ""
        if (!opened) Run.job(["wifi", "json"], "", (ok, text) => { if (ok) try { saved = JSON.parse(text); opened = saved.find(n => n.name === name)?.uuid ?? "" } catch (e) {} })
    }
}
