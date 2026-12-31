## A armadilha que se vê: cargas nos escoramentos, fio, combustível no chão, detonador, a carne e a
## explosão. Só desenha o estado de mine_night.gd, igual nos dois computadores.
extends Node3D

const Map := preload("res://scripts/cases/mina/mine_map.gd")
const Tunnels := preload("res://scripts/cases/mina/mine_tunnels.gd")
const Builder := preload("res://scripts/world/builder.gd")
const Dressing := preload("res://scripts/cases/mina/mine_dressing.gd")
const Art := preload("res://scripts/world/art.gd")
const ItemFx := preload("res://scripts/item_fx.gd")

var map: Map
var _charges: Array[Node3D] = []
var _wire: Node3D
var _out: Node3D
var _box: Node3D
var _stains: Array[Node3D] = []
var _meat: Node3D
var _cans: Array[Node3D] = []
var _ore: Node3D
var _spark: OmniLight3D
var _glow: OmniLight3D


func _ready() -> void:
	var t := map.tunnels
	for i in range(3):
		_charges.append(_piece(t.at(2.5, Tunnels.TRAP_SUPPORTS[i], 1.1), func(b: Builder) -> void:
			for k in range(3):
				Dressing.tube(b, 0.03, 0.26, Vector3(-0.07, 0, -0.07 + k * 0.065), "paint_red", false, Vector3.ZERO, -1.0, 9)
			b.box(Vector3(0.03, 0.05, 0.24), Vector3(-0.1, 0, 0), "tar", false)))
	_wire = _piece(t.at(0, 0), func(b: Builder) -> void:
		b.box(Vector3(0.015, 0.015, 27.0), Vector3(2.35, 0.03, -35.5), "paint_yellow", false))
	_out = _piece(t.global_position, func(b: Builder) -> void:
		var foot := lever_at() - t.global_position
		var ramp: Array = Tunnels.RAMPS.mouth
		var a := Vector3(1.7, ramp[5] + 0.05, -18.0)
		var c := Vector3(1.7, ramp[4] + 0.05, 2.0)
		for pair: Array in [[Vector3(2.35, ramp[5] + 0.03, -22.0), a], [a, c], [c, Vector3(foot.x, c.y, foot.z)]]:
			var way: Vector3 = pair[1] - pair[0]
			b.box(Vector3(0.015, 0.015, way.length()), ((pair[0] as Vector3) + pair[1]) * 0.5, "paint_yellow", false, Basis.looking_at(way.normalized()).get_euler()))
	_box = _piece(lever_at(), func(b: Builder) -> void:
		b.box(Vector3(0.42, 0.4, 0.34), Vector3(0, -0.45, 0), "wood")
		Dressing.tube(b, 0.02, 0.3, Vector3(0, -0.12, 0), "chrome", false)
		b.box(Vector3(0.34, 0.04, 0.05), Vector3(0, 0.04, 0), "wood_dark", false))
	for i in range(2):
		var stain := ItemFx.gas_stains(self, t.at(-0.6 + i * 1.1, 32.0 + i * 8.0, 0.02), Vector2(1.9, 3.4))
		_stains.append(stain)
	_meat = _piece(t.at(0.6, 25.0), func(b: Builder) -> void:
		b.rock(Vector3(0.42, 0.18, 0.3), Vector3(0, 0.08, 0), 12, "paint_red", false))
	for i in range(2):
		_cans.append(_piece(mouth_at() + Vector3(i * 0.42, -0.25, 0), func(b: Builder) -> void:
			b.prop("world/metal_jerrycan", Vector3.ZERO, 0.4 * i, 0.45)))
	_ore = _piece(mouth_at() + Vector3(0, -0.25, 0), func(b: Builder) -> void:
		b.rock(Vector3(0.6, 0.4, 0.5), Vector3(0, 0.15, 0), 8, "cloth", false)
		b.rock(Vector3(0.2, 0.14, 0.2), Vector3(0.1, 0.38, 0), 9, "chrome", false))
	_spark = OmniLight3D.new()
	_spark.light_color = Color("#ffd27a")
	_spark.omni_range = 4.0
	add_child(_spark)
	_glow = OmniLight3D.new()
	_glow.light_color = Color("#ff8a3a")
	_glow.omni_range = 34.0
	_glow.light_energy = 0.0
	add_child(_glow)
	_glow.global_position = t.at(0, 32, 1.8)


func _piece(at: Vector3, make: Callable) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.global_position = at
	var b := Builder.new(root)
	b.reach = 90.0
	make.call(b)
	b.finish()
	return root


## A alavanca, do lado de fora, ao lado da boca.
func lever_at() -> Vector3:
	return map.spot(9.0, 30.0, 0.65)


## Onde ficam os galões que o dia deixou prontos.
func mouth_at() -> Vector3:
	return map.spot(-4.0, 32.0, 0.25)


