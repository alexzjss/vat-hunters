extends CanvasLayer

const UI := preload("res://scripts/ui_theme.gd")
const Audio := preload("res://scripts/case_audio.gd")
const Fonts := preload("res://scripts/fonts.gd")
const PlayerSettings := preload("res://scripts/player_settings.gd")
const BrightnessShader := preload("res://shaders/brightness.gdshader")
const MarkedText := preload("res://scripts/ui/marked_text.gd")
const CaseSheet := preload("res://scripts/ui/case_sheet.gd")
const Dossier := preload("res://scripts/ui/dossier.gd")
const KeyPrompt := preload("res://scripts/ui/key_prompt.gd")
const Sign := preload("res://scripts/ui/road_sign.gd")
const ItemWheel := preload("res://scripts/ui/item_wheel.gd")
const DamageShader := preload("res://shaders/hud_damage.gdshader")
const JOURNAL_TABS := ["Pistas", "Dedução", "Ritual"]
const BUS_LABELS := {
	&"Master": "Geral", &"Music": "Música", &"Ambience": "Ambiente", &"SFX": "Efeitos",
	&"Ghost": "Fantasma", &"Voice": "Voz", &"UI": "Interface",
}

signal resume_requested
signal leave_requested
signal volume_changed(level: float, bus: StringName)
## O leitor precisa do cursor: o caso solta ou recaptura o mouse.
signal reader_toggled
signal mark_requested(document: int, word: int, on: bool)
signal document_requested(document: int)

var layout: Control
var action: Label
var journal: Label
var journal_panel: PanelContainer
var pause_menu: PanelContainer
var volume_rows: VBoxContainer
var option_sliders: Dictionary = {}
var fullscreen_toggle: CheckButton
var _brightness: ColorRect
var finish: PanelContainer
var finish_message: Label
var finish_back: Button
var reader: PanelContainer
var _reader_title: Label
var reader_document := -1
var _reader_body: RichTextLabel
var _reader_paper: ColorRect
var _reader_ruled := false
var _reader_text := ""
var _reader_marks: Array = []
var _hovered_word := -1
var _painting := false
var _paint_on := true
var _clue_page: RichTextLabel
var _clue_text := ""
var case_sheet: CaseSheet
var _health_seen := 100
var _resume: Button
var _stamp: Dossier.Stamp
var _scrim: ColorRect
var _base: Control
var _status: Label
var _partner: Label
var _crosshair: Crosshair
## Falso enquanto uma vista de perto usa o cursor.
var aiming := true
var _action_panel: PanelContainer
## Só o botão, embaixo no centro; avisos curtos no canto; legenda só para fala.
var keys: KeyPrompt
var note: Label
var speaker: Label
var subtitle: Label
var _needs_reload := false
var _tabs: TabContainer
var _pages: Array[Label] = []
var _clue_badge: Label
var _vignette: Vignette
var _guide: Label
var _damage: ColorRect
var _damage_material: ShaderMaterial
var _revive: Ring
var _bearing: Bearing
var _clue_until := 0
var equipment_slots := 6
var _ammo: Label
var _ammo_seen := Vector2i(-1, -1)
var _ammo_until := 0
var _hit_until := 0
var wheel: ItemWheel
var _wheel_entries: Callable
var _wheel_pick: Callable
var _wheel_current: Callable


func build(case_title: String, case_location: String, slots := 6) -> void:
	equipment_slots = slots
	layer = 2
	PlayerSettings.load_settings()
	_build_brightness()
	layout = Control.new()
	layout.theme = UI.shared()
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.resized.connect(_arrange)
	_damage = ColorRect.new()
	_damage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_damage_material = ShaderMaterial.new()
	_damage_material.shader = DamageShader
	_damage.material = _damage_material
	layout.add_child(_damage)
	_damage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_damage.hide()
	_vignette = Vignette.new()
	_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(_vignette)
	_vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vignette.hide()
	_base = Control.new()
	_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layout.add_child(_base)
	_base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_hud()
	wheel = ItemWheel.new()
	layout.add_child(wheel)
	wheel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim = ColorRect.new()
	_scrim.color = Color("#05090ECC")
	layout.add_child(_scrim)
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.hide()
	_build_pause()
	_build_finish(case_title)
	_build_journal(case_title, case_location)
	_build_reader()
	_arrange()


## Camada própria entre o mundo e a HUD: o brilho não lava o papel da interface.
func _build_brightness() -> void:
	var filter := CanvasLayer.new()
	filter.layer = 1
	add_child(filter)
	_brightness = ColorRect.new()
	_brightness.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = BrightnessShader
	_brightness.material = material
	filter.add_child(_brightness)
	_brightness.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_apply_brightness()


