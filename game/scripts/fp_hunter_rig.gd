extends RefCounted

const HERO := preload("res://scripts/hero_model.gd")
const SCALE := 1.82
const PREFIX := "mixamorig_"
const DIGITS := ["Thumb", "Index", "Middle", "Ring", "Pinky"]

class Grip extends RefCounted:
	var arm: Skeleton3D
	var side: String
	var shoulder_bone: int
	var upper: int
	var elbow: int
	var wrist: int
	var palm_rest: Transform3D
	var palm_to_wrist: Basis
	var arm_rest: Transform3D
	var elbow_rest: Transform3D
	var wrist_rest: Transform3D
	var anchor: Vector3
	var inward: Vector3
	var across: Vector3
	var depth: float
	var digit_curls: Array[Vector3] = []
	var thumb_spread := Vector2.ZERO
	var shoulder_at: Vector3
	var elbow_pole: Vector3
	var fingers: Array[PackedInt32Array] = []
	var curl_axes: Array[PackedVector3Array] = []

	func _init(rig: Skeleton3D, limb: String, contact: Vector3, normal: Vector3, rail: Vector3,
			clearance: float, curl: Vector3) -> void:
		arm = rig
		side = limb
		anchor = contact
		inward = normal.normalized()
		across = rail.slide(inward).normalized()
		depth = clearance
		for weight: float in [0.52, 1.0, 1.0, 1.0, 1.0]:
			digit_curls.append(curl * weight)
		var sign_side := 1.0 if side == "Right" else -1.0
		shoulder_at = Vector3(sign_side * 0.235, -0.41, 0.04)
		elbow_pole = Vector3(sign_side * 0.5, -0.44, -0.16)
		shoulder_bone = arm.find_bone(PREFIX + side + "Shoulder")
		upper = arm.find_bone(PREFIX + side + "Arm")
		elbow = arm.find_bone(PREFIX + side + "ForeArm")
		wrist = arm.find_bone(PREFIX + side + "Hand")
		arm_rest = arm.get_bone_global_rest(upper)
		elbow_rest = arm.get_bone_global_rest(elbow)
		wrist_rest = arm.get_bone_global_rest(wrist)
		var index := _knuckle("Index")
		var middle := _knuckle("Middle")
		var pinky := _knuckle("Pinky")
		var palm_forward := (middle - wrist_rest.origin).normalized()
		var palm_across := (index - pinky).slide(palm_forward).normalized()
		var rest_basis := Basis(palm_forward, palm_across, palm_forward.cross(palm_across))
		palm_rest = Transform3D(rest_basis, wrist_rest.origin.lerp((index + middle + pinky) / 3.0, 0.52))
		palm_to_wrist = rest_basis.inverse() * wrist_rest.basis
		var palm_inward := rest_basis.z * (-1.0 if side == "Right" else 1.0)
		for digit: String in DIGITS:
			var flex_toward := (palm_inward - palm_across * 0.65).normalized() if digit == "Thumb" else palm_inward
			var joints := PackedInt32Array()
			var axes := PackedVector3Array()
			for segment in range(1, 4):
				var joint := arm.find_bone(PREFIX + side + "Hand" + digit + str(segment))
				var tip := arm.find_bone(PREFIX + side + "Hand" + digit + str(segment + 1))
				var rest := arm.get_bone_global_rest(joint)
				var direction := arm.get_bone_global_rest(tip).origin - rest.origin
				joints.append(joint)
				axes.append((rest.basis.inverse() * direction.cross(flex_toward)).normalized())
			fingers.append(joints)
			curl_axes.append(axes)

	func _knuckle(digit: String) -> Vector3:
		return arm.get_bone_global_rest(arm.find_bone(PREFIX + side + "Hand" + digit + "1")).origin

	func palm_position() -> Vector3:
		var rest_offset := wrist_rest.affine_inverse() * palm_rest.origin
		return arm.to_global(arm.get_bone_global_pose(wrist) * rest_offset)

	func fit(curl: Array[Vector3], spread: Vector2, shoulder: Vector3, pole: Vector3) -> void:
		digit_curls = curl
		thumb_spread = spread
		shoulder_at = shoulder
		elbow_pole = pole

	func pose(view: Node3D, release := 0.0) -> void:
		var sign_side := 1.0 if side == "Right" else -1.0
		var forward := across.cross(inward) * -sign_side
		var palm_basis := Basis(forward, across, forward.cross(across))
		var hand_basis := palm_basis * palm_to_wrist
		var palm_center := (anchor - inward * depth) / SCALE
		var hand_at := palm_center + palm_basis * (palm_rest.basis.inverse() * (wrist_rest.origin - palm_rest.origin))
		var shoulder := arm.to_local(view.to_global(shoulder_at))
		var pole := arm.to_local(view.to_global(elbow_pole))
		var upper_length := arm_rest.origin.distance_to(elbow_rest.origin)
		var fore_length := elbow_rest.origin.distance_to(wrist_rest.origin)
		var direction := shoulder.direction_to(hand_at)
		var reach := clampf(shoulder.distance_to(hand_at), absf(upper_length - fore_length) + 0.002, upper_length + fore_length - 0.002)
		shoulder = hand_at - direction * reach
		var projection := (upper_length * upper_length - fore_length * fore_length + reach * reach) / (2.0 * reach)
		var bend := (pole - shoulder).slide(direction).normalized()
		var elbow_at := shoulder + direction * projection + bend * sqrt(maxf(0.0, upper_length * upper_length - projection * projection))
		var upper_rest_direction := arm_rest.origin.direction_to(elbow_rest.origin)
		var upper_basis := Basis(Quaternion(upper_rest_direction, shoulder.direction_to(elbow_at))) * arm_rest.basis
		var fore_rest_direction := elbow_rest.origin.direction_to(wrist_rest.origin)
		var hand_delta := hand_basis * wrist_rest.basis.inverse()
		var fore_basis := Basis(Quaternion(hand_delta * fore_rest_direction, elbow_at.direction_to(hand_at))) * hand_delta * elbow_rest.basis
		var shoulder_rest := arm.get_bone_global_rest(shoulder_bone)
		arm.set_bone_global_pose(shoulder_bone, Transform3D(upper_basis * arm_rest.basis.inverse() * shoulder_rest.basis,
			shoulder + upper_basis * (arm_rest.affine_inverse() * shoulder_rest.origin)))
		arm.set_bone_global_pose(upper, Transform3D(upper_basis, shoulder))
		arm.set_bone_global_pose(elbow, Transform3D(fore_basis, elbow_at))
		arm.set_bone_global_pose(wrist, Transform3D(hand_basis, hand_at))
		for digit in fingers.size():
			for segment in range(3):
				var joint := fingers[digit][segment]
				var rest := arm.get_bone_rest(joint).basis.get_rotation_quaternion()
				var axis := curl_axes[digit][segment]
				if not axis.is_zero_approx():
					var angle := deg_to_rad(digit_curls[digit][segment] * (1.0 - release))
					var spread := Quaternion.IDENTITY
					if digit == 0 and segment == 0:
						var to_local := arm.get_bone_global_rest(joint).basis.inverse()
						var turn := thumb_spread * sign_side
						spread = Quaternion((to_local * palm_rest.basis.z).normalized(), deg_to_rad(turn.x)) \
							* Quaternion((to_local * palm_rest.basis.x).normalized(), deg_to_rad(turn.y))
					arm.set_bone_pose_rotation(joint, rest * spread * Quaternion(axis, angle))


