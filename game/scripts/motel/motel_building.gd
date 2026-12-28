extends Node3D

## Vale do Motel building: a weathered single-story roadside motel row with a
## covered walkway, flickering neon highway sign, wet asphalt parking lot and
## a mirror-room interior. Procedural geometry reusing the farm PBR pipeline.

const Terrain := preload("res://scripts/motel/motel_terrain.gd")
const Atmosphere := preload("res://scripts/farm_atmosphere.gd")
const Surface := preload("res://scripts/farm_surface.gd")
const Wear := preload("res://scripts/farm_wear.gd")
const Vegetation := preload("res://scripts/farm_vegetation.gd")

const STUCCO := Color("#a89a83")
const STUCCO_DARK := Color("#8f8271")
const TRIM := Color("#4a4440")
const ROOF := Color("#3d4045")
const DOOR_TEAL := Color("#3d5f5a")
const CONCRETE := Color("#7d7a72")
const METAL := Color("#2b2e33")
const ASPHALT := Color("#232527")
const CURTAIN := Color("#7a6a52")
const PAD_TOP := Terrain.PAD_HEIGHT
const FLOOR := PAD_TOP + 0.10
const WALL_TOP := PAD_TOP + 3.06
const FRONT_Z := -6.7
const BACK_Z := -11.3
const WALK_Z := -5.05
const ROOM_CENTERS: Array[float] = [-9.0, -5.0, -1.0, 3.0, 7.0, 11.0]
const OPEN_ROOM := 2 # index into ROOM_CENTERS: room "3" door ajar, mirror inside

var _materials: Dictionary = {}
var _textures: Dictionary = {}
var _box_meshes: Dictionary[Vector3, BoxMesh] = {}
var _cylinder_meshes: Dictionary[Vector4, CylinderMesh] = {}
var wear: Wear
var neon_letters: Array[Label3D] = []
var neon_light: OmniLight3D
var vacancy_light: OmniLight3D
var porch_lamps: Array[OmniLight3D] = []
var porch_bulbs: Array[MeshInstance3D] = []
var flicker_lamp := -1
var _phase := 0.0


func build(p_wear: Wear) -> void:
	wear = p_wear
	_asphalt()
	_wing()
	_walkway()
	_neon_sign()
	_lot_details()
	_power_poles()
	set_process(true)


func grounded(at: Vector3) -> Vector3:
	return at + Vector3.UP * Terrain.height_at(at.x, at.z)


func _asphalt() -> void:
	# Wet asphalt slab over the parking pad plus the highway lanes.
	var lot := _box(Vector3(Terrain.LOT_CENTER.x, Terrain.LOT_HEIGHT + 0.015, Terrain.LOT_CENTER.y),
		Vector3(Terrain.LOT_HALF.x * 2 - 0.6, 0.05, Terrain.LOT_HALF.y * 2 - 0.6), ASPHALT, false, "asphalt")
	lot.material_override.roughness = 0.34
	_asphalt_lines()
	# The highway undulates gently; tile short slabs that follow the grade.
	for z in range(-76, 76, 4):
		var center_z := z + 2.0
		var grade_a: float = Terrain.height_at(Terrain.HIGHWAY_X, center_z - 2.0)
		var grade_b: float = Terrain.height_at(Terrain.HIGHWAY_X, center_z + 2.0)
		var slab := _box(Vector3(Terrain.HIGHWAY_X, (grade_a + grade_b) * 0.5 + 0.028, center_z),
			Vector3(Terrain.HIGHWAY_HALF_WIDTH * 2, 0.05, 4.35), ASPHALT.lightened(0.02), false, "asphalt")
		slab.rotation.x = atan2(grade_a - grade_b, 4.0)
	# Faded center dashes.
	for z in range(-72, 76, 6):
		var center_z := z + 1.0
		var grade: float = Terrain.height_at(Terrain.HIGHWAY_X, center_z)
		var dash := _box(Vector3(Terrain.HIGHWAY_X, grade + 0.062, center_z), Vector3(0.14, 0.012, 1.7),
			Color("#8f8a76"), false)
		dash.rotation.x = atan2(Terrain.height_at(Terrain.HIGHWAY_X, center_z - 1.0) -
			Terrain.height_at(Terrain.HIGHWAY_X, center_z + 1.0), 2.0)
	# Puddles on the lot and highway shoulder (flat pads: constant water level).
	wear.puddle(Vector2(-4.5, 5.8), Vector2(2.2, 1.5), 2.0, Terrain.LOT_HEIGHT + 0.045)
	wear.puddle(Vector2(4.6, 1.4), Vector2(1.6, 1.1), 5.0, Terrain.LOT_HEIGHT + 0.045)
	wear.puddle(Vector2(-9.8, 0.2), Vector2(1.3, 0.9), 8.0, Terrain.LOT_HEIGHT + 0.045)
	wear.puddle(Vector2(8.9, 7.9), Vector2(1.9, 1.2), 11.0, Terrain.LOT_HEIGHT + 0.045)
	wear.puddle(Vector2(0.6, -3.4), Vector2(1.4, 0.8), 13.0, Terrain.LOT_HEIGHT + 0.045)
	wear.puddle(Vector2(-17.2, 12.0), Vector2(0.9, 2.1), 15.0, Terrain.height_at(-17.2, 12.0) + 0.06)


