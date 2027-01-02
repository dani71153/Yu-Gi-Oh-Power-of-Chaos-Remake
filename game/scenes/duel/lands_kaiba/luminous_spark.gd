extends "res://scenes/duel/lands_kaiba/land.gd"
## Luminous Spark: un haz recorre el alabastro y enciende las vetas de oro, que llegan hasta las casillas.

const LIFE := """
const vec3 haze = vec3(0.72, 0.60, 0.40);
// Las losas (map.b, su numero) cercanas a la mesa se alzan enteras con un monstruo pesado y se asientan.
vec3 sway(vec3 p, vec3 k) { return vec3(0.0, 0.0, surge * smoothstep(210.0, 10.0, table_edge(p.xy)) * (4.0 + 17.0 * fract(k.b * 9.7))); }
vec3 alive(vec3 p, vec3 k) {
	vec3 c = texture(photo, on_photo(p)).rgb;
	float ray = pow(0.5 + 0.5 * sin(p.x * 0.011 + p.y * 0.006 - t * 0.75 + n(p.xy * 0.5) * 1.6), 7.0);
	float wave = pow(0.5 + 0.5 * sin(distance(p.xy, vec2(525.0, 300.0)) * 0.020 - t * 1.6), 5.0);
	c *= 0.90 + 0.42 * ray;
	c += vec3(1.0, 0.62, 0.20) * k.g * (push.z * 2.6 + surge * 0.9 * smoothstep(210.0, 10.0, table_edge(p.xy)));
	return c + vec3(1.0, 0.56, 0.12) * k.g * (0.12 + 0.95 * wave + 0.5 * ray);
}
"""
## Filigrana de luz que corre hacia la casilla; la vacia se sella con losas de la foto, soldadas con oro.
const RUG := """
const vec3 GOLD = vec3(1.0, 0.60, 0.17);
const vec3 PALE = vec3(1.0, 0.93, 0.74);
// Losas al sol, lejos de la sombra de la mesa; dos sitios para que no salgan todas iguales.
vec2 quarry(vec2 o) { return (fract(at.x * 0.0137 + at.y * 0.0071) < 0.5 ? vec2(930.0, 420.0) : vec2(120.0, 160.0)) + o; }
float rug_high(vec2 p) { return 0.0; }
vec4 rug(vec2 p) {
	vec2 w = at + p;
	vec4 c = vec4(0.0);
	float b = cell(p);
	if (shown != 0.0) {
		float on = abs(shown) * (shown > 0.0 ? 1.0 : 0.3), out_ = abs(b - 1.9);
		// Las mismas vetas del suelo, mas menudas, y la luz que viaja por ellas hasta el canto.
		float v = smoothstep(0.24, 0.62, texture(map, on_map(fold(vec2(525.0, 300.0) + (w - vec2(525.0, 300.0)) * 1.75))).g);
		float run = pow(0.5 + 0.5 * sin(out_ * 0.34 + t * 4.2 + n(w * 1.6) * 5.0), 3.0), reach = smoothstep(4.0 + 15.0 * on, 1.0 + 4.0 * on, out_ + (n(w * 3.0) - 0.5) * 12.0);
		c.rgb += mix(GOLD, PALE, 0.6 * run) * v * (0.35 + 1.15 * run) * reach * on * (b < 0.0 ? 0.75 : 1.0);
		float line = smoothstep(1.25, 0.45, out_), glint = pow(0.5 + 0.5 * sin(atan(p.y - mid.y, p.x - mid.x) * 2.0 - t * 1.9), 6.0);
		c = over(c, mix(GOLD * 0.90, PALE, 0.30 + 0.70 * glint), line * 0.95 * on);
		c.rgb += GOLD * (b < 0.0 ? 0.40 * exp(b * 0.11) : 0.30 * exp(-b * 0.18)) * (0.85 + 0.15 * sin(t * 2.2) + 0.5 * glint) * on;
	}
	if (gap >= 0.0) {
		vec2 o = p - mid, q2 = quarry(o);
		vec3 k = texture(map, on_map(q2)).rgb;
		float in_ = smoothstep(0.9, -0.5, b), r = length(o * vec2(1.0, 0.78)), id = k.b;
		float gone = smoothstep(2.5, 3.3, gap + (fract(id * 5.3) - 0.5) * 0.5);
		// La luz entra desde abajo por toda la casilla...
		float glow = smoothstep(0.0, 0.35, gap) * (1.0 - gone);
		c = over(c, mix(GOLD, PALE, 0.45 + 0.5 * exp(-r * r / 420.0)) * (0.62 + 0.40 * n(w * 4.0 + t * 6.0)), in_ * glow * 0.90);
		// ...y las losas van cayendo en su sitio, con la junta todavia encendida.
		float when = 0.32 + 1.0 * fract(id * 7.1), set_ = smoothstep(when, when + 0.20, gap) * (1.0 - gone);
		vec3 stone = texture(photo, on_photo(vec3(q2, high(q2)))).rgb * (1.0 + 1.3 * exp(-pow((gap - when - 0.18) / 0.14, 2.0)));
		float joint = smoothstep(0.10, 0.46, k.g), beat = exp(-pow((r - (gap - 1.5) * 75.0) / 9.0, 2.0)) * step(1.5, gap);
		c = over(c, stone, set_ * in_ * (1.0 - 0.85 * joint * (1.0 - smoothstep(1.5, 2.4, gap))) * 0.98);
		c.rgb += mix(GOLD, PALE, 0.35) * joint * (0.30 + 0.20 * sin(t * 3.0 - r * 0.2) + 1.3 * beat) * in_ * smoothstep(0.2, 0.6, gap) * (1.0 - gone);
		c.rgb += GOLD * 0.30 * exp(-max(b, 0.0) * 0.20) * (1.0 - in_) * glow * (1.0 - smoothstep(1.2, 2.2, gap));
	}
	return c;
}
"""
const LIGHTS := {"one": Color(1.0, 0.58, 0.14), "two": Color(1.0, 0.84, 0.46), "hot": Color(1.0, 0.96, 0.82), "glow": 1.0}


