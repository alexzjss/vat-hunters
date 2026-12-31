## Rede da caçada. O anfitrião simula tudo; os convidados mandam a própria pose e
## pedidos, e recebem a criatura, os objetos do lugar e o estado de cada caçador.
## Quem desenha lê só "view", "stage" e "hunters", iguais nos dois lados.
extends Node

const Director := preload("res://scripts/ai/hunt_director.gd")
const Stage := preload("res://scripts/ai/stage_props.gd")
const Brain := preload("res://scripts/ai/creature_brain.gd")

signal cue(kind: StringName, at: Vector3)
signal event(kind: StringName, peer: int, value: int)

const RATE := 1.0 / 15.0
const REACH := 2.1
const SALT_REACH := 4.0
const SALT_ANGLE := 28.0
## Passo máximo entre duas poses de um convidado: acima disto não é andar.
const LEAP := 4.0

var director: Director
var stage: Stage
var hunters: Array[Dictionary] = []
var salt: Dictionary = {}
## O que se vê da criatura e da noite.
var view := {"at": Vector3.ZERO, "yaw": 0.0, "shown": false, "clip": &"idle", "state": 0, "act": 1, "mood": 0,
	"frozen": false, "held": {}, "over": false}
var _clock := 0.0
var _host := true


func setup(of: Director, place: Stage) -> void:
	director = of
	stage = place
	hunters = of.hunters
	_host = multiplayer.is_server()
	if not is_host():
		return
	stage.changed.connect(_on_changed)
	director.cue.connect(func(kind: StringName, at: Vector3) -> void: _all(_hear.bind(kind, at), &"_hear", [kind, at]))
	director.act_changed.connect(func(act: int) -> void: _tell(&"act", 0, act))
	director.wounded.connect(func(peer: int, health: int) -> void: _tell(&"wounded", peer, health))
	director.blackout.connect(func(peer: int, seconds: float) -> void: _tell(&"blackout", peer, roundi(seconds * 1000)))
	director.captured.connect(func(peer: int) -> void: _tell(&"captured", peer, 0))
	director.night_lost.connect(func() -> void: _tell(&"lost", 0, 0))
	director.banished.connect(func() -> void: _tell(&"banished", 0, 0))
	var captivity := director.captivity
	captivity.entered.connect(func(peer: int) -> void: _tell(&"entered", peer, 0))
	captivity.spotted.connect(func(peer: int) -> void: _tell(&"spotted", peer, 0))
	captivity.expired.connect(func(peer: int) -> void: _tell(&"expired", peer, 0))
	captivity.echo.connect(func(peer: int, index: int) -> void: _tell(&"echo", peer, index))
	captivity.freed.connect(func(peer: int, rescued: bool) -> void:
		if not rescued:
			salt[peer] = maxi(0, int(salt.get(peer, 0)) - 1)
		# A posição nova vale já: o dono anda sozinho e não a perceberia.
		var at: Vector3 = _prey(peer).at
		_all(_place.bind(peer, at), &"_place", [peer, at])
		_tell(&"freed", peer, int(rescued)))


func is_host() -> bool:
	# Sem rede o próprio processo é o servidor; convidado ainda conectando não é.
	return _host


func online() -> bool:
	return multiplayer.has_multiplayer_peer() and not multiplayer.multiplayer_peer is OfflineMultiplayerPeer \
		and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


static func new_prey(id: int, at: Vector3) -> Dictionary:
	return {"id": id, "at": at, "ahead": Vector3.FORWARD, "lit": true, "noise": 0.0, "hidden": -1, "moving": false,
		"searching": false, "touching": -1, "health": 100, "free": true, "held": false}


func _prey(peer: int) -> Dictionary:
	for prey in hunters:
		if prey.id == peer:
			return prey
	return {}


func _all(here: Callable, method: StringName, args: Array) -> void:
	here.call()
	if online():
		rpc.callv([method] + args)


