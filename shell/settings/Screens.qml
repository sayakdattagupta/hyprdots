import QtQuick
import qs.common

// screens that are plugged in. Each one is remembered by its name
Column {
    id: root
    property var list: []
    property string error: ""
    width: parent?.width ?? 0
    spacing: 10
    visible: list.length > 0
    function load() { Run.job(["screens", "json"], "", (ok, text) => { try { list = JSON.parse(text) } catch (e) {} }) }
    function set(desc, key, value) { Run.job(["screens", "set", desc, key, value], "", (ok, text) => { error = ok ? "" : text; again.restart() }) }
    Component.onCompleted: load()
    Timer { id: again; interval: 700; onTriggered: root.load() }
    Repeater {
        model: root.list
        Setting {
            id: one
            required property var modelData
            readonly property var saved: modelData.saved
            title: modelData.desc
            about: modelData.name + (modelData.disabled ? ", off" : ", " + modelData.size + " at " + modelData.rate + " Hz") + ". Remembered for this screen"
            words: "external monitor display hdmi mirror second position"
            component Line: Item {
                property string text
                default property alias data2: side.data
                width: parent?.width ?? 0; height: 28
                Label { text: parent.text; color: Theme.fgDim; height: parent.height }
                Row { id: side; anchors.right: parent.right; spacing: 8 }
            }
            below: [
                Line { text: "Where"; Choices { options: [["left", "Left"], ["right", "Right"], ["up", "Above"], ["down", "Below"], ["mirror", "Same picture"], ["off", "Off"]].map(o => ({ value: o[0], text: o[1] }))
                                                value: one.saved.place ?? "right"; onChosen: v => root.set(one.modelData.desc, "place", v) } },
                Line { text: "Picture"; Choices { options: [["preferred", "Its own"], ["highres", "Sharpest"], ["highrr", "Fastest"]].map(o => ({ value: o[0], text: o[1] }))
                                                  value: one.saved.mode ?? "preferred"; onChosen: v => root.set(one.modelData.desc, "mode", v) } },
                Line { text: "Scale"
                       Choices { options: ["auto", "1", "1.25", "1.5", "2"].map(o => ({ value: o, text: o === "auto" ? "Auto" : o })); value: one.saved.scale ?? "auto"; onChosen: v => root.set(one.modelData.desc, "scale", v) }
                       Field { width: 62; implicitHeight: 28; hint: "1.6"; onAccepted: t => { if (t) root.set(one.modelData.desc, "scale", t.replace(",", ".")); text = "" } } },
                Label { visible: root.error !== ""; text: root.error; color: Theme.urgent }
            ]
        }
    }
}
