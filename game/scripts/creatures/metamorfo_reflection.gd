## Vidraças de Porto Amaro. Se a geometria de espelho leva da câmera até a
## criatura, o vidro a mostra sem rosto, seja qual for a cara que vista.
## A imagem é o próprio modelo em 3D, espelhado num mundo à parte e visto por uma
## câmera igual à do caçador; cada vidro recorta o pedaço dele.
extends Node3D

const Body := preload("res://scripts/creatures/metamorfo_body.gd")
const TownMap := preload("res://scripts/cases/town_map.gd")

const RANGE := 18.0
const PANE := Vector2(1.2, 1.1)
const PANE_Y := 1.6
## Camada que a instantânea não desenha: o reflexo é do olho de quem caça.
const LAYER := 1 << 16
const GLASS_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;

uniform sampler2D grime : repeat_enable;

void fragment() {
	// Sujeira discreta: poeira nas bordas, escorridos finos e um brilho do céu.
	float dirt = texture(grime, UV * 0.9).r - 0.5;
	float drip = texture(grime, vec2(UV.x * 4.0, UV.y * 0.12)).r - 0.5;
	float edge = smoothstep(0.25, 0.75, length(UV - 0.5));
	float sheen = smoothstep(0.35, 0.0, abs(UV.x * 0.7 + UV.y - 0.55)) * 0.018;
	ALBEDO = vec3(0.014, 0.019, 0.028) + vec3(0.03, 0.026, 0.018) * edge + vec3(sheen);
	ALPHA = clamp(0.86 + dirt * 0.08 + drip * 0.1 + edge * 0.08, 0.0, 0.96);
}
"""
const MIRROR_CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;

uniform sampler2D mirror : source_color, filter_linear, repeat_disable;
uniform sampler2D grime : repeat_enable;

void fragment() {
	// Vidro velho: a imagem treme um pouco e some onde há sujeira.
	float wave = texture(grime, UV * 2.0).r - 0.5;
	vec4 seen = texture(mirror, SCREEN_UV + vec2(wave * 0.006, 0.0));
	float dirt = texture(grime, UV * 0.9).r;
	ALBEDO = seen.rgb * vec3(0.6, 0.7, 0.85);
	ALPHA = seen.a * (0.78 - smoothstep(0.55, 0.9, dirt) * 0.3);
}
"""

var body: Body
## Vidraças: x do vidro, z do centro e para que lado ele olha.
var panes: Array[Vector3] = []
var _view: SubViewport
var _camera: Camera3D
var _mirrors: Array[MeshInstance3D] = []


func _ready() -> void:
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_2X
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_view)
	_camera = Camera3D.new()
	_view.add_child(_camera)
	# Luz de rua fria, de cima e de lado: dá volume sem acender o vulto.
	for data: Array in [[Vector3(-0.8, 0.9, 0.0), Color("#9fb4d8"), 1.1], [Vector3(-0.3, -2.2, 0.0), Color("#d8a262"), 0.5]]:
		var light := DirectionalLight3D.new()
		light.rotation = data[0]
		light.light_color = data[1]
		light.light_energy = data[2]
		_view.add_child(light)
	body = Body.new()
	_view.add_child(body)
	_build_panes()


func _build_panes() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 17
	noise.frequency = 0.012
	noise.fractal_octaves = 5
	var grime := NoiseTexture2D.new()
	grime.seamless = true
	grime.noise = noise
	var glass := _shader(GLASS_CODE, grime)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#2b2119")
	wood.roughness = 0.85
	for data: Dictionary in TownMap.HOUSES:
		var at: Vector3 = data.at
		var half: Vector2 = (data.size as Vector2) / 2.0
		var side: float = data.door
		for z: float in [-half.y + 1.2, half.y - 1.2]:
			var pane := Vector3(at.x + side * (half.x + 0.158), side, at.z + z)
			panes.append(pane)
			var centre := Vector3(pane.x, PANE_Y, pane.z)
			_quad(centre, side, glass)
			var reflect := _shader(MIRROR_CODE, grime)
			reflect.set_shader_parameter(&"mirror", _view.get_texture())
			reflect.render_priority = 1
			var mirror := _quad(centre + Vector3(side * 0.004, 0, 0), side, reflect)
			mirror.layers = LAYER
			mirror.hide()
			_mirrors.append(mirror)
			# Caixilho: moldura, travessa e montante.
			for y: float in [-PANE.y / 2.0, 0.0, PANE.y / 2.0]:
				_bar(centre + Vector3(side * 0.012, y, 0), Vector3(0.03, 0.05 if y != 0.0 else 0.025, PANE.x + 0.08), wood)
			for dz: float in [-PANE.x / 2.0, 0.0, PANE.x / 2.0]:
				_bar(centre + Vector3(side * 0.012, 0, dz), Vector3(0.03, PANE.y, 0.05 if dz != 0.0 else 0.025), wood)


## `at` são os pés da criatura. Devolve se há reflexo à vista em alguma vidraça.
func advance(delta: float, camera: Camera3D, at: Vector3, yaw: float, present: bool,
		pose := Body.Pose.WATCH, speed := 0.0) -> bool:
	for mirror in _mirrors:
		mirror.hide()
	var index := _pane_for(camera, at) if present else -1
	if index < 0:
		_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return false
	var pane := panes[index]
	_mirrors[index].show()
	var screen := camera.get_viewport().get_visible_rect().size
	var wanted := Vector2i(screen)
	if _view.size != wanted:
		_view.size = wanted
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_camera.global_transform = camera.global_transform
	_camera.fov = camera.fov
	_camera.keep_aspect = camera.keep_aspect
	_camera.current = true
	body.transform = Transform3D(Basis.from_scale(Vector3(-1, 1, 1)) * Basis(Vector3.UP, yaw),
		Vector3(2.0 * pane.x - at.x, at.y, at.z))
	body.pose = pose
	body.animate(delta, speed)
	return true


## A vidraça onde o peito ou a cabeça espelhados aparecem, ou -1.
func _pane_for(camera: Camera3D, at: Vector3) -> int:
	var eye := camera.global_position
	var look := -camera.global_basis.z
	for index in range(panes.size()):
		var pane := panes[index]
		var side := pane.y
		if (eye.x - pane.x) * side <= 0.2 or (at.x - pane.x) * side <= 0.2:
			continue
		for height: float in [1.2, 1.7]:
			var mirrored := Vector3(2.0 * pane.x - at.x, at.y + height, at.z)
			if eye.distance_to(mirrored) > RANGE:
				continue
			var hit := eye.lerp(mirrored, (pane.x - eye.x) / (mirrored.x - eye.x))
			if absf(hit.z - pane.z) <= PANE.x / 2.0 and absf(hit.y - PANE_Y) <= PANE.y / 2.0 and look.dot(eye.direction_to(hit)) > 0.4:
				return index
	return -1


func _shader(code: String, grime: Texture2D) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = code
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"grime", grime)
	return material


func _quad(at: Vector3, side: float, material: Material) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = PANE
	var quad := MeshInstance3D.new()
	quad.mesh = mesh
	quad.material_override = material
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	quad.position = at
	quad.rotation.y = side * PI / 2.0
	add_child(quad)
	return quad


func _bar(at: Vector3, size: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var bar := MeshInstance3D.new()
	bar.mesh = mesh
	bar.material_override = material
	bar.position = at
	add_child(bar)
