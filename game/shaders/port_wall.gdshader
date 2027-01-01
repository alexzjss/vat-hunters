shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Parede de Porto Amaro: pintada com capricho e comida pelo sal. A tinta solta em lascas e mostra a
// madeira cinza; o sal sobe do chão em flor branca; a ferrugem escorre sob os beirais.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D under_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float scale = 0.45;
uniform float peel = 0.5;
uniform float soot = 0.0;
// Altura do piso, no mundo.
uniform float base_y = 6.0;

varying vec3 spot;
varying vec3 side;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = abs(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz));
}

void fragment() {
	vec2 at = side.y > 0.6 ? spot.xz : (side.x > side.z ? spot.zy : spot.xy);
	vec2 uv = at * vec2(1.0, -1.0);
	vec3 grain = texture(albedo_tex, uv * scale).rgb;
	vec3 bump = texture(normal_tex, uv * scale).rgb;
	// A tinta cobre a cor da madeira, mas não o veio.
	float light = dot(grain, vec3(0.3, 0.59, 0.11));
	vec3 paint = tint.rgb * (0.34 + light * 0.5);
	float up = spot.y - base_y;
	float big = texture(noise_tex, uv * 0.13).r;
	float mid = texture(noise_tex, uv * vec2(0.55, 0.9) + 0.3).r;
	float fine = texture(noise_tex, uv * vec2(1.6, 4.2)).r;
	float low = smoothstep(1.1, 0.0, up);
	float loose = big * 0.5 + mid * 0.34 + fine * 0.24 + low * 0.1;
	float edge = mix(0.86, 0.58, peel);
	float bare = smoothstep(edge, edge + 0.018, loose);
	float lip = smoothstep(edge - 0.02, edge, loose) - bare;
	vec3 wood = texture(under_tex, uv * 0.5).rgb * vec3(0.72, 0.72, 0.72);
	vec3 skin = mix(paint, wood, bare);
	skin = mix(skin, paint * 1.3, clamp(lip, 0.0, 1.0) * 0.6);
	// Sal: véu branco rente ao chão.
	float bloom = low * smoothstep(0.42, 0.72, mid * 0.7 + fine * 0.45);
	skin = mix(skin, vec3(0.46, 0.47, 0.45), bloom * 0.4);
	// Escorridos.
	float run = smoothstep(0.64, 0.88, texture(noise_tex, vec2(at.x * 1.1, at.y * 0.045)).r) * smoothstep(0.6, 2.8, up);
	skin = mix(skin, skin * vec3(0.66, 0.52, 0.4), run * 0.5);
	float burnt = soot * clamp(0.55 + big * 0.5 + up * 0.14, 0.0, 1.0);
	skin = mix(skin, vec3(0.022, 0.021, 0.02) * (0.7 + fine), burnt);
	ALBEDO = skin;
	ROUGHNESS = mix(0.78, 0.96, max(bare, burnt));
	vec3 n = bump * 2.0 - 1.0;
	vec3 tx = side.y > 0.6 ? vec3(1.0, 0.0, 0.0) : (side.x > side.z ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0));
	vec3 ty = side.y > 0.6 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
	vec3 slope = tx * n.x + ty * n.y * (side.y > 0.6 ? -1.0 : 1.0) + ty * lip * 0.5;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(slope, 0.0)).xyz * 0.7);
}
