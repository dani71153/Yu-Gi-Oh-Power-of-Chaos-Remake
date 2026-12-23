shader_type canvas_item;
render_mode blend_add;
// Fuego que emite luz (duel_attack_elements.gd): ruido que sube o corre y una rampa de color
// continua, sin contornos. El color del vertice lleva los datos:
// r = fila de la rampa, g = forma (0 chorro, 1 llama de pie), a = fuerza.
// Chorro: UV.x a lo largo (en anchos), UV.y de un borde (0) al otro (1).
// Llama: UV de 0 a 1 en el rectangulo, con la base abajo.

uniform sampler2D noise : repeat_enable, filter_linear;
uniform sampler2D ramps : repeat_disable, filter_linear;

void fragment() {
	float row = COLOR.r;
	float power = COLOR.a;
	float h;
	if (COLOR.g < 0.5) {
		float across = abs(UV.y * 2.0 - 1.0);
		float n = texture(noise, vec2(UV.x * 0.32 - TIME * 1.3, UV.y * 0.45)).r * 0.6
			+ texture(noise, vec2(UV.x * 0.85 - TIME * 2.4, UV.y * 1.1 + 0.37)).r * 0.4;
		float t = smoothstep(0.32, 0.7, n);
		float body = 1.0 - across;
		h = clamp(body * (0.12 + 0.95 * t) + body * body * 0.2, 0.0, 1.0) * smoothstep(0.0, 0.3, body);
	} else {
		// Llama de pie: el ruido se tuerce y se estira hacia arriba, y rompe la punta en lenguas.
		vec2 p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
		float warp = texture(noise, vec2(UV.x * 0.5 + 0.2, UV.y * 0.4 + TIME * 0.6)).r - 0.5;
		float x = p.x + warp * 0.7 * p.y;
		float n = texture(noise, vec2(x * 0.35 + 0.5, UV.y * 0.3 + TIME * 1.0)).r * 0.6
			+ texture(noise, vec2(x * 0.9 + 0.3, UV.y * 0.75 + TIME * 2.1)).r * 0.4;
		float t = smoothstep(0.28, 0.72, n);
		float wide = mix(0.9, 0.18, pow(p.y, 0.7));
		float body = clamp(1.0 - abs(x) / wide, 0.0, 1.0) * smoothstep(0.0, 0.15, p.y);
		h = clamp(body * (1.25 - p.y) * (0.3 + 1.05 * t) * 1.3 - (1.0 - t) * p.y * 0.6, 0.0, 1.0);
	}
	vec3 color = texture(ramps, vec2(clamp(h, 0.01, 0.99), row)).rgb;
	COLOR = vec4(color * smoothstep(0.03, 0.3, h) * power, 1.0);
}
