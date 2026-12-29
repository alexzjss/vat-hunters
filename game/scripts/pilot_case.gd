extends Node3D

const SoloRules := preload("res://scripts/cases/solo_rules.gd")
const Difficulty := preload("res://scripts/cases/difficulty.gd")
const Arrival := preload("res://scripts/cinematics/arrival.gd")
const ArrivalLines := preload("res://scripts/cinematics/arrival_lines.gd")
const AtmospherePost := preload("res://scripts/atmosphere_post.gd")
const ShotgunAmmo := preload("res://scripts/shotgun_ammo.gd")
const SpiritBurst := preload("res://scripts/spirit_burst.gd")
const Atmosphere := preload("res://scripts/farm_atmosphere.gd")

signal leave_requested

const Farm := preload("res://scripts/vale_frio.gd")
const FarmBase := preload("res://scripts/farm.gd")
const Hunter := preload("res://scripts/hunter.gd")
const Equipment := preload("res://scripts/equipment_view.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const CharacterAnimator := preload("res://scripts/character_animator.gd")
const Audio := preload("res://scripts/case_audio.gd")
const GhostAI := preload("res://scripts/ghost_ai.gd")
const PilotUI := preload("res://scripts/pilot_ui.gd")
const DawnReturn := preload("res://scripts/cinematics/dawn_return.gd")
const Defeat := preload("res://scripts/cinematics/defeat.gd")
const Terrain := preload("res://scripts/farm_terrain.gd")
const MarkedText := preload("res://scripts/ui/marked_text.gd")
const SheetRules := preload("res://scripts/case_sheet_rules.gd")
const SaltCircle := preload("res://scripts/salt_circle.gd")
const TrunkCase := preload("res://scripts/trunk_case.gd")
const CASE_ID := "case_01_peao_sem_nome"
const CASE_TITLE := "O Peão Sem Nome"
const CASE_LOCATION := "Fazenda Vale Frio"
## Meio-ângulo do que conta como encarar; fora dele o vulto fica na periferia.
const SIGHT_ANGLE := 16.0
## Passada e salto máximo (acima disso é teleporte, sem pegada).
const STRIDE := 0.7
const STRIDE_BREAK := 2.5
## Alcance dos sinais de fundo: sem a entidade por perto, nada acontece.
const WHISPER_RANGE := 22.0
const RADIO_RANGE := 14.0
const LURKING_COLD := 3
## Alcance do barulho (m) por velocidade do caçador (m/s) e do tiro.
const NOISE_SPEEDS := [[5.0, 18.0], [2.5, 8.0], [0.3, 2.5]]
const NOISE_SHOT := 45.0
const NOISE_SAMPLE := 0.25
const SpiritTracks := preload("res://scripts/spirit_tracks.gd")
const LOADOUT_LIMIT := 3
const ITEM_LABELS := ["leitor EMF", "espingarda", "barra de ferro", "sal ritual", "gasolina e isqueiro", "lanterna"]
const ITEM_HINTS := [
	"Mede a atividade e o frio da aparição",
	"Sal de rocha, dispersa a aparição por pouco tempo",
	"Ferro frio, curto alcance, sem munição",
	"Ritual na cova; longe dela, risca um círculo que a aparição não cruza",
	"Necessária para queimar os ossos",
	"Ilumina a névoa; a aparição odeia o feixe",
]
const TRUNK_SHELLS_START := 24
const SHELLS_MAX := 6
## Sorteio por partida: cartuchos a mais ou a menos na maleta e pontos de partida da aparição.
const SHELLS_SPREAD := 4
const GHOST_STARTS: Array[Vector3] = [
	Vector3(-8, 1.2, -9), Vector3(-12.9, 1.2, -3.4), Vector3(-3.1, 1.2, -3.4), Vector3(-31.0, 1.2, -1.0), Vector3(19.0, 1.2, -4.0),
]
const HORROR_FIRST_SECONDS := 45.0
const STAGE_TITLES := ["Quem era?", "Como morreu?", "Onde está?"]
## Avisos de etapa dizem só o que aconteceu no mundo; concluir é com os jogadores.
const STAGE_OPENED := [
	"A porteira do curral se abriu.",
	"A porteira do bosque se abriu.",
	"O dossiê está completo.",
]
## Nove provas, três por etapa, na ordem de Farm.proof_points(). "key" provoca um susto.
const PROOFS := [
	{"name": "folha de pagamento", "hand": "ledger", "key": false,
		"text": "Casarão — folha de pagamento: Safra de 1978. E. Moreira, tropeiro: pago. B. Salgado, ferrador: pago. T. Arruda, peão e guarda-livros: nome riscado com força, sem data de saída. Na margem: “Salgado pregou meia-ferradura no salto esquerdo do Arruda. Descontar.”"},
	{"name": "retrato rasgado", "hand": "note", "key": false,
		"text": "Alojamento — retrato dos peões: Três homens, um deles com o rosto recortado. No verso: “Elias, de lenço vermelho. Bento, com a pena de gaio. O terceiro é o Tomé.”"},
	{"name": "carta sem envio", "hand": "note", "key": true,
		"text": "Poço — carta nunca enviada: “Irmã, o livro verdadeiro está comigo. Se vierem me procurar, diga que sou o da sempre-viva no chapéu, como sempre. — T.”"},
	{"name": "recibo rasgado", "hand": "print", "key": false,
		"text": "Celeiro — recibo VF-17 rasgado: Safra paga duas vezes. Assina S. Hargrove. Rabisco no verso: “O T. refez as contas. Rourke resolve antes da geada.”"},
	{"name": "marcas de arrasto", "key": false,
		"text": "Atrás do celeiro — terra congelada: Dois sulcos de calcanhar começam na soleira do celeiro e somem entre as árvores do bosque."},
	{"name": "relógio parado", "hand": "rough", "key": true,
		"text": "Oficina — relógio e bilhete do ferrador: Ponteiros parados às 3h07, vidro partido. No bilhete: “O gerador apagou à 1h15. O capataz trouxe o relho: cabo com um R, manchado. O patrão só volta no trem das 23h40 de sábado.”"},
	{"name": "livro do coveiro", "hand": "sexton", "key": false,
		"text": "Capela — livro do coveiro: Semana de 14·XI·1978, sem nome nem número: “Terra aberta de noite. Não fui eu. A patroa pagou para eu não perguntar.”"},
	{"name": "diário de Margaret", "hand": "diary", "key": true,
		"text": "Capela — diário de Margaret: “Rourke diz que ele foi embora. Não o deixei sem chão: deitei-o onde o sino da capela ainda alcança.” Assinado: Margaret Hargrove."},
	{"name": "observação das lápides", "key": false,
		"text": "Cemitério — as lápides: Seis lápides em duas filas. A capela fica a leste. Nenhuma traz o nome dele."},
]
## Outros papéis pelo vale, de várias formas: completam o que os nove deixam em
## aberto. Não travam etapa e não provocam sustos; a ficha é que os cobra.
## Na ordem de Farm.extra_points(); o documento é PROOFS.size() + posição.
const EXTRAS := [
	{"name": "passagem de ônibus", "hand": "print",
		"text": "Alojamento — passagem sobre o banco: Expresso do Vale, 10·XI·1978, poltrona 12. Passageiro: E. Moreira. Só ida. Carimbada: embarcou."},
	{"name": "carta do ferrador", "hand": "rough",
		"text": "Oficina — carta não postada, 3 de dezembro de 1978: “Mãe, estou vivo e inteiro. Desde aquela noite não durmo lá. Dos três do alojamento, um foi embora antes e um não saiu. Bento.”"},
	{"name": "conta talhada",
		"text": "Alojamento — talhado a canivete na parede: T.A. conta certo. Colhidas: 412 sacas. No livro do patrão: 206."},
	{"name": "telegrama", "hand": "print",
		"text": "Casarão — telegrama, 13·XI·1978: ROURKE. CONTADOR SABE DAS SACAS. RESOLVA ANTES DE SABADO. SILAS."},
	{"name": "bilhete amassado", "hand": "note",
		"text": "Celeiro — bilhete amassado: “Rourke quer o livro. Entrego a cópia e guardo o livro verdadeiro. Se eu não voltar até as três, foi ele.”"},
	{"name": "caderneta do boticário", "hand": "ledger",
		"text": "Estábulo — caderneta do boticário, 14·XI: “Capataz Rourke, corte fundo na mão direita e manchas no cabo do relho. Disse que foi arame. Pago pela fazenda.”"},
	{"name": "recado da cozinheira", "hand": "rough",
		"text": "Capela — recado da cozinheira: “A patroa pede sempre-vivas toda semana e não diz para quem. Sai sozinha quando o sino toca.”"},
	{"name": "folha do missal", "hand": "diary",
		"text": "Cemitério — folha solta de missal, à margem: “Para o que ficou sem nome na pedra: a semana em que a geada veio. M.”"},
	{"name": "lista do armazém", "hand": "print",
		"text": "Casarão — lista do armazém: Querosene, fumo, sal grosso, duas arrobas de café. Fiado em nome de Dona Cida até o fim do mês."},
	{"name": "almanaque", "hand": "print",
		"text": "Alojamento — almanaque de 1978, novembro: Lua cheia dia 14. Época de podar. Anotado a lápis: “comprar botas 41”."},
]
const DOCUMENTS := 19
const FIRST_GRAVE_TARGET := 9
const TRUNK_TARGET := 15
const GRAVE_LOCKED := "Faltam provas para saber qual cova abrir."
const WRONG_GRAVE := "Cova errada. O sal se perdeu na terra — e ele sentiu."
const RITUAL_PROMPTS := ["Segure [E] para cavar", "[%d] + segure [E/Clique] para salgar", "[%d] + segure [E/Clique] para queimar"]
const RITUAL_LOG := [
	"As provas estão reunidas. A cova é escolha de vocês.",
	"O frio sobe da cova. Salguem os ossos.",
	"O frio atravessa o sal. Queimem os ossos.",
	"Os ossos queimam. Não deixem a aparição alcançar o fogo.",
]
const FIRE_OUT := "O fogo se apagou. Acendam de novo."
## Segundos segurando o botão em cada passo: cavar, salgar, acender.
const RITE_SECONDS := [4.0, 3.0, 2.0]
const RITE_REACH := 3.6
const BURN_SECONDS := 45.0
const BURN_PENALTY := 10.0
const SIEGE_DISTANCE := 11.0
const SIEGE_SPEED := 1.7
const SIEGE_FIRST := 3.0
const SIEGE_REST := 4.0
const SALT_STOCK := 3
const CIRCLE_SECONDS := 12.0
const CIRCLE_RADIUS := 2.0
const VICTORY := "Fantasma banido. A geada cedeu."
const VICTORY_HOOK := "O selo VF-17 aparece em registros de outros três vales."
const DEFEAT := "Os dois caçadores caíram. A geada não cedeu."
const DEFEAT_SOLO := "O caçador caiu. A geada não cedeu."
const SECOND_WIND_NOTICE := SoloRules.SECOND_WIND_NOTICE
## Pausa depois de um erro, para a ficha não virar tentativa e erro.
const SHEET_COOLDOWN := 30.0
const SHEET_WRONG := "Algo não fecha. E ele ouviu."
const REVIVE_SECONDS := 2.5
const REVIVE_DISTANCE := 2.3
const SILENT_DB := -80.0
const EARLY_STALKING_RANGE := 7.0
const LATE_STALKING_RANGE := 18.0
const GHOST_EYE_HEIGHT := 1.2
const GHOST_WINDUP_RANGE := 3.2
const GHOST_WINDUP_SECONDS := 0.34
const GHOST_STRIKE_SECONDS := 0.56
const GUEST_SHOT_GRACE_MS := 250

class GhostPositionSample:
	var at: Vector3
	var timestamp_ms: int

	func _init(position: Vector3, time_ms: int) -> void:
		at = position
		timestamp_ms = time_ms

var peer_ids: PackedInt32Array
var case_seed := 0
var difficulty := Difficulty.CACADA
## Doses de sal que a maleta entrega (sorteio; 2 na Investigação, 1 no Pesadelo).
var salt_stock := 1
var hunters: Dictionary = {}
var health: Dictionary = {}
var supplies: Dictionary = {}
var loadout: Dictionary = {}
var trunk_shells := TRUNK_SHELLS_START
var trunk_case: TrunkCase
var targets: Array = []
var intro_left := 0.0
var short_arrival := false
var arrival: Arrival
var _arrival_votes: Dictionary = {}
var horror_clock := 0.0
var car_flicker_left := 0.0
var tracks: SpiritTracks
var _stride_from := Vector3.ZERO
var _stride_side := 1
var _noise_clock := 0.0
var _noise_from := {}
var _noise := {}
var horror_sound: AudioStreamPlayer3D
var revive_time: Dictionary = {}
var cooldown: Dictionary = {}
## Posição dos cartuchos do bolso dentro de supplies.
var ammo_pocket := 3
var targets_checked := [false, false, false, false, false, false, false, false, false,
	false, false, false, false, false, false, false, false, false, false]
var grave_stage := 0
## Palavras grifadas por documento; é da dupla e quem guarda é o anfitrião.
var marks: Dictionary = {}
## Ficha do caso: respostas escolhidas e etapas já conferidas, iguais para a dupla.
var answers: Dictionary = {}
var solved: Array = [false, false, false]
var sheet_cooldown := 0.0
var outcome := 0
var banished_for := 0.0
var ghost_dispersed := false
var ghost: Node3D
var ghost_spawn := Vector3(-8, 1.2, -9)
## Aparições roteirizadas do Vale Frio: vulto parado por alguns segundos.
var moments_enabled := true
var moment_left := 0.0
var _regions_seen: Array[int] = []
var farm: FarmBase
## Mesma fazenda, tipada como Vale Frio.
var vale: Farm
var local_hunter: Hunter
var kit := 1
var ghost_ai := GhostAI.new()
var pose_timer := 0.0
var pose_sync_enabled := true
var ghost_timer := 0.0
var attack_timer := 0.0
var ghost_animator := CharacterAnimator.new()
var _ghost_motion := Vector3.ZERO
var _ghost_snapshot := Vector3.ZERO
var _ghost_shot_history: Array[GhostPositionSample] = []
var _ghost_visual_at := Vector3.ZERO
var _ghost_visual_speed := 0.0
var _ghost_pose := CharacterAnimator.GhostPose.FLOAT
var _ghost_phase_left := 0.0
var _ghost_attack_target := 0
var holding_revive := false
## Passos do ritual em andamento, por caçador (só no anfitrião).
var rite_time: Dictionary = {}
var holding_rite := false
var rite_elapsed := 0.0
var _rite_stage := 0
## Os testes zeram para pular a espera.
var hold_scale := 1.0
var burn_seconds := BURN_SECONDS
var burn_left := 0.0
var siege_wait := 0.0
var _fire_lit_by := 0
var circle_at := Vector3.ZERO
var circle_left := 0.0
var _circle: SaltCircle
var _ritual_animation_slot := 0
var _ritual_animation_stock := 0
var _ritual_animation_wait := 0.0
var revive_elapsed := 0.0
var second_wind := true
var notice := ""
var notice_time := 0.0
var emf_sound: AudioStreamPlayer
var emf_whistle: AudioStreamPlayer
var ghost_sound: AudioStreamPlayer3D
var music_exploration: AudioStreamPlayer
var music_chase: AudioStreamPlayer
var music_banish: AudioStreamPlayer
var emf_level := 1
var _music_level := 1.0
var _duck_db := 0.0
var _duck_recovery := 0.0
var _chase_mix := 0.0
var _score_mix := 1.0
var _played_banish := false
var whisper_cooldown := 0.0
var atmosphere_post: AtmospherePost
var dawn: DawnReturn
## Preenchidos por quem abre o caso: decidem a versão da volta.
var solved_before := false
var falls := 0
var _dawn_votes: Dictionary = {}
var _dawn_over := false
var _defeat_played := false
var departure_started := false
var flicker_phase := 0.0
var hud: PilotUI
var _recorded_clues: Array = []

var action: Label
var journal: Label
var journal_panel: PanelContainer
var pause_menu: PanelContainer
var finish: PanelContainer
var finish_message: Label


func _ready() -> void:
	Audio.ensure_buses()
	_music_level = Audio.get_bus_linear(&"Music")
	vale = Farm.new()
	_roll_night()
	vale.case_seed = case_seed
	farm = vale
	add_child(farm)
	trunk_case = TrunkCase.new()
	farm.add_child(trunk_case)
	trunk_case.build(farm._material(Color("#4a4d3c"), "metal"))
	targets = vale.proof_points()
	for marker in vale.graves:
		targets.append(marker + Vector3(0, 0.66, 0.24))
	targets.append(Farm.TRUNK)
	targets.append_array(vale.extra_points())
	ghost_ai.cover = vale.region_cover(1)
	ghost_spawn = Farm.grounded(ghost_spawn)
	ghost = Node3D.new()
	ghost.name = "Ghost"
	ghost.position = ghost_spawn
	_ghost_snapshot = ghost_spawn
	_ghost_visual_at = ghost_spawn
	add_child(ghost)
	ghost.hide()
	_build_ghost_visual()
	tracks = SpiritTracks.new()
	add_child(tracks)
	_stride_from = ghost_spawn
	ghost_sound = Audio.spatial(ghost, Audio.clip("res://assets/audio/ghost.ogg"), -4.0, 22.0,
		Vector3.ZERO, &"Ghost", 0.0, 5.5)
	emf_sound = _audio_player("emf", &"SFX", SILENT_DB)
	emf_whistle = _audio_player("emf_whistle", &"SFX", SILENT_DB, true)
	music_exploration = _audio_player("music_exploration", &"Music", -16.0, true)
	music_chase = _audio_player("music_chase", &"Music", SILENT_DB, true)
	music_banish = _audio_player("music_banish", &"Music", -6.0)
	for track: AudioStreamPlayer in [music_exploration, music_chase]:
		if track.stream != null:
			track.play()
	for i in range(peer_ids.size()):
		var id := peer_ids[i]
		var hunter := Hunter.new()
		hunter.name = "Hunter_%d" % id
		hunter.is_local = id == multiplayer.get_unique_id()
		hunter.avatar_asset = "characters/hunter_%d" % (i + 1)
		hunter.position = Farm.grounded(Vector3(i * 1.4, 0.05, 13.4))
		hunters[id] = hunter
		health[id] = 100
		supplies[id] = [0, 0, 0, 0]
		loadout[id] = []
		cooldown[id] = 0.0
		add_child(hunter)
		hunter.weapon_fired.connect(_duck_music.bind(hunter))
		if hunter.is_local:
			local_hunter = hunter
	kit = 0
	_build_hud()
	hud.use_trunk_guide(_loadout_limit())
	_build_horror_nodes()
	horror_clock = HORROR_FIRST_SECONDS
	_start_arrival()
	farm.flicker_radio(-2.0, 1.12)
	_show_notice(_opening_notice())
	_sync_cursor()
	_sync_hands()


func _build_horror_nodes() -> void:
	horror_sound = Audio.spatial(self, Audio.clip("res://assets/audio/ghost.ogg"), -2.0, 20.0,
		Vector3.ZERO, &"Ghost", 0.0, 5.5)


func _opening_notice() -> String:
	var radio: String = ArrivalLines.WALKIE + " " if _solo() else ""
	return radio + "Vale Frio. Outra noite de geada. Peguem até %d itens na maleta e comecem pelo casarão." % _loadout_limit()


## A chegada em primeira pessoa. O carro parado e os corpos ficam fora de cena enquanto dura.
func _start_arrival() -> void:
	arrival = Arrival.new()
	add_child(arrival)
	var seat := 0 if multiplayer.get_unique_id() == peer_ids[0] else 1
	arrival.build(short_arrival, seat, not _solo())
	if arrival.model != null:
		farm._add_pentagram(arrival.model)
	arrival.skip.held.connect(_on_arrival_skip)
	intro_left = arrival.duration()
	_show_parked(false)
	farm.flicker_radio(-18.0, 1.0)


func _show_parked(shown: bool) -> void:
	var parked := farm.get_node_or_null("maverick_v8_gt") as Node3D
	if parked != null:
		parked.visible = shown
	farm.set_headlight_power(1.0 if shown else 0.0)
	for hunter: Hunter in hunters.values():
		hunter.visible = shown
	hud.visible = shown


## Pular a chegada: sozinho basta segurar; em dupla, os dois precisam.
func _on_arrival_skip() -> void:
	if _solo():
		_end_intro()
	elif multiplayer.is_server():
		_vote_arrival(1)
	else:
		_request_arrival_skip.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _request_arrival_skip() -> void:
	if multiplayer.is_server():
		_vote_arrival(multiplayer.get_remote_sender_id())


func _vote_arrival(id: int) -> void:
	_arrival_votes[id] = true
	if _arrival_votes.size() >= peer_ids.size():
		_finish_arrival.rpc()


@rpc("authority", "call_local", "reliable")
func _finish_arrival() -> void:
	_end_intro()


func _end_intro() -> void:
	if arrival == null:
		return
	intro_left = 0.0
	arrival.hide()
	arrival.queue_free()
	arrival = null
	_show_parked(true)
	local_hunter.camera.make_current()
	farm.flicker_radio(-10.0, 1.0)
	_show_notice(_opening_notice())
	_sync_cursor()


func _sync_hands() -> void:
	if local_hunter == null or local_hunter.equipment_view == null:
		return
	var owned: Array = loadout.get(multiplayer.get_unique_id(), [])
	if kit != 0 and not kit in owned:
		kit = 0
	local_hunter.equipment_view.visible = kit != 0 and not local_hunter.downed
	if kit == 0 or kit != Equipment.FLASHLIGHT_SLOT:
		_set_flashlight(false)


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	match what:
		NOTIFICATION_WM_WINDOW_FOCUS_IN, NOTIFICATION_APPLICATION_FOCUS_IN:
			if not _has_overlay():
				_sync_cursor.call_deferred()
		NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_FOCUS_OUT:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			_stop_revive()


func _build_ghost_visual() -> void:
	var model := HeroModel.load_model("characters/vengeful_ghost")
	if model != null:
		if HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Y, 1.88, Vector3.DOWN * 1.2):
			model.name = "vengeful_ghost"
			ghost.add_child(model)
			ghost_animator.bind(model)
			ghost_animator.update_ghost(1.0, CharacterAnimator.GhostPose.FLOAT, 0.0, 0.0)
			return
		model.free()
	var fallback := MeshInstance3D.new()
	var body := CapsuleMesh.new()
	body.height = 2.1
	body.radius = 0.34
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#92b1c4")
	material.emission_enabled = true
	material.emission = Color("#537487")
	material.emission_energy_multiplier = 0.65
	fallback.material_override = material
	fallback.mesh = body
	ghost.add_child(fallback)


