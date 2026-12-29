## Hospital São Lázaro: térreo com água no tornozelo, subsolo alagado e a sala
## de hidroterapia, funda. Aproveita do Vale do Corvo o céu e os utilitários de
## noite; o resto é próprio.
extends "res://scripts/cases/hospital_art.gd"

const TILE := Color("#aebcae")
const TILE_DARK := Color("#6f8078")
const CEILING := Color("#b4b1a4")
const FLOOR := Color("#9a978a")
const WOOD_OLD := Color("#a08669")
const WALL := 0.3
const LAMP_ENERGY := 6.5
const BASEMENT_Y := -1.2
const POOL_Y := -2.0
const POOL_SURFACE := -1.05

const HALL := 0
const WARD_A := 1
const WARD_B := 2
const RAMP := 3
const CORRIDOR := 4
const GENERATOR := 5
const POOL := 6
const ROOMS: Array[Rect2] = [
	Rect2(-6, -14, 12, 18), Rect2(-22, -20, 16, 24), Rect2(6, -20, 16, 24), Rect2(-3, -26, 6, 12),
	Rect2(-18, -34, 36, 8), Rect2(-18, -46, 12, 12), Rect2(-4, -50, 16, 16),
]
## Ralos por onde a criatura entra e sai de cada sala.
const DRAINS: Array[Vector3] = [
	Vector3(4, 0, -11), Vector3(-20, 0, -17), Vector3(20, 0, -17), Vector3(0, -0.6, -20),
	Vector3(15, -1.2, -30), Vector3(-16, -1.2, -44), Vector3(6, -2.0, -46),
]
## Quadros de força: A (ala oeste), B (ala leste), C (subsolo).
const PANELS: Array[Vector3] = [Vector3(-21.7, 1.45, -9), Vector3(21.7, 1.45, -9), Vector3(-9, 0.3, -26.25)]
const PANEL_ROOMS := [[WARD_A], [WARD_B], [CORRIDOR, GENERATOR]]
const LEVER_AT := Vector3(-2.6, 0.25, -33.75)
const SOCKET_AT := Vector3(1.0, -1.05, -35.6)
## Estrados fora d'água: pisar neles é silencioso, mas quem chega molhado deixa pegada.
const DRY_HEIGHT := 0.14
const DRY: Array[Rect2] = [
	Rect2(-2, -9, 4, 5), Rect2(-19, -10, 5, 4), Rect2(-12.5, -3, 4, 4.5), Rect2(10, -12, 5, 4),
	Rect2(13.5, -4, 4, 4), Rect2(-10, -32, 5, 3.5), Rect2(5, -31.5, 5, 3.5), Rect2(-10.5, -40, 3.5, 3),
]

var doors: Array[Node3D] = []
var extra_points: Array[Vector3] = []
var door_open := [false, false]
var room_lights: Array = []
var panel_leds: Array[StandardMaterial3D] = []
var cable: Node3D
var ripples: Node3D
var arc: OmniLight3D
var _water: StandardMaterial3D
var _clock := 0.0


static func room_of(at: Vector3) -> int:
	for i in range(ROOMS.size()):
		if ROOMS[i].has_point(Vector2(at.x, at.z)):
			return i
	return -1


## Estrado ou o alto da rampa: chão fora d'água dentro do hospital.
static func is_dry(at: Vector3) -> bool:
	if absf(at.x) < 3.0 and at.z < -14.0 and at.z > -24.6:
		return true
	var flat := Vector2(at.x, at.z)
	return DRY.any(func(rect: Rect2) -> bool: return rect.has_point(flat))


static func floor_y(at: Vector3) -> float:
	var flat := Vector2(at.x, at.z)
	var lift := DRY_HEIGHT if DRY.any(func(rect: Rect2) -> bool: return rect.has_point(flat)) else 0.0
	return _base_y(at) + lift


static func _base_y(at: Vector3) -> float:
	if at.z >= -14.0:
		return 0.0
	if at.z > -26.0:
		return BASEMENT_Y * (-14.0 - at.z) / 12.0 if absf(at.x) < 3.0 else 0.0
	if ROOMS[POOL].has_point(Vector2(at.x, at.z)):
		return lerpf(BASEMENT_Y, POOL_Y, clampf((-34.0 - at.z) / 3.0, 0.0, 1.0))
	return BASEMENT_Y