func draw(state: Dictionary, needed: int) -> void:
	for i in range(3):
		_charges[i].visible = state.charges[i]
		if i < 2:
			_stains[i].visible = int(state.soak) > i
			_cans[i].visible = int(state.mouth) > i
	_wire.visible = int(state.wire) >= 1
	_out.visible = int(state.wire) == 2
	_box.visible = int(state.wire) == 2 or int(state.reel) > 0
	_meat.visible = state.meat
	_ore.visible = state.ore
	_spark.visible = float(state.fuse) >= 0.0
	if _spark.visible:
		_spark.global_position = map.tunnels.at(2.4, 22.0, 1.2)
		_spark.light_energy = randf_range(0.6, 1.8)
	if needed == 2:
		_charges[2].visible = false


## Clarão, pedra e fumaça; cheio, a galeria inteira arde.
func explode(full: bool, over := false) -> void:
	var t := map.tunnels
	_glow.light_energy = 14.0 if full else 6.0
	create_tween().tween_property(_glow, "light_energy", 2.6 if full else 0.0, 1.4)
	for d: float in ([22.0, 31.0, 40.0, 49.0] if full else [49.0]):
		for k in range(3):
			ItemFx.puff(self, t.at(-1.8 + k * 1.8, d, 1.0), Color(0.35, 0.3, 0.27, 0.6), 1.3, 26, Vector3(0, 1.2, 2.0), 4.0)
		if full:
			ItemFx.ritual_fire(self, t.at(0, d, 0.02), Vector2(2.2, 2.0))
	_burst(full, over)


## O que se vê de fora: o clarão na boca, pedra voando e a mina que fumega até de manhã.
func _burst(full: bool, over: bool) -> void:
	var mouth := map.tunnels.global_position + Vector3(0, 1.0, 0.6)
	ItemFx.puff(self, mouth, Color(0.4, 0.36, 0.33, 0.6), 1.6, 40, Vector3(0, 1.5, 4.0), 5.0)
	if not full:
		return
	var flash := OmniLight3D.new()
	flash.light_color = Color("#ffae5a")
	flash.light_energy = 22.0
	flash.omni_range = 46.0
	add_child(flash)
	flash.global_position = mouth + Vector3(0, 1.0, 3.0)
	var fade := create_tween()
	fade.tween_property(flash, "light_energy", 5.0, 0.35)
	fade.tween_property(flash, "light_energy", 1.4, 2.6)
	for i in range(5):
		ItemFx.puff(self, mouth + Vector3(0, 0.3 * i, 0.6 * i), Color(1.0, 0.55 - 0.05 * i, 0.18, 0.75), 1.5 + 0.35 * i, 26, Vector3(0, 2.5 + i, 7.0 + i), 1.1 + 0.2 * i)
		ItemFx.puff(self, mouth + Vector3(0, 0.6 * i, 0.4 * i), Color(0.17, 0.15, 0.14, 0.7), 2.2 + 0.5 * i, 30, Vector3(0.4, 2.2 + 0.5 * i, 2.5), 6.0)
	var dice := RandomNumberGenerator.new()
	dice.seed = 41
	for i in range(18):
		var fat := dice.randf_range(0.14, 0.5)
		var stone := _piece(mouth, func(b: Builder) -> void:
			b.rock(Vector3(fat * 1.3, fat, fat), Vector3.ZERO, i, "m_rock", false))
		var land := mouth + Vector3(dice.randf_range(-9, 9), 0, dice.randf_range(4, 19))
		land.y = map.World.height_at(land.x, land.z) + fat * 0.2
		var high := dice.randf_range(3.0, 8.0)
		var time := dice.randf_range(1.1, 2.1)
		var spin := Vector3(dice.randf_range(-7, 7), dice.randf_range(-7, 7), 0)
		create_tween().tween_method(func(v: float) -> void:
			stone.global_position = mouth.lerp(land, v) + Vector3(0, high * 4.0 * v * (1.0 - v), 0)
			stone.rotation = spin * v, 0.0, 1.0, time)
	# A galeria só vem abaixo no fim: se ele sobrevive, é preciso passar de novo.
	var pile: Node3D = null if not over else _piece(map.tunnels.global_position, func(b: Builder) -> void:
		for i in range(16):
			b.rock(Vector3(2.4, 1.6, 2.0) * dice.randf_range(0.6, 1.1), Vector3(dice.randf_range(-2.2, 2.2), -Tunnels.DEEP + 0.4 + 0.55 * (i / 5), -20.0 - dice.randf_range(0.0, 3.5)), 20 + i, "m_rock"))
	if pile != null:
		pile.hide()
		create_tween().tween_callback(pile.show).set_delay(0.3)
	var plume := Builder.new(self)
	Dressing.smoke(plume, mouth + Vector3(0, 1.2, 1.0) - global_position)
	var smoke := plume.root.get_child(plume.root.get_child_count() - 1) as CPUParticles3D
	smoke.amount = 34
	smoke.scale_amount_min = 2.0
	smoke.scale_amount_max = 3.6
	smoke.preprocess = 0.0

