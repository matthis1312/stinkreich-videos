#!/usr/bin/env python3
"""Measures the sound pack: complete, loud enough, in tune, and loops without a click."""
import re
import subprocess
import sys
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
RATE = 44100
config = (ROOT / "src/ReplicatedStorage/Configurations/AudioConfig.luau").read_text()
block = config[config.index("AudioConfig.Samples = {") : config.index("} :: { [string]: any }")]
wanted = set(re.findall(r"(?m)^\t(\w+) = sample\(", block))
bases = {k: int(v) for k, v in re.findall(r"(inst_\w+) = (\d+)", config[config.index("InstrumentBase") :].split("\n")[0])}
have = {p.stem for p in (ROOT / "audio").glob("*.ogg")}
problems = [f"missing {n}" for n in sorted(wanted - have)] + [f"unused {n}" for n in sorted(have - wanted)]
total = 0
for name in sorted(have):
    path = ROOT / "audio" / f"{name}.ogg"
    total += path.stat().st_size
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-ac", "1", "-"], capture_output=True, check=True).stdout
    wave = np.frombuffer(raw, "<f4")
    peak = np.abs(wave).max()
    size = min(len(wave), RATE // 10)
    loud = np.sqrt(np.convolve(wave**2, np.ones(size) / size, "valid")).max()
    first = np.argmax(np.abs(wave) > peak * 0.1) / RATE
    note = ""
    if not 0.5 < peak <= 1.05:
        problems.append(f"{name}: peak {peak:.2f}")
    if loud < 0.03:
        problems.append(f"{name}: too quiet, {loud:.3f}")
    if name in ("wind", "water", "fire", "hum", "beam", "inst_pad", "inst_choir"):
        seam, usual = abs(wave[0] - wave[-1]), np.abs(np.diff(wave)).max()
        note = f"seam {seam:.3f} (largest step inside {usual:.3f})"
        if seam > usual * 1.5:
            problems.append(f"{name}: clicks where it loops")
    elif first > 0.1 and name not in ("charge", "rise", "shadow_step", "blink"):
        note = f"starts after {first:.2f} s"
    if name in bases:
        part = wave[RATE // 10 : RATE // 10 + RATE * 2]
        spectrum = np.abs(np.fft.rfft(part * np.hanning(len(part)), RATE * 20))
        hz = np.arange(len(spectrum)) / 20
        goal = 440 * 2 ** ((bases[name] - 69) / 12)
        near = (hz > goal * 0.94) & (hz < goal * 1.06)
        found = hz[near][np.argmax(spectrum[near])]
        cents = 1200 * np.log2(found / goal)
        note += f" tuned {cents:+.0f} cents"
        if abs(cents) > 12:
            problems.append(f"{name}: {cents:+.0f} cents out of tune")
    if "-v" in sys.argv or note:
        print(f"{name:14} {len(wave) / RATE:5.2f} s  peak {peak:.2f}  loud {loud:.2f}  {note}")
print(f"{len(have)} of {len(wanted)} sounds, {total / 1e6:.1f} MB")
print("\n".join(problems) or "no problems")
sys.exit(bool(problems))
