## Corpo do Cabeça-Crua: o modelo do Tripo com poses feitas em código sobre o
## esqueleto (creature_rig.gd). Origem nos pés; frente em -Z. Cada modo é uma
## pose-alvo por osso, e o corpo desliza de uma para a outra.
extends Node3D

const HeroModel := preload("res://scripts/hero_model.gd")
const CreatureRig := preload("res://scripts/creatures/creature_rig.gd")

enum Mode { CRAWL, SNIFF, LURK, PEEK, LUNGE, DROWN, STUNNED, REST, HUSH,
	COUNT, GIGGLE, CHEAT, GALLOP, EMERGE, HOLD_DOWN, FINISH }

## Suavização das trocas de pose; convulsão e afogamento quase não suavizam.
const BLEND := 9.0

var mode := Mode.CRAWL
var _model: Node3D
var _rig := CreatureRig.new()
var _phase := 0.0
var _clock := 0.0
## osso -> Vector3(frente, giro, rolamento)
var _pose: Dictionary[String, Vector3] = {}
var _height := 0.0
var _placeholder: Array[Node3D] = []


func _ready() -> void:
	var model := HeroModel.load_model("creatures/rawhead")
	if model != null and HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 1.55, Vector3.ZERO):
		_model = Node3D.new()
		_model.add_child(model)
		add_child(_model)
		_rig.bind(model)
		return
	_build_placeholder()


