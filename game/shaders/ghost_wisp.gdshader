shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

varying vec4 tint;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX.xy *= vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	tint = COLOR;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = pow(max(0.0, 1.0 - dot(p, p)), 2.4);
	float drift = sin(8.0 * p.x + 4.0 * p.y + sin(p.x * 3.0 - TIME * 1.2));
	float curl = sin(7.0 * p.y - 2.0 * p.x + drift * 1.5 - TIME * 0.7);
	ALBEDO = vec3(0.56, 0.69, 0.82);
	ALPHA = edge * (0.13 + 0.15 * smoothstep(-0.5, 0.85, curl)) * tint.a;
}
