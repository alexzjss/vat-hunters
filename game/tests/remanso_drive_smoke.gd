## A volta de carro do Caso 5: as regras sozinhas e a cena montada no passeio,
## com fuga e com o transe vencendo.
extends SceneTree

const Rules := preload("res://scripts/cases/remanso_drive_rules.gd")
const Drive := preload("res://scripts/cases/remanso_drive.gd")
const Preview := preload("res://scripts/cases/remanso_preview.gd")

const STEP := 1.0 / 60.0

var failures := 0


func _initialize() -> void:
	create_timer(300.0).timeout.connect(func() -> void:
		printerr("DRIVE FAIL: tempo limite")
		quit(1))
	_run.call_deferred()


func _expect(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("DRIVE FAIL: " + what)


## Acelera, corrigindo o volante para o meio da pista, até o carro parar.
func _to_house(rules: Rules) -> float:
	var seconds := 0.0
	while rules.stage in [Rules.Stage.DRIVING, Rules.Stage.HAUNTED] and seconds < 120.0:
		rules.advance(STEP, 1.0, 0.0, clampf(rules.x, -1.0, 1.0))
		seconds += STEP
	return seconds


func _run() -> void:
	var rules := Rules.new()
	for i in range(600):
		rules.advance(STEP, 0.0, 0.0, 0.0)
	_expect(rules.z == Rules.START_Z, "sem acelerar o carro fica parado")
	for i in range(600):
		rules.advance(STEP, 1.0, 0.0, 1.0)
		_expect(absf(rules.x) <= Rules.LANE_LIMIT, "o carro não sai da pista")
	rules = Rules.new()
	var seconds := _to_house(rules)
	_expect(rules.stage == Rules.Stage.RESIST and rules.z == Rules.STOP_Z, "para diante do casarão")
	print("trajeto: %.1f s" % seconds)
	_expect(not rules.use(Rules.Step.DOOR), "a porta não abre antes da hora")
	for i in range(int((Rules.WHEEL_SECONDS + 0.2) / STEP)):
		rules.advance(STEP, 0.0, 0.0, -rules.pull)
	_expect(rules.step == Rules.Step.RADIO, "segurar o volante libera o rádio")
	_expect(rules.use(Rules.Step.RADIO) and rules.use(Rules.Step.MIRROR), "rádio e retrovisor")
	for i in range(Rules.DOOR_BLOWS):
		rules.use(Rules.Step.DOOR)
	_expect(rules.stage == Rules.Stage.ESCAPED, "arromba a porta e escapa")

	await _scene(true)
	await _scene(false)
	if failures == 0:
		print("DRIVE OK")
	quit(0 if failures == 0 else 1)


func _scene(escape: bool) -> void:
	var preview := Preview.new()
	root.add_child(preview)
	await physics_frame
	preview.bring_car_back()
	preview.hunter.position = preview.map.car.position + Vector3(-2.4, 0.05, 0)
	_expect(preview.near_car(), "o carro está ao alcance")
	preview.start_drive()
	var drive: Drive = preview.drive
	var rules: Rules = drive.rules
	var result := []
	drive.finished.connect(func(escaped: bool) -> void: result.append(escaped))
	for i in range(7200):
		if not result.is_empty():
			break
		drive.test_input = {"throttle": 1.0, "brake": 0.0, "steer": clampf(rules.x, -1.0, 1.0)}
		if rules.stage == Rules.Stage.RESIST:
			drive.test_input = {"throttle": 0.0, "brake": 0.0, "steer": -rules.pull if escape else 0.0}
			if escape and rules.step != Rules.Step.WHEEL:
				var targets := {Rules.Step.RADIO: Drive.RADIO_AT, Rules.Step.MIRROR: Drive.MIRROR_AT, Rules.Step.DOOR: Drive.DOOR_AT}
				drive.look_toward(targets[rules.step])
				drive.interact()
		await physics_frame
	_expect(result == [escape], "cena %s: resultado %s" % ["fuga" if escape else "transe", result])
	_expect(preview.drive == null and preview.hunter.visible, "o caçador volta a andar")
	for i in range(30):
		await physics_frame
	_expect(preview.hunter.position.y < 0.3 and preview.hunter.position.y > -0.3, "de pé no chão depois do carro")
	preview.queue_free()
	await physics_frame
