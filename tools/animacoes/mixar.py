"""Mixa os sons anotados por game/tools/sound_log.gd: mixar.py <pasta> <saida.wav> [quadro inicial] [quadro final]."""
import sys
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy.signal import resample

RATE, FPS = 44100, 20
AUDIO = Path(__file__).parents[2] / "game/assets/audio"


def load(name: str, pitch: float) -> np.ndarray:
    path = AUDIO / (name[1:] if name.startswith("/") else "ghost/" + name)
    data, rate = sf.read(path.with_suffix(".ogg"), always_2d=True)
    mono = data.mean(1)
    return resample(mono, max(1, int(len(mono) * RATE / rate / pitch)))


folder, out = Path(sys.argv[1]), sys.argv[2]
first = int(sys.argv[3]) if len(sys.argv) > 3 else 0
last = int(sys.argv[4]) if len(sys.argv) > 4 else len(list(folder.glob("*.jpg")))
mix = np.zeros((int((last - first) / FPS * RATE), 2))


def place(sound: np.ndarray, start: int, gain: float, side: float) -> None:
    if start < 0:
        sound, start = sound[-start:], 0
    sound = sound[: max(0, len(mix) - start)] * 10 ** (gain / 20)
    angle = (side * 0.7 + 1) * np.pi / 4
    mix[start:start + len(sound)] += np.stack([sound * np.cos(angle), sound * np.sin(angle)], 1)


lines = [line.split() for line in (folder / "sons.txt").read_text().splitlines()]
hum = None
for frame, name, gain, pitch, side in lines + [[str(last), "hum_off", "0", "1", "0"]]:
    at = int((int(frame) - first) / FPS * RATE)
    if name == "hum_on":
        hum = (at, float(gain))
    elif name == "hum_off":
        if hum:
            length = at - hum[0]
            loop = load("memory", 1.0)
            if length > 0:
                place(np.tile(loop, length // len(loop) + 1)[:length], hum[0], hum[1], 0.0)
            hum = None
    elif int(frame) < last:
        place(load(name, float(pitch)), at, float(gain), float(side))
peak = np.abs(mix).max()
print(folder.name, len(lines), "sons, pico", round(float(peak), 2))
sf.write(out, np.tanh(mix), RATE)
