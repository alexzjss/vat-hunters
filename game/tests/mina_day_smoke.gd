## O dia da Mina do Corvo pelo jogo de verdade: do chamado ao anoitecer, com cada ferramenta na
## mão, conversas, cenas montadas, mina, encosta e quadro.
##   godot4 --headless --path game --fixed-fps 60 --script res://tests/mina_day_smoke.gd
##   dupla: ... -- --host   e, em outro processo (sem --fixed-fps),   ... -- --join
extends SceneTree

const Launcher := preload("res://scripts/cases/mina/mine_launcher.gd")
const Case := preload("res://scripts/cases/mina/mine_case.gd")
const Map := preload("res://scripts/cases/mina/mine_map.gd")
const Tunnels := preload("res://scripts/cases/mina/mine_tunnels.gd")
const Texts := preload("res://scripts/cases/mina/mine_texts.gd")
const Campaign := preload("res://scripts/campaign/campaign.gd")

var launcher: Launcher
var case: Case
var map: Map
var world: Node3D
var me := 1
var failures := 0
var role := "solo"
## --seed=N repete um sorteio.
var dice := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	role = "host" if "--host" in args else ("join" if "--join" in args else "solo")
	_run.call_deferred()


func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() > 150000:
		print("MINA_DAY TEMPO ESGOTADO (%s)" % role)
		quit(2)
	return false


func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FALHA ") + what)
	if not ok:
		failures += 1


func steps(count: int) -> void:
	for i in range(count):
		await physics_frame


func until(test: Callable, frames := 600) -> bool:
	for i in range(frames):
		if test.call():
			return true
		await physics_frame
	return false


func stand(at: Vector3, look: Vector3) -> void:
	var hunter: Node3D = case.local_hunter
	hunter.global_position = at
	hunter.velocity = Vector3.ZERO
	var to := look - (at + Vector3.UP * 1.65)
	hunter.rotation.y = atan2(-to.x, -to.z)
	hunter.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	hunter.force_update_transform()
	await steps(3 if role == "solo" else 14)


## De perto, por qualquer lado de onde se veja; anda até lá, olha e aperta [E].
func examine(id: String, reach := 1.5) -> void:
	var at: Vector3 = case.inv.spot(id)
	for i in range(8):
		var from := at + Vector3(cos(i * PI / 4.0), 0, sin(i * PI / 4.0)) * reach
		from.y = _floor(from, at.y)
		await stand(from, at)
		if case.target().get("id", "") == id:
			break
	var now := case.target()
	if now.get("id", "") != id:
		check("mira em %s (achou %s)" % [id, now], false)
		return
	case._interact()
	var proof: String = case.inv.points[id].get("evidence", "")
	check("examinar " + id, await until(func() -> bool: return proof.is_empty() or case.inv.found.has(proof), 60))
	case.hud.close_document()
	await steps(2)


## O piso logo abaixo do ponto, seja casa, neve ou mina.
func _floor(from: Vector3, near: float) -> float:
	var space: PhysicsDirectSpaceState3D = case.get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(Vector3(from.x, near + 1.1, from.z), Vector3(from.x, near - 4.0, from.z), 1)
	var hit := space.intersect_ray(ray)
	return (hit.position.y if not hit.is_empty() else near) + 0.03


func hold(item: String) -> void:
	if case.item_in_hand() != item:
		case._select_kit(case.Backpack.info(item).slot)
	await steps(2)
	if case.item_in_hand() != item:
		check(item + " na mão", false)


func pack(items: Array) -> void:
	var trunk: Transform3D = case.trunk_transform()
	var at := trunk.origin + trunk.basis.z * 1.35
	at.y = world.World.height_at(at.x, at.z) + 0.05
	await stand(at, trunk.origin)
	for item: String in items:
		var place: Dictionary = case.Backpack.find_place(case.inv.bags[me], item)
		case.inv.request(&"put", {"item": item, "x": place.get("x", 0), "y": place.get("y", 0), "r": place.get("r", 0)})
		check("mochila: " + item, await until(func() -> bool: return case.inv.has_item(me, item), 60))


func measure(id: String, from: Vector3) -> void:
	await hold("thermometer")
	await stand(from, case.inv.spot(id))
	case._set_aiming(true)
	check("termômetro: " + id, await until(func() -> bool: return case.inv.found.has(id), 200))
	case._set_aiming(false)


