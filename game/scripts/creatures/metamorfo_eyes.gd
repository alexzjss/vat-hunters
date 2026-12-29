## Os olhos brancos pintados na própria superfície do rosto: copia os triângulos
## das órbitas do modelo, com os mesmos ossos, e desenha neles a amêndoa leitosa.
## Só a instantânea enxerga (camada de foto).
extends RefCounted

const LAYER := 1 << 18
## Centro de cada olho e meia-largura/altura, em metros na figura (frente = -Z).
const FACES := {
	"faceless": {"eyes": [Vector2(0.0284, 1.706), Vector2(-0.0338, 1.706)], "size": Vector2(0.0165, 0.0078)},
	"hunter_1": {"eyes": [Vector2(0.034, 1.654), Vector2(-0.039, 1.655)], "size": Vector2(0.0135, 0.0062)},
	"hunter_2": {"eyes": [Vector2(0.034, 1.667), Vector2(-0.034, 1.667)], "size": Vector2(0.0135, 0.0062)},
	# Moradores: só pele e globo, para cabelo e sobrancelha não ficarem brancos.
	"lurdes": {"eyes": [Vector2(0.0315, 1.624), Vector2(-0.0315, 1.624)], "size": Vector2(0.013, 0.0058), "skin_only": true},
	"baltazar": {"eyes": [Vector2(0.0282, 1.635), Vector2(-0.0282, 1.635)], "size": Vector2(0.012, 0.0055), "skin_only": true},
	"nico": {"eyes": [Vector2(0.0317, 1.619), Vector2(-0.0317, 1.619)], "size": Vector2(0.013, 0.0055), "skin_only": true},
	"moraes": {"eyes": [Vector2(0.0302, 1.630), Vector2(-0.0302, 1.630)], "size": Vector2(0.013, 0.0058), "skin_only": true},
	"irene": {"eyes": [Vector2(0.0311, 1.623), Vector2(-0.0311, 1.623)], "size": Vector2(0.013, 0.0058), "skin_only": true},
}
## Olho "aceso" (2,2), escolhido pelo Alex: estoura no flash.
const SURFACE_LIFT := 0.0007
const CODE := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, fog_disabled, cull_back;

uniform float lift = 0.0004;
uniform float glow = 2.2;

void vertex() {
	VERTEX += NORMAL * lift;
}

void fragment() {
	// UV2: posição dentro do olho, -1 a 1 na abertura das pálpebras.
	float lid = abs(UV2.y) - (1.0 - UV2.x * UV2.x);
	float open = smoothstep(0.12, -0.22, lid);
	float socket = smoothstep(0.95, 0.0, lid) * smoothstep(1.55, 1.0, abs(UV2.x));
	float depth = clamp(-lid, 0.0, 1.0);
	float vein = sin(UV2.x * 23.0 + sin(UV2.y * 17.0) * 2.0) * sin(UV2.y * 29.0);
	// Branco sujo, sombreado sob a pálpebra de cima, com o fantasma de uma íris.
	vec3 milk = mix(vec3(0.22, 0.18, 0.18), vec3(0.74, 0.76, 0.77), smoothstep(0.0, 0.85, depth));
	milk *= 1.0 - 0.38 * smoothstep(-0.1, -0.8, UV2.y);
	float iris = length(UV2 * vec2(2.3, 1.15));
	milk *= 1.0 - 0.2 * smoothstep(1.0, 0.75, iris);
	milk += vec3(0.1) * smoothstep(0.28, 0.0, length((UV2 - vec2(0.18, 0.2)) * vec2(2.3, 1.15)));
	milk -= vec3(0.0, 0.09, 0.1) * max(vein, 0.0) * smoothstep(0.3, 0.9, abs(UV2.x));
	ALBEDO = mix(vec3(0.05, 0.025, 0.025), milk * glow, open);
	ALPHA = max(open, socket * 0.55);
}
"""


## Cria a película dos olhos em cada malha da figura. Devolve se achou o rosto.
static func apply(figure: Node3D, face: String, glow := 2.2) -> bool:
	var data: Dictionary = FACES[face]
	var found := false
	for source: MeshInstance3D in figure.find_children("*", "MeshInstance3D", true, false):
		if source.mesh == null or source.has_meta(&"eyes"):
			continue
		var part := String(source.name)
		if data.get("skin_only", false) and part != "Human" and not "low" in part:
			continue
		var to_figure := Transform3D.IDENTITY
		var node: Node3D = source
		while node != figure:
			to_figure = node.transform * to_figure
			node = node.get_parent_node_3d()
		var patch := _patch(source.mesh, to_figure, data)
		if patch == null:
			continue
		var material := ShaderMaterial.new()
		var shader := Shader.new()
		shader.code = CODE
		material.shader = shader
		material.set_shader_parameter(&"lift", SURFACE_LIFT / to_figure.basis.get_scale().x)
		material.set_shader_parameter(&"glow", glow)
		var eyes := MeshInstance3D.new()
		eyes.name = "WhiteEyes"
		eyes.set_meta(&"eyes", true)
		eyes.mesh = patch
		eyes.material_override = material
		eyes.layers = LAYER
		eyes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eyes.transform = source.transform
		eyes.skin = source.skin
		source.get_parent().add_child(eyes)
		eyes.skeleton = source.skeleton
		found = true
	return found


static func _patch(mesh: Mesh, to_figure: Transform3D, data: Dictionary) -> ArrayMesh:
	var half: Vector2 = data.size
	var result := ArrayMesh.new()
	for surface in range(mesh.get_surface_count()):
		var arrays := mesh.surface_get_arrays(surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var indices := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null:
			indices = arrays[Mesh.ARRAY_INDEX]
		if indices.is_empty():
			indices = PackedInt32Array(range(points.size()))
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		var influences := 0
		if arrays[Mesh.ARRAY_BONES] != null:
			bones = arrays[Mesh.ARRAY_BONES]
			weights = arrays[Mesh.ARRAY_WEIGHTS]
			influences = bones.size() / points.size()
		var at := PackedVector3Array()
		var up := PackedVector3Array()
		var uv := PackedVector2Array()
		var kept_bones := PackedInt32Array()
		var kept_weights := PackedFloat32Array()
		for first in range(0, indices.size(), 3):
			var centre := to_figure * ((points[indices[first]] + points[indices[first + 1]] + points[indices[first + 2]]) / 3.0)
			var facing := (to_figure.basis * normals[indices[first]]).normalized()
			# Frente do rosto: a nuca fica do lado +Z.
			if centre.z > 0.0 or facing.z > -0.1:
				continue
			for eye: Vector2 in data.eyes:
				var offset := (Vector2(centre.x, centre.y) - eye) / half
				if absf(offset.x) > 1.8 or absf(offset.y) > 2.4:
					continue
				for corner in range(3):
					var i := indices[first + corner]
					var spot := to_figure * points[i]
					at.append(points[i])
					up.append(normals[i])
					uv.append((Vector2(spot.x, spot.y) - eye) / half)
					for k in range(influences):
						kept_bones.append(bones[i * influences + k])
						kept_weights.append(weights[i * influences + k])
				break
		if at.is_empty():
			continue
		var out: Array = []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = at
		out[Mesh.ARRAY_NORMAL] = up
		out[Mesh.ARRAY_TEX_UV2] = uv
		var flags := 0
		if influences > 0:
			out[Mesh.ARRAY_BONES] = kept_bones
			out[Mesh.ARRAY_WEIGHTS] = kept_weights
			if influences == 8:
				flags = Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out, [], {}, flags)
	return result if result.get_surface_count() > 0 else null
