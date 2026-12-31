import QtQuick
import qs.common

// charge, history and health of the battery
Page {
    id: page
    name: "Battery"
    property var b: null
    property string span: "day"
    readonly property var s: Laptop.s
    onVisibleChanged: if (visible) load()
    Component.onCompleted: if (visible) load()
    onSpanChanged: load()
    function load(): void { Run.job(["battery", span], "", (ok, text) => { if (ok) try { b = JSON.parse(text) } catch (e) {} }) }
    Timer { interval: 20000; repeat: true; running: page.visible; onTriggered: page.load() }
    function hours(h: real): string { const m = Math.round(h * 60); return Math.floor(m / 60) + " h " + String(m % 60).padStart(2, "0") + " min" }

    Setting {
        title: "Battery"; words: "charge percent time left watts power history graph"
        Label { height: 28; text: [Laptop.percent + "%", Laptop.power, Laptop.left].filter(t => t).join("   "); color: Theme.fgDim }
        below: Meter { total: 100; parts: [{ size: Laptop.percent, color: Laptop.percent < 15 ? Theme.urgent : Theme.accent }] }
    }
    Setting {
        title: "History"; words: "charge graph day week discharge"; available: (page.b?.charge ?? []).length > 1
        Choices { options: [{ value: "day", text: "Day" }, { value: "week", text: "Week" }]; value: page.span; onChosen: v => page.span = v }
        below: ChargeGraph { width: parent.width; entries: page.b?.charge ?? []; until: page.b?.until ?? 0; span: page.b?.span ?? 86400 }
    }
    Setting {
        title: "Charge limit"; about: page.s.once ? "Charging to 100% until the next reboot" : ""; tip: "Charging to less than 100% keeps the battery healthy for longer"
        words: "battery 80 100 once"; available: (page.s.limit ?? null) !== null
        Choices {
            options: [60, 70, 80, 90].concat([60, 70, 80, 90, 100].includes(page.s.limit) ? [] : [page.s.limit]).sort().map(v => ({ value: v, text: v + "%" })).concat({ value: 100, text: "Off" })
            value: page.s.once ? -1 : page.s.limit
            onChosen: v => Laptop.run("charge", ["charge", v === 100 ? "off" : v], { limit: v, once: false })
        }
        Field { width: 56; implicitHeight: 28; hint: "%"; validator: IntValidator { bottom: 20; top: 100 } onAccepted: t => { Laptop.run("charge", ["charge", t]); text = "" } }
        Button { filled: true; visible: page.s.limit !== 100; text: "Charge to 100% once"; onClicked: Laptop.run("charge", ["charge", "once"]) }
    }
    Setting {
        title: "Usage"; words: "average consumption watts runtime lasts"; available: !!page.b?.average
        tip: "Measured while running on battery, over the time shown in the history"
        below: Column {
            width: parent.width
            Line { name: "Average use"; value: (page.b?.average ?? 0).toFixed(1) + " W" }
            Line { name: "A full charge lasts"; value: "about " + page.hours(page.b?.lasts ?? 0) }
        }
    }
    component Line: Item {
        property string name
        property string value
        visible: value !== ""; width: parent?.width ?? 0; height: 24
        Label { width: 190; height: parent.height; text: parent.name; color: Theme.fgDim }
        Label { x: 190; width: parent.width - 190; height: parent.height; text: parent.value; elide: Text.ElideRight }
    }
    Setting {
        title: "Health"; words: "capacity wear cycles voltage model worn new"; available: page.b !== null
        tip: "How much the battery still holds, compared with when it was new"
        Label { height: 28; text: page.b?.health ? page.b.health + "%" : ""; color: page.b?.health < 70 ? Theme.urgent : Theme.fgDim }
        below: Column {
            width: parent.width
            Line { name: "Holds"; value: page.b?.full ? page.b.full.toFixed(1) + " Wh" : "" }
            Line { name: "When new"; value: page.b?.new ? page.b.new.toFixed(1) + " Wh" : "" }
            Line { name: "Cycles"; value: page.b?.cycles ? String(page.b.cycles) : "" }
            Line { name: "Voltage"; value: page.b?.voltage ? page.b.voltage.toFixed(1) + " V" : "" }
            Line { name: "Model"; value: [page.b?.maker, page.b?.model].filter(t => t).join(" ") }
        }
    }
}
