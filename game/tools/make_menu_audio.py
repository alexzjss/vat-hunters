#!/usr/bin/env python3
"""Sintetiza o áudio original do menu (rádio, motor e estrada). Requer numpy e ffmpeg."""
import subprocess, wave, tempfile, os
import numpy as np

RATE = 32000
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio")
rng = np.random.default_rng(1978)


def save(name, data, peak=0.8):
    data = data / max(1e-9, np.abs(data).max()) * peak
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        path = tmp.name
    with wave.open(path, "wb") as out:
        out.setnchannels(1)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes((data * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-c:a", "libvorbis", "-q:a", "4",
                    os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(path)


def lowpass(x, cutoff):
    spectrum = np.fft.rfft(x)
    freq = np.fft.rfftfreq(len(x), 1 / RATE)
    return np.fft.irfft(spectrum / (1 + (freq / cutoff) ** 4), len(x))


def pluck(freq, seconds, damping=0.996):
    """Corda dedilhada (Karplus-Strong)."""
    n = int(RATE * seconds)
    period = int(RATE / freq)
    buf = lowpass(rng.uniform(-1, 1, period * 8), 3500)[:period]
    out = np.empty(n)
    for i in range(n):
        j = i % period
        out[i] = buf[j]
        buf[j] = damping * 0.5 * (buf[j] + buf[(j + 1) % period])
    return out


def note(midi):
    return 440.0 * 2 ** ((midi - 69) / 12)


def music():
    """Tema próprio em mi menor, 76 bpm, oito compassos que emendam em laço."""
    beat = 60 / 76
    chords = [[40, 52, 55, 59], [43, 50, 55, 59], [38, 50, 54, 57], [45, 52, 57, 60],
              [40, 52, 59, 64], [36, 52, 55, 60], [38, 50, 57, 62], [35, 51, 54, 59]]
    total = int(RATE * beat * 4 * len(chords))
    mix = np.zeros(total)

    def add(at, sound, gain):
        start = int(at * RATE)
        idx = (start + np.arange(len(sound))) % total
        np.add.at(mix, idx, sound * gain)

    pattern = [1, 2, 3, 2, 1, 3, 2, 3]
    for bar, chord in enumerate(chords):
        t0 = bar * beat * 4
        for step, degree in enumerate(pattern):
            add(t0 + step * beat / 2, pluck(note(chord[degree]), 1.6), 0.45 if step % 2 == 0 else 0.3)
        for half in (0, 2):
            add(t0 + half * beat, pluck(note(chord[0]), 1.5, 0.998), 0.6)
        for b in range(4):
            brush = lowpass(rng.uniform(-1, 1, int(RATE * 0.14)), 5000)
            add(t0 + b * beat, brush * np.exp(-np.linspace(0, 7, len(brush))), 0.3 if b % 2 else 0.08)
    for bar, midi in enumerate([71, 74, 69, 72, 76, 67, 69, 66]):
        t = np.linspace(0, beat * 3, int(RATE * beat * 3), False)
        env = np.minimum(1, t / 0.5) * np.exp(-t * 0.6)
        tone = np.sin(2 * np.pi * note(midi) * t + 0.6 * np.sin(2 * np.pi * 5 * t) * np.minimum(1, t))
        add(bar * beat * 4 + beat, tone * env, 0.16)
    # Voz de rádio de carro: banda estreita, chiado e leve saturação.
    mix = lowpass(mix, 3800)
    mix -= lowpass(mix, 160)
    hiss = lowpass(rng.uniform(-1, 1, total), 6000) * 0.02
    crackle = np.where(rng.random(total) > 0.9997, rng.uniform(-0.4, 0.4, total), 0)
    return np.tanh(mix * 0.9) + hiss + crackle


def theme():
    """Trilha sombria sob o rádio: mesmos acordes e compasso, então os dois andam juntos."""
    beat = 60 / 76
    roots = [40, 43, 38, 45, 40, 36, 38, 35]
    thirds = [55, 59, 54, 60, 59, 55, 57, 54]
    total = int(RATE * beat * 4 * len(roots))
    mix = np.zeros(total)

    def pad(at, midi, seconds, gain, attack):
        t = np.arange(int(seconds * RATE)) / RATE
        env = np.minimum(1, t / attack) * np.minimum(1, (seconds - t) / attack)
        f = note(midi)
        # Três vozes levemente desafinadas fazem um naipe.
        tone = sum(np.sin(2 * np.pi * f * d * t) + 0.3 * np.sin(4 * np.pi * f * d * t + 1.0)
                   for d in (0.996, 1.0, 1.0045))
        idx = (int(at * RATE) + np.arange(len(t))) % total
        np.add.at(mix, idx, tone * env * gain)

    for bar, root in enumerate(roots):
        t0 = bar * beat * 4
        pad(t0, root - 12, beat * 4.8, 0.22, 0.9)
        pad(t0, root, beat * 4.8, 0.12, 1.2)
        pad(t0 + beat, thirds[bar], beat * 3.6, 0.07, 1.4)
    # Um sino distante a cada dois compassos.
    for bar, midi in [(1, 71), (3, 69), (5, 67), (7, 66)]:
        t = np.arange(int(3.5 * RATE)) / RATE
        bell = (np.sin(2 * np.pi * note(midi) * t) + 0.4 * np.sin(2 * np.pi * note(midi) * 2.76 * t)) * np.exp(-t * 1.6)
        for echo, gain in ((0.0, 0.1), (0.42, 0.05), (0.84, 0.025)):
            idx = (int((bar * beat * 4 + 2 * beat + echo) * RATE) + np.arange(len(t))) % total
            np.add.at(mix, idx, bell * gain)
    return lowpass(mix, 2200)


def engine():
    """V8 em cruzeiro: explosões graves, pneus e vento; laço de seis segundos."""
    seconds = 6
    n = RATE * seconds
    t = np.arange(n) / RATE
    wobble = 1 + 0.01 * np.sin(2 * np.pi * t / 3)
    base = 58.0
    out = sum(a * np.sin(2 * np.pi * base * k * t + p) for k, a, p in
              [(1, 1.0, 0.0), (2, 0.55, 1.1), (0.5, 0.5, 0.3), (3, 0.22, 2.0), (4, 0.12, 0.7)])
    out *= wobble * (0.8 + 0.2 * np.sin(2 * np.pi * 14.5 * t))
    tyres = lowpass(rng.uniform(-1, 1, n), 420) * 3.0
    wind = lowpass(rng.uniform(-1, 1, n), 1500) * (0.5 + 0.2 * np.sin(2 * np.pi * t / 2))
    return np.tanh(out * 0.8) + tyres * 0.5 + wind * 0.35


if __name__ == "__main__":
    save("menu_radio", music(), 0.7)
    save("menu_theme", theme(), 0.6)
    save("menu_engine", engine(), 0.6)
