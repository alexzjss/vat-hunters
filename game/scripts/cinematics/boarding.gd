extends RefCounted

## A partida vista de fora: os dois saem das poses, abrem as portas, entram, o carro
## pega e vai embora. Tudo em quadros-chave sobre o tempo `t` (segundos do roteiro) e
## no espaço do carro (-Z é a frente).

const Posed := preload("res://scripts/cinematics/posed_hunter.gd")
const Doors := preload("res://scripts/car/car_doors.gd")
const Seated := preload("res://scripts/cinematics/seated_hunter.gd")
const HandPose := preload("res://scripts/cinematics/hand_pose.gd")

const TOTAL := 13.5
## A volta do carona pela frente do carro.
const WALK_FROM := 1.15
const WALK_TO := 5.75
## Antes de se mexerem, os dois trocam duas falas (segundos).
const TALK := 3.6
## Plano da conversa: olho de, olho até, alvo, abertura.
const TALK_SHOT := [Vector3(-4.3, 1.45, -3.3), Vector3(-3.8, 1.4, -2.85), Vector3(-0.8, 1.22, -0.65), 36.0]
## Falas por lugar (Renato e depois Anderson), tiradas do que o mapa já conta.
## Provisórias até o Alex revisar.
const LINES := {
	"case_02_galeria_fechada": ["RENATO: A neve fechou a mina.", "ANDERSON: Então leva fogo."],
	"case_03_hospital_alagado": ["RENATO: Três sumiram num porão alagado.", "ANDERSON: Vou de bota."],
	"case_04_porto_amaro": ["RENATO: Gente vista em dois lugares.", "ANDERSON: Leva prata. E não confia em mim."],
	"case_05_mulher_de_branco": ["RENATO: Estrada velha, de noite.", "ANDERSON: Se pedirem carona, não para."],
	"case_06_lobisomem": ["RENATO: Lua cheia hoje.", "ANDERSON: Então a prata vai no bolso."],
	"case_07_espantalho": ["RENATO: Festa da colheita. Bolo e pouso de graça.", "ANDERSON: De graça? Então leva o querosene."],
}
const LINES_DEFAULT := ["RENATO: Geada nessa época não é normal.", "ANDERSON: Então pega o sal."]
## Momentos do roteiro.
const DRIVER_SHUT := 4.35
## Quando cada um solta o peso no banco: o carro afunda.
const DRIVER_SIT := 3.7
const PASSENGER_SIT := 7.35
const PASSENGER_SHUT := 7.9
const IGNITION := 8.75
const PULL_AWAY := 10.0
const GROUND := 0.09
const IGNITION_AT := Vector3(-0.19, 0.93, -0.25)

