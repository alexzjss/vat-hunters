## Capturas do dia de Remanso Fundo, com janela:
##   godot4 --path game --rendering-method gl_compatibility --fixed-fps 60 \
##     --script res://tools/remanso_capture.gd -- PASTA [partes…]
## Partes: out, town, manor, water, proof e, à noite, night e end. Escreve também o custo de cada quadro.
extends SceneTree

const Launcher := preload("res://scripts/cases/remanso/fundo_launcher.gd")
const Map := preload("res://scripts/cases/remanso/fundo_map.gd")

var launcher: Launcher
var world: Node3D
var case: Node3D
var map: Map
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
	launcher.name = "Remanso"
	root.add_child(launcher)
	await steps(5)
	launcher._skip_ahead()
	await steps(3)
	launcher.run._finish_scene()
	await steps(20)
	world = launcher.world
	case = world.case
	map = world.guest_of(launcher.Guest.REMANSO).town
	for id: String in case.Texts.ASIDES:
		case._said[id] = true
	case._scare = ""
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for part: String in ["out", "town", "manor", "water", "proof"]:
		if args.size() < 2 or part in args.slice(1):
			await call("_shoot_" + part)
	if "night" in args or "end" in args:
		await _shoot_night("end" in args)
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
	world.terrain.collide_around([at] as Array[Vector3], true)
	await steps(20)


func snap(name: String) -> void:
	var eye: Vector3 = case.local_hunter.global_position
	world.forest.look_from(eye, true)
	world.undergrowth.look_from(eye, true)
	case.notice_time = 0.0
	RenderingServer.render_loop_enabled = true
	for i in range(3):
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


func at(x: float, y: float, lift := 0.05) -> Vector3:
	return map.spot(Vector2(x, y), lift)


func _inside(name: String, house: String, from: Vector2, to: Vector3, up := 0.05) -> void:
	await stand(map.at(house, from.x, up, from.y), map.at(house, to.x, to.y, to.z))
	await snap(name)


func _shoot_out() -> void:
	await stand(at(52, 19), at(0, 22, 2.0))
	await snap("01_rua")
	await stand(at(-48, 20), at(20, 22, 1.5))
	await snap("02_rua_de_volta")
	await stand(at(13, 11.5), at(13, 0, 0.9))
	await snap("03_patio")
	await stand(at(-58, 42), at(-63, 56, 2.0))
	await snap("04_capela")
	await stand(at(-46.5, 60), at(-52, 62, 1.2))
	await snap("05_jazigo")
	await stand(at(-71.6, 52.5), at(-71.8, 58, 0.2))
	await snap("06_duas_pedras")
	await stand(at(-133, -14), at(-160, -21, 3.0))
	await snap("07_portao")
	await stand(at(-196, -14), at(-180, -20, 3.0))
	await snap("08_fundos_do_casarao")


func _shoot_town() -> void:
	await _inside("11_escola", "school", Vector2(1.0, 3.4), Vector3(-1.6, 1.2, -3))
	await _inside("12_consultorio", "clinic", Vector2(-0.6, 3.2), Vector3(0.6, 1.1, -3))
	await _inside("13_armazem", "store", Vector2(-1.2, 3.6), Vector3(0.9, 1.1, -3))
	await _inside("14_delegacia", "station", Vector2(-0.6, 3.4), Vector3(0.4, 1.1, -3))
	await _inside("15_genesio", "genesio", Vector2(-1.0, 3.2), Vector3(1.2, 1.1, -3))
	await _inside("16_serraria", "mill", Vector2(1.5, 5.6), Vector3(3.5, 1.4, -4))
	await _inside("17_quartinho", "mill", Vector2(7.1, -0.6), Vector3(8.4, 0.4, -5))


func _shoot_manor() -> void:
	await _inside("21_entrada", "manor", Vector2(0.9, 5.2), Vector3(1.0, 1.4, -2))
	await _inside("22_corredor", "manor", Vector2(-5.9, -1.1), Vector3(4, 1.3, -1.4))
	await _inside("23_musica", "manor", Vector2(-2.0, -2.4), Vector3(-4, 1.3, -6))
	await _inside("24_escritorio", "manor", Vector2(3.4, -2.3), Vector3(4.6, 1.1, -6))
	await _inside("25_escada", "manor", Vector2(4.2, 5.3), Vector3(5.8, 1.9, 1.0))
	await _inside("26_quarto_montado", "manor", Vector2(-3.0, -1.9), Vector3(-3.6, 3.6, -5.6), 3.1)
	await _inside("27_banheiro", "manor", Vector2(0.8, -1.9), Vector3(0.6, 3.1, -4.7), 3.1)
	await _inside("28_casal", "manor", Vector2(5.6, -3.0), Vector3(3.4, 4.2, -1.6), 3.1)


