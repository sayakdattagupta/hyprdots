"""every palette with every look, and values that make no sense"""
import glob, json, os, re, shutil, subprocess
from concurrent.futures import ThreadPoolExecutor
from box import *

PALETTES = sorted(os.path.basename(p)[:-8] for p in glob.glob(ROOT + "/theme/palettes/*.palette"))
NASTY = ['a"b', "a\\", "$(touch /tmp/x)", "`id`", "it's", "a\nb", "", "日本 é", "%s %n", "-1", "1e9", "99999999", "0", "/etc/passwd", "../../x", '"]]', "null"]


def broken(box):
    """what the programs could not read"""
    g = box.config + "/generated"
    try:
        with open(g + "/shell.json") as f: json.load(f)
    except (OSError, ValueError) as e: yield f"shell.json: {e}"
    if shutil.which("luac"):
        r = subprocess.run(["luac", "-p", g + "/theme.lua", g + "/swayimg.lua", g + "/nvim/colors/palette.lua", g + "/nvim/plugin/copy.lua"], capture_output=True, text=True)
        if r.returncode: yield last(r.stderr)


def palettes_and_looks():
    def one(palette):
        wrong = []
        with Box() as b:
            for look in sorted(os.listdir(ROOT + "/theme/looks")):
                a, c = b.run(b.config + "/bin/theme-set", "PALETTE", palette), b.run(b.config + "/bin/look", "apply", look)
                for r in (a, c):
                    if r.returncode: wrong.append(f"{palette}, {look}: {last(r.stderr)}")
                wrong += [f"{palette}, {look}: {w}" for w in broken(b)]
            for f in glob.glob(b.config + "/generated/**/*", recursive=True):
                if os.path.isfile(f) and re.search(r"\{\{\w+\}\}", open(f, errors="replace").read()): wrong.append(f"{palette}: a placeholder is left in {os.path.basename(f)}")
        return wrong
    with ThreadPoolExecutor(6) as pool:
        for w in pool.map(one, PALETTES): yield from w


def readable():
    """contrast, 1 is invisible and 21 is black on white"""
    def light(c):
        v = [int(c[i:i + 2], 16) / 255 for i in (1, 3, 5)]
        return sum(k * (x / 12.92 if x <= .03928 else ((x + .055) / 1.055) ** 2.4) for k, x in zip((.2126, .7152, .0722), v))
    for p in PALETTES:
        c = dict(re.findall(r"^(\w+)=[\"']?(#\w{6})", open(f"{ROOT}/theme/palettes/{p}.palette").read(), re.M))
        for a, b, least in (("fg", "bg", 6), ("fg", "surface", 4.5), ("fg", "bg_alt", 6), ("fg_dim", "bg", 4.5), ("muted", "bg", 2), ("on_accent", "accent", 4.5), ("accent", "bg", 3), ("urgent", "bg", 2.5), ("warn", "bg", 2.5), ("ok", "bg", 2.5)):
            x, y = sorted((light(c[a]), light(c[b])), reverse=True)
            if (x + .05) / (y + .05) < least: yield f"{p}: {a} on {b} has a contrast of {(x + .05) / (y + .05):.1f}, it should be {least}"


def nonsense():
    """a bad value is refused and nothing changes, or everything can still read it"""
    names = re.findall(r"^([A-Z0-9_]+)=", open(ROOT + "/theme/theme.conf").read(), re.M)
    def one(some):
        wrong = []
        with Box() as b:
            conf = b.config + "/theme/theme.conf"
            b.run(b.config + "/theme/apply.sh", "--no-reload")
            before = open(conf).read()
            for name in some:
                for v in NASTY:
                    r = b.run(b.config + "/bin/theme-set", name, v)
                    said = list(broken(b))
                    if CRASH.search(r.stderr): said.append(last(r.stderr))
                    if r.returncode and open(conf).read() != before: said.append("refused, but theme.conf is not as before")
                    wrong += [f"{name}={v!r}: {s}" for s in said]
                    with open(conf, "w") as f: f.write(before)
        return wrong
    with ThreadPoolExecutor(10) as pool:
        for w in pool.map(one, [names[i::20] for i in range(20)]): yield from w


def odd_names():
    with Box() as b:
        for w in ('walls/a "b" #1 \\x é.jpg', "walls/it's.jpg"):
            r = b.run(b.config + "/bin/theme-set", "WALLPAPER", w)
            if r.returncode or json.load(open(b.config + "/generated/shell.json"))["wallpaper"] != w: yield f"the wallpaper {w} arrives differently"
        with open(b.config + "/theme/palettes/half.palette", "w") as f: f.write("name=x\ndark=1\nbg=#000000\n")
        if not b.run(b.config + "/bin/theme-set", "PALETTE", "half").returncode: yield "a palette without all colours was taken"


def your_own():
    """the values you use now, on a copy"""
    mine = os.path.expanduser("~/.config/hyprdots")
    if not os.path.exists(mine + "/theme/theme.conf"): raise Skip("not installed")
    with Box() as b:
        shutil.copy(mine + "/theme/theme.conf", b.config + "/theme/theme.conf")
        shutil.copytree(mine + "/theme/palettes", b.config + "/theme/palettes", dirs_exist_ok=True)
        r = b.run(b.config + "/theme/apply.sh", "--no-reload")
        if r.returncode: yield last(r.stderr)
        yield from broken(b)
        for look in glob.glob(mine + "/looks/*"):
            os.makedirs(b.config + "/looks", exist_ok=True); shutil.copy(look, b.config + "/looks/")
            r = b.run(b.config + "/bin/look", "apply", os.path.basename(look))
            if r.returncode: yield f"your look {os.path.basename(look)}: {last(r.stderr)}"


TESTS = [palettes_and_looks, readable, nonsense, odd_names, your_own]
AT_ONCE = 2
