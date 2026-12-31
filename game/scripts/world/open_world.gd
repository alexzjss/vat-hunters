## O Vale de Alkor em jogo: terreno, carro, caçadores e as regras de estrada. O
## anfitrião decide assentos, gasolina, atolamento, abastecimento, quedas e chegada
## nos lugares; quem dirige simula o carro e envia a pose.
##
## Contratos: B2 usa save_state/load_state, bring_back, region_at e car; B3 usa
## car.trunk_point, car.engine_on e mark_visited; B4 usa height_at e surface_at.
extends Node3D

signal location_entered(id: String, peer: int)
signal location_left(id: String, peer: int)
## Alguém foi atingido pelo carro (velocidade em m/s).
signal person_hit(peer: int, speed: float)
signal state_changed()
signal notice(text: String)
## Um papel dos lugares foi aberto por quem joga aqui.
signal paper_opened(title: String, text: String)
## Suprimento achado; a B3 põe na mochila de `peer`. Tipos: sal, cartuchos, filme, pilhas.
signal supply_found(kind: String, peer: int)
signal keepsake_found(place: String, peer: int)

const World := preload("res://scripts/world/world_data.gd")
const Locations := preload("res://scripts/world/locations.gd")
const Terrain := preload("res://scripts/world/terrain.gd")
const Forest := preload("res://scripts/world/forest.gd")
const Undergrowth := preload("res://scripts/world/undergrowth.gd")
const Roads := preload("res://scripts/world/roads.gd")
const Roadside := preload("res://scripts/world/roadside.gd")
const Art := preload("res://scripts/world/art.gd")
const Stories := preload("res://scripts/world/place_stories.gd")
const Water := preload("res://scripts/world/water.gd")
const Signs := preload("res://scripts/world/signs.gd")
const Places := preload("res://scripts/world/places.gd")
const Traffic := preload("res://scripts/world/traffic.gd")
const Encounters := preload("res://scripts/world/encounters.gd")
const Car := preload("res://scripts/car/car_body.gd")
const Seats := preload("res://scripts/car/car_seats.gd")
const Fuel := preload("res://scripts/car/car_fuel.gd")
const Stuck := preload("res://scripts/car/car_stuck.gd")
const CarInput := preload("res://scripts/car/car_input.gd")
const Hunter := preload("res://scripts/hunter.gd")
const PlayerSettings := preload("res://scripts/player_settings.gd")

const SEND_EVERY := 1.0 / 30.0
const DOOR_REACH := 1.7
const PUMP_REACH := 8.0
const FALL_SPEED := 6.0
const LIFT_SECONDS := 3.0
## Tempo de cada ação de segurar.
const HOLD := {"pump": 2.5, "spare": 2.5, "pour": 2.5, "plank": Stuck.PLANK_TIME, "lift_car": 3.0,
	"recover": 2.0, "revive": LIFT_SECONDS}

var peer_ids := PackedInt32Array()
var hunters: Dictionary = {}
var car: Car
var seats: Seats
var fuel := Fuel.new()
var stuck := Stuck.new()
var terrain: Terrain
var forest: Forest
var undergrowth: Undergrowth
var places: Places
var water: Water
var traffic: Traffic
var encounters: Encounters
var signs: Signs
## Quem leva um galão achado a pé.
var carrying: Dictionary = {}
var fallen: Dictionary = {}
var visited: Dictionary = {}
var strokes: Array = []
## Lembranças já penduradas no carro, pelo id do lugar.
var keepsakes: Array[String] = []
## Para testes: {"throttle", "brake", "steer", "handbrake"} no lugar dos comandos.
var test_input: Variant = null
## O que o jogador daqui pode fazer agora: {kind, key, text} ou {}.
var offer: Dictionary = {}
var hold_progress := 0.0
var busy := false
## A B2 desliga trânsito e encontros durante a caçada.
var roads_alive := true

var _me := 1
## Quem o anfitrião joga: 0 Renato, 1 Anderson.
var lead := 0
var _pushing := 0
var _held_kind := ""
var _send := 0.0
var _sync := 0.0
var _check := 0.0
var _inside: Dictionary = {}
var _last_pose_ms := 0
var _last_safe := Transform3D.IDENTITY
var _struggle := 0.0
var _hit_wait := 0.0
var _last_place := ""


func setup(peers: PackedInt32Array, start := Locations.STATION) -> bool:
	if not World.ready():
		return false
	CarInput.ensure()
	_me = multiplayer.get_unique_id()
	terrain = Terrain.new()
	add_child(terrain)
	terrain.build()
	forest = Forest.new()
	add_child(forest)
	forest.build()
	undergrowth = Undergrowth.new()
	add_child(undergrowth)
	undergrowth.build()
	for script: GDScript in [Roads, Water, Signs, Roadside]:
		var part: Node3D = script.new()
		add_child(part)
		part.build()
		if part is Signs:
			signs = part
		elif part is Water:
			water = part
	places = Places.new()
	places.handed_over.connect(terrain.open_holes)
	add_child(places)
	places.build()
	traffic = Traffic.new()
	add_child(traffic)
	encounters = Encounters.new()
	add_child(encounters)
	encounters.signs = signs
	car = Car.new()
	car.name = "Maverick"
	add_child(car)
	seats = Seats.new()
	car.shell.add_child(seats)
	seats.build()
	for peer in peers:
		add_person(peer)
	bring_back(start)
	car.crashed.connect(func(force: float, at: Vector3) -> void:
		if force > 4.5:
			car.knock()
		_request_wear.rpc_id(1, force, at))
	car.shifted.connect(func() -> void:
		var hands := seats.hands()
		if hands != null and absf(car.speed) > 1.0:
			hands.shift())
	_apply_drive()
	return true


