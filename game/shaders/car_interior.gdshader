shader_type spatial;
// O carro é uma malha só. Fora da cabine fica a pintura original; dentro, cada parte
// ganha o seu material pela posição: couro, vinil, madeira, carpete, tecido e volante.

uniform mat4 car_from_mesh;
uniform vec4 paint : source_color = vec4(1.0);
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap;
uniform sampler2D metal_tex : hint_default_white, filter_linear_mipmap;
uniform vec4 rough_channel = vec4(0.0, 1.0, 0.0, 0.0);
uniform vec4 metal_channel = vec4(0.0, 0.0, 1.0, 0.0);
uniform float roughness = 1.0;
uniform float metallic = 1.0;

uniform sampler2D leather_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D vinyl_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D carpet_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fabric_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

uniform vec3 leather : source_color = vec3(0.36, 0.17, 0.09);
uniform vec3 vinyl : source_color = vec3(0.085, 0.075, 0.07);
uniform vec3 carpet : source_color = vec3(0.13, 0.075, 0.065);
uniform vec3 headliner : source_color = vec3(0.6, 0.53, 0.42);

const vec3 WHEEL = vec3(-0.372, 1.05, -0.195);
const vec3 WHEEL_UP = vec3(0.0, 0.891, -0.454);

// Batidas: ponto no espaço do carro e fundura em metros. Zero deixa a lataria inteira.
uniform vec4 dents[8];
uniform float grime : hint_range(0.0, 1.0) = 0.0;

varying vec3 at;
varying vec3 facing;
varying float bent;

void vertex() {
	at = (car_from_mesh * vec4(VERTEX, 1.0)).xyz;
	facing = mat3(car_from_mesh) * NORMAL;
	bent = 0.0;
	vec3 push = vec3(0.0);
	for (int i = 0; i < 8; i++) {
		if (dents[i].w <= 0.0) continue;
		vec3 away = at - dents[i].xyz;
		// Amassado irregular: vinco no meio, ondas em volta.
		float near = 1.0 - smoothstep(0.05, 0.62, length(away));
		float fold = 0.65 + 0.35 * sin(away.x * 23.0 + away.y * 31.0 + away.z * 19.0 + float(i) * 2.0);
		push -= normalize(vec3(dents[i].x, 0.0, dents[i].z * 0.55)) * near * fold * dents[i].w * 1.25;
		bent = max(bent, near * min(1.0, dents[i].w * 9.0));
	}
	if (bent > 0.0) {
		VERTEX += inverse(mat3(car_from_mesh)) * push;
		facing = normalize(facing + push * 5.0);
		NORMAL = normalize(NORMAL + inverse(mat3(car_from_mesh)) * push * 0.08);
	}
}

float grain(sampler2D tex, vec3 p, vec3 n, float tile) {
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	return texture(tex, p.zy / tile).r * w.x + texture(tex, p.xz / tile).r * w.y + texture(tex, p.xy / tile).r * w.z;
}

// Sulco de costura a cada `period`, e os pontos da linha ao lado dele.
vec2 seam(float across, float along, float period) {
	float d = abs(fract(across / period + 0.5) - 0.5) * period;
	float groove = 1.0 - smoothstep(0.0, 0.006, d);
	float thread = (1.0 - smoothstep(0.0006, 0.0016, abs(d - 0.0065))) * step(0.42, fract(along / 0.011));
	return vec2(groove, thread);
}

