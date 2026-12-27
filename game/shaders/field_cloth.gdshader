shader_type spatial;
render_mode cull_disabled;

uniform vec4 cloth : source_color = vec4(0.36, 0.30, 0.22, 1.0);
uniform vec4 thread : source_color = vec4(0.17, 0.14, 0.12, 1.0);
uniform float plaid = 0.0;
uniform float haunt = 0.0;
uniform float grime = 0.0;
uniform sampler2D surface_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface_roughness : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 cloth_local;

void vertex() {
	cloth_local = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - MODEL_MATRIX[3].xyz;
}

void fragment() {
	vec2 st = vec2(cloth_local.x + cloth_local.z * 0.67, cloth_local.y);
	vec2 tartan = abs(fract(st * 39.0) - 0.5);
	float stripes = (1.0 - smoothstep(0.14, 0.2, tartan.x)) + (1.0 - smoothstep(0.13, 0.19, tartan.y));
	vec2 fabric_uv = UV * vec2(1.5, 2.8);
	vec3 weave = texture(surface_albedo, fabric_uv).rgb;
	float wear = texture(surface_roughness, fabric_uv * 0.29 + vec2(0.14, 0.0)).r;
	vec3 base = mix(cloth.rgb, thread.rgb, clamp(plaid * stripes * 0.63, 0.0, 0.88)) * mix(vec3(0.64), weave * 1.54, 0.61);
	ALBEDO = mix(base, thread.rgb, grime * smoothstep(0.78, 0.95, wear));
	NORMAL_MAP = texture(surface_normal, fabric_uv).rgb;
	NORMAL_MAP_DEPTH = 0.47;
	ROUGHNESS = clamp(texture(surface_roughness, fabric_uv).r - grime * smoothstep(0.87, 0.95, wear) * 0.12, 0.52, 0.98);
	float shimmer = 0.57 + 0.21 * sin(TIME * 2.1 + st.y * 18.0) + 0.13 * sin(TIME * 5.4 - st.x * 13.0);
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.6);
	EMISSION = haunt * (0.25 + edge * shimmer) * vec3(0.11, 0.22, 0.33);
}