## Põe mais um caçador no mundo, ao lado do carro. O primeiro é o caçador 1.
func add_person(peer: int) -> void:
	if hunters.has(peer):
		return
	fallen[peer] = false
	peer_ids.append(peer)
	_embody(peer)
	_stand(peer, peer_ids.size() - 1)
	if multiplayer.is_server() and peer != _me:
		_welcome.rpc_id(peer, save_state(), car.global_transform)
		_broadcast()


## O irmão de cada um: 0 Renato, 1 Anderson. O parceiro fica com o que o anfitrião deixou.
func brother_of(peer: int) -> int:
	return lead if peer in [0, 1] else 1 - lead


func _embody(peer: int) -> void:
	var number := brother_of(peer) + 1
	var hunter := Hunter.new()
	hunter.name = "Hunter%d" % peer
	hunter.is_local = peer == _me
	hunter.avatar_asset = "characters/hunter_%d" % number
	_outfit(hunter)
	hunters[peer] = hunter
	add_child(hunter)
	if hunter.is_local:
		# De mãos vazias: os itens vêm da mochila da B3.
		hunter.equipment_view.hide()
	seats.add_rider(peer, number)


## Gancho para as outras seções: o que o caçador precisa ter antes de entrar na cena,
## como os lugares de item da mochila (`hunter.equipment_slots`).
func _outfit(_hunter: Hunter) -> void:
	pass


## Troca o caçador do anfitrião. No parceiro a escolha chega com o mundo já montado, então
## os corpos são refeitos no lugar em que estavam.
func set_lead(brother: int) -> void:
	if brother == lead:
		return
	lead = brother
	for peer: int in peer_ids:
		var old: Hunter = hunters[peer]
		seats.remove_rider(peer)
		# Só na fila: a troca pode vir no meio da leitura da rede, e tirar nós ali derruba o jogo.
		old.name = "Old%d" % peer
		old.process_mode = Node.PROCESS_MODE_DISABLED
		_embody(peer)
		var now: Hunter = hunters[peer]
		now.transform = old.transform
		now.visible = old.visible
		now.captive = old.captive
		now.collision_layer = old.collision_layer
		now.collision_mask = old.collision_mask
		old.collision_layer = 0
		old.hide()
		old.queue_free()
	seats.occupy(seats.peers, _me)
	if seats.seat_of(_me) < 0:
		(hunters[_me] as Hunter).camera.make_current()


## Todos para fora do carro, ao lado das portas.
func empty_seats() -> void:
	_next_seats([0, 0] as Array[int])


func remove_person(peer: int) -> void:
	if not hunters.has(peer):
		return
	if _pushing == peer:
		_pushing = 0
	(hunters[peer] as Hunter).queue_free()
	hunters.erase(peer)
	fallen.erase(peer)
	carrying.erase(peer)
	_inside.erase(peer)
	peer_ids.remove_at(peer_ids.find(peer))
	var sitting := seats.peers.duplicate()
	for i in range(2):
		if sitting[i] == peer:
			sitting[i] = 0
	seats.remove_rider(peer)
	if multiplayer.is_server():
		_next_seats(sitting)


## Quem entra no meio recebe o mundo como está.
@rpc("authority", "call_remote", "reliable")
func _welcome(data: Dictionary, at: Transform3D) -> void:
	load_state(data)
	car.place(at)
	for i in range(peer_ids.size()):
		_stand(peer_ids[i], i)


# --- Consultas para as outras seções -------------------------------------------

func height_at(x: float, z: float) -> float:
	return World.height_at(x, z)


## Muda o nível de uma bacia alagada neste computador; -INF esvazia. Cada caso chama nos
## dois lados. O pátio do hospital é "patio_hospital".
func set_pond(id: String, level: float) -> void:
	water.set_level(id, level)


## Um ponto reservado do mapa, como "represa_volante" (no chão, -Z para o rio abaixo) e
## "represa_livro" (o tampo da mesa do operador).
func mark(id: String) -> Transform3D:
	return water.marks.get(id, places.marks.get(id, Transform3D.IDENTITY))


func surface_at(x: float, z: float) -> World.Surface:
	return World.surface_at(x, z)


func region_at(at: Vector3) -> String:
	return World.region_at(at.x, at.z)


func position_of(peer: int) -> Vector3:
	return car.global_position if seats.seat_of(peer) >= 0 else hunters[peer].global_position


