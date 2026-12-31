"""Sons originais da Mina do Corvo, sintetizados aqui (sem fontes externas).
Usa as ferramentas de gerar_audio_fantasma.py e gerar_audio_fazenda.py sem refazer os sons deles.
Uso: python tools/gerar_audio_mina.py (precisa de numpy, scipy e ffmpeg)."""

from pathlib import Path

HERE = Path(__file__).resolve().parent
source = (HERE / "gerar_audio_fantasma.py").read_text(encoding="utf-8")
exec(compile(source[:source.rindex("\nbreaths()\n")], "ferramentas", "exec"))
farm = (HERE / "gerar_audio_fazenda.py").read_text(encoding="utf-8")
exec(compile(farm[farm.index("def stick_slip"):farm.index("def house")], "madeira", "exec"))
OUT = HERE.parent / "game" / "assets" / "audio" / "mina"
rng = np.random.default_rng(1904)


def grains(seconds, rate, low, high, decay, shape=None):
    """Chuva de estalos curtos: neve, cascalho, lascas."""
    n = int(seconds * RATE)
    out = np.zeros(n)
    times = rng.uniform(0, seconds, int(rate * seconds))
    for at in times:
        size = rng.uniform(0.4, 1.0) * (1.0 if shape is None else np.interp(at, *shape))
        k = int(rng.uniform(0.004, 0.03) * RATE)
        i = int(at * RATE)
        k = min(k, n - i)
        if k > 8:
            out[i:i + k] += rng.standard_normal(k) * np.exp(-np.arange(k) / RATE * decay) * size
    return band(out, low, high)


def rock(freq, seconds=0.5):
    x = band(noise(seconds), 120, 2600) * np.exp(-t(seconds) * 45)
    return unit(x) + 0.8 * np.sin(2 * np.pi * freq * t(seconds)) * np.exp(-t(seconds) * 30) + 0.3 * np.sin(2 * np.pi * freq * 2.71 * t(seconds)) * np.exp(-t(seconds) * 60)


