## Uma noite em Porto Amaro: junta o diretor (port_hunt.gd), a rede da B4 (hunt_sync.gd), a cidade
## armada (port_mob.gd), os originais presos, o reencontro e a última fotografia (port_row.gd). O
## anfitrião decide; os dois desenham. As margens são de port_tide.gd.
extends Node3D

const Map := preload("res://scripts/cases/porto/port_map.gd")
const Folk := preload("res://scripts/cases/porto/port_folk.gd")
const Stage := preload("res://scripts/cases/porto/port_stage.gd")
const Hunt := preload("res://scripts/cases/porto/port_hunt.gd")
const PortBrain := preload("res://scripts/cases/porto/port_brain.gd")
const PortActs := preload("res://scripts/cases/porto/port_acts.gd")
const PortCaptivity := preload("res://scripts/cases/porto/port_captivity.gd")
const Mob := preload("res://scripts/cases/porto/port_mob.gd")
const Row := preload("res://scripts/cases/porto/port_row.gd")
const Tide := preload("res://scripts/cases/porto/port_tide.gd")
const Texts := preload("res://scripts/cases/porto/port_night_texts.gd")
const DayTexts := preload("res://scripts/cases/porto/port_texts.gd")
const Metamorfo := preload("res://scripts/cases/porto/port_profile.gd")
const Marks := preload("res://scripts/cases/porto/port_marks.gd")
const Body := preload("res://scripts/creatures/metamorfo_body.gd")
const Sync := preload("res://scripts/ai/hunt_sync.gd")
const Brain := preload("res://scripts/ai/creature_brain.gd")
const Captivity := preload("res://scripts/ai/captivity.gd")
const Hunter := preload("res://scripts/hunter.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const CharacterAnimator := preload("res://scripts/character_animator.gd")
const Audio := preload("res://scripts/case_audio.gd")
const ItemAudio := preload("res://scripts/item_audio.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Art := preload("res://scripts/world/art.gd")

const SHOTGUN := 2
const BLADE := 16
const LOADED := 0
const SPARE := 3
const SHOT_REACH := 14.0
const SHOT_ANGLE := 9.0
const BLADE_REACH := 2.5
const BLADE_ANGLE := 32.0
const BLADE_HURT := 30
const CHARGES := 5
const MOST_HELD := 5
## De quanto em quanto tempo ele prende mais alguém, depois do primeiro ato.
const SWAP := Vector2(110, 160)
## Um crime por vez faz a cidade crescer.
const CRIME_GAP := 45.0
const ARMED_MAX := 5
const MEET := 15.0
const TRUST_REACH := 2.6
const SHARE_EVERY := 0.5
const WALK_EVERY := 1.0 / 12.0
const ESCORT_SPEED := 2.9
const PROOF_REACH := 7.5
const TIMES := {"force": 4.0, "mag": 1.0, "blade": 0.6, "untie": 2.0, "rescue": 3.4, "trust": 1.0, "frame": 0.8, "arm": 1.6, "name": 1.2, "proof": 0.8, "irene": 0.8, "gate": 1.5, "raft": 0.8}
const PORCHES := {"lanchonete": Color("#ffb566"), "delegacia": Color("#ffb566"), "nico": Color("#c8261a"), "jonas": Color("#ffb566"), "icehouse": Color("#ffb566"), "galpao": Color("#ffb566"), "donato": Color("#ffb566")}
## Quem ele pode prender, fora os três: gente que não se arma nem ajuda.
const POOL := ["vilma", "rosalia"]

## Arquivo, volume, tom e, se houver, variações. "/" é do jogo; "+", dos itens; sem marca, do porto.
const SOUNDS := {
	&"glass": ["glass", 5.0, 1.0, 2], &"chair": ["chair", 2.0, 1.0, 3], &"shutter": ["shutter", 5.0, 1.0, 3], &"nudge": ["peel", 1.0, 1.0, 3],
	&"steps": ["step", 2.0, 1.0, 3], &"warn": ["warn", 5.0, 1.0, 3], &"swing": ["swing", 4.0, 1.0], &"rage": ["rage", 5.0, 1.0], &"grab": ["grab", 5.0, 1.0],
	&"salt": ["hurt", 5.0, 1.0], &"silver": ["hurt", 5.0, 1.12], &"body": ["/ghost/knock", 2.0, 0.9], &"release": ["unmask", 2.0, 0.9], &"bulb": ["/ghost/bulb", -6.0, 1.0],
	&"hand": ["peel", 3.0, 0.8, 3], &"touch": ["peel", -3.0, 0.9, 3], &"force": ["/ghost/slam", 4.0, 0.9], &"take": ["+pickup", 0.0, 1.0], &"shot": ["shotgun_far", 7.0, 1.0],
	&"cock": ["cock", 2.0, 1.0], &"flash": ["magnesium", 9.0, 1.0], &"dark": ["lights_out", 4.0, 1.0], &"lit": ["lights_on", 1.0, 1.0], &"frame": ["easel", 0.0, 1.0],
	&"load": ["load", 1.0, 1.0], &"held": ["held", 1.0, 1.0, 2], &"murmur": ["murmur", 1.0, 1.0, 2], &"unmask": ["unmask", 6.0, 1.0], &"washed": ["washed", 3.0, 1.0],
}

var case: Node3D
var run: Node
var tide: Tide
var map: Map
var stage := Stage.new()
var hunt := Hunt.new()
var sync := Sync.new()
var mob := Mob.new()
var row := Row.new()
## Igual nos dois. `held`: originais no covil, em ordem de cadeira.
var state := {"carry": {}, "box": [CHARGES, CHARGES], "blade": true, "print": 0, "held": [], "free": [], "open": false, "jailed": "", "face": "", "met": false,
	"double": 0, "hurt": {}, "dead": [], "row": {}, "ammo": [0, 0, 0, 0], "escort": ["", 0], "over": false}
## Como ele está vestido agora: {form, worn, pose}.
var mask := {"form": "self", "worn": 0, "pose": {}}
var crowd: Array = []
var escort := {"at": Vector3.ZERO, "yaw": 0.0, "moving": false}
## Sinais que ele já viu a dupla fazer.
var learned: Array = []
var _me := 1
var _host := true
var _stopped := false
var _body: Body
var _forms: Dictionary = {}
var _gear: Dictionary = {}
var _seated_figures: Array[Node3D] = []
var _seat_key := ""
var _prisoners: Dictionary = {}
var _veil: ColorRect
var _easel: Node3D
var _tripod: Node3D
var _last_at: Dictionary = {}
var _pace: Dictionary = {}
var _signing: Dictionary = {}
var _said: Dictionary = {}
var _told: Dictionary = {}
var _rescuing := false
var _share_wait := 0.0
var _walk_wait := 0.0
var _swap_wait := 130.0
var _crime_wait := 0.0
var _knock_wait := 12.0
var _meet_wait := 0.0
var _last_state := -1
var _last_form := ""
var _voice_wait := 6.0
## Quem está com a mão no sinal: animador -> [sinal, até quando].
var _hands: Dictionary = {}
var _sign_shown := -1
var _escort_path := PackedVector3Array()
var _escort_again := 0.0


func _ready() -> void:
	name = "Night%d" % run.campaign.night
	_me = multiplayer.get_unique_id()
	_host = multiplayer.is_server()
	# Depois dos caçadores: o gesto do sinal vai por cima da pose deles.
	process_priority = 10
	map = case.map
	tide.night = self
	stage.build(map, case.lair)
	hunt.setup(Metamorfo.new(), stage, run.campaign.state.case_seed * 17 + run.campaign.night)
	sync.name = "HuntSync"
	add_child(sync)
	mob.stage = stage
	mob.rng.seed = hunt.rng.randi()
	row.rng.seed = hunt.rng.randi()
	_build_view()
	sync.cue.connect(_play)
	sync.event.connect(_on_event)
	if _host:
		for peer: int in run.campaign.peers:
			join(peer)
		_set_table()
		mob.shouted.connect(func(who: String, line: int) -> void:
			if line == 0:
				_cue(&"cock", mob.people[who].at)
			_line.rpc(who, Texts.ACCUSED if line == 0 and _told.has("crime") and hunt.rng.randf() < 0.4 else Texts.MOB[who][line], mob.people[who].at))
		mob.fired.connect(_on_fired)
		hunt.crime.connect(_on_crime)
		row.flashed.connect(_on_flashed)
		row.dark_began.connect(_on_dark)
		row.lit.connect(func() -> void:
			hunt.brain.vanish(9999.0)
			_cue(&"lit", stage.lair)
			_share())
		row.laughed.connect(func() -> void: _cue(&"rage", stage.seats[maxi(0, row.him())]))
		row.won.connect(_win)
	sync.setup(hunt, stage)
	case.inv.effect.connect(_on_effect)
	_draw_state()
	if _host:
		run.use_hunt(hunt)
		run.hunt.ending = _ending
	else:
		_ask_state.rpc_id(1)
	map.show_prisoner(false)
	for who: String in map.people:
		(map.people[who] as Node3D).visible = who in ["nico", "irene"] and not who in case.dead()


## O que o dia deixou pronto.
func _set_table() -> void:
	var stock: Dictionary = run.campaign.state.supplies
	var board: Dictionary = run.link.conclusions()
	var shells := int(stock.get("cartuchos", 4))
	state.ammo = [mini(6, shells), 0, 0, maxi(0, shells - 6)]
	state.box = [int(stock.get("magnesio", CHARGES)), CHARGES]
	state.open = board.get("lair", "") == case.lair
	state.print = 1 if case.inv.found.has("portrait") or board.get("weakness", "") == "portrait" else 0
	state.held = (run.campaign.fact("held", []) as Array).duplicate()
	state.dead = (run.campaign.fact("killed", []) as Array).duplicate()
	if not case.copy in state.held:
		state.held.append(case.copy)
	var known: bool = board.get("extra", "") == case.copy
	state.face = case.copy
	if known:
		# Sem o rosto do dia, ele começa com outro, e a cidade sai com menos gente.
		for who: String in POOL:
			if not who in state.held and not who in case.dead():
				state.held.append(who)
				state.face = who
				break
	elif board.get("extra", "") in DayTexts.RESIDENTS:
		state.jailed = board.extra
	var acts := hunt.acts as PortActs
	acts.face = state.face
	acts.faces = [state.face]
	for i in range(1 if known else (3 if state.jailed != "" else 2)):
		_arm()
	_swap_wait = hunt.rng.randf_range(SWAP.x, SWAP.y)


func _ending() -> Dictionary:
	return case.ending().merged({"killed": state.dead, "freed": state.free}, true)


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
	tide.let_go(peer)
	var bag: Dictionary = (state.carry as Dictionary).get(peer, {})
	# O que ela levava passa para quem ficou.
	(state.carry as Dictionary).erase(peer)
	if not hunt.hunters.is_empty():
		for thing: String in bag:
			_load(hunt.hunters[0].id, thing, bag[thing])
	if state.escort[1] == peer:
		state.escort = ["", 0]
	state.double = 0
	state.met = true


func stop() -> void:
	if _stopped:
		return
	_stopped = true
	set_process(false)
	set_physics_process(false)
	hide()
	if _host:
		run.campaign.set_fact("held", [] if run.campaign.state.dawn == "victory" else state.held.duplicate())
		run.campaign.set_fact("killed", state.dead.duplicate())
		run.drop_hunt()
	for peer: int in case.hunters:
		var hunter: Hunter = case.hunters[peer]
		hunter.visible = not case.world.is_seated(peer)
		if hunter.captive in [&"caged", &"hidden", &"gone"]:
			hunter.set_captive(&"")
			hunter.look_limit = 0.0
	map.led = []
	map.light_set(true)
	map.show_prisoner(true)
	for who: String in map.people:
		(map.people[who] as Node3D).show()
		map.send_home(who)
	case.inv.creature_at = Vector3.INF


func is_held(peer: int) -> bool:
	return sync.view.held.has(peer)


func _who(peer: int) -> Dictionary:
	return sync._prey(peer)


func solo() -> bool:
	return hunt.hunters.size() < 2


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
	if _host:
		var brain := hunt.brain as PortBrain
		mask = {"form": brain.form, "worn": brain.worn, "pose": brain.pose}
		if int(brain.pose.get("sign", -1)) >= 0 and not brain.pose.sign in learned:
			# Este ele não conhece.
			mask.pose = brain.pose.merged({"sign": -1}, true)
		crowd = mob.view()
		if _walk_wait <= 0.0 and sync.online():
			_walk_wait = WALK_EVERY
			_scene.rpc(mask, crowd, escort)
	_share_wait -= delta
	if _host and _share_wait <= 0.0:
		_share_wait = SHARE_EVERY
		_share()


@rpc("authority", "call_remote", "unreliable_ordered")
func _scene(dressed: Dictionary, armed: Array, led: Dictionary) -> void:
	mask = dressed
	crowd = armed
	escort = led


func _feel(delta: float) -> void:
	for peer: int in _signing.keys():
		_signing[peer][1] -= delta
		if _signing[peer][1] <= 0.0:
			_signing.erase(peer)
	for prey in hunt.hunters:
		var hunter: Hunter = case.hunters.get(prey.id)
		if hunter == null:
			continue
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
		prey.sign = _signing[prey.id][0] if _signing.has(prey.id) else -1
		prey.moving = pace > 0.4
		prey.noise = 16.0 if pace > 5.0 else (6.0 if pace > 2.2 else 0.0)
		prey.searching = prey.free and not prey.moving and stage.room_of(prey.at) >= 0 and Engine.get_physics_frames() % 1200 < 700
		prey.touching = -1
		prey.safe = case.world.is_seated(prey.id) or tide.rider == prey.id or stage.room_name(prey.at) in _shelters()
	case.inv.creature_mood = hunt.mood()


## Casas em que nem ele nem a cidade entram: a de quem foi convencido.
func _shelters() -> Array:
	var out := []
	if case.inv.found.has("help_nico"):
		out.append("nico")
	if case.inv.found.has("help_irene") and not "irene" in case.dead():
		out.append("jonas")
	return out


func _household(delta: float) -> void:
	if hunt.over:
		return
	_crime_wait -= delta
	mob.soft = hunt.captivity.someone_inside()
	mob.tick(delta if not hunt.truce else 0.0, hunt.hunters)
	_tick_escort(delta)
	for prey in hunt.hunters:
		if prey.free and stage.in_lair(prey.at):
			hunt.report(&"lair_entered", prey.id)
	_tick_swap(delta)
	_tick_meeting(delta)
	_tick_knock(delta)
	if state.row.get("on", false):
		row.tick(delta)


## Quem está atrás da parede bate ao ouvir a dupla, se ela já sabe quem falta.
func _tick_knock(delta: float) -> void:
	_knock_wait -= delta
	if _knock_wait > 0.0 or state.held.is_empty() or case.inv.conclusion("extra") != case.copy:
		return
	_knock_wait = 14.0
	if hunt.hunters.any(func(prey: Dictionary) -> bool: return prey.free and not stage.in_lair(prey.at) and prey.at.distance_to(stage.lair) < 26.0):
		_cue(&"body", stage.seats[0])


## A cada rosto que ele troca, mais uma pessoa amanhece presa no covil.
func _tick_swap(delta: float) -> void:
	if hunt.act < 2 or state.row.get("on", false):
		return
	_swap_wait -= delta
	if _swap_wait > 0.0 or state.held.size() >= MOST_HELD:
		return
	_swap_wait = hunt.rng.randf_range(SWAP.x, SWAP.y)
	# Nunca à vista de quem está lá dentro.
	if hunt.hunters.any(func(prey: Dictionary) -> bool: return stage.in_lair(prey.at)):
		_swap_wait = 20.0
		return
	var free: Array = (POOL + case.TWINS).filter(func(who: String) -> bool:
		return not who in state.held and not who in state.free and not who in case.dead() and not who in state.dead and who != state.jailed)
	if free.is_empty():
		return
	var taken: String = free[hunt.rng.randi_range(0, free.size() - 1)]
	state.held.append(taken)
	state.face = taken
	var acts := hunt.acts as PortActs
	acts.face = taken
	acts.faces.append(taken)
	_share()


# --- a cidade ---

func _arm() -> bool:
	if mob.people.size() >= ARMED_MAX:
		return false
	for entry: Array in Mob.ORDER:
		if not mob.people.has(entry[0]) and not entry[0] in state.dead and not entry[0] in case.dead() and not "cidade" in case.dead():
			mob.add(entry[0], entry[1])
			return true
	return false


## Ele quebrou ou feriu. Com o rosto de um caçador, a cidade cresce, a não ser que alguém esteja
## vendo esse mesmo caçador em outro lugar.
func _on_crime(at: Vector3, peer: int) -> void:
	_cue(&"glass", at)
	if peer == 0 or _crime_wait > 0.0:
		return
	_crime_wait = CRIME_GAP
	var witness := mob.witnessed(_who(peer)) if not _who(peer).is_empty() else ""
	if witness != "":
		_line.rpc("celso", Texts.MOB.celso[2], mob.people[witness].at)
		mob.calm(witness)
		_share()
		return
	_told["crime"] = true
	_arm()


func _on_fired(who: String, peer: int, hit: bool) -> void:
	_cue(&"shot", mob.people[who].at)
	var prey := _who(peer)
	if not hit or prey.is_empty() or not prey.free or prey.get("safe", false):
		return
	prey.health = int(prey.health) - Mob.DAMAGE
	if prey.health > 5:
		hunt.wounded.emit(peer, prey.health)
		return
	# No chão: levam para a cela, e isso conta como captura.
	prey.health = 5
	hunt.wounded.emit(peer, 5)
	(hunt.captivity as PortCaptivity).arrest(prey, hunt.hunters)
	_taken.rpc(peer, true)


@rpc("authority", "call_local", "reliable")
func _taken(peer: int, _by_town: bool) -> void:
	var hunter: Hunter = case.hunters.get(peer)
	if hunter == null:
		return
	tide.let_go(peer)
	hunter.set_captive(&"caged")
	if peer == _me:
		case.drop_hands()
		_fade(1.0, 1.0, PortCaptivity.GRAB_SECONDS - 1.2)


## Machucar um inocente: da primeira vez ele cai e a cidade cresce; da segunda, morre.
func _hurt(who: String, at: Vector3) -> void:
	state.hurt[who] = int(state.hurt.get(who, 0)) + 1
	_cue(&"grab", at)
	if state.hurt[who] >= 2:
		state.dead.append(who)
		mob.remove(who)
		if state.escort[0] == who:
			state.escort = ["", 0]
	else:
		mob.fell(who, 14.0)
	_arm()
	_share()


## A prova que faz esta pessoa baixar a arma, se alguém a tem.
func _proof(who: String, peer: int) -> bool:
	match who:
		"graca": return case.inv.found.has("tracks")
		"donato": return state.escort[1] == peer and state.escort[0] != "" or case.inv.found.has("ring") or case.inv.found.has("help_donato")
	return false


# --- os originais ---

func _tick_escort(delta: float) -> void:
	escort.moving = false
	var who: String = state.escort[0]
	if who == "":
		return
	var lead := _who(state.escort[1])
	if lead.is_empty() or not lead.free or tide.rider == lead.id or stage.bank(lead.at) != stage.bank(escort.at) and not tide.gate:
		return
	if (escort.at as Vector3).distance_to(lead.at) < 1.9:
		return
	_escort_again -= delta
	if _escort_again <= 0.0 or _escort_path.is_empty():
		_escort_again = 0.4
		_escort_path = stage.path(escort.at, lead.at)
	while _escort_path.size() > 1 and (escort.at as Vector3).distance_to(_escort_path[0]) < 0.3:
		_escort_path.remove_at(0)
	var next: Vector3 = (escort.at as Vector3).move_toward(Vector3(_escort_path[0].x, 0, _escort_path[0].z), ESCORT_SPEED * delta)
	var way: Vector3 = next - escort.at
	if way.length() > 0.0005:
		escort.yaw = atan2(-way.x, -way.z)
	escort.at = next
	escort.moving = true


# --- o reencontro ---

func _tick_meeting(delta: float) -> void:
	_meet_wait -= delta
	var ready := solo() or bool(state.met)
	if not ready and hunt.act >= 2 and hunt.hunters.all(func(prey: Dictionary) -> bool: return prey.free):
		var one := hunt.hunters[0]
		var two := hunt.hunters[1]
		var brain := hunt.brain as PortBrain
		if state.double != 0:
			if not brain.close or not brain.shown:
				# Ele desistiu: sobrou um só.
				_met()
		elif _meet_wait <= 0.0 and stage.bank(one.at) == stage.bank(two.at) and one.at.distance_to(two.at) < MEET and stage.clear(one.at, two.at):
			_meet_wait = 2.0
			var copied: Dictionary = one if hunt.rng.randf() < 0.5 else two
			if hunt.start_reunion(copied):
				state.double = copied.id
				_say.rpc("sign")
				_share()
	if ready and hunt.act == 2 and hunt.hunters.any(func(prey: Dictionary) -> bool: return prey.free and has(prey.id, "print") > 0 and stage.in_lair(prey.at)):
		hunt.report(&"reunited")


func _met() -> void:
	state.double = 0
	state.met = true
	_share()


# --- o sinal ---

## Faz o sinal combinado. Ele aprende o que vê.
func signal_now() -> void:
	_ask_sign.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func _ask_sign() -> void:
	if not _host:
		return
	var peer: int = case._asker()
	var choice := int(run.campaign.fact("signal", -1))
	var who := _who(peer)
	if choice < 0 or who.is_empty() or not who.free or _signing.has(peer):
		return
	_signing[peer] = [choice, 1.2]
	if not choice in learned and not state.double != 0 and hunt.brain.at.distance_to(who.at) < 26.0 and stage.clear(hunt.brain.at, who.at, false, true):
		learned.append(choice)
	_show_sign.rpc(peer, choice)


@rpc("authority", "call_local", "reliable")
func _show_sign(peer: int, choice: int) -> void:
	var hunter: Hunter = case.hunters.get(peer)
	if hunter != null:
		_perform(hunter.lamp, hunter.animator, choice, 1.0)
	if peer == _me:
		# Quem faz não se vê: a tela confirma qual foi.
		case._show_notice(case.SIGNALS[choice])
		case.notice_time = 1.6


## Piscadas, facho ou mão, com a lâmpada e os braços de quem faz.
func _perform(lamp: Light3D, animator: CharacterAnimator, choice: int, side: float) -> void:
	if not is_inside_tree():
		return
	var tween := create_tween()
	var power := lamp.light_energy
	var rest := lamp.rotation
	match choice:
		0, 1:
			for i in range(choice + 2):
				tween.tween_property(lamp, "light_energy", 0.0, 0.03)
				tween.tween_interval(0.16)
				tween.tween_property(lamp, "light_energy", power, 0.03)
				tween.tween_interval(0.2)
		2:
			tween.tween_property(lamp, "rotation:x", rest.x - 0.9, 0.2)
			tween.tween_interval(0.5)
			tween.tween_property(lamp, "rotation:x", rest.x, 0.2)
		3:
			tween.tween_method(func(turn: float) -> void:
				lamp.rotation = rest + Vector3(sin(turn), (1.0 - cos(turn)) * side, 0) * 0.22, 0.0, TAU, 0.9)
		4, 5: _hands[animator] = [choice, Time.get_ticks_msec() + 1300]
	tween.tween_callback(func() -> void:
		lamp.light_energy = power
		lamp.rotation = rest)


# --- a última fotografia ---

func camera_at() -> Vector3:
	return stage.to_world(stage.inside(case.lair, 0.1, -(map.places[case.lair].size as Vector3).z * 0.5 + 3.6)) + Vector3.UP * 1.3


func seat_at(i: int) -> Vector3:
	return stage.to_world(stage.seats[i]) + Vector3.UP * 1.15


## Armar a câmera: retrato, magnésio e todos os que estão livres, dentro do covil, no terceiro ato.
func _try_row() -> void:
	if state.row.get("on", false) or hunt.act < 3 or hunt.captivity.someone_inside() or hunt.brain.hunting() or not solo() and not state.met:
		return
	var free := hunt.hunters.filter(func(prey: Dictionary) -> bool: return prey.free)
	if free.is_empty() or not free.all(func(prey: Dictionary) -> bool: return stage.in_lair(prey.at)):
		return
	if not free.any(func(prey: Dictionary) -> bool: return has(prey.id, "print") > 0) or not free.any(func(prey: Dictionary) -> bool: return has(prey.id, "mag") > 0):
		return
	var faces := [case.copy, "hunter:%d" % free[0].id, case.flipped]
	state.row = {}
	row.begin(state.row, solo(), state.held, [faces[0], faces[1]] if solo() else faces)
	# Com o nome errado no quadro, ou nenhum, o verso está em branco para ele.
	hunt.finale = true
	hunt.brain.vanish(9999.0)
	_say.rpc("row")
	_share()


func _on_flashed(seat: int, kind: String) -> void:
	_burst.rpc(seat, kind)
	if kind == "human":
		for prey in hunt.hunters:
			if prey.free:
				_dazzle.rpc(prey.id)
	elif kind == "him" and row.state.hits + 1 < int(row.state.need):
		_line.rpc("copy", Texts.SHOT, stage.seats[seat])


## As luzes apagam, e ele se levanta de onde estava.
func _on_dark(seat: int) -> void:
	_cue(&"dark", stage.seats[seat])
	var free := hunt.hunters.filter(func(prey: Dictionary) -> bool: return prey.free)
	if free.is_empty() or row.state.pinned > 0.0:
		return
	hunt.brain.vanish()
	hunt.brain.at = stage.seats[seat] + (stage.lair - stage.seats[seat]).normalized() * 0.9
	hunt.brain.hunt(free[hunt.rng.randi_range(0, free.size() - 1)].id)


func _win() -> void:
	for prey in hunt.hunters:
		if hunt.captivity.held.has(prey.id):
			hunt.captivity._release(prey, hunt.captivity.held[prey.id].body, Captivity.AFTER_HEALTH, true)
	hunt.brain.vanish()
	hunt.brain.at = stage.seats[maxi(0, int(state.row.get("aim", 0)))]
	hunt.brain.yaw = map.turn(case.lair) + PI
	hunt.report(&"rite_done")
	state.free.append_array(state.held)
	state.held = []
	state.over = true
	_share()


@rpc("authority", "call_local", "reliable")
func _burst(seat: int, _kind: String) -> void:
	_heard(&"flash", camera_at())
	var light := OmniLight3D.new()
	light.light_color = Color("#fff3dd")
	light.light_energy = 14.0
	light.omni_range = 14.0
	add_child(light)
	light.global_position = camera_at() + Vector3.UP * 0.6
	var tween := create_tween()
	tween.tween_property(light, "light_energy", 0.0, 0.5)
	tween.tween_callback(light.queue_free)
	if stage.in_lair(stage.to_stage(case.local_hunter.global_position)):
		_flash_veil(Color(1, 0.96, 0.88, 0.6), 0.5)
	if seat < 0:
		return


@rpc("authority", "call_local", "reliable")
func _dazzle(peer: int) -> void:
	if peer == _me:
		_flash_veil(Color(1, 0.97, 0.9, 0.95), 3.2)


# --- o que se faz com [E] ---

func has(peer: int, thing: String) -> int:
	return int((state.carry as Dictionary).get(peer, {}).get(thing, 0))


func _load(peer: int, thing: String, amount: int) -> void:
	var bag: Dictionary = (state.carry as Dictionary).get_or_add(peer, {})
	bag[thing] = maxi(0, int(bag.get(thing, 0)) + amount)


func holds_me() -> bool:
	return case.local_hunter.captive in [&"caged", &"hidden", &"gone"]


## Margem oposta à do covil: é lá que estão o magnésio e a prata.
func far_bank() -> int:
	return 1 - stage.bank(stage.lair)


func mag_at() -> Vector3:
	return map.at("farmacia", 2.0, 1.1, -0.8) if far_bank() == 0 else map.at("galpao", 2.6, 1.0, -6.3)


func blade_at() -> Vector3:
	return map.at("nico", 2.3, 0.84, 2.6) if far_bank() == 0 else map.at("studio", -4.2, 1.0, 8.2)


## Onde o retrato seca, na casa de Nico.
func print_at() -> Vector3:
	return map.at("nico", -3.0, 1.7, -3.18)


func target(origin: Vector3, direction: Vector3) -> Dictionary:
	if case.local_hunter.captive != &"":
		return {"do": "leave", "id": ""} if case.local_hunter.captive == &"hidden" else {}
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
	var here := stage.to_stage(case.local_hunter.global_position)
	for peer: int in sync.view.held:
		if peer != _me and sync.view.held[peer][0] == Captivity.Phase.MEMORY and here.distance_to(sync.view.held[peer][2]) < Captivity.RESCUE_REACH - 0.1:
			out.append({"do": "rescue", "id": str(peer), "at": stage.to_world(sync.view.held[peer][2]) + Vector3.UP * 0.8, "radius": 0.9})
	if state.box[0] + state.box[1] > 0 and has(_me, "mag") < 1:
		out.append({"do": "mag", "at": mag_at(), "radius": 0.5})
	if state.blade:
		out.append({"do": "blade", "at": blade_at(), "radius": 0.45})
	if state.print == 1 and has(_me, "print") < 1:
		out.append({"do": "print", "at": print_at(), "radius": 0.45})
	if not state.open:
		for id: String in Map.LAIRS:
			var size: Vector3 = map.places[id].size
			out.append({"do": "force", "id": id, "at": map.at(id, size.x * 0.28, 1.1, -size.z * 0.5 + Map.BACK), "radius": 0.7})
	if state.row.get("on", false):
		if state.row.dark <= 0.0:
			for i in range(int(state.row.size)):
				if has(_me, "print") > 0 and (state.row.aim != i or state.row.framer != _me):
					out.append({"do": "frame", "id": str(i), "at": seat_at(i), "radius": 0.42, "reach": 2.3})
				elif has(_me, "print") > 0 and not state.row.named and int(state.row.hits) == int(state.row.need) - 1:
					out.append({"do": "name", "id": str(i), "at": seat_at(i), "radius": 0.42, "reach": 2.3})
			if state.row.aim >= 0 and has(_me, "mag") > 0:
				out.append({"do": "shoot", "at": camera_at(), "radius": 0.5, "reach": 2.4})
	else:
		if sync.view.act >= 3 and has(_me, "print") > 0:
			out.append({"do": "arm", "at": camera_at(), "radius": 0.5, "reach": 2.4})
		for i in range(state.held.size()):
			out.append({"do": "untie", "id": state.held[i], "at": stage.to_world(stage.seats[i]) + Vector3.UP * 1.0, "radius": 0.42, "reach": 2.2})
	for entry: Array in crowd:
		if entry[4] in [Mob.Mood.CALM, Mob.Mood.DOWN]:
			continue
		var who: String = entry[0]
		if who in ["graca", "donato"]:
			out.append({"do": "proof", "id": who, "at": stage.to_world(entry[1]) + Vector3.UP * 1.3, "radius": 0.8, "reach": PROOF_REACH})
	if not tide.gate and case.inv.found.has("table") and not case.inv.found.has("help_irene") and not "irene" in case.dead():
		out.append({"do": "irene", "at": map.people.irene.global_position + Vector3.UP * 1.3, "radius": 0.5})
	if state.double != 0:
		for peer: int in case.hunters:
			if peer != _me:
				out.append({"do": "trust", "id": "real", "at": (case.hunters[peer] as Node3D).global_position + Vector3.UP * 1.2, "radius": 0.5, "reach": TRUST_REACH})
		if sync.view.shown and mask.form == "hunter":
			out.append({"do": "trust", "id": "copy", "at": stage.to_world(sync.view.at) + Vector3.UP * 1.2, "radius": 0.5, "reach": TRUST_REACH})
	for i in range(stage.hides.size()):
		out.append({"do": "hide", "id": str(i), "at": stage.to_world(stage.hides[i].at) + Vector3.UP * 1.0, "radius": 0.5, "reach": 2.1})
	return out


func need(what: String, _id := "") -> float:
	return float(TIMES.get(what, 0.0))


func act(what: String, id: String) -> bool:
	match what:
		"hide": sync.ask(&"hide", int(id))
		"leave": sync.ask(&"leave")
		"rescue": pass
		"mag", "blade", "print", "force", "arm", "frame", "name", "shoot", "untie", "proof", "irene", "trust": _do.rpc_id(1, what, id)
		_: return false
	return true


func hold_begun(what: String) -> void:
	match what:
		"rescue":
			_rescuing = true
			sync.ask(&"rescue", 1)
		"force": _noise.rpc_id(1)


@rpc("any_peer", "call_local", "reliable")
func _noise() -> void:
	if _host and case.hunters.has(case._asker()):
		hunt.brain.provoke(&"noise", 8.0)
		_cue(&"force", stage.to_stage(case.hunters[case._asker()].global_position))


@rpc("any_peer", "call_local", "reliable")
func _do(what: String, id: String) -> void:
	if not _host or hunt.over:
		return
	var peer: int = case._asker()
	var who := _who(peer)
	if who.is_empty() or not who.free or who.hidden >= 0:
		return
	var here: Vector3 = (case.hunters[peer] as Node3D).global_position
	var near := func(at: Vector3, reach := 3.6) -> bool: return here.distance_to(at) < reach
	match what:
		"mag":
			if not near.call(mag_at()) or has(peer, "mag") > 0:
				return
			var i := 0 if state.box[0] > 0 else 1
			if state.box[i] < 1:
				return
			_load(peer, "mag", state.box[i])
			state.box[i] = 0
			hunt.report(&"magnesium", peer)
			_cue(&"take", who.at)
		"blade":
			if not state.blade or not near.call(blade_at()):
				return
			if not case.inv.give_item(peer, "blade"):
				case._notify(peer, "Não cabe na mochila.")
				return
			state.blade = false
			_cue(&"take", who.at)
		"print":
			if state.print != 1 or not near.call(print_at()):
				return
			state.print = 2
			_load(peer, "print", 1)
			_cue(&"take", who.at)
		"force":
			if state.open or not id in Map.LAIRS:
				return
			# Os outros dois estão vazios.
			if id == case.lair:
				state.open = true
			_opened.rpc(id)
		"untie":
			_untie(peer, id)
		"proof":
			if not mob.people.has(id) or who.at.distance_to(mob.people[id].at) > PROOF_REACH + 1.0 or not _proof(id, peer):
				return
			mob.calm(id)
			_line.rpc(id, Texts.MOB[id][2], mob.people[id].at)
		"irene":
			if tide.gate or not case.inv.found.has("table") or not near.call(map.people.irene.global_position):
				return
			tide._open.rpc(true, peer)
		"trust":
			_trust(peer, id)
		"arm":
			if has(peer, "print") > 0 and near.call(camera_at(), 3.4):
				_try_row()
		"frame":
			if not state.row.get("on", false) or has(peer, "print") < 1 or not near.call(seat_at(int(id)), 3.2):
				return
			row.frame(int(id), peer)
			_cue(&"frame", stage.seats[int(id)])
		"name":
			if not state.row.get("on", false) or has(peer, "print") < 1 or state.row.named:
				return
			_say.rpc("name")
			row.show_name(case.inv.conclusion("weakness") == "portrait")
		"shoot":
			_shoot(peer, here)
	_share()


func _untie(peer: int, id: String) -> void:
	var i: int = state.held.find(id)
	var who := _who(peer)
	if i < 0 or state.row.get("on", false) or who.at.distance_to(stage.seats[i]) > 3.4:
		return
	state.held.remove_at(i)
	state.free.append(id)
	# Quem já vinha atrás vai para casa; este vem junto.
	state.escort = [id, peer]
	escort.at = stage.seats[i]
	var told: Array = Texts.HELD.get(id, Texts.HELD.other)
	_line.rpc(id, told[0], escort.at)
	get_tree().create_timer(4.5).timeout.connect(func() -> void:
		if is_inside_tree() and not _stopped:
			_line.rpc(id, told[1], escort.at))
	hunt.brain.provoke(&"took")


func _trust(peer: int, id: String) -> void:
	if state.double == 0:
		return
	var who := _who(peer)
	if id == "copy":
		if hunt.brain.shown and hunt.brain.at.distance_to(who.at) < TRUST_REACH + 1.0:
			_met()
			hunt.expose(who, &"trust")
		return
	_met()
	# Reconhecido o verdadeiro, o outro não tem mais por que ficar.
	hunt.brain.vanish()


func _shoot(peer: int, here: Vector3) -> void:
	if not state.row.get("on", false) or has(peer, "mag") < 1 or here.distance_to(camera_at()) > 3.4 or state.row.dark > 0.0 or state.row.aim < 0:
		return
	var free := hunt.hunters.filter(func(prey: Dictionary) -> bool: return prey.free)
	if free.size() > 1:
		# Em dupla, um segura o retrato enquanto o outro dispara.
		var framer := _who(state.row.framer)
		if framer.is_empty() or framer.id == peer or framer.at.distance_to(stage.seats[state.row.aim]) > 3.0:
			case._notify(peer, "Ninguém segura o retrato.")
			return
	_load(peer, "mag", -1)
	row.shoot()


@rpc("authority", "call_local", "reliable")
func _opened(id: String) -> void:
	map.open_back(id, true)
	_heard(&"force", map.at(id, 3.0, 1.0, 0.0))


# --- armas ---

func attack(id: int, slot: int, aim: Vector3) -> void:
	var who := _who(id)
	if who.is_empty() or not who.free or who.hidden >= 0:
		return
	match slot:
		SHOTGUN:
			if state.ammo[LOADED] <= 0:
				return
			state.ammo[LOADED] -= 1
			case.cooldown[id] = 0.95
			case._play_attack.rpc(id, slot)
			_strike(who, aim, &"salt", SHOT_REACH, SHOT_ANGLE)
			run.campaign.set_supply("cartuchos", int(state.ammo[LOADED]) + int(state.ammo[SPARE]))
		BLADE:
			case.cooldown[id] = 0.8
			case._play_attack.rpc(id, slot)
			_strike(who, aim, &"silver", BLADE_REACH, BLADE_ANGLE)
	_share()


func reload(id: int) -> bool:
	if case.cooldown[id] > 0.0 or not case.ShotgunAmmo.chamber_shells(state.ammo, SPARE):
		return false
	case.cooldown[id] = case.ShotgunAmmo.RELOAD_SECONDS
	case._play_reload.rpc(id)
	_share()
	return true


## O que estiver primeiro na linha: ele, um morador, o parceiro.
func _strike(who: Dictionary, aim: Vector3, item: StringName, reach: float, angle: float) -> void:
	var way := Vector3(aim.x, 0, aim.z)
	if way.length() < 0.05:
		return
	way = way.normalized()
	var hit := ""
	var gap := INF
	var marks := {}
	if hunt.brain.shown and not hunt.brain.state in [Brain.State.GRAB, Brain.State.BANISH]:
		marks["him"] = hunt.brain.at
	for one: String in mob.people:
		marks["m:" + one] = mob.people[one].at
	if state.escort[0] != "":
		marks["m:" + state.escort[0]] = escort.at
	for other in hunt.hunters:
		if other.id != who.id and other.free:
			marks["p:%d" % other.id] = other.at
	if state.row.get("on", false) and item == &"silver":
		for i in range(int(state.row.size)):
			marks["s:%d" % i] = stage.seats[i]
	for mark: String in marks:
		var toward: Vector3 = marks[mark] - who.at
		if toward.length() < minf(reach, gap) and way.angle_to(toward) < deg_to_rad(angle) and stage.clear(who.at, marks[mark]):
			hit = mark
			gap = toward.length()
	if hit == "him":
		if state.double != 0:
			_met()
		hunt.expose(who, item)
	elif hit.begins_with("m:"):
		_hurt(hit.substr(2), marks[hit])
	elif hit.begins_with("p:"):
		var other := _who(int(hit.substr(2)))
		other.health = maxi(5, int(other.health) - BLADE_HURT)
		hunt.wounded.emit(other.id, other.health)
	elif hit.begins_with("s:"):
		var i := int(hit.substr(2))
		if row.pin(i):
			_cue(&"silver", stage.seats[i])
		elif state.row.seats[i][0] == "human":
			_hurt(state.row.seats[i][1], stage.seats[i])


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
	if state.open:
		map.open_back(case.lair, true)
	if state.print == 0 and case.inv.found.has("portrait") and _host:
		state.print = 1
	_draw_seats()
	map.light_set(float(state.row.get("dark", 0.0)) <= 0.0)
	_tripod.visible = true
	_easel.visible = int(state.row.get("aim", -1)) >= 0 and bool(state.row.get("on", false))
	if _easel.visible:
		var seat := stage.to_world(stage.seats[state.row.aim])
		var out := (stage.to_world(stage.lair) - seat) * Vector3(1, 0, 1)
		_easel.global_position = seat + out.normalized() * 0.75
		_easel.global_rotation.y = atan2(-out.x, -out.z) + PI


func tag() -> String:
	var parts := PackedStringArray()
	if has(_me, "print") > 0:
		parts.append("retrato")
	var left := has(_me, "mag")
	if left > 0:
		parts.append("1 carga" if left == 1 else "%d cargas" % left)
	return " · ".join(parts)


func rescue_share() -> float:
	for peer: int in sync.view.held:
		if peer != _me:
			return clampf(float(sync.view.held[peer][5]) / Captivity.RESCUE_SECONDS, 0.0, 1.0)
	return 0.0


func threat() -> Vector3:
	return Vector3(0, -500, 0) if sync.view.over else stage.to_world(sync.view.at) + Vector3.UP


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
			_taken(peer, false)
		&"entered":
			if hunter != null:
				var at: Vector3 = sync.view.held[peer][2] if sync.view.held.has(peer) else _who(peer).at
				if _host:
					at = hunt.captivity.held[peer].body
					_who(peer).at = at
					_seat.rpc(peer, at)
		&"freed":
			if hunter != null:
				hunter.set_captive(&"")
				hunter.look_limit = 0.0
			if mine:
				_veil.color = Color(0, 0, 0, 0)
				if solo() and value == 0 and _host:
					_lose_item(peer)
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
				if mine:
					tide.dry_at(hunter.global_position)
				if stage.hides.any(func(hide: Dictionary) -> bool: return (hide.at as Vector3).distance_to(spot.at) < 0.1):
					hunter.set_captive(&"hidden")
					hunter.lamp.visible = false
				elif hunter.captive == &"hidden":
					hunter.set_captive(&"")


## O preso acorda: no covil, entre os originais, ou na cela.
@rpc("authority", "call_local", "reliable")
func _seat(peer: int, at: Vector3) -> void:
	var hunter: Hunter = case.hunters.get(peer)
	if hunter == null:
		return
	hunter.set_captive(&"caged")
	hunter.lamp.visible = false
	hunter.global_position = stage.to_world(at) + Vector3.UP * 0.05
	hunter.velocity = Vector3.ZERO
	var toward := (stage.seats[2] if stage.in_lair(at) else stage.jail + Vector3(3, 0, 0)) - at
	hunter.rotation.y = atan2(-toward.x, -toward.z)
	hunter.look_center = hunter.rotation.y
	hunter.look_limit = 1.5
	if peer == _me:
		tide.dry_at(hunter.global_position)
		_fade(0.0, 1.6)


## No solo, quem se solta deixa um item para trás, onde estava preso.
func _lose_item(peer: int) -> void:
	var bag: Dictionary = case.inv.bags.get(peer, {})
	var items := bag.keys().filter(func(item: String) -> bool: return item != "blade")
	if items.is_empty():
		return
	var item: String = items[hunt.rng.randi_range(0, items.size() - 1)]
	bag.erase(item)
	case.inv.dropped[item] = stage.to_world(stage.body_spots[0]) + Vector3.UP * 0.05
	case.inv.push()


# --- falas ---

## Legenda para quem está perto. `who` "copy" é a voz que ele perdeu.
@rpc("authority", "call_local", "reliable")
func _line(who: String, text: String, at: Vector3) -> void:
	if text.is_empty():
		return
	var spot := stage.to_world(at) + Vector3.UP * 1.5
	var far := spot.distance_to(case.local_hunter.global_position)
	if far > 34.0:
		return
	var known: bool = DayTexts.RESIDENTS.has(who) and far < 9.0
	case._show_notice((DayTexts.RESIDENTS[who].name + ": " if known else "") + text)
	case.notice_time = 2.4 + text.length() * 0.05
	if who == "copy":
		# A voz de quem ele está vestindo, lisa demais.
		var face: String = mask.form if DayTexts.RESIDENTS.has(mask.form) else String(state.face)
		if FileAccess.file_exists("res://assets/audio/porto/voz_%s_liso_1.ogg" % face) or ResourceLoader.exists("res://assets/audio/porto/voz_%s_liso_1.ogg" % face):
			case.say_as(face, text, spot, 0.0, 40.0, true)
			return
	case.say_as(who if who != "copy" else case.copy, text, spot, 1.0, 40.0, who == "copy")


## A última frase: a voz dele mesmo, que ninguém conhece.
func _speak(text: String, at: Vector3) -> void:
	for i in range(text.split(" ", false).size() + 1):
		ItemAudio.play_at(self, "talk_%d" % (1 + i % 3), to_local(at), 0.0, 40.0, 0.86 - 0.05 * i, i * 0.3)


@rpc("authority", "call_local", "reliable")
func _say(id: String) -> void:
	say(id)


func say(id: String) -> void:
	if _said.has(id) or not Texts.ASIDES.has(id) or holds_me():
		return
	_said[id] = true
	case._show_notice("“%s”" % Texts.ASIDES[id])
	case.notice_time = 4.5


# --- desenho ---

func _build_view() -> void:
	_body = Body.new()
	add_child(_body)
	Marks.wear(_body)
	_body.hide()
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	_veil = ColorRect.new()
	_veil.color = Color(0, 0, 0, 0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_veil)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# A câmera de tripé e o cavalete com rodas.
	_tripod = Node3D.new()
	add_child(_tripod)
	_tripod.global_position = camera_at() - Vector3.UP * 1.3
	_tripod.global_rotation.y = map.turn(case.lair)
	var b := Builder.new(_tripod)
	b.box(Vector3(0.34, 0.32, 0.3), Vector3(0, 1.35, 0), "wood_dark", false)
	b.tube(0.06, 0.16, Vector3(0, 1.35, 0.22), "chrome", false, Vector3(PI * 0.5, 0, 0))
	b.box(Vector3(0.3, 0.05, 0.12), Vector3(0.1, 1.75, 0), "metal", false)
	for i in range(3):
		var turn := TAU * i / 3.0
		b.tube(0.02, 1.3, Vector3(sin(turn) * 0.22, 0.6, cos(turn) * 0.22), "wood", false, Vector3(cos(turn) * -0.34, 0, sin(turn) * 0.34))
	b.finish()
	_easel = Node3D.new()
	add_child(_easel)
	var e := Builder.new(_easel)
	e.box(Vector3(0.04, 1.5, 0.04), Vector3(0, 0.75, 0.05), "wood", false)
	e.box(Vector3(0.4, 0.5, 0.02), Vector3(0, 1.2, 0), "paper", false)
	e.finish()
	_easel.hide()
	_porches()
	# Caixa de magnésio e lâmina, onde estiverem.
	var things := Builder.new(self, Transform3D(Basis.IDENTITY, to_local(mag_at())))
	things.box(Vector3(0.34, 0.14, 0.22), Vector3.ZERO, "paint_red", false)
	things.finish()


func _process(delta: float) -> void:
	_draw_creature(delta)
	_draw_crowd(delta)
	_draw_rest(delta)
	_draw_hands()
	if _rescuing and String(case._hold.get("do", "")) != "rescue":
		_rescuing = false
		sync.ask(&"rescue", 0)
	case.inv.creature_at = stage.to_world(sync.view.at)
	case.inv.creature_mood = sync.view.mood


func _fade(dark: float, seconds: float, wait := 0.0) -> void:
	var tween := create_tween()
	if wait > 0.0:
		tween.tween_interval(wait)
	tween.tween_property(_veil, "color", Color(0, 0, 0, dark), seconds)


func _flash_veil(color: Color, seconds: float) -> void:
	_veil.color = color
	create_tween().tween_property(_veil, "color", Color(color, 0.0), seconds)


## Um caçador espelhado, com a lanterna na outra mão.
func _hunter_figure(peer: int, mirrored: bool) -> Node3D:
	var figure := Node3D.new()
	add_child(figure)
	var animator := CharacterAnimator.new()
	var hunter: Hunter = case.hunters.get(peer, case.local_hunter)
	var model := HeroModel.load_model(hunter.avatar_asset)
	if model != null and HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 1.82, Vector3.ZERO):
		figure.add_child(model)
		animator.bind(model)
		animator.update_hunter(1.0, 0.0, 0.0, false, false)
	figure.set_meta(&"animator", animator)
	var lamp := SpotLight3D.new()
	lamp.light_color = Color("#ffd6a2")
	lamp.light_energy = Hunter.FLASHLIGHT_ENERGY
	lamp.spot_range = 24.0
	lamp.spot_angle = 27.0
	lamp.position = Vector3(0.24, 1.35, -0.3)
	figure.add_child(lamp)
	figure.set_meta(&"lamp", lamp)
	if mirrored:
		figure.scale.x = -1.0
		Folk.light_right(figure)
	return figure


func _form(key: String) -> Node3D:
	if not _forms.has(key):
		if key == "self":
			_forms[key] = _body
		elif key.begins_with("hunter:"):
			_forms[key] = _hunter_figure(int(key.get_slice(":", 1)), true)
		else:
			_forms[key] = Folk.figure(key, true)
			add_child(_forms[key])
	return _forms[key]


func _turn_to(figure: Node3D, yaw: float) -> void:
	figure.basis = Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(signf(figure.basis.determinant()), 1, 1))


