## O que o Metamorfo repete. Guarda os últimos minutos de cada caçador e devolve a pose com atraso:
## em dupla, a do parceiro, três segundos atrás e espelhada, em volta de onde a cópia está; no solo,
## a do próprio jogador, minutos atrás, nos mesmos lugares. Só dados; roda no anfitrião.
extends RefCounted

const RATE := 0.1
const KEEP := 260.0
const DELAY := 3.0
## Nunca chega a menos que isto de quem olha, enquanto só observa.
const NEAR := 8.0

## peer -> [{t, at, yaw, pitch, lamp, sign}]
var tapes: Dictionary = {}
var clock := 0.0
## Repetição em curso: {peer, from, yaw, start, origin, solo, left, delay}.
var now: Dictionary = {}
var _wait := 0.0


func record(delta: float, hunters: Array[Dictionary]) -> void:
	clock += delta
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = RATE
	for prey in hunters:
		var tape: Array = tapes.get_or_add(prey.id, [])
		if prey.free and prey.hidden < 0:
			tape.append({"t": clock, "at": prey.at, "yaw": atan2(-prey.ahead.x, -prey.ahead.z), "pitch": prey.get("tilt", 0.0), "lamp": prey.lit, "sign": prey.get("sign", -1)})
		while not tape.is_empty() and clock - float(tape[0].t) > KEEP:
			tape.pop_front()


func sample(peer: int, when: float) -> Dictionary:
	var tape: Array = tapes.get(peer, [])
	if tape.is_empty() or when < float(tape[0].t):
		return {}
	var low := 0
	var high := tape.size() - 1
	while low < high:
		var middle := (low + high + 1) / 2
		if float(tape[middle].t) <= when:
			low = middle
		else:
			high = middle - 1
	return tape[low]


## Em dupla: surge em `from`, virado para `yaw`, e passa a fazer o que `peer` faz.
func begin_partner(peer: int, from: Vector3, yaw: float, seconds: float, delay := DELAY) -> bool:
	var first := sample(peer, clock - delay)
	if first.is_empty():
		return false
	now = {"peer": peer, "from": from, "yaw": yaw, "origin": first, "solo": false, "left": seconds, "delay": delay}
	return true


## No solo: o trecho mais interessante do que o jogador fez, perto de `near` e à vista.
func find_past(peer: int, test: Callable) -> float:
	var tape: Array = tapes.get(peer, [])
	var best := -1.0
	var most := 0.0
	for i in range(0, tape.size(), 5):
		var age := clock - float(tape[i].t)
		if age < 35.0 or not test.call(tape[i].at):
			continue
		var later := sample(peer, float(tape[i].t) + 9.0)
		var far: float = (later.at as Vector3).distance_to(tape[i].at)
		if far > most:
			most = far
			best = float(tape[i].t)
	return best


func begin_past(peer: int, when: float, seconds: float) -> void:
	now = {"peer": peer, "solo": true, "start": when, "played": 0.0, "left": seconds, "delay": 0.0}


func stop() -> void:
	now = {}


## A pose de agora: {at, yaw, pitch, lamp, sign, moving}, ou {} quando acabou.
func tick(delta: float) -> Dictionary:
	if now.is_empty():
		return {}
	now.left -= delta
	if now.left <= 0.0:
		now = {}
		return {}
	if now.solo:
		now.played += delta
		var past := sample(now.peer, float(now.start) + float(now.played))
		return past
	var one := sample(now.peer, clock - float(now.delay))
	if one.is_empty():
		return {}
	# Espelha o deslocamento no eixo de quem é copiado, e o gira para onde a cópia olha.
	var origin: Dictionary = now.origin
	var moved: Vector3 = (one.at - origin.at).rotated(Vector3.UP, -float(origin.yaw))
	moved.x = -moved.x
	var turned := -angle_difference(float(origin.yaw), float(one.yaw))
	return {"at": now.from + moved.rotated(Vector3.UP, float(now.yaw)), "yaw": wrapf(float(now.yaw) + turned, -PI, PI),
		"pitch": one.pitch, "lamp": one.lamp, "sign": one.sign}
