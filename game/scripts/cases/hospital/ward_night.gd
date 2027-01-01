## Uma noite no Hospital São Lázaro: junta o diretor e as rodadas (ward_hunt.gd), a rede da B4
## (hunt_sync.gd), a luz por alas, o alto-falante de Dalva, as iscas de barulho, a captura e a
## última rodada (ward_tubs.gd). O anfitrião decide; os dois desenham. Filho do caso, com o mesmo
## nome nos dois computadores; nasce ao anoitecer e some de manhã.
extends Node3D

const Map := preload("res://scripts/cases/hospital/ward_map.gd")
const Stage := preload("res://scripts/cases/hospital/ward_stage.gd")
const Hunt := preload("res://scripts/cases/hospital/ward_hunt.gd")
const WardCaptivity := preload("res://scripts/cases/hospital/ward_captivity.gd")
const Tubs := preload("res://scripts/cases/hospital/ward_tubs.gd")
const Texts := preload("res://scripts/cases/hospital/ward_night_texts.gd")
const Rawhead := preload("res://scripts/cases/hospital/rawhead_profile.gd")
const Body := preload("res://scripts/creatures/rawhead_body.gd")
const Marks := preload("res://scripts/cases/hospital/rawhead_marks.gd")
const Sync := preload("res://scripts/ai/hunt_sync.gd")
const Brain := preload("res://scripts/ai/creature_brain.gd")
const Captivity := preload("res://scripts/ai/captivity.gd")
const Hunter := preload("res://scripts/hunter.gd")
const Backpack := preload("res://scripts/investigation/backpack.gd")
const Rooms := preload("res://scripts/cases/hospital/ward_rooms.gd")
const Audio := preload("res://scripts/case_audio.gd")
const ItemAudio := preload("res://scripts/item_audio.gd")
const Builder := preload("res://scripts/world/builder.gd")

const SHOTGUN := 2
const LOADED := 0
const SPARE := 3
const SHOT_REACH := 13.0
const SHOT_ANGLE := 9.0
## O gerador só aguenta duas alas; a fiação do subsolo, só um pouco por vez.
const MOST_LIT := 2
const DEEP_SECONDS := 75.0
const PANEL_FUSES := 3
const SHARE_EVERY := 0.5
const TIMES := {"start": 3.0, "board": 3.0, "unlock": 1.5, "cut": 6.0, "box": 1.5, "fuses": 1.5, "rescue": 3.4, "knot": 1.3, "master": 3.0, "wind": 2.0, "fit": 1.0, "pull": 4.0}
## Isca -> [cômodo, x, altura, y]; "alarm" é Ivone quem entrega.
const LURE_SPOTS := {"pan": ["kitchen", 0.05, 0.93, 3.4], "radio": ["canteen", 5.0, 0.8, -0.6], "bell": ["chapel", 0.4, 1.05, -3.4], "alarm": ["phones", 1.4, 1.73, -3.6]}
const LURE_AFTER := 3.0
const LURE_RINGS := 9.0
const LURE_REACH := 34.0
const DALVA_WAIT := Vector2(20, 32)
const DALVA_SLOW := Vector2(45, 65)
const FOOLED := 40.0
## Quadro de cada ala: [andar, x], na parede sul do corredor; telefones ao lado das escadas.
const BOARDS := {"abrigo": [2, 36.4], "infantil": [2, 13.0], "consultas": [1, 13.0], "servico": [1, 36.4], "subsolo": [0, 11.0]}
const PHONES := [[2, 22.8], [1, 22.8], [0, 22.8], [0, 36.4]]
const IVONE_WALK := ["phones", "lobby", "kitchen", "chapel", "dressings", "xray"]

## Arquivo, volume, tom, alcance e, se houver, quantas variações. Sem barra, é som do hospital.
const SOUNDS := {
	&"laugh": ["laugh", 4.0, 1.0, 45.0, 3], &"breath": ["breath", 4.0, 1.0, 12.0, 2], &"tap": ["knock", -6.0, 1.3, 30.0, 3], &"splash": ["splash", 2.0, 1.0, 30.0, 2],
	&"angry": ["angry", 7.0, 1.0, 200.0], &"sniff": ["sniff", 4.0, 1.0, 15.0], &"bored": ["bored", 5.0, 1.0, 24.0], &"chase": ["chase", 4.0, 1.0, 26.0, 2],
	&"rage": ["found", 5.0, 1.0, 50.0], &"warn": ["warn", 5.0, 1.0, 26.0], &"swing": ["swing", 4.0, 1.0, 26.0], &"flee": ["splash", 4.0, 1.15, 30.0, 2], &"startled": ["startled", 6.0, 1.0, 40.0],
	&"bubbles": ["bubbles", 5.0, 1.0, 24.0, 2], &"fall": ["fall", 4.0, 1.0, 24.0], &"nudge": ["tub_beat", 0.0, 1.2, 18.0, 2], &"hush": ["hush", 2.0, 1.0, 12.0], &"chalk": ["/items/chalk_1", 2.0, 0.9, 30.0],
	&"grab": ["grab", 6.0, 1.0, 40.0], &"salt": ["hurt", 6.0, 1.0, 45.0], &"iron": ["hurt", 6.0, 1.05, 45.0], &"release": ["splash", 4.0, 0.9, 30.0, 2],
	&"bulb": ["/ghost/bulb", -4.0, 1.0, 20.0], &"click": ["switch", 3.0, 1.0, 24.0], &"gate": ["gate", 5.0, 1.0, 60.0], &"cut": ["cut", 6.0, 1.0, 90.0], &"take": ["/items/pickup", 0.0, 1.0, 10.0],
	&"knot": ["knot", 0.0, 1.0, 10.0, 2], &"shock": ["shock", 7.0, 1.0, 90.0], &"music": ["music_box", 4.0, 1.0, 40.0], &"creak": ["gate", -4.0, 1.3, 20.0], &"phone": ["phone_line", 0.0, 1.0, 10.0],
	&"generator": ["/mina/generator", 4.0, 1.0, 70.0], &"pan": ["pan", 6.0, 1.0, 90.0], &"radio": ["radio", 5.0, 1.0, 60.0], &"alarm": ["alarm", 5.0, 1.0, 90.0], &"bell": ["bell", 7.0, 1.0, 120.0],
	&"hand": ["tub_beat", 2.0, 1.0, 14.0, 2], &"touch": ["tub_beat", -3.0, 1.1, 14.0, 2], &"dark": ["dark", 8.0, 1.0, 200.0],
}
const MODES := {&"count": Body.Mode.COUNT, &"cheat": Body.Mode.CHEAT, &"stare": Body.Mode.PEEK, &"peek": Body.Mode.GIGGLE, &"run": Body.Mode.GALLOP, &"emerge": Body.Mode.EMERGE, &"creep": Body.Mode.SNIFF, &"lunge": Body.Mode.LUNGE,
	&"strike": Body.Mode.LUNGE, &"over": Body.Mode.LUNGE, &"salt": Body.Mode.STUNNED, &"iron": Body.Mode.STUNNED, &"back": Body.Mode.STUNNED, &"slump": Body.Mode.REST, &"listen": Body.Mode.LURK,
	&"grab": Body.Mode.DROWN, &"hush": Body.Mode.FINISH, &"rise": Body.Mode.EMERGE, &"scream": Body.Mode.LUNGE, &"still": Body.Mode.PEEK, &"idle": Body.Mode.LURK}

var case: Node3D
var run: Node
var map: Map
var stage := Stage.new()
var hunt := Hunt.new()
var sync := Sync.new()
var tubs := Tubs.new()
var creature: Body
## O que é desta noite e muda, igual nos dois.
var state := {"power": false, "lit": [], "deep": 0.0, "gate": false, "key": false, "box": "room", "box_with": 0, "fuse_in": {}, "panel": 0, "spare": PANEL_FUSES,
	"lures": {}, "ammo": [0, 0, 0, 0], "ivone": "walk", "prates": "here", "dalva": "desk", "dalva_heard": [], "chalk": false, "tricked": false, "ropes": {}, "tubs": Tubs.fresh(), "score": 0, "over": false}
