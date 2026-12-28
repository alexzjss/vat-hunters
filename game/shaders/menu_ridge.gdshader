shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, shadows_disabled;

// Serra distante: o perfil desliza devagar, a camada mais lenta do parallax.
uniform vec3 tint : source_color;
uniform float height = 20.0;
uniform float grain = 0.02;
uniform float travel = 0.0;

float hash(float n) { return fract(sin(n) * 43758.5453); }
float noise(float x) { float i = floor(x); float f = fract(x); return mix(hash(i), hash(i + 1.0), f * f * (3.0 - 2.0 * f)); }

void vertex() {
	if (VERTEX.y > 0.0) {
		float x = (VERTEX.x + travel) * grain;
		VERTEX.y = height * (0.25 + 0.55 * noise(x) + 0.25 * noise(x * 3.1) + 0.08 * noise(x * 11.0));
	}
}

void fragment() { ALBEDO = tint; }
