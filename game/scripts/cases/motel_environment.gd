extends Node3D

const ItemAudio := preload("res://scripts/item_audio.gd")
const ItemFx := preload("res://scripts/item_fx.gd")
const Atmosphere := preload("res://scripts/farm_atmosphere.gd")
const Surface := preload("res://scripts/farm_surface.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const ItemProps := preload("res://scripts/item_props.gd")
const Evidence := preload("res://scripts/farm_evidence.gd")

const RECEPTION_CLUE := Vector3(-7.2, 1.48, -7.0)
const ROOM7_CLUE := Vector3(7.2, 1.48, -7.3)
const SIGN_CLUE := Vector3(-10.7, 1.55, 11.4)
const TRUNK := Vector3(2.4, 0.95, 13.2)
const CIRCLE_CENTER := Vector3(-4.8, 0.04, -1.15)
const CIRCLE_RADIUS := 2.25
const TARGETS := [RECEPTION_CLUE, ROOM7_CLUE, SIGN_CLUE, TRUNK, CIRCLE_CENTER]
const MIRROR_ANCHORS: Array[Vector3] = [
	Vector3(-9.25, 0.08, -6.35), Vector3(-1.25, 0.08, -9.85), Vector3(7.1, 0.08, -9.65),
	Vector3(12.35, 0.08, -2.15), Vector3(-4.8, 0.08, -1.55),
]
const MIRROR_NAMES := ["Recepção", "Quarto 3", "Quarto 7", "Banheiro de serviço", "Espelho do escritório"]

var reflection_nodes: Array[MeshInstance3D] = []
var trail_nodes: Array[MeshInstance3D] = []
var mirror_lights: Array[OmniLight3D] = []
var circle_segments: Array[MeshInstance3D] = []
var circle_material: StandardMaterial3D
var uv_world_flashlight: Node3D
var world_chalk: Node3D
var neon_material: StandardMaterial3D
var _materials: Dictionary = {}
var _textures: Dictionary = {}
var _box_meshes: Dictionary[Vector3, BoxMesh] = {}


func _ready() -> void:
	var atmosphere := Atmosphere.new()
	add_child(atmosphere)
	atmosphere.build(_texture("res://assets/textures/sky_overcast.hdr"))
	var moon := DirectionalLight3D.new()
	moon.light_color = Color("#91aac8")
	moon.light_energy = 0.22
	moon.rotation_degrees = Vector3(-48, -28, 0)
	add_child(moon)
	_ground()
	_motel_row()
	_reception()
	_room_seven()
	_courtyard()
	_sign()
	_car_and_trunk()
	_mirrors()
	_uv_trail()
	_binding_circle()
	_exterior_details()


static func grounded(at: Vector3) -> Vector3:
	return at


func set_active_mirror(index: int) -> void:
	for i in range(reflection_nodes.size()):
		reflection_nodes[i].visible = i == index
		mirror_lights[i].light_energy = 0.42 if i == index else 0.0


func set_reflections_visible(visible: bool) -> void:
	for reflection in reflection_nodes:
		if visible:
			reflection.show()
		else:
			reflection.hide()
	for light in mirror_lights:
		light.light_energy = 0.0


func set_trail_mask(mask: int) -> void:
	for i in range(trail_nodes.size()):
		var lit := (mask & (1 << i)) != 0
		if lit and not trail_nodes[i].visible:
			reveal(trail_nodes[i] as GeometryInstance3D)
		trail_nodes[i].visible = lit


func set_circle_progress(steps: int, complete: bool) -> void:
	for i in range(circle_segments.size()):
		var segment := circle_segments[i] as MeshInstance3D
		var drawn := i < steps or complete
		if drawn and not segment.visible and segment.is_inside_tree():
			# O risco cresce ao longo do chão, levantando pó.
			segment.scale.x = 0.05
			segment.create_tween().tween_property(segment, "scale:x", 1.0, 0.35).set_delay(0.3 + 0.12 * (i % 4))
			ItemFx.puff(self, segment.position + Vector3.UP * 0.04, Color(0.45, 0.45, 0.44, 0.25), 0.16, 8,
				Vector3(0, 0.35, 0), 0.9)
		segment.visible = drawn
	if complete:
		circle_material.emission_enabled = true
		circle_material.emission = Color("#75c8ff")
		circle_material.emission_energy_multiplier = 1.25


## Marca ou aparição surgindo aos poucos sob a luz negra, com um crepitar.
func reveal(target: Node3D) -> void:
	if target == null or not target.is_inside_tree():
		return
	var parts: Array = target.find_children("*", "GeometryInstance3D", true, false)
	if target is GeometryInstance3D:
		parts.append(target)
	for part: GeometryInstance3D in parts:
		part.transparency = 1.0
		part.create_tween().tween_property(part, "transparency", 0.0, 0.8)
	ItemAudio.play_at(self, "uv_crackle", to_local(target.global_position), -2.0, 14.0, randf_range(0.9, 1.15))


func pickup_case_gear() -> void:
	if uv_world_flashlight != null:
		uv_world_flashlight.hide()
	if world_chalk != null:
		world_chalk.hide()


func _ground() -> void:
	var ground := BoxMesh.new()
	ground.size = Vector3(46, 0.1, 42)
	var mesh := _mesh(ground, Vector3(0, -0.05, 0), Color("#485044"), "ground")
	_collision(mesh, Vector3.ZERO, ground.size)
	var bounds := Node3D.new()
	bounds.name = "MotelBounds"
	add_child(bounds)
	_collision(bounds, Vector3(0, 2.0, -20.8), Vector3(46, 4.0, 0.4))
	_collision(bounds, Vector3(0, 2.0, 20.8), Vector3(46, 4.0, 0.4))
	_collision(bounds, Vector3(-22.8, 2.0, 0), Vector3(0.4, 4.0, 42))
	_collision(bounds, Vector3(22.8, 2.0, 0), Vector3(0.4, 4.0, 42))
	var asphalt := BoxMesh.new()
	asphalt.size = Vector3(31, 0.025, 12)
	_mesh(asphalt, Vector3(0, 0.006, 10.3), Color("#33383d"), "gravel")
	for x in [-9.0, 0.0, 9.0]:
		_box(Vector3(x, 0.025, 10.3), Vector3(0.12, 0.012, 4.8), Color("#b7b3a3"), false)


func _motel_row() -> void:
	# Long low PNW motel row: reused plaster, roof, wood and metal PBR surfaces.
	_box(Vector3(0, 1.85, -11.55), Vector3(29.0, 3.7, 0.35), Color("#6f706a"), true, "plaster")
	_box(Vector3(-14.35, 1.85, -7.7), Vector3(0.35, 3.7, 8.0), Color("#686962"), true, "plaster")
	_box(Vector3(14.35, 1.85, -7.7), Vector3(0.35, 3.7, 8.0), Color("#686962"), true, "plaster")
	_box(Vector3(0, 3.9, -7.7), Vector3(30.2, 0.45, 8.8), Color("#323840"), true, "roof")
	_box(Vector3(0, 3.45, -3.78), Vector3(30.0, 0.45, 0.34), Color("#3c4147"), true, "metal")
	# Front wall segments leave the reception and room 7 interiors enterable.
	for segment in [
		[-14.2, -11.0], [-4.1, 3.7], [10.2, 14.2],
	]:
		var width: float = segment[1] - segment[0]
		_box(Vector3((segment[0] + segment[1]) * 0.5, 1.85, -3.9), Vector3(width, 3.7, 0.32), Color("#737168"), true, "plaster")
	for x in [-12.5, -1.6, 1.8, 12.3]:
		_door(Vector3(x, 1.15, -3.70), str(maxi(1, int((x + 15.0) / 4.0))))
	# Columns and covered walkway.
	_box(Vector3(0, 0.035, -2.65), Vector3(29.8, 0.07, 2.15), Color("#5a5953"), false, "stone")
	for x in [-13.0, -8.0, -2.0, 3.0, 8.0, 13.0]:
		_cylinder(Vector3(x, 1.45, -1.75), 0.09, 0.11, 2.9, Color("#4d423a"), 12, "wood")
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(x, 2.35, -2.55)
		lamp.light_color = Color("#ffc27e")
		lamp.light_energy = 2.25
		lamp.omni_range = 7.0
		Atmosphere.fade_light(lamp, 8.5)
		add_child(lamp)
		var bulb_material := StandardMaterial3D.new()
		bulb_material.albedo_color = Color("#ffd39b")
		bulb_material.emission_enabled = true
		bulb_material.emission = Color("#ffae62")
		bulb_material.emission_energy_multiplier = 2.2
		var bulb := MeshInstance3D.new()
		var shade := SphereMesh.new()
		shade.radius = 0.09
		shade.height = 0.14
		bulb.mesh = shade
		bulb.material_override = bulb_material
		bulb.position = lamp.position
		add_child(bulb)
	# Room number plaques and worn dividers.
	for x in [-8.0, -2.0, 3.0, 8.0]:
		_box(Vector3(x, 1.85, -7.6), Vector3(0.18, 3.65, 7.6), Color("#66665f"), true, "plaster")


func _reception() -> void:
	# Reception occupies x -11..-4.1 and z -11.4..-3.9, entered through the missing front segment.
	_box(Vector3(-7.55, 0.045, -7.65), Vector3(6.8, 0.09, 7.3), Color("#51463e"), false, "wood_floor")
	_counter(Vector3(-8.2, 0.55, -7.0))
	_shelf(Vector3(-10.65, 1.0, -9.7))
	add_child(Evidence.ledger(RECEPTION_CLUE + Vector3(0, -0.33, 0), false))
	_box(Vector3(-5.1, 0.6, -9.9), Vector3(1.2, 1.2, 0.65), Color("#5b4435"), true, "wood")
	_box(Vector3(-5.1, 1.28, -9.9), Vector3(0.9, 0.16, 0.48), Color("#836b54"), false, "wood")
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-7.7, 2.3, -7.1)
	lamp.light_color = Color("#ffc38e")
	lamp.light_energy = 2.0
	lamp.omni_range = 5.7
	add_child(lamp)