func shoot(id: String, from: Vector3) -> void:
	# Entre dois usos de ferramenta há um intervalo mínimo.
	await steps(20)
	await hold("camera")
	await stand(from, case.inv.spot(id))
	case._set_aiming(true)
	case._use_tool("camera")
	var origin: Vector3 = case.inv.eye(me)
	check("câmera: %s (enquadra %s, livre %s, covil %s, filme %d)" % [id, case.inv.camera.framed(origin, case.inv.aim(me)), case._clear_line(origin, case.inv.spot(id)), case.lair, case.inv.film[me]],
		await until(func() -> bool: return case.inv.found.has(id), 90))
	case._set_aiming(false)
	await steps(20)


func tape(id: String, from: Vector3) -> void:
	await hold("recorder")
	await stand(from, from + Vector3(0, 1.65, -3))
	case.inv.request(&"use", {"item": "recorder", "mode": "record"})
	await steps(5)
	await until(func() -> bool: return case.inv.recorder.left <= 0.0, 1100)
	await steps(20)
	case.inv.request(&"use", {"item": "recorder", "mode": "play"})
	check("gravador: " + id, await until(func() -> bool: return case.inv.found.has(id), 90))
	await steps(20)


func carry(piece: String, back: Vector3) -> void:
	var inv = case.inv
	var at: Vector3 = inv.puzzle.pieces[piece].node.global_position
	for i in range(8):
		var from := at + Vector3(cos(i * PI / 4.0), 0, sin(i * PI / 4.0)) * 1.3
		from.y = _floor(from, at.y)
		await stand(from, at + Vector3.UP * inv.puzzle.pieces[piece].get("height", 0.45))
		if case.target().get("id", "") == piece:
			break
	if case.target().get("id", "") != piece:
		check("mira na peça %s (achou %s)" % [piece, case.target()], false)
	case.act("grab", piece)
	if not await until(func() -> bool: return inv.puzzle.held(me) == piece, 60):
		check("pegar " + piece, false)
		return
	# O encaixe é 1,25 m à frente de quem carrega.
	var home: Vector3 = inv.puzzle.pieces[piece].home
	var spot := home + back * 1.25
	spot.y = _floor(spot, home.y)
	await stand(spot, home + Vector3.UP * 0.4)
	case._carry_yaw = angle_difference(case.local_hunter.rotation.y, inv.puzzle.pieces[piece].yaw)
	case.act("place", piece)
	check("no lugar: " + piece, await until(func() -> bool: return inv.puzzle.at_home(piece), 60))


func talk(who: String, asks: Array, shows: Array = []) -> void:
	var person: Node3D = map.people[who]
	var ahead: Vector3 = person.global_position - person.global_basis.z * 1.7
	ahead.y = person.global_position.y + 0.05
	await stand(ahead, case.inv.talk.at(who))
	if case.target().get("id", "") != who:
		check("mira em %s (achou %s)" % [who, case.target()], false)
		return
	case._interact()
	if not await until(func() -> bool: return case._talking == who, 60):
		check("conversa com " + who, false)
		return
	for entry: Array in [[asks, "ask"], [shows, "show"], [asks, "ask"]]:
		for id: String in entry[0]:
			case.inv.request(&"talk", {"do": entry[1], "resident": who, "topic": id, "evidence": id})
			await steps(2)
	case.inv.request(&"talk", {"do": "end", "resident": who})
	await until(func() -> bool: return case._talking == "", 60)


func _run() -> void:
	launcher = Launcher.new()
	launcher.name = "Mina"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--seed="):
			dice = int(argument.get_slice("=", 1))
	root.add_child(launcher)
	check("o mundo abriu", await until(func() -> bool: return launcher.run != null, 6000))
	print("abriu em %.1f s" % (Time.get_ticks_msec() / 1000.0))
	if launcher.run == null:
		quit(1)
		return
	world = launcher.world
	map = world.guest_of(Launcher.Guest.MINE).mine
	print("a mina montou em %.1f s" % (map.built_in / 1000.0))
	me = root.multiplayer.get_unique_id()
	if role == "join":
		await _guest()
	else:
		await _host()
	print("MINA_DAY ", "OK" if failures == 0 else "FALHOU (%d)" % failures, " ", role)
	launcher.queue_free()
	await steps(10)
	quit(mini(failures, 1))


