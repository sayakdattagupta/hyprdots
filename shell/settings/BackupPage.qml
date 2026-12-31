import QtQuick
import Quickshell
import qs.common

// your files and settings in one encrypted file. bin/backup does the work
Page {
    id: page
    name: "Backup"
    readonly property var s: BackupState.s
    readonly property var files: s.files ?? []
    readonly property var drives: External.list.filter(d => d.kind === "drive").reduce((all, d) => [...all, ...d.parts.filter(p => !p.locked)], [])
    property var size: ({ size: 0, skipped: [], loose: [] })
    property bool asking: false        // for the password of a new one
    property var missed: []            // what the last one did not take
    property var keys: []              // and the keys it did take
    property string checking: ""       // the file whose password is asked for
    property string copying: ""
    property bool copied: false
    onVisibleChanged: if (visible) load(); else { asking = false; checking = "" }
    Component.onCompleted: if (visible) load()
    function load(): void { if (!BackupState.busy) BackupState.fresh(); BackupState.load(); External.load(); weigh(); tree.reload() }
    function weigh(): void { Run.job(["backup", "size"], "", (ok, text) => { if (ok) try { size = JSON.parse(text) } catch (e) {} }) }
    function create(): void {
        if (first.text.length < (s.shortest ?? 10)) { BackupState.error = "The password needs at least " + (s.shortest ?? 10) + " characters"; return }
        if (first.text !== second.text) { BackupState.error = "The passwords are not the same"; return }
        const password = first.text
        asking = false
        BackupState.start(["save"], password, a => { missed = a.skipped ?? []; keys = a.keys ?? []; BackupState.status = "Saved and checked, " + System.size(a.size); tree.reload() })
    }
    function check(path: string, password: string): void { checking = ""; BackupState.start(["check", path], password, a => BackupState.status = "Complete, " + a.files + " files") }
    function copy(path: string, part: var): void {
        copying = path; BackupState.fresh()
        Run.job(["backup", "copy", path, part.id], "", (ok, text) => { copying = ""; if (ok) BackupState.status = "Copied to " + part.name; else BackupState.error = text.trim(); BackupState.load() })
    }
    onAskingChanged: { first.text = ""; second.text = ""; if (asking) { BackupState.fresh(); first.grab() } }

    component Progress: Column {
        width: parent?.width ?? 0; spacing: 8
        Item {
            width: parent.width; height: 28
            Label { height: parent.height; text: ({ save: "Packing", check: "Checking", restore: "Restoring" })[BackupState.step] ?? "Preparing"; color: Theme.fgDim }
            Button { anchors.right: parent.right; filled: true; text: "Cancel"; onClicked: BackupState.stop() }
        }
        Meter { total: 1; parts: [{ size: BackupState.part, color: Theme.accent }] }
    }
    component Names: Column {
        id: names
        property string title
        property var list: []
        visible: list.length > 0 && !BackupState.busy; width: parent?.width ?? 0
        Label { height: 24; text: names.title; color: Theme.fgDim }
        Repeater { model: names.list.slice(0, 12); Label { required property string modelData; width: names.width; height: 24; elide: Text.ElideMiddle; textFormat: Text.PlainText; font.pixelSize: Theme.smallPx; color: Theme.fgDim; text: modelData } }
        Label { visible: names.list.length > 12; height: 24; font.pixelSize: Theme.smallPx; color: Theme.fgDim; text: "and " + (names.list.length - 12) + " more" }
    }
    component Said: Label { visible: text !== ""; width: parent?.width ?? 0; wrapMode: Text.Wrap; text: BackupState.error || BackupState.status; color: BackupState.error ? Theme.urgent : Theme.fgDim }

    Setting {
        title: "Backup"; words: "save files encrypt password cloud copy secure"
        tip: "One compressed and encrypted file in ~/Backups. Upload it or copy it to a drive, so it is still there when this laptop is not"
        about: page.files.length ? System.day(page.files[0].time) + (page.files[0].uploaded ? "" : ", only on this laptop") : "None yet"
        Button { visible: !page.asking && !BackupState.busy; filled: true; color: Theme.accent; ink: Theme.onAccent; text: "Create backup"; onClicked: page.asking = true }
        below: [
            Column {
                visible: page.asking; width: parent.width; spacing: 8
                Field { id: first; width: parent.width; hidden: true; hint: "New password for this backup, at least " + (page.s.shortest ?? 16) + " characters"; onAccepted: second.grab() }
                Field { id: second; width: parent.width; hidden: true; hint: "Repeat it"; onAccepted: page.create() }
                Label { width: parent.width; wrapMode: Text.Wrap; font.pixelSize: Theme.smallPx; color: Theme.warn; text: "It is not saved anywhere. If you forget it, the backup cannot be opened" }
                Row { spacing: 8
                    Button { filled: true; color: Theme.accent; ink: Theme.onAccent; text: "Create"; onClicked: page.create() }
                    Button { filled: true; text: "Cancel"; onClicked: page.asking = false } }
            },
            Progress { visible: BackupState.busy === "save" || BackupState.busy === "check" },
            Said { visible: text !== "" && !restoring.active },
            Names { title: "Keys and password files in it"; list: page.keys },
            Names { title: "Left out"; list: page.missed.map(m => m[0] + ": " + m[1]) }
        ]
    }
    Setting {
        title: "Files"; words: "upload cloud usb drive copy check delete"; available: page.files.length > 0
        tip: "The last two are kept here, older ones go to the bin"
        Button { filled: true; text: "Show files"; onClicked: Run.script("defaults", "files", Quickshell.env("HOME") + "/Backups") }
        Button { visible: !!page.s.cloud; filled: true; text: "Open cloud"; onClicked: Run.command(["xdg-open", page.s.cloud], "") }
        below: Column {
            width: parent.width; spacing: 12
            Repeater {
                model: ScriptModel { values: page.files.map(f => f.path) }
                Column {
                    id: file
                    required property string modelData
                    readonly property var f: page.files.find(x => x.path === modelData) ?? ({})
                    width: parent.width; spacing: 4
                    Item {
                        width: parent.width; height: 24
                        Label { height: parent.height; text: System.day(file.f.time ?? 0); textFormat: Text.PlainText }
                        Label { anchors.right: parent.right; height: parent.height; text: System.size(file.f.size ?? 0); color: Theme.fgDim }
                    }
                    Flow {
                        width: parent.width; spacing: 8
                        Button { filled: true; text: file.f.uploaded ? "Copied elsewhere" : "Mark as uploaded"; ink: file.f.uploaded ? Theme.fgDim : Theme.fg; onClicked: BackupState.set("uploaded", file.f.name) }
                        Repeater { model: page.drives; Button { required property var modelData; filled: true; enabled: page.copying === ""; text: page.copying === file.modelData ? "Copying…" : "Copy to " + modelData.name; onClicked: page.copy(file.modelData, modelData) } }
                        Button { filled: true; enabled: !BackupState.busy; text: "Check"; onClicked: { BackupState.fresh(); page.checking = page.checking === file.modelData ? "" : file.modelData } }
                        SureButton { label: "Delete"; onConfirmed: { const p = file.modelData; Run.job(["backup", "delete", p], "", (ok, text) => { if (!ok) BackupState.error = text.trim(); BackupState.load() }) } }
                    }
                    Field { visible: page.checking === file.modelData; width: parent.width; hidden: true; hint: "Password of this backup"; onVisibleChanged: { text = ""; if (visible) grab() } onAccepted: t => page.check(file.modelData, t) }
                }
            }
        }
    }
    Setting {
        title: "Folders"; words: "select choose files exclude home"
        Label { height: 28; color: Theme.fgDim; text: System.size(page.size.size) + " selected" }
        Button { filled: true; text: tree.hidden ? "Hide hidden" : "Show hidden"; onClicked: tree.hidden = !tree.hidden }
        below: [
            FolderTree {
                id: tree
                source: (path, done) => Run.job(["backup", "folder", ...(path ? [path] : [])], "", (ok, text) => { if (ok) try { done(JSON.parse(text)) } catch (e) {} })
                onChosen: (path, on) => page.choose(path, on)
            },
            Label { visible: page.size.loose.length > 0; width: parent.width; wrapMode: Text.Wrap; font.pixelSize: Theme.smallPx; color: Theme.warn; text: "Not selected, and not saved anywhere else: " + page.size.loose.join(", ") },
            Field { width: parent.width; hint: "Add another folder, like /mnt/data"; onAccepted: t => { if (t.trim()) { page.choose(t.trim(), true); text = "" } } }
        ]
    }
    function choose(path: string, on: bool): void { BackupState.fresh(); Run.job(["backup", "choose", path, on ? "on" : "off"], "", (ok, text) => { if (!ok) BackupState.error = text.trim(); tree.reload(); weigh() }) }
    Setting {
        title: "Settings and programs"; words: "installed packages theme neovim calendar bookmarks git power ssh gnupg gpg keys env"
        tip: "Keys: SSH and GnuPG, and .env files, private keys and password databases in the selected folders. Wi-Fi passwords and saved logins are never part of a backup"
        below: Column {
            width: parent.width
            Repeater {
                model: ScriptModel { values: (page.s.groups ?? []).map(g => g.id) }
                FormLine {
                    required property string modelData
                    readonly property var g: page.s.groups.find(x => x.id === modelData) ?? ({})
                    text: g.title ?? ""; Toggle { on: parent.parent.g.on ?? false; onToggled: on => BackupState.set(parent.parent.modelData, on ? "on" : "off") }
                }
            }
        }
    }
    Setting {
        title: "Remind me"; words: "backup reminder how often"; tip: "On the overview, and only when something has changed since the last backup"
        Choices { options: [{ value: 7, text: "Weekly" }, { value: 14, text: "Two weeks" }, { value: 30, text: "Monthly" }, { value: 0, text: "Never" }]; value: page.s.remind; onChosen: v => BackupState.set("remind", String(v)) }
    }
    Setting {
        title: "Cloud address"; words: "google drive dropbox onedrive upload website"; tip: "\"Open cloud\" opens it in the browser, for uploading the file yourself"
        Field { width: 300; implicitHeight: 30; hint: "drive.google.com"; text: page.s.cloud ?? ""; onAccepted: t => BackupState.set("cloud", t) }
    }
    Setting {
        id: restoring
        property bool active: false
        property string file: ""
        property var holds: null           // what is in it
        property string password: ""       // only until it is closed
        property var rules: ({})
        property var groups: []
        property var result: null
        title: "Restore"; words: "backup recover get back files open"
        function close(): void { active = false; file = ""; holds = null; password = ""; rules = ({}); result = null; BackupState.fresh(); Run.job(["backup", "close"], "", null) }
        onVisibleChanged: if (!visible && active && !BackupState.busy) close()
        function stateOf(path: string): string {
            let p = path, on = false
            while (p) { if (p in rules) { on = rules[p]; break } const cut = p.lastIndexOf("/"); p = cut > 0 ? p.slice(0, cut) : "" }
            return Object.keys(rules).some(r => r.startsWith(path + "/") && rules[r] !== on) ? "part" : on ? "on" : "off"
        }
        function pick(path: string, on: bool): void {
            const now = ({})
            for (const r in rules) if (r !== path && !r.startsWith(path + "/")) now[r] = rules[r]
            now[path] = on
            rules = now
        }
        function look(typed: string): void {
            const from = file
            BackupState.start(["look", from], typed, a => { password = typed; rules = ({}); groups = []; holds = a; Qt.callLater(content.reset) })
        }
        function go(): void {
            const what = [...groups.map(g => "settings:" + g), ...Object.keys(rules).filter(r => rules[r]), ...Object.keys(rules).filter(r => !rules[r] && stateOf(r) !== "on" && parentOn(r)).map(r => "-" + r)]
            BackupState.start(["restore", file, ...what], password, a => { result = a; holds = null; password = "" })
        }
        function all(): void { const now = ({}); for (const i of holds.items) now[i.path] = true; rules = now; groups = holds.groups.map(g => g.id) }
        function parentOn(path: string): bool { return Object.keys(rules).some(r => path.startsWith(r + "/") && rules[r]) }
        readonly property bool any: groups.length > 0 || Object.values(rules).some(v => v)
        Button { visible: !restoring.active; filled: true; text: "Choose file"; onClicked: { BackupState.fresh(); page.missed = []; page.keys = []; restoring.active = true; restoring.file = page.s.found?.[0] ?? ""; if (restoring.file) key.grab() } }
        Button { visible: restoring.active && !BackupState.busy; filled: true; text: "Close"; onClicked: restoring.close() }
        below: [
            Column {
                visible: restoring.active && !restoring.holds && !restoring.result && !BackupState.busy; width: parent.width; spacing: 8
                Pick { visible: (page.s.found ?? []).length > 0; label: "File"; options: (page.s.found ?? []).map(f => ({ value: f, text: f.replace(Quickshell.env("HOME"), "~") })); value: restoring.file; onChosen: v => { restoring.file = v; key.grab() } }
                Field { width: parent.width; hint: "Or the path of another file"; onEdited: t => restoring.file = t.trim() || (page.s.found?.[0] ?? ""); onAccepted: key.grab() }
                Field { id: key; width: parent.width; hidden: true; hint: "Password of the backup"; onAccepted: t => { if (restoring.file) { restoring.look(t); text = "" } } }
                Button { filled: true; text: "Open"; enabled: restoring.file !== ""; onClicked: { restoring.look(key.text); key.text = "" } }
            },
            Column {
                visible: !!restoring.holds && !BackupState.busy; width: parent.width; spacing: 8
                onVisibleChanged: if (visible) Settings.unfolded(this)
                Item {
                    width: parent.width; height: 28
                    Label { height: parent.height; color: Theme.fgDim; text: restoring.holds ? "From " + System.day(restoring.holds.time) : "" }
                    Button { anchors.right: parent.right; filled: true; text: "Select all"; onClicked: restoring.all() }
                }
                FolderTree {
                    id: content
                    hidden: true; boxOf: e => restoring.stateOf(e.path)
                    source: (path, done) => Run.job(["backup", "inside", ...(path ? [path] : [])], "", (ok, text) => { if (ok) try { done(JSON.parse(text)) } catch (e) {} })
                    onChosen: (path, on) => restoring.pick(path, on)
                }
                Repeater {
                    model: restoring.holds?.groups ?? []
                    FormLine { required property var modelData; text: modelData.title; Toggle { on: restoring.groups.includes(parent.parent.modelData.id); onToggled: on => { const g = parent.parent.modelData.id; restoring.groups = on ? [...restoring.groups, g] : restoring.groups.filter(x => x !== g) } } }
                }
                Button { filled: true; color: Theme.accent; ink: Theme.onAccent; enabled: restoring.any; text: "Restore selected"; onClicked: restoring.go() }
            },
            Progress { visible: BackupState.busy === "restore" || BackupState.busy === "look" },
            Column {
                visible: !!restoring.result; width: parent.width; spacing: 8
                Label { width: parent.width; wrapMode: Text.Wrap; text: restoring.result?.place ? "Your files are in " + restoring.result.place.replace(Quickshell.env("HOME"), "~") : "Restored" }
                Repeater { model: restoring.result?.notes ?? []; Label { required property string modelData; width: page.width - 60; wrapMode: Text.Wrap; text: modelData; color: Theme.fgDim; font.pixelSize: Theme.smallPx } }
                Row { spacing: 8
                    Button { visible: !!restoring.result?.place; filled: true; text: "Show files"; onClicked: Run.script("defaults", "files", restoring.result.place) }
                    Button { visible: (restoring.result?.missing ?? []).length > 0; filled: true; text: "Install " + (restoring.result?.missing ?? []).length + " programs"; onClicked: System.terminal("backup", "programs") } }
            },
            Said { visible: text !== "" && restoring.active }
        ]
    }
}
