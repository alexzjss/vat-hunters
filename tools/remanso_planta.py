"""Desenha docs/secoes/C5_planta.jpg e imprime distâncias. Uso: python tools/remanso_planta.py (precisa de numpy e matplotlib)."""
import json, zlib
from pathlib import Path
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle, Circle, Polygon

R = Path(__file__).resolve().parents[1]
W = R / "game/assets/world"
INK, PAPER, WATER, LAND = "#24211d", "#e8e0cd", "#8fb0bb", "#cbd0bd"
RED, LAIR, OPEN, SHUT, HOME, DIRT = "#b03a26", "#d9b8c4", "#f3ecdc", "#a59d8e", "#9db59a", "#a98a63"
CX, CZ = -1250, 1420
WALK, DRIVE = 4.1, 8.6  # m/s: passo normal; uns 31 km/h na terra, à noite
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 9, "text.color": INK})
fig = plt.figure(figsize=(21, 13.2), facecolor=PAPER)


def label(ax, x, y, t, **k):
    plain = k.pop("plain", False)
    k = {"ha": "center", "va": "center", "weight": "bold", "fontsize": 9, **k}
    ax.text(x, y, t, **k, bbox=None if plain else dict(fc=PAPER, ec="none", alpha=.85, pad=1.4), zorder=14)


def head(ax, t, s):
    ax.set_title(t, loc="left", fontsize=17, weight="bold", pad=26)
    ax.text(0, 1.01, s, transform=ax.transAxes, fontsize=10.5, va="bottom")
    ax.set_xticks([]); ax.set_yticks([])


def smooth(pts, n=24):
    p = np.array(pts, float); m = len(p); out = []
    for i in range(m):
        a, b, c, d = p[i - 1], p[i], p[(i + 1) % m], p[(i + 2) % m]
        for t in np.linspace(0, 1, n, endpoint=False):
            out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(out + [out[0]])


LOOP = [(116, 82), (133, 42), (126, -5), (133, -52), (117, -95), (106, -132), (62, -150), (12, -138), (-38, -147), (-92, -124),
        (-128, -88), (-143, -46), (-140, 2), (-150, 44), (-128, 88), (-92, 116), (-48, 110), (-8, 126), (44, 118), (84, 110)]
loop = smooth(LOOP)
length = np.hypot(*np.diff(loop, axis=0).T).sum()
along = np.r_[0, np.cumsum(np.hypot(*np.diff(loop, axis=0).T))]


def at(p): return along[np.hypot(*(loop - p).T).argmin()]


CURVE, GATE, BRIDGE, MILL, TOWN = map(np.array, ((-128, 88), (-142, -20), (110, -116), (133, -60), (130, 20)))
CAR = np.array((38, 19))

