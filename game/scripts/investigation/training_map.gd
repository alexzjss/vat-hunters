## Cenário do mini caso de teste: casa, galpão, um trecho de mata e o Maverick.
## Só para a sessão B3 provar as ferramentas; não entra na campanha.
extends "res://scripts/cases/remanso_kit.gd"

const Trail := preload("res://scripts/investigation/trail.gd")
const Folk := preload("res://scripts/creatures/townsfolk.gd")

const HOUSE := Rect2(-7, -8, 13, 9)
const SHED := Rect2(12, -12, 8, 8)
const CAR := Vector3(-3, 0, 16.43)
const DAY_FOG := Color("#8f9ba6")

var trail: Trail
var alzira: Node3D
var body: Node3D
var tarp: Node3D
var ghost: Node3D
## Marcas que só o ultravioleta mostra.
var uv_marks: Dictionary = {}
var lamps: Dictionary = {}
var chair: Node3D
var guitar: Node3D
var case_box: Node3D
var _sun: DirectionalLight3D


func _ready() -> void:
	_sky()
	_box(Vector3(0, -0.05, 0), Vector3(110, 0.1, 110), Color("#9a9c84"), true, "forest_floor")
	_box(Vector3(0, 0.006, 13), Vector3(110, 0.012, 7), Color("#a9a59c"), false, "gravel")
	_house()
	_shed()
	_car()
	_woods()
	_people()
	for side: Array in [[Vector3(0, 2, -34), Vector3(70, 4, 0.4)], [Vector3(0, 2, 22), Vector3(70, 4, 0.4)],
			[Vector3(-30, 2, 0), Vector3(0.4, 4, 70)], [Vector3(34, 2, 0), Vector3(0.4, 4, 70)]]:
		_wall_collision(side[0], side[1])


## Um céu próprio e simples: o ambiente de verdade virá da B2 (day_cycle.gd).
func _sky() -> void:
	var world := WorldEnvironment.new()
	_environment = Environment.new()
	world.environment = _environment
	_environment.background_mode = Environment.BG_COLOR
	_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	_environment.fog_enabled = true
	_environment.fog_mode = Environment.FOG_MODE_DEPTH
	_environment.fog_depth_begin = 9.0
	_environment.fog_depth_end = 60.0
	add_child(world)
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-52, -28, 0)
	_sun.shadow_enabled = true
	_sun.light_angular_distance = 4.0
	_sun.directional_shadow_max_distance = 45.0
	add_child(_sun)
	set_night(false)


func set_night(on: bool) -> void:
	_environment.background_color = Color("#0b1118") if on else DAY_FOG
	_environment.fog_light_color = Color("#101a26") if on else DAY_FOG
	_environment.ambient_light_color = Color("#5f7c9e") if on else Color("#a9b6c2")
	_environment.ambient_light_energy = 0.8 if on else 1.15
	_sun.light_color = Color("#8fb4e8") if on else Color("#cfd8e0")
	_sun.light_energy = 0.6 if on else 1.25


