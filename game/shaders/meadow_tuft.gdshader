shader_type spatial;
render_mode cull_disabled, alpha_to_coverage;

uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm_map : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;

varying float blade_height;
varying float tint;

void vertex() {
	vec2 root = MODEL_MATRIX[3].xz;
	blade_height = clamp(VERTEX.y, 0.0, 1.0);
	tint = sin(dot(root, vec2(2.628, -1.748)));
	float gust = sin(dot(root, vec2(0.62, 0.38)) - TIME * 1.62);
	float flutter = sin(TIME * 2.4 + dot(root, vec2(1.17, -0.93)) + VERTEX.x * 12.0);
	VERTEX.xz += vec2(0.21, 0.10) * (gust * 0.78 + flutter * 0.22) * blade_height * blade_height;
}

void fragment() {
	vec4 diffuse = texture(albedo_map, UV);
	vec3 pbr = texture(arm_map, UV).rgb;
	ALPHA = diffuse.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	ALPHA_ANTIALIASING_EDGE = 0.52;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(albedo_map, 0));
	ALBEDO = diffuse.rgb * mix(vec3(0.67, 0.77, 0.51), vec3(0.87, 0.86, 0.60), 0.5 + 0.5 * tint)
		* mix(0.61, 1.0, smoothstep(0.0, 0.75, blade_height));
	NORMAL_MAP = texture(normal_map, UV).rgb;
	NORMAL_MAP_DEPTH = 0.60;
	BACKLIGHT = ALBEDO * (0.10 + 0.22 * blade_height);
	ROUGHNESS = mix(0.49, 0.94, pbr.g);
	AO = mix(0.56, 1.0, blade_height) * pbr.r;
}
