extends "res://scenes/duel/lands_kaiba/storm.gd"
## Mystic Plasma Zone: corriente por las grietas y rayos entre ellas. Las casillas hacen de polo.

const LIFE := """
const vec3 haze = vec3(0.030, 0.024, 0.085);
uniform float flash = 0.0;
uniform vec2 flash_at;
vec3 sway(vec3 p, vec3 k) { return vec3(0.0, 0.0, (push.z * 12.0 + surge * 12.0) * k.g); }
vec3 alive(vec3 p, vec3 k) {
	vec2 w = vec2(n(p.xy * 2.6 + vec2(t * 16.0, 0.0)), n(p.xy * 2.6 + vec2(60.0, t * 16.0))) - 0.5;
	vec3 c = texture(photo, on_photo(p + vec3(w * 9.0 * k.g, 0.0))).rgb;
	float run = n(p.xy * 2.4 + vec2(t * 24.0, t * 11.0));
	c *= mix(1.0, 0.35 + 1.35 * run, k.g);
	c += vec3(0.20, 0.10, 0.95) * k.g * pow(run, 3.0) * 1.3;
	float spot = exp(-pow(distance(p.xy, flash_at) / 190.0, 2.0)), lit = push.z * 1.3 + surge;
	c += (vec3(0.30, 0.20, 1.0) + 0.6 * smoothstep(0.45, 0.75, run)) * lit * k.g * (0.35 + run);
	return c * (1.0 + flash * (0.25 + 2.6 * spot)) + vec3(0.06, 0.07, 0.22) * flash * spot;
}
"""
## Filamentos en el canto de la casilla; en la vacia, la descarga que la termina.
const RUG := """
// Un hilo de corriente a `d` de su camino: nucleo blanco y halo violeta.
vec3 thread(float d, float wide) { d = abs(d); return vec3(0.86, 0.86, 1.0) * smoothstep(wide, wide * 0.25, d) + vec3(0.24, 0.17, 1.0) * (0.85 * exp(-d / (wide * 1.6)) + 0.16 * exp(-d / (wide * 7.0))); }
// Quebrada: el ruido salta cada `beat` veces por segundo, en vez de correr.
float crook(vec2 w, float fine, float beat) { float i = floor(t * beat); return n(w * fine + i * vec2(37.0, 61.0)) - 0.5; }
float rug_high(vec2 p) { return 0.0; }
vec4 rug(vec2 p) {
	vec2 w = at + p, o = p - mid;
	vec4 c = vec4(0.0);
	float b = cell(p), turn = atan(o.y * 0.8, o.x);
	if (shown != 0.0) {
		float on = abs(shown) * (shown > 0.0 ? 1.0 : 0.35);
		for (int i = 0; i < 2; i++) {
			float k = float(i);
			float way = (crook(w + k * 50.0, 5.0, 9.0 + 4.0 * k) * 9.0 + crook(w + k * 90.0, 15.0, 13.0) * 4.0) * (1.0 + k * 0.5);
			// Cada hilo solo prende a tramos, y el tramo da la vuelta a la casilla.
			float part = smoothstep(0.35, 0.60, n(vec2(turn * 40.74 - t * (34.0 - 60.0 * k), 40.0 * k + t * 9.0)));
			c.rgb += thread(b - 1.5 - k + way, 0.62 - 0.16 * k) * part * on * (0.95 - 0.25 * k);
		}
		// El canto entero queda cargado, y el cristal con su reflejo.
		c.rgb += vec3(0.24, 0.17, 1.0) * (0.30 * exp(-abs(b - 1.5) * 0.9) + (b < 0.0 ? 0.16 * exp(b * 0.14) : 0.13 * exp(-b * 0.24))) * (0.85 + 0.15 * sin(t * 17.0 + w.y * 0.2)) * on;
	}
	if (gap >= 0.0) {
		float in_ = smoothstep(0.9, -0.5, b), r = length(o * vec2(1.0, 0.78)), bolt = smoothstep(0.04, 0.10, gap) * (1.0 - smoothstep(0.75, 1.15, gap));
		float beat = floor(t * 15.0);
		for (int i = 0; i < 5; i++) {
			float a = TAU * (float(i) + 0.35 * sin(beat * 1.7 + float(i) * 4.0)) / 5.0;
			vec2 way = vec2(cos(a), sin(a) * 1.28), side = normalize(vec2(-way.y, way.x));
			float off = dot(o, side) + (n(vec2(r * 2.6 + float(i) * 40.0, beat * 23.0)) - 0.5) * 24.0 * smoothstep(0.0, 9.0, r) + (n(vec2(r * 9.0, beat * 31.0 + float(i) * 20.0)) - 0.5) * 7.0;
			float alive_ = step(0.38, fract(sin(beat * 12.9 + float(i) * 78.2) * 437.5));
			c.rgb += thread(off, 0.9 * (1.0 - 0.55 * clamp(r / 40.0, 0.0, 1.0))) * smoothstep(-2.0, 5.0, dot(o, way)) * alive_ * bolt * in_ * (1.0 - smoothstep(0.0, 1.0, r / 56.0));
		}
		float flash_ = exp(-max(gap - 0.06, 0.0) * 5.5) * smoothstep(0.0, 0.06, gap);
		c.rgb += (vec3(0.30, 0.24, 1.0) * (1.3 * exp(-r * 0.045) + 0.3) + 0.7 * exp(-r * r / 60.0)) * (flash_ + bolt * 0.35 * (0.7 + 0.3 * sin(t * 61.0))) * in_;
		// Chispas que se quedan corriendo por el canto.
		float last = 1.0 - smoothstep(1.2, 2.6, gap);
		float part = smoothstep(0.52, 0.66, n(vec2(turn * 40.74 - t * 46.0, t * 14.0)));
		c.rgb += thread(b + 1.2 + crook(w, 9.0, 17.0) * 9.0, 0.55) * part * last * smoothstep(0.1, 0.3, gap);
		c.rgb += vec3(0.24, 0.17, 1.0) * 0.26 * exp(-abs(b) * 0.35) * last * smoothstep(0.0, 0.2, gap);
	}
	return c;
}
"""
const SPARKS := {"one": Color(0.20, 0.14, 1.0), "two": Color(0.45, 0.34, 1.0), "hot": Color(0.80, 0.82, 1.0), "glow": 1.0}

