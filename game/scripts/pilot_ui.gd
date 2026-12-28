extends CanvasLayer

const UI := preload("res://scripts/ui_theme.gd")
const Audio := preload("res://scripts/case_audio.gd")
const ItemPreview := preload("res://scripts/ui_item_preview.gd")
const DamageShader := preload("res://shaders/hud_damage.gdshader")
const PaperShader := preload("res://shaders/journal_paper.gdshader")
const INK := Color("#231C14")
const JOURNAL_TABS := ["Pistas", "Dedução", "Ritual"]
const BUS_LABELS := {
	&"Master": "Geral", &"Music": "Música", &"Ambience": "Ambiente", &"SFX": "Efeitos",
	&"Ghost": "Fantasma", &"Voice": "Voz", &"UI": "Interface",
}

signal resume_requested
signal leave_requested
signal volume_changed(level: float, bus: StringName)

var layout: Control
var action: Label
var journal: Label
var journal_panel: PanelContainer
var pause_menu: PanelContainer
var volume_rows: VBoxContainer
var finish: PanelContainer
var finish_message: Label
var finish_back: Button
var bag_row: HBoxContainer
var bag_keys: Array[int] = []
var intro_panel: PanelContainer
var _bag_selected := 0
var _resume: Button
var _stamp: Label
var _scrim: ColorRect
var _base: Control
var _status: Label
var _partner: Label
var _crosshair: Label
var _action_panel: PanelContainer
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


func build(case_title: String, case_location: String, slots := 6) -> void:
	equipment_slots = slots
	layer = 2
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
	_scrim = ColorRect.new()
	_scrim.color = Color("#0B141DE0")
	layout.add_child(_scrim)
	_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_scrim.hide()
	_build_pause()
	_build_finish(case_title)
	_build_journal(case_title, case_location)
	_build_intro()
	_arrange()


func _build_hud() -> void:
	_crosshair = UI.label(_base, "+", 17, Color("#D8D2C5B0"))
	_crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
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
	_ammo.offset_top = -52
	_ammo.offset_bottom = -26
	_ammo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ammo.hide()
	var bottom := UI.stack(_base, 7)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.offset_left = -290
	bottom.offset_right = 290
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_bottom = -18
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(center)
	_status = UI.label(center, "DERRUBADO — AGUARDE O PARCEIRO", 18, Color("#D2E7F6"))
	_status.add_theme_color_override("font_shadow_color", UI.SLATE)
	_status.add_theme_constant_override("shadow_offset_y", 2)
	var marker := HBoxContainer.new()
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_child(marker)
	_bearing = Bearing.new()
	marker.add_child(_bearing)
	_partner = UI.label(marker, "", 14, UI.LIGHT_AMBER)
	_partner.add_theme_color_override("font_shadow_color", UI.SLATE)
	_partner.add_theme_constant_override("shadow_offset_y", 2)
	var revive_center := CenterContainer.new()
	revive_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(revive_center)
	_revive = Ring.new()
	revive_center.add_child(_revive)
	var prompt_center := CenterContainer.new()
	prompt_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.add_child(prompt_center)
	_action_panel = _hud_panel(prompt_center)
	action = UI.label(_action_panel, "", 15)
	action.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
