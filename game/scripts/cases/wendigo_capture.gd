## Caça do Wendigo: espera a dupla se separar, avisa de cima, dá o bote, arrasta
## até a despensa e cuida da gaiola, do resgate e da fuga sozinho. Filho do caso;
## só o anfitrião decide, os pares recebem o estado por RPC.
extends Node3D

const Hunter := preload("res://scripts/hunter.gd")
const WendigoMap := preload("res://scripts/cases/wendigo_map.gd")
const WendigoAI := preload("res://scripts/creatures/wendigo_ai.gd")
const SpiritTracks := preload("res://scripts/spirit_tracks.gd")
const ItemFx := preload("res://scripts/item_fx.gd")
const Audio := preload("res://scripts/case_audio.gd")

enum Phase { IDLE, WARN, LEAP, DRAG, PATROL, CHASE }

## Isolado: parceiro a mais disto (ou fora de combate) por ISOLATED_SECONDS.
const ISOLATED_DISTANCE := 16.0
const ISOLATED_SECONDS := 6.0
## Sozinho, sempre está isolado: basta ficar fora da luz do fogo.
const SOLO_SECONDS := 12.0
const FIRST_COOLDOWN := 20.0
const COOLDOWN := 75.0
const SOLO_COOLDOWN := 110.0
const CAR_SAFE := 9.0
const WARN_SECONDS := 3.2
const LEAP_SECONDS := 0.9
## A mira do bote trava neste tempo antes de cair: dá para sair de baixo.
const LEAP_LOCK := 0.35
const GRAB_REACH := 1.7
const DRAG_SPEED := 2.2
const DRAG_GAP := 0.7
## Alinha o tornozelo com a mão direita da criatura.
const DRAG_SIDE := 0.3
const REST_AFTER_CAGE := 14.0
const OPEN_SECONDS := 3.0
const FORCE_SECONDS := 6.0
const CAGE_AT := Vector3(-5.2, 0, -101.4)
const CAGE_EXIT := Vector3(-5.2, 0.05, -99.4)
## Ronda dentro da mina, por pontos ligados da malha.
const ROUNDS: Array[int] = [27, 25, 24, 22, 20, 21, 20, 22, 23, 22, 24, 25, 26, 25]
## Alcance da audição na fuga: correndo, andando, na ponta dos pés.
const HEAR_RUN := 16.0
const HEAR_WALK := 7.0
const HEAR_SNEAK := 2.0
const SEE_DARK := 6.0
const SEE_LAMP := 11.0
const CAUGHT_DAMAGE := 25
const STARE_SECONDS := 1.2

var case: Node
var phase := Phase.IDLE
## Quem a criatura está caçando ou arrastando.
var target := 0
var clock := 0.0
var cooldown := FIRST_COOLDOWN
var forced_gates := [false, false]
var fugitive := 0
var force_progress := 0.0
## Quem está segurando [E] na gaiola.
var holds: Dictionary = {}
var open_progress := 0.0
var _isolated: Dictionary = {}
var _from := Vector3.ZERO
var _land := Vector3.ZERO
var _path := PackedVector3Array()
var _trail: Array[Vector3] = []
var _round := 0
var _lost := 0.0
var _noise: Dictionary = {}
var _last_seen: Dictionary = {}
var _was_holding := false
var _shout_wait: Dictionary = {}
var _stare := 0.0
var _sync_wait := 0.0
var _goal: Dictionary = {}
var _step_from := Vector3.ZERO
var _foot := 1
var _furrow_from: Dictionary = {}
var claws: SpiritTracks
var furrows: SpiritTracks
var _creak: AudioStreamPlayer3D
var _fade: ColorRect
var _cage_was_used := false
var _door_time := 0.0


func _ready() -> void:
	claws = SpiritTracks.new()
	claws.use_snow(&"claw")
	add_child(claws)
	furrows = SpiritTracks.new()
	furrows.use_snow(&"furrow")
	add_child(furrows)
	_creak = Audio.spatial(self, Audio.clip("res://assets/audio/creak.ogg"), 4.0, 40.0, Vector3.ZERO, &"SFX", 3.0, 6.0)
	var layer := CanvasLayer.new()
	layer.layer = 40
	add_child(layer)
	_fade = ColorRect.new()
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.color = Color(0, 0, 0, 0)
	layer.add_child(_fade)


