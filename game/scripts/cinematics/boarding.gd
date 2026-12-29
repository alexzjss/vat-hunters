extends RefCounted

## A partida vista de fora: os dois saem das poses, abrem as portas, entram, o carro
## pega e vai embora. Tudo em quadros-chave sobre o tempo `t` (segundos do roteiro) e
## no espaço do carro (-Z é a frente).

const Posed := preload("res://scripts/cinematics/posed_hunter.gd")
const Doors := preload("res://scripts/car/car_doors.gd")
const Seated := preload("res://scripts/cinematics/seated_hunter.gd")
const HandPose := preload("res://scripts/cinematics/hand_pose.gd")

const TOTAL := 12.6
## Momentos do roteiro.
const DRIVER_SHUT := 4.35
## Quando cada um solta o peso no banco: o carro afunda.
const DRIVER_SIT := 3.7
const PASSENGER_SIT := 6.45
const PASSENGER_SHUT := 7.0
const IGNITION := 7.85
const PULL_AWAY := 9.1
const GROUND := 0.09
const IGNITION_AT := Vector3(-0.19, 0.93, -0.25)

## Planos: [começo, olho de, olho até, alvo de, alvo até, abertura], em coordenadas do carro.
const SHOTS := [
	[0.0, Vector3(-3.6, 1.25, -5.0), Vector3(-3.3, 1.22, -3.5), Vector3(1.0, 1.0, -1.14), Vector3(-0.7, 1.0, -0.2), 43.0],
	[4.55, Vector3(2.7, 1.62, 3.5), Vector3(2.6, 1.55, 2.7), Vector3(0.9, 1.0, -0.6), Vector3(0.8, 0.95, 0.0), 42.0],
	[7.2, Vector3(-0.55, 1.36, -2.3), Vector3(-0.3, 1.32, -1.85), Vector3(0.0, 1.1, 0.0), Vector3(-0.05, 1.1, 0.0), 32.0],
	[8.85, Vector3(-3.6, 1.25, -5.0), Vector3(-3.6, 1.25, -5.0), Vector3(1.0, 1.0, -1.14), Vector3(1.0, 1.0, -1.14), 45.0],
]

var car: Node3D
var doors: Array[Node3D] = []
var outdoors: Array[RefCounted] = []
var seated: Array[Node3D] = []
var driver: Skeleton3D
var _grip := {}
var _tracks: Array[Array] = []
var _walk: Curve3D


func setup(on_car: Node3D, door_nodes: Array[Node3D], posed: Array[RefCounted], bodies: Array[Node3D], driver_bones: Skeleton3D) -> void:
	car = on_car
	doors = door_nodes
	outdoors = posed
	seated = bodies
	driver = driver_bones
	if driver != null:
		for i in range(driver.get_bone_count()):
			_grip[i] = driver.get_bone_pose_rotation(i)
	if outdoors.size() == 2:
		_tracks = [_driver_keys(), _passenger_keys()]


## Põe tudo como deve estar no instante `t`.
func pose(t: float, clock: float) -> void:
	if outdoors.size() != 2 or doors.size() != 2 or seated.size() != 2:
		return
	for i in range(2):
		var shut := DRIVER_SHUT if i == 0 else PASSENGER_SHUT
		var aboard := t >= shut
		outdoors[i].holder.visible = not aboard
		seated[i].visible = aboard
		if aboard:
			continue
		var keys: Array = _tracks[i]
		if i == 1 and t >= 1.25 and t < 4.85:
			var walked := _gait(smoothstep(0.0, 1.0, (t - 1.25) / 3.6) * 0.35 + (t - 1.25) / 3.6 * 0.65)
			outdoors[i].apply(walked)
			# Olha onde pisa e, de passagem, para dentro do carro.
			var peek := smoothstep(2.0, 2.4, t) - smoothstep(3.1, 3.5, t)
			outdoors[i].breathe(clock, i * 1.9, -0.75 * peek, 0.1 * (1.0 - peek))
		else:
			var frame := _sample(keys, t)
			outdoors[i].apply(frame)
			var look: Vector2 = frame.get("look", Vector2.ZERO)
			outdoors[i].breathe(clock, i * 1.9, look.x, look.y)
	Doors.swing(doors[0], 0, _swing(t, 1.55, 2.25, DRIVER_SHUT))
	Doors.swing(doors[1], 1, _swing(t, 5.0, 5.55, PASSENGER_SHUT))
	_turn_key(t)


