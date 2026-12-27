extends CanvasLayer

const UI := preload("res://scripts/ui_theme.gd")
const Audio := preload("res://scripts/case_audio.gd")
const SLOT_NAMES := ["Leitor", "Espingarda", "Ferro", "Sal", "Gasolina"]
const JOURNAL_TABS := ["Pistas", "Dedução", "Ritual"]
const BUS_LABELS := {
	&"Master": "Geral", &"Music": "Música", &"Ambience": "Ambiente", &"SFX": "Efeitos",
	&"Ghost": "Fantasma", &"Voice": "Voz", &"UI": "Interface",
}

signal resume_requested
signal leave_requested
signal volume_changed(level: float, bus: StringName)

var layout: Control
var equipment: Label
var meters: Label
var action: Label
var journal: Label
var journal_panel: PanelContainer
var pause_menu: PanelContainer
var volume_rows: VBoxContainer
var finish: PanelContainer
var finish_message: Label
var finish_back: Button
var _resume: Button
var _stamp: Label
var _scrim: ColorRect
var _base: Control
var _status: Label
var _partner: Label
var _flashlight_label: Label
var _flashlight: Glyph
var _crosshair: Label
var _meters_panel: PanelContainer
var _pips: Array[ColorRect] = []
var _action_panel: PanelContainer
var _vitals: Array[Label] = []
var _bars: Array[ProgressBar] = []
var _slots: Array[PanelContainer] = []
var _icons: Array[Glyph] = []
var _counts: Array[Label] = []
var _tabs: TabContainer
var _pages: Array[Label] = []
var _clue_badge: Label
var _vignette: Vignette
var _revive: Ring
var _bearing: Glyph
var _clue_until := 0
var _selected := -1
var _critical := [false, false]


func build(case_title: String, case_location: String) -> void:
	layer = 2
	layout = Control.new()
	layout.theme = UI.shared()
	layout.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.resized.connect(_arrange)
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
	_scrim = ColorRect.new()
	_scrim.color = Color("#0B141DE0")
	layout.add_child(_scrim)
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.hide()
	_build_pause()
	_build_finish(case_title)
	_build_journal(case_title, case_location)
	_arrange()


