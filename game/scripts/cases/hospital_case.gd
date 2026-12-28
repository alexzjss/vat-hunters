## Caso 3 — O Cabeça-Crua (Rawhead). Religar o hospital ala por ala, reunir as
## provas e eletrocutá-lo na água da hidroterapia.
extends "res://scripts/cases/hunt_case.gd"

const HospitalMap := preload("res://scripts/cases/hospital_map.gd")
const RawheadAI := preload("res://scripts/creatures/rawhead_ai.gd")
const RawheadBody := preload("res://scripts/creatures/rawhead_body.gd")
const ItemFx := preload("res://scripts/item_fx.gd")
const ItemAudio := preload("res://scripts/item_audio.gd")

const CASE_ID := "case_03_hospital_alagado"
const CASE_TITLE := "O Cabeça-Crua"
const CASE_LOCATION := "Hospital São Lázaro"

const EMF := 1
const SHOTGUN := 2
const LAMP := 6
const STUN := 13
const CABLE := 14
const FUSES := 15
## Posições em supplies: [arma, fusíveis, cargas de choque, bolso].
const S_LOADED := 0
const S_FUSES := 1
const S_STUN := 2
const S_POCKET := 3

const FUSE_STOCK := 4
const STUN_STOCK := 3
const STUN_RANGE := 3.0
const STUN_SECONDS := 4.5
const SELF_SHOCK := 15
const POOL_SHOCK := 60
const CLAW_DAMAGE := 30
const STRIKE_WINDUP := 0.6
const CURRENT_SECONDS := 3.0
const LEVER_REST := 8.0
const BURN_WARNING := 3.0
## Alcance do barulho: parado, devagar (Ctrl), andando, correndo, tiro.
const NOISE_SNEAK := 3.0
const NOISE_WALK := 14.0
const NOISE_SPRINT := 30.0
const NOISE_SHOT := 45.0

const STAGE_TITLES := ["Quem sumiu?", "O que é isso?", "Onde ele dorme?"]
const STAGE_PLACES := ["recepção e ala oeste", "ala leste", "subsolo"]
const STAGE_GOALS := [
	"ligar o quadro da ala oeste e reunir as provas",
	"ligar o quadro da ala leste e reunir as provas",
	"ligar o quadro do subsolo e reunir as provas",
]
const STAGE_OPENED := [
	"A ala oeste respira de novo. A grade da ala leste destravou.",
	"Duas alas acesas. A grade da rampa para o subsolo destravou.",
	"Vocês sabem onde ele dorme e como acaba. Levem o cabo até a água.",
]
## Nove provas, três por etapa, na ordem de HospitalMap.clue_points.
const PROOFS := [
	{"name": "livro de admissão",
		"text": "Recepção — livro de admissão, este ano: a ala infantil reaberta em março. Em abril, três baixas sem alta: o vigia Otávio, a enfermeira Célia e um pedreiro."},
	{"name": "prancheta da obra",
		"text": "Ala oeste — prancheta da obra: “Porão alagado outra vez. O pedreiro jura que alguém anda por dentro dos canos.”"},
	{"name": "gravador do vigia",
		"text": "Ala oeste — fita do vigia: “Ele só vem no escuro. Com a luz acesa ele fica na porta, olhando, e não entra.”"},
	{"name": "desenhos na parede",
		"text": "Ala leste — desenhos de criança, todos iguais: um homem sem pele na cabeça, dentro de uma banheira."},
	{"name": "diário da enfermeira-chefe",
		"text": "Ala leste — diário de 1964: “Inventei o Cabeça-Crua para eles calarem. Disse que mora no porão e ouve quem faz barulho na água.”"},
	{"name": "prontuários",
		"text": "Ala leste — prontuários de 1964: onze crianças com o mesmo sintoma, pararam de dormir. Todas descrevem o mesmo rosto, com detalhes que ninguém contou."},
	{"name": "armário arranhado",
		"text": "Subsolo — armário arranhado por dentro. Alguém pequeno se escondeu aqui e ficou ouvindo a água."},
	{"name": "manual do gerador",
		"text": "Gerador — manual, anotado à mão: “Aterramento da hidroterapia rompido. NUNCA ligar o quadro com alguém dentro da água.”"},
	{"name": "avental de Célia",
		"text": "Hidroterapia — o avental de Célia na borda, o crachá ainda preso. A água em volta está morna."},
]
const ITEM_INFO := {
	EMF: ["leitor EMF", "Aponta provas; o frio denuncia a criatura"],
	SHOTGUN: ["espingarda de sal", "Só a espanta; o estrondo chama atenção"],
	LAMP: ["lanterna", "Ilumina, mas não espanta nada"],
	STUN: ["arma de choque", "Paralisa de perto; não use dentro da água funda"],
	CABLE: ["cabo de força", "Leva a corrente do gerador até a água"],
	FUSES: ["fusíveis", "Religam os quadros das alas"],
}
const VICTORY := "O Cabeça-Crua parou de se mexer antes de a água parar de chiar.\nNinguém mais precisa acreditar nele. No quadro de força, um selo VF-17 colado este ano."
const DEFEAT := "A luz apagou ala por ala. O São Lázaro continua aberto para visitas."
const FIELD_GUIDE := "WASD mover · Shift correr · Ctrl andar sem barulho · mouse olhar\nClique pega/devolve na maleta · E reabastece\nSegure Q: roda de equipamento (ou 1–3) · F lanterna\n[E] no quadro de força instala um fusível · [E] investiga\nEle ouve a água e não entra em sala acesa\nArma de choque paralisa; cabo na água e alavanca do gerador matam\nTab/J dossiê de campo · Esc abrir ou fechar este menu"

