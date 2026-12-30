## Conversa com moradores: assuntos que crescem com os achados, prova que
## derruba mentira e três humores. O jogo nunca diz que alguém mentiu.
##
## resident: {name, at ou node, greeting, closed (fala de quem se fechou),
##   refusal (fala para prova errada),
##   topics: {id: {name, line, wary?, evidence?, needs?: prova, locked?}},
##   proofs: {prova: {line, unlock?: assunto, evidence?}}}
extends RefCounted

enum Mood { OPEN, WARY, CLOSED }

const REACH := 3.2
const HEARING := 8.0

var key := "talk"
var case: Node
var residents: Dictionary = {}
var moods: Dictionary = {}
## Quem conduz: morador -> caçador. O parceiro perto só ouve e mostra prova.
var speaking: Dictionary = {}
var unlocked: Dictionary = {}
var lines: Dictionary = {}
## Provas que a dupla tinha quando a pessoa se fechou.
var closed_with: Dictionary = {}


func at(resident: String) -> Vector3:
	var node: Node3D = residents[resident].get("node")
	return (node.global_position if node != null else residents[resident].at) + Vector3.UP * 1.45


func aimed(origin: Vector3, direction: Vector3) -> String:
	for resident: String in residents:
		if case.sees(origin, direction, at(resident), REACH, 0.55):
			return resident
	return ""


func mood(resident: String) -> int:
	if moods.get(resident, Mood.OPEN) == Mood.CLOSED and case.found.size() > closed_with.get(resident, 0):
		return Mood.WARY
	return moods.get(resident, Mood.OPEN)


## Entrar sem pedir, apontar arma, acusar à toa.
func offend(resident: String) -> void:
	var next := mini(mood(resident) + 1, Mood.CLOSED)
	moods[resident] = next
	if next == Mood.CLOSED:
		closed_with[resident] = case.found.size()


func topics(resident: String) -> Array:
	var list := []
	var all: Dictionary = residents[resident].topics
	for topic: String in all:
		if all[topic].has("needs") and not case.found.has(all[topic].needs):
			continue
		if all[topic].get("locked", false) and not unlocked.get(resident, {}).has(topic):
			continue
		list.append(topic)
	return list


## Conversa em que `peer` está ou que pode ouvir de perto; "" se nenhuma.
func of(peer: int) -> String:
	for resident: String in speaking:
		if speaking[resident] == peer or _hears(peer, resident):
			return resident
	return ""


func _hears(peer: int, resident: String) -> bool:
	return case.eye(peer).distance_to(at(resident)) < HEARING


func handle(peer: int, data: Dictionary) -> void:
	var resident := String(data.get("resident", ""))
	if not residents.has(resident):
		return
	var person: Dictionary = residents[resident]
	match String(data.get("do", "")):
		"start":
			if speaking.has(resident) or case.eye(peer).distance_to(at(resident)) > REACH + 0.8:
				return
			speaking[resident] = peer
			_say(resident, person.closed if mood(resident) == Mood.CLOSED else person.greeting)
		"end":
			if speaking.get(resident, 0) == peer:
				speaking.erase(resident)
		"ask":
			var topic := String(data.get("topic", ""))
			if speaking.get(resident, 0) != peer or not topic in topics(resident):
				return
			var entry: Dictionary = person.topics[topic]
			if mood(resident) == Mood.CLOSED:
				_say(resident, person.closed)
			elif mood(resident) == Mood.WARY and entry.has("wary"):
				_say(resident, entry.wary)
			else:
				_say(resident, entry.line)
				if entry.has("evidence"):
					case.discover(entry.evidence, peer)
		"show":
			var proof := String(data.get("evidence", ""))
			if not speaking.has(resident) or not _hears(peer, resident) or not case.found.has(proof):
				return
			_show(peer, resident, proof)
		_:
			return
	case.push()


func _show(peer: int, resident: String, proof: String) -> void:
	var person: Dictionary = residents[resident]
	if mood(resident) == Mood.CLOSED:
		_say(resident, person.closed)
		return
	if not person.proofs.has(proof):
		_say(resident, person.refusal)
		offend(resident)
		return
	var answer: Dictionary = person.proofs[proof]
	moods[resident] = Mood.OPEN
	if answer.has("unlock"):
		var open: Dictionary = unlocked.get(resident, {})
		open[answer.unlock] = true
		unlocked[resident] = open
	_say(resident, answer.line)
	if answer.has("evidence"):
		case.discover(answer.evidence, peer)


func _say(resident: String, line: String) -> void:
	lines[resident] = line
	case.cast(&"speech", {"resident": resident, "line": line})


func save() -> Dictionary:
	return {"moods": moods.duplicate(), "speaking": speaking.duplicate(), "unlocked": unlocked.duplicate(true),
		"lines": lines.duplicate(), "closed": closed_with.duplicate()}


func restore(state: Dictionary) -> void:
	moods = state.get("moods", {}).duplicate()
	speaking = state.get("speaking", {}).duplicate()
	unlocked = state.get("unlocked", {}).duplicate(true)
	lines = state.get("lines", {}).duplicate()
	closed_with = state.get("closed", {}).duplicate()
