"""Sons originais da Fazenda, sintetizados aqui (sem fontes externas): a casa por dentro,
vento nas frestas, fogo, tábuas arrancadas, gelo, janela, porta do celeiro, chave e varal.
Usa as ferramentas de gerar_audio_fantasma.py sem refazer os sons dele.
Uso: python tools/gerar_audio_fazenda.py (precisa de numpy, scipy e ffmpeg)."""

from pathlib import Path

HERE = Path(__file__).resolve().parent
source = (HERE / "gerar_audio_fantasma.py").read_text(encoding="utf-8")
exec(compile(source[:source.rindex("\nbreaths()\n")], "ferramentas", "exec"))
OUT = HERE.parent / "game" / "assets" / "audio" / "fazenda"
rng = np.random.default_rng(1967)


def stick_slip(seconds, start, end, rough=0.35):
    """Madeira que range: solavancos cada vez mais rápidos ou lentos."""
    rate = np.linspace(start, end, int(seconds * RATE)) * drift(seconds, 7, rough)
    phase = np.cumsum(rate / RATE)
    hits = np.diff(np.floor(phase), prepend=0) > 0
    return hits * rng.uniform(0.4, 1.0, len(hits))


def wood(pulses, tones):
    return sum(g * unit(formant(pulses, f, w)) for f, w, g in tones)


def knock(freq, seconds=0.4, dull=900):
    x = band(noise(seconds), 80, dull) * np.exp(-t(seconds) * 38)
    return unit(x) + 0.7 * np.sin(2 * np.pi * freq * t(seconds)) * np.exp(-t(seconds) * 24)


