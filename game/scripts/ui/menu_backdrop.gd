extends SubViewportContainer

## Cena viva atrás do menu: o Maverick numa estrada sem fim ao entardecer.
## O carro fica na origem e o mundo corre na direção dele, em camadas.

const Farm := preload("res://scripts/farm.gd")
const Forest := preload("res://scripts/farm_forest.gd")
const Atmosphere := preload("res://scripts/farm_atmosphere.gd")
const HeroModel := preload("res://scripts/hero_model.gd")
const Audio := preload("res://scripts/case_audio.gd")
const PineNeedles := preload("res://shaders/pine_needles.gdshader")
const Sky3D := preload("res://shaders/menu_sky.gdshader")
const RoadShader := preload("res://shaders/menu_road.gdshader")
const GroundShader := preload("res://shaders/menu_ground.gdshader")
const RidgeShader := preload("res://shaders/menu_ridge.gdshader")
const GrassShader := preload("res://shaders/menu_grass.gdshader")

const SPEED := 21.0
const CAR_AT := Vector3(1.75, 0.0, 0.0)
## Traseira baixa: o carro fica à direita e sobra a esquerda para as placas.
const EYE := Vector3(-0.35, 1.55, 7.6)
const LOOK := Vector3(-0.15, 1.2, -4.0)
## Ângulos do modo de espera (olho, alvo).
const TOUR := [
	[Vector3(-3.6, 0.75, 1.2), Vector3(1.6, 0.85, -0.6)],
	[Vector3(3.9, 0.5, -4.6), Vector3(1.4, 0.8, 0.0)],
	[Vector3(-6.5, 4.6, 12.0), Vector3(1.0, 0.6, -10.0)],
	[Vector3(1.75, 1.75, 3.6), Vector3(1.6, 1.15, -6.0)],
]
const TOUR_SHOT := 9.0
const BELT := 64.0
const SIGNS := ["FAZENDA VALE FRIO  12", "VALE DA SERRARIA  48", "VALE DA REPRESA  63", "VALE DO MOTEL  90"]

var touring := false
var still := false

var _camera: Camera3D
var _car: Node3D
var _passenger_head := -1
var _passenger: Skeleton3D
var _head_rest: Quaternion
var _lighter: OmniLight3D
var _scrolled: Array[ShaderMaterial] = []
var _belts: Array[Dictionary] = []
var _ridges: Array[Dictionary] = []
var _travel := 0.0
var _clock := 0.0
var _tour_clock := 0.0


func _ready() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var view := SubViewport.new()
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_2X
	add_child(view)
	var world := Node3D.new()
	view.add_child(world)
	_build_air(world)
	_build_ground(world)
	_build_ridges(world)
	_build_trees(world)
	_build_roadside(world)
	_build_signs(world)
	_build_car(world)
	_build_sound()
	_camera = Camera3D.new()
	_camera.fov = 50.0
	_camera.far = 700.0
	world.add_child(_camera)
	_camera.look_at_from_position(EYE, LOOK)
	_camera.make_current()


func set_touring(value: bool) -> void:
	touring = value
	_tour_clock = 0.0


func _process(delta: float) -> void:
	_clock += delta
	_travel += delta * (SPEED * (0.0 if still else 1.0))
	for material in _scrolled:
		material.set_shader_parameter("travel", _travel)
	for ridge: Dictionary in _ridges:
		(ridge.material as ShaderMaterial).set_shader_parameter("travel", _travel / SPEED * float(ridge.speed))
	for belt: Dictionary in _belts:
		(belt.node as Node3D).position.z = float(belt.offset) + fposmod(_travel, float(belt.length))
	_car.position = CAR_AT + Vector3(sin(_clock * 0.53) * 0.07, sin(_clock * 17.0) * 0.004 + sin(_clock * 5.1) * 0.006, 0)
	_car.rotation = Vector3(sin(_clock * 3.3) * 0.002, sin(_clock * 0.53 + 1.4) * 0.008, sin(_clock * 2.3) * 0.004)
	_animate_hunters()
	_move_camera(delta)


