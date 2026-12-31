# theme

one file with all the values, `theme.conf`, and one script, `apply.sh`, that writes the config of every program from it.

- [how it works](#how-it-works)
- [theme.conf](#themeconf)
- [palettes](#palettes)
- [looks](#looks)
- [icons](#icons)
- [templates](#templates)
- [programs that follow the theme](#programs-that-follow-the-theme)

## how it works

```mermaid
flowchart LR
    conf["theme.conf"] --> apply["apply.sh"]
    pal["palettes/*.palette"] --> apply
    ic["icons/nerd.sh or text.sh"] --> apply
    tpl["templates/*"] --> apply
    apply --> gen["generated/*"] --> all["hyprland, the shell, terminal,<br/>neovim, gtk, lock screen, …"]
```

`~/.config/hyprdots/theme/apply.sh`:
1. reads theme.conf and the palette and checks every value. a wrong one is named, and nothing is written
2. replaces `{{name}}` in every template. a file that comes out the same is left alone, so nothing reloads for no reason
3. tells only the programs whose files have changed

`apply.sh --no-reload` only writes the files. `apply.sh --list` names the palettes.

the settings change the same file through `bin/look`, `bin/theme-set` and `bin/controls`. your copy is `~/.config/hyprdots/theme/theme.conf`, an update keeps it and adds what is new.

## theme.conf

plain `NAME="value"` lines, read by bash. after changing it by hand run `apply.sh`.

a value that would make the desktop unusable is refused with a message, and the old look stays: `SCALE` has to be 0.5 to 4, windows and menus at least 0.1 solid, fonts 5 to 60, `TERMINAL` the name of a program without options. the limits are at the top of `apply.sh`.

### colours, wallpaper, fonts

| name | value |
|---|---|
| `PALETTE` | name of a file in `theme/palettes` |
| `WALLPAPER` | a picture, relative to `~/.config/hyprdots` or a whole path |
| `WALLPAPER_MODE` | `fill` cuts off what does not fit, `max` shows all of it, `scale` stretches, `center` keeps its size |
| `WALLPAPER_CHANGE` | another picture by itself: `off`, `unlock`, or every `30m` `1h` `3h` `1d` |
| `WALLPAPER_ORDER` | `random` or `name` |
| `SHOT_COPY` | `on`: a screenshot is on the clipboard at once. `off`: it is only saved |
| `SCALE` | size of everything on the built-in screen, like 1.6 |
| `FONT`, `FONT_SIZE` | the desktop, ibm plex sans to start with. every other font follows it as long as it is empty, and every size as long as it is 0 |
| `FONT_FALLBACK` | when that font is not installed |
| `BAR_FONT`, `BAR_FONT_SIZE` | the bar |
| `APP_FONT`, `APP_FONT_SIZE` | programs, their menus and buttons |
| `TERM_FONT`, `TERM_FONT_SIZE` | terminal, neovim, code in programs. jetbrains mono to start with |
| `LOCK_FONT`, `LOCK_CLOCK_SIZE` | lock screen |
| `SUB_FONT`, `SUB_FONT_SIZE` | subtitles |
| `ICONS` | `auto`, `nerd` (signs from a nerd font) or `text` (words) |

### shape and transparency

| name | value |
|---|---|
| `GAPS_INNER`, `GAPS_OUTER` | pixels between windows, and more of it around them |
| `SMART_GAPS` | `on`: none when there is only one window |
| `BORDER` | width in pixels |
| `BORDER_COLOR`, `BORDER_IDLE` | of the window in use and the others: `accent`, `accent2`, `blend` (both), `overlay`, `muted`, `none` or `#rrggbb` |
| `POPUP_BORDER` | `thin` or `match` (like windows) |
| `RADIUS`, `ROUNDNESS` | corners in pixels, 0 is square. 2 is a circle, more is squarer |
| `SHADOWS`, `SHADOW_SIZE` | `off`, `soft` or `hard` |
| `OPACITY_ACTIVE`, `OPACITY_INACTIVE` | windows, 1 is solid |
| `TERM_OPACITY`, `BAR_OPACITY`, `POPUP_OPACITY` | terminal, bar, menus |
| `INACTIVE_DIM` | how much darker windows are that are not in use, 0 to 1 |
| `OPACITY_SOLID` | window classes that always stay solid, with spaces |
| `BLUR`, `BLUR_SIZE`, `BLUR_PASSES` | behind transparent things |
| `BLUR_VARIANT` | `kawase` `frost` `prism` `acrylic` `haze`, and the moving ones `aurora` `drops` `heat_shimmer` `fluid_jar` `ripple` `water` |
| `OVERVIEW_BLUR` | the wallpaper behind the overview |

### animations

each is a style and a curve: `"popin snappy"`. curves: `smooth` `snappy` `linear` `spring` `bouncy`.

| name | styles |
|---|---|
| `ANIMATIONS` | `on`, `off` |
| `ANIM_SPEED` | 2 takes twice as long, 0.5 half as long |
| `ANIM_OPEN`, `ANIM_CLOSE` | `off` `fade` `popin` `slide` `gnomed` |
| `ANIM_MOVE`, `ANIM_FADE` | `on` `off` |
| `ANIM_WORKSPACE` | `off` `fade` `slide` `slidevert` `slidefade` |
| `ANIM_LAYERS` | menus: `off` `fade` `popin` `slide` |
| `ANIM_OVERVIEW` | `off` `fade` `zoom` |
| `WOBBLE`, `MOTION_BLUR` | `on`, `off` |

### bar

| name | value |
|---|---|
| `BAR_STYLE` | `islands`, `floating` or `full` |
| `BAR_POSITION` | `top`, `bottom` |
| `BAR_HEIGHT`, `BAR_BORDER` | pixels |
| `BAR_MODULES` | what is on the right, in this order: `pulseaudio` `network` `bluetooth` `battery` `notifications` `tray` `power`, also `cpu` `memory` `filesystem` |
| `WS_STYLE` | workspaces as `numbers` or `dots` |
| `CLOCK_FORMAT`, `CLOCK_FORMAT_ALT` | like in `date`. the second one after a right click. `%I` or `%l` switches everything to 12 hours |

### controls

| name | value |
|---|---|
| `MOD` | the main key: `Mod4` is super, `Mod1` is alt |
| `TERMINAL` | the program for `mod+enter` |
| `TOUCHPAD_SPEED`, `MOUSE_SPEED` | -1 to 1 |
| `TOUCHPAD_SCROLL`, `MOUSE_SCROLL` | 1 is normal, 2 twice as far |
| `TOUCHPAD_NATURAL`, `MOUSE_NATURAL` | `on`: the page follows the fingers |
| `TOUCHPAD_TAP`, `TOUCHPAD_TYPING` | tap to click, ignore it while typing |
| `TOUCHPAD_CLICK` | right click with two `fingers` or in the `corners` |
| `MOUSE_ACCEL`, `MOUSE_LEFT` | acceleration, left-handed |
| `GESTURES` | `on`, `off` |
| `GESTURE_3_SIDE`, `GESTURE_4_SIDE` | `workspace` `carry` `windows` `tracks` `none` |
| `GESTURE_3_UP`, `GESTURE_3_DOWN`, `GESTURE_4_UP`, `GESTURE_4_DOWN`, `GESTURE_TOGETHER`, `GESTURE_SPREAD` | `desktop` `larger` `smaller` `none`, or the description of a key like `Overview` |
| `GESTURE_REACH`, `GESTURE_NATURAL`, `GESTURE_NEW` | 2 needs half the way. workspaces follow the fingers. a new one at the end |
| `KB_LAYOUT`, `KB_VARIANT` | keyboard languages like `us,de`, and their variants in the same order |
| `KB_CAPS` | caps lock is `normal`, `escape`, `control` or `off` |
| `KB_COMPOSE`, `KB_NUMLOCK` | right alt as compose key, num lock at login |
| `KB_SWAP` | `on` swaps alt and super on external keyboards |
| `KB_DELAY`, `KB_RATE` | milliseconds until a key repeats, times per second |

### screen

| name | value |
|---|---|
| `VRR` | variable refresh rate: `off`, `fullscreen`, `on` |
| `TEARING` | `on`: games may skip waiting for the screen |
| `NIGHT_START`, `NIGHT_END` | hours of the night light, like `19:00` |

## palettes

a palette is a file with colours, `theme/palettes/monk.palette` for example. copy it, change `name` and the colours, done: it is in the settings.

| name | for |
|---|---|
| `dark` | 1 or 0. tells programs which of their own themes fits |
| `bg`, `bg_alt` | background, and that of the bar |
| `surface`, `overlay` | boxes, and lines and quiet buttons |
| `fg`, `fg_dim`, `muted` | text, less important text, barely there |
| `accent`, `on_accent` | what is chosen, and text on it |
| `accent2` | a second colour |
| `urgent`, `warn`, `ok` | errors, warnings, good news |
| `color0` to `color15` | the sixteen colours of the terminal |

`wallpaper.palette` is made by `bin/wallpaper-colours`, so changes in there are lost. to keep a version of it, copy it under another name.

`on_accent` has to be readable on `accent`, and `muted` on `bg`. your own are kept by an update, best under a new name.

## looks

a look is a set of values for everything except wallpaper, fonts and controls. the included ones are in `theme/looks` (`Ink`, `Glass`, `Flat`, `Classic`), yours in `~/.config/hyprdots/looks`. they are saved from the settings, or with `bin/look save <name>`.

power presets can switch the expensive effects off, the list of those is `theme/effects-off`.

## icons

`theme/icons/nerd.sh` has the signs, `text.sh` the same names as words. a new sign goes into both, as `ic_<name>`, and is `Theme.ic.<name>` in the shell. look for signs on [nerdfonts.com](https://www.nerdfonts.com/cheat-sheet).

## templates

| template | for |
|---|---|
| `theme.lua` | hyprland |
| `shell.json` | the shell |
| `alacritty.toml` | terminal |
| `nvim-colors.lua`, `nvim-copy.lua` | neovim: colours, and copying with the mouse and ctrl+c |
| `gtk3.css`, `gtk4.css`, `gtk-index.theme`, `folder.svg`, `icons-index.theme` | gtk programs and their folders |
| `session.env` | gtk fonts and theme, read by `bin/session` |
| `Xresources` | size and colours of x11 programs |
| `hyprlock.conf` | lock screen |
| `fuzzel.ini` | plain launcher |
| `hyprtoolkit.conf` | hyprland's own dialogs |
| `mpv.conf`, `mpv-osc.conf`, `swayimg.lua`, `zathurarc` | videos, pictures, documents |
| `fastfetch.jsonc` | system information in the terminal |
| `sddm-Main.qml`, `sddm-theme.conf`, `sddm-metadata.desktop` | login screen, installed by `./setup login` |

`{{name}}` is replaced by the value of that name from the list `vars` in `apply.sh`. for a colour there is also `{{accent_hex}}`, without the `#`. a name that does not exist stops with an error.

## programs that follow the theme

your own configs in `~/.config`, which other desktops on the same system use too, are not touched. so hyprland puts `wrappers/` in front of `PATH`: `alacritty` there is a script that starts the real one with `generated/alacritty.toml`. it only counts in this session.

to add a program, `foo` for example:
1. `theme/templates/foo.conf` with `{{bg}}`, `{{accent}}`, `{{term_font}}` and so on
2. in `apply.sh`, next to the others: `render foo.conf foo.conf`
3. if it can take the path of its config: `wrappers/foo`, copied from `wrappers/swayimg`
4. `./install.sh`
