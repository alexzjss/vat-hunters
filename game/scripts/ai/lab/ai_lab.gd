## Área de teste do fantasma, em blocos. Fora do menu: abra a cena direto
## (godot --path game res://scenes/ai_lab.tscn). Um jogador, com parceiro de
## mentira opcional. Rede, lembrança e modelos finais vêm na etapa 3.
extends Node3D

const Stage := preload("res://scripts/ai/lab/lab_stage.gd")
const Ghost := preload("res://scripts/ai/profiles/ghost.gd")
const Director := preload("res://scripts/ai/hunt_director.gd")
const Brain := preload("res://scripts/ai/creature_brain.gd")
const Bot := preload("res://scripts/ai/lab/lab_bot.gd")
const Animator := preload("res://scripts/ai/creature_animator.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const Audio := preload("res://scripts/case_audio.gd")
const LabPanel := preload("res://scripts/ai/lab/lab_panel.gd")

const EYE := 1.65
const WALK := 4.1
const RUN := 6.15
const SNEAK := 1.8
const REACH := 1.9
const SALT_REACH := 4.0
## Recolher o braço dura isto no clipe do golpe; o aviso estica ou encurta.
const STRIKE_WINDUP := 1.0
const HELD_SECONDS := 12.0
## Sons provisórios: arquivo, volume (dB) e tom.
const SOUNDS := {
	&"slam": ["car_slam", 2.0, 0.7], &"creak": ["creak", 0.0, 1.0], &"steps": ["step_2", 6.0, 0.75], &"drag": ["creak", 2.0, 0.55],
	&"wood": ["knock", -2.0, 1.2], &"flame": ["straw", -2.0, 1.3], &"voice": ["ghost", -6.0, 1.35], &"hand": ["knock", 5.0, 0.7],
	&"touch": ["straw", 0.0, 0.6], &"breath": ["ghost", -8.0, 0.8], &"chair": ["creak", -4.0, 1.4], &"rattle": ["iron", -4.0, 0.7],
	&"rage": ["ghost", 6.0, 0.62], &"warn": ["ghost", 8.0, 1.0], &"swing": ["straw", 6.0, 0.8],
}

var stage := Stage.new()
var director := Director.new()
var clips := Animator.new()
var me: Dictionary
var partner: Bot
## No automático o jogador também é de mentira, para gravar e testar.
var auto: Bot
var salt := 6
var held_left := 0.0
var night := 1
var panel: LabPanel
var body: CharacterBody3D
var camera: Camera3D
var lamp: SpotLight3D
var ghost: Node3D

var _doors: Array[Node3D] = []
var _lights: Array[OmniLight3D] = []
var _furniture: Array[Node3D] = []
var _own: Array[Node3D] = []
var _partner_body: Node3D
var _streams: Dictionary = {}
var _materials: Dictionary = {}
var _marks: Array[Node3D] = []
var _stride_from := Vector3.ZERO
var _side := 1.0
var _flicker := 0.0
var _last_state := -1
var _carried := -1


func _ready() -> void:
	Audio.ensure_buses()
	_build_place()
	_build_player()
	_build_ghost()
	director.setup(Ghost.new(), stage, randi())
	auto = Bot.new(1, Vector3(-3, 0, 8), director, 11)
	me = auto.prey
	body.position = me.at
	partner = Bot.new(2, Vector3(-1, 0, 8), director, 12)
	if not "--auto" in OS.get_cmdline_user_args():
		auto = null
	director.hunters.append(me)
	stage.changed.connect(_on_stage_changed)
	director.cue.connect(_play)
	director.wounded.connect(func(_peer: int, _health: int) -> void: panel.flash(Color(0.5, 0.0, 0.0, 0.55)))
	director.captured.connect(_on_captured)
	director.night_lost.connect(func() -> void: panel.say("Noite perdida. N começa a noite %d, e ele lembra de tudo." % (night + 1)))
	director.banished.connect(func() -> void: panel.say("Banido. N começa outra noite."))
	director.act_changed.connect(func(act: int) -> void: panel.say("Ato %d" % act))
	panel = LabPanel.new()
	panel.lab = self
	add_child(panel)
	_begin()
	if auto == null and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _begin() -> void:
	director.begin(night, {}, [{"id": "gaveta", "side": "creature", "tool": "emf", "place": Vector3(4, 0, -3)}])
	for i in range(stage.lights.size()):
		stage.set_light(i, true)


func _next_night() -> void:
	director.import_memory(director.export_memory())
	night += 1
	me.health = 100
	me.free = true
	me.held = false
	me.hidden = -1
	body.position = Vector3(-3, 0, 8)
	salt = 6
	_begin()


# --- laço ---

func _physics_process(delta: float) -> void:
	if auto != null:
		auto.tick(delta)
		body.position = me.at
		var ahead: Vector3 = me.ahead
		body.rotation.y = lerp_angle(body.rotation.y, atan2(-ahead.x, -ahead.z), minf(1.0, delta * 6.0))
	else:
		_move_player(delta)
	if partner != null and partner.prey in director.hunters:
		partner.tick(delta)
	_check_held(delta)
	if _carried >= 0:
		stage.own[_carried].at = me.at
		_own[_carried].position = body.position + Vector3(0, 1.0, 0) - body.global_basis.z * 0.5
	director.tick(delta)


func _move_player(delta: float) -> void:
	var way := Vector2.ZERO
	if me.free and me.hidden < 0 and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		way = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var speed := RUN if Input.is_action_pressed("sprint") else WALK
	if Input.is_key_pressed(KEY_CTRL):
		speed = SNEAK
	var direction := body.transform.basis * Vector3(way.x, 0, way.y)
	body.velocity = Vector3(direction.x * speed, body.velocity.y - 17.0 * delta, direction.z * speed)
	if me.hidden < 0:
		body.move_and_slide()
		me.at = Vector3(body.position.x, 0, body.position.z)
	me.moving = way.length() > 0.1
	me.noise = 0.0 if not me.moving or speed == SNEAK else (16.0 if speed == RUN else 6.0)
	me.ahead = -body.global_basis.z
	me.lit = lamp.visible
	me.searching = me.free and not me.moving and stage.room_of(me.at) >= 0 and Engine.get_physics_frames() % 1200 < 700
	me.touching = -1
	for thing in stage.own:
		if thing.holder == 1 or (thing.at as Vector3).distance_to(me.at) < 1.3:
			me.touching = 0


func _check_held(delta: float) -> void:
	if auto != null or me.free:
		return
	held_left -= delta
	if held_left <= 0.0 and not director.over:
		me.free = true
		me.held = false
		me.health = 55
		var spot: Vector3 = stage.graph.get_point_position(9)
		body.position = spot
		salt = maxi(0, salt - 1)
		panel.fade(false)
		panel.say("Você acorda ferido em outro lugar. Falta um sal.")


func _on_captured(peer: int) -> void:
	if peer == 2:
		partner.held_left = 60.0
		panel.say("Parceiro preso. Aqui ele se solta em 60 s; o resgate vem na etapa 3.")
		return
	held_left = HELD_SECONDS
	if auto != null:
		auto.held_left = HELD_SECONDS
	panel.fade(true)
	panel.say("Capturado. A lembrança do fantasma entra na etapa 3.")


# --- ações ---

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and auto == null:
		body.rotation.y -= event.relative.x * 0.0024
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * 0.0024, -1.4, 1.4)
	if event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_throw_salt()
	if event.is_action_pressed("interact"):
		_interact()
	if event.is_action_pressed("flashlight"):
		lamp.visible = not lamp.visible
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		KEY_TAB:
			panel.toggle()
		KEY_1, KEY_2, KEY_3:
			director._advance(event.physical_keycode - KEY_0)
		KEY_R:
			director.report(&"rite_started", 1)
		KEY_G:
			director.report(&"rite_done", 1)
		KEY_N:
			_next_night()
		KEY_P:
			toggle_partner()
		KEY_K:
			director.scares.silence_left = 0.0
			director.scares.gap_left = 0.0