func _build_hud() -> void:
	var left := UI.stack(_base, 8)
	left.position = Vector2(24, 22)
	var panel := _hud_panel(left)
	var vitals := UI.stack(panel, 5)
	UI.label(vitals, "RÁDIO DE CAMPO  /  DUPLA", 12, UI.LIGHT_AMBER)
	for label in ["PV", "Parceiro"]:
		_vitals.append(UI.label(vitals, label, 14))
		var bar := ProgressBar.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(186, 5)
		if label == "Parceiro":
			bar.add_theme_stylebox_override("fill", UI.track(UI.MUTED, 5))
		vitals.add_child(bar)
		_bars.append(bar)
	_meters_panel = _hud_panel(left)
	var reader := UI.stack(_meters_panel, 4)
	UI.label(reader, "LEITOR   /   EMF + TEMPERATURA", 11, UI.LIGHT_AMBER)
	meters = UI.label(reader, "", 13)
	var pips := HBoxContainer.new()
	pips.add_theme_constant_override("separation", 3)
	reader.add_child(pips)
	for i in range(5):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(14, 3)
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips.add_child(pip)
		_pips.append(pip)
	_crosshair = UI.label(_base, "+", 17, Color("#D8D2C5B0"))
	_crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_crosshair.offset_left = -10
	_crosshair.offset_right = 10
	_crosshair.offset_top = -12
	_crosshair.offset_bottom = 12
	var bottom := UI.stack(_base, 7)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.offset_left = -270
	bottom.offset_right = 270
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_bottom = -18
	var center := CenterContainer.new()
	bottom.add_child(center)
	_status = UI.label(center, "DERRUBADO — AGUARDE O PARCEIRO", 18, Color("#D2E7F6"))
	_status.add_theme_color_override("font_shadow_color", UI.SLATE)
	_status.add_theme_constant_override("shadow_offset_y", 2)
	var marker := HBoxContainer.new()
	marker.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_child(marker)
	_bearing = Glyph.new()
	_bearing.kind = 6
	marker.add_child(_bearing)
	_partner = UI.label(marker, "", 14, UI.LIGHT_AMBER)
	_partner.add_theme_color_override("font_shadow_color", UI.SLATE)
	_partner.add_theme_constant_override("shadow_offset_y", 2)
	var revive_center := CenterContainer.new()
	bottom.add_child(revive_center)
	_revive = Ring.new()
	revive_center.add_child(_revive)
	var prompt_center := CenterContainer.new()
	bottom.add_child(prompt_center)
	_action_panel = _hud_panel(prompt_center)
	action = UI.label(_action_panel, "", 15)
	action.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var dock := _hud_panel(bottom)
	var tray := UI.stack(dock, 5)
	var header := HBoxContainer.new()
	tray.add_child(header)
	equipment = UI.label(header, "", 13, UI.LIGHT_AMBER)
	equipment.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flashlight = Glyph.new()
	_flashlight.kind = 5
	_flashlight.custom_minimum_size = Vector2(24, 20)
	header.add_child(_flashlight)
	_flashlight_label = UI.label(header, "", 12, UI.MUTED)
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 6)
	tray.add_child(slots)
	for i in range(SLOT_NAMES.size()):
		var slot := PanelContainer.new()
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slots.add_child(slot)
		_slots.append(slot)
		var slot_ui := UI.stack(slot, 2)
		var number := UI.label(slot_ui, "%02d" % (i + 1), 10, UI.MUTED)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var icon := Glyph.new()
		icon.kind = i
		slot_ui.add_child(icon)
		_icons.append(icon)
		var count := UI.label(slot_ui, SLOT_NAMES[i], 12)
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_counts.append(count)
	var keys := UI.label(tray, "[Tab / J] Diário   ·   [F] Lanterna   ·   [Esc] Menu", 12, UI.MUTED)
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _build_journal(case_title: String, case_location: String) -> void:
	journal_panel = PanelContainer.new()
	journal_panel.theme_type_variation = &"Paper"
	layout.add_child(journal_panel)
	var body := UI.stack(journal_panel, 10)
	UI.label(body, "ARQUIVO FEDERAL  /  CADERNO COMPARTILHADO", 12, Color("#64563D"))
	UI.label(body, "Diário de Campo", 28, UI.INK, true)
	var case_label := UI.label(body, "%s • %s" % [case_title, case_location], 15, UI.INK, true)
	case_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_theme_stylebox_override("panel", UI.box(Color("#E4DFD4"), Color("#A99D85"), 9, 9))
	_tabs.add_theme_stylebox_override("tab_selected", UI.box(UI.INK, UI.INK, 13, 7))
	_tabs.add_theme_stylebox_override("tab_unselected", UI.box(Color("#C7BFB0"), Color("#A99D85"), 13, 7))
	_tabs.add_theme_stylebox_override("tab_hovered", UI.box(Color("#B8AD9B"), Color("#A99D85"), 13, 7))
	_tabs.add_theme_color_override("font_unselected_color", UI.INK)
	_tabs.add_theme_color_override("font_hovered_color", UI.INK)
	body.add_child(_tabs)
	for tab: String in JOURNAL_TABS:
		var scroll := ScrollContainer.new()
		scroll.name = tab
		scroll.follow_focus = true
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_tabs.add_child(scroll)
		var page := UI.label(scroll, "", 16, UI.INK, true)
		page.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_theme_constant_override("line_spacing", 5)
		_pages.append(page)
	var footer := HBoxContainer.new()
	body.add_child(footer)
	var shortcut := UI.label(footer, "[Tab / J] Fechar dossiê", 13, UI.INK)
	shortcut.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clue_badge = UI.label(footer, "●  Nova pista", 13, Color("#735118"))
	_clue_badge.hide()
	journal = Label.new()
	journal.hide()
	journal_panel.add_child(journal)
	journal_panel.hide()


func _build_pause() -> void:
	pause_menu = _overlay_card()
	var body := UI.stack(pause_menu, 10)
	UI.label(body, "AJUSTES DE CAMPO   /   ÁUDIO", 13, UI.LIGHT_AMBER)
	UI.label(body, "Menu da investigação", 28, UI.PAPER, true)
	var notice := UI.label(body, "Sessão cooperativa ativa — a partida não pausa.", 15, UI.LIGHT_AMBER)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(HSeparator.new())
	volume_rows = UI.stack(body, 4)
	var focus_chain: Array[Control] = []
	for bus: StringName in Audio.BUSES:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		volume_rows.add_child(row)
		var label := UI.label(row, BUS_LABELS[bus], 15)
		label.custom_minimum_size.x = 110
		var slider := HSlider.new()
		slider.focus_mode = Control.FOCUS_ALL
		slider.max_value = 1.0
		slider.step = 0.01
		slider.value = Audio.get_bus_linear(bus)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.custom_minimum_size = Vector2(180, 24)
		slider.tooltip_text = label.text
		row.add_child(slider)
		var percent := UI.label(row, _percent(slider.value), 14, UI.LIGHT_AMBER)
		percent.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		percent.custom_minimum_size.x = 42
		slider.value_changed.connect(func(level: float) -> void:
			percent.text = _percent(level)
			volume_changed.emit(level, bus))
		focus_chain.append(slider)
	UI.label(body, "↑ / ↓ Selecionar   ·   ← / → Ajustar   ·   Esc Retomar", 12, UI.MUTED)
	_resume = UI.button(body, "Retomar investigação", func() -> void: resume_requested.emit(), &"PrimaryButton")
	var leave := UI.button(body, "Voltar ao lobby", func() -> void: leave_requested.emit())
	focus_chain.append(_resume)
	focus_chain.append(leave)
	for i in range(focus_chain.size()):
		var current := focus_chain[i]
		current.focus_neighbor_top = current.get_path_to(focus_chain[posmod(i - 1, focus_chain.size())])
		current.focus_neighbor_bottom = current.get_path_to(focus_chain[(i + 1) % focus_chain.size()])


