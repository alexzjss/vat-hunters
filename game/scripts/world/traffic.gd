## Um veículo solitário de vez em quando, na mão contrária. O anfitrião sorteia; cada
## computador o move pela mesma estrada e pelo mesmo relógio.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Audio := preload("res://scripts/case_audio.gd")
const GAP := Vector2(150.0, 320.0)
const LANE := 1.75

var _car: Node3D
var _body: AnimatableBody3D
var _path := PackedVector3Array()
var _along := 0.0
var _speed := 0.0
var _wait := 60.0
var _brake := 0.0


## Só no anfitrião: devolve {road, forward, truck, from} quando é hora de passar um.
func roll(delta: float, at: Vector3, moving: bool) -> Dictionary:
	if _car != null or not moving:
		return {}
	_wait -= delta
	if _wait > 0.0:
		return {}
	_wait = randf_range(GAP.x, GAP.y)
	var road := World.nearest_road(at)
	if road.distance > 6.0 or World.roads[road.road].loop:
		return {}
	var points: PackedVector3Array = World.roads[road.road].points
	# Nasce longe, fora da névoa, dos dois lados possíveis.
	var ahead: bool = randf() < 0.5
	var from: int = road.index + (78 if ahead else -78)
	if from < 4 or from > points.size() - 5:
		from = road.index - (78 if ahead else -78)
		ahead = not ahead
	if from < 4 or from > points.size() - 5:
		return {}
	return {"road": road.road, "forward": not ahead, "truck": randf() < 0.4, "from": from}


func pass_by(plan: Dictionary) -> void:
	leave()
	var points: PackedVector3Array = (World.roads[plan.road].points as PackedVector3Array).duplicate()
	var start: int = plan.from
	if not plan.forward:
		points.reverse()
		start = points.size() - 1 - start
	_path = points
	_along = start
	_speed = 13.0 if (World.roads[plan.road].surface as String).contains("a") else 9.0
	_brake = 0.0
	_build(plan.truck)


func leave() -> void:
	if _car != null:
		_car.queue_free()
	_car = null
	_body = null


func active() -> bool:
	return _car != null


func _build(truck: bool) -> void:
	_car = Node3D.new()
	add_child(_car)
	var b := Builder.new(_car)
	b.reach = 330.0
	var paint := "paint_blue" if truck else "paint_cream"
	if truck:
		b.box(Vector3(2.2, 1.5, 1.9), Vector3(0, 1.75, -2.6), paint, false)
		b.box(Vector3(2.1, 0.8, 0.1), Vector3(0, 2.05, -3.53), "glass", false, Vector3(-0.12, 0, 0))
		b.box(Vector3(2.2, 0.9, 1.1), Vector3(0, 1.15, -3.7), paint, false)
		b.box(Vector3(1.4, 0.6, 0.08), Vector3(0, 1.15, -4.27), "chrome", false)
		b.box(Vector3(2.35, 2.3, 5.2), Vector3(0, 2.25, 1.2), "own:planks", false)
		b.box(Vector3(2.4, 0.2, 7.6), Vector3(0, 0.95, 0.1), "own:rust", false)
		for z: float in [-3.5, 1.6, 2.7]:
			for x: float in [-1.02, 1.02]:
				b.tube(0.5, 0.32, Vector3(x, 0.5, z), "black", false, Vector3(0, 0, PI * 0.5), -1.0, 16)
	else:
		b.box(Vector3(1.76, 0.62, 4.5), Vector3(0, 0.72, 0), paint, false)
		b.box(Vector3(1.5, 0.55, 2.2), Vector3(0, 1.26, 0.25), paint, false)
		b.box(Vector3(1.4, 0.44, 0.06), Vector3(0, 1.24, -0.92), "glass", false, Vector3(-0.5, 0, 0))
		b.box(Vector3(1.54, 0.38, 1.7), Vector3(0, 1.3, 0.25), "glass", false)
		b.box(Vector3(1.8, 0.16, 0.14), Vector3(0, 0.52, -2.3), "chrome", false)
		b.box(Vector3(1.8, 0.16, 0.14), Vector3(0, 0.52, 2.3), "chrome", false)
		for z: float in [-1.4, 1.35]:
			for x: float in [-0.8, 0.8]:
				b.tube(0.33, 0.22, Vector3(x, 0.33, z), "black", false, Vector3(0, 0, PI * 0.5), -1.0, 16)
	var nose := -4.3 if truck else -2.3
	var tail := 3.85 if truck else 2.3
	var high := 1.0 if truck else 0.76
	for x: float in [-0.72, 0.72]:
		b.tube(0.12, 0.05, Vector3(x, high, nose), "glow:#ffe6b8", false, Vector3(PI * 0.5, 0, 0))
		b.box(Vector3(0.22, 0.12, 0.04), Vector3(x, high, tail), "glow:#b3200e", false)
	b.finish()
	var beam := SpotLight3D.new()
	beam.position = Vector3(0, high, nose - 0.1)
	beam.rotation.x = -0.05
	beam.light_color = Color("#ffe2bc")
	beam.light_energy = 14.0
	beam.light_volumetric_fog_energy = 1.6
	beam.spot_range = 55.0
	beam.spot_angle = 32.0
	_car.add_child(beam)
	_body = AnimatableBody3D.new()
	_body.sync_to_physics = false
	_body.collision_mask = 0
	var holder := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(2.3, 2.6, 8.2) if truck else Vector3(1.8, 1.3, 4.6)
	holder.shape = box
	holder.position.y = box.size.y * 0.5 + 0.2
	_body.add_child(holder)
	_car.add_child(_body)
	var engine := Audio.spatial(_car, Audio.loop(Audio.clip("res://assets/audio/menu_engine.ogg")), -2.0 if truck else -7.0, 130.0, Vector3(0, 1, 0))
	engine.pitch_scale = 0.62 if truck else 1.05
	if engine.stream != null:
		engine.play()


## `threats`: posições a respeitar (carro da dupla e pessoas).
func advance(delta: float, threats: Array[Vector3]) -> void:
	if _car == null:
		return
	var index := int(_along)
	if index >= _path.size() - 3:
		leave()
		return
	var at := _path[index].lerp(_path[index + 1], _along - index)
	var way := ((_path[index + 2] - _path[index]) * Vector3(1, 0, 1)).normalized()
	var right := way.cross(Vector3.UP)
	at += right * LANE
	at.y = maxf(World.height_at(at.x, at.z), at.y - 0.4) + 0.03
	# Freia se há alguém na sua faixa.
	var blocked := false
	for p in threats:
		var gap := p - at
		var front := gap.dot(way)
		if front > -1.0 and front < 24.0 and absf(gap.dot(right)) < 2.0:
			blocked = true
	_brake = move_toward(_brake, 1.0 if blocked else 0.0, delta * 1.3)
	_along += _speed * (1.0 - _brake) * delta / 4.0
	var goal := Transform3D(Basis.looking_at(way), at)
	_car.global_transform = goal if _car.global_position == Vector3.ZERO else _car.global_transform.interpolate_with(goal, 1.0 - exp(-9.0 * delta))
	if threats.size() > 0 and at.distance_to(threats[0]) > 420.0:
		leave()