func toggle_partner() -> void:
	if partner.prey in director.hunters:
		director.hunters.erase(partner.prey)
	else:
		partner.prey.at = me.at
		director.hunters.append(partner.prey)


func _throw_salt() -> void:
	if salt <= 0 or not me.free or me.hidden >= 0:
		return
	salt -= 1
	var toward: Vector3 = director.brain.at - me.at
	var hit: bool = (me.ahead as Vector3).angle_to(Vector3(toward.x, 0, toward.z)) < deg_to_rad(28.0) \
		and director.ward(&"salt", me.at, SALT_REACH)
	panel.say("O sal acertou." if hit else "O sal caiu no chão.")


func _interact() -> void:
	if not me.free:
		return
	if me.hidden >= 0:
		body.position = stage.hides[me.hidden].front
		me.hidden = -1
		return
	if _carried >= 0:
		stage.own[_carried].holder = 0
		stage.own[_carried].at = me.at
		_own[_carried].position = me.at + Vector3(0, 0.12, 0)
		_carried = -1
		return
	for i in range(stage.own.size()):
		if (stage.own[i].at as Vector3).distance_to(me.at) < REACH:
			stage.own[i].holder = 1
			_carried = i
			director.report(&"object_taken", 1)
			return
	for i in range(stage.hides.size()):
		if (stage.hides[i].at as Vector3).distance_to(me.at) < REACH:
			me.hidden = i
			director.hid(1, i, me.at)
			body.position = stage.hides[i].at
			me.at = stage.hides[i].at
			var out: Vector3 = stage.hides[i].front - stage.hides[i].at
			body.rotation.y = atan2(-out.x, -out.z)
			lamp.visible = false
			return
	for i in range(stage.doors.size()):
		var door := stage.doors[i]
		if (door.at as Vector3).distance_to(me.at) < REACH:
			if door.held > 0.0:
				_play(&"rattle", door.at)
				panel.say("Algo segura a porta do outro lado.")
			else:
				stage.set_door(i, not door.open)
				_play(&"creak", door.at)
			return
	if me.at.distance_to(stage.lair) < 2.5:
		director.report(&"lair_found", 1)


