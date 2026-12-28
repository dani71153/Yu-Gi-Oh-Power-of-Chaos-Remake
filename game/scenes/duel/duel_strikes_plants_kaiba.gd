extends RefCounted
## Armas de las plantas de Kaiba: flor (Pen K30), semilla (K32) y planta carnivora (K33).

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Flor de acero: se abre sobre la carta y sus petalos salen girando como cuchillas.
class Bloom extends Base.Blow:
	const HIT := 0.72
	const ENDS := 1.85
	const BREAKS := 0.03
	const MANY := 8
	var _heart: Node3D
	var _petals := []                  # los que vuelan y los que se quedan (dos coronas)
	var _inner := []
	var _trails := []
	var _vines := []
	var _leds: ShaderMaterial
	var _halo: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _pollen: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.35, 1.0, 0.30)))
		_leds = f.lamp_paint(tone, 1.5)
		_heart = f.model(["k30 heart"], _build_heart, Transform3D.IDENTITY, null, [_leds])
		for i in MANY:
			_petals.append(f.model(["k30 petal", 0], _build_petal.bind(44.0, 9.4, f.metal(Color(0.62, 0.05, 0.16), 0.42, 0.45, 0.7)), Transform3D.IDENTITY, null, [_leds]))
			_inner.append(f.model(["k30 petal", 1], _build_petal.bind(26.0, 6.4, f.metal(Color(0.70, 0.52, 0.26), 0.46, 0.45, 0.8)), Transform3D.IDENTITY, null, [_leds]))
			var pts := []
			for k in 26: pts.append(_flight(i, k / 25.0))
			_trails.append(trail(pts, 2.4, tone, 0.45))
		for i in 6:   # zarcillos por la mesa
			var pts := []
			var side := (i - 2.5) * 0.42
			for k in 30:
				var u := k / 29.0
				pts.append(_path(0.12 + 0.80 * u, 2.0 + 3.0 * sin(u * 7.0 + i), side * 62 * sin(u * PI) + 6.0 * sin(u * 11.0 + i * 2.0)))
			_vines.append(trail(pts, 1.5, tone, 1.2))
		_halo = f.halo(spot(0, 0, 2), 110, tone, 0.0)
		_spark = sparks(240, _end + Vector3(0, 5, 0) * S, {"until": 0.24, "life": 0.55, "reach": 110.0, "spread": 1.0, "tone": tone, "power": 1.1})
		_pollen = cubes(RISE, 80, shades(tone), {"shape": Vector3(24, 34, 70), "on": 0.0}, spot(0, 0, 4))


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.35, -13.0], [0.62, 3.0], [0.20, 15.0]])


	func _build_heart(n: Node3D) -> void:
		var stem := f.metal(Color(0.16, 0.34, 0.20), 0.34, 0.4, 0.75)
		f.add(f.tube(15, 9, 9, 24), stem, Transform3D(Basis.IDENTITY, Vector3(0, 4, 0) * S), n)
		f.add(f.ring(11, 1.8, 28), steel(), Transform3D(Basis.IDENTITY, Vector3(0, 9, 0) * S), n)
		f.add(ball(8.0, 24), f.slot(0), Transform3D(Basis.from_scale(Vector3(1, 0.75, 1)), Vector3(0, 12, 0) * S), n, false)
		for k in 14:   # estambres
			var a := k * TAU / 14
			var out := Vector3(cos(a), 1.7, sin(a)).normalized()
			f.rod((Vector3(0, 11, 0) + out * 6) * S, (Vector3(0, 11, 0) + out * 17) * S, 0.7, chrome(), n)
			f.add(ball(1.5, 10), f.slot(0), Transform3D(Basis.IDENTITY, (Vector3(0, 11, 0) + out * 17.5) * S), n, false)
		for k in 6:   # sepalos
			var turn := Basis(Vector3.UP, k * TAU / 6 + 0.26)
			f.add(f.prism(PackedVector2Array([Vector2(-6, 8), Vector2(6, 8), Vector2(7, 24), Vector2(0, 46), Vector2(-7, 24)]), 0, 2.6, 1.0, true), stem, Transform3D(turn * Basis(Vector3.RIGHT, 0.06), Vector3.ZERO), n)
			f.add(f.prism(PackedVector2Array([Vector2(-0.6, 10), Vector2(0.6, 10), Vector2(0.3, 40), Vector2(-0.3, 40)]), 2, 3.3, 0.1, true), f.slot(0), Transform3D(turn * Basis(Vector3.RIGHT, 0.06), Vector3.ZERO), n, false)


	## Petalo hacia +Z desde su bisagra: tres planos, para que haga curva, con el filo de luz.
	func _build_petal(n: Node3D, long: float, wide: float, skin: Material) -> void:
		var fix := Transform3D(Basis.IDENTITY, Vector3(0, 0, -long * 0.52) * S)
		var move := Transform3D(Basis(Vector3.RIGHT, 0.36), Vector3(0, 0, long * 0.52) * S) * fix
		for s: float in [-1.0, 1.0]:
			var tilt := Transform3D(Basis(Vector3.BACK, s * 0.46), Vector3.ZERO)
			var low := PackedVector2Array([Vector2(0, 0), Vector2(s * wide * 0.42, 0), Vector2(s * wide, long * 0.53), Vector2(0, long * 0.53)])
			var tip := PackedVector2Array([Vector2(0, long * 0.52), Vector2(s * wide * 0.98, long * 0.52), Vector2(s * wide * 0.62, long * 0.80), Vector2(0, long)])
			f.add(f.prism(low, -0.8, 0.8, 0.5, true), skin, tilt, n)
			f.add(f.prism(tip, -0.8, 0.8, 0.5, true), skin, move * tilt, n)
			f.add(f.prism(PackedVector2Array([Vector2(s * wide * 0.36, 0), Vector2(s * (wide * 0.42 + 0.7), 0), Vector2(s * (wide + 0.7), long * 0.53), Vector2(s * wide * 0.92, long * 0.53)]), -0.5, 1.4, 0.4, true), chrome(), tilt, n)
			f.add(f.prism(PackedVector2Array([Vector2(s * wide * 0.90, long * 0.52), Vector2(s * (wide * 0.98 + 0.7), long * 0.52), Vector2(s * (wide * 0.62 + 0.7), long * 0.80), Vector2(0, long + 2.0), Vector2(0, long - 1.0), Vector2(s * wide * 0.56, long * 0.79)]), -0.5, 1.4, 0.4, true), chrome(), move * tilt, n)
			for k in 3: f.add(f.box(0.5, 1.2, wide * 0.8, 0.1), dark(), tilt * Transform3D(Basis(Vector3.UP, s * 0.75), Vector3(s * wide * 0.40, 0.9, long * (0.18 + 0.13 * k)) * S), n)
		f.add(f.box(0.9, 1.4, long * 0.48, 0.2), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 0.6, long * 0.27) * S), n, false)
		f.add(f.box(0.7, 1.4, long * 0.30, 0.2), f.slot(0), move * Transform3D(Basis.IDENTITY, Vector3(0, 0.6, long * 0.68) * S), n, false)


	## Vuelo del petalo `i`: 0 en la flor, 0.75 en el rival, 1 mas alla.
	func _flight(i: int, u: float) -> Vector3:
		var a := i * TAU / MANY
		var from := spot(cos(a) * 26, sin(a) * 26, 26)
		var side := (i % 2 * 2 - 1.0) * (22 + 7 * (i % 4))
		var over := Vector3((i - 3.5) * 4.5, 0, (i % 3 - 1.0) * 15) * S
		var goal := _end + Vector3(0, 5, 0) * S + over
		var past := goal + Vector3(_way.x, 0.35, _way.y) * 58 * S
		var bend := from.lerp(goal, 0.5) + (Vector3(_way.orthogonal().x, 0, _way.orthogonal().y) * side + Vector3(0, 42, 0)) * S
		if u < 0.75: return from.bezier_interpolate(bend, bend.lerp(goal, 0.6), goal, u / 0.75)
		return goal.lerp(past, (u - 0.75) / 0.25)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.55, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.03, 0.24, 0.4) * (1.0 - smoothstep(1.36, 1.62, t)) * left
		var open := land(t, 0.20, 0.44, 0.8) * (1.0 - smoothstep(1.12, 1.40, t))
		_heart.transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(up, 0.01)), spot(0, 0, 1))
		_heart.visible = up > 0.02
		for i in MANY:
			var a := i * TAU / MANY
			var go := clampf((t - 0.46 - i * 0.022) / 0.34, 0.0, 1.0)
			var turn := Basis(Vector3.UP, PI / 2 - a + 0.5 * (1.0 - open))
			var docked := Transform3D((turn * Basis(Vector3.RIGHT, lerpf(-1.42, -0.20, open))).scaled_local(Vector3.ONE * maxf(up, 0.01)), spot(cos(a) * 8, sin(a) * 8, lerpf(0, 9, up)))
			if go <= 0.0:
				_petals[i].transform = docked
				_petals[i].visible = up > 0.02 and t < 1.0
			else:
				var here := _flight(i, go)
				var spin := Basis(Vector3(_way.x, 0, _way.y), 0.45 * (i % 2 * 2 - 1.0)) * Basis(Vector3.UP, go * 15.0 + i)
				_petals[i].transform = Transform3D(spin.scaled_local(Vector3.ONE), here - spin * Vector3(0, 0, 17 * S))
				_petals[i].visible = go < 1.0 and left > 0.5
				if go > 0.86: _petals[i].scale = Vector3.ONE * maxf((1.0 - go) / 0.14, 0.01)
			tune(_trails[i], {"head": go * 1.45, "power": 1.0 * left if go > 0.0 and go < 1.0 else 0.0})
			var b := a + TAU / MANY / 2
			_inner[i].transform = Transform3D((Basis(Vector3.UP, PI / 2 - b) * Basis(Vector3.RIGHT, lerpf(-1.50, -0.62, open))).scaled_local(Vector3.ONE * maxf(up, 0.01)), spot(cos(b) * 5, sin(b) * 5, lerpf(0, 11, up)))
			_inner[i].visible = up > 0.02
		for i in _vines.size(): tune(_vines[i], {"head": smoothstep(0.24, 0.62, t) * 1.0 + 1.2 * smoothstep(0.95, 1.3, t), "power": 0.55 * swell(t, 0.24, 0.34, 1.1, 1.3) * left})
		Forge.dial(_halo, 0.10 * open * up)
		_leds.set_shader_parameter("power", 0.7 + 1.0 * open)
		tune(_spark, {"t": t - HIT})
		tune(_pollen, {"t": now, "on": 0.8 * open * up})
		if not _parts.is_empty(): _scatter(t - HIT - BREAKS if struck else -1.0, 24.0, 26.0)
		_shine.light_energy = 0.12 * swell(t, HIT - 0.05, HIT, 0.95, 1.2) * _alive()
		_white.light_energy = 0.85 * up


