## Capturas do casarão, por fora e por dentro, de dia:
##   ... --script res://tools/fazenda_casa_capture.gd -- PASTA fora | dentro
extends "res://tools/fazenda_night_capture.gd"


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
	var m = case.map
	case.hud.hide()
	var shots: Array = []
	if args[1] == "celeiro":
		case.props.write_names(9.0)
		case._set_flashlight(true)
		shots = [["21_celeiro", m.at(3.0, -51.4, 0.1), m.at(-3, -68, 1.4)], ["22_nomes", m.at(-0.6, -66.0, 0.1), m.at(-0.6, -74, 2.0)], ["14_cozinha", farm(-2.0, 2.4), farm(-5.4, 6.8) + Vector3.UP * 0.7]]
	elif args[1] == "carro":
		var c: Node3D = m.buyer_car
		shots = [["51_carro", c.to_global(Vector3(3.4, 0.1, -3.2)), c.global_position + Vector3.UP * 0.7], ["52_carona", c.to_global(Vector3(2.0, 0.1, 0.6)), c.to_global(Vector3(0.6, 1.1, 0.1))],
			["53_traseira", c.to_global(Vector3(-3.0, 0.1, 3.6)), c.global_position + Vector3.UP * 0.7]]
	elif args[1] == "depois":
		var w = case.village
		world.car.place(Transform3D(Basis.IDENTITY, w.global_position + Vector3(8, 0.3, -64)))
		w.aftermath({"who": "teresa", "told": false, "dead": []})
		await steps(5)
		await stand(w.at("olivia", 0.5, 0.1, 9.0), w.at("olivia", 0, 1.4, 4.0))
		await snap("61_fechadas")
		w.aftermath({"who": "teresa", "told": true, "dead": []})
		await stand(w.at("venda", 0.6, 0.03, 3.0), w.at("venda", 0.6, 1.3, 0.0))
		await snap("62_venda")
		w.aftermath({"who": "", "dead": []})
	elif args[1] == "mao":
		case.inv.discover("teresa_sale", 1)
		var teresa: Node3D = case.village.people.teresa
		world.car.place(Transform3D(Basis.IDENTITY, case.village.global_position + Vector3(8, 0.3, -64)))
		case.village.careless = true
		var close: Vector3 = teresa.global_position - teresa.global_basis.z * 0.7 + teresa.global_basis.x * 0.55
		shots = [["1_mao", Vector3(close.x, teresa.global_position.y + 0.03, close.z), teresa.global_position - teresa.global_basis.z * 0.25 - teresa.global_basis.x * 0.25 + Vector3.UP * 1.0]]
	elif args[1] == "vila":
		var v = case.village
		world.car.place(Transform3D(Basis.IDENTITY, v.global_position + Vector3(8, 0.3, -64)))
		var street := func(x: float, z: float) -> Vector3: return Vector3(v.global_position.x + x, world.World.height_at(v.global_position.x + x, v.global_position.z + z) + 0.1, v.global_position.z + z)
		shots = [["31_chegada", street.call(12, -62), street.call(4, 0) + Vector3.UP * 2.0], ["32_rua", street.call(4, -8), street.call(0, 60) + Vector3.UP * 2.0],
			["33_volta", street.call(0, 44), street.call(8, -40) + Vector3.UP * 2.0], ["34_capela", street.call(0, 52), v.at("capela", 0, 3.0, 5)]]
		for who: String in ["cida", "olivia", "teresa", "caio", "norberto", "simao"]:
			var person: Node3D = v.people[who]
			var from: Vector3 = person.global_position - person.global_basis.z * 1.55 + person.global_basis.x * 0.25
			shots.append(["4_" + who, Vector3(from.x, person.global_position.y + 0.03, from.z), person.global_position + Vector3.UP * 1.3])
		case.inv.discover("teresa_sale", 1)
		var girl: Node3D = v.people.teresa
		for spot: Array in [["5_cicatriz_a", 0.0, -1.0], ["5_cicatriz_b", 0.55, -0.7]]:
			var side: Vector3 = girl.global_position + girl.global_basis.x * spot[1] + girl.global_basis.z * spot[2]
			shots.append([spot[0], Vector3(side.x, girl.global_position.y + 0.03, side.z), girl.global_position - girl.global_basis.z * 0.25 + Vector3.UP * 1.1])
	elif args[1] == "fora":
		shots = [["01_frente", m.at(24, 5, 0.1), m.at(4, 0, 3.2)], ["02_canto", m.at(17, -17, 0.1), m.at(3, -3, 3.0)], ["03_oeste", m.at(-19, 13, 0.1), m.at(-3, 1, 2.6)],
			["04_varanda", farm(8.8, -7.0), farm(8.6, 4) + Vector3.UP * 1.0], ["05_porta", farm(9.6, 1.4), farm(7, 0.2) + Vector3.UP * 1.3], ["06_sul", m.at(8, 19, 0.1), m.at(2, 8, 3.0)],
			["07_celeiro", m.at(14, -36, 0.1), m.at(0, -52, 2.5)], ["08_celeiro_dentro", m.at(3.0, -51.4, 0.1), m.at(-3, -68, 1.4)], ["09_alojamento", m.at(30, 50, 0.1), m.at(38, 57, 1.4)]]
	else:
		for id: String in ["front", "office_hall", "dining_hall", "bedroom_door"]:
			m.set_door(id, true, true)
		shots = [["11_entrada", farm(-1.6, -0.4), farm(7, 0) + Vector3.UP * 1.3], ["12_sala", farm(0.2, -2.2), farm(3.6, -7.2) + Vector3.UP * 0.9], ["13_sala_janelas", farm(1.0, -7.0), farm(6.6, -3.0) + Vector3.UP * 1.0],
			["14_cozinha", farm(-2.0, 2.4), farm(-5.4, 6.8) + Vector3.UP * 0.7], ["15_jantar", farm(0.2, 2.2), farm(4.4, 6.4) + Vector3.UP * 0.8], ["16_escritorio", farm(-1.8, -2.2), farm(-5.4, -6.6) + Vector3.UP * 0.8],
			["17_quarto", farm(0.4, -2.2, true), farm(4.2, -7.0, true) + Vector3.UP * 0.7], ["18_menina", farm(0.0, 2.2, true), farm(5.0, 6.6, true) + Vector3.UP * 0.6], ["19_escada", farm(2.4, -0.7), farm(-5, 0.6) + Vector3.UP * 1.9]]
	for shot: Array in shots:
		await stand(shot[1], shot[2])
		case.hud.hide()
		if args[1] == "mao":
			case.local_hunter.camera.fov = 34.0
		await snap(shot[0])
		print("CUSTO %s: %d chamadas, %d mil triângulos" % [shot[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	print("CAPTURAS OK")
	quit()
