## Corpo provisório do Wendigo (silhueta esquelética) até o modelo do Tripo.
## Origem nos pés; frente em -Z. Sem galhada: a figura evita iconografia indígena.
extends Node3D

const HeroModel := preload("res://scripts/hero_model.gd")
const CreatureRig := preload("res://scripts/creatures/creature_rig.gd")
const CreatureClips := preload("res://scripts/creatures/creature_clips.gd")

var _model: Node3D
var _rig := CreatureRig.new()
var _clips := CreatureClips.new()
var _striding := 0.0
## No salto entre copas: 1 subindo, -1 caindo sobre o próximo tronco.
var rise := 0.0

var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _torso: Node3D
var _phase := 0.0
var _time := 0.0
var _clip := &""
var _clip_time := 0.0
## Pose atual, suavizada: osso → (frente, giro, abertura) e o corpo inteiro.
var _current: Dictionary = {}
var _lift := 0.0
var _lean := 0.0

const CLIPS := {&"strike": 0.75, &"grab": 0.8, &"scream": 1.3}
## Ossos que as poses tocam; os ausentes numa pose voltam ao repouso.
const BONES := ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head",
	"LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand",
	"LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]


func _ready() -> void:
	var model := HeroModel.load_model("creatures/wendigo")
	if model != null and HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 2.6, Vector3.ZERO):
		_model = Node3D.new()
		_model.add_child(model)
		add_child(_model)
		_rig.bind(model)
		_clips.bind(_model, _rig.skeleton)
		return
	var hide := StandardMaterial3D.new()
	hide.albedo_color = Color("#4a443f")
	hide.roughness = 0.86
	var noise := FastNoiseLite.new()
	noise.frequency = 0.09
	var grain := NoiseTexture2D.new()
	grain.as_normal_map = true
	grain.bump_strength = 9.0
	grain.noise = noise
	hide.normal_enabled = true
	hide.normal_texture = grain
	hide.uv1_triplanar = true
	var dark := hide.duplicate() as StandardMaterial3D
	dark.albedo_color = Color("#241f1d")
	_torso = Node3D.new()
	_torso.position.y = 1.45
	_torso.rotation.x = -0.32
	add_child(_torso)
	_limb(_torso, Vector3(0, -0.05, 0), Vector3(0, 0.45, 0), 0.09, hide)
	_limb(_torso, Vector3(0, 0.45, 0), Vector3(0, 0.75, 0), 0.2, hide)
	for i in range(5):
		var y := 0.34 + i * 0.09
		for side: float in [-1.0, 1.0]:
			_limb(_torso, Vector3(0, y + 0.04, 0.1), Vector3(side * 0.19, y, -0.14), 0.018, dark)
	var head := _sphere(_torso, Vector3(0, 0.98, -0.12), 0.15, hide)
	head.scale = Vector3(0.85, 1.0, 1.25)
	_sphere(_torso, Vector3(0, 0.89, -0.29), 0.075, dark).scale = Vector3(1, 0.7, 1.4)
	var eye := StandardMaterial3D.new()
	eye.albedo_color = Color("#dfe9ff")
	eye.emission_enabled = true
	eye.emission = Color("#c9dcff")
	eye.emission_energy_multiplier = 2.2
	for side: float in [-1.0, 1.0]:
		_sphere(_torso, Vector3(side * 0.06, 1.0, -0.29), 0.018, eye)
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.24, 0.7, 0)
		_torso.add_child(arm)
		_limb(arm, Vector3.ZERO, Vector3(side * 0.16, -0.62, 0.04), 0.055, hide)
		_limb(arm, Vector3(side * 0.16, -0.62, 0.04), Vector3(side * 0.2, -1.32, -0.24), 0.038, hide)
		for claw in range(3):
			var from := Vector3(side * 0.2 + (claw - 1) * 0.035, -1.32, -0.24)
			_limb(arm, from, from + Vector3((claw - 1) * 0.03, -0.26, -0.08), 0.009, dark)
		_arms.append(arm)
		var leg := Node3D.new()
		leg.position = Vector3(side * 0.13, 1.45, 0)
		add_child(leg)
		_limb(leg, Vector3.ZERO, Vector3(side * 0.04, -0.72, -0.22), 0.07, hide)
		_limb(leg, Vector3(side * 0.04, -0.72, -0.22), Vector3(side * 0.05, -1.43, 0.02), 0.045, hide)
		_limb(leg, Vector3(side * 0.05, -1.43, 0.02), Vector3(side * 0.05, -1.43, -0.24), 0.04, dark)
		_legs.append(leg)