func _process(delta: float) -> void:
	_update_music(delta)
	_update_emf_whistle(delta)
	var manifested := outcome == 0 and ghost.visible
	if manifested:
		_update_ghost_visual(delta)
	var distance := local_hunter.camera.global_position.distance_to(ghost.global_position)
	atmosphere_post.advance(distance, manifested and not local_hunter.downed, delta)
	local_hunter.equipment_view.set_threat(1.0 - smoothstep(2.3, 13.0, distance) if manifested and not local_hunter.downed else 0.0)
	flicker_phase += delta
	farm.flicker_porch(flicker_phase, ghost.global_position, manifested)
	if arrival != null:
		intro_left = maxf(0.0, intro_left - delta)
		arrival.advance(arrival.duration() - intro_left)
		if intro_left == 0.0:
			_end_intro()
	if car_flicker_left > 0.0:
		car_flicker_left = maxf(0.0, car_flicker_left - delta)
		var pulse := absf(sin(flicker_phase * 23.0) * sin(flicker_phase * 7.7 + 1.3))
		farm.set_headlight_power(clampf(pulse * 1.6 - 0.25, 0.0, 1.0))
		farm.flicker_radio(-5.0 + sin(flicker_phase * 31.0) * 4.0, 0.9 + absf(sin(flicker_phase * 13.0)) * 0.35)
		if car_flicker_left == 0.0:
			farm.set_headlight_power(1.0)
			farm.flicker_radio(-10.0, 1.0)
	for hunter: Hunter in hunters.values():
		var power := Atmosphere.flicker(flicker_phase, hunter.head.global_position.distance_to(ghost.global_position), manifested and not hunter.downed)
		if outcome == 0 and not hunter.downed:
			var interference := _emf_level(hunter.position)
			if interference >= 4:
				var spike := absf(sin(flicker_phase * 41.0 + hunter.get_instance_id() % 7) * sin(flicker_phase * 17.3 + 1.1))
				power *= lerpf(1.0, clampf(spike * 1.5 - 0.2, 0.08, 1.0), 0.35 if interference == 4 else 0.75)
		hunter.lamp.light_energy = Hunter.FLASHLIGHT_ENERGY * power
		hunter.lamp.light_volumetric_fog_energy = Hunter.FLASHLIGHT_FOG_ENERGY * power
		hunter.lamp_beam.set_shader_parameter(&"strength", Hunter.FLASHLIGHT_BEAM_OPACITY * power)
		if hunter.is_local:
			hunter.equipment_view.flashlight_lens.emission_energy_multiplier = power


