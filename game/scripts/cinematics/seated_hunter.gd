extends RefCounted

## Os caçadores sentados no Maverick, usados pelo menu e pela chegada.

const HeroModel := preload("res://scripts/hero_model.gd")

## Onde o quadril de cada um assenta no banco, e o volante do carro.
const DRIVER_HIPS := Vector3(-0.37, 0.63, 0.07)
const PASSENGER_HIPS := Vector3(0.37, 0.63, 0.07)
const WHEEL := Vector3(-0.372, 1.05, -0.195)
const WHEEL_UP := Vector3(0.0, 0.891, -0.454)
const WHEEL_RADIUS := 0.172


## Senta o caçador `number` no carro (frente em -Z) e devolve o esqueleto, ou null.
static func seat(car: Node3D, number: int, hips_at: Vector3, driving: bool) -> Skeleton3D:
	var hunter := HeroModel.load_model("characters/hunter_%d" % number)
	if hunter == null:
		return null
	# O modelo olha para o lado; o mesmo giro que o jogo usa o põe de frente (-Z).
	if not HeroModel.fit(hunter, PI / 2.0, Vector3.AXIS_Y, 1.68, Vector3.ZERO):
		hunter.free()
		return null
	var holder := Node3D.new()
	car.add_child(holder)
	holder.add_child(hunter)
	var skeletons := hunter.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return null
	var skeleton := skeletons[0] as Skeleton3D
	for side: float in [-1.0, 1.0]:
		var prefix := "Left" if side < 0.0 else "Right"
		# Direções no espaço do carro: -Z é a frente, -X a esquerda do motorista.
		aim(car, skeleton, prefix + "UpLeg", prefix + "Leg", Vector3(side * 0.12, -0.08, -1.0))
		aim(car, skeleton, prefix + "Leg", prefix + "Foot", Vector3(0, -0.8, -0.6))
		aim(car, skeleton, prefix + "Arm", prefix + "ForeArm", Vector3(side * 0.18, -0.85, -0.35))
		var forearm := Vector3(-side * 0.14, 0.18, -1.0) if driving else Vector3(-side * 0.25, -0.1, -1.0)
		aim(car, skeleton, prefix + "ForeArm", prefix + "Hand", forearm)
	var hips := bone(skeleton, "Hips")
	if hips >= 0:
		var local := relative(skeleton, holder) * skeleton.get_bone_global_pose(hips).origin
		holder.position = hips_at - local
	if driving:
		_hold_wheel(car, skeleton)
	return skeleton


## As duas mãos no volante, às dez e às duas, com os dedos em volta do aro.
static func _hold_wheel(car: Node3D, skeleton: Skeleton3D) -> void:
	var pose: RefCounted = load("res://scripts/cinematics/hand_pose.gd").new(car, skeleton)
	for side: float in [-1.0, 1.0]:
		var prefix := "Left" if side < 0.0 else "Right"
		var rim := WHEEL + (Vector3(side * sin(1.15), 0, 0) + WHEEL_UP * cos(1.15)) * WHEEL_RADIUS
		var up := Vector3(-side * 0.35, 0.55, -0.75)
		var palm := Vector3(-side, -0.1, 0.0)
		var wrist := rim + Vector3(side * 0.035, -0.04, 0.065)
		pose.place(prefix, side, wrist, up, palm, Vector3(side, -0.8, 0.3))
		pose.curl(prefix, side, up, palm, [0.6, 0.85, 0.7], 0.06)
		pose.aim(prefix + "HandThumb1", prefix + "HandThumb2", Vector3(-side * 0.35, 0.75, -0.45))
		pose.aim(prefix + "HandThumb2", prefix + "HandThumb3", Vector3(-side * 0.5, 0.45, -0.7))
		pose.aim(prefix + "HandThumb3", prefix + "HandThumb4", Vector3(-side * 0.55, 0.1, -0.8))


static func bone(skeleton: Skeleton3D, suffix: String) -> int:
	for i in range(skeleton.get_bone_count()):
		var bone_name := skeleton.get_bone_name(i)
		if bone_name.ends_with("_" + suffix) or bone_name.ends_with(":" + suffix) or bone_name == suffix:
			return i
	return -1


static func relative(node: Node3D, ancestor: Node3D) -> Transform3D:
	var result := Transform3D.IDENTITY
	var current := node
	while current != null and current != ancestor:
		result = current.transform * result
		current = current.get_parent() as Node3D
	return result


## Gira o osso até que ele aponte para `toward`, dado no espaço do carro.
static func aim(car: Node3D, skeleton: Skeleton3D, bone_name: String, child_name: String, toward: Vector3) -> void:
	var joint := bone(skeleton, bone_name)
	var child := bone(skeleton, child_name)
	if joint < 0 or child < 0:
		return
	var space := relative(skeleton, car).basis.orthonormalized()
	var from := (skeleton.get_bone_global_pose(child).origin - skeleton.get_bone_global_pose(joint).origin).normalized()
	var to := (space.inverse() * toward).normalized()
	var turned := Basis(Quaternion(from, to)) * skeleton.get_bone_global_pose(joint).basis.orthonormalized()
	var parent := skeleton.get_bone_parent(joint)
	var parent_basis := Basis.IDENTITY if parent < 0 else skeleton.get_bone_global_pose(parent).basis.orthonormalized()
	skeleton.set_bone_pose_rotation(joint, (parent_basis.inverse() * turned).orthonormalized().get_rotation_quaternion())
