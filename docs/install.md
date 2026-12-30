# installing

- [what you need](#what-you-need)
- [a fresh system](#a-fresh-system)
- [only the desktop](#only-the-desktop)
- [updating](#updating)
- [optional packages](#optional-packages)
- [what setup and install.sh do](#what-setup-and-installsh-do)
- [moving to a new system](#moving-to-a-new-system)
- [on another laptop](#on-another-laptop)
- [removing it](#removing-it)

## what you need

arch linux with a normal user, sudo and internet. it is made for a laptop with amd graphics, but nothing depends on that. hyprland has to be as new as in the arch repositories, because its config language changes now and then.

## a fresh system

```sh
git clone https://github.com/sayakdattagupta/hyprdots.git ~/hyprdots
cd ~/hyprdots && ./setup
```

it asks for your password. then restart and choose "Hyprland" on the login screen. to see first what it would do, run `./setup --show`.

## only the desktop

if arch is running already:

```sh
sudo pacman -Syu --needed $(grep -v '^#' packages)
./install.sh
```

log out, choose "Hyprland" on the login screen and log in. `install.sh` does not need sudo, and says so when something is missing or not switched on.

## updating

```sh
cd ~/hyprdots && git pull && ./install.sh
```

your `theme.conf`, looks, palettes and wallpapers are kept, settings that are new are added. `./install.sh --fresh` replaces theme.conf too. what was there before is in `~/.config/hyprdots-backup-<date>`, the last five are kept.

## optional packages

everything in `packages` is needed. these only add something, the settings tell you when one is missing:

| package | for |
|---|---|
| firefox, neovim, fastfetch | are themed when they are there |
| nm-connection-editor | "edit connections" |
| pavucontrol | "open mixer" |
| firewalld | firewall |
| networkmanager-openvpn | openvpn files. wireguard works without |
| dnsmasq, iw, wireless-regdb | hotspot |
| qrencode | wi-fi as a qr code |
| usbmuxd | internet from an iphone |
| gvfs-afc | files of an iphone |
| noise-suppression-for-voice | microphone without noise |
| tesseract-data-… | more languages for text from the screen |
| hplip, gutenprint | older printers |

## what setup and install.sh do

`setup` runs these parts, each can be run alone (`./setup packages`):

| part | does | changes |
|---|---|---|
| `packages` | installs what is missing | with pacman |
| (desktop) | runs `install.sh` | your home folder |
| `services` | switches on networkmanager, bluetooth, printing and the login screen | systemd |
| `laptop` | power presets and charge limit, if the laptop has them | `/usr/local/lib`, `/etc/systemd`, `/etc/udev`, and one sudo rule for exactly one command |
| `login` | gives the login screen the same theme | `/usr/share/sddm/themes/hyprdots`, `/etc/sddm.conf.d` |

`install.sh` only writes to your home folder:

| to | what |
|---|---|
| `~/.config/hyprdots` | everything, with `generated/` |
| `~/.config/hypr` | the file that loads it |
| `~/.config/systemd/user` | the units |
| `~/.config/hyprland-mimeapps.list` | which program opens what |
| `~/.local/share/themes`, `icons`, `applications` | gtk theme, folders, a few launcher entries |

then it checks the hyprland config, restarts the shell, and tells you if the bar does not show up.

## moving to a new system

```sh
~/.config/hyprdots/bin/backup save             # or: save --network
```

packs what is yours into one file: settings, looks, palettes, wallpapers, calendars, default and startup programs, sleep and lid, power presets, the charge limit and the list of installed programs. with `--network` also wi-fi with its passwords, vpns and the firewall. **it is not encrypted**, keep it private.

on the new system run `./setup <file>` instead of `./setup`. it asks whether to install your other programs too.

not in it: documents, browser profiles, settings of other programs.

## on another laptop

- power presets, fan curves and the charge limit only show up if the laptop has them
- `SCALE` in theme.conf fits a sharp 14 inch screen. for a normal one use 1
- `power-profiles-daemon` would overwrite the power presets, `setup laptop` switches it off

## removing it

```sh
systemctl --user disable hyprdots-{session,shell,wallpaper,idle,lid,night,clipboard,guard,equaliser,microphone}
rm ~/.config/systemd/user/hyprdots-*.service ~/.config/hypr/hyprland.lua
rm -r ~/.config/hyprdots ~/.config/systemd/user/hyprland-session.target.d
```

do it from another session or a text console. your calendars stay in `~/.local/share/hyprdots`, the rest of what is saved is listed under [where things are saved](how-it-works.md#where-things-are-saved). what `setup laptop` installed is switched off with `sudo systemctl disable --now laptop-power battery-charge-limit`.