func _ready() -> void:
	_build_sky()
	_floors()
	_walls()
	_doors()
	_furniture()
	_panels()
	_generator()
	_waters()
	_dry_floors()
	_extra_papers()
	_lamps()
	_dressing()
	_facade()
	_car()
	_pines()
	_ridges()
	_wall_collision(Vector3(0, 3, 30), Vector3(66, 8, 1))
	for side: float in [-1.0, 1.0]:
		_wall_collision(Vector3(side * 31, 3, 12), Vector3(1, 8, 40))
		_wall_collision(Vector3(side * 27, 3, 4), Vector3(9, 8, 0.6))
	_wind()
	_environment.ambient_light_energy = 0.6


func follow(eye: Vector3) -> void:
	var inside := eye.z < 4.0 and absf(eye.x) < 22.0
	var depth := 1.0 if inside else 0.0
	_environment.fog_light_color = FOG_NIGHT.lerp(FOG_MINE, depth)
	_environment.ambient_light_color = Color("#6d86a8").lerp(Color("#7d8a80"), depth)


func _process(delta: float) -> void:
	_clock += delta
	if _water != null:
		_water.uv1_offset = Vector3(_clock * 0.012, _clock * 0.019, 0)
	if ripples != null and ripples.visible:
		for i in range(ripples.get_child_count()):
			var ring := ripples.get_child(i) as Node3D
			var phase := fmod(_clock * 0.7 + i / 3.0, 1.0)
			ring.scale = Vector3(0.4 + phase * 1.8, 0.15, 0.4 + phase * 1.8)


func _floor_box(rect: Rect2, y: float, color: Color) -> void:
	var center := rect.get_center()
	_box(Vector3(center.x, y - 0.25, center.y), Vector3(rect.size.x, 0.5, rect.size.y), color, true,
		"hosp_concrete" if y < -0.1 else "hosp_floor")


func _slope(x: float, width: float, z_low: float, y_low: float, z_high: float, y_high: float) -> void:
	var length := Vector2(z_high - z_low, y_high - y_low).length()
	var slab := _box(Vector3(x, (y_low + y_high) / 2.0 - 0.25, (z_low + z_high) / 2.0), Vector3(width, 0.5, length + 0.15),
		FLOOR.darkened(0.15), true, "hosp_concrete")
	slab.rotation.x = -atan((y_high - y_low) / (z_high - z_low))


func _floors() -> void:
	_floor_box(Rect2(-32, 4, 64, 28), 0.0, Color("#59584f"))
	_floor_box(Rect2(-22, -14, 44, 18), 0.0, FLOOR)
	_floor_box(Rect2(-22, -20, 19, 6), 0.0, FLOOR)
	_floor_box(Rect2(3, -20, 19, 6), 0.0, FLOOR)
	_slope(0.0, 6.0, -26.0, BASEMENT_Y, -14.0, 0.0)
	_floor_box(ROOMS[CORRIDOR], BASEMENT_Y, FLOOR.darkened(0.2))
	_floor_box(ROOMS[GENERATOR], BASEMENT_Y, FLOOR.darkened(0.3))
	_floor_box(Rect2(-4, -50, 16, 13), POOL_Y, TILE_DARK)
	_floor_box(Rect2(-4, -37, 3, 3), POOL_Y, TILE_DARK)
	_floor_box(Rect2(3, -37, 9, 3), POOL_Y, TILE_DARK)
	_slope(1.0, 4.0, -37.0, POOL_Y, -34.0, BASEMENT_Y)


func _wall(from: Vector2, to: Vector2, y: float, height: float) -> void:
	_lined_wall(from, to, y, height, TILE)


