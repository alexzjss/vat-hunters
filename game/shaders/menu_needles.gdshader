shader_type spatial;
// Galhos de pinheiro: textura recortada, luz que atravessa as agulhas e vento.
render_mode cull_disabled, alpha_to_coverage;

uniform sampler2D branch : source_color, filter_linear_mipmap_anisotropic;

varying vec3 tint;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float mix_value = fract(sin(dot(root.xz, vec2(12.9, 78.2))) * 43758.5);
	tint = mix(vec3(0.62, 0.72, 0.55), vec3(1.05, 0.98, 0.7), mix_value);
	float sway = sin(TIME * 1.3 + root.x * 0.4 + VERTEX.y * 7.0) + 0.4 * sin(TIME * 3.1 + VERTEX.x * 40.0);
	VERTEX.xz += vec2(0.004, -0.002) * sway * UV.x;
}

void fragment() {
	vec4 leaf = texture(branch, UV);
	// De longe o recorte afina; o limiar desce para a copa não sumir.
	float cut = mix(0.42, 0.16, smoothstep(10.0, 70.0, -VERTEX.z));
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = cut;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(branch, 0));
	// Sombra própria: escuro junto ao tronco, claro nas pontas.
	float shade = mix(0.45, 1.15, smoothstep(0.05, 0.85, UV.x)) * COLOR.r;
	ALBEDO = leaf.rgb * tint * shade;
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.45));
	ROUGHNESS = 0.82;
	SPECULAR = 0.2;
	BACKLIGHT = leaf.rgb * vec3(0.55, 0.45, 0.2);
}
