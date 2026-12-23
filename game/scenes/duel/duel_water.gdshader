shader_type canvas_item;
// Agua translucida (duel_attack_elements.gd): dobla lo que hay detras, vetas que siguen la
// corriente y brillo en el borde. El color del vertice lleva los datos:
// g = forma (0 chorro, 1 charco o mancha), a = fuerza.
// Chorro: UV.x a lo largo (en anchos), UV.y de un borde (0) al otro (1). Charco: UV de 0 a 1.

uniform sampler2D noise : repeat_enable, filter_linear;
uniform sampler2D screen : hint_screen_texture, filter_linear;

void fragment() {
	float power = COLOR.a;
	float across;
	float n;
	float n2;
	if (COLOR.g < 0.5) {
		across = abs(UV.y * 2.0 - 1.0);
		n = texture(noise, vec2(UV.x * 0.3 - TIME * 1.6, UV.y * 0.55)).r;
		n2 = texture(noise, vec2(UV.x * 0.9 - TIME * 2.6, UV.y * 1.4 + 0.5)).r;
	} else {
		vec2 p = UV * 2.0 - 1.0;
		across = length(p);
		n = texture(noise, UV * 0.8 + vec2(TIME * 0.04, 0.0)).r;
		n2 = texture(noise, UV * 1.7 - vec2(0.0, TIME * 0.06)).r;
	}
	float body = 1.0 - across;
	float mask = smoothstep(0.0, 0.3, body + (n - 0.5) * 0.4);
	vec2 bend = (vec2(n, n2) - 0.5) * 0.035 * mask;
	vec3 behind = texture(screen, SCREEN_UV + bend).rgb;
	vec3 tint = mix(vec3(0.02, 0.15, 0.4), vec3(0.1, 0.45, 0.85), n);
	vec3 color = mix(behind, tint, 0.42 + 0.12 * n);
	color += vec3(0.55, 0.82, 1.0) * smoothstep(0.62, 0.86, n2) * 0.4 * mask;
	color += vec3(0.85, 0.95, 1.0) * smoothstep(0.6, 0.95, across) * mask * 0.45;
	COLOR = vec4(color, clamp(mask * power, 0.0, 1.0));
}
