extends RefCounted

const AnimClips := preload("res://scripts/anim_clips.gd")
const PREFIX := "mixamorig_"
const DIGITS := ["Thumb", "Index", "Middle", "Ring", "Pinky"]
const DIGIT_CURL := [0.46, 0.86, 1.0, 1.08, 1.15]

enum GhostPose { FLOAT, LUNGE_TELEGRAPH, LUNGE_STRIKE }

var skeleton: Skeleton3D
var _bones: Dictionary[String, int] = {}
var _rest_rotations: Array[Quaternion] = []
var _rest_axes: Array[Basis] = []
var _target: Array[Quaternion] = []
var _hips_rest := Vector3.ZERO
var _character_to_skeleton := Basis.IDENTITY
var _height_scale := 1.0
var _walk: Array[Quaternion] = []
var _time := 0.0
var _cycle := 0.0
var _movement := 0.0
var _attack_slot := 0
var _attack_time := 0.0
var _gesture := &""
var _gesture_time := 0.0
## "" livre · "dragged" arrastado pelo tornozelo · "caged" sentado na gaiola.
var captive_pose := &""
var _ghost_last := GhostPose.FLOAT
var _ghost_time := 0.0
## Como o braço segura o item: "" pendurado · "carry" · "torch" · "lantern" · "pistol" · "long".
var hold := &""
## Lado -> curvatura dos dedos em graus (5 dedos, 3 falanges) em volta do item.
var held_hands := {}
var _clips: AnimClips
## Altura do quadril acima dos pés, em metros do personagem.
var _hips_height := 1.0
var _idle_time := 0.0
var _downed_time := 0.0
var _revive_time := 0.0
var _curl := 0.0
var _hidden: Array[String] = []

## Gesto -> clipe CC0 (o gesto inteiro cabe na duração do gesto).
const GESTURE_CLIPS := {&"salt": "sprinkle", &"gas": "pour", &"chalk": "kneel", &"flare": "throw",
	&"recorder": "interact", &"recorder_take": "interact", &"pickup": "pickup"}
const SLASH_SECONDS := 0.55
## Instante do clipe de garra em que o braço começa a descer.
const SCRATCH_SWING := 0.52
const IDLE_CURL := 0.3
const REST_BEND := 14.0
## A queda e o ajoelhar tocam mais rápido que o original, no ritmo do jogo.
const FALL_RATE := 2.2
const KNEEL_RATE := 1.8
## Trecho ajoelhado do clipe: entra uma vez e repete enquanto durar o trabalho.
const KNEEL_LOOP := Vector2(1.0, 4.0)

const GESTURE_SECONDS := {&"salt": 0.9, &"gas": 1.4, &"chalk": 1.3, &"flare": 0.75,
	&"recorder": 0.7, &"recorder_take": 0.7, &"pickup": 0.6, &"dry": 0.3}


func bind(model: Node3D) -> bool:
	skeleton = null
	_bones.clear()
	_rest_rotations.clear()
	_rest_axes.clear()
	_target.clear()
	if model == null:
		return false
	var candidates := model.find_children("*", "Skeleton3D", true, false)
	if model is Skeleton3D:
		candidates.push_front(model)
	for candidate: Skeleton3D in candidates:
		if candidate.find_bone(PREFIX + "Hips") >= 0:
			skeleton = candidate
			break
	if skeleton == null:
		return false
	var fitted := skeleton.transform
	var ancestor := skeleton as Node3D
	while ancestor != model:
		ancestor = ancestor.get_parent() as Node3D
		fitted = ancestor.transform * fitted
	_character_to_skeleton = fitted.basis.orthonormalized().inverse()
	_height_scale = fitted.basis.y.length()
	for i in range(skeleton.get_bone_count()):
		var bone_name := skeleton.get_bone_name(i)
		if bone_name.begins_with(PREFIX):
			_bones[bone_name.trim_prefix(PREFIX)] = i
		_rest_rotations.append(skeleton.get_bone_rest(i).basis.get_rotation_quaternion())
		_rest_axes.append(skeleton.get_bone_global_rest(i).basis.orthonormalized().inverse() * _character_to_skeleton)
		_target.append(Quaternion.IDENTITY)
	_hips_rest = skeleton.get_bone_rest(_bones["Hips"]).origin
	var lowest := skeleton.get_bone_global_rest(_bones["Hips"]).origin
	var hips_at := _character_to_skeleton.inverse() * lowest
	var floor_at := hips_at.y
	for foot: String in ["LeftToeBase", "RightToeBase", "LeftFoot", "RightFoot"]:
		if _bones.has(foot):
			floor_at = minf(floor_at, (_character_to_skeleton.inverse() * skeleton.get_bone_global_rest(_bones[foot]).origin).y)
	_hips_height = maxf(0.1, (hips_at.y - floor_at) * _height_scale)
	_clips = AnimClips.new()
	if not _clips.setup(skeleton, _bones, _character_to_skeleton):
		_clips = null
	return true


