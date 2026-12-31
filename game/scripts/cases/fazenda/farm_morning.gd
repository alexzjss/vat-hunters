## O que a noite deixa: quem se perdeu, as provas que ficaram no lugar da pessoa, a
## segunda tentativa e o final na varanda. Filho do caso, igual nos dois computadores.
extends Node3D

const Map := preload("res://scripts/cases/fazenda/farm_map.gd")
const Texts := preload("res://scripts/cases/fazenda/farm_night_texts.gd")
const Campaign := preload("res://scripts/campaign/campaign.gd")
const Art := preload("res://scripts/world/art.gd")
const FACES := {"norberto": ["c1_norberto", 1.72], "olivia": ["c1_olivia", 1.66], "teresa": ["c1_teresa", 1.68]}
const HEAR := 7.0
## Junto do para-brisa, por fora: no vidro da porta a tecla seria a de entrar no carro.
const RADIO_SEAT := Vector3(-1.05, -0.45, -1.35)

var case: Node3D
var run: Node
var map: Map
var village: Node3D
## Final em curso: falas que faltam e a pergunta de Teresa.
var _lines: Array = []
var _wait := 1.5
var _on := false
var _asking := false
var _asked := false
var _answered := false
var _noted := false
var _glad := false
var _homes: Dictionary = {}
var _bodies: Dictionary = {}
var _papers: Array[Node3D] = []
var _voice: Node3D


func _ready() -> void:
	name = "Morning"
	map = case.map
	village = case.village
	for who: String in village.people:
		_homes[who] = (village.people[who] as Node3D).global_transform


func dead() -> Array:
	return run.campaign.fallen(run.campaign.active_case)


## A dupla já perdeu este caso uma vez: só Caio ficou na vila.
func again() -> bool:
	return "teresa" in dead() and run.campaign.state.dawn != "lost"


# --- de dia ---

## Tira de cena quem se perdeu e muda o que os outros dizem. Só dados e cenário; as
## provas novas quem planta é o anfitrião.
func apply_losses() -> void:
	var gone := dead()
	var talk: RefCounted = case.inv.talk
	for who: String in ["norberto", "olivia", "teresa"]:
		if who in gone:
			_remove(who)
	if again():
		_remove("simao")
		_paper(village.at("capela", 1.25, 1.5, 7.08), village.places.capela.pose.basis * Basis(Vector3.RIGHT, PI * 0.5))
		_paper(village.at("norberto", 2.4, 0.8, -2.2))
		_paper(village.at("olivia", -2.6, 0.8, -1.2))
		_cida_by_radio()
		talk.residents.caio.greeting = Texts.CAIO_AGAIN
		_body("teresa", village.at("capela", 2.9, 0.12, -4.6), 0.4, "lie")
		case.inv.bodies["teresa"] = {"at": village.at("capela", 2.9, 0.3, -4.0), "radius": 0.9, "parts": ["teresa_body"]}
	elif not gone.is_empty():
		var which := 1 if "olivia" in gone else 0
		for who: String in Texts.MORNINGS:
			if talk.residents.has(who) and Texts.MORNINGS[who][which] != "":
				talk.residents[who].greeting = Texts.MORNINGS[who][which]
		if "norberto" in gone:
			# Os joelhos colados na madeira: a varanda esconde as pernas.
			_body("norberto", map.at(7.75, 0.25, -0.4, Map.FLOOR), PI * 0.5, "kneel")
			case.inv.bodies["norberto"] = {"at": map.at(7.75, 0.25, 0.7, Map.FLOOR), "radius": 0.7, "parts": ["norberto_hand", "norberto_book"]}
		if "olivia" in gone:
			_body("olivia", village.at("olivia", 1.2, -0.42, 0.3), village.places.olivia.pose.basis.get_euler().y + PI, "sit")
			_table_for_two()
			case.inv.bodies["olivia"] = {"at": village.at("olivia", 1.2, 0.7, 0.4), "radius": 0.7, "parts": ["olivia_chair"]}
			_paper(village.at("olivia", -2.6, 0.8, -1.2))
			talk.residents.teresa.topics["truth"] = Texts.TRUTH_TOPIC.duplicate()
	if case.multiplayer.is_server():
		_plant()


func _remove(who: String) -> void:
	(village.people[who] as Node3D).hide()
	var person: Dictionary = case.inv.talk.residents.get(who, {})
	if person.is_empty():
		return
	# O que só essa pessoa diria deixa de contar para a tarde.
	for list: String in ["topics", "proofs"]:
		for id: String in person[list]:
			var proof: String = person[list][id].get("evidence", "")
			if case.inv.catalog.has(proof) and not case.inv.found.has(proof):
				case.inv.catalog[proof]["optional"] = true
	case.inv.talk.residents.erase(who)
	if who == "teresa":
		case.inv.points.scar = {"kind": "photo", "at": village.at("capela", 2.6, 0.35, -4.0), "photo": "scar", "radius": 0.5}


