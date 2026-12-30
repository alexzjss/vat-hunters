shader_type spatial;
// Água escura do rio, da represa e do mar: ondas miúdas que correm e margem rasa clara.
render_mode depth_draw_opaque;

uniform sampler2D ripple : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec2 flow = vec2(0.0, 0.03);
uniform float choppy = 0.35;

varying vec3 world;

void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = world.xz;
	vec2 run = UV.y != 0.0 || UV.x != 0.0 ? UV * vec2(1.0, 1.0) : p;
	vec3 a = texture(ripple, run * 0.11 + flow * TIME).rgb;
	vec3 b = texture(ripple, run * 0.043 - flow.yx * TIME * 0.6).rgb;
	NORMAL_MAP = mix(a, b, 0.5);
	NORMAL_MAP_DEPTH = choppy;
	float raw = texture(depth_tex, SCREEN_UV).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 bed = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, raw) * 2.0 - 1.0, 1.0);
	#else
	vec4 bed = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	#endif
	float deep = clamp(-(bed.z / bed.w) + VERTEX.z, 0.0, 6.0);
	float foam = (1.0 - smoothstep(0.0, 0.35, deep)) * smoothstep(0.45, 0.62, a.x);
	ALBEDO = mix(vec3(0.05, 0.062, 0.055), vec3(0.012, 0.02, 0.024), smoothstep(0.1, 1.8, deep)) + foam * 0.12;
	ALPHA = smoothstep(0.0, 0.7, deep) * 0.95;
	ROUGHNESS = 0.07 + foam * 0.5;
	SPECULAR = 0.55;
	METALLIC = 0.0;
}