# --- desenho ---

func _process(delta: float) -> void:
	var brain := director.brain
	_partner_body.visible = partner.prey in director.hunters and partner.prey.free
	_partner_body.position = partner.prey.at
	var ahead: Vector3 = partner.prey.ahead
	_partner_body.rotation.y = atan2(-ahead.x, -ahead.z)
	_draw_ghost(delta, brain)
	_flicker += delta
	# A lanterna falha perto dele, vista ou não; nunca apaga de vez.
	var near := director.chill_at(me.at)
	lamp.light_energy = 7.0 * (1.0 - near * 0.6 * float(sin(_flicker * 31.0) + sin(_flicker * 17.0) > 0.7))
	camera.position.y = lerpf(camera.position.y, 1.15 if me.hidden >= 0 else EYE, minf(1.0, delta * 6.0))
	for mark in _marks:
		var paint := (mark as MeshInstance3D).material_override as StandardMaterial3D
		paint.albedo_color.a = maxf(0.0, paint.albedo_color.a - delta / 45.0)


func _draw_ghost(delta: float, brain: Brain) -> void:
	ghost.visible = brain.shown
	if ghost.position.distance_to(brain.at) > 1.5:
		ghost.position = brain.at
		ghost.rotation.y = brain.yaw
	ghost.position = ghost.position.lerp(brain.at, minf(1.0, delta * 14.0))
	ghost.rotation.y = lerp_angle(ghost.rotation.y, brain.yaw, minf(1.0, delta * 7.0))
	var clip: StringName = brain.profile.clips.get(brain.clip, brain.clip)
	var speed := 1.0
	if brain.clip == &"strike" and brain.state == Brain.State.WARN:
		speed = STRIKE_WINDUP / maxf(brain.profile.warning[brain.act - 1], 0.1)
	elif brain.clip == &"walk":
		speed = 1.0 if brain.state == Brain.State.SHOW and brain._show.get("speed", 1.0) < 1.0 else 1.9
	clips.play(clip, 0.22, speed, brain.state != _last_state and brain.clip in [&"strike", &"bluff", &"peek", &"stare"] \
		and not brain.state in [Brain.State.STRIKE, Brain.State.RECOVER])
	_last_state = brain.state
	_leave_marks(brain)


