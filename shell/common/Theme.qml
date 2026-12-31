pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// everything from generated/shell.json, which theme/apply.sh writes. Follows changes by itself
Singleton {
    id: root
    property var saved: ({})
    property var trial: ({})       // values the look panel tries out, gone as soon as something is saved
    readonly property var t: Object.assign({}, saved, trial)
    function tryOut(values: var): void { trial = Object.assign({}, trial, values) }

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
    readonly property int smallPx: fontPx - 3
    readonly property string barFont: t.bar_font || font
    readonly property int barPx: t.bar_font_px ?? fontPx - 1
    readonly property var ic: t.ic ?? ({})
    readonly property string mod: ({ ALT: "Alt", SUPER: "Super" })[t.mod ?? "SUPER"] ?? "Super"      // the main key

    // --- shape
    readonly property real border: t.border ?? 2
    readonly property real radius: t.radius ?? 0
    readonly property bool round: radius > 0
    readonly property real radiusSmall: Math.min(9, radius * 0.6)
    readonly property real gap: (t.gaps_inner ?? 6) + (t.gaps_outer ?? 0)

    // --- menus and popups
    readonly property bool thin: t.popup_border === "thin"
    readonly property real line: thin ? 1 : border
    readonly property color lineColor: thin ? alpha(overlay, 0.9) : accent
    readonly property color popup: alpha(bg, t.popup_opacity ?? 1)
    // boxes inside them. A little see-through, so they work on any background
    readonly property color card: thin ? alpha(surface, 0.55) : "transparent"
    readonly property color hover: alpha(overlay, 0.6)
    readonly property bool shadow: t.shadows === "soft" && t.effects !== false

    // --- bar
    readonly property string barStyle: t.bar_style ?? "full"
    readonly property bool barBottom: t.bar_position === "bottom"
    readonly property real barHeight: t.bar_height ?? 30
    readonly property real barBorder: barStyle === "full" ? t.bar_border ?? 0 : 0
    readonly property real barMargin: barStyle === "full" ? 0 : Math.max(4, Math.min(8, gap))
    readonly property color bar: alpha(bgAlt, t.bar_opacity ?? 1)

    // --- movement
    readonly property bool moves: t.animations !== "off" && t.effects !== false
    readonly property var layer: (t.anim_layers ?? "fade smooth").split(" ")
    readonly property string motion: moves ? layer[0] : "off"
    readonly property int fade: moves ? Math.round(60 * (t.anim_speed ?? 1)) : 0
    readonly property int slow: moves ? Math.round(110 * (t.anim_speed ?? 1)) : 0
    readonly property int curve: ({ snappy: Easing.OutExpo, linear: Easing.Linear, spring: Easing.OutBack, bouncy: Easing.OutBack })[layer[1]] ?? Easing.OutCubic
    readonly property var overviewStyle: (t.anim_overview ?? "zoom snappy").split(" ")
    readonly property string overviewMotion: moves ? overviewStyle[0] : "off"
    readonly property int overviewTime: overviewMotion === "off" ? 0 : Math.round(160 * (t.anim_speed ?? 1))
    readonly property int overviewCurve: ({ snappy: Easing.OutExpo, linear: Easing.Linear })[overviewStyle[1]] ?? Easing.OutCubic
    readonly property string wallpaper: { const w = t.wallpaper ?? ""; return !w ? "" : "file://" + (w[0] === "/" ? w : Quickshell.shellPath("../" + w)) }
    readonly property real overshoot: layer[1] === "bouncy" ? 2.2 : 1.0

    // a time as you want to see it: from a date, or from "18:30"
    readonly property bool twelve: t.twelve ?? false
    function time(at: var): string {
        if (typeof at !== "string") return Qt.formatTime(at, twelve ? "h:mm AP" : "HH:mm")
        const m = at.match(/^(\d\d?):(\d\d)$/)
        return !twelve || !m ? at : ((Number(m[1]) + 11) % 12 + 1) + ":" + m[2] + (Number(m[1]) % 24 < 12 ? " AM" : " PM")
    }
    function bullet(on: bool): string { return round ? (on ? "● " : "○ ") : (on ? "■ " : "□ ") }
    function alpha(c: color, a: real): color { return Qt.rgba(c.r, c.g, c.b, a) }

    FileView {
        path: Quickshell.shellPath("../generated/shell.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try { root.saved = JSON.parse(text()); root.trial = {} }
            catch (e) { console.warn("shell.json is not readable, keeping the old theme:", e) }
        }
    }
}