func _asphalt_lines() -> void:
	# Faded perpendicular parking lines along the walkway edge.
	var paint := Color("#7c7663")
	for i in range(7):
		var x := -10.0 + i * 4.0 - 2.0
		_box(Vector3(x, Terrain.LOT_HEIGHT + 0.048, -1.6), Vector3(0.11, 0.008, 4.6), paint.darkened(0.12 + (i % 3) * 0.05))
	for i in range(6):
		var x := -8.0 + i * 4.0 - 2.0
		var stop := _box(Vector3(x, Terrain.LOT_HEIGHT + 0.11, -3.4), Vector3(1.65, 0.13, 0.16), CONCRETE, false, "stone")
		stop.rotation.y = 0.02 * ((i % 3) - 1)


func _wing() -> void:
	var length := 24.0
	var center_x := 1.0
	var depth := BACK_Z - FRONT_Z # negative; walls centered between
	var mid_z := (FRONT_Z + BACK_Z) * 0.5
	var wall_h := WALL_TOP - PAD_TOP
	# Floor slab and foundation.
	_box(Vector3(center_x, PAD_TOP + 0.05, mid_z), Vector3(length + 0.5, 0.12, 4.9), CONCRETE.darkened(0.05), false, "stone")
	# Back wall, side walls.
	_box(Vector3(center_x, PAD_TOP + wall_h * 0.5, BACK_Z - 0.11), Vector3(length, wall_h, 0.22), STUCCO_DARK, true, "plaster")
	for side: float in [-1.0, 1.0]:
		var x := center_x + side * length * 0.5
		_box(Vector3(x, PAD_TOP + wall_h * 0.5, mid_z), Vector3(0.22, wall_h, 4.6), STUCCO_DARK, true, "plaster")
		_box(Vector3(x + side * 0.06, PAD_TOP + 0.17, mid_z), Vector3(0.3, 0.34, 4.75), Color("#6d675e"), false, "stone")
	# Front facade per unit: door + window openings in a continuous wall.
	var unit := 4.0
	for i in range(ROOM_CENTERS.size()):
		var cx: float = ROOM_CENTERS[i]
		var door_x := cx - 1.05
		var win_x := cx + 0.85
		# Wall segments: left of door, between door and window, right of window.
		var left_edge := cx - unit * 0.5
		_front_wall_segment(left_edge, door_x - 0.5, wall_h)
		_front_wall_segment(door_x + 0.5, win_x - 0.72, wall_h)
		_front_wall_segment(win_x + 0.72, cx + unit * 0.5, wall_h)
		# Above door and window.
		_box(Vector3(door_x, PAD_TOP + 2.1 + (wall_h - 2.1) * 0.5, FRONT_Z), Vector3(1.0, wall_h - 2.1, 0.2), STUCCO, false, "plaster")
		_box(Vector3(win_x, PAD_TOP + 2.36 + (wall_h - 2.36) * 0.5, FRONT_Z), Vector3(1.44, wall_h - 2.36, 0.2), STUCCO, false, "plaster")
		_box(Vector3(win_x, PAD_TOP + 0.48, FRONT_Z), Vector3(1.44, 0.96, 0.2), STUCCO, false, "plaster")
		# Door leaf and frame.
		_door(i, door_x)
		_window_unit(i, win_x)
		# Room number plaque.
		var plaque := _box(Vector3(door_x + 0.62, PAD_TOP + 1.95, FRONT_Z + 0.12), Vector3(0.22, 0.16, 0.03), Color("#211f1d"))
		var number := Label3D.new()
		number.text = str(i + 1)
		number.font_size = 42
		number.modulate = Color("#c9bd97")
		number.position = plaque.position + Vector3(0, -0.005, 0.025)
		number.scale = Vector3.ONE * 0.55
		add_child(number)
		# Weather stains under the window and along the base.
		wear.stain(Vector3(win_x, PAD_TOP + 0.55, FRONT_Z + 0.115), Vector2(1.1, 0.5), Vector3.ZERO,
			Color("#4c5138"), i * 1.7 + 0.4)
		wear.stain(Vector3(cx, PAD_TOP + 0.16, FRONT_Z + 0.115), Vector2(3.2, 0.3), Vector3.ZERO,
			Color("#3e4430"), i * 2.3 + 1.1)
	# Roof: low single pitch forward, gravel roof texture, parapet trim.
	var roof := _box(Vector3(center_x, WALL_TOP + 0.16, mid_z - 0.15), Vector3(length + 1.0, 0.22, 5.9), ROOF, false, "roof")
	roof.rotation.x = 0.045
	_box(Vector3(center_x, WALL_TOP + 0.10, FRONT_Z + 0.42), Vector3(length + 1.0, 0.34, 0.14), TRIM, false, "wood")
	for i in range(ROOM_CENTERS.size()):
		wear.stain(Vector3(ROOM_CENTERS[i], WALL_TOP - 0.35, FRONT_Z + 0.115), Vector2(0.5, 1.3),
			Vector3.ZERO, Color("#4a4438"), i * 3.1 + 0.9)
	# Interior partition walls + ceilings (thin, only relevant through open door).
	for i in range(1, ROOM_CENTERS.size()):
		var x := ROOM_CENTERS[i] - 2.0
		_box(Vector3(x, PAD_TOP + wall_h * 0.5, mid_z), Vector3(0.14, wall_h, 4.4), STUCCO_DARK.darkened(0.15), false, "plaster")
	_box(Vector3(center_x, WALL_TOP - 0.02, mid_z), Vector3(length, 0.1, 4.6), Color("#5c554b"), false, "plaster")
	clear_room_fog(Vector3(center_x, PAD_TOP + 1.5, mid_z), Vector3(length - 0.4, 2.9, 4.3))
	_room_interior(ROOM_CENTERS[OPEN_ROOM])
	_office_corner()


