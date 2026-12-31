## Uma noite na Fazenda: junta o diretor (farm_hunt.gd), a rede da B4 (hunt_sync.gd), o
## corpo do fantasma, a captura e o ritual. O anfitrião decide; os dois desenham. Nasce
## ao anoitecer e some de manhã. Filho do caso, com o mesmo nome nos dois computadores.
extends Node3D

const Map := preload("res://scripts/cases/fazenda/farm_map.gd")
const Stage := preload("res://scripts/cases/fazenda/farm_stage.gd")
const Hunt := preload("res://scripts/cases/fazenda/farm_hunt.gd")
const Props := preload("res://scripts/cases/fazenda/farm_props.gd")
const Texts := preload("res://scripts/cases/fazenda/farm_night_texts.gd")
const Ghost := preload("res://scripts/ai/profiles/ghost.gd")
const Sync := preload("res://scripts/ai/hunt_sync.gd")
const Brain := preload("res://scripts/ai/creature_brain.gd")
const Captivity := preload("res://scripts/ai/captivity.gd")
const CreatureView := preload("res://scripts/ai/creature_view.gd")
const GrabHands := preload("res://scripts/ai/grab_hands.gd")
const MemoryWorld := preload("res://scripts/ai/memory_world.gd")
const Hunter := preload("res://scripts/hunter.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const CharacterAnimator := preload("res://scripts/character_animator.gd")
const Audio := preload("res://scripts/case_audio.gd")
const ItemAudio := preload("res://scripts/item_audio.gd")
const ItemFx := preload("res://scripts/item_fx.gd")

const SHOTGUN := 2
const IRON := 3
const SALT := 4
## Munição, na ordem que a HUD lê: na arma, punhados de sal, nada, no bolso.
const LOADED := 0
const HANDFULS := 1
const SPARE := 3
const SHOT_REACH := 15.0
const SHOT_ANGLE := 9.0
const IRON_REACH := 2.7
const IRON_ANGLE := 48.0
const SALT_REACH := 4.0
const SALT_ANGLE := 28.0

## Segundos de sal na porta do covil, se o quadro acertou.
const SEAL_SECONDS := 150.0
const LOG_SECONDS := 30.0
const ARMFUL := 3
const FUEL_MOST := 120.0
## Antes de o corpo chegar, o fogo gasta pouco.
const EMBER_RATE := 0.2
const WIND_RATE := 0.6
const THAW := 60.0
const THAW_SOLO := 45.0
const LAY_REACH := 2.1
const GUST_FIRST := 7.0
const GUST_GAP := Vector2(9, 15)
const SHARE_EVERY := 0.5
const TIMES := {"light": 4.0, "unlock": 2.0, "boards": 6.0, "coffin": 5.0, "rescue": 3.4, "feed": 0.5}
const MARKED_SECONDS := 3.0

## Arquivo, volume e tom; "/" é som do jogo e "@", da Fazenda. Mesma tabela da área de teste da B4.
const SOUNDS := {
	&"slam": ["slam", 4.0, 1.0], &"creak": ["/creak", 0.0, 1.0], &"drag": ["drag", 2.0, 1.0], &"wood": ["/knock", -4.0, 1.2],
	&"flame": ["breath_curious", -2.0, 1.5], &"voice": ["breath_afraid", 0.0, 0.8], &"hand": ["hand", 4.0, 1.0], &"touch": ["hand", -3.0, 0.8],
	&"chair": ["/creak", -4.0, 1.4], &"rattle": ["/iron", -4.0, 0.7], &"rage": ["scream", 5.0, 1.0], &"warn": ["warn", 4.0, 1.0],
	&"swing": ["swing", 4.0, 1.0], &"body": ["body", 5.0, 1.0], &"knock": ["knock", 6.0, 1.0], &"gust": ["gust", 6.0, 1.0],
	&"bulb": ["bulb", -8.0, 1.0], &"grab": ["grab", 6.0, 1.0], &"salt": ["hurt_salt", 5.0, 1.0], &"iron": ["hurt_iron", 5.0, 1.0],
	&"release": ["release", 6.0, 1.0], &"breath": ["breath_curious", 2.0, 0.9], &"nudge": ["/creak", -6.0, 0.8],
	&"crack": ["@ice_crack", 6.0, 1.0], &"boards": ["@board_1", 1.0, 1.0], &"boards_off": ["@board_2", 3.0, 1.0], &"window": ["@window_burst", 5.0, 1.0],
	&"shut": ["@window_shut", 0.0, 1.0], &"key": ["@key_turn", 0.0, 1.0], &"log": ["@log_on", 0.0, 1.0], &"out": ["@fire_out", 2.0, 1.0], &"barn": ["@barn_door", 3.0, 1.0],
}
const ENDING_SOUNDS := {&"sit_fire": &"chair", &"banish_dissolve": &"release"}
const VOICES := ["breath_curious", "breath_irritated", "breath_furious", "breath_afraid"]

var case: Node3D
var run: Node
var map: Map
var props: Props
var stage := Stage.new()
var hunt := Hunt.new()
var sync := Sync.new()
var hands := GrabHands.new()
var memory := MemoryWorld.new()
var ghost: CreatureView
## O que é desta casa e muda na noite, igual nos dois.
var state := {"wood": {}, "kitchen": false, "unlocked": false, "boards": [false, false, false], "mark": -1, "coffin": false,
	"lit": false, "fuel": 0.0, "thaw": 0.0, "laid": false, "open": [], "salted": "", "sealed": "", "lamps": [false, false],
	"ammo": [0, 0, 0, 0], "doors": [], "over": false}
var captures := 0
var _me := 1
var _host := true
var _theater: Node3D
var _memory_env := Environment.new()
var _bodies: Dictionary = {}
var _animators: Dictionary = {}
var _streams: Dictionary = {}
var _last_at: Dictionary = {}
var _pace: Dictionary = {}
var _hum: AudioStreamPlayer
var _veil: ColorRect
var _grab_light: OmniLight3D
var _rescuing := false
var _grabbed := false
var _shake := 0.0
var _step := 0
var _voice_wait := 5.0
var _last_state := -1
var _last_clip := &""
var _said: Dictionary = {}
var _names := 0.0
var _share_wait := 0.0
var _gust_wait := GUST_FIRST
var _lifted := false
var _salt_open := 0.0
var _iron_hits := 0
var _doors_before: Array = []
var _dropped: Array = []
var _stopped := false


func _ready() -> void:
	name = "Night%d" % run.campaign.night
	_me = multiplayer.get_unique_id()
	_host = multiplayer.is_server()
	map = case.map
	props = case.props
	stage.build(map, case.lair)
	hunt.setup(Ghost.new(), stage, run.campaign.state.case_seed * 13 + run.campaign.night)
	sync.name = "HuntSync"
	add_child(sync)
	_build_view()
	stage.changed.connect(_on_stage)
	sync.cue.connect(_play)
	sync.event.connect(_on_event)
	if _host:
		_set_table()
		for peer: int in run.campaign.peers:
			join(peer)
	sync.setup(hunt, stage)
	hunt.unsealed.connect(_on_unsealed)
	case.inv.effect.connect(_on_effect)
	props.thaw_seals(true)
	_draw_state()
	if _host:
		run.use_hunt(hunt)
		run.hunt.ending = _ending
		hunt.sealed = SEAL_SECONDS if state.sealed == case.lair else 0.0
		_cue(&"crack", stage.to_stage(map.frost.barn.global_position))
	else:
		_ask_state.rpc_id(1)


## O que o dia deixou pronto.
func _set_table() -> void:
	var stock: Dictionary = run.campaign.state.supplies
	var board: Dictionary = run.link.conclusions()
	var helps := func(who: String) -> bool: return case.inv.found.has("help_" + who)
	var shells := int(stock.get("cartuchos", 2))
	state.ammo = [mini(6, shells), int(stock.get("sal", 2)) + (2 if helps.call("norberto") else 0), 0, maxi(0, shells - 6)]
	state.kitchen = helps.call("caio")
	state.lamps = [helps.call("caio"), helps.call("norberto")]
	for i in range(2):
		stage.lights[i].on = state.lamps[i]
	if String(board.get("lair", "")) in Map.LAIRS:
		state.sealed = board.lair
	if board.get("extra", "") == "porch":
		state.mark = case.grave_spot
	stage.set_door(stage.index.front, false)
	for id: String in case.lair_doors():
		stage.set_door(stage.index[id], false)
	_bar_doors()


func _ending() -> Dictionary:
	return case.ending()


# --- quem está na noite ---

func join(peer: int) -> void:
	if not _host or not sync._prey(peer).is_empty() or not case.hunters.has(peer):
		return
	var prey := Sync.new_prey(peer, stage.to_stage(case.hunters[peer].global_position))
	hunt.hunters.append(prey)


## Chamado antes de o corpo dele sair de cena; a campanha avisa o diretor depois.
func part(peer: int) -> void:
	for prey in hunt.hunters.duplicate():
		if prey.id == peer:
			hunt.hunters.erase(prey)
	hunt.captivity.held.erase(peer)
	sync.view.held.erase(peer)
	(state.wood as Dictionary).erase(peer)


func stop() -> void:
	_stopped = true
	set_process(false)
	hide()
	if _host:
		run.drop_hunt()
	_leave_memory()
	_end_grab()
	for peer: int in case.hunters:
		var hunter: Hunter = case.hunters[peer]
		hunter.visible = not case.world.is_seated(peer)
		if hunter.captive in [&"memory", &"hidden", &"grabbed", &"gone"]:
			hunter.set_captive(&"")
		hunter.lamp_fault = 1.0
	hands.queue_free()
	for id: String in state.open:
		_swing(id, false)
	for id: String in props._salt.keys():
		props.salt(id, false)
	for i in range(3):
		props.open_boards(i, false)
	props.mark_boards(-1)
	props.open_coffin(false)
	props.kitchen_log.hide()
	for i in range(2):
		props.set_lamp(i, false)
	props.thaw_seals(false)
	case.inv.creature_at = Vector3.INF


# --- laço ---

func _physics_process(delta: float) -> void:
	if _host:
		_feel(delta)
		_household(delta)
	sync.tick(delta)
	if _stopped:
		return
	if _host and state.laid and not hunt.over:
		_siege(delta)
	for prey in hunt.hunters:
		case.health[prey.id] = prey.health
	_share_wait -= delta
	if _host and _share_wait <= 0.0:
		_share_wait = SHARE_EVERY
		_share()


## A criatura percebe a dupla pelos corpos do mundo, no anfitrião.
func _feel(delta: float) -> void:
	hunt.seated.clear()
	for prey in hunt.hunters:
		var hunter: Hunter = case.hunters.get(prey.id)
		if hunter == null:
			continue
		if case.world.is_seated(prey.id):
			hunt.seated[prey.id] = true
		var here := hunter.global_position
		var moved: float = (here - (_last_at.get(prey.id, here) as Vector3)).length()
		_last_at[prey.id] = here
		var pace: float = lerpf(_pace.get(prey.id, 0.0), 0.0 if moved > 2.0 else moved / delta, minf(1.0, delta * 8.0))
		_pace[prey.id] = pace
		if prey.hidden < 0:
			prey.at = stage.to_stage(here)
		var ahead := -hunter.global_basis.z
		prey.ahead = Vector3(ahead.x, 0, ahead.z).normalized()
		prey.lit = hunter.lamp.visible and prey.free
		prey.moving = pace > 0.4
		prey.noise = 16.0 if pace > 5.0 else (6.0 if pace > 2.2 else 0.0)
		prey.searching = prey.free and not prey.moving and stage.room_of(prey.at) >= 0 and Engine.get_physics_frames() % 1200 < 700
		var carries: bool = case.inv.has_item(prey.id, "key") or case.inv.puzzle.held(prey.id) == "corpse"
		prey.touching = 0 if carries or stage.room_name(prey.at) == case.lair else -1
	# A chave e o corpo são dele: quem os leva é o preferido.
	for i in range(2):
		stage.own[i].holder = 0
		for prey in hunt.hunters:
			if (case.inv.has_item(prey.id, "key") if i == 0 else case.inv.puzzle.held(prey.id) == "corpse"):
				stage.own[i].holder = prey.id
				stage.own[i].at = prey.at
				stage.own[i].home = prey.at
	case.inv.creature_mood = hunt.mood()


## O que o caso confere sozinho: covil, corpo, fogo e objetos largados.
func _household(delta: float) -> void:
	if hunt.over:
		return
	for prey in hunt.hunters:
		if prey.free and stage.room_name(prey.at) == case.lair:
			hunt.release()
			hunt.report(&"lair_found", prey.id, prey.at)
	var carrier: int = case.inv.puzzle.carried.get("corpse", 0)
	if carrier != 0 and not _lifted:
		_lifted = true
		hunt.report(&"corpse_lifted", carrier)
	if _lifted and carrier == 0 and not state.laid:
		var spot := stage.to_stage(case.inv.puzzle.placed.corpse[0])
		if spot.distance_to(Stage.HEARTH) < LAY_REACH:
			state.laid = true
			# Entre a poltrona e a pedra da lareira só há um jeito de deitá-lo.
			case.inv.puzzle.placed["corpse"] = [map.at(Stage.HEARTH.x, Stage.HEARTH.z, 0.02, Map.FLOOR), 0.0]
			case.inv.push()
			_gust_wait = GUST_FIRST
			_share()
	elif state.laid and carrier != 0:
		state.laid = false
		_share()
	if state.lit:
		var wind := entries_open().size() if state.laid else 0
		state.fuel = maxf(0.0, state.fuel - delta * ((1.0 if state.laid else EMBER_RATE) + WIND_RATE * wind))
		if state.fuel <= 0.0:
			state.lit = false
			_cue(&"out", Stage.HEARTH)
			_share()
	stage.fire = state.lit
	_watch_salt(delta)
	_watch_floor()


## Sal numa porta aberta não segura nada: é o que se vê quando o quadro disse "sal".
func _watch_salt(delta: float) -> void:
	var id: String = state.salted
	if id.is_empty() or not stage.index.has(id) or not stage.doors[stage.index[id]].open or hunt.act < 2:
		_salt_open = 0.0
		return
	_salt_open += delta
	if _salt_open > 4.0:
		_salt_open = -INF
		_wrong_way("salt", "salt_line")


## Prova que corrige a fraqueza errada do quadro, ainda nesta noite.
func _wrong_way(answer: String, proof: String) -> void:
	if case.inv.conclusion("weakness") == answer and not hunt.hunters.is_empty():
		case.inv.discover(proof, hunt.hunters[0].id)


## Itens largados: ele leva um, nunca o que é preciso para vencer.
func _watch_floor() -> void:
	var now: Array = case.inv.dropped.keys()
	if now == _dropped:
		return
	_dropped = now
	stage.loose.clear()
	for item: String in now:
		stage.loose.append({"at": stage.to_stage(case.inv.dropped[item]), "item": item, "essential": item in ["key", "crowbar", "lighter"], "stolen": false})


# --- o cerco ---

func entries() -> Array[String]:
	return Stage.ENTRIES.slice(0, 4 if hunt.hunters.size() < 2 else 6)


func entries_open() -> Array[String]:
	return Stage.ENTRIES.filter(func(id: String) -> bool:
		return stage.doors[stage.index[id]].open if Map.DOORS.has(id) else id in state.open)


func _siege(delta: float) -> void:
	if state.lit:
		state.thaw += delta
	if state.thaw >= thaw_needed():
		_banish()
		return
	_gust_wait -= delta
	if _gust_wait > 0.0:
		return
	_gust_wait = hunt.rng.randf_range(GUST_GAP.x, GUST_GAP.y)
	var closed := entries().filter(func(id: String) -> bool: return not id in entries_open() and id != state.salted)
	if closed.is_empty():
		return
	# Na segunda metade, o vento abre duas de uma vez.
	for i in range(2 if state.thaw > thaw_needed() * 0.5 and hunt.hunters.size() > 1 else 1):
		if closed.is_empty():
			break
		var id: String = closed.pop_at(hunt.rng.randi_range(0, closed.size() - 1))
		if Map.DOORS.has(id):
			stage.set_door(stage.index[id], true)
			_cue(&"gust", stage.doors[stage.index[id]].at)
		else:
			state.open.append(id)
			var w: Array = Map.WINDOWS[id]
			_cue(&"window", Vector3(w[0], 0, w[1]))
			_cue(&"gust", Vector3(w[0], 0, w[1]))
	_share()


func thaw_needed() -> float:
	return THAW_SOLO if hunt.hunters.size() < 2 else THAW


func _banish() -> void:
	# Quem estava preso acorda: não há mais quem o segure.
	for prey in hunt.hunters:
		if hunt.captivity.held.has(prey.id):
			var one: Dictionary = hunt.captivity.held[prey.id]
			hunt.captivity._release(prey, one.body, Captivity.AFTER_HEALTH, true)
	hunt.report(&"rite_done")
	state.over = true
	_share()


func _on_unsealed() -> void:
	if not _host:
		return
	state.sealed = ""
	_bar_doors()
	for id: String in case.lair_doors():
		stage.set_door(stage.index[id], true)
	_cue(&"slam", stage.doors[stage.index[case.lair_doors()[0]]].at)
	_share()


## Por onde ele não passa agora.
func _bar_doors() -> void:
	for id: String in stage.index:
		var i: int = stage.index[id]
		var closed: bool = not stage.doors[i].open
		stage.bar(i, closed and (id == "front" and not state.unlocked or id == state.salted or state.sealed == case.lair and id in case.lair_doors()))


# --- o que se faz com [E] ---

func prey() -> Dictionary:
	return sync._prey(_me)


func logs(peer: int) -> int:
	return int((state.wood as Dictionary).get(peer, 0))


## {do, id} do que está na mira, antes do que a investigação oferece.
func target(origin: Vector3, direction: Vector3) -> Dictionary:
	if int(prey().get("hidden", -1)) >= 0:
		return {"do": "leave", "id": ""}
	var best := {}
	var side := INF
	for entry: Dictionary in _offers():
		if not case.inv.sees(origin, direction, entry.at, entry.get("reach", 2.7), entry.get("radius", 0.5)):
			continue
		var offset: Vector3 = entry.at - origin
		var off := (offset - direction.dot(offset) * direction).length()
		if off < side:
			side = off
			best = {"do": entry.do, "id": entry.get("id", "")}
	return best


func _offers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for peer: int in sync.view.held:
		var one: Array = sync.view.held[peer]
		if peer != _me and one[0] == Captivity.Phase.MEMORY:
			out.append({"do": "rescue", "id": str(peer), "at": stage.to_world(one[2]) + Vector3.UP * 0.4, "radius": 0.9})
	if case.inv.puzzle.held(_me) == "corpse":
		return out
	var fire := map.at(3, -7.25, 0.45, Map.FLOOR)
	if not state.lit:
		out.append({"do": "light" if logs(_me) > 0 and _has_flame(_me) else "cold", "at": fire, "radius": 0.75, "reach": 2.9})
	elif logs(_me) > 0 and state.fuel < FUEL_MOST - LOG_SECONDS * 0.5:
		out.append({"do": "feed", "at": fire, "radius": 0.75, "reach": 2.9})
	if logs(_me) < ARMFUL:
		out.append({"do": "wood", "id": "barn", "at": props.pile.global_position + Vector3.UP * 0.25, "radius": 0.7})
		if state.kitchen:
			out.append({"do": "wood", "id": "kitchen", "at": props.kitchen_log.global_position + Vector3.UP * 0.1})
	for i in range(3):
		if not state.boards[i]:
			out.append({"do": "boards", "id": str(i), "at": map.at(8.65, Map.GRAVES[i], 0.05, Map.FLOOR), "radius": 0.6})
	if not state.coffin:
		out.append({"do": "coffin", "at": props.coffin_at(), "radius": 0.8, "reach": 2.9})
	if not state.unlocked and case.inv.has_item(_me, "key"):
		out.append({"do": "unlock", "at": map.doors.front.at + Vector3.UP * 1.05, "radius": 0.6})
	for id: String in state.open:
		var w: Array = Map.WINDOWS[id]
		out.append({"do": "pane", "id": id, "at": map.at(w[0], w[1], 1.5, Map.FLOOR), "radius": 0.75, "reach": 2.9})
	for i in range(stage.hides.size()):
		out.append({"do": "hide", "id": str(i), "at": stage.to_world(stage.hides[i].at) + Vector3.UP * 1.1, "radius": 0.5, "reach": 2.1})
	return out


func _has_flame(peer: int) -> bool:
	return case.inv.has_item(peer, "lighter")


## Segundos segurando [E]; 0 é um toque.
func need(what: String, id: String) -> float:
	if what == "boards":
		if not case.inv.has_item(_me, "crowbar"):
			return 0.0
		return MARKED_SECONDS if int(state.mark) == int(id) else float(TIMES.boards)
	if what == "coffin" and not case.inv.has_item(_me, "crowbar"):
		return 0.0
	return float(TIMES.get(what, 0.0))


func act(what: String, id: String) -> bool:
	match what:
		"hide":
			sync.ask(&"hide", int(id))
		"leave":
			sync.ask(&"leave")
		"rescue":
			pass
		"cold":
			case._show_notice("Cinza fria. Falta lenha seca." if logs(_me) == 0 else "Falta fogo. O isqueiro está no porta-malas.")
		"light", "feed", "wood", "boards", "coffin", "unlock", "pane":
			_do.rpc_id(1, what, id)
		_:
			return false
	return true


## Ele está caçando ou à vista: a casa se cala.
func busy_near() -> bool:
	return sync.view.shown or sync.view.over


func hold_begun(what: String) -> void:
	if what == "rescue":
		_rescuing = true
		sync.ask(&"rescue", 1)
	elif what in ["boards", "coffin"]:
		_heard(&"boards", case.local_hunter.global_position)
	elif what == "light":
		ItemAudio.play(self, "lighter_strike", -4.0)


@rpc("any_peer", "call_local", "reliable")
func _do(what: String, id: String) -> void:
	if not _host or hunt.over:
		return
	var peer := multiplayer.get_remote_sender_id()
	peer = 1 if peer == 0 else peer
	var who := sync._prey(peer)
	if who.is_empty() or not who.free or who.hidden >= 0 or case.inv.puzzle.held(peer) == "corpse":
		return
	var hunter: Hunter = case.hunters[peer]
	var near := func(at: Vector3, reach := 3.6) -> bool: return hunter.global_position.distance_to(at) < reach
	match what:
		"wood":
			if id == "barn" and near.call(props.pile.global_position):
				state.wood[peer] = ARMFUL
			elif id == "kitchen" and state.kitchen and near.call(props.kitchen_log.global_position):
				state.wood[peer] = mini(ARMFUL, logs(peer) + 1)
				state.kitchen = false
			else:
				return
			case._notify(peer, "%d achas nos braços." % logs(peer) if logs(peer) > 1 else "Uma acha nos braços.")
		"light", "feed":
			if not near.call(map.at(3, -7.0, 0.0, Map.FLOOR)) or logs(peer) <= 0 or what == "light" and (state.lit or not _has_flame(peer)):
				return
			state.wood[peer] = logs(peer) - 1
			state.fuel = minf(FUEL_MOST, state.fuel + LOG_SECONDS)
			_cue(&"log", Stage.HEARTH)
			if what == "light":
				state.lit = true
				hunt.report(&"fire_lit", peer)
		"boards":
			var spot := int(id)
			if spot < 0 or spot > 2 or state.boards[spot] or not near.call(map.at(8.65, Map.GRAVES[spot], 0.0, Map.FLOOR)):
				return
			if not case.inv.has_item(peer, "crowbar"):
				case._notify(peer, "O gelo soltou, os pregos não. Falta um pé de cabra.")
				return
			state.boards[spot] = true
			hunt.report(&"object_touched", peer)
			_cue(&"boards_off", Vector3(8.6, 0, Map.GRAVES[spot]))
			if spot == case.grave_spot:
				case.inv.puzzle.placed["corpse"] = [map.at(8.65, Map.GRAVES[spot], 0.02, Map.FLOOR), 0.0]
				case.inv.push()
				_say.rpc("boards")
			else:
				case._notify(peer, "Só terra.")
		"coffin":
			if state.coffin or not near.call(props.coffin_at()):
				return
			if not case.inv.has_item(peer, "crowbar"):
				case._notify(peer, "A tampa está pregada. Falta um pé de cabra.")
				return
			state.coffin = true
			case.inv.discover("stones", peer)
			_say.rpc("coffin")
		"unlock":
			if state.unlocked or not case.inv.has_item(peer, "key") or not near.call(map.doors.front.at):
				return
			state.unlocked = true
			stage.set_door(stage.index.front, true)
			_cue(&"key", stage.doors[stage.index.front].at)
		"pane":
			if not id in state.open or not near.call(map.at(Map.WINDOWS[id][0], Map.WINDOWS[id][1], 0.0, Map.FLOOR)):
				return
			state.open.erase(id)
			_cue(&"shut", Vector3(Map.WINDOWS[id][0], 0, Map.WINDOWS[id][1]))
	_share()


## A porta à noite é da criatura também: quem decide é o palco dela.
func use_door(peer: int, id: String) -> void:
	var i: int = stage.index[id]
	var door: Dictionary = stage.doors[i]
	if case.inv.puzzle.held(peer) == "corpse":
		case._notify(peer, "Com ele nos braços, não.")
	elif id == "front" and not state.unlocked:
		case._notify(peer, "Trancada. Falta a chave.")
	elif float(door.held) > 0.0:
		case._notify(peer, "Alguma coisa segura do outro lado.")
		_cue(&"rattle", door.at)
	elif state.sealed == case.lair and id in case.lair_doors():
		case._notify(peer, "O sal estava segurando.")
		hunt.release()
	else:
		stage.set_door(i, not door.open)
		_cue(&"barn" if id == "barn" else &"creak", door.at)


# --- armas ---

func attack(id: int, slot: int, aim: Vector3) -> void:
	var who := sync._prey(id)
	if who.is_empty() or not who.free or who.hidden >= 0 or case.inv.puzzle.held(id) == "corpse":
		return
	var hunter: Hunter = case.hunters[id]
	match slot:
		SHOTGUN:
			if state.ammo[LOADED] <= 0:
				return
			state.ammo[LOADED] -= 1
			case.cooldown[id] = 0.95
			case._play_attack.rpc(id, slot)
			_strike(id, who, aim, &"salt", SHOT_REACH, SHOT_ANGLE)
			_spend()
		IRON:
			case.cooldown[id] = 0.85
			case._play_attack.rpc(id, slot)
			if _strike(id, who, aim, &"iron", IRON_REACH, IRON_ANGLE):
				_iron_hits += 1
		SALT:
			if state.ammo[HANDFULS] <= 0:
				case._notify(id, "Acabou o sal.")
				return
			case.cooldown[id] = 0.9
			var spot := aimed_entry(hunter.head.global_position, aim)
			state.ammo[HANDFULS] -= 1
			case._play_attack.rpc(id, slot)
			if not spot.is_empty() and not (hunt.brain.shown and hunt.brain.at.distance_to(who.at) < SALT_REACH):
				state.salted = spot
				_pour.rpc(spot)
			else:
				_strike(id, who, aim, &"salt", SALT_REACH, SALT_ANGLE)
			_spend()
	_share()


func reload(id: int) -> bool:
	if case.cooldown[id] > 0.0 or not case.ShotgunAmmo.chamber_shells(state.ammo, SPARE):
		return false
	case.cooldown[id] = case.ShotgunAmmo.RELOAD_SECONDS
	case._play_reload.rpc(id)
	_share()
	return true


func _spend() -> void:
	run.campaign.set_supply("cartuchos", int(state.ammo[LOADED]) + int(state.ammo[SPARE]))
	run.campaign.set_supply("sal", int(state.ammo[HANDFULS]))


func _strike(id: int, who: Dictionary, aim: Vector3, item: StringName, reach: float, angle: float) -> bool:
	var toward: Vector3 = hunt.brain.at - who.at
	var flat := Vector3(aim.x, 0, aim.z)
	if flat.length() < 0.05 or toward.length() > 0.6 and flat.angle_to(Vector3(toward.x, 0, toward.z)) > deg_to_rad(angle):
		return false
	if not hunt.ward(item, who.at, reach):
		return false
	case._spirit_hit.rpc(stage.to_world(hunt.brain.at) + Vector3.UP * 1.2, id)
	if item == &"iron":
		get_tree().create_timer(25.0).timeout.connect(func() -> void:
			if is_inside_tree() and not hunt.over:
				_wrong_way("iron", "iron_back"))
	return true


## Porta de fora ou janela em que cabe uma linha de sal.
func aimed_entry(origin: Vector3, direction: Vector3) -> String:
	for id: String in Stage.ENTRIES:
		var door: bool = Map.DOORS.has(id)
		var entry: Array = Map.DOORS[id] if door else Map.WINDOWS[id]
		for lift: float in ([0.1, 1.0] if door else [0.95, 1.5]):
			if case.inv.sees(origin, direction, map.at(entry[0], entry[1], lift, Map.FLOOR), 2.8, 0.65):
				return id
	return ""


@rpc("authority", "call_local", "reliable")
func _pour(id: String) -> void:
	var entry: Array = Map.DOORS[id] if Map.DOORS.has(id) else Map.WINDOWS[id]
	ItemAudio.play_at(self, "salt_pour", map.at(entry[0], entry[1], 0.2, Map.FLOOR), -2.0, 12.0)


func _on_effect(what: StringName, data: Dictionary) -> void:
	if _host and what == &"flash":
		var who := sync._prey(data.peer)
		var way: Vector3 = data.direction * Vector3(1, 0, 1)
		if not who.is_empty() and who.free and way.length() > 0.1:
			hunt.flash(who.at, way.normalized())


# --- estado ---

@rpc("any_peer", "call_remote", "reliable")
func _ask_state() -> void:
	if _host:
		_receive.rpc_id(multiplayer.get_remote_sender_id(), state)


func _share() -> void:
	_bar_doors()
	state.doors = stage.doors.map(func(door: Dictionary) -> bool: return door.open)
	if sync.online():
		_receive.rpc(state)
	_draw_state()


@rpc("authority", "call_remote", "reliable")
func _receive(now: Dictionary) -> void:
	state = now
	for i in range(mini(stage.doors.size(), state.doors.size())):
		if stage.doors[i].open != state.doors[i]:
			stage.doors[i].open = state.doors[i]
			stage.changed.emit(&"door", i)
	_draw_state()


func _draw_state() -> void:
	if _stopped:
		return
	for id: int in case.supplies:
		case.supplies[id] = state.ammo
	props.set_fire(state.lit, state.fuel)
	props.kitchen_log.visible = state.kitchen
	props.open_coffin(state.coffin)
	props.mark_boards(int(state.mark))
	for i in range(3):
		props.open_boards(i, state.boards[i])
	for id: String in Map.WINDOWS:
		_swing(id, id in state.open)
	var lines: Array = []
	if not String(state.sealed).is_empty():
		lines.append_array(Map.DOORS.keys().filter(func(id: String) -> bool: return id in case.doors_of(state.sealed)))
	if not String(state.salted).is_empty():
		lines.append(state.salted)
	for id: String in Stage.ENTRIES + Map.DOORS.keys():
		props.salt(id, id in lines)
	for i in range(2):
		props.set_lamp(i, stage.lights[i].on if _host else state.lamps[i])
	for id: String in Map.LAIRS:
		map.frost[id].visible = id == case.lair or sync.view.act == 3
	if state.coffin:
		case.inv.points.pact.at = props.pact_at()
	if state.lit and state.fuel < 12.0 and state.laid:
		say("fire")


func _swing(id: String, open: bool) -> void:
	var hinge: Node3D = map.panes[id]
	var goal := 1.5 * (-1.0 if Map.WINDOWS[id][2] > 0.0 else 1.0) if open else 0.0
	if hinge.get_meta(&"goal", 0.0) == goal:
		return
	hinge.set_meta(&"goal", goal)
	create_tween().tween_property(hinge, "rotation:y", goal, 0.25)


func _on_stage(kind: StringName, i: int) -> void:
	match kind:
		&"door":
			if not memory.inside:
				map.set_door(stage.names[i], stage.doors[i].open, float(stage.doors[i].held) > 0.0)
			if _host:
				_bar_doors()
		&"light":
			state.lamps[i] = stage.lights[i].on
			props.set_lamp(i, stage.lights[i].on)
		&"furniture":
			create_tween().tween_property(map.movers[i], "global_position", stage.to_world(stage.furniture[i].at), 0.5)
		&"shake":
			var rest := map.movers[i].position
			var jolt := create_tween()
			for k in range(14):
				jolt.tween_property(map.movers[i], "position", rest + Vector3(randf_range(-0.05, 0.05), 0, randf_range(-0.05, 0.05)), 0.05)
			jolt.tween_property(map.movers[i], "position", rest, 0.05)
		&"loose":
			if _host and i < stage.loose.size():
				var thing := stage.loose[i]
				if case.inv.dropped.has(thing.item):
					case.inv.dropped[thing.item] = stage.to_world(thing.at) + Vector3.UP * 0.05
					case.inv.push()


# --- acontecimentos ---

func held_phase() -> int:
	return sync.view.held[_me][0] if sync.view.held.has(_me) else -1


## Quem está preso ou escondido não abre o carro nem o mapa.
func holds_me() -> bool:
	return case.local_hunter.captive in [&"memory", &"hidden", &"grabbed", &"gone"]


func _on_event(kind: StringName, peer: int, value: int) -> void:
	var mine := peer == _me
	var hunter: Hunter = case.hunters.get(peer)
	match kind:
		&"act":
			if value == 3:
				_heard(&"crack", map.global_position + Vector3(0, 2, 0))
		&"wounded":
			if mine:
				_flash_veil(Color(0.5, 0.0, 0.0, 0.55), 0.6)
		&"blackout":
			if hunter != null:
				hunter.blackout(value / 1000.0)
		&"captured":
			captures += 1
			if hunter != null:
				hunter.set_captive(&"grabbed")
				hunter.lamp.visible = false
			if mine:
				case.drop_hands()
				_grabbed = true
				hands.start()
				_fade(1.0, 0.8, Captivity.GRAB_SECONDS - 0.9)
			else:
				case._show_notice("Seu parceiro sumiu.")
		&"entered":
			if hunter != null:
				hunter.set_captive(&"memory")
				hunter.global_position = stage.to_world(stage.memory_start) + Vector3.UP * 0.05
			if mine:
				_end_grab()
				_enter_memory()
		&"spotted":
			if mine:
				_flash_veil(Color(0.75, 0.78, 0.8, 0.85), 0.5)
		&"freed":
			if hunter != null:
				hunter.set_captive(&"")
			if mine:
				_leave_memory()
				_veil.color = Color.BLACK
				_fade(0.0, 1.2)
				case._show_notice("Você acorda." if value == 1 else "Você acorda no terreiro, ferido.")
			elif value == 1:
				case._show_notice("Ele acordou.")
		&"expired":
			if hunter != null:
				hunter.set_captive(&"gone")
			if mine:
				_leave_memory()
				_fade(0.85, 1.0)
				case._show_notice("Você não volta esta noite. O parceiro segue sozinho.")
		&"placed":
			if hunter != null:
				var spot := sync._prey(peer)
				hunter.global_position = stage.to_world(spot.at) + Vector3.UP * 0.05
				hunter.velocity = Vector3.ZERO
				if _is_hide(spot.at):
					_tuck(hunter, spot.at)
				elif hunter.captive == &"hidden":
					hunter.set_captive(&"")
					hunter.look_limit = 0.0
		&"lost":
			_end_grab()
			_leave_memory()


## O lugar chega antes do estado "escondido" no convidado: vale o lugar.
func _is_hide(at: Vector3) -> bool:
	return stage.hides.any(func(hide: Dictionary) -> bool: return (hide.at as Vector3).distance_to(at) < 0.1)


func _tuck(hunter: Hunter, at: Vector3) -> void:
	for hide in stage.hides:
		if (hide.at as Vector3).distance_to(at) < 0.1:
			var out: Vector3 = hide.front - hide.at
			hunter.rotation.y = atan2(-out.x, -out.z)
			hunter.look_center = hunter.rotation.y
			hunter.look_limit = 0.7
	hunter.lamp.visible = false
	hunter.set_captive(&"hidden")


func _enter_memory() -> void:
	_doors_before = stage.names.map(func(id: String) -> bool: return map.doors[id].open)
	for id: String in map.doors:
		map.set_door(id, false, true)
	for id: String in map.panes:
		_swing(id, false)
	memory.enter()
	props.remember(true, clampi(captures, 1, 3))
	case.local_hunter.camera.environment = _memory_env
	case.local_hunter.rotation.y = PI * 0.5
	if _hum.stream != null:
		_hum.play()
	_fade(0.0, 1.0)
	case._show_notice("Isto já aconteceu. Não deixe que ele veja você.")


func _leave_memory() -> void:
	if not memory.inside:
		return
	memory.leave()
	props.remember(false)
	case.local_hunter.camera.environment = null
	_hum.stop()
	for i in range(stage.names.size()):
		map.set_door(stage.names[i], stage.doors[i].open, true)
	_draw_state()


func _end_grab() -> void:
	if _grabbed:
		_grabbed = false
		hands.stop()
		_grab_light.hide()
		case.local_hunter.camera.transform = Transform3D.IDENTITY


# --- falas ---

@rpc("authority", "call_local", "reliable")
func _say(id: String) -> void:
	say(id)


func say(id: String) -> void:
	if _said.has(id) or not Texts.ASIDES.has(id) or holds_me():
		return
	_said[id] = true
	case._show_notice("“%s”" % Texts.ASIDES[id])
	case.notice_time = 4.5


func _comment(delta: float) -> void:
	var here: Vector3 = case.local_hunter.global_position - map.global_position
	if Map.BARN.has_point(Vector2(here.x, here.z)):
		_names += delta * 0.7
		props.write_names(_names)
		if _names > 3.5:
			say("names")
	if case.inv.puzzle.held(_me) == "corpse":
		say("corpse")


# --- desenho ---

func _process(delta: float) -> void:
	_shake += delta
	_draw_ghost(delta)
	_draw_people(delta)
	_comment(delta)
	memory.tick(delta, _held_in_world(sync.view.held.get(_me, [])))
	if _grabbed and sync.view.held.has(_me):
		_be_grabbed(delta)
	if _rescuing and String(case._hold.get("do", "")) != "rescue":
		_rescuing = false
		sync.ask(&"rescue", 0)
	case.inv.creature_at = stage.to_world(sync.view.at)
	case.inv.creature_mood = sync.view.mood


func _held_in_world(one: Array) -> Array:
	if one.is_empty():
		return one
	var out := one.duplicate()
	out[2] = stage.to_world(one[2])
	out[3] = stage.to_world(one[3])
	return out


## Progresso do resgate, de 0 a 1.
func rescue_share() -> float:
	for peer: int in sync.view.held:
		if peer != _me:
			return clampf(float(sync.view.held[peer][5]) / Captivity.RESCUE_SECONDS, 0.0, 1.0)
	return 0.0


## Onde ele está, para a lanterna falhar e a música subir; longe na lembrança.
func threat() -> Vector3:
	return Vector3(0, -500, 0) if memory.inside or sync.view.over else stage.to_world(sync.view.at) + Vector3.UP


func _build_view() -> void:
	# O corpo dele usa posições do mundo: o nó fica na origem.
	_theater = preload("res://scripts/cases/fazenda/farm_theater.gd").new()
	_theater.stage = stage
	add_child(_theater)
	var moon := DirectionalLight3D.new()
	moon.name = "Moon"
	moon.light_energy = 0.0
	moon.rotation_degrees = Vector3(-42, 55, 0)
	_theater.add_child(moon)
	ghost = CreatureView.new()
	ghost.ground = func(at: Vector3) -> float: return at.y
	_theater.add_child(ghost)
	var profile := Ghost.new()
	# Ele se desfaz sentado, sem se levantar.
	profile.clips[&"banish_dissolve"] = &"sit_fire"
	ghost.setup(profile, "characters/vengeful_ghost", "ghost", 1.88)
	ghost.stepped.connect(func(at: Vector3) -> void:
		_step = (_step + 1) % 3
		if not memory.inside and at.distance_to(case.local_hunter.global_position) < 16.0:
			_sound("step_%d" % (_step + 1), at, 0.0 if sync.view.shown else -10.0, 1.0))
	_memory_env.background_mode = Environment.BG_COLOR
	_memory_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_memory_env.fog_enabled = true
	_memory_env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	memory.setup(_theater, _memory_env)
	case.local_hunter.camera.add_child(hands)
	hands.setup(case.local_hunter.avatar_asset)
	_grab_light = OmniLight3D.new()
	_grab_light.light_color = Color("#c4d2e2")
	_grab_light.light_energy = 0.5
	_grab_light.omni_range = 1.6
	add_child(_grab_light)
	_grab_light.hide()
	_hum = AudioStreamPlayer.new()
	var hum := Audio.clip("res://assets/audio/ghost/memory.ogg")
	if hum != null:
		hum = hum.duplicate()
		hum.loop = true
	_hum.stream = hum
	_hum.volume_db = -6.0
	add_child(_hum)
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	_veil = ColorRect.new()
	_veil.color = Color(0, 0, 0, 0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_veil)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _fade(dark: float, seconds: float, wait := 0.0) -> void:
	var tween := create_tween()
	if wait > 0.0:
		tween.tween_interval(wait)
	tween.tween_property(_veil, "color", Color(0, 0, 0, dark), seconds)


func _flash_veil(color: Color, seconds: float) -> void:
	_veil.color = color
	create_tween().tween_property(_veil, "color", Color(color, 0.0), seconds)


func _draw_ghost(delta: float) -> void:
	var view: Dictionary = sync.view.duplicate()
	view.at = stage.to_world(sync.view.at)
	ghost.muted = memory.inside
	ghost.draw(view, delta)
	if view.state != _last_state:
		if view.state == Brain.State.GRAB:
			_play(&"grab", sync.view.at)
		elif view.state == Brain.State.HURT:
			_play(&"iron" if view.clip == &"iron" else &"salt", sync.view.at)
	_last_state = view.state
	if view.clip != _last_clip and view.state == Brain.State.BANISH and ENDING_SOUNDS.has(view.clip):
		_play(ENDING_SOUNDS[view.clip], sync.view.at)
	_last_clip = view.clip
	_voice_wait -= delta
	if _voice_wait > 0.0 or view.over or memory.inside:
		return
	_voice_wait = randf_range(5.0, 11.0)
	var near: float = (view.at as Vector3).distance_to(case.local_hunter.global_position)
	if view.state != Brain.State.AWAY and (view.shown and near < 14.0 or near < 5.0) \
			and not view.state in [Brain.State.WARN, Brain.State.GRAB, Brain.State.HURT, Brain.State.ROAR, Brain.State.BANISH]:
		_sound(VOICES[view.mood], view.at, 0.0 if view.shown else -9.0, 1.0)


## Quem está preso some do lugar; no lugar dele, o corpo escondido.
func _draw_people(delta: float) -> void:
	for peer: int in case.hunters:
		if peer != _me and sync.view.held.has(peer):
			(case.hunters[peer] as Hunter).visible = false
		elif peer != _me and not (case.hunters[peer] as Hunter).visible and not case.world.is_seated(peer) and run.scene == null:
			(case.hunters[peer] as Hunter).visible = true
	for peer: int in sync.view.held:
		if peer == _me:
			continue
		if not _bodies.has(peer):
			_bodies[peer] = _build_body(peer)
		var body: Node3D = _bodies[peer]
		var one: Array = sync.view.held[peer]
		body.global_position = stage.to_world(one[2])
		body.visible = one[0] == Captivity.Phase.MEMORY
		(_animators[peer] as CharacterAnimator).update_hunter(delta, 0.0, 0.0, true, false)
	for peer: int in _bodies:
		if not sync.view.held.has(peer):
			(_bodies[peer] as Node3D).hide()


func _build_body(peer: int) -> Node3D:
	var figure := Node3D.new()
	add_child(figure)
	var animator := CharacterAnimator.new()
	_animators[peer] = animator
	var model := HeroModel.load_model((case.hunters[peer] as Hunter).avatar_asset)
	if model != null and HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 1.82, Vector3.ZERO):
		figure.add_child(model)
		animator.bind(model)
	return figure


