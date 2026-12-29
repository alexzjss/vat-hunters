extends RefCounted

## Braços e mãos de um caçador sentado: alcançar um ponto, virar a palma e dobrar os
## dedos. Todas as posições e direções são no espaço do carro.

const Seated := preload("res://scripts/cinematics/seated_hunter.gd")
const FINGERS := ["Index", "Middle", "Ring", "Pinky"]

var car: Node3D
var skeleton: Skeleton3D


func _init(on_car: Node3D, of: Skeleton3D) -> void:
	car = on_car
	skeleton = of


## Leva o pulso até `wrist` e vira a mão: dedos seguem `up`, palma olha para `palm`.
func place(prefix: String, side: float, wrist: Vector3, up: Vector3, palm: Vector3, pole: Vector3) -> void:
	var arm := bone(prefix + "Arm")
	var forearm := bone(prefix + "ForeArm")
	var hand := bone(prefix + "Hand")
	if mini(arm, mini(forearm, hand)) < 0 or bone(prefix + "HandMiddle1") < 0:
		return
	reach(arm, forearm, hand, wrist, pole)
	_orient(prefix, side, forearm, hand, up.normalized(), palm.normalized())


## Fecha os quatro dedos para o lado da palma; `bends` são os ângulos de cada junta.
func curl(prefix: String, side: float, up: Vector3, palm: Vector3, bends: Array, fan := 0.09) -> void:
	var along := up.normalized()
	var face := (palm - along * along.dot(palm)).normalized()
	for f in range(FINGERS.size()):
		var spread := along.rotated(face, side * (f - 1.2) * fan)
		var axis := spread.cross(face).normalized()
		var angle := 0.0
		for k in range(1, 4):
			angle += bends[k - 1]
			aim(prefix + "Hand%s%d" % [FINGERS[f], k], prefix + "Hand%s%d" % [FINGERS[f], k + 1], spread.rotated(axis, angle))


func aim(bone_name: String, child_name: String, toward: Vector3) -> void:
	var joint := bone(bone_name)
	var child := bone(child_name)
	if joint >= 0 and child >= 0:
		_point(joint, child, toward)


func bone(suffix: String) -> int:
	return Seated.bone(skeleton, suffix)


func at(joint: int) -> Vector3:
	return Seated.relative(skeleton, car) * skeleton.get_bone_global_pose(joint).origin


## Dois ossos até a ponta chegar ao alvo, com a junta do meio puxada para `pole`
## (braço e antebraço, coxa e canela).
func reach(arm: int, forearm: int, hand: int, wrist: Vector3, pole: Vector3) -> void:
	var shoulder := at(arm)
	var upper := shoulder.distance_to(at(forearm))
	var lower := at(forearm).distance_to(at(hand))
	var toward := wrist - shoulder
	var length := clampf(toward.length(), absf(upper - lower) + 0.01, upper + lower - 0.004)
	var along := toward.normalized()
	var bend := (pole - along * along.dot(pole)).normalized()
	var reach := (upper * upper - lower * lower + length * length) / (2.0 * length)
	var elbow := shoulder + along * reach + bend * sqrt(maxf(upper * upper - reach * reach, 0.0))
	_point(arm, forearm, elbow - shoulder)
	_point(forearm, hand, shoulder + along * length - at(forearm))


## Metade do giro do punho vai no antebraço, para a pele não torcer.
func _orient(prefix: String, side: float, forearm: int, hand: int, up: Vector3, palm: Vector3) -> void:
	var axis := (at(hand) - at(forearm)).normalized()
	var now := _palm(prefix, side)
	var wanted := palm - axis * axis.dot(palm)
	var current := now - axis * axis.dot(now)
	if wanted.length() > 0.05 and current.length() > 0.05:
		_turn(forearm, Basis(axis, current.normalized().signed_angle_to(wanted.normalized(), axis) * 0.6))
	var fingers := (at(bone(prefix + "HandMiddle1")) - at(hand)).normalized()
	var from := _frame(fingers, _palm(prefix, side))
	_turn(hand, _frame(up, palm) * from.inverse())


func _palm(prefix: String, side: float) -> Vector3:
	var wrist := at(bone(prefix + "Hand"))
	var along := at(bone(prefix + "HandMiddle1")) - wrist
	var across := at(bone(prefix + "HandIndex1")) - at(bone(prefix + "HandPinky1"))
	return along.cross(across).normalized() * -side


static func _frame(up: Vector3, palm: Vector3) -> Basis:
	var y := up.normalized()
	var z := (palm - y * y.dot(palm)).normalized()
	return Basis(y.cross(z), y, z)


func _point(joint: int, child: int, toward: Vector3) -> void:
	_turn(joint, Basis(Quaternion((at(child) - at(joint)).normalized(), toward.normalized())))


## Gira um osso por uma rotação dada no espaço do carro.
func _turn(joint: int, turn: Basis) -> void:
	var space := Seated.relative(skeleton, car).basis.orthonormalized()
	var current := skeleton.get_bone_global_pose(joint).basis.orthonormalized()
	var turned := space.inverse() * turn.orthonormalized() * space * current
	var parent := skeleton.get_bone_parent(joint)
	var above := Basis.IDENTITY if parent < 0 else skeleton.get_bone_global_pose(parent).basis.orthonormalized()
	skeleton.set_bone_pose_rotation(joint, (above.inverse() * turned).orthonormalized().get_rotation_quaternion())