func _room_seven() -> void:
	_box(Vector3(7.15, 0.045, -7.65), Vector3(5.8, 0.09, 7.3), Color("#483f3b"), false, "wood_floor")
	# Bed, headboard and side table reuse simple interior shapes rather than spending model credits.
	_box(Vector3(8.7, 0.42, -8.8), Vector3(2.1, 0.55, 3.1), Color("#584b42"), true, "wood")
	_box(Vector3(8.7, 0.82, -8.55), Vector3(1.95, 0.32, 2.55), Color("#808b8d"), false, "plaster")
	_box(Vector3(8.7, 1.25, -10.35), Vector3(2.25, 1.35, 0.22), Color("#4b362e"), true, "wood")
	_box(Vector3(5.15, 0.5, -9.2), Vector3(0.72, 1.0, 0.72), Color("#523e33"), true, "wood")
	add_child(Evidence.ledger(ROOM7_CLUE + Vector3(0, -0.33, 0), true))
	var television := _box(Vector3(5.1, 1.25, -9.2), Vector3(0.9, 0.55, 0.12), Color("#11161b"), false, "metal")
	television.rotation_degrees.y = 18
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(7.0, 2.25, -7.4)
	lamp.light_color = Color("#ffb37f")
	lamp.light_energy = 1.35
	lamp.omni_range = 4.7
	add_child(lamp)


