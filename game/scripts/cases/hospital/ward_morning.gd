## O que a noite deixa: quem se perdeu, as provas no lugar da pessoa, as famílias no galpão, a
## segunda tentativa e o final na porta do hospital. Filho do caso, igual nos dois computadores.
extends Node3D

const Map := preload("res://scripts/cases/hospital/ward_map.gd")
const Texts := preload("res://scripts/cases/hospital/ward_night_texts.gd")
const Builder := preload("res://scripts/world/builder.gd")

## Diante do galpão, quem saiu de barco: [x, z, giro].
const SHED := {"rubens": [892.6, -639.4, -PI * 0.5], "amadeu": [894.6, -636.6, -0.6], "neide": [892.4, -642.6, -PI * 0.5], "lia": [894.2, -640.8, -PI * 0.5], "tino": [893.8, -641.9, -PI * 0.5]}
## Diante da porta, no final.
const PORCH := {"dalva": [980.2, -642.8], "ivone": [977.8, -642.9], "rubens": [976.6, -643.2], "amadeu": [981.4, -643.0], "neide": [981.9, -642.2], "prates": [976.3, -642.0], "lia": [979.4, -643.3], "tino": [978.6, -643.4]}
const PORCH_Y := 41.0

var case: Node3D
var run: Node
var map: Map
var _lines: Array = []
var _wait := 2.0
var _on := false
var _asking := false
var _asked := false
var _answered := false
var _added: Array[Node3D] = []
var _shown: Array[String] = []


func _ready() -> void:
	name = "Morning"
	map = case.map


func dead() -> Array:
	return case.dead()


## A dupla já perdeu este caso uma vez: só Amadeu espera, na passarela.
func again() -> bool:
	return "dalva" in dead() and run.campaign.state.dawn != "lost"


func apply_losses() -> void:
	var gone := dead()
	if gone.is_empty():
		return
	var talk: RefCounted = case.inv.talk
	if again():
		for who: String in map.people:
			if who != "amadeu":
				_remove(who)
		talk.residents.amadeu.greeting = Texts.AMADEU_AGAIN
		_put("amadeu", Vector2(900.5, -624.8), -PI * 0.5)
	else:
		for who: String in gone:
			_remove(who)
		var which := 1 if "prates" in gone else 0
		for who: String in Texts.MORNINGS:
			if talk.residents.has(who) and Texts.MORNINGS[who][which] != "":
				talk.residents[who].greeting = Texts.MORNINGS[who][which]
		for who: String in SHED:
			_put(who, Vector2(SHED[who][0], SHED[who][1]), SHED[who][2])
		# Sem o corredor da ala, Lia não joga.
		if talk.residents.has("lia"):
			talk.residents.lia.topics.erase("play")
	_show_losses(gone)
	if case.multiplayer.is_server():
		_plant(gone)


func _put(who: String, at: Vector2, yaw: float) -> void:
	var person: Node3D = map.people[who]
	if person.get_parent() != map:
		person.reparent(map)
	person.global_position = Vector3(at.x, maxf(Map.World.height_at(at.x, at.y), map.deck_at(at) if at.x > 897.0 else -99.0), at.y)
	person.global_rotation = Vector3(0, yaw, 0)
	for piece: Node in person.find_children("*", "VisualInstance3D", true, false):
		(piece as VisualInstance3D).layers |= 1


func _remove(who: String) -> void:
	(map.people[who] as Node3D).hide()
	var person: Dictionary = case.inv.talk.residents.get(who, {})
	if person.is_empty():
		return
	for list: String in ["topics", "proofs"]:
		for id: String in person[list]:
			var proof: String = person[list][id].get("evidence", "")
			if case.inv.catalog.has(proof) and not case.inv.found.has(proof):
				case.inv.catalog[proof]["optional"] = true
	case.inv.talk.residents.erase(who)


## As estátuas dele, no lugar de quem se perdeu.
func _show_losses(gone: Array) -> void:
	if "ivone" in gone and not "ivone" in _shown:
		_shown.append("ivone")
		_statue("ivone", map.inn(0, Map.COUTO.x - 1.1, 0.0, Map.COUTO.y + 0.15), PI, "couto")
	if "prates" in gone and not "prates" in _shown:
		_shown.append("prates")
		_statue("prates", map.at("power", -4.7, 0.3, 0.7), PI, "lia_count")
	if again() and not "dalva" in _shown:
		_shown.append("dalva")
		for one: Array in [["dalva", "nurse", -2.4, 0.6], ["rubens", "waiting", 0.0, 1.2], ["neide", "old_ward", 0.0, 0.0]]:
			_statue(one[0], map.at(one[1], one[2], 0.0, one[3]), 0.4, "couto")