def house():
    # Ar parado, grave, com o vento do lado de fora passando pelas paredes.
    n = 22.6
    air = under(noise(n), 160) * drift(n, 0.4, 0.35)
    outside = band(noise(n), 180, 700) * np.clip(drift(n, 0.35, 0.9), 0.05, 2)
    save("house_air", unit(air) * 0.8 + unit(outside) * 0.35, 0.4, loop=True)
    n = 16.6
    gale = band(noise(n), 200, 2200)
    sweep = 1 + 0.25 * np.sin(2 * np.pi * t(n) / 5.3) + 0.12 * np.sin(2 * np.pi * t(n) / 2.1)
    voices = 0
    for freq in (410, 640, 985):
        cut = freq * sweep
        # Filtro que acompanha a rajada, em blocos.
        out = np.zeros_like(gale)
        size = 2048
        window = np.hanning(size)
        for i in range(0, len(gale) - size, size // 2):
            out[i:i + size] += formant(gale[i:i + size], cut[i], 26) * window
        voices = voices + unit(out)
    save("wind_gap", (voices + unit(gale) * 0.35) * np.clip(drift(n, 0.8, 0.6), 0.2, 2), 0.6, loop=True)
    for i, (n, a, b, tones) in enumerate([
            (1.6, 26, 9, [(280, 40, 1), (610, 70, 0.6), (1450, 160, 0.2)]), (1.1, 12, 34, [(360, 50, 1), (880, 90, 0.5), (1900, 200, 0.2)]),
            (2.2, 18, 7, [(210, 36, 1), (470, 60, 0.7), (1100, 140, 0.25)])]):
        save(f"settle_{i + 1}", room(wood(stick_slip(n, a, b), tones) * curve(n, (0, 0), (n * 0.2, 1), (n * 0.8, 0.7), (n, 0)), 0.8, 0.4, 1500), 0.5)


def fire():
    n = 14.6
    bed = under(noise(n), 380) * drift(n, 5, 0.4)
    hiss = band(noise(n), 2200, 7000) * drift(n, 9, 0.6)
    snaps = np.zeros(int(n * RATE))
    for at in np.sort(rng.uniform(0, n - 0.1, 130)):
        pop = band(noise(0.05), 900, 9000) * np.exp(-t(0.05) * rng.uniform(90, 260))
        i = int(at * RATE)
        snaps[i:i + len(pop)] += unit(pop) * rng.uniform(0.1, 1.0) ** 2.2
    save("hearth", unit(bed) * 0.55 + unit(hiss) * 0.1 + snaps * 0.8, 0.7, loop=True)
    n = 1.4
    save("fire_out", unit(band(noise(n), 700, 8000)) * np.exp(-t(n) * 3.4) + 0.5 * unit(under(noise(n), 200)) * np.exp(-t(n) * 5), 0.7)
    save("log_on", room(mix(1.2, (0.0, knock(160), 1), (0.11, knock(210), 0.6), (0.2, unit(band(noise(0.7), 1500, 9000)) * np.exp(-t(0.7) * 7), 0.4)), 0.4, 0.2), 0.8)


def work():
    # Tábua arrancada: prego que geme, estalo e a queda.
    for i in range(2):
        n = 2.4
        nail = stick_slip(1.3, 60 + 25 * i, 190, 0.5)
        squeal = wood(nail, [(1240 + 180 * i, 36, 1), (2300, 60, 0.6), (520, 60, 0.6)]) * curve(1.3, (0, 0.1), (1.1, 1), (1.3, 0.2))
        save(f"board_{i + 1}", room(mix(n, (0, squeal, 0.55), (1.22, unit(over(noise(0.12), 700)) * np.exp(-t(0.12) * 40), 1.0),
            (1.7, knock(120 + 20 * i, 0.5), 0.9), (1.83, knock(150, 0.4), 0.5)), 0.5, 0.2), 0.9)
    # Gelo que racha: estalo seco, corrida de trincas e o estouro ao longe.
    n = 2.6
    cracks = [(0.0, unit(over(noise(0.05), 1500)) * np.exp(-t(0.05) * 90), 1.0)]
    for at in 0.04 + 0.9 * np.sort(rng.random(26)) ** 1.6:
        cracks.append((at, unit(band(noise(0.04), 2000, 12000)) * np.exp(-t(0.04) * 160), rng.uniform(0.15, 0.6)))
    ping = np.sin(2 * np.pi * (900 * np.exp(-t(1.6) * 2.2) + 140) * t(1.6)) * np.exp(-t(1.6) * 3.5)
    save("ice_crack", room(mix(n, *cracks, (0.05, ping, 0.35), (0.02, unit(under(noise(0.8), 120)) * np.exp(-t(0.8) * 7), 0.8)), 1.2, 0.35, 3800), 0.95)
    # Caixilho que se escancara, com o vidro tremendo.
    n = 1.5
    rattle = sum(np.sin(2 * np.pi * f * t(0.9)) * np.exp(-t(0.9) * d) for f, d in ((2130, 7), (3270, 9), (4410, 12))) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 27 * t(0.9))))
    save("window_burst", room(mix(n, (0, knock(180, 0.4, 2400), 1.0), (0.03, unit(rattle), 0.35), (0.16, knock(140, 0.4), 0.7)), 0.5, 0.25), 0.95)
    save("window_shut", room(mix(1.0, (0, knock(230, 0.3, 2000), 1.0), (0.02, unit(rattle), 0.18), (0.1, knock(420, 0.15, 3000), 0.35)), 0.4, 0.2), 0.8)
    n = 2.6
    save("barn_door", room(wood(stick_slip(n, 30, 13, 0.6), [(150, 36, 1), (330, 50, 0.8), (720, 80, 0.4), (1700, 120, 0.2)]) * curve(n, (0, 0), (0.3, 1), (2.1, 0.7), (n, 0)), 1.2, 0.4, 1800), 0.85)
    # A chave: duas voltas, ferro no ferro.
    turn = lambda f: unit(sum(np.sin(2 * np.pi * f * k * t(0.18)) * np.exp(-t(0.18) * 34 * k) for k in (1, 2.7, 4.3)) + 0.6 * band(noise(0.18), 1500, 7000) * np.exp(-t(0.18) * 60))
    save("key_turn", room(mix(1.9, (0.0, turn(620), 0.4), (0.42, turn(480), 1.0), (0.5, knock(190, 0.25), 0.6), (1.12, turn(480), 1.0), (1.2, knock(170, 0.3), 0.8)), 0.5, 0.22), 0.85)
    # O gelo do sobretudo, derretendo.
    n = 12.6
    drops = np.zeros(int(n * RATE))
    for at in np.sort(rng.uniform(0, n - 0.3, 34)):
        f = rng.uniform(700, 1500)
        drop = np.sin(2 * np.pi * (f + 500 * t(0.12) / 0.12) * t(0.12)) * np.exp(-t(0.12) * 45)
        i = int(at * RATE)
        drops[i:i + len(drop)] += drop * rng.uniform(0.3, 1)
    save("thaw", room(drops, 0.6, 0.4, 4000)[: int(n * RATE)], 0.6, loop=True)
    # Lençol no varal.
    n = 9.6
    flap = band(noise(n), 90, 1300) * np.clip(np.sin(2 * np.pi * np.cumsum(2.3 * drift(n, 1.2, 0.5)) / RATE), 0, 1) ** 3
    save("sheet", unit(flap) * np.clip(drift(n, 0.6, 0.8), 0.1, 2), 0.5, loop=True)


# pessoa -> [altura da voz em Hz, aspereza, ar, tamanho da garganta (1 = adulto médio)]
PEOPLE = {"cida": (196, 0.10, 0.22, 1.10), "olivia": (178, 0.04, 0.38, 1.08), "teresa": (224, 0.03, 0.2, 1.16), "caio": (128, 0.05, 0.16, 0.98),
          "norberto": (96, 0.22, 0.3, 0.9), "simao": (88, 0.14, 0.42, 0.94)}
# Vogais por dois primeiros formantes, com um começo de consoante diferente.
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


house()
fire()
work()
voices()
print(len(list(OUT.glob("*.ogg"))), "sons em", OUT)