func _courtyard() -> void:
	# Office mirror wall, vending alcove and cracked concrete center.
	_box(CIRCLE_CENTER + Vector3(0, -0.012, 0), Vector3(7.0, 0.025, 5.0), Color("#4c4f4c"), false, "stone")
	_box(Vector3(13.9, 1.4, -2.7), Vector3(0.5, 2.8, 3.0), Color("#62645e"), true, "plaster")
	_box(Vector3(12.9, 0.9, -3.0), Vector3(1.0, 1.8, 0.65), Color("#26323a"), true, "metal")
	_box(Vector3(12.9, 1.15, -2.64), Vector3(0.68, 0.78, 0.04), Color("#5f2f36"), false, "metal")
	_box(Vector3(-4.8, 1.5, -3.72), Vector3(4.4, 3.0, 0.18), Color("#696a62"), true, "plaster")


func _sign() -> void:
	_cylinder(Vector3(-10.8, 2.4, 12.4), 0.13, 0.17, 4.8, Color("#34383d"), 14, "metal")
	neon_material = StandardMaterial3D.new()
	neon_material.albedo_color = Color("#5d1e35")
	neon_material.emission_enabled = true
	neon_material.emission = Color("#ff4d86")
	neon_material.emission_energy_multiplier = 1.55
	var panel := _box(Vector3(-10.8, 4.65, 12.4), Vector3(3.2, 1.0, 0.18), Color("#261f2a"), true, "metal")
	panel.material_override = neon_material
	var letters := Label3D.new()
	letters.text = "VALE DO\nMOTEL"
	letters.font_size = 72
	letters.pixel_size = 0.008
	letters.line_spacing = -12.0
	letters.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	letters.modulate = Color("#ffd1e2")
	letters.outline_modulate = Color("#5d102d")
	letters.outline_size = 10
	letters.position = Vector3(-10.8, 4.64, 12.28)
	add_child(letters)
	_box(Vector3(-10.8, 5.28, 12.4), Vector3(3.5, 0.14, 0.25), Color("#1e2227"), true, "metal")
	_box(Vector3(-10.7, 0.72, 11.45), Vector3(1.1, 1.05, 0.5), Color("#514135"), true, "wood")
	add_child(Evidence.ledger(SIGN_CLUE + Vector3(0, -0.4, 0), true))
	var glow := OmniLight3D.new()
	glow.position = Vector3(-10.8, 4.6, 11.9)
	glow.light_color = Color("#ff5f94")
	glow.light_energy = 2.1
	glow.omni_range = 8.0
	add_child(glow)