# --- consultas ---

## A caça está no comando da criatura (o cérebro comum fica parado).
func driving() -> bool:
	return phase != Phase.IDLE


func hunter(id: int) -> Hunter:
	return case.hunters[id]


func captive_of(mode: StringName) -> int:
	for id: int in case.peer_ids:
		if hunter(id).captive == mode:
			return id
	return 0


func is_free(id: int) -> bool:
	return case.health[id] > 0 and hunter(id).captive == &""


func gate_forced(number: int) -> bool:
	return forced_gates[number - 1]


func pose() -> StringName:
	match phase:
		Phase.WARN: return &"warn"
		Phase.LEAP: return &"leap"
		Phase.DRAG: return &"drag"
	return &""


func _cage_reach(id: int) -> bool:
	var at := hunter(id).position
	return Vector2(at.x - CAGE_AT.x, at.z - CAGE_AT.z).length() < 2.8


# --- anfitrião ---

func server_step(delta: float, fires: Array[Dictionary]) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	for id: int in _shout_wait.keys():
		_shout_wait[id] = maxf(0.0, _shout_wait[id] - delta)
	_measure(delta)
	match phase:
		Phase.IDLE:
			_watch(delta, fires)
			_stared(delta)
		Phase.WARN: _warn(delta, fires)
		Phase.LEAP: _leap(delta, fires)
		Phase.DRAG: _drag(delta)
		Phase.PATROL: _patrol(delta)
		Phase.CHASE: _chase(delta)
	_update_cage(delta)
	_tracks()
	_sync_wait += delta
	if _sync_wait >= 0.06:
		_sync_wait = 0.0
		for id: int in case.peer_ids:
			if hunter(id).captive != &"":
				_move.rpc(id, hunter(id).position)
		if captive_of(&"caged") != 0:
			_bars.rpc(force_progress, open_progress)


## Velocidade de cada caçador, medida das poses (serve de audição).
func _measure(delta: float) -> void:
	for id: int in case.peer_ids:
		var at := hunter(id).position
		var moved: float = Vector2(at.x - _last_seen.get(id, at).x, at.z - _last_seen.get(id, at).z).length()
		_last_seen[id] = at
		_noise[id] = lerpf(_noise.get(id, 0.0), minf(moved / maxf(delta, 0.0001), 8.0), 1.0 - exp(-6.0 * delta))


func _isolated_now(id: int, fires: Array[Dictionary]) -> bool:
	var at := hunter(id).position
	var trunk: Vector3 = case.trunk_point()
	if Vector2(at.x - trunk.x, at.z - trunk.z).length() < CAR_SAFE:
		return false
	# Só na mata, da primeira porteira em diante (mina inclusa): o acampamento não.
	if at.z > WendigoMap.GATE_Z[0]:
		return false
	if fires.any(func(fire: Dictionary) -> bool: return at.distance_to(fire.at) < fire.radius):
		return false
	# Sob um telhado não há de onde saltar.
	for data: Dictionary in WendigoMap.BUILDINGS:
		var size: Vector2 = data.size
		if absf(at.x - data.at.x) < size.x / 2.0 and absf(at.z - data.at.z) < size.y / 2.0:
			return false
	for other: int in case.peer_ids:
		if other != id and is_free(other) and hunter(other).position.distance_to(at) < ISOLATED_DISTANCE:
			return false
	return true


## Espera alguém se afastar. Nada antes de fechar a primeira etapa.
func _watch(delta: float, fires: Array[Dictionary]) -> void:
	var ai: WendigoAI = case.ai
	var ready: bool = case._aggression() >= 1 and (ai.state == WendigoAI.State.CANOPY or ai.state == WendigoAI.State.HUNT)
	var needed := SOLO_SECONDS if case._solo() else ISOLATED_SECONDS
	for id: int in case.peer_ids:
		if not ready or not is_free(id) or id == fugitive or not _isolated_now(id, fires):
			_isolated[id] = 0.0
			continue
		_isolated[id] = _isolated.get(id, 0.0) + delta
		if cooldown <= 0.0 and _isolated[id] >= needed and _near_enough(id):
			_begin_warn(id)
			return


