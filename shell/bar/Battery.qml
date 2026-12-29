import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.common
import qs.drop
import qs.settings

BarItem {
    id: root
    active: Drops.name === "quick"
    readonly property var battery: UPower.displayDevice
    readonly property int percent: Math.round((battery?.percentage ?? 0) * 100)
    readonly property bool charging: battery?.state === UPowerDeviceState.Charging
    readonly property bool low: percent < 15 && UPower.onBattery
    shown: battery?.isLaptopBattery ?? false

    glyph: (charging ? Theme.ic.charging : low ? Theme.ic.bat_0 : percent < 40 ? Theme.ic.bat_1 : percent < 60 ? Theme.ic.bat_2
            : percent < 80 ? Theme.ic.bat_3 : Theme.ic.bat_full) ?? ""
    glyphColor: charging ? Theme.ok : low ? Theme.urgent : Theme.accent
    text: percent + "%"
    textColor: low ? Theme.urgent : Theme.fg
    onClicked: button => button === Qt.RightButton ? Settings.show("Overview") : Drops.toggle("quick", root, root.QsWindow.window.screen)
}
