"""Tecidos do abrigo do hospital: xadrez, listra, retalho e florzinha, sobre o linho CC0 do projeto.

Uso: python3 tools/gerar_tecidos.py
"""
import os

import numpy as np
from PIL import Image

HERE = os.path.join(os.path.dirname(__file__), "..", "game", "assets", "textures", "")
N = 512
Y, X = np.mgrid[0:N, 0:N]
rng = np.random.default_rng(5)
linen = np.asarray(Image.open(HERE + "hosp_fabric_albedo.jpg").convert("L").resize((N, N)), float)
weave = 1 + (linen / linen.mean() - 1) * 0.9


def noise(cells):
    seed = np.tile((rng.random((cells, cells)) * 255).astype("uint8"), (3, 3))
    return np.asarray(Image.fromarray(seed).resize((N * 3, N * 3), Image.BICUBIC).crop((N, N, 2 * N, 2 * N)), float) / 255


dirt = 0.80 + 0.35 * (0.6 * noise(5) + 0.4 * noise(17))


def save(name, rgb):
    out = np.clip(rgb * weave[..., None] * dirt[..., None], 0, 255).astype("uint8")
    Image.fromarray(out).save(HERE + name + "_albedo.jpg", quality=86)


mix = ((X // 64) % 2 + (Y // 64) % 2) / 2.0
plaid = np.array([118, 52, 44.0]) * (1 - mix[..., None]) + np.array([38, 40, 46.0]) * mix[..., None]
for s in (30, 34):
    for axis in (X, Y):
        plaid[((axis % 128) == s) | ((axis % 128) == s + 1)] = np.array([150, 136, 109.0])
save("hosp_xadrez", plaid)

w = X % 64
stripe = np.ones((N, N, 3)) * np.array([176, 170, 152.0])
stripe[(w < 14) | ((w > 22) & (w < 26))] = np.array([86, 104, 122.0])
stripe[(w > 44) & (w < 48)] = np.array([150, 104, 82.0])
save("hosp_listra", stripe)

colors = np.array([[128, 92, 64], [92, 104, 92], [148, 134, 108], [104, 62, 56], [78, 90, 108], [160, 124, 74], [116, 112, 100], [70, 66, 70]], float)
k = 8
q = N // k
ids = rng.integers(0, len(colors), (k, k))
quilt = colors[ids[Y // q, X // q]]
kind = (X // q + Y // q) % 3
quilt = np.where(((kind == 0) & (((X + Y) // 8) % 2 == 0))[..., None], quilt * 0.75 + 30, quilt)
quilt = np.where(((kind == 1) & (((X % 16 - 8) ** 2 + (Y % 16 - 8) ** 2) < 9))[..., None], quilt * 0.6 + 80, quilt)
seam = (X % q < 2) | (Y % q < 2) | (X % q > q - 3) | (Y % q > q - 3)
save("hosp_retalho", np.where(seam[..., None], quilt * 0.6, quilt))

floral = np.ones((N, N, 3)) * np.array([150, 140, 120.0])
for _ in range(130):
    cx, cy = rng.integers(0, N, 2)
    color = [[134, 70, 66], [90, 104, 124], [152, 112, 60]][rng.integers(3)]
    dx, dy = (X - cx + N // 2) % N - N // 2, (Y - cy + N // 2) % N - N // 2
    r, t = np.hypot(dx, dy), np.arctan2(dy, dx)
    floral[r < 7 + 3 * np.cos(5 * t)] = color
    floral[r < 3] = [190, 170, 110]
    floral[(abs(dx - dy) < 2) & (r > 9) & (r < 17) & (dx > 0)] = [84, 98, 74]
save("hosp_flor", floral)