var _me := 1
var _host := true
var _streams: Dictionary = {}
var _last_at: Dictionary = {}
var _last_look: Dictionary = {}
var _pace: Dictionary = {}
var _turning: Dictionary = {}
var _still: Dictionary = {}
var _said: Dictionary = {}
var _veil: ColorRect
var _share_wait := 0.0
var _dalva_wait := 14.0
var _fooled := 0.0
var _ringing: Array[Dictionary] = []
var _ivone := Vector3.ZERO
var _ivone_yaw := 0.0
var _ivone_way := PackedVector3Array()
var _ivone_rest := 4.0
var _ivone_quiet := 0.0
var _dalva := Vector3.ZERO
var _dalva_way := PackedVector3Array()
var _ivone_shown := {"at": Vector3.ZERO, "yaw": 0.0, "moving": false}
var _dalva_shown := {"at": Vector3.ZERO, "yaw": 0.0, "moving": false}
var _rescuing := false
var _tugging := false
var _last_state := -1
var _stopped := false
var _chalk: Node3D
var _lure_nodes: Dictionary = {}
var _fuse_box: Node3D
var _osorio: Node3D
var _shade: Body
var _was := Vector3.ZERO
var _numbers := 0
var _tread := Vector3.ZERO
var _foot := 0
var _pant := 0.0


func _ready() -> void:
	name = "Night%d" % run.campaign.night
	_me = multiplayer.get_unique_id()
	_host = multiplayer.is_server()
	map = case.map
	map.broken = case.lair
	stage.build(map, case.lair)
	hunt.setup(Rawhead.new(), stage, run.campaign.state.case_seed * 19 + run.campaign.night)
	sync.name = "HuntSync"
	add_child(sync)
	tubs.name = "Tubs"
	tubs.night = self
	tubs.map = map
	add_child(tubs)
	tubs.build()
	for id: String in Texts.LURES:
		Backpack.extra[id] = {"name": Texts.LURES[id], "cells": Backpack.ONE}
	_build_view()
	sync.cue.connect(_play)
	sync.event.connect(_on_event)
	_ivone = stage.in_room("phones", 2.0, -1.0)
	_dalva = stage.in_room("nurse", -2.5, -0.4)
	if _host:
		_set_table()
		for peer: int in run.campaign.peers:
			join(peer)
	sync.setup(hunt, stage)
	case.inv.item_used.connect(_on_item_used)
	hunt.scored.connect(func(total: int) -> void:
		state.score = total
		if total <= Hunt.LEAST:
			_cue(&"chalk", stage.to_stage(tally_at()))
		_share())
	hunt.found.connect(func(_peer: int) -> void: _share())
	hunt.brain.hunt_over.connect(func(_caught: bool) -> void: _share())
	hunt.act_changed.connect(func(_act: int) -> void: _share())
	(hunt.captivity as WardCaptivity).roped.connect(func(_peer: int) -> void: _share())
	_draw_state()
	if _host:
		run.use_hunt(hunt)
		run.hunt.ending = _ending
	else:
		_ask_state.rpc_id(1)


## O que o dia e as outras noites deixaram pronto.
func _set_table() -> void:
	var stock: Dictionary = run.campaign.state.supplies
	var board: Dictionary = run.link.conclusions()
	var gone: Array = case.dead()
	var helps := func(who: String) -> bool: return case.inv.found.has("help_" + who) and not who in gone
	var shells := int(stock.get("cartuchos", 4))
	state.ammo = [mini(6, shells), 0, 0, maxi(0, shells - 6)]
	state.chalk = board.get("lair", "") == case.lair
	state.panel = PANEL_FUSES if board.get("weakness", "") == "current" else 0
	state.spare = maxi(PANEL_FUSES, int(stock.get("fusivel", PANEL_FUSES))) + (1 if helps.call("rubens") else 0)
	state.prates = "gone" if "prates" in gone else ("phone" if helps.call("prates") else "here")
	state.key = state.prates != "phone" and case.inv.found.has("ivone_hand")
	state.ivone = "gone" if "ivone" in gone else ("phone" if helps.call("ivone") else "walk")
	state.dalva = "tape" if "dalva" in gone else "desk"
	state.dalva_heard = (run.campaign.fact("dalva_sabe", []) as Array).duplicate()


func _ending() -> Dictionary:
	return case.ending().merged({"dalva": "morta" if state.dalva in ["dead", "tape"] else "viva"}, true)


func low_water() -> bool:
	return case.sluice_shut()


func solo() -> bool:
	return hunt.hunters.size() < 2


func hunt_act() -> int:
	return hunt.act if _host else int(sync.view.act)


## Duas provas ditas a ela, e ela não desce.
func convinced() -> bool:
	return (state.dalva_heard as Array).size() >= 2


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
	(hunt.captivity as WardCaptivity).ropes.erase(peer)
	sync.view.held.erase(peer)
	state.fuse_in.erase(peer)
	if state.box_with == peer:
		# Só existe uma: ela volta para o quarto dele.
		state.box = "room"
		state.box_with = 0


func stop() -> void:
	if _stopped:
		return
	_stopped = true
	set_process(false)
	hide()
	if _host:
		run.drop_hunt()
		if state.power:
			run.campaign.set_supply("fusivel", int(state.panel) + int(state.spare))
	for id: String in Texts.LURES:
		for bag: Dictionary in case.inv.bags.values():
			bag.erase(id)
		case.inv.dropped.erase(id)
	for who: String in ["ivone", "dalva"]:
		var figure: Node3D = map.people[who]
		figure.remove_meta(&"walks")
		figure.reparent(map.floors[Map.PEOPLE[who][2]])
		map.send_home(who)
	map.broken = ""
	map.fill_tubs([0, 1, 2, 3, 4, 5])
	for i in range(6):
		case.inv.points.erase("tub_%d" % i)
	for peer: int in case.hunters:
		var hunter: Hunter = case.hunters[peer]
		hunter.visible = not case.world.is_seated(peer)
		if hunter.captive != &"" and not case.world.is_seated(peer):
			hunter.set_captive(&"")
			hunter.look_limit = 0.0
	case.inv.creature_at = Vector3.INF


# --- laço do anfitrião ---

func _physics_process(delta: float) -> void:
	if _stopped:
		return
	if _host:
		_feel(delta)
		if not hunt.over:
			_household(delta)
	sync.tick(delta)
	if _stopped:
		return
	for prey in hunt.hunters:
		case.health[prey.id] = prey.health
	_share_wait -= delta
	if _host and _share_wait <= 0.0:
		_share_wait = SHARE_EVERY
		_share()
	if _host and sync.online() and Engine.get_physics_frames() % 5 == 0:
		_walkers.rpc(_ivone_shown, _dalva_shown)


@rpc("authority", "call_remote", "unreliable_ordered")
func _walkers(one: Dictionary, two: Dictionary) -> void:
	_ivone_shown = one
	_dalva_shown = two


