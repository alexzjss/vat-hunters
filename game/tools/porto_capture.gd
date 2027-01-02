## Capturas de Porto Amaro, com janela:
##   godot4 --path game --rendering-method gl_compatibility --fixed-fps 60 \
##     --script res://tools/porto_capture.gd -- PASTA [partes…]
## Partes: out, houses, people, close, cost, night, mob, double, lair, row, end, again, face, detail. Escreve também o custo de cada quadro.
extends SceneTree

const Launcher := preload("res://scripts/cases/porto/port_launcher.gd")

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
	launcher.name = "Porto"
	root.add_child(launcher)
	await steps(5)
	launcher._skip_ahead()
	await steps(3)
	launcher.run._finish_scene()
	await steps(20)
	world = launcher.world
	case = world.case
	map = world.guest_of(launcher.Guest.PORTO).town
	print("a cidade montou em %.1f s" % (map.built_in / 1000.0))
	for id: String in case.Texts.ASIDES:
		case._said[id] = true
	case.notice_time = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for part: String in ["out", "houses", "people", "close", "cost", "night", "mob", "double", "lair", "row", "end", "again", "face", "detail", "scale"]:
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


func at(x: float, z: float, lift := 0.05) -> Vector3:
	return map.spot(x, z, lift)


func _shoot_out() -> void:
	await stand(at(-98, 52), at(-30, 10, 1.0))
	await snap("01_chegada")
	await stand(at(-50, 2), at(-44, -34, 2.0))
	await snap("02_praca")
	await stand(at(-4, -8), at(60, -8, 1.5))
	await snap("03_rua_baixa")
	await stand(at(4, 28), at(40, 34, 1.5))
	await snap("04_canal")
	await stand(at(map.channel(30.0), 40), at(map.channel(20.0), 20, 0.0))
	await snap("05_lama")
	await stand(at(62, -14), at(74, 4, 2.0))
	await snap("06_estudio")
	await stand(at(104, 18), at(108, -40, 1.0))
	await snap("07_cais")
	await stand(at(map.GRAVES.x + 7, map.GRAVES.y + 14), at(map.GRAVES.x, map.GRAVES.y, 0.6))
	await snap("08_cemiterio")


## As mesmas vistas de antes e de depois do ajuste de tamanho e distância.
func _shoot_scale() -> void:
	await stand(at(-61, 9), at(-46, -12, 1.5))
	await snap("60_do_maverick")
	await stand(at(-50, 14), at(-50, -20, 1.5))
	await snap("61_rua_para_o_norte")
	await stand(at(-50, -48), at(-50, -10, 1.5))
	await snap("62_rua_para_o_sul")
	await stand(at(62, -40), at(62, 0, 1.5))
	await snap("63_rua_do_porto")
	await stand(at(4, 4), at(60, 0, 2.0))
	await snap("64_de_margem_a_margem")
	for house: Array in [["lanchonete", 0.0], ["farmacia", 0.0], ["delegacia", 0.0], ["jonas", 0.0], ["nico", 0.0]]:
		var z: float = map.BUILDINGS[house[0]][3].z * 0.5
		await stand(map.at(house[0], 0.0, 0.05, z - 0.3), map.at(house[0], 0.0, 1.2, -z))
		await snap("65_porta_" + house[0])


func _inside(name: String, house: String, from: Vector2, to: Vector3) -> void:
	await stand(map.at(house, from.x, 0.05, from.y), map.at(house, to.x, to.y, to.z))
	await snap(name)


func _shoot_houses() -> void:
	await _inside("11_lanchonete", "lanchonete", Vector2(3.7, 5.3), Vector3(-1, 1.2, -3))
	await _inside("12_farmacia", "farmacia", Vector2(-3.6, 4.0), Vector3(1, 1.3, -3))
	await _inside("13_delegacia", "delegacia", Vector2(1.5, 4.6), Vector3(0.4, 1.3, -3))
	await _inside("14_jonas", "jonas", Vector2(-3.8, 2.6), Vector3(0.4, 0.8, -1))
	await _inside("15_cinema", "cinema", Vector2(-3.6, 6.4), Vector3(0, 1.6, -2))
	await _inside("16_frigorifico", "icehouse", Vector2(2.0, 12.6), Vector3(-2, 1.4, 0))
	await _inside("17_galpao", "galpao", Vector2(1.6, 4.4), Vector3(-2.4, 1.2, -3))
	case.inv.discover("negative", 1)
	await _inside("18_quarto_escuro", "nico", Vector2(-2.6, -1.4), Vector3(-4.2, 0.9, -3.8))
	var out: Vector3 = map.crack(case.lair, -1.0)
	await stand(out - Vector3(0, 1.45, 0), map.crack(case.lair, 2.0))
	await snap("19_fresta")