## Põe carro e pessoas no pátio de um lugar, neste computador. Para a névoa que devolve
## e o começo da campanha, o anfitrião chama send_back.
func bring_back(id: String) -> void:
	var place := Locations.find(id)
	var at := Transform3D.IDENTITY
	if not place.is_empty():
		at = place.parking
	else:
		# Os lugares de explorar não têm pátio: a beira de estrada mais próxima.
		for spot: Dictionary in World.layout.poi:
			if spot.id == id:
				var road := World.nearest_road(Locations.ground(spot.at[0], spot.at[1]))
				at = Transform3D(Basis.looking_at(((road.along as Vector3) * Vector3(1, 0, 1)).normalized()), road.at)
	if at == Transform3D.IDENTITY:
		return
	terrain.collide_around([at.origin] as Array[Vector3], true)
	if DisplayServer.get_name() != "headless":
		forest.look_from(at.origin, true)
		undergrowth.look_from(at.origin, true)
	car.place(at.translated(Vector3(0, 0.12, 0)))
	_last_safe = car.global_transform
	for i in range(peer_ids.size()):
		_stand(peer_ids[i], i)


func send_back(id: String) -> void:
	if multiplayer.is_server():
		_tell(&"_send_back", [id])


@rpc("authority", "call_local", "reliable")
func _send_back(id: String) -> void:
	bring_back(id)


## Todos ao lado do carro, onde ele estiver.
func gather() -> void:
	if multiplayer.is_server():
		_tell(&"_gather", [])


@rpc("authority", "call_local", "reliable")
func _gather() -> void:
	for i in range(peer_ids.size()):
		_stand(peer_ids[i], i)


func save_state() -> Dictionary:
	var pose := car.global_transform
	return {"version": 1, "car": [pose.origin, pose.basis.get_rotation_quaternion()], "fuel": fuel.left, "spare": fuel.spare,
		"wear": car.wear, "dents": car.dents.duplicate(), "visited": visited.keys(), "strokes": strokes,
		"cans": _taken(places.cans), "finds": _taken(places.finds), "keepsakes": keepsakes.duplicate(), "strange": encounters.seen.duplicate()}


func load_state(data: Dictionary) -> void:
	if int(data.get("version", 0)) != 1:
		return
	var pose: Array = data.car
	terrain.collide_around([pose[0]] as Array[Vector3], true)
	car.place(Transform3D(Basis(pose[1] as Quaternion), pose[0]))
	_last_safe = car.global_transform
	for i in range(peer_ids.size()):
		_stand(peer_ids[i], i)
	fuel.left = clampf(data.fuel, 0.0, Fuel.TANK)
	fuel.spare = data.spare
	_show_damage(data.wear, data.get("dents", []))
	strokes = data.strokes
	for id: String in data.visited:
		visited[id] = true
	for i in range(mini(places.cans.size(), data.cans.size())):
		_set_can(i, data.cans[i])
	keepsakes.assign(data.get("keepsakes", []))
	car.dash.hang(keepsakes)
	encounters.seen.assign(data.get("strange", []))
	var found: Array = data.get("finds", [])
	for i in range(mini(places.finds.size(), found.size())):
		_set_find(i, found[i])
	state_changed.emit()


func mark_visited(id: String) -> void:
	if not visited.has(id):
		visited[id] = true
		state_changed.emit()


# --- Laço ----------------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if car == null:
		return
	var host := multiplayer.is_server()
	# Quem está sentado vai com o carro: as outras seções medem distância pelo caçador.
	for seat in range(2):
		if hunters.has(seats.peers[seat]):
			(hunters[seats.peers[seat]] as Hunter).global_position = car.global_transform * Vector3(-0.38 + seat * 0.76, 0.1, 0.2)
	var points: Array[Vector3] = [car.global_position]
	var me: Hunter = hunters[_me]
	if seats.seat_of(_me) < 0:
		points.append(me.global_position)
	terrain.collide_around(points)
	forest.collide_around(points)
	if car.driving:
		_drive()
	_send += delta
	if _send >= SEND_EVERY:
		_send = 0.0
		_share_poses()
	if host:
		_host_step(delta)
	else:
		# O balanço corre igual nos dois; o anfitrião acerta o relógio.
		if stuck.stuck:
			stuck.clock += delta
	car.rock = stuck.rock()
	var threats: Array[Vector3] = [car.global_position]
	for id: int in hunters:
		if seats.seat_of(id) < 0:
			threats.append((hunters[id] as Hunter).global_position)
	traffic.advance(delta, threats)
	encounters.advance(delta)
	seats.advance(delta, car.speed, car.steer_angle, 1.0 if car.surface != World.Surface.ASPHALT else 0.25)
	var hands := seats.hands()
	if hands != null:
		hands.advance(delta, -car.wheel_turn())
	car.dash.advance(delta, car, fuel.share(), seats.seat_of(_me) >= 0)
	seats.lamp.visible = seats.wants_lamp()
	if seats.lamp.visible:
		seats.lamp.global_transform = seats.camera.global_transform
	_offer()
	_interact(delta)


func _process(_delta: float) -> void:
	if car == null:
		return
	var eye := get_viewport().get_camera_3d()
	if eye != null:
		terrain.look_from(eye.global_position)
		forest.look_from(eye.global_position)
		undergrowth.look_from(eye.global_position)


