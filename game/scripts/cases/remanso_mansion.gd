## O casarão dos Vidal: dois andares, escada, e o quarto de costura murado.
## Fachada para leste (+x), voltada para a estrada.
extends "res://scripts/cases/remanso_kit.gd"

## Planta (x, z): x de -32 (fundos) a -18 (frente); z de 6 (norte) a 24 (sul).
const HOUSE := Rect2(-32, 6, 14, 18)
const FLOOR_2 := 3.3
const FRONT_DOOR := Vector3(-18, 0, 15)
## Quarto de costura: sem porta; a parede dele dá para o corredor do térreo.
const SEWING_ROOM := Rect2(-32, 17, 7, 7)
const SEWING_WALL := Vector3(-28.5, 0, 17)
## Rampa da escada (x de baixo, x de cima) e faixa em z.
const STAIR_FOOT := -19.4
const STAIR_HEAD := -23.6
const STAIR_Z := Vector2(19.2, 22.8)

const MANSION_TONE := Color("#a9a190")
const MANSION_INNER := Color("#9c8f7c")

var sewing_wall: Node3D


func _mansion() -> void:
	_mansion_floors()
	_mansion_walls()
	_stairs()
	_mansion_roof()
	_porch()
	_hall_props()
	_living_room()
	_kitchen()
	_bedroom()
	_bathroom()
	_decoy_room()
	_sewing_room()
	_garden()


func _mansion_floors() -> void:
	_box(Vector3(-25, 0.02, 15), Vector3(14, 0.04, 18), WOOD_MID, false, "wood_floor")
	# Piso de cima, com o vão da escada.
	for slab: Rect2 in [Rect2(-32, 6, 7, 18), Rect2(-25, 6, 7, 13), Rect2(-25, 19, 1.4, 5), Rect2(-23.6, 23, 5.6, 1)]:
		var center := slab.get_center()
		_box(Vector3(center.x, FLOOR_2 - 0.08, center.y), Vector3(slab.size.x, 0.16, slab.size.y), WOOD_MID, true, "wood_floor")
	_box(Vector3(-25, 6.55, 15), Vector3(14, 0.14, 18), WOOD_DARK, true, "wood")


