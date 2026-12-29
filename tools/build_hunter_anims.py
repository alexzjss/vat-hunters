#!/usr/bin/env python3
"""Converte clipes CC0 da Universal Animation Library (Quaternius) para o jogo.

Uso: python3 -I tools/build_hunter_anims.py UAL1_Standard.glb UAL2_Standard.glb

Saída (game/assets/animations/hunter_clips.json): por clipe e por osso mixamo,
a rotação global de cada quadro relativa à pose T, já no espaço do personagem
do jogo (frente em -Z). O retarget para cada esqueleto acontece ao carregar.
"""
import json
import math
import struct
import sys
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "game/assets/animations/hunter_clips.json"
FPS = 30
# Nome no jogo -> (nome na biblioteca, repete)
CLIPS = {
    "idle": ("Idle_Loop", True), "walk": ("Walk_Loop", True),
    "jog": ("Jog_Fwd_Loop", True), "sprint": ("Sprint_Loop", True),
    "kneel": ("Fixing_Kneeling", True), "death": ("Death01", False),
    "pickup": ("PickUp_Table", False), "interact": ("Interact", False),
    "throw": ("OverhandThrow", False), "pour": ("Farm_Watering", False),
    "sprinkle": ("Farm_PlantSeed", False), "slash": ("Sword_Regular_A", False),
    "slash_rec": ("Sword_Regular_A_Rec", False),
    "torch": ("Idle_Torch_Loop", True), "lantern": ("Idle_Lantern_Loop", True),
    "pistol": ("Pistol_Idle_Loop", True),
    "zombie_idle": ("Zombie_Idle_Loop", True), "zombie_walk": ("Zombie_Walk_Fwd_Loop", True),
    "scratch": ("Zombie_Scratch", False),
}
# osso mixamo: (UAL1, UAL2, filho mixamo usado para alinhar a pose de repouso)
BONES = {"Hips": ("DEF-hips", "pelvis", None), "Spine": ("DEF-spine.001", "spine_01", None),
         "Spine1": ("DEF-spine.002", "spine_02", None), "Spine2": ("DEF-spine.003", "spine_03", None),
         "Neck": ("DEF-neck", "neck_01", None), "Head": ("DEF-head", "Head", None)}
for side, s, low in (("Left", "L", "l"), ("Right", "R", "r")):
    BONES.update({
        side + "Shoulder": (f"DEF-shoulder.{s}", f"clavicle_{low}", side + "Arm"),
        side + "Arm": (f"DEF-upper_arm.{s}", f"upperarm_{low}", side + "ForeArm"),
        side + "ForeArm": (f"DEF-forearm.{s}", f"lowerarm_{low}", side + "Hand"),
        side + "Hand": (f"DEF-hand.{s}", f"hand_{low}", side + "HandMiddle1"),
        side + "UpLeg": (f"DEF-thigh.{s}", f"thigh_{low}", side + "Leg"),
        side + "Leg": (f"DEF-shin.{s}", f"calf_{low}", side + "Foot"),
        side + "Foot": (f"DEF-foot.{s}", f"foot_{low}", None),
        side + "ToeBase": (f"DEF-toe.{s}", f"ball_{low}", None),
    })
    for digit in ("Thumb", "Index", "Middle", "Ring", "Pinky"):
        d = digit.lower()
        ual1 = "thumb" if digit == "Thumb" else "f_" + d
        for i in (1, 2, 3):
            BONES[f"{side}Hand{digit}{i}"] = (f"DEF-{ual1}.0{i}.{s}", f"{d}_0{i}_{low}",
                                              f"{side}Hand{digit}{i + 1}" if i < 3 else None)


def qmul(a, b):
    ax, ay, az, aw = a
    bx, by, bz, bw = b
    return (aw * bx + ax * bw + ay * bz - az * by, aw * by - ax * bz + ay * bw + az * bx,
            aw * bz + ax * by - ay * bx + az * bw, aw * bw - ax * bx - ay * by - az * bz)


def qinv(q):
    return (-q[0], -q[1], -q[2], q[3])


def qrot(q, v):
    return qmul(qmul(q, (*v, 0.0)), qinv(q))[:3]


def qnorm(q):
    n = math.sqrt(sum(c * c for c in q))
    return tuple(c / n for c in q)


def nlerp(a, b, t):
    if sum(x * y for x, y in zip(a, b)) < 0:
        b = tuple(-c for c in b)
    return qnorm(tuple(x + (y - x) * t for x, y in zip(a, b)))


