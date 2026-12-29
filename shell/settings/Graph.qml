import QtQuick
import QtQuick.Shapes
import qs.common

// the last minute of one or two readings, newest on the right
Rectangle {
    id: root
    property var values: []
    property var second: null          // drawn thinner, for up next to down
    property real ceiling: 100           // 0: as high as the highest value, but at least "least"
    property real least: 1
    property int points: 60
    readonly property real high: ceiling > 0 ? ceiling : Math.max(least, ...values, ...(second ?? [])) * 1.15
    height: 64
    color: Theme.alpha(Theme.overlay, 0.28)
    clip: true
    function line(list) { return list.map((v, i) => Qt.point(width - (list.length - 1 - i) * width / (points - 1), height - 1 - Math.min(1, Math.max(0, v) / high) * (height - 3))) }
    function area(list) { const l = line(list); return l.length ? [Qt.point(l[0].x, height), ...l, Qt.point(width, height)] : [] }
    Repeater { model: 3; Rectangle { required property int index; y: Math.round(root.height * (index + 1) / 4); width: root.width; height: 1; color: Theme.alpha(Theme.overlay, 0.45) } }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: -1; fillColor: Theme.alpha(Theme.accent, 0.13); PathPolyline { path: root.area(root.values) } }
        ShapePath { strokeWidth: 1.6; strokeColor: Theme.accent; fillColor: "transparent"; joinStyle: ShapePath.MiterJoin; PathPolyline { path: root.line(root.values) } }
        ShapePath { strokeWidth: root.second ? 1.2 : -1; strokeColor: Theme.accent2; fillColor: "transparent"; PathPolyline { path: root.second ? root.line(root.second) : [] } }
    }
}
