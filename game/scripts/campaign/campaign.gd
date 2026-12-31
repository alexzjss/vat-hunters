extends Node

## A campanha: fases, noites, chamados, perdas e arsenal. Só o anfitrião decide; o
## parceiro recebe o estado inteiro a cada mudança. O mundo, a investigação e a criatura
## avisam pelos métodos públicos e ouvem os sinais.

enum Phase { ROAD, DAY, NIGHT, DAWN }

signal phase_changed(phase: Phase)
## Qualquer mudança do estado, nos dois computadores.
signal state_changed
## Uma transmissão nova do rádio (0 é o chamado; depois, as referências).
signal call_heard(case_id: String, index: int)
## O convidado recebeu o primeiro estado.
signal synced
signal evidence_changed(found: float)
## De dia, sem achar nada há uns minutos: a hora de o rádio do carro ajudar.
signal stuck
signal case_solved(case_id: String)
signal case_lost(case_id: String)
## Quem está segurando o quê, para o aviso na tela: {ação: [ids]}.
signal holds_changed(holds: Dictionary)

const State := preload("res://scripts/campaign/campaign_state.gd")
const Save := preload("res://scripts/campaign/campaign_save.gd")
const Sheets := preload("res://scripts/campaign/case_sheets.gd")
const CallBook := preload("res://scripts/campaign/call_book.gd")

## Ações que pedem os dois no lugar, segurando a tecla juntos, e por quantos segundos.
const HOLDS := {"enter_case": 1.5, "end_day": 1.5, "retreat": 5.0}
const FIRST_CALL := Vector2(60, 120)
const CALL_GAP := Vector2(180, 360)
const REPEAT_SECONDS := 240.0
const STUCK_SECONDS := 360.0
## Menos que isto e alguém comenta, ao encerrar o dia, que ainda se sabe pouco.
const FEW_CLUES := 0.4
## Num dia com pouco por achar, isto já basta para a tarde cair.
const LEAST_DAY := 0.4

var state := State.new()
## Casos que já existem no mundo novo; só eles recebem chamado.
var playable: Array[String] = [State.FIRST_CASE]
## O que cada caso deixa (lista de itens) e o mínimo de consumíveis para vencer a noite dele.
var rewards := {}
var supply_floor := {}
## Onde grava; -1 (testes e convidado) não grava.
var slot := -1
var peers: Array[int] = [1]
## Quem chegou no meio da noite e assiste até amanhecer.
var waiting: Array[int] = []
var in_transition := false
## Pressa do tempo de estrada; só o terreno de teste mexe.
var road_pace := 1.0
## `func(action: String, peer: int) -> bool`: o mundo diz se a pessoa está no lugar certo.
var in_place := func(_action: String, _peer: int) -> bool: return true
## Chamado antes de gravar, para as outras seções porem o estado delas em `state.blobs`.
var collect := Callable()
var _holds := {}
var _held := {}
var _synced := false
var _rng := RandomNumberGenerator.new()

var phase: Phase:
	get: return state.phase as Phase
var night: int:
	get: return state.night
var active_case: String:
	get: return state.active_case
var unlocked_items: Array[String]:
	get: return state.unlocked_items


func _init() -> void:
	name = "Campaign"
	_rng.randomize()


static func fresh(hunter: int, carried := {}) -> State:
	var made := State.new()
	made.hunter = hunter
	made.call_at = randf_range(FIRST_CALL.x, FIRST_CALL.y)
	for case_id: String in carried.get("solved", []):
		made.solved.append(case_id)
	for item: String in carried.get("items", []):
		made.unlocked_items.append(item)
	return made


func begin(with: State, save_slot := -1) -> void:
	state = with
	slot = save_slot
	_leave_missing_case()
	save()
	state_changed.emit()
	phase_changed.emit(phase)


## Uma pasta salva num caso que esta versão não tem volta para a estrada.
func _leave_missing_case() -> void:
	if not state.call_case.is_empty() and not state.call_case in playable:
		state.call_case = ""
		state.call_heard = 0
	if state.active_case.is_empty() or state.active_case in playable:
		return
	state.phase = Phase.ROAD
	state.dawn = ""
	_close_case()


