shader_type canvas_item;
render_mode unshaded, blend_disabled;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float gamma : hint_range(0.8, 1.8) = 1.0;

// Gama em vez de ganho: levanta as sombras sem estourar as janelas acesas.
void fragment() {
	COLOR = vec4(pow(texture(screen_texture, SCREEN_UV).rgb, vec3(1.0 / gamma)), 1.0);
}