func _near_enough(id: int) -> bool:
	var at := hunter(id).position
	# Na mina não há copas: ele só parte de perto.
	return at.z > WendigoMap.MINE_MOUTH_Z or case.creature.position.distance_to(at) < 14.0


func _begin_warn(id: int) -> void:
	phase = Phase.WARN
	target = id
	clock = WARN_SECONDS
	var at := hunter(id).position
	if at.z > WendigoMap.MINE_MOUTH_Z:
		var best := Vector3.ZERO
		var gap := INF
		for spot: Vector3 in WendigoMap.PERCHES:
			var distance := Vector2(spot.x - at.x, spot.z - at.z).length()
			if distance > 6.0 and distance < gap:
				best = spot
				gap = distance
		if gap < INF:
			case.creature.position = best
			case.ai.state = WendigoAI.State.CANOPY
			case.ai.perch = best
	_omen.rpc(case.creature.position)


func _abort(rest: float) -> void:
	phase = Phase.IDLE
	target = 0
	cooldown = rest


func _interrupted() -> bool:
	return case.ai.state == WendigoAI.State.STUNNED or case.ai.state == WendigoAI.State.FLEE


func _warn(delta: float, fires: Array[Dictionary]) -> void:
	if _interrupted() or not is_free(target) or not _isolated_now(target, fires):
		# Voltou ao fogo ou ao parceiro a tempo.
		_abort(15.0)
		return
	clock -= delta
	if clock > 0.0:
		return
	phase = Phase.LEAP
	clock = LEAP_SECONDS
	_from = case.creature.position
	_land = Vector3(hunter(target).position.x, 0, hunter(target).position.z)
	case.ai.state = WendigoAI.State.HUNT
	case.ai.hunt_left = 20.0
	case._screech.rpc(0.6)


func _leap(delta: float, fires: Array[Dictionary]) -> void:
	if _interrupted():
		case.creature.position.y = 0.0
		_abort(20.0)
		return
	clock -= delta
	var at := hunter(target).position
	if clock > LEAP_LOCK and is_free(target):
		_land = Vector3(at.x, 0, at.z)
	var t := clampf(1.0 - clock / LEAP_SECONDS, 0.0, 1.0)
	var beside := _land + (Vector3(_from.x, 0, _from.z) - _land).normalized() * 0.8
	case.creature.position = _from.lerp(beside, t) + Vector3.UP * sin(t * PI) * 1.6
	if clock > 0.0:
		return
	case.creature.position = beside
	var safe := fires.any(func(fire: Dictionary) -> bool: return at.distance_to(fire.at) < fire.radius)
	if is_free(target) and not safe and Vector2(at.x - _land.x, at.z - _land.z).length() < GRAB_REACH:
		grab(target)
	else:
		_abort(25.0)


## Agarra e começa o arrasto. Também usado pelos testes.
func grab(id: int) -> void:
	case._stop_reviving(id)
	phase = Phase.DRAG
	target = id
	holds.erase(id)
	if fugitive == id:
		fugitive = 0
	case.ai.state = WendigoAI.State.HUNT
	case.ai.hunt_left = 60.0
	case.creature.position.y = 0.0
	forced_gates = [true, true]
	var at: Vector3 = case.creature.position
	var graph: AStar3D = case.ai.graph
	for number in [1, 2]:
		case.ai.set_barrier(WendigoMap.GATE_Z[number - 1], true)
	_path = graph.get_point_path(graph.get_closest_point(at), graph.get_closest_point(CAGE_AT + Vector3(0, 0, 2.4)))
	# Não volta para buscar um ponto que já ficou para trás.
	if _path.size() > 1 and at.distance_to(_path[1]) < _path[0].distance_to(_path[1]):
		_path.remove_at(0)
	_path.append(CAGE_AT + Vector3(0, 0, 2.4))
	var victim := hunter(id).position
	_trail = [Vector3(victim.x, 0, victim.z), Vector3(at.x, 0, at.z)]
	var toward := at - victim
	_set_captive.rpc(id, &"dragged", victim, atan2(-toward.x, -toward.z))
	_grab_fx.rpc()
	case._screech.rpc(1.1)
	case._notify(id, "Ele pegou você! Mire e ataque para ele largar. [E] grita.")
	for other: int in case.peer_ids:
		if other != id:
			case._notify(other, "Um grito. Algo está arrastando seu parceiro pela neve.")
	case._send_state()