func _statue(who: String, at: Vector3, yaw: float, pose: String) -> void:
	var entry: Array = Map.PEOPLE[who]
	var figure := map._figure(entry[0], entry[1], pose)
	add_child(figure)
	figure.global_position = at
	figure.global_rotation.y = yaw
	if figure.has_meta(&"rig"):
		figure.get_meta(&"rig").animate(1.0, 0.0)
	map._put_on_layer(figure, Map.LAYERS[maxi(0, map.level_at(at + Vector3.UP * 0.5))])
	_added.append(figure)


func _plant(gone: Array) -> void:
	if "ivone" in gone:
		_add("ivone_hand", {"kind": "mark", "at": map.inn(0, Map.COUTO.x - 1.1, 1.1, Map.COUTO.y + 0.4), "radius": 0.5, "evidence": "ivone_hand", "text": Texts.LOSSES.ivone_hand.text})
	if "prates" in gone:
		_add("confession", {"kind": "paper", "at": map.at("power", -4.0, 1.1, -0.2), "radius": 0.4, "evidence": "confession"})
	case.inv.push()


func _add(id: String, point: Dictionary) -> void:
	if not case.inv.planted.has(id):
		case.inv.plant(id, Texts.LOSSES[id].duplicate(true), point)


# --- o final ---

func _end() -> Dictionary:
	return run.campaign.state.endings.get(case.guest.HOSPITAL, {})


func finale() -> void:
	if _on:
		return
	_on = true
	var end := _end()
	var gone := dead()
	for who: String in PORCH:
		var here: bool = not who in gone and not (who == "dalva" and end.get("dalva", "") == "morta") and (not "dalva" in gone or who == "amadeu")
		var person: Node3D = map.people[who]
		person.visible = here
		if here:
			_put(who, Vector2(PORCH[who][0], PORCH[who][1]), PI if who != "lia" else 0.0)
			person.global_position.y = PORCH_Y
	if not "dalva" in gone:
		_lines = Texts.GIRL.duplicate()
	_lines.append_array(Texts.scene(end))
	_asking = Texts.has_choice(end)


func _physics_process(delta: float) -> void:
	if not _on or run.scene != null or not case.multiplayer.is_server():
		return
	if not case.hunters.values().any(func(hunter: Node3D) -> bool: return hunter.global_position.distance_to(Vector3(979, PORCH_Y, -642)) < 9.0):
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if not _lines.is_empty():
		var line: Array = _lines.pop_front()
		_speak.rpc(line[0], line[1])
		_wait = 2.4 + String(line[1]).length() * 0.06
	elif _asking and not _asked:
		_asked = true
		_ask.rpc()


@rpc("authority", "call_local", "reliable")
func _speak(who: String, line: String) -> void:
	case._show_notice((String(case.Texts.RESIDENTS[who].name) if case.Texts.RESIDENTS.has(who) else "Tino") + ": " + line)
	case.notice_time = 2.4 + line.length() * 0.06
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
	case.field.choose(Texts.QUESTION, Texts.CHOICES, func(fate: String) -> void:
		_choose.rpc_id(1, fate)
		case._sync_cursor())
	case._sync_cursor()


@rpc("any_peer", "call_local", "reliable")
func _choose(fate: String) -> void:
	if not case.multiplayer.is_server() or _answered or not fate in ["deliver", "keep"]:
		return
	_decide.rpc(fate)
	_lines = Texts.reply(fate, not "ivone" in dead())
	_wait = 0.4
	run.campaign.save()


@rpc("authority", "call_local", "reliable")
func _decide(fate: String) -> void:
	_answered = true
	if case.field.choosing():
		case.field.close_list()
		case._sync_cursor()
	(run.campaign.state.endings.get_or_add(case.guest.HOSPITAL, {}) as Dictionary)["fate"] = fate


func leave() -> void:
	for node in _added:
		if is_instance_valid(node):
			node.queue_free()
	_added.clear()
	for who: String in map.people:
		var person: Node3D = map.people[who]
		if person.get_parent() != map.floors[Map.PEOPLE[who][2]]:
			person.reparent(map.floors[Map.PEOPLE[who][2]])
		person.show()
		map.send_home(who)
