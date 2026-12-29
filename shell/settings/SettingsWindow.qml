import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs.common
import qs.drop

FloatingWindow {
    id: root
    title: "hyprdots settings"
    visible: true
    onVisibleChanged: if (!visible) Settings.open = false
    Component.onCompleted: search.grab()
    implicitWidth: 980; implicitHeight: 700
    minimumSize: Qt.size(760, 480)
    color: Theme.bg
    readonly property var s: Laptop.s
    readonly property string query: search.text.trim()
    readonly property var pages: ["Overview", "Screen", "Power", "Sleep and lid", "Theme", "Pointer", "Graphics memory"]

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: { if (search.text) search.text = ""; else Settings.open = false }

        Look { active: root.visible; readings: root.visible && (root.query !== "" || Settings.page === "Overview" || Settings.page === "Power") }

        // --- left: search and sections
        Column {
            id: side
            x: 16; y: 16; width: 200; spacing: 2
            Field { id: search; width: parent.width; hint: "Search…" }
            Item { width: 1; height: 8 }
            Repeater {
                model: root.pages
                Button {
                    required property string modelData
                    readonly property bool on: !root.query && Settings.page === modelData
                    width: side.width; height: 34; stretch: true; text: modelData
                    color: on ? Theme.accent : "transparent"; ink: on ? Theme.onAccent : Theme.fg
                    onClicked: { search.text = ""; Settings.page = modelData; view.contentY = 0 }
                }
            }
        }
        Rectangle { x: 232; width: 1; height: parent.height; color: Theme.overlay }

        Flickable {
            id: view
            anchors { fill: parent; leftMargin: 256; rightMargin: 24; topMargin: 16; bottomMargin: 12 }
            contentHeight: body.height
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            Column {
                id: body
                width: view.width
                spacing: 14
                Label { visible: !Laptop.ready; text: "…"; color: Theme.muted }
                Label { visible: Laptop.error !== ""; width: parent.width; text: Laptop.error; color: Theme.urgent; wrapMode: Text.Wrap }

                // ---------------------------------------------------------------- overview
                Page {
                    name: "Overview"; query: root.query
                    Setting {
                        title: "Battery"; words: "power watts charge time"
                        Label { text: [Laptop.percent + "%", Laptop.power, Laptop.left].filter(t => t).join("   "); color: Theme.fgDim }
                    }
                    Setting { title: "Processor"; words: "cpu temperature usage"; Label { text: Laptop.r.cpu === undefined ? "…" : Laptop.r.cpu + "%   " + (Laptop.r.temp ?? "?") + "°C"; color: Theme.fgDim } }
                    Setting { title: "Memory"; words: "ram"; Label { text: Laptop.r.mem ? Laptop.r.mem[0].toFixed(1) + " of " + Laptop.r.mem[1].toFixed(0) + " GB" : "…"; color: Theme.fgDim } }
                    Setting { title: "Storage"; words: "disk"; Label { text: Laptop.r.disk ? Laptop.r.disk[0].toFixed(0) + " of " + Laptop.r.disk[1].toFixed(0) + " GB" : "…"; color: Theme.fgDim } }
                    Setting { title: "Fans"; words: "rpm speed"; available: (Laptop.r.fans?.[0] ?? null) !== null; Label { text: (Laptop.r.fans ?? []).some(f => f) ? Laptop.r.fans.join(" / ") + " rpm" : "Off"; color: Theme.fgDim } }
                    Setting { title: "Chip power"; words: "watts processor graphics"; available: (Laptop.r.chip ?? null) !== null; Label { text: (Laptop.r.chip ?? 0).toFixed(1) + " W"; color: Theme.fgDim } }
                }

                // ---------------------------------------------------------------- screen
                Page {
                    name: "Screen"; query: root.query
                    Setting {
                        title: "Brightness"; words: "light backlight"; available: (root.s.light ?? null) !== null
                        Label { text: Math.round(light.shown) + "%"; color: Theme.fgDim }
                        below: Slider { id: light; wheel: false; width: parent.width; from: 5; value: root.s.light ?? 5; onMoved: v => Laptop.setLight(v) }
                    }
                    Setting {
                        title: "Refresh rate"; about: "Asks once whether a new rate works"; words: "hz 60 165"; available: (root.s.rates ?? []).length > 1
                        Choices { options: (root.s.rates ?? []).map(r => ({ value: r, text: Math.round(r) + " Hz" })); value: root.s.rate; onChosen: v => Laptop.tryScreen("refresh", v) }
                    }
                    Setting {
                        title: "Scale"; about: "Size of everything. Other numbers snap to the nearest one this screen can show sharply"; words: "size zoom bigger smaller"
                        Choices { options: [1, 1.25, 1.6, 2].concat([1, 1.25, 1.6, 2].some(v => Math.abs(v - root.s.scale) < 0.01) ? [] : [root.s.scale ?? 1]).sort().map(v => ({ value: v, text: String(Math.round(v * 100) / 100) }))
                                  value: options.map(o => o.value).find(v => Math.abs(v - root.s.scale) < 0.01); onChosen: v => Laptop.tryScreen("scale", String(v)) }
                        Field { width: 70; implicitHeight: 28; hint: "1.6"; onAccepted: t => { if (t) Laptop.tryScreen("scale", t); text = "" } }
                    }
                    Setting {
                        id: nightRow
                        title: "Night light"; about: "Auto is warm between these hours, and changes slowly over half an hour"; words: "warm redshift colour temperature blue auto"
                        component Hour: Field {
                            property string setting
                            property string now
                            width: 72; implicitHeight: 28; text: now
                            validator: RegularExpressionValidator { regularExpression: /([01]?\d|2[0-3]):[0-5]\d/ }
                            onAccepted: t => Run.job(["theme-set", setting, t.padStart(5, "0")], "", ok => { if (root.s.night === "auto") Laptop.run("night", ["night", "auto"]); else Laptop.refresh() })
                        }
                        Hour { setting: "NIGHT_START"; now: root.s.nightFrom ?? "" }
                        Hour { setting: "NIGHT_END"; now: root.s.nightTo ?? "" }
                        below: NightControls { width: parent.width }
                    }
                    Setting {
                        title: "Keyboard light"; words: "backlight"; available: !!root.s.keyboardMax
                        Choices { options: Array.from({ length: (root.s.keyboardMax ?? 0) + 1 }, (_, i) => ({ value: i, text: root.s.keyboardMax === 3 ? ["Off", "Low", "Mid", "High"][i] : String(i) }))
                                  value: root.s.keyboard; onChosen: v => Laptop.run("keyboard", ["laptop", "keyboard", v], { keyboard: v }) }
                    }
                }

                // ---------------------------------------------------------------- power
                Page {
                    id: power
                    name: "Power"; query: root.query
                    readonly property var p: root.s.presets
                    readonly property var active: p?.list.find(x => x.name === p.now) ?? null
                    property string naming: ""   // "new" or "rename"
                    property bool deleting: false
                    Setting {
                        title: "Preset"; words: "battery saver quiet balanced performance profile fan"; available: !!power.p
                        about: power.p?.changed ? "The Fn key changed the mode since. Pick the preset again to get it back" : ""
                        below: Flow {
                            width: parent.width; spacing: 8
                            Repeater {
                                model: power.p?.list ?? []
                                Button {
                                    required property var modelData
                                    readonly property bool on: modelData.name === power.p.now
                                    filled: true; text: modelData.name + (Laptop.busy === "preset:" + modelData.name ? " …" : "")
                                    color: on ? Theme.accent : Theme.surface; ink: on ? Theme.onAccent : Theme.fg
                                    onClicked: { power.naming = ""; power.deleting = false; Laptop.run("preset:" + modelData.name, ["presets", "apply", modelData.name]) }
                                }
                            }
                        }
                    }
                    Setting {
                        title: power.active?.fixed ? power.active.name + " is fixed" : "Edit " + (power.active?.name ?? "")
                        about: power.active?.fixed ? "Make a copy to change its limits, fan curves and the rest" : "Changes are used at once"
                        words: "edit new preset create rename delete fan curve watt limits boost cpu speed"; available: !!power.active
                        Button { filled: true; text: "New from this"; onClicked: { power.naming = "new"; nameField.text = ""; nameField.grab() } }
                        Button { filled: true; visible: !power.active?.fixed; text: "Rename"; onClicked: { power.naming = "rename"; nameField.text = power.active.name; nameField.grab() } }
                        Button { filled: true; visible: !power.active?.fixed; text: power.deleting ? "Really delete?" : "Delete"; ink: power.deleting ? Theme.urgent : Theme.fg
                                 onClicked: { if (!power.deleting) power.deleting = true; else { power.deleting = false; Laptop.run("preset", ["presets", "delete", power.active.name]) } } }
                        below: [
                            Item {
                                width: parent.width; height: 34; visible: power.naming !== ""
                                Field { id: nameField; width: 300; hint: "Name"; onAccepted: save.clicked() }
                                Button { id: save; anchors { left: nameField.right; leftMargin: 8; verticalCenter: nameField.verticalCenter } filled: true; text: power.naming === "new" ? "Create" : "Rename"
                                         onClicked: { const name = nameField.text.trim(), now = power.active.name
                                                      Laptop.run("preset", power.naming === "new" ? ["presets", "create", name, now] : ["presets", "rename", now, name]); power.naming = "" } }
                            },
                            Loader { width: parent.width; active: !!power.active && !power.active.fixed; visible: active; sourceComponent: Editor { width: parent?.width ?? 0; preset: power.active } }
                        ]
                    }
                    Setting {
                        title: "Charge limit"; about: root.s.once ? "Charging to 100% this time, back to the limit at the next boot" : "Stops charging early, which keeps the battery healthy"
                        words: "battery 80 100 once"; available: (root.s.limit ?? null) !== null
                        Choices {
                            options: [60, 70, 80, 90].concat([60, 70, 80, 90, 100].includes(root.s.limit) ? [] : [root.s.limit]).sort().map(v => ({ value: v, text: v + "%" })).concat({ value: 100, text: "Off" })
                            value: root.s.once ? -1 : root.s.limit
                            onChosen: v => Laptop.run("charge", ["charge", v === 100 ? "off" : v], { limit: v, once: false })
                        }
                        Field { width: 56; implicitHeight: 28; hint: "%"; validator: IntValidator { bottom: 20; top: 100 } onAccepted: t => { Laptop.run("charge", ["charge", t]); text = "" } }
                        Button { filled: true; visible: root.s.limit !== 100; text: "Once to 100%"; onClicked: Laptop.run("charge", ["charge", "once"]) }
                    }
                }

                // ---------------------------------------------------------------- sleep
                Page {
                    name: "Sleep and lid"; query: root.query
                    component Lid: Choices { options: [{ value: "sleep", text: "Sleep" }, { value: "screen", text: "Screen off" }, { value: "nothing", text: "Nothing" }] }
                    function set(key, value) { Laptop.run("sleep", ["sleep-set", key, value], { sleep: Object.assign({}, root.s.sleep, { [key]: value }) }) }
                    id: sleep
                    readonly property var c: root.s.sleep ?? ({})
                    Setting { title: "Keep awake"; about: "No screen off and no sleep until you turn it off or restart"; words: "caffeine idle"
                          Toggle { on: root.s.awake ?? false; onToggled: on => Laptop.run("awake", ["sleep-set", "awake", on ? "on" : "off"], { awake: on }) } }
                    Setting { title: "Plugged in: screen off"; words: "idle time"; Minutes { value: sleep.c.ac_screen ?? 0; options: [2, 5, 10, 30]; onChosen: m => sleep.set("ac_screen", m) } }
                    Setting { title: "Plugged in: sleep"; about: "Sound holds it off"; words: "idle time suspend"; Minutes { value: sleep.c.ac_sleep ?? 0; options: [15, 30, 60]; onChosen: m => sleep.set("ac_sleep", m) } }
                    Setting { title: "Plugged in: lid shut"; about: "With an external screen, shutting the lid does nothing"; words: "close"; Lid { value: sleep.c.ac_lid; onChosen: v => sleep.set("ac_lid", v) } }
                    Setting { title: "On battery: screen off"; words: "idle time"; Minutes { value: sleep.c.bat_screen ?? 0; options: [1, 2, 5, 10]; onChosen: m => sleep.set("bat_screen", m) } }
                    Setting { title: "On battery: sleep"; about: "Sound holds it off"; words: "idle time suspend"; Minutes { value: sleep.c.bat_sleep ?? 0; options: [5, 10, 15, 30]; onChosen: m => sleep.set("bat_sleep", m) } }
                    Setting { title: "On battery: lid shut"; words: "close"; Lid { value: sleep.c.bat_lid; onChosen: v => sleep.set("bat_lid", v) } }
                    Setting { title: "Password after opening the lid"; words: "lock"; Toggle { on: sleep.c.lid_open === "lock"; onToggled: on => sleep.set("lid_open", on ? "lock" : "resume") } }
                    Setting { title: "Lock otherwise"; about: "For everything but the lid"; words: "password screen"
                          Choices { options: [{ value: "screen", text: "Screen off or sleep" }, { value: "sleep", text: "Sleep" }, { value: "never", text: "Never" }]; value: sleep.c.lock; onChosen: v => sleep.set("lock", v) } }
                }

                // ---------------------------------------------------------------- theme
                Page {
                    id: theme
                    name: "Theme"; query: root.query
                    property var palettes: []
                    property string busy: ""
                    onVisibleChanged: if (visible && !palettes.length) reader.running = true
                    Process { id: reader; command: [Run.root + "/bin/palettes"]; stdout: StdioCollector { onStreamFinished: { try { theme.palettes = JSON.parse(text) } catch (e) {} } } }
                    Setting {
                        title: "Palette"; words: "colours colors dark light"
                        below: Flow {
                            width: parent.width; spacing: 8
                            Repeater {
                                model: theme.palettes
                                Rectangle {
                                    required property var modelData
                                    readonly property bool on: modelData.id === Theme.t.palette
                                    width: 218; height: 58; color: modelData.bg; radius: Theme.radiusSmall
                                    border { width: on ? 3 : 1; color: on ? Theme.accent : Theme.overlay }
                                    Label { x: 12; y: 8; text: modelData.name + (theme.busy === modelData.id ? " …" : ""); color: modelData.fg }
                                    Grid { x: 12; y: 36; rows: 1; spacing: 6; Repeater { model: modelData.dots; Rectangle { required property var modelData; width: 26; height: 8; color: modelData } } }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                onClicked: { if (theme.busy) return; theme.busy = modelData.id; Run.job(["theme-set", "PALETTE", modelData.id], "", (ok, text) => { theme.busy = ""; if (!ok) Laptop.error = text }) } }
                                }
                            }
                        }
                    }
                    Setting {
                        title: "Wallpaper"; about: "Pictures in " + Run.root.replace(/^\/home\/[^/]+/, "~") + "/walls"; words: "background picture image next random"
                        Button { filled: true; text: "Next"; onClicked: Run.script("wallpaper", "next") }
                        Button { filled: true; text: "Random"; onClicked: Run.script("wallpaper", "random") }
                        below: Flow {
                            width: parent.width; spacing: 8
                            Repeater {
                                model: FolderListModel { folder: theme.visible ? "file://" + Run.root + "/walls" : ""; nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]; showDirs: false }
                                Rectangle {
                                    required property string fileName
                                    required property string filePath
                                    readonly property bool on: (Theme.t.wallpaper ?? "").endsWith("/" + fileName)
                                    width: 218; height: 136; color: Theme.surface; border { width: on ? 3 : 1; color: on ? Theme.accent : Theme.overlay }
                                    Image { anchors { fill: parent; margins: 3 } source: "file://" + encodeURI(filePath).replace(/#/g, "%23").replace(/\?/g, "%3F"); sourceSize: Qt.size(436, 272); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Run.script("wallpaper", "set", filePath) }
                                }
                            }
                        }
                    }
                    Setting { title: "Everything else"; about: "Fonts, bar, gaps and borders are in theme.conf. The look panel comes with stage 3"; words: "font bar modules clock edit"
                          Button { filled: true; text: "Edit theme.conf"; onClicked: Run.terminal(["sh", "-c", '${EDITOR:-nano} "$1"; "$2" || read -r _', "sh", Run.root + "/theme/theme.conf", Run.root + "/theme/apply.sh"], "") } }
                }

                // ---------------------------------------------------------------- pointer
                Page {
                    name: "Pointer"; query: root.query
                    component Speed: Setting {
                        id: speed
                        property string kind
                        property real now: 0
                        property Sender sender: Sender { command: v => [Run.root + "/bin/pointer", speed.kind, ...v] }
                        about: "From -1, slow, to 1, fast"
                        Field { width: 70; implicitHeight: 28; hint: (Math.round(slider.shown * 100) / 100).toString()
                                onAccepted: t => { const v = parseFloat(t.replace(",", ".")); if (!isNaN(v)) speed.sender.send([String(Math.max(-1, Math.min(1, v))), "keep"]); text = "" } }
                        below: Slider { id: slider; wheel: false; width: parent.width; from: -1; to: 1; step: 0.05; jump: 0.1; value: speed.now
                                        onMoved: v => speed.sender.send([v.toFixed(2)]); onReleased: v => speed.sender.send([v.toFixed(2), "keep"]) }
                    }
                    Speed { title: "Touchpad speed"; words: "sensitivity acceleration"; kind: "touchpad"; now: Theme.t.touchpad_speed ?? 0 }
                    Speed { title: "Mouse speed"; words: "sensitivity acceleration"; kind: "mouse"; now: Theme.t.mouse_speed ?? 0 }
                }

                // ---------------------------------------------------------------- graphics memory
                Page {
                    id: uma
                    name: "Graphics memory"; query: root.query
                    readonly property var u: root.s.uma
                    property int want: -1
                    function gb(mb) { return mb < 1024 ? mb + " MB" : mb / 1024 + " GB" }
                    Setting {
                        title: "Reserved for graphics"; words: "vram uma ram amd split"; available: !!uma.u
                        about: "Works after a reboot and asks for your password. Windows uses the same setting, so shut it down fully before, not hibernated"
                        Label { color: Theme.fgDim; text: { const next = uma.u?.options.find(o => o.id === uma.u.chosen); return uma.gb(uma.u?.live ?? 0) + (next && next.mb !== uma.u.live ? ", " + uma.gb(next.mb) + " after a reboot" : "") } }
                        below: [
                            Flow {
                                width: parent.width; spacing: 8
                                Repeater {
                                    model: uma.u?.options ?? []
                                    Button {
                                        required property var modelData
                                        readonly property bool on: modelData.id === (uma.want >= 0 ? uma.want : uma.u.chosen)
                                        filled: true; text: uma.gb(modelData.mb); color: on ? Theme.accent : Theme.surface; ink: on ? Theme.onAccent : Theme.fg
                                        onClicked: uma.want = modelData.id === uma.u.chosen ? -1 : modelData.id
                                    }
                                }
                            },
                            Item {
                                width: parent.width; height: 34; visible: uma.want >= 0
                                Label { height: parent.height; color: Theme.fgDim
                                        text: "Leaves about " + Math.round(((uma.u?.total ?? 0) - (uma.u?.options.find(o => o.id === uma.want)?.mb ?? 0)) / 1024) + " GB for the system" }
                                Button { anchors.right: parent.right; filled: true; text: "Change"; onClicked: { const id = uma.want; uma.want = -1; Laptop.run("uma", ["laptop", "graphics-memory", id]) } }
                            }
                        ]
                    }
                }
                Label { visible: !!root.query && ![overviewHit()].some(x => x); text: "Nothing found"; color: Theme.muted
                        function overviewHit() { return body.children.some(c => c.isPage && c.visible) } }
            }
        }
    }
}
