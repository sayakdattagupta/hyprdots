import QtQuick
import qs.common
import qs.settings

// what is plugged in: a click opens its files
Column {
    id: root
    width: 380
    Component.onCompleted: { if (!External.busy) External.status = ""; External.load() }
    Timer { interval: 3000; repeat: true; running: true; onTriggered: if (!External.busy) External.load() }      // the file manager can open and eject things too
    Repeater {
        model: External.list.map(d => d.id)
        Column {
            id: device
            required property string modelData
            readonly property var d: External.list.find(x => x.id === modelData) ?? ({ parts: [] })
            readonly property bool several: d.parts.length > 1
            width: root.width
            Item {
                width: parent.width; height: 34
                Label { id: symbol; x: 4; width: 28; height: parent.height; text: (device.d.kind === "phone" ? Theme.ic.phone : Theme.ic.usb) ?? ""; color: Theme.accent }
                Label { anchors { left: symbol.right; right: side.left; rightMargin: 8 } height: parent.height; elide: Text.ElideRight; text: device.d.name ?? ""; textFormat: Text.PlainText }
                Row {
                    id: side
                    anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 8
                    Button { filled: true; visible: device.d.parts.length === 1; enabled: !External.busy; text: External.busy === "open " + device.d.parts[0]?.id ? "…" : "Open"; onClicked: External.open(device.d.parts[0].id, () => Drops.close()) }
                    Button { filled: true; visible: device.d.eject ?? false; enabled: !External.busy; text: External.busy === "eject " + device.d.id ? "…" : "Eject"; onClicked: External.eject(device.d) }
                }
            }
            Label { visible: text !== ""; x: 32; width: parent.width - 32; height: 24; color: Theme.fgDim; font.pixelSize: Theme.smallPx; elide: Text.ElideRight; text: device.d.needs ? "Needs a package:  sudo pacman -S " + device.d.needs : device.several ? "" : device.space(device.d.parts[0]) }
            function space(p) { return !p?.size ? "" : p.locked ? System.size(p.size) + ", locked" : p.free !== undefined ? System.size(p.free) + " free of " + System.size(p.size) : System.size(p.size) }
            Column {      // more than files, for an Android phone
                visible: device.d.kind === "phone" && Phone.phone !== null
                x: 32; width: parent.width - 32; topPadding: 4; bottomPadding: 8; spacing: 8
                PhoneControls { onPicked: what => { const phone = Phone; if (what !== "photos") Drops.close(); phone.act(what) } }
                Label { visible: Phone.busy === "" && (Phone.error || Phone.status) !== ""; width: parent.width; wrapMode: Text.Wrap; text: Phone.error || Phone.status; color: Phone.error ? Theme.urgent : Theme.fgDim; font.pixelSize: Theme.smallPx }
                Button { filled: true; text: Phone.debug ? "Phone settings" : "Screen, camera and more"; onClicked: { Drops.close(); Settings.show("Phone") } }
            }
            Repeater {
                model: device.several ? device.d.parts.map(p => p.id) : []
                Item {
                    id: part
                    required property string modelData
                    readonly property var p: device.d.parts.find(x => x.id === modelData) ?? ({})
                    x: 32; width: device.width - 32; height: 34
                    Label { anchors { left: parent.left; right: room.left; rightMargin: 8 } height: parent.height; elide: Text.ElideRight; text: part.p.name ?? ""; textFormat: Text.PlainText }
                    Label { id: room; anchors { right: go.left; rightMargin: 10 } height: parent.height; text: device.space(part.p); color: Theme.fgDim; font.pixelSize: Theme.smallPx }
                    Button { id: go; anchors { right: parent.right; verticalCenter: parent.verticalCenter } filled: true; enabled: !External.busy; text: External.busy === "open " + part.modelData ? "…" : "Open"; onClicked: External.open(part.modelData, () => Drops.close()) }
                }
            }
        }
    }
    Status { text: External.status || (External.list.length ? "" : "Nothing plugged in"); bad: External.bad }
}