func has_authority() -> bool:
	return is_multiplayer_authority()


func _process(delta: float) -> void:
	if not has_authority():
		return
	_advance_holds(delta)
	if phase == Phase.ROAD and not in_transition:
		advance_road(delta)
	elif phase == Phase.DAY and not in_transition:
		advance_day(delta)


# --- Estrada e rádio ---

func advance_road(delta: float) -> void:
	state.road_seconds += delta * road_pace
	if state.call_case.is_empty():
		if state.road_seconds < state.call_at:
			return
		var next := pick_case()
		if next.is_empty():
			return
		state.call_case = next
		state.call_heard = 0
	elif state.road_seconds < state.next_repeat:
		return
	state.call_heard += 1
	state.next_repeat = state.road_seconds + REPEAT_SECONDS
	_share()
	_tell(&"_hear", [state.call_case, state.call_heard - 1])


@rpc("authority", "call_remote", "reliable")
func _hear(case_id: String, index: int) -> void:
	call_heard.emit(case_id, index)


## A Fazenda primeiro; depois, sorteio. Um caso perdido espera a vez de outro.
func pick_case() -> String:
	var open: Array[String] = []
	for case_id in playable:
		if not case_id in state.solved:
			open.append(case_id)
	if State.FIRST_CASE in open and state.solved.is_empty() and state.lost.is_empty():
		return State.FIRST_CASE
	if open.size() > 1:
		open.erase(state.resting_case)
	return "" if open.is_empty() else open[_rng.randi() % open.size()]


## A hora na estrada: amanhecer depois de um caso, dia no meio, tarde perto do chamado.
func road_hour() -> float:
	var early := 9.0 if state.dawn.is_empty() else 6.5
	return lerpf(early, 16.8, clampf(state.road_seconds / maxf(state.call_at, 1.0), 0.0, 1.0))


# --- Caso ---

## Conta o tempo parado. O aviso se repete a cada quadro até alguém responder com
## `nudged()`: quem está longe do rádio ouve quando voltar ao carro.
func advance_day(delta: float) -> void:
	state.quiet += delta
	if state.quiet >= STUCK_SECONDS:
		stuck.emit()


func nudged() -> void:
	state.quiet = 0.0
	state.nudges += 1



func enter_case() -> void:
	if not has_authority() or phase != Phase.ROAD or state.call_case.is_empty():
		return
	state.active_case = state.call_case
	state.call_case = ""
	state.call_heard = 0
	state.night = 1
	state.dawn = ""
	state.found = 0.0
	state.found_at_dawn = 0.0
	state.quiet = 0.0
	state.nudges = 0
	state.supplies = {}
	state.case_seed = _rng.randi_range(1, 0x7fffffff)
	state.blobs.erase("investigation")
	state.facts = {}
	state.memories.erase(state.active_case)
	_go(Phase.DAY)


## Provas achadas (1 é tudo do primeiro dia). A luz só anda para a frente, e o dia fica salvo.
func set_found(value: float) -> void:
	if not has_authority() or phase != Phase.DAY or value <= state.found:
		return
	state.found = minf(value, State.MOST_FOUND)
	state.quiet = 0.0
	save()
	_share()


func day_hour() -> float:
	var today := state.found - state.found_at_dawn
	return lerpf(9.0, 17.5, clampf(today / maxf(1.0 - state.found_at_dawn, LEAST_DAY), 0.0, 1.0))


func knows_little() -> bool:
	return state.found < FEW_CLUES


func end_day() -> void:
	if not has_authority() or phase != Phase.DAY:
		return
	_top_up()
	_go(Phase.NIGHT)


## O gasto não volta, mas ninguém começa uma noite sem o mínimo para vencê-la.
func _top_up() -> void:
	var floor_of: Dictionary = supply_floor.get(state.active_case, {})
	for item: String in floor_of:
		state.supplies[item] = maxi(int(state.supplies.get(item, floor_of[item])), int(floor_of[item]))


