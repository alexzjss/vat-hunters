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
