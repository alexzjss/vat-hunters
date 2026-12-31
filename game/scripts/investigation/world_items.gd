## O que a investigação põe no mundo: itens largados, armadilhas armadas, a
## lanterna ultravioleta acesa no chão e o gravador rodando.
extends Node3D

const Backpack := preload("res://scripts/investigation/backpack.gd")
const BagModel := preload("res://scripts/investigation/bag_model.gd")
const ItemAudio := preload("res://scripts/item_audio.gd")
const ItemProps := preload("res://scripts/item_props.gd")
const Materials := preload("res://scripts/investigation/materials.gd")

var inv: Node
var _dropped: Dictionary = {}
var _traps: Array[Node3D] = []
var _drawn_traps: Array = []
var _uv: SpotLight3D
var _tape_light: OmniLight3D


func _ready() -> void:
	_uv = SpotLight3D.new()
	_uv.light_color = Color("#7d58ff")
	_uv.light_energy = 2.9
	_uv.spot_range = 6.0
	_uv.spot_angle = 30.0
	_uv.hide()
	add_child(_uv)
	_tape_light = OmniLight3D.new()
	_tape_light.light_color = Color("#ff3b2a")
	_tape_light.light_energy = 0.5
	_tape_light.omni_range = 0.8
	_tape_light.hide()
	add_child(_tape_light)


func refresh() -> void:
	for item: String in _dropped.keys():
		if not inv.dropped.has(item):
			_dropped[item].queue_free()
			_dropped.erase(item)
	for item: String in inv.dropped:
		if not _dropped.has(item):
			var node := BagModel.flat(item, Vector2(0.42, 0.3))
			var holder := Node3D.new()
			holder.add_child(node)
			holder.rotation.y = float(hash(item) % 628) / 100.0
			add_child(holder)
			_dropped[item] = holder
		_dropped[item].position = inv.dropped[item]
	if inv.vigil.traps != _drawn_traps:
		_drawn_traps = inv.vigil.traps.duplicate(true)
		for node in _traps:
			node.queue_free()
		_traps.clear()
		for trap: Dictionary in _drawn_traps:
			_traps.append(_trap(trap))


func _process(_delta: float) -> void:
	if inv == null:
		return
	_uv.visible = not inv.ultraviolet.beam.is_empty()
	if _uv.visible:
		var beam: Array = inv.ultraviolet.beam
		_uv.look_at_from_position(beam[0], beam[0] + beam[1])
	_tape_light.visible = inv.recorder.left > 0.0 and inv.recorder.holder == 0 and Time.get_ticks_msec() % 1000 < 500
	_tape_light.position = inv.recorder.at + Vector3.UP * 0.15


func _trap(trap: Dictionary) -> Node3D:
	var root := Node3D.new()
	root.position = trap.at
	root.rotation.y = trap.yaw
	add_child(root)
	match trap.kind:
		"flour":
			var patch := _part(root, _spill(int(absf(trap.at.x * 31.0 + trap.at.z * 17.0))), Vector3(0, 0.012, 0), Color("#d6cdb8"))
			patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if trap.tripped:
				for i in range(2):
					_footprint(root, Vector3(-0.1 + i * 0.2, 0.013, 0.18 - i * 0.36))
		"bell", "thread":
			var high := 0.62 if trap.kind == "thread" else 0.3
			var bark := Materials.pbr("bark", Color("#a08a70"), 5.0)
			for side: float in [-1.0, 1.0]:
				var stake := CylinderMesh.new()
				stake.top_radius = 0.010
				stake.bottom_radius = 0.016
				stake.height = high + 0.12
				var pole := _part(root, stake, Vector3(side * 0.6, stake.height * 0.5, 0), Color.WHITE)
				pole.material_override = bark
				pole.rotation.z = side * 0.06
			var red := Color("#7a2622")
			var cut: bool = trap.tripped and trap.kind == "thread"
			if cut:
				# Partido: as duas pontas pendem das estacas.
				for side: float in [-1.0, 1.0]:
					_thread(root, Vector3(side * 0.6, high, 0), Vector3(side * 0.34, 0.02, 0.10 * side), 0.18, red)
			else:
				_thread(root, Vector3(-0.6, high, 0), Vector3(0.6, high, 0), 0.03, red)
			if trap.kind == "bell":
				var bell := ItemProps.brass_bell()
				bell.position = Vector3(0.05, high - 0.085, 0)
				bell.rotation.z = 0.5 if trap.tripped else 0.0
				root.add_child(bell)
	return root


## Farinha jogada: mancha de borda irregular.
static func _spill(seed_value: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var build := SurfaceTool.new()
	build.begin(Mesh.PRIMITIVE_TRIANGLES)
	build.set_normal(Vector3.UP)
	var blobs: Array[Vector3] = [Vector3(0, 0, 0.5)]
	for i in range(16):
		var way := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(0.45, 0.85)
		blobs.append(Vector3(way.x, way.y, rng.randf_range(0.015, 0.09)))
	for blob in blobs:
		var phase := rng.randf() * TAU
		var center := Vector3(blob.x, 0, blob.y)
		var last := Vector3.ZERO
		for i in range(41):
			var angle := TAU * (i % 40) / 40.0
			var radius := blob.z * (1.0 + 0.13 * sin(angle * 3.0 + phase) + 0.07 * sin(angle * 8.0 + phase * 2.0) + 0.04 * sin(angle * 17.0))
			var next := center + Vector3(cos(angle), 0, sin(angle)) * radius
			if i > 0:
				for corner: Vector3 in [center, last, next]:
					build.set_normal(Vector3.UP)
					build.add_vertex(corner)
			last = next
	return build.commit()


## Fio com barriga, em segmentos finos.
func _thread(parent: Node3D, from: Vector3, to: Vector3, sag: float, color: Color) -> void:
	var last := from
	for i in range(1, 9):
		var t := i / 8.0
		var next := from.lerp(to, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		var line := BoxMesh.new()
		line.size = Vector3(0.0035, 0.0035, last.distance_to(next) + 0.001)
		var piece := _part(parent, line, (last + next) * 0.5, color)
		if not (next - last).normalized().abs().is_equal_approx(Vector3.UP):
			piece.basis = Basis.looking_at(next - last)
		last = next


func _footprint(parent: Node3D, at: Vector3) -> void:
	var sole := SphereMesh.new()
	sole.radius = 0.05
	sole.height = 0.1
	_part(parent, sole, at, Color("#6f675a")).scale = Vector3(0.9, 0.06, 2.4)


func _part(parent: Node3D, mesh: Mesh, at: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	node.material_override = material
	parent.add_child(node)
	return node


func ring_bell(at: Vector3) -> void:
	ItemAudio.play_at(self, "vigil_bell", at, 4.0, 60.0)
