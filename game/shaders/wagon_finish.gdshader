shader_type spatial;

uniform vec4 paint : source_color = vec4(0.27, 0.36, 0.35, 1.0);
uniform vec4 mud : source_color = vec4(0.23, 0.17, 0.12, 1.0);
uniform sampler2D wood_albedo : source_color, filter_linear_mipmap, repeat_enable;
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
	vec3 veneer = texture(wood_albedo, yz * vec2(0.36, 2.4)).rgb;
	veneer = mix(paint.rgb, veneer * paint.rgb * 3.6, 0.77);
	vec3 faded = mix(paint.rgb * (0.76 + mottling * 0.36), veneer, grain);
	faded *= 0.84 + 0.28 * fissure;
	ALBEDO = mix(faded, mud.rgb * (0.54 + 0.68 * mottling + 0.34 * stipple), grime * 0.94);
	ROUGHNESS = mix(0.38 + grain * 0.20, 0.84, grime);
	METALLIC = 0.18 * (1.0 - grime) * (1.0 - grain);
}