func _swing(t: float, from: float, to: float, shut: float) -> float:
	var open := smoothstep(from, to, t)
	# A porta bate: fecha acelerando nos últimos instantes.
	var close := clampf((t - (shut - 0.38)) / 0.38, 0.0, 1.0)
	return open * (1.0 - close * close)


## Os planos da câmera: devolve [olho, alvo, abertura] no espaço do carro.
func shot(t: float) -> Array:
	var index := 0
	for i in range(SHOTS.size()):
		if t >= float(SHOTS[i][0]):
			index = i
	var now: Array = SHOTS[index]
	var until: float = SHOTS[index + 1][0] if index + 1 < SHOTS.size() else TOTAL
	var k := smoothstep(0.0, 1.0, clampf((t - float(now[0])) / (until - float(now[0])), 0.0, 1.0) * 0.85)
	return [(now[1] as Vector3).lerp(now[2], k), (now[3] as Vector3).lerp(now[4], k), now[5]]


## A mão direita sai do volante, vira a chave e volta.
func _turn_key(t: float) -> void:
	if driver == null or not seated[0].visible:
		return
	for i: int in _grip:
		driver.set_bone_pose_rotation(i, _grip[i])
	var reach := smoothstep(7.25, 7.65, t) - smoothstep(8.35, 8.85, t)
	var hand := Seated.bone(driver, "RightHand")
	var head := Seated.bone(driver, "Head")
	if head >= 0:
		# Os dois se olham antes de arrancar.
		var glance := smoothstep(8.2, 8.5, t) - smoothstep(8.85, 9.1, t)
		driver.set_bone_pose_rotation(head, _grip[head] * Quaternion(Vector3.UP, -0.6 * glance))
	if reach <= 0.001 or hand < 0:
		return
	var tool := HandPose.new(car, driver)
	var at: Vector3 = tool.at(hand)
	var twist := smoothstep(IGNITION - 0.2, IGNITION, t) - smoothstep(IGNITION + 0.25, IGNITION + 0.5, t)
	var fingers := Vector3(0.15, -0.1, -1.0)
	var palm := Vector3(-1.0, 0.0, 0.0).rotated(fingers.normalized(), -0.9 * twist)
	tool.place("Right", 1.0, at.lerp(IGNITION_AT + Vector3(0.02, 0, 0.08), reach), fingers, palm, Vector3(1, -1, 0.3))
	tool.curl("Right", 1.0, fingers, palm, [0.7, 1.0, 0.8])


## --- Quadros-chave -------------------------------------------------------------


## De pé, braços soltos, virado para `yaw`, com o quadril em `hips` (chão em 0).
func _stand(hips: Vector3, yaw: float, extra := {}) -> Dictionary:
	var ahead := Basis(Vector3.UP, yaw) * Vector3.FORWARD
	var right := ahead.cross(Vector3.UP)
	var pose := {"hips": hips, "yaw": yaw, "back": 0.02, "side": 0.0, "chin": 0.02, "curl": 0.25}
	for side: float in [-1.0, 1.0]:
		var end := "_r" if side > 0.0 else "_l"
		pose["ankle" + end] = Vector3(hips.x, GROUND, hips.z) + right * side * 0.1
		pose["knee" + end] = ahead + right * side * 0.12
		pose["toe" + end] = ahead + right * side * 0.18 + Vector3(0, -0.45, 0)
		pose["wrist" + end] = hips + right * side * 0.26 + Vector3(0, 0.0, 0) + ahead * 0.02
		pose["hand" + end] = Vector3(0, -1, 0) + ahead * 0.15
		pose["palm" + end] = -right * side
		pose["elbow" + end] = -ahead + right * side * 0.5
	pose.merge(extra, true)
	return pose


func _key(t: float, pose: Dictionary) -> Array:
	return [t, pose]


