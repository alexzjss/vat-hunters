"""Gera o Vale de Alkor a partir de assets/world/alkor.json: relevo, estradas e esboço.

Uso: python3 game/tools/build_world.py [--sketch saida.png]
Escreve em assets/world:
  alkor_baked.json  estradas e rio com altura
  alkor_height.bin  2001 x 2001 float32 (metros), zlib
  alkor_ground.bin  2001 x 2001 RGBA8, zlib: distância à estrada (0,1 m), piso da
                    estrada (0 asfalto, 128 terra), neve, mata
Só usa numpy (e Pillow no esboço).
"""
import json, math, sys, zlib
from pathlib import Path
import numpy as np

HERE = Path(__file__).resolve().parent.parent / "assets/world"
D = json.loads((HERE / "alkor.json").read_text())
HALF, STEP = D["half"], 2
N = 2 * HALF // STEP + 1
AX = np.linspace(-HALF, HALF, N)
X, Z = np.meshgrid(AX, AX)
SNOW_LINE = 105.0
# Velocidade de cruzeiro (m/s) e aderência lateral (m/s²) por piso.
PACE = {"asphalt": (16.7, 4.2), "dirt": (10.8, 3.2), "snow": (9.7, 2.6)}


def smooth(a, b, v):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def noise(cells, seed):
    g = np.random.default_rng(seed).uniform(-1, 1, (cells + 2, cells + 2))
    p = (AX + HALF) / (2 * HALF) * cells
    i = np.minimum(p.astype(int), cells - 1)
    f = p - i
    f = f * f * (3 - 2 * f)
    fx, fz = f[None, :], f[:, None]
    rows = lambda k: g[np.ix_(i + k, i)] * (1 - fx) + g[np.ix_(i + k, i + 1)] * fx
    return rows(0) * (1 - fz) + rows(1) * fz


def fbm(cells, octaves, seed):
    return sum(noise(cells * 2 ** o, seed + o) * 0.5 ** o for o in range(octaves))


def curve(points, gap=4.0):
    """Catmull-Rom centrípeta simples, reamostrada a cada `gap` metros."""
    p = np.array(points, float)
    p = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for i in range(1, len(p) - 2):
        t = np.linspace(0, 1, 60, endpoint=False)[:, None]
        a, b, c, d = p[i - 1:i + 3]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return resample(np.vstack(out + [p[-2][None]]), gap)


def resample(q, gap):
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(q, axis=0).T))]
    k = max(2, round(s[-1] / gap) + 1)
    at = np.linspace(0, s[-1], k)
    return np.c_[np.interp(at, s, q[:, 0]), np.interp(at, s, q[:, 1])]


def bend(base, amount, seed):
    """Ondula o traçado para os lados, zerando nas pontas."""
    s = np.linspace(0, 1, len(base))
    length = len(base) * 4.0
    r = np.random.default_rng(seed)
    waves = max(2, round(length / 330))
    w = np.sin(s * math.pi * 2 * waves / 2 + r.uniform(-.4, .4)) + 0.35 * np.sin(s * math.pi * 2 * waves * .83 + r.uniform(0, 6))
    w *= smooth(0, .12, s) * smooth(0, .12, 1 - s) * amount
    t = np.gradient(base, axis=0)
    t /= np.linalg.norm(t, axis=1)[:, None]
    return resample(base + np.c_[-t[:, 1], t[:, 0]] * w[:, None], 4.0)


