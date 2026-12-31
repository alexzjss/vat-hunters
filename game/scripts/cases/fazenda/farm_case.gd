## O primeiro caso, "A Noite em que Ninguém Abriu", dentro do mundo aberto. Usa a
## investigação da B3 com os caçadores, o carro e a campanha que já existem, em vez de
## criar os seus. Roteiro: docs/secoes/C1_FAZENDA.md. Textos: farm_texts.gd.
extends "res://scripts/investigation/investigation_case.gd"

const Texts := preload("res://scripts/cases/fazenda/farm_texts.gd")
const Map := preload("res://scripts/cases/fazenda/farm_map.gd")
const Village := preload("res://scripts/cases/fazenda/village_map.gd")
const Art := preload("res://scripts/world/art.gd")
const Folk := preload("res://scripts/creatures/townsfolk.gd")
const Campaign := preload("res://scripts/campaign/campaign.gd")
const Night := preload("res://scripts/cases/fazenda/farm_night.gd")
const NightTexts := preload("res://scripts/cases/fazenda/farm_night_texts.gd")
const Morning := preload("res://scripts/cases/fazenda/farm_morning.gd")
const Sounds := preload("res://scripts/cases/fazenda/farm_sounds.gd")
const Props := preload("res://scripts/cases/fazenda/farm_props.gd")

## As respostas certas; o jogo não confere, só a noite e os finais usam.
const ANSWERS := {"creature": "ghost", "weakness": "receive", "lair": "", "extra": "porch", "who": "teresa", "how": "locked_out", "why": "save_caio"}
const LEAF := 2.4
## Segundos com o EMF parado sobre a marca até a leitura ir para o dossiê.
const EMF_SETTLE := 1.2
const EMF_NEAR := 1.7
## Provas que dependem do ponteiro do EMF: ponto -> prova.
const EMF_PROOFS := {"porch_mark": "porch_emf", "grave_mark": "grave"}
const HOUSE_COLD := 2.0
## A cortiça (1,42 m) cabe no forro da tampa (1,16 m).
const LID_FIT := 0.82
## O corpo, enquanto está sob as tábuas.
const BURIED := Vector3(0, -60, 0)

var world: Node3D
## O hóspede que monta os lugares do caso (`farm_guest.gd`).
var guest: Node3D
var run: Node
var map: Map
var village: Village
var props: Props
## A caçada em curso (farm_night.gd), só à noite.
var night: Night
var morning: Morning
## O que mudou nesta campanha, igual nos dois computadores.
var lair := "office"
var grave_spot := 0
var key_spot := 0
var family := ""
var owner_name := ""
var buyer := ""
var _said: Dictionary = {}
var _emf_time := 0.0
var _emf_on := ""
var _scare := ""
var _scare_done := false
var _trunk_wanted := false


# --- montagem ---

func _ready() -> void:
	Audio.ensure_buses()
	_music_level = Audio.get_bus_linear(&"Music")
	map = guest.farm
	village = guest.village
	props = guest.props
	hunters = world.hunters
	local_hunter = hunters[multiplayer.get_unique_id()]
	_draw_lots()
	_build_case()
	emf_sound = _audio_player("emf", &"SFX", SILENT_DB)
	# As músicas antigas ficam caladas: aqui o som é o do mundo.
	music_exploration = _audio_player("music_exploration", &"Music", SILENT_DB)
	music_chase = _audio_player("music_chase", &"Music", SILENT_DB)
	music_banish = _audio_player("music_banish", &"Music", SILENT_DB)
	for id: int in peer_ids:
		health[id] = 100
		supplies[id] = [0, 0, 0, 0]
		loadout[id] = []
		cooldown[id] = 0.0
	_build_trunk()
	_build_hud()
	_after_ready()
	_reset_house()
	morning = Morning.new()
	morning.case = self
	morning.run = run
	add_child(morning)
	var sounds := Sounds.new()
	sounds.case = self
	add_child(sounds)


## A casa como amanhece: portas no lugar, gelo só no covil.
func _reset_house() -> void:
	for id: String in map.doors:
		map.set_door(id, Map.DOORS[id][3], true)
	for id: String in Map.LAIRS:
		map.frost[id].visible = id == lair
	props.thaw_seals(false)
	props.set_fire(false, 0.0)
	props.finale(false)


## A campanha mudou de fase (nos dois computadores).
func set_phase(phase: int) -> void:
	if night != null and phase != Campaign.Phase.NIGHT:
		# Só na fila: o aviso pode vir do meio do quadro da própria noite.
		night.stop()
		night.queue_free()
		night = null
	local_hunter.can_sneak = phase == Campaign.Phase.NIGHT
	match phase:
		Campaign.Phase.DAY:
			_reset_house()
			_bury()
			morning.apply_losses()
			morning.show_bodies(true)
		Campaign.Phase.NIGHT:
			morning.apply_losses()
			morning.show_bodies(false)
			if night == null:
				_bury()
				night = Night.new()
				night.case = self
				night.run = run
				add_child(night)
		Campaign.Phase.DAWN:
			_bury()
			if run.campaign.state.dawn == "victory":
				map.set_door("front", true, true)
				props.set_fire(true, 60.0)
				props.finale(true)
				morning.finale()


