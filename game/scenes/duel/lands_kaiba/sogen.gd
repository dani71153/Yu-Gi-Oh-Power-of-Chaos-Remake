extends "res://scenes/duel/lands_kaiba/land.gd"
## Sogen: olas de viento por la hierba, que abre paso a las cartas y cierra las casillas vacias.

const LIFE := """
const vec3 haze = vec3(0.42, 0.48, 0.34);
float gust(vec2 p) { return textureLod(noise, (vec2(p.x * 0.42 + p.y * 0.20, p.y * 1.1) - vec2(t * 34.0, t * 5.0)) / 256.0, 0.0).r; }
// Un golpe tumba la hierba hacia fuera; un monstruo pesado la aplasta en redondo y ella sola se levanta.
float crushed(vec2 p) { return surge * cleared(p); }
vec3 sway(vec3 p, vec3 k) { return vec3((smoothstep(0.35, 0.75, gust(p.xy)) * vec2(7.0, 0.0) + push.xy * 26.0) * k.g, -11.0 * crushed(p.xy) * k.g); }
vec3 alive(vec3 p, vec3 k) {
	float w = max(smoothstep(0.40, 0.72, gust(p.xy)), push.z * 2.8), low = crushed(p.xy) * k.g;
	vec2 shake = vec2(sin(t * 7.0 + p.x * 0.35 + p.y * 0.22), 0.0) * (0.25 + w) * 1.1 + push.xy * 5.0;
	vec3 c = texture(photo, on_photo(p + vec3(shake * k.g, 0.0))).rgb;
	c = mix(c, c * vec3(1.42, 1.36, 1.10) + vec3(0.05, 0.055, 0.012), min(w, 1.7) * k.g * 0.85);
	// Tumbada, enseña el reves de las hojas, mas palido.
	c = mix(c, c * 0.55 + vec3(0.13, 0.15, 0.06), low * 0.75);
	float cloud = smoothstep(0.46, 0.64, n(p.xy * 0.30 - vec2(t * 5.0, t * 1.2) + 60.0));
	return c * mix(vec3(1.0), vec3(0.58, 0.64, 0.74), cloud * 0.8);
}
"""
## El prado de la foto, al sol, del que sale la hierba.
const RUG := """
vec3 meadow(vec2 o) { vec2 w = vec2(900.0, 250.0) + o; return texture(photo, on_photo(vec3(w, high(w)))).rgb; }
float rug_high(vec2 p) { return 0.0; }
vec4 rug(vec2 p) {
	vec2 w = at + p;
	vec4 c = vec4(0.0);
	float b = cell(p), grain = n(w * 7.0) * 0.5 + n(w * 19.0) * 0.5, gust = smoothstep(0.35, 0.75, n(w * vec2(0.9, 1.3) - vec2(t * 42.0, t * 7.0)));
	vec3 turf = meadow(p) * (0.62 + 0.55 * gust);
	if (shown != 0.0) {
		float on = abs(shown), d = box(p, half_, 3.0);
		c = over(c, turf, smoothstep(9.5, 5.5, d + (grain - 0.5) * 15.0 + (1.0 - on) * 14.0) * (shown > 0.0 ? 1.0 : 0.4));
		c.rgb += vec3(0.62, 0.66, 0.10) * exp(-abs(d - 1.0) * 0.30) * (0.16 + 0.10 * sin(t * 1.6)) * max(shown, 0.0);
	}
	if (gap >= 0.0) {
		float into = 48.0 * smoothstep(0.0, 0.8, gap) - 48.0 * smoothstep(3.0, 3.9, gap);
		c = over(c, turf, smoothstep(0.9, -1.0, b) * smoothstep(into + 2.0, into - 4.0, -b + (grain - 0.5) * 12.0));
	}
	return c;
}
"""
## Hierba de verdad: cada hoja es una tira curva. INSTANCE_CUSTOM: su sitio y dos azares.
const BLADES := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
%s
uniform vec3 from;
uniform vec2 area = vec2(32.0, 43.0);
uniform float age = 0.0;
uniform float life = 1.0;
uniform float power = -1.0;            // 0 a 1: un corro alrededor de la carta; negativo, el cesped de la casilla vacia
uniform float tall = 10.0;
uniform float thick = 0.95;
uniform float bloom = 0.0;             // 1: en vez de hojas, flores
varying vec4 ink;
varying vec2 uv_;
varying float kind_;
vec2 flat_(vec3 p) { vec3 q = to_screen * vec3(p.xy, 1.0) + up * p.z; return q.xy / q.z; }
void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	vec2 o = (s.xy * 2.0 - 1.0) * area, s2 = fract(s.zw * vec2(17.31, 31.73) + s.yx * 5.3);
	float v = VERTEX.y + 0.5, g;
	vec2 away = o / max(length(o), 1.0);
	if (power >= 0.0) g = smoothstep(s.w * 0.5, 0.5 + s.w * 0.5, power);
	else {
		float in_ = max(min(area.x - abs(o.x), area.y - abs(o.y)), 0.0);
		g = smoothstep(0.0, 0.42, age - in_ * 0.017 - s.w * 0.16 - bloom * 0.55) * (1.0 - smoothstep(0.0, 0.5, age - life + 1.25 - in_ * 0.012 - s.w * 0.2));
	}
	// El viento entra por la izquierda, a rachas.
	vec2 base = from.xy + o;
	float gust = textureLod(noise, (base * vec2(0.9, 1.3) - vec2(t * 42.0, t * 7.0)) / 256.0, 0.0).r;
	vec2 lean = vec2(0.10 + 1.1 * smoothstep(0.35, 0.75, gust) + 0.10 * sin(t * 5.0 + base.x * 0.4 + s.z * 6.0), 0.12 * sin(t * 3.1 + base.y * 0.3)) + (s2 - 0.5) * 0.7 + away * (power >= 0.0 ? 0.55 : 0.0);
	float h = tall * (0.55 + 0.75 * s.z) * g;
	float tip = mix(v, 1.0, bloom);
	vec3 p = from + vec3(o + lean * h * tip * tip, h * tip * (1.0 - 0.16 * min(length(lean), 1.6) * tip));
	vec2 a = flat_(p), dot_;
	if (bloom > 0.5) {
		dot_ = a + VERTEX.xy * vec2(1.0, 1.7) * thick * (0.75 + 0.5 * s2.x) * smoothstep(0.3, 1.0, g);
		uv_ = VERTEX.xy * vec2(1.0, 2.0);
	} else {
		vec2 along = flat_(p + vec3(lean * (0.3 + tip), 1.0 - 0.3 * tip)) - a;
		along /= max(length(along), 0.001);
		dot_ = a + vec2(-along.y, along.x) * VERTEX.x * thick * (0.7 + 0.5 * s2.y) * (1.0 - v * v * 0.92) * smoothstep(0.0, 0.3, g);
		uv_ = vec2(VERTEX.x, v);
	}
	kind_ = s2.y;
	vec4 back = seen(p);
	VERTEX = vec3((dot_.x - 515.0) / 285.0 * aspect * -back.z, -(dot_.y - 300.0) / 300.0 * -back.z, back.z);
	// El color de cada hoja sale del prado de la foto; las rachas la ponen clara, como alli.
	vec2 spot = vec2(885.0, 235.0) + s2 * 36.0;
	vec3 leaf = textureLod(photo, on_photo(vec3(spot, high(spot))), 2.0).rgb * mix(vec3(0.42, 0.50, 0.40), vec3(1.55, 1.40, 1.25), v * (0.55 + 0.45 * s.z));
	ink = vec4(leaf * (1.0 + 0.55 * smoothstep(0.42, 0.75, gust) * v), step(0.02, g));
	if (bloom > 0.5) ink.rgb = s2.y < 0.45 ? vec3(0.90, 0.88, 0.82) : s2.y < 0.72 ? vec3(0.50, 0.34, 0.88) : vec3(0.98, 0.60, 0.07);
}
void fragment() {
	float a = ink.a; vec3 c = ink.rgb;
	if (bloom > 0.5) {
		float r = length(uv_), petal = 0.56 + 0.40 * abs(cos(atan(uv_.y, uv_.x) * 2.5 + kind_ * 9.0));
		a *= smoothstep(petal, petal - 0.16, r);
		c = mix(c * (0.55 + 0.55 * r - 0.25 * uv_.y), vec3(0.95, 0.52, 0.03), smoothstep(0.30, 0.20, r));
	} else c *= 1.0 + 0.45 * uv_.x * (1.0 - uv_.y * 0.5) + 0.30 * smoothstep(0.35, 0.0, abs(uv_.x));
	ALPHA = a;
	ALBEDO = inked(c * a, a);
}
"""
## Petalos que levanta el viento de un golpe.
const PETALS := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
%s
varying vec4 ink;
varying vec2 uv_;
void vertex() {
	vec3 p, v; vec4 s2;
	float go = flown(INSTANCE_CUSTOM, p, v, s2), k = clamp(go / life, 0.0, 1.0);
	p.xy += vec2(sin(go * 3.0 + s2.x * 20.0), cos(go * 2.3 + s2.y * 20.0)) * 7.0 * k;
	vec3 q = to_screen * vec3(p.xy, 1.0) + up * p.z;
	float turn = go * (2.0 + 4.0 * s2.x) + s2.y * 20.0, flip = cos(go * (4.0 + 4.0 * s2.z) + s2.w * 20.0);
	vec2 dot_ = q.xy / q.z + mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * (VERTEX.xy * vec2(1.0, 0.75 * (0.25 + 0.75 * abs(flip)))) * size * (0.7 + 0.6 * s2.z);
	vec4 back = seen(p);
	VERTEX = vec3((dot_.x - 515.0) / 285.0 * aspect * -back.z, -(dot_.y - 300.0) / 300.0 * -back.z, back.z);
	uv_ = UV * 2.0 - 1.0;
	vec3 color = s2.w < 0.5 ? vec3(0.92, 0.90, 0.84) : s2.w < 0.75 ? vec3(0.56, 0.40, 0.92) : vec3(0.98, 0.72, 0.18);
	ink = vec4(color * (flip > 0.0 ? 1.0 : 0.66), step(0.0, go) * smoothstep(0.0, 0.08, k) * (1.0 - smoothstep(0.65, 1.0, k)) * power);
}
void fragment() {
	float wide = sqrt(max(1.0 - uv_.x * uv_.x, 0.0)) * (0.72 + 0.28 * uv_.x), a = smoothstep(wide, wide - 0.22, abs(uv_.y)) * ink.a;
	ALPHA = a;
	ALBEDO = inked(ink.rgb * (0.78 + 0.30 * uv_.x) * a, a);
}
"""


