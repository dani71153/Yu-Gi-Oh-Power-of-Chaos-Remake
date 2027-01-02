extends "res://scenes/duel/lands_kaiba/land.gd"
## Mountain: el mar de niebla entra por los valles. Las nubes se abren bajo las cartas.

const LIFE := STILL + """
const vec3 haze = vec3(0.50, 0.60, 0.76);
vec3 alive(vec3 p, vec3 k) {
	vec3 c = texture(photo, on_photo(p)).rgb;
	vec2 m = cloud(level(p), vec2(t * 8.0, t * 2.2));
	float fog = smoothstep(-64.0, -84.0, p.z - (m.y - 0.55) * 74.0 + cleared(level(p)) * 95.0) * 0.96;
	return mix(c, mix(vec3(0.22, 0.28, 0.39), vec3(0.84, 0.87, 0.91), m.x), fog);
}
"""
## Un anillo de nubes con viento; en la casilla vacia, el abismo un instante y la niebla que lo tapa.
const RUG := """
const vec3 LOW_ = vec3(0.20, 0.27, 0.39);
const vec3 TOP_ = vec3(0.86, 0.90, 0.95);
float rug_high(vec2 p) { return 0.0; }
vec4 rug(vec2 p) {
	vec2 w = at + p;
	vec4 c = vec4(0.0);
	float b = cell(p);
	if (shown != 0.0) {
		float on = abs(shown), d = box(p, half_, 3.0);
		vec2 m = cloud(w * 2.5, vec2(t * 15.0, t * 3.0)), thin = cloud(w * 1.4 + 140.0, vec2(t * 9.0, -t * 2.0));
		// Mas espesas por unos lados que por otros, y abiertas hacia la carta.
		float uneven = n(w * 1.5 + vec2(t * 5.0, t * 1.5)) - 0.5, ring_ = bell(d + (1.0 - on) * 14.0, -1.0, 8.0, 29.0);
		c = over(c, mix(LOW_, TOP_, thin.x), smoothstep(0.42, 0.95, thin.y * 0.5 + ring_ * 0.42 + uneven * 0.5) * smoothstep(0.0, 0.3, ring_) * 0.55 * on);
		c = over(c, mix(LOW_ * 1.1, TOP_, clamp(m.x * 1.12, 0.0, 1.0)), smoothstep(0.58, 0.84, m.y * 0.66 + ring_ * 0.30 + uneven * 0.85) * smoothstep(0.0, 0.35, ring_) * 0.94 * on);
		// Hilos de viento que cruzan por encima.
		float line = n(vec2(w.x * 0.9 - t * 120.0, w.y * 13.0 + sin(w.x * 0.05 + t) * 14.0)) * 0.6 + n(vec2(w.x * 2.0 - t * 190.0, w.y * 27.0)) * 0.4;
		c = over(c, TOP_, smoothstep(0.58, 0.74, line) * bell(d, -2.0, 7.0, 26.0) * 0.55 * max(shown, 0.0));
	}
	if (gap >= 0.0) {
		vec2 o = p - mid;
		float r = length(o * vec2(1.0, 0.78)), in_ = smoothstep(0.9, -0.5, b);
		// Muy abajo: los mismos picos, diminutos y azulados, con el mar de nubes entre ellos.
		vec2 drop = eye.z > 0.0 ? (w - eye.xy) / eye.z : vec2(0.0, -0.5), far_ = vec2(165.0, 395.0) + (o + drop * 26.0) * 2.5;
		float tall = high(far_);
		vec3 low = texture(photo, on_photo(vec3(far_, tall)), 1.0).rgb * vec3(0.80, 0.95, 1.20) + vec3(0.020, 0.038, 0.075);
		vec2 sea_ = cloud(level(vec3(far_, tall)) * 1.3, vec2(t * 9.0, t * 3.0));
		low = mix(low, mix(vec3(0.10, 0.16, 0.28), vec3(0.50, 0.62, 0.80), sea_.x), smoothstep(-66.0, -88.0, tall - (sea_.y - 0.55) * 70.0) * 0.92);
		low *= 0.40 + 0.60 * smoothstep(0.0, 15.0, -b);
		c = over(c, low, in_ * smoothstep(0.0, 5.0, gap * 190.0 - r) * (1.0 - smoothstep(1.7, 1.9, gap)));
		// La niebla sube, lo tapa y se abre sola.
		vec2 m = cloud(w * 2.3 + vec2(0.0, 26.0 * gap), vec2(t * 15.0, t * 5.0));
		float up_ = smoothstep(0.75, 1.6, gap), gone = smoothstep(2.0, 3.2, gap);
		float fog = smoothstep(0.0, 0.26, m.y + up_ * 1.25 - 1.02 + 0.25 * smoothstep(14.0, 0.0, -b) * up_) * (1.0 - smoothstep(0.0, 0.30, gone * 1.35 - m.y * 0.95));
		c = over(c, mix(LOW_, TOP_, clamp(m.x * 1.1, 0.0, 1.0)), fog * smoothstep(3.0 + 5.0 * m.y, -3.0, b) * 0.97);
	}
	return c;
}
"""
const SNOW := {"one": Color(0.52, 0.60, 0.72), "two": Color(0.92, 0.95, 1.0)}
## Picos que se ven detras de la mesa con todas las camaras, de donde baja el alud: x, y y altura.
const PEAKS := [Vector3(246, -2, 22), Vector3(516, -14, 4), Vector3(690, -20, 18), Vector3(748, 2, 54)]