func _tell(kind: StringName, peer: int, value: int) -> void:
	_all(_event.bind(kind, peer, value), &"_event", [kind, peer, value])


# --- anfitrião ---

func tick(delta: float) -> void:
	if not is_host():
		return
	director.tick(delta)
	var brain := director.brain
	view.at = brain.at
	view.yaw = brain.yaw
	view.shown = brain.shown
	view.clip = brain.clip
	view.state = brain.state
	view.act = director.act
	view.mood = brain.mood()
	view.over = director.over
	view.frozen = brain.frozen > 0.0
	view.held = {}
	for peer: int in director.captivity.held:
		var one: Dictionary = director.captivity.held[peer]
		view.held[peer] = [one.phase, one.left, one.body, one.shade, one.shade_yaw, one.rescue]
	_clock += delta
	if _clock >= RATE and online():
		_clock = 0.0
		var people := []
		for prey in hunters:
			people.append([prey.id, prey.at, prey.ahead, prey.lit, prey.hidden, prey.health, prey.free, prey.held, salt.get(prey.id, 0)])
		_state.rpc([brain.at, brain.yaw, brain.shown, brain.clip, brain.state, director.act, view.mood, director.over, view.frozen], view.held, people)


func _on_changed(kind: StringName, index: int) -> void:
	if online():
		var entry: Variant = _list(kind)
		_change.rpc(kind, index, (entry[index] as Dictionary).duplicate() if entry is Array and index < entry.size() else {})


func _list(kind: StringName) -> Variant:
	match kind:
		&"door":
			return stage.doors
		&"light":
			return stage.lights
		&"furniture", &"shake":
			return stage.furniture
		&"own":
			return stage.own
		&"loose":
			return stage.loose
	return null


@rpc("authority", "unreliable_ordered")
func _state(creature: Array, held: Dictionary, people: Array) -> void:
	view.at = creature[0]
	view.yaw = creature[1]
	view.shown = creature[2]
	view.clip = creature[3]
	view.state = creature[4]
	view.act = creature[5]
	view.mood = creature[6]
	view.over = creature[7]
	view.frozen = creature[8]
	view.held = held
	for one: Array in people:
		var prey := _prey(one[0])
		if prey.is_empty():
			prey = new_prey(one[0], one[1])
			hunters.append(prey)
		if one[0] != multiplayer.get_unique_id():
			prey.at = one[1]
			prey.ahead = one[2]
			prey.lit = one[3]
		prey.hidden = one[4]
		prey.health = one[5]
		prey.free = one[6]
		prey.held = one[7]
		salt[one[0]] = one[8]


@rpc("authority", "reliable")
func _change(kind: StringName, index: int, entry: Dictionary) -> void:
	var list: Variant = _list(kind)
	if list is Array and index < list.size():
		(list[index] as Dictionary).merge(entry, true)
	stage.changed.emit(kind, index)


@rpc("authority", "reliable")
func _hear(kind: StringName, at: Vector3) -> void:
	cue.emit(kind, at)


@rpc("authority", "reliable")
func _event(kind: StringName, peer: int, value: int) -> void:
	event.emit(kind, peer, value)


@rpc("authority", "reliable")
func _place(peer: int, at: Vector3) -> void:
	_prey(peer).at = at
	event.emit(&"placed", peer, 0)


# --- caçadores ---

## Pose do caçador local; o convidado a envia, o anfitrião já a tem.
func send_pose(prey: Dictionary) -> void:
	if not is_host():
		_pose.rpc_id(1, prey.at, prey.ahead, prey.lit, prey.noise, prey.moving, prey.searching, prey.touching)


@rpc("any_peer", "unreliable_ordered")
func _pose(at: Vector3, ahead: Vector3, lit: bool, noise: float, moving: bool, searching: bool, touching: int) -> void:
	var prey := _prey(multiplayer.get_remote_sender_id())
	if not multiplayer.is_server() or prey.is_empty() or not at.is_finite() or not ahead.is_finite() or ahead.length() < 0.5:
		return
	# Escondido ou recém-solto quem manda na posição é o anfitrião.
	if prey.hidden < 0 and at.distance_to(prey.at) < LEAP:
		prey.at = at
	prey.ahead = ahead.normalized()
	prey.lit = lit
	prey.noise = clampf(noise, 0.0, 20.0)
	prey.moving = moving
	prey.searching = searching
	prey.touching = touching


