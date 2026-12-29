shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
// Pele dos caçadores: só na cabeça (cor do vértice) e no tom de pele da textura.
// Ganha luz que atravessa, brilho suave e uma borda quente; o resto fica como era.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform sampler2D orm_tex : hint_default_white, filter_linear_mipmap;

void fragment() {
	vec3 base = texture(albedo_tex, UV).rgb;
	vec3 orm = texture(orm_tex, UV).rgb;
	// Pele: avermelhada, mas sem a saturação do cabelo ruivo e do couro.
	float high = max(base.r, max(base.g, base.b));
	float low = min(base.r, min(base.g, base.b));
	float chroma = (high - low) / max(high, 0.001);
	float tone = step(base.g, base.r) * step(base.b * 0.95, base.g) * (1.0 - smoothstep(0.78, 0.9, chroma)) * smoothstep(0.02, 0.07, high);
	float skin = clamp(tone * COLOR.r, 0.0, 1.0);
	ALBEDO = base;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = mix(1.0, 0.65, skin);
	ROUGHNESS = mix(orm.g, clamp(orm.g, 0.42, 0.55), skin);
	METALLIC = orm.b * (1.0 - skin);
	SPECULAR = mix(0.5, 0.38, skin);
	SSS_STRENGTH = 0.3 * skin;
	BACKLIGHT = vec3(0.3, 0.1, 0.05) * skin;
	// Recorte no contorno do rosto e do cabelo, para destacar do fundo escuro.
	RIM = 0.22 * COLOR.r;
	RIM_TINT = 0.6;
}