func _walls() -> void:
	# Térreo: fachada, fundos, laterais e divisórias.
	_wall(Vector2(-22, 4), Vector2(-2, 4), 0, 3.4)
	_wall(Vector2(2, 4), Vector2(22, 4), 0, 3.4)
	_wall(Vector2(-22, -20), Vector2(-6, -20), 0, 3.4)
	_wall(Vector2(6, -20), Vector2(22, -20), 0, 3.4)
	_wall(Vector2(-6, -14), Vector2(-3, -14), 0, 3.4)
	_wall(Vector2(3, -14), Vector2(6, -14), 0, 3.4)
	for side: float in [-1.0, 1.0]:
		_wall(Vector2(side * 22, -20), Vector2(side * 22, 4), 0, 3.4)
		_wall(Vector2(side * 6, -20), Vector2(side * 6, -6), 0, 3.4)
		_wall(Vector2(side * 6, -3), Vector2(side * 6, 4), 0, 3.4)
		_box(Vector3(side * 6, 3.0, -4.5), Vector3(WALL, 0.8, 3.0), TILE, true, "hosp_wall")
		_wall(Vector2(side * 3, -26), Vector2(side * 3, -14), BASEMENT_Y, 4.6)
	# Subsolo.
	_wall(Vector2(-18, -26), Vector2(-3, -26), BASEMENT_Y, 3.4)
	_wall(Vector2(3, -26), Vector2(18, -26), BASEMENT_Y, 3.4)
	_wall(Vector2(-18, -34), Vector2(-13, -34), BASEMENT_Y, 3.4)
	_wall(Vector2(-10, -34), Vector2(-1, -34), BASEMENT_Y, 3.4)
	_wall(Vector2(3, -34), Vector2(18, -34), BASEMENT_Y, 3.4)
	for x: float in [-18.0, 18.0]:
		_wall(Vector2(x, -34), Vector2(x, -26), BASEMENT_Y, 3.4)
	_wall(Vector2(-18, -46), Vector2(-18, -34), BASEMENT_Y, 3.4)
	_wall(Vector2(-6, -46), Vector2(-6, -34), BASEMENT_Y, 3.4)
	_wall(Vector2(-18, -46), Vector2(-6, -46), BASEMENT_Y, 3.4)
	_wall(Vector2(-4, -50), Vector2(-4, -34), POOL_Y, 4.4)
	_wall(Vector2(12, -50), Vector2(12, -34), POOL_Y, 4.4)
	_wall(Vector2(-4, -50), Vector2(12, -50), POOL_Y, 4.4)
	_wall(Vector2(-4, -34), Vector2(-1, -34), POOL_Y, 0.8)
	_wall(Vector2(3, -34), Vector2(12, -34), POOL_Y, 0.8)
	# Vergas das portas do subsolo.
	_box(Vector3(1, 1.95, -34), Vector3(4, 0.6, WALL), TILE, true, "hosp_wall")
	_box(Vector3(-11.5, 1.95, -34), Vector3(3, 0.6, WALL), TILE, true, "hosp_wall")
	# Tetos.
	for i in range(ROOMS.size()):
		var rect := ROOMS[i]
		var top := 3.5 if i <= WARD_B else (3.2 if i == RAMP else 2.3)
		var center := rect.get_center()
		_box(Vector3(center.x, top, center.y), Vector3(rect.size.x, 0.2, rect.size.y), CEILING, true, "hosp_ceiling")
		if i == RAMP:
			continue
		# Vigas atravessando o teto.
		var beams := int(rect.size.y / 3.6)
		for beam in range(beams):
			var z := rect.position.y + rect.size.y * (beam + 1.0) / (beams + 1.0)
			_box(Vector3(center.x, top - 0.18, z), Vector3(rect.size.x, 0.16, 0.22), CEILING.darkened(0.22), false, "hosp_wall")
	for side: float in [-1.0, 1.0]:
		_door_frame(Vector3(side * 6, 0, -4.5), 3.0, 2.6, false)
	_door_frame(Vector3(0, 0, 4), 4.0, 2.7, true)
	_door_frame(Vector3(0, 0, -14), 6.0, 2.7, true)
	_door_frame(Vector3(1, BASEMENT_Y, -34), 4.0, 2.25, true)
	_door_frame(Vector3(-11.5, BASEMENT_Y, -34), 3.0, 2.25, true)


func _doors() -> void:
	var specs := [[Vector3(6, 1.3, -4.5), Vector3(0.18, 2.6, 3.0)], [Vector3(0, 1.3, -14), Vector3(6.0, 2.6, 0.18)]]
	for spec: Array in specs:
		var door := Node3D.new()
		add_child(door)
		var at: Vector3 = spec[0]
		var size: Vector3 = spec[1]
		var bars := 9
		for i in range(bars):
			var along := (i + 0.5) / bars - 0.5
			var offset := Vector3(along * size.x, 0, 0) if size.x > size.z else Vector3(0, 0, along * size.z)
			var bar := _cylinder(at + offset, 0.035, 0.035, size.y, METAL, 8, "metal")
			bar.reparent(door)
		var rail := _box(at + Vector3.UP * 0.2, Vector3(maxf(size.x, 0.1), 0.14, maxf(size.z, 0.1)), METAL, false, "metal")
		rail.reparent(door)
		var body := _shape_collision(door, at, BoxShape3D.new())
		(body.get_child(0) as CollisionShape3D).shape.size = size
		doors.append(door)


func set_door(number: int, open: bool) -> void:
	var index := number - 1
	if door_open[index] == open:
		return
	door_open[index] = open
	doors[index].visible = not open
	for body: CollisionShape3D in doors[index].find_children("*", "CollisionShape3D", true, false):
		body.set_deferred(&"disabled", open)


