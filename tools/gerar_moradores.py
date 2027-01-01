"""Gera moradores com MPFB (assets CC0 do MakeHuman).
uso: python gerar_moradores.py <mpfb.zip> <pasta dos assets> <pasta de saída> [porto_amaro|barro_preto|remanso|vale|sao_bras|mina|hospital|porto]
"porto_amaro" (padrão), "barro_preto", "remanso" (Remanso Fundo) e "vale" (a Nora) e "sao_bras" (a Fazenda)."""
import os, sys
import bpy, addon_utils

MPFB_ZIP, ASSETS, OUT = [os.path.abspath(a) for a in sys.argv[1:4]]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.extensions.package_install_files(repo="user_default", filepath=MPFB_ZIP, enable_on_install=True)
from bl_ext.user_default.mpfb.services.humanservice import HumanService
from bl_ext.user_default.mpfb.services.targetservice import TargetService

# nome, sexo, idade, peso, etnia, pele, cabelo, cor do cabelo, roupa, cor da roupa, jeans à parte, sapato
PEOPLE = [
    ("lurdes", 0.0, 0.92, 0.62, "caucasian", "old_caucasian_female", "ponytail01", (0.55, 0.53, 0.52), "female_elegantsuit01", (0.30, 0.11, 0.14), False, "shoes01"),
    ("baltazar", 1.0, 0.90, 0.58, "african", "old_african_male", "short04", (0.42, 0.41, 0.39), "male_casualsuit03", (0.16, 0.21, 0.15), True, "shoes03"),
    ("nico", 1.0, 0.45, 0.42, "asian", "young_asian_male", "short02", (0.05, 0.04, 0.03), "male_worksuit01", (0.34, 0.20, 0.07), False, "shoes05"),
    ("moraes", 0.0, 0.66, 0.55, "african", "middleage_african_female", "ponytail01", (0.07, 0.05, 0.04), "male_casualsuit01", (0.08, 0.11, 0.20), False, "shoes04"),
    ("irene", 0.0, 0.60, 0.46, "caucasian", "middleage_caucasian_female", "braid01", (0.22, 0.09, 0.05), "male_casualsuit05", (0.20, 0.21, 0.23), True, "shoes02"),
]

REMANSO = [
    ("cida", 0.0, 0.80, 0.70, "caucasian", "old_caucasian_female", "bob02", (0.45, 0.42, 0.40), "female_casualsuit01", (0.28, 0.17, 0.25), False, "shoes01"),
    ("amaro", 1.0, 0.70, 0.60, "caucasian", "middleage_caucasian_male", "short01", (0.16, 0.12, 0.09), "male_worksuit01", (0.13, 0.18, 0.22), False, "shoes05"),
    ("bento", 1.0, 0.95, 0.45, "caucasian", "old_caucasian_male", "short03", (0.62, 0.60, 0.57), "male_elegantsuit01", (0.045, 0.045, 0.05), False, "shoes04"),
    ("sales", 1.0, 0.92, 0.55, "asian", "old_asian_male", "short04", (0.70, 0.68, 0.64), "male_elegantsuit01", (0.33, 0.29, 0.21), False, "shoes02"),
    ("zefa", 0.0, 0.90, 0.40, "african", "old_african_female", "braid01", (0.30, 0.28, 0.27), "female_casualsuit02", (0.20, 0.25, 0.17), False, "shoes03"),
]
# Nora Sarmento, a sobrevivente do Vale do Corvo (o casaco ficou na mina).
VALE = [
    ("nora", 0.0, 0.48, 0.44, "caucasian", "young_caucasian_female", "long01", (0.12, 0.07, 0.04), "female_casualsuit01", (0.42, 0.07, 0.06), True, "shoes05"),
]


