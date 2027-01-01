"""Sons originais do Hospital São Lázaro, sintetizados aqui (sem fontes externas): água, canos, a
criança no corpo grande, as iscas, a última rodada e o ar de cada andar.
Usa as ferramentas dos outros gerar_audio_*.py sem refazer os sons deles.
Uso: python tools/gerar_audio_hospital.py [vozes] (precisa de numpy, scipy e ffmpeg)."""

import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
source = (HERE / "gerar_audio_fantasma.py").read_text(encoding="utf-8")
exec(compile(source[:source.rindex("\nbreaths()\n")], "ferramentas", "exec"))
farm = (HERE / "gerar_audio_fazenda.py").read_text(encoding="utf-8")
exec(compile(farm[farm.index("def stick_slip"):farm.index("def house")], "madeira", "exec"))
mine = (HERE / "gerar_audio_mina.py").read_text(encoding="utf-8")
exec(compile(mine[mine.index("def grains"):mine.index("def rock")], "graos", "exec"))
OUT = HERE.parent / "game" / "assets" / "audio" / "hospital"
rng = np.random.default_rng(1997)


# --- água ---

def drops(seconds, count, low=500, high=1700, size=(0.03, 0.12), shape=None):
    """Bolhas de ar: cada gota é um assobio curto que sobe."""
    out = np.zeros(int(seconds * RATE))
    for at in rng.uniform(0, max(0.01, seconds - 0.15), count):
        s = rng.uniform(*size)
        f = rng.uniform(low, high)
        x = np.sin(2 * np.pi * (f + f * 1.6 * t(s)) * t(s)) * np.exp(-t(s) * rng.uniform(25, 60)) * np.minimum(1, t(s) * 900)
        gain = rng.uniform(0.2, 1) * (1 if shape is None else np.interp(at, *shape))
        i = int(at * RATE)
        k = min(len(x), len(out) - i)
        out[i:i + k] += x[:k] * gain
    return out


def wash(seconds, low, high, *points):
    return unit(band(noise(seconds), low, high) * drift(seconds, 16, 0.5)) * curve(seconds, *points)


