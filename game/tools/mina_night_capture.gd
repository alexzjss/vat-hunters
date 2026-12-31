## Capturas da noite da Mina do Corvo, com janela:
##   godot4 --path game --rendering-method gl_compatibility --fixed-fps 60 \
##     --script res://tools/mina_night_capture.gd -- PASTA [mata|mina|fim]
extends "res://tools/mina_capture.gd"

const Campaign := preload("res://scripts/campaign/campaign.gd")
const Stage := preload("res://scripts/cases/mina/mine_stage.gd")
var night: Node3D
var stage: Stage


func _run() -> void:
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	launcher = Launcher.new()
	launcher.name = "Mina"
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
	for id: String in night.Texts.ASIDES:
		night._said[id] = true
	case.notice_time = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await quiet()
	for part: String in ["mata", "mina", "fim"]:
		if args.size() < 2 or part in args.slice(1):
			await call("_shoot_" + part)
	print("CAPTURAS OK")
	quit()


func quiet() -> void:
	night.hunt.hunt_wait = 1e9
	night.hunt.scares.silence_left = 1e9
	case.notice_time = 0.0
	case.local_hunter.lamp.show()


func pose(at: Vector3, clip: StringName, seconds: float, toward: Vector3, frames := 40) -> void:
	night.hunt.brain.vanish()
	night.hunt.brain.at = at
	night.hunt.brain.show({"clip": clip, "seconds": seconds, "face": (toward - at).normalized(), "sure": true, "hold": 99.0})
	await steps(frames)
	case.notice_time = 0.0


func _shoot_mata() -> void:
	await stand(map.at("refeitorio", 9.0, 0.1, 20.0), map.at("refeitorio", -2.0, 1.8, 4.5))
	await snap("noite_acampamento")
	# Na copa, visto de baixo.
	var here := map.spot(-20, 10, 0.1) as Vector3
	var me := stage.to_stage(here)
	var tree := Vector3.INF
	for one: Vector3 in stage.trees:
		if one.distance_to(me) > 8.0 and one.distance_to(me) < 13.0 and stage.clear(me, one) and (not tree.is_finite() or one.distance_to(me) < tree.distance_to(me)):
			tree = one
	await stand(here, stage.to_world(tree) + Vector3.UP * 9.2)
	await pose(tree, &"perch", 9.0, me)
	await snap("noite_copa")
	var way := (me - tree).normalized()
	var tall := tree + way.cross(Vector3.UP) * 4.4 + way * 1.2
	await pose(tall, &"tall", 9.0, me, 100)
	await stand(here, stage.to_world(tall) + Vector3.UP * 1.6)
	await snap("noite_de_pe")
	# Na borda do fogo.
	night._light(me + (tree - me).normalized() * 2.2, 60.0, Stage.FLAME_REACH, "flare")
	await pose(me + (tree - me).normalized() * 7.6, &"stare", 9.0, me)
	await stand(here, stage.to_world(me + (tree - me).normalized() * 7.6) + Vector3.UP * 1.2)
	await snap("noite_chama")
	night.hunt.brain.vanish()


func _shoot_mina() -> void:
	var at := func(x: float, d: float, lift := 0.05) -> Vector3: return stage.to_world(stage.mine(x, d)) + Vector3.UP * lift
	await stand(stage.to_world(stage.pantry) + Vector3.UP * 0.05, stage.to_world(stage.nora_spot) + Vector3.UP * 0.7)
	await steps(20)
	quiet()
	await snap("noite_nora")
	night.hunt._advance(3)
	night.state.charges = [true, true, true]
	night.state.soak = 2
	night.state.wire = 2
	night._share()
	quiet()
	await stand(at.call(0.6, 29.2), at.call(2.3, 31.0, 0.9))
	await snap("noite_cargas")
	night.state.nora = "lever"
	night.nora.at = stage.to_stage(night.trap.lever_at()) + Vector3(0.9, 0, 0.5)
	night.nora.face(stage.gates[0][0])
	night._share()
	await stand(night.trap.lever_at() + Vector3(-2.6, -0.5, -2.6), night.trap.lever_at() + Vector3(0.4, 0.2, 0))
	await steps(30)
	quiet()
	await snap("noite_alavanca")
	await stand(at.call(0.0, 24.0), at.call(0.0, 50.0, 1.4))
	for i in range(3000):
		await physics_frame
		if night.hunt.lured() and night.hunt.brain.lure.phase == "cross" and Stage.depth(night.hunt.brain.at) < 37.6:
			break
	quiet()
	await snap("noite_isca")
	night.hunt.brain.end_lure()
	quiet()
	# O arrasto, pelos olhos de quem é levado.
	var prey: Dictionary = night.hunt.hunters[0]
	await stand(at.call(0.0, 47.0), at.call(0.0, 60.0, 1.0))
	night.state.wire = 0
	night.state.nora = "tied"
	night.nora.at = stage.nora_spot
	night.nora.face(stage.pantry)
	night.hunt.brain.vanish()
	night.hunt.brain.at = prey.at + Vector3(0, 0, -1)
	prey.health = 60
	case.health[1] = 60
	night.hunt._on_struck(1)
	await steps(150)
	case.notice_time = 0.0
	await snap("noite_arrasto")
	await steps(500)
	case.notice_time = 0.0
	await snap("noite_preso")


func _shoot_fim() -> void:
	night.state.charges = [true, true, true]
	night.state.soak = 2
	night._share()
	var at := func(x: float, d: float, lift := 0.05) -> Vector3: return stage.to_world(stage.mine(x, d)) + Vector3.UP * lift
	if case.local_hunter.captive != &"":
		await steps(900)
	await stand(map.spot(1.2, 25.0, 0.1), map.spot(0, 38, 2.2))
	night._boom.rpc(true, true)
	await steps(48)
	await snap("noite_explosao")
	night.state.nora = "car"
	night._win()
	for i in range(1500):
		await physics_frame
		if launcher.run.campaign.phase == Campaign.Phase.DAWN:
			break
	launcher.run._finish_scene()
	await steps(10)
	var spot: Vector3 = map.at("refeitorio", -1.0, 0.0, 11.5)
	spot.y = map.World.height_at(spot.x, spot.z) + 0.05
	await stand(spot, map.at("refeitorio", -1.6, 1.4, 6.8))
	case.notice_time = 0.0
	await snap("fim_turma")
	var car: Node3D = world.car
	await stand(car.global_transform * Vector3(1.9, 0.1, 0.4), car.global_transform * Vector3(0.36, 0.75, 0.75))
	case.notice_time = 0.0
	await snap("fim_nora")