func _bed(at: Vector3, yaw: float, dressed := true) -> void:
	var seed_value := int(absf(at.x * 7.0 + at.z * 13.0))
	_iron_bed(at, yaw, dressed, seed_value)
	_wall_collision(at + Vector3.UP * 0.4, Vector3(0.9, 0.8, 1.9) if absf(sin(yaw)) < 0.5 else Vector3(1.9, 0.8, 0.9))


## Mesa de madeira; devolve onde fica o que se examina sobre o tampo.
func _desk(at: Vector3) -> Vector3:
	var table := Vegetation.load_model("wooden_table_02")
	if table != null and Hero.fit(table, 0.0, Vector3.AXIS_Y, 0.9, at):
		add_child(table)
	elif table != null:
		table.free()
	_wall_collision(at + Vector3.UP * 0.45, Vector3(1.3, 0.9, 0.75))
	return at + Vector3.UP * 0.93


func _furniture() -> void:
	var book := _desk(Vector3(-3.6, 0, -9))
	add_child(Evidence.ledger(book, true))
	var works := _desk(Vector3(-16, 0, -2))
	add_child(Evidence.ledger(works, false))
	var recorder := _desk(Vector3(-19.5, 0, -16.5))
	_box(recorder + Vector3.UP * 0.06, Vector3(0.34, 0.12, 0.24), Color("#2b2b2e"), false, "metal")
	for x: float in [-0.08, 0.08]:
		_cylinder(recorder + Vector3(x, 0.13, 0), 0.055, 0.055, 0.02, Color("#8b8f96"), 16, "metal")
	for z: float in [-12.0, -6.0]:
		_bed(Vector3(-20, 0, z + 2.5), PI / 2.0, z < -9.0)
		_bed(Vector3(-9, 0, z - 4.0), 0.3, z > -9.0)
	for z: float in [-16.0, -11.0, -1.0, 1.5]:
		_bed(Vector3(20, 0, z), -PI / 2.0, z != -11.0)
	# Fileiras de leitos das duas alas.
	for z: float in [-14.5, 1.0]:
		_bed(Vector3(-20, 0, z), PI / 2.0, z > 0.0)
	for x: float in [-18.5, -15.2, -9.0]:
		_bed(Vector3(x, 0, -18.7), 0.0, x != -15.2)
	for x: float in [-18.0, -13.5]:
		_bed(Vector3(x, 0, 2.5), PI, x < -15.0)
	for z: float in [-12.5, -8.5, 0.5]:
		_bed(Vector3(7.4, 0, z), PI / 2.0, z != -8.5)
	# Desenhos de criança: uma figura sem pele repetida.
	var drawings := Vector3(16, 1.5, -19.8)
	for i in range(5):
		_drawing(drawings + Vector3((i - 2) * 0.62, 0.12 * sin(i * 2.4), 0.012), i + 3)
	var nurse := _desk(Vector3(12, 0, -3.5))
	add_child(Evidence.ledger(nurse, true))
	var files := _desk(Vector3(19, 0, -18))
	add_child(Evidence.ledger(files, false))
	_steel_locker(Vector3(14, BASEMENT_Y, -26.55), true)
	for x: float in [10.0, 11.0, 16.0]:
		_steel_locker(Vector3(x, BASEMENT_Y, -26.55), false)
	var manual := _desk(Vector3(-16.5, BASEMENT_Y, -37))
	add_child(Evidence.ledger(manual, true))
	var apron := Vector3(-2.6, -1.0, -38.5)
	_box(apron + Vector3(0, -0.55, 0), Vector3(0.5, 0.9, 0.5), TRIM_TILE, true, "hosp_tile")
	var cloth := _material(Color("#d8d3c4"), "hosp_fabric")
	_surface(Kit.soft_box(Vector3(0.46, 0.08, 0.58), 0.01, 5), cloth, apron + Vector3(0, -0.06, 0))
	_surface(Kit.soft_box(Vector3(0.05, 0.52, 0.44), 0.0, 6), cloth, apron + Vector3(0.24, -0.3, 0))
	_box(apron + Vector3(0.272, -0.22, 0.05), Vector3(0.006, 0.09, 0.14), Color("#7c2018"))
	# Banheiras e barras da hidroterapia.
	for x: float in [1.0, 6.0, 10.0]:
		_bathtub(Vector3(x, POOL_Y, -48.6))
	for z: float in [-46.0, -40.0]:
		_pipe(Vector3(11.6, -0.6, z - 1.5), Vector3(11.6, -0.6, z + 1.5), 0.03)
	clue_points = [book, works, recorder, drawings, nurse, files,
		Vector3(14, -0.1, -26.9), manual, apron]


