#!/usr/bin/env python3
"""Gera os sons da investigação em assets/audio/items/ (síntese original, CC0).

Uso: python3 game/tools/build_field_sounds.py
Requer numpy e ffmpeg (libvorbis). Semente fixa: o resultado é reprodutível.
"""
import datetime
import hashlib
import json
import pathlib
import subprocess

import numpy as np

RATE = 44100
AUDIO = pathlib.Path(__file__).resolve().parent.parent / "assets" / "audio"
RNG = np.random.default_rng(1979)


def t(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def noise(seconds, low=20.0, high=20000.0):
    n = int(seconds * RATE)
    spectrum = np.fft.rfft(RNG.standard_normal(n))
    freq = np.fft.rfftfreq(n, 1 / RATE)
    spectrum *= 1 / (1 + (low / np.maximum(freq, 1)) ** 6) / (1 + (freq / high) ** 6)
    data = np.fft.irfft(spectrum, n)
    return data / np.abs(data).max()


def decay(seconds, rate, attack=0.002):
    x = t(seconds)
    return np.minimum(x / attack, 1.0) * np.exp(-rate * x)


def ring(seconds, partials, rate):
    x = t(seconds)
    return sum(g * np.sin(2 * np.pi * f * x) * np.exp(-rate * k * x) for f, g, k in partials) * np.minimum(x / 0.001, 1)


def mix(seconds, *parts):
    out = np.zeros(int(seconds * RATE))
    for at, gain, data in parts:
        i = int(at * RATE)
        n = min(len(data), len(out) - i)
        out[i:i + n] += gain * data[:n]
    return out


def click(low, high, seconds=0.03, rate=180):
    return noise(seconds, low, high) * decay(seconds, rate, 0.0005)


def camera_shot():
    x = t(0.85)
    whirr = (np.sign(np.sin(2 * np.pi * 118 * x + 3 * np.sin(2 * np.pi * 9 * x))) * 0.25 + noise(0.85, 700, 3600) * 0.6)
    whirr *= np.minimum(x / 0.05, 1) * np.minimum((0.85 - x) / 0.12, 1)
    return mix(1.25, (0, 1.0, click(900, 9000)), (0.012, 0.7, ring(0.05, [(410, 1, 1), (980, .5, 1.4)], 90)),
               (0.07, 0.8, click(500, 6000)), (0.16, 0.45, whirr), (1.02, 0.6, click(300, 3500, 0.05, 90)))


def flash_charge():
    x = t(1.4)
    pitch = 2600 + 5200 * (1 - np.exp(-x * 2.2))
    return np.sin(2 * np.pi * np.cumsum(pitch) / RATE) * np.minimum(x / 0.1, 1) * np.minimum((1.4 - x) / 0.5, 1)


def canvas(opening):
    x = t(0.55)
    rub = noise(0.55, 260, 3800) * (0.35 + 0.65 * np.abs(np.sin(2 * np.pi * 5.2 * x + noise(0.55, 1, 12))))
    rub *= np.minimum(x / 0.06, 1) * np.minimum((0.55 - x) / 0.2, 1)
    buckle = ring(0.18, [(2350, 1, 1), (3720, .6, 1.3), (5480, .3, 1.7)], 34)
    return mix(0.8, (0.0 if opening else 0.12, 0.9, rub), (0.42 if opening else 0.55, 0.35, buckle), (0.02 if opening else 0.0, 0.3, buckle))


def bell():
    parts = [(1180, 1, 1), (1187, .7, 1), (2420, .55, 1.6), (3610, .45, 2.1), (5230, .25, 3.0), (7010, .12, 4.0)]
    hit = ring(1.8, parts, 2.6) + 0.4 * np.pad(click(1500, 9000), (0, int(1.8 * RATE) - int(0.03 * RATE)))
    return mix(2.6, (0, 1, hit), (0.23, 0.7, hit), (0.41, 0.85, hit), (0.68, 0.45, hit))


def boil():
    parts = []
    for _ in range(46):
        length = RNG.uniform(0.03, 0.09)
        x = t(length)
        start = RNG.uniform(260, 900)
        bubble = np.sin(2 * np.pi * (start * x + start * 4 * x ** 2)) * np.exp(-x * 45) * np.minimum(x / 0.004, 1)
        parts.append((RNG.uniform(0, 1.35) ** 1.1, RNG.uniform(0.2, 0.9), bubble))
    fizz = noise(1.6, 3200, 11000) * decay(1.6, 2.2, 0.15)
    return mix(1.7, (0, 0.35, fizz), *parts)


def pin():
    return mix(0.16, (0, 0.9, click(400, 3000, 0.05, 110)), (0.004, 0.7, ring(0.12, [(190, 1, 1), (310, .5, 1.3)], 45)))


def twine():
    x = t(0.34)
    pull = noise(0.34, 900, 5200) * (0.4 + 0.6 * (np.sin(2 * np.pi * 38 * x) > 0)) * np.minimum(x / 0.03, 1) * np.minimum((0.34 - x) / 0.1, 1)
    return mix(0.5, (0, 0.55, pull), (0.3, 0.8, ring(0.18, [(330, 1, 1), (662, .4, 1.5)], 24)))


def card():
    return mix(0.22, (0, 0.8, noise(0.12, 1200, 9000) * decay(0.12, 30, 0.01)), (0.09, 0.6, click(500, 5000, 0.04, 100)))


def syllable(base, vowel, seconds):
    """Som de fala sem palavra: pulso de garganta por três formantes."""
    x = t(seconds)
    f0 = base * (1 + 0.05 * np.sin(2 * np.pi * 5 * x) - 0.12 * x / seconds)
    phase = np.cumsum(f0) / RATE
    source = 2 * (phase % 1) - 1 + RNG.standard_normal(len(x)) * 0.12
    spectrum = np.fft.rfft(source)
    freq = np.fft.rfftfreq(len(x), 1 / RATE)
    shape = sum(g / (1 + ((freq - f) / w) ** 2) for f, w, g in vowel)
    data = np.fft.irfft(spectrum * shape, len(x))
    data *= np.minimum(x / 0.02, 1) * np.minimum((seconds - x) / 0.05, 1)
    return data / np.abs(data).max()


VOWELS = {"a": [(720, 90, 1), (1250, 110, .6), (2600, 160, .25)], "e": [(480, 80, 1), (1850, 120, .5), (2550, 160, .3)],
          "o": [(460, 80, 1), (880, 90, .6), (2500, 170, .15)]}


def talk(which):
    return syllable({"a": 176, "e": 188, "o": 168}[which], VOWELS[which], {"a": 0.15, "e": 0.12, "o": 0.14}[which])


def tape_voice():
    """Voz soterrada no chiado, com o motor da fita oscilando."""
    parts = [(0.25 + i * 0.27 + RNG.uniform(-0.04, 0.04), RNG.uniform(0.35, 1.0),
              syllable(RNG.uniform(78, 96), VOWELS["aeo"[RNG.integers(3)]], RNG.uniform(0.16, 0.3))) for i in range(14)]
    voice = mix(4.6, *parts)
    x = t(4.6)
    warp = np.clip((x + 0.012 * np.sin(2 * np.pi * 0.9 * x) + 0.0016 * np.sin(2 * np.pi * 7.3 * x)) * RATE, 0, len(voice) - 1)
    voice = np.interp(warp, np.arange(len(voice)), voice)
    gap = np.convolve((RNG.random(24) > 0.28).repeat(len(voice) // 24 + 1)[:len(voice)], np.ones(700) / 700, "same")
    return voice * gap * 0.75 + noise(4.6, 500, 7000) * 0.22


SOUNDS = {"camera_shot": camera_shot, "flash_charge": flash_charge, "bag_open": lambda: canvas(True),
          "bag_close": lambda: canvas(False), "vigil_bell": bell, "sample_boil": boil, "board_pin": pin,
          "board_twine": twine, "board_card": card, "talk_1": lambda: talk("a"), "talk_2": lambda: talk("e"),
          "talk_3": lambda: talk("o"), "tape_voice": tape_voice}

manifest_path = AUDIO / "MANIFEST.json"
manifest = [entry for entry in json.loads(manifest_path.read_text()) if pathlib.Path(entry["file"]).stem not in SOUNDS]
for name, build in SOUNDS.items():
    data = build()
    data = (data / np.abs(data).max() * 0.86).astype(np.float32)
    path = AUDIO / "items" / f"{name}.ogg"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", "4", "-fflags", "+bitexact", "-flags:a", "+bitexact", "-map_metadata", "-1", str(path)],
                   input=data.tobytes(), check=True)
    manifest.append({"file": f"items/{name}.ogg", "author": "VAT Hunters contributors", "url": "https://github.com/alexzjss/vat-hunters",
                     "license": "CC0-1.0", "date": datetime.date.today().isoformat(), "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
                     "notes": "Síntese original de tools/build_field_sounds.py."})
manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n")
print(len(SOUNDS), "sons")
