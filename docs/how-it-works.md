# how it all fits together

which parts there are, how they talk to each other, and where to find them.

one idea explains most of it: **the shell only shows things, small scripts do the work.** every button in the settings, the bar and the menus runs a script in `bin/`, and you can run the same script in a terminal to see what is wrong.

- [the big picture](#the-big-picture)
- [from login to desktop](#from-login-to-desktop)
- [what happens when you press a key](#what-happens-when-you-press-a-key)
- [what happens when you click something](#what-happens-when-you-click-something)
- [what happens when the theme changes](#what-happens-when-the-theme-changes)
- [updates and going back](#updates-and-going-back)
- [sound](#sound)
- [which file does what](#which-file-does-what)
- [where things are saved](#where-things-are-saved)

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

| folder | |
|---|---|
| `theme/` | theme.conf, apply.sh, palettes, looks, templates |
| `hypr/` | hyprland config in lua |
| `shell/` | the quickshell part |
| `bin/` | scripts |
| `units/` | systemd user services, they only run with hyprland |
| `system/` | two helpers that run as root: power presets and charge limit |
| `wrappers/` | make terminal, neovim and viewers use this theme, only in this session |
| `tests/` | what `./check` runs, see [testing](testing.md) |

## from login to desktop

```mermaid
sequenceDiagram
    participant L as login screen (sddm)
    participant H as hyprland
    participant S as systemd
    participant Q as shell (qs)
    L->>H: starts it
    H->>H: ~/.config/hypr/hyprland.lua loads<br/>keys, session, input, gestures,<br/>monitors, windows, look
    H->>S: start hyprland-session.target
    S->>S: hyprdots-session: gtk theme on
    S->>Q: hyprdots-shell: bar and menus
    S->>S: wallpaper, idle, lid, night,<br/>clipboard, guard
    Note over S: at logout the target stops, and<br/>hyprdots-session puts the gtk settings<br/>from before back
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
    u --> hold["offers to pause updates, or the<br/>next one brings the new versions back"]
```

everything is in one file, `bin/updates`. it needs nothing but python and pacman, so it also works on a text console when the desktop does not start.

## sound

```mermaid
flowchart LR
    app["a program"] --> eq["equaliser<br/>hyprdots_eq"] --> out["the output in use"]
    mic["the microphone in use"] --> noise["noise filter<br/>hyprdots_mic"] --> call["a call, a recording"]
```

both are filters of pipewire in a process of their own (`hyprdots-equaliser`, `hyprdots-microphone`), and only run when they are switched on. they are marked as `filter.smart`, so wireplumber puts them in front of whichever device is in use. the chosen device itself stays the same, so volume keys and menus do not notice. `bin/sound` writes their config and changes values while they run.

playing on several devices is something else: a `combine-sink` that `bin/outputs` makes.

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
| charger plugged in or out | `notifications/Popups.qml` | `lid`, `charger`, `presets` | upower, `/sys`, laptop-power |
| battery menu | `drop/Quick.qml` | `laptop`, `presets`, `brightness`, `night` | `/sys`, laptop-power |
| camera, microphone, recording signs | `common/Privacy.qml`, `bar/Indicators.qml` | `watch-devices` | pipewire, `/proc` |
| phones, sticks, drives in the bar | `common/External.qml`, `drop/PluggedList.qml`, `bar/Indicators.qml` | `plugged` | gvfs and udisks, like thunar |
| keyboard training | `menu/Training.qml`, `menu/TrainingPanel.qml` | `keys` | hyprland |
| wallpaper that changes by itself | `common/Rotate.qml` | `wallpaper auto`, `idle` when locking | awww |
| hidden windows | `common/Windows.qml`, `bar/Hidden.qml` | | hyprland |
| search (`mod+space`) | `menu/SearchPanel.qml`, `menu/EmojiGrid.qml` (its list: `menu/emoji.json`, made by `emoji-list`) | `search`, `clip`, `keys`, `settings-list` | your files, cliphist |
| launcher, window switcher, power menu, clipboard | `menu/Menus.qml`, `menu/MenuWindow.qml` | `power`, `lock`, `clip` | hyprland, systemd |
| timers | `common/Countdown.qml`, `drop/TimerList.qml`, `bar/Indicators.qml` | | kept in the state folder of quickshell |
| low battery warning | `notifications/LowBattery.qml` | | upower |
| zoom | | `hypr/keys.lua` | hyprland |
| text and qr codes from the screen | `menu/TextPicker.qml` | `shot live`, `read-text` | tesseract, zbar |
| screenshots, recording | `menu/CapturePanel.qml`, `menu/AreaPicker.qml` | `shot`, `record`, `share-picker`, `read-text` (the text in a picture) | grim, gpu-screen-recorder, tesseract, zbar (qr codes) |
| notifications | `notifications/` | | |
| overview of workspaces | `overview/Overview.qml` | | hyprland |
| volume and brightness display | `osd/Osd.qml` | `brightness` | |
| password window | `polkit/Password.qml` | | polkit |
| settings window | `settings/SettingsWindow.qml`, the list on the left is in `settings/Settings.qml` | | |
| settings: overview | `settings/OverviewPage.qml` | `system` | systemd, `/sys` |
| settings: wi-fi, bluetooth, firewall and vpn | `WifiPage.qml`, `BluetoothPage.qml`, `SecurityPage.qml`, what they know is in `NetState.qml`. the lists are the ones from the bar | `wifi`, `bluetooth`, `network` | networkmanager, bluez, firewalld, systemd-resolved |
| settings: hotspot and tethering | `SharingPage.qml`, `QrCode.qml` | `sharing` | networkmanager |
| settings: screen | `SettingsWindow.qml`, `Screens.qml`, `KeepIt.qml` | `laptop`, `screens`, `screen-try`, `night` | hyprland, hyprsunset |
| settings: sound | `SoundPage.qml`, `EqBand.qml`, `common/Tone.qml` | `sound` | pipewire, through `hyprdots-equaliser` and `hyprdots-microphone` |
| settings: default programs, startup | `DefaultsPage.qml`, `StartupPage.qml` | `defaults`, `startup` | `~/.config/hyprland-mimeapps.list`, `~/.config/autostart`, systemd |
| settings: do not disturb | `NoticesPage.qml`, `notifications/Notices.qml` | | kept in the state folder of quickshell |
| settings: notifications | `PastNoticesPage.qml`, `PastList.qml`, `notifications/Notices.qml` | | kept in the state folder of quickshell |
| settings: clipboard | `ClipsPage.qml`, `Clips.qml`, `PastList.qml` | `clip` | cliphist |
| settings: mouse and touchpad, keyboard | `PointerPage.qml`, `KeyboardPage.qml`, `ControlState.qml`, `common/Languages.qml` | `controls`, `pointer` | theme.conf, `hypr/input.lua` |
| settings: gestures | `GesturesPage.qml`, `ControlState.qml` | `controls`, `hypr/gestures.lua` | hyprland, theme.conf |
| settings: date and time | `TimePage.qml` | `clock`, `theme-set` | systemd-timedated |
| settings: connected devices | `ConnectedPage.qml`, `drop/PluggedList.qml` | `devices`, `plugged` | `/sys/bus/usb`, gvfs, bluez |
| phone: screen, camera, sound, photos | `common/Phone.qml`, `drop/PhoneControls.qml`, `settings/PhonePage.qml` | `phone`, `plugged` | scrcpy, adb, gvfs, pipewire |
| settings: webcam | `WebcamPage.qml` | `webcam` | v4l2, ffmpeg |
| settings: printing, scanning | `PrintingPage.qml`, `ScanningPage.qml` | `printing`, `scan`, `paper.py` | cups, sane |
| settings: power and fans, sleep and lid | `SettingsWindow.qml`, `Editor.qml`, `FanCurve.qml` | `presets`, `charge`, `sleep-set` | laptop-power, hypridle |
| settings: battery | `BatteryPage.qml`, `ChargeGraph.qml` | `battery`, `charge` | upower, `/sys` |
| settings: monitor, graphics memory | `MonitorPage.qml`, `MemoryPage.qml` | `stats`, `laptop` | `/proc`, `/sys` |
| settings: disk space, drives | `DrivesPage.qml`, `UsagePage.qml` | `storage` | udisks |
| settings: backup | `BackupPage.qml`, `BackupState.qml`, `FolderTree.qml` | `backup` | tar, zstd, gpg |
| settings: updates, past updates, restore points | `UpdatesPage.qml`, `HistoryPage.qml`, `PointsPage.qml`, `PlanCard.qml` | `updates` | pacman |
| settings: wallpaper and colours, look, fonts, animations | `SettingsWindow.qml`, `LookPage.qml`, `FontsPage.qml`, `MotionPage.qml` | `look`, `theme-set`, `palettes`, `fonts`, `wallpaper`, `wallpaper-colours` | `theme/apply.sh` |
| settings: keybinds | `KeysPage.qml`, `KeyRecorder.qml` | `keys` | hyprland, `hypr/keys.lua` |

in the background, started by `units/` (what they have in common is in `hyprland-session.target`, they stop together at logout):

| unit | runs | for |
|---|---|---|
| `hyprdots-session` | `bin/session` | gtk theme at login, back to what it was at logout |
| `hyprdots-shell` | `qs` | everything you see |
| `hyprdots-wallpaper` | `awww-daemon` | wallpaper |
| `hyprdots-idle` | `bin/idle` | screen off, sleep |
| `hyprdots-lid` | `bin/lid` | what shutting the lid does, locking before sleep |
| `hyprdots-lock` | `bin/lock-screen` | lock screen, comes back if it crashes |
| `hyprdots-night` | `bin/night` | night light |
| `hyprdots-clipboard` | `bin/clip` | clipboard history |
| `hyprdots-equaliser`, `hyprdots-microphone` | `bin/sound` | equaliser and noise filter, only when they are on |
| `hyprdots-guard` | waits for hyprland to end | cleans up if it crashes |

parts that many others use: `shell/common/Theme.qml` (colours and sizes), `shell/common/Steer.qml` (the keyboard: it looks for everything that can be clicked inside it, so a new page or button needs nothing. its first lines say how an item can take part in its own way), `shell/common/KeyHelp.qml` (the shortcuts behind `ctrl+/`, each window passes its own list), `shell/common/Run.qml` (starts scripts), `shell/common/Laptop.qml` (battery, brightness, presets), `bin/lib.sh` (used by nearly every bash script).

## where things are saved

| what | where |
|---|---|
| look, fonts, bar, night light hours | `~/.config/hyprdots/theme/theme.conf` |
| your own looks, palettes, wallpapers | `~/.config/hyprdots/looks`, `theme/palettes`, `walls` |
| calendars | `~/.local/share/hyprdots/calendars`, damaged files in `removed` |
| restore points, waiting updates, held packages | `~/.local/state/hyprdots` |
| what goes into a backup | `~/.local/state/hyprdots/backup.json` |
| settings from before a backup was restored | `~/.local/state/hyprdots/before-restore` |
| sleep and lid | `~/.config/laptop-sleep.conf` |
| power presets | `~/.config/laptop-presets` |
| what the charger changes | `~/.config/hyprdots/charger.conf` |
| last choices of the panels, reminders, notification history | `~/.local/state/quickshell/by-shell` |
| clipboard history, and when each thing was copied | `~/.cache/cliphist` |
| which program opens what | `~/.config/hyprland-mimeapps.list`, your own choices in `~/.config/hyprdots/defaults.list` |
| programs that start at login | `~/.config/autostart` |
| equaliser and noise filter | `~/.local/state/hyprdots/sound.json` |
| external screens | `~/.config/hyprdots/screens.json` |
| your shortcuts | `~/.config/hyprdots/keys.json` |
| phone: choices, what is known about it, which photos were copied | `~/.config/hyprdots/phone.json`, `~/.local/state/hyprdots/phones.json`, `phone-photos.json` |
| the last five versions before an install | `~/.config/hyprdots-backup-<date>` |

## next

- [the shell](shell.md), [hyprland](hyprland.md), [theme](theme.md) and [scripts](scripts.md) in detail
- [debugging](debugging.md) when something is broken
- [adding features](adding.md) with a complete example
