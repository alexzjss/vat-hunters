"""Desenha docs/secoes/C3_planta.jpg. Uso: python tools/hospital_planta.py (precisa de numpy e matplotlib)."""
import json, zlib
from pathlib import Path
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle, Circle, Polygon

R = Path(__file__).resolve().parents[1]
W = R / "game/assets/world"
INK, PAPER, WATER, DEEP = "#24211d", "#e8e0cd", "#b9cdd3", "#8fb0bb"
DRY, GOLD, RED, GREEN, LAIR, SHUT, TREE = "#f3ecdc", "#e0a92e", "#b03a26", "#9db59a", "#d9b8c4", "#8d867a", "#5f7a63"
CX, CZ = 960, -650
plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 9, "text.color": INK})
fig = plt.figure(figsize=(21, 15.4), facecolor=PAPER)


def label(ax, x, y, t, **k):
    plain = k.pop("plain", False)
    k = {"ha": "center", "va": "center", "weight": "bold", "fontsize": 9, **k}
    ax.text(x, y, t, **k, bbox=None if plain else dict(fc=ax.get_facecolor(), ec="none", alpha=.82, pad=1.2), zorder=12)


def head(ax, t, s):
    ax.set_title(t, loc="left", fontsize=16, weight="bold", pad=19)
    ax.text(0, 1.012, s, transform=ax.transAxes, fontsize=10, va="bottom")
    ax.set_xticks([]); ax.set_yticks([])