func is_bound() -> bool:
	return is_instance_valid(skeleton)


func attack(slot: int) -> void:
	if is_bound() and slot in [2, 3]:
		_attack_slot = slot
		_attack_time = 0.0


func gesture(kind: StringName) -> void:
	if is_bound() and GESTURE_SECONDS.has(kind):
		_gesture = kind
		_gesture_time = 0.0


func update_hunter(delta: float, speed_ratio: float, look_pitch: float, downed: bool, reviving: bool) -> void:
	if not is_bound():
		return
	_begin_pose(delta)
	var travel := speed_ratio if not downed and not reviving else 0.0
	_movement = lerpf(_movement, travel, 1.0 - exp(-8.0 * delta))
	var gait := clampf(_movement, 0.0, 1.0)
	var sprint := smoothstep(1.05, 1.48, _movement)
	_cycle = fposmod(_cycle + TAU * lerpf(1.55, 2.35, sprint) * gait * delta, TAU)
	var stride := sin(_cycle)
	var breath := sin(_time * (2.2 + 1.6 * gait))
	var hips := Vector3(0.013 * sin(_time * 1.65) + 0.020 * stride * gait,
		0.009 * breath * (1.0 - gait) + (0.026 + 0.022 * sprint) * absf(cos(_cycle)) * gait, 0)
	_idle_time += delta
	_downed_time = _downed_time + delta if downed else 0.0
	_revive_time = _revive_time + delta if reviving and not downed else 0.0
	_curl = IDLE_CURL
	if captive_pose == &"dragged":
		hips = Vector3(0.05 * sin(_time * 4.9), -0.74 + 0.035 * absf(sin(_time * 7.3)), 0)
		_dragged_pose()
		if _attack_slot != 0:
			_arm("Right", 1.0, 70, 80, 25, 50)
	elif captive_pose == &"caged":
		if reviving:
			hips = Vector3(0, -0.5, 0.02 + 0.05 * sin(_time * 9.0))
			_forcing_pose()
		else:
			hips = Vector3(0, -0.62 + 0.008 * breath, 0.1)
			_caged_pose(breath)
	elif downed and _clips != null:
		hips = _clip("death", _downed_time * FALL_RATE)
		_relax_fingers(_curl)
	elif reviving and _clips != null:
		hips = _clip("kneel", _kneel_at(_revive_time * KNEEL_RATE))
		_relax_fingers(_curl)
	elif downed:
		hips = Vector3(0.10, -0.63, -0.18)
		_downed_pose()
	elif reviving:
		hips = Vector3(0.045, -0.44 + 0.009 * breath, 0.025)
		_revive_pose()
	elif _clips != null:
		hips = _locomotion(gait, sprint)
		_rotate("Neck", Vector3(0.35 * rad_to_deg(look_pitch), 0, 0))
		_rotate("Head", Vector3(0.40 * rad_to_deg(look_pitch), 0, 0))
		if _attack_slot == 0 and _gesture == &"":
			_hold_pose()
		if _attack_slot == 2:
			_attack_pose()
		elif _attack_slot == 3:
			_slash_pose()
		if _gesture != &"":
			hips += _gesture_pose(delta)
		_relax_fingers(_curl)
		_close_on_item()
	else:
		_rotate("Hips", Vector3(-5.0 * sprint, 5.0 * stride * gait, -3.0 * stride * gait))
		_rotate("Spine", Vector3(-3.0 * gait - 11.0 * sprint + 0.9 * breath, -4.0 * stride * gait, 2.0 * stride * gait))
		_rotate("Spine1", Vector3(-5.5 * sprint + 0.7 * breath, -3.0 * stride * gait, 1.5 * stride * gait))
		_rotate("Spine2", Vector3(0.8 * breath, -2.0 * stride * gait, 0))
		_rotate("Neck", Vector3(4.5 * sprint + 0.35 * rad_to_deg(look_pitch), 0, 0))
		_rotate("Head", Vector3(5.0 * sprint + 0.40 * rad_to_deg(look_pitch), 1.8 * sin(_time * 1.1), -1.0 * stride * gait))
		for side: float in [-1.0, 1.0]:
			var limb := "Left" if side < 0.0 else "Right"
			var step := stride * side
			var swing := maxf(0.0, cos(_cycle) * side)
			var plant := maxf(0.0, -cos(_cycle) * side)
			_rotate(limb + "UpLeg", Vector3((27.0 + 15.0 * sprint) * step * gait + 7.0 * sprint, 0, 0))
			_rotate(limb + "Leg", Vector3(-2.0 - (38.0 + 24.0 * sprint) * swing * gait, 0, 0))
			_rotate(limb + "Foot", Vector3((16.0 * swing - 13.0 * plant - 5.0 * step) * gait, 0, 0))
			_rotate(limb + "ToeBase", Vector3(12.0 * plant * gait, 0, 0))
			_rotate(limb + "Shoulder", Vector3(0, -1.5 * step * gait, side * (1.5 + 0.8 * breath)))
			_arm(limb, side, 61.0 - 6.0 * sprint, 4.0 - step * gait * (22.0 + 13.0 * sprint),
				15.0 + (12.0 * swing + 55.0 * sprint) * gait, lerpf(24.0 + 4.0 * gait, 62.0, sprint))
		_attack_pose()
		if _gesture != &"":
			hips += _gesture_pose(delta)
	if _attack_slot != 0:
		_attack_time += delta
		if _attack_time >= (0.35 if _attack_slot == 2 else SLASH_SECONDS):
			_attack_slot = 0
	_apply_pose(hips, 1.0 - exp(-15.0 * delta))


