"""O que restou de Tomás (camisa de lã, cabelo, barba com gelo, lanterna de mineiro) e o casaco de
Davi, moldados sobre o corpo de creatures/wendigo.glb. Tudo é gerado aqui, sem fontes externas.
uso: python3 tools/animacoes/tomas.py <wendigo.glb> <pasta de saída>"""
import math, os, sys
import bpy, numpy as np
from mathutils import Vector, noise
from mathutils.bvhtree import BVHTree

SOURCE, OUT = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
rng = np.random.default_rng(1931)
P = "mixamorig_"


def picture(name, pixels):
    side = pixels.shape[0]
    image = bpy.data.images.new(name, side, side)
    full = np.ones((side, side, 4), np.float32)
    full[..., :3] = np.clip(pixels, 0, 1)
    image.pixels = full.ravel()
    image.pack()
    return image


def blur(side, cells):
    grid = rng.random((cells, cells), np.float32)
    axis = np.arange(side) * cells / side
    low = axis.astype(int) % cells
    part = axis - axis.astype(int)
    part = part * part * (3 - 2 * part)
    high = (low + 1) % cells
    top = grid[low][:, low] * (1 - part) + grid[low][:, high] * part
    bottom = grid[high][:, low] * (1 - part) + grid[high][:, high] * part
    return top * (1 - part[:, None]) + bottom * part[:, None]


def dirt(side):
    return 0.5 * blur(side, 5) + 0.3 * blur(side, 13) + 0.2 * blur(side, 41)


def flannel():
    n = 512
    y, x = np.mgrid[0:n, 0:n]
    band = lambda v, at, wide: ((v % 64) >= at) & ((v % 64) < at + wide)
    base = np.array([0.215, 0.066, 0.05], np.float32) * np.ones((n, n, 1), np.float32)
    dark = band(x, 0, 24).astype(np.float32) + band(y, 0, 24)
    base *= (1 - 0.36 * dark)[..., None]
    pale = (band(x, 40, 3) | band(y, 40, 3))[..., None]
    base = np.where(pale, base * 0.5 + np.array([0.10, 0.09, 0.07]), base)
    weave = 0.86 + 0.14 * (((x + y) % 4) < 2)
    grime = dirt(n)
    base *= (weave * (0.45 + 0.75 * grime))[..., None]
    # Geada nas dobras.
    ice = np.clip((blur(n, 9) - 0.68) * 4, 0, 1)[..., None] * 0.4
    return base * (1 - ice) + np.array([0.55, 0.6, 0.66]) * ice


def canvas():
    n = 512
    y, x = np.mgrid[0:n, 0:n]
    base = np.array([0.20, 0.17, 0.115], np.float32) * np.ones((n, n, 1), np.float32)
    seam = (np.abs(y % 85 - 42) < 2)
    base *= (0.8 + 0.2 * (((x // 2 + y // 2) % 2) == 0))[..., None]
    base *= np.where(seam, 0.45, 1.0)[..., None]
    base *= (0.4 + 0.85 * dirt(n))[..., None]
    blood = np.clip((blur(n, 6) - 0.7) * 5, 0, 1)[..., None] * 0.8
    return base * (1 - blood) + np.array([0.12, 0.018, 0.012]) * blood


def strands():
    n = 128
    v = np.linspace(0, 1, n)[:, None, None]
    hair = np.array([0.06, 0.043, 0.032], np.float32) * (0.6 + 0.7 * rng.random((1, n, 1)))
    frost = np.array([0.66, 0.71, 0.76], np.float32)
    mix = np.clip((v - 0.72) * 2.2, 0, 0.6) * (0.4 + 0.6 * rng.random((1, n, 1)))
    return (hair * (1 - mix) + frost * mix) * np.ones((n, n, 1))


def flat(color):
    return np.array(color, np.float32) * (0.55 + 0.7 * dirt(64))[..., None]


def material(name, pixels, rough=0.95, metal=0.0):
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    made.use_backface_culling = False
    node = made.node_tree.nodes["Principled BSDF"]
    node.inputs["Roughness"].default_value = rough
    node.inputs["Metallic"].default_value = metal
    tex = made.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = picture(name, pixels)
    made.node_tree.links.new(tex.outputs["Color"], node.inputs["Base Color"])
    return made


def load():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=SOURCE)
    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    body = max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.vertices))
    names = {g.index: g.name for g in body.vertex_groups}
    main = [names[max(v.groups, key=lambda g: g.weight).group].replace(P, "") if v.groups else "" for v in body.data.vertices]
    return rig, body, main


def shell(body, main, parts):
    """Só as faces dos ossos pedidos, para um raio não bater no braço em vez do tronco."""
    points = [v.co.copy() for v in body.data.vertices]
    faces = [p.vertices[:] for p in body.data.polygons if all(any(main[i].startswith(q) for q in parts) for i in p.vertices)]
    return BVHTree.FromPolygons(points, faces)


def build(name, points, faces, uvs, skin, rig):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(p) for p in points], [], faces)
    layer = mesh.uv_layers.new()
    for loop in mesh.loops:
        layer.data[loop.index].uv = uvs[loop.vertex_index]
    for poly in mesh.polygons:
        poly.use_smooth = True
    mesh.materials.append(skin)
    made = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(made)
    made.parent = rig
    made.modifiers.new("Armature", "ARMATURE").object = rig
    return made