# Caso 6. As cores seguem os bonecos de curtume_figures.gd; a marca colorida de
# cada suspeito é posta pelo jogo, não pelo modelo.
BARRO_PRETO = [
    ("curtume_benta", 0.0, 0.86, 0.66, "caucasian", "old_caucasian_female", "ponytail01", (0.45, 0.43, 0.41), "female_elegantsuit01", (0.24, 0.18, 0.22), False, "shoes01"),
    ("curtume_davi", 1.0, 0.30, 0.45, "caucasian", "young_caucasian_male", "short01", (0.10, 0.07, 0.05), "male_casualsuit04", (0.18, 0.22, 0.25), True, "shoes05"),
    ("curtume_rosa", 0.0, 0.60, 0.68, "african", "middleage_african_female", "bob02", (0.05, 0.04, 0.03), "female_casualsuit01", (0.33, 0.25, 0.18), False, "shoes02"),
    ("curtume_tiao", 1.0, 0.62, 0.80, "african", "middleage_african_male", "short03", (0.04, 0.03, 0.03), "male_casualsuit02", (0.30, 0.26, 0.22), False, "shoes03"),
    ("curtume_celia", 0.0, 0.45, 0.46, "caucasian", "young_caucasian_female", "long01", (0.22, 0.10, 0.05), "female_elegantsuit01", (0.20, 0.25, 0.30), False, "shoes04"),
    ("curtume_otto", 1.0, 0.72, 0.72, "caucasian", "middleage_caucasian_male", "short02", (0.42, 0.30, 0.16), "male_casualsuit06", (0.25, 0.22, 0.16), False, "shoes03"),
    ("curtume_inacio", 1.0, 0.70, 0.55, "caucasian", "middleage_caucasian_male", "short04", (0.35, 0.33, 0.30), "male_elegantsuit01", (0.04, 0.04, 0.05), False, "shoes06"),
    ("curtume_nena", 0.0, 0.66, 0.52, "asian", "middleage_asian_female", "ponytail01", (0.06, 0.04, 0.03), "female_casualsuit01", (0.24, 0.30, 0.24), False, "shoes01"),
    ("curtume_zulmira", 0.0, 0.98, 0.50, "caucasian", "old_caucasian_female", "ponytail01", (0.70, 0.68, 0.65), "female_elegantsuit01", (0.20, 0.16, 0.24), False, "shoes01"),
    ("curtume_pedrinho", 1.0, 0.14, 0.50, "african", "young_african_male", "short01", (0.08, 0.05, 0.03), "male_casualsuit04", (0.34, 0.24, 0.12), False, "shoes05"),
    ("curtume_cecilia", 0.0, 0.11, 0.50, "caucasian", "young_caucasian_female", "braid01", (0.20, 0.11, 0.05), "female_casualsuit01", (0.40, 0.18, 0.20), False, "shoes02"),
    ("curtume_nicanor", 1.0, 0.93, 0.42, "caucasian", "old_caucasian_male", "short04", (0.60, 0.58, 0.55), "male_casualsuit03", (0.13, 0.12, 0.11), False, "shoes03"),
]
# São Brás do Vau (Fazenda). Caio perdeu dois dedos da mão esquerda no castigo.
SAO_BRAS = [
    ("c1_cida", 0.0, 0.82, 0.68, "caucasian", "old_caucasian_female", "ponytail01", (0.27, 0.22, 0.19), "female_elegantsuit01", (0.27, 0.15, 0.11), False, "shoes01"),
    ("c1_olivia", 0.0, 0.76, 0.34, "caucasian", "middleage_caucasian_female", "ponytail01", (0.50, 0.48, 0.46), "female_elegantsuit01", (0.10, 0.12, 0.17), False, "shoes02"),
    ("c1_teresa", 0.0, 0.46, 0.40, "caucasian", "young_caucasian_female", "ponytail01", (0.10, 0.06, 0.04), "male_casualsuit05", (0.15, 0.17, 0.15), True, "shoes05"),
    ("c1_caio", 1.0, 0.48, 0.48, "caucasian", "young_caucasian_male", "short02", (0.09, 0.06, 0.04), "male_worksuit01", (0.13, 0.17, 0.21), False, "shoes05"),
    ("c1_norberto", 1.0, 0.86, 0.52, "caucasian", "old_caucasian_male", "short04", (0.58, 0.56, 0.52), "male_casualsuit05", (0.17, 0.12, 0.08), True, "shoes03"),
    ("c1_simao", 1.0, 0.95, 0.36, "african", "old_african_male", "short01", (0.50, 0.49, 0.47), "male_elegantsuit01", (0.07, 0.065, 0.06), False, "shoes04"),
    ("c1_buyer", 1.0, 0.68, 0.66, "caucasian", "middleage_caucasian_male", "short03", (0.20, 0.13, 0.08), "male_elegantsuit01", (0.20, 0.18, 0.15), False, "shoes04"),
]
# Mina do Corvo. Casaco, gorro e cachecol são moldados aqui sobre a roupa (GEAR).
MINA = [
    ("c2_davi", 1.0, 0.52, 0.60, "caucasian", "young_caucasian_male", "short02", (0.16, 0.10, 0.06), "male_casualsuit05", (0.20, 0.15, 0.08), True, "shoes03"),
    ("c2_baltazar", 1.0, 0.90, 0.74, "caucasian", "old_caucasian_male", "short03", (0.40, 0.38, 0.36), "male_worksuit01", (0.13, 0.13, 0.12), False, "shoes03"),
    ("c2_zulmira", 0.0, 0.94, 0.72, "african", "old_african_female", "ponytail01", (0.32, 0.31, 0.30), "male_casualsuit05", (0.115, 0.075, 0.07), True, "shoes03"),
    ("c2_inacio", 1.0, 0.66, 0.40, "caucasian", "middleage_caucasian_male", "short04", (0.22, 0.17, 0.12), "male_elegantsuit01", (0.24, 0.23, 0.21), False, "shoes04"),
    ("c2_beto", 1.0, 0.30, 0.42, "asian", "young_asian_male", "short02", (0.05, 0.04, 0.03), "male_casualsuit04", (0.17, 0.08, 0.05), True, "shoes05"),
    ("c2_nora", 0.0, 0.46, 0.30, "caucasian", "young_caucasian_female", "long01", (0.13, 0.08, 0.05), "male_casualsuit05", (0.24, 0.20, 0.17), True, "shoes05"),
    # A mesma Nora na manhã do fim, com o gorro do irmão.
    ("c2_nora_fim", 0.0, 0.46, 0.30, "caucasian", "young_caucasian_female", "long01", (0.13, 0.08, 0.05), "male_casualsuit05", (0.24, 0.20, 0.17), True, "shoes05"),
    ("c2_lauro", 1.0, 0.62, 0.55, "african", "middleage_african_male", "short01", (0.05, 0.045, 0.04), "male_casualsuit05", (0.17, 0.12, 0.09), True, "shoes03"),
]
# Hospital São Lázaro. Lia e Tino são as primeiras crianças da campanha: corpo, rosto e roupa de criança.
HOSPITAL = [
    ("c3_dalva", 0.0, 0.84, 0.60, "caucasian", "old_caucasian_female", "ponytail01", (0.56, 0.54, 0.52), "female_elegantsuit01", (0.27, 0.35, 0.39), False, "shoes01"),
    ("c3_prates", 1.0, 0.83, 0.46, "caucasian", "old_caucasian_male", "short04", (0.44, 0.42, 0.40), "male_worksuit01", (0.17, 0.19, 0.165), False, "shoes03"),
    ("c3_ivone", 0.0, 0.52, 0.42, "african", "middleage_african_female", "afro01", (0.05, 0.036, 0.03), "male_casualsuit05", (0.26, 0.085, 0.07), True, "shoes05"),
    ("c3_rubens", 1.0, 0.68, 0.80, "caucasian", "middleage_caucasian_male", "short01", (0.20, 0.15, 0.11), "male_casualsuit01", (0.15, 0.20, 0.25), False, "shoes03"),
    ("c3_amadeu", 1.0, 0.92, 0.50, "asian", "old_asian_male", "short03", (0.24, 0.23, 0.22), "male_casualsuit05", (0.17, 0.19, 0.21), True, "shoes05"),
    ("c3_neide", 0.0, 0.62, 0.56, "caucasian", "middleage_caucasian_female", "long01", (0.20, 0.145, 0.105), "male_casualsuit03", (0.22, 0.25, 0.17), True, "shoes02"),
    ("c3_lia", 0.0, 0.168, 0.46, "caucasian", "young_caucasian_female", "braid01", (0.17, 0.12, 0.085), "male_casualsuit05", (0.50, 0.37, 0.09), True, "shoes05"),
    ("c3_tino", 1.0, 0.105, 0.52, "african", "young_african_male", "short02", (0.05, 0.035, 0.03), "male_casualsuit02", (0.36, 0.13, 0.08), True, "shoes05"),
    # Os dois que Dalva mandou descer.
    ("c3_couto", 1.0, 0.74, 0.80, "african", "middleage_african_male", "short04", (0.20, 0.19, 0.18), "male_casualsuit01", (0.27, 0.21, 0.13), False, "shoes03"),
    ("c3_osorio", 1.0, 0.90, 0.38, "caucasian", "old_caucasian_male", "short01", (0.62, 0.60, 0.56), "male_casualsuit03", (0.30, 0.33, 0.35), False, "shoes04"),
]
# nome -> {casaco: (cor, comprimento 0..1, abertura, gola), gorro: cor, cachecol: cor}
# Porto Amaro no mundo aberto: todos de roupa passada, de cores gastas pelo sal. Jonas puxa ao pai; o
# retratista é o rosto comum que ninguém lembra.
PORTO = [
    ("c4_lurdes", 0.0, 0.84, 0.64, "caucasian", "old_caucasian_female", "ponytail01", (0.36, 0.30, 0.25), "female_elegantsuit01", (0.45, 0.20, 0.18), False, "shoes01"),
    ("c4_moraes", 0.0, 0.64, 0.50, "african", "middleage_african_female", "ponytail01", (0.06, 0.045, 0.04), "male_casualsuit01", (0.17, 0.20, 0.27), False, "shoes04"),
    ("c4_otavio", 1.0, 0.86, 0.44, "caucasian", "old_caucasian_male", "short02", (0.50, 0.48, 0.45), "male_elegantsuit01", (0.34, 0.33, 0.28), False, "shoes04"),
    ("c4_evaristo", 1.0, 0.94, 0.56, "caucasian", "old_caucasian_male", "short04", (0.60, 0.58, 0.55), "male_casualsuit05", (0.19, 0.23, 0.27), True, "shoes05"),
    ("c4_irene", 0.0, 0.55, 0.38, "caucasian", "middleage_caucasian_female", "long01", (0.15, 0.085, 0.055), "male_casualsuit03", (0.20, 0.20, 0.22), True, "shoes02"),
    ("c4_nico", 1.0, 0.36, 0.34, "asian", "young_asian_male", "short02", (0.045, 0.035, 0.03), "male_casualsuit01", (0.27, 0.27, 0.24), False, "shoes05"),
    ("c4_rosalia", 0.0, 0.92, 0.48, "african", "old_african_female", "ponytail01", (0.36, 0.35, 0.34), "female_elegantsuit01", (0.09, 0.09, 0.10), False, "shoes01"),
    ("c4_vilma", 0.0, 0.74, 0.58, "asian", "middleage_asian_female", "long01", (0.10, 0.085, 0.075), "female_elegantsuit01", (0.30, 0.34, 0.27), False, "shoes02"),
    ("c4_graca", 0.0, 0.60, 0.74, "african", "middleage_african_female", "afro01", (0.05, 0.04, 0.035), "male_casualsuit03", (0.27, 0.34, 0.37), True, "shoes05"),
    ("c4_donato", 1.0, 0.80, 0.68, "african", "old_african_male", "short01", (0.30, 0.29, 0.28), "male_worksuit01", (0.24, 0.215, 0.15), False, "shoes05"),
    ("c4_celso", 1.0, 0.70, 0.62, "caucasian", "middleage_caucasian_male", "short02", (0.17, 0.11, 0.08), "male_elegantsuit01", (0.17, 0.13, 0.11), False, "shoes04"),
    ("c4_zeca", 1.0, 0.46, 0.46, "african", "young_african_male", "short01", (0.045, 0.04, 0.035), "male_worksuit01", (0.20, 0.22, 0.17), False, "shoes03"),
    ("c4_jonas", 1.0, 0.60, 0.50, "caucasian", "middleage_caucasian_male", "short04", (0.21, 0.15, 0.10), "male_casualsuit05", (0.17, 0.21, 0.26), True, "shoes05"),
    ("c4_retratista", 1.0, 0.64, 0.42, "caucasian", "middleage_caucasian_male", "short01", (0.18, 0.15, 0.12), "male_elegantsuit01", (0.12, 0.11, 0.10), False, "shoes04"),
]
GEAR = {
    "c2_davi": {"coat": ((0.23, 0.17, 0.085), 0.62, 0.0, True), "scarf": (0.36, 0.33, 0.27)},
    "c2_baltazar": {"coat": ((0.075, 0.08, 0.085), 0.85, 0.16, True), "beanie": (0.11, 0.10, 0.09)},
    "c2_zulmira": {"scarf": (0.33, 0.10, 0.07), "beanie": (0.27, 0.24, 0.20)},
    "c2_inacio": {"coat": ((0.27, 0.25, 0.21), 0.95, 0.22, False), "scarf": (0.10, 0.13, 0.15)},
    "c2_beto": {"coat": ((0.20, 0.09, 0.05), 0.5, 0.0, True), "beanie": (0.30, 0.20, 0.05)},
    "c2_nora": {"coat": ((0.36, 0.035, 0.03), 0.66, 0.14, True)},
    "c2_nora_fim": {"coat": ((0.36, 0.035, 0.03), 0.66, 0.14, True), "beanie": (0.13, 0.17, 0.20)},
    "c2_lauro": {"coat": ((0.12, 0.13, 0.10), 0.62, 0.1, True)},
    "c3_amadeu": {"beanie": (0.10, 0.13, 0.17)},
    "c3_tino": {"beanie": (0.13, 0.22, 0.27)},
}
# Falanges que faltam: os vértices recolhem para a junta e viram coto.
STUMPS = {"c1_caio": ["LeftHandRing2", "LeftHandRing3", "LeftHandPinky2", "LeftHandPinky3"]}
HATS = {"c1_norberto": ("fedora01", (0.12, 0.09, 0.06))}
APRONS = {"c1_cida": (0.46, 0.43, 0.37), "c2_zulmira": (0.40, 0.37, 0.31)}
# Braço amputado abaixo do cotovelo: sobra o coto, e a manga cai vazia.
# Sobrancelha mais leve, de criança.
BROWS = {"c4_lurdes": "eyebrow006", "c4_moraes": "eyebrow011", "c4_otavio": "eyebrow012", "c4_irene": "eyebrow010", "c4_rosalia": "eyebrow006", "c4_vilma": "eyebrow010", "c4_graca": "eyebrow011", "c4_celso": "eyebrow009", "c4_zeca": "eyebrow012", "c4_retratista": "eyebrow010",
         "c3_lia": "eyebrow006", "c3_tino": "eyebrow010", "c3_ivone": "eyebrow011", "c3_neide": "eyebrow010", "c3_dalva": "eyebrow006", "c3_couto": "eyebrow009", "c3_osorio": "eyebrow012", "c3_amadeu": "eyebrow012"}
