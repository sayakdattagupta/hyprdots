import QtQuick
import qs.common

Page {
    id: page
    name: "Clipboard"
    readonly property bool watching: current && !query
    property bool counted: false
    function count(on: bool): void { if (on !== counted) { counted = on; Clips.viewers += on ? 1 : -1 } }
    onWatchingChanged: count(watching)
    Component.onCompleted: count(watching)
    Component.onDestruction: count(false)
    Setting { title: "Copy screenshots automatically"; tip: "When it is off, they are only saved. The notification has a button for copying"; words: "clipboard screenshot auto copy picture"
              Toggle { on: Theme.t.shot_copy ?? true; onToggled: on => Run.job(["theme-set", "SHOT_COPY", on ? "on" : "off"], "", (ok, text) => Clips.error = ok ? "" : text.trim()) } }
    Setting { title: "Delete automatically after"; words: "clipboard history keep old clear"; KeepFor { value: Clips.days; onChosen: v => Clips.days = v } }
    Setting {
        title: "Delete older than"; words: "clipboard history clean clear remove"
        KeepFor { id: age; never: false; value: 7; onChosen: v => value = v }
        SureButton { label: "Delete"; onConfirmed: Clips.older(age.value) }
    }
    Label { visible: Clips.error !== ""; width: parent.width; wrapMode: Text.Wrap; text: Clips.error; color: Theme.urgent }
    PastList {
        visible: page.watching
        hint: "Search clipboard"; empty: "Nothing copied yet"; details: Clips.whole
        items: visible ? Clips.list.map(c => ({ key: c.id, time: c.time * 1000, before: c.before, title: c.text.slice(0, 300), body: "", kind: c.kind, source: c.size, copy: true, link: c.kind === "Links" ? c.text : "", hay: (c.text + " " + c.kind).toLowerCase() })) : []
        onUnfold: key => Clips.show(key)
        onRemoved: keys => Clips.remove(keys)
        onWiped: Clips.wipe()
        onCopied: key => Run.script("clip", "copy", key)
        onOpened: what => Run.command(["xdg-open", what], "")
    }
}
