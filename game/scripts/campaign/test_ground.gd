extends Node3D

## Terreno em blocos para jogar a campanha antes do mundo da B1: um posto, três lugares
## com o mesmo caso de mentira e um carro. Também mostra o que campaign_run.gd espera de
## um mundo: case_place, case_areas, stuck_lines, visited_places, person, local_person, is_seated, region_at, set_phase,
## set_controls, add_person, remove_person, save_state, load_state, loss_line, hint,
## car_transform e show_car.

const Campaign := preload("res://scripts/campaign/campaign.gd")
const Sheets := preload("res://scripts/campaign/case_sheets.gd")
const State := preload("res://scripts/campaign/campaign_state.gd")

const PLACES := {
	"case_01_peao_sem_nome": {"name": "Fazenda Vale Frio", "center": Vector3(-130, 0, 0), "radius": 32.0, "region": "vale"},
	"case_06_lobisomem": {"name": "Barro Preto", "center": Vector3(90, 0, 100), "radius": 32.0, "region": "serra"},
	"case_04_porto_amaro": {"name": "Porto Amaro", "center": Vector3(100, 0, -110), "radius": 32.0, "region": "litoral"},
}
const REWARDS := {"case_06_lobisomem": "item_de_barro_preto", "case_04_porto_amaro": "item_de_porto_amaro"}
## A Fazenda tem duas áreas: começa na vila ou nela, e o dia só acaba nela.
const VILLAGE := {"name": "São Brás do Vau", "center": Vector3(-58, 0, -24), "radius": 20.0}
const CLUES := 5
const SHELLS := 6
const SHELL_FLOOR := 2
## A estrada de teste é curta: o tempo dela corre seis vezes mais depressa.
const ROAD_PACE := 6.0
const WALK := 4.2
const RUN := 7.0
const DRIVE := 17.0
const EYE := 1.62
const TOUCH := 1.5
const CREATURE_SPEED := [2.5, 2.9, 3.4]
const BANISH_SECONDS := 4.0

var run: Node
var people := {}
var car: Node3D
var _sites := {}
var _controls := true
var _yaw := 0.0
var _pitch := 0.0
var _phase := 0
var _state: State
var _creature: Node3D
var _creature_rest := 0.0
var _banish := 0.0
var _taken := {}
var _send := 0.0
var _materials := {}
var _beams: Array[SpotLight3D] = []


func _ready() -> void:
	_block(Vector3(0, -0.25, 0), Vector3(520, 0.5, 520), Color("#4c4a38"), self)
	for place: Dictionary in PLACES.values():
		var road := _block(place.center * 0.5 + Vector3.UP * 0.02, Vector3(7, 0.05, (place.center as Vector3).length()), Color("#5d5140"), self, false)
		road.look_at_from_position(road.position, place.center + Vector3.UP * 0.02)
	_block(Vector3(12, 1.8, 8), Vector3(9, 3.6, 7), Color("#8c7a63"), self)
	_sign("POSTO DO CRUZAMENTO", Vector3(12, 5, 8))
	for spot: Vector3 in [Vector3(-8, 1.6, -6), Vector3(3, 1.5, -8), Vector3(9, 1.7, 2)]:
		_block(VILLAGE.center + spot, Vector3(6, spot.y * 2.0, 5), Color("#7d6a58"), self)
	_sign("SÃO BRÁS DO VAU", VILLAGE.center + Vector3(0, 5, -8))
	_plant()
	for id: String in PLACES:
		_build_site(id)
	car = Node3D.new()
	add_child(car)
	_block(Vector3(0, 0.65, 0), Vector3(1.9, 0.7, 4.6), Color("#15161c"), car, false)
	_block(Vector3(0, 1.25, 0.5), Vector3(1.6, 0.55, 0.12), Color("#15161c"), car, false)
	for side: float in [-0.65, 0.65]:
		var beam := SpotLight3D.new()
		beam.light_color = Color("#ffdf9e")
		beam.light_energy = 9.0
		beam.spot_range = 45.0
		beam.spot_angle = 26.0
		beam.position = Vector3(side, 0.8, -2.4)
		car.add_child(beam)
		_beams.append(beam)
	car.position = Vector3(0, 0, 6)
	_creature = Node3D.new()
	add_child(_creature)
	_block(Vector3(0, 1.3, 0), Vector3(0.7, 2.6, 0.5), Color("#0b0b0d"), _creature, false)
	_creature.hide()
	add_person(multiplayer.get_unique_id())