## O corpo volta para baixo da varanda até alguém abrir as tábuas certas.
func _bury() -> void:
	if multiplayer.is_server():
		inv.puzzle.carried.erase("corpse")
		inv.puzzle.placed["corpse"] = [BURIED, 0.0]
		inv.push()


## Como o caso terminou, para a campanha lembrar.
func ending() -> Dictionary:
	return {"who": inv.conclusion("who"), "dead": run.campaign.fallen(run.campaign.active_case).duplicate(), "told": false}


## O parceiro chegou ou saiu no meio, sem refazer o caso.
func welcome(peer: int) -> void:
	peer_ids.append(peer)
	health[peer] = 100
	supplies[peer] = night.state.ammo if night != null else [0, 0, 0, 0]
	loadout[peer] = []
	cooldown[peer] = 0.0


func farewell(peer: int) -> void:
	if night != null:
		night.part(peer)
	var i := peer_ids.find(peer)
	if i >= 0:
		peer_ids.remove_at(i)
	for table: Dictionary in [health, supplies, loadout, cooldown]:
		table.erase(peer)


## Sorteio da campanha: a mesma semente nos dois lados.
func _draw_lots() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = run.campaign.state.case_seed + 101
	lair = Map.LAIRS[rng.randi() % 3]
	grave_spot = rng.randi() % 3
	key_spot = rng.randi() % 3
	family = Texts.FAMILIES[rng.randi() % Texts.FAMILIES.size()]
	owner_name = Texts.OWNERS[rng.randi() % Texts.OWNERS.size()]
	buyer = Texts.BUYERS[rng.randi() % Texts.BUYERS.size()]
	var suitcase := rng.randi() % 2
	# No máximo um susto de dia, e metade dos dias não tem nenhum.
	rng.seed = run.campaign.state.case_seed * 7 + run.campaign.night
	_scare = ["eye", "knock"][rng.randi() % 2] if rng.randf() < 0.5 else ""
	map.place_remains(grave_spot)
	map.place_key(key_spot)
	map.place_suitcase(suitcase)
	map.name_grave("%s %s" % [owner_name, family])
	for id: String in Map.LAIRS:
		map.frost[id].visible = id == lair
	for figure in map.figures:
		figure.show()
	map.set_layer(map.remains, Folk.PHOTO_LAYER)
	map.set_layer(map.eye, Folk.PHOTO_LAYER)


func case_title() -> String:
	return "A Noite em que Ninguém Abriu"


func case_location() -> String:
	return "Fazenda Vale Frio"


func trunk_items() -> Array:
	return ["emf", "camera", "recorder", "thermometer", "shotgun", "iron", "salt", "lighter"]


func trunk_transform() -> Transform3D:
	return world.car.trunk_point.global_transform


func _daylight(at: Vector3) -> float:
	if map.indoors(at) or not village.inside(at).is_empty():
		return 0.4
	return 1.0


func _place_of(id: String) -> String:
	return Texts.CATALOG[id].place


## O nome da campanha no lugar das chaves; as falas nunca trazem nome que varia.
func _fill(text: String) -> String:
	return text.replace("{família}", family).replace("{comprador}", buyer).replace("{dono}", owner_name)


func _declare() -> void:
	inv.extra_question = "Onde está o corpo?"
	inv.cards = Texts.CARDS.duplicate()
	for id: String in Texts.CATALOG:
		var entry: Dictionary = Texts.CATALOG[id].duplicate(true)
		entry.text = _fill(entry.text)
		entry.cards = entry.cards.map(func(card: String) -> String: return lair if card == "lair" else card)
		inv.catalog[id] = entry
	for who: String in Texts.HELP:
		inv.catalog["help_" + who] = {"side": "case", "tool": "talk", "place": "vila", "title": Texts.RESIDENTS[who].name + ": hoje à noite", "cards": [],
			"text": Texts.HELP[who], "optional": true}
	_declare_village()
	_declare_road()
	_declare_house()
	_declare_porch()
	_declare_kitchen()
	_declare_night()
	inv.places = {
		"venda": _spot(village.at("venda", 0, 0, 0), 6.0), "capela": _spot(village.at("capela", 0, 0, 0), 7.0),
		"oficina": _spot(village.at("oficina", 0, 0, 0), 7.0), "olivia": _spot(village.at("olivia", 0, 0, 0), 5.5),
		"norberto": _spot(village.at("norberto", 0, 0, 0), 5.0), "porteira": _spot(map.at(94, 45), 14.0),
		"cozinha": _spot(map.middle("kitchen"), 3.0), "cemiterio": _spot(map.at(-90, 6), 14.0), "alojamento": _spot(map.at(38, 60), 8.0),
		# O andar de cima não se mede no plano: quem confere é _watch_upstairs().
		"andar": _spot(Vector3(0, -900, 0), 0.0),
	}