func _build_journal(case_title: String, case_location: String) -> void:
	journal_panel = PanelContainer.new()
	journal_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	layout.add_child(journal_panel)
	var sheet := ColorRect.new()
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var paper := ShaderMaterial.new()
	paper.shader = PaperShader
	sheet.material = paper
	journal_panel.add_child(sheet)
	var inset := MarginContainer.new()
	inset.add_theme_constant_override("margin_left", 23)
	inset.add_theme_constant_override("margin_right", 21)
	inset.add_theme_constant_override("margin_top", 17)
	inset.add_theme_constant_override("margin_bottom", 17)
	journal_panel.add_child(inset)
	var body := UI.stack(inset, 10)
	UI.label(body, "ARQUIVO FEDERAL  /  CADERNO COMPARTILHADO", 12, Color("#64563D"))
	_ink_label(body, "Diário de Campo", 28)
	var case_label := _ink_label(body, "%s • %s" % [case_title, case_location], 15)
	case_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tabs = TabContainer.new()
	_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tabs.add_theme_stylebox_override("panel", UI.box(Color("#F5E5BE19"), Color("#5B422B5A"), 9, 9))
	_tabs.add_theme_stylebox_override("tab_selected", UI.box(Color("#4E3829DD"), Color("#3C2C21"), 13, 7))
	_tabs.add_theme_stylebox_override("tab_unselected", UI.box(Color("#78543526"), Color("#6E4E385A"), 13, 7))
	_tabs.add_theme_stylebox_override("tab_hovered", UI.box(Color("#78543543"), Color("#6E4E3870"), 13, 7))
	_tabs.add_theme_color_override("font_unselected_color", INK)
	_tabs.add_theme_color_override("font_hovered_color", INK)
	body.add_child(_tabs)
	for tab: String in JOURNAL_TABS:
		var scroll := ScrollContainer.new()
		scroll.name = tab
		scroll.follow_focus = true
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_tabs.add_child(scroll)
		var page := _ink_label(scroll, "", 16)
		page.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_theme_constant_override("line_spacing", 5)
		_pages.append(page)
	var footer := HBoxContainer.new()
	body.add_child(footer)
	var shortcut := _ink_label(footer, "[Tab / J] Fechar dossiê", 13)
	shortcut.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clue_badge = UI.label(footer, "●  Nova pista", 13, Color("#735118"))
	_clue_badge.hide()
	journal = Label.new()
	journal.hide()
	journal_panel.add_child(journal)
	journal_panel.hide()


const ITEM_NAMES := ["Leitor EMF", "Espingarda de sal", "Barra de ferro", "Sal ritual", "Gasolina e isqueiro", "Lanterna"]
## Caso com coleta na maleta: os itens carregados aparecem no canto, nas teclas 1–3.
func enable_bag() -> void:
	bag_row = HBoxContainer.new()
	bag_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bag_row.add_theme_constant_override("separation", 8)
	bag_row.alignment = BoxContainer.ALIGNMENT_END
	layout.add_child(bag_row)
	layout.move_child(bag_row, _damage.get_index() + 1)
	bag_row.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	bag_row.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	bag_row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bag_row.position = layout.size - Vector2(20, 20)
	_guide.text = _guide.text.replace("1–6 equipar · F lanterna", "clique pega/devolve na maleta · E reabastece\n1–3 equipar · F lanterna") \
		.replace("4/5+E ou clique salgam e queimam os ossos", "Sal e gasolina na mão + E ou clique fazem o ritual")


func update_bag(slots: Array, selected: int) -> void:
	if bag_row == null:
		return
	bag_row.visible = not (finish.visible or pause_menu.visible or journal_panel.visible or intro_panel.visible)
	if slots == bag_keys and selected == _bag_selected:
		return
	bag_keys.assign(slots)
	_bag_selected = selected
	for card in bag_row.get_children():
		bag_row.remove_child(card)
		card.queue_free()
	for i in range(bag_keys.size()):
		var slot := bag_keys[i]
		var card := _hud_panel(bag_row)
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if slot == selected:
			card.add_theme_stylebox_override("panel", UI.box(Color("#1B2733F2"), UI.AMBER, 10, 8))
		var body := UI.stack(card, 2)
		UI.label(body, str(i + 1), 17, UI.LIGHT_AMBER, true)
		var preview := ItemPreview.new()
		preview.custom_minimum_size = Vector2(104, 62)
		preview.build(slot - 1)
		body.add_child(preview)
		var caption := UI.label(body, ITEM_NAMES[slot - 1], 12, UI.PAPER if slot == selected else UI.MUTED)
		caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bag_row.reset_size()
	bag_row.position = layout.size - bag_row.size - Vector2(20, 20)


