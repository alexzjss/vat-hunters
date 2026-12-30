extends Node3D

## A hora do dia e o ambiente dela: único dono de céu, sol e névoa no mundo aberto.
## A hora só anda quando a campanha manda (provas achadas, transições), nunca por relógio.

signal hour_changed(hour: float)

const SkyShader := preload("res://shaders/campaign_sky.gdshader")
const Settings := preload("res://scripts/game_settings.gd")

const NightMist := preload("res://scripts/campaign/night_mist.gd")

const DAWN := 6.5
const MORNING := 9.0
const NOON := 13.0
const LATE := 17.5
const DUSK := 18.5
const NIGHT := 22.0

## Quadros-chave, em ordem de hora. Entre dois, tudo é interpolado.
const FRAMES := [
	{"hour": 6.5, "shade": 0.12, "saturation": 0.62, "zenith": Color("#5b6470"), "horizon": Color("#8b9198"), "cloud": Color("#3f4751"), "contrast": 0.6,
		"sky": 0.6, "ambient": Color("#97a3b1"), "ambient_energy": 0.95, "sun": Color("#b9c2cc"), "sun_energy": 0.18,
		"sun_angle": Vector2(-14, 193), "glow": 0.0, "fog": Color("#767f89"), "fog_energy": 0.72, "fog_begin": 6.0, "fog_end": 62.0},
	{"hour": 9.0, "shade": 0.22, "saturation": 0.7, "zenith": Color("#8f9aa6"), "horizon": Color("#b9c0c6"), "cloud": Color("#6b757f"), "contrast": 0.55,
		"sky": 0.85, "ambient": Color("#aab6c4"), "ambient_energy": 1.0, "sun": Color("#dde4ea"), "sun_energy": 0.3,
		"sun_angle": Vector2(-34, 150), "glow": 0.0, "fog": Color("#a3acb5"), "fog_energy": 0.82, "fog_begin": 14.0, "fog_end": 130.0},
	{"hour": 13.0, "shade": 0.28, "saturation": 0.74, "zenith": Color("#a3adb6"), "horizon": Color("#c9ced1"), "cloud": Color("#7f8a94"), "contrast": 0.45,
		"sky": 1.0, "ambient": Color("#bcc6cf"), "ambient_energy": 1.12, "sun": Color("#eef0ee"), "sun_energy": 0.4,
		"sun_angle": Vector2(-58, 60), "glow": 0.0, "fog": Color("#b3babf"), "fog_energy": 0.9, "fog_begin": 22.0, "fog_end": 190.0},
	{"hour": 17.5, "shade": 0.3, "saturation": 0.68, "zenith": Color("#59636f"), "horizon": Color("#8d9094"), "cloud": Color("#39424d"), "contrast": 0.65,
		"sky": 0.6, "ambient": Color("#8492a6"), "ambient_energy": 0.95, "sun": Color("#c9bfb2"), "sun_energy": 0.24,
		"sun_angle": Vector2(-16, -28), "glow": 0.12, "fog": Color("#69737f"), "fog_energy": 0.68, "fog_begin": 11.0, "fog_end": 98.0},
	{"hour": 18.5, "shade": 0.4, "saturation": 0.7, "zenith": Color("#1f2a3a"), "horizon": Color("#4a5767"), "cloud": Color("#151d29"), "contrast": 0.7,
		"sky": 0.62, "ambient": Color("#566d8f"), "ambient_energy": 0.42, "sun": Color("#7d92b4"), "sun_energy": 0.07,
		"sun_angle": Vector2(-10, -28), "glow": 0.0, "fog": Color("#364559"), "fog_energy": 0.55, "fog_begin": 8.0, "fog_end": 66.0},
	{"hour": 22.0, "shade": 0.6, "saturation": 0.8, "zenith": Color("#1b2534"), "horizon": Color("#2b394c"), "cloud": Color("#0f1621"), "contrast": 0.7,
		"sky": 1.0, "ambient": Color("#3c4f6b"), "ambient_energy": 0.07, "sun": Color("#6f8ab4"), "sun_energy": 0.012,
		"sun_angle": Vector2(-29, -39), "glow": 0.0, "fog": Color("#1c2737"), "fog_energy": 0.6, "fog_begin": 6.0, "fog_end": 46.0},
]
## O único sol âmbar do jogo: a manhã depois de vencer.
const VICTORY := {"hour": 6.5, "shade": 0.8, "saturation": 0.92, "zenith": Color("#6b7386"), "horizon": Color("#d99a68"), "cloud": Color("#6a5358"), "contrast": 0.6,
	"sky": 0.8, "ambient": Color("#a8928c"), "ambient_energy": 0.5, "sun": Color("#ffb06a"), "sun_energy": 1.5,
	"sun_angle": Vector2(-10, 193), "glow": 1.0, "fog": Color("#c9966e"), "fog_energy": 0.7, "fog_begin": 18.0, "fog_end": 150.0}
## Cor e alcance da névoa e força da luz (a neve devolve muita) por região do mundo (o `region` de world/locations.gd).
const REGIONS := {
	"vale": {"tint": Color("#ffffff"), "reach": 1.0, "light": 1.0},
	"serra": {"tint": Color("#eef4ff"), "reach": 0.6, "light": 0.42},
	"baixada": {"tint": Color("#eef2ea"), "reach": 1.15, "light": 1.0},
	"litoral": {"tint": Color("#e2eeee"), "reach": 0.75, "light": 0.9},
}
## Cada noite perdida fecha mais a névoa da manhã seguinte.
const LOSS_REACH := 0.72

var hour := MORNING:
	set(value):
		hour = fposmod(value, 24.0)
		_apply()
		hour_changed.emit(hour)
