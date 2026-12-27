extends Node3D

const SHOULDER := Vector3(0.25, 1.42, 0.0)
const BUILD := Vector3(0.68, 1.0, 0.56)
const UPPER := 0.3
const FORE := 0.28
const STRIDE := 1.65

var rig: Node3D
var gun: Node3D
var bar: Node3D
var flash: Node3D
var arms: Array = []
var motion: Tween
var body: Node3D
var grip := Vector3.ZERO
var swing := Vector3.ZERO
var gait := 0.0
var pace := 0.0
var breath := 0.0
var last_at := Vector3.ZERO


func setup(model: Node3D, coat: Material) -> void:
	body = Node3D.new()
	add_child(body)
	body.add_child(model)
	model.scale = BUILD
	rig = Node3D.new()
	add_child(rig)
	for side: float in [1.0, -1.0]:
		arms.append([_limb(0.075, 0.055, UPPER, coat), _limb(0.055, 0.038, FORE, coat), _hand(), side])

	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("#22272a")
	steel.metallic = 0.8
	steel.roughness = 0.42
	gun = Node3D.new()
	rig.add_child(gun)
	_box(gun, Vector3(0, 0, -0.04), Vector3(0.055, 0.085, 0.3), steel)
	_box(gun, Vector3(0, 0.015, -0.42), Vector3(0.036, 0.036, 0.5), steel)
	_box(gun, Vector3(0, -0.045, 0.2), Vector3(0.045, 0.08, 0.24), steel)
	bar = Node3D.new()
	rig.add_child(bar)
	var rust := StandardMaterial3D.new()
	rust.albedo_color = Color("#6d473b")
	rust.metallic = 0.8
	rust.roughness = 0.45
	_box(bar, Vector3(0, 0.34, 0), Vector3(0.032, 0.9, 0.032), rust)

	flash = Node3D.new()
	flash.position = Vector3(0, 0.015, -0.72)
	gun.add_child(flash)
	var burst := StandardMaterial3D.new()
	burst.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	burst.albedo_color = Color("#fff1ba")
	var ball := SphereMesh.new()
	ball.radius = 0.065
	ball.height = 0.13
	_part(flash, Vector3.ZERO, ball, burst)
	var light := OmniLight3D.new()
	light.light_color = Color("#ffb16b")
	light.light_energy = 5.0
	light.omni_range = 7.0
	flash.add_child(light)
	last_at = global_position
	rest()


func attack(slot: int, pitch: float) -> void:
	rest()
	rig.show()
	gun.visible = slot == 2
	bar.visible = slot == 3
	motion = create_tween().set_trans(Tween.TRANS_SINE)
	if slot == 2:
		grip = Vector3(0.14, 1.3, -0.24)
		gun.rotation.x = pitch
		flash.show()
		motion.tween_property(self, "grip", grip + Vector3(0, 0.05, 0.12), 0.07).set_ease(Tween.EASE_OUT)
		motion.parallel().tween_property(gun, "rotation:x", pitch + 0.35, 0.07)
		motion.tween_callback(flash.hide)
		motion.tween_property(self, "grip", grip, 0.3).set_ease(Tween.EASE_IN_OUT)
		motion.parallel().tween_property(gun, "rotation:x", pitch, 0.3)
		motion.tween_interval(0.25)
	else:
		grip = Vector3(0.2, 1.2, -0.25)
		swing = Vector3(-0.4, 0, -0.2)
		motion.tween_property(self, "grip", Vector3(0.3, 1.62, 0.02), 0.14).set_ease(Tween.EASE_OUT)
		motion.parallel().tween_property(self, "swing", Vector3(0.55, 0, -0.45), 0.14)
		motion.tween_property(self, "grip", Vector3(-0.02, 1.08, -0.46), 0.11).set_ease(Tween.EASE_IN)
		motion.parallel().tween_property(self, "swing", Vector3(-1.75, 0, 0.6), 0.11).set_ease(Tween.EASE_IN)
		motion.tween_interval(0.08)
		motion.tween_property(self, "grip", Vector3(0.2, 1.2, -0.25), 0.3).set_ease(Tween.EASE_IN_OUT)
		motion.parallel().tween_property(self, "swing", Vector3(-0.4, 0, -0.2), 0.3)
	motion.tween_callback(rest)
	_pose_arms()


func rest() -> void:
	if motion != null and motion.is_running():
		motion.kill()
	rig.hide()
	gun.hide()
	bar.hide()
	flash.hide()


func _process(delta: float) -> void:
	var moved := Vector2(global_position.x - last_at.x, global_position.z - last_at.z).length()
	last_at = global_position
	if moved > 0.8:
		moved = 0.0
	pace = lerpf(pace, minf(moved / maxf(delta, 0.001) / 4.1, 1.0), 1.0 - exp(-8.0 * delta))
	gait += moved / STRIDE * PI
	breath += delta * 1.6
	body.rotation.x = -0.09 * pace
	body.rotation.z = sin(gait) * 0.025 * pace
	body.position.y = sin(breath) * 0.006 + absf(sin(gait)) * 0.035 * pace
	body.position.x = sin(gait) * 0.02 * pace
	if rig.visible:
		_pose_arms()


func _pose_arms() -> void:
	gun.position = grip
	bar.position = grip
	bar.rotation = swing
	for arm: Array in arms:
		var side: float = arm[3]
		var shoulder := SHOULDER * Vector3(side, 1, 1)
		var target := grip
		if side < 0.0:
			if gun.visible:
				target = gun.transform * Vector3(0, -0.035, -0.3)
			else:
				target = Vector3(-0.27, 0.95 + sin(gait) * 0.03, -0.1)
		_reach(arm, shoulder, target, side)


func _reach(arm: Array, shoulder: Vector3, target: Vector3, side: float) -> void:
	var line := target - shoulder
	var span := clampf(line.length(), 0.05, UPPER + FORE - 0.001)
	var along := line.normalized()
	var near := (UPPER * UPPER - FORE * FORE + span * span) / (2.0 * span)
	var pole := Vector3(side * 0.7, -1.0, 0.25)
	pole = (pole - along * pole.dot(along)).normalized()
	var elbow := shoulder + along * near + pole * sqrt(maxf(UPPER * UPPER - near * near, 0.0))
	var hand := shoulder + along * span
	_span(arm[0], shoulder, elbow)
	_span(arm[1], elbow, hand)
	(arm[2] as Node3D).position = hand


func _span(limb: Node3D, from: Vector3, to: Vector3) -> void:
	limb.position = (from + to) / 2.0
	limb.quaternion = Quaternion(Vector3.UP, from.direction_to(to))


func _limb(bottom: float, top: float, length: float, coat: Material) -> Node3D:
	var shape := CylinderMesh.new()
	shape.bottom_radius = bottom
	shape.top_radius = top
	shape.height = length
	return _part(rig, Vector3.ZERO, shape, coat)


func _hand() -> Node3D:
	var glove := StandardMaterial3D.new()
	glove.albedo_color = Color("#34312d")
	var shape := SphereMesh.new()
	shape.radius = 0.042
	shape.height = 0.09
	return _part(rig, Vector3.ZERO, shape, glove)


func _box(parent: Node3D, at: Vector3, size: Vector3, surface: Material) -> void:
	var shape := BoxMesh.new()
	shape.size = size
	_part(parent, at, shape, surface)


func _part(parent: Node3D, at: Vector3, shape: Mesh, surface: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.position = at
	instance.mesh = shape
	instance.material_override = surface
	parent.add_child(instance)
	return instance