func _draw_creature(delta: float) -> void:
	var view := sync.view
	var key: String = "hunter:%d" % mask.worn if mask.form == "hunter" else String(mask.form)
	if view.state in [Brain.State.HUNT, Brain.State.WARN, Brain.State.STRIKE, Brain.State.SEARCH, Brain.State.GRAB, Brain.State.HURT, Brain.State.ROAR, Brain.State.RECOVER, Brain.State.BANISH]:
		key = "self"
	for other: String in _forms:
		if other != key:
			(_forms[other] as Node3D).hide()
	var figure := _form(key)
	figure.visible = view.shown
	if view.state != _last_state:
		if view.state == Brain.State.GRAB:
			_heard(&"grab", stage.to_world(view.at))
		elif view.state == Brain.State.HURT:
			_heard(&"salt", stage.to_world(view.at))
		elif view.state == Brain.State.BANISH:
			case._show_notice(Texts.LAST)
			case.notice_time = 5.0
			_speak(Texts.LAST, stage.to_world(view.at) + Vector3.UP * 1.5)
		_last_state = view.state
	if key == "self" and key != _last_form and view.shown:
		_heard(&"unmask", stage.to_world(view.at))
	_last_form = key if view.shown else ""
	_voice(delta, key)
	if not view.shown:
		return
	var goal := stage.to_world(view.at)
	var before := figure.global_position
	figure.global_position = goal if before.distance_to(goal) > 3.0 else before.lerp(goal, minf(1.0, delta * 12.0))
	var speed := before.distance_to(figure.global_position) / maxf(delta, 0.001) if before.distance_to(goal) <= 3.0 else 0.0
	_turn_to(figure, view.yaw)
	if view.frozen:
		return
	if key == "self":
		_body.pose = _pose_of(view)
		_body.animate(delta, speed)
	elif key.begins_with("hunter:"):
		var animator: CharacterAnimator = figure.get_meta(&"animator")
		var lamp: SpotLight3D = figure.get_meta(&"lamp")
		lamp.visible = mask.pose.get("lamp", true)
		lamp.rotation.x = mask.pose.get("pitch", 0.0)
		animator.update_hunter(delta, speed / Hunter.SPEED, mask.pose.get("pitch", 0.0), false, false)
		var sign: int = mask.pose.get("sign", -1)
		if sign != _sign_shown:
			_sign_shown = sign
			if sign >= 0:
				_perform(lamp, animator, sign, -1.0)
	elif figure.has_meta(&"rig"):
		figure.get_meta(&"rig").animate(delta, speed)