func _exit_tree() -> void:
	if music_exploration != null:
		Audio.set_bus_linear(&"Music", _music_level)


func _audio_player(clip_name: String, bus: StringName, volume: float, looped := false) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = clip_name
	var stream := Audio.clip("res://assets/audio/%s.ogg" % clip_name)
	player.stream = Audio.loop(stream) if looped else stream
	player.bus = bus
	player.volume_db = volume
	add_child(player)
	return player


func _stalking_range() -> float:
	return LATE_STALKING_RANGE if _grave_found() else EARLY_STALKING_RANGE


func _update_music(delta: float) -> void:
	var chasing := outcome == 0 and ghost.visible and not local_hunter.downed \
		and local_hunter.position.distance_to(ghost.position - Vector3.UP * 1.2) \
			< _stalking_range() * (GhostAI.LIGHT_LURE if local_hunter.lamp.visible else 1.0)
	_chase_mix = move_toward(_chase_mix, 1.0 if chasing else 0.0, delta / 0.8)
	_score_mix = move_toward(_score_mix, 1.0 if outcome == 0 else 0.0, delta / 0.6)
	music_exploration.volume_db = -16.0 + linear_to_db(maxf(0.0001, (1.0 - _chase_mix) * _score_mix))
	music_chase.volume_db = -10.0 + linear_to_db(maxf(0.0001, _chase_mix * _score_mix))
	if outcome == 1 and not _played_banish:
		_played_banish = true
		if music_banish.stream != null:
			music_banish.play()
	if _duck_db < 0.0:
		_duck_db = move_toward(_duck_db, 0.0, _duck_recovery * delta)
		_apply_music_level()


func _duck_music(slot: int, hunter: Hunter) -> void:
	if Audio.get_bus_linear(&"SFX") <= 0.0:
		return
	if not hunter.is_local:
		var source := hunter.attack_sound
		if local_hunter.camera.global_position.distance_to(source.global_position) > source.max_distance:
			return
	_duck_db = minf(_duck_db, -10.0 if slot == 2 else -5.0)
	_duck_recovery = -_duck_db
	_apply_music_level()


func _apply_music_level() -> void:
	Audio.set_bus_linear(&"Music", _music_level * db_to_linear(_duck_db))


func _update_emf_whistle(delta: float) -> void:
	if emf_whistle.stream == null:
		return
	var active := outcome == 0 and kit == 1 and not local_hunter.downed and emf_level > 1
	if active:
		if not emf_whistle.playing:
			emf_whistle.pitch_scale = 0.75 + emf_level * 0.16
			emf_whistle.play()
		emf_whistle.pitch_scale = move_toward(emf_whistle.pitch_scale, 0.75 + emf_level * 0.16, 2.5 * delta)
	var target_db := -40.0 + emf_level * 3.0 if active else SILENT_DB
	var target_level := db_to_linear(target_db)
	var level := db_to_linear(emf_whistle.volume_db)
	level = move_toward(level, target_level, 1.4 * delta)
	emf_whistle.volume_db = linear_to_db(level)
	if not active and emf_whistle.playing and level == target_level:
		emf_whistle.stop()


func _physics_process(delta: float) -> void:
	if outcome == 0:
		pose_timer += delta
		if pose_timer >= 0.05:
			pose_timer = 0.0
			if not pose_sync_enabled:
				pass
			elif multiplayer.is_server():
				_apply_pose.rpc(1, local_hunter.position, local_hunter.rotation.y, local_hunter.head.rotation.x, local_hunter.lamp.visible, local_hunter.equipment_view.selected)
			else:
				_receive_pose.rpc_id(1, local_hunter.position, local_hunter.rotation.y, local_hunter.head.rotation.x, local_hunter.lamp.visible, local_hunter.equipment_view.selected)
		if multiplayer.is_server():
			_listen(delta)
			_update_ghost(delta)
			_leave_tracks()
			_update_revives(delta)
		else:
			_interpolate_ghost(delta)
		if holding_revive:
			if local_hunter.downed or _downed_partner(multiplayer.get_unique_id()) == 0:
				_stop_revive()
			else:
				revive_elapsed = minf(REVIVE_SECONDS, revive_elapsed + delta)
		if holding_rite:
			if local_hunter.downed or grave_stage != _rite_stage:
				holding_rite = false
			else:
				rite_elapsed += delta
		if multiplayer.is_server():
			_update_rites(delta)
		_update_circle(delta)
		_update_fire(delta)
	if multiplayer.is_server() and outcome == 0 and intro_left <= 0.0:
		horror_clock -= delta
		if horror_clock <= 0.0:
			horror_clock = randf_range(40.0, 70.0)
			_trigger_horror_event()
	notice_time = maxf(0, notice_time - delta)
	sheet_cooldown = maxf(0.0, sheet_cooldown - delta)
	whisper_cooldown = maxf(0, whisper_cooldown - delta)
	_ritual_animation_wait = maxf(0.0, _ritual_animation_wait - delta)
	if _ritual_animation_wait == 0.0:
		_ritual_animation_slot = 0
	if outcome == 0 and ghost_sound.stream != null and ghost.visible and whisper_cooldown == 0.0 and local_hunter.position.distance_to(ghost.position) < 11.0:
		ghost_sound.pitch_scale = 1.0
		ghost_sound.play()
		whisper_cooldown = 9.0
	_update_hud()
	if dawn != null and not _dawn_over:
		dawn.advance(minf(dawn.duration(), dawn.elapsed + delta))
		if multiplayer.is_server() and dawn.elapsed >= dawn.duration():
			_end_departure()


func _input(event: InputEvent) -> void:
	# Na chegada só se segura para pular: nada de diário, roda ou interação.
	if arrival != null or dawn != null:
		if event is InputEventKey or event is InputEventMouseButton:
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("journal"):
		_set_journal_open(not journal_panel.visible)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and outcome == 0:
		_set_pause_open(not pause_menu.visible)
		get_viewport().set_input_as_handled()


func _set_journal_open(open: bool) -> void:
	hud.set_journal_open(open)
	_sync_cursor()


func _set_pause_open(open: bool) -> void:
	get_tree().paused = false
	hud.set_pause_open(open)
	_sync_cursor()


func _has_overlay() -> bool:
	return journal_panel.visible or pause_menu.visible or finish.visible or intro_left > 0.0 or hud.reader.visible


func _sync_cursor() -> void:
	var can_capture := not _has_overlay() and (DisplayServer.get_name() == "headless" or get_window().has_focus())
	var resting := Input.MOUSE_MODE_HIDDEN if arrival != null and not pause_menu.visible else Input.MOUSE_MODE_VISIBLE
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if can_capture else resting
	if not can_capture:
		_stop_revive()


func _stop_revive() -> void:
	if holding_revive or holding_rite:
		holding_revive = false
		holding_rite = false
		revive_elapsed = 0.0
		rite_elapsed = 0.0
		_send_action(3)


func _unhandled_input(event: InputEvent) -> void:
	if outcome != 0:
		return
	if event.is_action_released("interact") or (holding_rite and event.is_action_released("defend")):
		_stop_revive()
	var recapture_click := false
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if event is InputEventMouseButton and event.pressed and not _has_overlay():
			_sync_cursor()
			recapture_click = event.is_action_pressed("defend")
			if not recapture_click:
				get_viewport().set_input_as_handled()
				return
		else:
			return
	if local_hunter.downed:
		return
	_select_from_keys(event)
	if event.is_action_pressed("flashlight"):
		if kit == Equipment.FLASHLIGHT_SLOT:
			_set_flashlight(not local_hunter.lamp.visible)
		else:
			_select_kit(Equipment.FLASHLIGHT_SLOT)
	if event.is_action_pressed("reload") and kit == 2:
		_send_action(5)
	if event.is_action_pressed("defend"):
		var cradle := _aimed_cradle()
		if cradle != 0:
			_use_cradle(cradle)
		else:
			if kit == 2 and supplies[multiplayer.get_unique_id()][0] == 0:
				local_hunter.play_dry_fire()
			_primary_use()
	if event.is_action_pressed("interact"):
		if _downed_partner(multiplayer.get_unique_id()) != 0:
			holding_revive = true
			revive_elapsed = 0.0
			_send_action(2)
		elif _target_at(local_hunter.head.global_position, -local_hunter.head.global_basis.z) == TRUNK_TARGET:
			_restock()
		elif _aiming_rite():
			_begin_rite()
		else:
			_send_action(0)


func _primary_use() -> void:
	var id := multiplayer.get_unique_id()
	if kit in [2, 3] and kit in loadout.get(id, []):
		_send_action(1)
	elif kit in [4, 5] and kit in loadout.get(id, []):
		var target := _target_at(local_hunter.head.global_position, -local_hunter.head.global_basis.z)
		if _aiming_rite():
			_begin_rite()
		elif kit == 4 and vale != null and not (grave_stage == 0 and target >= FIRST_GRAVE_TARGET and target < TRUNK_TARGET):
			_send_action(6)
		else:
			_send_action(0)
	elif kit == Equipment.FLASHLIGHT_SLOT and kit in loadout.get(id, []):
		_set_flashlight(not local_hunter.lamp.visible)


func _select_kit(slot: int) -> void:
	if slot == kit:
		return
	if slot != 0 and not slot in loadout.get(multiplayer.get_unique_id(), []):
		_show_notice("Você não pegou este item. Confiram o porta-malas.")
		return
	kit = slot
	local_hunter.equipment_view.select_slot(kit)
	_sync_hands()
	if kit == Equipment.FLASHLIGHT_SLOT:
		_set_flashlight(true)


func _set_flashlight(on: bool) -> void:
	local_hunter.lamp.visible = on
	local_hunter.equipment_view.set_flashlight(on)


## Teclas 1–3 (1–4 no solo) seguem a ordem em que os itens foram pegos na maleta.
func _select_from_keys(event: InputEvent) -> void:
	var bag: Array = loadout.get(multiplayer.get_unique_id(), [])
	for i in range(mini(bag.size(), _loadout_limit())):
		if event.is_action_pressed("slot_%d" % (i + 1)):
			_select_kit(bag[i])


## Berço da maleta sob a mira do caçador local, ou 0.
func _aimed_cradle() -> int:
	if trunk_case == null or local_hunter.downed or outcome != 0:
		return 0
	return trunk_case.slot_at(local_hunter.head.global_position, -local_hunter.head.global_basis.z)


## Recursos e começo da aparição; os dois jogadores chegam ao mesmo resultado pela semente.
func _roll_night() -> void:
	difficulty = Difficulty.clamped(difficulty)
	second_wind = difficulty != Difficulty.PESADELO
	var night := RandomNumberGenerator.new()
	night.seed = case_seed * 7919 + 101
	var spread := night.randi_range(-SHELLS_SPREAD, SHELLS_SPREAD) if case_seed != 0 else 0
	trunk_shells = TRUNK_SHELLS_START + Difficulty.SHELLS[difficulty] + spread
	salt_stock = night.randi_range(1, 2) if case_seed != 0 else 1
	if difficulty != Difficulty.CACADA:
		salt_stock = 2 if difficulty == Difficulty.INVESTIGACAO else 1
	if case_seed != 0:
		ghost_spawn = GHOST_STARTS[night.randi() % GHOST_STARTS.size()]
		ghost_ai.rng.seed = case_seed