## O agarrão em 1ª pessoa: o corpo é virado e puxado para o rosto dele.
func _be_grabbed(delta: float) -> void:
	var hunter: Hunter = case.local_hunter
	var toward := ghost.global_position - hunter.global_position
	hunter.rotation.y = lerp_angle(hunter.rotation.y, atan2(-toward.x, -toward.z), minf(1.0, delta * 9.0))
	var left: float = sync.view.held[_me][1]
	var pull := smoothstep(0.0, 0.8, Captivity.GRAB_SECONDS - left)
	var face := ghost.face_at()
	hands.tick(delta, ghost, left)
	var from := hunter.to_global(Vector3(0, Hunter.EYE_HEIGHT, 0))
	var away := Vector3(from.x - face.x, 0, from.z - face.z).normalized()
	hunter.camera.global_position = from.lerp(face + away * 0.52 + Vector3.UP * 0.02, pull) + Vector3.UP * sin(_shake * 34.0) * 0.008
	var look := face + Vector3.DOWN * 0.13 - hunter.camera.global_position
	hunter.head.rotation.x = lerp_angle(hunter.head.rotation.x, atan2(look.y, Vector2(look.x, look.z).length()), minf(1.0, delta * 8.0))
	hunter.camera.rotation.z = 0.1 * pull
	_grab_light.visible = true
	_grab_light.global_position = hunter.camera.global_position + Vector3.UP * 0.2


