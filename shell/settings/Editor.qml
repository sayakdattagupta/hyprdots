import QtQuick
import qs.common

// everything a power preset of your own sets
Column {
    id: root
    required property var preset
    readonly property var most: Laptop.s.presets?.max ?? []
    readonly property var curves: ({
        "auto": "ASUS default", "50:0 57:8 62:15 68:23 75:28 82:38 90:54 98:80": "Quieter", "45:0 52:10 60:20 67:30 74:42 82:56 90:72 97:90": "Middle",
        "40:10 50:22 60:35 68:50 75:62 82:75 88:88 94:100": "Cooler", "30:100 40:100 50:100 60:100 70:100 80:100 90:100 100:100": "Full speed"
    })
    spacing: 8
    function set(key, value) {
        const list = Laptop.s.presets.list.map(p => p.name === preset.name ? Object.assign({}, p, { [key]: value }) : p)
        Laptop.run("edit", key === "effects" ? ["presets", "effects", preset.name, value] : ["presets", "change", preset.name, key, value], { presets: Object.assign({}, Laptop.s.presets, { list }) })
    }
    component Option: Item {
        id: option
        property string text
        property alias options: choices.options
        property alias value: choices.value
        property string key
        property var convert: v => v
        width: root.width; height: 30
        Label { text: option.text; color: Theme.fgDim; height: parent.height }
        Choices { id: choices; anchors.right: parent.right; onChosen: v => root.set(option.key, option.convert(v)) }
    }
    Option { text: "ASUS mode"; key: "mode"; value: root.preset.mode; options: [{ value: "quiet", text: "Quiet" }, { value: "balanced", text: "Balanced" }, { value: "performance", text: "Performance" }] }
    Option { text: "CPU boost"; key: "boost"; value: root.preset.boost; options: [{ value: "on", text: "On" }, { value: "off", text: "Off" }] }
    Option { text: "CPU style"; key: "epp"; value: root.preset.epp
             options: [{ value: "auto", text: "Auto" }, { value: "performance", text: "Fast" }, { value: "balance_performance", text: "Balanced" }, { value: "balance_power", text: "Efficient" }, { value: "power", text: "Saving" }] }
    Item {
        width: root.width; height: 30
        readonly property bool capped: root.preset.speed !== "auto"
        Label { text: "CPU top speed"; color: Theme.fgDim; height: parent.height }
        Row {
            anchors.right: parent.right; height: parent.height; spacing: 10
            Slider { wheel: false; id: speed; width: 220; anchors.verticalCenter: parent.verticalCenter; from: 1000; to: 5100; step: 100; jump: 100; dim: !parent.parent.capped
                     value: parent.parent.capped ? Number(root.preset.speed) : 5100
                     onReleased: v => root.set("speed", v >= 5100 ? "auto" : String(v)) }
            Label { width: 76; height: parent.height; horizontalAlignment: Text.AlignRight; text: speed.shown >= 5100 ? "No cap" : (speed.shown / 1000).toFixed(1) + " GHz" }
        }
    }
    Option { text: "Power limits"; key: "limits"; value: root.preset.limits === "auto" ? "auto" : "own"
             options: [{ value: "auto", text: "ASUS default" }, { value: "own", text: "My own" }]
             convert: v => v === "own" ? "45 55 70" : v }
    Column {
        width: root.width; visible: root.preset.limits !== "auto"
        Repeater {
            model: [{ i: 0, name: "Sustained" }, { i: 1, name: "Boost, matters most" }, { i: 2, name: "Peak" }]
            Item {
                required property var modelData
                readonly property var all: root.preset.limits.split(" ").map(Number)
                width: root.width; height: 30
                Label { x: 16; text: modelData.name; color: Theme.fgDim; height: parent.height }
                Slider { wheel: false;
                    id: watts
                    anchors { right: number.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
                    width: 260; from: 10; to: root.most[modelData.i] ?? 100; jump: 5; value: parent.all[modelData.i] ?? 45
                    onReleased: v => {   // the three have to go up, so they push each other
                        const n = [...parent.all]; n[modelData.i] = v
                        for (let k = modelData.i + 1; k < 3; k++) n[k] = Math.max(n[k], n[k - 1])
                        for (let k = modelData.i - 1; k >= 0; k--) n[k] = Math.min(n[k], n[k + 1])
                        root.set("limits", n.join(" "))
                    }
                }
                Label { id: number; anchors.right: parent.right; width: 56; height: parent.height; horizontalAlignment: Text.AlignRight; text: Math.round(watts.shown) + " W" }
            }
        }
    }
    Repeater {
        model: [{ key: "fan_cpu", name: "CPU fan" }, { key: "fan_gpu", name: "GPU fan" }]
        Column {
            id: fan
            required property var modelData
            readonly property string curve: root.preset[modelData.key] ?? "auto"
            readonly property bool known: root.curves[curve] !== undefined
            property bool drawn: false
            width: root.width; spacing: 6
            Item {
                width: parent.width; height: 30
                Label { text: fan.modelData.name; color: Theme.fgDim; height: parent.height }
                Choices {
                    anchors.right: parent.right
                    options: Object.entries(root.curves).map(([value, text]) => ({ value, text })).concat(fan.known ? [] : [{ value: fan.curve, text: "Own" }])
                    value: fan.curve
                    onChosen: v => root.set(fan.modelData.key, v)
                }
            }
            FanCurve {
                width: parent.width; visible: fan.curve !== "auto"
                curve: fan.curve === "auto" ? "" : fan.curve
                now: Laptop.r.temp ?? 0
                onChanged: c => root.set(fan.modelData.key, c)
            }
        }
    }
    Option { text: "Screen"; key: "refresh"; value: root.preset.refresh; options: [{ value: "keep", text: "Leave as it is" }, { value: "low", text: "Lowest refresh rate" }] }
    Option { text: "Keyboard light"; key: "keyboard"; value: root.preset.keyboard; options: [{ value: "keep", text: "Leave as it is" }, { value: "off", text: "Off" }] }
    Option { text: "Effects"; key: "effects"; value: root.preset.effects ?? "on"; options: [{ value: "on", text: "As in Look" }, { value: "off", text: "Off, saves energy" }] }
}