func _build_site(id: String) -> void:
	var place: Dictionary = PLACES[id]
	var root := Node3D.new()
	root.position = place.center
	add_child(root)
	var site := {"root": root, "clues": [], "folk": [], "graves": []}
	_block(Vector3(0, 2.0, -8), Vector3(10, 4, 8), Color("#6d5a49"), root)
	_block(Vector3(-14, 1.6, 4), Vector3(6, 3.2, 6), Color("#70483d"), root)
	_sign(String(place.name).to_upper(), Vector3(0, 5.2, -8), root)
	site.lamp = OmniLight3D.new()
	(site.lamp as OmniLight3D).light_color = Color("#ffb765")
	(site.lamp as OmniLight3D).omni_range = 9.0
	(site.lamp as OmniLight3D).position = Vector3(2, 2.6, -3.4)
	root.add_child(site.lamp)
	for i in range(CLUES + State.NIGHTS - 1):
		# As duas últimas só aparecem com a perda de cada noite.
		var angle := TAU * i / 7.0 + 0.4
		var clue := _block(Vector3(sin(angle) * 17.0, 0.35, cos(angle) * 17.0), Vector3.ONE * 0.5, Color("#d8c07a"), root, false)
		site.clues.append(clue)
	for i in range(2):
		var at := Vector3(-5.0 + i * 11.0, 0, 6.0)
		site.folk.append(_block(at + Vector3.UP * 0.85, Vector3(0.5, 1.7, 0.4), Color("#5b7484"), root, false))
		var grave := Node3D.new()
		grave.position = at
		root.add_child(grave)
		_block(Vector3(0, 0.7, 0), Vector3(0.14, 1.4, 0.14), Color("#c9c2b0"), grave, false)
		_block(Vector3(0, 1.0, 0), Vector3(0.8, 0.14, 0.14), Color("#c9c2b0"), grave, false)
		site.graves.append(grave)
	site.boards = _block(Vector3(0, 1.4, -3.9), Vector3(4.4, 0.4, 0.2), Color("#b39f7d"), root, false)
	site.lair = _block(Vector3(12, 0.15, -14), Vector3(2.6, 0.3, 2.6), Color("#7c1f1a"), root, false)
	_sites[id] = site


func _plant() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var trees := MultiMesh.new()
	trees.transform_format = MultiMesh.TRANSFORM_3D
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.7
	cone.height = 8.0
	cone.radial_segments = 7
	cone.material = _paint(Color("#22312a"))
	trees.mesh = cone
	var spots: Array[Vector3] = []
	while spots.size() < 700:
		var at := Vector3(rng.randf_range(-240, 240), 4.0, rng.randf_range(-240, 240))
		var clear := at.length() > 26.0
		for place: Dictionary in PLACES.values():
			var center: Vector3 = place.center
			clear = clear and Vector2(at.x - center.x, at.z - center.z).length() > 25.0
			clear = clear and Vector2(at.x - VILLAGE.center.x, at.z - VILLAGE.center.z).length() > 19.0
			clear = clear and Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z), Vector2.ZERO, Vector2(center.x, center.z)).distance_to(Vector2(at.x, at.z)) > 7.0
		if clear:
			spots.append(at)
	trees.instance_count = spots.size()
	for i in range(spots.size()):
		trees.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * rng.randf_range(0.7, 1.3)), spots[i]))
	var forest := MultiMeshInstance3D.new()
	forest.multimesh = trees
	add_child(forest)


# --- O que a campanha pergunta ---

func case_place(id: String) -> Dictionary:
	return PLACES.get(id, {})


## Todas as áreas do caso; a primeira é a principal.
func case_areas(id: String) -> Array:
	if not PLACES.has(id):
		return []
	return [PLACES[id], VILLAGE] if id == State.FIRST_CASE else [PLACES[id]]


