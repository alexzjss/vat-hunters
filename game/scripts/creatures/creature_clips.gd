extends RefCounted
## Clipes CC0 por cima da pose procedural das criaturas. Quem chama posa o
## esqueleto como antes e depois mistura o clipe só nos ossos que quiser.

const AnimClips := preload("res://scripts/anim_clips.gd")
const PREFIX := "mixamorig_"

var _clips := AnimClips.new()
var _skeleton: Skeleton3D
var _bones: Dictionary[String, int] = {}
var _target: Array[Quaternion] = []
var _hips_height := 1.0


## `holder` é o nó cujo espaço olha para -Z (o modelo ajustado é filho dele).
func bind(holder: Node3D, skeleton: Skeleton3D) -> bool:
	if skeleton == null:
		return false
	_skeleton = skeleton
	var fitted := skeleton.transform
	var ancestor := skeleton as Node3D
	while ancestor.get_parent() != holder:
		ancestor = ancestor.get_parent() as Node3D
		fitted = ancestor.transform * fitted
	var to_skeleton := fitted.basis.orthonormalized().inverse()
	for i in range(skeleton.get_bone_count()):
		var bone_name := skeleton.get_bone_name(i)
		if bone_name.begins_with(PREFIX):
			_bones[bone_name.trim_prefix(PREFIX)] = i
		_target.append(Quaternion.IDENTITY)
	if not _bones.has("Hips") or not _clips.setup(skeleton, _bones, to_skeleton):
		_bones.clear()
		return false
	var upright := to_skeleton.inverse()
	var hips := (upright * skeleton.get_bone_global_rest(_bones["Hips"]).origin).y
	var floor_at := hips
	for foot: String in ["LeftToeBase", "RightToeBase", "LeftFoot", "RightFoot"]:
		if _bones.has(foot):
			floor_at = minf(floor_at, (upright * skeleton.get_bone_global_rest(_bones[foot]).origin).y)
	_hips_height = maxf(0.1, (hips - floor_at) * fitted.basis.y.length())
	return true


func is_bound() -> bool:
	return not _bones.is_empty()


func length(clip: String) -> float:
	return _clips.length(clip)


## Mistura `clip` nos ossos cujo nome contém um dos trechos; devolve quanto o
## quadril sobe ou desce, em metros.
func overlay(clip: String, time: float, parts: Array, amount: float) -> float:
	if not is_bound() or amount <= 0.001:
		return 0.0
	_target.fill(Quaternion.IDENTITY)
	var hips := _clips.sample(clip, time, _target, 1.0)
	for bone_name: String in _bones:
		if not parts.any(func(part: String) -> bool: return bone_name.contains(part)):
			continue
		var bone := _bones[bone_name]
		var rest := _skeleton.get_bone_rest(bone).basis.get_rotation_quaternion()
		var posed := _skeleton.get_bone_pose_rotation(bone).normalized()
		_skeleton.set_bone_pose_rotation(bone, posed.slerp((rest * _target[bone]).normalized(), amount))
	return hips.y * _hips_height * amount