## O que sobrou no hospital, encostado nas paredes, e as tubulações.
func _dressing() -> void:
	var west := PI / 2.0
	var east := -PI / 2.0
	var low := Vector3(0, BASEMENT_Y, 0)
	# Recepção.
	_prop("drawer_cabinet", Vector3(-5.55, 0, -11.5), west, true)
	_prop("wheelchair_01", Vector3(4.8, 0, 1.6), -2.3, true)
	_prop("metal_stool_01", Vector3(-4.7, 0, -8.2))
	_prop("cardboard_box_01", Vector3(5.4, 0, -12.9), 0.4)
	_prop("cardboard_box_01", Vector3(5.0, 0, -13.3), -0.7)
	_prop("wall_clock", Vector3(5.82, 2.35, -9), east)
	# Ala oeste.
	_prop("vintage_cabinet_01", Vector3(-12, 0, -19.45), 0.0, true)
	_prop("metal_trash_can", Vector3(-20.6, 0, 3.4), PI, true)
	_prop("wheelchair_01", Vector3(-8.2, 0, 1.8), 2.6, true)
	_prop("drawer_cabinet", Vector3(-6.45, 0, -14.5), east, true)
	_prop("Shelf_01", Vector3(-17, 0, 3.7), PI, true)
	_prop("metal_stool_01", Vector3(-18.6, 0, -8.6))
	_prop("medical_box", Vector3(-18.6, 0.88, -8.6), 0.5)
	# Ala leste.
	_prop("Shelf_01", Vector3(8.6, 0, -19.7), 0.0, true)
	_prop("vintage_cabinet_01", Vector3(16, 0, 3.45), PI, true)
	_prop("wheelchair_01", Vector3(10.2, 0, -16.8), 0.7, true)
	_prop("cardboard_box_01", Vector3(21.2, 0, -19.2), 0.2)
	_prop("cardboard_box_01", Vector3(20.6, 0, -19.3), 1.3)
	_prop("drawer_cabinet", Vector3(6.55, 0, -13), west, true)
	# Subsolo.
	_prop("utility_box_01", Vector3(-6, 0.0, -26.4) + low, PI, true)
	_prop("metal_trash_can", Vector3(16.6, 0, -33.4) + low, 0.0, true)
	_prop("metal_tool_chest", Vector3(-7, 0.0, -45.4) + low, 0.0, true, 1.3)
	_prop("Shelf_01", Vector3(-17.7, 0, -42) + low, west, true)
	_prop("cardboard_box_01", Vector3(-17.2, 0, -45.2) + low, 0.5, false, 1.4)
	_prop("metal_stool_01", Vector3(-8, 0, -43.5) + low)
	# Recepção: balcão, cadeiras de espera e soro esquecido.
	_counter(Vector3(-2.9, 0, -13.2), 3.4)
	for i in range(4):
		var chair := Vegetation.load_model("painted_wooden_chair_01")
		if chair != null and Hero.fit(chair, PI / 2.0, Vector3.AXIS_Y, 0.95, Vector3(-5.45, 0, -1.6 + i * 0.75)):
			add_child(chair)
		elif chair != null:
			chair.free()
	_wall_collision(Vector3(-5.45, 0.4, -0.5), Vector3(0.6, 0.8, 2.9))
	for spot: Array in [[Vector3(-20.6, 0, -4.9), 0.0], [Vector3(-20.6, 0, -13.2), 0.05], [Vector3(-10.2, 0, -10.6), -0.1],
			[Vector3(20.6, 0, 0.2), 0.0], [Vector3(20.6, 0, -14.6), 0.08], [Vector3(8.6, 0, 1.6), 0.0], [Vector3(3.6, 0, -12.6), 0.3]]:
		_drip_stand(spot[0], spot[1])
	for spot: Array in [[Vector3(-19.4, 0, -6.5), 0.0], [Vector3(-19.4, 0, -12.6), 0.15], [Vector3(19.4, 0, -13.5), 0.0],
			[Vector3(19.4, 0, -6.0), -0.2], [Vector3(8.4, 0, -10.5), 0.1]]:
		_folding_screen(spot[0], spot[1])
	_debris(Rect2(-5.5, -13, 11, 16), 0.09, 60, 1)
	_debris(Rect2(-21, -19, 14, 22), 0.09, 80, 2)
	_debris(Rect2(7, -19, 14, 22), 0.09, 80, 3)
	_debris(Rect2(-17, -33.5, 34, 7), BASEMENT_Y + 0.12, 70, 4)
	_debris(Rect2(-17.5, -45.5, 11, 11), BASEMENT_Y + 0.12, 30, 5)
	_debris(Rect2(-3.5, -49, 15, 12), POOL_SURFACE, 30, 6)
	# Janelas das alas.
	for z: float in [-15.0, -8.0, -1.0]:
		_tall_window(Vector3(-21.82, 2.15, z + 1.5), Vector3.RIGHT)
		_tall_window(Vector3(21.82, 2.15, z + 1.5), Vector3.LEFT)
	# Canos: teto do corredor, parede do gerador e a hidroterapia.
	for z: float in [-26.55, -33.4]:
		_pipe(Vector3(-17.8, 0.86, z), Vector3(17.8, 0.86, z), 0.07, z > -30.0)
	_pipe(Vector3(-17.8, 0.72, -26.8), Vector3(17.8, 0.72, -26.8), 0.04)
	_pipe(Vector3(-17.75, 0.55, -45.6), Vector3(-6.3, 0.55, -45.6), 0.09, true)
	_pipe(Vector3(-6.4, -1.2, -45.6), Vector3(-6.4, 1.0, -45.6), 0.09)
	_pipe(Vector3(-3.7, 0.3, -49.7), Vector3(11.7, 0.3, -49.7), 0.08, true)
	_pipe(Vector3(-3.7, -0.1, -49.7), Vector3(11.7, -0.1, -49.7), 0.045)
	for x: float in [2.2, 7.2, 11.2]:
		_pipe(Vector3(x, -2.0, -49.75), Vector3(x, 0.3, -49.75), 0.045)
	for side: float in [-1.0, 1.0]:
		_pipe(Vector3(side * 5.7, 3.15, -13.6), Vector3(side * 5.7, 3.15, 3.6), 0.055, side > 0.0)