## Motorista: desencosta, vira, puxa a porta, entra com a perna direita, senta e fecha.
func _driver_keys() -> Array:
	var idle: Dictionary = outdoors[0].idle
	var handle := Doors.HANDLE
	var facing_car := -PI / 2.0
	# Antes de desencostar, o corpo junta o impulso: afunda e olha para o irmão.
	var ready := idle.duplicate()
	ready.merge({"hips": (idle.hips as Vector3) + Vector3(0.03, -0.035, 0), "back": 0.24, "look": Vector2(-0.5, 0.08)}, true)
	var push := idle.duplicate()
	push.merge({"hips": Vector3(-1.26, 0.91, 0.14), "back": -0.1, "ankle_l": Vector3(-1.3, GROUND, 0.26),
		"knee_l": Vector3(-1, 0, 0), "toe_l": Vector3(-1, -0.45, 0), "ankle_r": Vector3(-1.45, GROUND, 0.02),
		"wrist_r": Vector3(-1.2, 0.98, -0.14), "hand_r": Vector3(-0.3, -1, 0), "palm_r": Vector3(0, 0, 1),
		"wrist_l": Vector3(-1.2, 0.98, 0.4), "hand_l": Vector3(-0.3, -1, 0), "palm_l": Vector3(0, 0, -1), "curl": 0.25, "look": Vector2(-0.2, 0.0)}, true)
	var turn := _stand(Vector3(-1.38, 0.93, 0.36), -PI * 0.98, {"look": Vector2(-0.7, 0.1)})
	# Alcança a maçaneta com a mão esquerda, de frente para o carro.
	var grab := _stand(Vector3(-1.34, 0.91, 0.52), facing_car, {"back": -0.14, "wrist_l": handle + Vector3(-0.07, -0.01, 0.04),
		"hand_l": Vector3(1, -0.1, -0.2), "palm_l": Vector3(0, -1, 0.2), "curl": 0.75, "look": Vector2(0.15, 0.3)})
	var pull_mid := _stand(Vector3(-1.46, 0.91, 0.6), facing_car, {"back": 0.06, "wrist_l": Doors.handle_at(0.45) + Vector3(-0.07, -0.01, 0.05),
		"hand_l": Vector3(1, -0.1, -0.2), "palm_l": Vector3(0, -1, 0.2), "curl": 0.8})
	var open := _stand(Vector3(-1.45, 0.93, 0.56), facing_car + 0.35, {"wrist_l": Vector3(-1.5, 1.08, 0.12),
		"hand_l": Vector3(0.3, 0, -1), "palm_l": Vector3(0, -1, 0), "curl": 0.6})
	# De costas para o banco, a perna direita entra primeiro.
	# A mão direita procura a borda do teto antes de ele se abaixar.
	var approach := _stand(Vector3(-1.12, 0.92, 0.24), -0.15, {"back": -0.08, "look": Vector2(-0.5, 0.3),
		"wrist_r": Vector3(-0.68, 1.5, 0.02), "hand_r": Vector3(1, 0.1, -0.2), "palm_r": Vector3(0, -1, 0),
		"elbow_r": Vector3(0.3, -1, 0.4), "curl": 0.5})
	var leg_in := {"hips": Vector3(-0.92, 0.86, 0.17), "yaw": -0.1, "back": -0.34, "side": 0.12, "chin": 0.25, "curl": 0.3,
		"ankle_r": Vector3(-0.6, 0.5, -0.3), "knee_r": Vector3(0.2, 0.9, -1), "toe_r": Vector3(0, -0.3, -1),
		"ankle_l": Vector3(-1.16, GROUND, 0.12), "knee_l": Vector3(-0.3, 0, -1), "toe_l": Vector3(-0.15, -0.45, -1),
		"wrist_r": Vector3(-0.67, 1.49, -0.02), "hand_r": Vector3(1, 0.1, -0.2), "palm_r": Vector3(0, -1, 0), "elbow_r": Vector3(0.2, -1, 0.5),
		"look": Vector2(-0.25, 0.3),
		"wrist_l": Vector3(-1.02, 1.3, -0.3), "hand_l": Vector3(0.2, 0.4, -1), "palm_l": Vector3(1, -0.3, 0), "elbow_l": Vector3(-1, -0.6, 0.3)}
	var drop := leg_in.duplicate()
	drop.merge({"hips": Vector3(-0.6, 0.69, 0.13), "back": -0.2, "side": 0.05, "chin": 0.18,
		"ankle_r": Vector3(-0.42, 0.3, -0.48), "ankle_l": Vector3(-1.02, GROUND + 0.04, 0.02),
		"knee_r": Vector3(0.1, 0.6, -1), "knee_l": Vector3(-0.4, 0.5, -1), "look": Vector2(0.0, 0.15),
		"wrist_r": Vector3(-0.34, 0.9, -0.26), "hand_r": Vector3(0, 0, -1), "elbow_r": Vector3(1, -0.5, 0.5)}, true)
	var sat := {"hips": Seated.DRIVER_HIPS, "yaw": 0.0, "back": 0.12, "side": 0.0, "chin": 0.03, "curl": 0.5,
		"ankle_r": Vector3(-0.24, 0.28, -0.56), "knee_r": Vector3(0.1, 1, -0.6), "toe_r": Vector3(0, -0.4, -1),
		"ankle_l": Vector3(-0.54, 0.28, -0.56), "knee_l": Vector3(-0.2, 1, -0.6), "toe_l": Vector3(0, -0.4, -1),
		"wrist_r": Vector3(-0.24, 0.86, -0.2), "hand_r": Vector3(0, 0, -1), "palm_r": Vector3(0, -1, 0), "elbow_r": Vector3(1, -0.6, 0.6),
		# A mão esquerda vai buscar o puxador da porta aberta.
		"wrist_l": Vector3(-0.98, 0.93, -0.08), "hand_l": Vector3(-0.6, 0, -0.8), "palm_l": Vector3(1, -0.4, 0), "elbow_l": Vector3(-0.4, -1, 0.6)}
	var pulled := sat.duplicate()
	pulled.merge({"wrist_l": Vector3(-0.7, 0.9, -0.18), "side": -0.08}, true)
	var sink := sat.duplicate()
	sink.merge({"hips": Seated.DRIVER_HIPS + Vector3(0, -0.035, 0.02), "back": 0.2, "chin": -0.04}, true)
	sat["look"] = Vector2(-0.3, 0.05)
	return [_key(0.0, idle), _key(0.28, ready), _key(0.62, push), _key(1.0, turn), _key(1.5, grab),
		_key(1.9, pull_mid), _key(2.25, open), _key(2.65, approach), _key(3.05, leg_in), _key(3.45, drop),
		_key(DRIVER_SIT, sink), _key(4.02, sat), _key(DRIVER_SHUT, pulled)]


