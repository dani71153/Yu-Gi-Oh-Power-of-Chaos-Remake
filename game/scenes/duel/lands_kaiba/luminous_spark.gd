extends "res://scenes/duel/lands_kaiba/land.gd"
## Luminous Spark: un haz recorre el alabastro y enciende las vetas de oro.

const LIFE := STILL + """
const vec3 haze = vec3(0.72, 0.60, 0.40);
vec3 alive(vec3 p, vec3 k) {
	vec3 c = texture(photo, on_photo(p)).rgb;
	float ray = pow(0.5 + 0.5 * sin(p.x * 0.011 + p.y * 0.006 - t * 0.75 + n(p.xy * 0.5) * 1.6), 7.0);
	float wave = pow(0.5 + 0.5 * sin(distance(p.xy, vec2(525.0, 300.0)) * 0.020 - t * 1.6), 5.0);
	c *= 0.90 + 0.42 * ray;
	return c + vec3(1.0, 0.56, 0.12) * k.g * (0.12 + 0.95 * wave + 0.5 * ray);
}
"""


func _init() -> void:
	life = LIFE
	deep = 0.90
	tone = Color(1.0, 0.80, 0.35)
	fire = [Color(1.0, 0.74, 0.30), 0.45]
	motes = [{"many": 230, "speed": Vector3(3, 1, 8), "heights": Vector2(-30, 90), "size": 1.3, "swing": 6.0, "blink": 1.0, "one": Color(1.0, 0.86, 0.50), "two": Color(1, 1, 0.95), "power": 1.0, "add": true},
		{"many": 26, "speed": Vector3(5, 0, 0.6), "heights": Vector2(-60, -20), "size": 9.0, "streak": Vector3(46, -10, 190), "blink": 0.6, "one": Color(1.0, 0.80, 0.42), "two": Color(1.0, 0.92, 0.70), "power": 0.16, "add": true}]
