## Veste a criatura: camisa, cabelo e lanterna de Tomás, ou o casaco de Davi. As peças foram
## moldadas sobre o mesmo esqueleto (tools/animacoes/tomas.py) e seguem os mesmos clipes.
extends RefCounted

const HeroModel := preload("res://scripts/hero_model.gd")
const BodyShader := preload("res://shaders/ghost_body.gdshader")

static var _both: Shader


## Devolve os materiais novos, para sumirem e se formarem junto com o corpo.
static func wear(skeleton: Skeleton3D, asset: String) -> Array[ShaderMaterial]:
	var skins: Array[ShaderMaterial] = []
	var model := HeroModel.load_model(asset)
	if model == null:
		return skins
	if _both == null:
		# Pano rasgado se vê dos dois lados.
		_both = Shader.new()
		_both.code = BodyShader.code.replace("cull_back", "cull_disabled")
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var from := mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
		if mesh.skin == null or from == null:
			continue
		var bound := Skin.new()
		for i in range(mesh.skin.get_bind_count()):
			var bone := String(mesh.skin.get_bind_name(i))
			if bone.is_empty():
				bone = from.get_bone_name(mesh.skin.get_bind_bone(i))
			bound.add_named_bind(bone, mesh.skin.get_bind_pose(i))
		mesh.owner = null
		mesh.get_parent().remove_child(mesh)
		skeleton.add_child(mesh)
		mesh.transform = Transform3D.IDENTITY
		mesh.skin = bound
		mesh.skeleton = NodePath("..")
		for surface in range(mesh.mesh.get_surface_count()):
			var old := mesh.get_active_material(surface) as BaseMaterial3D
			var skin := ShaderMaterial.new()
			skin.shader = _both
			skin.set_shader_parameter(&"albedo_tex", old.albedo_texture)
			skin.set_shader_parameter(&"tall", 1.0)
			skin.set_shader_parameter(&"frost", 0.2)
			var orm := Image.create(1, 1, false, Image.FORMAT_RGB8)
			orm.set_pixel(0, 0, Color(1.0, old.roughness, old.metallic))
			skin.set_shader_parameter(&"orm_tex", ImageTexture.create_from_image(orm))
			mesh.set_surface_override_material(surface, skin)
			skins.append(skin)
	model.free()
	return skins
