import QtQuick
import qs.common

// every key, as Hyprland has it bound right now
Page {
    id: page
    name: "Keybinds"
    property var groups: []
    // "alt+w": exactly these keys together
    readonly property var combo: { const parts = query.toLowerCase().split("+").map(q => q.trim()).filter(q => q); return query.includes("+") && parts.length ? parts : null }
    Component.onCompleted: Run.job(["keys", "json"], "", (ok, text) => { try { groups = JSON.parse(text) } catch (e) {} })

    component Key: Rectangle {
        property string text
        readonly property bool plain: text === "…"
        width: Math.max(26, label.implicitWidth + 14); height: 24
        radius: Theme.radiusSmall
        color: plain ? "transparent" : Theme.alpha(Theme.overlay, 0.55)
        border { width: plain ? 0 : 1; color: Theme.overlay }
        Label { id: label; anchors.centerIn: parent; text: parent.text; font.pixelSize: Theme.smallPx }
    }
    Repeater {
        model: page.groups
        Rectangle {
            id: card
            required property var modelData
            // what Page looks for when it searches
            readonly property string title: modelData.name
            readonly property bool available: true
            readonly property var rows: modelData.rows.filter(r => page.combo ? r.keys.some(k => page.combo.every(q => k.some(x => x.toLowerCase() === q)))
                                                            : page.matches(modelData.name + " " + r.about + " " + r.keys.map(k => k.join(" ")).join(" ")))
            readonly property bool found: rows.length > 0
            visible: found
            width: page.width; height: body.height + 22
            color: Theme.card; radius: Theme.radiusSmall
            Column {
                id: body
                x: Theme.thin ? 14 : 0; y: 11; width: parent.width - 2 * x
                Label { text: card.modelData.name; color: Theme.fgDim; font.bold: true; height: 30 }
                Repeater {
                    model: card.rows
                    Item {
                        id: line
                        required property var modelData
                        width: body.width; height: 32
                        Label { height: parent.height; width: parent.width - keys.width - 16; text: line.modelData.about; elide: Text.ElideRight }
                        Row {
                            id: keys
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                            spacing: 14
                            Repeater {
                                model: line.modelData.keys
                                Row {
                                    id: combo
                                    required property var modelData
                                    spacing: 4
                                    Repeater { model: combo.modelData; Key { required property var modelData; text: modelData } }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
