shader_type canvas_item;
render_mode blend_premul_alpha;
// Daño del campo de Kaiba, «Blindaje roto» (duel_field_damage_kaiba.gd): el cristal blindado de la mesa se
// raja, se caen placas y se ve la maquinaria de debajo. `level` 0-4, y entre medias mientras crece. Con
// `mend` (0-1) una linea de soldadura baja y deja la mitad en `after`. Los mapas: tools/field_damage_kaiba.py.
uniform sampler2D broken : filter_linear, repeat_disable;    // distancia/12, nace/5, se cae/5, luz de la pieza
uniform sampler2D under : filter_linear_mipmap, repeat_enable;
uniform sampler2D lights : filter_linear_mipmap, repeat_enable;
uniform sampler2D fan : filter_linear_mipmap, repeat_disable;    // una helice de 28 x 28
uniform sampler2D fans : filter_linear, repeat_enable;           // donde se ve cada una
uniform vec2 turns[120];             // por modulo de 38 x 37.5: angulo y cuanto roza
uniform vec2 area = vec2(570.0, 300.0);
uniform float level = 0.0;
uniform float after = 0.0;
uniform float mend = -1.0;
uniform float clock = 0.0;
uniform float facing = 1.0;          // -1 en la mitad girada del rival
uniform float power = 1.0;           // rescoldo de las placas recien caidas
uniform sampler2D table : filter_linear, repeat_disable;   // solo por su contorno
uniform vec4 cells[4];               // casillas con el circuito apagado: x, y, nivel, semilla
uniform vec4 blows[12];              // x, y, radio, nivel
uniform vec2 shift = vec2(0.0);      // que trozo de la maquinaria asoma
uniform int soak = 0;                // lo que entra del campo por las grietas: 1 agua, 2 lava, 3 niebla, 4 luz, 5 plasma
uniform vec3 soak_tone = vec3(1.0);  // y su color; al agua solo la tiñe
uniform float soaked = 0.0;          // cuanto ha entrado, 0-1
uniform sampler2D ripple : filter_linear_mipmap, repeat_enable;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec4 over(vec4 base, vec3 color, float a) { a = clamp(a, 0.0, 1.0); return vec4(color * a, a) + base * (1.0 - a); }
float level_at(vec2 uv) { return mend < 0.0 ? level : mix(level, after, smoothstep(-0.02, 0.02, mend * 1.2 - 0.1 - (facing > 0.0 ? uv.y : 1.0 - uv.y))); }
float gone(vec2 uv) { float l = level_at(uv); return smoothstep(-0.03, 0.03, l - texture(broken, uv).b * 5.0) * step(0.02, l); }