func _drag(delta: float) -> void:
	# Ferido por fogo ou sal (o cérebro mudou de estado) ou vítima perdida.
	if _interrupted() or case.health[target] == 0:
		release()
		return
	for fire: Dictionary in case._fires():
		if int(fire.campfire) < 0 and case.creature.position.distance_to(fire.at) < 2.0:
			release()
			return
	var at: Vector3 = case.creature.position
	while _path.size() > 0 and at.distance_to(_path[0]) < 0.35:
		_path.remove_at(0)
	if _path.is_empty():
		_cage(target)
		return
	at = at.move_toward(_path[0], DRAG_SPEED * case.creature_pace() * delta)
	case.creature.position = at
	if _trail[-1].distance_to(at) > 0.2:
		_trail.append(at)
	var body: Vector3 = _behind(DRAG_GAP) + (case.creature as Node3D).global_basis.x * DRAG_SIDE
	var victim := hunter(target)
	victim.position = victim.position.move_toward(Vector3(body.x, 0.05, body.z), DRAG_SPEED * 2.5 * delta)


## Ponto do caminho já andado, `gap` metros atrás da criatura.
func _behind(gap: float) -> Vector3:
	var left := gap
	var last: Vector3 = case.creature.position
	for i in range(_trail.size() - 1, -1, -1):
		var piece := last.distance_to(_trail[i])
		if piece >= left:
			return last.move_toward(_trail[i], left)
		left -= piece
		last = _trail[i]
	return last


## Larga a presa (resgate ou fuga) e foge.
func release() -> void:
	var id := target
	if phase == Phase.DRAG and hunter(id).captive == &"dragged":
		var at := hunter(id).position
		_set_captive.rpc(id, &"", at, hunter(id).rotation.y)
		if not _interrupted():
			case.ai.flee(at, 5.0)
		case._notify_all("Ele largou e sumiu na mata.")
	_abort(SOLO_COOLDOWN if case._solo() else COOLDOWN)
	case._send_state()


func _cage(id: int) -> void:
	_set_captive.rpc(id, &"caged", CAGE_AT + Vector3.UP * 0.05, PI)
	phase = Phase.IDLE
	target = 0
	cooldown = SOLO_COOLDOWN if case._solo() else COOLDOWN
	force_progress = 0.0
	open_progress = 0.0
	if case._team_lost():
		case.outcome = -1
	elif case._solo():
		fugitive = id
		phase = Phase.PATROL
		_round = 0
		case.creature.position = case.ai.graph.get_point_position(ROUNDS[5])
		_round = 5
		case._notify(id, "Você acorda numa gaiola. Ele ronda. Segure [E] para forçar as tábuas com ele longe; Ctrl anda sem barulho.")
	else:
		case.ai.flee(CAGE_AT, REST_AFTER_CAGE)
		case._notify(id, "Preso na despensa. Grite [E] para o seu parceiro.")
		for other: int in case.peer_ids:
			if other != id:
				case._notify(other, "Os gritos agora vêm do fundo da mina.")
	if id == multiplayer.get_unique_id():
		_blackout()
	else:
		_blackout.rpc_id(id)
	case._send_state()


func _update_cage(delta: float) -> void:
	var id := captive_of(&"caged")
	if id == 0:
		open_progress = 0.0
		for other: int in case.peer_ids:
			_work(other, false)
		return
	if case._solo():
		var forcing: bool = holds.get(id, false)
		if forcing and phase == Phase.PATROL and case.creature.position.distance_to(CAGE_AT) < 8.0:
			force_progress = 0.0
			holds[id] = false
			_round = 0
			case._screech.rpc(0.8)
			case._notify(id, "Ele ouviu a madeira estalar. Espere ele se afastar.")
			_work(id, false)
			return
		_work(id, forcing)
		if forcing:
			force_progress += delta
		if force_progress >= FORCE_SECONDS:
			_open(id)
		return
	var opener := 0
	for other: int in case.peer_ids:
		if other != id and is_free(other) and holds.get(other, false) and _cage_reach(other):
			opener = other
	for other: int in case.peer_ids:
		_work(other, other == opener)
	open_progress = open_progress + delta if opener != 0 else 0.0
	if open_progress >= OPEN_SECONDS:
		_open(id)
		case._notify_all("A gaiola abriu. Saiam daí.")


