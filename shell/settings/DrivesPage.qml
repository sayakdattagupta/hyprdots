import QtQuick
import qs.common

// the drives, how full they are and how they feel
Page {
    id: page
    name: "Drives"
    property var s: ({})
    property string error: ""
    property string busy: ""
    onVisibleChanged: if (visible) load()
    Component.onCompleted: if (visible) load()
    function load(): void { Run.job(["storage", "json"], "", (ok, text) => { if (ok) try { s = JSON.parse(text) } catch (e) {} }) }
    Timer { interval: 5000; repeat: true; running: page.visible; onTriggered: page.load() }   // a stick may be plugged in
    Repeater {
        model: page.s.drives ?? []
        Setting {
            id: drive
            required property var modelData
            readonly property var h: modelData.health
            title: modelData.name; words: "drive disk ssd usb partition health temperature eject"
            about: [System.size(modelData.size), h ? "Health " + h.left + "%" : "", h ? h.temperature + "°C" : "", h ? System.size(h.written) + " written" : "", h ? h.hours + " hours in use" : ""].filter(t => t).join("   ")
            tip: h ? "Health counts down from 100% as the cells of the drive wear out" : ""
            Label { visible: !!drive.h && (drive.h.warning || drive.h.errors > 0); height: 28; color: Theme.urgent; text: "The drive reports problems. Back up your files" }
            Button { visible: drive.modelData.removable; filled: true; text: page.busy === drive.modelData.device ? "…" : "Eject"
                     onClicked: { page.busy = drive.modelData.device; page.error = ""; Run.job(["storage", "eject", drive.modelData.device], "", (ok, text) => { page.busy = ""; if (!ok) page.error = text.trim(); page.load() }) } }
            below: [
                Label { visible: drive.modelData.removable && page.error !== ""; text: page.error; color: Theme.urgent; font.pixelSize: Theme.smallPx },
                Column {
                    width: parent.width; spacing: 8
                    Repeater {
                        model: drive.modelData.parts
                        Item {
                            id: part
                            required property var modelData
                            readonly property bool here: modelData.mount !== ""
                            width: parent.width; height: here ? 34 : 24
                            Label { height: 24; text: part.modelData.name; color: part.here ? Theme.fg : Theme.muted }
                            Label { anchors.right: parent.right; height: 24; color: part.here ? Theme.fgDim : Theme.muted; text: part.here ? System.size(part.modelData.free) + " free of " + System.size(part.modelData.size) : System.size(part.modelData.size) }
                            Meter { visible: part.here; y: 26; height: 8; total: part.modelData.size; parts: [{ size: part.modelData.used, color: part.modelData.used / part.modelData.size > 0.9 ? Theme.urgent : Theme.accent }] }
                        }
                    }
                }
            ]
        }
    }
}
