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


TESTS = [sums, calendar_words, calendar_damage, calendar_nonsense, calendar_moves, backup, going_back, installing, screen_goes_back, wallpaper_turns, login_screen, clipboard_history, settings_topics, key_names, settings_list]
AT_ONCE = 4
