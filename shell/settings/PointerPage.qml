import QtQuick
import qs.common

Page {
    id: page
    name: "Mouse and touchpad"
    readonly property var c: ControlState.now
    component Speed: Setting {
        id: speed
        property string kind
        property real now: 0
        property Sender sender: Sender { command: v => [Run.root + "/bin/pointer", speed.kind, ...v] }
        tip: "From -1, slow, to 1, fast"
        Field { width: 70; implicitHeight: 28; hint: (Math.round(slider.shown * 100) / 100).toString()
                onAccepted: t => { const v = parseFloat(t.replace(",", ".")); if (!isNaN(v)) speed.sender.send([String(Math.max(-1, Math.min(1, v))), "keep"]); text = "" } }
        below: Slider { id: slider; wheel: false; width: parent.width; from: -1; to: 1; step: 0.05; jump: 0.1; value: speed.now
                        onMoved: v => speed.sender.send([v.toFixed(2)]); onReleased: v => speed.sender.send([v.toFixed(2), "keep"]) }
    }
    component Scroll: Setting {
        id: scroll
        property string key
        tip: "How far one step goes"
        Label { height: 28; text: (Math.round(far.shown * 10) / 10) + "×"; color: Theme.fgDim }
        below: Slider { id: far; wheel: false; width: parent.width; from: 0.2; to: 3; step: 0.1; jump: 0.1; value: page.c[scroll.key] ?? 1; onReleased: v => ControlState.set({ [scroll.key]: Math.round(v * 10) / 10 }) }
    }
    Label { visible: ControlState.error !== ""; width: parent.width; wrapMode: Text.Wrap; text: ControlState.error; color: Theme.urgent }
    Speed { title: "Touchpad speed"; words: "sensitivity acceleration"; kind: "touchpad"; now: Theme.t.touchpad_speed ?? 0 }
    Scroll { title: "Touchpad scrolling"; words: "speed two fingers"; key: "TOUCHPAD_SCROLL" }
    Setting { title: "Touchpad natural scrolling"; tip: "The page follows your fingers, like on a phone"; words: "direction reverse invert"; Toggle { on: page.c.TOUCHPAD_NATURAL ?? false; onToggled: on => ControlState.set({ TOUCHPAD_NATURAL: on }) } }
    Setting { title: "Tap to click"; words: "touchpad"; Toggle { on: page.c.TOUCHPAD_TAP ?? true; onToggled: on => ControlState.set({ TOUCHPAD_TAP: on }) } }
    Setting { title: "Right click on the touchpad"; words: "corner two fingers button"; Choices { options: [{ value: "corners", text: "Corner" }, { value: "fingers", text: "Two fingers" }]; value: page.c.TOUCHPAD_CLICK; onChosen: v => ControlState.set({ TOUCHPAD_CLICK: v }) } }
    Setting { title: "Ignore the touchpad while typing"; tip: "Only for the keyboard of the laptop itself"; words: "palm disable"; Toggle { on: page.c.TOUCHPAD_TYPING ?? true; onToggled: on => ControlState.set({ TOUCHPAD_TYPING: on }) } }
    Speed { title: "Mouse speed"; words: "sensitivity"; kind: "mouse"; now: Theme.t.mouse_speed ?? 0 }
    Scroll { title: "Mouse scrolling"; words: "speed wheel"; key: "MOUSE_SCROLL" }
    Setting { title: "Mouse acceleration"; tip: "Fast movements go further. Many players switch it off"; words: "flat games"; Toggle { on: page.c.MOUSE_ACCEL ?? true; onToggled: on => ControlState.set({ MOUSE_ACCEL: on }) } }
    Setting { title: "Mouse natural scrolling"; words: "direction reverse invert wheel"; Toggle { on: page.c.MOUSE_NATURAL ?? false; onToggled: on => ControlState.set({ MOUSE_NATURAL: on }) } }
    Setting { title: "Left-handed mouse"; tip: "Swaps the left and the right button"; words: "buttons swap"; Toggle { on: page.c.MOUSE_LEFT ?? false; onToggled: on => ControlState.set({ MOUSE_LEFT: on }) } }
}
