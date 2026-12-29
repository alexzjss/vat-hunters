shader_type canvas_item;
// Acabamento de lente por cima da cena: vinheta, grão e as faixas de cinema.

uniform float bars = 0.0;
uniform float grain = 0.028;
uniform float vignette = 0.55;

void fragment() {
	vec2 d = (UV - 0.5) * vec2(1.25, 1.0);
	float edge = smoothstep(0.28, 0.82, length(d)) * vignette;
	float n = fract(sin(dot(FRAGCOORD.xy + floor(TIME * 24.0) * 17.3, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	vec3 tone = vec3(max(n, 0.0));
	float alpha = edge + abs(n) * grain * 2.0;
	float bar = step(UV.y, bars) + step(1.0 - bars, UV.y);
	COLOR = vec4(tone * (abs(n) * grain * 2.0 / max(alpha, 0.001)), clamp(alpha, 0.0, 1.0));
	if (bar > 0.0) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	}
}
