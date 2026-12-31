## O dia da Fazenda pelo jogo de verdade: do chamado ao anoitecer, em São Brás e na
## fazenda, com cada ferramenta na mão, conversas, cena montada e quadro.
##   godot4 --headless --path game --fixed-fps 60 --script res://tests/fazenda_day_smoke.gd
##   dupla: ... -- --host   e, em outro processo (sem --fixed-fps),   ... -- --join
extends SceneTree

const FARM := "case_01_peao_sem_nome"
const Launcher := preload("res://scripts/cases/fazenda/farm_launcher.gd")
const Case := preload("res://scripts/cases/fazenda/farm_case.gd")
const Map := preload("res://scripts/cases/fazenda/farm_map.gd")
const Texts := preload("res://scripts/cases/fazenda/farm_texts.gd")
const Campaign := preload("res://scripts/campaign/campaign.gd")

var launcher: Launcher
var case: Case
var world: Node3D
var me := 1
var failures := 0
var role := "solo"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	role = "host" if "--host" in args else ("join" if "--join" in args else "solo")
	_run.call_deferred()


func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() > 150000:
		print("FAZENDA_DAY TEMPO ESGOTADO (%s)" % role)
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


func farm(x: float, z: float, up := false, inside := true) -> Vector3:
	return case.map.at(x, z, 0.03, (Map.UPPER if up else Map.FLOOR) if inside else NAN)


## Anda até lá, olha e aperta [E].
func examine(id: String, from: Vector3) -> void:
	await stand(from, case.inv.spot(id))
	var now := case.target()
	if now.get("id", "") != id:
		check("mira em %s (achou %s)" % [id, now], false)
		return
	case._interact()
	await until(func() -> bool: return not case.inv.points[id].has("evidence") or case.inv.found.has(case.inv.points[id].evidence), 60)
	case.hud.close_document()
	await steps(2)


func hold(what: String, item: String) -> void:
	if case.item_in_hand() != item:
		case._select_kit(case.Backpack.info(item).slot)
	await steps(2)
	check(what, case.item_in_hand() == item)


func pack(items: Array) -> void:
	var trunk: Transform3D = case.trunk_transform()
	await stand(trunk.origin * Vector3(1, 0, 1) + Vector3(0, case.local_hunter.global_position.y, 0) + trunk.basis.z * 1.35, trunk.origin)
	for i in range(items.size()):
		var item: String = items[i]
		var place: Dictionary = case.Backpack.find_place(case.inv.bags[me], item)
		case.inv.request(&"put", {"item": item, "x": place.get("x", 0), "y": place.get("y", 0), "r": place.get("r", 0)})
		await until(func() -> bool: return case.inv.has_item(me, item), 60)
		check("mochila: " + item, case.inv.has_item(me, item))


func measure(id: String, evidence: String, from: Vector3) -> void:
	await hold("termômetro na mão", "thermometer")
	await stand(from, case.inv.spot(id))
	case._set_aiming(true)
	check("termômetro: " + evidence, await until(func() -> bool: return case.inv.found.has(evidence), 200))
	case._set_aiming(false)


func shoot(evidence: String, from: Vector3, look: Vector3) -> void:
	await hold("câmera na mão", "camera")
	await stand(from, look)
	case._set_aiming(true)
	case._use_tool("camera")
	check("câmera: " + evidence, await until(func() -> bool: return case.inv.found.has(evidence), 90))
	case._set_aiming(false)
	await steps(20)


func tape(evidence: String, from: Vector3) -> void:
	await hold("gravador na mão", "recorder")
	await stand(from, from + Vector3(0, 1.65, -3))
	case.inv.request(&"use", {"item": "recorder", "mode": "record"})
	await steps(5)
	await until(func() -> bool: return case.inv.recorder.left <= 0.0, 1100)
	await steps(20)
	case.inv.request(&"use", {"item": "recorder", "mode": "play"})
	check("gravador: " + evidence, await until(func() -> bool: return case.inv.found.has(evidence), 90))
	await steps(20)


