import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Hyprland
import qs.common
import qs.drop

// everything that is plugged in or connected. Drives and phones are the same list as in the bar
Page {
    id: page
    name: "Connected"
    property var usb: []
    onVisibleChanged: if (visible) load()
    Component.onCompleted: if (visible) load()
    function load(): void { Run.job(["devices"], "", (ok, text) => { if (ok) try { usb = JSON.parse(text) } catch (e) {} }) }
    Connections { target: External; function onListed() { if (page.visible) page.load() } }
    // drives and phones have a list of their own
    readonly property var others: usb.filter(d => !d.fixed && !External.list.some(e => e.usb && (e.usb === d.id || e.usb === d.at)))
    readonly property var bluetooth: Bluetooth.devices.values.filter(d => d.connected)
    readonly property var screens: Hyprland.monitors.values.filter(m => !/^(eDP|LVDS)/.test(m.name))
    readonly property var kinds: ({ storage: ["Storage", "usb"], camera: ["Camera", "camera"], printer: ["Printer", "set_devices"], phone: ["Phone", "phone"], sound: ["Sound", "vol"], wireless: ["Wireless", "bt"], network: ["Network", "eth"], card: ["Card reader", "usb"],
                                      keyboard: ["Keyboard", "set_keys"], mouse: ["Mouse", "set_pointer"], input: ["Input", "set_keys"], hub: ["USB hub", "usb"], other: ["", "usb"] })
    component Part: Item {
        id: row
        property string glyph
        property string text
        property string note
        default property alias side: side.data
        width: parent?.width ?? 0; height: 34
        Label { id: symbol; x: 4; width: 28; height: parent.height; text: row.glyph; color: Theme.accent }
        Label { anchors { left: symbol.right; right: side.left; rightMargin: 10 } height: parent.height; elide: Text.ElideRight; text: row.text; textFormat: Text.PlainText }
        Row { id: side; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 8; Label { visible: row.note !== ""; height: 28; text: row.note; color: Theme.fgDim } }
    }
    component Usb: Column {
        id: list
        property var devices: []
        width: parent?.width ?? 0
        Repeater { model: list.devices; Part { required property var modelData; glyph: Theme.ic[page.kinds[modelData.kind][1]] ?? ""; text: modelData.name; note: page.kinds[modelData.kind][0] } }
    }

    Setting {
        title: "Drives and phones"; words: "usb stick drive pendrive external storage eject unmount remove safely open files phone mtp card"
        below: Loader { width: parent.width; active: page.visible; visible: active; sourceComponent: PluggedList { width: parent?.width ?? 0 } }
    }
    Setting { title: "USB devices"; words: "keyboard mouse receiver headset dongle plugged in"; available: page.others.length > 0; below: Usb { devices: page.others } }
    Setting {
        title: "Bluetooth devices"; words: "headphones earbuds disconnect battery"; available: page.bluetooth.length > 0
        Button { filled: true; text: "All"; onClicked: Settings.show("Bluetooth") }
        below: Column {
            width: parent.width
            Repeater {
                model: ScriptModel { values: page.bluetooth }
                Part {
                    required property var modelData
                    glyph: Theme.ic.bt_connected ?? ""; text: modelData.name || modelData.address; note: modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%" : ""
                    Button { filled: true; enabled: Pairing.busy === ""; text: Pairing.busy === modelData.address ? "…" : "Disconnect"; onClicked: Pairing.pick(modelData) }
                }
            }
        }
    }
    Setting {
        title: "External screens"; words: "monitor display tv projector hdmi"; available: page.screens.length > 0
        Button { filled: true; text: "Arrange"; onClicked: Settings.show("Screen") }
        below: Column { width: parent.width; Repeater { model: page.screens; Part { required property var modelData; glyph: Theme.ic.set_screen ?? ""; text: modelData.description || modelData.name; note: modelData.width + " × " + modelData.height } } }
    }
    Setting { title: "Built in"; words: "webcam internal laptop"; available: page.usb.some(d => d.fixed); below: Usb { devices: page.usb.filter(d => d.fixed) } }
}
