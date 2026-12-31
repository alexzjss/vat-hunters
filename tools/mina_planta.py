"""Desenha docs/secoes/C2_planta.jpg. Uso: python tools/mina_planta.py (precisa de numpy e matplotlib)."""
import json, zlib
from pathlib import Path
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle, Circle, Polygon

R = Path(__file__).resolve().parents[1]
W = R / "game/assets/world"
INK, PAPER, SNOW = "#24211d", "#e8e0cd", "#dfe3e2"
WOOD, DARK, RED, GOLD, BLUE, TREE = "#7a4a33", "#5c554c", "#b03a26", "#e0a92e", "#6fa3b8", "#5f7a63"
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 9, "text.color": INK})
fig = plt.figure(figsize=(21, 13.2), facecolor=PAPER)


def label(ax, x, y, t, **k):
    plain = k.pop("plain", False)
    k = {"ha": "center", "va": "center", "weight": "bold", "fontsize": 9, **k}
    ax.text(x, y, t, **k, bbox=None if plain else dict(fc=ax.get_facecolor(), ec="none", alpha=.78, pad=1.2), zorder=9)


def box(ax, x, y, w, h, c, **k):
    ax.add_patch(Rectangle((x - w / 2, y - h / 2), w, h, fc=c, ec=INK, lw=1.4, zorder=5, **k))


def head(ax, t, s):
    ax.set_title(t, loc="left", fontsize=17, weight="bold", pad=20)
    ax.text(0, 1.008, s, transform=ax.transAxes, fontsize=10, va="bottom")
    ax.set_xticks([]); ax.set_yticks([])


# 1. O lugar (metros a partir do centro do caso; norte em cima)
a = fig.add_axes([.02, .33, .46, .59], facecolor=SNOW)
head(a, "Mina do Corvo", "Norte em cima. Relevo e estrada da B1; as três alturas são um pedido a ela.")
road = json.loads((W / "alkor_baked.json").read_text())["roads"]
for r in road:
    if "case_02_galeria_fechada" in (r["from"], r["to"]):
        p = np.array(r["points"]); a.plot(p[:, 0] + 330, -(p[:, 2] + 1510), c="#8b6a45", lw=11, zorder=2, solid_capstyle="round")