# 1. O terreno (metros a partir do centro do caso; norte em cima)
a = fig.add_axes([.02, .47, .40, .455], facecolor="#cbd0bd")
head(a, "Hospital São Lázaro, por fora", "Norte em cima. Relevo e estrada da B1; o pátio rebaixado é um pedido a ela.")
h = np.frombuffer(zlib.decompress((W / "alkor_height.bin").read_bytes()), "f4").reshape(2001, 2001)
xs = np.arange(CX - 160, CX + 141, 2); zs = np.arange(CZ - 120, CZ + 141, 2)
hh = h[((zs + 2000) // 2)[:, None], ((xs + 2000) // 2)[None, :]]
a.contour(xs - CX, -(zs - CZ), hh, levels=np.arange(20, 90, 3), colors="#98a08c", linewidths=.8, zorder=1)
for r in json.loads((W / "alkor_baked.json").read_text())["roads"]:
    if "case_03_hospital_alagado" in (r["from"], r["to"]):
        p = np.array(r["points"]); a.plot(p[:, 0] - CX, -(p[:, 2] - CZ), c="#4b4a49", lw=11, zorder=3, solid_capstyle="round")
a.add_patch(Circle((0, 0), 122, fill=False, ec=RED, lw=1.6, ls=(0, (6, 4)), zorder=4))
pool = [(-36, 52), (0, 62), (46, 60), (74, 40), (78, 0), (70, -34), (30, -46), (-14, -42), (-40, -22), (-44, 18)]
a.add_patch(Polygon(pool, fc=WATER, ec="#6d919c", lw=1.5, zorder=2))
rng = np.random.default_rng(3)
for _ in range(420):
    x, y = rng.uniform(-155, 135), rng.uniform(-115, 115)
    if (-52 < x < 84 and -52 < y < 68) or (x < -88 and -40 < y < 130) or np.hypot(x + 70, y + 15) < 32 or abs(x + 120) < 16:
        continue
    a.add_patch(Circle((x, y), rng.uniform(1.8, 3.4), fc=TREE, ec="#3f5443", lw=.5, zorder=5))
a.add_patch(Rectangle((-10, -6), 58, 20, fc="#7b8a86", ec=INK, lw=2, zorder=6)); label(a, 19, 4, "HOSPITAL\n58 x 20 m, três andares", plain=True, color="white")
path = np.array([(-62, -26), (-44, -20), (-30, -26), (-14, -16), (4, -20), (19, -7)])
a.plot([-112, -96, -82], [-44, -36, -31], c="#8b6a45", lw=7, zorder=3)
a.plot(*path.T, c="#7a4a33", lw=5, zorder=7); label(a, -16, -52, "PASSARELA de tábuas e caixotes, uns 90 m.\nÀ noite, dois trechos sumiram", fontsize=8.5)
a.add_patch(Rectangle((-84, -34), 9, 5, fc=INK, zorder=7)); label(a, -82, -41, "Maverick")
a.add_patch(Rectangle((-66, 0), 7, 7, fc=GOLD, ec=INK, zorder=7)); label(a, -64, 14, "CAPELINHA\n(cova de Miguel)", fontsize=8.5)
a.add_patch(Rectangle((-78, -12), 10, 6, fc="#7a4a33", ec=INK, zorder=7)); label(a, -100, -14, "galpão\n(famílias, após\na 1ª noite)", fontsize=8)
for x, y in ((40, 26), (48, 30), (56, 25)): a.add_patch(Polygon([(x - 3, y), (x + 3, y), (x + 2, y - 2), (x - 2, y - 2)], fc="#7a4a33", ec=INK, zorder=7))
label(a, 48, 40, "barcos do abrigo", fontsize=8.5); label(a, 62, -14, "rampa de\nambulâncias,\nsubmersa", fontsize=8)
label(a, 22, 72, "a água vem da represa,\nrio acima", color="#3f6d7b", fontsize=8.5)
label(a, -135, 104, "Mina do Corvo\ne Represa", fontsize=8.5); label(a, -112, -106, "Posto\ne Porto Amaro", fontsize=8.5)
a.plot([80, 130], [-104, -104], c=INK, lw=3); a.text(105, -100, "50 m", ha="center", weight="bold")
a.set_xlim(-160, 140); a.set_ylim(-115, 120); a.set_aspect("equal")

# 2 a 4. Os andares: (x, y, largura, fundo, cor, nome)
def floor(pos, title, sub, color, rooms, extra):
    f = fig.add_axes(pos, facecolor=PAPER); head(f, title, sub)
    f.add_patch(Rectangle((0, 0), 58, 20, fc=color, ec=INK, lw=3, zorder=2))
    for x, y, w, d, c, t in rooms:
        f.add_patch(Rectangle((x, y), w, d, fc=c or color, ec=INK, lw=2, zorder=3))
        label(f, x + w / 2, y + d / 2, t, fontsize=8.2, plain=True)
        f.add_patch(Rectangle((x + w / 2 - .9, 8.25 if y < 8 else 11.25), 1.8, .5, fc=c or color, ec="none", zorder=4))
    f.set_xlim(-1.5, 59.5); f.set_ylim(-3.4, 21.5); f.set_aspect("equal"); extra(f); return f


def stairs(f):
    for x, y, w, d in ((25, 12.6, 8, 6.8), (.4, 8.9, 4, 2.2)):
        f.add_patch(Rectangle((x, y), w, d, fc="#cfc6b2", ec=INK, lw=1.2, zorder=5))
        for i in np.linspace(x, x + w, 7): f.plot([i, i], [y, y + d], c=INK, lw=.8, zorder=6)


def mark(f, x, y, c, r=.7): f.add_patch(Circle((x, y), r, fc=c, ec=INK, zorder=10))
def pipes(f):
    for x, n in ((9.4, "1"), (18.6, "2"), (13, "3")):
        y = 12.2 if n != "3" else 7.8
        mark(f, x, y, "white", .85); f.text(x, y, n, ha="center", va="center", weight="bold", fontsize=8, zorder=11)
def ward(f, x0, x1, t): f.plot([x0 + .3, x1 - .3], [-1, -1], c=GOLD, lw=6, solid_capstyle="butt"); f.text((x0 + x1) / 2, -2.6, t, ha="center", va="center", weight="bold", fontsize=8.8)


def up(f):
    stairs(f); pipes(f); ward(f, 0, 24, "ALA INFANTIL"); ward(f, 24, 58, "ALA DO ABRIGO")
    mark(f, 16, 10, RED); label(f, 10.6, 10, "partida de estátua", fontsize=7.8)
    mark(f, 50.5, 2, GREEN)
floor([.44, .70, .54, .225], "Andar de cima: seco", "O abrigo, de dia. À noite fica quase vazio, com Dalva na sala de som.", DRY,
    [(0, 11.5, 11, 8.5, None, "QUARTO DAS\nCRIANÇAS"), (11, 11.5, 13, 8.5, "#c3b4d6", "POSTO DE ENFERMAGEM\ne sala de som: DALVA"),
     (0, 0, 11, 8.5, None, "ENFERMARIA\nVELHA (Neide)"), (11, 0, 13, 8.5, None, "BANHEIRO DA ALA"),
     (24, 11.5, 10, 8.5, None, ""), (24, 0, 14, 8.5, None, "SALA DE ESPERA\n(Rubens)"),
     (34, 11.5, 24, 8.5, None, "ENFERMARIA GRANDE\nleitos das famílias (Ivone, Amadeu)"), (38, 0, 20, 8.5, None, "REFEITÓRIO DO ABRIGO\ntelefone interno")], up)


def ground(f):
    stairs(f); pipes(f); ward(f, 0, 24, "ALA DE CONSULTAS"); ward(f, 34, 58, "ALA DE SERVIÇO")
    f.add_patch(Rectangle((27.4, -.3), 3.2, .7, fc=RED, ec=INK, zorder=8)); label(f, 29, -2.5, "entrada, pela passarela", color=RED, fontsize=8.5)
    mark(f, 5, 13, GREEN); mark(f, 44.6, 2, GREEN); mark(f, 51, 13, GREEN)
floor([.44, .405, .54, .225], "Térreo: água no tornozelo", "Seco se a comporta foi fechada. A casa de força fica num piso elevado.", WATER,
    [(0, 11.5, 11, 8.5, None, "LABORATÓRIO\n(kit de amostras)"), (11, 11.5, 13, 8.5, None, "RAIO X"),
     (0, 0, 11, 8.5, None, "ARQUIVO DE\nCIRURGIA"), (11, 0, 13, 8.5, None, "CURATIVOS\n(as faixas)"),
     (24, 11.5, 10, 8.5, None, ""), (24, 0, 10, 8.5, None, "RECEPÇÃO"),
     (34, 11.5, 11, 8.5, None, "COZINHA\n(iscas de barulho)"), (45, 11.5, 13, 8.5, GOLD, "CASA DE FORÇA\nPRATES"),
     (34, 0, 9, 8.5, None, "CAPELA"), (43, 0, 15, 8.5, None, "TELEFONIA")], ground)


def down(f):
    stairs(f); ward(f, 0, 58, "ALA DO SUBSOLO")
    f.plot([4.7, 4.7], [8.7, 11.3], c=RED, lw=4, zorder=8); label(f, 11.5, 10, "porta trancada\nde dia", color=RED, fontsize=7.6)
    for x in (24, 34): f.plot([x, x], [8.5, 11.5], c=RED, lw=5, zorder=8)
    label(f, 21, 10, "grade", color=RED, fontsize=8); label(f, 37.2, 10, "grade", color=RED, fontsize=8)
    mark(f, 29, 10, RED, .8); label(f, 29, 7.4, "COUTO", color=RED, fontsize=8.5)
    for i, (x, y) in enumerate([(38, 17.4), (43.5, 17.4), (49, 17.4), (38, 13.6), (43.5, 13.6), (49, 13.6)]):
        f.add_patch(Rectangle((x - 1.8, y - 1.1), 3.6, 2.2, fc="white", ec=INK, lw=1.4, zorder=6)); f.text(x, y, i + 1, ha="center", va="center", weight="bold", zorder=11)
    label(f, 54.6, 15.6, "BANHEIRAS\na última\nrodada", fontsize=8.5, plain=True)
    for x, y, n in ((3, 18.6, "1"), (13, 18.6, "2"), (3, 1.4, "3")): mark(f, x, y, "white", .85); f.text(x, y, n, ha="center", va="center", weight="bold", fontsize=8, zorder=11)
floor([.44, .11, .54, .225], "Subsolo: água na cintura", "De dia só entre as duas grades. O quarto de menino é um dos três cômodos rosados.", DEEP,
    [(0, 11.5, 11, 8.5, LAIR, "LAVANDERIA"), (11, 11.5, 13, 8.5, LAIR, "ROUPARIA"), (0, 0, 14, 8.5, LAIR, "CALDEIRA E\nINCINERADOR"),
     (14, 0, 10, 8.5, None, "DEPÓSITO\n(Osório)"), (24, 11.5, 10, 8.5, None, ""), (24, 0, 10, 8.5, None, "VESTIÁRIO"),
     (34, 11.5, 24, 8.5, "#efcf93", ""), (34, 0, 14, 8.5, GOLD, "GALERIA DO QUADRO\nseca, com vidro\npara as banheiras"), (48, 0, 10, 8.5, None, "SALA FRIA")], down)

# 5. Corte da noite
c = fig.add_axes([.02, .11, .40, .29], facecolor="#cdd3d6")
head(c, "A noite, em corte", "Os canos ligam tudo: a contagem se ouve em qualquer andar.")
for y, col in ((14, DRY), (7, WATER), (0, DEEP)):
    c.add_patch(Rectangle((0, y), 58, 6.6, fc="#5b5853", ec=INK, lw=2, zorder=2))
for y, d, col in ((7, .8, WATER), (0, 2.8, DEEP)): c.add_patch(Rectangle((0, y), 58, d, fc=col, alpha=.9, zorder=3))
for x, w, y in ((0, 24, 7), (24, 34, 14)): c.add_patch(Rectangle((x, y), w, 6.6, fc="#f0c766", ec=INK, lw=2, alpha=.93, zorder=2.5))
for x in (9, 14, 19): c.plot([x, x], [0, 20.6], c="#c9c2b2", lw=4, zorder=5); c.plot([x, x], [0, 20.6], c=INK, lw=.8, zorder=6)
label(c, 41, 17.2, "ala acesa: ele não entra,\nmas Dalva diz onde vocês estão", plain=True, fontsize=8.8)
label(c, 3.9, 10.6, "ala\nacesa", plain=True, fontsize=8.8)
label(c, 41, 10.8, "ATO 1. Acender duas alas", color=RED); label(c, 38, 4.6, "ATO 2. O quarto e a caixa de música", color=RED)
label(c, 43, 1.5, "ATO 3. A última rodada: tudo apaga", color=RED)
mark(c, 14, 2.4, RED, .9); label(c, 22.2, 24.2, "ele conta batendo no cano:\ncorram. Ele para: não se mexam")
c.annotate("", (14, 20.8), (14, 3.6), arrowprops=dict(arrowstyle="->", color=RED, lw=2.4), zorder=8)
c.set_xlim(-2, 60); c.set_ylim(-1.5, 27); c.set_aspect("equal")

items = [(GOLD, "corrente"), (LAIR, "covil sorteado"), ("#c3b4d6", "Dalva"), ("#efcf93", "armadilha"), (GREEN, "telefone ou achado-chave"), (RED, "ponto de cena"), ("white", "cano para bater (1 a 3)"), (DEEP, "água na cintura"), (WATER, "água no tornozelo")]
for i, (col, t) in enumerate(items):
    fig.patches.append(Rectangle((.022 + i * .108, .045), .009, .012, transform=fig.transFigure, fc=col, ec=INK))
    fig.text(.034 + i * .108, .051, t, va="center", fontsize=9.5)
fig.savefig(R / "docs/secoes/C3_planta.jpg", dpi=105, facecolor=PAPER, pil_kwargs={"quality": 88})