func _drive() -> void:
	var at_wheel := seats.peers[0] == _me
	if not at_wheel:
		car.throttle = 0.0
		car.brake = 0.0
		car.steer = 0.0
		car.handbrake = true
	elif test_input is Dictionary:
		car.throttle = test_input.get("throttle", 0.0)
		car.brake = test_input.get("brake", 0.0)
		car.steer = test_input.get("steer", 0.0)
		car.handbrake = test_input.get("handbrake", false)
	elif test_input == null:
		var free := not busy
		car.throttle = Input.get_action_strength("car_throttle") if free else 0.0
		car.brake = Input.get_action_strength("car_brake") if free else 0.0
		car.steer = Input.get_axis("car_left", "car_right") if free else 0.0
		car.handbrake = free and Input.is_action_pressed("car_handbrake")
	car.held = stuck.stuck


func _share_poses() -> void:
	if peer_ids.size() < 2:
		return
	var other := peer_ids[0] if peer_ids[1] == _me else peer_ids[1]
	if not other in multiplayer.get_peers():
		return
	if car.driving:
		_receive_car.rpc_id(other, car.global_position, car.global_basis.get_rotation_quaternion(), car.speed, car.steer_angle, car.throttle)
	if seats.seat_of(_me) < 0:
		var me: Hunter = hunters[_me]
		_receive_person.rpc_id(other, me.global_position, me.rotation.y, me.head.rotation.x, me.lamp.visible)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _receive_car(at: Vector3, turn: Quaternion, speed: float, wheel: float, gas: float) -> void:
	if car == null or car.driving or not at.is_finite() or not turn.is_finite() or not is_finite(speed + wheel + gas):
		return
	var now := Time.get_ticks_msec()
	if multiplayer.is_server():
		if multiplayer.get_remote_sender_id() != seats.peers[0]:
			return
		# Mais rápido que o carro anda: descarta.
		var gone := at.distance_to(car.global_position)
		if gone > 8.0 + 45.0 * (now - _last_pose_ms) / 1000.0:
			return
	_last_pose_ms = now
	car.follow(Transform3D(Basis(turn.normalized()), at), clampf(speed, -45.0, 45.0), clampf(wheel, -1.0, 1.0), clampf(gas, 0.0, 1.0))


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _receive_person(at: Vector3, yaw: float, pitch: float, light: bool) -> void:
	var id := multiplayer.get_remote_sender_id()
	var hunter := hunters.get(id) as Hunter
	if hunter == null or hunter.is_local or seats.seat_of(id) >= 0 or not at.is_finite() or not is_finite(yaw + pitch):
		return
	if absf(at.x) > World.HALF or absf(at.z) > World.HALF:
		return
	hunter.position = at
	hunter.rotation.y = yaw
	hunter.head.rotation.x = clampf(pitch, -1.42, 1.42)
	hunter.lamp.visible = light


# --- Regras do anfitrião ---------------------------------------------------------

func _host_step(delta: float) -> void:
	var driver := seats.peers[0]
	if car.engine_on:
		fuel.burn(delta, car.throttle)
		if fuel.empty():
			_broadcast()
	var pushing := _pushing != 0 and hunters.has(_pushing) and seats.seat_of(_pushing) < 0
	var was := stuck.stuck
	if driver != 0 or was:
		if stuck.advance(delta, car.surface, car.speed, car.throttle if car.engine_on else 0.0, pushing):
			_pushing = 0
			_broadcast()
			_tell(&"_kick_out", [])
		elif stuck.stuck != was:
			_broadcast()
	_sync += delta
	if _sync > 0.25 and peer_ids.size() > 1:
		_sync = 0.0
		_tell(&"_tick", [fuel.left, stuck.clock, stuck.progress])
	var manned := driver != 0 and roads_alive
	var plan := traffic.roll(delta, car.global_position, manned and absf(car.speed) > 4.0)
	if not plan.is_empty():
		_tell(&"_pass_by", [plan])
	var strange := encounters.roll(delta, car, manned)
	if strange != "":
		_tell(&"_strange", [strange])
	_hit_wait = maxf(0.0, _hit_wait - delta)
	_watch_people()
	_check += delta
	if _check > 0.25:
		_check = 0.0
		_watch_places()
		_watch_car()


@rpc("authority", "call_local", "reliable")
func _pass_by(plan: Dictionary) -> void:
	traffic.pass_by(plan)


@rpc("authority", "call_local", "reliable")
func _strange(kind: String) -> void:
	encounters.begin(kind, car)


@rpc("authority", "call_remote", "unreliable_ordered")
func _tick(left: float, clock: float, progress: float) -> void:
	fuel.left = left
	stuck.clock = clock
	stuck.progress = progress


func _watch_people() -> void:
	if absf(car.speed) < 3.0 or _hit_wait > 0.0:
		return
	for id: int in hunters:
		if seats.seat_of(id) >= 0 or fallen[id]:
			continue
		var local: Vector3 = car.to_local(hunters[id].global_position)
		if absf(local.x) < 1.3 and absf(local.z) < 2.8 and local.y > -1.5 and local.y < 2.0:
			_hit_wait = 1.0
			var side := car.global_basis.x * (signf(local.x) if absf(local.x) > 0.01 else 1.0)
			if absf(car.speed) > FALL_SPEED:
				fallen[id] = true
				_broadcast()
			_tell(&"_shove", [id, side * 2.2])
			person_hit.emit(id, absf(car.speed))


