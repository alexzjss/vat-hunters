extends RefCounted
## Preferências locais de imagem e controle, no mesmo arquivo dos volumes.

const Audio := preload("res://scripts/case_audio.gd")
const SECTION := "options"
const LOOK_BASE := 0.0025
const SENSITIVITY_RANGE := Vector2(0.25, 2.5)
## Gama aplicada só ao mundo 3D; 1.0 é a imagem original.
const BRIGHTNESS_RANGE := Vector2(0.8, 1.8)

static var sensitivity := 1.0
static var brightness := 1.0
static var fullscreen := false


static func look_speed() -> float:
	return LOOK_BASE * sensitivity


static func value_of(key: String) -> float:
	return sensitivity if key == "sensitivity" else brightness


static func set_value(key: String, value: float) -> void:
	if key == "sensitivity":
		sensitivity = value
	else:
		brightness = value


static func load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(Audio.settings_path) != OK:
		return
	sensitivity = _number(config, "sensitivity", 1.0, SENSITIVITY_RANGE)
	brightness = _number(config, "brightness", 1.0, BRIGHTNESS_RANGE)
	var wanted: Variant = config.get_value(SECTION, "fullscreen", false)
	fullscreen = wanted is bool and wanted


static func save_settings() -> Error:
	var config := ConfigFile.new()
	if FileAccess.file_exists(Audio.settings_path) and config.load(Audio.settings_path) != OK:
		config = ConfigFile.new()
	config.set_value(SECTION, "sensitivity", sensitivity)
	config.set_value(SECTION, "brightness", brightness)
	config.set_value(SECTION, "fullscreen", fullscreen)
	return config.save(Audio.settings_path)


static func apply_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if full != fullscreen:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)


static func _number(config: ConfigFile, key: String, fallback: float, limits: Vector2) -> float:
	var value: Variant = config.get_value(SECTION, key, fallback)
	if (value is float or value is int) and is_finite(float(value)):
		return clampf(float(value), limits.x, limits.y)
	return fallback
