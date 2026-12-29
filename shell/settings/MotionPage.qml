import QtQuick
import qs.common

Page {
    id: page
    name: "Animations"
    readonly property var n: LookState.now
    readonly property bool on: LookState.on("ANIMATIONS")
    readonly property var presets: ({
        Snappy: { ANIMATIONS: "on", ANIM_SPEED: "1", ANIM_OPEN: "popin snappy", ANIM_CLOSE: "popin snappy", ANIM_MOVE: "on snappy", ANIM_WORKSPACE: "slide snappy", ANIM_LAYERS: "slide snappy", ANIM_FADE: "on snappy", ANIM_OVERVIEW: "zoom snappy" },
        Smooth: { ANIMATIONS: "on", ANIM_SPEED: "1.6", ANIM_OPEN: "popin spring", ANIM_CLOSE: "popin smooth", ANIM_MOVE: "on spring", ANIM_WORKSPACE: "slidefade smooth", ANIM_LAYERS: "slide smooth", ANIM_FADE: "on smooth", ANIM_OVERVIEW: "zoom smooth" },
        Bouncy: { ANIMATIONS: "on", ANIM_SPEED: "1.4", ANIM_OPEN: "popin bouncy", ANIM_CLOSE: "popin smooth", ANIM_MOVE: "on bouncy", ANIM_WORKSPACE: "slide bouncy", ANIM_LAYERS: "popin bouncy", ANIM_FADE: "on smooth", ANIM_OVERVIEW: "zoom smooth" }
    })
    readonly property string current: !on ? "Off" : Object.keys(presets).find(k => Object.entries(presets[k]).every(([a, b]) => n[a] === b || Number(n[a]) === Number(b))) ?? ""

    Setting {
        title: "Animations"; words: "off snappy smooth bouncy movement preset"
        about: page.current ? "" : "Your own mix"
        Choices { options: ["Off", "Snappy", "Smooth", "Bouncy"].map(t => ({ value: t, text: t })); value: page.current
                  onChosen: v => LookState.set(v === "Off" ? { ANIMATIONS: "off" } : page.presets[v]) }
    }
    LookSlider { title: "Speed"; words: "duration fast slow"; available: page.on; key: "ANIM_SPEED"; from: -10; to: 10; step: 1
                 // the middle is normal, left takes up to three times as long, right a third
                 pack: v => Math.pow(3, -v / 10); unpack: v => -Math.log(Math.max(0.01, v)) / Math.log(3) * 10
                 show: v => v === 0 ? "Normal" : (Math.round(Math.pow(3, v / 10) * 10) / 10) + "×" }
    component Kind: Setting {
        id: kind
        property string key
        property var styles: []
        readonly property string style: LookState.part(key, 0)
        available: page.on
        words: "style curve spring bezier smooth snappy linear bouncy"
        Choices { options: kind.styles.map(s => ({ value: s[0], text: s[1] })); value: kind.style; onChosen: v => LookState.set({ [kind.key]: v + " " + LookState.part(kind.key, 1) }) }
        below: Item {
            width: parent.width; height: 28; visible: kind.style !== "off"
            Label { text: "Curve"; color: Theme.fgDim; height: parent.height; font.pixelSize: Theme.smallPx }
            Choices { anchors.right: parent.right; options: [["smooth", "Smooth"], ["snappy", "Snappy"], ["linear", "Even"], ["spring", "Spring"], ["bouncy", "Bouncy"]].map(s => ({ value: s[0], text: s[1] }))
                      value: LookState.part(kind.key, 1); onChosen: v => LookState.set({ [kind.key]: kind.style + " " + v }) }
        }
    }
    readonly property var windowStyles: [["off", "Off"], ["fade", "Fade"], ["popin", "Grow"], ["slide", "Slide"], ["gnomed", "Unfold"]]
    Kind { title: "Windows open"; key: "ANIM_OPEN"; styles: page.windowStyles }
    Kind { title: "Windows close"; key: "ANIM_CLOSE"; styles: page.windowStyles }
    Kind { title: "Windows move"; key: "ANIM_MOVE"; styles: [["off", "Off"], ["on", "On"]] }
    Kind { title: "Workspaces"; key: "ANIM_WORKSPACE"; styles: [["off", "Off"], ["fade", "Fade"], ["slide", "Slide"], ["slidefade", "Glide"], ["slidevert", "Upwards"]] }
    Kind { title: "Menus and notifications"; key: "ANIM_LAYERS"; styles: [["off", "Off"], ["fade", "Fade"], ["popin", "Grow"], ["slide", "Slide"]] }
    Kind { title: "Overview"; key: "ANIM_OVERVIEW"; styles: [["off", "Off"], ["fade", "Fade"], ["zoom", "Zoom"]] }
    Kind { title: "Fading"; key: "ANIM_FADE"; styles: [["off", "Off"], ["on", "On"]] }
    Setting { title: "Wobbly windows"; about: "Windows bend while you move them"; words: "wobble compiz"; available: page.on
              Toggle { on: LookState.on("WOBBLE"); onToggled: on => LookState.set({ WOBBLE: on ? "on" : "off" }) } }
    Setting { title: "Motion blur"; about: "Smears windows that move fast"; available: page.on
              Toggle { on: LookState.on("MOTION_BLUR"); onToggled: on => LookState.set({ MOTION_BLUR: on ? "on" : "off" }) } }
}
