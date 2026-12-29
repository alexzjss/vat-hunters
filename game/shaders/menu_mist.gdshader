shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Véu de névoa baixa: some nas bordas e onde encosta em tronco ou chão.

uniform float strength = 0.25;
uniform float seed = 0.0;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * vec2(6.0, 2.0) + vec2(seed + TIME * 0.05, 0.0);
	float wisps = noise(p) * 0.6 + noise(p * 2.7 - vec2(TIME * 0.08, 0.0)) * 0.4;
	float edge = smoothstep(0.0, 0.3, UV.x) * smoothstep(1.0, 0.7, UV.x) * smoothstep(0.0, 0.55, UV.y) * smoothstep(1.0, 0.75, UV.y);
	float raw = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, raw) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, raw);
#endif
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float soft = clamp((VERTEX.z - view.z / view.w) / 1.5, 0.0, 1.0);
	ALBEDO = vec3(0.42, 0.3, 0.38);
	ALPHA = strength * edge * smoothstep(0.2, 0.75, wisps) * soft * 1.4;
}