func _pace() -> float:
	return SoloRules.pace(_solo()) * Difficulty.PACE[difficulty]


func _use_cradle(slot: int) -> void:
	var bag: Array = loadout.get(multiplayer.get_unique_id(), [])
	var take := not slot in bag
	if take and _holder(slot) != 0:
		_show_notice(_held_by_partner(slot))
		return
	if take and bag.size() >= _loadout_limit():
		_show_notice("Mãos cheias: no máximo %d itens. Devolvam um ao berço vazio." % _loadout_limit())
		return
	if multiplayer.is_server():
		_apply_cradle(1, slot, take)
	else:
		_request_cradle.rpc_id(1, slot, take)


## [E] na maleta repõe cartuchos, sal e gasolina do que o caçador já carrega.
func _restock() -> void:
	var bag: Array = loadout.get(multiplayer.get_unique_id(), [])
	if bag.is_empty():
		_show_notice("Cliquem em um item da maleta para pegar.")
	elif multiplayer.is_server():
		_apply_loadout(1, bag.duplicate())
	else:
		_request_loadout.rpc_id(1, bag.duplicate())


@rpc("any_peer", "call_remote", "reliable")
func _request_cradle(slot: int, take: bool) -> void:
	if multiplayer.is_server():
		_apply_cradle(multiplayer.get_remote_sender_id(), slot, take)


## O host parte da própria cópia da carga, então cliques seguidos não se sobrescrevem.
func _apply_cradle(id: int, slot: int, take: bool) -> void:
	if not loadout.has(id):
		return
	var wanted: Array = loadout[id].duplicate()
	if take == (slot in wanted):
		return
	if take:
		wanted.append(slot)
	else:
		wanted.erase(slot)
	_apply_loadout(id, wanted)


@rpc("any_peer", "call_remote", "reliable")
func _request_loadout(slots: Array) -> void:
	if multiplayer.is_server():
		_apply_loadout(multiplayer.get_remote_sender_id(), slots)


func _apply_loadout(id: int, slots: Array) -> void:
	if not hunters.has(id) or outcome != 0 or health[id] == 0:
		return
	var hunter: Hunter = hunters[id]
	var gap := Vector2(hunter.position.x - Farm.TRUNK.x, hunter.position.z - Farm.TRUNK.z).length()
	if gap > 5.5:
		_notify(id, "O porta-malas fica na traseira do Maverick.")
		return
	var clean: Array = []
	for slot in slots:
		if slot is int and slot >= 1 and slot <= Equipment.ITEM_ASSETS.size() and not slot in clean:
			clean.append(slot)
	if clean.size() > _loadout_limit():
		_notify(id, "Mãos cheias: no máximo %d itens por caçador." % _loadout_limit())
		return
	# A maleta tem um só de cada: o que está com o parceiro não pode ser pego.
	for slot: int in clean:
		if not _holder(slot) in [0, id]:
			_notify(id, _held_by_partner(slot))
			return
	if clean.size() > loadout.get(id, []).size():
		_play_gesture.rpc(id, &"pickup")
	loadout[id] = clean
	var items: Array = supplies[id]
	if 2 in clean:
		var need: int = SHELLS_MAX - items[0]
		var taken: int = mini(need, trunk_shells)
		items[0] += taken
		trunk_shells -= taken
		var spare: int = mini(ShotgunAmmo.POCKET - items[ammo_pocket], trunk_shells)
		items[ammo_pocket] += spare
		trunk_shells -= spare
	if 4 in clean:
		items[1] = maxi(items[1], SALT_STOCK + salt_stock - 1 if vale != null else salt_stock)
	if 5 in clean:
		items[2] = maxi(items[2], 1)
	_send_state()
	var picked := PackedStringArray()
	for slot in clean:
		picked.append(ITEM_LABELS[slot - 1])
	_notify(id, "Carga: %s." % ("mãos vazias" if picked.is_empty() else ", ".join(picked)))
	if 2 in clean and items[0] == 0 and items[ammo_pocket] == 0:
		_notify(id, "A caixa de cartuchos de sal secou.")


## Mirando uma cova para cavar, ou a certa com o item do próximo passo.
func _aiming_rite() -> bool:
	if vale == null or not _grave_found() or grave_stage >= 3:
		return false
	var target := _target_at(local_hunter.head.global_position, -local_hunter.head.global_basis.z)
	if grave_stage == 0:
		return target >= FIRST_GRAVE_TARGET and target < TRUNK_TARGET
	return kit == grave_stage + 3 and target == _ritual_target()


func _begin_rite() -> void:
	holding_rite = true
	rite_elapsed = 0.0
	_rite_stage = grave_stage
	_send_action(0)


## Índice do alvo do ritual.
func _ritual_target() -> int:
	return 2 if vale == null else FIRST_GRAVE_TARGET + int(vale.layout.correct)


func _send_action(kind: int) -> void:
	var aim := -local_hunter.head.global_basis.z
	if kind == 0 and ((kit == 4 and grave_stage == 1) or (kit == 5 and grave_stage == 2)):
		var id := multiplayer.get_unique_id()
		if _target_at(local_hunter.head.global_position, aim) == _ritual_target():
			_ritual_animation_slot = kit
			_ritual_animation_stock = supplies[id][kit - 3]
			_ritual_animation_wait = 1.6 + (RITE_SECONDS[grave_stage] * hold_scale if vale != null else 0.0)
	if multiplayer.is_server():
		_handle_action(1, kind, kit, aim)
	else:
		_request_action.rpc_id(1, kind, kit, aim)


@rpc("any_peer", "call_remote", "unreliable_ordered")
func _receive_pose(at: Vector3, yaw: float, pitch: float, light: bool, item := 0) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not multiplayer.is_server() or not hunters.has(id) or health[id] == 0 or outcome != 0:
		return
	if not at.is_finite() or not is_finite(yaw) or not is_finite(pitch):
		return
	if absf(at.x) > 78 or at.z < -96 or at.z > 84 or absf(at.y - Farm.terrain_height(at.x, at.z)) > 3:
		return
	_apply_pose(id, at, yaw, pitch, light, item)


@rpc("authority", "call_remote", "unreliable_ordered")
func _apply_pose(id: int, at: Vector3, yaw: float, pitch: float, light: bool, item := 0) -> void:
	var hunter := hunters.get(id) as Hunter
	if hunter == null or hunter.is_local:
		return
	if not hunter.downed:
		# Keep network samples authoritative for interactions; Hunter smooths only its presentation.
		hunter.position = at
		hunter.rotation.y = yaw
		hunter.head.rotation.x = clampf(pitch, -1.42, 1.42)
		hunter.lamp.visible = light
		hunter.held_slot = clampi(item, 0, Hunter.EquipmentView.SICKLE_SLOT)


@rpc("any_peer", "call_remote", "reliable")
func _request_action(kind: int, slot: int, aim: Vector3) -> void:
	if multiplayer.is_server():
		_handle_action(multiplayer.get_remote_sender_id(), kind, slot, aim)


func _handle_action(id: int, kind: int, slot: int, aim: Vector3) -> void:
	if not hunters.has(id) or outcome != 0:
		return
	if kind == 3:
		_stop_reviving(id)
		rite_time.erase(id)
		return
	if health[id] == 0 or not aim.is_finite() or absf(aim.length_squared() - 1.0) > 0.01:
		return
	aim = aim.normalized()
	var hunter: Hunter = hunters[id]
	var origin := hunter.head.global_position
	var items: Array = supplies[id]
	if kind == 5:
		if slot == 2 and 2 in loadout.get(id, []) and cooldown[id] <= 0.0 and ShotgunAmmo.chamber_shells(items, ammo_pocket):
			cooldown[id] = ShotgunAmmo.RELOAD_SECONDS
			_play_reload.rpc(id)
			_send_state()
		return
	if kind == 2:
		if _downed_partner(id) != 0 and not revive_time.has(id):
			revive_time[id] = 0.0
			_set_revive_pose.rpc(id, true)
		return
	if kind == 1:
		if not (slot in [2, 3]) or cooldown[id] > 0.0 or not slot in loadout.get(id, []):
			return
		if slot == 2:
			if items[0] <= 0:
				_notify(id, ShotgunAmmo.DRY_NOTICE if items[ammo_pocket] == 0 else "Arma vazia. [R] recarrega.")
				_play_gesture.rpc(id, &"dry")
				return
			items[0] -= 1
		cooldown[id] = 0.85 if slot == 2 else 0.6
		if slot == 2:
			ghost_ai.hear(ghost.position, hunter.position, NOISE_SHOT)
		_play_attack.rpc(id, slot)
		var distance := 11.0 if slot == 2 else 2.8
		if _ghost_in_weapon_sight(origin, aim, distance, slot == 2 and not hunter.is_local):
			_spirit_hit.rpc(ghost.global_position, id)
			_play_impact.rpc(id, slot, ghost.global_position)
			# No cerco ao fogo ele volta depressa.
			var siege := vale != null and grave_stage == 3
			banished_for = 3.0 if siege else 8.0
			if siege:
				siege_wait = 1.0
			moment_left = 0.0
			ghost_ai.vanish()
			_sync_apparition()
			_notify(id, "A aparição recuou. O frio ficou.")
		elif slot == 2:
			_notify(id, "Disparo de sal. Nenhuma reação.")
		_send_state()
		return
	if kind == 6:
		_apply_circle(id, slot)
		return
	if kind != 0:
		return
	var target := _target_at(origin, aim)
	var document := _target_document(target)
	if document >= 0:
		if not _collect_proof(id, document):
			return
	elif target >= FIRST_GRAVE_TARGET and target < TRUNK_TARGET:
		var grave := target - FIRST_GRAVE_TARGET
		var correct: int = vale.layout.correct
		if not _grave_found():
			_notify(id, GRAVE_LOCKED)
			return
		if grave != correct:
			# Cavar leva o mesmo tempo: um toque não denuncia qual é a certa.
			if grave_stage == 0:
				_start_rite(id, slot, target)
			return
		if grave_stage >= 3:
			return
		if not _rite_ready(id, slot):
			_notify(id, "A ordem importa: sal, depois fogo. Se faltar material, voltem ao carro.")
			return
		_start_rite(id, slot, target)
		return
	else:
		return
	_send_state()


## O passo atual pede o item certo na mão: sal no 1, gasolina no 2.
func _rite_ready(id: int, slot: int) -> bool:
	if grave_stage == 0:
		return true
	var item := grave_stage + 3
	return slot == item and supplies[id][grave_stage] > 0 and item in loadout.get(id, [])


func _start_rite(id: int, slot: int, target: int) -> void:
	var seconds: float = RITE_SECONDS[grave_stage] * hold_scale
	if seconds > 0.0:
		rite_time[id] = {"left": seconds, "slot": slot, "stage": grave_stage, "health": health[id], "target": target}
	else:
		_complete_rite(id, slot, target)


## Segurar o botão: cai se o caçador se afastar, apanhar ou o passo mudar.
func _update_rites(delta: float) -> void:
	for id: int in rite_time.keys():
		var rite: Dictionary = rite_time[id]
		var at: Vector3 = (hunters[id] as Hunter).position
		if health[id] < rite.health or health[id] == 0 or grave_stage != rite.stage or not _rite_ready(id, rite.slot) \
				or at.distance_to(targets[rite.target]) > RITE_REACH:
			rite_time.erase(id)
			continue
		rite.left -= delta
		if rite.left <= 0.0:
			rite_time.erase(id)
			_complete_rite(id, rite.slot, rite.target)


func _complete_rite(id: int, slot: int, target: int) -> void:
	var items: Array = supplies[id]
	if grave_stage == 0 and target != _ritual_target():
		_open_wrong_grave(id)
	elif grave_stage == 0:
		grave_stage = 1
		_notify(id, RITUAL_LOG[1])
	elif grave_stage == 1:
		items[1] -= 1
		grave_stage = 2
		_play_gesture.rpc(id, &"salt")
		_notify(id, RITUAL_LOG[2])
	else:
		items[2] -= 1
		grave_stage = 3
		_fire_lit_by = id
		_play_gesture.rpc(id, &"gas")
		_light_fire()
	_send_state()


