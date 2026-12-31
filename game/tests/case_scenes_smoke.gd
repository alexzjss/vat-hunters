extends SceneTree
## Abertura e final dos casos de caçada, no solo: a abertura segura a caçada e
## devolve câmera e HUD; o botão da vitória abre o final, que leva ao lobby.
##   godot --headless --path game --script res://tests/case_scenes_smoke.gd

const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Progress := preload("res://scripts/progress.gd")

var game: Main


func _initialize() -> void:
	Progress.path = "user://progress_case_scenes_%d.cfg" % OS.get_process_id()
	create_timer(120.0).timeout.connect(func() -> void: _fail("tempo limite"))
	_run.call_deferred()


func _finalize() -> void:
	if FileAccess.file_exists(Progress.path):
		DirAccess.remove_absolute(Progress.path)


func _fail(message: String) -> void:
	printerr("CASE SCENES FAIL: " + message)
	quit(1)


func _run() -> void:
	game = MainScene.instantiate() as Main
	game.campaign_mode = false
	root.add_child(game)
	await process_frame
	game._select_case(1)
	game._start_solo()
	while game.pilot == null:
		await process_frame
	var case: Node = game.pilot
	await physics_frame
	if case.cine == null or case.hud.visible or case.local_hunter.camera.current:
		return _fail("a abertura não começou")
	var wolf: Vector3 = case.creature.position
	for i in range(20):
		await physics_frame
	if case.creature.position != wolf:
		return _fail("a caçada não ficou parada durante a abertura")
	case._end_intro()
	await process_frame
	if case.cine != null or not case.hud.visible or not case.local_hunter.camera.current or not case.map.road_block.visible:
		return _fail("o fim da abertura não devolveu o caso")
	print("CASE SCENES PASS: abertura")
	case.nora_state = 2
	case.outcome = 1
	case._send_state()
	await process_frame
	if not case.finish.visible or case.hud.finish_back.text != "Voltar para a estrada":
		return _fail("a vitória não ofereceu o final")
	case.hud.finish_back.pressed.emit()
	for i in range(3):
		await process_frame
	if case.cine == null or case.finish.visible:
		return _fail("o botão não abriu o final")
	case.cine.skip.complete()
	for i in range(5):
		await process_frame
	if game.pilot != null:
		return _fail("o final não voltou ao lobby")
	print("CASE SCENES PASS: final")
	quit()