func _car_and_trunk() -> void:
	var car := HeroModel.load_model("vehicles/maverick_v8_gt")
	if car != null:
		car.position = Vector3(2.0, 0.04, 14.8)
		car.rotation.y = PI * 0.54
		add_child(car)
	else:
		_box(Vector3(2.0, 0.55, 14.8), Vector3(2.0, 1.0, 4.5), Color("#111419"), true, "metal")
	_box(TRUNK + Vector3(0, -0.34, 0), Vector3(1.35, 0.62, 0.72), Color("#1a1d22"), true, "metal")
	uv_world_flashlight = ItemProps.uv_flashlight()
	uv_world_flashlight.position = TRUNK + Vector3(-0.28, 0.05, -0.08)
	uv_world_flashlight.rotation_degrees = Vector3(78, 20, 0)
	uv_world_flashlight.scale = Vector3.ONE * 2.4
	add_child(uv_world_flashlight)
	world_chalk = ItemProps.ritual_chalk()
	world_chalk.position = TRUNK + Vector3(0.26, 0.02, 0.02)
	world_chalk.scale = Vector3.ONE * 2.4
	add_child(world_chalk)


func _mirrors() -> void:
	var specs := [
		[Vector3(-10.05, 1.55, -6.25), 90.0], [Vector3(-1.25, 1.55, -11.30), 0.0],
		[Vector3(7.1, 1.55, -11.30), 0.0], [Vector3(13.58, 1.55, -2.15), -90.0],
		[Vector3(-4.8, 1.55, -3.58), 0.0],
	]
	for i in range(specs.size()):
		var at: Vector3 = specs[i][0]
		var yaw: float = specs[i][1]
		var mirror := Node3D.new()
		mirror.name = "Mirror_%d_%s" % [i, MIRROR_NAMES[i]]
		mirror.position = at
		mirror.rotation_degrees.y = yaw
		add_child(mirror)
		var frame_material := _material(Color("#3c3029"), "wood")
		var glass_material := StandardMaterial3D.new()
		glass_material.albedo_color = Color("#8ca7b8")
		glass_material.metallic = 0.96
		glass_material.roughness = 0.08
		_mirror_box(mirror, Vector3(0, 0, 0), Vector3(0.86, 1.28, 0.035), glass_material)
		_mirror_box(mirror, Vector3(0, 0.68, 0.01), Vector3(1.0, 0.09, 0.07), frame_material)
		_mirror_box(mirror, Vector3(0, -0.68, 0.01), Vector3(1.0, 0.09, 0.07), frame_material)
		_mirror_box(mirror, Vector3(-0.49, 0, 0.01), Vector3(0.09, 1.28, 0.07), frame_material)
		_mirror_box(mirror, Vector3(0.49, 0, 0.01), Vector3(0.09, 1.28, 0.07), frame_material)
		var reflection_material := StandardMaterial3D.new()
		reflection_material.albedo_color = Color("#b8d7e8B8")
		reflection_material.emission_enabled = true
		reflection_material.emission = Color("#83c8ff")
		reflection_material.emission_energy_multiplier = 0.8
		reflection_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		reflection_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var figure := MeshInstance3D.new()
		figure.name = "CollectorReflection"
		var quad := QuadMesh.new()
		quad.size = Vector2(0.42, 0.88)
		figure.mesh = quad
		figure.material_override = reflection_material
		figure.position = Vector3(0.0, -0.03, 0.032)
		mirror.add_child(figure)
		figure.hide()
		reflection_nodes.append(figure)
		var light := OmniLight3D.new()
		light.position = Vector3(0, 0.0, 0.24)
		light.light_color = Color("#8ccfff")
		light.light_energy = 0.0
		light.omni_range = 2.0
		mirror.add_child(light)
		mirror_lights.append(light)


