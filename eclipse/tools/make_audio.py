#!/usr/bin/env python3
"""Synthesizes the original sound pack of the game into audio/*.ogg.

Every sound is calculated here from noise, sines and plucked strings: no recordings, no
third-party material. Needs numpy and ffmpeg.   Usage: tools/make_audio.py [name ...]
"""
import subprocess
import sys
import zlib
from pathlib import Path

import numpy as np

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "audio"
TAU = 2 * np.pi
rng = np.random.default_rng(1)


# ---------------------------------------------------------------- building blocks
def t(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def env(x, attack, decay, power=1.0):
    """Fast rise, exponential fall (decay = seconds to -60 dB)."""
    return np.minimum(x / max(attack, 1e-4), 1) ** power * np.exp(-6.9 * np.maximum(x - attack, 0) / decay)


def noise(seconds, low, high, tilt=0.0):
    """Band-limited noise; periodic, so a long one loops without a seam."""
    count = int(seconds * RATE)
    spectrum = np.fft.rfft(rng.standard_normal(count))
    hz = np.fft.rfftfreq(count, 1 / RATE)
    gate = 1 / (1 + (low / np.maximum(hz, 1)) ** 6) / (1 + (hz / high) ** 6)
    wave = np.fft.irfft(spectrum * np.sqrt(gate) * np.maximum(hz, 20) ** tilt, count)
    return wave / np.max(np.abs(wave))


def sweep(x, start, end, curve=1.0):
    """Sine gliding from one pitch to another."""
    alpha = (x / x[-1]) ** curve
    return np.sin(TAU * np.cumsum(start * (end / start) ** alpha) / RATE)


def whoosh(seconds, low, mid, high, peak=0.4, sharp=2.0):
    """Air being cut: three bands that take over from each other."""
    x = t(seconds) / seconds
    total = np.zeros(len(x))
    for band, center in ((low, peak * 0.75), (mid, peak), (high, peak * 1.15)):
        total += noise(seconds, band * 0.6, band * 1.7) * np.exp(-(((x - center) * sharp * 2.6) ** 2))
    return total * np.minimum(x * 24, 1) * np.minimum((1 - x) * 12, 1)


def ring(seconds, hz, partials, decay):
    """Struck metal or glass: inharmonic partials, high ones dying first."""
    x = t(seconds)
    return sum(a * np.sin(TAU * hz * r * x + i) * np.exp(-6.9 * x * (r**0.6) / decay) for i, (r, a) in enumerate(partials)) * np.minimum(x * 900, 1)


BLADE = ((1, 1), (2.76, 0.7), (5.4, 0.5), (8.9, 0.34), (13.3, 0.2))
GLASS = ((1, 1), (2.0, 0.2), (2.92, 0.34), (5.1, 0.16), (8.2, 0.08))
BELL = ((0.5, 0.5), (1, 1), (1.19, 0.6), (1.5, 0.45), (2, 0.5), (2.67, 0.25), (3.76, 0.16), (5.3, 0.1))


def thump(seconds, start, end, decay):
    x = t(seconds)
    return sweep(x, start, end, 0.35) * env(x, 0.002, decay)


def crackle(seconds, rate, low=900, high=7000):
    wave = np.zeros(int(seconds * RATE))
    for _ in range(int(seconds * rate)):
        size = int(rng.uniform(0.001, 0.006) * RATE)
        at = rng.integers(0, max(len(wave) - size, 1))
        wave[at : at + size] += rng.standard_normal(size) * np.linspace(1, 0, size) ** 2 * rng.uniform(0.2, 1)
    return wave * 0.5 + np.convolve(wave, np.ones(9) / 9, "same") * 0.5


def drive(wave, amount):
    return np.tanh(wave * amount) / np.tanh(amount)


def voice(seconds, pitch, formants, rough=0.0, breath=0.1):
    """A throat: a buzzing source through resonances that may move ((hz0, hz1, width), ...)."""
    x = t(seconds)
    bend = pitch(x / seconds) * (1 + rough * noise(seconds, 8, 60))
    phase = np.cumsum(bend) / RATE
    source = 2 * (phase % 1) - 1 + breath * rng.standard_normal(len(x))
    total = np.zeros(len(x))
    for start, end, width in formants:
        # Resonance as a state-variable filter, so that it can glide
        low = band = 0.0
        out = np.empty(len(x))
        f = 2 * np.sin(np.pi * np.linspace(start, end, len(x)) / RATE)
        for i in range(len(x)):
            low += f[i] * band
            band += f[i] * (source[i] - low - width * band)
            out[i] = band
        total += out
    return total / np.max(np.abs(total))


def room(wave, seconds=1.0, amount=0.25, dark=4000):
    """A short, smooth hall made from decaying noise."""
    size = int(seconds * RATE)
    tail = noise(seconds, 180, dark) * np.exp(-6.9 * np.arange(size) / size)
    length = len(wave) + size
    wet = np.fft.irfft(np.fft.rfft(wave, length) * np.fft.rfft(tail, length), length)
    dry = np.zeros(length)
    dry[: len(wave)] = wave
    return dry + wet / np.max(np.abs(wet)) * np.max(np.abs(wave)) * amount


def mix(*layers):
    """(wave, volume[, delay seconds]) added together."""
    size = max(len(w) + int((rest[1] if len(rest) > 1 else 0) * RATE) for w, *rest in layers)
    total = np.zeros(size)
    for wave, *rest in layers:
        at = int((rest[1] if len(rest) > 1 else 0) * RATE)
        total[at : at + len(wave)] += wave / max(np.max(np.abs(wave)), 1e-9) * rest[0]
    return total


def note(number):
    return 440 * 2 ** ((number - 69) / 12)


def breathe(seconds, turns, depth, phase=0.0):
    """Slow swell that returns to where it began."""
    return 1 - depth / 2 + depth / 2 * np.sin(TAU * turns * t(seconds) / seconds + phase)


# ---------------------------------------------------------------- the pack
def step(low, high, decay, body, grit=0.0):
    return mix((noise(0.22, low, high) * env(t(0.22), 0.004, decay), 0.8), (thump(0.2, body, body * 0.6, 0.09), 0.7), (crackle(0.16, 220) * env(t(0.16), 0.01, 0.14) + 1e-9, grit))


def shards(seconds, count, low, high):
    return mix(*[(ring(0.7, rng.uniform(low, high), GLASS, rng.uniform(0.15, 0.6)), rng.uniform(0.2, 0.8), rng.uniform(0, seconds) ** 1.4) for _ in range(count)])


def pad(number, seconds, vowel=None):
    """Seamless chord-less pad: every partial fits a whole number of waves into the loop."""
    x = t(seconds)
    total = np.zeros(len(x))
    for partial in range(1, 15):
        hz = note(number) * partial
        weight = 1 / partial**1.5
        if vowel:
            weight = sum(np.exp(-(((hz - f) / w) ** 2)) * a for f, w, a in vowel) + 0.05 / partial
        for cents in (-7, -2, 3, 8):
            exact = round(hz * 2 ** (cents / 1200) * seconds) / seconds
            total += weight * np.sin(TAU * exact * x + rng.uniform(0, TAU))
    return total / np.max(np.abs(total))


SOUNDS = {
    # Steel
    "slash_light": lambda: mix((whoosh(0.28, 900, 2400, 5200, 0.35, 2.4), 1), (ring(0.3, 3100, BLADE, 0.2), 0.05, 0.05)),
    "slash_heavy": lambda: mix((whoosh(0.5, 260, 800, 2300, 0.42, 1.9), 1), (thump(0.4, 120, 60, 0.3), 0.25, 0.1)),
    "thrust": lambda: mix((whoosh(0.22, 1400, 3200, 7000, 0.28, 3), 1), (ring(0.25, 3900, BLADE, 0.15), 0.06, 0.03)),
    "hit_flesh": lambda: mix((thump(0.25, 210, 70, 0.14), 1), (noise(0.16, 300, 2600) * env(t(0.16), 0.001, 0.09), 0.7), (noise(0.2, 1500, 6000) * env(t(0.2), 0.002, 0.05), 0.35)),
    "hit_metal": lambda: mix((ring(0.7, 1180, BLADE, 0.55), 0.8), (noise(0.06, 2500, 11000) * env(t(0.06), 0.0005, 0.04), 0.8)),
    "hit_heavy": lambda: mix((thump(0.6, 170, 42, 0.45), 1), (drive(noise(0.35, 80, 1800) * env(t(0.35), 0.001, 0.2), 2), 0.7), (crackle(0.3, 260) * env(t(0.3), 0.001, 0.25) + 1e-9, 0.3)),
    "block": lambda: mix((ring(0.5, 620, BLADE, 0.32), 0.7), (thump(0.3, 190, 80, 0.16), 0.9), (noise(0.07, 1200, 6000) * env(t(0.07), 0.0005, 0.05), 0.6)),
    "parry": lambda: room(mix((ring(1.3, 2093, BLADE, 1.3), 0.9), (ring(1.3, 3140, GLASS, 1.1), 0.5), (noise(0.05, 4000, 14000) * env(t(0.05), 0.0005, 0.03), 0.7)), 0.9, 0.3, 8000),
    "shatter": lambda: mix((noise(0.3, 1800, 12000) * env(t(0.3), 0.001, 0.16), 0.8), (shards(0.7, 22, 1400, 6800), 0.8)),
    # Bodies
    "dodge": lambda: whoosh(0.34, 300, 900, 2400, 0.3, 2.2),
    "dash": lambda: mix((whoosh(0.5, 220, 1100, 3600, 0.25, 1.7), 1), (sweep(t(0.4), 220, 90) * env(t(0.4), 0.02, 0.35), 0.35)),
    "land": lambda: mix((thump(0.3, 130, 55, 0.18), 1), (noise(0.25, 150, 1700) * env(t(0.25), 0.003, 0.15), 0.6)),
    "hurt": lambda: mix((thump(0.3, 180, 60, 0.2), 1), (noise(0.2, 400, 3000) * env(t(0.2), 0.001, 0.1), 0.5)),
    "death": lambda: room(mix((sweep(t(1.3), 260, 48, 0.6) * env(t(1.3), 0.02, 1.3), 0.8), (noise(1.3, 90, 900) * env(t(1.3), 0.1, 1.2), 0.5)), 1.4, 0.5),
    "gulp": lambda: mix((sweep(t(0.12), 190, 420) * env(t(0.12), 0.01, 0.12), 1), (sweep(t(0.14), 170, 460) * env(t(0.14), 0.01, 0.14), 0.9, 0.2), (ring(0.6, 1600, GLASS, 0.6), 0.25, 0.4)),
    "step_grass": lambda: step(900, 6500, 0.12, 80, 0.12),
    "step_stone": lambda: step(500, 4200, 0.06, 170, 0.05),
    "step_dirt": lambda: step(200, 2300, 0.1, 95, 0.2),
    "step_wood": lambda: mix((ring(0.2, 210, ((1, 1), (2.3, 0.5), (3.9, 0.3)), 0.14), 1), (noise(0.06, 500, 3200) * env(t(0.06), 0.001, 0.05), 0.5)),
    "step_water": lambda: mix((noise(0.4, 600, 5200) * env(t(0.4), 0.02, 0.3), 0.8), *[(sweep(t(0.07), rng.uniform(400, 800), rng.uniform(900, 1700)) * env(t(0.07), 0.01, 0.07), 0.3, rng.uniform(0.05, 0.3)) for _ in range(6)]),
    # Magic
    "shadow_step": lambda: mix((whoosh(0.6, 160, 420, 1400, 0.6, 1.5)[::-1], 0.9), (sweep(t(0.6), 70, 190) * env(t(0.6), 0.25, 0.5), 0.6)),
    "shadow_cut": lambda: mix((whoosh(0.42, 300, 700, 1900, 0.35, 2.1), 1), (drive(sweep(t(0.4), 340, 80) * env(t(0.4), 0.01, 0.35), 3), 0.35)),
    "void_burst": lambda: room(mix((thump(1, 150, 30, 0.8), 1), (drive(noise(0.8, 60, 700) * env(t(0.8), 0.003, 0.6), 3), 0.6), (sweep(t(0.7), 900, 90, 0.4) * env(t(0.7), 0.01, 0.4), 0.25)), 1.2, 0.35, 1800),
    "fire_whoosh": lambda: mix((whoosh(0.9, 140, 480, 1700, 0.35, 1.3), 1), (crackle(0.9, 130) * env(t(0.9), 0.1, 0.9) + 1e-9, 0.25)),
    "fire_burst": lambda: mix((thump(0.7, 140, 40, 0.5), 0.9), (drive(noise(1, 90, 2400, -0.3) * env(t(1), 0.005, 0.8), 2), 0.9), (crackle(1, 160) * env(t(1), 0.02, 1) + 1e-9, 0.3)),
    "meteor": lambda: room(mix((thump(1.6, 110, 24, 1.3), 1), (drive(noise(1.7, 40, 1500, -0.4) * env(t(1.7), 0.004, 1.4), 3), 0.9), (crackle(1.5, 120) * env(t(1.5), 0.05, 1.5) + 1e-9, 0.35)), 1.6, 0.4, 2200),
    "cry": lambda: room(voice(1.3, lambda a: 620 + 760 * np.sin(np.pi * np.minimum(a * 1.5, 1)) - 260 * a, ((1700, 2700, 0.12), (3300, 4200, 0.1)), 0.05, 0.3) * np.sin(np.pi * np.linspace(0, 1, int(1.3 * RATE))) ** 0.6, 1.6, 0.5, 7000),
    "zap": lambda: mix((drive(np.sign(np.sin(TAU * np.cumsum(90 + 900 * np.abs(noise(0.3, 20, 400))) / RATE)) * env(t(0.3), 0.001, 0.22), 1.5), 0.5), (noise(0.25, 2500, 13000) * env(t(0.25), 0.001, 0.14) * (rng.random(int(0.25 * RATE)) > 0.35), 0.8)),
    "thunder": lambda: room(mix((noise(0.18, 900, 9000) * env(t(0.18), 0.001, 0.12), 0.8), (drive(noise(2.6, 28, 420, -0.5) * env(t(2.6), 0.03, 2.4) * (0.6 + 0.4 * noise(2.6, 1, 9)), 3), 1, 0.05)), 1.8, 0.35, 1200),
    "charge": lambda: mix((sweep(t(1.1), 90, 680, 1.6) * (t(1.1) / 1.1) ** 1.6, 0.6), (noise(1.1, 300, 3600) * (t(1.1) / 1.1) ** 2.2, 0.8)) * np.minimum((1.1 - t(1.1)) * 40, 1),
    "chime": lambda: room(mix((ring(1.6, 1046.5, GLASS, 1.6), 1), (ring(1.6, 1049.5, GLASS, 1.3), 0.5)), 1.3, 0.3, 9000),
    "arcane_burst": lambda: room(mix((thump(0.6, 240, 70, 0.4), 0.8), (shards(0.35, 14, 900, 3600), 0.6), (noise(0.6, 500, 6000) * env(t(0.6), 0.004, 0.4), 0.5)), 1.2, 0.35, 6000),
    "barrier": lambda: room(mix((ring(1.2, 392, GLASS, 1.2), 0.9), (ring(1.2, 588, GLASS, 1.1), 0.6, 0.04), (noise(0.9, 1500, 7000) * env(t(0.9), 0.3, 0.6), 0.25)), 1.2, 0.35, 7000),
    "star_impact": lambda: mix((thump(0.35, 260, 90, 0.2), 0.8), (ring(1.1, 1568, GLASS, 0.9), 0.6), (noise(0.3, 1200, 9000) * env(t(0.3), 0.001, 0.18), 0.5)),
    "rise": lambda: mix((noise(1.8, 200, 5200) * np.sin(np.pi * t(1.8) / 1.8) ** 2, 0.6), *[(sweep(t(1.8), 196 * r, 392 * r) * np.sin(np.pi * t(1.8) / 1.8) ** 1.5, 0.35 / r) for r in (1, 1.5, 2)]),
    "awaken": lambda: room(mix((thump(1.3, 130, 34, 1), 1), (pad(57, 1.6, ((700, 260, 1), (1150, 300, 0.6))) * env(t(1.6), 0.03, 1.6), 0.8), (shards(0.5, 12, 1200, 4200), 0.3)), 2, 0.5, 5000),
    # Creatures
    "growl": lambda: voice(0.9, lambda a: 84 - 22 * a, ((420, 300, 0.3), (900, 700, 0.3)), 0.35, 0.4) * np.sin(np.pi * np.linspace(0, 1, int(0.9 * RATE))) ** 0.7,
    "groan": lambda: voice(1.2, lambda a: 104 - 34 * a, ((520, 340, 0.18), (1050, 800, 0.2)), 0.14, 0.25) * np.sin(np.pi * np.linspace(0, 1, int(1.2 * RATE))) ** 0.8,
    "hiss": lambda: noise(0.9, 2600, 9000) * np.sin(np.pi * t(0.9) / 0.9) ** 1.4 * (0.75 + 0.25 * noise(0.9, 5, 30)),
    "chitter": lambda: mix(*[(noise(0.03, 1800, 7000) * env(t(0.03), 0.001, 0.025), rng.uniform(0.5, 1), 0.045 * i + rng.uniform(0, 0.012)) for i in range(9)]),
    "grind": lambda: drive(noise(1.1, 70, 900) * (0.4 + 0.6 * np.abs(noise(1.1, 9, 34))) * np.sin(np.pi * t(1.1) / 1.1), 3),
    "enemy_swing": lambda: whoosh(0.4, 330, 950, 2600, 0.4, 2),
    "enemy_shot": lambda: mix((whoosh(0.35, 700, 1700, 4200, 0.2, 2.2), 0.8), (ring(0.2, 180, ((1, 1), (2, 0.5), (3, 0.3)), 0.12), 0.8)),
    "blink": lambda: mix((whoosh(0.4, 300, 1200, 4200, 0.7, 2)[::-1], 0.8), (sweep(t(0.3), 1300, 240) * env(t(0.3), 0.01, 0.25), 0.35)),
    "roar": lambda: room(drive(voice(2.2, lambda a: 62 + 46 * np.sin(np.pi * np.minimum(a * 1.3, 1)) - 14 * a, ((560, 360, 0.25), (1150, 720, 0.25), (2300, 1700, 0.3)), 0.4, 0.5) * np.sin(np.pi * np.linspace(0, 1, int(2.2 * RATE)) ** 0.7) ** 0.8, 2.4), 2, 0.5, 2600),
    "slam": lambda: room(mix((thump(0.9, 130, 32, 0.7), 1), (drive(noise(0.7, 60, 1400) * env(t(0.7), 0.002, 0.4), 3), 0.8), (crackle(0.9, 150) * env(t(0.9), 0.05, 0.9) + 1e-9, 0.35)), 1, 0.3, 1800),
    "giant_step": lambda: mix((thump(0.7, 82, 30, 0.5), 1), (noise(0.4, 60, 800) * env(t(0.4), 0.004, 0.25), 0.5)),
    "beam": lambda: pad(33, 2, ((120, 90, 1), (700, 300, 0.5), (2200, 900, 0.25))) * 0.7 + noise(2, 900, 6000) * 0.3,
    # Interface
    "ui_hover": lambda: ring(0.08, 1320, ((1, 1), (2, 0.2)), 0.06),
    "ui_click": lambda: mix((ring(0.16, 880, ((1, 1), (2, 0.3), (3, 0.1)), 0.12), 1), (noise(0.02, 2000, 8000) * env(t(0.02), 0.0005, 0.015), 0.4)),
    "ui_open": lambda: mix((whoosh(0.3, 900, 2200, 5200, 0.5, 2), 0.5), (sweep(t(0.28), 440, 660) * env(t(0.28), 0.05, 0.24), 0.4)),
    "ui_close": lambda: mix((whoosh(0.26, 800, 1900, 4400, 0.35, 2), 0.5), (sweep(t(0.24), 620, 400) * env(t(0.24), 0.03, 0.2), 0.4)),
    "ui_deny": lambda: mix((ring(0.2, 233, ((1, 1), (2, 0.5), (3, 0.25)), 0.16), 1), (ring(0.2, 220, ((1, 1), (2, 0.5), (3, 0.25)), 0.16), 1, 0.09)),
    "ui_loot": lambda: mix((ring(0.6, 1318.5, GLASS, 0.5), 0.9), (ring(0.6, 1976, GLASS, 0.5), 0.7, 0.07)),
    # World
    "chest": lambda: room(mix((drive(voice(0.7, lambda a: 150 + 90 * a, ((800, 1300, 0.08),), 0.25, 0.1) * env(t(0.7), 0.1, 0.9), 2), 0.35), (ring(0.4, 340, BLADE, 0.25), 0.6), (thump(0.4, 120, 60, 0.25), 0.8, 0.45)), 0.7, 0.25),
    "kindle": lambda: mix((whoosh(0.8, 200, 600, 2000, 0.25, 1.4), 1), (crackle(1.1, 140) * env(t(1.1), 0.05, 1.1) + 1e-9, 0.35)),
    "crow": lambda: voice(0.42, lambda a: 420 + 150 * np.sin(np.pi * a) - 90 * a, ((1250, 1050, 0.1), (2400, 2100, 0.12)), 0.3, 0.5) * np.sin(np.pi * np.linspace(0, 1, int(0.42 * RATE))) ** 0.5,
    "chitter_loop": lambda: mix(*[(ring(0.05, 4300, ((1, 1), (1.02, 0.6)), 0.045), 0.8, 0.055 * i) for i in range(7)]),
    "drip": lambda: room(sweep(t(0.09), 680, 1500) * env(t(0.09), 0.004, 0.08), 1.6, 0.5, 5000),
    # Loops
    "wind": lambda: noise(14, 110, 900, -0.55) * breathe(14, 2, 0.5) * breathe(14, 5, 0.25, 1) + 0.16 * noise(14, 700, 1500) * breathe(14, 3, 0.9, 2),
    "water": lambda: noise(10, 300, 6500, -0.35) * breathe(10, 3, 0.15) + 0.5 * noise(10, 90, 500) * breathe(10, 7, 0.4),
    "fire": lambda: noise(9, 50, 600, -0.4) * breathe(9, 11, 0.4) + 0.5 * crackle(9, 18),
    "hum": lambda: pad(28, 12) * breathe(12, 2, 0.35) + 0.2 * noise(12, 60, 300),
    # Instruments, tuned to AudioConfig.InstrumentBase
    "inst_box": lambda: room(ring(2, note(72), ((1, 1), (2, 0.25), (3.01, 0.3), (6.3, 0.12), (9.2, 0.05)), 1.6), 1, 0.2, 7000),
    "inst_glass": lambda: room(ring(3, note(69), ((1, 1), (2, 0.35), (3, 0.16), (4.2, 0.08)), 3) * np.minimum(t(3) * 14, 1), 1.6, 0.3, 6000),
    "inst_bell": lambda: room(ring(4.5, note(60), BELL, 4.4), 1.8, 0.3, 5000),
    "inst_bass": lambda: ring(3, note(36), ((1, 1), (2, 0.6), (3, 0.3), (4, 0.16), (5, 0.08)), 3.4) * np.minimum(t(3) * 60, 1),
    "inst_pad": lambda: pad(57, 8) * breathe(8, 1, 0.2),
    "inst_drum": lambda: room(mix((thump(1.1, 118, 46, 0.9), 1), (noise(0.12, 200, 2600) * env(t(0.12), 0.001, 0.07), 0.45)), 1.2, 0.3, 1800),
    "inst_tick": lambda: ring(0.12, 1750, ((1, 1), (2.4, 0.5), (4.1, 0.2)), 0.07),
    "inst_choir": lambda: pad(57, 8, ((620, 190, 1), (1080, 230, 0.7), (2600, 400, 0.18))) * breathe(8, 1, 0.25),
}
LOOPED = {"wind", "water", "fire", "hum", "beam", "inst_pad", "inst_choir"}


def render(name):
    global rng
    rng = np.random.default_rng(zlib.crc32(name.encode()))  # the same file every time
    wave = np.nan_to_num(np.asarray(SOUNDS[name](), dtype=float))
    wave -= wave.mean()
    if name not in LOOPED:
        fade = min(int(0.01 * RATE), len(wave) // 4)
        wave[-fade:] *= np.linspace(1, 0, fade)
    wave *= 0.84 / np.max(np.abs(wave))
    data = (wave * 32767).astype("<i2").tobytes()
    target = OUT / f"{name}.ogg"
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(RATE), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", "-map_metadata", "-1", "-fflags", "+bitexact", "-flags:a", "+bitexact", str(target)],
        input=data, check=True,
    )
    return len(wave) / RATE


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    for sound in sys.argv[1:] or SOUNDS:
        print(f"{sound:14} {render(sound):5.2f} s")
