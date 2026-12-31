"""Dedos e mandíbula para as criaturas que só tinham 22 ossos. Acha os dedos pela
própria malha: cada ponta é um máximo da distância ao pulso pela superfície.
Uso: python dedos.py <criatura> [pasta de saída]"""
import os
import sys

import numpy as np
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components, dijkstra

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from glb import Glb, Rig

MODELS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/models/creatures")
# Mandíbula, em (frente, cima): dobradiça, canto da boca, lábio, queixo, ângulo; e meia largura.
JAWS = {
    "wendigo": ((0.008, 0.908), (0.041, 0.889), (0.071, 0.881), (0.064, 0.853), (0.014, 0.886), 0.020),
    "rawhead": ((0.140, 0.585), (0.243, 0.560), (0.343, 0.537), (0.300, 0.418), (0.185, 0.470), 0.075),
    "metamorfo_sem_rosto": ((-0.006, 0.900), (0.044, 0.882), (0.060, 0.8825), (0.052, 0.857), (0.006, 0.874), 0.022),
}
NAMES = {4: ["Index", "Middle", "Ring", "Pinky"], 3: ["Index", "Middle", "Ring"]}


def smooth(x, a, b):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Surface:
    """Malha soldada por posição: emendas de UV não contam como borda."""

    def __init__(self, points, faces):
        _, first, inv = np.unique(np.round(points, 5), axis=0, return_index=True, return_inverse=True)
        self.inv = inv.ravel()
        self.at = points[first]
        f = self.inv[faces]
        e = np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])
        e = e[e[:, 0] != e[:, 1]]
        size = np.linalg.norm(self.at[e[:, 0]] - self.at[e[:, 1]], axis=1) + 1e-9
        n = len(self.at)
        a = coo_matrix((size, (e[:, 0], e[:, 1])), (n, n)).tocsr()
        a.sum_duplicates()
        self.edges = a.maximum(a.T)

    def spread(self, values):
        """Valor por vértice soldado, a partir dos vértices da malha."""
        out = np.zeros(len(self.at))
        np.maximum.at(out, self.inv, values)
        return out


def fingertips(skin, start, inside):
    """[(ponta, comprimento, nível da base)], do dedo mais longo ao mais curto."""
    far = dijkstra(skin.edges, indices=int(np.argmin(np.linalg.norm(skin.at - start, axis=1))))
    region = np.where(inside & np.isfinite(far))[0]
    root, found = {}, []

    def find(x):
        while root[x] != x:
            x = root[x]
        return x

    e = skin.edges
    for v in region[np.argsort(-far[region])]:
        root[v] = v
        for u in e.indices[e.indptr[v]:e.indptr[v + 1]]:
            if u in root:
                a, b = find(u), find(v)
                if a != b:
                    if far[a] < far[b]:
                        a, b = b, a
                    if far[b] - far[v] > 0:
                        found.append((far[b] - far[v], b, far[v]))
                    root[b] = a
    found.sort(reverse=True)
    top = region[np.argmax(far[region])]
    return far, [(top, None)] + [(t, base) for _, t, base in found[:7]], [p for p, _, _ in found[:7]]


def add_fingers(rig, skin, weights, side):
    hand = rig.index[side + "Hand"]
    wrist = rig.joint(side + "Hand")[:3, 3]
    inside = skin.spread(weights[:, hand]) > 0.3
    far, tips, sizes = fingertips(skin, wrist, inside)
    middle = skin.at[inside].mean(0) - wrist
    middle /= np.linalg.norm(middle)
    # O mais longo nunca se funde em outro: sua base é a junção mais alta.
    # Dedo de verdade: comprido, e para o lado de lá da mão.
    longest = sizes[0]
    good = [tips[0]] + [tip for tip, size in zip(tips[1:], sizes) if size > 0.32 * longest and (skin.at[tip[0]] - wrist) @ middle > 0.02]
    bases = [b for _, b in good[1:]]
    good[0] = (good[0][0], float(max(bases)))
    good.sort(key=lambda tip: far[tip[0]])
    thumb, rest = good[0], good[1:]
    rest.sort(key=lambda tip: np.linalg.norm(skin.at[tip[0]] - skin.at[thumb[0]]))
    named = [("Thumb", thumb)] + list(zip(NAMES[len(rest)], rest))
    hint = np.cross(skin.at[rest[0][0]] - skin.at[rest[-1][0]], middle)
    part = np.zeros((len(skin.at), 0))
    claimed = np.zeros(len(skin.at), bool)
    plans = []
    # Quem se separa mais longe do pulso escolhe primeiro: os colados ficam cada um com o seu.
    for name, (tip, base) in sorted(named, key=lambda one: -one[1][1]):
        above = np.where(inside & (far > base + 1e-5))[0]
        _, label = connected_components(skin.edges[above][:, above])
        own = above[label == label[np.where(above == tip)[0][0]]]
        own = own[~claimed[own]]
        claimed[own] = True
        span = far[tip] - base
        s = (far[own] - base) / span
        # Eixo do dedo: centro de cada fatia, suavizado por uma parábola.
        cuts = np.linspace(0.05, 0.9, 9)
        near = np.exp(-((s[None, :] - cuts[:, None]) / 0.07) ** 2) + 1e-12
        axis = near @ skin.at[own] / near.sum(1, keepdims=True)
        curve = np.polyfit(cuts, axis, 2)
        line = lambda c: curve[0] * c * c + curve[1] * c + curve[2]
        root = -0.42 if name == "Thumb" else -0.30
        knots = [line(max(root, -0.2)) + (line(0.0) - line(0.1)) * 10 * min(0, root + 0.2) * 0.6, line(0.36), line(0.68), skin.at[tip]]
        plans.append((name, own, s, knots, span))
    moved = {}
    for name, own, s, knots, span in plans:
        up = side + "Hand"
        bones = []
        for k in range(3):
            bones.append(rig.add("%sHand%s%d" % (side, name, k + 1), up, knots[k], knots[k + 1], hint))
            up = "%sHand%s%d" % (side, name, k + 1)
        end = knots[3] + (knots[3] - knots[2]) * 0.12
        rig.add("%sHand%s4" % (side, name), up, knots[3], end, hint)
        moved[name] = (bones, own, s, knots, span)
    return moved, inside