def water():
    for i in range(4):
        n = 0.9
        swirl = wash(n, 250, 2600, (0, 0), (0.1, 1), (0.35, 0.45), (n, 0))
        push = unit(under(noise(n), 210)) * curve(n, (0, 0), (0.08, 1), (0.4, 0.2), (n, 0))
        save(f"wade_{i + 1}", room(mix(n, (0, swirl, 0.5), (0, push, 0.55), (0.1, unit(drops(0.7, 26, 420, 1500)), 0.35)), 0.9, 0.3, 2600), 0.6)
    for i in range(3):
        n = 1.1
        slap = unit(band(noise(0.25), 300, 5200)) * np.exp(-t(0.25) * 22)
        save(f"run_{i + 1}", room(mix(n, (0, slap, 0.9), (0.02, wash(n, 400, 5000, (0, 1), (0.3, 0.5), (n, 0)), 0.5), (0.05, unit(drops(0.9, 60, 600, 2600)), 0.5),
            (0, unit(under(noise(0.4), 170)) * np.exp(-t(0.4) * 14), 0.7)), 1.0, 0.35, 3000), 0.85)
    for i in range(2):
        n = 2.2
        body = unit(under(noise(0.8), 190)) * np.exp(-t(0.8) * 7)
        crown = wash(n, 350, 6000, (0, 0), (0.05, 1), (0.4, 0.55), (1.1, 0.12), (n, 0))
        save(f"splash_{i + 1}", room(mix(n, (0, body, 1.0), (0, crown, 0.75), (0.25, unit(drops(1.8, 110, 500, 2600, shape=([0, 0.4, 1.8], [1, 0.8, 0.1]))), 0.5)), 1.4, 0.4, 2800), 0.95)
    for i in range(2):
        n = 2.0
        big = unit(drops(n, 15, 150, 420, (0.06, 0.15)))
        save(f"bubbles_{i + 1}", room(mix(n, (0, big, 1.0), (0.1, unit(drops(1.7, 26, 380, 900, (0.03, 0.07))), 0.35)), 0.8, 0.35, 1400), 0.8)
    for i in range(3):
        n = 0.32
        slap = unit(under(noise(n), 900)) * np.exp(-t(n) * 30)
        save(f"barefoot_{i + 1}", room(mix(n, (0, slap, 1), (0.01, unit(band(noise(0.1), 1500, 6000)) * np.exp(-t(0.1) * 60), 0.25), (0.06, unit(drops(0.22, 4, 900, 2400)), 0.2)), 0.7, 0.3, 2200), 0.75)
    n = 21.6
    lap = unit(band(noise(n), 180, 1300)) * np.clip(drift(n, 0.9, 0.95), 0.03, 2) ** 2
    far = unit(drops(n, 30, 500, 1900, (0.05, 0.16)))
    deep = unit(under(noise(n), 85)) * drift(n, 0.3, 0.4)
    save("under_air", room(0.8 * deep + 0.28 * lap + 0.3 * far, 2.6, 0.55, 1500)[: int(n * RATE)], 0.5, loop=True)
    n = 19.6
    drip = np.zeros(int(n * RATE))
    for at in np.sort(rng.uniform(0.2, n - 1, 11)):
        x = drops(0.3, 1, 800, 1500, (0.1, 0.16))
        i = int(at * RATE)
        drip[i:i + len(x)] += x
    save("ground_air", room(unit(under(noise(n), 110)) * 0.55 * drift(n, 0.3, 0.4) + 0.5 * unit(drip) + 0.1 * unit(formant(noise(n), 210, 20)), 2.0, 0.5, 2400)[: int(n * RATE)], 0.45, loop=True)
    n = 20.6
    # Em cima: gente dormindo perto, prédio velho, chuva nenhuma.
    sleep = sum(unit(throat(noise(n), SHUT)) * np.clip(np.sin(2 * np.pi * t(n) / p + a), 0, 1) ** 2 * g for p, a, g in [(3.9, 0, 0.35), (4.6, 2, 0.25), (3.3, 4, 0.18)])
    save("shelter_air", room(unit(under(noise(n), 130)) * 0.7 * drift(n, 0.4, 0.3) + 0.3 * sleep, 0.9, 0.3, 1500)[: int(n * RATE)], 0.42, loop=True)


# --- canos ---

def pipe(freq, seconds=2.4, hard=1.0):
    """Cano d'água batido: parciais de barra, com o resto de água dentro."""
    out = np.zeros(int(seconds * RATE))
    for k, (ratio, gain, fall) in enumerate([(1, 1.0, 3.2), (2.76, 0.62, 5), (5.4, 0.36, 8), (8.93, 0.2, 12), (13.3, 0.1, 18)]):
        out += gain * np.sin(2 * np.pi * freq * ratio * t(seconds) * (1 + 0.0006 * k) + k) * np.exp(-t(seconds) * fall)
    click = unit(band(noise(0.03), 900, 7000)) * np.exp(-t(0.03) * 130)
    return unit(out) + hard * 0.5 * np.pad(click, (0, len(out) - len(click)))


