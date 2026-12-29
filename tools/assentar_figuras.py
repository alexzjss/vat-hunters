"""Prepara os modelos parados do Caso 5: baixa os braços da pose em A e vira a
frente para -Z (contrato de remanso_figures.gd). Edita só posições e normais.

uso: python3 tools/assentar_figuras.py entrada.glb saida.glb [abertura_graus]
A entrada é o GLB da Tripo já sem meshopt (gltf-transform dequantize), com a
frente em +X."""
import json, struct, sys
import numpy as np

SOURCE, TARGET = sys.argv[1:3]
OPEN = np.radians(float(sys.argv[3]) if len(sys.argv) > 3 else 11.0)

data = open(SOURCE, "rb").read()
size = struct.unpack_from("<I", data, 12)[0]
doc = json.loads(data[20:20 + size])
blob = bytearray(data[20 + size + 8:])


def view(index):
    accessor = doc["accessors"][index]
    assert accessor["componentType"] == 5126 and accessor["type"] == "VEC3"
    bv = doc["bufferViews"][accessor["bufferView"]]
    start = bv.get("byteOffset", 0) + accessor.get("byteOffset", 0)
    stride = bv.get("byteStride", 12)
    values = np.array([struct.unpack_from("<3f", blob, start + i * stride) for i in range(accessor["count"])])

    def store(new):
        for i, row in enumerate(new):
            struct.pack_into("<3f", blob, start + i * stride, *row)
        accessor["min"], accessor["max"] = new.min(0).tolist(), new.max(0).tolist()

    return values, store


def quat_matrix(x, y, z, w):
    return np.array([
        [1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
        [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
        [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)],
    ])


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


nodes = [n for n in doc["nodes"] if "mesh" in n]
assert len(nodes) == 1 and len(doc["meshes"][0]["primitives"]) == 1
node = nodes[0]
assert "matrix" not in node
turn = quat_matrix(*node.pop("rotation", [0, 0, 0, 1]))
scale = np.array(node.pop("scale", [1, 1, 1]), float)
move = np.array(node.pop("translation", [0, 0, 0]), float)
attributes = doc["meshes"][0]["primitives"][0]["attributes"]
points, store_points = view(attributes["POSITION"])
normals, store_normals = view(attributes["NORMAL"])
assert "TANGENT" not in attributes
points = (points * scale) @ turn.T + move
normals = (normals / scale) @ turn.T

low = points[:, 1].min()
height = points[:, 1].max() - low
for side in (-1.0, 1.0):
    lateral = points[:, 2] * side
    rel = (points[:, 1] - low) / height
    band = (rel > 0.36) & (rel < 0.72) & (lateral > 0)
    hand = points[band][np.argsort(lateral[band])[-200:]].mean(0)
    shoulder = np.array([hand[0] * 0.2, low + 0.775 * height, side * 0.095 * height])
    arm = hand - shoulder
    length = np.linalg.norm(arm)
    axis = arm / length
    offset = points - shoulder
    along = offset @ axis
    away = np.linalg.norm(offset - np.outer(np.clip(along, 0, length * 1.2), axis), axis=1)
    radius = height * (0.055 + 0.035 * smooth(0.55, 0.9, along / length))
    weight = smooth(-0.015 * height, 0.11 * height, along) * (1.0 - smooth(radius, radius + 0.025 * height, away))
    weight *= smooth(0.075 * height, 0.11 * height, lateral)
    current = np.arctan2(side * (hand[2] - shoulder[2]), shoulder[1] - hand[1])
    angles = weight * max(current - OPEN, 0.0) * side
    moving = np.nonzero(weight > 1e-4)[0]
    for i in moving:
        c, s = np.cos(angles[i]), np.sin(angles[i])
        spin = np.array([[1, 0, 0], [0, c, -s], [0, s, c]])
        points[i] = shoulder + spin @ (points[i] - shoulder)
        normals[i] = spin @ normals[i]
    print("lado", side, "braço a %.0f graus, %d vértices" % (np.degrees(current), len(moving)))

# +X (frente da Tripo) passa a ser -Z.
face = np.array([[0.0, 0, 1], [0, 1, 0], [-1, 0, 0]])
points, normals = points @ face.T, normals @ face.T
points[:, 1] -= points[:, 1].min()
normals /= np.linalg.norm(normals, axis=1, keepdims=True)
store_points(points)
store_normals(normals)

text = json.dumps(doc, separators=(",", ":")).encode()
text += b" " * (-len(text) % 4)
with open(TARGET, "wb") as out:
    out.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(text) + 8 + len(blob)))
    out.write(struct.pack("<I4s", len(text), b"JSON") + text)
    out.write(struct.pack("<I4s", len(blob), b"BIN\0") + bytes(blob))