## Carona: escorrega do capô, contorna a frente (ver `_gait`), abre, entra e fecha.
func _passenger_keys() -> Array:
	var idle: Dictionary = outdoors[1].idle
	var ready := idle.duplicate()
	ready.merge({"back": -0.04, "look": Vector2(0.4, 0.2)}, true)
	var slide := idle.duplicate()
	slide.merge({"hips": Vector3(-0.96, 1.1, -1.45), "yaw": PI / 2.0 - 0.1, "back": -0.05,
		"ankle_r": Vector3(-1.3, 0.34, -1.6), "knee_r": Vector3(-1, 0.3, -0.2), "toe_r": Vector3(-1, -0.6, 0),
		"ankle_l": Vector3(-1.3, 0.2, -1.3), "knee_l": Vector3(-1, 0.3, 0.2), "toe_l": Vector3(-1, -0.6, 0),
		"wrist_r": Vector3(-0.85, 1.14, -1.75), "hand_r": Vector3(-1, 0, 0), "palm_r": Vector3(0, -1, 0),
		"wrist_l": Vector3(-0.85, 1.14, -1.15), "hand_l": Vector3(-1, 0, 0), "palm_l": Vector3(0, -1, 0), "curl": 0.15}, true)
	var land := _stand(Vector3(-1.24, 0.82, -1.48), PI / 2.0, {"back": -0.24, "look": Vector2(0.0, 0.25)})
	var start := _gait(0.0)
	var arrive := _gait(1.0)
	# Do lado do carona tudo é espelhado: a maçaneta fica do lado direito dele.
	var handle := Doors.HANDLE * Vector3(-1, 1, 1)
	var grab := _stand(Vector3(1.34, 0.91, 0.52), PI / 2.0, {"back": -0.14, "wrist_r": handle + Vector3(0.07, -0.01, 0.04),
		"hand_r": Vector3(-1, -0.1, -0.2), "palm_r": Vector3(0, -1, 0.2), "curl": 0.75, "look": Vector2(-0.15, 0.3)})
	var open := _stand(Vector3(1.46, 0.93, 0.56), PI / 2.0 - 0.35, {"wrist_r": Vector3(1.5, 1.08, 0.12),
		"hand_r": Vector3(-0.3, 0, -1), "palm_r": Vector3(0, -1, 0), "curl": 0.6})
	var leg_in := {"hips": Vector3(0.92, 0.86, 0.17), "yaw": 0.1, "back": -0.34, "side": -0.12, "chin": 0.25, "curl": 0.3,
		"ankle_l": Vector3(0.6, 0.5, -0.3), "knee_l": Vector3(-0.2, 0.9, -1), "toe_l": Vector3(0, -0.3, -1),
		"ankle_r": Vector3(1.16, GROUND, 0.12), "knee_r": Vector3(0.3, 0, -1), "toe_r": Vector3(0.15, -0.45, -1),
		"wrist_l": Vector3(0.67, 1.49, -0.02), "hand_l": Vector3(-1, 0.1, -0.2), "palm_l": Vector3(0, -1, 0), "elbow_l": Vector3(-0.2, -1, 0.5),
		"look": Vector2(0.25, 0.3),
		"wrist_r": Vector3(1.02, 1.3, -0.3), "hand_r": Vector3(-0.2, 0.4, -1), "palm_r": Vector3(-1, -0.3, 0), "elbow_r": Vector3(1, -0.6, 0.3)}
	var sat := {"hips": Seated.PASSENGER_HIPS, "yaw": 0.0, "back": 0.14, "side": 0.0, "chin": 0.03, "curl": 0.4,
		"ankle_l": Vector3(0.24, 0.28, -0.56), "knee_l": Vector3(-0.1, 1, -0.6), "toe_l": Vector3(0, -0.4, -1),
		"ankle_r": Vector3(0.54, 0.28, -0.56), "knee_r": Vector3(0.2, 1, -0.6), "toe_r": Vector3(0, -0.4, -1),
		"wrist_l": Vector3(0.24, 0.78, -0.22), "hand_l": Vector3(0, -0.2, -1), "palm_l": Vector3(0, -1, 0), "elbow_l": Vector3(-1, -0.6, 0.6),
		"wrist_r": Vector3(0.98, 0.93, -0.08), "hand_r": Vector3(0.6, 0, -0.8), "palm_r": Vector3(-1, -0.4, 0), "elbow_r": Vector3(0.4, -1, 0.6)}
	var pulled := sat.duplicate()
	pulled.merge({"wrist_r": Vector3(0.7, 0.9, -0.18), "side": 0.08}, true)
	var sink := sat.duplicate()
	sink.merge({"hips": Seated.PASSENGER_HIPS + Vector3(0, -0.035, 0.02), "back": 0.22, "chin": -0.04}, true)
	sat["look"] = Vector2(0.45, 0.05)
	var approach := _stand(Vector3(1.12, 0.92, 0.24), 0.15, {"back": -0.08, "look": Vector2(0.5, 0.3),
		"wrist_l": Vector3(0.68, 1.5, 0.02), "hand_l": Vector3(-1, 0.1, -0.2), "palm_l": Vector3(0, -1, 0),
		"elbow_l": Vector3(-0.3, -1, 0.4), "curl": 0.5})
	return [_key(0.0, idle), _key(0.38, ready), _key(0.74, slide), _key(1.0, land), _key(1.25, start),
		_key(4.85, arrive), _key(5.1, grab), _key(5.55, open), _key(5.85, approach),
		_key(6.15, leg_in), _key(PASSENGER_SIT, sink), _key(6.72, sat), _key(PASSENGER_SHUT, pulled)]