func _downed_pose() -> void:
	_rotate("Hips", Vector3(23, -22, -36))
	_rotate("Spine", Vector3(-37, 5, -15))
	_rotate("Spine1", Vector3(-16, 4, -8))
	_rotate("Spine2", Vector3(-9, 4, 0))
	_rotate("Neck", Vector3(-22, -7, -9))
	_rotate("Head", Vector3(-11, 5, -8))
	_rotate("LeftUpLeg", Vector3(87, 16, 18))
	_rotate("LeftLeg", Vector3(-69, 0, 0))
	_rotate("LeftFoot", Vector3(-10, 0, 0))
	_rotate("RightUpLeg", Vector3(83, -24, -32))
	_rotate("RightLeg", Vector3(-58, 0, 0))
	_rotate("RightFoot", Vector3(-16, 0, 0))
	_arm("Left", -1.0, 38, 6, 42, 16)
	_arm("Right", 1.0, 57, 56, 13, 17)


## De costas, pés à frente (na mão da criatura), braços cravando na neve.
func _dragged_pose() -> void:
	var kick := sin(_time * 8.0)
	var claw := sin(_time * 5.0)
	_rotate("Hips", Vector3(82, 6.0 * sin(_time * 3.1), 5.0 * sin(_time * 4.3)))
	_rotate("Spine", Vector3(-7 + 3.0 * claw, 8.0 * sin(_time * 2.6), 0))
	_rotate("Spine1", Vector3(-9, 0, 0))
	_rotate("Neck", Vector3(-24, 0, 0))
	_rotate("Head", Vector3(-12, 14.0 * sin(_time * 2.2), 0))
	_rotate("RightUpLeg", Vector3(62, 0, -3))
	_rotate("RightLeg", Vector3(-4, 0, 0))
	_rotate("LeftUpLeg", Vector3(30 + 24.0 * maxf(0.0, kick), 0, 9))
	_rotate("LeftLeg", Vector3(-28 - 40.0 * maxf(0.0, -kick), 0, 0))
	_arm("Left", -1.0, 20 + 14.0 * claw, -55 + 18.0 * claw, 38, 45)
	_arm("Right", 1.0, 26 - 14.0 * claw, -40 - 20.0 * claw, 46, 45)


