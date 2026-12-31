## Capturas da Mina do Corvo em blocos, com janela:
##   godot4 --path game --rendering-method gl_compatibility --fixed-fps 60 \
##     --script res://tools/mina_capture.gd -- PASTA [partes…]
## Partes: camp, inside, woods, mine, slope. Escreve também o custo de cada quadro.
extends SceneTree

const Launcher := preload("res://scripts/cases/mina/mine_launcher.gd")

var launcher: Launcher
var world: Node3D
var case: Node3D
var map: Node3D
var folder := ""
var _frozen := false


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
	launcher.name = "Mina"
	root.add_child(launcher)
	await steps(5)
	launcher._skip_ahead()
	await steps(3)
	launcher.run._finish_scene()
	await steps(20)
	world = launcher.world
	case = world.case
	map = world.guest_of(launcher.Guest.MINE).mine
	for id: String in case.Texts.ASIDES:
		case._said[id] = true
	case.notice_time = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for part: String in ["camp", "inside", "woods", "mine", "slope"]:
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
	await steps(5)


func snap(name: String) -> void:
	var eye: Vector3 = case.local_hunter.global_position
	world.forest.look_from(eye, true)
	world.undergrowth.look_from(eye, true)
	launcher.Guest.Dressing.bounce(world.run.cycle.mist_tint())
	world.guest_of(launcher.Guest.MINE).set("_shade", map.tunnels.depth_at(eye + Vector3.UP * 1.6))
	RenderingServer.render_loop_enabled = true
	for i in range(4):
		await process_frame
	var calls := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var tris := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [folder, name], 0.9)
	RenderingServer.render_loop_enabled = false
	print("%s: %d chamadas, %.2f milhoes de triangulos" % [name, calls, tris / 1e6])


func _shoot_camp() -> void:
	await stand(map.spot(22, -128, 0.1), map.spot(-4, -92, 2.0))
	await snap("camp_chegada")
	await stand(map.spot(12, -78, 0.1), map.spot(-45, -96, 1.0))
	await snap("camp_vala")
	await stand(map.spot(34, -76, 0.1), map.spot(26, -71, 1.0))
	await snap("camp_beto")
	await stand(map.spot(-9, -109, 0.1), map.at("refeitorio", -1.0, 1.5, 4.5))
	await snap("camp_frente")
	await stand(map.spot(18, -84, 0.1), map.at("refeitorio", 6.0, 1.2, 0.0))
	await snap("camp_lenha")
	await stand(map.at("alojamento", 5.0, 0.1, 9.0), map.at("alojamento", -1.0, 1.4, 3.0))
	await snap("camp_alojamento")


func _shoot_inside() -> void:
	await stand(map.at("refeitorio", -1.2, 0.03, 3.2), map.at("refeitorio", -4.0, 1.3, -3.0))
	await snap("in_refeitorio")
	await stand(map.at("refeitorio", 6.4, 0.03, 1.2), map.at("refeitorio", 6.4, 0.8, -4.2))
	await snap("in_despensa")
	await stand(map.at("alojamento", 2.0, 0.03, 2.4), map.at("alojamento", -4.0, 0.6, -2.0))
	await snap("in_alojamento")
	await stand(map.at("enfermaria", -1.8, 0.03, -2.0), map.at("enfermaria", 2.0, 1.1, 1.5))
	await snap("in_enfermaria")
	for who: String in map.people:
		var person: Node3D = map.people[who]
		var eye: Vector3 = person.to_global(Vector3(0.45, 0.02, -1.35))
		await stand(eye, person.to_global(Vector3(0, 1.45, 0)))
		await steps(60)
		case.notice_time = 0.0
		await snap("gente_" + who)


func _shoot_woods() -> void:
	var pine: Vector2 = map.PINES[case.pine_spot]
	await stand(map.spot(pine.x + 5, pine.y - 9, 0.1), map.spot(pine.x, pine.y, 6.0))
	await snap("mata_lauro")
	var end: Vector2 = map.clearing()
	await stand(map.spot(end.x + 2, end.y - 5, 0.1), map.spot(end.x, end.y + 6, 2.4))
	await snap("mata_clareira")
	await stand(map.spot(map.FIRE.x - 5, map.FIRE.y - 5, 0.1), map.spot(map.FIRE.x, map.FIRE.y, 0.2))
	await snap("mata_fogueira")
	await stand(map.spot(map.BEAR.x + 1.5, map.BEAR.y - 3.2, 0.1), map.spot(map.BEAR.x + 0.3, map.BEAR.y, 0.4))
	await snap("mata_urso")


func _shoot_mine() -> void:
	var t = map.tunnels
	await stand(map.spot(4, 27, 0.1), map.spot(0, 38, 1.3))
	await snap("mina_boca")
	case.local_hunter.lamp.show()
	await stand(t.at(0, 20, 0.05), t.at(0, 50, 1.2))
	await snap("mina_galeria")
	await stand(t.at(0, 51, 0.05), t.at(0, 56, 1.2))
	await snap("mina_fresta")
	await stand(t.at(3.6, 57.6, 0.05), t.at(-0.6, 62.4, 0.2))
	await snap("mina_camara")
	await stand(t.at(0, 65.4, 0.05), t.at(0, 71, 1.3))
	await snap("mina_pedra")
	await stand(t.at(-41.5, 81.5, 0.05), t.at(-48.0, 87.0, 1.0))
	await snap("mina_maquinas")
	await stand(t.at(-49.0, 83.0, 0.05), t.at(-49.0, 87.0, 1.0))
	await snap("mina_caldeira")
	await stand(map.spot(0.6, 33.0, 0.1), t.at(0, 12, 2.5))
	await snap("mina_entrada")
	await stand(t.at(0.5, 97.0, 0.05), t.at(-1.0, 105.0, 0.7))
	await snap("mina_estabulo")
	await stand(t.at(42.0, 80.0, 0.05), t.at(50.0, 85.0, 0.3))
	await snap("mina_poco")


func _shoot_slope() -> void:
	var c: Vector3 = map.vent(case.lair)
	await stand(Vector3(c.x + 4, map.World.height_at(c.x + 4, c.z + 6) + 0.05, c.z + 6), c)
	await snap("encosta_respiradouro")
	await stand(map.spot(30, 95, 0.1), map.spot(0, -90, 0))
	await snap("encosta_vista")
