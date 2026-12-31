import QtQuick
import qs.common

// what can be done with the phone, for the bar and the settings. What is on is filled, another click ends it
Column {
    id: root
    signal picked(string what)
    width: parent?.width ?? 0
    spacing: 8
    Flow {
        width: parent.width; spacing: 8
        Repeater {
            model: Phone.actions.map(a => a.what)
            Button {
                required property string modelData
                readonly property var a: Phone.all.find(x => x.what === modelData)
                readonly property bool on: Phone.isOn(modelData)
                filled: true; enabled: Phone.busy === "" || Phone.busy === modelData
                text: a.text + (Phone.busy === modelData ? (modelData === "photos" && Phone.count ? "  " + Phone.nth + " of " + Phone.count : " …") : "")
                color: on ? Theme.accent : Theme.alpha(Theme.overlay, 0.45); ink: on ? Theme.onAccent : Theme.fg
                onClicked: root.picked(modelData)
            }
        }
    }
}
