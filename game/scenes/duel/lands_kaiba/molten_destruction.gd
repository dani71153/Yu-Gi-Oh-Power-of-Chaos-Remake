extends "res://scenes/duel/lands_kaiba/land.gd"
## Molten Destruction: la lava corre y respira.

const LIFE := """
vec3 sway(vec3 p, vec3 k) { return vec3(0.0, 0.0, (push.z * 22.0 + surge * 9.0) * k.g); }
const vec3 haze = vec3(0.10, 0.02, 0.012);
vec3 alive(vec3 p, vec3 k) {
	vec2 w = vec2(n(p.xy * 2.0 + vec2(t * 5.0, 0.0)), n(p.xy * 2.0 + vec2(70.0, t * 5.0))) - 0.5;
	vec3 c = texture(photo, on_photo(p + vec3(w * 11.0 * k.g, 0.0))).rgb;
	float flow = n(p.xy * 3.2 + vec2(t * 7.0, t * 9.0)) * 0.6 + n(p.xy * 7.0 - vec2(t * 6.0, t * 3.0)) * 0.4;
	float beat = 0.5 + 0.5 * sin(t * 0.9 + p.x * 0.012 + p.y * 0.009);
	c *= mix(vec3(1.0), mix(vec3(0.62, 0.20, 0.05), vec3(1.12, 1.02, 0.95), smoothstep(0.28, 0.66, flow)), k.g);
	c += vec3(1.0, 0.34, 0.05) * (push.z * 1.1 + surge * 0.55) * (k.g * (0.5 + flow) + 0.05);
	return c + vec3(0.55, 0.05, 0.003) * k.g * k.g * beat * flow;
}
"""
## La lava de cada casilla.
const RUG := """
float flow(vec2 w) { return n(w * 4.0 + vec2(t * 9.0, t * 6.0)) * 0.6 + n(w * 9.0 - vec2(t * 7.0, t * 4.0)) * 0.4; }
// La roca y la lava salen de la foto del paisaje: dos trozos sin nada mas.
vec3 rock(vec2 o) { return texture(photo, vec2(0.428, 0.672) + o * 1.4 / vec2(1080.0, 666.0)).rgb; }
vec3 melt(vec2 w, vec2 o) {
	vec2 bend = vec2(n(w * 3.0 + t * 7.0), n(w * 3.0 + 70.0 - t * 6.0)) - 0.5;
	vec3 c = texture(photo, vec2(0.474, 0.922) + (o * 0.95 + bend * 11.0) / vec2(1080.0, 666.0)).rgb;
	return c * mix(vec3(0.50, 0.11, 0.02), vec3(1.08, 0.74, 0.46), smoothstep(0.24, 0.74, flow(w * 0.7)));
}
vec3 ember(float x) {
	vec3 c = mix(vec3(0.03, 0.002, 0.0), vec3(0.62, 0.05, 0.004), smoothstep(0.08, 0.45, x));
	c = mix(c, vec3(1.0, 0.36, 0.04), smoothstep(0.42, 0.74, x));
	return mix(c, vec3(1.0, 0.84, 0.48), smoothstep(0.74, 1.0, x));
}
float wide() { return mix(6.0, 23.0, smoothstep(0.14, 0.66, gap)); }
float dome(vec2 p) {
	vec2 o = (p - mid) * vec2(1.0, 0.86);
	float r = length(o) * (1.0 + 0.5 * (textureLod(noise, (at + o / max(length(o), 1.0) * 17.0) / 90.0 + t * 0.03, 0.0).r - 0.5));
	return sqrt(max(1.0 - r * r / (wide() * wide()), 0.0)) * smoothstep(0.10, 0.30, gap) * (1.0 - smoothstep(0.66, 0.71, gap));
}
float rug_high(vec2 p) {
	if (gap < 0.0) return 0.0;
	float r = length((p - mid) * vec2(1.0, 0.82)), out_ = (gap - 0.66) * 52.0;
	float h = 1.5 * smoothstep(0.0, 0.2, gap) * (1.0 - smoothstep(2.6, 3.6, gap)) + 22.0 * dome(p);
	h += 6.0 * exp(-pow((r - out_) / 4.5, 2.0)) * smoothstep(0.66, 0.72, gap) * exp(-max(gap - 0.66, 0.0) * 2.6);
	return h * smoothstep(0.0, -7.0, cell(p));
}
vec4 rug(vec2 p) {
	vec2 w = at + p;
	vec4 c = vec4(0.0);
	if (shown != 0.0) {
		// El canto de la casilla, al rojo: unos tramos arden y otros apenas se encienden.
		float on = abs(shown), rough = n(w * 9.0) * 0.6 + n(w * 21.0) * 0.4;
		float b = cell(p) - 1.6 + (rough - 0.5) * 2.4;
		float heat = (0.30 + 1.1 * smoothstep(0.34, 0.70, n(w * 1.7 + vec2(t * 3.0, -t * 2.2)))) * (0.75 + 0.5 * rough) * (0.94 + 0.06 * sin(t * 5.0 + w.x * 0.1));
		float metal = smoothstep(2.3, 1.2, abs(b));
		c = over(c, ember(heat * (0.55 + 0.45 * smoothstep(1.6, 0.0, abs(b)))), metal * smoothstep(0.10, 0.45, heat) * 0.92 * on);
		// Su calor en el cristal y en la mesa.
		c.rgb += vec3(0.95, 0.20, 0.02) * heat * (b < 0.0 ? 0.42 * exp(b * 0.16) : 0.34 * exp(-b * 0.30)) * (1.0 - metal * 0.6) * on;
	}
	if (gap >= 0.0) {
		vec2 o = p - mid;
		float in_ = smoothstep(0.9, -0.5, cell(p));
		// Sube desde los bordes, y al final se va como vino.
		float up_ = in_ * smoothstep(0.0, 0.10, gap * 1.9 - (1.0 - smoothstep(0.0, 34.0, -cell(p))) * 0.06 - n(w * 3.0) * 0.28) * (1.0 - smoothstep(2.9, 3.7, gap));
		float ball = dome(p), r = length(o * vec2(1.0, 0.82));
		vec3 lava = melt(w, o);
		lava += vec3(1.0, 0.42, 0.08) * 1.3 * exp(-pow((r - (gap - 0.66) * 52.0) / 6.0, 2.0)) * smoothstep(0.66, 0.70, gap) * exp(-max(gap - 0.66, 0.0) * 2.4);
		// La burbuja: piel que se estira, se raja y deja ver la luz de dentro.
		if (ball > 0.0) {
			vec2 e = vec2(0.6, 0.0);
			vec3 normal = normalize(vec3(rug_high(p - e.xy) - rug_high(p + e.xy), rug_high(p - e.yx) - rug_high(p + e.yx), 1.2));
			vec2 s = o / wide() * 19.0;
			float near_ = smoothstep(0.25, 0.64, gap), web = abs(n((at + s) * 5.5) * 0.7 + n((at + s) * 13.0) * 0.3 - 0.5) * 2.0;
			float lit = 0.18 + 1.9 * pow(max(dot(normal, SUN), 0.0), 1.5), low = pow(1.0 - clamp(normal.z, 0.0, 1.0), 1.5);
			vec3 skin = (rock(s) + vec3(0.10, 0.025, 0.012)) * lit + vec3(0.95, 0.20, 0.02) * (0.9 * low * max(0.35 - dot(normal.xy, SUN.xy), 0.0) + 0.30 * near_ * n(w * 6.0));
			float split_ = smoothstep(0.04 + 0.10 * near_, 0.0, web) * smoothstep(0.40, 0.56, n((at + s) * 3.0 + 50.0) + 0.16 * near_);
			skin = mix(skin, ember(0.40 + 0.36 * near_ * (0.3 + split_)), split_ * (0.4 + 0.6 * near_));
			lava = mix(lava * (1.0 - 0.4 * smoothstep(0.0, 0.10, ball)), skin, smoothstep(0.05, 0.62, ball) * 0.96);
		}
		// Se enfria a trozos, con el filo todavia encendido.
		float cold = gap - 1.0 - n(w * 3.1 + 20.0) * 1.5;
		vec3 crust = rock(o);
		crust += vec3(0.55, 0.05, 0.004) * smoothstep(0.10, 0.0, crust.g) * (0.25 + n(w * 6.0)) * exp(-max(gap - 1.5, 0.0) * 1.1);
		lava = mix(lava, crust, smoothstep(0.0, 0.16, cold + 0.55));
		lava += vec3(1.0, 0.30, 0.04) * exp(-pow((cold + 0.50) / 0.10, 2.0)) * 0.7;
		c = over(c, lava, up_);
		c.rgb += vec3(0.9, 0.20, 0.03) * 0.26 * exp(-max(cell(p), 0.0) * 0.20) * (1.0 - in_) * smoothstep(0.0, 0.25, gap) * (1.0 - smoothstep(0.9, 1.9, gap));
	}
	return c;
}
"""
const JETS := [Vector3(238, 300, -56), Vector3(818, 222, -56)]     # donde la lava llega junto a la mesa
const HOT := {"one": Color(0.95, 0.15, 0.015), "two": Color(1.0, 0.44, 0.07), "glow": 1.0}