func _build_finish(case_title: String) -> void:
	finish = _overlay_card()
	var body := UI.stack(finish, 12)
	UI.label(body, "ARQUIVO FEDERAL   /   RELATÓRIO FINAL", 13, UI.LIGHT_AMBER)
	var heading := UI.label(body, "Relatório de Encerramento de Caso", 25, UI.PAPER, true)
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UI.label(body, case_title, 16, UI.MUTED)
	body.add_child(HSeparator.new())
	_stamp = UI.label(body, "", 17, UI.LIGHT_AMBER, true)
	finish_message = UI.label(body, "", 17)
	finish_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	finish_back = UI.button(body, "Voltar ao lobby", func() -> void: leave_requested.emit(), &"PrimaryButton")
	UI.label(body, "[Tab / J] Consultar diário de campo", 12, UI.MUTED)


func set_journal_open(open: bool) -> void:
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
	pause_menu.visible = open
	_scrim.visible = open or finish.visible
	_arrange()
	if open:
		_resume.grab_focus()
	elif journal_panel.visible:
		_tabs.get_tab_bar().grab_focus()


func show_result(won: bool, message: String) -> void:
	set_pause_open(false)
	_base.hide()
	_vignette.hide()
	_stamp.text = "CASO ENCERRADO" if won else "BAIXA EM CAMPO"
	_stamp.add_theme_color_override("font_color", UI.LIGHT_AMBER if won else Color("#F1A8A8"))
	finish_back.theme_type_variation = &"PrimaryButton" if won else &"DangerButton"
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


func update_equipment(slot: int, item_name: String, stock: Array, light_on: bool, hp: int, partner_hp: int) -> void:
	_vitals[0].text = "PV   %d / 100" % hp
	_vitals[1].text = "Parceiro   %d / 100" % partner_hp
	for i in range(_bars.size()):
		var amount := hp if i == 0 else partner_hp
		_bars[i].value = amount
		var critical := amount <= 35
		if _critical[i] != critical:
			_critical[i] = critical
			_bars[i].add_theme_stylebox_override("fill", UI.track(UI.CRIMSON if critical else (UI.AMBER if i == 0 else UI.MUTED), 5))
	equipment.text = "EQUIPAMENTO   /   %s" % item_name
	_flashlight.tint = UI.LIGHT_AMBER if light_on else UI.MUTED
	_flashlight.queue_redraw()
	_flashlight_label.text = "[F] Ligada" if light_on else "[F] Desligada"
	_counts[1].text = "Cartuchos %d" % stock[0]
	_counts[3].text = "Sal %d" % stock[1]
	_counts[4].text = "Gasolina %d" % stock[2]
	if _selected != slot:
		_selected = slot
		for i in range(_slots.size()):
			var active := i == slot - 1
			_slots[i].add_theme_stylebox_override("panel", UI.box(UI.RAISED if active else UI.SLATE, UI.AMBER if active else UI.BORDER, 6, 5))
			_icons[i].tint = UI.LIGHT_AMBER if active else UI.MUTED
			_icons[i].queue_redraw()
	_meters_panel.visible = slot == 1


func update_signal(strength: int) -> void:
	for i in range(_pips.size()):
		_pips[i].color = UI.AMBER if i < strength else UI.BORDER


func update_field(downed: bool, partner_distance: float, angle: float, revive_progress: float, prompt: String, notice: String) -> void:
	if finish.visible:
		return
	_vignette.visible = downed
	_status.visible = downed
	_crosshair.visible = not downed and not journal_panel.visible and not pause_menu.visible
	_bearing.get_parent().visible = partner_distance >= 0.0
	_bearing.angle = angle
	_bearing.queue_redraw()
	_partner.text = "PARCEIRO DERRUBADO   /   %.1f m" % partner_distance
	_revive.get_parent().visible = revive_progress >= 0.0
	_revive.progress = revive_progress
	_revive.queue_redraw()
	action.text = notice + ("\n" if not notice.is_empty() and not prompt.is_empty() else "") + prompt
	_action_panel.get_parent().visible = not action.text.is_empty()


