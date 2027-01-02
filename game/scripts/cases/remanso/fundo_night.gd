## A noite de Remanso Fundo, em blocos: a estrada com a carona (ride.gd), ela a pé, a captura, a
## viagem, a casa, a parede e a escolha. O anfitrião decide tudo; `state` vai inteiro a cada mudança.
## Roteiro: docs/secoes/C5_MULHER_DE_BRANCO.md, seções 7 a 9.
extends Node3D

const Map := preload("res://scripts/cases/remanso/fundo_map.gd")
const Ground := preload("res://scripts/cases/remanso/ride_ground.gd")
const Ride := preload("res://scripts/cases/remanso/ride.gd")
const Blocks := preload("res://scripts/cases/remanso/ride_blocks.gd")
const Dream := preload("res://scripts/cases/remanso/fundo_dream.gd")
const Texts := preload("res://scripts/cases/remanso/fundo_night_texts.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Folk := preload("res://scripts/cases/porto/port_folk.gd")
const Audio := preload("res://scripts/case_audio.gd")
const ItemAudio := preload("res://scripts/item_audio.gd")
const CallBook := preload("res://scripts/campaign/call_book.gd")

const SHOTGUN := 2
const IRON := 3
## Segundos de cada gesto.
const HOLDS := {"take": 0.4, "salt": 0.8, "hit": 1.1, "circle": 4.0, "give": 2.0, "rescue": 3.0, "heal": 2.0}
const SALT_TIME := 12.0
const NAME_TIME := 6.0
const TOUCH := 1.25
const WOUND := 35
const HESITATE := 5.0
## Sem ninguém achar o covil nem a serraria, o 2º ato vem sozinho.
const ACT_ONE := 480.0
const SHORT_ACT := 90.0
const CAPTIVE_TIME := 150.0
const WRONG_COST := 30.0
const OBJECTS := ["ribbon", "doll", "thimble"]
## Onde o laço e a boneca podem ter ficado: prédio e ponto, ou "chapel" junto das pedras.
const RIBBONS := [["school", 4.6, 1.74, -3.2], ["store", -4.2, 1.0, 1.9], ["chapel", 0.0, 0.0, 0.0]]
const DOLLS := [["clinic", -3.9, 0.56, -1.8], ["genesio", -4.0, 0.56, -2.0], ["mill", 6.9, 0.84, -5.5]]
const SPARES := {"ribbon": [1.8, 0.56, -4.6], "doll": [-0.8, 0.56, -4.6], "thimble": [0.15, 0.84, -5.35]}
## As portas do casarão que o sal fecha: [x, z].
const DOORS := {"front": [0.8, 6.0], "dining": [-0.9, 3.15], "stairs": [2.5, 3.15], "hall": [1.3, -0.3], "west": [-3.9, -0.3], "east": [4.5, -0.3], "music": [-2.05, -1.9], "office": [3.45, -1.9]}
## Cômodo -> [meio x, z]; passagens: [de, para, porta ou parede].
const ROOMS := {"out": [0.8, 9.0], "hall": [0.8, 3.0], "dining": [-4.0, 3.0], "stairs": [4.2, 2.4], "corridor": [0.6, -1.1], "music": [-3.6, -3.8], "office": [4.2, -3.8], "sewing": [0.5, -3.6]}
const WAYS := [["out", "hall", "front"], ["hall", "dining", "dining"], ["hall", "stairs", "stairs"], ["hall", "corridor", "hall"], ["dining", "corridor", "west"], ["stairs", "corridor", "east"],
	["corridor", "music", "music"], ["corridor", "office", "office"], ["corridor", "sewing", "wall:corridor"], ["music", "sewing", "wall:music"], ["office", "sewing", "wall:office"]]
const WALL_AT := {"corridor": [0.5, -1.9], "music": [-1.3, -4.0], "office": [2.3, -4.0]}
const CIRCLE := [0.5, -1.05]

var case: Node3D
var run: Node
var map: Map
var world: Node3D
var ride: Ride
var act := 1
## A campanha já pôs a névoa e a passagem acabou.
var settled := false
var over := false
## O que os dois sabem. Nada aqui é nó.
var state := {"act": 1, "salt": 0, "hammer": false, "has": {}, "given": [], "names": [], "said": {}, "doors": {}, "hits": {}, "broken": [], "augusto": false, "house": false,
	"held": {}, "count": 0, "ammo": [4, 0, 0, 0], "health": {}, "healed": false, "bound": false, "free": false, "fixed": "", "ribbon": 0, "doll": 0}
## Ela a pé: {on, at, yaw, mode, form}. mode: "walk", "hunt", "still", "back", "bound", "sit".
var her := {"on": false, "at": Vector3.ZERO, "yaw": 0.0, "mode": "walk", "form": 0}

var _me := 1
var _host := true
var _clock := 0.0
var _share_wait := 0.0
var _pose_wait := 0.0
var _seen_wait := 60.0
var _hunt_left := 0.0
var _still_left := 0.0
var _touch_wait := 0.0
var _prey := 0
var _lines: Array = []
var _line_wait := 0.0
var _lied := false
var _said_wall := false
var _was_curve := true
var _ending := 0.0
var _far: Dictionary = {}
var _chase := 0
var _offered := 0
var _chase_wait := 6.0
var _bodies: Array[Node3D] = []
var _things: Dictionary = {}
var _salt: Dictionary = {}
var _circle: Node3D
var _augusto: Node3D
var _dream: Dream
var _flood: OmniLight3D
var _stopped := false
var _shown_act := 0
var _engine: AudioStreamPlayer3D
var _shown_at := Vector3.ZERO
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	name = "Night"
	map = case.map
	world = case.world
	_me = multiplayer.get_unique_id()
	_host = multiplayer.is_server()
	_rng.seed = run.campaign.state.case_seed * 11 + run.campaign.night
	map.show_lady(false)
	blocks_up()
	ride = Ride.new()
	ride.name = "Ride"
	ride.night = self
	add_child(ride)
	ride.build(world)
	world.ride = ride
	for asset: String in ["remanso_mulher", "remanso_mulher_afogada"]:
		_bodies.append(ride.lady._standing(asset))
	_build_things()
	if _host:
		_set_table()
		_apply(state)
	else:
		_ask.rpc_id(1)


func blocks_up() -> void:
	var around := Blocks.new()
	add_child(around)
	around._things()
	around._valter = map.valter_car_node
	around._mill = map.mill_glow
	world.blocks = around
	around.set_lap(0)


## O que o dia e as outras noites deixaram pronto.
func _set_table() -> void:
	var gone: Array = case.dead()
	var helps := func(who: String) -> bool: return case.inv.found.has("help_" + who) and not who in gone
	state.ribbon = _rng.randi() % RIBBONS.size()
	state.doll = _rng.randi() % DOLLS.size()
	state.names = ["older", "younger"] if case.inv.found.has("names") else []
	state.floor = int(run.campaign.state.supplies.get("sal", 3)) + (2 if helps.call("odete") else 0)
	state.help = {"queiroz": helps.call("queiroz"), "sales": helps.call("sales"), "marina": helps.call("marina"), "genesio": helps.call("genesio"), "zefa": helps.call("zefa")}
	state.unmasked = case.inv.conclusion("extra") == "vidal"
	state.augusto = bool(run.campaign.fact("augusto", false))
	for peer: int in case.hunters:
		state.health[peer] = 100
	var shells := int(run.campaign.state.supplies.get("cartuchos", 4))
	state.ammo = [mini(6, shells), 0, 0, maxi(0, shells - 6)]
	if not state.augusto:
		for line: String in (Texts.UNMASKED if state.unmasked else Texts.DUSK):
			_lines.append([CallBook.caller(run.campaign.active_case), line])
		_line_wait = 7.0


func solo() -> bool:
	return case.peer_ids.size() < 2


# --- o que a carona pergunta ---

## Quem marcou o covil certo tem mais tempo no primeiro encontro.
func head_start() -> float:
	return 2.0 if run.link != null and run.link.conclusions().get("lair", "") == case.lair else 0.0


func may_swap() -> bool:
	return act >= 2 and (state.held as Dictionary).is_empty()


## Só se aceita levá-la quando Augusto já morreu e ninguém está preso.
func may_accept() -> bool:
	return act == 2 and state.augusto and (state.held as Dictionary).is_empty() and not over


func at_gate() -> void:
	ride.idle = true
	world.seat_all([0, 0] as Array[int])
	world.gather()
	act = 3
	state.act = 3
	state.house = true
	her = {"on": true, "at": world.car.global_position - world.car.global_basis.z * 5.2, "yaw": 0.0, "mode": "still", "form": 1}
	_still_left = 7.0
	_hunt_left = INF
	_share()


## Caiu no rio com ela: conta como captura.
func drowned(peer: int) -> void:
	_capture(peer)


# --- anfitrião ---

func _physics_process(delta: float) -> void:
	if _stopped or run.scene != null:
		return
	settled = true
	_clock += delta
	if _host and not over:
		_host_step(delta)
	elif _host and _ending > 0.0:
		_ending -= delta
		if _ending <= 0.0:
			_finish()
	for peer: int in state.health:
		if case.health.has(peer):
			case.health[peer] = maxi(1, state.health[peer])
	_dream_step(delta)
	_draw(delta)


func _host_step(delta: float) -> void:
	_speak(delta)
	if act == 1:
		var short: bool = state.augusto
		if _clock > (SHORT_ACT if short else ACT_ONE) or (not short and _someone_in("mill")):
			_second()
	if not state.augusto and act == 1 and not _lied and _clock > 75.0 and ride.on_curve and _lines.is_empty() and ride.phase == Ride.Phase.IDLE:
		_lied = true
		_lines.append([CallBook.caller(run.campaign.active_case), Texts.LIE])
	if state.help.get("marina", false) and ride.on_curve != _was_curve and not state.house:
		_lines.append(["Marina", Texts.MARINA[0 if ride.on_curve else 1]])
	_was_curve = ride.on_curve
	for door: String in (state.doors as Dictionary).keys():
		state.doors[door] -= delta
		if state.doors[door] <= 0.0:
			state.doors.erase(door)
			_share()
	for peer: int in (state.held as Dictionary).keys():
		state.held[peer].left -= delta
		if state.held[peer].left <= 0.0:
			_lose()
			return
	_lost_in_fog(delta)
	_her_step(delta)
	_share_wait -= delta
	if _share_wait <= 0.0:
		_share()
	_pose_wait -= delta
	if _pose_wait <= 0.0:
		_pose_wait = 0.1
		_pose.rpc(her)


## Augusto morre no rádio, e ela muda.
func _second() -> void:
	act = 2
	state.act = 2
	if not state.augusto:
		state.augusto = true
		run.campaign.set_fact("augusto", true)
		_lines.clear()
		_line_wait = 2.5
		var who := CallBook.caller(run.campaign.active_case)
		for line: String in Texts.SHE_COMES + [Texts.LAST]:
			_lines.append([who, line])
	_seen_wait = 40.0
	_share()


func _speak(delta: float) -> void:
	_line_wait -= delta
	if _lines.is_empty() or _line_wait > 0.0 or run.radio.speaking:
		return
	var line: Array = _lines.pop_front()
	_line_wait = 1.2
	run.campaign.tell_node(run, &"_say", line)
	run._say(line[0], line[1])


func _free(peer: int) -> bool:
	return not state.held.has(peer)


func _on_foot() -> Array:
	return case.hunters.keys().filter(func(peer: int) -> bool: return _free(peer) and not world.is_seated(peer) and peer != ride.missing)


func _someone_in(place: String) -> bool:
	return _on_foot().any(func(peer: int) -> bool: return map.inside(case.hunters[peer].global_position) == place)


## A pé, a estrada não chega: longe do carro e dos lugares, a névoa devolve à cidade.
func _lost_in_fog(delta: float) -> void:
	for peer: int in _on_foot():
		var here: Vector3 = case.hunters[peer].global_position
		var near: bool = here.distance_to(world.car.global_position) < 70.0
		for spot: Array in [[Vector2(-10, 20), 84.0], [Map.CHAPEL, 34.0], [Ground.HOUSE, 46.0], [Map.MILL, 36.0], [Map.LAIRS.bridge[1], 26.0], [Map.LAIRS.wheel[1], 26.0], [Map.LAIRS.boat[1], 32.0]]:
			near = near or Vector2(here.x, here.z).distance_to(Ground.world_point(spot[0])) < spot[1]
		_far[peer] = 0.0 if near else float(_far.get(peer, 0.0)) + delta
		if _far[peer] > 5.0:
			_far[peer] = 0.0
			ride._all(&"_curtain", [2.4, "fog"])
			world.put_person(peer, map.spot(Map.Paths.STREET_END, 0.2), PI * 0.5)


# --- ela a pé ---

func _her_step(delta: float) -> void:
	_touch_wait -= delta
	if not her.on:
		_seen_wait -= delta
		if act == 2 and _seen_wait <= 0.0 and ride.phase == Ride.Phase.IDLE and ride.on_curve and not run.campaign.holding("retreat"):
			_appear()
		return
	match her.mode:
		"still", "back":
			_still_left -= delta
			if her.mode == "back" and _prey != 0 and case.hunters.has(_prey):
				_step_toward(case.hunters[_prey].global_position, -2.4 * delta)
			if _still_left <= 0.0:
				her.mode = "hunt"
			return
		"bound", "sit":
			return
	_hunt_left -= delta
	if _hunt_left <= 0.0:
		_vanish()
		return
	_chase_wait -= delta
	if state.house and _chase_wait <= 0.0 and _chase < Texts.CHASE.size():
		_chase_wait = 14.0
		ride._say(Texts.CHASE[_chase], 0)
		_chase += 1
	var prey := _nearest(her.at)
	if prey == 0:
		if not state.house:
			_vanish()
		return
	_prey = prey
	var goal: Vector3 = case.hunters[prey].global_position
	# Diante de quem tem o que é das meninas, ela hesita uns segundos antes de ferir.
	if _offered == state.given.size() and can_give(prey) != "":
		_offered += 1
		_touch_wait = HESITATE
	var pace := (2.9 if solo() else 3.4) * (1.0 if her.mode == "hunt" else 0.5)
	var next := _route(her.at, goal)
	if next.is_finite():
		_step_toward(next, pace * delta)
	if her.at.distance_to(goal) < TOUCH and _touch_wait <= 0.0:
		_touch_wait = 2.2
		_still_left = 1.6
		her.mode = "back"
		_hurt(prey, WOUND)


## Aparece de costas para ninguém: a uns 18 m, fora da vista de quem está mais perto.
func _appear() -> void:
	_seen_wait = _rng.randf_range(70.0, 110.0)
	var people := _on_foot().filter(func(peer: int) -> bool: return case.hunters[peer].global_position.distance_to(map.spot(Map.Paths.PARK)) > PARK_SAFE)
	if people.is_empty():
		_seen_wait = 15.0
		return
	var peer: int = people[_rng.randi() % people.size()]
	var hunter: Node3D = case.hunters[peer]
	var behind: Vector3 = hunter.global_basis.z
	var spot := hunter.global_position + Basis(Vector3.UP, _rng.randf_range(-0.9, 0.9)) * behind * 18.0
	if map.inside(hunter.global_position) != "" and map.inside(hunter.global_position) != "manor":
		# Ninguém a vê entrar: ela espera do lado de fora da porta.
		var id := map.inside(hunter.global_position)
		spot = map.at(id, 0.0, 0.0, map.places[id].size.z * 0.5 + 9.0)
	spot.y = Ground.World.height_at(spot.x, spot.z)
	if Ground.World.water_level_at(spot.x, spot.z) > spot.y:
		_seen_wait = 6.0
		return
	her = {"on": true, "at": spot, "yaw": 0.0, "mode": "walk", "form": 1}
	_hunt_left = 26.0
	_share()
	get_tree().create_timer(4.0).timeout.connect(func() -> void:
		if her.on and her.mode == "walk":
			her.mode = "hunt")


const PARK_SAFE := 12.0


func _vanish() -> void:
	her.on = false
	her.mode = "walk"
	_share()


func _nearest(from: Vector3) -> int:
	var best := 0
	for peer: int in _on_foot():
		# Na vaga, com o motor desligado, ela não chega perto.
		if not state.house and case.hunters[peer].global_position.distance_to(map.spot(Map.Paths.PARK)) < PARK_SAFE:
			continue
		if best == 0 or from.distance_to(case.hunters[peer].global_position) < from.distance_to(case.hunters[best].global_position):
			best = peer
	return best


func _step_toward(goal: Vector3, metres: float) -> void:
	var way: Vector3 = (goal - her.at) * Vector3(1, 0, 1)
	if way.length() < 0.05:
		return
	her.at += way.normalized() * minf(metres, way.length())
	her.yaw = atan2(-way.x, -way.z) if metres > 0.0 else her.yaw
	her.at.y = _floor(her.at, goal.y)


func _floor(at: Vector3, near: float) -> float:
	var id := map.inside(at)
	if id == "manor":
		var p := map.in_manor(at)
		var low: float = map.at("manor", 0, 0, 0).y
		if p.x > 5.2 and p.z > 0.2 and p.z < 4.6 and near > low + 0.4:
			return low + remap(p.z, 4.6, 0.2, 0.0, 3.05)
		return low + (3.05 if at.y > low + 2.6 else 0.0)
	return map.at(id, 0, 0, 0).y if id != "" else Ground.World.height_at(at.x, at.z)


func room_of(at: Vector3) -> String:
	var p := map.in_manor(at)
	if p.y > 2.4 and absf(p.x) < 6.5 and absf(p.z) < 6.0:
		return "above"
	if absf(p.x) > 6.5 or absf(p.z) > 6.0:
		return "out"
	if p.z < -1.9:
		return "music" if p.x < -1.3 else ("office" if p.x > 2.3 else "sewing")
	if p.z < -0.3:
		return "corridor"
	return "dining" if p.x < -0.9 else ("stairs" if p.x > 2.5 else "hall")


## O próximo ponto do caminho dela. Dentro do casarão ela usa as portas, e o sal as fecha.
func _route(from: Vector3, goal: Vector3) -> Vector3:
	var target := map.inside(goal)
	if target != "" and target != "manor":
		# Nas casas dos outros ela não entra: fica na porta.
		return map.at(target, 0.0, 0.0, map.places[target].size.z * 0.5 + 1.4)
	var here := room_of(from)
	var there := room_of(goal)
	if here == there:
		return goal if here != "out" or not _crosses(from, goal) else _around(from, goal)
	if here == "above":
		return map.at("manor", 5.84, 3.05, 0.0) if map.in_manor(from).z < 0.1 else map.at("manor", 5.84, 0.0, 4.7)
	if there == "above":
		if here == "stairs":
			var p := map.in_manor(from)
			return map.at("manor", 5.84, 0.0, 4.9) if p.x < 5.5 else map.at("manor", 5.84, 3.05, -0.4)
		there = "stairs"
	# Busca em largura, sem passar por porta com sal nem por parede inteira.
	var came := {here: ["", ""]}
	var queue := [here]
	while not queue.is_empty() and not came.has(there):
		var now: String = queue.pop_front()
		for way: Array in WAYS:
			for turn in range(2):
				if way[turn] == now and not came.has(way[1 - turn]) and _passes(way[2]):
					came[way[1 - turn]] = [now, way[2]]
					queue.append(way[1 - turn])
	if not came.has(there):
		return Vector3.INF
	var step := there
	while came[step][0] != here:
		step = came[step][0]
	var gate: String = came[step][1]
	var spot: Array = WALL_AT[gate.trim_prefix("wall:")] if gate.begins_with("wall:") else DOORS[gate]
	var door := map.at("manor", spot[0], 0.0, spot[1])
	if here == "out" and _crosses(from, door):
		return _around(from, door)
	# Já na soleira: segue para o cômodo do outro lado.
	if Vector2(from.x - door.x, from.z - door.z).length() < 0.35:
		return map.at("manor", ROOMS[step][0], 0.0, ROOMS[step][1])
	return door


func _passes(gate: String) -> bool:
	return gate.trim_prefix("wall:") in state.broken if gate.begins_with("wall:") else not state.doors.has(gate)


## A reta entre dois pontos de fora passa por dentro da casa?
func _crosses(from: Vector3, to: Vector3) -> bool:
	for i in range(1, 8):
		var p := map.in_manor(from.lerp(to, i / 8.0))
		if absf(p.x) < 6.3 and absf(p.z) < 5.7:
			return true
	return false


func _around(from: Vector3, to: Vector3) -> Vector3:
	var best := to
	var far := INF
	for x: float in [-9.0, 9.0]:
		for z: float in [-8.5, 8.5]:
			var corner := map.at("manor", x, 0.0, z)
			var total := from.distance_to(corner) + corner.distance_to(to) + (40.0 if _crosses(from, corner) else 0.0) + (20.0 if _crosses(corner, to) else 0.0)
			if total < far and from.distance_to(corner) > 0.6:
				far = total
				best = corner
	return best


# --- ferir, prender, soltar ---

func _hurt(peer: int, amount: int) -> void:
	state.health[peer] = maxi(0, int(state.health.get(peer, 100)) - amount)
	_struck.rpc(peer)
	if state.health[peer] <= 0:
		if state.house:
			# No fim ela não leva ninguém: derruba, e segue para a parede.
			state.health[peer] = 40
			_still_left = 5.0
			her.mode = "still"
			if solo():
				state.fails = int(state.get("fails", 0)) + 1
				if state.fails >= 2:
					_lose()
					return
		else:
			_capture(peer)
	_share()


@rpc("authority", "call_local", "reliable")
func _struck(peer: int) -> void:
	ItemAudio.play_at(self, "draw_liquid", case.hunters[peer].global_position + Vector3.UP, 0.0, 16.0, 0.7)


func _capture(peer: int) -> void:
	if over or state.held.has(peer) or not case.hunters.has(peer):
		return
	state.count += 1
	_vanish()
	_seen_wait = 60.0
	if state.count >= (2 if solo() else 3) or not solo() and not (state.held as Dictionary).is_empty():
		_lose()
		return
	var car := _rng.randi() % 4
	state.held[peer] = {"car": car, "left": CAPTIVE_TIME, "done": 0, "wrong": 0, "seed": _rng.randi(), "forks": 1 if solo() else 3, "clue": Texts.CLUES[_rng.randi() % Texts.CLUES.size()] if solo() else ""}
	if world.is_seated(peer):
		world.seat_all(_without(peer))
	var pose := body_car(car)
	world.put_person(peer, pose * Vector3(-0.39, 0.35, 0.1), pose.basis.get_euler().y)
	_share()


func _without(peer: int) -> Array[int]:
	var now: Array[int] = []
	for id: int in world.seats.peers:
		now.append(0 if id == peer else id)
	return now


func body_car(index: int) -> Transform3D:
	return map.valter_car() if index == 3 else map.car_pose(index)


## Acordou, sozinho ou pela mão do outro.
func _wake(peer: int, rescued: bool) -> void:
	if not state.held.has(peer):
		return
	var pose := body_car(state.held[peer].car)
	state.held.erase(peer)
	state.health[peer] = 100 if rescued else 60
	if solo():
		state.salt = maxi(0, int(state.salt) - 1)
	world.put_person(peer, pose * Vector3(-1.7, 0.3, 0.2), pose.basis.get_euler().y)
	_share()


func _lose() -> void:
	if over:
		return
	over = true
	_share()
	run.campaign.set_supply("cartuchos", int(state.ammo[0]) + int(state.ammo[3]))
	run.campaign.lose_night()


func _finish() -> void:
	run.campaign.win_night(case.ending())


# --- gestos ---

## id -> [onde, gesto, raio]. Igual nos dois, tirado só de `state`.
func marks(viewer := 0) -> Dictionary:
	viewer = _me if viewer == 0 else viewer
	var out := {}
	if over:
		return out
	if not state.has.has("salt"):
		out["salt"] = [map.at("store", -2.6, 1.12, -1.0), "take", 0.5]
	if not state.hammer:
		out["hammer"] = [map.at("manor", -5.9, 1.0, 2.6) if state.house else map.at("genesio", 4.66, 0.8, 1.6), "take", 0.5]
	for id: String in OBJECTS:
		if not state.has.has(id):
			out[id] = [thing_at(id), "take", 0.5]
	if state.help.get("sales", false) and not state.healed:
		out["bandage"] = [map.at("clinic", -2.0, 0.95, -3.1), "heal", 0.5]
	if int(state.salt) > 0:
		for door: String in DOORS:
			if not state.doors.has(door):
				out["door:" + door] = [map.at("manor", DOORS[door][0], 0.3, DOORS[door][1]), "salt", 0.6]
	if state.hammer:
		for id: String in Map.WALLS:
			if not id in state.broken and not (state.hits.get(id, 0) >= need() and not WALL_AT.has(id)):
				var wall: Array = Map.WALLS[id]
				out["wall:" + id] = [map.at("manor", wall[0], wall[1], wall[2]), "hit", 0.8]
	if state.house and (state.broken as Array).is_empty() and not state.bound and her.on and room_of(her.at) in ["corridor", "hall"] and her.at.distance_to(map.at("manor", CIRCLE[0], 0.0, CIRCLE[1])) < 6.5:
		out["circle"] = [map.at("manor", CIRCLE[0], 0.1, CIRCLE[1]), "circle", 0.9]
	for peer: int in state.held:
		if peer != viewer and state.held.size() < case.peer_ids.size():
			out["rescue:%d" % peer] = [body_car(state.held[peer].car) * Vector3(-0.8, 0.95, 0.15), "rescue", 0.7]
	return out


func thing_at(id: String) -> Vector3:
	if state.house:
		return map.at("manor", SPARES[id][0], SPARES[id][1], SPARES[id][2])
	if id == "thimble":
		return map.spot(Map.LAIRS[case.lair][1], 1.02) + Vector3(0.1, 0, 0)
	var place: Array = (RIBBONS[state.ribbon] if id == "ribbon" else DOLLS[state.doll])
	return map.spot(Map.STONES[0], 0.1) + Vector3(0.3, 0, 0.5) if place[0] == "chapel" else map.at(place[0], place[1], place[2], place[3])


func need() -> int:
	var known: bool = state.help.get("genesio", false)
	return (2 if known else 5) if solo() else (3 if known else 8)


func target(origin: Vector3, direction: Vector3) -> Dictionary:
	if not _free(_me) or over:
		return {}
	# Pôr a coisa nas mãos dela, dentro do quarto.
	if can_give(_me) != "":
		if case.inv.sees(origin, direction, her.at + Vector3.UP * 1.2, 4.2, 1.0):
			return {"do": "give", "id": can_give(_me)}
	var best := ""
	var side := INF
	var all := marks()
	for id: String in all:
		var at: Vector3 = all[id][0]
		if case.inv.sees(origin, direction, at, 2.7, all[id][2]):
			var offset := at - origin
			var off := (offset - direction.dot(offset) * direction).length()
			if off < side:
				side = off
				best = id
	return {"do": all[best][1], "id": best} if best != "" else {}


## O próximo objeto, se a parede caiu e os dois estão no quarto.
func can_give(peer: int) -> String:
	if not state.house or (state.broken as Array).is_empty() or state.free or not her.on or not case.hunters.has(peer) or her.mode == "back":
		return ""
	if room_of(case.hunters[peer].global_position) != "sewing" or her.at.distance_to(case.hunters[peer].global_position) > 4.2:
		return ""
	for id: String in OBJECTS:
		if state.has.has(id) and not id in state.given and (id != "thimble" or state.given.size() == 2):
			return id
	return ""


func need_time(what: String) -> float:
	return HOLDS.get(what, 0.0)


func act_on(what: String, id: String) -> bool:
	if not HOLDS.has(what):
		return false
	_want.rpc_id(1, what, id)
	return true


func _sender() -> int:
	var id := multiplayer.get_remote_sender_id()
	return id if id != 0 else 1


@rpc("any_peer", "call_local", "reliable")
func _want(what: String, id: String) -> void:
	if not _host or over:
		return
	var peer := _sender()
	if not case.hunters.has(peer) or not _free(peer):
		return
	var here: Vector3 = case.hunters[peer].global_position
	if what == "give":
		if can_give(peer) == id:
			_give(id)
		return
	var all := marks(peer)
	if not all.has(id) or all[id][1] != what or (all[id][0] as Vector3).distance_to(here) > 4.4:
		return
	match what:
		"take":
			if id == "hammer":
				state.hammer = true
			elif id == "salt":
				state.has["salt"] = true
				state.salt = int(state.salt) + int(state.floor)
			else:
				state.has[id] = true
				if id == "thimble" and act == 1:
					_second()
				if state.names.size() < 2 and id != "thimble":
					# Nos dois objetos está bordado de quem eram.
					var which := "older" if id == "ribbon" else "younger"
					if not which in state.names:
						state.names.append(which)
		"heal":
			state.healed = true
			state.health[peer] = 100
		"salt":
			state.salt = int(state.salt) - 1
			state.doors[id.trim_prefix("door:")] = SALT_TIME
		"hit":
			_hit(id.trim_prefix("wall:"))
		"circle":
			_bind()
		"rescue":
			_wake(int(id.trim_prefix("rescue:")), true)
	_share()


func _hit(id: String) -> void:
	state.hits[id] = int(state.hits.get(id, 0)) + 1
	_thud.rpc(id)
	if int(state.hits[id]) >= need() and WALL_AT.has(id):
		state.broken.append(id)
	# Cada golpe se ouve da curva.
	if act == 2 and not her.on:
		_seen_wait = minf(_seen_wait, 3.0)


@rpc("authority", "call_local", "reliable")
func _thud(id: String) -> void:
	var wall: Array = Map.WALLS[id]
	var clip := Audio.clip("res://assets/audio/knock.ogg")
	if clip != null:
		var sound := Audio.spatial(self, clip, 4.0, 40.0, map.at("manor", wall[0], wall[1], wall[2]), &"SFX")
		sound.pitch_scale = 0.6
		sound.finished.connect(sound.queue_free)
		sound.play()


func _give(id: String) -> void:
	state.given.append(id)
	ride._say(Texts.GIVE[id][0], 0)
	her.mode = "back"
	_still_left = 3.4
	_prey = _nearest(her.at)
	if state.given.size() >= 3:
		state.free = true
		her.mode = "sit"
		over = true
		_ending = 14.0
	elif Texts.GIVE[id][1] != "":
		get_tree().create_timer(3.0).timeout.connect(func() -> void: ride._say(Texts.GIVE[id][1], 0))
		_touch_wait = 3.6
	_share()


## O círculo fecha com a parede de pé.
func _bind() -> void:
	state.bound = true
	her.mode = "bound"
	her.at = map.at("manor", CIRCLE[0], 0.0, -1.55)
	her.yaw = map.turn("manor")
	over = true
	_ending = 14.0
	ride._say(Texts.BOUND, 0)
	get_tree().create_timer(8.0).timeout.connect(func() -> void:
		if is_inside_tree():
			ride._say(Texts.BOUND_AFTER, 0))
	_share()


# --- nomes e armas ---

## Dizer um nome: [N] o da mais velha, [K] o da mais nova. Sem saber, só sai o da placa do quarto.
func call_name(which: String) -> void:
	_called.rpc_id(1, which)


@rpc("any_peer", "call_local", "reliable")
func _called(which: String) -> void:
	if not _host or over or not which in ["older", "younger"]:
		return
	var peer := _sender()
	if not _free(peer):
		return
	var good: bool = which in state.names
	if not good and not case.inv.found.has("staged_room"):
		return
	var key := "%s%d" % [which, act]
	if good and state.said.has(key):
		return
	var near: bool = her.on and her.at.distance_to(case.hunters[peer].global_position) < 16.0
	var riding: bool = ride.phase in [Ride.Phase.WARN, Ride.Phase.TALK, Ride.Phase.STALL, Ride.Phase.DRAG, Ride.Phase.THROWN, Ride.Phase.WHEEL]
	if not near and not riding:
		return
	if good:
		state.said[key] = true
	_shout.rpc(peer, name_of(which) if good else "Sofia")
	if riding:
		ride.named(good)
	elif good:
		her.mode = "still"
		_still_left = NAME_TIME
	else:
		ride._say(Texts.WRONG, 0)
		her.mode = "hunt"
		_still_left = 0.0
		_hunt_left = maxf(_hunt_left, 14.0)
	_share()


func name_of(which: String) -> String:
	return case.pair[0] + case.pair[1] if which == "older" else case.pair[2] + case.pair[3]


@rpc("authority", "call_local", "reliable")
func _shout(_peer: int, word: String) -> void:
	case._show_notice("“%s.”" % word)
	case.notice_time = 2.5


func attack(id: int, slot: int, aim: Vector3) -> void:
	if not _free(id) or over or world.is_seated(id):
		return
	var reach := 0.0
	if slot == SHOTGUN:
		if int(state.ammo[0]) <= 0:
			return
		state.ammo[0] = int(state.ammo[0]) - 1
		case.cooldown[id] = 0.95
		reach = 14.0
	elif slot == IRON:
		case.cooldown[id] = 0.8
		reach = 2.6
	else:
		return
	case._play_attack.rpc(id, slot)
	var way: Vector3 = (her.at - case.hunters[id].global_position) * Vector3(1, 0, 1)
	if her.on and her.mode in ["walk", "hunt", "back"] and way.length() < reach and Vector3(aim.x, 0, aim.z).angle_to(way) < 0.3:
		her.mode = "back"
		_prey = id
		_still_left = 3.5 if slot == SHOTGUN else 2.2
		_touch_wait = _still_left
		case._spirit_hit.rpc(her.at + Vector3.UP * 1.2, id)
	_share()


func reload(id: int) -> void:
	if case.cooldown[id] <= 0.0 and case.ShotgunAmmo.chamber_shells(state.ammo, 3):
		case.cooldown[id] = case.ShotgunAmmo.RELOAD_SECONDS
		case._play_reload.rpc(id)
		_share()


func threat() -> Vector3:
	return her.at if her.on else Vector3(0, -500, 0)


# --- a estrada dela, no computador de quem foi pego ---

func dreaming() -> bool:
	return _dream != null


func _dream_step(delta: float) -> void:
	var mine: Dictionary = state.held.get(_me, {})
	if mine.is_empty():
		if _dream != null:
			_dream.queue_free()
			_dream = null
			case.local_hunter.set_captive(&"")
			case.hud.show()
			world._take_camera()
		return
	if _dream == null:
		_dream = Dream.new()
		add_child(_dream)
		_dream.build(mine.seed, mine.forks, mine.clue)
		_dream.turned.connect(func(right: bool) -> void: _turned.rpc_id(1, right == _dream.right_way()))
		case.local_hunter.set_captive(&"caged")
		_dream.take_over()
	_dream.advance(delta)


@rpc("any_peer", "call_local", "reliable")
func _turned(good: bool) -> void:
	var peer := _sender()
	if not _host or over or not state.held.has(peer):
		return
	var one: Dictionary = state.held[peer]
	if good:
		one.done += 1
	else:
		one.wrong += 1
		if solo():
			# Sozinho a estrada sempre devolve: errar custa tempo e fôlego.
			one.done += 1 if one.wrong >= 2 else 0
		else:
			one.left -= WRONG_COST
		_dream_line.rpc(peer, Texts.DREAM[(one.wrong - 1) % 2])
	_dream_result.rpc(peer, one.done, clampf(one.wrong / 4.0, 0.0, 1.0))
	if one.done >= one.forks:
		_wake(peer, false)
	_share()


@rpc("authority", "call_local", "reliable")
func _dream_line(peer: int, line: String) -> void:
	if peer == _me:
		ride.ui.say(line)


@rpc("authority", "call_local", "reliable")
func _dream_result(peer: int, done: int, level: float) -> void:
	if peer == _me and _dream != null:
		_dream.result(done, level)


func _unhandled_input(event: InputEvent) -> void:
	if _stopped or run.scene != null or run.menu.visible:
		return
	if _dream != null:
		if event.is_action_pressed("ride_left") or event.is_action_pressed("car_left"):
			_dream.choose(-1)
		elif event.is_action_pressed("ride_right") or event.is_action_pressed("car_right"):
			_dream.choose(1)


# --- o que se vê, nos dois ---

func _build_things() -> void:
	for id: String in ["salt", "hammer", "ribbon", "doll", "thimble", "bandage"]:
		var holder := Node3D.new()
		add_child(holder)
		var b := Builder.new(holder)
		b.reach = 60.0
		match id:
			"salt":
				b.tube(0.16, 0.3, Vector3(0, 0.02, 0), "white", false, Vector3.ZERO, 0.1)
			"hammer":
				b.tube(0.02, 0.9, Vector3(0, 0, 0), "wood", false, Vector3(0, 0, 0.16))
				b.box(Vector3(0.14, 0.14, 0.3), Vector3(-0.07, 0.45, 0), "metal", false)
			"ribbon":
				for side: float in [-1.0, 1.0]:
					b.box(Vector3(0.11, 0.05, 0.02), Vector3(side * 0.06, 0.02, 0), "paint_red", false, Vector3(0, 0, side * 0.5))
			"doll":
				b.tube(0.05, 0.16, Vector3(0, 0.06, 0), "paint_blue", false, Vector3.ZERO, 0.03)
				b.rock(Vector3(0.08, 0.09, 0.08), Vector3(0, 0.18, 0), 2, "paper", false)
			"thimble":
				b.tube(0.03, 0.05, Vector3.ZERO, "chrome", false, Vector3.ZERO, 0.022)
			"bandage":
				b.box(Vector3(0.24, 0.1, 0.18), Vector3(0, 0.02, 0), "white", false)
				b.box(Vector3(0.1, 0.02, 0.03), Vector3(0, 0.08, 0), "paint_red", false)
		b.finish()
		_things[id] = holder
	for door: String in DOORS:
		var b := Builder.new(self, Transform3D(Basis(Vector3.UP, map.turn("manor") + (PI * 0.5 if door in ["dining", "stairs"] else 0.0)), map.at("manor", DOORS[door][0], 0.03, DOORS[door][1])))
		b.box(Vector3(1.1, 0.03, 0.12), Vector3.ZERO, "white", false)
		_salt[door] = b.finish()
	var ring := Builder.new(self, Transform3D(Basis.IDENTITY, map.at("manor", CIRCLE[0], 0.03, CIRCLE[1])))
	for i in range(20):
		ring.box(Vector3(0.2, 0.03, 0.08), Vector3(cos(i * TAU / 20.0), 0, sin(i * TAU / 20.0)) * 0.62, "white", false, Vector3(0, -i * TAU / 20.0 + PI * 0.5, 0))
	_circle = ring.finish()
	_augusto = Folk.figure("celso")
	add_child(_augusto)
	var bed := map.at("mill", 9.9, 0.66, -4.1)
	_augusto.global_transform = Transform3D(Basis(Vector3.UP, map.turn("mill") + PI) * Basis(Vector3.RIGHT, PI * 0.5), bed)
	var mast := Builder.new(self, Transform3D(Basis.IDENTITY, map.spot(Vector2(23.5, 8))))
	mast.tube(0.1, 9.0, Vector3(0, 4.4, 0), "wood_dark", true)
	_flood = mast.lamp(Vector3(0, 8.8, 0), Color("#dfe6ee"), 7.0, 38.0)
	mast.finish()
	_engine = Audio.spatial(self, Audio.loop(Audio.clip("res://assets/audio/menu_engine.ogg")), -2.0, 60.0, Vector3.ZERO, &"SFX")


func _draw(delta: float) -> void:
	var shown: bool = her.on
	_shown_at = her.at if _host or _shown_at.distance_to(her.at) > 4.0 else _shown_at.lerp(her.at, minf(1.0, delta * 9.0))
	for i in range(2):
		_bodies[i].visible = shown and i == int(her.form)
		_bodies[i].global_position = _shown_at - Vector3(0, 0.62 if her.mode == "sit" else 0.0, 0)
		_bodies[i].rotation.y = her.yaw
	var all := marks()
	for id: String in _things:
		(_things[id] as Node3D).visible = all.has(id)
		if all.has(id):
			(_things[id] as Node3D).global_position = all[id][0]
	for door: String in _salt:
		(_salt[door] as Node3D).visible = state.doors.has(door)
	_circle.visible = state.bound
	_augusto.visible = state.augusto
	_flood.visible = state.get("help", {}).get("queiroz", false)
	# O carro do preso fica de motor ligado: é pelo som que o parceiro o acha.
	var running: bool = not (state.held as Dictionary).is_empty()
	if running:
		_engine.global_position = body_car((state.held.values()[0] as Dictionary).car).origin + Vector3.UP
	if running != _engine.playing:
		if running:
			_engine.play()
		else:
			_engine.stop()
	if not _said_wall and not state.house and not (state.hits as Dictionary).is_empty() and room_of(case.local_hunter.global_position) == "corridor":
		_said_wall = true
		case._show_notice("“%s”" % Texts.AT_WALL)


func tag() -> String:
	var parts := PackedStringArray()
	if int(state.salt) > 0:
		parts.append("sal %d" % state.salt)
	if case.item_in_hand() == "shotgun":
		parts.append("%d / %d" % [state.ammo[0], state.ammo[3]])
	return " · ".join(parts)


# --- rede ---

func _share() -> void:
	_share_wait = 0.5
	if _host:
		for peer: int in case.peer_ids:
			if peer != _me and peer in multiplayer.get_peers():
				_apply.rpc_id(peer, state)
		_apply(state)


@rpc("authority", "call_remote", "reliable")
func _apply(now: Dictionary) -> void:
	state = now
	act = state.act
	if not _host:
		over = state.free or state.bound
	for id: String in map.plugs:
		if map.plugs[id][1].visible != (id in state.broken):
			map.open_wall(id, id in state.broken)
	for peer: int in case.hunters:
		if case.supplies.has(peer):
			case.supplies[peer] = state.ammo
		if peer != _me:
			var hunter: Node3D = case.hunters[peer]
			if state.held.has(peer) != (hunter.captive == &"caged"):
				hunter.set_captive(&"caged" if state.held.has(peer) else &"")
	if state.house:
		ride.idle = true


@rpc("authority", "call_remote", "unreliable_ordered")
func _pose(now: Dictionary) -> void:
	her = now


@rpc("any_peer", "call_remote", "reliable")
func _ask() -> void:
	if _host:
		_apply.rpc_id(_sender(), state)
		ride._share()


func part(peer: int) -> void:
	state.held.erase(peer)
	state.health.erase(peer)
	_share()


func stop() -> void:
	if _stopped:
		return
	_stopped = true
	world.ride = null
	world.blocks = null
	world.car.haunt_engine(false)
	world.car.haunt_lights(false)
	map.set_mill(false)
	map.valter_car_node.visible = true
	for shape: Node in map.valter_car_node.find_children("*", "CollisionShape3D", true, false):
		(shape as CollisionShape3D).disabled = false
	for id: String in map.plugs:
		map.open_wall(id, false)
	for where: int in ride.lady._sitting:
		# Os corpos sentados moram no carro, e não na noite.
		(ride.lady._sitting[where] as Node3D).queue_free()
	if ride.lady._mouth != null:
		ride.lady._mouth.queue_free()
	for peer: int in case.hunters:
		if case.hunters[peer].captive == &"caged":
			case.hunters[peer].set_captive(&"")
	if _dream != null:
		case.hud.show()
		world._take_camera()
	if _host and not over:
		run.campaign.set_supply("cartuchos", int(state.ammo[0]) + int(state.ammo[3]))
	hide()
	set_process(false)
