import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common

// the window below the bar that holds the open dropdown. The rest of the screen, not the bar, closes it
PanelWindow {
    id: root
    readonly property string name: Drops.name
    property string last: ""
    onNameChanged: if (name) last = name
    screen: Drops.screen ?? Quickshell.screens[0]
    visible: name !== "" || !box.gone
    color: "transparent"
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0
    WlrLayershell.namespace: "hyprdots-drop"
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: name ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: Drops.close() }
    Panel {
        id: box
        shown: root.name !== ""
        from: Theme.barBottom ? 1 : -1
        pad: 16
        width: (content.item?.width ?? 300) + 2 * inset
        height: Math.min(parent.height - 2 * Theme.gap, (content.item?.implicitHeight ?? 0) + 2 * inset + (help.visible ? help.height + 10 : 0))
        x: Math.round(Math.max(Theme.gap, Math.min(parent.width - width - Theme.gap, Drops.at - width / 2)))
        y: Theme.barBottom ? parent.height - height - Theme.gap : Theme.gap
        Binding { target: Drops; property: "left"; value: box.x }
        Binding { target: Drops; property: "right"; value: box.x + box.width }
        Behavior on height { enabled: box.opacity === 1; NumberAnimation { duration: Theme.fade; easing.type: Easing.OutCubic } }

        KeyHelp {
            id: help
            strip: true; anchors.bottom: parent.bottom
            keys: ({ sound: [[["M"], "Mute"], [["Shift", "→"], "Bigger steps"]], quick: [[["Shift", "→"], "Bigger steps"]], notes: [[["Delete"], "Remove"]],
                     month: [[["N"], "Add event"], [["T"], "Today"], [["PgDn"], "Next month"]] })[root.last] ?? []
        }
        Steer {
            id: keys
            anchors { fill: parent; bottomMargin: help.visible ? help.height + 10 : 0 } focus: true; out: 0
            onClosed: Drops.goBack()
            onAfter: event => { if (content.item?.typed?.(event, at)) event.accepted = true }
            Flickable {
                anchors { fill: parent; leftMargin: -10; rightMargin: -10 }   // room for the highlight of list entries
                contentHeight: content.height
                boundsBehavior: Flickable.StopAtBounds
                interactive: contentHeight > height + 1
                clip: true
                Loader {
                    id: content
                    x: 10
                    active: root.visible
                    source: ({ sound: "Sound.qml", wifi: "Wifi.qml", bluetooth: "Buds.qml", quick: "Quick.qml", privacy: "PrivacyList.qml", notes: "Notes.qml", month: "Month.qml", hidden: "Hidden.qml", timers: "TimerList.qml", plugged: "PluggedList.qml" })[root.last] ?? ""
                    // opened with the keyboard: show at once where it begins
                    onLoaded: { keys.forceActiveFocus(); keys.on = false; keys.at = item.start ?? null; if (Drops.back) begin.restart() }
                    Timer { id: begin; interval: 60; onTriggered: if (!keys.on && !keys.writing) keys.pick(keys.at ?? keys.first(), true) }
                }
            }
        }
    }
}
