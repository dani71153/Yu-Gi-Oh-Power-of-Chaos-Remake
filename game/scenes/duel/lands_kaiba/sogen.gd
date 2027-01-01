extends "res://scenes/duel/lands_kaiba/land.gd"
## Sogen: olas de viento por la hierba.

const LIFE := """
const vec3 haze = vec3(0.42, 0.48, 0.34);
float gust(vec2 p) { return textureLod(noise, (vec2(p.x * 0.42 + p.y * 0.20, p.y * 1.1) - vec2(t * 34.0, t * 5.0)) / 256.0, 0.0).r; }
vec3 sway(vec3 p, vec3 k) { return vec3(smoothstep(0.35, 0.75, gust(p.xy)) * 7.0 * k.g, 0.0, 0.0); }
vec3 alive(vec3 p, vec3 k) {
	float w = smoothstep(0.40, 0.72, gust(p.xy));
	vec2 shake = vec2(sin(t * 7.0 + p.x * 0.35 + p.y * 0.22), 0.0) * (0.25 + w) * 1.1;
	vec3 c = texture(photo, on_photo(p + vec3(shake * k.g, 0.0))).rgb;
	c = mix(c, c * vec3(1.42, 1.36, 1.10) + vec3(0.05, 0.055, 0.012), w * k.g * 0.85);
	float cloud = smoothstep(0.46, 0.64, n(p.xy * 0.30 - vec2(t * 5.0, t * 1.2) + 60.0));
	return c * mix(vec3(1.0), vec3(0.58, 0.64, 0.74), cloud * 0.8);
}
"""


func _init() -> void:
	life = LIFE
	deep = 0.92
	tone = Color(0.75, 0.90, 0.35)
	motes = [{"many": 130, "speed": Vector3(46, 7, 5), "heights": Vector2(-30, 70), "size": 1.0, "swing": 14.0, "one": Color(1.0, 0.97, 0.85), "two": Color(1.0, 0.90, 0.55), "power": 0.8}]
