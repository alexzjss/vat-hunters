extends RefCounted

const ClothShader := preload("res://shaders/field_cloth.gdshader")
const SURFACE_TEXTURES := "res://assets/textures/art/"
static var textures: Dictionary[String, Texture2D] = {}


static func texture(path: String) -> Texture2D:
	if not textures.has(path):
		var result: Texture2D
		var has_source := FileAccess.file_exists(path)
		if ResourceLoader.exists(path) and (not has_source or DirAccess.dir_exists_absolute("res://.godot/imported")):
			result = ResourceLoader.load(path) as Texture2D
		if result == null and has_source:
			var image := Image.load_from_file(path)
			if image != null and not image.is_empty():
				image.generate_mipmaps(path.ends_with("_normal.jpg"))
				result = ImageTexture.create_from_image(image)
		textures[path] = result
	return textures[path]


static func surface_maps(material: ShaderMaterial, finish: String) -> void:
	for channel: String in ["albedo", "normal", "roughness"]:
		material.set_shader_parameter("surface_" + channel, texture(SURFACE_TEXTURES + finish + "_" + channel + ".jpg"))


static func cloth(tint: String, thread: String, plaid := 0.0, haunt := 0.0, grime := 0.0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = ClothShader
	material.set_shader_parameter(&"cloth", Color(tint))
	material.set_shader_parameter(&"thread", Color(thread))
	material.set_shader_parameter(&"plaid", plaid)
	material.set_shader_parameter(&"haunt", haunt)
	material.set_shader_parameter(&"grime", grime)
	surface_maps(material, "woven")
	return material


static func paint(tint: String, roughness := 0.82, metalness := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(tint)
	material.roughness = roughness
	material.metallic = metalness
	return material


static func textured_paint(tint: String, finish: String, roughness: float, normal_strength: float) -> StandardMaterial3D:
	var material := paint(tint, roughness)
	var path := SURFACE_TEXTURES + finish
	material.albedo_texture = texture(path + "_albedo.jpg")
	material.normal_texture = texture(path + "_normal.jpg")
	material.normal_enabled = material.normal_texture != null
	material.normal_scale = normal_strength
	material.roughness_texture = texture(path + "_roughness.jpg")
	return material


static func mesh(parent: Node3D, at: Vector3, shape: Mesh, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = shape
	instance.material_override = material
	instance.position = at
	parent.add_child(instance)
	return instance


static func box(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return mesh(parent, at, shape, material)


static func oval(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var shape := SphereMesh.new()
	shape.radius = 0.5
	shape.height = 1.0
	shape.radial_segments = 20
	shape.rings = 10
	var result := mesh(parent, at, shape, material)
	result.scale = size
	return result


static func rod(parent: Node3D, from: Vector3, to: Vector3, base: float, tip: float, material: Material, sides := 16) -> MeshInstance3D:
	var shape := CylinderMesh.new()
	shape.radial_segments = sides
	shape.height = from.distance_to(to)
	shape.bottom_radius = base
	shape.top_radius = tip
	var result := mesh(parent, (from + to) * 0.5, shape, material)
	result.quaternion = Quaternion(Vector3.UP, (to - from).normalized())
	return result


static func seam(parent: Node3D, points: PackedVector3Array, radius: float, material: Material) -> void:
	for i in range(points.size() - 1):
		rod(parent, points[i], points[i + 1], radius, radius, material, 6)