## Perto, mesmo sem aparecer: papel que se descola, ar preso, um murmúrio de boca fechada.
func _voice(delta: float, key: String) -> void:
	_voice_wait -= delta
	if _voice_wait > 0.0 or sync.view.over or sync.view.state in [Brain.State.AWAY, Brain.State.WARN, Brain.State.GRAB, Brain.State.HURT]:
		return
	_voice_wait = randf_range(5.0, 10.0)
	var near := stage.to_world(sync.view.at).distance_to(case.local_hunter.global_position)
	if near < 5.5 or sync.view.shown and key == "self" and near < 18.0:
		_heard([&"held", &"nudge", &"murmur"][randi() % 3], stage.to_world(sync.view.at))


## Mão aberta ao lado do rosto, ou pousada no peito, por cima da pose do corpo.
func _draw_hands() -> void:
	for animator: CharacterAnimator in _hands.keys():
		var left: float = (_hands[animator][1] - Time.get_ticks_msec()) / 1300.0
		if left <= 0.0 or not animator.is_bound():
			_hands.erase(animator)
			continue
		var weight := smoothstep(0.0, 0.2, left) * (1.0 - smoothstep(0.8, 1.0, left))
		animator._begin_pose(0.0)
		if _hands[animator][0] == 4:
			animator._arm("Right", 1.0, lerpf(61.0, 30.0, weight), lerpf(4.0, 80.0, weight), lerpf(15.0, 90.0, weight), lerpf(24.0, 0.0, weight), 1.0, Vector3.FORWARD)
		else:
			animator._arm("Right", 1.0, lerpf(61.0, 40.0, weight), lerpf(4.0, 20.0, weight), lerpf(15.0, 125.0, weight), lerpf(24.0, 6.0, weight), 1.0, Vector3.BACK)
		animator._arm("Left", -1.0, 61.0, 4.0, 15.0, 24.0)
		animator._apply_pose(Vector3.ZERO, 1.0)


