extends RefCounted
## Armas del agua de Kaiba: torpedo (Pen K30), kraken (K32) y tiburon (K33).

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Torpedo: la mesa se abre en un canal de agua entre las dos cartas y un torpedo la cruza.
class Torpedo extends Base.Blow:
	const HIT := 0.80
	const ENDS := 1.9
	const BREAKS := 0.04
	const WIDE := 46.0
	const WATER := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float t = 0.0;
uniform float shown = 0.0;
uniform float hidden = 0.0;
uniform float ship = 0.0;
uniform float power = 1.0;
uniform vec2 size = vec2(46.0, 130.0);
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.0)) * size;
	float edge = size.x * 0.5 - abs(p.x) - 3.0 * n(vec2(p.y * 0.14, t * 1.4 + step(0.0, p.x) * 9.0));
	float front = shown * size.y - p.y - 5.0 * n(vec2(p.x * 0.2, t * 5.0));
	float back = p.y - hidden * size.y;
	float d = min(edge, min(front, back + 2.0));
	if (d < 0.0) discard;
	float w = n(vec2(p.x * 0.16, p.y * 0.05 - t * 2.2)) * 0.5 + n(vec2(p.x * 0.34 + t * 0.4, p.y * 0.10 - t * 4.0)) * 0.3 + n(p * 0.42 + vec2(t, -t * 6.0)) * 0.2;
	float crest = smoothstep(0.58, 0.80, w);
	float aft = ship * size.y - p.y;
	float vee = smoothstep(3.0, 0.0, abs(abs(p.x) - max(aft, 0.0) * 0.34 - 3.0)) * step(0.0, aft) * exp(-aft * 0.022);
	float churn = smoothstep(9.0, 0.0, abs(p.x)) * step(0.0, aft) * exp(-aft * 0.03) * smoothstep(0.35, 0.75, n(p * 0.5 + vec2(0.0, t * 14.0)));
	float foam = smoothstep(4.5, 0.0, d) * (0.5 + 0.5 * n(p * 0.45 + t * 3.0)) + vee * 0.9 + churn;
	vec3 c = mix(vec3(0.004, 0.05, 0.13), vec3(0.03, 0.34, 0.60), smoothstep(0.2, 0.8, w)) + vec3(0.35, 0.70, 0.88) * crest * 0.55;
	ALBEDO = mix(c, vec3(0.80, 0.95, 1.0), clamp(foam, 0.0, 1.0));
	ALPHA = clamp(0.88 + foam, 0.0, 1.0) * smoothstep(0.0, 1.5, d) * power;
}
"""
	## Corona de agua: una pared que se abre, con el borde roto en dedos.
	const CROWN := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float t = 0.0;
uniform float age = 0.0;
uniform float seed = 0.0;
varying float up;
varying float round_;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { up = 1.0 - UV.y; round_ = UV.x; float a = UV.x * 6.2832; VERTEX.xz *= 1.0 + 0.30 * (n(vec2(cos(a) * 3.0 + 5.0 + seed, sin(a) * 3.0 + 5.0)) - 0.5) * up; }
void fragment() {
	float a = round_ * 6.2832;
	vec2 c = vec2(cos(a), sin(a)) * 5.0 + 9.0 + seed;
	float finger = 0.35 + 0.65 * smoothstep(0.25, 0.75, n(c * 1.6)) - 0.18 * n(c * 4.0);
	float d = finger - up - age * 0.25;
	if (d < 0.0) discard;
	float run = n(vec2(round_ * 46.0, up * 3.0 - t * 9.0));
	float foam = clamp(smoothstep(0.16, 0.0, d) + smoothstep(0.62, 0.85, run) * 0.7, 0.0, 1.0);
	ALBEDO = mix(mix(vec3(0.01, 0.12, 0.26), vec3(0.06, 0.42, 0.68), run), vec3(0.72, 0.90, 0.98), foam);
	ALPHA = (0.66 + 0.34 * foam) * (1.0 - age * age) * smoothstep(0.0, 0.05, d);
}
"""
	## Charco que se abre en la mesa, con dedos de espuma.
	const SPLAT := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float t = 0.0;
