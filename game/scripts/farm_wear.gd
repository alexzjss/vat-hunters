extends Node3D

const Terrain := preload("res://scripts/farm_terrain.gd")
const WearShader := preload("res://shaders/farm_wear.gdshader")
const Atmosphere := preload("res://scripts/farm_atmosphere.gd")
const PlanarReflection := preload("res://scripts/planar_reflection.gd")

var sky_reflection: Texture2D
var _puddle_centers := PackedVector3Array()
var _puddle_materials: Array[ShaderMaterial] = []


func puddle(center: Vector2, half_size: Vector2, seed: float, water_level := INF) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const GRID := 16
	for z in range(GRID + 1):
		for x in range(GRID + 1):
			var uv := Vector2(x, z) / GRID
			var at := center + (uv * 2.0 - Vector2.ONE) * half_size
			surface.set_uv(uv)
			var height := _puddle_height(at, water_level)
			surface.add_vertex(Vector3(at.x, height, at.y))
	for z in range(GRID):
		for x in range(GRID):
			var a := z * (GRID + 1) + x
			for index in [a, a + 1, a + GRID + 2, a, a + GRID + 2, a + GRID + 1]:
				surface.add_index(index)
	surface.generate_normals()
	_puddle_centers.append(Vector3(center.x, _puddle_height(center, water_level), center.y))
	_apply(surface.commit(), Vector3.ZERO, Vector3.ZERO, Color("#37352a"), true, seed)


func _puddle_height(at: Vector2, water_level: float) -> float:
	return Terrain.height_at(at.x, at.y) + 0.013 if is_inf(water_level) else water_level


func bind_planar_reflection() -> void:
	if _puddle_materials.is_empty() or not Atmosphere.forward_effects():
		return
	var reflection := PlanarReflection.new()
	reflection.puddle_centers = _puddle_centers
	add_child(reflection)
	for material in _puddle_materials:
		material.set_shader_parameter(&"planar_reflection", reflection.texture())
		material.set_shader_parameter(&"has_planar_reflection", true)


func stain(at: Vector3, size: Vector2, rotation_angle: Vector3, color: Color, seed: float) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	_apply(quad, at, rotation_angle, color, false, seed)


func _apply(mesh: Mesh, at: Vector3, angles: Vector3, color: Color, wet: bool, seed: float) -> void:
	var material := ShaderMaterial.new()
	material.shader = WearShader
	material.set_shader_parameter(&"wet", wet)
	material.set_shader_parameter(&"surface_color", color)
	material.set_shader_parameter(&"seed", seed)
	if wet and sky_reflection != null:
		material.set_shader_parameter(&"sky_reflection", sky_reflection)
		material.set_shader_parameter(&"has_sky_reflection", true)
	var overlay := MeshInstance3D.new()
	overlay.position = at
	overlay.rotation = angles
	overlay.mesh = mesh
	overlay.material_override = material
	overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if wet:
		overlay.layers = PlanarReflection.PUDDLE_LAYER
		_puddle_materials.append(material)
	add_child(overlay)
