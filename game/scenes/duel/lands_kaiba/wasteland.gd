extends "res://scenes/duel/lands_kaiba/land.gd"
## Wasteland: el viento arrastra cortinas de arena a ras de suelo, y las placas de barro saltan enteras.

const LIFE := """
const vec3 haze = vec3(0.52, 0.34, 0.19);
uniform float hurt = 0.0;          // el daño de la mesa sigue por el barro
// Cada placa (map.g, su numero) salta lo suyo y vuelve a su sitio.
vec3 sway(vec3 p, vec3 k) { return vec3(0.0, 0.0, push.z * (7.0 + 17.0 * fract(k.g * 7.3)) * smoothstep(0.04, 0.10, k.g)); }
vec3 alive(vec3 p, vec3 k) {
	vec3 c = texture(photo, on_photo(p)).rgb;
	c *= 1.0 - 0.75 * push.z * smoothstep(0.45, 0.95, k.b);
	// La grieta: las juntas cercanas a la mesa se abren y se ahondan.
	float reach = hurt * 190.0 * (0.55 + 0.9 * n(p.xy * 1.6));
	float split_ = smoothstep(0.62 - 0.22 * hurt, 0.95, k.b) * smoothstep(reach, reach * 0.35, table_edge(p.xy)) * step(0.01, hurt);
	c = mix(c, vec3(0.030, 0.014, 0.007), split_ * 0.92);
	vec2 w = vec2(p.x * 0.55 + p.y * 0.10, p.y * 2.6 - p.x * 0.35);
	float veil = n(w * 1.2 - vec2(t * 62.0, t * 4.0)) * 0.6 + n(w * 2.9 - vec2(t * 105.0, 0.0)) * 0.4;
	float gust = smoothstep(0.34, 0.66, n(p.xy * 0.42 - vec2(t * 26.0, t * 3.0)));
	float low = smoothstep(40.0, -60.0, p.z);
	return mix(c, vec3(0.74, 0.50, 0.28), smoothstep(0.46, 0.78, veil) * (0.18 + 0.62 * gust) * low);
}
"""
## Un remolino de arena a los pies de la carta; en la casilla vacia, arena que cae como en un reloj.
const RUG := """
const vec3 DARK_ = vec3(0.30, 0.185, 0.125);
const vec3 SAND = vec3(0.80, 0.615, 0.475);
float drained() { return 62.0 * pow(smoothstep(0.55, 2.7, gap), 1.5); }
float rug_high(vec2 p) {
	if (gap < 0.0) return 0.0;
	return -34.0 * smoothstep(0.10, 0.9, gap) * exp(-length((p - mid) * vec2(1.0, 0.78)) / 21.0) * smoothstep(0.0, -9.0, cell(p));
}
vec4 rug(vec2 p) {
	vec2 w = at + p;
	vec4 c = vec4(0.0);
	float b = cell(p);
	if (shown != 0.0) {
		float on = abs(shown), d = box(p, half_, 3.0);
		vec2 o = p * vec2(1.0, half_.x / half_.y);
		// Polvo fino en el aire y, dentro, rachas que llevan mas velocidad; los granos van aparte (`dress`).
		float a = swirl(o, 4.0, 2.2), ring_ = bell(d + (1.0 - on) * 10.0, -5.0, 4.0, 26.0);
		c = over(c, mix(SAND * 0.72, SAND * 1.08, smoothstep(0.34, 0.66, a)), smoothstep(0.26, 0.82, a * 0.80 + ring_ * 0.42 - 0.12) * ring_ * 0.74 * on * (shown > 0.0 ? 1.0 : 0.5));
		float turn = atan(o.y, o.x), r = length(o);
		float arm = pow(0.5 + 0.5 * sin(turn * 2.0 + log(max(r, 4.0)) * 5.0 - t * 4.6 + a * 5.0), 4.5) * smoothstep(0.36, 0.60, n(vec2(turn * 40.74 - t * 60.0, r * 3.0)));
		c = over(c, vec3(0.98, 0.84, 0.70), arm * ring_ * 0.80 * max(shown, 0.0));
	}
	if (gap >= 0.0) {
		vec2 o = (p - mid) * vec2(1.0, 0.78);
		float r = length(o), in_ = smoothstep(0.9, -0.5, b), into = 50.0 * (1.0 - smoothstep(0.0, 0.5, gap));
		// Regueros que bajan hacia el centro, y el grano.
		float flow = n(vec2(atan(o.y, o.x) * 40.74, r * 1.1 + t * 24.0)) * 0.6 + n(vec2(atan(o.y, o.x) * 81.48, r * 2.0 + t * 40.0)) * 0.4, grit = n(w * 15.0 + o / max(r, 1.0) * t * 20.0) * 0.5 + n(w * 31.0) * 0.5;
		vec2 slope = o / max(r, 1.0) * 1.5 * smoothstep(0.10, 0.9, gap) * exp(-r / 24.0) * smoothstep(0.0, 4.0, r);
		float lit = max(dot(normalize(vec3(-slope + (vec2(grit, n(w * 15.0 + 70.0)) - 0.5) * 0.9, 1.0)), SUN), 0.0);
		vec3 sand = mix(DARK_, SAND, clamp(0.02 + lit * 1.25 + (flow - 0.5) * 0.45, 0.0, 1.25));
		float here = smoothstep(into - 3.0, into + 3.0, r + (flow - 0.5) * 12.0), hole_ = drained() + 2.5 * smoothstep(0.4, 0.9, gap);
		float rim_ = r - hole_ + (flow - 0.5) * 9.0;
		sand *= 0.35 + 0.65 * smoothstep(0.0, 9.0, rim_);          // se oscurece al caer
		c = over(c, sand, in_ * here * smoothstep(-0.6, 1.2, rim_));
		// Por el hueco que queda siguen cayendo hilos de arena.
		c = over(c, SAND * 0.8, in_ * smoothstep(0.60, 0.74, n(vec2(o.x * 14.0, o.y * 1.6 - t * 210.0))) * smoothstep(1.0, -2.0, rim_) * smoothstep(-16.0, -2.0, rim_) * smoothstep(0.5, 0.8, gap) * (1.0 - smoothstep(2.5, 3.0, gap)) * 0.7);
	}
	return c;
}
"""
const GRIT := {"one": Color(0.74, 0.55, 0.40), "two": Color(1.0, 0.88, 0.74)}
const DUST := {"one": Color(0.74, 0.57, 0.44), "two": Color(0.95, 0.80, 0.66)}
## Donde el cañon llega junto a la mesa: de ahi se sueltan piedras y polvo.
const CLIFFS := [Vector3(806, 230, -8), Vector3(812, 360, -8), Vector3(232, 430, -8)]


