## Caso 5 em dupla por ENet (um processo com -- --host, outro com -- --join, sem
## --fixed-fps). O convidado vai ao volante; o anfitrião derruba a parede e avisa
## pelo rádio; o convidado escapa e liberta Helena.
extends SceneTree

const MainScene := preload("res://scenes/main.tscn")
const Main := preload("res://scripts/main.gd")
const Progress := preload("res://scripts/progress.gd")
const Case := preload("res://scripts/cases/remanso_case.gd")
const RemansoMap := preload("res://scripts/cases/remanso_map.gd")

var game: Main
var case: Case
var hosting := false


func _initialize() -> void:
	hosting = "--host" in OS.get_cmdline_user_args()
	Progress.path = "user://progress_remanso_duo_%d.cfg" % OS.get_process_id()
	create_timer(200.0).timeout.connect(func() -> void: _fail("tempo limite"))
	_run.call_deferred()


func _finalize() -> void:
	if FileAccess.file_exists(Progress.path):
		DirAccess.remove_absolute(Progress.path)


func _fail(what: String) -> void:
	printerr("DUO5 FAIL (%s): %s" % ["anfitrião" if hosting else "convidado", what])
	quit(1)


func _wait(frames: int) -> void:
	for i in range(frames):
		await physics_frame


func _until(condition: Callable, what: String, frames := 3600) -> bool:
	for i in range(frames):
		if condition.call():
			return true
		await physics_frame
	_fail(what)
	return false


func _look(at: Vector3) -> void:
	var hunter = case.local_hunter
	var to: Vector3 = at - (hunter.position + Vector3.UP * hunter.head.position.y)
	hunter.rotation.y = atan2(-to.x, -to.z)
	hunter.head.rotation.x = atan2(to.y, Vector2(to.x, to.z).length())
	hunter.force_update_transform()


func _run() -> void:
	game = MainScene.instantiate() as Main
	game.campaign_mode = false
	root.add_child(game)
	game.cinematics = false
	await process_frame
	game._select_case(4)
	if hosting:
		game.network.host_lan()
		while game.partner == 0:
			await process_frame
		game._start_hunt()
	else:
		game.network.join_lan("127.0.0.1")
	while game.pilot == null:
		await process_frame
	case = game.pilot as Case
	if case == null or case.hunters.size() != 2:
		return _fail("o lobby não abriu o Caso 5 para dois")
	await _wait(20)
	case.local_hunter.set_physics_process(false)
	if hosting:
		await _host()
	else:
		await _guest()


func _host() -> void:
	await _wait(60)
	case._sync_sheet.rpc({}, {1: true, 2: true, 3: true})
	case.local_hunter.position = Vector3(-28.5, 0.05, 15.6)
	_look(Vector3(-28.5, 1.4, 16.9))
	if not await _until(func() -> bool: return case.driver != 0, "ninguém foi ao volante"):
		return
	if case.driver == 1:
		return _fail("quem chegou perto foi o convidado")
	case.taken.append("radios")
	case._send_state()
	for i in range(8):
		case.threat.repel(999.0)
		case._send_action(Case.ACT_USE)
		await _wait(5)
	if not case.wall_open():
		return _fail("a parede não caiu")
	var start := case.map.car.position.z
	if not await _until(func() -> bool: return case.map.car.position.z > start + 20.0, "o carro do parceiro não anda na minha tela"):
		return
	if not await _until(func() -> bool: return case.car_phase == Case.CarPhase.ARRIVED, "o convidado não saiu do carro"):
		return
	case.local_hunter.position = Vector3(-30.0, 0.05, 19.5)
	if not await _until(func() -> bool: return case.room_reached, "quarto"):
		return
	if not await _until(func() -> bool: return case.outcome == 1, "sem vitória"):
		return
	if not case.hud.finish.visible:
		return _fail("sem relatório")
	await _wait(120)
	print("DUO5 HOST PASS")
	quit(0)


func _guest() -> void:
	var spot: Vector3 = RemansoMap.CAR_RETURNS[1]
	if not await _until(func() -> bool: return case.stage_done(3), "a ficha não chegou"):
		return
	case.local_hunter.position = spot + Vector3(0, 0.05, 30)
	case.local_hunter.rotation.y = PI
	case.local_hunter.head.rotation.x = 0.0
	if not await _until(func() -> bool: return case.car_phase == Case.CarPhase.RETURNED, "o carro não voltou"):
		return
	case.local_hunter.position = spot + Vector3(-2.5, 0.05, 0)
	if not await _until(func() -> bool: return case.drive != null, "não entrou no carro"):
		return
	var rules = case.drive.rules
	var heard := false
	for i in range(3600):
		if case.drive == null:
			break
		heard = heard or case.notice == Case.RADIO_WALL
		case.drive.test_input = {"throttle": 1.0, "brake": 0.0, "steer": clampf(rules.x, -1.0, 1.0)}
		if rules.stage == Case.Rules.Stage.RESIST:
			case.drive.test_input = {"throttle": 0.0, "brake": 0.0, "steer": -rules.pull}
			if rules.step != Case.Rules.Step.WHEEL:
				var targets := {Case.Rules.Step.RADIO: Case.Drive.RADIO_AT, Case.Rules.Step.MIRROR: Case.Drive.MIRROR_AT, Case.Rules.Step.DOOR: Case.Drive.DOOR_AT}
				case.drive.look_toward(targets[rules.step])
				case.drive.interact()
		await physics_frame
	if case.drive != null or not case.local_hunter.visible:
		return _fail("não saiu do carro")
	if not heard:
		return _fail("o aviso do rádio não chegou ao volante")
	if not await _until(func() -> bool: return case.room_reached and case.woman.visible, "o quarto não abriu para mim"):
		return
	case.local_hunter.position = Vector3(-27.6, 0.05, 18.4)
	_look(Case.HELENA_AT + Vector3.UP * 1.3)
	await _wait(30)
	case._send_action(Case.ACT_USE)
	if not await _until(func() -> bool: return case.scene != null, "a cena final não começou"):
		return
	if not await _until(func() -> bool: return case.outcome == 1 and case.hud.finish.visible, "resultado não chegou"):
		return
	print("DUO5 GUEST PASS")
	quit(0)