## Cida responde pelo rádio do Maverick, com as mesmas falas.
func _cida_by_radio() -> void:
	(village.people.cida as Node3D).hide()
	_voice = Node3D.new()
	case.world.car.add_child(_voice)
	_voice.position = RADIO_SEAT
	case.inv.talk.residents.cida["node"] = _voice


func _plant() -> void:
	var inv: Node = case.inv
	var gone := dead()
	var turn: Basis = village.places.olivia.pose.basis
	if again():
		_add("simao_note", {"kind": "paper", "at": village.at("capela", 1.25, 1.5, 7.12), "radius": 0.45, "evidence": "simao_note"})
		_add("norberto_book", {"kind": "paper", "at": village.at("norberto", 2.4, 0.82, -2.2), "radius": 0.45, "evidence": "norberto_book"})
		_add("olivia_letter", {"kind": "paper", "at": village.at("olivia", -2.6, 0.82, -1.2), "radius": 0.45, "evidence": "olivia_letter"})
		_add("teresa_body", {"kind": "body_part", "at": village.at("capela", 2.6, 0.35, -4.0), "look": Vector3(0, 0.6, 0.2), "evidence": "teresa_body",
			"celsius": -6.0, "text": Texts.LOSSES.teresa_body.text})
		return
	if "norberto" in gone:
		_add("norberto_hand", {"kind": "body_part", "at": map.at(7.4, 0.25, 0.75, Map.FLOOR), "look": Vector3(0.65, 0.3, 0.55), "evidence": "norberto_hand",
			"celsius": -9.0, "text": Texts.LOSSES.norberto_hand.text})
		_add("norberto_book", {"kind": "body_part", "at": map.at(7.8, 0.05, 0.55, Map.FLOOR), "look": Vector3(0.6, 0.35, -0.5), "evidence": "norberto_book",
			"text": Texts.LOSSES.norberto_book.text})
	if "olivia" in gone:
		_add("olivia_chair", {"kind": "body_part", "at": village.at("olivia", 1.2, 0.8, 0.4), "look": turn * Vector3(0.2, 0.4, 0.9), "evidence": "olivia_chair",
			"celsius": -11.0, "text": Texts.LOSSES.olivia_chair.text})
		_add("olivia_letter", {"kind": "paper", "at": village.at("olivia", -2.6, 0.82, -1.2), "radius": 0.45, "evidence": "olivia_letter"})
		_add("teresa_truth", {"kind": "heat", "at": Vector3(0, -400, 0), "radius": 0.0, "celsius": 0.0})
		inv.talk.moods["teresa"] = 0
		if inv.found.has("stool") or inv.found.has("olivia_letter"):
			case._unlock("teresa", "truth")
	inv.push()


func _add(id: String, point: Dictionary) -> void:
	if not case.inv.planted.has(id):
		case.inv.plant(id, Texts.LOSSES[id].duplicate(true), point)


func _paper(at: Vector3, turn := Basis.IDENTITY) -> void:
	var sheet := MeshInstance3D.new()
	var page := BoxMesh.new()
	page.size = Vector3(0.21, 0.004, 0.28)
	sheet.mesh = page
	sheet.material_override = Art.skin("paper")
	add_child(sheet)
	sheet.global_transform = Transform3D(turn, at)
	_papers.append(sheet)


func _body(who: String, at: Vector3, yaw: float, pose: String) -> void:
	if _bodies.has(who):
		return
	var figure: Node3D = village._figure(FACES[who][0], FACES[who][1])
	add_child(figure)
	figure.global_position = at
	figure.rotation = Vector3(PI * 0.5 if pose == "lie" else 0.0, yaw, 0)
	if figure.has_meta(&"rig"):
		_freeze(figure.get_meta(&"rig"), pose)
	var rime := StandardMaterial3D.new()
	rime.albedo_color = Color(0.72, 0.82, 0.92, 0.22)
	rime.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	rime.roughness = 0.4
	for part: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		part.material_overlay = rime
	_bodies[who] = figure


## Pose parada, nos ossos do morador: coxa para a frente, joelho para trás.
func _freeze(rig: RefCounted, pose: String) -> void:
	var bend := {"kneel": [0.12, -1.6, 0.35], "sit": [1.5, -1.45, 0.12], "lie": [0.0, 0.0, 0.0]}[pose] as Array
	for limb: String in ["Left", "Right"]:
		rig._turn(limb + "UpLeg", Quaternion(Vector3.RIGHT, bend[0]))
		rig._turn(limb + "Leg", Quaternion(Vector3.RIGHT, bend[1]))
	rig._turn("Spine1", Quaternion(Vector3.RIGHT, -bend[2]))
	rig._turn("Head", Quaternion(Vector3.RIGHT, -0.35 if pose == "kneel" else 0.0))
	if pose == "kneel":
		# A mão que ficou no ar, ainda fechada.
		rig._turn("RightArm", Quaternion(Vector3.RIGHT, 1.75) * rig._arms[1])
	elif pose == "sit":
		for side in range(2):
			rig._turn(["LeftArm", "RightArm"][side], Quaternion(Vector3.RIGHT, 0.5) * rig._arms[side])