## Planos: [começo, olho de, olho até, alvo de, alvo até, abertura], em coordenadas do carro.
const SHOTS := [
	[0.0, Vector3(-3.6, 1.25, -5.0), Vector3(-3.45, 1.23, -4.3), Vector3(1.0, 1.0, -1.14), Vector3(0.2, 1.0, -0.6), 43.0],
	# A mão na maçaneta.
	[1.42, Vector3(-2.15, 1.27, -1.5), Vector3(-2.25, 1.25, -1.42), Vector3(-1.2, 1.0, 0.36), Vector3(-1.32, 1.0, 0.4), 30.0],
	[2.12, Vector3(-3.4, 1.23, -4.0), Vector3(-3.25, 1.22, -3.4), Vector3(0.0, 1.0, -0.45), Vector3(-0.7, 1.0, -0.2), 43.0],
	[4.55, Vector3(2.7, 1.62, 3.5), Vector3(2.6, 1.55, 2.7), Vector3(0.9, 1.0, -0.6), Vector3(0.8, 0.95, 0.0), 42.0],
	[8.05, Vector3(-0.55, 1.36, -2.3), Vector3(-0.42, 1.34, -2.05), Vector3(0.0, 1.1, 0.0), Vector3(-0.03, 1.1, 0.0), 32.0],
	# A chave.
	[8.52, Vector3(0.18, 1.1, -0.05), Vector3(0.14, 1.07, -0.08), Vector3(-0.2, 0.93, -0.22), Vector3(-0.2, 0.93, -0.22), 34.0],
	[9.12, Vector3(-0.42, 1.34, -2.05), Vector3(-0.3, 1.32, -1.85), Vector3(-0.03, 1.1, 0.0), Vector3(-0.05, 1.1, 0.0), 32.0],
	# O pneu sai cuspindo cascalho.
	[10.0, Vector3(-2.5, 0.42, 2.7), Vector3(-2.45, 0.42, 2.65), Vector3(-0.7, 0.42, 1.0), Vector3(-0.3, 0.45, -0.2), 40.0],
	[10.85, Vector3(-3.6, 1.25, -5.0), Vector3(-3.6, 1.25, -5.0), Vector3(1.0, 1.0, -1.14), Vector3(1.0, 1.0, -1.14), 45.0],
]
## Sons do roteiro: [instante, arquivo, volume em dB].
const SOUNDS := [
	[0.35, "car_seat", -10.0], [0.75, "step_1", -8.0], [1.0, "step_2", -9.0], [1.25, "step_3", -10.0],
	[1.55, "car_latch", -6.0], [1.62, "creak", -16.0], [1.7, "step_1", -10.0], [2.15, "step_2", -10.0],
	[2.6, "step_3", -11.0], [3.05, "step_1", -12.0], [3.5, "step_2", -12.0], [3.68, "car_seat", -5.0],
	[3.95, "step_3", -13.0], [4.35, "car_slam", -2.0], [4.4, "step_1", -12.0], [5.98, "car_latch", -6.0],
	[6.05, "creak", -16.0], [7.32, "car_seat", -5.0], [7.9, "car_slam", -2.0], [8.56, "car_key", -3.0],
	[8.76, "car_starter", -4.0], [10.02, "car_gravel", -3.0],
]

## No solo o outro fica: a parte em que ele entraria sai do roteiro.
const ALONE_CUT := 4.55
const ALONE_JUMP := 3.5
## Os planos trocados: quem fica bate no teto e some para trás, visto do retrovisor.
const ALONE_SHOTS := [
	[8.98, Vector3(-3.9, 1.5, -2.7), Vector3(-3.75, 1.5, -2.6), Vector3(-0.95, 1.2, -0.2), Vector3(-1.0, 1.2, -0.2), 38.0],
	[10.0, Vector3(-2.5, 0.42, 2.7), Vector3(-2.45, 0.42, 2.65), Vector3(-0.7, 0.42, 1.0), Vector3(-0.3, 0.45, -0.2), 40.0],
]
const MIRROR_AT := 10.6
## Preso ao carro, olhando para trás.
const MIRROR := [Vector3(-1.06, 1.16, -0.5), Vector3(-1.5, 1.1, 5.0), 40.0]
const TAPS := [9.05, 9.35]

var alone := false
var car: Node3D
var doors: Array[Node3D] = []
var outdoors: Array[RefCounted] = []
var seated: Array[Node3D] = []
var driver: Skeleton3D
var _car_key: Node3D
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
	_build_key()
	if outdoors.size() == 2:
		_tracks = [_driver_keys(), _staying_keys() if alone else _passenger_keys()]


## Do tempo corrido para o instante do roteiro.
func story(t: float) -> float:
	return t + ALONE_JUMP if alone and t >= ALONE_CUT else t


func length() -> float:
	return TOTAL - ALONE_JUMP if alone else TOTAL