func _apply_brightness() -> void:
	(_brightness.material as ShaderMaterial).set_shader_parameter(&"gamma", PlayerSettings.brightness)
	_brightness.visible = not is_equal_approx(PlayerSettings.brightness, 1.0)


func _option_slider(parent: Control, title: String, key: String, limits: Vector2) -> HSlider:
	var row := UI.row(parent, 12)
	var label := UI.label(row, title, 14)
	label.custom_minimum_size.x = 110
	var slider := HSlider.new()
	slider.focus_mode = Control.FOCUS_ALL
	slider.min_value = limits.x
	slider.max_value = limits.y
	slider.step = 0.05
	slider.value = PlayerSettings.value_of(key)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(180, 18)
	row.add_child(slider)
	var percent := UI.label(row, _percent(slider.value), 13)
	percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	percent.custom_minimum_size.x = 44
	var apply := func() -> void:
		PlayerSettings.set_value(key, slider.value)
		_apply_brightness()
		PlayerSettings.save_settings()
	# O texto só muda ao soltar: mudar no meio do arraste foge do cursor.
	var dragging := [false]
	slider.drag_started.connect(func() -> void: dragging[0] = true)
	slider.drag_ended.connect(func(_changed: bool) -> void:
		dragging[0] = false
		apply.call())
	slider.value_changed.connect(func(value: float) -> void:
		percent.text = _percent(value)
		if key != "text_scale" or not dragging[0]:
			apply.call())
	option_sliders[key] = slider
	return slider


func _build_hud() -> void:
	_crosshair = Crosshair.new()
	_base.add_child(_crosshair)
	_crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_crosshair.offset_left = -10
	_crosshair.offset_right = 10
	_crosshair.offset_top = -12
	_crosshair.offset_bottom = 12
	_ammo = UI.label(_base, "", 14, UI.LIGHT_AMBER)
	_ammo.add_theme_color_override("font_shadow_color", UI.SLATE)
	_ammo.add_theme_constant_override("shadow_offset_y", 2)
	_ammo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_ammo.offset_left = -330
	_ammo.offset_right = -28
	_ammo.offset_top = -48
	_ammo.offset_bottom = -22
	_ammo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ammo.hide()
	var bottom := UI.stack(_base, 7)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.offset_left = -310
	bottom.offset_right = 310
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_bottom = -22
	var center := _centered(bottom)
	_status = _field_text(center, "", 19, Color("#D2E7F6"))
	var marker := UI.row(bottom, 8)
	marker.alignment = BoxContainer.ALIGNMENT_CENTER
	_bearing = Bearing.new()
	marker.add_child(_bearing)
	_partner = _field_text(marker, "", 14, UI.LIGHT_AMBER)
	speaker = Sign.text(bottom, "", 13, Sign.AMBER)
	subtitle = Sign.text(bottom, "", 20)
	for line: Label in [speaker, subtitle]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# Sem largura mínima a quebra de linha é medida com 1 px e a fala sai da tela.
		line.custom_minimum_size.x = 620
		line.add_theme_color_override("font_outline_color", Color.BLACK)
		line.add_theme_constant_override("outline_size", 8)
		line.hide()
	_revive = Ring.new()
	_centered(bottom).add_child(_revive)
	keys = KeyPrompt.new()
	_centered(bottom).add_child(keys)
	keys.hide()
	# O texto inteiro do pedido fica guardado aqui, sem aparecer.
	action = UI.label(_base, "", 14)
	action.hide()
	var corner := UI.stack(_base, 0)
	corner.position = Vector2(26, 24)
	corner.size = Vector2(300, 0)
	_action_panel = _tag(corner)
	_action_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_action_panel.modulate.a = 0.0
	note = UI.label(_action_panel, "", 12)