func _shoot_water() -> void:
	await stand(at(-112, -61.5), at(-108, -64, 0.0))
	await snap("31_pegadas")
	await stand(at(35.4, -111), at(38.2, -112.8, 0.0))
	await snap("32_corpo")
	await stand(at(42, -95), at(48, -105, 0.2))
	await snap("33_barco")
	await stand(at(150, -99), at(160, -91, 1.0))
	await snap("34_roda")
	await stand(at(121, -99), at(110, -110, 0.5))
	await snap("35_ponte")
	var pose := Map.trip(0)
	await stand(pose * Vector3(0.6, 0.1, 9.0), pose * Vector3(0, 0, -4))
	await snap("36_curva_marcas")
	pose = Map.trip(1)
	await stand(pose * Vector3(0.6, 0.1, 6.0), pose * Vector3(-1.6, 0, 0))
	await snap("37_acostamento")


func _shoot_proof() -> void:
	var car := map.valter_car()
	await stand(car * Vector3(1.9, 0.05, 0.6), car * Vector3(-0.1, 0.95, -0.35))
	await snap("41_carro_de_valter")
	# A foto da curva, como sai no papel.
	var lady := map.lady_at() + Vector3.UP * 1.1
	var road := Map.trip(0).origin
	await stand(lady + (road - lady).normalized() * Vector3(5.5, 0, 5.5) + Vector3(0, road.y - lady.y + 0.1, 0), lady)
	await snap("42_curva_a_olho")
	case.lab.developed.connect(func(id: String, picture: Texture2D) -> void:
		if id == "curve":
			picture.get_image().save_jpg(folder + "/43_curva_na_foto.jpg", 0.9))
	RenderingServer.render_loop_enabled = true
	case.lab.shoot("curve", case.local_hunter.head.global_position, -case.local_hunter.head.global_basis.z)
	var tomb: Vector3 = case.inv.spot("coffin")
	case.lab.developed.connect(func(id: String, picture: Texture2D) -> void:
		if id == "coffin":
			picture.get_image().save_jpg(folder + "/44_caixao_na_foto.jpg", 0.9))
	await stand(tomb + Vector3(2.7, -1.15, 0), tomb)
	case.lab.shoot("coffin", case.local_hunter.head.global_position, -case.local_hunter.head.global_basis.z)
	for i in range(6):
		await process_frame
	RenderingServer.render_loop_enabled = false
	case.run.campaign.set_fact("chalk", "corridor")
	case._place_chalk()
	await _inside("45_giz", "manor", Vector2(0.3, -0.6), Vector3(0.5, 1.4, -1.8))


func _shoot_night(late: bool) -> void:
	launcher.study()
	launcher.run.campaign.end_day()
	await steps(5)
	launcher.run._finish_scene()
	await steps(30)
	var night: Node3D = case.night
	night._lines.clear()
	launcher.run.radio.clear()
	night._seen_wait = 1e9
	case._set_flashlight(true)
	case._sync_hands()
	if not late:
		await _inside("51_armazem", "store", Vector2(-2.6, 1.4), Vector3(-2.6, 1.1, -1.0))
		await stand(at(-100, 6), at(-80, 14, 1.2))
		night.her = {"on": true, "at": at(-91, 10, 0.0), "yaw": 0.0, "mode": "still", "form": 1}
		night._still_left = 1e9
		night.her.yaw = atan2(-(case.local_hunter.global_position.x - night.her.at.x), -(case.local_hunter.global_position.z - night.her.at.z))
		await snap("52_ela_a_pe")
		night.her.on = false
		await _inside("57_serraria", "mill", Vector2(7.1, -2.4), Vector3(9.4, 0.5, -4.6))
		return
	night._capture(1)
	await steps(330)
	await snap_dream("53_sonho")
	night._wake(1, true)
	await steps(5)
	night.state.has = {"ribbon": true, "doll": true, "thimble": true, "salt": true}
	night.state.hammer = true
	night.state.salt = 3
	night.state.house = true
	night.ride.idle = true
	night.act = 3
	night._hunt_left = INF
	night.her = {"on": true, "at": map.at("manor", 0.8, 0.0, 5.4), "yaw": map.turn("manor"), "mode": "still", "form": 1}
	night._still_left = 1e9
	night.state.doors["hall"] = 1e9
	await _inside("54_corredor", "manor", Vector2(1.3, -1.3), Vector3(0.9, 1.2, 4.0))
	night.state.broken.append("corridor")
	night._share()
	await _inside("55_parede", "manor", Vector2(0.5, -0.5), Vector3(0.5, 1.2, -4.0))
	night.her.at = map.at("manor", 0.5, 0.0, -2.9)
	await _inside("56_quarto", "manor", Vector2(-0.5, -4.4), Vector3(0.9, 1.0, -2.6))


func snap_dream(name: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in range(3):
		await process_frame
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [folder, name], 0.9)
	RenderingServer.render_loop_enabled = false
