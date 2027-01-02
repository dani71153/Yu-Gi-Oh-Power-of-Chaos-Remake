extends "res://scenes/duel/lands_kaiba/land.gd"
## Rising Air Current: el mar de nubes corre entre las columnas. El aire levanta las cartas.

const LIFE := """
const vec3 haze = vec3(0.60, 0.72, 0.88);
// Cada isla (map.g, su numero) baja y sube entera, como una boya.
vec3 sway(vec3 p, vec3 k) { return vec3(0.0, 0.0, -17.0 * surge * sin((1.0 - surge) * 9.0 + k.g * 2.5) * smoothstep(0.03, 0.10, k.g)); }
vec3 alive(vec3 p, vec3 k) {
	vec2 o = p.xy - vec2(525.0, 300.0);
	vec2 q = level(p);
	vec2 m = cloud(q, vec2(t * 10.0, t * 3.0));
	float high_ = n(q * 0.45 - vec2(t * 5.0, t * 1.5));
	vec3 c = texture(photo, on_photo(p)).rgb;
	float open_ = cleared(q);
	float fog = smoothstep(-44.0, -66.0, p.z - (m.y - 0.55) * 64.0 + open_ * 62.0);
	vec3 white = mix(vec3(0.25, 0.36, 0.55), vec3(0.95, 0.96, 0.97), clamp(m.x * (0.78 + 0.44 * high_), 0.0, 1.0));
	// La luz calida de la foto, para que la sombra de la mesa caiga tambien en las nubes.
	float lit = smoothstep(0.10, 0.75, c.r + c.g * 0.3);
	// Por el claro se ve el cielo de abajo, no la foto.
	vec3 below = mix(vec3(0.09, 0.22, 0.46), vec3(0.30, 0.48, 0.72), m.y) * mix(0.7, 1.0, lit);
	c = mix(c, below, open_ * smoothstep(-52.0, -60.0, p.z));
	return mix(c, white * mix(0.82, 1.04, lit * smoothstep(-40.0, -80.0, p.z)), fog);
}
"""
## La sombra de la carta que flota y el aire que sube en espiral.
const RUG := """
const vec3 AIR = vec3(0.86, 0.93, 1.0);
// Hilos de aire: espirales finas que giran hacia fuera o hacia dentro.
float wisps(vec2 o, float arms, float pace, float tight) {
	float r = length(o), a = atan(o.y, o.x), s = a * arms + log(max(r, 3.0)) * tight - t * pace;
	float thin = pow(0.5 + 0.5 * sin(s + (swirl(o, 2.0, 5.0) - 0.5) * 5.0), 9.0);
	return thin * smoothstep(0.34, 0.62, n(vec2(a * 40.74 - t * 30.0, r * 2.2 + t * 12.0)));
}
float rug_high(vec2 p) { return 0.0; }
vec4 rug(vec2 p) {
	vec2 w = at + p;
	vec4 c = vec4(0.0);
	float b = cell(p);
	if (shown != 0.0) {
		float on = abs(shown), d = box(p, half_, 3.0);
		vec2 o = p * vec2(1.0, half_.x / half_.y);
		// El aire empuja desde abajo: nube baja que se abre en anillo.
		vec2 m = cloud(w * 6.0 - normalize(o + 0.01) * t * 26.0, vec2(t * 8.0, t * 3.0));
		float ring_ = bell(d, -6.0, 4.0, 22.0);
		c = over(c, mix(vec3(0.30, 0.42, 0.62), vec3(0.93, 0.96, 1.0), m.x), smoothstep(0.64, 0.92, m.y * 0.55 + ring_ * 0.60) * 0.62 * on);
		float line = wisps(o, 3.0, 5.2, 4.0) + 0.7 * wisps(o * 1.1, 2.0, 7.4, 6.0);
		c = over(c, AIR, clamp(line, 0.0, 1.0) * bell(d, -4.0, 6.0, 27.0) * 0.85 * max(shown, 0.0));
		c = over(c, vec3(0.004, 0.010, 0.022), smoothstep(8.0, -5.0, box(p - vec2(lifted * 0.9, lifted * 1.4), half_, 3.0)) * clamp(lifted / 3.0, 0.0, 1.0) * 0.55);
	}
	if (gap >= 0.0) {
		vec2 o = (p - mid) * vec2(1.0, 0.78);
		float r = length(o), in_ = smoothstep(0.9, -0.5, b), on = smoothstep(0.0, 0.22, gap) * (1.0 - smoothstep(1.3, 2.3, gap));
		// El embudo: paredes de aire que giran y, en el centro, el azul de abajo.
		float wall = swirl(o, 9.0, 4.0) * 0.55 + swirl(o, 11.0, 11.0) * 0.45;
		float eye_ = 5.0 + 5.0 * smoothstep(0.1, 0.7, gap);
		float a = smoothstep(0.30, 0.66, wall + 0.30 * bell(r, eye_ - 3.0, eye_ + 7.0, 46.0) - 0.08) * smoothstep(eye_ - 5.0, eye_ + 5.0, r);
		c = over(c, vec3(0.05, 0.14, 0.32), in_ * on * 0.80 * smoothstep(44.0, 6.0, r));
		c = over(c, mix(vec3(0.34, 0.47, 0.68), vec3(0.95, 0.98, 1.0), smoothstep(0.32, 0.68, wall)), a * in_ * on * 0.94);
		float line = wisps(o, 3.0, 13.0, 5.0) + wisps(o, 2.0, 17.0, 8.0);
		c = over(c, AIR, clamp(line, 0.0, 1.0) * on * smoothstep(5.0, -4.0, b) * smoothstep(4.0, 9.0, r));
	}
	return c;
}
"""
const LEAF := {"one": Color(0.16, 0.34, 0.06), "two": Color(0.52, 0.60, 0.16), "leaf": 1.0}
const WIND := {"one": Color(0.72, 0.84, 0.98), "two": Color(1.0, 1.0, 1.0)}