func _house() -> void:
	var tone := Color("#b9b09c")
	_box(Vector3(-0.5, 0.03, -3.5), Vector3(13, 0.06, 9), WOOD_MID, false, "wood_floor")
	_wall(Vector2(-7, 1), Vector2(6, 1), 0, 3, tone, "plaster", [[3.0, 1.2, 0.9, 2.2, "window"], [6.5, 1.2, 0.0, 2.3, "door"], [10.5, 1.0, 0.9, 2.2, "window"]])
	_wall(Vector2(-7, -8), Vector2(6, -8), 0, 3, tone, "plaster", [[4.0, 1.1, 0.0, 2.3, "door"]])
	_wall(Vector2(-7, -8), Vector2(-7, 1), 0, 3, tone, "plaster", [[4.5, 1.2, 0.9, 2.2, "window"]])
	_wall(Vector2(6, -8), Vector2(6, 1), 0, 3, tone)
	# O quarto, sem janela: escuro quando a luz apaga.
	_wall(Vector2(1.5, -8), Vector2(1.5, 1), 0, 3, tone, "plaster", [[5.5, 1.1, 0.0, 2.3, "door"]])
	_box(Vector3(-0.5, 3.05, -3.5), Vector3(13, 0.1, 9), WOOD_DARK, true, "wood")
	_pitched_roof(HOUSE, 3.1, 2.2, Color("#565a63"), tone, true)
	_desk(Vector3(-4.6, 0.06, -1.6))
	_shelves(Vector3(-6.5, 0.06, -6.6), 1.4, PI * 0.5, 4)
	_bed(Vector3(4.4, 0.06, -6.6), Vector2(1.4, 2.0), Color("#7d8791"))
	_desk(Vector3(2.4, 0.06, -7.3), Vector2(1.1, 0.6), 0.78)
	_lamp("bedroom", Vector3(3.7, 2.7, -4.0))
	_lamp("living", Vector3(-3.0, 2.7, -3.5))
	# Marcas dos quatro pés da cadeira e a mancha cortada na parede.
	for x: float in [-0.17, 0.17]:
		for z: float in [-0.17, 0.17]:
			_tube_part(Vector3(-2.2 + x, 0.065, -7.35 + z), 0.022, 0.004, _flat(Color("#3b2c1e")))
	_box(Vector3(-2.02, 1.12, -7.87), Vector3(0.26, 0.5, 0.012), Color("#4a1a17"))
	chair = Node3D.new()
	chair.position = Vector3(-0.6, 0.06, -5.0)
	chair.rotation.y = 1.9
	add_child(chair)
	var seat := _prop("painted_wooden_chair_01", Vector3.ZERO, 0.95)
	if seat != null:
		for part: MeshInstance3D in seat.find_children("*", "MeshInstance3D", true, false):
			part.material_override = _material(WOOD_MID, "wood")
		seat.reparent(chair, false)
	uv_marks["blood"] = _uv_shape(Vector3(-1.2, 0.068, -3.2), Vector3(-PI * 0.5, 0, 0.5), false)
	guitar = _guitar(Vector3(5.2, 0.95, -2.2))


func _shed() -> void:
	var tone := Color("#b5a28a")
	_box(Vector3(16, 0.02, -8), Vector3(8, 0.04, 8), Color("#6a5a48"), false, "ground")
	_wall(Vector2(12, -12), Vector2(12, -4), 0, 3.2, tone, "wood", [[5.5, 1.6, 0.0, 2.5, "open"]])
	_wall(Vector2(20, -12), Vector2(20, -4), 0, 3.2, tone, "wood")
	_wall(Vector2(12, -12), Vector2(20, -12), 0, 3.2, tone, "wood")
	_wall(Vector2(12, -4), Vector2(20, -4), 0, 3.2, tone, "wood")
	_box(Vector3(16, 3.25, -8), Vector3(8.4, 0.1, 8.4), WOOD_DARK, true, "wood")
	_pitched_roof(SHED, 3.3, 1.6, Color("#4a4038"), tone)
	_box(Vector3(16, 2.6, -8), Vector3(7.8, 0.2, 0.2), WOOD_DARK, false, "wood")
	_lamp("shed", Vector3(16, 2.9, -6.0))
	_box(Vector3(19.2, 0.5, -5.2), Vector3(1.0, 1.0, 1.0), WOOD_MID, true, "wood")
	_box(Vector3(18.0, 0.35, -4.9), Vector3(0.9, 0.7, 0.9), WOOD_DARK, true, "wood")
	uv_marks["hand"] = _uv_shape(Vector3(19.86, 1.35, -7.0), Vector3(0, -PI * 0.5, 0.25), true)
	# O gerador, encostado do lado de fora.
	_box(Vector3(20.8, 0.4, -6.0), Vector3(0.9, 0.8, 0.6), Color("#5a2f22"), true)


func _lamp(id: String, at: Vector3) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = Color("#ffcf96")
	lamp.light_energy = 3.0
	lamp.omni_range = 7.0
	lamp.shadow_enabled = true
	add_child(lamp)
	lamps[id] = lamp


