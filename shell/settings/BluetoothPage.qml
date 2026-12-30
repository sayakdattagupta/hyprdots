import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.common
import qs.drop

// the same list as in the bar. It only looks for new devices when asked, that can disturb the sound of what is connected
Page {
    id: page
    name: "Bluetooth"
    Setting {
        id: bt
        title: "Bluetooth"; words: "headphones earbuds pair device wireless mouse keyboard phone"; available: !!Bluetooth.defaultAdapter
        readonly property bool on: Bluetooth.defaultAdapter?.enabled ?? false
        property bool look: false
        Button { visible: bt.on; filled: true; text: bt.look ? "Stop looking" : "Find new devices"; onClicked: bt.look = !bt.look }
        Toggle { on: bt.on; onToggled: on => buds.item ? buds.item.power(on) : Bluetooth.defaultAdapter.enabled = on }
        below: Loader { id: buds; width: parent.width; active: page.visible; visible: bt.on || Pairing.status !== ""; sourceComponent: Buds { heading: false; look: bt.look; few: 14; width: parent?.width ?? 0 }
                        onActiveChanged: if (!active) bt.look = false }
    }
    Setting {
        title: "Visible to other devices"; words: "pair from phone discoverable find this laptop"; available: bt.available && bt.on
        about: Pairing.visibleNow ? "As " + (Bluetooth.defaultAdapter?.name ?? "") + ", for three minutes" : ""
        tip: "To pair from a phone or another computer. Goes off by itself after three minutes"
        Toggle { on: Pairing.visibleNow; onToggled: on => Pairing.show(on) }
    }
    Setting { title: "No Bluetooth found"; available: !Bluetooth.defaultAdapter }
}
