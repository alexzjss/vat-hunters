"""Passa movimentos CC0 (Universal Animation Library, Quaternius) para o esqueleto
de uma criatura e aplica por cima as camadas que a deixam "errada".

Espaço da criatura: x = frente, y = esquerda, z = cima; o modelo tem altura 1.
Requer bpy (pip install bpy). Usado por fantasma.py.
"""
import json
import math
import struct

import bpy
from mathutils import Matrix, Quaternion, Vector

FPS = 30
P = "mixamorig:"
FORWARD, LEFT, UP = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
# A biblioteca olha para -Y; a criatura, para +X.
TURN = Quaternion(UP, math.pi / 2)

UAL1 = {"Hips": "DEF-hips", "Spine": "DEF-spine.001", "Spine1": "DEF-spine.002", "Spine2": "DEF-spine.003",
        "Neck": "DEF-neck", "Head": "DEF-head"}
UAL2 = {"Hips": "pelvis", "Spine": "spine_01", "Spine1": "spine_02", "Spine2": "spine_03",
        "Neck": "neck_01", "Head": "Head"}
LIMBS1 = {"Shoulder": "DEF-shoulder", "Arm": "DEF-upper_arm", "ForeArm": "DEF-forearm", "Hand": "DEF-hand",
          "UpLeg": "DEF-thigh", "Leg": "DEF-shin", "Foot": "DEF-foot", "ToeBase": "DEF-toe"}
LIMBS2 = {"Shoulder": "clavicle", "Arm": "upperarm", "ForeArm": "lowerarm", "Hand": "hand",
          "UpLeg": "thigh", "Leg": "calf", "Foot": "foot", "ToeBase": "ball"}
FINGERS = ("Thumb", "Index", "Middle", "Ring", "Pinky")
for side, s1, s2 in (("Left", ".L", "_l"), ("Right", ".R", "_r")):
    for name in LIMBS1:
        UAL1[side + name] = LIMBS1[name] + s1
        UAL2[side + name] = LIMBS2[name] + s2


def frame(along, hint):
    """Base ortonormal com x no sentido do osso e z perto de "hint"."""
    x = along.normalized()
    y = hint.cross(x).normalized()
    return Matrix((x, y, x.cross(y))).transposed().to_quaternion()


class Library:
    """Clipes de origem, lidos em rotações do mundo por osso da criatura."""

    def __init__(self, path, names):
        before = set(bpy.data.actions)
        bpy.ops.import_scene.gltf(filepath=path)
        self.rig = next(o for o in bpy.context.selected_objects if o.type == "ARMATURE")
        self.actions = {a.name.split(".00")[0]: a for a in bpy.data.actions if a not in before}
        self.names = names
        bones = self.rig.data.bones
        self.rest = {k: bones[v].matrix_local.to_quaternion() for k, v in names.items()}
        self.head = {k: bones[v].head_local.copy() for k, v in names.items()}
        self.height = self.head["Hips"].z
        self.cache = {}

    def frames(self, clip):
        if clip in self.cache:
            return self.cache[clip]
        action = self.actions[clip]
        data = self.rig.animation_data or self.rig.animation_data_create()
        data.action = action
        if getattr(action, "slots", None):
            data.action_slot = action.slots[0]
        first, last = action.frame_range
        rate = bpy.context.scene.render.fps
        count = max(2, round((last - first) / rate * FPS) + 1)
        out = []
        for i in range(count):
            at = first + (last - first) * i / (count - 1)
            bpy.context.scene.frame_set(int(at), subframe=at - int(at))
            pose = self.rig.pose.bones
            turn = {k: pose[v].matrix.to_quaternion() @ self.rest[k].inverted() for k, v in self.names.items()}
            out.append((turn, pose[self.names["Hips"]].matrix.translation.copy()))
        self.cache[clip] = out
        return out