## Ele percebe a dupla pelos corpos do mundo: passo, água e cabeça que vira.
func _feel(delta: float) -> void:
	for prey in hunt.hunters:
		var hunter: Hunter = case.hunters.get(prey.id)
		if hunter == null:
			continue
		var here := hunter.global_position
		prey.away = map.level_at(here) < 0 or case.world.is_seated(prey.id)
		var gone: Vector3 = (here - (_last_at.get(prey.id, here) as Vector3)) * Vector3(1, 0, 1)
		_last_at[prey.id] = here
		var pace: float = lerpf(_pace.get(prey.id, 0.0), 0.0 if gone.length() > 2.0 else gone.length() / delta, minf(1.0, delta * 9.0))
		_pace[prey.id] = pace
		var look := Vector2(hunter.rotation.y, hunter.head.rotation.x)
		var was: Vector2 = _last_look.get(prey.id, look)
		_last_look[prey.id] = look
		var swing := Vector2(angle_difference(was.x, look.x), look.y - was.y).length()
		_turning[prey.id] = lerpf(_turning.get(prey.id, 0.0), minf(swing / delta, 20.0), minf(1.0, delta * 6.0))
		if prey.free:
			prey.at = stage.to_stage(here)
		var ahead := -hunter.global_basis.z
		prey.ahead = Vector3(ahead.x, 0, ahead.z).normalized()
		prey.lit = hunter.lamp.visible and prey.free
		prey.moving = pace > 0.4
		prey.turning = _turning[prey.id]
		_still[prey.id] = 0.0 if hunt.moving(prey) else float(_still.get(prey.id, 0.0)) + delta
		prey.still = _still[prey.id]
		var wet := stage.depth(prey.at)
		if wet > 0.25:
			prey.noise = 18.0 if pace > 2.5 else (11.0 if pace > 1.95 else (3.5 if pace > 0.4 else 0.0))
		else:
			prey.noise = 16.0 if pace > 5.0 else (7.0 if pace > 2.2 else (2.5 if pace > 0.4 else 0.0))
		if hunt.loud.has(prey.id):
			prey.noise = 20.0
		prey.searching = prey.free and not prey.moving and stage.room_of(prey.at) >= 0 and Engine.get_physics_frames() % 1200 < 700
		prey.touching = -1


func _household(delta: float) -> void:
	for prey in hunt.hunters:
		if prey.free and Stage.level_of(prey.at) == 0 and not (Stage.plan(prey.at).x > 24.0 and Stage.plan(prey.at).x < 34.0) and Stage.plan(prey.at).y < 13.0:
			hunt.report(&"grate", prey.id)
	if "subsolo" in state.lit:
		state.deep -= delta
		if state.deep <= 0.0:
			(state.lit as Array).erase("subsolo")
			_cue(&"bulb", stage.spot(0, 29.0, 10.0))
			_share()
	stage.lit = state.lit
	_tick_lures(delta)
	_tick_ivone(delta)
	_tick_dalva(delta)
	tubs.tick(delta)


# --- luz por alas ---

func _switch(ward: String, by_phone: bool, peer: int) -> void:
	if state.tubs.phase != "":
		if by_phone:
			_line.rpc(Texts.PRATES.last if not _said.has("told_last") else Texts.PRATES.refuse, _ear(peer))
			_said["told_last"] = true
		return
	if not state.power:
		case._notify(peer, "O gerador está parado.")
		return
	if ward in state.lit:
		if by_phone:
			_line.rpc(Texts.PRATES.refuse, _ear(peer))
		return
	(state.lit as Array).append(ward)
	var other := (state.lit as Array).size() > MOST_LIT
	while (state.lit as Array).size() > MOST_LIT:
		(state.lit as Array).pop_front()
	if ward == "subsolo":
		state.deep = DEEP_SECONDS
	stage.lit = state.lit
	if by_phone and other:
		_line.rpc(Texts.PRATES.done, _ear(peer))
	_cue(&"click", _who(peer).at)
	_dalva_wait = minf(_dalva_wait, 9.0)


func _ear(peer: int) -> Vector3:
	return (case.hunters[peer] as Node3D).global_position + Vector3.UP * 1.5


## A chave geral manda tudo para as banheiras.
func blackout() -> void:
	state.lit = []
	stage.lit = []
	# Sem as quatro rodadas, ele ainda joga no escuro.
	if state.score >= Hunt.LEAST:
		hunt._end_round(false)
		hunt._round_wait = 1e9
	_cue(&"dark", stage.spot(0, 41.0, 4.0))
	if state.dalva == "desk":
		_line.rpc(Texts.SPEAKER_DARK, map.inn(0, 31.6, 3.0, 14.0))


func win() -> void:
	for prey in hunt.hunters:
		if hunt.captivity.held.has(prey.id):
			hunt.captivity._release(prey, hunt.captivity.held[prey.id].body, Captivity.AFTER_HEALTH, true)
	hunt.brain.at = tubs.on_stage(state.tubs.statue)
	var watcher := hunt._closest(hunt.brain.at)
	hunt.report(&"rite_done")
	# Fica de frente para quem estiver mais perto.
	var way: Vector3 = (watcher.at if not watcher.is_empty() else stage.spot(0, 46.0, 9.0)) - hunt.brain.at
	hunt.brain.yaw = atan2(-way.x, -way.z)
	state.over = true
	if not state.dalva in ["dead", "tape"]:
		get_tree().create_timer(6.0).timeout.connect(func() -> void:
			if is_inside_tree() and not _stopped:
				_line.rpc(Texts.DALVA.end, tubs.center(state.tubs.statue, 1.5)))
	# A luz do prédio volta aos poucos.
	for i in range(Map.WARDS.size()):
		get_tree().create_timer(3.0 + i * 1.3).timeout.connect(func() -> void:
			if is_inside_tree() and not _stopped:
				(state.lit as Array).append(["subsolo", "servico", "abrigo", "consultas", "infantil"][i])
				_share())
	_share()


# --- fusíveis e caixa de música ---

func take_fuses(peer: int) -> void:
	state.panel = int(state.panel) + int(state.fuse_in.get(peer, 0))
	state.fuse_in.erase(peer)


func box_at() -> Vector3:
	return map.at(case.lair, 1.4 + _shift(), 0.95, 1.2 if Map.ROOMS[case.lair][2] > 10.0 else -1.2)


## O placar dele, na parede do quarto, ao lado da porta.
func tally_at() -> Vector3:
	var room: Array = Map.ROOMS[case.lair]
	var north: bool = room[2] > 10.0
	return map.inn(0, float(room[5]) - 1.7, 1.65, 11.64 if north else 8.36)


## Na caldeira, o tanque ocupa o lado oeste.
func _shift() -> float:
	return 2.2 if case.lair == "boiler" else 0.0


# --- iscas de barulho ---

func _on_item_used(peer: int, item: String, at: Vector3, put_down: bool) -> void:
	if _host and put_down and Texts.LURES.has(item) and not hunt.over:
		_ringing.append({"item": item, "at": stage.to_stage(at), "world": at, "wait": LURE_AFTER, "left": LURE_RINGS, "by": peer, "beat": 0.0, "told": false})


func _tick_lures(delta: float) -> void:
	hunt.decoys.clear()
	for lure in _ringing.duplicate():
		if lure.wait > 0.0:
			lure.wait -= delta
			continue
		if not case.inv.dropped.has(lure.item):
			_ringing.erase(lure)
			continue
		lure.left -= delta
		lure.beat -= delta
		hunt.decoys.append(lure.at)
		if lure.beat <= 0.0:
			lure.beat = 1.1 if lure.item != "radio" else 99.0
			_cue(StringName(lure.item), lure.at)
		if not lure.told:
			lure.told = true
			_bait(lure)
		if lure.left <= 0.0:
			_ringing.erase(lure)
			case.inv.dropped.erase(lure.item)
			case.inv.push()
			_share()


## Na primeira vez de cada objeto ele vai; na segunda, vira-se para quem o pôs ali.
func _bait(lure: Dictionary) -> void:
	var times: int = state.lures.get(lure.item, 0)
	state.lures[lure.item] = times + 1
	var brain := hunt.brain
	if hunt.finale or stage.lit_at(lure.at) or stage.far(brain.at, lure.at) > LURE_REACH and hunt.playing():
		return
	if times > 0:
		var by := _who(lure.by)
		if not by.is_empty() and by.free and hunt.act > 1 and not brain.busy():
			hunt.heard(lure.by, 2.0)
			hunt.hunt_wait = 0.0
		return
	if hunt.playing():
		hunt._end_round(false)
	elif brain.hunting():
		brain.vanish()
		brain.hunt_over.emit(false)
	if brain.busy():
		return
	hunt.hunt_wait = maxf(hunt.hunt_wait, 26.0)
	hunt._round_wait = maxf(hunt._round_wait, 18.0)
	brain.at = stage.dark_point(lure.at)
	brain.show({"clip": &"stare", "seconds": 7.0, "hold": 3.0, "face": (lure.at - brain.at).normalized() if lure.at.distance_to(brain.at) > 0.1 else Vector3.FORWARD, "sure": true})


