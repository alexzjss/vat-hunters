## A cidade: rua principal, oficina, armazém, delegacia, consultório, casa
## paroquial, praça, capela, cemitério e casas fechadas.
extends "res://scripts/cases/remanso_mansion.gd"

## Centro (x, z), tamanho (x, z) e tom. A porta fica sempre virada para a rua.
const LOTS := {
	"oficina": [Vector2(-13.5, -72), Vector2(10, 10), Color("#8f948f")],
	"armazem": [Vector2(-13, -88), Vector2(9, 9), Color("#b6a283")],
	"delegacia": [Vector2(-13, -104), Vector2(9, 8), Color("#99a0a6")],
	"borracharia": [Vector2(13, -73), Vector2(9, 8), Color("#8c7f72")],
	"consultorio": [Vector2(13, -89), Vector2(9, 9), Color("#aeb5a8")],
	"paroquial": [Vector2(13, -106), Vector2(9, 9), Color("#bcb096")],
	"pensao": [Vector2(13, -142), Vector2(9, 11), Color("#a68b85")],
	"zefa": [Vector2(-13, -144), Vector2(8, 8), Color("#8fa0a0")],
	"fechada_1": [Vector2(-13, -158), Vector2(8, 8), Color("#99917f")],
	"fechada_2": [Vector2(13, -158), Vector2(8, 9), Color("#868c97")],
}
const CHAPEL := Rect2(-25, -130, 15, 11)
const CEMETERY := Rect2(-40, -134, 13, 20)
const SQUARE := Rect2(6, -132, 18, 16)


func _town() -> void:
	for key: String in LOTS:
		_shop(key)
	_garage()
	_store()
	_station()
	_tyre_shop()
	_clinic()
	_parish()
	_pension()
	_zefa_house()
	_chapel()
	_cemetery()
	_square()
	_street()


func lot_rect(key: String) -> Rect2:
	var center: Vector2 = LOTS[key][0]
	var size: Vector2 = LOTS[key][1]
	return Rect2(center - size * 0.5, size)


## Casca comum: piso, paredes com porta e janelas, forro, telhado e marquise.
func _shop(key: String) -> void:
	var rect := lot_rect(key)
	var tone: Color = LOTS[key][2]
	var west := rect.get_center().x < 0.0
	var front := rect.end.x if west else rect.position.x
	var back := rect.position.x if west else rect.end.x
	var closed := key.begins_with("fechada")
	_box(Vector3(rect.get_center().x, 0.02, rect.get_center().y), Vector3(rect.size.x, 0.04, rect.size.y), WOOD_MID, false, "wood_floor")
	var length := rect.size.y
	var openings: Array = [
		[length * 0.5, 1.6, 0.0, 2.45, "open" if closed else "door"],
		[1.5, 1.4, 0.9, 2.3, "boarded" if closed else "window"],
		[length - 1.5, 1.4, 0.9, 2.3, "boarded" if closed else "window"],
	]
	_wall(Vector2(front, rect.position.y), Vector2(front, rect.end.y), 0.0, 3.2, tone, "plaster", openings)
	_wall(Vector2(back, rect.position.y), Vector2(back, rect.end.y), 0.0, 3.2, tone, "plaster")
	for z: float in [rect.position.y, rect.end.y]:
		_wall(Vector2(rect.position.x, z), Vector2(rect.end.x, z), 0.0, 3.2, tone, "plaster",
			[[rect.size.x * 0.5, 1.3, 1.0, 2.2, "boarded" if closed else "window"]])
	_box(Vector3(rect.get_center().x, 3.26, rect.get_center().y), Vector3(rect.size.x, 0.12, rect.size.y), WOOD_DARK, true, "wood")
	_pitched_roof(rect, 3.3, 1.7, Color("#565a63") if rect.get_center().y < -100.0 else Color("#6a4f47"), tone, true)
	# Marquise e degrau.
	var out := 1.0 if west else -1.0
	var awning := _box(Vector3(front + out * 0.85, 2.85, rect.get_center().y), Vector3(1.7, 0.08, rect.size.y - 0.4), Color("#5a5e66"), false, "metal")
	awning.rotation.z = -out * 0.12
	for z: float in [rect.position.y + 0.5, rect.end.y - 0.5]:
		_box(Vector3(front + out * 1.6, 1.38, z), Vector3(0.11, 2.75, 0.11), WOOD_DARK, false, "wood")
	_box(Vector3(front + out * 0.95, 0.04, rect.get_center().y), Vector3(1.9, 0.07, rect.size.y), Color("#8a8580"), false, "stone")
	if closed:
		# Porta trancada com tábuas.
		for i in range(5):
			_box(Vector3(front, 0.35 + i * 0.48, rect.get_center().y), Vector3(0.14, 0.3, 1.65), WOOD_MID.darkened(0.06 * i), false, "wood")
		_wall_collision(Vector3(front, 1.2, rect.get_center().y), Vector3(0.25, 2.4, 1.6))
		return
	_interior_light(Vector3(back + out * 0.5, 2.5, rect.get_center().y + 1.5), 1.5, 8.0)


