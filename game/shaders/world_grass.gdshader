shader_type spatial;
// Touceiras de lâminas curvas, na cor do chão em que nascem.
render_mode cull_disabled;

varying float shade;
varying float dry;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float luck = fract(sin(dot(root.xz, vec2(3.1, 7.3))) * 43.7);
	shade = UV.x;
	dry = smoothstep(0.35, 0.9, luck);
	float gap = distance(root, INV_VIEW_MATRIX[3].xyz);
	float fade = 1.0 - smoothstep(30.0, 46.0, gap);
	// De longe a lâmina engorda um pouco, para não sumir em meio pixel.
	VERTEX.xz *= 1.0 + 0.25 * smoothstep(8.0, 30.0, gap);
	VERTEX.y *= fade;
	VERTEX.x += (sin(TIME * 1.9 + root.z + root.x * 3.0) + 0.5 * sin(TIME * 4.3 + UV.x * 9.0)) * 0.03 * UV.y * UV.y;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec3 green = mix(vec3(0.105, 0.125, 0.058), vec3(0.17, 0.18, 0.085), shade);
	vec3 straw = mix(vec3(0.24, 0.2, 0.115), vec3(0.36, 0.3, 0.18), shade);
	vec3 color = mix(green, straw, clamp(dry * 0.75 + 0.35 * UV.y * shade, 0.0, 1.0));
	ALBEDO = color * mix(1.0, 1.9, UV.y);
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
	BACKLIGHT = vec3(0.05, 0.05, 0.02);
	ROUGHNESS = 1.0;
	SPECULAR = 0.05;
}
