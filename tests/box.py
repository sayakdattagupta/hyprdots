"""a box for trying things: no network, no session, no devices, nothing of yours. Only the repository, and that can only be read"""
import os, re, resource, shutil, subprocess, tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.realpath(__file__)))
RUN = f"/run/user/{os.getuid()}"


class Box:
    def __init__(self, installed=True):
        self.top = tempfile.mkdtemp(prefix="hyprdots-check-", dir=os.environ.get("TMPDIR") or "/tmp")
        self.home = self.top + "/home"
        os.mkdir(self.home, 0o700); os.mkdir(self.top + "/stub")
        self.config = self.home + "/.config/hyprdots"
        if installed:      # the way install.sh would leave it
            os.makedirs(self.config)
            for d in ("bin", "hypr", "shell", "theme", "units", "walls", "wrappers", "system"): shutil.copytree(f"{ROOT}/{d}", f"{self.config}/{d}", symlinks=True)
    def __enter__(self): return self
    def __exit__(self, *_): shutil.rmtree(self.top, ignore_errors=True)

    def stub(self, name, text):
        """a program that is only pretended"""
        path = f"{self.top}/stub/{name}"
        with open(path, "w") as f: f.write(text if text.startswith("#!") else "#!/bin/sh\n" + text + "\n")
        os.chmod(path, 0o755)

    def run(self, *words, input="", timeout=20, env=None, cwd=None, root=False, devices=(), show=()):
        inside = {"HOME": self.home, "PATH": f"{self.top}/stub:/usr/local/bin:/usr/bin", "XDG_RUNTIME_DIR": RUN, "LANG": os.environ.get("LANG", "C.UTF-8"), "USER": "tester", "TERM": "dumb", **(env or {})}
        box = ["bwrap", "--ro-bind", "/", "/", "--dev", "/dev", "--proc", "/proc", "--tmpfs", "/tmp", "--tmpfs", "/run/user", "--dir", RUN, "--tmpfs", "/run/dbus", "--tmpfs", "/run/faillock", "--tmpfs", "/home", "--ro-bind", ROOT, ROOT,
               "--bind", self.top, self.top, *[w for d in devices for w in ("--dev-bind", d, d)], *[w for d in show for w in ("--ro-bind", d, d)], "--unshare-all", *(["--uid", "0", "--gid", "0"] if root else []), "--die-with-parent", "--new-session", "--clearenv", *[w for k, v in inside.items() for w in ("--setenv", k, v)], "--chdir", cwd or self.home]
        # what crashes in here is no news for the list of crashes
        quiet = lambda: resource.setrlimit(resource.RLIMIT_CORE, (0, 0))
        try: return subprocess.run([*box, *map(str, words)], preexec_fn=quiet, input=input, capture_output=True, text=True, errors="replace", timeout=timeout)
        except subprocess.TimeoutExpired as e:
            text = lambda b: b.decode(errors="replace") if isinstance(b, bytes) else b or ""
            return subprocess.CompletedProcess(words, 124, text(e.stdout), text(e.stderr))


# what a script never says when it goes wrong on purpose
CRASH = re.compile(r"Traceback \(most recent|unbound variable|syntax error|command not found|: line \d+:|jq: (error|parse)|bad substitution|unary operator|binary operator|No such file or directory$|integer expression|exception\b", re.I | re.M)


# ---------------------------------------------------------------- a test is a function that yields what is wrong, or nothing
class Skip(Exception): pass
def needs(*programs):
    missing = [p for p in programs if not shutil.which(p)]
    if missing: raise Skip("needs " + ", ".join(missing))
def load(name):
    """a script from bin/ as a module"""
    import importlib.machinery, importlib.util, sys
    sys.dont_write_bytecode = True
    loader = importlib.machinery.SourceFileLoader(re.sub(r"\W", "_", name), f"{ROOT}/bin/{name}")
    module = importlib.util.module_from_spec(importlib.util.spec_from_loader(loader.name, loader))
    loader.exec_module(module)
    return module
def last(text): return (text.strip().split("\n") or [""])[-1][:200]