func _front_wall_segment(x0: float, x1: float, wall_h: float) -> void:
	var width := x1 - x0
	if width <= 0.02:
		return
	_box(Vector3((x0 + x1) * 0.5, PAD_TOP + wall_h * 0.5, FRONT_Z), Vector3(width, wall_h, 0.2), STUCCO, true, "plaster")


func _door(index: int, x: float) -> void:
	var frame_color := TRIM
	if index == OPEN_ROOM:
		for side: float in [-1.0, 1.0]:
			_box(Vector3(x + side * 0.5, PAD_TOP + 1.06, FRONT_Z + 0.10), Vector3(0.08, 2.12, 0.09), frame_color, false, "wood")
		_box(Vector3(x, PAD_TOP + 2.1, FRONT_Z + 0.10), Vector3(1.06, 0.08, 0.09), frame_color, false, "wood")
	else:
		_box(Vector3(x, PAD_TOP + 1.06, FRONT_Z + 0.10), Vector3(1.06, 2.12, 0.09), frame_color, false, "wood")
	if index == OPEN_ROOM:
		# Door ajar into the room on a hinge pivot, showing the mirror interior.
		var hinge := Node3D.new()
		hinge.position = Vector3(x - 0.45, PAD_TOP, FRONT_Z + 0.02)
		hinge.rotation.y = 1.95
		add_child(hinge)
		var leaf := BoxMesh.new()
		leaf.size = Vector3(0.9, 2.02, 0.06)
		var leaf_mesh := MeshInstance3D.new()
		leaf_mesh.mesh = leaf
		leaf_mesh.position = Vector3(0.45, 1.02, 0)
		leaf_mesh.material_override = _material(DOOR_TEAL, "wood")
		hinge.add_child(leaf_mesh)
		var knob := _cylinder(Vector3(x + 0.32, PAD_TOP + 1.02, FRONT_Z + 0.1), 0.028, 0.028, 0.05, Color("#8a7f57"), 10)
		knob.rotation.x = PI * 0.5
	else:
		var leaf := _box(Vector3(x, PAD_TOP + 1.02, FRONT_Z + 0.065), Vector3(0.9, 2.02, 0.07),
			DOOR_TEAL.darkened((index % 3) * 0.06), false, "wood")
		_box(Vector3(x, PAD_TOP + 1.55, FRONT_Z + 0.11), Vector3(0.55, 0.05, 0.04), frame_color.darkened(0.2))
		# Knob.
		_cylinder(Vector3(x + 0.32, PAD_TOP + 1.02, FRONT_Z + 0.13), 0.028, 0.028, 0.05, Color("#8a7f57"), 10).rotation.x = PI * 0.5
		_collision(self, Vector3(x, PAD_TOP + 1.05, FRONT_Z), Vector3(1.0, 2.1, 0.24))