func _host() -> void:
	var run = launcher.run
	await steps(5)
	_two_ways()
	if role == "host":
		check("parceiro no mundo", await until(func() -> bool: return world.hunters.size() == 2 and run.campaign.peers.size() == 2, 3000))
		await steps(60)
	run.campaign.state.call_at = 0.0
	run.campaign.advance_road(5.0)
	await steps(3)
	check("chamado da Mina", run.campaign.state.call_case == Launcher.Guest.MINE)
	world.send_back(Launcher.Guest.MINE)
	await steps(2 if role == "solo" else 40)
	world.gather()
	await steps(20 if role == "solo" else 90)
	if dice > 0:
		run.campaign._rng.seed = dice
	check("o acampamento oferece começar", run.offered() == "enter_case")
	run.campaign.enter_case()
	await steps(3)
	run._finish_scene()
	await steps(10)
	case = world.case
	check("caso aberto de dia", case != null and case.bench != null)
	print("sorteio: covil %s, pinheiro %d, aliança %d" % [case.lair, case.pine_spot, case.ring_spot])
	if case == null:
		return
	check("Baltazar fechado, Davi aberto", case.inv.talk.moods.get("baltazar", 0) == 2 and case.inv.talk.moods.get("davi", 0) == 0)
	if role == "host":
		await steps(240)
		await _short()
	else:
		await _camp()
		await _woods()
		await _mine()
		await _slope()
		await _camp_again()
	await _finish()


## Nenhuma resposta depende de uma prova só, nem de um só lugar ou método.
func _two_ways() -> void:
	for key: String in Case.ANSWERS:
		var card: String = Case.ANSWERS[key] if key != "lair" else "lair"
		var ways := {}
		for id: String in Texts.CATALOG:
			if card in Texts.CATALOG[id].cards:
				ways[[Texts.CATALOG[id].place, Texts.CATALOG[id].tool]] = true
		check("dois caminhos para " + key, ways.size() >= 2)


func _camp() -> void:
	await pack(["camera", "recorder", "thermometer", "emf"])
	await examine("hooks", 1.8)
	await talk("davi", ["days", "others", "out", "table"])
	check("Davi contou a versão dele", case.inv.found.has("davi_days") and case.inv.found.has("davi_others"))
	await measure("davi_cold", map.at("refeitorio", -3.2, 0.03, 1.8))
	await carry("crate_peach", Vector3(0, 0, 1))
	await carry("crate_sardine", Vector3(0, 0, 1))
	await carry("crate_flour", Vector3(0, 0, 1))
	await examine("pantry", 1.6)
	await examine("pantry_sheet", 1.2)
	await talk("zulmira", ["bag"], ["pantry"])
	check("Zulmira contou da aliança", case.inv.found.has("zulmira_bag"))
	await hold("emf")
	await examine("ring", 1.1)
	await examine("knife", 1.2)
	await examine("sick_file", 1.2)
	await talk("inacio", ["patient", "weight"], ["sick_file"])
	check("Inácio falou do peso", case.inv.found.has("inacio_weight"))
	await examine("shift_book", 1.2)
	await examine("silver", 1.2)
	await examine("ore_hut", 1.6)
	await examine("broken_store", 1.6)
	await talk("beto", ["call", "pine"])


func _woods() -> void:
	var pine: Vector2 = Map.PINES[case.pine_spot]
	await shoot("claws", map.spot(pine.x + 1.0, pine.y - 5.0, 0.05))
	await tape("tape_pine", map.spot(pine.x + 2.0, pine.y - 3.0, 0.05))
	check("o corpo ainda está no alto", not case.inv.bodies.has("lauro"))
	await stand(map.spot(pine.x + 1.6, pine.y - 0.6, 0.05), map.spot(pine.x, pine.y, 1.3))
	check("a corda está ao alcance", case.target().get("do", "") == "lower")
	case._interact()
	check("corpo baixado", await until(func() -> bool: return case.inv.bodies.has("lauro"), 240))
	await steps(200)
	await stand(map.body_at() + Vector3(0.3, 0, 1.6) * Vector3(1, 0, 1) - Vector3(0, 1.7, 0), map.body_at())
	check("corpo ao alcance", case.target().get("do", "") == "body")
	case.act("body", "lauro")
	for part: String in ["ankle", "bite", "face"]:
		case.inv.request(&"exam", {"part": part})
		await steps(3)
	check("exame do corpo", case.inv.found.has("corpse"))
	case.bench.close()
	await examine("trail_end", 1.8)
	await examine("old_fire", 1.8)
	await examine("bear", 2.0)


