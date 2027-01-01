extends "res://scenes/duel/lands_kaiba/storm.gd"
## Mystic Plasma Zone: corriente por las grietas y rayos entre ellas.

const LIFE := STILL + """
const vec3 haze = vec3(0.030, 0.024, 0.085);
uniform float flash = 0.0;
uniform vec2 flash_at;
vec3 alive(vec3 p, vec3 k) {
	vec2 w = vec2(n(p.xy * 2.6 + vec2(t * 16.0, 0.0)), n(p.xy * 2.6 + vec2(60.0, t * 16.0))) - 0.5;
	vec3 c = texture(photo, on_photo(p + vec3(w * 9.0 * k.g, 0.0))).rgb;
	float run = n(p.xy * 2.4 + vec2(t * 24.0, t * 11.0));
	c *= mix(1.0, 0.35 + 1.35 * run, k.g);
	c += vec3(0.20, 0.10, 0.95) * k.g * pow(run, 3.0) * 1.3;
	float spot = exp(-pow(distance(p.xy, flash_at) / 190.0, 2.0));
	return c * (1.0 + flash * (0.25 + 2.6 * spot)) + vec3(0.06, 0.07, 0.22) * flash * spot;
}
"""


func _init() -> void:
	life = LIFE
	deep = 1.0
	tone = Color(0.35, 0.28, 1.0)
	fire = [Color(0.50, 0.38, 1.0), 1.0]
	motes = [{"many": 190, "speed": Vector3(5, 2, 34), "heights": Vector2(-50, 90), "size": 0.9, "streak": Vector3(0, 0, 4), "swing": 6.0, "blink": 0.7, "one": Color(0.35, 0.45, 1.0), "two": Color(0.75, 0.55, 1.0), "power": 1.0, "add": true}]
	arcs = true
