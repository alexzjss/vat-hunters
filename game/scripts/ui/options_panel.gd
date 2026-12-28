extends PanelContainer

## Tela de opções: som, tela, controles e acessibilidade. Tudo vale na hora e fica salvo.

const Sign := preload("res://scripts/ui/road_sign.gd")
const Settings := preload("res://scripts/game_settings.gd")
const Audio := preload("res://scripts/case_audio.gd")

const VOLUMES := [["Master", "Geral"], ["Music", "Música"], ["Ambience", "Ambiente"], ["SFX", "Efeitos"],
	["Ghost", "Entidade"], ["Voice", "Falas"], ["UI", "Interface"]]

signal closed

var _waiting := ""
var _key_buttons := {}


func _ready() -> void:
	add_theme_stylebox_override("panel", Sign.plate(Color(0.06, 0.2, 0.15, 0.96), Color(Sign.WHITE, 0.8), 3, 24, 18))
	custom_minimum_size = Vector2(660, 0)
	_build()


func _build() -> void:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	add_child(page)
	Sign.text(page, "OPÇÕES", 34)
	var tabs := TabContainer.new()
	tabs.custom_minimum_size.y = 380
	tabs.add_theme_font_override("font", Sign.font())
	tabs.add_theme_stylebox_override("panel", Sign.plate(Color(0, 0, 0, 0.25), Color(Sign.WHITE, 0.2), 1, 16, 14))
	for state: Array in [["tab_selected", Sign.GREEN_LIT], ["tab_unselected", Color(0, 0, 0, 0.3)], ["tab_hovered", Sign.GREEN]]:
		tabs.add_theme_stylebox_override(state[0], Sign.plate(state[1], Color(Sign.WHITE, 0.3), 1, 14, 6))
	for role in ["font_selected_color", "font_unselected_color", "font_hovered_color"]:
		tabs.add_theme_color_override(role, Sign.WHITE)
	page.add_child(tabs)

	var sound := _tab(tabs, "Som")
	for entry: Array in VOLUMES:
		var bus := StringName(entry[0])
		_slider(sound, entry[1], 0.0, 1.0, Audio.get_bus_linear(bus), func(level: float) -> void:
			Audio.set_bus_linear(bus, level)
			Audio.save_settings(bus, level))

	var screen := _tab(tabs, "Tela")
	_toggle(screen, "Tela cheia", "fullscreen")
	_toggle(screen, "Sincronização vertical", "vsync")
	_choice(screen, "Limite de quadros", "max_fps", [["Sem limite", 0], ["30", 30], ["60", 60], ["120", 120]])
	_choice(screen, "Resolução 3D", "render_scale", [["100%", 1.0], ["85%", 0.85], ["70%", 0.7], ["55%", 0.55]])

	var controls := _tab(tabs, "Controles")
	_slider(controls, "Sensibilidade do mouse", 0.2, 3.0, Settings.get_value("sensitivity"), func(value: float) -> void:
		Settings.set_value("sensitivity", value, get_tree().root))
	_toggle(controls, "Inverter eixo vertical", "invert_y")
	for entry: Array in Settings.ACTIONS:
		var action: String = entry[0]
		var row := _row(controls, entry[1])
		var key := Sign.button(row, Settings.key_name(action), func() -> void: pass, 15, 170)
		key.pressed.connect(func() -> void:
			_refresh_keys()
			_waiting = action
			key.text = "aperte a tecla…")
		_key_buttons[action] = key
	Sign.button(controls, "Restaurar teclas", func() -> void:
		Settings.reset_keys()
		_refresh_keys(), 15)

	var access := _tab(tabs, "Acessibilidade")
	_choice(access, "Tamanho da interface", "ui_scale", [["100%", 1.0], ["115%", 1.15], ["130%", 1.3]])
	_toggle(access, "Menu calmo (estrada parada)", "calm_menu")

	Sign.button(page, "‹  Voltar", func() -> void: closed.emit(), 22, 200)


func _input(event: InputEvent) -> void:
	if _waiting.is_empty() or not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.physical_keycode != KEY_ESCAPE:
		Settings.rebind(_waiting, event.physical_keycode)
	_waiting = ""
	_refresh_keys()
	get_viewport().set_input_as_handled()


func _refresh_keys() -> void:
	_waiting = ""
	for action: String in _key_buttons:
		(_key_buttons[action] as Button).text = Settings.key_name(action)


func _tab(tabs: TabContainer, title: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = title
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	return list


func _row(parent: Control, title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)
	var label := Sign.text(row, title, 18)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return row


func _slider(parent: Control, title: String, low: float, high: float, value: float, changed: Callable) -> void:
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(260, 24)
	slider.value_changed.connect(changed)
	# Trilhos claros: o tema de tinta do dossiê some no verde da placa.
	for state: Array in [["slider", Color(Sign.WHITE, 0.25)], ["grabber_area", Sign.AMBER], ["grabber_area_highlight", Sign.AMBER]]:
		var track := StyleBoxFlat.new()
		track.bg_color = state[1]
		track.content_margin_top = 3.0
		track.content_margin_bottom = 3.0
		slider.add_theme_stylebox_override(state[0], track)
	var knob := Image.create_empty(8, 20, false, Image.FORMAT_RGBA8)
	knob.fill(Sign.WHITE)
	for role in ["grabber", "grabber_highlight"]:
		slider.add_theme_icon_override(role, ImageTexture.create_from_image(knob))
	_row(parent, title).add_child(slider)


func _toggle(parent: Control, title: String, key: String) -> void:
	var check := CheckButton.new()
	check.button_pressed = Settings.get_value(key)
	check.toggled.connect(func(on: bool) -> void: Settings.set_value(key, on, get_tree().root))
	_row(parent, title).add_child(check)


func _choice(parent: Control, title: String, key: String, options: Array) -> void:
	var picker := OptionButton.new()
	picker.custom_minimum_size.x = 170
	for i in range(options.size()):
		picker.add_item(options[i][0])
		if is_equal_approx(float(options[i][1]), float(Settings.get_value(key))):
			picker.selected = i
	picker.item_selected.connect(func(index: int) -> void: Settings.set_value(key, options[index][1], get_tree().root))
	_row(parent, title).add_child(picker)
