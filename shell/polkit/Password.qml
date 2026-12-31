import QtQuick
import Quickshell.Services.Polkit
import Quickshell.Wayland
import qs.common

// asks for your password when a program wants to do something as root
Overlay {
    id: root
    readonly property var flow: agent.flow
    WlrLayershell.namespace: "hyprdots-password"
    boxWidth: 460
    closeOutside: false
    onDismissed: { if (flow && !flow.isCompleted) flow.cancelAuthenticationRequest() }

    PolkitAgent {
        id: agent
        onIsActiveChanged: {
            field.text = ""
            if (isActive) { root.show(); field.forceActiveFocus() } else root.hide()
        }
    }
    Connections {
        target: root.flow
        ignoreUnknownSignals: true
        function onAuthenticationFailed() { field.text = ""; field.forceActiveFocus() }
        function onIsResponseRequiredChanged() { if (root.flow?.isResponseRequired) field.forceActiveFocus() }
    }

    Column {
        width: parent.width
        spacing: 12
        Label { width: parent.width; text: root.flow?.message ?? ""; wrapMode: Text.Wrap }
        Label { width: parent.width; text: root.flow?.actionId ?? ""; color: Theme.muted; elide: Text.ElideMiddle; font.pixelSize: Theme.fontPx - 3 }
        Rectangle {
            width: parent.width; height: 42
            color: Theme.alpha(Theme.overlay, 0.45); radius: Theme.radiusSmall
            TextInput {
                id: field
                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                verticalAlignment: TextInput.AlignVCenter
                enabled: root.flow?.isResponseRequired ?? false
                echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                passwordCharacter: "•"
                color: Theme.fg; font.family: Theme.font; font.pixelSize: Theme.fontPx
                clip: true; focus: true
                onAccepted: { const answer = text; text = ""; root.flow?.submit(answer) }
                Keys.onEscapePressed: root.hide()
                Label { visible: field.text === ""; text: field.enabled ? (root.flow?.inputPrompt ?? "Password").replace(/:\s*$/, "") : "Checking…"; color: Theme.muted; height: parent.height }
            }
        }
        Label {
            width: parent.width; visible: text !== ""; wrapMode: Text.Wrap
            text: root.flow?.supplementaryMessage || (root.flow?.failed ? "That did not work, try again" : "")
            color: root.flow?.supplementaryIsError || root.flow?.failed ? Theme.urgent : Theme.fgDim
        }
    }
}