## O que a noite acrescenta: provas dela, o pé de cabra e o corpo.
func _declare_night() -> void:
	for id: String in NightTexts.CATALOG:
		inv.catalog[id] = NightTexts.CATALOG[id].duplicate(true)
	Backpack.extra["crowbar"] = {"name": "Pé de cabra", "cells": Backpack.LINE_2, "model": func() -> Node3D: return props.crowbar.duplicate()}
	inv.points["crowbar"] = {"kind": "mark", "at": props.crowbar.global_position, "node": props.crowbar, "radius": 0.6, "item": "crowbar", "needs": {"night": true},
		"text": "Um pé de cabra, com o cabo enrolado em pano."}
	# A folha só sai de debaixo da terra quando abrem o caixão.
	inv.points["pact"] = {"kind": "paper", "at": Vector3(0, -900, 0), "radius": 0.45, "evidence": "pact"}


func _spot(at: Vector3, radius: float) -> Dictionary:
	return {"at": at, "radius": radius, "hint": ""}


func _neutral(id: String, at: Vector3, radius := 0.4) -> void:
	inv.points[id] = {"kind": "mark", "at": at, "radius": radius, "text": Texts.NEUTRAL[id][1]}


func _declare_village() -> void:
	var residents := {}
	for who: String in Texts.RESIDENTS:
		var person: Dictionary = Texts.RESIDENTS[who].duplicate(true)
		person["node"] = village.people[who]
		residents[who] = person
	inv.talk.residents = residents
	inv.points["postcard"] = _paper(village.at("venda", 3.35, 1.62, -3.84), "postcard", true, village.places.venda.pose.basis)
	inv.points["sale_ad"] = _paper(village.at("venda", 3.85, 1.55, -3.84), "sale_ad", true, village.places.venda.pose.basis)
	inv.points["salt_sack"] = {"kind": "mark", "at": village.at("norberto", 3.3, 0.3, 1.9), "radius": 0.5, "evidence": "salt_sack", "text": "Sal grosso, meio vazio."}
	_neutral("plate", village.at("oficina", 3.6, 1.0, -3.4))
	_neutral("baptism", village.at("capela", -2.6, 1.05, -5.6))
	var stone: Vector3 = village.at("capela", 0, 1.05, -2.6)
	var turn: Basis = village.places.capela.pose.basis
	# A cabeça fica à esquerda de quem entra.
	for part: Array in [["lashes", Vector3(-0.72, 0.1, 0), Vector3(0.1, 0.42, 0.34), 11.0], ["palm", Vector3(0.0, 0.08, 0.32), Vector3(0, 0.45, 0.3), -4.0], ["nails", Vector3(0.0, 0.08, -0.32), Vector3(0.1, 0.45, -0.3), -4.0]]:
		inv.points[part[0]] = {"kind": "body_part", "at": stone + turn * (part[1] as Vector3), "look": turn * (part[2] as Vector3), "evidence": part[0],
			"celsius": part[3], "text": Texts.CATALOG[part[0]].text}
	inv.bodies = {"buyer": {"at": stone + Vector3.UP * 0.1, "radius": 0.8, "parts": ["lashes", "palm", "nails"]}}
	inv.points["scar"] = {"kind": "photo", "at": Vector3.ZERO, "node": village.people.teresa, "offset": Vector3(0, 0.95, 0), "photo": "scar", "radius": 0.4, "needs": {"evidence": "teresa_sale"}}


## Folha na parede ou na mesa. `wall`: a frente olha para +Z da base dada.
func _paper(at: Vector3, evidence: String, wall := false, turn := Basis.IDENTITY) -> Dictionary:
	var sheet := MeshInstance3D.new()
	var page := BoxMesh.new()
	page.size = Vector3(0.21, 0.004, 0.28)
	sheet.mesh = page
	sheet.material_override = Art.skin("paper")
	sheet.position = at
	sheet.basis = turn * (Basis(Vector3.RIGHT, PI * 0.5) if wall else Basis(Vector3.UP, hash(evidence) % 5 * 0.25))
	add_child(sheet)
	return {"kind": "paper", "at": at, "radius": 0.4, "evidence": evidence}


