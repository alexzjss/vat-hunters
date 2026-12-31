extends SceneTree
## Grava cenas montadas na área de teste: agarrão, lembrança, degrau e banimento.
## Uso como record_lab.gd: ... --script res://tools/record_play.gd -- --auto <pasta> <cena>

const FPS := 20.0
const SoundLog := preload("res://tools/sound_log.gd")

var sounds: SoundLog

var lab: Node3D
var folder := ""
var count := 0
var eye: Camera3D


func _initialize() -> void:
	_run.call_deferred()


func _shoot(seconds: float, each := Callable()) -> void:
	for i in range(int(seconds * FPS)):
		if each.is_valid():
			each.call()
		sounds.tick(count)
		await process_frame
		RenderingServer.force_draw()
		root.get_texture().get_image().save_jpg("%s/%05d.jpg" % [folder, count], 0.92)
		count += 1


func _wait(seconds: float) -> void:
	for i in range(int(seconds * FPS)):
		await process_frame


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	folder = args[1]
	seed(5)
	root.size = Vector2i(960, 540)
	lab = load("res://scenes/ai_lab.tscn").instantiate()
	root.add_child(lab)
	await process_frame
	lab.panel.toggle()
	sounds = SoundLog.new(lab, folder)
	# Exige --fixed-fps: sem GPU, só os quadros gravados são desenhados.
	RenderingServer.render_loop_enabled = false
	eye = Camera3D.new()
	eye.fov = 45
	lab.add_child(eye)
	var brain: RefCounted = lab.director.brain
	match args[2]:
		"captura":
			lab.auto.watches = true
			lab.director._advance(3)
			brain.anger = 1.0
			lab.me.at = Vector3(9, 0, 3)
			lab.auto.goal = lab.me.at
			lab.auto.wait = 60.0
			lab.auto.skill = 0.0
			brain.at = Vector3(9, 0, -7)
			lab.me.health = 60
			lab.me.ahead = Vector3(0, 0, -1)
			brain.at = Vector3(9, 0, -1)
			brain.hunt(lab.me.id)
			while lab.me.free:
				lab.me.at = Vector3(9, 0, 3)
				lab.me.ahead = Vector3(0, 0, -1)
				await _shoot(0.05)
			await _shoot(2.7)
			# Perto de um trecho do crime, para ele aparecer.
			lab.me.at = Vector3(9, 0, 3.5)
			lab.auto.goal = Vector3(9, 0, 1.6)
			lab.auto.wait = 4.0
			lab.director.captivity.held[lab.me.id].shade = Vector3(9, 0, -8)
			lab.director.captivity.held[lab.me.id].goal = Vector3(9, 0, 0)
			await _shoot(12.0)
			lab.auto.wait = 0.0
			# Perto do fim o prazo aperta.
			if lab.director.captivity.held.has(lab.me.id):
				await _shoot(8.0)
		"resgate":
			lab.toggle_partner()
			lab.partner.prey.at = Vector3(9, 0, 6)
			lab.director._advance(3)
			lab.me.at = Vector3(4, 0, 2)
			lab.partner.prey.health = 60
			lab.director._on_struck(2)
			await _wait(4.0)
			lab.auto.rescue_wait = 0.0
			lab.auto.watches = true
			await _shoot(12.0)
		"degrau":
			lab.auto = null
			lab.set_physics_process(false)
			eye.current = true
			lab.lamp.visible = false
			var light := OmniLight3D.new()
			light.position = Vector3(-0.5, 2.6, 9.5)
			light.light_energy = 3.0
			light.omni_range = 9.0
			lab.add_child(light)
			lab.sync.view.shown = true
			lab.sync.view.clip = &"walk"
			lab.sync.view.state = brain.State.SHOW
			lab.sync.view.at = Vector3(-3, 0, 9)
			eye.position = Vector3(0.4, 0.9, 7.2)
			eye.look_at(Vector3(-3, 0.7, 6.9))
			await _shoot(7.5, func() -> void: lab.sync.view.at.z -= 0.566 / FPS)
		"banimento":
			lab.me.at = Vector3(9, 0, 5)
			lab.auto.watches = false
			lab.auto.goal = lab.me.at
			lab.auto.wait = 90.0
			brain.at = Vector3(9, 0, 1.6)
			brain.yaw = PI
			lab.director.report(&"rite_done")
			await _shoot(12.0, func() -> void: lab.me.ahead = Vector3(0, 0, -1))
	print("quadros ", count)
	quit()
