## Corpo provisório do Rawhead (curvado, cabeça sem pele) até o modelo do Tripo.
## Origem nos pés; frente em -Z.
extends Node3D

const HeroModel := preload("res://scripts/hero_model.gd")
const CreatureRig := preload("res://scripts/creatures/creature_rig.gd")

var _model: Node3D
var _rig := CreatureRig.new()

var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _head: Node3D
var _phase := 0.0


func _ready() -> void:
	var model := HeroModel.load_model("creatures/rawhead")
	if model != null and HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 1.55, Vector3.ZERO):
		_model = Node3D.new()
		_model.add_child(model)
		add_child(_model)
		_rig.bind(model)
		return
	var flesh := _skin(Color("#6e2a24"), 0.32)
	var pale := _skin(Color("#8b6a5c"), 0.55)
	var bone := _skin(Color("#c9bb9c"), 0.45)
	_limb(self, Vector3(0, 0.75, 0.25), Vector3(0, 1.15, -0.1), 0.27, pale)
	_limb(self, Vector3(0, 1.1, -0.05), Vector3(0, 1.25, -0.3), 0.2, flesh)
	_head = Node3D.new()
	_head.position = Vector3(0, 1.28, -0.48)
	add_child(_head)
	_sphere(_head, Vector3.ZERO, 0.24, flesh).scale = Vector3(1.05, 0.95, 1.1)
	_sphere(_head, Vector3(0, -0.14, -0.12), 0.15, flesh).scale = Vector3(1.15, 0.6, 1.2)
	for i in range(9):
		var x := (i - 4) * 0.034
		_limb(_head, Vector3(x, -0.08, -0.27), Vector3(x, -0.14, -0.29), 0.009, bone)
	var eye := StandardMaterial3D.new()
	eye.albedo_color = Color("#d8c27a")
	eye.emission_enabled = true
	eye.emission = Color("#e0c060")
	eye.emission_energy_multiplier = 1.6
	for side: float in [-1.0, 1.0]:
		_sphere(_head, Vector3(side * 0.09, 0.03, -0.23), 0.027, eye)
		var arm := Node3D.new()
		arm.position = Vector3(side * 0.3, 1.15, -0.1)
		add_child(arm)
		_limb(arm, Vector3.ZERO, Vector3(side * 0.22, -0.5, -0.08), 0.085, pale)
		_limb(arm, Vector3(side * 0.22, -0.5, -0.08), Vector3(side * 0.18, -1.0, -0.38), 0.065, flesh)
		for claw in range(4):
			var from := Vector3(side * 0.18 + (claw - 1.5) * 0.045, -1.0, -0.38)
			_limb(arm, from, from + Vector3((claw - 1.5) * 0.02, -0.13, -0.13), 0.013, bone)
		_arms.append(arm)
		var leg := Node3D.new()
		leg.position = Vector3(side * 0.18, 0.75, 0.25)
		add_child(leg)
		_limb(leg, Vector3.ZERO, Vector3(side * 0.14, -0.3, -0.25), 0.1, pale)
		_limb(leg, Vector3(side * 0.14, -0.3, -0.25), Vector3(side * 0.16, -0.73, 0.02), 0.07, flesh)
		_legs.append(leg)


func animate(delta: float, speed: float, strike: float, stunned: bool) -> void:
	_phase += delta * (2.4 + speed * 2.6)
	var swing := sin(_phase) * clampf(speed / 3.0, 0.06, 0.8)
	if _model != null:
		_rig.walk(_phase, clampf(speed / 3.0, 0.0, 1.0), strike, 0.0)
		var shake := sin(_phase * 14.0) * 0.3 if stunned else sin(_phase * 0.5) * 0.08
		_rig.turn("Head", -strike * 0.3, shake)
		_model.position.y = absf(swing) * 0.04
		return
	for i in range(2):
		var side := 1.0 if i == 0 else -1.0
		_legs[i].rotation.x = swing * side * 0.6
		_arms[i].rotation.x = -swing * side * 0.7 + strike * 1.7
	_head.rotation.z = sin(_phase * 14.0) * 0.25 if stunned else sin(_phase * 0.5) * 0.08
	_head.rotation.x = -strike * 0.4


func _skin(color: Color, roughness: float) -> StandardMaterial3D:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.06
	var grain := NoiseTexture2D.new()
	grain.as_normal_map = true
	grain.bump_strength = 10.0
	grain.noise = noise
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.normal_enabled = true
	material.normal_texture = grain
	material.uv1_triplanar = true
	return material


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
