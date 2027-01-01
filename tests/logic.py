"""what is worked out: sums, the calendar, backups, going back after an update, installing"""
import glob, json, math, os, random, re, subprocess, tempfile, time
from datetime import datetime
from box import *


# ---------------------------------------------------------------- sums
def sums():
    s = load("search")
    value = lambda q: (s.calculate(q) or {}).get("value")
    for q, want in {"(12+8)*3.5": 70, "15% of 1,240": 186, "80+15%": 92, "20% off 80": 64, "2^10": 1024, "sqrt(2)": 2 ** .5, "sin(30°)": .5, "17 mod 5": 2, "0xff": 255, "round(1.005, 2)": 1.01, "10/4": 2.5}.items():
        got = value(q)
        if got is None or not math.isclose(float(got), want, rel_tol=1e-9, abs_tol=1e-9): yield f"{q} gives {got}, not {want}"
    for q in ("hello", "1/0", "__import__('os')", "firefox", "2026-01-01", "()", "9**9**9**9", "round(1.5, 999999999)", "", "e", "10.0.0.1"):
        a = time.time(); got = s.calculate(q)
        if time.time() - a > 1: yield f"{q!r} takes {time.time() - a:.0f} s"
        if q in ("hello", "1/0", "firefox", "__import__('os')", "10.0.0.1") and got: yield f"{q!r} is taken as a sum: {got}"
    rnd = random.Random(time.time())
    def term(depth):
        return str(rnd.choice([rnd.randint(0, 99), round(rnd.uniform(0, 50), 2)])) if not depth else f"({term(depth - 1)}{rnd.choice('+-*/')}{term(depth - 1)})"
    for _ in range(3000):
        q = term(rnd.randint(1, 4))
        try: want = eval(q)
        except ZeroDivisionError: continue
        got = value(q)
        if got is None or not math.isclose(float(got), want, rel_tol=1e-6, abs_tol=1e-6): yield f"{q} gives {got}, not {want}"
    bits = ["1", "2.5", "0", "1e308", "9" * 40, "(", ")", "+", "-", "*", "/", "^", "%", " of ", " mod ", "sqrt(", "tan(90°)", "round(", "!", "√", "π", "0x", "1,240", "..", ",", "170!", "min(", "²", "°", "1e-320", "nan", "inf", "\0", "日"]
    end = time.time() + 5
    while time.time() < end:
        q = "".join(rnd.choice(bits) for _ in range(rnd.randint(1, 9))); a = time.time()
        try: s.calculate(q)
        except Exception as e: yield f"{q!r}: {type(e).__name__} {e}"
        if time.time() - a > 1: yield f"{q!r} takes {time.time() - a:.0f} s"


# ---------------------------------------------------------------- calendar
def calendar_words():
    """what a line typed below the month becomes"""
    cases = {"15:00 dentist": "15:00-16:00 dentist", "3pm-4pm call": "15:00-16:00 call", "holiday": "all day holiday", "9:30am run": "09:30-10:30 run", '"at 5 to 12"': "all day at 5 to 12", "23:30 late": "23:30-00:30 late",
             "25:00 x": None, "meet at 5": None, "10:75 x": None}
    with Box() as b:
        for i, (text, want) in enumerate(cases.items()):
            env = {"XDG_DATA_HOME": f"{b.home}/{i}"}
            r = b.run(b.config + "/bin/calendar", "quick", "2030-01-15", input=text + "\n", env=env)
            e = json.loads(b.run(b.config + "/bin/calendar", "events", "2030-01-15", "2030-01-15", env=env).stdout)["events"]
            got = None if not e else f"all day {e[0]['title']}" if e[0]["allDay"] else f"{e[0]['start']}-{e[0]['end']} {e[0]['title']}"
            if got != want: yield f"{text!r} becomes {got!r}, not {want!r}"
            if want is None and not r.returncode: yield f"{text!r} adds nothing, but says it did"


def calendar_damage():
    """a file that something else has broken must not cost the events in it"""
    with Box() as b:
        for how in ("cut", "head", "bytes"):
            env = {"XDG_DATA_HOME": f"{b.home}/{how}"}; do = lambda *a, i="": b.run(b.config + "/bin/calendar", *a, input=i, env=env)
            do("quick", "2030-01-15", i="10:00 one\n"); do("quick", "2030-01-15", i="12:00 two\n")
            f = glob.glob(f"{b.home}/{how}/hyprdots/calendars/*.ics")[0]; t = open(f, "rb").read()
            with open(f, "wb") as o: o.write(t[:-60] if how == "cut" else b"\n".join(t.split(b"\n")[2:]) if how == "head" else t + b"\xff\xfe")
            do("quick", "2030-01-15", i="14:00 three\n")
            everything = "".join(open(p, errors="replace").read() for p in glob.glob(f"{b.home}/{how}/hyprdots/calendars/**/*.ics", recursive=True))
            for word in ("one", "two", "three"):
                if f"SUMMARY:{word}" not in everything: yield f"{how}: the event \"{word}\" is lost"