uniform float age = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	vec2 way = q / max(r, 0.001);
	float open = 1.0 - pow(1.0 - age, 3.0);
	float edge = open * (0.56 + 0.40 * pow(n(way * 4.0 + 7.0), 1.5) + 0.10 * n(way * 11.0));
	float d = edge - r;
	if (d < 0.0) discard;
	float web = n(q * 9.0 + way * -t * 2.0) * 0.6 + n(q * 21.0 - way * t * 3.0) * 0.4;
	float lace = smoothstep(0.10, 0.0, abs(web - 0.5)) * smoothstep(0.25, 0.7, r / max(edge, 0.01));
	float wave = smoothstep(0.05, 0.0, abs(r - open * 0.52)) + 0.7 * smoothstep(0.04, 0.0, abs(r - open * 0.30));
	float foam = clamp(smoothstep(0.07, 0.0, d) + 0.75 * lace + 0.8 * wave, 0.0, 1.0);
	ALBEDO = mix(mix(vec3(0.004, 0.06, 0.15), vec3(0.03, 0.30, 0.52), web), vec3(0.74, 0.91, 0.98), foam);
	ALPHA = (0.72 + 0.28 * foam) * smoothstep(0.0, 0.02, d) * (1.0 - smoothstep(0.55, 1.0, age));
}
"""
	var _canal: MeshInstance3D
	var _tube: Node3D
	var _fish: Node3D
	var _screw: Node3D
	var _crowns := []
	var _splat: MeshInstance3D
	var _drops: MultiMeshInstance3D
	var _mist: MultiMeshInstance3D
	var _spray: MultiMeshInstance3D
	var _jet: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.20, 0.72, 1.0)))
		var leds := f.lamp_paint(tone.lerp(Color.WHITE, 0.3), 1.7)
		var plane := PlaneMesh.new()
		plane.size = Vector2(WIDE, _far) * S
		_canal = f.add(plane, f.paint(WATER, {"size": Vector2(WIDE, _far)}), Transform3D(_ahead(), _path(0.5, 1.6)), null, false)
		_tube = f.model(["k30 tube"], _build_tube, Transform3D.IDENTITY, null, [leds])
		_fish = f.model(["k30 torpedo"], _build_fish, Transform3D.IDENTITY, null, [leds])
		_screw = f.model(["k30 screw"], _build_screw, Transform3D.IDENTITY, _fish, [leds])
		for q: Array in [[15, 50, 46], [11, 33, 74], [7, 18, 96]]:
			_crowns.append(f.add(f.tube(q[0], q[1], q[2], 64), f.paint(CROWN, {"seed": q[0]}), Transform3D.IDENTITY, null, false))
		var pool := PlaneMesh.new()
		pool.size = Vector2(190, 190) * S
		_splat = f.add(pool, f.paint(SPLAT), Transform3D(Basis(Vector3.UP, 0.7), Forge.place(goal.x, goal.y, 2.2)), null, false)
		_drops = _chunks(ball(3.4, 10), 140, {"size": 0.7 if shield else 1.0})
		_mist = smoke(60, _end + Vector3(0, 6, 0) * S, {"tone": Color(0.72, 0.88, 1.0), "ring": 20.0, "until": 0.3, "life": 0.9, "climb": 60.0, "drift": 46.0, "size": 44.0, "power": 0.20})
		_spray = sparks(160, Vector3.ZERO, {"loops": true, "until": 99.0, "life": 0.35, "reach": 46.0, "fall": 40.0, "spread": 0.7, "wide": 1.0, "way": Vector3(-_way.x, 0.9, -_way.y), "tone": Color(0.3, 0.65, 0.9), "power": 0.0})
		_jet = f.halo(Vector3.ZERO, 60, tone, 0.0)


	## Lanzador: dos tubos en una cuna de acero, mirando a +Z.
	func _build_tube(n: Node3D) -> void:
		var lying := Basis(Vector3.RIGHT, PI / 2)
		put(n, f.box(46, 7, 58, 5), dark(), 0, 4, -2)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(7, 20, 52, 3), shell(), s * 20, 12, -2)
			put(n, f.box(1.4, 3, 44, 0.3), f.slot(0), s * 24, 14, -2, Basis.IDENTITY, false)
			for z: float in [-22.0, 18.0]: stud(Vector3(s * 20, 22, z) * S, 1.8, n)
		f.add(f.tube(13.5, 13.5, 50, 28), steel(), Transform3D(lying, Vector3(0, 16, -2) * S), n)
		f.add(f.tube(10.5, 10.5, 50.6, 28), black(), Transform3D(lying, Vector3(0, 16, -2) * S), n)
		for z: float in [-18.0, 0.0, 18.0]: f.add(f.tube(15, 15, 5, 28), shell(), Transform3D(lying, Vector3(0, 16, z) * S), n)
		f.add(f.ring(12.2, 0.9, 32), f.slot(0), Transform3D(lying, Vector3(0, 16, 23.4) * S), n, false)
		stripes(n, 0, 29.5, -14, 18, 4, Basis.IDENTITY)


	func _build_fish(n: Node3D) -> void:
		var lying := Basis(Vector3.RIGHT, PI / 2)
		f.add(f.tube(8.2, 8.2, 40, 28), f.metal(Color(0.30, 0.42, 0.55), 0.25, 0.3, 0.9), Transform3D(lying, Vector3.ZERO), n)
		f.add(ball(8.2, 28), f.metal(Color(0.85, 0.16, 0.10), 0.28, 0.2, 0.5), Transform3D(Basis.from_scale(Vector3(1, 1, 1.7)), Vector3(0, 0, 20) * S), n)
		f.add(f.tube(8.2, 3.4, 18, 28), steel(), Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0, -29) * S), n)
		for z: float in [-15.0, 14.0]: f.add(f.tube(8.8, 8.8, 2.4, 28), chrome(), Transform3D(lying, Vector3(0, 0, z) * S), n)
		f.add(f.tube(8.6, 8.6, 2.0, 28), f.slot(0), Transform3D(lying, Vector3(0, 0, 9) * S), n, false)
		for k in 4:
			var turn := Basis(Vector3.BACK, k * PI / 2 + PI / 4)
			f.add(f.prism(PackedVector2Array([Vector2(6, -20), Vector2(17, -34), Vector2(17, -40), Vector2(4, -38)]), -0.9, 0.9, 0.4, true), shell(), Transform3D(turn, Vector3.ZERO), n)
			f.add(f.box(1.0, 0.9, 22, 0.1), f.slot(0), Transform3D(turn, turn * Vector3(8.3, 0, -3) * S), n, false)


	func _build_screw(n: Node3D) -> void:
		for k in 5:
			var turn := Basis(Vector3.BACK, k * TAU / 5)
			f.add(f.prism(PackedVector2Array([Vector2(1, -1.5), Vector2(10, -4), Vector2(11, 2), Vector2(1, 2)]), -0.5, 0.5, 0.2, true), chrome(), Transform3D(turn * Basis(Vector3.RIGHT, 0.6), Vector3(0, 0, -41) * S), n)
		f.add(ball(3.0, 14), dark(), Transform3D(Basis.IDENTITY, Vector3(0, 0, -41) * S), n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.6, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.04, 0.32, 0.4) * (1.0 - smoothstep(1.30, 1.60, t)) * left
		_tube.transform = Transform3D(_ahead().scaled_local(Vector3.ONE * maxf(up, 0.01) * 1.05), spot(0, 0, lerpf(-34, 1, up)))
		_tube.visible = up > 0.02
		var go := smoothstep(0.40, HIT, t)
		var run := lerpf(0.10, 0.84, go * go * 0.6 + go * 0.4)
		tune(_canal, {"t": now, "shown": smoothstep(0.22, 0.52, t) * 1.06, "hidden": smoothstep(1.12, 1.62, t) * 1.08, "ship": run, "power": _alive() if struck else left})
		_canal.visible = t > 0.2 and t < 1.7
		var alive := t < HIT and t > 0.30
		_fish.transform = Transform3D((_ahead() * Basis(Vector3.RIGHT, 0.10 * (1.0 - go))).scaled_local(Vector3.ONE * 1.25), _path(run, lerpf(15, 7.0, smoothstep(0.0, 0.25, go)) + 0.8 * sin(now * 22)))
		_fish.visible = alive and left > 0.5
		_screw.basis = Basis(Vector3.BACK, now * 40.0)
		_spray.position = _path(run - 0.20, 6)
		tune(_spray, {"t": now, "power": 1.0 if alive and go > 0.05 else 0.0})
		_jet.position = _path(run - 0.34, 10)
		Forge.dial(_jet, 0.30 if alive and go > 0.02 else 0.0)
		var size := 0.6 if held else 1.0
		for i in 3:
			var age := clampf((t - HIT - i * 0.05) / [0.62, 0.66, 0.60][i], 0.0, 1.0)
			var tall: float = sin(minf(age * 1.25, 1.0) * PI * 0.62) * size
			var fat := (0.45 + 0.75 * sqrt(age)) * size
			_crowns[i].transform = Transform3D(Basis.from_scale(Vector3(fat, maxf(tall, 0.01), fat)), _end + Vector3(0, [46.0, 74.0, 96.0][i] * 0.5 * tall, 0) * S)
			_crowns[i].visible = age > 0.0 and age < 1.0 and _alive() > 0.02
			tune(_crowns[i], {"t": now, "age": age})
		var wet := clampf((t - HIT) / 1.0, 0.0, 1.0)
		_splat.visible = wet > 0.0 and wet < 1.0 and _end.y <= 0.0 and _alive() > 0.02
		tune(_splat, {"t": now, "age": wet})
		tune(_drops, {"t": t - HIT})
		tune(_mist, {"t": t - HIT})
		_shine.light_energy = 0.12 * swell(t, HIT, HIT + 0.05, 1.0, 1.4) * _alive()
		_white.light_energy = 0.8 * maxf(up, 0.6 * go)


## Kraken: una corriente llega a la carta del rival y abre un remolino; seis tentaculos la agarran y la hunden.
class Kraken extends Base.Arm:
	const HIT := 0.78
	const ENDS := 2.0
	const BREAKS := 0.0
	const ARMS := 6
	const POOL := 56.0
	const WATER := "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;" + Forge.NOISE + """
