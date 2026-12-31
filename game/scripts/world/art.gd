## Texturas, materiais e modelos do mundo aberto. Lê do arquivo fonte quando não há
## cache do editor, como o resto do jogo.
extends RefCounted

const HeroModel := preload("res://scripts/hero_model.gd")
const TEXTURES := "res://assets/textures/"

## nome -> [arquivo, metros por repetição, cor, rugosidade, metálico]
const SKINS := {
	"siding": ["vila_siding", 2.2, "#b9b2a6", 0.9, 0.0],
	"siding_pale": ["vila_siding", 2.2, "#bdb7aa", 0.9, 0.0],
	"planks": ["old_planks", 1.8, "#c9beb0", 0.92, 0.0],
	"wood": ["farm_wood", 1.7, "#b8aa98", 0.9, 0.0],
	"wood_dark": ["farm_wood", 1.7, "#6d6053", 0.9, 0.0],
	"plaster": ["plaster", 2.4, "#d6cdbd", 0.93, 0.0],
	"plaster_green": ["plaster", 2.4, "#9fb0a0", 0.93, 0.0],
	"white": ["hosp_wall", 2.6, "#a39f95", 0.9, 0.0],
	"brick": ["brick", 1.8, "#a89a90", 0.9, 0.0],
	"whitewash": ["vila_whitewash", 2.4, "#c4bdb2", 0.92, 0.0],
	"stone": ["farm_stone", 2.0, "#8f8a82", 0.88, 0.0],
	"rubble": ["stone", 2.4, "#9a968f", 0.88, 0.0],
	"concrete": ["hosp_concrete", 3.0, "#c2bfb8", 0.9, 0.0],
	"concrete_dark": ["hosp_concrete", 3.0, "#85827c", 0.88, 0.0],
	"iron": ["world_iron", 1.6, "#a7a49e", 0.62, 0.35],
	"red_iron": ["world_rustred", 2.0, "#b9aaa2", 0.66, 0.2],
	"rust": ["hosp_rust", 1.5, "#8a6a52", 0.82, 0.25],
	"metal": ["metal", 1.0, "#74726d", 0.5, 0.7],
	"shingles": ["roof", 2.2, "#8d8a84", 0.92, 0.0],
	"tiles": ["vila_tiles", 2.0, "#8f8078", 0.9, 0.0],
	"floor": ["wood_floor", 1.8, "#8d7d6c", 0.85, 0.0],
	"tile_floor": ["hosp_floor", 2.0, "#a8a59a", 0.6, 0.0],
	"asphalt": ["world_asphalt", 4.0, "#5c5c5e", 0.9, 0.0],
	"cliff": ["world_cliff", 3.2, "#7f8d98", 0.93, 0.0],
	"cloth": ["hosp_fabric", 0.8, "#6b5a50", 1.0, 0.0],
}
const FLAT := {
	"black": ["#0b0b0c", 0.95, 0.0], "tar": ["#17171a", 0.9, 0.0], "chrome": ["#b9b6ae", 0.28, 0.9],
	"paint_red": ["#7d2a1e", 0.5, 0.1], "paint_cream": ["#9a8f76", 0.55, 0.05], "paint_blue": ["#33495a", 0.5, 0.1],
	"paint_yellow": ["#7d6427", 0.55, 0.1], "paint_green": ["#1c4a35", 0.45, 0.1], "paper": ["#d8cba8", 0.95, 0.0],
	"candle": ["#d9d0b8", 0.6, 0.0], "dirt": ["#3a2c20", 1.0, 0.0],
}

## Modelos cuja cor destoa da pedra fria do vale.
const TINTS := {"world/namaqualand_boulder_02": "#7d8a94", "world/rock_face_01": "#8f9aa2", "world/coast_rocks_01": "#8d959b", "rock_moss_set_01": "#a4aca4"}

static var _textures: Dictionary = {}
static var _skins: Dictionary = {}
static var _models: Dictionary = {}


static func texture(path: String) -> Texture2D:
	if not _textures.has(path):
		var found: Texture2D = null
		var source := FileAccess.file_exists(path)
		if ResourceLoader.exists(path) and (not source or DirAccess.dir_exists_absolute("res://.godot/imported")):
			found = ResourceLoader.load(path) as Texture2D
		if found == null and source:
			var image := Image.load_from_file(path)
			if image != null and not image.is_empty():
				image.generate_mipmaps(path.contains("_normal"))
				found = ImageTexture.create_from_image(image)
		_textures[path] = found
	return _textures[path]


