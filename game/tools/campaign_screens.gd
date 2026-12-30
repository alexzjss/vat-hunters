## Esboço das telas da campanha: pastas, bilhete no mapa e menu com cinco setas.
## Uso (precisa de vídeo): godot4 --path game --script res://tools/campaign_screens.gd -- <saída> <alkor.json>
extends SceneTree

const Folders := preload("res://scripts/campaign/campaign_folders.gd")
const CallBook := preload("res://scripts/campaign/call_book.gd")
const Signs := preload("res://scripts/ui/menu_signs3d.gd")
const Scenery := preload("res://scripts/ui/menu_scenery.gd")
const Backdrop := preload("res://scripts/ui/menu_backdrop.gd")
const Menu := preload("res://scripts/ui/main_menu.gd")
const Cases := preload("res://scripts/cases/case_catalog.gd")
const UI := preload("res://scripts/ui_theme.gd")
const Style := preload("res://scripts/ui/car_style.gd")
const Dossier := preload("res://scripts/ui/dossier.gd")

const OPTIONS := ["Continuar", "Campanha", "Multijogador", "Opções", "Sair do jogo"]

var _out := ""


func _initialize() -> void:
	_out = OS.get_cmdline_user_args()[0]
	root.size = Vector2i(1280, 720)
	_run.call_deferred()


func _run() -> void:
	# Só desenha os quadros das capturas (ver _save).
	RenderingServer.render_loop_enabled = false
	var folders := Folders.new()
	root.add_child(folders)
	folders.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	folders.build()
	var list: Array[Dictionary] = [
		{"hunter": 0, "solved": ["Fazenda Vale Frio", "Barro Preto"], "lost": ["Porto Amaro"], "where": "Mina do Corvo, 2ª noite", "saved": "30/12, 21:40"},
		{"hunter": 1, "solved": [], "lost": [], "where": "Na estrada", "saved": "28/12, 19:05"}, {}]
	folders.open(list)
	await _save("pastas")
	folders.choose_hunter(2)
	await _save("pastas_nova")
	folders.open(list, true)
	await _save("pastas_convidado")
	folders.free()
	var map := PaperMap.new()
	map.data = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[1]))
	root.add_child(map)
	map.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_note(map)
	await _save("mapa_bilhete")
	map.free()
	var menu := Menu.new()
	root.add_child(menu)
	menu.build(Cases.CASES, "")
	await create_timer(1.0).timeout
	var old: Node3D = menu._backdrop.signs
	var signs := Signs.new()
	old.get_parent().add_child(signs)
	signs.build(OPTIONS, Vector3(10.6, 0.0, -0.55), Vector3(5.4, 0.34, -3.6), Backdrop.EYE, Scenery.height)
	# Uma seta a mais: o poste encolhe para não cobrir o nome no outdoor nem sumir no capim.
	(signs.get_child(1) as Node3D).scale = Vector3.ONE * 0.8
	(signs.get_child(1) as Node3D).position.y = 0.2
	menu._backdrop.signs = signs
	old.free()
	menu._title.hide()
	signs.light(0)
	await create_timer(1.0).timeout
	await _save("menu_cinco_setas")
	quit(0)


func _note(map: Control) -> void:
	var slip := Dossier.sheet(map, Color(1.0, 0.98, 0.9), 22, 20)
	slip.position = Vector2(985, 70)
	slip.rotation = 0.035
	slip.custom_minimum_size = Vector2(255, 0)
	var body := Dossier.body(slip, 8)
	for line: String in CallBook.note("case_01_peao_sem_nome", 2):
		var label := UI.label(body, line, 22, UI.STAMP_BLUE)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var clip := Dossier.Clip.new()
	slip.add_child(clip)
	clip.top_level = true
	clip.position = Vector2(1110, 44)


func _save(title: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in range(5):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(title + ".png"))
	RenderingServer.render_loop_enabled = false
	print("captura ", title)


## Só para o esboço: o mapa de papel de verdade é da B1 (car/paper_map.gd).
class PaperMap extends Control:
	var data: Dictionary
	## Guardado aqui: a textura precisa viver enquanto o mapa estiver na tela.
	var paper: Texture2D = Style.texture("paper")

	func _at(p: Array) -> Vector2:
		return Vector2(size.x * 0.5 - 70.0 + float(p[0]) * 0.29, size.y * 0.5 + 6.0 + float(p[1]) * 0.165)

	func _draw() -> void:
		draw_texture_rect(paper, Rect2(Vector2.ZERO, size), false)
		for i in range(1, 6):
			draw_line(Vector2(size.x * i / 6.0, 0), Vector2(size.x * i / 6.0, size.y), Color("#B39E74", 0.6), 1.0)
		var node := {}
		for place: Dictionary in data.places:
			node[place.id] = place.node
		for key: String in data.nodes:
			node[key] = data.nodes[key]
		draw_polyline(_curve(data.river), Color("#5E7F8A"), 5.0, true)
		for road: Dictionary in data.roads:
			var line := _curve([node[road.from]] + road.via + [node[road.to]])
			var paved: bool = road.surface == "asphalt"
			draw_polyline(line, Color("#8C4A32") if paved else Color("#7A6A4B"), 4.0 if paved else 2.5, true)
		var font := UI.title_font()
		for place: Dictionary in data.places:
			var at := _at(place.node)
			draw_circle(at, 5.0, UI.INK)
			draw_string(font, at + Vector2(10, -8), place.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, UI.INK)
		draw_string(font, Vector2(40, 62), "VALE DE ALKOR", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, UI.INK)
		# O X do caso perdido, a lápis de cera.
		var lost := _at(node.case_04_porto_amaro)
		for way: float in [-1.0, 1.0]:
			draw_line(lost + Vector2(-20, -20 * way), lost + Vector2(20, 20 * way), UI.STAMP_RED, 6.0, true)

	func _curve(points: Array) -> PackedVector2Array:
		var curve := Curve2D.new()
		for i in range(points.size()):
			var before := _at(points[maxi(i - 1, 0)])
			var after := _at(points[mini(i + 1, points.size() - 1)])
			var pull := (after - before) / 6.0
			curve.add_point(_at(points[i]), -pull, pull)
		return curve.tessellate()
