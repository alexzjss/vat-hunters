## Capturas da Fazenda em blocos, com janela:
##   godot4 --path game --rendering-method gl_compatibility --fixed-fps 60 \
##     --script res://tools/fazenda_capture.gd -- PASTA [nomes…]
extends "res://tests/fazenda_day_smoke.gd"

const FARM := "case_01_peao_sem_nome"
var folder := ""
var only: PackedStringArray


func _run() -> void:
	# Quadros não desenhados saem de graça; vale só com --fixed-fps e sem partículas de GPU.
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	only = args.slice(1)
	launcher = Launcher.new()
	launcher.name = "Fazenda"
	root.add_child(launcher)
	await steps(5)
	world = launcher.world
	launcher._start = "--vila"
	launcher._skip_ahead()
	await steps(3)
	launcher.run._finish_scene()
	await steps(5)
	case = world.case
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for part: String in ["village", "yard", "inside", "photos", "trail"]:
		if only.is_empty() or part in only:
			await call("_shoot_" + part)
	print("CAPTURAS OK")
	quit()


func snap(name: String) -> void:
	world.forest.look_from(case.local_hunter.global_position, true)
	world.undergrowth.look_from(case.local_hunter.global_position, true)
	case.notice_time = maxf(case.notice_time, 0.0)
	RenderingServer.render_loop_enabled = true
	for i in range(5):
		await process_frame
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [folder, name], 0.9)
	RenderingServer.render_loop_enabled = false


func _shoot_village() -> void:
	var v = case.village
	await stand(world.car.global_position + Vector3(-3.0, 0.3, -5.0), v.global_position + Vector3(2, 1.5, 0))
	await snap("vila_chegada")
	await talk_open("cida")
	case.inv.request(&"talk", {"do": "ask", "resident": "cida", "topic": "night"})
	case.inv.request(&"talk", {"do": "ask", "resident": "cida", "topic": "owner"})
	await steps(4)
	await snap("vila_cida")
	case.inv.request(&"talk", {"do": "end", "resident": "cida"})
	await steps(4)
	await stand(v.at("capela", 0.3, 0.03, 0.6), v.at("capela", 0, 1.05, -2.6))
	await snap("vila_capela")
	case.act("body", "buyer")
	for i in range(2):
		await steps(40)
		await snap("vila_exame_%d" % i)
		case.bench.step_part(1)
	case.bench.close()
	await steps(4)


func talk_open(who: String) -> void:
	var person: Node3D = case.village.people[who]
	var ahead: Vector3 = person.global_position - person.global_basis.z * 1.9
	ahead.y = person.global_position.y + 0.03
	await stand(ahead, case.inv.talk.at(who))
	case._interact()
	await steps(4)


func _shoot_yard() -> void:
	var m = case.map
	world.send_back(FARM)
	await steps(30)
	await stand(m.at(33, 13, 0.1), m.at(0, 0, 3.0))
	await snap("fazenda_chegada")
	var trunk: Transform3D = case.trunk_transform()
	await stand(trunk.origin * Vector3(1, 0, 1) + trunk.basis.z * 1.9 + Vector3(0, world.car.global_position.y + 0.05, 0), trunk.origin + Vector3.UP * 0.2)
	await steps(70)
	await snap("fazenda_portamalas")
	case.bench.open_trunk()
	await steps(60)
	await snap("fazenda_mochila")
	case.bench.close()
	for id: String in ["car_ice", "trail", "stool", "scratches", "porch_photo", "cida_road", "tape_hall"]:
		case.inv.discover(id, 1)
	case.bench.open_board()
	await steps(60)
	await snap("fazenda_quadro")
	case.bench.close()
	await steps(5)
	await stand(m.buyer_car.to_global(Vector3(3.6, 0.1, 1.2)), m.buyer_car.global_position + Vector3.UP)
	await snap("fazenda_carro")
	await stand(m.at(56, 11.5, 0.1), m.at(63, 17, 0.0))
	case._set_flashlight(true)
	await snap("fazenda_rastro")
	case._set_flashlight(false)
	var g: Vector3 = m.global_position + m.grave_at()
	await stand(g + Vector3(3.2, 0.2, 0.8), g + Vector3.UP * 0.5)
	await snap("fazenda_cemiterio")
	await stand(m.at(1.2, -46.6, 0.1), m.doors.barn.at + Vector3.UP * 1.1)
	await snap("fazenda_celeiro")


func _shoot_inside() -> void:
	await stand(farm(-2.0, 2.3), farm(-4.6, 6.6))
	await snap("casa_cozinha")
	await stand(farm(-0.4, -0.5), farm(6.4, -0.6) + Vector3.UP * 1.6)
	await snap("casa_entrada")
	await stand(farm(1.4, -2.0), farm(3.2, -6.4) + Vector3.UP * 0.6)
	await snap("casa_sala")
	await _climb()
	await stand(farm(6.2, 0.3, true), farm(-5, 0.0, true) + Vector3.UP)
	await snap("casa_cima")


## Fotos da instantânea, no tamanho da mão.
func _shoot_photos() -> void:
	var m = case.map
	world.send_back(FARM)
	await steps(30)
	await pack(["camera"])
	case._scare = "eye" if "olho" in only else ""
	await steps(3)
	await shoot("silhouettes", m.at(23.0, -0.4, 0.1), m.at(7, -0.4, 1.4, Map.FLOOR))
	await print_out("foto_fachada", "silhouettes")
	var z: float = Map.GRAVES[case.grave_spot]
	await shoot("porch_photo", farm(8.7, z + 1.0), case.inv.points.porch_photo.at)
	await print_out("foto_fresta", "porch_photo")


## A foto revelada, como fica no quadro.
func print_out(name: String, evidence: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in range(8):
		await process_frame
	(case.trunk_case.board.photos[evidence] as Texture2D).get_image().save_jpg("%s/%s.jpg" % [folder, name], 0.92)
	RenderingServer.render_loop_enabled = false


func _shoot_trail() -> void:
	var m = case.map
	world.send_back(FARM)
	await steps(20)
	for i in range(2):
		var a: Vector2 = Map.FLIGHT[4 + i]
		var b: Vector2 = Map.FLIGHT[5 + i]
		var back := (a - b).normalized() * 1.6
		await stand(m.at(a.x + back.x, a.y + back.y, 0.1), m.at(lerpf(a.x, b.x, 0.25), lerpf(a.y, b.y, 0.25), 0.0))
		case._set_flashlight(i == 1)
		await steps(40)
		await snap("rastro_%d" % i)
	await stand(m.key.global_position + Vector3(0.7, 0.1, 0.6), m.key.global_position)
	await snap("chave")