static func map(name: String, kind := "albedo") -> Texture2D:
	return texture(TEXTURES + name + "_" + kind + ".jpg")


static func skin(name: String) -> StandardMaterial3D:
	if _skins.has(name):
		return _skins[name]
	var made := StandardMaterial3D.new()
	if SKINS.has(name):
		var look: Array = SKINS[name]
		made.albedo_color = Color(look[2])
		made.albedo_texture = map(look[0])
		made.normal_texture = map(look[0], "normal")
		made.normal_enabled = made.normal_texture != null
		made.roughness = look[3]
		made.metallic = look[4]
		made.uv1_triplanar = true
		made.uv1_world_triplanar = true
		made.uv1_scale = Vector3.ONE / float(look[1])
		made.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	elif FLAT.has(name):
		var look: Array = FLAT[name]
		made.albedo_color = Color(look[0])
		made.roughness = look[1]
		made.metallic = look[2]
	elif name == "glass":
		made.albedo_color = Color(0.05, 0.065, 0.075)
		made.roughness = 0.09
		made.metallic = 0.4
	elif name.begins_with("own:"):
		# Textura presa à peça, para o que se move.
		made = skin(name.trim_prefix("own:")).duplicate()
		made.uv1_world_triplanar = false
	elif name.begins_with("glow:"):
		made.albedo_color = Color(name.trim_prefix("glow:"))
		made.emission_enabled = true
		made.emission = made.albedo_color
		made.emission_energy_multiplier = 1.6
	else:
		push_error("Material desconhecido: " + name)
	_skins[name] = made
	return made


static func _tint(asset: String, model: Node3D) -> void:
	if model == null or not TINTS.has(asset):
		return
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		for i in range(piece.mesh.get_surface_count()):
			var skin := piece.get_active_material(i) as BaseMaterial3D
			if skin != null:
				skin = skin.duplicate() as BaseMaterial3D
				skin.albedo_color = Color(TINTS[asset])
				piece.set_surface_override_material(i, skin)


## Cópia de um modelo CC0, com a base no chão e centrado. `size` é a maior medida em
## metros (0 mantém a do arquivo).
static func prop(asset: String, size := 0.0) -> Node3D:
	if not _models.has(asset):
		var model := HeroModel.load_model(asset)
		_tint(asset, model)
		if model == null:
			push_warning("Modelo ausente: " + asset)
			model = Node3D.new()
		_models[asset] = [model, HeroModel.mesh_bounds(model)]
	var bounds: AABB = _models[asset][1]
	var holder := Node3D.new()
	var copy := (_models[asset][0] as Node3D).duplicate() as Node3D
	var ratio := size / maxf(0.001, bounds.get_longest_axis_size()) if size > 0.0 else 1.0
	var foot := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	copy.transform = Transform3D(Basis.from_scale(Vector3.ONE * ratio), -foot * ratio) * copy.transform
	holder.add_child(copy)
	return holder


## As malhas de um modelo, assentadas na origem: [[Mesh, Transform3D], ...].
static func parts(asset: String) -> Array:
	var out := []
	var model := HeroModel.load_model(asset)
	_tint(asset, model)
	if model == null:
		return out
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		var pose := Transform3D.IDENTITY
		var walk: Node = piece
		while walk != model.get_parent() and walk is Node3D:
			pose = (walk as Node3D).transform * pose
			walk = walk.get_parent()
		var mesh := piece.mesh
		for i in range(mesh.get_surface_count()):
			var active := piece.get_active_material(i)
			if active != null and active != mesh.surface_get_material(i):
				mesh.surface_set_material(i, active)
		var box := pose * mesh.get_aabb()
		pose.origin -= Vector3(box.get_center().x, box.position.y, box.get_center().z)
		out.append([mesh, pose])
	model.free()
	return out


## Solta modelos guardados, ao sair do mundo.
static func forget() -> void:
	for entry: Array in _models.values():
		(entry[0] as Node).free()
	_models.clear()
