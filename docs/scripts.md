# scripts

every script in `bin/`, what it takes and what it is for. all of them can be used in a terminal: `~/.config/hyprdots/bin/<name>`. most show their usage when they get nothing.

the text in the boxes comes from the first lines of each script.

## how they behave

- **answers** go to stdout: json with the word `json`, a sentence for the user otherwise
- **errors** go to stderr, and the exit code is not 0. the shell shows the last line as it is, so it is written for a person
- **secrets** (passwords, addresses of calendars) are read from stdin
- **root**: only what changes the system needs it. it asks once through `pkexec`, or opens a terminal with `sudo`
- the shell calls them with `Run.job(["wifi", "up", name], stdin, (ok, text) => …)`, see [the shell](shell.md#running-scripts)
- they find their folder themselves, so a copy in `~/hyprdots/bin` works on the files of `~/hyprdots`

to see what a page gets: `~/.config/hyprdots/bin/network json | jq`


contents: [the shared part](#the-shared-part), [theme and look](#theme-and-look), [controls and keys](#controls-and-keys), [screen](#screen), [power](#power), [sound](#sound), [network and bluetooth](#network-and-bluetooth), [capture and clipboard](#capture-and-clipboard), [programs and files](#programs-and-files), [system](#system)

## the shared part

these are read by other scripts, not run.

### lib.sh

used by nearly every bash script. gives them the folders `$ROOT`, `$GEN`, `$CONF`, `$STATE`, `$RUN` and:

| function | does |
|---|---|
| `fail <text>` | writes the text to stderr and ends with 1. the shell shows it to the user |
| `say <title> <tag> [<text>]` | a short notification, one with the same tag replaces the last |
| `conf_get <NAME>`, `conf_set <NAME> <value>` | one value of theme.conf, quoted properly |
| `recall <name>`, `remember <name> <value>` | what is remembered in `~/.local/state/laptop-menu`: refresh rate, night light |
| `resolves`, `online` | are names found, is there a way out over ipv4 |
| `wifi_password`, `set_wifi_password`, `wifi_code` | a wi-fi password read, written over stdin, or as a qr code |

### pictures.sh

for `shot`, `record` and `portal`: where pictures and videos go, `snapshot` (all screens at one moment, a picture is cut out of that later, so no menu can be in it) and `open_file`

### sleep-conf.sh

the settings for sleep and lid with their defaults, read from `~/.config/laptop-sleep.conf`

### paper.py

for `printing` and `scan`: finds devices in the network through systemd-resolved, and speaks ipp

## theme and look

### look

```
usage: look <json | apply <name> | set <NAME> <value>... | save <name> | update <name> | rename <old> <new> | delete <name>>
A look is a set of values from theme.conf. The included ones are in theme/looks, your own in ~/.config/hyprdots/looks
```

saves to theme.conf and runs `theme/apply.sh`

### theme-set

```
usage: theme-set <NAME> <value> [<NAME> <value>...]   changes theme.conf and applies it
```

the simplest way to change one line of theme.conf. if `apply.sh` refuses the value, the old file comes back

### palettes

```
prints every palette with a few of its colours as JSON, for the theme page
```

### fonts

```
usage: fonts [json]   the installed fonts that have latin letters, as JSON with whether every letter is as wide as the others
```

### wallpaper

```
usage: wallpaper [restore | next | random | set <file> | auto <lock|time>]
  auto is for changing by itself, see WALLPAPER_CHANGE in theme.conf. "time" prints in how many seconds to ask again
```

uses `awww`. pictures are in `~/.config/hyprdots/walls`

### wallpaper-colours

```
usage: wallpaper-colours [<picture>]     makes theme/palettes/wallpaper.palette from the wallpaper, or from this picture. Does nothing if it is up to date
The background stays black. The accent is the colour that stands out most, everything else is tuned to it and has to be readable
```

`apply.sh` runs it when the palette is `wallpaper`. colours are worked out in oklab, so all of them look equally bright

### session

```
usage: session <start | theme | stop>
  GTK reads its settings from dconf, which other desktops share: set here at login, put back at logout
```

run by `hyprdots-session.service`. what gtk had before is kept in `~/.local/state/hyprdots/gtk-before`

## controls and keys

### controls

```
usage: controls set <NAME> <value> [<NAME> <value>...]   mouse, touchpad and keyboard, at once and for good. The names are in theme.conf
       controls layouts                                  all keyboard languages
       controls next                                     the next one of yours
       controls first                                    the first one, for typing passwords
```

validates, writes theme.conf, then `REINPUT()` in hyprland takes it over without a reload. when hyprland refuses it, the old file comes back

### pointer

```
usage: pointer <touchpad|mouse> <-1 to 1> [keep]   changes the speed at once, "keep" also saves it
```

while a slider is dragged only hyprland is told, `keep` writes theme.conf

### keys

```
usage: keys [json]                           every shortcut, as Hyprland has it right now
       keys set <what> <keys>... [--take]    other keys for one of them, like: keys set Overview "MOD + O" "MOD + SHIFT + O". None: it is off
                                             a combination that is used already is refused, --take takes it from there
       keys reset [<what>]                   back to what came with hyprdots, for one or for all
       keys add <name> <command> [<keys>]    a shortcut of your own. Without keys it is only for gestures and the search. keys remove <name>
MOD is the main key, set as MOD in theme.conf. Your changes are in ~/.config/hyprdots/keys.json
```

asks hyprland, so it is always what is really set. gestures are added from theme.conf

## screen

### brightness

```
usage: brightness [up | down | <5-100>]   without a value: print it. Never goes below 5%, 0 would be a black screen
```

### night

```
usage: night [off | on | auto | <1000-6500> | preview <K>]   without anything: print it
  on goes back to what it was before, auto is warm between NIGHT_START and NIGHT_END from theme.conf
```

`hyprsunset` does it, with a profile that is made here

### screens

```
usage: screens json | screens set <description> <place | mode | scale> <value> | screens forget <description>
How external screens are arranged. Remembered by the screen's own name, so each one comes back as you left it
```

saved in `~/.config/hyprdots/screens.json`, and as `screens.lua` for hyprland

### screen-try

```
usage: screen-try <scale <number> | refresh <Hz> | keep | undo | scales>
Tries a screen setting. It goes back by itself after 15 seconds unless "keep" comes, even if the shell cannot be seen.
```

`shell/settings/KeepIt.qml` asks, but the countdown is here, so it works even if nothing can be seen

### laptop

```
usage: laptop <state | readings | refresh [low|<Hz>] | keyboard [off|<level>] | graphics-memory <number>>
  state and readings print JSON for the shell
```

`state` is for the settings and the battery menu, `readings` for what changes all the time. also the refresh rate, keyboard light and graphics memory

## power

### presets

```
usage: presets effects <name> <on|off>, or presets <json | current | apply <name> | change <name> <setting> <value> | create <name> <copy of> | rename <old> <new> | delete <name>>
       presets switch                     the charger came or went: changes to the preset chosen for that, and prints its name
       presets charger <setting> <value>  what to change to. on: on, off. battery: keep or a preset. plugged: before or a preset
                                          battery_refresh, plugged_refresh: preset or Hz. battery_keyboard, plugged_keyboard: preset, off or a level
Power presets. Own ones are files in ~/.config/laptop-presets.
```

`laptop-power` (root) applies them and checks every value itself

### charge

```
usage: charge [<20-100> | off | once | is-once]   without anything: print the saved limit
```

`battery-charge-limit` keeps it over a restart

### battery

```
usage: battery [day | week]     the battery and its history as JSON, for the settings. The history is kept by upower
```

from upower

### charger

```
usage: charger <changed | start>     switches the power preset when the charger came or went (see "presets charger"), and says so. "start" says nothing
The power is what goes into the battery. What the laptop uses at the same time is not measured anywhere
```

called by `lid`. the message is shown at once, and again with the preset and the power as soon as the battery draws a steady one

### sleep-set

```
usage: sleep-set <setting> <value> | sleep-set awake <on|off>   see bin/sleep-conf.sh for the settings
```

### idle

```
usage: idle <run | screen-off | screen-on | sleep | awake>
  run     starts hypridle with the times for the current power source (hyprdots-idle.service)
  sleep   called by hypridle when the sleep time is up; waits while sound is playing
```

writes a config for `hypridle` with the times for the current power source

### lid

```
usage: lid run
Reacts to the lid, locks before the laptop sleeps, and when the charger comes or goes it gives hypridle new times and calls bin/charger.
Waits for messages from logind and UPower, nothing here looks around on a timer.
```

### lock

```
usage: lock [wait]   locks the screen. With "wait" it returns once the screen really is locked
```

### lock-screen

```
run by hyprdots-lock.service, which starts it again after a crash
```

`hyprlock` with the generated config

### power

```
usage: power <lock | logout | sleep | reboot | shutdown>   does it at once, the menus ask first
```

### power-menu

```
power menu for when the shell is not running
```

with `fuzzel`

### power-test

```
usage: power-test [minutes]        measures what the laptop draws from the battery, 5 minutes if not told otherwise
       power-test results          shows what was measured so far
For a fair comparison: same preset, brightness, refresh rate and open programs, then hands off.
```

## sound

### outputs

```
usage: outputs <set <device> [<device>...] | off>
  set plays on all of these at once, each keeps its own volume. pactl list short sinks shows their names
The faster devices wait for the slowest one (Bluetooth), so there is no echo
```

a `combine-sink` of pipewire called `hyprdots_multi_a` or `_b`

### sound

```
usage: sound json                             the equaliser and the noise filter, as they are set
       sound noise <on|off|0-100>             takes noise out of the microphone. The number is how strict it is
       sound eq <device> <on|off>             an equaliser for this output, every device has its own
       sound eq <device> <10 numbers> [keep]  in dB, from 31 Hz to 16 kHz. Heard at once, "keep" also saves them
       sound follow <device>                  the output has changed: use what is set for this one
       sound wanted|run <eq|noise>            for the services hyprdots-equaliser and hyprdots-microphone
Both are filters of PipeWire. WirePlumber puts them between the programs and whichever device is in use
```

saved in `~/.local/state/hyprdots/sound.json`. see [sound filters](how-it-works.md#sound)

### watch-devices

```
Tells the shell who uses the camera, sets it to the mains frequency here, and when the keyboard light was changed with its own key.
Prints one JSON object per change. Sleeps until the kernel reports something, nothing is polled.
```

runs as long as the shell, `common/Privacy.qml` reads it

## network and bluetooth

### wifi

```
usage: wifi <saved | up <name> | join <name> [hidden]>
  join reads the password from stdin (empty if open), so it never shows up in the process list
       wifi json                                 the saved networks and their options
       wifi auto|prefer <uuid> <on|off>          connect by itself, take it before others
       wifi address <uuid> auto                  the address comes from the router
       wifi address <uuid> <address> <router>    always the same one. Undone if there is no internet with it
       wifi password|copy|code <uuid>            show it, copy it, or as a QR code
       wifi forget <uuid>
       wifi company                              a network with user names. Reads JSON from stdin, see company()
```

### network

```
usage: network json                          what the settings show
       network dns <auto|cloudflare|quad9|google|adguard|own> [addresses] [all]     for this network, or for all saved ones
       network encrypt <on|off|setup>        encrypted DNS. setup switches on systemd-resolved once, it asks for the password
       network place <public|home>           what the firewall lets in on this network
       network firewall <on|off>             asks for the password, like the next two
       network allow|refuse <service or port/tcp>
       network vpn <up|down|auto|manual|delete> <uuid>
       network vpn import <file>             WireGuard (.conf) or OpenVPN (.ovpn)
       network vpn login <uuid> <user>       reads the password from stdin
```

### sharing

```
usage: sharing json                               what the settings show
       sharing hotspot <on|off>                   next to a Wi-Fi connection this asks for the password, once until the next restart
       sharing hotspot set <name> <auto|bg|a>     reads the new password from stdin, an empty one is kept
       sharing hotspot code                       the QR code phones can scan, as rows of 0 and 1
       sharing link <connect|disconnect> <device>       a phone or a cable
       sharing link <first|spare> <device>        use it before Wi-Fi, or only without
       sharing link <give|take> <device>          give this laptop's internet to what is on the cable, or take it from there
```

### portal

```
usage: portal open [address]    the page where a network wants a login, in the browser. Without an address it is looked for
       portal find              only prints it
```

### bluetooth

```
usage: bluetooth on   pairing is in bluetooth-agent, everything else is done by the shell itself
```

### bluetooth-agent

```
usage: bluetooth-agent pair <address> <name>    finds a device, pairs, trusts and connects it
       bluetooth-agent visible                  lets others find and pair this laptop, for three minutes or until stdin closes
Prints one line of JSON for everything the shell has to show or ask. It answers on stdin with yes, no or the code
```

the shell starts it for as long as something is being paired. its lines: `{"ask": "confirm", "name", "code"}` (or `accept`, `pin`, `number`, `type`), `{"gone": true}`, `{"paired": name}`, `{"done": true, "text"}`

## capture and clipboard

### shot

```
usage: shot [pick | choose | window | screen] [draw | text] [at=<x>,<y> <w>x<h> | at=<address of a window>] | shot live [<picture>] | shot done <picture>
  pick: drag an area, or click a window. choose: click a window. window: the one in use. The picture is saved, and copied unless SHOT_COPY is off
  text: only the text in it is copied, or what a QR code says. Nothing is saved
  live: choose text and QR codes on the screen or in a picture, before anything is copied
  done: only the last part, for a picture from somewhere else, like the phone
```

`grim`, `slurp`, `satty`

### record

```
usage: record <screen | area | window | camera> [sound] [voice] [nopointer] [face] [at=<area or window>] | record stop | record toggle [the same]
  a window is recorded wherever it is, also covered or on another workspace
  sound is what the laptop plays, voice is the microphone, both can be used together. face puts the webcam in a corner. The bar shows a running recording, a click there stops it
```

`gpu-screen-recorder`. what is running is in `$XDG_RUNTIME_DIR/hyprdots/recording`, the bar watches that file

### share-picker

```
the portal runs this to ask what may be shared, see xdph.conf. When bin/record has just had a window chosen the answer
is that window, once. Everything else gets the normal question
```

### read-text

```
usage: read-text <picture>          prints the text in it. Everything stays on this computer
       read-text words <picture> [<x>,<y> <w>x<h>]   where each word is, and each QR code, as JSON. Of all of it or an area
       read-text join              puts some of these words back together, as they were laid out. They come over stdin
       read-text languages          the installed ones as JSON, and which one is used
       read-text language <code>    use this one from now on. English is always read along with it
More languages: install tesseract-data-<code>, for example jpn, hin or ben.
```

`tesseract`

### pick-color

```
click anywhere, the colour is copied as #rrggbb
```

`hyprpicker`

### clip

```
usage: clip <watch | json | history | show <id> | copy <id> | text <text> | picture <file> | delete <id>... | older <days> | wipe>
Clipboard history. What a password manager marks as secret is never stored.
cliphist does not know when something was copied, that is kept in a file next to its database: id, seconds, and a ~ if it was there before
```

`cliphist`

## programs and files

### open

```
usage: open <file | folder>      with the program that belongs to it, see ~/.config/hyprland-mimeapps.list
```

### defaults

```
usage: defaults json                which program opens what, and what else could
       defaults set <kind> <id>     id: name of a .desktop file. "-" goes back to the one that came with hyprdots
       defaults types               every file type there is, with its endings
       defaults one <type> <id>     for a single one: image/png, .xyz for an ending nobody knows yet, or magnet: for links.
                                    "-" goes back. Instead of a program also: "run <command>"
       defaults files [<folder>]    opens the file manager
       defaults write               makes ~/.config/hyprland-mimeapps.list from the included list and your choices
Only counts under Hyprland
```

your choices are in `~/.config/hyprdots/defaults.list`

### startup

```
usage: startup json            what starts when you log in
       startup add <id>        id: name of a .desktop file
       startup remove <id>     only the ones that were added here
       startup on|off <id>     for the ones that programs put there themselves
Only for Hyprland. systemd starts them, see /usr/lib/systemd/user-generators
```

### plugged

```
usage: plugged json            phones, sticks and drives that are plugged in
       plugged open <id>       makes its files available and prints where they are, for the file manager
       plugged eject <id>      so that it can be unplugged
It asks gvfs, like the file manager does, so both always agree
```

talks to gvfs, which handles phones (gvfs-mtp, gvfs-afc) and usb drives (udisks)

### phone

```
usage: phone json                     the phone that is plugged in, what it can do and what runs with it
       phone connect                  asks on the phone for permission, and reads what it can do
       phone start <what> [<app>]     screen, app, camera, mic, sound, record, input. stop <what> ends it, stop all ends everything
       phone apps                     what is installed on it
       phone shot                     a picture of its screen
       phone photos                   copies new photos to Pictures/Phone, no USB debugging needed
       phone webcam <on | off>        its own webcam mode, if it has one
       phone set <name> <value>       how the screen and the camera are shown
scrcpy does most of it. adb only runs while something needs it, because every program could use it too
```

`scrcpy`, `adb`. whether a phone is there and usb debugging is on comes from `/sys/bus/usb/devices`, so looking does not contact the phone. each use is a service of its own, `hyprdots-phone-<what>`, what it wrote is in `$XDG_RUNTIME_DIR/hyprdots/phone-<what>.log`. for tests, `HYPRDOTS_USB` is another folder to look in

### devices

```
usage: devices      what is connected by USB, as JSON. "fixed" ones are part of the laptop
```

reads `/sys/bus/usb/devices`. drives and phones come from `plugged`, their field `usb` says which entry here is the same thing

### webcam

```
usage: webcam json                          the cameras, their sizes, and which program uses them
       webcam preview <device> <w>x<h>      the picture, for the settings: one line per frame, "f " and a jpeg in base64, "i " and JSON for
                                            the rest. A new frame only comes after a line on stdin, so nothing piles up. Ends after five minutes
Nothing is stored. HYPRDOTS_CAMERA="testsrc2=size=1280x720:rate=30" is a pretend camera for tests, then no real one is touched
```

`ffmpeg` makes the pictures, a frame is only sent when the page has drawn the last one

### search

```
usage: search              one question per line on stdin as {"n": 1, "q": "text", "files": 6}, one answer per line as JSON. For the search window
       search <text>       the same once, in a terminal. "search 15% of 240" calculates
Looks through the folders each time it starts, so nothing is stored about your files. "/" at the start searches the whole system.
```

### settings-list

```
usage: settings-list   every setting with its page and the words it is found by, as JSON. Read from the pages themselves, so new ones are in it
```

reads `name`, `title`, `words`, `tip` and `about` out of the qml with regular expressions, so write them as plain texts

### emoji-list

```
usage: emoji-list [<folder>]     makes shell/menu/emoji.json, the emoji and symbols of the search. Only needed for new emoji.
Reads the files of the packages unicode-emoji and unicode-cldr-annotations, installed or unpacked in <folder>.
```

### calendar

```
usage: calendar <events <from> <to> | reminders | look <file> | import <file> [auto|new|<calendar>] | subscribe | refresh [all]>
       calendar <save | delete> (a description in JSON on stdin) | quick <day> (text on stdin)
       calendar open [<file or address>]      shows the window, with this ready to import
       calendar <show|hide|remove> <calendar> | new <name> | name <calendar> <name> | colour <calendar> <1-6> | week <monday|sunday>
Every calendar is a plain .ics file in ~/.local/share/hyprdots/calendars. Addresses of subscribed ones are only read from stdin.
```

`calendar events` gives what the views draw. repeating events are worked out here

### fuzzel

```
the plain launcher with the theme's colours. Works without the shell
```

## system

### system

```
usage: system json | dismiss <id> | about      what the overview shows: things that need attention, battery, this laptop
```

### stats

```
usage: stats [seconds]     one JSON line of readings every second, for the monitor in the settings.
Only runs while somebody reads them, and ends by itself when nobody does.
```

fields: `cpu`, `cores`, `mhz`, `mem`, `swap`, `gpu`, `vram`, `chip` (watts), `temp`, `fans`, `disk`, `reads`, `writes`, `down`, `up`, `programs`

### storage

```
usage: storage json                 drives, their health, and what takes the space
       storage folder [<path>]      what is in a folder, the largest first
       storage largest              the largest files of yours, and the largest packages
       storage empty-bin | eject <device>
```

### updates

```
usage: updates                       in a terminal: what was updated lately, and going back to before one of them. Works on a text console too
       updates run                   installs all updates, and keeps a restore point first
       updates check [daily] | json | history | plan <where> | back <where>
       updates pause <on|off>        paused updates ask before they start, for after going back
       updates save [<name>] | delete <point> | hold|unhold <package> | daily <on|off>
<where> is before:<number from history>, only:<number>[:<package>] or point:<name of the file>
Restore points are lists of package versions, nothing else. Old versions come from pacman's cache or from archive.archlinux.org.
```

needs only python and pacman, so it works on a text console. see [updates and going back](how-it-works.md#updates-and-going-back)

### printing

```
usage: printing json                            printers, their jobs and options, for the settings
       printing find                            printers nearby: on the network, and on USB
       printing add <address> <name>            printing remove | default | resume | test <printer>
       printing set <printer> <option> <value>  printing cancel <job>
       printing print <file> [<printer>]        printing install (in a terminal, asks for your password)
Uses the standard for printers without drivers (IPP Everywhere, AirPrint). CUPS does the printing.
```

### scan

```
usage: scan devices                                       scanners nearby, as JSON
       scan options <scanner>                             what it can do, as JSON
       scan page <scanner> <dpi> <Color|Gray|Lineart> <A4|A5|A6|Letter|photo|all> [<source>]    one page, or all from the feeder
            instead of a size: <left>,<top>,<width>,<height> in millimetres. Any dpi, it scans finer and makes it smaller
       scan preview <scanner>                             everything on the glass, small and fast, to choose the area
       scan pages | turn <page> | drop <page> | move <page> <up|down> | clear
       scan save <pdf|png|jpg> [<name>]                   the pages so far, to ~/Documents/Scans
Uses SANE. Pages wait in the runtime folder until they are saved, and are gone after a restart.
```

### clock

```
usage: clock json            the time zone, and whether the clock is set over the internet
       clock zones           all time zones, with how far they are from UTC now
       clock zone <name>     asks for the password, like the next one
       clock auto <on|off>
```

systemd-timedated. changing something asks for the password

### backup

```
usage: backup save                         packs what is chosen into one encrypted file in ~/Backups and reads it back to check it
       backup check <file>                 is it complete, and is the password right?
       backup look <file>                  what is in it. "inside [<folder>]" then lists its folders
       backup restore <file> [<what>...]   everything, or only: <path>, -<path> for all but this, settings:<group>. Files go to ~/Restored
       backup programs                     installs the programs from the restored backup that are missing
       backup json | size | due | folder [<path>] | choose <path> on|off | set <group|remind|cloud|uploaded> <value> | delete <file>     for the settings
The password is asked for, or is the first line of stdin. It is not kept anywhere. Keys can be switched off, saved logins are never packed
```

`tar`, `zstd` and `gpg` (aes-256). files are in `files/`, settings in `settings/<group>/`, and `manifest.json` comes first, so `look` does not have to read all of it. progress is one line of json at a time

- a new personal setting: add its path to `PATHS`. restoring only writes to these paths
- what is never packed: `LOCKED` (folders), `LOGIN` (names of files) and `LOGIN_INSIDE` (what a file begins with). `KEY` and `KEY_INSIDE` are only packed with the group `keys`

## for tests

some scripts look at the environment first, so they can be tried without touching the real thing:

| variable | instead of |
|---|---|
| `HYPRDOTS_PACMAN_ROOT` | the real system, for `updates` |
| `HYPRDOTS_ARCHIVE` | archive.archlinux.org |
| `HYPRDOTS_SYSTEMCTL` | systemctl, for `idle` and `lid` |
| `HYPRDOTS_POWER_HELPER`, `HYPRDOTS_POWER_SUPPLY` | the power helper, and `/sys/class/power_supply` |
| `HYPRDOTS_MINUTE` | how many seconds a minute has, for `idle` |
| `HYPRDOTS_SECOND` | how many seconds a second has, for `charger` |
| `HYPRDOTS_CHARGE_FILES`, `HYPRDOTS_CHARGE_SAVED` | the charge limit |
| `HYPRDOTS_CUPS_PORT` | the port of the print server |
| `HYPRDOTS_CAMERA` | the real camera, for `webcam`. a source for ffmpeg like `testsrc2=size=1280x720:rate=30` |
| `HYPRDOTS_RNNOISE` | the plugin for the noise filter |
| `HYPRDOTS_RECORDER`, `HYPRDOTS_VIDEO`, `HYPRDOTS_DRM`, `HYPRDOTS_KBD`, `HYPRDOTS_UMA`, `HYPRDOTS_MEMINFO` | the recorder, camera, screen, keyboard light and memory |

more in [testing](testing.md).