def weigh(made, body, tree_all, fixed=None):
    """Pesos do ponto mais próximo do corpo, ou de um osso só."""
    if fixed:
        made.vertex_groups.new(name=P + fixed).add(range(len(made.data.vertices)), 1.0, "REPLACE")
        return
    names = {g.index: g.name for g in body.vertex_groups}
    for v in made.data.vertices:
        _, _, face, _ = tree_all.find_nearest(v.co)
        total = {}
        for i in body.data.polygons[face].vertices:
            for g in body.data.vertices[i].groups:
                total[names[g.group]] = total.get(names[g.group], 0) + g.weight
        best = sorted(total.items(), key=lambda e: -e[1])[:4]
        whole = sum(w for _, w in best)
        for group, w in best:
            (made.vertex_groups.get(group) or made.vertex_groups.new(name=group)).add([v.index], w / whole, "REPLACE")


def tube(tree, start, end, turns, rows, slack, reach, torn, hem, seed, front=None, open_front=0.0, loose=0.0):
    """Pano em volta de um eixo: encosta no corpo, vence os vãos e se rasga."""
    axis = (end - start).normalized()
    side = axis.cross(Vector((0, 0, 1)) if abs(axis.z) < 0.8 else Vector((1, 0, 0))).normalized()
    over = axis.cross(side)
    radius = np.zeros((rows + 1, turns))
    for j in range(rows + 1):
        middle = start.lerp(end, j / rows)
        for i in range(turns):
            a = math.tau * i / turns
            way = side * math.cos(a) + over * math.sin(a)
            hit = tree.ray_cast(middle + way * reach, -way, reach)
            radius[j, i] = reach - hit[3] if hit[0] else 0.0
    for j in range(rows + 1):
        if radius[j].max() == 0.0:
            radius[j] = radius[j - 1] if j else radius.max()
    # Tecido não entra nas costelas: máximo dos vizinhos, depois alisa.
    wide = np.max([np.roll(np.roll(radius, k, 1), 0, 0) for k in range(-3, 4)], axis=0)
    tall = np.pad(wide, ((2, 2), (0, 0)), "edge")
    wide = np.max([tall[k:k + rows + 1] for k in range(5)], axis=0)
    for _ in range(5):
        pad = np.pad(wide, ((1, 1), (0, 0)), "edge")
        wide = (wide * 2 + np.roll(wide, 1, 1) + np.roll(wide, -1, 1) + pad[:-2] + pad[2:]) / 6
    wide = np.maximum(wide, radius) + slack
    points, uvs, faces = [], [], []
    for j in range(rows + 1):
        v = j / rows
        for i in range(turns + 1):
            a = math.tau * (i % turns) / turns
            way = side * math.cos(a) + over * math.sin(a)
            fold = 0.004 * math.sin(a * 9 + 4 * v + seed) + 0.006 * noise.noise(Vector((math.cos(a) * 2, math.sin(a) * 2, v * 4 + seed)))
            low = hem * max(0.0, v - 0.72) / 0.28 * (0.5 + noise.noise(Vector((math.cos(a) * 3.1, math.sin(a) * 3.1, seed))))
            points.append(start + (end - start) * v + axis * low + way * (wide[j, i % turns] + fold + loose * v))
            uvs.append((i / turns * 3, v * 2.2))
    for j in range(rows):
        for i in range(turns):
            v = (j + 0.5) / rows
            a = math.tau * (i + 0.5) / turns
            way = side * math.cos(a) + over * math.sin(a)
            hole = noise.noise(Vector((math.cos(a) * 2.6, math.sin(a) * 2.6, v * 3.4 + seed * 3)))
            fine = noise.noise(Vector((math.cos(a) * 9, math.sin(a) * 9, v * 5 + seed)))
            if hole + 0.35 * fine > torn - 0.32 * max(0.0, v - 0.6) / 0.4:
                continue
            if v > 0.86 and math.sin(a * 13 + seed) + fine > 0.45:
                continue
            if front is not None and way.dot(front) > 1.0 - open_front * (1.2 - 0.6 * v):
                continue
            k = j * (turns + 1) + i
            faces.append((k, k + 1, k + turns + 2, k + turns + 1))
    used = sorted({i for face in faces for i in face})
    where = {old: new for new, old in enumerate(used)}
    return [points[i] for i in used], [tuple(where[i] for i in face) for face in faces], [uvs[i] for i in used]


