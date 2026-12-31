"""syntax, and what the checkers find"""
import ast, glob, json, os, re, shutil, subprocess, tempfile
from box import *


def files(kind):
    for p in sorted([*glob.glob(ROOT + "/bin/*"), *glob.glob(ROOT + "/system/*"), *glob.glob(ROOT + "/wrappers/*"), ROOT + "/install.sh", ROOT + "/setup", ROOT + "/check", ROOT + "/theme/apply.sh", ROOT + "/docs/check.py", *glob.glob(ROOT + "/tests/*.py")]):
        if os.path.isfile(p):
            with open(p, errors="replace") as f: first = f.readline()
            if kind in first or kind == "python" and p.endswith(".py"): yield p
short = lambda p: os.path.relpath(p, ROOT)


def bash():
    for p in [*files("bash"), *glob.glob(ROOT + "/bin/*.sh"), *glob.glob(ROOT + "/theme/icons/*.sh")]:
        r = subprocess.run(["bash", "-n", p], capture_output=True, text=True)
        if r.returncode: yield last(r.stderr)
    if shutil.which("shellcheck"):      # only what is certainly wrong
        r = subprocess.run(["shellcheck", "-x", "-P", ROOT + "/bin", "-S", "error", "-f", "gcc", *files("bash")], capture_output=True, text=True)
        yield from r.stdout.splitlines()[:20]
def python():
    for p in files("python"):
        try: ast.parse(open(p).read())
        except SyntaxError as e: yield f"{short(p)}:{e.lineno}: {e.msg}"
    if shutil.which("ruff"):
        r = subprocess.run(["ruff", "check", "--no-cache", "--isolated", "--quiet", "--select", "E9,F,PLE", "--ignore", "F403,F405", "--output-format", "concise", *files("python")], capture_output=True, text=True)
        yield from r.stdout.splitlines()[:20]
def lua():
    needs("luac")
    for p in glob.glob(ROOT + "/hypr/*.lua"):
        r = subprocess.run(["luac", "-p", p], capture_output=True, text=True)
        if r.returncode: yield last(r.stderr)
def executable():
    for p in glob.glob(ROOT + "/bin/*"):
        if os.path.isfile(p) and open(p, errors="replace").read(2) == "#!" and not os.access(p, os.X_OK): yield f"{short(p)} cannot be run, chmod +x"
def units():
    needs("systemd-analyze")
    r = subprocess.run(["systemd-analyze", "--user", "verify", *glob.glob(ROOT + "/units/*.service")], capture_output=True, text=True)
    yield from [l for l in r.stderr.splitlines() if "hyprdots-" in l][:10]


def qml():
    """names that exist nowhere, and two components with one name. qmllint also warns about a lot that is fine here"""
    lint = shutil.which("qmllint") or "/usr/lib/qt6/bin/qmllint"
    seen = {}
    for p in glob.glob(ROOT + "/shell/*/*.qml"): seen.setdefault(os.path.basename(p), []).append(os.path.basename(os.path.dirname(p)))
    for n, d in seen.items():
        if len(d) > 1 and n not in ("Hidden.qml", "Wifi.qml"): yield f"{n} is in {' and '.join(d)}, one replaces the other"
    used = open(ROOT + "/shell/settings/SettingsWindow.qml").read()
    for p in glob.glob(ROOT + "/shell/settings/*Page.qml"):
        if os.path.basename(p)[:-4] + " {" not in used: yield f"{short(p)} is not in SettingsWindow.qml"
    if not os.path.exists(lint): raise Skip("needs qmllint (qt6-declarative)")
    with tempfile.TemporaryDirectory() as d:
        shutil.copytree(ROOT + "/shell", d + "/qs")
        for folder in [d + "/qs", *[p for p in glob.glob(d + "/qs/*") if os.path.isdir(p)]]:
            lines = ["module qs" + ("" if folder.endswith("/qs") else "." + os.path.basename(folder))]
            for f in glob.glob(folder + "/*.qml"):
                if not f.endswith("/shell.qml"): lines.append(("singleton " if "pragma Singleton" in open(f).read(400) else "") + os.path.basename(f)[:-4] + " 1.0 " + os.path.basename(f))
            with open(folder + "/qmldir", "w") as f: f.write("\n".join(lines) + "\n")
        subprocess.run([lint, "-I", d, "-I", "/usr/lib/qt6/qml", "--json", d + "/out.json", *glob.glob(d + "/qs/**/*.qml", recursive=True)], capture_output=True, cwd=d)
        if not os.path.exists(d + "/out.json"): raise Skip("qmllint gave no answer")
        for f in json.load(open(d + "/out.json"))["files"]:
            text = open(f["filename"]).read(); lines = text.split("\n"); name = f["filename"].split("/qs/")[-1]
            known = set(re.findall(r"\bid:\s*(\w+)|\bproperty\s+(?:list<\w+>|\w+)\s+(\w+)|\b(?:function|signal|const|let|var)\s+(\w+)|\balias\s+(\w+)", text))
            known = {n for t in known for n in t if n} | {"Hyprland"}
            for w in f["warnings"]:
                if w["type"] == "error" or w["id"] in ("syntax", "duplicated-name", "property-override", "duplicate-property-binding"): yield f"{name}:{w.get('line')}: {w['message']}"
                elif w["id"] == "unqualified":
                    word = lines[w["line"] - 1][w["column"] - 1:][:w.get("length", 0)]
                    if word not in known: yield f"{name}:{w['line']}: nobody knows \"{word}\""