func _init() -> void:
	life = LIFE
	deep = 0.90
	tone = Color(1.0, 0.80, 0.35)
	fire = [Color(1.0, 0.74, 0.30), 0.45]
	motes = [{"many": 230, "speed": Vector3(3, 1, 8), "heights": Vector2(-30, 90), "size": 1.3, "swing": 6.0, "blink": 1.0, "one": Color(1.0, 0.86, 0.50), "two": Color(1, 1, 0.95), "power": 1.0, "add": true},
		{"many": 26, "speed": Vector3(5, 0, 0.6), "heights": Vector2(-60, -20), "size": 9.0, "streak": Vector3(46, -10, 190), "blink": 0.6, "one": Color(1.0, 0.80, 0.42), "two": Color(1.0, 0.92, 0.70), "power": 0.16, "add": true}]
	lives = true
	rug = RUG
	ends = 3.6
	soak = 4
	soak_tone = Color(1.0, 0.68, 0.26)


func blow(alive: Node2D, _at: Vector2, power: float) -> void:
	alive.edges(alive.DROPS, int(lerpf(34, 60, power)), 1.5, LIGHTS.merged({"out_": Vector2(20, 130), "rise": Vector2(14, 90), "fall": 20.0, "drag": 1.5, "spread": 0.35, "size": 0.9, "shutter": 0.03, "ground": -200.0}))


func thud(alive: Node2D, _at: Vector2, _weight: float) -> void:
	alive.surge = 1.0


func fill(alive: Node2D, at: Vector3) -> void:
	alive.burst(alive.DROPS, 30, at, 1.5, LIGHTS.merged({"area": Vector2(46, 66), "out_": Vector2(0, 8), "rise": Vector2(24, 74), "fall": 4.0, "spread": 0.7, "size": 0.8, "shutter": 0.05, "ground": 0.0, "late": 0.1}))


func dress(alive: Node2D, cell: Dictionary, shape: Array) -> void:
	alive.pictured(cell, terrain)
	if cell["sign"] <= 0.0: return
	cell["leaf"] = alive.painted(alive.whole(alive.DROPS), LIGHTS.merged({"from": Vector3(cell["at"].x, cell["at"].y + cell["mid"].y, 1.0), "rim": Vector2(shape[0].x, shape[0].y), "loop": 2.2, "life": 2.2, "out_": Vector2(0, 5), "rise": Vector2(12, 34), "fall": 2.0, "size": 0.6, "shutter": 0.05}))
	cell["leaf"].render_priority = 1
	alive.relief._put(alive.flock(alive.quad(), 14), cell["leaf"], cell["node"])