class Creature:
    def __init__(self, path):
        bpy.ops.import_scene.gltf(filepath=path)
        self.rig = next(o for o in bpy.context.selected_objects if o.type == "ARMATURE")
        for other in [o for o in bpy.context.selected_objects if o.type == "MESH"]:
            bpy.data.objects.remove(other)
        self.order = [b.name[len(P):] for b in self.rig.data.bones]
        bones = {b.name[len(P):]: b for b in self.rig.data.bones}
        self.parent = {n: b.parent.name[len(P):] if b.parent else None for n, b in bones.items()}
        self.rest = {n: b.matrix_local.to_quaternion() for n, b in bones.items()}
        self.head = {n: b.head_local.copy() for n, b in bones.items()}
        self.offset = {n: self.rest[self.parent[n]].inverted() @ (self.head[n] - self.head[self.parent[n]])
                       if self.parent[n] else self.head[n].copy() for n in self.order}
        self.fix = {}

    def align(self, lib):
        """Diferença entre as poses de repouso, osso a osso."""
        fix = {}
        src, dst = lib.head, self.head

        def put(name, tip, src_hint, dst_hint):
            a = TURN @ frame(src[tip] - src[name], src_hint)
            b = frame(dst[tip] - dst[name], dst_hint)
            fix[name] = a @ b.inverted()

        front = Vector((0, -1, 0))
        for side, sign in (("Left", 1), ("Right", -1)):
            put(side + "UpLeg", side + "Leg", front, FORWARD)
            put(side + "Leg", side + "Foot", front, FORWARD)
            put(side + "Foot", side + "ToeBase", UP, UP)
            fix[side + "ToeBase"] = fix[side + "Foot"]
            # Dobradiça do cotovelo: na origem é vertical; aqui sai do braço já dobrado.
            hinge = (dst[side + "ForeArm"] - dst[side + "Arm"]).cross(dst[side + "Hand"] - dst[side + "ForeArm"])
            put(side + "Arm", side + "ForeArm", UP * -sign, hinge)
            put(side + "ForeArm", side + "Hand", UP * -sign, hinge)
            grip = dst[side + "HandIndex1"] - dst[side + "HandPinky1"]
            along = dst[side + "HandMiddle1"] - dst[side + "Hand"]
            reach = Vector((sign, 0, 0))
            fix[side + "Hand"] = (TURN @ frame(reach, front)) @ frame(along, grip).inverted()
        return fix

    def base(self, lib, clip, time):
        """Pose do clipe no instante "time" (s), já no corpo da criatura."""
        if lib not in self.fix:
            self.fix[lib] = self.align(lib)
        fix = self.fix[lib]
        frames = lib.frames(clip)
        at = min(max(time * FPS, 0), len(frames) - 1)
        i = min(int(at), len(frames) - 2)
        one, two, w = frames[i], frames[i + 1], at - i
        world = {}
        for name in self.order:
            if name in lib.names:
                turn = one[0][name].slerp(two[0][name], w)
                if name in fix:
                    # Posição absoluta do membro: gira a origem e corrige o repouso.
                    world[name] = (TURN @ turn @ TURN.inverted()) @ fix[name] @ self.rest[name]
                else:
                    world[name] = (TURN @ turn @ TURN.inverted()) @ self.rest[name]
            else:
                up = self.parent[name]
                world[name] = world[up] @ self.rest[up].inverted() @ self.rest[name]
        ratio = self.head["Hips"].z / lib.height
        move = TURN @ (one[1].lerp(two[1], w) - lib.head["Hips"]) * ratio
        return Pose(self, world, self.head["Hips"] + move)