## Golpe, agarrão e grito: tocam por cima da pose corrente.
func play(clip: StringName) -> void:
	if CLIPS.has(clip):
		_clip = clip
		_clip_time = 0.0


## mode: "" no chão (parado, andando ou correndo pela velocidade), "perch" na copa,
## "vault" saltando entre troncos ou para o chão, "land" agachado no pouso, "warn" pronto para o bote, "leap", "drag", "stunned", "flee" ou "dead".
func animate(delta: float, speed: float, mode: StringName = &"") -> void:
	_time += delta
	if _clip != &"":
		_clip_time += delta
		if _clip_time >= float(CLIPS[_clip]):
			_clip = &""
	var gait := clampf(speed / 2.2, 0.0, 1.0)
	var run := smoothstep(2.6, 4.2, speed)
	_phase = fposmod(_phase + delta * (1.5 + speed * 2.1), TAU * 2.0)
	if _model == null:
		_animate_fallback(speed, mode)
		return
	var pose := {}
	var lift := 0.0
	var lean := 0.0
	var sharp := 9.0
	match mode:
		&"perch", &"warn":
			var ready := 1.0 if mode == &"warn" else 0.0
			lift = -0.55 - 0.12 * ready
			lean = -0.25 - 0.3 * ready
			_legs_pose(pose, 1.25 + 0.2 * ready, -1.9 - 0.2 * ready, 0.75)
			_both(pose, "Arm", 0.75 + 0.35 * ready, 0.0, 0.45)
			_both(pose, "ForeArm", 0.75)
			_both(pose, "Hand", -0.5)
			pose["Spine"] = Vector3(-0.45, 0, 0)
			pose["Spine1"] = Vector3(-0.3 + sin(_time * 1.7) * 0.03, 0, 0)
			pose["Neck"] = Vector3(0.45, sin(_time * 0.8) * 0.5 * (1.0 - ready), 0)
			pose["Head"] = Vector3(0.25, sin(_time * 0.8) * 0.3 * (1.0 - ready), sin(_time * 2.9) * 0.12)
		&"vault":
			# Impulso esticado; na queda, braços à frente e pernas recolhidas para agarrar.
			sharp = 20.0
			var catching := clampf(0.5 - rise, 0.0, 1.0)
			lift = -0.15
			lean = lerpf(-1.15, -0.45, catching)
			_both(pose, "Arm", lerpf(0.35, 2.2, catching), 0.0, 0.35)
			_both(pose, "ForeArm", lerpf(0.2, 0.55, catching))
			_both(pose, "Hand", lerpf(0.1, -0.5, catching))
			for limb: String in ["Left", "Right"]:
				var lead := 0.25 if limb == "Left" else -0.15
				pose[limb + "UpLeg"] = Vector3(lerpf(-0.6, 1.25, catching) + lead, 0, 0)
				pose[limb + "Leg"] = Vector3(lerpf(-0.35, -1.5, catching) - lead, 0, 0)
				pose[limb + "Foot"] = Vector3(lerpf(-0.3, 0.5, catching), 0, 0)
			pose["Spine"] = Vector3(lerpf(0.15, -0.35, catching), 0, 0)
			pose["Neck"] = Vector3(lerpf(0.9, 0.45, catching), 0, 0)
		&"land":
			# Pouso e impulso: fundo nas pernas, uma mão na neve.
			sharp = 22.0
			lift = -0.82
			lean = -0.45
			_legs_pose(pose, 1.45, -2.15, 0.8)
			pose["LeftArm"] = Vector3(0.95, 0, -0.3)
			pose["LeftForeArm"] = Vector3(0.15, 0, 0)
			pose["LeftHand"] = Vector3(-0.5, 0, 0)
			pose["RightArm"] = Vector3(-0.35, 0, 0.8)
			pose["RightForeArm"] = Vector3(0.6, 0, 0)
			pose["Spine"] = Vector3(-0.5, 0, 0)
			pose["Neck"] = Vector3(0.75, 0, 0)
			pose["Head"] = Vector3(0.2, 0, 0)
		&"leap":
			sharp = 18.0
			lean = -0.75
			_both(pose, "Arm", 2.25, 0.0, 0.5)
			_both(pose, "ForeArm", 0.35)
			_both(pose, "Hand", 0.45)
			pose["LeftUpLeg"] = Vector3(0.95, 0, 0)
			pose["LeftLeg"] = Vector3(-1.5, 0, 0)
			pose["RightUpLeg"] = Vector3(-0.45, 0, 0)
			pose["RightLeg"] = Vector3(-0.55, 0, 0)
			pose["Spine"] = Vector3(-0.2, 0, 0)
			pose["Neck"] = Vector3(0.65, 0, 0)
		&"drag":
			# Curvado ao chão, puxando o peso.
			lift = -0.74 + absf(sin(_phase)) * 0.04
			lean = -0.3
			_walk_legs(pose, 0.55, 0.0)
			for limb: String in ["Left", "Right"]:
				pose[limb + "UpLeg"] += Vector3(1.15, 0, 0)
				pose[limb + "Leg"] += Vector3(-1.7, 0, 0)
				pose[limb + "Foot"] += Vector3(0.55, 0, 0)
			# Braço direito para trás, fechado no tornozelo; o esquerdo ajuda a puxar.
			pose["RightShoulder"] = Vector3(-0.2, 0, 0)
			pose["RightArm"] = Vector3(0.2 - sin(_phase) * 0.06, 0, 0.35)
			pose["RightForeArm"] = Vector3(-0.1, 0, 0)
			pose["RightHand"] = Vector3(-0.4, 0, 0)
			pose["LeftArm"] = Vector3(0.3 + sin(_phase) * 0.45, 0, 0.2)
			pose["LeftForeArm"] = Vector3(0.6, 0, 0)
			pose["Spine"] = Vector3(-0.45, -0.18, 0)
			pose["Spine1"] = Vector3(-0.3, -0.1, 0)
			pose["Neck"] = Vector3(0.75, 0.12 * sin(_time * 1.3), 0)
		&"stunned":
			lift = -0.5
			lean = -0.15
			var shake := sin(_time * 17.0) * 0.1
			_legs_pose(pose, 1.0, -1.7, 0.7)
			_both(pose, "Arm", 1.35 + shake, 0.0, 0.25)
			_both(pose, "ForeArm", 1.9)
			pose["Spine"] = Vector3(-0.6, shake, 0)
			pose["Spine1"] = Vector3(-0.35, 0, 0)
			pose["Head"] = Vector3(-0.35, shake * 3.0, 0)
		&"dead":
			sharp = 3.5
			lean = -1.45
			lift = 0.18
			var writhe := sin(_time * 13.0) * 0.12
			_both(pose, "Arm", 2.4 + writhe, 0.0, 0.7)
			_both(pose, "ForeArm", 0.9 - writhe)
			_legs_pose(pose, 0.25, -0.6, 0.2)
			pose["Spine"] = Vector3(0.3 + writhe, 0, 0)
			pose["Head"] = Vector3(0.5, writhe * 2.0, 0)
		_:
			var fleeing := 1.0 if mode == &"flee" else 0.0
			var hunch := maxf(run, fleeing)
			_walk_legs(pose, gait, run)
			lift = absf(sin(_phase)) * (0.04 + 0.09 * run) * gait - 0.2 * hunch
			lean = -0.1 * gait - 0.55 * hunch
			var breath := sin(_time * 1.9) * 0.05
			for side: float in [-1.0, 1.0]:
				var limb := "Left" if side < 0.0 else "Right"
				var step := sin(_phase) * side
				# Correndo, os braços longos varrem quase até o chão.
				pose[limb + "Arm"] = Vector3(-step * gait * (0.45 + 0.75 * run) + 0.25 * run + 0.55 * fleeing + breath,
					0, side * (0.1 + 0.2 * run))
				pose[limb + "ForeArm"] = Vector3(0.25 + gait * 0.2 + run * 0.5 + maxf(0.0, -step) * run * 0.5, 0, 0)
				pose[limb + "Hand"] = Vector3(-0.15 + breath, 0, 0)
			pose["Spine"] = Vector3(-0.12 - 0.35 * hunch, sin(_phase) * gait * 0.1, 0)
			pose["Spine1"] = Vector3(-0.1 - 0.2 * hunch + breath, 0, 0)
			pose["Neck"] = Vector3(0.1 + 0.55 * hunch, sin(_time * 0.9) * 0.2 * (1.0 - gait), 0)
			pose["Head"] = Vector3(0.1 * hunch, 0, sin(_time * 2.3) * 0.07)
	if _clip != &"":
		var t := _clip_time / float(CLIPS[_clip])
		sharp = 20.0
		match _clip:
			&"strike":
				# Arma o braço atrás e rasga na diagonal.
				var wind := smoothstep(0.0, 0.45, t)
				var slash := smoothstep(0.62, 0.78, t)
				pose["RightArm"] = Vector3(lerpf(-1.1 * wind, 2.1, slash), 0, lerpf(0.9 * wind, -0.35, slash))
				pose["RightForeArm"] = Vector3(lerpf(1.2 * wind, 0.2, slash), 0, 0)
				pose["RightHand"] = Vector3(lerpf(-0.5, 0.5, slash), 0, 0)
				pose["LeftArm"] = Vector3(0.9 * wind, 0, -0.5)
				pose["Spine1"] = Vector3(lerpf(0.15, -0.55, slash), lerpf(-0.6 * wind, 0.6, slash), 0)
			&"grab":
				var close := smoothstep(0.25, 0.6, t)
				lift = -0.4 * sin(t * PI)
				lean = -0.6 * sin(t * PI)
				_both(pose, "Arm", 1.8, 0.0, lerpf(0.9, -0.1, close))
				_both(pose, "ForeArm", lerpf(0.2, 0.8, close))
				_both(pose, "Hand", lerpf(0.4, -0.7, close))
			&"scream":
				var peak := sin(clampf(t, 0.0, 1.0) * PI)
				var tremble := sin(_time * 31.0) * 0.06 * peak
				_both(pose, "Arm", 0.4 * peak, 0.0, 1.0 * peak)
				_both(pose, "ForeArm", 0.7 * peak)
				pose["Spine1"] = Vector3(0.45 * peak, 0, 0)
				pose["Neck"] = Vector3(0.5 * peak + tremble, 0, 0)
				pose["Head"] = Vector3(0.6 * peak, tremble * 3.0, 0)
	var weight := 1.0 - exp(-sharp * delta)
	for bone: String in BONES:
		var value: Vector3 = (_current.get(bone, Vector3.ZERO) as Vector3).lerp(pose.get(bone, Vector3.ZERO), weight)
		_current[bone] = value
		_rig.turn(bone, value.x, value.y, value.z)
	_lift = lerpf(_lift, lift, weight)
	_lean = lerpf(_lean, lean, weight)
	_model.position.y = _lift
	_model.rotation.x = _lean
	_play_clips(delta, mode, gait, run)


