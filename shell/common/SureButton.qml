import QtQuick
import qs.common

// asks once more before it does something. The question goes away by itself
Button {
    id: root
    property string label
    property string question: "Really " + label.toLowerCase() + "?"
    property bool sure: false
    signal confirmed()
    filled: true
    text: sure ? question : label
    ink: sure ? Theme.urgent : Theme.fg
    onClicked: if (sure) { sure = false; confirmed() } else { sure = true; back.restart() }
    onVisibleChanged: sure = false
    Timer { id: back; interval: 4000; onTriggered: root.sure = false }
}