## Sentado no chão da gaiola, joelhos recolhidos.
func _caged_pose(breath: float) -> void:
	_rotate("Spine", Vector3(-12 + breath, 0, 0))
	_rotate("Spine1", Vector3(-9, 0, 0))
	_rotate("Head", Vector3(3, 22.0 * sin(_time * 0.7), 0))
	for side: float in [-1.0, 1.0]:
		var limb := "Left" if side < 0.0 else "Right"
		_rotate(limb + "UpLeg", Vector3(98, -side * 7, 0))
		_rotate(limb + "Leg", Vector3(-118, 0, 0))
		_rotate(limb + "Foot", Vector3(24, 0, 0))
		_arm(limb, side, 70, 38, 60, 35)


## De joelhos, mãos nas estacas, empurrando e puxando.
func _forcing_pose() -> void:
	var push := sin(_time * 9.0)
	_rotate("Spine", Vector3(-14 - 8.0 * push, 0, 0))
	_rotate("Spine1", Vector3(-8, 4.0 * push, 0))
	_rotate("Head", Vector3(6, 0, 0))
	_rotate("LeftUpLeg", Vector3(30, 0, 8))
	_rotate("LeftLeg", Vector3(-122, 0, 0))
	_rotate("RightUpLeg", Vector3(80, 0, -8))
	_rotate("RightLeg", Vector3(-95, 0, 0))
	for side: float in [-1.0, 1.0]:
		var limb := "Left" if side < 0.0 else "Right"
		_arm(limb, side, 70, 72 + 9.0 * push * side, 32 - 16.0 * push, 70)


## Zera a escala de ossos (usado no próprio avatar visto em 1ª pessoa).
func hide_bones(names: Array, hidden: bool) -> void:
	if not is_bound():
		return
	for bone_name: String in names:
		if _bones.has(bone_name):
			skeleton.set_bone_pose_scale(_bones[bone_name], Vector3.ONE * (0.001 if hidden else 1.0))


func _revive_pose() -> void:
	_rotate("Hips", Vector3(-10, 3, 4))
	_rotate("Spine", Vector3(-21, 0, 0))
	_rotate("Spine1", Vector3(-13, 0, 0))
	_rotate("Neck", Vector3(-12, 0, 0))
	_rotate("Head", Vector3(-13, 2.5 * sin(_time * 3.0), 0))
	_rotate("LeftUpLeg", Vector3(80, -7, 13))
	_rotate("LeftLeg", Vector3(-103, 0, 0))
	_rotate("LeftFoot", Vector3(58, 0, 0))
	_rotate("RightUpLeg", Vector3(32, 8, -11))
	_rotate("RightLeg", Vector3(-110, 0, 0))
	_rotate("RightFoot", Vector3(-6, 0, 0))
	_arm("Left", -1.0, 67, 32 + 6 * sin(_time * 7.0), 30, 20, 1.0, Vector3.DOWN)
	_arm("Right", 1.0, 69, 31 + 5 * sin(_time * 7.0 + 0.6), 26, 19, 1.0, Vector3.DOWN)


func _attack_pose() -> void:
	if _attack_slot == 2:
		var kick := exp(-10.0 * _attack_time)
		_rotate("Spine1", Vector3(11, -6, 0) * kick)
		_rotate("Spine2", Vector3(8, -5, 0) * kick)
		_rotate("RightShoulder", Vector3(12, 7, 0) * kick)
		_arm("Right", 1.0, 74, 46 + kick * 12, 86, 50, kick)
		_arm("Left", -1.0, 76, 61 + kick * 9, 63, 42, kick, Vector3.UP)
	elif _attack_slot == 3:
		var arc := sin(clampf(_attack_time / 0.55, 0.0, 1.0) * PI)
		var sweep := lerpf(-38.0, 54.0, smoothstep(0.11, 0.33, _attack_time))
		_rotate("Spine1", Vector3(-6, sweep * 0.55, 4) * arc)
		_rotate("Spine2", Vector3(-9, sweep * 0.45, 5) * arc)
		_rotate("RightShoulder", Vector3(0, sweep * 0.35, 5) * arc)
		_arm("Right", 1.0, lerpf(5.0, 60.0, smoothstep(0.13, 0.32, _attack_time)), 65, 32, 66, arc)


