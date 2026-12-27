extends Node3D

const WINDUP := 0.7
const LUNGE := 0.16
const RECOVER := 0.35
const GLOW := 0.65

var body: Node3D
var material: StandardMaterial3D
var focus := Vector3.ZERO
var hunting := false
var net_target := Vector3.ZERO
var following := false
var strike_clock := -1.0
var drift := 0.0
var speed := 0.0
var last_at := Vector3.ZERO


func _ready() -> void:
	material = StandardMaterial3D.new()
	material.albedo_color = Color("#92b1c4")
	material.emission_enabled = true
	material.emission = Color("#537487")
	material.emission_energy_multiplier = GLOW
	body = Node3D.new()
	add_child(body)
	var shroud := CapsuleMesh.new()
	shroud.height = 2.1
	shroud.radius = 0.34
	_part(body, Vector3.ZERO, shroud, material)
	last_at = position


func follow(at: Vector3) -> void:
	net_target = at
	following = true


func settle() -> void:
	following = false
	strike_clock = -1.0
	speed = 0.0
	last_at = position


func telegraph() -> void:
	strike_clock = 0.0


func _process(delta: float) -> void:
	if following:
		if position.distance_to(net_target) > 3.0:
			position = net_target
		else:
			position = position.lerp(net_target, 1.0 - exp(-14.0 * delta))
	var moved := Vector2(position.x - last_at.x, position.z - last_at.z).length()
	last_at = position
	speed = lerpf(speed, minf(moved / maxf(delta, 0.001), 3.5), 1.0 - exp(-6.0 * delta))
	drift += delta

	var toward := focus - global_position
	if hunting and Vector2(toward.x, toward.z).length() > 0.05:
		body.rotation.y = lerp_angle(body.rotation.y, atan2(-toward.x, -toward.z), 1.0 - exp(-5.0 * delta))

	var reach := 0.0
	var lift := 0.0
	var flare := 0.0
	if strike_clock >= 0.0:
		strike_clock += delta
		var draw := smoothstep(0.0, WINDUP - LUNGE, strike_clock)
		var dart := smoothstep(WINDUP - LUNGE, WINDUP, strike_clock)
		var release := 1.0 - smoothstep(WINDUP, WINDUP + RECOVER, strike_clock)
		reach = lerpf(-0.45 * draw, 0.85, dart) * release
		lift = 0.28 * draw * (1.0 - dart) * release
		flare = draw * release
		if strike_clock >= WINDUP + RECOVER:
			strike_clock = -1.0

	var forward := Basis(Vector3.UP, body.rotation.y) * Vector3.FORWARD
	body.position = forward * reach + Vector3(
		sin(drift * 1.3) * 0.05,
		sin(drift * 2.1) * 0.09 + sin(drift * 3.7) * 0.025 + lift,
		cos(drift * 0.9) * 0.04)
	var lean := -(0.06 if hunting else 0.0) - speed * 0.09 + flare * 0.3 - maxf(reach, 0.0) * 0.55
	body.rotation.x = lerpf(body.rotation.x, lean, 1.0 - exp(-12.0 * delta))
	body.rotation.z = sin(drift * 1.6) * 0.06
	material.emission_energy_multiplier = GLOW + flare * 0.5


func _part(parent: Node3D, at: Vector3, shape: Mesh, surface: Material) -> void:
	var instance := MeshInstance3D.new()
	instance.position = at
	instance.mesh = shape
	instance.material_override = surface
	parent.add_child(instance)
