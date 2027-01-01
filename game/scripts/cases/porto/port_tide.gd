## A noite em duas margens: a maré cobre a rua baixa, e cada caçador fica de um lado. Passa-se
## pela passarela, aberta do lado do porto, ou pela balsa de cabo, uma pessoa por vez. Quem cai
## no canal volta à última terra seca. Também solta quem foi capturado na outra margem. O
## anfitrião decide; cada computador move só o próprio caçador.
extends Node3D

const Map := preload("res://scripts/cases/porto/port_map.gd")
const Captivity := preload("res://scripts/cases/porto/port_captivity.gd")
const Hunter := preload("res://scripts/hunter.gd")
const Stage := preload("res://scripts/ai/stage_props.gd")
const World := preload("res://scripts/world/world_data.gd")

enum Bank { SQUARE, PORT }

const CROSSING := 20.0
## Puxar a balsa vazia de volta é mais leve.
const FETCH := 9.0
const REACH := 2.6
## Água acima dos pés que já leva a pessoa.
const DEEP := 0.9
const RESCUE := 3.4

signal gate_opened(peer: int)
signal washed(peer: int)

var case: Node3D
var map: Map
var captivity := Captivity.new()
## Igual nos dois: onde a balsa está (0 praça, 1 porto), quem vai nela e se o portão abriu.
var share := 0.0
var goal := 0.0
var rider := 0
var gate := false
## Presos, nos dois computadores: peer -> lugar.
var held: Dictionary = {}
var _dry := Vector3.INF
var _rescuing := false
var _party: Array[Dictionary] = []


func start(first_side: int) -> void:
	map.raft_at(share, true)
	var stage := Stage.new()
	stage.lair = cell()
	stage.memory_start = cell()
	captivity.stage = stage
	captivity.entered.connect(func(peer: int) -> void: _caught.rpc(peer, cell()))
	captivity.freed.connect(func(peer: int, _rescued: bool) -> void: _freed.rpc(peer))
	if not multiplayer.is_server():
		_ask_state.rpc_id(1)
		return
	captivity.begin(case.peer_ids.size() < 2)
	for i in range(case.peer_ids.size()):
		_place.rpc(case.peer_ids[i], first_side if i == 0 else 1 - first_side)
	_open.rpc(case.inv.found.has("help_irene"), 0)


func stop() -> void:
	if _mine().captive == &"bound":
		_mine().set_captive(&"")
	_mine().burden = false
	map.open_gate(true)
	map.raft_at(0.0)


func _mine() -> Hunter:
	return case.local_hunter


func _me() -> int:
	return multiplayer.get_unique_id()


## Onde o preso acorda: na sala do fundo do covil, ao lado das cadeiras.
func cell() -> Vector3:
	return map.at(case.lair, 2.6, 0.05, -(map.places[case.lair].size as Vector3).z * 0.5 + 4.5)


func bank_of(at: Vector3) -> int:
	return Bank.PORT if at.x - map.global_position.x > map.channel(at.z - map.global_position.z) else Bank.SQUARE


func shore(bank: int) -> Vector3:
	return map.spot(map.channel(50.0) + (17.0 if bank == Bank.PORT else -17.0), 50.0, 0.05)


@rpc("authority", "call_local", "reliable")
func _place(peer: int, bank: int) -> void:
	if peer == _me():
		_mine().global_position = map.spot(-50, 2, 0.05) if bank == Bank.SQUARE else map.spot(62, 2, 0.05)
		_mine().velocity = Vector3.ZERO
		_dry = _mine().global_position


@rpc("any_peer", "call_remote", "reliable")
func _ask_state() -> void:
	if multiplayer.is_server():
		_state.rpc_id(multiplayer.get_remote_sender_id(), share, goal, rider, gate, held)


@rpc("authority", "call_remote", "reliable")
func _state(now: float, wanted: float, who: int, open: bool, caught: Dictionary) -> void:
	share = now
	goal = wanted
	rider = who
	gate = open
	held = caught
	map.open_gate(gate)


# --- portão ---

@rpc("any_peer", "call_local", "reliable")
func _ask_gate() -> void:
	var peer: int = case._asker()
	if multiplayer.is_server() and not gate and _near(peer, map.gate_handle(), 3.2) and bank_of(case.hunters[peer].global_position) == Bank.PORT:
		_open.rpc(true, peer)


@rpc("authority", "call_local", "reliable")
func _open(open: bool, peer: int) -> void:
	gate = open
	map.open_gate(open)
	if open and peer != 0:
		case.ItemAudio.play_at(case, "creak", map.gate_handle(), 4.0, 60.0, 0.6)
		gate_opened.emit(peer)


# --- balsa ---

func _near(peer: int, at: Vector3, reach: float) -> bool:
	return case.hunters.has(peer) and (case.hunters[peer] as Node3D).global_position.distance_to(at) < reach