func _light_fire() -> void:
	if burn_seconds <= 0.0:
		outcome = 1
		return
	moment_left = 0.0
	banished_for = 0.0
	siege_wait = SIEGE_FIRST
	ghost_ai.vanish()
	_sync_apparition()
	_set_ghost_attack_pose.rpc(CharacterAnimator.GhostPose.FLOAT, 0)
	_sync_burn.rpc(burn_left if burn_left > 0.0 else burn_seconds)
	for peer in peer_ids:
		_notify(peer, RITUAL_LOG[3])


@rpc("authority", "call_local", "reliable")
func _sync_burn(seconds: float) -> void:
	burn_left = seconds


func _update_fire(delta: float) -> void:
	if vale == null or grave_stage != 3 or burn_left <= 0.0:
		return
	burn_left = maxf(0.0, burn_left - delta)
	if burn_left == 0.0 and multiplayer.is_server():
		outcome = 1
		_send_state()


func _put_out_fire() -> void:
	grave_stage = 2
	if supplies.has(_fire_lit_by):
		supplies[_fire_lit_by][2] += 1
	# O que já queimou fica; reacender custa um pouco.
	_sync_burn.rpc(minf(burn_seconds, burn_left + BURN_PENALTY))
	ghost_ai.vanish()
	_sync_apparition()
	_ghost_cry.rpc()
	for peer in peer_ids:
		_notify(peer, FIRE_OUT)
	_send_state()


## Com o fogo aceso ele vem em ondas, em linha reta até a cova.
func _update_siege(delta: float) -> void:
	var fire: Vector3 = targets[_ritual_target()]
	if siege_wait > 0.0:
		siege_wait -= delta
		if siege_wait <= 0.0:
			var angle := randf() * TAU
			var at := fire + Vector3(cos(angle), 0, sin(angle)) * SIEGE_DISTANCE
			at.y = Farm.terrain_height(at.x, at.z) + GHOST_EYE_HEIGHT
			var toward := fire - at
			_set_apparition.rpc(at, atan2(-toward.x, -toward.z), true, false)
			_ghost_cry.rpc()
		return
	if not ghost.visible:
		siege_wait = SIEGE_REST
		return
	var goal := Vector3(fire.x, ghost.position.y, fire.z)
	var at := ghost.position.move_toward(goal, SIEGE_SPEED * delta)
	at.y = Farm.terrain_height(at.x, at.z) + GHOST_EYE_HEIGHT
	ghost.position = at
	_keep_out_of_circle()
	var toward := goal - ghost.position
	ghost.rotation.y = atan2(-toward.x, -toward.z)
	for peer in peer_ids:
		var hunter: Hunter = hunters[peer]
		if health[peer] > 0 and attack_timer == 0.0 and _ghost_gap(hunter) < 1.2 and not _in_circle(hunter.position):
			_wound(peer)
			_dismiss_siege()
			return
	if Vector2(ghost.position.x - fire.x, ghost.position.z - fire.z).length() < 0.9:
		_put_out_fire()


func _dismiss_siege() -> void:
	siege_wait = SIEGE_REST
	ghost_ai.vanish()
	_sync_apparition()


func _wound(id: int) -> void:
	attack_timer = SoloRules.attack_rest(1.5, _solo()) * Difficulty.REST[difficulty]
	health[id] = maxi(0, health[id] - Difficulty.DAMAGE[difficulty])
	if health[id] == 0:
		_stop_reviving(id)
	if health[id] == 0 and _solo() and second_wind:
		second_wind = false
		health[id] = SoloRules.SECOND_WIND_HEALTH
		_notify(id, SECOND_WIND_NOTICE)
	if _everyone_downed():
		outcome = -1
	_send_state()


func _apply_circle(id: int, slot: int) -> void:
	if vale == null or slot != 4 or not 4 in loadout.get(id, []) or cooldown[id] > 0.0:
		return
	var items: Array = supplies[id]
	if circle_left > 0.0:
		_notify(id, "Já há um círculo no chão.")
		return
	if items[1] <= 0:
		_notify(id, "O sal acabou. Reabasteçam no porta-malas.")
		return
	if grave_stage < 2 and items[1] <= 1:
		_notify(id, "É a última carga: guardem para os ossos.")
		return
	items[1] -= 1
	cooldown[id] = 0.6
	_play_gesture.rpc(id, &"salt")
	_draw_circle.rpc((hunters[id] as Hunter).position, CIRCLE_SECONDS)
	_send_state()


@rpc("authority", "call_local", "reliable")
func _draw_circle(at: Vector3, seconds: float) -> void:
	_clear_circle()
	circle_at = at
	circle_left = seconds
	_circle = SaltCircle.new()
	_circle.setup(at, CIRCLE_RADIUS, Farm.terrain_height)
	add_child(_circle)


func _update_circle(delta: float) -> void:
	if circle_left <= 0.0:
		return
	circle_left -= delta
	if circle_left <= 0.0:
		_clear_circle()


func _clear_circle() -> void:
	circle_left = 0.0
	if _circle != null:
		_circle.queue_free()
		_circle = null


func _in_circle(at: Vector3) -> bool:
	return circle_left > 0.0 and Vector2(at.x - circle_at.x, at.z - circle_at.z).length() <= CIRCLE_RADIUS


## O sal segura a aparição na borda.
func _keep_out_of_circle() -> void:
	if not _in_circle(ghost.position):
		return
	var away := Vector2(ghost.position.x - circle_at.x, ghost.position.z - circle_at.z)
	if away.is_zero_approx():
		away = Vector2.RIGHT
	away = away.normalized() * (CIRCLE_RADIUS + 0.05)
	ghost.position.x = circle_at.x + away.x
	ghost.position.z = circle_at.z + away.y
	ghost.position.y = Farm.terrain_height(ghost.position.x, ghost.position.z) + GHOST_EYE_HEIGHT


func _collect_proof(id: int, index: int) -> bool:
	if _checked(index):
		_show_document.rpc_id(id, index)
		return false
	# Só as nove provas seguem a ordem das etapas.
	if index < PROOFS.size() and index / 3 + 1 > current_stage():
		_notify(id, "Isto ainda não faz sentido.")
		return false
	while targets_checked.size() < DOCUMENTS:
		targets_checked.append(false)
	targets_checked[index] = true
	var proof: Dictionary = _document(index)
	_show_document.rpc_id(id, index)
	_notify(id, "Anotado no dossiê.")
	if proof.get("key", false):
		_scare_behind(id)
	return true


## Abre o documento na tela de quem o examinou; o parceiro o lê pelo diário.
@rpc("authority", "call_local", "reliable")
func _show_document(index: int) -> void:
	if index < 0 or index >= DOCUMENTS:
		return
	hud.show_document(index, _document_title(index), _document_text(index), marks.get(index, []),
		_document(index).get("hand", ""))


func _document(index: int) -> Dictionary:
	return PROOFS[index] if index < PROOFS.size() else EXTRAS[index - PROOFS.size()]


## O documento que há num alvo da mira, ou -1 (cova, porta-malas ou nada).
func _target_document(target: int) -> int:
	if target >= 0 and target < PROOFS.size():
		return target
	return target - TRUNK_TARGET - 1 + PROOFS.size() if target > TRUNK_TARGET else -1


func _document_title(index: int) -> String:
	return (_document(index).text as String).get_slice(": ", 0)


func _document_text(index: int) -> String:
	var text: String = _document(index).text
	return text.substr(text.find(": ") + 2)


## Reabre pelo dossiê um documento que a dupla já achou.
func _open_from_journal(index: int) -> void:
	if outcome == 0 and not local_hunter.downed and index >= 0 and index < DOCUMENTS and _checked(index):
		_set_journal_open(false)
		_show_document(index)


func _send_mark(document: int, word: int, on: bool) -> void:
	if multiplayer.is_server():
		_apply_mark(1, document, word, on)
	else:
		_request_mark.rpc_id(1, document, word, on)


@rpc("any_peer", "call_remote", "reliable")
func _request_mark(document: int, word: int, on: bool) -> void:
	if multiplayer.is_server():
		_apply_mark(multiplayer.get_remote_sender_id(), document, word, on)


func _apply_mark(id: int, document: int, word: int, on: bool) -> void:
	if not hunters.has(id) or outcome != 0 or health[id] == 0:
		return
	if document < 0 or document >= DOCUMENTS or not _checked(document) \
			or word < 0 or word >= MarkedText.words(_document_text(document)).size():
		return
	var words: Array = (marks.get(document, []) as Array).duplicate()
	if on == (word in words):
		return
	if on:
		words.append(word)
		words.sort()
	else:
		words.erase(word)
	_sync_marks.rpc(document, words)


@rpc("authority", "call_local", "reliable")
func _sync_marks(document: int, words: Array) -> void:
	marks[document] = words
	if hud.reader_document == document:
		hud.set_document_marks(words)


## Trechos curtos grifados pela dupla: as únicas respostas que a ficha aceita.
func sheet_options() -> PackedStringArray:
	var options := PackedStringArray()
	for i in range(DOCUMENTS):
		for excerpt: String in MarkedText.excerpts(_document_text(i), marks.get(i, [])):
			var option := SheetRules.option(excerpt)
			if not option.is_empty() and not option in options:
				options.append(option)
	return options


func _send_answer(field: String, text: String) -> void:
	if multiplayer.is_server():
		_apply_answer(1, field, text)
	else:
		_request_answer.rpc_id(1, field, text)


func _send_check(stage: int) -> void:
	if multiplayer.is_server():
		_apply_check(1, stage)
	else:
		_request_check.rpc_id(1, stage)


@rpc("any_peer", "call_remote", "reliable")
func _request_answer(field: String, text: String) -> void:
	if multiplayer.is_server():
		_apply_answer(multiplayer.get_remote_sender_id(), field, text)


@rpc("any_peer", "call_remote", "reliable")
func _request_check(stage: int) -> void:
	if multiplayer.is_server():
		_apply_check(multiplayer.get_remote_sender_id(), stage)


func _apply_answer(id: int, field: String, text: String) -> void:
	if not hunters.has(id) or outcome != 0 or health[id] == 0:
		return
	var stage := SheetRules.stage_of(field)
	if stage == 0 or stage > current_stage() or stage_done(stage) or not text in sheet_options():
		return
	var chosen := answers.duplicate()
	chosen[field] = text
	_sync_sheet.rpc(chosen, solved)


## Confere a etapa inteira: nunca diz qual campo está errado.
func _apply_check(id: int, stage: int) -> void:
	if not hunters.has(id) or outcome != 0 or health[id] == 0:
		return
	if stage < 1 or stage > 3 or stage != current_stage() or stage_done(stage):
		return
	var fields: Array = SheetRules.STAGES[stage - 1]
	var options := sheet_options()
	for entry: Dictionary in fields:
		if not answers.get(entry.id, "") in options:
			_notify(id, "A ficha desta etapa está incompleta.")
			return
	if sheet_cooldown > 0.0:
		_notify(id, "Respirem. Releiam antes de conferir de novo.")
		return
	for entry: Dictionary in fields:
		if not SheetRules.correct(entry, answers[entry.id]):
			sheet_cooldown = SHEET_COOLDOWN
			_notify(id, SHEET_WRONG)
			_scare_behind(id)
			return
	var closed := solved.duplicate()
	closed[stage - 1] = true
	_sync_sheet.rpc(answers, closed)
	for peer in peer_ids:
		_notify(peer, STAGE_OPENED[stage - 1])
	if stage < 3:
		var gate: Vector2 = Farm.Terrain.GATE_ONE if stage == 1 else Farm.Terrain.GATE_TWO
		show_moment(Farm.grounded(Vector3(gate.x, GHOST_EYE_HEIGHT, gate.y - 4.0)), 5.0)
	_send_state()


@rpc("authority", "call_local", "reliable")
func _sync_sheet(chosen: Dictionary, closed: Array) -> void:
	answers = chosen.duplicate()
	solved = closed.duplicate()
	for number: int in [1, 2]:
		vale.set_gate(number, stage_done(number))
	ghost_ai.cover = vale.region_cover(current_stage())


func _sheet_state() -> Dictionary:
	var stages := []
	for stage in range(1, 4):
		var fields := []
		for entry: Dictionary in SheetRules.STAGES[stage - 1]:
			fields.append({"id": entry.id, "label": entry.label, "value": answers.get(entry.id, "")})
		stages.append({"title": STAGE_TITLES[stage - 1], "solved": stage_done(stage),
			"open": stage <= current_stage(), "fields": fields})
	return {"stages": stages, "options": Array(sheet_options())}


