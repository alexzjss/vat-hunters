## A última rodada, na sala das banheiras: chave geral, caixa de música, contar até dez no cano,
## achar em qual ele se escondeu e ligar o circuito dela. As regras rodam no anfitrião, sobre
## `night.state.tubs`; o desenho é igual nos dois.
extends Node3D

const Map := preload("res://scripts/cases/hospital/ward_map.gd")
const Stage := preload("res://scripts/cases/hospital/ward_stage.gd")
const Hunt := preload("res://scripts/cases/hospital/ward_hunt.gd")
const Texts := preload("res://scripts/cases/hospital/ward_night_texts.gd")
const Builder := preload("res://scripts/world/builder.gd")

const MUSIC_SECONDS := 7.0
const SEEK_SECONDS := 40.0
const BEAT := 1.15
const FAKE_BEAT := 6.5
const TAPS := 10
## Ritmo aceito entre duas batidas de quem conta.
const TAP_SLOW := 1.9
const TAP_FAST := 0.28
const SOLO_DELAY := 8.0
const CHASE_SECONDS := 20.0
const SHOCK := 40
const SHOCK_REACH := 0.4
const DALVA_AFTER := 6.0
const DALVA_SPEED := 1.3
## Ordem em que as banheiras entram: com a água baixa, as últimas ficam secas.
const ORDER := [0, 4, 2, 3, 1, 5]

var night: Node3D
var map: Map
var _beat := 0.0
var _fake := 3.0
var _tap := 0.0
var _switches: Array[MeshInstance3D] = []
var _bulbs: Array[StandardMaterial3D] = []
var _steam: Array[CPUParticles3D] = []
var _toy: Node3D
var _box: Node3D
var _spark: OmniLight3D
## Placar de giz dele: riscos por rodada jogada.
var _marks: Array = []


static func fresh() -> Dictionary:
	return {"phase": "", "spot": -1, "decoy": -1, "music": -1, "count": 0, "left": 0.0, "armed": -1, "armed_left": 0.0, "tries": 0, "statue": -1, "seeks": 0, "tricky": false}


func now() -> Dictionary:
	return night.state.tubs


## Quantas banheiras têm água nesta noite.
func usable() -> Array:
	var amount := 6
	if night.low_water():
		amount = 4
	if night.solo():
		amount = 3 if night.low_water() else 4
	return ORDER.slice(0, amount)


func center(i: int, lift := 1.05) -> Vector3:
	return map.inn(0, Map.TUBS[i].x, lift, Map.TUBS[i].y)


func on_stage(i: int) -> Vector3:
	return night.stage.spot(0, Map.TUBS[i].x, Map.TUBS[i].y)


func pipe_at() -> Vector3:
	return map.inn(0, 43.6, 1.3, 11.78)


func master_at() -> Vector3:
	return map.at("gallery", 2.0, 2.1, -3.82)


func switch_at(i: int) -> Vector3:
	return map.at("gallery", 1.0 - i * 0.4, 2.1, -3.82)


func sockets_at() -> Vector3:
	return map.at("gallery", -1.9, 2.1, -3.82)


func in_room(at: Vector3) -> bool:
	return night.stage.room_name(at) == "baths"


# --- o que se pode fazer ---

