pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import Quickshell.Services.Pipewire
import qs.common

// what is playing: puts together the sound of a program, its player controls and its window
Singleton {
    id: root
    readonly property var streams: Pipewire.nodes.values.filter(n => n.audio && n.type === PwNodeType.AudioOutStream && !Outputs.isInner(n) && app(n))
    PwObjectTracker { objects: Pipewire.nodes.values.filter(n => n.type === PwNodeType.AudioOutStream) }
    readonly property var players: Mpris.players.values.filter(p => p.trackTitle || p.isPlaying)

    // what the media keys control: what plays, or what was paused last
    readonly property var main: Mpris.players.values.find(p => p.isPlaying) ?? players[0] ?? null

    function app(node: var): string { return node.properties["application.name"] || node.properties["application.process.binary"] || node.description || node.name }
    function plain(text: var): string { return String(text ?? "").toLowerCase().replace(/[^a-z0-9]/g, "") }
    // names that say nothing about what is played
    function vague(name: string): bool { return !name || /^(audio ?stream|playback( stream)?|play ?stream|audio-src|output|sdl application|alsa playback.*|pw-cat|pipewire.*|audio|stream|webrtc.*|cubeb.*|simple dirmedia.*)$/i.test(name.trim()) }

    function sameProgram(player: var, node: var): bool {
        const words = [app(node), node.properties["application.process.binary"], node.properties["application.id"]].map(plain).filter(w => w)
        const names = [player.desktopEntry, player.identity, (player.dbusName ?? "").replace("org.mpris.MediaPlayer2.", "").replace(/\.instance.*$/, "")].map(plain).filter(w => w)
        return words.some(w => names.some(n => n.includes(w) || w.includes(n)))
    }
    // the player that belongs to a stream. A browser can have several of both, then the title decides
    function player(node: var): var {
        const mine = players.filter(p => sameProgram(p, node))
        if (mine.length === 0) return null
        const title = plain(node.properties["media.name"])
        const exact = mine.find(p => plain(p.trackTitle) && (title.includes(plain(p.trackTitle)) || plain(p.trackTitle).includes(title) && title))
        if (exact) return exact
        const rivals = streams.filter(s => app(s) === app(node))
        return mine.length === 1 && rivals.length === 1 ? mine[0] : null
    }
    function windowTitle(node: var): string {
        const pid = Number(node.properties["application.process.id"] ?? 0), name = plain(app(node))
        const list = Hyprland.toplevels.values
        const w = list.find(t => pid && t.lastIpcObject?.pid === pid) ?? list.find(t => name && plain(t.lastIpcObject?.class).includes(name))
        return clean(w?.title ?? "")
    }
    // the name of the program at the end of a title is not news
    function clean(title: string): string { return title.replace(/\s+[—–-]\s+(Mozilla Firefox|Firefox|Chromium|Google Chrome|Brave|Vivaldi|Opera|Microsoft Edge|LibreWolf|Zen Browser|mpv|VLC media player)( Private Browsing)?$/i, "").trim() }

    function title(node: var): string {
        const p = player(node), name = node.properties["media.name"] ?? ""
        return p?.trackTitle || (vague(name) || plain(name) === plain(app(node)) ? windowTitle(node) : clean(name)) || app(node)
    }
    function about(node: var): string {
        const p = player(node)
        return [p?.trackArtist, title(node) === app(node) ? "" : app(node)].filter(t => t).join("  ·  ")
    }
    // players that are paused or have no sound of their own right now
    readonly property var silent: players.filter(p => p.trackTitle && !streams.some(s => player(s) === p))
}
