"""this laptop as it runs now. Only looks, nothing is changed"""
import filecmp, glob, json, os, re, shutil, subprocess, time
from box import *
from desktop import FINE, WRONG

HERE = os.path.expanduser("~/.config/hyprdots")
STATE = os.path.expanduser("~/.local/state")
def out(*words, timeout=20):
    try: return subprocess.run(words, capture_output=True, text=True, errors="replace", timeout=timeout).stdout
    except (OSError, subprocess.TimeoutExpired): return ""
def session():
    if not os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"): raise Skip("only while Hyprland runs")


def running():
    session()
    if "hyprdots-bar" not in out("hyprctl", "layers"): yield "the bar does not show"
    if t := out("hyprctl", "configerrors").strip(): yield "Hyprland: " + t[:200]
    for u in ("shell", "session", "wallpaper", "idle", "lid", "clipboard", "guard"):
        d = dict(l.split("=", 1) for l in out("systemctl", "--user", "show", f"hyprdots-{u}", "-p", "ActiveState,NRestarts,Result").splitlines())
        if d.get("ActiveState") != "active": yield f"hyprdots-{u} is {d.get('ActiveState')}: journalctl --user -u hyprdots-{u} -b"
        elif int(d.get("NRestarts", 0)) > 3: yield f"hyprdots-{u} had to be started again {d['NRestarts']} times: journalctl --user -u hyprdots-{u} -b"
def failed_services():
    for scope in ([], ["--user"]):
        for l in out("systemctl", *scope, "--failed", "--no-legend", "--plain").splitlines(): yield l.split()[0] + " has failed"
def log():
    """what the shell has said since it started"""
    since = out("systemctl", "--user", "show", "hyprdots-shell", "-p", "ExecMainStartTimestamp", "--value").strip()
    text = re.sub(r"\x1b\[[0-9;]*m", "", out("journalctl", "--user", "-u", "hyprdots-shell", "-o", "cat", "--no-pager", *(["--since", re.sub(r" \w+$", "", since.split(" ", 1)[-1])] if since else ["-b"])))
    yield from sorted({l.strip() for l in text.splitlines() if WRONG.search(l) and not FINE.search(l)})[:8]
def crashes():
    """of the desktop, since the laptop was started. Not those of a test"""
    seen, fields = {}, "COREDUMP_EXE,COREDUMP_ENVIRON,COREDUMP_CGROUP,COREDUMP_RLIMIT,COREDUMP_PID"
    for line in out("journalctl", "-b", "-o", "json", "--output-fields=" + fields, "MESSAGE_ID=fc2e22bc6ee647b6b90729ab34a250b1").splitlines():
        c = json.loads(line); env = c.get("COREDUMP_ENVIRON") or ""
        env = bytes(env).decode(errors="replace") if isinstance(env, list) else env
        name = os.path.basename(str(c.get("COREDUMP_EXE")))
        if name not in ("Hyprland", "qs", "quickshell", "hyprlock", "hypridle", "awww-daemon") or c.get("COREDUMP_RLIMIT") == "0": continue
        if f"HOME={os.path.expanduser('~')}\n" not in env + "\n" or "hyprtest" in str(c.get("COREDUMP_CGROUP")): continue
        seen.setdefault(name, []).append((c["COREDUMP_PID"], time.strftime("%d %b %H:%M", time.localtime(int(c["__REALTIME_TIMESTAMP"]) / 1e6))))
    for n, l in seen.items(): yield f"{n} crashed {len(l)} times, last on {l[-1][1]}: coredumpctl info {l[-1][0]}"


def installed_copy():
    """the same as in the repository?"""
    if not os.path.isdir(HERE): raise Skip("not installed")
    other = []
    for d in ("bin", "hypr", "shell", "theme/templates", "theme/icons", "theme/looks", "wrappers"):
        for p in glob.glob(f"{ROOT}/{d}/**/*", recursive=True):
            if os.path.isfile(p) and "__pycache__" not in p:
                q = f"{HERE}/{os.path.relpath(p, ROOT)}"
                if not os.path.exists(q) or not filecmp.cmp(p, q, shallow=False): other.append(os.path.relpath(p, ROOT))
    if other: yield f"{len(other)} files differ from the repository, like {other[0]}. Run: ./install.sh"
def root_helpers():
    for name in ("laptop-power", "battery-charge-limit"):
        q = "/usr/local/lib/" + name
        if os.path.exists(q) and not filecmp.cmp(f"{ROOT}/system/{name}", q, shallow=False): yield f"{q} is older than the one here. Run: ./setup laptop"
def packages():
    needs("pacman")
    want = [w for l in open(ROOT + "/packages") if not l.startswith("#") for w in l.split()]
    if m := out("pacman", "-T", *want).split(): yield "missing: " + " ".join(m)


def saved_files():
    """can everything that is saved still be read?"""
    for p in [*glob.glob(STATE + "/hyprdots/*.json"), *glob.glob(STATE + "/quickshell/by-shell/*/*.json"), HERE + "/generated/shell.json", HERE + "/screens.json"]:
        try:
            if os.path.exists(p) and os.path.getsize(p): json.load(open(p))
        except ValueError as e: yield f"{p.replace(os.path.expanduser('~'), '~')}: {e}"
def answers():
    """the scripts that only tell how things are, with the real services"""
    if not os.path.isdir(HERE): raise Skip("not installed")
    for n in ("system", "network", "wifi", "clock", "storage", "updates", "battery", "sound", "devices", "plugged", "phone", "startup", "defaults", "backup", "look", "fonts", *(["keys", "screens"] if os.environ.get("HYPRLAND_INSTANCE_SIGNATURE") else [])):
        start = time.time()
        try: r = subprocess.run([f"{HERE}/bin/{n}", *([] if n in ("devices", "battery") else ["json"])], capture_output=True, text=True, timeout=25, stdin=subprocess.DEVNULL)
        except subprocess.TimeoutExpired: yield f"{n} does not answer"; continue
        if r.returncode: yield f"{n}: {last(r.stderr)}"; continue
        try: json.loads(r.stdout)
        except ValueError as e: yield f"{n} gives no json: {e}"
        if CRASH.search(r.stderr): yield f"{n}: {last(r.stderr)}"
        if time.time() - start > 6: yield f"{n} needs {time.time() - start:.0f} s"
def space():
    for p in ("/", os.path.expanduser("~"), "/boot"):
        if os.path.ismount(p) or p == "/":
            u = shutil.disk_usage(p)
            if u.free / u.total < .07: yield f"only {u.free / 1e9:.1f} GB are free on {p}"
def memory():
    session()
    pid = out("systemctl", "--user", "show", "hyprdots-shell", "-p", "MainPID", "--value").strip()
    if m := re.search(r"VmRSS:\s+(\d+)", open(f"/proc/{pid}/status").read() if pid not in ("", "0") else ""):
        if int(m[1]) > 900_000: yield f"the shell uses {int(m[1]) // 1024} MB: systemctl --user restart hyprdots-shell"


TESTS = [running, failed_services, log, crashes, installed_copy, root_helpers, packages, saved_files, answers, space, memory]
