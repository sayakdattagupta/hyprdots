import QtQuick
import qs.common

// lists of package versions to go back to
Page {
    id: page
    name: "Restore points"
    property var points: []
    property string where: ""
    property string sure: ""
    onVisibleChanged: if (visible) load(); else { where = ""; sure = "" }
    Component.onCompleted: if (visible) load()
    function load(): void { Run.job(["updates", "history"], "", (ok, text) => { if (ok) try { points = JSON.parse(text).points } catch (e) {} }) }
    function save(): void { Run.job(["updates", "save", title.text], "", ok => { if (ok) title.text = ""; load() }) }
    Setting {
        title: "New restore point"; words: "create save system restore snapshot rollback"
        tip: "Remembers the version of every package. Your files and settings are not part of it. One is made by itself before each update from here"
        Field { id: title; width: 220; implicitHeight: 30; hint: "Name"; onAccepted: page.save() }
        Button { filled: true; text: "Create"; onClicked: page.save() }
    }
    Repeater {
        model: page.points
        Setting {
            id: point
            required property var modelData
            readonly property string here: "point:" + modelData.id
            title: modelData.name; words: "restore point go back"
            about: System.day(modelData.time) + ", " + modelData.packages + " packages"
            Button { visible: page.where !== point.here; filled: true; text: "Restore"; onClicked: page.where = point.here }
            Button { filled: true; text: page.sure === point.here ? "Really?" : "Delete"; ink: page.sure === point.here ? Theme.urgent : Theme.fg
                     onClicked: if (page.sure !== point.here) page.sure = point.here; else Run.job(["updates", "delete", point.modelData.id], "", () => page.load()) }
            below: Loader { active: page.where === point.here; visible: active; width: parent.width; sourceComponent: PlanCard { where: point.here; onClosed: page.where = "" } }
        }
    }
}
