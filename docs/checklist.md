# What i3dots can do, and where it is here

Done and tested in a sandbox unless noted. "real" means it still has to be tried on the laptop.

## Stage 1
- [x] list of all keys in the settings, `alt+F1`
- [x] every key from `i3.config` except `mod+a` (focus parent, does not exist here)
- [x] resize mode, scratchpad one window at a time, gaps toggle, tabs and stacks as groups
- [x] floating: size limit. Dialogs, file chooser and mixer rules (real)
- [x] bar: workspaces, title, clock with long format, volume, Wi-Fi, Bluetooth, battery, tray (real), power; cpu, memory and filesystem on request (real)
- [x] volume in the bar: middle mutes, right opens the mixer, scroll changes it (real)
- [x] launcher, window switcher, power menu with confirmation, all with a way to do it without the shell
- [x] notifications: close all, last one again, urgency, stacking, progress, replaced by tag
- [x] lock screen, also after it crashes
- [x] sleep and lid settings from `~/.config/laptop-sleep.conf`, lock before sleep, sound holds off sleep (lid: real)
- [x] wallpaper, palettes, icon fallback, autostart programs, password prompts
- [x] alacritty, nvim (live), fastfetch, GTK, X11 dpi
- [x] touchpad and mouse speed, refresh rate and scale at login (real)

## Stage 2
- [x] sound: output, microphone and app sliders, devices (only plugged-in ones), mute, mixer, arrow keys and M
- [x] Wi-Fi: join, password with show button, hidden (real), saved, forget (real), switch (real), connection editor. Errors in the window, or as a notification when it is closed
- [x] Bluetooth: connect (real), pair (real), forget (real), battery (real), switch (real)
- [x] quick settings: charge, watts and time left, brightness from 5%, night light, preset, refresh rate, keyboard light, keep awake
- [x] settings with search: readings, preset editor with fan curves, charge limit, graphics memory (real), sleep and lid, night light with hours, pointer speed, palette, wallpaper, scale
- [x] scale and new refresh rates go back after 15 seconds without an answer, also without the shell
- [x] power preset, refresh rate, night light and charge limit tried on the laptop

## Stage 3
- [x] look panel: corners, gaps, border and colours, shadows, dimming, bar style, transparency for each part, exceptions by program, blur with all variants, wobble, motion blur
- [x] animations: off, snappy, smooth, bouncy, speed, and a style and curve for each kind
- [x] changes show while dragging, are saved to theme.conf, and can be undone
- [x] looks: Ink (default), Glass, Flat, Classic (what i3 looks like), all with square corners. Save, rename and delete your own
- [x] battery saver turns blur, shadows, transparency and animations off, any own preset can do that too
- [x] variable refresh rate (real) and tearing for games (real), wallpaper for a screen that is plugged in later (real)

## Stage 4
- [x] indicators: camera, microphone, shared screen, recording with its time. A click shows who it is, or stops the recording
- [x] sound menu shows what each program plays, with player buttons, volume and mute for each
- [x] screenshots of an area, window or screen, drawing on them (real), recording with sound and voice (real)
- [x] clipboard history with pictures, skips what is marked as secret
- [x] on-screen display for volume, microphone, brightness and keyboard light (real)
- [x] notification list that survives a restart, do not disturb
- [x] media keys, overview with dragging, colour picker (real)
- [x] external screens: place, picture, scale, remembered by name (real)
- [x] Firefox code font, only when it differs from i3
- [x] README
- [ ] power measurement: `bin/power-test` in i3 and here, needs the laptop on battery
- login theme: the one from i3dots serves both sessions and lets you choose between them
- [x] screenshots are cut from a picture taken when the key is pressed, compared pixel by pixel
- [x] viewers for pictures, video and documents, files, and a GTK 3 and 4 theme made from the palette
- [x] "Open" on notifications about files, also later in the list
- [x] overview zooms out of the workspace and into the picked one, blur behind it can be switched off
- [x] file dialogs of Firefox in the new theme, tried on the laptop
- [x] recording one window, also out of sight, tried on the laptop. Stops when the window closes
- [x] sound on several devices at once with a volume for each, tried on the laptop
- [x] video call in the browser with camera, microphone and screen sharing, tried on the laptop
- [x] capture panel: picture or video, what, and which sound, in any combination
- [x] webcam set to the mains frequency of the time zone, tried on the laptop
- [x] recording the webcam, alone or in the corner of another recording, tried on the laptop

## Network page
- [x] Wi-Fi and Bluetooth in the settings, the same lists as in the bar
- [x] tabs for Wi-Fi, Bluetooth, sharing and security. Bar and settings can search at the same time
- [x] options of saved networks, tested with a real NetworkManager and a pretend router in a network of their own (this laptop: real)
- [x] touchpad gestures with a page of their own (tested with simulated movements, real fingers: real)
- [x] default programs, startup programs (starting one at a real login: real)
- [x] quiet hours and muted programs
- [x] equaliser and noise removal, measured with test tones and speech in a sound system of their own (real devices: real)
- [x] pointer and keyboard options, keyboard languages (switching with a real keyboard: real)
- [x] time zone (changing it asks for the password: real), 12 or 24 hours in the bar, on the lock screen and in the calendar
- [x] phones, sticks and drives in the bar, open and eject (menu and logic tested with pretend devices, real ones: real)
- [x] login pages of networks, your own address for one (tested with a pretend network and page, a real one: real)
- [x] company Wi-Fi: the saved settings are tested with a real NetworkManager, joining only with a pretend one (real)
- [x] Bluetooth pairing in a window of its own, with codes, from here and from the other device (tested with pretend devices, real ones: real)
- [x] firewall, DNS and WireGuard, tested with a real firewalld and NetworkManager in a network of their own (this laptop: real)
- [ ] encrypted DNS: the addresses are tested, setting up systemd-resolved is not (real)
- [ ] OpenVPN with user name and password (real)
- [x] settings with 7 topics and tabs, monitor with graphs that only runs while it is seen
- [x] sharing over a cable, with addresses and NAT, tested with a real NetworkManager and dnsmasq in a network of their own
- [ ] hotspot next to a Wi-Fi connection (real, the steps are only tested with pretend commands)
- [ ] internet from a phone by USB and by Bluetooth (real)
- [x] calendar: dropdown below the clock, window with month and week, events that repeat, reminders, several calendars with colours
- [x] calendar import: .ics and .zip files, addresses that stay up to date (tested with a local server, Google and Outlook: real), dropping a file on the window (real)
- [x] `setup` for a fresh system and `backup` for personal settings, tested with stand-ins for sudo, pacman and systemctl (a real fresh Arch: real)
- [x] one search for programs, files, windows, scratchpad and clipboard, with a calculator
- [x] printers: find, add, defaults, waiting documents (tested with a pretend printer, on paper: real)
- [x] scanning: several pages, turn, move, remove, pdf and pictures (tested with a pretend scanner: real)
- [x] hiding windows with a key and from the bar, corner buttons in settings and calendar, both also beside other windows
- [x] the network page reads the firewall without asking for a password
- [x] fonts tab: font and size for desktop, bar, programs, terminal, lock screen and subtitles
- [x] settings and shortcuts in the search, shortcuts can be run from there
- [x] overview: what needs attention, updates, battery health, storage, about this laptop
- [x] storage: drives with health, usage, folders by size, largest files and packages (ejecting a usb drive: real)
- [x] updates, history and restore points. Going back was tested with the real pacman in a small system of its own (on this laptop: real)
