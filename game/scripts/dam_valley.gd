## Vale da Represa (Caso 3 — A Sombra do Silêncio). Composição do ambiente:
## terreno próprio, reservatório, barragem de concreto com passarela, torre de
## captação, estação do guarda-florestal, sala de controle e rancho de pescador.
## Reutiliza atmosfera, floresta, montanhas, evidências e props da fazenda.
extends Node3D

const ItemFx := preload("res://scripts/item_fx.gd")
const Terrain := preload("res://scripts/dam_terrain.gd")
const Forest := preload("res://scripts/dam_forest.gd")
const Detail := preload("res://scripts/dam_detail.gd")
const Landscape := preload("res://scripts/farm_landscape.gd")
const Atmosphere := preload("res://scripts/farm_atmosphere.gd")
const Surface := preload("res://scripts/farm_surface.gd")
const Evidence := preload("res://scripts/farm_evidence.gd")
const Audio := preload("res://scripts/case_audio.gd")

const REMAINS := Vector3(0, -0.82, -44.6)
const CACHE := Vector3(3.4, 0.6, 66.8)
const WOOD := Color("#6e6157")
const CONCRETE := Color("#7d7f7c")
const CONCRETE_DARK := Color("#5c5e5c")
const METAL := Color("#2b2e33")
const RUST := Color("#5f4434")
const STATION_LAMP_ENERGY := 3.6

var _ritual_stage := 0
var station_clue := Vector3.ZERO
var control_clue := Vector3.ZERO
var cache_clue := Vector3.ZERO
var bones: Node3D
var ember: MeshInstance3D
var flame: OmniLight3D
var grate_cover: Node3D
var station_lamp: OmniLight3D
var _materials: Dictionary = {}
var _textures: Dictionary = {}
var _box_meshes: Dictionary[Vector3, BoxMesh] = {}


static func terrain_height(x: float, z: float) -> float:
	return Terrain.height_at(x, z)


static func grounded(at: Vector3) -> Vector3:
	return Terrain.grounded(at)


func _perimeter() -> void:
	# Muros invisíveis na borda do vale: ninguém cai para fora da malha do terreno.
	var walls := [
		[Vector3(0, 8, -97.5), Vector3(178, 26, 2.0)],
		[Vector3(0, 8, 87.5), Vector3(178, 26, 2.0)],
		[Vector3(-80.5, 8, -5), Vector3(2.0, 26, 200)],
		[Vector3(80.5, 8, -5), Vector3(2.0, 26, 200)],
	]
	var body := StaticBody3D.new()
	body.name = "PerimeterWalls"
	for spec in walls:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = spec[1]
		shape.shape = box
		shape.position = spec[0]
		body.add_child(shape)
	add_child(body)


func _ready() -> void:
	_perimeter()
	var atmosphere := Atmosphere.new()
	add_child(atmosphere)
	var sky := _texture("res://assets/textures/sky_overcast.hdr")
	atmosphere.build(sky)

	var terrain := Terrain.new()
	terrain.name = "SculptedGround"
	add_child(terrain)
	terrain.build(_texture("res://assets/textures/forest_floor_albedo.jpg"),
		_texture("res://assets/textures/forest_floor_normal.jpg"), _texture("res://assets/textures/forest_floor_roughness.jpg"),
		_texture("res://assets/textures/mud_road_albedo.jpg"), _texture("res://assets/textures/mud_road_normal.jpg"),
		_texture("res://assets/textures/mud_road_roughness.jpg"))

	_water()
	_dam_wall()
	_intake_tower()
	_outlet_channel()
	_ranger_station(atmosphere)
	_control_room(atmosphere)
	_fisher_shack()
	_supply_cache()

	var forest := Forest.new()
	forest.name = "Forest"
	add_child(forest)
	forest.populate(_material(Color("#675750"), "bark"))
	var landscape := Landscape.new()
	landscape.name = "MountainLandscape"
	add_child(landscape)
	landscape.build(_texture("res://assets/textures/granite_albedo.jpg"),
		_texture("res://assets/textures/granite_normal.jpg"), _texture("res://assets/textures/ground_albedo.jpg"))

	var detail := Detail.new()
	detail.name = "TerrainDetail"
	add_child(detail)
	detail.populate()
	_add_ambience()