@rpc("authority", "call_local", "reliable")
func _shove(id: int, push: Vector3) -> void:
	var hunter: Hunter = hunters[id]
	if hunter.is_local:
		hunter.global_position += push
		hunter.global_position.y = maxf(hunter.global_position.y, World.height_at(hunter.global_position.x, hunter.global_position.z) + 0.1)


func _watch_places() -> void:
	for id: int in peer_ids:
		var at := position_of(id)
		var place := Locations.at(at)
		var now: String = place.get("id", "")
		var before: String = _inside.get(id, "")
		if now != before:
			_inside[id] = now
			_tell(&"_crossed", [before, now, id])
			if now != "" and now != _last_place and seats.seat_of(id) >= 0:
				_last_place = now
				encounters.trip_done()
		for spot: Dictionary in World.layout.poi:
			if not visited.has(spot.id) and Vector2(at.x - spot.at[0], at.z - spot.at[1]).length() < 30.0:
				_tell(&"_found", [spot.id])


@rpc("authority", "call_local", "reliable")
func _crossed(before: String, now: String, id: int) -> void:
	if before != "":
		location_left.emit(before, id)
	if now != "":
		mark_visited(now)
		location_entered.emit(now, id)


@rpc("authority", "call_local", "reliable")
func _found(id: String) -> void:
	mark_visited(id)


## Guarda o último trecho bom e resgata o carro que caiu na água ou do mapa.
func _watch_car() -> void:
	var at := car.global_position
	if World.water_level_at(at.x, at.z) > at.y + 0.75 or at.y < World.height_at(at.x, at.z) - 3.0:
		_recover()
	elif World.road_distance(at.x, at.z) < 3.0 and car.global_basis.y.y > 0.8 and not stuck.stuck:
		_last_safe = car.global_transform
	_struggle = _struggle + 0.25 if car.throttle > 0.5 and absf(car.speed) < 0.7 and not stuck.stuck and not fuel.empty() else maxf(0.0, _struggle - 0.1)


func _recover() -> void:
	stuck = Stuck.new()
	_pushing = 0
	var road := World.nearest_road(_last_safe.origin)
	var along: Vector3 = (road.along as Vector3) * Vector3(1, 0, 1)
	if along.dot(-_last_safe.basis.z) < 0.0:
		along = -along
	car.wear = minf(1.0, car.wear + 0.15)
	_struggle = 0.0
	_tell(&"_put_car", [Transform3D(Basis.looking_at(along.normalized()), (road.at as Vector3) + Vector3(0, 0.35, 0))])
	_broadcast()


@rpc("authority", "call_local", "reliable")
func _put_car(at: Transform3D) -> void:
	terrain.collide_around([at.origin] as Array[Vector3], true)
	car.place(at)
	notice.emit("O carro voltou para a estrada.")


@rpc("authority", "call_local", "reliable")
func _kick_out() -> void:
	if car.driving:
		car.held = false
		car.linear_velocity = -car.global_basis.z * 4.5


@rpc("any_peer", "call_local", "reliable")
func _request_wear(force: float, at: Vector3) -> void:
	if not multiplayer.is_server() or not is_finite(force) or not at.is_finite():
		return
	car.wear = clampf(car.wear + clampf(force, 0.0, 20.0) * 0.012, 0.0, 1.0)
	var mark := Vector4(clampf(at.x, -0.9, 0.9), clampf(at.y, 0.3, 1.2), clampf(at.z, -2.3, 2.3), clampf(force * 0.013, 0.02, 0.15))
	# Batida perto de outra afunda a mesma marca.
	for i in range(car.dents.size()):
		var old := car.dents[i]
		if Vector3(old.x, old.y, old.z).distance_to(Vector3(mark.x, mark.y, mark.z)) < 0.45:
			car.dents[i].w = minf(0.17, old.w + mark.w * 0.5)
			_broadcast()
			return
	if car.dents.size() >= 8:
		car.dents.pop_front()
	car.dents.append(mark)
	_broadcast()


func _broadcast() -> void:
	_tell(&"_apply_state", [_state(seats.peers)])


func _taken(list: Array[Dictionary]) -> Array:
	return list.map(func(entry: Dictionary) -> bool: return entry.taken)


func _state(sitting: Array[int]) -> Dictionary:
	return {"seats": sitting.duplicate(), "fuel": fuel.left, "spare": fuel.spare, "stuck": stuck.stuck, "plank": stuck.plank,
		"wear": car.wear, "dents": car.dents.duplicate(), "radio": car.dash.radio_on, "lights": car.lights_on, "fallen": fallen.duplicate(), "carrying": carrying.duplicate(),
		"cans": _taken(places.cans), "finds": _taken(places.finds), "keepsakes": keepsakes.duplicate()}


