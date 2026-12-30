## As mãos de quem dirige acompanham o volante e a direita vai à alavanca na troca de
## marcha. As poses são calculadas uma vez, na abertura; em jogo só se misturam.
extends RefCounted

const Seated := preload("res://scripts/cinematics/seated_hunter.gd")
const HandPose := preload("res://scripts/cinematics/hand_pose.gd")
const SPAN := 1.25
const STEPS := 9
const LEVER := Vector3(0.045, 0.865, -0.115)
const SHIFT_TIME := 0.62

var skeleton: Skeleton3D
var _bones := PackedInt32Array()
var _right := PackedInt32Array()
## Uma lista de rotações por ângulo do volante, e a da alavanca.
var _poses: Array[Array] = []
var _shift: Array = []
var _shift_left := 0.0


func _init(car: Node3D, on: Skeleton3D) -> void:
	skeleton = on
	for i in range(skeleton.get_bone_count()):
		var name := skeleton.get_bone_name(i)
		for side: String in ["Left", "Right"]:
			if name.contains(side + "Arm") or name.contains(side + "ForeArm") or name.contains(side + "Hand"):
				_bones.append(i)
				_right.append(1 if side == "Right" else 0)
	var pose := HandPose.new(car, skeleton)
	var rest := _read()
	for k in range(STEPS):
		_write(rest)
		var angle := lerpf(-SPAN, SPAN, k / float(STEPS - 1))
		for side: float in [-1.0, 1.0]:
			_grip(pose, side, 1.2 + angle * side)
		_poses.append(_read())
	_write(_poses[STEPS / 2])
	pose.place("Right", 1.0, LEVER + Vector3(0.0, 0.035, 0.075), Vector3(0, -0.15, -1.0), Vector3(0, -1.0, 0.1), Vector3(0.7, -0.8, 0.5))
	pose.curl("Right", 1.0, Vector3(0, -0.15, -1.0), Vector3(0, -1.0, 0.1), [0.5, 0.9, 0.6])
	_shift = _read()
	_write(_poses[STEPS / 2])


func _read() -> Array:
	var out := []
	for joint in _bones:
		out.append(skeleton.get_bone_pose_rotation(joint))
	return out


func _write(pose: Array) -> void:
	for i in range(_bones.size()):
		skeleton.set_bone_pose_rotation(_bones[i], pose[i])


## Uma mão fechada no aro na hora `clock` (0 no alto), como em seated_hunter.gd.
func _grip(pose: HandPose, side: float, clock: float) -> void:
	var prefix := "Left" if side < 0.0 else "Right"
	var middle := pose.bone(prefix + "HandMiddle1")
	if middle < 0:
		return
	var back := Vector3.RIGHT.cross(Seated.WHEEL_UP).normalized()
	var out := Vector3(side * sin(clock), 0, 0) + Seated.WHEEL_UP * cos(clock)
	var along := Vector3(-side * cos(clock), 0, 0) + Seated.WHEEL_UP * sin(clock)
	var up := -back + along * 0.45 + Vector3(0, 0.1, 0)
	var knuckle := Seated._around(side, clock, 0.3)
	var wrist := knuckle - up.normalized() * 0.085 + out * 0.01
	for i in range(4):
		pose.place(prefix, side, wrist, up, -out, Vector3(side, -0.9, 0.25))
		wrist += knuckle - pose.at(middle)
	for f in range(4):
		var finger: String = prefix + "Hand" + ["Index", "Middle", "Ring", "Pinky"][f]
		var turn := clock + (f - 1.3) * 0.115
		for k in range(3):
			var joint := pose.bone(finger + str(k + 1))
			if joint >= 0:
				pose.aim(finger + str(k + 1), finger + str(k + 2), Seated._around(side, turn, [-0.85, -1.85, -2.65][k]) - pose.at(joint))
	for k in range(3):
		var joint := pose.bone(prefix + "HandThumb" + str(k + 1))
		if joint >= 0:
			pose.aim(prefix + "HandThumb" + str(k + 1), prefix + "HandThumb" + str(k + 2),
				Seated._around(side, clock + [-0.34, -0.36, -0.34][k], [1.0, 1.9, 2.8][k]) - pose.at(joint))


func shift() -> void:
	_shift_left = SHIFT_TIME


## `turn` é o giro do volante, positivo para a direita.
func advance(delta: float, turn: float) -> void:
	_shift_left = maxf(0.0, _shift_left - delta)
	var away := smoothstep(0.0, 1.0, minf(1.0, sin(PI * _shift_left / SHIFT_TIME) * 1.5))
	var at := (clampf(turn, -SPAN, SPAN) + SPAN) / (SPAN * 2.0) * (STEPS - 1)
	var low := mini(int(at), STEPS - 2)
	var part := at - low
	for i in range(_bones.size()):
		var pose: Quaternion = (_poses[low][i] as Quaternion).slerp(_poses[low + 1][i], part)
		if away > 0.0 and _right[i] == 1:
			pose = pose.slerp(_shift[i], away)
		skeleton.set_bone_pose_rotation(_bones[i], pose)