# ---------------------------------------------------------------- água

func _water() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(72, 60)
	var water := MeshInstance3D.new()
	water.name = "Reservoir"
	water.mesh = plane
	water.position = Vector3(Terrain.BASIN_CENTER.x, Terrain.WATER_LEVEL, Terrain.BASIN_CENTER.y)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#16222c")
	material.metallic = 0.86
	material.roughness = 0.09
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color.a = 0.93
	water.material_override = material
	add_child(water)
	# Blocos de gelo/vegetação morta na margem norte, perto da torre.
	for at: Vector3 in [Vector3(-9, 0, -22), Vector3(12, 0, -19), Vector3(-14, 0, -10)]:
		var rock := _box(grounded(at) + Vector3.UP * 0.1, Vector3(1.3, 0.5, 0.9), CONCRETE_DARK, true, "granite")
		rock.rotation.y = at.x * 0.7


# ---------------------------------------------------------------- barragem

func _dam_wall() -> void:
	var z := Terrain.DAM_Z
	# Corpo principal da barragem: face norte inclinada em degraus.
	for i in range(5):
		var step_y := 1.1 + i * 1.15
		var depth := 4.6 - i * 0.8
		_box(Vector3(0, step_y, z - 1.3 + i * 0.32), Vector3(Terrain.DAM_SPAN * 2 + 2.0, 1.18, depth), CONCRETE, true, "granite")
	# Creme da barragem / passarela.
	_box(Vector3(0, 6.55, z - 0.9), Vector3(Terrain.DAM_SPAN * 2 + 3.2, 0.34, 3.6), CONCRETE_DARK, true, "granite")
	# Guarda-corpos da passarela.
	for side in [-1.0, 1.0]:
		_box(Vector3(0, 7.15, z - 0.9 + side * 1.68), Vector3(Terrain.DAM_SPAN * 2 + 3.2, 0.9, 0.09), METAL, true, "metal")
	# Compartimentos de comporta na face norte.
	for x in [-8.0, 0.0, 8.0]:
		_box(Vector3(x, 4.1, z - 3.15), Vector3(3.1, 4.4, 0.34), RUST, false, "metal")
		_box(Vector3(x, 4.1, z - 3.34), Vector3(2.6, 3.9, 0.1), METAL)
	# Pilares da passarela e luminárias âmbar.
	for x in [-14.0, 0.0, 14.0]:
		_box(Vector3(x, 7.3, z - 0.9), Vector3(0.12, 1.1, 0.12), METAL, false, "metal")
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(x, 7.95, z - 0.9)
		lamp.light_color = Color("#ffc58d")
		lamp.light_energy = 1.9
		lamp.omni_range = 11.0
		lamp.omni_attenuation = 1.4
		lamp.shadow_enabled = false
		Atmosphere.fade_light(lamp, 12.0)
		add_child(lamp)
		var bulb := _mesh(SphereMesh.new(), lamp.position, Color("#ffd6a2"))
		bulb.scale = Vector3.ONE * 0.09
	# Escada de acesso na ponta leste, da estrada até a passarela.
	for i in range(12):
		var t := float(i) / 11.0
		var at := Vector3(lerpf(23.6, 21.2, t), lerpf(1.35, 6.6, t), lerpf(-37.4, z - 0.9, t))
		_box(at, Vector3(1.5, 0.16, 0.62), CONCRETE_DARK, true, "granite")


