import QtQuick
import Quickshell
import qs.common

// what takes the space, and a way through the folders
Page {
    id: page
    name: "Disk space"
    property var s: ({})
    property var folder: ({ items: [] })
    property var big: ({ files: [], packages: [] })
    property bool sure: false
    property bool looking: false
    readonly property var kinds: s.usage?.kinds ?? []
    readonly property var colours: ({ "Programs": 3, "Your files": 0, "Downloaded packages": 2, "Bin": 4, "Logs": 5, "Other": -1 })
    function colour(name: string): color { const i = colours[name] ?? -1; return i < 0 ? Theme.muted : i === 0 ? Theme.accent : (Theme.t.colours ?? [])[i] ?? Theme.accent2 }
    onVisibleChanged: if (visible) load()
    Component.onCompleted: if (visible) load()
    function load(): void {
        sure = false
        Run.job(["storage", "json"], "", (ok, text) => { if (ok) try { s = JSON.parse(text) } catch (e) {} })
        Run.job(["storage", "largest"], "", (ok, text) => { if (ok) try { big = JSON.parse(text) } catch (e) {} })
        go(folder.path ?? "")
    }
    function go(path: string): void { looking = true; Run.job(["storage", "folder", ...(path ? [path] : [])], "", (ok, text) => { looking = false; if (ok) try { folder = JSON.parse(text) } catch (e) {} }) }
    function short(path: string): string { return path.replace(Quickshell.env("HOME"), "~") }

    Setting {
        title: "Arch Linux"; words: "storage disk space free full clean empty trash bin cache"
        Label { height: 28; color: Theme.fgDim; text: page.s.usage ? System.size(page.s.usage.free) + " free of " + System.size(page.s.usage.total) : "" }
        below: [
            Meter { height: 16; total: page.s.usage?.total ?? 1; parts: page.kinds.map(k => ({ size: k.size, color: page.colour(k.name) })) },
            Column {
                width: parent.width
                Repeater {
                    model: page.kinds
                    Item {
                        id: kind
                        required property var modelData
                        width: parent.width; height: 34
                        Rectangle { width: 10; height: 10; anchors.verticalCenter: parent.verticalCenter; color: page.colour(kind.modelData.name) }
                        Label { x: 22; height: parent.height; text: kind.modelData.name }
                        Row {
                            anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 12
                            Button { visible: kind.modelData.name === "Bin"; filled: true; text: page.sure ? "Delete for good?" : "Empty"; ink: page.sure ? Theme.urgent : Theme.fg; onClicked: if (!page.sure) page.sure = true; else Run.job(["storage", "empty-bin"], "", () => page.load()) }
                            Button { visible: kind.modelData.name === "Downloaded packages"; filled: true; text: "Clear old"
                                     onClicked: Run.task(["sh", "-c", 'echo "This removes older versions and programs you no longer have. What is installed now is kept."; echo; sudo pacman -Sc; printf "\\nEnter closes this window "; read -r _']) }
                            Label { width: 80; height: 28; horizontalAlignment: Text.AlignRight; text: System.size(kind.modelData.size); color: Theme.fgDim }
                        }
                    }
                }
            }
        ]
    }
    component Line: Item {
        id: line
        property string text
        property string note: ""
        property real size: 0
        property real most: 1
        property bool open: true
        signal clicked()
        width: parent?.width ?? 0; height: 30
        Rectangle { anchors { fill: parent; leftMargin: -6; rightMargin: -6 } color: Theme.hover; visible: area.containsMouse && line.open }
        Label { width: parent.width - 260; height: parent.height; text: line.text; elide: Text.ElideMiddle }
        Meter { x: parent.width - 240; width: 140; height: 6; anchors.verticalCenter: parent.verticalCenter; total: line.most; parts: [{ size: line.size, color: Theme.fgDim }] }
        Label { anchors.right: parent.right; height: parent.height; text: System.size(line.size); color: Theme.fgDim }
        MouseArea { id: area; anchors.fill: parent; enabled: line.open; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: line.clicked() }
    }
    Setting {
        title: page.folder.path ? page.short(page.folder.path) : "Folders"; words: "folder size browse files"
        Label { height: 28; color: Theme.fgDim; text: page.folder.size ? System.size(page.folder.size) : "" }
        Button { visible: !!page.folder.up; filled: true; text: "Up"; onClicked: page.go(page.folder.up) }
        Button { visible: !!page.folder.path; filled: true; text: "Open"; onClicked: Run.script("open", page.folder.path) }
        below: Column {
            width: parent.width; opacity: page.looking ? 0.6 : 1
            Repeater {
                model: page.folder.items.slice(0, 14)
                Line { required property var modelData; text: modelData.name + (modelData.folder ? "/" : ""); size: modelData.size; most: page.folder.items[0]?.size ?? 1; onClicked: if (modelData.folder) page.go(modelData.path); else Run.script("open", modelData.path) }
            }
        }
    }
    Setting {
        title: "Largest files"; words: "big files space"; available: page.big.files.length > 0
        below: Column { width: parent.width
            Repeater { model: page.big.files.slice(0, 10); Line { required property var modelData; text: page.short(modelData.path); size: modelData.size; most: page.big.files[0]?.size ?? 1; onClicked: Run.script("open", modelData.path.replace(/\/[^\/]*$/, "")) } } }
    }
    Setting {
        title: "Largest packages"; words: "programs apps installed space"; available: page.big.packages.length > 0
        below: Column { width: parent.width
            Repeater { model: page.big.packages.slice(0, 10); Line { required property var modelData; open: false; text: modelData.name; size: modelData.size; most: page.big.packages[0]?.size ?? 1 } } }
    }
}