## Põe tudo como deve estar no instante `t`.
func pose(t: float, clock: float) -> void:
	if outdoors.size() != 2 or doors.size() != 2 or seated.size() != 2:
		return
	for i in range(2):
		var shut := DRIVER_SHUT if i == 0 else PASSENGER_SHUT
		var aboard := t >= shut and not (alone and i == 1)
		outdoors[i].holder.visible = not aboard
		seated[i].visible = aboard
		if aboard:
			continue
		var keys: Array = _tracks[i]
		if i == 1 and not alone and t >= WALK_FROM and t < WALK_TO:
			var k := (t - WALK_FROM) / (WALK_TO - WALK_FROM)
			var walked := _gait(smoothstep(0.0, 1.0, k) * 0.25 + k * 0.75)
			outdoors[i].apply(walked)
			# Olha onde pisa e, de passagem, para dentro do carro.
			var peek := smoothstep(2.2, 2.7, t) - smoothstep(3.6, 4.1, t)
			outdoors[i].breathe(clock, i * 1.9, -0.75 * peek, 0.1 * (1.0 - peek))
			outdoors[i].twist(walked.twist)
		else:
			var frame := _sample(keys, t)
			outdoors[i].apply(frame)
			var look: Vector2 = frame.get("look", Vector2.ZERO)
			outdoors[i].breathe(clock, i * 1.9, look.x, look.y)
	Doors.swing(doors[0], 0, _swing(t, 1.55, 2.25, DRIVER_SHUT))
	Doors.swing(doors[1], 1, 0.0 if alone else _swing(t, 5.9, 6.45, PASSENGER_SHUT))
	_turn_key(t)


func _swing(t: float, from: float, to: float, shut: float) -> float:
	var open := smoothstep(from, to, t)
	# A porta bate: fecha acelerando nos últimos instantes.
	var close := clampf((t - (shut - 0.38)) / 0.38, 0.0, 1.0)
	return open * (1.0 - close * close)


## Os planos da câmera: devolve [olho, alvo, abertura] no espaço do carro.
func shot(t: float) -> Array:
	var shots := SHOTS
	if alone:
		shots = SHOTS.filter(func(entry: Array) -> bool: return float(entry[0]) < 9.0) + ALONE_SHOTS
	var index := 0
	for i in range(shots.size()):
		if t >= float(shots[i][0]):
			index = i
	var now: Array = shots[index]
	var until: float = shots[index + 1][0] if index + 1 < shots.size() else TOTAL
	var k := smoothstep(0.0, 1.0, clampf((t - float(now[0])) / (until - float(now[0])), 0.0, 1.0) * 0.85)
	return [(now[1] as Vector3).lerp(now[2], k), (now[3] as Vector3).lerp(now[4], k), now[5]]


## A chave no contato, com o chaveiro pendurado.
func _build_key() -> void:
	_car_key = Node3D.new()
	car.add_child(_car_key)
	_car_key.position = IGNITION_AT + Vector3(0, 0, 0.03)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("#b9b4a8")
	steel.metallic = 0.85
	steel.roughness = 0.3
	for part: Array in [[Vector3(0.008, 0.008, 0.05), Vector3(0, 0, 0)], [Vector3(0.008, 0.032, 0.022), Vector3(0, 0, 0.032)],
			[Vector3(0.003, 0.06, 0.003), Vector3(0, -0.04, 0.036)], [Vector3(0.004, 0.028, 0.022), Vector3(0, -0.082, 0.036)]]:
		var node := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = part[0]
		node.mesh = box
		node.material_override = steel
		node.position = part[1]
		_car_key.add_child(node)
	# O aro cromado do contato, no painel.
	var ring := MeshInstance3D.new()
	var barrel := CylinderMesh.new()
	barrel.top_radius = 0.022
	barrel.bottom_radius = 0.022
	barrel.height = 0.02
	ring.mesh = barrel
	ring.material_override = steel
	ring.rotation.x = PI / 2.0
	ring.position = IGNITION_AT + Vector3(0, 0, -0.005)
	car.add_child(ring)


