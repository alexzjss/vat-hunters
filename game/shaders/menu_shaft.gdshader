shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Réstia de sol entre as copas.

uniform float strength = 0.08;
uniform float seed = 0.0;

void fragment() {
	float across = sin(UV.x * 3.14159);
	float stripes = 0.6 + 0.4 * sin(UV.x * 17.0 + seed + TIME * 0.21) * sin(UV.x * 7.0 - TIME * 0.13 + seed);
	float along = smoothstep(0.0, 0.35, UV.y) * smoothstep(1.0, 0.55, UV.y);
	ALBEDO = vec3(1.0, 0.56, 0.24);
	ALPHA = strength * across * across * stripes * along * (0.85 + 0.15 * sin(TIME * 0.4 + seed));
}
