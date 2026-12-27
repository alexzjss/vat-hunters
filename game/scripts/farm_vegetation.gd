extends RefCounted

const GLTF_IMPORT_GENERATE_TANGENT_ARRAYS := 8


static func load_model(asset_name: String) -> Node3D:
	var path := "res://assets/models/" + asset_name + ".glb"
	var has_source := FileAccess.file_exists(path)
	if ResourceLoader.exists(path) and (not has_source or DirAccess.dir_exists_absolute("res://.godot/imported")):
		var scene := ResourceLoader.load(path) as PackedScene
		if scene != null:
			return scene.instantiate() as Node3D
	if has_source:
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		if document.append_from_file(path, state, GLTF_IMPORT_GENERATE_TANGENT_ARRAYS) == OK:
			return document.generate_scene(state) as Node3D
	return null


static func filter_foliage(node: Node3D) -> void:
	if node is MeshInstance3D and node.mesh != null:
		for i in range(node.mesh.get_surface_count()):
			var source := node.get_active_material(i) as StandardMaterial3D
			if source == null:
				continue
			var material := source.duplicate() as StandardMaterial3D
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if material.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				material.alpha_scissor_threshold = 0.42
				if RenderingServer.get_current_rendering_method() == "forward_plus":
					material.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
					material.alpha_antialiasing_edge = 0.50
			if material.resource_name.begins_with("fir_sapling_twigs"):
				material.backlight_enabled = true
				material.backlight = Color(0.06, 0.09, 0.03)
				if RenderingServer.get_current_rendering_method() == "forward_plus":
					material.subsurf_scatter_enabled = true
					material.subsurf_scatter_strength = 0.22
			node.set_surface_override_material(i, material)
	for child in node.get_children():
		if child is Node3D:
			filter_foliage(child)


static func mesh_bounds(node: Node3D, parent: Transform3D) -> AABB:
	var pose := parent * node.transform
	var bounds := AABB()
	var mesh := node as MeshInstance3D
	if mesh != null and mesh.mesh != null:
		bounds = pose * mesh.get_aabb()
	for child in node.get_children():
		if child is Node3D:
			var child_bounds := mesh_bounds(child, pose)
			if child_bounds.has_volume():
				bounds = bounds.merge(child_bounds) if bounds.has_volume() else child_bounds
	return bounds