var map: HospitalMap
var creature: Node3D
var body: RawheadBody
var ai := RawheadAI.new()
var clues: Array = [false, false, false, false, false, false, false, false, false]
var powered: Array = [false, false, false]
var doors: Array = [false, false]
var cable_placed := false
var _seen_clues := {}
var _current_left := 0.0
var _lever_wait := 0.0
var _burn_wait := 55.0
var _burn_panel := -1
var _burn_left := 0.0
var _flicker_panel := -1
var _flicker_left := 0.0
var _strike_left := 0.0
var _strike_target := 0
var _strike_pose := 0.0
var _attack_wait := 0.0
var _noise_at: Dictionary = {}
var _noise_clock := 0.0
var _sync_wait := 0.0
var _snapshot := Vector3.ZERO
var _last_at := Vector3.ZERO
var _speed := 0.0
var _hidden := false
var _stunned := false
var _screech_player: AudioStreamPlayer3D
var _pipe_player: AudioStreamPlayer3D
var _hum: AudioStreamPlayer3D


func case_title() -> String:
	return CASE_TITLE


func case_location() -> String:
	return CASE_LOCATION


func trunk_slots() -> Array:
	return [EMF, SHOTGUN, LAMP, STUN, CABLE, FUSES]


func starting_supplies() -> Array:
	return [0, 0, 0, 0]


func item_name(slot: int) -> String:
	return ITEM_INFO[slot][0] if ITEM_INFO.has(slot) else str(slot)


func item_hint(slot: int) -> String:
	return ITEM_INFO[slot][1] if ITEM_INFO.has(slot) else ""


func _item_note(slot: int) -> String:
	var items: Array = supplies[multiplayer.get_unique_id()]
	match slot:
		SHOTGUN: return "%d cartuchos de sal" % items[S_LOADED]
		STUN: return "Cargas: %d" % items[S_STUN]
		FUSES: return "Fusíveis: %d" % items[S_FUSES]
	return ""


func _build_case() -> void:
	map = HospitalMap.new()
	map.name = "Map"
	add_child(map)
	ai.setup(case_seed)
	ai.room = HospitalMap.WARD_A
	creature = Node3D.new()
	creature.name = "Rawhead"
	creature.position = HospitalMap.DRAINS[HospitalMap.WARD_A]
	_snapshot = creature.position
	_last_at = creature.position
	add_child(creature)
	body = RawheadBody.new()
	creature.add_child(body)
	_screech_player = Audio.spatial(creature, Audio.clip("res://assets/audio/ghost.ogg"), 1.0, 30.0,
		Vector3.UP, &"Ghost", 3.0, 6.0)
	_pipe_player = Audio.spatial(self, Audio.clip("res://assets/audio/items/draw_liquid.ogg"), 6.0, 30.0,
		Vector3.ZERO, &"Ambience", 2.0, 6.0)
	_hum = Audio.spatial(self, Audio.loop(Audio.clip("res://assets/audio/power_hum.ogg")), -8.0, 22.0,
		Vector3(-12, 0, -42), &"Ambience")


