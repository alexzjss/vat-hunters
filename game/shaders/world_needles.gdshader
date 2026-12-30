shader_type spatial;
// Galhos de pinheiro da mata: recorte que afina com a distância, vento, luz que
// atravessa as agulhas e neve nas árvores da serra.
render_mode cull_disabled, alpha_to_coverage;

uniform sampler2D branch : source_color, filter_linear_mipmap_anisotropic;
uniform float snow_from = 92.0;

varying vec3 tint;
varying float frost;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float luck = fract(sin(dot(root.xz, vec2(12.9, 78.2))) * 43758.5);
	tint = mix(vec3(0.44, 0.56, 0.50), vec3(0.74, 0.78, 0.60), luck);
	frost = smoothstep(snow_from - 12.0, snow_from + 26.0, root.y + luck * 14.0);
	float sway = sin(TIME * 1.1 + root.x * 0.4 + VERTEX.y * 6.0) + 0.4 * sin(TIME * 2.7 + VERTEX.x * 40.0);
	VERTEX.xz += vec2(0.0045, -0.0025) * sway * UV.x;
}

void fragment() {
	vec4 leaf = texture(branch, UV);
	float cut = mix(0.42, 0.12, smoothstep(10.0, 90.0, -VERTEX.z));
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = cut;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(branch, 0));
	float shade = mix(0.4, 1.1, smoothstep(0.05, 0.85, UV.x)) * COLOR.r;
	vec3 color = leaf.rgb * tint * shade;
	vec3 up = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	float laid = frost * smoothstep(0.15, 0.6, UV.x) * smoothstep(-0.2, 0.7, dot(NORMAL, up));
	ALBEDO = mix(color, vec3(0.48, 0.52, 0.58) * (0.6 + 0.4 * COLOR.r), laid * 0.8);
	NORMAL = normalize(mix(NORMAL, up, 0.45));
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
	BACKLIGHT = leaf.rgb * vec3(0.3, 0.32, 0.16) * (1.0 - laid);
}