# Cor média da pele (0–255): medida para se ler igual na lanterna e no lampião.
TONE = {"c4_lurdes": (168, 128, 106), "c4_moraes": (104, 68, 50), "c4_otavio": (164, 130, 108), "c4_evaristo": (150, 106, 82), "c4_irene": (172, 134, 112), "c4_nico": (158, 120, 92),
        "c4_rosalia": (96, 64, 48), "c4_vilma": (164, 124, 96), "c4_graca": (116, 76, 55), "c4_donato": (82, 55, 42), "c4_celso": (170, 126, 104), "c4_zeca": (92, 60, 44), "c4_jonas": (158, 114, 90), "c4_retratista": (166, 130, 110),
        "c3_lia": (176, 131, 106), "c3_tino": (116, 74, 52), "c3_ivone": (126, 82, 59), "c3_couto": (88, 59, 44), "c3_dalva": (160, 123, 101),
        "c3_neide": (182, 138, 112), "c3_osorio": (146, 112, 92), "c3_rubens": (170, 124, 98), "c3_prates": (140, 99, 78), "c3_amadeu": (160, 118, 90)}
AMPUTATED = {"c3_amadeu": "Right"}
CASTS = {"sao_bras": SAO_BRAS, "porto_amaro": PEOPLE, "barro_preto": BARRO_PRETO, "remanso": REMANSO, "vale": VALE, "mina": MINA, "hospital": HOSPITAL, "porto": PORTO}


def weave(name, color, side=256, ribs=0):
    """Lã ou lona própria: trama, encardido e, no gorro e no cachecol, canelado."""
    import numpy as np
    rng = np.random.default_rng(sum(map(ord, name)))
    y, x = np.mgrid[0:side, 0:side]
    dirt = np.zeros((side, side))
    for cells, weight in ((4, 0.5), (11, 0.3), (37, 0.2)):
        grid = rng.random((cells, cells))
        axis = np.arange(side) * cells / side
        low, part = axis.astype(int), axis % 1
        high = (low + 1) % cells
        dirt += weight * ((grid[low][:, low] * (1 - part) + grid[low][:, high] * part) * (1 - part[:, None]) + (grid[high][:, low] * (1 - part) + grid[high][:, high] * part) * part[:, None])
    shade = ((0.86 + 0.14 * ((x + y) % 4 < 2)) if "avental" not in name else 0.95) * ((0.62 + 0.6 * dirt) if "avental" not in name else (0.88 + 0.2 * dirt))
    if ribs:
        shade *= 0.7 + 0.3 * np.abs(np.sin(np.pi * x * ribs / side))
    pixels = np.ones((side, side, 4), np.float32)
    pixels[..., :3] = np.clip(np.array(color) * shade[..., None], 0, 1)
    image = bpy.data.images.new(name, side, side)
    image.pixels = pixels.ravel()
    image.pack()
    made = bpy.data.materials.new(name)
    made.use_nodes = True
    made.use_backface_culling = False
    node = made.node_tree.nodes["Principled BSDF"]
    node.inputs["Roughness"].default_value = 0.97
    tex = made.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = image
    made.node_tree.links.new(tex.outputs["Color"], node.inputs["Base Color"])
    return made


def dressed(rig, meshes):
    """Corpo e roupa numa malha só de consulta: pontos, faces, pesos por ponto e osso principal."""
    points, faces, weights = [], [], []
    for obj in meshes:
        if any(w in obj.name.lower() for w in ("hair", "short", "long", "pony", "braid", "bob", "afro", "eye", "shoe")):
            continue
        names = {g.index: g.name for g in obj.vertex_groups if g.name.split(":")[-1] in {b.name.split(":")[-1] for b in rig.data.bones}}
        first = len(points)
        for v in obj.data.vertices:
            points.append(obj.matrix_world @ v.co)
            weights.append({names[g.group]: g.weight for g in v.groups if g.group in names and g.weight > 0.01})
        faces += [tuple(first + i for i in p.vertices) for p in obj.data.polygons]
    return points, faces, weights