func _clue_page(intro: String) -> String:
	var blocks := PackedStringArray()
	if not intro.is_empty():
		blocks.append(intro)
	for i in range(DOCUMENTS):
		if _checked(i):
			blocks.append("[url=%d][color=#%s]%s  ▸ abrir[/color][/url]\n%s" % [i, PilotUI.UI.STAMP_RED.to_html(false),
				_document_title(i), MarkedText.bbcode(_document_text(i), marks.get(i, []))])
	return "\n\n".join(blocks) if not blocks.is_empty() else "Nenhuma pista registrada."


## A etapa só fecha quando a ficha dela confere.
func stage_done(stage: int) -> bool:
	return solved[stage - 1]


## Etapa em aberto (1 a 3); 3 continua valendo depois de tudo reunido.
func current_stage() -> int:
	if not stage_done(1):
		return 1
	return 2 if not stage_done(2) else 3


## Vulto parado, sem atacar. Ignorado se a aparição já está ocupada.
func show_moment(at: Vector3, seconds: float) -> bool:
	if not moments_enabled or ghost.visible or banished_for > 0.0 or grave_stage > 0:
		return false
	moment_left = seconds
	var yaw := 0.0
	var nearest := _nearest_ghost_target()
	if nearest != 0:
		var toward: Vector3 = (hunters[nearest] as Hunter).position - at
		yaw = atan2(-toward.x, -toward.z)
	_set_apparition.rpc(at, yaw, true, false)
	_ghost_whisper.rpc(at)
	return true


func _place_behind(hunter: Hunter, gap: float) -> void:
	var at := hunter.position + hunter.global_basis.z * gap
	at.y = Farm.terrain_height(at.x, at.z) + GHOST_EYE_HEIGHT
	ghost.position = at
	var toward := hunter.position - at
	ghost.rotation.y = atan2(-toward.x, -toward.z)
	ghost_ai.focus = hunter.position
	moment_left = 0.0


## Prova-chave: susto às costas de quem achou, sem dano.
func _scare_behind(id: int) -> void:
	if not moments_enabled or banished_for > 0.0:
		return
	_place_behind(hunters[id], 3.5)
	ghost_ai.scare()
	ghost_ai.windup = GhostAI.SCARE_WINDUP
	_sync_apparition()
	_ghost_cry.rpc()


func _open_wrong_grave(id: int) -> void:
	var items: Array = supplies[id]
	items[1] = maxi(0, items[1] - 1)
	_notify(id, WRONG_GRAVE)
	banished_for = 0.0
	_place_behind(hunters[id], 3.0)
	attack_timer = 0.0
	ghost_ai.charge()
	_sync_apparition()
	_ghost_cry.rpc()


## Primeira entrada em cada região da etapa: um vulto breve ao longe.
func _watch_regions() -> void:
	var stage := current_stage()
	if stage in _regions_seen or intro_left > 0.0:
		return
	for id in peer_ids:
		var at: Vector3 = (hunters[id] as Hunter).position
		var inside := at.z < 9.0 and at.z > Farm.Terrain.GATE_ONE.y if stage == 1 \
			else (at.z < Farm.Terrain.GATE_ONE.y - 0.5 and at.z > Farm.Terrain.GATE_TWO.y if stage == 2 \
			else at.z < Farm.Terrain.GATE_TWO.y - 0.5)
		if health[id] == 0 or not inside:
			continue
		var spot: Vector3 = [Vector3(-10.8, 1.2, 5.6), Vector3(-15.3, 10.8, -30.8), Vector3(6.0, 1.2, -68.0)][stage - 1]
		if show_moment(Farm.grounded(spot), 2.8):
			_regions_seen.append(stage)
		return


func _ghost_in_weapon_sight(origin: Vector3, aim: Vector3, distance: float, allow_history: bool) -> bool:
	if not ghost.visible:
		return false
	if _aims_at_body(origin, aim, ghost.global_position, distance):
		return true
	if allow_history:
		var cutoff := Time.get_ticks_msec() - GUEST_SHOT_GRACE_MS
		for sample in _ghost_shot_history:
			if sample.timestamp_ms >= cutoff and _aims_at_body(origin, aim, sample.at, distance):
				return true
	return false



## O corpo tem quase 1,9 m: cabeça, peito e pernas contam como acerto.
func _aims_at_body(origin: Vector3, aim: Vector3, center: Vector3, distance: float) -> bool:
	for height: float in [0.0, 0.45, -0.65]:
		if _aims_at(origin, aim, center + Vector3.UP * height, distance, 0.7):
			return true
	return false

func _remember_ghost_position() -> void:
	var now := Time.get_ticks_msec()
	while not _ghost_shot_history.is_empty() and _ghost_shot_history[0].timestamp_ms < now - GUEST_SHOT_GRACE_MS:
		_ghost_shot_history.pop_front()
	_ghost_shot_history.append(GhostPositionSample.new(ghost.global_position, now))


func _update_ghost(delta: float) -> void:
	for id in cooldown:
		cooldown[id] = maxf(0.0, cooldown[id] - delta)
	if banished_for > 0.0:
		banished_for -= delta
		if banished_for > 0.0:
			return
		_sync_apparition()
	if ghost.visible:
		_remember_ghost_position()
	if vale != null and grave_stage == 3 and outcome == 0:
		attack_timer = maxf(0.0, attack_timer - delta)
		_update_siege(delta)
		_broadcast_ghost(delta)
		return
	if moment_left > 0.0:
		moment_left -= delta
		if moment_left > 0.0:
			return
		_set_apparition.rpc(ghost.position, ghost.rotation.y, false, false)
	if vale != null and outcome == 0:
		_watch_regions()
		if moment_left > 0.0:
			return
	attack_timer = maxf(0.0, attack_timer - delta)
	var idle := CharacterAnimator.GhostPose.FLOAT
	var windup := CharacterAnimator.GhostPose.LUNGE_TELEGRAPH
	var strike := CharacterAnimator.GhostPose.LUNGE_STRIKE
	var preys: Array[Dictionary] = []
	for id in peer_ids:
		if health[id] == 0:
			continue
		var hunter: Hunter = hunters[id]
		preys.append({"at": hunter.position, "ahead": -hunter.global_basis.z, "lit": hunter.lamp.visible,
			"sees": _sees_ghost(hunter), "noise": _noise.get(id, 0.0), "warded": _warded(id)})
	if preys.is_empty():
		return
	ghost_ai.lunging = _ghost_pose != idle
	_feed_needs()
	var at := ghost_ai.advance(delta * _pace(), ghost.position, _ghost_phase(), preys, _sightline)
	at.y = Farm.terrain_height(at.x, at.z) + GHOST_EYE_HEIGHT
	ghost.position = at
	_keep_out_of_circle()
	at = ghost.position
	if ghost.visible != ghost_ai.shown():
		var toward := ghost_ai.focus - at
		ghost.rotation.y = atan2(-toward.x, -toward.z)
		_sync_apparition()
	match ghost_ai.cue:
		GhostAI.Cue.CHARGE, GhostAI.Cue.SCARE:
			_ghost_cry.rpc()
		GhostAI.Cue.WHISPER:
			_ghost_whisper.rpc(at)
	var nearest := _reachable_ghost_target()
	if _ghost_pose == windup and health.get(_ghost_attack_target, 0) == 0:
		_set_ghost_attack_pose.rpc(idle, 0)
	if _ghost_pose == idle and ghost_ai.state == GhostAI.State.CHARGE and ghost_ai.attack_enabled and ghost_ai.windup <= 0.0 \
			and nearest != 0 and _ghost_gap(hunters[nearest]) < GHOST_WINDUP_RANGE and attack_timer == 0.0:
		_ghost_phase_left = GHOST_WINDUP_SECONDS
		_set_ghost_attack_pose.rpc(windup, nearest)
	elif _ghost_pose == windup:
		_ghost_phase_left -= delta
		if _ghost_phase_left <= 0.0:
			_ghost_phase_left = GHOST_STRIKE_SECONDS
			_set_ghost_attack_pose.rpc(strike, _ghost_attack_target)
	elif _ghost_pose == strike:
		_ghost_phase_left -= delta
	if _ghost_attack_target != 0:
		var target: Hunter = hunters[_ghost_attack_target]
		var offset := target.position - ghost.position
		offset.y = 0.0
		var desired := offset.normalized() * 5.4 * _pace() if _ghost_pose == strike and offset.length() > 0.9 else Vector3.ZERO
		_ghost_motion = _ghost_motion.move_toward(desired, (21.0 if _ghost_pose == strike else 7.5) * delta)
		if not _ghost_motion.is_zero_approx():
			ghost.position += _ghost_motion * delta
			ghost.position.y = Farm.terrain_height(ghost.position.x, ghost.position.z) + GHOST_EYE_HEIGHT
			_keep_out_of_circle()
		if _ghost_pose == strike and health[_ghost_attack_target] > 0 and _ghost_gap(target) < 1.2 \
				and attack_timer == 0.0 and _ghost_reaches(target) and not _in_circle(target.position):
			_ghost_phase_left = minf(_ghost_phase_left, 0.22)
			_wound(_ghost_attack_target)
	if _ghost_pose == strike and _ghost_phase_left <= 0.0:
		_set_ghost_attack_pose.rpc(idle, 0)
		if attack_timer > 0.0:
			ghost_ai.strike()
			_sync_apparition()
	_broadcast_ghost(delta)


## O quanto cada caçador se faz ouvir, medido pelo deslocamento no anfitrião.
func _listen(delta: float) -> void:
	_noise_clock += delta
	if _noise_clock < NOISE_SAMPLE:
		return
	for id in peer_ids:
		var at: Vector3 = (hunters[id] as Hunter).position
		var from: Vector3 = _noise_from.get(id, at)
		var speed := Vector2(at.x - from.x, at.z - from.z).length() / _noise_clock
		_noise_from[id] = at
		_noise[id] = 0.0
		for level: Array in NOISE_SPEEDS:
			# Acima de 20 m/s é teleporte (chegada, teste), não passo.
			if speed > level[0] and speed < 20.0:
				_noise[id] = level[1]
				break
	_noise_clock = 0.0


func _warded(id: int) -> bool:
	var bag: Array = loadout.get(id, [])
	return 3 in bag or (4 in bag and supplies[id][1] > 0)


## A raiva cresce com as provas; o celeiro puxa o rastro de volta a partir da 2ª etapa.
func _feed_needs() -> void:
	if vale == null:
		return
	ghost_ai.anger = targets_checked.slice(0, PROOFS.size()).count(true) / float(PROOFS.size())
	ghost_ai.guarded.assign([Farm.BARN_CENTER, Farm.CHAPEL_CENTER, vale.house_clue_at])
	ghost_ai.home = Farm.BARN_CENTER if current_stage() >= 2 and grave_stage == 0 else Vector3.INF


## Onde ele anda, mesmo sem ser visto, ficam pegadas (só depois da primeira prova).
func _leave_tracks() -> void:
	var offset := ghost.position - _stride_from
	offset.y = 0.0
	var gap := offset.length()
	if gap < STRIDE:
		return
	_stride_from = ghost.position
	if gap > STRIDE_BREAK or banished_for > 0.0 or _ghost_phase() == GhostAI.Phase.DORMANT:
		return
	_stride_side = -_stride_side
	_stamp_track.rpc(ghost.position, atan2(-offset.x, -offset.z), _stride_side)


@rpc("authority", "call_local", "reliable")
func _stamp_track(at: Vector3, yaw: float, side: int) -> void:
	if outcome == 0:
		tracks.stamp(at, yaw, side, Farm.terrain_height(at.x, at.z))


func _broadcast_ghost(delta: float) -> void:
	ghost_timer += delta
	if ghost_timer >= 0.08:
		ghost_timer = 0.0
		_update_ghost_position.rpc(ghost.position)


## A assombração cresce com a investigação: espreita, assusta e por fim fere.
func _ghost_phase() -> GhostAI.Phase:
	if grave_stage > 0:
		return GhostAI.Phase.LATE
	if vale == null or not moments_enabled or not targets_checked.has(true):
		return GhostAI.Phase.DORMANT
	return [GhostAI.Phase.EARLY, GhostAI.Phase.MID, GhostAI.Phase.HUNT][current_stage() - 1]


