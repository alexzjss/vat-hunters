## Encontros raros na estrada: curtos, sem combate e sem consequência. O anfitrião
## escolhe (um a cada três viagens, sem repetir até acabar a lista) e avisa a hora; cada
## computador monta a cena no mesmo ponto. Tudo acontece na vida de um instante e não
## deixa marca.
extends Node3D

const World := preload("res://scripts/world/world_data.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const Seated := preload("res://scripts/cinematics/seated_hunter.gd")
const Audio := preload("res://scripts/case_audio.gd")
const Dash := preload("res://scripts/car/car_dash.gd")

## Pedidos à B2: o rádio diz um nome entre chiados. Até lá, toca o chiado daqui.
signal radio_ghost(seconds: float)

const KINDS: Array[String] = ["mirror_man", "crosser", "eyes", "tall_beast", "stall", "lights_out", "radio_name", "same_sign"]
## Um a cada três viagens; uma viagem é percorrer um trecho entre dois lugares.
const TRIPS := 3
const NIGHT_FROM := 18.5

var signs: Node3D
var active := ""
var seen: Array[String] = []
## No anfitrião: viagens desde o último, e metros já rodados nesta.
var trips := 0
var _metres := 0.0
var _goal := 420.0
var _last := Vector3.INF
var _car: Node3D
var _clock := 0.0
var _stage := 0
var _props: Array[Node3D] = []
var _way := Vector3.FORWARD
var _spot := Vector3.ZERO
var _cooldown := 45.0


func forget() -> void:
	seen.clear()
	trips = 0


## Um lugar foi alcançado: conta uma viagem.
func trip_done() -> void:
	trips += 1
	_metres = 0.0


## Só no anfitrião. Devolve o encontro a disparar, ou "".
func roll(delta: float, car: Node3D, manned: bool) -> String:
	_cooldown -= delta
	if active != "" or not manned:
		_last = Vector3.INF
		return ""
	if _last != Vector3.INF:
		_metres += car.global_position.distance_to(_last)
	_last = car.global_position
	if trips < TRIPS - 1 or _metres < _goal or _cooldown > 0.0 or absf(car.speed) < 7.0:
		return ""
	var road := World.nearest_road(car.global_position)
	if road.distance > 4.0 or road.bridge:
		return ""
	if seen.size() >= KINDS.size():
		seen.clear()
	# Faróis só se apagam se estiverem acesos.
	var options := KINDS.filter(func(kind: String) -> bool: return not kind in seen and (kind != "lights_out" or car.lights_on))
	if options.is_empty():
		return ""
	var kind: String = options.pick_random()
	if kind in ["eyes", "crosser", "tall_beast"] and World.forest_at(car.global_position.x + 14.0, car.global_position.z + 14.0) < 0.2:
		return ""
	seen.append(kind)
	trips = 0
	_metres = 0.0
	_goal = randf_range(260.0, 900.0)
	_cooldown = 90.0
	return kind


func begin(kind: String, car: Node3D) -> void:
	finish()
	active = kind
	_car = car
	_clock = 0.0
	_stage = 0
	_way = -car.global_basis.z * Vector3(1, 0, 1)
	_way = _way.normalized()


func finish() -> void:
	for node in _props:
		if is_instance_valid(node):
			node.queue_free()
	_props.clear()
	if active in ["stall", "lights_out"] and _car != null:
		_car.haunt_engine(false)
		_car.haunt_lights(false)
	active = ""


func advance(delta: float) -> void:
	if active == "" or _car == null:
		return
	_clock += delta
	call("_" + active, delta)
	if _clock > 40.0:
		finish()


# --- Figuras ---------------------------------------------------------------------

func _man(at: Vector3, face: Vector3, mirror_only := false) -> Node3D:
	var holder := Node3D.new()
	add_child(holder)
	_props.append(holder)
	var body := HeroModel.load_model("characters/vengeful_ghost")
	if body != null and HeroModel.fit(body, PI / 2.0, Vector3.AXIS_Y, 1.88, Vector3.ZERO):
		holder.add_child(body)
		for found: Node in body.find_children("*", "Skeleton3D", true, false):
			for side: float in [-1.0, 1.0]:
				var prefix := "Left" if side < 0.0 else "Right"
				Seated.aim(holder, found as Skeleton3D, prefix + "Arm", prefix + "ForeArm", Vector3(side * 0.12, -1.0, 0.0))
				Seated.aim(holder, found as Skeleton3D, prefix + "ForeArm", prefix + "Hand", Vector3(side * 0.06, -1.0, 0.0))
		for piece: Node in body.find_children("*", "GeometryInstance3D", true, false):
			# No espelho ele é pálido; na pista, só silhueta.
			var skin := StandardMaterial3D.new()
			skin.albedo_color = Color("#9aa3a8") if mirror_only else Color("#0b0c0e")
			skin.roughness = 1.0
			if mirror_only:
				var own := (piece as MeshInstance3D).get_active_material(0) as BaseMaterial3D if piece is MeshInstance3D else null
				skin.albedo_texture = own.albedo_texture if own != null else null
				skin.emission_enabled = true
				skin.emission = Color("#3c4448")
			(piece as GeometryInstance3D).material_override = skin
			if mirror_only:
				(piece as GeometryInstance3D).layers = Dash.MIRROR_ONLY
				(piece as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.global_position = _ground(at)
	holder.global_basis = Basis.looking_at((face * Vector3(1, 0, 1)).normalized())
	return holder


func _ground(at: Vector3) -> Vector3:
	return Vector3(at.x, World.height_at(at.x, at.z), at.z)


## Ponto da estrada `metres` à frente do carro, e o rumo ali.
func _ahead(metres: float) -> Dictionary:
	var road := World.nearest_road(_car.global_position)
	var points: PackedVector3Array = World.roads[road.road].points
	var step := 1 if (road.along as Vector3).dot(-_car.global_basis.z) >= 0.0 else -1
	var i := clampi(int(road.index) + step * int(metres / 4.0), 1, points.size() - 2)
	var along := ((points[i + 1] - points[i - 1]) * Vector3(1, 0, 1)).normalized() * step
	return {"at": points[i], "along": along, "right": along.cross(Vector3.UP)}


func _gap(to: Vector3) -> float:
	return (_car.global_position - to).length()


func _passed(point: Vector3) -> bool:
	return (point - _car.global_position).dot(-_car.global_basis.z) < 0.0


# --- Vultos na pista ---------------------------------------------------------------

## Só existe no retrovisor: parado no acostamento, e a cada olhada um pouco mais perto.
func _mirror_man(_delta: float) -> void:
	if _stage == 0:
		var spot := _ahead(24.0)
		_spot = spot.at + spot.right * 4.4
		_man(_spot, -spot.along, true)
		_stage = 1
	elif _stage == 1 and _passed(_spot) and _gap(_spot) > 9.0:
		_props[0].global_basis = Basis.looking_at(((_car.global_position - _spot) * Vector3(1, 0, 1)).normalized())
		_clock = 0.0
		_stage = 2
	elif _stage == 2:
		# Anda atrás do carro sem se mexer, até sumir.
		var way := (_car.global_position - _props[0].global_position) * Vector3(1, 0, 1)
		if way.length() > 34.0:
			_props[0].global_position = _ground(_props[0].global_position + way.normalized() * (way.length() - 34.0))
		if way.length() > 1.0:
			_props[0].global_basis = Basis.looking_at(way.normalized())
		if _clock > 6.5 or absf(_car.speed) < 1.0:
			finish()


## Atravessa no limite do farol, sem pressa, e entra na mata.
func _crosser(delta: float) -> void:
	if _stage == 0:
		var spot := _ahead(64.0)
		_way = spot.right * (1.0 if randf() < 0.5 else -1.0)
		_spot = spot.at
		_man(spot.at - _way * 7.0, _way)
		_stage = 1
	elif _stage == 1:
		var man := _props[0]
		var step := man.global_position + _way * 1.75 * delta
		step.y = World.height_at(step.x, step.z) + 0.03 * absf(sin(_clock * 4.6))
		man.global_position = step
		man.rotation.z = sin(_clock * 4.6) * 0.035
		if _clock > 9.0 or _gap(man.global_position) < 17.0:
			finish()


# --- Mata que observa -----------------------------------------------------------------

## Pares de olhos entre as árvores, que viram para acompanhar o carro.
func _eyes(_delta: float) -> void:
	if _stage == 0:
		for i in range(6):
			var spot := _ahead(38.0 + i * 11.0)
			var side := -1.0 if i % 2 == 0 else 1.0
			var pair := Node3D.new()
			add_child(pair)
			_props.append(pair)
			var at := _ground(spot.at + spot.right * side * (13.0 + 2.5 * sin(i * 2.0)))
			pair.global_position = at + Vector3(0, 1.1 + 0.5 * (i % 3), 0)
			for x: float in [-0.055, 0.055]:
				var eye := MeshInstance3D.new()
				var ball := SphereMesh.new()
				ball.radius = 0.021
				ball.height = 0.042
				ball.radial_segments = 8
				ball.rings = 4
				eye.mesh = ball
				var glow := StandardMaterial3D.new()
				glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				glow.albedo_color = Color("#e8d28a")
				eye.material_override = glow
				eye.position.x = x
				pair.add_child(eye)
		_stage = 1
		return
	var left := 0
	for i in range(_props.size()):
		var pair := _props[i]
		var way := _car.global_position + Vector3(0, 1.2, 0) - pair.global_position
		pair.global_basis = Basis.looking_at(way.normalized())
		# Piscam fora de ritmo e se apagam quando o carro chega perto.
		var blink := fmod(_clock + i * 0.77, 3.1 + i * 0.3) < 0.12
		pair.visible = not blink and way.length() > 9.0 and way.length() < 95.0
		left += 0 if _passed(pair.global_position) and way.length() > 40.0 else 1
	if left == 0:
		finish()


## Um bicho grande parado na clareira. De perto, fica de pé em duas pernas.
func _tall_beast(delta: float) -> void:
	if _stage == 0:
		var spot := _ahead(78.0)
		_spot = _ground(spot.at + spot.right * 15.0)
		var beast := _beast()
		beast.global_position = _spot
		beast.global_basis = Basis.looking_at(-spot.along).scaled(Vector3.ONE * 1.3)
		_stage = 1
	var beast := _props[0]
	var near := _gap(_spot)
	if _stage == 1 and near < 44.0:
		_stage = 2
		_clock = 0.0
	elif _stage == 2:
		# Levanta devagar e segue o carro com a cabeça.
		var rise := smoothstep(0.0, 2.6, _clock)
		var trunk := beast.get_node("Trunk") as Node3D
		trunk.rotation.x = lerpf(0.0, 1.28, rise)
		trunk.position.y = lerpf(1.02, 1.15, rise)
		var head := beast.get_node("Trunk/Head") as Node3D
		head.rotation.x = lerpf(0.0, -1.15, rise)
		var way := (_car.global_position - beast.global_position) * Vector3(1, 0, 1)
		beast.global_basis = beast.global_basis.orthonormalized().slerp(Basis.looking_at(way.normalized()), 1.0 - exp(-1.2 * delta)).orthonormalized().scaled(Vector3.ONE * 1.3)
		if near < 13.0 or (_passed(_spot) and near > 30.0) or _clock > 14.0:
			finish()


## Corpo de cervo escuro, em peças; a silhueta basta na névoa.
func _beast() -> Node3D:
	var holder := Node3D.new()
	add_child(holder)
	_props.append(holder)
	holder.scale = Vector3.ONE * 1.3
	var hide := StandardMaterial3D.new()
	hide.albedo_color = Color("#15120f")
	hide.roughness = 1.0
	var limb := func(parent: Node3D, from: Vector3, to: Vector3, thick: float, thin: float) -> void:
		var node := MeshInstance3D.new()
		var tube := CylinderMesh.new()
		tube.bottom_radius = thick
		tube.top_radius = thin
		tube.height = from.distance_to(to) + minf(thick, thin)
		tube.radial_segments = 9
		node.mesh = tube
		node.material_override = hide
		parent.add_child(node)
		var up := (to - from).normalized()
		var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
		node.transform = Transform3D(Basis(side, up, side.cross(up)), from.lerp(to, 0.5))
	for x: float in [-0.17, 0.17]:
		limb.call(holder, Vector3(x, 1.05, 0.02), Vector3(x * 1.1, 0.58, 0.14), 0.12, 0.07)
		limb.call(holder, Vector3(x * 1.1, 0.58, 0.14), Vector3(x * 1.1, 0.0, 0.02), 0.055, 0.035)
	# O tronco gira no quadril: deitado é cervo, erguido é outra coisa.
	var trunk := Node3D.new()
	trunk.name = "Trunk"
	trunk.position = Vector3(0, 1.02, 0)
	holder.add_child(trunk)
	limb.call(trunk, Vector3(0, 0, 0.1), Vector3(0, 0.05, -1.15), 0.23, 0.27)
	for x: float in [-0.16, 0.16]:
		limb.call(trunk, Vector3(x, 0.0, -1.08), Vector3(x * 1.2, -0.48, -1.02), 0.09, 0.055)
		limb.call(trunk, Vector3(x * 1.2, -0.48, -1.02), Vector3(x * 1.2, -1.0, -1.08), 0.05, 0.03)
	limb.call(trunk, Vector3(0, 0.08, -1.1), Vector3(0, 0.48, -1.45), 0.15, 0.09)
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 0.5, -1.45)
	trunk.add_child(head)
	limb.call(head, Vector3(0, 0.02, 0.06), Vector3(0, -0.06, -0.34), 0.1, 0.05)
	for x: float in [-1.0, 1.0]:
		limb.call(head, Vector3(x * 0.05, 0.08, 0.02), Vector3(x * 0.24, 0.48, 0.1), 0.02, 0.012)
		limb.call(head, Vector3(x * 0.24, 0.48, 0.1), Vector3(x * 0.16, 0.8, -0.04), 0.013, 0.005)
		limb.call(head, Vector3(x * 0.17, 0.34, 0.07), Vector3(x * 0.32, 0.5, -0.12), 0.011, 0.004)
	return holder


# --- Carro que falha ------------------------------------------------------------------

## O motor engasga, morre e volta sozinho.
func _stall(_delta: float) -> void:
	if _stage == 0:
		_car.haunt_engine(true)
		_stage = 1
	elif _stage == 1 and _clock > 5.5:
		_car.haunt_engine(false)
		finish()


## Os faróis se apagam. Quando voltam, há alguém bem mais perto do que devia.
func _lights_out(_delta: float) -> void:
	if _stage == 0:
		_car.haunt_lights(true)
		_stage = 1
		_clock = 0.0
	elif _stage == 1 and _clock > 1.7:
		var spot := _ahead(24.0)
		_spot = spot.at + spot.right * 3.7
		_man(_spot, -spot.along)
		_car.haunt_lights(false)
		_stage = 2
		_clock = 0.0
	elif _stage == 2 and (_clock > 0.55 or _gap(_spot) < 8.0):
		_car.haunt_lights(true)
		_stage = 3
		_clock = 0.0
	elif _stage == 3 and _clock > 0.4:
		finish()


# --- Rádio e estrada estranhos -----------------------------------------------------------

func _radio_name(_delta: float) -> void:
	if _stage == 0:
		radio_ghost.emit(6.0)
		_stage = 1
	elif _clock > 7.0:
		finish()


## A placa que acabou de passar está de novo logo adiante, e outra vez.
func _same_sign(_delta: float) -> void:
	if _stage == 0:
		if signs != null:
			var rows: Array[String] = ["VALE DE ALKOR", "↑ " + _nearest_name() + "  1,0 km"]
			for i in range(2):
				var spot := _ahead(70.0 + i * 85.0)
				_props.append(signs.plate(spot.at + spot.right * 5.4, spot.along, rows))
			_spot = _props[1].global_position
		_stage = 1
	elif _stage == 1 and (signs == null or (_passed(_spot) and _gap(_spot) > 70.0)):
		finish()


func _nearest_name() -> String:
	var best := ""
	var far := INF
	for place: Dictionary in World.layout.places:
		var d := Vector2(place.center[0] - _car.global_position.x, place.center[1] - _car.global_position.z).length()
		if d < far:
			far = d
			best = place.name
	return best
