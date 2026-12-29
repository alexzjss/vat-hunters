extends SceneTree

## O menu usado só com mouse e teclado: placas do lado de fora e telas em 3D no carro.

const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Progress := preload("res://scripts/progress.gd")

var game: Main
var menu


func _initialize() -> void:
	Progress.path = "user://progress_menu_%d.cfg" % OS.get_process_id()
	create_timer(60.0).timeout.connect(func() -> void: _fail("Tempo esgotado."))
	_run.call_deferred()


func _run() -> void:
	game = MainScene.instantiate() as Main
	root.add_child(game)
	game.cinematics = false
	menu = game.lobby
	await _frames(3)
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
	_sign("Jogar solo").pressed.emit()
	await _settle()
	if menu._backdrop.view != "map" or menu.board.mode != "solo":
		return _fail("Jogar solo deve abrir o mapa.")
	_click(_on_screen("map", menu.board._start))
	for i in range(120):
		if game.pilot != null:
			break
		await process_frame
	if game.pilot == null:
		return _fail("O botão Começar caçada no mapa não respondeu ao clique.")
	game._return_to_lobby("Voltando.")
	await _frames(4)
	if menu._backdrop.view != "title":
		return _fail("Depois do caso volta o título.")
	menu.quit_requested.connect(func() -> void:
		print("MENU PASS: placas, telas em 3D, digitação e saída")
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
