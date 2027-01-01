## Encolhe as salas de Porto Amaro tirando faixas vazias entre os móveis. Os arquivos do caso
## escrevem as posições no molde (o tamanho em port_map.gd, BUILDINGS); aqui elas viram a posição
## real. Assim móvel, pista, rota da noite e cenário andam juntos. Nenhuma faixa passa por um móvel.
## Em x, o que se tira à esquerda é igual ao da direita: a porta continua no meio.
extends "res://scripts/world/builder.gd"

## Prédio -> [faixas em x, faixas em z], no molde.
const CUTS := {
	"lanchonete": [[[-2.9, -1.6], [2.4, 3.7]], [[-4.4, -2.9], [0.0, 1.2], [4.6, 5.4]]],
	"farmacia": [[[-4.2, -3.1], [3.1, 4.2]], [[-3.9, -2.4], [0.4, 1.9]]],
	"delegacia": [[[-3.7, -2.9], [-2.5, -1.9], [1.45, 1.7], [2.55, 3.7]], [[-3.3, -1.9], [3.3, 4.9]]],
	"jonas": [[[-4.1, -2.5], [1.5, 3.1]], [[-3.3, -1.95], [0.7, 1.6], [3.9, 4.4]]],
	"nico": [[[-1.75, -1.05], [2.85, 3.55]], [[-1.6, -1.05], [-0.35, 0.1]]],
	"cinema": [[[-7.3, -5.9], [6.2, 7.6]], [[-1.4, 0.1], [10.7, 11.3]]],
	"studio": [[[-6.85, -6.2], [4.9, 5.25], [5.9, 6.2]], [[5.4, 7.2]]],
	"icehouse": [[[-8.5, -7.3], [-3.7, -3.4], [3.6, 3.9], [7.5, 8.7]], [[-3.6, -3.0], [-1.9, -0.5], [0.8, 3.7], [7.2, 8.2], [11.9, 13.2]]],
	"galpao": [[[-2.1, -1.45], [1.4, 2.05]], [[1.9, 4.4]]],
}

var id := ""
var mold := Vector3.ZERO
## Ligado, as peças chegam em medidas do molde; desligado, em medidas reais.
var on := false


static func real(building: String, size: Vector3) -> Vector3:
	if not CUTS.has(building):
		return size
	return size - Vector3(_cut(CUTS[building][0], INF), 0, _cut(CUTS[building][1], INF))


static func place(building: String, size: Vector3, at: Vector3) -> Vector3:
	if not CUTS.has(building):
		return at
	return Vector3(_slide(CUTS[building][0], at.x), at.y, _slide(CUTS[building][1], at.z))


## Quanto se tirou antes de `v`.
static func _cut(strips: Array, v: float) -> float:
	var gone := 0.0
	for strip: Array in strips:
		gone += clampf(v - float(strip[0]), 0.0, float(strip[1]) - float(strip[0]))
	return gone


static func _slide(strips: Array, v: float) -> float:
	return v - _cut(strips, v) + _cut(strips, INF) * 0.5


func fit(at: Vector3) -> Vector3:
	return place(id, mold, at) if on else at


## Um móvel que atravessa uma faixa inteira encurta; os outros só mudam de lugar.
func _span(strips: Array, at: float, long: float) -> Array:
	var low := at - long * 0.5
	var high := at + long * 0.5
	for strip: Array in strips:
		if low <= strip[0] and high >= strip[1]:
			var a := _slide(strips, low)
			var b := _slide(strips, high)
			return [(a + b) * 0.5, b - a]
	return [_slide(strips, at), long]


func _trim(size: Vector3, at: Vector3) -> Array:
	if not on or not CUTS.has(id):
		return [size, at]
	var x := _span(CUTS[id][0], at.x, size.x)
	var z := _span(CUTS[id][1], at.z, size.z)
	return [Vector3(x[1], size.y, z[1]), Vector3(x[0], at.y, z[0])]


## Roda `work` já em medidas reais.
func _raw(work: Callable) -> Variant:
	var before := on
	on = false
	var made: Variant = work.call()
	on = before
	return made


func add(mesh: Mesh, pose: Transform3D, skin: String) -> void:
	if on:
		# Cortina e pano trazem a posição nos vértices.
		var middle := pose * mesh.get_aabb().get_center() if pose == Transform3D.IDENTITY else pose.origin
		pose.origin += fit(middle) - middle
	super(mesh, pose, skin)


func box(size: Vector3, at: Vector3, skin: String, solid := true, turn := Vector3.ZERO) -> void:
	var now := _trim(size, at) if turn == Vector3.ZERO else [size, fit(at)]
	_raw(func() -> void: super.box(now[0], now[1], skin, solid, turn))


func tube(radius: float, height: float, at: Vector3, skin: String, solid := false, turn := Vector3.ZERO, top := -1.0, sides := 14) -> void:
	var spot := fit(at)
	_raw(func() -> void: super.tube(radius, height, spot, skin, solid, turn, top, sides))


func block(size: Vector3, pose: Transform3D) -> void:
	var now := _trim(size, pose.origin) if pose.basis.is_equal_approx(Basis.IDENTITY) else [size, fit(pose.origin)]
	super(now[0], Transform3D(pose.basis, now[1]))


func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, skin: String) -> void:
	var p := [fit(a), fit(b), fit(c), fit(d)]
	_raw(func() -> void: super.quad(p[0], p[1], p[2], p[3], skin))


func wall(length: float, height: float, pose: Transform3D, skin: String, holes: Array = [], thick := 0.16) -> void:
	if not on:
		super(length, height, pose, skin, holes, thick)
		return
	var along := pose.basis.x
	var a := fit(pose.origin - along * length * 0.5)
	var b := fit(pose.origin + along * length * 0.5)
	var middle := (a + b) * 0.5
	var cuts: Array = holes.map(func(hole: Dictionary) -> Dictionary:
		return hole.merged({"x": (fit(pose.origin + along * float(hole.x)) - middle).dot(along)}, true))
	_raw(func() -> void: super.wall(a.distance_to(b), height, Transform3D(pose.basis, middle), skin, cuts, thick))


func prop(asset: String, at: Vector3, yaw := 0.0, size := 0.0, solid := Vector3.ZERO) -> Node3D:
	var spot := fit(at)
	return _raw(func() -> Node3D: return super.prop(asset, spot, yaw, size, solid))


func lamp(at: Vector3, color := Color("#ffb566"), energy := 2.2, wide := 9.0) -> OmniLight3D:
	return super(fit(at), color, energy, wide)


func text(value: String, at: Vector3, yaw := 0.0, size := 64, color := Color("#ece7d6"), pixel := 0.005) -> Label3D:
	return super(value, fit(at), yaw, size, color, pixel)