func offers(me: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var t := now()
	if night.hunt_act() < 3 or t.phase == "won":
		return out
	if t.phase == "":
		out.append({"do": "master", "at": master_at(), "radius": 0.45})
	else:
		if t.armed < 0 and t.phase != "chase":
			for i in range(6):
				out.append({"do": "throw", "id": str(i), "at": switch_at(i), "radius": 0.19, "reach": 2.6})
	if int(night.state.fuse_in.get(me, 0)) > 0:
		out.append({"do": "fit", "at": sockets_at(), "radius": 0.35})
	if t.phase in ["", "dark"] and night.state.box_with == me and (t.phase == "dark" or night.state.score < Hunt.LEAST):
		for i: int in usable():
			out.append({"do": "wind", "id": str(i), "at": center(i), "radius": 1.1, "reach": 3.0})
	if t.phase in ["music", "count"]:
		out.append({"do": "tap", "at": pipe_at(), "radius": 0.5})
	if night.state.dalva == "tub":
		out.append({"do": "plea", "at": night.dalva_at() + Vector3.UP * 1.5, "radius": 0.35})
		out.append({"do": "pull", "at": night.dalva_at() + Vector3.UP * 0.8, "radius": 0.45})
	return out


## Só no anfitrião. Devolve false se não era daqui.
func act(what: String, id: String, peer: int, who: Dictionary) -> bool:
	var t := now()
	match what:
		"master":
			if t.phase != "" or night.hunt.act < 3:
				return true
			night.take_fuses(peer)
			if night.state.panel < 1:
				night.case._notify(peer, "Falta um fusível.")
				return true
			t.phase = "dark"
			night.blackout()
		"fit":
			night.take_fuses(peer)
			night._cue(&"click", who.at)
		"wind":
			if not t.phase in ["", "dark"] or night.state.box_with != peer or not in_room(who.at):
				return true
			if night.state.score < Hunt.LEAST:
				# Ainda não jogou o bastante: a caixa o chama, e ele quer outra rodada.
				if not night.hunt.playing() and not night.hunt.called:
					night.hunt.called = true
					night._cue(&"music", who.at)
					night._say.rpc("more")
				return true
			if t.phase != "dark":
				return true
			night.state.box = "tub"
			night.state.box_with = 0
			t.music = int(id)
			_music()
		"tap":
			_knocked(who)
		"throw":
			if t.phase in ["", "won", "chase"] or t.armed >= 0 or not int(id) in range(6) or night.stage.room_name(who.at) != "gallery":
				return true
			if night.state.panel < 1:
				night.case._notify(peer, "Sem fusível.")
				return true
			t.armed = int(id)
			t.armed_left = SOLO_DELAY if night.solo() else 0.25
			night._cue(&"click", who.at)
		"plea":
			if night.state.dalva == "tub" and Texts.PLEAS.has(id) and night.pleas_left().has(id):
				night.state.dalva_heard.append(id)
				night.run.campaign.set_fact("dalva_sabe", (night.state.dalva_heard as Array).duplicate())
				night._line.rpc(Texts.PLEAS[id][1], night.dalva_at())
				night.state.dalva = "out"
		"pull":
			if night.state.dalva == "tub":
				night.state.dalva = "out"
				night.hunt.heard(peer, 1.0)
				night._cue(&"splash", who.at)
		_:
			return false
	return true


func _music() -> void:
	var t := now()
	t.phase = "music"
	t.left = MUSIC_SECONDS
	t.count = 0
	t.tricky = false
	night.hunt.finale = true
	var brain: RefCounted = night.hunt.brain
	brain.vanish()
	brain.at = on_stage(t.music)
	brain.shown = true
	brain.clip = &"listen"
	var way: Vector3 = night.stage.spot(0, 46.0, 11.0) - brain.at
	brain.yaw = atan2(-way.x, -way.z)
	night._cue(&"music", brain.at)


## Uma batida no cano. Fora do ritmo ou apressada, ele se irrita e trapaceia.
func _knocked(who: Dictionary) -> void:
	var t := now()
	if not t.phase in ["music", "count"] or t.phase == "music" and t.left > 0.0 or not in_room(who.at):
		return
	if _tap < TAP_FAST and t.count > 0:
		return
	if t.count > 0 and _tap > TAP_SLOW:
		t.count = 0
		t.tricky = true
	_tap = 0.0
	t.count += 1
	t.phase = "count"
	night._cue(StringName("beat_%d" % t.count), night.stage.to_stage(pipe_at()))
	if t.count >= TAPS:
		_hide()


## Ele se esconde numa das banheiras. Em outra, solta bolhas e um brinquedo.
func _hide() -> void:
	var t := now()
	var able := usable().filter(func(i: int) -> bool: return i != t.spot)
	var rng: RandomNumberGenerator = night.hunt.rng
	t.phase = "seek"
	t.spot = able[rng.randi_range(0, able.size() - 1)]
	var empty := usable().filter(func(i: int) -> bool: return i != t.spot)
	t.decoy = empty[rng.randi_range(0, empty.size() - 1)]
	t.left = SEEK_SECONDS * (0.75 if t.tricky else 1.0)
	t.seeks += 1
	_beat = 0.6
	var brain: RefCounted = night.hunt.brain
	brain.vanish()
	brain.at = on_stage(t.spot)
	night._cue(&"splash", brain.at)


func tick(delta: float) -> void:
	var t := now()
	_tap += delta
	if t.armed >= 0:
		t.armed_left -= delta
		if t.armed_left <= 0.0:
			_throw(t.armed)
			return
	match String(t.phase):
		"music":
			t.left -= delta
		"seek":
			_seek(delta)
		"chase":
			var brain: RefCounted = night.hunt.brain
			if not brain.hunting() and not brain.busy() and not night.hunt.captivity.someone_inside():
				# Quem errou foram vocês: ele aceita outra rodada.
				_music()
				night._share()


func _seek(delta: float) -> void:
	var t := now()
	if night.hunt.captivity.someone_inside():
		return
	_beat -= delta
	if _beat <= 0.0:
		_beat = BEAT
		night._cue(&"tub_beat", on_stage(t.spot))
	_fake -= delta
	if _fake <= 0.0:
		_fake = FAKE_BEAT
		night._cue(&"bubbles", on_stage(t.decoy))
	if night.state.dalva == "tub":
		return
	t.left -= delta
	if t.seeks >= 2 and t.left < SEEK_SECONDS - DALVA_AFTER and night.state.dalva == "desk" and not night.convinced():
		night.dalva_comes()
	if t.left <= 0.0:
		_hide()
		night._share()


## Lugar de quem se debruça na borda, do lado da porta.
func beside(i: int) -> Vector3:
	return on_stage(i) + Vector3(0, 0, 1.35)


func _touching(i: int, prey: Dictionary) -> bool:
	var off: Vector3 = prey.at - on_stage(i)
	return absf(off.x) < 1.8 + SHOCK_REACH and absf(off.z) < 1.1 + SHOCK_REACH and Stage.level_of(prey.at) == 0


func _throw(i: int) -> void:
	var t := now()
	t.armed = -1
	night.state.panel -= 1
	night._cue(&"shock", on_stage(i))
	_flash.rpc(i)
	for prey: Dictionary in night.hunt.hunters:
		if prey.free and _touching(i, prey):
			prey.health = maxi(5, int(prey.health) - SHOCK)
			night.hunt.wounded.emit(prey.id, prey.health)
	if t.phase == "seek" and i == t.spot:
		t.phase = "won"
		t.statue = i
		if night.state.dalva == "tub":
			night.state.dalva = "dead"
			night.run.campaign.set_fact("dalva", "morta")
		night.win()
		return
	if t.phase == "seek":
		t.tries += 1
		t.phase = "chase"
		var brain: RefCounted = night.hunt.brain
		brain.at = night.stage.dark_point(on_stage(t.spot))
		var prey: Dictionary = night.hunt._closest(brain.at)
		night._cue(&"rage", brain.at)
		if not prey.is_empty():
			brain.hunt(prey.id)
			brain._hunt_left = CHASE_SECONDS
	night._share()


@rpc("authority", "call_local", "reliable")
func _flash(i: int) -> void:
	_spark.global_position = center(i, 1.7)
	_spark.light_energy = 7.0
	create_tween().tween_property(_spark, "light_energy", 0.0, 1.4)


# --- desenho ---

func build() -> void:
	var b := Builder.new(self)
	b.reach = 60.0
	var pipe := pipe_at()
	b.tube(0.075, 4.0, Vector3(pipe.x, Map.LEVELS[0] + 2.0, pipe.z), "h_rust", true)
	b.tube(0.12, 0.1, pipe, "red_iron")
	# Chave geral, seis alavancas e a caixa dos fusíveis.
	b.box(Vector3(0.5, 0.7, 0.1), master_at() + Vector3(0, 0, -0.02), "paint_red", false)
	b.box(Vector3(0.4, 0.5, 0.1), sockets_at() + Vector3(0, 0, -0.02), "paint_yellow", false)
	for i in range(6):
		b.box(Vector3(0.3, 0.55, 0.04), switch_at(i) + Vector3(0, 0, -0.01), "h_plank", false)
		b.text(str(i + 1), switch_at(i) + Vector3(0, 0.38, -0.05), PI, 70, Color("#d8d2ba"), 0.003)
	b.finish()
	for i in range(6):
		var knob := MeshInstance3D.new()
		var shape := BoxMesh.new()
		shape.size = Vector3(0.07, 0.2, 0.09)
		knob.mesh = shape
		var skin := StandardMaterial3D.new()
		skin.albedo_color = Color("#6d2a22")
		skin.emission_enabled = true
		skin.emission = Color("#ff7a3a")
		skin.emission_energy_multiplier = 0.0
		knob.material_override = skin
		add_child(knob)
		knob.global_position = switch_at(i) + Vector3(0, 0, -0.07)
		_switches.append(knob)
		_bulbs.append(skin)
		_steam.append(_vapor(center(i, 1.05)))
	for at: Vector3 in [pipe + Vector3(-1.5, 0.35, 0.05), night.tally_at()]:
		_marks.append(_tally(at, at.z > night.map.inn(0, 0, 0, 10.0).z))
	_box = Node3D.new()
	add_child(_box)
	var box := Builder.new(_box)
	box.box(Vector3(0.24, 0.13, 0.17), Vector3(0, 0.065, 0), "wood_dark", false)
	box.box(Vector3(0.25, 0.02, 0.18), Vector3(0, 0.2, -0.08), "wood", false, Vector3(1.1, 0, 0))
	box.tube(0.02, 0.07, Vector3(0.15, 0.07, 0), "chrome", false, Vector3(0, 0, PI * 0.5))
	box.tube(0.02, 0.09, Vector3(0, 0.17, 0), "candle", false)
	box.finish()
	_toy = Node3D.new()
	add_child(_toy)
	var toy := Builder.new(_toy)
	toy.box(Vector3(0.3, 0.08, 0.14), Vector3.ZERO, "paint_red", false)
	toy.box(Vector3(0.12, 0.1, 0.1), Vector3(0, 0.08, 0), "white", false)
	toy.finish()
	_spark = OmniLight3D.new()
	_spark.light_color = Color("#bcd9ff")
	_spark.light_energy = 0.0
	_spark.omni_range = 16.0
	add_child(_spark)


## Quatro rodas de giz na parede. Cada rodada que vale risca uma.
func _tally(at: Vector3, south: bool) -> Array:
	var out := []
	var side := -1.0 if south else 1.0
	for i in range(Hunt.LEAST):
		var b := Builder.new(self)
		b.reach = 30.0
		var c := at + Vector3((i - 1.5) * 0.34 * -side, 0, 0)
		for k in range(10):
			var turn := k * TAU / 10.0
			b.box(Vector3(0.075, 0.016, 0.008), c + Vector3(cos(turn), sin(turn), 0) * 0.11, "white", false, Vector3(0, 0, turn + PI * 0.5))
		b.finish()
		var cross := Node3D.new()
		add_child(cross)
		var x := Builder.new(cross)
		x.reach = 30.0
		for turn: float in [0.8, -0.75]:
			x.box(Vector3(0.34, 0.028, 0.01), c, "white", false, Vector3(0, 0, turn))
		x.finish()
		out.append(cross)
	return out


func _vapor(at: Vector3) -> CPUParticles3D:
	var puff := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.5, 0.5)
	var haze := StandardMaterial3D.new()
	haze.albedo_color = Color(0.75, 0.8, 0.8, 0.05)
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = haze
	puff.mesh = quad
	puff.amount = 14
	puff.lifetime = 2.6
	puff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	puff.emission_box_extents = Vector3(1.3, 0.02, 0.7)
	puff.gravity = Vector3(0, 0.12, 0)
	puff.initial_velocity_max = 0.1
	puff.emitting = false
	add_child(puff)
	puff.global_position = at
	return puff


