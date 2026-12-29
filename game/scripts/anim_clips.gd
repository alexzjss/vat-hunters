extends RefCounted
## Clipes CC0 (tools/build_hunter_anims.py) retargetados para um esqueleto mixamo.
## Guarda, por quadro, a mesma rotação local que character_animator usa em _target.

const PATH := "res://assets/animations/hunter_clips.json"

static var _data: Dictionary = {}

var _skeleton: Skeleton3D
var _to_skeleton := Basis.IDENTITY
## osso do alvo -> nome mixamo sem prefixo
var _names: Dictionary[int, String] = {}
var _order: PackedInt32Array = []
var _align: Dictionary[int, Quaternion] = {}
var _baked: Dictionary = {}


static func library() -> Dictionary:
	if _data.is_empty() and FileAccess.file_exists(PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_data = parsed
	return _data


func setup(skeleton: Skeleton3D, bones: Dictionary[String, int], character_to_skeleton: Basis) -> bool:
	if library().is_empty():
		return false
	_skeleton = skeleton
	_to_skeleton = character_to_skeleton
	for bone_name: String in bones:
		_names[bones[bone_name]] = bone_name
	for bone in range(skeleton.get_bone_count()):
		_order.append(bone)
	for bone in _order:
		var bone_name: String = _names.get(bone, "")
		var rest: Array = _data["rest"].get(bone_name, [])
		if rest.is_empty():
			continue
		if not bones.has(str(rest[0])):
			# Mão sem dedos (criaturas): acompanha o alinhamento do antebraço.
			var above := skeleton.get_bone_parent(bone)
			if bone_name.ends_with("Hand") and _align.has(above):
				_align[bone] = _align[above]
			continue
		var direction := _direction(bone, bones[str(rest[0])])
		var wanted := Vector3(rest[1][0], rest[1][1], rest[1][2]).normalized()
		if direction.is_zero_approx():
			continue
		# Dedos herdam a torção da mão antes de alinhar a própria direção.
		var twist := Quaternion.IDENTITY
		for side: String in ["Left", "Right"]:
			if bone_name.begins_with(side + "Hand") and bone_name != side + "Hand" and _align.has(bones[side + "Hand"]):
				twist = _align[bones[side + "Hand"]]
		_align[bone] = Quaternion((twist * direction).normalized(), wanted) * twist
		if bone_name in ["LeftHand", "RightHand"]:
			_align_palm(bones, bone_name.trim_suffix("Hand"), wanted)
	return true


func _direction(from: int, to: int) -> Vector3:
	var offset := _skeleton.get_bone_global_rest(to).origin - _skeleton.get_bone_global_rest(from).origin
	return (_to_skeleton.inverse() * offset).normalized()


## A biblioteca parte da pose T com a palma para baixo; a dos modelos varia.
## O antebraço leva metade da torção para a pele do punho não estrangular.
func _align_palm(bones: Dictionary[String, int], limb: String, wanted: Vector3) -> void:
	var hand := bones[limb + "Hand"]
	for digit: String in ["Index1", "Middle1", "Pinky1"]:
		if not bones.has(limb + "Hand" + digit):
			return
	var across := _direction(hand, bones[limb + "Hand" + "Index1"]) - _direction(hand, bones[limb + "Hand" + "Pinky1"])
	var side := -1.0 if limb == "Left" else 1.0
	var palm := _direction(hand, bones[limb + "Hand" + "Middle1"]).cross(across) * -side
	var turned := (_align[hand] * palm).slide(wanted)
	var down := Vector3.DOWN.slide(wanted)
	if turned.is_zero_approx() or down.is_zero_approx():
		return
	var angle := turned.normalized().signed_angle_to(down.normalized(), wanted)
	_align[hand] = Quaternion(wanted, angle) * _align[hand]
	var forearm := bones.get(limb + "ForeArm", -1) as int
	if _align.has(forearm):
		var axis := (_align[forearm] * _direction(forearm, hand)).normalized()
		_align[forearm] = Quaternion(axis, angle * 0.5) * _align[forearm]


func length(clip: String) -> float:
	return float(_data["clips"][clip]["length"])


## Escreve a pose do clipe em `target` com o peso dado e devolve o deslocamento
## do quadril, em frações da altura do quadril (espaço do personagem).
func sample(clip: String, time: float, target: Array[Quaternion], weight: float) -> Vector3:
	var info: Dictionary = _data["clips"][clip]
	if not _baked.has(clip):
		_baked[clip] = _bake(info)
	var frames: Array = _baked[clip]
	var count := frames.size()
	var total := float(info["length"])
	var at := fposmod(time, total) if info["loop"] else clampf(time, 0.0, total)
	var exact := at / total * (count - 1)
	var first := mini(int(exact), count - 2)
	var mix := exact - first
	var a: Array = frames[first]
	var b: Array = frames[first + 1]
	for bone: int in _names:
		var rotation: Quaternion = (a[bone] as Quaternion).slerp(b[bone], mix)
		target[bone] = target[bone].slerp(rotation, weight)
	var hips: Array = info["hips"]
	var i := first * 3
	return Vector3(hips[i], hips[i + 1], hips[i + 2]).lerp(
		Vector3(hips[i + 3], hips[i + 4], hips[i + 5]), mix)


func _bake(info: Dictionary) -> Array:
	var frames: Array = []
	var from_character := _to_skeleton.get_rotation_quaternion()
	var rests: Array[Quaternion] = []
	var rest_globals: Array[Quaternion] = []
	for bone in _order:
		rests.append(_skeleton.get_bone_rest(bone).basis.get_rotation_quaternion())
		rest_globals.append(_skeleton.get_bone_global_rest(bone).basis.get_rotation_quaternion())
	for f in int(info["frames"]):
		var globals: Array[Quaternion] = []
		var locals: Array[Quaternion] = []
		for bone in _order:
			var parent := _skeleton.get_bone_parent(bone)
			var parent_global := Quaternion.IDENTITY
			if parent >= 0:
				parent_global = globals[parent]
			var global := parent_global * rests[bone]
			var values: Array = info["bones"].get(_names.get(bone, ""), [])
			if not values.is_empty():
				var i := f * 4
				var delta := Quaternion(values[i], values[i + 1], values[i + 2], values[i + 3]).normalized()
				delta = from_character * delta * from_character.inverse()
				var align: Quaternion = _align.get(bone, Quaternion.IDENTITY)
				align = from_character * align * from_character.inverse()
				global = delta * align * rest_globals[bone]
			globals.append(global.normalized())
			locals.append((rests[bone].inverse() * parent_global.inverse() * global).normalized())
		frames.append(locals)
	return frames