# --- Ivone e Dalva ---

func _tick_ivone(delta: float) -> void:
	_ivone_shown = {"at": _ivone, "yaw": _ivone_yaw, "moving": false}
	if state.ivone != "walk":
		return
	_ivone_quiet -= delta
	_ivone_rest -= delta
	if _ivone_quiet > 0.0 or _ivone_rest > 0.0:
		return
	if _ivone_way.is_empty():
		_ivone_way = stage.path(_ivone, stage.in_room(IVONE_WALK[hunt.rng.randi_range(0, IVONE_WALK.size() - 1)], 0.0, 0.0))
	var before := _ivone
	_ivone = stage.step(_ivone, _ivone_way[0], 1.5 * delta)
	var way := _ivone - before
	if way.length() > 0.0001:
		_ivone_yaw = atan2(-way.x, -way.z)
	if _ivone.distance_to(_ivone_way[0]) < 0.15:
		_ivone_way.remove_at(0)
		if _ivone_way.is_empty():
			_ivone_rest = hunt.rng.randf_range(8.0, 16.0)
	_ivone_shown = {"at": _ivone, "yaw": _ivone_yaw, "moving": true}
	# O barulho dela chama; quem está ao lado paga junto.
	hunt.decoys.append(_ivone)
	hunt.brain.provoke(&"noise", delta)


func dalva_at() -> Vector3:
	return stage.to_world(_dalva_shown.at if _dalva_shown.at != Vector3.ZERO else _dalva)


func dalva_comes() -> void:
	state.dalva = "coming"
	_dalva = stage.spot(0, 31.4, 12.3)
	_dalva_way.clear()
	_line.rpc(Texts.DALVA.enter, stage.to_world(_dalva) + Vector3.UP * 1.5)
	_share()


func pleas_left() -> Array:
	return Texts.PLEAS.keys().filter(func(id: String) -> bool: return case.inv.found.has(id) and not id in state.dalva_heard)


func _tick_dalva(delta: float) -> void:
	var moving := false
	var yaw: float = _dalva_shown.yaw
	if state.dalva in ["coming", "out"]:
		var goal := tubs.beside(state.tubs.spot) if state.dalva == "coming" else stage.spot(0, 46.0, 9.2)
		if _dalva.distance_to(goal) < 0.3:
			if state.dalva == "coming":
				state.dalva = "tub"
				yaw = 0.0
				_line.rpc(Texts.DALVA.stay, stage.to_world(_dalva) + Vector3.UP * 1.5)
				_share()
		else:
			moving = true
			if _dalva_way.is_empty() or _dalva_way[-1].distance_to(goal) > 0.4:
				_dalva_way = stage.path(_dalva, goal)
				_dalva_way[-1] = goal
			while _dalva_way.size() > 1 and _dalva.distance_to(_dalva_way[0]) < 0.25:
				_dalva_way.remove_at(0)
			var next := stage.step(_dalva, _dalva_way[0], Tubs.DALVA_SPEED * delta)
			var way := next - _dalva
			if way.length() > 0.0001:
				yaw = atan2(-way.x, -way.z)
			_dalva = next
	_dalva_shown = {"at": _dalva, "yaw": yaw, "moving": moving}
	_speak(delta)


## O alto-falante: diz onde a dupla está, e ele vem esperar na borda da luz. Ala acesa e vazia o
## engana, uma vez por noite.
func _speak(delta: float) -> void:
	if _fooled > 0.0:
		_fooled -= delta
		if _fooled <= 0.0:
			_announce(Texts.SPEAKER_SMART)
	if state.dalva == "tape":
		_play_tape(delta)
		return
	if state.dalva != "desk" or state.lit.is_empty() or hunt.playing() or hunt.finale or state.tubs.phase != "" or hunt.captivity.someone_inside():
		return
	_dalva_wait -= delta
	if _dalva_wait > 0.0:
		return
	var heard: int = (state.dalva_heard as Array).size()
	var span := DALVA_WAIT if heard == 0 else DALVA_SLOW
	_dalva_wait = hunt.rng.randf_range(span.x, span.y)
	if heard >= 2 and hunt.act == 3:
		if not _said.has("told_tired"):
			_said["told_tired"] = true
			_announce(Texts.SPEAKER_TIRED)
		return
	if not _said.has("told_first"):
		_said["told_first"] = true
		_announce(Texts.SPEAKER_FIRST)
		return
	var target := {}
	for prey in hunt._free():
		if stage.ward_of(prey.at) in state.lit:
			target = prey
	if target.is_empty():
		if state.tricked:
			return
		state.tricked = true
		_fooled = FOOLED
		_announce(Texts.SPEAKER_FOOLED)
		hunt.hunt_wait = maxf(hunt.hunt_wait, FOOLED)
		hunt._round_wait = maxf(hunt._round_wait, FOOLED * 0.7)
		if not hunt.brain.busy():
			var empty: String = state.lit[-1]
			var there := stage.dark_point(stage.spot(0 if empty == "subsolo" else (2 if empty in ["infantil", "abrigo"] else 1), 29.0, 12.3))
			hunt.brain.at = there if there.is_finite() else stage.lair
		return
	var line: String = Texts.SPEAKER[stage.ward_of(target.at)]
	if heard > 0:
		_announce(Texts.SPEAKER_SLOW)
		get_tree().create_timer(6.0).timeout.connect(func() -> void:
			if is_inside_tree() and not _stopped and not hunt.over:
				_announce(line))
	else:
		_announce(line)
	if not hunt.brain.busy():
		var edge := stage.dark_point(target.at)
		if edge.is_finite():
			hunt.brain.at = edge
		hunt.hunt_wait = minf(hunt.hunt_wait, 15.0)


## Na segunda vez não há ninguém no microfone: ele aprendeu a ligar a fita, e ela toca onde ele não está.
func _play_tape(delta: float) -> void:
	_dalva_wait -= delta
	if _dalva_wait > 0.0 or not state.power or hunt.playing() or state.tubs.phase != "":
		return
	_dalva_wait = hunt.rng.randf_range(45.0, 70.0)
	var away := Map.WARDS.filter(func(ward: String) -> bool: return ward != stage.ward_of(hunt.brain.at))
	_announce(Texts.TAPE % Texts.WARDS[away[hunt.rng.randi_range(0, away.size() - 1)]])


func _announce(line: String) -> void:
	_over_speaker.rpc(line)


## Fala que se ouve no prédio inteiro.
@rpc("authority", "call_local", "reliable")
func _over_speaker(line: String) -> void:
	if map.level_at(case.local_hunter.global_position) < 0 or holds_me():
		return
	_sound("speaker_on", case.local_hunter.global_position + Vector3(0, 1.0, -4.0), -6.0, 1.0, 40.0)
	_caption("Dalva, no alto-falante: " + line if line.begins_with("“") else line, "dalva", case.local_hunter.global_position + Vector3(0, 2.0, -3.0))


# --- o que se faz com [E] ---

func _who(peer: int) -> Dictionary:
	return sync._prey(peer)


## Preso ou arrastado: o carro e o mapa esperam.
func holds_me() -> bool:
	return case.local_hunter.captive in [&"bound", &"dragged", &"gone"]


func rope() -> Dictionary:
	return state.ropes.get(_me, {})


## {do, id} do que está na mira, antes do que a investigação oferece.
func target(origin: Vector3, direction: Vector3) -> Dictionary:
	if case.local_hunter.captive == &"bound":
		return {"do": "knot", "id": ""}
	var best := {}
	var side := INF
	for entry: Dictionary in _offers():
		if not case.inv.sees(origin, direction, entry.at, entry.get("reach", 2.6), entry.get("radius", 0.5)):
			continue
		var offset: Vector3 = entry.at - origin
		var off := (offset - direction.dot(offset) * direction).length()
		if off < side:
			side = off
			best = {"do": entry.do, "id": entry.get("id", "")}
	return best


func board_at(ward: String) -> Vector3:
	return map.inn(BOARDS[ward][0], BOARDS[ward][1], 1.5, 8.68)


