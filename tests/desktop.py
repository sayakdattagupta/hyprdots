"""the whole desktop in the box, on a screen that does not exist: opens every page and every menu, and reads what the shell says about it"""
import glob, os, re, shutil, threading
from box import *

PAGES = [m for g in re.findall(r"pages: \[([^\]]+)\]", open(ROOT + "/shell/settings/Settings.qml").read()) for m in re.findall(r'"([^"]+)"', g)]
MENUS = ["search", "launcher", "windows", "clipboard", "power", "theme", "keys", "capture", "overview", "calendar", "notifications", "bar", "night", "show-volume", "show-brightness", "show-microphone"]
WRONG = re.compile(r"TypeError|ReferenceError|SyntaxError|Unable to assign|is not a type|not a function|binding loop|Cannot (read|assign|override|call|anchor)|Failed to load|unavailable|is not defined|Script .* unavailable", re.I)
FINE = re.compile(r"Invalid write to global property|dbus|portal|polkit|built against", re.I)      # an answer after its window was closed, and what the box does not have

INNER = r'''
export WAYLAND_DISPLAY_OUTER=$WAYLAND_DISPLAY; cd "$HOME"
start-hyprland > "$OUT/hyprland.log" 2>&1 &
for i in $(seq 60); do sleep .2; s=$(ls -t "$XDG_RUNTIME_DIR/hypr" 2>/dev/null | head -1); [ -S "$XDG_RUNTIME_DIR/hypr/$s/.socket.sock" ] && break; done
[ "$s" ] || { echo "Hyprland did not start" > "$OUT/fatal"; exit; }
export HYPRLAND_INSTANCE_SIGNATURE=$s WAYLAND_DISPLAY=$(sed -n 2p "$XDG_RUNTIME_DIR/hypr/$s/hyprland.lock") XDG_CURRENT_DESKTOP=Hyprland; sleep 1
hyprctl output create headless big >/dev/null; screens() { hyprctl eval 'hl.monitor({output="big",mode="1920x1200@60",position="0x0",scale=1.2}); hl.monitor({output="WAYLAND-1",disabled=true})' >/dev/null; sleep .5; }; screens
hyprctl configerrors > "$OUT/config"; S=$HOME/.config/hyprdots/shell
QS_DISABLE_CRASH_HANDLER=1 qs --no-color --path "$S" > "$OUT/shell.log" 2>&1 & Q=$!
bar() { hyprctl layers | grep -q hyprdots-bar; }; for i in $(seq 40); do bar && break; sleep .25; done; bar || echo "the bar does not show" > "$OUT/fatal"
mark() { echo "@@ $1" >> "$OUT/shell.log"; }; key() { hyprctl dispatch "hl.dsp.global(\"hyprdots:$1\")" >/dev/null; }; mem() { awk '/VmRSS/ { print int($2 / 1024) }' /proc/$Q/status 2>/dev/null; }
page() { qs ipc --path "$S" call settings open "$1" >/dev/null 2>&1; }
shut() { hyprctl dispatch 'hl.dsp.focus({window="title:hyprdots settings"})' >/dev/null; hyprctl dispatch 'hl.dsp.window.close()' >/dev/null; }
while IFS= read -r p; do mark "page $p"; page "$p"; sleep .35; done < "$OUT/pages"; shut; sleep .4; hyprctl clients -j > "$OUT/left.json"
while IFS= read -r m; do mark "menu $m"; key "$m"; sleep .45; hyprctl layers > "$OUT/layers.$m"; key "$m"; sleep .3; done < "$OUT/menus"; hyprctl layers > "$OUT/layers.end"
page Connected; sleep .6; hyprctl eval "hl.dispatch(hl.dsp.window.float({action='unset',window='title:hyprdots settings'}))" >/dev/null; hyprctl dispatch 'hl.dsp.exec_cmd("alacritty")' >/dev/null; sleep 1.2; hyprctl clients -j | jq -r '.[] | select(.title | startswith("hyprdots settings")) | .size[0]' > "$OUT/narrow"
while IFS= read -r p; do page "$p"; sleep .22; qs ipc --path "$S" call settings spills; done < "$OUT/pages" > "$OUT/spills" 2>&1; hyprctl dispatch 'hl.dsp.focus({window="class:Alacritty"})' >/dev/null; hyprctl eval 'PRESS("Close window")' >/dev/null; shut; sleep .3
mark "hidden window in the overview"; hyprctl dispatch 'hl.dsp.exec_cmd("alacritty")' >/dev/null; sleep 1.2; hyprctl eval 'PRESS("Hide window")' >/dev/null; sleep .3; hyprctl clients -j | jq -r '.[].workspace.name' > "$OUT/hidden"; key overview; sleep 1; key overview; sleep .5; hyprctl eval 'PRESS("Show or hide the scratchpad")' >/dev/null; sleep .3; hyprctl eval 'PRESS("Close window")' >/dev/null
mark "notification history"; /usr/bin/notify-send -a tests "KEEPME one"; /usr/bin/notify-send -a tests -u critical "KEEPME two"; sleep .5; hyprctl dispatch 'hl.dsp.global("hyprdots:notifications-close")' >/dev/null; sleep .5; cat "$HOME"/.local/state/quickshell/by-shell/*/notices.json > "$OUT/notices"
mark "text on the screen"; "$HOME/.config/hyprdots/bin/shot" live; sleep 1.2; hyprctl layers | grep -c hyprdots-text > "$OUT/live"; "$HOME/.config/hyprdots/bin/shot" live; sleep .4; hyprctl layers | grep -c hyprdots-text >> "$OUT/live"
mark "training"; qs ipc --path "$S" call training open; sleep .8; hyprctl layers > "$OUT/training"
for l in Glass Flat Classic Ink; do mark "look $l"; "$HOME/.config/hyprdots/bin/look" apply $l >/dev/null 2>> "$OUT/look"; sleep .6; page Theme; sleep .3; shut; done; hyprctl configerrors >> "$OUT/config"
K="$HOME/.config/hyprdots/bin/keys"; bound() { hyprctl binds -j | jq -c "[.[] | select(.description == \"Programs: $1\") | [.modmask, .key]]"; }
{ $K set Overview "MOD + SHIFT + Y" "CTRL + ALT + slash"; bound Overview; $K set Overview "MOD + D" 2>&1; $K set Overview "MOD + D" --take; bound Overview; bound Launcher; $K add Mine true "MOD + Y"; $K remove Mine; $K reset; bound Overview; bound Launcher
  $K listen on; sleep .2; hyprctl submap; $K listen off; sleep .2; hyprctl submap; "$HOME/.config/hyprdots/bin/theme-set" MOD Mod1 >/dev/null 2>&1; sleep .8; bound Overview; "$HOME/.config/hyprdots/bin/theme-set" MOD Mod4 >/dev/null 2>&1; sleep .8; bound Overview; } > "$OUT/keys" 2>&1
screens; mark "again and again"; rounds() { for i in $(seq $1); do page Monitor; sleep .1; page Theme; sleep .1; shut; key overview; sleep .22; key overview; key search; sleep .1; key search; sleep .08; done; sleep 1.5; }
rounds 8; a=$(mem); rounds 10; echo "$a $(mem)" > "$OUT/memory"
mark "screens"; hyprctl output create headless two >/dev/null; sleep .8; hyprctl layers > "$OUT/two"; hyprctl output remove two >/dev/null; sleep .8; hyprctl reload >/dev/null; sleep 1; bar || echo "the bar is gone after a screen was unplugged" >> "$OUT/fatal"
kill -0 $Q 2>/dev/null || echo "the shell ended" >> "$OUT/fatal"; echo yes > "$OUT/end"
hyprctl dispatch 'hl.dsp.exit()' >/dev/null 2>&1; sleep 1; pkill labwc
'''
done, lock = {}, threading.Lock()


