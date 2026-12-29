## Animação dos moradores sobre o esqueleto "mixamo" do MakeHuman, em pose de A.
## As rotações são dadas nos eixos da figura (frente -Z), então não dependem de
## como o arquivo orienta os ossos.
extends RefCounted

const PREFIX := "mixamorig_"

var skeleton: Skeleton3D
var _bones: Dictionary[String, int] = {}
var _to_figure := Quaternion.IDENTITY
var _arms: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _clock := 0.0
var _phase := 0.0
var _gait := 0.0


func bind(model: Node3D, figure: Node3D, seed_value: int) -> bool:
	for found: Skeleton3D in model.find_children("*", "Skeleton3D", true, false):
		if found.find_bone(PREFIX + "Hips") >= 0:
			skeleton = found
	if skeleton == null:
		return false
	for i in range(skeleton.get_bone_count()):
		_bones[skeleton.get_bone_name(i).trim_prefix(PREFIX)] = i
	var chain := Transform3D.IDENTITY
	var node: Node3D = skeleton
	while node != figure:
		chain = node.transform * chain
		node = node.get_parent_node_3d()
	_to_figure = chain.basis.orthonormalized().get_rotation_quaternion()
	for side in range(2):
		var limb := "Left" if side == 0 else "Right"
		var shoulder := chain * skeleton.get_bone_global_rest(_bones[limb + "Arm"]).origin
		var elbow := chain * skeleton.get_bone_global_rest(_bones[limb + "ForeArm"]).origin
		var hang := Vector3(signf(shoulder.x) * 0.14, -1.0, 0.0).normalized()
		_arms[side] = Quaternion((elbow - shoulder).normalized(), hang)
	# Cada um respira no seu tempo.
	_clock = seed_value * 1.7
	return true


## speed em m/s.
func animate(delta: float, speed: float) -> void:
	if skeleton == null:
		return
	_clock += delta
	_phase += delta * speed * 3.6
	_gait = lerpf(_gait, clampf(speed / 1.8, 0.0, 1.0), 1.0 - exp(-8.0 * delta))
	var step := sin(_phase)
	var breath := sin(_clock * 1.7) * 0.02
	for side in range(2):
		var limb := "Left" if side == 0 else "Right"
		var way := 1.0 if side == 0 else -1.0
		var swing := Quaternion(Vector3.RIGHT, -step * way * 0.42 * _gait + breath)
		_turn(limb + "Arm", swing * _arms[side])
		_turn(limb + "ForeArm", Quaternion((_arms[side].inverse() * Vector3.RIGHT).normalized(), 0.16 + 0.2 * _gait))
		var thigh := step * way * 0.48 * _gait
		var knee := maxf(0.0, cos(_phase) * way) * 0.75 * _gait
		_turn(limb + "UpLeg", Quaternion(Vector3.RIGHT, thigh))
		_turn(limb + "Leg", Quaternion(Vector3.RIGHT, -knee))
		_turn(limb + "Foot", Quaternion(Vector3.RIGHT, (knee - thigh) * 0.6))
	_turn("Spine1", Quaternion(Vector3.RIGHT, -0.04 * _gait + breath))
	_turn("Head", Quaternion(Vector3.UP, sin(_clock * 0.37) * 0.22 * (1.0 - _gait)))


func _turn(bone: String, in_figure: Quaternion) -> void:
	var i: int = _bones.get(bone, -1)
	if i < 0:
		return
	var swing := _to_figure.inverse() * in_figure * _to_figure
	var frame := skeleton.get_bone_global_rest(i).basis.orthonormalized().get_rotation_quaternion()
	var rest := skeleton.get_bone_rest(i).basis.orthonormalized().get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(i, (rest * (frame.inverse() * swing * frame)).normalized())