func _mansion_walls() -> void:
	var tall := Vector2(1.0, 2.6)
	# Externas: térreo e andar de cima.
	for level: float in [0.0, FLOOR_2]:
		var height := 3.3 if level == 0.0 else 3.25
		var front: Array = [[3.0, 1.5, tall.x, tall.y, "window"], [15.0, 1.5, tall.x, tall.y, "window"]]
		front.append([9.0, 1.8, 0.0, 2.6, "door"] if level == 0.0 else [9.0, 1.5, tall.x, tall.y, "window"])
		_wall(Vector2(-18, 6), Vector2(-18, 24), level, height, MANSION_TONE, "plaster", front, 0.3)
		_wall(Vector2(-32, 6), Vector2(-32, 24), level, height, MANSION_TONE, "plaster",
			[[3.5, 1.4, tall.x, tall.y, "boarded"]], 0.3)
		_wall(Vector2(-32, 6), Vector2(-18, 6), level, height, MANSION_TONE, "plaster",
			[[3.5, 1.4, tall.x, tall.y, "window"], [10.5, 1.4, tall.x, tall.y, "boarded"]], 0.3)
		_wall(Vector2(-32, 24), Vector2(-18, 24), level, height, MANSION_TONE, "plaster",
			[[10.5, 1.4, tall.x, tall.y, "window"]], 0.3)
	_box(Vector3(-25, FLOOR_2, 15), Vector3(14.34, 0.14, 0.02), WOOD_DARK, false, "wood")
	# Térreo: corredor de 4 m, sala e cozinha ao norte, escada ao sul.
	_wall(Vector2(-32, 13), Vector2(-18, 13), 0.0, 3.2, MANSION_INNER, "plaster",
		[[3.5, 1.3, 0.0, 2.4, "door"], [10.5, 1.8, 0.0, 2.5, "door"]])
	_wall(Vector2(-25, 17), Vector2(-18, 17), 0.0, 3.2, MANSION_INNER, "plaster", [[3.5, 2.0, 0.0, 2.5, "door"]])
	_wall(Vector2(-25, 6), Vector2(-25, 13), 0.0, 3.2, MANSION_INNER, "plaster", [[4.5, 1.2, 0.0, 2.4, "door"]])
	_wall(Vector2(-25, 17), Vector2(-25, 24), 0.0, 3.2, MANSION_INNER, "plaster")
	# A parede que a cidade mandou levantar: reboco novo demais para a casa.
	sewing_wall = Node3D.new()
	sewing_wall.name = "SewingWall"
	add_child(sewing_wall)
	var first := get_child_count()
	_wall(Vector2(-32, 17), Vector2(-25, 17), 0.0, 3.2, Color("#c4bba6"), "plaster")
	for i in range(get_child_count() - 1, first - 1, -1):
		get_child(i).reparent(sewing_wall)
	# Andar de cima: corredor e quatro cômodos.
	_wall(Vector2(-32, 13), Vector2(-18, 13), FLOOR_2, 3.2, MANSION_INNER, "plaster",
		[[3.5, 1.2, 0.0, 2.4, "door"], [10.5, 1.2, 0.0, 2.4, "door"]])
	_wall(Vector2(-32, 17), Vector2(-18, 17), FLOOR_2, 3.2, MANSION_INNER, "plaster",
		[[3.5, 1.2, 0.0, 2.4, "door"], [7.7, 1.2, 0.0, 2.4, "door"]])
	_wall(Vector2(-25, 6), Vector2(-25, 13), FLOOR_2, 3.2, MANSION_INNER, "plaster")
	_wall(Vector2(-25, 17), Vector2(-25, 24), FLOOR_2, 3.2, MANSION_INNER, "plaster", [[1.0, 1.2, 0.0, 2.4, "door"]])
	for room: Vector2 in [Vector2(-21.5, 9.5), Vector2(-28.5, 9.5), Vector2(-25, 15), Vector2(-21.5, 20.5)]:
		_dim_light(Vector3(room.x, 2.7, room.y), Color("#7f93b4"), 0.5, 7.0)
		_dim_light(Vector3(room.x, 6.0, room.y), Color("#7f93b4"), 0.45, 7.0)


## Derruba a parede do quarto de costura.
func open_sewing_room(open: bool) -> void:
	sewing_wall.visible = not open
	for shape: CollisionShape3D in sewing_wall.find_children("*", "CollisionShape3D", true, false):
		shape.set_deferred(&"disabled", open)


