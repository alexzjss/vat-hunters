"""Sons originais de Porto Amaro, sintetizados aqui (sem fontes externas): o papel molhado, o
obturador e a respiração presa dele, a frase que muitas vozes começam, o magnésio, o canal, a balsa
e o ar das duas margens. Usa as ferramentas dos outros gerar_audio_*.py sem refazer os sons deles.
Uso: python tools/gerar_audio_porto.py [vozes] (precisa de numpy, scipy e ffmpeg)."""

from pathlib import Path

HERE = Path(__file__).resolve().parent
source = (HERE / "gerar_audio_fantasma.py").read_text(encoding="utf-8")
exec(compile(source[:source.rindex("\nbreaths()\n")], "ferramentas", "exec"))
farm = (HERE / "gerar_audio_fazenda.py").read_text(encoding="utf-8")
exec(compile(farm[farm.index("def stick_slip"):farm.index("def house")], "madeira", "exec"))
mine = (HERE / "gerar_audio_mina.py").read_text(encoding="utf-8")
exec(compile(mine[mine.index("def grains"):mine.index("def rock")], "graos", "exec"))
ward = (HERE / "gerar_audio_hospital.py").read_text(encoding="utf-8")
exec(compile(ward[ward.index("def drops"):ward.index("def water")], "agua", "exec"))
OUT = HERE.parent / "game" / "assets" / "audio" / "porto"
rng = np.random.default_rng(1988)
RATES = RATE


# --- ele ---

def paper(seconds, rate, shape=None, wet=0.5):
    """Folha molhada que se descola: estalos miúdos que puxam, e um beijo d'água."""
    dry = unit(grains(seconds, rate, 900, 7800, 190, shape))
    tacky = unit(formant(stick_slip(seconds, 46, 120, 0.8), 1250, 420))
    return dry * 0.8 + wet * tacky * np.interp(t(seconds), *(shape or ([0, seconds], [1, 1]))) + wet * 0.35 * unit(drops(seconds, int(9 * seconds), 700, 2100, (0.02, 0.06)))


def shutter(tight=1.0):
    """Lâminas que abrem e fecham, com a mola atrás."""
    n = 0.5
    tick = lambda f: unit(band(noise(0.03), f, f * 2.6)) * np.exp(-t(0.03) * 210)
    spring = sum(np.sin(2 * np.pi * f * t(n)) * np.exp(-t(n) * d) * g for f, d, g in [(2140, 26, 0.5), (3380, 34, 0.3), (5210, 48, 0.2)])
    return mix(n, (0.0, tick(1700), 1.0), (0.012, tick(3100), 0.5), (0.075 * tight, tick(1400), 0.9), (0.084 * tight, tick(2600), 0.5), (0.0, spring, 0.16), (0.075, unit(under(noise(0.08), 320)) * np.exp(-t(0.08) * 50), 0.4))


