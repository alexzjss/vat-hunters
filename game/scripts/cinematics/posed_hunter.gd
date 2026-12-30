extends RefCounted

## Os caçadores do lado de fora do Maverick, no menu: um encostado na porta de braços
## cruzados, o outro sentado no capô. Posições no espaço do carro (-Z é a frente).

const HeroModel := preload("res://scripts/hero_model.gd")
const Seated := preload("res://scripts/cinematics/seated_hunter.gd")
const HandPose := preload("res://scripts/cinematics/hand_pose.gd")

var holder: Node3D
var skeleton: Skeleton3D
var _car: Node3D
var _pose: HandPose
var _hips := Vector3.ZERO
## Quadril em relação ao nó, na pose de descanso.
var _root := Vector3.ZERO
## A pose parada do menu, em dados (espaço do carro).
var idle := {}
var _ahead := Vector3.FORWARD
var _right := Vector3.RIGHT
var _rest := {}


static func leaning(car: Node3D, number := 1) -> RefCounted:
	var hunter: RefCounted = load("res://scripts/cinematics/posed_hunter.gd").new()
	if not hunter._load(car, number):
		return null
	hunter.idle = hunter._lean()
	hunter.apply(hunter.idle)
	return hunter


static func sitting(car: Node3D, number := 2) -> RefCounted:
	var hunter: RefCounted = load("res://scripts/cinematics/posed_hunter.gd").new()
	if not hunter._load(car, number):
		return null
	hunter.idle = hunter._sit()
	hunter.apply(hunter.idle)
	return hunter


## Deixa a pessoa no lugar quando o carro sai: as poses passam a valer em `ground`.
func stay(ground: Node3D) -> void:
	holder.reparent(ground, false)
	_car = ground
	_pose = HandPose.new(ground, skeleton)


## Põe o corpo numa pose: quadril, giro, tronco, pés e mãos, tudo no espaço do carro.
func apply(pose: Dictionary) -> void:
	skeleton.reset_bone_poses()
	_rest.clear()
	holder.rotation.y = pose.yaw
	holder.position = (pose.hips as Vector3) - holder.basis * _root
	_ahead = Basis(Vector3.UP, pose.yaw) * Vector3.FORWARD
	_right = _ahead.cross(Vector3.UP)
	_spine(pose.back, pose.side, pose.chin)
	_ground(pose)
	_leg("Right", pose.ankle_r, pose.knee_r, pose.toe_r)
	_leg("Left", pose.ankle_l, pose.knee_l, pose.toe_l)
	var curl: float = pose.curl
	_arm("Right", pose.wrist_r, pose.hand_r, pose.palm_r, pose.elbow_r, [curl, curl * 1.3, curl])
	_arm("Left", pose.wrist_l, pose.hand_l, pose.palm_l, pose.elbow_l, [curl, curl * 1.3, curl])
	_keep()


## Meio do caminho entre duas poses.
static func blend(from: Dictionary, to: Dictionary, k: float) -> Dictionary:
	if k <= 0.0:
		return from
	var out := {}
	for name: String in from:
		var a: Variant = from[name]
		var b: Variant = to.get(name, a)
		if name == "yaw":
			out[name] = lerp_angle(a, b, k)
		elif a is Vector3:
			out[name] = (a as Vector3).lerp(b, k)
		else:
			out[name] = lerpf(a, b, k)
	return out


## Um ponto dado como [direita, cima, frente] do quadril, na pose parada.
func point(local: Vector3) -> Vector3:
	return (idle.hips as Vector3) + turn(local)


## Uma direção dada como [direita, cima, frente] do corpo, na pose parada.
func turn(local: Vector3) -> Vector3:
	var ahead := Basis(Vector3.UP, idle.yaw) * Vector3.FORWARD
	return ahead.cross(Vector3.UP) * local.x + Vector3.UP * local.y + ahead * local.z


## Onde está o meio da mão, no espaço do carro.
func hand(prefix: String) -> Vector3:
	var wrist: Vector3 = _pose.at(_pose.bone(prefix + "Hand"))
	return wrist.lerp(_pose.at(_pose.bone(prefix + "HandMiddle1")), 0.8)


