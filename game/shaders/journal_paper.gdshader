shader_type canvas_item;
render_mode unshaded;

// Multiplica o papel: branco = folha de arquivo, ocre = pasta kraft.
uniform vec3 tint : source_color = vec3(1.0);

float hash(vec2 p) {
	vec3 q = fract(vec3(p.x, p.y, p.x) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float stain(vec2 p, vec2 center, vec2 stretch, float cloud) {
	float shape = length((p - center) * stretch) + (cloud - 0.5) * 0.18;
	return (1.0 - smoothstep(0.40, 0.88, shape)) * 0.54
		+ exp(-abs(shape - 0.73) * 24.0) * 0.24;
}

float fold(float dist, float wear) {
	return (exp(-abs(dist - 0.0028) * 215.0) * 0.067
		- exp(-abs(dist + 0.0012) * 350.0) * 0.095) * wear;
}

void fragment() {
	vec2 uv = UV;
	vec2 grain_uv = uv * vec2(460.0, 490.0);
	float fiber = noise(grain_uv * vec2(0.28, 2.4))
		+ noise(grain_uv * vec2(2.3, 0.44) + 7.7);
	float cloud = noise(uv * 5.7) * 0.55 + noise(uv * 18.0) * 0.30
		+ noise(uv * 49.0) * 0.15;
	vec2 edge = min(uv, 1.0 - uv);
	float margin = min(edge.x, edge.y);
	float worn = exp(-margin * (23.0 + cloud * 24.0)) * (0.53 + cloud * 0.47);
	float tea = stain(uv, vec2(0.96, 0.04), vec2(3.9, 5.2), cloud)
		+ stain(uv, vec2(0.10, 0.92), vec2(4.7, 6.4), cloud)
		+ stain(uv, vec2(-0.04, 0.34), vec2(5.1, 2.7), cloud);
	float foxing = smoothstep(0.71, 0.91, noise(uv * vec2(103.0, 115.0) + 14.2))
		* (0.35 + 0.65 * noise(uv * 9.0)) * (0.5 + 0.5 * worn);
	float crease = fold(uv.y - 0.60 - 0.042 * uv.x + (cloud - 0.5) * 0.006, 0.56 + cloud * 0.40)
		+ fold(uv.x - 0.58 + 0.016 * uv.y, (1.0 - smoothstep(0.39, 0.82, uv.y)) * 0.62)
		+ fold((uv.x + (1.0 - uv.y)) - 0.19, (1.0 - smoothstep(0.12, 0.21, uv.x)) * 0.8);
	float grain = (fiber - 1.0) * 0.040 + (hash(floor(grain_uv)) - 0.5) * 0.026;
	vec3 paper = vec3(0.865, 0.804, 0.683) + grain + (cloud - 0.50) * 0.095 + crease;
	vec3 patina = vec3(0.33, 0.219, 0.116);
	paper = mix(paper, patina, clamp(worn * 0.54 + tea * 0.23 + foxing * 0.35, 0.0, 0.78));
	float deckle = smoothstep(0.0006, 0.0030, margin - noise(grain_uv * 0.24) * 0.004);
	COLOR = vec4(paper * tint, deckle);
}