func _board(key: String, text: String, tint := PAPER) -> void:
	var rect := lot_rect(key)
	var west := rect.get_center().x < 0.0
	var x := rect.end.x + 0.2 if west else rect.position.x - 0.2
	_sign(Vector3(x, 3.45, rect.get_center().y), text, PI * 0.5 if west else -PI * 0.5, tint, 0.007, Vector2(text.length() * 0.3 + 0.6, 0.65))


## Oficina do Seu Amaro: bancada, pneus, ferramentas e um motor no cavalete.
func _garage() -> void:
	_board("oficina", "OFICINA DO AMARO", Color("#e8b45a"))
	_desk(Vector3(-17.8, 0.04, -72), Vector2(0.9, 3.4), 0.9)
	var steel := _flat(Color("#70757b"), 0.35, 0.85)
	for i in range(9):
		var tool_x := -18.36
		var z := -73.6 + i * 0.4
		_rod(Vector3(tool_x, 1.75, z), Vector3(tool_x, 1.4 - 0.05 * (i % 3), z + 0.04), 0.022, steel)
		_part(Vector3(tool_x, 1.78, z), Vector3(0.03, 0.09, 0.14), steel)
	_tyres(Vector3(-17.2, 0, -68.2), 4)
	_tyres(Vector3(-16.2, 0, -68.4), 3)
	var engine := Vector3(-13.0, 0, -74.4)
	for side: float in [-0.4, 0.4]:
		_box(engine + Vector3(side, 0.4, 0), Vector3(0.1, 0.8, 0.7), IRON, false, "metal")
	_box(engine + Vector3(0, 0.95, 0), Vector3(0.9, 0.42, 0.55), IRON, true, "metal")
	for i in range(4):
		_tube_part(engine + Vector3(-0.3 + i * 0.2, 1.24, 0), 0.07, 0.2, steel)
	for i in range(3):
		_tube_part(Vector3(-10.4 - i * 0.65, 0.45, -76.2), 0.29, 0.9, _flat(Color("#4f5a4a"), 0.6, 0.6))
	_wall_collision(Vector3(-11.1, 0.45, -76.2), Vector3(2.1, 0.9, 0.65))
	_shelves(Vector3(-13.0, 0.04, -67.35), 3.0, PI, 63)


func _tyres(at: Vector3, count: int) -> void:
	var rubber := _flat(Color("#121314"), 0.95)
	for i in range(count):
		var torus := TorusMesh.new()
		torus.inner_radius = 0.2
		torus.outer_radius = 0.42
		var tyre := _mesh(torus, at + Vector3.UP * (0.11 + i * 0.21), Color.WHITE)
		tyre.material_override = rubber
	_wall_collision(at + Vector3.UP * 0.5, Vector3(0.8, 1.0, 0.8))


