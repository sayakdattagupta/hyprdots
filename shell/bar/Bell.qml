import QtQuick
import Quickshell
import qs.common
import qs.drop
import qs.notifications

// only there when there is something to read, or when notifications are held back
BarItem {
    id: root
    shown: Notices.history.length > 0 || Notices.still
    active: Drops.name === "notes"
    glyph: (Notices.still ? Theme.ic.bell_off : Theme.ic.bell) ?? ""
    glyphColor: Notices.still ? Theme.muted : Notices.unread > 0 ? Theme.accent : Theme.fgDim
    text: Notices.unread > 0 ? String(Notices.unread) : ""
    onClicked: button => { if (button === Qt.LeftButton) Drops.toggle("notes", root, root.QsWindow.window.screen); else Notices.setStill(!Notices.still) }
}