## Amostra um clipe com peso e devolve o deslocamento do quadril em metros.
func _clip(clip: String, time: float, weight := 1.0) -> Vector3:
	return _clips.sample(clip, time, _target, weight) * _hips_height


## Parado, andar, trote e corrida misturados pela velocidade, com os passos em fase.
func _locomotion(gait: float, sprint: float) -> Vector3:
	var hips := _clip("idle", _idle_time)
	if gait < 0.001:
		_curl = IDLE_CURL
		return hips
	var phase := _cycle / TAU
	var jog := smoothstep(0.45, 0.9, gait)
	var moving := _clips.sample("walk", phase * _clips.length("walk"), _scratch(), 1.0)
	if jog > 0.0:
		moving = moving.lerp(_clips.sample("jog", phase * _clips.length("jog"), _walk, jog), jog)
	if sprint > 0.0:
		moving = moving.lerp(_clips.sample("sprint", phase * _clips.length("sprint"), _walk, sprint), sprint)
	var amount := smoothstep(0.0, 0.3, gait)
	for bone: int in _bones.values():
		_target[bone] = _target[bone].slerp(_walk[bone], amount)
	_curl = lerpf(IDLE_CURL, 0.75, smoothstep(0.3, 1.0, gait + sprint * 0.5))
	return hips.lerp(moving * _hips_height, amount)


## A biblioteca fica de punhos cerrados e algumas falanges retas: mistura os
## dedos do clipe com uma curvatura de descanso.
func _relax_fingers(curl: float) -> void:
	for limb: String in ["Left", "Right"]:
		var wrist := limb + "Hand"
		var side := -1.0 if limb == "Left" else 1.0
		var across := _direction(wrist, wrist + "Index1") - _direction(wrist, wrist + "Pinky1")
		var palm := _direction(wrist, wrist + "Middle1").cross(across).normalized() * -side
		for digit: String in DIGITS:
			var toward := (palm - across.normalized() * 0.7).normalized() if digit == "Thumb" else palm
			for segment in range(1, 4):
				_bend(wrist + digit + str(segment), wrist + digit + str(segment + 1), toward, REST_BEND, 1.0 - curl)


func _kneel_at(time: float) -> float:
	if time < KNEEL_LOOP.y:
		return time
	return KNEEL_LOOP.x + fposmod(time - KNEEL_LOOP.x, KNEEL_LOOP.y - KNEEL_LOOP.x)


## Só os braços mudam: pernas e tronco seguem o passo.
func _hold_pose() -> void:
	if hold == &"long":
		_arm("Right", 1.0, 70, 24, 80, 0)
		_arm("Left", -1.0, 70, 46, 55, 0, 1.0, Vector3.UP)
		_swing("LeftArm", -32.0)
		return
	if hold == &"carry":
		# A mão sai de trás do quadril para o objeto não atravessar a perna.
		_arm("Right", 1.0, 56, 24, 38, 0)
		return
	if not hold in [&"torch", &"lantern", &"pistol"]:
		return
	var posed := _scratch()
	_clips.sample(String(hold), _idle_time, posed, 1.0)
	var sides: Array = {&"torch": ["Left"], &"lantern": ["Right"], &"pistol": ["Left", "Right"]}[hold]
	for bone_name: String in _bones:
		for side: String in sides:
			if bone_name.begins_with(side) and (bone_name.contains("Arm") or bone_name.contains("Hand")
					or bone_name.contains("Shoulder")):
				_target[_bones[bone_name]] = posed[_bones[bone_name]]


## Gira o braço já posado em torno da vertical.
func _swing(bone: String, degrees: float) -> void:
	if not _bones.has(bone):
		return
	var index := _bones[bone]
	var axis := _rest_axes[index].get_rotation_quaternion()
	_target[index] = axis * Quaternion(Vector3.UP, deg_to_rad(degrees)) * axis.inverse() * _target[index]


