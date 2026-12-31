import QtQuick
import qs.common

// every change pacman made, from its log. Any of them can be taken back
Page {
    id: page
    name: "Past updates"
    property var list: []
    property string open: ""
    property string where: ""          // the plan that is shown
    property int few: 15
    onVisibleChanged: if (visible) load(); else { open = ""; where = "" }
    Component.onCompleted: if (visible) load()
    function load(): void { Run.job(["updates", "history"], "", (ok, text) => { if (ok) try { const l = JSON.parse(text).transactions; if (JSON.stringify(l) !== JSON.stringify(list)) list = l } catch (e) {} }) }
    Timer { interval: 5000; repeat: true; running: page.visible; onTriggered: page.load() }
    Repeater {
        model: page.list.slice(0, page.few)
        Setting {
            id: entry
            required property var modelData
            readonly property bool opened: page.open === modelData.id
            readonly property bool old: modelData.changes.some(c => c[0] === "upgraded" || c[0] === "removed")
            title: System.day(modelData.time); words: "update history undo roll back downgrade " + modelData.changes.slice(0, 40).map(c => c[1]).join(" ")
            about: modelData.text
            Button { filled: true; text: entry.opened ? "Close" : "Details"; onClicked: { page.where = ""; page.open = entry.opened ? "" : entry.modelData.id } }
            below: Column {
                width: parent.width; visible: entry.opened; height: visible ? implicitHeight : 0
                Repeater {
                    model: entry.opened && page.where === "" ? entry.modelData.changes.slice(0, 80) : []
                    Item {
                        id: change
                        required property var modelData
                        readonly property string only: "only:" + entry.modelData.id + ":" + modelData[1]
                        width: parent.width; height: 24
                        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
                        Label { width: parent.width * 0.38; height: parent.height; text: change.modelData[1]; elide: Text.ElideRight }
                        Label { x: parent.width * 0.38 + 8; width: parent.width * 0.62 - 90; height: parent.height; elide: Text.ElideMiddle; color: Theme.fgDim
                                text: ({ upgraded: change.modelData[2] + "  →  " + change.modelData[3], downgraded: change.modelData[2] + "  →  " + change.modelData[3], installed: change.modelData[3] + "  installed", removed: change.modelData[2] + "  removed" })[change.modelData[0]] }
                        Button { anchors.right: parent.right; visible: change.modelData[0] === "upgraded"; text: "Undo"; ink: Theme.fgDim; opacity: area.containsMouse || hovered ? 1 : 0; onClicked: page.where = change.only }
                    }
                }
                Row {
                    visible: page.where === ""; spacing: 8; topPadding: 8
                    Button { filled: true; text: "Restore to before this"; onClicked: page.where = "before:" + entry.modelData.id }
                    Button { visible: entry.old && entry.modelData.id !== page.list[0]?.id; filled: true; text: "Undo only this"; onClicked: page.where = "only:" + entry.modelData.id }
                }
                Loader { active: entry.opened && page.where !== ""; visible: active; width: parent.width; sourceComponent: PlanCard { where: page.where; onClosed: page.where = "" } }
            }
        }
    }
    Button { visible: !page.query && page.list.length > page.few; width: parent.width; filled: true; text: "Show more"; onClicked: page.few += 30 }
}
