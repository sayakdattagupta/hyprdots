import QtQuick
import qs.common

Page {
    id: page
    name: "Look"
    readonly property var n: LookState.now
    property string naming: ""     // "new" or "rename"
    property bool deleting: false
    readonly property var mine: LookState.looks.find(l => l.name === LookState.current && !l.fixed) ?? null
    component Sub: Label { visible: !page.query; topPadding: 10; height: 34; color: Theme.fgDim; font.bold: true }

    Setting {
        title: "Looks"; words: "preset theme save undo classic glass flat ink"
        about: LookState.current ? "" : "Changed. Save it to keep it as a look of your own"
        Button { filled: true; visible: LookState.past.length > 0; text: (Theme.ic.undo ?? "") + "  Undo"; onClicked: LookState.undo() }
        Button { filled: true; visible: !!page.mine; text: "Rename"; onClicked: { page.naming = "rename"; field.text = page.mine.name; field.grab() } }
        Button { filled: true; visible: !!page.mine; text: page.deleting ? "Really delete?" : "Delete"; ink: page.deleting ? Theme.urgent : Theme.fg
                 onClicked: { if (!page.deleting) page.deleting = true; else { page.deleting = false; LookState.manage(["delete", page.mine.name]) } } }
        Button { filled: true; text: "Save as…"; onClicked: { page.naming = "new"; field.text = ""; field.grab() } }
        below: [
            Item {
                width: parent.width; height: 34; visible: page.naming !== ""
                Field { id: field; width: 280; hint: "Name"; onAccepted: ok.clicked() }
                Button { id: ok; anchors { left: field.right; leftMargin: 8; verticalCenter: field.verticalCenter } filled: true; text: page.naming === "new" ? "Save" : "Rename"
                         onClicked: { const name = field.text.trim(); LookState.manage(page.naming === "new" ? ["save", name] : ["rename", page.mine.name, name]); page.naming = "" } }
            },
            Flow {
                width: parent.width; spacing: 10
                Repeater { model: LookState.looks; LookCard { required property var modelData; look: modelData; width: Math.floor((parent.width - 30) / 4); onClicked: { page.naming = ""; page.deleting = false; LookState.apply(modelData.name) } } }
            }
        ]
    }
    Setting { visible: available && found; available: Laptop.s.presets?.list.find(p => p.name === Laptop.s.presets.now)?.effects === "off"
              title: "Effects are off right now"; about: "The power preset " + (Laptop.s.presets?.now ?? "") + " saves energy. Blur, shadows, see-through and movement come back with another preset" }

    Sub { text: "Shape" }
    LookSlider { title: "Corners"; words: "radius shape"; key: "RADIUS"; to: 30; show: v => v ? v + " px" : "Square" }
    LookSlider { title: "Gaps"; about: "Between windows, and to the edge of the screen"; words: "space inner"; key: "GAPS_INNER"; to: 30; step: 2; show: v => v + " px" }
    LookSlider { title: "Extra gap at the edge"; words: "space outer"; key: "GAPS_OUTER"; to: 40; step: 2; show: v => v + " px" }
    LookSlider { title: "Border"; words: "thickness frame"; key: "BORDER"; to: 8; show: v => v ? v + " px" : "None" }
    component Colour: Setting {
        id: colour
        property string key
        property var options: []
        Choices { options: colour.options; value: page.n[colour.key]; onChosen: v => LookState.set({ [colour.key]: v }) }
        Field { width: 92; implicitHeight: 28; hint: /^#/.test(page.n[colour.key] ?? "") ? page.n[colour.key] : "#rrggbb"
                validator: RegularExpressionValidator { regularExpression: /#[0-9a-fA-F]{6}/ }
                onAccepted: t => { LookState.set({ [colour.key]: t }); text = "" } }
    }
    Colour { title: "Border colour"; words: "color frame accent"; key: "BORDER_COLOR"
             options: [{ value: "accent", text: "Accent" }, { value: "accent2", text: "Second" }, { value: "blend", text: "Both" }, { value: "overlay", text: "Grey" }, { value: "none", text: "None" }] }
    Colour { title: "Border of other windows"; words: "color frame unfocused idle"; key: "BORDER_IDLE"
             options: [{ value: "overlay", text: "Grey" }, { value: "muted", text: "Lighter" }, { value: "none", text: "None" }] }
    Setting { title: "Border of menus"; words: "popup frame"
              Choices { options: [{ value: "thin", text: "Fine line" }, { value: "match", text: "Like windows" }]; value: page.n.POPUP_BORDER; onChosen: v => LookState.set({ POPUP_BORDER: v }) } }
    Setting { title: "Shadows"; words: "depth soft hard"
              Choices { options: [{ value: "off", text: "Off" }, { value: "soft", text: "Soft" }, { value: "hard", text: "Hard" }]; value: page.n.SHADOWS; onChosen: v => LookState.set({ SHADOWS: v }) }
              below: Slider { width: parent.width; visible: page.n.SHADOWS !== "off"; wheel: false; from: 4; to: 50; step: 2; value: LookState.number("SHADOW_SIZE")
                              onMoved: v => LookState.preview("SHADOW_SIZE", v); onReleased: v => LookState.set({ SHADOW_SIZE: v }) } }
    LookSlider { title: "Dim other windows"; words: "unfocused dark inactive"; key: "INACTIVE_DIM"; to: 50; step: 2; pack: v => v / 100; unpack: v => v * 100; show: v => v ? Math.round(v) + "%" : "Off" }
    Setting { title: "Bar style"; words: "islands floating full style"
              Choices { options: [{ value: "islands", text: "Islands" }, { value: "floating", text: "Floating" }, { value: "full", text: "Full width" }]; value: page.n.BAR_STYLE; onChosen: v => LookState.set({ BAR_STYLE: v }) } }
    Setting { title: "Workspaces"; words: "numbers dots bar"
              Choices { options: [{ value: "numbers", text: "Numbers" }, { value: "dots", text: "Dots" }]; value: page.n.WS_STYLE; onChosen: v => LookState.set({ WS_STYLE: v }) } }

    Sub { text: "Transparency" }
    component Clear: LookSlider { from: 30; to: 100; step: 2; pack: v => v / 100; unpack: v => v * 100; words: "transparency opacity see-through alpha"; show: v => v >= 100 ? "Solid" : Math.round(v) + "%" }
    Clear { title: "Terminal"; about: "Only its background, the text stays clear. Shows when you let go"; key: "TERM_OPACITY"; live: false }
    Clear { title: "Focused windows"; about: "Whole windows, with their text"; key: "OPACITY_ACTIVE"; from: 50 }
    Clear { title: "Other windows"; key: "OPACITY_INACTIVE"; from: 50 }
    Clear { title: "Bar background"; key: "BAR_OPACITY"; from: 0 }
    Clear { title: "Menus and notifications"; about: "Below about 45% the blur behind them stops"; key: "POPUP_OPACITY" }
    Setting {
        title: "Always solid"; about: "Programs that never get see-through, by window class. Video and games stay solid anyway"; words: "exceptions apps firefox opacity transparency"
        below: Field { width: parent.width; text: page.n.OPACITY_SOLID ?? ""; onAccepted: t => LookState.set({ OPACITY_SOLID: t.trim() }) }
    }

    Sub { text: "Blur" }
    Setting {
        title: "Blur"; about: "Behind everything see-through"; words: "glass frost"
        Toggle { on: LookState.on("BLUR"); onToggled: on => LookState.set({ BLUR: on ? "on" : "off" }) }
        below: Column {
            width: parent.width; spacing: 6; visible: LookState.on("BLUR")
            Flow {
                width: parent.width; spacing: 6
                Repeater {
                    model: [["kawase", "Plain"], ["frost", "Frost"], ["prism", "Prism"], ["acrylic", "Acrylic"], ["haze", "Haze"], ["ripple", "Ripple"], ["water", "Water"],
                            ["aurora", "Aurora"], ["drops", "Drops"], ["heat_shimmer", "Heat"], ["fluid_jar", "Jar"]]
                    Button {
                        required property var modelData
                        readonly property bool on: page.n.BLUR_VARIANT === modelData[0]
                        filled: true; text: modelData[1]; color: on ? Theme.accent : Theme.alpha(Theme.overlay, 0.45); ink: on ? Theme.onAccent : Theme.fg
                        onClicked: LookState.set({ BLUR_VARIANT: modelData[0] })
                    }
                }
            }
            Label { width: parent.width; wrapMode: Text.Wrap; font.pixelSize: Theme.smallPx
                    readonly property bool busy: ["aurora", "drops", "heat_shimmer", "fluid_jar"].includes(page.n.BLUR_VARIANT)
                    color: busy ? Theme.warn : Theme.fgDim
                    text: busy ? "This one moves all the time and costs battery" : "Ripple and Water react to the pointer. The last four move all the time, which costs battery" }
        }
    }
    LookSlider { title: "Blur strength"; words: "size"; available: LookState.on("BLUR"); key: "BLUR_SIZE"; from: 1; to: 20 }
    LookSlider { title: "Blur passes"; about: "More are softer and wider, and cost more"; words: "quality"; available: LookState.on("BLUR"); key: "BLUR_PASSES"; from: 1; to: 6 }
    Setting { title: "Blur behind the overview"; about: "The wallpaper behind the workspaces"; words: "overview background wallpaper"
              Toggle { on: LookState.on("OVERVIEW_BLUR"); onToggled: on => LookState.set({ OVERVIEW_BLUR: on ? "on" : "off" }) } }
}
