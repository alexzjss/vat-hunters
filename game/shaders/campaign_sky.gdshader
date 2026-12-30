shader_type sky;

// Céu encoberto de qualquer hora: as cores vêm de campaign/day_cycle.gd.
uniform vec3 zenith : source_color = vec3(0.45, 0.5, 0.56);
uniform vec3 horizon : source_color = vec3(0.62, 0.66, 0.7);
uniform vec3 cloud_dark : source_color = vec3(0.33, 0.37, 0.42);
uniform vec3 sun_tint : source_color = vec3(1.0, 0.6, 0.3);
uniform float sun_glow = 0.0;
uniform float contrast = 0.5;

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p = p * 2.1 + 3.7; a *= 0.5; }
	return v;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = max(d.y, 0.0);
	vec3 col = mix(horizon, zenith, smoothstep(0.0, 0.55, h));
	vec2 uv = d.xz / (h + 0.16);
	float drift = TIME * 0.004;
	float body = fbm(uv * 0.9 + vec2(drift, 0.0));
	float torn = fbm(uv * vec2(1.6, 3.1) + body * 1.4 - vec2(drift * 0.6, 0.0));
	float cloud = smoothstep(0.32, 0.72, body * 0.65 + torn * 0.4);
	col = mix(col, cloud_dark, cloud * contrast * smoothstep(0.0, 0.12, h));
	if (LIGHT0_ENABLED) {
		float s = max(dot(d, LIGHT0_DIRECTION), 0.0);
		col += sun_tint * sun_glow * (pow(s, 6.0) * 0.35 + pow(s, 60.0) * 0.6) * (1.0 - cloud * 0.5);
	}
	COLOR = col;
}