func _stairs() -> void:
	var run := STAIR_FOOT - STAIR_HEAD
	var width := STAIR_Z.y - STAIR_Z.x
	var z := (STAIR_Z.x + STAIR_Z.y) * 0.5
	var ramp := BoxShape3D.new()
	ramp.size = Vector3(Vector2(run, FLOOR_2).length(), 0.2, width)
	var slope := atan2(FLOOR_2, run)
	var body := _shape_collision(self, Vector3((STAIR_FOOT + STAIR_HEAD) * 0.5, FLOOR_2 * 0.5, z) - Vector3(sin(slope), cos(slope), 0) * 0.1, ramp)
	body.rotation.z = -slope
	const STEPS := 17
	for i in range(STEPS):
		var x := STAIR_FOOT - (i + 0.5) * run / STEPS
		var y := (i + 1) * FLOOR_2 / STEPS
		_box(Vector3(x, y - 0.03, z), Vector3(run / STEPS + 0.05, 0.06, width), WOOD_MID, false, "wood_floor")
		_box(Vector3(x + run / STEPS * 0.5, y - FLOOR_2 / STEPS * 0.5, z), Vector3(0.03, FLOOR_2 / STEPS, width), WOOD_DARK, false, "wood")
		if i % 3 == 1:
			for side: float in [STAIR_Z.x + 0.06, STAIR_Z.y - 0.06]:
				_box(Vector3(x, y + 0.5, side), Vector3(0.07, 1.0, 0.07), WOOD_DARK, false, "wood")
	for side: float in [STAIR_Z.x + 0.06, STAIR_Z.y - 0.06]:
		_rod(Vector3(STAIR_FOOT, 1.0, side), Vector3(STAIR_HEAD, FLOOR_2 + 1.0, side), 0.05, _material(WOOD_DARK, "wood"))
		_wall_collision(Vector3((STAIR_FOOT + STAIR_HEAD) * 0.5 - 1.0, FLOOR_2 + 0.5, side), Vector3(run - 2.0, 1.0, 0.08))
	# Guarda-corpo do vão, no andar de cima.
	_box(Vector3(-20.3, FLOOR_2 + 0.95, 19.05), Vector3(4.6, 0.09, 0.09), WOOD_DARK, false, "wood")
	for i in range(9):
		_box(Vector3(-22.6 + i * 0.57, FLOOR_2 + 0.47, 19.05), Vector3(0.06, 0.94, 0.06), WOOD_DARK, false, "wood")
	_wall_collision(Vector3(-20.3, FLOOR_2 + 0.5, 19.05), Vector3(4.6, 1.0, 0.1))
	_wall_collision(Vector3(-18.9, FLOOR_2 + 0.5, 21.0), Vector3(0.1, 1.0, 4.0))


func _mansion_roof() -> void:
	_pitched_roof(HOUSE, 6.6, 3.4, Color("#565a63"), MANSION_TONE)
	for at: Vector3 in [Vector3(-29.5, 8.9, 10), Vector3(-20.5, 8.9, 20)]:
		_box(at, Vector3(0.9, 2.4, 0.9), Color("#9a7566"), false, "brick")
		_box(at + Vector3.UP * 1.25, Vector3(1.05, 0.14, 1.05), Color("#8a8580"), false, "stone")


func _porch() -> void:
	_box(Vector3(-16.6, 0.035, 15), Vector3(2.8, 0.06, 14), WOOD_MID, false, "wood_floor")
	for z: float in [8.2, 11.6, 13.5, 16.5, 18.4, 21.8]:
		_box(Vector3(-15.4, 1.55, z), Vector3(0.22, 3.1, 0.22), WOOD_PALE, false, "wood")
		_box(Vector3(-15.4, 0.14, z), Vector3(0.34, 0.28, 0.34), Color("#8a8580"), false, "stone")
		_wall_collision(Vector3(-15.4, 1.5, z), Vector3(0.24, 3.0, 0.24))
	var roof := _box(Vector3(-16.45, 3.28, 15), Vector3(3.5, 0.12, 14.6), Color("#4c4f57"), false, "roof")
	roof.rotation.z = -0.14
	for span: Vector2 in [Vector2(8.2, 13.5), Vector2(16.5, 21.8)]:
		_box(Vector3(-15.4, 0.95, (span.x + span.y) * 0.5), Vector3(0.09, 0.09, span.y - span.x), WOOD_PALE, false, "wood")
		var z := span.x + 0.4
		while z < span.y - 0.2:
			_box(Vector3(-15.4, 0.5, z), Vector3(0.06, 0.9, 0.06), WOOD_PALE, false, "wood")
			z += 0.45
		_wall_collision(Vector3(-15.4, 0.5, (span.x + span.y) * 0.5), Vector3(0.1, 1.0, span.y - span.x))
	_prop("rockingchair_01", Vector3(-16.6, 0.07, 10.4), 1.05, -1.9, Vector3(0.7, 1.0, 0.7))
	_prop("wooden_lantern_01", Vector3(-17.4, 0.07, 16.8), 0.45)
	_dim_light(Vector3(-17.2, 2.4, 15), Color("#ffb066"), 1.6, 7.0)
	# Porta da frente entreaberta.
	var door := _box(Vector3(-18.55, 1.28, 14.55), Vector3(1.2, 2.5, 0.08), WOOD_DARK, false, "wood")
	door.rotation.y = 0.5