func stuck_lines(id: String) -> Array:
	return Sheets.sheet(id).get("stuck", [])


func visited_places() -> Array:
	return []


func person(peer: int) -> Node3D:
	return people.get(peer)


func local_person() -> Node3D:
	return people.get(multiplayer.get_unique_id())


func is_seated(peer: int) -> bool:
	return people.has(peer) and int(people[peer].get_meta(&"seat")) >= 0


func car_transform() -> Transform3D:
	return car.global_transform


## Some com o carro (e as pessoas) enquanto a passagem usa a cabine dela.
func show_car(on: bool) -> void:
	car.visible = on
	for body: Node3D in people.values():
		body.visible = on


func region_at(at: Vector3) -> String:
	for place: Dictionary in PLACES.values():
		if at.distance_to(place.center) < float(place.radius) * 1.6:
			return place.region
	return "vale"


func loss_line(state: State) -> String:
	return "“Alguém gritou lá fora.”" if state.night == 1 else "“De novo. Mais um.”"


func hint() -> String:
	var me := local_person()
	if me == null or run.campaign.state == null:
		return ""
	if me.get_meta(&"down"):
		return "Você está fora de combate"
	if multiplayer.get_unique_id() in run.campaign.waiting:
		return "Você entra na caçada quando amanhecer"
	var near := _near()
	match near:
		"clue": return "E: examinar"
		"lair": return "Segure E: banir (%d%%)" % roundi(_banish / BANISH_SECONDS * 100.0)
		"car": return "E: entrar no carro"
		"help": return "E: levantar o parceiro"
	return ""


func set_controls(on: bool) -> void:
	_controls = on


func save_state() -> Dictionary:
	return {"car": car.position, "yaw": car.rotation.y, "taken": _taken.duplicate(true)}


func load_state(data: Dictionary) -> void:
	if data.get("car") is Vector3 and data.get("yaw") is float:
		car.position = data.car
		car.rotation.y = data.yaw
	if data.get("taken") is Dictionary:
		_taken = data.taken
	local_person().position = car.position + car.basis.x * 2.2


func set_phase(phase: int, state: State) -> void:
	_state = state
	_phase = phase
	run.campaign.road_pace = ROAD_PACE
	_creature.hide()
	_banish = 0.0
	if phase == Campaign.Phase.ROAD:
		_taken = {}
	for id: String in _sites:
		_dress(id)
	if not state.active_case.is_empty() and phase != Campaign.Phase.ROAD:
		var center: Vector3 = PLACES[state.active_case].center
		if phase == Campaign.Phase.NIGHT:
			_creature.position = center + Vector3(12, 0, -14)
			_creature_rest = 14.0
			_creature.visible = true
			_leave_car()
		elif not case_areas(state.active_case).any(func(area: Dictionary) -> bool: return car.position.distance_to(area.center) <= float(area.radius)):
			car.position = center + Vector3(4, 0, 16)
		if phase == Campaign.Phase.DAWN:
			_leave_car()
			if state.dawn == "failed":
				# Acorda-se no carro, onde quer que se tenha caído.
				for peer: int in people:
					people[peer].position = car.position + car.basis.x * (-2.2 if peer == 1 else 2.2)
	for peer: int in people:
		_set_down(peer, false)


## O estado de cada lugar: gente, cruzes, tábuas e provas à vista.
func _dress(id: String) -> void:
	var site: Dictionary = _sites[id]
	var here := id == _state.active_case
	var dead := State.NIGHTS - 1 if id in _state.lost and not here else 0
	if here:
		dead = run.campaign.failures()
		if id in _state.lost:
			dead = 2
	for i in range(2):
		(site.folk[i] as Node3D).visible = i >= dead
		(site.graves[i] as Node3D).visible = i < dead
	site.boards.visible = id in _state.lost
	site.lair.visible = here and _phase == Campaign.Phase.NIGHT
	for i in range((site.clues as Array).size()):
		var extra := i - CLUES
		var there := here and _phase == Campaign.Phase.DAY and not _taken.has(i)
		(site.clues[i] as Node3D).visible = there and (extra < 0 or extra < run.campaign.failures())


