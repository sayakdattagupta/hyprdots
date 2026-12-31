import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.common
import qs.drop

// every workspace of this screen with its windows, and the hidden ones in a tile of their own. Click one to go there, drag a window to move it
PanelWindow {
    id: root
    property bool open: false
    property var spaces: []        // { id, windows: [{ address, x, y, w, h, title, toplevel }] }
    property int chosen: 0
    property int pick: -1          // the window in it that Tab has chosen
    property string follow: ""     // one that was moved with the keyboard
    onChosenChanged: pick = -1
    readonly property var picked: spaces[chosen]?.windows[pick] ?? null
    function name(space: var): string { return space.id < 0 ? '"special:scratch"' : String(space.id) }
    function carry(to: int): void {      // the chosen window, or the one in front, to the next tile
        const w = picked ?? spaces[chosen]?.windows.slice(-1)[0], target = spaces[to]
        if (!w || !target || to === chosen) return
        follow = w.address
        Hyprland.dispatch('hl.dsp.window.move({ workspace = ' + name(target) + ', follow = false, window = "address:0x' + w.address + '" })')
        refresh.restart()
    }
    function stash(): void {             // hides the window, or brings a hidden one back to where you came from
        const w = picked ?? spaces[chosen]?.windows.slice(-1)[0]
        if (!w) return
        const back = spaces[chosen].id < 0
        Hyprland.dispatch('hl.dsp.window.move({ workspace = ' + (back ? Hyprland.focusedWorkspace?.id ?? 1 : '"special:scratch"') + ', follow = false, window = "address:0x' + w.address + '" })')
        refresh.restart()
    }
    function open_(w: var, tile: int): void {
        const it = 'window = "address:0x' + w.address + '"', here = Hyprland.focusedWorkspace?.id ?? 1
        if (spaces[tile].id < 0) go(["hl.dsp.window.move({ workspace = " + here + ", follow = false, " + it + " })", "hl.dsp.focus({ " + it + " })"], spaces.findIndex(s => s.id === here))
        else go(["hl.dsp.focus({ " + it + " })"], tile)
    }
    // Shift with a number is another key, depending on the keyboard. The first row of keys is the same everywhere
    function digit(event: var): int { const c = event.nativeScanCode; if (event.key >= Qt.Key_0 && event.key <= Qt.Key_9) return (event.key - Qt.Key_0) || 10; return event.modifiers & Qt.ShiftModifier && c >= 10 && c <= 19 ? c - 9 : ({ [Qt.Key_Exclam]: 1, [Qt.Key_At]: 2, [Qt.Key_NumberSign]: 3, [Qt.Key_Dollar]: 4, [Qt.Key_Percent]: 5, [Qt.Key_AsciiCircum]: 6, [Qt.Key_Ampersand]: 7, [Qt.Key_Asterisk]: 8, [Qt.Key_ParenLeft]: 9, [Qt.Key_ParenRight]: 10 })[event.key] ?? 0 }
    property string monitor: ""
    readonly property var desk: { const m = Hyprland.monitors.values.find(m => m.name === monitor); return m ? { x: m.x, y: m.y, w: m.width / m.scale, h: m.height / m.scale, name: m.name } : { x: 0, y: 0, w: 1600, h: 1000, name: "" } }
    readonly property int columns: Math.max(1, Math.min(spaces.length, spaces.length <= 4 ? 2 : spaces.length <= 9 ? 3 : 4))
    readonly property int rows: Math.ceil(spaces.length / columns)
    readonly property real tileW: Math.min(620, (width - 120 - (columns - 1) * 20) / columns, ((height - 140 - (rows - 1) * 44) / rows) * desk.w / desk.h)
    readonly property real k: tileW / desk.w

    function show() {
        Drops.bar = ""
        const name = Hyprland.focusedMonitor?.name ?? ""
        monitor = name
        screen = Quickshell.screens.find(s => s.name === name) ?? Quickshell.screens[0]
        Hyprland.refreshToplevels(); Hyprland.refreshWorkspaces()
        wait.restart()
    }
    // --- movement. p goes from 0, the desktop as it is, to 1, the overview. With "zoom" the tile "from" fills the screen at 0,
    // so the workspace you are on shrinks into its place, and the one you pick grows out of it
    property real p: 0
    property int from: 0
    readonly property bool zoom: Theme.overviewMotion === "zoom" && spaces.length > 0
    readonly property rect place: {   // where that tile is
        const w = tileW, h = desk.h * k, c = from % columns, l = Math.floor(from / columns)
        return Qt.rect((width - columns * (w + 20) + 20) / 2 + c * (w + 20), (height - rows * (h + 44) + 20) / 2 + l * (h + 44) + 24, w, h)
    }
    readonly property real grown: zoom ? (width + (place.width - width) * p) / place.width : 1
    NumberAnimation {
        id: move
        target: root; property: "p"; duration: Theme.overviewTime; easing.type: Theme.overviewCurve
        onFinished: root.arrived()
    }
    function start(to) { move.stop(); move.from = p; move.to = to; move.start() }
    function arrived() { if (!open && !closing) { spaces = []; closing = true } }

    // The previews have to be gone before the window is: Quickshell crashes when it destroys a window with
    // ScreencopyViews in it. So empty it, let two frames pass, and only then close
    property bool shown: false
    property bool closing: false
    function gone() { closing = false; shown = false; p = 0 }
    function hide() {
        if (!open) return
        held = null; open = false
        if (!next) from = Math.max(0, spaces.findIndex(s => s.id === Hyprland.focusedWorkspace?.id))
        ready.stop(); start(0); late.restart()
    }
    FrameAnimation { running: root.closing; onTriggered: if (currentFrame >= 2) root.gone() }
    Timer { id: late; interval: Theme.overviewTime + 500; onTriggered: if (!root.open && root.shown) { move.stop(); root.spaces = []; root.gone() } }   // no frames, the screen may be off

    // dragging: only a frame follows the pointer, the window stays where it is until it is dropped
    property var held: null        // { address, title, from, w, h }
    property point at: Qt.point(0, 0)
    readonly property int over: {   // the tile below the pointer, -1 for none
        if (!held) return -1
        const p = keys.mapToItem(grid, at.x, at.y), stepX = tileW + 20, stepY = desk.h * k + 44
        const c = Math.floor(p.x / stepX), l = Math.floor(p.y / stepY), i = l * columns + c
        return p.x >= 0 && p.y >= 0 && c < columns && i < spaces.length ? i : -1
    }
    function drop() {
        const target = spaces[over], w = held
        held = null
        if (!target || !w || target.id === w.from) return
        Hyprland.dispatch('hl.dsp.window.move({ workspace = ' + name(target) + ', follow = false, window = "address:0x' + w.address + '" })')
        refresh.restart()
    }
    Timer { id: wait; interval: 40; onTriggered: {
        root.closing = false; late.stop(); root.collect(); root.from = root.chosen; root.shown = true; root.open = true; keys.forceActiveFocus()
        ready.tries = 0; ready.restart()
    } }
    // it only starts to move when the pictures of this workspace are there, or it would flash black
    Timer { id: ready; property int tries: 0; interval: 8; repeat: true
            onTriggered: if (++tries > 25 || ((tiles.itemAt(root.from)?.complete() ?? true) && back.status !== Image.Loading)) { stop(); root.start(1) } }
    function collect() {
        const mine = Hyprland.workspaces.values.filter(w => w.id > 0 && w.monitor?.name === desk.name).sort((a, b) => a.id - b.id)
        const list = mine.map(w => ({ id: w.id, windows: Hyprland.toplevels.values.filter(t => t.workspace?.id === w.id && t.lastIpcObject?.size && !t.lastIpcObject.hidden)
            .sort((a, b) => (a.lastIpcObject.floating ? 1 : 0) - (b.lastIpcObject.floating ? 1 : 0) || b.lastIpcObject.focusHistoryID - a.lastIpcObject.focusHistoryID)
            .map(t => ({ address: t.address.replace(/^0x/, ""), title: t.title, x: t.lastIpcObject.at[0] - desk.x, y: t.lastIpcObject.at[1] - desk.y, w: t.lastIpcObject.size[0], h: t.lastIpcObject.size[1], toplevel: t.wayland })) }))
        const used = Hyprland.workspaces.values.map(w => w.id)
        for (let i = 1; i <= 10; i++) if (!used.includes(i)) { list.push({ id: i, windows: [] }); break }   // one empty one to move things to
        list.sort((a, b) => a.id - b.id)
        const away = Windows.hidden.filter(t => t.lastIpcObject?.size), across = Math.ceil(Math.sqrt(away.length)), down = Math.ceil(away.length / Math.max(1, across))
        if (away.length) list.push({ id: -1, windows: away.map((t, i) => {      // next to each other, each as large as fits
            const cw = desk.w / across, ch = desk.h / down, [w, h] = t.lastIpcObject.size, f = Math.min(1, (cw - 60) / w, (ch - 60) / h)
            return { address: t.address.replace(/^0x/, ""), title: t.title.trim(), x: (i % across) * cw + (cw - w * f) / 2, y: Math.floor(i / across) * ch + (ch - h * f) / 2, w: w * f, h: h * f, toplevel: t.wayland }
        }) })
        spaces = list
        const at = follow ? spaces.findIndex(s => s.windows.some(w => w.address === follow)) : -1
        chosen = at >= 0 ? at : Math.max(0, spaces.findIndex(s => s.id === Hyprland.focusedWorkspace?.id))
        if (at >= 0) pick = spaces[at].windows.findIndex(w => w.address === follow)
        follow = ""
    }
    // what was picked happens below this window while it moves, a moment after it gave the keyboard back
    property var next: null            // what Hyprland shall do, one after the other
    function go(lua, tile) { if (!open) return; if (tile >= 0) from = tile; next = lua; hide(); act.restart() }
    Timer { id: act; interval: 30; onTriggered: { const all = root.next ?? []; root.next = null; for (const lua of all) Hyprland.dispatch(lua) } }

    visible: shown
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "hyprdots-overview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    GlobalShortcut { appid: "hyprdots"; name: "overview"; description: "Overview"; onPressed: root.open ? root.hide() : root.show() }
    MouseArea { anchors.fill: parent; onClicked: root.hide() }
    Item {   // the wallpaper again, blurred. Drawn once and then only faded and scaled, so it costs next to nothing
        anchors.fill: parent
        opacity: keys.opacity
        scale: root.zoom ? 1.06 - 0.06 * root.p : 1
        Rectangle { anchors.fill: parent; color: Theme.bg }
        Item {
            anchors.fill: parent
            visible: back.status === Image.Ready
            layer.enabled: true
            Image { id: back; anchors.fill: parent; source: root.shown ? Theme.wallpaper : ""; sourceSize: Qt.size(root.desk.w, root.desk.h); fillMode: Theme.t.wallpaper_mode === "max" ? Image.PreserveAspectFit : Image.PreserveAspectCrop; asynchronous: true; visible: !Theme.t.overview_blur }
            MultiEffect { anchors.fill: parent; source: back; visible: Theme.t.overview_blur === true; autoPaddingEnabled: false; blurEnabled: true; blur: 1; blurMax: 48 }
        }
        Rectangle { anchors.fill: parent; color: Theme.bg; opacity: 0.55 * root.p }
    }
    Item {
        id: keys
        opacity: root.zoom ? Math.min(1, root.p / 0.08) : root.p
        transform: [ Scale { xScale: root.grown; yScale: root.grown },
                     Translate { x: root.zoom ? root.place.x * root.p - root.place.x * root.grown : 0; y: root.zoom ? root.place.y * root.p - root.place.y * root.grown : 0 } ]
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            const n = root.spaces.length
            if (Hints.key(event, true)) return
            const number = root.digit(event)
            const windows = root.spaces[root.chosen]?.windows ?? [], beside = { [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -root.columns, [Qt.Key_Down]: root.columns }[event.key]
            if (event.key === Qt.Key_Escape) root.hide()
            else if (beside && event.modifiers & Qt.ShiftModifier) root.carry(Math.max(0, Math.min(n - 1, root.chosen + beside)))
            else if (event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) { if (windows.length) root.pick = event.key === Qt.Key_Tab ? (root.pick + 1) % windows.length : (Math.max(0, root.pick) + windows.length - 1) % windows.length }
            else if (event.key === Qt.Key_Delete) { if (root.picked && !event.isAutoRepeat) { Hyprland.dispatch('hl.dsp.window.close({ window = "address:0x' + root.picked.address + '" })'); refresh.restart() } }
            else if (root.picked && (event.key === Qt.Key_Return || event.key === Qt.Key_Enter)) root.open_(root.picked, root.chosen)
            else if (number && event.modifiers & Qt.ShiftModifier) { const to = root.spaces.findIndex(s => s.id === number); if (to >= 0) root.carry(to); else { const w = root.picked ?? windows.slice(-1)[0]; if (w) { root.follow = w.address; Hyprland.dispatch("hl.dsp.window.move({ workspace = " + number + ', follow = false, window = "address:0x' + w.address + '" })'); refresh.restart() } } }
            else if (event.key === Qt.Key_M) { if (!event.isAutoRepeat) root.stash() }
            else if (event.key === Qt.Key_Left) root.chosen = (root.chosen + n - 1) % n
            else if (event.key === Qt.Key_Right) root.chosen = (root.chosen + 1) % n
            else if (event.key === Qt.Key_Up) root.chosen = Math.max(0, root.chosen - root.columns)
            else if (event.key === Qt.Key_Down) root.chosen = Math.min(n - 1, root.chosen + root.columns)
            else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { const s = root.spaces[root.chosen]; if (s.id < 0) root.open_(s.windows[0], root.chosen); else root.go(["hl.dsp.focus({ workspace = " + s.id + " })"], root.chosen) }
            else if (number) root.go(["hl.dsp.focus({ workspace = " + number + " })"], root.spaces.findIndex(s => s.id === number))
            else return
            event.accepted = true
        }
        Grid {
            id: grid
            anchors.centerIn: parent
            columns: root.columns; columnSpacing: 20; rowSpacing: 20
            Repeater {
                id: tiles
                model: root.spaces
                Item {
                    id: space
                    required property var modelData
                    required property int index
                    readonly property bool on: index === root.chosen
                    function complete() { for (let i = 0; i < windows.count; i++) if (!windows.itemAt(i)?.complete) return false; return true }
                    width: root.tileW; height: root.desk.h * root.k + 24
                    Label { opacity: root.p; height: 24; text: space.modelData.id < 0 ? "Hidden" : space.modelData.id + (space.modelData.windows.length ? "" : "  empty"); color: space.on ? Theme.accent : Theme.fgDim; font.bold: space.on }
                    Rectangle {
                        id: tile
                        y: 24; width: parent.width; height: parent.height - 24
                        color: Theme.surface; clip: true
                        opacity: space.index === root.from ? 1 : root.p
                        Image { visible: space.modelData.id > 0; anchors.fill: parent; source: back.source; sourceSize: back.sourceSize; fillMode: back.fillMode; asynchronous: true }
                        Rectangle { z: 1; anchors.fill: parent; color: "transparent"; opacity: root.p; border { width: root.over === space.index ? 3 : space.on ? 2 : 1; color: root.over === space.index || space.on ? Theme.accent : Theme.overlay } }
                        HoverHandler { onHoveredChanged: if (hovered) root.chosen = space.index }
                        MouseArea { anchors.fill: parent; enabled: space.modelData.id > 0; cursorShape: Qt.PointingHandCursor; onClicked: root.go(["hl.dsp.focus({ workspace = " + space.modelData.id + " })"], space.index) }
                        Repeater {
                            id: windows
                            model: space.modelData.windows
                            Rectangle {
                                id: win
                                required property var modelData
                                readonly property bool complete: view.hasContent || !modelData.toplevel
                                required property int index
                                readonly property bool marked: space.on && root.pick === index
                                readonly property bool held: root.held?.address === modelData.address
                                x: modelData.x * root.k; y: modelData.y * root.k
                                width: modelData.w * root.k; height: modelData.h * root.k
                                color: Theme.bg
                                border { width: marked ? 3 : 1; color: area.hovered || marked ? Theme.accent : Theme.overlay }
                                opacity: held ? 0.35 : 1
                                ScreencopyView {
                                    id: view
                                    anchors { fill: parent; margins: win.marked ? 3 : 1 } captureSource: again.off ? null : win.modelData.toplevel; live: false
                                    // a window that is being resized cannot be captured, a moment later it can
                                    Timer { id: again; property bool off: false; property int tries: 0
                                            interval: off ? 16 : 120; repeat: true; running: root.shown && tries < 8 && !view.hasContent && win.modelData.toplevel !== null
                                            onTriggered: { off = !off; tries++ } }
                                }
                                HoverHandler { id: area }
                                MouseArea {
                                    id: grab
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor; preventStealing: true
                                    property point start: Qt.point(0, 0)
                                    property bool moved: false
                                    onPressed: mouse => { start = Qt.point(mouse.x, mouse.y); moved = false }
                                    onPositionChanged: mouse => {
                                        if (!(pressedButtons & Qt.LeftButton)) return
                                        if (!moved && Math.abs(mouse.x - start.x) + Math.abs(mouse.y - start.y) < 8) return
                                        const p = mapToItem(keys, mouse.x, mouse.y)
                                        root.at = Qt.point(p.x, p.y)
                                        if (!moved) { moved = true; root.held = { address: win.modelData.address, title: win.modelData.title, from: space.modelData.id, w: win.width, h: win.height } }
                                    }
                                    onReleased: if (moved) root.drop()
                                    onCanceled: root.held = null
                                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                    onClicked: mouse => {
                                        if (moved) return
                                        const id = '"address:0x' + win.modelData.address + '"'
                                        if (mouse.button === Qt.MiddleButton) { Hyprland.dispatch("hl.dsp.window.close({ window = " + id + " })"); refresh.restart() }
                                        else root.open_(win.modelData, space.index)
                                    }
                                }
                                Rectangle {
                                    visible: (area.hovered || win.marked) && !win.held
                                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                    height: 24; color: Theme.alpha(Theme.bg, 0.9)
                                    Label { anchors { fill: parent; leftMargin: 6; rightMargin: 6 } text: win.modelData.title; font.pixelSize: Theme.smallPx; elide: Text.ElideRight }
                                }
                            }
                        }
                    }
                }
            }
        }
        Rectangle {
            visible: root.held !== null
            width: root.held?.w ?? 0; height: root.held?.h ?? 0
            x: root.at.x - width / 2; y: root.at.y - height / 2
            color: Theme.alpha(Theme.bg, 0.7); border { width: 2; color: Theme.accent }
            Label { anchors { fill: parent; margins: 8 } text: root.held?.title ?? ""; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; font.pixelSize: Theme.smallPx }
        }
    }
    KeyHelp { x: 24; y: parent.height - height - 16; opacity: root.p; open: root.open; always: true; strip: true
              keys: [[["←", "→"], "Workspace"], [["Tab"], "Window"], [["Enter"], "Open"], [["Shift", "→"], "Move window"], [["Shift", "1", "…", "0"], "Move to workspace"], [["M"], root.spaces[root.chosen]?.id < 0 ? "Bring back" : "Hide window"], [["Delete"], "Close window"]] }
    Timer { id: refresh; interval: 120; onTriggered: { Hyprland.refreshToplevels(); Hyprland.refreshWorkspaces(); later.restart() } }
    Timer { id: later; interval: 60; onTriggered: { if (!root.open) return; const at = root.chosen, moved = root.follow; root.collect(); if (!moved) root.chosen = Math.min(at, root.spaces.length - 1) } }
}
