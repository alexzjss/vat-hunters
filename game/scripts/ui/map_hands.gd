extends RefCounted

## As mãos do carona no mapa: palmas e dedos atrás da folha, polegar contornando a
## borda e apertando a frente. Na primeira pessoa só os braços importam, então o corpo
## é trazido para perto do papel enquanto ele está aberto.

const Seated := preload("res://scripts/cinematics/seated_hunter.gd")

const FINGERS := ["Index", "Middle", "Ring", "Pinky"]
## Meio dos ombros em relação ao centro do mapa.
const SHOULDERS := Vector3(0.0, -0.24, 0.3)
## Onde o polegar contorna a borda, de cima (0) para baixo (1).
const GRIP_V := 0.74

var _car: Node3D
var _skeleton: Skeleton3D
var _body: Node3D
var _home := Vector3.ZERO
var _rest: Array[Quaternion] = []


func setup(car: Node3D, skeleton: Skeleton3D, body: Node3D) -> void:
	_car = car
	_skeleton = skeleton
	_body = body
	_home = body.position
	for i in range(skeleton.get_bone_count()):
		_rest.append(skeleton.get_bone_pose_rotation(i))


func release() -> void:
	_body.position = _home
	for i in range(_rest.size()):
		_skeleton.set_bone_pose_rotation(i, _rest[i])
	_shrink_head(1.0)


## `edges` são os pontos das bordas esquerda e direita onde os polegares seguram.
func hold(center: Vector3, edges: Array[Vector3]) -> void:
	release()
	_shrink_head(0.001)
	var middle := (_at(_bone("LeftArm")) + _at(_bone("RightArm"))) * 0.5
	_body.position += center + SHOULDERS - middle
	for i in range(2):
		_grip("Left" if i == 0 else "Right", -1.0 if i == 0 else 1.0, edges[i])


## Cabeça e pescoço somem: a câmera está no lugar deles.
func _shrink_head(size: float) -> void:
	for bone_name: String in ["Neck", "Head"]:
		var joint := _bone(bone_name)
		if joint >= 0:
			_skeleton.set_bone_pose_scale(joint, Vector3.ONE * (size if bone_name == "Neck" else 1.0))


func _grip(prefix: String, side: float, edge: Vector3) -> void:
	var arm := _bone(prefix + "Arm")
	var forearm := _bone(prefix + "ForeArm")
	var hand := _bone(prefix + "Hand")
	var thumb := _bone(prefix + "HandThumb1")
	if mini(mini(arm, forearm), mini(hand, thumb)) < 0:
		return
	# Dedos para cima e um pouco para dentro; a palma olha para quem lê, por trás da folha.
	var up := Vector3(-side * 0.42, 0.9, -0.08).normalized()
	var palm := Vector3(side * 0.12, -0.05, 1.0)
	palm = (palm - up * up.dot(palm)).normalized()
	# A base do polegar fica logo fora da borda e atrás do papel.
	var base := edge + Vector3(side * 0.012, -0.012, -0.022)
	var wrist := base - up * 0.04 - Vector3(-side, 0, 0) * -0.028
	# Duas passadas: a segunda corrige o pulso pela posição real do polegar.
	for pass_index in range(2):
		_reach(arm, forearm, hand, wrist, side)
		_orient(prefix, side, forearm, hand, up, palm)
		wrist += base - _at(thumb)
	_reach(arm, forearm, hand, wrist, side)
	_orient(prefix, side, forearm, hand, up, palm)
	# Dedos abertos em leque no verso, dobrando de leve contra o papel.
	for f in range(FINGERS.size()):
		var spread := up.rotated(palm, side * (f - 1.2) * 0.09)
		var axis := spread.cross(palm).normalized()
		for k in range(1, 4):
			_aim(prefix + "Hand%s%d" % [FINGERS[f], k], prefix + "Hand%s%d" % [FINGERS[f], k + 1],
				spread.rotated(axis, 0.04 + 0.07 * k))
	# O polegar sai para fora, passa pela borda e deita sobre a frente.
	var out := Vector3(side, 0, 0)
	var front := Vector3(0, 0, 1)
	_aim(prefix + "HandThumb1", prefix + "HandThumb2", out * 0.15 + up * 0.45 + front * 0.9)
	_aim(prefix + "HandThumb2", prefix + "HandThumb3", -out * 0.55 + up * 0.65 + front * 0.45)
	_aim(prefix + "HandThumb3", prefix + "HandThumb4", -out * 0.75 + up * 0.65 - front * 0.12)