func _open(id: int) -> void:
	force_progress = 0.0
	open_progress = 0.0
	holds.clear()
	_set_captive.rpc(id, &"", CAGE_EXIT, 0.0)
	for other: int in case.peer_ids:
		_work(other, false)
	_door_fx.rpc()
	if fugitive == id:
		case._notify(id, "Fora da gaiola. Saia da mina em silêncio.")
	cooldown = SOLO_COOLDOWN if case._solo() else COOLDOWN
	case._send_state()


func _work(id: int, active: bool) -> void:
	if hunter(id).working != active:
		_set_working.rpc(id, active)


func _heard(id: int) -> bool:
	var prey := hunter(id)
	if prey.captive != &"":
		return false
	var at: Vector3 = case.creature.position
	var distance := Vector2(prey.position.x - at.x, prey.position.z - at.z).length()
	var speed: float = _noise.get(id, 0.0)
	var reach := 0.0
	if speed > 4.6:
		reach = HEAR_RUN
	elif speed > 2.2:
		reach = HEAR_WALK
	elif speed > 0.3:
		reach = HEAR_SNEAK
	if distance < maxf(reach, 1.6):
		return true
	var sight := SEE_LAMP if prey.lamp.visible else SEE_DARK
	var facing: Vector3 = -(case.creature as Node3D).global_basis.z
	var toward := Vector3(prey.position.x - at.x, 0, prey.position.z - at.z).normalized()
	return distance < sight and facing.dot(toward) > 0.35 and case._clear_line(at + Vector3.UP * 1.7, prey.head.global_position)


func _escaped() -> bool:
	if hunter(fugitive).position.z <= WendigoMap.MINE_MOUTH_Z + 2.0:
		return false
	case._notify(fugitive, "Você saiu da mina. O ar gelado nunca foi tão bom.")
	fugitive = 0
	_abort(SOLO_COOLDOWN)
	case.ai.flee(case.creature.position, 6.0)
	case._send_state()
	return true


func _patrol(delta: float) -> void:
	if fugitive == 0 or _escaped():
		return
	# Fogo ou sal durante a fuga: o cérebro comum cuida do atordoamento.
	if _interrupted():
		case.creature.position = case.ai.advance(delta, case.creature.position, [] as Array[Dictionary], [] as Array[Dictionary])
		if case.ai.state == WendigoAI.State.CANOPY:
			case.ai.state = WendigoAI.State.HUNT
		return
	var goal: Vector3 = case.ai.graph.get_point_position(ROUNDS[_round])
	case.creature.position = case.creature.position.move_toward(goal, 1.7 * case.creature_pace() * delta)
	if case.creature.position.distance_to(goal) < 0.2:
		_round = (_round + 1) % ROUNDS.size()
	if _heard(fugitive):
		phase = Phase.CHASE
		_lost = 0.0
		case._screech.rpc(0.6)


## Barulho que não passa despercebido (tiro, por exemplo).
func alert() -> void:
	if phase == Phase.PATROL and fugitive != 0 and hunter(fugitive).captive == &"":
		phase = Phase.CHASE
		_lost = 0.0


