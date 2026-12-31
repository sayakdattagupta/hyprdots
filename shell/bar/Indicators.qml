import QtQuick
import Quickshell
import qs.common
import qs.drop

// only there while something listens, watches or records, or is plugged in
Row {
    id: root
    height: Theme.barHeight
    readonly property bool shown: Languages.several || External.list.length > 0 || Countdown.next !== null || Privacy.recording !== null || Privacy.shared || Privacy.cameras.length > 0 || Privacy.mics.length > 0 || Phone.running.length > 0
    function details(item) { Drops.toggle("privacy", item, item.QsWindow.window.screen) }

    BarItem {
        visible: Countdown.next !== null
        glyph: Theme.ic.timer ?? ""; text: Countdown.next ? Countdown.left(Countdown.next) : ""
        active: Drops.name === "timers"
        onClicked: Drops.toggle("timers", this, QsWindow.window.screen)
    }
    BarItem {
        visible: Languages.several
        text: Languages.now
        onClicked: Languages.next()
    }
    BarItem {
        visible: External.phone
        glyph: Theme.ic.phone ?? "PHONE"
        active: Drops.name === "plugged"
        onClicked: Drops.toggle("plugged", this, QsWindow.window.screen)
    }
    BarItem {   // sticks, drives, cards and cameras
        visible: External.drive
        glyph: Theme.ic.usb ?? "USB"
        active: Drops.name === "plugged"
        onClicked: Drops.toggle("plugged", this, QsWindow.window.screen)
    }
    BarItem {   // recording: a click stops it
        visible: Privacy.recording !== null
        glyph: Theme.ic.record ?? "REC"; glyphColor: Theme.urgent
        text: Privacy.clock(); textColor: Theme.urgent
        onClicked: button => { if (button === Qt.LeftButton) Run.script("record", "stop"); else root.details(this) }
    }
    Repeater {   // the phone's camera, microphone or screen
        model: ["record", "camera", "mic"].filter(w => Phone.isOn(w))
        BarItem {
            required property string modelData
            glyph: Theme.ic[modelData] ?? "PHONE"; glyphColor: ({ record: Theme.urgent, camera: Theme.ok, mic: Theme.warn })[modelData]
            text: "Phone"
            active: Drops.name === "privacy"
            onClicked: root.details(this)
        }
    }
    BarItem {
        visible: Privacy.shared
        glyph: Theme.ic.share ?? "SHARE"; glyphColor: Theme.urgent
        active: Drops.name === "privacy"
        onClicked: root.details(this)
    }
    BarItem {
        visible: Privacy.cameras.length > 0
        glyph: Theme.ic.camera ?? "CAM"; glyphColor: Theme.ok
        active: Drops.name === "privacy"
        onClicked: root.details(this)
    }
    BarItem {   // middle click mutes, like the volume
        visible: Privacy.mics.length > 0
        glyph: (Privacy.micMuted ? Theme.ic.mic_off : Theme.ic.mic) ?? "MIC"; glyphColor: Privacy.micMuted ? Theme.muted : Theme.warn
        active: Drops.name === "privacy"
        onClicked: button => { if (button === Qt.MiddleButton) Run.command(["pactl", "set-source-mute", "@DEFAULT_SOURCE@", "toggle"], ""); else root.details(this) }
    }
}