@rpc("authority", "call_local", "reliable")
func _apply_state(state: Dictionary) -> void:
	fuel.left = state.fuel
	fuel.spare = state.spare
	stuck.stuck = state.stuck
	stuck.plank = state.plank
	car.lights_on = state.lights
	_show_damage(state.wear, state.dents)
	if car.dash.radio_on != state.radio:
		car.dash.set_radio(state.radio)
	carrying = state.carrying
	for i in range(places.cans.size()):
		_set_can(i, state.cans[i])
	for i in range(places.finds.size()):
		_set_find(i, state.finds[i])
	keepsakes.assign(state.keepsakes)
	car.dash.hang(keepsakes)
	fallen = state.fallen
	for id: int in hunters:
		hunters[id].downed = fallen.get(id, false)
	var before := seats.peers.duplicate()
	var now: Array[int] = []
	now.assign(state.seats)
	if before != now:
		for id: int in peer_ids:
			var sat := id in before
			var sits := id in now
			if sits and not sat:
				_settle(id)
			elif sat and not sits:
				_stand(id, before.find(id))
		seats.occupy(now, _me)
		if seats.seat_of(_me) < 0:
			(hunters[_me] as Hunter).camera.make_current()
	_apply_drive()
	state_changed.emit()


func _apply_drive() -> void:
	var driver := seats.peers[0]
	var mine := driver == _me or (driver == 0 and multiplayer.is_server())
	if car.driving != mine:
		car.driving = mine
		_last_pose_ms = Time.get_ticks_msec()
	car.engine_on = driver != 0 and not fuel.empty()


func _set_can(i: int, taken: bool) -> void:
	places.cans[i].taken = taken
	places.cans[i].node.visible = not taken


func _show_damage(amount: float, marks: Array) -> void:
	var typed: Array[Vector4] = []
	typed.assign(marks)
	car.show_damage(amount, typed)


func _set_find(i: int, taken: bool) -> void:
	places.finds[i].taken = taken
	places.finds[i].node.visible = not taken


## Senta: o corpo do caçador sai de cena e a cabine mostra o dele.
func _settle(id: int) -> void:
	var hunter: Hunter = hunters[id]
	hunter.captive = &"seated"
	hunter.hide()
	hunter.lamp.hide()
	hunter.collision_layer = 0
	hunter.collision_mask = 0


func _stand(id: int, seat: int) -> void:
	var hunter: Hunter = hunters[id]
	var at: Vector3 = car.global_transform * (Seats.DOORS[clampi(seat, 0, 1)] as Vector3)
	at.y = maxf(World.height_at(at.x, at.z), at.y - 0.5) + 0.12
	hunter.global_position = at
	hunter.rotation.y = car.global_rotation.y
	hunter.velocity = Vector3.ZERO
	hunter.captive = &""
	hunter.show()
	hunter.collision_layer = 2
	hunter.collision_mask = 1


## Chama aqui e em cada parceiro que já montou o mundo. Quem ainda está no menu não tem
## este nó, então nada vai para todos às cegas.
func _tell(method: StringName, arguments: Array, here := true) -> void:
	for peer in peer_ids:
		if peer != _me and peer in multiplayer.get_peers():
			rpc_id.callv([peer, method] + arguments)
	if here:
		callv(method, arguments)


# --- Pedidos ---------------------------------------------------------------------

func ask(kind: String, value := 0) -> void:
	_request.rpc_id(1, kind, value)


@rpc("any_peer", "call_local", "reliable")
func _request(kind: String, value: int) -> void:
	if not multiplayer.is_server():
		return
	var id := multiplayer.get_remote_sender_id()
	if id == 0:
		id = 1
	if not hunters.has(id):
		return
	var seat := seats.seat_of(id)
	var peers := seats.peers.duplicate()
	var near := _near(id)
	match kind:
		"sit":
			if seat >= 0 or not value in [0, 1] or peers[value] != 0 or fallen[id] or absf(car.speed) > 1.0 or car.tipped() or near.door != value:
				return
			if _pushing == id:
				_pushing = 0
			peers[value] = id
		"leave":
			if seat < 0 or absf(car.speed) > 1.6:
				return
			peers[seat] = 0
		"swap":
			if seat < 0 or peers[1 - seat] != 0 or absf(car.speed) > 1.0:
				return
			peers[seat] = 0
			peers[1 - seat] = id
		"lights":
			if seat != 0:
				return
			car.lights_on = not car.lights_on
		"radio":
			if seat < 0:
				return
			car.dash.set_radio(not car.dash.radio_on)
		"push":
			_pushing = id if value == 1 and near.rear and stuck.stuck and not fallen[id] else (0 if _pushing == id else _pushing)
			return
		"plank":
			if not stuck.stuck or not near.rear:
				return
			stuck.plank = true
		"pump":
			var pump := _pump_near(car.global_position)
			if pump.is_empty() or seat >= 0 or position_of(id).distance_to(car.global_position) > 6.0:
				return
			fuel.pump(pump.full)
			if pump.full:
				car.wear = 0.0
				car.dents.clear()
		"spare":
			if not near.rear or not fuel.use_spare():
				return
		"can":
			if value < 0 or value >= places.cans.size() or places.cans[value].taken or carrying.has(id) or position_of(id).distance_to(places.cans[value].at) > 3.0:
				return
			places.cans[value].taken = true
			carrying[id] = value
		"take":
			if value < 0 or value >= places.finds.size() or places.finds[value].taken or places.finds[value].kind == "paper" or position_of(id).distance_to(places.finds[value].at) > 3.2:
				return
			var find: Dictionary = places.finds[value]
			find.taken = true
			if find.kind == "keepsake":
				keepsakes.append(find.place)
			_tell(&"_announce", [value, id])
		"pour":
			if not near.rear or not carrying.has(id):
				return
			fuel.add(Fuel.CAN)
			carrying.erase(id)
		"lift_car":
			if not car.tipped() or not near.close:
				return
			_recover_upright()
		"recover":
			if seat != 0 or _struggle < 1.5:
				return
			_recover()
			return
		"revive":
			if not fallen.get(value, false) or value == id or position_of(id).distance_to(position_of(value)) > 2.5:
				return
			fallen[value] = false
		_:
			return
	var typed: Array[int] = []
	typed.assign(peers)
	_next_seats(typed)


