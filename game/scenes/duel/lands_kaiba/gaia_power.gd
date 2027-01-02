extends "res://scenes/duel/lands_kaiba/land.gd"
## Gaia Power: la savia dorada late bajo la tierra, de dentro afuera. Las raices trenzan las casillas.

const LIFE := """
const vec3 haze = vec3(0.26, 0.26, 0.15);
// Con un golpe las raices se aprietan: se recogen hacia el y vuelven.
vec3 sway(vec3 p, vec3 k) { return vec3(sin(t * 1.3 + p.x * 0.04 + p.y * 0.05) * 1.6 * k.b - push.x * 9.0 * (1.0 - k.b), -push.y * 9.0 * (1.0 - k.b), push.z * 7.0 * (1.0 - k.b)); }
vec3 alive(vec3 p, vec3 k) {
	vec3 c = texture(photo, on_photo(p)).rgb;
	float far_ = distance(p.xy, vec2(525.0, 300.0)) * 0.011 + n(p.xy * 0.8) * 2.2;
	float beat = pow(0.5 + 0.5 * sin(far_ - t * 1.5), 3.0) + push.z * 2.2 + surge * 0.8;
	c *= mix(1.0, 0.55 + 1.5 * min(beat, 1.6), k.g);
	c += vec3(1.0, 0.52, 0.07) * k.g * beat * 0.55;
	float cloud = smoothstep(0.46, 0.66, n(p.xy * 0.32 - vec2(t * 3.0, t * 1.5)));
	return c * mix(1.06, 0.72, cloud);
}
"""
## Una trenza de raices con savia alrededor de la casilla; en la vacia, raices que la cruzan y la cierran.
const RUG := """
const vec3 SAP = vec3(1.0, 0.60, 0.15);
const int MANY = 7;
// De que lado a que lado va cada una (en medias casillas) y su grosor.
const vec4 WAYS[7] = { vec4(-1.2, -0.75, 1.2, -0.35), vec4(1.2, 0.70, -1.2, 0.30), vec4(-0.55, 1.2, 0.15, -1.2), vec4(1.2, -0.10, -1.2, -0.28), vec4(0.62, -1.2, 0.40, 1.2), vec4(-1.2, 0.62, 1.2, 0.95), vec4(-1.2, 0.02, 1.2, 0.34) };
// Una raiz: `s`, de un canto al otro (-1 a 1); `u`, a lo largo. Madera oscura con la savia por dentro.
vec3 bark(float s, float u, vec2 side, float seed_, float sap) {
	float up_ = sqrt(max(1.0 - s * s, 0.0)), lit = max(dot(normalize(vec3(side * s, up_ + 0.05)), SUN), 0.0);
	float grain = n(vec2(u * 2.2 + seed_ * 31.0, s * 9.0 + seed_ * 17.0)) * 0.6 + n(vec2(u * 7.0, s * 22.0 + seed_ * 41.0)) * 0.4;
	vec3 c = mix(vec3(0.085, 0.040, 0.019), vec3(0.40, 0.225, 0.115), smoothstep(0.30, 0.68, grain)) * (0.14 + 1.20 * lit);
	float vein = smoothstep(0.050, 0.0, abs(grain - 0.47 + s * 0.05));
	return c + mix(SAP, vec3(1.0, 0.90, 0.62), 0.6 * sap) * vein * (0.10 + 1.0 * sap) + SAP * 0.07 * sap * up_;
}
float rug_high(vec2 p) { return 0.0; }
vec4 rug(vec2 p) {
	vec2 w = at + p, o = p - mid;
	vec4 c = vec4(0.0);
	float b = cell(p);
	if (shown != 0.0) {
		// Tres cabos que se cruzan; el que va por encima es el que esta mas alto en ese punto.
		float on = abs(shown), a = atan(o.y * 0.78, o.x), u = a * 40.74, best = -2.0, s_ = 0.0, id = 0.0;
		for (int i = 0; i < 3; i++) {
			float phase = a * 11.0 + float(i) * TAU / 3.0, s = (b - 1.8 - 2.0 * sin(phase)) / 1.75;
			if (abs(s) < 1.0 && cos(phase) > best) { best = cos(phase); s_ = s; id = float(i); }
		}
		// Crecen desde abajo por los dos lados hasta encontrarse.
		float grown = smoothstep(0.0, 0.12, on * 1.14 - abs(a - 1.5708 + (a < -1.5708 ? TAU : 0.0)) / PI);
		float run = pow(0.5 + 0.5 * sin(a * 4.0 - t * 2.3 + id * 1.4), 2.0);
		vec2 out_ = normalize(o * vec2(0.9, 0.7) + 0.001);
		c = over(c, vec3(0.006, 0.003, 0.0), smoothstep(7.0, 1.5, abs(b - 2.6)) * 0.62 * grown);
		if (best > -2.0) c = over(c, bark(s_, u + id * 30.0, out_, id, run) * (0.72 + 0.30 * best), smoothstep(1.0, 0.86, abs(s_)) * grown);
		c.rgb += SAP * (b < 0.0 ? 0.20 * exp(b * 0.13) : 0.15 * exp(-b * 0.17)) * (0.55 + 0.45 * run) * grown * (shown > 0.0 ? 1.0 : 0.25);
	}
	if (gap >= 0.0) {
		float in_ = smoothstep(0.9, -0.5, b), back = smoothstep(2.7, 3.6, gap);
		// La tierra respira luz debajo mientras se cierra.
		c = over(c, vec3(0.010, 0.006, 0.002), in_ * smoothstep(0.1, 0.9, gap) * (1.0 - back) * 0.52);
		c.rgb += SAP * 0.20 * in_ * exp(-dot(o, o) / 900.0) * bell(gap, 0.4, 1.3, 3.2);
		for (int i = 0; i < MANY; i++) {
			float k = float(i);
			vec2 a = WAYS[i].xy * hole.xy, way = WAYS[i].zw * hole.xy - a;
			float long_ = length(way);
			way /= long_;
			vec2 side = vec2(-way.y, way.x);
			float u = dot(o - a, way), tip = long_ * (smoothstep(0.03 * k, 0.75 + 0.09 * k, gap) * 1.12 - smoothstep(2.6 + 0.05 * k, 3.45 + 0.03 * k, gap) * 1.2);
			float off = dot(o - a, side) - sin(u * 0.045 + k * 2.1) * 6.0 - (n(vec2(u * 0.9 + k * 31.0, k * 17.0)) - 0.5) * 9.0;
			float wide = (6.6 - 0.62 * k) * sqrt(clamp((tip - u) / 17.0, 0.0, 1.0)) * (0.92 + 0.16 * sin(u * 0.16 + k));
			if (wide <= 0.05) continue;
			float s = off / wide;
			c = over(c, vec3(0.004, 0.002, 0.0), smoothstep(1.9, 0.7, abs((off - 1.3) / wide)) * 0.60 * in_);
			float sap = exp(-pow((u - tip + 5.0) / 8.0, 2.0)) * 1.3 + pow(0.5 + 0.5 * sin(u * 0.09 - t * 4.2 + k * 1.9), 3.0);
			c = over(c, bark(s, u, side, k + 3.0, sap), smoothstep(1.0, 0.84, abs(s)) * in_);
		}
		// Cerrada, un latido de savia la recorre.
		c.rgb += SAP * exp(-pow((length(o * vec2(1.0, 0.78)) - (gap - 1.45) * 70.0) / 7.0, 2.0)) * smoothstep(1.45, 1.5, gap) * (1.0 - smoothstep(1.7, 2.1, gap)) * 0.55 * in_;
	}
	return c;
}
"""
const GOLD := {"one": Color(0.85, 0.34, 0.03), "two": Color(1.0, 0.62, 0.14), "hot": Color(1.0, 0.88, 0.50), "glow": 1.0}


