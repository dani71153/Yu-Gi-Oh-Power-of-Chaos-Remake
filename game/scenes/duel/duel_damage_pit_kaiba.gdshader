shader_type canvas_item;
render_mode blend_premul_alpha;
// Daño de la mesa en 3D de Kaiba, «Blindaje roto» (duel_damage_pit_kaiba.gd): el suelo se parte en planchas
// gruesas que caen al foso, y por el hueco se ve la maquinaria de verdad: hecha en Blender, con fondo, sus
// lamparas y las piezas que se mueven a su altura. `level` 0-4. La mesa plana usa duel_damage_armor_kaiba.gdshader.
// Todo se mira desde `eye`, asi que lo hondo se desplaza como toca con cada camara.
uniform sampler2D broken : filter_linear, repeat_disable;    // distancia/12, nace/5, se cae/5, luz de la pieza
uniform vec4 spot = vec4(294.5, 109.5, 404.0, 224.0);        // donde va ese mapa en la mitad: centro y tamaño
uniform sampler2D day : filter_linear_mipmap, repeat_disable;     // la maquinaria con luz de fuera
uniform sampler2D lamps : filter_linear_mipmap, repeat_disable;   // y solo con sus lamparas
uniform sampler2D high_ : filter_linear, repeat_disable;     // su altura
uniform sampler2D parts : filter_linear_mipmap, repeat_disable;   // helice, tres engranajes y un vastago
uniform sampler2D table : filter_linear, repeat_disable;     // lo que llevan pintado las planchas
uniform vec4 day_x; uniform vec4 day_y; uniform vec4 day_w;  // (x, y, altura, 1) -> (u*w, v*w, w) de esas fotos
uniform vec3 eye = vec3(294.5, 773.0, 1102.0);
uniform vec4 play = vec4(296.5, 300.0, 198.0, 216.0);        // el suelo hundido: centro y semilados
uniform int kinds[36];               // que se mueve en cada modulo de 66 x 72: 1 helice, 2 engranajes, 3 embolos
uniform vec2 turns[36];              // angulo y cuanto roza
uniform vec2 area = vec2(570.0, 300.0);
uniform float level = 0.0;
uniform float after = 0.0;
uniform float mend = -1.0;
uniform float clock = 0.0;
uniform float facing = 1.0;          // -1 en la mitad girada del rival
uniform float power = 1.0;           // rescoldo de las placas recien caidas
uniform vec4 drop = vec4(0.0);       // planchas que caen: de que etapa a cual, segundos que lleva y lo que tarda en abrirse
uniform vec4 blows[12];              // x, y, radio, nivel
uniform vec4 slab[5];                // el suelo cortado de cada mesa: cristal, blindaje, aislante, chapa y el reves de una plancha
uniform vec4 cells[4];               // casillas con el circuito apagado: x, y, nivel, semilla
// Un golpe suelto (duel_damage_breach_kaiba.gd): solo pinta su trozo, y cuenta con lo que ya falta debajo.
uniform bool lone = false;
uniform float seal = 0.0;            // 1 mientras las planchas vuelven
uniform sampler2D ground : filter_linear, repeat_disable;
uniform vec4 ground_spot;
uniform float ground_level = 0.0;
uniform int soak = 0;                // lo que entra del campo por las grietas: 1 agua, 2 lava, 3 niebla, 4 luz, 5 plasma
uniform vec3 soak_tone = vec3(1.0);  // y su color; al agua solo la tiñe
uniform float soaked = 0.0;          // cuanto ha entrado, 0-1
uniform sampler2D ripple : filter_linear_mipmap, repeat_enable;

