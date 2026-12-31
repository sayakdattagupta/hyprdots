import QtQuick
import qs.common
import qs.notifications

Page {
    id: page
    name: "Do not disturb"
    Setting { title: "Do not disturb now"; tip: "Important ones, like a nearly empty battery, still show up"; words: "quiet silent mute"; Toggle { on: Notices.still; onToggled: on => Notices.setStill(on) } }
    Setting {
        title: "Quiet hours"; tip: "Do not disturb goes on and off by itself"; words: "schedule night time do not disturb"
        component Hour: Field {
            property string key
            width: 72; implicitHeight: 28; text: Notices[key]
            validator: RegularExpressionValidator { regularExpression: /([01]?\d|2[0-3]):[0-5]\d/ }
            onAccepted: t => Notices[key] = t.padStart(5, "0")
            input.onEditingFinished: { if (input.acceptableInput) Notices[key] = text.padStart(5, "0") }
        }
        Hour { visible: Notices.timed; key: "from" }
        Label { visible: Notices.timed; height: 28; text: "to"; color: Theme.fgDim }
        Hour { visible: Notices.timed; key: "to" }
        Toggle { anchors.verticalCenter: parent.verticalCenter; on: Notices.timed; onToggled: on => Notices.timed = on }
    }
    Setting {
        title: "Programs"; tip: "They show up here once they have sent something"; words: "mute app block allow notifications"
        below: [
            Column {
                width: parent.width
                Repeater {
                    model: [...new Set([...Notices.seen, ...Object.keys(Notices.rules)])].sort()
                    Item {
                        id: line
                        required property string modelData
                        width: parent.width; height: 34
                        Label { width: parent.width - choice.width - 10; height: parent.height; elide: Text.ElideRight; text: line.modelData; textFormat: Text.PlainText }
                        Choices { id: choice; anchors { right: parent.right; verticalCenter: parent.verticalCenter } options: [{ value: "show", text: "Show" }, { value: "list", text: "List only" }, { value: "off", text: "Off" }]
                                  value: Notices.rules[line.modelData] ?? "show"; onChosen: v => Notices.rule(line.modelData, v) }
                    }
                }
            },
            Label { visible: !Notices.seen.length && !Object.keys(Notices.rules).length; height: 28; text: "Nothing yet"; color: Theme.muted }
        ]
    }
}
