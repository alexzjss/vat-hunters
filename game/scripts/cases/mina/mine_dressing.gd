## A cara do acampamento: tábua escurecida, zinco enferrujado, lona nos buracos, plástico nas
## janelas, neve que o vento amontoou. Só enfeite; vãos, móveis que contam e provas são de
## mine_map.gd e mine_case.gd.
extends RefCounted

const Art := preload("res://scripts/world/art.gd")
const Builder := preload("res://scripts/world/builder.gd")

## nome -> [textura, metros, cor, rugosidade, metálico, dois lados]
const LOOKS := {
	"m_snow": ["world_snow", 3.0, "#c9d3dc", 0.85, 0.0, false], "m_board": ["old_planks", 1.5, "#c2b4a2", 0.95, 0.0, false],
	"m_board_gray": ["farm_wood", 1.5, "#b7b2a8", 0.95, 0.0, false], "m_batten": ["farm_wood", 1.2, "#7a6d5e", 0.95, 0.0, false],
	"m_zinc": ["world_iron", 1.3, "#8c8884", 0.6, 0.35, false], "m_zinc_rust": ["world_rustred", 1.5, "#a08a7c", 0.75, 0.2, false],
	"m_tarp": ["vila_burlap", 0.9, "#4b5a58", 0.7, 0.0, true], "m_tarp_ochre": ["vila_burlap", 0.9, "#6e5c3a", 0.75, 0.0, true],
	"m_blanket": ["hosp_fabric", 0.6, "#5d2f28", 1.0, 0.0, true], "m_blanket_gray": ["hosp_fabric", 0.6, "#676a6c", 1.0, 0.0, true],
	"m_wood": ["farm_wood", 1.7, "#b8aa98", 0.9, 0.0, false], "m_base": ["farm_stone", 2.0, "#8f8a82", 0.9, 0.0, false],
	"m_fur": ["bark", 0.5, "#94806c", 1.0, 0.0, false],
	"m_linen": ["hosp_fabric", 0.7, "#a9a69a", 1.0, 0.0, true],
}
const BOUNCE := 0.8
## Prédio -> remendos [lado, x, y, largura, altura, material, giro].
const PATCHES := {
	"refeitorio": [["front", 5.6, 1.0, 2.2, 1.5, "m_zinc_rust", 0.03], ["front", -4.1, 2.45, 1.7, 0.8, "m_zinc", -0.05], ["front", 7.7, 2.0, 1.3, 1.1, "m_tarp", 0.02],
		["left", 1.2, 1.2, 2.4, 1.7, "m_zinc", -0.03], ["right", -2.0, 1.6, 1.9, 1.5, "m_zinc_rust", 0.06], ["back", 4.0, 1.1, 2.6, 1.6, "m_zinc_rust", 0.02], ["back", -5.0, 1.9, 1.8, 1.2, "m_tarp_ochre", -0.04]],
	"alojamento": [["front", -5.2, 0.8, 1.2, 1.4, "m_zinc_rust", 0.04], ["front", 1.9, 2.3, 1.5, 0.9, "m_zinc", -0.03], ["right", 1.0, 1.1, 2.0, 1.7, "m_zinc_rust", 0.02],
		["left", -1.0, 1.5, 1.8, 1.3, "m_tarp", 0.05], ["back", 0.5, 1.3, 2.8, 1.5, "m_zinc", 0.02]],
	"enfermaria": [["front", -2.0, 1.2, 1.9, 1.5, "m_zinc", 0.03], ["front", 2.6, 0.9, 1.4, 1.3, "m_tarp_ochre", -0.05], ["left", 0.6, 1.4, 2.0, 1.4, "m_zinc_rust", 0.02], ["back", -3.4, 1.0, 1.2, 1.5, "m_zinc_rust", 0.02]],
	"chefe": [["front", 3.4, 0.9, 0.9, 1.3, "m_zinc", 0.03], ["right", 0.4, 1.4, 2.2, 1.5, "m_zinc_rust", -0.03], ["back", -1.6, 1.2, 2.0, 1.6, "m_zinc", 0.03]],
	"cabana": [["front", 1.6, 1.2, 1.1, 1.3, "m_zinc_rust", 0.05], ["left", 0.0, 1.3, 1.8, 1.4, "m_tarp", 0.02]],
	"deposito": [["left", 0.2, 1.1, 1.7, 1.3, "m_zinc_rust", -0.04]], "paiol": [],
}


static func load_skins() -> void:
	if Art._skins.has("m_plastic"):
		return
	for name: String in LOOKS:
		var look: Array = LOOKS[name]
		var skin := StandardMaterial3D.new()
		skin.albedo_color = Color(look[2])
		skin.albedo_texture = Art.map(look[0])
		skin.normal_texture = Art.map(look[0], "normal")
		skin.normal_enabled = skin.normal_texture != null
		skin.roughness = look[3]
		skin.metallic = look[4]
		skin.uv1_triplanar = true
		skin.uv1_world_triplanar = true
		skin.uv1_scale = Vector3.ONE / float(look[1])
		skin.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if look[5]:
			skin.cull_mode = BaseMaterial3D.CULL_DISABLED
		if name != "m_snow":
			# A neve em volta devolve luz às paredes que o céu não alcança: bounce() dá a cor da hora.
			skin.emission_enabled = true
			skin.emission = Color.BLACK
			skin.emission_texture = skin.albedo_texture
			skin.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			skin.emission_energy_multiplier = 1.0
		Art._skins[name] = skin
	var ice := StandardMaterial3D.new()
	ice.albedo_color = Color(0.72, 0.82, 0.9, 0.62)
	ice.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ice.roughness = 0.12
	Art._skins["m_ice"] = ice
	var plastic := StandardMaterial3D.new()
	plastic.albedo_color = Color(0.75, 0.74, 0.68, 0.34)
	plastic.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plastic.roughness = 0.28
	Art._skins["m_plastic"] = plastic


