"""Pinta na pele os sinais que distinguem a pessoa da cópia em Porto Amaro: a pinta de Lurdes, a cicatriz de
Moraes e de Jonas, a risca no cabelo de Otávio. Rode depois de gerar_moradores.py (elenco porto).
Uso: python3 tools/porto_sinais.py <pasta dos .glb gerados> <pasta de saída> (numpy, pillow)."""

import io
import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image

IN, OUT = Path(sys.argv[1]), Path(sys.argv[2])
# pessoa -> (altura no jogo, [(tipo, lado verdadeiro: -1 esquerda, 1 direita)])
MARKS = {"lurdes": (1.62, [("mole", 1)]), "moraes": (1.72, [("scar", 1)]), "otavio": (1.74, [("part", 1)]), "jonas": (1.79, [("scar", -1)])}


class Glb:
    def __init__(self, path):
        data = path.read_bytes()
        size = struct.unpack("<I", data[12:16])[0]
        self.tree = json.loads(data[20:20 + size])
        self.blob = bytearray(data[28 + size:])

    def view(self, i):
        v = self.tree["bufferViews"][i]
        return bytes(self.blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]])

    def read(self, i):
        a = self.tree["accessors"][i]
        kind = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}[a["componentType"]]
        wide = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(self.view(a["bufferView"]), kind, a["count"] * wide, a.get("byteOffset", 0)).reshape(-1, wide)

    def image_of(self, material):
        texture = self.tree["textures"][self.tree["materials"][material]["pbrMetallicRoughness"]["baseColorTexture"]["index"]]
        return texture.get("extensions", {}).get("EXT_texture_webp", texture).get("source", texture.get("source"))

    def swap(self, image, picture):
        raw = io.BytesIO()
        picture.save(raw, "WEBP", quality=92, method=5)
        while len(self.blob) % 4:
            self.blob.append(0)
        self.tree["bufferViews"].append({"buffer": 0, "byteOffset": len(self.blob), "byteLength": raw.tell()})
        self.tree["images"][image]["bufferView"] = len(self.tree["bufferViews"]) - 1
        self.blob += raw.getvalue()

    def save(self, path):
        while len(self.blob) % 4:
            self.blob.append(0)
        self.tree["buffers"][0]["byteLength"] = len(self.blob)
        text = json.dumps(self.tree, separators=(",", ":")).encode()
        text += b" " * (-len(text) % 4)
        path.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(text) + len(self.blob)) + struct.pack("<I4s", len(text), b"JSON") + text
                         + struct.pack("<I4s", len(self.blob), b"BIN\0") + bytes(self.blob))


def sheet(spot, uv, faces, side):
    """Posição no corpo de cada ponto da textura."""
    out = np.full((side, side, 3), np.nan, np.float32)
    for tri in faces:
        a, b, c = p = uv[tri] * side
        lo, hi = np.maximum(0, np.floor(p.min(0) - 1).astype(int)), np.minimum(side - 1, np.ceil(p.max(0) + 1).astype(int))
        area = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
        if abs(area) < 1e-9 or (hi < lo).any():
            continue
        xs, ys = np.meshgrid(np.arange(lo[0], hi[0] + 1), np.arange(lo[1], hi[1] + 1))
        px, py = xs + 0.5, ys + 0.5
        u = ((b[0] - px) * (c[1] - py) - (c[0] - px) * (b[1] - py)) / area
        v = ((c[0] - px) * (a[1] - py) - (a[0] - px) * (c[1] - py)) / area
        w = np.stack([u, v, 1 - u - v], -1)
        inside = (w > -0.15).all(-1)
        out[ys[inside], xs[inside]] = w[inside] @ spot[tri]
    return out


soft = lambda a, b, v: (lambda k: k * k * (3 - 2 * k))(np.clip((v - a) / (b - a), 0, 1))