const float THICK = 11.0;            // grueso del suelo
const float FLOOR = 84.0;            // lo mas hondo de las fotos
const vec2 CORNER = vec2(97.0, 84.0);
const vec2 CELL = vec2(66.0, 72.0);
const float GRAVITY = 330.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec4 over(vec4 base, vec3 color, float a) { a = clamp(a, 0.0, 1.0); return vec4(color * a, a) + base * (1.0 - a); }
vec2 whole(vec2 at) { return facing > 0.0 ? at + vec2(0.0, 300.0) : vec2(588.0, 303.0) - at; }     // y al reves, la misma
vec2 half_(vec2 w) { return facing > 0.0 ? w - vec2(0.0, 300.0) : vec2(588.0, 303.0) - w; }
vec2 ray(vec2 w, float d) { return w + (w - eye.xy) * d / eye.z; }       // por donde va la mirada a esa hondura
float oct(vec2 w) { vec2 d = abs(w - play.xy) - play.zw; return max(max(d.x, d.y), (d.x + d.y + 16.0) * 0.7071); }
vec4 map_(sampler2D t, vec4 place, vec2 at) {
	vec2 u = (at - place.xy) / place.zw + 0.5;
	return max(abs(u.x - 0.5), abs(u.y - 0.5)) < 0.499 ? textureLod(t, u, 0.0) : vec4(1.0, 1.0, 1.0, 0.5);
}
vec4 web(vec2 at) { return map_(broken, spot, at); }
float level_at(float y) { return mend < 0.0 ? level : mix(level, after, smoothstep(-0.02, 0.02, mend * 1.2 - 0.1 - (facing > 0.0 ? y : 300.0 - y) / 300.0)); }
float gone(vec2 w) {
	if (oct(w) > -2.5) return 0.0;
	vec2 at = half_(w);
	float l = level_at(at.y);
	float open_ = smoothstep(-0.03, 0.03, l - web(at).b * 5.0) * step(0.02, l);
	return lone && ground_level > 0.02 ? max(open_, smoothstep(-0.03, 0.03, ground_level - map_(ground, ground_spot, at).b * 5.0)) : open_;
}
vec2 seen(vec2 w, float d) { vec4 p = vec4(w.x + 230.0, w.y, -d, 1.0); return vec2(dot(day_x, p), dot(day_y, p)) / dot(day_w, p); }
float depth(vec2 uv) { return FLOOR * (1.0 - textureLod(high_, uv, 0.0).r); }
vec2 rolled(vec2 q, float a) { return vec2(cos(a) * q.x + sin(a) * q.y, cos(a) * q.y - sin(a) * q.x); }
// Pieza `i` de la lamina; `q`, desde su centro en unidades de mesa.
vec4 part(vec2 q, vec2 cell) { return max(abs(q.x), abs(q.y)) < 31.5 ? textureLod(parts, vec2((cell.x + 0.5) * 64.0 + q.x, (cell.y + 0.5) * 64.0 + q.y) / vec2(256.0, 128.0), 0.0) : vec4(0.0); }

float g(vec2 p) { return texture(ripple, p / 256.0).r; }
vec3 lava(float x) { return mix(mix(vec3(0.16, 0.02, 0.0), vec3(0.93, 0.27, 0.03), smoothstep(0.1, 0.5, x)), vec3(1.0, 0.86, 0.45), smoothstep(0.5, 1.0, x)); }
// Superficie de lo que entra; `rim`, 1 junto al borde.
vec3 filling(vec2 p, float rim) {
	if (soak == 1) {
		float net = smoothstep(0.34, 0.0, abs(g(p * 6.0 + clock * 7.0) + g(p * 5.0 - clock * 6.0 + 90.0) - 1.0) * 5.0);
		vec3 c = mix(vec3(0.01, 0.09, 0.16), vec3(0.03, 0.30, 0.39), smoothstep(0.25, 0.8, g(p * 3.0 - clock * 4.0) * 0.6 + g(p * 8.0 + clock * 5.0) * 0.4));
		c = (c + vec3(0.30, 0.55, 0.58) * net * 0.16) * soak_tone;
		return mix(c, vec3(0.72, 0.84, 0.87), smoothstep(0.42, 0.95, rim + (g(p * 17.0 + clock * 3.0) - 0.5) * 1.3) * 0.72);
	}
	float flow = g(p * 3.0 + vec2(clock * 4.0, clock * 3.0));
	float split_ = abs(g(p * 2.9 + clock * 1.0) * 0.72 + g(p * 9.0 - clock) * 0.28 - 0.5);
	vec3 crust = vec3(0.13, 0.085, 0.075) * (0.45 + 1.2 * g(p * 16.0));
	vec3 c = mix(crust, lava(0.25 + 0.75 * flow), smoothstep(0.085, 0.015, split_ - 0.05 * smoothstep(0.5, 0.75, flow)));
	return c * (1.0 - 0.45 * rim) + vec3(0.45, 0.09, 0.01) * 0.25 * smoothstep(0.16, 0.0, split_);
}

