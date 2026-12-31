import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.common

// what the fingers do on the touchpad. hypr/gestures.lua recognises them and says so here
Page {
    id: page
    name: "Gestures"
    readonly property var c: ControlState.now
    readonly property bool on: c.GESTURES ?? true
    property var keys: []              // every shortcut that can be run
    property string open: ""           // the gesture that is being changed
    property bool practice: false
    property string seen: ""           // "3 up"
    onVisibleChanged: if (visible) load(); else { open = ""; practice = false }
    Component.onCompleted: if (visible) load()
    Component.onDestruction: if (practice) Quickshell.execDetached(["hyprctl", "eval", "GESTURES(false)"])
    onPracticeChanged: { seen = ""; Quickshell.execDetached(["hyprctl", "eval", "GESTURES(" + practice + ")"]) }
    function load(): void { Run.job(["keys", "json"], "", (ok, text) => { if (ok) try { keys = JSON.parse(text).reduce((all, g) => [...all, ...g.rows.filter(r => r.run).map(r => ({ value: r.about, text: r.about, note: g.name }))], []) } catch (e) {} }) }
    Connections {
        target: Hyprland
        function onRawEvent(event) { if (page.visible && event.name === "custom" && event.data.startsWith("gesture ")) { page.seen = event.data.slice(8); fade.restart() } }
    }
    Timer { id: fade; interval: 1500; onTriggered: page.seen = "" }
    readonly property var sides: [{ value: "workspace", text: "Switch workspace" }, { value: "carry", text: "Take the window along" }, { value: "windows", text: "Next window" }, { value: "tracks", text: "Next track" }, { value: "none", text: "Nothing" }]
    readonly property var own: [{ value: "larger", text: "Fullscreen", note: "Window" }, { value: "smaller", text: "Leave fullscreen, or hide the window", note: "Window" }, { value: "desktop", text: "Show the desktop", note: "Workspaces" }, { value: "none", text: "Nothing", note: "" }]
    // a command becomes a shortcut of your own without keys, so it has a name
    function command(text: string, done: var): void {
        const name = text.trim().replace(/[^A-Za-z0-9 ,\/-]+/g, " ").replace(/\s+/g, " ").trim().slice(0, 40).trim()
        if (!name) return
        if (keys.some(k => k.value === name)) return done(name)
        Run.job(["keys", "add", name, text.trim()], "", (ok, said) => { if (ok) { load(); done(name) } else ControlState.error = said.trim() })
    }
    function called(value: string): string { return own.find(o => o.value === value)?.text ?? value }

    // one gesture and what it does. seen: how hypr/gestures.lua calls it
    component Gesture: Column {
        id: one
        property string text
        property string key
        property var hits: []
        readonly property bool side: key.endsWith("SIDE")
        readonly property string value: page.c[key] ?? "none"
        readonly property bool opened: page.open === key
        readonly property bool hit: page.seen !== "" && hits.includes(page.seen)
        width: parent?.width ?? 0
        function choose(v) { page.open = ""; ControlState.set({ [key]: v }) }
        Rectangle {
            width: parent.width; height: 34
            color: one.hit ? Theme.accent : "transparent"
            Behavior on color { ColorAnimation { duration: Theme.fade } }
            Label { x: one.hit ? 8 : 0; width: parent.width - choice.width - 12 - x; elide: Text.ElideRight; height: parent.height; text: one.text; color: one.hit ? Theme.onAccent : Theme.fgDim }
            Button { id: choice; anchors { right: parent.right; verticalCenter: parent.verticalCenter } filled: true; text: (one.opened ? "▴ " : "▾ ") + (one.side ? page.sides.find(s => s.value === one.value)?.text ?? "" : page.called(one.value)); ink: one.hit ? Theme.onAccent : Theme.fg
                     onClicked: page.open = one.opened ? "" : one.key }
        }
        Repeater {
            model: one.opened && one.side ? page.sides : []
            Button { required property var modelData; readonly property bool on: modelData.value === one.value; x: 12; width: one.width - 12; stretch: true; text: Theme.bullet(on) + modelData.text; ink: on ? Theme.accent : Theme.fg
                     onClicked: { const o = one, v = modelData.value; o.choose(v) } }
        }
        Loader { x: 12; width: parent.width - 12; active: one.opened && !one.side; visible: active
                 sourceComponent: Column {
                     spacing: 8
                     Field { width: parent.width; hint: "Or any command, like firefox"; onAccepted: t => page.command(t, name => one.choose(name)) }
                     FindList { width: parent.width; now: one.value; items: [...page.own, ...page.keys.filter(k => k.value !== "Fullscreen")]; onChosen: v => one.choose(v) } } }
    }

    Label { visible: ControlState.error !== ""; width: parent.width; wrapMode: Text.Wrap; text: ControlState.error; color: Theme.urgent }
    Setting { title: "Gestures"; tip: "Three fingers are for the desktop, four for the window in use. Move back before lifting your fingers to undo"; words: "touchpad trackpad swipe fingers macbook"
              Toggle { on: page.on; onToggled: on => { page.practice = false; ControlState.set({ GESTURES: on }) } } }
    Setting { title: "Practise"; tip: "Lights up what was recognised, and does nothing else"; words: "gestures try test learn"; available: page.on
              Toggle { on: page.practice; onToggled: on => page.practice = on } }
    Setting {
        title: "Three fingers"; words: "gestures swipe workspace overview search"; available: page.on
        below: [Gesture { text: "Left and right"; key: "GESTURE_3_SIDE"; hits: ["3 left", "3 right"] }, Gesture { text: "Up"; key: "GESTURE_3_UP"; hits: ["3 up"] }, Gesture { text: "Down"; key: "GESTURE_3_DOWN"; hits: ["3 down"] }]
    }
    Setting {
        title: "Four fingers"; words: "gestures swipe window fullscreen hide move"; available: page.on
        below: [Gesture { text: "Left and right"; key: "GESTURE_4_SIDE"; hits: ["4 left", "4 right"] }, Gesture { text: "Up"; key: "GESTURE_4_UP"; hits: ["4 up"] }, Gesture { text: "Down"; key: "GESTURE_4_DOWN"; hits: ["4 down"] }]
    }
    Setting {
        title: "Pinch"; tip: "With three fingers or more. Two fingers zoom inside programs like Firefox"; words: "gestures zoom spread launcher desktop"; available: page.on
        below: [Gesture { text: "Together"; key: "GESTURE_TOGETHER"; hits: ["pinch together"] }, Gesture { text: "Apart"; key: "GESTURE_SPREAD"; hits: ["pinch spread"] }]
    }
    Setting {
        title: "Gesture sensitivity"; tip: "The higher, the less you have to move"; words: "distance speed swipe"; available: page.on
        Label { height: 28; text: (Math.round(reach.shown * 10) / 10) + "×"; color: Theme.fgDim }
        below: Slider { id: reach; wheel: false; width: parent.width; from: 0.4; to: 2.5; step: 0.1; jump: 0.1; value: page.c.GESTURE_REACH ?? 1; onReleased: v => ControlState.set({ GESTURE_REACH: Math.round(v * 10) / 10 }) }
    }
    Setting { title: "Workspaces follow the fingers"; tip: "Off: they move the other way"; words: "gestures natural direction invert swipe"; available: page.on; Toggle { on: page.c.GESTURE_NATURAL ?? true; onToggled: on => ControlState.set({ GESTURE_NATURAL: on }) } }
    Setting { title: "New workspace at the end"; tip: "Swiping past the last one makes a new one"; words: "gestures swipe create"; available: page.on; Toggle { on: page.c.GESTURE_NEW ?? true; onToggled: on => ControlState.set({ GESTURE_NEW: on }) } }
}
