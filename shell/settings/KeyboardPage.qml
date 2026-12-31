import QtQuick
import qs.common

Page {
    id: page
    name: "Keyboard"
    readonly property var c: ControlState.now
    property var all: []           // every language there is
    property bool adding: false
    onVisibleChanged: if (visible) load(); else adding = false
    Component.onCompleted: if (visible) load()
    function load(): void { if (!all.length) Run.job(["controls", "layouts"], "", (ok, text) => { if (ok) try { all = JSON.parse(text) } catch (e) {} }) }
    readonly property var mine: { const v = (c.KB_VARIANT ?? "").split(","); return (c.KB_LAYOUT ?? "us").split(",").map((l, i) => l + ":" + (v[i] ?? "")) }
    function keep(list: var): void { ControlState.set({ KB_LAYOUT: list.map(x => x.split(":")[0]).join(","), KB_VARIANT: list.map(x => x.split(":")[1]).join(",") }) }
    function called(value: string): string { return all.find(a => a.value === value)?.text ?? value.replace(/:$/, "") }

    Label { visible: ControlState.error !== ""; width: parent.width; wrapMode: Text.Wrap; text: ControlState.error; color: Theme.urgent }
    Setting {
        title: "Keyboard light"; words: "backlight"; available: !!Laptop.s.keyboardMax
        Choices { options: Array.from({ length: (Laptop.s.keyboardMax ?? 0) + 1 }, (_, i) => ({ value: i, text: Laptop.s.keyboardMax === 3 ? ["Off", "Low", "Mid", "High"][i] : String(i) }))
                  value: Laptop.s.keyboard; onChosen: v => Laptop.run("keyboard", ["laptop", "keyboard", v], { keyboard: v }) }
    }
    Setting {
        title: "Languages"; tip: "The first one is used for passwords and shortcuts. With more than one, the bar shows which is on"; words: "keyboard layout input hindi german typing qwerty azerty dvorak"
        Button { filled: true; visible: page.mine.length < 4; text: page.adding ? "Close" : "Add"; onClicked: page.adding = !page.adding }
        below: [
            Column {
                width: parent.width
                Repeater {
                    model: page.mine
                    Item {
                        id: line
                        required property string modelData
                        required property int index
                        width: parent.width; height: 34
                        Label { height: parent.height; text: page.called(line.modelData); color: Languages.several && line.index === Languages.at ? Theme.accent : Theme.fg }
                        Row {
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 8
                            Button { filled: true; visible: line.index > 0; text: "Make first"; onClicked: { const v = line.modelData; page.keep([v, ...page.mine.filter(x => x !== v)]) } }
                            Button { filled: true; visible: page.mine.length > 1; text: "Remove"; onClicked: { const i = line.index; page.keep(page.mine.filter((x, k) => k !== i)) } }
                        }
                    }
                }
            },
            Loader { width: parent.width; active: page.adding; visible: active; sourceComponent: FindList { items: page.all.filter(a => !page.mine.includes(a.value)); onChosen: v => { const p = page; p.adding = false; p.keep([...p.mine, v]) } } }
        ]
    }
    Setting { title: "Caps Lock"; words: "key escape control ctrl remap"; Choices { options: [{ value: "normal", text: "Normal" }, { value: "escape", text: "Escape" }, { value: "control", text: "Ctrl" }, { value: "off", text: "Off" }]; value: page.c.KB_CAPS; onChosen: v => ControlState.set({ KB_CAPS: v }) } }
    Setting { title: "Compose key"; tip: "Press the right Alt key, then two others: ' and e make é, ~ and n make ñ"; words: "accents special characters umlaut altgr"; Toggle { on: page.c.KB_COMPOSE ?? false; onToggled: on => ControlState.set({ KB_COMPOSE: on }) } }
    Setting { title: "Num Lock at login"; words: "numbers keypad"; Toggle { on: page.c.KB_NUMLOCK ?? false; onToggled: on => ControlState.set({ KB_NUMLOCK: on }) } }
    Setting {
        title: "Repeat delay"; tip: "How long a key is held before it repeats"; words: "hold keys rate"
        Label { height: 28; text: Math.round(delay.shown) + " ms"; color: Theme.fgDim }
        below: Slider { id: delay; wheel: false; width: parent.width; from: 150; to: 1000; step: 10; jump: 50; value: page.c.KB_DELAY ?? 600; onReleased: v => ControlState.set({ KB_DELAY: Math.round(v) }) }
    }
    Setting {
        title: "Repeat speed"; words: "hold keys rate fast"
        Label { height: 28; text: Math.round(rate.shown) + " per second"; color: Theme.fgDim }
        below: Slider { id: rate; wheel: false; width: parent.width; from: 5; to: 80; step: 1; jump: 5; value: page.c.KB_RATE ?? 25; onReleased: v => ControlState.set({ KB_RATE: Math.round(v) }) }
    }
    Setting { title: "Try it"; below: Field { width: parent.width; hint: "Type here" } }
}