func _after_ready() -> void:
	hud.set_field_guide(FIELD_GUIDE)
	_show_notice("Hospital São Lázaro. Sem energia e com água no porão. Peguem até 3 itens na maleta.")


# --- progresso ---

func stage_count(stage: int) -> int:
	var count := 0
	for i in range((stage - 1) * 3, stage * 3):
		count += 1 if clues[i] else 0
	return count


## A etapa avança quando a grade dela abre.
func current_stage() -> int:
	if not doors[0]:
		return 1
	return 3 if doors[1] else 2


func solved() -> bool:
	return clues.all(func(found: bool) -> bool: return found)


func lit_rooms() -> Array:
	var lit := [false, false, false, false, false, false, false]
	for panel in range(powered.size()):
		if powered[panel]:
			for room: int in HospitalMap.PANEL_ROOMS[panel]:
				lit[room] = true
	return lit


func in_pool(at: Vector3) -> bool:
	return HospitalMap.room_of(at) == HospitalMap.POOL and at.y < HospitalMap.POOL_SURFACE and at.z < -34.6


## Submerso na piscina: só as ondulações o denunciam.
func submerged() -> bool:
	return ai.room == HospitalMap.POOL and ai.state != RawheadAI.State.STUNNED and _strike_pose <= 0.0


func _clue_targets() -> Array[Vector3]:
	return map.clue_points


func _aimed_clue(origin: Vector3, aim: Vector3) -> int:
	var targets := _clue_targets()
	for i in range(targets.size()):
		if not clues[i] and _aims_at(origin, aim, targets[i], 3.0, 0.7):
			return i
	return -1


func _aimed_panel(origin: Vector3, aim: Vector3) -> int:
	for i in range(HospitalMap.PANELS.size()):
		if _aims_at(origin, aim, HospitalMap.PANELS[i], 3.0, 0.7):
			return i
	return -1


func _aims_at_lever(origin: Vector3, aim: Vector3) -> bool:
	return _aims_at(origin, aim, HospitalMap.LEVER_AT, 3.0, 0.6)


func _aims_at_water(origin: Vector3, aim: Vector3) -> bool:
	return not cable_placed and _aims_at(origin, aim, HospitalMap.SOCKET_AT, 3.6, 1.2)


func _creature_in_sight(origin: Vector3, aim: Vector3, distance: float) -> bool:
	if ai.hidden():
		return false
	for height: float in [1.2, 0.6]:
		if _aims_at(origin, aim, creature.position + Vector3.UP * height, distance, 0.9):
			return true
	return false


# --- ações (só no anfitrião) ---

func _case_action(id: int, kind: int, slot: int, aim: Vector3) -> void:
	var origin: Vector3 = (hunters[id] as Hunter).head.global_position
	if kind == ACT_ATTACK:
		match slot:
			SHOTGUN: _shoot(id, origin, aim)
			STUN: _stun(id, origin, aim)
			CABLE:
				if _aims_at_water(origin, aim):
					_lay_cable(id)
			FUSES:
				var panel := _aimed_panel(origin, aim)
				if panel >= 0:
					_fit_fuse(id, panel)
	elif kind == ACT_USE:
		_use(id, origin, aim)


func _use(id: int, origin: Vector3, aim: Vector3) -> void:
	var clue := _aimed_clue(origin, aim)
	if clue >= 0:
		var stage := clue / 3 + 1
		if stage > current_stage():
			_notify(id, "Isto ainda não faz sentido. Acendam a ala anterior.")
			return
		clues[clue] = true
		_notify(id, "Registrado: %s (%d/3 — %s)" % [PROOFS[clue].name, stage_count(stage), STAGE_TITLES[stage - 1]])
		_check_stages()
		_send_state()
		return
	var panel := _aimed_panel(origin, aim)
	if panel >= 0:
		_fit_fuse(id, panel)
	elif _aims_at_lever(origin, aim):
		_pull_lever(id)
	elif _aims_at_water(origin, aim):
		_lay_cable(id)


