"""Esqueleto das duas formas da Mulher de Branco, que vinham sem ossos: corpo, dedos,
vestido em seis correntes e cabelo. Os pesos do corpo vêm do Blender (calor); os do pano
e do cabelo, da altura e do ângulo em volta do quadril.
Uso: python helena.py <noiva|afogada> [pasta de saída]"""
import io
import math
import os
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from dedos import Surface, add_fingers, share, smooth
from glb import Glb, Rig, aim, quaternion

MODELS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/models/characters")
# Tudo em fração da altura; x cresce para a direita dela, a frente é -z.
FORMS = {
    "noiva": {
        "file": "remanso_mulher",
        "core": [("Hips", None, (0, .545, -.035), (0, .60, -.04)), ("Spine", "Hips", (0, .60, -.04), (0, .66, -.045)),
                 ("Spine1", "Spine", (0, .66, -.045), (0, .72, -.045)), ("Spine2", "Spine1", (0, .72, -.045), (0, .80, -.02)),
                 ("Neck", "Spine2", (0, .815, -.015), (0, .87, -.03)), ("Head", "Neck", (0, .87, -.03), (0, .985, -.035))],
        "arm": [("Shoulder", "Spine2", (.025, .80, -.012)), ("Arm", "Shoulder", (.105, .79, -.003)), ("ForeArm", "Arm", (.121, .64, -.003)),
                ("Hand", "ForeArm", (.144, .53, -.018)), (None, None, (.156, .42, -.03))],
        "legs": {"Left": [(-.045, .53, -.035), (-.043, .29, -.055), (-.042, .045, -.035), (-.042, .015, -.08), (-.042, .01, -.11)],
                 "Right": [(.045, .53, -.035), (.028, .29, -.05), (.015, .045, -.03), (.013, .015, -.07), (.013, .01, -.10)]},
        "skirt": (.50, .02), "leg_radius": .040, "skin": True,
        "hair": [[(0, .93, .035), (0, .85, .055), (0, .77, .062), (0, .69, .045)]],
    },
    "afogada": {
        "file": "remanso_mulher_afogada",
        "core": [("Hips", None, (0, .57, -.012), (0, .63, -.015)), ("Spine", "Hips", (0, .63, -.015), (0, .68, -.02)),
                 ("Spine1", "Spine", (0, .68, -.02), (0, .74, -.02)), ("Spine2", "Spine1", (0, .74, -.02), (0, .81, -.005)),
                 ("Neck", "Spine2", (0, .82, 0), (0, .865, -.01)), ("Head", "Neck", (0, .865, -.01), (0, .985, -.01))],
        "arm": [("Shoulder", "Spine2", (.025, .81, .0)), ("Arm", "Shoulder", (.10, .795, .005)), ("ForeArm", "Arm", (.130, .645, -.012)),
                ("Hand", "ForeArm", (.156, .525, -.078)), (None, None, (.162, .415, -.12))],
        "legs": {s: [(k * .045, .55, -.012), (k * .045, .30, -.02), (k * .045, .06, .012), (k * .048, .018, -.05), (k * .05, .01, -.10)]
                 for s, k in (("Left", -1), ("Right", 1))},
        "skirt": (.62, .05), "leg_radius": .034, "skin": False,
        "hair": [[(x, .92, z), (x * 1.3, .81, z + .03), (x * 1.5, .70, z + .045), (x * 1.5, .59, z + .05)] for x, z in ((0, .045), (-.05, .035), (.05, .030))],
    },
}
CHAINS = 6


def colors(glb, part):
    """Cor da textura em cada vértice."""
    from PIL import Image
    doc = glb.doc
    texture = doc["materials"][part["material"]]["pbrMetallicRoughness"]["baseColorTexture"]["index"]
    image = doc["images"][doc["textures"][texture]["source"]]
    view = doc["bufferViews"][image["bufferView"]]
    start = view.get("byteOffset", 0)
    picture = np.asarray(Image.open(io.BytesIO(bytes(glb.bin[start:start + view["byteLength"]]))).convert("RGB"), float) / 255
    uv = glb.read(part["attributes"]["TEXCOORD_0"]) % 1.0
    h, w = picture.shape[:2]
    return picture[np.minimum((uv[:, 1] * h).astype(int), h - 1), np.minimum((uv[:, 0] * w).astype(int), w - 1)]