func _pose_of(view: Dictionary) -> int:
	match int(view.state):
		Brain.State.GRAB, Brain.State.STRIKE: return Body.Pose.GRAB
		Brain.State.WARN, Brain.State.HURT, Brain.State.BANISH: return Body.Pose.UNMASK
		Brain.State.HUNT, Brain.State.SEARCH, Brain.State.ROAR: return Body.Pose.STALK
	return Body.Pose.WATCH if view.clip in [&"watch", &"idle", &"still"] else Body.Pose.WALK


func _move(figure: Node3D, at: Vector3, yaw: float, speed: float, delta: float) -> void:
	figure.show()
	var goal := stage.to_world(at)
	figure.global_position = goal if figure.global_position.distance_to(goal) > 3.0 else figure.global_position.lerp(goal, minf(1.0, delta * 10.0))
	_turn_to(figure, lerp_angle(figure.basis.get_euler().y if figure.basis.determinant() > 0.0 else yaw, yaw, minf(1.0, delta * 8.0)))
	if figure.has_meta(&"rig"):
		figure.get_meta(&"rig").animate(delta, speed)


## Os moradores armados.
func _draw_crowd(delta: float) -> void:
	map.led = crowd.map(func(entry: Array) -> String: return entry[0]) + [state.escort[0], state.jailed]
	var seen := []
	for entry: Array in crowd:
		var who: String = entry[0]
		seen.append(who)
		var figure: Node3D = map.people.get(who)
		if figure == null:
			continue
		_move(figure, entry[1], entry[2], (Mob.RUN if entry[4] == Mob.Mood.CHASE else Mob.WALK) if entry[3] else 0.0, delta)
		if not _gear.has(who):
			_gear[who] = _arm_figure(figure)
		var gear: Node3D = _gear[who]
		gear.visible = entry[4] != Mob.Mood.DOWN
		_aim(figure, gear, entry[4] == Mob.Mood.CALM)
		if entry[4] == Mob.Mood.DOWN:
			figure.rotate_object_local(Vector3.RIGHT, -PI * 0.5)
	for who: String in _gear:
		if not who in seen:
			(_gear[who] as Node3D).hide()
			if not who in state.dead:
				(map.people[who] as Node3D).hide()


