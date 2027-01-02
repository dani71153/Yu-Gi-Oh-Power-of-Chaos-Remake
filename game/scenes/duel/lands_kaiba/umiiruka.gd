extends "res://scenes/duel/lands_kaiba/storm.gd"
## Umiiruka: mar de tormenta, con remolino, lluvia y relampagos. El agua gira bajo las cartas.

const LIFE := STILL + "const vec3 haze = vec3(0.13, 0.18, 0.21);\nuniform float flash = 0.0;\nvec3 alive(vec3 p, vec3 k) { return texture(photo, on_photo(p)).rgb * (1.0 + flash * 1.6); }\n"
## El agua de cada casilla: una corriente que gira, con la lluvia picandola.
const RUG := """
uniform sampler2DArray waves : filter_linear_mipmap, repeat_enable;
vec3 wave(vec2 p, float size, float pace, float shift) {
	float f = mod(t * pace * 5.0 + shift, 32.0), i = floor(f);
	return mix(texture(waves, vec3(p / size, i)).rgb, texture(waves, vec3(p / size, mod(i + 1.0, 32.0))).rgb, f - i) * 2.0 - 1.0;
}
// La misma ola, arrastrada por el giro.
vec3 drawn(vec2 o, float turn, float size, float pace, float shift) {
	float s = fract(t * 0.4), s2 = fract(t * 0.4 + 0.5);
	return mix(wave(wound(o, turn, s) + at, size, pace, shift), wave(wound(o, turn, s2) + at + 37.0, size, pace, shift + 9.0), abs(s * 2.0 - 1.0));
}
float open_() { return smoothstep(0.10, 0.55, gap) * (1.0 - smoothstep(1.25, 1.85, gap)); }
float rug_high(vec2 p) {
	float h = 0.0;
	if (gap >= 0.0) {
		vec2 o = (p - mid) * vec2(1.0, 0.80);
		float r = length(o);
		h -= 30.0 * open_() / (1.0 + pow(r / 9.0, 2.0));
		h += 2.6 * open_() * sin(atan(o.y, o.x) * 3.0 + log(max(r, 3.0)) * 5.0 + t * 9.0) * smoothstep(5.0, 14.0, r);
		// Al cerrarse queda un solo golpe de agua.
		h += 13.0 * exp(-r * r / 60.0) * bell(gap, 1.55, 1.78, 2.1) + 3.6 * exp(-pow((r - (gap - 1.78) * 52.0) / 4.5, 2.0)) * smoothstep(1.78, 1.86, gap) * exp(-max(gap - 1.78, 0.0) * 2.2);
		h *= smoothstep(-0.5, -10.0, cell(p));
	}
	float d = max(box(p, half_, 2.0), 0.0);
	return h + abs(shown) * 1.0 * sin(atan(p.y, p.x) * 4.0 + d * 0.42 + t * 3.4) * exp(-d * 0.10);
}
// Aros de la lluvia: uno por cuadro, cada vez en otro sitio. Devuelve pendiente y brillo.
vec3 rain(vec2 w) {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 2; i++) {
		vec2 g = w / 11.0 + float(i) * vec2(0.47, 0.71), id = floor(g);
		vec2 s = fract(sin(vec2(dot(id, vec2(127.1, 311.7)), dot(id, vec2(269.5, 183.3))) + float(i) * 7.0) * 43758.5453);
		float beat = t * (1.3 + 0.5 * s.x) + s.y * 9.0, go = fract(beat);
		vec2 o = fract(g) - 0.5 - (fract(s * 17.0 + floor(beat) * vec2(0.37, 0.71)) - 0.5) * 0.45;
		float r = length(o), ring_ = (r - go * 0.34) / 0.030, here = exp(-ring_ * ring_) * (1.0 - go) * (1.0 - go);
		sum += vec3(o / max(r, 0.01) * here * 0.9, here + 1.4 * smoothstep(0.05, 0.0, r) * smoothstep(0.16, 0.0, go));
	}
	return sum;
}
vec4 rug(vec2 p) {
	vec2 w = at + p, e = vec2(0.8, 0.0), o = gap >= 0.0 ? (p - mid) * vec2(1.0, 0.80) : p * vec2(1.0, 0.72);
	float h = rug_high(p), r = length(o), turn = gap >= 0.0 ? 2.0 + 5.0 * open_() : 2.6;
	vec3 fine = drawn(o, turn, 58.0, 1.7, 3.0), tiny = drawn(o, turn, 25.0, 2.4, 14.0), drops = rain(w);
	vec2 slope = vec2(rug_high(p + e.xy) - rug_high(p - e.xy), rug_high(p + e.yx) - rug_high(p - e.yx)) / 1.6 + fine.gb * 0.46 + tiny.gb * 0.28 + drops.xy * 0.8;
	vec3 normal = normalize(vec3(-slope, 1.0));
	vec3 look = normalize(eye.z > 0.0 ? eye - vec3(w, 0.0) : vec3(0.0, 0.72, 1.0));
	vec3 back = reflect(-look, normal);
	float fresnel = 0.02 + 0.98 * pow(1.0 - max(dot(normal, look), 0.0), 5.0);
	float tall = 0.42 + fine.r * 0.24 + tiny.r * 0.12 + h * 0.03;
	vec3 water = mix(vec3(0.0, 0.050, 0.075), vec3(0.018, 0.235, 0.265), smoothstep(0.20, 0.85, tall + slope.y * 0.35));
	water = mix(water, mix(vec3(0.50, 0.60, 0.63), vec3(0.24, 0.33, 0.39), smoothstep(0.15, 0.95, back.z)) * (0.55 + 0.8 * smoothstep(0.35, 0.75, n(back.xy * 190.0 + t * 2.0))), clamp(fresnel * 2.6 + 0.10, 0.0, 1.0));
	float glint = max(dot(back, SUN), 0.0);
	water += vec3(0.55, 0.68, 0.76) * (pow(glint, 160.0) * 1.8 + pow(glint, 24.0) * 0.16 + drops.z * 0.30);
	// La espuma va en hilos que siguen el giro.
	float grain = swirl(o, turn, 9.0) * 0.55 + swirl(o * 1.02, turn, 21.0) * 0.45;
	float arm = sin(atan(o.y, o.x) * 3.0 + log(max(r, 4.0)) * (gap >= 0.0 ? 5.0 : 7.0) + t * (gap >= 0.0 ? 9.0 : 4.2)) * 0.5 + 0.5;
	float lace = smoothstep(0.45, 1.0, arm + (grain - 0.5) * 1.3) * smoothstep(0.34, 0.56, grain);
	vec3 foam = mix(vec3(0.30, 0.42, 0.45), vec3(0.72, 0.82, 0.84), smoothstep(0.38, 0.62, grain + tiny.r * 0.15));
	vec4 c = vec4(0.0);
	if (shown != 0.0) {
		float on = abs(shown), d = box(p, half_, 2.0);
		float ragged = d + (swirl(o, turn, 4.0) - 0.5) * 13.0 + fine.r * 2.0;
		c = over(c, water, smoothstep(15.0, 7.0, ragged) * 0.92 * on);
		c = over(c, foam, lace * smoothstep(14.0, 6.0, ragged) * (shown > 0.0 ? 0.80 : 0.35) * on);
		float loose = d + (grain - 0.5) * 9.0;
		c = over(c, foam, smoothstep(4.0, 0.6, loose) * (0.45 + 0.40 * smoothstep(0.35, 0.6, grain)) * on * max(shown, 0.25));
	}
	if (gap >= 0.0) {
		float deep_ = -cell(p), into = 46.0 * smoothstep(0.0, 0.34, gap);
		float in_ = smoothstep(-0.9, 0.5, deep_), calm = 1.0 - smoothstep(2.1, 3.0, gap + (grain - 0.5) * 0.6);
		c = over(c, water, in_ * smoothstep(into + 2.0, into - 3.0, deep_ + (grain - 0.5) * 6.0) * calm);
		// El ojo del remolino.
		c = over(c, vec3(0.0, 0.010, 0.016), smoothstep(13.0, 1.0, r + (grain - 0.5) * 4.0) * open_() * in_ * 0.92);
		float white = lace * (0.35 + 0.75 * open_()) * smoothstep(4.0, 9.0, r) * smoothstep(0.1, 0.4, gap);
		white = max(white, 1.0 * exp(-pow((deep_ - into + 3.0) / 5.5, 2.0)) * (1.0 - smoothstep(0.28, 0.46, gap)));
		white = max(white, max(smoothstep(3.0, 9.0, h), 0.45 * smoothstep(1.6, 1.9, gap) * (1.0 - smoothstep(2.0, 2.7, gap)) * smoothstep(0.35, 0.6, grain)));
		c = over(c, foam, smoothstep(0.08, 0.50, white - (1.0 - smoothstep(0.28, 0.72, grain)) * 0.55) * in_ * calm * 0.95);
	}
	return c;
}
"""
const WET := {"one": Color(0.26, 0.44, 0.48), "two": Color(0.72, 0.82, 0.85)}

