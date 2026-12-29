import QtQuick
import Quickshell.Wayland
import qs.common

// after a risky screen change. bin/screen-try does the counting, this only asks
Overlay {
    id: root
    property string question
    property int left: 15
    WlrLayershell.namespace: "hyprdots-keep"
    boxWidth: 380
    closeOutside: false
    function answer(keep) { Run.job(["screen-try", keep ? "keep" : "undo"], "", null); hideNow() }
    Connections {
        target: Laptop
        function onAsk(what) {
            if (!what) return root.hide()
            root.question = what; root.left = 14; root.show(); keys.forceActiveFocus()
        }
    }
    Timer { interval: 1000; repeat: true; running: root.open; onTriggered: root.left = Math.max(0, root.left - 1) }
    Column {
        id: keys
        width: parent.width; spacing: 14
        Keys.onEscapePressed: root.answer(false)
        Keys.onReturnPressed: root.answer(true)
        Label { width: parent.width; text: root.question; font.bold: true; wrapMode: Text.Wrap }
        Label { width: parent.width; text: "Goes back in " + root.left + " seconds. Enter keeps it, Escape undoes it."; color: Theme.fgDim; wrapMode: Text.Wrap }
        Row { spacing: 8; Button { filled: true; text: "Keep"; onClicked: root.answer(true) } Button { filled: true; text: "Undo"; onClicked: root.answer(false) } }
    }
}