func _init() -> void:
	life = LIFE
	deep = 0.72
	tone = Color(0.55, 0.75, 1.0)
	sky = true
	mist = [Color(0.72, 0.82, 0.95), Vector2(-56, -104)]
	motes = [{"many": 210, "speed": Vector3(38, 8, -11), "heights": Vector2(-60, 110), "size": 0.9, "swing": 9.0, "one": Color(0.9, 0.95, 1.0), "two": Color(1, 1, 1), "power": 0.75}]
	lives = true
	rug = RUG
	ends = 3.4
	soak = 3
	soak_tone = Color(0.55, 0.66, 0.82)


## El golpe ya abre un circulo en la niebla (`cleared`); el viento que empuja levanta nieve en los dos costados.
func blow(alive: Node2D, _at: Vector2, power: float) -> void:
	alive.edges(alive.DROPS, int(lerpf(40, 70, power)), 1.5, SNOW.merged({"out_": Vector2(40, 150), "rise": Vector2(14, 70), "fall": 30.0, "drag": 1.4, "spread": 0.35, "size": 0.9, "shutter": 0.05, "ground": -200.0}))


## Un alud en el pico mas cercano.
func thud(alive: Node2D, at: Vector2, weight: float) -> void:
	var near: Vector3 = PEAKS[0]
	for peak: Vector3 in PEAKS:
		if absf(peak.x - at.x) < absf(near.x - at.x): near = peak
	alive.burst(alive.PUFFS, int(lerpf(44, 80, weight)), near, 2.3, SNOW.merged({"one": Color(0.80, 0.86, 0.94), "two": Color(1.0, 1.0, 1.0), "area": Vector2(46, 14), "out_": Vector2(6, 44), "rise": Vector2(0, 34), "fall": 56.0, "wind": Vector3(0, 5, 0), "spread": 0.8, "size": 11.0, "grow": 1.9, "thick": 1.0, "ground": -44.0}))
	alive.burst(alive.DROPS, 90, near, 1.5, SNOW.merged({"area": Vector2(46, 12), "out_": Vector2(4, 50), "rise": Vector2(10, 90), "fall": 190.0, "spread": 0.8, "size": 1.5, "ground": -60.0}))


func dress(alive: Node2D, cell: Dictionary, _shape: Array) -> void:
	alive.pictured(cell, terrain)
	cell["paint"].set_shader_parameter("clouds", alive.Relief._common("clouds"))
	cell["paint"].set_shader_parameter("clouds_high", alive.Relief._common("clouds_high"))
