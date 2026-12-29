import qs.common

Reading {
    property var last: null
    file: "/proc/stat"
    warnAt: 85
    glyph: Theme.ic.cpu ?? "CPU"
    read: text => {
        const n = text.split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number)
        const now = { all: n.reduce((a, b) => a + b, 0), idle: n[3] + n[4] }, before = last
        last = now
        return before && now.all > before.all ? Math.round(100 * (1 - (now.idle - before.idle) / (now.all - before.all))) : 0
    }
}
