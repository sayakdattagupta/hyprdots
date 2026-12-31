# adding features

how to change or add something, from a single key to a whole feature. read [how it all fits together](how-it-works.md) first, it is short.

- [the rules](#the-rules)
- [a key](#a-key)
- [a script](#a-script)
- [a complete feature: a note in the bar](#a-complete-feature-a-note-in-the-bar)
- [more recipes](#more-recipes)
- [before you are done](#before-you-are-done)

## the rules

1. **change `~/hyprdots`, never `~/.config/hyprdots`.** `./install.sh` replaces the installed copy. `generated/` is written by `theme/apply.sh`, change the template instead
2. **the shell shows, a script works.** everything that touches the system is a script in `bin/`, usable in a terminal. qml only calls it
3. **a script answers in json, and explains itself when it fails.** the last line it writes to stderr is what the user reads
4. **only ask for a password to change something.** a page that is only opened must load without one, and a change asks once, not for every step
5. **secrets go through stdin,** never as an argument, because every program can read the arguments of others
6. **undo a risky change if nobody confirms it.** a wrong screen scale can make the screen unreadable, a wrong dns server cuts the connection. `bin/screen-try` and `bin/network` show how to try such a value and put the old one back
7. **nothing runs without a reason.** no loops that look every second: wait for an event, or only look while the page is visible
8. **everything works with the keyboard** (it does by itself, if you use the parts from `shell/common`) and is drawn with the colours from `Theme`
9. **do not touch what other desktops on the same system use**: `~/.config/gtk-*`, `~/.Xresources`, `~/.config/alacritty`, `~/.config/nvim`. use a wrapper, see [theme](theme.md#programs-that-follow-the-theme)

## a key

all keys are in `hypr/keys.lua`:

```lua
section("Programs")                                              -- the group in the list of shortcuts
bind("MOD + G", "Browser", run("firefox"))                       -- a program
bind("MOD + SHIFT + G", "Note of today", run(bin .. "open ~/today.md"))   -- a script from bin/
bind("MOD + CTRL + Y", "Search", shell("search"))                -- a part of the shell
bind("MOD + F12", "Two things", function()                       -- anything else
    go(hl.dsp.focus({ workspace = 3 }))
    go(run("alacritty"))
end)
```

`MOD` is the main key, always write it like that. for a shortcut only you need, the settings are enough (`keybinds`, `new shortcut`).

the second value is the description. it is shown under `mod+/` and in the search, a gesture can use it (see [hyprland](hyprland.md#gestures)), and `hyprctl eval 'PRESS("Browser")'` runs it. so it has to be unique.

check that the key is free: `~/.config/hyprdots/bin/keys | grep -i 'super+g'`. then `./install.sh`, or for a quick try copy `hypr/keys.lua` to `~/.config/hyprdots/hypr/` and press `mod+shift+c`. if there is a mistake, a red bar names the line and the other keys go on working.

## a script

```bash
#!/usr/bin/env bash
# usage: hello json | set <name>      line 2 is the help, and what the documentation shows
source "$(dirname "$(readlink -f "$0")")/lib.sh"
case ${1:-} in
    json) jq -nc --arg name "$(cat "$STATE/hyprdots/hello" 2>/dev/null)" '{ $name }' ;;
    set)  [[ ${2:-} ]] || fail "It needs a name"        # stderr, exit code 1
          mkdir -p "$STATE/hyprdots"; echo "$2" > "$STATE/hyprdots/hello" ;;
    *)    sed -n '2s/^# //p' "$0" >&2; exit 1 ;;
esac
```

`lib.sh` gives you `$ROOT` (the installed folder), `$CONF` (theme.conf), `$STATE`, `$RUN` (gone after a restart), `fail`, `say` (a short notification), `conf_get` and `conf_set` (one value of theme.conf). see [scripts](scripts.md#the-shared-part). python is fine too, with nothing but its standard library if possible.

## a complete feature: a note in the bar

one line of text that stays in the bar, set in the settings, cleared with a key. it is small, but uses every part: a script, the bar, the settings and a key.

```mermaid
flowchart LR
    page["settings/NotePage.qml"] -- "note set milk" --> script["bin/note"]
    key["mod+ctrl+g"] -- "note clear" --> script
    script --> file[("~/.local/state/hyprdots/note")]
    file -- "changed" --> state["common/NoteState.qml"]
    state --> page
    state --> item["bar/NoteItem.qml"]
```

**1. the script**, `bin/note` (and `chmod +x bin/note`):

```bash
#!/usr/bin/env bash
# usage: note json | set <text> | clear      one line of text that stays in the bar
source "$(dirname "$(readlink -f "$0")")/lib.sh"
FILE="$STATE/hyprdots/note"
mkdir -p "${FILE%/*}"; [[ -e $FILE ]] || : > "$FILE"      # it has to be there, so that it can be watched
case ${1:-} in
    json)  jq -Rsc '{ text: rtrimstr("\n") }' "$FILE" ;;
    set)   [[ ${2:-} ]] || fail "There is nothing to note"
           printf '%s\n' "${2:0:60}" > "$FILE" ;;
    clear) : > "$FILE" ;;
    *)     sed -n '2s/^# //p' "$0" >&2; exit 1 ;;
esac
```

try it before you go on: `bin/note set milk; bin/note json` prints `{"text":"milk"}`.

**2. what the shell knows**, `shell/common/NoteState.qml`. a singleton exists once, so the bar and the settings always show the same:

```qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.common

// the note in the bar. bin/note keeps it
Singleton {
    id: root
    property string text: ""
    property string error: ""
    function load(): void { Run.job(["note", "json"], "", (ok, answer) => { if (ok) { text = JSON.parse(answer).text; file.reload() } }) }
    function set(note: string): void { run(note.trim() ? ["note", "set", note.trim()] : ["note", "clear"]) }
    function run(words: var): void { error = ""; Run.job(words, "", (ok, answer) => { if (!ok) error = answer.trim(); load() }) }
    Component.onCompleted: load()
    FileView {      // the key changes it without us
        id: file
        path: (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state") + "/hyprdots/note"
        watchChanges: true; printErrors: false
        onFileChanged: root.load()
    }
}
```

**3. the item in the bar**, `shell/bar/NoteItem.qml`:

```qml
import QtQuick
import qs.common
import qs.settings

BarItem {
    shown: NoteState.text !== ""        // takes no room without a note
    text: NoteState.text
    onClicked: button => { if (button === Qt.LeftButton) Settings.show("Note"); else NoteState.set("") }
}
```

give it a name in the list in `shell/bar/Bar.qml`:

```qml
tray: "Tray", notifications: "Bell", power: "Power", cpu: "Cpu", memory: "Memory", filesystem: "Storage", note: "NoteItem"
```

and put `note` into `BAR_MODULES` in `~/.config/hyprdots/theme/theme.conf`.

**4. the page**, `shell/settings/NotePage.qml`:

```qml
import QtQuick
import qs.common

Page {
    id: page
    name: "Note"
    Setting {
        title: "Note in the bar"; words: "text reminder sticky"      // words: what else the search should find it by
        tip: "A right click in the bar removes it"
        Button { visible: NoteState.text !== ""; filled: true; text: "Clear"; onClicked: NoteState.set("") }
        below: [
            Field { width: parent.width; hint: "Write something"; text: NoteState.text; onAccepted: t => NoteState.set(t) },
            Label { visible: NoteState.error !== ""; text: NoteState.error; color: Theme.urgent; font.pixelSize: Theme.smallPx }
        ]
    }
}
```

it needs a place in the list on the left, in `shell/settings/Settings.qml` (here as a tab of "Overview"):

```qml
{ name: "Overview", icon: "overview", pages: ["Overview", "Date and time", "Note"] }
```

and in the window, next to the others in `shell/settings/SettingsWindow.qml`:

```qml
NotePage { query: root.query }
```

nothing else is needed for the search: `bin/settings-list` reads `name`, `title`, `words` and `tip` from the file.

**5. the key**, in `hypr/keys.lua`:

```lua
bind("MOD + CTRL + G", "Clear the note", run(bin .. "note clear"))
```

**6. install and look:** `./install.sh`, then `journalctl --user -u hyprdots-shell -b | tail`. if the bar does not come back, the last lines name the file and line. see [debugging](debugging.md).

**7. finish it:** the note is something personal, so it belongs into the backup: add its path to a group in `PATHS` in `bin/backup`. then describe the new files in these documents, `./check code` tells you which are missing.

## more recipes

### a switch that is a setting in theme.conf
for everything that hyprland or a generated config needs to know.
1. add the line with its default to `theme/theme.conf`: `MY_THING="on"`. the installer adds it to installed copies by itself
2. in `theme/apply.sh`: check it (`one_of MY_THING on off`), give it a lower-case name (`my_thing=$(bool "$MY_THING")`) and add that to the list `vars`
3. use `{{my_thing}}` in the template that needs it, for example `theme/templates/theme.lua` (then it is `T.my_thing` in lua) or `shell.json` (then it is `Theme.t.my_thing` in qml)
4. change it from a page: `Run.job(["theme-set", "MY_THING", on ? "on" : "off"], "", null)`

### a dropdown below the bar
1. write `shell/drop/MyMenu.qml`, a `Column` with a `width`
2. give it a name in the list `source` in `shell/drop/DropWindow.qml`
3. open it from a bar item: `onClicked: Drops.toggle("mymenu", this, QsWindow.window.screen)`, and `active: Drops.name === "mymenu"` keeps the item lit

### a menu to choose from
`shell/menu/Menus.qml` has them all. a menu is a name, a prompt and rows, `MenuWindow.qml` does the rest: `{ text, side, icon or glyph, run: () => … }`. at the top of that file is what a row can have.

### something that runs in the background
1. a script that waits for something and never ends on its own
2. `units/hyprdots-mything.service`, copy a short one like `hyprdots-clipboard.service`
3. add it to the line with `systemctl --user -q enable` in `install.sh`

### a palette
copy one from `theme/palettes`, change the name and the colours. it shows up in the settings by itself. see [theme](theme.md#palettes).

### a program that should follow the theme
a template in `theme/templates`, a `render` line in `theme/apply.sh` and a wrapper. see [theme](theme.md#programs-that-follow-the-theme).

### a package it needs
add it to `packages`, so `setup` installs it and `install.sh` says when it is missing. if only one feature needs it, do not: let the page say what to install (like the noise filter in `SoundPage.qml`), and name it as optional in [install](install.md#optional-packages).

## before you are done

- [ ] `./install.sh` ends with "Installed and running."
- [ ] nothing new in `journalctl --user -u hyprdots-shell -b` and `hyprctl configerrors`
- [ ] it can be used without a mouse
- [ ] it looks right with another palette and a round look (settings, appearance)
- [ ] the script does something sensible without arguments, with wrong ones, and when the program it needs is not there
- [ ] what is personal is in the backup (`PATHS` in `bin/backup`)
- [ ] `./check` finds nothing wrong
