extends "res://scenes/duel/lands_kaiba/land.gd"
## Yami: niebla violeta entre las agujas, con luz que late debajo. Rodea a unos y apaga a otros.

const LIFE := """
const vec3 haze = vec3(0.045, 0.018, 0.095);
// Con un monstruo pesado, cada aguja (map.g: del pie a la punta) tiembla entera.
vec3 sway(vec3 p, vec3 k) { return vec3(vec2(sin(t * 71.0 + floor(p.x / 26.0) * 2.0), cos(t * 63.0 + floor(p.y / 26.0) * 3.0)) * 2.0 * surge * k.g, 0.0); }
vec3 alive(vec3 p, vec3 k) {
	vec3 c = texture(photo, on_photo(p)).rgb;
	vec2 w = vec2(t * 5.0, -t * 2.0);
	vec2 q = level(p);
	float a = n(q * 1.0 + w) * 0.6 + n(q * 2.6 - w * 1.6) * 0.4;
	float b = n(q * 1.7 + w.yx * 1.3 + 30.0);
	float fog = smoothstep(-64.0, -106.0, p.z + (a - 0.5) * 80.0);
	float beat = 0.6 + 0.4 * sin(t * 0.8 + n(p.xy * 0.4) * 9.0);
	// Las agujas se encienden por dentro, del pie a la punta, segun les llega el golpe.
	float lit = push.z * 1.5 + surge * 0.55 * (0.6 + 0.4 * sin(t * 47.0 + p.x * 0.11));
	c += c * vec3(1.5, 0.7, 2.4) * lit * k.g + vec3(0.30, 0.055, 0.80) * lit * k.g * (0.18 + 0.82 * k.g);
	return mix(c, vec3(0.13, 0.035, 0.30) * (0.20 + 4.2 * b * b * beat), fog * 0.88);
}
"""
## Niebla que rodea la carta (a quien pierde fuerza, mas negra y sin brillo) y que se traga la casilla vacia.
const RUG := """
// Humo: casi negro, violeta y, donde le da su propia luz, lila.
vec3 shade(float a) { return mix(mix(vec3(0.030, 0.014, 0.062), vec3(0.205, 0.105, 0.390), smoothstep(0.0, 0.55, a)), vec3(0.52, 0.38, 0.74), smoothstep(0.50, 1.15, a)); }
float rug_high(vec2 p) { return 0.0; }
vec4 rug(vec2 p) {
	vec4 c = vec4(0.0);
	float b = cell(p), beat = 0.78 + 0.22 * sin(t * 1.7 + at.x * 0.05);
	if (shown != 0.0) {
		float on = abs(shown), dark = step(shown, 0.0), d = box(p, half_, 4.0);
		vec2 o = p * vec2(1.0, half_.x / half_.y);
		float a = swirl(o, 1.6, 2.4) * 0.55 + swirl(o, 2.0, 5.6) * 0.30 + swirl(o, 2.2, 13.0) * 0.15;
		float ring_ = bell(d + (1.0 - on) * 12.0, -4.0, mix(5.0, 2.0, dark), 28.0);
		float thick = smoothstep(0.22, 0.72, a * 0.80 + ring_ * 0.48 - 0.16) * smoothstep(0.0, 0.35, ring_);
		// La luz de dentro: mas junto a la carta que fuera.
		float lit = smoothstep(0.28, 0.66, a) * (0.62 + 0.38 * beat) * (0.55 + 0.60 * exp(-max(d, 0.0) * 0.12));
		c = over(c, mix(shade(lit), vec3(0.008, 0.005, 0.016), dark * 0.90), thick * mix(0.92, 0.94, dark) * on);
		c.rgb += vec3(0.30, 0.14, 0.62) * exp(-abs(d - 1.0) * 0.30) * 0.42 * beat * max(shown, 0.0);
	}
	if (gap >= 0.0) {
		vec2 o = (p - mid) * vec2(1.0, 0.78);
		float r = length(o), in_ = smoothstep(2.0, -3.0, b), turn = 5.0 + 4.0 * smoothstep(0.3, 1.2, gap);
		float a = swirl(o, turn, 3.2) * 0.58 + swirl(o, turn * 1.2, 8.0) * 0.42;
		// Entra por los bordes, se cierra sobre el centro y se escurre hacia dentro.
		float into = 52.0 * (1.0 - smoothstep(0.0, 0.55, gap)), gone = 54.0 * smoothstep(1.25, 2.5, gap);
		float here = smoothstep(into - 9.0, into + 6.0, r + (a - 0.5) * 20.0) * (1.0 - smoothstep(46.0 - gone, 58.0 - gone, r + (a - 0.5) * 22.0) * smoothstep(1.15, 1.35, gap));
		c = over(c, shade(smoothstep(0.30, 0.68, a) * 0.92) * (0.6 + 0.4 * beat), here * in_ * smoothstep(0.24, 0.46, a + 0.20) * 0.97);
		float heart = exp(-r * r / 90.0) * bell(gap, 0.35, 0.9, 2.1);
		c = over(c, vec3(0.004, 0.0, 0.012), heart * in_ * 0.9);
		c.rgb += vec3(0.34, 0.18, 0.66) * exp(-pow((r - 11.0) / 5.0, 2.0)) * bell(gap, 0.3, 0.9, 2.0) * (0.3 + a) * in_ * 0.75;
	}
	return c;
}
"""
const GLINTS := {"one": Color(0.28, 0.05, 0.95), "two": Color(0.55, 0.20, 1.0), "hot": Color(0.86, 0.66, 1.0), "glow": 1.0}


func _init() -> void:
	life = LIFE
	deep = 1.0
	tone = Color(0.45, 0.12, 0.95)
	mist = [Color(0.34, 0.14, 0.62), Vector2(-66, -112)]
	motes = [{"many": 150, "speed": Vector3(4, 1, 9), "heights": Vector2(-70, 70), "size": 1.2, "swing": 12.0, "blink": 0.8, "one": Color(0.50, 0.14, 1.0), "two": Color(0.85, 0.45, 1.0), "power": 0.8, "add": true}]
	lives = true
	rug = RUG
	ends = 2.7
	soak = 3
	soak_tone = Color(0.26, 0.09, 0.62)


func thud(alive: Node2D, _at: Vector2, _weight: float) -> void:
	alive.surge = 1.0
	alive.edges(alive.DROPS, 60, 1.3, GLINTS.merged({"out_": Vector2(6, 54), "rise": Vector2(50, 190), "fall": 170.0, "spread": 0.45, "size": 1.3, "shutter": 0.035}))


func fill(alive: Node2D, at: Vector3) -> void:
	alive.burst(alive.WHIRL, 26, at, 1.5, {"one": Color(0.28, 0.06, 0.90), "two": Color(0.70, 0.42, 1.0), "ring": Vector2(16, 36), "widen": 0.15, "turn": 4.5, "climb": Vector2(0, 9), "size": 0.8, "streak": 0.35, "spread": 0.7, "late": 0.15})
