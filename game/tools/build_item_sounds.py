#!/usr/bin/env python3
"""Gera assets/audio/items/*.ogg e os sons de disparo/golpe.

Uso: python3 game/tools/build_item_sounds.py <pasta com os pacotes CC0 extraídos>

A pasta precisa conter, extraídos, os ZIPs de rubberduck no OpenGameArt:
100-CC0-SFX_0, sfx_100_v2, 100-CC0-wood-metal-SFX, water-splash-slime-sfx.
Requer numpy e ffmpeg (libvorbis). Semente fixa: a síntese é reprodutível.
"""
import datetime
import hashlib
import json
import pathlib
import subprocess
import sys

import numpy as np

RATE = 44100
AUDIO = pathlib.Path(__file__).resolve().parent.parent / "assets" / "audio"
SOURCES = pathlib.Path(sys.argv[1])
RNG = np.random.default_rng(1967)
PACK_PAGES = {
    "100-CC0-SFX_0": "https://opengameart.org/content/100-cc0-sfx",
    "sfx_100_v2": "https://opengameart.org/content/100-cc0-sfx-2",
    "100-CC0-wood-metal-SFX": "https://opengameart.org/content/100-cc0-metal-and-wood-sfx",
    "water-splash-slime-sfx": "https://opengameart.org/content/40-cc0-water-splash-slime-sfx",
}
used: set[str] = set()


def rec(path: str, pitch: float = 1.0) -> np.ndarray:
    """Gravação CC0 em mono, sem silêncio inicial, com pico 1."""
    used.add(path.split("/")[0])
    raw = subprocess.run(
        ["ffmpeg", "-v", "error", "-i", str(SOURCES / (path + ".ogg")), "-ac", "1",
         "-ar", str(RATE), "-f", "f32le", "-"], check=True, capture_output=True).stdout
    data = np.frombuffer(raw, np.float32).astype(np.float64)
    loud = np.flatnonzero(np.abs(data) > np.abs(data).max() * 0.02)
    data = data[loud[0]:]
    if pitch != 1.0:
        data = np.interp(np.arange(0, len(data) - 1, pitch), np.arange(len(data)), data)
    return data / np.abs(data).max()


def fit(data: np.ndarray, seconds: float) -> np.ndarray:
    n = int(seconds * RATE)
    return np.pad(data[:n], (0, max(0, n - len(data))))


def t(seconds: float) -> np.ndarray:
    return np.arange(int(seconds * RATE)) / RATE


def noise(seconds: float, low: float = 20.0, high: float = 20000.0) -> np.ndarray:
    """Ruído com banda limitada, pico 1."""
    n = int(seconds * RATE)
    spectrum = np.fft.rfft(RNG.standard_normal(n))
    freq = np.fft.rfftfreq(n, 1 / RATE)
    spectrum *= 1 / (1 + (low / np.maximum(freq, 1)) ** 6) / (1 + (freq / high) ** 6)
    data = np.fft.irfft(spectrum, n)
    return data / np.abs(data).max()


def decay(seconds: float, rate: float, attack: float = 0.002) -> np.ndarray:
    x = t(seconds)
    return np.minimum(x / attack, 1.0) * np.exp(-rate * x)


def swell(data: np.ndarray, attack: float, release: float) -> np.ndarray:
    x = np.arange(len(data)) / RATE
    end = len(data) / RATE
    return data * np.clip(x / attack, 0, 1) * np.clip((end - x) / release, 0, 1)


def tone(seconds: float, start: float, end: float | None = None) -> np.ndarray:
    freq = np.linspace(start, start if end is None else end, int(seconds * RATE))
    return np.sin(2 * np.pi * np.cumsum(freq) / RATE)


def mix(*layers: tuple) -> np.ndarray:
    """Camadas (início em s, ganho, sinal)."""
    size = max(int(at * RATE) + len(data) for at, _, data in layers)
    out = np.zeros(size)
    for at, gain, data in layers:
        i = int(at * RATE)
        out[i:i + len(data)] += gain * data
    return out