func _declare_road() -> void:
	# Do lado do carona, por fora do vidro.
	inv.points["car_ice"] = {"kind": "mark", "at": map.buyer_car.to_global(Vector3(0.95, 1.15, 0.0)), "radius": 0.8, "evidence": "car_ice", "text": Texts.CATALOG.car_ice.text}
	var lane: Vector2 = Map.FLIGHT[5]
	inv.points["trail"] = {"kind": "mark", "at": map.at(lane.x + 0.8, lane.y + 0.6, 0.02), "radius": 1.1, "evidence": "trail", "text": Texts.CATALOG.trail.text}
	inv.points["key"] = {"kind": "mark", "at": map.key.global_position, "node": map.key, "radius": 0.45, "item": "key", "evidence": "key", "text": Texts.CATALOG.key.text}
	inv.points["key_mark"] = {"kind": "emf", "at": map.key.global_position}
	inv.points["fence"] = {"kind": "noise", "at": map.at(84, 47, 1.2), "radius": 0.5, "strength": 0.9}
	inv.points["agenda"] = {"kind": "paper", "at": map.suitcase.global_position + Vector3(0, 0.12, 0), "radius": 0.6, "evidence": "agenda"}
	inv.points["cross"] = {"kind": "mark", "at": guest.farm_cross(), "radius": 0.7, "evidence": "cross", "text": Texts.CATALOG.cross.text}
	Backpack.extra["key"] = {"name": "Chave de ferro", "model": func() -> Node3D: return map.key.duplicate()}
	var grave: Vector3 = map.global_position + map.grave_at()
	inv.points["grave_mark"] = {"kind": "photo", "at": grave + Vector3(0, 0.6, 0), "radius": 0.6}
	var y := map.lodge_floor()
	var table: Vector3 = map.global_position + Map.LODGE + Vector3(4.4, y + 0.795, 2.8)
	inv.points["punish"] = _paper(table, "punish")


func _declare_house() -> void:
	# Só a porta do covil está abaixo de zero; as outras marcam o frio da casa.
	for id: String in Map.DOORS:
		if id in ["barn", "kitchen_out"]:
			continue
		var entry: Array = Map.DOORS[id]
		var cold := id in lair_doors()
		var point := {"kind": "heat", "at": map.doors[id].at + Vector3.UP * 1.05, "radius": 0.6, "celsius": -9.0 if cold else HOUSE_COLD}
		if cold:
			point["evidence"] = "lair_door"
		inv.points["heat_" + id] = point
	var window: Array = Map.WINDOWS[lair]
	inv.points["lair_frost"] = {"kind": "mark", "at": map.at(window[0] + window[2] * 0.4, window[1], 1.5, Map.UPPER if window[3] else Map.FLOOR), "radius": 1.0,
		"evidence": "lair_frost", "text": Texts.CATALOG.lair_frost.text, "reach": 14.0}
	inv.points["armchair"] = {"kind": "heat", "at": map.at(3, -4.84, 1.12, Map.FLOOR), "radius": 0.6, "celsius": 18.0, "evidence": "armchair"}
	inv.points["ashes"] = {"kind": "heat", "at": map.at(3, -7.3, 0.4, Map.FLOOR), "radius": 0.5, "celsius": 4.0}
	inv.points["swept"] = {"kind": "mark", "at": map.at(6.7, 0.9, 0.1, Map.FLOOR), "radius": 0.45, "evidence": "swept", "text": Texts.CATALOG.swept.text}
	inv.points["horseshoe"] = {"kind": "mark", "at": map.at(-6.85, 5.2, 2.32, Map.FLOOR), "radius": 0.35, "evidence": "horseshoe", "text": Texts.CATALOG.horseshoe.text}
	_neutral("clock", map.at(6.3, -7.3, 1.4, Map.FLOOR))
	_neutral("radio", map.at(-5.3, 7.6, 1.0, Map.FLOOR))
	_neutral("sewing", map.at(-0.4, -6.9, 1.1, Map.FLOOR))
	_neutral("rifle", map.at(-2.6, -7.8, 1.7, Map.FLOOR))
	_neutral("grades", map.at(-0.4, 5.0, 0.8, Map.UPPER))
	for tape: Array in [["tape_door", map.at(8.3, 0, 1.0, Map.FLOOR), 2.0], ["tape_hall", map.at(3.5, 0, 1.0, Map.FLOOR), 3.0],
			["tape_kitchen", map.middle("kitchen", 1.0), 3.2], ["tape_fire", map.middle("sala", 1.0), 3.4]]:
		inv.points[tape[0]] = {"kind": "voice", "at": tape[1], "radius": tape[2], "evidence": tape[0], "line": Texts.TAPES[tape[0]]}
	inv.points["tape_lair"] = {"kind": "voice", "at": map.middle(lair, 1.0), "radius": 3.4, "evidence": "tape_lair", "line": Texts.TAPES[lair]}


func lair_doors() -> Array:
	return doors_of(lair)


static func doors_of(room: String) -> Array:
	return {"bedroom": ["bedroom_door"], "office": ["office_hall", "office_sala"], "dining": ["dining_hall", "kitchen_dining"]}[room]


func _declare_porch() -> void:
	var z: float = Map.GRAVES[grave_spot]
	inv.points["silhouettes"] = {"kind": "photo", "at": map.at(15.0, -0.4, 1.6, Map.FLOOR), "radius": 0.6, "photo": "silhouettes"}
	inv.points["scratches"] = {"kind": "mark", "at": map.at(7.1, 0, 1.15, Map.FLOOR), "radius": 0.5, "evidence": "scratches", "text": Texts.CATALOG.scratches.text}
	inv.points["porch_mark"] = {"kind": "emf", "at": map.at(8.6, z, -0.3, Map.FLOOR), "strength": 1.0}
	inv.points["porch_photo"] = {"kind": "photo", "at": map.at(8.6, map.crack(grave_spot), 0.03, Map.FLOOR), "radius": 0.5, "photo": "porch_photo"}
	inv.points["new_boards"] = {"kind": "mark", "at": map.at(9.6, z - 0.55, 0.02, Map.FLOOR), "radius": 0.45, "evidence": "new_boards", "text": Texts.CATALOG.new_boards.text}
	for i in range(3):
		var here := i == grave_spot
		var point := {"kind": "heat", "at": map.at(8.6, Map.GRAVES[i], 0.02, Map.FLOOR), "radius": 0.8, "celsius": -14.0 if here else 1.0}
		if here:
			point["evidence"] = "porch_cold"
		inv.points["heat_porch_%d" % i] = point


