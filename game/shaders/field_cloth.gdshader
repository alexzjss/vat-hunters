shader_type spatial;
render_mode cull_disabled;

uniform vec4 cloth : source_color = vec4(0.36, 0.30, 0.22, 1.0);
uniform vec4 thread : source_color = vec4(0.17, 0.14, 0.12, 1.0);
uniform float plaid = 0.0;
uniform float haunt = 0.0;
uniform float grime = 0.0;
varying vec3 cloth_local;

void vertex() {
	cloth_local = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - MODEL_MATRIX[3].xyz;
}

void fragment() {
	vec2 st = vec2(cloth_local.x + cloth_local.z * 0.67, cloth_local.y);
	vec2 tartan = abs(fract(st * 39.0) - 0.5);
	float stripes = (1.0 - smoothstep(0.14, 0.2, tartan.x)) + (1.0 - smoothstep(0.13, 0.19, tartan.y));
	vec2 twill = sin(st * 1880.0);
	float grain = dot(twill, vec2(0.022)) + sin(st.x * 94.0 + cos(st.y * 119.0)) * 0.072;
	float fade = sin(st.y * 19.0 + cos(st.x * 21.0)) * 0.075;
	ALBEDO = mix(cloth.rgb, thread.rgb, clamp(plaid * stripes * 0.63, 0.0, 0.88)) * (1.0 + grain + fade);
	float stain = sin(st.y * 27.0 + sin(st.x * 45.0)) * 0.54 + cos(st.x * 61.0 - st.y * 73.0) * 0.23;
	ALBEDO = mix(ALBEDO, thread.rgb, grime * smoothstep(-0.22, 0.63, stain));
	ROUGHNESS = 0.94;
	float shimmer = 0.57 + 0.21 * sin(TIME * 2.1 + st.y * 18.0) + 0.13 * sin(TIME * 5.4 - st.x * 13.0);
	float edge = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.6);
	EMISSION = haunt * (0.25 + edge * shimmer) * vec3(0.11, 0.22, 0.33);
}