## A mão direita sai do volante, vira a chave e volta.
func _turn_key(t: float) -> void:
	if driver == null or not seated[0].visible:
		return
	for i: int in _grip:
		driver.set_bone_pose_rotation(i, _grip[i])
	var reach := smoothstep(8.15, 8.55, t) - smoothstep(9.25, 9.75, t)
	var hand := Seated.bone(driver, "RightHand")
	var head := Seated.bone(driver, "Head")
	_car_key.rotation.z = -0.9 * (smoothstep(IGNITION - 0.2, IGNITION, t) - smoothstep(IGNITION + 0.25, IGNITION + 0.5, t) * 0.4)
	if head >= 0:
		# Os dois se olham antes de arrancar.
		var glance := smoothstep(9.1, 9.4, t) - smoothstep(9.75, 10.0, t)
		driver.set_bone_pose_rotation(head, _grip[head] * Quaternion(Vector3.UP, -0.6 * glance))
	if reach <= 0.001 or hand < 0:
		return
	var tool := HandPose.new(car, driver)
	var at: Vector3 = tool.at(hand)
	var twist := smoothstep(IGNITION - 0.2, IGNITION, t) - smoothstep(IGNITION + 0.25, IGNITION + 0.5, t)
	var fingers := Vector3(0.15, -0.1, -1.0)
	var palm := Vector3(-1.0, 0.0, 0.0).rotated(fingers.normalized(), -0.9 * twist)
	tool.place("Right", 1.0, at.lerp(IGNITION_AT + Vector3(0.0, -0.01, 0.15), reach), fingers, palm, Vector3(1, -1, 0.3))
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
		pose["wrist" + end] = hips + right * side * 0.25 + Vector3(0, -0.025, 0) + ahead * 0.02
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
	return [_key(0.0, idle), _key(0.38, ready), _key(0.74, slide), _key(1.0, land), _key(1.15, start),
		_key(5.75, arrive), _key(6.0, grab), _key(6.45, open), _key(6.75, approach),
		_key(7.05, leg_in), _key(PASSENGER_SIT, sink), _key(7.62, sat), _key(PASSENGER_SHUT, pulled)]


