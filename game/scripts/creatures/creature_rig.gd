extends RefCounted

## Poses das criaturas sobre o esqueleto feito no Blender (ossos mixamorig_).
## O modelo olha para +X: "frente" gira em +Z e "giro" em +Y, em radianos a partir
## do repouso.

const PREFIX := "mixamorig_"

var skeleton: Skeleton3D
var _bones: Dictionary[String, int] = {}


func bind(model: Node) -> bool:
	for found: Skeleton3D in model.find_children("*", "Skeleton3D", true, false):
		if found.find_bone(PREFIX + "Hips") >= 0:
			skeleton = found
	if skeleton == null:
		return false
	for i in range(skeleton.get_bone_count()):
		_bones[skeleton.get_bone_name(i).trim_prefix(PREFIX)] = i
	return true


## `forward` leva a ponta de um membro caído para a frente; num osso que sobe
## (coluna, cabeça), o sinal negativo é que inclina para a frente.
func turn(bone: String, forward: float, yaw := 0.0, roll := 0.0) -> void:
	var i: int = _bones.get(bone, -1)
	if i < 0:
		return
	var frame := skeleton.get_bone_global_rest(i).basis.get_rotation_quaternion()
	var swing := Quaternion(Vector3.UP, yaw) * Quaternion(Vector3.RIGHT, roll) * Quaternion(Vector3.BACK, forward)
	var rest := skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(i, rest * (frame.inverse() * swing * frame))


## phase: ciclo da passada · gait: 0 parado a 1 correndo · strike e crouch: 0 a 1.
func walk(phase: float, gait: float, strike: float, crouch: float) -> void:
	var breath := sin(phase * 0.5) * 0.04
	for side: float in [-1.0, 1.0]:
		var limb := "Left" if side < 0.0 else "Right"
		var step := sin(phase) * side
		var lift := maxf(0.0, cos(phase) * side)
		turn(limb + "UpLeg", step * gait * 0.6 + crouch * 0.9)
		turn(limb + "Leg", -lift * gait * 0.9 - crouch * 1.5)
		turn(limb + "Foot", lift * gait * 0.3 + crouch * 0.6)
		turn(limb + "Arm", -step * gait * 0.5 + strike * 1.5 + crouch * 0.4 + breath)
		turn(limb + "ForeArm", gait * 0.25 + strike * 0.35 + crouch * 0.3)
		turn(limb + "Hand", -strike * 0.4 + breath)
	turn("Spine", -crouch * 0.35 - strike * 0.2, sin(phase) * gait * 0.08)
	turn("Spine1", -crouch * 0.25 - strike * 0.15 + breath)
	turn("Neck", crouch * 0.3 + strike * 0.2)
