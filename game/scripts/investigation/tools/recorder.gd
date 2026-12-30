## Gravador: 15 s de fita na mão ou largado, depois rebobina e toca. Lê pontos
## "voice" {at, radius, evidence, line}. Passos por perto sujam a fita; ouvir de
## novo completa o que o ruído não comeu.
extends RefCounted

const SECONDS := 15.0
const NOISE_REACH := 7.0
const HISS := "“…”"

var key := "recorder"
var case: Node
var left := 0.0
## Quem segura; 0 quando está largado em `at`.
var holder := 0
var at := Vector3.ZERO
var noise := 0.0
## Fita pronta: ponto captado ("" só chiado), ruído de 0 a 1 e quantas vezes tocou.
var tape: Dictionary = {}
## Prova -> transcrição como a dupla a ouviu.
var heard: Dictionary = {}
var _last: Dictionary = {}


## Largado e gravando, ninguém tira do lugar.
func is_running(item: String) -> bool:
	return item == "recorder" and left > 0.0 and holder == 0


## Largar o aparelho gravando deixa a fita correr no chão.
func left_behind(peer: int, spot: Vector3) -> void:
	if left > 0.0 and holder == peer:
		holder = 0
		at = spot


func use(peer: int, mode: String) -> void:
	if left > 0.0:
		return
	match mode:
		"play":
			_play(peer)
		"record":
			left = SECONDS
			noise = 0.0
			tape = {}
			holder = peer
			at = case.hunters[peer].position
			case.push()
			case.cast(&"tape", {"on": true, "at": at})


func tick(delta: float) -> void:
	if left <= 0.0:
		return
	if holder != 0:
		at = case.hunters[holder].position
	for peer: int in case.hunters:
		var here: Vector3 = case.hunters[peer].position
		var moved: float = here.distance_to(_last.get(peer, here))
		_last[peer] = here
		if moved > 0.4 * delta and here.distance_to(at) < NOISE_REACH:
			noise += delta / SECONDS
	left = maxf(0.0, left - delta)
	if left == 0.0:
		tape = {"point": _voice_at(at), "noise": clampf(noise, 0.0, 1.0), "plays": 0}
		case.push()
		case.cast(&"tape", {"on": false, "at": at})


func _voice_at(spot: Vector3) -> String:
	var best := ""
	var nearest := INF
	for id: String in case.points:
		var point: Dictionary = case.points[id]
		if point.kind != "voice" or not case.enabled(id):
			continue
		var distance := spot.distance_to(case.spot(id))
		if distance < point.get("radius", 4.0) and distance < nearest:
			nearest = distance
			best = id
	return best


func _play(peer: int) -> void:
	if tape.is_empty():
		case.tell(peer, "A fita está vazia.")
		return
	tape.plays += 1
	var line := HISS
	if not String(tape.point).is_empty():
		var point: Dictionary = case.points[tape.point]
		line = transcript(point.line, tape.noise, tape.plays)
		heard[point.evidence] = line
		case.discover(point.evidence, peer)
	case.push()
	case.cast(&"speech", {"line": line, "at": case.hunters[peer].position})


## Palavras que ficam: o ruído come as dele para sempre; a primeira escuta ainda
## perde outras, que voltam ao ouvir de novo.
static func transcript(line: String, dirt: float, plays: int) -> String:
	var words := line.split(" ", false)
	var kept := PackedStringArray()
	for i in range(words.size()):
		var dice := float((i * 37 + words[i].length() * 13) % 100) / 100.0
		var missed := dice < dirt * 0.85 or (plays < 2 and dice > 0.72)
		if not missed:
			kept.append(words[i])
		elif kept.is_empty() or kept[-1] != "…":
			kept.append("…")
	return "“%s”" % " ".join(kept)


func save() -> Dictionary:
	return {"left": left, "holder": holder, "at": at, "tape": tape.duplicate(), "heard": heard.duplicate()}


func restore(state: Dictionary) -> void:
	left = state.get("left", 0.0)
	holder = state.get("holder", 0)
	at = state.get("at", Vector3.ZERO)
	tape = state.get("tape", {}).duplicate()
	heard = state.get("heard", {}).duplicate()