def desktop():
    """runs once, all the tests below read what came of it"""
    with lock:
        if done: return done
        labwc = os.environ.get("HYPRDOTS_LABWC") or shutil.which("labwc")
        if not labwc: raise Skip("needs labwc: sudo pacman -S labwc")
        needs("Hyprland", "qs", "dbus-run-session")
        with Box(installed=False) as b:
            out = b.top + "/out"; os.mkdir(out)
            for n in ("systemctl", "loginctl", "systemd-inhibit", "notify-send", "awww-daemon"): b.stub(n, "exit 0")
            for n, text in (("pages", PAGES), ("menus", MENUS)):
                with open(f"{out}/{n}", "w") as f: f.write("\n".join(text) + "\n")
            r = b.run(ROOT + "/install.sh", timeout=60)
            if r.returncode: done["fatal"] = "install.sh: " + last(r.stderr); return done
            with open(b.top + "/inner.sh", "w") as f: f.write("#!/bin/bash\nunset LD_LIBRARY_PATH\n" + INNER)
            os.chmod(b.top + "/inner.sh", 0o755)
            nodes = sorted(glob.glob("/dev/dri/renderD*"))
            if not nodes: raise Skip("needs a graphics card")
            env = {"OUT": out, "LIBSEAT_BACKEND": "noop", "WLR_BACKENDS": "headless", "WLR_LIBINPUT_NO_DEVICES": "1", "HYPRLAND_NO_CRASHREPORTER": "1", "HYPRLAND_NO_SD_NOTIFY": "1", "HYPRLAND_NO_SD_VARS": "1", "XDG_SESSION_TYPE": "wayland",
                   "LABWC_LIBS": os.path.join(os.path.dirname(os.path.dirname(labwc)), "lib")}
            r = b.run("dbus-run-session", "--", "bash", "-c", f'LD_LIBRARY_PATH=$LABWC_LIBS exec "{labwc}" -S {b.top}/inner.sh > $OUT/labwc.log 2>&1', timeout=170, env=env, devices=nodes[:1], show=[os.path.dirname(os.path.dirname(os.path.dirname(labwc)))] if labwc.startswith("/tmp") else [])
            for p in glob.glob(out + "/*"): done[os.path.basename(p)] = open(p, errors="replace").read()
            if "end" not in done: done.setdefault("fatal", f"it did not get to the end. {last(r.stderr) or last(done.get('hyprland.log', ''))}")
        return done