func _build_journal(case_title: String, case_location: String) -> void:
	journal_panel = Dossier.sheet(layout, Dossier.SHEET_TINT, 24, 18)
	var content := Dossier.body(journal_panel, 8)
	UI.label(content, "ARQUIVO FEDERAL  /  CADERNO COMPARTILHADO", 11, UI.FADED_INK)
	UI.label(content, "Diário de Campo", 27, UI.INK, true)
	var case_label := UI.label(content, "%s • %s" % [case_title, case_location], 13, UI.FADED_INK)
	case_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(_tabs)
	for tab: String in JOURNAL_TABS:
		var scroll := ScrollContainer.new()
		scroll.name = tab
		scroll.follow_focus = true
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_tabs.add_child(scroll)
		var page := UI.label(scroll, "", 15)
		page.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_theme_constant_override("line_spacing", 5)
		_pages.append(page)
	var footer := UI.row(content)
	var shortcut := UI.label(footer, "[Tab / J] Fechar dossiê", 12, UI.FADED_INK)
	shortcut.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clue_badge = UI.label(footer, "● NOVA PISTA", 13, UI.STAMP_RED, true)
	_clue_badge.hide()
	journal = Label.new()
	journal.hide()
	journal_panel.add_child(journal)
	var clip := Dossier.Clip.new()
	journal_panel.add_child(clip)
	clip.size_flags_horizontal = Control.SIZE_SHRINK_END
	clip.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	journal_panel.hide()


## Caso com coleta na maleta: o guia do menu ESC explica a coleta e as teclas 1–3.
func use_trunk_guide(limit := 3) -> void:
	_guide.text = _guide.text.replace("(ou 1–6)", "(ou 1–%d)\nClique pega/devolve na maleta · E reabastece\nGrifem os documentos e preencham a Ficha no dossiê\nSal na mão + clique no chão risca um círculo" % limit) \
		.replace("4/5+E ou clique salgam e queimam os ossos", "Na cova, segure E ou o clique para cavar, salgar e queimar")


func set_field_guide(text: String) -> void:
	_guide.text = text


## Documento aberto em tamanho de leitura; fecha com E, Esc ou clique, sem pausar.
func _build_reader() -> void:
	reader = _overlay_card(Dossier.SHEET_TINT)
	reader.set_meta(&"width", 640.0)
	reader.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var content := Dossier.body(reader, 12)
	UI.label(content, "PEÇA RECOLHIDA EM CAMPO", 11, UI.FADED_INK)
	_reader_title = UI.label(content, "", 22, UI.STAMP_RED, true)
	_reader_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(HSeparator.new())
	# A folha própria do documento fica sob o texto, dentro da pasta.
	var sheet := PanelContainer.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(sheet)
	_reader_paper = ColorRect.new()
	_reader_paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.add_child(_reader_paper)
	var margins := MarginContainer.new()
	margins.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		margins.add_theme_constant_override("margin_" + side, 16)
	sheet.add_child(margins)
	_reader_body = _rich_text(margins, 21)
	_reader_body.draw.connect(_draw_rules)
	_reader_body.fit_content = true
	_reader_body.scroll_active = false
	_reader_body.meta_hover_started.connect(func(meta: Variant) -> void:
		_hovered_word = int(str(meta))
		if _painting:
			_paint(_hovered_word))
	_reader_body.meta_hover_ended.connect(func(_meta: Variant) -> void: _hovered_word = -1)
	var footer := UI.row(content, 10)
	var hint := UI.label(footer, "Clique ou arraste para grifar", 12, UI.FADED_INK)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UI.button(footer, "[E] Guardar", close_document)


func _rich_text(parent: Control, size_px: int) -> RichTextLabel:
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.meta_underlined = false
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_color_override("default_color", UI.INK)
	text.add_theme_font_size_override("normal_font_size", size_px)
	text.add_theme_constant_override("line_separation", 8)
	parent.add_child(text)
	return text


## Cada documento tem a letra e o papel de quem o escreveu; sem "hand", é a
## anotação datilografada dos próprios caçadores.
const HANDS := {
	"ledger": {"face": "im_fell_english", "size": 24, "ink": "#1f2a3a", "paper": "#cfd3bd", "ruled": true},
	"note": {"face": "caveat", "size": 28, "ink": "#1d2746", "paper": "#d9cdb0", "ruled": false},
	"print": {"face": "im_fell_english", "size": 23, "ink": "#3a2418", "paper": "#dcc9a0", "ruled": false},
	"rough": {"face": "reenie_beanie", "size": 31, "ink": "#1c1a16", "paper": "#c9bb98", "ruled": false},
	"sexton": {"face": "reenie_beanie", "size": 31, "ink": "#14130f", "paper": "#c3bb9e", "ruled": true},
	"diary": {"face": "la_belle_aurore", "size": 27, "ink": "#3b1f2b", "paper": "#e4d6bd", "ruled": true},
}