def gale(seconds, tones, wander=0.2):
    x = band(noise(seconds), 120, 2500)
    sweep = drift(seconds, 0.35, wander)
    out = np.zeros_like(x)
    size = 2048
    window = np.hanning(size)
    for freq, width, gain in tones:
        for i in range(0, len(x) - size, size // 2):
            out[i:i + size] += gain * formant(x[i:i + size], freq * sweep[i], width) * window
    return unit(out)


def places():
    n = 24.6
    air = unit(under(noise(n), 90) * drift(n, 0.3, 0.5)) + 0.35 * gale(n, [(96, 9, 1), (143, 12, 0.6), (210, 18, 0.3)])
    save("mine_air", room(air, 1.6, 0.3, 500)[: int(n * RATE)], 0.5, loop=True)
    n = 26.6
    pines = unit(band(noise(n), 350, 3600)) * np.clip(drift(n, 0.4, 0.8), 0.12, 2)
    save("pine_wind", pines + 0.7 * gale(n, [(230, 22, 1), (370, 30, 0.7), (610, 45, 0.4)], 0.3) * np.clip(drift(n, 0.4, 0.7), 0.1, 2), 0.5, loop=True)
    n = 14.6
    pitch = 23.5 * drift(n, 1.5, 0.025)
    fire = np.maximum(0, np.sin(2 * np.pi * np.cumsum(pitch) / RATE)) ** 9
    motor = under(fire * (1 + 0.5 * noise(n)), 900) + 0.5 * np.sin(2 * np.pi * np.cumsum(pitch * 2) / RATE) * 0.4 + 0.2 * band(noise(n) * fire, 900, 3800)
    save("generator", motor, 0.7, loop=True)
    n = 18.6
    drops = np.zeros(int(n * RATE))
    for at in np.sort(rng.uniform(0.2, n - 1, 13)):
        f = rng.uniform(900, 1900)
        s = 0.16
        drop = np.sin(2 * np.pi * (f + 900 * t(s)) * t(s)) * np.exp(-t(s) * 40) * rng.uniform(0.3, 1)
        i = int(at * RATE)
        drops[i:i + len(drop)] += drop
    save("drip", room(drops, 2.2, 0.8, 3500)[: int(n * RATE)], 0.5, loop=True)
    n = 12.6
    cycle = 0.5 - 0.5 * np.cos(2 * np.pi * t(n) / 4.0)
    save("vent", gale(n, [(170, 14, 1), (265, 20, 0.7), (420, 40, 0.3)], 0.12) * (0.2 + cycle), 0.5, loop=True)


def wild():
    for i, n in enumerate([2.4, 1.9, 2.9]):
        slide = grains(n, 900, 900, 7000, 160, ([0, 0.15, 0.5, n], [0, 1, 0.6, 0]))
        thump = unit(under(noise(0.7), 130)) * np.exp(-t(0.7) * 8)
        save(f"snow_fall_{i + 1}", mix(n, (0, unit(slide), 0.55), (0.55, thump, 1.0), (0.8, thump, 0.5)), 0.8)
    for i, f in enumerate([190, 250]):
        n = 1.9
        snap = unit(over(noise(0.2), 900)) * np.exp(-t(0.2) * 55)
        fibres = unit(wood(stick_slip(0.5, 40, 160, 0.7), [(520, 90, 1), (1300, 200, 0.7), (2600, 300, 0.4)])) * curve(0.5, (0, 0.2), (0.4, 1), (0.5, 0))
        save(f"branch_{i + 1}", room(mix(n, (0, fibres, 0.35), (0.42, snap, 1), (0.43, knock(f, 0.4, 2600), 0.9), (0.6, unit(grains(1.2, 260, 700, 6000, 120)) * np.exp(-t(1.2) * 3), 0.25)), 1.4, 0.3, 2200), 0.9)
    n = 3.0
    steps = [(0.0, 1), (0.62, 0.9), (1.3, 1), (2.05, 0.6)]
    tin = lambda: unit(under(noise(0.5), 260) * np.exp(-t(0.5) * 13)) + 0.35 * unit(formant(noise(0.5), 340, 22) + 0.6 * formant(noise(0.5), 790, 30)) * np.exp(-t(0.5) * 9)
    save("roof_steps", room(mix(n, *[(at, tin(), g) for at, g in steps], *[(at + 0.1, unit(grains(0.4, 300, 900, 6000, 150)), 0.12) for at, _ in steps]), 0.5, 0.25, 1500), 0.9)
    for i in range(4):
        n = 0.42
        crunch = unit(grains(n, 1500, 500, 5200, 200, ([0, 0.05, 0.16, 0.24, n], [0, 1, 0.35, 0.7, 0])))
        save(f"snow_step_{i + 1}", mix(n, (0, crunch, 0.7), (0.0, unit(under(noise(0.3), 160)) * np.exp(-t(0.3) * 22), 0.55)), 0.75)


def below():
    for i, (n, a, b, base) in enumerate([(2.6, 14, 6, 1.0), (3.2, 9, 22, 0.82), (2.2, 20, 11, 1.18)]):
        groan = wood(stick_slip(n, a, b, 0.5), [(118 * base, 22, 1), (255 * base, 40, 0.8), (560 * base, 80, 0.35), (1250 * base, 160, 0.12)])
        save(f"beam_{i + 1}", room(mix(n, (0, unit(groan) * curve(n, (0, 0), (0.25, 1), (n * 0.7, 0.8), (n, 0)), 1), (n * 0.55, knock(95, 0.5, 700), 0.6), (n * 0.6, unit(grains(0.8, 120, 800, 5000, 90)), 0.2)), 1.8, 0.45, 1500), 0.95)
    n = 1.9
    scrape = np.zeros(int(n * RATE))
    for k in range(4):
        slip = stick_slip(n, 160 + 35 * k, 90 + 20 * k, 0.5)
        scrape += formant(slip, 1900 + 420 * k, 130) + 0.6 * formant(slip, 3500 + 500 * k, 220)
    save("claws", room(unit(scrape) * curve(n, (0, 0), (0.08, 1), (0.8, 0.7), (1.2, 0.05), (1.3, 0.8), (n, 0)) + 0.1 * unit(grains(n, 90, 900, 5000, 80)), 1.6, 0.4, 3000), 0.8)
    n = 7.6
    hiss = unit(grains(n, 1300, 350, 4200, 110)) * np.clip(drift(n, 3.2, 0.7), 0.15, 2)
    cloth = unit(band(noise(n), 200, 900)) * np.clip(drift(n, 2.6, 0.9), 0.05, 2)
    thuds = [(at, unit(under(noise(0.35), 140)) * np.exp(-t(0.35) * 14), rng.uniform(0.4, 0.9)) for at in np.arange(0.5, 7.0, 0.83)]
    rattle = [(at + 0.12, unit(formant(noise(0.2), 2300, 50) + formant(noise(0.2), 3700, 60)) * np.exp(-t(0.2) * 28), 0.18) for at, _, _ in thuds]
    save("dragging", room(mix(n, (0, hiss, 0.5), (0, cloth, 0.35), *thuds, *rattle), 0.9, 0.25, 1600), 0.85)
    n = 9.0
    crack = unit(over(noise(0.12), 500)) * np.exp(-t(0.12) * 45)
    blast = unit(under(noise(3.2), 75)) * np.exp(-t(3.2) * 1.5) + 0.7 * unit(under(noise(3.2), 420)) * np.exp(-t(3.2) * 3.4)
    sub = np.sin(2 * np.pi * np.cumsum(52 * np.exp(-t(3.0) * 0.9) + 18) / RATE) * np.exp(-t(3.0) * 1.7)
    fall = unit(grains(7.5, 260, 120, 3000, 40, ([0, 0.6, 3.0, 7.5], [0.2, 1, 0.5, 0])))
    stones = [(rng.uniform(0.8, 6.5), rock(rng.uniform(70, 210), 0.5), rng.uniform(0.12, 0.5)) for _ in range(26)]
    whole = mix(n, (0, crack, 0.8), (0.0, blast, 1.0), (0.17, blast, 0.8), (0.36, blast, 0.9), (0, sub, 0.9), (0.5, fall, 0.5), *stones)
    save("explosion", np.tanh(1.7 * unit(room(whole, 2.8, 0.45, 700))), 1.0)
    n = 4.5
    stones = [(abs(rng.normal(0.9, 0.9)), rock(rng.uniform(80, 260), 0.5), rng.uniform(0.2, 0.9)) for _ in range(24)]
    save("rockfall", room(mix(n, (0, unit(grains(n, 300, 150, 3200, 45, ([0, 0.4, 2.0, n], [0.2, 1, 0.4, 0]))), 0.55), *stones), 1.8, 0.4, 1400), 0.95)
    n = 6.6
    save("fuse", unit(band(noise(n), 2600, 11000)) * np.clip(drift(n, 14, 0.5), 0.2, 2) + 0.5 * unit(grains(n, 60, 1500, 9000, 70)), 0.5, loop=True)


def hands():
    save("charge_set", room(mix(1.3, (0.0, knock(210, 0.25, 1500), 0.8), (0.16, unit(formant(stick_slip(0.5, 90, 60), 900, 120)), 0.4), (0.7, knock(260, 0.2, 2200), 0.6)), 0.8, 0.25), 0.7)
    ratchet = [(0.05 + i * 0.06, unit(formant(noise(0.05), 2100, 90)) * np.exp(-t(0.05) * 90), 0.5) for i in range(9)]
    save("plunger", room(mix(1.6, *ratchet, (0.62, knock(130, 0.4, 1800), 1.0), (0.63, unit(formant(noise(0.3), 1500, 40)) * np.exp(-t(0.3) * 20), 0.4)), 0.4, 0.15), 0.85)
    glug = np.zeros(int(3.0 * RATE))
    for at in np.arange(0.1, 2.6, 0.21):
        s = 0.13
        f = rng.uniform(210, 330)
        x = np.sin(2 * np.pi * (f + 500 * t(s)) * t(s)) * np.sin(np.pi * t(s) / s) ** 2
        i = int((at + rng.uniform(0, 0.06)) * RATE)
        glug[i:i + len(x)] += x
    save("pour", room(unit(glug) * 0.6 + 0.35 * unit(band(noise(3.0), 900, 6000)) * curve(3.0, (0, 0), (0.3, 1), (2.6, 0.8), (3.0, 0)), 0.8, 0.25), 0.7)
    save("rope", unit(formant(stick_slip(1.6, 50, 110, 0.6), 700, 160) + 0.5 * formant(stick_slip(1.6, 80, 140, 0.6), 1700, 220)) * curve(1.6, (0, 0), (0.2, 1), (0.7, 0.2), (0.9, 1), (1.6, 0)), 0.55)
    reel = grains(1.8, 45, 900, 5200, 60)
    save("wire", unit(reel) * 0.6 + 0.3 * unit(band(noise(1.8), 1800, 6000)) * curve(1.8, (0, 0), (0.2, 1), (1.5, 0.7), (1.8, 0)), 0.55)


def tomas():
    """A garganta dele: gente, só que com ar demais e devagar demais."""
    breath = lambda s, low, high: unit(throat(noise(s), [(low, 160, 1.0), (high, 240, 0.7), (2600, 400, 0.3)]))
    sniffs = [(at, breath(0.24, 780, 1700) * curve(0.24, (0, 0), (0.16, 1), (0.24, 0)), g) for at, g in [(0.0, 0.7), (0.34, 0.8), (0.66, 1.0)]]
    save("sniff", room(mix(3.0, *sniffs, (1.35, breath(1.5, 420, 1050) * curve(1.5, (0, 0), (0.3, 1), (1.5, 0)), 0.6)), 1.0, 0.25, 2200), 0.75)
    s = 2.4
    pitch = curve(s, (0, 148), (0.5, 190), (1.2, 158), (s, 118)) * drift(s, 9, 0.03)
    moan = throat(glottis(pitch, 0.05), SHUT) * curve(s, (0, 0), (0.25, 1), (0.9, 0.35), (1.2, 0.9), (s, 0))
    save("whimper", room(unit(moan) * 0.6 + 0.4 * breath(s, 500, 1200) * curve(s, (0, 0), (0.3, 1), (s, 0)), 1.1, 0.3, 2000), 0.8)
    s = 2.7
    pitch = curve(s, (0, 62), (0.35, 128), (1.4, 104), (s, 48)) * drift(s, 14, 0.09)
    roar = throat(glottis(pitch, 0.3) * (1 + 0.8 * np.sin(2 * np.pi * 31 * t(s))), OPEN)
    save("rage", room(np.tanh(2.2 * unit(roar) + 0.9 * breath(s, 700, 1500)) * curve(s, (0, 0), (0.12, 1), (1.6, 0.8), (s, 0)), 1.6, 0.35, 1800), 1.0)
    for i, (s, a, b) in enumerate([(3.4, 380, 900), (3.0, 330, 820), (3.8, 420, 1000)]):
        air = breath(s, a, b) * curve(s, (0, 0), (0.9, 0.9), (1.25, 0.12), (1.6, 0.1), (2.1, 1), (s, 0))
        low = throat(glottis(np.full(int(s * RATE), 41.0) * drift(s, 6, 0.08), 0.2), SHUT)
        save(f"breath_{i + 1}", room(air + 0.3 * unit(low) * curve(s, (0, 0), (2.0, 0.1), (2.3, 1), (s, 0)), 0.9, 0.22, 1700), 0.65)


# pessoa -> [altura da voz em Hz, aspereza, ar, tamanho da garganta (1 = adulto médio)]
PEOPLE = {"davi": (136, 0.03, 0.34, 1.02), "zulmira": (176, 0.14, 0.24, 1.08), "baltazar": (92, 0.24, 0.2, 0.9), "inacio": (118, 0.06, 0.5, 0.97),
          "beto": (164, 0.05, 0.22, 1.08), "nora": (208, 0.08, 0.52, 1.15), "anselmo": (102, 0.16, 0.34, 0.93), "lauro": (112, 0.1, 0.18, 0.95), "tomas": (84, 0.2, 0.46, 0.92)}
SOUNDS = [((700, 1200), "m"), ((420, 1950), "t"), ((320, 780), "n"), ((520, 1750), "r"), ((620, 1050), "b"), ((300, 2200), "s")]


def voices():
    """Sílabas abafadas, sem palavra: a frase nasce no jogo, com o ritmo da legenda."""
    for who, (pitch, rough, air, size) in PEOPLE.items():
        for i, ((f1, f2), start) in enumerate(SOUNDS):
            n = 0.2 + 0.03 * (i % 3)
            glide = pitch * np.interp(t(n), [0, 0.05, n], [0.94, 1.04, 0.9]) * drift(n, 14, 0.015 + rough * 0.1)
            shape = [(f1 * size, 95, 1.0), (f2 * size, 130, 0.55), (2600 * size, 240, 0.22), (3500 * size, 320, 0.1)]
            voice = throat(glottis(glide, rough) + air * 0.12 * noise(n)[: len(glide)], shape)
            body = unit(voice) * curve(n, (0, 0), (0.035, 1), (n * 0.6, 0.8), (n, 0))
            onset = {"m": unit(under(voice, 420)) * curve(n, (0, 0.8), (0.06, 0)), "n": unit(under(voice, 600)) * curve(n, (0, 0.8), (0.05, 0)),
                     "t": unit(over(noise(n), 2500)) * curve(n, (0, 0.5), (0.02, 0)), "s": unit(over(noise(n), 4000)) * curve(n, (0, 0.35), (0.07, 0)),
                     "b": unit(under(noise(n), 300)) * curve(n, (0, 0.9), (0.03, 0)), "r": body * 0.4 * (np.sin(2 * np.pi * 26 * t(n)) > 0) * curve(n, (0, 1), (0.08, 0))}[start]
            # Abafada como quem fala do outro lado de um pano.
            save(f"voz_{who}_{i + 1}", room(under(body + onset[: len(body)], 3200), 0.12, 0.12, 2400), 0.7)



places()
wild()
below()
hands()
tomas()
voices()
print("OK", len(list(OUT.glob("*.ogg"))), "sons")