func _init() -> void:
	life = LIFE
	deep = 1.0
	tone = Color(1.0, 0.35, 0.06)
	fire = [Color(1.0, 0.42, 0.06), 1.0]
	motes = [{"many": 300, "speed": Vector3(10, 3, 46), "heights": Vector2(-50, 120), "size": 0.9, "streak": Vector3(1.0, 0, 5), "swing": 9.0, "one": Color(1.0, 0.30, 0.04), "two": Color(1.0, 0.68, 0.20), "power": 1.0, "add": true}]
	lives = true
	rug = RUG
	ends = 3.7
	soak = 2


func blow(alive: Node2D, _at: Vector2, power: float) -> void:
	for from: Vector3 in JETS:
		alive.burst(alive.DROPS, int(lerpf(150, 260, power)), from, 1.7, HOT.merged({"area": Vector2(12, 10), "out_": Vector2(1, 42), "rise": Vector2(90, lerpf(330.0, 480.0, power)), "fall": 480.0, "spread": 0.55, "size": 3.8, "shutter": 0.030}))
		alive.burst(alive.DROPS, 50, from + Vector3(0, 0, 20), 2.2, HOT.merged({"area": Vector2(24, 24), "out_": Vector2(4, 46), "rise": Vector2(60, 190), "fall": 60.0, "drag": 1.2, "spread": 0.8, "size": 0.9, "shutter": 0.03}))


