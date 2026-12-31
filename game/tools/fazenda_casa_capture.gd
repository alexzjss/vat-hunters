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
		await snap(shot[0])
	print("CAPTURAS OK")
	quit()
