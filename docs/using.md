# using it

what everything does and how to reach it. every setting explains itself when the pointer rests on its name.

- [the first five minutes](#the-first-five-minutes)
- [bar](#bar)
- [search](#search)
- [keyboard](#keyboard)
- [hiding windows](#hiding-windows)
- [zoom](#zoom)
- [screenshots and recording](#screenshots-and-recording)
- [text from the screen](#text-from-the-screen)
- [calendar](#calendar)
- [sound](#sound)
- [files and media](#files-and-media)
- [programs, gestures, keyboard, time](#programs-gestures-keyboard-time)
- [network](#network)
- [devices and webcam](#devices-and-webcam)
- [printing and scanning](#printing-and-scanning)
- [storage](#storage)
- [backup](#backup)
- [updates and going back](#updates-and-going-back)
- [laptop settings](#laptop-settings)
- [theming](#theming)

## the first five minutes

`mod` is the main key, the one with the windows logo (super). it can be changed, like every shortcut, in the settings under `controls`, `keybinds`.

1. `mod+enter` opens a terminal, `mod+space` searches for everything else: programs, files, settings, shortcuts, sums
2. windows arrange themselves. `mod` and an arrow goes to the next one, with `shift` it moves the window. `mod+shift+q` closes it
3. `mod+1` to `mod+0` are ten workspaces. `mod+o` shows all of them, drag windows between them
4. click the things in the bar: clock, sound, wi-fi, bluetooth, battery, bell
5. `mod+shift+p` opens the settings, `mod+shift+t` colours and wallpapers
6. forgot a shortcut? `mod+/` lists all of them, `ctrl+/` the ones of the window you are in

all shortcuts are in [keys](keys.md).

## bar

- `BAR_MODULES` in theme.conf sets what is shown on the right and in which order (`cpu`, `memory` and `filesystem` are also available)
- click the clock for the calendar, right click shows the date with seconds
- click the volume for the sound menu, middle click mutes, right click opens the mixer, scrolling changes the volume
- click the wi-fi name to switch, join or forget networks, and the bluetooth symbol to connect, pair or forget devices. a right click on either opens its page in the settings. everything else about them is in the settings
- a phone, usb stick or drive that is plugged in shows up as a symbol left of the rest. click it to open its files in thunar or to eject it. on an android phone, unlock it and choose file transfer first. there is [more it can do](#phone)
- plugging the charger in or out shows a message: how fast the battery charges, and the power preset that is on now. with a charge limit it says so if the battery is not charged any further. the watts are what the battery gets, the laptop itself takes some on top
- a low battery tells you at 20, 10 and 5 percent. the last one stays until you plug it in, at 2 percent the laptop switches off
- click the battery for quick settings: brightness, night light, power preset, refresh rate, keyboard light and keep awake
- a click on a notification opens its app: it goes to the window, also on another workspace, and the app shows the message or tab it was about. if it is not running, it is started. this works on the screen, in the list behind the bell and in the history
- click the bell for new notifications and do not disturb. the ones about a screenshot or a recording can still open the file. a click on one about something copied (a screenshot, text, a colour) copies it again. they are grouped by app: a click on the name collapses it, `clear` beside it puts away all of that app. clearing them there only puts them away, the [history](#history) keeps them
- signs appear next to the volume while a program uses the **camera** or the **microphone**, while the **screen is shared**, and while a **recording** runs. click one to see which program it is, or to stop the recording

## search

`mod+space` opens one search for everything. type and press `enter`:
- **programs**, open windows and what is in the **scratchpad**, which comes to the workspace you are on
- **files** and folders by name, several words in any order. your own files come first, then hidden folders and the system. start with `/` to look through the whole system. `ctrl+enter` opens the folder, `ctrl+c` copies the path. new files show up at once, there is no index to update
- **settings**: every single one. `enter` opens its page and shows where it is
- **keys**: type what you want to do and see its shortcut, `enter` does it right away. or type a shortcut like `mod+m` to see what it does
- the **clipboard** history, `enter` copies something again, `delete` forgets it
- **sums**: `(12+8)*3.5`, `15% of 1,240`, `80+15%`, `20% off 80`, `2^10`, `sqrt(2)`, `sin(30°)`, `17 mod 5`, `0xff`. `enter` copies the result
- **emoji** and characters like `→ ₹ ½ ≈` have a tab of their own, or type `:` first: `:laugh`, `:degree`. `enter` copies it, `ctrl+t` changes the skin tone. for new emoji install `unicode-emoji` and `unicode-cldr-annotations`, then run `bin/emoji-list`
- **timers**: `timer 10m`, `timer 1h30 pasta`, `timer 18:30 call`. `timer` alone shows the running ones. the time left is in the bar, click it to add a minute or stop. if the laptop sleeps when the time is up, it tells you when it wakes up
- `tab` switches between everything and only one kind. without typing, files shows the newest ones
- in a terminal: `~/.config/hyprdots/bin/search`

## keyboard

everything can be used without a mouse. the first arrow key shows a frame around what is chosen, moving the mouse hides it
- **`ctrl+/`** shows or hides the shortcuts of the window you are in, in its bottom left corner. it stays that way until you press it again
- arrows go to the nearest thing in that direction, `tab` to the next one. `enter` or `space` presses it, `esc` leaves a text field, then closes
- on a slider, left and right change it (`shift` for bigger steps). on a point of the fan curve `enter` picks it up, the arrows move it, `enter` puts it down and `esc` undoes it
- **bar**: `mod+b`, then left and right. `enter` is a click, `shift+enter` a right click, `m` a middle click, up and down are the wheel
- **notifications**: `mod+ctrl+n` answers the ones on the screen. left and right choose a button, `delete` puts it away. `mod+n` opens the list
- **settings**: just type to search. `tab` and `shift+tab` switch between the tabs (in a form they go to the next field, `ctrl+tab` always works), `ctrl+down` the next topic, `?` explains the setting you are at
- **calendar**: arrows choose the day, `enter` goes to its events, `n` a new one, `m` month, `w` week, `t` today
- **overview**: arrows go to a workspace, `tab` to a window in it, `enter` opens it. `shift` and an arrow moves the window to the next workspace, `shift` and a number to that one. `m` hides it, or brings a hidden one back, `delete` closes it. hidden windows have a tile of their own. the keys are shown at the bottom, `ctrl+/` hides them there
- **training**: "keyboard training" in the search, or in the settings under `controls`, `keybinds`. it asks for shortcuts, and what you did not know comes more often. or practise moving with the arrows. nothing is really done meanwhile
- **screenshots and recording**: set "select with" to keyboard (`k`). windows come as a list. an area is moved with the arrows, sized with `shift`, `ctrl` goes in single steps
- only picking a colour and drawing on a screenshot need a mouse

## hiding windows

- `mod+m` hides any window, also dialogs. a sign next to the workspaces shows how many are hidden, a click brings one back as it was, or shows the list when there are more. `mod+minus` and the search bring them back too
- the settings and the calendar have buttons in the corner: hide, beside the other windows or on top of them (it is remembered), and close. their shortcut also brings them back when they are hidden or on another workspace

## zoom

- `mod` and the wheel makes everything around the pointer larger. without a wheel: `mod+ctrl+=` and `mod+ctrl+-`, `mod+ctrl+0` is normal again

## screenshots and recording

- `print` or `mod+shift+s`: drag an area or click a window. the picture is copied and saved in `~/Pictures/Screenshots` (copying can be switched off in the settings under `history`, `clipboard`), the notification offers to view it, draw on it or delete it
- `mod+shift+v` starts and stops recording the screen with sound, saved in `~/Videos/Recordings`
- `mod+shift+a` opens the capture panel: picture or video, of the screen, a window, an area or the webcam, with the laptop sound, the microphone, both or neither. the webcam can also go in the corner of any other recording. it remembers the last choice. arrows and `enter` are enough, or the letters `p` `v` (picture, video), `s` `w` `a` `b` (screen, window, area, webcam), `l` `m` (laptop sound, microphone), `f` (webcam in the corner), `d` (draw) and `c` (pick a colour)
- a recorded window is recorded wherever it is, also when it is covered or on another workspace. closing it ends the recording
- `mod+c` is the clipboard history, with pictures. it skips what password managers mark as secret. the settings have [all of it](#history)

## text from the screen

`mod+shift+o` freezes the screen and puts a box around every word it can read, also in pictures and videos. qr codes get a frame.
- drag from one word to another to select everything between them, like in a text editor. a click adds a word or takes it away, `shift` and a click takes everything up to there
- drag from an empty place to draw a large box: all text in it is selected. its edges can be moved afterwards. with `ctrl` it can begin on a word too
- the panel at the bottom shows what will be copied, `enter` copies it. without a choice it copies everything
- with the keyboard: arrows go from word to word, with `shift` they take more, `a` is all, `tab` the qr code, `escape` clears the choice and then closes
- a **qr code** shows what it says before anything happens. a link can be opened with `o`. from a wi-fi code only the password is copied, and it stays out of the clipboard history
- after a **screenshot**, the button "copy text" opens the same for the picture. if there is a qr code in it, there is a button for that too
- also as "text" in the capture panel (`mod+shift+a`)
- the layout of code and terminals is kept. `l`, `1` and `I` can get mixed up, so check commands before you run them
- the picture is not sent anywhere
- another language: install `tesseract-data-jpn`, `-hin`, `-ben` and so on, then the capture panel lets you choose

## calendar

- click the clock for the month: arrows change the day, the wheel changes the month, and a click on the name of the month lets you jump to any month and year. type `15:00 dentist` or `3pm-4pm call` in the line below to add something to the chosen day, without a time it takes the whole day. it says how it understood the line, and adds nothing when a time is not clear (`25:00`, `at 5`). in quotes it always takes the whole day
- `mod+t`, `enter` in the small one, or "calendar" in the launcher opens the window with a month and a week view. click an event to change it, double click a day (or click an hour in the week) for a new one. keys: arrows, `page up` and `page down`, `t` today, `n` new, `m` month, `w` week
- events can repeat, have a place, notes and a reminder. a reminder is a notification, do not disturb holds it back
- **import**: open an `.ics` file, drop it on the window, or choose it under "add calendar". the `.zip` from google calendar works as it is. importing the same calendar again only adds what is new or changed
- **subscribe** to an address (`https://` or `webcal://`, like the secret ical address of google calendar) to have a calendar that stays up to date. it is updated every three hours and can only be read, not changed
- everything is stored as normal `.ics` files in `~/.local/share/hyprdots/calendars`, one for each calendar, so any other program can read them. a removed calendar goes to the bin. if another program damages one of these files, what can still be read is kept, and the damaged file is saved in the folder `removed` next to it
- in a terminal: `~/.config/hyprdots/bin/calendar`

## sound

- every program that plays something is listed with the title of the video or song, player buttons, its own volume and a mute button
- **multiple outputs** sends the sound to more than one output at once, for example two pairs of earbuds, or the speakers and a tv. tick the devices, each keeps its own volume. the slider at the top and the volume keys change all of them together
- all devices are kept in step with the slowest one. some bluetooth devices report a wrong delay and stay a little behind
- a device that disconnects joins again when it comes back. when none is left the sound returns to a normal output
- in a terminal: `~/.config/hyprdots/bin/outputs set <device> <device>` and `outputs off`

## files and media

- `mod+shift+enter` opens the files (thunar)
- pictures (swayimg): arrows for the next one, wheel to zoom, `e` draws on it, `c` copies it, `enter` shows the whole folder, `delete` moves it to the bin
- videos and music (mpv): `space` pauses, `f` is fullscreen. media keys and the sound menu control it too
- documents (zathura): `i` makes the pages dark, `/` searches
- word, excel, powerpoint and opendocument files open in libreoffice, `.csv` too. the pages stay white, whatever the theme
- neovim: `y` copies to the clipboard, and so does selecting with the mouse or `ctrl+c` on a selection. your own `init.lua` still applies
- which program opens what is in `~/.config/hyprland-mimeapps.list`, it only applies in this session. to change it, use the settings (`programs`)

## programs, gestures, keyboard, time

all in the settings:
- **default programs**: what opens links, pictures, pdfs and so on. `single file types` takes any ending, also ones nobody knows (`.xyz`), and links like `magnet:`, with any program or a command of your own. your choices are in `~/.config/hyprdots/defaults.list` and survive an update of hyprdots
- **startup**: programs that start when you log in, only under hyprland. in a terminal: `~/.config/hyprdots/bin/startup`
- **do not disturb** (`history` in the settings): quiet hours, and for each program whether it pops up, only goes to the list, or is left out. important ones always show up, unless the program is off
- **sound**: devices, noise removal for the microphone, and an equaliser that each device has for itself. both work in every program and only run when they are switched on. recordings of the screen are made without the equaliser
- **pointer and keyboard**: scrolling, tapping, right click, acceleration, caps lock, a compose key for é and ñ, repeat rate, and more than one keyboard language. `mod+i` switches between them, the bar shows which one is on. the lock screen always begins with the first
- **keybinds**: click the keys of a shortcut and press the new ones. `+` adds another one, and while it waits, `remove` takes it away. a combination that is used already is refused, or taken from there if you say so. `new shortcut` starts any program or command. `main key` is what nearly all of them begin with: super, or alt, but then the alt shortcuts of programs do not work. if alt and super of an external keyboard arrive the wrong way round, `swap alt and windows` corrects that. your changes are in `~/.config/hyprdots/keys.json`
- **gestures** on the touchpad: three fingers for the desktop (sideways: workspaces, up: overview, down: search), four for the window in use (sideways: take it to the next workspace, up: fullscreen, down: leave fullscreen or hide it), pinch with three or more for the launcher, spread to show the desktop. each can run any shortcut or a command, `up` and `down`, sideways and pinching are set in the settings. they act while you move, and moving back before lifting the fingers takes it back. `practise` shows what is recognised without doing it
- **date and time**: time zone, 12 or 24 hours, and what the clock in the bar shows. the login screen follows after `./setup login`

## network

in the settings under `network`, with a tab each for `wi-fi`, `hotspot and tethering`, and `firewall and vpn`. bluetooth is under `devices`. for every saved wi-fi network:
- connect automatically, prefer it over others, show or copy its password, show it as a qr code for a phone
- a **fixed ip address**. it is tried at once, and goes back by itself if there is no internet with it
- `all options` opens it in networkmanager's own editor, `edit connections` shows all of them there
- in a terminal: `~/.config/hyprdots/bin/wifi`

networks that want a login on a web page (hostel, hotel): a notification says so, its button opens the page, and the wi-fi menu has the same button. if the page is not found, give its address in the options of the network, under `login page`. with your own dns or a fixed address such a page may not load

networks with user names (work, eduroam) ask for them in the menu. `automatic` checks that the login server is the real one, for that it needs its name. if your it page offers a certificate file, use `file`

bluetooth: a message tells you when a device connects, disconnects or cannot be reached, also when it does so by itself. those stay away during do not disturb. codes are shown in a window and wait for your yes. to pair from a phone, switch on `visible to other devices`, it goes off by itself after three minutes

the tab `firewall and vpn`:
- **firewall** (firewalld): `public` lets nothing in, `home` lets devices nearby find the laptop. it is remembered for each network. ports and services can be let in one by one. changing the firewall asks for your password
- **dns**: automatic, cloudflare, quad9, adguard, google or your own, for one network or all saved ones. if no names are found with it, it goes back by itself
- **encrypted dns** hides from the network which sites you look up. it sets up systemd-resolved the first time and asks for your password
- **vpn**: add a wireguard `.conf` or an openvpn `.ovpn`, files in `~/Downloads` are found by themselves. they only connect automatically if you switch that on
- in a terminal: `~/.config/hyprdots/bin/network`

the tab `hotspot and tethering`:
- **hotspot**: gives this laptop's internet to other devices, also while it is on wi-fi itself (then both use the same channel, and it asks for your password once after each start). shows a code that phones can scan
- **phone by usb or bluetooth**: switch on tethering on the phone and it shows up. it can be used before wi-fi, or only when there is no wi-fi
- **cable**: gives internet to another computer or takes it from there
- in a terminal: `~/.config/hyprdots/bin/sharing`

## devices and webcam

in the settings under `devices`:
- **connected** shows what is plugged in or connected: drives and phones (open and eject them here too), usb devices, bluetooth devices, external screens, and what is built in
- **webcam** shows the picture of your camera, to see how you look before a call. choose the camera and the resolution, `mirrored` flips it like a mirror. it also shows the real frame rate, which drops in a dark room. nothing is recorded, and the camera switches off when you leave the page or after five minutes

## phone

for android phones on a usb cable, from the phone symbol in the bar, the settings under `devices`, `phone`, or the search ("phone screen", "import photos"). nothing starts by itself when a phone is plugged in.

without any preparation:
- **files**: unlock the phone and choose file transfer on it
- **import photos** copies new photos and videos from the camera folder to `~/Pictures/Phone`, by month. what was copied once is not copied again, even if you deleted it here
- **keyboard and mouse**: this laptop's keys and pointer control the phone. the left `alt` gives the mouse back

with usb debugging, a switch in the developer options of the phone. the settings show how to get there, and the phone asks once whether this laptop is allowed:
- **screen** in a window, with mouse and keyboard. what you copy on one side is there on the other, a file dropped on the window lands in the phone's downloads. `alt+h` is home, `alt+b` back, `alt+s` the open apps, `alt+f` fullscreen
- **open an app** in a window of its own, while the phone shows something else
- **camera** in a window (android 12), front or back. `alt+up` and `alt+down` zoom, `alt+t` is the light. in a video call, share this window
- **microphone** (android 11): choose "phone microphone" in the call. **sound** plays the phone on the laptop
- **record** and **screenshot** of the phone's screen, saved next to those of the laptop
- **webcam mode**, only shown if the phone has one (android 14 at the earliest): programs then see a normal webcam. it may also be in the phone's own usb options, without usb debugging

good to know:
- while the camera, the microphone or a recording of the phone is on, the bar shows it, and a click there can stop it
- usb debugging lets an allowed computer control the whole phone. only allow your own, and switch it off if you do not need it. some banking apps refuse to work while it is on
- the connection for it (adb) only runs while something uses it
- protected videos stay black, and some apps do not let their sound out
- in a terminal: `~/.config/hyprdots/bin/phone`

## printing and scanning

in the settings under `devices`, or "printers" and "scan a document" in the launcher. rest the pointer on the name of a setting for an explanation:
- printers from about the last ten years need no driver, on the network and on usb (airprint, ipp everywhere). they are found by themselves, one click adds them. paper, colour and quality can be set as defaults, waiting documents can be cancelled
- the **paper type** (plain, glossy photo and what else the printer knows) and size are on the printer itself, everything prints like that until you change it. for one print only, use the print window of the program
- **scanning**: choose paper, colour and sharpness and scan page after page. with "select" as paper, `preview` shows what is on the glass and you drag a frame around the part you want. type any dpi, not only the ones offered. pages can be turned, moved and removed, then saved together as one pdf or as pictures in `~/Documents/Scans`
- the firewall hides printers on networks marked as public
- an older usb printer needs a driver: hplip for hp, gutenprint for many others, brother, canon and epson often have one in the aur
- in a terminal: `~/.config/hyprdots/bin/printing` and `~/.config/hyprdots/bin/scan`

## history

in the settings under `history`, also from the notification list and the clipboard menu:
- **notifications** and **clipboard**, by day, with the time and what kind it is: messages, web, system, or text, links, pictures. the search looks through all of the text (for the clipboard, the first 5000 letters of each)
- a click shows the whole text or picture. copied things can be copied again, links and files opened
- notifications can be grouped by app instead of by day. a click on an app shows or hides its notifications, `delete` beside it removes all of them
- to delete: the x or the `delete` key for one, tick several, or everything at once. `delete older than` clears out old ones now, `delete automatically after` does it by itself, after a month unless you change it
- the last 1000 notifications and 500 copied things are kept at most. both are only on this laptop, not encrypted and not in the backup
- what was copied before the times were recorded only says "before", and copies over 5 MB are not kept

## storage

in the settings under `system`: `drives` has all drives with their health and temperature, usb drives can be ejected. `disk space` shows what takes the space, lets you walk through the folders by size, and lists the largest files and packages

## backup

in the settings under `maintenance`, `backup`. everything you select goes into one compressed and encrypted file in `~/Backups`.
- **password**: you choose it for each backup, at least 16 characters (10 without keys). five or six random words are a good one. it is not saved anywhere, so without it nobody can open the file, not even you
- **folders**: tick what you want. a click on the name opens a folder, so you can leave out parts of it. new files in a ticked folder are included by themselves, a new folder in your home is marked `new` until you decide
- **settings and programs**: the list of installed programs, theme, shortcuts, neovim, calendar, firefox bookmarks and more, each with a switch
- **keys and password files**: ssh and gnupg keys, and `.env` files, private keys and password databases in the selected folders. they are listed after each backup. switch this off if the file goes somewhere you do not trust
- **never included**: wi-fi passwords, saved logins (browser, github, `.netrc`), terminal history and secret calendar addresses. files that were left out are listed too
- **get it off the laptop**: `show files` opens the folder for uploading, `open cloud` opens the address you set. with a usb drive plugged in there is a button to copy it. the last two backups stay on the laptop, older ones go to the bin
- **check** reads a backup completely and tells you if it is intact and the password is right. a new one is always checked
- **reminder**: every two weeks if something has changed, or as often as you like
- **restore**: choose a file, enter its password and tick what you want back, down to single files. files go to `~/Restored`, so nothing is overwritten. settings go back to their places, the ones from before are kept. a key that is here already is never replaced, the one from the backup is then in `~/Restored/Keys`
- each backup also makes a [restore point](#updates-and-going-back) with the versions of all packages
- without hyprdots: `gpg --decrypt <file> | tar --zstd -x -C <folder>`. `HOW-TO-OPEN.txt` next to the backups has the steps for linux, macos, windows and android. put it next to the uploaded file too
- in a terminal: `~/.config/hyprdots/bin/backup`

## updates and going back

in the settings under `maintenance`:
- **updates**: which updates there are, looked up once a day, and the news from arch since your last one. "update" opens a terminal with `pacman -Syu`. packages can be held at their version
- **past updates**: every update, installation and removal pacman ever logged. any of them can be taken back: everything since then, only that one, or a single package. old versions come from pacman's cache or from [archive.archlinux.org](https://archive.archlinux.org)
- **restore points**: a list of all package versions under a name you choose. one is made by itself before each update from here
- how going back works:
  1. pacman writes every change to `/var/log/pacman.log`. from that it works out which versions were installed at the chosen moment. a restore point is simpler: a text file with one `name version` per line in `~/.local/state/hyprdots/restore-points`
  2. that list is compared with what is installed, and you see the difference before anything happens
  3. the old packages come from `/var/cache/pacman/pkg`, or from the archive. if one is in neither, it stops and changes nothing
  4. `sudo pacman -U` installs them in a terminal. programs you added since then stay
  5. the next update would bring the new versions back. so you can **pause** updates, or, after going back with a single package, hold just that one (not for long, arch expects packages to match). both only apply to updates from the settings, not to `pacman -Syu` in a terminal
  6. packages from the aur are in no archive. if there is a file of the old version (also in the cache of yay or paru) they go back too, otherwise they stay as they are and it says so
- the last 15 automatic points are kept, your own until you delete them. `archlinux-keyring` never goes back, or new packages would be refused
- only packages go back, not your files, settings or what programs saved. arch expects all packages to be from the same time, so going back to a whole point is safer than single packages
- without a desktop: `ctrl+alt+f3`, log in, and run `~/.config/hyprdots/bin/updates`. it lists the last changes and asks for a number. if the laptop does not start at all, choose another kernel (like `linux-lts`) in the boot menu first

## laptop settings

- `mod+shift+p` or the armoury crate key. the first page shows what needs attention (a restart after an update, a service that failed, a full drive, a backup that is due), updates, battery health, storage and what is in this laptop
- **screen**: brightness, refresh rate, scale, night light with its warmth and hours. an external screen can go left, right, above or below or show the same picture, and is remembered by its name. a new scale or refresh rate goes back after 15 seconds if you don't confirm it
- **power and fans** (`performance`): presets with asus mode, cpu limits and fan curves. a preset can also switch blur, shadows and animations off, battery saver does
- **switch with the charger** (same page): unplugging changes to battery saver, which also lowers the refresh rate and turns the keyboard light off. plugging in brings back what you had before. preset, refresh rate and keyboard light can be chosen separately for `on battery` and `plugged in`. a preset you pick by hand stays until the charger comes or goes
- **battery**: charge over the last day or week, how long a full charge lasts, its health and the charge limit
- **sleep and lid**: screen off, sleep and what shutting the lid does, separately for plugged in and on battery
- **graphics memory**: how much ram an amd apu reserves for graphics. it asks for your password and works after a reboot. shut windows down fully before changing it, not hibernated
- **monitor**: graphs of processor, memory, graphics, power, fans, temperature, network and disk for the last minute, and the programs that use the most
- if your presets do not stay set, `power-profiles-daemon` is probably running. `./setup laptop` switches it off

## theming

- `mod+shift+t` opens the palettes and wallpapers, `mod+shift+p` all settings. there is a search field, just type
- or edit `~/.config/hyprdots/theme/theme.conf` and run `~/.config/hyprdots/theme/apply.sh`
- a **look** is everything except the wallpaper: palette, gaps, borders, shadows, transparency, blur, bar and animations. `glass` is the default and see-through, `ink` is nearly solid, `flat` has no effects and `classic` is solid, with thick borders and a bar across the whole width. change anything and save it as your own
- palettes are in `theme/palettes`, copy one and change the colours to make your own. gtk 3 and 4 apps, folder icons, the terminal, neovim and the viewers all follow them
- **fonts** have their own tab next to the look: desktop, bar, programs, terminal and code, lock screen and subtitles, each with a font and a size, or the same as the desktop. a new font goes into `~/.local/share/fonts`. fonts are not part of a look, so changing the look keeps them
- the palette **from the wallpaper** takes its colours from the picture and follows when it changes. the background stays black
- `mod+shift+w` cycles through the wallpapers in `~/.config/hyprdots/walls`. `change wallpaper` in the settings does it by itself: each time you unlock, or every 30 minutes to every day, at random or by name
- the **login screen** looks like the lock screen. it cannot follow by itself: after a change of theme or wallpaper run `./setup login`
- animations have a style, a curve and a speed for each kind: windows, workspaces, menus, overview
- blur has eleven variants. the last four (aurora, drops, heat, jar) move all the time and use more battery
