dotfiles for my laptop running hyprland on arch: a dark, square desktop with its own bar, menus and settings, made with [quickshell](https://quickshell.org). everything (colours, fonts, gaps, blur, animations, scaling, wallpaper) is set from one file, `theme/theme.conf`, and `theme/apply.sh` generates the configs for every app from the templates in `theme/templates`. the settings window changes the same file while you watch.

this is the successor of [i3dots](https://github.com/sayakdattagupta/i3dots). both can be installed side by side and you pick one on the login screen, neither touches the files of the other.

font used is [JetBrains Mono Nerd Font](https://github.com/ryanoasis/nerd-fonts) (falls back to [Fantasque Sans Mono](https://github.com/belluzj/fantasque-sans) if it isn't installed)

### instructions
on a fresh arch with a normal user, sudo and internet:
```
git clone https://github.com/sayakdattagupta/hyprdots.git ~/hyprdots
cd ~/hyprdots && ./setup
```
then restart and choose "Hyprland" on the login screen. `setup` installs the packages, copies the configs, switches on the login screen, network and bluetooth, sets up the power presets and the battery charge limit if the laptop has them, and gives the login screen the same theme. it asks for your password. `./setup --show` only lists what it would do, and `./setup packages`, `services`, `laptop` or `login` does a single part

if arch is running already and you only want the desktop:
- install what is listed in `packages`: `sudo pacman -Syu --needed $(grep -v '^#' packages)`
- run `./install.sh` (backs up what it replaces to `~/.config/hyprdots-backup-<date>` first, the last five are kept). it does not need sudo, and says so when something is missing or not switched on
- log out, choose "Hyprland" on the login screen and log back in

later:
- running `./install.sh` again updates everything but keeps your installed `theme.conf`. use `./install.sh --fresh` to replace that with the one from the repository too
- if i3dots is installed, the first run takes over its fonts, scale, wallpaper and bar settings. the power presets and the charge limit are the same in both

optional: dnsmasq, iw, qrencode and wireless-regdb (hotspot, qrencode also for sharing wi-fi as a code), usbmuxd (internet from an iphone), gvfs-afc (files of an iphone), noise-suppression-for-voice (microphone without noise), firewalld (firewall), networkmanager-openvpn (openvpn files, wireguard works without), pavucontrol (mixer), nm-connection-editor, neovim, fastfetch, firefox

### moving to a new system
- `~/.config/hyprdots/bin/backup save` packs what is yours into one file: settings, looks, palettes, wallpapers, calendars, sleep and lid, power presets, the charge limit and the list of installed programs. with `--network` also wi-fi with its passwords, vpns and the firewall
- copy the file to another drive. it is not encrypted, so keep it private
- on the new system, `./setup <file>` instead of `./setup` brings everything back, and asks whether to install your other programs too
- not in it: documents, browser profiles and the settings of other programs

### theming
- `alt+shift+t` opens the palettes and wallpapers, `alt+shift+p` all settings. there is a search field, just type
- or edit `~/.config/hyprdots/theme/theme.conf` and run `~/.config/hyprdots/theme/apply.sh`
- a **look** is everything except the wallpaper: palette, gaps, borders, shadows, transparency, blur, bar and animations. `ink` is the default, `glass` is see-through, `flat` has no effects and `classic` looks like i3dots. change anything and save it as your own
- palettes are in `theme/palettes`, copy one and change the colours to make your own. gtk 3 and 4 apps, folder icons, the terminal, neovim and the viewers all follow them
- **fonts** have their own tab next to the look: desktop, bar, programs, terminal and code, lock screen and subtitles, each with a font and a size, or the same as the desktop. a new font goes into `~/.local/share/fonts`. fonts are not part of a look, so changing the look keeps them
- `alt+shift+w` cycles through the wallpapers in `~/.config/hyprdots/walls`
- animations have a style, a curve and a speed for each kind: windows, workspaces, menus, overview
- blur has eleven variants. the last four (aurora, drops, heat, jar) move all the time and cost battery, the settings say so too

### zoom
- `alt` or `super` and the wheel makes everything around the pointer larger. without a wheel: `ctrl+alt+=` and `ctrl+alt+-`, `ctrl+alt+0` is normal again

### bar
- `BAR_MODULES` in theme.conf sets what is shown on the right and in which order (`cpu`, `memory` and `filesystem` are also available)
- click the clock for the calendar, right click shows the date with seconds
- click the volume for the sound menu, middle click mutes, right click opens the mixer, scrolling changes the volume
- click the wi-fi name to switch, join or forget networks, and the bluetooth symbol to connect, pair or forget devices. everything else about them is in the settings
- a phone, usb stick or drive that is plugged in shows up as a symbol left of the rest. click it to open its files in thunar or to eject it. on an android phone, unlock it and choose file transfer first
- a low battery tells you at 20, 10 and 5 percent. the last one stays until you plug it in, at 2 percent the laptop switches off
- click the battery for quick settings: brightness, night light, power preset, refresh rate, keyboard light and keep awake
- click the bell for the notifications so far and do not disturb. the ones about a screenshot or a recording can still open the file
- signs appear next to the volume while a program uses the **camera** or the **microphone**, while the **screen is shared**, and while a **recording** runs. click one to see which program it is, or to stop the recording

### text from the screen
- `alt+shift+o` or `super+shift+o`, then drag over any text, also in pictures and videos: it is on the clipboard. or click a window for all of it
- also as "text" in the capture panel (`alt+shift+a`), there with the keyboard too, and as a button after every screenshot
- it runs on the laptop itself, only while it reads. indents of code are kept. `l`, `1` and `I` can get mixed up, check them in commands
- **qr codes** too: drag around one and what it says is copied, a link can be opened from the notification. from a wi-fi code only the password is copied, and it stays out of the clipboard history
- another language: install `tesseract-data-jpn`, `-hin`, `-ben` and so on, then the capture panel lets you choose

### keyboard
everything can be used without a mouse. the first arrow key shows a frame around what is chosen, moving the mouse hides it
- **`ctrl+/`** shows or hides the shortcuts of the window you are in, in its bottom left corner. it stays that way until you press it again
- arrows go to the nearest thing in that direction, `tab` to the next one. `enter` or `space` presses it, `esc` leaves a text field, then closes
- on a slider, left and right change it (`shift` for bigger steps). on a point of the fan curve `enter` picks it up, the arrows move it, `enter` puts it down and `esc` undoes it
- **bar**: `alt+b` or `super+b`, then left and right. `enter` is a click, `shift+enter` a right click, `m` a middle click, up and down are the wheel
- **notifications**: `alt+ctrl+n` answers the ones on the screen. left and right choose a button, `delete` removes it. `alt+n` opens the list
- **settings**: just type to search. `tab` and `shift+tab` switch between the tabs (in a form they go to the next field, `ctrl+tab` always works), `ctrl+down` the next topic, `?` explains the setting you are at
- **calendar**: arrows choose the day, `enter` goes to its events, `n` a new one, `m` month, `w` week, `t` today
- **overview**: `tab` chooses a window, `shift` and an arrow moves it to another workspace, `delete` closes it
- **screenshots and recording**: set "select with" to keyboard (`k`). windows come as a list. an area is moved with the arrows, sized with `shift`, `ctrl` goes in single steps
- still for the mouse: picking a colour, drawing on a screenshot. a notification never takes the keyboard by itself

### search
`alt+space` or `super+space` opens one search for everything. type and press `enter`:
- **programs**, open windows and what is in the **scratchpad**, which comes to the workspace you are on
- **files** and folders by name, several words in any order. your own files come first, then hidden folders and the system. start with `/` to look through the whole system. `ctrl+enter` opens the folder, `ctrl+c` copies the path. nothing about your files is stored, it looks through the folders each time it opens
- **settings**: every single one. `enter` opens its page and shows where it is
- **keys**: type what you want to do and see its shortcut, `enter` does it right away. or type a shortcut like `alt+m` to see what it does
- the **clipboard** history, `enter` copies something again, `delete` forgets it
- **sums**: `(12+8)*3.5`, `15% of 1,240`, `80+15%`, `20% off 80`, `2^10`, `sqrt(2)`, `sin(30°)`, `17 mod 5`, `0xff`. `enter` copies the result
- **emoji** and characters like `→ ₹ ½ ≈` have a tab of their own, or type `:` first: `:laugh`, `:degree`. `enter` copies it, `ctrl+t` changes the skin tone. for new emoji install `unicode-emoji` and `unicode-cldr-annotations`, then run `bin/emoji-list`
- **timers**: `timer 10m`, `timer 1h30 pasta`, `timer 18:30 call`. `timer` alone shows the running ones. the time left is in the bar, click it to add a minute or stop. a sleeping laptop does not ring, it tells you when it wakes up
- `tab` switches between everything and only one kind. without typing, files shows the newest ones
- in a terminal: `~/.config/hyprdots/bin/search`

### calendar
- click the clock for the month: arrows change the day, the wheel changes the month, and a click on the name of the month lets you jump to any month and year. type `15:00 dentist` or `3pm-4pm call` in the line below to add something to the chosen day, without a time it takes the whole day
- `mod+t`, `enter` in the small one, or "calendar" in the launcher opens the window with a month and a week view. click an event to change it, double click a day (or click an hour in the week) for a new one. keys: arrows, `page up` and `page down`, `t` today, `n` new, `m` month, `w` week
- events can repeat, have a place, notes and a reminder. a reminder is a notification, do not disturb holds it back
- **import**: open an `.ics` file, drop it on the window, or choose it under "add calendar". the `.zip` from google calendar works as it is. importing the same calendar again only adds what is new or changed
- **subscribe** to an address (`https://` or `webcal://`, like the secret ical address of google calendar) to have a calendar that stays up to date. it is read every three hours and cannot be changed from here, nothing is sent back
- everything is stored as normal `.ics` files in `~/.local/share/hyprdots/calendars`, one for each calendar, so any other program can read them. a removed calendar goes to the bin
- in a terminal: `~/.config/hyprdots/bin/calendar`

### hiding windows
- `alt+m` (or `super+m`) hides any window, also dialogs. a sign next to the workspaces shows how many are hidden, a click brings one back as it was, or shows the list when there are more. `mod+minus` and the search bring them back too
- the settings and the calendar have buttons in the corner: hide, beside the other windows or on top of them (it is remembered), and close. their shortcut also brings them back when they are hidden or on another workspace

### sound
- every program that plays something is listed with the title of the video or song, player buttons, its own volume and a mute button
- **multiple outputs** sends the sound to more than one output at once, for example two pairs of earbuds, or the speakers and a tv. tick the devices, each keeps its own volume. the slider at the top and the volume keys change all of them together
- faster devices wait for the slowest one, so they stay together. this uses the delay that a device reports, and some bluetooth devices report too little
- a device that disconnects joins again when it comes back. when none is left the sound returns to a normal output
- in a terminal: `~/.config/hyprdots/bin/outputs set <device> <device>` and `outputs off`

### screenshots and recording
- `print` or `alt+shift+s`: drag an area or click a window. the picture is copied and saved in `~/Pictures/Screenshots`, the notification offers to view it, draw on it or delete it
- `alt+shift+v` starts and stops recording the screen with sound, saved in `~/Videos/Recordings`
- `alt+shift+a` opens the capture panel: picture or video, of the screen, a window, an area or the webcam, with the laptop sound, the microphone, both or neither. the webcam can also go in the corner of any other recording. it remembers the last choice. arrows and `enter` are enough, or the letters `p` `v` (picture, video), `s` `w` `a` `b` (screen, window, area, webcam), `l` `m` (laptop sound, microphone), `f` (webcam in the corner), `d` (draw) and `c` (pick a colour)
- a recorded window is recorded wherever it is, also when it is covered or on another workspace. closing it ends the recording
- `alt+c` is the clipboard history, with pictures. it skips what password managers mark as secret

### files and media
- `alt+shift+enter` opens the files (thunar)
- pictures (swayimg): arrows for the next one, wheel to zoom, `e` draws on it, `c` copies it, `enter` shows the whole folder, `delete` moves it to the bin
- videos and music (mpv): `space` pauses, `f` is fullscreen. media keys and the sound menu control it too
- documents (zathura): `i` makes the pages dark, `/` searches
- word, excel, powerpoint and opendocument files open in libreoffice, `.csv` too. it follows the theme by itself, the pages stay white like on paper
- neovim: `y` copies to the clipboard, and so does selecting with the mouse or `ctrl+c` on a selection. your own `init.lua` is not touched
- which program opens what is in `~/.config/hyprland-mimeapps.list`, it only counts in this session. the copy in the repository is `theme/apps/mimeapps.list`

### programs, sound, keyboard, time
all in the settings:
- **default programs**: what opens links, pictures, pdfs and so on. `single file types` takes any ending, also ones nobody knows (`.xyz`), and links like `magnet:`, with any program or a command of your own. your choices are in `~/.config/hyprdots/defaults.list` and survive an update of hyprdots
- **startup**: programs that start when you log in, only under hyprland. in a terminal: `~/.config/hyprdots/bin/startup`
- **notifications**: quiet hours, and for each program whether it pops up, only goes to the list, or is left out. important ones always show up, unless the program is off
- **sound**: devices, noise removal for the microphone, and an equaliser that each device has for itself. both work in every program and only run when they are switched on. recordings of the screen are made without the equaliser
- **pointer and keyboard**: scrolling, tapping, right click, acceleration, caps lock, a compose key for é and ñ, repeat rate, and more than one keyboard language. `alt+i` or `super+i` switches between them, the bar shows which one is on. the lock screen always begins with the first
- **gestures** on the touchpad: three fingers for the desktop (sideways: workspaces, up: overview, down: search), four for the window in use (sideways: take it to the next workspace, up: fullscreen, down: leave fullscreen or hide it), pinch with three or more for the launcher, spread to show the desktop. each can run any shortcut. they act while you move, and moving back before lifting the fingers takes it back. `practise` shows what is recognised without doing it
- **date and time**: time zone, 12 or 24 hours, and what the clock in the bar shows. the login screen follows after `./setup login`

### network
in the settings under `network`, with a tab each for `wi-fi`, `bluetooth`, `sharing` and `security`. for every saved wi-fi network:
- connect automatically, prefer it over others, show or copy its password, show it as a qr code for a phone
- a **fixed ip address**. it is tried at once, and goes back by itself if there is no internet with it
- `all options` opens it in networkmanager's own editor, `edit connections` shows all of them there
- in a terminal: `~/.config/hyprdots/bin/wifi`

networks that want a login on a web page (hostel, hotel): a notification says so, its button opens the page, and the wi-fi menu has the same button. if the page is not found, give its address in the options of the network, under `login page`. with your own dns or a fixed address such a page may not load

networks with user names (work, eduroam) ask for them in the menu. `automatic` checks that the login server is the real one, for that it needs its name. if your it page offers a certificate file, use `file`

bluetooth: codes are shown in a window and wait for your yes. to pair from a phone, switch on `visible to other devices`, it goes off by itself after three minutes

the tab `security`:
- **firewall** (firewalld): `public` lets nothing in, `home` lets devices nearby find the laptop. it is remembered for each network. ports and services can be let in one by one. switching it on and changing the rules asks for your password, moving a network between public and home does not
- **dns**: automatic, cloudflare, quad9, adguard, google or your own, for one network or all saved ones. if no names are found with it, it goes back by itself
- **encrypted dns** uses systemd-resolved, the switch sets that up once and asks for your password
- **vpn**: add a wireguard `.conf` or an openvpn `.ovpn`, files in `~/Downloads` are found by themselves. they never connect on their own unless you say so
- in a terminal: `~/.config/hyprdots/bin/network`

the tab `sharing`:
- **hotspot**: gives this laptop's internet to other devices, also while it is on wi-fi itself (then both use the same channel, and it asks for your password once after each start). shows a code that phones can scan
- **phone by usb or bluetooth**: switch on tethering on the phone and it shows up. it can be used before wi-fi, or only when there is no wi-fi
- **cable**: gives internet to another computer or takes it from there
- in a terminal: `~/.config/hyprdots/bin/sharing`

### updates and going back
in the settings under `updates`:
- **updates**: what is waiting, looked up once a day without touching the system's own lists, and the news from arch since your last update. "update" opens a terminal with `pacman -Syu`. packages can be held at their version
- **history**: every update, installation and removal pacman ever logged. any of them can be taken back: everything since then, only that one, or a single package. old versions come from pacman's cache or from [archive.archlinux.org](https://archive.archlinux.org)
- **restore points**: a list of all package versions under a name you choose. one is made by itself before each update from here
- how going back works:
  1. pacman writes every change to `/var/log/pacman.log`. starting from what is installed now, every change since the chosen moment is taken back on paper. a restore point is simpler, a text file with one `name version` per line in `~/.local/state/hyprdots/restore-points`
  2. that list is compared with what is installed, and you see the difference before anything happens
  3. the old packages come from `/var/cache/pacman/pkg`, or from the archive. if one is in neither, it stops and changes nothing
  4. `sudo pacman -U` installs them in a terminal, like a normal update but backwards. what you installed since then stays
  5. it asks whether to hold them, or the next update would bring the new versions right back. this only counts for updates from the settings, `pacman -Syu` in a terminal does not know about it
- the last 15 automatic points are kept, your own until you delete them. `archlinux-keyring` never goes back, or new packages would be refused
- only packages go back, not your files, settings or what programs saved. arch expects all packages to be from the same time, so going back to a whole point is safer than single packages
- without a desktop: `ctrl+alt+f3`, log in, and run `~/.config/hyprdots/bin/updates`. it lists the last changes and asks for a number. if the laptop does not start at all, choose another kernel (like `linux-lts`) in the boot menu first

### storage
in the settings under `storage`: all drives with their health and temperature, usb drives can be ejected. `usage` shows what takes the space, lets you walk through the folders by size, and lists the largest files and packages

### printing and scanning
in the settings under `printing`, or "printers" and "scan a document" in the launcher. rest the pointer on the name of a setting for an explanation:
- printers from about the last ten years need no driver, on the network and on usb (airprint, ipp everywhere). they are found by themselves, one click adds them. paper, colour and quality can be set as defaults, waiting documents can be cancelled
- the **paper type** (plain, glossy photo and what else the printer knows) and size are on the printer itself, everything prints like that until you change it. for one print only, use the print window of the program
- **scanning**: choose paper, colour and sharpness and scan page after page. with "select" as paper, `preview` shows what is on the glass and you drag a frame around the part you want. type any dpi, not only the ones offered. pages can be turned, moved and removed, then saved together as one pdf or as pictures in `~/Documents/Scans`
- the firewall hides printers on networks marked as public
- an older usb printer needs a driver: hplip for hp, gutenprint for many others, brother, canon and epson often have one in the aur
- in a terminal: `~/.config/hyprdots/bin/printing` and `~/.config/hyprdots/bin/scan`

### laptop settings
- `alt+shift+p` or the armoury crate key. the first page shows what needs attention (a restart after an update, a service that failed, a full drive, an old backup), updates, battery health, storage and what is in this laptop
- **screen**: brightness, refresh rate, scale, night light with its warmth and hours. an external screen can go left, right, above or below or show the same picture, and is remembered by its name. a new scale or refresh rate goes back after 15 seconds if you don't confirm it
- **power**: presets with asus mode, cpu limits and fan curves. a preset can also switch blur, shadows and animations off, battery saver does
- **battery**: charge over the last day or week, how long a full charge lasts, its health and the charge limit
- **sleep and lid**: screen off, sleep and what shutting the lid does, separately for plugged in and on battery
- **graphics memory**: how much ram an amd apu reserves for graphics. it asks for your password and works after a reboot. shut windows down fully before changing it, not hibernated
- the left side has the main topics, some have tabs: power (battery, sleep and lid), performance (monitor, graphics memory), theme (look, fonts, animations) and controls (pointer, keybinds)
- **monitor**: graphs of processor, memory, graphics, power, fans, temperature, network and disk for the last minute, and the programs that use the most. it only measures while it is open
- these are shared with i3dots: `~/.config/laptop-sleep.conf`, `~/.config/laptop-presets` and `~/.local/state/laptop-*`
- `power-profiles-daemon` would overwrite the presets, `laptop-power-install` replaces it

### keybinds
mod is alt. `mod+/` or `mod+f1` shows all of them, the most important ones:<br>
`mod+enter` terminal<br>
`mod+shift+enter` files<br>
`alt+space` or `super+space` search everything, calculate<br>
`mod+d` app launcher<br>
`mod+tab` window switcher<br>
`mod+t` calendar<br>
`mod+o` or three fingers up: overview of all workspaces, drag windows between them<br>
`mod+1` to `mod+0` workspaces, with `shift` to move the window there<br>
`mod+shift+q` close, `mod+f` fullscreen, `mod+shift+space` float, `mod+ctrl+space` focus between floating and tiled<br>
`mod+w` tabs, `mod+s` stack, `mod+e` back to normal<br>
`mod+r` resize mode<br>
`mod+m` hide this window, `mod+minus` brings it back (scratchpad)<br>
`mod+shift+s` screenshot<br>
`mod+shift+v` start or stop recording<br>
`mod+shift+a` everything about capturing<br>
`mod+c` clipboard history<br>
`mod+n` notifications, `mod+grave` the last one again<br>
`mod+shift+t` theme, `mod+shift+w` next wallpaper<br>
`mod+shift+p` settings, `mod+shift+n` night light<br>
`mod+shift+x` lock, `mod+escape` power menu

### how it is built
the shell only shows things, the scripts in `bin/` do the work. **[docs/how-it-works.md](docs/how-it-works.md)** has more diagrams, a table of which file does what, and how to repair things.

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

`theme/` theme.conf, apply.sh, palettes, looks and templates<br>
`hypr/` hyprland config in lua, every part on its own so a mistake in one does not take the keys away<br>
`shell/` the quickshell part: bar, menus, notifications, overview, settings<br>
`bin/` scripts that do the work, most are also useful in a terminal<br>
`units/` systemd user services, they only run with hyprland<br>
`system/` the two helpers that run as root: power presets and charge limit, only `setup` installs them<br>
`wrappers/` make alacritty, neovim, fastfetch, mpv, swayimg and zathura use this theme, only in this session

### if something is wrong
- bands in the webcam picture come from lamps when the camera expects another mains frequency. it is set to 50 or 60 hz by your time zone, `v4l2-ctl -d /dev/video0 --get-ctrl power_line_frequency` shows it (1 is 50 hz)
- logs: `journalctl --user -u 'hyprdots-*'`
- the bar and menus start again by themselves if they crash. without them `mod+shift+d` opens a plain launcher and `mod+ctrl+shift+e` logs out
- `mod+shift+c` reloads the settings, `mod+shift+r` also restarts the bar and menus
- x11 programs share one size, on a second screen with another scale they can look too big or small
- `bin/power-test` measures what the laptop draws from the battery, in both sessions