var _turned := 0.0                 # lo que lleva girado de mas el remolino grande


func _init() -> void:
	life = LIFE
	deep = 0.86
	tone = Color(0.12, 0.40, 0.48)
	sea = {"swell": 26.0, "storm": 1.0, "abyss": Color(0.0, 0.07, 0.10), "body": Color(0.02, 0.24, 0.27), "crest": Color(0.08, 0.36, 0.34), "sky_top": Color(0.28, 0.35, 0.40), "sky_low": Color(0.52, 0.60, 0.62), "sun_tone": Color(0.55, 0.65, 0.72)}
	motes = [{"many": 420, "speed": Vector3(90, 30, -620), "heights": Vector2(-40, 210), "size": 0.42, "streak": Vector3(4.5, 1.5, -31), "one": Color(0.66, 0.78, 0.84), "two": Color(0.85, 0.92, 0.95), "power": 0.34},
		{"many": 110, "speed": Vector3(40, 6, 22), "heights": Vector2(-36, 18), "size": 1.0, "swing": 6.0, "one": Color(0.7, 0.85, 0.9), "two": Color(1, 1, 1), "power": 0.5}]
	light = 0.55
	halo = Color(0.22, 0.55, 0.95)
	lives = true
	rug = RUG
	ends = 3.0
	soak = 1
	soak_tone = Color(0.82, 0.88, 0.78)


