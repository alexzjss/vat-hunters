extends SceneTree

## O menu usado só com mouse e teclado: placas do lado de fora e telas em 3D no carro.

const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Progress := preload("res://scripts/progress.gd")
const Save := preload("res://scripts/campaign/campaign_save.gd")

var game: Main
var menu


func _initialize() -> void:
	Progress.path = "user://progress_menu_%d.cfg" % OS.get_process_id()
	Progress.record("case_01_peao_sem_nome", 100.0, 0)
	Save.folder = "user://campaign_menu_%d" % OS.get_process_id()
	create_timer(100.0).timeout.connect(func() -> void: _fail("Tempo esgotado."))
	_run.call_deferred()


func _finalize() -> void:
	if DirAccess.dir_exists_absolute(Save.folder):
		for file in DirAccess.get_files_at(Save.folder):
			DirAccess.remove_absolute(Save.folder.path_join(file))
		DirAccess.remove_absolute(Save.folder)


func _run() -> void:
	game = MainScene.instantiate() as Main
	root.add_child(game)
	game.cinematics = false
	menu = game.lobby
	await _frames(3)
	if FileAccess.file_exists(Progress.path):
		return _fail("O progresso antigo devia ter sido apagado.")
	if menu._backdrop.view != "title":
		return _fail("O jogo abre do lado de fora, no título.")
	_sign("Multijogador").pressed.emit()
	await _settle()
	if menu._backdrop.view != "radio" or not menu.radio.visible:
		return _fail("Multijogador deve levar ao rádio.")
	for letter: String in ["K", "7", "Q"]:
		_key(letter.unicode_at(0), letter.unicode_at(0))
	await _frames(2)
	if menu.code.text.to_upper() != "K7Q":
		return _fail("O que se digita não chegou à frequência: '%s'." % menu.code.text)
	_key(KEY_ESCAPE)
	await _settle()
	if menu._backdrop.view != "title":
		return _fail("Esc no rádio volta para fora do carro.")
	_sign("Opções").pressed.emit()
	await _settle()
	var back: Button = null
	for button: Button in menu._options.find_children("*", "Button", true, false):
		if button.text.ends_with("VOLTAR"):
			back = button
	_click(_on_screen("options", back))
	await _settle()
	if menu._backdrop.view != "title":
		return _fail("A tecla Voltar do painel não respondeu ao clique.")
	for button: Button in menu._title.find_children("*", "Button", true, false):
		if button.text.begins_with("Jogar solo"):
			return _fail("Os casos antigos ainda estão no menu.")
	_sign("Campanha").pressed.emit()
	await _settle()
	if menu._backdrop.view != "map" or not menu.folders.visible or menu.board.visible:
		return _fail("Campanha deve abrir as pastas no mapa.")
	_click(_on_screen("map", _in_folders("Nova campanha")))
	await _frames(3)
	_click(_on_screen("map", _in_folders("Anderson")))
	for i in range(120):
		if game.run != null:
			break
		await process_frame
	if game.run == null or game.run.campaign.state.hunter != 1 or not Save.occupied(0):
		return _fail("Criar a campanha pelo mapa não abriu a partida.")
	if game.run.campaign.playable != game.CASES or game.run.campaign.pick_case() != "case_01_peao_sem_nome" or game._folders()[0].where != "Na estrada":
		return _fail("A campanha começa na estrada, e a Fazenda é o primeiro caso.")
	if game._place_name("case_01_peao_sem_nome") != "Fazenda Vale Frio":
		return _fail("Nome da Fazenda na pasta: %s" % game._place_name("case_01_peao_sem_nome"))
	game._leave_campaign()
	await _frames(4)
	# Uma pasta das versões de teste, parada num caso que ainda não existe aqui.
	var stray := Save.read(0)
	stray.phase = 1
	stray.active_case = "case_05_mulher_de_branco"
	Save.write(0, stray)
	_sign("Continuar").pressed.emit()
	await _frames(4)
	if game.run == null or game.run.campaign.phase != 0 or not game.run.campaign.active_case.is_empty():
		return _fail("Um caso que não existe devolve a campanha à estrada.")
	game._return_to_lobby("Voltando.")
	await _frames(4)
	if menu._backdrop.view != "title":
		return _fail("Depois do caso volta o título.")
	menu.quit_requested.connect(func() -> void:
		print("MENU PASS: placas, pastas, Fazenda, progresso antigo apagado, telas em 3D, digitação e saída")
		quit(0))
	_sign("Sair do jogo").pressed.emit()
	await _frames(5)
	_fail("Sair do jogo não pediu para sair.")


func _sign(label: String) -> Button:
	for button: Button in menu._title.find_children("*", "Button", true, false):
		if button.text.begins_with(label):
			return button
	_fail("Falta a placa " + label)
	return null


func _in_folders(label: String) -> Button:
	for button: Button in menu.folders.find_children("*", "Button", true, false):
		if button.text == label and not button.is_queued_for_deletion():
			return button
	_fail("Falta na pasta o botão " + label)
	return null


## Onde, na janela, está um controle desenhado num objeto do carro.
func _on_screen(id: String, control: Control) -> Vector2:
	var screen: SubViewport = menu._screens[id]
	var uv := control.get_global_rect().get_center() / screen.get_visible_rect().size
	var at: Vector3 = menu._backdrop.cabin.point_on(id, uv)
	return menu._backdrop._camera.unproject_position(menu._backdrop.cabin.global_transform * at)


func _frames(count: int) -> void:
	for i in range(count):
		await process_frame


func _settle() -> void:
	await _frames(2)
	while not menu._backdrop.settled():
		await process_frame
	await _frames(2)


func _click(at: Vector2) -> void:
	for pressed in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		menu._input(click)


func _key(code: Key, unicode := 0) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.physical_keycode = code
		event.unicode = unicode
		event.pressed = pressed
		menu._input(event)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
