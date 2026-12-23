shader_type canvas_item;
render_mode blend_add;
// Luz con cuerpo para los ataques de monstruos (duel_attack_elements.gd): manos y jirones de
// espiritu, el brillo de los zarpazos. Se dibuja como chorro (UV.x a lo largo, en anchos; UV.y de un
// borde, 0, al otro, 1); bordes suaves que brillan y humo que corre por dentro.
// Color del vertice: rgb = tono, a = fuerza.

uniform sampler2D noise : repeat_enable, filter_linear;

void fragment() {
	float edge = abs(UV.y * 2.0 - 1.0);
	float flow = texture(noise, vec2(UV.x * 0.22 - TIME * 0.6, UV.y * 0.5)).r;
	float flow2 = texture(noise, vec2(UV.x * 0.6 - TIME * 1.3, UV.y * 0.9 + 0.4)).r;
	float soft = 1.0 - smoothstep(0.5, 1.0, edge);
	float rim = smoothstep(0.3, 0.78, edge) * soft;
	float wisp = smoothstep(0.38, 0.78, flow * 0.6 + flow2 * 0.4);
	vec3 tone = COLOR.rgb;
	vec3 c = tone * ((1.0 - edge) * 0.22 + rim * 0.9 + wisp * 0.45 * soft) + mix(tone, vec3(1.0), 0.5) * rim * rim * 0.5;
	COLOR = vec4(c * COLOR.a, 1.0);
}
