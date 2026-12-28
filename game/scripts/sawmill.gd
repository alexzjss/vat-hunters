extends "res://scripts/farm.gd"

const MILL_CENTER := Vector3(24, 0, 14)
const OFFICE_CENTER := Vector3(28, 0, -14)
const RITUAL_OFFSET := Vector3(19, 0, 5)
const SAW_RED := Color("#552621")
const OLD_IRON := Color("#30363a")
const SAWDUST := Color("#9b8058")
const WET_WOOD := Color("#514438")

var mill_light_shaft: SpotLight3D


static func mill_clue() -> Vector3:
	return grounded(Vector3(24.0, 1.18, 13.0))


static func office_clue() -> Vector3:
	return grounded(Vector3(28.0, 1.12, -14.2))


static func ritual_heart() -> Vector3:
	return grounded(RITUAL_OFFSET + Vector3(0, 0.55, 0))


func _ready() -> void:
	var atmosphere := Atmosphere.new()
	add_child(atmosphere)
	var sky := _texture("res://assets/textures/sky_overcast.hdr")
	atmosphere.build(sky)
	_build_dense_fog(atmosphere)

	var terrain := Terrain.new()
	terrain.name = "SculptedGround"
	add_child(terrain)
	terrain.build(_texture("res://assets/textures/forest_floor_albedo.jpg"),
		_texture("res://assets/textures/forest_floor_normal.jpg"), _texture("res://assets/textures/forest_floor_roughness.jpg"),
		_texture("res://assets/textures/mud_road_albedo.jpg"), _texture("res://assets/textures/mud_road_normal.jpg"),
		_texture("res://assets/textures/mud_road_roughness.jpg"))
	wear = Wear.new()
	wear.sky_reflection = sky
	add_child(wear)
	_wet_road()

	_build_mill(atmosphere)
	_build_office()
	_build_ritual_pit()
	_car()
	_power_line()

	var forest := Forest.new()
	forest.name = "Forest"
	add_child(forest)
	forest.populate(_material(Color("#5f5049"), "bark"))
	var landscape := Landscape.new()
	landscape.name = "MountainLandscape"
	add_child(landscape)
	landscape.build(_texture("res://assets/textures/granite_albedo.jpg"),
		_texture("res://assets/textures/granite_normal.jpg"), _texture("res://assets/textures/ground_albedo.jpg"))
	_fallen_timber()
	_add_ambience(forest.perimeter_perches)
	if fire_sound != null:
		fire_sound.position = ritual_heart()
	var detail := Detail.new()
	detail.name = "TerrainDetail"
	add_child(detail)
	detail.populate()


func _build_dense_fog(atmosphere: Atmosphere) -> void:
	var fog_index := 0
	for spec: Array in [
		[Vector3(24, 0.72, 14), Vector3(8.5, 0.42, 7.0), 42, Vector2(7.4, 1.9)],
		[Vector3(19, 0.54, 5), Vector3(7.2, 0.36, 6.4), 34, Vector2(6.8, 1.7)],
		[Vector3(28, 0.62, -14), Vector3(5.8, 0.34, 5.4), 28, Vector2(5.6, 1.4)],
	]:
		fog_index += 1
		var fog := CPUParticles3D.new()
		fog.name = "SawmillFogBank_%d" % fog_index
		fog.position = grounded(spec[0])
		fog.amount = spec[2]
		fog.lifetime = 13.0
		fog.preprocess = 13.0
		fog.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		fog.emission_box_extents = spec[1]
		fog.gravity = Vector3.ZERO
		fog.direction = Vector3(0.7, 0.04, -0.28)
		fog.spread = 28.0
		fog.initial_velocity_min = 0.07
		fog.initial_velocity_max = 0.22
		fog.scale_amount_min = 0.8
		fog.scale_amount_max = 1.65
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.18, 0.72, 1.0])
		fade.colors = PackedColorArray([Color.TRANSPARENT, Color.WHITE, Color.WHITE, Color.TRANSPARENT])
		fog.color_ramp = fade
		fog.mesh = Atmosphere._soft_card(spec[3], Color("#748798"), 0.18)
		Atmosphere._add_drifting_particles(self, fog, 0.10)
	if Atmosphere.forward_effects():
		var material := FogMaterial.new()
		material.density = 0.055
		material.edge_fade = 0.42
		var volume := FogVolume.new()
		volume.name = "SawmillFogVolume"
		volume.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
		volume.position = grounded(Vector3(23.0, 1.3, 8.0))
		volume.size = Vector3(22.0, 5.0, 25.0)
		volume.material = material
		add_child(volume)
	var lamp_at := grounded(Vector3(23.2, 3.15, 15.7))
	porch_lamp = _lantern(lamp_at, PORCH_ENERGY, true)
	porch_shaft = atmosphere.add_shaft(lamp_at, grounded(Vector3(21.5, 0.1, 10.5)), Color("#ffc58d"),
		PORCH_SHAFT_ENERGY, 24.0, 7.0, PORCH_SHAFT_OPACITY)
	porch_shaft.light_volumetric_fog_energy = PORCH_SHAFT_FOG_ENERGY
	porch_beam = (porch_shaft.get_child(0) as MeshInstance3D).material_override as ShaderMaterial
	porch_glass = _material(Color("#ffbd78"))
	porch_glass.emission_enabled = true
	porch_glass.emission = Color("#ff9b4c")