func _window_unit(index: int, x: float) -> void:
	var lit := index in [0, 4] # office and one occupied room glow dim amber
	_box(Vector3(x, PAD_TOP + 1.66, FRONT_Z + 0.05), Vector3(1.5, 1.44, 0.1), TRIM, false, "wood")
	var glass_color := Color("#201c18") if not lit else Color("#6e5335")
	var pane := _box(Vector3(x, PAD_TOP + 1.66, FRONT_Z + 0.09), Vector3(1.3, 1.24, 0.04), glass_color)
	var material := pane.material_override.duplicate() as StandardMaterial3D
	pane.material_override = material
	if lit:
		material.emission_enabled = true
		material.emission = Color("#c08a4e")
		material.emission_energy_multiplier = 0.55
	else:
		material.metallic = 0.35
		material.roughness = 0.22
	# Curtains: drawn unevenly.
	var sway := 0.22 + (index % 3) * 0.13
	_box(Vector3(x - 0.44, PAD_TOP + 1.66, FRONT_Z + 0.115), Vector3(0.42, 1.2, 0.03), CURTAIN.darkened(index * 0.04), false)
	_box(Vector3(x + 0.44 + sway * 0.2, PAD_TOP + 1.66, FRONT_Z + 0.115), Vector3(0.42 - sway * 0.2, 1.2, 0.03), CURTAIN.darkened(0.1), false)
	for side in [-1, 1]:
		_box(Vector3(x + side * 0.72, PAD_TOP + 1.66, FRONT_Z + 0.08), Vector3(0.08, 1.44, 0.14), TRIM, false, "wood")
	_box(Vector3(x, PAD_TOP + 2.36, FRONT_Z + 0.09), Vector3(1.58, 0.09, 0.16), TRIM, false, "wood")
	_box(Vector3(x, PAD_TOP + 0.94, FRONT_Z + 0.10), Vector3(1.58, 0.09, 0.2), TRIM, false, "wood")
	if lit:
		var glow := OmniLight3D.new()
		glow.position = Vector3(x, PAD_TOP + 1.7, FRONT_Z - 0.7)
		glow.light_color = Color("#b3854f")
		glow.light_energy = 0.5
		glow.omni_range = 2.6
		glow.light_volumetric_fog_energy = 0.15
		Atmosphere.fade_light(glow, 9.0)
		add_child(glow)


func _walkway() -> void:
	var length := 25.0
	var center_x := 0.5
	# Concrete walkway slab, slightly tilted slabs for expansion joints.
	for i in range(12):
		var x := center_x - length * 0.5 + (i + 0.5) * (length / 12.0)
		var slab := _box(Vector3(x, PAD_TOP + 0.09, -5.85), Vector3(length / 12.0 - 0.03, 0.1, 1.8), CONCRETE, false, "stone")
		slab.rotation.z = 0.004 * ((i % 3) - 1)
	# Flat canopy roof on thin steel posts.
	var canopy := _box(Vector3(center_x, PAD_TOP + 2.86, -5.85), Vector3(length, 0.14, 2.05), ROOF.darkened(0.05), false, "metal")
	canopy.rotation.x = 0.06
	_box(Vector3(center_x, PAD_TOP + 2.78, WALK_Z + 0.02), Vector3(length, 0.16, 0.1), TRIM, false, "wood")
	for i in range(7):
		var x := -11.0 + i * 4.0 + 1.0 - 1.0
		x = ROOM_CENTERS[mini(i, 5)] - 2.0 if i < 6 else 13.0
		_cylinder(Vector3(x, PAD_TOP + 1.44, WALK_Z + 0.12), 0.05, 0.06, 2.68, METAL, 10, "metal")
		_collision(self, Vector3(x, PAD_TOP + 1.44, WALK_Z + 0.12), Vector3(0.14, 2.68, 0.14))
		_box(Vector3(x, PAD_TOP + 0.12, WALK_Z + 0.12), Vector3(0.2, 0.1, 0.2), CONCRETE.darkened(0.1), false, "stone")
	# Porch lamps over each door: amber, one of them failing.
	for i in range(ROOM_CENTERS.size()):
		var x: float = ROOM_CENTERS[i] - 1.05
		var fixture := _box(Vector3(x, PAD_TOP + 2.42, FRONT_Z + 0.22), Vector3(0.16, 0.1, 0.16), METAL, false, "metal")
		var bulb := _box(Vector3(x, PAD_TOP + 2.35, FRONT_Z + 0.22), Vector3(0.09, 0.07, 0.09), Color("#ffd9a0"))
		var bulb_material := bulb.material_override.duplicate() as StandardMaterial3D
		bulb.material_override = bulb_material
		bulb_material.emission_enabled = true
		bulb_material.emission = Color("#ffbe78")
		bulb_material.emission_energy_multiplier = 2.4
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(x, PAD_TOP + 2.28, FRONT_Z + 0.35)
		lamp.light_color = Color("#e8a45e")
		lamp.light_energy = 1.35
		lamp.omni_range = 4.4
		lamp.light_volumetric_fog_energy = 0.9
		lamp.shadow_enabled = false
		Atmosphere.fade_light(lamp, 11.0)
		add_child(lamp)
		porch_lamps.append(lamp)
		porch_bulbs.append(bulb)
	flicker_lamp = 3 # room 4's light is dying



func clear_room_fog(center: Vector3, size: Vector3) -> void:
	if not Atmosphere.forward_effects():
		return
	var material := FogMaterial.new()
	material.density = -0.06
	material.edge_fade = 0.25
	var volume := FogVolume.new()
	volume.shape = RenderingServer.FOG_VOLUME_SHAPE_BOX
	volume.size = size
	volume.position = center
	volume.material = material
	add_child(volume)