## Curva suave que passa por todos os quadros.
func _sample(keys: Array, t: float) -> Dictionary:
	var i := 0
	while i < keys.size() - 2 and t >= float(keys[i + 1][0]):
		i += 1
	var a: Array = keys[maxi(i - 1, 0)]
	var b: Array = keys[i]
	var c: Array = keys[i + 1]
	var d: Array = keys[mini(i + 2, keys.size() - 1)]
	var k := clampf((t - float(b[0])) / (float(c[0]) - float(b[0])), 0.0, 1.0)
	k = lerpf(k, smoothstep(0.0, 1.0, k), 0.55)
	var out := {}
	var names: Dictionary = (b[1] as Dictionary).duplicate()
	names.merge(c[1])
	for name: String in names:
		var from: Variant = b[1].get(name, Vector2.ZERO if name == "look" else c[1].get(name))
		var to: Variant = c[1].get(name, Vector2.ZERO if name == "look" else from)
		if from is Vector2:
			out[name] = (from as Vector2).lerp(to, k)
		elif name == "yaw":
			out[name] = lerp_angle(from, to, k)
		elif from is Vector3:
			var eased: Vector3 = (from as Vector3).lerp(to, k)
			if name == "hips" or name.begins_with("wrist"):
				# Trajetória curva, sem quina nos quadros.
				var soft: Vector3 = (from as Vector3).cubic_interpolate(to, a[1].get(name, from), d[1].get(name, to), k)
				eased = eased.lerp(soft, 0.5)
			out[name] = eased
		else:
			out[name] = lerpf(from, to, k)
	return out