func phone_at(i: int) -> Vector3:
	return map.inn(PHONES[i][0], PHONES[i][1], 1.45, 8.68)


func grate_at(i: int) -> Vector3:
	return map.inn(0, [24.0, 34.0][i], 1.2, 10.0)


func fuses_at() -> Vector3:
	return map.at("power", -5.2, 1.18, -0.2)


func lure_at(id: String) -> Vector3:
	var p: Array = LURE_SPOTS[id]
	return map.at(p[0], p[1], p[2], p[3])


func osorio_at() -> Vector3:
	return map.at("store", 2.6, 0.0, 1.4)


func _offers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for peer: int in sync.view.held:
		if peer != _me and sync.view.held[peer][0] == Captivity.Phase.MEMORY \
				and stage.to_stage(case.local_hunter.global_position).distance_to(sync.view.held[peer][2]) < Captivity.RESCUE_REACH - 0.1:
			out.append({"do": "rescue", "id": str(peer), "at": stage.to_world(sync.view.held[peer][2]) + Vector3.UP * 1.1, "radius": 0.8})
	if state.tubs.phase == "":
		if not state.power:
			out.append({"do": "start", "at": map.at("power", 1.8, 1.2, 1.7), "radius": 0.9})
		else:
			out.append({"do": "panel", "at": map.at("power", -3.6, 1.7, 3.76), "radius": 0.7})
			for ward: String in BOARDS:
				if not ward in state.lit:
					out.append({"do": "board", "id": ward, "at": board_at(ward), "radius": 0.4})
	if state.power:
		for i in range(PHONES.size()):
			out.append({"do": "phone", "id": str(i), "at": phone_at(i), "radius": 0.35})
	if state.prates == "phone" and not state.key and not state.gate:
		out.append({"do": "key", "at": map.people.prates.global_position + Vector3.UP * 1.3, "radius": 0.5})
	if not state.gate:
		for i in range(2):
			out.append({"do": "unlock" if state.key else "cut", "id": str(i), "at": grate_at(i), "radius": 0.9})
	if state.spare > 0:
		out.append({"do": "fuses", "at": fuses_at(), "radius": 0.4})
	for id: String in LURE_SPOTS:
		if not state.lures.has(id) and (id != "alarm" or state.ivone == "phone"):
			out.append({"do": "lure", "id": id, "at": lure_at(id), "radius": 0.4})
	if state.box == "room":
		out.append({"do": "box", "at": box_at(), "radius": 0.45})
	if not case.inv.found.has("osorio"):
		out.append({"do": "osorio", "at": osorio_at() + Vector3.UP * 1.3, "radius": 0.5})
	if state.ivone in ["walk", "phone"]:
		out.append({"do": "ivone", "at": stage.to_world(_ivone_shown.at) + Vector3.UP * 1.3, "radius": 0.5})
	out.append_array(tubs.offers(_me))
	return out


func need(what: String) -> float:
	return float(TIMES.get(what, 0.0))


func act(what: String, id: String) -> bool:
	match what:
		"rescue": pass
		"panel": _choose_ward(false)
		"phone":
			if state.prates == "phone":
				case._show_notice(Texts.PRATES.answer)
				_choose_ward(true)
			else:
				case._show_notice(Texts.NOBODY)
				_play(&"phone", stage.to_stage(case.local_hunter.global_position))
		"plea":
			var left := pleas_left()
			if left.is_empty():
				case._show_notice(Texts.DALVA.none)
			else:
				case.field.choose("Dizer a Dalva", left.map(func(proof: String) -> Array: return [Texts.PLEAS[proof][0], proof]), func(proof: String) -> void:
					_do.rpc_id(1, "plea", proof)
					case._sync_cursor())
				case._sync_cursor()
		"start", "board", "key", "unlock", "cut", "fuses", "lure", "box", "osorio", "ivone", "knot", "master", "fit", "wind", "tap", "throw", "pull":
			_do.rpc_id(1, what, id)
		_: return false
	return true


func _choose_ward(by_phone: bool) -> void:
	var options := Map.WARDS.map(func(ward: String) -> Array: return [Texts.WARDS[ward] + (" (acesa)" if ward in state.lit else ""), ward])
	case.field.choose("Qual ala?", options, func(ward: String) -> void:
		_do.rpc_id(1, "call" if by_phone else "flip", ward)
		case._sync_cursor())
	case._sync_cursor()


func hold_begun(what: String) -> void:
	if what == "rescue":
		_rescuing = true
		sync.ask(&"rescue", 1)
	elif what != "knot":
		_do.rpc_id(1, "busy", what)


@rpc("any_peer", "call_local", "reliable")
func _do(what: String, id: String) -> void:
	if not _host or hunt.over:
		return
	var peer: int = case._asker()
	var who := _who(peer)
	if who.is_empty():
		return
	var ropes := hunt.captivity as WardCaptivity
	if what == "tug":
		ropes.tug(peer, id == "on")
		return
	if what == "knot":
		if ropes.loosen(who):
			_cue(&"knot", who.at)
		_share()
		return
	if not who.free:
		return
	# Mexer nas coisas também se ouve.
	if what != "plea":
		hunt.heard(peer, 2.0 if what == "cut" or id == "cut" else 0.6)
	var hunter: Hunter = case.hunters[peer]
	var near := func(at: Vector3, reach := 3.6) -> bool: return hunter.global_position.distance_to(at) < reach
	match what:
		"busy":
			if id == "cut":
				_cue(&"cut", who.at)
			return
		"start":
			if state.power or not near.call(map.at("power", 1.8, 0.3, 1.0), 4.5):
				return
			state.power = true
			state.lit = ["servico"]
			_cue(&"generator", who.at)
		"flip":
			if near.call(map.at("power", -3.6, 0.3, 3.0), 4.0) and Map.WARDS.has(id):
				_switch(id, false, peer)
		"board":
			if BOARDS.has(id) and near.call(board_at(id)):
				_switch(id, false, peer)
		"call":
			if state.prates == "phone" and Map.WARDS.has(id):
				# Prates leva três segundos entre uma chave e outra.
				get_tree().create_timer(3.0).timeout.connect(func() -> void:
					if is_inside_tree() and not _stopped and not hunt.over:
						_switch(id, true, peer)
						_share())
		"key":
			state.key = true
			_cue(&"take", who.at)
		"unlock", "cut":
			if state.gate or what == "unlock" and not state.key or not near.call(grate_at(int(id))):
				return
			state.gate = true
			_cue(&"gate", who.at)
		"fuses":
			if state.spare < 1 or not near.call(fuses_at()):
				return
			var amount := mini(PANEL_FUSES, state.spare)
			state.spare -= amount
			state.fuse_in[peer] = int(state.fuse_in.get(peer, 0)) + amount
			_cue(&"take", who.at)
		"lure":
			if state.lures.has(id) or not LURE_SPOTS.has(id) or not near.call(lure_at(id)):
				return
			if not case.inv.give_item(peer, id):
				case._notify(peer, "A mochila está cheia.")
				return
			state.lures[id] = 0
			_cue(&"take", who.at)
		"box":
			if state.box != "room" or not near.call(box_at()):
				return
			state.box = "held"
			state.box_with = peer
			hunt.report(&"box", peer)
			hunt.report(&"object_taken", peer)
			_cue(&"take", who.at)
			if state.dalva == "desk":
				_announce(Texts.SPEAKER_BOX)
		"osorio":
			if near.call(osorio_at()):
				case.inv.discover("osorio", peer)
				case._notify(peer, Texts.CATALOG.osorio.text)
		"ivone":
			_line.rpc(Texts.IVONE.phone if state.ivone == "phone" else Texts.IVONE.alone, stage.to_world(_ivone) + Vector3.UP * 1.4)
			_ivone_quiet = 60.0
		_:
			if not tubs.act(what, id, peer, who):
				return
	_share()


# --- armas ---

