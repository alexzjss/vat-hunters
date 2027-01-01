"""As quatro marcas do Cabeça-Crua sobre creatures/rawhead.glb: âncora e costuras pintadas na pele,
trapos de camisola e a pulseira de internação. Tudo é gerado aqui, sem fontes externas; os panos usam
os moldes de tomas.py.
uso: python3 tools/animacoes/miguel.py <rawhead.glb> <pasta de saída> [pele|pano]"""
import io, math, os, sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from glb import Glb, Rig

SOURCE, OUT = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
WHAT = sys.argv[3] if len(sys.argv) > 3 else "tudo"
SIDE = 2048
INK = np.array([22, 34, 42.0])
THREAD = np.array([14, 11, 10.0])


def bake(glb, part, rig):
    """Para cada ponto da textura, onde ele fica no corpo e de que osso é."""
    points = glb.read(part["attributes"]["POSITION"]).astype(float)
    uv = glb.read(part["attributes"]["TEXCOORD_0"]).astype(float) * SIDE
    joints = glb.read(part["attributes"]["JOINTS_0"]).astype(int)
    weights = glb.read(part["attributes"]["WEIGHTS_0"]).astype(float)
    main = joints[np.arange(len(joints)), weights.argmax(1)]
    faces = glb.read(part["indices"]).astype(int).reshape(-1, 3)
    place = np.full((SIDE, SIDE, 3), np.nan, np.float32)
    bone = np.full((SIDE, SIDE), -1, np.int16)
    for face in faces:
        a, b, c = uv[face]
        low = np.floor(np.minimum(np.minimum(a, b), c) - 1.5).astype(int).clip(0, SIDE - 1)
        high = np.ceil(np.maximum(np.maximum(a, b), c) + 1.5).astype(int).clip(0, SIDE - 1)
        ys, xs = np.mgrid[low[1]:high[1] + 1, low[0]:high[0] + 1]
        flat = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(flat) < 1e-9:
            continue
        px, py = xs + 0.5 - a[0], ys + 0.5 - a[1]
        v = (px * (c[1] - a[1]) - py * (c[0] - a[0])) / flat
        w = (py * (b[0] - a[0]) - px * (b[1] - a[1])) / flat
        # Uma folga de um ponto, para a borda da ilha não ficar sem pintura.
        slack = 1.2 / max(1.0, math.sqrt(abs(flat)))
        inside = (v >= -slack) & (w >= -slack) & (v + w <= 1 + slack)
        if not inside.any():
            continue
        where = points[face[0]] + v[..., None] * (points[face[1]] - points[face[0]]) + w[..., None] * (points[face[2]] - points[face[0]])
        ys, xs = ys[inside], xs[inside]
        place[ys, xs] = where[inside]
        bone[ys, xs] = main[face[0]]
    return place, bone


def anchor():
    """Âncora de marinheiro, já borrada pelos anos, com corda."""
    n = 512
    image = Image.new("L", (n, n), 0)
    d = ImageDraw.Draw(image)
    d.ellipse((222, 26, 290, 94), outline=255, width=17)
    d.line((256, 92, 256, 448), fill=255, width=25)
    d.line((168, 148, 344, 148), fill=255, width=22)
    d.arc((92, 196, 420, 462), 18, 162, fill=255, width=26)
    for s in (-1, 1):
        x = 256 + s * 158
        d.polygon([(x + s * 26, 300), (x - s * 42, 372), (x + s * 20, 392)], fill=255)
    for i in range(16):
        y = 120 + i * 20
        x = 256 + 46 * math.sin(i * 0.8)
        d.line((x - 12, y, x + 12, y + 14), fill=210, width=9)
    return np.asarray(image.filter(ImageFilter.GaussianBlur(3.2)), float) / 255


def sample(image, u, v):
    n = image.shape[0]
    inside = (u > 0) & (u < 1) & (v > 0) & (v < 1)
    x, y = (np.nan_to_num(u).clip(0, 1) * (n - 1)).astype(int), (np.nan_to_num(v).clip(0, 1) * (n - 1)).astype(int)
    return image[y, x] * inside


