## Volta do parceiro pela internet com o mesmo código, com WebRTC de verdade (precisa da
## extensão webrtc-native) e o Worker em --online <url>. Os dois processos trocam o código
## por --file <caminho>: um com --host, outro com --join.
extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Save := preload("res://scripts/campaign/campaign_save.gd")

var game: Main
var hosting := false
var _done := false


func _argument(name: String) -> String:
	var list := OS.get_cmdline_user_args()
	return list[list.find(name) + 1] if name in list else ""


func _initialize() -> void:
	hosting = "--host" in OS.get_cmdline_user_args()
	Save.folder = "user://campaign_rejoin_%d" % OS.get_process_id()
	create_timer(100.0).timeout.connect(func() -> void: _fail("tempo esgotado"))
	_run.call_deferred()


func _fail(what: String) -> void:
	if not _done:
		_done = true
		printerr("REJOIN FAIL (%s): %s" % ["anfitrião" if hosting else "convidado", what])
		quit(1)


func _until(what: String, condition: Callable, seconds := 40.0) -> void:
	var limit := Time.get_ticks_msec() + int(seconds * 1000)
	while not _done and not condition.call():
		if Time.get_ticks_msec() > limit:
			_fail(what)
		await physics_frame


func _run() -> void:
	game = MainScene.instantiate() as Main
	game.campaign_mode = true
	game.cinematics = false
	root.add_child(game)
	await process_frame
	var file := _argument("--file")
	if hosting:
		game._create_campaign(0, 0, false)
		var run := game.run
		game.network.status_changed.connect(func(text: String) -> void: print("anfitrião: ", text))
		# A sala é aberta com a partida já em curso.
		game.network.start_online(_argument("--online"), "", true, true)
		await _until("a sala não abriu", func() -> bool: return not game.network.room_code.is_empty())
		var code := game.network.room_code
		var out := FileAccess.open(file, FileAccess.WRITE)
		out.store_string(code)
		out.close()
		await _until("o parceiro não entrou", func() -> bool: return run.campaign.peers.size() == 2)
		await _until("a queda não chegou", func() -> bool: return run.campaign.peers.size() == 1)
		if game.run != run:
			return _fail("a queda derrubou a campanha")
		await _until("o parceiro não voltou", func() -> bool: return run.campaign.peers.size() == 2)
		if game.network.room_code != code:
			return _fail("o código mudou")
		await create_timer(1.0).timeout
	else:
		await _until("sem código", func() -> bool: return FileAccess.file_exists(file))
		await create_timer(0.3).timeout
		var code := FileAccess.get_file_as_string(file)
		for visit in range(2):
			game.network.start_online(_argument("--online"), code, false)
			await _until("não entrou na visita %d" % (visit + 1), func() -> bool: return game.run != null and game.multiplayer.get_unique_id() in game.run.campaign.peers)
			await create_timer(0.5).timeout
			if visit == 0:
				game._leave_campaign()
				# O anfitrião leva uns segundos para renovar a oferta.
				await create_timer(6.0).timeout
	if not _done:
		_done = true
		print("REJOIN PASS (%s)" % ["anfitrião" if hosting else "convidado"])
		quit(0)