@rpc("any_peer", "call_local", "reliable")
func _ask_raft() -> void:
	var peer: int = case._asker()
	if not multiplayer.is_server() or rider != 0 or share != goal or not case.hunters.has(peer) or held.has(peer):
		return
	var bank := bank_of(case.hunters[peer].global_position)
	if not _near(peer, shore(bank), 4.5):
		return
	# Se ela está do outro lado, vem vazia; senão, leva quem puxou.
	var here := roundi(share) == bank
	_sail.rpc(peer if here else 0, 1.0 - share)


@rpc("authority", "call_local", "reliable")
func _sail(who: int, to: float) -> void:
	rider = who
	goal = to
	if who == _me():
		_mine().burden = true


## Um desembarca; se ele saiu da sala no meio, a balsa fica livre.
func _land() -> void:
	if rider == _me():
		_mine().burden = false
		_mine().global_position = shore(roundi(goal))
		_mine().velocity = Vector3.ZERO
		_dry = _mine().global_position
	rider = 0


# --- captura ---

func capture(peer: int) -> void:
	_party = _count()
	for one in _party:
		if one.id == peer and one.free:
			captivity.take(one, _party)


func _count() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for peer: int in case.peer_ids:
		out.append({"id": peer, "at": case.hunters[peer].global_position, "free": not captivity.held.has(peer), "held": captivity.held.has(peer), "hidden": -1, "health": 100})
	return out


@rpc("authority", "call_local", "reliable")
func _caught(peer: int, at: Vector3) -> void:
	held[peer] = at
	if rider == peer:
		rider = 0
	if peer == _me():
		_mine().burden = false
		_mine().global_position = at
		_mine().velocity = Vector3.ZERO
		_mine().set_captive(&"bound")
		_dry = at


@rpc("authority", "call_local", "reliable")
func _freed(peer: int) -> void:
	held.erase(peer)
	if peer == _me():
		_mine().set_captive(&"")


@rpc("any_peer", "call_local", "reliable")
func _ask_rescue(on: bool) -> void:
	if not multiplayer.is_server():
		return
	var peer: int = case._asker()
	if case.hunters.has(peer) and not captivity.held.has(peer):
		captivity.hold({"id": peer, "at": case.hunters[peer].global_position, "free": true}, on)


# --- o que o [E] oferece ---

func target(origin: Vector3, direction: Vector3) -> Dictionary:
	if held.has(_me()) or rider == _me():
		return {}
	for peer: int in held:
		# Tão perto quanto a B4 pede para o resgate valer.
		if _mine().global_position.distance_to(held[peer]) < Captivity.RESCUE_REACH - 0.1 and case.inv.sees(origin, direction, held[peer] + Vector3.UP * 1.1, 2.4, 0.8):
			return {"do": "rescue", "id": str(peer)}
	var here := _mine().global_position
	if not gate and bank_of(here) == Bank.PORT and case.inv.sees(origin, direction, map.gate_handle(), REACH, 0.9):
		return {"do": "gate", "id": ""}
	if rider == 0 and share == goal:
		var bank := bank_of(here)
		var post := shore(bank) + Vector3(-2.0 if bank == Bank.PORT else 2.0, 1.2, 0)
		if case.inv.sees(origin, direction, post, 3.4, 0.9):
			return {"do": "raft", "id": ""}
	return {}


func need(what: String) -> float:
	return {"gate": 1.5, "raft": 0.8, "rescue": RESCUE}.get(what, 0.0)


func act(what: String) -> bool:
	match what:
		"gate": _ask_gate.rpc_id(1)
		"raft": _ask_raft.rpc_id(1)
		"rescue": pass
		_: return false
	return true


# --- quadro a quadro ---

func _physics_process(delta: float) -> void:
	if share != goal:
		share = move_toward(share, goal, delta / (CROSSING if rider != 0 else FETCH))
		map.raft_at(share, true)
		if rider == _me():
			_mine().global_position = map.raft.global_position
			_mine().velocity = Vector3.ZERO
		if share == goal:
			_land()
	_stay_dry()
	var on: bool = case._hold.get("do", "") == "rescue"
	if on != _rescuing:
		_rescuing = on
		_ask_rescue.rpc_id(1, on)
	if multiplayer.is_server() and not captivity.held.is_empty():
		captivity.tick(delta, _count())


## A corrente não mata: devolve à margem de onde se veio.
func _stay_dry() -> void:
	var hunter := _mine()
	if rider == _me() or hunter.captive != &"" or case._seated():
		return
	var at := hunter.global_position
	if World.water_level_at(at.x, at.z) - at.y > DEEP:
		if _dry.is_finite():
			hunter.global_position = _dry
			hunter.velocity = Vector3.ZERO
			case.ItemAudio.play_at(case, "draw_liquid", _dry, 2.0, 20.0, 0.6)
			washed.emit(_me())
	elif hunter.is_on_floor() and at.y > World.water_level_at(at.x, at.z) + 0.05:
		# Dois passos para dentro, para não voltar já na beira.
		if not _dry.is_finite() or _dry.distance_to(at) > 2.0:
			_dry = at
