shader_type canvas_item;
render_mode unshaded;
// Oscurece y desenfoca la tienda mientras se abre la camara acorazada o el maletin.

uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tone = vec3(0.2, 0.24, 0.31);
uniform float spread = 2.0;             // desenfoque, en unidades de 800x600

void fragment() {
	vec2 reach = spread * amount / vec2(800.0, 600.0) * (SCREEN_PIXEL_SIZE.yx / max(SCREEN_PIXEL_SIZE.x, SCREEN_PIXEL_SIZE.y)).yx;
	vec3 sum = texture(screen, SCREEN_UV).rgb;
	float total = 1.0;
	for (int i = 0; i < 16; i++) {
		float turn = float(i) * 2.39996;
		float far = sqrt((float(i) + 0.5) / 16.0);
		float weight = 1.0 - far * 0.6;
		sum += texture(screen, SCREEN_UV + vec2(cos(turn), sin(turn)) * far * reach * 2.0).rgb * weight;
		total += weight;
	}
	COLOR = vec4(sum / total * mix(vec3(1.0), tone, amount), 1.0);
}
