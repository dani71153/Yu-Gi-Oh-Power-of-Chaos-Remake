shader_type canvas_item;
render_mode blend_premul_alpha;
// Luz del atributo en una casilla de monstruo. `kind` sigue al motor: 1 luz, 2 oscuridad, 3 agua,
// 4 fuego, 5 tierra, 6 viento, 7 divinidad.

uniform int kind = 1;
uniform float power = 0.0;       // 0-1: encendida
uniform float burst = 1.0;       // 0-1: destello de la invocacion; 1 = terminado
uniform float clock = 0.0;
uniform float numbers = 1.0;     // lado de la casilla con el ATK/DEF: 1 abajo, -1 arriba
uniform float shade = 0.0;       // cuanto oscurece la piedra: la mesa original es muy clara
uniform vec2 area = vec2(200.0, 220.0);
uniform vec2 cell = vec2(74.0, 96.0);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float cloud(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 7.3) * 0.3 + noise(p * 4.3 + 1.7) * 0.15;
}

// Distancia al borde mas cercano entre piedras.
float stones(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	float first = 9.0;
	float second = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		float d = length(g + vec2(hash(i + g), hash(i + g + 41.0)) - f);
		if (d < first) { second = first; first = d; }
		else if (d < second) second = d;
	}
	return second - first;
}

void fragment() {
	vec2 p = (UV - 0.5) * area;
	vec2 q = abs(p) - cell * 0.5;
	float edge = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
	float blast = 1.0 - burst;
	if (edge > 24.0 && blast <= 0.0) discard;

	float far = length(p);
	float turn = atan(p.y, p.x);
	float inside = smoothstep(1.0, -1.0, edge);
	float rim = exp(-abs(edge + 1.0) / 1.7);
	float inner = inside * exp(edge / 11.0);
	float spill = (1.0 - inside) * exp(-edge / 8.0);

	vec3 tone = vec3(1.0);
	vec3 hot = vec3(1.0);
	float shape = 0.0;      // dibujo propio del elemento
	float dark = 0.12;      // cuanto tapa la piedra
	if (kind == 4) {
		tone = vec3(1.0, 0.3, 0.05); hot = vec3(1.0, 0.8, 0.3);
		float flame = cloud(vec2(p.x * 0.075, p.y * 0.05 + clock * 1.5));
		shape = smoothstep(0.42, 0.8, flame + 0.22 * inner + 0.1 * p.y / cell.y);
	} else if (kind == 3) {
		tone = vec3(0.08, 0.45, 1.0); hot = vec3(0.65, 0.95, 1.0);
		vec2 w = p * 0.07 + vec2(sin(p.y * 0.07 + clock), cos(p.x * 0.08 + clock * 0.8)) * 0.5;
		float net = pow(1.0 - abs(noise(w + clock * 0.25) * 2.0 - 1.0), 7.0);
		shape = net * 0.75 + 0.4 * pow(0.5 + 0.5 * sin(far * 0.32 - clock * 2.6), 6.0);
	} else if (kind == 1) {
		tone = vec3(1.0, 0.86, 0.42); hot = vec3(1.0, 0.98, 0.85);
		float rays = noise(vec2(turn * 4.0 + clock * 0.25, 3.0)) * noise(vec2(turn * 9.0 - clock * 0.35, 9.0));
		shape = smoothstep(0.14, 0.6, rays) * 0.9;
	} else if (kind == 2) {
		tone = vec3(0.5, 0.12, 1.0); hot = vec3(0.86, 0.55, 1.0);
		float s = far * 0.035 - clock * 0.35;
		vec2 w = mat2(vec2(cos(s), sin(s)), vec2(-sin(s), cos(s))) * p;
		float smoke = cloud(w * 0.06 + vec2(clock * 0.12, 0.0));
		shape = smoothstep(0.45, 0.75, smoke) * 0.8;
		dark = 0.5;
	} else if (kind == 5) {
		tone = vec3(0.85, 0.48, 0.14); hot = vec3(1.0, 0.82, 0.45);
		float joint = 1.0 - smoothstep(0.03, 0.13, stones(p * 0.062 + 3.0));
		shape = joint * (0.65 + 0.35 * sin(clock * 1.3 + noise(p * 0.05) * 9.0));
		dark = 0.3;
	} else if (kind == 6) {
		tone = vec3(0.12, 0.9, 0.45); hot = vec3(0.8, 1.0, 0.85);
		float swirl = sin(turn * 3.0 + far * 0.11 - clock * 2.8 + noise(p * 0.04 + clock * 0.3) * 2.5);
		shape = smoothstep(0.55, 1.0, swirl) * (0.5 + 0.5 * noise(p * 0.08 - clock));
	} else {
		tone = vec3(1.0, 0.66, 0.1); hot = vec3(1.0, 0.95, 0.7);
		shape = smoothstep(0.12, 0.55, noise(vec2(turn * 5.0 + clock * 0.4, 5.0)) * noise(vec2(far * 0.06 - clock, 2.0)) * 1.4);
	}

	dark = max(dark, shade);
	float breath = 0.92 + 0.08 * sin(clock * 1.9);
	float flare = 1.0 + 1.3 * blast * blast;
	float body = inside * 0.2 + inner * 0.4 + spill * 0.3;
	vec3 color = tone * (body + rim * 0.75) * breath + mix(tone, hot, shape) * shape * (inside * (0.35 + 0.45 * inner) + spill * 0.45);
	color += hot * rim * 0.22;
	// Reposo mas suave, y franja oscura tras las cifras para que se lean.
	float strip = inside * smoothstep(27.0, 33.0, p.y * numbers) * smoothstep(0.5, -4.0, edge);
	color *= power * flare * 0.82 * (1.0 - 0.62 * strip);

	// Onda que sale de la casilla, con el dibujo del elemento dentro.
	if (blast > 0.0) {
		float reach = (1.0 - blast * blast * blast) * 62.0 - 14.0;
		float wave = exp(-abs(edge - reach) / (3.0 + 6.0 * burst)) * blast;
		float trail = smoothstep(reach + 2.0, reach - 34.0, edge) * (1.0 - inside) * blast;
		vec2 border = area * 0.5 - abs(p);
		float frame = smoothstep(0.0, 16.0, min(border.x, border.y));
		color += (mix(tone, hot, 0.45) * wave * 0.9 + tone * trail * (0.15 + 0.7 * shape)) * frame;
		color += hot * inside * pow(blast, 5.0) * 0.8;
	}
	COLOR = vec4(color, clamp((inside * dark + inner * dark * 0.5 + strip * 0.5) * power, 0.0, 1.0));
}
