shader_type canvas_item;
render_mode unshaded, blend_mul;

uniform float supernatural : hint_range(0.0, 1.0) = 0.0;

float grain_at(vec2 pixel) {
	return fract(52.9829189 * fract(dot(pixel, vec2(0.06711056, 0.00583715))));
}

void fragment() {
	vec2 centered = SCREEN_UV - 0.5;
	vec2 elliptical = centered * vec2(1.21, 1.0);
	float radius = length(elliptical);
	float outside = smoothstep(0.25, 0.76, radius);
	float apparition = supernatural * supernatural;
	float darkening = 1.0 - outside * 0.15;
	if (apparition > 0.003) {
		float pulse = 0.014 * sin(TIME * 4.1) + 0.010 * sin(TIME * 6.7);
		darkening -= outside * apparition * (0.075 + pulse);
	}
	vec2 tick = vec2(31.0, -19.0) * floor(TIME * 16.0);
	float grain = grain_at(floor(FRAGCOORD.xy) + tick) * 0.012;
	COLOR = vec4(vec3(darkening - grain), 1.0);
}