func _chase(delta: float) -> void:
	if fugitive == 0 or _escaped():
		return
	if _interrupted():
		phase = Phase.PATROL
		return
	var prey := hunter(fugitive)
	var at: Vector3 = case.creature.position
	_lost = 0.0 if _heard(fugitive) or case._clear_line(at + Vector3.UP * 1.7, prey.head.global_position) else _lost + delta
	if _lost > 5.0:
		phase = Phase.PATROL
		_round = 0
		return
	var goal := Vector3(prey.position.x, 0, prey.position.z)
	if not case._clear_line(at + Vector3.UP, goal + Vector3.UP):
		var graph: AStar3D = case.ai.graph
		var path := graph.get_point_path(graph.get_closest_point(at), graph.get_closest_point(goal))
		var index := 0
		while index < path.size() - 1 and at.distance_to(path[index]) < 0.8:
			index += 1
		if not path.is_empty():
			goal = path[index]
	case.creature.position = at.move_toward(goal, WendigoAI.HUNT_SPEED * case.creature_pace() * delta)
	if Vector2(at.x - prey.position.x, at.z - prey.position.z).length() < WendigoAI.STRIKE_RANGE:
		var id := fugitive
		case._telegraph.rpc()
		case.creature_damage(id, CAUGHT_DAMAGE)
		if case.outcome == 0:
			_cage(id)


## Olhar fixo na copa: o vulto muda de galho e deixa neve revirada embaixo.
func _stared(delta: float) -> void:
	var ai: WendigoAI = case.ai
	if ai.state != WendigoAI.State.CANOPY or case.creature.position.y < 2.0:
		_stare = 0.0
		return
	var at: Vector3 = case.creature.position + Vector3.UP * 1.2
	var seen := false
	for id: int in case.peer_ids:
		if not is_free(id):
			continue
		var head := hunter(id).head
		var toward := at - head.global_position
		if toward.length() < 34.0 and (-head.global_basis.z).dot(toward.normalized()) > 0.992 \
				and case._clear_line(head.global_position, at):
			seen = true
	_stare = _stare + delta if seen else 0.0
	if _stare < STARE_SECONDS:
		return
	_stare = 0.0
	var choices: Array[Vector3] = []
	for spot: Vector3 in WendigoMap.PERCHES:
		var distance := spot.distance_to(case.creature.position)
		if distance > 6.0 and distance < 30.0:
			choices.append(spot)
	if choices.is_empty():
		return
	_vanish.rpc(case.creature.position)
	ai.perch = choices[ai.rng.randi_range(0, choices.size() - 1)]
	ai.timer = maxf(ai.timer, 4.0)


## Pegadas onde a criatura pisa e sulcos onde o corpo passa.
func _tracks() -> void:
	var at: Vector3 = case.creature.position
	if at.y < 0.5 and Vector2(at.x - _step_from.x, at.z - _step_from.z).length() > 1.0:
		var motion := at - _step_from
		if motion.length() < 4.0:
			_foot = -_foot
			_step.rpc(at, atan2(-motion.x, -motion.z), _foot)
		_step_from = at
	var id := captive_of(&"dragged")
	if id != 0:
		var body := hunter(id).position
		var from: Vector3 = _furrow_from.get(id, body)
		if not _furrow_from.has(id):
			_furrow_from[id] = body
		elif from.distance_to(body) > 0.55:
			_furrow.rpc(body, atan2(-(body.x - from.x), -(body.z - from.z)))
			_furrow_from[id] = body
	else:
		_furrow_from.clear()


# --- ações de quem está preso ---

## Recebe do caso as ações de um capturado.
func captive_action(id: int, kind: int, slot: int, aim: Vector3) -> void:
	if kind == case.ACT_USE:
		# Sozinho não há quem ouça; [E] ali é forçar as tábuas.
		if not case._solo():
			shout(id)
	elif kind == case.ACT_ATTACK and hunter(id).captive == &"dragged":
		_struggle(id, slot, aim)


func shout(id: int) -> void:
	if _shout_wait.get(id, 0.0) > 0.0:
		return
	_shout_wait[id] = 2.5
	_shouted.rpc(id, hunter(id).position)


