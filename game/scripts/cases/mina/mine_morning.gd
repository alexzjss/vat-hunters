## O que a noite deixa: quem se perdeu, as provas no lugar da pessoa, a segunda tentativa e o
## final no acampamento. Filho do caso, igual nos dois computadores.
extends Node3D

const Map := preload("res://scripts/cases/mina/mine_map.gd")
const Texts := preload("res://scripts/cases/mina/mine_night_texts.gd")
const Campaign := preload("res://scripts/campaign/campaign.gd")
const ItemFx := preload("res://scripts/item_fx.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Dressing := preload("res://scripts/cases/mina/mine_dressing.gd")

var case: Node3D
var run: Node
var map: Map
var _lines: Array = []
var _wait := 1.5
var _on := false
var _asking := false
var _asked := false
var _answered := false
var _glad := false
var _added: Array[Node3D] = []


func _ready() -> void:
	name = "Morning"
	map = case.map


func dead() -> Array:
	return run.campaign.fallen(run.campaign.active_case)


## A dupla já perdeu este caso uma vez: só Beto ficou.
func again() -> bool:
	return "acampamento" in dead() and run.campaign.state.dawn != "lost"


func apply_losses() -> void:
	var gone := dead()
	var talk: RefCounted = case.inv.talk
	if again():
		for who: String in ["davi", "zulmira", "baltazar", "inacio"]:
			_remove(who)
		talk.residents.beto.greeting = Texts.BETO_AGAIN
		var beto: Node3D = map.people.beto
		beto.global_position = map.spot(-5.0, 30.5)
		beto.global_rotation.y = PI
		_mark_fire(map.spot(-6.6, 29.0))
	else:
		if "baltazar" in gone:
			_remove("baltazar")
		if "inacio" in gone:
			_remove("inacio")
			_remove("davi")
		elif String(run.campaign.fact("davi", "")) == "isca":
			_remove("davi")
		if not gone.is_empty():
			var which := 1 if "inacio" in gone else 0
			for who: String in Texts.MORNINGS:
				if talk.residents.has(who) and Texts.MORNINGS[who][which] != "":
					talk.residents[who].greeting = Texts.MORNINGS[who][which]
	_show_losses(gone)
	if case.multiplayer.is_server():
		_plant(gone)


## O que ficou no lugar de quem se perdeu, igual nos dois computadores.
func _show_losses(gone: Array) -> void:
	if ("baltazar" in gone or again()) and not _shown.has("baltazar"):
		_shown.append("baltazar")
		var room := _piece(map.at("chefe", 0, 0, 0))
		room.box(Vector3(0.24, 0.03, 0.32), Vector3(-2.8, 0.65, -0.9), "paper", false, Vector3(0, 0.4, 0))
		room.box(Vector3(0.02, 0.09, 0.03), Vector3(-3.84, 1.5, 0.4), "chrome", false)
		room.box(Vector3(0.01, 0.08, 0.05), Vector3(-3.84, 1.41, 0.4), "paper", false)
		room.finish()
	if ("inacio" in gone or again()) and not _shown.has("inacio"):
		_shown.append("inacio")
		var ward := _piece(map.at("enfermaria", 0, 0, 0))
		for i in range(4):
			Dressing.tube(ward, 0.018, 0.32, Vector3(0.1 + i * 0.13, 0.32 - (i % 2) * 0.05, -2.95), "cloth", false, Vector3(0, i * 0.8, PI * 0.5))
		ward.finish()
		var from := map.at("enfermaria", 0.0, 0.0, -4.6)
		for i in range(9):
			var at := map.at("enfermaria", 0.17 if i % 2 == 0 else -0.17, 0.0, -4.6 - i * 0.7)
			at.y = map.World.height_at(at.x, at.z) + 0.03
			# Bota até a metade; dali em diante, um pé descalço e comprido.
			var mark := MeshInstance3D.new()
			var shape := PlaneMesh.new()
			shape.size = Vector2(0.13, 0.3) if i < 5 else Vector2(0.15, 0.46)
			mark.mesh = shape
			mark.material_override = _print_skin()
			add_child(mark)
			mark.global_position = at
			mark.global_rotation.y = atan2(at.x - from.x, at.z - from.z) if i > 0 else 0.0
			_added.append(mark)


var _shown: Array[String] = []


func _piece(at: Vector3) -> Builder:
	var root := Node3D.new()
	add_child(root)
	root.global_position = at
	_added.append(root)
	return Builder.new(root)


func _print_skin() -> StandardMaterial3D:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.2, 0.22, 0.27, 0.75)
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return skin