func animate(delta: float, speed: float, next: int) -> void:
	mode = next as Mode
	_clock += delta
	_phase += delta * (1.6 + speed * 2.8)
	if _model == null:
		position.y = -0.45 if mode in [Mode.CRAWL, Mode.SNIFF, Mode.LURK, Mode.REST] else 0.0
		return
	var goal: Dictionary[String, Vector3] = {}
	var height := 0.0
	var gait := clampf(speed / 2.6, 0.0, 1.0)
	match mode:
		Mode.CRAWL:
			height = _crawl(goal, gait)
		Mode.SNIFF:
			height = _crawl(goal, gait * 0.6)
			# Focinho rente ao chão, varrendo de um lado ao outro.
			goal.Neck = Vector3(-0.15, sin(_clock * 2.3) * 0.35, 0)
			goal.Head = Vector3(-0.45 + absf(sin(_clock * 9.0)) * 0.08, sin(_clock * 2.3) * 0.35, 0)
		Mode.LURK, Mode.REST:
			var resting := mode == Mode.REST
			height = _crouch(goal, 1.0)
			goal.Spine = Vector3(-0.5, 0, 0)
			goal.Spine1 = Vector3(-0.35 + sin(_clock * (0.8 if resting else 1.6)) * 0.05, 0, 0)
			goal.Neck = Vector3(-0.3 if resting else 0.45, 0, 0)
			goal.Head = Vector3(-0.3 if resting else 0.35, 0.0 if resting else sin(_clock * 0.6) * 0.5, 0)
		Mode.PEEK:
			# Parado demais, a cabeça tombada de criança curiosa.
			height = _crouch(goal, 0.35)
			goal.Spine = Vector3(-0.2, 0, 0)
			goal.Neck = Vector3(0.1, 0, 0.25)
			goal.Head = Vector3(0.05, 0, 0.55 + sin(_clock * 0.7) * 0.06)
			for side: String in ["Left", "Right"]:
				goal[side + "Arm"] = Vector3(0.15, 0, 0)
				goal[side + "Hand"] = Vector3(sin(_clock * 5.0) * 0.12, 0, 0)
		Mode.HUSH:
			# O "shhh" da enfermeira: um dedo à boca, antes de vir.
			height = _crouch(goal, 0.3)
			goal.Spine1 = Vector3(-0.2, 0, 0)
			goal.Head = Vector3(-0.1, 0, -0.35)
			goal.RightArm = Vector3(0.9, 0.35, 0)
			goal.RightForeArm = Vector3(2.0, 0.3, 0)
			goal.RightHand = Vector3(0.3, 0, 0)
			goal.LeftArm = Vector3(0.2, 0, 0)
		Mode.LUNGE:
			height = _crouch(goal, 0.15)
			goal.Spine = Vector3(0.2, 0, 0)
			goal.Spine1 = Vector3(0.25, 0, 0)
			goal.Head = Vector3(0.45, 0, 0)
			for side: float in [-1.0, 1.0]:
				var limb := "Left" if side < 0.0 else "Right"
				goal[limb + "Arm"] = Vector3(2.2, 0, side * 0.5)
				goal[limb + "ForeArm"] = Vector3(0.5, 0, 0)
				goal[limb + "Hand"] = Vector3(-0.6, 0, 0)
		Mode.DROWN:
			# Os dois braços empurrando para baixo, em solavancos.
			height = _crouch(goal, 0.75)
			var push := sin(_clock * 6.5)
			goal.Spine = Vector3(-0.45 - push * 0.07, 0, sin(_clock * 3.1) * 0.08)
			goal.Spine1 = Vector3(-0.3 - push * 0.07, 0, 0)
			goal.Neck = Vector3(0.1, 0, 0)
			goal.Head = Vector3(-0.15, sin(_clock * 2.0) * 0.15, 0.3)
			for side: float in [-1.0, 1.0]:
				var limb := "Left" if side < 0.0 else "Right"
				goal[limb + "Arm"] = Vector3(1.35 + push * 0.14, 0, -side * 0.15)
				goal[limb + "ForeArm"] = Vector3(0.15 - push * 0.2, 0, 0)
				goal[limb + "Hand"] = Vector3(-0.5, 0, 0)
		Mode.STUNNED:
			height = _crouch(goal, 0.2)
			var jolt := func(seed_of: float) -> float: return sin(_clock * 37.0 + seed_of) * sin(_clock * 23.0 + seed_of * 2.0)
			goal.Spine = Vector3(0.3 + jolt.call(1.0) * 0.2, 0, jolt.call(2.0) * 0.2)
			goal.Spine1 = Vector3(0.3, 0, jolt.call(3.0) * 0.2)
			goal.Head = Vector3(0.6 + jolt.call(4.0) * 0.3, jolt.call(5.0) * 0.5, 0)
			for side: float in [-1.0, 1.0]:
				var limb := "Left" if side < 0.0 else "Right"
				goal[limb + "Arm"] = Vector3(0.5 + jolt.call(6.0 + side) * 0.3, 0, side * (0.7 + jolt.call(8.0 + side) * 0.2))
				goal[limb + "ForeArm"] = Vector3(1.4 + jolt.call(10.0 + side) * 0.4, 0, 0)
		Mode.COUNT:
			# De rosto coberto, balançando de leve no compasso da conta.
			height = _crouch(goal, 0.3)
			goal.Spine = Vector3(-0.12 + sin(_clock * 2.0) * 0.03, sin(_clock * 1.0) * 0.05, 0)
			goal.Head = Vector3(-0.25, 0, 0)
			for side: float in [-1.0, 1.0]:
				_cover(goal, side)
		Mode.CHEAT:
			# Um braço escorrega, a cabeça vira, e um olho aparece.
			height = _crouch(goal, 0.3)
			goal.Head = Vector3(0.05, 0.45 + sin(_clock * 0.8) * 0.06, 0.3)
			_cover(goal, -1.0)
			_reach(goal, 1.0, Vector3(0.82, 1.41, -0.2), Vector3(0.17, -0.38, -0.47), 0.7)
		Mode.GIGGLE:
			# Espia rindo: a mão na boca e os ombros aos pulos.
			height = _crouch(goal, 0.5)
			var hop := absf(sin(_clock * 8.0)) * 0.1
			goal.Spine1 = Vector3(-0.15 - hop, 0, 0)
			goal.Head = Vector3(0.1 + hop, 0, 0.5)
			_reach(goal, 1.0, Vector3(1.31, 0.78, 0.04), Vector3(-0.38, 0.43, -0.19), 0.92)
			goal.LeftArm = Vector3(0.3, 0, -0.1)
		Mode.GALLOP:
			height = _gallop(goal)
		Mode.EMERGE:
			# Sai do ralo: os braços primeiro, o corpo puxado atrás.
			var heave := absf(sin(_clock * 2.2))
			height = -0.5 + heave * 0.12
			goal.Hips = Vector3(-0.9, 0, sin(_clock * 2.2) * 0.1)
			goal.Spine1 = Vector3(0.3, 0, 0)
			goal.Neck = Vector3(0.6, 0, 0)
			goal.Head = Vector3(0.5, 0, 0)
			for side: float in [-1.0, 1.0]:
				var limb := "Left" if side < 0.0 else "Right"
				var pull := sin(_clock * 2.2) * side
				goal[limb + "Arm"] = Vector3(1.9 + pull * 0.4, 0, side * 0.35)
				goal[limb + "ForeArm"] = Vector3(0.5 - pull * 0.4, 0, 0)
				goal[limb + "Hand"] = Vector3(-0.5, 0, 0)
		Mode.HOLD_DOWN:
			# Ajeita quem perdeu: inclinado, as duas mãos à frente, sem pressa.
			height = _crouch(goal, 0.0)
			goal.Hips = Vector3(0.18, 0, 0)
			goal.Spine = Vector3(0.22, 0, sin(_clock * 0.7) * 0.06)
			goal.Spine1 = Vector3(0.15, 0, 0)
			goal.Head = Vector3(0.1, sin(_clock * 0.5) * 0.2, 0.35)
			for side: float in [-1.0, 1.0]:
				var limb := "Left" if side < 0.0 else "Right"
				goal[limb + "Arm"] = Vector3(1.25 + sin(_clock * 1.3 + side) * 0.12, 0, -side * 0.1)
				goal[limb + "ForeArm"] = Vector3(0.35 + sin(_clock * 1.7 + side) * 0.15, 0, 0)
		Mode.FINISH:
			# De pé quanto consegue, o dedo nos lábios.
			height = _crouch(goal, 0.0)
			goal.Hips = Vector3(0.22, 0, 0)
			goal.Spine = Vector3(0.3, 0, 0)
			goal.Spine1 = Vector3(0.25, 0, 0)
			goal.Neck = Vector3(0.05, 0, 0)
			goal.Head = Vector3(-0.3, 0, 0.12)
			_reach(goal, 1.0, Vector3(0.75, 1.27, 0.16), Vector3(0.16, -0.92, 0.4), 1.0)
			goal.LeftArm = Vector3(0.1, 0, 0)
			for finger: String in ["Middle", "Ring"]:
				for joint in range(1, 4):
					goal["RightHand%s%d" % [finger, joint]] = Vector3(-0.75, 0, 0)
	var weight := 1.0 - exp(-(30.0 if mode in [Mode.STUNNED, Mode.DROWN] else BLEND) * delta)
	for bone: String in _pose:
		if not goal.has(bone):
			goal[bone] = Vector3.ZERO
	for bone: String in goal:
		_pose[bone] = _pose.get(bone, Vector3.ZERO).lerp(goal[bone], weight)
		var turn := _pose[bone]
		_rig.turn(bone, turn.x, turn.y, turn.z)
	_height = lerpf(_height, height, weight)
	_model.position.y = _height