## Atacar do chão: mira balançando e alcance curto. Fogo solta; sal só em dupla.
func _struggle(id: int, slot: int, aim: Vector3) -> void:
	var items: Array = case.supplies[id]
	var supply: int = {case.SHOTGUN: case.S_LOADED, case.FUEL: case.S_GAS, case.FLARE: case.S_FLARES,
		case.FLARE_GUN: case.S_GUN, case.MOLOTOV: case.S_MOLOTOV}.get(slot, -1)
	if supply < 0:
		return
	if items[supply] <= 0:
		case._notify(id, "Nada para usar neste item.")
		return
	items[supply] -= 1
	case.cooldown[id] = 0.9
	match slot:
		case.SHOTGUN: case._play_attack.rpc(id, slot)
		case.FUEL: case._play_pour.rpc(id)
		case.FLARE_GUN: case._play_gun.rpc(id, hunter(id).head.global_position + aim * 0.5,
			hunter(id).head.global_position + aim * 8.0)
		_: case._play_throw.rpc(id, slot)
	var reach := 3.2 if slot == case.FUEL else 7.0
	var hit: bool = case._creature_in_sight(hunter(id).head.global_position, aim, reach, 0.75)
	if not hit:
		case._notify(id, "Errou!")
	else:
		case._spirit_hit.rpc(case.creature.position + Vector3.UP * 1.4, id)
		if slot == case.SHOTGUN and case._solo():
			case._notify(id, "O sal não basta para ele largar. Fogo!")
		else:
			var at := hunter(id).position
			case.ai.flee(at, 5.0)
			if slot != case.SHOTGUN:
				case._ignite_creature()
			release()
			return
	case._send_state()


func set_hold(id: int, active: bool) -> void:
	holds[id] = active


# --- todos os pares ---

func step(delta: float) -> void:
	_fade.color.a = move_toward(_fade.color.a, 0.0, delta * 0.4)
	_update_door(delta)
	for id: int in _goal.keys():
		var body := hunter(id)
		if body.captive != &"" and not multiplayer.is_server():
			body.position = body.position.lerp(_goal[id], 1.0 - exp(-14.0 * delta))
	# Os pés apontam para quem puxa.
	var dragged := captive_of(&"dragged")
	if dragged != 0:
		var body := hunter(dragged)
		var toward: Vector3 = case.creature.position - body.position
		if Vector2(toward.x, toward.z).length() > 0.3:
			body.drag_yaw = atan2(-toward.x, -toward.z)
	var holding := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and Input.is_action_pressed("interact")
	if holding != _was_holding:
		_was_holding = holding
		if multiplayer.is_server():
			set_hold(1, holding)
		else:
			_request_hold.rpc_id(1, holding)


## A porta treme enquanto mexem nela e gira para fora depois que alguém sai.
func _update_door(delta: float) -> void:
	var caged := captive_of(&"caged") != 0
	var opened := _cage_was_used and not caged
	var door: Node3D = case.map.hunter_door
	var shaking: bool = caged and Array(case.peer_ids).any(func(id: int) -> bool: return hunter(id).working)
	_door_time += delta
	var wanted := -1.9 if opened else sin(_door_time * 31.0) * 0.035 if shaking else 0.0
	door.rotation.y = wanted if shaking else move_toward(door.rotation.y, wanted, delta * 3.2)
	_cage_was_used = _cage_was_used or caged


func prompt() -> String:
	var mine: Hunter = case.local_hunter
	if mine.captive == &"dragged":
		return "[Clique] Atacar para ele largar   ·   [E] Gritar"
	if mine.captive == &"caged":
		return "Segure [E] para forçar as tábuas. Com ele longe." if case._solo() else "[E] Gritar para o parceiro"
	var id := captive_of(&"caged")
	if id != 0 and _cage_reach(multiplayer.get_unique_id()):
		return "Segure [E] para abrir a gaiola."
	return ""


func progress() -> float:
	var mine := multiplayer.get_unique_id()
	if case.local_hunter.captive == &"caged" and case._solo() and force_progress > 0.0:
		return force_progress / FORCE_SECONDS
	if open_progress > 0.0 and (case.local_hunter.captive == &"caged" or _cage_reach(mine)):
		return open_progress / OPEN_SECONDS
	return -1.0


func state() -> Dictionary:
	return {"gates": forced_gates, "force": force_progress, "open": open_progress}


func apply_state(value: Dictionary) -> void:
	forced_gates = (value.gates as Array).duplicate()
	if not multiplayer.is_server():
		force_progress = value.force
		open_progress = value.open


@rpc("authority", "call_local", "reliable")
func _set_working(id: int, active: bool) -> void:
	hunter(id).working = active


