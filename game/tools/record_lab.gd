extends SceneTree
## Joga uma noite automática na área de teste e grava só os trechos em que algo
## acontece. Uso: xvfb-run -a godot --path game --rendering-method gl_compatibility \
##   --fixed-fps 20 --script res://tools/record_lab.gd -- --auto <pasta> <semente> <segundos> <parceiro 0/1>

const FPS := 20.0
const SoundLog := preload("res://tools/sound_log.gd")

var lab: Node3D


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	seed(int(args[2]))
	root.size = Vector2i(960, 540)
	lab = load("res://scenes/ai_lab.tscn").instantiate()
	root.add_child(lab)
	await process_frame
	lab.auto.watches = true
	lab.auto.rng.seed = int(args[2])
	if args[4] == "1":
		lab.toggle_partner()
	# Sem GPU, desenhar custa caro: o desenho fica desligado e cada quadro gravado é
	# pedido à mão. Exige --fixed-fps e não vale se a cena ganhar partículas de GPU.
	RenderingServer.render_loop_enabled = false
	lab.panel.toggle()
	var sounds := SoundLog.new(lab, args[1])
	var clock := 0.0
	var record := 0.0
	var count := 0
	var logged := 0
	while clock < float(args[3]):
		clock += 1.0 / FPS
		if clock > 200.0 and lab.director.act == 1:
			lab.director.report(&"object_taken", 1)
		if clock > 420.0 and lab.director.act == 2:
			lab.director.report(&"rite_started", 1)
		var brain: RefCounted = lab.director.brain
		var busy: bool = brain.shown and (brain._witnessed or brain.state != lab.Brain.State.SHOW)
		if lab.director.scares.log_lines.size() > logged:
			logged = lab.director.scares.log_lines.size()
			record = 4.0
			print("%d:%02d %s quadro %d" % [int(clock) / 60, int(clock) % 60, lab.director.scares.log_lines[-1].id, count])
		if busy:
			record = maxf(record, 1.6)
		record -= 1.0 / FPS
		if record > 0.0:
			sounds.tick(count)
		sounds.recording = record > 0.0
		await process_frame
		if record > 0.0:
			RenderingServer.force_draw()
			root.get_texture().get_image().save_jpg("%s/%05d.jpg" % [args[1], count], 0.9)
			count += 1
	print("quadros ", count)
	quit()
