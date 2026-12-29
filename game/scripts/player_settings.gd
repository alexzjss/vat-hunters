extends RefCounted
## Ajustes que o menu ESC mostra dentro do caso. Mouse, texto e tela cheia são os
## mesmos das Opções do menu principal (game_settings.gd); só o brilho mora aqui.

const Audio := preload("res://scripts/case_audio.gd")
const Game := preload("res://scripts/game_settings.gd")
const SECTION := "options"
const LOOK_BASE := 0.0025
const SENSITIVITY_RANGE := Vector2(0.2, 3.0)
## Gama aplicada só ao mundo 3D; 1.0 é a imagem original.
const BRIGHTNESS_RANGE := Vector2(0.8, 1.8)
## Escala de toda a interface (documento, diário, ficha e avisos).
const TEXT_RANGE := Vector2(1.0, 1.3)

static var brightness := 1.0


static func look_speed() -> float:
	return LOOK_BASE * float(Game.get_value("sensitivity"))


static func value_of(key: String) -> float:
	match key:
		"sensitivity":
			return float(Game.get_value("sensitivity"))
		"text_scale":
			return float(Game.get_value("ui_scale"))
	return brightness


static func set_value(key: String, value: float) -> void:
	match key:
		"sensitivity":
			Game.set_value("sensitivity", value, _window())
		"text_scale":
			Game.set_value("ui_scale", value, _window())
		_:
			brightness = value


static func is_fullscreen() -> bool:
	return bool(Game.get_value("fullscreen"))


static func set_fullscreen(on: bool) -> void:
	Game.set_value("fullscreen", on, _window())


static func resolution() -> int:
	return int(Game.get_value("render_height"))


static func set_resolution(height: int) -> void:
	Game.set_value("render_height", height, _window())


static func load_settings() -> void:
	brightness = 1.0
	var config := ConfigFile.new()
	if config.load(Audio.settings_path) != OK:
		return
	var value: Variant = config.get_value(SECTION, "brightness", 1.0)
	if (value is float or value is int) and is_finite(float(value)):
		brightness = clampf(float(value), BRIGHTNESS_RANGE.x, BRIGHTNESS_RANGE.y)


static func save_settings() -> Error:
	var config := ConfigFile.new()
	if FileAccess.file_exists(Audio.settings_path) and config.load(Audio.settings_path) != OK:
		config = ConfigFile.new()
	config.set_value(SECTION, "brightness", brightness)
	return config.save(Audio.settings_path)


static func _window() -> Window:
	return (Engine.get_main_loop() as SceneTree).root
