shader_type spatial;

uniform sampler2D albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float travel = 0.0;
varying vec3 at;

void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = vec2(at.x, at.z - travel);
	vec3 col = texture(albedo, p * 0.22).rgb * vec3(0.75, 0.62, 0.45);
	float shoulder = 1.0 - smoothstep(4.0, 5.4, abs(at.x));
	col = mix(col, vec3(0.085, 0.062, 0.042) * (0.6 + texture(albedo, p * 0.9).g * 2.0), shoulder);
	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
