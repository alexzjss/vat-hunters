extends SceneTree

const PreviewScene := preload("res://scenes/vale_da_represa_preview.tscn")


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir := "/home/ubuntu/repos/vat-hunters/represa_captures"
	if args.has("--out"):
		out_dir = args[args.find("--out") + 1]
	DirAccess.make_dir_recursive_absolute(out_dir)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	root.size = Vector2i(1280, 720)
	var preview := PreviewScene.instantiate()
	root.add_child(preview)
	for i in range(45):
		await process_frame
	var captures: Array[String] = []
	for view in ["overview", "catwalk", "shoreline"]:
		preview.set_view(view)
		for i in range(8):
			await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		var path := out_dir.path_join("vale_da_represa_%s.png" % view)
		var error := image.save_png(path)
		if error != OK:
			push_error("capture failed: %s" % error)
			quit(1)
			return
		captures.append(path)

	var samples: Array[float] = []
	var last := Time.get_ticks_usec()
	for i in range(240):
		await process_frame
		var now := Time.get_ticks_usec()
		samples.append((now - last) / 1000.0)
		last = now
	samples.sort()
	var total := 0.0
	for sample in samples:
		total += sample
	var average := total / samples.size()
	var p95 := samples[mini(int(samples.size() * 0.95), samples.size() - 1)]
	var fps := 1000.0 / average
	var renderer := RenderingServer.get_current_rendering_method()
	var report := {
		"renderer": renderer,
		"frames": samples.size(),
		"average_ms": snappedf(average, 0.01),
		"p95_ms": snappedf(p95, 0.01),
		"fps": snappedf(fps, 0.1),
		"resolution": "1280x720",
		"captures": captures,
	}
	var report_path := out_dir.path_join("vale_da_represa_benchmark.json")
	var file := FileAccess.open(report_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "  "))
	file.close()
	print("REPRESA BENCHMARK: renderer=%s avg=%.2fms p95=%.2fms fps=%.1f" % [renderer, average, p95, fps])
	for capture in captures:
		print("REPRESA CAPTURE: ", capture)
	quit()
