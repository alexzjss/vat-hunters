shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Corpo do fantasma: o material original, que se forma e se desfaz em cinza fria.
// "gone" vai de 0 (inteiro) a 1 (sumiu); "rise" faz a cinza subir dos pés.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap;
uniform float gone : hint_range(0.0, 1.0) = 0.0;
uniform float rise : hint_range(0.0, 1.0) = 0.0;
uniform float frost : hint_range(0.0, 1.0) = 0.35;
uniform float tall = 1.0;
uniform vec3 ash : source_color = vec3(0.55, 0.68, 0.78);

varying vec3 spot;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float grain(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	spot = VERTEX / tall;
}

void fragment() {
	float n = grain(spot * 26.0) * 0.6 + grain(spot * 71.0) * 0.3 + grain(spot * 180.0) * 0.1;
	// Subindo dos pés, a borda acompanha a altura; senão o corpo some por igual.
	float edge = mix(n, clamp(spot.y, 0.0, 1.0) * 0.8 + n * 0.2, rise);
	float left = edge - gone * 1.02 + 0.01;
	if (gone > 0.001 && left < 0.0) {
		discard;
	}
	vec3 base = texture(albedo_tex, UV).rgb;
	vec3 orm = texture(orm_tex, UV).rgb;
	// Geada nas partes que olham para cima.
	vec3 up = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float rime = smoothstep(0.25, 0.95, up.y + n * 0.5 - 0.2) * frost;
	ALBEDO = mix(base, vec3(0.62, 0.7, 0.76), rime * 0.55);
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	ROUGHNESS = mix(orm.g, 0.5, rime);
	METALLIC = orm.b;
	float ember = gone > 0.001 ? 1.0 - smoothstep(0.0, 0.035, left) : 0.0;
	EMISSION = ash * ember * 0.45;
	RIM = 0.18;
	RIM_TINT = 0.3;
}