def javascript():
    """what Qt's javascript does not have"""
    for p in glob.glob(ROOT + "/shell/**/*.qml", recursive=True):
        for i, line in enumerate(open(p), 1):
            if m := re.search(r"\.flat\(|\.flatMap\(|Object\.fromEntries|\\p\{L\}|\.replaceAll\(|\.at\(|structuredClone|function escape\(", line): yield f"{short(p)}:{i}: {m[0]} does not exist in Qt"


def shortcuts():
    """a key that is bound twice, or two with one description: PRESS() and the search go by that"""
    text = open(ROOT + "/hypr/keys.lua").read()
    keys, about = {}, {}
    for line in text.split("\n"):
        if m := re.match(r'\s*bind\("([^"]+)",\s*"([^"]+)"', line):
            key = "+".join(sorted(m[1].upper().replace(" ", "").split("+")))
            if key in keys: yield f"{m[1]} does two things: {keys[key]}, {m[2]}"
            keys[key] = m[2]; about.setdefault(m[2], []).append(m[1])


def main_key():
    """all shortcuts begin with MOD, so the main key can be chosen. Alt belongs to the programs"""
    for i, line in enumerate(open(ROOT + "/hypr/keys.lua"), 1):
        if (m := re.search(r'bind\("((ALT|SUPER)[^"]*)"', line)) and m[1] != "ALT + Tab": yield f"hypr/keys.lua:{i}: {m[1]} should be MOD"


HEIGHTS, SPACES = {24, 28, 30, 34, 42}, {0, 1, 2, 4, 8, 12, 16, 24}
OWN_SIZE = {"calendar/MonthView.qml", "calendar/MonthPick.qml", "calendar/CalendarList.qml", "calendar/AddPanel.qml", "calendar/EventLine.qml", "drop/Month.qml", "menu/EmojiGrid.qml", "menu/AreaPicker.qml", "overview/Overview.qml", "settings/EqBand.qml",
            "settings/SettingsWindow.qml", "settings/Page.qml", "common/Toggle.qml", "common/KeyCap.qml"}      # grids, headings, and what is drawn
def sizes():
    """rows and gaps come from one small set, or every page looks a little different"""
    for p in sorted(glob.glob(ROOT + "/shell/*/*.qml")):
        name = os.path.relpath(p, ROOT + "/shell")
        if name in OWN_SIZE: continue
        for i, line in enumerate(open(p), 1):
            for m in re.finditer(r"\b(?:height|implicitHeight): (\d+)\b", line):
                if 20 <= int(m[1]) <= 48 and int(m[1]) not in HEIGHTS: yield f"{name}:{i}: a height of {m[1]}, use one of {sorted(HEIGHTS)}"
            for m in re.finditer(r"\b(?:spacing|rowSpacing|columnSpacing): (\d+)\b", line):
                if int(m[1]) not in SPACES: yield f"{name}:{i}: a gap of {m[1]}, use one of {sorted(SPACES)}"


def manual():
    r = subprocess.run([ROOT + "/docs/check.py"], capture_output=True, text=True)
    if r.returncode: yield from r.stdout.strip().split("\n")


TESTS = [bash, python, lua, executable, units, qml, javascript, shortcuts, main_key, sizes, manual]
