extends RefCounted

## Os caçadores sentados no Maverick, usados pelo menu e pela chegada.

const HeroModel := preload("res://scripts/hero_model.gd")

## Centro do volante do Maverick e o raio do aro.
const WHEEL_AT := Vector3(-0.40, 0.93, -0.22)
const WHEEL_RADIUS := 0.17
## Quanto do olhar fica em cada osso: tronco, pescoço e cabeça.
const GAZE := {"Spine2": 0.3, "Neck": 0.3, "Head": 0.4}


## Senta o caçador `number` no carro (frente em -Z) e devolve o esqueleto, ou null.
static func seat(car: Node3D, number: int, hips_at: Vector3, driving: bool) -> Skeleton3D:
	var hunter := HeroModel.load_model("characters/hunter_%d" % number)
	if hunter == null:
		return null
	# O modelo olha para o lado; o mesmo giro que o jogo usa o põe de frente (-Z).
	if not HeroModel.fit(hunter, PI / 2.0, Vector3.AXIS_Y, 1.72, Vector3.ZERO):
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
	var hips := bone(skeleton, "Hips")
	if hips >= 0:
		var local := relative(skeleton, holder) * skeleton.get_bone_global_pose(hips).origin
		holder.position = hips_at - local
	# Mãos no volante; o carona descansa as dele sobre as coxas.
	for side: float in [-1.0, 1.0]:
		var prefix := "Left" if side < 0.0 else "Right"
		if driving:
			reach(car, skeleton, prefix, WHEEL_AT + Vector3(side * WHEEL_RADIUS, 0.03, 0.02), side)
			continue
		var thigh := bone(skeleton, prefix + "UpLeg")
		var knee := bone(skeleton, prefix + "Leg")
		if thigh >= 0 and knee >= 0:
			var at := at_car(car, skeleton, thigh).lerp(at_car(car, skeleton, knee), 0.6)
			reach(car, skeleton, prefix, at + Vector3(0, 0.09, 0), side)
	return skeleton


## Onde um osso está, no espaço do carro.
static func at_car(car: Node3D, skeleton: Skeleton3D, joint: int) -> Vector3:
	return relative(skeleton, car) * skeleton.get_bone_global_pose(joint).origin


## Leva a mão até `target` (espaço do carro), com o cotovelo para baixo e para fora.
static func reach(car: Node3D, skeleton: Skeleton3D, prefix: String, target: Vector3, side: float) -> void:
	var joints := []
	for part: String in ["Arm", "ForeArm", "Hand"]:
		var joint := bone(skeleton, prefix + part)
		if joint < 0:
			return
		joints.append(at_car(car, skeleton, joint))
	var shoulder: Vector3 = joints[0]
	var upper := shoulder.distance_to(joints[1])
	var lower: float = (joints[1] as Vector3).distance_to(joints[2])
	var to := target - shoulder
	var gap := clampf(to.length(), absf(upper - lower) + 0.01, upper + lower - 0.005)
	var along := to.normalized()
	var bend := clampf((upper * upper + gap * gap - lower * lower) / (2.0 * upper * gap), -1.0, 1.0)
	var hint := Vector3(side * 0.5, -1.0, 0.2)
	var out := (hint - along * hint.dot(along)).normalized()
	var elbow := shoulder + (along * bend + out * sqrt(1.0 - bend * bend)) * upper
	aim(car, skeleton, prefix + "Arm", prefix + "ForeArm", elbow - shoulder)
	aim(car, skeleton, prefix + "ForeArm", prefix + "Hand", shoulder + along * gap - elbow)


## As rotações de repouso dos ossos do olhar, para `gaze` partir sempre delas.
static func gaze_rest(skeleton: Skeleton3D) -> Dictionary:
	var rest := {}
	for name: String in GAZE:
		var joint := bone(skeleton, name)
		if joint >= 0:
			rest[joint] = skeleton.get_bone_pose_rotation(joint)
	return rest


## Vira a pessoa para `yaw` (positivo é a esquerda) e `pitch`, repartidos pela espinha.
## `body` falso mexe só pescoço e cabeça, para quem não pode largar o volante.
static func gaze(car: Node3D, skeleton: Skeleton3D, rest: Dictionary, yaw: float, pitch: float, body := true) -> void:
	for joint: int in rest:
		skeleton.set_bone_pose_rotation(joint, rest[joint])
	var space := relative(skeleton, car).basis.orthonormalized()
	for name: String in GAZE:
		var joint := bone(skeleton, name)
		if not rest.has(joint) or (not body and name == "Spine2"):
			continue
		var share: float = GAZE[name] if body else GAZE[name] / 0.7
		var turn := Basis(Vector3.UP, yaw * share) * Basis(Vector3.RIGHT, pitch * share)
		var current := skeleton.get_bone_global_pose(joint).basis.orthonormalized()
		var turned := space.inverse() * turn * space * current
		var parent := skeleton.get_bone_parent(joint)
		var above := Basis.IDENTITY if parent < 0 else skeleton.get_bone_global_pose(parent).basis.orthonormalized()
		skeleton.set_bone_pose_rotation(joint, (above.inverse() * turned).orthonormalized().get_rotation_quaternion())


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
