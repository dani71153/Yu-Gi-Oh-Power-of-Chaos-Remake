extends "res://scenes/duel/lands_kaiba/land.gd"
## Umi: el mar. Las olas del paisaje las pone WATER (duel_relief_kaiba.gd) con los datos de `sea`.

const LIFE := STILL + "const vec3 haze = vec3(0.30, 0.50, 0.68);\nvec3 alive(vec3 p, vec3 k) { return texture(photo, on_photo(p)).rgb; }\n"
## El agua de cada casilla.
const RUG := """
uniform sampler2DArray waves : filter_linear_mipmap, repeat_enable;
vec3 wave(vec2 p, float size, float pace, float shift) {
	float f = mod(t * pace * 5.0 + shift, 32.0), i = floor(f);
	return mix(texture(waves, vec3(p / size, i)).rgb, texture(waves, vec3(p / size, mod(i + 1.0, 32.0))).rgb, f - i) * 2.0 - 1.0;
}
float rug_high(vec2 p) {
	float h = 0.0;
	if (gap >= 0.0) {
		float r = length((p - mid) * vec2(1.0, 0.74)), out_ = (gap - 0.36) * 56.0;
		h += 20.0 * exp(-r * r / 70.0) * bell(gap, 0.2, 0.36, 0.62);
		h += (5.5 * exp(-pow((r - out_) / 4.5, 2.0)) + 3.0 * exp(-pow((r - out_ + 15.0) / 4.5, 2.0))) * smoothstep(0.36, 0.46, gap) * exp(-max(gap - 0.36, 0.0) * 2.0);
		h += 6.0 * exp(-pow((-cell(p) - 46.0 * smoothstep(0.0, 0.28, gap)) / 5.0, 2.0)) * (1.0 - smoothstep(0.22, 0.32, gap));
		h *= smoothstep(-1.0, -9.0, cell(p));
	}
	float d = max(box(p, half_, 2.0), 0.0);
	return h + abs(shown) * 1.1 * sin(d * 0.50 - t * 3.0) * exp(-d * 0.10);
}
vec4 rug(vec2 p) {
	vec2 w = at + p, e = vec2(0.8, 0.0);
	float h = rug_high(p);
	vec3 fine = wave(w, 64.0, 1.7, 3.0), tiny = wave(w * vec2(0.9, 1.1) + 11.0, 27.0, 2.4, 14.0);
	vec2 slope = vec2(rug_high(p + e.xy) - rug_high(p - e.xy), rug_high(p + e.yx) - rug_high(p - e.yx)) / 1.6 + fine.gb * 0.38 + tiny.gb * 0.24;
	vec3 normal = normalize(vec3(-slope, 1.0));
	vec3 look = normalize(eye.z > 0.0 ? eye - vec3(w, 0.0) : vec3(0.0, 0.72, 1.0));
	vec3 back = reflect(-look, normal);
	float fresnel = 0.02 + 0.98 * pow(1.0 - max(dot(normal, look), 0.0), 5.0);
	float tall = 0.42 + fine.r * 0.22 + tiny.r * 0.10 + h * 0.035;
	vec3 water = mix(vec3(0.0, 0.07, 0.14), vec3(0.01, 0.33, 0.42), smoothstep(0.20, 0.85, tall + slope.y * 0.35));
	water = mix(water, mix(vec3(0.78, 0.88, 0.95), vec3(0.30, 0.52, 0.80), smoothstep(0.15, 0.95, back.z)) * (0.6 + 0.8 * smoothstep(0.35, 0.75, n(back.xy * 190.0 + t * 2.0))), clamp(fresnel * 2.4 + 0.10, 0.0, 1.0));
	float glint = max(dot(back, SUN), 0.0);
	water += vec3(1.0, 0.93, 0.80) * (pow(glint, 260.0) * 4.0 + pow(glint, 30.0) * 0.16);
	float grain = n(w * 11.0 + fine.gb * 9.0) * 0.5 + n(w * 24.0 + tiny.gb * 7.0 - t * 2.0) * 0.5;
	float lace = smoothstep(0.55, 0.12, abs(n(w * 4.4 + fine.gb * 12.0 + vec2(t * 1.4, 0.0)) - 0.5) * 8.0) * smoothstep(0.30, 0.62, grain);
	vec3 foam = mix(vec3(0.50, 0.70, 0.77), vec3(0.88, 0.95, 0.97), smoothstep(0.38, 0.62, grain + tiny.r * 0.15));
	vec4 c = vec4(0.0);
	if (shown != 0.0) {
		float on = abs(shown), d = box(p, half_, 2.0);
		float ragged = d + (n(w * 3.6 + t * 3.0) - 0.5) * 11.0 + fine.r * 2.0;
		c = over(c, water, smoothstep(15.0, 7.0, ragged) * 0.90 * on);
		// La sombra de la carta que flota.
		c = over(c, vec3(0.0, 0.012, 0.025), smoothstep(7.0, -5.0, box(p - vec2(lifted * 0.8, lifted * 1.2), half_, 3.0)) * clamp(lifted / 3.0, 0.0, 1.0) * 0.62);
		float loose = d + (n(w * 5.0 - t * 2.0) - 0.5) * 9.0 + tiny.r * 2.0;
		float near_ = max(smoothstep(4.2, 1.2, loose), 0.85 * smoothstep(9.5, 3.0, loose) * smoothstep(0.44, 0.60, grain));
		c = over(c, foam, near_ * (0.62 + 0.38 * smoothstep(0.35, 0.55, grain)) * on * (shown > 0.0 ? 0.95 : 0.30));
		// Aros de espuma que se sueltan y se deshacen.
		for (int i = 0; i < 2; i++) {
			float far_ = fract(t * 0.21 + float(i) * 0.5);
			c = over(c, foam, smoothstep(2.4, 0.3, abs(ragged - 3.0 - far_ * 15.0)) * smoothstep(0.40, 0.66, grain) * (1.0 - far_) * smoothstep(0.0, 0.2, far_) * 0.8 * max(shown, 0.0));
		}
	}
	if (gap >= 0.0) {
		float deep_ = -cell(p), into = 46.0 * smoothstep(0.0, 0.28, gap);
		float in_ = smoothstep(-0.9, 0.5, deep_), calm = 1.0 - smoothstep(1.5, 2.4, gap + (grain - 0.5) * 0.6);
		c = over(c, water, in_ * smoothstep(into + 2.0, into - 3.0, deep_ + (grain - 0.5) * 6.0) * calm);
		float white = 1.1 * exp(-pow((deep_ - into + 3.0) / 5.5, 2.0)) * (1.0 - smoothstep(0.24, 0.42, gap));
		white = max(white, smoothstep(2.0, 8.0, h) * 0.95);
		// El mar cerrado queda revuelto un momento.
		white = max(white, (0.22 + 0.42 * lace + 0.5 * smoothstep(9.0, 0.0, deep_)) * smoothstep(0.24, 0.5, gap) * (1.0 - smoothstep(0.7, 2.0, gap)));
		c = over(c, foam, smoothstep(0.08, 0.42, white - (1.0 - smoothstep(0.28, 0.72, grain)) * 0.62) * in_ * calm);
	}
	return c;
}
"""
## La corona que levanta el agua al cerrarse: UV.x da la vuelta y UV.y sube.
const CROWN := """
shader_type spatial;
render_mode unshaded, blend_premul_alpha, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
%s
uniform vec3 from;
uniform float age = 0.0;
uniform float size = 1.0;
varying float high_;
varying float side;
void vertex() {
	float a = UV.x * TAU, v = 1.0 - UV.y;
	float tooth = 0.62 + 0.55 * pow(0.5 + 0.5 * sin(a * 13.0 + sin(a * 4.0) * 1.7), 2.0) * (0.5 + textureLod(noise, vec2(UV.x, 0.3), 0.0).r);
	float go = clamp(age / 0.62, 0.0, 1.0);
	float r = (4.0 + 25.0 * (1.0 - pow(1.0 - go, 2.2)) + v * v * 9.0 * go) * size;
	float h = 34.0 * sin(PI * pow(go, 0.72)) * tooth * size;
	VERTEX = seen(from + vec3(cos(a) * r, sin(a) * r, v * h)).xyz;
	high_ = v;
	side = dot(vec2(cos(a), sin(a)), vec2(-0.72, -0.69));
}
void fragment() {
	float go = clamp(age / 0.62, 0.0, 1.0);
	vec2 w = vec2(UV.x * 620.0, UV.y * 46.0 + t * 30.0);
	float grain = n(w) * 0.6 + n(w * 2.7) * 0.4;
	float a = smoothstep(0.30 + 0.45 * go, 0.62 + 0.25 * go, grain + (1.0 - high_) * 0.55) * (1.0 - smoothstep(0.72, 1.0, go)) * smoothstep(0.0, 0.08, go);
	vec3 c = mix(vec3(0.04, 0.32, 0.42), vec3(0.66, 0.84, 0.92), clamp(high_ * 0.9 + (grain - 0.5) * 1.6 + side * 0.25, 0.0, 1.0));
	ALBEDO = inked(c * a * 0.92, a * 0.92);
	ALPHA = a * 0.92;
}
"""
const WET := {"one": Color(0.35, 0.68, 0.78), "two": Color(0.92, 0.97, 1.0)}


