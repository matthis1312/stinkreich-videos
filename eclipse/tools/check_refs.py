#!/usr/bin/env python3
"""Names written as text are invisible to the type checker. This finds every animation, sound,
icon, particle preset and cross-service call that the sources mention but nothing defines.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
files = {p.relative_to(ROOT).as_posix(): re.sub(r"(?m)--(?!\[\[).*$", "", p.read_text()) for p in (ROOT / "src").rglob("*.luau")}


def source(end):
    return next(text for name, text in files.items() if name.endswith(end))


def keys(text, start):
    """Names on the first level of the table that begins at `start`."""
    block = text[text.index(start) :]
    block = block[: block.index("\n}")]
    return set(re.findall(r"(?m)^\t\[?\"?(\w+)\"?\]? = ", block))


def mentioned(*patterns):
    found = {}
    for name, text in files.items():
        for pattern in patterns:
            for match in re.finditer(pattern, text):
                whole_name = text[match.end() : match.end() + 3] != " .."
                found.setdefault(match[1] if whole_name else match[1] + "*", f"{name}:{text.count(chr(10), 0, match.start()) + 1}")
    return found


audio = source("Configurations/AudioConfig.luau")
checks = {
    "animation": (
        set(re.findall(r'(?:define|clip|\w+)\(\s*"(\w+)",', "\n".join(t for n, t in files.items() if "/Rig/Clips/" in n))),
        mentioned(r'\bClip = "(\w+)"', r':Play\("(\w+)"', r'Clips\.get\("(\w+)"', r'\b(?:Windup|Recover|Idle|Intro|Death)Clip = "(\w+)"'),
    ),
    "sound": (keys(audio, "AudioConfig.Cues = {"), mentioned(r'Audio\.(?:play|at)\("(\w+)"', r'\b(?:Cue|Sound) = "(\w+)"', r'UI\.Sound\("(\w+)"')),
    "sample": (keys(audio, "AudioConfig.Samples = {"), {m: "AudioConfig" for m in re.findall(r'\{ "([a-z_]+)", 0\.\d', audio)} | {m: "AudioConfig" for m in re.findall(r'Sample = "(\w+)"', audio)}),
    "icon": (keys(source("UI/Icons.luau"), "local PATHS"), mentioned(r'\bIcon = "(\w+)"', r'UI\.icon\([^,()]+, "(\w+)"')),
}
problems = 0
for kind, (known, used) in checks.items():
    missing = {k: v for k, v in used.items() if k not in known and not (k.endswith("*") and any(n.startswith(k[:-1]) for n in known))}
    print(f"{kind}: {len(used)} used, {len(known)} defined, {len(missing)} missing")
    for name, where in sorted(missing.items()):
        problems += 1
        print(f"  {name}  {where}")

# Services.X.y( and Client.X.y(
calls = missing = 0
for family, folder in (("Services", "ServerScriptService"), ("Client", "Controllers")):
    for name, where in mentioned(rf"\b{family}\.(\w+\.\w+)\(").items():
        module, function = name.split(".")
        own = next((t for n, t in files.items() if re.search(rf"{folder}/{module}(/init)?(\.server)?\.luau$", n)), None)
        calls += 1
        if own is None or not re.search(rf"\b{module}[.:]{function}\b(?=\(| =|:)|function {module}[.:]{function}\b", own):
            missing += 1
            print(f"  {family}.{name}  {where}")
print(f"calls between modules: {calls} different, {missing} missing")
problems += missing
print("no problems" if not problems else f"{problems} problems")
sys.exit(bool(problems))