func _hall_props() -> void:
	_part(Vector3(-25, 0.05, 15), Vector3(11, 0.01, 1.7), _flat(Color("#5c2b2b"), 0.98))
	_desk(Vector3(-20.5, 0.04, 13.6), Vector2(1.3, 0.5), 0.78)
	_prop("jug_01", Vector3(-20.3, 0.9, 13.6), 0.34)
	for i in range(3):
		var at_x: float = [-30.5, -25.9, -23.6][i]
		var frame := _model("remanso/hanging_picture_frame_0%d" % (1 + i % 2), Vector3(at_x, 1.8 - (i % 2) * 0.12, 13.12))
		frame.rotation.z = 0.07 * (i - 1)
	_model("remanso/ornate_mirror_01", Vector3(-19.5, 1.75, 13.12), 0.0, false, 1.4)
	_model("remanso/Chandelier_02", Vector3(-23.0, 2.23, 15.0))
	_chair(Vector3(-23, 0.04, 16.2), 2.2, true)
	_prop("wooden_crate_02", Vector3(-31.2, 0.04, 14.0), 0.7, 0.4, Vector3(0.8, 0.7, 0.8))
	_debris(Rect2(-31, 13.4, 12, 3.2), 0.04, 45, 51)
	_picture(Vector3(-25, FLOOR_2 + 1.7, 16.86), PI, Vector2(1.3, 0.95))


func _living_room() -> void:
	_part(Vector3(-21.5, 0.05, 9.5), Vector3(4.2, 0.01, 3.4), _flat(Color("#4d3a30"), 0.98))
	_model("remanso/Sofa_01", Vector3(-21.6, 0.04, 7.0), 0.0, true, 1.3)
	_model("remanso/WoodenTable_01", Vector3(-21.6, 0.04, 9.2), 0.06, true, 0.75)
	_model("remanso/tea_set_01", Vector3(-21.6, 0.45, 9.2), 0.06, false, 0.75)
	_model("remanso/ArmChair_01", Vector3(-23.3, 0.04, 9.4), PI * 0.5, true)
	_model("remanso/vintage_grandfather_clock_01", Vector3(-19.1, 0.04, 6.4), 0.0, true)
	_model("remanso/Chandelier_02", Vector3(-21.5, 2.23, 9.5))
	_prop("wooden_bookshelf_worn", Vector3(-24.6, 0.04, 8.0), 2.0, PI * 0.5, Vector3(0.5, 2.0, 1.3))
	_prop("fancy_picture_frame_01", Vector3(-23.7, 1.7, 6.22), 0.8)
	# Lareira apagada e relógio parado.
	var hearth := Vector3(-18.6, 0, 11.6)
	_box(hearth + Vector3(0, 0.7, 0), Vector3(0.55, 1.4, 1.7), Color("#9a7566"), true, "brick")
	_part(hearth + Vector3(-0.29, 0.45, 0), Vector3(0.02, 0.7, 0.9), _flat(Color("#0c0a09"), 1.0))
	_box(hearth + Vector3(-0.05, 1.45, 0), Vector3(0.68, 0.09, 1.95), WOOD_DARK, false, "wood")
	_model("remanso/mantel_clock_01", hearth + Vector3(-0.08, 1.5, -0.45), -PI * 0.5)
	_model("remanso/brass_candleholders", hearth + Vector3(-0.08, 1.5, 0.45), -PI * 0.5, false, 0.6)
	_model("remanso/ArmChair_01", Vector3(-23.1, 0.04, 11.6), 2.4, true)
	_chair(Vector3(-19.9, 0.04, 9.4), -1.6)
	_debris(Rect2(-24.5, 6.6, 6, 6), 0.04, 40, 52)