func set_supply(item: String, amount: int) -> void:
	if has_authority():
		state.supplies[item] = maxi(0, amount)
		_share()


## A criatura foi banida (hunt_director.banished).
## `ending` guarda como o caso terminou, para o mundo lembrar.
func win_night(ending := {}) -> void:
	if not has_authority() or phase != Phase.NIGHT:
		return
	state.dawn = "victory"
	state.endings[state.active_case] = ending
	state.solved.append(state.active_case)
	state.lost.erase(state.active_case)
	for item: String in rewards.get(state.active_case, []):
		if not item in state.unlocked_items:
			state.unlocked_items.append(item)
	_go(Phase.DAWN)
	_tell(&"_solved", [state.active_case])


## A noite foi perdida (hunt_director.night_lost) ou a dupla se trancou no carro.
func lose_night() -> void:
	if not has_authority() or phase != Phase.NIGHT:
		return
	var gone: Array = state.fallen.get_or_add(state.active_case, [])
	var loss := Sheets.loss(state.active_case, state.night)
	state.fresh_loss = "" if loss in gone else loss
	if not state.fresh_loss.is_empty():
		gone.append(loss)
	if state.night >= State.NIGHTS:
		state.dawn = "lost"
		if not state.active_case in state.lost:
			state.lost.append(state.active_case)
		state.resting_case = state.active_case
		_go(Phase.DAWN)
		_tell(&"_lost", [state.active_case])
		return
	state.dawn = "failed"
	_go(Phase.DAWN)


## Fim do amanhecer: outro dia no mesmo caso, ou de volta à estrada.
func leave_dawn() -> void:
	if not has_authority() or phase != Phase.DAWN:
		return
	if state.dawn == "failed":
		state.night += 1
		state.found_at_dawn = state.found
		state.quiet = 0.0
		_go(Phase.DAY)
		return
	if state.dawn == "victory" and state.resting_case != "":
		state.resting_case = ""
	_close_case()
	_go(Phase.ROAD)


func _close_case() -> void:
	state.memories.erase(state.active_case)
	state.blobs.erase("investigation")
	state.active_case = ""
	state.facts = {}
	state.supplies = {}
	state.found = 0.0
	state.found_at_dawn = 0.0
	state.road_seconds = 0.0
	state.call_at = _rng.randf_range(CALL_GAP.x, CALL_GAP.y)


## Algo que o caso aberto precisa lembrar nas próximas noites; o parceiro recebe na hora.
## Como o resto da noite, só vai para o arquivo quando a fase muda.
func set_fact(key: String, value: Variant) -> void:
	if has_authority() and not state.active_case.is_empty() and state.facts.get(key) != value:
		state.facts[key] = value
		_share()


func fact(key: String, default: Variant = null) -> Variant:
	return state.facts.get(key, default)


## Quem ou o que se perdeu num caso, em qualquer tentativa.
func fallen(case_id: String) -> Array:
	return state.fallen.get(case_id, [])


## Quantas noites já falharam neste caso: 1 e 2 têm perda própria.
func failures() -> int:
	return state.night if phase == Phase.DAWN and state.dawn == "failed" else state.night - 1


@rpc("authority", "call_remote", "reliable")
func _solved(case_id: String) -> void:
	# Quem joga como convidado guarda a vitória no próprio computador.
	if not has_authority():
		Save.record_win(case_id, state.unlocked_items)
	case_solved.emit(case_id)


@rpc("authority", "call_remote", "reliable")
func _lost(case_id: String) -> void:
	case_lost.emit(case_id)


func _go(to: Phase) -> void:
	state.phase = to
	_holds.clear()
	_held.clear()
	if to == Phase.DAWN:
		peers.append_array(waiting)
		waiting.clear()
	save()
	_share()
	phase_changed.emit(phase)


func save() -> void:
	if slot < 0 or not has_authority():
		return
	if collect.is_valid():
		collect.call()
	if not Save.write(slot, state):
		push_warning("Não foi possível gravar a campanha.")


