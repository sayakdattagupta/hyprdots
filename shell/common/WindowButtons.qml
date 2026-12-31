import QtQuick
import qs.common

// the corner of our own windows: hide, beside or floating, close
Item {
    id: root
    required property string name      // settings or calendar
    property int fullWidth
    property int fullHeight
    signal closed()
    readonly property bool aside: Windows.beside[name] ?? false
    implicitWidth: buttons.width; implicitHeight: 28
    property bool sideways: true
    component One: Item {
        id: one
        property string sign
        property string word
        readonly property bool over: area.containsMouse
        signal clicked()
        width: Math.max(32, text.implicitWidth + 12); height: 28
        Rectangle { anchors.fill: parent; color: Theme.hover; visible: area.containsMouse }
        Label { id: text; anchors.centerIn: parent; text: one.sign || one.word; color: area.containsMouse ? Theme.fg : Theme.fgDim }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: one.clicked() }
    }
    readonly property string about: hide.over ? hide.word : place.over ? place.word : close.over ? close.word : ""
    Rectangle {
        visible: root.about !== ""; z: 5
        anchors { right: parent.right; top: parent.bottom; topMargin: 4 }
        width: word.implicitWidth + 16; height: 24; color: Theme.bg; border { width: 1; color: Theme.overlay }
        Label { id: word; anchors.centerIn: parent; text: root.about; color: Theme.fgDim; font.pixelSize: Theme.smallPx }
    }
    Row {
        id: buttons
        One { id: hide; sign: Theme.ic.win_hide ?? ""; word: "Hide"; onClicked: Windows.hide(Windows.ours(root.name)) }
        One { id: place; sign: (root.aside ? Theme.ic.win_float : Theme.ic.win_beside) ?? ""; word: root.aside ? "Float" : "Tile"; onClicked: Windows.place(root.name, !root.aside, root.fullWidth, root.fullHeight) }
        One { id: close; sign: Theme.ic.close ?? ""; word: "Close"; onClicked: root.closed() }
    }
}