func _build_mill(atmosphere: Atmosphere) -> void:
	var center := grounded(MILL_CENTER)
	var floor_y := center.y + 0.18
	_box(center + Vector3(0, 0.02, 0), Vector3(11.4, 0.34, 12.8), WET_WOOD, true, "wood_floor")
	# Open shed posts, rails and roof; the front stays open so red flare light cuts through the fog.
	for x in [-5.25, 5.25]:
		for z in [-5.75, 5.75]:
			_box(center + Vector3(x, 1.95, z), Vector3(0.38, 3.9, 0.38), TRIM, true, "wood")
	for z in [-5.9, 5.9]:
		_box(center + Vector3(0, 3.82, z), Vector3(11.4, 0.34, 0.34), TRIM, false, "wood")
	for x in [-5.5, 5.5]:
		_box(center + Vector3(x, 3.8, 0), Vector3(0.34, 0.34, 12.1), TRIM, false, "wood")
	_box(center + Vector3(-2.85, 4.12, 0), Vector3(6.1, 0.22, 13.3), ROOF, false, "roof").rotation_degrees.z = 8
	_box(center + Vector3(2.85, 4.12, 0), Vector3(6.1, 0.22, 13.3), ROOF, false, "roof").rotation_degrees.z = -8
	for x in [-5.45, 5.45]:
		_box(center + Vector3(x, 1.75, -5.95), Vector3(0.22, 3.0, 0.20), TRIM, true, "wood")
	_box(center + Vector3(0, 1.62, -6.03), Vector3(10.9, 2.8, 0.28), WOOD, true, "wood")
	for x in [-3.6, 0, 3.6]:
		_box(center + Vector3(x, 1.65, -6.22), Vector3(0.16, 2.7, 0.08), Color("#3e332e"), false, "wood")

	# Saw carriage, circular blade and safety frame.
	_box(center + Vector3(0, 0.62, 0.8), Vector3(5.6, 0.42, 1.65), OLD_IRON, true, "metal")
	_box(center + Vector3(0, 0.93, 0.8), Vector3(5.9, 0.16, 1.9), Color("#5d4e41"), false, "wood")
	var blade := _cylinder(center + Vector3(0, 1.92, -0.08), 0.82, 0.82, 0.08, Color("#727a7b"), 48, "metal")
	blade.rotation.z = PI * 0.5
	_glow(blade, Color("#1b1f22"), 0.02)
	for tooth in range(18):
		var angle := TAU * tooth / 18.0
		var tooth_mesh := _box(center + Vector3(0, 1.92 + sin(angle) * 0.83, -0.08 + cos(angle) * 0.83), Vector3(0.10, 0.14, 0.10), OLD_IRON, false, "metal")
		tooth_mesh.rotation.x = angle
	_box(center + Vector3(0, 1.92, 0.06), Vector3(1.9, 0.12, 0.16), OLD_IRON, false, "metal")
	_collision(self, center + Vector3(0, 1.55, 0.1), Vector3(2.2, 2.2, 0.45))

	# Log bunks, cut planks and sawdust drifts.
	for row in range(3):
		for level in range(3 - row):
			var at := center + Vector3(-4.05 + level * 0.58 + row * 0.18, 0.55 + row * 0.46, 4.25)
			var log := _cylinder(at, 0.25, 0.29, 5.7, Color("#665044"), 14, "bark")
			log.rotation.z = PI * 0.5
	for i in range(9):
		_box(center + Vector3(3.7, 0.48 + i * 0.09, 4.1 + sin(i) * 0.12), Vector3(2.8, 0.11, 0.42), WOOD, i < 2, "wood")
	for i in range(13):
		var drift := _mesh(SphereMesh.new(), center + Vector3(randf_range(-4.5, 4.5), 0.25, randf_range(-4.3, 4.9)), SAWDUST, "ground")
		drift.scale = Vector3(randf_range(0.45, 0.9), 0.06, randf_range(0.35, 0.78))
	# Rusted machinery silhouettes and cable.
	_cylinder(center + Vector3(4.35, 1.2, -2.8), 0.52, 0.62, 1.25, OLD_IRON, 18, "metal")
	_cylinder(center + Vector3(4.35, 2.2, -2.8), 0.12, 0.12, 1.3, OLD_IRON, 12, "metal")
	_collision(self, center + Vector3(4.35, 1.0, -2.8), Vector3(1.3, 2.0, 1.3))
	_box(center + Vector3(0.5, 1.08, 3.75), Vector3(1.15, 0.04, 0.72), CLUE, false, "wood")
	add_child(Evidence.ledger(mill_clue(), true))
	atmosphere.clear_indoor_fog(center + Vector3.UP * 2.0, Vector3(9.8, 3.5, 10.8))


