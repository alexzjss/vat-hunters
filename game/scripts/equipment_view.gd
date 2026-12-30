extends Node3D

const MODEL_DIR := "res://assets/models/equipment/"
const HeroItems := preload("res://scripts/hero_items.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const HunterRig := preload("res://scripts/fp_hunter_rig.gd")
const TapeRecorder := preload("res://scripts/tape_recorder.gd")
const ItemProps := preload("res://scripts/item_props.gd")
const ItemAudio := preload("res://scripts/item_audio.gd")
const ItemFx := preload("res://scripts/item_fx.gd")
const DRAW_SOUNDS := ["draw_soft", "draw_metal", "draw_metal", "draw_liquid", "draw_liquid", "draw_soft", "draw_soft", "draw_soft", "draw_soft", "draw_soft", "draw_metal", "draw_liquid", "draw_metal", "draw_soft", "draw_soft", "draw_metal", "draw_soft", "draw_metal", "draw_soft", "draw_soft", "draw_soft", "draw_metal"]
## Cliques Geiger por segundo em cada nível do EMF (índice = nível).
const GEIGER_RATE := [0.0, 0.0, 3.0, 7.0, 13.0, 24.0]
const FLASHLIGHT_SLOT := 6
const UV_FLASHLIGHT_SLOT := 7
const RITUAL_CHALK_SLOT := 8
const FLARE_SLOT := 9
const TAPE_RECORDER_SLOT := 10
const FLARE_GUN_SLOT := 11
const MOLOTOV_SLOT := 12
const STUN_SLOT := 13
const CABLE_SLOT := 14
const FUSE_SLOT := 15
const BLADE_SLOT := 16
const CAMERA_SLOT := 17
const SICKLE_SLOT := 18
## Até aqui, os itens dos casos antigos; os seguintes são da investigação nova.
const LEGACY_SLOTS := 18
const THERMOMETER_SLOT := 19
const SAMPLES_SLOT := 20
const VIGIL_SLOT := 21
const LIGHTER_SLOT := 22
const BASE_SLOTS := 6
const ITEM_ASSETS := ["emf_reader", "winchester_1200", "iron_bar", "ritual_salt", "gas_can", "flashlight", "uv_flashlight", "ritual_chalk", "flare", "tape_recorder", "flare_gun", "molotov", "stun_gun", "power_cable", "fuses", "silver_blade", "instant_camera", "sickle", "thermometer", "sample_kit", "vigil_kit", "lighter"]
const SHOTGUN_FALLBACK := "salt_shotgun"
const LIGHTER_ASSET := "lighter"
const LIGHTER_AT := Vector3(-0.36, -0.035, 0.04)
const ITEM_AT := Vector3(0.21, -0.17, -0.46)
const FLASHLIGHT_AT := Vector3(-0.22, -0.17, -0.49)
const LED_ON := Color("#8ffa80")
const LED_OFF := Color("#263b28")
const COLD_ON := Color("#7fc8ff")
const COLD_OFF := Color("#233241")
## Noite de geada: perto de zero no ar parado, bem abaixo junto da aparição.
const AMBIENT_CELSIUS := 2
const COLDEST_CELSIUS := -8
const LOWERED := Vector3(0.015, -0.27, 0.065)
const SHOTGUN_MUZZLE := Vector3(0, 0.027, -0.465)
const FINGER_BONES := [
	&"thumb_1", &"thumb_2", &"index_1", &"index_2", &"middle_1", &"middle_2",
	&"ring_1", &"ring_2", &"pinky_1", &"pinky_2",
]
## Each pose stores translation, wrist rotation vector (radians), and thumb-to-pinky
## triples of proximal curl, distal curl and proximal spread (degrees).
const EMF_GRIP := [
	Vector3(0.07189, -0.04668, -0.0063), Vector3(-0.8831, 0.1533, -0.8234),
	[Vector3(20.1, 5.7, 1), Vector3(-19.6, 5.7, -2.6), Vector3(-18.6, 5.7, -15.5), Vector3(0.8, 5.7, -20.1), Vector3(20.1, 5.7, -20.1)],
]
const SHOTGUN_GRIP := [
	Vector3(0.00574, -0.08356, 0.10529), Vector3(-2.0664, 1.3984, -0.7619),
	[Vector3(20.1, 5.7, 12.4), Vector3(-33.2, 5.7, -11.5), Vector3(-20.6, 5.7, -13), Vector3(7.4, 5.7, -13.4), Vector3(20.1, 5.7, -20.1)],
]
const IRON_GRIP := [
	Vector3(-0.06895, -0.08414, 0.08323), Vector3(-1.3264, 0.2276, -1.2784),
	[Vector3(-31.7, -11.7, 18.8), Vector3(-56.4, -56.2, -4.2), Vector3(-65, -65.1, -14.9), Vector3(-68.6, -51.3, -13.3), Vector3(-41.4, -37.5, -0.6)],
]
const SALT_GRIP := [
	Vector3(0.06566, -0.0382, -0.02069), Vector3(-0.847, 0.3857, -0.3248),
	[Vector3(20.1, 5.7, -9.5), Vector3(-41.1, 5.7, 14.6), Vector3(-26.6, 5.7, 4.2), Vector3(7.3, -4.6, -7.8), Vector3(20.1, 5.7, -20.1)],
]
const GAS_GRIP := [
	Vector3(0.02359, 0.10626, -0.02682), Vector3(0.3111, -0.6412, 0.3746),
	[Vector3(14.3, 5.7, 20.1), Vector3(4.6, -27.2, -0.7), Vector3(18.8, -80.2, -20.1), Vector3(20.0, -36.6, -20.1), Vector3(20.1, 5.7, -19.3)],
]
const SHOTGUN_SUPPORT_GRIP := [
	Vector3(0.03173, -0.05268, -0.20885), Vector3(-1.5176, -2.6872, 1.353),
	[Vector3(20.1, 5.7, -5.3), Vector3(-34.8, 5.7, -7), Vector3(-27.2, 5.7, 4.6), Vector3(6, 5, 9.5), Vector3(20.1, 5.7, 20.1)],
]
const LIGHTER_GRIP := [
	Vector3(-0.01854, -0.08325, 0.09309), Vector3(-1.0266, -0.7043, 1.164),
	[Vector3(-31.7, 5.7, -20.1), Vector3(-34.3, 4, -19.9), Vector3(-80.2, -25.1, 20), Vector3(-49.9, -69.1, 9.2), Vector3(-46.7, -2.7, 20)],
]
const FLASHLIGHT_GRIP := [
	Vector3(-0.02465, -0.03968, 0.00916), Vector3(-0.2736, 1.4687, 0.1509),
	[Vector3(-13.5, 5.5, 2.3), Vector3(10.4, -15.3, -9.8), Vector3(4.1, -37.3, 6.3), Vector3(-13.7, -17, 14.4), Vector3(-35.5, -60.3, -15.6)],
]

## Character grips fitted to each Hunter's hand mesh so no skin or sleeve enters the item: contact,
## inward normal, rail, clearance, thumb-to-pinky joint curls, thumb spread, shoulder and elbow pole.
const CHARACTER_GRIPS := {
	"characters/hunter_1": {
		"LeitorEMF": [
			Vector3(0.0691, -0.0285, -0.0044), Vector3(-0.8801, 0.4173, 0.2264), Vector3(0.4328, 0.9012, 0.0212), 0.0387,
			[Vector3(21.2, 28.2, 29.5), Vector3(74.9, 73.1, 32.1), Vector3(65.6, 74.3, 32.8), Vector3(70.1, 70.8, 34.4), Vector3(55.7, 73.8, 35.4)],
			Vector2(-1.1, 42.3), Vector3(0.1715, -0.33, -0.2083), Vector3(0.5135, -0.4944, -0.1202),
		],
		"EspingardaDeSal": [
			Vector3(0.0112, -0.0406, 0.0773), Vector3(-0.8573, 0.5072, 0.088), Vector3(0.4497, 0.821, -0.3518), 0.0579,
			[Vector3(23.8, 5.8, 25.2), Vector3(25.3, 10.5, 18.3), Vector3(37.9, 12.6, 54.1), Vector3(37.7, 49.5, 52.1), Vector3(27.2, 48.3, 54)],
			Vector2(12.9, 33.4), Vector3(0.2956, -0.4753, -0.2495), Vector3(0.5625, -0.2746, -0.0908),
		],
		"Forend": [
			Vector3(-0.0173, 0.0172, -0.2346), Vector3(-0.0609, 0.9564, -0.2858), Vector3(-0.5409, -0.2722, -0.7958), 0.088,
			[Vector3(45.7, 45.2, 60), Vector3(51.6, 76.3, 39.1), Vector3(46.8, 64.5, 39.3), Vector3(49.7, 78.5, 5.8), Vector3(53.9, 72.5, 11.8)],
			Vector2(-14.3, 45.7), Vector3(-0.1912, -0.6065, -0.0707), Vector3(-0.5318, -0.4715, -0.2567),
		],
		"Sal": [
			Vector3(0.0079, -0.0012, 0.0016), Vector3(-0.8077, 0.426, 0.4076), Vector3(0.4218, 0.9006, -0.1055), 0.103,
			[Vector3(6.6, 34.1, 34.2), Vector3(62.6, 54.5, 37.9), Vector3(51.1, 54, 42.9), Vector3(44.1, 63, 38.4), Vector3(17.2, 66.1, 38.2)],
			Vector2(-22.1, 33.1), Vector3(0.4452, -0.4732, -0.1069), Vector3(0.5586, -0.4326, -0.2225),
		],
	},
	"characters/hunter_2": {
		"LeitorEMF": [
			Vector3(0.0688, -0.0347, -0.0021), Vector3(-0.8717, 0.4778, 0.1087), Vector3(0.4872, 0.8687, 0.0896), 0.038,
			[Vector3(17.6, 17.6, 22.8), Vector3(54.9, 73.2, 53.6), Vector3(58.5, 70.6, 50.6), Vector3(51.7, 68.2, 39.6), Vector3(38.7, 64.5, 40.7)],
			Vector2(-16.1, 35.5), Vector3(0.1658, -0.3837, -0.2097), Vector3(0.474, -0.4553, -0.1014),
		],
		"EspingardaDeSal": [
			Vector3(0.0126, -0.0414, 0.075), Vector3(-0.887, 0.4411, 0.1364), Vector3(0.3498, 0.835, -0.4248), 0.057,
			[Vector3(22, 11.3, 24.6), Vector3(28.5, 4.2, 13.3), Vector3(33.9, 11.5, 49.5), Vector3(43.8, 46.6, 52.9), Vector3(25.5, 47.6, 55.9)],
			Vector2(6.7, 34.9), Vector3(0.2713, -0.4292, -0.2346), Vector3(0.6256, -0.307, -0.0709),
		],
		"Forend": [
			Vector3(-0.0129, 0.0047, -0.2085), Vector3(-0.5521, 0.8251, 0.12), Vector3(-0.4841, -0.2001, -0.8518), 0.0786,
			[Vector3(30.6, 32.9, 55.8), Vector3(43.4, 17.8, 14), Vector3(39.4, 41.5, 34.2), Vector3(53.4, 25.9, 42.6), Vector3(49.5, 43.8, 39.9)],
			Vector2(-34.7, 32), Vector3(-0.036, -0.4982, 0.0647), Vector3(-0.4941, -0.481, -0.1706),
		],
		"Sal": [
			Vector3(0.0081, -0.0175, -0.0037), Vector3(-0.8367, 0.4134, 0.3593), Vector3(0.397, 0.9097, -0.122), 0.1011,
			[Vector3(13.5, 17, 8.9), Vector3(48.8, 57.2, 49.3), Vector3(47.8, 57.1, 44.3), Vector3(35.7, 59.9, 36.6), Vector3(23.7, 48.7, 34.9)],
			Vector2(-9.8, 23.7), Vector3(0.277, -0.4261, -0.1886), Vector3(0.5383, -0.4811, -0.1247),
		],
	},
}
## Itens da investigação: contato, para dentro, trilho, folga, dedos e inclinação
## do item para quem olha. Cabo de pistola pela direita; estojos, palma por baixo.
const FIELD_GRIPS := {
	"Thermometer": [Vector3(0.0, -0.072, 0.050), Vector3.LEFT, Vector3(0, 0.93, -0.36), 0.031, Vector3(58, 74, 52), 0.0],
	"SampleKit": [Vector3(0.02, -0.021, 0.035), Vector3.UP, Vector3.RIGHT, 0.046, Vector3(5, 9, 6), 0.30],
	"VigilKit": [Vector3(0.02, -0.026, 0.030), Vector3.UP, Vector3.RIGHT, 0.044, Vector3(5, 9, 6), 0.25],
	"Lighter": [Vector3(0.0, -0.060, 0.022), Vector3.LEFT, Vector3(0, 0.95, -0.3), 0.020, Vector3(50, 74, 60), 0.0],
}
## Palma por baixo: o polegar fica rente, sem atravessar o fundo.
const FLAT_THUMB := Vector3(-24, -12, -6)
const RIGHT_GRIPS := [EMF_GRIP, SHOTGUN_GRIP, IRON_GRIP, SALT_GRIP, GAS_GRIP]
const MASS := [0.75, 1.55, 1.42, 0.8, 1.65, 0.7, 0.72, 0.16, 0.62, 0.9, 0.9, 1.0, 0.8, 1.3, 0.6, 0.7, 0.8, 1.0, 0.6, 0.9, 0.9, 0.4]

var slot_count := FLASHLIGHT_SLOT
var avatar_asset := ""
var flare_enabled := false
var arms_asset := ""
var grips: Array[HunterRig.Grip] = []
var revive_grip: HunterRig.Grip
var items: Array[Node3D] = []
var leds: Array[StandardMaterial3D] = []
var cold_leds: Array[StandardMaterial3D] = []
var temperature_display: Label3D
var emf_needle: Node3D
## Ponteiro do termômetro.
var gauge: Node3D
var _gauge_at := 0.5
## Zumbido de rede no lugar dos estalos: a leitura vem de um aparelho ligado.
var em_hum := false
## Ângulo do ponteiro em 0 e em 5.
const EMF_SWING := Vector2(150, 30)
var flashlight_lens: StandardMaterial3D
var uv_flashlight_lens: StandardMaterial3D
var selected := 1
var em_level := 0
var cold_level := 0
var motion: Tween
var transition: Tween
var muzzle_flash: Node3D
var fuel_flame: Node3D
var forend: Node3D
var can_grip: Node3D
var lighter_grip: Node3D
var revive_hand: Node3D
var shown := 0
var pace := 0.0
var phase := 0.0
var breath := 0.0
var lag := Vector3.ZERO
var look_delta := Vector2.ZERO
var _angular_sway := Vector3.ZERO
var _pace_blend := 0.0
var _threat_target := 0.0
var threat := 0.0
var _breathing_phase := 0.0
var _camera_kick := Vector3.ZERO
var _camera_shift := 0.0
var _crouch := 0.0
var _geiger_wait := 0.0
var _static_wait := 0.0
var _buzz_wait := 0.0
var _slap_wait := 0.0
var _dips := 0
var _dip_window := 0.0
var _uv_player: AudioStreamPlayer
var _reviving := false
var _revive_weight := 0.0


func _ready() -> void:
	var runner := HunterRig.new()
	var has_character := runner.load_character(avatar_asset)
	var right_arm: Node3D
	var left_arm: Node3D
	if has_character:
		arms_asset = avatar_asset
	else:
		right_arm = _load_model("fp_arm_right")
		left_arm = _load_model("fp_arm_left")
	var emf := _item("LeitorEMF")
	_build_emf(emf)
	var shotgun := _item("EspingardaDeSal")
	forend = _pivot(shotgun, "Forend")
	_mount_shotgun(shotgun)
	muzzle_flash = _flame(shotgun, SHOTGUN_MUZZLE, 0.090)
	muzzle_flash.rotation.x = -PI / 2.0
	muzzle_flash.hide()
	var iron := _item("BarraDeFerro")
	_mount_model(iron, ITEM_ASSETS[2])
	var salt := _item("Sal")
	_mount_model(salt, ITEM_ASSETS[3])
	var fuel := _item("GasolinaIsqueiro")
	can_grip = _pivot(fuel, "CanGrip")
	lighter_grip = _pivot(fuel, "LighterGrip")
	lighter_grip.position = LIGHTER_AT
	_mount_model(can_grip, ITEM_ASSETS[4])
	_mount_model(lighter_grip, LIGHTER_ASSET)
	var flashlight := _item("Lanterna")
	_build_flashlight(flashlight)
	var uv_flashlight := _item("LanternaUV")
	if slot_count >= UV_FLASHLIGHT_SLOT:
		_build_uv_flashlight(uv_flashlight)
	var chalk := _item("GizDeCirculo")
	if slot_count >= RITUAL_CHALK_SLOT:
		_build_ritual_chalk(chalk)
	var flare := _item("Sinalizador")
	if flare_enabled:
		_build_flare(flare)
	var recorder := _item("GravadorDeFita")
	_build_tape_recorder(recorder)
	var flare_gun := _item("PistolaSinalizadora")
	var bottle := _item("Coquetel")
	var stun := _item("ArmaDeChoque")
	var cable := _item("CaboDeForca")
	var fuses := _item("Fusiveis")
	var blade := _item("LaminaDePrata")
	var camera := _item("CameraInstantanea")
	var sickle := _item("Foice")
	var field_items: Array[Node3D] = []
	for asset: String in ITEM_ASSETS.slice(LEGACY_SLOTS):
		# O suporte existe sempre, um por item; o modelo, só nos casos novos.
		var holder := _item(asset.to_pascal_case())
		if slot_count > LEGACY_SLOTS:
			var prop := ItemProps.build(asset)
			holder.add_child(prop)
			_configure_meshes(prop)
			field_items.append(holder)
	if not field_items.is_empty():
		gauge = field_items[0].find_child("Needle", true, false) as Node3D
	if slot_count >= SICKLE_SLOT:
		var blade_prop := ItemProps.build("sickle")
		sickle.add_child(blade_prop)
		_configure_meshes(blade_prop)
		blade_prop.rotation_degrees.x = 60.0
	if slot_count >= CAMERA_SLOT:
		for pair: Array in [[blade, "silver_blade"], [camera, "instant_camera"]]:
			var prop := ItemProps.build(pair[1])
			(pair[0] as Node3D).add_child(prop)
			_configure_meshes(prop)
			if pair[1] == "silver_blade":
				prop.rotation_degrees.x = 60.0
	if slot_count >= FUSE_SLOT:
		for pair: Array in [[stun, "stun_gun"], [cable, "power_cable"], [fuses, "fuses"]]:
			var prop := ItemProps.build(pair[1])
			(pair[0] as Node3D).add_child(prop)
			_configure_meshes(prop)
	if slot_count >= MOLOTOV_SLOT:
		for pair: Array in [[flare_gun, "flare_gun"], [bottle, "molotov"]]:
			var prop := ItemProps.build(pair[1])
			(pair[0] as Node3D).add_child(prop)
			_configure_meshes(prop)
	fuel_flame = _flame(lighter_grip, Vector3(0.003, 0.054, 0), 0.044)
	fuel_flame.hide()
	revive_hand = _pivot(self, "ReviveHand")
	revive_hand.hide()
	if has_character:
		_mount_fitted(runner, emf, "Right")
		_mount_fitted(runner, shotgun, "Right")
		_mount_fitted(runner, forend, "Left")
		grips.append(runner.mount(iron, "Right", Vector3(-0.013, -0.094, 0.061), Vector3.LEFT, Vector3(0, 0.87, -0.50), 0.036, Vector3(49, 67, 48)))
		_mount_fitted(runner, salt, "Right")
		grips.append(runner.mount(can_grip, "Right", Vector3(0.015, 0.111, -0.049), Vector3.DOWN, Vector3.LEFT, 0.023, Vector3(55, 70, 43)))
		grips.append(runner.mount(lighter_grip, "Left", Vector3(0, -0.043, 0.033), Vector3.RIGHT, Vector3.UP, 0.046, Vector3(58, 66, 42)))
		grips.append(runner.mount(flashlight, "Left", Vector3(0, 0, 0.067), Vector3.RIGHT, Vector3.FORWARD, 0.054, Vector3(36, 54, 40)))
		if slot_count >= UV_FLASHLIGHT_SLOT:
			grips.append(runner.mount(uv_flashlight, "Left", Vector3(0, -0.004, 0.035), Vector3.RIGHT, Vector3.FORWARD, 0.029, Vector3(44, 64, 46)))
		if slot_count >= RITUAL_CHALK_SLOT:
			grips.append(runner.mount(chalk, "Right", Vector3(0.008, -0.036, -0.006), Vector3.LEFT, Vector3(0, 0.85, -0.52), 0.018, Vector3(42, 54, 38)))
		if flare_enabled:
			grips.append(runner.mount(flare, "Right", Vector3(0.004, -0.057, 0.035), Vector3.LEFT, Vector3(0, 0.87, -0.50), 0.030, Vector3(43, 58, 42)))
		if slot_count >= MOLOTOV_SLOT:
			grips.append(runner.mount(flare_gun, "Right", Vector3(0, -0.05, 0.06), Vector3.LEFT, Vector3(0, 0.95, -0.3), 0.024, Vector3(48, 62, 40)))
			grips.append(runner.mount(bottle, "Right", Vector3(0.004, -0.02, 0.01), Vector3.LEFT, Vector3(0, 1, 0), 0.043, Vector3(36, 48, 34)))
		if slot_count >= FUSE_SLOT:
			grips.append(runner.mount(stun, "Right", Vector3(0, -0.04, 0.02), Vector3.LEFT, Vector3(0, 0.95, -0.3), 0.028, Vector3(46, 60, 40)))
			grips.append(runner.mount(cable, "Right", Vector3(0.09, -0.01, 0.0), Vector3.LEFT, Vector3(0, 0.2, -1), 0.02, Vector3(48, 62, 40)))
			grips.append(runner.mount(fuses, "Right", Vector3(0.0, -0.03, 0.02), Vector3.LEFT, Vector3(0, 0.9, -0.4), 0.03, Vector3(36, 50, 34)))
		if slot_count >= CAMERA_SLOT:
			grips.append(runner.mount(blade, "Right", Vector3(0, -0.012, 0.007), Vector3.LEFT, Vector3(0, 0.87, -0.50), 0.02, Vector3(46, 62, 44)))
			grips.append(runner.mount(camera, "Right", Vector3(0.055, -0.03, 0.02), Vector3.LEFT, Vector3(0, 1, -0.1), 0.032, Vector3(36, 48, 34)))
		if slot_count >= SICKLE_SLOT:
			grips.append(runner.mount(sickle, "Right", Vector3(0, -0.012, 0.007), Vector3.LEFT, Vector3(0, 0.87, -0.50), 0.02, Vector3(46, 62, 44)))
		for holder in field_items:
			var hold: Array = FIELD_GRIPS[String(holder.name)]
			var tilt := Basis(Vector3.RIGHT, hold[5])
			(holder.get_child(0) as Node3D).basis = tilt
			var grip := runner.mount(holder, "Right", tilt * hold[0], tilt * hold[1], tilt * hold[2], hold[3], hold[4])
			if hold[1] == Vector3.UP:
				grip.digit_curls[0] = FLAT_THUMB
			grips.append(grip)
		grips.append(runner.mount(recorder, "Right", Vector3(0.035, -0.036, 0.03), Vector3.UP, Vector3.RIGHT, 0.044, Vector3(5, 9, 6)))
		grips[-1].digit_curls[0] = FLAT_THUMB
		revive_grip = runner.mount(revive_hand, "Right", Vector3(0.01, -0.20, -0.52), Vector3.DOWN, Vector3.LEFT, 0.014, Vector3(12, 19, 12))
	else:
		for i in range(4):
			_mount_fallback_arm(items[i], right_arm, &"RightArm", RIGHT_GRIPS[i])
		_mount_fallback_arm(can_grip, right_arm, &"RightArm", GAS_GRIP)
		_mount_fallback_arm(forend, left_arm, &"LeftArm", SHOTGUN_SUPPORT_GRIP)
		_mount_fallback_arm(lighter_grip, left_arm, &"LeftArm", LIGHTER_GRIP)
		_mount_fallback_arm(flashlight, left_arm, &"LeftArm", FLASHLIGHT_GRIP)
		if slot_count >= UV_FLASHLIGHT_SLOT:
			_mount_fallback_arm(uv_flashlight, left_arm, &"LeftArm", FLASHLIGHT_GRIP)
		if slot_count >= RITUAL_CHALK_SLOT:
			_mount_fallback_arm(chalk, right_arm, &"RightArm", SALT_GRIP)
		if flare_enabled:
			_mount_fallback_arm(flare, right_arm, &"RightArm", SALT_GRIP)
		if slot_count >= MOLOTOV_SLOT:
			_mount_fallback_arm(flare_gun, right_arm, &"RightArm", SALT_GRIP)
			_mount_fallback_arm(bottle, right_arm, &"RightArm", SALT_GRIP)
		if slot_count >= FUSE_SLOT:
			for prop_item: Node3D in [stun, cable, fuses]:
				_mount_fallback_arm(prop_item, right_arm, &"RightArm", SALT_GRIP)
		if slot_count >= CAMERA_SLOT:
			for prop_item: Node3D in [blade, camera]:
				_mount_fallback_arm(prop_item, right_arm, &"RightArm", SALT_GRIP)
		if slot_count >= SICKLE_SLOT:
			_mount_fallback_arm(sickle, right_arm, &"RightArm", SALT_GRIP)
		for holder in field_items:
			_mount_fallback_arm(holder, right_arm, &"RightArm", SALT_GRIP)
		_mount_fallback_arm(recorder, right_arm, &"RightArm", SALT_GRIP)
		_mount_fallback_arm(revive_hand, right_arm, &"RightArm", SALT_GRIP)
		right_arm.free()
		left_arm.free()
	runner.release_source()
	var fill := OmniLight3D.new()
	fill.position = Vector3(-0.07, 0.14, -0.20)
	fill.light_color = Color("#ffd8aa")
	fill.light_energy = 0.85
	fill.omni_range = 0.95
	fill.light_cull_mask = 2
	add_child(fill)
	_show_slot(1)
	_pose_grips(false)
	set_emf(1)
	set_cold(1, AMBIENT_CELSIUS)
	set_flashlight(false)


func _mount_fitted(runner: HunterRig, item: Node3D, side: String) -> void:
	var fitted: Array = CHARACTER_GRIPS[arms_asset][String(item.name)]
	var grip := runner.mount(item, side, fitted[0], fitted[1], fitted[2], fitted[3], Vector3.ZERO)
	var curls: Array[Vector3] = []
	curls.assign(fitted[4])
	grip.fit(curls, fitted[5], fitted[6], fitted[7])
	grips.append(grip)


func show_none() -> void:
	if selected == 0:
		return
	selected = 0
	_cancel_motion()
	for item in items:
		item.hide()


func select_slot(slot: int) -> void:
	if slot < 1 or slot > items.size() or slot == selected:
		return
	selected = slot
	_cancel_motion()
	ItemAudio.play(self, "stow", -10.0)
	ItemAudio.play(self, DRAW_SOUNDS[slot - 1], -5.0, randf_range(0.96, 1.05), 0.07)
	transition = create_tween().set_trans(Tween.TRANS_QUAD)
	var old := items[shown - 1]
	transition.tween_property(old, "position", _slot_position(shown) + LOWERED, 0.085)
	transition.parallel().tween_property(old, "rotation:x", -0.30, 0.085)
	transition.tween_callback(_raise_slot.bind(slot))
	transition.tween_property(items[slot - 1], "position", _slot_position(slot), 0.145).set_ease(Tween.EASE_OUT)
	transition.parallel().tween_property(items[slot - 1], "rotation:x", 0.0, 0.145)


func _cancel_motion() -> void:
	if motion != null and motion.is_running():
		motion.kill()
	if transition != null and transition.is_running():
		transition.kill()
	muzzle_flash.hide()
	fuel_flame.hide()
	forend.transform = Transform3D.IDENTITY
	can_grip.transform = Transform3D.IDENTITY
	lighter_grip.transform = Transform3D(Basis.IDENTITY, LIGHTER_AT)
	_crouch = 0.0


func _raise_slot(slot: int) -> void:
	_show_slot(slot)
	items[slot - 1].position += LOWERED
	items[slot - 1].rotation.x = -0.30


func _show_slot(slot: int) -> void:
	for i in range(items.size()):
		var item := items[i]
		item.position = _slot_position(i + 1)
		item.rotation = Vector3(0, 0.26 if i == 1 else 0.0, 0)
		item.visible = i == slot - 1
	shown = slot


func _slot_position(slot: int) -> Vector3:
	return FLASHLIGHT_AT if slot == FLASHLIGHT_SLOT or slot == UV_FLASHLIGHT_SLOT else ITEM_AT


func feed_motion(speed_ratio: float, mouse_motion := Vector2.ZERO) -> void:
	pace = clampf(speed_ratio, 0.0, 1.6)
	look_delta += mouse_motion


func set_threat(value: float) -> void:
	_threat_target = clampf(value, 0.0, 1.0)


func set_reviving(active: bool) -> void:
	if active and not _reviving:
		_cancel_motion()
		_show_slot(selected)
	_reviving = active


func _process(delta: float) -> void:
	breath += delta
	threat = lerpf(threat, _threat_target, 1.0 - exp(-4.0 * delta))
	_pace_blend = lerpf(_pace_blend, pace, 1.0 - exp(-8.0 * delta))
	phase = fposmod(phase + delta * (4.8 + 2.5 * _pace_blend), TAU)
	_breathing_phase = fposmod(_breathing_phase + delta * lerpf(1.9, 5.4, threat), TAU)
	var mass: float = MASS[shown - 1]
	var bob := _pace_blend * 0.012
	var inhale := sin(_breathing_phase)
	var weight := 1.0 - exp(-14.0 / mass * delta)
	# Angular impulse and damping adapted from GDQuest's MIT arms_view.gd.
	lag += Vector3(look_delta.y, look_delta.x, look_delta.x * -0.38) * 0.001
	look_delta = Vector2.ZERO
	var angular_target := (lag * mass).clamp(Vector3(-0.14, -0.22, -0.10), Vector3(0.14, 0.22, 0.10))
	_angular_sway = _angular_sway.lerp(angular_target, weight)
	lag = lag.lerp(Vector3.ZERO, 1.0 - exp(-14.0 * delta))
	var shift := Vector3(cos(phase) * bob - _angular_sway.y * 0.11,
		sin(phase * 2.0) * bob * 0.58 + inhale * lerpf(0.0035, 0.0105, threat) - _angular_sway.x * 0.078,
		absf(_angular_sway.y) * 0.043 + inhale * 0.003 * threat)
	position = position.lerp(shift, weight)
	rotation = _angular_sway + Vector3(sin(phase * 2.0) * bob * 0.48, 0, cos(phase) * bob * 0.40)
	_update_camera(delta, inhale)
	_update_revive(delta)
	_pose_grips(true)
	var pulse := 0.75 + sin(breath * (4.0 + em_level * 1.6)) * 0.24
	for i in mini(em_level, leds.size()):
		var tremor := randf_range(0.35, 1.25) if em_level >= 3 and i == em_level - 1 else 1.0
		leds[i].emission_energy_multiplier = pulse * (0.8 + em_level * 0.15) * tremor
	if emf_needle != null:
		var swing := lerpf(EMF_SWING.x, EMF_SWING.y, em_level / 5.0) + randf_range(-1.5, 1.5) * em_level
		emf_needle.rotation.z = lerpf(emf_needle.rotation.z, deg_to_rad(swing), 1.0 - exp(-9.0 * delta))
	_update_geiger(delta)
	_update_lamp_faults(delta)
	if fuel_flame.visible:
		fuel_flame.scale = Vector3(1.0, 0.88 + sin(breath * 25.0) * 0.12, 1.0)


func _update_camera(delta: float, inhale: float) -> void:
	var camera := get_parent() as Camera3D
	if camera != null:
		var stride := _pace_blend * 0.009
		camera.rotation = _camera_kick + Vector3(sin(phase * 2.0) * stride * 0.55 + inhale * threat * 0.003, 0, cos(phase) * stride * 0.62)
		camera.position.z = _camera_shift
		camera.position.y = -_crouch
	_camera_kick = _camera_kick.lerp(Vector3.ZERO, 1.0 - exp(-13.5 * delta))
	_camera_shift = lerpf(_camera_shift, 0.0, 1.0 - exp(-16.0 * delta))


func _update_revive(delta: float) -> void:
	var previous_weight := _revive_weight
	_revive_weight = move_toward(_revive_weight, 1.0 if _reviving else 0.0, delta * 4.1)
	var reach := smoothstep(0.34, 1.0, _revive_weight)
	var hide_gear := _revive_weight > 0.34
	items[shown - 1].visible = not hide_gear and selected != 0
	revive_hand.visible = hide_gear
	revive_hand.position = Vector3(0.17 * (1.0 - reach), -0.29 * (1.0 - reach) - 0.016 * sin(breath * 5.0) * reach, -0.04 - 0.12 * reach)
	revive_hand.rotation.x = lerpf(0.25, -0.12, reach)
	if not hide_gear and _revive_weight > 0.0 and (motion == null or not motion.is_running()) and (transition == null or not transition.is_running()):
		items[shown - 1].position = _slot_position(shown) + LOWERED * (_revive_weight / 0.34)
	elif _revive_weight == 0.0 and previous_weight > 0.0:
		items[shown - 1].position = _slot_position(shown)


func _pose_grips(visible_only: bool) -> void:
	for grip in grips:
		if not visible_only or grip.arm.is_visible_in_tree():
			grip.pose(self)
	if revive_grip != null and (not visible_only or revive_hand.is_visible_in_tree()):
		revive_grip.pose(self, 0.45)


func _update_geiger(delta: float) -> void:
	if selected != 1 or not visible or _reviving or em_level < 2:
		return
	_geiger_wait -= delta
	if _geiger_wait <= 0.0:
		# Intervalos aleatórios, como um contador de verdade.
		_geiger_wait = -log(randf_range(0.02, 1.0)) / GEIGER_RATE[em_level]
		if em_hum:
			ItemAudio.play(self, "uv_hum", -14.0 + em_level, 0.6)
			_geiger_wait = 0.5
		else:
			ItemAudio.play(self, "geiger", -13.0 + em_level, randf_range(0.85, 1.2))
	if em_level >= 5:
		_static_wait -= delta
		if _static_wait <= 0.0:
			_static_wait = randf_range(0.7, 1.7)
			ItemAudio.play(self, "emf_static", -12.0, randf_range(0.8, 1.2))
	var busy := (motion != null and motion.is_running()) or (transition != null and transition.is_running())
	if em_level >= 4 and not busy and _revive_weight == 0.0:
		var shake := 0.0009 if em_level == 4 else 0.0022
		items[0].position = ITEM_AT + Vector3(randf_range(-shake, shake), randf_range(-shake, shake), 0)


## A lanterna zumbe quando pisca; se insistir, o caçador dá um tapa nela.
func _update_lamp_faults(delta: float) -> void:
	_buzz_wait = maxf(0.0, _buzz_wait - delta)
	_slap_wait = maxf(0.0, _slap_wait - delta)
	_dip_window = maxf(0.0, _dip_window - delta)
	if _dip_window == 0.0:
		_dips = 0
	if flashlight_lens == null or not flashlight_lens.emission_enabled or flashlight_lens.emission_energy_multiplier > 0.6:
		return
	if _buzz_wait > 0.0:
		return
	_buzz_wait = 0.45
	ItemAudio.play(self, "flash_buzz", -11.0, randf_range(0.9, 1.15))
	_dips += 1
	_dip_window = 2.0
	var busy := (motion != null and motion.is_running()) or (transition != null and transition.is_running())
	if _dips >= 3 and _slap_wait == 0.0 and selected == FLASHLIGHT_SLOT and visible and not _reviving and not busy:
		_slap_wait = 9.0
		_dips = 0
		ItemAudio.play(self, "flash_slap", -4.0, 1.0, 0.11)
		var item := items[FLASHLIGHT_SLOT - 1]
		motion = create_tween().set_trans(Tween.TRANS_CUBIC)
		motion.tween_property(item, "position", FLASHLIGHT_AT + Vector3(0.05, 0.025, 0.03), 0.11)
		motion.parallel().tween_property(item, "rotation:z", -0.28, 0.11)
		motion.tween_property(item, "position", FLASHLIGHT_AT + Vector3(0.015, -0.035, 0.0), 0.05)
		motion.tween_property(item, "position", FLASHLIGHT_AT, 0.2).set_ease(Tween.EASE_OUT)
		motion.parallel().tween_property(item, "rotation:z", 0.0, 0.2)


func set_emf(level: int) -> void:
	level = clampi(level, 0, 5)
	if level == em_level:
		return
	em_level = level
	for i in range(leds.size()):
		leds[i].albedo_color = leds[i].get_meta(&"on", LED_ON) if i < level else leds[i].get_meta(&"off", LED_OFF)
		leds[i].emission_enabled = i < level


func set_cold(level: int, celsius: int) -> void:
	temperature_display.text = "%d °C" % celsius
	level = clampi(level, 0, 5)
	if level == cold_level:
		return
	cold_level = level
	for i in range(cold_leds.size()):
		cold_leds[i].albedo_color = cold_leds[i].get_meta(&"on", COLD_ON) if i < level else cold_leds[i].get_meta(&"off", COLD_OFF)
		cold_leds[i].emission_enabled = i < level


## Casos novos: os graus ficam só no termômetro.
func hide_cold() -> void:
	temperature_display.hide()
	for node: Node in find_children("ColdLed*", "MeshInstance3D", true, false) + find_children("DeviceCold*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).hide()


## Ponteiro de -20 a 40 °C; leva cerca de 1 s para firmar.
func set_gauge(celsius: float, delta: float) -> void:
	_gauge_at = lerpf(_gauge_at, clampf(inverse_lerp(-20.0, 40.0, celsius), 0.0, 1.0), 1.0 - exp(-4.0 * delta))
	if gauge != null:
		gauge.rotation.z = lerpf(1.15, -1.15, _gauge_at)


func set_flashlight(on: bool) -> void:
	if flashlight_lens.emission_enabled != on:
		ItemAudio.play(self, "flash_click", -6.0, 1.05 if on else 0.92)
	flashlight_lens.emission_enabled = on


func set_uv_flashlight(on: bool) -> void:
	if uv_flashlight_lens == null:
		return
	if uv_flashlight_lens.emission_enabled != on and is_inside_tree():
		ItemAudio.play(self, "flash_click", -6.0, 0.8)
		if _uv_player == null:
			_uv_player = AudioStreamPlayer.new()
			_uv_player.stream = ItemAudio.looped("uv_hum")
			_uv_player.bus = &"SFX"
			_uv_player.volume_db = -19.0
			add_child(_uv_player)
		if _uv_player.stream != null:
			_uv_player.playing = on
	uv_flashlight_lens.emission_enabled = on
	uv_flashlight_lens.emission_energy_multiplier = 1.35 if on else 0.35


func attack(slot: int) -> void:
	if not visible or _reviving or slot != selected or not slot in [2, 3, SICKLE_SLOT]:
		return
	_cancel_motion()
	_show_slot(slot)
	var item := items[slot - 1]
	motion = create_tween().set_trans(Tween.TRANS_CUBIC)
	if slot == 2:
		_camera_kick += Vector3(0.135, -0.022, -0.038)
		_camera_shift = 0.042
		muzzle_flash.show()
		var muzzle := item.transform * SHOTGUN_MUZZLE
		ItemFx.puff(self, muzzle, Color(0.55, 0.56, 0.6, 0.11), 0.11, 10, Vector3(0, 0.12, -0.9), 1.1, 2)
		ItemFx.spray(self, muzzle, Color("#eef2f2"), 0.006, 42, Vector3(0, 0.3, -4.0), 0.4, 11.0, true, 2)
		ItemAudio.play(self, "shotgun_pump", -5.0, 1.0, 0.2)
		ItemAudio.play(self, "shell_drop", -10.0, randf_range(0.9, 1.1), 0.78)
		motion.tween_property(item, "position", ITEM_AT + Vector3(0.028, 0.045, 0.145), 0.048).set_ease(Tween.EASE_OUT)
		motion.parallel().tween_property(item, "rotation:x", 0.38, 0.048).set_ease(Tween.EASE_OUT)
		motion.tween_callback(muzzle_flash.hide)
		motion.tween_property(item, "position", ITEM_AT + Vector3(0.001, -0.017, 0.022), 0.14)
		motion.parallel().tween_property(item, "rotation:x", -0.035, 0.14)
		motion.tween_property(forend, "position:z", 0.058, 0.13)
		motion.parallel().tween_property(item, "rotation:z", -0.11, 0.13)
		motion.tween_callback(_eject_shell)
		motion.tween_interval(0.035)
		motion.tween_property(forend, "position:z", 0.0, 0.15)
		motion.parallel().tween_property(item, "rotation:z", 0.04, 0.15)
		motion.tween_property(item, "position", ITEM_AT, 0.18).set_ease(Tween.EASE_OUT)
		motion.parallel().tween_property(item, "rotation", Vector3(0, 0.26, 0), 0.18)
	else:
		_camera_kick += Vector3(0.012, -0.028, -0.02)
		motion.tween_property(item, "position", ITEM_AT + Vector3(0.14, 0.055, 0.12), 0.17).set_ease(Tween.EASE_OUT)
		motion.parallel().tween_property(item, "rotation", Vector3(0.55, 0.28, -0.82), 0.17)
		motion.tween_callback(_iron_followthrough)
		motion.tween_property(item, "position", ITEM_AT + Vector3(-0.32, -0.06, -0.14), 0.12).set_ease(Tween.EASE_IN)
		motion.parallel().tween_property(item, "rotation", Vector3(-0.72, -0.68, 1.02), 0.12)
		motion.tween_property(item, "position", ITEM_AT + Vector3(-0.36, -0.085, -0.10), 0.07)
		motion.tween_property(item, "position", ITEM_AT, 0.28).set_ease(Tween.EASE_OUT)
		motion.parallel().tween_property(item, "rotation", Vector3.ZERO, 0.29)


func reload() -> void:
	if not visible or _reviving or selected != 2:
		return
	_cancel_motion()
	_show_slot(2)
	var item := items[1]
	motion = create_tween().set_trans(Tween.TRANS_SINE)
	motion.tween_property(item, "position", ITEM_AT + Vector3(-0.05, -0.08, 0.03), 0.22)
	motion.parallel().tween_property(item, "rotation", Vector3(-0.18, 0.26, 0.55), 0.22)
	for i in range(3):
		motion.tween_property(forend, "position:z", 0.058, 0.13)
		motion.tween_property(forend, "position:z", 0.0, 0.15)
	motion.tween_property(item, "position", ITEM_AT, 0.22)
	motion.parallel().tween_property(item, "rotation", Vector3(0, 0.26, 0), 0.22)


func _iron_followthrough() -> void:
	_camera_kick += Vector3(-0.042, 0.055, 0.075)
	_camera_shift = 0.014


func _eject_shell() -> void:
	ItemFx.toss(self, items[1].position + Vector3(0.03, 0.035, -0.02), Color("#6f241d"), 0.011, 0.05,
		Vector3(0.75, 0.9, 0.12))


## Gatilho sem cartucho.
func dry_fire() -> void:
	if not visible or _reviving or selected != 2:
		return
	_cancel_motion()
	_show_slot(2)
	ItemAudio.play(self, "shotgun_dry", -3.0)
	_camera_kick += Vector3(0.006, 0, 0)
	motion = create_tween().set_trans(Tween.TRANS_SINE)
	motion.tween_property(items[1], "rotation:x", -0.05, 0.05)
	motion.tween_property(items[1], "rotation:x", 0.0, 0.18)


func play_pickup() -> void:
	ItemAudio.play(self, "pickup", -4.0)


## Aperta a tecla do gravador antes de pousar ou depois de recolher.
func play_recorder(deployed: bool) -> void:
	ItemAudio.play(self, "tape_button" if deployed else "tape_clunk", -3.0)
	if not visible or _reviving or selected != TAPE_RECORDER_SLOT:
		return
	_cancel_motion()
	_show_slot(TAPE_RECORDER_SLOT)
	var item := items[TAPE_RECORDER_SLOT - 1]
	motion = create_tween().set_trans(Tween.TRANS_SINE)
	motion.tween_property(item, "position", ITEM_AT + Vector3(-0.07, 0.01, -0.06), 0.14)
	motion.parallel().tween_property(item, "rotation", Vector3(0.35, -0.12, 0.0), 0.14)
	motion.tween_property(item, "position", ITEM_AT + Vector3(-0.07, -0.015, -0.06), 0.06)
	motion.tween_property(item, "position", ITEM_AT + (Vector3(0, -0.16, -0.12) if deployed else Vector3.ZERO), 0.2)
	motion.tween_property(item, "position", ITEM_AT, 0.24)
	motion.parallel().tween_property(item, "rotation", Vector3.ZERO, 0.24)


func play_chalk() -> void:
	if not visible or _reviving or selected != RITUAL_CHALK_SLOT:
		return
	_cancel_motion()
	_show_slot(RITUAL_CHALK_SLOT)
	var item := items[RITUAL_CHALK_SLOT - 1]
	motion = create_tween().set_trans(Tween.TRANS_SINE)
	# Agacha e traça o arco em três riscos.
	motion.tween_property(self, "_crouch", 0.55, 0.28)
	motion.parallel().tween_property(item, "position", ITEM_AT + Vector3(-0.19, -0.09, -0.12), 0.28)
	motion.parallel().tween_property(item, "rotation", Vector3(-0.85, 0.18, -0.34), 0.28)
	for i in range(3):
		motion.tween_callback(_chalk_stroke.bind(i))
		motion.tween_property(item, "position", ITEM_AT + Vector3(-0.11 + i * 0.09, -0.06 - 0.05 * sin(i + 1.0), -0.17), 0.24)
		motion.parallel().tween_property(item, "rotation", Vector3(-0.92, 0.18, -0.18 + i * 0.2), 0.24)
	motion.tween_property(self, "_crouch", 0.0, 0.3)
	motion.parallel().tween_property(item, "position", ITEM_AT, 0.3)
	motion.parallel().tween_property(item, "rotation", Vector3.ZERO, 0.3)


func _chalk_stroke(index: int) -> void:
	ItemAudio.play(self, "chalk_%d" % (index + 1), -5.0, randf_range(0.93, 1.07))
	var at := items[RITUAL_CHALK_SLOT - 1].position + Vector3(0, -0.04, -0.05)
	ItemFx.puff(self, at, Color(0.5, 0.5, 0.48, 0.3), 0.05, 8, Vector3(0, 0.12, 0), 0.6, 2)


func play_ritual(slot: int) -> void:
	if not visible or _reviving or slot != selected or not slot in [4, 5]:
		return
	_cancel_motion()
	_show_slot(slot)
	var item := items[slot - 1]
	motion = create_tween().set_trans(Tween.TRANS_SINE)
	if slot == 4:
		motion.tween_property(item, "position", ITEM_AT + Vector3(-0.08, 0.03, -0.16), 0.19)
		motion.parallel().tween_property(item, "rotation", Vector3(-1.12, 0.14, -0.30), 0.19)
		motion.tween_callback(_pour_salt)
		for i in range(6):
			motion.tween_property(item, "rotation:x", -1.49 if i % 2 == 0 else -0.96, 0.085)
			motion.parallel().tween_property(item, "position", ITEM_AT + Vector3(-0.17 + i * 0.045, 0.03, -0.16), 0.085)
	else:
		motion.tween_callback(_pour_gas)
		motion.tween_property(can_grip, "rotation:z", -1.12, 0.27)
		motion.parallel().tween_property(can_grip, "position", Vector3(-0.084, -0.025, -0.104), 0.27)
		motion.tween_interval(0.13)
		motion.tween_property(can_grip, "rotation:z", -0.18, 0.23)
		motion.parallel().tween_property(can_grip, "position", Vector3(0.08, -0.08, 0.08), 0.23)
		motion.parallel().tween_property(lighter_grip, "position", LIGHTER_AT + Vector3(0.095, 0.04, -0.15), 0.23)
		motion.parallel().tween_property(lighter_grip, "rotation:x", -0.22, 0.23)
		motion.tween_callback(fuel_flame.show)
		motion.tween_interval(0.22)
		motion.tween_property(lighter_grip, "position", LIGHTER_AT + Vector3(0.2, 0.09, -0.3), 0.11)
		motion.tween_callback(_throw_flame)
		motion.tween_property(can_grip, "transform", Transform3D.IDENTITY, 0.23)
		motion.parallel().tween_property(lighter_grip, "transform", Transform3D(Basis.IDENTITY, LIGHTER_AT), 0.23)
	motion.tween_property(item, "position", ITEM_AT, 0.23)
	motion.parallel().tween_property(item, "rotation", Vector3.ZERO, 0.23)


func _pour_salt() -> void:
	ItemFx.spray(self, items[3].position + Vector3(-0.05, -0.02, -0.08), Color("#eef1f1"), 0.006, 150,
		Vector3(-0.35, 0.05, -0.55), 0.55, 9.0, false, 2)


func _pour_gas() -> void:
	ItemFx.spray(self, items[4].position + Vector3(-0.09, -0.01, -0.11), Color("#8a6a2a"), 0.008, 70,
		Vector3(-0.3, -0.15, -0.5), 0.45, 6.0, false, 2)


func _throw_flame() -> void:
	ItemFx.spray(self, items[4].position + lighter_grip.position + Vector3(0, 0.05, 0), Color("#ff9b3c"),
		0.012, 34, Vector3(-0.3, 0.2, -2.4), 0.5, 14.0, true, 2)
	fuel_flame.hide()


func _build_tape_recorder(recorder: Node3D) -> void:
	var model := HeroItems.dress(TapeRecorder.build(), "tape_recorder")
	TapeRecorder.configure_viewport(model)
	model.rotation.y = -0.35
	recorder.add_child(model)


func _build_flashlight(flashlight: Node3D) -> void:
	var model := _mount_model(flashlight, ITEM_ASSETS[FLASHLIGHT_SLOT - 1])
	flashlight_lens = _emissive_material(model, &"Lens", Color("#ffd194"))


func _build_uv_flashlight(flashlight: Node3D) -> void:
	var model := ItemProps.build("uv_flashlight")
	flashlight.add_child(model)
	_configure_meshes(model)
	var lens := model.find_child("Lens", true, false) as MeshInstance3D
	uv_flashlight_lens = lens.material_override as StandardMaterial3D


func _build_ritual_chalk(chalk: Node3D) -> void:
	var model := ItemProps.ritual_chalk()
	chalk.add_child(model)
	_configure_meshes(model)


func _build_flare(flare: Node3D) -> void:
	var model := _mount_model(flare, ITEM_ASSETS[FLARE_SLOT - 1])
	model.rotation_degrees = Vector3(72, -12, 8)
	model.position = Vector3(-0.015, -0.045, 0.035)
	var ember := _flame(flare, Vector3(-0.015, 0.005, -0.07), 0.036)
	for child in ember.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		var material := mesh.material_override as StandardMaterial3D
		if material != null:
			material.albedo_color = Color("#ff2f20")
			material.emission = Color("#ff170d")
	for node in ember.find_children("*", "OmniLight3D", true, false):
		(node as OmniLight3D).light_color = Color("#ff3226")


func throw_flare() -> void:
	if not visible or _reviving or FLARE_SLOT != selected:
		return
	_cancel_motion()
	_show_slot(FLARE_SLOT)
	var item := items[FLARE_SLOT - 1]
	ItemAudio.play(self, "flare_cap", -4.0)
	ItemAudio.play(self, "flare_strike", -5.0, 1.0, 0.07)
	ItemFx.toss(self, ITEM_AT + Vector3(-0.02, 0.05, -0.05), Color("#1c1a18"), 0.014, 0.035,
		Vector3(-0.7, 0.8, -0.2))
	motion = create_tween().set_trans(Tween.TRANS_CUBIC)
	motion.tween_property(item, "rotation", Vector3(0.3, 0.1, -0.35), 0.07)
	motion.tween_callback(func() -> void:
		ItemFx.spray(self, item.position + Vector3(0, 0.05, -0.08), Color("#ff5a32"), 0.008, 30,
			Vector3(0, 0.7, -0.5), 0.3, 55.0, true, 2))
	motion.tween_property(item, "position", ITEM_AT + Vector3(-0.12, 0.09, 0.10), 0.12).set_ease(Tween.EASE_OUT)
	motion.parallel().tween_property(item, "rotation", Vector3(-0.72, -0.32, 0.58), 0.12)
	motion.tween_property(item, "position", ITEM_AT + Vector3(0.10, -0.02, -0.20), 0.13).set_ease(Tween.EASE_IN)
	motion.parallel().tween_property(item, "rotation", Vector3(0.55, 0.24, -0.64), 0.13)
	motion.tween_property(item, "position", ITEM_AT, 0.24)
	motion.parallel().tween_property(item, "rotation", Vector3.ZERO, 0.24)


func _build_emf(item: Node3D) -> void:
	var model := _mount_model(item, ITEM_ASSETS[0])
	for i in range(5):
		var led := _emissive_material(model, "Led%d" % i, LED_ON)
		led.albedo_color = LED_OFF
		leds.append(led)
	var legend := model.find_child("LCD legend", true, false) as MeshInstance3D
	if legend != null:
		legend.hide()
	var label := Label3D.new()
	label.text = "EMF / mG"
	label.font_size = 52
	label.pixel_size = 0.00019
	label.outline_size = 0
	label.modulate = Color("#d5e8f5")
	label.position = Vector3(0, 0.066, 0.039)
	label.layers = 2
	item.add_child(label)
	temperature_display = Label3D.new()
	temperature_display.font_size = 64
	temperature_display.pixel_size = 0.00034
	temperature_display.outline_size = 0
	temperature_display.modulate = Color("#1b291f")
	temperature_display.position = Vector3(0, 0.006, 0.039)
	temperature_display.layers = 2
	item.add_child(temperature_display)
	_build_cold_row(item)
	_mount_readout(item, model)


## Com o corpo novo, tudo é lido no próprio aparelho: LEDs coloridos para o EMF,
## brancos para o frio, ponteiro e temperatura no mostrador. As posições estão em
## unidades do modelo, visto de frente (largura 1).
func _mount_readout(item: Node3D, model: Node3D) -> void:
	if not model.has_meta(&"face"):
		return
	var face := _pivot(model, "Face")
	face.transform = model.get_meta(&"face")
	for child in item.get_children():
		if child is Label3D and child != temperature_display or String(child.name).begins_with("ColdLed"):
			child.hide()
	var colors := [Color("#ffd21f"), Color("#f2f2e8"), Color("#35ff7a"), Color("#ffb08a"), Color("#ff2a1a")]
	var rows := [-0.029, 0.056, 0.131, 0.214, 0.292]
	for i in range(5):
		var lamp := model.find_child("Led%d" % i, true, false) as MeshInstance3D
		if lamp != null:
			lamp.hide()
		_lens(face, "DeviceLed%d" % i, Vector3(0.108, rows[i], 0.385), leds[i], colors[i])
		_lens(face, "DeviceCold%d" % i, Vector3(-0.014, rows[i] + 0.006, 0.385), cold_leds[i], Color("#1f8fff"))
		cold_leds[i].emission_energy_multiplier = 0.7
	# Mostrador novo por cima do desenhado, para haver um só ponteiro. O aparelho
	# fica de pé (girado 90°), então o mostrador gira ao contrário.
	var dial := _pivot(face, "Dial")
	dial.position = Vector3(-0.248, 0.135, 0.392)
	dial.rotation.z = PI / 2.0
	_plate(dial, Vector3.ZERO, Vector2(0.385, 0.294), Color("#d9d3bd"))
	var pivot := Vector3(0, -0.045, 0.008)
	for i in range(6):
		var angle := deg_to_rad(lerpf(EMF_SWING.x, EMF_SWING.y, i / 5.0))
		var tick := _plate(dial, pivot + Vector3(cos(angle), sin(angle), -0.004) * 0.155,
			Vector2(0.034, 0.011), Color("#a8211a") if i >= 4 else Color("#23211d"))
		tick.rotation.z = angle
	emf_needle = _pivot(dial, "Needle")
	emf_needle.position = pivot
	emf_needle.rotation.z = deg_to_rad(EMF_SWING.x)
	_plate(emf_needle, Vector3(0.07, 0, 0), Vector2(0.14, 0.012), Color("#8c140f"))
	_plate(dial, pivot + Vector3(0, 0, 0.004), Vector2(0.034, 0.034), Color("#23211d"))
	_dial_text(dial, "EMF", Vector3(-0.13, -0.045, 0.006), 26)
	temperature_display.reparent(dial, false)
	temperature_display.position = Vector3(0, -0.103, 0.012)
	temperature_display.pixel_size = 0.0015
	temperature_display.font_size = 56
	temperature_display.modulate = Color("#14130f")


func _lens(parent: Node3D, node_name: String, at: Vector3, material: StandardMaterial3D, on: Color) -> void:
	material.set_meta(&"on", on)
	material.set_meta(&"off", on.darkened(0.78))
	material.albedo_texture = null
	material.albedo_color = on.darkened(0.78)
	material.emission = on
	material.emission_enabled = false
	var lens := MeshInstance3D.new()
	lens.name = node_name
	var ball := SphereMesh.new()
	ball.radius = 0.029
	ball.height = 0.036
	lens.mesh = ball
	lens.material_override = material
	lens.position = at
	parent.add_child(lens)
	_configure_meshes(lens)


func _plate(parent: Node3D, at: Vector3, size: Vector2, color: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(size.x, size.y, 0.004)
	mesh.mesh = box
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = 0.6
	mesh.material_override = paint
	mesh.position = at
	parent.add_child(mesh)
	_configure_meshes(mesh)
	return mesh


func _dial_text(parent: Node3D, text: String, at: Vector3, size: int, color := Color("#14130f")) -> void:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.0015
	label.outline_size = 0
	label.modulate = color
	label.position = at
	label.layers = 2
	parent.add_child(label)


func _build_cold_row(item: Node3D) -> void:
	var title := Label3D.new()
	title.text = "FRIO"
	title.font_size = 52
	title.pixel_size = 0.00019
	title.outline_size = 0
	title.modulate = Color("#d5e8f5")
	title.position = Vector3(-0.031, 0.033, 0.037)
	title.layers = 2
	item.add_child(title)
	var box := BoxMesh.new()
	box.size = Vector3(0.009, 0.009, 0.004)
	for i in range(5):
		var material := StandardMaterial3D.new()
		material.emission = COLD_ON
		cold_leds.append(material)
		var led := MeshInstance3D.new()
		led.name = "ColdLed%d" % i
		led.mesh = box
		led.material_override = material
		led.position = Vector3(-0.009 + 0.0125 * i, 0.033, 0.037)
		item.add_child(led)
		_configure_meshes(led)


func _emissive_material(model: Node3D, mesh_name: String, color: Color) -> StandardMaterial3D:
	var mesh := model.find_child(mesh_name, true, false) as MeshInstance3D
	if mesh != null:
		var original := mesh.get_active_material(0) as StandardMaterial3D
		if original != null:
			var material := original.duplicate() as StandardMaterial3D
			material.emission = color
			mesh.set_surface_override_material(0, material)
			return material
	push_error("Equipment model %s lacks material on %s" % [model.name, mesh_name])
	return StandardMaterial3D.new()


## Derrama a gasolina (encharcar ou fazer poça).
func pour() -> void:
	if visible and not _reviving and selected == 5:
		play_ritual(5)


func throw_bottle() -> void:
	if not visible or _reviving or selected != MOLOTOV_SLOT:
		return
	_cancel_motion()
	_show_slot(MOLOTOV_SLOT)
	var item := items[MOLOTOV_SLOT - 1]
	ItemAudio.play(self, "flare_strike", -8.0)
	motion = create_tween().set_trans(Tween.TRANS_CUBIC)
	motion.tween_property(item, "position", ITEM_AT + Vector3(0.1, 0.1, 0.12), 0.14).set_ease(Tween.EASE_OUT)
	motion.parallel().tween_property(item, "rotation", Vector3(0.6, 0.2, -0.4), 0.14)
	motion.tween_property(item, "position", ITEM_AT + Vector3(-0.18, -0.05, -0.3), 0.13).set_ease(Tween.EASE_IN)
	motion.parallel().tween_property(item, "rotation", Vector3(-0.9, -0.2, 0.5), 0.13)
	motion.tween_property(item, "position", ITEM_AT + LOWERED, 0.01)
	motion.tween_property(item, "position", ITEM_AT, 0.3)
	motion.parallel().tween_property(item, "rotation", Vector3.ZERO, 0.3)


func fire_flare_gun() -> void:
	if not visible or _reviving or selected != FLARE_GUN_SLOT:
		return
	_cancel_motion()
	_show_slot(FLARE_GUN_SLOT)
	var item := items[FLARE_GUN_SLOT - 1]
	ItemAudio.play(self, "flare_strike", -2.0, 0.7)
	_camera_kick += Vector3(0.08, -0.01, -0.02)
	ItemFx.spray(self, item.position + Vector3(0, 0.04, -0.2), Color("#ff5a32"), 0.008, 34,
		Vector3(0, 0.1, -3.0), 0.35, 20.0, true, 2)
	motion = create_tween().set_trans(Tween.TRANS_CUBIC)
	motion.tween_property(item, "position", ITEM_AT + Vector3(0, 0.05, 0.1), 0.05)
	motion.parallel().tween_property(item, "rotation:x", 0.5, 0.05)
	motion.tween_property(item, "position", ITEM_AT, 0.4).set_ease(Tween.EASE_OUT)
	motion.parallel().tween_property(item, "rotation:x", 0.0, 0.4)


func fire_stun() -> void:
	if not visible or _reviving or selected != STUN_SLOT:
		return
	_cancel_motion()
	_show_slot(STUN_SLOT)
	var item := items[STUN_SLOT - 1]
	ItemAudio.play(self, "flare_strike", -4.0, 1.8)
	ItemFx.spray(self, item.position + Vector3(0, 0.03, -0.14), Color("#9fd4ff"), 0.006, 40,
		Vector3(0, 0.05, -1.4), 0.2, 45.0, true, 2)
	motion = create_tween().set_trans(Tween.TRANS_CUBIC)
	motion.tween_property(item, "position", ITEM_AT + Vector3(-0.08, 0.02, -0.18), 0.08).set_ease(Tween.EASE_OUT)
	motion.tween_interval(0.18)
	motion.tween_property(item, "position", ITEM_AT, 0.25)


func slash() -> void:
	if not visible or _reviving or selected != BLADE_SLOT:
		return
	_cancel_motion()
	_show_slot(BLADE_SLOT)
	var item := items[BLADE_SLOT - 1]
	ItemAudio.play(self, "draw_metal", -2.0, 1.4)
	motion = create_tween().set_trans(Tween.TRANS_CUBIC)
	motion.tween_property(item, "position", ITEM_AT + Vector3(0.14, 0.1, 0.06), 0.11)
	motion.parallel().tween_property(item, "rotation", Vector3(0.5, -0.3, -0.7), 0.11)
	motion.tween_property(item, "position", ITEM_AT + Vector3(-0.22, -0.07, -0.22), 0.09)
	motion.parallel().tween_property(item, "rotation", Vector3(-0.8, 0.4, 0.8), 0.09)
	motion.tween_property(item, "position", ITEM_AT, 0.28)
	motion.parallel().tween_property(item, "rotation", Vector3.ZERO, 0.28)


func _item(item_name: String) -> Node3D:
	var item := _pivot(self, item_name)
	items.append(item)
	return item


func _pivot(parent: Node3D, node_name: String) -> Node3D:
	var node := Node3D.new()
	node.name = node_name
	parent.add_child(node)
	return node


func _load_model(asset: String) -> Node3D:
	var path := MODEL_DIR + asset + ".glb"
	var has_source := FileAccess.file_exists(path)
	if ResourceLoader.exists(path) and (not has_source or DirAccess.dir_exists_absolute("res://.godot/imported")):
		var scene := load(path) as PackedScene
		if scene != null:
			return scene.instantiate() as Node3D
	if has_source:
		var document := GLTFDocument.new()
		var state := GLTFState.new()
		if document.append_from_file(path, state) == OK:
			return document.generate_scene(state) as Node3D
	push_error("Could not load equipment model " + path)
	return Node3D.new()


func _mount_model(parent: Node3D, asset: String, at := Vector3.ZERO) -> Node3D:
	var model := HeroItems.dress(_load_model(asset), asset)
	model.name = asset
	model.position += at
	parent.add_child(model)
	_configure_meshes(model)
	return model


func _mount_shotgun(parent: Node3D) -> void:
	var model := HeroModel.load_model("equipment/" + ITEM_ASSETS[1])
	if model == null:
		_mount_model(parent, SHOTGUN_FALLBACK)
		return
	var fit_basis := Basis(Vector3.UP, PI).scaled(Vector3.ONE * 0.70)
	var source_muzzle := Vector3(0, 0.244, 0.50)
	model.transform = Transform3D(fit_basis, SHOTGUN_MUZZLE - fit_basis * source_muzzle) * model.transform
	model.name = ITEM_ASSETS[1]
	parent.add_child(model)
	_configure_meshes(model)
	_split_winchester_forend(model)


func _split_winchester_forend(model: Node3D) -> void:
	var parts := model.find_children("*", "MeshInstance3D", true, false)
	if parts.is_empty():
		return
	var source := parts[0] as MeshInstance3D
	var original := source.mesh
	if original == null or original.get_surface_count() != 1:
		return
	var arrays := original.surface_get_arrays(0)
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var moving_indices := PackedInt32Array()
	var static_indices := PackedInt32Array()
	for t in range(0, indices.size(), 3):
		var center := (vertices[indices[t]] + vertices[indices[t + 1]] + vertices[indices[t + 2]]) / 3.0
		if center.z > 0.041 and center.z < 0.231 and center.y < 0.227:
			for i in range(3):
				moving_indices.append(indices[t + i])
		else:
			for i in range(3):
				static_indices.append(indices[t + i])
	if moving_indices.is_empty() or static_indices.is_empty():
		return
	var material := source.get_active_material(0)
	var moving := MeshInstance3D.new()
	moving.name = "WalnutForend"
	moving.transform = forend.global_transform.affine_inverse() * source.global_transform
	moving.mesh = _index_mesh(arrays, moving_indices, material)
	forend.add_child(moving)
	source.mesh = _index_mesh(arrays, static_indices, material)
	var tube := CylinderMesh.new()
	tube.top_radius = 0.014
	tube.bottom_radius = 0.014
	tube.height = 0.172
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("#24262a")
	steel.metallic = 0.85
	steel.roughness = 0.53
	tube.material = steel
	var magazine := MeshInstance3D.new()
	magazine.mesh = tube
	magazine.rotation.x = PI * 0.5
	magazine.position = Vector3(0, 0.004, -0.209)
	items[1].add_child(magazine)
	_configure_meshes(magazine)
	_configure_meshes(moving)


func _index_mesh(arrays: Array, indices: PackedInt32Array, material: Material) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, material)
	return mesh


func _mount_fallback_arm(parent: Node3D, prototype: Node3D, arm_name: StringName, grip: Array) -> void:
	var source := prototype.find_child("Skeleton3D", true, false) as Skeleton3D
	if source == null:
		push_error("Equipment model lacks skeleton: " + String(arm_name))
		return
	var arm := source.duplicate(0) as Skeleton3D
	arm.name = arm_name
	arm.transform = prototype.transform * source.transform
	var pose_axis: Vector3 = grip[1]
	var pose_basis := Basis(pose_axis.normalized(), pose_axis.length())
	arm.transform = Transform3D(pose_basis, grip[0]) * arm.transform
	var digits: Array = grip[2]
	for i in range(digits.size()):
		var angles: Vector3 = digits[i]
		_pose_finger_bone(arm, FINGER_BONES[i * 2], Vector3(angles.x, 0.0, angles.z))
		_pose_finger_bone(arm, FINGER_BONES[i * 2 + 1], Vector3(angles.y, 0.0, 0.0))
	parent.add_child(arm)
	_configure_meshes(arm)
	if DisplayServer.get_name() != "headless" and RenderingServer.get_current_rendering_method() == "forward_plus":
		_enable_skin_scattering(arm)


func _enable_skin_scattering(arm: Skeleton3D) -> void:
	for child in arm.find_children("*", "MeshInstance3D", true, false):
		var mesh := child as MeshInstance3D
		if mesh.mesh == null:
			continue
		for surface in range(mesh.mesh.get_surface_count()):
			var material := mesh.get_active_material(surface) as StandardMaterial3D
			if material == null or not material.resource_name.containsn("skin"):
				continue
			var skin := material.duplicate() as StandardMaterial3D
			skin.subsurf_scatter_enabled = true
			skin.subsurf_scatter_skin_mode = true
			skin.subsurf_scatter_strength = 0.45
			mesh.set_surface_override_material(surface, skin)


func _pose_finger_bone(arm: Skeleton3D, bone_name: StringName, degrees: Vector3) -> void:
	var bone := arm.find_bone(bone_name)
	if bone >= 0 and not degrees.is_zero_approx():
		var offset := Quaternion(degrees.normalized(), deg_to_rad(degrees.length()))
		arm.set_bone_pose_rotation(bone, arm.get_bone_pose_rotation(bone) * offset)


func _configure_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		node.layers = 2
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_configure_meshes(child)


func _flame(parent: Node3D, at: Vector3, size: float) -> Node3D:
	var effect := Node3D.new()
	effect.position = at
	parent.add_child(effect)
	for i in range(2):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("#ed802d" if i == 0 else "#fff1ba")
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.emission_enabled = true
		material.emission = material.albedo_color
		material.emission_energy_multiplier = 1.3
		var flame := SphereMesh.new()
		flame.radius = size * (0.22 if i == 0 else 0.13)
		flame.height = size * (1.0 if i == 0 else 0.63)
		var mesh := MeshInstance3D.new()
		mesh.mesh = flame
		mesh.material_override = material
		mesh.position.y = flame.height * 0.46
		effect.add_child(mesh)
	_configure_meshes(effect)
	var light := OmniLight3D.new()
	light.light_color = Color("#ffb16b")
	light.light_energy = 0.42
	light.omni_range = 0.53
	light.light_cull_mask = 2
	effect.add_child(light)
	return effect
