extends RefCounted

## Ajustes de tela e controles (o volume fica em case_audio.gd).

const PATH := "user://game_settings.cfg"
const ACTIONS := [
	["move_forward", "Andar para a frente"], ["move_back", "Andar para trás"],
	["move_left", "Andar para a esquerda"], ["move_right", "Andar para a direita"],
	["sprint", "Correr"], ["interact", "Investigar / usar"], ["reload", "Recarregar"],
	["flashlight", "Lanterna"], ["journal", "Diário"], ["item_wheel", "Roda de equipamento"],
	["backpack", "Abrir a mochila"], ["drop_item", "Largar no chão"],
]
const DEFAULTS := {
	"sensitivity": 1.0, "invert_y": false, "fullscreen": false, "vsync": true,
	"max_fps": 0, "render_height": 0, "ui_scale": 1.0, "calm_menu": false,
}
## Altura em pixels do mundo 3D; 0 é a nativa da janela. Texto e menus não mudam.
const RESOLUTIONS := [["720p", 720], ["900p", 900], ["1080p", 1080], ["1440p", 1440], ["Nativa", 0]]

static var path := PATH
static var values: Dictionary = DEFAULTS.duplicate()


static func get_value(key: String) -> Variant:
	return values.get(key, DEFAULTS[key])


static func set_value(key: String, value: Variant, root: Window) -> void:
	values[key] = value
	apply(root)
	_store("game", key, value)


static func load_settings(root: Window) -> void:
	values = DEFAULTS.duplicate()
	var config := ConfigFile.new()
	if config.load(path) == OK:
		for key: String in DEFAULTS:
			var saved: Variant = config.get_value("game", key, DEFAULTS[key])
			if typeof(saved) == typeof(DEFAULTS[key]):
				values[key] = saved
		for entry: Array in ACTIONS:
			var code: Variant = config.get_value("keys", entry[0], 0)
			if code is int and code != 0:
				_bind(entry[0], code)
	apply(root)


static func apply(root: Window) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	if bool(get_value("fullscreen")) != full:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if get_value("fullscreen") else DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if get_value("vsync") else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(get_value("max_fps"))
	var refit := _fit_render.bind(root)
	if not root.size_changed.is_connected(refit):
		root.size_changed.connect(refit)
	_fit_render(root)
	root.content_scale_factor = float(get_value("ui_scale"))


## Fração da janela que o 3D precisa ter para sair na altura escolhida (nunca amplia).
static func render_scale(window_height: int) -> float:
	var target := int(get_value("render_height"))
	if target <= 0 or window_height <= 0:
		return 1.0
	return minf(1.0, float(target) / window_height)


static func _fit_render(root: Window) -> void:
	root.scaling_3d_scale = render_scale(root.size.y)


## Suavização de bordas do 3D: MSAA nas silhuetas e, no Forward+, SMAA no que sobra.
## O TAA fica de fora: borrava a imagem e deixava rastro nos galhos.
static func smooth(view: Viewport) -> void:
	view.use_taa = false
	view.msaa_3d = Viewport.MSAA_4X
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		view.msaa_3d = Viewport.MSAA_2X
		view.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA


static func key_name(action: String) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
			return OS.get_keycode_string(code)
	return "—"


static func rebind(action: String, code: int) -> void:
	_bind(action, code)
	_store("keys", action, code)


static func reset_keys() -> void:
	InputMap.load_from_project_settings()
	var config := ConfigFile.new()
	if config.load(path) == OK and config.has_section("keys"):
		config.erase_section("keys")
		config.save(path)


static func _bind(action: String, code: int) -> void:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			InputMap.action_erase_event(action, event)
	var key := InputEventKey.new()
	key.physical_keycode = code as Key
	InputMap.action_add_event(action, key)


static func _store(section: String, key: String, value: Variant) -> void:
	var config := ConfigFile.new()
	config.load(path)
	config.set_value(section, key, value)
	config.save(path)