def sew(rig, name, points, faces, uvs, skin, weigh):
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
    made.matrix_parent_inverse = rig.matrix_world.inverted()
    made.modifiers.new("Armature", "ARMATURE").object = rig
    for i, p in enumerate(points):
        for bone, share in weigh(p).items():
            (made.vertex_groups.get(bone) or made.vertex_groups.new(name=bone)).add([i], share, "REPLACE")
    return made


def wrap(tree, start, end, turns, rows, slack, reach, front, gap, flare):
    """Pano em volta de um eixo, por fora da roupa: vence os vãos e alisa."""
    import math
    import numpy as np
    from mathutils import Vector
    axis = (end - start).normalized()
    side = axis.cross(Vector((0, 1, 0)) if abs(axis.y) < 0.8 else Vector((1, 0, 0))).normalized()
    over = axis.cross(side)
    ways = [side * math.cos(math.tau * i / turns) + over * math.sin(math.tau * i / turns) for i in range(turns)]
    radius = np.zeros((rows + 1, turns))
    for j in range(rows + 1):
        middle = start.lerp(end, j / rows)
        for i, way in enumerate(ways):
            hit = tree.ray_cast(middle + way * reach, -way, reach)
            radius[j, i] = reach - hit[3] if hit[0] else 0.0
        if radius[j].max() == 0.0 and j:
            radius[j] = radius[j - 1]
    radius = np.max([np.roll(radius, k, 1) for k in range(-3, 4)], axis=0)
    for _ in range(6):
        pad = np.pad(radius, ((1, 1), (0, 0)), "edge")
        radius = (radius * 2 + np.roll(radius, 1, 1) + np.roll(radius, -1, 1) + pad[:-2] + pad[2:]) / 6
    if flare > 0.01:
        # Abaixo do quadril o pano cai reto: não entra entre as pernas.
        for j in range(int(rows * 0.5), rows + 1):
            radius[j] = np.maximum(radius[j], radius[j - 1])
    points, uvs, faces = [], [], []
    for j in range(rows + 1):
        v = j / rows
        for i in range(turns + 1):
            way = ways[i % turns]
            fold = 0.005 * math.sin(i * math.tau / turns * 7 + v * 5) * v
            hem = 0.35 if j in (0, rows) else 1.0
            points.append(start.lerp(end, v) + way * (radius[j, i % turns] + slack * hem + flare * v * v + fold))
            uvs.append((i / turns * 4, v * 3))
    for j in range(rows):
        for i in range(turns):
            if front is not None and gap > 0 and (ways[i] + ways[(i + 1) % turns]).normalized().dot(front) > 1 - gap * (1.1 - 0.5 * j / rows):
                continue
            k = j * (turns + 1) + i
            faces.append((k, k + 1, k + turns + 2, k + turns + 1))
    return points, faces, uvs


def winter(rig, body, meshes, gear, name):
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    points, faces, weights = dressed(rig, meshes)
    whole = BVHTree.FromPolygons(points, faces)
    main = [max(w, key=w.get).split(":")[-1] if w else "" for w in weights]
    part = lambda *keys: BVHTree.FromPolygons(points, [f for f in faces if all(any(k in main[i] for k in keys) for i in f)])
    bone = lambda b: rig.matrix_world @ rig.data.bones["mixamorig:" + b].head_local
    tall = max(p.z for p in points) - min(p.z for p in points)
    unit = tall / 1.7
    front = Vector((0, -1, 0))

    def near(p):
        face = whole.find_nearest(p)[2]
        total = {}
        for i in faces[face]:
            for b, w in weights[i].items():
                total[b] = total.get(b, 0) + w
        best = sorted(total.items(), key=lambda e: -e[1])[:4]
        all_ = sum(w for _, w in best) or 1.0
        return {b: w / all_ for b, w in best}

    made = []
    neck, hips = bone("Neck"), bone("Hips")
    if "coat" in gear:
        color, long, gap, collar = gear["coat"]
        skin = weave(name + "_casaco", color)
        trunk = part("Spine", "Hips", "Shoulder", "UpLeg", "Neck")
        top = Vector((hips.x, neck.y, neck.z + 0.012 * unit))
        foot = Vector((hips.x, hips.y, hips.z - 0.42 * long * unit))
        made.append(sew(rig, "Casaco", *wrap(trunk, top, foot, 56, 34, 0.013 * unit, 0.5 * unit, front, gap, 0.02 * unit), skin, near))
        for limb in ("Left", "Right"):
            arm = part(limb + "Arm", limb + "ForeArm", limb + "Shoulder")
            a, c, e = bone(limb + "Arm"), bone(limb + "ForeArm"), bone(limb + "Hand")
            made.append(sew(rig, "Manga" + limb, *wrap(arm, a.lerp(c, -0.12), c, 26, 12, 0.012 * unit, 0.16 * unit, None, 0, 0), skin, near))
            made.append(sew(rig, "Punho" + limb, *wrap(arm, c, c.lerp(e, 0.93), 26, 12, 0.012 * unit, 0.13 * unit, None, 0, 0.004 * unit), skin, near))
        # Ombreira: a própria roupa, um dedo para fora, onde a manga encontra o corpo.
        lift = [Vector((0, 0, 0)) for _ in points]
        for f in faces:
            n = (points[f[1]] - points[f[0]]).cross(points[f[2]] - points[f[0]])
            for i in f:
                lift[i] += n
        crest = [f for f in faces if all(any(k in main[i] for k in ("Shoulder", "Arm", "Spine2")) for i in f)
                 and all(points[i].z > neck.z - 0.27 * unit and points[i].z < neck.z + 0.02 * unit for i in f)
                 and not (gap > 0 and points[f[0]].y < neck.y - 0.03 * unit and abs(points[f[0]].x) < 0.075 * unit)
                 and all("ForeArm" not in main[i] for i in f)]
        used = sorted({i for f in crest for i in f})
        where = {old: new for new, old in enumerate(used)}
        made.append(sew(rig, "Ombro", [points[i] + lift[i].normalized() * 0.0145 * unit for i in used], [tuple(where[i] for i in f) for f in crest],
            [(points[i].x * 3 / unit, points[i].z * 3 / unit) for i in used], skin, near))
        if collar:
            # Gola em pé, da mesma lã.
            made.append(sew(rig, "Gola", *wrap(part("Neck", "Head", "Shoulder", "Spine2"), neck + Vector((0, 0.0, 0.055 * unit)), neck - Vector((0, 0, 0.035 * unit)), 34, 6, 0.014 * unit, 0.2 * unit, front, max(gap, 0.05), 0.022 * unit), skin, near))
    if "scarf" in gear:
        import math
        skin = weave(name + "_cachecol", gear["scarf"], ribs=24)
        throat = part("Neck", "Head", "Spine2", "Shoulder")
        rings, uvs, quads = [], [], []
        turns, sides = 60, 10
        for i in range(turns + 1):
            a = math.tau * 2 * i / turns
            way = Vector((math.cos(a), math.sin(a), 0))
            at = neck + Vector((0, 0, 0.028 * unit * math.sin(a * 0.5) + -0.03 * unit))
            hit = throat.ray_cast(at + way * 0.3 * unit, -way, 0.3 * unit)
            r_ = (0.3 * unit - hit[3] if hit[0] else 0.07 * unit) + (0.034 if gear.get("coat", (0, 0, 0, False))[3] else 0.017) * unit + 0.006 * unit * (i / turns)
            for k in range(sides):
                b = math.tau * k / sides
                rings.append(at + way * (r_ + math.cos(b) * 0.017 * unit) + Vector((0, 0, math.sin(b) * 0.034 * unit)))
                uvs.append((k / sides, i / turns * 9))
                if i:
                    m = (i - 1) * sides
                    quads.append((m + k, m + (k + 1) % sides, m + sides + (k + 1) % sides, m + sides + k))
        made.append(sew(rig, "Cachecol", rings, quads, uvs, skin, lambda p: {"mixamorig:Neck": 0.6, "mixamorig:Spine2": 0.4}))
    if "beanie" in gear:
        import math
        skin = weave(name + "_gorro", gear["beanie"], ribs=20)
        top = max(p.z for p, m in zip(points, main) if "Head" in m)
        skull = part("Head")
        brow = top - 0.098 * unit
        middle = Vector((0, sum(p.y for p, m in zip(points, main) if "Head" in m and p.z > brow) / max(1, sum(1 for p, m in zip(points, main) if "Head" in m and p.z > brow)), 0))
        # O cabelo que não cabe no gorro sai.
        import bmesh
        for obj in meshes:
            if any(w in obj.name.lower() for w in ("short", "long", "pony", "braid", "bob", "afro")):
                shape = bmesh.new()
                shape.from_mesh(obj.data)
                inside = [v for v in shape.verts if (obj.matrix_world @ v.co).z > brow - 0.004 * unit
                          or (obj.matrix_world @ v.co).z > brow - 0.06 * unit and (obj.matrix_world @ v.co).y < middle.y - 0.03 * unit]
                bmesh.ops.delete(shape, geom=inside, context="VERTS")
                shape.to_mesh(obj.data)
                shape.free()
        dome, uvs, quads = [], [], []
        turns, rows = 36, 12
        for j in range(rows + 1):
            v = j / rows
            # Dobra na barra, e folga no alto.
            z = brow - 0.012 * unit + v * (top - brow + 0.02 * unit)
            for i in range(turns):
                a = math.tau * i / turns
                way = Vector((math.cos(a), math.sin(a), 0))
                at = Vector((middle.x, middle.y, min(z, top - 0.012 * unit)))
                hit = skull.ray_cast(at + way * 0.2 * unit, -way, 0.2 * unit)
                fat = 0.2 * unit - hit[3] if hit[0] else 0.0
                puff = (0.022 if j < 3 else 0.015) * unit
                close = math.sqrt(max(0.0, 1 - max(0.0, (v - 0.55) / 0.45) ** 2.4))
                lift = -0.012 * unit * math.sin(a) if j < 3 else 0
                dome.append(Vector((at.x, at.y, z + lift)) + way * max(0.002, (max(fat, 0.05 * unit) + puff) * close))
                uvs.append((i / turns * 3, v * 2))
                if j:
                    m = (j - 1) * turns
                    quads.append((m + i, m + (i + 1) % turns, m + turns + (i + 1) % turns, m + turns + i))
        made.append(sew(rig, "Gorro", dome, quads, uvs, skin, lambda p: {"mixamorig:Head": 1.0}))
    return made