func _check_stages() -> void:
	if not doors[0] and stage_count(1) == 3 and powered[0]:
		doors[0] = true
		_notify_all(STAGE_OPENED[0])
	if doors[0] and not doors[1] and stage_count(2) == 3 and powered[1]:
		doors[1] = true
		_notify_all(STAGE_OPENED[1])
	if solved() and powered[2]:
		_notify_all(STAGE_OPENED[2])


func _fit_fuse(id: int, panel: int) -> void:
	if powered[panel]:
		_notify(id, "Este quadro já está ligado.")
		return
	if not FUSES in loadout[id] or supplies[id][S_FUSES] <= 0:
		_notify(id, "Falta um fusível. Há uma caixa no porta-malas.")
		return
	supplies[id][S_FUSES] -= 1
	powered[panel] = true
	_play_gesture.rpc(id, &"pickup")
	_panel_click.rpc(HospitalMap.PANELS[panel])
	_notify(id, "Quadro ligado. Ele não entra onde há luz.")
	_check_stages()
	_send_state()


func _lay_cable(id: int) -> void:
	if not CABLE in loadout[id]:
		_notify(id, "Um cabo de força levaria a corrente até aqui.")
		return
	cable_placed = true
	_play_gesture.rpc(id, &"pickup")
	_notify_all("O cabo está na água. Atraiam-no para a hidroterapia e liguem o gerador de fora.")
	_send_state()


func _pull_lever(id: int) -> void:
	if _lever_wait > 0.0 or _current_left > 0.0:
		_notify(id, "O disjuntor ainda está quente. Esperem.")
	elif not cable_placed:
		_notify(id, "O gerador gira no vazio: falta o cabo na água da hidroterapia.")
	elif not powered[2]:
		_notify(id, "O gerador não parte sem o quadro do subsolo ligado.")
	else:
		_lever_wait = LEVER_REST
		_current_left = CURRENT_SECONDS
		_electrify.rpc()
		for other in peer_ids:
			if in_pool((hunters[other] as Hunter).position):
				_notify(other, "A corrente pegou você na água!")
				damage(other, POOL_SHOCK)
		if outcome != 0:
			return
		if ai.room == HospitalMap.POOL and not ai.hidden():
			if solved():
				outcome = 1
			else:
				ai.stun(STUN_SECONDS)
				_notify_all("Ele convulsionou e sobreviveu. Ainda há algo que não sabemos.")
		else:
			_notify_all("A corrente estalou na água vazia. Ele não estava lá.")
		_send_state()


func _shoot(id: int, origin: Vector3, aim: Vector3) -> void:
	var items: Array = supplies[id]
	if items[S_LOADED] <= 0:
		_notify(id, ShotgunAmmo.DRY_NOTICE if items[S_POCKET] == 0 else "Arma vazia. [R] recarrega.")
		_play_gesture.rpc(id, &"dry")
		return
	items[S_LOADED] -= 1
	cooldown[id] = 0.85
	_play_attack.rpc(id, SHOTGUN)
	var hit := not submerged() and _creature_in_sight(origin, aim, 12.0)
	if hit:
		_spirit_hit.rpc(creature.position + Vector3.UP, id)
		ai.memory = 0.0
		ai.go(ai.dark_room(lit_rooms(), ai.room))
		_notify(id, "O sal só o espantou para os canos.")
	else:
		ai.hear(creature.position, (hunters[id] as Hunter).position, NOISE_SHOT, lit_rooms())
	_send_state()


func _stun(id: int, origin: Vector3, aim: Vector3) -> void:
	var items: Array = supplies[id]
	if items[S_STUN] <= 0:
		_notify(id, "Sem carga. Há mais no porta-malas.")
		return
	items[S_STUN] -= 1
	cooldown[id] = 1.1
	_play_stun.rpc(id)
	var hunter: Hunter = hunters[id]
	if _creature_in_sight(origin, aim, STUN_RANGE):
		_spirit_hit.rpc(creature.position + Vector3.UP, id)
		ai.stun(STUN_SECONDS)
		_strike_left = 0.0
		_notify(id, "Paralisado. Afastem-se ou levem-no para a água.")
	if in_pool(hunter.position):
		_notify(id, "A água conduz: você levou o choque junto.")
		damage(id, SELF_SHOCK)
	if outcome == 0:
		_send_state()


