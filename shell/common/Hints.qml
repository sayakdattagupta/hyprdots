pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Ctrl+/ shows or hides the shortcuts of the window you are in, everywhere at once. Drawn by KeyHelp
Singleton {
    id: root
    property bool on: false
    FileView {
        id: file
        path: Quickshell.statePath("hints.json")
        blockLoading: true; printErrors: false
        onLoaded: { try { root.on = JSON.parse(text()).on === true } catch (e) {} }
    }
    function key(event: var): bool {
        if (!(event.modifiers & Qt.ControlModifier) || event.key !== Qt.Key_Slash && event.key !== Qt.Key_Question) return false
        event.accepted = true
        if (!event.isAutoRepeat) { on = !on; file.setText(JSON.stringify({ on })) }
        return true
    }
}
