extends "res://scenes/duel/lands_kaiba/land.gd"
## Rising Air Current: el mar de nubes corre entre las columnas.

const LIFE := STILL + """
const vec3 haze = vec3(0.60, 0.72, 0.88);
vec3 alive(vec3 p, vec3 k) {
	vec2 o = p.xy - vec2(525.0, 300.0);
	vec2 q = level(p);
	vec2 m = cloud(q, vec2(t * 10.0, t * 3.0));
	float high_ = n(q * 0.45 - vec2(t * 5.0, t * 1.5));
	vec3 c = texture(photo, on_photo(p)).rgb;
	float fog = smoothstep(-44.0, -66.0, p.z - (m.y - 0.55) * 64.0);
	vec3 white = mix(vec3(0.25, 0.36, 0.55), vec3(0.95, 0.96, 0.97), clamp(m.x * (0.78 + 0.44 * high_), 0.0, 1.0));
	// La luz calida de la foto, para que la sombra de la mesa caiga tambien en las nubes.
	float lit = smoothstep(0.10, 0.75, c.r + c.g * 0.3);
	return mix(c, white * mix(0.82, 1.04, lit * smoothstep(-40.0, -80.0, p.z)), fog);
}
"""


func _init() -> void:
	life = LIFE
	deep = 0.84
	tone = Color(0.55, 0.85, 1.0)
	sky = true
	mist = [Color(0.86, 0.92, 0.98), Vector2(-26, -76)]
	motes = [{"many": 60, "speed": Vector3.ZERO, "heights": Vector2(-60, 110), "size": 1.0, "streak": Vector3(62, 0, 0), "whirl": 0.55, "one": Color(0.85, 0.95, 1.0), "two": Color(1, 1, 1), "power": 0.30},
		{"many": 70, "speed": Vector3.ZERO, "heights": Vector2(-50, 110), "size": 1.5, "whirl": 0.5, "one": Color(0.45, 0.66, 0.25), "two": Color(0.80, 0.86, 0.45), "power": 0.95}]
