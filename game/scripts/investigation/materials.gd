## Materiais com relevo para as peças da investigação, com e sem o cache do editor.
extends RefCounted

const DIR := "res://assets/textures/"

static var _textures: Dictionary = {}


static func texture(file: String) -> Texture2D:
	if not _textures.has(file):
		var path := DIR + file
		var found: Texture2D = null
		var has_source := FileAccess.file_exists(path)
		if ResourceLoader.exists(path) and (not has_source or DirAccess.dir_exists_absolute("res://.godot/imported")):
			found = ResourceLoader.load(path) as Texture2D
		if found == null and has_source:
			var image := Image.load_from_file(path)
			if image != null and not image.is_empty():
				image.generate_mipmaps(file.ends_with("_normal.jpg"))
				found = ImageTexture.create_from_image(image)
		_textures[file] = found
	return _textures[file]


## Conjunto PBR `set_name` tingido, projetado nos três eixos.
static func pbr(set_name: String, tint: Color, tiling: float, albedo := true) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.94
	if albedo:
		material.albedo_texture = texture(set_name + "_albedo.jpg")
	material.normal_texture = texture(set_name + "_normal.jpg")
	material.normal_enabled = material.normal_texture != null
	material.uv1_triplanar = true
	material.uv1_scale = Vector3.ONE * tiling
	return material