## Passada e golpe capturados; o tronco curvado e os braços longos continuam seus.
func _play_clips(delta: float, mode: StringName, gait: float, run: float) -> void:
	var on_foot := mode in [&"", &"flee"] and _clip == &""
	_striding = move_toward(_striding, gait if on_foot else 0.0, delta * 5.0)
	var cycle := fposmod(_phase / TAU, 1.0)
	var legs := ["Leg", "Foot", "Toe"]
	_clips.overlay("walk", cycle * _clips.length("walk"), legs, _striding * (1.0 - run))
	_clips.overlay("sprint", cycle * _clips.length("sprint"), legs, _striding * run)
	if _clip == &"strike":
		var t := _clip_time / float(CLIPS[_clip])
		# Recua até o meio do golpe e rasga no mesmo instante de antes (0,62 a 0,78).
		var at := 0.5 * smoothstep(0.0, 0.45, t) + 0.3 * smoothstep(0.62, 0.78, t)
		var weight := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.85, 1.0, t))
		_clips.overlay("scratch", at, ["Shoulder", "Arm", "Hand"], weight)


## Mesmo valor nos dois lados; `spread` abre o membro para fora.
func _both(pose: Dictionary, part: String, forward: float, yaw := 0.0, spread := 0.0) -> void:
	pose["Left" + part] = Vector3(forward, -yaw, -spread)
	pose["Right" + part] = Vector3(forward, yaw, spread)