## A cadeira virada para a porta e as duas xícaras.
func _table_for_two() -> void:
	var chair := Map.worn(Art.prop("painted_wooden_chair_01", 0.95)) as Node3D
	add_child(chair)
	chair.global_transform = Transform3D(village.places.olivia.pose.basis, village.at("olivia", 1.2, 0.0, 0.3))
	_papers.append(chair)
	for x: float in [-2.35, -2.9]:
		var cup := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.045
		mesh.bottom_radius = 0.035
		mesh.height = 0.08
		cup.mesh = mesh
		cup.material_override = Art.skin("white")
		add_child(cup)
		cup.global_position = village.at("olivia", x, 0.83, -0.95)
		_papers.append(cup)


func show_bodies(on: bool) -> void:
	for who: String in _bodies:
		(_bodies[who] as Node3D).visible = on


# --- o final ---

func finale() -> void:
	if _on:
		return
	_on = true
	var end: Dictionary = run.campaign.state.endings.get(case.world.FARM, {})
	var who := String(end.get("who", ""))
	var lost: Array = end.get("dead", [])
	_lines = Texts.scene(who, lost)
	show_bodies(false)
	var guests := Texts.visitors(who, lost)
	for i in range(guests.size()):
		var person: Node3D = village.people[guests[i]]
		person.show()
		person.global_position = map.at(8.7, -0.55 + 1.1 * i if guests.size() > 1 else 0.0, 0.0, Map.FLOOR)
		# De frente para a porta aberta e para quem sai.
		person.global_rotation.y = PI * 0.5
	_asking = who == "teresa" and "teresa" in guests


func _physics_process(delta: float) -> void:
	if not _on or run.scene != null:
		return
	var here: Vector3 = case.local_hunter.global_position
	if not _glad and _wait > 0.0:
		_glad = true
		case._show_notice("“%s”" % Texts.ASIDES.morning)
	if not _noted and here.distance_to(case.trunk_transform().origin) < 2.6:
		_noted = true
		case._show_notice(Texts.HANDFUL if "norberto" in dead() else Texts.NOTE)
		case.notice_time = 7.0
	if not case.multiplayer.is_server():
		return
	var close: bool = case.hunters.values().any(func(hunter: Node3D) -> bool: return hunter.global_position.distance_to(map.at(8.4, 0, 0, Map.FLOOR)) < HEAR)
	if not close:
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if not _lines.is_empty():
		var line: Array = _lines.pop_front()
		_speak.rpc(line[0], line[1])
		_wait = 2.2 + String(line[1]).length() * 0.06
	elif _asking and not _asked:
		_asked = true
		_ask.rpc()


@rpc("authority", "call_local", "reliable")
func _speak(who: String, line: String) -> void:
	var name_of: String = case.Texts.RESIDENTS[who].name + ": " if not who.is_empty() else ""
	case._show_notice(name_of + line)
	case.notice_time = 2.2 + line.length() * 0.06
	if not who.is_empty() and case.inv.talk.residents.has(who):
		case._murmur(who, line)


@rpc("authority", "call_local", "reliable")
func _ask() -> void:
	_asked = true
	open_choice()


## A pergunta de Teresa segue em aberto?
func waiting() -> bool:
	return _asked and not _answered


func open_choice() -> void:
	if not waiting():
		return
	case.field.choose("O que vocês vão dizer?", Texts.CHOICES, func(told: bool) -> void:
		_choose.rpc_id(1, told)
		case._sync_cursor())
	case._sync_cursor()


@rpc("any_peer", "call_local", "reliable")
func _choose(told: bool) -> void:
	if not case.multiplayer.is_server() or _answered:
		return
	_settled.rpc(told)
	run.campaign.save()


@rpc("authority", "call_local", "reliable")
func _settled(told: bool) -> void:
	_answered = true
	if case.field.choosing():
		case.field.close_list()
		case._sync_cursor()
	(run.campaign.state.endings.get_or_add(case.world.FARM, {}) as Dictionary)["told"] = told
	var said := Texts.reply(told)
	_speak(said[0], said[1])


func leave() -> void:
	if _voice != null:
		_voice.queue_free()
	for who: String in _homes:
		var person: Node3D = village.people[who]
		person.global_transform = _homes[who]
		person.show()