def grains(seconds: float, per_second: float, low: float, high: float, length: float = 0.004,
           shape=None) -> np.ndarray:
    """Chuva de micro impactos: sal, cascalho, crepitar."""
    out = np.zeros(int(seconds * RATE) + RATE // 10)
    bank = [noise(length, low, high) * decay(length, 900, 0.0002) for _ in range(12)]
    for _ in range(int(seconds * per_second)):
        at = RNG.random()
        if shape is not None:
            while RNG.random() > shape(at):
                at = RNG.random()
        i = int(at * seconds * RATE)
        grain = bank[RNG.integers(len(bank))]
        out[i:i + len(grain)] += grain * RNG.uniform(0.15, 1.0)
    return out


def forest_echo(data: np.ndarray, wet: float) -> np.ndarray:
    tail = noise(1.5, 90, 2600) * decay(1.5, 3.2, 0.03)
    n = len(data) + len(tail)
    reverb = np.fft.irfft(np.fft.rfft(data, n) * np.fft.rfft(tail, n), n)
    reverb /= np.abs(reverb).max()
    return mix((0, 1.0, data), (0, wet, reverb), (0.21, wet * 0.6, reverb), (0.46, wet * 0.3, reverb))


def seamless(data: np.ndarray, overlap: float = 0.25) -> np.ndarray:
    n = int(overlap * RATE)
    fade = np.linspace(0, 1, n)
    head = data[:n] * np.sqrt(fade) + data[-n:] * np.sqrt(1 - fade)
    return np.concatenate([head, data[n:-n]])


def save(name: str, data: np.ndarray, peak: float = 0.9) -> None:
    data = data / max(np.abs(data).max(), 1e-9) * peak
    path = AUDIO / f"{name}.ogg"
    path.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "1", "-i", "-",
         "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "4", "-fflags", "+bitexact", str(path)],
        input=data.astype(np.float32).tobytes(), check=True)
    built.append(name)


built: list[str] = []
WOOD = "100-CC0-wood-metal-SFX/"
SFX = "100-CC0-SFX_0/"
SFX2 = "sfx_100_v2/sfx100v2_"
WATER = "water-splash-slime-sfx/"

# 1. Espingarda de sal (1B)
boom = mix((0, 1.0, noise(0.5, 30, 5200) * decay(0.5, 13)), (0, 0.95, tone(0.45, 92, 38) * decay(0.45, 9)),
           (0, 0.7, rec(SFX + "shot_01", 0.78)), (0, 0.5, noise(0.05, 1500, 12000) * decay(0.05, 80, 0.0004)))
save("shotgun", forest_echo(np.tanh(boom * 1.8), 0.22), 0.97)
save("items/shotgun_pump", mix((0, 0.8, rec(WOOD + "lock_open_01", 0.8)), (0.16, 1.0, rec(WOOD + "metal_close_01", 1.15))), 0.75)
save("items/shell_drop", mix((0, 1.0, fit(rec(WOOD + "metal_hit_01", 2.1), 0.2) * decay(0.2, 22)),
                             (0.13, 0.5, fit(rec(WOOD + "metal_hit_01", 2.4), 0.125) * decay(0.125, 30))), 0.4)
save("items/shotgun_dry", rec(SFX + "switch_01", 0.85), 0.55)
save("items/salt_sizzle", swell(mix((0, 1.0, noise(0.8, 3500, 14000) * decay(0.8, 4)),
                                    (0, 0.9, grains(0.7, 260, 2000, 12000))), 0.004, 0.2), 0.7)

# 2. Barra de ferro (2B)
swish = noise(0.34, 500, 3200) * np.sin(np.linspace(0, np.pi, int(0.34 * RATE))) ** 3
save("iron", mix((0.09, 1.0, swish), (0.11, 0.35, tone(0.2, 340, 210) * decay(0.2, 14, 0.05))), 0.6)
save("items/iron_wood", mix((0, 1.0, rec(SFX2 + "wood_hit_02")), (0, 0.65, rec(WOOD + "metal_hit_02", 0.9)),
                            (0, 0.25, grains(0.18, 300, 1500, 9000))), 0.85)