## Semilla: una vaina la lanza a la carta del rival, echa raices y un arbol de acero la revienta.
class Seed extends Base.Arm:
	const HIT := 0.66
	const ENDS := 2.05
	const BREAKS := 0.24
	const ROOTS := "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;" + """
uniform float open = 0.0;
uniform float power = 1.0;
uniform float t = 0.0;
uniform vec3 tone : source_color;
float h(float p) { return fract(sin(p * 91.7) * 43758.5453); }
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float a = atan(q.y, q.x) / 6.2832 + 0.5;
	float best = 9.0;
	for (int k = 0; k < 15; k++) {
		float id = float(k);
		float way = (id + 0.7 * h(id + 1.0)) / 15.0;
		float long = (0.40 + 0.60 * h(id + 2.0)) * open;
		float bend = 0.040 * sin(r * 11.0 + id * 2.0) + 0.020 * sin(r * 27.0 + id * 5.0) + 0.08 * (h(id + 3.0) - 0.5) * r;
		float d = abs(fract(a - way - bend + 0.5) - 0.5) * 6.2832 * r;
		float wide = 0.050 * (1.0 - r / max(long, 0.01)) + 0.004;
		if (r < long) best = min(best, d / wide);
	}
	float body = smoothstep(1.0, 0.85, best);
	float round_ = sqrt(clamp(1.0 - best * best, 0.0, 1.0));
	float sap = smoothstep(0.32, 0.05, best) * (0.6 + 0.4 * sin(r * 26.0 - t * 16.0));
	ALBEDO = mix(vec3(0.05, 0.04, 0.02), vec3(0.42, 0.32, 0.18), round_) * (0.4 + 0.6 * round_) + tone * sap * 1.1;
	ALPHA = body * power;
}
"""
	## Hojas de luz: brotan en la copa, y al final se sueltan y caen girando.
	const LEAVES := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float grown = 0.0;
