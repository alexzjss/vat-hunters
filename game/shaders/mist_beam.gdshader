shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 light_color : source_color = vec4(1.0, 0.87, 0.64, 1.0);
uniform float strength = 0.15;
uniform float shaft_length = 10.0;
uniform sampler2D scene_depth : hint_depth_texture, filter_nearest, repeat_disable;

varying float along;
varying vec3 drift_position;

void vertex() {
	along = VERTEX.y / shaft_length + 0.5;
	drift_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float angle_fade = pow(abs(dot(normalize(NORMAL), VIEW)), 2.2);
	float beam = smoothstep(0.0, 0.18, along) * (1.0 - smoothstep(0.25, 1.0, along));
	float drift = dot(drift_position, vec3(0.63, 0.86, -0.32)) - TIME * 0.27;
	float wisps = sin(dot(drift_position, vec3(-1.70, 1.21, 0.42)) + sin(drift) + TIME * 0.18);
	float density = 0.77 + 0.14 * sin(drift) + 0.09 * wisps;
	float depth = texture(scene_depth, SCREEN_UV).r;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, mix(CLIP_SPACE_FAR, 1.0, depth));
	vec4 occluder = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	float meeting = smoothstep(0.0, 0.85, VERTEX.z - occluder.z / occluder.w);
	ALBEDO = light_color.rgb;
	ALPHA = angle_fade * beam * density * meeting * strength;
}