func _sightline(feet: Vector3, spot: Vector3) -> bool:
	return _clear_line(feet + Vector3.UP * Hunter.EYE_HEIGHT, Farm.grounded(Vector3(spot.x, 1.4, spot.z)))


func _sees_ghost(hunter: Hunter) -> bool:
	if not ghost.visible:
		return false
	if _beam_on_ghost(hunter):
		return true
	var origin := hunter.head.global_position
	return (-hunter.head.global_basis.z).angle_to(ghost.global_position - origin) <= deg_to_rad(SIGHT_ANGLE) \
		and _clear_line(origin, ghost.global_position)


func _beam_on_ghost(hunter: Hunter) -> bool:
	if not hunter.lamp.visible or not ghost.visible:
		return false
	var origin := hunter.head.global_position
	var offset := ghost.global_position - origin
	return offset.length() <= hunter.lamp.spot_range \
		and (-hunter.head.global_basis.z).angle_to(offset) <= deg_to_rad(hunter.lamp.spot_angle) \
		and _clear_line(origin, ghost.global_position)


func _ghost_gap(hunter: Hunter) -> float:
	return hunter.position.distance_to(ghost.position - Vector3.UP * GHOST_EYE_HEIGHT)


func _nearest_ghost_target() -> int:
	var nearest := 0
	var gap := INF
	for id in peer_ids:
		if health[id] == 0:
			continue
		var dist := _ghost_gap(hunters[id])
		if dist < gap:
			nearest = id
			gap = dist
	return nearest


## O raio parte do caçador para também barrar o golpe com o fantasma dentro da parede.
func _ghost_reaches(hunter: Hunter) -> bool:
	return _clear_line(hunter.position + Vector3.UP * GHOST_EYE_HEIGHT, ghost.position)


func _reachable_ghost_target() -> int:
	var nearest := 0
	var gap := INF
	for id in peer_ids:
		if health[id] == 0 or not _ghost_reaches(hunters[id]):
			continue
		var dist := _ghost_gap(hunters[id])
		if dist < gap:
			nearest = id
			gap = dist
	return nearest


func _interpolate_ghost(delta: float) -> void:
	ghost.position = ghost.position.lerp(_ghost_snapshot, 1.0 - exp(-13.0 * delta))


func _update_ghost_visual(delta: float) -> void:
	var velocity := ghost.position - _ghost_visual_at
	_ghost_visual_at = ghost.position
	var speed := Vector2(velocity.x, velocity.z).length() / maxf(delta, 0.0001)
	_ghost_visual_speed = lerpf(_ghost_visual_speed, minf(speed, 5.4), 1.0 - exp(-9.0 * delta))
	var nearest := _ghost_attack_target if _ghost_attack_target != 0 else _nearest_ghost_target()
	var look_pitch := 0.0
	if nearest != 0:
		var target: Hunter = hunters[nearest]
		if ghost.visible or _ghost_attack_target != 0:
			var look := target.head.global_position - ghost.global_position - Vector3.UP * 0.45
			var distance := Vector2(look.x, look.z).length()
			if distance > 0.10:
				var heading := atan2(-look.x, -look.z)
				ghost.rotation.y = rotate_toward(ghost.rotation.y, heading, 4.7 * delta)
				look_pitch = clampf(atan2(look.y, distance), -0.68, 0.68)
	ghost_animator.update_ghost(delta, _ghost_pose, _ghost_visual_speed / 3.0, look_pitch)


@rpc("authority", "call_remote", "unreliable_ordered")
func _update_ghost_position(at: Vector3) -> void:
	_ghost_snapshot = at


func _sync_apparition() -> void:
	_set_apparition.rpc(ghost.position, ghost.rotation.y, ghost_ai.shown(), banished_for > 0.0)


@rpc("authority", "call_local", "reliable")
func _set_ghost_attack_pose(pose: CharacterAnimator.GhostPose, target: int) -> void:
	_ghost_pose = pose
	_ghost_attack_target = target


@rpc("authority", "call_local", "reliable")
func _set_apparition(at: Vector3, yaw: float, seen: bool, dispersed: bool) -> void:
	var repelled := dispersed and not ghost_dispersed
	_ghost_shot_history.clear()
	# Quem some deixa a marca dos dois pés, virada para quem ele observava.
	if ghost.visible and not seen and outcome == 0:
		for side: int in [-1, 1]:
			tracks.stamp(ghost.position, ghost.rotation.y, side, Farm.terrain_height(ghost.position.x, ghost.position.z))
	ghost.position = at
	ghost.rotation.y = yaw
	_ghost_snapshot = at
	_ghost_visual_at = at
	_ghost_motion = Vector3.ZERO
	_ghost_visual_speed = 0.0
	_ghost_phase_left = 0.0
	_set_ghost_attack_pose(CharacterAnimator.GhostPose.FLOAT, 0)
	ghost.visible = seen and outcome == 0
	ghost_dispersed = dispersed
	if repelled:
		_play_ghost(1.20)


@rpc("authority", "call_local", "reliable")
func _ghost_cry() -> void:
	_play_ghost(0.68)


@rpc("authority", "call_local", "reliable")
func _ghost_whisper(at: Vector3) -> void:
	if not ghost.visible:
		ghost.position = at
		_ghost_snapshot = at
	_play_ghost(0.55)


func _play_ghost(pitch: float) -> void:
	if outcome == 0 and ghost_sound.stream != null:
		ghost_sound.pitch_scale = pitch
		ghost_sound.play()
		whisper_cooldown = 9.0


@rpc("authority", "call_local", "reliable")
func _play_gesture(id: int, gesture: StringName) -> void:
	(hunters[id] as Hunter).play_gesture(gesture)


@rpc("authority", "call_local", "reliable")
func _play_impact(id: int, slot: int, at: Vector3) -> void:
	(hunters[id] as Hunter).play_impact(slot, at)


@rpc("authority", "call_local", "reliable")
func _play_reload(id: int) -> void:
	var hunter: Hunter = hunters[id]
	hunter.play_reload()


@rpc("authority", "call_local", "reliable")
func _spirit_hit(at: Vector3, shooter: int) -> void:
	SpiritBurst.spawn(self, at)
	if shooter == multiplayer.get_unique_id():
		hud.hit_marker()


@rpc("authority", "call_local", "reliable")
func _play_attack(id: int, slot: int) -> void:
	var hunter: Hunter = hunters[id]
	hunter.play_attack(slot)


func _trigger_horror_event() -> void:
	var alive: Array = []
	for id in peer_ids:
		if health[id] > 0:
			alive.append(id)
	if alive.is_empty():
		return
	if banished_for > 0.0:
		return
	if ghost.position.distance_to(Farm.grounded(Farm.TRUNK)) <= RADIO_RANGE and randi() % 3 == 0:
		_horror_car.rpc()
		return
	var near: Array = alive.filter(func(id: int) -> bool:
		return (hunters[id] as Hunter).position.distance_to(ghost.position) <= WHISPER_RANGE)
	if near.is_empty():
		return
	var target: int = near[randi() % near.size()]
	if target == multiplayer.get_unique_id():
		_horror_whisper(ghost.position)
	else:
		_horror_whisper.rpc_id(target, ghost.position)


@rpc("authority", "call_remote", "reliable")
func _horror_whisper(at: Vector3) -> void:
	if outcome != 0 or horror_sound == null or horror_sound.stream == null:
		return
	horror_sound.position = at
	horror_sound.pitch_scale = randf_range(0.45, 0.7)
	horror_sound.play()


@rpc("authority", "call_local", "reliable")
func _horror_car() -> void:
	if outcome != 0:
		return
	car_flicker_left = 4.2


func _update_revives(delta: float) -> void:
	if outcome != 0:
		return
	for id in revive_time.keys():
		var partner := _downed_partner(id)
		if partner == 0 or health[id] == 0:
			_stop_reviving(id)
			continue
		revive_time[id] += delta
		if revive_time[id] >= REVIVE_SECONDS:
			_stop_reviving(id)
			health[partner] = 50
			_notify(id, "Parceiro de pé. Continuem juntos.")
			_notify(partner, "De pé outra vez. Não fiquem parados.")
			_send_state()


func _stop_reviving(id: int) -> void:
	if revive_time.erase(id):
		_set_revive_pose.rpc(id, false)


@rpc("authority", "call_local", "reliable")
func _set_revive_pose(id: int, active: bool) -> void:
	var hunter: Hunter = hunters[id]
	hunter.reviving = active and not hunter.downed


func _loadout_limit() -> int:
	return SoloRules.LOADOUT_LIMIT if _solo() else LOADOUT_LIMIT


func _solo() -> bool:
	return peer_ids.size() == 1


func _everyone_downed() -> bool:
	for peer in peer_ids:
		if health[peer] > 0:
			return false
	return true


func _downed_partner(id: int) -> int:
	var hunter: Hunter = hunters[id]
	for partner in peer_ids:
		if partner != id and health[partner] == 0:
			var other: Hunter = hunters[partner]
			if hunter.position.distance_to(other.position) <= REVIVE_DISTANCE and _clear_line(hunter.head.global_position, other.head.global_position):
				return partner
	return 0


func _clear_line(from: Vector3, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from, to, 1)
	return get_world_3d().direct_space_state.intersect_ray(query).is_empty()


func _aims_at(origin: Vector3, aim: Vector3, at: Vector3, max_range: float, radius: float) -> bool:
	var offset := at - origin
	var depth := aim.dot(offset)
	return depth > 0.0 and offset.length() <= max_range and (offset - depth * aim).length() <= radius and _clear_line(origin, at)


func _target_at(origin: Vector3, aim: Vector3) -> int:
	var best := -1
	var best_offset := INF
	for i in range(targets.size()):
		if _aims_at(origin, aim, targets[i], 3.0, 0.72):
			var offset: Vector3 = targets[i] - origin
			var lateral := (offset - aim.dot(offset) * aim).length()
			if lateral < best_offset:
				best = i
				best_offset = lateral
	return best


## Id de quem carrega o item, ou 0 se ele ainda está na maleta.
func _holder(slot: int) -> int:
	for id: int in loadout:
		if slot in loadout[id]:
			return id
	return 0


func _held_by_partner(slot: int) -> String:
	return "Com o parceiro: %s." % ITEM_LABELS[slot - 1]


func _cradle_prompt(slot: int) -> String:
	var label: String = ITEM_LABELS[slot - 1]
	var holder := _holder(slot)
	if holder == multiplayer.get_unique_id():
		return "[Clique] Devolver %s" % label
	if holder != 0:
		return _held_by_partner(slot)
	var stock := " (%d cartuchos na maleta)" % trunk_shells if slot == 2 else ""
	return "[Clique] Pegar %s%s\n%s" % [label, stock, ITEM_HINTS[slot - 1]]


## A tecla do ritual é a posição do item na carga de quem olha a cova.
func _ritual_prompt() -> String:
	if grave_stage == 0:
		return RITUAL_PROMPTS[0]
	var item := 4 if grave_stage == 1 else 5
	var key: int = loadout.get(multiplayer.get_unique_id(), []).find(item) + 1
	if key == 0 and _holder(item) != 0:
		return _held_by_partner(item)
	if key == 0:
		return "Peguem %s na maleta do Maverick." % ("o sal ritual" if item == 4 else "a gasolina e o isqueiro")
	return RITUAL_PROMPTS[grave_stage] % key


func _send_state() -> void:
	_apply_state.rpc(targets_checked, grave_stage, outcome, health, supplies, loadout, trunk_shells)
	_apply_state(targets_checked, grave_stage, outcome, health, supplies, loadout, trunk_shells)


