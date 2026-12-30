import QtQuick
import Quickshell
import qs.common
import qs.menu

// is everything all right with this laptop
Page {
    id: page
    name: "Overview"
    property var s: ({})
    onVisibleChanged: if (visible) load()
    Component.onCompleted: if (visible) load()
    function load(): void { System.load(); Run.job(["system", "json"], "", (ok, text) => { if (ok) try { s = JSON.parse(text) } catch (e) {} }) }
    function act(what: string): void {
        const words = what.split(" ")
        if (words[0] === "restart") Menus.confirm("Reboot?", () => Run.script("power", "reboot"))
        else if (words[0] === "page") Settings.show(words.slice(1).join(" "))
        else if (words[0] === "backup") Run.task(["sh", "-c", '"$1" save; printf "\\nEnter closes this window "; read -r _', "sh", Run.root + "/bin/backup"])
        else if (words[0] === "log") Run.task(["journalctl", ...(words[1] === "user" ? ["--user"] : []), "-b", "-e", "-u", words[2]])
    }

    Setting {
        title: "Needs attention"; words: "problems warnings"; available: (page.s.attention ?? []).length > 0
        below: Column {
            width: parent.width; spacing: 2
            Repeater {
                model: page.s.attention ?? []
                Item {
                    id: line
                    required property var modelData
                    width: parent.width; height: 34
                    Label { width: parent.width - buttons.width - 12; height: parent.height; text: line.modelData.text; elide: Text.ElideRight }
                    Row {
                        id: buttons
                        anchors { right: parent.right; verticalCenter: parent.verticalCenter } spacing: 6
                        Button { visible: line.modelData.button !== ""; filled: true; text: line.modelData.button; onClicked: page.act(line.modelData.action) }
                        Button { width: 28; text: Theme.ic.close || "x"; ink: Theme.fgDim; onClicked: Run.job(["system", "dismiss", line.modelData.id], "", () => page.load()) }
                    }
                }
            }
        }
    }
    Setting {
        title: "Updates"; words: "packages upgrade pacman new versions"
        about: System.updates.last ? "Last updated " + System.day(System.updates.last).toLowerCase().replace(/^(\d)/, "on $1") : ""
        Label { height: 28; color: Theme.fgDim; text: System.waiting ? System.waiting + (System.waiting === 1 ? " update" : " updates") : System.updates.checked ? "Up to date" : "" }
        Button { visible: System.waiting > 0; filled: true; text: "Show"; onClicked: Settings.show("Updates") }
    }
    Setting {
        title: "Battery"; words: "power watts charge time health capacity cycles"
        about: page.s.battery ? "Health " + page.s.battery.health + "%" + (page.s.battery.cycles ? ", " + page.s.battery.cycles + " cycles" : "") : ""
        tip: "How much the battery still holds, compared with when it was new"
        Label { height: 28; text: [Laptop.percent + "%", Laptop.power, Laptop.left].filter(t => t).join("   "); color: Theme.fgDim }
        Button { filled: true; text: "Show"; onClicked: Settings.show("Battery") }
    }
    Setting {
        title: "Storage"; words: "disk drive space free"
        Label { height: 28; color: Theme.fgDim; text: page.s.disk ? System.size(page.s.disk[2]) + " free of " + System.size(page.s.disk[1]) : "" }
        Button { filled: true; text: "Show"; onClicked: Settings.show("Usage") }
        below: Meter { total: page.s.disk?.[1] ?? 1; parts: page.s.disk ? [{ size: page.s.disk[0], color: page.s.disk[0] / page.s.disk[1] > 0.9 ? Theme.urgent : Theme.accent }] : [] }
    }
    Setting {
        title: "About"; words: "model processor graphics memory kernel version bios system information hostname"
        Button { filled: true; text: copied.running ? "Copied" : "Copy"; onClicked: { Quickshell.clipboardText = (page.s.about ?? []).map(a => a[0] + ": " + a[1]).join("\n"); copied.restart() } }
        Timer { id: copied; interval: 1500 }
        below: Column {
            width: parent.width
            Repeater {
                model: page.s.about ?? []
                Item {
                    required property var modelData
                    width: parent.width; height: 26
                    Label { width: 120; height: parent.height; text: parent.modelData[0]; color: Theme.fgDim }
                    Label { x: 120; width: parent.width - 120; height: parent.height; text: parent.modelData[1]; elide: Text.ElideRight }
                }
            }
        }
    }
}
