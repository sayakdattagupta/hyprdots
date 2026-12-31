import QtQuick
import qs.common
import qs.drop

// an Android phone on the cable. Its files are under "Connected" as well
Page {
    id: page
    name: "Phone"
    readonly property bool there: Phone.phone !== null
    readonly property bool allowed: Phone.debug && Phone.known !== null
    property bool counted: false
    property bool listing: false
    function count(on: bool): void { if (on !== counted) { counted = on; Phone.viewers += on ? 1 : -1; if (on) External.load(); else listing = false } }
    onVisibleChanged: count(visible)
    Component.onCompleted: count(visible)
    Component.onDestruction: count(false)

    Setting {
        title: Phone.phone?.name ?? "No phone plugged in"; words: "android phone mobile usb cable files photos import screen mirror"
        about: !page.there ? "" : [Phone.known?.android ? "Android " + Phone.known.android : "", typeof Phone.known?.battery === "number" ? Phone.known.battery + "% when last connected" : ""].filter(t => t).join(", ")
        Button { visible: External.phone; filled: true; enabled: !External.busy; text: "Files"; onClicked: { const d = External.list.find(d => d.kind === "phone" && d.parts.length); if (d) External.open(d.parts[0].id, () => {}) } }
        below: [
            PhoneControls { visible: page.there; onPicked: what => Phone.act(what) },
            Label { visible: text !== ""; width: parent.width; wrapMode: Text.Wrap; text: Phone.error || Phone.status || (External.bad ? External.status : ""); color: Phone.error || External.bad ? Theme.urgent : Theme.fgDim },
            Label { visible: page.there && !Phone.s.tools; width: parent.width; wrapMode: Text.Wrap; text: "Needs two packages:  sudo pacman -S scrcpy android-tools"; color: Theme.fgDim }
        ]
    }
    Setting {
        title: "USB debugging"; words: "developer options allow adb authorise"; available: page.there
        tip: "Needed for the screen, camera, microphone, sound and apps. It lets a computer you allow control the phone, so only allow your own, and switch it off when you do not need it"
        about: !Phone.debug ? "Off. The phone's screen, camera, sound and apps need it" : page.allowed ? "On" : "On, not allowed for this laptop yet"
        Button { visible: Phone.debug && !page.allowed; filled: true; color: Theme.accent; ink: Theme.onAccent; enabled: !Phone.busy; text: Phone.busy === "connect" ? "…" : "Connect"; onClicked: Phone.connect() }
        below: [
            Column {
                visible: !Phone.debug; width: parent.width
                Repeater {
                    model: ["1  On the phone, open Settings, About phone", "2  Tap “Build number” seven times", "3  Go back, open Developer options (often under System)", "4  Switch on USB debugging"]
                    Label { required property string modelData; width: parent.width; height: 28; text: modelData; color: Theme.fgDim }
                }
            },
            Label { visible: Phone.debug && (Phone.known?.picky ?? false); width: parent.width; wrapMode: Text.Wrap; color: Theme.fgDim; text: "For mouse and keyboard, this phone also needs “USB debugging (Security settings)”" }
        ]
    }
    Setting {
        title: "Open an app"; words: "phone android app window"; available: Phone.debug
        tip: "In a window of its own, the phone can show something else meanwhile"
        Button { filled: true; enabled: !Phone.busy; text: Phone.busy === "apps" || Phone.busy === "app" ? "…" : page.listing ? "Close" : "Choose"; onClicked: { page.listing = !page.listing; if (page.listing && !Phone.apps.length) Phone.list() } }
        below: Loader { width: parent.width; active: page.listing && Phone.apps.length > 0; visible: active
                        sourceComponent: FindList { width: parent?.width ?? 0; items: Phone.apps.map(a => ({ value: a.id, text: a.name })); onChosen: v => { page.listing = false; Phone.open(v) } } }
    }
    Setting {
        title: "Webcam mode"; words: "phone camera webcam video call usb uvc"; available: Phone.debug && (Phone.known?.webcam ?? false)
        tip: "Programs see the phone as a normal webcam. Its files and everything else pause meanwhile"
        Toggle { on: Phone.phone?.webcam ?? false; enabled: !Phone.busy; onToggled: on => Phone.webcam(on) }
    }
    Setting { title: "Picture quality"; tip: "For the phone screen"; words: "phone screen resolution size"; available: Phone.debug
              Choices { options: [{ value: "1024", text: "Low" }, { value: "1600", text: "Normal" }, { value: "0", text: "Full" }]; value: Phone.set.size; onChosen: v => Phone.choose("size", v) } }
    Setting { title: "Turn the phone's screen off meanwhile"; tip: "It goes on working and saves battery. Alt+Shift+O turns it on again"; words: "dark display"; available: Phone.debug
              Toggle { on: Phone.set.dark === "on"; onToggled: on => Phone.choose("dark", on ? "on" : "off") } }
    Setting { title: "Sound with the screen"; tip: "The phone is silent meanwhile"; words: "audio"; available: Phone.debug
              Toggle { on: Phone.set.sound === "on"; onToggled: on => Phone.choose("sound", on ? "on" : "off") } }
    Setting { title: "Front or back camera"; words: "phone selfie lens"; available: Phone.debug
              Choices { options: [{ value: "back", text: "Back" }, { value: "front", text: "Front" }]; value: Phone.set.facing; onChosen: v => Phone.choose("facing", v) } }
    Setting { title: "Camera resolution"; words: "phone hd 4k"; available: Phone.debug
              Choices { options: [{ value: "1280", text: "720p" }, { value: "1920", text: "1080p" }, { value: "3840", text: "4K" }]; value: Phone.set.camera; onChosen: v => Phone.choose("camera", v) } }
}