func _apply_hand(hand: String) -> void:
	var style: Dictionary = HANDS.get(hand, {})
	_reader_ruled = style.get("ruled", false)
	if style.is_empty():
		_reader_body.remove_theme_font_override("normal_font")
		_reader_body.add_theme_font_size_override("normal_font_size", 21)
		_reader_body.add_theme_color_override("default_color", UI.INK)
		_reader_paper.color = Color.TRANSPARENT
	else:
		_reader_body.add_theme_font_override("normal_font", Fonts.face(style.face))
		_reader_body.add_theme_font_size_override("normal_font_size", style.size)
		_reader_body.add_theme_color_override("default_color", Color(style.ink))
		_reader_paper.color = Color(style.paper)
	_reader_body.queue_redraw()


func _draw_rules() -> void:
	if not _reader_ruled:
		return
	for line in range(_reader_body.get_line_count()):
		var y := _reader_body.get_line_offset(line) + _reader_body.get_line_height(line) - 3.0
		_reader_body.draw_line(Vector2(0, y), Vector2(_reader_body.size.x, y), Color(0.16, 0.23, 0.36, 0.28), 1.0)


func show_document(index: int, title: String, text: String, marks: Array, hand := "") -> void:
	if finish.visible or pause_menu.visible:
		return
	close_wheel(false)
	journal_panel.hide()
	reader_document = index
	_apply_hand(hand)
	_reader_text = text
	_reader_title.text = title
	_painting = false
	_hovered_word = -1
	set_document_marks(marks)
	reader.show()
	_crosshair.hide()
	_arrange()
	reader_toggled.emit()


func set_document_marks(marks: Array) -> void:
	_reader_marks = marks.duplicate()
	_reader_body.text = MarkedText.bbcode(_reader_text, _reader_marks, true)


func close_document() -> void:
	if reader == null or not reader.visible:
		return
	reader.hide()
	reader_document = -1
	_painting = false
	_crosshair.visible = _base.visible
	reader_toggled.emit()


## Pinta (ou apaga) uma palavra; quem decide o estado final é o anfitrião.
func _paint(word: int) -> void:
	if word >= 0 and (word in _reader_marks) != _paint_on:
		mark_requested.emit(reader_document, word, _paint_on)


## Pistas clicáveis: troca a página de texto simples por uma com os documentos.
func enable_documents() -> void:
	_clue_page = _rich_text(_page_box(0), 15)
	_clue_page.fit_content = true
	_clue_page.scroll_active = false
	_clue_page.meta_clicked.connect(func(meta: Variant) -> void: document_requested.emit(int(str(meta))))


## Casos com quadro: o dossiê mostra só o que foi recolhido.
func only_clues() -> void:
	for i in range(1, _tabs.get_tab_count()):
		_tabs.set_tab_hidden(i, true)


## A aba de dedução vira a ficha que a dupla preenche.
func enable_sheet() -> void:
	case_sheet = CaseSheet.new()
	_page_box(1).add_child(case_sheet)
	_tabs.set_tab_title(1, "Ficha")


## Esconde o texto simples de uma aba e devolve uma coluna no lugar dele.
func _page_box(index: int) -> VBoxContainer:
	var scroll: ScrollContainer = _pages[index].get_parent()
	var box := UI.stack(scroll, 0)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pages[index].reparent(box)
	_pages[index].hide()
	return box


func set_clue_page(bbcode: String) -> void:
	if _clue_page != null and bbcode != _clue_text:
		_clue_text = bbcode
		_clue_page.text = bbcode