uniform float t = 0.0;
uniform float shown = 0.0;
uniform float open = 0.0;
uniform float power = 1.0;
uniform float far = 130.0;
uniform float pool = 56.0;
uniform vec2 size = vec2(150.0, 210.0);
uniform vec3 tone : source_color;
vec2 rot(vec2 v, float a) { return vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a)); }
float ridge(vec2 p) { return 1.0 - abs(noise(p) * 2.0 - 1.0); }
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.0)) * size;
	vec2 g = p - vec2(0.0, far);
	float r = length(g);
	vec2 w = rot(g, t * 3.4 + 110.0 / (r + 14.0));
	float rim = pool * open - r + 7.0 * (noise(w * 0.10 + 3.0) - 0.5);
	float lane = 11.0 + 5.0 * (noise(vec2(p.y * 0.09 - t * 4.0, step(0.0, p.x) * 9.0)) - 0.5) - abs(p.x + 7.0 * sin(p.y * 0.055 - t * 5.0) * smoothstep(0.0, 40.0, p.y));
	lane = min(lane, min(shown * far - p.y, p.y + 4.0));
	float d = max(rim, lane);
	if (d < 0.0) discard;
	float wet = step(lane, rim);
	vec2 flow = vec2(p.x * 0.20, p.y * 0.055 - t * 5.0);
	float n = mix(ridge(flow) * 0.6 + ridge(flow * 2.3 + 4.0) * 0.4, ridge(w * vec2(0.075) + 1.0) * 0.6 + ridge(w * 0.17 + 7.0) * 0.4, wet);
	float deep = wet * smoothstep(pool, 6.0, r);
	vec3 c = mix(vec3(0.02, 0.22, 0.30), vec3(0.0, 0.03, 0.06), deep);
	c += tone * smoothstep(0.62, 0.95, n) * mix(0.75, 0.35, deep);
	float foam = smoothstep(0.86, 0.97, n) * (1.0 - 0.6 * deep) + smoothstep(5.0, 0.5, d) * 0.9;
	c = mix(c, vec3(0.86, 0.97, 1.0), clamp(foam, 0.0, 1.0) * 0.85);
	c *= mix(1.0, smoothstep(1.0, 17.0, r), wet);
	ALBEDO = c;
	ALPHA = smoothstep(0.0, 1.6, d) * 0.94 * power;
}
"""
	const TENTACLE := """