def ribbons(roots, long, wide, fall, seed):
    """Mechas: fitas finas que caem do couro para baixo e para fora."""
    points, faces, uvs = [], [], []
    for n, (at, out) in enumerate(roots):
        length = long * rng.uniform(0.45, 1.15)
        across = out.cross(Vector((0, 0, 1)))
        across = (across.normalized() if across.length > 0.01 else Vector((0, 1, 0))) * wide * rng.uniform(0.6, 1.3)
        way, here = (out * 0.55 + Vector((0, 0, -0.45)) + Vector(rng.normal(0, 0.18, 3))).normalized(), at - out * 0.002
        tint = rng.random()
        for s in range(6):
            t = s / 5
            half = across * (1 - 0.75 * t)
            points += [here - half, here + half]
            uvs += [(tint, t), (min(1, tint + 0.05), t)]
            if s:
                k = len(points) - 4
                faces.append((k, k + 1, k + 3, k + 2))
            way = (way + Vector((0, 0, -fall)) + Vector(rng.normal(0, 0.05, 3))).normalized()
            here = here + way * length / 5
    return points, faces, uvs


def export(name, made, rig, body):
    for o in list(bpy.data.objects):
        if o not in made and o is not rig:
            bpy.data.objects.remove(o)
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_animations=False, export_yup=True, export_image_format="JPEG", export_jpeg_quality=88)
    print("OK", name, os.path.getsize(path) // 1024, "KB", sum(len(o.data.polygons) for o in made), "faces")


TRUNK = ("Spine", "Hips", "Neck", "LeftShoulder", "RightShoulder")
FRONT = Vector((1, 0, 0))


def sleeves(body, main, tree_all, rig, skin, rows, reach_down, torn):
    made = []
    for n, side in enumerate(("Left", "Right")):
        tree = shell(body, main, (side + "Arm", side + "ForeArm", side + "Shoulder"))
        bone = {b: rig.data.bones[P + side + b] for b in ("Arm", "ForeArm", "Hand")}
        top = bone["Arm"].head_local - (bone["ForeArm"].head_local - bone["Arm"].head_local) * 0.12
        for part, (a, c, tear, hem) in enumerate([(top, bone["ForeArm"].head_local, torn, 0.0), (bone["ForeArm"].head_local, bone["ForeArm"].head_local.lerp(bone["Hand"].head_local, reach_down), torn - 0.1, 0.05)][:1 if reach_down <= 0 else 2]):
            points, faces, uvs = tube(tree, a, c, 26, rows, 0.006, 0.085, tear, 0.05 if reach_down <= 0 else hem, 7 + n * 5 + part, loose=0.004)
            piece = build(f"Manga{side}{part}", points, faces, uvs, skin, rig)
            weigh(piece, body, tree_all)
            made.append(piece)
    return made


def head_roots(body, main, count, test):
    spots = [v for v in body.data.vertices if main[v.index] in ("Head", "Jaw") and test(v.co, v.normal)]
    return [(spots[i].co.copy(), spots[i].normal.copy()) for i in rng.choice(len(spots), count)]


def tomas():
    rig, body, main = load()
    tree_all = BVHTree.FromPolygons([v.co.copy() for v in body.data.vertices], [p.vertices[:] for p in body.data.polygons])
    wool = material("La", flannel())
    trunk = shell(body, main, TRUNK)
    points, faces, uvs = tube(trunk, Vector((-0.02, 0, 0.848)), Vector((-0.035, 0, 0.585)), 64, 30, 0.007, 0.2, 0.33, 0.07, 3, FRONT, 0.10)
    shirt = build("Camisa", points, faces, uvs, wool, rig)
    weigh(shirt, body, tree_all)
    made = [shirt] + sleeves(body, main, tree_all, rig, wool, 14, 0.45, 0.36)
    hair = material("Cabelo", strands())
    crown = head_roots(body, main, 420, lambda p, n: p.z > 0.945 and p.x < 0.045 and noise.noise(p * 26) > -0.12)
    piece = build("Cabelo", *ribbons(crown, 0.09, 0.0022, 0.85, 1), hair, rig)
    weigh(piece, body, tree_all, "Head")
    made.append(piece)
    chin = head_roots(body, main, 260, lambda p, n: p.z < 0.915 and p.x > 0.022 and n.z < 0.5)
    piece = build("Barba", *ribbons(chin, 0.05, 0.0018, 0.5, 2), hair, rig)
    weigh(piece, body, tree_all, "Jaw")
    made.append(piece)
    # Correia e lanterna, tortas; o vidro se quebrou.
    skull = shell(body, main, ("Head",))
    leather, brass = material("Couro", flat((0.07, 0.045, 0.03)), 0.8), material("Latao", flat((0.32, 0.24, 0.12)), 0.45, 0.85)
    points, faces, uvs = [], [], []
    middle = Vector((0.03, 0, 0.978))
    spin = 40
    for i in range(spin + 1):
        a = math.tau * (i % spin) / spin
        way = Vector((math.cos(a), math.sin(a), 0.16 * math.sin(a)))
        for z in (-0.007, 0.007):
            at = middle + Vector((0, 0, z + 0.006 * math.cos(a)))
            hit = skull.ray_cast(at + way * 0.2, -way, 0.25)
            points.append((hit[0] if hit[0] else at + way * 0.05) + way * 0.0035)
            uvs.append((i / spin * 4, z * 30 + 0.5))
        if i:
            k = len(points) - 4
            faces.append((k, k + 2, k + 3, k + 1))
    piece = build("Correia", points, faces, uvs, leather, rig)
    weigh(piece, body, tree_all, "Head")
    made.append(piece)
    seat = skull.ray_cast(Vector((0.3, 0.006, 0.985)), Vector((-1, 0, 0)))[0]
    way = Vector((0.93, 0.2, 0.22)).normalized()
    side = way.cross(Vector((0, 0, 1))).normalized()
    over = side.cross(way)
    points, faces, uvs = [], [], []
    rings = [(0.0, 0.006), (0.0, 0.013), (0.012, 0.014), (0.014, 0.022), (0.022, 0.024), (0.024, 0.022), (0.013, 0.008), (0.013, 0.0005)]
    for r, (far, fat) in enumerate(rings):
        for i in range(18):
            a = math.tau * i / 18
            # A borda amassada de um lado.
            dent = 0.75 if r in (3, 4, 5) and 3 < i < 7 else 1.0
            points.append(seat + way * far + (side * math.cos(a) + over * math.sin(a)) * fat * dent)
            uvs.append((i / 18, r / 7))
            if r:
                k = (r - 1) * 18
                faces.append((k + i, k + (i + 1) % 18, k + 18 + (i + 1) % 18, k + 18 + i))
    piece = build("Lanterna", points, faces, uvs, brass, rig)
    weigh(piece, body, tree_all, "Head")
    made.append(piece)
    export("wendigo_tomas", made, rig, body)


def davi():
    rig, body, main = load()
    tree_all = BVHTree.FromPolygons([v.co.copy() for v in body.data.vertices], [p.vertices[:] for p in body.data.polygons])
    coat = material("Lona", canvas())
    trunk = shell(body, main, TRUNK + ("LeftUpLeg", "RightUpLeg"))
    points, faces, uvs = tube(trunk, Vector((-0.02, 0, 0.862)), Vector((-0.02, 0, 0.40)), 64, 40, 0.012, 0.2, 0.44, 0.09, 11, FRONT, 0.2, 0.02)
    cloth = build("Casaco", points, faces, uvs, coat, rig)
    weigh(cloth, body, tree_all)
    made = [cloth] + sleeves(body, main, tree_all, rig, coat, 16, 0.85, 0.46)
    hair = material("Cabelo", strands() * np.array([0.9, 0.95, 1.0]))
    crown = head_roots(body, main, 760, lambda p, n: p.z > 0.94 and p.x < 0.055)
    piece = build("Cabelo", *ribbons(crown, 0.06, 0.0022, 0.85, 4), hair, rig)
    weigh(piece, body, tree_all, "Head")
    export("wendigo_davi", made + [piece], rig, body)


tomas()
davi()
sys.stdout.flush()
os._exit(0)
