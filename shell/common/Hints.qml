pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Ctrl+/ shows or hides the shortcuts of the window you are in, everywhere at once. Drawn by KeyHelp
Singleton {
    id: root
    property bool on: false
    property bool still: false         // where they are always there, in the overview, unless they were hidden
    FileView {
        id: file
        path: Quickshell.statePath("hints.json")
        blockLoading: true; printErrors: false
        onLoaded: { try { const s = JSON.parse(text()); root.on = s.on === true; root.still = s.still === true } catch (e) {} }
    }
    function key(event: var, always: bool): bool {
        if (!(event.modifiers & Qt.ControlModifier) || event.key !== Qt.Key_Slash && event.key !== Qt.Key_Question) return false
        event.accepted = true
        if (!event.isAutoRepeat) { if (always) still = !still; else on = !on; file.setText(JSON.stringify({ on, still })) }
        return true
    }
}