func _uv_shape(at: Vector3, turn: Vector3, hand: bool) -> MeshInstance3D:
	var root := MeshInstance3D.new()
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.albedo_color = Color("#9fe4ff")
	var build := SurfaceTool.new()
	build.begin(Mesh.PRIMITIVE_TRIANGLES)
	if hand:
		_blob(build, Vector2(0, 0), Vector2(0.045, 0.05), 0.0)
		for i in range(4):
			_blob(build, Vector2(-0.033 + i * 0.022, 0.085 - absf(i - 1.5) * 0.008), Vector2(0.009, 0.042), 0.0)
		_blob(build, Vector2(0.062, 0.02), Vector2(0.010, 0.034), -0.9)
		# A palma escorreu para baixo: empurrou de dentro para fora.
		_blob(build, Vector2(-0.01, -0.10), Vector2(0.016, 0.07), 0.1)
	else:
		_blob(build, Vector2.ZERO, Vector2(0.28, 0.20), 0.3)
		for i in range(6):
			_blob(build, Vector2(0.25 + i * 0.22, sin(i * 1.3) * 0.05), Vector2(0.15, 0.05), 0.1)
	root.mesh = build.commit()
	root.material_override = glow
	root.position = at
	root.rotation = turn
	root.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(root)
	return root


static func _blob(build: SurfaceTool, at: Vector2, half: Vector2, turn: float) -> void:
	var previous := Vector2.ZERO
	for i in range(19):
		var angle := TAU * i / 18.0
		var next := at + (Vector2(cos(angle) * half.x, sin(angle) * half.y) * (1.0 + 0.08 * sin(angle * 5.0))).rotated(turn)
		if i > 0:
			for point: Vector2 in [at, next, previous]:
				build.set_normal(Vector3.BACK)
				build.add_vertex(Vector3(point.x, point.y, 0))
		previous = next


func _guitar(at: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = at
	root.rotation = Vector3(0.15, -PI * 0.5, 0)
	add_child(root)
	var wood := _flat(Color("#8a5328"), 0.35)
	for bout: Array in [[Vector3(0, -0.18, 0), 0.19], [Vector3(0, 0.08, 0), 0.145]]:
		var disc := CylinderMesh.new()
		disc.top_radius = bout[1]
		disc.bottom_radius = bout[1]
		disc.height = 0.09
		var part := MeshInstance3D.new()
		part.mesh = disc
		part.material_override = wood
		part.position = bout[0]
		part.rotation.x = PI * 0.5
		root.add_child(part)
	var neck := MeshInstance3D.new()
	var bar := BoxMesh.new()
	bar.size = Vector3(0.05, 0.6, 0.03)
	neck.mesh = bar
	neck.material_override = _flat(Color("#3b2618"), 0.4)
	neck.position = Vector3(0, 0.45, 0.02)
	root.add_child(neck)
	# Cinco cordas; o lugar da sexta está vazio.
	for i in range(5):
		var string := MeshInstance3D.new()
		var thread := BoxMesh.new()
		thread.size = Vector3(0.0016, 0.85, 0.0016)
		string.mesh = thread
		string.material_override = _flat(Color("#cfcabb"), 0.3, 0.8)
		string.position = Vector3(-0.016 + i * 0.007, 0.25, 0.05)
		root.add_child(string)
	return root


func _car() -> void:
	var model := HeroModel.load_model("vehicles/maverick_v8_gt")
	var shell := Node3D.new()
	shell.name = "maverick_v8_gt"
	shell.position = CAR
	shell.rotation.y = PI
	add_child(shell)
	if model != null and HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Z, 4.6, Vector3.ZERO):
		shell.add_child(model)
	_collision(shell, Vector3(0, 0.7, 0), Vector3(1.9, 1.3, 4.4))