## Baixa o corpo até os pés apoiados alcançarem o chão, sem flutuar.
func _ground(pose: Dictionary) -> void:
	var drop := 0.0
	for side: Array in [["Right", pose.ankle_r], ["Left", pose.ankle_l]]:
		var ankle: Vector3 = side[1]
		var up := _pose.bone(String(side[0]) + "UpLeg")
		var leg := _pose.bone(String(side[0]) + "Leg")
		var foot := _pose.bone(String(side[0]) + "Foot")
		if ankle.y > 0.22 or mini(up, mini(leg, foot)) < 0:
			continue
		var length := (_pose.at(up).distance_to(_pose.at(leg)) + _pose.at(leg).distance_to(_pose.at(foot))) * 0.995
		var joint := _pose.at(up)
		var flat := Vector2(ankle.x - joint.x, ankle.z - joint.z).length()
		drop = maxf(drop, joint.y - (ankle.y + sqrt(maxf(length * length - flat * flat, 0.0))))
	holder.position.y -= minf(drop, 0.14)


## Gira os ombros em relação ao quadril (positivo adianta o direito).
func twist(angle: float) -> void:
	_add("Spine2", Quaternion(Vector3.UP, angle))
	_keep()
	_add("Neck", Quaternion(Vector3.UP, -angle))


## Respiração, peso e olhares sobre a pose aplicada.
func breathe(clock: float, phase: float, glance: float, nod := 0.0) -> void:
	var breath := sin(clock * 1.7 + phase)
	_add("Spine1", Quaternion(Vector3.RIGHT, 0.012 * breath))
	_add("Spine2", Quaternion(Vector3.RIGHT, 0.014 * breath) * Quaternion(Vector3.UP, 0.02 * sin(clock * 0.31 + phase)))
	_add("Neck", Quaternion(Vector3.UP, glance * 0.35))
	_add("Head", Quaternion(Vector3.UP, glance * 0.65) * Quaternion(Vector3.RIGHT, nod - 0.008 * breath))


func _add(suffix: String, turn: Quaternion) -> void:
	if _rest.has(suffix):
		skeleton.set_bone_pose_rotation(_rest[suffix][0], (_rest[suffix][1] as Quaternion) * turn)


func _keep() -> void:
	for suffix: String in ["Spine1", "Spine2", "Neck", "Head"]:
		var joint := Seated.bone(skeleton, suffix)
		if joint >= 0:
			_rest[suffix] = [joint, skeleton.get_bone_pose_rotation(joint)]


func _load(car: Node3D, number: int) -> bool:
	var model := HeroModel.load_model("characters/hunter_%d" % number)
	if model == null or not HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 1.68, Vector3.ZERO):
		return false
	holder = Node3D.new()
	car.add_child(holder)
	holder.add_child(model)
	var skeletons := model.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return false
	skeleton = skeletons[0]
	_car = car
	_pose = HandPose.new(car, skeleton)
	_root = Seated.relative(skeleton, holder) * skeleton.get_bone_global_pose(Seated.bone(skeleton, "Hips")).origin
	return true


## Monta a pose a partir do quadril: `local` são [direita, cima, frente] dele.
func _build(hips: Vector3, yaw: float, local: Dictionary) -> Dictionary:
	var ahead := Basis(Vector3.UP, yaw) * Vector3.FORWARD
	var right := ahead.cross(Vector3.UP)
	var pose := {"hips": hips, "yaw": yaw}
	for key: String in local:
		var value: Variant = local[key]
		if value is Vector3:
			var turned: Vector3 = right * value.x + Vector3.UP * value.y + ahead * value.z
			# Posições partem do quadril; o resto é direção.
			pose[key] = hips + turned if key.begins_with("ankle") or key.begins_with("wrist") else turned
		else:
			pose[key] = value
	return pose