@rpc("authority", "call_remote", "reliable")
func _apply_state(clues: Array, stage: int, result: int, hp: Dictionary, stock: Dictionary, kits: Dictionary, reserve: int) -> void:
	loadout = kits
	trunk_shells = reserve
	var taken: Array = []
	for bag: Array in loadout.values():
		taken.append_array(bag)
	trunk_case.show_taken(taken)
	for id in peer_ids:
		var hunter: Hunter = hunters[id]
		hunter.set_downed(hp[id] == 0)
	_sync_hands()
	if _ritual_animation_slot != 0 and stage >= _ritual_animation_slot - 2:
		var slot := _ritual_animation_slot
		var id := multiplayer.get_unique_id()
		if stage == slot - 2 and stock[id][slot - 3] < _ritual_animation_stock:
			local_hunter.equipment_view.play_ritual(slot)
		_ritual_animation_slot = 0
	if holding_rite and hp.get(multiplayer.get_unique_id(), 0) < health.get(multiplayer.get_unique_id(), 0):
		holding_rite = false
	while _recorded_clues.size() < clues.size():
		_recorded_clues.append(false)
	for i in range(clues.size()):
		if clues[i] and not _recorded_clues[i]:
			hud.flag_clue()
		_recorded_clues[i] = clues[i]
	targets_checked = clues
	grave_stage = stage
	for number: int in [1, 2]:
		vale.set_gate(number, stage_done(number))
	ghost_ai.cover = vale.region_cover(current_stage())
	outcome = result
	health = hp
	supplies = stock
	var local_id := multiplayer.get_unique_id()
	var bag: Array = loadout.get(local_id, [])
	if bag.is_empty():
		if kit != 0:
			kit = 0
			local_hunter.equipment_view.show_none()
			_set_flashlight(false)
	elif not kit in bag:
		kit = bag[0]
		local_hunter.equipment_view.select_slot(kit)
		_set_flashlight(kit == Equipment.FLASHLIGHT_SLOT)
	_sync_hands()
	farm.show_grave(stage)
	if result != 0:
		ghost.hide()
		for hunter: Hunter in hunters.values():
			hunter.reviving = false
		var defeat_text := DEFEAT_SOLO if _solo() else DEFEAT
		hud.show_result(result == 1, VICTORY + "\n" + VICTORY_HOOK if result == 1 else defeat_text)
		_sync_cursor()
		if result != 1 and not _defeat_played:
			_defeat_played = true
			_play_defeat()


## O resultado já está na tela; a cena passa por cima e devolve a ele.
func _play_defeat() -> void:
	var hidden: Array = [farm.get_node_or_null("maverick_v8_gt")]
	hidden.append_array(hunters.values())
	farm.set_headlight_power(0.0)
	var scene := Defeat.new()
	scene.finished.connect(_sync_cursor)
	var at := Vector3(-3.0, 0.0, 16.43)
	at.y = Terrain.height_at(at.x, at.z) + 0.02
	scene.play(self, hud, hidden, at, PI)


func _on_leave_pressed() -> void:
	if outcome == 1 and not departure_started:
		finish.hide()
		if multiplayer.is_server():
			_begin_departure()
		else:
			_request_departure.rpc_id(1)
		return
	leave_requested.emit()


func _begin_departure() -> void:
	if outcome != 1 or departure_started:
		return
	departure_started = true
	_start_transition.rpc(solved_before, falls > 0)


@rpc("any_peer", "call_remote", "reliable")
func _request_departure() -> void:
	if multiplayer.is_server():
		_begin_departure()


@rpc("authority", "call_local", "reliable")
func _start_transition(short: bool, hurt: bool) -> void:
	if dawn != null or outcome != 1:
		return
	departure_started = true
	finish.hide()
	pause_menu.hide()
	journal_panel.hide()
	ghost.hide()
	_show_parked(false)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	dawn = DawnReturn.new()
	dawn.name = "DawnReturn"
	dawn.hurt = hurt
	add_child(dawn)
	var seat := 0 if multiplayer.get_unique_id() == peer_ids[0] else 1
	dawn.build(short, seat, not _solo())
	dawn.light(farm)
	if dawn.model != null:
		farm._add_pentagram(dawn.model)
	dawn.skip.held.connect(_on_dawn_skip)


## Pular a volta: sozinho basta segurar; em dupla, os dois precisam.
func _on_dawn_skip() -> void:
	if _solo():
		_end_departure()
	elif multiplayer.is_server():
		_vote_dawn(1)
	else:
		_request_dawn_skip.rpc_id(1)


@rpc("any_peer", "call_remote", "reliable")
func _request_dawn_skip() -> void:
	if multiplayer.is_server():
		_vote_dawn(multiplayer.get_remote_sender_id())


func _vote_dawn(id: int) -> void:
	_dawn_votes[id] = true
	if _dawn_votes.size() >= peer_ids.size():
		_end_departure()


func _end_departure() -> void:
	if dawn == null or _dawn_over:
		return
	_finish_transition.rpc()


@rpc("authority", "call_local", "reliable")
func _finish_transition() -> void:
	_dawn_over = true
	leave_requested.emit()


func _notify(id: int, message: String) -> void:
	if id == multiplayer.get_unique_id():
		_show_notice(message)
	else:
		_show_notice.rpc_id(id, message)


@rpc("authority", "call_remote", "reliable")
func _show_notice(message: String) -> void:
	notice = message
	notice_time = 3.5


func _build_hud() -> void:
	atmosphere_post = AtmospherePost.new()
	add_child(atmosphere_post)
	atmosphere_post.bind_camera(local_hunter.camera)
	hud = PilotUI.new()
	add_child(hud)
	hud.build(CASE_TITLE, CASE_LOCATION)
	hud.resume_requested.connect(_set_pause_open.bind(false))
	hud.leave_requested.connect(_on_leave_pressed)
	hud.volume_changed.connect(_save_mix_volume)
	hud.reader_toggled.connect(_sync_cursor)
	hud.mark_requested.connect(_send_mark)
	hud.document_requested.connect(_open_from_journal)
	hud.enable_documents()
	hud.enable_sheet()
	hud.case_sheet.answer_requested.connect(_send_answer)
	hud.case_sheet.check_requested.connect(_send_check)
	hud.bind_wheel(_wheel_entries, func() -> int: return kit, _select_kit)
	action = hud.action
	journal = hud.journal
	journal_panel = hud.journal_panel
	pause_menu = hud.pause_menu
	finish = hud.finish
	finish_message = hud.finish_message


func _wheel_entries() -> Array:
	var id := multiplayer.get_unique_id()
	var bag: Array = loadout.get(id, [])
	var entries := PilotUI.wheel_entries(bag, supplies.get(id, []))
	# Na maleta, a roda segue a ordem de coleta e numera como as teclas numéricas.
	for entry: Dictionary in entries:
		entry["key"] = bag.find(entry.slot) + 1
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.key < b.key)
	return entries


func _save_mix_volume(linear: float, bus: StringName) -> void:
	_set_mix_volume(linear, bus)
	if Audio.save_settings(bus, linear) != OK:
		push_warning("Não foi possível salvar os ajustes de áudio.")


func _set_mix_volume(linear: float, bus: StringName) -> void:
	if bus == &"Music":
		_music_level = linear
		_apply_music_level()
	else:
		Audio.set_bus_linear(bus, linear)


## Só a aparição mexe no ponteiro: achar as provas é com os olhos dos caçadores.
func _emf_level(at: Vector3) -> int:
	return _reading(at.distance_to(ghost.position)) if ghost.visible else 1


func _cold_level(at: Vector3) -> int:
	if ghost.visible:
		return _reading(at.distance_to(ghost.position))
	return 1 if ghost_dispersed else mini(_reading(at.distance_to(ghost.position)), LURKING_COLD)


func _reading(distance: float) -> int:
	return 1 if is_inf(distance) else clampi(5 - int(distance / 1.9), 1, 5)


func _checked(index: int) -> bool:
	return index < targets_checked.size() and targets_checked[index]


func _grave_found() -> bool:
	return stage_done(1) and stage_done(2) and stage_done(3)


func _update_hud() -> void:
	var id := multiplayer.get_unique_id()
	var partner := 0
	if peer_ids.size() > 1:
		partner = peer_ids[1] if id == peer_ids[0] else peer_ids[0]
	hud.update_health(health[id])
	if kit == 1:
		var emf := _emf_level(local_hunter.position)
		var cold := _cold_level(local_hunter.position)
		var celsius := roundi(lerpf(Equipment.AMBIENT_CELSIUS, Equipment.COLDEST_CELSIUS, (cold - 1) / 4.0))
		var rose := emf > emf_level
		emf_level = emf
		local_hunter.equipment_view.set_emf(emf)
		local_hunter.equipment_view.set_cold(cold, celsius)
		if outcome == 0 and emf_sound.stream != null and not local_hunter.downed and rose:
			emf_sound.volume_db = -24.0 + emf * 1.5
			emf_sound.pitch_scale = 0.8 + emf * 0.08
			emf_sound.play()
	else:
		emf_level = 1
	var prompt := ""
	var revive_progress := -1.0
	var partner_distance := -1.0
	var bearing := 0.0
	if partner != 0 and health[partner] == 0:
		var other: Hunter = hunters[partner]
		var offset := other.global_position - local_hunter.global_position
		partner_distance = offset.length()
		var local_offset := local_hunter.global_basis.inverse() * offset
		bearing = atan2(local_offset.x, -local_offset.z)
	if not local_hunter.downed and _downed_partner(id) != 0:
		prompt = "Segure [E] para reanimar o parceiro."
		revive_progress = revive_elapsed / REVIVE_SECONDS
	elif not local_hunter.downed:
		if holding_rite and grave_stage == _rite_stage and RITE_SECONDS[_rite_stage] * hold_scale > 0.0:
			revive_progress = minf(1.0, rite_elapsed / (RITE_SECONDS[grave_stage] * hold_scale))
		elif grave_stage == 3 and burn_left > 0.0 and outcome == 0:
			revive_progress = 1.0 - burn_left / burn_seconds
		var seen := _target_at(local_hunter.head.global_position, -local_hunter.head.global_basis.z)
		if _target_document(seen) >= 0:
			prompt = "[E] Reler" if _checked(_target_document(seen)) else "[E] Examinar"
		elif seen >= FIRST_GRAVE_TARGET and seen < TRUNK_TARGET:
			if not _grave_found():
				prompt = GRAVE_LOCKED
			elif grave_stage == 0:
				prompt = RITUAL_PROMPTS[0]
			elif seen - FIRST_GRAVE_TARGET == vale.layout.correct and grave_stage < 3:
				prompt = _ritual_prompt()
		elif seen == TRUNK_TARGET:
			prompt = "[Clique] Pegar um item   ·   [E] Reabastecer"
	var cradle := _aimed_cradle()
	trunk_case.highlight(cradle)
	# Com a mira na maleta as mãos baixam, para o item empunhado não tapar os berços.
	local_hunter.equipment_view.visible = kit != 0 and not local_hunter.downed and cradle == 0
	if cradle != 0 and not holding_revive:
		prompt = _cradle_prompt(cradle)
	# Segurando um passo o anel pede o E; no cerco ele só mostra o fogo queimando.
	hud.set_ring_key("" if grave_stage == 3 and not holding_revive else "E")
	hud.update_field(local_hunter.downed, partner_distance, bearing, revive_progress, prompt, notice if notice_time > 0.0 else "")
	hud.update_ammo(kit == 2 and not local_hunter.downed, supplies[id][0], supplies[id][ammo_pocket])
	var clues := PackedStringArray()
	if outcome == 0 and not _grave_found():
		clues.append("Geada, de novo. Peguem o equipamento na maleta do porta-malas — cabem %d itens por caçador. Descubram quem era, como morreu e onde está." % _loadout_limit())
	for i in range(DOCUMENTS):
		if _checked(i):
			clues.append(_document(i).text)
	var entries := PackedStringArray(["DIÁRIO DE CAMPO\n%s • %s" % [CASE_TITLE, CASE_LOCATION]])
	entries.append_array(clues)
	var ritual := "Local do ritual ainda não confirmado."
	if outcome == 1:
		ritual = VICTORY + " " + VICTORY_HOOK
		entries.append(ritual)
	elif outcome == -1:
		ritual = DEFEAT_SOLO if _solo() else DEFEAT
		entries.append(ritual)
	elif _grave_found():
		ritual = RITUAL_LOG[grave_stage]
		entries.append(ritual)
	hud.set_clue_page(_clue_page(clues[0] if outcome == 0 and not _grave_found() else ""))
	hud.case_sheet.refresh(_sheet_state())
	hud.update_journal("\n\n".join(entries), "\n\n".join(clues) if not clues.is_empty() else "Nenhuma pista registrada.", "", ritual)
