shader_type canvas_item;
render_mode blend_premul_alpha;
// Daño del campo de Kaiba, «Fallo del sistema» (duel_field_damage_kaiba.gd): la mesa es una proyeccion y se
// le caen los hexagonos; debajo solo queda codigo. `level` 0-4, y entre medias mientras crece. Con `mend`
// (0-1) baja una linea que vuelve a proyectar los que faltan y deja la mitad en `after`.
uniform float level = 0.0;
uniform float after = 0.0;
uniform float mend = -1.0;
uniform float clock = 0.0;
uniform float facing = 1.0;          // -1 en la mitad girada del rival
uniform vec2 area = vec2(570.0, 300.0);
uniform sampler2D table : filter_linear, repeat_disable;   // solo por su contorno
uniform sampler2D births : filter_nearest, repeat_disable;  // nivel/10 en que cae cada hexagono
const float HEX = 6.4;               // tambien en duel_field_damage_kaiba.gd
const vec3 MINT = vec3(0.20, 1.0, 0.74);
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
vec4 over(vec4 base, vec3 color, float a) { a = clamp(a, 0.0, 1.0); return vec4(color * a, a) + base * (1.0 - a); }
// xy: centro del hexagono; z: distancia al borde (0 en el borde)
vec3 hex(vec2 p) {
	p /= HEX;
	const vec2 s = vec2(1.7320508, 3.0);
	vec4 k = floor(vec4(p, p - vec2(0.8660254, 1.5)) / s.xyxy) + 0.5;
	vec4 q = vec4(p - k.xy * s, p - (k.zw + 0.5) * s);
	vec2 a = dot(q.xy, q.xy) < dot(q.zw, q.zw) ? q.xy : q.zw;
	vec2 b = abs(a);
	float d = 0.8660254 - max(b.x, b.x * 0.5 + b.y * 0.8660254);
	return vec3((p - a) * HEX, d * HEX);
}
float born(vec2 at) { return texelFetch(births, ivec2(round(at / HEX / vec2(0.8660254, 1.5))) + 1, 0).r * 10.0; }
// Puntos que la linea de reparar ya ha pasado.
float ahead(vec2 at) { return (mend * 1.2 - 0.1) * 300.0 - (facing > 0.0 ? at.y : 300.0 - at.y); }
// Cuanto hace (en niveles) que cayo ese hexagono; negativo: aun esta.
float age_of(vec2 at) { return (mend < 0.0 ? level : mix(level, after, step(0.0, ahead(at)))) - born(at); }
void fragment() {
	vec2 at = UV * area;
	vec4 c = vec4(0.0);
	vec3 x = hex(at);
	float age = age_of(x.xy);
	float red = smoothstep(3.0, 4.0, mend < 0.0 ? level : mix(level, after, mend));
	vec3 tone = mix(vec3(0.15, 0.80, 1.0), vec3(1.0, 0.16, 0.22), red);
	if (level > 0.02) {
		float gone = step(0.0, age);
		float near = smoothstep(-0.55, 0.0, age) * (1.0 - gone);
		float flick = step(0.55, h(x.xy + floor(clock * 12.0)));
		// A punto de caer: ladeado, con el color corrido.
		c = over(c, mix(vec3(0.0), tone, h(x.xy + 3.0)), near * (0.20 + 0.35 * flick));
		c = over(c, tone, near * smoothstep(1.1, 0.4, x.z) * 0.75);
		// Vacio: rejilla en perspectiva y codigo que cae.
		if (gone > 0.5) {
			vec2 deep = at + vec2(0.0, 5.0 * facing);
			vec2 g = abs(fract(deep / 14.0) - 0.5) * 14.0;
			float net = smoothstep(6.3, 6.9, max(g.x, g.y));
			float net2 = smoothstep(6.5, 6.9, max(abs(fract(deep.x / 7.0 + 0.5) - 0.5), abs(fract(deep.y / 7.0 + 0.5) - 0.5)) * 14.0);
			float col = floor(deep.x / 3.2);
			float fall = fract(h(vec2(col, 1.0)) + clock * (0.10 + 0.22 * h(vec2(col, 2.0))) - deep.y * facing / 160.0);
			vec2 cell = fract(deep / vec2(3.2, 4.0));
			float bit = step(0.45, h(vec2(col, floor(deep.y / 4.0)) + floor(clock * 3.0))) * step(0.22, cell.x) * step(cell.x, 0.78) * step(0.2, cell.y) * step(cell.y, 0.85);
			vec3 void_ = vec3(0.004, 0.012, 0.028) + tone * (net * 0.28 + net2 * 0.07) + tone * bit * pow(1.0 - fall, 5.0) * 1.3;
			// Sombra del grueso de la mesa en la parte alta del hueco.
			float wall = 1.0 - step(0.0, age_of(hex(at - vec2(0.0, 4.5 * facing)).xy));
			c = over(c, mix(void_, vec3(0.05, 0.09, 0.14) + tone * 0.10, wall * 0.85), 1.0);
		}
		// Borde encendido entre lo que queda y el vacio.
		float rim = 0.0;
		if (x.z < 1.6) for (int i = 0; i < 6; i++) { float a = float(i) * 1.0472 + 0.5236; float o = step(0.0, age_of(hex(at + vec2(cos(a), sin(a)) * 1.5).xy)); rim = max(rim, abs(o - gone)); }
		c = over(c, mix(tone, vec3(1.0), 0.45), rim * 0.85);
		c.rgb += tone * rim * 0.35;
		// Franjas de fallo.
		float row = floor(at.y / 3.4);
		float cut = step(0.988 - 0.012 * level, h(vec2(row, floor(clock * 10.0)))) * smoothstep(-1.6, -0.2, age);
		c = over(c, vec3(1.0, 0.1, 0.35), cut * 0.35 * step(0.5, h(vec2(row, 5.0))));
		c = over(c, vec3(0.1, 1.0, 0.95), cut * 0.35 * step(h(vec2(row, 5.0)), 0.5));
	}
	// Reparacion: detras de la linea los hexagonos vuelven como holograma y se asientan.
	if (mend >= 0.0) {
		float far = ahead(x.xy);
		float back = step(born(x.xy), level) * (1.0 - step(born(x.xy), after)) * step(0.0, far) * smoothstep(70.0, 0.0, far);
		c = over(c, mix(MINT, vec3(1.0), 0.25 * back), back * (0.30 + 0.60 * smoothstep(1.5, 0.5, x.z)));
		c.rgb += MINT * back * smoothstep(1.5, 0.5, x.z) * 0.6;
		float line = ahead(at);
		c.rgb += (MINT * exp(-abs(line) * 0.10) * 0.45 + vec3(0.9, 1.0, 0.98) * smoothstep(1.3, 0.3, abs(line)) * 1.2) * smoothstep(0.0, 0.05, mend) * smoothstep(1.0, 0.95, mend);
	}
	vec2 whole = facing > 0.0 ? vec2(UV.x, 0.5 + UV.y * 0.5) : vec2(588.0 / 570.0 - UV.x, (303.0 - UV.y * 300.0) / 600.0);
	// Nada fuera de la mesa: contorno con las esquinas cortadas.
	vec2 edge = abs(whole * vec2(570.0, 600.0) - vec2(294.5, 301.5)) - vec2(271.0, 247.5);
	float within = smoothstep(0.6, -0.6, max(max(edge.x, edge.y), (edge.x + edge.y + 22.0) * 0.7071));
	COLOR = c * smoothstep(0.5, 0.9, texture(table, whole).a) * within;
}
