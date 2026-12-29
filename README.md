dotfiles for my laptop running hyprland on arch: a dark, square desktop with its own bar, menus and settings, made with [quickshell](https://quickshell.org). everything (colours, fonts, gaps, blur, animations, scaling, wallpaper) is set from one file, `theme/theme.conf`, and `theme/apply.sh` generates the configs for every app from the templates in `theme/templates`. the settings window changes the same file while you watch.

this is the successor of [i3dots](https://github.com/sayakdattagupta/i3dots). both can be installed side by side and you pick one on the login screen, neither touches the files of the other.

font used is [JetBrains Mono Nerd Font](https://github.com/ryanoasis/nerd-fonts) (falls back to [Fantasque Sans Mono](https://github.com/belluzj/fantasque-sans) if it isn't installed)

### prerequisites
the desktop:
```
sudo pacman -S --needed hyprland hyprshutdown quickshell hyprlock hypridle hyprsunset awww fuzzel alacritty jq perl python ffmpeg brightnessctl libpulse libnotify wl-clipboard cliphist grim slurp satty hyprpicker gpu-screen-recorder xdg-desktop-portal-hyprland xdg-desktop-portal-gtk networkmanager bluez-utils upower xorg-xrdb ttf-jetbrains-mono-nerd
```
files, pictures, videos and documents:
```
sudo pacman -S --needed thunar thunar-volman thunar-archive-plugin xarchiver tumbler ffmpegthumbnailer gvfs swayimg mpv mpv-mpris zathura zathura-pdf-mupdf
```
optional: dnsmasq, iw, qrencode and wireless-regdb (hotspot), usbmuxd (internet from an iphone), firewalld (firewall), networkmanager-openvpn (openvpn files, wireguard works without), pavucontrol (mixer), nm-connection-editor, neovim, fastfetch, firefox

### instructions
- install the dependencies and clone this repository
- run `./install.sh` (backs up what it replaces to `~/.config/hyprdots-backup-<date>` first, the last five are kept). it does not need sudo
- log out, choose "Hyprland" on the login screen and log back in
- running `./install.sh` again updates everything but keeps your installed `theme.conf`. use `./install.sh --fresh` to replace that with the one from the repository too
- if i3dots is installed, the first run takes over its fonts, scale, wallpaper and bar settings
- power presets, the battery charge limit and the login screen use the helpers from i3dots: `laptop-power-install`, `charge-limit-install` and `sddm-install` in `~/.config/theme/bin`, once each (they ask for your sudo password). everything else works without them

### theming
- `alt+shift+t` opens the palettes and wallpapers, `alt+shift+p` all settings. there is a search field, just type
- or edit `~/.config/hyprdots/theme/theme.conf` and run `~/.config/hyprdots/theme/apply.sh`
- a **look** is everything except the wallpaper: palette, gaps, borders, shadows, transparency, blur, bar and animations. `ink` is the default, `glass` is see-through, `flat` has no effects and `classic` looks like i3dots. change anything and save it as your own
- palettes are in `theme/palettes`, copy one and change the colours to make your own. gtk 3 and 4 apps, folder icons, the terminal, neovim and the viewers all follow them
- `alt+shift+w` cycles through the wallpapers in `~/.config/hyprdots/walls`
- animations have a style, a curve and a speed for each kind: windows, workspaces, menus, overview
- blur has eleven variants. the last four (aurora, drops, heat, jar) move all the time and cost battery, the settings say so too

### bar
- `BAR_MODULES` in theme.conf sets what is shown on the right and in which order (`cpu`, `memory` and `filesystem` are also available)
- click the volume for the sound menu, middle click mutes, right click opens the mixer, scrolling changes the volume
- click the wi-fi name to switch, join or forget networks, and the bluetooth symbol to connect, pair or forget devices
- click the battery for quick settings: brightness, night light, power preset, refresh rate, keyboard light and keep awake
- click the bell for the notifications so far and do not disturb. the ones about a screenshot or a recording can still open the file
- signs appear next to the volume while a program uses the **camera** or the **microphone**, while the **screen is shared**, and while a **recording** runs. click one to see which program it is, or to stop the recording

### sound
- every program that plays something is listed with the title of the video or song, player buttons, its own volume and a mute button
- **play on several devices** sends the sound to more than one output at once, for example two pairs of earbuds, or the speakers and a tv. tick the devices, each keeps its own volume. the slider at the top and the volume keys change all of them together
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
- which program opens what is in `~/.config/hyprland-mimeapps.list`, it only counts in this session. the copy in the repository is `theme/apps/mimeapps.list`

### network
in the settings under `network`, together with wi-fi and bluetooth:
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

### laptop settings
- `alt+shift+p` or the armoury crate key. the first page shows battery, processor, memory, storage, fans and power use
- **screen**: brightness, refresh rate, scale, night light with its warmth and hours. an external screen can go left, right, above or below or show the same picture, and is remembered by its name. a new scale or refresh rate goes back after 15 seconds if you don't confirm it
- **power**: presets with asus mode, cpu limits and fan curves, and the battery charge limit. a preset can also switch blur, shadows and animations off, battery saver does
- **sleep and lid**: screen off, sleep and what shutting the lid does, separately for plugged in and on battery
- **graphics memory**: how much ram an amd apu reserves for graphics. it asks for your password and works after a reboot. shut windows down fully before changing it, not hibernated
- the left side has the main topics, some have tabs: power (sleep and lid), performance (monitor, graphics memory), theme (look, animations) and controls (pointer, keybinds)
- **monitor**: graphs of processor, memory, graphics, power, network and disk for the last minute, and the programs that use the most. it only measures while it is open
- these are shared with i3dots: `~/.config/laptop-sleep.conf`, `~/.config/laptop-presets` and `~/.local/state/laptop-*`
- `power-profiles-daemon` would overwrite the presets, `laptop-power-install` replaces it

### keybinds
mod is alt. `mod+/` or `mod+f1` shows all of them, the most important ones:<br>
`mod+enter` terminal<br>
`mod+shift+enter` files<br>
`mod+d` app launcher<br>
`mod+tab` window switcher<br>
`mod+o` or three fingers up: overview of all workspaces, drag windows between them<br>
`mod+1` to `mod+0` workspaces, with `shift` to move the window there<br>
`mod+shift+q` close, `mod+f` fullscreen, `mod+shift+space` float<br>
`mod+w` tabs, `mod+s` stack, `mod+e` back to normal<br>
`mod+r` resize mode<br>
`mod+minus` scratchpad<br>
`mod+shift+s` screenshot<br>
`mod+shift+v` start or stop recording<br>
`mod+shift+a` everything about capturing<br>
`mod+c` clipboard history<br>
`mod+n` notifications, `mod+grave` the last one again<br>
`mod+shift+t` theme, `mod+shift+w` next wallpaper<br>
`mod+shift+p` settings, `mod+shift+n` night light<br>
`mod+shift+x` lock, `mod+escape` power menu

### how it is built
`theme/` theme.conf, apply.sh, palettes, looks and templates<br>
`hypr/` hyprland config in lua, every part on its own so a mistake in one does not take the keys away<br>
`shell/` the quickshell part: bar, menus, notifications, overview, settings<br>
`bin/` scripts that do the work, most are also useful in a terminal<br>
`units/` systemd user services, they only run with hyprland<br>
`wrappers/` make alacritty, neovim, fastfetch, mpv, swayimg and zathura use this theme, only in this session

### if something is wrong
- bands in the webcam picture come from lamps when the camera expects another mains frequency. it is set to 50 or 60 hz by your time zone, `v4l2-ctl -d /dev/video0 --get-ctrl power_line_frequency` shows it (1 is 50 hz)
- logs: `journalctl --user -u 'hyprdots-*'`
- the bar and menus start again by themselves if they crash. without them `mod+shift+d` opens a plain launcher and `mod+ctrl+shift+e` logs out
- `mod+shift+c` reloads the settings, `mod+shift+r` also restarts the bar and menus
- x11 programs share one size, on a second screen with another scale they can look too big or small
- `bin/power-test` measures what the laptop draws from the battery, in both sessions