func _spine(back: float, side: float, chin: float) -> void:
	_pose.aim("Spine", "Spine1", _toward(side * 0.5, 1.0, -back))
	_pose.aim("Spine1", "Spine2", _toward(side, 1.0, -back * 0.8))
	_pose.aim("Spine2", "Neck", _toward(side * 0.4, 1.0, -back * 0.3))
	_pose.aim("Neck", "Head", _toward(0.0, 1.0, chin))


func _toward(right: float, up: float, ahead: float) -> Vector3:
	return _right * right + Vector3.UP * up + _ahead * ahead


func _leg(prefix: String, ankle: Vector3, knee: Vector3, toe: Vector3) -> void:
	var up := _pose.bone(prefix + "UpLeg")
	var leg := _pose.bone(prefix + "Leg")
	var foot := _pose.bone(prefix + "Foot")
	if mini(up, mini(leg, foot)) < 0:
		return
	_pose.reach(up, leg, foot, ankle, knee)
	_pose.aim(prefix + "Foot", prefix + "ToeBase", toe)


func _arm(prefix: String, wrist: Vector3, fingers: Vector3, palm: Vector3, elbow: Vector3, bends: Array) -> void:
	var side := -1.0 if prefix == "Left" else 1.0
	_pose.place(prefix, side, wrist, fingers, palm, elbow)
	_pose.curl(prefix, side, fingers, palm, bends, 0.07)


## Costas na porta, pernas à frente, uma sola apoiada na lataria e braços cruzados.
func _lean() -> Dictionary:
	return _build(Vector3(-1.05, 0.93, 0.12), PI / 2.0, {
		"back": 0.17, "side": 0.03, "chin": 0.06, "curl": 0.5,
		"ankle_r": Vector3(0.13, -0.84, 0.2), "knee_r": Vector3(0.15, 0.0, 1.0), "toe_r": Vector3(0.2, -0.45, 1.0),
		"ankle_l": Vector3(-0.12, -0.6, -0.1), "knee_l": Vector3(-0.2, 0.1, 1.0), "toe_l": Vector3(-0.1, -1.0, 0.55),
		"wrist_r": Vector3(-0.13, 0.3, 0.17), "hand_r": Vector3(-1.0, 0.15, -0.25), "palm_r": Vector3(0.0, 0.1, -1.0), "elbow_r": Vector3(1.0, -0.75, 0.15),
		"wrist_l": Vector3(0.12, 0.24, 0.13), "hand_l": Vector3(1.0, 0.1, -0.4), "palm_l": Vector3(0.0, 0.2, -1.0), "elbow_l": Vector3(-1.0, -0.75, 0.15)})


## Sentado no capô: um joelho erguido com o antebraço apoiado, o outro pé solto e uma
## mão atrás, na lataria.
func _sit() -> Dictionary:
	# Virado um pouco para a frente do carro, onde está a câmera.
	return _build(Vector3(-0.74, 1.2, -1.42), PI / 2.0 - 0.4, {
		"back": 0.14, "side": -0.05, "chin": 0.04, "curl": 0.3,
		"ankle_r": Vector3(0.2, -0.1, 0.3), "knee_r": Vector3(0.25, 1.0, 0.7), "toe_r": Vector3(0.15, -0.45, 1.0),
		"ankle_l": Vector3(-0.17, -0.7, 0.36), "knee_l": Vector3(-0.2, 0.4, 1.0), "toe_l": Vector3(-0.2, -0.75, 1.0),
		# O pulso descansa por cima do joelho erguido, com a mão caída.
		"wrist_r": Vector3(0.2, 0.36, 0.34), "hand_r": Vector3(-0.15, -0.8, 0.55), "palm_r": Vector3(-0.3, -0.5, -0.8), "elbow_r": Vector3(0.8, -1.0, -0.3),
		"wrist_l": Vector3(-0.36, -0.03, -0.17), "hand_l": Vector3(-0.5, -0.15, -0.85), "palm_l": Vector3(0.0, -1.0, 0.1), "elbow_l": Vector3(-0.9, 0.2, -1.0)})