// Niebla, luz y plasma dejan ver la maquinaria: solo la tiñen. `deep_`, 0 arriba y 1 en el fondo.
vec3 tinted(vec3 c, vec2 p, float deep_) {
	if (soak == 3) return mix(c, soak_tone * (0.30 + 0.95 * smoothstep(0.30, 0.72, g(p * 2.2 - vec2(clock * 5.0, clock * 3.0)) * 0.6 + g(p * 5.0 + clock * 6.0) * 0.4)), clamp(deep_ * 1.1 - 0.18, 0.0, 0.66) * soaked);
	float beat_ = 0.72 + 0.28 * sin(clock * 1.9 - (p.x + p.y) * 0.022);
	if (soak == 4) return c * mix(vec3(1.0), soak_tone * 1.25, 0.45 * soaked) + soak_tone * (0.05 + 0.34 * deep_ * deep_) * beat_ * soaked;
	// Pocos arcos y a ratos, aqui y alla: que no tapen la maquinaria ni las cifras.
	float arc = smoothstep(0.020, 0.0, abs(g(p * 1.25 + vec2(clock * 7.0, -clock * 5.0)) * 0.80 + g(p * 7.0 - clock * 19.0) * 0.20 - 0.5)) * smoothstep(0.50, 0.64, g(p * 0.9 + vec2(-clock * 13.0, clock * 9.0)));
	return c * mix(vec3(1.0), soak_tone * 0.6 + 0.45, 0.5 * soaked) + (soak_tone * (0.05 + 0.17 * deep_) + mix(soak_tone, vec3(1.0), 0.45) * arc * 0.9) * soaked;
}
// Y por la grieta, a `d` de su centro: `in_`, cuanta hay.
vec4 seeped(vec4 c, vec2 p, float d, float wide, float in_, float rough) {
	float flow = smoothstep(0.32, 0.70, g(p * 1.5 + vec2(clock * 7.0, -clock * 4.0)));
	if (soak == 3) return over(c, soak_tone * (0.55 + 0.6 * rough), smoothstep(7.5, 0.0, d + (rough - 0.5) * 7.0) * in_ * (0.10 + 0.44 * flow));
	if (soak == 4) {
		c.rgb += soak_tone * (exp(-d * 0.62) * (0.10 + 0.26 * flow) + exp(-d * 0.16) * 0.045) * in_;
		return over(c, mix(soak_tone, vec3(1.0, 0.97, 0.88), 0.30 + 0.45 * flow), smoothstep(0.30, -0.30, d - wide * 0.5) * in_ * (0.45 + 0.55 * flow));
	}
	float run = pow(0.5 + 0.5 * sin(g(p * 1.1) * 60.0 - clock * 9.0), 5.0);
	c.rgb += soak_tone * (exp(-d * 0.55) * (0.12 + 0.50 * run) + exp(-d * 0.15) * 0.05) * in_;
	return over(c, mix(soak_tone, vec3(1.0), 0.35 + 0.6 * run), smoothstep(0.30, -0.30, d - wide * 0.5) * in_ * (0.35 + 0.65 * run));
}