## Reenvia o estado com a nova ocupação, sem mexer antes na cópia local.
func _next_seats(peers: Array[int]) -> void:
	_tell(&"_apply_state", [_state(peers)])


func _recover_upright() -> void:
	var ahead := -car.global_basis.z * Vector3(1, 0, 1)
	if ahead.length() < 0.1:
		ahead = Vector3.FORWARD
	var at := car.global_position
	at.y = World.height_at(at.x, at.z) + 0.35
	_tell(&"_put_car", [Transform3D(Basis.looking_at(ahead.normalized()), at)])


## Onde a pessoa está em relação ao carro: {door: -1/0/1, rear, close}.
func _near(id: int) -> Dictionary:
	var local: Vector3 = car.to_local(hunters[id].global_position)
	var door := -1
	for i in range(2):
		if local.distance_to(Seats.DOORS[i]) < DOOR_REACH:
			door = i
	return {"door": door, "rear": absf(local.x) < 1.5 and local.z > 1.9 and local.z < 4.0 and absf(local.y) < 1.6, "close": local.length() < 4.5}


func _pump_near(at: Vector3) -> Dictionary:
	for pump: Dictionary in places.pumps:
		if pump.at.distance_to(at) < (PUMP_REACH * 2.0 if pump.full else PUMP_REACH):
			return pump
	return {}


## A ação possível agora, da mais urgente para a menos.
func _offer() -> void:
	offer = {}
	if busy:
		return
	var seat := seats.seat_of(_me)
	if seat >= 0:
		if seat == 0 and _struggle >= 3.0 and multiplayer.is_server() or seat == 0 and not multiplayer.is_server() and _stalled():
			offer = {"kind": "recover", "text": "Segure [E] para voltar à estrada"}
		elif absf(car.speed) < 1.5:
			offer = {"kind": "leave", "text": "[E] Sair"}
		return
	if fallen.get(_me, false):
		return
	var near := _near(_me)
	for id: int in peer_ids:
		if id != _me and fallen.get(id, false) and position_of(_me).distance_to(position_of(id)) < 2.4:
			offer = {"kind": "revive", "value": id, "text": "Segure [E] para levantar"}
			return
	if car.tipped() and near.close:
		offer = {"kind": "lift_car", "text": "Segure [E] para desvirar"}
	elif near.rear and stuck.stuck:
		if seats.peers[0] != 0:
			offer = {"kind": "push", "text": "Segure [E] para empurrar"}
		elif not stuck.plank:
			offer = {"kind": "plank", "text": "Segure [E] para calçar o pneu"}
	elif near.rear and carrying.has(_me):
		offer = {"kind": "pour", "text": "Segure [E] para pôr a gasolina"}
	elif near.rear and fuel.spare and fuel.left < Fuel.TANK - Fuel.CAN and _pump_near(car.global_position).is_empty():
		offer = {"kind": "spare", "text": "Segure [E] para usar o galão reserva"}
	elif near.rear or (near.close and near.door < 0):
		var pump := _pump_near(car.global_position)
		if not pump.is_empty() and (fuel.left < (Fuel.TANK if pump.full else Fuel.PUMP_FILL) - 5.0 or (pump.full and car.wear > 0.02)):
			offer = {"kind": "pump", "text": "Segure [E] para abastecer" + (" e consertar" if pump.full and car.wear > 0.02 else "")}
	if not offer.is_empty():
		return
	if near.door >= 0 and seats.peers[near.door] == 0 and absf(car.speed) < 1.0 and not car.tipped():
		offer = {"kind": "sit", "value": near.door, "text": "[E] Entrar ao volante" if near.door == 0 else "[E] Entrar no carona"}
		return
	if not carrying.has(_me):
		for i in range(places.cans.size()):
			if not places.cans[i].taken and position_of(_me).distance_to(places.cans[i].at) < 2.2:
				offer = {"kind": "can", "value": i, "text": "[E] Pegar o galão"}
				return
	# O que está mais perto da mira, ao alcance da mão.
	var eye: Vector3 = me_eye()
	var ahead: Vector3 = -(hunters[_me] as Hunter).head.global_basis.z
	var best := 0.86
	for i in range(places.finds.size()):
		var find: Dictionary = places.finds[i]
		var way: Vector3 = find.at - eye
		if find.taken or way.length() > 2.3 or ahead.dot(way.normalized()) < best:
			continue
		best = ahead.dot(way.normalized())
		offer = {"kind": "read" if find.kind == "paper" else "take", "value": i, "text": "[E] Ler" if find.kind == "paper" else "[E] Pegar"}


