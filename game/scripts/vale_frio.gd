## Fazenda Vale Frio: três regiões separadas por porteiras, uma por etapa da dedução.
extends "res://scripts/farm_art.gd"

const Weather := preload("res://scripts/weather.gd")
const BARN_CENTER := Vector3(8, 0, -30)
## Deslocamento dos móveis do celeiro em relação ao prédio original.
const BARN_SHIFT := Vector3(-2, 0, -22)
const CHAPEL_CENTER := Vector3(20, 0, -64)
const WELL_AT := Vector3(14.5, 0, 4.0)
const BUNK_CENTER := Vector3(-27, 0, 2)
const DRAG_FROM := Vector2(8.4, -34.2)
const DRAG_TO := Vector2(5.0, -44.0)
const HOUSE_CLUE_VARIANTS := [
	Vector3(-7, 1.25 + Terrain.HOUSE_PAD, -1.4),
	Vector3(-11.1, 1.58 + Terrain.HOUSE_PAD, 1.6),
	Vector3(-7.32, 1.30 + Terrain.HOUSE_PAD, -1.95),
]

const REGION_COVER := [
	[Vector3(-12.9, 0, 5.4), Vector3(-3.1, 0, 5.4), Vector3(-12.9, 0, -3.4), Vector3(-3.1, 0, -3.4),
		Vector3(-22.9, 0, 4.9), Vector3(-31.0, 0, -1.0), Vector3(19.0, 0, -4.0), Vector3(-19.0, 0, 9.0)],
	[Vector3(3.0, 0, -26.0), Vector3(13.0, 0, -26.0), Vector3(3.0, 0, -34.0), Vector3(13.0, 0, -34.0),
		Vector3(-27.0, 0, -26.5), Vector3(-13.0, 0, -33.0), Vector3(23.0, 0, -27.0), Vector3(30.0, 0, -33.0)],
	[Vector3(0.0, 0, -64.5), Vector3(12.0, 0, -64.5), Vector3(0.0, 0, -74.5), Vector3(12.0, 0, -74.5),
		Vector3(17.0, 0, -60.5), Vector3(23.0, 0, -68.0), Vector3(-6.0, 0, -66.0), Vector3(6.0, 0, -80.0)],
]
## Lápides: 0–2 na fila oeste, 3–5 na fila leste (onde o sino da capela alcança).
const GRAVE_NAMES := ["E. HARGROVE", "J. HARGROVE", "A. COLE", "M. PRICE", "R. HARGROVE", "L. WARD"]
const WEEK_DATES := ["12·XI·1978", "15·XI·1978", "17·XI·1978"]
const OTHER_DATES := ["03·III·1969", "21·VII·1974", "09·I·1981"]
const GRAVE_OFFSETS := [
	Vector3(-2.8, 0, -3.2), Vector3(-2.8, 0, -0.5), Vector3(-2.8, 0, 2.2),
	Vector3(2.8, 0, -3.2), Vector3(2.8, 0, -0.5), Vector3(2.8, 0, 2.2),
]

var layout: Dictionary = {}
var graves: Array[Vector3] = []
var gate_leaves: Array = [[], []]
var gate_open := [false, false]
var photo_at := Vector3.ZERO
var letter_at := Vector3.ZERO
var coveiro_at := Vector3.ZERO
var margaret_at := Vector3.ZERO
var headstones_at := Vector3.ZERO
var micro_clue_points: Dictionary = {}
var _variants := RandomNumberGenerator.new()


