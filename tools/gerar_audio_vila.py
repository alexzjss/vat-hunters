"""Sons originais do Caso 7, sintetizados aqui (sem fontes externas):
cantiga de caixinha de música, palha roçando e três batidas na madeira.
Uso: python3 tools/gerar_audio_vila.py (precisa de numpy e ffmpeg)."""

import subprocess
import wave
from pathlib import Path

import numpy as np

OUT = Path(__file__).resolve().parent.parent / "game" / "assets" / "audio"
RATE = 44100


def save(name: str, samples: np.ndarray, peak: float) -> None:
    samples = samples / max(1e-9, np.abs(samples).max()) * peak
    temp = OUT / f"{name}.wav"
    with wave.open(str(temp), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((samples * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(temp), "-c:a", "libvorbis", "-q:a", "4",
                    str(OUT / f"{name}.ogg")], check=True)
    temp.unlink()


def note(midi: int, seconds: float) -> np.ndarray:
    t = np.arange(int(seconds * RATE)) / RATE
    base = 440.0 * 2 ** ((midi - 69) / 12)
    # Lâmina de caixinha: fundamental e parciais inarmônicos que morrem cedo.
    tone = sum(amp * np.sin(2 * np.pi * base * ratio * t) * np.exp(-t * decay)
               for ratio, amp, decay in [(1.0, 1.0, 2.6), (2.76, 0.28, 6.0), (5.4, 0.1, 11.0)])
    return tone * np.minimum(1.0, t * 400)


def song() -> np.ndarray:
    # Melodia própria em ré menor, seis versos curtos; o último fica sem resolver.
    verses = [
        [62, 65, 69, 69, 67, 65, 64, 62], [62, 65, 69, 70, 69, 67, 65, 67],
        [69, 72, 74, 72, 70, 69, 67, 69], [65, 67, 69, 65, 64, 62, 61, 64],
        [62, 65, 69, 74, 72, 69, 70, 69], [67, 65, 64, 61, 62, 64, 65, 63],
    ]
    step = 0.42
    out = np.zeros(int((len(verses) * 9 + 4) * step * RATE))
    cursor = 0.0
    rng = np.random.default_rng(7)
    for verse in verses:
        for i, midi in enumerate(verse):
            data = note(midi + 12, 1.6) * (1.0 if i % 4 == 0 else 0.7)
            start = int((cursor + rng.uniform(-0.012, 0.012)) * RATE)
            start = max(0, start)
            out[start:start + len(data)] += data[:len(out) - start]
            cursor += step
        cursor += step
    return out


def straw() -> np.ndarray:
    rng = np.random.default_rng(11)
    out = np.zeros(int(1.6 * RATE))
    for _ in range(420):
        length = int(rng.uniform(0.002, 0.012) * RATE)
        start = int(rng.beta(2.2, 2.6) * (len(out) - length))
        burst = rng.standard_normal(length) * np.exp(-np.linspace(0, 6, length))
        out[start:start + length] += np.diff(burst, prepend=0.0) * rng.uniform(0.2, 1.0)
    return out


def knock() -> np.ndarray:
    rng = np.random.default_rng(3)
    out = np.zeros(int(1.4 * RATE))
    for at, force in [(0.05, 1.0), (0.42, 0.8), (0.74, 0.95)]:
        t = np.arange(int(0.3 * RATE)) / RATE
        body = np.sin(2 * np.pi * 138 * t) * np.exp(-t * 26) + 0.5 * np.sin(2 * np.pi * 310 * t) * np.exp(-t * 40)
        click = rng.standard_normal(len(t)) * np.exp(-t * 300) * 0.6
        start = int(at * RATE)
        out[start:start + len(t)] += (body + click) * force
    return out


if __name__ == "__main__":
    save("cantiga", song(), 0.5)
    save("straw", straw(), 0.6)
    save("knock", knock(), 0.8)
