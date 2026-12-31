import QtQuick
import qs.common

// what is waiting, and holding packages back
Page {
    id: page
    name: "Updates"
    readonly property var u: System.updates
    onVisibleChanged: if (visible) System.load()
    Component.onCompleted: if (visible) System.load()
    Timer { interval: 4000; repeat: true; running: page.visible; onTriggered: System.load() }   // the terminal does not tell when it is through
    function hold(name: string, on: bool): void { Run.job(["updates", on ? "hold" : "unhold", name], "", () => System.load()) }
    readonly property real download: (u.updates ?? []).reduce((n, p) => n + p.size, 0)

    Setting {
        title: System.waiting ? System.waiting + (System.waiting === 1 ? " update" : " updates") : page.u.checked ? "Up to date" : "Updates"; words: "update upgrade pacman packages install new"
        about: System.error || (page.u.checked ? "Checked " + System.day(page.u.checked).toLowerCase().replace(/^(\d)/, "on $1") + (page.download ? ", " + System.size(page.download) + " to download" : "") : "")
        Button { filled: true; enabled: !System.checking; text: System.checking ? "Checking…" : "Check"; onClicked: System.check() }
        Button { visible: System.waiting > 0; filled: true; color: Theme.accent; ink: Theme.onAccent; text: "Update"; onClicked: System.terminal("updates", "run") }
        below: Column {
            width: parent.width; visible: System.waiting > 0; height: visible ? implicitHeight : 0
            Repeater {
                model: page.u.updates ?? []
                Item {
                    id: line
                    required property var modelData
                    width: parent.width; height: 28
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.NoButton }
                    Label { width: parent.width * 0.4; height: parent.height; text: line.modelData.name; elide: Text.ElideRight }
                    Label { x: parent.width * 0.4 + 8; width: parent.width * 0.6 - 70; height: parent.height; text: line.modelData.old + "  →  " + line.modelData.new; elide: Text.ElideMiddle; color: Theme.fgDim }
                    Button { anchors.right: parent.right; text: "Hold"; ink: Theme.fgDim; opacity: area.containsMouse || hovered ? 1 : 0; onClicked: page.hold(line.modelData.name, true) }
                }
            }
        }
    }
    Setting {
        title: "Paused"; words: "updates stop resume after going back"; available: (page.u.paused ?? 0) > 0
        about: "Since going back on " + Qt.formatDate(new Date((page.u.paused ?? 0) * 1000), "d MMMM"); tip: "An update brings all the new versions back, so it asks before it starts"
        Button { filled: true; text: "Resume"; onClicked: Run.job(["updates", "pause", "off"], "", () => System.load()) }
    }
    Setting {
        title: "Arch news"; words: "announcement manual intervention"; available: (page.u.news ?? []).length > 0
        tip: "Published since your last update. Now and then one asks you to do something by hand"
        below: Column {
            width: parent.width
            Repeater {
                model: page.u.news ?? []
                Item {
                    id: item
                    required property var modelData
                    width: parent.width; height: 30
                    Rectangle { anchors { fill: parent; leftMargin: -6; rightMargin: -6 } color: Theme.hover; visible: over.containsMouse }
                    Label { width: parent.width - 80; height: parent.height; text: item.modelData.title; elide: Text.ElideRight }
                    Label { anchors.right: parent.right; height: parent.height; text: Qt.formatDate(new Date(item.modelData.time * 1000), "d MMM"); color: Theme.fgDim }
                    MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Run.command(["xdg-open", item.modelData.link], "") }
                }
            }
        }
    }
    Setting {
        title: "On hold"; words: "ignore held packages keep version"; available: (page.u.held ?? []).length > 0
        tip: "These keep their version when you update from here"
        below: Column {
            width: parent.width
            Repeater {
                model: page.u.held ?? []
                Item {
                    id: held
                    required property var modelData
                    width: parent.width; height: 34
                    Label { width: parent.width * 0.4; height: parent.height; text: held.modelData.name; elide: Text.ElideRight }
                    Label { x: parent.width * 0.4 + 8; width: parent.width * 0.6 - 100; height: parent.height; color: Theme.fgDim; elide: Text.ElideMiddle; text: held.modelData.version + (held.modelData.new ? "  (" + held.modelData.new + " available)" : "") }
                    Button { anchors { right: parent.right; verticalCenter: parent.verticalCenter } filled: true; text: "Release"; onClicked: page.hold(held.modelData.name, false) }
                }
            }
        }
    }
    Setting {
        title: "Config files to compare"; words: "pacnew merge etc"; available: (page.u.merge ?? []).length > 0
        tip: "An update brought a new version of a config file that was changed on this laptop. The new one is next to yours, with .pacnew at the end"
        below: Column { width: parent.width; Repeater { model: page.u.merge ?? []; Label { required property string modelData; width: parent.width; height: 24; text: modelData; elide: Text.ElideMiddle; color: Theme.fgDim } } }
    }
    Setting {
        title: "Check daily"; words: "automatic look for updates"; tip: "Only looks. Nothing is installed by itself"
        Toggle { on: page.u.daily ?? true; onToggled: on => Run.job(["updates", "daily", on ? "on" : "off"], "", () => System.load()) }
    }
}
