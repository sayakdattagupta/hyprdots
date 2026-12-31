# the shell

everything you see except the windows: bar, menus, settings, notifications, overview. it is one program, [quickshell](https://quickshell.org), that reads the qml files in `shell/`.

you need to know some [qml](https://doc.qt.io/qt-6/qmlapplications.html): things have properties, a property can be a formula (a *binding*) and follows by itself when something in it changes.

- [how it starts](#how-it-starts)
- [folders and names](#folders-and-names)
- [running scripts](#running-scripts)
- [colours, fonts, sizes](#colours-fonts-sizes)
- [building blocks](#building-blocks)
- [pages of the settings](#pages-of-the-settings)
- [the keyboard](#the-keyboard)
- [talking to hyprland](#talking-to-hyprland)
- [traps](#traps)
- [every file](#every-file)

## how it starts

`units/hyprdots-shell.service` runs `qs --path ~/.config/hyprdots/shell`, which loads `shell.qml`. that file only lists the parts: a `Bar` for every screen, the notifications, the password window, the dropdowns, the overview, and the settings and calendar, which are loaded when they open and take no memory before.

if it crashes, systemd starts it again within a second. programs you started from it go on, because they were started by hyprland (see below).

## folders and names

- each folder is a module: `import qs.common` makes everything in `shell/common` available. a file is a component with the name of the file
- a file that begins with `pragma Singleton` exists once and is used by its name: `Theme.accent`, `Run.job(…)`. this is where state lives that several places show
- **a name may only exist once in all folders** that are imported together. two files with the same name replace each other without an error. the exceptions `Hidden` and `Wifi` (in `bar/` and `drop/`) are the reason why `Bar.qml` imports `qs.drop` under another name

## running scripts

`shell/common/Run.qml` is the only way out:

| call | for |
|---|---|
| `Run.job(["wifi", "json"], stdin, (ok, text) => …)` | a script from `bin/` whose answer is needed. `text` is all of its output, or the last line of its error |
| `Run.script("power", "lock")` | a script from `bin/`, without an answer |
| `Run.command(["thunar", path], folder)` | any program |
| `Run.terminal(["btop"], folder)` | in your terminal |
| `Run.task([…])` | in a small terminal that floats on top, for everything with `sudo` |

the last four go through hyprland, so what they start is not a child of the shell and survives its restart. `job` is a child, because the shell waits for it.

for a slider use `Sender`: it runs one command at a time and always with the newest value, so dragging never lags behind.

a page usually looks like this:

```qml
property var s: ({})
onVisibleChanged: if (visible) load()          // only look while somebody looks
Component.onCompleted: if (visible) load()
function load(): void { Run.job(["clock", "json"], "", (ok, text) => { if (ok) try { s = JSON.parse(text) } catch (e) {} }) }
```

## colours, fonts, sizes

`Theme` has everything from `theme.conf` and the palette, and changes while you watch. never write a colour or a font into a file.

| | |
|---|---|
| colours | `bg`, `fg`, `fgDim`, `muted`, `accent`, `onAccent` (text on the accent), `accent2`, `overlay`, `surface`, `urgent`, `warn`, `ok`, `hover`, `card`, `popup`, `Theme.alpha(colour, 0.5)` |
| text | `font`, `fontPx`, `smallPx` |
| shape | `radius`, `radiusSmall`, `round` (are there round corners at all), `gap`, `border` |
| movement | `fade`, `slow` (milliseconds, 0 when animations are off), `curve` |
| signs | `Theme.ic.wifi`, from `theme/icons`. always with a plan b: `Theme.ic.wifi ?? ""` |
| other | `Theme.time(date)` (12 or 24 hours), `Theme.t.<name>` for anything else in `generated/shell.json` |

## building blocks

from `shell/common`, so everything looks and behaves the same:

```qml
Label { text: "Text" }
Button { filled: true; text: "Do it"; onClicked: … }
SureButton { label: "Delete"; onConfirmed: … }                       // asks "Really delete?" first
Toggle { on: s.on ?? false; onToggled: on => … }
Choices { options: [{ value: "a", text: "A" }]; value: s.x; onChosen: v => … }     // few options, next to each other
Pick { label: "Paper"; options: …; value: …; onChosen: v => … }                    // more, folded away
Slider { from: 0; to: 100; value: s.x; onMoved: v => …; onReleased: v => … }       // on a page: wheel: false
Field { hint: "Name"; onAccepted: text => … }
```

for windows: `Panel` is a box with background, line and shadow. `Overlay` is such a box in the middle of the screen that takes the keyboard. `Entry` (in `drop/`) is a line in a list with "···" for more, `Head` a heading with a switch. `FindList` (in `settings/`) is a long list with a search field.

a switch does not switch itself: it says what the user wants, a script does it, and then the page reads again what is true. so a switch never shows something that did not happen.

## pages of the settings

```qml
Page {
    name: "Date and time"                       // must be in Settings.qml
    Setting {
        title: "Time zone"                      // short. what the search shows
        about: s.synced ? "" : "Not in step"    // only for a state or a warning
        tip: "Shown when the pointer rests on the title"
        words: "clock city utc"                 // more words for the search
        available: s.can ?? true                // false: not there at all
        Button { … }                            // on the right
        below: […]                              // under it, as wide as the card
    }
}
```

- a page is always loaded, but only `visible` when it is open or the search finds something on it. do nothing while it is not visible
- `bin/settings-list` reads `name`, `title`, `words`, `tip` and `about` out of the text of the files. write them as plain strings, not as formulas, if the search should know them
- when something opens further down, `Settings.unfolded(item)` scrolls to it
- text: labels are short, no sentences that explain. the explanation goes into `tip`

## the keyboard

`Steer` is wrapped around the content of every window. it finds everything that can be clicked by itself, so a normal button needs nothing. for more an item can have:

| | |
|---|---|
| `function steer(event): bool` | gets the keys first while it is chosen. return true if it used the key |
| `property bool nokeys: true` | is left out, with everything inside |
| `property bool sideways: true` | only left, right and tab lead there |
| `property bool bare: true` | shows by itself that it is chosen, no frame |

a `MouseArea` is pressed by calling `clicked(null)`. so a handler that reads `mouse` needs its own `steer`.

shortcuts of a window are listed in its `keys` or `help` and shown by `ctrl+/` (`KeyHelp.qml`). only there, never as text in the window.

a window that opens by itself (a notification, a pairing request from another device) must not take the keyboard. otherwise somebody who is typing would answer it by accident.

## talking to hyprland

- **keys to the shell**: `hypr/keys.lua` calls `shell("search")`, which sends the global shortcut `hyprdots:search`. in the shell a `GlobalShortcut { appid: "hyprdots"; name: "search" }` waits for it. names: `bar`, `calendar`, `capture`, `clipboard`, `keys`, `launcher`, `media-next`, `media-play`, `media-previous`, `night`, `notifications`, `notifications-answer`, `notifications-close`, `notifications-last`, `overview`, `power`, `search`, `settings`, `show-brightness`, `show-microphone`, `show-volume`, `theme`, `windows`
- **from a terminal**: `qs ipc --path ~/.config/hyprdots/shell call settings open Sound`. there is `settings open <page>` and `calendar open <what>`
- **to hyprland**: `Hyprland.dispatch("hl.dsp.focus({ workspace = 2 })")`, or `hyprctl eval '<lua>'`
- **what happens there**: `Connections { target: Hyprland; function onRawEvent(event) { … } }`, with `event.name` and `event.data`
- layers are called `hyprdots-bar`, `-drop`, `-menu`, `-capture`, `-area`, `-overview`, `-notifications`, `-osd`, `-password`, `-pair`, `-keep` and `-away`. `hyprctl layers` shows which are there

## traps

mistakes that are easy to make and hard to find:

- **one broken file stops the whole shell.** look at the log after every change
- `//` in the middle of a line swallows the rest of it, also the closing brackets
- in a `Repeater`, a click that changes the list destroys the button in the middle of its own handler. copy what you need into constants first: `const p = page, v = modelData`
- a `Repeater` over a javascript list makes everything anew when the list changes, and what was being typed is lost. use `ScriptModel` with names or ids, and look the rest up
- `onTextChanged`: properties bound to the text still have the old value. react to the property you use
- qt's javascript has no `flat()` and no `flatMap()`, regular expressions have no `\p{L}`, and `sort` does not keep equal things in order
- a method must not be called `escape`, that name is taken, and the shell does not load
- objects made with `createObject(null)` are thrown away at any moment. give them a parent
- an item must not decide its own `visible` from the `visible` of its children
- `expireTimeout` of a notification is in milliseconds
- a `ScreencopyView` in a window that is destroyed crashes quickshell. `Overview.qml` empties itself first

## every file

the first comment of each file, so you find the right one.

### common/ (for everybody)

| file | what it is |
|---|---|
| `Button.qml` | text that lights up under the pointer. filled: looks like a button |
| `Choices.qml` | a few options next to each other, the chosen one is filled. options: [{ value, text }] |
| `Countdown.qml` | timers from the search: "timer 10m", "timer 1h30 pasta", "timer 18:30 call". They survive a restart of the shell |
| `External.qml` | phones, sticks and drives that are plugged in. bin/plugged does the work, the kernel says when to look |
| `Field.qml` | a text field. `hint`, `hidden` for passwords, `accepted(text)` on enter, `grab()` puts the cursor in |
| `Hints.qml` | ctrl+/ shows or hides the shortcuts of the window you are in, everywhere at once. Drawn by KeyHelp |
| `KeyCap.qml` | one key, drawn like a key |
| `KeyHelp.qml` | the shortcuts of a window, for its bottom left corner: [[["Ctrl", "T"], "Skin tone"], ...]. Only what one would not guess. |
| `Label.qml` | text in the desktop font. use this instead of `Text` |
| `Languages.qml` | the languages of the keyboard: which there are, and which one is on |
| `Laptop.qml` | everything the scripts know about the laptop. Looks only while something shows it |
| `Look.qml` | put this into anything that shows Laptop.s, so it is only read while it can be seen |
| `Media.qml` | what is playing: puts together the sound of a program, its player controls and its window |
| `Outputs.qml` | playing on several devices at once, see bin/outputs |
| `Overlay.qml` | a box in the middle of the focused screen. Escape or a click beside it closes it |
| `Panel.qml` | the box every menu, dropdown and notification is drawn in: background, line, shadow and how it moves |
| `Pick.qml` | a setting with its choices folded away. options: [{ value, text }] |
| `Phone.qml` | what can be done with an Android phone on the cable. bin/phone does the work |
| `Privacy.qml` | who is using the microphone, the camera and the screen right now |
| `Room.qml` | how wide something may get, so that buttons and choices fit into narrow windows |
| `Rotate.qml` | another wallpaper after a while |
| `Run.qml` | starts programs through Hyprland, so they are not children of the shell and survive its restart |
| `Sender.qml` | for sliders: runs one command at a time, always with the newest value, so dragging never lags behind |
| `Slider.qml` | drag, click or scroll. moved() while it changes, released() when you let go |
| `Steer.qml` | everything inside it can be used with the keyboard. It finds what can be clicked by itself, a new page has to do nothing. |
| `SureButton.qml` | asks once more before it does something. The question goes away by itself |
| `Theme.qml` | everything from generated/shell.json, which theme/apply.sh writes. Follows changes by itself |
| `Toggle.qml` | a switch: `on`, `toggled(on)`. it does not change by itself, set `on` from what is true |
| `Tone.qml` | equaliser and noise filter. bin/sound does the work, this tells it when another output is used |
| `WindowButtons.qml` | the corner of our own windows: hide, beside or floating, close |
| `Windows.qml` | hiding windows and bringing them back, and how our own windows open: floating, or beside the others |

### bar/ (the bar)

| file | what it is |
|---|---|
| `Bar.qml` | the bar, one for each screen. the list `known` turns the names in `BAR_MODULES` into files |
| `BarItem.qml` | symbol and text in the bar, with clicks and scrolling |
| `BarLabel.qml` | text in the bar, which can have its own font and size |
| `Battery.qml` | charge, opens `drop/Quick.qml` |
| `Bell.qml` | only there when there is something to read, or when notifications are held back |
| `BluetoothState.qml` | opens `drop/Buds.qml` |
| `Clock.qml` | time, in the format of `CLOCK_FORMAT` |
| `Cpu.qml` | processor in percent, only with `cpu` in `BAR_MODULES` |
| `Hidden.qml` | only there while windows are hidden. One comes back at once, more are shown as a list |
| `Indicators.qml` | only there while something listens, watches or records, or is plugged in |
| `Island.qml` | a piece of the bar with its own background. In the full and floating bar the background belongs to the bar |
| `Memory.qml` | memory, only with `memory` |
| `Power.qml` | opens the power menu |
| `Reading.qml` | a number read from a file now and then. Only exists when BAR_MODULES asks for it |
| `Storage.qml` | free space, only with `filesystem` |
| `Title.qml` | title of the window in use |
| `Tray.qml` | symbols of programs |
| `Volume.qml` | volume, opens `drop/Sound.qml` |
| `Wifi.qml` | name of the network, opens `drop/Wifi.qml` |
| `Workspaces.qml` | the numbers on the left |

### drop/ (dropdowns below the bar, and what they need to know)

| file | what it is |
|---|---|
| `AppSound.qml` | one program that makes sound: what it plays, its controls, its volume and its own mute button |
| `Away.qml` | while the bar or a notification has the keyboard: a click anywhere else gives it back |
| `Buds.qml` | bluetooth: switch and devices. the settings use the same list |
| `CompanyForm.qml` | a network where everyone has a user name: at work, or eduroam. uuid: a saved one gets a new login |
| `DropWindow.qml` | the window below the bar that holds the open dropdown. The rest of the screen, not the bar, closes it |
| `Drops.qml` | which dropdown is open, and below what |
| `Entry.qml` | one line of a list: symbol, name, note on the right, and "···" that opens what is below it |
| `Head.qml` | heading, with a switch on the right if it has one |
| `Hidden.qml` | the hidden windows, a click brings one to this workspace |
| `Month.qml` | the calendar below the clock: a month, the chosen day and a line to add something |
| `Nets.qml` | joins networks. Lives longer than the dropdown, so the answer is not lost when that is closed |
| `NightControls.qml` | night light: switch (or off, fixed and auto), and how warm |
| `Notes.qml` | notifications that were not put away yet |
| `PairWindow.qml` | the code while a Bluetooth device is being paired. When the other device began, the keyboard is left alone: nobody should say yes by typing |
| `Pairing.qml` | connects and pairs. Lives longer than the dropdown |
| `PhoneControls.qml` | what can be done with the phone, for the bar and the settings |
| `PluggedList.qml` | what is plugged in: a click opens its files |
| `Portal.qml` | networks that want a login on a web page, in a hostel or hotel. NetworkManager finds out, bin/portal opens the page |
| `PrivacyList.qml` | what the indicators in the bar stand for |
| `Quick.qml` | quick settings below the battery |
| `Sound.qml` | outputs, programs that play, microphone |
| `Status.qml` | a line for what is happening, red when it went wrong |
| `TimerList.qml` | the timers that are running |
| `VolumeLine.qml` | mute, slider and percentage of one device or program |
| `Wifi.qml` | wi-fi: switch, networks, passwords. the settings use the same list |

### menu/ (menus in the middle of the screen)

| file | what it is |
|---|---|
| `AreaPicker.qml` | an area of the screen, chosen with the keyboard: arrows move it, with shift they change its size, with ctrl in single steps |
| `CapturePanel.qml` | picture or video, of what, with which sound. Everything goes with everything, and it remembers the last choice |
| `EmojiGrid.qml` | emoji and characters in rows, under their groups. The list comes from bin/emoji-list |
| `MenuRow.qml` | one line of a menu, see MenuWindow for what it can show. { head: "Files" } is a heading |
| `MenuWindow.qml` | a list to pick from, opened with `present({ name, prompt, rows() })`. what a row can have is at the top of the file |
| `Menus.qml` | launcher, window switcher and power menu: all of them are lists in the same window |
| `TextPicker.qml` | text and QR codes on the screen or in a picture, to choose from before anything is copied |
| `Training.qml` | what can be asked in the keyboard training, and how well it went so far |
| `TrainingPanel.qml` | the training itself: questions, and a board for moving |
| `SearchPanel.qml` | one search for programs, files, windows, the scratchpad and the clipboard, and it calculates. bin/search does files and sums |

### settings/ (the settings)

| file | what it is |
|---|---|
| `BackupPage.qml` | choosing, making, checking and restoring a backup |
| `BackupState.qml` | the backup that is running. goes on when the page is closed |
| `BatteryPage.qml` | charge, history and health of the battery |
| `BluetoothPage.qml` | the same list as in the bar. It only looks for new devices when asked, that can disturb the sound of what is connected |
| `ChargeGraph.qml` | the charge over time. entries: [[time, percent, state]], the oldest first. The pointer shows a moment |
| `Clips.qml` | everything that was copied, for its page in the settings. bin/clip does the work |
| `ClipsPage.qml` | the clipboard history |
| `ConnectedPage.qml` | everything that is plugged in or connected |
| `ControlState.qml` | mouse, touchpad and keyboard. bin/controls changes theme.conf and Hyprland, the new values come back through the theme |
| `DefaultsPage.qml` | which program opens what |
| `DrivesPage.qml` | drives with their free space, health and temperature |
| `Editor.qml` | everything a power preset of your own sets |
| `EqBand.qml` | one band of the equaliser: drag it, or press Enter and use up and down |
| `FanCurve.qml` | eight points to drag: temperature to the right, fan speed up. The red line is the least the firmware allows |
| `FindList.qml` | a long list with a search field. items: [{ value, text, note, more }], more: only for the search |
| `FolderTree.qml` | folders with a box in front of each, which can be on, off or partly on |
| `FontsPage.qml` | a font and a size for each place. Without its own, a place follows the desktop |
| `FormLine.qml` | a line inside a card: text on the left, what can be changed on the right |
| `GesturesPage.qml` | what the fingers do on the touchpad. hypr/gestures.lua recognises them and says so here |
| `Graph.qml` | the last minute of one or two readings, newest on the right |
| `HistoryPage.qml` | every change pacman made, from its log. Any of them can be taken back |
| `KeepFor.qml` | how long something is kept, in days |
| `KeepIt.qml` | after a risky screen change. bin/screen-try does the counting, this only asks |
| `KeyRecorder.qml` | waits for new keys and says which ones were pressed |
| `KeyboardPage.qml` | languages, caps lock, compose key, repeat |
| `KeysPage.qml` | every key, as Hyprland has it bound right now |
| `LookCard.qml` | a look in small: its colours, corners, gaps, border and bar in front of the wallpaper |
| `LookPage.qml` | looks, shape, bar, transparency, blur |
| `LookSlider.qml` | a setting of the look with a slider: shows the change while you drag, saves it when you let go |
| `LookState.qml` | the look that is set, the saved ones, and trying values before they are saved |
| `MemoryPage.qml` | how the built-in memory is split between graphics and the system |
| `Meter.qml` | how full something is. parts: [{ size, color }], or one value |
| `Minutes.qml` | minutes to pick from, or a number of your own. 0 is never |
| `MonitorPage.qml` | what the laptop is doing right now. Only measured while this page can be seen |
| `MotionPage.qml` | animations |
| `NetState.qml` | what the network pages show: the connection, firewall, DNS, VPN and saved networks. bin/network and bin/wifi do the work |
| `NoticesPage.qml` | quiet hours, and what each program may show |
| `OverviewPage.qml` | what needs attention, updates, battery health, storage, about this laptop |
| `Page.qml` | a page. shown when `Settings.page` is its name, or when the search finds something on it |
| `PastList.qml` | a history that can be searched, sorted out and deleted. Used for notifications and for the clipboard |
| `PastNoticesPage.qml` | the notification history |
| `PhonePage.qml` | the phone: what to do with it, USB debugging, quality and camera |
| `PlanCard.qml` | what going back would change, before anything happens |
| `PointerPage.qml` | touchpad and mouse |
| `PointsPage.qml` | lists of package versions to go back to |
| `PrintingPage.qml` | printers: find, add, options and what is waiting. bin/printing does the work |
| `QrCode.qml` | white with a margin, phones need that. rows: text of 0 and 1 |
| `ScanArea.qml` | the glass of the scanner, small, with a frame around what is scanned. Drag to draw a new one, or drag its inside, edges and corners |
| `ScanningPage.qml` | scanning: page after page, then all of it as one PDF or as pictures. bin/scan does the work |
| `Screens.qml` | screens that are plugged in. Each one is remembered by its name |
| `SecurityPage.qml` | firewall, DNS and VPN. bin/network does the work |
| `Seen.qml` | tells NetState that a page is being looked at |
| `Setting.qml` | one setting, as a card. Shown on its own page, and wherever the search finds it |
| `Settings.qml` | which page is open, the list on the left, and `show(page)`, `reveal(page, title)`, `unfolded(item)` |
| `SettingsWindow.qml` | the window: list, tabs, search, and the pages screen, power and fans, sleep and lid, wallpaper and colours |
| `SharingPage.qml` | a hotspot from this laptop, and internet from a phone. bin/sharing does the work |
| `SoundPage.qml` | devices, noise filter, equaliser |
| `StartupPage.qml` | what starts when you log in |
| `System.qml` | what the pages about the system share: updates, and a look for new ones once a day |
| `TimePage.qml` | time zone and clock |
| `UpdatesPage.qml` | what is waiting, and holding packages back |
| `UsagePage.qml` | what takes the space, and a way through the folders |
| `WebcamPage.qml` | the picture of the camera. only on while it is asked for |
| `WifiPage.qml` | the connection, the same list as in the bar, and the options of saved networks. Everything rarer is in NetworkManager's own editor |

### notifications/

| file | what it is |
|---|---|
| `Card.qml` | one notification on the screen |
| `LowBattery.qml` | tells when the battery gets low: at 20, 10 and 5 percent, once each until it is plugged in again. upower switches the laptop off at 2 |
| `Notices.qml` | takes notifications from programs and keeps them. The dropdown shows the ones that were not put away, the settings all of them |
| `Popups.qml` | notifications in the corner next to the bar, on the screen in use |

### calendar/

| file | what it is |
|---|---|
| `AddPanel.qml` | events from a file, or a calendar that is read from an address and stays up to date |
| `CalendarList.qml` | which calendars there are: show or hide them, name, colour, remove |
| `CalendarWindow.qml` | the calendar window |
| `Dates.qml` | days and events for the dropdown and the window. bin/calendar does the work, a day is always "2026-12-31" |
| `EventForm.qml` | one event: new, to change, or only to read when its calendar comes from an address |
| `EventLine.qml` | one event in a list: its calendar's colour, title, time and place |
| `MonthPick.qml` | jump to any month: the buttons, the wheel or typing change the year. The arrow keys lead to the months |
| `MonthTitle.qml` | "December 2026", a click opens the choice of months |
| `MonthView.qml` | a month in the window. Events that last longer are bars across the days |
| `Turner.qml` | the wheel or two fingers, one step at a time. Put it below what it belongs to, clicks go through |
| `WeekView.qml` | seven days with their hours |

### osd/

| file | what it is |
|---|---|
| `Osd.qml` | shows the new value after a volume, brightness or keyboard light key |

### overview/

| file | what it is |
|---|---|
| `Overview.qml` | every workspace of this screen with its windows. Click one to go there, drag a window to move it |

### polkit/

| file | what it is |
|---|---|
| `Password.qml` | asks for your password when a program wants to do something as root |

also in there: `menu/match.js` (how well a typed text fits an entry), `menu/emoji.json` (made by `emoji-list`).