## Luz que a neve rebate, na cor da névoa desta hora.
static func bounce(tint: Color) -> void:
	for name: String in LOOKS:
		if name != "m_snow":
			var skin: StandardMaterial3D = Art._skins[name]
			skin.emission = Color(skin.albedo_color.r * tint.r, skin.albedo_color.g * tint.g, skin.albedo_color.b * tint.b) * BOUNCE


# --- formas ---

## Superfície suave a partir de uma função (u, v) -> ponto.
static func sheet(b: Builder, across: int, along: int, point: Callable, skin: String, solid := false) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var spots: Array[Vector3] = []
	for j in range(along + 1):
		for i in range(across + 1):
			spots.append(point.call(float(i) / across, float(j) / along))
	var row := across + 1
	var normals: Array[Vector3] = []
	for j in range(along + 1):
		for i in range(across + 1):
			var right := spots[j * row + mini(i + 1, across)] - spots[j * row + maxi(i - 1, 0)]
			var up := spots[mini(j + 1, along) * row + i] - spots[maxi(j - 1, 0) * row + i]
			normals.append(right.cross(up).normalized())
	var faces := PackedVector3Array()
	for j in range(along):
		for i in range(across):
			var a := j * row + i
			for k: int in [a, a + row, a + 1, a + 1, a + row, a + row + 1]:
				tool.set_normal(normals[k])
				tool.add_vertex(spots[k])
				faces.append(spots[k])
	b.add(tool.commit(), Transform3D.IDENTITY, skin)
	if solid:
		b.mesh_solid(faces)


## Cilindro ou cone; o de builder.gd sai com a lateral do avesso.
static func tube(b: Builder, radius: float, height: float, at: Vector3, skin: String, solid := true, turn := Vector3.ZERO, top := -1.0, sides := 12) -> void:
	var up := radius if top < 0.0 else top
	var h := height * 0.5
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(sides):
		var one := TAU * i / sides
		var two := TAU * (i + 1) / sides
		var da := Vector3(cos(one), 0, sin(one))
		var dc := Vector3(cos(two), 0, sin(two))
		for corner: Array in [[da, radius, -h], [dc, up, h], [da, up, h], [da, radius, -h], [dc, radius, -h], [dc, up, h]]:
			tool.set_normal(corner[0])
			tool.add_vertex(corner[0] * corner[1] + Vector3(0, corner[2], 0))
		for cap: Array in [[Vector3.UP, h, up, da, dc], [Vector3.DOWN, -h, radius, dc, da]]:
			for p: Vector3 in [Vector3.ZERO, cap[3], cap[4]]:
				tool.set_normal(cap[0])
				tool.add_vertex(p * cap[2] + Vector3(0, cap[1], 0))
	var pose := Transform3D(Basis.from_euler(turn), at)
	b.add(tool.commit(), pose, skin)
	if solid:
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		b._collide(shape, pose)


static func _noise(seed_value: int, frequency := 0.35) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = seed_value
	noise.frequency = frequency
	noise.fractal_octaves = 3
	return noise


## Neve amontoada de `a` até `c`. `lean`: encostada numa parede, à esquerda de quem anda.
static func bank(b: Builder, a: Vector2, c: Vector2, wide: float, tall: float, seed_value: int, lean := false) -> void:
	var way := (c - a).normalized()
	var over := Vector2(-way.y, way.x)
	var noise := _noise(seed_value)
	var long := a.distance_to(c)
	sheet(b, 7, maxi(2, int(long / 0.65)), func(u: float, v: float) -> Vector3:
		var rough := noise.get_noise_2d(v * long, u * wide)
		var side := (u if lean else u - 0.5) * wide * (1.0 + 0.35 * noise.get_noise_1d(v * long + 40.0))
		var p := a + way * v * long + over * side
		var swell: float = pow(1.0 - u, 1.7) if lean else pow(sin(u * PI), 1.25)
		var ends := smoothstep(0.0, 0.14, v) * smoothstep(1.0, 0.86, v)
		return Vector3(p.x, b.ground(p.x, p.y) - 0.07 + maxf(0.0, tall * swell * ends * (1.0 + 0.75 * rough)), p.y), "m_snow", tall > 0.45)


