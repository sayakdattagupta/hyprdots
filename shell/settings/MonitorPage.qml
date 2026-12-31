import QtQuick
import Quickshell.Io
import qs.common

// what the laptop is doing right now. Only measured while this page can be seen
Page {
    id: page
    name: "Monitor"
    property var s: ({})
    property var past: ({})            // the last minute of each reading
    property string by: "cpu"
    readonly property bool ready: s.cpu !== undefined

    function take(line: string): void {
        let now
        try { now = JSON.parse(line) } catch (e) { return }
        const next = {}
        for (const k of ["cpu", "gpu", "down", "up", "reads", "writes", "chip"]) next[k] = [...(past[k] ?? []), now[k] ?? 0].slice(-60)
        next.fan = [...(past.fan ?? []), now.fans?.[0] ?? 0].slice(-60); next.fan2 = [...(past.fan2 ?? []), now.fans?.[1] ?? 0].slice(-60)
        next.temp = [...(past.temp ?? []), now.temp ?? 0].slice(-60); next.gpuTemp = [...(past.gpuTemp ?? []), now.gpuTemp ?? 0].slice(-60)
        next.mem = [...(past.mem ?? []), 100 * now.mem / now.memAll].slice(-60)
        past = next; s = now
    }
    onVisibleChanged: if (!visible) { past = {}; s = {} }
    Process {
        command: [Run.root + "/bin/stats"]
        running: page.visible
        stdout: SplitParser { onRead: line => page.take(line) }
    }

    function gb(bytes) { const g = (bytes ?? 0) / 1073741824; return g < 10 ? g.toFixed(1) : Math.round(g) }
    function size(bytes) { return bytes >= 1073741824 ? gb(bytes) + " GB" : Math.round(bytes / 1048576) + " MB" }
    function rate(bytes) { const b = bytes ?? 0; return b >= 1048576 ? (b / 1048576).toFixed(1) + " MB/s" : Math.round(b / 1024) + " KB/s" }
    function round(v, unit) { return v === null || v === undefined ? "" : Math.round(v) + unit }
    function join(...parts) { return parts.filter(p => p).join("   ") }

    component Card: Rectangle {
        id: card
        property string title
        property string value
        property bool available: true      // so the search can point at it
        default property alias inside: rest.data
        width: (parent.width - 12) / 2; height: rest.y + rest.height + 12
        color: Theme.alpha(Theme.overlay, 0.18)
        Label { x: 12; y: 8; text: card.title; color: Theme.fgDim }
        Label { anchors { right: parent.right; rightMargin: 12 } y: 6; text: card.value; font { bold: true; pixelSize: Theme.fontPx + 3 } }
        Column {
            id: rest
            x: 12; y: 38; width: parent.width - 24; spacing: 8
        }
    }
    component Foot: Label { width: parent?.width ?? 0; elide: Text.ElideRight; color: Theme.fgDim; font.pixelSize: Theme.smallPx }

    Setting {
        title: "Uptime"; words: "cpu processor gpu graphics memory ram network disk storage temperature fan watts usage speed stats task manager performance"
        about: page.ready ? "Up for " + (Math.floor(page.s.uptime / 86400) ? Math.floor(page.s.uptime / 86400) + " days " : "") + Math.floor(page.s.uptime % 86400 / 3600) + " h " + Math.floor(page.s.uptime % 3600 / 60) + " min" : ""
        below: Flow {
            width: parent.width; spacing: 12; opacity: page.ready ? 1 : 0.3
            Card {
                title: "Processor"; value: page.round(page.s.cpu, "%")
                Graph { width: parent.width; values: page.past.cpu ?? [] }
                Row {   // one bar for each core
                    id: cores
                    width: parent.width; height: 18; spacing: 2
                    Repeater {
                        model: (page.s.cores ?? []).length
                        Rectangle {
                            required property int index
                            width: (cores.width - 2 * ((page.s.cores ?? []).length - 1)) / Math.max(1, (page.s.cores ?? []).length); height: cores.height; color: Theme.alpha(Theme.overlay, 0.45)
                            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: parent.height * ((page.s.cores ?? [])[parent.index] ?? 0) / 100; color: Theme.accent }
                        }
                    }
                }
                Foot { text: page.join(page.s.mhz ? (page.s.mhz / 1000).toFixed(1) + " GHz" : "", page.round(page.s.temp, " °C"), (page.s.cores ?? []).length + " threads") }
            }
            Card {
                title: "Memory"; value: page.ready ? page.gb(page.s.mem) + " of " + page.gb(page.s.memAll) + " GB" : ""
                Graph { width: parent.width; values: page.past.mem ?? [] }
                Item { width: 1; height: 18
                       Rectangle { width: parent.parent.width; height: 18; color: Theme.alpha(Theme.overlay, 0.45)
                                   Rectangle { width: parent.width * (page.s.mem ?? 0) / (page.s.memAll ?? 1); height: parent.height; color: Theme.accent }
                                   Rectangle { x: parent.width * (page.s.mem ?? 0) / (page.s.memAll ?? 1); width: Math.min(parent.width - x, parent.width * (page.s.cache ?? 0) / (page.s.memAll ?? 1)); height: parent.height; color: Theme.alpha(Theme.accent2, 0.5) } } }
                Foot { text: page.join("cached " + page.gb(page.s.cache) + " GB", page.s.swapAll ? "swap " + page.gb(page.s.swap) + " of " + page.gb(page.s.swapAll) + " GB" : "") }
            }
            Card {
                title: "Graphics"; value: page.round(page.s.gpu, "%"); visible: page.s.gpu !== null
                Graph { width: parent.width; values: page.past.gpu ?? [] }
                Foot { text: page.join(page.round(page.s.gpuMhz, " MHz"), page.round(page.s.gpuTemp, " °C"), page.s.vramAll ? "memory " + page.gb(page.s.vram) + " of " + page.gb(page.s.vramAll) + " GB" : "") }
            }
            Card {
                title: "Chip power"; value: page.s.chip !== null && page.s.chip !== undefined ? page.s.chip.toFixed(1) + " W" : ""; visible: page.s.chip !== null
                Graph { width: parent.width; values: page.past.chip ?? []; ceiling: 0; least: 20 }
                Foot { text: page.s.status === "Discharging" ? "laptop " + (page.s.battery ?? 0).toFixed(1) + " W" : page.s.status === "Charging" ? "charging with " + (page.s.battery ?? 0).toFixed(0) + " W" : "plugged in" }
            }
            Card {
                title: "Fans"; visible: (page.s.fans ?? []).length > 0
                readonly property var f: (page.s.fans ?? []).map(f => Math.round(f))
                value: f.some(v => v > 0) ? Math.max(...f) + " rpm" : "Off"
                Graph { width: parent.width; values: page.past.fan ?? []; second: page.past.fan2 ?? []; ceiling: 0; least: 3000 }
                Foot { text: parent.parent.f.length > 1 && parent.parent.f.some(v => v > 0) ? "processor " + parent.parent.f[0] + "   graphics " + parent.parent.f[1] : "" }
            }
            Card {
                title: "Temperature"; value: page.round(page.s.temp, " °C"); visible: !!page.s.temp
                Graph { width: parent.width; values: page.past.temp ?? []; second: page.past.gpuTemp ?? [] }
                Foot { text: page.join(page.s.gpuTemp ? "graphics " + page.round(page.s.gpuTemp, " °C") : "", page.s.diskTemp ? "disk " + page.round(page.s.diskTemp, " °C") : "") }
            }
            Card {
                title: "Network"; value: "↓ " + page.rate(page.s.down)
                Graph { width: parent.width; values: page.past.down ?? []; second: page.past.up ?? []; ceiling: 0; least: 65536 }
                Foot { text: "↑ " + page.rate(page.s.up) }
            }
            Card {
                title: "Disk" + (page.s.diskAll ? ", " + Math.round(100 * page.s.disk / page.s.diskAll) + "% full" : ""); value: page.rate((page.s.reads ?? 0) + (page.s.writes ?? 0))
                Graph { width: parent.width; values: page.past.reads ?? []; second: page.past.writes ?? []; ceiling: 0; least: 1048576 }
                Foot { text: page.join("read " + page.rate(page.s.reads), "write " + page.rate(page.s.writes)) }
            }
        }
    }
    Setting {
        title: "Programs"; tip: "The ones that use the most, with all their processes"; words: "process task manager cpu memory usage"
        Choices { options: [{ value: "cpu", text: "Processor" }, { value: "mem", text: "Memory" }]; value: page.by; onChosen: v => page.by = v }
        below: Column {
            width: parent.width; spacing: 4
            readonly property var list: [...(page.s.programs ?? [])].sort((a, b) => b[page.by] - a[page.by]).slice(0, 7)
            readonly property real most: Math.max(page.by === "cpu" ? 5 : 1, ...list.map(p => p[page.by]))
            id: table
            Repeater {
                model: 7
                Item {
                    required property int index
                    readonly property var p: table.list[index] ?? null
                    width: parent.width; height: 28; visible: p !== null
                    Rectangle { width: parent.width * Math.min(1, (parent.p?.[page.by] ?? 0) / table.most); height: parent.height; color: Theme.alpha(Theme.accent, 0.12) }
                    Label { x: 10; width: parent.width - 260; height: parent.height; text: parent.p?.name ?? ""; elide: Text.ElideRight }
                    Label { anchors { right: parent.right; rightMargin: 120 } height: parent.height; text: (parent.p?.cpu ?? 0).toFixed(1) + "%"; color: page.by === "cpu" ? Theme.fg : Theme.fgDim }
                    Label { anchors { right: parent.right; rightMargin: 10 } height: parent.height; text: page.size(parent.p?.mem ?? 0); color: page.by === "mem" ? Theme.fg : Theme.fgDim }
                }
            }
        }
    }
}
