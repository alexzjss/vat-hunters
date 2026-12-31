## Capturas da noite da Fazenda, com janela:
##   godot4 --path game --rendering-method gl_compatibility --fixed-fps 60 \
##     --script res://tools/fazenda_night_capture.gd -- PASTA [night hunt memory rite end loss]
extends "res://tests/fazenda_night_smoke.gd"

var folder := ""


func _run() -> void:
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	launcher = Launcher.new()
	launcher.name = "Fazenda"
	root.add_child(launcher)
	await steps(5)
	world = launcher.world
	await _open_day()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_good_day()
	if args[1] == "loss":
		await _shoot_loss()
	else:
		await dusk()
		hush()
		night.hunt.release()
		await steps(30)
		await call("_shoot_" + args[1])
	print("CAPTURAS OK")
	quit()


func snap(name: String) -> void:
	world.forest.look_from(case.local_hunter.global_position, true)
	world.undergrowth.look_from(case.local_hunter.global_position, true)
	RenderingServer.render_loop_enabled = true
	for i in range(5):
		await process_frame
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [folder, name], 0.9)
	RenderingServer.render_loop_enabled = false


func lamp(on := true) -> void:
	case._set_flashlight(on)


func show_him(at: Vector3, face: Vector3, clip: StringName, seconds := 20.0) -> void:
	var brain = night.hunt.brain
	brain.at = at
	brain.show({"clip": clip, "seconds": seconds, "hold": 99.0, "face": face, "sure": true})
	night.hunt.act = 2
	brain.act = 3
	await steps(50)


func _shoot_night() -> void:
	var m = case.map
	lamp()
	await stand(m.at(26, 6, 0.1), m.at(2, 0, 2.5))
	await snap("1_chegada")
	await stand(farm(-2.0, 2.4), farm(-4.6, 6.4) + Vector3.UP * 0.7)
	await snap("2_cozinha")
	lamp(false)
	await snap("2_cozinha_lampiao")
	await stand(m.at(20, -9, 0.1), farm(8, -2, false) + Vector3.UP)
	await snap("1_varanda")
	lamp()
	case._set_door("barn", true)
	await stand(m.at(-1.5, -62.0, 0.1), m.at(0, -74, 2.2))
	await steps(900)
	await snap("3_nomes")
	await stand(m.at(-5.2, -53.2, 0.1), case.props.pile.global_position + Vector3.UP * 0.2)
	await snap("4_lenha")
	await stand(m.at(6.4, -60.6, 0.1), case.props.crowbar.global_position)
	await snap("5_pe_de_cabra")
	await grab_items(["crowbar"])
	night.state.coffin = true
	night._share()
	await stand(m.global_position + m.grave_at() + Vector3(2.9, 0.15, 2.0), case.props.coffin_at())
	await snap("6_caixao")


func _shoot_hunt() -> void:
	lamp()
	await stand(farm(-5.6, -0.6), farm(5, -0.2) + Vector3.UP * 1.5)
	await show_him(Vector3(3.2, 0, -0.3), Vector3.LEFT, &"idle")
	await snap("1_corredor")
	await stand(farm(-3.3, -0.6), farm(-6, 0.8, true) + Vector3.UP * 0.8)
	await show_him(Vector3(-5.2, 0, 0.82), Vector3.RIGHT, &"idle")
	await snap("2_escada")
	await stand(farm(4.4, -4.6), farm(7, -3.6) + Vector3.UP * 1.5)
	await show_him(Vector3(7.8, 0, -3.6), Vector3.LEFT, &"idle")
	await snap("3_janela")
	await stand(farm(1.4, 3.0), farm(4.2, 4.6) + Vector3.UP * 0.9)
	await show_him(Vector3(4.0, 0, 4.2), Vector3(0, 0, 1), &"sit_fire")
	await steps(120)
	await snap("4_mesa")
	night.hunt.brain.vanish()
	await stand(farm(0.8, -0.2), farm(5, 0) + Vector3.UP * 1.5)
	night.hunt.captivity.count = 0
	var prey: Dictionary = night.hunt.hunters[0]
	prey.health = 40
	night.hunt.act = 2
	night.hunt.brain.at = Vector3(2.0, 0, 0)
	night.hunt._on_struck(1)
	await steps(60)
	await snap("5_agarrao")