## Armazém da Dona Cida: balcão, prateleiras, sacos de sal e o mural de fotos.
func _store() -> void:
	_board("armazem", "ARMAZÉM SANTA CIDA", Color("#d8d0b0"))
	_box(Vector3(-13.6, 0.55, -88), Vector3(0.7, 1.1, 4.4), WOOD_MID, true, "wood")
	_box(Vector3(-13.6, 1.12, -88), Vector3(0.85, 0.06, 4.6), WOOD_DARK, false, "wood")
	_part(Vector3(-13.6, 1.28, -89.4), Vector3(0.3, 0.26, 0.34), _flat(Color("#6a5630"), 0.3, 0.7))
	_tube_part(Vector3(-13.6, 1.19, -86.8), 0.2, 0.05, _flat(Color("#9aa0a4"), 0.3, 0.8))
	for i in range(3):
		_shelves(Vector3(-17.15, 0.04, -91 + i * 2.9), 2.6, PI * 0.5, 64 + i)
	var sack := _flat(Color("#6f6450"), 0.98)
	for i in range(5):
		var at := Vector3(-10.4 - (i % 2) * 0.6, 0.27, -91.6 + (i / 2) * 0.55)
		var bag := _ball_part(at, 0.3, sack)
		bag.scale = Vector3(1.0, 0.95, 0.85)
		bag.rotation.y = i * 0.3
		_tube_part(at + Vector3.UP * 0.3, 0.07, 0.12, sack, 8)
	_wall_collision(Vector3(-10.7, 0.3, -91.1), Vector3(1.2, 0.6, 1.5))
	_prop("wine_barrel_01", Vector3(-9.6, 0.04, -84.6), 0.95, 0.0, Vector3(0.7, 0.9, 0.7))
	_prop("wooden_crate_02", Vector3(-10.9, 0.04, -84.4), 0.65, 0.3, Vector3(0.75, 0.65, 0.75))
	for i in range(6):
		_picture(Vector3(-15.4 + i * 0.62, 1.75 + 0.18 * (i % 2), -92.36), 0.0, Vector2(0.44, 0.34), 0.05 * (i % 3 - 1))


## Delegacia: balcão, mesa, arquivos e uma cela.
func _station() -> void:
	_board("delegacia", "DELEGACIA", Color("#9fc0e0"))
	_desk(Vector3(-12.4, 0.04, -104.2), Vector2(0.9, 1.7))
	_chair(Vector3(-13.4, 0.04, -104.2), PI * 0.5)
	_part(Vector3(-12.4, 0.94, -103.8), Vector3(0.34, 0.14, 0.4), _flat(Color("#1b1d20"), 0.4, 0.5))
	_prop("wooden_lantern_01", Vector3(-12.4, 0.87, -104.8), 0.34)
	for i in range(4):
		var cabinet := Vector3(-17.0, 0.75, -101.0 - i * 0.62)
		_box(cabinet, Vector3(0.7, 1.5, 0.58), Color("#6f756c"), true, "metal")
		for drawer in range(3):
			_part(cabinet + Vector3(0.36, -0.45 + drawer * 0.46, 0), Vector3(0.02, 0.05, 0.2), _flat(IRON, 0.3, 0.9))
	var bars := _flat(IRON, 0.45, 0.8)
	var z := -108.0
	var x := -17.3
	while x <= -13.6:
		_rod(Vector3(x, 0, -105.9), Vector3(x, 2.6, -105.9), 0.025, bars)
		x += 0.2
	while z <= -105.9:
		_rod(Vector3(-13.6, 0, z), Vector3(-13.6, 2.6, z), 0.025, bars)
		z += 0.2
	_wall_collision(Vector3(-15.45, 1.3, -105.9), Vector3(3.8, 2.6, 0.08))
	_wall_collision(Vector3(-13.6, 1.3, -106.95), Vector3(0.08, 2.6, 2.1))
	_bed(Vector3(-16.6, 0.04, -107.0), Vector2(1.0, 1.7), Color("#77756b"))
	_part(Vector3(-13.0, 1.75, -100.14), Vector3(1.6, 1.0, 0.04), _flat(Color("#7a5a3a"), 0.95))
	for i in range(6):
		_part(Vector3(-13.6 + (i % 3) * 0.55, 1.95 - (i / 3) * 0.42, -100.18), Vector3(0.3, 0.36, 0.008), _flat(PAPER.darkened(0.1), 0.95))