float g(vec2 p) { return texture(ripple, p / 256.0).r; }
vec3 lava(float x) { return mix(mix(vec3(0.16, 0.02, 0.0), vec3(0.93, 0.27, 0.03), smoothstep(0.1, 0.5, x)), vec3(1.0, 0.86, 0.45), smoothstep(0.5, 1.0, x)); }
// Lo que llena los huecos; `rim`, 1 junto al borde.
vec3 filling(vec2 p, float rim) {
	if (soak == 1) {
		float web = smoothstep(0.34, 0.0, abs(g(p * 6.0 + clock * 7.0) + g(p * 5.0 - clock * 6.0 + 90.0) - 1.0) * 5.0);
		vec3 c = mix(vec3(0.01, 0.09, 0.16), vec3(0.03, 0.30, 0.39), smoothstep(0.25, 0.8, g(p * 3.0 - clock * 4.0) * 0.6 + g(p * 8.0 + clock * 5.0) * 0.4));
		c = (c + vec3(0.30, 0.55, 0.58) * web * 0.16) * soak_tone;
		// Espuma contra los bordes.
		return mix(c, vec3(0.72, 0.84, 0.87), smoothstep(0.42, 0.95, rim + (g(p * 17.0 + clock * 3.0) - 0.5) * 1.3) * 0.72);
	}
	// Costra oscura que se abre y deja ver el rojo.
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

// Helice girada `turn`; `q` desde su centro.
vec4 blades(vec2 q, float turn, float lod) {
	q = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * q / 28.0;
	return max(abs(q.x), abs(q.y)) < 0.5 ? textureLod(fan, q + 0.5, lod) : vec4(0.0);
}

void fragment() {
	vec2 at = UV * area;
	float dot_ = max(length(dFdx(at)), length(dFdy(at)));    // unidades de mesa por pixel
	float now = level_at(UV);
	vec4 map = texture(broken, UV);
	float red = smoothstep(3.0, 4.0, now);
	float beat = 0.55 + 0.45 * sin(clock * 5.2);
	vec4 c = vec4(0.0);
	if (now > 0.02 || mend >= 0.0) {
	// Hollin alrededor de cada golpe.
	float soot = 0.0; float warm = 0.0;
	for (int i = 0; i < 12; i++) {
		float on = smoothstep(0.0, 0.8, now - blows[i].w + 0.3);
		vec2 q = (at - blows[i].xy) / blows[i].z;
		float d = dot(q, q);
		soot += on * exp(-d * 1.7);
		warm += on * exp(-d * 2.6) * smoothstep(1.2, 0.0, now - blows[i].w);
	}
	float grain = 0.65 + 0.35 * texture(under, at / 90.0).r;
	c = over(c, vec3(0.008, 0.010, 0.016), min(soot * 0.42 * grain, 0.62));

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

	// Cada trozo de cristal queda un poco ladeado: unos cogen luz y otros sombra.
	float w = now - map.g * 5.0;
	float shard = smoothstep(0.1, 0.6, w) * step(map.b, 0.99);
	float tilt = (map.a - 0.5) * 2.0;
	c = over(c, vec3(0.0), shard * max(-tilt, 0.0) * 0.40);
	c = over(c, vec3(0.62, 0.82, 1.0), shard * max(tilt, 0.0) * 0.17);
	float sheen = smoothstep(0.10, 0.0, abs(fract((at.x + at.y * 0.6) / 46.0 + map.a * 3.0) - 0.5) - 0.02);
	c.rgb += vec3(0.55, 0.80, 1.0) * sheen * shard * 0.10;

	// Grietas: hilo oscuro con canto de cristal encendido.
	float d = map.r * 12.0;
	float wide = clamp(w * 0.42, 0.0, 0.72);
	float on = smoothstep(0.0, 0.12, w);
	float side = texture(broken, UV + vec2(0.0, -0.9 * facing) / area).r * 12.0;
	vec3 ice = mix(vec3(0.45, 0.85, 1.0), vec3(1.0, 0.36, 0.22), red * 0.85);
	c = over(c, ice, exp(-d * d / 6.0) * on * (0.26 + 0.16 * red * beat));
	c = over(c, vec3(0.88, 0.97, 1.0), smoothstep(0.55, 0.0, abs(d - wide * 0.5 - 0.35)) * on * clamp(0.35 + (d - side) * 0.5, 0.15, 0.9));
	c = over(c, vec3(0.004, 0.008, 0.016), smoothstep(0.25, -0.15, d - wide * 0.45) * on * 0.92);

	// Huecos: se mira en diagonal, asi que se ve la pared del fondo y despues la maquinaria.
	float hole = gone(UV);
	if (hole > 0.01) {
		float wall = 0.0;
		for (int i = 1; i <= 9; i++) wall = max(wall, (1.0 - gone(UV - vec2(0.0, float(i) * 1.15 * facing) / area)) * (1.0 - float(i - 1) / 9.0));
		float shade = 0.0;
		for (int i = 0; i < 8; i++) { float a = float(i) * 0.7854; shade += 1.0 - gone(UV + vec2(cos(a), sin(a)) * 5.0 / area); }
		vec2 deep = UV + (shift + vec2(0.0, 6.0 * facing)) / area;
		if (facing < 0.0) deep = 1.0 - deep;
		vec3 low = texture(under, deep).rgb;
		float rub = 0.0;
		float open_ = texture(fans, deep).r;
		if (open_ > 0.01) {
			vec2 place = fract(deep) * vec2(15.0, 8.0);
			vec2 turn = turns[int(place.x) + int(place.y) * 15];
			vec2 q = (fract(place) - 0.5) * vec2(38.0, 37.5);
			float lod = log2(max(dot_ * 128.0 / 28.0, 1.0));
			low *= 1.0 - 0.75 * open_ * (1.0 - 0.35 * smoothstep(5.0, 13.0, length(q)));       // el pozo
			low *= 1.0 - 0.5 * open_ * blades(q - vec2(1.0, 1.8), turn.x, lod + 1.5).a;
			vec4 blade = blades(q, turn.x, lod);
			low = mix(low, blade.rgb * 1.25, blade.a * open_);
			// Donde roza saltan chispas.
			float side = float(int(place.x) * 7 + int(place.y) * 13);
			vec2 spark = q - vec2(cos(side), sin(side)) * 12.4;
			rub = turn.y * open_ * exp(-dot(spark, spark) / 7.0) * (0.35 + 0.65 * step(0.45, h(vec2(floor(clock * 34.0), side))));
		}
		low = pow(low, vec3(1.15)) * (0.95 - 0.062 * shade);
		vec3 lamp = texture(lights, deep).rgb;
		vec3 glow = textureLod(lights, deep, 3.6).rgb * 1.6 + textureLod(lights, deep, 5.0).rgb * 1.2;
		float alive = 1.0 - 0.7 * step(0.90, h(vec2(floor(clock * 11.0), floor(deep.x * 12.0))));
		vec3 inside = low * mix(vec3(0.80, 0.95, 1.10), vec3(0.62, 0.40, 0.44), red) + (lamp * 1.5 + glow * 1.3) * mix(vec3(1.0), vec3(1.0, 0.35, 0.25), red * 0.7) * alive;
		// Emergencia: un foco rojo gira debajo y barre los huecos.
		float turn = atan(at.y - 150.0, at.x - 285.0) + clock * 2.6;
		float sweep = pow(0.5 + 0.5 * cos(turn), 3.0);
		inside += low * vec3(2.6, 0.30, 0.15) * red * (0.22 + 1.0 * sweep) + vec3(1.0, 0.06, 0.03) * red * (0.05 + 0.12 * sweep);
		inside += vec3(1.0, 0.42, 0.10) * warm * power * 0.10;
		inside += vec3(1.0, 0.55, 0.16) * rub * 1.6;
		// Pared: blindaje a capas (chapa, aislante, chapa).
		float band = smoothstep(0.62, 0.70, wall) - smoothstep(0.80, 0.86, wall);
		vec3 side_ = mix(vec3(0.17, 0.20, 0.26), vec3(0.42, 0.48, 0.58), smoothstep(0.86, 0.98, wall)) + vec3(0.42, 0.24, 0.07) * band;
		side_ *= 0.55 + 0.6 * wall;
		inside = mix(inside, side_, step(0.06, wall));
		// El campo sube por el hueco y lo llena casi hasta arriba.
		if (soaked > 0.0) {
			float up_ = smoothstep(0.0, 0.3, soaked * 1.35 - 0.05 - g(at * 3.0) * 0.5);
			if (soak > 2) inside = tinted(inside, at, 0.62 - 0.5 * wall);
			else inside = mix(inside, filling(at, shade / 8.0), up_ * (1.0 - 0.75 * smoothstep(0.74, 0.88, wall)));
		}
		c = over(c, inside, hole);
	}
	// Canto cortado del cristal, mas vivo en el lado que mira a la luz.
	float edge = 0.0; float lip = 0.0;
	for (int i = 0; i < 8; i++) { float a = float(i) * 0.7854; vec2 way = vec2(cos(a), sin(a)); float g = gone(UV + way * 1.25 / area); edge = max(edge, g); lip = max(lip, g * max(way.y * -facing, 0.0)); }
	edge *= 1.0 - hole;
	c = over(c, mix(vec3(0.50, 0.80, 0.95), vec3(1.0, 0.45, 0.32), red * beat * 0.8), edge * (0.42 + 0.5 * lip));
	c.rgb += mix(vec3(0.0), vec3(1.0, 0.36, 0.08), edge * warm * power * 0.55);
	// Y rezuma por las grietas.
	if (soaked > 0.0) {
		float rough = g(at * 7.0) * 0.65 + g(at * 17.0 + 30.0) * 0.35;
		float in_ = on * smoothstep(0.0, 0.4, soaked * 1.5 - g(at * 1.6 + 70.0)) * (1.0 - hole);
		float seep = smoothstep(1.0, 0.0, d / (1.0 + 7.5 * smoothstep(0.38, 0.72, g(at * 2.6 + 15.0)) * smoothstep(0.2, 1.2, w)) + (rough - 0.5) * 1.1) * in_;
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
	}

	// Reparacion: la linea suelda; las placas vuelven primero como holograma.
	if (mend >= 0.0) {
		float y = facing > 0.0 ? UV.y : 1.0 - UV.y;
		float ahead = (mend * 1.2 - 0.1 - y) * 300.0;
		float was = smoothstep(-0.03, 0.03, level - map.b * 5.0);
		float is = smoothstep(-0.03, 0.03, after - map.b * 5.0);
		float mended = clamp(was - is, 0.0, 1.0);
		vec2 grid = abs(fract(at / 5.0) - 0.5);
		float net = smoothstep(0.38, 0.47, max(grid.x, grid.y));
		vec3 mint = vec3(0.20, 1.0, 0.74);
		float fresh = smoothstep(62.0, 0.0, ahead) * step(0.0, ahead);
		c = over(c, mint * 0.55, mended * fresh * (0.30 + 0.55 * net));
		c.rgb += mint * mended * fresh * net * 0.8;
		float seam = smoothstep(1.3, 0.2, map.r * 12.0) * smoothstep(0.0, 0.3, level - map.g * 5.0) * smoothstep(95.0, 0.0, ahead) * step(0.0, ahead);
		c.rgb += mix(mint, vec3(1.0), fresh) * seam * 1.1;
		c.rgb += (mint * exp(-abs(ahead) * 0.10) * 0.45 + vec3(0.9, 1.0, 0.98) * smoothstep(1.3, 0.3, abs(ahead)) * 1.2) * step(0.0, y) * smoothstep(0.0, 0.05, mend) * smoothstep(1.0, 0.95, mend);
	}
	vec2 whole = facing > 0.0 ? vec2(UV.x, 0.5 + UV.y * 0.5) : vec2(588.0 / 570.0 - UV.x, (303.0 - UV.y * 300.0) / 600.0);
	// Nada fuera de la mesa: contorno con las esquinas cortadas.
	vec2 far = abs(whole * vec2(570.0, 600.0) - vec2(294.5, 301.5)) - vec2(271.0, 247.5);
	float within = smoothstep(0.6, -0.6, max(max(far.x, far.y), (far.x + far.y + 22.0) * 0.7071));
	COLOR = c * smoothstep(0.5, 0.9, texture(table, whole).a) * within;
}