def share(rig, skin, weights, side, moved, inside):
    """Reparte o peso da mão entre os dedos, com junta macia e palma que acompanha."""
    hand = rig.index[side + "Hand"]
    full = np.zeros((len(weights), len(rig.index)))
    full[:, :weights.shape[1]] = weights
    welded = np.zeros((len(skin.at), len(rig.index)))
    welded[:, hand] = 1
    for name, (bones, own, s, knots, span) in moved.items():
        # Palma junto da base: cede aos poucos para o nó do dedo.
        palm = np.where(inside)[0]
        along = (knots[1] - knots[0]) / np.linalg.norm(knots[1] - knots[0])
        rel = skin.at[palm] - knots[0]
        t = rel @ along
        off = np.linalg.norm(rel - np.outer(t, along), axis=1)
        width = span * (0.30 if name == "Thumb" else 0.22)
        soft = smooth(t, -0.15 * span, 0.45 * span) * (1 - smooth(off, 0.55 * width, 1.25 * width)) * 0.7
        free = welded[palm, hand] > 0.999
        welded[palm[free], bones[0]] = soft[free]
        welded[palm[free], hand] = 1 - soft[free]
    for name, (bones, own, s, knots, span) in moved.items():
        first = np.maximum(smooth(s, -0.25, 0.22), welded[own, bones[0]])
        two, three = smooth(s, 0.26, 0.46), smooth(s, 0.60, 0.76)
        welded[own] = 0
        welded[own, hand] = 1 - first
        welded[own, bones[0]] = first * (1 - two)
        welded[own, bones[1]] = first * two * (1 - three)
        welded[own, bones[2]] = first * two * three
    part = weights[:, hand:hand + 1]
    full[:, hand] = 0
    full += welded[skin.inv] * part
    return full


def add_jaw(rig, points, weights, name):
    hinge, corner, lip, chin, angle, half = JAWS[name]
    head = rig.index["Head"]
    jaw = rig.add("Jaw", "Head", np.array([hinge[0], hinge[1], 0.0]), np.array([chin[0], chin[1], 0.0]), (0, 0, 1))
    full = np.zeros((len(weights), len(rig.index)))
    full[:, :weights.shape[1]] = weights
    x, y, z = points.T
    size = np.hypot(chin[0] - hinge[0], chin[1] - hinge[1])
    # Abaixo da linha da boca; atrás do canto, a linha sobe até a dobradiça.
    line = np.interp(x, [hinge[0], corner[0], lip[0]], [hinge[1], corner[1], lip[1]])
    blur = np.interp(x, [hinge[0], corner[0], lip[0]], [0.22, 0.05, 0.015]) * size
    below = 1 - smooth(y - line, -blur, blur)
    back = smooth(x, hinge[0] - 0.12 * size, hinge[0] + 0.30 * size)
    # Perto do osso: queixo no meio, ângulos dos dois lados. O pescoço fica de fora.
    near = np.full(len(points), np.inf)
    c = np.array([chin[0], chin[1] + 0.12 * size, 0])
    for s in (-1, 1):
        for a, b in ((np.array([hinge[0], hinge[1], s * half * 1.05]), np.array([angle[0], angle[1], s * half])),
                     (np.array([angle[0], angle[1], s * half]), c)):
            t = np.clip((points - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
            near = np.minimum(near, np.linalg.norm(points - a - np.outer(t, b - a), axis=1))
    bone = 1 - smooth(near, 0.42 * size, 0.72 * size)
    w = below * back * bone * full[:, head]
    full[:, jaw] = w
    full[:, head] -= w
    return full


def main(name, out):
    glb = Glb(os.path.join(MODELS, name + ".glb"))
    _, part = glb.body()
    rig = Rig(glb)
    if "Jaw" in rig.index:
        sys.exit(name + " já tem dedos e mandíbula")
    points = glb.read(part["attributes"]["POSITION"]).astype(float)
    faces = glb.read(part["indices"]).reshape(-1, 3).astype(int)
    joints = glb.read(part["attributes"]["JOINTS_0"]).astype(int)
    parts = glb.read(part["attributes"]["WEIGHTS_0"]).astype(float)
    weights = np.zeros((len(points), len(rig.index)))
    np.add.at(weights, (np.arange(len(points))[:, None], joints), parts)
    skin = Surface(points, faces)
    for side in ("Left", "Right"):
        moved, inside = add_fingers(rig, skin, weights, side)
        weights = share(rig, skin, weights, side, moved, inside)
        print(name, side, {k: "%d vértices, %.3f" % (len(v[1]), v[4]) for k, v in moved.items()})
    weights = add_jaw(rig, points, weights, name)
    rig.bind(part, weights)
    os.makedirs(out, exist_ok=True)
    glb.save(os.path.join(out, name + ".glb"))
    print(name, len(rig.index), "ossos; mandíbula com", int((weights[:, rig.index["Jaw"]] > 0.5).sum()), "vértices")


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else MODELS)
