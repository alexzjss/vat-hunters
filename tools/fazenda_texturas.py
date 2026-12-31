"""Texturas do casarão da Fazenda, compostas a partir de mapas CC0 do Poly Haven.

uso: python3 tools/fazenda_texturas.py <pasta com os originais 1K> <game/assets/textures>
Originais: weathered_plank_siding, wood_peeling_paint_weathered, decrepit_wallpaper,
dark_wooden_planks, moss_wood e grey_roof_01. A pintura branca, o desenho do papel e o musgo são feitos aqui."""
import sys
import numpy as np
from PIL import Image, ImageFilter

SRC, OUT = sys.argv[1], sys.argv[2]
N = 1024
rng = np.random.default_rng(12)


def load(path, gray=False):
    image = Image.open(path).convert("L" if gray else "RGB").resize((N, N), Image.LANCZOS)
    return np.asarray(image, np.float32) / 255


def save(array, name):
    Image.fromarray((np.clip(array, 0, 1) * 255).astype(np.uint8)).save(f"{OUT}/c1_{name}.jpg", quality=90)


def noise(cells, octaves=4):
    """Ruído que se repete sem emenda."""
    total, weight = np.zeros((N, N), np.float32), 0.0
    for octave in range(octaves):
        size = cells * 2 ** octave
        grid = rng.random((size, size), np.float32)
        tiled = np.asarray(Image.fromarray((np.tile(grid, (3, 3)) * 255).astype(np.uint8)).resize((3 * N, 3 * N), Image.BICUBIC), np.float32) / 255
        total += tiled[N:2 * N, N:2 * N] * 0.5 ** octave
        weight += 0.5 ** octave
    return total / weight


def step(low, high, value):
    t = np.clip((value - low) / (high - low), 0, 1)
    return t * t * (3 - 2 * t)


def tint(gray, color):
    return gray[..., None] * np.array(color, np.float32)


# --- tábua branca descascada ---
wood = load(f"{SRC}/weathered_plank_siding_albedo.jpg")
light = wood.mean(axis=2)
peel = load(f"{SRC}/wood_peeling_paint_weathered_albedo.jpg")
# Na fonte a madeira exposta é clara e quente; a tinta, escura e fria.
bare = step(0.02, 0.14, peel[..., 0] - peel[..., 2])
bare = np.clip(bare * step(0.42, 0.66, noise(5, 5)) + step(0.70, 0.76, noise(6, 6)) * 0.4, 0, 1)
# A junta entre as tábuas junta sujeira: aparece na altura média de cada fileira.
row = light.mean(axis=1, keepdims=True)
seams = np.repeat(step(0.86, 0.6, row / row.mean()), N, axis=1) * 0.95
paint = tint(0.62 + 0.34 * light / light.max(), (0.93, 0.915, 0.86))
paint *= (1 - 0.2 * step(0.4, 0.75, noise(3)))[..., None] * np.array([1.0, 0.985, 0.95], np.float32)
gray_wood = tint(np.clip(light * 1.5 + 0.1, 0, 1), (0.86, 0.81, 0.74))
mask = np.clip(bare + seams, 0, 1)[..., None]
save(paint * (1 - mask) + gray_wood * mask, "siding_albedo")
save(load(f"{SRC}/weathered_plank_siding_normal.jpg"), "siding_normal")
rough = load(f"{SRC}/weathered_plank_siding_roughness.jpg", True)
save(np.clip(rough * 0.4 + 0.42 + 0.2 * mask[..., 0], 0, 1), "siding_roughness")

# --- papel de parede com desenho, em dois tons ---
old = load(f"{SRC}/decrepit_wallpaper_albedo.jpg")
stain = old.mean(axis=2)
stain = stain / stain.mean()
y, x = np.mgrid[0:N, 0:N] / N
motif = np.zeros((N, N), np.float32)
for shift in (0.0, 0.5):
    # Losango com folhas: oito por textura, alternado por fileira.
    u = (x * 6 + shift) % 1 - 0.5
    v = (y * 4 + shift) % 1 - 0.5
    radius = np.hypot(u, v * 0.8)
    angle = np.arctan2(v, u)
    leaf = 0.17 + 0.075 * np.cos(4 * angle) + 0.03 * np.cos(8 * angle)
    motif = np.maximum(motif, step(0.02, -0.02, np.abs(radius - leaf) - 0.022))
    motif = np.maximum(motif, step(0.012, -0.012, radius - 0.045))
stripe = step(0.012, 0.004, np.abs((x * 6) % 1 - 0.5) - 0.0)
worn = step(0.30, 0.62, noise(5))
damp = 1 - 0.13 * step(0.45, 0.8, noise(4, 6))
for name, base, ink in (("paper_green", (0.47, 0.50, 0.40), (0.24, 0.30, 0.24)), ("paper_ochre", (0.62, 0.52, 0.37), (0.38, 0.25, 0.16))):
    draw = np.clip(motif * 0.62 + stripe * 0.25, 0, 1) * (0.55 + 0.45 * worn)
    color = tint(1 - draw, base) + tint(draw, ink)
    color *= (np.clip(stain, 0.45, 1.4) * damp)[..., None]
    # Rasgos: o reboco cinza por baixo.
    torn = step(0.735, 0.76, noise(3, 6))[..., None]
    save(color * (1 - torn) + tint(np.clip(stain * 0.52, 0, 1), (0.95, 0.9, 0.82)) * torn, name + "_albedo")
    save(load(f"{SRC}/decrepit_wallpaper_normal.jpg"), name + "_normal")

# --- telha de madeira com musgo ---
roof = load(f"{SRC}/grey_roof_01_albedo.jpg")
moss = load(f"{SRC}/moss_wood_albedo.jpg").mean(axis=2)
# Agarra nas frestas e nas pontas escuras, em manchas pequenas.
where = step(0.52, 0.7, noise(5, 6) + 0.25 * (0.4 - roof.mean(axis=2)))[..., None] * 0.8
save(roof * (1 - where) + tint(np.clip(moss * 0.75, 0, 1), (0.52, 0.58, 0.33)) * where, "shingles_albedo")
save(load(f"{SRC}/grey_roof_01_normal.jpg"), "shingles_normal")

# --- assoalho escuro ---
for kind in ("albedo", "normal", "roughness"):
    Image.open(f"{SRC}/dark_wooden_planks_{kind}.jpg").convert("RGB").save(f"{OUT}/c1_floor_{kind}.jpg", quality=90)