func _tyre_shop() -> void:
	_board("borracharia", "BORRACHARIA", Color("#d0c080"))
	_tyres(Vector3(9.4, 0, -76.0), 5)
	_tyres(Vector3(10.3, 0, -76.2), 4)
	_tyres(Vector3(16.4, 0, -70.2), 3)
	_desk(Vector3(16.2, 0.04, -74.0), Vector2(0.8, 2.0), 0.9)
	_tube_part(Vector3(14.5, 0.55, -76.2), 0.33, 1.1, _flat(Color("#7a3228"), 0.5, 0.6))
	_wall_collision(Vector3(14.5, 0.55, -76.2), Vector3(0.7, 1.1, 0.7))


## Consultório do Dr. Sales: maca, armário de vidro, mesa e balança.
func _clinic() -> void:
	_board("consultorio", "DR. A. SALES", Color("#d6dccf"))
	_desk(Vector3(14.2, 0.04, -87.0), Vector2(0.9, 1.6))
	_chair(Vector3(15.2, 0.04, -87.0), -PI * 0.5)
	_chair(Vector3(13.0, 0.04, -87.4), PI * 0.5)
	var bed := Vector3(16.4, 0, -91.6)
	_box(bed + Vector3.UP * 0.62, Vector3(0.75, 0.14, 1.9), Color("#99958a"), true, "plaster")
	for z: float in [-0.8, 0.8]:
		_box(bed + Vector3(0, 0.3, z), Vector3(0.65, 0.6, 0.07), IRON, false, "metal")
	_shelves(Vector3(13.0, 0.04, -93.15), 2.4, 0.0, 67)
	_part(Vector3(17.36, 1.8, -87.0), Vector3(0.03, 0.55, 0.42), _flat(PAPER, 0.7))
	_tube_part(Vector3(10.0, 0.7, -92.6), 0.05, 1.4, _flat(IRON, 0.3, 0.9))
	_part(Vector3(10.0, 0.08, -92.6), Vector3(0.45, 0.1, 0.45), _flat(IRON, 0.4, 0.8))


## Casa paroquial do Padre Bento: estante de livros, mesa, cama e a gravação.
func _parish() -> void:
	_board("paroquial", "CASA PAROQUIAL")
	for i in range(2):
		_shelves(Vector3(17.15, 0.04, -108.5 + i * 2.8), 2.5, -PI * 0.5, 68 + i, true)
	_desk(Vector3(13.6, 0.04, -106.0), Vector2(0.9, 1.7))
	_chair(Vector3(12.5, 0.04, -106.0), PI * 0.5)
	_prop("wooden_lantern_01", Vector3(13.6, 0.87, -106.5), 0.36)
	_bed(Vector3(16.3, 0.04, -102.9), Vector2(1.0, 1.9), Color("#8a8478"))
	_cross(Vector3(13.0, 1.9, -110.34), 0.55)


func _pension() -> void:
	_board("pensao", "PENSÃO DA ODETE", Color("#e0909a"))
	_box(Vector3(12.0, 0.55, -142), Vector3(0.6, 1.1, 3.0), WOOD_DARK, true, "wood")
	for i in range(3):
		_bed(Vector3(16.2, 0.04, -145.8 + i * 3.6), Vector2(1.1, 1.9), Color.from_hsv(0.95 - i * 0.1, 0.2, 0.55))
	_wall(Vector2(14.0, -147.4), Vector2(14.0, -136.6), 0.0, 3.2, Color("#9c8f7c"), "plaster", [[2.0, 1.1, 0.0, 2.3, "door"], [5.4, 1.1, 0.0, 2.3, "door"], [8.8, 1.1, 0.0, 2.3, "door"]], 0.12)


func _zefa_house() -> void:
	_desk(Vector3(-14.5, 0.04, -144.0), Vector2(1.2, 0.8), 0.76)
	_chair(Vector3(-14.5, 0.04, -143.0), PI)
	_bed(Vector3(-16.0, 0.04, -146.2), Vector2(1.1, 1.8), Color("#8a7a6a"))
	_shelves(Vector3(-13.0, 0.04, -147.65), 2.0, 0.0, 70)
	for i in range(5):
		_tube_part(Vector3(-14.9 + i * 0.2, 0.86, -144.2), 0.03, 0.14 + 0.03 * (i % 3), _flat(Color("#d8d0b4"), 0.7))
		_ball_part(Vector3(-14.9 + i * 0.2, 0.97 + 0.03 * (i % 3), -144.2), 0.022, _flat(Color("#ffb45a"), 0.5, 0.0, 3.0))
	_dim_light(Vector3(-14.5, 1.2, -144.0), Color("#ffa050"), 1.0, 4.5)