func _intake_tower() -> void:
	var at := Vector3(Terrain.INTAKE.x, 0, Terrain.INTAKE.y)
	# Torre de captação surgindo da água.
	var tower := CylinderMesh.new()
	tower.top_radius = 1.55
	tower.bottom_radius = 1.85
	tower.height = 9.4
	tower.radial_segments = 18
	var mesh := _mesh(tower, Vector3(at.x, Terrain.WATER_LEVEL + 3.6, at.z), CONCRETE, "granite")
	_collision(mesh, Vector3.ZERO, Vector3(3.4, 9.4, 3.4))
	# Passadiço da crista até a torre.
	_box(Vector3(lerpf(0.0, at.x, 0.5), 6.62, lerpf(Terrain.DAM_Z - 1.6, at.z, 0.5)), Vector3(1.1, 0.22, at.z - (Terrain.DAM_Z - 1.6) + 0.6).abs(), CONCRETE_DARK, true, "granite")
	# Grade de captação sombreada na base.
	var rim := CylinderMesh.new()
	rim.top_radius = 1.95
	rim.bottom_radius = 1.95
	rim.height = 0.5
	rim.radial_segments = 18
	_mesh(rim, Vector3(at.x, Terrain.WATER_LEVEL + 8.1, at.z), CONCRETE_DARK, "granite")


func _outlet_channel() -> void:
	# Canal de saída abaixo da barragem: paredes de concreto e a grade onde os ossos prenderam.
	for side in [-1.0, 1.0]:
		_box(Vector3(side * 2.6, 0.2, -43.4), Vector3(0.7, 3.2, 9.5), CONCRETE, true, "granite")
	_box(Vector3(0, 1.45, -39.4), Vector3(5.9, 1.4, 0.8), CONCRETE, true, "granite")
	# Grade de ferro retendo destroços — cobre os ossos até ser removida (estágio do ritual).
	grate_cover = Node3D.new()
	grate_cover.name = "GrateCover"
	add_child(grate_cover)
	for i in range(7):
		var bar := _mesh(CylinderMesh.new(), Vector3(0, 0, 0), METAL, "metal")
		var cylinder := bar.mesh as CylinderMesh
		cylinder.top_radius = 0.035
		cylinder.bottom_radius = 0.035
		cylinder.height = 2.4
		bar.position = REMAINS + Vector3((i - 3) * 0.31, 0.6, 0.35)
		bar.reparent(grate_cover)
	var crossbar := _box(Vector3.ZERO, Vector3(2.1, 0.09, 0.09), METAL, false, "metal")
	crossbar.reparent(grate_cover)
	crossbar.position = REMAINS + Vector3(0, 1.55, 0.35)
	# Ossos do operário afogado, revelados pelo ritual.
	_box(REMAINS + Vector3(0, -0.28, -0.4), Vector3(1.05, 0.04, 1.7), Color("#1d1a1a"))
	bones = Node3D.new()
	bones.name = "Bones"
	add_child(bones)
	Evidence.scatter_bones(bones, REMAINS + Vector3.DOWN * 0.3)
	bones.hide()
	ember = _box(REMAINS + Vector3(0, -0.2, 0), Vector3(0.85, 0.12, 1.25), Color("#f38738"))
	ember.material_override = _material(Color("#f38738")).duplicate()
	var ember_material := ember.material_override as StandardMaterial3D
	ember_material.emission_enabled = true
	ember_material.emission = Color("#f96f18")
	ember.hide()
	flame = OmniLight3D.new()
	flame.position = REMAINS + Vector3.UP * 0.45
	flame.light_color = Color("#ff742d")
	flame.omni_range = 8
	flame.light_energy = 2.6
	flame.hide()
	add_child(flame)


# ---------------------------------------------------------------- construções

