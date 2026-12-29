pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// everything from generated/shell.json, which theme/apply.sh writes. Follows changes by itself
Singleton {
    id: root
    property var t: ({})

    readonly property color bg: t.bg ?? "#000000"
    readonly property color bgAlt: t.bg_alt ?? "#000000"
    readonly property color surface: t.surface ?? "#141414"
    readonly property color overlay: t.overlay ?? "#2e2e2e"
    readonly property color fg: t.fg ?? "#e8e8e8"
    readonly property color fgDim: t.fg_dim ?? "#a0a0a0"
    readonly property color muted: t.muted ?? "#5c5c5c"
    readonly property color accent: t.accent ?? "#ffffff"
    readonly property color accent2: t.accent2 ?? "#bdbdbd"
    readonly property color onAccent: t.on_accent ?? "#000000"
    readonly property color urgent: t.urgent ?? "#ff3b3b"
    readonly property color warn: t.warn ?? "#d0d0d0"
    readonly property color ok: t.ok ?? "#ffffff"

    readonly property string font: t.font ?? "monospace"
    readonly property int fontPx: t.font_px ?? 16
    readonly property real border: t.border ?? 4
    readonly property real radius: t.radius ?? 0
    readonly property real radiusSmall: radius * 0.6
    readonly property real gap: t.gap ?? 6
    readonly property var ic: t.ic ?? ({})

    readonly property bool barBottom: t.bar_position === "bottom"
    readonly property real barHeight: t.bar_height ?? 30
    readonly property real barBorder: t.bar_border ?? 3
    readonly property real barOpacity: t.bar_opacity ?? 1

    // how long a fade takes, 0 when animations are off
    readonly property int fade: t.animations === "off" ? 0 : Math.round(120 * (t.anim_speed ?? 1))

    function alpha(c: color, a: real): color { return Qt.rgba(c.r, c.g, c.b, a) }

    FileView {
        path: Quickshell.shellPath("../generated/shell.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { root.t = JSON.parse(text()) }
            catch (e) { console.warn("shell.json is not readable, keeping the old theme:", e) }
        }
    }
}
