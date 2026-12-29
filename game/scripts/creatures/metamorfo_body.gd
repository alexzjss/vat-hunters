## A forma verdadeira: o modelo sem rosto, animado por código sobre o esqueleto.
## Origem nos pés; frente em -Z. O modelo vem em T, olhando para +X: as rotações
## são dadas nos eixos dele (Z leva um membro caído para a frente).
extends Node3D

const HeroModel := preload("res://scripts/hero_model.gd")
const Townsfolk := preload("res://scripts/creatures/townsfolk.gd")
const Eyes := preload("res://scripts/creatures/metamorfo_eyes.gd")
const CreatureClips := preload("res://scripts/creatures/creature_clips.gd")

enum Pose { IDLE, WATCH, WALK, STALK, GRAB, UNMASK }

const HEIGHT := 1.85
const PREFIX := "mixamorig_"
const BLEND := 9.0

var pose := Pose.IDLE
var _skeleton: Skeleton3D
var _model: Node3D
var _bones: Dictionary[String, int] = {}
var _current: Dictionary[String, Quaternion] = {}
var _clock := 0.0
var _phase := 0.0
var _twitch := 0.0
var _twitch_wait := 1.0
var _clips := CreatureClips.new()
var _walking := 0.0
var _stalking := 0.0


func _ready() -> void:
	var model := HeroModel.load_model("creatures/metamorfo_sem_rosto")
	if model == null or not HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, HEIGHT, Vector3.ZERO):
		if model != null:
			model.free()
		# Sem o modelo, um manequim liso ainda denuncia a falta de rosto.
		add_child(Townsfolk.build(4, false))
		return
	_model = Node3D.new()
	_model.add_child(model)
	add_child(_model)
	for found: Skeleton3D in model.find_children("*", "Skeleton3D", true, false):
		_skeleton = found
	if _skeleton != null:
		for i in range(_skeleton.get_bone_count()):
			_bones[_skeleton.get_bone_name(i).trim_prefix(PREFIX)] = i
		_clips.bind(_model, _skeleton)
	animate(1.0, 0.0)


## Olhos que só a instantânea enxerga, pintados nas órbitas do próprio modelo.
func add_photo_eyes() -> void:
	if not rigged() or not Eyes.apply(self, "faceless"):
		Townsfolk.add_white_eyes(self, 1.69, -0.14, 0.045)


func rigged() -> bool:
	return _bones.has("Hips")


func bone_rotation(bone: String) -> Quaternion:
	return _skeleton.get_bone_pose_rotation(_bones[bone])


