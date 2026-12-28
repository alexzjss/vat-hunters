extends Node3D

const Represa := preload("res://scripts/vale_da_represa.gd")
const AtmospherePost := preload("res://scripts/atmosphere_post.gd")

var environment: Represa
var camera: Camera3D
var phase := 0.0


func _ready() -> void:
	environment = Represa.new()
	environment.name = "ValeDaRepresa"
	add_child(environment)
	camera = Camera3D.new()
	camera.name = "PreviewCamera"
	camera.fov = 58.0
	camera.near = 0.08
	camera.far = 130.0
	camera.current = true
	add_child(camera)
	var post := AtmospherePost.new()
	add_child(post)
	post.bind_camera(camera)
	set_view("overview")


func set_view(view: String) -> void:
	match view:
		"catwalk":
			_place_camera(Vector3(13.0, -0.15, 2.0), Vector3(0.0, -1.65, -14.8))
		"shoreline":
			_place_camera(Vector3(-20.0, 2.6, -50.0), Vector3(5.0, 0.6, -21.0))
		"spillway":
			_place_camera(Vector3(12.0, -1.1, 9.5), Vector3(0.0, -2.2, -15.8))
		_:
			_place_camera(Vector3(14.5, 4.4, 14.0), Vector3(0.0, -0.9, -18.0))


func _place_camera(at: Vector3, target: Vector3) -> void:
	camera.position = at
	camera.look_at(target)


func _process(delta: float) -> void:
	phase += delta
	for i in range(environment.catwalk_lamps.size()):
		var lamp := environment.catwalk_lamps[i]
		lamp.light_energy = 6.4 * (0.92 + 0.08 * sin(phase * 5.2 + i * 1.8) + 0.025 * sin(phase * 17.0 + i))
