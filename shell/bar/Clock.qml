import QtQuick
import Quickshell
import qs.common
import qs.drop

Item {
    id: root
    property bool long: false
    readonly property string format: (long ? Theme.t.clock_format_alt : Theme.t.clock_format) ?? "%H:%M"
    implicitWidth: item.implicitWidth
    implicitHeight: item.implicitHeight

    SystemClock {
        id: clock
        // no seconds shown: wake up once a minute only
        precision: /%[STsr]/.test(root.format) ? SystemClock.Seconds : SystemClock.Minutes
    }
    function strftime(format: string, d: date): string {
        const qt = { a: "ddd", A: "dddd", b: "MMM", h: "MMM", B: "MMMM", d: "dd", m: "MM", y: "yy", Y: "yyyy", H: "HH",
                     M: "mm", S: "ss", T: "HH:mm:ss", R: "HH:mm", F: "yyyy-MM-dd", D: "MM/dd/yy", Z: "t" }
        return format.replace(/%([a-zA-Z%])/g, (all, c) => {
            if (c === "%") return "%"
            if (c === "e") return String(d.getDate()).padStart(2, " ")
            if (c === "I") return String((d.getHours() + 11) % 12 + 1).padStart(2, "0")
            if (c === "l") return String((d.getHours() + 11) % 12 + 1)
            if (c === "p") return d.getHours() < 12 ? "AM" : "PM"
            return qt[c] ? Qt.formatDateTime(d, qt[c]) : all
        })
    }
    BarItem {
        id: item
        glyph: Theme.ic.clock ?? ""
        text: root.strftime(root.format, clock.date)
        active: Drops.name === "month"
        onClicked: button => { if (button === Qt.LeftButton) Drops.toggle("month", item, root.QsWindow.window.screen); else root.long = !root.long }
    }
}
