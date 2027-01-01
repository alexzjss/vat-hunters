## A noite em duas margens: a maré cobre a rua baixa, e cada caçador fica de um lado. Passa-se
## pela passarela, aberta do lado do porto, ou pela balsa de cabo, uma pessoa por vez. Quem cai
## no canal volta à última terra seca. Quem prende e solta é a noite (port_night.gd). O
## anfitrião decide; cada computador move só o próprio caçador.
extends Node3D

const Map := preload("res://scripts/cases/porto/port_map.gd")
const Hunter := preload("res://scripts/hunter.gd")
const World := preload("res://scripts/world/world_data.gd")

enum Bank { SQUARE, PORT }

const CROSSING := 20.0
## Puxar a balsa vazia de volta é mais leve.
const FETCH := 9.0
const REACH := 2.6
## Água acima dos pés que já leva a pessoa.
const DEEP := 0.9

signal gate_opened(peer: int)
signal washed(peer: int)

var case: Node3D
var map: Map
var night: Node3D
## Igual nos dois: onde a balsa está (0 praça, 1 porto), quem vai nela e se o portão abriu.
var share := 0.0
var goal := 0.0
var rider := 0
var gate := false
var _dry := Vector3.INF


func start(first_side: int) -> void:
	map.raft_at(share, true)
	if not multiplayer.is_server():
		_ask_state.rpc_id(1)
		return
	for i in range(case.peer_ids.size()):
		_place.rpc(case.peer_ids[i], first_side if i == 0 else 1 - first_side)
	_open.rpc(case.inv.found.has("help_irene"), 0)


func stop() -> void:
	_mine().burden = false
	map.open_gate(true)
	map.raft_at(0.0)


func _mine() -> Hunter:
	return case.local_hunter


func _me() -> int:
	return multiplayer.get_unique_id()


func _held(peer: int) -> bool:
	return night != null and night.is_held(peer)


## A noite pôs a pessoa em outro lugar: é dali que se volta da água.
func dry_at(at: Vector3) -> void:
	_dry = at


## Quem foi pego no meio da travessia larga a balsa.
func let_go(peer: int) -> void:
	if rider == peer:
		rider = 0
		if peer == _me():
			_mine().burden = false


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
		_state.rpc_id(multiplayer.get_remote_sender_id(), share, goal, rider, gate)


@rpc("authority", "call_remote", "reliable")
func _state(now: float, wanted: float, who: int, open: bool) -> void:
	share = now
	goal = wanted
	rider = who
	gate = open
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
	if not multiplayer.is_server() or rider != 0 or share != goal or not case.hunters.has(peer) or _held(peer):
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


# --- o que o [E] oferece ---

func target(origin: Vector3, direction: Vector3) -> Dictionary:
	if _held(_me()) or rider == _me():
		return {}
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
	return {"gate": 1.5, "raft": 0.8}.get(what, 0.0)


func act(what: String) -> bool:
	match what:
		"gate": _ask_gate.rpc_id(1)
		"raft": _ask_raft.rpc_id(1)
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