func _kitchen() -> void:
	_box(Vector3(-31.4, 0.45, 9.5), Vector3(0.9, 0.9, 5.0), WOOD_MID, true, "wood")
	_box(Vector3(-31.4, 0.93, 9.5), Vector3(0.98, 0.06, 5.1), Color("#8a8580"), false, "stone")
	var stove := Vector3(-26.0, 0, 6.7)
	_model("remanso/barrel_stove", stove + Vector3(0, 0.04, 0), 0.0, true, 1.1)
	_tube_part(stove + Vector3(0, 2.08, -0.1), 0.09, 2.2, _flat(IRON, 0.5, 0.7))
	_model("remanso/brass_pot_01", stove + Vector3(0.05, 0.98, 0.1))
	_model("remanso/brass_pot_01", Vector3(-28.95, 0.86, 10.2), 0.6, false, 0.8)
	_desk(Vector3(-28.2, 0.04, 10.0), Vector2(1.8, 1.0), 0.78)
	for i in range(3):
		_tube_part(Vector3(-28.7 + i * 0.5, 0.88, 10.0), 0.13, 0.02, _flat(Color("#c9c4b6"), 0.3))
	_model("remanso/dining_chair_02", Vector3(-28.8, 0.04, 11.0), PI, true)
	var fallen := _model("remanso/dining_chair_02", Vector3(-27.6, 0.27, 8.8), 0.2)
	fallen.rotation.z = PI * 0.5
	_shelves(Vector3(-28.8, 0.04, 6.35), 2.2, 0.0, 61)
	_prop("wooden_bucket_01", Vector3(-30.2, 0.04, 12.2), 0.4)
	for i in range(3):
		_prop("jug_01", Vector3(-31.4, 0.96, 7.8 + i * 1.3), 0.28 + 0.05 * i)
	_debris(Rect2(-30.5, 7, 5, 5.5), 0.04, 30, 53)


func _bedroom() -> void:
	var y := FLOOR_2
	_model("remanso/GothicBed_01", Vector3(-22.0, y, 7.25), 0.0, true)
	for x: float in [-23.3, -20.7]:
		_model("remanso/painted_wooden_nightstand", Vector3(x, y, 6.5), 0.0, true)
	_model("remanso/vintage_oil_lamp", Vector3(-23.3, y + 0.62, 6.5), 0.0, false, 0.7)
	_model("remanso/standing_picture_frame_01", Vector3(-20.95, y + 0.62, 6.4), -1.2)
	_model("remanso/GothicCabinet_01", Vector3(-24.3, y, 11.0), PI * 0.5, true, 0.95)
	_model("remanso/GothicCommode_01", Vector3(-18.48, y, 11.6), -PI * 0.5, true)
	_model("remanso/ornate_mirror_01", Vector3(-18.17, y + 1.8, 11.6), -PI * 0.5, false, 1.3)
	_picture(Vector3(-18.18, y + 1.9, 8.0), -PI * 0.5, Vector2(0.8, 1.0), 0.12)
	_debris(Rect2(-24.5, 7, 6, 5.5), y, 25, 54)