## Dedos em volta do que a mão segura.
func _close_on_item() -> void:
	if _attack_slot == 2:
		return
	for limb: String in held_hands:
		var wrist := limb + "Hand"
		var side := -1.0 if limb == "Left" else 1.0
		var across := _direction(wrist, wrist + "Index1") - _direction(wrist, wrist + "Pinky1")
		var palm := _direction(wrist, wrist + "Middle1").cross(across).normalized() * -side
		var curls: Array = held_hands[limb]
		for digit in DIGITS.size():
			var chain := wrist + str(DIGITS[digit])
			var toward := (palm - across.normalized() * 0.7).normalized() if digit == 0 else palm
			for segment in range(1, 4):
				if _bones.has(chain + str(segment)):
					_target[_bones[chain + str(segment)]] = Quaternion.IDENTITY
				_bend(chain + str(segment), chain + str(segment + 1), toward, (curls[digit] as Vector3)[segment - 1], 1.0)


func _scratch() -> Array[Quaternion]:
	_walk.resize(_target.size())
	_walk.fill(Quaternion.IDENTITY)
	return _walk


## Golpe de barra ou foice: corte e recuperação dentro da duração do ataque.
func _slash_pose() -> void:
	var progress := _attack_time / SLASH_SECONDS
	var weight := smoothstep(0.0, 0.1, progress) * (1.0 - smoothstep(0.8, 1.0, progress))
	if progress < 0.55:
		_clip("slash", progress / 0.55 * _clips.length("slash"), weight)
	else:
		_clip("slash_rec", (progress - 0.55) / 0.45 * _clips.length("slash_rec"), weight)


## Braços e tronco das ações cosméticas; devolve o deslocamento do quadril.
func _gesture_pose(delta: float) -> Vector3:
	_gesture_time += delta
	var length: float = GESTURE_SECONDS[_gesture]
	if _gesture_time >= length:
		_gesture = &""
		return Vector3.ZERO
	var progress := _gesture_time / length
	var weight := smoothstep(0.0, 0.18, progress) * (1.0 - smoothstep(0.8, 1.0, progress))
	var drop := Vector3.ZERO
	if _clips != null and GESTURE_CLIPS.has(_gesture):
		var clip: String = GESTURE_CLIPS[_gesture]
		# Ajoelhar é um laço de trabalho; os demais tocam uma vez, do começo ao fim.
		var at := _kneel_at(KNEEL_LOOP.x + _gesture_time) if clip == "kneel" else progress * _clips.length(clip)
		var moved := _clip(clip, at, weight)
		return moved * weight
	match _gesture:
		&"salt":
			_rotate("Spine1", Vector3(-10, sin(progress * TAU) * 12.0, 0) * weight)
			_arm("Right", 1.0, 62, 62 + 6 * sin(_gesture_time * 26.0), 40, 45, weight)
		&"gas":
			_rotate("Spine1", Vector3(-16, -8, 0) * weight)
			_arm("Right", 1.0, 58, 48, 52, 60, weight)
			_arm("Left", -1.0, 64, lerpf(30.0, 88.0, smoothstep(0.55, 0.8, progress)), 45, 50, weight)
		&"chalk":
			drop = Vector3(0, -0.34, 0) * weight
			_rotate("Spine", Vector3(-24, lerpf(-18.0, 18.0, progress), 0) * weight)
			for limb: String in ["Left", "Right"]:
				_rotate(limb + "UpLeg", Vector3(52, 0, 0) * weight)
				_rotate(limb + "Leg", Vector3(-78, 0, 0) * weight)
				_rotate(limb + "Foot", Vector3(26, 0, 0) * weight)
			_arm("Right", 1.0, 68, 42 + 10 * sin(_gesture_time * 14.0), 18, 55, weight)
		&"flare":
			var throw := smoothstep(0.4, 0.55, progress)
			_rotate("Spine2", Vector3(0, lerpf(-22.0, 18.0, throw), 0) * weight)
			_arm("Right", 1.0, lerpf(20.0, 58.0, throw), lerpf(-30.0, 96.0, throw), lerpf(92.0, 14.0, throw), 55, weight)
		&"dry":
			_arm("Right", 1.0, 74, 46, 86, 62, weight)
		_:
			_rotate("Spine", Vector3(-14, 0, 0) * weight)
			_arm("Right", 1.0, 66, 54, 34, 30, weight)
	return drop