## Cadeiras, caneca e banquinho: as marcas do chão dizem onde estavam.
func _declare_kitchen() -> void:
	var y := Map.FLOOR
	inv.puzzle.pieces = {
		"chair_1": _piece(_chair(), "kitchen", Vector2(-5.5, 6.5), 0.0, PI * 0.5, map.at(-2.2, 7.2, 0.0, y), 1.9),
		"chair_2": _piece(_chair(), "kitchen", Vector2(-2.9, 6.5), 0.0, -PI * 0.5, map.at(-6.2, 3.4, 0.0, y), 0.7),
		"mug": _piece(_mug(), "kitchen", Vector2(-3.2, 2.15), 0.5, 0.0, map.at(-6.3, 7.5, 0.9, y), 0.0),
		"stool": _piece(_stool(), "hall", Vector2(6.1, -0.95), 0.0, 0.0, map.at(-2.3, 5.6, 0.0, y), 0.4),
	}
	inv.puzzle.pieces["corpse"] = {"node": props.corpse, "scene": "corpse", "heavy": true, "height": 0.25}
	props.corpse.position = BURIED
	inv.puzzle.pieces.mug["height"] = 0.08
	inv.puzzle.pieces.mug["turn"] = 180.0
	inv.puzzle.pieces.stool["turn"] = 180.0
	inv.points["kitchen"] = {"kind": "mark", "at": map.at(-4.2, 6.5, 0.9, y), "radius": 0.9, "evidence": "kitchen", "needs": {"scene": "kitchen"}, "text": Texts.CATALOG.kitchen.text}
	inv.points["stool"] = {"kind": "mark", "at": map.at(6.1, -1.2, 1.3, y), "radius": 0.9, "evidence": "stool", "needs": {"scene": "hall"}, "text": Texts.CATALOG.stool.text}


func _piece(node: Node3D, scene: String, home: Vector2, lift: float, yaw: float, from: Vector3, turn: float) -> Dictionary:
	add_child(node)
	node.position = from
	node.rotation.y = turn
	return {"node": node, "scene": scene, "home": map.at(home.x, home.y, lift, Map.FLOOR), "yaw": yaw, "reach": 0.6, "turn": 45.0}


func _chair() -> Node3D:
	return Map.worn(_model("painted_wooden_chair_01", 0.95)) as Node3D


func _stool() -> Node3D:
	return Map.Dressing.aged(_model("vila/wooden_stool_01", 0.45))


func _model(asset: String, tall: float) -> Node3D:
	var root := Node3D.new()
	root.add_child(Art.prop(asset, tall))
	return root


func _mug() -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.045
	mesh.bottom_radius = 0.042
	mesh.height = 0.095
	body.mesh = mesh
	body.position.y = 0.05
	body.material_override = Art.skin("metal")
	root.add_child(body)
	return root


## Depois que a campanha devolveu o que estava salvo.
func after_link() -> void:
	inv.evidence_found.connect(_on_proof)
	if not multiplayer.is_server():
		_ask_state.rpc_id(1)
		return
	for who: String in Texts.MOODS:
		if not inv.talk.moods.has(who) and inv.found.is_empty():
			inv.talk.moods[who] = Texts.MOODS[who]
	inv.push()


## Quem chega depois pede o que já se sabe.
@rpc("any_peer", "call_remote", "reliable")
func _ask_state() -> void:
	if multiplayer.is_server():
		inv.push()


func leave() -> void:
	local_hunter.equipment_view.hide()
	local_hunter.chest_lamp = false
	local_hunter.burden = false
	for hunter: Hunter in hunters.values():
		hunter.uv_lamp.hide()
		hunter.working = false
	world.car.open_trunk(false)
	inv.puzzle.carried.clear()
	if night != null:
		night.stop()
	morning.leave()
	local_hunter.can_sneak = false
	_reset_house()


## A tabela da mochila é estática: guardar nela algo deste caso trava o jogo ao fechar.
func _exit_tree() -> void:
	super()
	Backpack.extra.erase("key")
	Backpack.extra.erase("crowbar")


# --- o que as provas mudam ---