## O banheiro de cima, onde tudo aconteceu.
func _bathroom() -> void:
	var y := FLOOR_2
	_box(Vector3(-28.5, y + 0.012, 9.5), Vector3(6.7, 0.02, 6.7), Color("#9ea3a0"), false, "stone")
	var tub := Vector3(-30.6, y, 9.0)
	var enamel := _flat(Color("#8f8c80"), 0.22)
	_part(tub + Vector3(0, 0.22, 0), Vector3(1.0, 0.1, 2.0), enamel)
	for side: float in [-1.0, 1.0]:
		_part(tub + Vector3(side * 0.47, 0.48, 0), Vector3(0.09, 0.52, 2.0), enamel)
		_part(tub + Vector3(0, 0.48, side * 0.98), Vector3(1.0, 0.52, 0.09), enamel)
		for z: float in [-0.75, 0.75]:
			_ball_part(tub + Vector3(side * 0.38, 0.11, z), 0.1, _flat(IRON, 0.4, 0.8))
	_part(tub + Vector3(0, 0.56, 0), Vector3(0.88, 0.02, 1.86), _flat(Color(0.05, 0.09, 0.08, 0.86), 0.03, 0.3))
	_wall_collision(tub + Vector3(0, 0.4, 0), Vector3(1.05, 0.8, 2.05))
	_rod(tub + Vector3(0, 0.5, -1.02), tub + Vector3(0, 0.95, -1.02), 0.03, _flat(IRON, 0.3, 0.9))
	_rod(tub + Vector3(0, 0.95, -1.02), tub + Vector3(0, 0.9, -0.82), 0.025, _flat(IRON, 0.3, 0.9))
	_box(Vector3(-26.0, y + 0.45, 6.5), Vector3(0.8, 0.9, 0.55), Color("#b5b2a8"), true, "plaster")
	_part(Vector3(-26.0, y + 1.65, 6.15), Vector3(0.6, 0.8, 0.03), _flat(Color("#97a4b0"), 0.05, 0.9))
	# Vestido e sapatinhos.
	_part(Vector3(-29.0, y + 0.03, 11.4), Vector3(0.5, 0.02, 0.8), _flat(Color("#d8d4c8"), 0.95)).rotation.y = 0.7
	for i in range(2):
		_part(Vector3(-29.6 + i * 0.2, y + 0.06, 7.3), Vector3(0.09, 0.07, 0.19), _flat(Color("#5c2f2f"), 0.6))


## O quarto de cima, arrumado demais: a pista falsa.
func _decoy_room() -> void:
	var y := FLOOR_2
	_bed(Vector3(-31.0, y, 20.0), Vector2(1.0, 1.9), Color("#a3b0ba"))
	_bed(Vector3(-27.0, y, 22.6), Vector2(1.0, 1.9), Color("#c0a9a9"))
	_shelves(Vector3(-28.8, y, 17.35), 1.6, 0.0, 62, true)
	_part(Vector3(-28.8, y + 0.015, 20.2), Vector3(2.6, 0.01, 2.0), _flat(Color("#6a5a7a"), 0.98))
	_prop("wooden_crate_02", Vector3(-31.3, y, 23.2), 0.5)
	for i in range(3):
		_doll(Vector3(-29.6 + i * 0.7, y + 0.02, 23.4), Color.from_hsv(0.08 + i * 0.22, 0.35, 0.55))


func _doll(at: Vector3, dress: Color) -> void:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.04
	cone.bottom_radius = 0.13
	cone.height = 0.26
	var body := _mesh(cone, at + Vector3.UP * 0.13, Color.WHITE)
	body.material_override = _flat(dress, 0.95)
	_ball_part(at + Vector3.UP * 0.33, 0.075, _flat(Color("#c8a58c"), 0.7))
	_ball_part(at + Vector3(0, 0.36, -0.02), 0.078, _flat(Color("#3a2618"), 0.9))


