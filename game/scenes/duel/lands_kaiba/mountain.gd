extends "res://scenes/duel/lands_kaiba/land.gd"
## Mountain: el mar de niebla entra por los valles.

const LIFE := STILL + """
const vec3 haze = vec3(0.50, 0.60, 0.76);
vec3 alive(vec3 p, vec3 k) {
	vec3 c = texture(photo, on_photo(p)).rgb;
	vec2 m = cloud(level(p), vec2(t * 8.0, t * 2.2));
	float fog = smoothstep(-64.0, -84.0, p.z - (m.y - 0.55) * 74.0) * 0.96;
	return mix(c, mix(vec3(0.22, 0.28, 0.39), vec3(0.84, 0.87, 0.91), m.x), fog);
}
"""


func _init() -> void:
	life = LIFE
	deep = 0.72
	tone = Color(0.55, 0.75, 1.0)
	sky = true
	mist = [Color(0.72, 0.82, 0.95), Vector2(-56, -104)]
	motes = [{"many": 210, "speed": Vector3(38, 8, -11), "heights": Vector2(-60, 110), "size": 0.9, "swing": 9.0, "one": Color(0.9, 0.95, 1.0), "two": Color(1, 1, 1), "power": 0.75}]
