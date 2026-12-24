shader_type canvas_item;
render_mode unshaded;
// Reverse Trap en el juego de Kaiba: lo que hay debajo, en negativo y teñido de magenta.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;

void fragment() {
	vec3 back = textureLod(screen, SCREEN_UV, 0.0).rgb;
	COLOR = vec4((1.0 - back) * vec3(0.75, 0.38, 0.62), COLOR.a);
}
