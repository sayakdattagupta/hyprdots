import QtQuick
import qs.common

Rectangle {
    id: root
    property alias text: input.text
    property string hint
    property bool hidden: false
    property alias validator: input.validator
    property alias input: input
    signal accepted(string text)
    signal edited(string text)
    function grab() { input.forceActiveFocus() }
    implicitWidth: 200; implicitHeight: 32
    color: Theme.alpha(Theme.overlay, 0.45); radius: Theme.radiusSmall
    border { width: input.activeFocus ? 1 : 0; color: Theme.accent }
    MouseArea { anchors.fill: parent; cursorShape: Qt.IBeamCursor; onPressed: mouse => { root.grab(); mouse.accepted = false } }
    TextInput {
        id: input
        anchors { fill: parent; leftMargin: 8; rightMargin: 8 }
        verticalAlignment: TextInput.AlignVCenter
        color: Theme.fg; selectionColor: Theme.accent; selectedTextColor: Theme.onAccent
        font.family: Theme.font; font.pixelSize: Theme.fontPx
        echoMode: root.hidden ? TextInput.Password : TextInput.Normal; passwordCharacter: "•"
        selectByMouse: true; clip: true
        onAccepted: root.accepted(text)
        onTextEdited: root.edited(text)
        Label { visible: input.text === ""; text: root.hint; color: Theme.muted; height: parent.height }
    }
}