class Pose:
    def __init__(self, body, world, hips):
        self.body, self.world, self.hips = body, world, hips

    def blend(self, other, w):
        return Pose(self.body, {n: q.slerp(other.world[n], w) for n, q in self.world.items()},
                    self.hips.lerp(other.hips, w))

    def at(self):
        """Posição de cada junta."""
        out = {}
        for n in self.body.order:
            up = self.body.parent[n]
            out[n] = out[up] + self.world[up] @ self.body.offset[n] if up else self.hips.copy()
        return out

    def turn(self, name, lean=0.0, yaw=0.0, roll=0.0):
        """Graus somados: lean + = para a frente, yaw + = para a esquerda, roll + = para a direita."""
        q = Quaternion(UP, math.radians(yaw)) @ Quaternion(LEFT, math.radians(lean)) @ Quaternion(FORWARD, math.radians(roll))
        self.spin(name, q)

    def spin(self, name, q):
        moved = {name}
        self.world[name] = q @ self.world[name]
        for n in self.body.order:
            if self.body.parent[n] in moved:
                moved.add(n)
                self.world[n] = q @ self.world[n]

    def limb(self, root, mid, tip, goal, pole, weight=1.0):
        """IK de dois ossos: leva "tip" até "goal" com o joelho/cotovelo para "pole"."""
        if weight <= 0:
            return
        at = self.at()
        a, b, c = at[root], at[mid], at[tip]
        goal = c.lerp(goal, weight)
        l1, l2 = (b - a).length, (c - b).length
        reach = goal - a
        d = min(max(reach.length, abs(l1 - l2) + 1e-4), (l1 + l2) * 0.999)
        way = reach.normalized()
        side = pole - way * pole.dot(way)
        old = (b - a) - way * (b - a).dot(way)
        if old.length > 1e-4:
            side = old.normalized().lerp(side.normalized(), weight)
        side.normalize()
        x = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
        knee = a + way * x + side * math.sqrt(max(l1 * l1 - x * x, 0))
        self.spin(root, (b - a).rotation_difference(knee - a))
        at = self.at()
        self.spin(mid, (at[tip] - at[mid]).rotation_difference(a + way * d - at[mid]))

    def hand(self, side, goal, pole, along=None, palm=None, weight=1.0):
        self.limb(side + "Arm", side + "ForeArm", side + "Hand", goal, pole, weight)
        if along is not None and weight > 0:
            at = self.at()
            sign = 1 if side == "Left" else -1
            now_along = at[side + "HandMiddle1"] - at[side + "Hand"]
            across = at[side + "HandIndex1"] - at[side + "HandPinky1"]
            now_palm = now_along.cross(across) * -sign
            q = frame(along, palm) @ frame(now_along, now_palm).inverted()
            self.spin(side + "Hand", Quaternion().slerp(q, weight))

    def curl(self, side, amount, spread=0.0, thumb=None):
        """Fecha os dedos: 0 aberto, 1 punho. Negativo passa do ponto."""
        at = self.at()
        sign = 1 if side == "Left" else -1
        along = at[side + "HandMiddle1"] - at[side + "Hand"]
        across = (at[side + "HandIndex1"] - at[side + "HandPinky1"]).normalized()
        palm = (along.cross(across) * -sign).normalized()
        for f, finger in enumerate(FINGERS):
            for joint in (1, 2, 3):
                name = "%sHand%s%d" % (side, finger, joint)
                if name not in self.world:
                    continue
                if finger == "Thumb":
                    degrees = 28 * (amount if thumb is None else thumb)
                    axis = along.normalized()
                    self.spin(name, Quaternion(axis, math.radians(degrees * sign)))
                    continue
                late = 1 + 0.12 * (f - 1)
                degrees = (62, 78, 48)[joint - 1] * amount * late
                axis = (self.at()[name] - self.at()[side + "Hand"]).normalized().cross(palm)
                self.spin(name, Quaternion(axis.normalized(), math.radians(degrees)))
                if joint == 1 and spread:
                    self.spin(name, Quaternion(palm, math.radians(spread * (2.5 - f) * -sign)))

    def feet(self):
        at = self.at()
        return {s: (at[s + "Foot"].copy(), self.world[s + "Foot"].copy(), self.world[s + "ToeBase"].copy())
                for s in ("Left", "Right")}

    def plant(self, feet, pole=FORWARD):
        """Devolve os pés ao lugar depois de mexer no quadril."""
        for side, (at, foot, toe) in feet.items():
            out = LEFT if side == "Left" else -LEFT
            self.limb(side + "UpLeg", side + "Leg", side + "Foot", at, pole + out * 0.25)
            self.spin(side + "Foot", foot @ self.world[side + "Foot"].inverted())
            self.spin(side + "ToeBase", toe @ self.world[side + "ToeBase"].inverted())


def bake(body, name, seconds, make, loop):
    """Grava make(t) -> Pose num clipe do esqueleto."""
    rig = body.rig
    action = bpy.data.actions.new(name)
    data = rig.animation_data or rig.animation_data_create()
    data.action = action
    count = round(seconds * FPS)
    last = {}
    for i in range(count + 1):
        pose = make(0.0 if loop and i == count else i / FPS)
        for n in body.order:
            up = body.parent[n]
            local = pose.world[up].inverted() @ pose.world[n] if up else pose.world[n]
            rest = body.rest[up].inverted() @ body.rest[n] if up else body.rest[n]
            q = rest.inverted() @ local
            if n in last and last[n].dot(q) < 0:
                q.negate()
            last[n] = q
            bone = rig.pose.bones[P + n]
            bone.rotation_mode = "QUATERNION"
            bone.rotation_quaternion = q
            bone.keyframe_insert("rotation_quaternion", frame=i)
        hips = rig.pose.bones[P + "Hips"]
        hips.location = body.rest["Hips"].inverted() @ (pose.hips - body.head["Hips"])
        hips.keyframe_insert("location", frame=i)
    track = data.nla_tracks.new()
    track.name = name
    track.strips.new(name, 0, action)
    data.action = None


