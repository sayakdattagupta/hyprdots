import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.common
import qs.drop

// only there while windows are hidden. One comes back at once, more are shown as a list
BarItem {
    id: root
    shown: Windows.hidden.length > 0
    visible: shown
    width: shown ? implicitWidth : 0
    active: Drops.name === "hidden"
    glyph: Theme.ic.win_hidden ?? ""
    text: Theme.ic.win_hidden ? String(Windows.hidden.length) : Windows.hidden.length + " hidden"
    onClicked: button => {
        if (Windows.hidden.length === 1 || button !== Qt.LeftButton) { Drops.close(); Windows.bring(Windows.hidden[Windows.hidden.length - 1]) }
        else Drops.toggle("hidden", root, root.QsWindow.window.screen)
    }
}
