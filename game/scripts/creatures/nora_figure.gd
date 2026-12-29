extends Node3D

## Nora Sarmento: morador MakeHuman (CC0), sem o casaco vermelho, que ficou na mina. Anda no mesmo
## esqueleto dos moradores e, nas cenas, senta no banco de trás enrolada num
## cobertor. Gerado por `tools/gerar_moradores.py ... vale`.

const HeroModel := preload("res://scripts/hero_model.gd")
const Rig := preload("res://scripts/creatures/townsfolk_rig.gd")
const Seated := preload("res://scripts/cinematics/seated_hunter.gd")
const HEIGHT := 1.68

var _rig: Rig
var _last := Vector3.ZERO


static func load_body() -> Node3D:
	var model := HeroModel.load_model("townsfolk/nora")
	if model != null and not HeroModel.fit(model, PI, Vector3.AXIS_Y, HEIGHT, Vector3.ZERO):
		model.free()
		return null
	return model


func _ready() -> void:
	var model := load_body()
	if model == null:
		return
	add_child(model)
	_rig = Rig.new()
	if not _rig.bind(model, self, 3):
		_rig = null
	_last = position


func _process(delta: float) -> void:
	if _rig == null or delta <= 0.0:
		return
	var moved := Vector2(position.x - _last.x, position.z - _last.z).length()
	_last = position
	_rig.animate(delta, minf(moved / delta, 3.0))


## Sentada em `car` com o quadril em `hips_at`, de frente para -Z.
static func seated(car: Node3D, hips_at: Vector3) -> Node3D:
	var holder := Node3D.new()
	car.add_child(holder)
	var model := load_body()
	if model == null:
		return holder
	holder.add_child(model)
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return holder
	var skeleton := found[0] as Skeleton3D
	for side: float in [-1.0, 1.0]:
		var limb := "Left" if side < 0.0 else "Right"
		Seated.aim(car, skeleton, limb + "UpLeg", limb + "Leg", Vector3(side * 0.08, -0.1, -1.0))
		Seated.aim(car, skeleton, limb + "Leg", limb + "Foot", Vector3(0, -1.0, -0.25))
		Seated.aim(car, skeleton, limb + "Arm", limb + "ForeArm", Vector3(side * 0.12, -1.0, -0.2))
		Seated.aim(car, skeleton, limb + "ForeArm", limb + "Hand", Vector3(-side * 0.8, -0.45, -0.3))
	Seated.aim(car, skeleton, "Neck", "Head", Vector3(0.05, 1.0, -0.22))
	var hips := Seated.bone(skeleton, "Hips")
	if hips >= 0:
		holder.position += hips_at - Seated.at_car(car, skeleton, hips)
	return holder


## Pano em anéis: cada anel é [altura, meia-largura, fundo atrás, fundo à frente].
static func cloth(rings: Array, color: Color, fold: float) -> MeshInstance3D:
	const AROUND := 40
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: Array in rings:
		for i in range(AROUND + 1):
			var angle := TAU * i / AROUND
			var wrinkle := 1.0 + fold * sin(angle * 9.0 + float(ring[0]) * 11.0) + fold * 0.6 * sin(angle * 4.0 - float(ring[0]) * 23.0)
			var depth: float = ring[3] if cos(angle) < 0.0 else ring[2]
			tool.add_vertex(Vector3(sin(angle) * float(ring[1]), float(ring[0]), cos(angle) * depth) * Vector3(wrinkle, 1.0, wrinkle))
	for r in range(rings.size() - 1):
		for i in range(AROUND):
			var a := r * (AROUND + 1) + i
			var b := a + AROUND + 1
			for index: int in [a, b, a + 1, a + 1, b, b + 1]:
				tool.add_index(index)
	tool.generate_normals()
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.96
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var weave := "res://assets/textures/equipment/fabric_normal.jpg"
	if ResourceLoader.exists(weave):
		material.normal_enabled = true
		material.normal_texture = load(weave)
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE * 4.0
	var node := MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = material
	return node


## Cobertor de lã nos ombros e no colo; a origem é o quadril de quem senta.
static func blanket() -> MeshInstance3D:
	return cloth([[-0.12, 0.33, 0.24, 0.5], [0.06, 0.31, 0.22, 0.46], [0.16, 0.26, 0.2, 0.28], [0.32, 0.26, 0.19, 0.22],
		[0.43, 0.25, 0.17, 0.2], [0.5, 0.17, 0.13, 0.15], [0.54, 0.09, 0.09, 0.09]], Color("#59604f"), 0.05)


## O casaco vermelho largado no banco.
static func coat() -> Node3D:
	var node := Node3D.new()
	var body := cloth([[0.0, 0.27, 0.2, 0.2], [0.05, 0.3, 0.23, 0.22], [0.1, 0.24, 0.17, 0.16], [0.12, 0.02, 0.02, 0.02]], Color("#6e1f1b"), 0.14)
	node.add_child(body)
	for side: float in [-1.0, 1.0]:
		var sleeve := cloth([[0.0, 0.055, 0.04, 0.04], [0.25, 0.07, 0.05, 0.05], [0.44, 0.045, 0.03, 0.03]], Color("#661c18"), 0.12)
		sleeve.rotation = Vector3(PI / 2.0, side * 0.7, 0)
		sleeve.position = Vector3(side * 0.2, 0.05, -0.02)
		node.add_child(sleeve)
	return node
