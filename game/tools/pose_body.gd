extends SceneTree
## Confere o esqueleto inteiro de um GLB em seis poses. Uso: -- <saida.png> <arquivo.glb> <giro até a frente>

const POSES := [
	{},
	{"LeftUpLeg": [24, 0, 0], "LeftLeg": [-18, 0, 0], "RightUpLeg": [-18, 0, 0], "RightLeg": [-22, 0, 0], "Skirt": 7.0},
	{"RightArm": [85, 0, 0], "RightForeArm": [12, 0, 0], "LeftArm": [-12, 0, 0], "Head": [0, 25, 0], "curl": 0.35},
	{"Spine": [16, 0, 0], "Spine1": [14, 0, 0], "Neck": [-12, 0, 0], "LeftArm": [55, 0, 0], "RightArm": [55, 0, 0], "LeftForeArm": [40, 0, 0],
		"RightForeArm": [40, 0, 0], "Skirt": -6.0, "Hair": 10.0, "curl": 0.6},
	{"Skirt": 14.0, "Hair": 22.0, "Head": [18, 0, 12], "LeftArm": [0, 0, 28], "RightArm": [0, 0, -28]},
	{"Hips": [0, 35, 0], "Spine2": [0, 25, 0], "Head": [-10, 40, 0], "RightArm": [20, 0, -50], "RightForeArm": [70, 0, 0], "Skirt": 4.0, "Hair": 8.0},
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(420, 640)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("#2a3138")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.6
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-25, -140, 0)
	root.add_child(sun)
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	document.append_from_file(args[1], state)
	var turn := Node3D.new()
	turn.rotation_degrees.y = float(args[2])
	root.add_child(turn)
	turn.add_child(document.generate_scene(state))
	var rig := turn.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var camera := Camera3D.new()
	camera.fov = 30
	root.add_child(camera)
	var sheet := Image.create(420 * POSES.size(), 1280, false, Image.FORMAT_RGB8)
	for i in range(POSES.size()):
		_pose(rig, POSES[i])
		for view in range(2):
			camera.position = Vector3(0, 0.52, 0) + Vector3(0, 0, -2.1).rotated(Vector3.UP, deg_to_rad(25.0 if view == 0 else 130.0))
			camera.look_at(Vector3(0, 0.52, 0))
			await process_frame
			await process_frame
			RenderingServer.force_draw()
			var shot := root.get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			shot = shot.get_region(Rect2i((shot.get_width() - 420) / 2, maxi(0, (shot.get_height() - 640) / 2), 420, mini(640, shot.get_height())))
			sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, shot.get_size()), Vector2i(420 * i, 640 * view))
	sheet.save_png(args[0])
	quit()


## Graus no espaço do modelo: frente, giro, lado.
func _turn(rig: Skeleton3D, bone: int, degrees: Vector3) -> void:
	var frame := rig.get_bone_global_rest(bone).basis.get_rotation_quaternion()
	var q := Quaternion(Vector3.UP, deg_to_rad(degrees.y)) * Quaternion(Vector3.RIGHT, deg_to_rad(degrees.x)) * Quaternion(Vector3.BACK, deg_to_rad(degrees.z))
	rig.set_bone_pose_rotation(bone, rig.get_bone_rest(bone).basis.get_rotation_quaternion() * (frame.inverse() * q * frame))


func _pose(rig: Skeleton3D, pose: Dictionary) -> void:
	rig.reset_bone_poses()
	for i in range(rig.get_bone_count()):
		var name := rig.get_bone_name(i).trim_prefix("mixamorig_")
		if pose.has(name):
			_turn(rig, i, Vector3(pose[name][0], pose[name][1], pose[name][2]))
		elif name.begins_with("Skirt") and pose.has("Skirt"):
			_turn(rig, i, Vector3(-float(pose.Skirt), 0, float(pose.Skirt) * 0.4))
		elif name.begins_with("Hair") and pose.has("Hair"):
			_turn(rig, i, Vector3(-float(pose.Hair), 0, float(pose.Hair) * 0.5))
		elif "Hand" in name and pose.has("curl") and name[-1] in "123" and not "Thumb" in name:
			_turn(rig, i, Vector3(0, 0, 45.0 * float(pose.curl) * (1.0 if name.begins_with("Left") else -1.0)))