func _init() -> void:
	life = LIFE
	deep = 0.90
	tone = Color(1.0, 0.65, 0.30)
	motes = [{"many": 260, "speed": Vector3(170, 14, 5), "heights": Vector2(-58, 30), "size": 0.6, "streak": Vector3(11, 1, 0.4), "swing": 5.0, "one": Color(0.90, 0.66, 0.40), "two": Color(1.0, 0.84, 0.60), "power": 0.5}]
	lives = true
	rug = RUG
	ends = 3.1


## La grieta de la mesa continua por el barro.
func stir(relief: Node2D, paints: Array, _delta: float) -> void:
	if relief.look != "hex": paints[0].set_shader_parameter("hurt", relief.hurt)


func thud(alive: Node2D, at: Vector2, weight: float) -> void:
	alive.edges(alive.PUFFS, int(lerpf(22, 36, weight)), 2.0, DUST.merged({"out_": Vector2(14, 80), "rise": Vector2(6, 34), "fall": 0.0, "drag": 1.6, "spread": 0.35, "size": 15.0, "grow": 2.2, "thick": 0.62, "ground": -58.0}))
	var near: Vector3 = CLIFFS[0]
	for cliff: Vector3 in CLIFFS:
		if Vector2(cliff.x, cliff.y).distance_to(at) < Vector2(near.x, near.y).distance_to(at): near = cliff
	var away := 1.0 if near.x < alive.MIDDLE.x else -1.0
	alive.burst(alive.DROPS, 46, near, 1.2, {"one": Color(0.52, 0.38, 0.29), "two": Color(0.86, 0.68, 0.55), "area": Vector2(18, 90), "out_": Vector2(2, 20), "rise": Vector2(-10, 40), "fall": 230.0, "wind": Vector3(away * 16.0, 0, 0), "spread": 0.6, "size": 2.5, "shutter": 0.0, "ground": -58.0})
	alive.burst(alive.PUFFS, 24, near + Vector3(away * 6.0, 0, -36), 2.0, DUST.merged({"area": Vector2(20, 100), "out_": Vector2(4, 24), "rise": Vector2(4, 26), "fall": 0.0, "drag": 1.2, "spread": 0.6, "size": 13.0, "grow": 2.0, "thick": 0.7, "ground": -58.0, "late": 0.25}))


func fill(alive: Node2D, at: Vector3) -> void:
	alive.burst(alive.WHIRL, 30, at, 1.2, GRIT.merged({"ring": Vector2(20, 38), "widen": 0.05, "turn": 1.6, "climb": Vector2(0, 3), "size": 0.55, "spread": 1.2, "late": 0.2}))


func dress(alive: Node2D, cell: Dictionary, _shape: Array) -> void:
	if cell["sign"] <= 0.0: return
	cell["leaf"] = alive.painted(alive.whole(alive.WHIRL), GRIT.merged({"from": Vector3(cell["at"].x, cell["at"].y, 0.5), "loop": 1.5, "ring": Vector2(30, 46), "widen": 1.12, "turn": 4.2, "climb": Vector2(1, 13), "size": 0.68, "streak": 0.17}))
	cell["leaf"].render_priority = 1
	alive.relief._put(alive.flock(alive.quad(), 120), cell["leaf"], cell["node"])