def it_starts():
    d = desktop()
    if d.get("fatal"): yield from d["fatal"].strip().split("\n")
    if t := d.get("config", "").strip(): yield "Hyprland: " + t[:300]
def pages_and_menus():
    """what the shell says while each of them is open"""
    now, seen = "start", set()
    for line in desktop().get("shell.log", "").split("\n"):
        if line.startswith("@@ "): now = line[3:]
        elif WRONG.search(line) and not FINE.search(line) and (t := re.sub(r"^\s*(WARN|ERROR)\s*\w*:?\s*", "", line)) not in seen: seen.add(t); yield f"{now}: {t}"
def menus_open_and_close():
    d = desktop(); kind = lambda t: set(re.findall(r"namespace: (hyprdots-[\w-]+)", t))
    if "layers.end" not in d: return
    rest = kind(d["layers.end"])
    for m, layer in {"search": "menu", "launcher": "menu", "windows": "menu", "power": "menu", "capture": "capture", "overview": "overview", "notifications": "drop", "show-volume": "osd"}.items():
        if "hyprdots-" + layer not in kind(d["layers." + m]) - (rest - {"hyprdots-osd"}): yield f"{m} does not open"
    for l in rest & {"hyprdots-menu", "hyprdots-capture", "hyprdots-overview", "hyprdots-drop"}: yield f"{l} stays open"
    if "hyprdots settings" in d.get("left.json", ""): yield "the settings do not close"
def memory():
    if m := desktop().get("memory", "").split():
        if int(m[1]) - int(m[0]) > 60: yield f"it goes on growing: from {m[0]} to {m[1]} MB when everything is opened ten times more"
def second_screen():
    t = desktop().get("two", "")
    if t and t.count("namespace: hyprdots-bar") != 2: yield f"with two screens there are {t.count('namespace: hyprdots-bar')} bars"
def narrow_windows():
    """the settings beside another window: nothing sticks out, on no page"""
    d = desktop()
    if "narrow" not in d: return
    if not 300 < int(d["narrow"].strip() or 0) < 900: yield f"the window is not narrow: {d['narrow'].strip()}"
    for l in d["spills"].splitlines():
        if l.strip(): yield l
def hiding_and_training():
    d = desktop()
    if "hidden" in d and "special:scratch" not in d["hidden"]: yield "hiding a window does not work"
    if "notices" in d and d["notices"].count("KEEPME") != 2: yield "closed notifications are not in the history"
    if "live" in d and d["live"].split() != ["1", "0"]: yield f"the key for text does not open and close it: {d['live'].split()}"
    if "training" in d and "hyprdots-training" not in d["training"]: yield "the training does not open"
def changing_keys():
    """in the running desktop: other keys, taking one, going back, waiting for new ones, another main key"""
    t = desktop().get("keys")
    if t is None: return
    want = ['[[65,"Y"],[12,"slash"]]', "Already used: Launcher", '[[64,"D"]]', "[]", '[[64,"O"]]', '[[64,"D"]]', "record", "default", '[[8,"O"]]', '[[64,"O"]]']
    if [l for l in t.split("\n") if l.strip()] != want: yield f"{[l for l in t.split(chr(10)) if l.strip()]}, expected {want}"
def looks_live():
    if t := desktop().get("look", "").strip(): yield last(t)


TESTS = [it_starts, pages_and_menus, menus_open_and_close, looks_live, narrow_windows, hiding_and_training, changing_keys, second_screen, memory]
AT_ONCE = 1
