## O que a noite deixa em Porto Amaro: quem se perdeu, as provas no lugar da pessoa, a cidade de
## retratos da segunda tentativa e o final na lanchonete. Filho do caso, igual nos dois.
extends Node3D

const Map := preload("res://scripts/cases/porto/port_map.gd")
const Folk := preload("res://scripts/cases/porto/port_folk.gd")
const Texts := preload("res://scripts/cases/porto/port_night_texts.gd")
const Builder := preload("res://scripts/world/builder.gd")

## Retratos nas janelas, na volta: [morador, prédio, lado].
const STANDING := [["lurdes", "lanchonete", -1.0], ["moraes", "delegacia", 1.0], ["vilma", "farmacia", -1.0], ["celso", "cinema", 1.0], ["graca", "icehouse", 1.0],
	["evaristo", "galpao", 1.0], ["irene", "jonas", -1.0], ["rosalia", "lanchonete", 1.0], ["otavio", "farmacia", 1.0], ["zeca", "delegacia", -1.0], ["donato", "galpao", -1.0]]
## O carro velho em que Nico dorme, no começo do cais.
const WRECK := Vector2(98.0, 4.0)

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
		nico.global_position = map.spot(WRECK.x - 1.7, WRECK.y + 0.4)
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


## Gente parada atrás das vidraças, entre as cortinas; de perto, papel em tamanho real.
func _portraits() -> void:
	if "portraits" in _shown:
		return
	_shown.append("portraits")
	for entry: Array in STANDING:
		var board := MeshInstance3D.new()
		var quad := QuadMesh.new()
		# Do tamanho de uma pessoa de verdade, da cintura para cima.
		quad.size = Vector2(0.94, 1.2)
		board.mesh = quad
		var file := "res://assets/textures/porto/retrato_%s.jpg" % entry[0]
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = Map.portrait(entry[0] if ResourceLoader.exists(file) or FileAccess.file_exists(file) else "jonas")
		paint.albedo_color = Color(1.5, 1.42, 1.25)
		paint.uv1_scale = Vector3(0.9, 0.9, 1)
		paint.uv1_offset = Vector3(0.05, 0.06, 0)
		paint.roughness = 0.8
		board.material_override = paint
		add_child(board)
		var size: Vector3 = Map.BUILDINGS[entry[1]][3]
		board.global_position = map.at(entry[1], entry[2] * size.x * 0.3, 1.5, size.z * 0.5 - 0.26)
		board.global_rotation.y = map.turn(entry[1])
		_added.append(board)
	var root := Node3D.new()
	add_child(root)
	root.global_position = map.spot(WRECK.x, WRECK.y)
	root.global_rotation.y = 0.3
	_added.append(root)
	var b := Builder.new(root)
	b.box(Vector3(1.7, 0.55, 4.3), Vector3(0, 0.62, 0), "rust")
	b.box(Vector3(1.5, 0.55, 1.9), Vector3(0, 1.15, 0.2), "rust", false)
	b.box(Vector3(1.52, 0.4, 1.7), Vector3(0, 1.17, 0.2), "glass", false)
	for x: float in [-0.8, 0.8]:
		for z: float in [-1.4, 1.4]:
			b.tube(0.3, 0.2, Vector3(x, 0.3, z), "black", false, Vector3(0, 0, PI * 0.5))
	b.finish()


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
	_homecoming(end)
	if spots.has("evaristo") and map.people.evaristo.visible:
		# O gancho, encostado na parede ao lado dele.
		var hook := _piece(map.at("lanchonete", 0.75, 0.0, 6.4))
		hook.tube(0.02, 1.5, Vector3(0, 0.95, 0), "wood", false, Vector3(0.14, 0, 0))
		hook.tube(0.012, 0.22, Vector3(0, 1.72, 0.1), "metal", false, Vector3(1.0, 0, 0))
		hook.finish()
	# O retrato, já pendurado, com o rosto de quem ninguém conhecia.
	map.frame("end", "portraitist", Transform3D(Basis(Vector3.UP, map.turn("lanchonete")), map.at("lanchonete", 0.4, 1.9, -5.84)), 0.8)


## Em cada porta alguém confere antes de abraçar.
const DOORS := [["otavio", "farmacia", "rosalia"], ["moraes", "delegacia", "vilma"], ["lurdes", "lanchonete", "graca"]]
var _doors: Array = []


func _homecoming(end: Dictionary) -> void:
	for entry: Array in DOORS:
		if not entry[0] in end.get("freed", []) or entry[0] in dead() or entry[2] in dead() or entry[2] in end.get("killed", []):
			continue
		var front: float = Map.BUILDINGS[entry[1]][3].z * 0.5
		var step := 2.9 if entry[1] == "lanchonete" else 0.0
		for i in range(2):
			var person: Node3D = map.people[entry[0] if i == 0 else entry[2]]
			if entry[0] == "lurdes" and i == 0:
				continue
			person.show()
			person.global_position = map.at(entry[1], -0.4 - step, 0.0, front + (2.4 if i == 0 else 1.5))
			person.global_position.y = map.World.height_at(person.global_position.x, person.global_position.z)
			person.basis = Basis(Vector3.UP, map.turn(entry[1]) + (0.0 if i == 0 else PI))
		if entry[0] != "lurdes":
			_doors.append([entry[2], map.at(entry[1], 0.0, 0.0, front + 2.0)])


func _piece(at: Vector3) -> Builder:
	var root := Node3D.new()
	add_child(root)
	at.y = map.World.height_at(at.x, at.z)
	root.global_position = at
	_added.append(root)
	return Builder.new(root)


## Quem passa perto de uma porta ouve a pergunta, uma vez.
func _listen() -> void:
	for entry: Array in _doors.duplicate():
		if case.local_hunter.global_position.distance_to(entry[1]) < 8.0 and case.notice_time <= 0.0:
			_doors.erase(entry)
			_speak(entry[0], Texts.ASK_HOME)


func _stand() -> Vector3:
	return map.at("lanchonete", 0.0, 0.0, 10.0)


func _physics_process(delta: float) -> void:
	if not _on or run.scene != null:
		return
	if not _glad:
		_glad = true
		case._show_notice("“%s”" % Texts.ASIDES.morning)
	_listen()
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
