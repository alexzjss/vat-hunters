## A partida de estátua com Lia, no corredor da ala infantil. Sem perigo: ela conta de rosto na
## parede, a dupla avança, e quem se mexe quando ela vira volta tudo. Depois ela ensina "o jeito
## dele", com a contagem no cano. O anfitrião manda; cada computador mede o próprio caçador.
extends Node3D

enum Step { OFF, COUNT, LOOK, LESSON }

const Texts := preload("res://scripts/cases/hospital/ward_texts.gd")
## Largada e chegada, em x da planta.
const START := 21.0
const GOAL := 5.2
## Quem anda mais que isto, em m/s, se mexeu. Virar a cabeça pode.
const STILL := 0.35
## Tempo para parar depois que ela vira.
const GRACE := 0.55
const LINES := {"count": "“Um, dois, três…”", "fast": "“Um-dois-três-quatro…”", "drain": "“…oito. Nove.” A voz vem do ralo."}

var case: Node3D
var step := Step.OFF
var round_number := 0
var played := false
var left := 0.0
var _extra_voice := false
var _last := Vector3.ZERO
var _sent := false
## Já saiu da linha: sem isto, quem conversava com Lia chegaria antes de começar.
var _lined := false
## Segundos desde que ela virou.
var _looking := 0.0
var _dice := RandomNumberGenerator.new()


func running() -> bool:
	return step != Step.OFF


## Anfitrião: alguém aceitou o convite.
func begin(extra_voice: bool) -> void:
	if running():
		return
	_dice.randomize()
	_extra_voice = extra_voice
	round_number = 1
	_to(Step.COUNT, 5.0, "")
	_line_up.rpc(0)


func _to(next: Step, seconds: float, line: String, voice := "lia") -> void:
	_show.rpc(next, round_number, seconds, line, voice)


@rpc("authority", "call_local", "reliable")
func _show(next: Step, number: int, seconds: float, line: String, voice: String) -> void:
	step = next
	round_number = number
	left = seconds
	_sent = false
	var lia: Node3D = case.map.people.lia
	var counting := step == Step.COUNT
	if lia.has_meta(&"rig"):
		lia.get_meta(&"rig").who = "lia_count" if counting else "lia"
	lia.global_rotation.y = PI * 0.5 if counting else -PI * 0.5
	if not line.is_empty() and _near():
		case.say_line(line)
		if voice == "lia":
			case._murmur("lia", line)
	if counting and number >= 2:
		_knocks(seconds)
	if step == Step.LOOK:
		_last = case.local_hunter.global_position


func _near() -> bool:
	return case.map.level_at(case.local_hunter.global_position) == 2 and case.local_hunter.global_position.distance_to(case.map.people.lia.global_position) < 26.0


## "Do jeito dele": batidas no cano, uma por número. A que sai torta avisa que ele já olha.
func _knocks(seconds: float) -> void:
	var beats := 7
	for i in range(beats):
		var crooked := 0.32 if i == beats - 2 else 0.0
		case.knock_at(case.map.inn(2, 2.0, 1.2, 11.2), 0.3 + i * (seconds - 0.7) / beats - crooked, -4.0, 1.3)


## Todos na linha de partida; quem está fora do corredor não joga.
@rpc("authority", "call_local", "reliable")
func _line_up(who: int) -> void:
	var me: int = multiplayer.get_unique_id()
	if who != 0 and who != me:
		return
	var hunter: Node3D = case.local_hunter
	if case.map.level_at(hunter.global_position) != 2 or hunter.global_position.distance_to(case.map.people.lia.global_position) > 26.0:
		return
	_lined = false
	var lane: float = 9.6 if case.peer_ids.find(me) == 0 else 10.6
	case.blink(func() -> void:
		hunter.global_position = case.map.inn(2, START, 0.05, lane)
		hunter.velocity = Vector3.ZERO
		hunter.rotation.y = PI * 0.5
		_last = hunter.global_position
		_lined = true)