func _mine() -> void:
	# A pé, da boca à fresta, sem nada que prenda.
	var t: Tunnels = map.tunnels
	await stand(map.spot(0, 33, 0.05), map.spot(0, 60, 0))
	var hunter: CharacterBody3D = case.local_hunter
	hunter.rotation.y = 0.0
	# Sem janela o mouse não é preso, e os comandos não valem: anda-se pela mesma física.
	var inside: bool = await until(func() -> bool:
		hunter.velocity = Vector3(0, hunter.velocity.y, -4.0)
		hunter.move_and_slide()
		return t.room_at(hunter.global_position) == "chamber", 1500)
	check("da boca à câmara andando (parou em %s, d %.1f)" % [t.room_at(hunter.global_position), t.global_position.z - hunter.global_position.z], inside)
	check("a galeria foi visitada", case.inv.visited.has("galeria"))
	await examine("crack", 1.6)
	await examine("bones", 1.5)
	await examine("shirt", 1.5)
	await examine("tomas_note", 1.1)
	await tape("tape_chamber", t.at(2.5, 64.0, 0.05))
	await carry("lot_helmet", Vector3(1, 0, 0))
	await carry("lot_canteen", Vector3(1, 0, 0))
	await carry("lot_gloves", Vector3(1, 0, 0))
	await examine("lots", 1.4)
	await examine("stick", 1.1)
	await stand(t.at(0, 67.6, 0.05), t.at(0, 69.8, 1.4))
	check("a pedra se pode bater", case.target().get("id", "") == "stone")
	for id: String in Tunnels.LAIRS:
		var at: Vector3 = t.pipes[id]
		await stand(Vector3(at.x, t.at(0, 0, 0.05).y, at.z + 1.5), at)
		check("cano ao alcance: " + id, case.target().get("id", "") == id)
		case._interact()
		await steps(400)
		check("responde só o do covil: " + id, case.inv.found.has("pipe") == (Tunnels.LAIRS.find(id) >= Tunnels.LAIRS.find(case.lair)))


func _slope() -> void:
	var c: Vector3 = map.vent(case.lair)
	var from := c + Vector3(0.4, 0, 2.6)
	from.y = _floor(from, c.y)
	await measure("warm_vent", from)
	await examine("cans", 1.3)
	from = c + Vector3(0.3, 0, 1.75)
	from.y = _floor(from, c.y)
	await shoot("vent_photo", from)
	await tape("tape_vent", from)


func _camp_again() -> void:
	await talk("davi", ["lots", "left"], ["stick", "pipe"])
	check("Davi confessou o medo", case.inv.found.has("davi_lots") and case.inv.found.has("davi_left"))
	await talk("baltazar", ["fifth", "silver"], ["shift_book", "silver"])
	check("Baltazar contou do quinto dia", case.inv.found.has("baltazar_fifth"))
	check("ele oferece a chave", "help" in case.inv.talk.topics("baltazar"))
	await talk("beto", ["pipe"], ["pipe"])
	check("Beto contou do cano", case.inv.found.has("beto_pipe"))


## Em dupla, só o que depende da rede.
func _short() -> void:
	await talk("davi", ["days"])
	check("o parceiro acha a fogueira", await until(func() -> bool: return case.inv.found.has("old_fire"), 1500))
	await carry("lot_helmet", Vector3(1, 0, 0))
	check("o parceiro baixa o corpo", await until(func() -> bool: return case.inv.bodies.has("lauro"), 1500))


func _guest() -> void:
	check("caso aberto no parceiro", await until(func() -> bool: return world.case != null and world.case.bench != null, 6000))
	case = world.case
	if case == null:
		return
	await steps(120)
	check("mesmo sorteio", not case.lair.is_empty())
	check("fala do Davi chegou", await until(func() -> bool: return case.inv.found.has("davi_days"), 1500))
	await examine("old_fire", 1.8)
	check("peça do anfitrião no lugar", await until(func() -> bool: return case.inv.puzzle.at_home("lot_helmet"), 1500))
	var pine: Vector2 = Map.PINES[case.pine_spot]
	await stand(map.spot(pine.x + 1.6, pine.y - 0.6, 0.05), map.spot(pine.x, pine.y, 1.3))
	case._interact()
	check("corpo baixado", await until(func() -> bool: return case.inv.bodies.has("lauro"), 400))
	check("anoiteceu nos dois", await until(func() -> bool: return launcher.run.campaign.phase == Campaign.Phase.NIGHT, 3000))
	await steps(60)


func _finish() -> void:
	await pack([])
	var answers := Case.ANSWERS.duplicate()
	answers.lair = case.lair
	if role == "host":
		# O quadro só aceita respostas que alguma prova achada oferece.
		answers = {"weakness": answers.weakness}
	for key: String in answers:
		case.answer(key, answers[key])
		await steps(3)
	for key: String in answers:
		check("quadro: " + key, await until(func() -> bool: return case.inv.conclusion(key) == answers[key], 60))
	if role == "solo":
		print("provas achadas: %d de %d" % [case.inv.found.size(), Texts.CATALOG.size()])
	launcher.run.campaign.end_day()
	await steps(5)
	check("anoiteceu", launcher.run.campaign.phase == Campaign.Phase.NIGHT)
	check("a pedra se abriu", not map.tunnels.stone.visible)
	await steps(90)
