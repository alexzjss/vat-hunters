## Uma noite na Mina do Corvo: junta o diretor (mine_hunt.gd), a rede da B4 (hunt_sync.gd), o corpo
## da criatura, o arrasto, Nora, Davi e a armadilha. O anfitrião decide; os dois desenham. Nasce ao
## anoitecer e some de manhã. Filho do caso, com o mesmo nome nos dois computadores.
extends Node3D

const Map := preload("res://scripts/cases/mina/mine_map.gd")
const Tunnels := preload("res://scripts/cases/mina/mine_tunnels.gd")
const Stage := preload("res://scripts/cases/mina/mine_stage.gd")
const Hunt := preload("res://scripts/cases/mina/mine_hunt.gd")
const MineBrain := preload("res://scripts/cases/mina/mine_brain.gd")
const MineCaptivity := preload("res://scripts/cases/mina/mine_captivity.gd")
const Walker := preload("res://scripts/cases/mina/mine_walker.gd")
const Trap := preload("res://scripts/cases/mina/mine_trap.gd")
const Texts := preload("res://scripts/cases/mina/mine_night_texts.gd")
const Rags := preload("res://scripts/cases/mina/wendigo_rags.gd")
const Wendigo := preload("res://scripts/cases/mina/wendigo_profile.gd")
const Sync := preload("res://scripts/ai/hunt_sync.gd")
const Brain := preload("res://scripts/ai/creature_brain.gd")
const Captivity := preload("res://scripts/ai/captivity.gd")
const CreatureView := preload("res://scripts/ai/creature_view.gd")
const Hunter := preload("res://scripts/hunter.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const CharacterAnimator := preload("res://scripts/character_animator.gd")
const Audio := preload("res://scripts/case_audio.gd")
const ItemAudio := preload("res://scripts/item_audio.gd")
const ItemFx := preload("res://scripts/item_fx.gd")
const Art := preload("res://scripts/world/art.gd")
const Builder := preload("res://scripts/world/builder.gd")

const SHOTGUN := 2
const FLARE := 9
const FLARE_GUN := 11
## Munição, na ordem que a HUD lê: na arma, sinalizadores, cargas da pistola, no bolso.
const LOADED := 0
const FLARES := 1
const SIGNALS := 2
const SPARE := 3
const SHOT_REACH := 15.0
const SHOT_ANGLE := 9.0
const GUN_REACH := 20.0
const GUN_ANGLE := 8.0
const FLARE_BURN := 40.0
const GUN_BURN := 25.0
const PIT_BURN := 90.0
## O fogão da turma aquece a porta do refeitório: refúgio enquanto houver lenha.
const REFUGE := 4.2
const FEED := 360.0

const STOVE := 720.0
const STOVE_MORE := 360.0
const NORA_SPEED := 2.3
const NORA_FED := 2.9
const DAVI_SPEED := 2.8
const DAVI_WAIT := Vector2(60, 110)
const NORA_SLOW := 4.0
const NORA_QUICK := 0.4
const FUSE := 20.0
const BURIED := 90.0
## Quem só passa pela galeria não é isca: é preciso parar ali.
const STILL := 2.0
const SHARE_EVERY := 0.5
const WALK_EVERY := 1.0 / 12.0
const TIMES := {"force": 5.0, "charge": 3.0, "soak": 3.0, "wire": 2.0, "plug": 1.5, "untie": 3.0, "rescue": 3.4, "descend": 1.5, "pit": 2.0, "fuse": 1.5}

## Arquivo, volume, tom e, se houver, quantas variações. "#" é som da mina; "/", do jogo; "@", da Fazenda.
const SOUNDS := {
	&"snow": ["#snow_fall", 0.0, 1.0, 3], &"branch": ["#branch", 2.0, 1.0, 2], &"roof": ["#roof_steps", 4.0, 1.0], &"breath": ["#breath", 4.0, 1.0, 3],
	&"claws": ["#claws", 4.0, 1.0], &"beam": ["#beam", 7.0, 1.0, 3], &"hesitate": ["#sniff", 5.0, 1.0], &"afraid": ["#whimper", 5.0, 1.0],
	&"rage": ["#rage", 6.0, 1.0], &"warn": ["warn", 4.0, 0.85], &"swing": ["swing", 4.0, 0.85], &"nudge": ["#sniff", 0.0, 0.95],
	&"grab": ["#rage", 5.0, 1.25], &"body": ["/knock", 2.0, 0.9], &"bulb": ["bulb", -8.0, 1.0], &"hand": ["hand", 4.0, 0.8], &"touch": ["hand", -3.0, 0.7],
	&"fire": ["#whimper", 7.0, 1.2], &"salt": ["#whimper", 6.0, 1.1], &"iron": ["#whimper", 6.0, 1.1], &"release": ["release", 6.0, 0.8],
	&"creak": ["#rope", 2.0, 0.9], &"force": ["slam", 4.0, 0.8], &"take": ["#wire", -2.0, 1.0], &"set": ["#charge_set", 0.0, 1.0], &"pour": ["#pour", 0.0, 1.0],
	&"click": ["#plunger", 4.0, 1.0], &"boom": ["#explosion", 14.0, 1.0], &"rocks": ["#rockfall", 9.0, 0.9], &"hiss": ["#fuse", 2.0, 1.0], &"untie": ["#rope", -2.0, 1.1],
	&"haul": ["#dragging", 6.0, 1.0],
}
const MOODS := ["breath_1", "breath_2", "breath_3", "breath_2"]

var case: Node3D
var run: Node
var map: Map
var stage := Stage.new()
var hunt := Hunt.new()
var sync := Sync.new()
var trap: Trap
var creature: CreatureView
var davi_beast: CreatureView
var nora := Walker.new()
var davi := Walker.new()
## O que é desta noite e muda, igual nos dois.
var state := {"carry": {}, "paiol": false, "gun": false, "mouth": 0, "ore": false, "rope": false, "charges": [false, false, false], "soak": 0, "wire": 0, "reel": 0,
	"nora": "tied", "nora_with": 0, "nora_hits": 0, "davi": "loose", "davi_with": 0, "meat": false, "meat_left": 2, "fuse": -1.0, "stove": STOVE, "pit": false,
	"ammo": [0, 0, 0, 0], "heard": false, "over": false}
var _me := 1
var _host := true
var _bodies: Dictionary = {}
var _animators: Dictionary = {}
var _streams: Dictionary = {}
var _last_at: Dictionary = {}
var _pace: Dictionary = {}
var _still: Dictionary = {}
var _said: Dictionary = {}
var _fires: Array[Dictionary] = []
var _veil: ColorRect
var _grooves: Node3D
var _porch: OmniLight3D
var _warm: Dictionary = {}
var _nora_figure: Node3D
var _rescuing := false
var _share_wait := 0.0
var _walk_wait := 0.0
var _voice_wait := 5.0
var _voice_turn := 0
var _davi_wait := 90.0
var _davi_goal := -1
var _pull := -1.0
var _nora_danger := 0.0
var _last_state := -1
var _clip := &""
var _clip_time := 0.0
var _davi_view := {"at": Vector3.ZERO, "yaw": 0.0, "shown": false, "clip": &"idle", "state": 0, "act": 3, "mood": 0, "frozen": false}
var _far := {}
var _step := 0
var _drag_time := 0.0
var _stopped := false


func _ready() -> void:
	name = "Night%d" % run.campaign.night
	_me = multiplayer.get_unique_id()
	_host = multiplayer.is_server()
	map = case.map
	stage.build(map, case.lair)
	hunt.setup(Wendigo.new(), stage, run.campaign.state.case_seed * 17 + run.campaign.night)
	sync.name = "HuntSync"
	add_child(sync)
	trap = Trap.new()
	trap.map = map
	add_child(trap)
	nora.stage = stage
	nora.at = stage.nora_spot
	nora.face(stage.pantry)
	davi.stage = stage
	_build_view()
	sync.cue.connect(_play)
	sync.event.connect(_on_event)
	if _host:
		_set_table()
		for peer: int in run.campaign.peers:
			join(peer)
	sync.setup(hunt, stage)
	case.inv.effect.connect(_on_effect)
	var brain := hunt.brain as MineBrain
	brain.took_bait.connect(_on_bait_taken)
	(hunt.captivity as MineCaptivity).loosened.connect(func(peer: int, quiet: bool) -> void:
		hunt.brain.vanish(26.0)
		if not quiet:
			_cue(&"creak", stage.pantry)
		_loosened.rpc(peer, quiet))
	map.show_pantry(case.lair, true)
	_draw_state()
	if _host:
		run.use_hunt(hunt)
		run.hunt.ending = _ending
		if state.davi == "beast":
			hunt.join_davi(stage.mine(-30.0, 83.0))
	else:
		_ask_state.rpc_id(1)


## O que o dia e as outras noites deixaram pronto.
func _set_table() -> void:
	var stock: Dictionary = run.campaign.state.supplies
	var board: Dictionary = run.link.conclusions()
	var helps := func(who: String) -> bool: return case.inv.found.has("help_" + who)
	var shells := int(stock.get("cartuchos", 4))
	state.ammo = [mini(6, shells), int(stock.get("sinalizador", 1)) + 1, 0, maxi(0, shells - 6)]
	state.paiol = helps.call("baltazar") or case.inv.found.has("paiol_key")
	state.stove = STOVE + (STOVE_MORE if helps.call("zulmira") else 0.0)
	state.rope = board.get("lair", "") == case.lair
	state.mouth = 2 if board.get("weakness", "") == "fire" else 0
	state.ore = board.get("weakness", "") == "silver"
	state.fed = board.get("extra", "") == "nora"
	match String(run.campaign.fact("nora", "presa")):
		"salva": state.nora = "mess"
		"morta": state.nora = "dead"
	match String(run.campaign.fact("davi", "")):
		"isca": state.davi = "dead"
		"mudado": state.davi = "beast"
		"trancado": state.davi = "locked"
		_: state.davi = "locked" if helps.call("inacio") else "loose"
	(hunt.captivity as MineCaptivity).nora_here = state.nora == "tied"
	_davi_wait = randf_range(DAVI_WAIT.x, DAVI_WAIT.y)
	davi.at = stage.mine(26.0, 20.0)


func _ending() -> Dictionary:
	return case.ending().merged({"nora": "morta" if state.nora == "dead" else "salva", "davi": {"dead": "isca", "beast": "mudado"}.get(state.davi, "")}, true)


# --- quem está na noite ---

func join(peer: int) -> void:
	if not _host or not sync._prey(peer).is_empty() or not case.hunters.has(peer):
		return
	hunt.hunters.append(Sync.new_prey(peer, stage.to_stage(case.hunters[peer].global_position)))


func part(peer: int) -> void:
	for prey in hunt.hunters.duplicate():
		if prey.id == peer:
			hunt.hunters.erase(prey)
	hunt.captivity.held.erase(peer)
	sync.view.held.erase(peer)
	(state.carry as Dictionary).erase(peer)
	if state.nora_with == peer:
		state.nora_with = 0
	if state.davi_with == peer:
		state.davi_with = 0


func stop() -> void:
	if _stopped:
		return
	_stopped = true
	set_process(false)
	hide()
	if _host:
		if state.nora in ["follow", "wait", "lever", "bait", "car", "mess"] and (run.campaign.fact("nora", "") == "salva" or state.over):
			run.campaign.set_fact("nora", "salva")
		run.drop_hunt()
	for peer: int in case.hunters:
		var hunter: Hunter = case.hunters[peer]
		hunter.visible = not case.world.is_seated(peer)
		if hunter.captive in [&"caged", &"hidden", &"dragged", &"gone"]:
			hunter.set_captive(&"")
			hunter.look_limit = 0.0
		elif not case.world.is_seated(peer):
			# A passagem do amanhecer troca o estado antes de a noite acabar: a pose do arrasto fica.
			hunter.set_captive(hunter.captive)
			hunter.look_limit = 0.0
	map.show_pantry(case.lair, false)
	if map.people.has("davi"):
		(map.people.davi as Node3D).show()
	case.inv.creature_at = Vector3.INF


# --- laço ---

func _physics_process(delta: float) -> void:
	if _host:
		_feel(delta)
		_household(delta)
	sync.tick(delta)
	if _stopped:
		return
	for prey in hunt.hunters:
		case.health[prey.id] = prey.health
	_walk_wait -= delta
	if _host and _walk_wait <= 0.0 and sync.online():
		_walk_wait = WALK_EVERY
		var other: Brain = hunt.davi
		_walkers.rpc([nora.at, nora.yaw, nora.moving], [davi.at, davi.yaw, davi.moving], [] if other == null else [other.at, other.yaw, other.shown, other.clip, other.state])
	_share_wait -= delta
	if _host and _share_wait <= 0.0:
		_share_wait = SHARE_EVERY
		_share()


@rpc("authority", "call_remote", "unreliable_ordered")
func _walkers(one: Array, two: Array, beast: Array) -> void:
	for entry: Array in [[nora, one], [davi, two]]:
		entry[0].at = entry[1][0]
		entry[0].yaw = entry[1][1]
		entry[0].moving = entry[1][2]
	_far = {} if beast.is_empty() else {"at": beast[0], "yaw": beast[1], "shown": beast[2], "clip": beast[3], "state": beast[4]}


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
		if prey.hidden < 0 and prey.free:
			prey.at = stage.to_stage(here)
		var ahead := -hunter.global_basis.z
		prey.ahead = Vector3(ahead.x, 0, ahead.z).normalized()
		prey.lit = hunter.lamp.visible and prey.free
		prey.tilt = hunter.head.rotation.x
		prey.moving = pace > 0.4
		_still[prey.id] = 0.0 if prey.moving else float(_still.get(prey.id, 0.0)) + delta
		prey.noise = 16.0 if pace > 5.0 else (6.0 if pace > 2.2 else 0.0)
		prey.searching = prey.free and not prey.moving and stage.room_of(prey.at) >= 0 and Engine.get_physics_frames() % 1200 < 700
		prey.touching = 0 if stage.room_name(prey.at) == case.lair else -1
	case.inv.creature_mood = hunt.mood()


func _household(delta: float) -> void:
	if hunt.over:
		return
	for prey in hunt.hunters:
		if prey.free and Stage.below(prey.at):
			hunt.report(&"mine_entered", prey.id)
	_tick_stove(delta)
	if state.fuse >= 0.0:
		state.fuse -= delta
		if state.fuse < 0.0:
			state.fuse = -1.0
			_blast()
			return
	if _pull >= 0.0:
		_pull -= delta
		if _pull < 0.0:
			_blast()
			return
	_tick_nora(delta)
	_tick_davi(delta)
	_tick_bait()


func _tick_stove(delta: float) -> void:
	var was: float = state.stove
	state.stove = maxf(0.0, was - delta)
	if state.stove > 0.0:
		if _warm.is_empty() or float(_warm.left) <= 0.0:
			var porch := map.at("refeitorio", -2.0, 0.0, 6.0)
			_warm = {"at": stage.to_stage(porch), "left": 4.0, "reach": REFUGE}
			stage.flames.append(_warm)
			_share()
		_warm.left = 4.0
	elif was > 0.0:
		_warm.left = 0.0
		_radio.rpc(Texts.STOVE_OUT)
		_share()


@rpc("authority", "call_local", "reliable")
func _radio(text: String) -> void:
	case._show_notice(text)
	case.notice_time = 5.0


# --- Nora e Davi ---

func _who(peer: int) -> Dictionary:
	return sync._prey(peer)


func _tick_nora(delta: float) -> void:
	nora.moving = false
	var brain := hunt.brain
	match String(state.nora):
		"tied":
			(hunt.captivity as MineCaptivity).nora_here = true
			for prey in hunt.hunters:
				if prey.free and prey.at.distance_to(nora.at) < 6.0 and stage.clear(prey.at, nora.at):
					_tell("nora_arrive", "Nora", Texts.NORA.arrive)
			return
		"follow":
			var lead := _who(state.nora_with)
			if not lead.is_empty() and lead.free:
				nora.go(lead.at, NORA_FED if state.get("fed", false) else NORA_SPEED, 1.9, delta)
				if not Stage.below(nora.at) and Stage.below(stage.nora_spot):
					hunt.report(&"nora_out")
					_tell("nora_out", "Nora", Texts.NORA.out)
				elif _said.has("nora_free") and Stage.depth(nora.at) < 66.0:
					_tell("nora_tomas", "Nora", Texts.NORA.tomas)
		"dead", "car", "mess":
			return
	(hunt.captivity as MineCaptivity).nora_here = false
	# Furioso, ele não a reconhece: quem a deixa perto dele a põe em risco.
	if brain.shown and hunt.act >= 2 and not hunt.lured() and brain.state in [Brain.State.HUNT, Brain.State.STRIKE] and brain.at.distance_to(nora.at) < 1.9 \
			and brain.mood() == Wendigo.Mood.FURIOUS and stage.flame_at(nora.at).is_empty():
		_nora_danger += delta
		if _nora_danger > 0.8:
			_nora_danger = -8.0
			_hurt_nora()
	else:
		_nora_danger = move_toward(_nora_danger, 0.0, delta)


func _hurt_nora() -> void:
	state.nora_hits += 1
	_cue(&"swing", nora.at)
	if state.nora_hits >= 2:
		state.nora = "dead"
		run.campaign.set_fact("nora", "morta")
	_share()


func _tick_davi(delta: float) -> void:
	davi.moving = false
	match String(state.davi):
		"follow":
			var lead := _who(state.davi_with)
			if not lead.is_empty() and lead.free:
				davi.go(lead.at, DAVI_SPEED, 1.7, delta)
		"loose":
			# Só age quando há o que desfazer, e nunca com ele à vista.
			if state.charges.has(true) and not hunt.lured() and state.fuse < 0.0:
				_davi_wait -= delta
				if _davi_wait <= 0.0:
					state.davi = "sneak"
					davi.at = stage.mine(26.0, 14.0)
					_davi_goal = state.charges.find(true)
					_share()
		"sneak":
			if _davi_goal < 0 or not state.charges[_davi_goal]:
				state.davi = "flee"
			elif davi.go(stage.mine(1.4, Tunnels.TRAP_SUPPORTS[_davi_goal]), DAVI_SPEED, 1.0, delta):
				_davi_wait -= delta
				if _davi_wait < -5.0:
					state.charges[_davi_goal] = false
					state.wire = mini(state.wire, 0)
					state.mouth = maxi(0, int(state.mouth) - 1)
					_cue(&"take", davi.at)
					state.davi = "flee"
					_share()
			else:
				_davi_wait = 0.0
			# A luz o espanta.
			if hunt.hunters.any(func(prey: Dictionary) -> bool: return prey.free and prey.lit and prey.at.distance_to(davi.at) < 5.0 and stage.clear(prey.at, davi.at)):
				state.davi = "flee"
		"flee":
			if davi.go(stage.mine(26.0, 9.0), DAVI_SPEED * 1.25, 1.0, delta):
				state.davi = "loose"
				_davi_wait = randf_range(DAVI_WAIT.x, DAVI_WAIT.y) * 1.5
				_share()


# --- a isca e a explosão ---

func solo() -> bool:
	return hunt.hunters.size() < 2


func charges_needed() -> int:
	return 2 if solo() else 3


func soak_needed() -> int:
	return 1 if solo() else 2


func charges_set() -> int:
	return (state.charges as Array).count(true)


func armed() -> bool:
	return charges_set() >= charges_needed() and (state.wire == 2 or state.fuse >= 0.0)


## Quem está na galeria como isca, ou {}.
func bait() -> Dictionary:
	if state.davi == "bait":
		return {"kind": &"davi", "peer": 0, "at": davi.at}
	if state.nora == "bait":
		return {"kind": &"nora", "peer": 0, "at": nora.at}
	if state.meat:
		return {"kind": &"meat", "peer": 0, "at": stage.mine(0.6, 25.0)}
	for prey in hunt.hunters:
		if prey.free and Stage.in_gallery(prey.at) and Stage.depth(prey.at) < 30.0 and _still.get(prey.id, 0.0) > STILL:
			return {"kind": &"hunter", "peer": prey.id, "at": prey.at}
	return {}


func _tick_bait() -> void:
	var brain := hunt.brain as MineBrain
	if hunt.lured():
		var now := bait()
		var kind: StringName = brain.lure.kind
		var here: bool = not now.is_empty() and now.kind == kind
		if kind == &"hunter":
			# Quem se faz de isca pode recuar até a rampa sem perdê-lo.
			var prey := _who(brain.lure.peer)
			here = not prey.is_empty() and prey.free and Stage.below(prey.at) and Stage.depth(prey.at) < 40.0
			if here:
				brain.lure.at = prey.at if Stage.depth(prey.at) > 19.0 else stage.mine(0.0, 19.0)
		brain.lure.present = here
		return
	if armed() and hunt.may_lure():
		var found := bait()
		if not found.is_empty():
			if found.kind == &"nora":
				_tell("nora_bait", "Nora", Texts.NORA.bait)
			brain.begin_lure(found)


## Ninguém disparou a tempo.
func _on_bait_taken(kind: StringName, peer: int) -> void:
	match kind:
		&"hunter":
			var prey := _who(peer)
			if not prey.is_empty() and prey.free:
				hunt.brain.grab(prey.at - hunt.brain.at)
				hunt.captured.emit(peer)
				hunt.captivity.take(prey, hunt.hunters)
		&"nora":
			state.nora = "wait"
			_hurt_nora()
		&"davi":
			_kill_davi()
		&"meat":
			state.meat = false
	_share()


func _kill_davi() -> void:
	state.davi = "dead"
	run.campaign.set_fact("davi", "isca")


func _blast() -> void:
	var brain := hunt.brain as MineBrain
	var lured := hunt.lured()
	var beams := brain.beams_passed()
	var inside := brain.shown and Stage.in_gallery(brain.at)
	var soaked: bool = state.soak >= soak_needed()
	var power := charges_set() >= charges_needed()
	var full := lured and inside and beams >= 2 and power
	_boom.rpc(full, full and soaked)
	for prey in hunt.hunters:
		if prey.free and Stage.below(prey.at) and Stage.depth(prey.at) > 14.0 and Stage.depth(prey.at) < 57.0:
			prey.health = maxi(5, int(prey.health) - 60)
			hunt.wounded.emit(prey.id, prey.health)
	if state.nora in ["follow", "wait", "bait"] and Stage.in_gallery(nora.at):
		_hurt_nora()
	if state.davi == "bait" or state.davi == "follow" and Stage.in_gallery(davi.at):
		_kill_davi()
	state.meat = false
	state.fuse = -1.0
	if full and soaked:
		_win()
		return
	if full:
		# Só rocha: ele cava e volta.
		brain.lure = {}
		brain.vanish(BURIED)
		hunt.scares.hush()
		state.charges = [false, false, false]
		state.soak = 0
		state.wire = 0
		case.inv.discover("dug_out", hunt.hunters[0].id)
		_say.rpc("buried")
	else:
		if lured and inside and state.soak > 0:
			brain.scorch()
		elif lured:
			brain.end_lure()
		var gone := (state.charges as Array).rfind(true)
		if gone >= 0:
			state.charges[gone] = false
		state.soak = maxi(0, state.soak - 1)
		state.wire = mini(state.wire, 0)
	_share()


func _win() -> void:
	for prey in hunt.hunters:
		if hunt.captivity.held.has(prey.id):
			hunt.captivity._release(prey, stage.pantry, Captivity.AFTER_HEALTH, true)
	var brain := hunt.brain as MineBrain
	brain.lure = {}
	# Davi mudado some no mesmo fogo.
	if hunt.davi != null:
		hunt.davi.vanish()
	hunt.report(&"rite_done")
	state.over = true
	_share()


@rpc("authority", "call_local", "reliable")
func _boom(full: bool, over := false) -> void:
	trap.explode(full, over)
	_heard(&"boom", map.tunnels.at(0, 30, 1.0))
	_heard(&"rocks", map.tunnels.at(0, 40, 1.0))
	var near: float = 1.0 - clampf(case.local_hunter.global_position.distance_to(map.tunnels.global_position) / 120.0, 0.0, 1.0)
	var camera: Camera3D = case.local_hunter.camera
	create_tween().tween_method(func(left: float) -> void:
		camera.h_offset = left * near * 0.09 * sin(left * 71.0)
		camera.v_offset = left * near * 0.11 * sin(left * 97.0), 1.0, 0.0, 1.8 if full else 0.8)
	if case.local_hunter.global_position.distance_to(map.tunnels.global_position) < 40.0:
		_flash_veil(Color(1.0, 0.72, 0.4, 0.75), 0.9)


# --- o que se faz com [E] ---

func prey() -> Dictionary:
	return sync._prey(_me)


func carried(peer: int) -> Dictionary:
	return (state.carry as Dictionary).get(peer, {})


func has(peer: int, thing: String) -> int:
	return int(carried(peer).get(thing, 0))


func _load(peer: int, thing: String, amount: int) -> void:
	var bag: Dictionary = (state.carry as Dictionary).get_or_add(peer, {})
	bag[thing] = maxi(0, int(bag.get(thing, 0)) + amount)


## Preso, escondido ou arrastado: o carro e o mapa esperam.
func holds_me() -> bool:
	return case.local_hunter.captive in [&"caged", &"hidden", &"dragged", &"gone"]


## {do, id} do que está na mira, antes do que a investigação oferece.
func target(origin: Vector3, direction: Vector3) -> Dictionary:
	if case.local_hunter.captive == &"caged":
		return {"do": "shout", "id": ""}
	if int(prey().get("hidden", -1)) >= 0:
		return {"do": "leave", "id": ""}
	var best := {}
	var side := INF
	for entry: Dictionary in _offers():
		if not case.inv.sees(origin, direction, entry.at, entry.get("reach", 2.7), entry.get("radius", 0.55)):
			continue
		var offset: Vector3 = entry.at - origin
		var off := (offset - direction.dot(offset) * direction).length()
		if off < side:
			side = off
			best = {"do": entry.do, "id": entry.get("id", "")}
	return best


## Nada na mira, dentro da mina, com Nora na alavanca: [E] é o grito.
func shout_ready() -> bool:
	return state.nora == "lever" and _pull < 0.0 and Stage.below(stage.to_stage(case.local_hunter.global_position)) and not state.over


func _offers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var t := map.tunnels
	for peer: int in sync.view.held:
		# O resgate só conta de perto: de longe, nem se oferece.
		if peer != _me and sync.view.held[peer][0] == Captivity.Phase.MEMORY \
				and stage.to_stage(case.local_hunter.global_position).distance_to(sync.view.held[peer][2]) < Captivity.RESCUE_REACH - 0.1:
			out.append({"do": "rescue", "id": str(peer), "at": stage.to_world(sync.view.held[peer][2]) + Vector3.UP * 0.5, "radius": 0.9})
	var paiol := map.at("paiol", 0.0, 1.0, 2.1)
	if not state.paiol:
		out.append({"do": "force", "at": paiol, "radius": 0.8})
	else:
		if has(_me, "dyn") < 3:
			out.append({"do": "dyn", "at": paiol + Vector3(-0.3, 0, 0), "radius": 0.45})
		if state.reel == 0:
			out.append({"do": "reel", "at": paiol + Vector3(0.45, -0.3, 0), "radius": 0.4})
	if has(_me, "can") < 1:
		out.append({"do": "can", "id": "yard", "at": map.spot(23.6, -71.2, 0.3), "radius": 0.8})
		if state.mouth > 0:
			out.append({"do": "can", "id": "mouth", "at": trap.mouth_at(), "radius": 0.6})
	if state.ore:
		out.append({"do": "ore", "at": trap.mouth_at(), "radius": 0.6})
	for i in range(charges_needed()):
		if not state.charges[i] and has(_me, "dyn") > 0:
			out.append({"do": "charge", "id": str(i), "at": t.at(2.5, Tunnels.TRAP_SUPPORTS[i], 1.1), "radius": 0.6})
	if state.soak < soak_needed() and has(_me, "can") > 0:
		out.append({"do": "soak", "at": t.at(-1.6, 36.0, 0.1), "radius": 1.3, "reach": 3.4})
	if charges_set() >= charges_needed() and state.wire == 0 and has(_me, "reel") > 0:
		out.append({"do": "wire", "at": t.at(2.5, 22.0, 0.5), "radius": 0.6})
	if state.wire == 1 and has(_me, "reel") > 0:
		out.append({"do": "plug", "at": trap.lever_at(), "radius": 0.7})
	if state.wire == 2 and state.nora != "lever":
		out.append({"do": "lever", "at": trap.lever_at(), "radius": 0.6})
	if solo() and state.nora in ["dead", "tied"] and charges_set() >= charges_needed() and state.fuse < 0.0 and case.inv.has_item(_me, "lighter"):
		out.append({"do": "fuse", "at": t.at(2.5, 22.0, 1.4), "radius": 0.45})
	if has(_me, "meat") > 0 and not state.meat:
		out.append({"do": "meat_down", "at": t.at(0.6, 25.0, 0.2), "radius": 0.9})
	var mess := map.at("refeitorio", -2.0, 1.2, 4.6)
	out.append({"do": "door", "at": mess, "radius": 0.55})
	if state.meat_left > 0 and has(_me, "meat") < 1:
		out.append({"do": "meat", "at": map.at("refeitorio", -3.5, 1.3, 4.7), "radius": 0.45})
	if not state.pit and case.inv.has_item(_me, "lighter"):
		out.append({"do": "pit", "at": map.spot(Map.FIRE.x, Map.FIRE.y, 0.3), "radius": 0.9})
	if state.rope:
		out.append({"do": "descend", "at": map.vent(case.lair, 0.6), "radius": 1.0})
	if state.nora == "tied":
		out.append({"do": "untie", "at": stage.to_world(nora.at) + Vector3.UP * 0.7, "radius": 0.6})
	elif state.nora in ["follow", "wait", "lever", "bait"]:
		out.append({"do": "nora", "at": stage.to_world(nora.at) + Vector3.UP * 1.2, "radius": 0.5})
	elif state.nora == "car":
		out.append({"do": "nora", "at": case.world.car.global_position + Vector3.UP * 0.9, "radius": 0.8, "reach": 3.2})
	if state.davi in ["sneak", "flee", "follow", "bait"]:
		out.append({"do": "davi", "at": stage.to_world(davi.at) + Vector3.UP * 1.2, "radius": 0.6})
	elif state.davi == "locked":
		out.append({"do": "davi", "at": map.at("enfermaria", 0.0, 1.1, -3.6), "radius": 0.6})
	for i in range(stage.hides.size()):
		out.append({"do": "hide", "id": str(i), "at": stage.to_world(stage.hides[i].at) + Vector3.UP * 1.0, "radius": 0.5, "reach": 2.1})
	return out


func need(what: String, _id: String) -> float:
	return float(TIMES.get(what, 0.0))


func act(what: String, id: String) -> bool:
	match what:
		"hide": sync.ask(&"hide", int(id))
		"leave": sync.ask(&"leave")
		"rescue": pass
		"force", "dyn", "reel", "can", "ore", "charge", "soak", "wire", "plug", "lever", "fuse", "meat", "meat_down", "door", "pit", "descend", "untie", "nora", "davi", "shout":
			_do.rpc_id(1, what, id)
		_: return false
	return true


func hold_begun(what: String) -> void:
	match what:
		"rescue":
			_rescuing = true
			sync.ask(&"rescue", 1)
		"force": _noise.rpc_id(1, case.local_hunter.global_position)
		"soak": ItemAudio.play(self, "gas_pour", -4.0)
		"fuse", "pit": ItemAudio.play(self, "lighter_strike", -4.0)


@rpc("any_peer", "call_local", "reliable")
func _noise(at: Vector3) -> void:
	if _host:
		hunt.brain.provoke(&"noise", 8.0)
		_cue(&"force", stage.to_stage(at))


@rpc("any_peer", "call_local", "reliable")
func _do(what: String, id: String) -> void:
	if not _host or hunt.over:
		return
	var peer := multiplayer.get_remote_sender_id()
	peer = multiplayer.get_unique_id() if peer == 0 else peer
	var who := _who(peer)
	if who.is_empty():
		return
	if what == "shout":
		_shout(peer, who)
		return
	if not who.free or who.hidden >= 0:
		return
	var hunter: Hunter = case.hunters[peer]
	var t := map.tunnels
	var near := func(at: Vector3, reach := 3.8) -> bool: return hunter.global_position.distance_to(at) < reach
	match what:
		"force":
			if not near.call(map.at("paiol", 0, 0, 2.1)):
				return
			state.paiol = true
		"dyn", "reel":
			if not state.paiol or not near.call(map.at("paiol", 0, 0, 2.1)):
				return
			if what == "dyn":
				_load(peer, "dyn", 3 - has(peer, "dyn"))
				hunt.report(&"dynamite", peer)
				if not state.gun:
					state.gun = true
					state.ammo[SIGNALS] = 2
					case.inv.taken["flare_gun"] = true
					if not case.inv.give_item(peer, "flaregun"):
						case.inv.trunk["flaregun"] = true
						case._notify(peer, "A pistola sinalizadora não coube. Foi para o porta-malas.")
			elif state.reel == 0:
				state.reel = 1
				_load(peer, "reel", 1)
			_cue(&"take", who.at)
		"can":
			if has(peer, "can") > 0 or not near.call(trap.mouth_at() if id == "mouth" else map.spot(23.6, -71.2)):
				return
			if id == "mouth":
				if state.mouth <= 0:
					return
				state.mouth -= 1
			_load(peer, "can", 1)
			_cue(&"set", who.at)
		"ore":
			case._notify(peer, "Minério. Não pega fogo.")
			case.inv.discover("ore_sack", peer)
			return
		"charge":
			var i := int(id)
			if i < 0 or i >= 3 or state.charges[i] or has(peer, "dyn") < 1 or not near.call(t.at(2.0, Tunnels.TRAP_SUPPORTS[i])):
				return
			_load(peer, "dyn", -1)
			state.charges[i] = true
			hunt.report(&"charge", peer)
			_cue(&"set", who.at)
		"soak":
			if has(peer, "can") < 1 or not near.call(t.at(0, 36), 5.0):
				return
			_load(peer, "can", -1)
			state.soak += 1
			_cue(&"pour", who.at)
		"wire":
			if state.wire != 0 or has(peer, "reel") < 1 or charges_set() < charges_needed():
				return
			state.wire = 1
			_cue(&"take", who.at)
		"plug":
			if state.wire != 1 or not near.call(trap.lever_at()):
				return
			state.wire = 2
			_cue(&"click", stage.to_stage(trap.lever_at()))
			_say.rpc("ready")
		"lever":
			if state.wire != 2 or not near.call(trap.lever_at()):
				return
			_cue(&"click", stage.to_stage(trap.lever_at()))
			_blast()
			return
		"fuse":
			if not solo() or state.fuse >= 0.0 or charges_set() < charges_needed():
				return
			state.fuse = FUSE
			_cue(&"hiss", who.at)
		"meat":
			if state.meat_left < 1 or has(peer, "meat") > 0:
				return
			state.meat_left -= 1
			_load(peer, "meat", 1)
			_cue(&"take", who.at)
		"meat_down":
			if has(peer, "meat") < 1 or state.meat:
				return
			_load(peer, "meat", -1)
			state.meat = true
		"door":
			_at_door(peer)
			return
		"pit":
			if state.pit or not case.inv.has_item(peer, "lighter"):
				return
			state.pit = true
			_light(stage.to_stage(map.spot(Map.FIRE.x, Map.FIRE.y)), PIT_BURN, 5.5, "pit")
		"descend":
			if not state.rope or not near.call(map.vent(case.lair)):
				return
			who.at = stage.lair + Vector3(0, 0, 1.5)
			_lower.rpc(peer, who.at)
		"untie":
			if state.nora != "tied" or not near.call(stage.to_world(nora.at)):
				return
			state.nora = "follow"
			state.nora_with = peer
			_said["nora_free"] = true
			_cue(&"untie", nora.at)
			_say.rpc("nora")
		"nora":
			_nora_order(peer, who)
		"davi":
			_davi_order(peer, who)
	_share()


## O que se pede a Nora depende de onde se está.
func _nora_order(peer: int, who: Dictionary) -> void:
	var here := stage.to_world(who.at)
	if state.nora in ["car", "mess", "lever", "bait", "wait"]:
		if state.nora == "car" and here.distance_to(case.world.car.global_position) > 5.0:
			return
		state.nora = "follow"
		state.nora_with = peer
		return
	if here.distance_to(trap.lever_at()) < 4.5 and state.wire == 2:
		state.nora = "lever"
		nora.at = stage.to_stage(trap.lever_at()) + Vector3(0.9, 0, 0.5)
		nora.face(stage.gates[0][0])
		_tell("nora_lever", "Nora", _lever_line())
	elif Stage.in_gallery(who.at) and Stage.depth(who.at) < 32.0:
		state.nora = "bait"
		nora.at = stage.mine(0.0, 25.0)
		nora.face(stage.mine(0.0, 50.0))
	elif here.distance_to(case.world.car.global_position) < 6.0:
		state.nora = "car"
		nora.at = stage.to_stage(case.world.car.global_position)
		run.campaign.set_fact("nora", "salva")
	elif here.distance_to(map.at("refeitorio", -2.0, 0, 4.6)) < 5.0:
		state.nora = "mess"
		run.campaign.set_fact("nora", "salva")
	else:
		state.nora = "wait"


func _lever_proof() -> Array:
	for entry: Array in Texts.LEVER:
		if (entry[0] as Array).any(func(id: String) -> bool: return case.inv.found.has(id)):
			return entry
	return []


func _lever_line() -> String:
	var entry := _lever_proof()
	return Texts.LEVER_NONE if entry.is_empty() else entry[1]


func _davi_order(peer: int, who: Dictionary) -> void:
	match String(state.davi):
		"sneak", "flee":
			_tell("davi_caught", "", Texts.DAVI_CAUGHT)
			state.davi = "follow"
			state.davi_with = peer
		"locked", "bait":
			if state.davi == "locked":
				davi.at = who.at + Vector3(0.8, 0, 0)
				_tell("davi_comes", "", Texts.DAVI_COMES)
			state.davi = "follow"
			state.davi_with = peer
		"follow":
			var here := stage.to_world(who.at)
			if Stage.in_gallery(who.at) and Stage.depth(who.at) < 32.0:
				state.davi = "bait"
				davi.at = stage.mine(0.0, 25.0)
				davi.face(stage.mine(0.0, 50.0))
			elif here.distance_to(map.at("enfermaria", 0, 0, -3.6)) < 5.0 or here.distance_to(map.at("refeitorio", -2, 0, 4.6)) < 5.0:
				state.davi = "locked"
				run.campaign.set_fact("davi", "trancado")
			else:
				state.davi_with = peer


func _at_door(peer: int) -> void:
	if state.stove <= 0.0 and case.inv.has_item(peer, "lighter"):
		state.stove = FEED
		_line.rpc(Texts.STOVE_LIT, map.at("refeitorio", -2.0, 1.2, 4.6))
		return
	# Nora ficou ali dentro: quem bate pode chamá-la.
	if state.nora == "mess" and _said.has("door"):
		nora.at = stage.to_stage(map.at("refeitorio", -2.0, 0, 6.2))
		state.nora = "follow"
		state.nora_with = peer
		_share()
		return
	_said["door"] = true
	var lines: Array = Texts.DOOR_ALONE if "baltazar" in case.dead() else Texts.DOOR
	_voice_turn += 1
	_line.rpc(lines[_voice_turn % lines.size()], map.at("refeitorio", -2.0, 1.2, 4.6))


## Preso, chama o parceiro, e ele aprende a frase. Com Nora na alavanca, é a hora.
func _shout(peer: int, who: Dictionary) -> void:
	_line.rpc(Texts.VOICES[&"voice_shout"][0], stage.to_world(who.at) + Vector3.UP * 1.4)
	if who.held:
		state.heard = true
		_share()
	elif state.nora == "lever" and state.wire == 2 and _pull < 0.0:
		_pull = NORA_SLOW if _lever_proof().is_empty() else NORA_QUICK


@rpc("authority", "call_local", "reliable")
func _lower(peer: int, at: Vector3) -> void:
	var hunter: Hunter = case.hunters.get(peer)
	if hunter == null:
		return
	hunter.global_position = stage.to_world(at) + Vector3.UP * 0.1
	hunter.velocity = Vector3.ZERO
	if peer == _me:
		_veil.color = Color.BLACK
		_fade(0.0, 1.4)


# --- armas e fogo ---

func attack(id: int, slot: int, aim: Vector3) -> void:
	var who := _who(id)
	if who.is_empty() or not who.free or who.hidden >= 0:
		return
	var way := Vector3(aim.x, 0, aim.z).normalized()
	match slot:
		SHOTGUN:
			if state.ammo[LOADED] <= 0:
				return
			state.ammo[LOADED] -= 1
			case.cooldown[id] = 0.95
			case._play_attack.rpc(id, slot)
			_strike(who, aim, &"salt", SHOT_REACH, SHOT_ANGLE)
			run.campaign.set_supply("cartuchos", int(state.ammo[LOADED]) + int(state.ammo[SPARE]))
		FLARE:
			if state.ammo[FLARES] <= 0:
				case._notify(id, "Acabaram os sinalizadores.")
				return
			state.ammo[FLARES] -= 1
			case.cooldown[id] = 0.9
			case._play_attack.rpc(id, slot)
			_light(_land(who.at, way, 5.0), FLARE_BURN, Stage.FLAME_REACH, "flare")
			run.campaign.set_supply("sinalizador", int(state.ammo[FLARES]))
		FLARE_GUN:
			if state.ammo[SIGNALS] <= 0:
				case._notify(id, "Pistola sem cargas.")
				return
			state.ammo[SIGNALS] -= 1
			case.cooldown[id] = 1.1
			case._play_attack.rpc(id, slot)
			var hit := _strike(who, aim, &"fire", GUN_REACH, GUN_ANGLE)
			if not hit and hunt.davi != null and hunt.davi.shown and _in_line(who.at, way, hunt.davi.at, GUN_REACH, GUN_ANGLE):
				hunt.davi.repel(&"fire")
				hit = true
			_light(_land(who.at, way, 13.0) if not hit else hunt.brain.at, GUN_BURN, 5.2, "gun")
	_share()


func reload(id: int) -> bool:
	if case.cooldown[id] > 0.0 or not case.ShotgunAmmo.chamber_shells(state.ammo, SPARE):
		return false
	case.cooldown[id] = case.ShotgunAmmo.RELOAD_SECONDS
	case._play_reload.rpc(id)
	_share()
	return true


func _in_line(from: Vector3, way: Vector3, to: Vector3, reach: float, angle: float) -> bool:
	var toward := to - from
	return toward.length() < reach and (toward.length() < 0.6 or way.angle_to(Vector3(toward.x, 0, toward.z)) < deg_to_rad(angle)) and stage.clear(from, to)


func _strike(who: Dictionary, aim: Vector3, item: StringName, reach: float, angle: float) -> bool:
	var flat := Vector3(aim.x, 0, aim.z)
	if flat.length() < 0.05 or not _in_line(who.at, flat.normalized(), hunt.brain.at, reach, angle):
		return false
	if hunt.lured():
		# Ferido no meio da armadilha, ele foge.
		if hunt.brain.shown:
			(hunt.brain as MineBrain).scorch()
			return true
		return false
	return hunt.ward(item, who.at, reach)


func _land(from: Vector3, way: Vector3, far: float) -> Vector3:
	for share: float in [1.0, 0.7, 0.45, 0.25]:
		var spot := from + way * far * share
		if stage.clear(from, spot):
			return spot
	return from


func _light(at: Vector3, seconds: float, reach: float, kind: String) -> void:
	stage.flames.append({"at": Vector3(at.x, 0, at.z), "left": seconds, "reach": reach})
	_burn.rpc(stage.to_world(at), seconds, kind)
	# Fogo no combustível derramado não perdoa.
	if state.soak > 0 and Stage.in_gallery(at) and absf(Stage.depth(at) - 36.0) < 9.0:
		state.soak = 0
		case._notify_all("O combustível queimou.")


@rpc("authority", "call_local", "reliable")
func _burn(at: Vector3, seconds: float, kind: String) -> void:
	var fire := ItemFx.ritual_fire(self, at, Vector2(0.5, 0.5) if kind == "pit" else Vector2(0.12, 0.12))
	var glow := OmniLight3D.new()
	glow.light_color = Color("#ff9a4a") if kind == "pit" else Color("#ff5a3a")
	glow.light_energy = 3.0
	glow.omni_range = 11.0
	fire.add_child(glow)
	glow.position = Vector3.UP * 0.8
	_fires.append({"node": fire, "left": seconds, "glow": glow})


func _on_effect(what: StringName, data: Dictionary) -> void:
	if _host and what == &"flash":
		var who := _who(data.peer)
		var way: Vector3 = data.direction * Vector3(1, 0, 1)
		if not who.is_empty() and who.free and way.length() > 0.1:
			hunt.flash(who.at, way.normalized())


# --- estado ---

@rpc("any_peer", "call_remote", "reliable")
func _ask_state() -> void:
	if _host:
		_receive.rpc_id(multiplayer.get_remote_sender_id(), state)


func _share() -> void:
	if sync.online():
		_receive.rpc(state)
	_draw_state()


@rpc("authority", "call_remote", "reliable")
func _receive(now: Dictionary) -> void:
	state = now
	_draw_state()


func _draw_state() -> void:
	if _stopped:
		return
	for id: int in case.supplies:
		case.supplies[id] = state.ammo
	trap.draw(state, charges_needed())
	_porch.visible = state.stove > 0.0


## O que se leva nas mãos e nos bolsos, para a leitura curta da tela.
func tag() -> String:
	var parts := PackedStringArray()
	for entry: Array in [["dyn", "%d cargas", "1 carga"], ["can", "%d galões", "1 galão"], ["reel", "", "carretel de fio"], ["meat", "", "carne"]]:
		var amount := has(_me, entry[0])
		if amount > 0:
			parts.append(entry[2] if amount == 1 else entry[1] % amount)
	if state.fuse >= 0.0:
		parts.append("pavio: %d s" % ceili(state.fuse))
	return " · ".join(parts)


# --- acontecimentos ---

func _on_event(kind: StringName, peer: int, value: int) -> void:
	var mine := peer == _me
	var hunter: Hunter = case.hunters.get(peer)
	match kind:
		&"wounded":
			if mine:
				_flash_veil(Color(0.5, 0.0, 0.0, 0.55), 0.6)
		&"blackout":
			if hunter != null:
				hunter.blackout(value / 1000.0)
		&"captured":
			if hunter != null:
				hunter.drag_yaw = sync.view.yaw
				hunter.set_captive(&"dragged")
				_drag_time = 0.0
				_heard(&"haul", hunter.global_position)
			if mine:
				case.drop_hands()
				_fade(1.0, 1.2, MineCaptivity.DRAG_SECONDS - 1.3)
			else:
				say("dragged")
			if _host:
				var route: Array = [_who(peer).at] + Array(stage.path(_who(peer).at, stage.lair))
				_groove.rpc(route)
		&"entered":
			if hunter != null:
				hunter.set_captive(&"caged")
				hunter.lamp.visible = false
				hunter.global_position = stage.to_world(stage.pantry) + Vector3.UP * 0.05
				var toward := stage.nora_spot - stage.pantry
				hunter.rotation.y = atan2(-toward.x, -toward.z)
				hunter.look_center = hunter.rotation.y
				hunter.look_limit = 1.5
			if mine:
				_fade(0.0, 1.6)
				case._show_notice(Texts.WAKE_NORA if state.nora == "tied" else Texts.WAKE_ALONE)
				if state.nora == "tied":
					get_tree().create_timer(3.5).timeout.connect(func() -> void:
						if is_inside_tree() and not _stopped:
							_line(("Nora: " + Texts.NORA.tied) if solo() else "Nora: " + Texts.NORA.arrive, stage.to_world(stage.nora_spot) + Vector3.UP))
		&"freed":
			if hunter != null:
				hunter.set_captive(&"")
				hunter.look_limit = 0.0
			if mine:
				_veil.color = Color(0, 0, 0, 0)
		&"expired":
			if hunter != null:
				hunter.set_captive(&"gone")
			if mine:
				_fade(0.85, 1.0)
				case._show_notice("Você não volta esta noite. O parceiro segue sozinho.")
		&"placed":
			if hunter != null:
				var spot := _who(peer)
				hunter.global_position = stage.to_world(spot.at) + Vector3.UP * 0.05
				hunter.velocity = Vector3.ZERO
				if stage.hides.any(func(hide: Dictionary) -> bool: return (hide.at as Vector3).distance_to(spot.at) < 0.1):
					_tuck(hunter, spot.at)
				elif hunter.captive == &"hidden":
					hunter.set_captive(&"")
					hunter.look_limit = 0.0


func _tuck(hunter: Hunter, at: Vector3) -> void:
	for hide in stage.hides:
		if (hide.at as Vector3).distance_to(at) < 0.1:
			var out: Vector3 = hide.front - hide.at
			hunter.rotation.y = atan2(-out.x, -out.z)
			hunter.look_center = hunter.rotation.y
			hunter.look_limit = 0.7
	hunter.lamp.visible = false
	hunter.set_captive(&"hidden")


@rpc("authority", "call_local", "reliable")
func _loosened(peer: int, _quiet: bool) -> void:
	if peer == _me:
		case._show_notice("A corda cedeu. Ele saiu. Em silêncio.")


## Os sulcos de quem foi arrastado, do lugar da captura até a despensa.
@rpc("authority", "call_local", "reliable")
func _groove(route: Array) -> void:
	for i in range(route.size() - 1):
		var from: Vector3 = route[i]
		var to: Vector3 = route[i + 1]
		if Stage.below(from) != Stage.below(to):
			continue
		var count := int(from.distance_to(to) / 0.9)
		for k in range(count):
			var spot := from.lerp(to, (k + 0.5) / maxf(count, 1.0))
			var mark := MeshInstance3D.new()
			var mesh := PlaneMesh.new()
			mesh.size = Vector2(0.42, 0.95)
			mark.mesh = mesh
			mark.material_override = _groove_skin()
			mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mark.visibility_range_end = 60.0
			_grooves.add_child(mark)
			mark.global_position = stage.to_world(spot) + Vector3.UP * 0.035
			var way := to - from
			mark.global_rotation.y = atan2(-way.x, -way.z)


var _skin: StandardMaterial3D


func _groove_skin() -> StandardMaterial3D:
	if _skin == null:
		_skin = StandardMaterial3D.new()
		_skin.albedo_color = Color(0.16, 0.09, 0.08, 0.6)
		_skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_skin.roughness = 0.9
	return _skin


# --- falas ---

## Só no anfitrião; cada fala, uma vez.
func _tell(id: String, who: String, line: String) -> void:
	if _said.has("told_" + id):
		return
	_said["told_" + id] = true
	_line.rpc((who + ": " if not who.is_empty() else "") + line, stage.to_world(nora.at if who == "Nora" else davi.at) + Vector3.UP * 1.4)


## Legenda para quem está perto.
@rpc("authority", "call_local", "reliable")
func _line(text: String, at: Vector3) -> void:
	if at.distance_to(case.local_hunter.global_position) > 28.0:
		return
	case._show_notice(text)
	case.notice_time = 2.4 + text.length() * 0.05
	if text == Texts.VOICES[&"voice_shout"][0]:
		# O grito de quem está preso; é este timbre que ele repete depois.
		case.say_as(Texts.VOICES[&"voice_shout"][1], text, at, 1.0, 0.0, 34.0)
	for who: String in ["nora", "davi", "zulmira", "baltazar", "beto"]:
		if text.to_lower().begins_with(who):
			case.say_as(who, text, at, 1.0, -3.0, 34.0)


@rpc("authority", "call_local", "reliable")
func _say(id: String) -> void:
	say(id)


func say(id: String) -> void:
	if _said.has(id) or not Texts.ASIDES.has(id) or holds_me():
		return
	_said[id] = true
	case._show_notice("“%s”" % Texts.ASIDES[id])
	case.notice_time = 4.5


## A imitação: a mesma frase, do mesmo jeito, vinda do alto.
func _imitate(kind: StringName, at: Vector3) -> void:
	var gone: Array = case.dead()
	if kind == &"voice_pine":
		kind = &"voice_baltazar" if "baltazar" in gone and int(at.x) % 2 == 0 else (&"voice_inacio" if "inacio" in gone and int(at.z) % 2 == 0 else &"voice_pine")
	elif kind == &"voice_partner":
		kind = &"voice_shout" if state.heard else &"voice_davi"
	var entry: Array = Texts.VOICES[kind]
	var from := at + Vector3.UP * Stage.CANOPY
	if from.distance_to(case.local_hunter.global_position) > 42.0 or holds_me():
		return
	case._show_notice(entry[0])
	case.notice_time = 5.0
	case.say_as(entry[1], entry[0], from, 1.35, 3.0, 46.0)
	get_tree().create_timer(5.2).timeout.connect(func() -> void:
		if is_inside_tree() and not _stopped:
			say("voice_solo" if hunt.hunters.size() < 2 else "voice"))


# --- desenho ---

func _process(delta: float) -> void:
	_draw_creature(delta)
	_draw_davi_beast(delta)
	_draw_people(delta)
	_draw_walkers(delta)
	_drag_people(delta)
	for fire in _fires.duplicate():
		fire.left -= delta
		(fire.glow as OmniLight3D).light_energy = 3.0 * clampf(fire.left / 4.0, 0.0, 1.0) * randf_range(0.85, 1.1)
		if fire.left <= 0.0:
			(fire.node as Node).queue_free()
			_fires.erase(fire)
	if _rescuing and String(case._hold.get("do", "")) != "rescue":
		_rescuing = false
		sync.ask(&"rescue", 0)
	case.inv.creature_at = stage.to_world(sync.view.at)
	case.inv.creature_mood = sync.view.mood


func busy_near() -> bool:
	return sync.view.shown or sync.view.over


func rescue_share() -> float:
	for peer: int in sync.view.held:
		if peer != _me:
			return clampf(float(sync.view.held[peer][5]) / Captivity.RESCUE_SECONDS, 0.0, 1.0)
	return 0.0


func threat() -> Vector3:
	return Vector3(0, -500, 0) if sync.view.over else stage.to_world(sync.view.at) + Vector3.UP


func _build_view() -> void:
	var made: Array[CreatureView] = []
	for tall: float in [2.3, 1.9]:
		var body := CreatureView.new()
		body.ground = func(at: Vector3) -> float: return at.y
		add_child(body)
		body.setup(Wendigo.new(), "creatures/wendigo", "wendigo", tall)
		made.append(body)
	creature = made[0]
	davi_beast = made[1]
	for i in range(2):
		if made[i].clips.skeleton != null:
			made[i]._skins.append_array(Rags.wear(made[i].clips.skeleton, "creatures/" + ["wendigo_tomas", "wendigo_davi"][i]))
	creature.stepped.connect(func(at: Vector3) -> void:
		_step = (_step + 1) % 3
		if not _clip in MineBrain.ALOFT and at.distance_to(case.local_hunter.global_position) < 18.0:
			var file := "step_%d" % (_step + 1) if at.y < map.tunnels.global_position.y - 2.0 or not map.inside(at).is_empty() else "#snow_step_%d" % (_step + 1)
			_sound(file, at, 3.0 if sync.view.shown else -8.0, 0.8))
	_grooves = Node3D.new()
	add_child(_grooves)
	# De noite a porta do refeitório está trancada, com a luz por cima.
	var door := Node3D.new()
	add_child(door)
	door.global_position = map.at("refeitorio", -2.0, 0.0, 4.5)
	var b := Builder.new(door)
	b.box(Vector3(1.3, 2.15, 0.1), Vector3(0, 1.075, 0), "wood_dark")
	for lift: float in [0.4, 1.7]:
		b.box(Vector3(1.2, 0.14, 0.05), Vector3(0, lift, 0.07), "planks", false)
	b.finish()
	_porch = OmniLight3D.new()
	_porch.light_color = Color("#ff9a4a")
	_porch.light_energy = 2.6
	_porch.omni_range = 9.0
	door.add_child(_porch)
	_porch.position = Vector3(0, 2.4, 1.1)
	_nora_figure = map._figure("nora", 1.62)
	add_child(_nora_figure)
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


## Quanto acima do chão ele está agora.
func _lift() -> float:
	if _clip == &"leap":
		return Stage.CANOPY + 1.6 * sin(clampf(_clip_time / 1.3, 0.0, 1.0) * PI)
	if _clip in MineBrain.ALOFT:
		return Stage.CANOPY
	if _clip == &"drop":
		return Stage.CANOPY * (1.0 - pow(clampf(_clip_time / 0.45, 0.0, 1.0), 2.0))
	return 0.0


func _draw_creature(delta: float) -> void:
	var view: Dictionary = sync.view.duplicate()
	if view.clip != _clip:
		_clip = view.clip
		_clip_time = 0.0
	_clip_time += delta
	view.at = stage.to_world(sync.view.at) + Vector3.UP * _lift()
	if _clip in MineBrain.ALOFT:
		# Na ponta do galho, do lado de quem olha, e não dentro do tronco.
		view.at += Vector3(-sin(view.yaw), 0, -cos(view.yaw)) * 3.1
	creature.draw(view, delta)
	if view.state != _last_state:
		if view.state == Brain.State.GRAB:
			_play(&"grab", sync.view.at)
		elif view.state == Brain.State.HURT:
			_play(&"fire" if view.clip == &"fire" else &"salt", sync.view.at)
		elif view.state == Brain.State.BANISH:
			get_tree().create_timer(3.2).timeout.connect(func() -> void:
				if is_inside_tree():
					case._show_notice(Texts.LAST_WORD)
					case.notice_time = 4.0
					case.say_as("tomas", Texts.LAST_WORD, creature.global_position + Vector3.UP * 2.0, 1.5, 6.0, 90.0))
	_last_state = view.state
	_voice_wait -= delta
	if _voice_wait > 0.0 or view.over:
		return
	_voice_wait = randf_range(5.0, 11.0)
	var near: float = (view.at as Vector3).distance_to(case.local_hunter.global_position)
	if view.state != Brain.State.AWAY and (view.shown and near < 16.0 or near < 5.0) \
			and not view.state in [Brain.State.WARN, Brain.State.GRAB, Brain.State.HURT, Brain.State.ROAR, Brain.State.BANISH]:
		_sound("#" + MOODS[view.mood], view.at, 0.0 if view.shown else -9.0, 1.0)


func _draw_davi_beast(delta: float) -> void:
	var from: Dictionary = {} if hunt.davi == null else {"at": hunt.davi.at, "yaw": hunt.davi.yaw, "shown": hunt.davi.shown, "clip": hunt.davi.clip, "state": hunt.davi.state}
	if not _host:
		from = _far
	if from.is_empty():
		davi_beast.visible = false
		return
	_davi_view.merge(from, true)
	var view := _davi_view.duplicate()
	view.at = stage.to_world(view.at)
	davi_beast.draw(view, delta)


## Quem é arrastado segue atrás dele, de costas no chão.
func _drag_people(delta: float) -> void:
	_drag_time += delta
	for peer: int in sync.view.held:
		var hunter: Hunter = case.hunters.get(peer)
		if hunter == null or sync.view.held[peer][0] != Captivity.Phase.GRAB or hunter.captive != &"dragged":
			continue
		var by_davi: bool = _davi_view.shown and _davi_view.state == Brain.State.GRAB
		var from: Vector3 = _davi_view.at if by_davi else sync.view.at
		var yaw: float = _davi_view.yaw if by_davi else sync.view.yaw
		var goal := stage.to_world(from + Vector3(sin(yaw), 0, cos(yaw)) * 1.6) + Vector3.UP * 0.05
		hunter.global_position = goal if hunter.global_position.distance_to(goal) > 5.0 else hunter.global_position.lerp(goal, minf(1.0, delta * 8.0))
		# A lanterna bate no chão, presa ao pulso, e falha: ele aparece em clarões, com breu no meio.
		# Menos de três clarões por segundo, por quem tem fotossensibilidade.
		hunter.lamp.visible = _drag_time > 0.7 and sin(_drag_time * 3.1) + 0.7 * sin(_drag_time * 7.3 + 1.0) > 0.15
		hunter.drag_yaw = lerp_angle(hunter.drag_yaw, yaw, minf(1.0, delta * 5.0))


func _draw_walkers(delta: float) -> void:
	var free: bool = state.nora in ["tied", "follow", "wait", "lever", "bait"]
	# Sentada, encostada na parede; morta, deitada.
	if _nora_figure.has_meta(&"rig"):
		_nora_figure.get_meta(&"rig").seat = 1.5 if state.nora == "tied" else -1.0
	_pose(_nora_figure, nora, free or state.nora == "dead", 0.0 if state.nora == "tied" else NORA_SPEED, delta, 0.8 if state.nora == "tied" else 0.0)
	if state.nora == "dead":
		_nora_figure.rotation.x = -PI * 0.5
	var davi_figure: Node3D = map.people.get("davi")
	if davi_figure != null:
		var out: bool = state.davi in ["sneak", "flee", "follow", "bait"]
		_pose(davi_figure, davi, out, DAVI_SPEED, delta)


func _pose(figure: Node3D, walker: Walker, on: bool, speed: float, delta: float, low := 0.0) -> void:
	figure.visible = on
	if not on:
		return
	var goal := stage.to_world(walker.at) + Vector3.DOWN * low
	figure.global_position = goal if figure.global_position.distance_to(goal) > 3.0 else figure.global_position.lerp(goal, minf(1.0, delta * 10.0))
	figure.rotation = Vector3(0, lerp_angle(figure.rotation.y, walker.yaw, minf(1.0, delta * 8.0)), 0)
	if figure.has_meta(&"rig"):
		figure.get_meta(&"rig").animate(delta, speed if walker.moving else 0.0)


## Quem está preso some do lugar para o parceiro; fica o corpo amarrado na despensa.
func _draw_people(delta: float) -> void:
	for peer: int in case.hunters:
		if peer == _me:
			continue
		var held: bool = sync.view.held.has(peer) and sync.view.held[peer][0] != Captivity.Phase.GRAB
		if held:
			(case.hunters[peer] as Hunter).visible = false
		elif not (case.hunters[peer] as Hunter).visible and not case.world.is_seated(peer) and run.scene == null:
			(case.hunters[peer] as Hunter).visible = true
		if not held:
			if _bodies.has(peer):
				(_bodies[peer] as Node3D).hide()
			continue
		if not _bodies.has(peer):
			_bodies[peer] = _build_body(peer)
		(_bodies[peer] as Node3D).global_position = stage.to_world(sync.view.held[peer][2])
		(_bodies[peer] as Node3D).visible = sync.view.held[peer][0] == Captivity.Phase.MEMORY
		(_animators[peer] as CharacterAnimator).update_hunter(delta, 0.0, 0.0, true, false)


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


# --- sons ---

## Só no anfitrião; sai nos dois.
func _cue(kind: StringName, at: Vector3) -> void:
	hunt.cue.emit(kind, at)


func _play(kind: StringName, at: Vector3) -> void:
	var here := stage.to_world(at)
	if String(kind).begins_with("voice_"):
		_imitate(kind, here)
		return
	if kind == &"nudge" and sync.view.clip in MineBrain.ALOFT:
		# Na copa, o que chama o olhar é a neve que ele derruba.
		kind = &"snow"
	if kind == &"snow":
		for i in range(3):
			ItemFx.puff(self, here + Vector3(0.8, Stage.CANOPY - 1.0 - i * 2.2, 0.6), Color(0.8, 0.86, 0.92, 0.45), 0.35, 18, Vector3(0, -3.5, 0), 1.5)
	if kind == &"roof":
		here += Vector3.UP * 4.0
		if case.inv.found.has("help_beto") and case.local_hunter.global_position.distance_to(here) < 30.0:
			case._show_notice(Texts.ROOF)
	if kind == &"afraid" and _host and case.inv.conclusion("weakness") != "fire" and not hunt.hunters.is_empty():
		# Quem marcou outra coisa no quadro vê o erro na própria noite.
		case.inv.discover("stopped_by_light", hunt.hunters[0].id)
	_heard(kind, here)


func _heard(kind: StringName, at: Vector3) -> void:
	if not is_inside_tree():
		return
	if kind == &"steps":
		for i in range(3):
			get_tree().create_timer(i * 0.55).timeout.connect(_sound.bind("step_%d" % (i + 1), at, 4.0, 0.8))
		return
	if not SOUNDS.has(kind):
		return
	var pitch: float = SOUNDS[kind][2]
	if kind == &"warn":
		# O ar puxado dura exatamente o aviso.
		pitch = 2.0 / maxf(hunt.profile.warning[sync.view.act - 1], 0.5)
	var file: String = SOUNDS[kind][0]
	if SOUNDS[kind].size() > 3:
		file += "_%d" % randi_range(1, SOUNDS[kind][3])
	_sound(file, at, SOUNDS[kind][1], pitch)


func _sound(file: String, at: Vector3, volume: float, pitch: float) -> void:
	if not is_inside_tree():
		return
	if not _streams.has(file):
		_streams[file] = Audio.clip("res://assets/audio/%s.ogg" % (file.substr(1) if file.begins_with("/") else "mina/" + file.substr(1) if file.begins_with("#") else ("fazenda/" + file.substr(1) if file.begins_with("@") else "ghost/" + file)))
	if _streams[file] == null:
		return
	var voice := AudioStreamPlayer3D.new()
	voice.stream = _streams[file]
	voice.volume_db = volume
	voice.pitch_scale = pitch * randf_range(0.96, 1.04)
	# A explosão se ouve do acampamento inteiro.
	voice.unit_size = 26.0 if file == "#explosion" else 6.0
	voice.max_distance = 320.0 if file == "#explosion" else 60.0
	voice.bus = &"SFX"
	add_child(voice)
	voice.global_position = at + Vector3.UP
	voice.finished.connect(voice.queue_free)
	voice.play()