func _cross(at: Vector3, size: float, lean := 0.0) -> void:
	# Braços ao longo de z: capela e túmulos olham para o leste.
	var wood := _material(WOOD_DARK, "wood")
	var up := _part(at, Vector3(size * 0.12, size, size * 0.16), wood)
	up.rotation.x = lean
	var arm := _part(at + Vector3(0, cos(lean), sin(lean)) * size * 0.18, Vector3(size * 0.12, size * 0.15, size * 0.62), wood)
	arm.rotation.x = lean


## Capela: nave com bancos, altar, velas, torre e sino. Porta para a rua (leste).
func _chapel() -> void:
	var rect := CHAPEL
	var tone := Color("#c6bea8")
	var mid := rect.get_center().y
	_box(Vector3(rect.get_center().x, 0.02, mid), Vector3(rect.size.x, 0.04, rect.size.y), Color("#8a8580"), false, "stone")
	_wall(Vector2(rect.end.x, rect.position.y), Vector2(rect.end.x, rect.end.y), 0.0, 4.6, tone, "plaster",
		[[rect.size.y * 0.5, 2.2, 0.0, 3.0, "door"]], 0.35)
	_wall(Vector2(rect.position.x, rect.position.y), Vector2(rect.position.x, rect.end.y), 0.0, 4.6, tone, "plaster", [], 0.35)
	for z: float in [rect.position.y, rect.end.y]:
		_wall(Vector2(rect.position.x, z), Vector2(rect.end.x, z), 0.0, 4.6, tone, "plaster",
			[[3.5, 0.9, 1.2, 3.4, "window"], [7.5, 0.9, 1.2, 3.4, "window"], [11.5, 0.9, 1.2, 3.4, "window"]], 0.35)
	_pitched_roof(rect, 4.6, 2.8, Color("#565a63"), tone, true)
	for i in range(5):
		for side: float in [-1.0, 1.0]:
			var pew := Vector3(rect.end.x - 3.6 - i * 1.6, 0, mid + side * 2.6)
			_box(pew + Vector3(0, 0.45, 0), Vector3(0.5, 0.08, 3.2), WOOD_MID, true, "wood")
			_box(pew + Vector3(0.24, 0.78, 0), Vector3(0.07, 0.7, 3.2), WOOD_MID, false, "wood")
			for end: float in [-1.5, 1.5]:
				_box(pew + Vector3(0, 0.22, end), Vector3(0.45, 0.44, 0.08), WOOD_DARK, false, "wood")
	var altar := Vector3(rect.position.x + 1.6, 0, mid)
	_box(altar + Vector3.UP * 0.1, Vector3(2.4, 0.2, 5.0), Color("#8a8580"), false, "stone")
	_box(altar + Vector3.UP * 0.65, Vector3(0.9, 0.9, 2.4), Color("#b8b0a0"), true, "stone")
	_part(altar + Vector3.UP * 1.12, Vector3(1.0, 0.03, 2.5), _flat(Color("#cfc9b8"), 0.95))
	_cross(Vector3(rect.position.x + 0.3, 2.9, mid), 1.9)
	for side: float in [-0.9, 0.9]:
		_tube_part(altar + Vector3(0, 1.32, side), 0.04, 0.36, _flat(Color("#d8d0b4"), 0.7))
		_ball_part(altar + Vector3(0, 1.55, side), 0.035, _flat(Color("#ffb45a"), 0.5, 0.0, 3.0))
	_dim_light(altar + Vector3(0.6, 1.8, 0), Color("#ffab60"), 1.6, 8.0)
	# Torre com sino.
	var tower := Vector3(rect.end.x - 1.4, 0, rect.position.y - 1.4)
	_box(tower + Vector3.UP * 4.0, Vector3(2.6, 8.0, 2.6), tone, true, "plaster")
	for x: float in [-1.1, 1.1]:
		for z: float in [-1.1, 1.1]:
			_box(tower + Vector3(x, 8.8, z), Vector3(0.3, 1.6, 0.3), tone, false, "plaster")
	var bell := CylinderMesh.new()
	bell.top_radius = 0.2
	bell.bottom_radius = 0.55
	bell.height = 0.7
	_mesh(bell, tower + Vector3.UP * 8.7, Color.WHITE).material_override = _flat(Color("#6a5630"), 0.4, 0.8)
	var spire := CylinderMesh.new()
	spire.top_radius = 0.02
	spire.bottom_radius = 2.0
	spire.height = 2.4
	spire.radial_segments = 4
	var cap := _mesh(spire, tower + Vector3.UP * 10.8, Color("#565a63"), "roof")
	cap.rotation.y = PI * 0.25
	_cross(tower + Vector3.UP * 12.4, 0.9)
	_sign(Vector3(rect.end.x + 0.22, 3.7, mid), "CAPELA DE N. S. DO REMANSO", PI * 0.5, Color("#3a342c"), 0.005)