# --- Os dois segurando juntos ---

func request_hold(action: String, pressing: bool) -> void:
	if has_authority():
		_set_hold(action, pressing, multiplayer.get_unique_id())
	else:
		_ask_hold.rpc_id(1, action, pressing)


@rpc("any_peer", "call_remote", "reliable")
func _ask_hold(action: String, pressing: bool) -> void:
	_set_hold(action, pressing, multiplayer.get_remote_sender_id())


func _set_hold(action: String, pressing: bool, peer: int) -> void:
	if not HOLDS.has(action) or not peer in peers:
		return
	var who: Array = _holds.get_or_add(action, [])
	if pressing and not peer in who:
		who.append(peer)
	elif not pressing:
		who.erase(peer)
	_tell(&"_show_holds", [_holds])


@rpc("authority", "call_remote", "reliable")
func _show_holds(holds: Dictionary) -> void:
	holds_changed.emit(holds)


func hold_allowed(action: String) -> bool:
	if in_transition:
		return false
	match action:
		"enter_case": return phase == Phase.ROAD and not state.call_case.is_empty()
		"end_day": return phase == Phase.DAY
		"retreat": return phase == Phase.NIGHT
	return false


## Todos estão segurando juntos esta ação agora.
func holding(action: String) -> bool:
	return float(_held.get(action, 0.0)) > 0.0


func _advance_holds(delta: float) -> void:
	for action: String in HOLDS:
		var who: Array = _holds.get(action, [])
		var together := hold_allowed(action) and peers.all(func(peer: int) -> bool:
			return peer in who and in_place.call(action, peer))
		_held[action] = float(_held.get(action, 0.0)) + delta if together else 0.0
		if _held[action] >= float(HOLDS[action]):
			match action:
				"enter_case": enter_case()
				"end_day": end_day()
				"retreat": lose_night()
			return


# --- Parceiro ---

## Quem entra na estrada, de dia ou ao amanhecer joga já; à noite só quem estava nela.
func can_join_now(was_here: bool) -> bool:
	return phase != Phase.NIGHT or was_here


func add_partner(peer: int, was_here := false) -> void:
	if can_join_now(was_here):
		if not peer in peers:
			peers.append(peer)
	elif not peer in waiting:
		waiting.append(peer)
	_share()


func remove_partner(peer: int) -> void:
	peers.erase(peer)
	waiting.erase(peer)
	for action: String in _holds:
		(_holds[action] as Array).erase(peer)
	holds_changed.emit(_holds)
	_share()


func send_state(peer: int) -> void:
	_receive.rpc_id(peer, state.to_dict(false), peers, waiting)


func _share() -> void:
	state_changed.emit()
	evidence_changed.emit(state.found)
	for peer in _others():
		send_state(peer)


## O mesmo, para um método de outro nó da partida.
func tell_node(node: Node, method: StringName, arguments := []) -> void:
	for peer in _others():
		node.rpc_id.callv([peer, method] + arguments)


func _others() -> Array[int]:
	var out: Array[int] = []
	for peer: int in peers + waiting:
		if peer != multiplayer.get_unique_id():
			out.append(peer)
	return out


## Só para quem já montou a campanha; quem ainda está no menu não tem este nó.
func _tell(method: StringName, arguments: Array) -> void:
	for peer in _others():
		rpc_id.callv([peer, method] + arguments)
	callv(method, arguments)


@rpc("authority", "call_remote", "reliable")
func _receive(data: Dictionary, playing: Array[int], watching: Array[int]) -> void:
	var fresh_state: RefCounted = State.from_dict(data)
	if fresh_state == null:
		push_warning("Estado da campanha inválido.")
		return
	var before := state.phase
	var night_before := state.night
	state = fresh_state
	peers = playing
	waiting = watching
	state_changed.emit()
	evidence_changed.emit(state.found)
	if not _synced or state.phase != before or state.night != night_before:
		phase_changed.emit(phase)
	if not _synced:
		_synced = true
		synced.emit()