func _room_interior(cx: float) -> void:
	var mid_z := (FRONT_Z + BACK_Z) * 0.5
	# Wood floor.
	_box(Vector3(cx, FLOOR + 0.005, mid_z), Vector3(3.8, 0.05, 4.3), Color("#6b5a48"), false, "wood_floor")
	# Bed against the back wall, headboard, mattress, pillow, worn blanket.
	var bed_x := cx + 0.85
	_box(Vector3(bed_x, FLOOR + 0.18, BACK_Z + 0.85), Vector3(1.7, 0.28, 2.1), TRIM, true, "wood")
	_box(Vector3(bed_x, FLOOR + 0.42, BACK_Z + 0.85), Vector3(1.6, 0.22, 2.0), Color("#8f8578"), false)
	_box(Vector3(bed_x, FLOOR + 0.55, BACK_Z + 0.28), Vector3(1.3, 0.12, 0.5), Color("#b3a996"), false)
	var blanket := _box(Vector3(bed_x, FLOOR + 0.5, BACK_Z + 1.15), Vector3(1.62, 0.1, 1.35), Color("#4f5a52"), false)
	blanket.rotation.z = 0.02
	_box(Vector3(bed_x, FLOOR + 0.75, BACK_Z + 0.13), Vector3(1.7, 1.1, 0.09), TRIM, false, "wood")
	# Nightstand with lamp.
	_box(Vector3(cx - 0.6, FLOOR + 0.3, BACK_Z + 0.45), Vector3(0.55, 0.6, 0.45), TRIM, true, "wood")
	var shade := _cylinder(Vector3(cx - 0.6, FLOOR + 0.88, BACK_Z + 0.45), 0.13, 0.17, 0.2, Color("#c7a15f"), 12)
	var shade_material := shade.material_override.duplicate() as StandardMaterial3D
	shade.material_override = shade_material
	shade_material.emission_enabled = true
	shade_material.emission = Color("#d89c55")
	shade_material.emission_energy_multiplier = 1.4
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(cx - 0.6, FLOOR + 0.85, BACK_Z + 0.45)
	lamp.light_color = Color("#d99a58")
	lamp.light_energy = 1.6
	lamp.omni_range = 4.6
	lamp.light_volumetric_fog_energy = 0.2
	Atmosphere.fade_light(lamp, 8.0)
	add_child(lamp)
	# Dresser with the mirror: the case motif, a tall dark reflective glass.
	_box(Vector3(cx - 1.55, FLOOR + 0.45, mid_z + 0.9), Vector3(0.5, 0.9, 1.5), TRIM, true, "wood")
	var mirror := _box(Vector3(cx - 1.28, FLOOR + 1.45, mid_z + 0.9), Vector3(0.04, 1.15, 1.1), Color("#10181c"))
	var mirror_material := mirror.material_override.duplicate() as StandardMaterial3D
	mirror.material_override = mirror_material
	mirror_material.metallic = 1.0
	mirror_material.roughness = 0.03
	mirror_material.albedo_color = Color("#46525c")
	mirror_material.emission_enabled = true
	mirror_material.emission = Color("#1c262e")
	mirror_material.emission_energy_multiplier = 0.35
	# Angle the glass toward the nightstand lamp so it catches a warm reflection.
	mirror.rotation.y = 0.18
	# Mirror frame: thin border pieces around the glass.
	for dz in [-0.58, 0.58]:
		_box(Vector3(cx - 1.27, FLOOR + 1.45, mid_z + 0.9 + dz), Vector3(0.05, 1.25, 0.07), TRIM, false, "wood")
	for dy in [-0.6, 0.6]:
		_box(Vector3(cx - 1.27, FLOOR + 1.45 + dy, mid_z + 0.9), Vector3(0.05, 0.07, 1.24), TRIM, false, "wood")
	# Bathroom door mirror on the side wall, reflecting the doorway.
	var wall_mirror := _box(Vector3(cx + 1.86, FLOOR + 1.5, mid_z - 0.4), Vector3(0.03, 1.0, 0.7), Color("#10181c"))
	var wall_material := wall_mirror.material_override.duplicate() as StandardMaterial3D
	wall_mirror.material_override = wall_material
	wall_material.metallic = 1.0
	wall_material.roughness = 0.04
	wall_material.albedo_color = Color("#46525c")
	wall_material.emission_enabled = true
	wall_material.emission = Color("#1c262e")
	wall_material.emission_energy_multiplier = 0.35
	# Reflection probe so the mirrors actually reflect in Forward+.
	var probe := ReflectionProbe.new()
	probe.position = Vector3(cx, FLOOR + 1.3, mid_z)
	probe.size = Vector3(3.7, 2.8, 4.2)
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.mesh_lod_threshold = 2.0
	add_child(probe)
	# TV on dresser, dead screen with a faint static glow.
	_box(Vector3(cx - 1.5, FLOOR + 1.06, mid_z + 0.35), Vector3(0.4, 0.34, 0.5), Color("#1d1f22"), false, "metal")
	# Carpet with a damp stain.
	_box(Vector3(cx + 0.1, FLOOR + 0.02, mid_z + 0.4), Vector3(2.2, 0.025, 1.7), Color("#4a4442"), false)
	wear.stain(Vector3(cx + 0.1, FLOOR + 0.036, mid_z + 0.4), Vector2(1.1, 0.8), Vector3(-PI / 2, 0, 0),
		Color("#2c2826"), 4.2)
	# Framed picture askew above the bed.
	var frame := _box(Vector3(bed_x, FLOOR + 1.85, BACK_Z + 0.16), Vector3(0.62, 0.5, 0.05), TRIM, false, "wood")
	frame.rotation.z = 0.09
	_box(Vector3(bed_x, FLOOR + 1.85, BACK_Z + 0.19), Vector3(0.5, 0.38, 0.03), Color("#5c6358"), false).rotation.z = 0.09