## O quarto de costura, lacrado desde então: poeira, máquina, manequim e duas camas.
func _sewing_room() -> void:
	_bed(Vector3(-31.0, 0.04, 22.6), Vector2(1.0, 1.7), Color("#8e8a7e"))
	_bed(Vector3(-29.4, 0.04, 22.6), Vector2(1.0, 1.7), Color("#8e8a7e"))
	var table := Vector3(-26.0, 0.04, 20.0)
	_desk(table, Vector2(0.6, 1.3), 0.74)
	var black := _flat(Color("#141518"), 0.25, 0.6)
	_part(table + Vector3(0, 0.82, 0.2), Vector3(0.18, 0.1, 0.46), black)
	_part(table + Vector3(0, 0.95, 0.38), Vector3(0.14, 0.2, 0.1), black)
	_part(table + Vector3(0, 1.08, 0.18), Vector3(0.12, 0.1, 0.5), black)
	_tube_part(table + Vector3(0, 0.98, -0.07), 0.02, 0.14, black)
	var wheel := _tube_part(table + Vector3(0, 0.95, 0.47), 0.11, 0.04, _flat(IRON, 0.3, 0.9))
	wheel.rotation.x = PI * 0.5
	_chair(Vector3(-26.9, 0.04, 20.1), PI * 0.5)
	_model("remanso/spinning_wheel_01", Vector3(-31.2, 0.04, 20.0), PI * 0.5, true)
	_model("remanso/wicker_basket_01", Vector3(-26.6, 0.04, 21.0), 0.4, false, 1.3)
	_model("remanso/brass_candleholders", Vector3(-28.0, 0.62, 23.35), PI, false, 0.35)
	# Manequim com o que sobrou do vestido.
	var dummy := Vector3(-30.8, 0.04, 18.2)
	_tube_part(dummy + Vector3.UP * 0.5, 0.025, 1.0, _flat(IRON, 0.4, 0.7))
	var skirt := CylinderMesh.new()
	skirt.top_radius = 0.16
	skirt.bottom_radius = 0.48
	skirt.height = 0.85
	_mesh(skirt, dummy + Vector3.UP * 0.62, Color.WHITE).material_override = _flat(Color("#8f8b80"), 0.95)
	_tube_part(dummy + Vector3.UP * 1.28, 0.17, 0.48, _flat(Color("#8f8b80"), 0.95))
	_ball_part(dummy + Vector3.UP * 1.56, 0.07, _flat(WOOD_PALE, 0.8))
	# Caixinha de música, boneca e desenhos.
	_desk(Vector3(-28.0, 0.04, 23.5), Vector2(0.7, 0.45), 0.55)
	_part(Vector3(-28.0, 0.68, 23.5), Vector3(0.24, 0.13, 0.18), _flat(Color("#7a4a35"), 0.35, 0.2))
	_doll(Vector3(-27.75, 0.62, 23.5), Color("#b9b4a6"))
	for i in range(7):
		var sheet := _part(Vector3(-31.82, 1.1 + (i % 3) * 0.34, 18.6 + i * 0.62), Vector3(0.008, 0.3, 0.24),
			_flat(PAPER.darkened(0.1 * (i % 3)), 0.95))
		sheet.rotation.x = 0.09 * (i % 3 - 1)
	_dim_light(Vector3(-28.5, 2.6, 20.5), Color("#8fa6c8"), 0.55, 6.0)


