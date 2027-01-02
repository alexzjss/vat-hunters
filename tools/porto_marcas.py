"""As marcas do retratista sobre o modelo sem rosto que o jogo já tem: queimaduras nas mãos e no
pescoço, pele de papel de foto molhado, roupa chamuscada e manchada de prata. Pinta a textura pela
posição de cada ponto no corpo e sorteia onde as folhas de pele se soltam. Zero crédito Tripo.
Uso: python3 tools/porto_marcas.py (numpy, scipy, pillow)."""

import io
import json
import struct
from pathlib import Path

import numpy as np
from PIL import Image
from scipy.ndimage import distance_transform_edt, gaussian_filter, zoom

ROOT = Path(__file__).resolve().parent.parent / "game"
MODEL = ROOT / "assets/models/creatures/metamorfo_sem_rosto.glb"
SIZE = 2048
TALL = 1.85
rng = np.random.default_rng(1980)

data = MODEL.read_bytes()
head = struct.unpack("<I", data[12:16])[0]
gltf = json.loads(data[20:20 + head])
blob = data[28 + head:]


def view(i):
    v = gltf["bufferViews"][i]
    return blob[v.get("byteOffset", 0):][:v["byteLength"]]


def read(i):
    a = gltf["accessors"][i]
    kind = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}[a["componentType"]]
    wide = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
    return np.frombuffer(view(a["bufferView"]), kind, a["count"] * wide, a.get("byteOffset", 0)).reshape(-1, wide)


prim = gltf["meshes"][0]["primitives"][0]
spot = read(prim["attributes"]["POSITION"])
normal = read(prim["attributes"]["NORMAL"])
uv = read(prim["attributes"]["TEXCOORD_0"])
joints = read(prim["attributes"]["JOINTS_0"])
weights = read(prim["attributes"]["WEIGHTS_0"]).astype(float)
faces = read(prim["indices"]).reshape(-1, 3).astype(int)
names = [gltf["nodes"][n]["name"].replace("mixamorig_", "") for n in gltf["skins"][0]["joints"]]
picture = gltf["images"][gltf["textures"][gltf["materials"][0]["pbrMetallicRoughness"]["baseColorTexture"]["index"]]["source"]]
base = np.asarray(Image.open(io.BytesIO(view(picture["bufferView"]))).convert("RGB")).astype(float) / 255


def group(test):
    hit = np.array([test(n) for n in names])
    return (weights * hit[joints]).sum(1) / np.maximum(1e-6, weights.sum(1))


PARTS = {"hand": group(lambda n: "Hand" in n), "fore": group(lambda n: "ForeArm" in n), "neck": group(lambda n: n == "Neck"), "head": group(lambda n: n in ("Head", "Jaw"))}
layers = np.column_stack([spot] + list(PARTS.values()))

# Cada ponto da textura aprende em que lugar do corpo está.
sheet = np.zeros((SIZE, SIZE, layers.shape[1]), np.float32)
known = np.zeros((SIZE, SIZE), bool)
for tri in faces:
    p = uv[tri] * SIZE
    lo = np.maximum(0, np.floor(p.min(0)).astype(int))
    hi = np.minimum(SIZE - 1, np.ceil(p.max(0)).astype(int))
    if (hi < lo).any():
        continue
    xs, ys = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
    a, b, c = p
    area = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
    if abs(area) < 1e-9:
        continue
    px, py = xs + 0.5, ys + 0.5
    u = ((b[0] - px) * (c[1] - py) - (c[0] - px) * (b[1] - py)) / area
    v = ((c[0] - px) * (a[1] - py) - (a[0] - px) * (c[1] - py)) / area
    w = 1 - u - v
    inside = (u >= -0.02) & (v >= -0.02) & (w >= -0.02)
    sheet[ys[inside], xs[inside]] = np.stack([u, v, w], -1)[inside] @ layers[tri]
    known[ys[inside], xs[inside]] = True
near = distance_transform_edt(~known, return_distances=False, return_indices=True)
sheet = sheet[near[0], near[1]]
x, y, z = sheet[..., 0], sheet[..., 1], sheet[..., 2]
hand, fore, neck, skull = (sheet[..., 3 + i] for i in range(4))


class Grain:
    """Ruído no espaço do corpo, para não quebrar nas emendas da textura."""

    def __init__(self, cells):
        self.cells = cells
        self.grid = rng.random((cells + 2, cells * 2 + 2, cells * 2 + 2))

    def __call__(self):
        from scipy.ndimage import map_coordinates
        k = self.cells
        at = np.stack([(x + 0.12) * k * 4 % k, y * k * 2 % (k * 2), (z + 0.5) * k * 2 % (k * 2)])
        return map_coordinates(self.grid, at.reshape(3, -1), order=1, mode="wrap").reshape(x.shape)


def noise(*cells):
    out = sum(Grain(c)() * 0.55 ** i for i, c in enumerate(cells))
    return (out - out.min()) / (out.max() - out.min())


broad, fine, cracks = noise(6, 12, 24), noise(40, 80, 130), noise(22, 50)
warm = np.clip((base[..., 0] - base[..., 2] - 0.05) / 0.07, 0, 1)
skin = gaussian_filter(warm, 1.2)
step = lambda a, b, v: np.clip((v - a) / (b - a), 0, 1) ** 2 * (3 - 2 * np.clip((v - a) / (b - a), 0, 1))
light = base.mean(-1, keepdims=True)