var _next := 1.2                   # para el siguiente arco de una casilla al plasma
var _arc := {}


func _init() -> void:
	life = LIFE
	deep = 1.0
	tone = Color(0.35, 0.28, 1.0)
	fire = [Color(0.50, 0.38, 1.0), 1.0]
	motes = [{"many": 190, "speed": Vector3(5, 2, 34), "heights": Vector2(-50, 90), "size": 0.9, "streak": Vector3(0, 0, 4), "swing": 6.0, "blink": 0.7, "one": Color(0.35, 0.45, 1.0), "two": Color(0.75, 0.55, 1.0), "power": 1.0, "add": true}]
	arcs = true
	lives = true
	rug = RUG
	ends = 2.7
	soak = 5
	soak_tone = Color(0.30, 0.22, 1.0)


func codes(alive: Node2D) -> Array: return [BOLTS % alive.Relief.COMMON]


## De vez en cuando salta un arco de una casilla favorecida al plasma que tiene mas cerca, fuera de la mesa.
func live(alive: Node2D, delta: float) -> void:
	_next -= delta * (0.35 if alive.visual.busy() else 1.0)
	if _next <= 0.0:
		_next = _rng.randf_range(0.9, 2.3)
		var ready: Array = alive._cells.filter(func(cell: Dictionary) -> bool: return cell["shown"] > 0.9)
		if not ready.is_empty(): _leap(alive, ready[_rng.randi() % ready.size()])
	if _arc.is_empty(): return
	_arc["left"] -= delta
	_arc["redraw"] -= delta
	if _arc["left"] <= 0.0 or not is_instance_valid(_arc["node"]):
		_arc = {}
		return
	if _arc["redraw"] > 0.0: return
	_arc["redraw"] = REDRAW
	draw(alive.relief, _arc["node"].mesh, _arc["a"], _arc["b"], 30.0, 2.4, 2)


func _leap(alive: Node2D, cell: Dictionary) -> void:
	var at: Vector2 = cell["at"] + cell["mid"]
	var side := signf(at.x - alive.MIDDLE.x + _rng.randf_range(-30, 30))
	var node := MeshInstance3D.new()
	node.mesh = ImmediateMesh.new()
	_arc = {"node": node, "left": 0.34, "redraw": 0.0, "a": Vector3(at.x + side * 32.0, at.y + _rng.randf_range(-26, 26), 2), "b": Vector3(alive.MIDDLE.x + side * _rng.randf_range(286, 318), at.y + _rng.randf_range(-60, 60), -34)}
	draw(alive.relief, node.mesh, _arc["a"], _arc["b"], 30.0, 2.4, 2)
	alive.cast(node, BOLTS, Vector3.ZERO, 0.34, {"halo": Vector3(halo.r, halo.g, halo.b)})


## Un rayo entre dos drusas, en el lado de la mesa que queda mas cerca del golpe.
func blow(_alive: Node2D, at: Vector2, power: float) -> void:
	var x := 208.0 if at.x < 525.0 else 842.0
	var y := clampf(at.y, 110, 300)
	strike(Vector3(x + _rng.randf_range(-20, 20), y - 120, -10), Vector3(x + _rng.randf_range(-20, 20), y + 60, -14), 62.0, lerpf(3.8, 5.2, power), true, 1.0)


func thud(alive: Node2D, _at: Vector2, _weight: float) -> void:
	alive.surge = 1.0
	alive.edges(alive.DROPS, 70, 1.2, SPARKS.merged({"out_": Vector2(4, 50), "rise": Vector2(50, 210), "fall": 210.0, "spread": 0.35, "size": 1.5, "shutter": 0.04}))


func fill(alive: Node2D, at: Vector3) -> void:
	alive.burst(alive.DROPS, 46, at, 0.9, SPARKS.merged({"area": Vector2(40, 60), "out_": Vector2(10, 90), "rise": Vector2(20, 130), "fall": 230.0, "spread": 0.35, "size": 0.9, "shutter": 0.05, "ground": 0.0, "late": 0.06}))
