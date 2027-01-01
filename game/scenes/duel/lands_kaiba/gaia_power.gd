extends "res://scenes/duel/lands_kaiba/land.gd"
## Gaia Power: la savia dorada late bajo la tierra, de dentro afuera.

const LIFE := """
const vec3 haze = vec3(0.26, 0.26, 0.15);
vec3 sway(vec3 p, vec3 k) { return vec3(sin(t * 1.3 + p.x * 0.04 + p.y * 0.05) * 1.6 * k.b, 0.0, 0.0); }
vec3 alive(vec3 p, vec3 k) {
	vec3 c = texture(photo, on_photo(p)).rgb;
	float far_ = distance(p.xy, vec2(525.0, 300.0)) * 0.011 + n(p.xy * 0.8) * 2.2;
	float beat = pow(0.5 + 0.5 * sin(far_ - t * 1.5), 3.0);
	c *= mix(1.0, 0.55 + 1.5 * beat, k.g);
	c += vec3(1.0, 0.52, 0.07) * k.g * beat * 0.55;
	float cloud = smoothstep(0.46, 0.66, n(p.xy * 0.32 - vec2(t * 3.0, t * 1.5)));
	return c * mix(1.06, 0.72, cloud);
}
"""


func _init() -> void:
	life = LIFE
	deep = 0.95
	tone = Color(1.0, 0.70, 0.20)
	fire = [Color(1.0, 0.66, 0.16), 0.7]
	motes = [{"many": 190, "speed": Vector3(3, 1, 13), "heights": Vector2(-50, 80), "size": 1.2, "swing": 8.0, "blink": 0.5, "one": Color(1.0, 0.72, 0.20), "two": Color(0.75, 1.0, 0.35), "power": 0.9, "add": true}]