func _move_camera(delta: float) -> void:
	if not touring:
		var drift := Vector3(sin(_clock * 0.13) * 0.22, sin(_clock * 0.21) * 0.07, sin(_clock * 0.09) * 0.25)
		_camera.look_at_from_position(EYE + drift, LOOK)
		return
	_tour_clock += delta
	var shot: Array = TOUR[int(_tour_clock / TOUR_SHOT) % TOUR.size()]
	var k := fmod(_tour_clock, TOUR_SHOT) / TOUR_SHOT
	_camera.look_at_from_position(shot[0] + Vector3(0.6, 0.12, -0.5) * (k - 0.5), shot[1])


func _animate_hunters() -> void:
	# A cada tanto o carona olha para o irmão; mais raro, acende o isqueiro.
	if _passenger != null and _passenger_head >= 0:
		var turn := smoothstep(0.0, 0.8, fmod(_clock, 13.0) - 4.0) - smoothstep(0.0, 0.8, fmod(_clock, 13.0) - 7.5)
		_passenger.set_bone_pose_rotation(_passenger_head, _head_rest * Quaternion(Vector3.UP, 0.7 * turn))
	var spark := fmod(_clock, 19.0)
	_lighter.light_energy = (0.9 + 0.2 * sin(_clock * 31.0)) if spark > 9.0 and spark < 11.2 else 0.0


func _build_air(world: Node3D) -> void:
	var sky_material := ShaderMaterial.new()
	sky_material.shader = Sky3D
	var sky := Sky.new()
	sky.sky_material = sky_material
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#7a6a86")
	environment.ambient_light_energy = 0.75
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color("#8a4a3a")
	environment.fog_depth_begin = 35.0
	environment.fog_depth_end = 240.0
	environment.fog_density = 0.85
	environment.fog_sky_affect = 0.0
	environment.glow_enabled = true
	environment.glow_intensity = 0.45
	environment.glow_bloom = 0.04
	if Atmosphere.forward_effects():
		environment.volumetric_fog_enabled = true
		environment.volumetric_fog_density = 0.008
		environment.volumetric_fog_albedo = Color("#c08a6a")
		environment.volumetric_fog_length = 60.0
		environment.volumetric_fog_sky_affect = 0.0
	var air := WorldEnvironment.new()
	air.environment = environment
	world.add_child(air)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#ff9a4d")
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = 0.08
	sun.shadow_normal_bias = 2.0
	world.add_child(sun)
	sun.look_at_from_position(Vector3(-0.55, 0.22, -0.8) * 20.0, Vector3.ZERO)
	var fill := DirectionalLight3D.new()
	fill.light_color = Color("#6f7fb8")
	fill.light_energy = 0.45
	world.add_child(fill)
	fill.look_at_from_position(Vector3(0.5, 0.5, 0.7) * 20.0, Vector3.ZERO)


func _shader(shader: Shader, parameters := {}) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	for key: String in parameters:
		material.set_shader_parameter(key, parameters[key])
	return material


func _plane(world: Node3D, size: Vector2, at: Vector3, material: Material) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = material
	world.add_child(node)


func _build_ground(world: Node3D) -> void:
	var source := Farm.new()
	var soil: StandardMaterial3D = source._material(Color.WHITE, "forest_floor")
	source.free()
	var ground := _shader(GroundShader, {"albedo": soil.albedo_texture})
	var road := _shader(RoadShader)
	_scrolled.append(ground)
	_scrolled.append(road)
	_plane(world, Vector2(500, 420), Vector3(0, -0.02, -170), ground)
	_plane(world, Vector2(7.4, 420), Vector3(0, 0, -170), road)


func _build_ridges(world: Node3D) -> void:
	for layer: Array in [[-330.0, 52.0, 0.016, "#4a2740", 1.4], [-260.0, 26.0, 0.034, "#2a1826", 3.2]]:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		const STEPS := 160
		for i in range(STEPS):
			var a := -420.0 + 840.0 * i / STEPS
			var b := -420.0 + 840.0 * (i + 1) / STEPS
			for point: Vector2 in [Vector2(a, -2), Vector2(a, 1), Vector2(b, 1), Vector2(a, -2), Vector2(b, 1), Vector2(b, -2)]:
				tool.add_vertex(Vector3(point.x, point.y, 0))
		var material := _shader(RidgeShader, {"tint": Color(layer[3]), "height": layer[1], "grain": layer[2]})
		var ridge := MeshInstance3D.new()
		ridge.mesh = tool.commit()
		ridge.material_override = material
		ridge.position.z = layer[0]
		ridge.extra_cull_margin = 100.0
		world.add_child(ridge)
		_ridges.append({"material": material, "speed": float(layer[4])})


