# how it all fits together

a map for repairing things yourself. the diagrams are plain text ([mermaid](https://mermaid.js.org)), github draws them.

one idea explains most of it: **the shell only shows things, small scripts do the work.** every button in the settings, the bar and the menus runs a script in `bin/`, and you can run the same script in a terminal to see what is wrong.

- [the big picture](#the-big-picture)
- [from login to desktop](#from-login-to-desktop)
- [what happens when you press a key](#what-happens-when-you-press-a-key)
- [what happens when you click something](#what-happens-when-you-click-something)
- [what happens when the theme changes](#what-happens-when-the-theme-changes)
- [updates and going back](#updates-and-going-back)
- [which file does what](#which-file-does-what)
- [where things are saved](#where-things-are-saved)
- [repairing something](#repairing-something)

## the big picture

```mermaid
flowchart TB
    you(["you"])
    hypr["<b>hyprland</b><br/>windows and keys<br/>hypr/*.lua"]
    shell["<b>the shell</b> (quickshell)<br/>bar, menus, settings, notifications<br/>shell/"]
    units["<b>systemd</b><br/>starts the parts, restarts them<br/>units/"]
    bin["<b>scripts</b><br/>do the work<br/>bin/"]
    system["<b>the system</b><br/>networkmanager, bluez, pipewire,<br/>cups, firewalld, pacman, /sys"]
    look["<b>theme</b><br/>theme.conf, apply.sh<br/>writes generated/"]
    apps["<b>programs</b><br/>alacritty, neovim, gtk, mpv"]

    you -- "keys" --> hypr
    you -- "clicks" --> shell
    hypr -- "opens menus" --> shell
    hypr -- "at login" --> units
    units --> shell
    units --> bin
    shell -- "runs" --> bin
    bin -- "answers in json" --> shell
    bin --> system
    bin -- "changes the look" --> look
    look -.-> apps
    look -. "colours, fonts, sizes for<br/>hyprland and the shell too" .-> shell
```

and how a change gets there:

```mermaid
flowchart LR
    repo["<b>~/hyprdots</b><br/>you change things here"] -- "./install.sh" --> live["<b>~/.config/hyprdots</b><br/>this is what runs"]
    live -- "keeps the old one" --> backup["~/.config/hyprdots-backup-..."]
```

## from login to desktop

```mermaid
sequenceDiagram
    participant L as login screen (sddm)
    participant H as hyprland
    participant S as systemd
    participant Q as shell (qs)
    L->>H: starts it
    H->>H: ~/.config/hypr/hyprland.lua loads<br/>keys, session, input, monitors, windows, look
    H->>S: start hyprland-session.target
    S->>S: hyprdots-session: gtk theme on
    S->>Q: hyprdots-shell: bar and menus
    S->>S: wallpaper, idle, lid, night,<br/>clipboard, guard
    Note over S: at logout the target stops, and<br/>hyprdots-session puts i3's gtk settings back
```

the keys are loaded first, so a mistake in another part never takes them away. if a part fails, hyprland shows the error, and `alt+ctrl+enter` still opens a terminal.

## what happens when you press a key

```mermaid
flowchart LR
    key["a key"] --> keys["hypr/keys.lua"]
    keys -- "programs, scripts" --> run["bin/shot, bin/lock, alacritty, ..."]
    keys -- "windows" --> hypr["hyprland itself"]
    keys -- "bar, menus, settings" --> there{"is the bar there?"}
    there -- yes --> global["hyprdots:search, hyprdots:settings, ..."] --> shortcut["GlobalShortcut in the shell<br/>mostly shell/menu/Menus.qml"]
    there -- no --> planb["plan b without the shell<br/>bin/fuzzel, bin/power-menu"]
```

## what happens when you click something

the firewall switch as an example. all pages work like this.

```mermaid
sequenceDiagram
    participant U as you
    participant P as shell/settings/SecurityPage.qml
    participant R as shell/common/Run.qml
    participant B as bin/network
    participant F as firewalld
    U->>P: click the switch
    P->>R: Run.job(["network", "firewall", "on"])
    R->>B: starts the script
    B->>F: asks for the password, switches it on
    alt it worked
        B-->>P: exit code 0
    else it did not
        B-->>P: the last line of the error, shown in red
    end
    P->>B: network json
    B-->>P: how things are now
```

there are three ways to run something, all in `Run.qml`: `job` waits for an answer, `script` starts something and lets it go, `task` opens a floating terminal (for everything with sudo).

## what happens when the theme changes

```mermaid
flowchart LR
    ui["settings: theme, look, fonts"] --> look["bin/look, bin/theme-set"]
    you["you, with an editor"] --> conf
    look --> conf["theme/theme.conf"]
    conf --> apply["theme/apply.sh"]
    pal["theme/palettes/*.palette<br/>colours"] --> apply
    tpl["theme/templates/*<br/>configs with {{placeholders}}"] --> apply
    apply --> gen["generated/"]
    gen --> a["theme.lua"] --> hypr["hyprland"]
    gen --> b["shell.json"] --> shell["shell/common/Theme.qml"]
    gen --> c["alacritty.toml, nvim/, mpv/, zathura/, swayimg.lua"] --> w["wrappers/ start these<br/>programs with them"]
    gen --> d["gtk/, icons/, session.env"] --> s["bin/session theme"] --> gtk["gtk programs, libreoffice"]
    gen --> e["hyprlock.conf, fuzzel.ini"]
```

`generated/` is written again each time. never change anything in there, change the template.

## updates and going back

```mermaid
flowchart TB
    daily["once a day, or check"] --> copy["private copy of the package lists<br/>~/.cache/hyprdots/pacman"] --> waiting["what is waiting"]
    waiting --> update["update"] --> point
    point["restore point: a text file with<br/>all package versions"] --> syu["sudo pacman -Syu"] --> log

    log["/var/log/pacman.log<br/>every change ever made"] --> history["history"]
    history -- "today's versions, with every<br/>change since then taken back" --> want["the versions you want"]
    mine["your own restore points"] --> want
    want --> diff["compare with what is installed"] --> plan["shows the plan,<br/>nothing has changed yet"]
    plan --> cache{"is the old version in<br/>/var/cache/pacman/pkg?"}
    cache -- yes --> u["sudo pacman -U"]
    cache -- no --> archive["archive.archlinux.org"] --> u
    archive -- "not there either" --> stop["stops, changes nothing"]
    u --> hold["hold them, so the next<br/>update leaves them alone?"]
```

everything is in one file, `bin/updates`. it needs nothing but python and pacman, so it also works on a text console when the desktop does not start.

## which file does what

| what you see | file in `shell/` | script in `bin/` | what it talks to |
|---|---|---|---|
| bar | `bar/Bar.qml` and one file per part | | |
| clock, calendar | `drop/Month.qml`, `calendar/` | `calendar` | .ics files |
| sound menu | `drop/Sound.qml`, `common/Outputs.qml` | `outputs` | pipewire |
| wi-fi, bluetooth menus | `drop/Wifi.qml`, `drop/Buds.qml` | `wifi`, `bluetooth`, `bluetooth-agent` | networkmanager, bluez |
| code while pairing | `drop/PairWindow.qml`, `drop/Pairing.qml` | `bluetooth-agent` | bluez |
| login pages of networks | `drop/Portal.qml` | `portal` | networkmanager finds out, the browser opens it |
| wi-fi with user names | `drop/CompanyForm.qml` | `wifi company` | networkmanager, certificates in `~/.local/share/hyprdots/certificates` |
| battery menu | `drop/Quick.qml` | `laptop`, `presets`, `brightness`, `night` | `/sys`, laptop-power |
| camera, microphone, recording signs | `common/Privacy.qml`, `bar/Indicators.qml` | `watch-devices` | pipewire, `/proc` |
| phones, sticks, drives in the bar | `common/External.qml`, `drop/PluggedList.qml`, `bar/Indicators.qml` | `plugged` | gvfs and udisks, like thunar |
| hidden windows | `common/Windows.qml`, `bar/Hidden.qml` | | hyprland |
| search (`alt+space`) | `menu/SearchPanel.qml`, `menu/EmojiGrid.qml` (its list: `menu/emoji.json`, made by `emoji-list`) | `search`, `clip`, `keys`, `settings-list` | your files, cliphist |
| launcher, window switcher, power menu, clipboard | `menu/Menus.qml`, `menu/MenuWindow.qml` | `power`, `lock`, `clip` | hyprland, systemd |
| timers | `common/Countdown.qml`, `drop/TimerList.qml`, `bar/Indicators.qml` | | kept in the state folder of quickshell |
| low battery warning | `notifications/LowBattery.qml` | | upower |
| zoom | | `hypr/keys.lua` | hyprland |
| screenshots, recording | `menu/CapturePanel.qml`, `menu/AreaPicker.qml` | `shot`, `record`, `share-picker`, `read-text` (the text in a picture) | grim, gpu-screen-recorder, tesseract, zbar (qr codes) |
| notifications | `notifications/` | | |
| overview of workspaces | `overview/Overview.qml` | | hyprland |
| volume and brightness display | `osd/Osd.qml` | `brightness` | |
| password window | `polkit/Password.qml` | | polkit |
| settings window | `settings/SettingsWindow.qml`, the list on the left is in `settings/Settings.qml` | | |
| settings: overview | `settings/OverviewPage.qml` | `system`, `backup` | systemd, `/sys` |
| settings: wi-fi, bluetooth, security | `WifiPage.qml`, `BluetoothPage.qml`, `SecurityPage.qml`, what they know is in `NetState.qml`. the lists are the ones from the bar | `wifi`, `bluetooth`, `network` | networkmanager, bluez, firewalld, systemd-resolved |
| settings: sharing | `SharingPage.qml`, `QrCode.qml` | `sharing` | networkmanager |
| settings: screen | `SettingsWindow.qml`, `Screens.qml`, `KeepIt.qml` | `laptop`, `screens`, `screen-try`, `night` | hyprland, hyprsunset |
| settings: sound | `SoundPage.qml`, `EqBand.qml`, `common/Tone.qml` | `sound` | pipewire, through `hyprdots-equaliser` and `hyprdots-microphone` |
| settings: default programs, startup | `DefaultsPage.qml`, `StartupPage.qml` | `defaults`, `startup` | `~/.config/hyprland-mimeapps.list`, `~/.config/autostart`, systemd |
| settings: notifications | `NoticesPage.qml`, `notifications/Notices.qml` | | kept in the state folder of quickshell |
| settings: pointer, keyboard | `PointerPage.qml`, `KeyboardPage.qml`, `ControlState.qml`, `common/Languages.qml` | `controls`, `pointer` | theme.conf, `hypr/input.lua` |
| settings: gestures | `GesturesPage.qml`, `ControlState.qml` | `controls`, `hypr/gestures.lua` | hyprland, theme.conf |
| settings: date and time | `TimePage.qml` | `clock`, `theme-set` | systemd-timedated |
| settings: printing, scanning | `PrintingPage.qml`, `ScanningPage.qml` | `printing`, `scan`, `paper.py` | cups, sane |
| settings: power, sleep and lid | `SettingsWindow.qml`, `Editor.qml`, `FanCurve.qml` | `presets`, `charge`, `sleep-set` | laptop-power, hypridle |
| settings: battery | `BatteryPage.qml`, `ChargeGraph.qml` | `battery`, `charge` | upower, `/sys` |
| settings: monitor, graphics memory | `MonitorPage.qml`, `MemoryPage.qml` | `stats`, `laptop` | `/proc`, `/sys` |
| settings: storage | `DrivesPage.qml`, `UsagePage.qml` | `storage` | udisks |
| settings: updates | `UpdatesPage.qml`, `HistoryPage.qml`, `PointsPage.qml`, `PlanCard.qml` | `updates` | pacman |
| settings: theme, look, fonts, animations | `SettingsWindow.qml`, `LookPage.qml`, `FontsPage.qml`, `MotionPage.qml` | `look`, `theme-set`, `palettes`, `fonts`, `wallpaper` | `theme/apply.sh` |
| settings: pointer, keybinds | `SettingsWindow.qml`, `KeysPage.qml` | `pointer`, `keys` | hyprland |

in the background, started by `units/`:

| unit | runs | for |
|---|---|---|
| `hyprdots-session` | `bin/session` | gtk theme at login, back to i3's at logout |
| `hyprdots-shell` | `qs` | everything you see |
| `hyprdots-wallpaper` | `awww-daemon` | wallpaper |
| `hyprdots-idle` | `bin/idle` | screen off, sleep |
| `hyprdots-lid` | `bin/lid` | what shutting the lid does, locking before sleep |
| `hyprdots-lock` | `bin/lock-screen` | lock screen, comes back if it crashes |
| `hyprdots-night` | `bin/night` | night light |
| `hyprdots-clipboard` | `bin/clip` | clipboard history |
| `hyprdots-guard` | waits for hyprland to end | cleans up if it crashes |

parts that many others use: `shell/common/Theme.qml` (colours and sizes), `shell/common/Steer.qml` (the keyboard: it looks for everything that can be clicked inside it, so a new page or button needs nothing. its first lines say how an item can take part in its own way), `shell/common/KeyHelp.qml` (the shortcuts behind `ctrl+/`, each window passes its own list), `shell/common/Run.qml` (starts scripts), `shell/common/Laptop.qml` (battery, brightness, presets), `bin/lib.sh` (used by nearly every bash script).

## where things are saved

| what | where |
|---|---|
| look, fonts, bar, night light hours | `~/.config/hyprdots/theme/theme.conf` |
| your own looks, palettes, wallpapers | `~/.config/hyprdots/looks`, `theme/palettes`, `walls` |
| calendars | `~/.local/share/hyprdots/calendars` |
| restore points, waiting updates, held packages | `~/.local/state/hyprdots` |
| sleep and lid | `~/.config/laptop-sleep.conf` |
| power presets | `~/.config/laptop-presets` |
| last choices of the panels, reminders, notification list | `~/.local/state/quickshell/by-shell` |
| which program opens what | `~/.config/hyprland-mimeapps.list` |
| the last five versions before an install | `~/.config/hyprdots-backup-<date>` |

## repairing something

1. **find the file** in the table above.
2. **look at the errors**
   - shell: `journalctl --user -u hyprdots-shell -b`, a mistake is shown with file and line
   - a background part: `journalctl --user -u hyprdots-night -b`
   - hyprland: `hyprctl configerrors`
3. **run the script by hand.** most explain themselves without anything behind them, and `json` shows what the page gets: `~/.config/hyprdots/bin/network json | jq`
4. **change it in `~/hyprdots`**, not in `~/.config/hyprdots`, that copy is replaced by the next install. then run `./install.sh`. it checks the hyprland config and that the bar shows up
5. **go back** if it got worse
   - to the last commit: `git restore <file>`, then `./install.sh`
   - to before the last install: `cp -a ~/.config/hyprdots-backup-<date>/hyprdots/. ~/.config/hyprdots/`, then `alt+shift+r`

if the bar and menus are gone, these still work: `alt+enter` terminal, `alt+shift+d` launcher, `alt+escape` power menu, `alt+shift+r` restart the shell, `ctrl+alt+shift+e` log out. without any desktop: `ctrl+alt+f3` and log in there.

things that have gone wrong before:
- two files in `shell/` with the same name in different folders can replace each other, without an error. give new ones a name of their own
- a `//` comment in the middle of a line in qml swallows the brackets behind it
- a page that does not load takes the whole shell with it, so look at the log after each change
- after a qt update quickshell can crash until its package is rebuilt, `journalctl` says so. going back under `updates` helps until then
- hyprland changes its config options now and then, `hyprctl configerrors` names the line