## As duas mãos na espingarda. De arma baixa, o cano e a lanterna apontam o chão.
func _aim(figure: Node3D, gear: Node3D, calm: bool) -> void:
	var rig: RefCounted = figure.get_meta(&"rig")
	if rig == null or rig.skeleton == null:
		return
	var lift := 0.0 if calm else 0.34
	for side in range(2):
		var limb: String = ["Left", "Right"][side]
		var way := -1.0 if side == 0 else 1.0
		rig._turn(limb + "Arm", Quaternion(Vector3.UP, way * [0.5, 0.2][side]) * Quaternion(Vector3.RIGHT, [0.62, -0.35][side] + lift) * rig._arms[side])
		rig._turn(limb + "ForeArm", Quaternion((rig._arms[side].inverse() * Vector3.RIGHT).normalized(), [0.34, 1.35][side]))
	var hold := func(limb: String) -> Vector3:
		return figure.to_local(rig.skeleton.global_transform * rig.skeleton.get_bone_global_pose(rig._bones[limb + "Hand"]).origin)
	var back: Vector3 = hold.call("Right")
	var front: Vector3 = hold.call("Left")
	# Aponta para a frente; a mão esquerda só corrige a altura do cano.
	var way := Vector3((front.x - back.x) * 0.3, front.y - back.y, minf(front.z - back.z, -0.2)).normalized()
	gear.transform = Transform3D(Basis.looking_at(way, Vector3.UP), back + Vector3(0, 0.07, 0))