func _remove(who: String) -> void:
	(map.people[who] as Node3D).hide()
	for id: String in case.inv.points:
		if case.inv.points[id].get("node") == map.people[who]:
			# Quem não está não se mede.
			case.inv.points[id].erase("node")
			case.inv.points[id]["at"] = Vector3(0, -900, 0)
	var person: Dictionary = case.inv.talk.residents.get(who, {})
	if person.is_empty():
		return
	for list: String in ["topics", "proofs"]:
		for id: String in person[list]:
			var proof: String = person[list][id].get("evidence", "")
			if case.inv.catalog.has(proof) and not case.inv.found.has(proof):
				case.inv.catalog[proof]["optional"] = true
	if who == "davi" and not case.inv.found.has("davi_cold"):
		case.inv.catalog.davi_cold["optional"] = true
	case.inv.talk.residents.erase(who)


func _plant(gone: Array) -> void:
	if "baltazar" in gone or again():
		_add("fifth_day", {"kind": "paper", "at": map.at("chefe", -2.8, 0.66, -0.9), "radius": 0.45, "evidence": "fifth_day"})
		_add("paiol_key", {"kind": "mark", "at": map.at("chefe", -3.8, 1.5, 0.4), "radius": 0.5, "evidence": "paiol_key", "text": Texts.LOSSES.paiol_key.text})
	if "inacio" in gone or again():
		_add("gnawed_rope", {"kind": "mark", "at": map.at("enfermaria", 0.3, 0.3, -2.9), "radius": 0.6, "evidence": "gnawed_rope", "text": Texts.LOSSES.gnawed_rope.text})
		_add("changed_trail", {"kind": "mark", "at": map.at("enfermaria", 0.0, 0.0, -6.5), "radius": 0.9, "evidence": "changed_trail", "text": Texts.LOSSES.changed_trail.text})
	case.inv.push()


func _add(id: String, point: Dictionary) -> void:
	if not case.inv.planted.has(id):
		case.inv.plant(id, Texts.LOSSES[id].duplicate(true), point)


func _mark_fire(at: Vector3) -> void:
	if _shown.has("fire"):
		return
	_shown.append("fire")
	var root := Node3D.new()
	add_child(root)
	root.global_position = at
	_added.append(root)
	var b := Builder.new(root)
	b.prop("vila/stone_fire_pit", Vector3.ZERO, 0.0, 1.1)
	b.lamp(Vector3(0, 0.6, 0), Color("#ff9a4a"), 2.4, 7.0)
	b.finish()


# --- o final ---