func _office_corner() -> void:
	# The office is unit 1 (west end): big front window, ice machine outside.
	var cx: float = ROOM_CENTERS[0]
	# OFFICE small neon in the window.
	var office := Label3D.new()
	office.text = "OFFICE"
	office.font_size = 64
	office.modulate = Color("#ff6a55")
	office.outline_size = 0
	office.position = Vector3(cx + 0.85, PAD_TOP + 1.7, FRONT_Z + 0.18)
	office.scale = Vector3.ONE * 0.45
	var office_material := StandardMaterial3D.new()
	office_material.albedo_color = Color("#ff7a60")
	office_material.emission_enabled = true
	office_material.emission = Color("#ff5a3c")
	office_material.emission_energy_multiplier = 2.6
	office_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	office.material_override = office_material
	add_child(office)
	# Ice machine beside the office door.
	var ice := _box(Vector3(cx - 2.6, PAD_TOP + 0.75, FRONT_Z + 0.75), Vector3(1.1, 1.5, 0.8), Color("#5c6668"), true, "metal")
	wear.stain(Vector3(cx - 2.6, PAD_TOP + 0.35, FRONT_Z + 1.16), Vector2(0.9, 0.6), Vector3.ZERO, Color("#3a4132"), 7.7)
	var ice_label := Label3D.new()
	ice_label.text = "ICE"
	ice_label.font_size = 72
	ice_label.modulate = Color("#9fc4d8")
	ice_label.position = Vector3(cx - 2.6, PAD_TOP + 1.1, FRONT_Z + 1.18)
	ice_label.scale = Vector3.ONE * 0.6
	add_child(ice_label)
	# Vending machine glow at the walkway end.
	var vend := _box(Vector3(13.6, PAD_TOP + 0.95, FRONT_Z + 0.5), Vector3(0.9, 1.9, 0.7), Color("#3c2f2a"), true, "metal")
	var vend_panel := _box(Vector3(13.6, PAD_TOP + 1.05, FRONT_Z + 0.87), Vector3(0.62, 1.3, 0.04), Color("#71452e"))
	var vend_material := vend_panel.material_override.duplicate() as StandardMaterial3D
	vend_panel.material_override = vend_material
	vend_material.emission_enabled = true
	vend_material.emission = Color("#c96f3a")
	vend_material.emission_energy_multiplier = 0.9
	var vend_light := OmniLight3D.new()
	vend_light.position = Vector3(13.6, PAD_TOP + 1.2, FRONT_Z + 1.3)
	vend_light.light_color = Color("#c96f3a")
	vend_light.light_energy = 0.4
	vend_light.omni_range = 2.4
	Atmosphere.fade_light(vend_light, 7.0)
	add_child(vend_light)