func _build_office() -> void:
	var center := grounded(OFFICE_CENTER)
	# Separate wall runs keep a real doorway in the front face.
	_box(center + Vector3(0, 1.28, -2.12), Vector3(5.2, 2.55, 0.24), WOOD, true, "wood")
	_box(center + Vector3(-2.48, 1.28, 0), Vector3(0.24, 2.55, 4.4), WOOD, true, "wood")
	_box(center + Vector3(2.48, 1.28, 0), Vector3(0.24, 2.55, 4.4), WOOD, true, "wood")
	_box(center + Vector3(-1.72, 1.28, 2.12), Vector3(1.76, 2.55, 0.24), WOOD, true, "wood")
	_box(center + Vector3(1.72, 1.28, 2.12), Vector3(1.76, 2.55, 0.24), WOOD, true, "wood")
	_box(center + Vector3(0, 2.53, 2.12), Vector3(1.28, 0.52, 0.24), WOOD, false, "wood")
	_box(center + Vector3(0, 0.06, 0), Vector3(5.2, 0.12, 4.4), WET_WOOD, true, "wood_floor")
	_box(center + Vector3(0, 2.85, 0), Vector3(5.8, 0.22, 5.0), ROOF, false, "roof").rotation_degrees.z = -5
	for x in [-2.25, 2.25]:
		_window(center + Vector3(x, 1.55, 2.24))
	_table(center + Vector3(0, 0.08, -0.9))
	add_child(Evidence.ledger(office_clue(), false))
	_threshold_ramp(center + Vector3(0, 0.12, 2.2))
	_box(center + Vector3(1.9, 0.54, 0.9), Vector3(0.72, 0.92, 0.58), METAL, true, "metal")
	_box(center + Vector3(-1.9, 0.36, 0.9), Vector3(0.7, 0.52, 0.6), Color("#765f44"), true, "wood")


## Soleira inclinada: sem ela a borda de 12 cm do piso barra o caçador na porta.
func _threshold_ramp(edge: Vector3) -> void:
	var foot := Vector3(edge.x, terrain_height(edge.x, edge.z + 0.5) - 0.01, edge.z + 0.5)
	var slope := foot - edge
	var tilt := atan2(-slope.y, slope.z)
	var middle := (edge + foot) * 0.5 - Vector3(0, cos(tilt), sin(tilt)) * 0.03
	var ramp := _box(middle, Vector3(1.68, 0.06, slope.length()), WET_WOOD, true, "wood_floor")
	ramp.rotation.x = tilt


func _build_ritual_pit() -> void:
	var at := ritual_heart()
	# Charred saw-table pit hidden beneath a sliding iron cover.
	_box(at + Vector3(0, -0.48, 0), Vector3(1.6, 0.12, 1.6), Color("#11100f"), false, "metal")
	for angle in range(8):
		var direction := Vector3(cos(angle * TAU / 8.0), 0, sin(angle * TAU / 8.0))
		_cylinder(at + direction * 1.05 + Vector3.UP * -0.28, 0.10, 0.13, 0.48, STONE, 8, "stone")
	grave_cover = _box(at + Vector3(0, -0.20, 0), Vector3(1.35, 0.12, 1.35), OLD_IRON, true, "metal")
	grave_cover.rotation_degrees.y = 11
	bones = Node3D.new()
	bones.name = "FogHeart"
	add_child(bones)
	Evidence.scatter_bones(bones, at + Vector3.DOWN * 0.42)
	var heart := MeshInstance3D.new()
	var organ := SphereMesh.new()
	organ.radius = 0.22
	organ.height = 0.34
	heart.mesh = organ
	heart.position = at + Vector3(0, -0.25, 0)
	var tissue := StandardMaterial3D.new()
	tissue.albedo_color = Color("#351016")
	tissue.roughness = 0.58
	tissue.emission_enabled = true
	tissue.emission = Color("#4c0911")
	tissue.emission_energy_multiplier = 0.22
	heart.material_override = tissue
	bones.add_child(heart)
	bones.hide()
	ember = _box(at + Vector3(0, -0.24, 0), Vector3(1.0, 0.12, 1.0), Color("#f38738"), false)
	ember.material_override = _material(Color("#f38738")).duplicate()
	var ember_material := ember.material_override as StandardMaterial3D
	ember_material.emission_enabled = true
	ember_material.emission = Color("#ff4a18")
	ember_material.emission_energy_multiplier = 1.8
	ember.hide()
	flame = OmniLight3D.new()
	flame.position = at + Vector3.UP * 0.35
	flame.light_color = Color("#ff4b24")
	flame.omni_range = 7.0
	flame.light_energy = 3.0
	flame.hide()
	add_child(flame)


func _window(at: Vector3) -> void:
	_box(at, Vector3(0.88, 0.72, 0.07), Color("#111b23"), false)
	for x in [-0.34, 0.34]:
		_box(at + Vector3(x, 0, 0.035), Vector3(0.07, 0.78, 0.06), TRIM, false, "wood")
	_box(at + Vector3(0, 0, 0.04), Vector3(0.88, 0.07, 0.06), TRIM, false, "wood")
