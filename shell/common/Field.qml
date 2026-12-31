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
    property real want: 200
    readonly property real most: Room.of(root)
    implicitWidth: want < most - 90 ? want : Math.max(80, most - 90); implicitHeight: 30      // there is often a button beside it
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
        // left and right lead out of it at its ends
        Keys.onPressed: event => {
            event.accepted = false
            const by = event.key === Qt.Key_Left && cursorPosition === 0 ? -1 : event.key === Qt.Key_Right && cursorPosition === length ? 1 : 0
            if (!by || event.modifiers !== Qt.NoModifier && event.modifiers !== Qt.KeypadModifier) return
            let p = root.parent
            while (p && p.isSteer === undefined) p = p.parent
            if (p) { p.go(by, 0); event.accepted = true }
        }
        onAccepted: root.accepted(text)
        onTextEdited: root.edited(text)
        Label { visible: input.text === ""; text: root.hint; color: Theme.muted; width: parent.width; elide: Text.ElideRight; height: parent.height }
    }
}