func carry(piece: String, from: Vector3) -> void:
	var inv = case.inv
	await stand(from, inv.puzzle.pieces[piece].node.global_position + Vector3.UP * inv.puzzle.pieces[piece].get("height", 0.45))
	case.act("grab", piece)
	if not await until(func() -> bool: return inv.puzzle.held(me) == piece, 60):
		check("pegar " + piece, false)
		return
	# O encaixe é 1,25 m à frente de quem carrega.
	var home: Vector3 = inv.puzzle.pieces[piece].home
	var back := Vector3(0, 0, 1.25)
	for turn: float in [PI, PI * 0.5, 0.0, -PI * 0.5]:
		var spot := home + back.rotated(Vector3.UP, turn)
		if case.map.room_at(spot) == case.map.room_at(home + Vector3.UP * 0.1):
			back = back.rotated(Vector3.UP, turn)
			break
	await stand(Vector3(home.x + back.x, case.map.global_position.y + Map.FLOOR + 0.03, home.z + back.z), home + Vector3.UP * 0.4)
	case._carry_yaw = angle_difference(case.local_hunter.rotation.y, inv.puzzle.pieces[piece].yaw)
	case.act("place", piece)
	check("no lugar: " + piece, await until(func() -> bool: return inv.puzzle.at_home(piece), 60))


func talk(who: String, asks: Array, shows: Array = []) -> void:
	var person: Node3D = case.village.people[who]
	var home: Array = case.Village.HOMES[who]
	var ahead: Vector3 = person.global_position - person.global_basis.z * 1.7
	ahead.y = case.village.at(home[0], 0, 0.03, 0).y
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


func answer(key: String, card: String) -> void:
	case.answer(key, card)
	await steps(3)


func _run() -> void:
	launcher = Launcher.new()
	launcher.name = "Fazenda"
	root.add_child(launcher)
	check("o mundo abriu", await until(func() -> bool: return launcher.run != null, 6000))
	if launcher.run == null:
		quit(1)
		return
	world = launcher.world
	me = root.multiplayer.get_unique_id()
	if role == "join":
		await _guest()
	else:
		await _host()
	print("FAZENDA_DAY ", "OK" if failures == 0 else "FALHOU (%d)" % failures, " ", role)
	launcher.queue_free()
	await steps(10)
	quit(mini(failures, 1))


func _host() -> void:
	var run = launcher.run
	await steps(5)
	_two_ways()
	check("na estrada, sem caso aberto", world.case == null and run.campaign.phase == Campaign.Phase.ROAD)
	if role == "host":
		check("parceiro no mundo", await until(func() -> bool: return world.hunters.size() == 2 and run.campaign.peers.size() == 2, 3000))
		await steps(60)
	run.campaign.state.call_at = 0.0
	run.campaign.advance_road(5.0)
	await steps(3)
	check("chamado da Fazenda", run.campaign.state.call_case == FARM)
	# Começa pela vila, a primeira das duas áreas no caminho.
	var line: Array = world.World.layout.lanes[1].path
	world.car.place(Transform3D(Basis.looking_at(Vector3(0, 0, 1)), world.Locations.ground(line[0][0] - 1.0, line[0][1] + 8.0) + Vector3(0, 0.2, 0)))
	# O convidado só se junta onde vê o carro.
	await steps(2 if role == "solo" else 40)
	world.gather()
	await steps(20 if role == "solo" else 90)
	check("a vila oferece começar", run.offered() == "enter_case")
	run.campaign.enter_case()
	await steps(3)
	run._finish_scene()
	await steps(10)
	case = world.case
	check("caso aberto de dia", case != null and case.bench != null)
	if case == null:
		return
	check("Olívia fechada, Cida aberta", case.inv.talk.moods.get("olivia", 0) == 2 and case.inv.talk.moods.get("cida", 0) == 0)
	if role == "host":
		await steps(240)
	if role == "host":
		await _short()
	else:
		await _village()
		await _farm()
		await _village_again()
	await _finish()


