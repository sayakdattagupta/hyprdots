# hyprdots

a dark, square desktop for [hyprland](https://hypr.land) on arch, with its own bar, menus and settings, made with [quickshell](https://quickshell.org). it began as dotfiles for my laptop and has a settings window for nearly everything now, so you rarely have to open a config file.

![a desktop with three windows](docs/images/desktop.jpg)

| | |
|---|---|
| ![the wi-fi menu](docs/images/wifi.jpg) | ![pairing a phone](docs/images/bluetooth.jpg) |
| menus below the bar, here wi-fi | pairing a phone, in the settings |
| ![the equaliser](docs/images/sound.jpg) | ![the search in another look](docs/images/look.jpg) |
| an equaliser for each device | the search, in the look "glass" with other colours |

![overview of all workspaces](docs/images/overview.jpg)

### what it does
- **one file for the look**: colours, fonts, gaps, blur and animations are in `theme/theme.conf`, every program follows. eleven palettes, four looks, or your own
- **settings** for network, screens, sound, printing, power, storage, updates, touchpad, keyboard and more
- **search** with `alt+space`: programs, files, windows, clipboard, emoji, every setting, sums and timers
- **capture**: screenshots, recording of the screen or a single window, text and qr codes from the screen
- **works without a mouse**: everything can be reached with the keyboard, `ctrl+/` shows how
- **laptop things**: power presets with fan curves, charge limit, what the lid does, battery history, gestures
- **careful**: a wrong scale, dns or address goes back by itself, updates keep a restore point, and looking at a page never asks for a password
- next to [i3dots](https://github.com/sayakdattagupta/i3dots), its predecessor: both can be installed, you pick one on the login screen

### install
on a fresh arch with a normal user, sudo and internet:
```sh
git clone https://github.com/sayakdattagupta/hyprdots.git ~/hyprdots
cd ~/hyprdots && ./setup
```
then restart and choose "Hyprland" on the login screen. `./setup --show` only lists what it would do.

if arch is running already and you only want the desktop:
```sh
sudo pacman -Syu --needed $(grep -v '^#' packages)
./install.sh
```
this only writes to your home folder, and keeps what it replaces in `~/.config/hyprdots-backup-<date>`. running it again updates everything and keeps your settings. more in [installing](docs/install.md), also about optional packages, moving to another laptop and removing it.

### the first keys
`mod` is alt.

| | |
|---|---|
| `mod+/` | all shortcuts |
| `alt+space` | search everything |
| `mod+enter` | terminal |
| `mod` and an arrow | go to the next window, with `shift` move it |
| `mod+1` to `mod+0` | workspaces, with `shift` take the window there |
| `mod+o` | overview |
| `mod+shift+q`, `mod+f` | close, fullscreen |
| `mod+shift+p`, `mod+shift+t` | settings, colours |
| `mod+shift+s`, `mod+shift+v` | screenshot, recording |
| `mod+shift+x`, `mod+escape` | lock, power menu |

### the manual
**[docs](docs/README.md)** explains all of it: for using it, repairing it and building on it.

| using | understanding | changing |
|---|---|---|
| [installing](docs/install.md) | [how it all fits together](docs/how-it-works.md) | [debugging](docs/debugging.md) |
| [using it](docs/using.md) | [theme](docs/theme.md) | [adding features](docs/adding.md) |
| [keys](docs/keys.md) | [hyprland](docs/hyprland.md) | [testing](docs/testing.md) |
| | [the shell](docs/shell.md) | [checklist](docs/checklist.md) |
| | [scripts](docs/scripts.md) | |

### how it is built
the shell only shows things, small scripts do the work. every button runs a script from `bin/` that you can also run in a terminal.

```mermaid
flowchart LR
    you(["you"]) -- "keys" --> hypr["<b>hyprland</b><br/>windows, keys<br/>hypr/"]
    you -- "clicks" --> shell["<b>the shell</b><br/>bar, menus, settings<br/>shell/"]
    hypr --> shell
    shell -- "runs" --> bin["<b>scripts</b><br/>bin/"]
    bin -- "json" --> shell
    bin --> system["networkmanager, bluez,<br/>pipewire, cups, pacman, …"]
    theme["<b>theme</b><br/>theme.conf"] -.-> hypr & shell & apps["terminal, neovim,<br/>gtk programs"]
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

### if something is wrong
- the bar comes back by itself if it crashes. `mod+shift+r` restarts it, `mod+shift+d` is a launcher that works without it
- errors: `journalctl --user -u 'hyprdots-*' -b` and `hyprctl configerrors`
- everything else, by symptom, is in [debugging](docs/debugging.md)

### thanks
to the people behind hyprland, quickshell and all the programs this only puts a face on. the wallpaper is "the monk by the sea" by caspar david friedrich. fonts: [jetbrains mono nerd font](https://github.com/ryanoasis/nerd-fonts), or [fantasque sans mono](https://github.com/belluzj/fantasque-sans) without it.
