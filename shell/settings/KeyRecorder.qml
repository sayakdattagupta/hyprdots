import QtQuick
import qs.common

// waits for new keys. Hyprland does nothing with them meanwhile, see RECORD in hypr/keys.lua. caught("SUPER + SHIFT + X"), or ended() without.
// keep: goes on after one, for the training. plain(event): a key without Ctrl, Alt or Super, if somebody wants those
Item {
    id: root
    property bool waiting: false
    property bool keep: false
    property var plain: null
    signal caught(string keys)
    signal ended()
    property bool late: false          // it ended because nothing was pressed
    function start(): void { late = false; waiting = true; forceActiveFocus(); Run.job(["keys", "listen", "on"], "", null); timer.restart() }
    function stop(): void { if (!waiting) return; waiting = false; timer.stop(); focus = false; Run.job(["keys", "listen", "off"], "", null) }
    onVisibleChanged: if (!visible && waiting) { stop(); ended() }
    Component.onDestruction: if (waiting) Run.job(["keys", "listen", "off"], "", null)
    onActiveFocusChanged: if (waiting && !activeFocus) forceActiveFocus()
    Timer { id: timer; interval: 11000; onTriggered: { root.late = true; root.stop(); root.ended() } }

    readonly property var named: ({ [Qt.Key_Return]: "Return", [Qt.Key_Enter]: "Return", [Qt.Key_Escape]: "Escape", [Qt.Key_Tab]: "Tab", [Qt.Key_Backtab]: "Tab", [Qt.Key_Space]: "space", [Qt.Key_Backspace]: "BackSpace", [Qt.Key_Delete]: "Delete", [Qt.Key_Insert]: "Insert",
        [Qt.Key_Left]: "left", [Qt.Key_Right]: "right", [Qt.Key_Up]: "up", [Qt.Key_Down]: "down", [Qt.Key_Home]: "Home", [Qt.Key_End]: "End", [Qt.Key_PageUp]: "Prior", [Qt.Key_PageDown]: "Next", [Qt.Key_Print]: "Print", [Qt.Key_SysReq]: "Print", [Qt.Key_Pause]: "Pause", [Qt.Key_Menu]: "Menu",
        [Qt.Key_Minus]: "minus", [Qt.Key_Underscore]: "minus", [Qt.Key_Equal]: "equal", [Qt.Key_Plus]: "equal", [Qt.Key_BracketLeft]: "bracketleft", [Qt.Key_BraceLeft]: "bracketleft", [Qt.Key_BracketRight]: "bracketright", [Qt.Key_BraceRight]: "bracketright", [Qt.Key_Semicolon]: "semicolon", [Qt.Key_Colon]: "semicolon",
        [Qt.Key_Apostrophe]: "apostrophe", [Qt.Key_QuoteDbl]: "apostrophe", [Qt.Key_QuoteLeft]: "grave", [Qt.Key_AsciiTilde]: "grave", [Qt.Key_Backslash]: "backslash", [Qt.Key_Bar]: "backslash", [Qt.Key_Comma]: "comma", [Qt.Key_Less]: "comma", [Qt.Key_Period]: "period", [Qt.Key_Greater]: "period", [Qt.Key_Slash]: "slash", [Qt.Key_Question]: "slash",
        [Qt.Key_Exclam]: "1", [Qt.Key_At]: "2", [Qt.Key_NumberSign]: "3", [Qt.Key_Dollar]: "4", [Qt.Key_Percent]: "5", [Qt.Key_AsciiCircum]: "6", [Qt.Key_Ampersand]: "7", [Qt.Key_Asterisk]: "8", [Qt.Key_ParenLeft]: "9", [Qt.Key_ParenRight]: "0",
        [Qt.Key_VolumeUp]: "XF86AudioRaiseVolume", [Qt.Key_VolumeDown]: "XF86AudioLowerVolume", [Qt.Key_VolumeMute]: "XF86AudioMute", [Qt.Key_MediaPlay]: "XF86AudioPlay", [Qt.Key_MediaTogglePlayPause]: "XF86AudioPlay", [Qt.Key_MediaNext]: "XF86AudioNext", [Qt.Key_MediaPrevious]: "XF86AudioPrev",
        [Qt.Key_MonBrightnessUp]: "XF86MonBrightnessUp", [Qt.Key_MonBrightnessDown]: "XF86MonBrightnessDown", [Qt.Key_Launch1]: "XF86Launch1", [Qt.Key_Calculator]: "XF86Calculator", [Qt.Key_HomePage]: "XF86HomePage" })
    readonly property var alone: [Qt.Key_Shift, Qt.Key_Control, Qt.Key_Alt, Qt.Key_AltGr, Qt.Key_Meta, Qt.Key_Super_L, Qt.Key_Super_R, Qt.Key_Hyper_L, Qt.Key_CapsLock, Qt.Key_NumLock]
    function nameOf(event: var): string {
        const k = event.key
        if (k >= Qt.Key_A && k <= Qt.Key_Z || k >= Qt.Key_0 && k <= Qt.Key_9) return String.fromCharCode(k)
        if (k >= Qt.Key_F1 && k <= Qt.Key_F24) return "F" + (k - Qt.Key_F1 + 1)
        return named[k] ?? (event.nativeScanCode > 8 ? "code:" + event.nativeScanCode : "")
    }
    Keys.onPressed: event => {
        if (!waiting) return
        event.accepted = true
        if (event.isAutoRepeat || alone.includes(event.key)) return
        if (plain && !(event.modifiers & (Qt.MetaModifier | Qt.ControlModifier | Qt.AltModifier)) && plain(event)) return
        const m = event.modifiers, held = [m & Qt.MetaModifier ? "SUPER" : "", m & Qt.ControlModifier ? "CTRL" : "", m & Qt.AltModifier ? "ALT" : "", m & Qt.ShiftModifier ? "SHIFT" : ""].filter(x => x)
        const over = event.key === Qt.Key_Escape && !held.length
        if (keep && !over) { timer.restart(); Run.job(["keys", "listen", "on"], "", null) } else stop()
        if (over) return ended()
        const name = nameOf(event)
        if (name) caught([...held, name].join(" + ")); else ended()
    }
}