# 1. De cima (metros a partir do centro do caso; norte em cima)
a = fig.add_axes([.02, .04, .60, .88], facecolor=LAND)
head(a, "Remanso Fundo", "Norte em cima, relevo e rio de verdade. O circuito, o braço do remanso e a entrada da cidade são pedidos à B1.")
h = np.frombuffer(zlib.decompress((W / "alkor_height.bin").read_bytes()), "f4").reshape(2001, 2001)
xs = np.arange(CX - 230, CX + 231, 2); zs = np.arange(CZ - 200, CZ + 201, 2)
hh = h[((zs + 2000) // 2)[:, None], ((xs + 2000) // 2)[None, :]]
a.contour(xs - CX, -(zs - CZ), hh, levels=range(2, 30, 2), colors="#9aa08a", linewidths=.7, zorder=1)
baked = json.loads((W / "alkor_baked.json").read_text())
rv = np.array(baked["river"])
a.plot(rv[:, 0] - CX, -(rv[:, 2] - CZ), c="#5b7d88", lw=35, zorder=2); a.plot(rv[:, 0] - CX, -(rv[:, 2] - CZ), c=WATER, lw=32, zorder=2.1); a.plot([150, 176], [-112, -112], c=WATER, lw=28, zorder=2.15, solid_capstyle="butt")
cove = np.array([(172, -96), (140, -100), (112, -104), (84, -98), (58, -96), (38, -106), (40, -122), (64, -130), (92, -127), (114, -126), (142, -124), (176, -126)], float)
a.add_patch(Polygon(cove, fc=WATER, ec="#5b7d88", lw=1.5, zorder=2.05))
for r in baked["roads"]:
    if "case_05_mulher_de_branco" in (r["from"], r["to"]):
        p = np.array(r["points"]); a.plot(p[:, 0] - CX, -(p[:, 2] - CZ), c="#8b6a45", lw=9, zorder=3, solid_capstyle="round")
a.add_patch(Circle((0, 0), 145, fill=False, ec=RED, lw=1.3, ls=(0, (6, 4)), zorder=2.6))
label(a, 0, -166, "em tracejado, o círculo de hoje (145 m)", fontsize=8, color=RED)
a.plot([120, 108], [90, 93], c="#8b6a45", lw=9, zorder=3); a.plot(*loop.T, c="#6d5233", lw=12, zorder=4); a.plot(*loop.T, c=DIRT, lw=9.5, zorder=4.1)
a.plot([-62, 128], [20, 20], c="#8f8878", lw=9, zorder=3.8, solid_capstyle="round")
a.plot([-62, -98, -137], [20, 4, -16], c="#8f8878", lw=2.5, ls=":", zorder=3.8); label(a, -100, 16, "trilha a pé, só de dia", fontsize=7.8)
a.plot([-143, -166], [-20, -20], c="#8f8878", lw=6, zorder=3.8)
b0 = loop[np.hypot(*(loop - (113, -104)).T).argmin()]; b1 = loop[np.hypot(*(loop - (107, -128)).T).argmin()]
a.plot(*np.array([b0, b1]).T, c="#7a4a33", lw=13, zorder=5)


def house(x, y, w, d, c, t, side=None):
    a.add_patch(Rectangle((x, y), w, d, fc=c, ec=INK, lw=2.2 if c != SHUT else 1.2, zorder=8))
    if side: label(a, x + w / 2, y + (d + 6 if side > 0 else -6), t, fontsize=7.4, plain=True)
    else: label(a, x + w / 2, y + d / 2, t, fontsize=7.4, plain=True)


N, S = 25.5, 14.5  # bordas da rua
NORTH = [(-60, 13, 8, OPEN, "ESCOLA\nMarina "), (-41, 10, 7.5, OPEN, "CLÍNICA\nDr. Sales"), (-26, 9, 7.5, SHUT, "casa"), (-10, 10.4, 8.5, OPEN, "ARMAZÉM\nOdete"), (16, 9, 8, SHUT, "oficina")]
SOUTH = [(-60, 9.8, 7.5, OPEN, "CASA DE\nGENÉSIO"), (-44, 9, 7.5, SHUT, "casa"), (-30, 9, 7.5, SHUT, "casa"), (-14, 10, 8, OPEN, "DELEGACIA\nQueiroz")]
for x, w, d, c, t in NORTH: house(x, N, w, d, c, t, 1)
for x, w, d, c, t in SOUTH: house(x, S - d, w, d, c, t, -1)
a.add_patch(Rectangle((4, -5.5), 18, 15, fill=False, ec=INK, lw=1.3, ls="--", zorder=8))
for i in range(3): a.add_patch(Rectangle((6 + i * 5.2, -2), 2.6, 5.4, fc=LAIR, ec=INK, zorder=9))
label(a, 33, 0, "pátio dos\n3 carros", fontsize=7.8, plain=True)
house(-66, 52, 8, 13, SHUT, "", None); label(a, -62, 71, "CAPELA", fontsize=7.8, plain=True)
for x in (-71, -75): a.add_patch(Circle((x, 58), 1.3, fc=RED, ec=INK, zorder=9))
label(a, -88, 64, "duas pedras\nsem nome", fontsize=7.8, color=RED)
a.plot([-56, -60], [22, 52], c="#8f8878", lw=2.5, ls=":", zorder=3.7)
a.add_patch(Circle((8, 20), 2, fc="#8a8f90", ec=INK, zorder=9)); label(a, 9, 32, "busto", fontsize=7.8, plain=True)
a.add_patch(Rectangle((CAR[0] - 2.5, CAR[1] + 2), 5, 2.4, fc=INK, zorder=9)); label(a, 47, 31, "Maverick\n(vaga e recuo)", fontsize=8)
house(-179, -26.5, 12, 13, HOME, "", None); label(a, -173, -36, "CASARÃO\nDOS VIDAL", fontsize=8.5)
a.add_patch(Rectangle((-146.5, -27), 2.6, 5, fc=LAIR, ec=INK, zorder=9)); label(a, -122, -30, "portão e\ncarro de Valter", fontsize=7.8, color=RED)
house(141, -84, 13, 22, OPEN, "", None); label(a, 166, -58, "SERRARIA\n(Augusto)", fontsize=8.5)
for (x, y), t, dx, dy in (((110, -116), "sob a PONTE", -30, -8), ((157, -88), "RODA\nD'ÁGUA", 22, 2), ((50, -113), "BARCO virado,\nperto do corpo de Valter", -8, 18)):
    a.add_patch(Circle((x, y), 4, fc=LAIR, ec=RED, lw=2, zorder=10)); label(a, x + dx, y + dy, t, fontsize=8)
a.add_patch(Circle(CURVE, 5, fc="white", ec=RED, lw=2.5, zorder=12)); label(a, -150, 104, "A CURVA\nonde ela espera", fontsize=10, color=RED)
trail = np.array([GATE + (4, -6), (-118, -58), (-78, -82), (-34, -98), (8, -104), (38, -112)], float)
a.plot(*trail.T, c="#2f5d6b", lw=2.2, ls=(0, (1, 3)), zorder=6); label(a, -62, -100, "rastro molhado", fontsize=8, color="#2f5d6b")
label(a, 84, 143, "Fazenda\nVale Frio", fontsize=8.5); label(a, 196, 86, "ponte do Rio Remanso\ne Encruzilhada Sul", fontsize=8.5)
label(a, 194, -132, "RIO\nREMANSO", fontsize=11, color="white", plain=True); label(a, 76, -113, "remanso", fontsize=8, color="white", plain=True)
i = len(loop) // 2 + 60
for k in (30, 150, 260, 380, 440):
    p, q = loop[k], loop[k + 2]; a.annotate("", q, p, arrowprops=dict(arrowstyle="-|>", color=PAPER, lw=2.2, mutation_scale=17), zorder=7)
a.plot([-195, -145], [-158, -158], c=INK, lw=4, zorder=9); a.text(-170, -154, "50 m", ha="center", weight="bold", zorder=9)
a.set_xlim(-200, 222); a.set_ylim(-172, 155); a.set_aspect("equal")

# 2. O térreo do casarão
c = fig.add_axes([.645, .565, .335, .335], facecolor=PAPER)
head(c, "O casarão, térreo", "13 x 12 m, dois andares e uma torre.")
c.add_patch(Rectangle((0, 0), 13, 12, fc=OPEN, ec=INK, lw=4))
c.add_patch(Rectangle((5.2, 7.9), 3.6, 4.1, fc=LAIR, ec=RED, lw=3, zorder=3))
label(c, 7, 9.9, "QUARTO DE\nCOSTURA\nmurado", color=RED, fontsize=9, plain=True)
for s in ([(0, 7.9), (13, 7.9)], [(5.2, 7.9), (5.2, 12)], [(8.8, 7.9), (8.8, 12)], [(0, 6.3), (2, 6.3)], [(3.2, 6.3), (7.2, 6.3)], [(8.4, 6.3), (10.4, 6.3)], [(11.6, 6.3), (13, 6.3)], [(5.6, 0), (5.6, 2.2)], [(5.6, 3.5), (5.6, 6.3)], [(9, 0), (9, 2.2)], [(9, 3.5), (9, 6.3)]):
    c.plot(*np.array(s).T, c=INK, lw=3, zorder=4)
for x in (3.9, 9.4): c.plot([x, x + 1.1], [7.9, 7.9], c=PAPER, lw=5, zorder=5)
for x, col in ((1.6, WATER), (3.6, WATER), (6.5, RED), (10.4, WATER)): c.plot([x, x + 1.1], [12, 12], c=col, lw=8, zorder=6)
label(c, 2.5, 10, "sala de música", plain=True); label(c, 11, 10, "escritório", plain=True); label(c, 2.8, 3.3, "sala de jantar\ne cozinha", plain=True)
label(c, 7.3, 1.2, "entrada", plain=True); label(c, 11, 3, "escada, e em cima:\nquarto montado,\nbanheiro,\nquarto do casal", plain=True, fontsize=7.2)
label(c, 2.2, 7.1, "corredor: 17 passos", plain=True, fontsize=7.6)
c.plot([6.6, 8], [0, 0], c=RED, lw=8, zorder=6); label(c, 7.3, -.75, "porta, virada para o portão (leste)", fontsize=8, plain=True)
c.annotate("", (7, 7.7), (7.3, .5), arrowprops=dict(arrowstyle="-|>", color=RED, lw=2.5, ls="--"), zorder=7); label(c, 8.15, 5.1, "a\nperse-\nguição", color=RED, fontsize=7.6, plain=True)
label(c, 7, 12.75, "quatro janelas por fora; a vermelha não existe por dentro", fontsize=8.5, color=RED, plain=True)
c.set_xlim(-.6, 13.6); c.set_ylim(-1.3, 13.3); c.set_aspect("equal")

# 3. Distâncias, a noite e a legenda
x0 = .645


def road(p, q):
    d = abs(at(p) - at(q)); return min(d, length - d)


def clock(s): return f"{int(s) // 60}:{int(s) % 60:02d}"


street = NORTH[-1][0] + NORTH[-1][1] - NORTH[0][0]
rows = [("Volta inteira, de carro", length, DRIVE), ("Curva ao portão, pelo caminho curto", road(CURVE, GATE), DRIVE),
        ("Curva ao portão, pelo caminho dela", length - road(CURVE, GATE), 12.5), ("Maverick à serraria, de carro", TOWN[0] - CAR[0] + road(TOWN, MILL), DRIVE),
        ("Rua da cidade, de ponta a ponta", street, WALK), ("Cidade ao casarão, pela trilha", np.hypot(36, 16) + np.hypot(39, 20) + 24, WALK),
        ("Rastro: do portão ao corpo", np.hypot(*np.diff(trail, axis=0).T).sum(), WALK)]
fig.text(x0, .515, "Distâncias", fontsize=17, weight="bold")
for i, (t, m, v) in enumerate(rows):
    y = .488 - i * .021
    fig.text(x0, y, t, fontsize=10.5); fig.text(x0 + .225, y, f"{m:.0f} m", fontsize=10.5, ha="right"); fig.text(x0 + .27, y, clock(m / v), fontsize=10.5, ha="right", weight="bold")
    print(f"| {t} | {m:.0f} m | {clock(m / v)} |")
fig.text(x0, .315, "A noite", fontsize=17, weight="bold")
for i, (b, tx) in enumerate([("Ato 1", "ela pede carona na curva; buscar sal, marreta e o que as meninas deixaram"), ("Ato 2", "Augusto morre na serraria; ela troca de lugar com um de vocês"), ("Ato 3", "dizer sim: a volta inteira com ela, o portão, a casa, a parede"), ("A pé", "a névoa devolve à cidade: na estrada, só de carro")]):
    fig.text(x0, .287 - i * .023, b, fontsize=10.5, weight="bold", color=RED); fig.text(x0 + .04, .287 - i * .023, tx, fontsize=10.5)
for i, (col, tx) in enumerate([(OPEN, "prédio aberto"), (HOME, "casarão, aberto e contínuo"), (LAIR, "covil sorteado, ou carro de um morto"), (SHUT, "só por fora"), (DIRT, "circuito de terra (novo)"), (WATER, "rio e remanso")]):
    X, Y = x0 + (i % 2) * .17, .165 - (i // 2) * .03
    fig.patches.append(Rectangle((X, Y - .006), .011, .014, transform=fig.transFigure, fc=col, ec=INK)); fig.text(X + .016, Y, tx, va="center", fontsize=10)
fig.savefig(R / "docs/secoes/C5_planta.jpg", dpi=105, facecolor=PAPER, pil_kwargs={"quality": 88})
