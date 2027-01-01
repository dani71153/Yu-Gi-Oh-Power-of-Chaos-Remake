extends "res://scenes/duel/lands_kaiba/land.gd"
## Yami: niebla violeta entre las agujas, con luz que late debajo.

const LIFE := STILL + """
const vec3 haze = vec3(0.045, 0.018, 0.095);
vec3 alive(vec3 p, vec3 k) {
	vec3 c = texture(photo, on_photo(p)).rgb;
	vec2 w = vec2(t * 5.0, -t * 2.0);
	vec2 q = level(p);
	float a = n(q * 1.0 + w) * 0.6 + n(q * 2.6 - w * 1.6) * 0.4;
	float b = n(q * 1.7 + w.yx * 1.3 + 30.0);
	float fog = smoothstep(-64.0, -106.0, p.z + (a - 0.5) * 80.0);
	float beat = 0.6 + 0.4 * sin(t * 0.8 + n(p.xy * 0.4) * 9.0);
	return mix(c, vec3(0.13, 0.035, 0.30) * (0.20 + 4.2 * b * b * beat), fog * 0.88);
}
"""


func _init() -> void:
	life = LIFE
	deep = 1.0
	tone = Color(0.45, 0.12, 0.95)
	mist = [Color(0.34, 0.14, 0.62), Vector2(-66, -112)]
	motes = [{"many": 150, "speed": Vector3(4, 1, 9), "heights": Vector2(-70, 70), "size": 1.2, "swing": 12.0, "blink": 0.8, "one": Color(0.50, 0.14, 1.0), "two": Color(0.85, 0.45, 1.0), "power": 0.8, "add": true}]