h = np.frombuffer(zlib.decompress((W / "alkor_height.bin").read_bytes()), "f4").reshape(2001, 2001)
xs = np.arange(-540, -119, 2); zs = np.arange(-1700, -1319, 2)
hh = h[((zs + 2000) // 2)[:, None], ((xs + 2000) // 2)[None, :]]
a.contour(xs + 330, -(zs + 1510), hh, levels=np.arange(150, 215, 4), colors="#a9b0ae", linewidths=.7, zorder=1)
a.add_patch(Circle((0, 0), 142, fill=False, ec=RED, lw=1.6, ls=(0, (6, 4)), zorder=3))
for y0, y1, c in ((-142, -52, "#eadfc4"), (-52, 24, "#c9d3c8"), (24, 142, "#cfd8de")):
    a.axhspan(y0, y1, color=c, alpha=.45, zorder=0)
rng = np.random.default_rng(7)
keep = [(0, -95, 62), (0, -128, 40), (95, -70, 14), (-95, -62, 14), (0, 42, 18), (-100, 14, 12), (-62, -8, 9), (18, 6, 9), (78, -20, 9)]
trail = np.array([(8, -66), (-8, -48), (-38, -30), (-22, -6), (34, -14), (38, 8), (12, 16), (0, 34)])
seg = np.concatenate([np.linspace(trail[i], trail[i + 1], 20) for i in range(len(trail) - 1)])
for _ in range(1500):
    x, y = rng.uniform(-168, 168), rng.uniform(-125, 142)
    if rng.random() > (.62 if -52 < y < 24 else .2) or any(np.hypot(x - q[0], y - q[1]) < q[2] for q in keep):
        continue
    if np.hypot(*(seg - (x, y)).T).min() < 7 or (y < -110 and abs(x) < 150):
        continue
    a.add_patch(Circle((x, y), rng.uniform(1.6, 3.2), fc=TREE, ec="#3f5443", lw=.5, zorder=4))
a.plot(*trail.T, c=WOOD, ls="--", lw=2.6, zorder=5)
a.plot([50, 34, 26], [-140, -126, -116], c="#8b6a45", lw=8, zorder=2)
box(a, 24, -114, 9, 4, INK); label(a, 24, -121, "Maverick")
for x, y, w, d, c, t, dy in ((0, -94, 22, 11, WOOD, "REFEITÓRIO\nrefúgio à noite", -13), (-42, -86, 20, 9, WOOD, "ALOJAMENTO", 9),
        (-42, -112, 14, 9, WOOD, "ENFERMARIA", -9), (46, -88, 12, 9, WOOD, "BARRACO\nDO CHEFE", -11), (26, -72, 7, 6, GOLD, "gerador e galões", 7),
        (95, -70, 9, 7, DARK, "PAIOL\n(dinamite)", -11), (-95, -62, 9, 7, DARK, "CABANA DO MINÉRIO\n(prata e fogão)", -11)):
    box(a, x, y, w, d, c); label(a, x, y + dy, t, fontsize=8)
for x0, y0, x1, y1 in ((-32, -88, -11, -92), (-40, -107, -11, -97), (11, -93, 40, -89), (22, -75, 9, -89)):
    a.plot([x0, x1], [y0, y1], c="white", lw=6, zorder=3); a.plot([x0, x1], [y0, y1], c="#9fb0b6", lw=1, ls=":", zorder=4)
for x, y, t in ((-62, -8, "A"), (18, 6, "B"), (78, -20, "C")):
    a.add_patch(Circle((x, y), 6, fc=GOLD, ec=INK, zorder=6)); a.text(x, y, t, ha="center", va="center", weight="bold", zorder=7)
label(a, 112, -6, "pinheiro do Lauro:\nA, B ou C", fontsize=8.5)
box(a, -100, 14, 7, 5, "#4a3b30"); label(a, -100, 5, "urso comido\n(pista falsa)", fontsize=8.5)
box(a, 0, 38, 9, 7, INK); label(a, -27, 40, "BOCA DA MINA")
box(a, 9, 31, 6, 4, RED); label(a, 29, 30, "detonador", color=RED)
a.add_patch(Circle((26, 43), 2.6, fc=DARK, ec=INK, zorder=6)); label(a, 58, 44, "saída lateral", fontsize=8.5)
for x, y, t in ((-47, 121, "1"), (0, 137, "2"), (47, 121, "3")):
    a.add_patch(Circle((x, y), 5.5, fc=BLUE, ec=INK, zorder=6)); a.text(x, y, t, ha="center", va="center", weight="bold", zorder=7)
label(a, 0, 100, "respiradouros: só um solta ar morno,\ne é o do covil sorteado", fontsize=8.5)
for y, t in ((-138, "1. ACAMPAMENTO, uns 175 m"), (-42, "2. MATA ALTA, uns 185 m"), (132, "3. ENCOSTA, uns 195 m")):
    label(a, -124, y, t, fontsize=9.5, color="#4b463e")
a.plot([100, 150], [-122, -122], c=INK, lw=3); a.text(125, -118, "50 m", ha="center", weight="bold")
label(a, 140, -146, "Hospital"); label(a, -95, -152, "Restolho")
a.set_xlim(-170, 170); a.set_ylim(-160, 146); a.set_aspect("equal")

# 2. A mina
m = fig.add_axes([.505, .33, .475, .59], facecolor="#b9b2a4")
head(m, "Dentro da mina", "Contínua com a mata. Um túnel escuro de 20 m esconde a montagem. Na mesma escala da superfície.")
F, C = "#efe8d8", dict(ec=INK, lw=2, zorder=3)
def room(x, y, w, d, c=F): m.add_patch(Rectangle((x, y), w, d, fc=c, **C))
def open_(x, y, w, d, c=F): m.add_patch(Rectangle((x, y), w, d, fc=c, ec="none", zorder=4))
room(-2, 0, 4, 20, "#8d867a"); room(-3, 20, 6, 36, "#efcf93"); room(-7, 56, 14, 11, F)
room(-1.6, 67, 3.2, 14); room(-40, 81, 80, 4)
room(-54, 76, 14, 14, "#cfe0e7"); room(-7, 95, 14, 12, "#cfe0e7"); room(40, 76, 14, 14, "#cfe0e7"); room(-1.6, 85, 3.2, 10)
room(3, 38, 24, 2.4, "#8d867a"); room(24.6, 5, 2.4, 33, "#8d867a")
for q in ((-1.8, 19.4, 3.6, 1.2), (-2.8, 55.4, 5.6, 1.2), (-1.4, 66.4, 2.8, 1.2), (-1.4, 80.4, 2.8, 1.2), (-1.4, 84.4, 2.8, 1.2), (-1.4, 94.4, 2.8, 1.2),
          (-40.6, 81.2, 1.2, 3.6), (39.4, 81.2, 1.2, 3.6), (2.4, 38.2, 1.2, 2), (24.8, 37.2, 2, 1.6)):
    open_(*q)
for y in (27, 37, 47):
    m.plot([-3, 3], [y, y], c=WOOD, lw=5, zorder=5); m.add_patch(Circle((2.1, y + 2), 1.1, fc=RED, ec=INK, zorder=6))
m.plot([2.1, 1.2, 1.2], [49, 27, -5], c=RED, lw=1.4, ls="--", zorder=6); box(m, 6, -5, 4, 2.6, RED); m.plot([1.2, 4], [-5, -5], c=RED, lw=1.4, ls="--")
label(m, 16, -5, "detonador, do lado de fora", ha="left", color=RED)
label(m, -11, 0, "boca", fontsize=9); label(m, -15, 10, "túnel escuro,\n20 m")
label(m, -23, 38, "GALERIA DA ARMADILHA\ntrês escoramentos, três cargas,\nchão encharcado")
label(m, 41, 25, "passagem lateral\n(saída de quem fica\nsem a Nora)")
label(m, 0, 61.5, "CÂMARA\nDO SORTEIO", fontsize=8.5, plain=True)
label(m, -24, 61.5, "vai-se até aqui\nde dia", color="#4b463e")
m.add_patch(Polygon([(-2.6, 71), (-1, 75.5), (1.4, 75), (2.8, 71.6), (.8, 69.5)], fc=DARK, ec=INK, zorder=7))
label(m, 26, 72, "PEDRA: só ele a move.\nDe dia fechada, à noite aberta")
for x, y, t in ((-47, 83, "1. CASA DE\nMÁQUINAS"), (0, 101, "2. ESTÁBULO\nDAS MULAS"), (47, 83, "3. POÇO\nALAGADO")):
    label(m, x, y, t, fontsize=8.5, plain=True)
label(m, 34, 101, "Nora está em um dos três.\nCada ramal tem o seu respiradouro:\ncom o covil certo, desce-se por corda")
m.plot([-55, -35], [-8, -8], c=INK, lw=3); m.text(-45, -6.4, "20 m", ha="center", weight="bold")
m.set_xlim(-60, 60); m.set_ylim(-12, 111); m.set_aspect("equal")

# 3. Corte e percurso da noite
c = fig.add_axes([.02, .075, .96, .19], facecolor="#cdd3d6")
head(c, "A noite, de baixo para cima", "Corte de sul a norte. A altura foi exagerada para se ler.")
X = np.array([-150, -125, -60, -40, 24, 38, 100, 150]); Y = np.array([2, 5, 5, 9, 18, 22, 46, 54])
c.fill_between(X, Y, -20, color="#efeee8", zorder=2); c.plot(X, Y, c=INK, lw=2, zorder=3)
c.plot([38, 56, 94, 106, 142], [22, 12, 10, 10, 4], c="#5b5348", lw=13, zorder=4, solid_capstyle="round")
c.plot([137, 137], [6, 51], c="#5b5348", lw=4, zorder=4)
for x in np.linspace(-38, 28, 13):
    y = np.interp(x, X, Y); c.add_patch(Polygon([(x - 1.7, y), (x + 1.7, y), (x, y + 19)], fc=TREE, ec="#3f5443", zorder=5))
for x in (-110, -96, -80): box(c, x, 8.5, 8, 7, WOOD)
c.annotate("", (-34, 34), (26, 47), arrowprops=dict(arrowstyle="->", color=RED, lw=2, connectionstyle="arc3,rad=.25"), zorder=8)
label(c, -96, 29, "Refeitório: fogão aceso, a turma trancada.\nA lenha acaba se a dupla demora", fontsize=9)
label(c, -70, 55, "ATO 1. Assombra: ronda pelas copas e chama com vozes", color=RED)
label(c, 76, -9, "ATO 3. Confronta: a galeria e a explosão", color=RED); label(c, 110, 24, "ATO 2. Persegue: arrasta pela\npassagem que ele abriu, até a Nora", color=RED)
c.set_xlim(-150, 150); c.set_ylim(-16, 62)

items = [(WOOD, "barracão em que se entra"), (DARK, "prédio menor"), (GOLD, "sorteado ou combustível"), (BLUE, "respiradouro"), ("#cfe0e7", "covil sorteado"), ("#efcf93", "armadilha"), (RED, "cargas, fio e detonador")]
for i, (col, t) in enumerate(items):
    fig.patches.append(Rectangle((.022 + i * .137, .024), .009, .014, transform=fig.transFigure, fc=col, ec=INK))
    fig.text(.035 + i * .137, .031, t, va="center", fontsize=10.5)
fig.savefig(R / "docs/secoes/C2_planta.jpg", dpi=105, facecolor=PAPER, pil_kwargs={"quality": 88})