## speed em m/s: a passada acompanha o deslocamento para os pés não patinarem.
func animate(delta: float, speed: float) -> void:
	if not rigged():
		return
	_clock += delta
	# Ossos que só os clipes mexem voltam ao repouso antes de cada pose.
	if _clips.is_bound():
		for bone: String in ["Hips", "LeftShoulder", "RightShoulder", "LeftHand", "RightHand", "LeftToeBase", "RightToeBase"]:
			if _bones.has(bone):
				_skeleton.set_bone_pose_rotation(_bones[bone], _skeleton.get_bone_rest(_bones[bone]).basis.get_rotation_quaternion())
	_phase += delta * speed * 3.4
	_twitch_wait -= delta
	if _twitch_wait <= 0.0:
		_twitch_wait = randf_range(1.2, 3.5)
		_twitch = 1.0
	_twitch = move_toward(_twitch, 0.0, delta * 6.0)
	var weight := 1.0 - exp(-BLEND * delta)
	var gait := clampf(speed / 2.6, 0.0, 1.0)
	var breath := sin(_clock * 1.6) * 0.03
	# Valores em repouso: braços caídos, um pouco abertos.
	var lower := 1.36
	var arm := [0.02, 0.02]
	var elbow := [0.12, 0.12]
	var thigh := [0.0, 0.0]
	var knee := [0.0, 0.0]
	var lean := 0.0
	var head_pitch := 0.0
	var head_roll := 0.0
	var head_yaw := 0.0
	var twist := 0.0
	var sink := 0.0
	var step := sin(_phase)
	match pose:
		Pose.WATCH:
			# Imóvel demais: só a cabeça pende, aos solavancos.
			head_roll = 0.62 + _twitch * 0.3
			head_pitch = -0.08
			lean = -0.04
			arm = [-0.04, -0.04]
		Pose.WALK, Pose.IDLE:
			for i in range(2):
				var side := 1.0 if i == 0 else -1.0
				thigh[i] = step * side * 0.55 * gait
				knee[i] = -maxf(0.0, cos(_phase) * side) * 0.8 * gait
				arm[i] = -step * side * 0.35 * gait + breath
			twist = step * 0.07 * gait
			head_roll = _twitch * 0.15
		Pose.STALK:
			# Curvado, braços soltos à frente, passos longos e lentos.
			sink = 0.13
			lean = -0.5
			head_pitch = 0.45
			head_roll = 0.2 + _twitch * 0.35
			for i in range(2):
				var side := 1.0 if i == 0 else -1.0
				thigh[i] = 0.45 + step * side * 0.5 * gait
				knee[i] = -0.85 - maxf(0.0, cos(_phase) * side) * 0.6 * gait
				arm[i] = 0.55 - step * side * 0.25 * gait
				elbow[i] = 0.55 + breath
		Pose.GRAB:
			lean = -0.35
			head_pitch = 0.25
			lower = 0.5
			arm = [1.45, 1.3]
			elbow = [0.5, 0.65]
			thigh = [0.45, -0.25]
			knee = [-0.5, -0.15]
		Pose.UNMASK:
			# O corpo não se decide: ombros e cabeça convulsionam.
			var shake := sin(_clock * 31.0) * 0.16 + sin(_clock * 19.0) * 0.1
			lean = 0.18 + shake * 0.3
			head_pitch = -0.5 + shake
			head_yaw = shake * 1.6
			head_roll = shake
			lower = 0.85 + shake
			arm = [0.35 - shake, 0.2 + shake]
			elbow = [1.1 + shake, 1.3 - shake]
			twist = shake * 0.4
			knee = [-0.25, -0.15]
			thigh = [0.15, 0.1]
	for i in range(2):
		var limb := "Left" if i == 0 else "Right"
		var side := -1.0 if i == 0 else 1.0
		_turn(limb + "Arm", Quaternion(Vector3.BACK, arm[i]) * Quaternion(Vector3.RIGHT, side * lower), weight)
		_turn(limb + "ForeArm", Quaternion(Vector3.UP, side * elbow[i]), weight)
		_turn(limb + "UpLeg", Quaternion(Vector3.BACK, thigh[i]), weight)
		_turn(limb + "Leg", Quaternion(Vector3.BACK, knee[i]), weight)
		_turn(limb + "Foot", Quaternion(Vector3.BACK, -(thigh[i] + knee[i]) * 0.7), weight)
	_turn("Spine", Quaternion(Vector3.UP, twist) * Quaternion(Vector3.BACK, lean * 0.6), weight)
	_turn("Spine1", Quaternion(Vector3.BACK, lean * 0.4 + breath), weight)
	_turn("Neck", Quaternion(Vector3.BACK, head_pitch * 0.4), weight)
	_turn("Head", Quaternion(Vector3.UP, head_yaw) * Quaternion(Vector3.RIGHT, head_roll)
		* Quaternion(Vector3.BACK, head_pitch * 0.6), weight)
	var bob := absf(cos(_phase)) * 0.035 * gait
	_model.position.y = lerpf(_model.position.y, bob - sink, weight) if not _clips.is_bound() else bob - sink
	_play_clips(delta, gait)


## Parado e andando como gente; espreitando, arrastado como morto. Observar,
## agarrar e trocar de cara seguem como poses próprias.
func _play_clips(delta: float, gait: float) -> void:
	if not _clips.is_bound():
		return
	_walking = move_toward(_walking, 1.0 if pose in [Pose.IDLE, Pose.WALK] else 0.0, delta * 4.0)
	_stalking = move_toward(_stalking, 1.0 if pose == Pose.STALK else 0.0, delta * 4.0)
	var cycle := _phase / TAU
	var body := ["Hips", "Spine", "Neck", "Head", "Shoulder", "Arm", "Hand", "Leg", "Foot", "Toe"]
	var lift := _clips.overlay("idle", _clock, body, _walking * (1.0 - gait))
	lift += _clips.overlay("walk", cycle * _clips.length("walk"), body, _walking * gait)
	lift += _clips.overlay("zombie_idle", _clock, body, _stalking * (1.0 - gait))
	lift += _clips.overlay("zombie_walk", cycle * _clips.length("zombie_walk"), body, _stalking * gait)
	_model.position.y += lift
	# O tique de cabeça continua denunciando que não é gente.
	if _bones.has("Head") and _twitch > 0.0:
		var head := _bones["Head"]
		_skeleton.set_bone_pose_rotation(head, _skeleton.get_bone_pose_rotation(head)
			* Quaternion(Vector3.RIGHT, _twitch * 0.25 * (_walking + _stalking)))


func _turn(bone: String, swing: Quaternion, weight: float) -> void:
	var i: int = _bones.get(bone, -1)
	if i < 0:
		return
	var blended: Quaternion = (_current.get(bone, swing) as Quaternion).slerp(swing, weight)
	_current[bone] = blended
	var frame := _skeleton.get_bone_global_rest(i).basis.get_rotation_quaternion()
	var rest := _skeleton.get_bone_rest(i).basis.get_rotation_quaternion()
	_skeleton.set_bone_pose_rotation(i, (rest * (frame.inverse() * blended * frame)).normalized())