@rpc("authority", "call_local", "reliable")
func _set_captive(id: int, mode: StringName, at: Vector3, yaw: float) -> void:
	var body := hunter(id)
	body.position = at
	body.rotation.y = yaw
	body.drag_yaw = yaw
	body.set_captive(mode)
	if mode == &"dragged":
		body.head.rotation.x = -0.05
		_goal[id] = at
	else:
		_goal.erase(id)
	if body.is_local:
		case._stop_revive()


@rpc("authority", "call_remote", "unreliable_ordered")
func _move(id: int, at: Vector3) -> void:
	_goal[id] = at


@rpc("authority", "call_remote", "unreliable_ordered")
func _bars(force: float, open: float) -> void:
	force_progress = force
	open_progress = open


@rpc("authority", "call_local", "reliable")
func _door_fx() -> void:
	_creak.position = CAGE_AT + Vector3(0, 1, 1)
	if _creak.stream != null:
		_creak.pitch_scale = 0.9
		_creak.play()


@rpc("authority", "call_local", "reliable")
func _omen(at: Vector3) -> void:
	_creak.position = at
	if _creak.stream != null:
		_creak.pitch_scale = 0.75
		_creak.play()
	_snow_fall(at)


@rpc("authority", "call_local", "reliable")
func _vanish(at: Vector3) -> void:
	_snow_fall(at)
	_creak.position = at
	if _creak.stream != null:
		_creak.pitch_scale = 1.2
		_creak.play()
	# A marca fica no chão, embaixo do galho.
	claws.stamp(Vector3(at.x, 0, at.z), 0.0, -1, 0.0)
	claws.stamp(Vector3(at.x, 0, at.z + 0.2), 0.5, 1, 0.0)


func branch_shake(at: Vector3) -> void:
	# No chão, a neve sobe com o pouso ou com o impulso.
	if at.y <= 2.0:
		ItemFx.puff(case, at + Vector3.UP * 0.15, Color(0.85, 0.89, 0.95, 0.75), 0.9, 45, Vector3(0, -2.5, 0), 2.4)
		return
	_snow_fall(at)
	_creak.position = at
	if _creak.stream != null and not _creak.playing:
		_creak.pitch_scale = 1.5
		_creak.play()


func _snow_fall(at: Vector3) -> void:
	if at.y > 2.0:
		ItemFx.puff(case, at, Color(0.85, 0.89, 0.95, 0.75), 0.7, 40, Vector3(0, -3.5, 0), 1.8)


@rpc("authority", "call_local", "reliable")
func _grab_fx() -> void:
	case.body.play(&"grab")


@rpc("authority", "call_local", "reliable")
func _step(at: Vector3, yaw: float, side: int) -> void:
	claws.stamp(at, yaw, side, 0.0)


@rpc("authority", "call_local", "reliable")
func _furrow(at: Vector3, yaw: float) -> void:
	furrows.stamp(at, yaw, 0, 0.0)


@rpc("authority", "call_local", "reliable")
func _shouted(id: int, at: Vector3) -> void:
	if not hunter(id).is_local:
		hunter(id).play_gesture(&"dry")
	if id == multiplayer.get_unique_id():
		case._show_notice("Você grita: “Aqui! %s”" % ("Estou na gaiola!" if hunter(id).captive == &"caged" else "Ele está me levando!"))
		return
	var mine: Hunter = case.local_hunter
	var offset := mine.global_basis.inverse() * (at - mine.position)
	var side := "à frente" if absf(offset.x) < -offset.z else "atrás" if absf(offset.x) < offset.z else "à direita" if offset.x > 0.0 else "à esquerda"
	var far := "perto" if offset.length() < 15.0 else "longe" if offset.length() < 40.0 else "muito longe"
	case._show_notice("Seu parceiro grita %s, %s: “Aqui!”" % [side, far])


@rpc("authority", "call_remote", "reliable")
func _blackout() -> void:
	_fade.color.a = 1.0


@rpc("any_peer", "call_remote", "reliable")
func _request_hold(active: bool) -> void:
	if multiplayer.is_server() and case.hunters.has(multiplayer.get_remote_sender_id()):
		set_hold(multiplayer.get_remote_sender_id(), active)