## Em dupla, só o que depende da rede: conversa, prova do outro, cena e quadro.
func _short() -> void:
	await talk("cida", ["owner", "night"])
	check("o parceiro acha o sal", await until(func() -> bool: return case.inv.found.has("salt_sack"), 1500))
	world.send_back(FARM)
	await steps(90)
	await pack(["emf"])
	await carry("stool", farm(-3.0, 4.6))
	await examine("stool", farm(4.9, -0.4))
	await examine("scratches", farm(8.4, 0.2))
	case.act("door", "dining_hall")
	await steps(30)


## Nenhuma resposta depende de uma prova só, nem de um lugar só, salvo o covil.
func _two_ways() -> void:
	for key: String in Case.ANSWERS:
		var card: String = Case.ANSWERS[key] if key != "lair" else "lair"
		var ways := {}
		for id: String in Texts.CATALOG:
			if card in Texts.CATALOG[id].cards:
				ways[[Texts.CATALOG[id].place, Texts.CATALOG[id].tool]] = true
		if ways.size() < 2:
			check("dois caminhos para " + key, false)


func _village() -> void:
	var v = case.village
	await talk("cida", ["buyer", "owner", "night", "tale", "family"])
	check("Cida contou a versão oficial", case.inv.found.has("cida_road") and case.inv.found.has("cida_hour"))
	await examine("postcard", v.at("venda", 3.3, 0.03, -2.2))
	await examine("sale_ad", v.at("venda", 3.9, 0.03, -2.2))
	await stand(v.at("capela", 0, 0.03, -1.2), v.at("capela", 0, 1.15, -2.6))
	check("corpo ao alcance", case.target().get("do", "") == "body")
	case.act("body", "buyer")
	for part: String in ["lashes", "palm", "nails"]:
		case.inv.request(&"exam", {"part": part})
		await steps(3)
	check("exame do comprador", case.inv.found.has("lashes") and case.inv.found.has("palm") and case.inv.found.has("nails"))
	case.bench.close()
	await talk("simao", ["body", "burial", "peon"], ["palm"])
	await talk("caio", ["fingers", "drove"], ["palm"])
	check("Caio contou da carona", case.inv.found.has("caio_buyer"))
	await talk("teresa", ["sale", "father"])
	await talk("olivia", ["husband", "daughter"])
	await examine("salt_sack", v.at("norberto", 2.2, 0.03, 0.9))
	await talk("norberto", ["farm", "boss", "buyer", "salt"], ["salt_sack"])
	check("Norberto contou do sal", case.inv.found.has("norberto_salt"))
	check("ele oferece ajuda", "help" in case.inv.talk.topics("norberto"))


