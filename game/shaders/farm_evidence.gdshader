shader_type spatial;

uniform int kind;
uniform vec4 tint : source_color;
varying vec3 model_at;

float hash(vec3 p) {
	p = fract(p * vec3(0.3183, 0.3679, 0.4142));
	p += dot(p, p.yzx + 19.19);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x),
		mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x),
		mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	model_at = VERTEX;
}

void fragment() {
	float stain = noise(model_at * 29.0) * 0.72 + noise(model_at * 96.0) * 0.28;
	float grit = noise(model_at * 540.0);
	float relief = grit * 0.00020 + stain * 0.0009;
	ALBEDO = tint.rgb * mix(0.75, 1.16, stain);
	ROUGHNESS = 0.83 - grit * 0.11;
	if (kind == 0) {
		float dirt = smoothstep(0.40, 0.72, stain + grit * 0.12);
		float pores = smoothstep(0.58, 0.86, noise(model_at * vec3(240, 240, 125)));
		ALBEDO = mix(tint.rgb * mix(0.8, 1.05, grit), vec3(0.12, 0.073, 0.033), dirt * 0.78 + pores * 0.13);
		ROUGHNESS = mix(0.58, 0.94, dirt * 0.8 + pores * 0.2);
		relief -= pores * 0.00065;
	} else if (kind == 2) {
		float sheets = sin(model_at.y * 2070.0 + stain * 1.6);
		ALBEDO *= 0.86 + 0.14 * sheets;
		relief += sheets * 0.00008;
	} else if (kind == 3) {
		float edge = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
		float foxing = smoothstep(0.40, 0.80, stain + (1.0 - smoothstep(0.0, 0.12, edge)) * 0.27);
		ALBEDO = mix(tint.rgb, vec3(0.32, 0.176, 0.064), foxing * 0.54);
		float row = floor(UV.y * 15.0);
		float line = fract(UV.y * 15.0);
		float x = UV.x + noise(vec3(row, UV.x * 14.0, 2.0)) * 0.04;
		float letters = x * 82.0 + sin(line * 8.0 + row) * 0.85;
		float stroke = abs(sin(letters)) * 0.60 + abs(sin(letters * 0.49 + line * 4.0)) * 0.40;
		float nib = smoothstep(0.65, 0.91, stroke) * smoothstep(0.10, 0.24, line) * (1.0 - smoothstep(0.56, 0.79, line));
		float words = step(0.22, noise(vec3(x * 21.0, row * 3.2, 0.0)));
		float written = step(0.16, UV.x) * step(UV.x, 0.72 + hash(vec3(row, 2.0, 0.0)) * 0.19)
			* step(1.0, row) * step(row, 12.0) * words * nib;
		float margin = 1.0 - smoothstep(0.0015, 0.004, abs(UV.x - 0.126 + stain * 0.002));
		float ruling = 1.0 - smoothstep(0.01, 0.04, abs(line - 0.76));
		ALBEDO = mix(ALBEDO, vec3(0.047, 0.022, 0.013), written * 0.88);
		ALBEDO *= 1.0 - (margin * 0.29 + ruling * 0.12) * step(0.06, edge);
		relief *= 0.24;
	} else if (kind == 4) {
		METALLIC = 0.74;
		ROUGHNESS = mix(0.44, 0.74, stain);
	}
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 rx = cross(dy, NORMAL);
	vec3 ry = cross(NORMAL, dx);
	float det = dot(dx, rx);
	NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dFdx(relief) * rx + dFdy(relief) * ry));
}
