# What i3dots can do, and where it is here

Done and tested in a sandbox unless noted. "real" means it still has to be tried on the laptop.

## Stage 1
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
- [ ] dropdowns: sound, Wi-Fi, Bluetooth, quick settings
- [ ] settings panel: presets and editor, charge limit, graphics memory, sleep and lid, night light, pointer speed, scale, readings

## Stage 3
- [ ] look panel, look presets, undo after 15 seconds

## Stage 4
- [ ] screenshots, recording, clipboard, on-screen display, notification history, media, overview, key list, colour picker
- [ ] battery saver turns effects off, power measurement, Firefox fonts, login theme, README
