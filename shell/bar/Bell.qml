import QtQuick
import Quickshell
import qs.common
import qs.drop
import qs.notifications

// only there when there is something to read, or when notifications are held back
BarItem {
    id: root
    shown: Notices.history.length > 0 || Notices.quiet
    active: Drops.name === "notes"
    glyph: (Notices.quiet ? Theme.ic.bell_off : Theme.ic.bell) ?? ""
    glyphColor: Notices.quiet ? Theme.muted : Notices.unread > 0 ? Theme.accent : Theme.fgDim
    text: Notices.unread > 0 ? String(Notices.unread) : ""
    onClicked: button => { if (button === Qt.LeftButton) Drops.toggle("notes", root, root.QsWindow.window.screen); else Notices.quiet = !Notices.quiet }
}
