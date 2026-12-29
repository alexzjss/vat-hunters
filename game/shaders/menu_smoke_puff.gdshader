shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, shadows_disabled;
// Baforada: um disco macio de frente para a câmera, na cor que a partícula der.

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

void fragment() {
	float soft = 1.0 - smoothstep(0.1, 0.5, length(UV - 0.5));
	ALBEDO = COLOR.rgb;
	ALPHA = COLOR.a * soft;
}
