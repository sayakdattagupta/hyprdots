import QtQuick
import qs.common

// the charge over time. entries: [[time, percent, state]], the oldest first. The pointer shows a moment
Item {
    id: root
    property var entries: []
    property real until: 0
    property real span: 86400
    property real limit: 100
    height: 170
    readonly property real side: 40
    readonly property real foot: 22
    readonly property var valid: entries.filter(e => e[2] > 0)
    function place(t: real): real { return side + (width - side) * (1 - (until - t) / span) }
    readonly property var at: {      // the entry the pointer is at
        if (!area.containsMouse || !valid.length || area.mouseX < side) return null
        const t = until - span * (1 - (area.mouseX - side) / (width - side))
        let best = null
        for (const e of valid) if (e[0] <= t) best = e
        return best ? { x: area.mouseX, t, e: best } : null
    }
    // where the day changes, or every six hours
    readonly property var marks: {
        const out = [], step = span > 2 * 86400 ? 24 : 6, d = new Date((until - span) * 1000)
        d.setMinutes(0, 0, 0); d.setHours(Math.ceil(d.getHours() / step) * step)
        for (let i = 0; i < 40 && d.getTime() / 1000 < until; i++) { if (d.getTime() / 1000 > until - span) out.push(d.getTime() / 1000); d.setHours(d.getHours() + step) }
        return out
    }
    Repeater {
        model: [0, 50, 100]
        Item {
            required property int modelData
            y: (root.height - root.foot) * (1 - modelData / 100); width: root.width
            Rectangle { x: root.side; width: parent.width - x; height: 1; color: Theme.alpha(Theme.overlay, 0.6) }
            Label { y: parent.modelData === 100 ? 0 : parent.modelData === 0 ? -16 : -8; height: 16; text: parent.modelData + "%"; color: Theme.muted; font.pixelSize: Theme.smallPx }
        }
    }
    Repeater {
        model: root.marks
        Item {
            required property real modelData
            x: root.place(modelData); height: root.height
            Rectangle { width: 1; height: root.height - root.foot; color: Theme.alpha(Theme.overlay, 0.35) }
            Label { visible: parent.x < root.width - 44; anchors { bottom: parent.bottom } x: 4; height: 18; color: Theme.muted; font.pixelSize: Theme.smallPx; text: Qt.formatDateTime(new Date(parent.modelData * 1000), root.span > 2 * 86400 ? "ddd" : "HH:mm") }
        }
    }
    Canvas {
        id: paint
        anchors.fill: parent
        readonly property var watch: [root.entries, root.until, Theme.accent, width, height]
        onWatchChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"), low = root.height - root.foot, y = v => low * (1 - v / 100) + 1
            c.reset(); c.lineWidth = 1.8
            // a start of the laptop, and a long time without anything, begin a new line
            let part = []
            const parts = [part]
            for (const e of root.entries) {
                if (e[2] === 0) { if (part.length) parts.push(part = []); continue }
                part.push(e)
            }
            if (part.length) part.push([root.until, part[part.length - 1][1], part[part.length - 1][2]])
            // between two of them nothing was written down, so only a faint line
            for (let i = 1; i < parts.length; i++) {
                const a = parts[i - 1][parts[i - 1].length - 1], b = parts[i][0]
                if (!a || !b) continue
                c.beginPath(); c.moveTo(Math.max(root.side, root.place(a[0])), y(a[1])); c.lineTo(root.place(b[0]), y(b[1])); c.lineWidth = 1; c.strokeStyle = Theme.muted; c.stroke(); c.lineWidth = 1.8
            }
            for (const p of parts) {
                if (!p.length) continue
                const xs = p.map(e => Math.max(root.side, root.place(e[0])))
                c.beginPath(); c.moveTo(xs[0], low)
                p.forEach((e, i) => c.lineTo(xs[i], y(e[1])))
                c.lineTo(xs[xs.length - 1], low); c.closePath(); c.fillStyle = Theme.alpha(Theme.accent, 0.1); c.fill()
                for (let i = 1; i < p.length; i++) {      // brighter while it charges
                    c.beginPath(); c.moveTo(xs[i - 1], y(p[i - 1][1])); c.lineTo(xs[i], y(p[i][1]))
                    c.strokeStyle = p[i][1] > p[i - 1][1] ? Theme.accent : Theme.accent2; c.stroke()
                }
            }
        }
    }
    Rectangle { visible: root.at !== null; x: root.at?.x ?? 0; width: 1; height: root.height - root.foot; color: Theme.fgDim }
    Rectangle {
        visible: root.at !== null
        x: Math.max(root.side, Math.min(root.width - width, (root.at?.x ?? 0) + 8)); y: 6; width: note.implicitWidth + 16; height: 24; color: Theme.bg; border { width: 1; color: Theme.overlay }
        Label { id: note; x: 8; height: parent.height; font.pixelSize: Theme.smallPx; text: root.at ? Qt.formatDateTime(new Date(root.at.t * 1000), root.span > 2 * 86400 ? "ddd HH:mm" : "HH:mm") + "   " + Math.round(root.at.e[1]) + "%" : "" }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
}
