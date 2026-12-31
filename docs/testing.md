# testing

how to find out whether everything works, and how to try things without breaking the desktop you are sitting in.

- [everything at once](#everything-at-once)
- [when something is wrong](#when-something-is-wrong)
- [adding a test](#adding-a-test)
- [not tried on real hardware yet](#not-tried-on-real-hardware-yet)
- [scripts](#scripts)
- [the shell and hyprland](#the-shell-and-hyprland)
- [a desktop inside the desktop](#a-desktop-inside-the-desktop)
- [what not to test on your own system](#what-not-to-test-on-your-own-system)
- [the manual](#the-manual)

## everything at once

```sh
./check                    # all of it, about three minutes
./check system             # only this laptop, a few seconds
./check logic backup       # a single test
```

nothing of yours is changed. all parts except `system` run in a sealed box without network, devices or your files, and `system` only looks.

| part | what it does |
|---|---|
| `code` | syntax of all files, names that do not exist, keys that are bound twice, the manual |
| `theme` | every palette with every look, contrast, and values that make no sense for every setting. your own theme too, on a copy |
| `scripts` | every script with nothing, with nonsense, and without the services it needs |
| `logic` | sums, calendar, backup, going back after an update, installing over your own settings, trying a screen scale |
| `desktop` | starts hyprland and the shell on a screen that does not exist, opens every page and menu, changes the look, plugs a second screen in and out, and watches the memory. needs `sudo pacman -S labwc` |
| `system` | services, log, crashes, whether the installed copy is the one from here, whether saved files can be read, space |

`skipped` means that a program for this test is missing, it says which. run it after an update of the system, and before you commit.

## when something is wrong

each line below `WRONG` is one finding, with the file or the command where there is one. `./check system` mostly says what to run. for the rest: [debugging](debugging.md).

sums, calendar files and values are partly made at random, so a rare case can show up in one run and not in the next. the line has the input that caused it.

## adding a test

a test is a function in `tests/<part>.py` that yields a text for everything that is wrong, and nothing if all is well. add it to the list `TESTS` at the end of the file.

```python
def palettes_exist():
    with Box() as b:                              # an empty home with hyprdots in it, gone afterwards
        r = b.run(b.config + "/bin/palettes")     # runs in there
        if "Nord" not in r.stdout: yield "Nord is missing"
```

`b.stub("sudo", "echo no")` replaces a program, `raise Skip("needs x")` or `needs("x")` skips the test. then break on purpose what it tests, to see that it notices.

## not tried on real hardware yet

these work with simulated devices and networks. if one does not work for you, that is the first place to look:

- `./setup` on a completely fresh arch
- hotspot while connected to wi-fi, internet from a phone
- wi-fi with user names (eduroam), login pages of hotels
- everything under `phone`: screen, camera, microphone, photos
- encrypted dns, openvpn with user name and password

## scripts

scripts find everything through the environment, so give them another one:

```sh
t=$(mktemp -d); mkdir -p "$t/config/hyprdots"
XDG_CONFIG_HOME=$t/config XDG_DATA_HOME=$t/data XDG_STATE_HOME=$t/state bin/defaults json | jq
```

- `HOME`, `XDG_CONFIG_HOME`, `XDG_DATA_HOME` and `XDG_STATE_HOME` keep them away from your files. `scan save` and `shot` use `HOME`
- some take a stand-in for the real thing, the list is in [scripts](scripts.md#for-tests)
- a program can be replaced by a script of the same name in a folder at the front of `PATH`: a pretend `sudo` that only writes down what it was asked, a pretend `scanimage` that gives a picture
- a real networkmanager without a card, or a real pacman with a system of its own, can run in a namespace: `bwrap --unshare-user --uid 0 --unshare-net …` with its own `/etc/NetworkManager`, `/run` and bus

ask of each script: what does it do without arguments, with wrong ones, when the program it needs is missing, and when it is stopped half way?

## the shell and hyprland

- `Hyprland --verify-config` runs the config for real. do it like `install.sh`, with an empty `XDG_RUNTIME_DIR` and without a bus
- sizes and colours: try another palette, a round look, and a scale of 1
- keyboard: put the mouse away and reach everything
- a script can be replaced in the installed copy to show a page in a state you do not have, for example a printer. `./install.sh` puts the real one back

## a desktop inside the desktop

**never simply start a second hyprland.** it takes the screen and the keyboard away from the first one. it needs a box:

1. `bwrap` with an empty `/dev/input`, only `/dev/dri/renderD128`, an empty `/dev/snd`, its own `/tmp/.X11-unix`, `/run/dbus` and network, `--unshare-pid`, and a read-only `/sys`
2. in it a user systemd with its own `HOME` and `XDG_RUNTIME_DIR`, then `./install.sh`
3. a small compositor without a screen as the parent (`WLR_BACKENDS=headless labwc`), and hyprland in it with `LIBSEAT_BACKEND=noop`
4. a big pretend screen: `hyprctl output create headless`
5. `grim -o <screen>` takes pictures of it, `wtype` types, a virtual pointer clicks
6. network, bluetooth and sound can be pretend ones: [python-dbusmock](https://github.com/martinpitt/python-dbusmock) has templates for networkmanager and bluez, pipewire has null sinks

things to know:
- locking the screen and password windows in there count as failed logins of your account. hide `/run/faillock`
- find its processes by namespace, a plain `pkill` also hits your own desktop

## what not to test on your own system

- `updates run` and `updates back`: they change your packages
- power presets, charge limit and graphics memory: they change the hardware. [these variables](scripts.md#for-tests) point the scripts somewhere else
- `backup restore`: it overwrites your settings. set another `HOME`
- the calendar: set another `XDG_DATA_HOME`, or you change your own events

## the manual

`docs/check.py` looks for scripts, qml files, units, templates, settings and shortcuts that are not described, and for links that lead nowhere. run it when you have added something.
