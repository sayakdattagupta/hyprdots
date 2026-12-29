import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.common
import qs.drop

BarItem {
    id: root
    active: Drops.name === "sound"
    readonly property var audio: Pipewire.defaultAudioSink?.audio ?? null
    readonly property int percent: Math.round((audio?.volume ?? 0) * 100)
    shown: audio !== null

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    glyph: audio?.muted ? Theme.ic.mute ?? "" : percent < 50 ? Theme.ic.vol_low ?? "" : Theme.ic.vol ?? ""
    glyphColor: audio?.muted ? Theme.muted : Theme.accent
    text: audio?.muted ? "muted" : percent + "%"
    textColor: audio?.muted ? Theme.muted : Theme.fg
    onClicked: button => {
        if (button === Qt.MiddleButton) audio.muted = !audio.muted
        else if (button === Qt.LeftButton) Drops.toggle("sound", root, root.QsWindow.window.screen)
        else Run.command(["pavucontrol"], "")
    }
    onScrolled: steps => audio.volume = Math.max(0, Math.min(1, audio.volume + steps * 0.05))
}