func _init() -> void:
	life = LIFE
	deep = 0.86
	tone = Color(0.10, 0.45, 0.75)
	sea = {"swell": 15.0, "storm": 0.0, "abyss": Color(0.0, 0.085, 0.17), "body": Color(0.01, 0.36, 0.46), "crest": Color(0.10, 0.56, 0.58), "sky_top": Color(0.30, 0.52, 0.80), "sky_low": Color(0.78, 0.88, 0.95), "sun_tone": Color(1.0, 0.93, 0.80)}
	motes = [{"many": 120, "speed": Vector3(14, 2, 16), "heights": Vector2(-34, 6), "size": 0.9, "swing": 5.0, "one": Color(0.8, 0.95, 1.0), "two": Color(1, 1, 1), "power": 0.55}]
	lives = true
	rug = RUG
	ends = 2.3
	soak = 1
	floats = Vector2(2.6, 1.5)


func codes(alive: Node2D) -> Array: return [alive.whole(CROWN)]


func thud(alive: Node2D, _at: Vector2, weight: float) -> void:
	alive.rock = weight
	alive.edges(alive.DROPS, 90, 1.1, WET.merged({"out_": Vector2(6, 46), "rise": Vector2(60, 190), "fall": 300.0, "spread": 0.3, "size": 1.9}))


func fill(alive: Node2D, at: Vector3) -> void:
	alive.burst(alive.DROPS, 64, at, 1.0, WET.merged({"out_": Vector2(8, 62), "rise": Vector2(70, 175), "fall": 300.0, "spread": 0.14, "size": 1.5, "ground": 0.0, "late": 0.24}))
	alive.burst(CROWN, 0, at, 0.64, {"late": 0.24, "size": 0.9})


func dress(alive: Node2D, cell: Dictionary, _shape: Array) -> void:
	cell["paint"].set_shader_parameter("waves", alive.Relief._common("waves"))
