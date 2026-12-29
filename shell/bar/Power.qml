import QtQuick
import qs.common
import qs.menu

BarItem {
    glyph: Theme.ic.power ?? "⏻"
    glyphColor: Theme.urgent
    onClicked: Menus.power()
}
