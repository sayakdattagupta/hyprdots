import QtQuick
import qs.common

// a network where everyone has a user name: at work, or eduroam. uuid: a saved one gets a new login
Column {
    id: root
    property string network
    property string uuid: ""
    property alias user: person.text
    property bool sent: false
    signal connected()
    width: parent?.width ?? 0
    spacing: 6; bottomPadding: 6
    function grab() { person.grab() }
    function go() {
        if (Nets.busy || !person.text.trim() || !secret.text) return
        sent = true
        Nets.company({ name: network, uuid, user: person.text.trim(), password: secret.text, method: how.value, inner: inner.value, outer: outer.text.trim(), check: how.value === "pwd" ? "none" : check.value, server: server.text.trim(), file: file.text.trim() })
    }
    Connections { target: Nets; function onBusyChanged() { if (!Nets.busy && root.sent) { root.sent = false; if (!Nets.bad) { secret.text = ""; root.connected() } } } }

    component Line: Item {
        property string text
        default property alias inside: side.data
        width: parent?.width ?? 0; height: 32
        Label { text: parent.text; height: parent.height; color: Theme.fgDim }
        Row { id: side; anchors { right: parent.right; verticalCenter: parent.verticalCenter } }
    }
    component Pickable: Choices { onChosen: v => value = v }

    Field { id: person; width: parent.width; hint: "User name"; onAccepted: secret.grab() }
    Field { id: secret; width: parent.width; hidden: !eye.shown; hint: "Password"; onAccepted: root.go() }
    Line { text: "Certificate"; visible: how.value !== "pwd"; Pickable { id: check; value: "system"; options: [{ value: "system", text: "Automatic" }, { value: "file", text: "File" }, { value: "none", text: "Don't check" }] } }
    Field { id: file; width: parent.width; visible: how.value !== "pwd" && check.value === "file"; hint: "~/Downloads/certificate.pem"; onAccepted: root.go() }
    Field { id: server; width: parent.width; visible: how.value !== "pwd" && check.value !== "none"
            readonly property string guess: (person.text.match(/@([^@\s]+\.[^@\s]+)$/) ?? [])[1] ?? ""
            hint: check.value === "system" && guess ? guess : "Login server, like college.edu"; onAccepted: root.go() }
    Label { visible: how.value !== "pwd" && check.value === "none"; width: parent.width; wrapMode: Text.Wrap; color: Theme.urgent; font.pixelSize: Theme.smallPx; text: "A fake network with the same name could get your password" }
    Column {
        width: parent.width; visible: more.open
        Line { text: "Method"; Pickable { id: how; value: "peap"; options: [{ value: "peap", text: "PEAP" }, { value: "ttls", text: "TTLS" }, { value: "pwd", text: "PWD" }] } }
        Line { text: "Inner login"; visible: how.value === "ttls"; Pickable { id: inner; value: "pap"; options: [{ value: "pap", text: "PAP" }, { value: "mschapv2", text: "MSCHAPv2" }] } }
        Item { width: 1; height: 4 }
        Field { id: outer; width: parent.width; hint: "Anonymous name, optional"; onAccepted: root.go() }
    }
    Row {
        spacing: 8
        Button { filled: true; text: root.sent ? "…" : "Connect"; implicitWidth: 90; enabled: !Nets.busy; onClicked: root.go() }
        Button { id: eye; property bool shown: false; filled: true; text: shown ? "Hide" : "Show"; onClicked: shown = !shown }
        Button { id: more; property bool open: false; filled: true; text: open ? "Less" : "More"; onClicked: open = !open }
        // certificates of your own and rarer things
        Button { filled: true; visible: !root.uuid; text: "Edit connections"; onClicked: { Drops.close(); Run.command(["nm-connection-editor", "--create", "--type=802-11-wireless"], "") } }
    }
}