# --- Pessoas ---

func add_person(peer: int) -> void:
	if people.has(peer):
		return
	var body := CharacterBody3D.new()
	body.name = "Person%d" % peer
	body.set_meta(&"seat", -1)
	body.set_meta(&"down", false)
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.3
	capsule.height = 1.8
	shape.shape = capsule
	shape.position.y = 0.92
	body.add_child(shape)
	add_child(body)
	body.position = car.position + car.basis.x * (2.2 if peer == 1 else -2.2)
	var head := Node3D.new()
	head.name = "Head"
	head.position.y = EYE
	body.add_child(head)
	var lamp := SpotLight3D.new()
	lamp.name = "Lamp"
	lamp.light_color = Color("#ffd6a2")
	lamp.light_energy = 16.0
	lamp.spot_range = 27.0
	lamp.spot_angle = 27.0
	lamp.shadow_enabled = true
	lamp.visible = false
	head.add_child(lamp)
	if peer == multiplayer.get_unique_id():
		var camera := Camera3D.new()
		camera.fov = 74.0
		camera.far = 400.0
		head.add_child(camera)
		camera.make_current()
	else:
		_block(Vector3(0, 0.9, 0), Vector3(0.5, 1.8, 0.35), Color("#7b5a45"), body, false)
	people[peer] = body


func remove_person(peer: int) -> void:
	if people.has(peer):
		people[peer].queue_free()
		people.erase(peer)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_yaw -= event.relative.x * 0.0024
		_pitch = clampf(_pitch - event.relative.y * 0.0024, -1.3, 1.3)


func _unhandled_input(event: InputEvent) -> void:
	if not _controls or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event.is_action_pressed("flashlight"):
		var lamp: SpotLight3D = local_person().get_node("Head/Lamp")
		lamp.visible = not lamp.visible
	elif event.is_action_pressed("interact"):
		use()


## A tecla E, no que estiver perto.
func use() -> void:
	var me := multiplayer.get_unique_id()
	if is_seated(me):
		_to_host(&"_sit", [false])
		return
	match _near():
		"clue": _to_host(&"_take", [_near_clue()])
		"car": _to_host(&"_sit", [true])
		"help": _to_host(&"_help", [])


func _to_host(method: StringName, arguments: Array) -> void:
	if is_multiplayer_authority():
		callv(method, arguments)
	else:
		rpc_id.callv([1, method] + arguments)


func _sender() -> int:
	var from := multiplayer.get_remote_sender_id()
	return from if from != 0 else multiplayer.get_unique_id()


func _near() -> String:
	var me := local_person()
	if me == null or me.get_meta(&"down") or is_seated(multiplayer.get_unique_id()):
		return ""
	if _near_clue() >= 0:
		return "clue"
	if _at_lair(me):
		return "lair"
	for peer: int in people:
		if people[peer] != me and people[peer].get_meta(&"down") and _flat(people[peer].position, me.position) < 2.4:
			return "help"
	return "car" if _flat(car.position, me.position) < 3.6 else ""


func _near_clue(who: Node3D = local_person()) -> int:
	if _state == null or not _sites.has(_state.active_case):
		return -1
	var clues: Array = _sites[_state.active_case].clues
	for i in range(clues.size()):
		if (clues[i] as Node3D).visible and _flat((clues[i] as Node3D).global_position, who.global_position) < 2.2:
			return i
	return -1


func _at_lair(who: Node3D) -> bool:
	return _phase == Campaign.Phase.NIGHT and _flat((_sites[_state.active_case].lair as Node3D).global_position, who.global_position) < 2.6


@rpc("any_peer", "call_remote", "reliable")
func _take(index: int) -> void:
	var who: Node3D = people.get(_sender())
	if who == null or _phase != Campaign.Phase.DAY or index < 0 or _near_clue(who) != index:
		return
	_taken[index] = true
	_show_taken(_taken)
	run.campaign.tell_node(self, &"_show_taken", [_taken])
	run.campaign.set_found(float(_taken.size()) / CLUES)