func _on_proof(id: String, _peer: int) -> void:
	if not multiplayer.is_server():
		return
	var talk := inv.talk
	for who: String in Texts.OPENS:
		if not talk.residents.has(who):
			continue
		for topic: String in Texts.OPENS[who]:
			if id in Texts.OPENS[who][topic]:
				_unlock(who, topic)
	for who: String in Texts.HELP_AFTER:
		if not talk.residents.has(who):
			continue
		for topic: String in Texts.HELP_AFTER[who]:
			if talk.residents[who].topics[topic].get("evidence", "") == id:
				_unlock(who, "help")
	if id in ["olivia_letter", "stool"] and talk.residents.has("teresa") and talk.residents.teresa.topics.has("truth"):
		_unlock("teresa", "truth")
	if id == "key" and inv.taken.has("key"):
		inv.taken["key_mark"] = true
	if id == "porch_photo" and _scare == "eye" and not _scare_done:
		_day_scare()
	inv.push()


func _unlock(who: String, topic: String) -> void:
	var open: Dictionary = inv.talk.unlocked.get(who, {})
	open[topic] = true
	inv.talk.unlocked[who] = open


## Na foto da fresta, em vez do casaco, um olho encostado na madeira.
func _day_scare() -> void:
	_scare_done = true


# --- quadro a quadro ---

func has_overlay() -> bool:
	return _has_overlay()


func _has_overlay() -> bool:
	return hud != null and super()


## O [E] é da investigação, e não do carro.
func wants_key() -> bool:
	return bench != null and (night != null and night.holds_me() or not target().is_empty() or not _hold.is_empty() or _has_overlay())


func _seated() -> bool:
	return world.is_seated(multiplayer.get_unique_id())


func _threat_position() -> Vector3:
	return night.threat() if night != null else Vector3(0, -500, 0)


## Poses e passos são do mundo da B1; aqui só a investigação e a tela.
func _physics_process(delta: float) -> void:
	if bench == null:
		return
	if multiplayer.is_server():
		for id: int in cooldown:
			cooldown[id] = maxf(0.0, cooldown[id] - delta)
	_update_case(delta)
	notice_time = maxf(0.0, notice_time - delta)
	_update_hud()


func _process(delta: float) -> void:
	super(delta)
	if bench == null:
		return
	# O porta-malas vai com o carro.
	var bay := trunk_case as TrunkBay
	var at := trunk_transform()
	if not bay.global_transform.is_equal_approx(at):
		bay.global_transform = at
		inv.trunk_at = at.origin
	var wanted := peer_ids.has(1) and _someone_at_trunk()
	if wanted != _trunk_wanted:
		_trunk_wanted = wanted
		world.car.open_trunk(wanted)
	bay.visible = world.car.trunk_open > 0.05
	_hang_board(bay)
	hud.visible = run.scene == null and not run.menu.visible
	village.careless = inv.found.has("teresa_sale")
	map.eye.visible = _scare == "eye" and not inv.night


## O quadro vai preso por dentro da tampa do Maverick, e sobe com ela.
func _hang_board(bay: TrunkBay) -> void:
	var lid: Node3D = world.car.trunk_lid
	if lid == null:
		return
	var inside := Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN).scaled(Vector3.ONE * LID_FIT)
	bay.board.global_transform = lid.global_transform * Transform3D(inside, Vector3(0, -0.055, 0.48))


## Cada pessoa tem as próprias sílabas; a frase cai no fim, e a pergunta sobe. Uma gravação
## em voice/fazenda/<pessoa>_<número da fala>.ogg toma o lugar delas.
func _murmur(resident: String, line: String) -> void:
	var at: Vector3 = inv.talk.at(resident)
	var spoken := Audio.clip("res://assets/audio/voice/fazenda/%s_%d.ogg" % [resident, absi(line.hash())])
	if spoken != null:
		var voice := Audio.spatial(self, spoken, 0.0, inv.talk.HEARING * 2.0, at, &"Voice")
		voice.finished.connect(voice.queue_free)
		voice.play()
		return
	var words := line.split(" ", false)
	var when := 0.0
	var total := mini(words.size(), 18)
	for i in range(total):
		var fall := 1.06 - 0.14 * i / maxf(1.0, total - 1.0)
		if line.strip_edges().trim_suffix("”").ends_with("?") and i >= total - 2:
			fall += 0.16
		for k in range(clampi(words[i].length() / 4, 1, 3)):
			var clip := Audio.clip("res://assets/audio/fazenda/voz_%s_%d.ogg" % [resident, 1 + absi(hash(words[i]) + k * 5) % 6])
			if clip != null:
				_syllable(clip, at, fall * (1.0 + 0.05 * sin(i * 2.3 + k)), when)
			when += 0.135
		when += 0.05
		if words[i].right(1) in [",", ".", ";", ":", "…", "?"]:
			when += 0.28


func _syllable(clip: AudioStream, at: Vector3, pitch: float, wait: float) -> void:
	get_tree().create_timer(wait).timeout.connect(func() -> void:
		if not is_inside_tree():
			return
		var voice := Audio.spatial(self, clip, -5.0, inv.talk.HEARING * 1.6, at, &"Voice")
		voice.pitch_scale = pitch
		voice.finished.connect(voice.queue_free)
		voice.play())