func _init() -> void:
	life = LIFE
	deep = 0.95
	tone = Color(1.0, 0.70, 0.20)
	fire = [Color(1.0, 0.66, 0.16), 0.7]
	motes = [{"many": 190, "speed": Vector3(3, 1, 13), "heights": Vector2(-50, 80), "size": 1.2, "swing": 8.0, "blink": 0.5, "one": Color(1.0, 0.72, 0.20), "two": Color(0.75, 1.0, 0.35), "power": 0.9, "add": true}]
	lives = true
	rug = RUG
	ends = 3.7
	soak = 4
	soak_tone = Color(1.0, 0.56, 0.10)


func blow(alive: Node2D, _at: Vector2, power: float) -> void:
	alive.edges(alive.DROPS, int(lerpf(50, 90, power)), 2.2, GOLD.merged({"out_": Vector2(4, 62), "rise": Vector2(20, 110), "fall": 26.0, "drag": 1.3, "spread": 0.5, "size": 1.0, "shutter": 0.02, "ground": -200.0}))


func thud(alive: Node2D, _at: Vector2, _weight: float) -> void:
	alive.surge = 1.0


func fill(alive: Node2D, at: Vector3) -> void:
	alive.burst(alive.DROPS, 26, at, 1.6, GOLD.merged({"area": Vector2(44, 62), "out_": Vector2(0, 12), "rise": Vector2(16, 52), "fall": 5.0, "spread": 0.5, "size": 0.85, "ground": 0.0, "late": 1.35}))