def travel(path, kinds):
    """Tempo de um motorista calmo: freia para as curvas e acelera a 2,2 m/s²."""
    d = np.gradient(path, axis=0) / 4.0
    dd = np.gradient(d, axis=0) / 4.0
    k = np.abs(d[:, 0] * dd[:, 1] - d[:, 1] * dd[:, 0])
    k = np.convolve(np.pad(k, 4, "edge"), np.ones(9) / 9, "valid")
    top = np.array([PACE[q][0] for q in kinds])
    grip = np.array([PACE[q][1] for q in kinds])
    v = np.minimum(top, np.sqrt(grip / np.maximum(k, 1e-5)))
    v[0] = v[-1] = 3.0
    for i in range(1, len(v)):
        v[i] = min(v[i], math.sqrt(v[i - 1] ** 2 + 2 * 2.2 * 4))
    for i in range(len(v) - 2, -1, -1):
        v[i] = min(v[i], math.sqrt(v[i + 1] ** 2 + 2 * 3.0 * 4))
    return float(np.sum(4.0 / v)), 1 / max(k.max(), 1e-5)


def at(grid, p):
    c = np.clip((np.asarray(p, float) + HALF) / STEP, 0, N - 1.001)
    i = c.astype(int)
    f = c - i
    x, z, u, v = i[..., 0], i[..., 1], f[..., 0], f[..., 1]
    return (grid[z, x] * (1 - u) + grid[z, x + 1] * u) * (1 - v) + (grid[z + 1, x] * (1 - u) + grid[z + 1, x + 1] * u) * v


def near(path, levels, reach):
    """Distância até o traçado e a altura do ponto mais próximo, até `reach` metros."""
    dist = np.full((N, N), 1e6)
    level = np.zeros((N, N))
    r = int(reach / STEP) + 1
    for (px, pz), h in zip(path, levels):
        cx, cz = round((px + HALF) / STEP), round((pz + HALF) / STEP)
        a, b, c, d = max(0, cx - r), min(N, cx + r + 1), max(0, cz - r), min(N, cz + r + 1)
        if a >= b or c >= d:
            continue
        q = np.hypot(X[c:d, a:b] - px, Z[c:d, a:b] - pz)
        m = q < dist[c:d, a:b]
        dist[c:d, a:b][m] = q[m]
        level[c:d, a:b][m] = h
    return dist, level


def ring(points, gap=4.0):
    """Curva fechada pelos pontos, a cada `gap` metros; o último ponto repete o primeiro."""
    p = np.array(points, float)
    t = np.linspace(0, 1, 60, endpoint=False)[:, None]
    out = []
    for i in range(len(p)):
        a, b, c, d = p[i - 1], p[i], p[(i + 1) % len(p)], p[(i + 2) % len(p)]
        out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t ** 2 + (3 * b - a - 3 * c + d) * t ** 3))
    return resample(np.vstack(out + [p[:1]]), gap)


