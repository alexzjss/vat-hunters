extends SceneTree

const SawmillScene := preload("res://scenes/vale_da_serraria.tscn")

var shots: Array[Dictionary] = [
	{
		"name": "sawmill_yard",
		"camera": Vector3(9.5, 2.7, 25.5),
		"target": Vector3(24.0, 1.1, 9.0),
	},
	{
		"name": "rusted_saw_shed",
		"camera": Vector3(28.0, 2.05, -5.15),
		"target": Vector3(28.0, 1.25, -14.0),
	},
	{
		"name": "wet_mud_road",
		"camera": Vector3(0.6, 1.85, 5.8),
		"target": Vector3(20.5, 1.25, 12.4),
	},
]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size = Vector2i(1280, 720)
	var sawmill := SawmillScene.instantiate()
	root.add_child(sawmill)
	var camera := Camera3D.new()
	camera.name = "ReviewCamera"
	camera.fov = 62.0
	camera.near = 0.08
	camera.far = 150.0
	camera.current = true
	sawmill.add_child(camera)
	var detail := sawmill.get_node_or_null("TerrainDetail")
	var wait_start := Time.get_ticks_msec()
	while detail != null and not detail.scenery_populated and Time.get_ticks_msec() - wait_start < 25000:
		await process_frame
	for _i in range(20):
		await process_frame
	var output := "user://sawmill_captures"
	var args := OS.get_cmdline_user_args()
	if args.has("--out"):
		output = args[args.find("--out") + 1]
	DirAccess.make_dir_recursive_absolute(output)
	var all_ms: Array[float] = []
	print("RENDERER=", RenderingServer.get_current_rendering_method(), " DISPLAY=", DisplayServer.get_name(), " GPU=", RenderingServer.get_video_adapter_name())
	for shot in shots:
		camera.position = shot["camera"]
		camera.look_at(shot["target"], Vector3.UP)
		for _i in range(35):
			await process_frame
		var image := root.get_texture().get_image()
		var path := output.path_join("%s.png" % shot["name"])
		var error := image.save_png(path)
		if error != OK:
			push_error("Falha ao salvar " + path)
			quit(1)
			return
		var started := Time.get_ticks_usec()
		var frames := 180
		for _i in range(frames):
			await process_frame
		var elapsed := (Time.get_ticks_usec() - started) / 1000.0
		var mean_ms := elapsed / frames
		all_ms.append(mean_ms)
		print("SHOT=", shot["name"], " PNG=", path, " MEAN_MS=", "%.2f" % mean_ms, " FPS=", "%.1f" % (1000.0 / mean_ms))
	var total := 0.0
	var worst := 0.0
	for ms in all_ms:
		total += ms
		worst = maxf(worst, ms)
	print("BENCHMARK_MEAN_MS=%.2f BENCHMARK_WORST_MS=%.2f BENCHMARK_FPS=%.1f" % [total / all_ms.size(), worst, 1000.0 / (total / all_ms.size())])
	quit(0)