func _uv_trail() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#694bff")
	material.emission_enabled = true
	material.emission = Color("#815cff")
	material.emission_energy_multiplier = 1.7
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color.a = 0.72
	for i in range(MIRROR_ANCHORS.size()):
		var print_mesh := MeshInstance3D.new()
		print_mesh.name = "UVTrail_%d" % i
		var ellipse := SphereMesh.new()
		ellipse.radius = 0.12
		ellipse.height = 0.025
		print_mesh.mesh = ellipse
		print_mesh.scale = Vector3(1.0, 0.08, 1.8)
		print_mesh.material_override = material
		print_mesh.position = MIRROR_ANCHORS[i] + Vector3(0.18 * sin(i * 2.1), 0.018, 0.42)
		print_mesh.rotation.y = i * 0.71
		print_mesh.hide()
		add_child(print_mesh)
		trail_nodes.append(print_mesh)


func _binding_circle() -> void:
	circle_material = StandardMaterial3D.new()
	circle_material.albedo_color = Color("#d7e6ef")
	circle_material.roughness = 0.94
	var count := 16
	for i in range(count):
		var angle := TAU * i / count
		var segment := MeshInstance3D.new()
		segment.name = "ChalkSegment_%d" % i
		var box := BoxMesh.new()
		box.size = Vector3(0.72, 0.018, 0.055)
		segment.mesh = box
		segment.material_override = circle_material
		segment.position = CIRCLE_CENTER + Vector3(sin(angle) * CIRCLE_RADIUS, 0.018, cos(angle) * CIRCLE_RADIUS)
		segment.rotation.y = angle + PI * 0.5
		segment.hide()
		add_child(segment)
		circle_segments.append(segment)


func _exterior_details() -> void:
	# Wet ditches, power pole, crates and forest-edge silhouettes tie the motel to the pilot's PNW assets.
	for x in [-16.5, 16.5]:
		_box(Vector3(x, 0.18, 0), Vector3(0.65, 0.36, 39.0), Color("#394239"), true, "ground")
	_cylinder(Vector3(14.7, 3.0, 9.5), 0.14, 0.18, 6.0, Color("#403630"), 12, "bark")
	_box(Vector3(14.7, 5.35, 9.5), Vector3(2.2, 0.12, 0.12), Color("#38312c"), false, "wood")
	for x in [-16.0, 16.0]:
		for z in [-15.0, -5.0, 5.0, 15.0]:
			var pine := HeroModel.load_model("pine_sapling_small")
			if pine != null:
				pine.position = Vector3(x + sin(z) * 1.3, 0.0, z)
				pine.scale = Vector3.ONE * 3.8
				add_child(pine)
	for at in [Vector3(-13.1, 0.35, -1.5), Vector3(13.0, 0.35, 1.1)]:
		_box(at, Vector3(0.95, 0.7, 0.95), Color("#71583f"), true, "wood")