## Quem fica: escorrega do capô, espera, chega à janela, bate duas vezes no teto, recua e
## acena de leve enquanto o carro vai.
func _staying_keys() -> Array:
	var getting_off := _passenger_keys().slice(0, 4)
	var to_car := -PI / 2.0
	var aside := _stand(Vector3(-1.62, 0.93, -1.62), to_car - 0.5, {"look": Vector2(-0.4, 0.05)})
	var window := _stand(Vector3(-1.3, 0.92, -0.18), to_car, {"back": -0.1, "look": Vector2(0.0, 0.25)})
	var raised := _stand(Vector3(-1.24, 0.93, -0.18), to_car, {"back": -0.06, "look": Vector2(0.0, 0.2), "curl": 0.12,
		"wrist_r": Vector3(-0.86, 1.6, 0.0), "hand_r": Vector3(1, -0.15, 0), "palm_r": Vector3(0, -1, 0), "elbow_r": Vector3(-0.2, -1, 0.5)})
	var tap := raised.duplicate()
	tap.merge({"wrist_r": Vector3(-0.82, 1.5, 0.0), "hand_r": Vector3(1, -0.05, 0)}, true)
	var back := _stand(Vector3(-1.72, 0.93, -0.1), to_car + 0.35, {"look": Vector2(0.1, 0.0)})
	# De frente para o carro que se afasta (-Z), um aceno curto com a mão direita.
	var wave := _stand(Vector3(-1.74, 0.93, -0.1), 0.15, {"curl": 0.18,
		"wrist_r": Vector3(-1.42, 1.5, -0.32), "hand_r": Vector3(0.12, 1, -0.1), "palm_r": Vector3(0, 0, -1), "elbow_r": Vector3(0.7, -1, 0.1)})
	var wave_out := wave.duplicate()
	wave_out.merge({"hand_r": Vector3(0.42, 0.9, -0.1), "wrist_r": Vector3(-1.38, 1.49, -0.32)}, true)
	var watching := _stand(Vector3(-1.74, 0.93, -0.1), 0.1)
	return getting_off + [_key(1.75, aside), _key(8.0, aside), _key(8.3, window), _key(8.85, raised), _key(TAPS[0], tap), _key(9.2, raised),
		_key(TAPS[1], tap), _key(9.5, raised), _key(10.0, back), _key(10.7, wave), _key(10.95, wave_out), _key(11.2, wave),
		_key(11.45, wave_out), _key(12.0, watching), _key(TOTAL + 1.0, watching)]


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
		elif from is Vector3 and name.begins_with("ankle") and (from as Vector3).y < 0.2 and (to as Vector3).y < 0.2:
			# Um pé de cada vez: o direito primeiro, o esquerdo em seguida.
			var own := clampf(k / 0.65 if name.ends_with("_r") else (k - 0.35) / 0.65, 0.0, 1.0)
			own = smoothstep(0.0, 1.0, own)
			var stepped: Vector3 = (from as Vector3).lerp(to, own)
			stepped.y += 0.075 * sin(own * PI) * clampf(Vector2(to.x - from.x, to.z - from.z).length() / 0.25, 0.0, 1.0)
			out[name] = stepped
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
	const CYCLE := 1.16
	const STANCE := 0.6
	var ahead := _walk_ahead(s, total)
	var yaw := atan2(-ahead.x, -ahead.z)
	# Sai e chega virado para o carro.
	yaw = lerp_angle(PI / 2.0, yaw, smoothstep(0.0, 0.5, s))
	yaw = lerp_angle(yaw, PI / 2.0, smoothstep(total - 0.55, total, s))
	var right := (Basis(Vector3.UP, yaw) * Vector3.FORWARD).cross(Vector3.UP)
	var cycle := s / CYCLE
	var moving := smoothstep(0.0, 0.5, s) * smoothstep(0.0, 0.5, total - s)
	# Quadril: mais baixo quando o calcanhar bate, mais alto sobre o pé de apoio, e
	# puxado para o lado dele.
	var weight := sin(cycle * TAU) * moving
	var height := 0.868 - 0.032 * cos(cycle * 2.0 * TAU) * moving
	var hips := _walk.sample_baked(s) + Vector3(0, height, 0) + right * 0.024 * weight
	var pose := _stand(hips, yaw, {"back": -0.06, "curl": 0.3, "side": -0.03 * weight})
	pose["twist"] = -0.1 * cos(cycle * TAU) * moving
	for side: float in [-1.0, 1.0]:
		var end := "_r" if side > 0.0 else "_l"
		var offset := 0.0 if side > 0.0 else 0.5
		var u := cycle + offset
		var whole := floorf(u)
		var part := u - whole
		var planted := clampf((whole - offset + STANCE * 0.5) * CYCLE, 0.0, total)
		var next := clampf((whole + 1.0 - offset + STANCE * 0.5) * CYCLE, 0.0, total)
		var foot: Vector3
		var lift := 0.0
		var pitch := -0.45
		if part < STANCE:
			# Calcanhar, pé chapado e, no fim, sobe o calcanhar para sair pela ponta.
			var heel := smoothstep(0.36, STANCE, part) * moving
			foot = _foot(planted, side, total) + _walk_ahead(planted, total) * 0.05 * heel
			lift = 0.1 * heel
			pitch = lerpf(-0.1, -0.45, smoothstep(0.0, 0.12, part)) - 0.75 * heel
		else:
			var k := smoothstep(0.0, 1.0, (part - STANCE) / (1.0 - STANCE))
			foot = _foot(planted, side, total).lerp(_foot(next, side, total), k)
			lift = (0.1 * (1.0 - k) + 0.065 * sin(k * PI)) * moving
			pitch = lerpf(-1.2, -0.1, k)
		foot.y = GROUND + lift
		pose["ankle" + end] = foot
		pose["toe" + end] = ahead + Vector3(0, lerpf(-0.45, pitch, moving), 0)
		# O braço vai para a frente junto com a perna do outro lado.
		var swing := -cos(u * TAU) * moving
		pose["wrist" + end] = hips + right * side * 0.25 + Vector3(0, -0.025 + 0.06 * maxf(swing, 0.0), 0) + ahead * (0.02 + 0.17 * swing)
		pose["elbow" + end] = -ahead + right * side * 0.35
	return pose


func _walk_ahead(s: float, total: float) -> Vector3:
	var a := _walk.sample_baked(clampf(s - 0.2, 0.0, total))
	var b := _walk.sample_baked(clampf(s + 0.25, 0.0, total))
	return (b - a).normalized()


func _foot(s: float, side: float, total: float) -> Vector3:
	var right := _walk_ahead(s, total).cross(Vector3.UP)
	return _walk.sample_baked(s) + right * side * 0.09
