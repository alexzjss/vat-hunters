extends RefCounted

## Peças físicas do dossiê: folhas, carimbos e clipes.

const UI := preload("res://scripts/ui_theme.gd")
const PaperShader := preload("res://shaders/journal_paper.gdshader")

const SHEET_TINT := Color(1.0, 1.0, 1.0)
const KRAFT_TINT := Color(0.79, 0.68, 0.52)


## Folha (ou pasta) com fibra de papel. Devolve o painel; o conteúdo vai em `body(panel)`.
static func sheet(parent: Node, tint := SHEET_TINT, pad_x := 24, pad_y := 18) -> PanelContainer:
	var panel := PanelContainer.new()
	var shadow := UI.box(Color(0, 0, 0, 0.35))
	shadow.shadow_color = Color(0, 0, 0, 0.55)
	shadow.shadow_size = 16
	shadow.shadow_offset = Vector2(5, 8)
	panel.add_theme_stylebox_override("panel", shadow)
	parent.add_child(panel)
	var paper := ColorRect.new()
	paper.name = "Paper"
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = PaperShader
	material.set_shader_parameter(&"tint", tint)
	paper.material = material
	panel.add_child(paper)
	var inset := MarginContainer.new()
	inset.name = "Inset"
	inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		inset.add_theme_constant_override("margin_" + side, pad_x)
	for side in ["top", "bottom"]:
		inset.add_theme_constant_override("margin_" + side, pad_y)
	panel.add_child(inset)
	return panel


static func body(panel: PanelContainer, spacing := 9) -> VBoxContainer:
	return UI.stack(panel.get_node("Inset"), spacing)


## Carimbo de borracha, levemente torto.
class Stamp extends Control:
	var text := "":
		set(value):
			text = value
			_resize()
	var ink := Color("#8F2D2D"):
		set(value):
			ink = value
			queue_redraw()
	var font_size := 17
	var tilt := -0.05

	func _init(value := "", color := Color("#8F2D2D"), size_px := 17) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		font_size = size_px
		ink = color
		text = value

	func _resize() -> void:
		var font := preload("res://scripts/ui_theme.gd").title_font()
		var extent := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		custom_minimum_size = Vector2(extent.x + 30, font_size + 22)
		queue_redraw()

	func _draw() -> void:
		if text.is_empty():
			return
		var font := preload("res://scripts/ui_theme.gd").title_font()
		var extent := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
		var frame := Vector2(extent.x + 22, font_size + 12)
		draw_set_transform(size * 0.5, tilt)
		var area := Rect2(-frame * 0.5, frame)
		draw_rect(area, Color(ink, 0.85), false, 2.5)
		draw_rect(area.grow(-4), Color(ink, 0.5), false, 1.0)
		var at := Vector2(-extent.x * 0.5, font_size * 0.36)
		draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 1, Color(ink, 0.7))
		draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ink)


## Clipe de metal preso ao topo de uma folha.
class Clip extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(22, 58)
		size = custom_minimum_size

	func _draw() -> void:
		var wire := Color("#8D949A")
		var shade := Color(0, 0, 0, 0.35)
		for pass_index in range(2):
			var color := shade if pass_index == 0 else wire
			var offset := Vector2(2, 2) if pass_index == 0 else Vector2.ZERO
			draw_arc(Vector2(11, 10) + offset, 8, PI, TAU, 16, color, 2.2, true)
			draw_line(Vector2(3, 10) + offset, Vector2(3, 46) + offset, color, 2.2, true)
			draw_line(Vector2(19, 10) + offset, Vector2(19, 50) + offset, color, 2.2, true)
			draw_arc(Vector2(12, 50) + offset, 7, 0, PI, 16, color, 2.2, true)
			draw_line(Vector2(5, 50) + offset, Vector2(5, 18) + offset, color, 2.2, true)
			draw_arc(Vector2(10, 18) + offset, 5, PI, TAU, 12, color, 2.2, true)
			draw_line(Vector2(15, 18) + offset, Vector2(15, 42) + offset, color, 2.2, true)