func me_eye() -> Vector3:
	return (hunters[_me] as Hunter).head.global_position


@rpc("authority", "call_local", "reliable")
func _announce(index: int, peer: int) -> void:
	var find: Dictionary = places.finds[index]
	if find.kind == "supply":
		supply_found.emit(Stories.SUPPLIES[find.place][find.index], peer)
	else:
		keepsake_found.emit(find.place, peer)


func read(index: int) -> void:
	var find: Dictionary = places.finds[index]
	var papers := Stories.papers(find.place)
	if find.kind == "paper" and find.index < papers.size():
		paper_opened.emit(papers[find.index].title, papers[find.index].text)


var _stall_since := 0
## No convidado ao volante: o anfitrião é quem confirma, aqui é só para oferecer.
func _stalled() -> bool:
	if car.throttle < 0.5 or absf(car.speed) > 0.7 or stuck.stuck or fuel.empty():
		if car.throttle < 0.5 and Input.is_action_pressed("interact"):
			return _stall_since > 0 and Time.get_ticks_msec() - _stall_since > 3500
		_stall_since = 0
		return false
	if _stall_since == 0:
		_stall_since = Time.get_ticks_msec()
	return Time.get_ticks_msec() - _stall_since > 3500


func _interact(delta: float) -> void:
	if test_input != null:
		return
	var kind: String = offer.get("kind", "")
	if _held_kind == "push" and (kind != "push" or not Input.is_action_pressed("interact")):
		ask("push", 0)
		_held_kind = ""
	if kind == "" or not Input.is_action_pressed("interact"):
		hold_progress = 0.0
		if _held_kind != "push":
			_held_kind = ""
		return
	if kind == "push":
		if _held_kind != "push":
			_held_kind = "push"
			ask("push", 1)
		hold_progress = stuck.progress
	elif HOLD.has(kind):
		if _held_kind == "done":
			return
		_held_kind = kind
		hold_progress += delta / HOLD[kind]
		if hold_progress >= 1.0:
			hold_progress = 0.0
			_held_kind = "done"
			ask(kind, offer.get("value", 0))
	elif Input.is_action_just_pressed("interact") and kind == "read":
		read(offer.value)
	elif Input.is_action_just_pressed("interact"):
		ask(kind, offer.get("value", 0))


func _unhandled_input(event: InputEvent) -> void:
	if car == null or busy:
		return
	var seat := seats.seat_of(_me)
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# A pé quem trata o mouse é o próprio caçador; girar aqui também dobraria o giro.
		if seat >= 0:
			look(event.relative * PlayerSettings.look_speed())
	elif event.is_action_pressed("car_swap") and seat >= 0:
		ask("swap")
	elif event.is_action_pressed("car_lights") and seat == 0:
		ask("lights")
	elif event.is_action_pressed("car_radio") and seat >= 0:
		ask("radio")
	elif event.is_action_pressed("car_window") and seat == 1:
		seats.leaning = not seats.leaning
	elif event.is_action_pressed("car_horn") and seat == 0:
		_tell(&"_horn", [])
	elif event.is_action_pressed("flashlight") and seat < 0:
		var me: Hunter = hunters[_me]
		me.lamp.visible = not me.lamp.visible


func look(motion: Vector2) -> void:
	if seats.seat_of(_me) >= 0:
		seats.turn(motion)
		return
	var me: Hunter = hunters[_me]
	me.rotation.y -= motion.x
	me.head.rotation.x = clampf(me.head.rotation.x - motion.y, -1.42, 1.42)


@rpc("any_peer", "call_local", "reliable")
func _horn() -> void:
	car.horn()


func _exit_tree() -> void:
	Art.forget()


# --- Mapa de papel ---------------------------------------------------------------

## O mapa abre no banco do carona, no solo com o carro parado, ou a pé.
func can_open_map() -> bool:
	return seats.seat_of(_me) != 0 or absf(car.speed) < 0.8


func share_rub(point: Vector2) -> void:
	_tell(&"_rub", [point])


@rpc("any_peer", "call_local", "reliable")
func _rub(point: Vector2) -> void:
	if not point.is_finite():
		return
	strokes = strokes.filter(func(line: PackedVector2Array) -> bool:
		for p in line:
			if p.distance_to(point) < 0.02:
				return false
		return true)
	state_changed.emit()


func share_stroke(points: PackedVector2Array) -> void:
	strokes.append(points)
	if peer_ids.size() > 1:
		_tell(&"_receive_stroke", [points], false)


@rpc("any_peer", "call_remote", "reliable")
func _receive_stroke(points: PackedVector2Array) -> void:
	if points.size() > 1 and points.size() < 2000 and strokes.size() < 400:
		strokes.append(points)
		state_changed.emit()