## Um braço inteiro: ombro, cotovelo e punho, pensado para o direito e espelhado no esquerdo.
func _reach(goal: Dictionary[String, Vector3], side: float, shoulder: Vector3, elbow: Vector3, wrist: float) -> void:
	var limb := "Left" if side < 0.0 else "Right"
	goal[limb + "Arm"] = Vector3(shoulder.x, shoulder.y * side, shoulder.z * side)
	goal[limb + "ForeArm"] = Vector3(elbow.x, elbow.y * side, elbow.z * side)
	goal[limb + "Hand"] = Vector3(wrist, 0, 0)


## Mão em cima dos olhos.
func _cover(goal: Dictionary[String, Vector3], side: float) -> void:
	_reach(goal, side, Vector3(0.97, 0.74, -0.32), Vector3(-0.01, 0.51, -0.58), 0.45)


## Corrida de quatro: as mãos batem juntas, depois os pés, e a coluna se dobra no meio.
func _gallop(goal: Dictionary[String, Vector3]) -> float:
	var beat := _phase * 0.9
	var reach := sin(beat)
	goal.Hips = Vector3(-0.8 - reach * 0.15, 0, 0)
	goal.Spine = Vector3(reach * 0.25, 0, sin(beat * 0.5) * 0.08)
	goal.Spine1 = Vector3(reach * 0.2, 0, 0)
	goal.Neck = Vector3(0.55, 0, 0)
	goal.Head = Vector3(0.35 - reach * 0.1, 0, 0)
	for side: float in [-1.0, 1.0]:
		var limb := "Left" if side < 0.0 else "Right"
		var late := side * 0.35
		goal[limb + "Arm"] = Vector3(0.9 + sin(beat + late) * 0.85, 0, side * 0.12)
		goal[limb + "ForeArm"] = Vector3(maxf(0.0, cos(beat + late)) * 0.8, 0, 0)
		goal[limb + "Hand"] = Vector3(-sin(beat + late) * 0.5, 0, 0)
		goal[limb + "UpLeg"] = Vector3(0.75 - sin(beat + late) * 0.75, 0, 0)
		goal[limb + "Leg"] = Vector3(-0.3 - maxf(0.0, -cos(beat + late)) * 0.8, 0, 0)
	return -0.12 + maxf(0.0, cos(beat)) * 0.16