# Pele: papel de foto molhado, quase sem cor, com a emulsão levantando em placas.
paper = light * np.array([1.02, 0.985, 0.90]) * 0.96 + 0.02
lifted = step(0.55, 0.57, cracks * 0.6 + broad * 0.4)
rim = step(0.52, 0.55, cracks * 0.6 + broad * 0.4) - lifted
paper = paper * (1 - 0.2 * lifted[..., None] * np.array([0.6, 1.0, 1.1])) * (1 - 0.5 * rim[..., None])
silver = step(0.66, 0.9, broad * 0.6 + fine * 0.35)
paper = paper * (1 - 0.35 * silver[..., None])
# Fogo: inteiro nas mãos, sobe pelos antebraços, toma o pescoço e lambe o queixo.
burn = np.clip(1.15 * hand + 0.75 * fore * step(0.30, 0.42, np.abs(z)) + 1.1 * neck + 1.25 * step(0.075, 0.05, np.abs(z)) * step(0.775, 0.82, y) * step(0.885, 0.862, y) + 0.2 * skull * step(0.90, 0.865, y), 0, 1)
burn = step(0.30, 0.62, burn * 0.8 + (broad - 0.5) * 0.55)
flesh = np.array([0.27, 0.165, 0.135]) * (0.5 + 0.7 * fine[..., None]) * (0.45 + 0.9 * light)
char = np.array([0.035, 0.028, 0.026]) * (0.6 + 0.9 * fine[..., None])
crust = step(0.5, 0.62, fine * 0.55 + broad * 0.5)
scar = flesh * (1 - crust[..., None]) + char * crust[..., None]
# A borda da queimadura enruga e clareia.
edge = step(0.05, 0.4, burn) * (1 - step(0.5, 0.95, burn))
body = paper * (1 - burn[..., None]) + scar * burn[..., None]
body = body * (1 + 0.28 * edge[..., None] * np.array([1.0, 0.72, 0.6]))

# Roupa: o paletó de trabalho, comido pelo fogo nas bordas, com nitrato de prata nas mangas.
cloth = light * np.array([1.06, 0.95, 0.82]) * 0.82
stain = step(0.56, 0.72, broad) * step(0.1, 0.5, np.abs(z) * 2 + (y < 0.55) * 0.5)
cloth = cloth * (1 - 0.6 * stain[..., None]) + 0.02 * stain[..., None]
singe = step(0.5, 0.8, step(0.46, 0.30, y) * 0.55 + fine * 0.3 + broad * 0.3 + 0.35 * fore)
cloth = cloth * (1 - 0.8 * singe[..., None])
ash = step(0.7, 0.85, fine * 0.7 + broad * 0.35)
cloth = cloth * (1 - 0.3 * ash[..., None]) + 0.3 * 0.34 * ash[..., None]

out = body * skin[..., None] + cloth * (1 - skin[..., None])
Image.fromarray((np.clip(out, 0, 1) * 255).astype("uint8")).save(ROOT / "assets/models/creatures/metamorfo_marcas.jpg", quality=90)

# --- onde a pele se solta ---
at = np.clip((uv * SIZE).astype(int), 0, SIZE - 1)
bare = skin[at[:, 1], at[:, 0]] > 0.7
throat = (spot[:, 1] > 0.77) & (spot[:, 1] < 0.875) & (np.abs(spot[:, 2]) < 0.07)
score = bare * (0.9 * throat + 0.4 * PARTS["hand"] + 0.7 * PARTS["fore"] + 0.45 * PARTS["head"] + 0.5 * ((spot[:, 1] < 0.35) & (spot[:, 1] > 0.05)))
chosen = []
for i in rng.permutation(len(spot)):
    if len(chosen) == 120:
        break
    if score[i] < 0.3 or PARTS["head"][i] > 0.5 and spot[i, 1] > 0.965 or rng.random() > score[i]:
        continue
    if all(np.linalg.norm(spot[i] - spot[k]) > 0.011 for k in chosen):
        chosen.append(i)
lines = ["## Gerado por tools/porto_marcas.py: onde as folhas de pele se prendem no modelo sem rosto.",
         "extends RefCounted", "", "## [osso, ponto, normal, tamanho], no espaço da malha em repouso.", "const AT := ["]
for i in chosen:
    bone = names[joints[i][int(weights[i].argmax())]]
    bone = bone if "Hand" not in bone else bone[:bone.index("Hand") + 4]
    p, n = spot[i], normal[i]
    size = float(rng.uniform(0.007, 0.017)) * (0.75 if "Hand" in bone or bone == "Head" else 1.0)
    lines.append('\t["%s", Vector3(%.4f, %.4f, %.4f), Vector3(%.3f, %.3f, %.3f), %.4f],' % (bone, *p, *n, size))
lines.append("]")
(ROOT / "scripts/cases/porto/port_flakes.gd").write_text("\n".join(lines) + "\n", encoding="utf-8")
print("marcas pintadas;", len(chosen), "folhas em", sorted({names[joints[i][int(weights[i].argmax())]][:12] for i in chosen}))