func _farm() -> void:
	var m = case.map
	world.send_back(FARM)
	await steps(40)
	await examine("cross", case.inv.points.cross.at + Vector3(1.2, -0.55, 0.6))
	await stand(m.at(18, 14, 0.1), m.at(20, 14, 1.5))
	await pack(["emf", "camera", "thermometer"])
	await examine("car_ice", m.buyer_car.to_global(Vector3(2.1, 0.1, 0.3)))
	await examine("trail", m.at(Map.FLIGHT[5].x + 1.6, Map.FLIGHT[5].y - 0.8, 0.1))
	await hold("EMF na mão", "emf")
	await stand(m.key.global_position + Vector3(1.0, 0.05, 0.9), m.key.global_position)
	await steps(5)
	check("EMF forte na chave (%d)" % case.emf_level, case.emf_level >= 4)
	await examine("key", m.key.global_position + Vector3(0.9, 0.05, 0.7))
	check("chave na mochila", case.inv.has_item(me, "key"))
	await examine("agenda", m.suitcase.global_position + Vector3(0.8, 0.1, 0.9))
	await examine("punish", m.at(Map.LODGE.x + 4.4, Map.LODGE.z + 1.3, m.lodge_floor() + 0.03, 0.0))
	# Fachada e varanda.
	await shoot("silhouettes", m.at(23.0, -0.4, 0.1), m.at(7, -0.4, 1.4, Map.FLOOR))
	var z: float = Map.GRAVES[case.grave_spot]
	await shoot("porch_photo", farm(8.7, z + 1.0), case.inv.points.porch_photo.at)
	await hold("EMF na mão", "emf")
	await stand(farm(8.6, z + 0.4), farm(8.6, z))
	check("EMF na varanda", await until(func() -> bool: return case.inv.found.has("porch_emf"), 200))
	await measure("heat_porch_%d" % case.grave_spot, "porch_cold", farm(9.4, z + 1.6))
	await examine("scratches", farm(8.4, 0.2))
	await examine("new_boards", farm(9.3, z + 0.9))
	var window: Array = Map.WINDOWS[case.lair]
	await stand(m.at(window[0] + window[2] * 8.0, window[1], 0.1), case.inv.points.lair_frost.at)
	if case.target().get("id", "") == "lair_frost":
		case._interact()
	check("geada na vidraça vista do terreiro", await until(func() -> bool: return case.inv.found.has("lair_frost"), 60))
	await stand(farm(8.2, 0), m.doors.front.at + Vector3.UP)
	case.act("door", "front")
	await steps(5)
	check("porta da frente trancada de dia", not m.doors.front.open)
	# Dentro.
	await examine("horseshoe", farm(-5.4, 5.2))
	await examine("swept", farm(5.4, 0.8))
	await carry("chair_1", farm(-3.0, 5.4))
	await carry("chair_2", farm(-5.4, 4.6))
	await carry("mug", farm(-5.6, 6.4))
	check("a cozinha se montou", case.inv.puzzle.is_solved("kitchen"))
	await examine("kitchen", farm(-4.2, 5.0))
	await carry("stool", farm(-3.0, 4.6))
	await examine("stool", farm(4.9, -0.4))
	await measure("armchair", "armchair", farm(3.0, -3.0))
	for id: String in case.lair_doors():
		if not case.inv.found.has("lair_door"):
			var d: Array = Map.DOORS[id]
			var from := farm(d[0], -0.2 if d[1] < 0 else 0.0, d[4])
			await measure("heat_" + id, "lair_door", from)
	await examine("clock", farm(5.2, -6.0))
	check("o que é neutro não vira prova", not case.inv.found.has("clock"))
	await _climb()
	await pack_swap()
	await tape("tape_door", farm(8.6, 0.9))
	await tape("tape_kitchen", farm(-3.8, 4.4))
	await tape("tape_hall", farm(3.4, 0.4))
	await tape("tape_fire", farm(2.0, -3.4))
	var mid: Vector3 = m.middle(case.lair, 0.03)
	await tape("tape_lair", mid + Vector3(0.4, 0, 0.2))
	# Cemitério e celeiro: de dia só até onde o gelo deixa.
	await pack_back()
	await hold("EMF na mão", "emf")
	var g: Vector3 = m.global_position + m.grave_at()
	await stand(g + Vector3(1.3, 0.1, 0.3), g + Vector3.UP * 0.6)
	check("EMF mudo na lápide", await until(func() -> bool: return case.inv.found.has("grave"), 200))
	case.act("door", "barn")
	check("celeiro preso no gelo", not m.doors.barn.open)


## Sem janela o mouse não prende e ninguém anda: a escada só se prova com imagem.
func _climb() -> void:
	if DisplayServer.get_name() == "headless":
		return
	await stand(farm(-1.7, 0.82), farm(-5, 0.82, true))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await steps(5)
	Input.action_press("move_forward")
	var climbed := await until(func() -> bool: return case.local_hunter.global_position.y > case.map.global_position.y + Map.UPPER - 0.15, 240)
	Input.action_release("move_forward")
	check("sobe a escada a pé", climbed)