func _build_pause() -> void:
	pause_menu = _overlay_card(Dossier.SHEET_TINT)
	pause_menu.set_meta(&"width", 540.0)
	var content := Dossier.body(pause_menu, 4)
	var header := UI.row(content)
	var heading := UI.label(header, "Menu da investigação", 24, UI.INK, true)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(Dossier.Stamp.new("SEM PAUSA", UI.STAMP_RED, 13))
	var notice := UI.label(content, "Sessão cooperativa ativa — a partida não pausa.", 13, UI.STAMP_RED)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	content.add_child(HSeparator.new())
	UI.label(content, "GUIA RÁPIDO DE CAMPO", 13, UI.INK, true)
	_guide = UI.label(content, "WASD mover · Shift correr · mouse olhar\nSegure Q: roda de equipamento (ou 1–6)\nF lanterna · clique usa/ataca com o item · R recarrega\nE investigar/usar · segurar E reanimar\n4/5+E ou clique salgam e queimam os ossos\nTab/J dossiê de campo · Esc abrir ou fechar este menu", 13)
	_guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_guide.add_theme_constant_override("line_spacing", 0)
	content.add_child(HSeparator.new())
	UI.label(content, "ÁUDIO", 13, UI.INK, true)
	volume_rows = UI.stack(content, 0)
	var focus_chain: Array[Control] = []
	for bus: StringName in Audio.BUSES:
		var row := UI.row(volume_rows, 12)
		var label := UI.label(row, BUS_LABELS[bus], 14)
		label.custom_minimum_size.x = 110
		var slider := HSlider.new()
		slider.focus_mode = Control.FOCUS_ALL
		slider.max_value = 1.0
		slider.step = 0.01
		slider.value = Audio.get_bus_linear(bus)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.custom_minimum_size = Vector2(180, 18)
		slider.tooltip_text = label.text
		row.add_child(slider)
		var percent := UI.label(row, _percent(slider.value), 13)
		percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		percent.custom_minimum_size.x = 44
		slider.value_changed.connect(func(level: float) -> void:
			percent.text = _percent(level)
			volume_changed.emit(level, bus))
		focus_chain.append(slider)
	content.add_child(HSeparator.new())
	UI.label(content, "IMAGEM E CONTROLE", 13, UI.INK, true)
	var options := UI.stack(content, 0)
	focus_chain.append(_option_slider(options, "Brilho", "brightness", PlayerSettings.BRIGHTNESS_RANGE))
	focus_chain.append(_option_slider(options, "Mouse", "sensitivity", PlayerSettings.SENSITIVITY_RANGE))
	focus_chain.append(_option_slider(options, "Texto", "text_scale", PlayerSettings.TEXT_RANGE))
	fullscreen_toggle = CheckButton.new()
	fullscreen_toggle.text = "Tela cheia"
	fullscreen_toggle.button_pressed = PlayerSettings.is_fullscreen()
	fullscreen_toggle.add_theme_font_size_override("font_size", 14)
	for state: StringName in [&"font_color", &"font_pressed_color", &"font_hover_color", &"font_focus_color", &"font_hover_pressed_color"]:
		fullscreen_toggle.add_theme_color_override(state, UI.INK)
	fullscreen_toggle.toggled.connect(func(on: bool) -> void:
		PlayerSettings.set_fullscreen(on))
	options.add_child(fullscreen_toggle)
	focus_chain.append(fullscreen_toggle)
	focus_chain.append(_resolution_slider(options))
	UI.label(content, "↑ / ↓ Selecionar   ·   ← / → Ajustar   ·   Esc Retomar", 11, UI.FADED_INK)
	var buttons := UI.row(content, 10)
	_resume = UI.button(buttons, "Retomar investigação", func() -> void: resume_requested.emit(), &"PrimaryButton")
	_resume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var leave := UI.button(buttons, "Voltar ao lobby", func() -> void: leave_requested.emit())
	focus_chain.append(_resume)
	focus_chain.append(leave)
	for i in range(focus_chain.size()):
		var current := focus_chain[i]
		current.focus_neighbor_top = current.get_path_to(focus_chain[posmod(i - 1, focus_chain.size())])
		current.focus_neighbor_bottom = current.get_path_to(focus_chain[(i + 1) % focus_chain.size()])


func _build_finish(case_title: String) -> void:
	finish = _overlay_card(Dossier.SHEET_TINT)
	var content := Dossier.body(finish, 12)
	UI.label(content, "ARQUIVO FEDERAL   /   RELATÓRIO FINAL", 11, UI.FADED_INK)
	var heading := UI.label(content, "Relatório de Encerramento de Caso", 22, UI.INK, true)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.label(content, case_title, 14, UI.FADED_INK)
	content.add_child(HSeparator.new())
	_stamp = Dossier.Stamp.new("", UI.STAMP_RED, 24)
	_stamp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	content.add_child(_stamp)
	finish_message = UI.label(content, "", 15)
	finish_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	finish_back = UI.button(content, "Voltar ao lobby", func() -> void: leave_requested.emit(), &"PrimaryButton")
	UI.label(content, "[Tab / J] Consultar diário de campo", 12, UI.FADED_INK)


## Liga a roda ao caso: `entries` lista o que o caçador carrega, `current` diz o que
## está na mão e `pick` empunha o slot escolhido.
func bind_wheel(entries: Callable, current: Callable, pick: Callable) -> void:
	_wheel_current = current
	_wheel_entries = entries
	_wheel_pick = pick


## Monta as entradas da roda a partir dos slots carregados e do estoque [cartuchos, sal, gasolina].
static func wheel_entries(slots: Array, stock: Array) -> Array:
	var list := []
	var ordered := slots.duplicate()
	ordered.sort()
	for slot: int in ordered:
		var note := ""
		if stock.size() >= 3:
			match slot:
				2:
					note = "%d cartuchos de sal" % stock[0]
				4:
					note = "Sal para o ritual: %d" % stock[1]
				5:
					note = "Combustível: %d" % stock[2]
		list.append({"slot": slot, "note": note})
	return list