## Braço e antebraço até o pulso chegar ao alvo, com o cotovelo para fora e para baixo.
func _reach(arm: int, forearm: int, hand: int, wrist: Vector3, side: float) -> void:
	var shoulder := _at(arm)
	var upper := shoulder.distance_to(_at(forearm))
	var lower := _at(forearm).distance_to(_at(hand))
	var toward := wrist - shoulder
	var length := clampf(toward.length(), absf(upper - lower) + 0.01, upper + lower - 0.004)
	var along := toward.normalized()
	var pole := Vector3(side * 0.7, -1.0, 0.25)
	var bend := (pole - along * along.dot(pole)).normalized()
	var reach := (upper * upper - lower * lower + length * length) / (2.0 * length)
	var elbow := shoulder + along * reach + bend * sqrt(maxf(upper * upper - reach * reach, 0.0))
	_point(arm, forearm, elbow - shoulder)
	_point(forearm, hand, shoulder + along * length - _at(forearm))


## Vira a mão para que os dedos sigam `up` e a palma olhe para `palm`; metade do giro
## vai no antebraço para o punho não torcer.
func _orient(prefix: String, side: float, forearm: int, hand: int, up: Vector3, palm: Vector3) -> void:
	var axis := (_at(hand) - _at(forearm)).normalized()
	var now := _palm(prefix, side)
	var wanted := palm - axis * axis.dot(palm)
	var current := now - axis * axis.dot(now)
	if wanted.length() > 0.05 and current.length() > 0.05:
		_turn(forearm, Basis(axis, current.normalized().signed_angle_to(wanted.normalized(), axis) * 0.6))
	var fingers := (_at(_bone(prefix + "HandMiddle1")) - _at(hand)).normalized()
	var from := _frame(fingers, _palm(prefix, side))
	_turn(hand, _frame(up, palm) * from.inverse())


func _palm(prefix: String, side: float) -> Vector3:
	var wrist := _at(_bone(prefix + "Hand"))
	var along := _at(_bone(prefix + "HandMiddle1")) - wrist
	var across := _at(_bone(prefix + "HandIndex1")) - _at(_bone(prefix + "HandPinky1"))
	return along.cross(across).normalized() * -side


static func _frame(up: Vector3, palm: Vector3) -> Basis:
	var y := up.normalized()
	var z := (palm - y * y.dot(palm)).normalized()
	return Basis(y.cross(z), y, z)


func _aim(bone_name: String, child_name: String, toward: Vector3) -> void:
	var joint := _bone(bone_name)
	var child := _bone(child_name)
	if joint >= 0 and child >= 0:
		_point(joint, child, toward)


func _point(joint: int, child: int, toward: Vector3) -> void:
	_turn(joint, Basis(Quaternion((_at(child) - _at(joint)).normalized(), toward.normalized())))


## Gira um osso por uma rotação dada no espaço do carro.
func _turn(joint: int, turn: Basis) -> void:
	var space := Seated.relative(_skeleton, _car).basis.orthonormalized()
	var current := _skeleton.get_bone_global_pose(joint).basis.orthonormalized()
	var turned := space.inverse() * turn.orthonormalized() * space * current
	var parent := _skeleton.get_bone_parent(joint)
	var above := Basis.IDENTITY if parent < 0 else _skeleton.get_bone_global_pose(parent).basis.orthonormalized()
	_skeleton.set_bone_pose_rotation(joint, (above.inverse() * turned).orthonormalized().get_rotation_quaternion())


func _bone(suffix: String) -> int:
	return Seated.bone(_skeleton, suffix)


func _at(joint: int) -> Vector3:
	return Seated.relative(_skeleton, _car) * _skeleton.get_bone_global_pose(joint).origin
