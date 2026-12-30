import QtQuick
import qs.common

// everything inside it can be used with the keyboard. It finds what can be clicked by itself, a new page has to do nothing.
//   arrows: the nearest one in that direction. Tab: the next one. Enter or space: press it. Escape: out of a text field, then closed()
// An item can say more about itself:
//   function steer(event): bool     it gets the keys first while it is chosen, true: it has used this one. What is inside it is left alone
//   property bool nokeys: true      it is left out, with everything inside
//   property bool sideways: true    only left, right and Tab lead there
//   property bool current: true     coming to the side list, this one is chosen
//   property bool bare: true        it shows by itself that it is chosen, no frame
Item {
    id: root
    readonly property bool isSteer: true
    property Item at: null             // what is chosen
    property bool on: false            // the keyboard is in use, so the frame is there. Moving the pointer hides it
    property Item aside: null          // a list at the side: up and down stay in it, left and right lead there and back
    property bool opens: false         // going from there to the right presses it first
    property Item main: null           // the part that matters, where it begins
    property real out: 2               // how far around the item the frame is
    signal before(var event)           // the window can take a key first, or use the ones that are left. Set event.accepted
    signal after(var event)
    signal pressed(Item item)
    signal closed()

    readonly property Item focused: Window.activeFocusItem
    readonly property bool writing: isText(focused) && under(focused, root)
    property Item was: null            // the last one at the side
    property bool tight: false
    property point spot: Qt.point(0, 0)
    readonly property bool lost: on && !(at?.visible ?? false)

    function isText(item: var): bool { return !!item && item.cursorPosition !== undefined }
    function isField(item: var): bool { return item.grab !== undefined && item.input !== undefined }
    function under(item: var, top: var): bool { for (let p = item; p && top; p = p.parent) if (p === top) return true; return false }
    function taken(item: var): bool {
        return typeof item.steer === "function" || isField(item) || isText(item) || item.pressedButtons !== undefined && (item.acceptedButtons & Qt.LeftButton) !== 0
    }
    function box(item: var): var { const p = item.mapToItem(root, 0, 0); return { x: p.x, y: p.y, r: p.x + item.width, b: p.y + item.height, cx: p.x + item.width / 2, cy: p.y + item.height / 2 } }
    function gather(): var {
        const out = []
        const walk = (item, views, sideways) => {
            for (const c of item.children) {
                if (!c.visible || c.nokeys === true || c === frame || c.opacity === 0) continue
                const side = sideways || c.sideways === true
                if (taken(c)) { if (c.enabled && c.width > 0 && c.height > 0) out.push(Object.assign(box(c), { item: c, views, sideways: side })) }
                else walk(c, c.contentY !== undefined && c.contentItem ? [...views, c] : views, side)
            }
        }
        walk(root, [], false)
        return out
    }
    // scrolled out of sight does not count, except in the list you are in
    function seen(o: var, from: var): bool {
        return o.views.every(v => { if (from?.views.includes(v)) return true; const b = box(v); return o.x < b.r - 2 && o.r > b.x + 2 && o.y < b.b - 2 && o.b > b.y + 2 })
    }
    function holds(a: var, b: var): bool { return a.x <= b.x + 1 && a.y <= b.y + 1 && a.r >= b.r - 1 && a.b >= b.b - 1 }

    function pick(item: Item, quiet: bool): void {   // quiet: a text field is only chosen, not entered
        at = item; on = true; tries = 0
        if (!item) return
        if (under(item, aside) && !isField(item)) was = item
        reveal(item)
        const b = box(item); spot = Qt.point(b.cx, b.cy)
        const view = scroller(item); tight = !!view && under(item, view) && item.width > view.width - 2 * out      // no room for it at the sides
        const text = quiet ? null : isField(item) ? item.input : isText(item) ? item : null
        if (text) { text.forceActiveFocus(); if (text.echoMode !== undefined) text.selectAll() } else forceActiveFocus()
    }
    function reveal(item: Item): void {
        for (let v = item.parent; v && v !== root; v = v.parent) {
            if (v.contentY === undefined || !v.contentItem) continue
            const y = item.mapToItem(v.contentItem, 0, 0).y, room = Math.min(48, Math.max(0, (v.height - item.height) / 2)), start = v.originY ?? 0
            let to = v.contentY
            if (y + item.height + room > to + v.height) to = y + item.height + room - v.height
            if (y - room < to) to = y - room
            v.contentY = Math.max(start, Math.min(start + Math.max(0, v.contentHeight - v.height), to))
        }
    }
    function first(): var {
        const list = gather().filter(o => seen(o, null))
        return (list.find(o => under(o.item, main)) ?? list.find(o => !o.sideways) ?? list[0])?.item ?? null
    }
    // to the beginning of a part. Later, because a page that was just opened has no size yet
    property Item part: null
    property bool calm: false
    function enter(where: Item, quiet: bool): void { part = where ?? main; calm = quiet; tries = 0; entering.restart() }
    Timer {
        id: entering
        interval: 50
        onTriggered: {
            if (root.calm && root.writing) return      // a field took it already
            const it = root.gather().find(o => root.under(o.item, root.part))
            if (it) root.pick(it.item, root.calm)
            else if (++root.tries < 5) restart()
            else root.pick(root.gather().find(o => o.item.current === true && !root.under(o.item, root.aside))?.item ?? root.first(), true)     // nothing to press there, only to read
        }
    }
    function scroller(item: Item): Item {
        for (let v = item?.parent ?? null; v && v !== root; v = v.parent) if (v.contentItem && v.contentHeight > v.height + 1) return v
        return main?.contentItem && main.contentHeight > main.height + 1 && !under(item, aside) ? main : null
    }
    function go(dx: int, dy: int): void {
        const list = gather(), from = list.find(o => o.item === at) ?? (at?.visible ? Object.assign(box(at), { item: at, views: [] }) : null)
        if (!from) return pick(first(), false)
        const inside = under(at, aside)
        let best = null, least = Infinity
        for (const o of list) {
            if (o.item === at || !seen(o, from)) continue
            const same = under(o.item, aside) === inside, nested = holds(from, o) || holds(o, from)
            if (dx) {
                if ((o.cx - from.cx) * dx <= 1 || !same || !nested && (dx > 0 ? o.x < from.r - 6 : o.r > from.x + 6)) continue
                const apart = Math.max(0, o.y - from.b, from.y - o.b)
                if (apart > 0 || !nested && Math.min(o.b, from.b) - Math.max(o.y, from.y) < 4) continue     // they stay in the row
                const score = (nested ? 0 : Math.max(0, dx > 0 ? o.x - from.r : from.x - o.r)) + Math.abs(o.cy - from.cy) * 0.5
                if (score < least) { least = score; best = o }
            } else {
                if ((o.cy - from.cy) * dy <= 1 || !same || o.sideways || !nested && (dy > 0 ? o.y < from.b - 6 : o.b > from.y + 6)) continue
                const score = (nested ? 0 : Math.max(0, dy > 0 ? o.y - from.b : from.y - o.b)) * 4 + Math.max(0, o.x - from.r, from.x - o.r) * 0.35 + Math.abs(o.cx - from.cx) * 0.05
                if (score < least) { least = score; best = o }
            }
        }
        // what is only there to read is scrolled past, not jumped over
        if (dy && !inside) {
            const view = scroller(at), b = view ? box(view) : null
            if (view && (!best || !under(best.item, view) || (dy > 0 ? best.b - b.b : b.y - best.y) > 160)) {
                const start = view.originY ?? 0, to = Math.max(start, Math.min(start + view.contentHeight - view.height, view.contentY + dy * 140))
                if (Math.abs(to - view.contentY) > 1) { view.contentY = to; return }
            }
        }
        if (best) return pick(best.item, false)
        if (dx > 0 && inside) { if (opens) press(at); enter(main, false) }
        else if (dx < 0 && aside?.visible && !inside) {
            const there = list.filter(o => under(o.item, aside))
            pick((there.find(o => o.item.current === true) ?? there.find(o => o.item === was) ?? there.find(o => !isField(o.item)) ?? there[0])?.item ?? at, false)
        }
    }
    function step(by: int): void {
        const list = gather()
        if (!list.length) return
        const i = list.findIndex(o => o.item === at)
        pick(i < 0 ? first() : list[(i + by + list.length) % list.length].item, false)
    }
    function turn(by: int): void {     // a page further in what scrolls
        const view = scroller(at)
        if (!view) return
        const start = view.originY ?? 0, y = box(at).cy
        view.contentY = Math.max(start, Math.min(start + view.contentHeight - view.height, view.contentY + by * view.height * 0.85))
        const near = gather().filter(o => under(o.item, view) && seen(o, null)).sort((a, b) => Math.abs(a.cy - y) - Math.abs(b.cy - y))[0]
        if (near) pick(near.item, true)
    }
    function press(item: Item): void {
        if (!item?.enabled) return
        if (isField(item) || isText(item)) return pick(item, false)
        if (item.pressedButtons !== undefined) item.clicked(null)
        root.pressed(item)
    }

    Keys.onPressed: event => {
        event.accepted = false
        if (Hints.key(event)) return
        before(event)
        if (event.accepted || event.modifiers & (Qt.AltModifier | Qt.MetaModifier)) return
        const text = writing
        if (text) follow()
        if (!text && (at?.visible ?? false) && typeof at.steer === "function" && at.steer(event)) { on = true; event.accepted = true; return }
        const ctrl = event.modifiers & Qt.ControlModifier
        const way = { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] }[event.key]
        if (way && !ctrl) { if (!on && !text) pick(at?.visible ? at : first(), true); else go(...way) }
        else if ((event.key === Qt.Key_Tab || event.key === Qt.Key_Backtab) && !ctrl) step(event.key === Qt.Key_Tab ? 1 : -1)
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
            // a field has done its own with Enter. A key that is held down presses only once
            if (!text && !event.isAutoRepeat) { if (on && at?.visible) press(at); else if (!on) return after(event) }
        }
        else if (event.key === Qt.Key_Escape) { if (text) { on = true; forceActiveFocus() } else closed() }
        else if (event.key === Qt.Key_PageDown || event.key === Qt.Key_PageUp) turn(event.key === Qt.Key_PageDown ? 1 : -1)
        else if (event.key === Qt.Key_Home && !text) pick(first(), true)
        else return after(event)
        event.accepted = true
    }

    // a field that was clicked, or that took the keyboard by itself, is the one you are at
    function follow(): void { for (let p = focused; p && p !== root; p = p.parent) if (isField(p) || p === focused && !isField(p.parent)) { at = p; return } }
    onFocusedChanged: {
        if (writing) follow()
        else if (!focused || focused === Window.contentItem) again.restart()
    }
    // lists are made anew when something changes: go on with what is in the same place now
    property int tries: 0
    onLostChanged: if (lost) { tries = 0; again.restart() }
    Timer {
        id: again
        interval: 40
        onTriggered: {
            if (!root.visible || root.writing) return
            if (!root.focused || root.focused === root.Window.contentItem) root.forceActiveFocus()
            if (!root.lost) return
            const near = root.gather().filter(o => root.seen(o, null)).map(o => ({ item: o.item, far: Math.abs(o.cx - root.spot.x) + 2 * Math.abs(o.cy - root.spot.y) })).sort((a, b) => a.far - b.far)[0]
            if (near) root.pick(near.item, true)
            else if (++root.tries < 12) restart()
        }
    }
    HoverHandler {
        property point last: Qt.point(-1, -1)
        onPointChanged: {
            const p = point.scenePosition
            if (last.x >= 0 && Math.abs(p.x - last.x) + Math.abs(p.y - last.y) > 3) root.on = false
            last = Qt.point(p.x, p.y)
        }
    }
    Rectangle {
        id: frame
        readonly property bool shown: root.on && !root.writing && (root.at?.visible ?? false) && root.at.bare !== true
        parent: shown ? root.at : root
        visible: shown; z: 100
        anchors { fill: parent; margins: root.tight ? 0 : -root.out }
        color: "transparent"; border { width: 2; color: Theme.accent }
        Rectangle { anchors { fill: parent; margins: 2 } color: "transparent"; border { width: 1; color: Theme.bg } }   // so it can be told from an item of the same colour
    }
}
