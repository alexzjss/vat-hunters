extends RefCounted

## Aplica nos caçadores o shader de pele. Marca na cor de cada vértice o quanto ele
## pertence à cabeça, para o shader não confundir o couro da jaqueta com pele.

const SkinShader := preload("res://shaders/hunter_skin.gdshader")


static func apply(body: Node3D) -> void:
	for node: Node in body.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var original := mesh.get_active_material(0) as BaseMaterial3D
		var bones := mesh.get_node_or_null(mesh.skeleton) as Skeleton3D
		if original == null or mesh.skin == null or bones == null or original.albedo_texture == null:
			continue
		var head := _head_binds(mesh.skin, bones)
		var arrays := mesh.mesh.surface_get_arrays(0)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		if head.is_empty() or indices.is_empty():
			continue
		var per := indices.size() / points.size()
		var colours := PackedColorArray()
		colours.resize(points.size())
		for i in range(points.size()):
			var sum := 0.0
			for k in range(per):
				if head.has(indices[i * per + k]):
					sum += weights[i * per + k]
			colours[i] = Color(sum, 0, 0, 1)
		arrays[Mesh.ARRAY_COLOR] = colours
		var copy := ArrayMesh.new()
		copy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
			Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if per == 8 else 0)
		copy.surface_set_material(0, original)
		mesh.mesh = copy
		var skin := ShaderMaterial.new()
		skin.shader = SkinShader
		skin.set_shader_parameter("albedo_tex", original.albedo_texture)
		if original.normal_enabled:
			skin.set_shader_parameter("normal_tex", original.normal_texture)
		if original.roughness_texture != null:
			skin.set_shader_parameter("orm_tex", original.roughness_texture)
		mesh.material_override = skin


static func _head_binds(skin: Skin, bones: Skeleton3D) -> Dictionary:
	var out := {}
	for i in range(skin.get_bind_count()):
		var name := str(skin.get_bind_name(i))
		if name.is_empty() and skin.get_bind_bone(i) >= 0:
			name = bones.get_bone_name(skin.get_bind_bone(i))
		if name.contains("Head"):
			out[i] = true
	return out