func update_ghost(delta: float, pose: GhostPose, travel: float, look_pitch: float) -> void:
	if not is_bound():
		return
	_begin_pose(delta)
	var wave := sin(_time * 2.3)
	var drift := sin(_time * 1.36)
	var lean := clampf(travel, 0.0, 1.35)
	var hips := Vector3(0.026 * drift, 0.070 * wave, 0)
	var hunch := -13.0 - 11.0 * lean
	var reach := 46.0 + 10.0 * lean
	var spread := 48.0
	var elbow := 42.0
	var claws := 52.0
	if pose == GhostPose.LUNGE_TELEGRAPH:
		hips += Vector3(0, 0.10, 0.13)
		hunch = 19.0
		reach = -13.0
		spread = 18.0
		elbow = 69.0
		claws = 66.0
	elif pose == GhostPose.LUNGE_STRIKE:
		hips += Vector3(0, -0.10, -0.23)
		hunch = -40.0
		reach = 73.0
		spread = 67.0
		elbow = 16.0
		claws = 40.0
	_rotate("Hips", Vector3(hunch * 0.20, 2.5 * drift, 4.5 * drift))
	_rotate("Spine", Vector3(hunch * 0.55, -2.5 * drift, -2.0 * drift))
	_rotate("Spine1", Vector3(hunch * 0.35, -2.0 * wave, -1.5 * drift))
	_rotate("Spine2", Vector3(-4.0 + 2.0 * wave, 0, 0))
	_rotate("Neck", Vector3(-hunch * 0.24 + 0.35 * rad_to_deg(look_pitch), 2.0 * drift, 0))
	_rotate("Head", Vector3(-hunch * 0.30 + 0.6 * rad_to_deg(look_pitch), 4.0 * drift, 8.0 + 3.0 * wave))
	for side: float in [-1.0, 1.0]:
		var limb := "Left" if side < 0.0 else "Right"
		var sway := sin(_time * 2.0 + side)
		_rotate(limb + "UpLeg", Vector3(-10.0 - 18.0 * lean + 5.0 * sway, 0, -side * 6.0))
		_rotate(limb + "Leg", Vector3(-14.0 - 7.0 * sway, 0, 0))
		_rotate(limb + "Foot", Vector3(-10.0 + 4.0 * wave, 0, 0))
		_rotate(limb + "Shoulder", Vector3(-4, side * 5, -side * 6))
		_arm(limb, side, spread + 4.0 * sway, reach + 5.0 * sway, elbow, claws,
			1.0, Vector3(side * -0.55, -0.25, -1.0))
		_rotate(limb + "Hand", Vector3(-14.0, side * 8.0, 0))
	if _clips != null:
		_ghost_upper_body(delta, pose, lean, look_pitch, drift, wave)
	_apply_pose(hips, 1.0 - exp(-(13.0 if pose == GhostPose.FLOAT else 21.0) * delta))


## Tronco, braços e cabeça vêm dos clipes de zumbi; pernas, quadril e garras
## seguem procedurais, porque a entidade flutua.
func _ghost_upper_body(delta: float, pose: GhostPose, lean: float, look_pitch: float, drift: float, wave: float) -> void:
	_ghost_time = _ghost_time + delta if pose == _ghost_last else delta
	_ghost_last = pose
	var posed := _scratch()
	if pose == GhostPose.FLOAT:
		_clips.sample("zombie_idle", _time, posed, 1.0)
		if lean > 0.0:
			_clips.sample("zombie_walk", _time, posed, minf(lean, 1.0))
	else:
		# A garra recua durante o aviso e desce no começo do bote.
		var at := minf(_ghost_time * 1.45, SCRATCH_SWING)
		if pose == GhostPose.LUNGE_STRIKE:
			at = SCRATCH_SWING + minf(_ghost_time, 0.14) + maxf(0.0, _ghost_time - 0.3) * 1.6
		_clips.sample("scratch", at, posed, 1.0)
	for bone_name: String in _bones:
		if bone_name.begins_with("Spine") or bone_name in ["Neck", "Head"] or bone_name.ends_with("Shoulder") \
				or bone_name.ends_with("Arm") or bone_name.ends_with("Hand"):
			_target[_bones[bone_name]] = posed[_bones[bone_name]]
	# A cabeça continua torta e procurando o caçador.
	_rotate("Neck", Vector3(20.0, 0, 0))
	_rotate("Head", Vector3(18.0 + 0.6 * rad_to_deg(look_pitch), 4.0 * drift, 8.0 + 3.0 * wave))


func _begin_pose(delta: float) -> void:
	_time += delta
	_target.fill(Quaternion.IDENTITY)