## Agachado: quanto o quadril desce e quanto joelhos dobram, de 0 a 1. O repouso
## do modelo já é curvado, então os ângulos são pequenos.
func _crouch(goal: Dictionary[String, Vector3], amount: float) -> float:
	for side: String in ["Left", "Right"]:
		goal[side + "UpLeg"] = Vector3(0.7 * amount, 0, 0)
		goal[side + "Leg"] = Vector3(-0.9 * amount, 0, 0)
		goal[side + "Foot"] = Vector3(0.3 * amount, 0, 0)
	return -0.2 * amount


## De quatro, rente à água: mãos e pés alternados, cabeça erguida para ouvir.
func _crawl(goal: Dictionary[String, Vector3], gait: float) -> float:
	goal.Hips = Vector3(-0.85, sin(_phase) * gait * 0.12, 0)
	goal.Spine = Vector3(0, -sin(_phase) * gait * 0.14, 0)
	goal.Spine1 = Vector3(sin(_clock * 1.7) * 0.03, 0, 0)
	goal.Neck = Vector3(0.55, 0, 0)
	goal.Head = Vector3(0.35, sin(_clock * 0.9) * 0.25 * (1.0 - gait), 0)
	for side: float in [-1.0, 1.0]:
		var limb := "Left" if side < 0.0 else "Right"
		var step := sin(_phase) * side
		var lift := maxf(0.0, cos(_phase) * side)
		goal[limb + "UpLeg"] = Vector3(0.8 - step * gait * 0.45, 0, 0)
		goal[limb + "Leg"] = Vector3(-0.2 - lift * gait * 0.5, 0, 0)
		goal[limb + "Foot"] = Vector3(lift * gait * 0.4, 0, 0)
		goal[limb + "Arm"] = Vector3(0.75 + step * gait * 0.55 + lift * gait * 0.2, 0, side * 0.1)
		goal[limb + "ForeArm"] = Vector3(lift * gait * 0.7, 0, 0)
		goal[limb + "Hand"] = Vector3(0.3 - lift * gait * 0.5, 0, 0)
	return -0.14 + absf(cos(_phase)) * gait * 0.05


## Sem o GLB, um vulto curvado de cápsulas só para o jogo continuar jogável.
func _build_placeholder() -> void:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("#6e2a24")
	skin.roughness = 0.35
	for part: Array in [[Vector3(0, 0.9, 0.05), 0.25, 0.9], [Vector3(0, 1.35, -0.25), 0.22, 0.45]]:
		var mesh := CapsuleMesh.new()
		mesh.radius = part[1]
		mesh.height = part[2]
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.material_override = skin
		node.position = part[0]
		add_child(node)
		_placeholder.append(node)
