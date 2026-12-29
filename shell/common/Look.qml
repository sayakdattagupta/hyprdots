import QtQuick
import qs.common

// put this into anything that shows Laptop.s, so it is only read while it can be seen
Item {
    property bool active: true
    property bool readings: false
    property bool counted: false
    property bool countedToo: false
    visible: false
    function update() {
        if (active !== counted) { counted = active; Laptop.watchers += active ? 1 : -1 }
        const want = active && readings
        if (want !== countedToo) { countedToo = want; Laptop.readers += want ? 1 : -1 }
    }
    onActiveChanged: update()
    onReadingsChanged: update()
    Component.onCompleted: update()
    Component.onDestruction: { if (counted) Laptop.watchers--; if (countedToo) Laptop.readers-- }
}