@rpc("authority", "call_remote", "reliable")
func _show_taken(taken: Dictionary) -> void:
	_taken = taken
	if _state != null and _sites.has(_state.active_case):
		_dress(_state.active_case)


@rpc("any_peer", "call_remote", "reliable")
func _sit(on: bool) -> void:
	var peer := _sender()
	if not people.has(peer):
		return
	var seat := -1
	if on:
		if _flat(people[peer].position, car.position) > 5.0:
			return
		seat = 0
		for other: int in people:
			if other != peer and int(people[other].get_meta(&"seat")) == 0:
				seat = 1
	_seat(peer, seat)
	run.campaign.tell_node(self, &"_seat", [peer, seat])


@rpc("authority", "call_remote", "reliable")
func _seat(peer: int, seat: int) -> void:
	if not people.has(peer):
		return
	var body: CharacterBody3D = people[peer]
	var was := int(body.get_meta(&"seat"))
	body.set_meta(&"seat", seat)
	if seat < 0 and was >= 0:
		body.position = car.position + car.basis.x * (-2.2 if was == 0 else 2.2)
		body.position.y = 0.0


func _leave_car() -> void:
	for peer: int in people:
		_seat(peer, -1)


@rpc("any_peer", "call_remote", "reliable")
func _help() -> void:
	var me: Node3D = people.get(_sender())
	if me == null or me.get_meta(&"down") or not _sender() in run.campaign.peers:
		return
	for peer: int in people:
		if people[peer] != me and people[peer].get_meta(&"down") and _flat(people[peer].position, me.position) < 3.0:
			_set_down(peer, false)
			run.campaign.tell_node(self, &"_set_down", [peer, false])


@rpc("authority", "call_remote", "reliable")
func _set_down(peer: int, down: bool) -> void:
	if not people.has(peer):
		return
	var body: Node3D = people[peer]
	body.set_meta(&"down", down)
	(body.get_node("Head") as Node3D).position.y = 0.4 if down else EYE


# --- Cada quadro ---

func _physics_process(delta: float) -> void:
	if _state == null:
		return
	var me := local_person()
	var id := multiplayer.get_unique_id()
	var free: bool = _controls and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not me.get_meta(&"down")
	var move := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if free else Vector2.ZERO
	var dim: bool = run.cycle.hour >= 17.0 or run.cycle.hour < 7.0
	for beam in _beams:
		beam.visible = dim
	for site_id: String in _sites:
		_sites[site_id].lamp.visible = dim and not site_id in _state.lost and not site_id in _state.solved
	step(delta, move, free and Input.is_action_pressed("sprint"))
	if is_multiplayer_authority():
		_hunt(delta)
		_banishing(delta, id, free)
	elif free and Input.is_action_pressed("interact") and _at_lair(me):
		_press_lair.rpc_id(1)
	_send -= delta
	if _send <= 0.0 and not multiplayer.get_peers().is_empty():
		_send = 0.05
		var lamp: SpotLight3D = me.get_node("Head/Lamp")
		for peer: int in people:
			if peer != id and peer in multiplayer.get_peers():
				_pose.rpc_id(peer, me.position, _yaw, _pitch, lamp.visible)
				if int(me.get_meta(&"seat")) == 0:
					_car_pose.rpc_id(peer, car.position, car.rotation.y)
				if is_multiplayer_authority():
					_creature_pose.rpc_id(peer, _creature.position)


