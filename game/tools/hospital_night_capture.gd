## Capturas da noite do Hospital São Lázaro, com janela:
##   godot4 --path game --rendering-method gl_compatibility --fixed-fps 60 \
##     --script res://tools/hospital_night_capture.gd -- PASTA [cima|baixo|preso|fim|manha]
extends "res://tools/hospital_capture.gd"

const Map := preload("res://scripts/cases/hospital/ward_map.gd")
const Stage := preload("res://scripts/cases/hospital/ward_stage.gd")
var night: Node3D
var stage: Stage


func _run() -> void:
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	launcher = Launcher.new()
	launcher.name = "Hospital"
	root.add_child(launcher)
	await steps(5)
	launcher._start = "--noite"
	launcher._knowing = true
	launcher._skip_ahead()
	await steps(3)
	launcher.run._finish_scene()
	await steps(20)
	world = launcher.world
	case = world.case
	night = case.night
	stage = night.stage
	map = case.map
	for id: String in case.Texts.ASIDES:
		case._said[id] = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await quiet()
	for part: String in ["cima", "baixo", "preso", "fim", "manha"]:
		if args.size() < 2 or part in args.slice(1):
			await call("_shoot_" + part)
	print("CAPTURAS OK")
	quit()


func quiet() -> void:
	night.hunt.hunt_wait = 1e9
	night.hunt.scares.silence_left = 1e9
	night.hunt._round_wait = 1e9
	night._dalva_wait = 1e9
	case.notice_time = 0.0
	if not case.local_hunter.lamp.visible:
		await light(true)


func pose(at: Vector3, clip: StringName, toward: Vector3, frames := 40) -> void:
	var brain: RefCounted = night.hunt.brain
	brain.vanish()
	brain.at = at
	brain.show({"clip": clip, "seconds": 99.0, "close": true, "face": (toward - at).normalized(), "sure": true, "hold": 99.0})
	await steps(frames)
	case.notice_time = 0.0


func _shoot_cima() -> void:
	var here := stage.spot(1, 20.0, 10.0)
	await stand(map.inn(1, 20.0, 0.05, 10.0), map.inn(1, 6.0, 1.2, 10.0))
	await pose(stage.spot(1, 13.5, 10.0), &"count", stage.spot(1, 0.0, 10.0))
	await snap("n_conta")
	await pose(stage.spot(1, 17.4, 10.0), &"lunge", here, 20)
	await snap("n_susto")
	await stand(map.inn(1, 17.0, 0.05, 11.0), map.inn(1, 20.0, 0.0, 10.0))
	await pose(stage.spot(1, 20.0, 10.0), &"fingers", stage.spot(1, 17.0, 11.0))
	await snap("n_dedos")
	night.hunt.brain.vanish()
	night.state.power = true
	night.state.lit = ["servico", "consultas"]
	night._share()
	await stand(map.inn(1, 37.2, 0.05, 9.7), map.inn(1, 20.0, 1.2, 10.0))
	await snap("n_alas")
	await stand(map.at("power", -1.0, 0.35, -2.6), map.at("power", -2.4, 1.1, 2.6))
	await snap("n_forca")


func _shoot_baixo() -> void:
	night.state.lit = []
	night._share()
	await stand(map.inn(0, 27.4, 0.05, 10.4), map.inn(0, 24.0, 1.2, 10.0))
	await snap("n_grade")
	night.state.gate = true
	night._share()
	await stand(map.inn(0, 22.0, 0.05, 10.0), map.inn(0, 6.0, 0.9, 10.0))
	await pose(stage.spot(0, 16.0, 10.0), &"creep", stage.spot(0, 22.0, 10.0))
	await snap("n_procura")
	await pose(stage.spot(0, 19.2, 10.0), &"run", stage.spot(0, 22.0, 10.0), 30)
	await snap("n_vem")
	night.hunt.brain.vanish()
	await stand(night.osorio_at() + Vector3(-0.7, 0.05, -1.7), night.osorio_at() + Vector3.UP * 1.3)
	await snap("n_osorio")
	var box: Vector3 = night.box_at()
	await stand(map.at(case.lair, 2.2 if case.lair != "boiler" else 4.4, 0.05, -3.0 if Map.ROOMS[case.lair][2] > 10.0 else 3.2), Vector3(box.x - 0.9, box.y - 0.1, box.z))
	await snap("n_quarto")




func _shoot_preso() -> void:
	night.hunt._advance(3)
	quiet()
	await stand(map.inn(1, 20.0, 0.05, 10.0), map.inn(1, 6.0, 1.2, 10.0))
	var prey: Dictionary = night.hunt.hunters[0]
	prey.health = 20
	night.hunt.brain.at = prey.at + Vector3(1, 0, 0)
	night.hunt._on_struck(prey.id)
	await steps(330)
	var ropes: RefCounted = night.hunt.captivity
	for looking: bool in [true, false]:
		ropes.ropes[prey.id].looking = looking
		ropes.ropes[prey.id].left = 30.0
		ropes.ropes[prey.id].turn = 0.4
		night._share()
		await steps(70)
		await snap("n_preso_olha" if looking else "n_preso_vira")
	ropes._release(prey, prey.at, 100, true)
	await steps(20)


func _shoot_fim() -> void:
	quiet()
	night.hunt.report(&"box")
	quiet()
	night.state.gate = true
	night.state.lit = []
	night.state.tubs.phase = "dark"
	night.state.box = "tub"
	night.state.tubs.music = 1
	night.tubs._music()
	night._share()
	await stand(map.at("baths", -3.0, 0.05, -3.6), night.tubs.center(1))
	await snap("n_caixa")
	night.tubs._hide()
	night.state.tubs.spot = 1
	night.state.tubs.decoy = 0
	night.hunt.brain.at = night.tubs.on_stage(1)
	night._share()
	await steps(150)
	await snap("n_procurar")
	night.dalva_comes()
	night._dalva = night.tubs.beside(1)
	await steps(60)
	await stand(map.at("baths", -4.6, 0.05, 2.4), night.dalva_at() + Vector3.UP * 1.1)
	await snap("n_dalva")
	night.state.dalva = "out"
	await stand(map.at("gallery", 0.0, 1.2, -1.6), map.at("gallery", 0.0, 2.1, -3.85))
	await snap("n_quadro")
	await stand(map.at("baths", -3.0, 0.05, -3.6), night.tubs.center(1, 1.6))
	night.state.dalva = "desk"
	night.state.tubs.statue = 1
	night.state.tubs.phase = "won"
	night.win()
	await steps(400)
	await snap("n_fim")


func _shoot_manha() -> void:
	if not night.hunt.over:
		night.state.tubs.statue = 1
		night.win()
	await steps(700)
	launcher.run._finish_scene()
	await steps(20)
	await light(false)
	await stand(Map.DOOR_OUT + Vector3(0.6, 0.05, 3.4), Vector3(979.0, 42.0, -643.0))
	await steps(170)
	await snap("f_ralo")
	await steps(260)
	await snap("f_gente")
	case.morning._lines = []
	case.morning._wait = 0.0
	await steps(20)
	case.morning._choose("deliver")
	await stand(Map.DOOR_OUT + Vector3(-1.0, 0.05, 0.4), Vector3(990.0, 41.0, -634.0))
	await steps(840)
	await snap("f_barco")