## Os três, de frente, e as duas imagens lado a lado.
func _shoot_people() -> void:
	for who: String in case.TWINS:
		case.inv.taken["frame_" + who] = true
		var person: Node3D = map.people[who]
		await stand(person.global_position - person.global_basis.z.normalized() * 1.9 + Vector3.UP * 0.05, person.global_position + Vector3.UP * 1.45)
		await snap("21_%s%s" % [who, "_copia" if who == case.copy else ""])
		RenderingServer.render_loop_enabled = true
		await case.album.take(who, person, case.Folk.FACES[who][1])
		case._compare(who)
		for i in range(4):
			await process_frame
		root.get_texture().get_image().save_jpg("%s/22_%s_lado_a_lado%s.jpg" % [folder, who, "_copia" if who == case.copy else ""], 0.9)
		case.album.close()
		RenderingServer.render_loop_enabled = false


func _shoot_close() -> void:
	await stand(map.at("studio", -3.2, -1.2, 12.0), map.window_at(1).origin)
	await snap("23_vitrine")


## Quanto pesam os moradores: o mesmo lugar vazio, com 4, 8 e 12 deles, juntos na praça.
func _shoot_cost() -> void:
	var all: Array = map.people.keys()
	for who: String in all:
		(map.people[who] as Node3D).hide()
	await stand(at(-50, 4), at(-50, -12, 1.2))
	await snap("31_praca_vazia")
	for count: int in [4, 8, 12]:
		for i in range(count):
			var person: Node3D = map.people[all[i]]
			person.show()
			person.global_position = at(-54.5 + (i % 4) * 3.0, -5.0 - (i / 4) * 2.2, 0.0)
			person.global_rotation.y = PI
		await snap("32_praca_%d" % count)
	for who: String in all:
		map.send_home(who)


## O canal cheio, da praça para o porto.
func _shoot_night() -> void:
	launcher.run.campaign.end_day()
	await steps(5)
	launcher.run._finish_scene()
	await steps(40)
	light(true)
	await stand(at(8, 44), at(44, 52, 0.6))
	await snap("41_canal_cheio")


## A noite aberta e quieta: nada acontece fora do que a captura pede.
func _dark() -> Node3D:
	if case.night == null:
		await _shoot_night()
	var night: Node3D = case.night
	night.hunt.hunt_wait = 1e9
	night.hunt.scares.silence_left = 1e9
	night._swap_wait = 1e9
	return night


func _shoot_mob() -> void:
	var night := await _dark()
	await stand(at(-50, 8), at(-50, -6, 1.2))
	for who: String in night.mob.people.keys():
		night.mob.remove(who)
	var place := {"celso": Vector3(-51.2, 0, 2.5), "zeca": Vector3(-48.4, 0, 0), "donato": Vector3(-52.5, 0, -4)}
	for who: String in place:
		night.mob.add(who, 0)
		night.mob.people[who].at = place[who]
		night.mob._face(night.mob.people[who], Vector3(-50, 0, 8))
		night.mob.people[who].mood = night.Mob.Mood.SHOUT
		night.mob.people[who].wait = 1e9
		night.mob.people[who].target = 1
	await steps(20)
	night.mob.people.donato.mood = night.Mob.Mood.CALM
	await steps(10)
	await snap("42_cidade_armada")
	await stand(at(-51.3, 4.6), at(-51.2, 2.5, 1.35))
	await snap("50_celso_de_perto")
	for who: String in place:
		night.mob.remove(who)


func _shoot_double() -> void:
	var night := await _dark()
	await stand(at(-50, 8), at(-50, -6, 1.3))
	night.hunt.echo.clock += 1.0
	var brain: RefCounted = night.hunt.brain
	brain.at = Vector3(-49.2, 0, -1.5)
	brain.form = "hunter"
	brain.worn = 1
	brain.pose = {"pitch": 0.0, "lamp": true, "sign": -1}
	brain.show({"clip": &"walk", "seconds": 99.0, "hold": 99.0, "sure": true, "face": Vector3(0.6, 0, 1)})
	night.set_physics_process(false)
	night.mask = {"form": "hunter", "worn": 1, "pose": brain.pose}
	night.sync.view.at = brain.at
	night.sync.view.yaw = atan2(-0.5, -1.0)
	night.sync.view.shown = true
	night.sync.view.state = 2
	await steps(30)
	await snap("43_voce_mesmo")
	night.mask = {"form": "self", "worn": 0, "pose": {}}
	night.sync.view.clip = &"watch"
	night.sync.view.at = Vector3(-49.6, 0, 3.6)
	await steps(30)
	await snap("44_sem_rosto")
	brain.vanish()
	night.sync.view.shown = false
	night.set_physics_process(true)


