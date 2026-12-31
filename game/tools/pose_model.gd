extends SceneTree
## Confere dedos e mandíbula: repouso, mão fechada, boca aberta. Uso como show_model.gd, com um GLB
## solto: -- <saida.png> <arquivo.glb> <mx my mz md> <cx cy cz cd> (alvo e distância da mão e da cabeça)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	root.size = Vector2i(560, 560)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("#2a3138")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.7
	root.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-25, -50, 0)
	root.add_child(sun)
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	document.append_from_file(args[1], state)
	var model := document.generate_scene(state)
	root.add_child(model)
	var rig := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var camera := Camera3D.new()
	camera.fov = 30
	camera.near = 0.01
	root.add_child(camera)
	var sheet := Image.create(560 * 6, 560, false, Image.FORMAT_RGB8)
	var shots := [[0, 0, 0.0], [0, 0, 0.5], [0, 0, 1.0], [1, 0, 0.0], [1, 0, 1.0], [1, 90, 1.0]]
	for i in range(shots.size()):
		var shot: Array = shots[i]
		_pose(rig, shot[2])
		var base: int = 2 + shot[0] * 4
		var at := Vector3(float(args[base]), float(args[base + 1]), float(args[base + 2]))
		camera.position = at + Vector3(0, 0, -float(args[base + 3])).rotated(Vector3.UP, deg_to_rad(-float(shot[1]) + (35.0 if shot[0] == 0 else 0.0)))
		if shot[0] == 0:
			camera.position.y += 0.12 * float(args[base + 3])
		camera.look_at(at)
		await process_frame
		await process_frame
		RenderingServer.force_draw()
		var image := root.get_texture().get_image()
		image.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(image, Rect2i((image.get_width() - 560) / 2, 0, 560, 560), Vector2i(560 * i, 0))
	sheet.save_png(args[0])
	quit()


func _pose(rig: Skeleton3D, amount: float) -> void:
	for side: String in ["Left", "Right"]:
		var hand := rig.find_bone("mixamorig_%sHand" % side)
		var wrist := rig.get_bone_global_rest(hand).origin
		var index := rig.get_bone_global_rest(rig.find_bone("mixamorig_%sHandIndex1" % side)).origin
		var last := rig.find_bone("mixamorig_%sHandPinky1" % side)
		if last < 0:
			last = rig.find_bone("mixamorig_%sHandRing1" % side)
		var across := (rig.get_bone_global_rest(last).origin - index).normalized()
		for finger: String in ["Thumb", "Index", "Middle", "Ring", "Pinky"]:
			for k in range(1, 4):
				var bone := rig.find_bone("mixamorig_%sHand%s%d" % [side, finger, k])
				if bone < 0:
					continue
				var rest := rig.get_bone_rest(bone).basis.get_rotation_quaternion()
				var axis := (rig.get_bone_global_rest(bone).basis.inverse() * across).normalized()
				var turn := deg_to_rad((18.0 if finger == "Thumb" else 45.0) * amount) * (1.0 if side == "Left" else -1.0)
				rig.set_bone_pose_rotation(bone, rest * Quaternion(axis, turn))
	var jaw := rig.find_bone("mixamorig_Jaw")
	var frame := rig.get_bone_global_rest(jaw).basis.get_rotation_quaternion()
	rig.set_bone_pose_rotation(jaw, rig.get_bone_rest(jaw).basis.get_rotation_quaternion()
		* (frame.inverse() * Quaternion(Vector3.BACK, deg_to_rad(-24.0 * amount)) * frame))
