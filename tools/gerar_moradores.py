"""Gera moradores com MPFB (assets CC0 do MakeHuman).
uso: python gerar_moradores.py <mpfb.zip> <pasta dos assets> <pasta de saída> [porto_amaro|barro_preto|remanso|vale|sao_bras]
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
# Falanges que faltam: os vértices recolhem para a junta e viram coto.
STUMPS = {"c1_caio": ["LeftHandRing2", "LeftHandRing3", "LeftHandPinky2", "LeftHandPinky3"]}
HATS = {"c1_norberto": ("fedora01", (0.12, 0.09, 0.06))}
APRONS = {"c1_cida": (0.46, 0.43, 0.37)}
CASTS = {"sao_bras": SAO_BRAS, "porto_amaro": PEOPLE, "barro_preto": BARRO_PRETO, "remanso": REMANSO, "vale": VALE}


def asset(folder, name, ext="mhclo"):
    return os.path.join(ASSETS, folder, name, name + "." + ext)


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
             ("Eyebrows", asset("eyebrows", "eyebrow001"), None),
             ("Hair", asset("hair", hair), hair_color),
             ("Clothes", asset("clothes", suit), suit_color),
             ("Clothes", asset("clothes", shoes), None)]
    if name in HATS:
        parts.append(("Clothes", asset("clothes", HATS[name][0]), HATS[name][1]))
    keep = {suit_color: jeans}
    for kind, path, color in parts:
        before = set(bpy.data.images)
        HumanService.add_mhclo_asset(path, body, asset_type=kind, subdiv_levels=0, material_type="GAMEENGINE")
        if color:
            for image in set(bpy.data.images) - before:
                if "diffuse" in image.name.lower():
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
    for image in bpy.data.images:
        side = 512 if any(w in image.name.lower() for w in ("normal", "ao", "eye", "shoe", "brow")) else 1024
        if image.size[0] > side:
            image.scale(side, side)
            image.pack()
    # O MPFB exporta tudo como mistura alfa: a ordem de desenho quebra. Pele e
    # roupa ficam opacas; cabelo e sobrancelha, recortados.
    for material in bpy.data.materials:
        if not material.use_nodes:
            continue
        tree = material.node_tree
        for node in [n for n in tree.nodes if n.type == "BSDF_PRINCIPLED"]:
            alpha = node.inputs["Alpha"]
            source = alpha.links[0].from_socket if alpha.links else None
            for link in list(alpha.links):
                tree.links.remove(link)
            alpha.default_value = 1.0
            strand = any(w in material.name.lower() for w in ("short", "bob", "long", "ponytail", "braid", "brow"))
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