## Pedido de ação. O anfitrião confere alcance e estado.
func ask(kind: StringName, index := 0) -> void:
	if is_host():
		_apply(multiplayer.get_unique_id() if online() else 1, kind, index)
	else:
		_ask.rpc_id(1, kind, index)


@rpc("any_peer", "reliable")
func _ask(kind: StringName, index: int) -> void:
	if multiplayer.is_server():
		_apply(multiplayer.get_remote_sender_id(), kind, index)


func _within(prey: Dictionary, list: Array, index: int) -> bool:
	return index >= 0 and index < list.size() and (list[index].at as Vector3).distance_to(prey.at) <= REACH


func _apply(peer: int, kind: StringName, index: int) -> void:
	var prey := _prey(peer)
	if prey.is_empty() or not prey.free or director.over:
		return
	match kind:
		&"door":
			if _within(prey, stage.doors, index):
				if stage.doors[index].held > 0.0:
					_all(_hear.bind(&"rattle", stage.doors[index].at), &"_hear", [&"rattle", stage.doors[index].at])
					_tell(&"stuck", peer, index)
				else:
					stage.set_door(index, not stage.doors[index].open)
					_all(_hear.bind(&"creak", stage.doors[index].at), &"_hear", [&"creak", stage.doors[index].at])
		&"hide":
			if prey.hidden < 0 and _within(prey, stage.hides, index) and not hunters.any(func(other: Dictionary) -> bool: return other.hidden == index):
				prey.hidden = index
				prey.lit = false
				prey.at = stage.hides[index].at
				director.hid(peer, index, stage.hides[index].front)
				_all(_place.bind(peer, prey.at), &"_place", [peer, prey.at])
		&"leave":
			if prey.hidden >= 0:
				var out: Vector3 = stage.hides[prey.hidden].front
				prey.hidden = -1
				_all(_place.bind(peer, out), &"_place", [peer, out])
		&"take":
			if _within(prey, stage.own, index) and stage.own[index].holder == 0:
				stage.own[index].holder = peer
				stage.changed.emit(&"own", index)
				director.report(&"object_taken", peer, prey.at)
		&"drop":
			for i in range(stage.own.size()):
				if stage.own[i].holder == peer:
					stage.own[i].holder = 0
					stage.own[i].at = prey.at
					stage.changed.emit(&"own", i)
		&"loose":
			if _within(prey, stage.loose, index) and not stage.loose[index].get("taken", false) and not stage.loose[index].essential:
				stage.loose[index].taken = true
				salt[peer] = int(salt.get(peer, 0)) + 2
				stage.changed.emit(&"loose", index)
		&"salt":
			_throw(prey)
		&"flash":
			_tell(&"flash", peer, int(director.flash(prey.at, prey.ahead)))
		&"rescue":
			director.captivity.hold(prey, index == 1)
		&"lair":
			if stage.lair.distance_to(prey.at) < 2.8:
				director.report(&"lair_found", peer, prey.at)
		&"rite", &"rite_done":
			director.report(&"rite_started" if kind == &"rite" else &"rite_done", peer, prey.at)


func _throw(prey: Dictionary) -> void:
	if int(salt.get(prey.id, 0)) <= 0 or prey.hidden >= 0:
		return
	salt[prey.id] -= 1
	var toward: Vector3 = director.brain.at - prey.at
	var hit: bool = (prey.ahead as Vector3).angle_to(Vector3(toward.x, 0, toward.z)) < deg_to_rad(SALT_ANGLE) \
		and director.ward(&"salt", prey.at, SALT_REACH)
	_tell(&"salt", prey.id, int(hit))
