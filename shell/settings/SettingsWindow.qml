import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs.common
import qs.drop

FloatingWindow {
    id: root
    title: Windows.title("settings")
    visible: true
    onVisibleChanged: if (!visible) Settings.open = false
    Component.onCompleted: { search.grab(); LookState.load() }
    implicitWidth: 1020; implicitHeight: 720
    minimumSize: Qt.size(700, 480)
    color: Theme.popup
    readonly property var s: Laptop.s
    readonly property string query: search.text.trim()
    function go(name: string): void { Settings.page = name; view.contentY = 0 }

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
                model: Settings.groups
                Item {
                    id: entry
                    required property var modelData
                    readonly property bool on: !root.query && Settings.group.name === modelData.name
                    width: side.width; height: 36
                    Rectangle { anchors.fill: parent; radius: Theme.radiusSmall; color: entry.on ? Theme.accent : over.containsMouse ? Theme.hover : "transparent"; Behavior on color { ColorAnimation { duration: Theme.fade } } }
                    Label { id: symbol; x: 10; width: text ? 28 : 0; height: parent.height; text: Theme.ic["set_" + entry.modelData.icon] ?? ""; color: entry.on ? Theme.onAccent : Theme.accent }
                    Label { x: 10 + symbol.width; height: parent.height; text: entry.modelData.name; color: entry.on ? Theme.onAccent : Theme.fg }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { search.text = ""; if (!entry.on) root.go(entry.modelData.pages[0]) } }
                }
            }
        }
        Rectangle { x: 232; width: 1; height: parent.height; color: Theme.alpha(Theme.overlay, 0.6) }

        // --- tabs, for the topics that have more than one page
        Row {
            id: tabs
            x: 256; y: 19; height: 38; spacing: 26
            visible: !root.query
            Repeater {
                model: Settings.group.pages
                Item {
                    id: tab
                    required property string modelData
                    readonly property bool on: Settings.page === modelData
                    width: name.implicitWidth; height: 32
                    Label { id: name; text: tab.modelData; color: tab.on ? Theme.accent : hit.containsMouse ? Theme.fg : Theme.fgDim; font { bold: tab.on; pixelSize: Theme.fontPx + 4 } }
                    Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; color: Theme.accent; opacity: tab.on ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.fade } } }
                    MouseArea { id: hit; anchors { fill: parent; margins: -6 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.go(tab.modelData) }
                }
            }
        }
        Label { visible: !tabs.visible; x: 256; y: 19; height: 32; text: "Found"; color: Theme.fgDim; font.pixelSize: Theme.fontPx + 4 }
        WindowButtons { anchors { top: parent.top; right: parent.right; topMargin: 14; rightMargin: 14 } name: "settings"; fullWidth: 1020; fullHeight: 720; onClosed: Settings.open = false }
        Flickable {
            id: view
            anchors { fill: parent; leftMargin: 256; rightMargin: 24; topMargin: 66; bottomMargin: 12 }
            contentHeight: body.height
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            // came from the search: go to that setting and light it up. Again a little later, some pages grow while they load
            function reveal() {
                const look = item => { for (const c of item.children) { if (!c.visible) continue; if (c.title === Settings.wanted && c.available !== undefined) return c; const inside = look(c); if (inside) return inside } return null }
                const it = Settings.wanted ? look(body) : null
                if (!it) return
                const y = it.mapToItem(body, 0, 0).y
                contentY = Math.max(0, Math.min(contentHeight - height, y - 12))
                spot.y = y; spot.height = it.height
                if (!glow.running) glow.start()
            }
            Connections { target: Settings; function onWantedChanged() { if (Settings.wanted) { search.text = ""; soon.restart(); later.restart() } } }
            Component.onCompleted: if (Settings.wanted) { soon.restart(); later.restart() }
            Timer { id: soon; interval: 120; onTriggered: view.reveal() }
            Timer { id: later; interval: 700; onTriggered: { view.reveal(); Settings.wanted = "" } }
            Rectangle { id: spot; z: 2; width: body.width; color: Theme.alpha(Theme.accent, 0.12); border { width: 1; color: Theme.accent } opacity: 0
                        SequentialAnimation { id: glow; PropertyAction { target: spot; property: "opacity"; value: 1 } PauseAnimation { duration: 900 } NumberAnimation { target: spot; property: "opacity"; to: 0; duration: 400 } } }
            Column {
                id: body
                width: view.width
                spacing: 10
                Label { visible: !Laptop.ready; text: "…"; color: Theme.muted }
                Label { visible: Laptop.error !== ""; width: parent.width; text: Laptop.error; color: Theme.urgent; wrapMode: Text.Wrap }
                Label { visible: LookState.error !== ""; width: parent.width; text: LookState.error; color: Theme.urgent; wrapMode: Text.Wrap }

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

                NetworkPage { query: root.query }
                SharingPage { query: root.query }
                PrintingPage { query: root.query }
                ScanningPage { query: root.query }

                // ---------------------------------------------------------------- screen
                Page {
                    name: "Screen"; query: root.query
                    Screens {}
                    Setting {
                        title: "Brightness"; words: "light backlight"; available: (root.s.light ?? null) !== null
                        Label { text: Math.round(light.shown) + "%"; color: Theme.fgDim }
                        below: Slider { id: light; wheel: false; width: parent.width; from: 5; value: root.s.light ?? 5; onMoved: v => Laptop.setLight(v) }
                    }
                    Setting {
                        title: "Refresh rate"; about: "Asks once whether a new rate works"; words: "hz 60 165"; available: (root.s.rates ?? []).length > 1
                        Choices { options: (root.s.rates ?? []).map(r => ({ value: r, text: Math.round(r) + " Hz" })); value: root.s.rate; onChosen: v => Laptop.tryScreen("refresh", v) }
                    }
                    Setting { title: "Variable refresh rate"; about: "Always can flicker on some screens"; words: "vrr adaptive sync freesync"
                        Choices { options: [{ value: 0, text: "Off" }, { value: 2, text: "Fullscreen" }, { value: 1, text: "Always" }]; value: Theme.t.vrr
                                  onChosen: v => Run.job(["theme-set", "VRR", ["off", "on", "fullscreen"][v]], "", (ok, text) => { if (!ok) Laptop.error = text }) } }
                    Setting { title: "Tearing in games"; about: "Shows frames at once, faster but the picture can tear"; words: "latency immediate"
                        Toggle { on: Theme.t.tearing ?? false; onToggled: on => Run.job(["theme-set", "TEARING", on ? "on" : "off"], "", (ok, text) => { if (!ok) Laptop.error = text }) } }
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
                                    color: on ? Theme.accent : Theme.alpha(Theme.overlay, 0.45); ink: on ? Theme.onAccent : Theme.fg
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
                    property string busy: ""
                    Setting {
                        title: "Palette"; words: "colours colors dark light"
                        below: Flow {
                            width: parent.width; spacing: 8
                            Repeater {
                                model: LookState.palettes
                                Rectangle {
                                    required property var modelData
                                    readonly property bool on: modelData.id === Theme.t.palette
                                    width: 212; height: 58; color: modelData.bg; radius: Theme.radiusSmall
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
                                    width: 212; height: 132; color: Theme.surface; border { width: on ? 3 : 1; color: on ? Theme.accent : Theme.overlay }
                                    Image { anchors { fill: parent; margins: 3 } source: "file://" + encodeURI(filePath).replace(/#/g, "%23").replace(/\?/g, "%3F"); sourceSize: Qt.size(436, 272); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Run.script("wallpaper", "set", filePath) }
                                }
                            }
                        }
                    }
                    Setting { title: "Everything else"; about: "The modules of the bar and the clock are in theme.conf"; words: "bar modules clock edit"
                          Button { filled: true; text: "Edit theme.conf"; onClicked: Run.terminal(["sh", "-c", '${EDITOR:-nano} "$1"; "$2" || read -r _', "sh", Run.root + "/theme/theme.conf", Run.root + "/theme/apply.sh"], "") } }
                }

                // ---------------------------------------------------------------- look and animations, in their own files
                LookPage { query: root.query }
                FontsPage { query: root.query }
                MotionPage { query: root.query }
                KeysPage { query: root.query }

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

                MonitorPage { query: root.query }
                MemoryPage { query: root.query }
                Label { visible: !!root.query && ![overviewHit()].some(x => x); text: "Nothing found"; color: Theme.muted
                        function overviewHit() { return body.children.some(c => c.isPage && c.visible) } }
            }
        }
    }
}