# --- atualização ---

func _update_case(delta: float) -> void:
	map.follow(local_hunter.camera.global_position)
	local_hunter.water_drag = _drag(local_hunter.position)
	_strike_pose = maxf(0.0, _strike_pose - delta * 1.6)
	_current_left = maxf(0.0, _current_left - delta)
	_flicker_left = maxf(0.0, _flicker_left - delta)
	map.arc.visible = _current_left > 0.0
	map.arc.light_energy = randf_range(1.0, 7.0) if _current_left > 0.0 else 0.0
	if _flicker_panel >= 0:
		var on: bool = _flicker_left > 0.0 and powered[_flicker_panel]
		map.set_powered(_flicker_panel, powered[_flicker_panel], randf_range(0.1, 1.0) if on else 1.0)
		if not on:
			_flicker_panel = -1
	if multiplayer.is_server():
		_update_server(delta)
	else:
		creature.position = creature.position.lerp(_snapshot, 1.0 - exp(-13.0 * delta))
	_animate(delta)


func _drag(at: Vector3) -> float:
	var room := HospitalMap.room_of(at)
	if room < 0:
		return 1.0
	return 0.68 if in_pool(at) else 0.9


func _update_server(delta: float) -> void:
	_attack_wait = maxf(0.0, _attack_wait - delta)
	_lever_wait = maxf(0.0, _lever_wait - delta)
	if outcome != 0:
		return
	ai.aggression = current_stage() - 1
	var lit := lit_rooms()
	_listen(delta, lit)
	var preys: Array[Dictionary] = []
	for id in peer_ids:
		if health[id] > 0:
			var at: Vector3 = (hunters[id] as Hunter).position
			var room := HospitalMap.room_of(at)
			if room >= 0 and not lit[room]:
				preys.append({"at": at, "id": id})
	ai.pace = creature_pace()
	creature.position = ai.advance(delta, creature.position, preys, lit)
	match ai.cue:
		RawheadAI.Cue.GURGLE:
			_gurgle.rpc(HospitalMap.DRAINS[ai.destination])
		RawheadAI.Cue.EMERGE:
			_gurgle.rpc(creature.position)
		RawheadAI.Cue.SCARE:
			_screech.rpc(1.3)
			_notify_all("Algo sem pele olhou para vocês e sumiu pelo ralo.")
	_strike(delta, preys)
	_burn_fuses(delta)
	_sync_wait += delta
	if _sync_wait >= 0.08:
		_sync_wait = 0.0
		_hidden = ai.hidden()
		_stunned = ai.state == RawheadAI.State.STUNNED
		_update_creature.rpc(creature.position, _hidden, _stunned, ai.room)


## Mede o barulho de cada caçador pela velocidade na água.
func _listen(delta: float, lit: Array) -> void:
	_noise_clock += delta
	if _noise_clock < 0.3:
		return
	for id in peer_ids:
		var at: Vector3 = (hunters[id] as Hunter).position
		if health[id] > 0 and _noise_at.has(id):
			var speed: float = Vector2(at.x - _noise_at[id].x, at.z - _noise_at[id].z).length() / _noise_clock
			var loud := 0.0
			if speed > 4.6:
				loud = NOISE_SPRINT
			elif speed > 2.3:
				loud = NOISE_WALK
			elif speed > 0.4:
				loud = NOISE_SNEAK
			if loud > 0.0:
				ai.hear(creature.position, at, loud, lit)
		_noise_at[id] = at
	_noise_clock = 0.0


func _strike(delta: float, preys: Array[Dictionary]) -> void:
	if ai.aggression == 0 or ai.hidden() or ai.state == RawheadAI.State.STUNNED:
		_strike_left = 0.0
		return
	if _strike_left > 0.0:
		_strike_left -= delta
		if _strike_left > 0.0:
			return
		for prey in preys:
			if int(prey.id) == _strike_target and creature.position.distance_to(prey.at) < RawheadAI.STRIKE_RANGE + 0.35:
				_attack_wait = creature_rest(2.2)
				creature_damage(_strike_target, CLAW_DAMAGE)
				if outcome == 0:
					ai.memory = 0.0
					ai.go(ai.dark_room(lit_rooms(), ai.room))
		return
	if _attack_wait > 0.0:
		return
	for prey in preys:
		if HospitalMap.room_of(prey.at) == ai.room and creature.position.distance_to(prey.at) <= RawheadAI.STRIKE_RANGE:
			_strike_left = STRIKE_WINDUP
			_strike_target = int(prey.id)
			_telegraph.rpc()
			return


