"""Desenha docs/secoes/C4_planta.jpg. Uso: python tools/porto_planta.py (precisa de numpy e matplotlib)."""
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
GOLD, RED, LAIR, OPEN, SHUT, HOME = "#e0a92e", "#b03a26", "#d9b8c4", "#f3ecdc", "#a59d8e", "#9db59a"
CX, CZ = 1530, 1050
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 9, "text.color": INK})
fig = plt.figure(figsize=(21, 15), facecolor=PAPER)


def label(ax, x, y, t, **k):
    plain = k.pop("plain", False)
    k = {"ha": "center", "va": "center", "weight": "bold", "fontsize": 9, **k}
    ax.text(x, y, t, **k, bbox=None if plain else dict(fc=PAPER, ec="none", alpha=.85, pad=1.4), zorder=14)


def head(ax, t, s):
    ax.set_title(t, loc="left", fontsize=17, weight="bold", pad=26)
    ax.text(0, 1.01, s, transform=ax.transAxes, fontsize=10.5, va="bottom")
    ax.set_xticks([]); ax.set_yticks([])


# 1. De cima (metros a partir do centro do caso; norte em cima)
a = fig.add_axes([.02, .04, .60, .88], facecolor=LAND)
head(a, "Porto Amaro", "Norte em cima. Salas menores e prédios juntos desde 01/01/2027; margens, canal, passagens e funções iguais. Em pontilhado, a costa antiga.")
h = np.frombuffer(zlib.decompress((W / "alkor_height.bin").read_bytes()), "f4").reshape(2001, 2001)
xs = np.arange(CX - 190, CX + 241, 2); zs = np.arange(CZ - 170, CZ + 171, 2)
hh = h[((zs + 2000) // 2)[:, None], ((xs + 2000) // 2)[None, :]]
a.contourf(xs - CX, -(zs - CZ), hh, levels=[-99, 0], colors=[WATER], zorder=1)
a.contour(xs - CX, -(zs - CZ), hh, levels=[0], colors="#3f6d7b", linewidths=1.6, linestyles=":", zorder=3)
a.add_patch(Polygon([(185, 165), (160, 120), (118, 88), (109, 60), (108, -20), (112, -60), (120, -100), (122, -140), (190, -165)], fc=WATER, ec="#5b7d88", lw=1.6, zorder=2))
for r in json.loads((W / "alkor_baked.json").read_text())["roads"]:
    if "case_04_porto_amaro" in (r["from"], r["to"]):
        p = np.array(r["points"])
        a.plot(p[:, 0] - CX, -(p[:, 2] - CZ), c="#8b6a45" if r["from"] == "J" else "#4b4a49", lw=10, zorder=3, solid_capstyle="round")
a.add_patch(Circle((0, 0), 150, fill=False, ec=RED, lw=1.8, ls=(0, (6, 4)), zorder=4))
mid = np.array([(18, 112), (22, 70), (20, 30), (24, -10), (34, -50), (62, -96), (104, -136), (150, -160)], float)
t = np.linspace(0, 7, 120); mid = np.c_[np.interp(t, range(8), mid[:, 0]), np.interp(t, range(8), mid[:, 1])]
d = np.gradient(mid, axis=0); n = np.c_[-d[:, 1], d[:, 0]] / np.hypot(*d.T)[:, None]
half = np.linspace(8, 13, 120)[:, None]
a.add_patch(Polygon(np.r_[mid + n * half, (mid - n * half)[::-1]], fc=WATER, ec="#5b7d88", lw=1.5, zorder=4))
# ruas
for pts, w in (([(-142, 66), (-112, 54), (-84, 40), (-50, 30), (-50, 8)], 9), ([(-50, 84), (-50, -72)], 8), ([(-50, 8), (62, 8)], 8), ([(62, 82), (62, -48)], 8)):
    a.plot(*np.array(pts).T, c="#8f8878", lw=w, zorder=3.5, solid_capstyle="round")
a.add_patch(Rectangle((11, 4), 24, 8, fc="#b7c6c6", ec=INK, lw=1, ls=":", zorder=5))
label(a, 24, -6, "RUA BAIXA\nsome na maré", fontsize=8.5, color="#2f5d6b")
a.plot([6, 36], [56, 56], c="#7a4a33", lw=6, zorder=6); a.add_patch(Rectangle((35, 52), 2, 8, fc=RED, ec=INK, zorder=7))
label(a, 21, 65, "PASSARELA\nportão do lado do porto", fontsize=8.5)
a.plot([20, 52], [-50, -50], c=INK, lw=1.3, zorder=6); a.add_patch(Rectangle((30, -53), 7, 6, fc="#7a4a33", ec=INK, zorder=7))
label(a, 36, -62, "BALSA DE CABO", fontsize=8.5)


def house(x, y, w, d, c, t, **k):
    a.add_patch(Rectangle((x, y), w, d, fc=c, ec=INK, lw=2.2 if c != SHUT else 1.2, zorder=8))
    if w > 11: label(a, x + w / 2, y + d / 2, t, fontsize=7, plain=True)
    # Casa pequena: o nome fica ao lado, do lado oposto ao da rua.
    elif x in (-44, 68.2): label(a, x + w + 1, y + d / 2, t.replace("\n", ", "), fontsize=7, ha="left", plain=True)
    else: label(a, x - 1, y + d / 2, t.replace("\n", ", "), fontsize=7, ha="right", plain=True)
# x e y do canto, medidas reais (port_map.gd e port_fit.gd)
house(-44, 11, 8.5, 10.4, OPEN, "LANCHONETE\nLurdes", s=6.2)
house(-44, 23.2, 7, 10.8, OPEN, "FARMÁCIA\nOtávio", s=6.2)
house(-64, 10.9, 8, 10.2, OPEN, "DELEGACIA\nMoraes", s=6.2)
house(-44, -13.7, 21.9, 14.2, LAIR, "CINEMA\nCelso", s=6.2)
house(-63.25, -22.9, 7.25, 9.8, HOME, "CASA DE JONAS", s=6.2)
house(-64, -35.8, 8, 10.6, OPEN, "CASA DE NICO", s=6.2)
house(-44, 36.5, 7.5, 9, SHUT, "Vilma", s=6.2)
house(-63.5, 36.5, 7.5, 9, SHUT, "Rosália", s=6.2)
house(-44, -25.5, 7.5, 9, SHUT, "fechada", s=6.2)
house(68.2, 12.5, 20.8, 15, LAIR, "FRIGORÍF.\nGraça", s=6.2)
house(68.2, -7.35, 16.2, 12.7, LAIR, "ESTÚDIO", s=6.2)
house(44.9, -17.35, 12.5, 10.7, OPEN, "GALPÃO\nRedes", s=6.2)
house(49.9, 31.5, 7.5, 9, SHUT, "Donato", s=6.2)
house(68.2, 29.5, 7.5, 9, SHUT, "fechado", s=6.2)
house(49.9, 17.5, 7.5, 9, SHUT, "fechado", s=6.2)
house(68.2, -18.5, 7.5, 9, SHUT, "fechado", s=6.2)
a.plot([104, 104], [66, -22], c="#7a4a33", lw=9, zorder=6)
for y in (52, 20, -12): a.plot([104, 138], [y, y], c="#7a4a33", lw=6, zorder=6)
label(a, 122, 36, "CAIS\ne barcos", fontsize=8.5)
a.add_patch(Rectangle((-63, -6), 9, 5, fc=INK, zorder=9)); label(a, -58, -9, "Maverick", fontsize=8.5)
label(a, -60, 3, "PRAÇA", fontsize=10)
a.add_patch(Rectangle((-95, -19), 22, 22, fill=False, ec=INK, lw=1.3, ls="--", zorder=8))
for i in range(3):
    for j in range(2): a.plot([-90 + i * 6] * 2, [-13 + j * 7, -9 + j * 7], c=INK, lw=2.5, zorder=9)
label(a, -86, -24, "CEMITÉRIO (Zeca)", fontsize=8.5)
for x, y in ((18, -24), (16, -32), (21, -38)): a.add_patch(Circle((x, y), 1.4, fc=RED, ec=INK, zorder=9))
label(a, 0, -36, "os dois rastros\nna lama", fontsize=8.5, color=RED)
label(a, -148, 120, "Posto\ne São Lázaro", fontsize=8.5); label(a, -140, -70, "Encruzilhada\nSul", fontsize=8.5)
label(a, 150, -60, "MAR", fontsize=20, color="white", plain=True)
label(a, -50, 112, "margem da PRAÇA, 9 prédios", fontsize=11, color=RED); label(a, 82, 112, "margem do PORTO, 7 prédios", fontsize=11, color=RED)
a.plot([105, 155], [-150, -150], c="white", lw=4, zorder=9); a.text(130, -146, "50 m", ha="center", weight="bold", color="white", zorder=9)
a.set_xlim(-165, 165); a.set_ylim(-158, 158); a.set_aspect("equal")

# 2. Corte do canal
c = fig.add_axes([.64, .70, .345, .20], facecolor="#cdd3d6")
head(c, "O canal, em corte", "De dia atravessa-se a pé. À noite a maré separa a dupla.")
ground = [(0, 0), (0, 6), (34, 6), (44, .6), (62, .6), (70, 3), (104, 3), (104, 0)]
c.add_patch(Rectangle((36, .2), 34, 2.6, fc=WATER, alpha=.9, zorder=2)); c.add_patch(Polygon(ground, fc="#8d8571", ec=INK, lw=2, zorder=3))
c.plot([36, 70], [2.8, 2.8], c="#2f5d6b", lw=2, ls="--", zorder=4); label(c, 53, 1.7, "maré da noite", plain=True, fontsize=8.5)
label(c, 53, .25, "rua baixa", plain=True, fontsize=7.6)
c.plot([34, 70], [6.3, 4.6], c="#7a4a33", lw=4, zorder=5)
c.add_patch(Polygon([(26, 7.6), (88, 4.0), (88, 6.4)], fc=GOLD, alpha=.35, zorder=2)); label(c, 58, 7.6, "a lanterna atravessa: o sinal", fontsize=8.5)
for x, y in ((25, 6), (88, 3)): c.add_patch(Rectangle((x - .9, y), 1.8, 2.1, fc=RED, ec=INK, zorder=6))
label(c, 12, 7.4, "PRAÇA, 6 m", fontsize=9); label(c, 96, 7.4, "PORTO, 3 m", fontsize=9)
c.set_xlim(0, 104); c.set_ylim(0, 9)

# 3. O estúdio do covil
s = fig.add_axes([.64, .385, .345, .235], facecolor=PAPER)
head(s, "A última fotografia", "O mesmo estúdio, montado no covil sorteado. Uns 14 x 9 m.")
s.add_patch(Rectangle((0, 0), 14, 9, fc="#cfc6b2", ec=INK, lw=3)); s.add_patch(Rectangle((1.5, 8.2), 11, .5, fc=WATER, ec=INK)); label(s, 7, 7.75, "fundo de mar pintado", fontsize=8.5, plain=True)
for i, x in enumerate((2.6, 4.8, 7, 9.2, 11.4)):
    s.add_patch(Circle((x, 6.4), .55, fc=RED if i == 3 else OPEN, ec=INK, lw=1.8, zorder=5))
label(s, 7, 5.3, "cinco na fila, o mesmo rosto: gente de máscara, manequim e ele", fontsize=8.5, plain=True)
s.add_patch(Rectangle((8.9, 3.9), .9, .3, fc=GOLD, ec=INK, zorder=5)); label(s, 11.6, 4.05, "retrato no cavalete", fontsize=8.5, plain=True)
s.add_patch(Polygon([(7, 1.7), (2, 6.9), (12, 6.9)], fc=GOLD, alpha=.22, zorder=2)); s.add_patch(Rectangle((6.6, 1.2), .8, .7, fc=INK, zorder=5)); label(s, 7, .6, "câmera de tripé e magnésio", fontsize=8.5, plain=True)
s.add_patch(Rectangle((-.15, 1.6), .3, 1.8, fc=RED, ec=INK)); label(s, 1.4, 2.5, "porta\nlateral", fontsize=8.2, plain=True)
s.add_patch(Rectangle((13.85, 1.6), .3, 1.8, fc=RED, ec=INK)); label(s, 12.7, 2.5, "porta da\nfrente", fontsize=8.2, plain=True)
s.set_xlim(-.5, 14.5); s.set_ylim(-.4, 9.2); s.set_aspect("equal")

# 4. A noite e a legenda
x0 = .64
fig.text(x0, .335, "A noite", fontsize=17, weight="bold")
for i, (b, tx) in enumerate([("Ato 1", "cada um numa margem: um acha o covil, o outro busca retrato e magnésio"), ("Ato 2", "soltar originais; atravessar a cidade armada; reencontrar-se e fazer o sinal"), ("Ato 3", "juntos no covil: achar o falso e fotografá-lo até o último rosto"), ("Solo", "uma margem por vez; ele repete o caminho que você fez")]):
    fig.text(x0, .305 - i * .024, b, fontsize=10.5, weight="bold", color=RED); fig.text(x0 + .04, .305 - i * .024, tx, fontsize=10.5)
for i, (col, tx) in enumerate([(OPEN, "prédio aberto"), (LAIR, "aberto, covil sorteado (um dos três)"), (HOME, "casa do crime, aberta"), (SHUT, "só por fora; morador na porta"), (RED, "portão, porta ou ponto de cena"), (WATER, "mar e canal")]):
    X, Y = x0 + (i % 2) * .17, .185 - (i // 2) * .03
    fig.patches.append(Rectangle((X, Y - .006), .011, .014, transform=fig.transFigure, fc=col, ec=INK)); fig.text(X + .016, Y, tx, va="center", fontsize=10)
fig.savefig(R / "docs/secoes/C4_planta.jpg", dpi=105, facecolor=PAPER, pil_kwargs={"quality": 88})