var _model: Node3D
var _source: Skeleton3D
var _arm_meshes: Dictionary[String, ArrayMesh] = {}
var _skin: Skin


func load_character(asset: String) -> bool:
	if asset.is_empty():
		return false
	_model = HERO.load_model(asset)
	if _model == null:
		return false
	_source = _model.find_child("Skeleton3D", true, false) as Skeleton3D
	if _source == null or _source.find_bone(PREFIX + "RightHandMiddle4") < 0 or _source.find_bone(PREFIX + "LeftHandMiddle4") < 0:
		return false
	var mesh := _source.find_children("*", "MeshInstance3D", false, false)
	if mesh.is_empty():
		return false
	var skinned := mesh[0] as MeshInstance3D
	_skin = skinned.skin
	if _skin == null:
		return false
	for side: String in ["Left", "Right"]:
		var arm_mesh := _isolate_arm(skinned, side)
		if arm_mesh.get_surface_count() == 0:
			return false
		_arm_meshes[side] = arm_mesh
	return true


func mount(parent: Node3D, side: String, contact: Vector3, normal: Vector3, rail: Vector3,
		clearance: float, curl: Vector3) -> Grip:
	var rig := Skeleton3D.new()
	rig.name = side + "Arm"
	rig.scale = Vector3.ONE * SCALE
	for bone in range(_source.get_bone_count()):
		rig.add_bone(_source.get_bone_name(bone))
		rig.set_bone_parent(bone, _source.get_bone_parent(bone))
		rig.set_bone_rest(bone, _source.get_bone_rest(bone))
	rig.reset_bone_poses()
	var skin_mesh := MeshInstance3D.new()
	skin_mesh.mesh = _arm_meshes[side]
	skin_mesh.skin = _skin
	skin_mesh.skeleton = NodePath("..")
	skin_mesh.layers = 2
	skin_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(skin_mesh)
	parent.add_child(rig)
	return Grip.new(rig, side, contact, normal, rail, clearance, curl)


func release_source() -> void:
	if is_instance_valid(_model):
		_model.free()
	_model = null
	_source = null


func _isolate_arm(source: MeshInstance3D, side: String) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var allowed := PackedByteArray()
	allowed.resize(_skin.get_bind_count())
	for bind in allowed.size():
		var name := String(_skin.get_bind_name(bind))
		if name.is_empty() and _skin.get_bind_bone(bind) >= 0:
			name = _source.get_bone_name(_skin.get_bind_bone(bind))
		allowed[bind] = int(name == PREFIX + side + "Arm" or name == PREFIX + side + "ForeArm" or name.begins_with(PREFIX + side + "Hand"))
	for surface in range(source.mesh.get_surface_count()):
		var arrays := source.mesh.surface_get_arrays(surface)
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var triangles: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var accepted := PackedByteArray()
		accepted.resize(vertices.size())
		var influences := bones.size() / vertices.size()
		for vertex in vertices.size():
			var weight := 0.0
			for influence in influences:
				var i := vertex * influences + influence
				weight += weights[i] * allowed[bones[i]]
			accepted[vertex] = int(weight > 0.58)
			if accepted[vertex] != 0:
				for influence in influences:
					var i := vertex * influences + influence
					weights[i] = weights[i] / weight if allowed[bones[i]] != 0 else 0.0
		var arm_indices := PackedInt32Array()
		for t in range(0, triangles.size(), 3):
			var a := triangles[t]
			var b := triangles[t + 1]
			var c := triangles[t + 2]
			if accepted[a] and accepted[b] and accepted[c]:
				arm_indices.append(a)
				arm_indices.append(b)
				arm_indices.append(c)
		if arm_indices.is_empty():
			continue
		arrays[Mesh.ARRAY_INDEX] = arm_indices
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		var flags := Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS if influences == 8 else 0
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
		mesh.surface_set_material(mesh.get_surface_count() - 1, source.get_active_material(surface))
	return mesh
