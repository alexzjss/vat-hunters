shader_type sky;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
render_mode use_half_res_pass;
#endif

uniform sampler2D panorama : source_color, filter_linear, repeat_enable, hint_default_black;
uniform bool has_panorama = false;
uniform int cloud_steps : hint_range(1, 24, 1) = 8;

float hash_cell(vec3 cell) {
	cell = fract(cell * 0.1031);
	cell += dot(cell, cell.yzx + 33.33);
	return fract((cell.x + cell.y) * cell.z);
}

float value_noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec4 lo = vec4(hash_cell(cell), hash_cell(cell + vec3(1, 0, 0)),
		hash_cell(cell + vec3(0, 1, 0)), hash_cell(cell + vec3(1, 1, 0)));
	cell.z += 1.0;
	vec4 hi = vec4(hash_cell(cell), hash_cell(cell + vec3(1, 0, 0)),
		hash_cell(cell + vec3(0, 1, 0)), hash_cell(cell + vec3(1, 1, 0)));
	vec4 corners = mix(lo, hi, f.z);
	return mix(mix(corners.x, corners.y, f.x), mix(corners.z, corners.w, f.x), f.y);
}

float cloud_fbm(vec3 p) {
	return 0.57 * value_noise(p) + 0.29 * value_noise(p * 2.04 + 13.0)
		+ 0.14 * value_noise(p * 4.17 + 31.0);
}

vec4 clouds(vec3 ray, vec3 moon, float time) {
	float horizon = smoothstep(0.045, 0.24, ray.y);
	if (horizon <= 0.0) {
		return vec4(0.0);
	}
	float start = 24.0 / ray.y;
	float end = min(55.0 / ray.y, 310.0);
	if (start >= end) {
		return vec4(0.0);
	}
	float step_size = (end - start) / float(cloud_steps);
	float toward_moon = pow(max(dot(ray, moon), 0.0), 7.0);
	vec3 drift = vec3(-0.012, 0.0, 0.005) * time;
	vec3 scale = vec3(0.019, 0.042, 0.019);
	vec4 result = vec4(0.0);
	for (int i = 0; i < cloud_steps; i++) {
		vec3 at = ray * (start + (float(i) + 0.5) * step_size);
		vec3 p = at * scale + drift;
		float height_fade = smoothstep(24.0, 32.0, at.y) * (1.0 - smoothstep(43.0, 55.0, at.y));
		float density = smoothstep(0.43, 0.68, cloud_fbm(p)) * height_fade;
		if (density > 0.005) {
			float ahead = value_noise(p + moon * scale * 7.0);
			float rim = (1.0 - smoothstep(0.29, 0.66, ahead)) * toward_moon;
			vec3 shade = mix(vec3(0.10, 0.13, 0.18), vec3(0.50, 0.62, 0.78), rim);
			float alpha = 1.0 - exp(-density * step_size * 0.062);
			result += (1.0 - result.a) * alpha * vec4(shade, 1.0);
			if (result.a >= 0.94) {
				break;
			}
		}
	}
	return result * horizon;
}

vec3 scatter(vec3 ray, vec3 moon) {
	float cos_angle = clamp(dot(ray, moon), -1.0, 1.0);
	float rayleigh = 0.75 * (1.0 + cos_angle * cos_angle);
	const float g = 0.84;
	float mie = (1.0 - g * g) / pow(1.0 + g * g - 2.0 * g * cos_angle, 1.5);
	float horizon = exp(-7.0 * abs(ray.y));
	vec3 haze = vec3(0.058, 0.096, 0.16) * rayleigh * (0.12 + horizon * 0.88);
	return haze + vec3(0.065, 0.077, 0.10) * mie * 0.14;
}

void sky() {
	vec3 moon = LIGHT0_ENABLED ? normalize(LIGHT0_DIRECTION) : normalize(vec3(0.55, 0.48, 0.67));
	const float cloud_cover = 0.62;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	if (AT_HALF_RES_PASS) {
		vec4 layer = AT_CUBEMAP_PASS ? vec4(0.0) : clouds(EYEDIR, moon, 0.0);
		COLOR = layer.rgb;
		ALPHA = layer.a;
	} else {
#endif
		vec2 panorama_uv = SKY_COORDS + vec2(0.72 / TAU, 0.0);
		vec3 base = has_panorama ? texture(panorama, panorama_uv).rgb : vec3(0.075, 0.10, 0.15);
		vec3 sky_color = base + scatter(EYEDIR, moon);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		vec4 layer = AT_CUBEMAP_PASS ? vec4(0.0) : clouds(EYEDIR, moon, 0.0);
#else
		vec4 layer = AT_CUBEMAP_PASS ? vec4(0.0) : HALF_RES_COLOR;
#endif
		// Uma camada alta e fina, esfiapada pelo vento, que a lua acende.
		if (EYEDIR.y > 0.03) {
			vec3 high = vec3(EYEDIR.x, 0.0, EYEDIR.z) / (EYEDIR.y + 0.12);
			float streak = cloud_fbm(vec3(high.x * 0.9, high.z * 3.6, 2.7));
			float wisp = smoothstep(0.52, 0.78, streak) * smoothstep(0.03, 0.2, EYEDIR.y);
			float near_moon = pow(max(dot(EYEDIR, moon), 0.0), 5.0);
			sky_color += wisp * mix(vec3(0.022, 0.03, 0.045), vec3(0.16, 0.19, 0.25), near_moon);
		}
		COLOR = sky_color * (1.0 - layer.a * cloud_cover) + layer.rgb * cloud_cover;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	}
#endif
}