func open_wheel(current := 0) -> void:
	if not _wheel_entries.is_valid() or wheel.visible:
		return
	wheel.open(_wheel_entries.call(), current)
	_crosshair.hide()


func move_wheel(motion: Vector2) -> void:
	if wheel.visible:
		wheel.point(motion)


func close_wheel(commit: bool) -> void:
	if wheel == null or not wheel.visible:
		return
	var slot: int = wheel.selected_slot()
	wheel.hide()
	_crosshair.visible = _base.visible
	if commit and slot != 0 and _wheel_pick.is_valid():
		_wheel_pick.call(slot)


func _wheel_allowed() -> bool:
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or DisplayServer.get_name() == "headless"
	return visible and _base.visible and captured and not _vignette.visible and not (journal_panel.visible
		or pause_menu.visible or finish.visible or reader.visible)


## A HUD recebe a entrada antes do caçador, então a roda segura o olhar e os cliques.
func _input(event: InputEvent) -> void:
	if wheel == null:
		return
	if reader.visible:
		if event.is_action_pressed("interact") or event.is_action_pressed("ui_cancel"):
			close_document()
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("journal"):
			close_document()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			# A primeira palavra define se o arrasto grifa ou apaga.
			_painting = event.pressed
			if _painting and _hovered_word >= 0:
				_paint_on = not _hovered_word in _reader_marks
				_paint(_hovered_word)
		return
	if not wheel.visible:
		if event.is_action_pressed("item_wheel") and _wheel_allowed():
			open_wheel(_wheel_current.call() if _wheel_current.is_valid() else 0)
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseMotion:
		move_wheel(event.relative)
	elif event.is_action_released("item_wheel"):
		close_wheel(true)
	elif event.is_action_pressed("journal") or event.is_action_pressed("ui_cancel"):
		close_wheel(false)
		return
	elif not event is InputEventMouseButton:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		close_wheel(false)


func set_journal_open(open: bool) -> void:
	if open:
		close_wheel(false)
		close_document()
	journal_panel.visible = open
	_arrange()
	if open and not pause_menu.visible:
		_tabs.get_tab_bar().grab_focus()
	elif not open:
		if finish.visible:
			finish_back.grab_focus()
		elif pause_menu.visible and layout.get_viewport().gui_get_focus_owner() == null:
			_resume.grab_focus()


func set_pause_open(open: bool) -> void:
	if open:
		close_wheel(false)
		close_document()
	pause_menu.visible = open
	_scrim.visible = open or finish.visible
	_arrange()
	if open:
		_resume.grab_focus()
	elif journal_panel.visible:
		_tabs.get_tab_bar().grab_focus()


func show_result(won: bool, message: String) -> void:
	set_pause_open(false)
	close_wheel(false)
	close_document()
	_base.hide()
	_vignette.hide()
	_damage.hide()
	_stamp.text = "CASO ENCERRADO" if won else "BAIXA EM CAMPO"
	_stamp.ink = UI.STAMP_BLUE if won else UI.STAMP_RED
	finish_back.theme_type_variation = &"PrimaryButton" if won else &"DangerButton"
	finish_back.text = "Seguir para o próximo vale" if won else "Voltar ao lobby"
	finish_message.text = message
	finish.show()
	_scrim.show()
	_arrange()
	finish_back.grab_focus()


func update_journal(transcript: String, clues: String, deduction: String, ritual: String) -> void:
	journal.text = transcript
	_pages[0].text = clues
	_pages[1].text = deduction
	_pages[2].text = ritual
	_clue_badge.visible = Time.get_ticks_msec() < _clue_until


func flag_clue() -> void:
	_clue_until = Time.get_ticks_msec() + 6500


func update_health(hp: int) -> void:
	# Um golpe tira o papel da frente.
	if hp < _health_seen:
		close_document()
	_health_seen = hp
	var severity := clampf(1.0 - hp / 100.0, 0.0, 1.0)
	_damage.visible = hp > 0 and severity > 0.0 and not finish.visible
	if _damage.visible:
		_damage_material.set_shader_parameter(&"severity", severity)