func _init() -> void:
	life = LIFE
	deep = 0.92
	tone = Color(0.75, 0.90, 0.35)
	motes = [{"many": 130, "speed": Vector3(46, 7, 5), "heights": Vector2(-30, 70), "size": 1.0, "swing": 14.0, "one": Color(1.0, 0.97, 0.85), "two": Color(1.0, 0.90, 0.55), "power": 0.8}]
	lives = true
	rug = RUG
	ends = 4.0
	soak = 4
	soak_tone = Color(0.50, 0.66, 0.10)


func codes(alive: Node2D) -> Array: return [alive.whole(BLADES), alive.whole(PETALS)]


func blow(alive: Node2D, _at: Vector2, power: float) -> void:
	alive.edges(PETALS, int(lerpf(90, 160, power)), 2.4, {"out_": Vector2(10, 130), "rise": Vector2(16, 110), "fall": 26.0, "drag": 1.1, "wind": Vector3(20, 0, 0), "spread": 0.6, "size": 3.3, "ground": -200.0})


func thud(alive: Node2D, _at: Vector2, _weight: float) -> void:
	alive.surge = 1.0
	alive.edges(PETALS, 70, 2.0, {"out_": Vector2(10, 70), "rise": Vector2(20, 90), "fall": 34.0, "drag": 1.0, "wind": Vector3(20, 0, 0), "spread": 0.3, "size": 3.1})


