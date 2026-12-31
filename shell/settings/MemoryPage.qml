import QtQuick
import qs.common

// how the built-in memory is split between graphics and the system
Page {
    id: page
    name: "Graphics memory"
    readonly property var u: Laptop.s.uma
    readonly property var options: u?.options ?? []
    property int want: -2          // the picked option, -2 is none, -1 the one only Windows can set
    // what the next boot will use. A size set in Windows is not in the list, then it is the one in use now
    readonly property int next: options.find(o => o.id === u.chosen && o.id >= 0)?.mb ?? u?.live ?? 0
    readonly property var picked: options.find(o => o.id === want) ?? null
    function gb(mb) { return mb < 1024 ? mb + " MB" : Math.round(mb / 102.4) / 10 + " GB" }
    function rest(mb) { return gb((u?.total ?? 0) - mb) }

    Setting {
        title: "Memory split"; words: "vram uma ram amd graphics gpu adrenalin variable custom"; available: !!page.u
        about: "Applies after a reboot"; tip: "Windows uses the same setting. Shut it down fully before you change this, not hibernated"
        Label { color: Theme.fgDim; text: page.next !== page.u?.live ? page.gb(page.next) + " after a reboot" : "" }
        below: [
            // the split as it is now
            Item {
                width: parent.width; height: 42
                Rectangle {
                    id: whole
                    width: parent.width; height: 14; color: Theme.overlay
                    readonly property real part: (page.picked ? page.picked.mb : page.u?.live ?? 0) / Math.max(1, page.u?.total ?? 1)
                    Rectangle { width: Math.round(parent.width * whole.part); height: parent.height; color: Theme.accent
                                Behavior on width { NumberAnimation { duration: Theme.slow; easing.type: Easing.OutCubic } } }
                }
                Label { y: 20; height: 24; text: page.gb(page.picked ? page.picked.mb : page.u?.live ?? 0) + " graphics"; font.pixelSize: Theme.smallPx }
                Label { y: 20; height: 24; anchors.right: parent.right; text: page.rest(page.picked ? page.picked.mb : page.u?.live ?? 0) + " system"; color: Theme.fgDim; font.pixelSize: Theme.smallPx }
            },
            Grid {
                id: grid
                width: parent.width; columns: width < 440 ? 2 : 4; spacing: 8
                Repeater {
                    model: page.options
                    Rectangle {
                        id: tile
                        required property var modelData
                        readonly property bool now: modelData.mb === page.next
                        readonly property bool on: page.want === -2 ? now : page.want === modelData.id
                        width: Math.floor((grid.width - 8 * (grid.columns - 1)) / grid.columns); height: 62
                        radius: Theme.radiusSmall
                        color: on ? Theme.accent : area.containsMouse ? Theme.hover : Theme.alpha(Theme.overlay, 0.45)
                        border { width: now && !on ? 1 : 0; color: Theme.accent }
                        Label { x: 12; y: 9; text: page.gb(tile.modelData.mb); color: tile.on ? Theme.onAccent : Theme.fg; font.bold: true }
                        Label { anchors { right: parent.right; rightMargin: 12 } y: 11; text: tile.modelData.name; color: tile.on ? Theme.onAccent : Theme.fgDim; font.pixelSize: Theme.smallPx }
                        Label { x: 12; y: 34; text: page.rest(tile.modelData.mb) + " system"; color: tile.on ? Theme.onAccent : Theme.fgDim; font.pixelSize: Theme.smallPx }
                        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: page.want = tile.now ? -2 : tile.modelData.id }
                    }
                }
            },
            Item {
                width: parent.width; height: 34; visible: page.want >= 0
                Label { height: parent.height; color: Theme.fgDim; text: "" }
                Button { anchors.right: parent.right; filled: true; text: "Change to " + page.gb(page.picked?.mb ?? 0)
                         onClicked: { const id = page.want; page.want = -2; Laptop.run("uma", ["laptop", "graphics-memory", id]) } }
            },
            Label {
                width: parent.width; visible: page.want === -1; wrapMode: Text.Wrap; color: Theme.fgDim
                text: "This size is not in the list your firmware gives to Linux, so it can only be set in Windows: AMD Adrenalin, Performance, Tuning, Variable Graphics Memory, Custom. "
                      + "It then counts here as well, until you choose another size."
            }
        ]
    }
}
