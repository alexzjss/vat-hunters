shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;

uniform sampler2D scene_color : hint_screen_texture, filter_linear, repeat_disable;
uniform float supernatural : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 centered = SCREEN_UV - 0.5;
	float radius = length(centered * vec2(1.21, 1.0));
	float apparition = supernatural * supernatural;
	vec3 scene = texture(scene_color, SCREEN_UV).rgb;
	if (apparition > 0.003) {
		vec2 split = centered / VIEWPORT_SIZE * (5.0 * apparition * smoothstep(0.19, 0.76, radius));
		scene.r = texture(scene_color, SCREEN_UV + split).r;
		scene.b = texture(scene_color, SCREEN_UV - split).b;
	}
	float luminance = dot(scene, vec3(0.2126, 0.7152, 0.0722));
	float warm = smoothstep(0.025, 0.22, scene.r - scene.b) * smoothstep(0.1, 0.42, luminance);
	float shadow = (1.0 - smoothstep(0.12, 0.67, luminance)) * (1.0 - warm);
	vec3 slate = mix(scene, vec3(luminance), 0.26 * shadow);
	ALBEDO = slate * mix(vec3(1.0), vec3(0.83, 0.97, 1.09), shadow);
	ALPHA = 1.0;
}