## Repete um trecho de BELT metros à frente e atrás da câmera.
func _belt(world: Node3D, build: Callable, length := BELT, ahead := 4) -> void:
	for k in range(-1, ahead):
		var node := Node3D.new()
		world.add_child(node)
		build.call(node)
		_belts.append({"node": node, "offset": -length * k - length, "length": length})


func _multi(mesh: Mesh, transforms: Array) -> MultiMesh:
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.mesh = mesh
	instances.instance_count = transforms.size()
	for i in range(transforms.size()):
		instances.set_instance_transform(i, transforms[i])
	return instances


func _add_multi(parent: Node3D, instances: MultiMesh, shadows := true) -> void:
	var node := MultiMeshInstance3D.new()
	node.multimesh = instances
	if not shadows:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)


func _build_trees(world: Node3D) -> void:
	var source := Farm.new()
	var bark: StandardMaterial3D = source._material(Color("#675750"), "bark")
	source.free()
	var needles := ShaderMaterial.new()
	needles.shader = PineNeedles
	var forest := Forest.new()
	forest.rng.seed = 4113
	var rng := RandomNumberGenerator.new()
	rng.seed = 1747
	var batches: Array[Array] = [[], [], [], []]
	for side: float in [-1.0, 1.0]:
		var z := 0.0
		while z < BELT:
			for row in range(3):
				# À esquerda a mata é mais rala, para o sol e a serra aparecerem.
				if side < 0.0 and rng.randf() < 0.45:
					continue
				var x := side * (8.0 + row * 7.5 + rng.randf_range(0.0, 5.0) + (3.0 if side < 0.0 else 0.0))
				var height := rng.randf_range(6.5, 13.0)
				var basis := Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * height)
				batches[rng.randi() % 4].append(Transform3D(basis, Vector3(x, -0.05, z + rng.randf_range(-1.8, 1.8))))
			z += rng.randf_range(4.2, 6.4)
	var trees: Array[MultiMesh] = []
	for kind in range(4):
		trees.append(_multi(forest._tree(bark, needles, kind), batches[kind]))
	forest.free()
	_belt(world, func(node: Node3D) -> void:
		for instances in trees:
			_add_multi(node, instances))


