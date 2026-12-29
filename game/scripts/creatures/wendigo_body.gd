## Corpo provisório do Wendigo (silhueta esquelética) até o modelo do Tripo.
## Origem nos pés; frente em -Z. Sem galhada: a figura evita iconografia indígena.
extends Node3D

const HeroModel := preload("res://scripts/hero_model.gd")
const CreatureRig := preload("res://scripts/creatures/creature_rig.gd")

var _model: Node3D
var _rig := CreatureRig.new()

var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _torso: Node3D
var _phase := 0.0


func _ready() -> void:
	var model := HeroModel.load_model("creatures/wendigo")
	if model != null and HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 2.6, Vector3.ZERO):
		_model = Node3D.new()
		_model.add_child(model)
		add_child(_model)
		_rig.bind(model)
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


## crouch: agachado no galho · strike: braços à frente no bote.
func animate(delta: float, speed: float, crouch: bool, strike: float) -> void:
	_phase += delta * (2.0 + speed * 2.4)
	var swing := sin(_phase) * clampf(speed / 3.0, 0.05, 0.8)
	if _model != null:
		_rig.walk(_phase, clampf(speed / 3.0, 0.0, 1.0), strike, 1.0 if crouch else 0.0)
		_model.position.y = (-0.45 if crouch else 0.0) + absf(swing) * 0.05
		return
	for i in range(2):
		var side := 1.0 if i == 0 else -1.0
		_legs[i].rotation.x = (1.1 if crouch else 0.0) + swing * side * 0.7
		_arms[i].rotation.x = -swing * side * 0.6 + strike * 1.5 + (0.5 if crouch else 0.0)
	_torso.rotation.x = -(0.75 if crouch else 0.32) - strike * 0.25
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