func _ranger_station(atmosphere: Atmosphere) -> void:
	var center := grounded(Vector3(Terrain.STATION_CENTER.x, 0, Terrain.STATION_CENTER.y)) + Vector3.UP * 0.02
	var size := Vector2(6.2, 5.0)
	var height := 2.9
	_shack(center, size, height, 0, false)
	atmosphere.clear_indoor_fog(center + Vector3.UP * (height * 0.5), Vector3(size.x - 0.2, height - 0.1, size.y - 0.2))
	# Mesa e o diário do guarda-florestal.
	_box(center + Vector3(0, 0.52, -0.8), Vector3(1.5, 0.08, 0.8), WOOD, true, "wood_floor")
	for dx in [-0.62, 0.62]:
		for dz in [-0.28, 0.28]:
			_box(center + Vector3(dx, 0.24, -0.8 + dz), Vector3(0.07, 0.48, 0.07), WOOD, false, "wood_floor")
	station_clue = center + Vector3(0, 0.63, -0.8)
	add_child(Evidence.ledger(station_clue, false))
	# Lâmpada da varanda: referência de luz quente que a Sombra faz falhar.
	var porch := center + Vector3(size.x * 0.5 + 0.35, 2.1, 0.4)
	station_lamp = OmniLight3D.new()
	station_lamp.position = porch
	station_lamp.light_color = Color("#ffc58d")
	station_lamp.light_energy = STATION_LAMP_ENERGY
	station_lamp.omni_range = 9.5
	station_lamp.omni_attenuation = 1.35
	Atmosphere.fade_light(station_lamp, 11.0)
	add_child(station_lamp)
	var bulb := _mesh(SphereMesh.new(), porch, Color("#ffd6a2"))
	bulb.scale = Vector3.ONE * 0.08
	_box(porch + Vector3(0, 0.42, 0), Vector3(0.07, 0.8, 0.07), WOOD, false, "wood_floor")


func _control_room(atmosphere: Atmosphere) -> void:
	var center := grounded(Vector3(Terrain.CONTROL_CENTER.x, 0, Terrain.CONTROL_CENTER.y)) + Vector3.UP * 0.02
	var size := Vector2(4.4, 3.6)
	var height := 2.7
	_shack(center, size, height, 1, true)
	atmosphere.clear_indoor_fog(center + Vector3.UP * (height * 0.5), Vector3(size.x - 0.2, height - 0.1, size.y - 0.2))
	# Bancada de controle com manômetros e o registro da barragem.
	_box(center + Vector3(0, 0.55, -0.9), Vector3(2.4, 0.9, 0.6), METAL, true, "metal")
	for i in range(4):
		var dial := _mesh(CylinderMesh.new(), center + Vector3(-0.8 + i * 0.52, 1.06, -0.9), Color("#c8c4b4"))
		(dial.mesh as CylinderMesh).top_radius = 0.09
		(dial.mesh as CylinderMesh).bottom_radius = 0.09
		(dial.mesh as CylinderMesh).height = 0.03
		dial.rotation.x = PI / 2.2
	control_clue = center + Vector3(0, 1.06, -0.55)
	add_child(Evidence.ledger(control_clue, true))
	# Luz fria de emergência.
	var lamp := OmniLight3D.new()
	lamp.position = center + Vector3.UP * 2.3
	lamp.light_color = Color("#a9c4d8")
	lamp.light_energy = 1.4
	lamp.omni_range = 5.5
	add_child(lamp)


func _fisher_shack() -> void:
	var center := grounded(Vector3(Terrain.SHACK_CENTER.x, 0, Terrain.SHACK_CENTER.y)) + Vector3.UP * 0.02
	_shack(center, Vector2(3.4, 2.8), 2.3, 2, false)
	# Varanda de pesca sobre a margem com tambor e caixas.
	_box(center + Vector3(-2.4, 0.24, 0.4), Vector3(2.2, 0.1, 1.6), WOOD, true, "wood_floor")
	var barrel := _mesh(CylinderMesh.new(), center + Vector3(-2.6, 0.62, 0.9), RUST, "metal")
	(barrel.mesh as CylinderMesh).top_radius = 0.3
	(barrel.mesh as CylinderMesh).bottom_radius = 0.3
	(barrel.mesh as CylinderMesh).height = 0.78