## Com gente numa ala acesa há tempo, um fusível estala e queima.
func _burn_fuses(delta: float) -> void:
	if ai.aggression == 0 or cable_placed:
		return
	if _burn_panel >= 0:
		_burn_left -= delta
		if _burn_left <= 0.0:
			powered[_burn_panel] = false
			_burn_panel = -1
			_notify_all("Um fusível queimou. A ala ficou escura.")
			_send_state()
		return
	_burn_wait -= delta
	if _burn_wait > 0.0:
		return
	_burn_wait = ai.rng.randf_range(45.0, 75.0)
	for panel in range(powered.size()):
		if not powered[panel]:
			continue
		for id in peer_ids:
			if health[id] > 0 and HospitalMap.room_of((hunters[id] as Hunter).position) in HospitalMap.PANEL_ROOMS[panel]:
				_burn_panel = panel
				_burn_left = BURN_WARNING
				_warn_burn.rpc(panel)
				return


func _animate(delta: float) -> void:
	var motion := creature.position - _last_at
	_last_at = creature.position
	var flat := Vector2(motion.x, motion.z).length()
	if flat > 1.5:
		flat = 0.0
		motion = Vector3.ZERO
	_speed = lerpf(_speed, minf(flat / maxf(delta, 0.0001), 5.0), 1.0 - exp(-8.0 * delta))
	if flat > 0.005:
		creature.rotation.y = rotate_toward(creature.rotation.y, atan2(-motion.x, -motion.z), 8.0 * delta)
	body.animate(delta, _speed, _strike_pose, _stunned)
	var under := ai.room == HospitalMap.POOL and not _stunned and _strike_pose <= 0.0
	body.visible = not _hidden and not under
	# Debaixo d'água ou a caminho pelo cano: só a água mexendo.
	map.ripples.visible = outcome == 0 and (_hidden or under)
	map.ripples.position = Vector3(creature.position.x, HospitalMap.water_surface(ai.room) + 0.02, creature.position.z)


func _threat_position() -> Vector3:
	return Vector3(0, -100, 0) if _hidden else creature.position + Vector3.UP


func _emf_distance(at: Vector3) -> float:
	var stage := current_stage()
	var distance := INF
	for i in range((stage - 1) * 3, stage * 3):
		if not clues[i]:
			distance = minf(distance, at.distance_to(_clue_targets()[i]) * 0.8)
	return distance


# --- suprimentos, estado e HUD ---

func _refill(id: int, bag: Array) -> void:
	var items: Array = supplies[id]
	if SHOTGUN in bag:
		items[S_LOADED] = ShotgunAmmo.CHAMBER
		items[S_POCKET] = spare_shells()
	if STUN in bag:
		items[S_STUN] = stock(STUN_STOCK)
	if FUSES in bag:
		items[S_FUSES] = FUSE_STOCK


func _case_state() -> Dictionary:
	return {"clues": clues, "powered": powered, "doors": doors, "cable": cable_placed}


func _apply_case_state(state: Dictionary) -> void:
	var found: Array = state.clues
	for i in range(found.size()):
		if found[i] and not _seen_clues.has(i):
			_seen_clues[i] = true
			hud.flag_clue()
	clues = found.duplicate()
	powered = (state.powered as Array).duplicate()
	doors = (state.doors as Array).duplicate()
	cable_placed = state.cable
	for panel in range(powered.size()):
		map.set_powered(panel, powered[panel])
	for number in [1, 2]:
		map.set_door(number, doors[number - 1])
	map.cable.visible = cable_placed
	if powered[2] and _hum.stream != null and not _hum.playing:
		_hum.play()
	elif not powered[2]:
		_hum.stop()


