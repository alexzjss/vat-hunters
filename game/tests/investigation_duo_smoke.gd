extends SceneTree

## O mini caso pelo jogo de verdade. Sozinho, sem argumentos; em dupla por ENet,
## um processo com -- --host e outro com -- --join. Os dois dividem o trabalho e
## precisam terminar com o mesmo quadro.

const Launcher := preload("res://scenes/training_case.tscn")
const Case := preload("res://scripts/investigation/training_case.gd")

var launcher: Node
var case: Case
var role := "solo"
var me := 1


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	role = "host" if "--host" in args else ("join" if "--join" in args else "solo")
	create_timer(100.0).timeout.connect(func() -> void: fail("tempo limite"))
	_run.call_deferred()


func fail(what: String) -> void:
	printerr("INVESTIGATION DUO FAIL (%s): %s" % [role, what])
	quit(1)


func until(condition: Callable, what: String) -> bool:
	for i in range(1500):
		if condition.call():
			return true
		await physics_frame
	fail(what)
	return false


func stand(at: Vector3, look: Vector3) -> void:
	var hunter: Node3D = case.local_hunter
	hunter.position = at
	hunter.velocity = Vector3.ZERO
	var to := look - (at + Vector3.UP * 1.65)
	hunter.rotation.y = atan2(-to.x, -to.z)
	hunter.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	hunter.force_update_transform()
	# A posição chega ao anfitrião pelas poses de 20 Hz.
	for i in range(20):
		await physics_frame


func _run() -> void:
	launcher = Launcher.instantiate()
	root.add_child(launcher)
	if not await until(func() -> bool: return launcher.pilot != null, "o caso não abriu"):
		return
	case = launcher.pilot
	me = case.multiplayer.get_unique_id()
	for i in range(30):
		await physics_frame
	if not _two_ways():
		return
	if role != "join":
		if not await _house():
			return
	if role != "host":
		if not await _shed():
			return
	if not await _together():
		return
	print("INVESTIGATION DUO PASS (%s): %d provas" % [role, case.inv.found.size()])
	# O convidado ainda precisa receber o fim antes de a conexão cair.
	for i in range(60):
		await physics_frame
	quit()


## Nenhuma resposta pode depender de uma prova só, nem de ferramenta que chega
## em outro caso.
func _two_ways() -> bool:
	for key: String in Case.ANSWERS:
		var ways := {}
		var first_day := false
		for id: String in case.inv.catalog:
			var entry: Dictionary = case.inv.catalog[id]
			if Case.ANSWERS[key] in entry.get("cards", []):
				ways[[entry.place, entry.tool]] = true
				first_day = first_day or not entry.tool in ["uv", "samples", "vigil"]
		if ways.size() < 2 or not first_day:
			fail("a pergunta %s tem um caminho só" % key)
			return false
	return true


func take(item: String, x: int, y: int) -> bool:
	case.inv.request(&"put", {"item": item, "x": x, "y": y, "r": 0})
	return await until(func() -> bool: return case.inv.bags[me].has(item), "não pegou " + item)


## Anfitrião ou solo: carro, papéis, frio, EMF, cena e conversa.
func _house() -> bool:
	var inv = case.inv
	await stand(Vector3(-2.6, 0.05, 11.9), Vector3(-3, 1.0, 14.05))
	if case.target().get("do", "") != "trunk":
		fail("o porta-malas não responde ao [E]: %s" % case.target())
		return false
	case._interact()
	if case.bench.mode != "trunk":
		fail("a vista do porta-malas não abriu")
		return false
	case.bench.grab("emf")
	case.bench.put_at({"x": 0, "y": 0, "r": 0})
	if not await until(func() -> bool: return inv.bags[me].has("emf"), "EMF"):
		return false
	case.bench.close()
	if not await take("thermometer", 3, 0):
		return false
	await stand(Vector3(-4.9, 0.05, -0.5), inv.points.new_string.at)
	case._interact()
	if not await until(func() -> bool: return inv.found.has("new_string") and case.hud.reader.visible, "bilhete"):
		return false
	case.hud.close_document()
	await stand(Vector3(2.5, 0.05, -6.0), inv.points.ticket.at)
	case._interact()
	if not await until(func() -> bool: return inv.found.has("ticket"), "passagem"):
		return false
	case.hud.close_document()
	case._select_kit(19)
	await stand(Vector3(3.2, 0.05, -4.4), inv.points.cold_wall.at)
	case._set_aiming(true)
	if not await until(func() -> bool: return inv.found.has("cold_wall"), "termômetro"):
		return false
	case._select_kit(1)
	await stand(Vector3(3.4, 0.05, -2.6), inv.points.guitar_emf.at)
	if case.emf_level < 4:
		fail("EMF fraco ao lado do violão: %d" % case.emf_level)
		return false
	await stand(Vector3(-0.6, 0.05, -3.8), case.map.chair.position + Vector3.UP * 0.45)
	case.act("grab", "chair")
	if not await until(func() -> bool: return inv.puzzle.held(me) == "chair", "cadeira na mão"):
		return false
	await stand(Vector3(-2.2, 0.05, -6.1), Vector3(-2.2, 1.0, -7.8))
	case.act("place", "chair")
	if not await until(func() -> bool: return inv.puzzle.is_solved("living"), "cadeira no lugar"):
		return false
	await stand(Vector3(-4.6, 0.05, 4.4), Vector3(-4.6, 1.45, 2.6))
	case._interact()
	if not await until(func() -> bool: return case._talking == "alzira", "conversa"):
		return false
	inv.request(&"talk", {"do": "show", "resident": "alzira", "evidence": "ticket"})
	inv.request(&"talk", {"do": "ask", "resident": "alzira", "topic": "tuesday"})
	inv.request(&"talk", {"do": "end", "resident": "alzira"})
	return await until(func() -> bool: return inv.found.has("alzira_night") and case._talking == "", "segredo da moradora")