func _physics_process(delta: float) -> void:
	if step == Step.OFF or case == null:
		return
	left -= delta
	_looking = _looking + delta if step == Step.LOOK else 0.0
	_watch_me(delta)
	if not multiplayer.is_server():
		return
	if left <= 0.0:
		_advance()


func _players() -> Array:
	return case.hunters.values().filter(func(hunter: Node3D) -> bool:
		return case.map.room_at(hunter.global_position) == "corridor" and case.map.level_at(hunter.global_position) == 2)


func _advance() -> void:
	if _players().is_empty():
		_to(Step.OFF, 0.0, "")
		return
	match step:
		Step.COUNT:
			_to(Step.LOOK, _dice.randf_range(2.2, 3.4), "")
		Step.LOOK:
			var seconds := _dice.randf_range(2.4, 4.0) if round_number == 1 else _dice.randf_range(3.0, 4.4)
			if _extra_voice and round_number == 1 and _players().any(func(hunter: Node3D) -> bool: return hunter.global_position.x < case.map.inn(2, 14.0, 0, 0).x):
				_extra_voice = false
				case.scare_done()
				_to(Step.COUNT, seconds + 0.8, LINES.drain, "drain")
				case.play_drain_voice.rpc()
			else:
				_to(Step.COUNT, seconds, LINES.count if seconds > 3.1 else LINES.fast)
		Step.LESSON:
			_lesson += 1
			_teach()


var _lesson := 0
const LESSONS := ["teach_count", "teach_peek", "teach_breath", "teach_hide"]


func _teach() -> void:
	if _lesson < LESSONS.size():
		_to(Step.LESSON, 5.4, Texts.GAME[LESSONS[_lesson]])
	else:
		round_number = 2
		_to(Step.COUNT, 4.0, "")
		_line_up.rpc(0)


## Quem se mexeu com ela olhando, ou chegou, avisa o anfitrião.
func _watch_me(delta: float) -> void:
	var hunter: Node3D = case.local_hunter
	var here := hunter.global_position
	# Enquanto a tela clareia na linha de partida, ninguém é pego nem chega.
	if _sent or not _lined or case._crossing or case.map.room_at(here) != "corridor" or case.map.level_at(here) != 2:
		_last = here
		return
	if step == Step.LOOK:
		var moved := Vector2(here.x - _last.x, here.z - _last.z).length() / maxf(delta, 0.001)
		if left > 0.0 and _looking > GRACE and moved > STILL and moved < 40.0:
			_sent = true
			_tell.rpc_id(1, "moved")
	elif step == Step.COUNT and here.x < case.map.inn(2, GOAL, 0, 0).x:
		_sent = true
		_tell.rpc_id(1, "arrived")
	_last = here


@rpc("any_peer", "call_local", "reliable")
func _tell(what: String) -> void:
	if not multiplayer.is_server():
		return
	var peer := multiplayer.get_remote_sender_id()
	peer = multiplayer.get_unique_id() if peer == 0 else peer
	if what == "moved" and step == Step.LOOK:
		_to(Step.LOOK, maxf(left, 2.0), Texts.GAME.caught)
		_line_up.rpc(peer)
	elif what == "arrived" and step in [Step.COUNT, Step.LOOK]:
		if round_number == 1:
			_lesson = -1
			_to(Step.LESSON, 3.2, Texts.GAME.won)
		else:
			_finish.rpc()


@rpc("authority", "call_local", "reliable")
func _finish() -> void:
	step = Step.OFF
	_lined = false
	played = true
	var lia: Node3D = case.map.people.lia
	if lia.has_meta(&"rig"):
		lia.get_meta(&"rig").who = "lia"
	case.map.send_home("lia")
	if _near():
		case.say_line(Texts.GAME.end)
		case._murmur("lia", Texts.GAME.end)


func stop() -> void:
	step = Step.OFF
	case.map.send_home("lia")
	if case.map.people.lia.has_meta(&"rig"):
		case.map.people.lia.get_meta(&"rig").who = "lia"