def skin():
    glb = Glb(SOURCE)
    rig = Rig(glb)
    _, part = glb.body()
    place, bone = bake(glb, part, rig)
    view = glb.doc["bufferViews"][next(i for i in glb.doc["images"] if "basecolor" in i["name"])["bufferView"]]
    start = view.get("byteOffset", 0)
    color = np.asarray(Image.open(io.BytesIO(bytes(glb.bin[start:start + view["byteLength"]]))).convert("RGB"), np.float32).copy()
    at = lambda name: rig.joint(name)[:3, 3]
    of = lambda *names: np.isin(bone, [i for n, i in rig.index.items() if any(n.startswith(q) for q in names)])
    dist = lambda p: np.linalg.norm(np.nan_to_num(place, nan=99.0) - p, axis=2)
    rng = np.random.default_rng(7)
    small = Image.fromarray((rng.random((256, 256)) * 255).astype(np.uint8)).resize((SIDE, SIDE), Image.BICUBIC)
    grain = np.asarray(small, np.float32) / 255

    def tint(mask, hue, amount):
        """Pele de outra pessoa: muda a cor e guarda o relevo pintado."""
        nonlocal color
        light = color.mean(2, keepdims=True)
        other = light * (np.array(hue, np.float32) / np.mean(hue)) * 1.12 + 6
        k = (mask * amount)[..., None]
        color = color * (1 - k) + other * k

    for side in ("Left", "Right"):
        a, b = at(side + "ForeArm"), at(side + "Hand")
        way = (b - a) / np.linalg.norm(b - a)
        along = np.nan_to_num(((place - a) @ way) / np.linalg.norm(b - a), nan=-9)
        if side == "Right":
            # O braço de Amadeu: mais claro, da costura do cotovelo para baixo.
            mask = (of("RightForeArm", "RightHand") & (along > 0.1)).astype(np.float32)
            light = color.mean(2, keepdims=True)
            color = np.where(mask[..., None] > 0, np.clip(light * 1.5 + 34, 0, 215) * np.array([1.06, 0.97, 0.86], np.float32), color)
    tint(of("LeftArm", "LeftForeArm", "LeftHand").astype(np.float32), (104, 92, 78), 0.6)
    tint(of("RightUpLeg", "RightLeg", "RightFoot").astype(np.float32), (88, 98, 96), 0.6)
    tint(of("LeftUpLeg").astype(np.float32), (120, 92, 80), 0.5)

    def seam(point, normal, bones, reach, wave=0.006, phase=0.0):
        nonlocal color
        n = np.asarray(normal, float)
        n /= np.linalg.norm(n)
        x = np.cross(n, [0.13, 0.9, 0.31])
        x /= np.linalg.norm(x)
        y = np.cross(n, x)
        off = np.nan_to_num(place - point, nan=99.0)
        u, v, d = off @ x, off @ y, off @ n
        turn = np.arctan2(v, u)
        radius = np.hypot(u, v)
        d = d + wave * np.sin(turn * 3 + phase)
        near = of(*bones) & (radius < reach)
        arc = turn * np.clip(radius, 0.03, 0.2)
        step = 0.0165
        cell = np.round(arc / step)
        lean = 0.28 * np.sin(cell * 2.7 + phase)
        across = np.abs(arc - cell * step - d * lean)
        length = 0.0115 + 0.003 * np.sin(cell * 1.9)
        sore = np.exp(-(d / 0.013) ** 2) * near
        color = color * (1 - 0.5 * sore[..., None]) + np.array([92, 26, 24]) * 0.5 * sore[..., None]
        cut = np.clip(1.6 - np.abs(d) / 0.0016, 0, 1) * near
        stitch = np.clip(1.7 - across / 0.0014, 0, 1) * (np.abs(d) < length) * near
        hole = np.clip(1.5 - np.hypot(across, np.abs(d) - length) / 0.0019, 0, 1) * near
        for mask, ink in ((cut, np.array([34, 8, 8.0])), (hole, np.array([30, 6, 6.0])), (stitch, THREAD)):
            color = color * (1 - mask[..., None]) + ink * mask[..., None]

    for side in ("Left", "Right"):
        arm, elbow, hand = at(side + "Arm"), at(side + "ForeArm"), at(side + "Hand")
        seam(arm + (elbow - arm) * 0.3, elbow - arm, (side + "Arm", side + "Shoulder"), 0.16, 0.007, 1.0)
        seam(elbow + (hand - elbow) * 0.12, hand - elbow, (side + "ForeArm", side + "Arm"), 0.14, 0.005, 2.0)
        hip, knee = at(side + "UpLeg"), at(side + "Leg")
        seam(hip + (knee - hip) * 0.5, knee - hip, (side + "UpLeg",), 0.16, 0.006, 3.0)
    seam(at("LeftHand"), at("LeftHand") - at("LeftForeArm"), ("LeftHand", "LeftForeArm"), 0.09, 0.003, 0.4)
    seam(at("Neck") + np.array([-0.01, 0, 0]), (at("Head") - at("Neck")) + np.array([0, 0.03, 0]), ("Neck", "Spine2", "Head", "LeftShoulder", "RightShoulder"), 0.16, 0.008, 0.0)
    # Uma costura comprida que desce pelas costas.
    seam(at("Spine1"), (0.12, 0.05, 1.0), ("Spine", "Hips"), 0.5, 0.012, 1.4)

    a, b = at("RightForeArm"), at("RightHand")
    way = (b - a) / np.linalg.norm(b - a)
    out = np.array([0.25, 0.1, 1.0])
    out -= way * (out @ way)
    out /= np.linalg.norm(out)
    over = np.cross(out, way)
    middle = a + (b - a) * 0.56
    off = np.nan_to_num(place - middle, nan=99.0)
    size = 0.135
    mark = sample(anchor(), off @ over / (size * 0.82) + 0.5, off @ way / size + 0.5)
    mark = mark * (off @ out > 0.0) * of("RightForeArm", "RightHand", "RightArm") * (0.84 + 0.14 * grain)
    color = color * (1 - mark[..., None]) + INK * mark[..., None]
    Image.fromarray(color.clip(0, 255).astype(np.uint8)).save(os.path.join(OUT, "rawhead_marcas.jpg"), quality=90)
    print("OK pele", int((mark > 0.3).sum()), "pontos de âncora")