func _shack(center: Vector3, size: Vector2, height: float, door_side: int, concrete: bool) -> void:
	# Quatro paredes com vão de porta no lado `door_side` (0=+x, 1=-z, 2=-x), telhado e piso.
	var texture := "granite" if concrete else "wood_floor"
	var wall := CONCRETE if concrete else WOOD
	var t := 0.16
	var door_width := 1.1
	var door_height := 2.05
	# Piso e telhado.
	_box(center + Vector3.UP * 0.06, Vector3(size.x, 0.12, size.y), wall, true, texture)
	var roof := _box(center + Vector3.UP * (height + 0.14), Vector3(size.x + 0.7, 0.16, size.y + 0.7), Color("#3d4048" if not concrete else "#4c4e4c"), true, "roof")
	roof.rotation.z = 0.04
	# Paredes sem porta: norte (-z) e sul (+z), ou conforme o lado da porta.
	for zside in [-1.0, 1.0]:
		if door_side == 1 and zside == -1:
			continue
		_box(center + Vector3(0, height * 0.5, zside * (size.y * 0.5 - t * 0.5)), Vector3(size.x, height, t), wall, true, texture)
	for xside in [-1.0, 1.0]:
		if (door_side == 0 and xside == 1) or (door_side == 2 and xside == -1):
			# Parede com porta: dois segmentos e verga.
			var seg := (size.y - door_width) * 0.5
			for zsign in [-1.0, 1.0]:
				_box(center + Vector3(xside * (size.x * 0.5 - t * 0.5), height * 0.5, zsign * (door_width * 0.5 + seg * 0.5)),
					Vector3(t, height, seg), wall, true, texture)
			_box(center + Vector3(xside * (size.x * 0.5 - t * 0.5), door_height + (height - door_height) * 0.5, 0),
				Vector3(t, height - door_height, door_width), wall, true, texture)
		elif door_side == 1 and xside in [-1.0, 1.0]:
			_box(center + Vector3(xside * (size.x * 0.5 - t * 0.5), height * 0.5, 0), Vector3(t, height, size.y - t * 2), wall, true, texture)
	if door_side == 1:
		# Porta na parede norte (-z).
		var seg := (size.x - door_width) * 0.5
		for xsign in [-1.0, 1.0]:
			_box(center + Vector3(xsign * (door_width * 0.5 + seg * 0.5), height * 0.5, -(size.y * 0.5 - t * 0.5)),
				Vector3(seg, height, t), wall, true, texture)
		_box(center + Vector3(0, door_height + (height - door_height) * 0.5, -(size.y * 0.5 - t * 0.5)),
			Vector3(door_width, height - door_height, t), wall, true, texture)


func _supply_cache() -> void:
	var at := grounded(Vector3(Terrain.SPAWN.x + 1.4, 0, Terrain.SPAWN.y - 5.2)) + Vector3.UP * 0.31
	cache_clue = at + Vector3.UP * 0.36
	_box(at, Vector3(1.2, 0.62, 0.8), Color("#54604a"), true, "wood_floor")
	_box(at + Vector3.UP * 0.33, Vector3(1.24, 0.06, 0.84), Color("#48543f"), false, "wood_floor")
	# Poste com lamparina marcando o ponto de partida.
	var pole := grounded(Vector3(Terrain.SPAWN.x - 1.2, 0, Terrain.SPAWN.y - 3.0))
	_box(pole + Vector3.UP * 1.5, Vector3(0.12, 3.0, 0.12), WOOD, true, "wood_floor")
	var lamp := OmniLight3D.new()
	lamp.position = pole + Vector3.UP * 2.9
	lamp.light_color = Color("#ffc58d")
	lamp.light_energy = 2.6
	lamp.omni_range = 10.0
	lamp.omni_attenuation = 1.35
	Atmosphere.fade_light(lamp, 12.0)
	add_child(lamp)
	var bulb := _mesh(SphereMesh.new(), lamp.position, Color("#ffd6a2"))
	bulb.scale = Vector3.ONE * 0.09


# ---------------------------------------------------------------- ritual e clima

func show_remains(stage: int) -> void:
	if grate_cover != null:
		grate_cover.visible = stage == 0
	if bones != null:
		bones.visible = stage >= 1
	if ember != null:
		ember.visible = stage >= 3
	if flame != null:
		flame.visible = stage >= 3
	_ritual_stage = ItemFx.show_ritual(self, _ritual_stage, mini(stage, 3), ember, flame)


