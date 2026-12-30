import QtQuick

// white with a margin, phones need that. rows: text of 0 and 1
Rectangle {
    id: root
    property var rows: []
    readonly property int unit: 6
    visible: rows.length > 0
    onVisibleChanged: if (visible) Settings.unfolded(root)
    width: (rows.length + 8) * unit; height: width; color: "#ffffff"
    Canvas {
        anchors { fill: parent; margins: 4 * root.unit }
        readonly property var rows: root.rows
        onRowsChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"); c.reset(); c.fillStyle = "#000000"
            rows.forEach((row, y) => { for (let x = 0; x < row.length; x++) if (row[x] === "1") c.fillRect(x * root.unit, y * root.unit, root.unit, root.unit) })
        }
    }
}