## A volta pela frente do carro, passo a passo: o pé de apoio fica onde pisou.
func _gait(progress: float) -> Dictionary:
	if _walk == null:
		_walk = Curve3D.new()
		var points := [Vector3(-1.26, 0, -1.5), Vector3(-1.34, 0, -2.3), Vector3(-0.8, 0, -2.8), Vector3(0.4, 0, -2.85),
			Vector3(1.3, 0, -2.5), Vector3(1.46, 0, -1.5), Vector3(1.45, 0, -0.3), Vector3(1.34, 0, 0.52)]
		for i in range(points.size()):
			var tangent: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
			_walk.add_point(points[i], -tangent, tangent)
	var total := _walk.get_baked_length()
	var s := clampf(progress, 0.0, 1.0) * total
	const CYCLE := 1.3
	const STANCE := 0.6
	var ahead := _walk_ahead(s, total)
	var yaw := atan2(-ahead.x, -ahead.z)
	# Sai e chega virado para o carro.
	yaw = lerp_angle(PI / 2.0, yaw, smoothstep(0.0, 0.45, s))
	yaw = lerp_angle(yaw, PI / 2.0, smoothstep(total - 0.5, total, s))
	var right := (Basis(Vector3.UP, yaw) * Vector3.FORWARD).cross(Vector3.UP)
	var cycle := s / CYCLE
	var moving := smoothstep(0.0, 0.5, s) * smoothstep(0.0, 0.5, total - s)
	# O quadril vai para cima do pé de apoio e o tronco compensa.
	var weight := sin(cycle * TAU) * moving
	var hips := _walk.sample_baked(s) + Vector3(0, 0.915 + 0.024 * cos(cycle * 4.0 * PI), 0) + right * 0.022 * weight
	var pose := _stand(hips, yaw, {"back": -0.07, "curl": 0.3, "side": -0.035 * weight})
	for side: float in [-1.0, 1.0]:
		var end := "_r" if side > 0.0 else "_l"
		var offset := 0.0 if side > 0.0 else 0.5
		var u := cycle + offset
		var whole := floorf(u)
		var part := u - whole
		var planted := clampf((whole - offset + STANCE * 0.5) * CYCLE, 0.0, total)
		var next := clampf((whole + 1.0 - offset + STANCE * 0.5) * CYCLE, 0.0, total)
		var swing := smoothstep(0.0, 1.0, clampf((part - STANCE) / (1.0 - STANCE), 0.0, 1.0))
		var foot := _foot(planted, side, total).lerp(_foot(next, side, total), swing)
		foot.y = GROUND + 0.1 * sin(swing * PI)
		pose["ankle" + end] = foot
		pose["toe" + end] = ahead + Vector3(0, -0.45 - 0.5 * sin(swing * PI) * (1.0 - swing), 0)
		var sway := sin((cycle + offset) * TAU)
		pose["wrist" + end] = hips + right * side * 0.27 + Vector3(0, 0.02 + 0.06 * maxf(-sway, 0.0) * moving, 0) + ahead * (0.04 - 0.2 * sway * moving)
	return pose


func _walk_ahead(s: float, total: float) -> Vector3:
	var a := _walk.sample_baked(clampf(s - 0.2, 0.0, total))
	var b := _walk.sample_baked(clampf(s + 0.25, 0.0, total))
	return (b - a).normalized()


func _foot(s: float, side: float, total: float) -> Vector3:
	var right := _walk_ahead(s, total).cross(Vector3.UP)
	return _walk.sample_baked(s) + right * side * 0.09
