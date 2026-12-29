import QtQuick
import qs.common

// seven days with their hours
Item {
    id: root
    readonly property string first: Dates.weekOf(Dates.day)[0]
    readonly property var days: Dates.weekOf(first)   // stays the same object within a week
    readonly property real side: 52
    readonly property real cell: (width - side) / 7
    readonly property real hour: 46
    readonly property var bars: Dates.lanes(days, false)
    readonly property int lanes: Math.min(4, bars.reduce((n, b) => Math.max(n, b.lane + 1), 0))
    readonly property real head: 32 + lanes * 21 + (lanes ? 4 : 0)

    // events at the same time share the width: [{ e, a, b, column, columns }], in minutes
    function blocks(day) {
        const list = Dates.of(day).filter(e => !Dates.wide(e)).map(e => {
            const a = e.first === day ? e.from : 0, b = e.last !== day || e.to <= a && e.start !== e.end ? 1440 : e.to
            return { e, a, b: Math.max(b, Math.min(1440, a + 26)) }
        }).sort((x, y) => x.a - y.a || y.b - x.b)
        let group = [], end = 0
        const close = () => { const n = group.reduce((m, o) => Math.max(m, o.column + 1), 0); for (const o of group) o.columns = n; group = [] }
        for (const one of list) {
            if (one.a >= end) close()
            let c = 0
            while (group.some(o => o.column === c && o.b > one.a)) c++
            one.column = c; group.push(one); end = Math.max(end, one.b)
        }
        close()
        return list
    }

    Repeater {
        model: root.days
        Item {
            id: title
            required property string modelData
            required property int index
            x: root.side + index * root.cell; width: root.cell; height: 28
            Rectangle { anchors { fill: parent; margins: 1 } color: title.modelData === Dates.today ? Theme.accent : title.modelData === Dates.day ? Theme.alpha(Theme.overlay, 0.6) : pick.containsMouse ? Theme.hover : "transparent" }
            Label { anchors.centerIn: parent; text: Qt.formatDate(Dates.dated(title.modelData), "ddd d"); color: title.modelData === Dates.today ? Theme.onAccent : Theme.fg }
            MouseArea { id: pick; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { if (Dates.page !== "add") Dates.leave(); Dates.day = title.modelData } }
        }
    }
    Repeater {
        model: root.bars.filter(b => b.lane < 4)
        Rectangle {
            id: bar
            required property var modelData
            readonly property color ink: Dates.colour(modelData.e.cal)
            x: root.side + modelData.from * root.cell + 2; y: 32 + modelData.lane * 21; width: (modelData.to - modelData.from + 1) * root.cell - 4; height: 19
            color: Theme.alpha(ink, over.containsMouse ? 0.5 : 0.32)
            border { width: Dates.chosen(modelData.e) ? 1 : 0; color: Theme.accent }
            Rectangle { width: 3; height: parent.height; color: bar.ink }
            Label { x: 8; width: parent.width - 10; height: parent.height; elide: Text.ElideRight; font.pixelSize: Theme.smallPx; text: bar.modelData.e.title }
            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Dates.edit(bar.modelData.e, "") }
        }
    }
    Rectangle { y: root.head; width: parent.width; height: 1; color: Theme.alpha(Theme.overlay, 0.7) }
    Flickable {
        id: hours
        y: root.head + 1; width: parent.width; height: parent.height - y
        contentHeight: 24 * root.hour + 8; clip: true; boundsBehavior: Flickable.StopAtBounds
        Component.onCompleted: contentY = Math.max(0, Math.min(contentHeight - 400, (root.days.includes(Dates.today) ? Math.min(8, Dates.minute / 60 - 2) : 7) * root.hour - 10))
        Repeater {
            model: 24
            Item {
                required property int index
                y: index * root.hour; width: hours.width; height: root.hour
                Label { visible: parent.index > 0; y: -8; width: root.side - 8; height: 16; horizontalAlignment: Text.AlignRight; text: String(parent.index).padStart(2, "0") + ":00"; color: Theme.muted; font.pixelSize: Theme.smallPx }
                Rectangle { visible: parent.index > 0; x: root.side; width: parent.width - x; height: 1; color: Theme.alpha(Theme.overlay, 0.4) }
            }
        }
        Repeater {
            model: root.days
            Item {
                id: day
                required property string modelData
                required property int index
                x: root.side + index * root.cell; width: root.cell; height: 24 * root.hour
                Rectangle { width: 1; height: parent.height; color: Theme.alpha(Theme.overlay, 0.35) }
                Rectangle {   // the half hour under the pointer
                    visible: free.containsMouse
                    x: 1; y: Math.floor(free.mouseY / root.hour * 2) / 2 * root.hour; width: parent.width - 1; height: root.hour / 2; color: Theme.alpha(Theme.overlay, 0.35)
                }
                MouseArea { id: free; anchors.fill: parent; hoverEnabled: true; onClicked: mouse => { Dates.fresh(day.modelData, Math.floor(mouse.y / root.hour * 2) * 30); Dates.day = day.modelData } }
                Repeater {
                    model: root.blocks(day.modelData)
                    Rectangle {
                        id: block
                        required property var modelData
                        readonly property color ink: Dates.colour(modelData.e.cal)
                        x: 2 + modelData.column * (day.width - 4) / modelData.columns; y: modelData.a / 60 * root.hour + 1
                        width: (day.width - 4) / modelData.columns - 1; height: (modelData.b - modelData.a) / 60 * root.hour - 2
                        color: Theme.bg; clip: true   // nothing shines through
                        Rectangle { anchors.fill: parent; color: Theme.alpha(block.ink, hit.containsMouse ? 0.5 : 0.32); border { width: Dates.chosen(block.modelData.e) ? 1 : 0; color: Theme.accent } }
                        Rectangle { width: 3; height: parent.height; color: block.ink }
                        Label { x: 8; y: 1; width: parent.width - 10; height: Math.min(18, parent.height); elide: Text.ElideRight; font.pixelSize: Theme.smallPx; text: block.modelData.e.title }
                        Label { visible: block.height > 36; x: 8; y: 18; width: parent.width - 10; height: 16; elide: Text.ElideRight; font.pixelSize: Theme.smallPx - 1; color: Theme.fgDim; text: Dates.when(block.modelData.e, day.modelData) }
                        MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Dates.edit(block.modelData.e, "") }
                    }
                }
                Rectangle { visible: day.modelData === Dates.today; y: Dates.minute / 60 * root.hour; width: parent.width; height: 2; color: Theme.urgent }
            }
        }
    }
}