## Pegadas por onde ele passa, visto ou não, a partir do segundo ato.
func _leave_marks(brain: Brain) -> void:
	var way := brain.at - _stride_from
	if way.length() < 0.75:
		return
	_stride_from = brain.at
	if way.length() > 2.5 or brain.at.distance_to(me.at) > 30.0:
		return
	_side = -_side
	var mark: MeshInstance3D
	if _marks.size() < 90:
		mark = MeshInstance3D.new()
		mark.mesh = PlaneMesh.new()
		(mark.mesh as PlaneMesh).size = Vector2(0.13, 0.32)
		var paint := StandardMaterial3D.new()
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.roughness = 0.2
		mark.material_override = paint
		add_child(mark)
	else:
		mark = _marks.pop_front()
	_marks.append(mark)
	(mark.material_override as StandardMaterial3D).albedo_color = Color(0.02, 0.015, 0.012, 0.75)
	mark.rotation.y = atan2(-way.x, -way.z)
	mark.position = brain.at + Vector3(0, 0.03, 0) + way.normalized().cross(Vector3.UP) * 0.13 * _side


func _play(kind: StringName, at: Vector3) -> void:
	panel.heard(kind)
	if not SOUNDS.has(kind):
		return
	var entry: Array = SOUNDS[kind]
	if not _streams.has(entry[0]):
		_streams[entry[0]] = Audio.clip("res://assets/audio/%s.ogg" % entry[0])
	if _streams[entry[0]] == null:
		return
	# Três passos: param junto com quem anda.
	for i in range(3 if kind == &"steps" else 1):
		var voice := AudioStreamPlayer3D.new()
		voice.stream = _streams[entry[0]]
		voice.volume_db = entry[1]
		voice.pitch_scale = float(entry[2]) * randf_range(0.95, 1.05)
		voice.unit_size = 5.0
		voice.max_distance = 45.0
		voice.position = at + Vector3(0, 1.0, 0)
		add_child(voice)
		voice.finished.connect(voice.queue_free)
		get_tree().create_timer(i * 0.55).timeout.connect(voice.play)


func _on_stage_changed(kind: StringName, index: int) -> void:
	match kind:
		&"door":
			var door := stage.doors[index]
			var turn := create_tween()
			var time := 0.12 if not door.open and door.held > 0.0 else 0.4
			turn.tween_property(_doors[index], "rotation:y", _door_yaw(door) + (1.75 if door.open else 0.0), time)
			(_doors[index].get_child(0) as StaticBody3D).process_mode = Node.PROCESS_MODE_INHERIT
		&"light":
			_lights[index].visible = stage.lights[index].on
		&"furniture":
			create_tween().tween_property(_furniture[index], "position", stage.furniture[index].at, 0.5)
		&"shake":
			var rest: Vector3 = stage.furniture[index].at
			var jolt := create_tween()
			for i in range(14):
				jolt.tween_property(_furniture[index], "position", rest + Vector3(randf_range(-0.05, 0.05), 0, randf_range(-0.05, 0.05)), 0.05)
			jolt.tween_property(_furniture[index], "position", rest, 0.05)
		&"own":
			_own[index].position = (stage.own[index].at as Vector3) + Vector3(0, 0.12, 0)


func _door_yaw(door: Dictionary) -> float:
	var along: Vector2 = door.along
	return atan2(-along.y, along.x)


# --- construção em blocos ---

func _paint(color: Color, rough := 0.92) -> StandardMaterial3D:
	var key := color.to_html()
	if not _materials.has(key):
		var paint := StandardMaterial3D.new()
		paint.albedo_color = color
		paint.roughness = rough
		_materials[key] = paint
	return _materials[key]


func _block(parent: Node3D, at: Vector3, size: Vector3, color: Color, solid := true) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = BoxMesh.new()
	(mesh.mesh as BoxMesh).size = size
	mesh.material_override = _paint(color)
	if solid:
		var still := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		shape.shape = BoxShape3D.new()
		(shape.shape as BoxShape3D).size = size
		still.add_child(shape)
		still.add_child(mesh)
		still.position = at
		parent.add_child(still)
	else:
		mesh.position = at
		parent.add_child(mesh)
	return mesh


