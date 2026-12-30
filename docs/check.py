#!/usr/bin/env python3
"""usage: docs/check.py      is every file, setting and shortcut in the manual, and do its links lead somewhere?"""
import glob, os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.realpath(__file__)))
os.chdir(ROOT)
pages = {p: open(p).read() for p in ["README.md", *sorted(glob.glob("docs/*.md"))]}
everything = "\n".join(pages.values())
problems = []


def named(name): return re.search(r"(?<![\w-])" + re.escape(name) + r"(?![\w-])", everything) is not None
def want(kind, names):
    missing = [n for n in names if not named(n)]
    if missing: problems.append(f"not in the manual, {kind}: " + ", ".join(missing))


want("scripts", [os.path.basename(p) for p in glob.glob("bin/*") if os.path.isfile(p)])
want("shell", [os.path.basename(p) for p in glob.glob("shell/**/*.qml", recursive=True)])
want("hyprland", [os.path.basename(p) for p in glob.glob("hypr/*.lua")])
want("units", [os.path.basename(p).removesuffix(".service") for p in glob.glob("units/*.service")])
want("templates", [os.path.basename(p) for p in glob.glob("theme/templates/*")])
want("theme.conf", re.findall(r"^([A-Z0-9_]+)=", open("theme/theme.conf").read(), re.M))
want("shortcuts", sorted(set(a for a in re.findall(r'bind\((?:key \.\. )?"[^"]*", "([^"]+)"', open("hypr/keys.lua").read()) if not a.endswith(" "))))


def anchor(title):      # the way github makes them
    return re.sub(r"[^\w\- ]", "", re.sub(r"[`*]", "", title.strip().lower())).replace(" ", "-")
heads = {p: {anchor(h) for h in re.findall(r"^#+ (.+)$", re.sub(r"```.*?```", "", t, flags=re.S), re.M)} for p, t in pages.items()}
for page, text in pages.items():
    plain = re.sub(r"```.*?```", "", text, flags=re.S)
    for link in re.findall(r"\]\(([^)\s]+)\)", plain) + re.findall(r'src="([^"]+)"', plain):
        if re.match(r"[a-z]+:", link): continue
        path, _, part = link.partition("#")
        target = os.path.normpath(os.path.join(os.path.dirname(page), path)) if path else page
        if not os.path.exists(target): problems.append(f"{page}: {link} is not there")
        elif part and target in heads and part not in heads[target]: problems.append(f"{page}: {link} has no such heading")
print("\n".join(problems) or "The manual is complete")
sys.exit(bool(problems))