## Três provas independentes: data na semana, fila leste e sempre-viva. Só juntas
## apontam uma única cova; o sorteio depende da semente para os dois jogadores.
static func grave_layout(seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + 41
	var east := [3, 4, 5]
	var correct: int = east.pop_at(rng.randi() % 3)
	var dated_east: int = east.pop_at(rng.randi() % 2)
	var flowered_east: int = east[0]
	var west: int = rng.randi() % 3
	return {"correct": correct, "dated": [correct, dated_east, west], "flowered": [correct, west, flowered_east]}


func _enter_tree() -> void:
	Terrain.use_layout(true)


func _ready() -> void:
	_variants.seed = case_seed * 7919 + 17 if case_seed != 0 else 23
	house_clue_at = HOUSE_CLUE_VARIANTS[_variants.randi() % HOUSE_CLUE_VARIANTS.size()]
	layout = grave_layout(case_seed)
	var atmosphere := Atmosphere.new()
	add_child(atmosphere)
	var sky := _texture("res://assets/textures/sky_overcast.hdr")
	atmosphere.build(sky)
	var porch_light := grounded(Vector3(-6.59, 2.02, 5.55))
	porch_shaft = atmosphere.add_shaft(porch_light, Vector3(-5.0, 0.06, 9.25), Color("#ffc58d"),
		PORCH_SHAFT_ENERGY, 23.0, 5.5, PORCH_SHAFT_OPACITY)
	porch_shaft.light_volumetric_fog_energy = PORCH_SHAFT_FOG_ENERGY
	porch_beam = (porch_shaft.get_child(0) as MeshInstance3D).material_override as ShaderMaterial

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

	var furnishings := Detail.new()
	furnishings.name = "InteriorProps"
	add_child(furnishings)
	_casarao(atmosphere, furnishings)
	_celeiro(furnishings)
	_dress_interiors(furnishings)
	furnishings.release_models()
	_alojamento()
	_poco_e_horta()
	_creek_bridge()
	_generator_shed(atmosphere)
	_stable_and_silo()
	_capela()
	_cemiterio(atmosphere)
	_dress_up()
	_scatter_papers()
	_room_fills()
	_porteiras()
	_car()
	_entrance_sign()
	_power_line()

	var forest := Forest.new()
	forest.name = "Forest"
	add_child(forest)
	forest.populate(_material(Color("#675750"), "bark"))
	var landscape := Landscape.new()
	landscape.name = "MountainLandscape"
	add_child(landscape)
	landscape.build(_texture("res://assets/textures/granite_albedo.jpg"),
		_texture("res://assets/textures/granite_normal.jpg"), _texture("res://assets/textures/ground_albedo.jpg"))
	_fallen_timber()
	var valley := Terrain.VALLEY
	for x: float in [valley.position.x, valley.end.x]:
		_fence(Vector3(x, 0, valley.position.y), Vector3(x, 0, valley.end.y))
	for z: float in [valley.position.y, valley.end.y]:
		_fence(Vector3(valley.position.x, 0, z), Vector3(valley.end.x, 0, z))
	_add_ambience(forest.perimeter_perches)
	var detail := Detail.new()
	detail.name = "TerrainDetail"
	add_child(detail)
	detail.populate()
	var ground_at := func(x: float, z: float) -> float: return grounded(Vector3(x, 0, z)).y
	Weather.mist(self, Rect2(-26, -40, 52, 58), 14, ground_at, Color("#46566a"), 52)


## Um dos lugares da pista nesta partida. Sem semente (testes e prévias), o primeiro.
func _spot(spots: Array) -> Vector3:
	return spots[0] if case_seed == 0 else spots[_variants.randi() % spots.size()]


func _casarao(atmosphere: Atmosphere, furnishings: Detail) -> void:
	var house := grounded(Vector3(-8, 0, 1))
	var house_size := Vector2(9, 8)
	var house_height := 3.4
	_building(house, house_size, house_height, false)
	atmosphere.clear_indoor_fog(house + Vector3.UP * (house_height * 0.5),
		Vector3(house_size.x - 0.24, house_height - 0.14, house_size.y - 0.24))
	var table_at := Vector3(-7, 0, -1.74)
	if furnishings._place("wooden_table_02", table_at, 1.19, 1, 0.0) == null:
		_table(grounded(table_at))
	add_child(Evidence.ledger(house_clue_at, false))
	_house_furniture(grounded(Vector3(-11.1, 0, 1.6)), furnishings)


func _celeiro(furnishings: Detail) -> void:
	_building(grounded(BARN_CENTER), Vector2(9, 7), 4.3, true)
	var table := grounded(Vector3(8, 0, -31.6))
	_table(table)
	var receipt_at := _spot([table + Vector3(0.1, 1.17, 0.05),
		grounded(Vector3(12.75, 0.0, -10.25) + BARN_SHIFT) + Vector3.UP * 0.72,
		grounded(Vector3(12.70, 0.0, -9.55) + BARN_SHIFT) + Vector3.UP * 1.34])
	add_child(Evidence.torn_receipt(receipt_at))
	micro_clue_points[&"receipt"] = receipt_at
	barn_clue_at = receipt_at
	for at: Vector3 in [Vector3(12.75, 0.35, -10.25), Vector3(12.60, 0.35, -9.2), Vector3(12.70, 0.98, -9.55)]:
		_bale(grounded(at + BARN_SHIFT), Vector3(1.04, 0.63, 0.94), int(absf(at.y * 100.0 + at.z * 10.0)))
	var stump := grounded(Vector3(24.6, 0, -26.2))
	_cylinder(stump + Vector3.UP * 0.22, 0.27, 0.33, 0.44, TRIM, 12, "bark")
	var watch_at := _spot([stump + Vector3.UP * 0.45, grounded(Vector3(23.6, 0.06, -25.2)),
		grounded(Vector3(25.6, 0.06, -27.2))])
	add_child(Evidence.stopped_watch(watch_at))
	micro_clue_points[&"watch"] = watch_at + Vector3.UP * 0.05
	var drag_from := grounded(Vector3(DRAG_FROM.x, 0, DRAG_FROM.y))
	var drag_to := grounded(Vector3(DRAG_TO.x, 0, DRAG_TO.y))
	Evidence.drag_marks(self, drag_from, drag_to)
	var drag_mid := drag_from.lerp(drag_to, _spot([Vector3(0.35, 0, 0), Vector3(0.6, 0, 0), Vector3(0.85, 0, 0)]).x)
	micro_clue_points[&"drag"] = grounded(Vector3(drag_mid.x, 0, drag_mid.z)) + Vector3.UP * 0.12


func _dress_interiors(props: Detail) -> void:
	props._place("painted_wooden_chair_01", Vector3(-8.15, 0.02, -1.38), 1.03, 1, 1.2)
	props._place("painted_wooden_chair_01", Vector3(-5.9, 0.02, -1.64), 1.03, 1, -1.25)
	var lower_crate := props._place("wooden_crate_02", Vector3(-10.8, 0.02, -2.18), 0.85, 0, 0.25)
	var upper_crate := props._place("wooden_crate_02", Vector3(-10.87, 0.68, -2.19), 0.66, 0, -0.18)
	props.seat_crate_stack(lower_crate, upper_crate, FLOOR_TOP - 0.02)
	props._place("wooden_lantern_01", Vector3(-7.32, 1.19, -1.95), 0.32, 1, 0.3)
	props._place("jug_01", Vector3(-7.79, 1.19, -1.84), 0.22, 1, -0.42)
	_interior_light(grounded(Vector3(-7.30, 1.49, -1.84)), 3.1, 5.3)
	for index in range(3):
		var at := Vector3(-9.12 + index * 1.08, 1.44 + sin(index * 1.8) * 0.23, -2.822)
		var portrait := props._place("fancy_picture_frame_01", at, [0.52, 0.63, 0.48][index], 1, 0.0)
		if portrait != null:
			portrait.rotation.z = [0.055, -0.032, 0.025][index]
	_corner_web(grounded(Vector3(-12.29, 2.96, -2.81)), 1.0)
	wear.stain(grounded(Vector3(-11.95, 0.54, -2.873)), Vector2(0.84, 0.94), Vector3.ZERO, Color("#342f27"), 7.0)

	var d := BARN_SHIFT
	lower_crate = props._place("wooden_crate_02", Vector3(7.0, 0.02, -10.55) + d, 1.08, 0, -0.19)
	upper_crate = props._place("wooden_crate_02", Vector3(7.1, 0.86, -10.51) + d, 0.68, 0, 0.37)
	props.seat_crate_stack(lower_crate, upper_crate, FLOOR_TOP - 0.02)
	props._place("wine_barrel_01", Vector3(12.83, 0.02, -6.72) + d, 1.06, 1, 0.3)
	props._place("wine_barrel_01", Vector3(13.53, 0.02, -7.58) + d, 0.89, 1, 1.6)
	props._place("wooden_bucket_01", Vector3(11.92, FLOOR_TOP, -8.79) + d, 0.44, 1, 0.55)
	props._place("wooden_lantern_01", Vector3(9.18, 2.37, -8.42) + d, 0.43, 1, -0.2)
	_timber(grounded(Vector3(9.18, 2.77, -8.42) + d), grounded(Vector3(9.18, 4.31, -8.42) + d), 0.013, 1.0, METAL, "metal")
	_interior_light(grounded(Vector3(9.18, 2.44, -8.36) + d), 3.6, 6.7)
	for i in range(3):
		var tool := grounded(Vector3(13.46 + i * 0.30, 0.02, -10.57) + d)
		var handle := tool + Vector3(0.12 - i * 0.1, 1.66 - i * 0.12, -0.58)
		_timber(tool, handle, 0.031, 0.9, WOOD, "wood")
		var blade := _box(handle + Vector3.UP * 0.14, Vector3(0.26, 0.31, 0.04), METAL, false, "metal")
		blade.rotation.x = -0.28
	_corner_web(grounded(Vector3(5.72, 3.72, -11.32) + d), 1.38)
	wear.stain(grounded(Vector3(13.24, 0.85, -11.372) + d), Vector2(1.76, 1.49), Vector3.ZERO, Color("#3b3328"), 5.0)


func _alojamento() -> void:
	var at := grounded(BUNK_CENTER)
	_box(at + Vector3.UP * (FLOOR_TOP - 0.08), Vector3(7.0, 0.16, 5.0), TRIM, true, "wood_floor").name = "BunkhouseFloor"
	_box(at + Vector3(0, 1.3, -2.5), Vector3(7.0, 2.6, 0.18), WOOD, true, "wood")
	for side: float in [-1.0, 1.0]:
		_box(at + Vector3(side * 3.5, 1.3, 0), Vector3(0.18, 2.6, 5.0), WOOD, true, "wood")
		_box(at + Vector3(side * 2.2, 1.3, 2.5), Vector3(2.6, 2.6, 0.18), WOOD, true, "wood")
		for i in range(18):
			_box(at + Vector3(side * 3.61, 1.28, (i - 8.5) * 0.27), Vector3(0.04, 2.5, 0.23),
				WOOD.darkened(0.07 * (i % 4)), false, "wood")
	_box(at + Vector3(0, 2.38, 2.5), Vector3(1.8, 0.44, 0.18), TRIM, true, "wood")
	_gable(at, 3.85, 5.6, 2.6, 1.25, Color("#565457"))
	for bunk: Vector3 in [Vector3(-2.7, 0, -1.6), Vector3(-2.7, 0, 0.5), Vector3(2.7, 0, -1.6)]:
		_collision(self, at + bunk + Vector3.UP * 0.36, Vector3(1.1, 0.16, 1.85))
		_cot(at + bunk, int(absf(bunk.x * 3.0 + bunk.z * 5.0)))
	var stand := at + Vector3(1.4, 0, -1.9)
	_chest(stand, Vector3(0.9, 0.84, 0.55))
	photo_at = _spot([stand + Vector3(0, 0.93, 0.05), at + Vector3(-2.7, 0.72, 0.5), at + Vector3(2.7, 0.72, -1.6)])
	var frame := _box(photo_at, Vector3(0.34, 0.26, 0.03), Color("#2c2320"), false, "wood")
	frame.rotation.x = -0.25
	_box(photo_at + Vector3(0, 0, 0.022), Vector3(0.28, 0.20, 0.008), Color("#b9ad91"), false, "plaster")
	_box(photo_at + Vector3(0.06, 0.02, 0.028), Vector3(0.07, 0.08, 0.004), Color("#14110f"))
	_lantern(at + Vector3(0.9, 1.9, -2.3), 2.2)
	_lantern(at + Vector3(-1.15, 1.9, 2.72), 1.4)


func _poco_e_horta() -> void:
	var well := grounded(WELL_AT)
	for i in range(16):
		var angle := i * TAU / 16.0
		var radial := Vector3(sin(angle), 0, cos(angle))
		for course in range(3):
			var stone := _box(well + radial * 0.82 + Vector3.UP * (0.14 + course * 0.26), Vector3(0.34, 0.25, 0.24),
				STONE.darkened(0.08 * ((i + course) % 3)), false, "stone")
			stone.rotation.y = angle
	var mouth := _cylinder(well + Vector3.UP * 0.70, 0.66, 0.66, 0.04, Color("#07090c"), 20)
	var ring := CylinderShape3D.new()
	ring.radius = 0.96
	ring.height = 1.0
	_shape_collision(mouth, Vector3.DOWN * 0.2, ring)
	for x: float in [-0.92, 0.92]:
		_box(well + Vector3(x, 1.15, 0), Vector3(0.14, 2.3, 0.14), TRIM, true, "wood")
	_box(well + Vector3(0, 2.0, 0), Vector3(2.0, 0.10, 0.10), WOOD, false, "wood")
	_gable(well, 1.15, 1.2, 2.25, 0.55, ROOF)
	var shelf := well + Vector3(-1.25, 0, 0.25)
	_box(shelf + Vector3.UP * 0.42, Vector3(0.5, 0.84, 0.5), STONE, true, "stone")
	letter_at = _spot([shelf + Vector3(0, 0.87, 0), grounded(Vector3(WELL_AT.x + 0.2, 0.06, WELL_AT.z + 1.55)),
		grounded(Vector3(WELL_AT.x + 1.6, 0.06, WELL_AT.z - 0.4))])
	var envelope := _box(letter_at, Vector3(0.30, 0.012, 0.20), Color("#c7a774"), false, "plaster")
	envelope.rotation.y = 0.5
	_box(letter_at + Vector3(0, 0.009, 0), Vector3(0.05, 0.006, 0.05), Color("#7e2f24"))
	_lantern(well + Vector3(-0.92, 1.55, 0.17), 1.9)
	var garden := Terrain.VALE_GARDEN
	for row in range(4):
		var z := garden.y - 1.6 + row * 1.05
		_box(grounded(Vector3(garden.x + 1.4, 0.07, z - 1.4)), Vector3(3.6, 0.16, 0.5), Color("#5a4636"), false, "ground")
		for i in range(8):
			var sprout := grounded(Vector3(garden.x - 0.2 + i * 0.45, 0.26, z - 1.4))
			_box(sprout, Vector3(0.025, 0.24, 0.025), Color("#6d6a3f")).rotation.z = sin(i * 2.7 + row) * 0.5


func _capela() -> void:
	var at := grounded(CHAPEL_CENTER)
	_box(at + Vector3.UP * (FLOOR_TOP - 0.08), Vector3(5.0, 0.16, 6.0), STONE.darkened(0.3), true, "granite").name = "ChapelFloor"
	_box(at + Vector3(0, 1.6, -3.0), Vector3(5.0, 3.2, 0.24), PLASTER.darkened(0.25), true, "plaster")
	for side: float in [-1.0, 1.0]:
		_box(at + Vector3(side * 2.5, 1.6, 0), Vector3(0.24, 3.2, 6.0), PLASTER.darkened(0.25), true, "plaster")
		_box(at + Vector3(side * 1.75, 1.6, 3.0), Vector3(1.5, 3.2, 0.24), PLASTER.darkened(0.25), true, "plaster")
		_box(at + Vector3(side * 2.6, 0.3, 0), Vector3(0.12, 0.6, 6.1), STONE, false, "stone")
	_box(at + Vector3(0, 2.86, 3.0), Vector3(2.0, 0.68, 0.24), TRIM, true, "wood")
	_gable(at, 2.8, 6.6, 3.2, 1.7, Color("#4c4a50"))
	var tower := at + Vector3(0, 5.2, 2.2)
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			_box(tower + Vector3(x, 0.45, z), Vector3(0.12, 0.9, 0.12), TRIM, false, "wood")
	_gable(tower, 0.75, 1.3, 0.9, 0.55, ROOF)
	_cylinder(tower + Vector3.UP * 0.45, 0.12, 0.30, 0.42, Color("#7d6a43"), 14, "metal").name = "ChapelBell"
	_box(tower + Vector3.UP * 1.95, Vector3(0.09, 0.8, 0.09), TRIM)
	_box(tower + Vector3.UP * 2.1, Vector3(0.45, 0.09, 0.09), TRIM)
	for row in range(3):
		for side: float in [-1.0, 1.0]:
			_collision(self, at + Vector3(side * 1.35, 0.42, -0.6 + row * 1.05), Vector3(1.5, 0.12, 0.4))
			_bench(at + Vector3(side * 1.35, 0.0, -0.6 + row * 1.05), PI, 1.5)
	var lectern := at + Vector3(0, 0, -2.1)
	_collision(self, lectern + Vector3.UP * 0.55, Vector3(0.75, 1.1, 0.45))
	for part: Array in [[0.05, Vector3(0.7, 0.1, 0.48)], [0.13, Vector3(0.56, 0.07, 0.38)], [0.58, Vector3(0.26, 0.86, 0.22)],
			[1.02, Vector3(0.44, 0.05, 0.32)], [1.09, Vector3(0.78, 0.07, 0.5)]]:
		_box(lectern + Vector3.UP * part[0], part[1], TRIM, false, "wood")
	coveiro_at = _spot([lectern + Vector3(0, 1.17, 0), at + Vector3(1.35, 0.56, -0.6), at + Vector3(1.35, 0.56, 0.45)])
	add_child(Evidence.ledger(coveiro_at, true))
	var pew := at + Vector3(-1.75, 0, -2.05)
	_chest(pew, Vector3(0.9, 0.76, 0.55))
	margaret_at = _spot([pew + Vector3(0, 0.82, 0), at + Vector3(-1.35, 0.56, -0.6), at + Vector3(-1.35, 0.56, 1.5)])
	add_child(Evidence.ledger(margaret_at, false))
	_interior_light(at + Vector3(0.55, 1.2, -2.3), 2.6, 5.5)
	_lantern(at + Vector3(1.35, 2.2, 3.18), 2.0)


func _cemiterio(atmosphere: Atmosphere) -> void:
	var center := Terrain.VALE_CEMETERY
	var at := grounded(Vector3(center.x, 0, center.y))
	var corners: Array[Vector3] = [Vector3(-1.28, 0, 4.71), Vector3(-5.35, 0, 4.71),
		Vector3(-5.35, 0, -4.58), Vector3(5.35, 0, -4.58), Vector3(5.35, 0, 4.71), Vector3(1.28, 0, 4.71)]
	for i in range(1, corners.size()):
		_graveyard_fence(Vector3(at.x, 0, at.z) + corners[i - 1], Vector3(at.x, 0, at.z) + corners[i])
	var gate := grounded(Vector3(at.x, 0, at.z + 4.71))
	for x: float in [-1.24, 1.24]:
		for course in range(7):
			_box(gate + Vector3(x, 0.14 + course * 0.25, 0), Vector3(0.49, 0.241, 0.52),
				STONE.darkened(0.07 * (course % 3)), true, "granite")
		_box(gate + Vector3(x, 1.82, 0), Vector3(0.64, 0.12, 0.64), STONE, true, "granite")
	_lantern(gate + Vector3(-1.24, 2.08, 0), 2.6)
	_lantern(at + Vector3(4.9, 1.5, -4.2), 2.0)
	_lantern(at + Vector3(-4.9, 1.5, -1.0), 1.5)
	headstones_at = gate + Vector3(1.24, 1.25, 0.28)
	_box(headstones_at, Vector3(0.42, 0.32, 0.04), Color("#4b4d50"), false, "granite")
	graves.clear()
	var dated := 0
	var other := 0
	for i in range(GRAVE_OFFSETS.size()):
		var offset: Vector3 = GRAVE_OFFSETS[i]
		var marker := grounded(Vector3(center.x + offset.x, 0, center.y + offset.z))
		var date: String
		if i in layout.dated:
			date = WEEK_DATES[dated]
			dated += 1
		else:
			date = OTHER_DATES[other]
			other += 1
		_family_marker(marker, i, "%s\n† %s" % [GRAVE_NAMES[i], date])
		graves.append(marker)
		if i in layout.flowered:
			_sempre_viva(marker + Vector3(0.42, 0, 0.30))
		var mound := grounded(Vector3(marker.x, 0, center.y + offset.z + 1.05)) + Vector3.UP * 0.4
		if i == layout.correct:
			grave_at = mound
		else:
			_grave_mound(mound)
	grave_cover = _grave_mound(grave_at)
	_box(grave_at + Vector3(0, -0.385, 0), Vector3(1.05, 0.02, 1.6), Color("#201a1a"))
	bones = Node3D.new()
	bones.name = "Bones"
	add_child(bones)
	Evidence.scatter_bones(bones, grave_at + Vector3.DOWN * 0.34)
	bones.hide()
	ember = _box(grave_at + Vector3(0, -0.3, 0), Vector3(0.75, 0.1, 1.2), Color("#f38738"))
	ember.material_override = _material(Color("#f38738")).duplicate()
	var ember_material := ember.material_override as StandardMaterial3D
	ember_material.emission_enabled = true
	ember_material.emission = Color("#f96f18")
	ember.hide()
	flame = OmniLight3D.new()
	flame.position = grave_at + Vector3.UP * 0.45
	flame.light_color = Color("#ff742d")
	flame.omni_range = 8
	flame.light_energy = 2.6
	flame.hide()
	add_child(flame)
	_moon_bounce(at + Vector3(-1.9, 4.9, 5.25), 17.0, 2.6)
	atmosphere.add_shaft(at + Vector3(-3.8, 6.6, -4.5), at + Vector3(0, 0.35, -0.5),
		Color("#adbfde"), 0.62, 19.0, 9.0, 0.072)


func _grave_mound(center: Vector3) -> MeshInstance3D:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 26
	for ring in range(8):
		var t := ring / 7.0
		for i in range(SIDES):
			var angle := TAU * i / float(SIDES)
			var edge := 1.0 + 0.10 * cos(angle * 3.0) + 0.072 * sin(angle * 7.0)
			var x := sin(angle) * 0.62 * t * edge
			var z := cos(angle) * 0.90 * t * edge
			var y := 0.225 * (1.0 - t * t) - 0.022 + t * (1.0 - t) * 0.185 * sin(angle * 6.0)
			surface.add_vertex(center + Vector3(x, y - 0.4, z))
	for ring in range(7):
		for i in range(SIDES):
			var a := ring * SIDES + i
			var b := ring * SIDES + ((i + 1) % SIDES)
			for index in [a, b + SIDES, a + SIDES]:
				surface.add_index(index)
			if ring > 0:
				for index in [a, b, b + SIDES]:
					surface.add_index(index)
	surface.generate_normals()
	var mound := MeshInstance3D.new()
	mound.mesh = surface.commit()
	mound.material_override = _material(Color("#766250"), "ground")
	add_child(mound)
	return mound


func _sempre_viva(at: Vector3) -> void:
	for i in range(9):
		var lean := Vector3(sin(i * 2.4) * 0.10, 0.20 + 0.04 * (i % 3), cos(i * 2.4) * 0.07)
		var base := grounded(Vector3(at.x, 0, at.z))
		_timber(base, base + lean, 0.006, 0.8, Color("#6d6a3f"))
		var head := _cylinder(base + lean, 0.028, 0.012, 0.028, Color("#c99b3f"), 8)
		head.name = "SempreViva"


## Cercas de um lado a outro do vale com duas folhas articuladas sobre a estrada.
func _porteiras() -> void:
	var valley := Terrain.VALLEY
	var gates := [Terrain.GATE_ONE, Terrain.GATE_TWO]
	for index in range(gates.size()):
		var gate: Vector2 = gates[index]
		_fence(Vector3(valley.position.x, 0, gate.y), Vector3(gate.x - 2.2, 0, gate.y))
		_fence(Vector3(gate.x + 2.2, 0, gate.y), Vector3(valley.end.x, 0, gate.y))
		for side: float in [-1.0, 1.0]:
			var hinge := Node3D.new()
			hinge.name = "Gate%d_%d" % [index + 1, 0 if side < 0 else 1]
			hinge.position = grounded(Vector3(gate.x + side * 2.2, 0, gate.y))
			add_child(hinge)
			_box(hinge.position + Vector3.UP * 0.85, Vector3(0.26, 1.7, 0.26), TRIM, true, "wood")
			for y: float in [0.38, 0.78, 1.18]:
				_box(Vector3(-side * 1.1, y, 0), Vector3(2.16, 0.13, 0.09), WOOD, false, "wood").reparent(hinge, false)
			var brace := _box(Vector3(-side * 1.1, 0.78, 0.06), Vector3(2.3, 0.10, 0.06), TRIM, false, "wood")
			brace.rotation.z = side * 0.36
			brace.reparent(hinge, false)
			_collision(hinge, Vector3(-side * 1.1, 0.95, 0), Vector3(2.2, 1.9, 0.2))
			gate_leaves[index].append(hinge)
		var chain := _box(grounded(Vector3(gate.x, 0.85, gate.y + 0.1)), Vector3(0.34, 0.09, 0.07), METAL, false, "metal")
		chain.name = "GateChain%d" % (index + 1)


## Abre a porteira 1 ou 2; o estado vem das provas, igual nos dois jogadores.
func set_gate(number: int, open: bool) -> void:
	var index := number - 1
	if gate_open[index] == open:
		return
	gate_open[index] = open
	(get_node("GateChain%d" % number) as Node3D).visible = not open
	for hinge: Node3D in gate_leaves[index]:
		var side := 1.0 if hinge.name.ends_with("_1") else -1.0
		var tween := create_tween()
		tween.tween_property(hinge, "rotation:y", -side * 1.75 if open else 0.0, 1.6)


## Ordem das nove provas: três por etapa (casarão, celeiro, cemitério).
## Luz de preenchimento dos cômodos e do cemitério: clareia tudo por igual,
## o que é prova e o que não é.
func _room_fills() -> void:
	for at: Vector3 in [Vector3(-7.4, 2.5, -0.6), Vector3(-25.6, 2.4, 1.4), Vector3(8.1, 2.9, -30.6),
			Vector3(19.4, 3.0, -65.2), Vector3(7.2, 2.8, -66.0)]:
		var light := OmniLight3D.new()
		light.add_to_group(&"room_fill")
		light.position = at
		light.light_color = Color("#ffc08a")
		light.light_energy = 1.3
		light.omni_range = 6.0
		light.omni_attenuation = 0.8
		light.light_specular = 0.1
		Atmosphere.fade_light(light, 16.0)
		add_child(light)


## Móveis e detalhes que não carregam pista nenhuma.
func _dress_up() -> void:
	var house := grounded(Vector3(-8, 0, 1))
	_prop("farm/Sofa_01", house + Vector3(2.6, 0.01, 2.2), PI)
	_prop("barrel_stove", house + Vector3(3.6, 0.01, -2.9), -0.5, Vector3.ONE * 1.1)
	_cylinder(house + Vector3(3.6, 2.15, -2.9), 0.09, 0.09, 2.4, METAL, 14, "metal")
	_prop("GothicCabinet_01", house + Vector3(1.0, 0.01, 3.25), PI, Vector3(0.85, 0.9, 0.6))
	_prop("farm/wooden_stool_01", house + Vector3(3.1, 0.01, -2.1), 0.3)
	_rug(house + Vector3(0.4, 0.008, 0.4), Vector2(2.6, 1.9), Color("#7d4a3c"), Color("#b39a72"))

	var bunk := grounded(BUNK_CENTER)
	_prop("barrel_stove", bunk + Vector3(2.9, FLOOR_TOP, 0.9), -1.2)
	_cylinder(bunk + Vector3(2.9, 1.75, 0.9), 0.08, 0.08, 1.75, METAL, 14, "metal")
	_prop("farm/wooden_stool_01", bunk + Vector3(-1.4, FLOOR_TOP, -0.6), 0.8)
	_prop("farm/wooden_stool_01", bunk + Vector3(1.5, FLOOR_TOP, 0.4), -0.4)
	# Varal com as roupas dos três.
	_timber(bunk + Vector3(-1.0, 1.95, -2.35), bunk + Vector3(0.7, 1.95, -2.35), 0.012, 1.0, METAL, "metal")
	for i in range(3):
		_shirt(bunk + Vector3(-0.75 + i * 0.6, 1.62 - 0.03 * i, -2.32), [Color("#9a6a4c"), Color("#5f6f86"), Color("#8d8466")][i], 50 + i)
	_rug(bunk + Vector3(0.1, FLOOR_TOP, 0.2), Vector2(1.5, 1.1), Color("#6d6350"), Color("#453c30"))
	for side: float in [-1.0, 1.0]:
		_gable_wall(bunk + Vector3(0, 0, side * 2.5), 3.5, 2.6, 1.14, WOOD)

	var chapel := grounded(CHAPEL_CENTER)
	for z: float in [-1.4, 0.7]:
		_arch_window(chapel + Vector3(-2.37, 1.75, z), PI / 2.0)
		_arch_window(chapel + Vector3(2.37, 1.75, z), -PI / 2.0)
	_gable_wall(chapel + Vector3(0, 0, -3.0), 2.5, 3.2, 1.52, TRIM)
	_gable_wall(chapel + Vector3(0, 0, 3.0), 2.5, 3.2, 1.52, TRIM)
	for z: float in [-1.9, 0.0, 1.9]:
		_box(chapel + Vector3(0, 3.1, z), Vector3(4.8, 0.17, 0.16), TRIM, false, "wood")
		_box(chapel + Vector3(0, 3.8, z), Vector3(0.14, 1.3, 0.14), TRIM, false, "wood")
	_box(chapel + Vector3(0, 2.25, -2.85), Vector3(0.1, 1.0, 0.07), WOOD.darkened(0.3), false, "wood")
	_box(chapel + Vector3(0, 2.45, -2.85), Vector3(0.55, 0.1, 0.07), WOOD.darkened(0.3), false, "wood")
	_prop("brass_candleholders", chapel + Vector3(0, 0.99, -2.62), 0.0, Vector3.ONE * 0.6)
	_box(chapel + Vector3(0, 0.45, -2.62), Vector3(1.5, 0.9, 0.42), TRIM, false, "wood")
	_soft(Vector3(1.66, 0.04, 0.5), 0.0, 60, Color("#cfc7b0"), chapel + Vector3(0, 0.93, -2.62))
	_rug(chapel + Vector3(0, 0.0, 0.4), Vector2(1.0, 3.4), Color("#7a302c"), Color("#b08a4c"))

	var barn := grounded(BARN_CENTER)
	_prop("farm/wooden_ladder", barn + Vector3(-3.6, FLOOR_TOP, -2.9), 0.25, Vector3(1.0, 2.6, 1.0))
	var tools: Array = [["farm/sledgehammer_01", -1.0, 1.55], ["farm/wooden_axe", -0.4, 1.45], ["farm/handsaw_wood", 0.3, 1.5],
		["farm/wooden_axe", 0.9, 1.5]]
	for tool: Array in tools:
		_prop(tool[0], barn + Vector3(tool[1], tool[2], -3.3), PI / 2.0 if (tool[0] as String).ends_with("handsaw_wood") else 0.0,
			Vector3.ONE * 1.1)
	_box(barn + Vector3(0, 1.78, -3.36), Vector3(2.6, 0.12, 0.08), TRIM, false, "wood")
	_box(barn + Vector3(3.2, 1.35, -3.22), Vector3(1.9, 0.07, 0.42), WOOD, false, "wood")
	_box(barn + Vector3(3.2, 1.95, -3.22), Vector3(1.9, 0.07, 0.42), WOOD, false, "wood")
	for i in range(5):
		_cylinder(barn + Vector3(2.45 + i * 0.36, 1.51, -3.22), 0.09, 0.11, 0.24, Color("#6d5a48"), 14, "metal")
	for i in range(3):
		_sack(barn + Vector3(-3.9 + i * 0.12, FLOOR_TOP, -0.6 + i * 0.55), 1.0 - 0.08 * i, 0.7 * i)
	_bale(barn + Vector3(-3.7, 0.33, 1.6), Vector3(1.04, 0.63, 0.94), 7)


## Papéis soltos pelo vale (pilot_case.EXTRAS, na mesma ordem), cada um com a
## sua forma: passagem, carta, talho na parede, telegrama, bilhete, caderneta...
var _extras: Array[Vector3] = []


func extra_points() -> Array[Vector3]:
	return _extras


func _scatter_papers() -> void:
	var house := grounded(Vector3(-8, 0, 1))
	var bunk := grounded(BUNK_CENTER)
	var barn := grounded(BARN_CENTER)
	var chapel := grounded(CHAPEL_CENTER)
	var cemetery := Terrain.VALE_CEMETERY
	var stable := grounded(Vector3(Terrain.VALE_STABLE.x, 0, Terrain.VALE_STABLE.y)) + Vector3(-2.38, 0, 0)
	var shed := grounded(Vector3(Terrain.VALE_SHED.x, 0, Terrain.VALE_SHED.y))
	var ticket := _paper(bunk + Vector3(-1.4, 0.47, -0.6), Vector2(0.17, 0.08), Color("#c9a86a"), 0.5)
	var letter := _paper(shed + Vector3(-0.82, 1.045, -0.66), Vector2(0.2, 0.27), Color("#cfc5a8"), -0.3)
	# O talho fica na própria parede do alojamento.
	var carved := bunk + Vector3(-3.38, 1.15, 1.2)
	_box(carved + Vector3(-0.015, 0, 0), Vector3(0.02, 0.34, 0.6), Color("#8a7358"), false, "wood")
	for row in range(3):
		for i in range(7 - row):
			var cut := _box(carved + Vector3(0.0, 0.09 - row * 0.09, -0.21 + i * 0.065), Vector3(0.004, 0.06, 0.012), Color("#d8c39a"))
			cut.rotation.x = 0.2 * sin(i * 3.0 + row)
	var telegram := _paper(house + Vector3(2.6, 0.5, 2.1), Vector2(0.22, 0.15), Color("#d9c060"), 0.2)
	var note := _paper(barn + Vector3(3.05, 1.4, -3.2), Vector2(0.15, 0.12), Color("#d6cfb8"), 0.9)
	var notebook := stable + Vector3(2.83, 0.94, 1.36)
	_box(notebook, Vector3(0.17, 0.035, 0.23), Color("#4a2e22"), false, "wood")
	_paper(notebook + Vector3.UP * 0.02, Vector2(0.14, 0.2), Color("#cfd3bd"), 0.0)
	var recipe := _paper(chapel + Vector3(1.35, 0.49, 1.5), Vector2(0.16, 0.2), Color("#c9bb98"), -0.6)
	var missal := _paper(grounded(Vector3(cemetery.x - 2.3, 0.07, cemetery.y + 3.9)), Vector2(0.18, 0.25), Color("#e4d6bd"), 0.4)
	var list := _paper(house + Vector3(3.1, 0.47, -2.1), Vector2(0.13, 0.22), Color("#d8d2bd"), -0.2)
	var almanac := bunk + Vector3(1.5, 0.47, 0.4)
	_box(almanac, Vector3(0.18, 0.022, 0.24), Color("#6e3b30"), false, "wood")
	_extras = [ticket, letter, carved, telegram, note, notebook, recipe, missal, list, almanac]


## Uma folha pousada, com linhas de tinta; devolve onde ela está.
func _paper(at: Vector3, size: Vector2, tint: Color, turn: float) -> Vector3:
	var sheet := _box(at, Vector3(size.x, 0.006, size.y), tint)
	sheet.rotation.y = turn
	for i in range(4):
		var line := _box(Vector3(0, 0.0045, size.y * (-0.3 + i * 0.19)), Vector3(size.x * (0.74 - 0.1 * (i % 3)), 0.001, 0.006),
			Color("#2c2a28"))
		line.reparent(sheet, false)
	return at


func proof_points() -> Array[Vector3]:
	return [house_clue_at, photo_at, letter_at, micro_clue_points[&"receipt"], micro_clue_points[&"drag"],
		micro_clue_points[&"watch"], coveiro_at, margaret_at, headstones_at]


## Quinas e árvores onde a aparição ronda, na região da etapa atual.
func region_cover(stage: int) -> Array[Dictionary]:
	var spots: Array = REGION_COVER[clampi(stage, 1, 3) - 1]
	var cover: Array[Dictionary] = []
	for spot: Vector3 in spots:
		cover.append({"kind": &"corner", "at": spot})
	return cover


func show_grave(stage: int) -> void:
	grave_cover.visible = stage == 0
	bones.visible = stage == 1 or stage == 2
	ember.visible = stage == 3
	flame.visible = stage == 3
	# Sal, gasolina e labaredas: o fogo agora fica 45 s na tela.
	_ritual_stage = ItemFx.show_ritual(self, _ritual_stage, stage, ember, flame)
	if stage != 3:
		fire_sound.stop()
	elif fire_sound.stream != null and not fire_sound.playing:
		fire_sound.play()


func _hum_points() -> Array[Vector3]:
	return [Vector3(3.3, 3.8, 10.9), Vector3(12.0, 3.8, -20.0)]


func _creak_points() -> Array[Vector3]:
	var barn: Array[Vector3] = [Vector3(10.0, 2.6, -5.3) + BARN_SHIFT, Vector3(13.7, 3.65, -9.9) + BARN_SHIFT]
	var all: Array[Vector3] = [Vector3(-8.5, 1.4, 4.0), Vector3(-11.4, 2.6, -1.3)]
	all.append_array(barn)
	return all


func _power_poles() -> Array[Vector3]:
	return [Vector3(-15, 0, 73), Vector3(-5, 0, 59), Vector3(10.5, 0, 54.6),
		Vector3(10.5, 0, 38.5), Vector3(5.2, 0, 25.8), Vector3(3.3, 0, 10.9),
		Vector3(12.0, 0, -20.0), Vector3(23.0, 0, -25.0)]


func _wet_road() -> void:
	for spot: Array in [[-2.24, 20.75, 1.38, 2.55, 1.0], [-3.25, 22.45, 0.74, 1.28, 4.5], [0.43, 22.85, 0.78, 1.62, 4.0],
			[0.47, 16.75, 0.68, 1.87, 3.0], [-0.86, 10.4, 0.68, 1.64, 6.0], [-7.15, 6.94, 0.78, 0.45, 8.0],
			[1.44, -6.42, 0.56, 1.34, 14.0], [-9.3, 70.0, 0.87, 1.86, 16.0], [-1.5, 58.3, 1.17, 0.65, 17.0],
			[6.55, 54.1, 0.89, 1.04, 18.0], [5.65, 41.3, 0.68, 1.68, 19.0], [6.2, -23.4, 1.1, 0.6, 20.0],
			[4.9, -33.6, 1.04, 1.61, 21.0], [2.0, -46.0, 0.9, 1.2, 24.0], [-5.2, -56.3, 1.10, 1.42, 22.0], [-11.7, -74.5, 0.52, 1.18, 23.0]]:
		wear.puddle(Vector2(spot[0], spot[1]), Vector2(spot[2], spot[3]), spot[4])
	wear.puddle(Terrain.BRIDGE_CENTER, Vector2(15.0, 1.7), 25.0, Terrain.road_grade(Terrain.BRIDGE_CENTER.y) - 0.65)


func _fallen_timber_spans() -> Array[Vector4]:
	return [Vector4(5.4, 8.6, 8.2, 6.9), Vector4(-15.2, 8.3, -17.6, 6.5), Vector4(17.4, -41.2, 19.5, -39.3),
		Vector4(-19.1, -49.7, -21.7, -53.1)]
