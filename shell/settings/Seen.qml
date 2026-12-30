import QtQuick

// tells NetState that a page is being looked at
QtObject {
    property bool on: false
    property bool counted: false
    function sync(want: bool): void { if (want !== counted) { counted = want; NetState.viewers += want ? 1 : -1 } }
    onOnChanged: sync(on)
    Component.onCompleted: sync(on)
    Component.onDestruction: sync(false)
}