def soften(v, metres):
    k = max(3, int(metres / 4) | 1)
    w = np.hanning(k + 2)[1:-1]
    return np.convolve(np.pad(v, k // 2, "edge"), w / w.sum(), "valid")


def fine_distance(roads, coarse):
    """Distância exata aos segmentos, para a borda da pista sair lisa."""
    out = np.where(coarse < 30, 1e6, coarse)
    for road in roads:
        p = road["path"]
        for a, b in zip(p[:-1], p[1:]):
            lo = np.maximum(((np.minimum(a, b) - 28 + HALF) / STEP).astype(int), 0)
            hi = np.minimum(((np.maximum(a, b) + 28 + HALF) / STEP).astype(int) + 2, N)
            sx, sz = slice(lo[0], hi[0]), slice(lo[1], hi[1])
            u = b - a
            t = np.clip(((X[sz, sx] - a[0]) * u[0] + (Z[sz, sx] - a[1]) * u[1]) / (u @ u), 0, 1)
            q = np.hypot(X[sz, sx] - a[0] - t * u[0], Z[sz, sx] - a[1] - t * u[1])
            out[sz, sx] = np.minimum(out[sz, sx], q)
    return np.minimum(out, np.where(coarse < 30, 28, coarse))


def gentle(v, first, last, slope):
    """Limita a rampa sem mexer nas pontas: média dos envelopes de cima e de baixo."""
    s = np.arange(len(v)) * 4.0
    v = np.clip(v, np.maximum(first - slope * s, last - slope * (s[-1] - s)), np.minimum(first + slope * s, last + slope * (s[-1] - s)))
    gap = slope * np.abs(s[:, None] - s[None, :])
    return ((v[None, :] + gap).min(1) + (v[None, :] - gap).max(1)) / 2


def region(shape):
    """Dentro do polígono, e a distância até a borda dele."""
    edge = np.array(shape + shape[:1], float)
    q, _ = profile([[x, z, 0] for x, z in edge])
    inside = np.zeros((N, N), bool)
    for a, b in zip(edge[:-1], edge[1:]):
        cross = (a[1] > Z) != (b[1] > Z)
        inside ^= cross & (X < (b[0] - a[0]) * (Z - a[1]) / (b[1] - a[1] + 1e-9) + a[0])
    return inside, q


def profile(path):
    """Distância ao traçado [x, z, altura] e a altura dele no ponto mais próximo."""
    dist, level = np.full((N, N), 1e6), np.zeros((N, N))
    p = np.array(path, float)
    for a, b in zip(p[:-1], p[1:]):
        u = b[:2] - a[:2]
        t = np.clip(((X - a[0]) * u[0] + (Z - a[1]) * u[1]) / (u @ u), 0, 1)
        q = np.hypot(X - a[0] - t * u[0], Z - a[1] - t * u[1])
        level = np.where(q < dist, a[2] + (b[2] - a[2]) * t, level)
        dist = np.minimum(dist, q)
    return dist, level


def sculpt(h, road_d):
    """O chão que um caso desenhou: patamares, costa, canais e rampas, nesta ordem."""
    canals = {c["id"]: np.array(c["path"], float) for c in D.get("canals", [])}
    for t in D.get("terraces", []):
        inside, q = region(t["shape"])
        w = np.where(inside, 1.0, 1 - smooth(0, t["blend"], q))
        line = canals[t["side"][0]]
        middle = np.interp(Z, line[:, 1], line[:, 0])
        w = np.where((X > middle) == (t["side"][1] == "east"), w, 0) * smooth(5, 16, road_d)
        h = h + (t["height"] - h) * w
    for c in D.get("coasts", []):
        inside, q = region(c["shape"])
        h = np.where(inside, np.minimum(h, c["depth"] - 0.06 * np.minimum(q, 60)), np.minimum(h, c["depth"] + 3.0 * q))
    for c in D.get("canals", []):
        q, _ = profile([[x, z, 0] for x, z in c["path"]])
        # Degrau de um quadrado só: com 2 m por ponto, é o que não se sobe andando.
        h = np.where(q < c["half"], np.minimum(h, c["floor"]), np.minimum(h, c["top"] + 1.1 * np.maximum(q - c["half"] - 2, 0)))
    for g in D.get("grades", []):
        path = [list(p) for p in g["path"]]
        if g.get("from_road"):
            path[0][2] = float(at(h, np.array(path[0][:2], float)))
        q, level = profile(path)
        w = (1 - smooth(g["half"], g["half"] + g["blend"], q)) * smooth(3, 8, road_d) if g["blend"] else (q < g["half"]) * 1.0
        h = h + (level - h) * w if g["blend"] else np.where(q < g["half"], np.minimum(h, level), h)
    return h


def base_height():
    edge = 170 * noise(7, 90) + 60 * noise(18, 91)
    north = smooth(-350, -1850, Z + edge)
    h = 26 + 215 * north ** 1.25 - 14 * smooth(200, 1500, Z)
    h += np.maximum(fbm(6, 5, 11), -.35) * (27 + 40 * north) + fbm(24, 3, 40) * 2.2
    # Muros do vale: serra a oeste e ao sul, para o mundo não acabar numa borda.
    wall = np.maximum(smooth(-1560, -1990, X + edge * .6), np.maximum(smooth(1720, 2000, Z + edge * .5) * smooth(1300, 700, X), smooth(-1700, -1990, Z)))
    h += wall * (62 + 30 * fbm(9, 3, 70))
    h += smooth(1550, 1950, X) * smooth(-500, -900, Z) * 90
    # Mar a leste e a sudeste, com costa recortada.
    coast = 1700 + 90 * noise(9, 5) + 40 * noise(24, 6) - 260 * smooth(1050, 1500, Z)
    coast += 210 * np.exp(-((Z - 520) / 130) ** 2)
    land = smooth(-60, 190, coast - X + 700 * smooth(-350, -900, Z))
    return h * land - 14 * (1 - land), coast


def build():
    h, coast = base_height()
    river = curve(D["river"])
    r = bend(river, 26, 3)
    bed = np.minimum.accumulate(soften(at(h, r), 240)) - 5
    bed = np.maximum(bed, 0.2)
    # Represa: a montante o leito vira lago, no nível da crista.
    dam = np.argmin(np.hypot(*(r - np.array(D["dam"]["at"])).T))
    # O lago vai até onde o leito alcança o nível da crista.
    lake_level = bed[dam] + D["dam"]["height"]
    lake = int(np.flatnonzero(bed[:dam] > lake_level)[-1])
    dist, level = near(r, bed, 170)
    h = np.where(dist < 170, np.minimum(h, level + 3 + (np.maximum(dist - 12, 0) / 9) ** 1.5), h)
    h = np.where(dist < 14, level - 1.5 * (1 - (dist / 14) ** 2), h)
    # Margens nunca abaixo da água, e a bacia da represa.
    h = np.where((dist >= 14) & (dist < 34), np.maximum(h, level + 0.6), h)
    ld, _ = near(r[lake:dam + 1], bed[lake:dam + 1], 120)
    shore = 46 + 9 * noise(40, 21)
    behind = Z < r[dam, 1] + 4
    h = np.where((ld < shore) & behind, np.minimum(h, lake_level - 0.4 - 5 * (1 - (ld / shore) ** 2)), h)
    h = np.where((ld >= shore) & (ld < shore + 24) & behind & (dist > 40), np.maximum(h, lake_level + 1.2), h)
    h = np.where((ld >= shore + 24) & (ld < 119) & behind & (dist > 40), np.maximum(h, lake_level + 1.2 - (ld - shore - 24) / 2.2), h)
    # As ombreiras da represa: a margem encosta no muro, dos dois lados do lago.
    down = r[dam] - r[dam - 4]
    down = down / np.hypot(*down)
    ahead = (X - r[dam, 0]) * down[0] + (Z - r[dam, 1]) * down[1]
    aside = np.abs((X - r[dam, 0]) * -down[1] + (Z - r[dam, 1]) * down[0])
    bank = lake_level + 1.2 - np.maximum(aside - 84, 0) * 0.9 - np.maximum(-ahead - 26, 0) * 0.5
    h = np.where((ahead < 1.5) & (ahead > -60) & (aside > 56) & (aside < 118), np.maximum(h, bank), h)
    nodes = {p["id"]: p["node"] for p in D["places"]} | D["nodes"]
    for p in D["places"] + D["reserved"]:
        q = np.hypot(X - p["center"][0], Z - p["center"][1])
        flat = max(float(np.median(h[q < p["radius"]])), 3.0)
        if "steps" in p:
            # Alturas de sul a norte, [z, altura], pedidas pelo caso.
            z, y = np.array(sorted(p["steps"]), float).T
            flat = np.interp(Z, z, y)
        h = h + (flat - h) * (1 - smooth(p["radius"] * .72, p["radius"] * 1.35, q)) * smooth(16, 45, dist)
    # Morrinhos pedidos pelos casos.
    for m in D.get("mounds", []):
        q = np.hypot(X - m["at"][0], Z - m["at"][1])
        h = h + m["height"] * (1 - smooth(m["radius"] * .35, m["radius"] * 1.25, q))
    # Os lugares de explorar pedem chão quase plano, sem apagar o relevo em volta.
    for p in D["poi"]:
        if "flat" not in p:
            continue
        q = np.hypot(X - p["at"][0], Z - p["at"][1])
        level_here = max(float(np.median(h[q < p["flat"]])), 2.5)
        h = h + (level_here - h) * (1 - smooth(p["flat"] * .85, p["flat"] * 1.9, q)) * 0.96 * smooth(16, 45, dist)
    node_level = {k: max(float(at(h, v)), 3.0) for k, v in nodes.items()}
    roads = []
    for i, road in enumerate(D["roads"]):
        base = curve([nodes[road["from"]]] + road["via"] + [nodes[road["to"]]])
        kinds = lambda p: np.where((at(h, p) > SNOW_LINE), "snow", road["surface"])
        # A menor ondulação que chega ao tempo pedido, sem curva fechada demais, ponte
        # repetida ou trecho colado em outra estrada.
        amount = 0.0
        if road["target"]:
            best = 1e9
            for a in range(-130, 131, 4):
                p = bend(base, a, 100 + i)
                time, tight = travel(p, kinds(p))
                wet = at(dist, p) < 22
                crossings = int(np.sum(np.diff(wet.astype(int)) == 1))
                inner = p[40:-40]
                crowd = sum(int((np.hypot(*(inner[:, None] - o["path"][None]).transpose(2, 0, 1)).min(1) < 45).sum()) for o in roads)
                cost = abs(a) + 9 * max(0, road["target"] - time) + 200 * max(0, crossings - 1) + 8 * max(0, 42 - tight) + 6 * crowd
                if cost < best:
                    best, amount = cost, a
        p = bend(base, amount, 100 + i)
        kind = kinds(p)
        time, tight = travel(p, kind)
        ground = soften(at(h, p), 200)
        s = np.linspace(0, 1, len(p))
        ends = [node_level[road["from"]] - ground[0], node_level[road["to"]] - ground[-1]]
        reach = 200 / (len(p) * 4)
        ground += ends[0] * (1 - smooth(0, reach, s)) + ends[1] * (1 - smooth(0, reach, 1 - s))
        # Pontes: a pista passa pelo menos 4 m acima da água.
        rd = at(np.where(dist > 1e5, 200, dist), p)
        rl = at(level, p)
        over = rd < 22
        lift = np.where(over, np.maximum(rl + 4.5 - ground, 0), 0)
        ground += soften(np.maximum.reduce([np.roll(lift, k) for k in range(-12, 13)]), 80)
        ground = gentle(ground, node_level[road["from"]], node_level[road["to"]], 0.10 if (kind == "snow").any() else 0.07)
        # A rampa suave não pode afundar a ponte: ela é piso, e os acessos sobem até ela.
        steepest = 0.10 if (kind == "snow").any() else 0.07
        if over.any():
            run = np.arange(len(p)) * 4.0
            deck = np.max((rl[over] + 3.2)[None, :] - steepest * np.abs(run[:, None] - run[over][None, :]), axis=1)
            ground = np.maximum(ground, deck)
        roads.append({"path": p, "y": ground, "kind": kind, "time": time, "tight": tight, "bridge": over,
                      "grade": float(np.abs(np.diff(soften(ground, 24))).max() / 4), "from": road["from"], "to": road["to"]})
    # Circuitos de um caso: sempre depois das estradas, para os índices delas não mudarem.
    for loop in D.get("loops", []):
        p = ring(loop["path"])
        rise = np.maximum(at(h, p[:-1]), loop["lowest"])
        for _ in range(12):
            rise = (np.roll(rise, 1) + 2 * rise + np.roll(rise, -1)) / 4
        kind = np.full(len(p), loop["surface"])
        time, tight = travel(p, kind)
        roads.append({"path": p, "y": np.r_[rise, rise[0]], "kind": kind, "time": time, "tight": tight, "bridge": np.zeros(len(p), bool),
                      "grade": float(np.abs(np.diff(rise)).max() / 4), "from": loop["place"], "to": loop["place"], "loop": loop})
    ground = np.zeros((N, N, 4), np.uint8)
    road_d = np.full((N, N), 1e6)
    for road in roads:
        d, l = near(road["path"], road["y"], 100)
        w = (1 - smooth(6, 90, d)) * smooth(10, 24, dist)
        # Onde duas estradas se encontram, vale a mais próxima.
        w *= smooth(-12, 12, road_d - d)
        h = h * (1 - w) + l * w
        ground[..., 1] = np.where(d < road_d, 0 if road["kind"][len(road["kind"]) // 2] == "asphalt" or "asphalt" in road["kind"] else 128, ground[..., 1])
        road_d = np.minimum(road_d, d)
    # Perto do rio a pista não puxa o relevo; a encosta não pode ficar mais alta que a ponte.
    for road in roads:
        spans = np.flatnonzero(road["bridge"])
        if not len(spans):
            continue
        near_span = np.zeros(len(road["path"]), bool)
        for k in spans:
            near_span[max(0, k - 8):k + 9] = True
        d, l = near(road["path"][near_span], road["y"][near_span], 40)
        roof = l - np.where(near(road["path"][road["bridge"]], road["y"][road["bridge"]], 40)[0] < 6, 0.5, 0.0) + np.maximum(d - 6, 0) * 0.7
        h = np.where(d < 40, np.minimum(h, roof), h)
    # Planos pequenos para uma construção na encosta, na altura do próprio lugar. Depois das
    # estradas, que também mexem no chão em volta.
    for p in D.get("levels", []):
        q = np.hypot(X - p["at"][0], Z - p["at"][1])
        h = h + (float(at(h, np.array(p["at"], float))) - h) * (1 - smooth(p["radius"], p["radius"] * 1.7, q))
    h = sculpt(h, fine_distance(roads, road_d))
    # Bacias alagadas: o fundo desce em 5 m a partir da borda do desenho.
    for p in D.get("ponds", []):
        if p.get("tide"):
            continue
        inside, q = region(p["shape"])
        h = np.where(inside, np.minimum(h, h + (p["floor"] - h) * smooth(0, 5, q)), h)
        rim = h[~inside & (q < 6)].min()
        if rim < p["level"] + 0.15 and not p.get("open"):
            print(f"   ATENÇÃO: a água de {p['id']} escorre, borda em {rim:.2f}")
    for road in roads:
        if "loop" in road:
            road["bridge"] = at(h, road["path"]) < road["y"] - 0.7
    road_d = fine_distance(roads, road_d)
    gz, gx = np.gradient(h, STEP)
    steep = np.hypot(gx, gz)
    snow = smooth(SNOW_LINE - 14, SNOW_LINE + 10, h + 7 * noise(60, 33))
    forest = smooth(-.25, .35, fbm(14, 3, 60) + .15) * smooth(7, 16, road_d) * smooth(17, 34, dist) * smooth(1.5, 5, h) * (1 - smooth(.75, 1.1, steep))
    forest = np.where((ld < shore + 8) & behind, 0, forest)
    for p in D["places"] + D["reserved"]:
        forest *= smooth(p["radius"] * .85, p["radius"] * 1.2, np.hypot(X - p["center"][0], Z - p["center"][1]))
    for p in D["poi"]:
        clear = p.get("flat", 14)
        forest *= smooth(clear * .8, clear * 1.25 + 8, np.hypot(X - p["at"][0], Z - p["at"][1]))
    # Entradas e ruas de terra: só o piso batido, sem pista nem placas. O valor nunca chega
    # ao da pista, para o chão não descer sob uma fita que não existe.
    lanes = [{"path": curve(l["path"])} for l in D["lanes"]]
    lane_d = fine_distance(lanes, np.full((N, N), 1e6))
    forest *= smooth(5, 11, lane_d)
    off_road = smooth(5, 9, road_d)
    road_d = np.minimum(road_d, 3.95 + np.maximum(lane_d - 2.4, 0))
    # A mata que acompanha um circuito, menos onde o caso pede limpo.
    for loop in D.get("loops", []):
        q, _ = profile([[x, z, 0] for x, z in ring(loop["path"])])
        woods = loop["woods"]
        belt = (q > woods["from"]) & (q < woods["to"]) & (h > 1.0) & (road_d > 7)
        forest = np.where(belt, np.maximum(forest, 0.47), forest)
        for x, z, clear in woods["clear"]:
            forest = np.where(np.hypot(X - x, Z - z) < clear, 0, forest)
    ground[..., 0] = np.clip(road_d * 10, 0, 255)
    # Na serra a entrada aparece pisada na neve.
    ground[..., 2] = snow * (1 - 0.55 * (1 - smooth(2, 4.5, lane_d)) * off_road) * 255
    ground[..., 3] = forest * 255
    D["_ground"] = ground
    D["_water"] = level
    D["_lake"] = {"level": float(lake_level), "first": int(lake), "last": int(dam)}
    return h, coast, r, bed, (dam, lake, lake_level), roads, nodes


def report(roads, names):
    total = 0
    for i, r in enumerate(roads):
        m = len(r["path"]) * 4
        total += m
        print(f"{i:2} {names[r['from']]:>20} - {names[r['to']]:<20} {m/1000:.2f} km  {int(r['time']//60)}:{int(r['time']%60):02d}"
              f"  curva min {r['tight']:.0f} m  rampa {r['grade']*100:.0f}%  neve {np.mean(r['kind']=='snow')*100:.0f}%  pontes {int(np.sum(np.diff(r['bridge'].astype(int))==1))}")
    print(f"total {total/1000:.1f} km")


if __name__ == "__main__":
    world = build()
    h, coast, river, bed, dam, roads, nodes = world
    names = {p["id"]: p["name"] for p in D["places"]} | {"J": "Encruzilhada Sul"}
    report(roads, names)
    print("relevo", h.min().round(), h.max().round())
    (HERE / "alkor_baked.json").write_text(json.dumps({
        "roads": [{"from": r["from"], "to": r["to"], "seconds": round(r["time"]),
                   "points": [[round(float(a), 1), round(float(y), 2), round(float(b), 1)] for (a, b), y in zip(r["path"], r["y"])],
                   "surface": "".join(k[0] for k in r["kind"]), "bridge": "".join("1" if b else "0" for b in r["bridge"])} for r in roads],
        "lake": D["_lake"], "river": [[round(float(a), 1), round(float(y), 2), round(float(b), 1)] for (a, b), y in zip(river, bed)]}, separators=(",", ":")))
    # 1/64 m: o relevo guardado repete valores e o zlib rende mais.
    height = (np.round(h * 64) / 64).astype("<f4")
    (HERE / "alkor_height.bin").write_bytes(zlib.compress(height.tobytes(), 9))
    (HERE / "alkor_ground.bin").write_bytes(zlib.compress(D["_ground"].tobytes(), 9))
    for r in roads:
        off = np.abs(at(h, r["path"]) - r["y"])[~r["bridge"]]
        clear = r["y"][r["bridge"]] - at(D["_water"], r["path"][r["bridge"]])
        if len(clear) and clear.min() < 2.5:
            print(f"   ATENÇÃO: ponte a {clear.min():.1f} m da água")
        poke = np.max(at(h, r["path"]) - r["y"])
        if poke > 1.0:
            print(f"   ATENÇÃO: o chão passa {poke:.1f} m acima da pista")
        print(f"   pista x terreno {r['from'][:8]}>{r['to'][:8]}: máx {off.max():.2f} m, média {off.mean():.2f}")
    if "--sketch" in sys.argv:
        from world_sketch import draw
        draw(world, D, names, sys.argv[sys.argv.index("--sketch") + 1])
