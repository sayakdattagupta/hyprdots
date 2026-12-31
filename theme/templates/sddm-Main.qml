import QtQuick

// the login screen, made to look like the lock screen: clock, name, password. The rest is small and at the edges
Rectangle {
    id: root
    width: 1280; height: 800
    color: config.bg

    readonly property real scale: parseFloat(config.scale) || 1
    function px(v: real): int { return Math.round(v * scale) }
    readonly property int fontPx: Math.round((parseFloat(config.fontSize) || 12) * 96 / 72 * scale)
    readonly property int smallPx: fontPx - px(3)
    readonly property int radius: px(parseFloat(config.radius) || 0)
    readonly property int line: Math.max(1, px(Math.min(2, parseFloat(config.border) || 1)))
    readonly property color dim: Qt.alpha(config.overlay, 0.45)

    property int user: Math.max(0, userModel.lastIndex)
    property int session: Math.max(0, sessionModel.lastIndex)
    property string error: ""
    property bool busy: false
    readonly property var person: people.count > 0 ? people.itemAt(user) : null
    readonly property bool typed: !person          // nobody is known, so the name has to be written

    function login(): void {
        const name = typed ? nameField.text : person.name
        if (!name) return nameField.grab()
        if (!passwordField.text) return
        error = ""; busy = true
        sddm.login(name, passwordField.text, session)
    }
    function other(by: int): void { if (people.count > 1) { user = (user + by + people.count) % people.count; passwordField.text = ""; error = ""; passwordField.grab() } }
    Connections {
        target: sddm
        function onLoginFailed(): void { root.busy = false; root.error = "Wrong password"; passwordField.text = ""; passwordField.grab(); calm.restart() }
        function onInformationMessage(message: string): void { root.error = message }
    }
    Timer { running: root.busy; interval: 20000; onTriggered: { root.busy = false; passwordField.grab() } }      // no answer at all
    Timer { id: calm; interval: 4000; onTriggered: root.error = "" }
    Repeater { id: people; model: userModel; Item { required property string name; required property string realName } }
    Repeater { id: sessions; model: sessionModel; Item { required property string name } }

    component Label: Text { color: config.fg; font.family: config.font; font.pixelSize: root.fontPx; textFormat: Text.PlainText }
    component Field: Rectangle {
        id: field
        property alias text: input.text
        property alias hidden: input.hidden
        property alias input: input
        property string hint
        property color edge: config.accent
        signal accepted()
        function grab(): void { input.forceActiveFocus() }
        width: root.px(320); height: root.px(48)
        color: Qt.alpha(config.surface, 0.8); radius: root.radius
        border { width: root.line; color: edge }
        TextInput {
            id: input
            property bool hidden: false
            anchors { fill: parent; leftMargin: root.px(16); rightMargin: root.px(16) }
            verticalAlignment: TextInput.AlignVCenter; horizontalAlignment: TextInput.AlignHCenter
            color: config.fg; selectionColor: config.accent; selectedTextColor: config.onAccent
            font { family: config.font; pixelSize: root.fontPx; letterSpacing: hidden && text ? root.px(4) : 0 }
            echoMode: hidden ? TextInput.Password : TextInput.Normal; passwordCharacter: "•"
            clip: true; enabled: !root.busy
            cursorDelegate: Rectangle { width: root.line; color: config.accent; visible: input.activeFocus && input.text !== "" }
            onAccepted: field.accepted()
        }
        Label { anchors.fill: input; verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter; text: field.hint; color: config.muted; visible: input.text === "" }
    }
    // quiet text that lights up. With the keyboard: Tab leads there, Enter presses
    component Quiet: Item {
        id: quiet
        property string text
        property bool on: false
        property bool begin: false      // on the left instead of in the middle
        signal clicked()
        readonly property bool hot: area.containsMouse || activeFocus
        implicitWidth: label.implicitWidth + root.px(24); implicitHeight: root.px(34)
        activeFocusOnTab: true
        Rectangle { anchors.fill: parent; radius: root.radius; color: quiet.on ? config.accent : root.dim; opacity: quiet.hot || quiet.on ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 80 } } }
        Rectangle { anchors.fill: parent; radius: root.radius; color: "transparent"; visible: quiet.activeFocus; border { width: root.line; color: config.accent } }
        Label { id: label; x: quiet.begin ? root.px(12) : (parent.width - width) / 2; anchors.verticalCenter: parent.verticalCenter; text: quiet.text; color: quiet.on ? config.onAccent : quiet.hot ? config.fg : config.fgDim }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: quiet.clicked() }
        Keys.onReturnPressed: clicked()
        Keys.onEnterPressed: clicked()
        Keys.onSpacePressed: clicked()
    }

    Item {
        id: all
        anchors.fill: parent
        opacity: 0
        NumberAnimation on opacity { to: 1; duration: 160; easing.type: Easing.OutCubic }
        Image { anchors.fill: parent; source: config.background ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: false }
        MouseArea { anchors.fill: parent; onClicked: { choice.open = false; passwordField.grab() } }

        Label {
            id: clock
            anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: -root.px(160) }
            color: config.accent; font.pixelSize: Math.round((parseFloat(config.clockSize) || 76) * 96 / 72 * root.scale)
        }
        Label { id: date; anchors { horizontalCenter: parent.horizontalCenter; top: clock.bottom; topMargin: root.px(4) } color: config.fgDim }
        Timer {
            interval: 1000; running: true; repeat: true; triggeredOnStart: true
            onTriggered: { const now = new Date(); clock.text = Qt.formatTime(now, "{{qt_time}}"); date.text = Qt.formatDate(now, "dddd d MMMM") }
        }

        Column {
            anchors { horizontalCenter: parent.horizontalCenter; top: date.bottom; topMargin: root.px(56) }
            spacing: root.px(12)
            Row {
                visible: !root.typed; anchors.horizontalCenter: parent.horizontalCenter
                Quiet { visible: people.count > 1; text: "‹"; onClicked: root.other(-1) }
                Label { height: root.px(34); verticalAlignment: Text.AlignVCenter; text: root.person?.realName || root.person?.name || ""; leftPadding: root.px(12); rightPadding: root.px(12) }
                Quiet { visible: people.count > 1; text: "›"; onClicked: root.other(1) }
            }
            Field { id: nameField; visible: root.typed; hint: "name"; edge: input.activeFocus ? config.accent : config.muted; onAccepted: passwordField.grab(); KeyNavigation.tab: passwordField.input }
            Field { id: passwordField; hidden: true; hint: root.busy ? "…" : "password"; opacity: root.busy ? 0.6 : 1; edge: root.error ? config.urgent : input.activeFocus ? config.accent : config.muted; onAccepted: root.login() }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter; height: root.px(24); font.pixelSize: root.smallPx
                text: root.error || (keyboard.capsLock ? "Caps Lock is on" : ""); color: root.error ? config.urgent : config.warn
            }
        }

        // --- the desktop to start, bottom left
        Column {
            id: choice
            property bool open: false
            anchors { left: parent.left; bottom: parent.bottom; margins: root.px(16) }
            spacing: root.px(2)
            Column {
                visible: choice.open; spacing: root.px(2)
                Repeater {
                    model: choice.open ? sessions.count : 0
                    Quiet { required property int index; begin: true; width: Math.max(root.px(200), implicitWidth); text: sessions.itemAt(index)?.name ?? ""; on: index === root.session; onClicked: { root.session = index; choice.open = false; passwordField.grab() } }
                }
            }
            Quiet {
                id: chosen
                text: (sessions.count > 0 ? sessions.itemAt(root.session)?.name ?? "" : "") + (sessions.count > 1 ? choice.open ? "  ▾" : "  ▴" : "")
                onClicked: if (sessions.count > 1) choice.open = !choice.open
                // without opening the list
                Keys.onUpPressed: root.session = (root.session + sessions.count - 1) % sessions.count
                Keys.onDownPressed: root.session = (root.session + 1) % sessions.count
            }
        }
        // --- the language of the keyboard, and switching off, bottom right
        Row {
            anchors { right: parent.right; bottom: parent.bottom; margins: root.px(16) }
            spacing: root.px(4)
            Quiet { visible: (keyboard.layouts?.length ?? 0) > 1; text: keyboard.layouts?.[keyboard.currentLayout]?.shortName?.toUpperCase() ?? ""; onClicked: keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length }
            Quiet { visible: sddm.canSuspend; text: "Suspend"; onClicked: sddm.suspend() }
            Quiet { visible: sddm.canReboot; text: "Reboot"; onClicked: sddm.reboot() }
            Quiet { visible: sddm.canPowerOff; text: "Shut down"; onClicked: sddm.powerOff() }
        }
        Keys.onEscapePressed: { choice.open = false; passwordField.grab() }
    }
    Component.onCompleted: if (typed) nameField.grab(); else passwordField.grab()
}
