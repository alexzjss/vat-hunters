## Captura a luz de cada hora (campaign/day_cycle.gd) nos mapas que já existem.
## Uso (precisa de vídeo): godot4 --path game --script res://tools/campaign_light.gd -- <pasta de saída> <vale|serra|litoral>
extends SceneTree

const DayCycle := preload("res://scripts/campaign/day_cycle.gd")
const Hunter := preload("res://scripts/hunter.gd")
const Farm := preload("res://scripts/vale_frio.gd")
const Mountain := preload("res://scripts/cases/wendigo_map.gd")
const Town := preload("res://scripts/cases/town_map.gd")
const Weather := preload("res://scripts/weather.gd")

const SHOTS := [
	["amanhecer_vitoria", 6.6, true, 0], ["amanhecer_falha_1", 6.6, false, 1], ["amanhecer_falha_2", 6.6, false, 2],
	["manha", 9.0, false, 0], ["meio_dia", 13.0, false, 0], ["fim_da_tarde", 17.5, false, 0],
	["crepusculo", 18.5, false, 0], ["noite", 22.0, false, 0],
]

var _camera: Camera3D
var _torch: SpotLight3D
var _out := ""


func _initialize() -> void:
	_out = OS.get_cmdline_user_args()[0]
	root.size = Vector2i(1280, 720)
	_run.call_deferred()


func _run() -> void:
	_camera = Camera3D.new()
	_camera.fov = 70.0
	_camera.far = 400.0
	root.add_child(_camera)
	_torch = SpotLight3D.new()
	_torch.light_color = Color("#ffd6a2")
	# O dobro da lanterna de hoje: no quase breu ela é a única luz.
	_torch.light_energy = Hunter.FLASHLIGHT_ENERGY * 2.0
	_torch.spot_range = 27.0
	_torch.spot_angle = 27.0
	_torch.shadow_enabled = true
	_torch.position = Vector3(0.25, -0.25, 0)
	_torch.hide()
	_camera.add_child(_torch)
	# Só desenha os quadros das capturas (ver _save); aqui não há partícula de GPU.
	RenderingServer.render_loop_enabled = false
	var place := OS.get_cmdline_user_args()[1]
	var map: Node3D = {"vale": Farm, "serra": Mountain, "litoral": Town}[place].new()
	var cycle := await _open(map, place)
	if place == "vale":
		_look(Vector3(1.5, 0, 17.0), Vector3(-6.0, 2.2, 0.0), Farm)
	else:
		_camera.position = Vector3(0, 1.7, 14)
		_camera.look_at(Vector3(0, 1.9, -12))
	for shot: Array in SHOTS if place == "vale" else [SHOTS[4], SHOTS[5]]:
		cycle.victory = shot[2]
		cycle.lost_nights = shot[3]
		cycle.hour = shot[1]
		_dress(map, cycle)
		await _save("%s_%s" % [place, shot[0]])
	cycle.victory = false
	cycle.hour = 22.0
	_dress(map, cycle)
	_torch.show()
	if place == "vale":
		_look(Vector3(-4.0, 0, 13.0), Vector3(-7.0, 1.0, 3.0), Farm)
	await _save(place + "_noite_lanterna")
	quit(0)


## Monta o mapa e troca o céu e a lua dele pelos do ciclo.
func _open(map: Node3D, region: String) -> DayCycle:
	root.add_child(map)
	await process_frame
	for old: Node in map.find_children("*", "WorldEnvironment", true, false) + map.find_children("*", "DirectionalLight3D", true, false):
		old.free()
	var cycle := DayCycle.new()
	cycle.region = region
	root.add_child(cycle)
	return cycle


func _look(from: Vector3, target: Vector3, map: Variant) -> void:
	_camera.position = map.grounded(from) + Vector3.UP * 1.68
	_camera.look_at(map.grounded(Vector3(target.x, 0, target.z)) + Vector3.UP * target.y)


## De dia nada está aceso; à noite sobra uma luz em cada oito e uma janela.
func _dress(map: Node3D, cycle: DayCycle) -> void:
	var index := 0
	for lamp: Light3D in map.find_children("*", "OmniLight3D", true, false) + map.find_children("*", "SpotLight3D", true, false):
		lamp.visible = cycle.hour >= 17.0 and index % 8 == 0
		index += 1
	var lit := 0
	for mesh: MeshInstance3D in map.find_children("*", "MeshInstance3D", true, false):
		var skin := mesh.material_override
		if skin is ShaderMaterial and (skin as ShaderMaterial).shader == Weather.MistShader:
			(skin as ShaderMaterial).set_shader_parameter(&"tint", cycle.mist_tint())
		elif skin is StandardMaterial3D and (skin as StandardMaterial3D).emission_enabled:
			if not mesh.has_meta(&"glow"):
				mesh.material_override = skin.duplicate()
				mesh.set_meta(&"glow", (skin as StandardMaterial3D).emission_energy_multiplier)
			var on := cycle.hour >= 17.0 and lit % 5 == 0
			(mesh.material_override as StandardMaterial3D).emission_energy_multiplier = float(mesh.get_meta(&"glow")) if on else 0.0
			lit += 1
	for mist: CPUParticles3D in map.find_children("*", "CPUParticles3D", true, false):
		mist.visible = not cycle.is_dark()
		var card := mist.mesh.surface_get_material(0) as StandardMaterial3D
		if card != null and map is Farm:
			card.albedo_color = cycle.mist_tint()


func _save(title: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in range(4):
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(title + ".png"))
	RenderingServer.render_loop_enabled = false
	print("captura ", title)