func _arm(limb: String, side: float, drop: float, reach: float, elbow: float, curl: float,
		weight := 1.0, palm_target := Vector3.ZERO) -> void:
	var shoulders := Quaternion(Vector3.RIGHT, deg_to_rad(reach)) * Quaternion(Vector3.FORWARD, deg_to_rad(side * drop))
	_set_rotation(limb + "Arm", shoulders, weight)
	_bend(limb + "ForeArm", limb + "Hand", Vector3.FORWARD, elbow, weight)
	var wrist := limb + "Hand"
	var forward := _direction(wrist, wrist + "Middle1")
	var across := _direction(wrist, wrist + "Index1") - _direction(wrist, wrist + "Pinky1")
	var palm := forward.cross(across).normalized() * -side
	_turn_palm(wrist, forward, palm, Vector3.LEFT * side if palm_target == Vector3.ZERO else palm_target, weight)
	for digit in DIGITS.size():
		var chain := wrist + str(DIGITS[digit])
		var amount := curl * float(DIGIT_CURL[digit])
		var toward := (palm - across.normalized() * 0.7).normalized() if digit == 0 else palm
		_bend(chain + "1", chain + "2", toward, amount, weight)
		_bend(chain + "2", chain + "3", toward, amount * 0.82, weight)
		_bend(chain + "3", chain + "4", toward, amount * 0.50, weight)


func _turn_palm(wrist: String, forward: Vector3, palm: Vector3, toward: Vector3, weight: float) -> void:
	if not _bones.has(wrist) or palm.is_zero_approx():
		return
	var hand := _bones[wrist]
	var frame := skeleton.get_bone_rest(hand).basis
	var parent := skeleton.get_bone_parent(hand)
	while parent >= 0:
		frame = skeleton.get_bone_rest(parent).basis * Basis(_target[parent]) * frame
		parent = skeleton.get_bone_parent(parent)
	var posed := _character_to_skeleton.inverse() * frame.orthonormalized() * _rest_axes[hand]
	var long_axis := (posed * forward).normalized()
	var aim := toward.slide(long_axis)
	if aim.length_squared() > 0.06:
		var twist := (posed * palm).signed_angle_to(aim, long_axis)
		_set_rotation(wrist, Quaternion(forward, clampf(twist, -1.30, 1.30)), weight)


func _direction(from: String, to: String) -> Vector3:
	if not _bones.has(from) or not _bones.has(to):
		return Vector3.ZERO
	var start := skeleton.get_bone_global_rest(_bones[from]).origin
	var end := skeleton.get_bone_global_rest(_bones[to]).origin
	return (_character_to_skeleton.inverse() * (end - start)).normalized()


func _bend(bone: String, next: String, toward: Vector3, degrees: float, weight: float) -> void:
	var axis := _direction(bone, next).cross(toward).normalized()
	if not axis.is_zero_approx():
		_set_rotation(bone, Quaternion(axis, deg_to_rad(degrees)), weight)


func _set_rotation(bone: String, rotation: Quaternion, weight: float) -> void:
	var index := _bones.get(bone, -1) as int
	if index < 0:
		return
	var axis := _rest_axes[index].get_rotation_quaternion()
	_target[index] = _target[index].slerp(axis * rotation * axis.inverse(), weight)


func _rotate(bone: String, degrees: Vector3) -> void:
	if not _bones.has(bone) or degrees.is_zero_approx():
		return
	var index := _bones[bone]
	_target[index] = _target[index] * Quaternion((_rest_axes[index] * degrees).normalized(), deg_to_rad(degrees.length()))


func _apply_pose(hips_offset: Vector3, weight: float) -> void:
	var hips := _bones["Hips"]
	var parent := skeleton.get_bone_parent(hips)
	var offset := _character_to_skeleton * hips_offset / _height_scale
	if parent >= 0:
		offset = skeleton.get_bone_global_rest(parent).basis.inverse() * offset
	var translation := skeleton.get_bone_pose_position(hips).lerp(_hips_rest + offset, weight)
	skeleton.set_bone_pose_position(hips, translation)
	for bone: int in _bones.values():
		var rotation := skeleton.get_bone_pose_rotation(bone).slerp(_rest_rotations[bone] * _target[bone], weight)
		skeleton.set_bone_pose_rotation(bone, rotation)