func _arrange() -> void:
	if journal_panel == null:
		return
	var width := layout.size.x
	var height := layout.size.y
	var both := journal_panel.visible and (finish.visible or pause_menu.visible)
	var paper_width := minf(465.0, width * 0.43) if both else minf(465.0, width - 48.0)
	var center_x := (width - paper_width - 24.0) * 0.5 if both else width * 0.5
	journal_panel.position = Vector2(width - paper_width - 24, 22)
	journal_panel.size = Vector2(paper_width, clampf(height - 154.0, 300, 490))
	for card: PanelContainer in [pause_menu, finish]:
		var card_width := minf(500.0, center_x * 2.0 - 36.0)
		card.size = Vector2(card_width, 0)
		card.position = Vector2(center_x - card_width * 0.5, (height - card.size.y) * 0.5)


func _hud_panel(parent: Control) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var surface := UI.box(Color("#101A24DD"), Color("#43566BBA"), 10, 8)
	surface.shadow_color = Color(0, 0, 0, 0.4)
	surface.shadow_size = 4
	panel.add_theme_stylebox_override("panel", surface)
	parent.add_child(panel)
	return panel


func _overlay_card() -> PanelContainer:
	var panel := PanelContainer.new()
	var surface := UI.box(Color("#131D28FC"), UI.BORDER, 23, 19)
	surface.border_width_top = 3
	surface.shadow_color = Color(0, 0, 0, 0.55)
	surface.shadow_size = 14
	panel.add_theme_stylebox_override("panel", surface)
	layout.add_child(panel)
	panel.minimum_size_changed.connect(_arrange, CONNECT_DEFERRED)
	panel.hide()
	return panel


func _percent(level: float) -> String:
	return "%d%%" % roundi(level * 100.0)


class Glyph extends Control:
	var kind := 0
	var tint := Color("#C89B54")
	var angle := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(38, 26)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_set_transform(size * 0.5, angle if kind == 6 else 0.0)
		match kind:
			0:
				draw_rect(Rect2(-6, -10, 12, 20), tint, false, 1.5)
				draw_line(Vector2(-4, -3), Vector2(4, -3), tint, 1.5, true)
				for x in [-3, 0, 3]:
					draw_circle(Vector2(x, 2), 0.9, tint, true, -1.0, true)
			1:
				_path([Vector2(-15, 7), Vector2(-14, 1), Vector2(-5, -3), Vector2(14, -7), Vector2(15, -4), Vector2(-2, 1), Vector2(-9, 7), Vector2(-15, 7)])
			2:
				_path([Vector2(-12, 8), Vector2(10, -8), Vector2(13, -5)])
				draw_line(Vector2(-9, 9), Vector2(10, -5), tint, 1.5, true)
			3:
				_path([Vector2(-7, -5), Vector2(-4, -9), Vector2(4, -9), Vector2(7, -5), Vector2(8, 9), Vector2(-8, 9), Vector2(-7, -5), Vector2(7, -5)])
				for x in [-3, 0, 3]:
					draw_circle(Vector2(x, 1), 1.0, tint, true, -1.0, true)
			4:
				_path([Vector2(-8, -6), Vector2(-3, -6), Vector2(-3, -9), Vector2(4, -9), Vector2(8, -4), Vector2(8, 9), Vector2(-8, 9), Vector2(-8, -6)])
				_path([Vector2(-3, -2), Vector2(3, 5), Vector2(3, -2), Vector2(-3, 5)])
			5:
				_path([Vector2(-8, -2), Vector2(0, -2), Vector2(4, -5), Vector2(7, -5), Vector2(7, 5), Vector2(4, 5), Vector2(0, 2), Vector2(-8, 2), Vector2(-8, -2)])
			6:
				draw_colored_polygon(PackedVector2Array([Vector2(0, -9), Vector2(7, 7), Vector2(0, 3), Vector2(-7, 7)]), tint)

	func _path(points: PackedVector2Array) -> void:
		draw_polyline(points, tint, 1.6, true)


class Ring extends Control:
	var progress := 0.0

	func _init() -> void:
		custom_minimum_size = Vector2(50, 50)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_circle(size * 0.5, 23, Color("#0D131ADE"), true, -1, true)
		draw_arc(size * 0.5, 20, 0, TAU, 48, Color("#526371"), 3, true)
		if progress > 0.0:
			draw_arc(size * 0.5, 20, -PI * 0.5, TAU * progress - PI * 0.5, 48, Color("#E0B978"), 3, true)
		draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.5 - 5, size.y * 0.5 + 5), "E", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#D8D2C5"))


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
