## O que a noite deixa em Remanso Fundo: quem se perdeu, o que se acha no lugar da pessoa, as falas da
## manhã e o final. Filho do caso, igual nos dois computadores.
extends Node3D

const Map := preload("res://scripts/cases/remanso/fundo_map.gd")
const Texts := preload("res://scripts/cases/remanso/fundo_night_texts.gd")
const Ground := preload("res://scripts/cases/remanso/ride_ground.gd")
const Builder := preload("res://scripts/world/builder.gd")

var case: Node3D
var run: Node
var map: Map
var _lines: Array = []
var _wait := 1.5
var _on := false
var _empty_curve := false
var _heard := false
var _added: Array[Node3D] = []


func _ready() -> void:
	name = "Morning"
	map = case.map


func apply_losses(day: bool) -> void:
	var gone: Array = case.dead()
	var talk: RefCounted = case.inv.talk
	for who: String in ["queiroz", "marina"]:
		if who in gone:
			_remove(who)
	if gone.is_empty():
		return
	var which := 1 if "marina" in gone else 0
	for who: String in Texts.MORNINGS:
		if talk.residents.has(who) and Texts.MORNINGS[who][which] != "":
			talk.residents[who].greeting = Texts.MORNINGS[who][which]
	if not case.multiplayer.is_server() or not day:
		return
	if "queiroz" in gone and not case.inv.found.has("complaint"):
		# No bolso dele, dobrada há vinte anos.
		_plant("complaint", map.at("station", -0.2, 0.84, -0.9))
	if "marina" in gone and not case.inv.found.has("names"):
		_plant("register", map.at("school", -1.0, 0.84, -1.1))
		case.inv.discover("names", 1)
	if not _heard:
		_heard = true
		var line: Array = ["Zefa", Texts.CALLED] if "marina" in gone else ["Marina", Texts.DRIVER_CAR]
		run.campaign.tell_node(run, &"_say", line)
		run._say(line[0], line[1])


func _remove(who: String) -> void:
	(map.people[who] as Node3D).hide()
	for id: String in case.inv.points:
		if case.inv.points[id].get("node") == map.people[who]:
			case.inv.points[id].erase("node")
			case.inv.points[id]["at"] = Vector3(0, -900, 0)
	var person: Dictionary = case.inv.talk.residents.get(who, {})
	for list: String in ["topics", "proofs"]:
		for id: String in person.get(list, {}):
			var proof: String = person[list][id].get("evidence", "")
			if case.inv.catalog.has(proof) and not case.inv.found.has(proof):
				case.inv.catalog[proof]["optional"] = true
	case.inv.talk.residents.erase(who)


func _plant(id: String, at: Vector3) -> void:
	if not case.inv.points.has(id):
		case.inv.points[id] = {"kind": "paper", "at": at, "radius": 0.4, "evidence": id}
		case._box(at, Vector3(0.2, 0.006, 0.28), "paper", 0.3)


# --- o final ---

func finale() -> void:
	if _on:
		return
	_on = true
	var end: Dictionary = run.campaign.state.endings.get(case.guest.REMANSO, {})
	_lines = Texts.scene(end)
	var spots := {"marina": Vector2(-70.2, 55.6), "zefa": Vector2(-72.4, 55.4), "sales": Vector2(6.2, 20.2), "genesio": Vector2(9.6, 20.4), "queiroz": Vector2(10.8, 20.0), "odete": Vector2(-4.8, 23.6)}
	for who: String in map.people:
		var person: Node3D = map.people[who]
		if who in end.get("dead", []):
			person.hide()
			continue
		if who in ["marina", "zefa"] and end.get("who", "") != "helena":
			continue
		person.show()
		person.global_position = map.spot(spots[who])
		person.rotation.y = PI if who in ["marina", "zefa"] else 0.0
	if end.get("fate", "") == "held":
		# O busto coberto, e pegadas que saem da mata e terminam no meio da pista.
		var b := Builder.new(self, Transform3D(Basis.IDENTITY, map.spot(Map.BUST, 1.7)))
		b.box(Vector3(0.66, 0.9, 0.5), Vector3.ZERO, "cloth", false, Vector3(0, 0.1, 0.03))
		_added.append(b.finish())
		var pose := Ground.pose(Ground.mark(Ground.CURVE))
		for i in range(12):
			var p := pose * Vector3(-7.0 + i * 0.6, 0, 0.1 if i % 2 == 0 else -0.1)
			p.y = maxf(pose.origin.y, map.World.height_at(p.x, p.z)) + 0.04
			case._box(p, Vector3(0.24, 0.008, 0.09), "glass", pose.basis.get_euler().y)


func _stand() -> Vector3:
	return map.spot(Map.STONES[0]) if run.campaign.state.endings.get(case.guest.REMANSO, {}).get("who", "") == "helena" else map.spot(Map.BUST)


func _physics_process(delta: float) -> void:
	if not _on or run.scene != null:
		return
	if not _empty_curve and case.local_hunter.global_position.distance_to(map.lady_at()) < 16.0:
		_empty_curve = true
		case._show_notice("“%s”" % Texts.NOBODY)
	if not case.multiplayer.is_server() or _lines.is_empty():
		return
	if not case.hunters.values().any(func(hunter: Node3D) -> bool: return hunter.global_position.distance_to(_stand()) < 12.0):
		return
	_wait -= delta
	if _wait <= 0.0:
		var line: Array = _lines.pop_front()
		_speak.rpc(line[0], line[1])
		_wait = 2.6 + String(line[1]).length() * 0.06


@rpc("authority", "call_local", "reliable")
func _speak(who: String, line: String) -> void:
	case._show_notice("%s: “%s”" % [case.Texts.RESIDENTS[who].name, line])
	case.notice_time = 2.4 + line.length() * 0.06
	if case.inv.talk.residents.has(who):
		case._murmur(who, line)


func leave() -> void:
	for node in _added:
		if is_instance_valid(node):
			node.queue_free()
	_added.clear()
	map.send_home()
