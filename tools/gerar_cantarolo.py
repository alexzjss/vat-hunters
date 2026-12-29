"""Sintetiza o cantarolo da Nora (melodia original, boca fechada).
uso: python3 tools/gerar_cantarolo.py  → game/assets/audio/nora_hum.ogg (precisa de ffmpeg)."""
import math, os, random, struct, subprocess, tempfile, wave

RATE = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "game", "assets", "audio", "nora_hum.ogg")
# (semitons a partir de A3, segundos); None é respiração.
TUNE = [(0, .8), (3, .8), (5, 1.4), (3, .7), (0, 1.3), (None, .6),
        (-2, .8), (0, .8), (3, 1.3), (0, .7), (-4, 1.8), (None, .9)]

random.seed(7)
samples, phase, last = [], 0.0, 220.0
for note, length in TUNE:
    count = int(length * RATE)
    if note is None:
        samples += [0.0] * count
        continue
    target = 220.0 * 2 ** (note / 12)
    for i in range(count):
        t = i / RATE
        # Escorrega da nota anterior e treme um pouco, como quem está com frio.
        freq = target + (last - target) * math.exp(-t * 18)
        freq *= 1 + 0.008 * math.sin(2 * math.pi * 5.2 * t) * min(1.0, t * 2)
        phase += 2 * math.pi * freq / RATE
        tone = math.sin(phase) + 0.32 * math.sin(2 * phase) + 0.09 * math.sin(3 * phase)
        envelope = min(1.0, t / 0.14, (length - t) / 0.22)
        shiver = 1 - 0.12 * (0.5 + 0.5 * math.sin(2 * math.pi * 7.3 * len(samples) / RATE))
        samples.append((tone * 0.3 + random.uniform(-0.012, 0.012)) * max(0.0, envelope) * shiver)
    last = target

with tempfile.TemporaryDirectory() as folder:
    path = os.path.join(folder, "hum.wav")
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 30000)) for s in samples))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path, "-c:a", "libvorbis", "-q:a", "4", OUT], check=True)
print("OK", len(samples) / RATE, "s", os.path.getsize(OUT), "bytes")