// Lo que se ve por el hueco del punto `w` de la mesa.
vec3 pit(vec2 w, float red, float warm) {
	// La pared: el suelo cortado, con su cristal, su blindaje, el aislante y la chapa de abajo.
	for (float i = 1.0; i < 11.5; i += 1.0) {
		vec2 q = ray(w, i);
		if (gone(q) > 0.5) continue;
		float k = i / THICK;
		vec3 c = k < 0.16 ? slab[0].rgb : k < 0.50 ? slab[1].rgb : k < 0.66 ? slab[2].rgb : k < 0.72 ? vec3(0.03) : slab[3].rgb;
		float cut = h(floor(q * 1.6));
		c *= 0.62 + 0.30 * cut + 0.25 * smoothstep(0.9, 0.0, k);
		return c * mix(vec3(1.0), vec3(1.0, 0.55, 0.45), red * 0.6) + vec3(1.0, 0.42, 0.10) * warm * power * 0.25 * (1.0 - k);
	}
	// La maquinaria: se avanza por la mirada hasta tropezar con ella.
	float from = THICK, d = FLOOR;
	for (int i = 1; i <= 12; i++) {
		float t = mix(THICK, FLOOR, float(i) / 12.0);
		if (depth(seen(ray(w, t), t)) <= t) { d = t; break; }
		from = t;
	}
	for (int i = 0; i < 4; i++) { float t = (from + d) * 0.5; if (depth(seen(ray(w, t), t)) <= t) d = t; else from = t; }
	vec2 q = ray(w, d);
	vec2 uv = seen(q, d);
	vec3 c = textureLod(day, uv, 0.0).rgb;
	vec3 lamp = textureLod(lamps, uv, 0.0).rgb;
	vec3 halo = textureLod(lamps, uv, 3.5).rgb;
	float rub = 0.0;
	float deep_ = d;

	// Lo que se mueve, cada cosa en su plano: helices, embolos y engranajes.
	vec2 m; vec2 cell; int id; int kind; vec2 turn;
	m = ray(w, 50.0); cell = floor((m - CORNER) / CELL); id = int(cell.x) + int(cell.y) * 6;
	if (cell.x >= 0.0 && cell.x < 6.0 && cell.y >= 0.0 && cell.y < 6.0 && kinds[id] == 1 && d > 47.0) {
		turn = turns[id];
		vec2 o = m - CORNER - (cell + 0.5) * CELL;
		float in_ = smoothstep(27.2, 26.4, length(o));
		vec4 blade = part(rolled(o, turn.x), vec2(0.0));
		float a = blade.a * in_;
		c = mix(c, blade.rgb * 0.95, a);
		lamp *= 1.0 - a * 0.97; halo *= 1.0 - a * 0.80;
		deep_ = mix(deep_, 50.0, a);
		vec2 spark = o - 25.0 * vec2(cos(float(id) * 2.4), sin(float(id) * 2.4));
		rub += turn.y * exp(-dot(spark, spark) / 14.0) * (0.35 + 0.65 * step(0.45, h(vec2(floor(clock * 34.0), float(id)))));
	}
	m = ray(w, 45.0); cell = floor((m - CORNER) / CELL); id = int(cell.x) + int(cell.y) * 6;
	if (cell.x >= 0.0 && cell.x < 6.0 && cell.y >= 0.0 && cell.y < 6.0 && kinds[id] == 2 && d > 43.5) {
		turn = turns[id];
		vec2 o = m - CORNER - (cell + 0.5) * CELL;
		// Engranan: cada uno gira al reves que el que lo mueve, y diente con hueco.
		vec2 at_[3]; at_[0] = vec2(-7.0, -9.0); at_[1] = vec2(19.0, 15.7); at_[2] = vec2(-10.0, 22.85);
		float teeth[3]; teeth[0] = 32.0; teeth[1] = 16.0; teeth[2] = 10.0;
		for (int k = 0; k < 3; k++) {
			float a = turn.x;
			if (k > 0) { vec2 way = at_[k] - at_[0]; float phi = atan(way.y, way.x); a = phi + 3.14159265 - 3.14159265 / teeth[k] + (phi - turn.x) * 32.0 / teeth[k]; }
			vec2 o2 = o - at_[k];
			vec4 shade = part(rolled(o2 - vec2(2.6, 2.4), a), vec2(float(k) + 1.0, 0.0));
			float on_plate = smoothstep(46.0, 50.0, d);
			c *= 1.0 - 0.55 * shade.a * on_plate;
			vec4 side = part(rolled(ray(w, 48.0) - CORNER - (cell + 0.5) * CELL - at_[k], a), vec2(float(k) + 1.0, 0.0));
			vec4 top = part(rolled(o2, a), vec2(float(k) + 1.0, 0.0));
			c = mix(c, side.rgb * 0.35, side.a * on_plate);
			// El brillo no gira con la rueda.
			float gleam = 1.15 + 0.55 * pow(abs(cos(atan(o2.y, o2.x) + 0.8)), 6.0);
			c = mix(c, top.rgb * gleam, top.a);
			lamp *= 1.0 - max(top.a, side.a * on_plate); halo *= 1.0 - 0.6 * top.a;
			deep_ = mix(deep_, 45.0, top.a);
		}
		vec2 bite = o - (at_[0] + normalize(at_[1] - at_[0]) * 24.0);
		rub += turn.y * exp(-dot(bite, bite) / 10.0) * (0.35 + 0.65 * step(0.45, h(vec2(floor(clock * 34.0), float(id)))));
	}
	m = ray(w, 31.0); cell = floor((m - CORNER) / CELL); id = int(cell.x) + int(cell.y) * 6;
	if (cell.x >= 0.0 && cell.x < 6.0 && cell.y >= 0.0 && cell.y < 6.0 && kinds[id] == 3 && d > 31.0) {
		turn = turns[id];
		vec2 o = m - CORNER - (cell + 0.5) * CELL;
		float row = clamp(floor(o.y / 20.0 + 0.5), -1.0, 1.0);
		float go = -6.0 + 7.5 * cos(turn.x + row * 2.1);
		vec2 o2 = vec2(o.x - go, o.y - row * 20.0);
		float in_ = step(-3.0, o.x) * step(o.x, 28.0) * step(abs(o2.y), 9.9);
		vec4 rod = part(o2, vec2(0.0, 1.0)) * in_;
		c *= 1.0 - 0.5 * part(o2 - vec2(3.0, 3.6), vec2(0.0, 1.0)).a * in_ * smoothstep(33.0, 40.0, d);
		c = mix(c, rod.rgb * 1.3, rod.a);
		lamp *= 1.0 - rod.a; halo *= 1.0 - 0.5 * rod.a;
		deep_ = mix(deep_, 31.0, rod.a);
	}

	// Luz que entra por el hueco: clara debajo de el, en penumbra hacia los lados y el fondo.
	float lit = 0.0;
	vec2 way = ray(w, deep_) + vec2(-0.10, 0.26) * deep_;
	for (int i = 0; i < 6; i++) { float a = float(i) * 1.0472; lit += gone(way + vec2(cos(a), sin(a)) * (4.0 + deep_ * 0.15)); }
	lit = lit / 6.0 * 0.85 + 0.15 * gone(way);
	c *= mix(0.30, 1.28, lit) * mix(1.12, 0.74, deep_ / FLOOR);
	// Lamparas: cada modulo falla por su cuenta; en las ultimas se ponen en rojo y una baliza barre el foso.
	vec2 box = floor((q - CORNER) / CELL);
	float one = box.x * 3.0 + box.y * 17.0;
	float bad = step(0.86 - 0.10 * level, h(vec2(floor(clock * 0.7 + one * 0.37), one + 5.0)));      // a ratos
	float alive = 1.0 - 0.70 * bad * step(0.62, h(vec2(floor(clock * 13.0), one)));
	float beat = 0.55 + 0.45 * sin(clock * 5.2);
	vec3 glow = lamp * 0.95 + halo * 0.55;
	float all = max(glow.r, max(glow.g, glow.b));
	glow = mix(glow, all * vec3(0.92, 0.08, 0.05) * (0.45 + 0.55 * beat), red * 0.8);
	float sweep = pow(0.5 + 0.5 * cos(atan(q.y - 300.0, q.x - 294.0) - clock * 2.6), 3.0);
	// La baliza tiñe lo que alumbra sin comerse el metal: los brillos siguen siendo blancos.
	float grey = dot(c, vec3(0.3, 0.55, 0.15));
	c = mix(c, c * mix(vec3(0.66, 0.62, 0.68), vec3(0.72, 0.46, 0.43), sweep) + vec3(0.95, 0.06, 0.03) * grey * sweep * 0.70, red);
	c += glow * alive + vec3(1.0, 0.55, 0.16) * rub * 1.8;
	c += vec3(1.0, 0.42, 0.10) * warm * power * 0.06;

	// El campo entra por las grietas y sube dentro del foso.
	if (soaked > 0.0 && soak > 2) c = tinted(c, ray(w, 46.0), deep_ / FLOOR);
	else if (soaked > 0.0) {
		// El agua casi lo llena y es clara; la lava se queda entre las maquinas, que asoman al rojo.
		float top = mix(FLOOR + 6.0, soak == 1 ? 15.0 : 46.0, smoothstep(0.0, 1.0, soaked));
		if (deep_ > top) {
			float rim = 0.0;
			vec2 p = ray(w, top);
			for (int i = 0; i < 6; i++) { float a = float(i) * 1.0472; rim += 1.0 - gone(p + vec2(cos(a), sin(a)) * 6.0); }
			float under_ = deep_ - top;
			vec3 f = filling(p, rim / 6.0);
			c = soak == 1 ? mix(c * vec3(0.42, 0.86, 1.0), f, clamp(0.26 + under_ / 105.0, 0.0, 0.8)) : f;
		} else if (soak == 2) c = c * mix(vec3(1.0), vec3(1.15, 0.72, 0.55), soaked) + vec3(0.62, 0.15, 0.02) * exp((deep_ - top) * 0.085) * soaked * (0.75 + 0.25 * sin(clock * 1.7 + q.x * 0.05));
	}

	// Planchas que van cayendo: cada una se suelta cuando le toca y se pierde entre las maquinas. Se busca que
	// piezas cruza la mirada, a que hondura va cada una ahora y si ahi sigue estando delante.
	if (drop.w > 0.0 && drop.z < 1.6) {
		float top = min(d + 4.0, 66.0);
		for (float i = 0.0; i < 11.5; i += 1.0) {
			vec2 p = ray(w, i * 6.0);
			if (oct(p) > -2.5) continue;
			vec4 piece = web(half_(p));
			float b = piece.b * 5.0;
			if (b <= drop.x + 0.001 || b > drop.y) continue;
			float since = drop.z - drop.w * (1.0 - pow(1.0 - clamp((b - drop.x) / (drop.y - drop.x), 0.0, 1.0), 0.33333));
			float t = GRAVITY * since * since * (0.75 + 0.5 * piece.a);
			if (since <= 0.0 || t >= top) continue;
			p = ray(w, t);
			vec4 here = web(half_(p));
			if (abs(here.b - piece.b) > 0.006 || abs(here.a - piece.a) > 0.006) continue;
			top = t;
			vec4 paint = textureLod(table, p / vec2(570.0, 600.0), 0.0);
			float tumble = 0.62 + 0.50 * sin(piece.a * 40.0 + drop.z * (6.0 + 8.0 * piece.a));
			vec3 lid = mix(slab[4].rgb, paint.rgb, 0.35 + 0.5 * step(0.7, paint.a)) * tumble;
			lid += vec3(0.45, 0.70, 0.82) * smoothstep(0.9, 0.2, here.r * 12.0) * 0.30 + vec3(0.5, 0.65, 0.75) * smoothstep(0.96, 1.10, tumble) * 0.35;
			c = mix(lid * mix(1.1, 0.30, t / 66.0), c, smoothstep(46.0, 66.0, t));
		}
	}
	return c;
}