func _panels() -> void:
	for i in range(PANELS.size()):
		var at := PANELS[i]
		var side := Vector3(1, 0, 0) if i == 0 else (Vector3(-1, 0, 0) if i == 1 else Vector3(0, 0, -1))
		_prop("power_box_01", at - side * 0.12, atan2(side.x, side.z), false, 1.25)
		var led := StandardMaterial3D.new()
		led.emission_enabled = true
		led.emission = Color("#d13022")
		led.emission_energy_multiplier = 2.5
		var lamp := _box(at + side * 0.09 + Vector3.UP * 0.22, Vector3(0.05, 0.05, 0.05), Color("#d13022"))
		lamp.material_override = led
		panel_leds.append(led)
		for x: float in [-0.1, 0.0, 0.1]:
			var slot := Vector3(0, -0.05, x) if i < 2 else Vector3(x, -0.05, 0)
			_cylinder(at + slot + side * 0.09, 0.028, 0.028, 0.14, Color("#c8c1ac"), 10)


func _generator() -> void:
	var at := Vector3(-12, BASEMENT_Y, -42)
	_box(at + Vector3.UP * 0.12, Vector3(2.7, 0.24, 1.5), Color("#8a877c"), false, "hosp_concrete")
	_prop("portable_generator", at + Vector3.UP * 0.24, 0.0, false, 2.3)
	_wall_collision(at + Vector3.UP * 0.75, Vector3(2.6, 1.5, 1.3))
	_pipe(at + Vector3(-0.9, 1.0, -0.3), at + Vector3(-0.9, 2.4, -0.3), 0.07)
	var run: Array[Vector3] = [at + Vector3(1.0, 0.5, 0.4), at + Vector3(1.8, 0.05, 0.9), Vector3(-6.2, -1.1, -35.4),
		Vector3(-3.6, -1.1, -34.2), LEVER_AT + Vector3(-0.2, -0.2, -0.05)]
	for i in range(run.size() - 1):
		_timber(run[i], run[i + 1], 0.035, 1.0, Color("#161616"))
	_box(LEVER_AT, Vector3(0.36, 0.5, 0.14), Color("#8a2a20"), false, "metal")
	_timber(LEVER_AT + Vector3(0.08, -0.05, 0.08), LEVER_AT + Vector3(0.08, 0.22, 0.3), 0.022, 1.0, METAL)
	cable = Node3D.new()
	add_child(cable)
	var path: Array[Vector3] = [LEVER_AT + Vector3(0.1, -0.25, 0), Vector3(-1.2, -1.15, -33.6), Vector3(0.2, -1.2, -34.4), SOCKET_AT]
	for i in range(path.size() - 1):
		var piece := _cylinder((path[i] + path[i + 1]) / 2.0, 0.045, 0.045, path[i].distance_to(path[i + 1]), Color("#181818"), 8)
		piece.quaternion = Quaternion(Vector3.UP, path[i].direction_to(path[i + 1]))
		piece.reparent(cable)
	cable.hide()
	arc = OmniLight3D.new()
	arc.position = Vector3(4, -0.6, -42)
	arc.light_color = Color("#9cc9ff")
	arc.omni_range = 13.0
	arc.light_energy = 0.0
	arc.hide()
	add_child(arc)