## O assunto que vira prova já aparece como fala; o aviso do dossiê a cobriria.
func _on_found(id: String, peer: int) -> void:
	if inv.catalog[id].tool in ["talk", "recorder"]:
		hud.flag_clue()
		return
	super(id, peer)


func _someone_at_trunk() -> bool:
	if absf(world.car.speed) > 0.5:
		return false
	var behind: Vector3 = trunk_transform().origin + trunk_transform().basis.z * 1.1
	return hunters.keys().any(func(id: int) -> bool:
		return not world.is_seated(id) and (hunters[id] as Node3D).global_position.distance_to(behind) < 2.4)


func _update_case(delta: float) -> void:
	_read_marks(delta)
	if run.campaign.phase == Campaign.Phase.DAY:
		_comment()
	if multiplayer.is_server() and not inv.visited.has("andar") and hunters.values().any(func(hunter: Node3D) -> bool:
			return map.room_at(hunter.global_position) in ["bedroom", "corridor", "girl"]):
		inv.visited["andar"] = true
		inv.push()


# --- a noite ---

func _case_action(id: int, kind: int, slot: int, aim: Vector3) -> void:
	if night != null and kind == ACT_ATTACK:
		night.attack(id, slot, aim)


func _handle_action(id: int, kind: int, slot: int, aim: Vector3) -> void:
	if kind == ACT_RELOAD:
		if night != null and slot == Night.SHOTGUN and slot in loadout.get(id, []):
			night.reload(id)
		return
	super(id, kind, slot, aim)


func drop_hands() -> void:
	_set_aiming(false)
	_select_kit(0)


func _tag() -> String:
	if night != null and bench.mode.is_empty():
		if kit == Night.SALT:
			return "%d punhados" % night.state.ammo[Night.HANDFULS]
		var logs := night.logs(multiplayer.get_unique_id())
		if kit == 0 and logs > 0:
			return "%d achas" % logs if logs > 1 else "1 acha"
	return super()


func _case_prompt() -> String:
	var now := target()
	if now.is_empty():
		return ""
	return "Segure [E]" if _seconds(now) > 0.0 else "[E]"


## Quanto se segura [E] neste gesto.
func _seconds(now: Dictionary) -> float:
	return float(HOLDS.get(now.do, night.need(now.do, now.id) if night != null else 0.0))


func _case_progress() -> float:
	return night.rescue_share() if night != null and _hold.get("do", "") == "rescue" else super()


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


## O ponteiro no fim da escala, ou parado onde devia mexer, também é prova.
func _read_marks(delta: float) -> void:
	var on := ""
	if kit == 1 and local_hunter.captive == &"" and Vector2(local_hunter.velocity.x, local_hunter.velocity.z).length() < 0.4:
		for id: String in EMF_PROOFS:
			var offset: Vector3 = inv.spot(id) - local_hunter.global_position
			if Vector2(offset.x, offset.z).length() < EMF_NEAR and absf(offset.y) < 1.6 and not inv.found.has(EMF_PROOFS[id]):
				on = id
	if on != _emf_on:
		_emf_on = on
		_emf_time = 0.0
	elif not on.is_empty():
		_emf_time += delta
		if _emf_time > EMF_SETTLE:
			_emf_time = 0.0
			_note_mark.rpc_id(1, on)


@rpc("any_peer", "call_local", "reliable")
func _note_mark(id: String) -> void:
	if not multiplayer.is_server() or not EMF_PROOFS.has(id):
		return
	var peer := multiplayer.get_remote_sender_id()
	peer = 1 if peer == 0 else peer
	if hunters.has(peer) and inv.has_item(peer, "emf") and inv.spot(id).distance_to((hunters[peer] as Node3D).global_position) < EMF_NEAR + 2.0:
		inv.discover(EMF_PROOFS[id], peer)


## Frases dos caçadores, uma vez cada, só diante do que se vê.
func _comment() -> void:
	if _seated() or notice_time > 0.0:
		return
	var here := local_hunter.global_position
	if not _said.has("village") and here.distance_to(village.global_position) < 60.0:
		_say("village")
	elif not _said.has("house") and not map.room_at(here).is_empty():
		_say("house")
	else:
		for id: String in ["car_ice", "trail", "armchair", "kitchen", "porch_emf", "grave"]:
			if not _said.has(id) and inv.found.get(id, 0) == multiplayer.get_unique_id():
				_say(id)
				return


func _say(id: String) -> void:
	_said[id] = true
	_show_notice("“%s”" % Texts.ASIDES[id])
	notice_time = 4.5


# --- portas e o que o gelo prende ---