def him():
    for i in range(3):
        n = 1.3 + 0.3 * i
        save(f"peel_{i + 1}", room(paper(n, 130, ([0, n * 0.25, n * 0.8, n], [0.1, 0.6, 1, 0])), 0.5, 0.2, 3200), 0.6)
    for i in range(3):
        save(f"shutter_{i + 1}", room(shutter(1 + 0.25 * i), 0.9, 0.3, 3400), 0.8)
    # Respira fundo, prende, e solta só quando ninguém olha.
    for i in range(2):
        n = 2.6
        draw = breath(0.9, SHUT) * curve(0.9, (0, 0), (0.7, 1), (0.9, 0))
        out = breath(0.8, OPEN) * curve(0.8, (0, 0.2), (0.15, 0.7), (0.8, 0))
        save(f"held_{i + 1}", room(mix(n, (0, draw, 0.8), (1.75 - 0.2 * i, out, 0.35)), 0.5, 0.2), 0.45)
    # Passo de quem anda de pés descalços no papel.
    for i in range(3):
        n = 0.4
        pad = unit(under(noise(n), 420)) * np.exp(-t(n) * 24)
        save(f"step_{i + 1}", room(mix(n, (0, pad, 1.0), (0.03, paper(0.3, 90, ([0, 0.3], [1, 0]), 0.3), 0.3)), 0.5, 0.2, 2400), 0.6)
    # O rosto cai: folhas de uma vez, e o ar preso que sai.
    n = 2.2
    save("unmask", room(mix(n, (0, paper(1.6, 420, ([0, 0.2, 1.2, 1.6], [0.2, 1, 0.7, 0])), 1.0), (0.1, unit(under(noise(1.2), 160)) * curve(1.2, (0, 0), (0.1, 1), (1.2, 0)), 0.6),
        (0.5, breath(1.2, OPEN) * curve(1.2, (0, 0), (0.3, 1), (1.2, 0)), 0.4)), 0.8, 0.3), 0.85)
    save("hurt", room(mix(1.9, (0, chorus(1.1, 1.35, 5, 0.2), 1.0), (0.1, paper(1.5, 380, ([0, 0.1, 1.5], [0.3, 1, 0])), 0.7)), 0.8, 0.3), 0.85)
    save("grab", room(mix(1.6, (0, unit(under(noise(0.5), 240)) * np.exp(-t(0.5) * 9), 1.0), (0.05, paper(1.3, 300, ([0, 0.2, 1.3], [0.5, 1, 0])), 0.8), (0.1, chorus(0.9, 0.9, 4, 0.1), 0.5)), 0.7, 0.25), 0.9)
    save("swing", room(unit(band(noise(0.5), 400, 3200)) * curve(0.5, (0, 0), (0.18, 1), (0.5, 0)) + 0.4 * paper(0.5, 200), 0.3, 0.15), 0.7)


PEOPLE = [(118, 0.94), (186, 1.1), (96, 0.9), (212, 1.14), (142, 1.0), (168, 1.06), (104, 0.96), (232, 1.18)]


def chorus(seconds, lift, count, spread):
    """Muitas bocas começam a mesma frase, cada uma a seu tempo, e nenhuma termina."""
    out = np.zeros(int(seconds * RATE))
    for k, (pitch, size) in enumerate(PEOPLE[:count]):
        late = rng.uniform(0, spread)
        long = (seconds - late) * rng.uniform(0.55, 0.85)
        said = []
        for (f1, f2), share in [((560, 1750), 0.28), ((350, 2100), 0.2), ((680, 1150), 0.3), ((420, 900), 0.22)]:
            n = max(0.05, long * share)
            glide = pitch * lift * np.interp(t(n), [0, n * 0.4, n], [0.96, 1.07, 0.98]) * drift(n, 12, 0.03)
            voice = throat(glottis(glide, 0.12) + 0.05 * noise(n)[: len(glide)], [(f1 * size, 95, 1.0), (f2 * size, 130, 0.5), (2600 * size, 240, 0.2)])
            said.append(unit(voice) * curve(n, (0, 0.15), (0.03, 1), (n * 0.8, 0.8), (n, 0.1)))
        x = np.concatenate(said)
        # Cortada seca, no meio.
        x[-int(0.012 * RATE):] *= np.linspace(1, 0, int(0.012 * RATE))
        i = int(late * RATE)
        m = min(len(x), len(out) - i)
        out[i:i + m] += x[:m] * rng.uniform(0.6, 1)
    return unit(out)


def voices():
    for i in range(3):
        n = 1.9
        save(f"warn_{i + 1}", room(mix(n, (0, chorus(1.7, 1.0 + 0.05 * i, 7, 0.35) * curve(1.7, (0, 0.3), (1.4, 1), (1.7, 1)), 1.0), (0, paper(1.7, 150, ([0, 1.7], [0.1, 1])), 0.35)), 0.25, 0.15), 0.85)
    save("rage", room(mix(2.4, (0, chorus(1.6, 1.25, 8, 0.25), 1.0), (0.1, chorus(1.5, 0.62, 5, 0.3), 0.7), (0, paper(1.8, 420, ([0, 0.3, 1.8], [0.4, 1, 0])), 0.5)), 1.1, 0.35), 0.95)
    for i in range(2):
        n = 2.4
        # Uma só voz tenta a frase de novo, baixo, de boca quase fechada.
        said = under(chorus(1.0, 1.0 + 0.2 * i, 1, 0.01), 900)
        save(f"murmur_{i + 1}", room(mix(n, (0, said, 0.8), (1.15, under(chorus(0.8, 1.06 + 0.2 * i, 1, 0.01), 900), 0.6)), 0.7, 0.3, 1600), 0.4)