for who, (tall, marks) in MARKS.items():
    model = Glb(IN / f"c4_{who}.glb")
    pieces = []
    for mesh in model.tree["meshes"]:
        for prim in mesh["primitives"]:
            pieces.append((mesh["name"], prim, model.read(prim["attributes"]["POSITION"]), model.read(prim["attributes"]["TEXCOORD_0"]), model.read(prim["indices"]).reshape(-1, 3).astype(int)))
    every = np.concatenate([p[2] for p in pieces])
    low, high = every[:, 1].min(), every[:, 1].max()
    # Em metros do jogo; no arquivo a pessoa olha para +Z e a direita dela é -X.
    ratio = tall / (high - low)
    for kind, side in marks:
        for name, prim, spot, uv, faces in pieces:
            hair = "short" in name or "ponytail" in name
            if (kind == "part") != hair or not hair and name.split(".")[0] != "base":
                continue
            image = model.image_of(prim["material"])
            picture = Image.open(io.BytesIO(model.view(model.tree["images"][image]["bufferView"])))
            mode = picture.mode
            pixels = np.asarray(picture.convert("RGBA")).astype(np.float32) / 255
            where = (spot - [0, low, 0]) * ratio * [-1, 1, 1]
            at = sheet(where, uv, faces, picture.size[0])
            x, y, z = at[..., 0] * side, at[..., 1], at[..., 2]
            rgb = pixels[..., :3]
            front = z > np.nanmax(where[:, 2][where[:, 1] > tall * 0.88]) - 0.085
            if kind == "mole":
                d = np.sqrt((x - 0.036) ** 2 + (y - tall * 0.9135) ** 2)
                spotted = soft(0.0052, 0.0034, d) * front
                halo = soft(0.011, 0.005, d) * front * 0.25
                rgb = rgb * (1 - np.nan_to_num(halo)[..., None] * [0.2, 0.4, 0.5])
                rgb = rgb * (1 - np.nan_to_num(spotted)[..., None]) + np.array([0.10, 0.05, 0.035]) * np.nan_to_num(spotted)[..., None]
            elif kind == "scar":
                # Da maçã do rosto à boca, com a ponta fina e a pele repuxada em volta.
                a, b = np.array([0.046, tall * 0.9265]), np.array([0.020, tall * 0.899])
                way = b - a
                u = np.clip(((x - a[0]) * way[0] + (y - a[1]) * way[1]) / (way @ way), 0, 1)
                bend = 0.0022 * np.sin(u * 7.0)
                d = np.hypot(x - a[0] - way[0] * u - bend, y - a[1] - way[1] * u)
                wide = 0.0014 * np.sin(np.pi * np.clip(u * 0.9 + 0.05, 0, 1)) + 0.0003
                line = np.nan_to_num(soft(wide * 1.5, wide * 0.6, d) * front)
                rim = np.nan_to_num(soft(wide * 3.6, wide * 1.5, d) * front) * (1 - line)
                mean = np.median(rgb[line > 0.5], axis=0) if (line > 0.5).any() else np.array([0.5, 0.35, 0.3])
                rgb = rgb * (1 - 0.34 * rim[..., None] * [0.7, 1.0, 1.0])
                rgb = rgb * (1 - line[..., None]) + np.clip(mean * [1.32, 1.2, 1.18] + 0.03, 0, 0.9) * line[..., None]
            else:
                top = y > tall * 0.935
                d = np.abs(x - 0.034 + 0.004 * np.sin(z * 40))
                line = np.nan_to_num(soft(0.0042, 0.0022, d) * top * (z > -0.055))
                edge = np.nan_to_num(soft(0.011, 0.0042, d) * top * (z > -0.055)) * (1 - line)
                rgb = rgb * (1 - 0.45 * edge[..., None])
                rgb = rgb * (1 - line[..., None]) + np.array([0.60, 0.46, 0.38]) * line[..., None]
                pixels[..., 3] = np.maximum(pixels[..., 3], line)
            print(who, kind, name, "pontos pintados:", int((np.abs(rgb - pixels[..., :3]).max(-1) > 0.06).sum()))
            pixels[..., :3] = rgb
            done = Image.fromarray((np.clip(pixels, 0, 1) * 255).astype("uint8"), "RGBA")
            model.swap(image, done if mode == "RGBA" else done.convert("RGB"))
    model.save(OUT / f"c4_{who}.glb")
