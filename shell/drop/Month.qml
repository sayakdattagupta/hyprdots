import QtQuick
import qs.calendar
import qs.common

// the calendar below the clock: a month, the chosen day and a line to add something
Column {
    id: root
    width: 378
    spacing: 8
    readonly property var list: Dates.of(Dates.day)
    Component.onCompleted: { Dates.error = ""; if (!Dates.open) Dates.day = Dates.today; Dates.load() }
    property bool picking: false       // a month instead of a day
    function pick(on: bool): void { picking = on; if (on) months.start(); else keys?.pick(days, true) }
    function window(): void { Drops.close(); Dates.leave(); Dates.show() }

    readonly property Item start: days
    readonly property var keys: { let p = parent; while (p && p.isSteer === undefined) p = p.parent; return p }
    function typed(event: var, at: var): bool { if (event.key !== Qt.Key_N || picking) return false; line.grab(); return true }

    Item {
        width: parent.width; height: 30
        MonthTitle { x: -8; text: Qt.formatDate(Dates.dated(Dates.month + "-01"), "MMMM yyyy"); open: root.picking; onClicked: root.pick(!root.picking) }
        Row {
            visible: !root.picking
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            Button { visible: Dates.day !== Dates.today; text: "Today"; ink: Theme.fgDim; onClicked: Dates.day = Dates.today }
            Button { width: 32; text: "‹"; onClicked: Dates.day = Dates.addMonths(Dates.day, -1) }
            Button { width: 32; text: "›"; onClicked: Dates.day = Dates.addMonths(Dates.day, 1) }
        }
    }
    Item {   // as high as the days, so nothing jumps
        visible: root.picking; width: parent.width; height: 238
        Turner { anchors.fill: parent; onSteps: n => months.turn(-n) }
        MonthPick { id: months; y: 4; width: parent.width; onDone: root.pick(false) }
    }
    Item {
        id: days
        visible: !root.picking; width: parent.width; height: 238
        property bool bare: true       // the chosen day has a frame
        function steer(event: var): bool {
            const by = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -7, [Qt.Key_Down]: 7 }[event.key]
            if (event.modifiers & Qt.ControlModifier) return false
            if (by) Dates.day = Dates.add(Dates.day, by)
            else if (event.key === Qt.Key_PageUp || event.key === Qt.Key_PageDown) Dates.day = Dates.addMonths(Dates.day, event.key === Qt.Key_PageUp ? -1 : 1)
            else if (event.key === Qt.Key_T || event.key === Qt.Key_Home) Dates.day = Dates.today
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) root.window()
            else return false
            return true
        }
        Turner { anchors.fill: parent; onSteps: n => Dates.day = Dates.addMonths(Dates.day, -n) }
        Column {
            Row { Repeater { model: Dates.weekOf(Dates.today); Label { required property string modelData; width: 54; height: 22; horizontalAlignment: Text.AlignHCenter; text: Qt.formatDate(Dates.dated(modelData), "ddd"); color: Theme.muted; font.pixelSize: Theme.smallPx } } }
            Repeater {
                model: Dates.weeksOf(Dates.month + "-01", 6)   // always six rows, so nothing jumps
                Row {
                    required property var modelData
                    Repeater {
                        model: parent.modelData
                        Rectangle {
                            id: cell
                            required property string modelData
                            readonly property bool now: modelData === Dates.today
                            readonly property bool chosen: modelData === Dates.day
                            readonly property var marks: Dates.of(modelData).map(e => e.cal).filter((c, i, all) => all.indexOf(c) === i).slice(0, 4)
                            width: 54; height: 36
                            color: now ? Theme.accent : over.containsMouse ? Theme.hover : "transparent"
                            border { width: chosen ? 1 : 0; color: Theme.accent }
                            Rectangle { visible: cell.now && cell.chosen; anchors { fill: parent; margins: 2 } color: "transparent"; border { width: 1; color: Theme.onAccent } }
                            Label { anchors.horizontalCenter: parent.horizontalCenter; height: 28; text: String(Number(cell.modelData.slice(8))); color: cell.now ? Theme.onAccent : cell.modelData.slice(0, 7) === Dates.month ? Theme.fg : Theme.muted }
                            Row {
                                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 6 }
                                spacing: 3
                                Repeater { model: cell.marks; Rectangle { required property string modelData; width: 6; height: 3; color: cell.now ? Theme.onAccent : Dates.colour(modelData) } }
                            }
                            MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { Dates.day = cell.modelData; root.keys?.forceActiveFocus() } onDoubleClicked: root.window() }
                        }
                    }
                }
            }
        }
    }
    Label { height: 26; text: Dates.nice(Dates.day); color: Theme.fgDim }
    Column {
        width: parent.width; spacing: 4
        Repeater { model: root.list.slice(0, 5); EventLine { required property var modelData; event: modelData; day: Dates.day; onClicked: { Drops.close(); Dates.edit(modelData, Dates.day) } } }
        Button { visible: root.list.length > 5; width: parent.width; stretch: true; ink: Theme.fgDim; text: "and " + (root.list.length - 5) + " more"; onClicked: root.window() }
        Label { visible: root.list.length === 0; height: 28; text: "No events"; color: Theme.muted }
    }
    property string said: ""       // how the line was understood
    Connections { target: Dates; function onDayChanged() { root.said = "" } }
    Field {
        id: line
        width: parent.width; hint: "Add event"; onEdited: { root.said = ""; Dates.error = "" }
        onAccepted: text => { if (text.trim() && !Dates.busy) Dates.act(["quick", Dates.day], text, (ok, answer) => { if (ok) { line.text = ""; root.said = answer.trim().replace(/\d\d:\d\d/g, t => Theme.time(t)); root.keys?.pick(days, true) } }) }
    }
    Label { visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; text: Dates.error || root.said; color: Dates.error ? Theme.urgent : Theme.fgDim; font.pixelSize: Theme.smallPx }
    Button { width: parent.width; stretch: true; ink: Theme.fgDim; text: "Open calendar"; onClicked: root.window() }
}