def export(body, path):
    for o in list(bpy.data.objects):
        if o is not body.rig:
            bpy.data.objects.remove(o)
    keep = {t.strips[0].action for t in body.rig.animation_data.nla_tracks}
    for a in list(bpy.data.actions):
        if a not in keep:
            bpy.data.actions.remove(a)
    bpy.context.scene.render.fps = FPS
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_animation_mode="NLA_TRACKS",
                              export_optimize_animation_size=False, export_skins=True, export_def_bones=False,
                              export_force_sampling=True, export_optimize_animation_keep_anim_armature=True)


def compact(path, tolerance=1e-4):
    """Tira do GLB o que não muda: escala e posição dos ossos (menos o quadril) e as
    repetições de um valor parado. Todo osso mantém sua rotação em todo clipe."""
    raw = open(path, "rb").read()
    size = struct.unpack("<I", raw[12:16])[0]
    doc = json.loads(raw[20:20 + size])
    blob = raw[28 + size:]
    hips = next(i for i, n in enumerate(doc["nodes"]) if n.get("name", "").endswith("Hips"))
    joints = set(doc["skins"][0]["joints"])
    out = bytearray()
    views, accessors, remap = [], [], {}
    parts = {"SCALAR": 1, "VEC3": 3, "VEC4": 4, "MAT4": 16}

    def values(index):
        a = doc["accessors"][index]
        v = doc["bufferViews"][a["bufferView"]]
        n = parts[a["type"]]
        start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        flat = struct.unpack_from("<%df" % (a["count"] * n), blob, start)
        return [flat[i:i + n] for i in range(0, len(flat), n)], a["type"]

    def store(rows, kind):
        key = (kind, tuple(rows))
        if key not in remap:
            views.append({"buffer": 0, "byteOffset": len(out), "byteLength": len(rows) * parts[kind] * 4})
            accessor = {"bufferView": len(views) - 1, "componentType": 5126, "count": len(rows), "type": kind}
            if kind == "SCALAR":
                accessor["min"], accessor["max"] = [min(r[0] for r in rows)], [max(r[0] for r in rows)]
            accessors.append(accessor)
            for row in rows:
                out.extend(struct.pack("<%df" % parts[kind], *row))
            remap[key] = len(accessors) - 1
        return remap[key]

    for skin in doc["skins"]:
        rows, kind = values(skin["inverseBindMatrices"])
        skin["inverseBindMatrices"] = store(rows, kind)
    for clip in doc["animations"]:
        channels, samplers = [], []
        for channel in clip["channels"]:
            target = channel["target"]
            if target["node"] not in joints or target["path"] == "scale" or target["path"] == "translation" and target["node"] != hips:
                continue
            sampler = clip["samplers"][channel["sampler"]]
            times, _ = values(sampler["input"])
            rows, kind = values(sampler["output"])
            if all(abs(a - b) < tolerance for row in rows for a, b in zip(row, rows[0])):
                times, rows = [times[0], times[-1]], [rows[0], rows[0]]
            samplers.append({"input": store(times, "SCALAR"), "output": store(rows, kind), "interpolation": "LINEAR"})
            channels.append({"sampler": len(samplers) - 1, "target": target})
        clip["channels"], clip["samplers"] = channels, samplers
    doc["bufferViews"], doc["accessors"] = views, accessors
    doc["buffers"] = [{"byteLength": len(out)}]
    text = json.dumps(doc, separators=(",", ":")).encode()
    text += b" " * (-len(text) % 4)
    with open(path, "wb") as file:
        file.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(out)))
        file.write(struct.pack("<I4s", len(text), b"JSON") + text)
        file.write(struct.pack("<I4s", len(out), b"BIN\0") + out)
