## O caso da Mina do Corvo, "O Homem que Voltou". A noite é de mine_night.gd e as manhãs, de
## mine_morning.gd. Roteiro: docs/secoes/C2_WENDIGO.md.
## Textos: mine_texts.gd, gerado de docs/secoes/C2_FALAS.md.
extends "res://scripts/cases/world_case.gd"

const Texts := preload("res://scripts/cases/mina/mine_texts.gd")
const Map := preload("res://scripts/cases/mina/mine_map.gd")
const Tunnels := preload("res://scripts/cases/mina/mine_tunnels.gd")
const Folk := preload("res://scripts/creatures/townsfolk.gd")
const Trail := preload("res://scripts/investigation/trail.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Dressing := preload("res://scripts/cases/mina/mine_dressing.gd")
const Night := preload("res://scripts/cases/mina/mine_night.gd")
const NightTexts := preload("res://scripts/cases/mina/mine_night_texts.gd")
const Sounds := preload("res://scripts/cases/mina/mine_sounds.gd")
const Morning := preload("res://scripts/cases/mina/mine_morning.gd")

## As respostas certas; o jogo não confere, só a noite e os finais usam.
const ANSWERS := {"creature": "wendigo", "weakness": "fire", "lair": "", "extra": "nora", "who": "davi", "how": "marked_lot", "why": "fear"}
## Segundos segurando [E] nos gestos próprios.
const GESTURES := {"lower": 2.5}
## Batidas no cano: quantas em cada tentativa, e o tempo até a resposta.
const KNOCKS := [3, 5]
const ANSWER_AFTER := 2.2
const KNOCK_GAP := 0.42
const SCARES := ["snow", "echo", "davi"]

var map: Map
var tunnels: Tunnels
var trail: Trail
## A caçada em curso, só à noite.
var night: Night
var morning: Morning
## O que mudou nesta campanha, igual nos dois computadores.
var lair := "engine"
var pine_spot := 0
var ring_spot := 0
var surname := ""
var lauro_name := ""
var _scare := ""
var _scare_done := false
var _in_woods := 0.0
var _knocked := 0
var _knock_wait := 0.0
var _hanging := 0.0


# --- montagem ---

func _prepare() -> void:
	Backpack.extra["flares"] = {"name": "Sinalizadores", "slot": Equipment.FLARE_SLOT, "asset": "flare", "cells": Backpack.ONE}
	Backpack.extra["flaregun"] = {"name": "Pistola sinalizadora", "slot": Equipment.FLARE_GUN_SLOT, "asset": "flare_gun", "cells": Backpack.CORNER}
	map = guest.mine
	tunnels = map.tunnels
	var rng := RandomNumberGenerator.new()
	rng.seed = run.campaign.state.case_seed + 202
	lair = Tunnels.LAIRS[rng.randi() % 3]
	pine_spot = rng.randi() % 3
	ring_spot = rng.randi() % 3
	surname = Texts.SURNAMES[rng.randi() % Texts.SURNAMES.size()]
	lauro_name = Texts.LAUROS[rng.randi() % Texts.LAUROS.size()]
	# No máximo um susto de dia, e metade dos dias não tem nenhum.
	rng.seed = run.campaign.state.case_seed * 7 + run.campaign.night
	_scare = SCARES[rng.randi() % SCARES.size()] if rng.randf() < 0.5 else ""
	map.arrange(pine_spot, lair)
	_hanging = Map.HUNG


func _settled() -> void:
	_lay_trail()
	morning = Morning.new()
	morning.case = self
	morning.run = run
	add_child(morning)
	var sounds := Sounds.new()
	sounds.case = self
	add_child(sounds)


func dead() -> Array:
	return run.campaign.fallen(run.campaign.active_case)


## Como o caso terminou, para a campanha lembrar.
func ending() -> Dictionary:
	return {"who": inv.conclusion("who"), "dead": dead().duplicate(), "fate": ""}


func case_title() -> String:
	return "O Homem que Voltou"


func case_location() -> String:
	return "Mina do Corvo"


func trunk_items() -> Array:
	return ["emf", "camera", "recorder", "thermometer", "shotgun", "flares", "lighter"]


func _daylight(at: Vector3) -> float:
	if not tunnels.room_at(at).is_empty():
		return 0.0
	return 0.4 if not map.inside(at).is_empty() else 1.0


func _moods() -> Dictionary:
	return Texts.MOODS


func _fill(text: String) -> String:
	return text.replace("{sobrenome}", surname).replace("{lauro}", lauro_name)


func set_phase(phase: int) -> void:
	local_hunter.can_sneak = phase == Campaign.Phase.NIGHT
	tunnels.open_stone(phase == Campaign.Phase.NIGHT)
	map.lids.visible = phase != Campaign.Phase.NIGHT
	if night != null and phase != Campaign.Phase.NIGHT:
		# Só na fila: o aviso pode vir do meio do quadro da própria noite.
		night.stop()
		night.queue_free()
		night = null
	match phase:
		Campaign.Phase.DAY:
			for who: String in map.people:
				(map.people[who] as Node3D).show()
				map.send_home(who)
			morning.apply_losses()
		Campaign.Phase.NIGHT:
			morning.apply_losses()
			# À noite a turma está trancada no refeitório.
			for who: String in map.people:
				(map.people[who] as Node3D).hide()
			if night == null:
				night = Night.new()
				night.case = self
				night.run = run
				add_child(night)
		Campaign.Phase.DAWN:
			if run.campaign.state.dawn == "victory":
				for who: String in map.people:
					(map.people[who] as Node3D).show()
				morning.finale()
			elif run.campaign.state.dawn == "failed" and "inacio" in dead() and run.campaign.fact("davi", "") != "isca":
				run.campaign.set_fact("davi", "mudado")


func welcome(peer: int) -> void:
	super(peer)
	if night != null:
		supplies[peer] = night.state.ammo


func farewell(peer: int) -> void:
	if night != null:
		night.part(peer)
	super(peer)


func wants_key() -> bool:
	return bench != null and night != null and night.holds_me() or super()


func _threat_position() -> Vector3:
	return night.threat() if night != null else super()


func _exit_tree() -> void:
	super()
	# A tabela da mochila é estática: não fica nada deste caso nela.
	for item: String in ["flares", "flaregun"]:
		Backpack.extra.erase(item)


func leave() -> void:
	super()
	if night != null:
		night.stop()
	morning.leave()
	tunnels.open_stone(false)
	for who: String in map.people:
		map.send_home(who)


# --- provas ---

func _declare() -> void:
	inv.extra_question = "Quem ainda está vivo?"
	for id: String in NightTexts.CATALOG:
		inv.catalog[id] = NightTexts.CATALOG[id].duplicate(true)
	inv.cards = Texts.CARDS.duplicate()
	for id: String in Texts.CATALOG:
		var entry: Dictionary = Texts.CATALOG[id].duplicate(true)
		entry.text = _fill(entry.text)
		entry.cards = entry.cards.map(func(card: String) -> String: return lair if card == "lair" else card)
		inv.catalog[id] = entry
	for who: String in Texts.HELP:
		inv.catalog["help_" + who] = {"side": "case", "tool": "talk", "place": "Acampamento", "title": Texts.RESIDENTS[who].name + ": hoje à noite", "cards": [],
			"text": Texts.HELP[who], "optional": true}
	var residents := {}
	for who: String in Texts.RESIDENTS:
		var person: Dictionary = Texts.RESIDENTS[who].duplicate(true)
		person["node"] = map.people[who]
		residents[who] = person
	inv.talk.residents = residents
	_declare_camp()
	_declare_woods()
	_declare_mine()
	_declare_slope()
	inv.places = {
		"despensa": _spot(map.at("refeitorio", 6.6, 0, 0), 2.6), "alojamento": _spot(map.at("alojamento", 0, 0, 0), 5.5),
		"enfermaria": _spot(map.at("enfermaria", 0, 0, 0), 4.5), "chefe": _spot(map.at("chefe", 0, 0, 0), 4.0),
		"pinheiro": _spot(map.spot(Map.PINES[pine_spot].x, Map.PINES[pine_spot].y), 9.0), "mata": _spot(map.spot(Map.FIRE.x, Map.FIRE.y), 9.0),
		"encosta": _spot(map.vent(lair), 9.0),
		# A mina fica embaixo da encosta: quem confere a altura é _watch_mine().
		"galeria": _spot(Vector3(0, -900, 0), 0.0), "camara": _spot(Vector3(0, -900, 0), 0.0),
	}


func _neutral(id: String, at: Vector3, radius := 0.4) -> void:
	inv.points[id] = {"kind": "mark", "at": at, "radius": radius, "text": Texts.NEUTRAL[id][1]}


func _heat(id: String, at: Vector3, celsius: float, more := {}) -> void:
	inv.points[id] = {"kind": "heat", "at": at, "radius": 0.5, "celsius": celsius}
	inv.points[id].merge(more, true)


func _voice(id: String, at: Vector3, radius: float) -> void:
	inv.points[id] = {"kind": "voice", "at": at, "radius": radius, "evidence": id, "line": Texts.TAPES[id]}


func _declare_camp() -> void:
	_mark("hooks", map.at("refeitorio", -5.2, 1.5, -4.2), 0.8)
	_neutral("calendar", map.at("refeitorio", -1.6, 1.6, -4.3))
	_heat("davi_cold", Vector3.ZERO, 6.0, {"node": map.people.davi, "offset": Vector3(0, 1.25, 0), "evidence": "davi_cold"})
	for who: String in ["zulmira", "baltazar", "inacio", "beto"]:
		_heat("heat_" + who, Vector3.ZERO, 36.0, {"node": map.people[who], "offset": Vector3(0, 1.25, 0)})
	_heat("stove", map.at("refeitorio", 2.4, 0.8, -3.5), 210.0)
	_voice("tape_mess", map.at("refeitorio", -5.0, 0.6, 7.0), 4.0)
	_mark("pantry", map.at("refeitorio", 5.3, 1.6, -4.1), 0.8, {"needs": {"scene": "pantry"}})
	_paper(map.at("refeitorio", 8.86, 1.5, 1.0), "pantry_sheet", true, Basis(Vector3.UP, -PI * 0.5))
	# Os caixotes voltam para as marcas de pó da prateleira baixa.
	inv.puzzle.pieces = {}
	var crates := [["crate_peach", "PÊSSEGO", 5.45, Vector3(7.6, 0, 2.6)], ["crate_sardine", "SARDINHA", 6.6, Vector3(5.4, 0, 2.4)], ["crate_flour", "FUBÁ", 7.75, Vector3(6.6, 0, 3.4)]]
	for entry: Array in crates:
		var node := _crate(entry[1])
		add_child(node)
		node.position = map.at("refeitorio", entry[3].x, 0.0, entry[3].z)
		node.rotation.y = 0.5 * crates.find(entry) - 0.4
		inv.puzzle.pieces[entry[0]] = {"node": node, "scene": "pantry", "home": map.at("refeitorio", entry[2], 0.57, -4.0), "yaw": 0.0, "reach": 0.55, "turn": 50.0, "height": 0.2}
	# A mochila de Davi está sempre ao pé da cama dele; muda onde a aliança foi escondida.
	var hide: Vector3 = [map.at("alojamento", -5.5, 0.42, -1.0), map.at("alojamento", -4.6, 0.5, -1.45), map.at("alojamento", -3.5, 0.3, -2.55)][ring_spot]
	_mark("ring", hide, 0.35)
	inv.points["ring_mark"] = {"kind": "emf", "at": hide}
	_mark("knife", map.at("alojamento", 3.6, 0.8, 1.5), 0.35)
	_neutral("cards", map.at("alojamento", 3.1, 0.8, 1.7), 0.3)
	_neutral("boot", map.at("alojamento", 1.8, 0.2, -0.6), 0.35)
	_neutral("guitar", map.at("alojamento", -5.6, 0.7, 1.4), 0.45)
	_neutral("letter", map.at("alojamento", 4.6, 0.6, -2.4), 0.35)
	_paper(map.at("enfermaria", 2.6, 0.78, 2.4), "sick_file")
	_neutral("scale", map.at("enfermaria", 3.9, 0.3, -0.6), 0.4)
	_paper(map.at("chefe", 0.6, 0.78, -2.1), "shift_book")
	_mark("silver", map.at("chefe", 3.2, 0.05, 1.6), 0.55)
	inv.points["silver_mark"] = {"kind": "emf", "at": map.at("chefe", 3.2, -0.2, 1.6)}
	inv.points["generator"] = {"kind": "noise", "at": map.spot(26, -72, 0.7), "radius": 0.9, "strength": 1.0}
	_mark("ore_hut", map.at("cabana", -1.1, 0.3, 1.9), 0.6)
	_heat("hut_stove", map.at("cabana", 1.4, 0.7, -1.4), 160.0)
	_mark("broken_store", map.at("deposito", 0.0, 0.2, 2.1), 0.8)


func _crate(label: String) -> Node3D:
	var root := Node3D.new()
	var b := Builder.new(root)
	b.reach = 60.0
	b.box(Vector3(0.56, 0.36, 0.42), Vector3(0, 0.19, 0), "own:planks", false)
	b.finish()
	b.text(label, Vector3(0, 0.2, 0.216), 0.0, 40, Color("#2a2119"), 0.0022)
	return root


func _declare_woods() -> void:
	var pine: Vector2 = Map.PINES[pine_spot]
	inv.points["claws"] = {"kind": "photo", "at": map.spot(pine.x, pine.y, Map.HUNG) + Vector3(0, 0, 0.6), "radius": 0.8, "photo": "claws"}
	var body := map.body_at()
	for part: Array in [["ankle", Vector3(0, 0.95, 0), "O tornozelo esquerdo saiu do lugar."], ["bite", Vector3(0, 0.1, 0), "A mordida tem dentes de gente, só que maior."], ["face", Vector3(0, -0.6, 0), "Os cílios estão brancos. A boca ficou aberta."]]:
		inv.points[part[0]] = {"kind": "body_part", "at": body + (part[1] as Vector3), "look": Vector3(0.1, 0.1, 0.62), "celsius": -6.0, "text": part[2]}
		if part[0] != "face":
			inv.points[part[0]]["evidence"] = "corpse"
	_voice("tape_pine", map.spot(pine.x, pine.y, 1.0), 7.0)
	var end := map.clearing()
	_mark("trail_end", map.spot(end.x, end.y, 0.05), 1.0)
	_mark("old_fire", map.spot(Map.FIRE.x, Map.FIRE.y, 0.15), 0.9)
	_heat("old_ashes", map.spot(Map.FIRE.x, Map.FIRE.y, 0.1), -4.0)
	_mark("bear", map.spot(Map.BEAR.x, Map.BEAR.y, 1.15), 1.2)


func _declare_mine() -> void:
	_neutral("helmet", tunnels.at(-2.4, 26, 0.15))
	_mark("crack", tunnels.at(0.75, 55.2, 1.5), 0.7)
	_voice("tape_chamber", tunnels.middle("chamber", 0.8), 7.0)
	_mark("bones", tunnels.at(5.6, 58.2, 0.2), 0.6)
	_mark("shirt", tunnels.at(-6.2, 64.6, 0.3), 0.6)
	_paper(tunnels.at(5.9, 63.4, 0.32), "tomas_note")
	# Quatro lugares em volta da lanterna apagada; o caixote de Davi não saiu do dele.
	inv.puzzle.pieces.merge({
		"lot_helmet": _lot(_helmet(), Vector2(0.0, 60.1), Vector3(-5.2, 0, 57.4)),
		"lot_canteen": _lot(_canteen(), Vector2(1.6, 61.7), Vector3(5.0, 0, 65.6)),
		"lot_gloves": _lot(_gloves(), Vector2(0.0, 63.3), Vector3(-5.6, 0, 62.6)),
	})
	_mark("lots", tunnels.at(-1.6, 61.7, 0.4), 0.9, {"needs": {"scene": "lots"}})
	_mark("stick", tunnels.at(0.0, 61.2, 0.06), 0.3, {"needs": {"scene": "lots"}})
	_furnish_chamber()


func _lot(node: Node3D, home: Vector2, from: Vector3) -> Dictionary:
	add_child(node)
	node.position = tunnels.at(from.x, from.z)
	node.rotation.y = from.x
	return {"node": node, "scene": "lots", "home": tunnels.at(home.x, home.y, 0.02), "yaw": 0.0, "reach": 0.6, "turn": 180.0, "height": 0.15}


func _thing(parts: Callable) -> Node3D:
	var root := Node3D.new()
	var b := Builder.new(root)
	b.reach = 50.0
	parts.call(b)
	b.finish()
	return root


func _helmet() -> Node3D:
	return _thing(func(b: Builder) -> void:
		Dressing.tube(b, 0.15, 0.13, Vector3(0, 0.08, 0), "paint_yellow", false, Vector3.ZERO, 0.07, 16)
		Dressing.tube(b, 0.19, 0.02, Vector3(0, 0.02, 0), "paint_yellow", false, Vector3.ZERO, -1.0, 16)
		b.text("A.", Vector3(0, 0.08, 0.15), 0.0, 40, Color("#1c1712"), 0.002))


func _canteen() -> Node3D:
	return _thing(func(b: Builder) -> void:
		Dressing.tube(b, 0.11, 0.07, Vector3(0, 0.12, 0), "paint_red", false, Vector3(PI * 0.5, 0, 0), -1.0, 18)
		Dressing.tube(b, 0.03, 0.06, Vector3(0, 0.25, 0), "black", false, Vector3.ZERO, -1.0, 10)
		b.text("N.", Vector3(0, 0.12, 0.04), 0.0, 40, Color("#e8dfc8"), 0.002))


func _gloves() -> Node3D:
	return _thing(func(b: Builder) -> void:
		for side: float in [-1.0, 1.0]:
			b.box(Vector3(0.13, 0.05, 0.26), Vector3(side * 0.09, 0.03, 0), "cloth", false, Vector3(0, side * 0.2, 0))
		b.text("T.", Vector3(0.09, 0.057, 0.02), 0.0, 40, Color("#e8dfc8"), 0.002).rotation.x = -PI * 0.5)


## O que os quatro deixaram na câmara: marcas de assento, iniciais na parede, camas de lona.
func _furnish_chamber() -> void:
	var b := Builder.new(self)
	b.reach = 60.0
	for seat: Array in [[0.0, 60.1, "A."], [1.6, 61.7, "N."], [0.0, 63.3, "T."], [-1.6, 61.7, "D."]]:
		var at := tunnels.at(seat[0], seat[1])
		b.box(Vector3(0.55, 0.012, 0.55), at + Vector3(0, 0.01, 0), "tar", false)
		var out := Vector3(seat[0], 0, -(seat[1] - 61.7)).normalized()
		b.text(seat[2], at + out * 0.42 + Vector3(0, 0.02, 0), 0.0, 60, Color("#cbbf9f"), 0.004).rotation.x = -PI * 0.5
	# O caixote de Davi, com as lascas no pé.
	b.box(Vector3(0.45, 0.36, 0.4), tunnels.at(-1.6, 61.7, 0.19), "planks")
	for i in range(9):
		b.box(Vector3(0.05, 0.008, 0.012), tunnels.at(-1.25 + 0.05 * (i % 3), 61.55 + 0.09 * (i % 4), 0.015), "paint_cream", false, Vector3(0, i * 0.9, 0))
	Dressing.tube(b, 0.08, 0.24, tunnels.at(0.0, 61.7, 0.12), "rust", false)
	# Os quatro palitos, lado a lado; o curto tem o talho.
	for i in range(4):
		var long := 0.06 if i == 0 else 0.11
		b.box(Vector3(0.008, 0.008, long), tunnels.at(-0.06 + i * 0.04, 61.2, 0.015), "paint_cream", false)
	b.box(Vector3(0.012, 0.01, 0.006), tunnels.at(-0.06, 61.2, 0.017), "black", false)
	b.box(Vector3(1.0, 0.24, 0.7), tunnels.at(5.6, 58.2, 0.12), "cloth", false)
	for i in range(5):
		Dressing.tube(b, 0.025, 0.42, tunnels.at(5.4 + i * 0.09, 58.5, 0.28), "paint_cream", false, Vector3(PI * 0.5, 0.15 * i, 0), -1.0, 8)
	b.box(Vector3(0.8, 0.06, 0.6), tunnels.at(-6.2, 64.6, 0.04), "cloth", false, Vector3(0, 0.4, 0))
	b.box(Vector3(0.9, 0.1, 1.8), tunnels.at(4.7, 63.6, 0.05), "cloth")
	b.box(Vector3(0.14, 0.28, 0.3), tunnels.at(5.9, 63.4, 0.15), "tar", false)
	b.finish()


func _declare_slope() -> void:
	var here := map.vent(lair)
	for id: String in Tunnels.LAIRS:
		var c := map.vent(id, 0.5)
		if id == lair:
			_heat("warm_vent", c, 11.0, {"evidence": "warm_vent", "radius": 0.9})
		else:
			_heat("vent_" + id, c, -8.0, {"radius": 0.9})
	_mark("cans", map.cans_at() + Vector3(0.15, 0.1, 0.15), 0.6)
	inv.points["vent_photo"] = {"kind": "photo", "at": here + Vector3(0.2, 0.75, 0), "radius": 0.6, "photo": "vent_photo"}
	_voice("tape_vent", here, 4.0)


## Do pinheiro à clareira, pegadas que afundam; em volta da fogueira, duas voltas.
func _lay_trail() -> void:
	trail = Trail.new()
	trail.hunters = hunters
	add_child(trail)
	var from: Vector2 = Map.PINES[pine_spot]
	var to := map.clearing()
	var way := (to - from).normalized()
	var over := Vector2(-way.y, way.x)
	var count := int(from.distance_to(to) / 1.5)
	for i in range(1, count + 1):
		var p := from + way * (i * 1.5) + over * (0.22 if i % 2 == 0 else -0.22)
		trail.add("print", map.spot(p.x, p.y, 0.03), atan2(-way.x, way.y))
	for i in range(34):
		var a := TAU * i / 17.0
		var p := Map.FIRE + Vector2(cos(a), sin(a)) * (3.4 + 0.15 * (i / 17))
		trail.add("print", map.spot(p.x, p.y, 0.03), PI * 0.5 - a)


# --- o que as provas mudam ---

func _on_proof(id: String, _peer: int) -> void:
	if not multiplayer.is_server():
		return
	for who: String in Texts.OPENS:
		if not inv.talk.residents.has(who):
			continue
		for topic: String in Texts.OPENS[who]:
			if id in Texts.OPENS[who][topic]:
				_unlock(who, topic)
	for who: String in Texts.HELP_AFTER:
		if not inv.talk.residents.has(who):
			continue
		for topic: String in Texts.HELP_AFTER[who]:
			if inv.talk.residents[who].topics[topic].get("evidence", "") == id:
				_unlock(who, "help")
	if id == "pantry" and _scare == "davi" and not _scare_done:
		_stand_behind.rpc()
	inv.push()


# --- gestos próprios ---

func target() -> Dictionary:
	if _seated() or run.scene != null:
		return {}
	if night != null and local_hunter.captive in [&"", &"hidden", &"caged"] and bench.mode.is_empty():
		var thing := night.target(local_hunter.head.global_position, -local_hunter.head.global_basis.z)
		if not thing.is_empty():
			return thing
	if morning.waiting() and local_hunter.global_position.distance_to(map.people.davi.global_position) < 4.0:
		return {"do": "fate", "id": "davi"}
	if local_hunter.downed or local_hunter.captive != &"" or not bench.mode.is_empty() or not _talking.is_empty() \
			or not inv.puzzle.held(multiplayer.get_unique_id()).is_empty():
		return super()
	var origin := local_hunter.head.global_position
	var direction := -local_hunter.head.global_basis.z
	var pine := map.spot(Map.PINES[pine_spot].x, Map.PINES[pine_spot].y, 1.3) + Vector3(0, 0, 0.6)
	if not inv.taken.has("rope") and inv.sees(origin, direction, pine, 2.6, 0.7):
		return {"do": "lower", "id": "rope"}
	if _knock_wait <= 0.0:
		for id: String in tunnels.pipes:
			if inv.sees(origin, direction, tunnels.pipes[id], 2.2, 0.35):
				return {"do": "knock", "id": id}
		if inv.sees(origin, direction, tunnels.at(0, Tunnels.STONE_D - 1.2, 1.4), 2.4, 1.1) and not inv.night:
			return {"do": "knock", "id": "stone"}
	var now := super()
	if night != null and now.get("do", "") in ["talk", "show"]:
		# Ninguém da turma está fora do refeitório, e Davi já não conversa.
		now = {}
	if now.is_empty() and night != null and night.shout_ready():
		return {"do": "shout", "id": ""}
	return now


func _case_prompt() -> String:
	var now := target()
	if now.is_empty():
		return ""
	return "Segure [E]" if _seconds(now) > 0.0 else "[E]"


## Quanto se segura [E] neste gesto.
func _seconds(now: Dictionary) -> float:
	return float(GESTURES.get(now.do, HOLDS.get(now.do, night.need(now.do, now.id) if night != null else 0.0)))


func _case_progress() -> float:
	return night.rescue_share() if night != null and _hold.get("do", "") == "rescue" else super()


func _case_action(id: int, kind: int, slot: int, aim: Vector3) -> void:
	if night != null and kind == ACT_ATTACK:
		night.attack(id, slot, aim)


func _handle_action(id: int, kind: int, slot: int, aim: Vector3) -> void:
	if kind == ACT_RELOAD:
		if night != null and slot == Night.SHOTGUN and slot in loadout.get(id, []):
			night.reload(id)
		return
	super(id, kind, slot, aim)


func _tag() -> String:
	if night != null and bench.mode.is_empty():
		match kit:
			Night.FLARE: return "%d sinalizadores" % night.state.ammo[Night.FLARES]
			Night.FLARE_GUN: return "%d tiros" % night.state.ammo[Night.SIGNALS]
			0: return night.tag()
	return super()


func _interact() -> void:
	var now := target()
	if now.is_empty():
		return
	var seconds := _seconds(now)
	if seconds > 0.0:
		_hold = {"do": now.do, "id": now.id, "time": 0.0, "need": seconds}
		if night != null:
			night.hold_begun(now.do)
		return
	act(now.do, now.id)


func act(what: String, id: String) -> void:
	if night != null and night.act(what, id):
		return
	match what:
		"fate": morning.open_choice()
		"lower": _ask_lower.rpc_id(1)
		"knock":
			_knock_wait = ANSWER_AFTER * 3.0
			_ask_knock.rpc_id(1, id)
		_: super(what, id)


@rpc("any_peer", "call_local", "reliable")
func _ask_lower() -> void:
	if not multiplayer.is_server() or inv.taken.has("rope"):
		return
	var pine := map.spot(Map.PINES[pine_spot].x, Map.PINES[pine_spot].y)
	if (hunters[_asker()] as Node3D).global_position.distance_to(pine) < 4.0:
		inv.taken["rope"] = true
		inv.push()


func _on_state() -> void:
	super()
	# O corpo só se examina depois de baixado.
	if inv.taken.has("rope") and not inv.bodies.has("lauro"):
		inv.bodies["lauro"] = {"at": map.body_at(), "radius": 0.9, "parts": ["ankle", "bite", "face"]}
		ItemAudio.play_at(self, "creak", map.body_at() + Vector3.UP * 3.0, -6.0, 20.0)


@rpc("any_peer", "call_local", "reliable")
func _ask_knock(id: String) -> void:
	if not multiplayer.is_server() or not (id == "stone" or tunnels.pipes.has(id)):
		return
	var at: Vector3 = tunnels.at(0, Tunnels.STONE_D - 1.4, 1.4) if id == "stone" else tunnels.pipes[id]
	var peer := _asker()
	if not hunters.has(peer) or (hunters[peer] as Node3D).global_position.distance_to(at) > 4.0:
		return
	var count: int = KNOCKS[_knocked % KNOCKS.size()]
	_knocked += 1
	var answered := id == lair or id == "stone" and _scare == "echo" and not _scare_done
	if id == "stone" and answered:
		_scare_done = true
	_play_knocks.rpc(at, count, answered)
	if id == lair:
		get_tree().create_timer(ANSWER_AFTER + count * KNOCK_GAP * 2.0).timeout.connect(func() -> void:
			if is_inside_tree():
				inv.discover("pipe", peer))


## As de quem bate são secas; as que voltam vêm de longe, abafadas.
@rpc("authority", "call_local", "reliable")
func _play_knocks(at: Vector3, count: int, answered: bool) -> void:
	_knock_wait = ANSWER_AFTER + count * KNOCK_GAP * (2.0 if answered else 1.0)
	for i in range(count):
		_knock_at(at, i * KNOCK_GAP, 0.0, 1.25)
		if answered:
			_knock_at(at + Vector3(0, 0, -2.0), ANSWER_AFTER + (count + i) * KNOCK_GAP, -9.0, 0.8)


func _knock_at(at: Vector3, wait: float, volume: float, pitch: float) -> void:
	get_tree().create_timer(wait).timeout.connect(func() -> void:
		if not is_inside_tree():
			return
		var player := Audio.spatial(self, Audio.clip("res://assets/audio/ghost/knock.ogg"), volume, 26.0, at, &"SFX")
		player.pitch_scale = pitch
		player.finished.connect(player.queue_free)
		player.play())


# --- quadro a quadro ---

func _update_case(delta: float) -> void:
	super(delta)
	_knock_wait = maxf(0.0, _knock_wait - delta)
	if multiplayer.is_server() and not inv.night:
		_watch_mine()
		_watch_woods(delta)


func _process(delta: float) -> void:
	super(delta)
	if bench == null:
		return
	var goal: float = Map.LOWERED if inv.taken.has("rope") else Map.HUNG
	if not is_equal_approx(_hanging, goal):
		_hanging = move_toward(_hanging, goal, delta * 1.6)
		map.hang_at(_hanging)


func _watch_mine() -> void:
	for hunter: Node3D in hunters.values():
		var room := tunnels.room_at(hunter.global_position)
		var place: String = {"gallery": "galeria", "chamber": "camara"}.get(room, "")
		if not place.is_empty() and not inv.visited.has(place):
			inv.visited[place] = true
			inv.push()


# --- o susto raro do dia ---

## Neve que cai de um pinheiro parado, na frente de quem anda pela mata.
func _watch_woods(delta: float) -> void:
	if _scare != "snow" or _scare_done:
		return
	for hunter: Node3D in hunters.values():
		var y := map.global_position.z - hunter.global_position.z
		if y > -48.0 and y < 24.0 and tunnels.room_at(hunter.global_position).is_empty() and map.global_position.distance_to(hunter.global_position) < 130.0:
			_in_woods += delta
			if _in_woods > 35.0:
				_scare_done = true
				var ahead := -hunter.global_basis.z * Vector3(1, 0, 1)
				var best := Vector3.INF
				for tree: Transform3D in map._trees:
					var to := tree.origin - hunter.global_position
					if to.length() > 5.0 and to.length() < 13.0 and to.normalized().dot(ahead) > 0.75 and (not best.is_finite() or to.length() < best.distance_to(hunter.global_position)):
						best = tree.origin
				if best.is_finite():
					_drop_snow.rpc(best)
				else:
					# Nenhum pinheiro à frente agora: tenta de novo já, já.
					_scare_done = false
					_in_woods = 32.0
			return


@rpc("authority", "call_local", "reliable")
func _drop_snow(foot: Vector3) -> void:
	for i in range(4):
		ItemFx.puff(self, foot + Vector3(0.9, 7.0 - i * 1.8, 0.6), Color(0.88, 0.92, 0.96, 0.5), 0.35, 22, Vector3(0, -3.5, 0), 1.6)
	ItemAudio.play_at(self, "creak", foot + Vector3.UP * 8.0, -2.0, 30.0, 0.7)


## Davi parado à porta da despensa, até alguém o encarar um pouco.
@rpc("authority", "call_local", "reliable")
func _stand_behind() -> void:
	_scare_done = true
	var davi: Node3D = map.people.davi
	davi.global_position = map.at("refeitorio", 5.6, 0.0, 1.6)
	davi.global_rotation.y = 0.0
	var eyes := 0.0
	while is_inside_tree() and eyes < 2.0:
		await get_tree().process_frame
		var to := davi.global_position + Vector3.UP * 1.5 - local_hunter.head.global_position
		if to.length() > 9.0 or to.normalized().dot(-local_hunter.head.global_basis.z) > 0.8:
			eyes += get_process_delta_time()
	# Volta ao lugar só quando ninguém daqui está olhando.
	while is_inside_tree():
		await get_tree().process_frame
		var to := davi.global_position + Vector3.UP * 1.5 - local_hunter.head.global_position
		if to.normalized().dot(-local_hunter.head.global_basis.z) < 0.1 or to.length() > 14.0:
			map.send_home("davi")
			return


# --- frases dos caçadores ---

func _aside_text(id: String) -> String:
	return Texts.ASIDES[id]


func _next_aside() -> String:
	var here := local_hunter.global_position
	var room := tunnels.room_at(here)
	if not _said.has("arrival") and here.distance_to(map.at("refeitorio", 0, 0, 0)) < 34.0:
		return "arrival"
	if not _said.has("pine") and here.distance_to(map.body_at()) < 11.0:
		return "pine"
	if not _said.has("mouth") and room == "ramp":
		return "mouth"
	if not _said.has("chamber") and room == "chamber":
		return "chamber"
	for id: String in ["hooks", "trail_end", "davi_cold", "lots", "pipe"]:
		if not _said.has(id) and inv.found.get(id, 0) == multiplayer.get_unique_id():
			return id
	return ""


# --- vozes ---

## Cada pessoa tem as próprias sílabas; a frase cai no fim, e a pergunta sobe. Uma gravação
## em voice/mina/<pessoa>_<número da fala>.ogg toma o lugar delas.
func _murmur(resident: String, line: String) -> void:
	say_as(resident, line, inv.talk.at(resident), 1.0, -5.0, inv.talk.HEARING * 1.6)


## `slow` acima de 1 arrasta a frase: é assim que ele imita, com a voz certa e o tempo errado.
func say_as(who: String, line: String, at: Vector3, slow: float, volume: float, reach: float) -> void:
	var spoken := Audio.clip("res://assets/audio/voice/mina/%s_%d.ogg" % [who, absi(line.hash())])
	if spoken != null:
		_syllable(spoken, at, 1.0, 0.0, volume + 5.0, reach)
		return
	# A narração entre as falas não tem voz: só o que está entre aspas.
	var words := PackedStringArray()
	var open := false
	for word in line.split(" ", false):
		if word.begins_with("“"):
			open = true
		if open:
			words.append(word)
		if word.contains("”"):
			open = false
	if words.is_empty():
		words = line.split(" ", false)
	var when := 0.0
	var total := mini(words.size(), 18)
	for i in range(total):
		var fall := 1.06 - 0.14 * i / maxf(1.0, total - 1.0)
		if words[i].contains("?") or i + 1 < total and words[i + 1].contains("?"):
			fall += 0.16
		for k in range(clampi(words[i].length() / 4, 1, 3)):
			var clip := Audio.clip("res://assets/audio/mina/voz_%s_%d.ogg" % [who, 1 + absi(hash(words[i]) + k * 5) % 6])
			if clip != null:
				_syllable(clip, at, fall * (1.0 + 0.05 * sin(i * 2.3 + k)) * (0.94 if slow > 1.0 else 1.0), when, volume, reach)
			when += 0.135 * slow
		when += 0.05 * slow
		if words[i].right(1) in [",", ".", ";", ":", "…", "?", "”"]:
			when += 0.28 * slow


func _syllable(clip: AudioStream, at: Vector3, pitch: float, wait: float, volume: float, reach: float) -> void:
	get_tree().create_timer(wait).timeout.connect(func() -> void:
		if not is_inside_tree():
			return
		var voice := Audio.spatial(self, clip, volume, reach, at, &"Voice")
		voice.pitch_scale = pitch
		voice.finished.connect(voice.queue_free)
		voice.play())