## Neve de telhado, com falhas onde o vento ou o calor deixou o zinco à mostra.
static func roof_snow(b: Builder, size: Vector2, rise: float, at: Vector3, seed_value: int, hot := Vector2.INF) -> void:
	var half := size.y * 0.5 + 0.42
	var peak := rise
	var slope := rise / (size.y * 0.5)
	var noise := _noise(seed_value, 0.28)
	for side: float in [-1.0, 1.0]:
		sheet(b, int(size.x / 0.55), 9, func(u: float, v: float) -> Vector3:
			var x := (u - 0.5) * (size.x + 0.86) * -side
			var z := side * v * half
			var deep := 0.13 + 0.26 * noise.get_noise_2d(x, z + 30.0) - 0.05 * v
			if hot.is_finite():
				deep -= 0.3 * smoothstep(1.7, 0.5, Vector2(x, z).distance_to(hot))
			# Rente às bordas ela some debaixo da telha; no beiral, vira um rolo.
			deep *= smoothstep(0.0, 0.05, u) * smoothstep(1.0, 0.95, u)
			var y := peak - absf(z) * slope + 0.1 + (deep if v < 0.99 else -0.1)
			return at + Vector3(x, y, z), "m_snow")


static func tarp(b: Builder, a: Vector3, c: Vector3, d: Vector3, e: Vector3, sag: float, skin: String, seed_value: int) -> void:
	var noise := _noise(seed_value, 0.9)
	sheet(b, 10, 10, func(u: float, v: float) -> Vector3:
		var p := a.lerp(c, u).lerp(e.lerp(d, u), v)
		return p + Vector3(0.03 * noise.get_noise_2d(v * 5.0, u * 4.0), 0.09 * noise.get_noise_2d(u * 5.0, v * 5.0) - sag * sin(u * PI) * sin(v * PI), 0.0), skin)


static func icicles(b: Builder, from: Vector3, to: Vector3, seed_value: int, long := 0.45) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_value
	for i in range(int(from.distance_to(to) / 0.16)):
		if dice.randf() < 0.45:
			continue
		var tall := dice.randf_range(0.08, long) * dice.randf_range(0.5, 1.0)
		var at := from.lerp(to, dice.randf())
		tube(b, 0.003, tall, at - Vector3(0, tall * 0.5, 0), "m_ice", false, Vector3.ZERO, dice.randf_range(0.012, 0.028), 5)


static func wire(b: Builder, a: Vector3, c: Vector3, sag := 0.6) -> void:
	var last := a
	for i in range(1, 9):
		var v := i / 8.0
		var p := a.lerp(c, v) - Vector3(0, sag * 4.0 * v * (1.0 - v), 0)
		var way := p - last
		b.box(Vector3(0.018, 0.018, way.length()), (p + last) * 0.5, "tar", false, Basis.looking_at(way.normalized()).get_euler())
		last = p


static func logs(b: Builder, at: Vector3, yaw: float, wide: int, rows: int, long := 0.45) -> void:
	var basis := Basis(Vector3.UP, yaw)
	for r in range(rows):
		for i in range(wide - r % 2):
			var fat := 0.075 + 0.02 * sin(i * 2.7 + r * 1.3)
			tube(b, fat, long, at + basis * Vector3((i + 0.5 * (r % 2)) * 0.165, 0.085 + r * 0.142, 0.03 * sin(i * 5.1 + r)), "m_wood" if (i + r) % 3 else "m_batten", false, Vector3(PI * 0.5, yaw, 0), -1.0, 8)
	b.block(Vector3(wide * 0.165, rows * 0.142 + 0.1, long), Transform3D(basis, at + basis * Vector3(wide * 0.0825 - 0.08, rows * 0.071, 0)))