func finale() -> void:
	if _on:
		return
	_on = true
	var end: Dictionary = run.campaign.state.endings.get(case.guest.MINE, {})
	_lines = Texts.scene(end)
	_asking = Texts.has_choice(end)
	var spots := {"zulmira": Vector2(-1.4, 6.8), "davi": Vector2(0.3, 7.2), "baltazar": Vector2(-3.0, 7.4), "beto": Vector2(-4.4, 7.0)}
	for who: String in spots:
		var person: Node3D = map.people[who]
		person.global_position = map.at("refeitorio", spots[who].x, 0.0, spots[who].y)
		person.global_position.y = map.World.height_at(person.global_position.x, person.global_position.z)
		person.global_rotation.y = PI
	for who: String in dead():
		if map.people.has(who):
			(map.people[who] as Node3D).hide()
	if end.get("davi", "") in ["isca", "mudado", "morto"] or "inacio" in dead():
		(map.people.davi as Node3D).hide()
	# Um tambor aceso diante da porta: ninguém quis mais ficar no escuro.
	var drum := map.at("refeitorio", -0.9, 0.0, 8.3)
	drum.y = map.World.height_at(drum.x, drum.z)
	var fire := _piece(drum)
	fire.prop("barrel_stove", Vector3.ZERO, 0.0, 0.95, Vector3(0.6, 0.95, 0.6))
	fire.lamp(Vector3(0, 1.35, 0), Color("#ff9a4a"), 3.2, 7.5)
	ItemFx.ritual_fire(fire.root, drum + Vector3.UP * 0.85, Vector2(0.18, 0.18))
	# Nora no Maverick, ou só o casaco vermelho.
	var car: Node3D = case.world.car
	if end.get("nora", "") != "morta":
		var nora := map._figure("nora_fim", 1.62)
		car.add_child(nora)
		if nora.has_meta(&"rig"):
			nora.get_meta(&"rig").seat = 1.45
			nora.get_meta(&"rig").knee = 1.35
			nora.get_meta(&"rig").animate(1.0, 0.0)
		# O cobertor da turma, no colo.
		var lap := Builder.new(nora)
		Dressing.tarp(lap, Vector3(-0.3, 0.98, -0.1), Vector3(0.3, 0.98, -0.1), Vector3(0.34, 0.86, -0.62), Vector3(-0.34, 0.87, -0.62), -0.05, "m_blanket_gray", 77)
		lap.finish()
		nora.position = Vector3(0.36, -0.3, 0.75)
		_added.append(nora)
	else:
		var coat := Node3D.new()
		car.add_child(coat)
		var b := Builder.new(coat)
		b.box(Vector3(0.5, 0.12, 0.4), Vector3(0.36, 0.35, 0.75), "paint_red", false)
		b.finish()
		_added.append(coat)


func _physics_process(delta: float) -> void:
	if not _on or run.scene != null:
		return
	var here: Vector3 = case.local_hunter.global_position
	if not _glad:
		_glad = true
		case._show_notice("“%s”" % Texts.ASIDES.morning)
	if not case.multiplayer.is_server():
		return
	var stand := map.at("refeitorio", -1.0, 0.0, 9.0)
	if not case.hunters.values().any(func(hunter: Node3D) -> bool: return hunter.global_position.distance_to(stand) < 9.0) and here.distance_to(stand) > 9.0:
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
	var shown: String = "Nora: " if who == "nora" else (case.Texts.RESIDENTS[who].name + ": " if not who.is_empty() else "")
	case._show_notice(shown + line)
	case.notice_time = 2.2 + line.length() * 0.06
	if case.inv.talk.residents.has(who):
		case._murmur(who, line)


@rpc("authority", "call_local", "reliable")
func _ask() -> void:
	_asked = true
	open_choice()


func waiting() -> bool:
	return _asked and not _answered


func open_choice() -> void:
	if not waiting():
		return
	case.field.choose("O que fazer com Davi?", Texts.CHOICES, func(fate: String) -> void:
		_choose.rpc_id(1, fate)
		case._sync_cursor())
	case._sync_cursor()


@rpc("any_peer", "call_local", "reliable")
func _choose(fate: String) -> void:
	if not case.multiplayer.is_server() or _answered or not fate in ["deliver", "away"]:
		return
	_decide.rpc(fate)
	run.campaign.save()


@rpc("authority", "call_local", "reliable")
func _decide(fate: String) -> void:
	_answered = true
	if case.field.choosing():
		case.field.close_list()
		case._sync_cursor()
	(run.campaign.state.endings.get_or_add(case.guest.MINE, {}) as Dictionary)["fate"] = fate
	var said := Texts.reply(fate)
	_speak(said[0], said[1])


func leave() -> void:
	for node in _added:
		if is_instance_valid(node):
			node.queue_free()
	_added.clear()
	for who: String in map.people:
		(map.people[who] as Node3D).show()
		map.send_home(who)