func draw() -> void:
	var t := now()
	var seeking: bool = t.phase == "seek"
	for i in range(6):
		_steam[i].emitting = seeking and i == t.spot
		var on: bool = t.armed == i
		_switches[i].rotation.x = -0.7 if on else 0.5
		_bulbs[i].emission_energy_multiplier = 1.6 if on else 0.0
	for row: Array in _marks:
		for i in range(row.size()):
			(row[i] as Node3D).visible = i < int(night.state.score)
	_toy.visible = seeking
	if seeking:
		_toy.global_position = center(t.decoy, 1.08)
	_box.visible = night.state.box != "held"
	if night.state.box == "tub" and t.music >= 0:
		_box.global_position = center(t.music, 1.16) + Vector3(0.5, 0, 1.0)
	elif night.state.box == "room":
		_box.global_position = night.box_at()


## A água que ele desloca ao entrar ou trocar de banheira.
func wave(at: Vector3) -> void:
	var ring := MeshInstance3D.new()
	var shape := TorusMesh.new()
	shape.inner_radius = 0.46
	shape.outer_radius = 0.5
	ring.mesh = shape
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.7, 0.8, 0.8, 0.5)
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = skin
	add_child(ring)
	ring.global_position = at
	ring.scale = Vector3(0.6, 0.15, 0.6)
	var grow := create_tween()
	grow.tween_property(ring, "scale", Vector3(5.0, 0.15, 5.0), 2.2)
	grow.parallel().tween_property(skin, "albedo_color:a", 0.0, 2.2)
	grow.tween_callback(ring.queue_free)