static func smoke(b: Builder, at: Vector3) -> void:
	var puffs := CPUParticles3D.new()
	puffs.amount = 16
	puffs.lifetime = 7.0
	puffs.preprocess = 7.0
	puffs.direction = Vector3(0.25, 1, 0.1)
	puffs.spread = 9.0
	puffs.gravity = Vector3(0.22, 0.05, 0.05)
	puffs.initial_velocity_min = 0.7
	puffs.initial_velocity_max = 1.1
	puffs.scale_amount_min = 0.7
	puffs.scale_amount_max = 1.3
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.25))
	grow.add_point(Vector2(1, 1.0))
	puffs.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.34), Color(1, 1, 1, 0.0)])
	fade.offsets = PackedFloat32Array([0.0, 0.15, 1.0])
	puffs.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2(2.4, 2.4)
	var skin := StandardMaterial3D.new()
	skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	skin.vertex_color_use_as_albedo = true
	skin.albedo_color = Color("#6f7680")
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	var edge := Gradient.new()
	edge.colors = PackedColorArray([Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	soft.gradient = edge
	skin.albedo_texture = soft
	skin.disable_receive_shadows = true
	quad.material = skin
	puffs.mesh = quad
	puffs.position = at
	puffs.visibility_range_end = 240.0
	puffs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.root.add_child(puffs)


## Chaminé de lata, com fuligem em volta e fumaça.
static func stovepipe(b: Builder, at: Vector3, tall: float) -> void:
	tube(b, 0.1, tall, at + Vector3(0, tall * 0.5, 0), "rust", false)
	tube(b, 0.2, 0.06, at + Vector3(0, tall + 0.14, 0), "m_zinc_rust", false, Vector3.ZERO, 0.05)
	tube(b, 0.105, 0.5, at + Vector3(0, tall - 0.25, 0), "tar", false)
	smoke(b, at + Vector3(0, tall + 0.3, 0))


# --- por fora ---

static func outside(id: String, b: Builder, y: float, size: Vector3, look: Dictionary) -> void:
	var turns := {"front": 0.0, "back": PI, "right": PI * 0.5, "left": -PI * 0.5}
	var seed_value := hash(id) % 900
	for side: String in turns:
		var deep := (size.z if side in ["front", "back"] else size.x) * 0.5
		var long := size.x if side in ["front", "back"] else size.z
		var face := Transform3D(Basis(Vector3.UP, turns[side]), Vector3(0, y, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, deep))
		var holes: Array = look.get(side, [])
		# Ripas sobre a junta das tábuas.
		if id != "paiol":
			var x := -long * 0.5 + 0.5
			while x < long * 0.5 - 0.3:
				if not holes.any(func(hole: Dictionary) -> bool: return absf(hole.x - x) < hole.w * 0.5 + 0.14):
					var tall := size.y - 0.08 * absf(sin(x * 5.0 + seed_value))
					b.box(Vector3(0.055, tall, 0.03), face * Vector3(x, tall * 0.5, 0.095), "m_batten", false, Vector3(0, turns[side], 0.006 * sin(x * 9.0)))
				x += 0.56
		for hole: Dictionary in holes:
			if hole.kind == "lit":
				# Plástico pregado por fora, estufado pelo vento.
				var middle := Vector3(hole.x, hole.y + hole.h * 0.5, 0.17)
				b.box(Vector3(hole.w + 0.16, hole.h + 0.16, 0.012), face * middle, "m_plastic", false, Vector3(0, turns[side], 0))
				for v: float in [-1.0, 1.0]:
					b.box(Vector3(hole.w + 0.22, 0.045, 0.03), face * (middle + Vector3(0, v * (hole.h * 0.5 + 0.06), 0.015)), "m_board", false, Vector3(0, turns[side], 0.02 * v))
					b.box(Vector3(0.045, hole.h + 0.2, 0.03), face * (middle + Vector3(v * (hole.w * 0.5 + 0.06), 0, 0.015)), "m_board", false, Vector3(0, turns[side], 0))
				b.box(Vector3(hole.w + 0.2, 0.09, 0.16), face * (middle + Vector3(0, -hole.h * 0.5 - 0.02, 0.0)), "m_snow", false, Vector3(0, turns[side], 0))
		for patch: Array in PATCHES[id]:
			if patch[0] != side:
				continue
			var at := Vector3(patch[1], patch[2], 0.13)
			var wide: float = patch[3]
			var high: float = patch[4]
			var tilt := Vector3(0, turns[side], patch[6])
			if String(patch[5]).begins_with("m_tarp"):
				var corner := func(u: float, v: float) -> Vector3: return face * (at + Vector3(u * wide * 0.5, v * high * 0.5, 0.0))
				tarp(b, corner.call(-1.0, 1.0), corner.call(1.0, 1.0), corner.call(0.95, -1.1), corner.call(-0.9, -1.0), 0.0, patch[5], seed_value)
				b.box(Vector3(wide + 0.1, 0.05, 0.03), face * (at + Vector3(0, high * 0.5, 0.02)), "m_board", false, tilt)
			else:
				b.box(Vector3(wide, high, 0.02), face * at, patch[5], false, tilt)
				for i in range(int(wide / 0.17)):
					b.box(Vector3(0.05, high, 0.028), face * (at + Vector3(-wide * 0.5 + 0.09 + i * 0.17, 0, 0.012)), patch[5], false, tilt)
	var rise := size.z * 0.22
	var top := Vector3(0, y + size.y - 0.03, 0)
	var hot := Vector2.INF
	match id:
		"refeitorio": hot = Vector2(2.4, -3.65)
		"alojamento": hot = Vector2(4.9, -2.6)
		"enfermaria": hot = Vector2(-3.8, -2.4)
		"chefe": hot = Vector2(3.4, -2.3)
		"cabana": hot = Vector2(1.4, -1.4)
	roof_snow(b, Vector2(size.x, size.z), rise, top + Vector3(0, 0.08, 0), seed_value, hot)
	if hot.is_finite() and id != "refeitorio":
		var under := rise * (1.0 - absf(hot.y) / (size.z * 0.5))
		stovepipe(b, top + Vector3(hot.x, under - 0.2, hot.y), 1.5)
	# Lona estendida sobre o canto que entrava água, com pedras em cima.
	if id in ["refeitorio", "alojamento", "enfermaria"]:
		var slope := rise / (size.z * 0.5)
		var way := -1.0 if id == "enfermaria" else 1.0
		var on := func(x: float, z: float) -> Vector3: return top + Vector3(x, rise - absf(z) * slope + 0.32, z * way)
		var x0 := -size.x * 0.44
		tarp(b, on.call(x0, 0.5), on.call(x0 + 3.4, 0.4), on.call(x0 + 3.1, size.z * 0.5 + 0.5), on.call(x0 - 0.1, size.z * 0.5 + 0.55), 0.04, "m_tarp" if id != "alojamento" else "m_tarp_ochre", seed_value + 3)
		for i in range(4):
			b.rock(Vector3(0.3, 0.2, 0.26), on.call(x0 + 0.4 + i * 0.85, size.z * 0.36), 60 + i, "stone", false)
	for way: float in [-1.0, 1.0]:
		var edge := top + Vector3(0, -0.12, way * (size.z * 0.5 + 0.44))
		icicles(b, edge - Vector3(size.x * 0.5, 0, 0), edge + Vector3(size.x * 0.5, 0, 0), seed_value + int(way), 0.5)
	# Neve contra as paredes; a entrada fica varrida.
	var w := size.x * 0.5 + 0.1
	var d := size.z * 0.5 + 0.1
	bank(b, Vector2(-w, -d - 0.6), Vector2(-w, d + 0.6), 2.3, 1.25, seed_value + 5, true)
	bank(b, Vector2(w, d + 0.6), Vector2(w, -d - 0.6), 2.3, 1.1, seed_value + 6, true)
	for side: String in ["front", "back"]:
		var way := 1.0 if side == "front" else -1.0
		var doors: Array = (look.get(side, []) as Array).filter(func(hole: Dictionary) -> bool: return hole.kind in ["open", "door"])
		if doors.is_empty():
			bank(b, Vector2(-w * way, d * way), Vector2(w * way, d * way), 1.9, 0.95, seed_value + 7, true)
			continue
		var gap := float(doors[0].x) * way
		for part: Array in [[-w, gap - 1.3], [gap + 1.3, w]]:
			if part[1] - part[0] > 1.0:
				var from := Vector2(part[0], d * way)
				var to := Vector2(part[1], d * way)
				bank(b, from if way > 0.0 else to, to if way > 0.0 else from, 1.1, 0.4, seed_value + 8, true)
		# Lampião sobre a porta.
		if id in ["alojamento", "enfermaria", "chefe"]:
			b.prop("vila/vintage_oil_lamp", Vector3(gap + 0.95, y + 1.75, (d + 0.12) * way), 0.0, 0.42)
			b.box(Vector3(0.04, 0.04, 0.3), Vector3(gap + 0.95, y + 2.2, d * way), "rust", false)


# --- por dentro ---

static func inside(id: String, b: Builder, y: float, size: Vector3) -> void:
	var back := -size.z * 0.5
	# Vigas e tesouras, para o forro não ser uma tampa lisa.
	var x := -size.x * 0.5 + 1.5
	while x < size.x * 0.5:
		b.box(Vector3(0.12, 0.16, size.z - 0.3), Vector3(x, y + size.y - 0.13, 0), "m_batten", false)
		x += 2.4
	match id:
		"refeitorio":
			b.lamp(Vector3(1.6, y + 2.5, 1.2), Color("#ffb566"), 2.2, 9.0)
			logs(b, Vector3(3.1, y, back + 0.6), 0.0, 6, 5)
			b.box(Vector3(1.4, 0.05, 1.4), Vector3(2.4, y + 0.045, back + 1.1), "m_zinc_rust", false)
			for i in range(5):
				tube(b, 0.13 - 0.012 * i, 0.03, Vector3(0.2 + i * 0.3, y + 1.75 - 0.02 * (i % 2), back + 0.16), "tar", false, Vector3(PI * 0.5, 0, 0), -1.0, 14)
				b.box(Vector3(0.025, 0.2, 0.015), Vector3(0.2 + i * 0.3, y + 1.95, back + 0.14), "tar", false)
			for i in range(3):
				b.rock(Vector3(0.6, 0.75, 0.45), Vector3(0.0 + i * 0.52, y + 0.3, back + 0.5), 71 + i, "cloth", false)
			tarp(b, Vector3(-7.5, y + 0.86, 0.24), Vector3(-2.9, y + 0.86, 0.24), Vector3(-2.88, y + 0.86, 1.37), Vector3(-7.52, y + 0.86, 1.37), 0.0, "m_linen", 12)
			for i in range(5):
				tube(b, 0.1, 0.02, Vector3(-6.9 + i * 0.85, y + 0.88, 0.6 + 0.4 * (i % 2)), "white", false, Vector3.ZERO, 0.12, 14)
				tube(b, 0.035, 0.09, Vector3(-6.6 + i * 0.85, y + 0.92, 0.75 + 0.3 * (i % 2)), "chrome", false, Vector3.ZERO, -1.0, 9)
			b.box(Vector3(1.5, 0.05, 0.3), Vector3(3.4, y + 1.7, back + 0.22), "planks", false)
			for i in range(6):
				tube(b, 0.05, 0.14, Vector3(2.85 + i * 0.21, y + 1.8, back + 0.22), ["paint_red", "paint_cream", "rust"][i % 3], false, Vector3.ZERO, -1.0, 9)
			b.prop("vila/wicker_basket_01", Vector3(3.8, y + 0.9, 0.5), 0.6, 0.36)
			b.box(Vector3(0.5, 0.8, 0.03), Vector3(4.28, y + 1.2, 2.9), "m_linen", false, Vector3(0, PI * 0.5, 0))
		"alojamento":
			for i in range(4):
				var bed := -4.6 + i * 3.05
				var skin: String = ["m_blanket", "m_blanket_gray", "m_blanket_gray", "m_blanket"][i]
				# A cama de Davi, a primeira, está sempre feita.
				if i == 0:
					b.box(Vector3(0.94, 0.05, 1.3), Vector3(bed, y + 0.58, -1.9), skin, false)
				else:
					tarp(b, Vector3(bed - 0.52, y + 0.66, -2.5), Vector3(bed + 0.5, y + 0.63, -2.55), Vector3(bed + 0.62, y + 0.42, -1.2), Vector3(bed - 0.45, y + 0.6, -1.3), 0.06, skin, 20 + i)
				b.rock(Vector3(0.6, 0.2, 0.36), Vector3(bed, y + 0.63, -2.85), 81 + i, "m_linen", false)
				b.box(Vector3(0.9, 0.04, 0.05), Vector3(bed, y + 1.75, back + 0.13), "m_batten", false)
				for k in range(1 + i % 3):
					tarp(b, Vector3(bed - 0.3 + k * 0.3, y + 1.74, back + 0.18), Vector3(bed - 0.02 + k * 0.3, y + 1.74, back + 0.18), Vector3(bed + 0.03 + k * 0.3, y + 0.95, back + 0.2), Vector3(bed - 0.34 + k * 0.3, y + 0.98, back + 0.2), 0.0, ["m_tarp", "cloth", "m_tarp_ochre"][(i + k) % 3], 30 + i + k)
			b.prop("barrel_stove", Vector3(4.9, y, -2.6), 0.0, 1.0, Vector3(0.6, 1.0, 0.6))
			tube(b, 0.09, 2.2, Vector3(4.9, y + 1.95, -2.7), "rust", false)
			b.lamp(Vector3(4.7, y + 0.7, -1.9), Color("#ff8a3a"), 1.0, 3.5)
			wire(b, Vector3(-5.9, y + 2.35, 0.2), Vector3(5.9, y + 2.35, 0.2), 0.12)
			for i in range(5):
				b.box(Vector3(0.1, 0.32, 0.02), Vector3(-1.5 + i * 0.42, y + 2.12, 0.2), ["m_linen", "m_blanket_gray", "cloth"][i % 3], false, Vector3(0, 0.2 * i, 0))
			tube(b, 0.16, 0.42, Vector3(4.55, y + 0.21, 1.9), "m_board", false)
			tube(b, 0.16, 0.42, Vector3(2.5, y + 0.21, 1.3), "m_board", false)
		"enfermaria":
			b.rock(Vector3(0.62, 0.2, 0.4), Vector3(-2.8, y + 0.62, 2.35), 91, "m_linen", false)
			tarp(b, Vector3(-3.3, y + 0.66, 2.1), Vector3(-2.3, y + 0.62, 2.1), Vector3(-2.2, y + 0.5, 0.95), Vector3(-3.35, y + 0.55, 0.9), 0.05, "m_blanket_gray", 93)
			wire(b, Vector3(-1.5, y + 2.2, 3.4), Vector3(-1.5, y + 2.2, 0.6), 0.03)
			tarp(b, Vector3(-1.5, y + 2.2, 3.3), Vector3(-1.5, y + 2.2, 1.7), Vector3(-1.45, y + 0.35, 1.8), Vector3(-1.55, y + 0.35, 3.3), 0.0, "m_linen", 94)
			b.box(Vector3(0.45, 1.8, 1.1), Vector3(-4.1, y + 0.9, -0.6), "white")
			b.box(Vector3(0.03, 1.5, 0.95), Vector3(-3.86, y + 0.98, -0.6), "glass", false)
			for i in range(8):
				tube(b, 0.035, 0.13, Vector3(1.8 + (i % 4) * 0.22 + 0.05 * (i / 4), y + 1.52 + 0.4 * (i / 4), 3.25), ["paint_cream", "glass", "rust"][i % 3], false, Vector3.ZERO, -1.0, 9)
			for k in range(2):
				b.box(Vector3(1.2, 0.04, 0.24), Vector3(2.2, y + 1.43 + 0.4 * k, 3.25), "planks", false)
			b.prop("barrel_stove", Vector3(-3.8, y, -2.4), 0.0, 0.9, Vector3(0.6, 0.9, 0.6))
			b.lamp(Vector3(-3.4, y + 0.7, -1.9), Color("#ff8a3a"), 0.8, 3.0)
			tube(b, 0.15, 0.3, Vector3(-1.95, y + 0.15, 1.2), "white", false, Vector3.ZERO, -1.0, 14)
		"chefe":
			tarp(b, Vector3(-3.6, y + 0.66, -2.0), Vector3(-2.6, y + 0.62, -2.0), Vector3(-2.5, y + 0.45, -0.5), Vector3(-3.6, y + 0.6, -0.5), 0.05, "m_blanket", 95)
			b.box(Vector3(1.5, 1.0, 0.015), Vector3(-0.9, y + 1.65, back + 0.1), "m_linen", false)
			for i in range(5):
				b.box(Vector3(0.5 + 0.13 * (i % 3), 0.006, 0.01), Vector3(-1.0 + 0.1 * (i % 2), y + 1.35 + i * 0.14, back + 0.115), "tar", false, Vector3(0, 0, 0.5 * sin(i * 2.0)))
			b.prop("vila/vintage_oil_lamp", Vector3(0.25, y + 0.76, back + 0.75), 0.0, 0.4)
			b.prop("vila/wooden_stool_01", Vector3(2.3, y, back + 1.7), 0.3, 0.5)
			b.box(Vector3(0.6, 0.65, 0.55), Vector3(3.55, y + 0.33, -0.4), "paint_green")
			tube(b, 0.05, 0.04, Vector3(3.23, y + 0.4, -0.4), "chrome", false, Vector3(0, 0, PI * 0.5))
			b.prop("barrel_stove", Vector3(3.4, y, -2.3), 0.0, 0.9, Vector3(0.6, 0.9, 0.6))
			b.lamp(Vector3(3.0, y + 0.7, -1.9), Color("#ff8a3a"), 0.8, 3.0)
		"cabana":
			b.prop("farm/sledgehammer_01", Vector3(-2.2, y + 0.1, -1.9), 0.4, 0.95)
			b.box(Vector3(1.3, 0.72, 0.6), Vector3(-1.5, y + 0.36, -2.0), "m_board")
			logs(b, Vector3(0.3, y, -2.1), 0.0, 4, 3)
		"deposito":
			b.prop("vila/rusted_spade_01", Vector3(-1.6, y + 0.05, -1.6), 0.5, 1.1)
			b.prop("farm/sledgehammer_01", Vector3(-1.2, y + 0.05, -1.7), 0.2, 1.0)


# --- terreiro ---

static func yard(b: Builder, put: Callable) -> void:
	# Fios do gerador para cada barracão, em postes de tronco.
	var ends := {"refeitorio": put.call(9.0, -90.0, 3.3), "chefe": put.call(42.2, -85.2, 3.1), "alojamento": put.call(-36.0, -82.0, 3.1), "enfermaria": put.call(-37.6, -109.0, 3.1)}
	var poles := [put.call(17, -79, 0.0), put.call(33, -79, 0.0), put.call(-16, -84, 0.0), put.call(-27, -97, 0.0)]
	for foot: Vector3 in poles:
		tube(b, 0.1, 5.2, foot + Vector3(0, 2.4, 0), "m_batten", true, Vector3(0.02, 0, 0.03), 0.07, 8)
		b.box(Vector3(0.8, 0.09, 0.09), foot + Vector3(0, 4.7, 0), "m_batten", false)
	var tip := func(i: int) -> Vector3: return poles[i] + Vector3(0, 4.72, 0)
	for run: Array in [[put.call(26, -72, 2.2), tip.call(0)], [put.call(26, -72, 2.2), tip.call(1)], [tip.call(1), ends.chefe], [tip.call(0), ends.refeitorio], [tip.call(0), tip.call(2)], [tip.call(2), ends.alojamento], [tip.call(2), tip.call(3)], [tip.call(3), ends.enfermaria]]:
		wire(b, run[0], run[1], 0.5)
	# Gerador: caixa, motor, escape e o pano que esconde o brilho de quem passa na estrada.
	var gen: Vector3 = put.call(26, -72, 0.0)
	tube(b, 0.05, 1.5, gen + Vector3(0.7, 1.8, 0.2), "rust", false)
	tube(b, 0.28, 0.5, gen + Vector3(-1.0, 0.5, 0), "tar", false, Vector3(0, 0, PI * 0.5))
	for i in range(6):
		b.box(Vector3(0.03, 0.6, 0.02), gen + Vector3(-0.5 + i * 0.16, 0.65, 0.51), "tar", false)
	tarp(b, gen + Vector3(-1.75, 2.3, -1.35), gen + Vector3(1.75, 2.3, -1.35), gen + Vector3(1.9, 0.3, -1.6), gen + Vector3(-1.8, 0.35, -1.7), 0.0, "m_tarp", 41)
	# Lenha, cepo e machado ao lado do refeitório.
	logs(b, put.call(12.2, -91.0, 0.0), PI * 0.5, 14, 7, 0.5)
	var stump: Vector3 = put.call(13.8, -87.2, 0.0)
	tube(b, 0.27, 0.5, stump + Vector3(0, 0.22, 0), "m_batten", true, Vector3.ZERO, 0.25, 12)
	var axe := b.prop("farm/wooden_axe", stump + Vector3(0, 0.45, 0), 0.7, 0.7)
	axe.rotation.z = 0.5
	for i in range(7):
		b.box(Vector3(0.09, 0.05, 0.28), stump + Vector3(cos(i * 2.4) * (0.5 + 0.08 * i), 0.04, sin(i * 2.4) * (0.5 + 0.08 * i)), "m_wood", false, Vector3(0, i * 1.1, 0.1))
	for spot: Array in [[11.6, -96.6, "world/barrel_03"], [12.3, -97.1, "world/barrel_03"], [-10.8, -97.6, "world/Barrel_01"], [51.4, -86.2, "world/barrel_03"], [28.8, -73.2, "world/Barrel_01"]]:
		var foot: Vector3 = put.call(spot[0], spot[1], 0.0)
		b.prop(spot[2], foot, spot[0], 0.93, Vector3(0.6, 0.93, 0.6))
		b.rock(Vector3(0.6, 0.18, 0.6), foot + Vector3(0, 0.94, 0), int(absf(spot[0]) * 3), "m_snow", false)
	# O carro da turma, escondido da estrada debaixo da capa e da neve.
	var car: Vector3 = put.call(30.0, -108.0, 0.0)
	b.prop("world/covered_car", car, 0.5, 4.38, Vector3(1.8, 1.4, 4.2))
	b.rock(Vector3(1.7, 0.45, 2.2), car + Vector3(0, 1.35, 0.1), 44, "m_snow", false)
	bank(b, Vector2(car.x - 3.0, car.z + 2.2), Vector2(car.x + 2.8, car.z + 2.6), 2.2, 0.7, 45)
	# Trenós de minério perto do depósito.
	for i in range(2):
		var sled: Vector3 = put.call(77.0 - i * 3.2, -55.5 - i, 0.0)
		for side: float in [-0.35, 0.35]:
			b.box(Vector3(0.07, 0.1, 1.9), sled + Vector3(side, 0.12, 0), "m_batten", false)
		b.box(Vector3(0.95, 0.05, 1.5), sled + Vector3(0, 0.22, 0), "m_board")
		for k in range(3):
			b.rock(Vector3(0.5, 0.42, 0.45), sled + Vector3(0.12 * (k % 2), 0.4, -0.45 + k * 0.45), 51 + k + i * 4, "m_tarp_ochre", false)
	# Varal de roupa dura de gelo.
	var a: Vector3 = put.call(-51.5, -76.5, 0.0)
	var c: Vector3 = put.call(-57.5, -75.5, 0.0)
	for foot: Vector3 in [a, c]:
		tube(b, 0.05, 2.1, foot + Vector3(0, 1.0, 0), "m_batten", true, Vector3.ZERO, -1.0, 7)
	wire(b, a + Vector3(0, 2.0, 0), c + Vector3(0, 2.0, 0), 0.12)
	for i in range(4):
		var p := (a + Vector3(0, 1.93, 0)).lerp(c + Vector3(0, 1.93, 0), 0.16 + i * 0.22)
		var way := (c - a).normalized()
		tarp(b, p, p + way * 0.75, p + way * 0.7 + Vector3(0, -0.85 - 0.2 * (i % 2), 0.1), p + way * 0.04 + Vector3(0, -0.9, 0.06), 0.02, ["m_linen", "m_blanket_gray", "m_tarp_ochre", "m_tarp_ochre"][i], 47 + i)
		icicles(b, p + Vector3(0, -0.88, 0.06), p + way * 0.7 + Vector3(0, -0.88, 0.08), 49 + i, 0.2)


## Valas pisadas entre as portas: a neve tirada vira muro dos dois lados.
static func trench(b: Builder, from: Vector2, to: Vector2, put: Callable, seed_value: int) -> void:
	var over := (to - from).normalized().orthogonal()
	for side: float in [-1.0, 1.0]:
		var a: Vector3 = put.call(from.x + over.x * side * 1.75, from.y + over.y * side * 1.75, 0.0)
		var c: Vector3 = put.call(to.x + over.x * side * 1.75, to.y + over.y * side * 1.75, 0.0)
		bank(b, Vector2(a.x, a.z), Vector2(c.x, c.z), 1.9, 0.85, seed_value + int(side))


## A ursa morta de fome, que alguém apontou como culpada: encolhida, costelas à mostra, meio coberta.
static func bear(b: Builder, at: Vector3) -> void:
	b.rock(Vector3(2.0, 1.0, 1.15), at + Vector3(0, 0.38, 0), 5, "m_fur")
	b.rock(Vector3(0.95, 0.85, 0.95), at + Vector3(0.85, 0.42, 0.1), 6, "m_fur", false)
	b.rock(Vector3(0.62, 0.5, 0.5), at + Vector3(1.42, 0.3, 0.32), 7, "m_fur", false)
	b.rock(Vector3(0.36, 0.22, 0.24), at + Vector3(1.74, 0.2, 0.42), 8, "m_fur", false)
	b.rock(Vector3(0.1, 0.08, 0.1), at + Vector3(1.9, 0.22, 0.46), 9, "black", false)
	for side: float in [-1.0, 1.0]:
		b.rock(Vector3(0.16, 0.18, 0.1), at + Vector3(1.32, 0.56, 0.32 + side * 0.18), 10, "m_fur", false)
	for leg: Array in [[0.8, 0.75, 0.5], [0.35, 0.8, 0.9], [-0.7, 0.7, -0.4], [-0.95, 0.5, 0.2]]:
		tube(b, 0.13, 0.85, at + Vector3(leg[0], 0.14, leg[1]), "m_fur", false, Vector3(PI * 0.5, leg[2], 0), 0.09, 10)
		for claw in range(4):
			tube(b, 0.012, 0.09, at + Vector3(leg[0] + sin(leg[2]) * 0.44 - 0.05 + claw * 0.035, 0.08, leg[1] + 0.44), "tar", false, Vector3(PI * 0.5, 0, 0), 0.002, 5)
	b.rock(Vector3(0.85, 0.5, 0.16), at + Vector3(-0.15, 0.48, 0.46), 11, "paint_red", false)
	for i in range(7):
		tube(b, 0.02, 0.5, at + Vector3(-0.5 + i * 0.12, 0.52, 0.58 - 0.02 * absf(i - 3.0)), "paint_cream", false, Vector3(-0.35, 0, 0.12), 0.014, 7)
	b.rock(Vector3(1.7, 0.3, 0.8), at + Vector3(-0.1, 0.86, -0.18), 12, "m_snow", false)
	bank(b, Vector2(at.x + 1.6, at.z - 0.5), Vector2(at.x - 1.8, at.z - 0.5), 1.5, 0.75, 13, true)
