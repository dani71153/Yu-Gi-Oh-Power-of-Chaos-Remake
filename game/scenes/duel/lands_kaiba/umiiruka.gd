extends "res://scenes/duel/lands_kaiba/storm.gd"
## Umiiruka: mar de tormenta, con remolino, lluvia y relampagos.

const LIFE := STILL + "const vec3 haze = vec3(0.13, 0.18, 0.21);\nuniform float flash = 0.0;\nvec3 alive(vec3 p, vec3 k) { return texture(photo, on_photo(p)).rgb * (1.0 + flash * 1.6); }\n"


func _init() -> void:
	life = LIFE
	deep = 0.86
	tone = Color(0.12, 0.40, 0.48)
	sea = {"swell": 26.0, "storm": 1.0, "abyss": Color(0.0, 0.07, 0.10), "body": Color(0.02, 0.24, 0.27), "crest": Color(0.08, 0.36, 0.34), "sky_top": Color(0.28, 0.35, 0.40), "sky_low": Color(0.52, 0.60, 0.62), "sun_tone": Color(0.55, 0.65, 0.72)}
	motes = [{"many": 420, "speed": Vector3(90, 30, -620), "heights": Vector2(-40, 210), "size": 0.42, "streak": Vector3(4.5, 1.5, -31), "one": Color(0.66, 0.78, 0.84), "two": Color(0.85, 0.92, 0.95), "power": 0.34},
		{"many": 110, "speed": Vector3(40, 6, 22), "heights": Vector2(-36, 18), "size": 1.0, "swing": 6.0, "one": Color(0.7, 0.85, 0.9), "two": Color(1, 1, 1), "power": 0.5}]
	light = 0.55