func _water_plane(rect: Rect2, y: float) -> void:
	var plane := PlaneMesh.new()
	plane.size = rect.size
	var node := MeshInstance3D.new()
	node.mesh = plane
	node.material_override = _water
	node.position = Vector3(rect.get_center().x, y, rect.get_center().y)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _waters() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 12
	noise.frequency = 0.02
	var normal := NoiseTexture2D.new()
	normal.seamless = true
	normal.as_normal_map = true
	normal.bump_strength = 2.5
	normal.noise = noise
	_water = StandardMaterial3D.new()
	_water.albedo_color = Color(0.07, 0.12, 0.1, 0.72)
	_water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_water.roughness = 0.06
	_water.metallic = 0.35
	_water.normal_enabled = true
	_water.normal_texture = normal
	_water.uv1_triplanar = true
	_water.uv1_world_triplanar = true
	_water.uv1_scale = Vector3.ONE * 0.35
	for i in [HALL, WARD_A, WARD_B]:
		_water_plane(ROOMS[i], 0.09)
	_water_plane(ROOMS[CORRIDOR], BASEMENT_Y + 0.12)
	_water_plane(ROOMS[GENERATOR], BASEMENT_Y + 0.12)
	_water_plane(ROOMS[POOL], POOL_SURFACE)
	_water_plane(Rect2(-3, -26, 6, 1.4), BASEMENT_Y + 0.12)
	ripples = Node3D.new()
	add_child(ripples)
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color(0.55, 0.68, 0.66, 0.5)
	pale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for i in range(3):
		var torus := TorusMesh.new()
		torus.inner_radius = 0.48
		torus.outer_radius = 0.52
		var ring := MeshInstance3D.new()
		ring.mesh = torus
		ring.material_override = pale
		ripples.add_child(ring)
	ripples.hide()


## Estrados de tábua, com a borda chanfrada para dar para subir andando.
func _dry_floors() -> void:
	for rect in DRY:
		var center := rect.get_center()
		var base := _base_y(Vector3(center.x, 0, center.y))
		var boards := maxi(1, roundi(rect.size.x / 0.45))
		var width := rect.size.x / boards
		for i in range(boards):
			var x := rect.position.x + width * (i + 0.5)
			_box(Vector3(x, base + DRY_HEIGHT - 0.03, center.y), Vector3(width - 0.03, 0.06, rect.size.y),
				Color("#9c8f7c").darkened(0.12 * float(i % 3)), false, "hosp_plank")
		for z: float in [rect.position.y + 0.15, center.y, rect.end.y - 0.15]:
			_box(Vector3(center.x, base + 0.045, z), Vector3(rect.size.x, 0.09, 0.14), Color("#4a4238"), false, "hosp_plank")
		var shape := ConvexPolygonShape3D.new()
		var points := PackedVector3Array()
		var half := rect.size / 2.0
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			points.append(Vector3(corner.x * half.x, DRY_HEIGHT, corner.y * half.y))
			points.append(Vector3(corner.x * (half.x + 0.3), 0.0, corner.y * (half.y + 0.3)))
		shape.points = points
		_shape_collision(self, Vector3(center.x, base, center.y), shape)


## Papéis que não dizem nada sobre o caso: quem investiga precisa escolher.
func _extra_papers() -> void:
	var menu := _desk(Vector3(4.4, 0, -1.0))
	var shots := _desk(Vector3(8.0, 0, -18.6))
	var rota := _desk(Vector3(-6.0, BASEMENT_Y, -33.0))
	for at: Vector3 in [menu, shots, rota]:
		_box(at + Vector3.UP * 0.005, Vector3(0.24, 0.01, 0.32), Color("#d9d2bd"), false, "plaster")
	extra_points = [menu, shots, rota]


static func water_surface(room: int) -> float:
	if room == POOL:
		return POOL_SURFACE
	return BASEMENT_Y + 0.12 if room >= CORRIDOR else 0.09