func _neon_sign() -> void:
	var base := Vector3(Terrain.SIGN_CENTER.x, 0, Terrain.SIGN_CENTER.y)
	var ground_y: float = Terrain.height_at(base.x, base.z)
	# Steel pole with a concrete footing.
	_box(Vector3(base.x, ground_y + 0.25, base.z), Vector3(0.8, 0.5, 0.8), CONCRETE, true, "stone")
	_cylinder(Vector3(base.x, ground_y + 3.6, base.z), 0.09, 0.13, 6.7, METAL, 12, "metal")
	_collision(self, Vector3(base.x, ground_y + 3.0, base.z), Vector3(0.4, 6.0, 0.4))
	# Sign cabinet facing up and down the highway (faces +/-z).
	var cabinet_y := ground_y + 6.6
	_box(Vector3(base.x, cabinet_y, base.z), Vector3(4.4, 2.9, 0.5), Color("#37322e"), true, "metal")
	_box(Vector3(base.x, cabinet_y + 1.52, base.z), Vector3(4.6, 0.14, 0.56), METAL, false, "metal")
	# Neon letters on both faces. Label3D glyphs keep their shapes only without
	# a material override, so the neon brightness lives in HDR modulate values.
	for side: float in [-1.0, 1.0]:
		var face_z := base.z + side * 0.28
		var yaw := 0.0 if side > 0.0 else PI
		var letters := Label3D.new()
		letters.text = "MOTEL"
		letters.font_size = 200
		letters.modulate = Color(0.55, 2.3, 3.4)
		letters.position = Vector3(base.x, cabinet_y + 0.52, face_z)
		letters.rotation.y = yaw
		letters.pixel_size = 0.0042
		add_child(letters)
		if side > 0.0:
			neon_letters.append(letters)
		var vacancy := Label3D.new()
		vacancy.text = "VACANCY"
		vacancy.font_size = 120
		vacancy.modulate = Color(3.4, 0.5, 0.35)
		vacancy.position = Vector3(base.x, cabinet_y - 0.74, face_z)
		vacancy.rotation.y = yaw
		vacancy.pixel_size = 0.0034
		add_child(vacancy)
		if side > 0.0:
			neon_letters.append(vacancy)
	# Cold neon spill on the wet asphalt below.
	neon_light = OmniLight3D.new()
	neon_light.position = Vector3(base.x + 1.2, cabinet_y - 0.8, base.z)
	neon_light.light_color = Color("#4fa8c8")
	neon_light.light_energy = 1.9
	neon_light.omni_range = 13.0
	neon_light.light_volumetric_fog_energy = 1.4
	Atmosphere.fade_light(neon_light, 26.0)
	add_child(neon_light)
	vacancy_light = OmniLight3D.new()
	vacancy_light.position = Vector3(base.x + 0.9, cabinet_y - 1.9, base.z)
	vacancy_light.light_color = Color("#d84f38")
	vacancy_light.light_energy = 0.7
	vacancy_light.omni_range = 7.0
	vacancy_light.light_volumetric_fog_energy = 0.9
	Atmosphere.fade_light(vacancy_light, 18.0)
	add_child(vacancy_light)
	# Small name panel underneath, readable from the lot.
	_box(Vector3(base.x, cabinet_y - 2.15, base.z), Vector3(2.6, 0.7, 0.3), Color("#2e2a26"), false, "metal")
	for side: float in [-1.0, 1.0]:
		var arrow_label := Label3D.new()
		arrow_label.text = "VALE DO MOTEL"
		arrow_label.font_size = 48
		arrow_label.modulate = Color("#e8d9a8")
		arrow_label.position = Vector3(base.x, cabinet_y - 2.15, base.z + side * 0.17)
		arrow_label.rotation.y = 0.0 if side > 0.0 else PI
		arrow_label.pixel_size = 0.0032
		add_child(arrow_label)


func _lot_details() -> void:
	# Gravel edge strip between the lot and the forest, weeds breaking through.
	for i in range(9):
		var angle := i * 0.7
		var x := Terrain.LOT_CENTER.x + cos(angle) * (Terrain.LOT_HALF.x + 1.5)
		var z := Terrain.LOT_CENTER.y + sin(angle * 1.3) * (Terrain.LOT_HALF.y + 2.0)
		wear.stain(grounded(Vector3(x, 0.02, z)) + Vector3.UP * 0.02, Vector2(1.4, 0.9),
			Vector3(-PI / 2, 0, angle), Color("#3f4630"), i * 1.9)
	# The hunters' Maverick is not part of the environment: a weathered pickup
	# belongs to the motel. Reuse the Maverick shell parked nose-in at room 2.
	var car := Vegetation.load_model("vehicles/maverick_v8_gt")
	if car != null:
		var pivot := Node3D.new()
		pivot.position = Vector3(-5.2, Terrain.LOT_HEIGHT + 0.05, -1.4)
		pivot.rotation.y = PI * 0.52
		pivot.add_child(car)
		add_child(pivot)
		var bounds := Vegetation.mesh_bounds(car, Transform3D.IDENTITY)
		var scale_factor := 4.6 / maxf(bounds.size.x, 0.01)
		if bounds.size.z > bounds.size.x:
			scale_factor = 4.6 / bounds.size.z
		car.scale = Vector3.ONE * clampf(scale_factor, 0.2, 3.0)
	# Dumpster behind the wing.
	var dump := _box(Vector3(10.5, PAD_TOP + 0.65, BACK_Z - 1.8), Vector3(2.1, 1.3, 1.2), Color("#37473c"), true, "metal")
	dump.rotation.y = 0.18
	_box(Vector3(10.5, PAD_TOP + 1.34, BACK_Z - 1.8), Vector3(2.15, 0.08, 1.25), Color("#2e3b32"), false, "metal").rotation.y = 0.18
	wear.stain(Vector3(10.5, PAD_TOP + 0.4, BACK_Z - 1.17), Vector2(1.7, 0.7), Vector3.ZERO, Color("#2f3527"), 3.3)


func _power_poles() -> void:
	# Power line along the far side of the highway, poles fading into the fog.
	for z in range(-60, 76, 22):
		var x := Terrain.HIGHWAY_X - 6.4
		var y: float = Terrain.height_at(x, z)
		_cylinder(Vector3(x, y + 3.4, z), 0.09, 0.14, 6.8, Color("#4a3d31"), 9, "wood")
		_box(Vector3(x, y + 6.1, z), Vector3(1.9, 0.12, 0.12), Color("#453a2e"), false, "wood")
		_collision(self, Vector3(x, y + 2.5, z), Vector3(0.3, 5.0, 0.3))
		for side in [-0.75, 0.75]:
			_cylinder(Vector3(x + side, y + 6.28, z), 0.03, 0.03, 0.14, Color("#6b6560"), 6)


