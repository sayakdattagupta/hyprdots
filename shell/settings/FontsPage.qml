import QtQuick
import Quickshell
import qs.common

// a font and a size for each place. Without its own, a place follows the desktop
Page {
    id: page
    name: "Fonts"
    property var fonts: []
    property string open: ""           // the key whose list is shown
    onVisibleChanged: if (visible) load(); else open = ""
    Component.onCompleted: if (visible) load()
    function load(): void { Run.job(["fonts"], "", (ok, text) => { if (ok) try { fonts = JSON.parse(text) } catch (e) {} }) }
    readonly property string desktop: LookState.now.FONT ?? ""

    component Place: Setting {
        id: place
        required property string key       // FONT, BAR_FONT…
        required property string sizeKey
        property string sample: "The quick brown fox jumps over the lazy dog 0123456789"
        property bool own: true            // can follow the desktop
        property bool mono: false          // only makes sense with letters of the same width
        property real from: 8
        property real to: 20
        property real step: 0.5
        property real follows: 0           // the size it has with 0
        property real shows: 1.333         // from its size to pixels here
        readonly property string font: LookState.now[key] ?? ""
        readonly property string used: font || page.desktop
        readonly property real size: LookState.number(sizeKey) || follows
        readonly property bool changed: own && (font !== "" || follows > 0 && LookState.number(sizeKey) > 0)
        readonly property bool opened: page.open === key
        property bool all: false
        property string typed: ""
        readonly property var list: page.fonts.filter(f => (!mono || all || f.mono) && f.name.toLowerCase().includes(typed.toLowerCase()))
        function choose(name: string): void { LookState.set({ [key]: own && name === page.desktop ? "" : name }) }
        onOpenedChanged: { typed = ""; all = false; if (opened) Qt.callLater(() => find.grab()) }
        words: "font typeface letters text size family"
        Button { visible: place.changed; filled: true; text: "Like the desktop"; onClicked: { page.open = ""; const v = { [place.key]: "" }; if (place.follows > 0) v[place.sizeKey] = 0; LookState.set(v) } }
        Button { filled: true; text: place.opened ? "Close" : place.used || "…"; onClicked: page.open = place.opened ? "" : place.key }
        below: [
            Item {   // as it will look
                width: parent.width; height: Math.min(90, sampleText.implicitHeight + 8); clip: true
                Label { id: sampleText; width: parent.width; height: parent.height; text: place.sample; elide: Text.ElideRight; font { family: place.used; pixelSize: Math.round(size.shown * place.shows); features: place.mono ? { "calt": 0, "liga": 0 } : ({}) } }   // the terminal does not join signs
            },
            Item {
                width: parent.width; height: 26
                Slider { id: size; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 70; wheel: false; from: place.from; to: place.to; step: place.step; jump: place.step; value: place.size
                         onReleased: v => LookState.set({ [place.sizeKey]: Math.round(v * 10) / 10 }) }
                Label { anchors.right: parent.right; height: parent.height; text: String(Math.round(size.shown * 10) / 10); color: Theme.fgDim }
            },
            Column {
                width: parent.width; visible: place.opened; height: visible ? implicitHeight : 0; spacing: 6
                Item {
                    width: parent.width; height: 32
                    Field { id: find; width: 260; hint: "Search…"; text: place.typed; onEdited: t => place.typed = t; onAccepted: { const first = place.list[0]?.name; if (first) { page.open = ""; place.choose(first) } } }
                    Button { visible: place.mono; anchors { right: parent.right; verticalCenter: parent.verticalCenter } text: Theme.bullet(place.all) + "All, also uneven ones"; ink: Theme.fgDim; onClicked: place.all = !place.all }
                }
                ListView {
                    width: parent.width; height: Math.min(contentHeight, 266); clip: true; boundsBehavior: Flickable.StopAtBounds
                    model: place.opened ? place.list : []
                    delegate: Rectangle {
                        id: row
                        required property var modelData
                        readonly property bool on: modelData.name === place.used
                        width: ListView.view.width; height: 38; color: on ? Theme.accent : area.containsMouse ? Theme.hover : "transparent"
                        Label { x: 10; width: parent.width * 0.5 - 20; height: parent.height; text: row.modelData.name; elide: Text.ElideRight; color: row.on ? Theme.onAccent : Theme.fg }
                        Label { x: parent.width * 0.5; width: parent.width * 0.5 - 10; height: parent.height; text: "Hamburg 0123 Il1 {}"; elide: Text.ElideRight; font.family: row.modelData.name; color: row.on ? Theme.onAccent : Theme.fgDim }
                        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: place.choose(row.modelData.name) }
                    }
                }
                Label { visible: place.list.length === 0; height: 30; text: "No font with this name"; color: Theme.muted }
            }
        ]
    }

    Place { title: "Desktop"; about: "Menus, settings, notifications. All others follow it unless they have their own"; key: "FONT"; sizeKey: "FONT_SIZE"; own: false; from: 9; to: 17 }
    Place { title: "Bar"; about: "The line at the edge of the screen"; key: "BAR_FONT"; sizeKey: "BAR_FONT_SIZE"; from: 8; to: 16; follows: LookState.number("FONT_SIZE") - 0.75; sample: "1  2  3   " + Qt.formatDateTime(new Date(), "ddd d MMM  HH:mm") + "   84%" }
    Place { title: "Programs"; about: "Menus and buttons in files, LibreOffice, Firefox and others. Some need a restart"; key: "APP_FONT"; sizeKey: "APP_FONT_SIZE"; follows: LookState.number("FONT_SIZE"); sample: "File   Edit   View   Go   Bookmarks   Help" }
    Place { title: "Terminal and code"; about: "Also Neovim, and code in other programs"; key: "TERM_FONT"; sizeKey: "TERM_FONT_SIZE"; mono: true; to: 24; sample: "if (a != b) { return x[0] => \"Il1 O0\"; }" }
    Place { title: "Lock screen"; about: "The size is the one of the clock"; key: "LOCK_FONT"; sizeKey: "LOCK_CLOCK_SIZE"; from: 30; to: 160; step: 2; shows: 0.5; sample: Qt.formatDateTime(new Date(), "HH:mm") }
    Place { title: "Subtitles"; about: "In films, when the film does not bring its own"; key: "SUB_FONT"; sizeKey: "SUB_FONT_SIZE"; from: 20; to: 70; step: 1; shows: 0.6; sample: "– I'll be back. – When exactly?" }
    Setting {
        title: "More fonts"; words: "font install add ttf otf download"
        about: "Put .ttf or .otf files into this folder, or install a package. Then open this page again"
        Button { filled: true; text: "Open the folder"; onClicked: Run.command(["sh", "-c", 'mkdir -p "$1" && exec "$2" "$1"', "sh", Quickshell.env("HOME") + "/.local/share/fonts", Run.root + "/bin/open"], "") }
        Button { visible: LookState.past.length > 0; filled: true; text: (Theme.ic.undo ?? "") + "  Undo"; onClicked: LookState.undo() }
    }
}