func _lamps() -> void:
	var spots := [
		[], [Vector3(-14, 3.0, -2), Vector3(-14, 3.0, -14)], [Vector3(14, 3.0, -2), Vector3(14, 3.0, -14)], [],
		[Vector3(-9, 1.9, -30), Vector3(9, 1.9, -30)], [Vector3(-12, 1.9, -40)], [],
	]
	for room: int in range(spots.size()):
		var lights: Array = []
		for at: Vector3 in spots[room]:
			var light := OmniLight3D.new()
			light.position = at
			light.light_color = Color("#ffe2b0")
			light.light_energy = LAMP_ENERGY
			light.omni_range = 14.0
			light.omni_attenuation = 0.7
			light.hide()
			add_child(light)
			var top := 3.4 if at.y > 1.95 else 2.2
			_prop("mounted_fluorescent_lights", Vector3(at.x, top, at.z), 0.0, false, 1.3)
			var bulb := _box(Vector3(at.x, top - 0.07, at.z), Vector3(1.05, 0.025, 0.46), Color("#76736a"), false, "metal")
			lights.append([light, bulb])
		room_lights.append(lights)
	# Luzes de emergência: o mínimo para se orientar.
	for at: Vector3 in [Vector3(0, 2.9, -13.5), Vector3(-6.4, 2.8, -4.5), Vector3(6.4, 2.8, -4.5), Vector3(0, 2.0, -25.5),
			Vector3(1, 1.6, -34.4), Vector3(8, 1.2, -49.4)]:
		var light := OmniLight3D.new()
		light.position = at
		light.light_color = Color("#c2402a")
		light.light_energy = 1.8
		light.omni_range = 8.5
		add_child(light)
		_glow(_box(at + Vector3.UP * 0.12, Vector3(0.16, 0.1, 0.1), Color("#c2402a")), Color("#d8452c"), 2.0)


func set_powered(panel: int, on: bool, flicker := 1.0) -> void:
	panel_leds[panel].emission = Color("#35d05a") if on else Color("#d13022")
	for room: int in PANEL_ROOMS[panel]:
		for pair: Array in room_lights[room]:
			var light: OmniLight3D = pair[0]
			light.visible = on
			light.light_energy = LAMP_ENERGY * flicker
			_glow(pair[1], Color("#fff0c8") if on else Color("#76736a"), 3.0 * flicker if on else 0.0)


func _facade() -> void:
	# Andares de cima, mortos, só para a silhueta.
	_box(Vector3(0, 6.6, -8), Vector3(44.6, 6.0, 24.6), TILE.darkened(0.45), false, "plaster")
	for floor_index in range(2):
		for i in range(14):
			var x := -20.8 + i * 3.2
			var at := Vector3(x, 4.9 + floor_index * 2.8, 4.34)
			_box(at, Vector3(1.3, 1.6, 0.08), Color("#111519"), false, "metal")
			_box(at + Vector3(0, -0.86, 0.06), Vector3(1.55, 0.12, 0.18), TILE, false, "plaster")
	_box(Vector3(0, 3.75, 4.5), Vector3(8.0, 0.25, 1.6), TILE_DARK, false, "plaster")
	for x: float in [-3.6, 3.6]:
		_box(Vector3(x, 1.8, 5.1), Vector3(0.3, 3.6, 0.3), TILE, true, "plaster")
		_lantern(Vector3(x * 0.75, 2.7, 4.5), 2.4).omni_range = 8.0
	var sign := Label3D.new()
	sign.text = "HOSPITAL SÃO LÁZARO"
	sign.font_size = 72
	sign.pixel_size = 0.008
	sign.modulate = Color("#b8b09a")
	sign.position = Vector3(0, 4.05, 5.32)
	add_child(sign)


func _pines() -> void:
	var builder := Forest3D.new()
	builder.rng.seed = 6161
	var needles := ShaderMaterial.new()
	needles.shader = Forest3D.PineNeedles
	var bark := _material(Color("#4f4540"), "bark")
	var meshes: Array[ArrayMesh] = []
	for kind in range(4):
		meshes.append(builder._tree(bark, needles, kind, true))
	builder.free()
	var batches: Array[Array] = [[], [], [], []]
	var rng := RandomNumberGenerator.new()
	rng.seed = 64
	var planted := 0
	while planted < 260:
		var at := Vector3(rng.randf_range(-46, 46), 0, rng.randf_range(-62, 40))
		if (absf(at.x) < 24.0 and at.z < 6.0 and at.z > -52.0) or (absf(at.x) < 13.0 and at.z > 0.0 and at.z < 30.0):
			continue
		var height := rng.randf_range(8.0, 14.0)
		batches[planted % 4].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(height, height, height)), at))
		planted += 1
	for kind in range(4):
		_scatter(meshes[kind], batches[kind], null)
