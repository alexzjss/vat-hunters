extends SceneTree

## Partida e chegada com as animações ligadas. Sem argumentos: solo. Em dupla:
## `-- --host` e, depois, `--` (convidado), na mesma máquina.

const Progress := preload("res://scripts/progress.gd")
const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Pilot := preload("res://scripts/pilot_case.gd")
const Lines := preload("res://scripts/cinematics/arrival_lines.gd")
const SMOKE_TIMEOUT_SECONDS := 90.0

var game: Main
var mode := "solo"


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	mode = "host" if "--host" in args else ("guest" if "--guest" in args else "solo")
	Progress.path = "user://progress_cine_%d.cfg" % OS.get_process_id()
	Pilot.Audio.settings_path = "user://audio_cine_%d.cfg" % OS.get_process_id()
	create_timer(SMOKE_TIMEOUT_SECONDS).timeout.connect(func() -> void: _fail("Tempo esgotado."))
	_run.call_deferred()


func _finalize() -> void:
	for path: String in [Progress.path, Pilot.Audio.settings_path]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)


func _run() -> void:
	game = MainScene.instantiate() as Main
	game.campaign_mode = false
	root.add_child(game)
	game.fixed_seed = 0
	# O menu abre o título um quadro depois de entrar na árvore.
	await process_frame
	await process_frame
	if mode == "solo":
		await _solo()
	else:
		await _pair()


func _solo() -> void:
	game._select_case(0)
	game.lobby.open_board("solo", {})
	game._start_hunt()
	var departure = game.lobby.departure
	if departure == null or game.pilot != null:
		return _fail("A partida deve rodar antes do caso.")
	while is_instance_valid(departure) and departure.elapsed < departure.ROAD_SECONDS + 0.6:
		await process_frame
	if not is_instance_valid(departure):
		return _fail("A partida sumiu antes da hora (caso=%s, menu=%s)." % [game.pilot != null, game.lobby.visible])
	if not game.lobby.board.visible:
		return _fail("Depois da estrada vem o mapa com a rota.")
	while game.pilot == null:
		await process_frame
	var pilot := game.pilot as Pilot
	await physics_frame
	if pilot.arrival == null or pilot.arrival.short or pilot.hud.visible:
		return _fail("A primeira chegada deve ser a completa, sem HUD.")
	pilot.arrival.advance(Lines.FULL_OMEN + 3.0)
	if not pilot.arrival.figure.visible:
		return _fail("O vulto deve aparecer na estrada.")
	if pilot.arrival.caption.text.is_empty():
		return _fail("Faltou legenda na chegada.")
	pilot.intro_left = 0.05
	while pilot.arrival != null:
		await process_frame
	if not pilot.local_hunter.camera.current or not pilot.hud.visible or not pilot.notice.contains("Fico no carro"):
		return _fail("Ao fim da chegada: câmera do caçador, HUD e o irmão no walkie-talkie.")
	print("CINEMATICS PASS: partida, mapa e chegada solo")
	# Segunda viagem: versões curtas, puladas segurando.
	game._return_to_lobby("Voltando.")
	await process_frame
	game.lobby.open_board("solo", {})
	game._start_hunt()
	if game.lobby.departure == null or not game._short_trip:
		return _fail("A segunda viagem deve ser curta.")
	game.lobby.departure.skip.complete()
	while game.pilot == null:
		await process_frame
	pilot = game.pilot as Pilot
	await physics_frame
	if pilot.arrival == null or not pilot.arrival.short:
		return _fail("A segunda chegada deve ser a curta.")
	pilot.arrival.skip.complete()
	if pilot.arrival != null:
		return _fail("Segurar deve pular a chegada.")
	print("CINEMATICS PASS: viagem curta e pulada")
	# A volta ao amanhecer: completa com queda na primeira vitória.
	pilot.outcome = 1
	pilot.falls = 1
	pilot.solved_before = false
	pilot._begin_departure()
	if pilot.dawn == null or pilot.dawn.short or pilot.hud.visible:
		return _fail("A primeira volta deve ser a completa.")
	pilot.dawn.advance(2.0)
	if pilot.dawn.caption.text != Lines.DAWN_HURT:
		return _fail("Com queda, o passageiro reclama da pancada.")
	pilot.dawn.advance(15.0)
	if pilot.dawn.caption.text != Lines.RUMOR:
		return _fail("O rádio precisa trazer o boato do próximo caso.")
	pilot.dawn.advance(pilot.dawn.duration() - 0.05)
	while game.pilot != null:
		await process_frame
	await process_frame
	if not game.lobby.visible:
		return _fail("Depois da volta vem o menu.")
	print("CINEMATICS PASS: volta ao amanhecer")
	quit(0)


func _pair() -> void:
	var hosting := mode == "host"
	if hosting:
		game.network.host_lan()
	else:
		game.network.join_lan("127.0.0.1")
	while game.partner == 0:
		await process_frame
	if hosting:
		await create_timer(0.5).timeout
		game._start_hunt()
	while game.lobby.departure == null:
		await process_frame
	# Um só segurando não pula.
	if not hosting:
		game.lobby.departure.skip.complete()
	# O anfitrião só vota depois que o convidado conferiu.
	await create_timer(2.5 if hosting else 1.0).timeout
	if game.pilot != null or game.lobby.departure == null:
		return _fail("Um só não pode pular a partida.")
	if hosting:
		game.lobby.departure.skip.complete()
	while game.pilot == null:
		await process_frame
	var pilot := game.pilot as Pilot
	await physics_frame
	if pilot.arrival == null or pilot.arrival.seat_index != (0 if hosting else 1):
		return _fail("O anfitrião dirige e o convidado vai no passageiro.")
	if hosting:
		pilot.arrival.skip.complete()
	# O convidado só vota depois que o anfitrião conferiu.
	# A caçada carrega em tempos diferentes nos dois; a folga cobre essa diferença.
	await create_timer(1.0 if hosting else 7.0).timeout
	if pilot.arrival == null:
		return _fail("Um só não pode pular a chegada.")
	if not hosting:
		pilot.arrival.skip.complete()
	while pilot.arrival != null:
		await process_frame
	if not pilot.local_hunter.camera.current or pilot.notice.contains("Fico no carro"):
		return _fail("Depois da chegada em dupla, cada um assume o seu caçador.")
	print("CINEMATICS PASS (%s): pulos em dupla" % mode)
	await create_timer(1.5).timeout
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