func _door(at: Vector3, number: String) -> void:
	_box(at, Vector3(1.05, 2.3, 0.13), Color("#3e3029"), false, "wood")
	_box(at + Vector3(0, 0.25, 0.08), Vector3(0.11, 0.11, 0.04), Color("#a2824e"), false, "metal")
	var label := Label3D.new()
	label.text = number
	label.font_size = 48
	label.pixel_size = 0.006
	label.modulate = Color("#c5b99b")
	label.position = at + Vector3(0.0, 0.65, 0.09)
	add_child(label)


func _counter(at: Vector3) -> void:
	_box(at, Vector3(2.4, 1.1, 0.72), Color("#5b4435"), true, "wood")
	_box(at + Vector3(0, 0.6, 0), Vector3(2.62, 0.14, 0.86), Color("#7a614b"), false, "wood")


func _shelf(at: Vector3) -> void:
	_box(at, Vector3(0.5, 2.0, 2.5), Color("#47352c"), true, "wood")
	for y in [0.45, 1.0, 1.55]:
		_box(at + Vector3(0.29, y - 1.0, 0), Vector3(0.08, 0.07, 2.35), Color("#675041"), false, "wood")


func _mirror_box(parent: Node3D, at: Vector3, size: Vector3, material: Material) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mesh.mesh = box
	mesh.material_override = material
	mesh.position = at
	parent.add_child(mesh)
	return mesh


func _box(at: Vector3, size: Vector3, color: Color, solid := false, texture := "") -> MeshInstance3D:
	if not _box_meshes.has(size):
		var box := BoxMesh.new()
		box.size = size
		_box_meshes[size] = box
	var mesh := _mesh(_box_meshes[size], at, color, texture)
	if solid:
		_collision(mesh, Vector3.ZERO, size)
	return mesh


func _cylinder(at: Vector3, top: float, bottom: float, height: float, color: Color, sides: int, texture := "") -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top
	cylinder.bottom_radius = bottom
	cylinder.height = height
	cylinder.radial_segments = sides
	var mesh := _mesh(cylinder, at, color, texture)
	_collision(mesh, Vector3.ZERO, Vector3(maxf(top, bottom) * 2.0, height, maxf(top, bottom) * 2.0))
	return mesh


func _mesh(shape: PrimitiveMesh, at: Vector3, color: Color, texture := "") -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape
	mesh.material_override = _material(color, texture)
	mesh.position = at
	add_child(mesh)
	return mesh


func _collision(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = at
	parent.add_child(body)
	var shape := BoxShape3D.new()
	shape.size = size
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)


func _material(color: Color, texture := "") -> StandardMaterial3D:
	var key := texture + color.to_html()
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.88
		if not texture.is_empty():
			var base := "res://assets/textures/" + texture
			material.albedo_texture = _texture(base + "_albedo.jpg")
			material.normal_texture = _texture(base + "_normal.jpg")
			var roughness_map := _texture(base + "_roughness.jpg")
			material.normal_enabled = material.normal_texture != null
			material.normal_scale = 0.62
			match texture:
				"metal":
					material.metallic = 0.78
					Surface.set_roughness(material, roughness_map, 0.34, 0.52)
				"wood", "wood_floor", "bark":
					Surface.set_roughness(material, roughness_map, 0.72, 0.92)
				_:
					if roughness_map != null:
						material.roughness_texture = roughness_map
			material.uv1_triplanar = true
			material.uv1_world_triplanar = true
			material.uv1_scale = Vector3.ONE * 0.72
		_materials[key] = material
	return _materials[key]


func _texture(path: String) -> Texture2D:
	if not _textures.has(path):
		var texture: Texture2D
		var has_source := FileAccess.file_exists(path)
		if ResourceLoader.exists(path) and (not has_source or DirAccess.dir_exists_absolute("res://.godot/imported")):
			texture = ResourceLoader.load(path) as Texture2D
		if texture == null and has_source:
			var image := Image.load_from_file(path)
			if image != null and not image.is_empty():
				image.generate_mipmaps(path.ends_with("_normal.jpg"))
				texture = ImageTexture.create_from_image(image)
		_textures[path] = texture
	return _textures[path]