func _process(delta: float) -> void:
	_phase += delta
	# Neon: occasional dropouts plus a mains hum flicker.
	var pulse := 0.86 + 0.14 * sin(_phase * 57.0) * sin(_phase * 13.7)
	var dropout := 1.0
	var cycle := fmod(_phase, 4.7)
	if cycle > 3.62 and cycle < 3.74:
		dropout = 0.25
	elif cycle > 4.35 and cycle < 4.41:
		dropout = 0.5
	var power := pulse * dropout
	for letters in neon_letters:
		var base_color := Color(0.55, 2.3, 3.4) if letters.text == "MOTEL" else Color(3.4, 0.5, 0.35)
		letters.modulate = base_color * clampf(power, 0.06, 1.0)
	if neon_light != null:
		neon_light.light_energy = 1.9 * power
	if vacancy_light != null:
		vacancy_light.light_energy = 0.7 * power
	# The dying porch lamp: hard flicker with dark gaps.
	if flicker_lamp >= 0 and flicker_lamp < porch_lamps.size():
		var t := _phase * 11.0
		var sputter := 0.35 + 0.65 * clampf(sin(t) * sin(t * 0.37 + 1.2) * 2.2, -0.2, 1.0)
		if fmod(_phase, 2.9) > 2.35:
			sputter *= 0.12
		porch_lamps[flicker_lamp].light_energy = 1.35 * sputter
		var bulb_material := porch_bulbs[flicker_lamp].material_override as StandardMaterial3D
		if bulb_material != null:
			bulb_material.emission_energy_multiplier = 2.4 * sputter


func _material(color: Color, texture := "") -> StandardMaterial3D:
	var key := texture + color.to_html()
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.88
		if not texture.is_empty():
			var path := "res://assets/textures/" + texture
			material.albedo_texture = _texture(path + "_albedo.jpg")
			material.normal_texture = _texture(path + "_normal.jpg")
			var roughness_map := _texture(path + "_roughness.jpg")
			material.normal_enabled = material.normal_texture != null
			material.normal_scale = 0.68
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			match texture:
				"wood", "bark", "wood_floor":
					Surface.set_roughness(material, roughness_map, 0.82, 0.92)
				"plaster":
					Surface.set_roughness(material, roughness_map, 0.75, 0.93)
				"stone", "granite":
					Surface.set_roughness(material, roughness_map, 0.78, 0.90)
				"metal":
					material.metallic = 0.82
					Surface.set_roughness(material, roughness_map, 0.36, 0.48)
				"asphalt":
					# Wet asphalt: gravel texture darkened, roughness in the wet-mud range.
					material.albedo_texture = _texture("res://assets/textures/gravel_albedo.jpg")
					material.normal_texture = _texture("res://assets/textures/gravel_normal.jpg")
					material.normal_enabled = material.normal_texture != null
					material.roughness = 0.32
				_:
					if roughness_map != null:
						material.roughness = 1.0
						material.roughness_texture = roughness_map
			material.uv1_triplanar = true
			material.uv1_world_triplanar = true
			material.uv1_scale = Vector3.ONE * (0.52 if texture == "ground" else 0.78)
			if texture == "asphalt":
				material.uv1_scale = Vector3.ONE * 1.35
			if texture == "wood_floor":
				material.uv1_scale = Vector3(0.58, 0.66, 0.86)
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


func _mesh(shape: PrimitiveMesh, at: Vector3, color: Color, texture := "") -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = shape
	instance.position = at
	instance.material_override = _material(color, texture)
	add_child(instance)
	return instance


func _box(at: Vector3, size: Vector3, color: Color, solid := false, texture := "") -> MeshInstance3D:
	if not _box_meshes.has(size):
		var box := BoxMesh.new()
		box.size = size
		_box_meshes[size] = box
	var mesh := _mesh(_box_meshes[size], at, color, texture)
	if solid:
		_collision(mesh, Vector3.ZERO, size)
	return mesh


func _collision(parent: Node3D, at: Vector3, size: Vector3) -> void:
	var box := BoxShape3D.new()
	box.size = size
	var body := StaticBody3D.new()
	body.position = at
	parent.add_child(body)
	var collider := CollisionShape3D.new()
	collider.shape = box
	body.add_child(collider)


func _cylinder(at: Vector3, top: float, bottom: float, height: float, color: Color, sides: int, texture := "") -> MeshInstance3D:
	var key := Vector4(top, bottom, height, float(sides))
	if not _cylinder_meshes.has(key):
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = top
		cylinder.bottom_radius = bottom
		cylinder.height = height
		cylinder.radial_segments = sides
		cylinder.rings = 1
		_cylinder_meshes[key] = cylinder
	return _mesh(_cylinder_meshes[key], at, color, texture)