func _cemetery() -> void:
	var rect := CEMETERY
	var iron := _flat(IRON, 0.6, 0.7)
	var center := rect.get_center()
	_box(Vector3(center.x, 0.008, center.y), Vector3(rect.size.x, 0.015, rect.size.y), Color("#4a4a3e"), false, "forest_floor")
	var x := rect.position.x
	while x <= rect.end.x:
		for z: float in [rect.position.y, rect.end.y]:
			_rod(Vector3(x, 0, z), Vector3(x, 1.2, z), 0.025, iron)
		x += 0.3
	var z := rect.position.y
	while z <= rect.end.y:
		_rod(Vector3(rect.position.x, 0, z), Vector3(rect.position.x, 1.2, z), 0.025, iron)
		if absf(z - center.y) > 1.4:
			_rod(Vector3(rect.end.x, 0, z), Vector3(rect.end.x, 1.2, z), 0.025, iron)
		z += 0.3
	for edge_z: float in [rect.position.y, rect.end.y]:
		_wall_collision(Vector3(center.x, 0.6, edge_z), Vector3(rect.size.x, 1.2, 0.12))
	_wall_collision(Vector3(rect.position.x, 0.6, center.y), Vector3(0.12, 1.2, rect.size.y))
	for side: float in [-1.0, 1.0]:
		_wall_collision(Vector3(rect.end.x, 0.6, center.y + side * (rect.size.y * 0.25 + 0.7)), Vector3(0.12, 1.2, rect.size.y * 0.5 - 1.4))
	var rng := RandomNumberGenerator.new()
	rng.seed = 505
	for column in range(4):
		for row in range(5):
			var at := Vector3(rect.position.x + 2.0 + column * 2.8, 0, rect.position.y + 2.2 + row * 3.8)
			if column == 3 and row == 2:
				continue
			_part(at + Vector3(0.6, 0.06, 0), Vector3(1.5, 0.12, 0.7), _material(Color("#5a5044"), "ground"))
			if (column + row) % 3 == 0:
				_cross(at + Vector3.UP * 0.55, 1.1, rng.randf_range(-0.16, 0.16))
			else:
				var stone := _box(at + Vector3.UP * 0.45, Vector3(0.16, rng.randf_range(0.7, 1.0), 0.62), Color("#8f8c84"), true, "granite")
				stone.rotation = Vector3(rng.randf_range(-0.06, 0.06), rng.randf_range(-0.15, 0.15), rng.randf_range(-0.09, 0.09))
	# As duas covas pequenas, sem nome.
	for i in range(2):
		var small := Vector3(rect.position.x + 1.4, 0, rect.end.y - 1.6 - i * 1.2)
		_part(small + Vector3(0.45, 0.05, 0), Vector3(0.9, 0.1, 0.45), _material(Color("#5a5044"), "ground"))
		_cross(small + Vector3.UP * 0.3, 0.6)
	_dead_tree(Vector3(rect.position.x + 1.5, 0, rect.position.y + 1.5), 72)
	for z_at: float in [rect.position.y + 5.0, rect.end.y - 5.0]:
		_dim_light(Vector3(center.x, 3.5, z_at), Color("#8fa6d0"), 1.1, 11.0)