# --- a última fotografia ---

def photograph():
    n = 2.8
    burst = unit(over(noise(0.5), 300)) * np.exp(-t(0.5) * 16)
    low = unit(under(noise(1.4), 130)) * np.exp(-t(1.4) * 4)
    fizz = unit(grains(2.0, 300, 2500, 9000, 300, ([0, 0.1, 2.0], [1, 0.8, 0])))
    save("magnesium", room(mix(n, (0, shutter(), 0.5), (0.03, burst, 1.0), (0.03, low, 0.9), (0.15, fizz, 0.3)), 1.4, 0.4, 3000), 0.98)
    n = 3.0
    down = np.sin(2 * np.pi * np.cumsum(np.interp(t(1.8), [0, 1.8], [118, 38])) / RATE) * curve(1.8, (0, 0.8), (1.8, 0))
    save("lights_out", room(mix(n, (0, unit(band(noise(0.05), 800, 4000)) * np.exp(-t(0.05) * 90), 0.8), (0.02, down, 0.7)), 1.2, 0.4, 1500), 0.8)
    save("lights_on", room(mix(1.4, (0, unit(band(noise(0.05), 900, 4200)) * np.exp(-t(0.05) * 90), 0.7), (0.03, np.sin(2 * np.pi * 100 * t(1.2)) * curve(1.2, (0, 0), (0.1, 0.5), (1.2, 0)), 0.6)), 0.8, 0.3), 0.55)
    save("load", room(mix(1.1, (0, grains(0.6, 260, 1800, 7000, 260), 1.0), (0.7, unit(knock(420, 0.25, 2400)), 0.6)), 0.4, 0.2), 0.6)
    save("easel", room(mix(1.5, (0, wood(stick_slip(1.1, 20, 32, 0.5), [(420, 60, 1.0), (980, 110, 0.5)]) * curve(1.1, (0, 0.3), (0.5, 1), (1.1, 0)), 0.7), (1.05, knock(150, 0.4), 0.8)), 0.6, 0.25), 0.6)
    for i in range(3):
        n = 1.7
        save(f"chair_{i + 1}", room(mix(n, (0, wood(stick_slip(1.2, 32 + 9 * i, 60, 0.45), [(310 + 40 * i, 50, 1.0), (760, 90, 0.6), (1700, 220, 0.25)]) * curve(1.2, (0, 0), (0.1, 1), (0.9, 0.8), (1.2, 0)), 1.0), (1.2, knock(120, 0.4), 0.5)), 1.2, 0.35, 1900), 0.75)


# --- a cidade ---