class Glb:
    def __init__(self, path):
        data = Path(path).read_bytes()
        size = struct.unpack_from("<I", data, 12)[0]
        self.json = json.loads(data[20:20 + size])
        self.bin = data[28 + size:]
        self.nodes = self.json["nodes"]
        self.parent = {c: i for i, n in enumerate(self.nodes) for c in n.get("children", [])}
        self.index = {n.get("name"): i for i, n in enumerate(self.nodes)}

    def read(self, accessor):
        a = self.json["accessors"][accessor]
        view = self.json["bufferViews"][a["bufferView"]]
        width = {"SCALAR": 1, "VEC3": 3, "VEC4": 4}[a["type"]]
        assert a["componentType"] == 5126, "esperado float"
        start = view.get("byteOffset", 0) + a.get("byteOffset", 0)
        stride = view.get("byteStride", width * 4)
        return [struct.unpack_from(f"<{width}f", self.bin, start + i * stride) for i in range(a["count"])]

    def pose(self, local):
        """Transforma global (rotação, posição) de cada nó; ignora escala != 1 só nos ancestrais."""
        cache = {}

        def solve(i):
            if i not in cache:
                node = self.nodes[i]
                t = local.get((i, "translation"), node.get("translation", (0, 0, 0)))
                r = local.get((i, "rotation"), node.get("rotation", (0, 0, 0, 1)))
                s = node.get("scale", (1, 1, 1))
                if i in self.parent:
                    pr, pt, ps = solve(self.parent[i])
                    moved = qrot(pr, tuple(t[k] * ps[k] for k in range(3)))
                    cache[i] = (qmul(pr, r), tuple(pt[k] + moved[k] for k in range(3)),
                                tuple(ps[k] * s[k] for k in range(3)))
                else:
                    cache[i] = (tuple(r), tuple(t), tuple(s))
            return cache[i]

        for i in range(len(self.nodes)):
            solve(i)
        return cache


def sample(times, values, t, rotation):
    if t <= times[0]:
        return values[0]
    if t >= times[-1]:
        return values[-1]
    hi = next(i for i, x in enumerate(times) if x >= t)
    f = (t - times[hi - 1]) / (times[hi] - times[hi - 1])
    a, b = values[hi - 1], values[hi]
    return nlerp(a, b, f) if rotation else tuple(x + (y - x) * f for x, y in zip(a, b))


TURN = (0.0, 1.0, 0.0, 0.0)  # biblioteca olha para +Z, o jogo para -Z


def main(paths):
    out = {"source": "Universal Animation Library 1 e 2 (Quaternius, CC0 1.0)", "fps": FPS, "rest": {}, "clips": {}}
    for column, path in enumerate(paths):
        glb = Glb(path)
        ids = {bone: glb.index[names[column]] for bone, names in BONES.items()}
        rest = glb.pose({})
        hips_height = rest[ids["Hips"]][1][1]
        if column == 0:
            for bone, (_, _, child) in BONES.items():
                if child is None:
                    continue
                if child in ids:
                    end = rest[ids[child]][1]
                else:  # última falange: segue o eixo do próprio osso
                    moved = qrot(rest[ids[bone]][0], (0, 1, 0))
                    end = tuple(rest[ids[bone]][1][k] + moved[k] for k in range(3))
                v = qrot(TURN, tuple(end[k] - rest[ids[bone]][1][k] for k in range(3)))
                n = math.sqrt(sum(c * c for c in v))
                out["rest"][bone] = [child, [round(c / n, 5) for c in v]]
        animations = {a["name"]: a for a in glb.json["animations"]}
        for clip, (name, loop) in CLIPS.items():
            if name not in animations:
                continue
            anim = animations[name]
            channels = []
            for channel in anim["channels"]:
                sampler = anim["samplers"][channel["sampler"]]
                target = channel["target"]
                if target["path"] == "scale":
                    continue
                channels.append(((target["node"], target["path"]),
                                 [x[0] for x in glb.read(sampler["input"])], glb.read(sampler["output"])))
            length = max(times[-1] for _, times, _ in channels)
            frames = max(2, round(length * FPS) + 1)
            hips, bones = [], {bone: [] for bone in BONES}
            for f in range(frames):
                t = length * f / (frames - 1)
                pose = glb.pose({key: sample(times, values, t, key[1] == "rotation")
                                 for key, times, values in channels})
                at, was = pose[ids["Hips"]][1], rest[ids["Hips"]][1]
                moved = qrot(TURN, tuple((at[k] - was[k]) / hips_height for k in range(3)))
                hips += [round(c, 4) for c in moved]
                for bone, i in ids.items():
                    delta = qmul(pose[i][0], qinv(rest[i][0]))
                    delta = qnorm(qmul(qmul(TURN, delta), qinv(TURN)))
                    bones[bone] += [round(c, 4) for c in delta]
            out["clips"][clip] = {"length": round(length, 4), "loop": loop, "frames": frames,
                                  "hips": hips, "bones": bones}
    missing = set(CLIPS) - set(out["clips"])
    assert not missing, f"clipes ausentes: {missing}"
    OUT.write_text(json.dumps(out, separators=(",", ":")))
    print(f"{OUT}: {len(out['clips'])} clipes, {OUT.stat().st_size // 1024} KiB")


if __name__ == "__main__":
    main(sys.argv[1:3])