## Un monstruo pesado acelera el remolino grande; luego vuelve a su paso.
func stir(relief: Node2D, paints: Array, delta: float) -> void:
	super(relief, paints, delta)
	if relief.surge <= 0.0: return
	_turned += delta * 0.9 * relief.surge
	for paint: ShaderMaterial in paints: paint.set_shader_parameter("turned", _turned)


## Cae un rayo en el mar, detras de la mesa.
func blow(_alive: Node2D, at: Vector2, power: float) -> void:
	var x := clampf(at.x + _rng.randf_range(-120, 120), 300, 760)
	strike(Vector3(x + _rng.randf_range(-90, 90), -120, 260), Vector3(x, 8, -30), 0.0, lerpf(4.0, 5.6, power), true, 1.0)


func thud(alive: Node2D, _at: Vector2, _weight: float) -> void:
	alive.surge = 1.0
	alive.edges(alive.DROPS, 70, 1.1, WET.merged({"out_": Vector2(6, 46), "rise": Vector2(60, 170), "fall": 300.0, "spread": 0.3, "size": 1.8}))


func fill(alive: Node2D, at: Vector3) -> void:
	alive.burst(alive.DROPS, 34, at, 0.9, WET.merged({"out_": Vector2(6, 50), "rise": Vector2(50, 130), "fall": 300.0, "spread": 0.1, "size": 1.3, "ground": 0.0, "late": 1.72}))


func dress(alive: Node2D, cell: Dictionary, _shape: Array) -> void:
	cell["paint"].set_shader_parameter("waves", alive.Relief._common("waves"))