def nurse(rig, meshes, name):
    """Avental de enfermeira: peitilho, saia e alças, numa malha regular, com a borda lisa e virada."""
    import math
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    points, faces, weights = dressed(rig, meshes)
    main = [max(w, key=w.get).split(":")[-1] if w else "" for w in weights]
    tree = BVHTree.FromPolygons(points, [f for f in faces if all("Arm" not in main[i] and "Hand" not in main[i] and "Head" not in main[i] for i in f)])
    bone = lambda b: rig.matrix_world @ rig.data.bones["mixamorig:" + b].head_local
    unit = (max(p.z for p in points) - min(p.z for p in points)) / 1.7
    hips, neck = bone("Hips"), bone("Neck")
    skin = weave(name + "_avental", (0.62, 0.60, 0.54))

    def near(p):
        face = tree.find_nearest(p)[2]
        total = {}
        for i in faces_used[face]:
            for b, w in weights[i].items():
                total[b] = total.get(b, 0) + w
        best = sorted(total.items(), key=lambda e: -e[1])[:4]
        whole = sum(w for _, w in best) or 1.0
        return {b: w / whole for b, w in best}

    faces_used = [f for f in faces if all("Arm" not in main[i] and "Hand" not in main[i] and "Head" not in main[i] for i in f)]

    def panel(title, top, low, wide, across, rows, lift):
        """wide(v) dá a meia largura; a frente se acha por raio, e a borda dobra para dentro."""
        depth = []
        for j in range(rows + 1):
            z = top + (low - top) * j / rows
            line = []
            for i in range(across + 1):
                u = 2 * i / across - 1
                x = hips.x + u * wide(j / rows)
                hit = tree.ray_cast(Vector((x, hips.y - unit, z)), Vector((0, 1, 0)), 2 * unit)
                line.append(hit[0].y if hit[0] else None)
            known = [y for y in line if y is not None]
            line = [y if y is not None else (max(known) if known else hips.y) for y in line]
            depth.append(line)
        for _ in range(7):
            old = [l[:] for l in depth]
            for j in range(rows + 1):
                for i in range(across + 1):
                    around = [old[a][b] for a, b in ((j - 1, i), (j + 1, i), (j, i - 1), (j, i + 1)) if 0 <= a <= rows and 0 <= b <= across]
                    depth[j][i] = min(old[j][i], (old[j][i] + sum(around) / len(around)) / 2)
        pts, uvs, quads = [], [], []
        for j in range(-1, rows + 2):
            for i in range(-1, across + 2):
                jj, ii = min(max(j, 0), rows), min(max(i, 0), across)
                edge = i in (-1, across + 1) or j in (-1, rows + 1)
                u = 2 * ii / across - 1
                z = top + (low - top) * jj / rows
                fold = 0.004 * unit * math.sin(u * 9) * (jj / rows)
                pts.append(Vector((hips.x + u * wide(jj / rows), depth[jj][ii] - (0.002 if edge else lift) * unit - fold, z)))
                uvs.append((u * 1.5, jj / rows * 3))
        wideness = across + 3
        for j in range(rows + 2):
            for i in range(across + 2):
                k = j * wideness + i
                quads.append((k, k + 1, k + wideness + 1, k + wideness))
        return sew(rig, title, pts, quads, uvs, skin, near)

    waist = hips.z + 0.10 * unit
    chest = neck.z - 0.13 * unit
    made = [panel("Peitilho", chest, waist, lambda v: (0.085 + 0.03 * v) * unit, 18, 16, 0.011),
            panel("Saia", waist + 0.012 * unit, hips.z - 0.30 * unit, lambda v: (0.145 + 0.035 * v) * unit, 30, 24, 0.013),
            panel("Cos", waist + 0.03 * unit, waist - 0.012 * unit, lambda v: 0.15 * unit, 30, 3, 0.017)]
    for s in (-1, 1):
        # Alça, do peitilho ao ombro.
        pts, uvs, quads = [], [], []
        steps = 14
        for j in range(steps + 1):
            v = j / steps
            x = hips.x + s * (0.073 + 0.012 * v) * unit
            z = chest - 0.01 * unit + v * (neck.z - chest + 0.05 * unit)
            at = []
            for side in (-1, 1):
                hit = tree.ray_cast(Vector((x + side * 0.013 * unit, hips.y - unit, z)), Vector((0, 1, 0)), 2 * unit)
                at.append(hit[0] if hit[0] else None)
            if None in at:
                break
            for side, p in zip((-1, 1), at):
                pts.append(p + Vector((0, -0.010 * unit, 0)))
                uvs.append((0.2 * side, v * 2))
            if j:
                k = len(pts) - 4
                quads.append((k, k + 1, k + 3, k + 2))
        if quads:
            made.append(sew(rig, "Alca%d" % s, pts, quads, uvs, skin, near))
    return made


def asset(folder, name, ext="mhclo"):
    return os.path.join(ASSETS, folder, name, name + "." + ext)


