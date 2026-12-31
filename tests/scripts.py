"""every script with nothing, with nonsense, and without the services it talks to. It may refuse, but it has to say why"""
import glob, json, os, re
from concurrent.futures import ThreadPoolExecutor
from box import *

PARTS = {"lib.sh", "pictures.sh", "sleep-conf.sh", "paper.py"}      # read by others
FOREVER = {"watch-devices", "stats"}
NAMES = sorted(os.path.basename(p) for p in glob.glob(ROOT + "/bin/*") if os.path.isfile(p) and os.path.basename(p) not in PARTS | {"lock-screen"})      # that one needs a real screen
FROM_ELSEWHERE = re.compile(r"^(jq: parse error|Failed to connect to|Could not connect|Error: Could not create NMClient).*$", re.M)


def one(name):
    wrong = []
    with Box() as b:
        b.run(b.config + "/theme/apply.sh", "--no-reload")
        for args in ([], ["no-such-thing"], ["json"], ["set"], ["set", "x"], ["delete", "../../x"], ["json", "'; $(x)"], ["-h"], [""]):
            if name in FOREVER and args: continue
            r = b.run(f"{b.config}/bin/{name}", *args, timeout=3 if name in FOREVER else 12)
            said, call = FROM_ELSEWHERE.sub("", r.stderr).strip(), " ".join([name, *map(repr, args)])
            if r.returncode == 124 and name not in FOREVER: wrong.append(f"{call} never ends")
            if (m := CRASH.search(said)): wrong.append(f"{call}: {said[max(0, m.start() - 60):m.end() + 120]}")
            if r.returncode not in (0, 124) and not r.stderr.strip() and not r.stdout.strip(): wrong.append(f"{call} fails and does not say why")
            if args == ["json"] and r.returncode == 0 and r.stdout.strip()[:1] in ("[", "{") and name != "search":
                try: json.loads(r.stdout)
                except ValueError as e: wrong.append(f"{call} is no json: {e}")
    return wrong


def every_script():
    with ThreadPoolExecutor(8) as pool:
        for w in pool.map(one, NAMES): yield from w


def usage():
    """the first lines say what it is for, the manual is made from them"""
    for n in NAMES:
        lines = open(f"{ROOT}/bin/{n}", errors="replace").read().split("\n")
        if not re.match(r'(# |""").{10}', lines[1]): yield f"{n} does not say what it is for in its second line"


def read_only():
    """asking how things are must not change a file of yours, except what the script keeps for itself"""
    with Box() as b:
        b.run(b.config + "/theme/apply.sh", "--no-reload")
        look = lambda: {p: os.stat(p).st_mtime_ns for p in glob.glob(b.config + "/**/*", recursive=True) if os.path.isfile(p)}
        before = look()
        for n in NAMES:
            if n in FOREVER: continue
            b.run(f"{b.config}/bin/{n}", "json", timeout=12)
            now = look()
            for p in set(now) | set(before):
                if now.get(p) != before.get(p) and os.path.basename(p) not in ("screens.json", "effects-off", "wallpaper.palette"): yield f"{n} json changes {os.path.relpath(p, b.config)}"
            before = now


TESTS = [every_script, usage, read_only]
AT_ONCE = 2