## Convidado ou solo: ultravioleta, foto, fita, amostra e corpo.
func _shed() -> bool:
	var inv = case.inv
	await stand(Vector3(-3.6, 0.05, 11.9), Vector3(-3, 1.0, 14.05))
	if role == "solo":
		inv.request(&"stow", {"item": "emf"})
		inv.request(&"stow", {"item": "thermometer"})
	for step: Array in [["uv", 3, 0], ["samples", 0, 0], ["camera", 0, 1], ["recorder", 2, 1]]:
		if not await take(step[0], step[1], step[2]):
			return false
	await stand(Vector3(12.9, 0.05, -5.2), inv.points.light_shed.at)
	if case.target().get("do", "") == "switch":
		case._interact()
	if not await until(func() -> bool: return not inv.lit.light_shed, "apagar a luz"):
		return false
	case._select_kit(7)
	case._use_tool("uv")
	await stand(Vector3(17.6, 0.05, -7.2), inv.spot("hand"))
	if not await until(func() -> bool: return case.target().get("id", "") == "hand", "mão sob o ultravioleta"):
		return false
	case._interact()
	if not await until(func() -> bool: return inv.found.has("hand"), "marca"):
		return false
	case._select_kit(17)
	await stand(Vector3(15.6, 0.05, -6.0), Vector3(17.2, 1.3, -11.2))
	case._set_aiming(true)
	case._use_tool("camera")
	if not await until(func() -> bool: return inv.found.has("figure") and inv.film[me] == 7, "foto do vulto"):
		return false
	case._select_kit(10)
	await stand(Vector3(16.6, 0.05, -8.6), Vector3(17, 1.0, -10))
	case._use_tool("recorder")
	if not await until(func() -> bool: return inv.recorder.left > 0.0, "gravador ligado"):
		return false
	if not await until(func() -> bool: return not inv.recorder.tape.is_empty(), "fita pronta"):
		return false
	case._send_action(case.ACT_RELOAD)
	if not await until(func() -> bool: return inv.found.has("tape"), "voz na fita"):
		return false
	case._select_kit(20)
	await stand(Vector3(16.0, 0.05, -6.6), inv.points.residue.at)
	case.act("collect", "")
	if not await until(func() -> bool: return inv.samples.holding.has(me), "colher"):
		return false
	for i in range(30):
		await physics_frame
	inv.request(&"use", {"item": "samples", "mode": "salt"})
	if not await until(func() -> bool: return inv.found.has("residue"), "amostra"):
		return false
	await stand(Vector3(17.4, 0.05, -9.4), Vector3(18.6, 0.3, -10.4))
	case.act("body", "nivaldo")
	for i in range(3):
		case.bench.step_part(1)
	case.bench.close()
	return await until(func() -> bool: return inv.found.has("neck") and inv.found.has("pocket"), "corpo")


## Os dois no carro: cada um responde metade e entrega um item.
func _together() -> bool:
	var inv = case.inv
	if not await until(func() -> bool: return inv.found.has("alzira_night") and inv.found.has("pocket"), "provas do parceiro"):
		return false
	await stand(Vector3(-2.6 if role != "join" else -3.6, 0.05, 11.9), Vector3(-3, 1.6, 14.4))
	if role != "join":
		case.answer("who", "tadeu", "new_string")
		case.answer("how", "string", "neck")
	if role != "host":
		case.answer("creature", "ghost", "figure")
		case.answer("weakness", "salt", "residue")
	if not await until(func() -> bool: return inv.board.answers.size() == 4 and inv.board.strings.size() == 4, "quadro igual nos dois"):
		return false
	if inv.conclusion("who") != "tadeu" or inv.conclusion("weakness") != "salt" or inv.conclusion("why") != "":
		fail("conclusões erradas: %s" % inv.board.answers)
		return false
	if role == "host":
		inv.request(&"give", {"item": "thermometer"})
		if not await until(func() -> bool: return inv.bags[case.peer_ids[1]].has("thermometer") or not inv.bags[me].has("thermometer"), "entregar"):
			return false
	elif role == "join":
		if not await until(func() -> bool: return not inv.bags[1].has("thermometer"), "receber"):
			return false
	if role != "join":
		case.set_night(true)
	return await until(func() -> bool: return inv.night and inv.creature_at.is_finite(), "noite nos dois")