func _arm_figure(figure: Node3D) -> Node3D:
	var gear := Node3D.new()
	figure.add_child(gear)
	var gun := Art.prop("equipment/winchester_1200", 1.02)
	gear.add_child(gun)
	gun.position = Vector3(0, -0.17, -0.24)
	gun.rotation.y = PI
	for piece: Node in gun.find_children("*", "GeometryInstance3D", true, false):
		(piece as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		(piece as GeometryInstance3D).visibility_range_end = 35.0
	var lamp := SpotLight3D.new()
	lamp.light_color = Color("#ffe2b0")
	lamp.light_energy = 3.0
	lamp.spot_range = 18.0
	lamp.spot_angle = 26.0
	lamp.position = Vector3(0, -0.06, -0.62)
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 50.0
	lamp.distance_fade_length = 15.0
	gear.add_child(lamp)
	# A lanterna amarrada ao cano: um tubo e o vidro aceso, que se vê de longe antes da pessoa.
	var tube := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius = 0.019
	shape.bottom_radius = 0.024
	shape.height = 0.17
	tube.mesh = shape
	tube.material_override = Art.skin("metal")
	tube.rotation.x = PI * 0.5
	tube.position = Vector3(0, -0.06, -0.52)
	gear.add_child(tube)
	var glass := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.024
	ball.height = 0.03
	glass.mesh = ball
	glass.material_override = _glow(Color("#ffdca0"), 3.0)
	glass.position = lamp.position
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gear.add_child(glass)
	return gear


func _glow(color: Color, power: float) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.emission_enabled = true
	paint.emission = color
	paint.emission_energy_multiplier = power
	return paint


## Uma lâmpada sobre algumas portas: âmbar pontual, com muito escuro entre uma e outra.
func _porches() -> void:
	for id: String in PORCHES:
		var size: Vector3 = Map.BUILDINGS[id][3]
		var shed := id in ["icehouse", "galpao"]
		var at := map.at(id, 1.75 if shed else Map.Dressing.PORCH.x, 2.3 if shed else Map.Dressing.PORCH.y, size.z * 0.5 + 0.35)
		var lamp := OmniLight3D.new()
		lamp.light_color = PORCHES[id]
		lamp.light_energy = 2.2
		lamp.omni_range = 9.0
		lamp.distance_fade_enabled = true
		lamp.distance_fade_begin = 70.0
		lamp.distance_fade_length = 20.0
		add_child(lamp)
		lamp.global_position = at
		var bulb := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.07
		ball.height = 0.14
		bulb.mesh = ball
		bulb.material_override = _glow(PORCHES[id], 2.5)
		add_child(bulb)
		bulb.global_position = at


func _draw_rest(delta: float) -> void:
	# Quem vem atrás de quem o soltou.
	var who: String = state.escort[0]
	for led: String in state.free:
		if led != who and map.people.has(led) and not crowd.any(func(entry: Array) -> bool: return entry[0] == led):
			(map.people[led] as Node3D).visible = false
	if who != "" and map.people.has(who):
		_move(map.people[who], escort.at, escort.yaw, ESCORT_SPEED if escort.moving else 0.0, delta)
	# O inocente que passa a noite na cela.
	if state.jailed != "" and map.people.has(state.jailed) and not crowd.any(func(entry: Array) -> bool: return entry[0] == state.jailed):
		_move(map.people[state.jailed], stage.jail + Vector3(0.6, 0, 0.9), map.turn("delegacia") + PI, 0.0, delta)
	# Na fila, quem é gente respira e treme; manequim e ele, não.
	for i in range(_seated_figures.size()):
		var figure := _seated_figures[i]
		var kind: String = state.row.seats[i][0] if state.row.get("on", false) and i < state.row.seats.size() else "human"
		if kind != "human":
			continue
		if figure.has_meta(&"rig"):
			figure.get_meta(&"rig").animate(delta, 0.0)
			_sit(figure)
			figure.position.y = figure.get_meta(&"low") + 0.006 * sin(Time.get_ticks_msec() * 0.0021 + i) + 0.002 * sin(Time.get_ticks_msec() * 0.05 + i)
		elif figure.has_meta(&"animator"):
			_sit_hunter(figure, sin(Time.get_ticks_msec() * 0.0021 + i))
	# O preso some de onde estava; fica sentado no covil ou na cela.
	for peer: int in case.hunters:
		if peer == _me:
			continue
		var hunter: Hunter = case.hunters[peer]
		if not sync.view.held.has(peer) and not hunter.visible and not case.world.is_seated(peer) and run.scene == null:
			hunter.visible = true


func _sit(figure: Node3D) -> void:
	var rig: RefCounted = figure.get_meta(&"rig")
	for limb: String in ["Left", "Right"]:
		rig._turn(limb + "UpLeg", Quaternion(Vector3.RIGHT, 1.45))
		rig._turn(limb + "Leg", Quaternion(Vector3.RIGHT, -1.4))


func _sit_hunter(figure: Node3D, breath: float) -> void:
	var animator: CharacterAnimator = figure.get_meta(&"animator")
	if not animator.is_bound():
		return
	animator._begin_pose(0.0)
	animator._rotate("Spine1", Vector3(1.6 * breath, 0, 0))
	animator._rotate("Head", Vector3(-1.2 * breath, 0, 0))
	for side: float in [-1.0, 1.0]:
		var limb := "Left" if side < 0.0 else "Right"
		animator._rotate(limb + "UpLeg", Vector3(84, 0, side * 4.0))
		animator._rotate(limb + "Leg", Vector3(-82, 0, 0))
		animator._arm(limb, side, 64.0, 18.0, 62.0, 30.0)
	animator._apply_pose(Vector3(0, -0.42, 0), 1.0)


## Quem está nas cadeiras: os originais, cada um com a máscara lisa, ou a fila de iguais.
func _draw_seats() -> void:
	var list := []
	if state.row.get("on", false):
		for seat: Array in state.row.seats:
			list.append([String(state.row.faces[mini(state.row.hits, (state.row.faces as Array).size() - 1)]), seat[0]])
	elif not state.over:
		for who: String in state.held:
			list.append([who, "masked"])
	var key := str(list, state.row.get("deal", 0))
	if key == _seat_key:
		return
	_seat_key = key
	for figure in _seated_figures:
		figure.queue_free()
	_seated_figures.clear()
	var yaw: float = map.turn(case.lair)
	for i in range(list.size()):
		var face: String = list[i][0]
		var him: bool = list[i][1] == "him"
		var figure: Node3D
		if face.begins_with("hunter:"):
			figure = _hunter_figure(int(face.get_slice(":", 1)), him)
			(figure.get_meta(&"lamp") as SpotLight3D).light_energy = 0.0
			# Na fila todos seguram a lanterna apagada; a dele está na outra mão.
			var b := Builder.new(figure)
			b.tube(0.025, 0.2, Vector3(0.2, 0.72, -0.42), "chrome", false, Vector3(1.2, 0, 0))
			b.finish()
			_sit_hunter(figure, 0.0)
			for piece: Node in figure.find_children("*", "GeometryInstance3D", true, false):
				(piece as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(figure.get_meta(&"lamp") as SpotLight3D).hide()
		else:
			figure = Folk.figure(face, him)
			add_child(figure)
		figure.global_position = stage.to_world(stage.seats[i])
		if figure.has_meta(&"rig"):
			figure.get_meta(&"rig").animate(1.0, 0.0)
			_sit(figure)
			figure.position.y -= 0.36
		figure.set_meta(&"low", figure.position.y)
		# De frente para a câmera de tripé, que fica no fundo da sala.
		_turn_to(figure, yaw)
		if list[i][1] == "masked":
			_mask(figure, Folk.FACES[face][1])
		_seated_figures.append(figure)


func _mask(figure: Node3D, tall: float) -> void:
	var cover := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.125
	ball.height = 0.29
	cover.mesh = ball
	cover.material_override = Art.skin("paint_cream")
	cover.position = Vector3(0, tall - 0.12, -0.015)
	figure.add_child(cover)


# --- sons ---

## Só no anfitrião; sai nos dois.
func _cue(kind: StringName, at: Vector3) -> void:
	hunt.cue.emit(kind, at)


func _play(kind: StringName, at: Vector3) -> void:
	if kind == &"voice_copy":
		_line("copy", Texts.COPY[randi() % Texts.COPY.size()], at)
		return
	if kind == &"voice_rehearse":
		_line("copy", DayTexts.TAPES.tape_grate, at)
		return
	_heard(kind, stage.to_world(at))


func _heard(kind: StringName, at: Vector3) -> void:
	if not is_inside_tree() or not SOUNDS.has(kind):
		return
	var file: String = SOUNDS[kind][0]
	if SOUNDS[kind].size() > 3:
		file += "_%d" % randi_range(1, SOUNDS[kind][3])
	var path := "porto/" + file
	if file.begins_with("/"):
		path = file.substr(1)
	elif file.begins_with("+"):
		path = "items/" + file.substr(1)
	for i in range(3 if kind == &"steps" else 1):
		var clip := Audio.clip("res://assets/audio/%s.ogg" % path)
		if clip == null:
			return
		get_tree().create_timer(i * 0.55).timeout.connect(func() -> void:
			if not is_inside_tree():
				return
			var voice := Audio.spatial(self, clip, SOUNDS[kind][1], 130.0 if kind == &"shot" else 48.0, to_local(at + Vector3.UP), &"SFX")
			voice.pitch_scale = SOUNDS[kind][2] * randf_range(0.96, 1.04)
			voice.finished.connect(voice.queue_free)
			voice.play())