## El cesped crece de los bordes al centro, florece y se recoge.
func fill(alive: Node2D, at: Vector3) -> void:
	var half := Vector2(30, 41)
	alive.cast(_sown(300, func(rng: RandomNumberGenerator) -> Vector2: return Vector2(rng.randf(), rng.randf())), BLADES, Vector3(at.x, at.y, 0), 4.0, alive.pictures(terrain).merged({"area": half, "tall": 9.0}))
	alive.cast(_sown(13, func(rng: RandomNumberGenerator) -> Vector2: return Vector2(rng.randf_range(0.12, 0.88), rng.randf_range(0.10, 0.90))), BLADES, Vector3(at.x, at.y, 0), 4.0, {"area": half, "tall": 11.0, "bloom": 1.0, "thick": 2.7})


## Un corro de hierba que se aparta de la carta.
func dress(alive: Node2D, cell: Dictionary, shape: Array) -> void:
	alive.pictured(cell, terrain)
	if cell["sign"] <= 0.0: return
	var half := Vector2(shape[0].x + 6.0, shape[0].y + 6.0)
	var inner := Vector2(37, 26) if cell["lying"] else Vector2(26, 37)
	var off: Vector2 = cell["mid"]
	var around := func(rng: RandomNumberGenerator) -> Vector2:
		var spot := Vector2.ZERO
		for i in 30:
			spot = Vector2(rng.randf_range(-half.x, half.x), rng.randf_range(-half.y, half.y))
			var d := ((spot + off).abs() - inner)
			if maxf(d.x, d.y) > 0.0 and maxf(d.x, d.y) < 9.0: break
		return spot / half * 0.5 + Vector2(0.5, 0.5)
	cell["leaf"] = alive.painted(alive.whole(BLADES), {"from": Vector3(cell["at"].x, cell["at"].y + off.y, 0), "area": half, "tall": 8.0, "power": 0.0}.merged(alive.pictures(terrain)))
	cell["leaf"].render_priority = 1
	alive.relief._put(_sown(210, around), cell["leaf"], cell["node"])


## Hojas repartidas segun `where` (de 0 a 1), las del fondo primero para que las de delante las tapen.
func _sown(many: int, where: Callable) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = many * 31 + 5
	var spots := []
	for i in many: spots.append(where.call(rng))
	spots.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.y < b.y)
	var strip := PlaneMesh.new()
	strip.orientation = PlaneMesh.FACE_Z
	strip.size = Vector2(2, 1)
	strip.subdivide_depth = 4
	var flock := MultiMesh.new()
	flock.transform_format = MultiMesh.TRANSFORM_3D
	flock.use_custom_data = true
	flock.mesh = strip
	flock.instance_count = many
	for i in many:
		flock.set_instance_transform(i, Transform3D.IDENTITY)
		flock.set_instance_custom_data(i, Color(spots[i].x, spots[i].y, rng.randf(), rng.randf()))
	var result := MultiMeshInstance3D.new()
	result.multimesh = flock
	return result