shader_type spatial;
render_mode cull_disabled;
uniform vec3 a;
uniform vec3 b;
uniform vec3 c;
uniform vec3 d;
uniform float fat = 9.0;
uniform float grown = 1.0;
uniform float t = 0.0;
uniform float seed = 0.0;
uniform vec3 tone : source_color;
varying vec2 w;
varying float in_;
vec3 curve(float u) {
	float v = 1.0 - u;
	vec3 p = a * v * v * v + b * 3.0 * v * v * u + c * 3.0 * v * u * u + d * u * u * u;
	return p + vec3(sin(u * 7.0 - t * 5.0 + seed), 0.0, cos(u * 6.0 - t * 4.0 + seed)) * 5.0 * sin(u * 3.1416) * u;
}
void vertex() {
	float u = UV.y * grown;
	vec3 p = curve(u);
	vec3 z = normalize(curve(u + 0.012) - curve(u - 0.012));
	vec3 n = normalize(cross(d - a, vec3(0.0, 1.0, 0.0)));
	vec3 x = normalize(n - z * dot(n, z));
	vec3 y = cross(z, x);
	float step_ = fract(UV.y * 18.0);
	float r = fat * mix(1.0, 0.13, pow(UV.y, 0.75)) * (1.08 - 0.20 * step_);
	float g = UV.x * 6.28318;
	vec3 o = x * cos(g) + y * sin(g);
	VERTEX = (p + o * r) * 0.01;
	NORMAL = normalize(o + z * 0.35);
	w = UV;
	in_ = sin(g);
}
void fragment() {
	if (!FRONT_FACING) NORMAL = -NORMAL;
	float belt = fract(w.y * 18.0);
	float cup = length(vec2((fract(w.x) - 0.25) * 9.0, (belt - 0.5) * 1.5));
	float cap = length(vec2((fract(w.x) - 0.75) * 9.0, (belt - 0.5) * 1.5));
	float eye = min(cup, cap);
	vec3 skin = mix(vec3(0.05, 0.22, 0.30), vec3(0.10, 0.42, 0.50), w.y);
	ALBEDO = mix(skin, vec3(0.60, 0.85, 0.88), smoothstep(0.62, 0.52, eye) * smoothstep(0.30, 0.42, eye)) * mix(0.35, 1.0, smoothstep(0.02, 0.12, belt));
	METALLIC = 0.75;
	ROUGHNESS = 0.26;
	EMISSION = tone * (smoothstep(0.34, 0.20, eye) * (0.8 + 0.5 * sin(w.y * 22.0 - t * 12.0)) + smoothstep(0.05, 0.0, belt) * 0.25);
}
"""
	var _water: MeshInstance3D
	var _arms := []                    # [malla, angulo]
	var _prey: MeshInstance3D
	var _roll := 0.0
	var _drops: MultiMeshInstance3D
	var _early: MultiMeshInstance3D
	var _foam: MeshInstance3D
	var _mist: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.10, 0.82, 0.90)))
		var size := Vector2(150, _far + 76)
		var plane := PlaneMesh.new()
		plane.size = size * S
		_water = f.add(plane, f.paint(WATER, {"tone": tone, "far": _far, "size": size, "pool": POOL}), Transform3D(_ahead(), _path(size.y * 0.5 / _far, 1.6)), null, false)
		for i in ARMS:
			var item := _skin(16, 90, TENTACLE, {"tone": tone, "seed": i * 2.1, "fat": [10.5, 9.0, 10.0, 8.6, 10.5, 9.2][i]})
			item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			_arms.append([item, i * TAU / ARMS + 0.5])
		_drops = _chunks(ball(3.4, 12), 120, {"size": 1.15})
		_early = _chunks(ball(2.6, 12), 70, {"size": 0.95})
		_foam = f.add(f.ring(30, 1.6), f.ray_paint(Color(0.75, 0.97, 1.0)), Transform3D.IDENTITY, null, false)
		_mist = smoke(46, _end + Vector3(0, 4, 0) * S, {"tone": Color(0.55, 0.80, 0.86), "ring": 46.0, "loops": true, "until": 99.0, "life": 0.8, "climb": 20.0, "drift": 16.0, "size": 26.0, "power": 0.0})


	func take(art: Texture2D, roll: float) -> void:
		_prey = f.card(art)
		_roll = roll
		tune(_prey, {"still": 1.0, "edge": tone})


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.66, ENDS) * _alive())
		_opening(t)
		var run := smoothstep(0.08, 0.44, t)
		var open := smoothstep(0.34, 0.60, t) * (1.0 - smoothstep(1.40, 1.80, t)) * (left if t < HIT else _alive())
		if held: open *= 0.75
		tune(_water, {"t": now, "shown": run, "open": open, "power": (1.0 - smoothstep(1.66, 1.86, t)) * left * smoothstep(0.02, 0.10, t)})
		var rise := land(t, 0.42, 0.70, 0.3) * (1.0 - smoothstep(1.24, 1.58, t)) * left
		var grip := smoothstep(0.62, HIT, t)
		var sink := smoothstep(HIT + 0.10, HIT + 0.52, t) if struck and not held else 0.0
		for q: Array in _arms:
			var a: float = q[1] + 0.5 * grip + 1.0 * sink
			var out := Vector3(cos(a), 0, sin(a) * 1.05)
			var side := Vector3(-out.z, 0, out.x)
			var root := _ground_at(out * POOL * 0.80, -10)
			var tall := lerpf(124.0, 74.0, grip) * lerpf(1.0, 0.45, sink) * (0.85 if held else 1.0)
			var bow := _ground_at(out * lerpf(92, 78, grip) + side * 10, tall)
			var over := _ground_at(out * lerpf(66, 22, grip) + side * lerpf(26, 6, grip), lerpf(150, 66, grip) * lerpf(1.0, 0.4, sink))
			var tip := _ground_at(out * lerpf(28, -20, grip) + side * lerpf(44, 14, grip), lerpf(104, 7, grip) - 12.0 * sink)
			if held: tip.y += 20 * grip * S
			tune(q[0], {"a": root / S, "b": bow / S, "c": over / S, "d": tip / S, "grown": maxf(rise, 0.02), "t": now})
			q[0].visible = rise > 0.03
		if _prey != null:
			var u := clampf((t - HIT - BREAKS) / 0.62, 0.0, 1.0) if struck else -1.0
			_prey.visible = u >= 0.0 and u < 1.0
			var e := smoothstep(0.12, 1.0, u)
			var tremble := 0.05 * sin(now * 70.0) * (1.0 - e)
			_prey.transform = Transform3D(Basis(Vector3.UP, -_roll + tremble + 3.4 * e * e) * Basis(Vector3.RIGHT, 0.35 * e) * Basis.from_scale(Vector3.ONE * lerpf(1.0, 0.12, e)), Forge.place(_ground.x, _ground.y, 4.0 - 1.4 * e))
			tune(_prey, {"dim": lerpf(f.shade(), 0.25, e), "gone": smoothstep(0.75, 1.0, u)})
		tune(_early, {"t": t - 0.46})
		tune(_drops, {"t": t - HIT - 0.30 if struck and not held else -1.0})
		_ripple(_foam, (t - HIT - 0.32) / 0.4, 0.4, 2.0, 1.3)
		tune(_mist, {"t": now, "power": 0.22 * open})
		_shine.light_energy = 0.24 * open
		_white.light_energy = 1.15 * maxf(rise, 0.5 * run) * left


	func _ground_at(shift: Vector3, high: float) -> Vector3:
		return Forge.place(_ground.x + shift.x, _ground.y + shift.z, high)


## Tiburon de acero: la aleta corta la mesa como si fuera agua, salta y se come la carta de un bocado.
class Shark extends Base.Tool:
	const HIT := 0.80
	const ENDS := 2.0
	const BREAKS := 0.0
	const SIZE := 1.28
	const DIVES := 0.52                # aqui sale del agua
	## Estela: una uve de espuma detras de la aleta, por el camino.
	const WAKE := "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;" + Forge.NOISE + """