func pack_swap() -> void:
	var trunk: Vector3 = case.trunk_transform().origin
	await stand(Vector3(trunk.x, case.map.at(18, 12, 0.1).y, trunk.z) + case.trunk_transform().basis.z * 1.35, trunk)
	for item: String in ["emf", "camera"]:
		case.inv.request(&"stow", {"item": item})
		await steps(3)
	await pack(["recorder"])


func pack_back() -> void:
	var trunk: Vector3 = case.trunk_transform().origin
	await stand(Vector3(trunk.x, case.map.at(18, 12, 0.1).y, trunk.z) + case.trunk_transform().basis.z * 1.35, trunk)
	case.inv.request(&"stow", {"item": "recorder"})
	await steps(3)
	await pack(["emf", "camera"])


func _village_again() -> void:
	await talk("cida", ["code", "there"], ["kitchen", "tape_door"])
	await talk("caio", ["hook", "night"], ["punish"])
	await talk("teresa", ["night", "sale", "father"], ["stool", "tape_kitchen"])
	await shoot("scar", case.village.people.teresa.global_position - case.village.people.teresa.global_basis.z * 1.6 + Vector3(0, 0.03, 0),
		case.inv.spot("scar"))
	await talk("olivia", ["confess", "hook", "husband", "daughter"], ["stool"])
	await talk("norberto", ["boards"], ["porch_photo"])
	await talk("simao", ["stones", "cross"], ["grave"])
	var missing: Array = case.inv.catalog.keys().filter(func(id: String) -> bool: return not case.inv.found.has(id) and not id.begins_with("help_") and not case.inv.catalog[id].get("optional", false))
	check("todas as provas do dia se acham (faltam %s)" % [missing], missing.is_empty())
	check("a tarde caiu com as provas (%.1f h)" % launcher.run.campaign.day_hour(), launcher.run.campaign.day_hour() > 17.0)


func _finish() -> void:
	var trunk: Vector3 = case.trunk_transform().origin
	await stand(Vector3(trunk.x, case.map.at(18, 12, 0.1).y, trunk.z) + case.trunk_transform().basis.z * 1.35, trunk + Vector3.UP * 0.6)
	for key: String in (Case.ANSWERS if role == "solo" else ["who", "how"]):
		await answer(key, Case.ANSWERS[key] if key != "lair" else case.lair)
	var given: Dictionary = launcher.run.link.conclusions()
	check("o quadro guarda as respostas %s" % [given], given.who == "teresa" and given.how == "locked_out" and (role != "solo" or not given.values().has("")))
	if role == "host":
		check("o parceiro sai e a investigação segue", await until(func() -> bool: return world.hunters.size() == 1, 1500))
		await steps(20)
		case = world.case
		check("nada se perdeu", case.inv.found.has("salt_sack") and case.inv.conclusion("who") == "teresa")
	# Encerrar o dia, no carro, na fazenda.
	world.gather()
	await steps(5)
	world.ask("sit", 0)
	await steps(10)
	check("sentado, a investigação larga o teclado", case.target().is_empty() and not case.wants_key())
	if role == "solo":
		check("o dia pode acabar", launcher.run.offered() == "end_day")


func _guest() -> void:
	check("vê o dia", await until(func() -> bool: return world.case != null and world.case.bench != null, 9000))
	case = world.case
	if case == null:
		return
	check("mesmo sorteio", case.lair in Map.LAIRS and not case.family.is_empty())
	check("recebe as provas do anfitrião", await until(func() -> bool: return case.inv.found.has("cida_road"), 9000))
	# O convidado também acha: pega o gravador e lê uma prova que o anfitrião não leu ainda.
	await steps(30)
	await stand(case.village.at("norberto", 2.2, 0.03, 0.9), case.inv.spot("salt_sack"))
	case._interact()
	check("prova achada pelo convidado", await until(func() -> bool: return case.inv.found.has("salt_sack"), 600))
	check("vê o banquinho no lugar", await until(func() -> bool: return case.inv.puzzle.at_home("stool"), 3000))
	check("vê o quadro", await until(func() -> bool: return case.inv.board.answers.size() >= 2, 3000))