func _legs_pose(pose: Dictionary, thigh: float, knee: float, foot: float) -> void:
	_both(pose, "UpLeg", thigh, 0.0, 0.18)
	_both(pose, "Leg", knee)
	_both(pose, "Foot", foot)


func _walk_legs(pose: Dictionary, gait: float, run: float) -> void:
	for side: float in [-1.0, 1.0]:
		var limb := "Left" if side < 0.0 else "Right"
		var step := sin(_phase) * side
		var swing := maxf(0.0, cos(_phase) * side)
		pose[limb + "UpLeg"] = Vector3(step * gait * (0.55 + 0.35 * run) + 0.3 * run, 0, 0)
		pose[limb + "Leg"] = Vector3(-swing * gait * (0.9 + 0.7 * run) - 0.35 * run, 0, 0)
		pose[limb + "Foot"] = Vector3(swing * gait * 0.35, 0, 0)


## Substituto de cápsulas, usado só se o modelo faltar.
func _animate_fallback(speed: float, mode: StringName) -> void:
	var crouch := mode in [&"perch", &"warn", &"stunned"]
	var swing := sin(_phase) * clampf(speed / 3.0, 0.05, 0.8)
	var reach := 1.5 if mode in [&"leap", &"drag"] or _clip != &"" else 0.0
	for i in range(2):
		var side := 1.0 if i == 0 else -1.0
		_legs[i].rotation.x = (1.1 if crouch else 0.0) + swing * side * 0.7
		_arms[i].rotation.x = -swing * side * 0.6 + reach + (0.5 if crouch else 0.0)
	_torso.rotation.x = -(0.75 if crouch else 0.32)
	_torso.position.y = (1.15 if crouch else 1.45) + sin(_phase * 0.5) * 0.025


func _limb(parent: Node3D, from: Vector3, to: Vector3, radius: float, material: Material) -> void:
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = from.distance_to(to) + radius * 2.0
	mesh.radial_segments = 10
	mesh.rings = 3
	var limb := MeshInstance3D.new()
	limb.mesh = mesh
	limb.material_override = material
	limb.position = (from + to) * 0.5
	limb.quaternion = Quaternion(Vector3.UP, from.direction_to(to))
	parent.add_child(limb)


func _sphere(parent: Node3D, at: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	parent.add_child(node)
	return node
