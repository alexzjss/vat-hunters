extends PanelContainer

## O painel de opções do carro: som, tela, controles e acessibilidade. Tudo vale na hora
## e fica salvo.

const Sign := preload("res://scripts/ui/road_sign.gd")
const Style := preload("res://scripts/ui/car_style.gd")
const Settings := preload("res://scripts/game_settings.gd")
const Audio := preload("res://scripts/case_audio.gd")

const PIXELS := Vector2i(760, 470)

const VOLUMES := [["Master", "Geral"], ["Music", "Música"], ["Ambience", "Ambiente"], ["SFX", "Efeitos"],
	["Ghost", "Entidade"], ["Voice", "Falas"], ["UI", "Interface"]]

signal closed

var _waiting := ""
var _key_buttons := {}


func _ready() -> void:
	add_theme_stylebox_override("panel", Style.skin("wood", 4, 20, 14))
	_build()


func _build() -> void:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 10)
	add_child(page)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	page.add_child(head)
	Style.tape(head, "Opções", 28).size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_BEGIN
	Style.key(head, "‹  VOLTAR", func() -> void: closed.emit(), 22, 170)
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_override("font", Sign.font())
	tabs.add_theme_font_size_override("font_size", 19)
	tabs.add_theme_stylebox_override("panel", Style.skin("brushed", 4, 16, 10))
	for state: Array in [["tab_selected", "key_lit"], ["tab_unselected", "key_down"], ["tab_hovered", "key"]]:
		tabs.add_theme_stylebox_override(state[0], Style.skin(state[1], 9, 16, 5))
	for role in ["font_selected_color", "font_unselected_color", "font_hovered_color"]:
		tabs.add_theme_color_override(role, Style.INK)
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
		var key := Style.key(row, Settings.key_name(action), func() -> void: pass, 17, 180)
		key.pressed.connect(func() -> void:
			_refresh_keys()
			_waiting = action
			key.text = "aperte a tecla…")
		_key_buttons[action] = key
	Style.key(controls, "Restaurar teclas", func() -> void:
		Settings.reset_keys()
		_refresh_keys(), 17)

	var access := _tab(tabs, "Acessibilidade")
	_choice(access, "Tamanho da interface", "ui_scale", [["100%", 1.0], ["115%", 1.15], ["130%", 1.3]])
	_toggle(access, "Menu calmo (estrada parada)", "calm_menu")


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
	var label := Style.tape(row, title, 17)
	label.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_BEGIN
	return row


func _slider(parent: Control, title: String, low: float, high: float, value: float, changed: Callable) -> void:
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(300, 40)
	slider.value_changed.connect(changed)
	# Uma fenda no painel com a alavanca cromada.
	for state: Array in [["slider", Color("#0b0a09")], ["grabber_area", Style.AMBER], ["grabber_area_highlight", Style.AMBER]]:
		var track := StyleBoxFlat.new()
		track.bg_color = state[1]
		track.set_corner_radius_all(4)
		track.content_margin_top = 4.0
		track.content_margin_bottom = 4.0
		slider.add_theme_stylebox_override(state[0], track)
	for role in ["grabber", "grabber_highlight"]:
		slider.add_theme_icon_override(role, Style.texture("lever"))
	_row(parent, title).add_child(slider)


func _toggle(parent: Control, title: String, key: String) -> void:
	var check := CheckButton.new()
	check.button_pressed = Settings.get_value(key)
	# A chave é uma peça 3D (relief.gd); aqui fica só o espaço dela.
	var room := ImageTexture.create_from_image(Image.create_empty(44, 56, false, Image.FORMAT_RGBA8))
	for role in ["checked", "checked_mirrored", "unchecked", "unchecked_mirrored"]:
		check.add_theme_icon_override(role, room)
	check.toggled.connect(func(on: bool) -> void: Settings.set_value(key, on, get_tree().root))
	_row(parent, title).add_child(check)


func _choice(parent: Control, title: String, key: String, options: Array) -> void:
	var picker := OptionButton.new()
	picker.custom_minimum_size.x = 190
	for role in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		picker.add_theme_color_override(role, Style.INK)
	picker.add_theme_stylebox_override("normal", Style.skin("key"))
	picker.add_theme_stylebox_override("hover", Style.skin("key_lit"))
	picker.add_theme_stylebox_override("pressed", Style.skin("key_down"))
	for i in range(options.size()):
		picker.add_item(options[i][0])
		if is_equal_approx(float(options[i][1]), float(Settings.get_value(key))):
			picker.selected = i
	picker.item_selected.connect(func(index: int) -> void: Settings.set_value(key, options[index][1], get_tree().root))
	_row(parent, title).add_child(picker)
