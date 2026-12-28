extends SceneTree
## Grifo compartilhado em dois processos: anfitrião com `-- --host`, convidado sem.

const MainScene := preload("res://scenes/main.tscn")
const Pilot := preload("res://scripts/pilot_case.gd")
const MarkedText := preload("res://scripts/ui/marked_text.gd")

var hosting := false


func _initialize() -> void:
	hosting = "--host" in OS.get_cmdline_user_args()
	create_timer(60.0).timeout.connect(func() -> void: _fail("O teste de grifo excedeu o tempo limite."))
	_run.call_deferred()


func _run() -> void:
	var game := MainScene.instantiate()
	root.add_child(game)
	if hosting:
		game.network.host_lan()
	else:
		game.network.join_lan("127.0.0.1")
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
	if not pilot._deduction_crosscheck().contains("“nome riscado”"):
		_fail("O trecho grifado pelo convidado não chegou ao dossiê do anfitrião.")
		return
	while pilot.marks.get(0, []) != [2]:
		await process_frame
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
	print("MARKS GUEST PASS")
	await create_timer(0.3).timeout
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