# Onde fica cada peça na textura da roupa (u0, u1, v0, v1): calça, e a camisa por baixo do casaco.
CUTS = {
    "male_casualsuit01": ([(0.35, 0.71, 0.0, 1.0)], []),
    "male_casualsuit02": ([(0.0, 0.385, 0.0, 0.592), (0.40, 0.785, 0.0, 0.592)], []),
    "male_casualsuit03": ([(0.05, 0.445, 0.405, 1.0), (0.445, 0.83, 0.415, 1.0)], []),
    "male_casualsuit05": ([(0.0, 0.30, 0.0, 0.44), (0.31, 0.60, 0.0, 0.44)],
        [(0.58, 0.69, 0.70, 1.0), (0.84, 0.96, 0.45, 0.75), (0.61, 0.80, 0.37, 0.45), (0.0, 0.21, 0.78, 0.825)]),
    "female_elegantsuit01": ([(0.0, 0.145, 0.478, 0.84), (0.145, 0.795, 0.455, 0.84)], []),
}
# nome -> (casaco ou camisa, calça ou saia, camisa de baixo, quanto fica das listras)
OUTFITS = {
    "c4_lurdes": ((0.44, 0.20, 0.17), (0.20, 0.17, 0.16), None, 0.08),
    "c4_moraes": ((0.19, 0.23, 0.30), (0.13, 0.15, 0.19), None, 0.15),
    "c4_evaristo": ((0.21, 0.25, 0.28), (0.22, 0.20, 0.17), (0.50, 0.46, 0.38), 0.2),
    "c4_jonas": ((0.20, 0.25, 0.29), (0.19, 0.22, 0.28), (0.48, 0.45, 0.38), 0.25),
    "c4_rosalia": ((0.13, 0.13, 0.145), (0.11, 0.11, 0.12), None, 0.06),
    "c4_graca": ((0.27, 0.33, 0.35), (0.19, 0.20, 0.22), None, 0.05),
    "c4_irene": ((0.15, 0.15, 0.17), (0.12, 0.12, 0.135), None, 0.05),
    "c4_nico": ((0.30, 0.285, 0.24), (0.17, 0.18, 0.21), None, 0.6),
    "c4_vilma": ((0.27, 0.31, 0.25), (0.17, 0.16, 0.14), None, 0.08),
    "c3_dalva": ((0.43, 0.50, 0.53), (0.22, 0.26, 0.30), None, 0.10),
    "c3_ivone": ((0.37, 0.13, 0.12), (0.20, 0.23, 0.28), (0.55, 0.50, 0.42), 0.12),
    "c3_rubens": ((0.25, 0.32, 0.40), (0.24, 0.21, 0.18), None, 0.9),
    "c3_amadeu": ((0.25, 0.28, 0.29), (0.21, 0.20, 0.18), (0.42, 0.38, 0.31), 0.3),
    "c3_neide": ((0.35, 0.37, 0.30), (0.23, 0.26, 0.31), None, 0.07),
    "c3_lia": ((0.60, 0.45, 0.14), (0.25, 0.29, 0.36), (0.50, 0.49, 0.45), 0.25),
    "c3_tino": ((0.47, 0.23, 0.16), (0.27, 0.29, 0.33), None, 0.0),
    "c3_couto": ((0.43, 0.36, 0.23), (0.19, 0.18, 0.17), None, 0.9),
    "c3_osorio": ((0.37, 0.39, 0.40), (0.24, 0.24, 0.24), None, 0.3),
}


def outfit(image, name, suit):
    """Cada peça com a sua cor, pela região da textura: nada do casaco vaza para a calça."""
    import numpy as np
    coat, legs, under, stripes = OUTFITS[name]
    flat = np.empty(len(image.pixels), np.float32)
    image.pixels.foreach_get(flat)
    w, h = image.size
    full = flat.reshape(h, w, 4)
    rgb = full[..., :3]
    y, x = np.mgrid[0:h, 0:w]
    u, v = (x + 0.5) / w, (y + 0.5) / h
    inside = lambda boxes: np.any([(u >= a) & (u <= b) & (v >= c) & (v <= d) for a, b, c, d in boxes], axis=0) if boxes else np.zeros((h, w), bool)
    low = inside(CUTS[suit][0])
    if suit == "male_casualsuit03":
        # A gola e os punhos listrados moram entre as pernas da calça: a cor separa.
        red = rgb[..., 0] - rgb[..., 2] * 0.97
        red = np.where(rgb @ np.array([0.3, 0.6, 0.1], np.float32) < 0.14, 0.2, red)
        for axis in (0, 1):
            total = np.cumsum(np.pad(red, [(25, 25) if a == axis else (0, 0) for a in (0, 1)], mode="edge"), axis=axis)
            red = (np.take(total, np.arange(50, total.shape[axis]), axis) - np.take(total, np.arange(0, total.shape[axis] - 50), axis)) / 50
        low &= red < 0.03
    below = inside(CUTS[suit][1]) & ~low
    light = rgb @ np.array([0.3, 0.6, 0.1], np.float32)
    worn = 1.0 + 0.10 * np.sin(u * 23 + 3 * np.sin(v * 17)) * np.sin(v * 19 + 2 * np.sin(u * 13))
    for where, color, keep in ((low, legs, 0.55), (below, under, stripes), (~low & ~below, coat, stripes if suit != "male_casualsuit05" else 0.9)):
        if color is None:
            continue
        cloth = where & (light > 0.02)
        ratio = np.clip(light / max(float(np.median(light[cloth])), 0.03), 0.0, 2.2)
        shade = np.clip(1.0 + (ratio - 1.0) * keep, 0.35, 1.5) * worn
        shade[~cloth & where] = 1.0
        rgb[where] = np.clip(np.array(color, np.float32) * shade[where][:, None], 0, 1)
    full[..., 3] = 1.0
    image.pixels.foreach_set(full.ravel())


def strands(image, color):
    """Tinge o cabelo sem estourar os fios claros."""
    import numpy as np
    flat = np.empty(len(image.pixels), np.float32)
    image.pixels.foreach_get(flat)
    flat = flat.reshape(-1, 4)
    light = flat[:, :3] @ np.array([0.3, 0.6, 0.1], np.float32)
    shown = flat[:, 3] > 0.5
    shade = np.clip(light / max(float(np.median(light[shown])), 0.03), 0.35, 1.9) ** 0.7
    flat[:, :3] = np.clip(np.array(color, np.float32) * shade[:, None], 0, 1)
    image.pixels.foreach_set(flat.ravel())


def mane(rig, body, hairs, name):
    """Miolo fechado e fosco por dentro do cabelo crespo: os fios de fábrica ficam só na borda."""
    import math
    from mathutils import Vector
    points = [hairs.matrix_world @ v.co for v in hairs.data.vertices]
    low, high = (Vector([f(p[k] for p in points) for k in range(3)]) for f in (min, max))
    skull = [body.matrix_world @ v.co for v in body.data.vertices]
    top = max(p.z for p in skull)
    tall = top - min(p.z for p in skull)
    brow = min(p.y for p in skull if p.z > top - 0.06 * tall)
    half = (high - low) / 2
    middle = (low + high) / 2
    pts, uvs, quads = [], [], []
    rows, around = 64, 84
    for j in range(rows + 1):
        for i in range(around + 1):
            a, t = 2 * math.pi * (i % around) / around, math.pi * j / rows
            d = Vector((math.sin(t) * math.cos(a), math.sin(t) * math.sin(a), math.cos(t)))
            curl = 0.9 + 0.022 * math.sin(d.x * 31 + 4 * d.z) * math.sin(d.y * 29) + 0.02 * math.sin(d.z * 37 + 5 * d.x)
            p = middle + Vector((d.x * half.x, d.y * half.y, d.z * half.z)) * curl
            # A linha da testa: nada desce na frente do rosto.
            line = top - (0.030 + 0.035 * min(1.0, abs(p.x - middle.x) / (0.05 * tall)) ** 2) * tall
            back = max(0.0, min(1.0, (line - p.z) / (0.012 * tall) + 0.5))
            back = back * back * (3 - 2 * back)
            p.y += max(0.0, brow + 0.052 * tall - p.y) * back
            pts.append(p)
            uvs.append((i / around * 6, j / rows * 4))
    for j in range(rows):
        for i in range(around):
            k = j * (around + 1) + i
            quads.append((k, k + around + 1, k + around + 2, k + 1))
    return sew(rig, "Miolo", pts, quads, uvs, weave(name + "_cabelo", (0.055, 0.042, 0.036)), lambda p: {"mixamorig:Head": 1.0})


