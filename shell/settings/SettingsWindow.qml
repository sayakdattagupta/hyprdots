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
    // beside other windows it can get any size: then the topics are only symbols, and tabs go into more than one line
    readonly property bool slim: width < 640
    readonly property int edge: slim ? 72 : 256       // where the page begins
    readonly property var s: Laptop.s
    readonly property string query: search.text.trim()
    function go(name: string): void { Settings.page = name; view.contentY = 0 }

    // for the tests: everything that can be seen on this page, but sticks out of it or lies under the window buttons
    function spills(): string {
        const out = []
        const walk = (item, at) => {
            for (const c of item.children) {
                if (!c.visible || c.opacity === 0 || c.width <= 0 || c.height <= 0) continue
                const x = c.mapToItem(view, 0, 0).x
                if ((c.text !== undefined || c.pressedButtons !== undefined) && (x < -9 || x + c.width > view.width + 9)) out.push(Settings.page + ": " + (c.title || c.text || at) + " " + Math.round(x) + " to " + Math.round(x + c.width) + " of " + Math.round(view.width))
                else walk(c, c.title || c.text || at)
            }
        }
        walk(body, "")
        for (const c of tabs.children) { const p = c.mapToItem(corner, 0, 0); if (c.modelData && p.y < corner.height && p.x + c.width - tabs.gap > corner.width - corner.room + 14) out.push("tab " + c.modelData) }
        if (names.height > topics.height + 1 && !topics.interactive) out.push("topics")
        return out.join("\n")
    }
    Connections { target: Settings; function onMeasure() { Settings.measured = root.spills() } }
    function turn(list: var, now: string, by: int): string { return list[(list.indexOf(now) + by + list.length) % list.length] }
    Steer {
        id: keys
        anchors.fill: parent
        focus: true
        aside: side; opens: true; main: view
        onClosed: Settings.open = false
        onBefore: event => {
            const typing = search.input.activeFocus, ctrl = event.modifiers & Qt.ControlModifier, back = event.modifiers & Qt.ShiftModifier || event.key === Qt.Key_Backtab
            const topics = Settings.groups.map(g => g.name)
            if (hint) { Settings.point(null, ""); hint = false; if (event.key === Qt.Key_Escape) { event.accepted = true; return } }
            if (event.key === Qt.Key_Escape && root.query && (typing || !writing)) search.text = ""
            else if (typing && root.query && [Qt.Key_Down, Qt.Key_Return, Qt.Key_Enter].includes(event.key)) enter(view, false)
            // tab: the next tab, but in a form the next field. ctrl+tab: always the next tab. ctrl+up and down: the next topic
            else if ((event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) && (ctrl || !root.query && Settings.group.pages.length > 1 && (typing || !writing))) { search.text = ""; root.go(root.turn(Settings.group.pages, Settings.page, back ? -1 : 1)); enter(view, true) }
            else if (ctrl && (event.key === Qt.Key_Up || event.key === Qt.Key_Down)) { search.text = ""; root.go(Settings.groups.find(g => g.name === root.turn(topics, Settings.group.name, event.key === Qt.Key_Up ? -1 : 1)).pages[0]); enter(view, true) }
            else return
            event.accepted = true
        }
        // opened from somewhere else
        Connections { target: Settings; function onPageChanged() { search.text = ""; if (keys.on && !keys.under(keys.at, side)) keys.enter(view, true) } }
        property bool hint: false
        onAfter: event => {
            if (event.key === Qt.Key_Delete && !writing) {
                let p = at
                while (p && p !== keys && typeof p.forget !== "function") p = p.parent
                if (p && p !== keys) { p.forget(); event.accepted = true; return }
            }
            if (writing || event.modifiers & Qt.ControlModifier || !event.text || event.text < " " || event.text === "\x7f") return
            if (event.text === "?") {      // what the pointer shows on a title
                let s = at
                while (s && s !== keys && s.tip === undefined) s = s.parent
                if (s?.tip) { Settings.point(s.heading, s.tip); hint = true }
            } else { search.grab(); search.input.insert(search.input.length, event.text) }     // everything else is searched for
            event.accepted = true
        }

        Look { active: root.visible; readings: root.visible && (root.query !== "" || Settings.page === "Power and fans") }

        // --- left: search and sections
        Item {
            id: side
            x: 16; y: 16; width: root.slim ? 40 : 200; height: parent.height - 32
            Field { id: search; x: root.slim ? root.edge - side.x : 0; width: root.slim ? root.width - root.edge - corner.room - 12 : side.width; hint: "Search…" }
            Flickable {
                id: topics
                readonly property int nth: Settings.groups.indexOf(Settings.group)
                function follow(): void { const y = nth * 36; contentY = Math.max(0, Math.min(contentHeight - height, contentY > y ? y : Math.max(contentY, y + 34 - height))) }
                onNthChanged: follow()
                onHeightChanged: follow()
                y: root.slim ? 0 : 42; width: parent.width; height: parent.height - y
                contentHeight: names.height; clip: true; boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: names
                    width: parent.width; spacing: 2
                    Repeater {
                        model: Settings.groups
                        Item {
                            id: entry
                            required property var modelData
                            readonly property bool on: !root.query && Settings.group.name === modelData.name
                            width: side.width; height: 34
                            Rectangle { anchors.fill: parent; radius: Theme.radiusSmall; color: entry.on ? Theme.accent : over.containsMouse ? Theme.hover : "transparent"; Behavior on color { ColorAnimation { duration: Theme.fade } } }
                            Label { id: symbol; x: 10; width: text ? 28 : root.slim ? 20 : 0; height: parent.height; text: Theme.ic["set_" + entry.modelData.icon] || (root.slim ? entry.modelData.name.slice(0, 2) : ""); color: entry.on ? Theme.onAccent : Theme.accent }
                            Label { x: 10 + symbol.width; height: parent.height; visible: !root.slim; text: entry.modelData.name; color: entry.on ? Theme.onAccent : Theme.fg }
                            MouseArea { id: over; property bool current: entry.on; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { search.text = ""; if (!entry.on) root.go(entry.modelData.pages[0]) } }
                        }
                    }
                }
            }
        }
        // the shortcuts of the page, in the free space below
        KeyHelp {
            id: help
            x: 16; y: parent.height - height - 16; z: 4
            boxed: root.slim || parent.height - tall - 28 < side.y + topics.y + names.height
            readonly property var fans: { const p = power.active; return !!p && !p.fixed && (p.fan_cpu !== "auto" || p.fan_gpu !== "auto") }
            keys: [...(Settings.group.pages.length > 1 ? [[["Tab"], "Next tab"]] : []), ...(["Notifications", "Clipboard"].includes(Settings.page) ? [[["Delete"], "Delete"]] : []), [["Ctrl", "↓"], "Next topic"], [["?"], "Explain"],
                   ...(["Screen", "Look", "Fonts", "Animations", "Mouse and touchpad", "Gestures", "Keyboard"].includes(Settings.page) || Settings.page === "Power and fans" && fans ? [[["Shift", "→"], "Bigger steps"]] : []),
                   ...(Settings.page === "Power and fans" && fans ? [[["Enter"], "Grab fan point"]] : []), ...(Settings.page === "Keyboard" ? [[[Theme.mod, "I"], "Next language"]] : []), ...(Settings.page === "Sound" && Tone.now.on ? [[["Enter"], "Grab a band"]] : []), ...(Settings.page === "Scanning" ? [[["Enter"], "Grab the area"], [["Shift", "→"], "Resize it"]] : [])]
        }
        Rectangle { x: root.edge - 24 + (root.slim ? 8 : 0); width: 1; height: parent.height; color: Theme.alpha(Theme.overlay, 0.6) }

        // --- tabs, for the topics that have more than one page
        Flow {
            id: tabs
            readonly property int gap: Settings.group.pages.length > 5 ? 16 : 24
            x: root.edge; y: root.slim ? 52 : 19; width: Math.max(80, parent.width - x - (root.slim ? 0 : corner.room))
            visible: !root.query
            Repeater {
                model: Settings.group.pages
                Item {
                    id: tab
                    required property string modelData
                    readonly property bool on: Settings.page === modelData
                    width: name.implicitWidth + tabs.gap; height: 38
                    Label { id: name; height: 32; text: tab.modelData; color: tab.on ? Theme.accent : hit.containsMouse ? Theme.fg : Theme.fgDim; font { bold: tab.on; pixelSize: Theme.fontPx + 4 } }
                    Rectangle { y: 30; width: name.width; height: 2; color: Theme.accent; opacity: tab.on ? 1 : 0; Behavior on opacity { NumberAnimation { duration: Theme.fade } } }
                    MouseArea { id: hit; property bool current: tab.on; anchors { fill: name; margins: -4 } hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.go(tab.modelData) }
                }
            }
        }
        Label { visible: !tabs.visible; x: root.edge; y: tabs.y; height: 32; text: "Results"; color: Theme.fgDim; font.pixelSize: Theme.fontPx + 4 }
        Rectangle {
            id: tip
            z: 5
            readonly property var at: Settings.tipAt
            property bool shown: false
            visible: shown && at !== null
            onAtChanged: { shown = false; if (at) wait.restart(); else wait.stop() }
            Timer { id: wait; interval: 500; onTriggered: { if (!tip.at) return; const p = tip.at.mapToItem(keys, 0, tip.at.height + 6); tip.x = p.x; tip.y = p.y + tip.height > keys.height - 8 ? p.y - tip.height - tip.at.height - 12 : p.y; tip.shown = true } }
            width: tipText.width + 20; height: tipText.implicitHeight + 12
            color: Theme.bg; border { width: 1; color: Theme.overlay }
            Label { id: tipText; x: 10; y: 6; width: Math.min(implicitWidth, 420); wrapMode: Text.Wrap; text: Settings.tip; font.pixelSize: Theme.smallPx }
        }
        WindowButtons { id: corner; readonly property int room: 128; anchors { top: parent.top; right: parent.right; topMargin: 14; rightMargin: 14 } name: "settings"; fullWidth: 1020; fullHeight: 720; onClosed: Settings.open = false }
        Flickable {
            id: view
            anchors { fill: parent; leftMargin: root.edge; rightMargin: root.slim ? 12 : 24; topMargin: tabs.y + (tabs.visible ? tabs.height : 38) + 9; bottomMargin: 12 }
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
                keys.enter(it, true)      // the arrows go on from there
                spot.y = y; spot.height = it.height
                if (!glow.running) glow.start()
            }
            function unfold() {
                const it = grown
                if (!it?.visible) return
                const y = it.mapToItem(body, 0, 0).y, end = y + it.height + 12
                if (end > contentY + height) contentY = Math.max(0, Math.min(contentHeight - height, end - height, y - 12))
            }
            property var grown: null
            Timer { id: settle; interval: 60; onTriggered: view.unfold() }
            Connections { target: Settings; function onUnfolded(item) { view.grown = item; settle.restart() } }
            Connections { target: Settings; function onWantedChanged() { if (Settings.wanted) { search.text = ""; soon.restart(); later.restart() } } }
            Component.onCompleted: if (Settings.wanted) { soon.restart(); later.restart() }
            Timer { id: soon; interval: 120; onTriggered: view.reveal() }
            Timer { id: later; interval: 700; onTriggered: { view.reveal(); Settings.wanted = "" } }
            Rectangle { id: spot; z: 2; width: body.width; color: Theme.alpha(Theme.accent, 0.12); border { width: 1; color: Theme.accent } opacity: 0
                        SequentialAnimation { id: glow; PropertyAction { target: spot; property: "opacity"; value: 1 } PauseAnimation { duration: 900 } NumberAnimation { target: spot; property: "opacity"; to: 0; duration: 400 } } }
            Column {
                id: body
                width: view.width
                spacing: 8
                Label { visible: !Laptop.ready; text: "…"; color: Theme.muted }
                Label { visible: Laptop.error !== ""; width: parent.width; text: Laptop.error; color: Theme.urgent; wrapMode: Text.Wrap }
                Label { visible: LookState.error !== ""; width: parent.width; text: LookState.error; color: Theme.urgent; wrapMode: Text.Wrap }

                // ---------------------------------------------------------------- overview
                OverviewPage { query: root.query }
                TimePage { query: root.query }
                WifiPage { query: root.query }
                BluetoothPage { query: root.query }
                SharingPage { query: root.query }
                SecurityPage { query: root.query }
                SoundPage { query: root.query }
                DefaultsPage { query: root.query }
                StartupPage { query: root.query }
                PastNoticesPage { query: root.query }
                NoticesPage { query: root.query }
                ClipsPage { query: root.query }
                ConnectedPage { query: root.query }
                WebcamPage { query: root.query }
                PhonePage { query: root.query }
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
                        title: "Refresh rate"; tip: "Asks once whether a new rate works"; words: "hz 60 165"; available: (root.s.rates ?? []).length > 1
                        Choices { options: (root.s.rates ?? []).map(r => ({ value: r, text: Math.round(r) + " Hz" })); value: root.s.rate; onChosen: v => Laptop.tryScreen("refresh", v) }
                    }
                    Setting { title: "Variable refresh rate"; tip: "Always can flicker on some screens"; words: "vrr adaptive sync freesync"
                        Choices { options: [{ value: 0, text: "Off" }, { value: 2, text: "Fullscreen" }, { value: 1, text: "Always" }]; value: Theme.t.vrr
                                  onChosen: v => Run.job(["theme-set", "VRR", ["off", "on", "fullscreen"][v]], "", (ok, text) => { if (!ok) Laptop.error = text }) } }
                    Setting { title: "Allow tearing in games"; tip: "Shows frames at once, faster but the picture can tear"; words: "latency immediate"
                        Toggle { on: Theme.t.tearing ?? false; onToggled: on => Run.job(["theme-set", "TEARING", on ? "on" : "off"], "", (ok, text) => { if (!ok) Laptop.error = text }) } }
                    Setting {
                        title: "Scale"; tip: "Size of everything. Other numbers snap to the nearest one this screen can show sharply"; words: "size zoom bigger smaller"
                        Choices { options: [1, 1.25, 1.6, 2].concat([1, 1.25, 1.6, 2].some(v => Math.abs(v - root.s.scale) < 0.01) ? [] : [root.s.scale ?? 1]).sort().map(v => ({ value: v, text: String(Math.round(v * 100) / 100) }))
                                  value: options.map(o => o.value).find(v => Math.abs(v - root.s.scale) < 0.01); onChosen: v => Laptop.tryScreen("scale", String(v)) }
                        Field { want: 70; implicitHeight: 28; hint: "1.6"; onAccepted: t => { if (t) Laptop.tryScreen("scale", t); text = "" } }
                    }
                    Setting {
                        id: nightRow
                        title: "Night light"; tip: "Auto is warm between these hours, and changes slowly over half an hour"; words: "warm redshift colour temperature blue auto"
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
                }

                // ---------------------------------------------------------------- power
                Page {
                    id: power
                    name: "Power and fans"; query: root.query
                    readonly property var p: root.s.presets
                    readonly property var active: p?.list.find(x => x.name === p.now) ?? null
                    property string naming: ""   // "new" or "rename"
                    property bool deleting: false
                    Setting {
                        title: "Preset"; words: "battery saver quiet balanced performance profile fan"; available: !!power.p
                        about: power.p?.changed ? "Changed with the Fn key" : ""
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
                    readonly property var c: p?.charger ?? ({})
                    function follow(key: string, value: string): void { Laptop.run("charger", ["presets", "charger", key, value], { presets: Object.assign({}, p, { charger: Object.assign({}, c, { [key]: value }) }) }) }
                    component Follow: Item {
                        property string text
                        property string key
                        property alias options: choice.options
                        width: parent?.width ?? 0; height: Math.max(30, choice.height + 2); visible: options.length > 1
                        Label { text: parent.text; color: Theme.fgDim; height: 30 }
                        Choices { id: choice; width: Math.min(line, parent.width - 130); anchors { right: parent.right; verticalCenter: parent.verticalCenter } value: power.c[parent.key]; onChosen: v => power.follow(parent.key, v) }
                    }
                    component Source: Column {
                        property string source
                        property var first
                        width: parent?.width ?? 0; spacing: 4
                        Follow { text: "Preset"; key: parent.source; options: [parent.first].concat((power.p?.list ?? []).map(x => ({ value: x.name, text: x.name }))) }
                        Follow { text: "Refresh rate"; key: parent.source + "_refresh"; options: [{ value: "preset", text: "As in preset" }].concat((root.s.rates ?? []).map(r => ({ value: r, text: Math.round(r) + " Hz" }))) }
                        Follow { text: "Keyboard light"; key: parent.source + "_keyboard"; visible: !!root.s.keyboardMax
                                 options: [{ value: "preset", text: "As in preset" }].concat(Array.from({ length: (root.s.keyboardMax ?? 0) + 1 }, (_, i) => ({ value: i ? String(i) : "off", text: root.s.keyboardMax === 3 ? ["Off", "Low", "Mid", "High"][i] : i ? String(i) : "Off" }))) }
                    }
                    Setting {
                        title: "Switch with the charger"; words: "automatic battery plugged unplugged preset power saver"; available: !!power.p
                        tip: "One preset on battery, another one while plugged in"
                        Toggle { on: power.c.on === "on"; onToggled: on => power.follow("on", on ? "on" : "off") }
                    }
                    Setting {
                        title: "On battery"; words: "charger disconnected unplugged preset refresh rate keyboard light saver"; available: !!power.p && power.c.on === "on"
                        below: Source { source: "battery"; first: ({ value: "keep", text: "No change" }) }
                    }
                    Setting {
                        title: "Plugged in"; words: "charger connected preset refresh rate keyboard light"; available: !!power.p && power.c.on === "on"
                        tip: "“As before” is the preset you used before unplugging"
                        below: Source { source: "plugged"; first: ({ value: "before", text: "As before" }) }
                    }
                    Setting {
                        title: power.active?.fixed ? power.active.name : "Edit " + (power.active?.name ?? "")
                        tip: power.active?.fixed ? "Built-in presets cannot be changed. Duplicate it to set your own limits and fan curves" : ""
                        words: "edit new preset create rename delete fan curve watt limits boost cpu speed"; available: !!power.active
                        Button { filled: true; text: "Duplicate"; onClicked: { power.naming = "new"; nameField.text = ""; nameField.grab() } }
                        Button { filled: true; visible: !power.active?.fixed; text: "Rename"; onClicked: { power.naming = "rename"; nameField.text = power.active.name; nameField.grab() } }
                        Button { filled: true; visible: !power.active?.fixed; text: power.deleting ? "Really delete?" : "Delete"; ink: power.deleting ? Theme.urgent : Theme.fg
                                 onClicked: { if (!power.deleting) power.deleting = true; else { power.deleting = false; Laptop.run("preset", ["presets", "delete", power.active.name]) } } }
                        below: [
                            Item {
                                width: parent.width; height: 34; visible: power.naming !== ""
                                Field { id: nameField; want: 300; hint: "Name"; onAccepted: save.clicked() }
                                Button { id: save; anchors { left: nameField.right; leftMargin: 8; verticalCenter: nameField.verticalCenter } filled: true; text: power.naming === "new" ? "Create" : "Rename"
                                         onClicked: { const name = nameField.text.trim(), now = power.active.name
                                                      Laptop.run("preset", power.naming === "new" ? ["presets", "create", name, now] : ["presets", "rename", now, name]); power.naming = "" } }
                            },
                            Loader { width: parent.width; active: !!power.active && !power.active.fixed; visible: active; sourceComponent: Editor { width: parent?.width ?? 0; preset: power.active } }
                        ]
                    }
                }

                BatteryPage { query: root.query }

                // ---------------------------------------------------------------- sleep
                Page {
                    name: "Sleep and lid"; query: root.query
                    component Lid: Choices { options: [{ value: "sleep", text: "Sleep" }, { value: "screen", text: "Screen off" }, { value: "nothing", text: "Nothing" }] }
                    function set(key, value) { Laptop.run("sleep", ["sleep-set", key, value], { sleep: Object.assign({}, root.s.sleep, { [key]: value }) }) }
                    id: sleep
                    readonly property var c: root.s.sleep ?? ({})
                    Setting { title: "Keep awake"; tip: "No screen off and no sleep until you turn it off or restart"; words: "caffeine idle"
                          Toggle { on: root.s.awake ?? false; onToggled: on => Laptop.run("awake", ["sleep-set", "awake", on ? "on" : "off"], { awake: on }) } }
                    Setting { title: "Plugged in: screen off"; words: "idle time"; Minutes { value: sleep.c.ac_screen ?? 0; options: [2, 5, 10, 30]; onChosen: m => sleep.set("ac_screen", m) } }
                    Setting { title: "Plugged in: sleep"; tip: "Sound holds it off"; words: "idle time suspend"; Minutes { value: sleep.c.ac_sleep ?? 0; options: [15, 30, 60]; onChosen: m => sleep.set("ac_sleep", m) } }
                    Setting { title: "Plugged in: lid shut"; tip: "With an external screen, shutting the lid does nothing"; words: "close"; Lid { value: sleep.c.ac_lid; onChosen: v => sleep.set("ac_lid", v) } }
                    Setting { title: "On battery: screen off"; words: "idle time"; Minutes { value: sleep.c.bat_screen ?? 0; options: [1, 2, 5, 10]; onChosen: m => sleep.set("bat_screen", m) } }
                    Setting { title: "On battery: sleep"; tip: "Sound holds it off"; words: "idle time suspend"; Minutes { value: sleep.c.bat_sleep ?? 0; options: [5, 10, 15, 30]; onChosen: m => sleep.set("bat_sleep", m) } }
                    Setting { title: "On battery: lid shut"; words: "close"; Lid { value: sleep.c.bat_lid; onChosen: v => sleep.set("bat_lid", v) } }
                    Setting { title: "Password after opening the lid"; words: "lock"; Toggle { on: sleep.c.lid_open === "lock"; onToggled: on => sleep.set("lid_open", on ? "lock" : "resume") } }
                    Setting { title: "Lock when"; tip: "For everything but the lid"; words: "password screen"
                          Choices { options: [{ value: "screen", text: "Screen off or sleep" }, { value: "sleep", text: "Sleep" }, { value: "never", text: "Never" }]; value: sleep.c.lock; onChosen: v => sleep.set("lock", v) } }
                }

                // ---------------------------------------------------------------- theme
                Page {
                    id: theme
                    name: "Wallpaper and colours"; query: root.query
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
                                    Grid { x: 12; y: 36; rows: 1; spacing: 8; Repeater { model: modelData.dots; Rectangle { required property var modelData; width: 26; height: 8; color: modelData } } }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                onClicked: { if (theme.busy) return; theme.busy = modelData.id; Run.job(["theme-set", "PALETTE", modelData.id], "", (ok, text) => { theme.busy = ""; if (!ok) Laptop.error = text }) } }
                                }
                            }
                        }
                    }
                    Setting {
                        title: "Wallpaper"; tip: "Pictures in " + Run.root.replace(/^\/home\/[^/]+/, "~") + "/walls"; words: "background picture image next random"
                        Button { filled: true; text: "Open folder"; onClicked: Run.script("defaults", "files", Run.root + "/walls") }
                        Button { filled: true; text: "Next"; onClicked: Run.script("wallpaper", "next") }
                        Button { filled: true; text: "Random"; onClicked: Run.script("wallpaper", "random") }
                        below: Flow {
                            width: parent.width; spacing: 8
                            Repeater {
                                model: FolderListModel { id: pictures; folder: theme.visible ? "file://" + Run.root + "/walls" : ""; nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]; showDirs: false }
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
                    Setting {
                        title: "Change wallpaper"; words: "automatic rotate rotation slideshow timer unlock random shuffle"; tip: "With the palette \"From the wallpaper\" the colours change with it"
                        about: pictures.count < 2 && (Theme.t.wallpaper_change ?? "off") !== "off" ? "There is only one picture in the folder" : ""
                        below: [
                            Pick { width: parent.width; label: "When"; value: Theme.t.wallpaper_change ?? "off"
                                   options: [{ value: "off", text: "Never" }, { value: "unlock", text: "Each time you unlock" }, { value: "30m", text: "Every 30 minutes" }, { value: "1h", text: "Every hour" }, { value: "3h", text: "Every 3 hours" }, { value: "1d", text: "Every day" }]
                                   onChosen: v => Run.job(["theme-set", "WALLPAPER_CHANGE", v], "", (ok, text) => { if (!ok) Laptop.error = text }) },
                            FormLine { visible: (Theme.t.wallpaper_change ?? "off") !== "off"; text: "Order"
                                       Choices { options: [{ value: "random", text: "Random" }, { value: "name", text: "By name" }]; value: Theme.t.wallpaper_order ?? "random"; onChosen: v => Run.job(["theme-set", "WALLPAPER_ORDER", v], "", null) } }
                        ]
                    }
                    Setting { title: "theme.conf"; tip: "The modules of the bar and the clock are in theme.conf"; words: "bar modules clock edit"
                          Button { filled: true; text: "Edit"; onClicked: Run.task(["sh", "-c", '${EDITOR:-nano} "$1"; "$2" || read -r _', "sh", Run.root + "/theme/theme.conf", Run.root + "/theme/apply.sh"]) } }
                }

                // ---------------------------------------------------------------- look and animations, in their own files
                DrivesPage { query: root.query }
                UsagePage { query: root.query }
                BackupPage { query: root.query }
                UpdatesPage { query: root.query }
                HistoryPage { query: root.query }
                PointsPage { query: root.query }
                LookPage { query: root.query }
                FontsPage { query: root.query }
                MotionPage { query: root.query }
                KeysPage { query: root.query }

                PointerPage { query: root.query }
                GesturesPage { query: root.query }
                KeyboardPage { query: root.query }
                MonitorPage { query: root.query }
                MemoryPage { query: root.query }
                Label { visible: !!root.query && ![overviewHit()].some(x => x); text: "No results"; color: Theme.muted
                        function overviewHit() { return body.children.some(c => c.isPage && c.visible) } }
            }
        }
    }
}