void fragment() {
	vec2 at = UV * area;
	vec2 w = whole(at);
	float inside = oct(w);
	vec4 c = vec4(0.0);
	vec2 near = abs(at - spot.xy) - spot.zw * 0.5;
	if (inside < 1.0 && (level > 0.02 || mend >= 0.0) && (!lone || max(near.x, near.y) < 0.0)) {
	float now = level_at(at.y);
	vec4 map = web(at);
	float red = smoothstep(3.0, 4.0, now);
	float beat = 0.55 + 0.45 * sin(clock * 5.2);
	// Hollin alrededor de cada golpe.
	float soot = 0.0; float warm = 0.0;
	for (int i = 0; i < 12; i++) {
		float on = smoothstep(0.0, 0.8, now - blows[i].w + 0.3);
		vec2 q = (at - blows[i].xy) / blows[i].z;
		float d = dot(q, q);
		soot += on * exp(-d * 2.0);
		warm += on * exp(-d * 2.6) * smoothstep(1.2, 0.0, now - blows[i].w);
	}
	c = over(c, vec3(0.008, 0.010, 0.016), min(soot * 0.34, 0.50));

	// Circuitos muertos: la casilla se queda a oscuras y parpadea al fallar.
	for (int i = 0; i < 4; i++) {
		float on = smoothstep(0.0, 0.25, now - cells[i].z);
		vec2 q = abs(at - cells[i].xy) - vec2(30.0, 41.0);
		float in_ = smoothstep(0.8, -0.8, max(max(q.x, q.y), (q.x + q.y) * 0.7071 + 6.4));
		float blink = step(0.965, h(vec2(floor(clock * 9.0), cells[i].w)));
		float bar = step(0.80, h(vec2(floor(at.y / 2.6), floor(clock * 14.0) + cells[i].w))) * blink;
		c = over(c, vec3(0.010, 0.016, 0.028), on * in_ * (0.74 - 0.45 * blink));
		c.rgb += vec3(0.25, 0.75, 1.0) * bar * on * in_ * 0.5;
	}

	// Cada trozo queda un poco ladeado: unos cogen luz y otros sombra.
	float w_ = now - map.g * 5.0;
	float shard = smoothstep(0.1, 0.6, w_) * step(map.b, 0.99);
	float tilt = (map.a - 0.5) * 2.0;
	c = over(c, vec3(0.0), shard * max(-tilt, 0.0) * 0.42);
	c = over(c, vec3(0.62, 0.82, 1.0), shard * max(tilt, 0.0) * 0.16);
	float sheen = smoothstep(0.10, 0.0, abs(fract((at.x + at.y * 0.6) / 46.0 + map.a * 3.0) - 0.5) - 0.02);
	c.rgb += vec3(0.55, 0.80, 1.0) * sheen * shard * 0.08;

	// Grietas: surco oscuro con el canto de dentro iluminado, y por el las luces de debajo.
	float d = map.r * 12.0;
	float wide = clamp(w_ * 0.55, 0.0, 1.05);
	float on = smoothstep(0.0, 0.12, w_);
	float side = web(at + vec2(0.0, -0.9 * facing)).r * 12.0;
	vec3 ice = mix(vec3(0.40, 0.78, 0.95), vec3(1.0, 0.30, 0.18), red * 0.85);
	c = over(c, ice, exp(-d * d / 5.0) * on * (0.13 + 0.14 * red * beat));
	c = over(c, vec3(0.80, 0.92, 0.98), smoothstep(0.55, 0.0, abs(d - wide * 0.5 - 0.35)) * on * clamp(0.28 + (d - side) * 0.6, 0.08, 0.85));
	c = over(c, vec3(0.004, 0.008, 0.016), smoothstep(0.25, -0.15, d - wide * 0.45) * on * 0.95);

	float hole = gone(w);
	if (hole > 0.01) c = over(c, pit(w, red, min(warm, 1.5)), hole);
	// Canto cortado, mas vivo en el lado que mira a la luz, y sombra en el que cuelga.
	float edge = 0.0; float lip = 0.0;
	for (int i = 0; i < 8; i++) { float a = float(i) * 0.7854; vec2 way = vec2(cos(a), sin(a)); float o = gone(w + way * 1.1); edge = max(edge, o); lip = max(lip, o * max(-way.y, 0.0)); }
	edge *= 1.0 - hole;
	c = over(c, mix(vec3(0.55, 0.78, 0.90), vec3(1.0, 0.45, 0.32), red * beat * 0.7), edge * (0.34 + 0.56 * lip));
	c.rgb += vec3(1.0, 0.36, 0.08) * edge * warm * power * 0.55;
	// Al volver las planchas, el canto se suelda.
	c.rgb += vec3(0.20, 0.95, 0.85) * seal * (edge * 0.7 + smoothstep(1.3, 0.2, d) * on * 0.14);

	// Lo del campo rezuma por las grietas.
	if (soaked > 0.0) {
		float rough = g(at * 7.0) * 0.65 + g(at * 17.0 + 30.0) * 0.35;
		float in_ = on * smoothstep(0.0, 0.4, soaked * 1.5 - g(at * 1.6 + 70.0)) * (1.0 - hole);
		float seep = smoothstep(1.0, 0.0, d / (1.0 + 7.5 * smoothstep(0.38, 0.72, g(at * 2.6 + 15.0)) * smoothstep(0.2, 1.2, w_)) + (rough - 0.5) * 1.1) * in_;
		if (soak == 1) {
			float shine = smoothstep(0.52, 0.72, g(at * 6.0 + vec2(clock * 9.0, -clock * 6.0)));
			c = over(c, vec3(0.01, 0.13, 0.20), seep * 0.60);
			c.rgb += vec3(0.55, 0.75, 0.82) * smoothstep(0.14, 0.0, abs(seep - 0.25)) * step(0.01, seep) * (0.07 + 0.30 * shine);
			c = over(c, mix(vec3(0.03, 0.24, 0.32), vec3(0.62, 0.80, 0.85), shine * 0.8), smoothstep(0.25, -0.25, d - wide * 0.45) * in_ * 0.9);
		} else if (soak > 2) c = seeped(c, at, d, wide, in_, rough);
		else {
			float hot = smoothstep(0.30, 0.68, g(at * 1.5 + vec2(clock * 5.0, -clock * 3.0)));
			c = over(c, vec3(0.10, 0.06, 0.05) * (0.5 + rough), smoothstep(0.45, 0.8, seep) * 0.75);
			c.rgb += vec3(0.80, 0.16, 0.015) * exp(-d * 0.75) * in_ * (0.10 + 0.26 * hot);
			c = over(c, lava(0.18 + 0.62 * hot + 0.15 * rough), smoothstep(0.25, -0.30, d - wide * 0.45) * in_);
		}
	}

	// Reparacion: la linea suelda; las planchas vuelven primero como holograma.
	if (mend >= 0.0) {
		float y = (facing > 0.0 ? at.y : 300.0 - at.y) / 300.0;
		float ahead = (mend * 1.2 - 0.1 - y) * 300.0;
		float mended = clamp(smoothstep(-0.03, 0.03, level - map.b * 5.0) - smoothstep(-0.03, 0.03, after - map.b * 5.0), 0.0, 1.0);
		vec2 grid = abs(fract(at / 5.0) - 0.5);
		float net = smoothstep(0.38, 0.47, max(grid.x, grid.y));
		vec3 mint = vec3(0.20, 1.0, 0.74);
		float fresh = smoothstep(62.0, 0.0, ahead) * step(0.0, ahead);
		c = over(c, mint * 0.55, mended * fresh * (0.30 + 0.55 * net));
		c.rgb += mint * mended * fresh * net * 0.8;
		float seam = smoothstep(0.75, 0.1, map.r * 12.0) * smoothstep(0.0, 0.3, level - map.g * 5.0) * smoothstep(95.0, 0.0, ahead) * step(0.0, ahead);
		c.rgb += mix(mint, vec3(1.0), fresh) * seam * 0.75;
		c.rgb += (mint * exp(-abs(ahead) * 0.10) * 0.45 + vec3(0.9, 1.0, 0.98) * smoothstep(1.3, 0.3, abs(ahead)) * 1.2) * smoothstep(0.0, 0.05, mend) * smoothstep(1.0, 0.95, mend);
	}
	c *= smoothstep(0.6, -0.6, inside);
	}
	COLOR = c;
}