def pipes():
    # Dez notas: o número cresce, e o salto do quatro para o nove se percebe.
    for i in range(10):
        f = 128 * 2 ** (i * 1.35 / 12)
        save(f"beat_{i + 1}", room(pipe(f), 2.8, 0.55, 1900), 0.9)
    for i, f in enumerate([150, 171, 196]):
        save(f"knock_{i + 1}", room(pipe(f, 1.6, 1.3), 2.0, 0.5, 2200), 0.85)
    n = 4.6
    blows = [(at, pipe(f, 2.4, 2.0), g) for at, f, g in [(0, 92, 1), (0.05, 121, 0.7)]]
    rattle = unit(formant(stick_slip(1.8, 42, 12, 0.5), 620, 60) + formant(stick_slip(1.8, 42, 12, 0.5), 1750, 110)) * np.exp(-t(1.8) * 1.8)
    save("angry", room(np.tanh(1.6 * mix(n, *blows, (0.03, unit(under(noise(0.7), 130)) * np.exp(-t(0.7) * 9), 1.0), (0.1, rattle, 0.4))), 3.0, 0.5, 1700), 1.0)
    for i in range(2):
        n = 1.1
        dull = unit(under(noise(0.3), 320)) * np.exp(-t(0.3) * 26)
        ring = np.sin(2 * np.pi * (186 + 14 * i) * t(n)) * np.exp(-t(n) * 11)
        save(f"tub_beat_{i + 1}", room(mix(n, (0, dull, 1), (0, ring, 0.5), (0.08, unit(drops(0.6, 5, 300, 700)), 0.18)), 1.0, 0.4, 1200), 0.85)
    for i in range(3):
        n = 0.8
        save(f"body_{i + 1}", room(mix(n, (0, pipe(138 + 9 * i, n, 0.4), 0.7), (0, unit(under(noise(0.2), 300)) * np.exp(-t(0.2) * 32), 0.8)), 1.6, 0.45, 1300), 0.85)


# --- ele ---