func attack(id: int, slot: int, aim: Vector3) -> void:
	var who := _who(id)
	if who.is_empty() or not who.free or slot != SHOTGUN or state.ammo[LOADED] <= 0:
		return
	state.ammo[LOADED] -= 1
	case.cooldown[id] = 0.95
	case._play_attack.rpc(id, slot)
	run.campaign.set_supply("cartuchos", int(state.ammo[LOADED]) + int(state.ammo[SPARE]))
	var way := Vector3(aim.x, 0, aim.z)
	var to: Vector3 = hunt.brain.at - who.at
	if hunt.brain.shown and way.length() > 0.05 and not hunt.playing() and not hunt.finale and to.length() < SHOT_REACH \
			and (to.length() < 0.6 or way.angle_to(to) < deg_to_rad(SHOT_ANGLE)) and stage.clear(who.at, hunt.brain.at):
		hunt.ward(&"salt", who.at, SHOT_REACH)
	# O tiro se ouve no prédio inteiro.
	hunt.heard(id, 3.0)
	_share()


func reload(id: int) -> bool:
	if case.cooldown[id] > 0.0 or not case.ShotgunAmmo.chamber_shells(state.ammo, SPARE):
		return false
	case.cooldown[id] = case.ShotgunAmmo.RELOAD_SECONDS
	case._play_reload.rpc(id)
	hunt.heard(id, 0.8)
	_share()
	return true


# --- estado ---

@rpc("any_peer", "call_remote", "reliable")
func _ask_state() -> void:
	if _host:
		_receive.rpc_id(multiplayer.get_remote_sender_id(), state)


func _share() -> void:
	if _stopped:
		return
	state.ropes = {}
	for peer: int in (hunt.captivity as WardCaptivity).ropes:
		var one: Dictionary = (hunt.captivity as WardCaptivity).ropes[peer]
		state.ropes[peer] = {"knots": one.knots, "looking": one.looking}
	if sync.online():
		_receive.rpc(state)
	_draw_state()


@rpc("authority", "call_remote", "reliable")
func _receive(now: Dictionary) -> void:
	state = now
	stage.lit = state.lit
	_draw_state()


func _draw_state() -> void:
	if _stopped:
		return
	for id: int in case.supplies:
		case.supplies[id] = state.ammo
	map.light_wards(state.lit)
	if map.gates.visible == state.gate:
		map.open_gates(state.gate)
	_chalk.visible = state.chalk
	_fuse_box.visible = state.spare > 0
	for id: String in _lure_nodes:
		(_lure_nodes[id] as Node3D).visible = not state.lures.has(id) and (id != "alarm" or state.ivone == "phone")
	(map.people.prates as Node3D).visible = state.prates != "gone"
	(map.people.ivone as Node3D).visible = state.ivone != "gone"
	(map.people.dalva as Node3D).visible = not state.dalva in ["dead", "tape"]
	map.fill_tubs(tubs.usable() if low_water() else [0, 1, 2, 3, 4, 5])
	var seeking: bool = state.tubs.phase == "seek"
	for i in range(6):
		if seeking and i in tubs.usable():
			case.inv.points["tub_%d" % i] = {"kind": "heat", "at": tubs.center(i, 1.1), "radius": 0.8, "celsius": 23.0 if i == state.tubs.spot else 11.0}
		else:
			case.inv.points.erase("tub_%d" % i)
	tubs.draw()


## O que se leva, para a leitura curta da tela.
func tag() -> String:
	if holds_me():
		var mine := rope()
		return "" if mine.is_empty() else ("1 nó" if mine.knots == 1 else "%d nós" % mine.knots)
	var parts := PackedStringArray()
	if state.box_with == _me:
		parts.append("caixa de música")
	var fuses := int(state.fuse_in.get(_me, 0))
	if fuses > 0:
		parts.append("1 fusível" if fuses == 1 else "%d fusíveis" % fuses)
	if state.key and not state.gate:
		parts.append("chave da grade")
	if state.tubs.armed >= 0:
		parts.append("banheira %d em %d s" % [state.tubs.armed + 1, ceili(state.tubs.armed_left)])
	elif state.tubs.phase == "count":
		parts.append("%d" % state.tubs.count)
	return " · ".join(parts)


# --- acontecimentos ---

func _on_event(kind: StringName, peer: int, value: int) -> void:
	var mine := peer == _me
	var hunter: Hunter = case.hunters.get(peer)
	match kind:
		&"wounded":
			if mine:
				_flash(Color(0.5, 0.0, 0.0, 0.55), 0.6)
		&"blackout":
			if hunter != null:
				hunter.blackout(value / 1000.0)
		&"captured":
			if hunter != null:
				hunter.set_captive(&"bound")
			_play(&"grab", _who(peer).get("at", Vector3.ZERO))
			if mine:
				case.drop_hands()
				_fade(1.0, 1.4, 0.7)
		&"entered":
			if hunter == null:
				return
			var at: Vector3 = sync.view.held[peer][2] if sync.view.held.has(peer) else stage.to_stage(hunter.global_position)
			if _host:
				at = _who(peer).at
			hunter.global_position = stage.to_world(at) + Vector3.UP * 0.05
			hunter.velocity = Vector3.ZERO
			var way := (hunt.captivity as WardCaptivity).facing(at)
			hunter.rotation.y = atan2(-way.x, -way.z)
			hunter.head.rotation.x = 0.0
			hunter.look_center = hunter.rotation.y
			hunter.look_limit = 1.15
			if mine:
				_fade(0.0, 1.6)
				_caption(Texts.BOUND, "", Vector3.ZERO)
		&"freed":
			if hunter != null:
				hunter.set_captive(&"")
				hunter.look_limit = 0.0
			if mine:
				_veil.color = Color(0, 0, 0, 0)
			if _host:
				hunt.brain.vanish(18.0)
				hunt.scares.hush()
				hunt.hunt_wait = maxf(hunt.hunt_wait, 30.0)
				if value == 0 and solo():
					_lose_thing(peer)
				_share()
		&"expired":
			if _host and state.box_with == peer:
				# Quem não volta deixa a caixa: ela torna ao quarto dele.
				state.box = "room"
				state.box_with = 0
				_share()
			if hunter != null:
				hunter.set_captive(&"gone")
			if mine:
				_fade(0.85, 1.0)
				case._show_notice("Você não volta esta noite. O parceiro segue sozinho.")
		&"placed":
			if hunter != null:
				hunter.global_position = stage.to_world(_who(peer).at) + Vector3.UP * 0.05
				hunter.velocity = Vector3.ZERO


## No solo, um item fica com ele: vai parar no quarto, arrumado com os brinquedos.
func _lose_thing(peer: int) -> void:
	var bag: Dictionary = case.inv.bags[peer]
	var able := bag.keys().filter(func(item: String) -> bool: return not Texts.LURES.has(item))
	if able.is_empty():
		return
	var item: String = able[hunt.rng.randi_range(0, able.size() - 1)]
	bag.erase(item)
	case.inv.dropped[item] = map.at(case.lair, -0.6, 0.06, 0.4)
	case.inv.push()
	case._notify(peer, "%s ficou com ele." % Backpack.info(item).name)


# --- falas ---

## Frase dos caçadores, uma vez por noite.
@rpc("authority", "call_local", "reliable")
func _say(id: String) -> void:
	if _said.has(id) or holds_me():
		return
	_said[id] = true
	case._show_notice("“%s”" % Texts.ASIDES[id])
	case.notice_time = 4.5


@rpc("authority", "call_local", "reliable")
func _line(text: String, at: Vector3) -> void:
	if at.distance_to(case.local_hunter.global_position) > 26.0:
		return
	_caption(text, text.get_slice(":", 0).get_slice(",", 0).to_lower(), at)


func _caption(text: String, who: String, at: Vector3) -> void:
	case._show_notice(text)
	case.notice_time = 2.4 + text.length() * 0.05
	if case.inv.talk.residents.has(who):
		for i in range(mini(text.split(" ", false).size(), 14)):
			ItemAudio.play_at(self, "talk_%d" % (1 + absi(hash(text) + i * 7) % 3), at, -5.0, 24.0, float(case.inv.talk.residents[who].get("voice", 1.0)) * (1.0 + 0.09 * sin(i * 2.3)), i * 0.16)