func _woods() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in range(90):
		var at := Vector3(rng.randf_range(-32, 36), 0, rng.randf_range(-36, 24))
		var open := Rect2(-13, -13, 37, 34).has_point(Vector2(at.x, at.z))
		var on_path := absf(at.x - 6.0 - (at.z + 14.0) * -0.35) < 2.2 and at.z < -12.0
		if open or on_path:
			continue
		var height := rng.randf_range(9.0, 15.0)
		_cylinder(Vector3(at.x, height * 0.5, at.z), 0.10, 0.24, height, Color("#4a4038"), 8, "bark")
		for ring in range(5):
			var level := height * (0.35 + ring * 0.14)
			_cylinder(Vector3(at.x, level, at.z), 0.05, 2.0 - ring * 0.33, 1.9, Color("#2f3a2c"), 9, "forest_floor")
		if Vector2(at.x, at.z).length() < 34.0:
			_wall_collision(Vector3(at.x, 1.2, at.z), Vector3(0.45, 2.4, 0.45))
	trail = Trail.new()
	add_child(trail)
	# Da porta dos fundos até o estojo enterrado, com um ramo de bicho comum.
	var spots := path()
	for i in range(spots.size() - 1):
		var way: Vector3 = spots[i + 1] - spots[i]
		var yaw := atan2(-way.x, -way.z)
		for step in range(3):
			var side := Basis(Vector3.UP, yaw) * Vector3(0.11 if step % 2 == 0 else -0.11, 0, 0)
			trail.add("print", spots[i] + way.normalized() * step * 0.7 + side, yaw)
		if i in [1, 3]:
			trail.add("branch", spots[i] + Basis(Vector3.UP, yaw) * Vector3(0.9, 0, -0.6), yaw)
		if i == 2:
			trail.add("blood", spots[i] + way * 0.4, yaw)
	for i in range(7):
		trail.add("paw", Vector3(2.0 - i * 1.1, 0.0, -16.0 - i * 0.35 - (i % 2) * 0.14), 1.25)
	trail.add("tuft", Vector3(-6.2, 0, -18.4), 0.0)
	case_box = Node3D.new()
	case_box.position = spots[-1]
	add_child(case_box)
	var lid := _part(Vector3.ZERO, Vector3(0.42, 0.16, 1.05), _flat(Color("#1f1b18"), 0.7))
	lid.reparent(case_box, false)
	lid.position = Vector3(0, 0.05, 0)
	lid.rotation = Vector3(0.12, 0.5, 0)


func path() -> Array[Vector3]:
	return [Vector3(-3.0, 0, -9.6), Vector3(1.5, 0, -14.2), Vector3(7.4, 0, -18.5), Vector3(9.4, 0, -24.0), Vector3(11.8, 0, -29.0)]


func _people() -> void:
	alzira = Folk.build(0, false)
	alzira.position = Vector3(-4.6, 0.02, 2.6)
	alzira.rotation.y = PI
	add_child(alzira)
	body = Node3D.new()
	body.position = Vector3(18.6, 0.1, -10.4)
	add_child(body)
	var man := Folk.build(2, false)
	man.rotation = Vector3(PI * 0.5, 0, 0)
	man.position = Vector3(0, 0.12, -0.85)
	body.add_child(man)
	# A lona cobre da cintura para baixo; sobe quando se examina.
	tarp = Node3D.new()
	body.add_child(tarp)
	var cover := CapsuleMesh.new()
	cover.radius = 0.36
	cover.height = 1.5
	var sheet := MeshInstance3D.new()
	sheet.mesh = cover
	sheet.material_override = _flat(Color("#6f7a72"), 0.95)
	sheet.rotation.x = PI * 0.5
	sheet.scale = Vector3(1.0, 1.0, 0.55)
	sheet.position = Vector3(0, 0.12, -0.35)
	tarp.add_child(sheet)
	# Quatro sulcos no pescoço.
	for i in range(4):
		var ring := TorusMesh.new()
		ring.inner_radius = 0.049
		ring.outer_radius = 0.053
		var mark := MeshInstance3D.new()
		mark.mesh = ring
		mark.material_override = _flat(Color("#4d1717"), 0.6)
		mark.position = Vector3(0, 0.115, 0.625 + i * 0.011)
		mark.rotation.x = PI * 0.5
		body.add_child(mark)
	ghost = Node3D.new()
	add_child(ghost)
	var model := HeroModel.load_model("characters/vengeful_ghost")
	if model != null and HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 1.85, Vector3.ZERO):
		ghost.add_child(model)
	for mesh: MeshInstance3D in ghost.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = Folk.PHOTO_LAYER
	ghost.position = Vector3(17.2, 0.05, -11.2)


func _process(delta: float) -> void:
	for person: Node3D in [alzira, body.get_child(0)]:
		if person.has_meta(&"rig"):
			person.get_meta(&"rig").animate(delta if person == alzira else 0.0, 0.0)


## De dia ele só sai na foto; à noite, anda.
func show_ghost(on: bool) -> void:
	for mesh: MeshInstance3D in ghost.find_children("*", "MeshInstance3D", true, false):
		mesh.layers = 1 if on else Folk.PHOTO_LAYER


func in_house(at: Vector3) -> bool:
	return HOUSE.has_point(Vector2(at.x, at.z))


func in_shed(at: Vector3) -> bool:
	return SHED.has_point(Vector2(at.x, at.z))