func _build_place() -> void:
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0d1217")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#6f8296")
	env.ambient_light_energy = 0.22
	env.fog_enabled = true
	env.fog_light_color = Color("#1a222a")
	env.fog_density = 0.028
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = env
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-42, 55, 0)
	moon.light_color = Color("#8fa6c0")
	moon.light_energy = 0.22
	moon.shadow_enabled = true
	add_child(moon)
	_block(self, Vector3(7, -0.25, 0), Vector3(60, 0.5, 50), Color("#2b2a26"))
	_block(self, Vector3(0, 0.005, 0), Vector3(12, 0.03, 10), Color("#4a3d31"), false)
	_block(self, Vector3(17, 0.005, -1), Vector3(10, 0.03, 10), Color("#3a332a"), false)
	_block(self, Vector3(0, 2.76, 0), Vector3(12.2, 0.08, 10.2), Color("#3b3630"), false)
	_block(self, Vector3(17, 2.76, -1), Vector3(10.2, 0.08, 10.2), Color("#2c261f"), false)
	for wall: Array in stage.walls:
		_build_wall_with_windows(wall[0], wall[1])
	for i in range(stage.doors.size()):
		_build_door(stage.doors[i])
	for window in stage.windows:
		# Vidro sobre um vão de verdade: dá para ver quem está do lado de fora.
		var middle := _window_middle(window)
		var across := absf(((window.inside as Vector3) - window.outside).z) > 0.5
		var pane := _block(self, Vector3(middle.x, 1.45, middle.y), Vector3(1.0, 1.3, 0.03) if across else Vector3(0.03, 1.3, 1.0), Color.WHITE)
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color(0.35, 0.45, 0.5, 0.12)
		glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		glass.roughness = 0.08
		pane.material_override = glass
		for low: Array in [[0.4, 0.8], [2.4, 0.6]]:
			_block(self, Vector3(middle.x, low[0], middle.y), Vector3(1.0, low[1], 0.14) if across else Vector3(0.14, low[1], 1.0), Color("#6d655a"))
	for entry in stage.lights:
		var bulb := OmniLight3D.new()
		bulb.position = entry.at
		bulb.light_color = Color("#e29a4e")
		bulb.light_energy = 0.75
		bulb.omni_range = 5.5
		add_child(bulb)
		_lights.append(bulb)
	for i in range(stage.furniture.size()):
		var piece := Node3D.new()
		piece.position = stage.furniture[i].at
		add_child(piece)
		_block(piece, Vector3(0, 0.55 + 0.3 * (i % 2), 0), Vector3(1.0, 1.1 + 0.6 * (i % 2), 0.5), Color("#5b4632"))
		_furniture.append(piece)
	for chair in stage.chairs:
		_block(self, chair.at + Vector3(0, 0.24, 0), Vector3(0.5, 0.48, 0.5), Color("#6b5238"), false)
		_block(self, chair.at + Vector3(0, 0.75, 0) - (chair.face as Vector3) * 0.24, Vector3(0.5, 0.6, 0.08), Color("#6b5238"), false)
	for hide in stage.hides:
		var out: Vector3 = ((hide.front as Vector3) - hide.at).normalized()
		_block(self, hide.at + Vector3(0, 1.05, 0) - out * 0.45, Vector3(1.1, 2.1, 0.08) if absf(out.z) > 0.7 else Vector3(0.9, 2.1, 0.9) * 0.1, Color("#3c4a45"), false)
		for turn: float in [1.0, -1.0]:
			_block(self, hide.at + Vector3(0, 1.05, 0) + out.cross(Vector3.UP) * 0.5 * turn, Vector3(0.12, 2.1, 0.7), Color("#3c4a45"), false)
	for i in range(stage.own.size()):
		var thing := Node3D.new()
		thing.position = (stage.own[i].at as Vector3) + Vector3(0, 0.12, 0)
		add_child(thing)
		_block(thing, Vector3.ZERO, Vector3(0.26, 0.2, 0.18), Color("#a8763a"), false)
		_own.append(thing)
	_block(self, stage.lair + Vector3(0, 0.02, 0), Vector3(2.2, 0.05, 1.6), Color("#1d1512"), false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in range(46):
		var at := Vector3(rng.randf_range(-20, 32), 0, rng.randf_range(-20, 20))
		if stage.YARD.has_point(Vector2(at.x, at.z)):
			continue
		_block(self, at + Vector3(0, 4, 0), Vector3(0.45, 8, 0.45), Color("#241f1a"))


func _window_middle(window: Dictionary) -> Vector2:
	return Stage.flat(((window.inside as Vector3) + window.outside) / 2.0)


## Corta a parede nos vãos das janelas.
func _build_wall_with_windows(from: Vector2, to: Vector2) -> void:
	var cuts: Array[float] = []
	var way := (to - from).normalized()
	for window in stage.windows:
		var middle := _window_middle(window)
		if Geometry2D.get_closest_point_to_segment(middle, from, to).distance_to(middle) < 0.4:
			cuts.append(from.distance_to(middle))
	cuts.sort()
	var at := 0.0
	for cut in cuts:
		_build_wall(from + way * at, from + way * (cut - 0.5))
		at = cut + 0.5
	_build_wall(from + way * at, to)


func _build_wall(from: Vector2, to: Vector2) -> void:
	var middle := (from + to) / 2.0
	var length := from.distance_to(to)
	if length < 0.05:
		return
	var size := Vector3(length + 0.12, 2.7, 0.14) if absf(to.x - from.x) > 0.1 else Vector3(0.14, 2.7, length + 0.12)
	_block(self, Vector3(middle.x, 1.35, middle.y), size, Color("#6d655a") if middle.x < 7.0 else Color("#4e3f31"))


func _build_door(door: Dictionary) -> void:
	var hinge := Node3D.new()
	var along := Vector3(door.along.x, 0, door.along.y)
	hinge.position = (door.at as Vector3) - along * Stage.DOOR_WIDTH / 2.0
	hinge.rotation.y = _door_yaw(door) + (1.75 if door.open else 0.0)
	add_child(hinge)
	_block(hinge, Vector3(Stage.DOOR_WIDTH / 2.0, 1.05, 0), Vector3(Stage.DOOR_WIDTH, 2.1, 0.06), Color("#7a5a3a"))
	_block(self, (door.at as Vector3) + Vector3(0, 2.4, 0), Vector3(Stage.DOOR_WIDTH, 0.6, 0.14) if absf(along.x) > 0.5 else Vector3(0.14, 0.6, Stage.DOOR_WIDTH), Color("#6d655a"))
	_doors.append(hinge)


func _build_player() -> void:
	body = CharacterBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = CapsuleShape3D.new()
	(shape.shape as CapsuleShape3D).radius = 0.3
	(shape.shape as CapsuleShape3D).height = 1.75
	shape.position.y = 0.9
	body.add_child(shape)
	add_child(body)
	camera = Camera3D.new()
	camera.position.y = EYE
	camera.fov = 74
	body.add_child(camera)
	lamp = SpotLight3D.new()
	lamp.position = Vector3(0.18, -0.15, 0)
	lamp.light_color = Color("#fff0d8")
	lamp.light_energy = 7.0
	lamp.spot_range = 22.0
	lamp.spot_angle = 32.0
	lamp.spot_angle_attenuation = 1.8
	lamp.shadow_enabled = true
	camera.add_child(lamp)
	_partner_body = Node3D.new()
	add_child(_partner_body)
	_block(_partner_body, Vector3(0, 0.9, 0), Vector3(0.45, 1.8, 0.3), Color("#51606e"), false)
	var torch := SpotLight3D.new()
	torch.position = Vector3(0.2, 1.4, -0.2)
	torch.light_energy = 3.5
	torch.spot_range = 14.0
	torch.spot_angle = 24.0
	_partner_body.add_child(torch)


func _build_ghost() -> void:
	ghost = Node3D.new()
	add_child(ghost)
	var model := HeroModel.load_model("characters/vengeful_ghost")
	if model != null and HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 1.88, Vector3.ZERO):
		ghost.add_child(model)
		clips.bind(model, "ghost", [&"idle_guard", &"walk", &"run"])