def calendar_nonsense():
    """broken files and rules from elsewhere: no crash, no endless loop"""
    rnd = random.Random(time.time()); R = rnd.choice
    with tempfile.TemporaryDirectory() as d:
        old = os.environ.get("XDG_DATA_HOME"); os.environ["XDG_DATA_HOME"] = d
        try: c = load("calendar")
        finally: os.environ.pop("XDG_DATA_HOME") if old is None else os.environ.update(XDG_DATA_HOME=old)
        date = lambda: R(["20270115", "20270115T093000", "20270115T093000Z", "00010101", "99991231T235959", "20270230", "20271332T256199", "", "garbage", "19700101T000000Z", "20270328T023000", "-20270101"])
        def rule():
            out = ["FREQ=" + R(["DAILY", "WEEKLY", "MONTHLY", "YEARLY", "HOURLY", "SECONDLY", "", "NOPE"])]
            for k, v in (("INTERVAL", ["0", "-1", "2", "999999999", "x"]), ("COUNT", ["0", "5", "99999999999", "-3"]), ("UNTIL", [date()]), ("BYDAY", ["MO", "MO,XX", "-1FR", "99SU", ","]), ("BYMONTHDAY", ["31", "-1", "0", "99"]), ("BYMONTH", ["2", "13", "0"]), ("BYSETPOS", ["1", "-1", "400"]), ("BYWEEKNO", ["53", "0"]), ("BYYEARDAY", ["366", "-366"]), ("BYHOUR", ["25", "3"])):
                if rnd.random() < .25: out.append(f"{k}={R(v)}")
            return ";".join(out)
        end = time.time() + 10
        while time.time() < end:
            t = ["BEGIN:VCALENDAR"]
            for _ in range(rnd.randint(1, 3)):
                t += ["BEGIN:VEVENT", "UID:" + R("abc"), "DTSTART" + R(["", ";VALUE=DATE", ";TZID=Asia/Kolkata", ";TZID=No/Where", ';TZID="x']) + ":" + date()]
                t += [x for x in ("DTEND:" + date(), "DURATION:" + R(["PT1H", "-PT5H", "P99999999W", "x"]), "RRULE:" + rule(), "EXDATE:" + date(), "RDATE:" + date(), "RECURRENCE-ID:" + date(), "SUMMARY:" + R(["x", "\\n\\,\\", "日本\0"]), "X;BAR", "  folded", ":") if rnd.random() < .35] + ["END:VEVENT"]
            t.append("END:VCALENDAR")
            for _ in range(R([0, 0, 1, 3])):
                i = rnd.randrange(len(t)); t[i] = R([t[i][:len(t[i]) // 2], "", R(t)])
            text = R(["\n", "\r\n"]).join(t); a = time.time()
            try:
                with open(d + "/x.ics", "w") as f: f.write(text)
                everything = c.empty("x")
                for _, _, cal in c.read_file(d + "/x.ics"): c.about(cal); c.merge(everything, cal)
                c.expand(everything, datetime(2027, 1, 1), datetime(2028, 1, 1))
            except c.Problem: pass
            except Exception as e: yield f"{type(e).__name__} {e} with {text!r}"[:250]
            if time.time() - a > 3: yield f"{time.time() - a:.0f} s for {text!r}"[:250]


def calendar_moves():
    """add, read, export and read again"""
    with Box() as b:
        do = lambda *a, i="", home="a": b.run(b.config + "/bin/calendar", *a, input=i, env={"XDG_DATA_HOME": f"{b.home}/{home}"})
        for i in range(5): do("quick", f"2030-01-1{i}", i=f"1{i}:00 e{i}\n")
        f = glob.glob(b.home + "/a/hyprdots/calendars/*.ics")[0]
        for _ in range(2):      # the second time adds nothing
            if (r := do("import", f, home="b")).returncode: yield last(r.stderr)
        one, two = [[(e["title"], e["first"], e["start"], e["end"]) for e in json.loads(do("events", "2030-01-01", "2030-01-31", home=h).stdout)["events"]] for h in "ab"]
        if one != two or len(one) != 5: yield f"{len(one)} events became {len(two)}"


# ---------------------------------------------------------------- backup
def backup():
    """nothing secret goes in, everything else comes back, and only with the password"""
    with Box() as b:
        h = b.home; password = "a much longer password"
        def put(path, text):
            os.makedirs(os.path.dirname(f"{h}/{path}"), exist_ok=True)
            with open(f"{h}/{path}", "w") as f: f.write(text)
        put("Pictures/a b 'ü'.txt", "picture"); put("Documents/deep/x.txt", "deep"); put("Documents/run.sh", "#!/bin/sh"); os.chmod(h + "/Documents/run.sh", 0o755)
        for i, p in enumerate((".config/gh/hosts.yml", "Documents/.netrc", ".bash_history", "Documents/.git-credentials", "Documents/old/.config/gh/hosts.yml", ".mozilla/x", "Documents/logins.json", ".config/rclone/rclone.conf")): put(p, f"SECRET{i}")
        for i, p in enumerate(("Documents/.env", ".ssh/id_ed25519", "Documents/pw.kdbx")): put(p, f"KEY{i}")
        put(".local/share/hyprdots/calendars/calendars.json", '{"list":[{"id":"w","name":"W","url":"https://x/SECRET99/a.ics"}]}'); put(".local/share/hyprdots/calendars/w.ics", "BEGIN:VCALENDAR")
        b.stub("systemctl", "exit 0"); b.stub("fc-cache", "exit 0")
        do = lambda *a, i="": b.run(b.config + "/bin/backup", *a, input=i, timeout=60)
        do("json")
        for p in (".", "..", h, "/", ".config/gh", "Documents/../.mozilla", ".bash_history"):
            if not do("choose", p, "on").returncode: yield f"{p} could be chosen"
        do("choose", ".config", "on"); do("choose", ".local", "on")
        if not do("save", i="too short\n").returncode: yield "a short password was accepted"
        r = do("save", i=password + "\n")
        if r.returncode: yield last(r.stderr); return
        file = glob.glob(h + "/Backups/*.gpg")[0]
        if os.stat(file).st_mode & 0o77: yield "others can read the file"
        # opened the way HOW-TO-OPEN.txt says
        r = b.run("bash", "-c", 'mkdir p && gpg --batch --quiet --pinentry-mode loopback --passphrase-fd 3 --decrypt "$1" 3<<< "$2" | tar --zstd -x -C p && cat $(find p -type f | tr " " "?")', "_", file, password)
        if m := sorted(set(re.findall(r"SECRET\d+", r.stdout))): yield f"these went in: {', '.join(m)}"
        if len(set(re.findall(r"KEY\d", r.stdout))) != 3: yield "a key is missing"
        if "picture" not in r.stdout: yield "it cannot be opened without hyprdots"
        if password in subprocess.run(["grep", "-rlF", "--", password, h, b.top], capture_output=True, text=True).stdout: yield "the password was written somewhere"
        before = sorted(os.listdir(h))
        if not do("restore", file, i="a wrong password here\n").returncode: yield "a wrong password was accepted"
        with open(file, "rb") as f: data = bytearray(f.read())
        data[len(data) // 2] ^= 1
        with open(h + "/damaged.gpg", "wb") as f: f.write(data)
        if not do("restore", h + "/damaged.gpg", i=password + "\n").returncode: yield "a damaged file was restored"
        os.unlink(h + "/damaged.gpg")
        if sorted(os.listdir(h)) != before: yield "a failed attempt left something behind"
        r = do("restore", file, "Pictures", "Documents", "-Documents/deep", i=password + "\n")
        if r.returncode: yield last(r.stderr)
        elif not os.path.exists(h + "/Restored/Pictures/a b 'ü'.txt") or os.path.exists(h + "/Restored/Documents/deep/x.txt") or not os.access(h + "/Restored/Documents/run.sh", os.X_OK): yield "not exactly what was chosen came back"


# ---------------------------------------------------------------- updates
MINI = r'''set -e; W=$HOME/w; R=$W/root; mkdir -p $R/{var/lib/pacman,var/cache/pacman/pkg,var/log,etc/gnupg,etc/hooks} $W/{repo,arc,aur}; cd $W
mk() { local d; d=$(mktemp -d); mkdir -p $d/usr/share/$1; echo $2 > $d/usr/share/$1/v; printf 'pkgname = %s\npkgbase = %s\npkgver = %s\npkgdesc = x\nurl = x\nbuilddate = 1\npackager = x\nsize = 1\narch = any\n' $1 $1 $2 > $d/.PKGINFO; (cd $d; bsdtar --zstd -cf $W/$3/$1-$2-any.pkg.tar.zst .PKGINFO usr); }
for p in aaa bbb ccc; do mk $p 1.0-1 arc; mk $p 2.0-1 repo; done; mk mine 1.0-1 aur; mk mine 2.0-1 aur
printf '[options]\nArchitecture = auto\nSigLevel = Never\nRootDir = %s\nDBPath = %s/var/lib/pacman\nCacheDir = %s/var/cache/pacman/pkg\nLogFile = %s/var/log/pacman.log\nHookDir = %s/etc/hooks\nGPGDir = %s/etc/gnupg\n[core]\nServer = file://%s/repo\n' $R $R $R $R $R $R $W > $R/etc/pacman.conf
repo-add -q $W/repo/core.db.tar.gz $W/repo/*.zst >/dev/null 2>&1; export HYPRDOTS_PACMAN_ROOT=$R
P="pacman --root $R --dbpath $R/var/lib/pacman --config $R/etc/pacman.conf --noconfirm"; U=$HOME/.config/hyprdots/bin/updates; v() { echo "$1: $($P -Q | tr ' ' '=' | paste -sd' ')"; }; set +e
{ $P -Sy; $P -U arc/*.zst aur/mine-1.0-1*.zst; } >/dev/null 2>&1; $U save start; sleep 1; { $P -U repo/*.zst aur/mine-2.0-1*.zst; } >/dev/null 2>&1; v updated; rm -f $R/var/cache/pacman/pkg/*
pt=point:$(ls ~/.local/state/hyprdots/restore-points | head -1 | sed 's/.txt//'); export HYPRDOTS_ARCHIVE=http://127.0.0.1:9; $U back $pt </dev/null >/dev/null 2>&1; v offline
mkdir www; for p in aaa bbb ccc; do mkdir -p www/${p:0:1}/$p; cp arc/$p-* www/${p:0:1}/$p/; done; (cd www; exec python3 -m http.server 18077 --bind 127.0.0.1 >/dev/null 2>&1) & sleep 1; export HYPRDOTS_ARCHIVE=http://127.0.0.1:18077
mv www/c/ccc x; $U back $pt </dev/null >/dev/null 2>&1; v incomplete; mv x www/c/ccc
echo y | $U back $pt >/dev/null 2>&1; v back; echo "paused: $($U json | jq '.paused > 0')"
echo n | $U run >/dev/null 2>&1; v refused; echo y | $U run >/dev/null 2>&1; v again
id=$($U history | jq -r '.transactions[0].id'); echo y | $U back "only:$id:aaa" >/dev/null 2>&1; v single; echo "held: $($U json | jq -c '[.held[].name]')"; kill %1'''
def going_back():
    """with the real pacman, in a system of four packages"""
    needs("pacman", "repo-add", "bsdtar", "jq")
    with Box() as b:
        b.stub("sudo", '#!/bin/bash\nexec "$@" --noconfirm')
        r = b.run("bash", "-c", MINI, root=True, timeout=90)
        got = dict(l.split(": ", 1) for l in r.stdout.splitlines() if ": " in l)
        new, old = "aaa=2.0-1 bbb=2.0-1 ccc=2.0-1 mine=2.0-1", "aaa=1.0-1 bbb=1.0-1 ccc=1.0-1 mine=2.0-1"
        for k, want in {"updated": new, "offline": new, "incomplete": new, "back": old, "paused": "true", "refused": old, "again": new, "single": new.replace("aaa=2", "aaa=1"), "held": '["aaa"]'}.items():
            if got.get(k) != want: yield f"{k}: {got.get(k)}, expected {want}. {last(r.stderr)}"


# ---------------------------------------------------------------- installing
def installing():
    """on an empty home, again, and with settings of your own"""
    needs("Hyprland")
    with Box(installed=False) as b:
        b.stub("systemctl", "exit 0"); b.stub("pacman", 'case $1 in -T) exit 0 ;; *) exec /usr/bin/pacman "$@" ;; esac')
        c, conf = b.config, b.config + "/theme/theme.conf"
        def install(*a):
            r = b.run(ROOT + "/install.sh", *a, timeout=60)
            return [] if r.returncode == 0 and not CRASH.search(r.stderr) else [f"install.sh {' '.join(a)}: {last(r.stderr) or last(r.stdout)}"]
        yield from install()
        if not os.path.exists(c + "/generated/shell.json"): yield "nothing was made in generated/"; return
        for name, value in {"PALETTE": "nord", "KB_LAYOUT": "us,de", "GAPS_INNER": "13"}.items(): b.run(c + "/bin/theme-set", name, value)
        t = open(conf).read()
        with open(conf, "w") as f: f.write(re.sub(r"^ANIM_SPEED=.*\n", "", t, flags=re.M))      # a setting that is new since
        mine = {c + "/looks/My look": open(ROOT + "/theme/looks/Ink").read(), c + "/theme/palettes/own.palette": open(ROOT + "/theme/palettes/nord.palette").read(), c + "/walls/own.jpg": "x", c + "/defaults.list": "[Default Applications]\n", c + "/screens.json": "{}"}
        for p, text in mine.items():
            os.makedirs(os.path.dirname(p), exist_ok=True)
            with open(p, "w") as f: f.write(text)
        yield from install()
        t = open(conf).read()
        for want in ('PALETTE="nord"', 'KB_LAYOUT="us,de"', "GAPS_INNER=13", "ANIM_SPEED="):
            if want not in t: yield f"{want} is not in theme.conf after installing again"
        for p, text in mine.items():
            if not os.path.exists(p) or open(p).read() != text: yield f"{os.path.relpath(p, c)} was lost by installing again"
        yield from install("--fresh")
        if 'PALETTE="nord"' in open(conf).read(): yield "--fresh did not replace theme.conf"
        if len(glob.glob(b.home + "/.config/hyprdots-backup-*")) < 1: yield "no copy of the version before"
        r = b.run(ROOT + "/setup", "--show")
        if r.returncode or CRASH.search(r.stderr): yield f"setup --show: {last(r.stderr)}"


def screen_goes_back():
    """a new scale is undone after "no", after silence, and when the script itself is ended"""
    needs("jq")
    with Box() as b:
        b.stub("hyprctl", """#!/bin/bash
case "$*" in *monitors*) s=$(cat ~/scale 2>/dev/null || echo 1.6); echo '[{"name":"eDP-1","width":2560,"height":1600,"refreshRate":165,"x":0,"y":0,"disabled":false,"scale":'$s'}]' ;;
    *eval*) grep -oE 'scale = [0-9.]+' <<< "$*" | grep -oE '[0-9.]+' > ~/scale ;; esac""")
        r = b.run("bash", "-c", """T=~/.config/hyprdots/bin/screen-try; now() { echo "$1 $(cat ~/scale)"; }
$T scale 2 >/dev/null & sleep 1; now trying; $T undo; wait; now no
$T scale 2 >/dev/null & p=$!; sleep 1; kill $p; wait; now ended; $T scale 2 >/dev/null 2>~/said & sleep 1; now after; $T undo; wait; cat ~/said
$T scale 2 >/dev/null & sleep 1; $T keep; wait; now yes""", timeout=40)
        want = ["trying 2", "no 1.6", "ended 1.6", "after 2", "yes 2"]
        if r.stdout.split("\n")[:5] != want: yield f"{r.stdout.split(chr(10))[:6]}, expected {want}. {last(r.stderr)}"


def wallpaper_turns():
    """another one when locking or after a while, never the same twice in a row, and nothing when it is off"""
    needs("ffmpeg")
    with Box() as b:
        b.stub("awww", "exit 0"); b.stub("notify-send", "exit 0")
        for n, c in (("a", "red"), ("b", "green"), ("c", "blue")): subprocess.run(["ffmpeg", "-v", "error", "-f", "lavfi", "-i", "color=" + c, "-frames:v", "1", f"{b.config}/walls/{n}.png"], check=True)
        os.unlink(b.config + "/walls/monk.jpg")
        now = lambda: re.search(r'^WALLPAPER="walls/(\w)', open(b.config + "/theme/theme.conf").read(), re.M)[1]
        do = lambda *a: b.run(b.config + "/bin/wallpaper", *a, env={"HYPRLAND_INSTANCE_SIGNATURE": ""})
        put = lambda *a: b.run(b.config + "/bin/theme-set", *a)
        put("WALLPAPER", "walls/a.png", "WALLPAPER_ORDER", "name")
        do("auto", "lock")
        if now() != "a" or do("auto", "time").stdout.strip() != "0": yield "it changes although it is off"
        put("WALLPAPER_CHANGE", "unlock"); seen = [now()]
        for _ in range(4): do("auto", "lock"); seen.append(now())
        if seen != list("abcab"): yield f"by name it goes {seen}"
        put("WALLPAPER_ORDER", "random")
        for _ in range(6):
            old = now(); do("auto", "lock")
            if now() == old: yield "the same one came twice"; break
        put("WALLPAPER_CHANGE", "1h"); old = now(); left = do("auto", "time").stdout.strip()
        if now() != old or not left.isdigit() or not 0 < int(left) <= 1800: yield f"it is not time yet, and it says {left!r}"
        f = b.home + "/.local/state/hyprdots/wallpaper-changed"; os.utime(f, (time.time() - 4000,) * 2); do("auto", "time")
        if now() == old: yield "nothing changes after an hour"
        put("PALETTE", "wallpaper", "WALLPAPER", "walls/a.png"); one = json.load(open(b.config + "/generated/shell.json"))["accent"]
        do("set", b.config + "/walls/c.png")
        if json.load(open(b.config + "/generated/shell.json"))["accent"] == one: yield "the colours do not follow the wallpaper"


def login_screen():
    """sddm loads it without an error, with a palette of each kind"""
    needs("sddm-greeter-qt6")
    for palette in ("monk", "catppuccin-latte"):
        with Box() as b:
            b.run(b.config + "/bin/theme-set", "PALETTE", palette)
            r = b.run("timeout", "3", "sddm-greeter-qt6", "--test-mode", "--theme", b.config + "/generated/sddm", env={"QT_QPA_PLATFORM": "offscreen", "QT_QUICK_BACKEND": "software", "QT_FORCE_STDERR_LOGGING": "1"}, timeout=15)
            said = r.stdout + r.stderr
            if "Adding view" not in said or "qrc:/theme" in said: yield f"{palette}: sddm took its own instead, this one is broken"
            for l in said.splitlines():
                if re.search(r"Error|not a type|Cannot (assign|read)|unavailable|is not defined|Unable to|Expected token|fallback", l) and "background.jpg" not in l: yield f"{palette}: {l[:200]}"


def clipboard_history():
    """times, kinds, whole texts, and deleting one, the old ones or everything, also from the file"""
    needs("cliphist", "jq", "ffmpeg")
    with Box() as b:
        b.stub("wl-paste", "echo text/plain")
        db = b.home + "/.cache/cliphist/db"; times = b.home + "/.cache/cliphist/times"
        env = {"XDG_CACHE_HOME": b.home + "/.cache"}
        clip = lambda *a, **k: b.run(b.config + "/bin/clip", *a, env=env, **k)
        known = lambda: json.loads(clip("history").stdout)
        if known() != []: yield "it is not empty at first"
        b.run("cliphist", "store", input="there before", env=env)
        if [c["before"] for c in known()] != [True] or abs(known()[0]["time"] - time.time()) > 20: yield "what was there before has no date"
        clip("store", input="https://example.org/a"); clip("store", input="first\nSECRETline  two")
        got = {c["text"]: c for c in known()}
        if [c["kind"] for c in known()] != ["Text", "Links", "Text"]: yield f"the kinds are {[c['kind'] for c in known()]}"
        if not got.get("there before", {}).get("before") or got["https://example.org/a"]["before"]: yield "it does not say honestly which times are known"
        if abs(got["https://example.org/a"]["time"] - time.time()) > 20: yield "the time is wrong"
        new = known()[0]["id"]
        if json.loads(clip("show", new).stdout) != {"text": "first\nSECRETline  two"}: yield "the whole text is not what was copied"
        clip("store", input="https://example.org/a")
        if [c["text"] for c in known()].count("https://example.org/a") != 1: yield "the same thing is there twice"
        rows = open(times).read().split("\n"); open(times, "w").write("\n".join(re.sub(r"\t\d+", "\t1000", r) if r.startswith(new + "\t") else r for r in rows))
        if clip("older", "7").stdout.strip() != "1" or len(known()) != 2: yield "deleting by age takes the wrong ones"
        clip("delete", *[c["id"] for c in known()][:1])
        if len(known()) != 1: yield "deleting one does not work"
        for bad in (("delete",), ("delete", "1;2"), ("older", "0"), ("older", "x"), ("show", "../a")):
            if clip(*bad).returncode == 0: yield f"it takes {bad}"
        clip("wipe")
        if os.path.exists(db) or os.path.exists(times) or known() != []: yield "something is left after deleting everything"


def settings_topics():
    """every page is in one topic, exists, and the old names still lead somewhere"""
    text = open(ROOT + "/shell/settings/Settings.qml").read()
    pages = [m for g in re.findall(r"pages: \[([^\]]+)\]", text) for m in re.findall(r'"([^"]+)"', g)]
    for p in {p for p in pages if pages.count(p) > 1}: yield f"{p} is in two topics"
    real = set()
    for f in os.listdir(ROOT + "/shell/settings"): real |= set(re.findall(r'^\s+name: "([^"]+)"', open(f"{ROOT}/shell/settings/{f}").read(), re.M))
    for p in set(pages) - real: yield f"there is no page {p}"
    topics = set(re.findall(r'name: "([^"]+)", icon', text)); former = dict(re.findall(r'"([^"]+)": "([^"]+)"', text[text.index("former: ({"):].split("\n")[0]))
    for a, z in former.items():
        if z not in pages: yield f"{a} leads to {z}, which does not exist"
    for folder in ("shell", "bin", "theme/apps"):
        for d, _, names in os.walk(f"{ROOT}/{folder}"):
            for n in names:
                if n.endswith((".json", ".txt")) or n == "Settings.qml": continue
                said = open(f"{d}/{n}", errors="replace").read()
                for p in re.findall(r'Settings\.(?:show|toggle|reveal)\("([^"]+)"', said) + re.findall(r'"page ([^"]+)"', said) + re.findall(r"settings open ([A-Z][^\"\\\n]*)", said):
                    if p.strip() not in topics | set(pages) | set(former): yield f"{n} opens {p}, which does not exist"


def phone_on_the_cable():
    """a pretend phone: what is asked of it, that adb ends with the last use, and photos are copied once"""
    with Box() as b:
        usb, log, up = b.home + "/usb/3-9", b.home + "/log", b.home + "/units"
        os.mkdir(up)
        def part(n, *values):
            os.makedirs(f"{usb}/3-9:1.{n}", exist_ok=True)
            for name, v in zip(("bInterfaceClass", "bInterfaceSubClass", "bInterfaceProtocol", "interface"), values): open(f"{usb}/3-9:1.{n}/{name}", "w").write(v + "\n")
        part(0, "06", "01", "01", "MTP"); open(usb + "/serial", "w").write("SER1\n"); open(usb + "/product", "w").write("Pixel\n")
        b.stub("systemctl", f'u=${{@: -1}}; case "$*" in *is-active*) [ -e {up}/$u ] && echo active;; *stop*) [ -e {up}/$u ] && {{ rm {up}/$u; echo "stop $u" >> {log}; }};; esac')
        b.stub("systemd-run", f'for w in "$@"; do case $w in --unit=*) u=${{w#--unit=}};; esac; done; touch {up}/$u; echo "$*" >> {log}; case "$*" in *nodaemon*) setsid -f adb server nodaemon >/dev/null 2>&1;; esac')
        b.stub("adb", """case "$*" in *nodaemon*) exec python3 -c 'import socket,time; s=socket.socket(); s.setsockopt(1,2,1); s.bind(("127.0.0.1",5037)); s.listen(); time.sleep(9)';; devices) printf 'List\\nSER1\\tdevice\\n';; *getprop*) printf '[ro.product.manufacturer]: [Acme]\\n[ro.product.model]: [One]\\n[ro.build.version.sdk]: [30]\\n';; esac""")
        b.stub("scrcpy", "printf ' - My app   org.example.app\\n * Old  com.old\\n'"); b.stub("pactl", f'echo "pactl $*" >> {log}'); b.stub("notify-send", "exit 0")
        env = {"HYPRDOTS_USB": b.home + "/usb"}
        # adb has to be there for the next command too, and the box ends with each
        phone = lambda *a: b.run("bash", "-c", " ; ".join(f"{b.config}/bin/phone {x}; echo \"= $?\"" for x in a), env=env, timeout=30)
        said = lambda: open(log).read() if os.path.exists(log) else ""
        if "USB debugging is off" not in phone("start screen").stderr or said(): yield "it starts without USB debugging"
        part(1, "ff", "42", "01", "ADB")
        s = json.loads(phone("json").stdout.split("\n= ")[0])
        if not s["phone"]["debug"] or said(): yield "looking at it already talks to the phone"
        r = phone("start screen", "start mic", "json", "stop mic", "stop screen")
        if "= 1" in r.stdout: yield f"starting or stopping fails: {last(r.stderr)}"
        if '"running": ["screen", "mic"]' not in r.stdout: yield "it does not know what runs"
        if "PIPEWIRE_NODE=hyprdots_mic_phone" not in said(): yield "the microphone would come out of the speakers"
        order = re.findall(r"stop (\S+)", said())
        if order != ["hyprdots-phone-mic", "hyprdots-phone-screen", "hyprdots-phone-adb"]: yield f"adb does not end after the last one: {order}"
        if "Android 12" not in phone("start camera").stderr: yield "it tries the camera of an old Android"
        for bad in ("start app 'x;y'", "start app --otg", "start nothing", "set size 7", "set nothing on"):
            if phone(bad).stdout.strip() != "= 1": yield f"it takes: {bad}"
        if '"org.example.app"' not in phone("apps").stdout: yield "it does not read the list of apps"
        # photos: bin/plugged says where they are
        files = b.home + "/mtp/Internal/DCIM/Camera"; os.makedirs(files)
        for n in ("a.jpg", "b.mp4", "notes.txt"): open(f"{files}/{n}", "w").write(n * 50)
        open(b.config + "/bin/plugged", "w").write(f"""#!/bin/sh\n[ "$1" = json ] && echo '[{{"id":"mtp://x/","kind":"phone","parts":[{{}}]}}]' || echo {b.home}/mtp\n""")
        found = lambda: sorted(os.path.basename(p) for p in glob.glob(b.home + "/Pictures/Phone/*/*"))
        phone("photos")
        if found() != ["a.jpg", "b.mp4"]: yield f"photos: {found()}"
        for p in glob.glob(b.home + "/Pictures/Phone/*/a.jpg"): os.unlink(p)
        os.makedirs(files + "/more"); open(files + "/more/b.mp4", "w").write("another one")
        phone("photos")
        if found() != ["b (2).mp4", "b.mp4"]: yield f"the second time: {found()}"


def copying():
    """a screenshot is copied unless that is switched off, and what was copied goes with the notification"""
    needs("ffmpeg")
    with Box() as b:
        log = b.home + "/log"; pic = b.home + "/a.png"
        b.stub("wl-copy", f'echo "copied $*" >> {log}; cat > /dev/null'); b.stub("notify-send", f'printf "%s|" "$@" >> {log}')
        subprocess.run(["ffmpeg", "-v", "error", "-f", "lavfi", "-i", "color=red:s=64x64", "-frames:v", "1", pic], check=True)
        def said(*words, **more):
            open(log, "w").close(); r = b.run(f"{b.config}/bin/{words[0]}", *words[1:], **more); return r.returncode, open(log).read()
        _, on = said("shot", "done", pic)
        if "copied --type image/png" not in on or "Screenshot copied" not in on or "x-hyprdots-file:" + pic not in on: yield f"it is not copied: {on}"
        b.run(b.config + "/bin/theme-set", "SHOT_COPY", "off")
        if json.load(open(b.config + "/generated/shell.json")).get("shot_copy") is not False: yield "the settings do not know that it is off"
        _, off = said("shot", "done", pic)
        if "copied --type" in off or "Screenshot saved" not in off or "copy=Copy" not in off: yield f"it is copied although that is off: {off}"
        if b.run(b.config + "/bin/theme-set", "SHOT_COPY", "maybe").returncode == 0: yield "it takes SHOT_COPY=maybe"
        if "copied --type image/png" not in said("clip", "picture", pic)[1]: yield "a picture cannot be copied again"
        for bad in (b.config + "/theme/theme.conf", "/nowhere.png"):
            if said("clip", "picture", bad)[0] == 0: yield f"it copies {bad} as a picture"
        b.stub("hyprpicker", "echo '#AABBCC'")
        if "x-hyprdots-copy:#aabbcc" not in said("pick-color")[1]: yield "a colour cannot be copied again"


def live_text():
    """where the words and QR codes of a picture are, all of it or an area, and how they are put together again"""
    needs("tesseract", "ffmpeg", "zbarimg", "qrencode")
    with Box() as b:
        pic = b.home + "/a.png"
        draw = lambda text, x, y, size=30, font="DejaVu Sans": f"drawtext=text='{text}':x={x}:y={y}:fontsize={size}:fontcolor=white:font='{font}'"
        subprocess.run(["qrencode", "-s", "6", "-o", b.home + "/q.png", "https://example.org/q"], check=True)
        subprocess.run(["ffmpeg", "-v", "error", "-f", "lavfi", "-i", "color=black:s=1600x900", "-i", b.home + "/q.png", "-filter_complex", "[0]" + ",".join([draw("Kingdom of the lake", 100, 100), draw("Morning paper", 100, 400), draw("Another column", 900, 100)]) + "[t];[t][1]overlay=1100:500", "-frames:v", "1", pic], check=True)
        read = lambda *a, **k: b.run(b.config + "/bin/read-text", *a, **k)
        found = json.loads(read("words", pic).stdout); at = {w["text"]: w for w in found["words"]}
        for word, x, y in (("Kingdom", 100, 100), ("Morning", 100, 400), ("Another", 900, 100)):
            if word not in at: yield f"it does not find {word}: {list(at)}"
            elif abs(at[word]["x"] - x) > 12 or abs(at[word]["y"] - y) > 14: yield f"{word} is not where it says: {at[word]}"
        if len({at[w]["part"] for w in ("Kingdom", "lake", "Another") if w in at}) != 2 or at["Kingdom"]["part"] != at["lake"]["part"]: yield "two columns are taken for one"
        c = found["codes"]
        if len(c) != 1 or c[0]["text"] != "https://example.org/q" or abs(c[0]["x"] - 1124) > 14 or abs(c[0]["y"] - 524) > 14: yield f"the QR code: {c}"
        part = json.loads(read("words", pic, "80,380 500x90").stdout)
        if [w["text"] for w in part["words"]] != ["Morning", "paper"] or abs(part["words"][0]["y"] - 400) > 14: yield f"an area: {part['words']}"
        if read("join", input=json.dumps([w for w in found["words"] if w["text"] in ("Kingdom", "lake")])).stdout.strip() != "Kingdom lake": yield "some words of a line are not put together"
        word = lambda text, x, y, line: {"x": x, "y": y, "w": 10 * len(text), "h": 14, "text": text, "line": line, "block": 1}
        code = [word("while", 0, 0, 0), word("running:", 60, 0, 0), word("print(count)", 40, 20, 1), word("return", 0, 40, 2), word("result", 70, 40, 2)]
        if read("join", input=json.dumps(code)).stdout != "while running:\n    print(count)\nreturn result\n": yield f"code loses its layout: {read('join', input=json.dumps(code)).stdout!r}"
        rows = [word("Delete", 40, 0, 0), word("older", 200, 0, 0), word("Search", 0, 51, 1), word("clipboard", 70, 51, 1), word("Pictures", 90, 85, 2)]
        if "  " in read("join", input=json.dumps(rows)).stdout or read("join", input=json.dumps(rows)).stdout[0] == " ": yield "buttons are laid out like code"
        for bad in (("words",), ("words", "/nowhere.png"), ("words", pic, "1;2"), ("join",)):
            if read(*bad, input="x").returncode == 0: yield f"it takes {bad}"


def charger():
    """on battery another preset than while plugged in, and back"""
    needs("jq", "flock")
    with Box() as b:
        s, mine = b.top + "/supply", b.home + "/.config/laptop-presets"
        def put(path, value):
            os.makedirs(os.path.dirname(f"{s}/{path}"), exist_ok=True); open(f"{s}/{path}", "w").write(str(value))
        put("AC/type", "Mains"); put("AC/online", 1); put("BAT0/type", "Battery"); put("BAT0/status", "Charging"); put("BAT0/capacity", 60); put("BAT0/power_now", 61800000); put("BAT0/charge_control_end_threshold", 80)
        os.makedirs(mine); os.makedirs(b.home + "/.local/state")
        with open(mine + "/Train", "w") as f: f.write(open(ROOT + "/theme/presets/Quiet").read())
        b.stub("sudo", 'shift; "$@"'); b.stub("helper", "cat > /dev/null")
        b.stub("notify-send", 'for a; do last2=$last; last=$a; done; printf "%s|%s\\n" "$last2" "$last" | tr "\\n" "/" >> ' + b.top + '/said; echo >> ' + b.top + "/said")
        # what it does to the screen and the keyboard light is written down here
        for k, v in (("refresh", "165.00"), ("keyboard", "2")): open(f"{b.top}/{k}", "w").write(v)
        with open(b.config + "/bin/laptop", "w") as f: f.write(f'#!/bin/sh\n[ -z "$2" ] && cat {b.top}/$1 || echo "$2" > {b.top}/$1\n')
        with open(b.config + "/theme/apply.sh", "w") as f: f.write("#!/bin/sh\n")
        env = {"HYPRDOTS_POWER_SUPPLY": s, "HYPRDOTS_POWER_HELPER": b.top + "/stub/helper", "HYPRDOTS_SECOND": "0.05"}
        run = lambda *w: b.run(*([f"{b.config}/bin/{w[0]}", *w[1:]]), env=env)
        now = lambda: " ".join([run("presets", "current").stdout.strip(), *(open(f"{b.top}/{k}").read().strip() for k in ("refresh", "keyboard"))])
        said = lambda: (open(b.top + "/said").read().strip().split("\n") or [""])[-1] if os.path.exists(b.top + "/said") else ""
        def plug(on, want, words=""):
            put("AC/online", int(on)); r = run("charger", "changed")
            if now() != want: return f"{'plugged in' if on else 'unplugged'}: {now()}, not {want} {last(r.stderr)}"
            if words and not re.search(words, said()): return f"it says {said()!r}, not {words!r}"
        def choose(*w):
            r = run("presets", "charger", *w)
            if r.returncode: return f"{w}: {last(r.stderr)}"
        steps = [lambda: run("presets", "apply", "Balanced") and None,
            lambda: plug(False, "Battery saver low off", r"Charger disconnected\|Battery at 60%/Power preset: Battery saver"),
            lambda: plug(True, "Balanced 165.00 2", r"Charger connected\|Charging at 62 W/Power preset: Balanced"),
            lambda: run("presets", "apply", "Performance") and None, lambda: plug(False, "Battery saver low off"), lambda: plug(True, "Performance 165.00 2"),
            lambda: choose("battery", "Train") or choose("battery_refresh", "60.00") or choose("battery_keyboard", "1"), lambda: plug(False, "Train 60.00 1"),
            lambda: choose("battery_keyboard", "off") or (None if now() == "Train 60.00 off" else "a change on battery is not there at once: " + now()),
            lambda: run("presets", "rename", "Train", "Bus") and None, lambda: plug(True, "Performance 165.00 2"), lambda: plug(False, "Bus 60.00 off"),
            lambda: choose("battery", "keep") or (None if now() == "Performance 60.00 off" else "no change, chosen on battery: " + now()), lambda: plug(True, "Performance 165.00 2"), lambda: plug(False, "Performance 60.00 off"),
            lambda: choose("plugged", "Quiet"), lambda: plug(True, "Quiet 165.00 2"), lambda: choose("battery", "Bus"), lambda: run("presets", "delete", "Bus") and None, lambda: plug(False, "Quiet 60.00 off"),
            lambda: choose("on", "off") or (None if now() == "Quiet 165.00 2" else "switched off: " + now()), lambda: plug(True, "Quiet 165.00 2"), lambda: plug(False, "Quiet 165.00 2", r"Charger disconnected\|Battery at 60%/$")]
        for i, step in enumerate(steps):
            if wrong := step(): yield f"step {i}: {wrong}"
        for status, capacity, want in (("Not charging", 82, "Battery at 82%, the charge limit is 80%"), ("Full", 100, "Battery full"), ("Not charging", 40, "Battery at 40%, not charging")):
            put("AC/online", 0); run("charger", "changed"); put("BAT0/status", status); put("BAT0/capacity", capacity)
            if wrong := plug(True, "Quiet 165.00 2", re.escape(want)): yield wrong
        put("AC/online", 0); run("charger", "changed"); put("BAT0/status", "Charging"); put("USB/type", "USB"); put("USB/online", 1); put("USB/voltage_max", 20000000); put("USB/current_max", 3250000)
        if wrong := plug(True, "Quiet 165.00 2", "Charging at 62 W from a 65 W charger"): yield wrong
        before = said(); run("charger", "changed")
        if os.path.getsize(b.top + "/said") and open(b.top + "/said").read().count("\n") and said() != before: yield "it speaks although nothing changed"
        for w in (("battery", "../../x"), ("battery", "Nope"), ("battery_refresh", "$(x)"), ("x", "1"), ("on", ""), ("plugged", "keep")):
            if not run("presets", "charger", *w).returncode: yield f"{w} is accepted"
        try:
            if json.loads(run("presets", "json").stdout)["charger"]["plugged"] != "Quiet": yield "the settings are told something else"
        except (ValueError, KeyError) as e: yield f"presets json: {e}"


def screens_in_lua():
    """the same picture goes to the built-in screen whatever its name is, and what floats fits its screen"""
    needs("lua")
    stand_in = """
        ROOT, T, said, on = "/r", { scale = 1.5 }, {}, {}
        local quiet = setmetatable({}, { __index = function() return function(x) return x end end })
        hl = setmetatable({ monitor = function(m) said[#said + 1] = m end, on = function(e, f) on[e] = f end, dispatch = function(x) said[#said + 1] = x end, timer = function(f) f() end, dsp = setmetatable({ window = quiet }, { __index = function() return function() end end }) },
            { __index = function() return function() end end })
        local function file(text) local done; return { read = function() if done then return end done = true; return text end, lines = function() return function() end end, close = function() end } end
        io.open = function(p) if p == PANEL then return file("2560x1600") elseif p:match("card.*eDP") and p == EMPTY then return file(nil) elseif p == "/r/screens.lua" then return file("") end end
        dofile = function() return { { output = "HDMI-A-1", mode = "preferred", place = "mirror" } } end
    """
    def run(before, name, after): return subprocess.run(["lua", "-e", before + stand_in + open(f"{ROOT}/hypr/{name}").read() + "\n" + after], capture_output=True, text=True)
    for panel in ("eDP-1", "eDP-2"):
        other = {"eDP-1": "eDP-2", "eDP-2": "eDP-1"}[panel]
        r = run(f'PANEL, EMPTY = "/sys/class/drm/card1-{panel}/modes", "/sys/class/drm/card0-{other}/modes"\n', "monitors.lua", 'for _, m in ipairs(said) do if m.output == "HDMI-A-1" then print(m.mirror) end end')
        if r.stdout.strip() != panel: yield f"with the built-in screen {panel} it mirrors {r.stdout.strip() or last(r.stderr)}"
    ask = lambda w, h, mw, mh, scale, turned=0, event="window.open", kind="x": run("", "windows.lua", f'said = {{}}; on["{event}"]({{ floating = true, class = "{kind}", address = "0x1", size = {{ x = {w}, y = {h} }}, monitor = {{ width = {mw}, height = {mh}, scale = {scale}, transform = {turned} }} }}); print(said[1] and said[1].x or "", said[1] and said[1].y or "")')
    for args, want in (((1500, 950, 2560, 1600, 1.6), "1120 760"), ((900, 600, 2560, 1600, 1.6), ""), ((2000, 600, 3840, 2160, 1.5), "1792 600"), ((1500, 1200, 3840, 2160, 1.5, 1), "1100 1200"),
                       ((1020, 720, 1366, 768, 1), "1020 707"), ((400, 900, 2560, 1600, 1.6, 0, "window.open", "scrcpy"), ""), ((2300, 1300, 2560, 1600, 1.6, 0, "window.move_to_workspace"), "1536 920"), ((1500, 900, 2560, 1600, 1.6, 0, "window.move_to_workspace"), "")):
        r = ask(*args); got = " ".join(r.stdout.split())
        if got != want: yield f"{args} becomes {got or last(r.stderr) or 'nothing'}, not {want or 'nothing'}"


def key_names():
    """what may be a shortcut, and that it is always written the same way"""
    k = load("keys"); k.MAIN = "SUPER"
    for given, want in {"SUPER + SHIFT + x": "MOD + SHIFT + X", "shift+mod+o": "MOD + SHIFT + O", "ALT + F4": "ALT + F4", "Print": "Print", "XF86Launch1": "XF86Launch1", "MOD + code:94": "MOD + code:94", "ctrl + alt + slash": "CTRL + ALT + slash",
                        "a": None, "SHIFT + a": None, "SHIFT + slash": None, "Return": None, "MOD": None, "MOD + SHIFT": None, "": None, 'MOD + "': None, "MOD + ]]": None, "FOO + a": None}.items():
        try: got = k.tidy(given)
        except k.Problem: got = None
        if got != want: yield f"{given!r} becomes {got!r}, not {want!r}"


def settings_list():
    """the search has to find every page"""
    pages = {m for g in re.findall(r"pages: \[([^\]]+)\]", open(ROOT + "/shell/settings/Settings.qml").read()) for m in re.findall(r'"([^"]+)"', g)}
    with Box() as b: found = {s["page"] for s in json.loads(b.run(b.config + "/bin/settings-list").stdout)}
    for p in pages - found - {"Keybinds", "Drives", "Printing", "Scanning", "Past updates"}: yield f"no setting of the page {p} is found"      # those have headings that depend on what is there


TESTS = [sums, calendar_words, calendar_damage, calendar_nonsense, calendar_moves, backup, going_back, installing, screen_goes_back, wallpaper_turns, login_screen, clipboard_history, settings_topics, phone_on_the_cable, copying, live_text, charger, screens_in_lua, key_names, settings_list]
AT_ONCE = 4