func _square() -> void:
	var center := SQUARE.get_center()
	_box(Vector3(center.x, 0.01, center.y), Vector3(SQUARE.size.x, 0.02, SQUARE.size.y), Color("#98938a"), false, "stone")
	# Chafariz seco.
	var fountain := Vector3(center.x, 0, center.y)
	for i in range(20):
		var angle := i * TAU / 20.0
		var rim := _box(fountain + Vector3(cos(angle) * 2.2, 0.28, sin(angle) * 2.2), Vector3(0.72, 0.56, 0.32), Color("#a8a298"), false, "stone")
		rim.rotation.y = -angle + PI * 0.5
	_wall_collision(fountain + Vector3.UP * 0.3, Vector3(3.8, 0.6, 3.8))
	_cylinder(fountain + Vector3.UP * 0.9, 0.25, 0.45, 1.8, Color("#a8a298"), 12, "stone")
	_cylinder(fountain + Vector3.UP * 1.9, 1.0, 0.4, 0.28, Color("#a8a298"), 16, "stone")
	for bench: Array in [[Vector3(-5, 0, 0), PI * 0.5], [Vector3(0, 0, -5), 0.0], [Vector3(0, 0, 5), PI]]:
		var at: Vector3 = fountain + bench[0]
		var yaw: float = bench[1]
		var direction := Basis(Vector3.UP, yaw)
		for part: Array in [[Vector3(0, 0.45, 0), Vector3(1.8, 0.07, 0.45)], [Vector3(0, 0.82, -0.22), Vector3(1.8, 0.4, 0.06)],
				[Vector3(-0.8, 0.22, 0), Vector3(0.08, 0.44, 0.4)], [Vector3(0.8, 0.22, 0), Vector3(0.08, 0.44, 0.4)]]:
			var piece := _box(at + direction * (part[0] as Vector3), part[1], WOOD_MID, false, "wood")
			piece.rotation.y = yaw
		_wall_collision(at + Vector3.UP * 0.4, Vector3(0.5 if absf(yaw - PI * 0.5) < 0.1 else 1.8, 0.8, 1.8 if absf(yaw - PI * 0.5) < 0.1 else 0.5))
	for at: Vector3 in [Vector3(8, 0, -118), Vector3(22, 0, -130), Vector3(22, 0, -118)]:
		_dead_tree(at, int(at.x + at.z) + 900)
	_lamp_post(Vector3(7, 0, -130))


func _street() -> void:
	for spot: Array in [[6.0, -66.0, true], [-6.0, -80.0, true], [6.0, -97.0, false], [-6.0, -114.0, true], [6.0, -136.0, true], [-6.0, -152.0, false]]:
		_lamp_post(Vector3(spot[0], 0, spot[1]), spot[2])
	# Postes e fios ao longo da rua.
	var wire := _flat(Color("#0c0d0f"), 0.6, 0.4)
	var previous := Vector3.INF
	var z := 60.0
	while z > -168.0:
		var x := road_x(z) + 6.9
		_box(Vector3(x, 3.6, z), Vector3(0.22, 7.2, 0.22), WOOD_DARK, false, "wood")
		_box(Vector3(x, 6.8, z), Vector3(1.4, 0.1, 0.1), WOOD_DARK, false, "wood")
		var head := Vector3(x, 6.9, z)
		if previous.is_finite():
			for side: float in [-0.6, 0.6]:
				var sag := (previous + head) * 0.5 + Vector3(side, -0.35, 0)
				_rod(previous + Vector3(side, 0, 0), sag, 0.012, wire)
				_rod(sag, head + Vector3(side, 0, 0), 0.012, wire)
		previous = head
		z -= 17.0
	# Casas sem cidadãos: varais, latões e caixas.
	for at: Vector3 in [Vector3(-7.4, 0, -79), Vector3(7.6, 0, -98), Vector3(-7.4, 0, -137), Vector3(7.6, 0, -151)]:
		_prop("wine_barrel_01", at, 0.9, at.z, Vector3(0.65, 0.9, 0.65))
		_prop("wooden_crate_02", at + Vector3(0.1, 0, 0.9), 0.55, at.x)


## Eixo da estrada: usado pela pista, pela direção e pelos postes.
func road_x(_z: float) -> float:
	return 0.0
