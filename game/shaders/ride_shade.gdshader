shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// Sombra da cabine sobre o corpo de quem está sentado, do pescoço para baixo.
uniform mat4 car_from_mesh;
uniform float top = 1.1;
varying float height;

void vertex() {
	height = (car_from_mesh * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	ALBEDO = vec3(0.004, 0.006, 0.01);
	ALPHA = 0.97 * (1.0 - smoothstep(top - 0.04, top + 0.03, height));
}
