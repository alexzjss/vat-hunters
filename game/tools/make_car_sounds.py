"""Sons da partida no menu, sintetizados (arte do projeto, CC0-1.0)."""
import math, random, struct, subprocess, wave
from pathlib import Path

RATE = 22050
OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"


def noise(seconds, low, decay, seed, gain=1.0, attack=0.002):
    """Ruído filtrado (passa-baixa) com queda exponencial."""
    rng = random.Random(seed)
    out, last = [], 0.0
    a = 1.0 - math.exp(-2 * math.pi * low / RATE)
    for i in range(int(seconds * RATE)):
        t = i / RATE
        last += a * (rng.uniform(-1, 1) - last)
        out.append(last * gain * min(t / attack, 1.0) * math.exp(-t * decay))
    return out


def tone(seconds, freq, decay, gain=1.0):
    return [math.sin(2 * math.pi * freq * i / RATE) * gain * math.exp(-i / RATE * decay)
            for i in range(int(seconds * RATE))]


def mix(*parts, total=None):
    """Soma partes dadas como (começo em segundos, amostras)."""
    size = max(int(at * RATE) + len(s) for at, s in parts)
    out = [0.0] * max(size, int((total or 0) * RATE))
    for at, samples in parts:
        base = int(at * RATE)
        for i, v in enumerate(samples):
            out[base + i] += v
    return out


def save(name, samples, peak=0.8):
    top = max(abs(v) for v in samples) or 1.0
    with wave.open(str(OUT / f"car_{name}.wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(RATE)
        f.writeframes(b"".join(struct.pack("<h", int(v / top * peak * 32767)) for v in samples))
    # O jogo só lê Ogg Vorbis.
    wav = OUT / f"car_{name}.wav"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "4", str(wav.with_suffix(".ogg"))], check=True)
    wav.unlink()


save("latch", mix((0.0, noise(0.05, 5000, 90, 1)), (0.0, tone(0.08, 1800, 60, 0.25)), (0.07, noise(0.09, 2500, 45, 2, 1.4))))
save("slam", mix((0.0, tone(0.45, 72, 11, 0.9)), (0.0, noise(0.3, 700, 16, 3, 2.6)), (0.01, noise(0.08, 4000, 60, 4, 0.8)),
                 (0.06, tone(0.25, 410, 22, 0.12))), 0.95)
save("key", mix((0.0, noise(0.04, 6000, 110, 5)), (0.05, noise(0.03, 6000, 130, 6, 0.6)), (0.12, noise(0.05, 4000, 90, 7)),
                (0.12, tone(0.1, 2600, 50, 0.2))))
# Motor de arranque: batidas rápidas que aceleram até o motor pegar.
crank = []
at = 0.0
for i in range(11):
    crank.append((at, mix((0.0, noise(0.09, 900, 30, 10 + i, 2.0)), (0.0, tone(0.09, 95 + i * 3, 25, 0.7)))))
    at += 0.085 - i * 0.002
save("starter", mix(*crank, (at, noise(0.6, 450, 4, 30, 3.0, 0.03)), (at, tone(0.6, 55, 4, 0.8))), 0.9)
rng = random.Random(40)
stones = [(0.0, noise(1.4, 1800, 2.2, 41, 0.9, 0.08))]
for i in range(160):
    when = rng.random() ** 1.6 * 1.2
    stones.append((when, noise(0.02, rng.uniform(2000, 7000), 220, 50 + i, rng.uniform(0.4, 1.6) * (1.0 - when / 1.4))))
save("gravel", mix(*stones), 0.85)
save("seat", mix((0.0, noise(0.35, 320, 9, 60, 2.2, 0.06)), (0.03, tone(0.2, 120, 18, 0.2))), 0.6)