uniform float fall = 0.0;
uniform float t = 0.0;
uniform float wide = 58.0;
uniform vec3 tone : source_color;
varying float lit;
varying vec2 at;
varying float tint;
vec3 turn(vec3 v, float a, float b) { v.xz = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * v.xz; v.yz = mat2(vec2(cos(b), sin(b)), vec2(-sin(b), cos(b))) * v.yz; return v; }
void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	float a = r.x * 6.2832;
	float w = sqrt(mix(0.10, 1.0, r.y));
	vec3 p = vec3(cos(a) * w * wide, 66.0 + 34.0 * sqrt(max(1.0 - w * w, 0.0)) + 10.0 * (r.z - 0.5), sin(a) * w * wide);
	float on = smoothstep(r.w * 0.6, r.w * 0.6 + 0.4, grown);
	float drop = clamp(fall * 1.5 - r.z * 0.5, 0.0, 1.0);
	p = mix(vec3(0.0, 56.0, 0.0), p, 0.35 + 0.65 * on);
	p += vec3(cos(a) * 34.0, -70.0 * drop, sin(a) * 34.0) * drop + vec3(sin(t * 5.0 + r.x * 20.0) * 8.0 * drop, 0.0, 0.0);
	float size = on * (1.0 - smoothstep(0.7, 1.0, drop)) * (0.75 + 0.6 * r.z);
	float face_ = r.w * 6.2832;
	vec3 n = turn(vec3(0.0, 1.0, 0.0), face_ + drop * 6.0, 0.9 * (r.z - 0.5) + drop * 5.0);
	at = VERTEX.xz * vec2(28.0, 12.0);
	tint = r.w;
	VERTEX = turn(VERTEX, face_ + drop * 6.0, 0.9 * (r.z - 0.5) + drop * 5.0) * size * 1.25 + p * 0.01;
	lit = clamp(0.25 + 0.55 * n.y * (0.5 + 0.5 * r.z) + 0.5 * n.z + 0.25 * (p.y - 66.0) / 40.0, 0.0, 1.0);
}
void fragment() {
	float vein = smoothstep(0.10, 0.02, abs(at.x)) + 0.5 * smoothstep(0.16, 0.05, abs(fract(abs(at.x) * 1.6 - at.y * 1.3) - 0.5));
	vec3 c = mix(vec3(0.015, 0.085, 0.025), vec3(0.26, 0.62, 0.12), pow(lit, 1.4)) * (0.45 + 0.9 * COLOR.r + 0.6 * tint);
	ALBEDO = c + tone * vein * (0.10 + 0.30 * lit);
}
"""
	var _pod: Node3D
	var _petals := []
	var _seed: Node3D
	var _wake: MeshInstance3D
	var _path_ := []
	var _roots: MeshInstance3D
	var _trunk: Node3D
	var _limbs := []                   # [nudo, cuando brota]
	var _crown: MultiMeshInstance3D
	var _leds: ShaderMaterial
	var _spark: MultiMeshInstance3D
	var _rubble: MultiMeshInstance3D
	var _spores: MultiMeshInstance3D
	var _wave: MeshInstance3D
	var _halo: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.55, 1.0, 0.22)))
		_leds = f.lamp_paint(tone.lerp(Color.WHITE, 0.15), 1.0)
		_pod = f.model(["k32 pod seed"], _build_pod, Transform3D.IDENTITY, null, [_leds])
		for i in 6: _petals.append(f.model(["k32 petal"], _build_petal, Transform3D.IDENTITY, _pod, [_leds]))
		_seed = f.model(["k32 seed"], _build_seed, Transform3D.IDENTITY, null, [_leds])
		_path_ = arc(spot(0, 0, 40), _end + Vector3(0, 6, 0) * S, 92.0, 50)
		_wake = trail(_path_, 2.6, tone, 0.4)
		_roots = _floor(Vector2(150, 150), ROOTS, {"tone": tone}, 2.2)
		_trunk = f.model(["k32 trunk"], _build_trunk, Transform3D.IDENTITY, null, [_leds])
		for i in 7:
			var a := i * TAU / 7 + 0.3
			var out := Vector3(cos(a), 0.62 + 0.22 * (i % 2), sin(a)).normalized()
			_limbs.append([f.model(["k32 branch", i % 2], _build_branch.bind(i % 2), Transform3D(Forge.span(Vector3.ZERO, out).basis, Vector3(0, 44 + 5 * (i % 3), 0) * S), _trunk, [_leds]), 0.10 + 0.03 * i])
		var leaf := f.prism(PackedVector2Array([Vector2(0, -7), Vector2(3.6, -2), Vector2(2.6, 4), Vector2(0, 8), Vector2(-2.6, 4), Vector2(-3.6, -2)]), -0.2, 0.2, 0.1, true)
		_crown = _swarm(leaf, 120, f.paint(LEAVES, {"tone": tone}), shades(Color(0.3, 0.3, 0.3)), [], null, Forge.place(goal.x, goal.y))
		_spark = sparks(200, _end + Vector3(0, 8, 0) * S, {"until": 0.12, "life": 0.6, "reach": 130.0, "spread": 1.0, "tone": tone, "power": 1.7})
		_rubble = _chunks(f.box(6.0, 5.0, 5.0, 1.2), 80, {"size": 1.0, "spin": 8.0, "deep": Color(0.10, 0.08, 0.05), "bright": Color(0.52, 0.44, 0.30)})
		_spores = cubes(RISE, 90, shades(tone), {"shape": Vector3(40, 48, 120), "on": 0.0}, Forge.place(goal.x, goal.y, 2))
		_wave = f.add(f.ring(30, 1.5), f.ray_paint(tone.lerp(Color.WHITE, 0.35)), Transform3D.IDENTITY, null, false)
		_halo = f.halo(Vector3.ZERO, 70, tone, 0.0)


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.5, 1.0], [1.6, 0.0], [2.7, -1.0]])


	func _bark() -> ShaderMaterial: return f.metal(Color(0.40, 0.31, 0.20), 0.46, 0.9, 0.55)


	func _build_pod(n: Node3D) -> void:
		f.add(f.tube(20, 12, 10, 10), _bark(), Transform3D(Basis.IDENTITY, Vector3(0, 5, 0) * S), n)
		f.add(f.ring(13.5, 1.0, 30), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 9.6, 0) * S), n, false)
		for k in 8:
			var a := k * TAU / 8 + 0.2
			var out := Vector3(cos(a), -0.05, sin(a))
			f.add(f.tube(3.6, 0.6, 24, 8), _bark(), Transform3D(Forge.span(Vector3.ZERO, out).basis, (out * 25 + Vector3(0, 3, 0)) * S), n)


	## Sale de la base hacia +Z y sube (Y).
	func _build_petal(n: Node3D) -> void:
		var green := f.metal(Color(0.24, 0.42, 0.20), 0.30, 0.8, 0.9)
		var deep := f.metal(Color(0.12, 0.20, 0.12), 0.40, 0.7, 0.8)
		f.add(f.prism(PackedVector2Array([Vector2(-6, 0), Vector2(6, 0), Vector2(11, 12), Vector2(9.5, 21), Vector2(-9.5, 21), Vector2(-11, 12)]), -1.6, 3.4, 4.2, true), green, Transform3D.IDENTITY, n)
		var fold := Transform3D(Basis(Vector3.RIGHT, -0.42), Vector3(0, 0.4, 19) * S)
		f.add(f.prism(PackedVector2Array([Vector2(-9.0, 0), Vector2(9.0, 0), Vector2(7.0, 11), Vector2(0, 25), Vector2(-7.0, 11)]), -1.4, 2.8, 3.6, true), green, fold, n)
		f.add(f.prism(PackedVector2Array([Vector2(-12.6, 11), Vector2(12.6, 11), Vector2(10.4, 22), Vector2(-10.4, 22)]), -2.6, -0.6, 0.6, true), deep, Transform3D.IDENTITY, n)
		f.add(f.prism(PackedVector2Array([Vector2(-0.6, 3), Vector2(0.6, 3), Vector2(0.4, 19), Vector2(-0.4, 19)]), 3.0, 3.9, 0.1, true), f.slot(0), Transform3D.IDENTITY, n, false)
		f.add(f.prism(PackedVector2Array([Vector2(-0.5, 1), Vector2(0.5, 1), Vector2(0, 20)]), 2.4, 3.3, 0.1, true), f.slot(0), fold, n, false)
		for s: float in [-1.0, 1.0]:
			for k in 3:
				var out := Vector3(s, 0.1, 0.55).normalized()
				f.add(f.tube(1.3, 0.1, 8, 6), chrome(), Transform3D(Forge.span(Vector3.ZERO, out).basis, (Vector3(s * [9.5, 10.4, 8.4][k], 0, [8, 15, 22][k]) + out * 3) * S), n)


	func _build_seed(n: Node3D) -> void:
		f.add(ball(1.0, 24), _bark(), Transform3D(Basis.from_scale(Vector3(7.5, 7.5, 11)), Vector3.ZERO), n)
		for k in 5:
			var a := k * TAU / 5
			f.add(f.box(1.3, 1.6, 17, 0.4), f.slot(0), Transform3D(Basis(Vector3.BACK, a), Basis(Vector3.BACK, a) * Vector3(0, 6.9, 0) * S), n, false)
		for s: float in [-1.0, 1.0]: f.add(f.tube(2.6, 0.2, 9, 8), chrome(), Transform3D(Basis(Vector3.RIGHT, s * PI / 2), Vector3(0, 0, s * 13) * S), n)


	func _build_trunk(n: Node3D) -> void:
		for k in 6:
			var g := k * TAU / 6
			var points := []
			for i in 13:
				var u := i / 12.0
				points.append(Vector3(cos(g + u * 2.4) * lerpf(13, 4.4, pow(u, 0.6)), u * 56, sin(g + u * 2.4) * lerpf(13, 4.4, pow(u, 0.6))) * S)
			f.add(Forge.hose(points, 4.6, 8), _bark(), Transform3D.IDENTITY, n)
			if k % 2 == 0:
				var lit := points.map(func(p: Vector3) -> Vector3: return p + Vector3(p.x, 0, p.z).normalized() * 4.2 * S)
				f.add(Forge.hose(lit, 0.8, 6), f.slot(0), Transform3D.IDENTITY, n, false)


	## Rama por +Y, con dos ramitas.
	func _build_branch(n: Node3D, kind: int) -> void:
		var points := []
		for i in 9:
			var u := i / 8.0
			points.append(Vector3(6.0 * sin(u * 3.0) * (1 - kind * 2), u * 50, 4.0 * sin(u * 4.0)) * S)
		for i in 8:
			var thick := lerpf(4.0, 1.0, i / 8.0)
			f.add(f.tube(thick, thick * 0.88, points[i].distance_to(points[i + 1]) / S + 1.0, 10), _bark(), Transform3D(Forge.span(points[i], points[i + 1]).basis, (points[i] + points[i + 1]) / 2.0), n)
		f.add(Forge.hose(points.map(func(p: Vector3) -> Vector3: return p + Vector3(0, 0, -2.4) * S), 0.6, 6), f.slot(0), Transform3D.IDENTITY, n, false)
		for q: Array in [[4, 0.9], [6, -0.8]]:
			var from: Vector3 = points[q[0]]
			var way := Vector3(sin(q[1]), cos(q[1]), 0.25 * q[1]).normalized()
			f.add(f.tube(1.7, 0.4, 22, 8), _bark(), Transform3D(Forge.span(Vector3.ZERO, way).basis, from + way * 11 * S), n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.72, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.03, 0.26, 0.5) * (1.0 - smoothstep(0.90, 1.18, t)) * left
		var shot := swell(t, 0.34, 0.38, 0.42, 0.58)
		_pod.transform = Transform3D(_ahead().scaled_local(Vector3.ONE * maxf(up * 1.1, 0.01)), spot(0, 0, 0))
		_pod.visible = up > 0.02
		var bloom := smoothstep(0.22, 0.38, t)
		for i in 6: _petals[i].transform = Transform3D(Basis(Vector3.UP, i * TAU / 6) * Basis(Vector3.RIGHT, lerpf(-1.62, -0.92, bloom) + 0.40 * shot), Basis(Vector3.UP, i * TAU / 6) * Vector3(0, 9, 9) * S)
		var go := clampf((t - 0.36) / (HIT - 0.36), 0.0, 1.0)
		var i_ := go * (_path_.size() - 1)
		var here: Vector3 = _path_[int(i_)].lerp(_path_[mini(int(i_) + 1, _path_.size() - 1)], i_ - int(i_))
		if go <= 0.0: here = spot(0, 0, lerpf(8, 40, smoothstep(0.22, 0.36, t)))
		var gone := smoothstep(HIT + 0.10, HIT + BREAKS, t)
		_seed.transform = Transform3D((_ahead() * Basis(Vector3.RIGHT, 9.0 * go)).scaled_local(Vector3.ONE * maxf(1.15 * smoothstep(0.12, 0.3, t) * (1.0 - gone) * (left if t < HIT else _alive()), 0.01)), here)
		_seed.visible = t > 0.14 and gone < 1.0
		tune(_wake, {"head": go, "power": 1.1 * swell(t, 0.36, 0.42, HIT, HIT + 0.14) * left})
		_halo.position = here
		Forge.dial(_halo, 0.34 * swell(t, 0.24, 0.40, HIT + 0.1, HIT + 0.3) * left)
		var alive := _alive() * (1.0 if struck and not held and _end.y <= 0.0 else 0.0)
		var fade := 1.0 - smoothstep(1.42, 1.72, t)
		tune(_roots, {"open": smoothstep(HIT, HIT + 0.26, t) * alive, "t": now, "power": fade})
		_roots.visible = alive > 0.0 and t > HIT
		var grow := land(t, HIT + BREAKS - 0.05, HIT + BREAKS + 0.20, 0.8) * alive
		var shrink := 1.0 - smoothstep(1.46, 1.78, t)
		_trunk.transform = Transform3D(Basis(Vector3.UP, 0.5 * (1.0 - grow)).scaled(Vector3(lerpf(0.3, 1.0, grow) * shrink, maxf(grow * shrink, 0.01), lerpf(0.3, 1.0, grow) * shrink)), Forge.place(_ground.x, _ground.y, 0))
		_trunk.visible = grow > 0.02 and shrink > 0.02
		for q: Array in _limbs:
			var out := land(t, HIT + BREAKS + q[1] - 0.04, HIT + BREAKS + q[1] + 0.16, 0.6)
			var node: Node3D = q[0]
			node.basis = node.basis.orthonormalized().scaled_local(Vector3.ONE * maxf(out, 0.01))
		tune(_crown, {"grown": smoothstep(HIT + BREAKS + 0.10, HIT + BREAKS + 0.40, t) * alive, "fall": smoothstep(1.34, 1.86, t), "t": now})
		_crown.visible = alive > 0.0 and t > HIT + BREAKS
		tune(_spark, {"t": t - HIT - BREAKS if alive > 0.0 else t - HIT})
		tune(_rubble, {"t": t - HIT - BREAKS + 0.03 if alive > 0.0 else -1.0})
		tune(_spores, {"t": now, "on": swell(t, HIT + BREAKS, 1.1, 1.4, 1.7) * alive})
		_ripple(_wave, (t - HIT - BREAKS) / 0.36, 0.6, 2.3, 1.4 * alive)
		if not _parts.is_empty(): _scatter(t - HIT - BREAKS if struck else -1.0, 46.0, 40.0)
		_leds.set_shader_parameter("power", 0.4 + 0.5 * smoothstep(0.2, 0.5, t))
		_shine.light_energy = 0.26 * swell(t, HIT, HIT + 0.1, 1.4, 1.7) * alive
		_white.light_energy = 1.2 * maxf(up, grow * shrink)


## Planta carnivora: su tallo corre por la mesa, dos hojas con puas se alzan a los lados de la carta y
## se cierran de golpe; la mastica y la digiere.
class Trap extends Base.Tool:
	const HIT := 0.72
	const ENDS := 2.05
	const BREAKS := 0.0
	const HALF := Vector3(45, 33, 46)  # media cupula cerrada: ancho, alto, fondo
	const GROWN := "varying float along;\nuniform float grown = 1.0;\n"
	var _lobes := []
	var _vines := []
	var _leaves := []
	var _leds: ShaderMaterial
	var _guts: ShaderMaterial
	var _hole: MeshInstance3D
	var _soil: MultiMeshInstance3D
	var _drool: MultiMeshInstance3D
	var _light: MultiMeshInstance3D
	var _spore: MultiMeshInstance3D
	var _dust: MultiMeshInstance3D
	var _halo: MeshInstance3D
	var _wave: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.62, 1.0, 0.16)))
		_leds = f.lamp_paint(tone, 1.0)
		_guts = f.lamp_paint(Color(1.0, 0.22, 0.34), 0.7)
		for s: float in [-1.0, 1.0]:
			_lobes.append([f.model(["k33 lobe"], _build_lobe, Transform3D.IDENTITY, null, [_leds, _guts]), s])
		# Tres tallos trenzados de una carta a la otra.
		for i in 3:
			var pts := []
			for k in 49:
				var u := k / 48.0
				var wrap := u * 9.0 + i * TAU / 3
				var thick := 1.0 - 0.5 * absf(u - 0.5)
				pts.append(_path(u * 0.74, 5.0 + 5.0 * sin(wrap) + 10.0 * sin(u * PI), 6.5 * cos(wrap) * thick + 15.0 * sin(u * TAU)))
			var paint := f.paint(Forge.METAL.replace("varying vec3 at;", "varying vec3 at;\n" + GROWN).replace("void vertex() {", "void vertex() { along = UV.x; VERTEX -= NORMAL * 0.034 * smoothstep(0.10, 0.0, grown - UV.x);").replace("void fragment() {", "void fragment() { if (along > grown) discard;"), {"tone": [Color(0.16, 0.36, 0.12), Color(0.24, 0.46, 0.14), Color(0.13, 0.28, 0.12)][i], "rough": 0.42, "wear": 0.8, "metal": 0.35})
			_vines.append(f.add(Forge.hose(pts, 4.2 - 0.5 * i, 12), paint, Transform3D.IDENTITY))
		for k in 6:
			var u := 0.10 + k * 0.105
			var s := -1.0 if k % 2 == 0 else 1.0
			_leaves.append([f.model(["k33 leaf", k % 2], _build_leaf.bind(k % 2), Transform3D.IDENTITY, null, [_leds]), u, s])
		_hole = _floor(Vector2(150, 150), Base.CRACKS, {"tone": tone})
		var soil := {"spin": 8.0, "deep": Color(0.09, 0.08, 0.06), "bright": Color(0.42, 0.36, 0.26), "size": 0.8}
		_soil = _chunks(f.box(5.2, 4.6, 4.4, 1.0), 60, soil)
		_drool = _chunks(ball(2.0, 10), 46, {"size": 0.7, "deep": Color(0.30, 0.62, 0.05), "bright": Color(0.86, 1.0, 0.45)})
		_light = cubes(RISE, 110, shades(tone), {"shape": Vector3(30, 10, 100), "on": 0.0}, Forge.place(goal.x, goal.y, 34))
		_spore = smoke(46, _end + Vector3(0, 34, 0) * S, {"tone": tone.lerp(Color(0.5, 0.5, 0.4), 0.45), "ring": 16.0, "until": 0.4, "life": 0.9, "climb": 46.0, "drift": 30.0, "size": 30.0, "power": 0.26})
		_dust = smoke(44, _end + Vector3(0, 3, 0) * S, {"tone": Color(0.42, 0.40, 0.32), "ring": 40.0, "until": 0.2, "life": 0.7, "climb": 12.0, "drift": 40.0, "size": 32.0, "power": 0.26})
		_halo = f.halo(_end + Vector3(0, 26, 0) * S, 170, tone, 0.0)
		_wave = f.add(f.ring(30, 1.4), f.ray_paint(tone.lerp(Color.WHITE, 0.3)), Transform3D.IDENTITY, null, false)


	## Punto de la media cupula: `u` -1..1 a lo ancho, `v` 0 (bisagra) a 1 (la junta).
	static func _dome(u: float, v: float, k := 1.0) -> Vector3:
		var a := u * PI / 2 * 0.985
		var b := v * PI / 2
		return Vector3(HALF.x * k * sin(a), HALF.y * k * sin(b) * cos(a), -HALF.z * (1.0 - cos(b) * cos(a)) + HALF.z * (1.0 - k) * -0.6)


	## Hoja: la bisagra en el origen, por X; cerrada, llega a z = -HALF.z.
	func _build_lobe(n: Node3D) -> void:
		var out_ := f.metal(Color(0.20, 0.32, 0.10), 0.44, 1.0, 0.35)
		var in_ := f.metal(Color(0.62, 0.05, 0.12), 0.34, 0.8, 0.25)
		for side: float in [1.0, -1.0]:
			var tool := Forge._start()
			var k := 1.0 if side > 0.0 else 0.93
			for i in 15:
				for j in 25:
					var u := lerpf(-1.0, 1.0, j / 24.0)
					var v := i / 14.0
					var p := _dome(u, v, k)
					var a := _dome(minf(u + 0.02, 1.0), v, k) - _dome(maxf(u - 0.02, -1.0), v, k)
					var b := _dome(u, minf(v + 0.02, 1.0), k) - _dome(u, maxf(v - 0.02, 0.0), k)
					var w := a.cross(b)
					if w.length() < 0.0001: w = Vector3(signf(u), 0, 0)
					w = w.normalized()
					var from := p - Vector3(0, 0, -HALF.z)
					if w.dot(from) < 0.0: w = -w
					tool.set_uv(Vector2(j / 24.0, v))
					tool.set_normal(w * side)
					tool.add_vertex(p * S)
			for i in 14:
				for j in 24:
					var q := i * 25 + j
					var list := [q, q + 1, q + 26, q, q + 26, q + 25] if side < 0.0 else [q, q + 26, q + 1, q, q + 25, q + 26]
					for m: int in list: tool.add_index(m)
			f.add(tool.commit(), out_ if side > 0.0 else in_, Transform3D.IDENTITY, n)
		var lip := []
		for j in 33: lip.append(_dome(lerpf(-1.0, 1.0, j / 32.0), 1.0, 0.985) * S)
		f.add(Forge.hose(lip, 3.2, 12), f.metal(Color(0.56, 0.10, 0.20), 0.36, 0.6, 0.35), Transform3D.IDENTITY, n)
		for j in 5:   # nervios por fuera: salen juntos del tallo, se abren y se ramifican
			var u := lerpf(-0.80, 0.80, j / 4.0)
			var pts := []
			for i in 14: pts.append(_dome(u * lerpf(0.25, 1.0, pow(i / 13.0, 0.7)), lerpf(0.02, 0.86, i / 13.0), 1.010) * S)
			f.add(Forge.hose(pts, 0.75, 8), f.slot(0), Transform3D.IDENTITY, n, false)
			for w: float in [-1.0, 1.0]:
				var twig := []
				for i in 7: twig.append(_dome(clampf(u * 0.86 + w * 0.20 * i / 6.0, -0.97, 0.97), lerpf(0.42, 0.80, i / 6.0), 1.010) * S)
				f.add(Forge.hose(twig, 0.5, 8), f.slot(0), Transform3D.IDENTITY, n, false)
		var plum := f.metal(Color(0.40, 0.09, 0.18), 0.44, 0.9, 0.35)
		for j in 11:   # manchas granates junto al labio y verrugas
			var u := lerpf(-0.80, 0.80, j / 10.0)
			f.add(ball(1.0, 14), plum, Transform3D(Basis.from_scale(Vector3(4.6, 3.4, 3.4)), _dome(u, 0.90, 0.985) * S), n)
			f.add(ball(1.0, 12), out_, Transform3D(Basis.from_scale(Vector3.ONE * (1.6 + 0.8 * (j % 3))), _dome(lerpf(-0.6, 0.6, fposmod(j * 0.37, 1.0)), 0.2 + 0.45 * fposmod(j * 0.61, 1.0), 0.995) * S), n)
		for j in 13:   # puas de la junta: curvadas hacia la otra hoja
			var u := lerpf(-0.86, 0.86, j / 12.0)
			var p := _dome(u, 1.0, 1.0)
			var way := Vector3(u * 0.35, 0.42, -1.0).normalized()
			f.add(f.tube(2.5, 0.2, 21 - 7 * absf(u), 8), f.metal(Color(0.92, 0.90, 0.66), 0.30, 0.4, 0.3), Transform3D(Forge.span(Vector3.ZERO, way).basis, (p + way * 8.5) * S), n)
		for j in 9:   # glandulas por dentro
			var g := _dome(lerpf(-0.6, 0.6, (j % 3) / 2.0), 0.35 + 0.2 * (j / 3), 0.90)
			f.add(ball(2.2, 12), f.slot(1), Transform3D(Basis.IDENTITY, g * S), n, false)


	func _build_leaf(n: Node3D, kind: int) -> void:
		var paint := f.metal([Color(0.26, 0.54, 0.16), Color(0.18, 0.40, 0.14)][kind], 0.40, 0.7, 0.3)
		for s: float in [-1.0, 1.0]:
			f.add(f.prism(half([[0, 0], [6, 6], [9.4, 15], [5.6, 25], [0, 34]], s), -0.8, 0.8, 0.6, true), paint, Transform3D(Basis(Vector3.BACK, s * 0.36), Vector3.ZERO), n)
		f.add(f.prism(poly([[-0.6, 0], [0.6, 0], [0.2, 31]]), 0.3, 1.3, 0.1, true), f.slot(0), Transform3D.IDENTITY, n, false)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		var ground := 1.0 if _end.y <= 0.0 else 0.0
		var grow := smoothstep(0.06, 0.48, t) * (1.0 - smoothstep(1.42, 1.78, t))
		for v: MeshInstance3D in _vines:
			tune(v, {"grown": grow * 1.12})
			v.visible = grow > 0.01 and left > 0.05
		for one: Array in _leaves:
			var u: float = one[1]
			var pop := land(t, 0.08 + u * 0.5, 0.26 + u * 0.5, 1.2) * (1.0 - smoothstep(1.36 + 0.2 * (1.0 - u), 1.54 + 0.2 * (1.0 - u), t)) * left
			var sway: float = one[2] * (1.05 + 0.08 * sin(now * 5.0 + u * 9.0))
			one[0].transform = Transform3D((_ahead() * Basis(Vector3.UP, sway) * Basis(Vector3.RIGHT, -0.36)).scaled_local(Vector3.ONE * maxf(pop, 0.01)), _path(u, 10.0 + 7.0 * sin(u / 0.74 * PI), 15.0 * sin(u / 0.74 * TAU)))
			one[0].visible = pop > 0.03
		# Hojas: bajo la mesa, se alzan abiertas, y el cierre.
		var rise := smoothstep(0.34, 0.56, t)
		var shut := pow(clampf((t - (HIT - 0.10)) / 0.10, 0.0, 1.0), 2.0) if struck or t < HIT else 1.0
		var chew := swell(t, 0.90, 0.95, 0.97, 1.04) + swell(t, 1.08, 1.13, 1.15, 1.22)
		var away := smoothstep(1.36, 1.68, t)
		var show_ := (left if t < HIT else _alive())
		for one: Array in _lobes:
			var s: float = one[1]
			var open := lerpf(2.7, 1.02, rise) + 0.10 * swell(t, 0.52, 0.60, 0.62, 0.66)
			var angle := lerpf(open, 0.0 if not held else 0.55, shut) + 0.24 * chew
			var hinge := _end * 1.0
			hinge.y = -26.0 * S * (1.0 - rise) - 60.0 * away * S + (_end.y - 20.0 * S if _end.y > 0.0 else 0.0)
			hinge.z += s * HALF.z * facing * S
			var jolt := 1.0 + 0.05 * swell(t, HIT, HIT + 0.02, HIT + 0.03, HIT + 0.12) - 0.05 * chew
			_lobes[0 if s < 0.0 else 1][0].transform = Transform3D((Basis(Vector3.UP, 0.0 if s * facing > 0.0 else PI) * Basis(Vector3.RIGHT, angle)).scaled_local(Vector3(1.0 + 0.05 * chew, jolt, 1.0)), hinge)
			one[0].visible = rise > 0.01 and away < 0.99 and show_ > 0.05
		tune(_hole, {"open": 0.95 * smoothstep(0.30, 0.46, t) * show_, "age": smoothstep(1.3, 1.75, t)})
		_hole.visible = ground > 0.0
		tune(_soil, {"t": t - 0.36})
		tune(_dust, {"t": t - 0.36})
		_drool.position = _end + Vector3(0, 30, 0) * S
		tune(_drool, {"t": t - HIT if t < 0.94 else (t - 0.95 if t < 1.6 else -1.0)})
		tune(_light, {"t": now, "on": 1.4 * swell(t, 0.92, 1.0, 1.24, 1.44) * _alive() * ground})
		tune(_spore, {"t": t - 1.0})
		_ripple(_wave, (t - HIT) / 0.34, 0.9, 2.2, 1.0)
		Forge.dial(_halo, 0.16 * swell(t, 0.92, 1.0, 1.2, 1.4) * _alive() * ground)
		_leds.set_shader_parameter("power", 0.35 + 0.6 * swell(t, 0.86, 0.98, 1.2, 1.4))
		_guts.set_shader_parameter("power", 0.5 + 0.5 * sin(now * 10.0) * 0.5 + 0.3)
		_shine.light_energy = 0.12 * swell(t, 0.9, 1.0, 1.2, 1.45) * _alive()
		_white.light_energy = 1.3 * smoothstep(0.08, 0.3, t) * (1.0 - smoothstep(1.4, 1.7, t))


	func take(_art: Texture2D, _roll: float) -> void: pass
