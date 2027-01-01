## Capturas do Hospital São Lázaro, com janela:
##   godot4 --path game --rendering-method gl_compatibility --fixed-fps 60 \
##     --script res://tools/hospital_capture.gd -- PASTA [partes…]
## Partes: out, up, near, ground, below, gate. Escreve também o custo de cada quadro.
extends SceneTree

const Launcher := preload("res://scripts/cases/hospital/ward_launcher.gd")

var launcher: Launcher
var world: Node3D
var case: Node3D
var map: Node3D
var folder := ""


func _initialize() -> void:
	_run.call_deferred()


func steps(count: int) -> void:
	for i in range(count):
		await physics_frame


func _run() -> void:
	RenderingServer.render_loop_enabled = false
	var args := OS.get_cmdline_user_args()
	folder = args[0]
	launcher = Launcher.new()
	launcher.name = "Hospital"
	root.add_child(launcher)
	await steps(5)
	launcher._skip_ahead()
	await steps(3)
	launcher.run._finish_scene()
	await steps(20)
	world = launcher.world
	case = world.case
	map = world.guest_of(launcher.Guest.HOSPITAL).ward
	print("o hospital montou em %.1f s" % (map.built_in / 1000.0))
	for id: String in case.Texts.ASIDES:
		case._said[id] = true
	case.notice_time = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for part: String in ["out", "up", "near", "ground", "below", "gate"]:
		if args.size() < 2 or part in args.slice(1):
			await call("_shoot_" + part)
	print("CAPTURAS OK")
	quit()


func stand(at: Vector3, look: Vector3) -> void:
	var hunter: Node3D = case.local_hunter
	hunter.global_position = at
	hunter.velocity = Vector3.ZERO
	var to := look - (at + Vector3.UP * 1.65)
	hunter.rotation.y = atan2(-to.x, -to.z)
	hunter.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	hunter.force_update_transform()
	await steps(30)


func snap(name: String) -> void:
	var eye: Vector3 = case.local_hunter.global_position
	world.forest.look_from(eye, true)
	world.undergrowth.look_from(eye, true)
	case.notice_time = 0.0
	RenderingServer.render_loop_enabled = true
	for i in range(4):
		await process_frame
	var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var tris := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [folder, name], 0.9)
	RenderingServer.render_loop_enabled = false
	print("%s: %d chamadas, %.2f milhoes de triangulos" % [name, calls, tris / 1e6])


func light(on: bool) -> void:
	if case.local_hunter.lamp.visible != on:
		case._set_flashlight(on)
		case._sync_hands()
	await steps(40)


func _shoot_out() -> void:
	await stand(Vector3(893, world.World.height_at(893, -620) + 0.1, -620), Vector3(975, 44, -646))
	await snap("out_chegada")
	await stand(Vector3(938, 41.1, -629), Vector3(979, 44.5, -644))
	await snap("out_passarela")
	await stand(Vector3(976, 41.1, -637.6), Vector3(979, 43.2, -644))
	await snap("out_porta")
	await stand(Vector3(899.5, world.World.height_at(899, -647) + 0.1, -647), Vector3(897, 46, -655))
	await snap("out_capelinha")


func _shoot_up() -> void:
	await stand(map.inn(2, 20.0, 0.03, 9.7), map.inn(2, 2.0, 1.1, 10.4))
	await snap("up_corredor")
	await stand(map.at("big_ward", -10.8, 0.03, -3.4), map.at("big_ward", 4.0, 1.1, 1.0))
	await snap("up_abrigo")
	await stand(map.at("nurse", -5.6, 0.03, -3.4), map.at("nurse", 0.5, 1.0, 1.6))
	await snap("up_posto")
	await stand(map.at("old_ward", 3.8, 0.03, 3.0), map.at("old_ward", -3.0, 1.0, -1.2))
	await snap("up_velha")
	await stand(map.at("waiting", 5.6, 0.03, 1.8), map.at("waiting", -2.4, 1.0, -1.4))
	await snap("up_espera")
	for who: String in map.people:
		var person: Node3D = map.people[who]
		await stand(person.to_global(Vector3(0.35, 0.02, -1.25)), person.to_global(Vector3(0, 1.4, 0)))
		await snap("gente_" + who)


func _shoot_near() -> void:
	var spots := [["big_ward", -6.0, 3.4, -11.0, -3.4], ["big_ward", -11.2, -0.3, -6.0, 3.4], ["big_ward", 2.2, 0.1, 6.0, 3.4], ["big_ward", 0.0, 0.3, 4.2, -3.6], ["big_ward", 11.2, -1.6, 2.0, 0.6],
		["nurse", -1.0, -3.4, 4.0, 3.0], ["nurse", 6.0, -3.6, -4.0, 1.0], ["nurse", 0.2, 1.8, 5.5, -2.6], ["nurse", -2.9, -2.3, -5.6, 2.6], ["children", 1.8, -0.4, -3.2, -3.4],
		["big_ward", 9.2, -0.9, 9.5, -3.6], ["big_ward", -7.6, 1.5, -8.9, 3.4], ["children", -2.4, -1.0, -4.4, -3.3], ["nurse", -3.7, -3.5, -1.0, 2.0]]
	for i in range(spots.size()):
		var s: Array = spots[i]
		await stand(map.at(s[0], s[1], 0.03, s[2]), map.at(s[0], s[3], 0.5, s[4]))
		await snap("perto_%d" % i)


func _shoot_ground() -> void:
	await stand(map.inn(1, 29.0, 0.03, 1.4), map.inn(1, 29.0, 1.3, 14.0))
	await snap("gr_recepcao")
	await stand(map.inn(1, 36.0, 0.03, 10.0), map.inn(1, 10.0, 1.2, 10.0))
	await snap("gr_corredor")
	await stand(map.at("power", 0.4, 0.33, -2.0), map.at("power", -1.0, 1.2, 3.0))
	await snap("gr_forca")
	await stand(map.at("lab", 3.6, 0.03, -2.6), map.at("lab", -2.4, 0.9, 3.0))
	await snap("gr_laboratorio")
	await stand(map.at("archive", 3.8, 0.03, 2.6), map.at("archive", -1.0, 0.9, -2.0))
	await snap("gr_arquivo")


func _shoot_below() -> void:
	await light(true)
	await stand(map.inn(1, 31.5, 0.05, 12.4), map.inn(0, 30.0, 2.4, 19.0))
	await snap("be_escada")
	await stand(map.inn(0, 27.2, 0.03, 12.2), map.inn(0, 31.3, 1.2, 9.3))
	await snap("be_couto_longe")
	await stand(map.inn(0, 31.0, 0.03, 10.9), map.inn(0, 31.3, 1.35, 9.3))
	await snap("be_couto")
	await stand(map.inn(0, 27.6, 0.03, 10.0), map.inn(0, 20.0, 1.2, 10.0))
	await snap("be_grade")
	map.open_gates(true)
	await stand(map.at("baths", -11.0, 0.03, -3.4), map.at("baths", 0.0, 0.8, 0.6))
	await snap("be_banheiras")
	map.open_gates(false)
	await light(false)


func _shoot_gate() -> void:
	var wheel: Vector3 = case.wheel_at()
	var base: Transform3D = world.mark("represa_volante")
	await stand(base * Vector3(0.5, 0.1, 1.5), wheel)
	await snap("rep_volante")
