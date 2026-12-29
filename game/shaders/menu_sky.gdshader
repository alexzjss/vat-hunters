shader_type sky;

uniform vec3 sun_dir = vec3(-0.22, 0.09, -0.97);

float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) {
	float v = 0.0, a = 0.5;
	for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.1; a *= 0.5; }
	return v;
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = max(d.y, 0.0);
	vec3 col = mix(vec3(0.92, 0.42, 0.16), vec3(0.50, 0.24, 0.27), smoothstep(0.0, 0.14, h));
	col = mix(col, vec3(0.09, 0.11, 0.21), smoothstep(0.10, 0.55, h));
	float s = max(dot(d, normalize(sun_dir)), 0.0);
	col += vec3(1.0, 0.55, 0.18) * pow(s, 14.0) * 0.45 + vec3(1.0, 0.82, 0.5) * smoothstep(0.9993, 0.9996, s);
	vec2 uv = vec2(d.x, d.z) / (h + 0.09);
	float cloud = smoothstep(0.46, 0.80, fbm(uv * vec2(0.55, 1.7) + vec2(TIME * 0.006, 0.0)));
	vec3 lit = mix(vec3(0.16, 0.09, 0.15), vec3(1.0, 0.50, 0.24), pow(s, 3.0) * 0.8 + 0.12);
	col = mix(col, lit, cloud * smoothstep(0.015, 0.10, h) * 0.85);
	// Fios altos, finos, ainda pegando sol.
	vec2 high = vec2(d.x, d.z) / (h + 0.35);
	float wisp = smoothstep(0.52, 0.9, fbm(high * vec2(1.1, 6.5) + vec2(fbm(high * 2.0) * 1.6, TIME * 0.003)));
	col = mix(col, mix(vec3(0.52, 0.3, 0.42), vec3(1.0, 0.66, 0.42), pow(s, 2.0)), wisp * smoothstep(0.08, 0.28, h) * 0.5);
	// Um banco escuro e pesado perto do horizonte, com a borda acesa.
	float bank = fbm(vec2(atan(d.x, d.z) * 2.4 + TIME * 0.002, h * 16.0)) - h * 2.6;
	float body = smoothstep(0.26, 0.4, bank) * smoothstep(0.02, 0.06, h);
	float rim = smoothstep(0.2, 0.27, bank) * (1.0 - body) * smoothstep(0.02, 0.06, h);
	col = mix(col, vec3(0.19, 0.1, 0.17), body * 0.8);
	col += vec3(1.0, 0.5, 0.22) * rim * (0.16 + pow(s, 3.0) * 0.6);
	COLOR = col;
}