def town():
    for i in range(2):
        n = 1.8
        shards = unit(grains(1.5, 130, 2600, 11000, 120, ([0, 0.1, 1.5], [1, 0.8, 0])))
        rings = sum(np.sin(2 * np.pi * f * t(0.7)) * np.exp(-t(0.7) * 15) for f in rng.uniform(2200, 6400, 9))
        save(f"glass_{i + 1}", room(mix(n, (0, unit(band(noise(0.12), 700, 6000)) * np.exp(-t(0.12) * 40), 1.0), (0.02, shards, 0.8), (0.03, unit(rings), 0.35)), 1.3, 0.35, 3400), 0.9)
    n = 2.8
    blast = unit(band(noise(0.35), 90, 5200)) * np.exp(-t(0.35) * 17)
    echo = unit(band(noise(2.2), 90, 900)) * np.exp(-t(2.2) * 2.4)
    save("shotgun_far", room(mix(n, (0, blast, 1.0), (0.0, unit(under(noise(0.6), 120)) * np.exp(-t(0.6) * 9), 0.9), (0.09, echo, 0.35)), 1.8, 0.35, 1800), 0.97)
    save("cock", room(mix(0.8, (0, unit(band(noise(0.04), 900, 4200)) * np.exp(-t(0.04) * 120), 1.0), (0.22, unit(band(noise(0.05), 600, 3600)) * np.exp(-t(0.05) * 100), 0.9), (0.0, unit(formant(noise(0.25), 1500, 300)) * curve(0.25, (0, 0.2), (0.2, 0.5), (0.25, 0)), 0.3)), 0.6, 0.2), 0.7)
    # Portão da passarela: a cidade inteira ouve.
    n = 3.6
    hinge = sum(g * unit(formant(stick_slip(2.9, 70, 34, 0.35), f, w)) for f, w, g in [(540, 18, 1.0), (1130, 30, 0.7), (2280, 60, 0.35)])
    save("gate", room(mix(n, (0, hinge * curve(2.9, (0, 0), (0.3, 1), (2.3, 0.7), (2.9, 0)), 1.0), (2.9, knock(95, 0.5, 1400), 0.9)), 1.9, 0.45, 2400), 0.9)
    # Balsa: corda que corre na roldana e água na prancha.
    n = 10.6
    rope = np.zeros(int(n * RATE))
    for at in np.arange(0.2, n - 1.2, 1.3):
        pull = wood(stick_slip(0.9, 24, 44, 0.4), [(260, 40, 1.0), (690, 90, 0.5)]) * curve(0.9, (0, 0), (0.3, 1), (0.9, 0))
        i = int(at * RATE)
        rope[i:i + len(pull)] += pull
    lap = wash(n, 220, 1900, (0, 0.5), (n, 0.5)) * np.clip(drift(n, 1.4, 0.9), 0.1, 2)
    save("raft", room(0.8 * unit(rope) + 0.55 * unit(lap) + 0.25 * unit(drops(n, 60, 450, 1700)), 0.8, 0.25, 2400)[: int(n * RATE)], 0.6, loop=True)
    n = 2.4
    save("washed", room(mix(n, (0, unit(under(noise(0.9), 200)) * np.exp(-t(0.9) * 5), 1.0), (0, wash(n, 300, 4600, (0, 0), (0.06, 1), (0.9, 0.5), (n, 0)), 0.8), (0.2, unit(drops(2.0, 90, 450, 2300)), 0.5)), 1.1, 0.35), 0.9)
    for i in range(3):
        n = 2.6
        save(f"settle_{i + 1}", room(unit(wood(stick_slip(n, 7 + 3 * i, 15, 0.7), [(230 + 50 * i, 30, 1.0), (840, 90, 0.4)])) * curve(n, (0, 0), (0.6, 1), (1.8, 0.4), (n, 0)), 2.4, 0.5, 1400), 0.5)


def airs():
    n = 24.6
    swell = np.clip(np.sin(2 * np.pi * t(n) / 8.2), 0, 1) ** 1.6
    sea = unit(band(noise(n), 120, 1500)) * (0.25 + swell)
    wind = unit(formant(noise(n), 260, 40)) * drift(n, 0.5, 0.6)
    save("port_air", room(0.8 * sea + 0.22 * wind + 0.5 * unit(under(noise(n), 90)) * drift(n, 0.3, 0.4), 1.6, 0.35, 2200)[: int(n * RATE)], 0.5, loop=True)
    # Cabos dos barcos batendo no mastro, longe, sem compasso.
    bell = np.zeros(int(n * RATE))
    for at in np.sort(rng.uniform(0.5, n - 2, 16)):
        f = rng.choice([1180, 1420, 1610])
        x = sum(np.sin(2 * np.pi * f * r * t(0.9)) * np.exp(-t(0.9) * d) * g for r, d, g in [(1, 9, 1), (2.7, 16, 0.4)]) * rng.uniform(0.3, 1)
        i = int(at * RATE)
        bell[i:i + len(x)] += x
    save("masts", room(under(unit(bell), 2600), 2.4, 0.6, 2000)[: int(n * RATE)], 0.35, loop=True)
    n = 21.6
    save("square_air", room(0.7 * unit(under(noise(n), 120)) * drift(n, 0.4, 0.5) + 0.3 * unit(formant(noise(n), 190, 26)) * drift(n, 0.6, 0.7) + 0.1 * unit(band(noise(n), 300, 1200)) * swell[: int(n * RATE)], 1.8, 0.35, 1600)[: int(n * RATE)], 0.42, loop=True)
    n = 19.6
    # O covil: a lâmpada do estúdio e gente que tenta não respirar.
    hum = 0.5 * np.sin(2 * np.pi * 100 * t(n)) + 0.25 * np.sin(2 * np.pi * 200 * t(n)) + 0.1 * np.sin(2 * np.pi * 300 * t(n))
    hold = sum(unit(throat(noise(n), SHUT)) * np.clip(np.sin(2 * np.pi * t(n) / p + a), 0, 1) ** 9 * g for p, a, g in [(6.1, 0, 0.6), (7.4, 2, 0.5), (5.3, 4, 0.4)])
    save("lair_air", room(0.3 * hum * drift(n, 3, 0.15) + 0.5 * hold + 0.5 * unit(under(noise(n), 80)), 0.9, 0.3, 1600)[: int(n * RATE)], 0.45, loop=True)