def spoken(seconds, pitch, path, air=0.3, rough=0.03):
    """Voz com a boca que se mexe: path é [(instante, F1, F2)]."""
    source = glottis(pitch * drift(seconds, 12, 0.02), rough) + air * 0.14 * noise(seconds)
    source = lfilter([1, -0.94], [1], source)
    out = np.zeros_like(source)
    size = 1024
    window = np.hanning(size)
    when, one, two = (np.array(v, float) for v in zip(*path))
    for i in range(0, len(source) - size, size // 2):
        at = (i + size / 2) / RATE
        lead = source[max(0, i - size):i + size]
        piece = np.zeros(size)
        for f, w, g in ((np.interp(at, when, one), 90, 1.0), (np.interp(at, when, two), 130, 0.7), (3300, 260, 0.3), (4300, 320, 0.14)):
            x = formant(lead, f, w)[-size:]
            piece += g * x / max(1e-9, formant(source[:RATE // 4], f, w).std())
        out[i:i + size] += piece * window
    return unit(out)


def chest(seconds, pitch, gain=1.0):
    """O corpo por baixo da voz: grande e molhado."""
    low = throat(glottis(np.full(int(seconds * RATE), pitch) * drift(seconds, 7, 0.1), 0.35), [(190, 70, 1), (430, 110, 0.5)])
    wet = unit(drops(seconds, int(22 * seconds), 130, 420, (0.03, 0.09)))
    return gain * (unit(low)[: len(wet)] + 0.35 * wet)


def him():
    VOWEL = {"a": (900, 1500), "e": (620, 2250), "i": (390, 2850), "o": (600, 1050), "u": (420, 900)}
    # Risos: três moldes, todos de menino contente.
    for k, (count, pace, top, mouth) in enumerate([(5, 0.155, 410, "i"), (4, 0.19, 360, "e"), (7, 0.125, 450, "i")]):
        n = count * pace + 0.7
        parts = []
        for i in range(count):
            s = pace * 0.82
            p = np.linspace(top * (1 - 0.045 * i) * 1.1, top * (1 - 0.045 * i) * 0.86, int(s * RATE))
            one, two = VOWEL[mouth]
            parts.append((0.05 + i * pace, spoken(s, p, [(0, one, two), (s, one * 1.1, two * 0.95)], 0.55) * curve(s, (0, 0), (0.025, 1), (s * 0.6, 0.5), (s, 0)), 1 - 0.09 * i))
            parts.append((0.05 + i * pace, chest(s, 62) * curve(s, (0, 0), (0.03, 1), (s, 0)), 0.32))
        suck = unit(throat(noise(0.4), [(900, 200, 1), (2400, 300, 0.7)])) * curve(0.4, (0, 0), (0.3, 1), (0.4, 0))
        parts.append((count * pace + 0.14, suck, 0.3))
        save(f"laugh_{k + 1}", room(mix(n, *parts), 1.6, 0.42, 2600), 0.85)
    numbers = [[("u", 1)], [("o", 1), ("i", 0.7)], [("e", 1.1)], [("a", 0.9), ("u", 0.6)], [("i", 0.9), ("u", 0.6)], [("e", 0.8), ("i", 0.7)], [("e", 0.8), ("i", 0.5)], [("o", 0.5), ("i", 0.5), ("u", 0.5)], [("o", 0.9), ("i", 0.5)], [("e", 1.3)]]
    starts = ["", "b", "t", "k", "s", "s", "s", "", "n", "b"]
    ends = ["m", "s", "s", "", "", "s", "", "", "", "s"]
    for i, vowels in enumerate(numbers):
        whole = 0.44 + 0.07 * len(vowels)
        total = sum(v[1] for v in vowels)
        path, at = [], 0.0
        for v, share in vowels:
            step = whole * share / total
            path += [(at + step * 0.25, *VOWEL[v]), (at + step * 0.8, *VOWEL[v])]
            at += step
        up = 300 + 9 * i + (60 if i == 9 else 0)
        pitch = curve(whole, (0, up * 0.94), (whole * 0.3, up * 1.07), (whole, up * (1.1 if i == 9 else 0.88)))
        voice = spoken(whole, pitch, path, 0.45, 0.05) * curve(whole, (0, 0), (0.04, 1), (whole * 0.75, 0.8), (whole, 0))
        parts = [(0.08, voice, 1.0), (0.08, chest(whole, 66) * curve(whole, (0, 0), (0.06, 1), (whole, 0)), 0.3)]
        hiss = lambda s: unit(over(noise(s), 4200)) * np.hanning(int(s * RATE))
        if starts[i] == "s":
            parts.append((0.0, hiss(0.13), 0.28))
        elif starts[i] in "btk" and starts[i]:
            parts.append((0.06, unit(band(noise(0.03), 300 if starts[i] == "b" else 1800, 2500 if starts[i] == "b" else 6000)) * np.exp(-t(0.03) * 120), 0.5))
        elif starts[i] == "n":
            parts.append((0.0, unit(under(voice, 500))[: int(0.12 * RATE)], 0.5))
        if ends[i] == "s":
            parts.append((0.06 + whole * 0.9, hiss(0.16), 0.22))
        elif ends[i] == "m":
            parts.append((whole * 0.85, unit(under(spoken(0.2, np.full(int(0.2 * RATE), up * 0.86), [(0, 300, 900)]), 600)) * curve(0.2, (0, 1), (0.2, 0)), 0.5))
        save(f"say_{i + 1}", room(mix(whole + 0.35, *parts), 2.2, 0.5, 2300), 0.85)
    breath_in = lambda s: unit(throat(noise(s), [(760, 170, 1), (1900, 260, 0.8), (3100, 380, 0.35)])) * curve(s, (0, 0), (s * 0.75, 1), (s, 0))
    breath_out = lambda s: unit(throat(noise(s), [(520, 150, 1), (1300, 230, 0.7), (2700, 380, 0.3)])) * curve(s, (0, 0), (s * 0.2, 1), (s, 0))
    for i in range(2):
        n = 3.2
        save(f"breath_{i + 1}", room(mix(n, (0, breath_in(1.0), 0.7), (1.15, breath_out(1.3 + 0.3 * i), 0.8), (1.2, chest(1.4, 58) * curve(1.4, (0, 0), (0.3, 1), (1.4, 0)), 0.28)), 0.7, 0.25, 2200), 0.6)
    save("sniff", room(mix(2.6, *[(at, breath_in(0.2), g) for at, g in [(0, 0.6), (0.27, 0.8), (0.52, 1), (1.5, 0.7), (1.75, 0.8)]], (0.85, chest(0.5, 60) * curve(0.5, (0, 0), (0.1, 1), (0.5, 0)), 0.3)), 0.8, 0.25, 2600), 0.75)
    # Pega-pega: fôlego curto, e um gritinho contente no meio.
    for k in range(2):
        n = 3.1
        parts = []
        for i in range(6):
            at = i * 0.47
            parts += [(at, breath_in(0.17), 0.45), (at + 0.2, breath_out(0.2), 0.7), (at + 0.2, chest(0.2, 74) * np.hanning(int(0.2 * RATE)), 0.5)]
        s = 0.5
        joy = spoken(s, curve(s, (0, 380), (0.2, 590), (s, 430)), [(0, 420, 2600), (s, 560, 2300)], 0.5, 0.08) * curve(s, (0, 0), (0.05, 1), (s, 0))
        save(f"chase_{k + 1}", room(mix(n, *parts, (0.9 + 0.5 * k, joy, 0.75)), 1.0, 0.35, 2600), 0.85)
    # Achou: o grito de quem ganhou, com o corpo inteiro por baixo.
    n = 2.0
    shout = spoken(1.3, curve(1.3, (0, 320), (0.15, 560), (0.7, 520), (1.3, 360)), [(0, 700, 1500), (0.3, 950, 1600), (1.3, 800, 1500)], 0.5, 0.2)
    under_it = np.tanh(2 * chest(1.3, 84, 1.0))
    save("found", room(np.tanh(1.7 * mix(n, (0, shout * curve(1.3, (0, 0), (0.05, 1), (0.9, 0.8), (1.3, 0)), 0.9), (0, under_it * curve(1.3, (0, 0), (0.05, 1), (1.3, 0)), 0.75))), 1.7, 0.4, 2400), 1.0)
    save("warn", room(mix(2.1, (0, breath_in(1.9), 1.0), (0.2, chest(1.7, 52) * curve(1.7, (0, 0), (1.5, 1), (1.7, 0)), 0.4)), 0.5, 0.2, 3000), 0.85)
    n = 1.3
    yelp = spoken(0.6, curve(0.6, (0, 480), (0.1, 690), (0.6, 400)), [(0, 800, 1800), (0.6, 560, 2100)], 0.5, 0.1) * curve(0.6, (0, 0), (0.03, 1), (0.6, 0))
    save("startled", room(mix(n, (0, yelp, 1), (0.03, chest(0.5, 78) * np.exp(-t(0.5) * 5), 0.4), (0.5, breath_in(0.4), 0.4)), 1.5, 0.4, 2800), 0.9)
    s = 1.5
    sulk = spoken(s, curve(s, (0, 300), (0.35, 320), (s, 190)), [(0, 480, 1900), (0.5, 620, 1700), (s, 420, 1100)], 0.6, 0.06) * curve(s, (0, 0), (0.15, 1), (s, 0))
    save("bored", room(mix(2.4, (0, breath_out(0.5), 0.6), (0.45, sulk, 0.7), (0.45, chest(s, 60) * curve(s, (0, 0), (0.2, 1), (s, 0)), 0.35)), 1.2, 0.35, 2300), 0.8)
    s = 1.7
    cry = spoken(s, curve(s, (0, 420), (0.12, 640), (0.8, 540), (s, 300)) * (1 + 0.05 * np.sin(2 * np.pi * 9 * t(s))), [(0, 850, 1700), (s, 620, 1900)], 0.4, 0.25)
    save("hurt", room(np.tanh(1.5 * mix(2.3, (0, cry * curve(s, (0, 0), (0.04, 1), (1.0, 0.7), (s, 0)), 1), (0, chest(s, 90) * np.exp(-t(s) * 2), 0.6))), 1.5, 0.4, 2600), 0.95)
    s = 1.1
    shh = unit(band(noise(s), 2200, 8200)) * curve(s, (0, 0), (0.12, 1), (0.8, 0.8), (s, 0))
    save("hush", room(shh, 0.7, 0.3, 4200), 0.55)
    n = 2.7
    save("grab", room(np.tanh(1.5 * mix(n, (0, unit(under(noise(0.6), 200)) * np.exp(-t(0.6) * 8), 1), (0.02, wash(1.4, 350, 5200, (0, 0), (0.05, 1), (0.5, 0.5), (1.4, 0)), 0.8), (0.3, unit(drops(2.2, 70, 140, 700, (0.05, 0.14))), 0.8), (0.1, chest(1.2, 70) * np.exp(-t(1.2) * 1.5), 0.6))), 1.2, 0.35, 1800), 0.95)
    save("swing", room(mix(0.8, (0, unit(band(noise(0.3), 300, 2400)) * np.hanning(int(0.3 * RATE)), 0.8), (0.16, wash(0.5, 400, 4500, (0, 1), (0.5, 0)), 0.45)), 0.6, 0.2), 0.8)


# --- coisas ---

def song():
    """A canção de ninar, na caixa de música: melodia própria, um pouco desafinada."""
    beat = 0.46
    tune = [(67, 1), (64, 1), (60, 2), (62, 1), (64, 1), (67, 2), (69, 1), (67, 1), (64, 2), (62, 3), (None, 1),
            (67, 1), (64, 1), (60, 2), (62, 1), (65, 1), (64, 2), (60, 1), (59, 1), (60, 3), (None, 1)]
    total = sum(d for _, d in tune) * beat + 1.6
    out = np.zeros(int(total * RATE))
    at = 0.1
    for note, long in tune:
        # A corda acaba: vai ficando lenta.
        pace = beat * (1 + 0.35 * max(0, at / total - 0.6))
        if note:
            for shift, gain in ((12, 1.0), (0, 0.35)):
                f = 440 * 2 ** ((note + shift - 69) / 12) * (1 + rng.uniform(-0.004, 0.004))
                s = 1.5
                x = sum(g * np.sin(2 * np.pi * f * r * t(s)) * np.exp(-t(s) * k) for r, g, k in ((1, 1, 3.4), (3.02, 0.35, 7), (6.1, 0.14, 12)))
                x = x + 0.12 * np.pad(unit(over(noise(0.01), 3000)), (0, len(x) - int(0.01 * RATE)))
                i = int((at + rng.uniform(-0.012, 0.012)) * RATE)
                n = min(len(x), len(out) - i)
                out[i:i + n] += x[:n] * gain
        at += long * pace
    save("music_box", room(out, 1.4, 0.35, 3200), 0.75)


def voice_through(x):
    return np.tanh(2.6 * unit(band(x, 420, 3100)))


def things():
    n = 2.4
    hum = np.sign(np.sin(2 * np.pi * 120 * t(n))) * 0.5 + unit(formant(noise(n), 2400, 200))
    arcs = unit(grains(n, 120, 1200, 11000, 130, ([0, 0.3, 1.0, n], [1, 1, 0.5, 0])))
    save("shock", room(np.tanh(2 * mix(n, (0, unit(over(noise(0.15), 500)) * np.exp(-t(0.15) * 30), 1), (0.02, band(hum, 90, 6000) * curve(n, (0, 1), (0.9, 0.8), (1.3, 0), (n, 0)), 0.5), (0, arcs, 0.7))), 1.5, 0.35, 3500), 1.0)
    n = 4.2
    clunk = unit(under(noise(0.5), 240)) * np.exp(-t(0.5) * 14) + 0.6 * pipe(84, 0.5, 1.0)
    winding = np.sin(2 * np.pi * np.cumsum(curve(n, (0, 110), (2.6, 22), (n, 14))) / RATE) * curve(n, (0, 0.8), (2.4, 0.4), (3.4, 0), (n, 0))
    save("dark", room(mix(n, (0, clunk, 1.0), (0.05, unit(under(winding, 700)), 0.6), (0.5, clunk, 0.35), (1.0, clunk, 0.28)), 3.0, 0.5, 900), 1.0)
    save("switch", room(mix(0.6, (0, knock(240, 0.2, 2600), 1), (0.01, unit(formant(noise(0.1), 1900, 120)) * np.exp(-t(0.1) * 50), 0.5)), 0.7, 0.3), 0.8)
    n = 2.2
    ring = np.zeros(int(n * RATE))
    for start in (0.0, 0.55):
        s = 0.42
        bell = sum(g * np.sin(2 * np.pi * f * t(s)) for f, g in ((1180, 1), (1490, 0.8), (2950, 0.3))) * (0.55 + 0.45 * np.sign(np.sin(2 * np.pi * 21 * t(s)))) * curve(s, (0, 1), (s * 0.9, 1), (s, 0))
        i = int(start * RATE)
        ring[i:i + len(bell)] += bell
    save("phone", room(ring, 1.2, 0.3), 0.6)
    save("phone_line", voice_through(mix(1.1, (0, unit(formant(noise(0.1), 1500, 200)) * np.exp(-t(0.1) * 50), 1), (0.15, noise(0.9) * 0.05, 1))), 0.5)
    save("speaker_on", room(voice_through(mix(1.4, (0, unit(under(noise(0.06), 800)), 1), (0.05, np.sin(2 * np.pi * 2300 * t(0.5)) * curve(0.5, (0, 0), (0.25, 0.5), (0.5, 0)), 0.5), (0.1, 0.1 * noise(1.2), 1))), 2.2, 0.5, 2600), 0.6)
    n = 1.3
    lid = sum(g * np.sin(2 * np.pi * f * t(n)) * np.exp(-t(n) * k) for f, g, k in ((523, 1, 4), (1261, 0.8, 5), (2110, 0.6, 7), (3390, 0.4, 9)))
    save("pan", room(mix(1.9, (0, lid, 1), (0.42, lid, 0.6), (0.68, lid, 0.45), (0.84, lid, 0.35), (0.95, lid, 0.25)), 1.4, 0.35, 4200), 0.95)
    n = 2.8
    chime = sum(g * np.sin(2 * np.pi * f * t(n)) * np.exp(-t(n) * k) for f, g, k in ((311, 0.7, 1.1), (622, 1, 1.4), (746, 0.6, 1.8), (933, 0.5, 2.2), (1244, 0.4, 3)))
    save("bell", room(chime, 1.8, 0.35, 3800), 0.95)
    s = 1.05
    trill = sum(g * np.sin(2 * np.pi * f * t(s)) for f, g in ((2090, 1), (2780, 0.7), (4300, 0.4))) * np.abs(np.sin(2 * np.pi * 13 * t(s))) ** 0.5
    save("alarm", room(trill, 1.0, 0.25, 5200), 0.85)
    n = 8.0
    talk = np.concatenate([spoken(0.25, np.full(int(0.25 * RATE), rng.uniform(105, 135)), [(0, rng.uniform(350, 750), rng.uniform(900, 1900)), (0.25, rng.uniform(350, 750), rng.uniform(900, 1900))]) * np.hanning(int(0.25 * RATE)) for _ in range(31)])
    save("radio", room(voice_through(mix(n, (0, talk, 0.7), (0, unit(noise(n)) * np.clip(drift(n, 2, 0.8), 0.1, 2), 0.3))), 0.6, 0.2), 0.8)
    for i in range(2):
        save(f"knot_{i + 1}", unit(formant(stick_slip(0.8, 70, 150, 0.6), 1100 + 200 * i, 260) + 0.7 * band(noise(0.8), 1200, 5200)) * curve(0.8, (0, 0), (0.15, 1), (0.4, 0.3), (0.55, 1), (0.8, 0)), 0.5)
    n = 2.8
    iron = unit(formant(stick_slip(2.0, 38, 74, 0.5), 540, 40) + 0.8 * formant(stick_slip(2.0, 38, 74, 0.5), 1310, 70) + 0.4 * formant(stick_slip(2.0, 38, 74, 0.5), 2700, 120)) * curve(2.0, (0, 0), (0.2, 1), (1.6, 0.8), (2.0, 0))
    save("gate", room(mix(n, (0, iron, 0.8), (1.9, pipe(118, 0.8, 1.4), 0.7)), 2.4, 0.45, 2200), 0.9)
    save("cut", room(mix(3.2, *[(at, unit(formant(stick_slip(0.6, 130, 220, 0.4), 2100, 160)) * curve(0.6, (0, 0), (0.1, 1), (0.6, 0)), 0.6) for at in (0, 0.7, 1.4)], (2.2, pipe(160, 0.9, 2.0), 1.0), (2.7, pipe(230, 0.4, 1.0), 0.5)), 2.4, 0.45, 2600), 0.95)
    n = 1.5
    save("fall", room(mix(n, (0, pipe(620, 0.5, 1), 0.7), (0.17, pipe(690, 0.4, 0.8), 0.45), (0.3, pipe(655, 0.35, 0.6), 0.3), (0.36, unit(drops(0.6, 8, 400, 1000)), 0.3)), 1.2, 0.35), 0.8)
    for i in range(3):
        n = 2.6
        save(f"settle_{i + 1}", room(unit(formant(stick_slip(n, 9 + 4 * i, 19, 0.7), 260 + 60 * i, 30) + 0.5 * formant(stick_slip(n, 9, 19, 0.7), 900, 90)) * curve(n, (0, 0), (0.5, 1), (1.6, 0.5), (n, 0)), 2.6, 0.5, 1300), 0.6)


# pessoa -> [altura da voz em Hz, aspereza, ar, tamanho da garganta (1 = adulto médio)]
PEOPLE = {"dalva": (186, 0.07, 0.46, 1.1), "prates": (98, 0.26, 0.24, 0.92), "ivone": (196, 0.09, 0.2, 1.1), "rubens": (132, 0.08, 0.2, 0.98), "amadeu": (106, 0.18, 0.4, 0.94),
          "neide": (204, 0.1, 0.34, 1.13), "lia": (296, 0.03, 0.26, 1.32), "tino": (338, 0.04, 0.3, 1.44)}
SOUNDS = [((700, 1200), "m"), ((420, 1950), "t"), ((320, 780), "n"), ((520, 1750), "r"), ((620, 1050), "b"), ((300, 2200), "s")]


def people():
    """Sílabas abafadas, sem palavra, como na Mina: a frase nasce no jogo, no ritmo da legenda. Dalva
    tem também a voz do alto-falante."""
    for who, (pitch, rough, air, size) in PEOPLE.items():
        for i, ((f1, f2), start) in enumerate(SOUNDS):
            n = (0.2 + 0.03 * (i % 3)) * (0.86 if size > 1.25 else 1.0)
            glide = pitch * np.interp(t(n), [0, 0.05, n], [0.94, 1.05, 0.9]) * drift(n, 14, 0.015 + rough * 0.1)
            shape = [(f1 * size, 95, 1.0), (f2 * size, 130, 0.55), (2600 * size, 240, 0.22), (3500 * size, 320, 0.1)]
            voice = throat(glottis(glide, rough) + air * 0.12 * noise(n)[: len(glide)], shape)
            body = unit(voice) * curve(n, (0, 0), (0.035, 1), (n * 0.6, 0.8), (n, 0))
            onset = {"m": unit(under(voice, 420)) * curve(n, (0, 0.8), (0.06, 0)), "n": unit(under(voice, 600)) * curve(n, (0, 0.8), (0.05, 0)),
                     "t": unit(over(noise(n), 2500)) * curve(n, (0, 0.5), (0.02, 0)), "s": unit(over(noise(n), 4000)) * curve(n, (0, 0.35), (0.07, 0)),
                     "b": unit(under(noise(n), 300)) * curve(n, (0, 0.9), (0.03, 0)), "r": body * 0.4 * (np.sin(2 * np.pi * 26 * t(n)) > 0) * curve(n, (0, 1), (0.08, 0))}[start]
            clear = body + onset[: len(body)]
            save(f"voz_{who}_{i + 1}", room(under(clear, 3200), 0.12, 0.12, 2400), 0.7)
            if who == "dalva":
                save(f"voz_dalva_fio_{i + 1}", room(voice_through(clear) + 0.03 * noise(n)[: len(clear)], 1.6, 0.4, 2600), 0.75)


ONLY = set(sys.argv[1:])
if ONLY == {"vozes"}:
    people()
    raise SystemExit("OK vozes")
water()
pipes()
him()
song()
things()
people()
print("OK", len(list(OUT.glob("*.ogg"))), "sons")
