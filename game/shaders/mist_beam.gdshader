shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 light_color : source_color = vec4(1.0, 0.87, 0.64, 1.0);
uniform float strength = 0.15;

void fragment() {
	float angle_fade = pow(abs(dot(normalize(NORMAL), VIEW)), 1.65);
	float beam = smoothstep(0.0, 0.12, UV.y) * (1.0 - smoothstep(0.17, 1.0, UV.y));
	ALBEDO = light_color.rgb;
	ALPHA = clamp(angle_fade * beam * strength, 0.0, 0.3);
}
