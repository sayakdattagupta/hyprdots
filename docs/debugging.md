# debugging

something does not work. this is the way from what you see to the line that is wrong.

- [if the desktop is gone](#if-the-desktop-is-gone)
- [in five steps](#in-five-steps)
- [where to look](#where-to-look)
- [by symptom](#by-symptom)
- [while you change the shell](#while-you-change-the-shell)
- [going back](#going-back)
- [reporting it](#reporting-it)

## if the desktop is gone

| what is left | do |
|---|---|
| windows, but no bar | it comes back by itself. if not: `mod+shift+r` restarts it, `mod+enter` terminal, `mod+shift+d` launcher, `mod+escape` power menu, `mod+ctrl+shift+e` log out |
| a red bar with an error | hyprland does not like the config. if the keys do not work either, `alt+ctrl+enter` opens a terminal, `alt+ctrl+backspace` logs out |
| a black or frozen screen | `ctrl+alt+f3` is a text console. log in there |
| the login screen comes back at once | on the text console: `journalctl --user -b -e`, or choose another session |
| nothing starts after an update | choose another kernel in the boot menu, then `~/.config/hyprdots/bin/updates` on the text console goes back to before it |

## in five steps

before that, `./check system` finds the common things by itself.

1. **say what it should do**, and find the file in [which file does what](how-it-works.md#which-file-does-what)
2. **run the script by hand.** most of what goes wrong goes wrong in a script:
   ```sh
   ~/.config/hyprdots/bin/wifi json | jq
   bash -x ~/.config/hyprdots/bin/wifi json      # shows every step
   ```
   does it answer what it should? then the problem is in the shell. if not, it is in the script or below it
3. **look at the log** of the part, see below
4. **change it in `~/hyprdots`** and run `./install.sh`
5. **look again**, at the log and at the thing itself

## where to look

| part | how |
|---|---|
| the shell | `journalctl --user -u hyprdots-shell -b -e`. a mistake has the file and the line |
| all background parts | `journalctl --user -u 'hyprdots-*' -b`, `systemctl --user list-units 'hyprdots-*'` |
| hyprland's config | `hyprctl configerrors` |
| hyprland itself | `$XDG_RUNTIME_DIR/hypr/*/hyprland.log` |
| theme | run `~/.config/hyprdots/theme/apply.sh`, it says which value is wrong |
| layers and windows | `hyprctl layers`, `hyprctl clients` |
| what hyprland reports (package `socat`) | `socat -u UNIX-CONNECT:$XDG_RUNTIME_DIR/hypr/$HYPRLAND_INSTANCE_SIGNATURE/.socket2.sock -` |
| network | `journalctl -u NetworkManager -b -e`, `nmcli` |
| bluetooth | `journalctl -u bluetooth -b -e`, `bluetoothctl show` |
| sound | `wpctl status`, `pw-link -l`, `journalctl --user -u wireplumber -b` |
| passwords and rights | `journalctl -b -g polkit` |
| a crash | `coredumpctl list`, `coredumpctl info <number>` |

## by symptom

| what | why, and what to do |
|---|---|
| the bar is gone after a change | the shell does not load. the last lines of its log name the file |
| the bar is there, but one part is missing | its name in `BAR_MODULES`, or `shown` is false. the wi-fi and bluetooth signs only exist with a card |
| a page is empty or does not change | run its script with `json`. no output or broken json is shown as nothing |
| a setting jumps back | the script failed, or something else sets it again. run the same command by hand |
| a new file is ignored, or something else shows up | two files with the same name in `shell/` |
| colours are wrong in one program | is it started through the wrapper? `which alacritty` has to say `~/.config/hyprdots/wrappers`. look at its file in `generated/` |
| a program looks blurred or too big | x11 programs share one size, `xrdb -query` shows `Xft.dpi` |
| a key does nothing | `hyprctl binds -j \| jq '.[] \| select(.key == "G")'`. an active submap (resize mode) or a program that grabs the keyboard also stops them |
| no notifications | do not disturb, quiet hours, or the program is set to "list only" (settings, history, do not disturb). if it is in the history, it did arrive |
| the wrong program opens a file | `gio mime image/png` and `xdg-mime query filetype <file>`, then settings, programs |
| no sound, or on the wrong device | `wpctl status` shows with `*` what is chosen. switch the equaliser off to see if it is that |
| the microphone is bad on earbuds | bluetooth can do good sound or a microphone, not both |
| screen sharing shows nothing | `systemctl --user restart xdg-desktop-portal-hyprland xdg-desktop-portal` |
| the webcam picture has dark bands | flicker of the lamps. `v4l2-ctl -d /dev/video0 --get-ctrl power_line_frequency` has to fit the power grid of your country (1 is 50 hz, 2 is 60 hz) |
| it keeps asking for a password | `journalctl -b -g polkit` shows which program asks and what for |
| the laptop does not sleep | sound is playing, or "keep awake" is on. `systemd-inhibit --list` |
| the battery empties fast | `bin/power-test` measures it. moving blur variants cost the most |
| after an update everything crashes | quickshell may have to be built again for a new qt, its log says so. go back in settings, maintenance, until it is |

## while you change the shell

faster than installing each time:

```sh
cp shell/settings/SoundPage.qml ~/.config/hyprdots/shell/settings/
systemctl --user restart hyprdots-shell && sleep 2 && journalctl --user -u hyprdots-shell -n 20 --no-pager
```

- `console.log("here", value)` shows up in that log
- a page can be opened from the terminal: `qs ipc --path ~/.config/hyprdots/shell call settings open Sound`
- lua can be tried without a file: `hyprctl eval 'hl.notification.create({ text = "hi", timeout = 2000 })'`
- for a script: put the values it reads into a folder of its own, see [testing](testing.md)

## going back

| to | do |
|---|---|
| the last commit, one file | `git restore <file>`, then `./install.sh` |
| an older version | `git log`, `git checkout <commit>`, `./install.sh`. back again with `git checkout main` |
| before the last install | `cp -a ~/.config/hyprdots-backup-<date>/hyprdots/. ~/.config/hyprdots/`, then `mod+shift+r` |
| the default look | settings, appearance, look, "Glass" |
| the shortcuts as they came | settings, controls, keybinds, "Reset", or `~/.config/hyprdots/bin/keys reset` |
| the theme.conf from the repository | `./install.sh --fresh`, the old one is in the backup |
| older packages | settings, maintenance, or `~/.config/hyprdots/bin/updates` |

## reporting it

the most useful things: what you did, what you expected, what happened, the last 30 lines of the log, and

```sh
hyprctl version | head -1; qs --version; pacman -Q hyprland quickshell; git -C ~/hyprdots log -1 --oneline
```

look through logs before you post them, they can hold names of networks, devices and files.
