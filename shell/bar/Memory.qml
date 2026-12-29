import qs.common

Reading {
    file: "/proc/meminfo"
    glyph: Theme.ic.mem ?? "RAM"
    read: text => {
        const get = name => Number(new RegExp("^" + name + ":\\s+(\\d+)", "m").exec(text)?.[1] ?? 0)
        return Math.round(100 * (1 - get("MemAvailable") / Math.max(1, get("MemTotal"))))
    }
}