## Contador discreto: aparece ao atirar ou recarregar e fica fixo com a arma vazia.
func update_ammo(holding_shotgun: bool, loaded: int, pocket: int) -> void:
	var now := Time.get_ticks_msec()
	var reading := Vector2i(loaded, pocket)
	if reading != _ammo_seen or not holding_shotgun:
		_ammo_until = now + 2800 if holding_shotgun else 0
		_ammo_seen = reading if holding_shotgun else Vector2i(-1, -1)
	var empty := loaded == 0
	_needs_reload = holding_shotgun and empty and pocket > 0
	_ammo.visible = holding_shotgun and (empty or now < _ammo_until)
	if empty:
		_ammo.text = "ARMA VAZIA" if pocket > 0 else "SEM CARTUCHOS"
	else:
		_ammo.text = "Cartuchos %d  ·  bolso %d" % [loaded, pocket]
	var hit := now < _hit_until
	if _crosshair.hit != hit:
		_crosshair.hit = hit
		_crosshair.queue_redraw()


func hit_marker() -> void:
	_hit_until = Time.get_ticks_msec() + 450


func update_equipment(_slot: int) -> void:
	pass


func set_ring_key(key: String) -> void:
	_revive.key = key


func update_field(downed: bool, partner_distance: float, angle: float, revive_progress: float, prompt: String, notice: String) -> void:
	if finish.visible:
		return
	_vignette.visible = downed
	_status.visible = downed
	if downed:
		close_wheel(false)
	_crosshair.visible = aiming and not downed and not wheel.visible and not journal_panel.visible and not pause_menu.visible
	_bearing.get_parent().visible = partner_distance >= 0.0
	_bearing.angle = angle
	_bearing.queue_redraw()
	_partner.text = "%.0f m" % partner_distance
	action.text = prompt
	var asked := keys.read(prompt, revive_progress) if not downed else false
	if not asked:
		keys.show_keys(PackedStringArray(["R"] if _needs_reload and prompt.is_empty() and not downed else []), KeyPrompt.Mode.PRESS)
	_revive.get_parent().visible = revive_progress >= 0.0 and not keys.visible
	_revive.progress = revive_progress
	_revive.queue_redraw()
	keys.get_parent().visible = keys.visible
	var spoken := notice.contains("“")
	_say(notice if spoken else "")
	var written := "" if spoken else _short(notice)
	if written.is_empty() and not asked:
		written = _short(prompt)
	elif written.is_empty():
		written = _item_of(prompt)
	_write_note(written)


## Só a primeira frase: o canto não é lugar de explicação.
func _short(message: String) -> String:
	var first := message.get_slice("\n", 0).get_slice(". ", 0)
	return first.trim_suffix(".")


## Na maleta, o nome do item sob a mira.
func _item_of(prompt: String) -> String:
	for verb: String in ["[Clique] Pegar ", "[Clique] Devolver "]:
		if prompt.begins_with(verb) and not prompt.begins_with("[Clique] Pegar um item"):
			return prompt.get_slice("\n", 0).substr(verb.length())
	return ""


func _write_note(message: String) -> void:
	if not message.is_empty():
		note.text = message
		note.custom_minimum_size.x = minf(280.0, note.get_theme_font("font").get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 6.0)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_action_panel.modulate.a = move_toward(_action_panel.modulate.a, 0.0 if message.is_empty() else 1.0, 0.08)


## Fala de alguém: “Nome: “…”” vira legenda com quem disse em cima.
func _say(line: String) -> void:
	var open := line.find("“")
	var who := line.left(maxi(0, open)).strip_edges().trim_suffix(":").trim_prefix("📻 ") if open > 0 else ""
	speaker.text = who
	var said := line.substr(open) if open >= 0 else ""
	# Só fala: sem aspas. Fala com gesto depois: as aspas separam um do outro.
	subtitle.text = said.trim_prefix("“").trim_suffix("”") if said.ends_with("”") else said
	speaker.visible = not who.is_empty()
	subtitle.visible = open >= 0


func _arrange() -> void:
	if journal_panel == null:
		return
	var width := layout.size.x
	var height := layout.size.y
	var both := journal_panel.visible and (finish.visible or pause_menu.visible)
	var paper_width := minf(465.0, width * 0.40) if both else minf(465.0, width - 48.0)
	var center_x := (width - paper_width - 24.0) * 0.5 if both else width * 0.5
	journal_panel.position = Vector2(width - paper_width - 24, 22)
	journal_panel.size = Vector2(paper_width, clampf(height - 60.0, 300, 660))
	for card: PanelContainer in [pause_menu, finish, reader]:
		if card == null:
			continue
		var wanted: float = card.get_meta(&"width", 500.0)
		var card_width := minf(wanted, center_x * 2.0 - 36.0)
		card.size = Vector2(card_width, 0)
		# Com o texto ampliado um cartão alto encolhe inteiro em vez de sair da tela.
		var fit := minf(1.0, (height - 12.0) / maxf(1.0, card.size.y))
		card.scale = Vector2(fit, fit)
		card.position = Vector2(center_x - card_width * fit * 0.5, (height - card.size.y * fit) * 0.5)