func thud(alive: Node2D, _at: Vector2, _weight: float) -> void:
	alive.surge = 1.0
	alive.edges(alive.DROPS, 90, 1.5, HOT.merged({"out_": Vector2(4, 40), "rise": Vector2(60, 220), "fall": 270.0, "spread": 0.4, "size": 2.8, "shutter": 0.025}))


func fill(alive: Node2D, at: Vector3) -> void:
	alive.burst(alive.DROPS, 64, at + Vector3(0, 0, 12), 1.0, HOT.merged({"area": Vector2(28, 32), "out_": Vector2(6, 84), "rise": Vector2(30, 180), "fall": 290.0, "spread": 0.08, "size": 1.5, "shutter": 0.04, "ground": 0.0, "late": 0.66}))
	alive.burst(alive.DROPS, 40, at, 1.6, HOT.merged({"area": Vector2(40, 60), "out_": Vector2(0, 14), "rise": Vector2(18, 60), "fall": 6.0, "spread": 0.6, "size": 0.9, "ground": 0.0, "late": 0.66}))


func dress(alive: Node2D, cell: Dictionary, shape: Array) -> void:
	if alive.Relief._open.has(terrain): cell["paint"].set_shader_parameter("photo", alive.Relief._open[terrain][0])
	var sparks: MultiMeshInstance3D = alive.flock(alive.quad(), 16)
	cell["leaf"] = alive.painted(alive.whole(alive.DROPS), HOT.merged({"from": Vector3(cell["at"].x, cell["at"].y + cell["mid"].y, 1.0), "rim": Vector2(shape[0].x, shape[0].y), "loop": 1.7, "life": 1.7, "out_": Vector2(0, 7), "rise": Vector2(14, 42), "fall": 4.0, "size": 0.62, "shutter": 0.05}))
	cell["leaf"].render_priority = 1
	alive.relief._put(sparks, cell["leaf"], cell["node"])
