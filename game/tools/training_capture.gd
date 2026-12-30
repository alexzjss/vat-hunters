## Capturas do mini caso de teste da investigação, em enquadramentos fixos.
## Uso (precisa de vídeo): godot4 --path game --script res://tools/training_capture.gd --fixed-fps 60 -- <pasta> [nomes]
extends SceneTree

const Case := preload("res://scripts/investigation/training_case.gd")

var case: Case
var folder := "user://"
var only: PackedStringArray = []


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		folder = args[0]
	only = args.slice(1)
	root.size = Vector2i(1280, 720)
	_run.call_deferred()


## Sem desenhar enquanto espera: num computador sem GPU isso é quase todo o
## tempo. Exige --fixed-fps 60; tirar se o cenário ganhar partículas de GPU.
func _wait(frames: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in range(frames):
		await process_frame
	RenderingServer.render_loop_enabled = true


func _stand(at: Vector3, look: Vector3) -> void:
	var hunter: Node3D = case.local_hunter
	hunter.position = at
	var to := look - (at + Vector3.UP * 1.65)
	hunter.rotation.y = atan2(-to.x, -to.z)
	hunter.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	hunter.force_update_transform()


func _shot(name: String) -> void:
	await _wait(10)
	if only.is_empty() or name in only:
		for i in range(4):
			await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(folder.path_join(name + ".png"))
		print("CAPTURE ", name)


func _take(items: Array) -> void:
	for item: String in case.inv.bags[1].keys():
		case.inv.bags[1].erase(item)
		case.inv.trunk[item] = true
	for item: String in items:
		case.inv.trunk.erase(item)
		case.inv.bags[1][item] = case.inv.Backpack.find_place(case.inv.bags[1], item)
	case.inv.push()


func _use(item: String, mode := "") -> void:
	case.inv._cooldown.clear()
	case.inv.request(&"use", {"item": item, "mode": mode})


func _run() -> void:
	case = Case.new()
	case.peer_ids = PackedInt32Array([1])
	root.add_child(case)
	var inv = case.inv
	await _wait(20)
	_stand(Vector3(-0.5, 0.05, 10.0), Vector3(-1.5, 1.2, 0))
	await _shot("01_casa")
	_stand(Vector3(-2.6, 0.05, 11.7), Vector3(-3, 1.2, 14.2))
	await _shot("02_porta_malas")
	_take(["emf", "camera", "thermometer"])
	case.act("trunk", "")
	await _wait(40)
	case.bench.grab("recorder")
	await _shot("03_mochila_no_carro")
	case.bench.close()
	_take(["emf", "camera", "recorder", "thermometer", "uv"])
	case._select_kit(1)
	_stand(Vector3(3.2, 0.05, -3.0), inv.points.guitar_emf.at)
	await _shot("04_emf_violao")
	inv.request(&"examine")
	case._select_kit(19)
	_stand(Vector3(3.0, 0.05, -4.4), inv.points.cold_wall.at)
	case._set_aiming(true)
	await _wait(80)
	await _shot("05_termometro")
	case._set_aiming(false)
	inv.lit.light_shed = false
	inv.push()
	case._select_kit(7)
	inv.request(&"lamp", {"on": true})
	_stand(Vector3(17.6, 0.05, -7.4), inv.spot("hand"))
	await _wait(40)
	await _shot("06_ultravioleta")
	inv.request(&"examine")
	case._select_kit(17)
	inv.lit.light_shed = true
	inv.push()
	_stand(Vector3(15.6, 0.05, -6.0), Vector3(17.2, 1.2, -11.2))
	case._set_aiming(true)
	await _shot("07_visor")
	_use("camera")
	case._set_aiming(false)
	# A foto só revela com a cena desenhando.
	for i in range(4):
		await RenderingServer.frame_post_draw
	await _wait(340)
	await _shot("08_foto")
	case._select_kit(10)
	inv.request(&"use", {"item": "recorder", "mode": "record"})
	inv.recorder.tick(20.0)
	_use("recorder", "play")
	await _shot("09_gravador")
	case._select_kit(0)
	_stand(Vector3(17.4, 0.05, -9.4), Vector3(18.6, 0.2, -10.4))
	await _shot("10_corpo")
	case.act("body", "nivaldo")
	case.bench.step_part(1)
	await _wait(40)
	await _shot("11_exame")
	case.bench.close()
	_take(["samples", "vigil", "emf"])
	case._select_kit(20)
	_stand(Vector3(16.0, 0.05, -6.4), inv.points.residue.at)
	_use("samples", "collect")
	case._use_tool("samples")
	await _shot("12_amostras")
	case.field.close_list()
	_use("samples", "salt")
	case._select_kit(0)
	_stand(Vector3(-4.6, 0.05, 4.4), Vector3(-4.6, 1.45, 2.6))
	case.act("talk", "alzira")
	for id: String in ["ticket", "washed", "ledger", "new_string"]:
		inv.discover(id, 1)
	await _shot("13_conversa")
	inv.request(&"talk", {"do": "show", "resident": "alzira", "evidence": "ticket"})
	await _shot("14_mentira")
	inv.request(&"talk", {"do": "ask", "resident": "alzira", "topic": "tuesday"})
	inv.request(&"talk", {"do": "end", "resident": "alzira"})
	_stand(Vector3(-1.0, 0.05, -3.6), Vector3(-2.2, 0.8, -7.4))
	await _shot("15_cena_antes")
	inv.puzzle.placed["chair"] = [inv.puzzle.pieces.chair.home, 0.0]
	inv.push()
	await _shot("16_cena_depois")
	case._set_flashlight(false)
	_stand(Vector3(-2.6, 0.05, -10.0), Vector3(-0.6, 0.0, -12.2))
	await _shot("17_rastro_sem_luz")
	case._set_flashlight(true)
	case._sync_hands()
	_stand(Vector3(-2.6, 0.05, -10.0), Vector3(1.5, 0.2, -14.2))
	await _wait(60)
	await _shot("18_rastro_com_luz")
	case._set_flashlight(false)
	case._sync_hands()
	inv.discover("neck", 1)
	inv.discover("stain", 1)
	_stand(Vector3(-2.6, 0.05, 11.7), Vector3(-3, 1.6, 14.4))
	case.answer("who", "tadeu", "new_string")
	case.answer("how", "string", "neck")
	case.answer("creature", "ghost", "figure")
	case.answer("lair", "shed", "tape")
	case.act("board", "")
	await _wait(60)
	await _shot("19_quadro")
	case.bench.close()
	case.bench.open_object("portrait")
	case.bench.spin(Vector2(PI * 0.85, 0.1))
	await _shot("20_objeto")
	case.bench.close()
	_stand(Vector3(12.8, 0.05, -5.6), Vector3(14.4, 0.0, -7.0))
	case._select_kit(21)
	_use("vigil", "flour")
	_stand(Vector3(11.0, 0.05, -4.4), Vector3(12.2, 0.0, -6.4))
	_use("vigil", "thread")
	inv.set_night(true)
	case._set_flashlight(true)
	await _wait(400)
	_stand(Vector3(10.0, 0.05, -4.2), Vector3(14.0, 0.6, -7.0))
	await _shot("21_noite")
	case._select_kit(0)
	_stand(Vector3(8.6, 0.05, 2.0), Vector3(8.6, 0.6, 0.5))
	case.bench.open_bag()
	await _wait(40)
	await _shot("22_mochila_noite")
	quit()