def tint(image, color, keep_jeans=False):
    """Repinta pela luminância: tira o azul de fábrica e as listras continuam."""
    pixels = list(image.pixels)
    mean = 0.0
    count = 0
    for i in range(0, len(pixels), 4):
        if pixels[i + 3] > 0.5:
            mean += 0.3 * pixels[i] + 0.6 * pixels[i + 1] + 0.1 * pixels[i + 2]
            count += 1
    mean = max(mean / max(count, 1), 0.05)
    for i in range(0, len(pixels), 4):
        light = (0.3 * pixels[i] + 0.6 * pixels[i + 1] + 0.1 * pixels[i + 2]) / mean
        if keep_jeans and pixels[i + 2] > pixels[i] * 1.18:
            # Jeans continua jeans, só mais gasto e escuro.
            for k in range(3):
                pixels[i + k] = pixels[i + k] * 0.45 + 0.05 * light
            continue
        for k in range(3):
            pixels[i + k] = min(1.0, color[k] * light)
    image.pixels = pixels


for name, gender, age, weight, race, skin, hair, hair_color, suit, suit_color, jeans, shoes in CASTS[sys.argv[4] if len(sys.argv) > 4 else "porto_amaro"]:
    if os.path.exists(os.path.join(OUT, name + ".glb")):
        continue
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj)
    bpy.ops.outliner.orphans_purge(do_recursive=True)
    macro = TargetService.get_default_macro_info_dict()
    macro.update(gender=gender, age=age, weight=weight, muscle=0.5, height=0.5, proportions=0.55)
    macro["race"] = {key: 1.0 if key == race else 0.0 for key in ("caucasian", "african", "asian")}
    body = HumanService.create_human(macro_detail_dict=macro, detailed_helpers=True)
    rig = HumanService.add_builtin_rig(body, "mixamo")
    HumanService.set_character_skin(asset("skins", skin, "mhmat"), body, skin_type="GAMEENGINE")
    parts = [("Eyes", os.path.join(ASSETS, "eyes", "low-poly", "low-poly.mhclo"), None),
             ("Eyebrows", asset("eyebrows", BROWS.get(name, "eyebrow001")), None),
             ("Hair", asset("hair", hair), hair_color),
             ("Clothes", asset("clothes", suit), suit_color),
             ("Clothes", asset("clothes", shoes), (0.13, 0.11, 0.095) if name.startswith(("c3_", "c4_")) and shoes == "shoes05" else None)]
    if name in HATS:
        parts.append(("Clothes", asset("clothes", HATS[name][0]), HATS[name][1]))
    keep = {suit_color: jeans}
    for kind, path, color in parts:
        before = set(bpy.data.images)
        HumanService.add_mhclo_asset(path, body, asset_type=kind, subdiv_levels=0, material_type="GAMEENGINE")
        if color:
            for image in set(bpy.data.images) - before:
                if "diffuse" in image.name.lower():
                    if name in OUTFITS and color == suit_color:
                        outfit(image, name, suit)
                    elif name.startswith(("c3_", "c4_")) and (kind == "Hair" or suit == "male_worksuit01" and color == suit_color):
                        strands(image, color)
                    else:
                        tint(image, color, keep.get(color, False))
                    image.pack()
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    for obj in meshes:
        bpy.context.view_layer.objects.active = obj
        for other in bpy.context.selected_objects:
            other.select_set(False)
        obj.select_set(True)
        if obj.data.shape_keys:
            bpy.ops.object.shape_key_remove(all=True, apply_mix=True)
        for modifier in [m for m in obj.modifiers if m.type != "ARMATURE"]:
            bpy.ops.object.modifier_apply(modifier=modifier.name)
    if name in APRONS:
        # Avental: a frente da própria roupa, um dedo para fora, com os pesos dela.
        dress = next(o for o in meshes if suit in o.name)
        cloth = dress.copy()
        cloth.data = dress.data.copy()
        cloth.name = "Avental"
        bpy.context.collection.objects.link(cloth)
        import bmesh
        shape = bmesh.new()
        shape.from_mesh(cloth.data)
        shape.normal_update()
        tall = [v.co.z for v in body.data.vertices]
        low, high = min(tall), max(tall)
        span = high - low
        side = 0.115 * span / 1.7
        gone = [f for f in shape.faces if f.normal.y > -0.15 or not low + 0.36 * span < f.calc_center_median().z < low + 0.76 * span
                or abs(f.calc_center_median().x) > side * (1.0 if f.calc_center_median().z > low + 0.6 * span else 1.65)]
        bmesh.ops.delete(shape, geom=gone, context="FACES")
        for vertex in shape.verts:
            vertex.co += vertex.normal * 0.007 * span
        shape.to_mesh(cloth.data)
        shape.free()
        linen = bpy.data.materials.new("Avental")
        linen.use_nodes = True
        node = linen.node_tree.nodes["Principled BSDF"]
        node.inputs["Base Color"].default_value = (*APRONS[name], 1.0)
        node.inputs["Roughness"].default_value = 0.95
        linen.use_backface_culling = False
        cloth.data.materials.clear()
        cloth.data.materials.append(linen)
        meshes.append(cloth)
    if name == "c3_dalva":
        meshes += nurse(rig, meshes, name)
    if name in ("c3_lia", "c3_ivone", "c4_graca"):
        # A franja de Lia sobe da vista, e o cabelo de Ivone ganha volume.
        from mathutils import Vector
        hairs = next(o for o in meshes if hair in o.name)
        skull = [body.matrix_world @ v.co for v in body.data.vertices]
        top = max(p.z for p in skull)
        tall = top - min(p.z for p in skull)
        head = [p for p in skull if p.z > top - 0.13 * tall]
        middle = sum(head, Vector()) / len(head)
        front = min(p.y for p in head)
        back = hairs.matrix_world.inverted()
        brow = top - (0.052 if name == "c3_lia" else 0.0) * tall
        for v in hairs.data.vertices:
            p = hairs.matrix_world @ v.co
            if name == "c3_lia":
                face = max(0.0, min(1.0, (middle.y - p.y) / (middle.y - front) * 1.5 - 0.35))
                if p.z < brow and face > 0:
                    p.z += (brow + (p.z - brow) * 0.06 - p.z) * min(1.0, face * 1.6)
            else:
                p = middle + Vector(((p.x - middle.x) * 1.34, (p.y - middle.y) * (1.34 if p.y > middle.y else 1.06), (p.z - middle.z) * 1.26))
            v.co = back @ p
        if name in ("c3_ivone", "c4_graca"):
            meshes.append(mane(rig, body, hairs, name))
    if name == "c3_lia":
        # A trança cai por fora do casaco, não por dentro.
        nape = (rig.matrix_world @ rig.data.bones["mixamorig:Neck"].head_local).z
        for v in hairs.data.vertices:
            p = hairs.matrix_world @ v.co
            if p.y > middle.y and p.z < nape + 0.05 * tall:
                p.y += 0.030 * tall * min(1.0, (nape + 0.05 * tall - p.z) / (0.06 * tall))
                v.co = back @ p
    if name == "c3_dalva":
        # O cós da saia entra por baixo da blusa.
        dress = next(o for o in meshes if suit in o.name)
        part = list(range(len(dress.data.vertices)))
        def chief(i):
            while part[i] != i:
                part[i] = part[part[i]]
                i = part[i]
            return i
        for e in dress.data.edges:
            part[chief(e.vertices[0])] = chief(e.vertices[1])
        spots = [dress.matrix_world @ v.co for v in dress.data.vertices]
        hem = min(range(len(spots)), key=lambda i: spots[i].z)
        skirt = [i for i in range(len(spots)) if chief(i) == chief(hem)]
        blouse = min(spots[i].z for i in range(len(spots)) if chief(i) != chief(hem))
        center = sum((spots[i] for i in skirt), spots[0] * 0) / len(skirt)
        for i in skirt:
            p = spots[i]
            if p.z > blouse - 0.01:
                part_in = min(1.0, (p.z - blouse + 0.01) / 0.03) * 0.09
                p.x += (center.x - p.x) * part_in
                p.y += (center.y - p.y) * part_in
                dress.data.vertices[i].co = dress.matrix_world.inverted() @ p
    if name in GEAR:
        meshes += winter(rig, body, meshes, GEAR[name], name)
    if name in ("c3_amadeu", "c3_tino"):
        # O cabelo assenta debaixo do gorro.
        hairs = next(o for o in meshes if hair in o.name)
        skull = [body.matrix_world @ v.co for v in body.data.vertices]
        top = max(p.z for p in skull)
        tall = top - min(p.z for p in skull)
        crown = [p for p in skull if p.z > top - 0.09 * tall]
        middle = sum(crown, crown[0] * 0) / len(crown)
        for obj, line, keep_out in ((hairs, 0.055, 0.84), (body, 0.035, 0.93)):
            for v in obj.data.vertices:
                p = obj.matrix_world @ v.co
                if p.z > top - line * tall:
                    v.co = obj.matrix_world.inverted() @ middle.lerp(p, keep_out)
    for finger in ("Ring", "Pinky"):
        names = [b for b in STUMPS.get(name, []) if finger in b]
        if not names:
            continue
        joint = rig.matrix_world @ rig.data.bones["mixamorig:" + names[0]].head_local
        for obj in meshes:
            groups = {g.index for g in obj.vertex_groups if g.name.split(":")[-1] in names}
            inverse = obj.matrix_world.inverted()
            for vertex in obj.data.vertices:
                share = sum(g.weight for g in vertex.groups if g.group in groups)
                if share > 0.3:
                    here = obj.matrix_world @ vertex.co
                    # Ponta arredondada: guarda um oitavo da forma.
                    vertex.co = inverse @ joint.lerp(here, 0.12)
    if name in AMPUTATED:
        side = AMPUTATED[name]
        elbow, wrist = (rig.matrix_world @ rig.data.bones["mixamorig:" + side + b].head_local for b in ("ForeArm", "Hand"))
        along = wrist - elbow
        for obj in meshes:
            skin_of = obj == body
            groups = {g.index for g in obj.vertex_groups if g.name.split(":")[-1].startswith((side + "ForeArm", side + "Hand"))}
            inverse = obj.matrix_world.inverted()
            # A mão e o punho saem de vez.
            import bmesh
            shape = bmesh.new()
            shape.from_mesh(obj.data)
            gone = []
            for v in shape.verts:
                off = obj.matrix_world @ v.co - elbow
                far = off.dot(along) / along.length_squared
                if far > 0.55 and (off - along * far).length < 1.1 * along.length:
                    gone.append(v)
            bmesh.ops.delete(shape, geom=gone, context="VERTS")
            shape.to_mesh(obj.data)
            shape.free()
            for vertex in obj.data.vertices:
                here = obj.matrix_world @ vertex.co
                far = (here - elbow).dot(along) / along.length_squared
                beyond = far > 0.3 and (here - elbow - along * far).length < 0.5 * along.length
                if not beyond and sum(g.weight for g in vertex.groups if g.group in groups) < 0.3:
                    continue
                axis = elbow + along * far
                stop = 0.26 if skin_of else 0.5
                # Depois do coto, tudo recolhe para o eixo.
                thin = max(0.0, 1 - max(0.0, far - stop * 0.55) / (stop * 0.45)) ** 0.5 if skin_of else max(0.3, 1 - max(0.0, far) * 1.5)
                spot = elbow + along * min(far, stop) + (here - axis) * thin
                vertex.co = inverse @ spot
    if name in TONE:
        import numpy as np
        for image in bpy.data.images:
            if "skinned" in image.name.lower() and "diffuse" in image.name.lower() or "asian" in image.name.lower() and "diffuse" in image.name.lower():
                flat = np.empty(len(image.pixels), np.float32)
                image.pixels.foreach_get(flat)
                flat = flat.reshape(-1, 4)
                usual = np.median(flat[:, :3], axis=0)
                print("pele", name, image.name, (usual * 255).round())
                # Lábio, unha e palma acompanham a pele, sem virar mancha clara.
                flat[:, :3] = np.clip(np.array(TONE[name], np.float32) / 255 * (flat[:, :3] / usual) ** (0.62 if usual[0] < 0.5 else 1.0), 0, 0.92)
                image.pixels.foreach_set(flat.ravel())
                image.pack()
    if name in ("c2_zulmira", "c2_lauro"):
        # A pele de fábrica puxa demais para o vermelho.
        import numpy as np
        for image in bpy.data.images:
            if "african" in image.name.lower() and "diffuse" in image.name.lower():
                flat = np.empty(len(image.pixels), np.float32)
                image.pixels.foreach_get(flat)
                flat = flat.reshape(-1, 4)
                gray = flat[:, :3] @ np.array([0.34, 0.5, 0.16], np.float32)
                flat[:, :3] = flat[:, :3] * 0.4 + gray[:, None] * np.array([1.2, 0.92, 0.74], np.float32) * 0.6
                image.pixels.foreach_set(flat.ravel())
                image.pack()
    for image in bpy.data.images:
        side = 512 if any(w in image.name.lower() for w in ("normal", "ao", "eye", "shoe", "brow")) else 1024
        if image.size[0] > side:
            image.scale(side, side)
            image.pack()
    # O MPFB exporta tudo como mistura alfa: a ordem de desenho quebra. Pele e
    # roupa ficam opacas; cabelo e sobrancelha, recortados.
    for material in bpy.data.materials:
        if not material.use_nodes or material.name.startswith(("c2_", "c3_", "c4_")):
            continue
        tree = material.node_tree
        for node in [n for n in tree.nodes if n.type == "BSDF_PRINCIPLED"]:
            alpha = node.inputs["Alpha"]
            source = alpha.links[0].from_socket if alpha.links else None
            for link in list(alpha.links):
                tree.links.remove(link)
            alpha.default_value = 1.0
            strand = any(w in material.name.lower() for w in ("short", "bob", "long", "ponytail", "braid", "afro", "brow"))
            if name.startswith(("c3_", "c4_")):
                # Nada brilha como plástico: pele e pano foscos, cabelo quase.
                for entry, value in (("Roughness", 0.72 if strand else 0.85), ("Metallic", 0.0), ("Specular IOR Level", 0.25)):
                    for link in list(node.inputs[entry].links):
                        tree.links.remove(link)
                    node.inputs[entry].default_value = value
            if strand and source is not None:
                cut = tree.nodes.new("ShaderNodeMath")
                cut.operation = "GREATER_THAN"
                cut.inputs[1].default_value = 0.35
                tree.links.new(source, cut.inputs[0])
                tree.links.new(cut.outputs[0], alpha)
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB",
        export_animations=False, export_morph=False, export_image_format="WEBP", export_image_quality=85, export_yup=True)
    print("OK", name, os.path.getsize(os.path.join(OUT, name + ".glb")),
          [(o.name, len(o.data.vertices)) for o in meshes])

# O bpy como módulo às vezes não encerra sozinho depois de exportar.
sys.stdout.flush()
os._exit(0)