uniform float head = 0.0;
uniform float t = 0.0;
uniform float power = 1.0;
uniform vec3 tone : source_color;
void fragment() {
	float back = head - UV.x;
	if (back < 0.0) discard;
	float x = abs(UV.y * 2.0 - 1.0);
	float wide = 0.12 + 1.5 * back;
	float n = noise(vec2(UV.x * 40.0, UV.y * 9.0 - t * 2.0)) * 0.6 + noise(vec2(UV.x * 90.0, UV.y * 20.0 + t)) * 0.4;
	float arm = smoothstep(0.13, 0.02, abs(x - min(wide, 0.86)) - 0.05 * n) * (0.4 + 0.8 * n);
	float in_ = step(x, min(wide, 0.86));
	float fade = smoothstep(0.95, 0.10, back);
	vec3 c = mix(mix(vec3(0.01, 0.07, 0.15), tone * 0.55, n), vec3(0.86, 0.95, 1.0), clamp(arm + 0.5 * smoothstep(0.62, 0.9, n) * in_, 0.0, 1.0));
	ALBEDO = c;
	ALPHA = clamp(arm + 0.62 * in_, 0.0, 1.0) * fade * power * smoothstep(1.0, 0.94, x);
}
"""
	var _parts3 := []                  # cabeza, lomo, cola
	var _jaw: Node3D
	var _fluke: Node3D
	var _fin: Node3D
	var _shade: MeshInstance3D
	var _wake: MeshInstance3D
	var _pools := []
	var _drops := []
	var _curve := Curve3D.new()
	var _reach := 0.0
	var _leds: ShaderMaterial
	var _wave: MeshInstance3D
	var _spray: MultiMeshInstance3D
	var _splash := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.16, 0.60, 1.0)))
		_leds = f.lamp_paint(tone.lerp(Color.WHITE, 0.15), 1.4)
		_parts3 = [f.model(["k33 shark a"], _build_front, Transform3D.IDENTITY, null, [_leds]), f.model(["k33 shark b"], _build_back, Transform3D.IDENTITY, null, [_leds]), f.model(["k33 shark c"], _build_rear, Transform3D.IDENTITY, null, [_leds])]
		_jaw = f.model(["k33 shark jaw"], _build_jaw, Transform3D.IDENTITY, _parts3[0], [_leds])
		_fluke = f.model(["k33 shark fluke"], _build_fluke, Transform3D.IDENTITY, _parts3[2], [_leds])
		_fin = f.model(["k33 shark fin"], _build_fin, Transform3D.IDENTITY, null, [_leds])
		var ink := f.paint("shader_type spatial;\nrender_mode unshaded, depth_draw_never, shadows_disabled;\nuniform float power = 0.0;\nvoid fragment() { ALBEDO = vec3(0.0, 0.012, 0.03); ALPHA = 0.72 * power; }")
		_shade = f.add(f.prism(poly([[0, 46], [8, 34], [11, 18], [24, 2], [10, 4], [8, -14], [3, -34], [11, -47], [0, -42], [-11, -47], [-3, -34], [-8, -14], [-10, 4], [-24, 2], [-11, 18], [-8, 34]]), 0, 0.2, 0.0, false), ink, Transform3D.IDENTITY, null, false)
		# Estela en ese bajo el camino.
		var tool := Forge._start()
		for i in 41:
			var u := i / 40.0
			var p := _swim(u)
			var way := (_swim(u + 0.02) - _swim(u - 0.02)).normalized()
			var side := Vector3(way.z, 0, -way.x)
			for k in 7:
				tool.set_uv(Vector2(u, k / 6.0))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(p + side * (k / 3.0 - 1.0) * 34 * S + Vector3(0, 1.9, 0) * S)
		for i in 40:
			for k in 6:
				var q := i * 7 + k
				for j: int in [q, q + 1, q + 8, q, q + 8, q + 7]: tool.add_index(j)
		_wake = f.add(tool.commit(), f.paint(WAKE, {"tone": tone}), Transform3D.IDENTITY, null, false)
		for q: Array in [[_swim(0.0), 60.0, 0.02, 0.40], [_swim(1.0), 92.0, DIVES - 0.08, 0.98], [Forge.place(goal.x, goal.y), 134.0, HIT - 0.10, 1.40]]:
			var mesh := PlaneMesh.new()
			mesh.size = Vector2.ONE * q[1] * S
			_pools.append([f.add(mesh, f.paint(Base.POOL, {"tone": tone}), Transform3D(Basis.IDENTITY, q[0] + Vector3(0, 1.6, 0) * S), null, false), q[2], q[3]])
		for q: Array in [[_swim(1.0), DIVES, 70, 0.75], [Forge.place(goal.x, goal.y), HIT, 150, 1.25]]:
			var drops := _chunks(ball(2.3, 10), q[2], {"size": q[3], "deep": Color(0.14, 0.42, 0.72), "bright": Color(0.86, 0.95, 1.0)})
			drops.position = q[0] + Vector3(0, 3, 0) * S
			_drops.append([drops, q[1]])
			_splash.append([smoke(46, q[0] + Vector3(0, 4, 0) * S, {"tone": Color(0.72, 0.88, 1.0), "ring": 26.0, "until": 0.16, "life": 0.7, "climb": 40.0, "drift": 44.0, "size": 34.0, "power": 0.30}), q[1]])
		_wave = f.add(f.ring(30, 1.6), f.ray_paint(Color(0.7, 0.9, 1.0)), Transform3D.IDENTITY, null, false)
		_spray = _chunks(ball(1.6, 8), 40, {"size": 0.40, "deep": Color(0.20, 0.50, 0.78), "bright": Color(0.9, 0.97, 1.0)})
		# Salto: del agua, por el aire, a la carta y hacia el fondo.
		var way := (_swim(1.0) - _swim(0.94)).normalized()
		var from := _swim(1.0)
		var rival := Forge.place(goal.x, goal.y, lift)
		var far := from.distance_to(rival) / S
		_curve.add_point(from + Vector3(0, -70, 0) * S - way * 30 * S, Vector3.ZERO, Vector3(0, 40, 0) * S)
		_curve.add_point(from + Vector3(0, 4, 0) * S, (Vector3(0, -30, 0) - way * 8) * S, (Vector3(0, 44, 0) + way * 10) * S)
		_curve.add_point(from.lerp(rival, 0.52) + Vector3(0, 86, 0) * S, (from - rival).normalized() * far * 0.34 * S, (rival - from).normalized() * far * 0.30 * S)
		_curve.add_point(rival + Vector3(0, 6, 0) * S, (Vector3(0, 40, 0) - (rival - from).normalized() * 36) * S, (Vector3(0, -34, 0) + (rival - from).normalized() * 22) * S)
		_curve.add_point(rival + (Vector3(0, -150, 0) + (rival - from).normalized() * 44) * S, Vector3(0, 40, 0) * S, Vector3.ZERO)
		_curve.bake_interval = 0.02
		_reach = _curve.get_baked_length()


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.10, -9.0], [0.35, 10.0], [1.62, 1.0]])


	## Camino bajo la mesa, en ese: 0 en su carta, 1 donde salta.
	func _swim(u: float) -> Vector3:
		return _path(u * 0.36, 0, 13.0 * sin(u * PI) * (1.0 if _way.x < 0.0 else -1.0))


	func _hull() -> ShaderMaterial: return f.metal(Color(0.40, 0.55, 0.70), 0.34, 0.4, 0.75)
	func _pale() -> ShaderMaterial: return f.metal(Color(0.70, 0.78, 0.86), 0.34, 0.3, 0.6)


	## Morro hacia +Z; el origen, detras de las agallas.
	func _build_front(n: Node3D) -> void:
		f.add(loft([[-8, 14.0, 13.5, 6.0], [2, 14.4, 13.0, 4.5], [14, 13.6, 11.5, 2.5], [26, 11.4, 9.4, 1.4], [36, 7.8, 6.6, 1.0], [43, 3.6, 3.4, 0.8], [46, 0.3, 0.3, 0.2]]), _hull(), Transform3D.IDENTITY, n)
		f.add(f.prism(poly([[-4, -6], [4, -6], [5, 12], [2.4, 34], [-2.4, 34], [-5, 12]]), 10.5, 14.6, 2.0, true), steel(), Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, 0.6, 0) * S), n)
		f.add(f.prism(poly([[-0.9, -3], [0.9, -3], [0.5, 28], [-0.5, 28]]), 14.0, 15.4, 0.2, true), f.slot(0), Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0, 0.6, 0) * S), n, false)
		for s: float in [-1.0, 1.0]:
			f.add(ball(2.5, 16), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(s * 10.6, 5.4, 24) * S), n, false)
			f.add(f.ring(2.9, 0.7, 20), dark(), Transform3D(Basis(Vector3.BACK, -s * 0.95), Vector3(s * 10.4, 5.4, 24) * S), n)
			for k in 4: put(n, f.box(1.1, 8, 1.6, 0.2), f.slot(0) if k == 0 else dark(), s * 14.2, 2.5, -4 + k * 3.6, Basis(Vector3.BACK, s * 0.10), false)
			for k in 8:   # dientes de arriba
				var u := k / 7.0
				f.add(f.tube(0.1, 1.7, 5.6, 6), chrome(), Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(s * lerpf(11.6, 2.2, u * u), -2.6, lerpf(14, 39.5, sqrt(u))) * S), n)


	func _build_jaw(n: Node3D) -> void:
		f.add(loft([[-2, 11.0, 2.0, 5.0], [10, 10.6, 1.2, 4.6], [22, 8.6, 0.8, 3.6], [31, 5.0, 0.6, 2.2], [35, 0.4, 0.2, 0.4]]), _pale(), Transform3D.IDENTITY, n)
		f.add(f.prism(poly([[-7, 2], [7, 2], [5.4, 20], [0, 28], [-5.4, 20]]), 0.6, 1.6, 0.4, true), f.metal(Color(0.50, 0.06, 0.08), 0.6, 0.4, 0.1), Transform3D.IDENTITY, n)
		for s: float in [-1.0, 1.0]:
			for k in 6:
				var u := k / 5.0
				f.add(f.tube(1.5, 0.1, 5.0, 6), chrome(), Transform3D(Basis.IDENTITY, Vector3(s * lerpf(9.0, 2.0, u * u), 2.8, lerpf(9, 31, sqrt(u))) * S), n)


	func _build_back(n: Node3D) -> void:
		f.add(loft([[-24, 9.8, 10.0, 7.0], [-10, 13.4, 13.0, 8.0], [6, 14.6, 14.2, 7.0], [16, 14.0, 13.6, 6.0]]), _hull(), Transform3D.IDENTITY, n)
		for k in 3: f.add(loft([[-2.4, 14.6 - k * 1.3, 14.2 - k * 1.2, 7.6], [2.4, 15.2 - k * 1.2, 14.8 - k * 1.1, 7.6]]), steel(), Transform3D(Basis.IDENTITY, Vector3(0, 0, 9 - k * 13) * S), n)
		# Aleta del lomo y pectorales.
		f.add(sheet([[8, 11], [-12, 10], [-19, 31], [-13, 30], [2, 17]], 2.8, 0.9), _hull(), Transform3D(Basis(Vector3.UP, -PI / 2), Vector3.ZERO), n)
		f.add(sheet([[-9, 12], [-10.6, 12], [-17.6, 29], [-16, 29]], 3.4, 0.2), f.slot(0), Transform3D(Basis(Vector3.UP, -PI / 2), Vector3.ZERO), n, false)
		for s: float in [-1.0, 1.0]:
			f.add(f.prism(half([[10, 12], [24, 2], [37, -15], [35, -18], [22, -8], [9, -3]], s), -1.4, 1.4, 1.1, true), _hull(), Transform3D(Basis(Vector3.BACK, -s * 0.24), Vector3.ZERO), n)
			f.add(f.prism(half([[12, 8.6], [24, -0.6], [34.6, -14], [33.8, -14.8], [23, -2.6], [12, 6.4]], s), 1.2, 2.0, 0.1, true), f.slot(0), Transform3D(Basis(Vector3.BACK, -s * 0.24), Vector3.ZERO), n, false)


	func _build_rear(n: Node3D) -> void:
		f.add(loft([[-26, 2.4, 3.4, 2.8], [-14, 5.0, 5.6, 4.4], [0, 8.6, 8.8, 6.0], [8, 10.0, 10.0, 6.8]]), _hull(), Transform3D.IDENTITY, n)
		for k in 2: f.add(loft([[-1.8, 8.6 - k * 3.0, 8.8 - k * 2.6, 6.0 - k], [1.8, 9.2 - k * 3.0, 9.4 - k * 2.6, 6.2 - k]]), steel(), Transform3D(Basis.IDENTITY, Vector3(0, 0, -1 - k * 11) * S), n)
		for s: float in [-1.0, 1.0]: f.add(f.prism(half([[4, 2], [13, -7], [12, -9], [4, -5]], s), -0.9, 0.9, 0.6, true), _hull(), Transform3D(Basis(Vector3.BACK, -s * 0.3), Vector3.ZERO), n)


	## Aleta de la cola, algo tumbada para que se lea desde arriba.
	func _build_fluke(n: Node3D) -> void:
		var fin := [[2, 0], [-6, 3], [-20, 22], [-15, 23], [-2, 8], [0, 0], [-2, -7], [-11, -17], [-14, -16], [-6, -3]]
		f.add(sheet([[3, 3], [-13, 24], [-19, 22], [-7, 0], [-15, -15], [-11, -17], [3, -3]], 2.4, 0.8), _hull(), Transform3D(Basis(Vector3.UP, -PI / 2), Vector3.ZERO), n)
		f.add(sheet([[-1, 2], [-13.6, 20], [-14.8, 19.6], [-3, 1]], 3.0, 0.2), f.slot(0), Transform3D(Basis(Vector3.UP, -PI / 2), Vector3.ZERO), n, false)


	func _build_fin(n: Node3D) -> void:
		f.add(sheet([[15, 0], [-13, 0], [-20, 25], [-13, 24], [4, 13]], 3.6, 1.2), _hull(), Transform3D(Basis(Vector3.UP, -PI / 2), Vector3.ZERO), n)
		f.add(sheet([[-10, 1], [-12, 1], [-18.6, 23], [-16.8, 23]], 4.2, 0.2), f.slot(0), Transform3D(Basis(Vector3.UP, -PI / 2), Vector3.ZERO), n, false)


	func _sit(node: Node3D, s: float, roll: float, wag: float, show_: float) -> void:
		var p := _curve.sample_baked(clampf(s, 0.0, _reach), true)
		var way := (_curve.sample_baked(clampf(s + 0.10, 0.12, _reach), true) - _curve.sample_baked(clampf(s - 0.10, 0.0, _reach - 0.12), true)).normalized()
		var flat := (_ground - at).normalized()
		var up := Vector3(-flat.x, 0, -flat.y) if absf(way.y) > 0.8 and way.y > 0.0 else (Vector3(flat.x, 0, flat.y) if way.y < -0.8 else Vector3.UP)
		var full := Vector3(-flat.x * way.y, sqrt(maxf(1.0 - way.y * way.y, 0.0)), -flat.y * way.y)
		up = full if full.length() > 0.1 else up
		node.transform = Transform3D(look(way, up) * Basis(Vector3.BACK, roll) * Basis(Vector3.UP, wag), p)
		node.scale = Vector3.ONE * SIZE
		node.visible = show_ > 0.02 and s > 0.0 and p.y > -0.50


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.6, ENDS) * _alive())
		_opening(t)
		var ground := 1.0 if _end.y <= 0.0 else 0.0
		# Aleta y sombra por debajo de la mesa.
		var u := smoothstep(0.12, DIVES, t)
		var swim := swell(t, 0.10, 0.20, DIVES - 0.04, DIVES + 0.05) * left
		var here := _swim(u)
		var way := (_swim(minf(u + 0.03, 1.03)) - _swim(maxf(u - 0.03, -0.03))).normalized()
		var bank := 0.10 * sin(now * 13.0)
		_fin.transform = Transform3D(look(way) * Basis(Vector3.UP, bank) * Basis(Vector3.BACK, 0.95 if _way.x < 0.0 else -0.95), here + Vector3(0, lerpf(-26, 1, swim), 0) * S)
		_fin.scale = Vector3.ONE * 1.5
		_fin.visible = swim > 0.03
		_shade.transform = Transform3D(look(way) * Basis(Vector3.UP, bank * 0.6), here + Vector3(0, 2.1, 0) * S)
		tune(_shade, {"power": swim})
		tune(_wake, {"head": u, "t": now, "power": swell(t, 0.12, 0.20, 0.78, 1.10) * left})
		_spray.position = here + Vector3(0, 3, 0) * S
		tune(_spray, {"t": fposmod(now, 0.5) if swim > 0.4 else -1.0})
		for i in 3:
			var one: Array = _pools[i]
			tune(one[0], {"t": now, "open": land(t, one[1], one[1] + 0.20, 0.6) * (1.0 - smoothstep(one[2], one[2] + 0.30, t)), "power": (left if i < 2 else _alive() * ground)})
		for one: Array in _drops: tune(one[0], {"t": t - one[1] if left > 0.5 or one[1] == HIT else -1.0})
		for one: Array in _splash: tune(one[0], {"t": t - one[1] if left > 0.5 or one[1] == HIT else -1.0})
		# Salto: el morro llega a la carta en HIT.
		var hit_at := _curve.get_closest_offset(_curve.get_point_position(3))
		var start := 0.42
		var s := lerpf(start, hit_at, pow(clampf((t - DIVES + 0.04) / (HIT - DIVES + 0.04), 0.0, 1.0), 0.95))
		if t > HIT: s = hit_at + (_reach - hit_at) * smoothstep(0.0, 1.0, (t - HIT) / 0.42) if not held else hit_at
		var show_ := (1.0 if t > DIVES - 0.04 else 0.0) * left * (1.0 if not held else 1.0 - smoothstep(1.0, 1.25, t))
		var roll := 0.35 * sin(clampf((t - DIVES) / 0.4, 0.0, 1.0) * PI)
		var wag := 0.20 * sin(now * 16.0)
		_sit(_parts3[0], s - 0.40 * SIZE, roll, 0.35 * wag, show_)
		_sit(_parts3[1], s - 0.62 * SIZE, roll, -0.3 * wag, show_)
		_sit(_parts3[2], s - 0.92 * SIZE, roll, -1.2 * wag, show_)
		_fluke.transform = Transform3D(Basis(Vector3.UP, -1.5 * wag) * Basis(Vector3.BACK, 0.75 * facing), Vector3(0, 0, -25) * S)
		var gape := 0.75 * swell(t, DIVES + 0.04, HIT - 0.09, HIT - 0.03, HIT + 0.03) + 0.06
		_jaw.transform = Transform3D(Basis(Vector3.RIGHT, gape), Vector3(0, -3.4, 4) * S)
		_ripple(_wave, (t - HIT) / 0.42, 0.8, 2.5, 1.1)
		if not _parts.is_empty(): _scatter(t - HIT - BREAKS if struck else -1.0, 40.0, 52.0)
		_shine.light_energy = 0.20 * swell(t, HIT, HIT + 0.04, 1.1, 1.5) * _alive()
		_white.light_energy = 1.2 * swell(t, 0.05, 0.3, 1.3, 1.6)
