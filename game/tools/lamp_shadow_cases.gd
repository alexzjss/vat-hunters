## Lanterna do caçador nas paredes de um caso, à noite, a 3, 5, 8 e 12 m: a mesma cena sem
## sombra, com o mapa de 16 e com o de 32 bits. Escreve quanto da luz vira listra.
##   xvfb-run godot4 --path game --rendering-method gl_compatibility --fixed-fps 60 \
##     --script res://tools/lamp_shadow_cases.gd -- PASTA fazenda|mina|hospital|porto
extends SceneTree

const LAUNCHERS := {"fazenda": "fazenda/farm", "mina": "mina/mine", "hospital": "hospital/ward", "porto": "porto/port"}
const DISTANCES := [3.0, 5.0, 8.0, 12.0]
const EYE := 1.65

var folder := ""
var which := ""
var case: Node3D
var hunter: Node3D


func _initialize() -> void:
	_run.call_deferred()


func steps(count: int) -> void:
	for i in range(count):
		await physics_frame


func shot() -> Image:
	RenderingServer.render_loop_enabled = true
	for i in range(3):
		await process_frame
	var image := root.get_texture().get_image()
	RenderingServer.render_loop_enabled = false
	image.convert(Image.FORMAT_RGB8)
	return image


func origins() -> Array:
	var map: Node3D = case.map
	match which:
		"hospital": return [map.inn(1, 20.0, 0.05, 10.0), map.at("big_ward", -10.8, 0.03, -3.4)]
		"mina": return [map.spot(-9, -109, 0.1), map.at("refeitorio", 0.0, 0.1, 9.0)]
		"fazenda": return [map.at(20, 2, 0.1), map.at(0, -52, 0.1)]
	return [map.at("cinema", 3.0, -0.9, 21.0), map.at("cinema", 0.0, 0.05, 0.0), map.global_position + Vector3(-50, 0.3, 4)]


func _run() -> void:
	# Quadros não desenhados saem de graça; vale só com --fixed-fps e sem partículas de GPU.
	RenderingServer.render_loop_enabled = false
	root.size = Vector2i(960, 540)
	folder = OS.get_cmdline_user_args()[0]
	which = OS.get_cmdline_user_args()[1]
	var launcher: Node = load("res://scripts/cases/%s_launcher.gd" % LAUNCHERS[which]).new()
	launcher.name = which.capitalize()
	root.add_child(launcher)
	await steps(5)
	launcher._start = "--noite"
	launcher._knowing = true
	launcher._skip_ahead()
	await steps(3)
	launcher.run._finish_scene()
	await steps(20)
	case = launcher.world.case
	hunter = case.local_hunter
	if not hunter.lamp.visible:
		case._set_flashlight(true)
	await steps(40)
	case.notice_time = 0.0
	var number := 0
	for origin: Vector3 in origins():
		hunter.global_position = origin
		await steps(25)
		var wall := _find_wall(origin + Vector3.UP * EYE)
		if wall.is_empty():
			print("%s: sem parede a partir de %s" % [which, origin])
			continue
		number += 1
		launcher.world.forest.look_from(origin, true)
		launcher.world.undergrowth.look_from(origin, true)
		# Congela o caso: as três imagens mostram o mesmo instante.
		launcher.process_mode = Node.PROCESS_MODE_DISABLED
		for distance: float in DISTANCES:
			if distance > wall.length:
				continue
			hunter.global_position = wall.at - wall.way * distance - Vector3.UP * EYE
			hunter.rotation.y = atan2(-wall.way.x, -wall.way.z)
			hunter.head.rotation.x = 0.0
			hunter.force_update_transform()
			hunter.lamp.shadow_enabled = false
			var bare := await shot()
			hunter.lamp.shadow_enabled = true
			root.positional_shadow_atlas_16_bits = true
			var old := await shot()
			root.positional_shadow_atlas_16_bits = false
			var new := await shot()
			var name := "%s/%s%d_%02d_" % [folder, which, number, int(distance)]
			old.save_png(name + "16.png")
			new.save_png(name + "32.png")
			print("%s %d, %2d m: %5.2f%% listrado" % [which, number, int(distance), 100.0 * stripes(bare, old, new)])
		launcher.process_mode = Node.PROCESS_MODE_INHERIT
	quit()


func _find_wall(eye: Vector3) -> Dictionary:
	var best := {}
	for i in range(72):
		var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 72.0)
		var query := PhysicsRayQueryParameters3D.create(eye, eye + way * 24.0)
		query.exclude = [hunter.get_rid()]
		var hit := case.get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty() or hit.normal.dot(way) > -0.8:
			continue
		var length: float = eye.distance_to(hit.position)
		if best.is_empty() or absf(length - 13.0) < absf(best.length - 13.0):
			best = {"at": hit.position, "way": way, "length": length}
	return best


## Ponto que só o mapa de 16 bits escurece.
func stripes(bare: Image, old: Image, new: Image) -> float:
	var total := 0
	var dark := 0
	for x in range(0, bare.get_width(), 2):
		for y in range(0, bare.get_height(), 2):
			var clean := bare.get_pixel(x, y).get_luminance()
			if clean < 0.06:
				continue
			total += 1
			if old.get_pixel(x, y).get_luminance() < new.get_pixel(x, y).get_luminance() - clean * 0.1:
				dark += 1
	return float(dark) / maxi(total, 1)
