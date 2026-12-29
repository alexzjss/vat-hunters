shader_type spatial;
// Chão com relevo: acostamento de cascalho, valeta, barrancos e morros cobertos.

uniform sampler2D albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D albedo_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D gravel : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D gravel_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float travel = 0.0;

varying vec3 at;
varying vec2 patch_at;

// Espelhada em menu_scenery.gd (height); repete a cada 64 m na direção da estrada.
float height(float x, float z) {
	float k = TAU / 64.0;
	float away = abs(x);
	float side = x < 0.0 ? 0.65 : 1.0;
	float h = -0.05;
	h -= 0.4 * smoothstep(4.6, 6.0, away) * (1.0 - smoothstep(6.4, 8.6, away));
	h += side * (0.7 * smoothstep(7.5, 11.0, away) + 2.6 * smoothstep(12.0, 34.0, away));
	float roll = 0.55 * sin(k * 2.0 * z + x * 0.23) + 0.3 * sin(k * 5.0 * z - x * 0.41) + 0.14 * sin(k * 11.0 * z + x * 1.1);
	return h + roll * side * smoothstep(7.0, 15.0, away) + 0.05 * sin(k * 17.0 * z + x * 2.3) * smoothstep(4.6, 6.0, away);
}

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float z = world.z - travel;
	VERTEX.y += height(world.x, z);
	float e = 0.35;
	NORMAL = normalize(vec3(height(world.x - e, z) - height(world.x + e, z), 2.0 * e, height(world.x, z - e) - height(world.x, z + e)));
	TANGENT = normalize(cross(vec3(0.0, 0.0, 1.0), NORMAL));
	BINORMAL = normalize(cross(NORMAL, TANGENT));
	at = world + vec3(0.0, height(world.x, z), 0.0);
}

void fragment() {
	vec2 p = vec2(at.x, at.z - travel);
	// Manchas grandes: capim seco, musgo e terra.
	float a = sin(p.x * 0.37 + sin(p.y * 0.196) * 2.0) * sin(p.y * 0.589 + p.x * 0.11);
	float b = sin(p.x * 0.91 - p.y * 0.393) * sin(p.y * 1.178 + p.x * 0.53);
	vec3 litter = texture(albedo, p * 0.28).rgb * vec3(0.62, 0.62, 0.48);
	vec3 moss = litter * vec3(0.55, 1.05, 0.5);
	vec3 dry = litter * vec3(1.35, 1.2, 0.7);
	vec3 col = mix(litter, moss, smoothstep(0.05, 0.6, a));
	col = mix(col, dry, smoothstep(0.15, 0.7, b) * 0.7);
	float shoulder = 1.0 - smoothstep(3.9 + 0.35 * b, 5.0 + 0.45 * a, abs(at.x));
	vec3 stones = texture(gravel, p * 0.55).rgb * vec3(0.36, 0.33, 0.3);
	col = mix(col, stones, shoulder);
	// A valeta guarda sombra e umidade.
	float ditch = smoothstep(4.8, 6.0, abs(at.x)) * (1.0 - smoothstep(6.4, 8.0, abs(at.x)));
	ALBEDO = col * (1.0 - 0.35 * ditch);
	NORMAL_MAP = mix(texture(albedo_normal, p * 0.28).rgb, texture(gravel_normal, p * 0.55).rgb, shoulder);
	NORMAL_MAP_DEPTH = 1.6;
	ROUGHNESS = 0.96 - 0.22 * ditch;
	SPECULAR = 0.15;
}