func _centered(parent: Control) -> CenterContainer:
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(center)
	return center


## Texto solto sobre o mundo, com sombra para ler na névoa.
func _field_text(parent: Control, value: String, size_px: int, tint: Color) -> Label:
	var text := UI.label(parent, value, size_px, tint, true)
	text.add_theme_color_override("font_outline_color", Color(UI.NIGHT, 0.85))
	text.add_theme_constant_override("outline_size", 4)
	return text


## Etiqueta de papel para o prompt contextual.
func _tag(parent: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var surface := UI.box(Color(UI.PAPER, 0.93), Color(UI.INK, 0.6), 14, 7)
	surface.border_width_left = 6
	surface.shadow_color = Color(0, 0, 0, 0.5)
	surface.shadow_size = 5
	surface.shadow_offset = Vector2(2, 3)
	panel.add_theme_stylebox_override("panel", surface)
	parent.add_child(panel)
	return panel


## Mesmo ajuste de Opções > Tela, em degraus para as setas funcionarem como nas outras linhas.
func _resolution_slider(parent: Control) -> HSlider:
	var choices := PlayerSettings.Game.RESOLUTIONS
	var row := UI.row(parent, 12)
	UI.label(row, "Resolução 3D", 14).custom_minimum_size.x = 110
	var slider := HSlider.new()
	slider.focus_mode = Control.FOCUS_ALL
	slider.max_value = choices.size() - 1
	slider.tick_count = choices.size()
	slider.ticks_on_borders = true
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(180, 18)
	for i in range(choices.size()):
		if choices[i][1] == PlayerSettings.resolution():
			slider.value = i
	row.add_child(slider)
	var shown := UI.label(row, choices[int(slider.value)][0], 13)
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	shown.custom_minimum_size.x = 44
	slider.value_changed.connect(func(index: float) -> void:
		shown.text = choices[int(index)][0]
		PlayerSettings.set_resolution(choices[int(index)][1]))
	return slider


func _overlay_card(tint: Color) -> PanelContainer:
	var panel := Dossier.sheet(layout, tint, 26, 18)
	panel.minimum_size_changed.connect(_arrange, CONNECT_DEFERRED)
	panel.hide()
	return panel


func _percent(level: float) -> String:
	return "%d%%" % roundi(level * 100.0)


class Crosshair extends Control:
	var hit := false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if hit:
			# Acerto: a mira abre um X âmbar por um instante.
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
				draw_line(size * 0.5 + corner * 3.0, size * 0.5 + corner * 8.0, Color("#ffcf7a"), 2.0, true)
			return
		draw_circle(size * 0.5, 3.0, Color(0, 0, 0, 0.5), true, -1, true)
		draw_circle(size * 0.5, 1.7, Color("#D8D2C5CC"), true, -1, true)


class Bearing extends Control:
	var angle := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(38, 26)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_set_transform(size * 0.5, angle)
		draw_colored_polygon(PackedVector2Array([Vector2(0, -9), Vector2(7, 7), Vector2(0, 3), Vector2(-7, 7)]), UI.AMBER)


class Ring extends Control:
	var progress := 0.0
	var key := "E"

	func _init() -> void:
		custom_minimum_size = Vector2(50, 50)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_circle(size * 0.5, 23, Color("#0D131ADE"), true, -1, true)
		draw_arc(size * 0.5, 20, 0, TAU, 48, Color("#526371"), 3, true)
		if progress > 0.0:
			draw_arc(size * 0.5, 20, -PI * 0.5, TAU * progress - PI * 0.5, 48, Color("#E0B978"), 3, true)
		draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.5 - 5, size.y * 0.5 + 5), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#D8D2C5"))


class Vignette extends Control:
	func _ready() -> void:
		var shader := Shader.new()
		shader.code = "shader_type canvas_item; void fragment() { vec2 p = abs(UV * 2.0 - 1.0); float edge = smoothstep(0.30, 1.05, length(p)); COLOR = vec4(0.29, 0.44, 0.60, edge * (0.36 + 0.12 * sin(TIME * 3.0))); }"
		var frost := ShaderMaterial.new()
		frost.shader = shader
		material = frost
		resized.connect(queue_redraw)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
