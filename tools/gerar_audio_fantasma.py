"""Sons originais do fantasma, sintetizados aqui (sem fontes externas): respiração de
cada humor, grito, aviso, agarrão, passos, batidas, portas, vento e a lembrança.
Uso: python tools/gerar_audio_fantasma.py (precisa de numpy, scipy e ffmpeg)."""

import subprocess
import wave
from pathlib import Path

import numpy as np
from scipy.signal import butter, fftconvolve, lfilter, sosfilt

OUT = Path(__file__).resolve().parent.parent / "game" / "assets" / "audio" / "ghost"
RATE = 44100
rng = np.random.default_rng(1978)


def t(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def noise(seconds):
    return rng.standard_normal(int(seconds * RATE))


def band(x, low, high, order=2):
    return sosfilt(butter(order, [low, high], "band", fs=RATE, output="sos"), x)


def under(x, cut, order=2):
    return sosfilt(butter(order, cut, "low", fs=RATE, output="sos"), x)


def over(x, cut, order=2):
    return sosfilt(butter(order, cut, "high", fs=RATE, output="sos"), x)


def curve(seconds, *points):
    """Envelope por pontos (tempo, valor)."""
    xs, ys = zip(*points)
    return np.interp(t(seconds), xs, ys)


def drift(seconds, rate, depth):
    """Oscilação lenta e irregular, em torno de 1."""
    knots = max(4, int(seconds * rate) + 3)
    return 1 + depth * np.interp(t(seconds), np.linspace(0, seconds, knots), rng.uniform(-1, 1, knots))


def formant(x, freq, width):
    r = np.exp(-np.pi * width / RATE)
    a = [1, -2 * r * np.cos(2 * np.pi * freq / RATE), r * r]
    return lfilter([1 - r], a, x)


def throat(x, shape):
    """Boca e garganta: soma de ressonâncias (freq, largura, ganho)."""
    x = lfilter([1, -0.94], [1], x)
    # Cada ressonância com a mesma força antes do ganho: sem isto o ar some e fica abafado.
    parts = [(g, formant(x, f, w)) for f, w, g in shape]
    return sum(g * y / max(1e-9, y.std()) for g, y in parts)


OPEN = [(620, 130, 1.0), (1080, 160, 0.7), (2500, 260, 0.35), (3400, 350, 0.2)]
SHUT = [(310, 90, 1.0), (820, 130, 0.45), (2250, 240, 0.18)]


def glottis(pitch, rough=0.0):
    """Pregas vocais: pulsos com jitter. "pitch" é um vetor em Hz."""
    if rough:
        n = len(pitch)
        wobble = under(rng.standard_normal(n), 60)
        pitch = pitch * (1 + rough * wobble / np.abs(wobble).max())
    phase = np.cumsum(pitch / RATE) % 1.0
    return np.where(phase < 0.6, phase / 0.6, 0) ** 2 - 0.2


def room(x, seconds=0.5, wet=0.2, dark=2600):
    tail = under(noise(seconds), dark) * np.exp(-t(seconds) * 6 / seconds)
    tail /= np.sqrt((tail ** 2).sum())
    out = np.concatenate([x, np.zeros(len(tail))])
    echo = fftconvolve(x, tail)
    out[: len(echo)] += wet * echo[: len(out)]
    return out


def mix(length, *parts):
    out = np.zeros(int(length * RATE))
    for at, x, gain in parts:
        i = int(at * RATE)
        n = min(len(x), len(out) - i)
        out[i:i + n] += x[:n] * gain
    return out


def unit(x):
    return x / max(1e-9, np.abs(x).max())


def save(name, x, peak, loop=False):
    if loop:
        # Emenda: o fim se funde com o começo.
        k = int(0.6 * RATE)
        fade = np.linspace(0, 1, k)
        x = np.concatenate([x[:k] * fade + x[-k:] * (1 - fade), x[k:-k]])
    else:
        k = int(0.006 * RATE)
        x = x.copy()
        x[-k:] *= np.linspace(1, 0, k)
    x = unit(x) * peak
    OUT.mkdir(parents=True, exist_ok=True)
    temp = OUT / (name + ".wav")
    with wave.open(str(temp), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((x * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(temp), "-c:a", "libvorbis", "-q:a", "4",
                    str(OUT / (name + ".ogg"))], check=True)
    temp.unlink()


def breath(seconds, shape, wet=0.0, voice=0.0, pitch=70, rattle=0.0):
    """Um sopro: ruído na garganta, com catarro e um resto de voz."""
    air = band(noise(seconds), 250, 6000) * drift(seconds, 9, 0.35)
    if rattle:
        crack = (rng.random(len(air)) < 0.004) * rng.uniform(0.4, 1, len(air))
        air = air + rattle * 26 * under(crack, 1800)
    body = throat(air, shape) + 0.35 * unit(band(noise(seconds), 1500, 6500)) * 3
    if voice:
        body = unit(body) + voice * unit(throat(glottis(np.full(len(air), pitch) * drift(seconds, 5, 0.12), 0.3), shape))
    return unit(body)


def breaths():
    # Curioso: puxa o ar devagar e segura.
    save("breath_curious", room(mix(3.4,
        (0.0, breath(1.5, SHUT) * curve(1.5, (0, 0), (1.1, 1), (1.5, 0.1)), 0.8),
        (2.3, breath(0.9, SHUT, voice=0.25, pitch=62) * curve(0.9, (0, 0), (0.1, 0.7), (0.9, 0)), 0.45))), 0.42)
    # Irritado: pelo nariz, curto, com os dentes.
    save("breath_irritated", room(mix(2.6,
        (0.0, breath(0.6, SHUT, rattle=0.5) * curve(0.6, (0, 0), (0.45, 1), (0.6, 0)), 0.8),
        (0.75, breath(0.8, SHUT, voice=0.8, pitch=58, rattle=0.8) * curve(0.8, (0, 0), (0.06, 1), (0.8, 0)), 1.0),
        (1.7, teeth(0.7), 0.35))), 0.55)
    # Furioso: rosnado grave que não acaba.
    n = 2.8
    growl = throat(glottis(curve(n, (0, 46), (1.2, 64), (n, 40)) * drift(n, 14, 0.18), 0.6), OPEN)
    save("breath_furious", room(unit(growl) * curve(n, (0, 0), (0.25, 1), (2.0, 0.8), (n, 0))
        + 0.4 * breath(n, OPEN, rattle=1.0) * curve(n, (0, 0), (0.4, 1), (n, 0)), 0.6, 0.3), 0.7)
    # Com medo: três fungadas e um gemido fino.
    whine = throat(glottis(curve(1.3, (0, 210), (0.5, 250), (1.3, 170)) * drift(1.3, 12, 0.06), 0.1), SHUT)
    save("breath_afraid", room(mix(3.2,
        *[(at, breath(0.28, SHUT) * curve(0.28, (0, 0), (0.2, 1), (0.28, 0)), 0.6) for at in (0.0, 0.42, 0.8)],
        (1.5, unit(whine) * curve(1.3, (0, 0), (0.3, 1), (1.3, 0)), 0.5))), 0.42)


def teeth(seconds):
    """Dentes batendo."""
    out = np.zeros(int(seconds * RATE))
    at = 0.0
    while at < seconds - 0.03:
        tick = band(noise(0.02), 1400, 5200) * np.exp(-t(0.02) * 260)
        i = int(at * RATE)
        out[i:i + len(tick)] += tick * rng.uniform(0.5, 1)
        at += rng.uniform(0.055, 0.12)
    return unit(out)


def cries():
    # Grito: puxa o ar e solta tudo; duas vozes que não combinam.
    n = 2.5
    high = glottis(curve(n, (0, 240), (0.12, 520), (0.9, 470), (n, 190)) * drift(n, 18, 0.09), 0.45)
    low = glottis(curve(n, (0, 90), (0.2, 128), (n, 66)) * drift(n, 11, 0.12), 0.7)
    shout = unit(throat(high, OPEN)) + 0.8 * unit(throat(low, OPEN)) + 0.55 * breath(n, OPEN, rattle=0.7)
    shout = np.tanh(2.2 * unit(shout)) * curve(n, (0, 0), (0.05, 1), (1.3, 0.85), (n, 0))
    save("scream", room(mix(3.7,
        (0.0, breath(0.95, SHUT, rattle=0.3) * curve(0.95, (0, 0), (0.85, 1), (0.95, 0)), 0.4), (0.95, shout, 1.0)), 1.1, 0.4), 0.95)
    # Aviso do golpe: ar puxado que sobe, e nada mais. Dura 2 s; toca-se mais rápido nos outros atos.
    n = 2.0
    air = band(noise(n), 300, 7000)
    rise = sum(formant(air, f, 220) * np.exp(-((t(n) / n - c) / 0.33) ** 2) for f, c in ((420, 0.1), (900, 0.45), (1900, 0.8), (3300, 1.0)))
    save("warn", unit(rise) * curve(n, (0, 0.05), (1.8, 1), (1.97, 1), (2.0, 0)), 0.75)
    # Golpe: pano e ar.
    n = 0.42
    save("swing", band(noise(n), 180, 2600) * curve(n, (0, 0), (0.12, 1), (0.42, 0)) ** 1.6, 0.7)
    # Agarrão: pancada, pano, e a respiração dele ao pé do ouvido.
    hit = under(noise(0.25), 160) * np.exp(-t(0.25) * 22)
    cloth = band(noise(0.5), 500, 4200) * np.exp(-t(0.5) * 9) * drift(0.5, 40, 0.6)
    save("grab", mix(2.6, (0.0, unit(hit), 1.0), (0.02, unit(cloth), 0.45),
        (0.5, breath(1.0, OPEN, voice=0.7, pitch=52, rattle=0.8) * curve(1.0, (0, 0), (0.3, 1), (1.0, 0)), 0.55),
        (1.6, breath(0.9, SHUT, voice=0.3, pitch=48) * curve(0.9, (0, 0), (0.7, 1), (0.9, 0)), 0.5)), 0.85)
    # Dor: sal chia, ferro soa.
    n = 1.5
    yelp = unit(throat(glottis(curve(n, (0, 330), (0.1, 410), (n, 120)) * drift(n, 16, 0.1), 0.5), OPEN)) * curve(n, (0, 0), (0.03, 1), (n, 0)) ** 1.4
    fizz = over(noise(n), 4200) * np.exp(-t(n) * 2.4) * drift(n, 60, 0.7)
    save("hurt_salt", room(yelp + 0.4 * unit(fizz), 0.5, 0.25), 0.8)
    ring = sum(np.sin(2 * np.pi * f * t(n)) * np.exp(-t(n) * d) for f, d in ((523, 7), (1371, 9), (2630, 13), (4120, 18)))
    save("hurt_iron", room(yelp * 0.9 + 0.35 * unit(ring), 0.5, 0.25), 0.8)
    # Fim: solta o ar que segurava há anos.
    n = 5.0
    last = breath(n, SHUT, voice=0.22, pitch=88) * curve(n, (0, 0), (0.7, 1), (n, 0)) ** 1.3
    chord = sum(np.sin(2 * np.pi * f * t(n) * (1 + 0.0006 * np.sin(2 * np.pi * 0.4 * t(n)))) for f in (110, 164.8, 220, 277.2))
    save("release", room(last + 0.3 * unit(chord) * curve(n, (0, 0), (2.2, 1), (n, 0)), 1.6, 0.5), 0.6)


def wood(freq, seconds=0.35, decay=26):
    modes = sum(g * np.sin(2 * np.pi * freq * k * t(seconds)) * np.exp(-t(seconds) * decay * (0.7 + 0.5 * k))
                for k, g in ((1, 1), (1.62, 0.6), (2.41, 0.4), (3.3, 0.2)))
    return unit(modes + 0.5 * under(noise(seconds), 900) * np.exp(-t(seconds) * decay * 2.4))


def things():
    for i, (freq, drag) in enumerate(((62, 0.0), (56, 0.35), (66, 0.0)), 1):
        # Bota pesada em tábua; a segunda se arrasta.
        thud = under(noise(0.3), 210) * np.exp(-t(0.3) * 24)
        heel = wood(freq * 2.6, 0.25, 40)
        scrape = band(noise(0.38), 500, 2600) * curve(0.38, (0, 0), (0.15, 1), (0.38, 0)) * drift(0.38, 50, 0.6)
        save("step_%d" % i, mix(0.75, (0.0, unit(scrape), 0.5 * drag), (0.3 if drag else 0.0, unit(thud), 1.0), (0.31 if drag else 0.01, heel, 0.5)), 0.7)
    save("knock", room(wood(142), 0.35, 0.25), 0.85)
    save("hand", mix(0.8, (0.0, unit(under(noise(0.2), 420) * np.exp(-t(0.2) * 30)), 1.0),
        (0.14, unit(band(noise(0.6), 900, 4200) * drift(0.6, 30, 0.8) * curve(0.6, (0, 0.6), (0.6, 0))), 0.25)), 0.6)
    save("body", room(mix(1.5, (0.0, wood(96, 0.4, 20), 1.0), (0.55, wood(90, 0.4, 20), 0.7)), 0.8, 0.45, 1200), 0.7)
    save("slam", room(mix(1.0, (0.0, unit(under(noise(0.5), 260) * np.exp(-t(0.5) * 15)), 1.0), (0.0, wood(118, 0.5, 16), 0.8),
        (0.06, unit(band(noise(0.4), 1200, 5000) * np.exp(-t(0.4) * 20)), 0.3)), 0.9, 0.35), 0.95)
    n = 1.7
    stick = under(noise(n), 30)
    stick = np.clip(stick / np.abs(stick).max() * 3, 0, 1)
    save("drag", unit(throat(band(noise(n), 120, 1800) * stick, [(190, 60, 1), (410, 90, 0.7), (980, 160, 0.4)])) * curve(n, (0, 0), (0.2, 1), (1.4, 0.8), (n, 0)), 0.7)
    n = 2.8
    gale = band(noise(n), 90, 1400)
    howl = sum(formant(gale, f, 40) for f in (310, 470, 760))
    save("gust", (unit(gale) * 0.7 + unit(howl)) * curve(n, (0, 0), (0.25, 1), (1.4, 0.6), (n, 0)) * drift(n, 3, 0.3), 0.85)
    # Filamento falhando: avisa o apagão da lanterna.
    n = 1.2
    hum = np.sign(np.sin(2 * np.pi * 118 * t(n))) * (drift(n, 26, 1.0) > 0.9)
    ticks = band((rng.random(int(n * RATE)) < 0.0012) * 1.0, 2000, 9000)
    save("bulb", unit(under(hum, 2400)) * 0.35 * curve(n, (0, 0.3), (n, 1)) + unit(ticks) * curve(n, (0, 0.4), (n, 1)), 0.45)


def memory():
    """A lembrança: sala vazia, um zumbido abafado e algo respirando do outro lado."""
    n = 18.6
    air = under(noise(n), 240) * drift(n, 0.5, 0.4)
    drone = sum(np.sin(2 * np.pi * f * t(n) + 0.8 * np.sin(2 * np.pi * r * t(n))) for f, r in ((55, 0.07), (58.3, 0.11), (82.4, 0.05)))
    far = band(noise(n), 300, 900) * np.clip(np.sin(2 * np.pi * t(n) / 6.0), 0, 1) ** 2
    save("memory", unit(air) * 0.8 + unit(drone) * 0.45 + unit(far) * 0.16, 0.5, loop=True)


breaths()
cries()
things()
memory()
print(len(list(OUT.glob("*.ogg"))), "sons em", OUT)
