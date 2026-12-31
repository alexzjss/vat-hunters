## Área de teste do fantasma, em blocos. Fora do menu: abra a cena direto.
##   godot --path game res://scenes/ai_lab.tscn                      sozinho
##   godot --path game res://scenes/ai_lab.tscn -- --host            dupla, anfitrião
##   godot --path game res://scenes/ai_lab.tscn -- --join 127.0.0.1  dupla, convidado
## Com --auto o jogador também é de mentira.
extends Node3D

const Stage := preload("res://scripts/ai/lab/lab_stage.gd")
const Ghost := preload("res://scripts/ai/profiles/ghost.gd")
const Director := preload("res://scripts/ai/hunt_director.gd")
const Brain := preload("res://scripts/ai/creature_brain.gd")
const Captivity := preload("res://scripts/ai/captivity.gd")
const Sync := preload("res://scripts/ai/hunt_sync.gd")
const Bot := preload("res://scripts/ai/lab/lab_bot.gd")
const CreatureView := preload("res://scripts/ai/creature_view.gd")
const GrabHands := preload("res://scripts/ai/grab_hands.gd")
const MemoryWorld := preload("res://scripts/ai/memory_world.gd")
const Audio := preload("res://scripts/case_audio.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const CharacterAnimator := preload("res://scripts/character_animator.gd")
const LabPanel := preload("res://scripts/ai/lab/lab_panel.gd")

const BARN_MIDDLE := Vector3(17, 0, -1)

const PORT := 7788
const EYE := 1.65
const WALK := 4.1
const RUN := 6.15
const SNEAK := 1.8
const REACH := 1.9
const START := Vector3(-3, 0, 8)
const SALT := 6
## Sons dele, de tools/gerar_audio_fantasma.py: arquivo, volume (dB) e tom. Os que
## começam com "/" são do jogo.
const SOUNDS := {
	&"slam": ["slam", 4.0, 1.0], &"creak": ["/creak", 0.0, 1.0], &"drag": ["drag", 2.0, 1.0], &"wood": ["/knock", -4.0, 1.2],
	&"flame": ["breath_curious", -2.0, 1.5], &"voice": ["breath_afraid", 0.0, 0.8], &"hand": ["hand", 4.0, 1.0], &"touch": ["hand", -3.0, 0.8],
	&"chair": ["/creak", -4.0, 1.4], &"rattle": ["/iron", -4.0, 0.7], &"rage": ["scream", 5.0, 1.0], &"warn": ["warn", 4.0, 1.0],
	&"swing": ["swing", 4.0, 1.0], &"body": ["body", 3.0, 1.0], &"knock": ["knock", 5.0, 1.0], &"gust": ["gust", 6.0, 1.0],
	&"bulb": ["bulb", -8.0, 1.0], &"grab": ["grab", 6.0, 1.0], &"salt": ["hurt_salt", 5.0, 1.0], &"iron": ["hurt_iron", 5.0, 1.0],
	&"release": ["release", 6.0, 1.0], &"breath": ["breath_curious", 2.0, 0.9],
	&"nudge": ["/creak", -6.0, 0.8],
}
## Cada parte do banimento com o seu som, no momento em que começa.
const ENDING_SOUNDS := {&"banish_held": &"iron", &"banish_resist": &"rage", &"banish_dissolve": &"release"}
## Cor do bloco -> [textura, repetições por metro, clareamento].
const LOOKS := {
	"6d655aff": ["farm_plaster", 0.45, 0.3], "4e3f31ff": ["farm_wood", 0.6, 0.35], "7a5a3aff": ["farm_wood", 0.9, 0.3],
	"4a3d31ff": ["farm_floor", 0.55, 0.45], "3a332aff": ["farm_floor", 0.55, 0.3], "3b3630ff": ["farm_wood", 0.5, 0.2],
	"2c261fff": ["farm_wood", 0.5, 0.2], "54483aff": ["farm_wood", 0.7, 0.35], "3c4a45ff": ["farm_wood", 0.9, 0.35],
	"2b2a26ff": ["forest_floor", 0.35, 0.35], "241f1aff": ["bark", 0.5, 0.3],
}
## Móveis do jogo no lugar dos blocos: modelo e altura.
const FURNITURE := [["wooden_bookshelf_worn", 1.9], ["GothicCabinet_01", 1.9], ["barrel_stove", 1.0]]
const VOICES := ["breath_curious", "breath_irritated", "breath_furious", "breath_afraid"]

var stage := Stage.new()
var director := Director.new()
var sync := Sync.new()
var hands := GrabHands.new()
var memory := MemoryWorld.new()
var me: Dictionary
var partner: Bot
## No automático o jogador também é de mentira, para gravar e testar.
var auto: Bot
var night := 1
var panel: LabPanel
var body: CharacterBody3D
var camera: Camera3D
var lamp: SpotLight3D
var ghost: CreatureView

var _doors: Array[Node3D] = []
var _lights: Array[OmniLight3D] = []
var _furniture: Array[Node3D] = []
var _own: Array[Node3D] = []
var _loose: Array[Node3D] = []
var _people: Dictionary = {}
var _bodies: Dictionary = {}
## Figura -> CharacterAnimator do modelo do caçador dentro dela.
var _animators: Dictionary = {}
var _streams: Dictionary = {}
var _materials: Dictionary = {}
var _flicker := 0.0
var _last_state := -1
var _last_clip := &""
var _voice_wait := 3.0
var _step := 0
var _dark_left := 0.0
var _hum: AudioStreamPlayer
var _rescuing := false
## Só para o rosto não virar um borrão preto no agarrão.
var _grab_light: OmniLight3D
var _env: Environment


func _ready() -> void:
	Audio.ensure_buses()
	_build_place()
	_build_player()
	_build_ghost()
	var args := OS.get_cmdline_user_args()
	director.setup(Ghost.new(), stage, randi())
	sync.name = "HuntSync"
	add_child(sync)
	var id := _open_network(args)
	me = Sync.new_prey(id, START)
	if "--auto" in args:
		auto = Bot.new(id, START, director, 11)
		me = auto.prey
		auto.sync = sync
		sync.cue.connect(auto.hears)
	body.position = me.at
	director.hunters.append(me)
	partner = Bot.new(2, START + Vector3(2, 0, 0), director, 12)
	sync.salt[id] = SALT
	stage.changed.connect(_on_stage_changed)
	sync.cue.connect(_play)
	sync.event.connect(_on_event)
	sync.setup(director, stage)
	panel = LabPanel.new()
	panel.lab = self
	add_child(panel)
	memory.setup(self, _env)
	if sync.is_host() and not "--host" in args:
		begin()
	elif sync.is_host():
		panel.say("À espera do parceiro na porta %d" % PORT)
	if auto == null and DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _open_network(args: PackedStringArray) -> int:
	if not "--host" in args and not "--join" in args:
		return 1
	var peer := ENetMultiplayerPeer.new()
	if "--host" in args:
		if peer.create_server(PORT, 1) != OK:
			push_error("Porta %d ocupada" % PORT)
	else:
		var at := args.find("--join") + 1
		var address := args[at] if at < args.size() and not args[at].begins_with("--") else "127.0.0.1"
		peer.create_client(address, PORT)
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(func(other: int) -> void:
		if multiplayer.is_server():
			director.hunters.append(Sync.new_prey(other, START + Vector3(1.5, 0, 0)))
			sync.salt[other] = SALT
			if night_running():
				director.party_changed()
			else:
				begin())
	multiplayer.peer_disconnected.connect(func(other: int) -> void:
		for prey in director.hunters.duplicate():
			if prey.id == other:
				director.hunters.erase(prey)
		if multiplayer.is_server():
			director.party_changed()
		panel.say("O parceiro saiu."))
	return peer.get_unique_id()


func begin() -> void:
	director.begin(night, {}, [{"id": "gaveta", "side": "creature", "tool": "emf", "place": Vector3(4, 0, -3)}])
	for i in range(stage.lights.size()):
		stage.set_light(i, true)


func night_running() -> bool:
	return director.clock > 0.0 and not director.over


func next_night() -> void:
	director.import_memory(director.export_memory())
	night += 1
	for prey in director.hunters:
		prey.merge({"health": 100, "free": true, "held": false, "hidden": -1, "at": START}, true)
		sync.salt[prey.id] = SALT
		sync._all(sync._place.bind(prey.id, START), &"_place", [prey.id, START])
	begin()


# --- laço ---

func _physics_process(delta: float) -> void:
	if auto != null:
		if sync.is_host() or sync.online():
			auto.tick(delta)
		body.position = Vector3(me.at.x, _floor(me.at), me.at.z)
		var ahead: Vector3 = me.ahead
		body.rotation.y = lerp_angle(body.rotation.y, atan2(-ahead.x, -ahead.z), minf(1.0, delta * 6.0))
		if me.free:
			camera.rotation.x = lerp_angle(camera.rotation.x, atan2(ahead.y, Vector2(ahead.x, ahead.z).length()), minf(1.0, delta * 6.0))
	else:
		_move_player(delta)
	if partner.prey in director.hunters:
		partner.tick(delta)
	for i in range(stage.own.size()):
		for prey in director.hunters:
			if stage.own[i].holder == prey.id:
				stage.own[i].at = prey.at
	sync.tick(delta)
	if sync.online():
		sync.send_pose(me)


## Preso anda na lembrança; agarrado ou fora até amanhecer, não anda.
func _can_walk() -> bool:
	if me.hidden >= 0 or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED or sync.view.over:
		return false
	return me.free or held_phase() == Captivity.Phase.MEMORY


func held_phase() -> int:
	return sync.view.held[me.id][0] if sync.view.held.has(me.id) else -1


func _move_player(delta: float) -> void:
	var way := Input.get_vector("move_left", "move_right", "move_forward", "move_back") if _can_walk() else Vector2.ZERO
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
		if thing.holder == me.id or (thing.at as Vector3).distance_to(me.at) < 1.3:
			me.touching = 0


# --- ações ---

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and auto == null:
		var loose_neck := 0.35 if held_phase() == Captivity.Phase.GRAB else 1.0
		body.rotation.y -= event.relative.x * 0.0024 * loose_neck
		camera.rotation.x = clampf(camera.rotation.x - event.relative.y * 0.0024 * loose_neck, -1.4, 1.4)
	if event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		elif event.button_index == MOUSE_BUTTON_LEFT:
			sync.ask(&"salt")
	if event.is_action_pressed("interact"):
		_interact()
	if event.is_action_released("interact") and _rescuing:
		_rescuing = false
		sync.ask(&"rescue", 0)
	if event.is_action_pressed("flashlight") and me.free:
		lamp.visible = not lamp.visible
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	match event.physical_keycode:
		KEY_ESCAPE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		KEY_TAB:
			panel.toggle()
		KEY_V:
			sync.ask(&"flash")
		KEY_R:
			sync.ask(&"rite")
		KEY_G:
			sync.ask(&"rite_done")
	if not sync.is_host():
		return
	match event.physical_keycode:
		KEY_1, KEY_2, KEY_3:
			director._advance(event.physical_keycode - KEY_0)
		KEY_N:
			next_night()
		KEY_P:
			toggle_partner()
		KEY_B:
			var door := _nearest(stage.doors)
			panel.say("Ele vai bater nesta porta." if director.knock(door) else "Fique junto de uma porta fechada, com ele livre.")
		KEY_L:
			director.gust(range(stage.doors.size()))
		KEY_C:
			director._on_struck(me.id)
		KEY_K:
			director.scares.silence_left = 0.0
			director.scares.gap_left = 0.0


func toggle_partner() -> void:
	if sync.online():
		return
	if partner.prey in director.hunters:
		director.hunters.erase(partner.prey)
	else:
		partner.prey.at = me.at
		director.hunters.append(partner.prey)
	director.party_changed()


func _nearest(list: Array, test := func(_one: Dictionary) -> bool: return true) -> int:
	var best := -1
	var gap := REACH
	for i in range(list.size()):
		var distance: float = (list[i].at as Vector3).distance_to(me.at)
		if distance < gap and test.call(list[i]):
			best = i
			gap = distance
	return best


## Corpo do parceiro ao alcance.
func body_near() -> bool:
	for peer: int in sync.view.held:
		var one: Array = sync.view.held[peer]
		if peer != me.id and one[0] == Captivity.Phase.MEMORY and (one[2] as Vector3).distance_to(me.at) < Captivity.RESCUE_REACH:
			return true
	return false


func _interact() -> void:
	if not me.free:
		return
	if me.hidden >= 0:
		sync.ask(&"leave")
		return
	if body_near():
		_rescuing = true
		sync.ask(&"rescue", 1)
		return
	if stage.own.any(func(thing: Dictionary) -> bool: return thing.holder == me.id):
		sync.ask(&"drop")
		return
	var own := _nearest(stage.own, func(one: Dictionary) -> bool: return one.holder == 0)
	var loose := _nearest(stage.loose, func(one: Dictionary) -> bool: return not one.get("taken", false) and not one.essential)
	var hide := _nearest(stage.hides)
	var door := _nearest(stage.doors)
	if own >= 0:
		sync.ask(&"take", own)
	elif loose >= 0:
		sync.ask(&"loose", loose)
	elif hide >= 0:
		sync.ask(&"hide", hide)
	elif door >= 0:
		sync.ask(&"door", door)
	elif stage.lair.distance_to(me.at) < 2.5:
		sync.ask(&"lair")


func _on_event(kind: StringName, peer: int, value: int) -> void:
	var mine: bool = peer == me.id
	match kind:
		&"act":
			panel.say("Ato %d" % value)
		&"wounded":
			if mine:
				panel.flash(Color(0.5, 0.0, 0.0, 0.55))
		&"captured":
			if mine:
				lamp.visible = false
				hands.start()
				panel.fade(true, Captivity.GRAB_SECONDS - 0.9, 0.8)
			else:
				panel.say("Seu parceiro sumiu.")
		&"entered":
			if mine:
				hands.stop()
				_hum.play()
				memory.enter()
				panel.fade(false)
				panel.say("Isto já aconteceu. Não deixe que ele veja você.")
		&"spotted":
			if mine:
				panel.flash(Color(0.75, 0.78, 0.8, 0.85))
		&"freed":
			if mine:
				_hum.stop()
				memory.leave()
				lamp.visible = true
				panel.flash(Color.BLACK)
				panel.say("Você acorda." if value == 1 else "Você acorda ferido, em outro lugar. Falta um sal.")
			elif value == 1:
				panel.say("Ele acordou.")
		&"expired":
			if mine:
				_hum.stop()
				memory.leave()
				panel.fade(true)
				panel.say("Você não volta esta noite. O parceiro segue sozinho.")
		&"echo":
			if mine:
				memory.reveal(value)
		&"placed":
			if mine:
				body.position = Vector3(me.at.x, _floor(me.at), me.at.z)
				if me.hidden >= 0:
					var out: Vector3 = stage.hides[me.hidden].front - stage.hides[me.hidden].at
					body.rotation.y = atan2(-out.x, -out.z)
					lamp.visible = false
		&"blackout":
			if mine:
				_dark_left = value / 1000.0
		&"flash":
			if mine:
				panel.flash(Color(0.95, 0.97, 1.0, 0.7))
				panel.say("O flash o pegou." if value == 1 else "O flash não pegou nada.")
		&"salt":
			if mine:
				panel.say("O sal acertou." if value == 1 else "O sal caiu no chão.")
		&"stuck":
			if mine:
				panel.say("Algo segura a porta do outro lado.")
		&"lost":
			memory.leave()
			panel.say("Noite perdida. N começa a próxima, e ele lembra de tudo.")
		&"banished":
			panel.say("Banido. N começa outra noite.")


# --- desenho ---

func _process(delta: float) -> void:
	_draw_people(delta)
	_draw_ghost(delta)
	_flicker += delta
	# A lanterna falha perto dele, vista ou não; nunca apaga de vez.
	var near := chill()
	lamp.light_energy = 7.0 * (1.0 - near * 0.6 * float(sin(_flicker * 31.0) + sin(_flicker * 17.0) > 0.7))
	var height := 1.15 if me.hidden >= 0 else EYE
	camera.position.y = lerpf(camera.position.y, height, minf(1.0, delta * 6.0))
	_grab_light.visible = held_phase() == Captivity.Phase.GRAB
	if held_phase() == Captivity.Phase.GRAB:
		_be_grabbed(delta)
	else:
		camera.position.x = lerpf(camera.position.x, 0.0, minf(1.0, delta * 6.0))
		camera.position.z = lerpf(camera.position.z, 0.0, minf(1.0, delta * 6.0))
		camera.rotation.z = lerpf(camera.rotation.z, 0.0, minf(1.0, delta * 6.0))
	memory.tick(delta, sync.view.held.get(me.id, []))
	_dark_left = maxf(0.0, _dark_left - delta)
	if _dark_left > 0.0:
		lamp.light_energy = 0.0


func chill() -> float:
	var cold := clampf(1.0 - (sync.view.at as Vector3).distance_to(me.at) / 9.0, 0.0, 1.0)
	for peer: int in sync.view.held:
		var one: Array = sync.view.held[peer]
		if peer != me.id and one[0] == Captivity.Phase.MEMORY:
			cold = maxf(cold, 1.0 - (one[2] as Vector3).distance_to(me.at) / 8.0)
	return cold


## O agarrão em 1ª pessoa: o corpo é virado e puxado para o rosto dele.
func _be_grabbed(delta: float) -> void:
	var toward: Vector3 = ghost.position - body.position
	body.rotation.y = lerp_angle(body.rotation.y, atan2(-toward.x, -toward.z), minf(1.0, delta * 9.0))
	var left: float = sync.view.held[me.id][1]
	var pull := smoothstep(0.0, 0.8, Captivity.GRAB_SECONDS - left)
	var face := ghost.face_at()
	hands.tick(delta, ghost, sync.view.held[me.id][1])
	var from := body.to_global(Vector3(0, EYE, 0))
	var away := Vector3(from.x - face.x, 0, from.z - face.z).normalized()
	# Para a um palmo do rosto; o rosto é que termina de chegar.
	camera.global_position = from.lerp(face + away * 0.52 + Vector3.UP * 0.02, pull) + Vector3.UP * sin(_flicker * 34.0) * 0.008
	# Olha entre o rosto e o peito, para as mãos entrarem no quadro.
	var look := face + Vector3.DOWN * 0.13 - camera.global_position
	camera.rotation.x = lerp_angle(camera.rotation.x, atan2(look.y, Vector2(look.x, look.z).length()), minf(1.0, delta * 8.0))
	camera.rotation.z = 0.1 * pull


func _draw_people(delta: float) -> void:
	for prey in director.hunters:
		if prey.id == me.id:
			continue
		if not _people.has(prey.id):
			_people[prey.id] = _build_person(prey.id)
		var figure: Node3D = _people[prey.id]
		figure.visible = prey.free and prey.hidden < 0
		var at := Vector3(prey.at.x, _floor(prey.at), prey.at.z)
		var before := figure.position
		figure.position = at if before.distance_to(at) > 2.5 else before.lerp(at, 0.3)
		var pace := minf(1.4, before.distance_to(figure.position) / maxf(delta, 0.001) / 3.0) if before.distance_to(at) <= 2.5 else 0.0
		(_animators[figure] as CharacterAnimator).update_hunter(delta, pace, 0.0, false, false)
		var ahead: Vector3 = prey.ahead
		figure.rotation.y = lerp_angle(figure.rotation.y, atan2(-ahead.x, -ahead.z), 0.3)
		(figure.get_node("Torch") as SpotLight3D).visible = prey.lit
	for peer: int in _people:
		if not director.hunters.any(func(prey: Dictionary) -> bool: return prey.id == peer):
			(_people[peer] as Node3D).hide()
	# O corpo escondido de quem está na lembrança.
	for peer: int in sync.view.held:
		var one: Array = sync.view.held[peer]
		if not _bodies.has(peer):
			_bodies[peer] = _build_body(peer)
		(_bodies[peer] as Node3D).position = one[2]
		# Caído de costas para a parede, virado para o meio do cômodo.
		var middle: Vector3 = BARN_MIDDLE if (one[2] as Vector3).x > 10.0 else Vector3.ZERO
		(_bodies[peer] as Node3D).rotation.y = atan2(one[2].x - middle.x, one[2].z - middle.z)
		(_animators[_bodies[peer]] as CharacterAnimator).update_hunter(delta, 0.0, 0.0, true, false)
		(_bodies[peer] as Node3D).visible = peer != me.id and one[0] == Captivity.Phase.MEMORY
	for peer: int in _bodies:
		if not sync.view.held.has(peer):
			(_bodies[peer] as Node3D).hide()


func _floor(at: Vector3) -> float:
	var query := PhysicsRayQueryParameters3D.create(Vector3(at.x, 1.0, at.z), Vector3(at.x, -0.6, at.z), 1, [body.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return 0.0 if hit.is_empty() else (hit.position as Vector3).y


func _draw_ghost(delta: float) -> void:
	var view: Dictionary = sync.view
	ghost.muted = memory.inside
	ghost.draw(view, delta)
	if view.state != _last_state:
		match int(view.state):
			Brain.State.GRAB:
				_play(&"grab", view.at)
			Brain.State.HURT:
				_play(&"iron" if view.clip == &"iron" else &"salt", view.at)
	_last_state = view.state
	if view.clip != _last_clip and view.state == Brain.State.BANISH and ENDING_SOUNDS.has(view.clip):
		_play(ENDING_SOUNDS[view.clip], view.at)
	_last_clip = view.clip
	# A voz muda com o humor. Perto, ouve-se mesmo sem vê-lo.
	_voice_wait -= delta
	if _voice_wait <= 0.0 and not view.over:
		_voice_wait = randf_range(5.0, 11.0)
		var near: float = (view.at as Vector3).distance_to(me.at)
		if view.state != Brain.State.AWAY and (view.shown and near < 14.0 or near < 5.0) and not view.state in [Brain.State.WARN, Brain.State.GRAB, Brain.State.HURT, Brain.State.ROAR, Brain.State.BANISH]:
			_sound(VOICES[view.mood], view.at, 0.0 if view.shown else -9.0, 1.0)


func _play(kind: StringName, at: Vector3) -> void:
	panel.heard(kind)
	# Na lembrança o mundo real não se ouve.
	if memory.inside:
		return
	if kind == &"steps":
		# Três passos: param junto com quem anda.
		for i in range(3):
			get_tree().create_timer(i * 0.55).timeout.connect(_sound.bind("step_%d" % (i + 1), at, 4.0, 1.0))
		return
	if not SOUNDS.has(kind):
		return
	var pitch: float = SOUNDS[kind][2]
	if kind == &"warn":
		# O ar puxado dura exatamente o aviso.
		pitch = 2.0 / maxf(director.profile.warning[sync.view.act - 1], 0.5)
	_sound(SOUNDS[kind][0], at, SOUNDS[kind][1], pitch)


func _sound(file: String, at: Vector3, volume: float, pitch: float) -> void:
	if not _streams.has(file):
		_streams[file] = Audio.clip("res://assets/audio/%s.ogg" % (file.trim_prefix("/") if file.begins_with("/") else "ghost/" + file))
	if _streams[file] == null or not is_inside_tree():
		return
	var voice := AudioStreamPlayer3D.new()
	voice.stream = _streams[file]
	voice.volume_db = volume
	voice.pitch_scale = pitch * randf_range(0.96, 1.04)
	voice.unit_size = 5.0
	voice.max_distance = 45.0
	voice.position = at + Vector3(0, 1.0, 0)
	add_child(voice)
	voice.finished.connect(voice.queue_free)
	voice.play()


func _on_stage_changed(kind: StringName, index: int) -> void:
	match kind:
		&"door":
			var door := stage.doors[index]
			var time := 0.12 if not door.open and door.held > 0.0 else 0.4
			create_tween().tween_property(_doors[index], "rotation:y", _door_yaw(door) + (1.75 if door.open else 0.0), time)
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
			_own[index].visible = stage.own[index].holder == 0
		&"loose":
			_loose[index].position = (stage.loose[index].at as Vector3) + Vector3(0, 0.15, 0)
			_loose[index].visible = not stage.loose[index].get("taken", false)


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
		if LOOKS.has(key):
			# Texturas da Fazenda, já creditadas; a cor do bloco tinge por cima.
			var look: Array = LOOKS[key]
			paint.albedo_color = color.lightened(look[2])
			paint.albedo_texture = _image(look[0] + "_albedo.jpg")
			paint.normal_texture = _image(look[0] + "_normal.jpg")
			paint.normal_enabled = paint.normal_texture != null
			paint.roughness_texture = _image(look[0] + "_roughness.jpg")
			paint.uv1_triplanar = true
			paint.uv1_world_triplanar = true
			paint.uv1_scale = Vector3.ONE * float(look[1])
			paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_materials[key] = paint
	return _materials[key]


func _image(file: String) -> Texture2D:
	var path := "res://assets/textures/" + file
	if ResourceLoader.exists(path) and (not FileAccess.file_exists(path) or DirAccess.dir_exists_absolute("res://.godot/imported")):
		return ResourceLoader.load(path)
	if not FileAccess.file_exists(path):
		return null
	var image := Image.load_from_file(path)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## De costas para a parede mais próxima do cômodo.
func _wall_yaw(at: Vector3) -> float:
	var room := stage.room_of(at)
	if room < 0:
		return 0.0
	var middle: Vector2 = (stage.rooms[room].rect as Rect2).get_center()
	var way := Vector2(middle.x - at.x, middle.y - at.z)
	return (0.0 if way.y > 0.0 else PI) if absf(way.y) > absf(way.x) else (PI / 2.0 if way.x > 0.0 else -PI / 2.0)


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
	_env = env
	add_child(world)
	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-42, 55, 0)
	moon.light_color = Color("#8fa6c0")
	moon.light_energy = 0.22
	moon.shadow_enabled = true
	moon.name = "Moon"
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
		var look: Array = FURNITURE[i % FURNITURE.size()]
		var model := HeroModel.load_model(look[0])
		if model != null and HeroModel.fit(model, _wall_yaw(stage.furniture[i].at), Vector3.AXIS_Y, look[1], Vector3.ZERO):
			piece.add_child(model)
			_block(piece, Vector3(0, look[1] / 2.0, 0), Vector3(0.7, look[1], 0.5), Color("#5b4632")).hide()
		else:
			_block(piece, Vector3(0, 0.55, 0), Vector3(1.0, 1.1, 0.5), Color("#5b4632"))
		_furniture.append(piece)
	for chair in stage.chairs:
		var model := HeroModel.load_model("painted_wooden_chair_01")
		var face: Vector3 = chair.face
		if model != null and HeroModel.fit(model, atan2(face.x, face.z), Vector3.AXIS_Y, 0.95, chair.at):
			add_child(model)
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
	for i in range(stage.loose.size()):
		var bag := Node3D.new()
		bag.position = (stage.loose[i].at as Vector3) + Vector3(0, 0.15, 0)
		add_child(bag)
		_block(bag, Vector3.ZERO, Vector3(0.28, 0.3, 0.2), Color("#8f3f2c") if stage.loose[i].essential else Color("#cfc8b8"), false)
		_loose.append(bag)
	# Degrau da varanda e rampa do celeiro: é onde se vê o pé assentar.
	_block(self, Vector3(-3, 0.06, 6.0), Vector3(3.4, 0.12, 1.6), Color("#54483a"))
	_block(self, Vector3(-3, 0.03, 7.0), Vector3(3.4, 0.06, 0.5), Color("#54483a"))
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
	_grab_light = OmniLight3D.new()
	_grab_light.position = Vector3(0.25, 0.3, 0.1)
	_grab_light.light_color = Color("#b9cbe0")
	_grab_light.light_energy = 0.35
	_grab_light.omni_range = 1.6
	camera.add_child(_grab_light)


func _dress(figure: Node3D, peer: int) -> void:
	var animator := CharacterAnimator.new()
	_animators[figure] = animator
	var model := HeroModel.load_model("characters/hunter_%d" % (1 if peer == 1 else 2))
	if model == null or not HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 1.82, Vector3.ZERO):
		_block(figure, Vector3(0, 0.9, 0), Vector3(0.45, 1.8, 0.3), Color("#51606e"), false)
		return
	figure.add_child(model)
	animator.bind(model)


func _build_person(peer: int) -> Node3D:
	var figure := Node3D.new()
	add_child(figure)
	_dress(figure, peer)
	var torch := SpotLight3D.new()
	torch.name = "Torch"
	torch.position = Vector3(0.2, 1.4, -0.2)
	torch.light_energy = 3.5
	torch.spot_range = 14.0
	torch.spot_angle = 24.0
	figure.add_child(torch)
	return figure


func _build_body(peer: int) -> Node3D:
	var figure := Node3D.new()
	add_child(figure)
	_dress(figure, peer)
	return figure


func _build_ghost() -> void:
	ghost = CreatureView.new()
	ghost.ground = _floor
	add_child(ghost)
	ghost.setup(Ghost.new(), "characters/vengeful_ghost", "ghost", 1.88)
	ghost.stepped.connect(func(at: Vector3) -> void:
		_step = (_step + 1) % 3
		if not memory.inside and at.distance_to(me.at) < 16.0:
			_sound("step_%d" % (_step + 1), at, 0.0 if sync.view.shown else -10.0, 1.0))
	camera.add_child(hands)
	hands.setup("characters/hunter_1")
	_hum = AudioStreamPlayer.new()
	var hum := Audio.clip("res://assets/audio/ghost/memory.ogg")
	if hum != null:
		hum = hum.duplicate()
		hum.loop = true
	_hum.stream = hum
	_hum.volume_db = -6.0
	add_child(_hum)
