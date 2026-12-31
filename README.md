# hyprdots

my personal desktop for [hyprland](https://hypr.land) on arch, made using [quickshell](https://quickshell.org)

![a desktop with three windows](docs/images/desktop.jpg)

| | |
|---|---|
| ![the search](docs/images/search.jpg) | ![the capture panel](docs/images/capture.jpg) |
| the search, with another look and palette | screenshots and recording |
| ![palettes and wallpapers](docs/images/theme.jpg) | ![connected devices](docs/images/devices.jpg) |
| colours and wallpapers | connected devices |

![overview of all workspaces](docs/images/overview.jpg)

### what it does
- **one theme for everything**: colours, fonts, gaps, blur and animations apply to the desktop, terminal, neovim and gtk programs at once. eleven palettes and four looks to start from, colours taken from your wallpaper, or make your own
- **settings** in one window: network, screens, sound, devices, printing, power, storage, updates, touchpad, keyboard and more
- **android phones** by usb: their screen and camera in a window, as a microphone, files and new photos
- **search** with `super+space`: programs, files, windows, clipboard history, emoji and settings. it also calculates and sets timers
- **capture**: screenshots, recordings of the screen or a single window, and copying text or qr codes from the screen
- **keyboard**: every menu and window works without a mouse. `ctrl+/` shows the shortcuts of the one you are in, and a training teaches you the rest
- **laptop**: power presets with fan curves, a charge limit, battery history and touchpad gestures
- **backup**: your files and settings in one compressed, encrypted file, for a cloud or a usb drive
- **going back**: if an update breaks something, return to the package versions from before it

### install
on a fresh arch with a normal user, sudo and internet:
```sh
git clone https://github.com/sayakdattagupta/hyprdots.git ~/hyprdots
cd ~/hyprdots && ./setup
```
then restart and choose "Hyprland" on the login screen. to see first what it would do, run `./setup --show`.

if arch is running already and you only want the desktop:
```sh
sudo pacman -Syu --needed $(grep -v '^#' packages)
./install.sh
```
`install.sh` only writes to your home folder, and keeps a copy of what it replaces. updating, optional packages, moving to another laptop and removing it are explained in [installing](docs/install.md).

`./check` tests whether everything works, without changing anything ([testing](docs/testing.md)).

### the manual
start at **[docs](docs/README.md)**, or go straight to:

| using | understanding | changing |
|---|---|---|
| [installing](docs/install.md) | [how it all fits together](docs/how-it-works.md) | [debugging](docs/debugging.md) |
| [using it](docs/using.md) | [theme](docs/theme.md) | [adding features](docs/adding.md) |
| [keys](docs/keys.md) | [hyprland](docs/hyprland.md) | [testing](docs/testing.md) |
| | [the shell](docs/shell.md) | |
| | [scripts](docs/scripts.md) | |