void fragment() {
	vec3 n = normalize(facing);
	float side = sign(at.x);
	float wide = abs(at.x);
	bool inside = wide < 0.82 && at.y > 0.22 && at.y < 1.53 && at.z > -0.72 && at.z < 1.05
		&& !(wide > 0.68 && n.x * side > 0.35) && !(at.y > 1.44 && n.y > 0.2);

	vec3 base = texture(albedo_tex, UV).rgb * paint.rgb;
	ALBEDO = base;
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	ROUGHNESS = dot(texture(rough_tex, UV), rough_channel) * roughness;
	METALLIC = dot(texture(metal_tex, UV), metal_channel) * metallic;

	if (!inside) {
		// Tinta que se foi no vinco e barro que sobe das rodas.
		float scrape = fract(sin(dot(floor(at.yz * vec2(160.0, 34.0)), vec2(12.9, 78.2))) * 43758.5);
		float bare = bent * smoothstep(0.55, 0.8, scrape + bent * 0.4);
		ALBEDO = mix(ALBEDO, vec3(0.42, 0.41, 0.4), bare * 0.85);
		ROUGHNESS = mix(ROUGHNESS, 0.55, bent * 0.6);
		float splash = grime * smoothstep(1.05, 0.35, at.y + 0.12 * sin(at.z * 9.0) + 0.05 * sin(at.z * 31.0));
		ALBEDO = mix(ALBEDO, vec3(0.2, 0.15, 0.1), splash * 0.85);
		ROUGHNESS = mix(ROUGHNESS, 0.9, splash);
		METALLIC *= 1.0 - splash;
	}
	float height = 0.0;
	if (inside) {
		NORMAL_MAP = vec3(0.5, 0.5, 1.0);
		METALLIC = 0.0;
		vec3 q = at - WHEEL;
		vec3 axis = cross(vec3(1.0, 0.0, 0.0), WHEEL_UP);
		float reach = length(vec2(q.x, dot(q, WHEEL_UP)));
		float off = abs(dot(q, axis));
		float shade = 1.0;
		vec3 color;
		float rough;
		if (reach < 0.2 && off < 0.055) {
			// Volante de baquelite, com os raios cromados.
			bool rim = reach > 0.135;
			color = rim ? vec3(0.016, 0.012, 0.011) : vec3(0.5, 0.5, 0.48);
			rough = rim ? 0.17 : 0.26;
			METALLIC = rim ? 0.15 : 0.9;
			if (reach < 0.05) {
				color = vec3(0.02);
				METALLIC = 0.2;
			}
			height = rim ? 0.0012 * sin(atan(dot(q, WHEEL_UP), q.x) * 70.0) : 0.0;
		} else if (at.y < 0.5) {
			height = grain(carpet_tex, at, n, 0.16) * 0.004;
			color = carpet * (0.55 + height * 190.0);
			rough = 1.0;
		} else if (at.y > 1.42 && n.y < -0.2) {
			// Forro do teto em gomos.
			float rib = 1.0 - smoothstep(0.0, 0.012, abs(fract(at.z / 0.17) - 0.5) * 0.17);
			float weave = grain(fabric_tex, at, n, 0.5);
			height = weave * 0.0006 - rib * 0.004;
			color = headliner * (0.95 + 0.1 * weave) * (1.0 - rib * 0.3);
			rough = 0.95;
		} else if (at.z < -0.305 && at.y < 1.24) {
			if (n.z > 0.55 && at.y > 0.925 && at.y < 1.095 && wide < 0.68) {
				// Faixa de nogueira com frisos cromados.
				float edge = min(at.y - 0.925, 1.095 - at.y);
				color = texture(wood_tex, vec2(at.x * 0.75, at.y * 2.2)).rgb * 1.25;
				rough = 0.16;
				if (edge < 0.008) {
					color = vec3(0.72, 0.72, 0.7);
					METALLIC = 0.95;
					rough = 0.22;
					height = 0.002;
				}
			} else {
				height = grain(vinyl_tex, at, n, 0.14) * 0.0011;
				color = vinyl * (0.8 + height * 380.0);
				rough = 0.46;
				// Costura na borda almofadada do painel.
				if (at.y > 1.1 && n.y > 0.3) {
					vec2 s = seam(at.z + 0.385, at.x, 4.0);
					height -= s.x * 0.003;
					color = mix(color, vec3(0.45, 0.33, 0.2), s.y);
				}
			}
		} else if (wide < 0.6 && at.y < 1.2 && !(wide < 0.09 && at.y < 0.8 && at.z < 0.37)) {
			// Bancos de couro em gomos costurados.
			float pores = grain(leather_tex, at, n, 0.13);
			height = pores * 0.0013;
			float wear = grain(vinyl_tex, at, n, 0.9);
			color = leather * (0.72 + pores * 0.38) * (0.8 + wear * 0.4);
			rough = 0.5 - pores * 0.14;
			float centre = at.z > 0.37 ? 0.0 : side * 0.33;
			float half_panel = at.z > 0.37 ? 0.36 : 0.13;
			float from_centre = abs(at.x - centre);
			if (from_centre < half_panel) {
				vec2 s = seam(at.x - centre, at.y + at.z, 0.056);
				float puff = 1.0 - pow(abs(fract((at.x - centre) / 0.056) - 0.5) * 2.0, 2.0);
				height += (1.0 - puff) * 0.007 - s.x * 0.004;
				color *= 1.0 - s.x * 0.55;
				color = mix(color, vec3(0.62, 0.45, 0.26), s.y);
			}
			// Vivo claro em volta do painel central.
			float pipe = 1.0 - smoothstep(0.003, 0.007, abs(from_centre - half_panel - 0.006));
			color = mix(color, leather * 2.1, pipe);
			height += pipe * 0.004;
		} else if (wide >= 0.6 && at.y < 1.22) {
			// Forro das portas: vinil, um encosto de couro e o friso.
			height = grain(vinyl_tex, at, n, 0.14) * 0.001;
			color = vinyl * (0.85 + height * 300.0);
			rough = 0.5;
			if (at.y > 0.68 && at.y < 0.93) {
				vec2 s = seam(at.z, at.y, 0.085);
				float pores = grain(leather_tex, at, n, 0.13);
				height = pores * 0.0012 - s.x * 0.004;
				color = leather * (0.72 + pores * 0.38) * (1.0 - s.x * 0.5);
				color = mix(color, vec3(0.62, 0.45, 0.26), s.y);
			} else if (abs(at.y - 0.965) < 0.011) {
				color = vec3(0.7);
				METALLIC = 0.95;
				rough = 0.22;
			}
		} else {
			height = grain(vinyl_tex, at, n, 0.14) * 0.001;
			color = vinyl * (0.85 + height * 300.0);
			rough = 0.5;
		}
		// Sombra onde a luz não chega: assoalho, debaixo do painel e fresta do banco.
		shade *= mix(0.3, 1.0, smoothstep(0.35, 0.95, at.y));
		shade *= 1.0 - 0.45 * smoothstep(0.14, 0.0, abs(at.z - 0.13)) * smoothstep(0.8, 0.62, at.y);
		shade *= 1.0 - 0.35 * smoothstep(0.55, 0.75, wide) * smoothstep(1.05, 0.7, at.y);
		ALBEDO = color * shade;
		AO = shade;
		ROUGHNESS = rough;
		SPECULAR = 0.45;
	}
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	float dhx = dFdx(height);
	float dhy = dFdy(height);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	if (inside && abs(det) > 1e-12) {
		NORMAL = normalize(abs(det) * NORMAL - sign(det) * (dhx * r1 + dhy * r2));
	}
}
