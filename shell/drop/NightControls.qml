import QtQuick
import qs.common

// night light: switch (or off, fixed and auto), and how warm
Column {
    id: root
    property bool compact: false
    readonly property int cool: 6250
    readonly property int warm: 1750
    readonly property string mode: Laptop.s.night ?? "off"
    spacing: 8
    function kelvin(v) { return Math.round((cool - v / 100 * (cool - warm)) / 50) * 50 }

    Item {
        width: parent.width; height: 28
        Label { text: root.compact ? "Night light" : "Warmth"; color: Theme.fgDim; height: parent.height }
        Row {
            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
            spacing: 10
            Label { height: 28; color: Theme.fgDim
                    text: slider.dragging || slider.settling ? root.kelvin(slider.shown) + "K" : root.mode === "off" ? "" : root.mode === "auto" && root.compact ? "auto" : Laptop.s.warmth + "K" }
            Toggle { visible: root.compact; anchors.verticalCenter: parent.verticalCenter; on: root.mode !== "off"
                     onToggled: on => Laptop.run("night", ["night", on ? "on" : "off"]) }
            Choices {
                visible: !root.compact
                options: [{ value: "off", text: "Off" }, { value: "on", text: "On" }, { value: "auto", text: "Auto" }]
                value: root.mode === "off" || root.mode === "auto" ? root.mode : "on"
                onChosen: v => Laptop.run("night", ["night", v === "on" ? String(Laptop.s.warmth) : v], { night: v === "on" ? String(Laptop.s.warmth) : v })
            }
        }
    }
    Slider {
        id: slider
        width: parent.width
        jump: 5
        wheel: root.compact
        dim: root.mode === "off"
        value: (root.cool - (Laptop.s.warmth ?? 3700)) / (root.cool - root.warm) * 100
        onMoved: v => Laptop.dragWarmth(root.kelvin(v))
        onReleased: v => Laptop.keepWarmth(root.kelvin(v))
    }
}