# --- desenho ---

func busy_near() -> bool:
	return sync.view.shown or sync.view.over


func rescue_share() -> float:
	for peer: int in sync.view.held:
		if peer != _me:
			return clampf(float(sync.view.held[peer][5]) / Captivity.RESCUE_SECONDS, 0.0, 1.0)
	return 0.0


func threat() -> Vector3:
	return Vector3(0, -500, 0) if sync.view.over or state.tubs.phase == "seek" else stage.to_world(sync.view.at) + Vector3.UP


func _piece(at: Vector3) -> Builder:
	var root := Node3D.new()
	add_child(root)
	root.global_position = at
	var b := Builder.new(root)
	b.reach = 45.0
	return b


func _build_view() -> void:
	creature = Body.new()
	add_child(creature)
	Marks.wear(creature)
	creature.hide()
	_shade = Body.new()
	add_child(_shade)
	Marks.wear(_shade)
	_shade.hide()
	# Quadros das alas e telefones.
	for ward: String in BOARDS:
		var b := _piece(board_at(ward))
		b.box(Vector3(0.5, 0.7, 0.12), Vector3.ZERO, "metal", false)
		b.box(Vector3(0.1, 0.24, 0.1), Vector3(0, 0, -0.1), "paint_red", false, Vector3(0.4, 0, 0))
		b.text(Texts.WARDS[ward], Vector3(0, 0.46, -0.07), PI, 60, Color("#c9c7b8"), 0.0026)
		b.finish()
	for i in range(PHONES.size()):
		var b := _piece(phone_at(i))
		b.box(Vector3(0.2, 0.28, 0.1), Vector3.ZERO, "black", false)
		b.box(Vector3(0.05, 0.22, 0.05), Vector3(0.15, 0, -0.04), "black", false)
		b.finish()
	# O registro marcado a giz, ao lado da porta do quarto.
	var room: Array = Map.ROOMS[case.lair]
	var north: bool = room[2] > 10.0
	var mark := _piece(map.inn(0, float(room[5]) + 1.1, 1.5, 11.36 if north else 8.64))
	for turn: float in [0.7, -0.7]:
		mark.box(Vector3(0.42, 0.05, 0.01), Vector3.ZERO, "white", false, Vector3(0, 0, turn))
	mark.finish()
	_chalk = mark.root
	_build_lair()
	var fuses := _piece(fuses_at())
	fuses.box(Vector3(0.26, 0.1, 0.18), Vector3.ZERO, "paint_yellow", false)
	for i in range(3):
		fuses.tube(0.018, 0.09, Vector3(-0.07 + i * 0.07, 0.08, 0), "candle", false)
	fuses.finish()
	_fuse_box = fuses.root
	for id: String in LURE_SPOTS:
		var b := _piece(lure_at(id))
		match id:
			"pan": b.tube(0.17, 0.03, Vector3.ZERO, "chrome", false)
			"radio": b.box(Vector3(0.3, 0.18, 0.1), Vector3(0, 0.05, 0), "wood", false)
			"alarm": b.tube(0.07, 0.05, Vector3(0, 0.05, 0), "chrome", false, Vector3(PI * 0.5, 0, 0))
			"bell": b.tube(0.09, 0.14, Vector3(0, 0.05, 0), "chrome", false, Vector3.ZERO, 0.04)
		b.finish()
		_lure_nodes[id] = b.root
	# Osório, de pé entre as caixas.
	_osorio = map._figure("c2_lauro", 1.7, "couto")
	add_child(_osorio)
	_osorio.global_position = osorio_at()
	_osorio.rotation.y = 0.15
	map.strike_pose(_osorio)
	for piece: Node in get_children():
		if piece is Node3D and piece != creature and piece != _shade:
			var spot: Vector3 = (piece as Node3D).global_position
			map._put_on_layer(piece, Map.LAYERS[0] if piece == tubs else Map.LAYERS[maxi(0, map.level_at(spot))])
	for one: Node3D in [creature, _shade]:
		_on_every_floor(one)
	for who: String in ["ivone", "dalva"]:
		var figure: Node3D = map.people[who]
		figure.set_meta(&"walks", true)
		figure.reparent(map.inside)
		_on_every_floor(figure)
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	_veil = ColorRect.new()
	_veil.color = Color(0, 0, 0, 0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_veil)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Quem anda entre andares recebe a luz de todos.
func _on_every_floor(node: Node) -> void:
	for piece: Node in node.find_children("*", "VisualInstance3D", true, false):
		if not piece is Light3D:
			(piece as VisualInstance3D).layers = 1 | Map.LAYERS[0] | Map.LAYERS[1] | Map.LAYERS[2]


## O quarto: cortinas, cama feita, caixote com a caixa de música, brinquedos em fila.
func _build_lair() -> void:
	var b := _piece(map.at(case.lair, _shift(), 0, 0))
	var shelf := -1.4 if case.lair == "boiler" else 2.6
	var south := 1.0 if Map.ROOMS[case.lair][2] > 10.0 else -1.0
	Rooms.bed(b, Vector3(-2.6, 0.55, -0.6 * south), 2, 0.8)
	b.box(Vector3(1.9, 0.5, 1.9), Vector3(-2.6, 0.25, -0.6 * south), "h_plank")
	b.box(Vector3(0.7, 0.88, 0.5), Vector3(1.4, 0.44, -1.2 * south), "h_plank")
	b.box(Vector3(2.4, 0.95, 0.4), Vector3(shelf, 0.47, -3.0 * south), "h_plank")
	for i in range(7):
		b.box(Vector3(0.13, 0.16, 0.13), Vector3(shelf - 1.0 + i * 0.32, 1.04, -3.0 * south), ["paint_red", "paint_blue", "paint_yellow"][i % 3], false)
	for x: float in [-4.6, 4.2]:
		b.box(Vector3(0.05, 2.6, 2.2), Vector3(x, 1.9, -0.6 * south), "h_blanket_red", false)
	b.lamp(Vector3(-2.6, 1.7, -0.2 * south), Color("#ff9d4a"), 0.8, 4.0)
	b.finish()


func _fade(dark: float, seconds: float, wait := 0.0) -> void:
	var tween := create_tween()
	if wait > 0.0:
		tween.tween_interval(wait)
	tween.tween_property(_veil, "color", Color(0, 0, 0, dark), seconds)


func _flash(color: Color, seconds: float) -> void:
	_veil.color = color
	create_tween().tween_property(_veil, "color", Color(color, 0.0), seconds)


func _process(delta: float) -> void:
	_draw_creature(delta)
	_draw_people(delta)
	_draw_held(delta)
	var doing := String(case._hold.get("do", ""))
	if _rescuing and doing != "rescue":
		_rescuing = false
		sync.ask(&"rescue", 0)
	if _tugging != (doing == "knot"):
		_tugging = doing == "knot"
		_do.rpc_id(1, "tug", "on" if _tugging else "off")
	case.inv.creature_at = stage.to_world(sync.view.at) + Vector3.UP * 0.5
	case.inv.creature_mood = sync.view.mood


