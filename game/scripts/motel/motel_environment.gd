extends Node3D

## Vale do Motel (Case 4 — Mirror Collector) environment variant.
## Composition root reusing the shared night/fog/landscape/vegetation pipeline
## with motel-specific terrain, forest, detail and building modules.

const Terrain := preload("res://scripts/motel/motel_terrain.gd")
const Forest := preload("res://scripts/motel/motel_forest.gd")
const Detail := preload("res://scripts/motel/motel_detail.gd")
const Building := preload("res://scripts/motel/motel_building.gd")
const Landscape := preload("res://scripts/farm_landscape.gd")
const Atmosphere := preload("res://scripts/farm_atmosphere.gd")
const Wear := preload("res://scripts/farm_wear.gd")
const Surface := preload("res://scripts/farm_surface.gd")
const Audio := preload("res://scripts/case_audio.gd")

var building: Building


func _ready() -> void:
	var atmosphere := Atmosphere.new()
	atmosphere.name = "NightAtmosphere"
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

	var wear := Wear.new()
	wear.sky_reflection = sky
	add_child(wear)

	building = Building.new()
	building.name = "MotelBuilding"
	add_child(building)
	building.build(wear)
	# Walkway shafts: warm cones into the fog at both ends of the canopy.
	for x in [-10.05, 9.95]:
		var shaft := atmosphere.add_shaft(Vector3(x, Terrain.PAD_HEIGHT + 2.32, -6.45),
			Vector3(x, Terrain.LOT_HEIGHT + 0.05, -4.4), Color("#ffc58d"), 1.6, 26.0, 4.2, 0.15)
		shaft.light_volumetric_fog_energy = 1.5

	var forest := Forest.new()
	forest.name = "Forest"
	add_child(forest)
	forest.populate(_bark_material())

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


func _add_ambience() -> void:
	var wind := AudioStreamPlayer.new()
	wind.stream = Audio.loop(Audio.clip("res://assets/audio/wind.ogg"))
	wind.bus = &"Ambience"
	wind.volume_db = -20.0
	add_child(wind)
	if wind.stream != null:
		wind.play()
	var drone := AudioStreamPlayer.new()
	drone.stream = Audio.drone()
	drone.bus = &"Ambience"
	drone.volume_db = -26.0
	add_child(drone)
	drone.play()
	var hum_stream := Audio.loop(Audio.clip("res://assets/audio/power_hum.ogg"))
	if hum_stream != null:
		var hum := Audio.spatial(self, hum_stream, -16.0, 14.0,
			Vector3(Terrain.SIGN_CENTER.x, 6.0, Terrain.SIGN_CENTER.y), &"Ambience")
		hum.play()


func _bark_material() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#675750")
	material.albedo_texture = _texture("res://assets/textures/bark_albedo.jpg")
	material.normal_texture = _texture("res://assets/textures/bark_normal.jpg")
	material.normal_enabled = material.normal_texture != null
	material.normal_scale = 0.68
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	Surface.set_roughness(material, _texture("res://assets/textures/bark_roughness.jpg"), 0.82, 0.92)
	material.uv1_triplanar = true
	material.uv1_world_triplanar = true
	material.uv1_scale = Vector3.ONE * 0.78
	return material


func _texture(path: String) -> Texture2D:
	var texture: Texture2D
	var has_source := FileAccess.file_exists(path)
	if ResourceLoader.exists(path) and (not has_source or DirAccess.dir_exists_absolute("res://.godot/imported")):
		texture = ResourceLoader.load(path) as Texture2D
	if texture == null and has_source:
		var image := Image.load_from_file(path)
		if image != null and not image.is_empty():
			image.generate_mipmaps(path.ends_with("_normal.jpg"))
			texture = ImageTexture.create_from_image(image)
	return texture
