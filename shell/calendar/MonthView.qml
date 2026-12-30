import QtQuick
import qs.common

// a month in the window. Events that last longer are bars across the days
Item {
    id: root
    readonly property var weeks: Dates.weeksOf(Dates.month + "-01", 0)
    readonly property real cell: width / 7
    readonly property real row: (height - 26) / weeks.length
    readonly property int fits: Math.max(1, Math.floor((row - 30) / 21))   // lines below the number of the day

    Turner { anchors.fill: parent; onSteps: n => Dates.day = Dates.addMonths(Dates.day, -n) }
    Row { Repeater { model: Dates.weekOf(Dates.today); Label { required property string modelData; width: root.cell; height: 26; leftPadding: 8; text: Qt.formatDate(Dates.dated(modelData), "ddd"); color: Theme.muted; font.pixelSize: Theme.smallPx } } }
    Repeater {
        model: root.weeks
        Item {
            id: week
            required property var modelData
            required property int index
            readonly property var bars: Dates.lanes(modelData, true)
            // a day with too many keeps its last line for "3 more"
            readonly property var full: modelData.map((_, i) => bars.some(b => b.lane >= root.fits && b.from <= i && b.to >= i))
            function shown(b) { return b.lane < root.fits - 1 || b.lane === root.fits - 1 && !full.slice(b.from, b.to + 1).some(f => f) }
            y: 26 + index * root.row; width: root.width; height: root.row
            Repeater {
                model: week.modelData
                Rectangle {
                    id: day
                    required property string modelData
                    required property int index
                    readonly property bool chosen: modelData === Dates.day
                    readonly property int more: week.full[index] ? week.bars.filter(b => b.from <= index && b.to >= index && !week.shown(b)).length : 0
                    x: index * root.cell; width: root.cell; height: root.row
                    color: chosen ? Theme.alpha(Theme.overlay, 0.45) : area.containsMouse ? Theme.alpha(Theme.overlay, 0.25) : "transparent"
                    Rectangle { width: parent.width; height: 1; color: Theme.alpha(Theme.overlay, 0.7) }
                    Rectangle { visible: day.index > 0; width: 1; height: parent.height; color: Theme.alpha(Theme.overlay, 0.35) }
                    Rectangle { visible: day.modelData === Dates.today; x: 4; y: 4; width: number.implicitWidth + 10; height: 22; color: Theme.accent }
                    Label {
                        id: number
                        x: 9; y: 4; height: 22
                        text: day.modelData.slice(8) === "01" ? Qt.formatDate(Dates.dated(day.modelData), "d MMM") : String(Number(day.modelData.slice(8)))
                        color: day.modelData === Dates.today ? Theme.onAccent : day.modelData.slice(0, 7) === Dates.month ? Theme.fg : Theme.muted
                    }
                    Label { visible: day.more > 0; x: 9; y: 29 + (root.fits - 1) * 21; height: 20; text: day.more + " more"; color: Theme.fgDim; font.pixelSize: Theme.smallPx }
                    MouseArea {
                        id: area
                        anchors.fill: parent; hoverEnabled: true
                        onClicked: { if (Dates.page !== "add") Dates.leave(); Dates.day = day.modelData }
                        onDoubleClicked: Dates.fresh(day.modelData, -1)
                    }
                }
            }
            Repeater {
                model: week.bars.filter(week.shown)
                Rectangle {
                    id: bar
                    required property var modelData
                    readonly property var event: modelData.e
                    readonly property bool dim: event.last < Dates.today
                    readonly property color ink: Dates.colour(event.cal)
                    x: modelData.from * root.cell + 4; y: 29 + modelData.lane * 21
                    width: (modelData.to - modelData.from + 1) * root.cell - 7; height: 19
                    opacity: dim ? 0.55 : 1
                    color: modelData.big ? Theme.alpha(ink, over.containsMouse ? 0.5 : 0.32) : over.containsMouse ? Theme.hover : "transparent"
                    border { width: Dates.chosen(event) ? 1 : 0; color: Theme.accent }
                    Rectangle { width: 3; height: parent.height; color: bar.ink }
                    // short, so more of the title fits: 9:30, or 15 for a full hour
                    Label { id: time; x: 8; height: parent.height; font.pixelSize: Theme.smallPx - 1; color: Theme.fgDim; text: bar.modelData.big ? "" : Theme.time(bar.event.start).replace(/^0/, "").replace(":00", "").replace(" AM", "a").replace(" PM", "p") }
                    Label { x: 8 + (time.text ? time.implicitWidth + 6 : 0); width: parent.width - x - 2; height: parent.height; elide: Text.ElideRight; font.pixelSize: Theme.smallPx; text: bar.event.title }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Dates.edit(bar.event, "") }
                }
            }
        }
    }
}
