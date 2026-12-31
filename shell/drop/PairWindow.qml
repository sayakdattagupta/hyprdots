import QtQuick
import Quickshell.Wayland
import qs.common

// the code while a Bluetooth device is being paired. When the other device began, the keyboard is left alone: nobody should say yes by typing
Overlay {
    id: root
    readonly property var q: Pairing.question
    property var last: ({})        // stays while it fades out
    readonly property bool typing: last.ask === "pin" || last.ask === "number"
    WlrLayershell.namespace: "hyprdots-pair"
    WlrLayershell.keyboardFocus: open && !(last.incoming ?? false) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    boxWidth: 460
    closeOutside: false
    onQChanged: {
        if (!q) { hide(); return }
        const again = open
        last = Object.assign({ incoming: Pairing.incoming }, q)
        if (again) return          // only another digit was typed
        Drops.close(); code.text = ""
        show()
        keys.on = false; keys.at = null; keys.forceActiveFocus()
        if (typing) code.grab()
    }
    onDismissed: if (Pairing.question) Pairing.answer("no")

    Steer {
        id: keys
        width: parent.width; height: all.height
        onBefore: event => { if (event.key === Qt.Key_Escape) { event.accepted = true; Pairing.answer("no") } }     // also while typing
        onClosed: Pairing.answer("no")
        Column {
            id: all
            width: parent.width; spacing: 16
            Label {
                width: parent.width; wrapMode: Text.Wrap; textFormat: Text.PlainText
                text: ({ confirm: "Does " + root.last.name + " show the same code?", accept: root.last.name + " wants to pair", type: "Type this on " + root.last.name + ", then Enter" })[root.last.ask]
                      ?? "Code of " + root.last.name
            }
            Row {
                visible: !!root.last.code; spacing: 12; anchors.horizontalCenter: parent.horizontalCenter
                Repeater {
                    model: (root.last.code ?? "").split("")
                    Label { required property string modelData; required property int index; text: modelData; color: root.last.ask === "type" && index < root.last.typed ? Theme.muted : Theme.accent; font { pixelSize: Theme.fontPx * 2.4; bold: true } }
                }
            }
            Field { id: code; visible: root.typing; width: parent.width; hint: "Often 0000 or 1234"; onAccepted: ok.clicked() }
            Row {
                spacing: 8; anchors.right: parent.right
                Button { filled: true; text: "Cancel"; onClicked: Pairing.answer("no") }
                Button { id: ok; visible: root.last.ask !== "type"; filled: true; color: Theme.accent; ink: Theme.onAccent; text: "Pair"
                         onClicked: if (!root.typing) Pairing.answer("yes"); else if (code.text.trim()) Pairing.answer(code.text.trim()) }
            }
        }
    }
}