func _init() -> void:
	life = LIFE
	deep = 0.84
	tone = Color(0.55, 0.85, 1.0)
	sky = true
	mist = [Color(0.86, 0.92, 0.98), Vector2(-26, -76)]
	motes = [{"many": 60, "speed": Vector3.ZERO, "heights": Vector2(-60, 110), "size": 1.0, "streak": Vector3(62, 0, 0), "whirl": 0.55, "one": Color(0.85, 0.95, 1.0), "two": Color(1, 1, 1), "power": 0.30},
		{"many": 70, "speed": Vector3.ZERO, "heights": Vector2(-50, 110), "size": 1.5, "whirl": 0.5, "one": Color(0.45, 0.66, 0.25), "two": Color(0.80, 0.86, 0.45), "power": 0.95}]
	lives = true
	rug = RUG
	ends = 2.5
	soak = 3
	soak_tone = Color(0.70, 0.82, 1.0)
	floats = Vector2(3.2, 1.8)


## El golpe ya abre un circulo en las nubes (`cleared`); en los costados arrastra hojas.
func blow(alive: Node2D, _at: Vector2, power: float) -> void:
	alive.edges(alive.DROPS, int(lerpf(20, 36, power)), 1.3, WIND.merged({"out_": Vector2(60, 200), "rise": Vector2(10, 60), "fall": 0.0, "drag": 1.6, "spread": 0.3, "size": 0.7, "shutter": 0.16, "ground": -200.0, "power": 0.7}))


func thud(alive: Node2D, _at: Vector2, _weight: float) -> void:
	alive.surge = 1.0


## El remolino se lleva lo que queda hacia arriba.
func fill(alive: Node2D, at: Vector3) -> void:
	alive.burst(alive.WHIRL, 22, at, 1.5, WIND.merged({"ring": Vector2(7, 26), "widen": 1.9, "turn": 7.0, "climb": Vector2(30, 92), "size": 0.55, "streak": 1.1, "spread": 0.7, "power": 0.9}))
	alive.burst(alive.WHIRL, 18, at, 1.9, LEAF.merged({"ring": Vector2(6, 28), "widen": 2.0, "turn": 5.0, "climb": Vector2(28, 88), "size": 2.3, "spread": 0.6, "late": 0.1}))


func dress(alive: Node2D, cell: Dictionary, _shape: Array) -> void:
	cell["paint"].set_shader_parameter("clouds", alive.Relief._common("clouds"))
	cell["paint"].set_shader_parameter("clouds_high", alive.Relief._common("clouds_high"))
	if cell["sign"] <= 0.0: return
	cell["leaf"] = alive.painted(alive.whole(alive.WHIRL), LEAF.merged({"from": Vector3(cell["at"].x, cell["at"].y, 1.0), "loop": 2.6, "ring": Vector2(33, 47), "widen": 1.25, "turn": 1.7, "climb": Vector2(7, 22), "size": 2.1}))
	cell["leaf"].render_priority = 1
	alive.relief._put(alive.flock(alive.quad(), 9), cell["leaf"], cell["node"])