func _shoot_memory() -> void:
	for clue in range(1, 4):
		night.captures = clue - 1
		night.hunt.captivity.count = 0
		night.hunt.captures_in_act = 0
		var prey: Dictionary = night.hunt.hunters[0]
		prey.health = 40
		night.hunt.act = 3
		night.hunt.brain.vanish()
		night.hunt._on_struck(1)
		await until(func() -> bool: return night.memory.inside, 300)
		await steps(100)
		case.notice_time = 0.0
		await stand([farm(12.6, 1.4, false, false), farm(12.0, -4.0, false, false), farm(9.4, 1.5)][clue - 1], [farm(7, 0.6), farm(6, -4.6), farm(2, 1.2)][clue - 1] + Vector3.UP * 1.3)
		await snap("%d_lembranca" % clue)
		if clue == 1:
			var one: Dictionary = night.hunt.captivity.held[1]
			one.shade = Vector3(16.5, 0, -1.0)
			one.goal = one.shade
			await stand(farm(12.6, 1.4, false, false), farm(17, -1.0, false, false) + Vector3.UP * 1.2)
			await snap("1_vulto")
		await until(func() -> bool: return case.local_hunter.captive == &"", 2400)
		await steps(30)


func _shoot_rite() -> void:
	var m = case.map
	var z: float = Map.GRAVES[case.grave_spot]
	lamp()
	await grab_items(["crowbar", "lighter", "key"])
	await stand(farm(9.7, z + 1.5), farm(8.4, z))
	await snap("1_giz")
	night._do(  "boards", str(case.grave_spot))
	await steps(10)
	await snap("2_corpo")
	case.act("grab", "corpse")
	night.state.wood[1] = 3
	night.state.unlocked = true
	night.stage.set_door(night.stage.index.front, true)
	await steps(5)
	await stand(farm(9.0, 0.0), farm(3, 0.0) + Vector3.UP * 0.9)
	await steps(30)
	await snap("3_carregando")
	night.state.lit = true
	night.state.fuel = 60.0
	await stand(farm(3.0, -4.6), farm(3.0, -6.6))
	case.act("place", "corpse")
	await steps(8)
	night.state.open = ["sala_1", "sala_2"]
	night._share()
	await stand(farm(0.4, -3.4), farm(4.0, -6.6) + Vector3.UP * 0.8)
	await steps(60)
	lamp(false)
	await snap("4_cerco")
	night.state.thaw = 44.9
	await until(func() -> bool: return night.hunt.over, 600)
	await stand(farm(0.6, -4.2), farm(2.2, -6.5) + Vector3.UP * 0.8)
	await steps(120)
	await snap("5_senta")
	await steps(300)
	await snap("6_quieto")
	await until(func() -> bool: return night.sync.view.clip == &"banish_dissolve", 900)
	await steps(150)
	await snap("7_se_desfaz")


func _shoot_end() -> void:
	var m = case.map
	launcher.run.campaign.win_night(case.ending())
	await steps(5)
	launcher.run._finish_scene()
	await steps(60)
	await stand(farm(2.8, 0.1), farm(8, 0) + Vector3.UP * 1.45)
	await until(func() -> bool: return case.morning._lines.size() < 4, 600)
	await steps(30)
	await snap("1_porta")
	await until(func() -> bool: return case.morning.waiting(), 2400)
	await steps(10)
	await snap("2_pergunta")
	await stand(m.at(22, 5, 0.1), m.at(4, 0, 2.0))
	await snap("3_fachada")


func _shoot_loss() -> void:
	var run = launcher.run
	for i in range(2):
		run.campaign.end_day()
		await steps(3)
		run._finish_scene()
		await steps(3)
		run.campaign.lose_night()
		await steps(3)
		run._finish_scene()
		await steps(10)
		case.notice_time = 0.0
		if i == 0:
			await stand(farm(10.0, 1.7), farm(7.6, -0.3) + Vector3.UP * 0.7)
			await snap("1_norberto")
			case.act("body", "norberto")
			await steps(50)
			await snap("2_exame")
			case.bench.close()
		else:
			var v = case.village
			world.car.place(Transform3D(Basis.IDENTITY, v.global_position + Vector3(4, 0.3, -20)))
			await stand(v.at("olivia", -0.6, 0.03, 2.6), v.at("olivia", 0.6, 0.8, 0.0))
			await snap("3_olivia")