func _inside_lair(night: Node3D, x: float, z: float, to: Vector3) -> void:
	var size: Vector3 = map.places[case.lair].size
	await stand(map.at(case.lair, x, 0.05, -size.z * 0.5 + z), to)


func _shoot_lair() -> void:
	var night := await _dark()
	night.state.open = true
	for who: String in ["vilma", "rosalia", "moraes"]:
		if not who in night.state.held:
			night.state.held.append(who)
	night._share()
	await _inside_lair(night, 0.9, 3.2, night.stage.to_world(night.stage.seats[1]) + Vector3.UP * 0.9)
	await snap("45_covil")


func _shoot_row() -> void:
	var night := await _dark()
	night.state.open = true
	night.state.print = 2
	night._load(1, "print", 1)
	night._load(1, "mag", 5)
	for who: String in ["vilma", "rosalia"]:
		if not who in night.state.held:
			night.state.held.append(who)
	night.state.met = true
	night.hunt._advance(3)
	await _inside_lair(night, 0.9, 3.0, night.seat_at(1))
	night.hunt.hunt_wait = 1e9
	night._try_row()
	night.row.state.size = 5
	night.row._deal()
	night._share()
	await steps(20)
	print("fila: ", night.state.row.seats)
	await snap("46_a_fila")
	night.state.row.hits = 1
	night.row._deal()
	night.row.frame(night.row.him(), 1)
	night._share()
	await steps(20)
	print("fila: ", night.state.row.seats)
	await snap("47_a_fila_com_o_seu_rosto")


func _shoot_end() -> void:
	var night := await _dark()
	launcher.study()
	night.state.held = ["otavio", "moraes"]
	night._win()
	for i in range(900):
		await physics_frame
		if launcher.run.campaign.phase == 3:
			break
	await steps(30)
	launcher.run._finish_scene()
	await steps(60)
	await stand(map.at("lanchonete", 2.0, -0.6, 13.5), map.people.evaristo.global_position + Vector3.UP * 1.0)
	await snap("48_amanhecer")
	await stand(map.at("farmacia", 3.6, -0.7, 10.0), map.at("farmacia", -0.4, 1.0, 7.0))
	await snap("49_na_porta")


## A volta depois de perder o caso: papel nas janelas, e Nico no cais.
func _shoot_again() -> void:
	launcher.run.campaign.state.fallen[launcher.Guest.PORTO] = ["otavio", "irene", "cidade"]
	case.morning.apply_losses()
	await steps(10)
	await stand(map.at("lanchonete", 1.0, -0.6, 10.5), map.at("lanchonete", 0.6, 1.5, 4.0))
	await snap("51_papel_na_janela")
	await stand(map.people.nico.global_position + Vector3(-2.2, 0.05, 0.6), map.people.nico.global_position + Vector3.UP * 1.3)
	await snap("52_nico_no_cais")


## À noite, alguém atrás do vidro, e ele de perto.
func _shoot_face() -> void:
	var night := await _dark()
	night.set_physics_process(false)
	night.mask = {"form": case.copy, "worn": 0, "pose": {}}
	night.sync.view.merge({"at": night.stage.inside("jonas", 3.9, 4.2), "yaw": map.turn("jonas") + PI, "shown": true, "state": 2, "clip": &"idle"}, true)
	await stand(map.at("jonas", 3.2, -0.7, 9.4), map.at("jonas", 3.9, 1.5, 5.0))
	await snap("53_na_janela")
	night.mask = {"form": "self", "worn": 0, "pose": {}}
	night.sync.view.merge({"at": Vector3(-49.7, 0, 4.9), "yaw": atan2(-0.1, -1.0) , "clip": &"watch"}, true)
	await stand(at(-50, 8), at(-49.7, 4.9, 1.45))
	await snap("54_de_perto")
	night.sync.view.shown = false
	night.set_physics_process(true)


func _shoot_detail() -> void:
	await stand(map.at("lanchonete", 3.9, -0.9, 9.2), map.at("lanchonete", 2.4, 1.3, 6.0))
	await snap("55_fachada")
	await stand(map.at("cinema", 3.0, -0.9, 21.0), map.at("cinema", 0.0, 3.0, 12.0))
	await snap("56_cinema")
	await stand(Vector3(map.global_position.x + 112, 4.0, map.global_position.z - 20.0), Vector3(map.global_position.x + 124, 2.0, map.global_position.z - 16.5))
	await snap("57_barcos")
	await stand(map.at("jonas", -3.4, 0.05, 3.9), map.at("jonas", 1.0, 1.2, -2.0))
	await snap("58_casa_de_jonas")
	await stand(at(-66, -46), at(-50, -58, 1.2))
	await snap("59_varal")
