shader_type canvas_item;
// Cuerpos con volumen para los ataques de monstruos (duel_attack_elements.gd): luz redonda y
// textura de ruido, sin imagenes. Se dibujan como chorros (UV.x a lo largo, en anchos; UV.y de un
// borde, 0, al otro, 1). El color del vertice lleva los datos:
// g = materia (0 corteza, 0.25 desgarro, 0.5 pluma o acero si r > 0.5, 0.75 hoja, 1 tinta de sombra),
// r = matiz (hojas: de verde a otoño; con g = 0.5, acero), b = brillo, a = fuerza.

uniform sampler2D noise : repeat_enable, filter_linear;

void fragment() {
	float a = UV.y * 2.0 - 1.0;
	float edge = abs(a);
	float round_ = sqrt(max(1.0 - a * a, 0.0));
	float power = COLOR.a;
	float bright = COLOR.b;
	float kind = COLOR.g;
	vec3 c;
	float alpha;
	if (kind < 0.125) {
		// Corteza: fibras a lo largo, nudos y luz de un lado, con un brillo humedo.
		float fiber = texture(noise, vec2(UV.x * 0.12, UV.y * 1.7)).r;
		float knot = texture(noise, vec2(UV.x * 0.55 + 0.3, UV.y * 0.4 + 0.6)).r;
		float light = clamp(round_ * 0.8 - a * 0.4 + (fiber - 0.5) * 0.7, 0.0, 1.0);
		c = mix(vec3(0.02, 0.035, 0.015), vec3(0.11, 0.2, 0.07), smoothstep(0.0, 0.5, light));
		c = mix(c, vec3(0.36, 0.48, 0.2), smoothstep(0.62, 1.0, light));
		c = mix(c, c * vec3(1.25, 0.85, 0.55), smoothstep(0.55, 0.8, knot));
		c *= 0.65 + 0.6 * knot * fiber + 0.2;
		c += vec3(0.5, 0.62, 0.4) * smoothstep(0.12, 0.0, abs(a + 0.42)) * 0.3 * fiber;
		alpha = smoothstep(1.0, 0.8, edge);
	} else if (kind < 0.375) {
		// Desgarro: hueco oscuro con los bordes al rojo y deshilachados.
		float n = texture(noise, vec2(UV.x * 0.5, UV.y * 0.8 + TIME * 0.3)).r;
		float e = edge + (n - 0.5) * 0.3;
		c = mix(vec3(0.05, 0.0, 0.01), vec3(0.45, 0.07, 0.02), smoothstep(0.2, 0.65, e));
		c = mix(c, vec3(1.0, 0.62, 0.22), smoothstep(0.62, 0.86, e));
		c = mix(c, vec3(1.0, 0.95, 0.8), smoothstep(0.84, 0.9, e) * (1.0 - smoothstep(0.9, 0.98, e)));
		alpha = 1.0 - smoothstep(0.92, 1.0, e);
	} else if (kind < 0.625 && COLOR.r > 0.5) {
		// Acero (el tajo): metal azulado con un brillo duro en el filo y un destello que corre.
		float glint = smoothstep(0.9, 1.0, sin(UV.x * 0.4 - TIME * 9.0) * 0.5 + 0.5);
		float sheen = pow(round_, 3.0);
		c = mix(vec3(0.16, 0.2, 0.3), vec3(0.78, 0.86, 1.0), sheen);
		c = mix(c, vec3(1.0), smoothstep(0.1, 0.0, abs(a + 0.5)) * 0.9 + glint * 0.5 * round_);
		alpha = smoothstep(1.0, 0.85, edge);
	} else if (kind < 0.625) {
		// Pluma: raquis claro en el centro, barbas inclinadas y el borde roto.
		float n = texture(noise, vec2(UV.x * 0.4, UV.y * 0.7)).r;
		float barb = fract(UV.x * 2.6 + edge * 1.6 + n * 0.5);
		float gap = smoothstep(0.0, 0.18, barb) * smoothstep(1.0, 0.8, barb);
		float light = 0.62 + 0.3 * round_ - 0.18 * a;
		c = vec3(0.86, 0.9, 0.92) * light * (0.72 + 0.28 * gap);
		c = mix(c, vec3(1.0, 1.0, 0.97), smoothstep(0.09, 0.0, edge));
		c = mix(c, vec3(0.55, 0.6, 0.64), smoothstep(0.6, 1.0, edge) * 0.5);
		float ragged = 0.82 + (n - 0.5) * 0.35 + 0.08 * gap;
		alpha = smoothstep(ragged + 0.08, ragged - 0.06, edge);
	} else if (kind < 0.875) {
		// Hoja: nervio central, nervios que salen en diagonal y brillo de cera.
		float vein = fract(UV.x * 1.4 - edge * 0.9);
		float veins = smoothstep(0.08, 0.0, abs(vein - 0.5) - 0.42) * smoothstep(0.95, 0.2, edge);
		vec3 green = mix(vec3(0.1, 0.26, 0.06), vec3(0.34, 0.56, 0.16), round_);
		vec3 autumn = mix(vec3(0.32, 0.18, 0.04), vec3(0.72, 0.52, 0.14), round_);
		c = mix(green, autumn, COLOR.r) * (0.8 + 0.25 * (1.0 - a));
		c = mix(c, c * 1.5 + 0.08, smoothstep(0.07, 0.0, edge) + veins * 0.4);
		c += vec3(0.25, 0.3, 0.2) * smoothstep(0.16, 0.0, abs(a + 0.45)) * 0.5;
		alpha = smoothstep(1.0, 0.86, edge);
	} else {
		// Tinta de sombra: liquido oscuro que corre, con el borde de humo violeta y vetas a lo largo.
		float n = texture(noise, vec2(UV.x * 0.07 - TIME * 0.5, UV.y * 0.5)).r;
		float n2 = texture(noise, vec2(UV.x * 0.14 - TIME * 1.1, UV.y * 1.6 + 0.5)).r;
		float e = edge + (n - 0.5) * 0.5;
		c = mix(vec3(0.025, 0.008, 0.045), vec3(0.1, 0.035, 0.17), round_ * (0.5 + n));
		c = mix(c, vec3(0.5, 0.26, 0.85), smoothstep(0.5, 0.85, e) * 0.7);
		c += vec3(0.42, 0.26, 0.8) * smoothstep(0.55, 0.78, n2) * (1.0 - edge) * 0.35;
		alpha = (1.0 - smoothstep(0.45, 1.0, e)) * 0.9;
	}
	COLOR = vec4(c * bright, alpha * power);
}