# --- sons ---

## Só no anfitrião; sai nos dois.
func _cue(kind: StringName, at: Vector3) -> void:
	hunt.cue.emit(kind, at)


func _play(kind: StringName, at: Vector3) -> void:
	if kind == &"knock":
		say("knock_solo" if hunt.hunters.size() < 2 else "knock")
	_heard(kind, stage.to_world(at))


func _heard(kind: StringName, at: Vector3) -> void:
	if memory.inside or not is_inside_tree():
		return
	if kind == &"steps":
		for i in range(3):
			get_tree().create_timer(i * 0.55).timeout.connect(_sound.bind("step_%d" % (i + 1), at, 4.0, 1.0))
		return
	if not SOUNDS.has(kind):
		return
	var pitch: float = SOUNDS[kind][2]
	if kind == &"warn":
		# O ar puxado dura exatamente o aviso.
		pitch = 2.0 / maxf(hunt.profile.warning[sync.view.act - 1], 0.5)
	_sound(SOUNDS[kind][0], at, SOUNDS[kind][1], pitch)


func _sound(file: String, at: Vector3, volume: float, pitch: float) -> void:
	if not is_inside_tree():
		return
	if not _streams.has(file):
		_streams[file] = Audio.clip("res://assets/audio/%s.ogg" % (file.substr(1) if file.begins_with("/") else ("fazenda/" + file.substr(1) if file.begins_with("@") else "ghost/" + file)))
	if _streams[file] == null:
		return
	var voice := AudioStreamPlayer3D.new()
	voice.stream = _streams[file]
	voice.volume_db = volume
	voice.pitch_scale = pitch * randf_range(0.96, 1.04)
	voice.unit_size = 5.0
	voice.max_distance = 45.0
	voice.bus = &"SFX"
	add_child(voice)
	voice.global_position = at + Vector3.UP
	voice.finished.connect(voice.queue_free)
	voice.play()