# pessoa -> [altura da voz em Hz, aspereza, ar, tamanho da garganta]
CAST = {"lurdes": (192, 0.08, 0.34, 1.1), "moraes": (172, 0.1, 0.2, 1.08), "otavio": (112, 0.14, 0.3, 0.95), "evaristo": (92, 0.28, 0.26, 0.9), "irene": (208, 0.06, 0.4, 1.12),
        "nico": (136, 0.07, 0.36, 1.0), "rosalia": (180, 0.2, 0.42, 1.09), "vilma": (214, 0.08, 0.26, 1.13), "graca": (164, 0.13, 0.18, 1.05), "donato": (98, 0.2, 0.2, 0.9),
        "celso": (126, 0.06, 0.18, 0.97), "zeca": (118, 0.1, 0.3, 0.98), "jonas": (122, 0.05, 0.16, 0.97)}
MOUTHS = [((700, 1200), "m"), ((420, 1950), "t"), ((320, 780), "n"), ((520, 1750), "r"), ((620, 1050), "b"), ((300, 2200), "s")]


def people():
    """Sílabas abafadas, sem palavra, como nos outros casos. `liso` é a cópia: a mesma garganta, sem
    aspereza, sem ar e sem nenhum tremor, com todas as sílabas do mesmo tamanho."""
    for who, (pitch, rough, air, size) in CAST.items():
        for smooth in ((False, True) if who in ("lurdes", "moraes", "otavio", "vilma", "rosalia") else (False,)):
            for i, ((f1, f2), start) in enumerate(MOUTHS):
                n = 0.22 if smooth else 0.2 + 0.03 * (i % 3)
                glide = pitch * np.interp(t(n), [0, 0.05, n], [0.99, 1.02, 0.97] if smooth else [0.94, 1.05, 0.9])
                if not smooth:
                    glide = glide * drift(n, 14, 0.015 + rough * 0.1)
                shape = [(f1 * size, 95, 1.0), (f2 * size, 130, 0.55), (2600 * size, 240, 0.22), (3500 * size, 320, 0.1)]
                voice = throat(glottis(glide, 0.0 if smooth else rough) + (0.015 if smooth else air * 0.12) * noise(n)[: len(glide)], shape)
                body = unit(voice) * curve(n, (0, 0), (0.035, 1), (n * 0.6, 0.85 if smooth else 0.8), (n, 0))
                onset = {"m": unit(under(voice, 420)) * curve(n, (0, 0.8), (0.06, 0)), "n": unit(under(voice, 600)) * curve(n, (0, 0.8), (0.05, 0)),
                         "t": unit(over(noise(n), 2500)) * curve(n, (0, 0.5), (0.02, 0)), "s": unit(over(noise(n), 4000)) * curve(n, (0, 0.35), (0.07, 0)),
                         "b": unit(under(noise(n), 300)) * curve(n, (0, 0.9), (0.03, 0)), "r": body * 0.4 * (np.sin(2 * np.pi * 26 * t(n)) > 0) * curve(n, (0, 1), (0.08, 0))}[start]
                save(f"voz_{who}{'_liso' if smooth else ''}_{i + 1}", room(under(body + onset[: len(body)], 3200), 0.12, 0.12, 2400), 0.7)


ONLY = set(__import__("sys").argv[1:])
if ONLY == {"vozes"}:
    people()
    raise SystemExit("OK vozes")
him()
voices()
photograph()
town()
airs()
people()
print("OK porto")
