## O que a noite deixa em Porto Amaro: quem se perdeu, as provas no lugar da pessoa, a cidade de
## retratos da segunda tentativa e o final na lanchonete. Filho do caso, igual nos dois.
extends Node3D

const Map := preload("res://scripts/cases/porto/port_map.gd")
const Folk := preload("res://scripts/cases/porto/port_folk.gd")
const Texts := preload("res://scripts/cases/porto/port_night_texts.gd")
const Builder := preload("res://scripts/world/builder.gd")

## Retratos em pé nas janelas, na volta: [morador, prédio, x, z].
const STANDING := [["lurdes", "lanchonete", -3.9, 4.9], ["moraes", "delegacia", 3.9, 4.4], ["vilma", "farmacia", -3.9, 3.9], ["celso", "cinema", 5.1, 10.9],
	["graca", "icehouse", 5.4, 12.9], ["evaristo", "galpao", 3.6, 6.4], ["irene", "jonas", -3.9, 3.9], ["rosalia", "lanchonete", 3.9, 4.9], ["otavio", "farmacia", 3.9, 3.9],
	["zeca", "delegacia", -3.9, 4.4], ["donato", "galpao", -3.6, 6.4]]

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
var _shown: Array[String] = []
var _added: Array[Node3D] = []


func _ready() -> void:
	name = "Morning"
	map = case.map


func dead() -> Array:
	return case.dead()


## A dupla já perdeu este caso uma vez: só Nico ficou.
func again() -> bool:
	return "cidade" in dead() and run.campaign.state.dawn != "lost"


func apply_losses() -> void:
	var gone := dead()
	var talk: RefCounted = case.inv.talk
	if again():
		for who: String in map.people.keys():
			if who != "nico":
				_remove(who)
		talk.residents.nico.greeting = Texts.NICO_AGAIN
		var nico: Node3D = map.people.nico
		nico.global_position = map.spot(99.0, 8.0, 0.16)
		nico.basis = Basis(Vector3.UP, PI * 0.5)
		_portraits()
	else:
		for who: String in ["otavio", "irene"] + (run.campaign.fact("killed", []) as Array):
			if who in gone or who in run.campaign.fact("killed", []):
				_remove(who)
		if not gone.is_empty():
			var which := 1 if "irene" in gone else 0
			for who: String in Texts.MORNINGS:
				if talk.residents.has(who) and Texts.MORNINGS[who][which] != "":
					talk.residents[who].greeting = Texts.COPY_MORNING if who == case.copy else Texts.MORNINGS[who][which]
	if case.multiplayer.is_server():
		if "otavio" in gone:
			_plant("prescription", map.spot(-52.0, -30.0, 0.05))
		if "irene" in gone:
			_plant("irene_letter", map.at("jonas", 1.4, 0.05, 4.2))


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
	if case.inv.catalog.has(who + "_faces") and not case.inv.found.has(who + "_faces"):
		case.inv.catalog[who + "_faces"]["optional"] = true
	case.inv.talk.residents.erase(who)


func _plant(id: String, at: Vector3) -> void:
	if not case.inv.planted.has(id):
		case.inv.plant(id, Texts.LOSSES[id].duplicate(true), {"kind": "paper", "at": at, "radius": 0.5, "evidence": id})


## Gente parada atrás das vidraças; de perto, papel em tamanho real.
func _portraits() -> void:
	if "portraits" in _shown:
		return
	_shown.append("portraits")
	for entry: Array in STANDING:
		var tall: float = Folk.FACES[entry[0]][1]
		var board := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(tall * 0.46, tall)
		board.mesh = quad
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = Map.portrait(entry[0]) if ResourceLoader.exists("res://assets/textures/porto/retrato_%s.jpg" % entry[0]) or FileAccess.file_exists("res://assets/textures/porto/retrato_%s.jpg" % entry[0]) else Map.portrait("lurdes")
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		paint.roughness = 0.8
		board.material_override = paint
		add_child(board)
		board.global_position = map.at(entry[1], entry[2], tall * 0.5 + 0.03, entry[3])
		board.global_rotation.y = map.turn(entry[1])
		_added.append(board)


# --- o final ---

func finale() -> void:
	if _on:
		return
	_on = true
	var end: Dictionary = run.campaign.state.endings.get(case.guest.PORTO, {})
	_lines = Texts.scene(end)
	_asking = Texts.has_choice(end)
	# Diante da lanchonete, de frente para a rua molhada.
	var spots := {"lurdes": Vector2(-2.6, 8.4), "evaristo": Vector2(0.2, 8.0), "irene": Vector2(1.8, 8.4), "nico": Vector2(-1.2, 8.9), "moraes": Vector2(3.4, 9.0)}
	for who: String in map.people:
		var person: Node3D = map.people[who]
		if who in dead() or who in end.get("killed", []):
			person.hide()
			continue
		person.show()
		if spots.has(who):
			person.global_position = map.at("lanchonete", spots[who].x, 0.0, spots[who].y)
			person.global_position.y = map.World.height_at(person.global_position.x, person.global_position.z)
			person.basis = Basis(Vector3.UP, map.turn("lanchonete") + PI)
	# O retrato, já pendurado, com o rosto de quem ninguém conhecia.
	map.frame("end", "portraitist", Transform3D(Basis(Vector3.UP, map.turn("lanchonete")), map.at("lanchonete", 0.4, 1.9, -5.84)), 0.8)


func _stand() -> Vector3:
	return map.at("lanchonete", 0.0, 0.0, 10.0)


func _physics_process(delta: float) -> void:
	if not _on or run.scene != null:
		return
	if not _glad:
		_glad = true
		case._show_notice("“%s”" % Texts.ASIDES.morning)
	if not case.multiplayer.is_server():
		return
	if not case.hunters.values().any(func(hunter: Node3D) -> bool: return hunter.global_position.distance_to(_stand()) < 9.0):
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
	case._show_notice((case.Texts.RESIDENTS[who].name + ": " if not who.is_empty() else "") + line)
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
	case.field.choose(Texts.QUESTION, Texts.CHOICES, func(fate: String) -> void:
		_choose.rpc_id(1, fate)
		case._sync_cursor())
	case._sync_cursor()


@rpc("any_peer", "call_local", "reliable")
func _choose(fate: String) -> void:
	if not case.multiplayer.is_server() or _answered or not fate in ["truth", "lie"]:
		return
	_decide.rpc(fate)
	run.campaign.save()


@rpc("authority", "call_local", "reliable")
func _decide(fate: String) -> void:
	_answered = true
	_asking = false
	if case.field.choosing():
		case.field.close_list()
		case._sync_cursor()
	(run.campaign.state.endings.get_or_add(case.guest.PORTO, {}) as Dictionary)["fate"] = fate
	_lines = Texts.reply(fate)
	_wait = 0.4


func leave() -> void:
	for node in _added:
		if is_instance_valid(node):
			node.queue_free()
	_added.clear()
	for who: String in map.people:
		(map.people[who] as Node3D).show()
		map.send_home(who)
