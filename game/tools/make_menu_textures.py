"""Texturas próprias dos objetos do menu (mapa, rádio e painel). Precisa de Pillow e numpy."""
import os

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "ui", "car")
rng = np.random.default_rng(17)


def noise(w, h, cell):
    small = rng.random((h // cell + 2, w // cell + 2))
    img = Image.fromarray((small * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
    return np.asarray(img, dtype=np.float32) / 255.0 - 0.5


def save(name, rgb, alpha=None):
    img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")
    if alpha is not None:
        img.putalpha(alpha)
    img.save(os.path.join(OUT, name + ".png"), optimize=True)


def paper(w=1024, h=640):
    base = np.array([214, 196, 156], np.float32)
    shade = noise(w, h, 3) * 14 + noise(w, h, 24) * 16 + noise(w, h, 160) * 26
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    # Dobras: um lado do vinco claro, o outro escuro, e o papel gasto em cima dele.
    for k in range(1, 4):
        d = x - w * k / 4.0
        shade += np.where(d < 0, 1, -1) * 17 * np.exp(-np.abs(d) / 22.0) + 24 * np.exp(-(d / 1.5) ** 2)
    d = y - h / 2.0
    shade += np.where(d < 0, 1, -1) * 15 * np.exp(-np.abs(d) / 20.0) + 22 * np.exp(-(d / 1.5) ** 2)
    edge = np.minimum.reduce([x, y, w - x, h - y])
    shade -= 46 * np.exp(-edge / 26.0)
    rgb = base + shade[..., None]
    # Marcas de café e de dedo.
    for cx, cy, r, strength in [(150, 520, 62, 34), (890, 110, 40, 24), (700, 560, 90, 12)]:
        dist = np.hypot(x - cx, y - cy) + noise(w, h, 18) * 14
        ring = np.exp(-((dist - r) / 4.0) ** 2) + 0.35 * (dist < r)
        rgb -= ring[..., None] * strength * np.array([0.5, 0.8, 1.0], np.float32)
    # Borda irregular.
    alpha = np.clip((edge - 3 - (noise(w, h, 9) + 0.5) * 7) * 120, 0, 255)
    save("paper", rgb, Image.fromarray(alpha.astype(np.uint8), "L"))


def metal(name, color, w=512, h=512):
    streak = rng.random((h, 1)) * 0.6 + rng.random((h, w // 64 + 1)).repeat(64, 1)[:, :w] * 0.4
    brushed = (streak - 0.5) * 34 + noise(w, h, 2) * 8 + noise(w, h, 190) * 18
    save(name, np.array(color, np.float32) + brushed[..., None])


def wood(w=1024, h=512):
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    warp = noise(w, h, 200) * 70 + noise(w, h, 48) * 16
    grain = np.sin((y + warp) * 0.17) * 0.5 + np.sin((y + warp * 1.7) * 0.53) * 0.25
    tone = grain * 24 + noise(w, h, 2) * 12 + noise(w, h, 130) * 30
    save("wood", np.array([78, 46, 26], np.float32) + tone[..., None] * np.array([1.0, 0.72, 0.5], np.float32))


def chrome(name, top, bottom, w=96, h=64):
    """Tecla cromada com quina chanfrada, para esticar pelo meio."""
    y = np.linspace(0, 1, h)[:, None]
    body = top * (1 - y) + bottom * y + 26 * np.exp(-((y - 0.28) / 0.09) ** 2)
    rgb = np.repeat(np.repeat(body, w, 1)[..., None], 3, 2) * np.array([1.0, 1.0, 1.02])
    rgb[:4] = 244
    rgb[:, :4] += 40
    rgb[-6:] *= 0.45
    rgb[:, -4:] *= 0.6
    mask = Image.new("L", (w * 4, h * 4), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, w * 4 - 1, h * 4 - 1], 36, fill=255)
    save(name, rgb, mask.resize((w, h), Image.LANCZOS))


def tape(w=96, h=48):
    """Fita de rotulador, preta e levemente lustrosa."""
    y = np.linspace(0, 1, h)[:, None]
    body = 24 + 22 * np.exp(-((y - 0.3) / 0.12) ** 2) + noise(w, h, 2) * 8
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle([1, 1, w - 2, h - 2], 5, fill=255)
    save("tape", np.repeat(body[..., None], 3, 2), mask)


def lever(w=22, h=38):
    s = 4
    img = Image.new("RGBA", (w * s, h * s), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([2 * s, 2 * s, (w - 2) * s, (h - 2) * s], 6 * s, fill=(206, 208, 204, 255), outline=(60, 60, 60, 255), width=s)
    for k in range(5):
        y = (9 + k * 5) * s
        d.line([5 * s, y, (w - 5) * s, y], fill=(110, 112, 110, 255), width=2 * s)
    img.resize((w, h), Image.LANCZOS).filter(ImageFilter.SMOOTH).save(os.path.join(OUT, name_lever), optimize=True)


name_lever = "lever.png"
os.makedirs(OUT, exist_ok=True)
paper()
metal("brushed", [96, 98, 100])
metal("black_metal", [34, 36, 38])
wood()
chrome("key", 214, 128)
chrome("key_lit", 246, 160)
chrome("key_down", 150, 112)
tape()
lever()


# Relevos do interior (tons de cinza = altura), todos sem emenda.
def tiled(n, cell):
    k = n // cell
    g = rng.random((k, k))
    g = np.pad(g, ((1, 2), (1, 2)), mode="wrap")
    big = Image.fromarray((g * 255).astype(np.uint8)).resize(((k + 3) * cell, (k + 3) * cell), Image.BICUBIC)
    return np.asarray(big, np.float32)[cell:cell + n, cell:cell + n] / 255.0


def cells(n, count):
    """Couro: poros em células, com sulco entre elas."""
    pts = rng.random((count, 2)) * n
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    first = np.full((n, n), 1e9, np.float32)
    second = first.copy()
    for px, py in pts:
        dx = np.abs(x - px)
        dy = np.abs(y - py)
        d = np.hypot(np.minimum(dx, n - dx), np.minimum(dy, n - dy)).astype(np.float32)
        second = np.minimum(second, np.maximum(first, d))
        first = np.minimum(first, d)
    edge = np.clip((second - first) / 5.0, 0, 1)
    return edge


def grey(name, h):
    h = (h - h.min()) / max(h.max() - h.min(), 1e-6)
    Image.fromarray((h * 255).astype(np.uint8), "L").save(os.path.join(OUT, name + ".png"), optimize=True)


def normal_map(name, h, strength):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    n = np.dstack([-dx, dy, np.ones_like(h)])
    n /= np.linalg.norm(n, axis=2, keepdims=True)
    save(name, (n * 0.5 + 0.5) * 255)


leather = cells(256, 420) * 0.75 + tiled(256, 4) * 0.15 + tiled(256, 32) * 0.35
grey("h_leather", leather)
grey("h_vinyl", tiled(256, 4) * 0.6 + tiled(256, 8) * 0.5)
grey("h_carpet", rng.random((256, 256)) * 0.6 + tiled(256, 4) * 0.5 + tiled(256, 16) * 0.2)
yy, xx = np.mgrid[0:256, 0:256]
grey("h_fabric", (np.sin(xx * np.pi / 4) * np.sin(yy * np.pi / 4)) * 0.5 + tiled(256, 2) * 0.4)
normal_map("n_grain", tiled(256, 4) * 0.7 + tiled(256, 16) * 0.5, 2.2)
scratch = Image.fromarray((np.clip(0.55 + (tiled(256, 32) - 0.5) * 0.7 + (tiled(256, 8) - 0.5) * 0.25, 0, 1) * 255).astype(np.uint8), "L")
pen = ImageDraw.Draw(scratch)
for _ in range(140):
    x0, y0 = rng.random(2) * 256
    a = rng.random() * np.pi
    pen.line([x0, y0, x0 + np.cos(a) * 30, y0 + np.sin(a) * 30], fill=int(170 + rng.random() * 70), width=1)
scratch.save(os.path.join(OUT, "r_worn.png"), optimize=True)
