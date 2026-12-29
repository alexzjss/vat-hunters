extends RefCounted

## As mãos do carona no mapa: palmas e dedos atrás da folha, polegar contornando a
## borda e apertando a frente. Na primeira pessoa só os braços importam, então o corpo
## é trazido para perto do papel enquanto ele está aberto.

const Seated := preload("res://scripts/cinematics/seated_hunter.gd")
const HandPose := preload("res://scripts/cinematics/hand_pose.gd")

## Meio dos ombros em relação ao centro do mapa.
const SHOULDERS := Vector3(0.0, -0.24, 0.3)
## Onde o polegar contorna a borda, de cima (0) para baixo (1).
const GRIP_V := 0.74

var _car: Node3D
var _skeleton: Skeleton3D
var _body: Node3D
var _home := Vector3.ZERO
var _rest: Array[Quaternion] = []
var _pose: HandPose


func setup(car: Node3D, skeleton: Skeleton3D, body: Node3D) -> void:
	_car = car
	_skeleton = skeleton
	_body = body
	_home = body.position
	_pose = HandPose.new(car, skeleton)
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
	var middle := (_pose.at(_bone("LeftArm")) + _pose.at(_bone("RightArm"))) * 0.5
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
	var thumb := _bone(prefix + "HandThumb1")
	if thumb < 0:
		return
	# Dedos para cima e um pouco para dentro; a palma olha para quem lê, por trás da folha.
	var up := Vector3(-side * 0.42, 0.9, -0.08).normalized()
	var palm := Vector3(side * 0.12, -0.05, 1.0)
	palm = (palm - up * up.dot(palm)).normalized()
	# A base do polegar fica logo fora da borda e atrás do papel.
	var base := edge + Vector3(side * 0.012, -0.012, -0.022)
	var wrist := base - up * 0.04 - Vector3(side * 0.028, 0, 0)
	var pole := Vector3(side * 0.7, -1.0, 0.25)
	# Duas passadas: a segunda corrige o pulso pela posição real do polegar.
	for pass_index in range(2):
		_pose.place(prefix, side, wrist, up, palm, pole)
		wrist += base - _pose.at(thumb)
	_pose.place(prefix, side, wrist, up, palm, pole)
	# Dedos abertos em leque no verso, dobrando de leve contra o papel.
	_pose.curl(prefix, side, up, palm, [0.11, 0.07, 0.07])
	# O polegar sai para fora, passa pela borda e deita sobre a frente.
	var out := Vector3(side, 0, 0)
	var front := Vector3(0, 0, 1)
	_pose.aim(prefix + "HandThumb1", prefix + "HandThumb2", out * 0.15 + up * 0.45 + front * 0.9)
	_pose.aim(prefix + "HandThumb2", prefix + "HandThumb3", -out * 0.55 + up * 0.65 + front * 0.45)
	_pose.aim(prefix + "HandThumb3", prefix + "HandThumb4", -out * 0.75 + up * 0.65 - front * 0.12)


func _bone(suffix: String) -> int:
	return Seated.bone(_skeleton, suffix)
