extends "res://scenes/duel/lands_kaiba/land.gd"
## Wasteland: el viento arrastra cortinas de arena a ras de suelo.

const LIFE := STILL + """
const vec3 haze = vec3(0.52, 0.34, 0.19);
vec3 alive(vec3 p, vec3 k) {
	vec3 c = texture(photo, on_photo(p)).rgb;
	vec2 w = vec2(p.x * 0.55 + p.y * 0.10, p.y * 2.6 - p.x * 0.35);
	float veil = n(w * 1.2 - vec2(t * 62.0, t * 4.0)) * 0.6 + n(w * 2.9 - vec2(t * 105.0, 0.0)) * 0.4;
	float gust = smoothstep(0.34, 0.66, n(p.xy * 0.42 - vec2(t * 26.0, t * 3.0)));
	float low = smoothstep(40.0, -60.0, p.z);
	return mix(c, vec3(0.74, 0.50, 0.28), smoothstep(0.46, 0.78, veil) * (0.18 + 0.62 * gust) * low);
}
"""


func _init() -> void:
	life = LIFE
	deep = 0.90
	tone = Color(1.0, 0.65, 0.30)
	motes = [{"many": 260, "speed": Vector3(170, 14, 5), "heights": Vector2(-58, 30), "size": 0.6, "streak": Vector3(11, 1, 0.4), "swing": 5.0, "one": Color(0.90, 0.66, 0.40), "two": Color(1.0, 0.84, 0.60), "power": 0.5}]