def bones_of(form):
    out = list(form["core"])
    for side, k in (("Left", -1), ("Right", 1)):
        arm = form["arm"]
        for (name, up, at), (_, _, to) in zip(arm, arm[1:]):
            mirror = lambda p: (p[0] * k, p[1], p[2])
            out.append((side + name, up if up == "Spine2" else side + up, mirror(at), mirror(to)))
        leg = form["legs"][side]
        for name, up, at, to in zip(("UpLeg", "Leg", "Foot", "ToeBase"), ("Hips", side + "UpLeg", side + "Leg", side + "Foot"), leg, leg[1:]):
            out.append((side + name, up, at, to))
    return out


def heat(skin, faces, bones):
    """Pesos automáticos do Blender sobre a malha soldada."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mesh = bpy.data.meshes.new("corpo")
    good = [f for f in faces.tolist() if len(set(f)) == 3]
    # Em escala maior o solucionador de calor é mais estável.
    mesh.from_pydata([tuple(p * 10) for p in skin.at], [], good)
    body = bpy.data.objects.new("corpo", mesh)
    bpy.context.collection.objects.link(body)
    rig = bpy.data.objects.new("rig", bpy.data.armatures.new("rig"))
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    for name, up, head, tail in bones:
        bone = rig.data.edit_bones.new(name)
        bone.head, bone.tail = [v * 10 for v in head], [v * 10 for v in tail]
        if up:
            bone.parent = rig.data.edit_bones[up]
    bpy.ops.object.mode_set(mode="OBJECT")
    body.select_set(True)
    rig.select_set(True)
    bpy.ops.object.parent_set(type="ARMATURE_AUTO")
    out = np.zeros((len(skin.at), len(bones)))
    column = {body.vertex_groups[name].index: i for i, (name, *_) in enumerate(bones) if name in body.vertex_groups}
    for v in body.data.vertices:
        for g in v.groups:
            if g.group in column:
                out[v.index, column[g.group]] = g.weight
    return out


def nearest(skin, bones):
    """Reserva para vértice sem peso: os dois ossos mais próximos."""
    out = np.zeros((len(skin.at), len(bones)))
    for i, (_, _, head, tail) in enumerate(bones):
        a, b = np.array(head), np.array(tail)
        t = np.clip((skin.at - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
        out[:, i] = 1 / (np.linalg.norm(skin.at - a - np.outer(t, b - a), axis=1) + 0.004) ** 5
    return out / out.sum(1, keepdims=True)


def segment(points, a, b):
    a, b = np.array(a), np.array(b)
    t = np.clip((points - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)
    return np.linalg.norm(points - a - np.outer(t, b - a), axis=1)


def main(which, out):
    form = FORMS[which]
    glb = Glb(os.path.join(MODELS, form["file"] + ".glb"))
    if glb.doc.get("skins"):
        sys.exit(which + " já tem esqueleto")
    node, part = glb.body()
    points = glb.read(part["attributes"]["POSITION"]).astype(float)
    faces = glb.read(part["indices"]).reshape(-1, 3).astype(int)
    skin = Surface(points, faces)
    p = skin.at
    bones = bones_of(form)
    core = heat(skin, skin.inv[faces], bones)
    bare = core.sum(1) < 0.2
    core[bare] = nearest(skin, bones)[bare]
    core /= core.sum(1, keepdims=True)
    print(which, "sem calor:", int(bare.sum()), "de", len(p))

    # Nós: uma raiz e os ossos do corpo, virados para a ponta como nos outros modelos.
    doc = glb.doc
    base = len(doc["nodes"])
    doc["nodes"].append({"name": "Armature", "children": []})
    doc["skins"] = [{"joints": [], "skeleton": base}]
    name, _, head, tail = bones[0]
    first = {"name": "mixamorig_" + name, "translation": list(map(float, head)),
             "rotation": [float(v) for v in quaternion(aim(np.subtract(tail, head), np.array([1.0, 0, 0])))]}
    doc["nodes"].append(first)
    doc["nodes"][base]["children"].append(base + 1)
    doc["skins"][0]["joints"].append(base + 1)
    rig = Rig(glb)
    for name, up, head, tail in bones[1:]:
        rig.add(name, up, np.array(head, float), np.array(tail, float), (1, 0, 0))
    full = core[skin.inv]
    for side in ("Left", "Right"):
        moved, inside = add_fingers(rig, skin, full, side)
        full = share(rig, skin, full, side, moved, inside)
        print(which, side, list(moved))
    welded = np.zeros((len(p), full.shape[1]))
    welded[skin.inv] = full

    # Vestido: seis correntes em volta do quadril, três ossos cada.
    top, bottom = form["skirt"]
    middle = np.array([0, -.035 if which == "noiva" else -.012])
    levels = np.linspace(top - 0.03, bottom, 4)
    angles = [2 * math.pi * k / CHAINS for k in range(CHAINS)]
    arms = [rig.index[n] for n in rig.index if any(w in n for w in ("Arm", "Hand", "Shoulder"))]
    reach = welded[:, arms].sum(1)
    flat = p[:, [0, 2]] - middle
    spin = np.arctan2(flat[:, 0], -flat[:, 1])
    ids = []
    for k, angle in enumerate(angles):
        way = np.array([math.sin(angle), -math.cos(angle)])
        knots = []
        for level in levels:
            ring = (np.abs(p[:, 1] - level) < 0.025) & (np.abs(np.angle(np.exp(1j * (spin - angle)))) < 0.5) & (reach < 0.4)
            radius = np.quantile(np.linalg.norm(flat[ring], axis=1), 0.8) if ring.any() else 0.1
            knots.append(np.array([middle[0] + way[0] * radius, level, middle[1] + way[1] * radius]))
        up = "Hips"
        row = []
        for i in range(3):
            row.append(rig.add("Skirt%d_%d" % (k + 1, i + 1), up, knots[i], knots[i + 1], (1, 0, 0)))
            up = "Skirt%d_%d" % (k + 1, i + 1)
        ids.append(row)
    hair = []
    for c, chain in enumerate(form["hair"]):
        up, row = "Head", []
        for i in range(3):
            row.append(rig.add("Hair%d_%d" % (c + 1, i + 1), up, np.array(chain[i], float), np.array(chain[i + 1], float), (1, 0, 0)))
            up = "Hair%d_%d" % (c + 1, i + 1)
        hair.append((np.array(chain), row))
    wide = np.zeros((len(p), len(rig.index)))
    wide[:, :welded.shape[1]] = welded
    welded = wide

    tone = np.zeros((len(p), 3))
    tone[skin.inv] = colors(glb, part)
    legs = [form["legs"][s] for s in ("Left", "Right")]
    near_leg = np.min([segment(p, a, b) for leg in legs for a, b in zip(leg, leg[1:])], axis=0)
    limb = 1 - smooth(near_leg, form["leg_radius"], form["leg_radius"] * 1.35)
    if form["skin"]:
        # A perna aparece na fenda: pele é bem mais quente que o pano.
        warm = tone[:, 0] - tone[:, 2]
        limb = np.maximum(limb * smooth(warm, 0.14, 0.24), (p[:, 1] < 0.035) * limb * smooth(warm, 0.10, 0.2))
    else:
        limb *= 1 - smooth(p[:, 1], 0.16, 0.25)
    # Cada perna só obedece aos ossos do próprio lado: sem isto os pés ficam colados.
    split = (legs[0][2][0] + legs[1][2][0]) / 2
    for side, other in (("Left", p[:, 0] > split), ("Right", p[:, 0] <= split)):
        for n in ("UpLeg", "Leg", "Foot", "ToeBase"):
            welded[other, rig.index[side + n]] = 0
    lost = welded.sum(1) < 1e-6
    welded[lost, rig.index["Hips"]] = 1
    welded /= welded.sum(1, keepdims=True)
    # Sola e peito do pé, mesmo longe do osso, são pé e não pano.
    if not form["skin"]:
        limb = np.maximum(limb, (p[:, 1] < 0.028).astype(float))
    cloth = smooth(top - p[:, 1], -0.02, 0.09) * (1 - limb) * (1 - smooth(reach, 0.25, 0.6))
    ring = np.zeros((len(p), CHAINS))
    for k, angle in enumerate(angles):
        gap = np.abs(np.angle(np.exp(1j * (spin - angle))))
        ring[:, k] = np.clip(1 - gap / (2 * math.pi / CHAINS), 0, 1)
    ring /= ring.sum(1, keepdims=True)
    lower = (levels[0] - p[:, 1]) / (levels[0] - levels[1])
    down = np.stack([1 - smooth(lower, 0.75, 1.25), smooth(lower, 0.75, 1.25) * (1 - smooth(lower, 1.75, 2.25)), smooth(lower, 1.75, 2.25)], 1)
    welded *= (1 - cloth)[:, None]
    for k in range(CHAINS):
        for i in range(3):
            welded[:, ids[k][i]] += cloth * ring[:, k] * down[:, i]

    # Cabelo e véu: atrás das costas, do couro cabeludo para baixo.
    if form["skin"]:
        dark = 1 - smooth(tone.max(1), 0.16, 0.30)
        loose = dark * smooth(p[:, 2], -0.005, 0.03) * smooth(p[:, 1], 0.64, 0.69)
    else:
        # Na altura da saia o véu está mais para trás que o pano dela.
        back = np.interp(p[:, 1], [0.60, 0.66, 0.70], [0.076, 0.070, 0.050])
        loose = smooth(p[:, 2], back, back + 0.010) * smooth(p[:, 1], 0.575, 0.595)
    loose *= 1 - smooth(p[:, 1], 0.86, 0.94)
    loose *= 1 - smooth(reach, 0.5, 0.9)
    gaps = np.stack([np.min([segment(p, a, b) for a, b in zip(chain, chain[1:])], axis=0) for chain, _ in hair], 1)
    own = 1 / (gaps + 0.01) ** 3
    own /= own.sum(1, keepdims=True)
    welded *= (1 - loose)[:, None]
    for c, (chain, row) in enumerate(hair):
        s = np.interp(-p[:, 1], -chain[:, 1], [0, 1, 2, 3])
        parts = np.stack([1 - smooth(s, 0.7, 1.3), smooth(s, 0.7, 1.3) * (1 - smooth(s, 1.7, 2.3)), smooth(s, 1.7, 2.3)], 1)
        for i in range(3):
            welded[:, row[i]] += loose * own[:, c] * parts[:, i]

    # A malha veio fundida em peça única: solta o véu da saia, um pé do outro e o pé do pano.
    groups = {"hair": [i for _, row in hair for i in row], "cloth": [i for row in ids for i in row],
              "left": [rig.index["Left" + n] for n in ("Leg", "Foot", "ToeBase")], "right": [rig.index["Right" + n] for n in ("Leg", "Foot", "ToeBase")]}
    mostly = {k: welded[:, v].sum(1) > 0.55 for k, v in groups.items()}
    tri = skin.inv[faces]
    cut = np.zeros(len(faces), bool)
    for a, b in (("hair", "cloth"), ("left", "right"), ("left", "cloth"), ("right", "cloth")):
        cut |= mostly[a][tri].any(1) & mostly[b][tri].any(1)
    part["indices"] = glb.add(faces[~cut].reshape(-1, 1), 5125, "SCALAR", 34963)
    print(which, "triângulos soltos:", int(cut.sum()), "de", len(faces))

    rig.bind(part, welded[skin.inv])
    node["skin"] = 0
    scene = doc["scenes"][doc.get("scene", 0)]
    scene["nodes"].append(base)
    os.makedirs(out, exist_ok=True)
    glb.save(os.path.join(out, form["file"] + ".glb"))
    print(which, len(rig.index), "ossos; pano", int((cloth > 0.5).sum()), "cabelo", int((loose > 0.5).sum()), "perna", int((limb > 0.5).sum()))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else MODELS)