func _draw_creature(delta: float) -> void:
	var view: Dictionary = sync.view
	var statue: int = state.tubs.statue
	var on: bool = view.shown or statue >= 0
	# Para quem está preso, ele é o que ronda ali.
	var mine: Array = view.held.get(_me, [])
	var bound: bool = not mine.is_empty() and mine[0] == Captivity.Phase.MEMORY
	_shade.visible = bound
	if bound:
		_glide(_shade, stage.to_world(mine[3]), mine[4], delta)
		_shade.animate(delta, 0.4, Body.Mode.HOLD_DOWN if rope().get("looking", true) else Body.Mode.COUNT)
		on = false
	map.fingers.visible = on and view.clip == &"fingers"
	if map.fingers.visible:
		map.fingers.global_position = stage.to_world(view.at) + Vector3.UP * (maxf(0.05, stage.depth(view.at)) + 0.03 + 0.02 * sin(Time.get_ticks_msec() * 0.004))
	creature.visible = on and view.clip != &"fingers"
	if view.state != _last_state:
		if view.state == Brain.State.HURT:
			_play(&"salt", view.at)
		_last_state = view.state
	if not creature.visible:
		_was = stage.to_world(view.at)
		creature.global_position = _was
		return
	var at := stage.to_world(view.at)
	var clip: StringName = view.clip
	if statue >= 0:
		at = tubs.center(statue, 1.0)
		if view.state != Brain.State.BANISH:
			clip = &"hush"
	elif view.clip == &"listen":
		at = tubs.center(state.tubs.music, 0.95) + Vector3(-0.6, 0, 0.7)
	var before := creature.global_position
	_glide(creature, at, view.yaw, delta)
	var speed := creature.global_position.distance_to(before) / maxf(delta, 0.001)
	if statue < 0:
		_tramp(delta, speed)
	# Depois do fim, nem respira.
	if statue < 0 or view.state == Brain.State.BANISH or creature.mode != Body.Mode.FINISH:
		creature.animate(delta, minf(speed, 5.0), MODES.get(clip, Body.Mode.LURK))


## Os pés dele: descalços no piso, ou na água, e o fôlego de quem brinca de pega.
func _tramp(delta: float, speed: float) -> void:
	var here := creature.global_position
	if here.distance_to(_tread) > 1.25:
		if here.distance_to(_tread) < 3.0:
			_foot += 1
			var deep := stage.depth(sync.view.at) > 0.07
			_sound(("run_%d" if speed > 2.0 else "wade_%d") % (1 + _foot % 3) if deep else "barefoot_%d" % (1 + _foot % 3), here, 3.0 if speed > 2.0 else -3.0, 0.88, 30.0)
		_tread = here
	_pant -= delta
	if sync.view.state == Brain.State.HUNT and _pant <= 0.0:
		_pant = randf_range(3.2, 5.0)
		_play(&"chase", sync.view.at)


func _glide(body: Node3D, at: Vector3, yaw: float, delta: float) -> void:
	if body.global_position.distance_to(at) > 1.6:
		body.global_position = at
		body.rotation.y = yaw
	body.global_position = body.global_position.lerp(at, minf(1.0, delta * 13.0))
	body.rotation.y = lerp_angle(body.rotation.y, yaw, minf(1.0, delta * 8.0))


func _draw_people(delta: float) -> void:
	for entry: Array in [["ivone", _ivone_shown, state.ivone in ["walk", "phone"], 0.0], ["dalva", _dalva_shown, not state.dalva in ["dead", "tape"], 0.0]]:
		var figure: Node3D = map.people[entry[0]]
		figure.visible = entry[2]
		var shown: Dictionary = entry[1]
		if not entry[2] or shown.at == Vector3.ZERO:
			continue
		var goal := stage.to_world(shown.at)
		figure.global_position = goal if figure.global_position.distance_to(goal) > 3.0 else figure.global_position.lerp(goal, minf(1.0, delta * 10.0))
		figure.rotation = Vector3(0, lerp_angle(figure.rotation.y, shown.yaw, minf(1.0, delta * 7.0)), 0)
		if figure.has_meta(&"rig"):
			figure.get_meta(&"rig").animate(delta, 1.4 if shown.moving else 0.0)


## O parceiro preso aparece de pé junto ao cano; caído de vez, some.
func _draw_held(_delta: float) -> void:
	for peer: int in case.hunters:
		if peer == _me or case.world.is_seated(peer) or run.scene != null:
			continue
		(case.hunters[peer] as Hunter).visible = not (sync.view.held.has(peer) and sync.view.held[peer][0] == Captivity.Phase.GONE)


# --- sons ---

## Só no anfitrião; sai nos dois.
func _cue(kind: StringName, at: Vector3) -> void:
	hunt.cue.emit(kind, at)


func _play(kind: StringName, at: Vector3) -> void:
	if _stopped or not is_inside_tree():
		return
	var here := stage.to_world(at)
	var name := String(kind)
	var me: Vector3 = case.local_hunter.global_position
	if name.begins_with("beat_"):
		# O número cresce no tom: quem conta junto percebe o salto.
		_numbers += 1
		_sound(name, _through(here, me), 4.0, 1.0, 200.0)
		return
	if name.begins_with("say_"):
		if map.level_at(me) >= 0:
			case._show_notice("“%s”" % Texts.NUMBERS[int(name.trim_prefix("say_")) - 1])
			case.notice_time = 1.0
		_sound(name, _through(here, me), 4.0, 1.0, 200.0)
		return
	match kind:
		&"call", &"three":
			for i in range(3):
				get_tree().create_timer(0.01 + i * 0.42).timeout.connect(_sound.bind("knock_%d" % (i + 1), _through(here, me), 5.0 if kind == &"call" else -4.0, 0.9, 200.0 if kind == &"call" else 34.0))
			if kind == &"call":
				get_tree().create_timer(1.9).timeout.connect(_play.bind(&"laugh", at))
			return
		&"steps":
			for i in range(5):
				get_tree().create_timer(0.01 + i * 0.24).timeout.connect(_sound.bind("barefoot_%d" % (1 + i % 3), here, 3.0, 1.0, 24.0))
			return
		&"body":
			# As batidas de quem está preso sobem pelo cano: ouvem-se em todos os andares, junto dele.
			for i in range(3):
				get_tree().create_timer(0.01 + i * 0.5).timeout.connect(_sound.bind("body_%d" % (i + 1), Vector3(here.x, me.y + 1.0 if map.level_at(me) >= 0 else here.y, here.z), 4.0, 0.75, 46.0))
			return
		&"tub_beat":
			_sound("tub_beat_1", here + Vector3.UP, 3.0, 1.0, 26.0)
			# A água leva a batida para as vizinhas.
			for i: int in tubs.usable():
				if tubs.on_stage(i).distance_to(at) > 0.5 and tubs.on_stage(i).distance_to(at) < 6.0:
					get_tree().create_timer(0.09).timeout.connect(_sound.bind("tub_beat_2", tubs.center(i), -4.0, 0.95, 22.0))
			return
		&"splash", &"flee":
			if stage.room_name(at) == "baths":
				tubs.wave(here + Vector3.UP * 1.06)
			elif stage.depth(at) > 0.05:
				tubs.wave(here + Vector3.UP * stage.depth(at))
	if not SOUNDS.has(kind):
		return
	var sound: Array = SOUNDS[kind]
	var pitch: float = sound[2]
	if kind == &"warn":
		pitch = 2.0 / maxf(hunt.profile.warning[clampi(int(sync.view.act) - 1, 0, 2)], 0.5)
	var file: String = sound[0]
	if sound.size() > 4:
		file += "_%d" % randi_range(1, sound[4])
	_sound(file, here, sound[1], pitch, sound[3])


## O som corre pelos canos: chega de perto do ouvido, na direção certa, mesmo de outro andar.
func _through(from: Vector3, me: Vector3) -> Vector3:
	return me + (from - me).limit_length(9.0) if map.level_at(me) >= 0 else from


func _sound(file: String, at: Vector3, volume: float, pitch: float, reach: float) -> void:
	if not is_inside_tree() or _stopped:
		return
	if not _streams.has(file):
		_streams[file] = Audio.clip("res://assets/audio/%s.ogg" % (file.substr(1) if file.begins_with("/") else "hospital/" + file))
	if _streams[file] == null:
		return
	var voice := AudioStreamPlayer3D.new()
	voice.stream = _streams[file]
	voice.volume_db = volume
	voice.pitch_scale = pitch
	voice.unit_size = 6.0 if reach < 80.0 else 14.0
	voice.max_distance = reach
	voice.bus = &"SFX"
	add_child(voice)
	voice.global_position = at + Vector3.UP
	voice.finished.connect(voice.queue_free)
	voice.play()
	if file == "/mina/generator":
		get_tree().create_timer(5.0).timeout.connect(func() -> void:
			if is_instance_valid(voice):
				voice.queue_free())
