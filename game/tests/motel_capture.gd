extends SceneTree

## Forward+ capture harness for the Vale do Motel environment variant.
## Renders reproducible framings, saves PNGs and reports frame-time stats.
## Usage: godot --path game --script res://tests/motel_capture.gd -- [--out <dir>] [--quick]

const MotelScene := preload("res://scenes/motel_environment.tscn")

const SHOTS := [
	{"name": "lot_wide", "pos": Vector3(10.5, 2.3, 12.5), "look": Vector3(-4.0, 1.8, -7.5)},
	{"name": "neon_sign", "pos": Vector3(-16.5, 1.9, 13.5), "look": Vector3(-11.5, 5.6, 6.5)},
	{"name": "mirror_room", "pos": Vector3(-2.0, 1.7, -2.6), "look": Vector3(-2.6, 1.2, -10.0)},
	{"name": "highway_fog", "pos": Vector3(-19.8, 1.9, 26.0), "look": Vector3(-20.0, 1.6, -8.0)},
	{"name": "office_corner", "pos": Vector3(-14.5, 1.8, -0.5), "look": Vector3(-9.5, 1.6, -6.7)},
	{"name": "mirror_interior", "pos": Vector3(-0.1, 1.55, -7.3), "look": Vector3(-2.6, 1.15, -9.3)},
]
const WARMUP_FRAMES := 90
const MEASURE_FRAMES := 240

var out_dir := "user://motel_captures"
var quick := false
var results: Array = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in range(args.size()):
		if args[i] == "--out" and i + 1 < args.size():
			out_dir = args[i + 1]
		if args[i] == "--quick":
			quick = true
	DirAccess.make_dir_recursive_absolute(out_dir)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_run.call_deferred()


func _run() -> void:
	var environment := MotelScene.instantiate()
	root.add_child(environment)
	var camera := Camera3D.new()
	camera.fov = 62.0
	camera.near = 0.08
	camera.far = 260.0
	root.add_child(camera)
	camera.current = true
	# Let the pipeline settle: forest culling, grass, volumetrics, TAA.
	for i in range(WARMUP_FRAMES):
		await process_frame
	print("renderer=", RenderingServer.get_current_rendering_method())
	# Warm every framing once so shader compilation stays out of the timing.
	for shot in SHOTS:
		camera.position = shot.pos
		camera.look_at(shot.look, Vector3.UP)
		for i in range(20 if quick else 45):
			await process_frame
	for shot in SHOTS:
		camera.position = shot.pos
		camera.look_at(shot.look, Vector3.UP)
		var warmup := 24 if quick else WARMUP_FRAMES
		for i in range(warmup):
			await process_frame
		var count := 90 if quick else MEASURE_FRAMES
		var times := PackedFloat64Array()
		var last := Time.get_ticks_usec()
		for i in range(count):
			await process_frame
			var now := Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			last = now
		var image := root.get_texture().get_image()
		image.save_png(out_dir + "/motel_" + shot.name + ".png")
		times.sort()
		var median := times[times.size() / 2]
		var p95 := times[int(times.size() * 0.95)]
		var worst := times[times.size() - 1]
		results.append({"shot": shot.name, "avg_ms": median, "worst_ms": worst, "fps": 1000.0 / median})
		print("shot=", shot.name, " median_ms=", snappedf(median, 0.01), " p95_ms=", snappedf(p95, 0.01),
			" worst_ms=", snappedf(worst, 0.01), " fps=", snappedf(1000.0 / median, 0.1))
	var summary := ""
	for r in results:
		summary += "%s: %.2f ms median (%.1f FPS, worst %.2f ms)\n" % [r.shot, r.avg_ms, r.fps, r.worst_ms]
	var file := FileAccess.open(out_dir + "/frametimes.txt", FileAccess.WRITE)
	file.store_string(summary)
	file.close()
	print("CAPTURE_DONE")
	quit(0)