func flicker_station(phase: float, stalker_at: Vector3, manifested: bool) -> void:
	if station_lamp == null:
		return
	var power := Atmosphere.flicker(phase, station_lamp.global_position.distance_to(stalker_at), manifested)
	station_lamp.light_energy = STATION_LAMP_ENERGY * power


func _add_ambience() -> void:
	var wind := AudioStreamPlayer.new()
	wind.stream = Audio.loop(Audio.clip("res://assets/audio/wind.ogg"))
	wind.volume_db = -19.0
	wind.bus = &"Ambience"
	add_child(wind)
	if wind.stream != null:
		wind.play()
	# Água batendo na margem do reservatório.
	var shore := Audio.spatial(self, Audio.clip("res://assets/audio/rain.ogg"), -26.0, 34.0,
		Vector3(0, 0.4, 0), &"Ambience", 0.0, 4.0)
	shore.position = Vector3(18, Terrain.WATER_LEVEL + 0.3, 2)
	if shore.stream != null:
		shore.play()
	# Zumbido elétrico da barragem.
	var hum := Audio.spatial(self, Audio.clip("res://assets/audio/power_hum.ogg"), -17.0, 22.0,
		Vector3.ZERO, &"Ambience", 0.0, 4.5)
	hum.position = Vector3(0, 6.0, Terrain.DAM_Z - 1.2)
	if hum.stream != null:
		hum.play()


# ---------------------------------------------------------------- utilidades

func _texture(path: String) -> Texture2D:
	if not _textures.has(path):
		var texture: Texture2D
		var has_source := FileAccess.file_exists(path)
		if ResourceLoader.exists(path) and (not has_source or DirAccess.dir_exists_absolute("res://.godot/imported")):
			texture = ResourceLoader.load(path) as Texture2D
		if texture == null and has_source:
			var image := Image.load_from_file(path)
			if image != null and not image.is_empty():
				image.generate_mipmaps(path.ends_with("_normal.jpg"))
				texture = ImageTexture.create_from_image(image)
		_textures[path] = texture
	return _textures[path]


func _material(color: Color, texture := "") -> StandardMaterial3D:
	var key := texture + color.to_html()
	if not _materials.has(key):
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.roughness = 0.88
		if not texture.is_empty():
			var path := "res://assets/textures/" + texture
			material.albedo_texture = _texture(path + "_albedo.jpg")
			material.normal_texture = _texture(path + "_normal.jpg")
			var roughness_map := _texture(path + "_roughness.jpg")
			material.normal_enabled = material.normal_texture != null
			material.normal_scale = 0.68
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			match texture:
				"wood", "bark", "wood_floor":
					Surface.set_roughness(material, roughness_map, 0.82, 0.92)
				"granite":
					Surface.set_roughness(material, roughness_map, 0.78, 0.90)
				"metal":
					material.metallic = 0.82
					Surface.set_roughness(material, roughness_map, 0.36, 0.48)
				_:
					if roughness_map != null:
						material.roughness = 1.0
						material.roughness_texture = roughness_map
			material.uv1_triplanar = true
			material.uv1_world_triplanar = true
		_materials[key] = material
	return _materials[key]


func _box(at: Vector3, size: Vector3, color: Color, solid := false, texture := "") -> MeshInstance3D:
	if not _box_meshes.has(size):
		var box := BoxMesh.new()
		box.size = size
		_box_meshes[size] = box
	var mesh := _mesh(_box_meshes[size], at, color, texture)
	if solid:
		_collision(mesh, Vector3.ZERO, size)
	return mesh


func _mesh(shape: PrimitiveMesh, at: Vector3, color: Color, texture := "") -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape
	mesh.material_override = _material(color, texture)
	mesh.position = at
	add_child(mesh)
	return mesh


func _collision(parent: Node3D, center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	parent.add_child(body)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = center
	body.add_child(shape)