ring = sum(tone(1.1, f) * decay(1.1, d) for f, d in [(712, 5), (1187, 7), (1903, 9)])
save("items/iron_spirit", mix((0, 0.35, ring), (0, 1.0, swell(noise(0.9, 200, 2400) * np.linspace(1, 0, int(0.9 * RATE)), 0.02, 0.4)),
                              (0, 0.6, tone(0.9, 420, 80) * decay(0.9, 4, 0.03))), 0.8)

# 3. Leitor EMF (3A)
save("items/geiger", noise(0.012, 900, 7000) * decay(0.012, 420, 0.0003), 0.8)
save("items/emf_static", swell(grains(0.55, 420, 1200, 9000) + np.pad(noise(0.55, 2500, 7000) * 0.12, (0, RATE // 10)), 0.005, 0.15), 0.55)

# 4. Sal (4B)
pour_shape = lambda at: np.sin(np.pi * min(max(at, 0.03), 0.97)) ** 0.6
save("items/salt_pour", swell(mix((0, 1.0, grains(1.3, 2600, 2600, 13000, 0.003, pour_shape)),
                                  (0, 0.12, noise(1.3, 3000, 11000))), 0.08, 0.3), 0.65)

# 5. Gasolina e isqueiro (5B)
glug = mix(*[(0.13 * i + RNG.uniform(0, 0.03), RNG.uniform(0.5, 1.0), rec(WATER + f"bubble_0{1 + i % 3}", RNG.uniform(0.55, 0.8))) for i in range(9)])
stream = rec(WATER + "loop_water_02", 0.9)[: len(glug)]
save("items/gas_pour", swell(mix((0, 0.8, glug), (0, 0.45, stream)), 0.05, 0.25), 0.7)
save("items/lighter_strike", mix((0, 0.9, rec(SFX2 + "switch_02", 1.5)), (0.01, 1.0, grains(0.09, 900, 3000, 14000)),
                                 (0.05, 0.25, noise(0.2, 500, 5000) * decay(0.2, 14, 0.01))), 0.65)
save("items/ignite", swell(mix((0, 1.0, noise(1.6, 40, 900) * decay(1.6, 2.6, 0.22)), (0, 0.8, tone(0.9, 70, 34) * decay(0.9, 4, 0.12)),
                               (0.15, 0.5, grains(1.3, 180, 800, 7000))), 0.02, 0.35), 0.95)

# 6. Sinalizador (6B)
save("items/flare_cap", mix((0, 0.9, rec(SFX + "plop_01", 0.8)), (0.02, 0.5, rec(WOOD + "misc_02"))), 0.55)
save("items/flare_strike", mix((0, 0.8, noise(0.14, 1200, 9000) * swell(np.ones(int(0.14 * RATE)), 0.09, 0.02)),
                               (0.13, 1.0, noise(0.9, 800, 12000) * decay(0.9, 3.0, 0.015))), 0.8)
hiss = noise(3.0, 1800, 11000) * (0.75 + 0.25 * noise(3.0, 4, 18))
save("items/flare_hiss", seamless(mix((0, 0.8, hiss), (0, 0.5, grains(3.0, 90, 900, 8000)[: len(hiss)]))), 0.6)
save("items/flare_bounce", mix((0, 1.0, rec(SFX2 + "wood_hit_01", 1.35)), (0, 0.3, grains(0.12, 250, 1500, 9000))), 0.6)
save("items/flare_sputter", swell(noise(2.4, 700, 9000) * np.clip(noise(2.4, 5, 22) * 2.2, 0, 1) * np.linspace(1, 0.15, int(2.4 * RATE)), 0.01, 0.5), 0.65)

# 7 e 8. Lanternas (7B, 8B)
save("items/flash_click", rec(SFX + "switch_02", 1.25), 0.5)
buzz = np.sign(tone(0.4, 118)) * 0.4 + noise(0.4, 1500, 6000) * 0.6
save("items/flash_buzz", swell(buzz * np.clip(noise(0.4, 10, 45) * 2.5, 0, 1), 0.004, 0.08), 0.35)
save("items/flash_slap", mix((0, 1.0, rec(SFX + "hit_01", 1.1)), (0.02, 0.35, rec(SFX + "spring_01", 1.6)[: RATE // 6])), 0.65)
hum = tone(2.0, 120) * 0.5 + tone(2.0, 240) * 0.25 + tone(2.0, 3400) * 0.04 + noise(2.0, 4000, 9000) * 0.05
save("items/uv_hum", seamless(hum), 0.3)
save("items/uv_crackle", swell(grains(0.9, 130, 2500, 12000, 0.006) + np.pad(tone(0.9, 1760, 2640) * 0.08, (0, RATE // 10)), 0.05, 0.3), 0.55)

# 9. Giz (9B)
for i in range(1, 4):
    length = 0.34 + 0.06 * i
    scratch = noise(length, 1400 + 300 * i, 7800) * np.clip(0.55 + noise(length, 20, 70) * 1.6, 0, 1)
    squeak = tone(length, 2300 + 190 * i, 2050 + 240 * i) * np.clip(noise(length, 3, 11) * 2 - 0.5, 0, 1)
    save(f"items/chalk_{i}", swell(scratch + squeak * 0.22, 0.02, 0.09), 0.55)

# 10. Gravador (10B)
save("items/tape_button", mix((0, 1.0, rec(SFX2 + "switch_01", 0.7)), (0.07, 0.5, rec(SFX + "switch_01", 0.6))), 0.65)
wow = 1 + 0.2 * tone(3.0, 1.7)
save("items/tape_hiss", seamless(noise(3.0, 2500, 9000) * wow * 0.7 + tone(3.0, 55) * 0.2 + np.pad(grains(2.8, 14, 500, 5000), (0, int(3.0 * RATE) - int(2.8 * RATE) - RATE // 10))), 0.35)
save("items/tape_clunk", mix((0, 1.0, rec(SFX2 + "hit_02", 0.9)), (0.01, 0.5, rec(SFX2 + "switch_01", 0.55))), 0.65)

# 11. Sacar, guardar, pegar e reanimar
def cloth(seconds: float) -> np.ndarray:
    return noise(seconds, 300, 3200) * np.sin(np.linspace(0, np.pi, int(seconds * RATE))) ** 2


save("items/draw_metal", mix((0, 0.5, cloth(0.22)), (0.1, 0.6, rec(WOOD + "metal_open_01", 1.5)[: RATE // 4])), 0.45)
save("items/draw_soft", mix((0, 0.8, cloth(0.24)), (0.13, 0.3, rec(SFX + "switch_01", 1.6))), 0.35)
save("items/draw_liquid", mix((0, 0.6, cloth(0.24)), (0.08, 0.7, rec(WATER + "bubble_02", 0.7))), 0.4)
save("items/stow", cloth(0.2), 0.25)
save("items/pickup", mix((0, 0.6, cloth(0.18)), (0.07, 1.0, rec(WOOD + "wood_close_02", 1.3))), 0.55)
beat = tone(0.16, 72, 45) * decay(0.16, 24)
breath = noise(0.7, 350, 2000) * np.sin(np.linspace(0, np.pi, int(0.7 * RATE))) ** 2
save("items/revive", mix((0, 0.9, cloth(0.5)), (0.3, 1.0, beat), (0.55, 0.8, beat), (1.0, 0.45, breath),
                         (1.2, 1.0, beat), (1.45, 0.8, beat)), 0.6)

# Manifesto e créditos de procedência
manifest_path = AUDIO / "MANIFEST.json"
manifest = [e for e in json.loads(manifest_path.read_text()) if e["file"].removesuffix(".ogg") not in built]
packs = ", ".join(PACK_PAGES[p] for p in sorted(used))
for name in built:
    manifest.append({
        "file": f"{name}.ogg",
        "author": "VAT Hunters contributors; rubberduck (gravações-base)",
        "url": "https://github.com/alexzjss/vat-hunters",
        "license": "CC0-1.0",
        "date": datetime.date.today().isoformat(),
        "sha256": hashlib.sha256((AUDIO / f"{name}.ogg").read_bytes()).hexdigest(),
        "notes": f"Gerado por tools/build_item_sounds.py (síntese e/ou edição de CC0: {packs}).",
    })
manifest.sort(key=lambda e: e["file"])
manifest_path.write_text(json.dumps(manifest, indent=2, ensure_ascii=True) + "\n")
print(f"{len(built)} sons gerados")