func _build_intro() -> void:
	intro_panel = PanelContainer.new()
	intro_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var surface := UI.box(Color("#070C12F5"), Color("#070C12F5"), 0, 0)
	intro_panel.add_theme_stylebox_override("panel", surface)
	layout.add_child(intro_panel)
	intro_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	intro_panel.add_child(center)
	var card := VBoxContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_theme_constant_override("separation", 9)
	center.add_child(card)
	var title := UI.label(card, "", 34, UI.PAPER, true)
	title.name = "IntroTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var where := UI.label(card, "", 17, UI.LIGHT_AMBER)
	where.name = "IntroWhere"
	where.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var flavor := UI.label(card, "O Maverick apaga o motor na estrada de lama. O rádio continua ligado, mastigando estática.
Faróis acesos, geada no capô. O casarão espera na névoa.", 15, UI.MUTED)
	flavor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	flavor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var skip := UI.label(card, "Pressione qualquer tecla para sair do carro", 13, UI.MUTED)
	skip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro_panel.hide()


func set_field_guide(text: String) -> void:
	_guide.text = text


func show_intro(case_title: String, case_location: String) -> void:
	(intro_panel.find_child("IntroTitle", true, false) as Label).text = case_title
	(intro_panel.find_child("IntroWhere", true, false) as Label).text = case_location + "   ·   23h47"
	intro_panel.show()


func hide_intro() -> void:
	intro_panel.hide()


func _ink_label(parent: Control, value: String, size_px: int) -> Label:
	var ink := UI.label(parent, value, size_px, INK, true)
	ink.add_theme_color_override("font_shadow_color", Color("#61463156"))
	ink.add_theme_constant_override("shadow_offset_x", 1)
	ink.add_theme_constant_override("shadow_offset_y", 1)
	return ink


func _build_pause() -> void:
	pause_menu = _overlay_card()
	var body := UI.stack(pause_menu, 10)
	UI.label(body, "AJUSTES DE CAMPO   /   ÁUDIO", 13, UI.LIGHT_AMBER)
	UI.label(body, "Menu da investigação", 28, UI.PAPER, true)
	var notice := UI.label(body, "Sessão cooperativa ativa — a partida não pausa.", 15, UI.LIGHT_AMBER)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(HSeparator.new())
	UI.label(body, "GUIA RÁPIDO DE CAMPO", 13, UI.LIGHT_AMBER)
	_guide = UI.label(body, "WASD mover · Shift correr · mouse olhar\n1–6 equipar · F lanterna · clique usa/ataca com o item · R recarrega\nE investigar/usar · segurar E reanimar\n4/5+E ou clique salgam e queimam os ossos\nTab/J dossiê de campo · Esc abrir ou fechar este menu", 14, UI.PAPER)
	_guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_guide.add_theme_constant_override("line_spacing", 4)
	body.add_child(HSeparator.new())
	UI.label(body, "ÁUDIO", 13, UI.LIGHT_AMBER)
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
	_damage.hide()
	_stamp.text = "CASO ENCERRADO" if won else "BAIXA EM CAMPO"
	_stamp.add_theme_color_override("font_color", UI.LIGHT_AMBER if won else Color("#F1A8A8"))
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
	_ammo.visible = holding_shotgun and (empty or now < _ammo_until)
	if empty:
		_ammo.text = "ARMA VAZIA — [R] recarregar" if pocket > 0 else "SEM CARTUCHOS"
	else:
		_ammo.text = "Cartuchos %d  ·  bolso %d" % [loaded, pocket]
	var hit := now < _hit_until
	_crosshair.text = "✕" if hit else "+"
	_crosshair.modulate = Color("#ffcf7a") if hit else Color.WHITE


func hit_marker() -> void:
	_hit_until = Time.get_ticks_msec() + 450


func update_equipment(_slot: int) -> void:
	pass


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
