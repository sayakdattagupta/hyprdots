import QtQuick
import qs.common

// what going back would change, before anything happens
Column {
    id: root
    property string where
    property var plan: null
    property string error: ""
    signal closed()
    width: parent?.width ?? 0; spacing: 8; topPadding: 4
    Component.onCompleted: Run.job(["updates", "plan", where], "", (ok, text) => { if (ok) plan = JSON.parse(text); else error = text.trim() })
    readonly property var alien: plan ? plan.change.filter(c => !c.arch && !c.cached) : []      // the archive does not have these
    readonly property int fetch: plan ? plan.change.filter(c => !c.cached && c.arch).length : 0
    Label { visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; color: root.error ? Theme.urgent : Theme.fg
            text: root.error || (!root.plan ? "" : root.plan.change.length === 0 ? "Nothing to change, these versions are installed" : root.plan.change.length + (root.plan.change.length === 1 ? " package changes" : " packages change") + (root.fetch ? ", " + root.fetch + " to download" : "")) }
    Repeater {
        model: (root.plan?.change ?? []).slice(0, 12)
        Item {
            required property var modelData
            width: root.width; height: 24
            Label { width: parent.width * 0.4; height: parent.height; text: parent.modelData.name; elide: Text.ElideRight; font.pixelSize: Theme.smallPx }
            Label { x: parent.width * 0.4 + 8; width: parent.width * 0.6 - 8; height: parent.height; text: (parent.modelData.now || "not installed") + "  →  " + parent.modelData.to; elide: Text.ElideMiddle; color: Theme.fgDim; font.pixelSize: Theme.smallPx }
        }
    }
    Label { visible: (root.plan?.change.length ?? 0) > 12; height: 24; text: "and " + ((root.plan?.change.length ?? 0) - 12) + " more"; color: Theme.fgDim; font.pixelSize: Theme.smallPx }
    Label { visible: (root.plan?.added.length ?? 0) > 0 && root.plan.change.length > 0; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; color: Theme.fgDim; font.pixelSize: Theme.smallPx; text: "Installed since, stays: " + (root.plan?.added ?? []).join(", ") }
    Label { visible: root.alien.length > 0; width: parent.width; wrapMode: Text.Wrap; color: Theme.warn; font.pixelSize: Theme.smallPx; text: "Not from Arch, probably stays as it is: " + root.alien.map(c => c.name).join(", ") }
    Row {
        spacing: 8; topPadding: 4
        Button { visible: (root.plan?.change.length ?? 0) > 0; filled: true; color: Theme.accent; ink: Theme.onAccent; text: "Restore"; onClicked: { System.terminal("updates", "back", root.where); root.closed() } }
        Button { filled: true; text: "Cancel"; onClicked: root.closed() }
    }
}
