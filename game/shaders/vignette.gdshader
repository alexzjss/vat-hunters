shader_type canvas_item;

void fragment() {
	vec2 offset = (UV - 0.5) * vec2(1.3, 1.0);
	COLOR = vec4(0.012, 0.020, 0.032, 0.29 * smoothstep(0.42, 0.78, length(offset)));
}