## Depois da vitória a manhã é âmbar; o resto do dia volta ao normal até as 9h.
var victory := false:
	set(value):
		victory = value
		_apply()
var lost_nights := 0:
	set(value):
		lost_nights = maxi(0, value)
		_apply()
## A névoa que devolve, onde esta pessoa está (0 a 1): fecha a vista até uns 2 m.
var mist := 0.0:
	set(value):
		if not is_equal_approx(mist, value):
			mist = clampf(value, 0.0, 1.0)
			_apply()
var region := "vale":
	set(value):
		region = value if REGIONS.has(value) else "vale"
		_apply()
var environment: Environment
var sun: DirectionalLight3D
var _sky: ShaderMaterial


func _ready() -> void:
	environment = Environment.new()
	environment.background_mode = Environment.BG_SKY
	_sky = ShaderMaterial.new()
	_sky.shader = SkyShader
	environment.sky = Sky.new()
	environment.sky.radiance_size = Sky.RADIANCE_SIZE_128
	environment.sky.sky_material = _sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.adjustment_enabled = true
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_density = 0.94
	environment.fog_depth_curve = 1.1
	environment.fog_sky_affect = 0.35
	if DisplayServer.get_name() != "headless" and RenderingServer.get_current_rendering_method() == "forward_plus":
		Settings.smooth(get_viewport())
		environment.volumetric_fog_enabled = true
		environment.volumetric_fog_length = 60.0
		environment.glow_enabled = true
		environment.glow_intensity = 0.35
		environment.glow_hdr_threshold = 0.95
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.light_angular_distance = 6.0
	sun.shadow_blur = 3.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)
	_apply()


func is_dark() -> bool:
	return hour >= 19.0 or hour < 5.5


## A cor dos véus de névoa baixa desta hora: eles não recebem luz, então quem os cria usa esta.
func mist_tint() -> Color:
	var tint := environment.fog_light_color * environment.fog_light_energy
	return Color(tint.r, tint.g, tint.b)


## Os valores de uma hora, já interpolados.
static func look(at: float, amber := false) -> Dictionary:
	at = fposmod(at, 24.0)
	var frames := FRAMES.duplicate()
	if amber:
		frames[0] = VICTORY
	var last := frames.size() - 1
	if at <= float(frames[0].hour):
		# Madrugada: da noite fechada até o amanhecer, a partir das 5h.
		return _blend(frames[last], frames[0], smoothstep(5.0, float(frames[0].hour), at))
	for i in range(last):
		if at <= float(frames[i + 1].hour):
			return _blend(frames[i], frames[i + 1], inverse_lerp(float(frames[i].hour), float(frames[i + 1].hour), at))
	return frames[last]


static func _blend(from: Dictionary, to: Dictionary, weight: float) -> Dictionary:
	var out := {}
	for key: String in from:
		if key == "sun_angle":
			var a: Vector2 = from[key]
			var b: Vector2 = to[key]
			out[key] = Vector2(lerpf(a.x, b.x, weight), rad_to_deg(lerp_angle(deg_to_rad(a.y), deg_to_rad(b.y), weight)))
		else:
			out[key] = lerp(from[key], to[key], weight)
	return out


func _apply() -> void:
	if environment == null:
		return
	var now := look(hour, victory)
	var place: Dictionary = REGIONS[region]
	# Dentro da névoa que devolve o céu some: vira a mesma parede em volta. Ela é um pouco
	# mais clara que a noite, para se ler como névoa e não como falta de luz.
	var shut := 1.0 - pow(1.0 - mist, 3.0)
	var wall := (now.fog as Color) * (place.tint as Color)
	var sky_energy: float = maxf(float(now.sky), 0.01)
	var fog_energy: float = float(now.fog_energy) * lerpf(1.0, 1.7 if is_dark() else 1.0, shut)
	for entry: Array in [[&"zenith", now.zenith], [&"horizon", now.horizon], [&"cloud_dark", now.cloud]]:
		_sky.set_shader_parameter(entry[0], (entry[1] as Color).lerp(wall, shut))
	sky_energy = lerpf(sky_energy, fog_energy, shut)
	_sky.set_shader_parameter(&"contrast", now.contrast)
	_sky.set_shader_parameter(&"sun_glow", now.glow)
	_sky.set_shader_parameter(&"sun_tint", now.sun)
	environment.background_energy_multiplier = sky_energy
	environment.ambient_light_color = now.ambient
	environment.ambient_light_energy = float(now.ambient_energy) * float(place.light)
	environment.adjustment_saturation = now.saturation
	environment.fog_light_color = wall
	environment.fog_light_energy = fog_energy
	var reach: float = place.reach
	if not victory and hour < MORNING and not is_dark():
		reach *= pow(LOSS_REACH, lost_nights)
	environment.fog_depth_begin = lerpf(float(now.fog_begin) * reach, 0.0, shut)
	environment.fog_depth_end = lerpf(float(now.fog_end) * reach, NightMist.SIGHT, shut)
	environment.fog_density = lerpf(0.94, 1.0, mist)
	environment.fog_sky_affect = lerpf(0.35, 1.0, mist)
	if environment.volumetric_fog_enabled:
		environment.volumetric_fog_albedo = now.fog
		environment.volumetric_fog_density = clampf(0.9 / environment.fog_depth_end, 0.004, 0.03)
	sun.light_color = now.sun
	sun.light_energy = float(now.sun_energy) * float(place.light)
	sun.shadow_opacity = now.shade
	sun.rotation_degrees = Vector3(now.sun_angle.x, now.sun_angle.y, 0)
