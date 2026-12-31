extends SceneTree
## Grifo e ficha compartilhados em dois processos: anfitrião com `-- --host`, convidado sem.

const MainScene := preload("res://scenes/main.tscn")
const Pilot := preload("res://scripts/pilot_case.gd")
const Solver := preload("res://tests/sheet_solver.gd")
const MarkedText := preload("res://scripts/ui/marked_text.gd")

var hosting := false


func _initialize() -> void:
	hosting = "--host" in OS.get_cmdline_user_args()
	create_timer(60.0).timeout.connect(func() -> void: _fail("O teste de grifo excedeu o tempo limite."))
	_run.call_deferred()


func _run() -> void:
	var game := MainScene.instantiate()
	game.campaign_mode = false
	root.add_child(game)
	if hosting:
		game.network.host_lan()
	else:
		game.network.join_lan("127.0.0.1")
	if hosting:
		# No rádio o anfitrião escolhe no mapa e dá a partida.
		while game.partner == 0:
			await process_frame
		game._start_hunt()
	while game.pilot == null:
		await process_frame
	var pilot := game.pilot as Pilot
	await physics_frame
	pilot._end_intro()
	pilot.moments_enabled = false
	if hosting:
		await _host(pilot)
	else:
		await _guest(pilot)


func _host(pilot: Pilot) -> void:
	var guest := pilot.peer_ids[1]
	# Nada se grifa num documento que ninguém achou.
	pilot._apply_mark(guest, 0, 0, true)
	if not pilot.marks.is_empty():
		_fail("Um documento não achado não pode ser grifado.")
		return
	pilot._collect_proof(1, 0)
	pilot._send_state()
	for bad: Array in [[-1, 0], [99, 0], [0, -1], [0, 999], [1, 0]]:
		pilot._apply_mark(guest, bad[0], bad[1], true)
	if not pilot.marks.is_empty():
		_fail("Pedidos de grifo inválidos devem ser recusados.")
		return
	while pilot.marks.get(0, []) != [1, 2]:
		await process_frame
	if not pilot.journal.text.is_empty():
		pilot._update_hud()
	if not pilot.sheet_options().has("de 1978"):
		_fail("O trecho grifado pelo convidado não virou opção no anfitrião.")
		return
	while pilot.marks.get(0, []) != [2]:
		await process_frame
	pilot._collect_proof(1, 1)
	pilot._collect_proof(1, 2)
	pilot._send_state()
	while not pilot.stage_done(1):
		await process_frame
	if not pilot.vale.gate_open[0] or pilot.vale.gate_open[1] or pilot.answers.get("sinal", "") != "sempre-viva":
		_fail("A ficha conferida pelo convidado deve abrir só a primeira porteira.")
		return
	print("MARKS HOST PASS")
	await create_timer(1.0).timeout
	quit(0)


func _guest(pilot: Pilot) -> void:
	while not pilot.targets_checked[0]:
		await process_frame
	pilot._open_from_journal(0)
	if not pilot.hud.reader.visible or pilot.hud.reader_document != 0:
		_fail("O convidado deve reabrir pelo dossiê o documento do parceiro.")
		return
	pilot.hud.mark_requested.emit(0, 2, true)
	pilot.hud.mark_requested.emit(0, 1, true)
	while pilot.marks.get(0, []) != [1, 2]:
		await process_frame
	if not pilot.hud._reader_body.text.contains("[bgcolor=%s] [/bgcolor]" % MarkedText.MARKER):
		_fail("Palavras vizinhas grifadas devem formar um trecho só no leitor.")
		return
	pilot.hud.mark_requested.emit(0, 1, false)
	while pilot.marks.get(0, []) != [2]:
		await process_frame
	while not pilot.targets_checked[2]:
		await process_frame
	# Resposta que ninguém grifou é recusada.
	pilot.hud.close_document()
	pilot._send_answer("nome", "Tomé")
	for entry: Dictionary in Pilot.SheetRules.STAGES[0]:
		var phrase: String = Solver.RIGHT[entry.id]
		var document := 2 if entry.id == "sinal" else 0
		var words := MarkedText.words(pilot._document_text(document))
		var wanted := MarkedText.words(phrase)
		for start in range(words.size() - wanted.size() + 1):
			if words[start].contains(wanted[0]):
				for i in range(wanted.size()):
					pilot._send_mark(document, start + i, true)
				break
		while not pilot.sheet_options().has(phrase):
			await process_frame
		pilot._send_answer(entry.id, phrase)
	while pilot.answers.size() < 3:
		await process_frame
	if pilot.answers.nome != "T. Arruda":
		_fail("A ficha aceitou uma resposta que ninguém grifou.")
		return
	pilot._send_check(1)
	while not pilot.stage_done(1) or not pilot.vale.gate_open[0]:
		await process_frame
	print("MARKS GUEST PASS")
	await create_timer(0.3).timeout
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