func _case_prompt() -> String:
	var origin := local_hunter.head.global_position
	var aim := -local_hunter.head.global_basis.z
	var bag: Array = loadout.get(multiplayer.get_unique_id(), [])
	var clue := _aimed_clue(origin, aim)
	if clue >= 0:
		return "[E] Registrar " + PROOFS[clue].name
	var panel := _aimed_panel(origin, aim)
	if panel >= 0 and not powered[panel]:
		return "[E] Instalar fusível" if FUSES in bag else "Quadro sem fusível."
	if _aims_at_lever(origin, aim):
		return "[E] Ligar o gerador"
	if _aims_at_water(origin, aim):
		return "[E] Soltar o cabo na água" if CABLE in bag else "Água parada. Falta um cabo de força."
	return ""


func _case_journal() -> Array:
	var notes := PackedStringArray()
	if outcome == 0 and not solved():
		var stage := current_stage()
		notes.append("Objetivo: %s (%s)." % [STAGE_GOALS[stage - 1], STAGE_PLACES[stage - 1]])
	for i in range(PROOFS.size()):
		if clues[i]:
			notes.append(PROOFS[i].text)
	var deduction := PackedStringArray()
	for stage in range(1, 4):
		if stage > current_stage():
			deduction.append("ETAPA %d — trancada" % stage)
		else:
			deduction.append("ETAPA %d — %s  (%d/3)" % [stage, STAGE_TITLES[stage - 1].to_upper(), stage_count(stage)])
	var ritual := "Ainda não sabemos como acabar com ele. A luz o mantém fora; o choque o paralisa."
	if solved():
		ritual = "Cabo na água da hidroterapia, quadro do subsolo ligado, ele lá dentro e ninguém mais: puxem a alavanca do gerador."
	if outcome != 0:
		ritual = _result_text(outcome == 1)
	var transcript := "DIÁRIO DE CAMPO\n%s • %s\n\n%s\n\n%s\n\n%s" % [CASE_TITLE, CASE_LOCATION,
		"\n\n".join(notes), "\n".join(deduction), ritual]
	return [transcript, "\n\n".join(notes) if not notes.is_empty() else "Nenhuma pista registrada.",
		"\n".join(deduction), ritual]


func _result_text(won: bool) -> String:
	return VICTORY if won else DEFEAT


# --- RPCs ---

@rpc("authority", "call_remote", "unreliable_ordered")
func _update_creature(at: Vector3, hidden: bool, stunned: bool, room: int) -> void:
	_snapshot = at
	if _hidden and not hidden:
		creature.position = at
	_hidden = hidden
	_stunned = stunned
	ai.room = room


@rpc("authority", "call_local", "reliable")
func _screech(pitch: float) -> void:
	if outcome == 0 and _screech_player.stream != null:
		_screech_player.pitch_scale = pitch
		_screech_player.play()


@rpc("authority", "call_local", "reliable")
func _telegraph() -> void:
	_strike_pose = 1.0
	_screech(0.55)


@rpc("authority", "call_local", "reliable")
func _gurgle(at: Vector3) -> void:
	_pipe_player.position = at
	if _pipe_player.stream != null:
		_pipe_player.pitch_scale = randf_range(0.45, 0.65)
		_pipe_player.play()


@rpc("authority", "call_local", "reliable")
func _warn_burn(panel: int) -> void:
	_flicker_panel = panel
	_flicker_left = BURN_WARNING
	_show_notice("Os fusíveis estalam…")


@rpc("authority", "call_local", "reliable")
func _panel_click(at: Vector3) -> void:
	ItemAudio.play_at(self, "tape_clunk", at, 2.0, 25.0, 0.7)


@rpc("authority", "call_local", "reliable")
func _electrify() -> void:
	_current_left = CURRENT_SECONDS
	ItemAudio.play_at(self, "flare_strike", Vector3(4, -0.6, -40), 6.0, 45.0, 0.45)


@rpc("authority", "call_local", "reliable")
func _play_stun(id: int) -> void:
	var hunter: Hunter = hunters[id]
	if hunter.is_local:
		hunter.equipment_view.fire_stun()
	else:
		hunter.play_gesture(&"flare")
	ItemAudio.play_at(self, "flare_strike", hunter.position + Vector3.UP, -4.0, 18.0, 1.8)
