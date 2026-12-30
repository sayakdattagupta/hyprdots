# the manual

for using it, understanding it, repairing it and building on it. you do not need to have worked with hyprland or quickshell before.

| | |
|---|---|
| **using it** | |
| [installing](install.md) | a fresh system, only the desktop, updating, moving, removing |
| [using it](using.md) | everything it can do, part by part |
| [keys](keys.md) | every shortcut |
| **understanding it** | |
| [how it all fits together](how-it-works.md) | start here. diagrams, which file does what, where things are saved |
| [theme](theme.md) | theme.conf with every value, palettes, looks, templates |
| [hyprland](hyprland.md) | windows, keys, gestures |
| [the shell](shell.md) | bar, menus, settings: how the qml part is built |
| [scripts](scripts.md) | every script, what it takes and gives |
| **changing it** | |
| [debugging](debugging.md) | something is broken. by symptom, and step by step |
| [adding features](adding.md) | rules, recipes, and a complete example |
| [testing](testing.md) | without breaking your own desktop |
| [checklist](checklist.md) | what was tested, and what is still open |

## i want to…

| | |
|---|---|
| change a colour, font or size | [theme.conf](theme.md#themeconf) |
| add or change a shortcut | [a key](adding.md#a-key) |
| show something in the bar | [the example](adding.md#a-complete-feature-a-note-in-the-bar) |
| add a setting | [a switch that is a setting](adding.md#a-switch-that-is-a-setting-in-themeconf) |
| know what happens when i click something | [this diagram](how-it-works.md#what-happens-when-you-click-something) |
| find the file for something i see | [which file does what](how-it-works.md#which-file-does-what) |
| get the bar back | [if the desktop is gone](debugging.md#if-the-desktop-is-gone) |
| undo an update | [updates and going back](using.md#updates-and-going-back) |

## words

| word | means |
|---|---|
| the shell | the program that draws bar, menus and settings (quickshell). not bash |
| dropdown | a menu below the bar |
| page, tab, topic | the settings have topics on the left, a topic has pages as tabs |
| look | a saved set of values for the appearance |
| preset | a saved set of values for power and fans |
| layer | something that is not a window, like the bar |
| unit | something systemd starts, in `units/` |
| generated | written by `apply.sh`, never changed by hand |