## Um passo da pessoa daqui, a pé ou ao volante. Os testes chamam direto.
func step(delta: float, move: Vector2, fast := false) -> void:
	var me: CharacterBody3D = local_person()
	var peer := multiplayer.get_unique_id()
	var seat := int(me.get_meta(&"seat"))
	if seat == 0:
		var speed := -move.y * DRIVE
		var spin := -move.x * delta * 1.3 * signf(speed)
		car.rotation.y += spin
		_yaw += spin
		var heading := -car.basis.z * speed
		var turned: float = run.mist.turn(0, car.position, heading)
		car.rotation.y += turned
		_yaw += turned
		if not run.campaign.in_transition:
			car.position = run.mist.hold_in(car.position - car.basis.z * speed * delta)
		var edge := 235.0
		car.position = car.position.clamp(Vector3(-edge, 0, -edge), Vector3(edge, 0, edge))
	if seat >= 0:
		me.position = car.position + car.basis * Vector3(-0.42 if seat == 0 else 0.42, -0.35, 0.5)
	else:
		var heading := Basis(Vector3.UP, _yaw) * Vector3(move.x, 0, move.y) * (RUN if fast else WALK)
		var turned: float = run.mist.turn(peer, me.position, heading)
		_yaw += turned
		me.velocity = heading.rotated(Vector3.UP, turned)
		me.move_and_slide()
		me.position = run.mist.hold_in(me.position)
		me.position.y = 0.0
	me.rotation.y = _yaw
	(me.get_node("Head") as Node3D).rotation.x = _pitch


func look_to(yaw: float) -> void:
	_yaw = yaw


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _pose(at: Vector3, yaw: float, pitch: float, lit: bool) -> void:
	var body: Node3D = people.get(multiplayer.get_remote_sender_id())
	if body == null:
		return
	body.position = at
	body.rotation.y = yaw
	(body.get_node("Head") as Node3D).rotation.x = pitch
	(body.get_node("Head/Lamp") as Node3D).visible = lit


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _car_pose(at: Vector3, yaw: float) -> void:
	if int(local_person().get_meta(&"seat")) != 0:
		_yaw += angle_difference(car.rotation.y, yaw) if is_seated(multiplayer.get_unique_id()) else 0.0
		car.position = at
		car.rotation.y = yaw


@rpc("authority", "call_remote", "unreliable_ordered")
func _creature_pose(at: Vector3) -> void:
	_creature.position = at


## A criatura de mentira: anda até o mais perto que está de pé e fora da névoa.
func _hunt(delta: float) -> void:
	if _phase != Campaign.Phase.NIGHT or run.campaign.in_transition:
		return
	_creature_rest -= delta
	var target := 0
	var best := INF
	var standing := 0
	for peer: int in run.campaign.peers:
		if not people.has(peer) or people[peer].get_meta(&"down"):
			continue
		standing += 1
		var gap := _flat(people[peer].position, _creature.position)
		if gap < best and run.mist.density(people[peer].position) < 0.5 and not is_seated(peer):
			best = gap
			target = peer
	if standing == 0:
		run.campaign.lose_night()
		return
	if target == 0 or _creature_rest > 0.0:
		return
	var to: Vector3 = (people[target].position - _creature.position) * Vector3(1, 0, 1)
	_creature.position += to.normalized() * float(CREATURE_SPEED[_state.night - 1]) * delta
	if best < TOUCH:
		_creature_rest = 9.0
		_set_down(target, true)
		run.campaign.tell_node(self, &"_set_down", [target, true])


func _banishing(delta: float, id: int, free: bool) -> void:
	if free and Input.is_action_pressed("interact") and _at_lair(people[id]):
		_banish += delta
		if _banish >= BANISH_SECONDS:
			run.campaign.win_night()


@rpc("any_peer", "call_remote", "unreliable")
func _press_lair() -> void:
	var who: Node3D = people.get(multiplayer.get_remote_sender_id())
	if who != null and multiplayer.get_remote_sender_id() in run.campaign.peers and not who.get_meta(&"down") and _at_lair(who):
		_banish += get_physics_process_delta_time()
		if _banish >= BANISH_SECONDS:
			run.campaign.win_night()


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- Blocos ---

func _paint(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.95
		_materials[color] = material
	return _materials[color]


func _block(at: Vector3, size: Vector3, color: Color, parent: Node3D, solid := true) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _paint(color)
	node.position = at
	parent.add_child(node)
	if solid:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		node.add_child(body)
	return node


func _sign(text: String, at: Vector3, parent: Node3D = self) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = 160
	label.pixel_size = 0.006
	label.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	label.shaded = true
	label.position = at
	parent.add_child(label)
