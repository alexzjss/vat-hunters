"""Lê e altera um GLB sem tocar no que não muda: malha e texturas ficam byte a byte."""
import json
import struct

import numpy as np

KIND = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
PARTS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


class Glb:
    def __init__(self, path):
        raw = open(path, "rb").read()
        size = struct.unpack("<I", raw[12:16])[0]
        self.doc = json.loads(raw[20:20 + size])
        self.bin = bytearray(raw[28 + size:])

    def read(self, index):
        a = self.doc["accessors"][index]
        v = self.doc["bufferViews"][a["bufferView"]]
        kind, n = np.dtype(KIND[a["componentType"]]), PARTS[a["type"]]
        start = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        stride = v.get("byteStride", kind.itemsize * n)
        rows = np.ndarray((a["count"], n), kind, bytes(self.bin), start, (stride, kind.itemsize)).copy()
        if a.get("normalized"):
            rows = rows.astype("f8") / np.iinfo(kind).max
        return rows

    def add(self, rows, component, kind, target=None):
        self.bin += b"\0" * (-len(self.bin) % 4)
        data = np.asarray(rows, KIND[component])
        view = {"buffer": 0, "byteOffset": len(self.bin), "byteLength": data.nbytes}
        if target:
            view["target"] = target
        self.bin += data.tobytes()
        self.doc["bufferViews"].append(view)
        self.doc["accessors"].append({"bufferView": len(self.doc["bufferViews"]) - 1, "componentType": component,
                                      "count": len(data), "type": kind})
        return len(self.doc["accessors"]) - 1

    def body(self):
        """Malha principal: (nó, primitiva)."""
        best = None
        for node in self.doc["nodes"]:
            if "mesh" not in node:
                continue
            for part in self.doc["meshes"][node["mesh"]]["primitives"]:
                count = self.doc["accessors"][part["attributes"]["POSITION"]]["count"]
                if best is None or count > best[2]:
                    best = (node, part, count)
        return best[0], best[1]

    def save(self, path):
        self.bin += b"\0" * (-len(self.bin) % 4)
        self.doc["buffers"][0]["byteLength"] = len(self.bin)
        text = json.dumps(self.doc, separators=(",", ":"), ensure_ascii=False).encode()
        text += b" " * (-len(text) % 4)
        with open(path, "wb") as file:
            file.write(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(self.bin)))
            file.write(struct.pack("<I4s", len(text), b"JSON") + text)
            file.write(struct.pack("<I4s", len(self.bin), b"BIN\0") + bytes(self.bin))


def matrix(node):
    if "matrix" in node:
        return np.array(node["matrix"], float).reshape(4, 4).T
    m = np.eye(4)
    x, y, z, w = node.get("rotation", (0, 0, 0, 1))
    m[:3, :3] = np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
                          [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                          [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])
    m[:3, :3] *= np.array(node.get("scale", (1, 1, 1)))
    m[:3, 3] = node.get("translation", (0, 0, 0))
    return m


def quaternion(r):
    """Rotação 3x3 para (x, y, z, w)."""
    k = np.array([[r[0, 0] - r[1, 1] - r[2, 2], 0, 0, 0], [r[0, 1] + r[1, 0], r[1, 1] - r[0, 0] - r[2, 2], 0, 0],
                  [r[0, 2] + r[2, 0], r[1, 2] + r[2, 1], r[2, 2] - r[0, 0] - r[1, 1], 0],
                  [r[2, 1] - r[1, 2], r[0, 2] - r[2, 0], r[1, 0] - r[0, 1], r[0, 0] + r[1, 1] + r[2, 2]]]) / 3
    values, vectors = np.linalg.eigh(k)
    q = vectors[:, np.argmax(values)]
    return q if q[3] >= 0 else -q


def aim(along, hint):
    """Base com Y no sentido do osso, como o Blender exporta."""
    y = along / np.linalg.norm(along)
    x = np.cross(hint, y)
    if np.linalg.norm(x) < 1e-6:
        x = np.cross([1.0, 0.31, 0.17], y)
    x /= np.linalg.norm(x)
    return np.array([x, y, np.cross(x, y)]).T


class Rig:
    """Esqueleto de um GLB, com ossos acrescentados no espaço do modelo."""

    def __init__(self, glb):
        self.glb = glb
        self.nodes = glb.doc["nodes"]
        self.skin = glb.doc["skins"][0]
        self.up = {c: i for i, n in enumerate(self.nodes) for c in n.get("children", [])}
        self.index = {self.nodes[j]["name"].replace(":", "_").replace("mixamorig_", ""): k for k, j in enumerate(self.skin["joints"])}
        self.sep = self.nodes[self.skin["joints"][0]]["name"].replace("mixamorig", "")[0]

    def world(self, node):
        m = matrix(self.nodes[node])
        while node in self.up:
            node = self.up[node]
            m = matrix(self.nodes[node]) @ m
        return m

    def joint(self, name):
        return self.world(self.skin["joints"][self.index[name]])

    def add(self, name, parent, head, tail, hint=(0, 1, 0)):
        """Osso novo de "head" a "tail" (espaço do modelo), filho de "parent"."""
        above = self.skin["joints"][self.index[parent]]
        rest = np.eye(4)
        rest[:3, :3] = aim(np.asarray(tail, float) - head, np.asarray(hint, float))
        rest[:3, 3] = head
        local = np.linalg.inv(self.world(above)) @ rest
        scale = np.linalg.norm(local[:3, :3], axis=0)
        node = {"name": "mixamorig" + self.sep + name, "translation": [float(v) for v in local[:3, 3]],
                "rotation": [float(v) for v in quaternion(local[:3, :3] / scale)]}
        self.nodes.append(node)
        at = len(self.nodes) - 1
        self.nodes[above].setdefault("children", []).append(at)
        self.up[at] = above
        self.skin["joints"].append(at)
        self.index[name] = len(self.skin["joints"]) - 1
        return self.index[name]

    def bind(self, part, weights):
        """Grava os pesos (matriz vértice x osso), quatro por vértice."""
        order = np.argsort(-weights, axis=1)[:, :4]
        kept = np.take_along_axis(weights, order, 1)
        kept[kept < 0.01] = 0
        kept /= np.maximum(kept.sum(1, keepdims=True), 1e-9)
        order[kept == 0] = 0
        part["attributes"]["JOINTS_0"] = self.glb.add(order, 5121, "VEC4", 34962)
        part["attributes"]["WEIGHTS_0"] = self.glb.add(kept, 5126, "VEC4", 34962)
        binds = [np.linalg.inv(self.world(j)).T.reshape(16) for j in self.skin["joints"]]
        self.skin["inverseBindMatrices"] = self.glb.add(binds, 5126, "MAT4")
