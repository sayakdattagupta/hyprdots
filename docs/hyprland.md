# hyprland

windows, keys, screens and gestures. the config is [lua](https://www.lua.org/manual/), the functions that hyprland offers are listed with their types in `/usr/share/hypr/stubs/hl.meta.lua`, an example is `/usr/share/hypr/hyprland.lua`.

- [the files](#the-files)
- [how a value gets there](#how-a-value-gets-there)
- [keys](#keys)
- [gestures](#gestures)
- [windows and layers](#windows-and-layers)
- [trying something](#trying-something)

## the files

`install.sh` puts `hypr/hyprland.lua` to `~/.config/hypr/hyprland.lua`. it only loads the others, one by one from `~/.config/hyprdots/hypr`:

| file | for |
|---|---|
| `hyprland.lua` | loads the rest. a mistake in one file is shown, the others go on, and `alt+ctrl+enter` opens a terminal then |
| `keys.lua` | every shortcut. loaded first, so nothing can take the keys away |
| `session.lua` | environment for programs, starts `hyprland-session.target` |
| `input.lua` | mouse, touchpad, keyboard, in a function called `INPUT` |
| `gestures.lua` | the touchpad, in a function called `GESTURES` |
| `monitors.lua` | the built-in screen, and external ones as you left them |
| `windows.lua` | which windows float, sizes, rules for single programs |
| `look.lua` | gaps, borders, blur, animations |

## how a value gets there

`theme/apply.sh` writes `generated/theme.lua`. `hyprland.lua` reads it into the table `T`, so a setting is `T.gaps_inner` or `T.input.natural`.

| function | does | called by |
|---|---|---|
| `RELOOK()` | reads `T` again and runs `look.lua` | `apply.sh`, when only the look has changed |
| `RELOOK({ radius = 20 })` | the same with values that are not saved | the look page, while you drag |
| `REINPUT()` | reads `T` again, then `INPUT()` and `GESTURES()` | `bin/controls` |
| `PRESS("Files")` | what the key with this description does | search, gestures |
| `hyprctl reload` | everything from the start | `apply.sh`, when something in `core` of `theme.lua` has changed |

a full reload also sets up the screens again, that is why the others exist.

## keys

```lua
bind("MOD + SHIFT + Return", "Files", run(bin .. "defaults files"))
```

- `MOD` is replaced by the main key, `MOD` in theme.conf (super)
- keys that were changed in the settings are in `keys-own.lua`, which `bin/keys` writes from `keys.json`. they win over what stands in `keys.lua`. shortcuts with `fixed = true` cannot be changed one by one
- `REKEYS()` sets all keys again without a reload, `RECORD(true)` makes hyprland ignore them for up to 12 seconds, so the settings can wait for new ones
- the description is shown in the list of shortcuts, and is the name for `PRESS`
- `shell("search", plan_b)` opens a part of the shell. without the shell, `plan_b` runs, so terminal, launcher and power menu always work
- the list of all of them is in [keys](keys.md)

adding one: [adding features](adding.md#a-key).

## gestures

`gestures.lua` recognises them itself, because hyprland runs a function only when the fingers are lifted, however little they moved. here an action runs during the movement after a certain distance, and moving back before lifting takes it back.

- what each one does is in theme.conf (`GESTURE_3_UP` and so on): one of the words in `own` and `side` in that file, or the description of any key
- in hyprland's language `pinchin` means that the fingers move apart
- they arrive while the screen is locked too, so every handler asks `locked()` first
- without a touchpad: `hyprctl eval 'TRY_GESTURE(3, "vertical", { -90 })'` swipes up, `hyprctl eval 'TRY_GESTURE({ 90 })'` goes back without lifting

## windows and layers

rules are in `windows.lua`:

```lua
hl.window_rule({ name = "calculator", match = { class = "^gnome-calculator$" }, float = true, center = true })
```

find out what a window is called with `hyprctl clients`, or `hyprctl activewindow` after a few seconds: `sleep 3; hyprctl activewindow`.

hidden windows (`mod+m`) and the scratchpad are on the workspace `special:scratch`. the ones from the scratchpad carry the tag `scratch`.

## trying something

```sh
hyprctl eval 'hl.config({ general = { gaps_out = 40 } })'     # at once, gone after a reload
hyprctl getoption input:kb_layout                             # what is set
hyprctl configerrors                                          # what is wrong
hyprctl binds                                                 # what is bound
Hyprland --verify-config                                      # checks the files. it really runs them, install.sh does it in an empty environment
```

names and options change between versions. the notes for each one are on [github](https://github.com/hyprwm/Hyprland/releases), and the stubs always fit the version you have.
