## Rastro lido no chão: pegadas, galhos partidos, sangue e tufos. De cima quase
## não se vê; a luz rasante da lanterna faz sombra na borda e mostra a direção.
extends Node3D

const SEEN_AT := 9.0
const FAINT := 0.3

var hunters: Dictionary = {}
var _signs: Array[Dictionary] = []


## kind: "print", "paw", "blood", "branch" ou "tuft". `yaw` é a direção.
func add(kind: String, at: Vector3, yaw: float) -> void:
	var root := Node3D.new()
	root.position = at
	root.rotation.y = yaw
	add_child(root)
	var soil: StandardMaterial3D = null
	var rim: StandardMaterial3D = null
	match kind:
		"print", "paw":
			soil = _paint(Color("#0b0d08"), true)
			rim = _paint(Color("#a08a64"), true)
			var long := 0.17 if kind == "print" else 0.05
			_disc(root, Vector3(0, 0.012, 0), Vector2(long * 0.42, long), soil)
			_disc(root, Vector3(0, 0.008, 0.012), Vector2(long * 0.52, long * 1.12), rim)
			if kind == "print":
				_disc(root, Vector3(0, 0.014, long * 0.75), Vector2(0.05, 0.045), soil)
			else:
				for i in range(3):
					_disc(root, Vector3((i - 1) * 0.03, 0.012, -0.07), Vector2(0.012, 0.016), soil)
		"blood":
			soil = _paint(Color("#3a0d0b"), true)
			for i in range(4):
				_disc(root, Vector3(sin(i * 2.1) * 0.1, 0.01, cos(i * 1.7) * 0.14), Vector2(0.03, 0.05) * (1.0 - i * 0.15), soil)
		"branch":
			var bark := _paint(Color("#6f5536"))
			for i in range(2):
				var twig := CylinderMesh.new()
				twig.top_radius = 0.008
				twig.bottom_radius = 0.016
				twig.height = 0.5
				var node := _mesh(root, twig, Vector3(0, 0.85 - i * 0.12, i * 0.28 - 0.1), bark)
				node.rotation = Vector3(1.35 - i * 1.0, 0, 0.2)
		"tuft":
			var hair := _paint(Color("#4a4038"))
			for i in range(5):
				var strand := BoxMesh.new()
				strand.size = Vector3(0.004, 0.07, 0.004)
				_mesh(root, strand, Vector3(i * 0.008, 0.62, 0), hair).rotation.z = 0.5 * i
	_signs.append({"node": root, "soil": soil, "rim": rim})


## Quanto a marca se destaca para uma luz em `eye` olhando em `direction`.
static func relief(at: Vector3, eye: Vector3, direction: Vector3) -> float:
	var offset := at - eye
	var distance := offset.length()
	if distance > SEEN_AT or distance < 0.05 or direction.dot(offset / distance) < 0.87:
		return 0.0
	var graze := 1.0 - absf(offset.y / distance)
	return smoothstep(0.35, 0.85, graze) * (1.0 - distance / SEEN_AT * 0.5)


func _process(delta: float) -> void:
	for entry in _signs:
		if entry.soil == null:
			continue
		var best := 0.0
		var at: Vector3 = entry.node.global_position
		for hunter: Node3D in hunters.values():
			if hunter.get(&"lamp").visible:
				best = maxf(best, relief(at, hunter.get(&"head").global_position, -hunter.get(&"head").global_basis.z))
		var soil: StandardMaterial3D = entry.soil
		soil.albedo_color.a = move_toward(soil.albedo_color.a, FAINT + best * (0.95 - FAINT), delta * 2.0)
		if entry.rim != null:
			entry.rim.albedo_color.a = move_toward(entry.rim.albedo_color.a, best * 0.8, delta * 2.0)


func _disc(parent: Node3D, at: Vector3, half: Vector2, material: Material) -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.002
	disc.radial_segments = 18
	disc.rings = 0
	_mesh(parent, disc, at, material).scale = Vector3(half.x, 1.0, half.y)


func _mesh(parent: Node3D, mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func _paint(color: Color, clear := false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	if clear:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color.a = FAINT
	return material
