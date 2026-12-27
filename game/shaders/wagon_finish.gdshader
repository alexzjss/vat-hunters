shader_type spatial;

uniform vec4 paint : source_color = vec4(0.27, 0.36, 0.35, 1.0);
uniform vec4 mud : source_color = vec4(0.23, 0.17, 0.12, 1.0);
uniform sampler2D wood_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D wood_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D wood_roughness : hint_roughness_r, filter_linear_mipmap, repeat_enable;
uniform sampler2D surface_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface_roughness : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float grain = 0.0;
varying vec3 position_world;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(133.6, 275.3))) * 45378.43);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
		mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	position_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 yz = vec2(position_world.z + position_world.x * 0.36, position_world.y);
	float mottling = noise(yz * 8.0);
	float stipple = noise(yz * 138.0);
	float streaks = noise(yz * vec2(33.0, 5.0));
	float wheel = max(0.0, 1.0 - min(abs(position_world.z - 15.26), abs(position_world.z - 17.88)) * 2.0);
	float height = position_world.y - wheel * 0.16;
	float grime = (1.0 - smoothstep(0.49, 0.94, height + (mottling - 0.5) * 0.42 + (stipple - 0.5) * 0.18)) * (0.66 + 0.34 * streaks);
	float fissure = noise(yz * vec2(6.0, 40.0));
	vec2 panel_uv = UV * mix(vec2(2.8, 1.1), vec2(0.9, 3.5), grain);
	vec2 wood_uv = vec2(UV.x * 1.3, UV.y * 0.24);
	vec3 surface = texture(surface_albedo, panel_uv).rgb;
	float patina = texture(surface_roughness, panel_uv).r;
	vec3 veneer = texture(wood_albedo, yz * vec2(0.36, 2.4)).rgb;
	veneer = mix(paint.rgb, veneer * paint.rgb * 3.6, 0.77);
	vec3 faded = mix(paint.rgb * (0.76 + mottling * 0.36), veneer, grain);
	faded *= 0.84 + 0.28 * fissure;
	float chips = smoothstep(0.59, 0.81, patina * 0.74 + 0.29 * stipple);
	float edge_rust = chips * smoothstep(0.54, 0.93, streaks) * (1.0 - grain);
	faded = mix(faded * mix(vec3(0.82), surface * 1.55, 0.4), vec3(0.18, 0.070, 0.030), edge_rust);
	ALBEDO = mix(faded, mud.rgb * (0.54 + 0.68 * mottling + 0.34 * stipple), grime * 0.94);
	NORMAL_MAP = mix(texture(surface_normal, panel_uv).rgb, texture(wood_normal, wood_uv).rgb, grain * 0.72);
	NORMAL_MAP_DEPTH = mix(0.30 + grain * 0.18, 0.62, grime);
	float finish_roughness = mix(0.25 + patina * 0.24, 0.55 + texture(wood_roughness, wood_uv).r * 0.32, grain);
	ROUGHNESS = mix(finish_roughness, 0.84, grime);
	METALLIC = 0.21 * (1.0 - grime) * (1.0 - grain);
}
