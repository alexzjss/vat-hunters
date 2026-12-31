extends RefCounted

## Aplica no Maverick o shader que dá material a cada parte da cabine.

const Interior := preload("res://shaders/car_interior.gdshader")
const Seated := preload("res://scripts/cinematics/seated_hunter.gd")
const Art := preload("res://scripts/world/art.gd")


static func apply(car: Node3D, model: Node3D) -> void:
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var original := mesh.get_active_material(0) as BaseMaterial3D
		if original == null:
			continue
		var skin := ShaderMaterial.new()
		skin.shader = Interior
		skin.set_shader_parameter("car_from_mesh", Projection(Seated.relative(mesh, car)))
		skin.set_shader_parameter("paint", original.albedo_color)
		skin.set_shader_parameter("albedo_tex", original.albedo_texture)
		if original.normal_enabled:
			skin.set_shader_parameter("normal_tex", original.normal_texture)
		skin.set_shader_parameter("roughness", original.roughness)
		skin.set_shader_parameter("metallic", original.metallic)
		if original.roughness_texture != null:
			skin.set_shader_parameter("rough_tex", original.roughness_texture)
			skin.set_shader_parameter("rough_channel", _channel(original.roughness_texture_channel))
		if original.metallic_texture != null:
			skin.set_shader_parameter("metal_tex", original.metallic_texture)
			skin.set_shader_parameter("metal_channel", _channel(original.metallic_texture_channel))
		for pair: Array in [["leather_tex", "h_leather"], ["vinyl_tex", "h_vinyl"], ["carpet_tex", "h_carpet"],
				["fabric_tex", "h_fabric"], ["wood_tex", "wood"]]:
			skin.set_shader_parameter(pair[0], Art.texture("res://assets/ui/car/%s.png" % pair[1]))
		mesh.material_override = skin


static func _channel(index: int) -> Vector4:
	return [Vector4(1, 0, 0, 0), Vector4(0, 1, 0, 0), Vector4(0, 0, 1, 0), Vector4(0, 0, 0, 1),
		Vector4(0.333, 0.333, 0.333, 0)][index]
