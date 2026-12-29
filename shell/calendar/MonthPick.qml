import QtQuick
import qs.common

// jump to any month: the arrows, the wheel or typing change the year, a click chooses the month
Column {
    id: root
    property int year: Number(Dates.month.slice(0, 4))
    signal done()
    spacing: 8
    function start(): void { year = Number(Dates.month.slice(0, 4)); field.text = year; field.grab(); field.input.selectAll() }
    function turn(n: int): void { year = Math.max(1000, Math.min(9998, year + n)); field.text = year }
    function go(month: int): void {   // the same day there, or the last one of a shorter month
        const now = Dates.dated(Dates.day)
        const to = Dates.addMonths(Dates.day, (year - now.getFullYear()) * 12 + month - now.getMonth())
        done()
        Dates.day = to
    }
    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) done()
        else if (event.key === Qt.Key_Up || event.key === Qt.Key_PageUp) turn(-1)
        else if (event.key === Qt.Key_Down || event.key === Qt.Key_PageDown) turn(1)
        else if (event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter) return   // the field had it, nobody else may act on it
        event.accepted = true
    }

    Item {
        width: parent.width; height: 32
        Button { width: 40; anchors.verticalCenter: parent.verticalCenter; text: "‹"; onClicked: root.turn(-1) }
        Field {
            id: field
            anchors.horizontalCenter: parent.horizontalCenter; width: 90; input.horizontalAlignment: TextInput.AlignHCenter
            validator: RegularExpressionValidator { regularExpression: /[0-9]{0,4}/ }
            onEdited: text => { const n = Number(text); if (n >= 1000 && n <= 9998) root.year = n }
            onAccepted: text => { if (Number(text) === root.year) root.go(Dates.dated(Dates.day).getMonth()) }
        }
        Button { width: 40; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: "›"; onClicked: root.turn(1) }
    }
    Grid {
        columns: 3
        Repeater {
            model: 12
            Rectangle {
                id: cell
                required property int index
                readonly property string month: root.year + "-" + String(index + 1).padStart(2, "0")
                readonly property bool now: month === Dates.today.slice(0, 7)
                width: root.width / 3; height: 46
                color: now ? Theme.accent : area.containsMouse ? Theme.hover : "transparent"
                border { width: month === Dates.month ? 1 : 0; color: Theme.accent }
                Label { anchors.centerIn: parent; text: Qt.formatDate(new Date(2000, cell.index, 1), "MMM"); color: cell.now ? Theme.onAccent : Theme.fg }
                MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.go(cell.index) }
            }
        }
    }
}
