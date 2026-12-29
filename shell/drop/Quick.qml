import QtQuick
import Quickshell.Services.UPower
import qs.common
import qs.settings

Column {
    id: root
    width: 390
    spacing: 8
    Look {}
    readonly property var s: Laptop.s

    component Line: Item {
        id: line
        property string text
        property string note
        default property alias controls: side.data
        width: root.width; height: 28
        Label { text: line.text; color: Theme.fgDim; height: parent.height }
        Row { id: side; anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 10
              Label { visible: text !== ""; text: line.note; color: Theme.fgDim; height: 28 } }
    }

    Item {
        width: parent.width; height: 24
        Label { text: "Battery " + Laptop.percent + "%"; height: parent.height }
        Label { anchors.right: parent.right; text: [Laptop.power, Laptop.left].filter(t => t).join("   "); color: Theme.fgDim; height: parent.height }
    }
    Label { visible: !Laptop.ready; text: "…"; color: Theme.muted }
    Column {
        width: parent.width; spacing: 8; visible: Laptop.ready
        Line { visible: root.s.light !== null; text: "Brightness"; note: Math.round(light.shown) + "%" }
        Slider { id: light; visible: root.s.light !== null; width: parent.width; from: 5; value: root.s.light ?? 5; onMoved: v => Laptop.setLight(v) }
        NightControls { width: parent.width; compact: true }
        Line { visible: !!root.s.presets; text: "Power preset"; note: root.s.presets?.changed ? "changed by Fn key" : "" }
        Column {
            width: parent.width; visible: !!root.s.presets
            Repeater {
                model: root.s.presets?.list ?? []
                Button {
                    required property var modelData
                    readonly property bool on: modelData.name === root.s.presets.now
                    width: root.width; stretch: true
                    text: (on ? "● " : "○ ") + modelData.name + (Laptop.busy === "preset:" + modelData.name ? " …" : "")
                    ink: on ? Theme.accent : Theme.fg
                    onClicked: Laptop.run("preset:" + modelData.name, ["presets", "apply", modelData.name])
                }
            }
        }
        Line { visible: (root.s.rates ?? []).length > 1; text: "Refresh rate"
            Choices { options: (root.s.rates ?? []).map(r => ({ value: r, text: Math.round(r) + " Hz" })); value: root.s.rate; onChosen: v => Laptop.tryScreen("refresh", v) } }
        Line { visible: !!root.s.keyboardMax; text: "Keyboard light"
            Choices {
                options: Array.from({ length: (root.s.keyboardMax ?? 0) + 1 }, (_, i) => ({ value: i, text: root.s.keyboardMax === 3 ? ["Off", "Low", "Mid", "High"][i] : String(i) }))
                value: root.s.keyboard
                onChosen: v => Laptop.run("keyboard", ["laptop", "keyboard", v], { keyboard: v })
            } }
        Line { text: "Keep awake"
            Toggle { anchors.verticalCenter: parent.verticalCenter; on: root.s.awake ?? false; onToggled: on => Laptop.run("awake", ["sleep-set", "awake", on ? "on" : "off"], { awake: on }) } }
    }
    Status { text: Laptop.error; bad: true }
    Button { width: parent.width; stretch: true; ink: Theme.fgDim; text: "All settings"; onClicked: { Drops.close(); Settings.show("Overview") } }
}
