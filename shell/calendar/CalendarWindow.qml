import QtQuick
import Quickshell
import qs.common

FloatingWindow {
    id: root
    title: Windows.title("calendar")
    visible: true
    onVisibleChanged: if (!visible) Dates.open = false
    Component.onDestruction: Dates.leave()
    implicitWidth: 1100; implicitHeight: 760
    minimumSize: Qt.size(700, 520)
    color: Theme.popup
    readonly property bool week: Dates.view === "week"
    readonly property bool narrow: width < 980   // beside another window
    property bool picking: false
    function pick(on: bool): void { picking = on; if (on) months.start(); else keys.pick(view, true) }
    function step(n: int): void { Dates.day = week ? Dates.add(Dates.day, 7 * n) : Dates.addMonths(Dates.day, n) }

    Steer {
        id: keys
        anchors.fill: parent
        focus: true
        aside: side; main: root.picking ? chooser : view
        at: view; out: 0
        Connections { target: Dates; function onPageChanged() { if (Dates.page === "day") keys.pick(view, true); else keys.enter(side, true) } }
        onBefore: event => {
            if (root.picking) { if (event.key === Qt.Key_Escape) { root.pick(false); event.accepted = true } }
            else if (event.key === Qt.Key_PageUp || event.key === Qt.Key_PageDown) { root.step(event.key === Qt.Key_PageUp ? -1 : 1); event.accepted = true }
        }
        onClosed: { if (Dates.page !== "day") Dates.leave(); else Dates.open = false }
        onAfter: event => {      // letters belong to a text field while one is in use
            if (writing || event.modifiers & Qt.ControlModifier) return
            if (event.key === Qt.Key_T || event.key === Qt.Key_Home) Dates.day = Dates.today
            else if (event.key === Qt.Key_N) Dates.fresh(Dates.day, -1)
            else if (event.key === Qt.Key_M) Dates.view = "month"
            else if (event.key === Qt.Key_W) Dates.view = "week"
            else return
            event.accepted = true
        }

        // --- left: the chosen day, an event, or adding calendars
        Flickable {
            id: side
            property bool nokeys: root.picking
            x: 16; y: 16; width: root.narrow && Dates.page === "day" ? 226 : 336; height: parent.height - 32
            contentHeight: stack.height; clip: true; boundsBehavior: Flickable.StopAtBounds
            Column {
                id: stack
                width: parent.width
                Column {
                    visible: Dates.page === "day"; width: parent.width; spacing: 6
                    Label { width: parent.width; height: 30; text: Dates.day ? Dates.nice(Dates.day) : ""; elide: Text.ElideRight; color: Theme.accent; font.bold: true }
                    Repeater { model: Dates.of(Dates.day); EventLine { required property var modelData; event: modelData; day: Dates.day; onClicked: Dates.edit(modelData, "") } }
                    Label { visible: Dates.of(Dates.day).length === 0; height: 30; text: "No events"; color: Theme.muted }
                    Button { width: parent.width; filled: true; text: "New event"; onClicked: Dates.fresh(Dates.day, -1) }
                    Item { width: 1; height: 10 }
                    CalendarList { width: parent.width }
                    Button { width: parent.width; filled: true; text: "Add calendar"; onClicked: { Dates.error = ""; Dates.page = "add" } }
                    Label { visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; text: Dates.error; color: Theme.urgent; font.pixelSize: Theme.smallPx }
                }
                Loader { active: Dates.page === "event"; visible: active; width: parent.width; sourceComponent: EventForm { width: stack.width } }
                Loader { active: Dates.page === "add"; visible: active; width: parent.width; sourceComponent: AddPanel { width: stack.width } }
            }
        }

        // --- right: the month or week
        Item {
            id: head
            property bool nokeys: root.picking
            x: side.x + side.width + 20; y: 16; width: parent.width - x - 16; height: 30
            Row {
                height: parent.height
                Button { width: 32; anchors.verticalCenter: parent.verticalCenter; text: "‹"; onClicked: root.step(-1) }
                Button { width: 32; anchors.verticalCenter: parent.verticalCenter; text: "›"; onClicked: root.step(1) }
                MonthTitle { id: name; size: Theme.fontPx + 4; open: root.picking; onClicked: root.pick(!root.picking)
                             text: Dates.day ? Qt.formatDate(Dates.dated(Dates.day), root.narrow ? "MMM yyyy" : "MMMM yyyy") + (root.week && !root.narrow ? "   week " + Dates.weekNumber(Dates.day) : "") : "" }
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 12
                Button { visible: Dates.day !== Dates.today && !(root.narrow && Dates.page !== "day"); text: "Today"; ink: Theme.fgDim; onClicked: Dates.day = Dates.today }
                Choices { options: [{ value: "month", text: "Month" }, { value: "week", text: "Week" }]; value: Dates.view; onChosen: v => Dates.view = v }
                WindowButtons { name: "calendar"; fullWidth: 1100; fullHeight: 760; onClosed: Dates.open = false }
            }
        }
        Loader {
            id: view
            property bool bare: true       // the chosen day has a background
            property bool nokeys: root.picking
            function steer(event: var): bool {
                const by = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -7, [Qt.Key_Down]: 7 }[event.key]
                if (event.modifiers & Qt.ControlModifier) return false
                if (by) Dates.day = Dates.add(Dates.day, by)
                else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) keys.enter(side, false)     // to the events of that day
                else return false
                return true
            }
            x: head.x; y: 58; width: head.width; height: parent.height - y - 12
            active: Dates.day !== ""
            sourceComponent: root.week ? weekView : monthView
        }
        Component { id: monthView; MonthView {} }
        Component { id: weekView; WeekView {} }

        // choosing a month, a click beside it closes it
        MouseArea { property bool nokeys: true; anchors.fill: parent; visible: root.picking; acceptedButtons: Qt.AllButtons; onPressed: root.pick(false); onWheel: wheel => wheel.accepted = true }
        Rectangle {
            id: chooser
            visible: root.picking
            x: head.x + 64; y: head.y + head.height + 4; width: 290; height: months.height + 24
            color: Theme.bg; border { width: 1; color: Theme.overlay }
            MouseArea { property bool nokeys: true; anchors.fill: parent }
            Turner { anchors.fill: parent; onSteps: n => months.turn(-n) }
            MonthPick { id: months; x: 12; y: 12; width: parent.width - 24; onDone: root.pick(false) }
        }

        KeyHelp {
            x: 16; y: parent.height - height - 16
            boxed: parent.height - tall - 28 < side.y + side.contentHeight
            open: Dates.page === "day" && !root.picking
            keys: [[["N"], "New event"], [["Enter"], "Events of the day"], [["PgDn"], root.week ? "Next week" : "Next month"], [["T"], "Today"], root.week ? [["M"], "Month"] : [["W"], "Week"]]
        }
        DropArea {
            id: area
            anchors.fill: parent
            onDropped: drop => { if (drop.hasUrls) { Dates.leave(); Dates.page = "add"; Dates.incoming = String(drop.urls[0]) } }
        }
        Rectangle { anchors.fill: parent; visible: area.containsDrag; color: Theme.alpha(Theme.bg, 0.85); border { width: 2; color: Theme.accent }
                    Label { anchors.centerIn: parent; text: "Drop to import"; font.pixelSize: Theme.fontPx + 4 } }
    }
}
