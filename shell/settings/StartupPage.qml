import QtQuick
import Quickshell
import qs.common

// what starts when you log in
Page {
    id: page
    name: "Startup"
    property var list: []
    property bool adding: false
    property bool ready: false
    property string error: ""
    onVisibleChanged: if (visible) load(); else adding = false
    Component.onCompleted: if (visible) load()
    function load(): void { Run.job(["startup", "json"], "", (ok, text) => { if (ok) try { list = JSON.parse(text); ready = true } catch (e) {} }) }
    function run(words: var): void { error = ""; Run.job(["startup", ...words], "", (ok, text) => { if (!ok) error = text.trim(); load() }) }
    readonly property var programs: DesktopEntries.applications.values.filter(a => !a.noDisplay).map(a => ({ value: a.id.replace(/\.desktop$/, "") + ".desktop", text: a.name })).sort((a, b) => a.text.toLowerCase() < b.text.toLowerCase() ? -1 : a.text.toLowerCase() > b.text.toLowerCase() ? 1 : a.value < b.value ? -1 : 1)
    Setting {
        title: "Start at login"; words: "autostart startup programs boot"
        Button { filled: true; text: page.adding ? "Close" : "Add"; onClicked: page.adding = !page.adding }
        below: [
            Loader { width: parent.width; active: page.adding; visible: active; sourceComponent: FindList { items: page.programs.filter(p => !page.list.some(l => l.id === p.value)); onChosen: v => { const p = page; p.adding = false; p.run(["add", v]) } } },
            Column {
                width: parent.width
                Repeater {
                    model: page.list
                    Item {
                        id: line
                        required property var modelData
                        width: parent.width; height: 36
                        Label { width: parent.width - side.width - 10; height: parent.height; elide: Text.ElideRight; text: line.modelData.name; textFormat: Text.PlainText }
                        Row {
                            id: side
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            Button { filled: true; visible: line.modelData.own; text: "Remove"; onClicked: page.run(["remove", line.modelData.id]) }
                            Toggle { visible: !line.modelData.own; on: line.modelData.on; onToggled: on => page.run([on ? "on" : "off", line.modelData.id]) }
                        }
                    }
                }
            },
            Label { visible: page.ready && !page.list.length && !page.adding; height: 28; text: "Nothing yet"; color: Theme.muted },
            Label { visible: page.error !== ""; width: parent.width; wrapMode: Text.Wrap; text: page.error; color: Theme.urgent; font.pixelSize: Theme.smallPx }
        ]
    }
}
