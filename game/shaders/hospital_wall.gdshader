shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Parede, azulejo, teto e piso do hospital: o mesmo mapa de sempre, com trinta anos por cima. A
// tinta descasca e mostra a massa, o mofo desce do teto, a enchente deixou a linha dela e a lama.

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D under_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float scale = 0.4;
uniform float rough = 0.95;
// 1: tinta que descasca; 0: azulejo, que só trinca e encarde.
uniform float peel = 1.0;
uniform float mould = 1.0;
uniform float flat_face = 0.0;
// Altura do piso mais baixo, pé-direito, e até onde a água chegou em cada andar.
uniform float base_y = -40.0;
uniform float storey = 4.0;
uniform vec3 tide = vec3(1.66, 0.82, -1.0);

varying vec3 spot;
varying vec3 side;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	side = abs(normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz));
}

void fragment() {
	vec2 at = side.y > 0.6 ? spot.xz : (side.x > side.z ? spot.zy : spot.xy);
	vec2 uv = at * vec2(1.0, -1.0);
	vec3 skin = texture(albedo_tex, uv * scale).rgb * tint.rgb;
	vec3 bump = texture(normal_tex, uv * scale).rgb;
	float floor_at = clamp(floor((spot.y - base_y + 0.3) / storey), 0.0, 2.0);
	float up = spot.y - base_y - floor_at * storey;
	float line = floor_at < 0.5 ? tide.x : (floor_at < 1.5 ? tide.y : tide.z);
	float big = texture(noise_tex, uv * 0.11 + floor_at * 0.37).r;
	float mid = texture(noise_tex, uv * 0.43 + 0.3).r;
	float fine = texture(noise_tex, uv * 1.9).r;
	float wall = 1.0 - step(0.6, side.y);
	float shine = rough;

	// Onde molhou, a tinta soltou mais.
	float soaked = smoothstep(line + 0.9, line - 0.1, up) * step(0.0, line) * wall;
	float loose = big * 0.62 + mid * 0.3 + fine * 0.14 + soaked * 0.12;
	float bare = smoothstep(0.66, 0.672, loose) * peel * (1.0 - flat_face * 0.5);
	float lip = (smoothstep(0.645, 0.66, loose) - smoothstep(0.66, 0.672, loose)) * peel * (1.0 - flat_face);
	vec3 plaster = texture(under_tex, uv * 0.5).rgb * vec3(1.02, 0.95, 0.84);
	skin = mix(skin, plaster, bare);
	skin = mix(skin, skin * 1.25 + 0.03, lip * 0.7);
	skin *= 1.0 - 0.22 * smoothstep(0.52, 0.585, loose) * (1.0 - bare) * peel;

	// Mofo: manchas que descem do teto e sobem do rodapé.
	float high = smoothstep(2.3, 3.5, up) * wall + flat_face * 0.35;
	float spots = smoothstep(0.62, 1.05, mid * 0.6 + big * 0.5 + high * 0.24) * mould;
	skin = mix(skin, skin * vec3(0.44, 0.48, 0.38), spots * (0.5 + 0.5 * fine));
	// Escorridos de ferrugem.
	float run = smoothstep(0.62, 0.9, texture(noise_tex, vec2(at.x * 1.3, at.y * 0.05 + floor_at)).r) * wall * smoothstep(3.4, 1.2, up) * mould;
	skin = mix(skin, skin * vec3(0.62, 0.46, 0.33), run * 0.55);

	if (line > 0.0) {
		float edge = line + (mid - 0.5) * 0.10;
		float below = smoothstep(edge + 0.02, edge - 0.03, up);
		float scum = smoothstep(0.05, 0.0, abs(up - edge)) + 0.5 * smoothstep(0.025, 0.0, abs(up - edge + 0.16)) + 0.35 * smoothstep(0.02, 0.0, abs(up - edge + 0.31));
		vec3 silt = vec3(0.25, 0.205, 0.15);
		float coat = below * (0.3 + 0.5 * smoothstep(0.3, 0.7, mid + (edge - up) * 0.25));
		skin = mix(skin, silt * (0.7 + 0.7 * fine), coat * mix(1.0, 0.85, flat_face));
		skin = mix(skin, silt * 0.45, clamp(scum, 0.0, 1.0) * 0.75 * wall);
		// Ainda úmido embaixo.
		shine = mix(shine, 0.38, below * (0.5 + 0.5 * step(floor_at, 0.5)));
	}
	// Sujeira no canto do piso e pisada no meio.
	skin *= mix(1.0, 0.8 + 0.35 * big, flat_face * 0.8);
	ALBEDO = skin;
	ROUGHNESS = clamp(shine - 0.12 * (1.0 - fine), 0.1, 1.0);
	// Triplanar sem tangente: o relevo entra direto na normal de tela.
	vec3 n = bump * 2.0 - 1.0;
	vec3 tx = side.y > 0.6 ? vec3(1.0, 0.0, 0.0) : (side.x > side.z ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0));
	vec3 ty = side.y > 0.6 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
	vec3 slope = tx * n.x + ty * n.y * -1.0 * (side.y > 0.6 ? 1.0 : -1.0);
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(slope, 0.0)).xyz * 0.7);
}
