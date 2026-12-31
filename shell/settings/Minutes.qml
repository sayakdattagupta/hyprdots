import QtQuick
import qs.common

// minutes to pick from, or a number of your own. 0 is never
Row {
    id: root
    readonly property bool isRow: true
    property int value: 0
    property var options: [0, 5, 10, 15, 30]
    signal chosen(int minutes)
    spacing: 8
    function label(m) { return m === 0 ? "Never" : m % 60 === 0 ? m / 60 + " h" : m + " min" }
    Choices {
        options: [...new Set([...root.options.filter(o => o), root.value])].filter(o => o).sort((a, b) => a - b).concat(0).map(m => ({ value: m, text: root.label(m) }))
        value: root.value
        onChosen: v => root.chosen(v)
    }
    Field {
        width: 62; want: 62; implicitHeight: 28; hint: "min"
        validator: IntValidator { bottom: 0; top: 600 }
        onAccepted: t => { if (t !== "") root.chosen(parseInt(t)); text = "" }
    }
}
