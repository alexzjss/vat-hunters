extends RefCounted

## Os caçadores sentados no Maverick, usados pelo menu e pela chegada.

const HeroModel := preload("res://scripts/hero_model.gd")

## Onde o quadril de cada um assenta no banco, e o volante do carro.
const DRIVER_HIPS := Vector3(-0.37, 0.63, 0.07)
const PASSENGER_HIPS := Vector3(0.37, 0.63, 0.07)
## Centro, raio do aro e grossura do aro, medidos na malha do carro.
const WHEEL := Vector3(-0.370, 1.0425, -0.2055)
const WHEEL_UP := Vector3(0.0, 0.891, -0.454)
const WHEEL_RADIUS := 0.1685
## Distância do eixo do aro ao meio dos dedos que o envolvem.
const GRIP := 0.026
## Quanto do olhar fica em cada osso: tronco, pescoço e cabeça.
const GAZE := {"Spine2": 0.3, "Neck": 0.3, "Head": 0.4}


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
		aim(car, skeleton, prefix + "ForeArm", prefix + "Hand", Vector3(-side * 0.14, 0.18, -1.0))
	var hips := bone(skeleton, "Hips")
	if hips >= 0:
		var local := relative(skeleton, holder) * skeleton.get_bone_global_pose(hips).origin
		holder.position = hips_at - local
	if driving:
		_hold_wheel(car, skeleton)
		return skeleton
	# O carona descansa as mãos sobre as coxas.
	for side: float in [-1.0, 1.0]:
		var prefix := "Left" if side < 0.0 else "Right"
		var thigh := bone(skeleton, prefix + "UpLeg")
		var knee := bone(skeleton, prefix + "Leg")
		if thigh >= 0 and knee >= 0:
			var at := at_car(car, skeleton, thigh).lerp(at_car(car, skeleton, knee), 0.6)
			reach(car, skeleton, prefix, at + Vector3(0, 0.09, 0), side)
	return skeleton


## As duas mãos fechadas no volante, perto das dez e das duas. A palma encosta por
## fora do aro, os dedos dão a volta pela frente até por dentro e o polegar abraça pelo
## lado de quem dirige. Cada junta mira um ponto do círculo em volta do próprio aro.
static func _hold_wheel(car: Node3D, skeleton: Skeleton3D) -> void:
	var pose: RefCounted = load("res://scripts/cinematics/hand_pose.gd").new(car, skeleton)
	var back := Vector3.RIGHT.cross(WHEEL_UP).normalized()
	for side: float in [-1.0, 1.0]:
		var prefix := "Left" if side < 0.0 else "Right"
		var middle: int = pose.bone(prefix + "HandMiddle1")
		if middle < 0:
			continue
		var clock := 1.2
		var out := Vector3(side * sin(clock), 0, 0) + WHEEL_UP * cos(clock)
		var along := Vector3(-side * cos(clock), 0, 0) + WHEEL_UP * sin(clock)
		var up := -back + along * 0.45 + Vector3(0, 0.1, 0)
		var palm := -out
		var knuckle := _around(side, clock, 0.3)
		var wrist := knuckle - up.normalized() * 0.085 + out * 0.01
		# O pulso é corrigido até o nó do dedo médio assentar no aro.
		for i in range(4):
			pose.place(prefix, side, wrist, up, palm, Vector3(side, -0.9, 0.25))
			wrist += knuckle - pose.at(middle)
		for f in range(4):
			var finger: String = prefix + "Hand" + ["Index", "Middle", "Ring", "Pinky"][f]
			var turn := clock + (f - 1.3) * 0.115
			var angles := [-0.85, -1.85, -2.65]
			for k in range(3):
				var joint: int = pose.bone(finger + str(k + 1))
				if joint >= 0:
					pose.aim(finger + str(k + 1), finger + str(k + 2), _around(side, turn, angles[k]) - pose.at(joint))
		var thumb := prefix + "HandThumb"
		var steps := [[clock - 0.34, 1.0], [clock - 0.36, 1.9], [clock - 0.34, 2.8]]
		for k in range(3):
			var joint: int = pose.bone(thumb + str(k + 1))
			if joint >= 0:
				pose.aim(thumb + str(k + 1), thumb + str(k + 2), _around(side, steps[k][0], steps[k][1]) - pose.at(joint))


## Ponto em volta do aro: `clock` é a hora no volante (0 no alto) e `angle`, a volta no
## tubo (0 por fora, +90° do lado do motorista, -90° pela frente).
static func _around(side: float, clock: float, angle: float) -> Vector3:
	var back := Vector3.RIGHT.cross(WHEEL_UP).normalized()
	var out := Vector3(side * sin(clock), 0, 0) + WHEEL_UP * cos(clock)
	return WHEEL + out * WHEEL_RADIUS + (out * cos(angle) + back * sin(angle)) * GRIP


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