func _build_roadside(world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 88
	var tuft := QuadMesh.new()
	tuft.size = Vector2(0.9, 0.55)
	tuft.center_offset = Vector3(0, 0.27, 0)
	tuft.material = _shader(GrassShader)
	var tufts: Array = []
	for i in range(520):
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var basis := Basis(Vector3.UP, rng.randf_range(-0.9, 0.9)).scaled(Vector3.ONE * rng.randf_range(0.6, 1.4))
		tufts.append(Transform3D(basis, Vector3(side * (4.5 + pow(rng.randf(), 1.6) * 7.0), -0.03, rng.randf() * BELT)))
	var grass := _multi(tuft, tufts)
	var wood := _flat(Color("#2b1c12"), 0.95)
	var wire := _flat(Color("#0c0a0a"), 0.6)
	var steel := _flat(Color("#8a8580"), 0.35, 0.7)
	var amber := _flat(Color("#ffb347"), 0.3)
	amber.emission_enabled = true
	amber.emission = Color("#ff8a1e")
	amber.emission_energy_multiplier = 1.4
	_belt(world, func(node: Node3D) -> void:
		_add_multi(node, grass, false)
		for i in range(2):
			var z := i * BELT * 0.5
			_box(node, Vector3(0.24, 8.6, 0.24), Vector3(-6.4, 4.3, z), wood)
			_box(node, Vector3(1.9, 0.14, 0.14), Vector3(-6.4, 8.0, z), wood)
			for x: float in [-7.2, -5.6]:
				_box(node, Vector3(0.025, 0.025, BELT * 0.5), Vector3(x, 8.1, z + BELT * 0.25), wire)
		for i in range(16):
			var z := i * BELT / 16.0
			_box(node, Vector3(0.09, 0.75, 0.09), Vector3(4.55, 0.37, z), steel)
			_box(node, Vector3(0.05, 0.1, 0.02), Vector3(4.55, 0.66, z + 0.06), amber))


func _flat(color: Color, roughness: float, metallic := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = material
	parent.add_child(node)


func _build_signs(world: Node3D) -> void:
	var green := _flat(Color("#14513a"), 0.45)
	var white := _flat(Color("#d8d8cc"), 0.45)
	var steel := _flat(Color("#6c6862"), 0.4, 0.6)
	# Uma placa a cada 150 m, com os destinos em rodízio.
	const GAP := 150.0
	for i in range(SIGNS.size()):
		var node := Node3D.new()
		world.add_child(node)
		var holder := Node3D.new()
		holder.position = Vector3(6.4, 0, 0)
		holder.rotation.y = -0.12
		node.add_child(holder)
		for x: float in [-1.1, 1.1]:
			_box(holder, Vector3(0.12, 2.6, 0.12), Vector3(x, 1.3, -0.08), steel)
		_box(holder, Vector3(3.6, 1.0, 0.05), Vector3(0, 2.9, -0.03), white)
		_box(holder, Vector3(3.46, 0.86, 0.06), Vector3(0, 2.9, -0.015), green)
		var text := Label3D.new()
		text.text = SIGNS[i]
		text.font_size = 72
		text.pixel_size = 0.0033
		text.modulate = Color("#e9e9dc")
		text.position = Vector3(0, 2.9, 0.03)
		holder.add_child(text)
		# De longe os postes somem antes do letreiro: a placa só entra inteira.
		for part: Node in holder.find_children("*", "", true, false):
			(part as GeometryInstance3D).visibility_range_end = 85.0
		_belts.append({"node": node, "offset": -GAP * i - 60.0, "length": GAP * SIGNS.size()})


func _build_car(world: Node3D) -> void:
	_car = Node3D.new()
	_car.position = CAR_AT
	world.add_child(_car)
	var model := HeroModel.load_model("vehicles/maverick_v8_gt")
	if model != null:
		if HeroModel.fit(model, PI / 2.0, Vector3.AXIS_Z, 4.6, Vector3.ZERO):
			_car.add_child(model)
		else:
			model.free()
	_seat_hunter(1, Vector3(-0.40, 0.56, 0.30), true)
	_seat_hunter(2, Vector3(0.40, 0.56, 0.30), false)
	for side: float in [-1.0, 1.0]:
		var beam := SpotLight3D.new()
		beam.position = Vector3(side * 0.66, 0.74, -2.35)
		beam.rotation_degrees = Vector3(-4, 0, 0)
		beam.light_color = Color("#ffdfae")
		beam.light_energy = 3.0
		beam.spot_range = 32.0
		beam.spot_angle = 22.0
		_car.add_child(beam)
		var tail := OmniLight3D.new()
		tail.light_color = Color("#ff2a1a")
		tail.light_energy = 1.1
		tail.omni_range = 2.2
		tail.position = Vector3(side * 0.62, 0.72, 2.55)
		_car.add_child(tail)
		var lens := _flat(Color(1.0, 0.1, 0.05, 0.55), 0.3)
		lens.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		lens.emission_enabled = true
		lens.emission = Color("#ff2414")
		lens.emission_energy_multiplier = 2.4
		_box(_car, Vector3(0.36, 0.09, 0.01), Vector3(side * 0.6, 0.755, 2.305), lens)
	var dash := OmniLight3D.new()
	dash.light_color = Color("#ffb060")
	dash.light_energy = 0.35
	dash.omni_range = 1.2
	dash.position = Vector3(0, 1.05, -0.35)
	_car.add_child(dash)
	_lighter = OmniLight3D.new()
	_lighter.light_color = Color("#ffa640")
	_lighter.omni_range = 1.3
	_lighter.light_energy = 0.0
	_lighter.position = Vector3(0.3, 1.08, 0.0)
	_car.add_child(_lighter)


func _seat_hunter(number: int, hips_at: Vector3, driving: bool) -> void:
	var hunter := HeroModel.load_model("characters/hunter_%d" % number)
	if hunter == null:
		return
	if not HeroModel.fit(hunter, 0.0, Vector3.AXIS_Y, 1.72, Vector3.ZERO):
		hunter.free()
		return
	var holder := Node3D.new()
	_car.add_child(holder)
	holder.add_child(hunter)
	hunter.rotate_y(PI)
	var skeletons := hunter.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		return
	var skeleton := skeletons[0] as Skeleton3D
	for side: float in [-1.0, 1.0]:
		var prefix := "Left" if side < 0.0 else "Right"
		# Direções no espaço do carro: -Z é a frente, -X a esquerda do motorista.
		_aim(skeleton, prefix + "UpLeg", prefix + "Leg", Vector3(side * 0.12, -0.08, -1.0))
		_aim(skeleton, prefix + "Leg", prefix + "Foot", Vector3(0, -0.8, -0.6))
		_aim(skeleton, prefix + "Arm", prefix + "ForeArm", Vector3(side * 0.18, -0.85, -0.35))
		var forearm := Vector3(-side * 0.14, 0.18, -1.0) if driving else Vector3(-side * 0.25, -0.1, -1.0)
		_aim(skeleton, prefix + "ForeArm", prefix + "Hand", forearm)
	var hips := _bone(skeleton, "Hips")
	if hips >= 0:
		var local := _relative(skeleton, holder) * skeleton.get_bone_global_pose(hips).origin
		holder.position = hips_at - local
	if not driving:
		_passenger = skeleton
		_passenger_head = _bone(skeleton, "Head")
		if _passenger_head >= 0:
			_head_rest = skeleton.get_bone_pose_rotation(_passenger_head)


func _bone(skeleton: Skeleton3D, suffix: String) -> int:
	for i in range(skeleton.get_bone_count()):
		var bone_name := skeleton.get_bone_name(i)
		if bone_name.ends_with("_" + suffix) or bone_name.ends_with(":" + suffix) or bone_name == suffix:
			return i
	return -1


func _relative(node: Node3D, ancestor: Node3D) -> Transform3D:
	var result := Transform3D.IDENTITY
	var current := node
	while current != null and current != ancestor:
		result = current.transform * result
		current = current.get_parent() as Node3D
	return result


## Gira o osso até que ele aponte para `toward`, dado no espaço do carro.
func _aim(skeleton: Skeleton3D, bone_name: String, child_name: String, toward: Vector3) -> void:
	var bone := _bone(skeleton, bone_name)
	var child := _bone(skeleton, child_name)
	if bone < 0 or child < 0:
		return
	var space := _relative(skeleton, _car).basis.orthonormalized()
	var from := (skeleton.get_bone_global_pose(child).origin - skeleton.get_bone_global_pose(bone).origin).normalized()
	var to := (space.inverse() * toward).normalized()
	var turned := Basis(Quaternion(from, to)) * skeleton.get_bone_global_pose(bone).basis.orthonormalized()
	var parent := skeleton.get_bone_parent(bone)
	var parent_basis := Basis.IDENTITY if parent < 0 else skeleton.get_bone_global_pose(parent).basis.orthonormalized()
	skeleton.set_bone_pose_rotation(bone, (parent_basis.inverse() * turned).orthonormalized().get_rotation_quaternion())


func _build_sound() -> void:
	for track: Array in [["menu_engine", &"SFX", -14.0], ["menu_radio", &"Music", -11.0], ["wind", &"Ambience", -20.0]]:
		var stream := Audio.loop(Audio.clip("res://assets/audio/%s.ogg" % track[0]))
		if stream == null:
			continue
		var player := AudioStreamPlayer.new()
		player.stream = stream
		player.bus = track[1]
		player.volume_db = track[2]
		add_child(player)
		player.play()
