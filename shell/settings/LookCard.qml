import QtQuick
import Quickshell
import qs.common

// a look in small: its colours, corners, gaps, border and bar in front of the wallpaper
Rectangle {
    id: root
    required property var look
    readonly property var v: look.values
    readonly property var p: LookState.palettes.find(x => x.id === v.PALETTE) ?? ({ bg: "#111", fg: "#eee", dots: ["#fff", "#aaa", "#f55", "#5f5"] })
    readonly property bool on: LookState.current === look.name
    readonly property color line: v.BORDER_COLOR === "accent2" ? p.dots[1] : /^#/.test(v.BORDER_COLOR) ? v.BORDER_COLOR : v.BORDER_COLOR === "none" ? "transparent" : p.dots[0]
    signal clicked()
    width: 212; height: 128
    radius: Theme.round ? 12 : 0
    color: area.containsMouse ? Theme.hover : "transparent"
    border { width: on ? 2 : 1; color: on ? Theme.accent : Theme.alpha(Theme.overlay, 0.7) }

    Item {
        x: 8; y: 8; width: parent.width - 16; height: 80; clip: true
        Image {
            anchors.fill: parent; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(400, 200)
            source: { const w = Theme.t.wallpaper ?? ""; return w ? "file://" + encodeURI(w[0] === "/" ? w : Run.root + "/" + w) : "" }
        }
        readonly property real k: 0.4
        readonly property real gap: (Number(root.v.GAPS_INNER) + Number(root.v.GAPS_OUTER)) * k
        id: desk
        Repeater {   // bar
            model: root.v.BAR_STYLE === "islands" ? [[0, 0.22], [0.39, 0.22], [0.7, 0.3]] : [[0, 1]]
            Rectangle {
                required property var modelData
                readonly property real side: root.v.BAR_STYLE === "full" ? 0 : desk.gap
                x: side + modelData[0] * (desk.width - 2 * side); width: modelData[1] * (desk.width - 2 * side)
                y: root.v.BAR_STYLE === "full" ? 0 : 3; height: 9
                radius: root.v.BAR_STYLE === "full" ? 0 : Math.min(4.5, Number(root.v.RADIUS) * desk.k)
                color: Qt.rgba(Qt.color(root.p.bg).r, Qt.color(root.p.bg).g, Qt.color(root.p.bg).b, Number(root.v.BAR_OPACITY))
            }
        }
        Repeater {   // two windows
            model: 2
            Rectangle {
                required property int index
                readonly property real wide: (desk.width - desk.gap * 3) / 2
                x: desk.gap + index * (wide + desk.gap); width: wide
                y: (root.v.BAR_STYLE === "full" ? 9 : 12) + desk.gap; height: desk.height - y - desk.gap
                radius: Number(root.v.RADIUS) * desk.k
                color: Qt.rgba(Qt.color(root.p.bg).r, Qt.color(root.p.bg).g, Qt.color(root.p.bg).b, Number(root.v.TERM_OPACITY) * Number(index ? root.v.OPACITY_INACTIVE : root.v.OPACITY_ACTIVE))
                border { width: Math.max(Number(root.v.BORDER) ? 1 : 0, Number(root.v.BORDER) * desk.k); color: index ? Qt.rgba(0.5, 0.5, 0.5, 0.4) : root.line }
                Column { x: 8; y: 9; spacing: 4; Repeater { model: index ? [0.4, 0.6] : [0.5, 0.7, 0.35]; Rectangle { required property var modelData; required property int index; width: wide * modelData; height: 3; color: root.p.dots[index % 4] } } }
            }
        }
    }
    Label { x: 12; anchors.bottom: parent.bottom; anchors.bottomMargin: 8; width: parent.width - 24; height: 24; text: root.look.name; color: root.on ? Theme.accent : Theme.fg; elide: Text.ElideRight }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.clicked() }
}