## Quintal tomado pelo mato: cerca, portão, caminho, balanço e árvore seca.
func _garden() -> void:
	_box(Vector3(-11.5, 0.012, 15), Vector3(9.4, 0.02, 2.2), Color("#8f867a"), false, "gravel")
	var x := -38.0
	while x <= -8.0:
		for z: float in [-1.0, 31.0]:
			_picket(Vector3(x, 0, z), x)
		x += 0.62
	var z := -1.0
	while z <= 31.0:
		if absf(z - 15.0) > 2.0:
			_picket(Vector3(-8, 0, z), z)
		_picket(Vector3(-38, 0, z), z)
		z += 0.62
	for side: Array in [[Vector3(-23, 0.6, -1), Vector3(30, 1.2, 0.1)], [Vector3(-23, 0.6, 31), Vector3(30, 1.2, 0.1)],
			[Vector3(-8, 0.6, 6), Vector3(0.1, 1.2, 14)], [Vector3(-8, 0.6, 24), Vector3(0.1, 1.2, 14)], [Vector3(-38, 0.6, 15), Vector3(0.1, 1.2, 32)]]:
		_wall_collision(side[0], side[1])
	for gate_z: float in [13.0, 17.0]:
		_box(Vector3(-8, 1.1, gate_z), Vector3(0.45, 2.2, 0.45), Color("#8a8580"), true, "stone")
		_ball_part(Vector3(-8, 2.35, gate_z), 0.2, _material(Color("#8a8580"), "stone"))
	# Portão de ferro aberto, meio caído.
	var gate := _model("remanso/large_iron_gate", Vector3(-8.75, 0, 13.55), 0.5, false, 0.62)
	gate.rotation.x = -0.12
	_sign(Vector3(-7.74, 1.7, 17.0), "VIDAL", PI * 0.5, PAPER, 0.004, Vector2(0.4, 0.22))
	_dead_tree(Vector3(-13, 0, 26), 71)
	var swing := Vector3(-12.6, 0, 26.0)
	var rope := _flat(Color("#6a5a40"), 1.0)
	for side: float in [-0.22, 0.22]:
		_rod(swing + Vector3(side, 3.4, -1.3), swing + Vector3(side, 0.55, -1.3), 0.012, rope)
	_box(swing + Vector3(0, 0.55, -1.3), Vector3(0.6, 0.05, 0.22), WOOD_MID, false, "wood")
	# Poço: pista falsa.
	var well := Vector3(-35, 0, 3)
	for i in range(14):
		var angle := i * TAU / 14.0
		var stone := _box(well + Vector3(cos(angle) * 0.75, 0.4, sin(angle) * 0.75), Vector3(0.36, 0.8, 0.3), Color("#8a8580"), false, "stone")
		stone.rotation.y = -angle + PI * 0.5
	_tube_part(well + Vector3.UP * 0.2, 0.62, 0.02, _flat(Color("#05080a"), 0.05, 0.2))
	_wall_collision(well + Vector3.UP * 0.5, Vector3(1.6, 1.0, 1.6))
	for side: float in [-0.8, 0.8]:
		_box(well + Vector3(side, 1.1, 0), Vector3(0.12, 2.2, 0.12), WOOD_DARK, false, "wood")
	_pitched_roof(Rect2(-36, 2.4, 2, 1.2), 2.2, 0.5, Color("#4c4f57"), WOOD_DARK, true)
	_prop("wine_barrel_01", Vector3(-33.2, 0, 22), 1.0, 0.3, Vector3(0.75, 1.0, 0.75))
	_prop("tree_stump_01", Vector3(-36, 0, 27), 0.6)
	_prop("dead_tree_trunk_02", Vector3(-20, 0, 28.5), 0.7, 1.2)


func _picket(at: Vector3, seed_value: float) -> void:
	var lean := sin(seed_value * 7.3)
	if absf(lean) > 0.96:
		return
	var picket := _box(at + Vector3.UP * 0.55, Vector3(0.09, 1.1, 0.09), WOOD_PALE, false, "wood")
	picket.rotation = Vector3(lean * 0.09, 0, cos(seed_value * 3.1) * 0.07)


func _dead_tree(at: Vector3, seed_value: int) -> void:
	var bark := _material(Color("#6a5d52"), "bark")
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	_cylinder(at + Vector3.UP * 2.2, 0.2, 0.42, 4.4, Color("#6a5d52"), 10, "bark")
	_wall_collision(at + Vector3.UP, Vector3(0.6, 2.0, 0.6))
	for i in range(11):
		var angle := i * 2.4
		var start := at + Vector3.UP * rng.randf_range(2.6, 4.4)
		var mid := start + Vector3(cos(angle), rng.randf_range(0.3, 0.9), sin(angle)) * rng.randf_range(0.9, 1.7)
		_rod(start, mid, 0.07, bark)
		for n in range(2):
			_rod(mid, mid + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(0.1, 0.9), rng.randf_range(-0.8, 0.8)), 0.028, bark)