def cloth():
    text = (HERE / "tomas.py").read_text(encoding="utf-8")
    keep = sys.argv
    tools = {"__name__": "moldes"}
    sys.argv = ["tomas.py", SOURCE, OUT]
    exec(compile(text[:text.index("def tomas():")], "tomas.py", "exec"), tools)
    sys.argv = keep
    Vector, BVHTree = tools["Vector"], tools["BVHTree"]
    tube, build, weigh, shell, material, dirt, blur = (tools[k] for k in ("tube", "build", "weigh", "shell", "material", "dirt", "blur"))

    def gown():
        """Algodão de hospital, listrado, com trinta anos de porão."""
        n = 512
        y, x = np.mgrid[0:n, 0:n]
        base = np.array([0.50, 0.50, 0.44], np.float32) * np.ones((n, n, 1), np.float32)
        base = np.where(((x % 42) < 5)[..., None], np.array([0.25, 0.32, 0.36]), base)
        base = base * (0.9 + 0.1 * (((x + y) % 4) < 2))[..., None]
        base = base * (0.35 + 0.8 * dirt(n))[..., None]
        for cells, limit, ink, amount in ((6, 0.62, (0.15, 0.10, 0.05), 0.75), (4, 0.72, (0.13, 0.02, 0.015), 0.85)):
            stain = np.clip((blur(n, cells) - limit) * 6, 0, 1)[..., None] * amount
            base = base * (1 - stain) + np.array(ink) * stain
        return base

    def label():
        image = Image.new("RGB", (512, 512), (176, 170, 148))
        d = ImageDraw.Draw(image)
        font = ImageFont.truetype("DejaVuSans-Bold.ttf", 92)
        for k in range(2):
            d.text((34, 20 + 256 * k), "MIGUEL", fill=(30, 34, 46), font=font)
            d.text((34, 130 + 256 * k), "7 anos  3ª enf.", fill=(44, 46, 54), font=ImageFont.truetype("DejaVuSans.ttf", 46))
        pixels = np.asarray(image, np.float32) / 255 * (0.55 + 0.6 * dirt(512))[..., None]
        return pixels[::-1]

    rig, body, main = tools["load"]()
    tree_all = BVHTree.FromPolygons([v.co.copy() for v in body.data.vertices], [p.vertices[:] for p in body.data.polygons])
    linen = material("Camisola", gown())
    trunk = shell(body, main, ("Spine", "Hips", "LeftUpLeg", "RightUpLeg"))
    # Do peito ao meio das coxas, aberta atrás, como toda camisola de hospital.
    points, faces, uvs = tube(trunk, Vector((-0.05, 0, 0.62)), Vector((-0.25, 0, 0.2)), 64, 34, 0.007, 0.42, 0.36, 0.14, 5, Vector((-0.75, 0, 0.66)), 0.12, 0.004)
    piece = build("Camisola", points, faces, uvs, linen, rig)
    weigh(piece, body, tree_all)
    made = [piece]
    arm = shell(body, main, ("LeftForeArm", "LeftHand"))
    bones = rig.data.bones
    a, b = (bones["mixamorig_" + n].head_local.copy() for n in ("LeftForeArm", "LeftHand"))
    way = (b - a).normalized()
    middle = a.lerp(b, 0.86)
    side = way.cross(Vector((0, 0, 1))).normalized()
    over = way.cross(side)
    points, faces, uvs = [], [], []
    spin = 36
    for i in range(spin + 1):
        turn = math.tau * (i % spin) / spin
        out = side * math.cos(turn) + over * math.sin(turn)
        reach = 0.0
        for far in (-0.012, 0.0, 0.012):
            hit = arm.ray_cast(middle + way * far + out * 0.14, -out, 0.14)
            reach = max(reach, 0.14 - hit[3] if hit[0] else 0.0)
        for far in (-0.014, 0.014):
            points.append(middle + way * far + out * (max(reach, 0.02) + 0.004))
            uvs.append((i / spin * 2, 0.5 if far < 0 else 1.0))
        if i:
            k = len(points) - 4
            faces.append((k, k + 1, k + 3, k + 2))
    band = build("Pulseira", points, faces, uvs, material("Pulseira", label(), 0.5), rig)
    weigh(band, body, tree_all, "LeftForeArm")
    tools["export"]("rawhead_camisola", made + [band], rig, body)


if WHAT in ("tudo", "pele"):
    skin()
if WHAT in ("tudo", "pano"):
    cloth()