func target() -> Dictionary:
	if _seated() or run.scene != null:
		return {}
	var burdened := inv.puzzle.held(multiplayer.get_unique_id()) == "corpse"
	if night != null and (local_hunter.captive == &"" or local_hunter.captive == &"hidden") and bench.mode.is_empty():
		var thing := night.target(local_hunter.head.global_position, -local_hunter.head.global_basis.z)
		if not thing.is_empty():
			return thing
	if morning.waiting() and local_hunter.global_position.distance_to(village.people.teresa.global_position) < 3.0:
		return {"do": "answer", "id": "teresa"}
	var now := super()
	if not now.is_empty() or burdened:
		return now
	if local_hunter.downed or local_hunter.captive != &"" or not bench.mode.is_empty() or not _talking.is_empty():
		return {}
	var origin := local_hunter.head.global_position
	var direction := -local_hunter.head.global_basis.z
	# A geada na vidraça se vê de longe, do terreiro.
	var far: Dictionary = inv.points.lair_frost
	if not inv.found.has("lair_frost") and not map.indoors(origin) and inv.sees(origin, direction, far.at, far.reach, 0.8):
		return {"do": "far", "id": "lair_frost"}
	var best := ""
	var side := 0.75
	for id: String in map.doors:
		var middle: Vector3 = map.doors[id].at + Vector3.UP * 1.05
		var offset := middle - origin
		var depth := direction.dot(offset)
		var off := (offset - depth * direction).length()
		if depth > 0.0 and offset.length() < LEAF and off < side:
			side = off
			best = id
	if not best.is_empty():
		return {"do": "door", "id": best}
	if night == null and inv.sees(origin, direction, map.frost.grave.global_position, 2.6, 0.8):
		return {"do": "frozen", "id": "grave"}
	return {}


func act(what: String, id: String) -> void:
	if night != null and night.act(what, id):
		return
	match what:
		"answer":
			morning.open_choice()
		"door":
			_ask_door.rpc_id(1, id)
		"frozen":
			_show_notice("O gelo cobre a terra e não cede.")
		"far":
			_ask_far.rpc_id(1, id)
			_show_notice(Texts.CATALOG[id].text)
		_:
			super(what, id)


@rpc("any_peer", "call_local", "reliable")
func _ask_far(id: String) -> void:
	var peer := multiplayer.get_remote_sender_id()
	if multiplayer.is_server() and id == "lair_frost" and (hunters[peer if peer != 0 else 1] as Node3D).global_position.distance_to(inv.points[id].at) < inv.points[id].reach + 2.0:
		inv.discover(id, peer if peer != 0 else 1)


@rpc("any_peer", "call_local", "reliable")
func _ask_door(id: String) -> void:
	if not multiplayer.is_server() or not map.doors.has(id):
		return
	var peer := multiplayer.get_remote_sender_id()
	peer = 1 if peer == 0 else peer
	if (hunters[peer] as Node3D).global_position.distance_to(map.doors[id].at) > LEAF + 1.5:
		return
	if night != null:
		night.use_door(peer, id)
		return
	if run.campaign.phase == Campaign.Phase.DAWN:
		_set_door.rpc(id, not map.doors[id].open)
		return
	if id == "barn":
		_notify(peer, "O gelo solda a porta ao batente. Não cede.")
		return
	if id == "front":
		_notify(peer, "Trancada. Falta a chave, e o gelo segura o resto.")
		return
	_set_door.rpc(id, not map.doors[id].open)


@rpc("authority", "call_local", "reliable")
func _set_door(id: String, open: bool) -> void:
	map.set_door(id, open)
	ItemAudio.play_at(self, "creak", map.doors[id].at + Vector3.UP, -8.0, 14.0)


# --- fita ---

## Ao rebobinar junto da porta, as batidas vêm da madeira de verdade.
func _hear(data: Dictionary) -> void:
	super(data)
	if data.has("resident") or _scare != "knock" or _scare_done or not inv.recorder.heard.has("tape_door") or local_hunter.global_position.distance_to(map.doors.front.at) > 5.0:
		return
	_scare_done = true
	for wait: float in [3.2, 3.62, 4.04, 5.15]:
		get_tree().create_timer(wait).timeout.connect(func() -> void:
			if is_inside_tree():
				_knock_at(map.doors.front.at + Vector3.UP * 1.2))


func _knock_at(at: Vector3) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = Audio.clip("res://assets/audio/ghost/knock.ogg")
	player.volume_db = 6.0
	player.max_distance = 30.0
	player.bus = &"SFX"
	add_child(player)
	player.global_position = at
	player.finished.connect(player.queue_free)
	player.play()


# --- entrada ---

func _input(event: InputEvent) -> void:
	if bench == null or run.scene != null:
		return
	if event.is_action_pressed("journal") and not world.ui.map.visible:
		hud.set_journal_open(not journal_panel.visible)
		_sync_cursor()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		if journal_panel.visible:
			hud.set_journal_open(false)
		elif hud.reader.visible:
			hud.close_document()
		elif field.choosing():
			field.close_list()
		elif not _talking.is_empty():
			inv.request(&"talk", {"do": "end", "resident": _talking})
		elif not bench.mode.is_empty():
			bench.close()
		else:
			# Nada aberto: o menu é o da campanha.
			return
		_sync_cursor()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if bench == null or _seated() or run.scene != null or run.menu.visible or world.ui.map.visible:
		return
	super(event)


func _sync_cursor() -> void:
	if world.ui.map.visible or run.menu != null and run.menu.visible:
		return
	super()
