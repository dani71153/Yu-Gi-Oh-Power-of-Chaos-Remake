extends RefCounted
## Campeones de Kaiba (Pen K34): dragon supremo y fenix esmeralda.

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Body := preload("res://scenes/duel/duel_champions_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## El dragon emperador: despliega las alas, enrosca la cola en el circulo y barre la fila del rival con su aliento.
class Overlord extends Body.Champion:
	const HIT := 0.88
	const ENDS := 2.1
	const BREAKS := 0.03
	const RINGS := 12
	var _wings := []
	var _rings := []
	var _head: Node3D
	var _chin: Node3D
	var _flow
	var _ray := []
	var _scar := []
	var _glow: MeshInstance3D
	var _flames := []
	var _drink: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.46, 0.30, 1.0)))
		_summon(dress, 1.0, Color(1.0, 0.72, 0.22), {}, Color(0.16, 0.12, 0.30))
		_body = _part(["overlord", _m], _build_body)
		for s: float in [-1.0, 1.0]: _wings.append([_part(["overlord wing", s], _build_wing.bind(s), _body), s])
		for i in RINGS: _rings.append(_part(["overlord ring"], _build_ring_))
		_head = _part(["overlord head"], _build_head)
		_chin = _part(["overlord chin"], _build_chin)
		_flow = Base.Flow.new(fireball, 26, tone)
		_ray = [laser(6.0, tone), laser(2.4, tone.lerp(Color.WHITE, 0.75))]
		for i in 2: _scar.append(laser([7.0, 2.6][i], [tone, tone.lerp(Color.WHITE, 0.6)][i]))
		_glow = f.halo(Vector3.ZERO, 90, tone, 0.0)
		_flames = _blaze(14, tone)
		_drink = cubes(GATHER, 90, shades(tone), {"on": 0.0}, spot(0, 0, 60))


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[1.5, 0.0], [0.5, 12.0], [2.4, -9.0]])


	func _skin_1() -> ShaderMaterial: return f.metal(Color(0.12, 0.10, 0.30), 0.26, 0.4, 0.88)
	func _skin_2() -> ShaderMaterial: return f.metal(Color(0.56, 0.52, 0.72), 0.30, 0.25, 0.60)
	func _gold() -> ShaderMaterial: return f.metal(Color(0.95, 0.64, 0.24), 0.24, 0.3, 0.92)


	func _build_body(n: Node3D) -> void:
		_turn(n, [[-26, 10, 9, 10], [-14, 14, 11, 12.6], [0, 15.4, 11, 13.6], [14, 16, 10, 13], [28, 17, 9, 11.4], [38, 13, 8, 8], [46, 8, 6.4, 6], [50, 6, 5, 5]], _skin_1())
		for k in 9:   # placas del vientre
			var w := 10.6 - absf(k - 3) * 0.9
			_plate(n, [[-w, 3.2], [w, 3.2], [w * 0.86, -2.4], [0, -4.6], [-w * 0.86, -2.4]], 1.6, _skin_2(), Vector3(0, 36 - k * 6.4, [8.6, 11.0, 12.2, 12.8, 13.0, 12.8, 12.2, 11.0, 9.6][k]), Basis(Vector3.RIGHT, [-0.3, -0.16, -0.06, 0.0, 0.04, 0.10, 0.16, 0.2, 0.2][k]), 0.8)
		_plate(n, [[0, 7], [4.6, 1], [0, -8], [-4.6, 1]], 1.6, f.slot(1), Vector3(0, 30, 13.4), Basis(Vector3.RIGHT, -0.10), 0.7, false)
		for s: float in [-1.0, 1.0]:
			_blob(n, Vector3(s * 16, 31, 1), Vector3(8.6, 9.4, 8), _skin_1())
			_shell(n, [[-5, 6, 5, 2, 0], [2, 8.6, 6.6, 2, 0.4], [10, 7, 4.6, 1.4, 0.8], [22, 0.4, 0.4, 0.4, 5.0]], s, Vector3(s * 14, 37, 2), 0.36, _skin_2(), _gold(), 0.7)
			# Patas delanteras apoyadas en el circulo, y las de atras.
			_taper(n, [Vector3(s * 18, 26, 4), Vector3(s * 34, 24, 10), Vector3(s * 36, 10, 10), Vector3(s * 31, -4, 8)], 6.0, 3.0, _skin_1(), 18, 0.8)
			_taper(n, [Vector3(s * 11, -14, 4), Vector3(s * 28, -10, 12), Vector3(s * 32, -24, 12), Vector3(s * 25, -36, 8)], 8.6, 3.4, _skin_1(), 18, 0.8)
			for foot: Vector3 in [Vector3(s * 31, -4, 9), Vector3(s * 25, -36, 9)]:
				for k in 4: _taper(n, [foot, foot + Vector3((k - 1.5) * 3, -4, 3), foot + Vector3((k - 1.5) * 5, -8, 3), foot + Vector3((k - 1.5) * 6.4, -13, -1)], 1.9, 0.08, _gold(), 10)
			for k in 4: _taper(n, [Vector3(s * (20 + k * 3.4), 24 - k * 3, 8), Vector3(s * (24 + k * 3.6), 27 - k * 3, 10), Vector3(s * (28 + k * 3.4), 29 - k * 4, 10), Vector3(s * (34 + k * 2.4), 30 - k * 5, 9)], 1.5, 0.08, _gold(), 8)


		# Cola por delante, enroscada hacia el lado contrario al rival.
		var tail := [Vector3(-_m * 6, -24, 20), Vector3(-_m * 46, -52, 36), Vector3(-_m * 92, -40, 32), Vector3(-_m * 88, 4, 16)]
		_taper(n, tail, 9.0, 0.8, _skin_1(), 40, 0.8)
		for k in 12:
			var u := 0.16 + k * 0.066
			var c := curve(tail[0], tail[1], tail[2], tail[3], u)
			var way := (curve(tail[0], tail[1], tail[2], tail[3], u + 0.02) - c).normalized()
			var fat := lerpf(9.0, 0.8, pow(u, 0.8))
			_taper(n, [c + Vector3(0, 0, fat * 0.7), c + Vector3(0, 0, fat * 1.4) - way * 1.5, c + Vector3(0, 0, fat * 1.8) - way * 4, c + Vector3(0, 0, fat * 1.9) - way * 9], fat * 0.36, 0.08, _gold(), 8, 0.9, 1.0, Vector3(1, 0, 0))
		for s: float in [-1.0, 0.0, 1.0]: _taper(n, [tail[3], tail[3] + Vector3(s * 7, 3, 0), tail[3] + Vector3(s * 9, 12, 0), tail[3] + Vector3(s * 3, 26 if s == 0.0 else 17, 0)], 2.2, 0.1, _gold(), 14)


	## Ala hacia s*X: brazo, cuatro dedos y membranas con venas de luz.
	func _build_wing(n: Node3D, s: float) -> void:
		var film := f.metal(Color(0.16, 0.08, 0.46), 0.36, 0.10, 0.60)
		var wrist := Vector3(s * 36, 40, 0)
		var tips := [Vector3(s * 100, 58, 0), Vector3(s * 104, 18, 0), Vector3(s * 88, -18, 0), Vector3(s * 58, -42, 0), Vector3(s * 26, -46, 0)]
		var edge := PackedVector2Array([Vector2(0, 2), Vector2(s * 14, 26), Vector2(wrist.x, wrist.y)])
		for i in tips.size():
			var tip: Vector3 = tips[i]
			edge.append(Vector2(tip.x, tip.y))
			var next: Vector3 = tips[i + 1] if i < tips.size() - 1 else Vector3(s * 2, -20, 0)
			for u: float in [0.2, 0.4, 0.6, 0.8]:
				var p := tip.lerp(next, u).lerp(wrist * 0.7, 0.20 * sin(u * PI))
				edge.append(Vector2(p.x, p.y))
		edge.append(Vector2(s * 2, -20))
		_sheet(n, edge, film, Vector3(0, 0, -1.4))
		_taper(n, [Vector3(0, 0, 0), Vector3(s * 8, 20, 1), Vector3(s * 20, 36, 1), wrist], 4.4, 2.8, _skin_1(), 18)
		for tip: Vector3 in tips:
			var line := [wrist, wrist.lerp(tip, 0.3) + Vector3(0, 7, 1), wrist.lerp(tip, 0.7) + Vector3(0, 5, 1), tip]
			_taper(n, line, 2.2, 0.3, _skin_2(), 20)
			for k in 3:
				var c := curve(line[0], line[1], line[2], line[3], 0.30 + 0.24 * k)
				var d := c.lerp(c + Vector3(s * -6, -9, 0), 1.0)
				_wire(n, [c + Vector3(0, 0, 0.3), c.lerp(d, 0.5) + Vector3(s * 1.4, 0, 0.1), d + Vector3(0, 0, -0.5)], 0.32, f.slot(1))
		for k in 2: _taper(n, [wrist, wrist + Vector3(s * (1 + k * 5), 7, 1), wrist + Vector3(s * (3 + k * 7), 13 - k * 3, 2), wrist + Vector3(s * (9 + k * 9), 18 - k * 5, 3)], 2.6, 0.1, _gold(), 10)


	func _build_ring_(n: Node3D) -> void:
		f.add(f.tube(8.4, 7.0, 8.6, 18), _skin_1(), Transform3D.IDENTITY, n)
		f.add(f.tube(6.4, 6.4, 12, 14), _skin_2(), Transform3D.IDENTITY, n)
		_plate(n, [[-5, 3], [5, 3], [4, -3], [0, -4.6], [-4, -3]], 1.6, _skin_2(), Vector3(0, 0, 6.6), Basis.IDENTITY, 0.6)
		for s: float in [-1.0, 1.0]: _taper(n, [Vector3(s * 6.6, 0, -2), Vector3(s * 9.6, 0, -4), Vector3(s * 12, -1, -6), Vector3(s * 14, -4, -9)], 1.7, 0.08, _gold(), 8)


	## Cabeza hacia +Z, la nuca en el origen.
	func _build_head(n: Node3D) -> void:
		f.add(loft([[-6, 6.4, 6, 5, 2], [0, 9.6, 8, 4, 2.4], [8, 10, 8, 3, 2.6], [15, 7.6, 6.2, 2.6, 2.4], [26, 5.8, 4.6, 2.4, 2], [35, 5.0, 3.8, 2.4, 2], [40, 2.6, 2, 1.6, 1.6]], 26, 0.82), _skin_1(), Transform3D.IDENTITY, n)
		f.add(f.prism(PackedVector2Array([Vector2(-4, -4), Vector2(4, -4), Vector2(3.4, 12), Vector2(1.6, 36), Vector2(-1.6, 36), Vector2(-3.4, 12)]), 8.0, 10.6, 1.0, true), _skin_2(), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 1.4, 0) * S), n)
		_plate(n, [[0, 4], [2, 0], [0, -4], [-2, 0]], 1.0, f.slot(1), Vector3(0, 11.0, 6), Basis(Vector3.RIGHT, -PI / 2), 0.3, false)
		for s: float in [-1.0, 1.0]:
			_plate(n, _both([[0, -3.4], [1.6, 0], [0, 4.6], [-1.0, 0]], s), 1.2, f.slot(0), Vector3(s * 7.4, 8.4, 11), Basis(Vector3.BACK, -s * 0.7) * Basis(Vector3.RIGHT, -PI / 2), 0.2, false)
			_taper(n, [Vector3(s * 5.4, 9, -1), Vector3(s * 10, 15, -12), Vector3(s * 18, 17, -24), Vector3(s * 14, 21, -44)], 3.0, 0.1, _gold(), 22, 0.8)
			_taper(n, [Vector3(s * 8.4, 5, -1), Vector3(s * 16, 6, -6), Vector3(s * 22, 6, -14), Vector3(s * 23, 8, -26)], 2.3, 0.1, _gold(), 16, 0.8)
			_taper(n, [Vector3(s * 9, 0, 0), Vector3(s * 14, -2, -3), Vector3(s * 18, -3, -8), Vector3(s * 21, -4, -15)], 1.9, 0.1, _skin_2(), 12)
			for k in 6:
				var u := k / 5.0
				var root := Vector3(s * lerpf(7.2, 3.4, u), 0.4, lerpf(9, 37, u))
				_taper(n, [root, root + Vector3(0, -2, 0.3), root + Vector3(0, -3.6, 0.2), root + Vector3(0, -5.6 + absf(k - 3), -0.6)], 1.0, 0.05, chrome(), 6)
			_blob(n, Vector3(s * 2.2, 5.6, 36), Vector3(0.8, 0.7, 1.2), dark())


	func _build_chin(n: Node3D) -> void:
		f.add(loft([[-5, 5.4, 1.6, 4, 0], [2, 8, 1.4, 4, 0], [14, 6.4, 1.2, 3.4, 0], [28, 4.6, 1.2, 2.8, 0], [36, 2.4, 1, 1.8, 0]], 22, 0.85), _skin_1(), Transform3D.IDENTITY, n)
		_blob(n, Vector3(0, 0.6, 8), Vector3(4, 1.6, 7), f.slot(1), Basis.IDENTITY, false)
		for s: float in [-1.0, 1.0]:
			_taper(n, [Vector3(s * 4, -3, 22), Vector3(s * 5, -7, 20), Vector3(s * 5, -10, 16), Vector3(s * 4, -13, 9)], 1.4, 0.08, _gold(), 10)
			for k in 5: _taper(n, [Vector3(s * lerpf(6, 3, k / 4.0), 0.6, 9 + k * 6.4), Vector3(s * lerpf(6, 3, k / 4.0), 2, 9 + k * 6.4), Vector3(s * lerpf(6, 3, k / 4.0), 3.4, 9 + k * 6.4), Vector3(s * lerpf(5.6, 2.8, k / 4.0), 4.8, 8.4 + k * 6.4)], 0.9, 0.05, chrome(), 6)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.76)
		var open := land(t, 0.20, 0.50, 0.6) * (1.0 - smoothstep(1.36, 1.64, t))
		var gulp := swell(t, 0.52, 0.70, 0.74, 0.80)
		var out := _stand(t, Vector3(0, 30, 6), 112.0, Basis(Vector3.BACK, _m * 0.05 * gulp), 0.46, 1.78)
		for q: Array in _wings:
			var s: float = q[1]
			(q[0] as Node3D).transform = Transform3D(Basis(Vector3.BACK, s * (lerpf(-1.0, -0.02, open) + 0.05 * sin(now * 2.6) + 0.10 * gulp)) * Basis(Vector3.UP, s * lerpf(1.2, 0.12, open)) * Basis.from_scale(Vector3.ONE * lerpf(0.3, 0.96, open)), Vector3(s * 9, 34, -7) * S)
		# El aliento barre la fila del rival de fuera a dentro y cruza la carta en HIT.
		var sweep := clampf((t - 0.78) / 0.24, 0.0, 1.0)
		sweep = sweep * sweep * (3.0 - 2.0 * sweep)
		var side := Vector3(1, 0, 0)
		var target := _end + side * lerpf(-26.0, 31.0, sweep) * -_m * -1.0 * S * (1.0 if _end.y <= 0.0 else 0.3) + Vector3(0, 2, 0) * S
		# Cuello en ese: atras al cargar, adelante al soltar.
		var base := _world(Vector3(0, 44, 2))
		var fire := swell(t, 0.75, 0.80, 1.06, 1.30)
		var perch := _world(Vector3(_m * 6, 84, 34)).lerp(_world(Vector3(-_m * 10, 86, 20)), gulp).lerp(_world(Vector3(_m * 9, 84, 44)), fire)
		perch += Vector3(0.02 * sin(now * 2.2), 0, 0) * (1.0 - fire)
		var see := (target - perch).normalized()
		var face := (Vector3(_m * 0.25, 0.10, 0.75).normalized()).slerp(see, clampf(smoothstep(0.40, 0.66, t) * (1.0 - smoothstep(1.24, 1.46, t)), 0.0, 1.0))
		var b1 := base + _body.transform.basis.y.normalized() * 34 * S - _body.transform.basis.z.normalized() * 6 * S
		var b2 := perch - face * 34 * S + Vector3(0, 10, 0) * S
		for i in RINGS:
			var u := (i + 0.4) / RINGS
			var p := base.bezier_interpolate(b1, b2, perch, u)
			var q := base.bezier_interpolate(b1, b2, perch, minf(u + 0.03, 1.0))
			var up_ := (q - p).normalized()
			_rings[i].transform = Transform3D(_square(up_.cross(Vector3(0, 0.5, 1)), up_.cross(Vector3(0, 0.5, 1)).cross(up_)).scaled_local(Vector3.ONE * lerpf(1.15, 0.86, u)), p)
			_rings[i].basis = Basis(up_.cross(_square(up_.cross(Vector3(0, 0.5, 1)), Vector3(0, 0.5, 1)).z).normalized(), up_, Vector3.ZERO)
			var x_ := up_.cross(Vector3(0, 0.6, 1)).normalized()
			_rings[i].basis = Basis(x_, up_, x_.cross(up_)).scaled_local(Vector3.ONE * lerpf(1.15, 0.86, u))
			_rings[i].visible = out > 0.35
		var frame := look(face, Vector3(0, 1, 0.25))
		var gape := 0.08 + 0.26 * gulp + 0.50 * fire
		_head.transform = Transform3D(frame * Basis(Vector3.RIGHT, -0.25 * gape), perch)
		_chin.transform = Transform3D(frame * Basis(Vector3.RIGHT, gape), perch - frame.y * 1.0 * S)
		for n: Node3D in [_head, _chin]: n.visible = out > 0.35
		_core.set_shader_parameter("power", 0.6 + 1.6 * maxf(gulp, fire))
		_eyes.set_shader_parameter("power", 1.4 + 0.8 * fire)
		var mouth := perch + frame * Vector3(0, -2, 34) * S
		_drink.position = mouth
		tune(_drink, {"t": now, "on": 1.2 * swell(t, 0.50, 0.58, 0.70, 0.77) * left})
		_flow.pose(mouth, target, t, Vector2(0.75, 1.03), 0.22, 0.95, left)
		var blow := swell(t, 0.76, 0.80, 1.02, 1.12) * left
		for i in 2:
			stretch(_ray[i], mouth, target)
			Forge.dial(_ray[i], [0.45, 0.95][i] * blow)
			stretch(_scar[i], _end + side * -26.0 * _m * S * (1.0 if _end.y <= 0.0 else 0.0) + Vector3(0, 1.6, 0) * S, target + Vector3(0.001, -0.4 * S, 0))
			Forge.dial(_scar[i], [0.5, 1.0][i] * swell(t, 0.80, 0.84, 1.06, 1.40) * _alive() if _end.y <= 0.0 else 0.0)
		_glow.position = mouth
		Forge.dial(_glow, 0.35 * maxf(gulp, blow))
		# Llamas que quedan un momento por donde ha pasado.
		for i in _flames.size():
			var k := i / float(_flames.size() - 1)
			var e := t - (0.80 + 0.20 * k)
			var u := clampf(e / 0.46, 0.0, 1.0)
			_flames[i].visible = e > 0.0 and u < 1.0 and _alive() > 0.02 and _end.y <= 0.0
			_flames[i].position = _end + side * lerpf(-26.0, 31.0, k * k * (3.0 - 2.0 * k)) * _m * S + Vector3(0, 6 + 24 * u, 0) * S
			_flames[i].scale = Vector3.ONE * (6.0 + 8.0 * sqrt(u)) * maxf(1.0 - smoothstep(0.5, 1.0, u), 0.01)
			(_flames[i].material_override as ShaderMaterial).set_shader_parameter("age", 0.20 + 0.62 * u)
		_boom(t - HIT, 0.22, 0.03)


## El fenix: abre las alas sobre el circulo, se pliega como una lanza, atraviesa la carta y arde en plumas.
class Phoenix extends Body.Champion:
	const HIT := 0.86
	const ENDS := 2.1
	const BREAKS := 0.0
	const DIVES := 0.70
	const PLUMAGE := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float t = -1.0;
uniform vec3 deep : source_color;
uniform vec3 bright : source_color;
varying float shade;
varying float lat;
float h(float p) { return fract(sin(p * 91.7) * 43758.5453); }
void vertex() {
	float id = float(INSTANCE_ID);
	float life = 0.8 + 0.5 * h(id + 1.0);
	float u = clamp((t - 0.08 * h(id + 2.0)) / life, 0.0, 1.0);
	float a = h(id + 3.0) * 6.2832 + u * 1.4;
	float far = (0.15 + 0.75 * h(id + 4.0)) * (1.0 - pow(1.0 - u, 3.0));
	float high = (0.30 + 0.75 * h(id + 5.0)) * (1.0 - pow(1.0 - u, 2.0)) * (1.0 - 0.75 * u);
	float g = t * (3.0 + 4.0 * h(id + 6.0)) + id;
	vec3 v = VERTEX * (0.6 + 0.8 * h(id + 7.0)) * step(0.001, u) * (1.0 - smoothstep(0.75, 1.0, u));
	lat = VERTEX.x;
	v.yz = mat2(vec2(cos(g * 0.6), sin(g * 0.6)), vec2(-sin(g * 0.6), cos(g * 0.6))) * v.yz;
	v.xz = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))) * v.xz;
	shade = 0.5 + 0.5 * sin(g * 1.2);
	VERTEX = v + vec3(cos(a) * far, high, sin(a) * far);
}
void fragment() { ALBEDO = mix(deep, bright, shade) + bright * 0.8 * smoothstep(0.003, 0.0, abs(lat)); }
"""
	var _wings := []
	var _plumes: MultiMeshInstance3D
	var _train := []
	var _lance := []
	var _flames := []
	var _trail: Array = []
	var _ghost := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.10, 1.0, 0.74)))
		_summon(dress, 1.0, Color(1.0, 0.86, 0.35), {}, Color(0.14, 0.34, 0.32))
		_lit = 1.2
		_body = _part(["phoenix"], _build_body)
		for s: float in [-1.0, 1.0]: _wings.append([_part(["phoenix wing", s], _build_wing.bind(s), _body), s])
		_plumes = _swarm(f.prism(PackedVector2Array([Vector2(0, -8), Vector2(2.4, -2), Vector2(1.8, 5), Vector2(0, 9), Vector2(-1.8, 5), Vector2(-2.4, -2)]), -0.1, 0.1, 0.05, true), 110, f.paint(PLUMAGE, {"deep": Color(0.02, 0.36, 0.34), "bright": Color(0.55, 1.0, 0.82)}), [Color.WHITE], [], null, _end + Vector3(0, 8, 0) * S)
		_plumes.custom_aabb = EVERYWHERE
		_lance = [laser(16.0, tone), laser(6.0, tone.lerp(Color.WHITE, 0.6))]
		_flames = _blaze(16, tone)
		_trail = _blaze(14, tone)


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[atan2(-_way.y, -_way.x) + PI / 2, 0.0], [atan2(_way.y, _way.x), 6.0], [0.3, -12.0]])


	func _teal() -> ShaderMaterial: return f.metal(Color(0.04, 0.44, 0.42), 0.26, 0.2, 0.85)
	func _gold() -> ShaderMaterial: return f.metal(Color(0.98, 0.64, 0.20), 0.24, 0.25, 0.92)
	func _deep() -> ShaderMaterial: return f.metal(Color(0.03, 0.16, 0.24), 0.26, 0.3, 0.88)


	func _build_body(n: Node3D) -> void:
		_turn(n, [[-26, 3, 3, 3], [-16, 8, 6, 7], [-4, 11, 7.6, 9.6], [8, 11.4, 7.6, 10], [18, 8.4, 6, 7.6], [27, 5.0, 4.6, 5.2], [36, 4.2, 4.2, 4.6]], _teal())
		for k in 6:   # escamas de pluma en el pecho
			for j in range(-2, 3):
				var y := 24.0 - k * 7.0
				var w := [3.6, 5.6, 7.0, 7.2, 6.0, 3.8][k] as float
				_plate(n, [[-2.4, 3], [2.4, 3], [2.0, -2.4], [0, -5.6], [-2.0, -2.4]], 0.8, _gold() if (k + j) % 2 == 0 else _teal(), Vector3(j * w * 0.46, y + absf(j) * 1.0, ([6.0, 8.2, 9.6, 9.6, 8.0, 6.0][k] as float) - absf(j) * 1.3), Basis(Vector3.UP, j * 0.28), 0.35)
		_blob(n, Vector3(0, 41, 1.4), Vector3(6.0, 6.2, 6.6), _teal())
		_taper(n, [Vector3(0, 41, 6.6), Vector3(0, 40.6, 11.6), Vector3(0, 38.6, 15), Vector3(0, 34.2, 15.6)], 2.6, 0.1, _gold(), 14, 0.8)
		_taper(n, [Vector3(0, 38.6, 6.4), Vector3(0, 37.6, 9.6), Vector3(0, 36.6, 11.6), Vector3(0, 35.2, 12.4)], 1.6, 0.1, _gold(), 10, 0.8)
		for s: float in [-1.0, 1.0]:
			_plate(n, _both([[0.8, 0.2], [4.2, 1.8], [3.0, -0.5]], s), 0.8, f.slot(0), Vector3(0, 42.4, 6.8), Basis(Vector3.UP, s * 0.40), 0.05, false)
			_plate(n, _both([[0.6, 0.6], [6.4, 4.2], [6.0, 2.4], [0.8, -0.8]], s), 1.2, _gold(), Vector3(0, 43.4, 6.4), Basis(Vector3.UP, s * 0.40), 0.2)
			for k in 3: _taper(n, [Vector3(s * (5.0 - k * 0.6), -18, 4), Vector3(s * (7 + k), -25, 6), Vector3(s * (7 + k * 2), -31, 7), Vector3(s * (5 + k * 3), -37, 9)], 1.6, 0.08, _gold(), 10)
		for k in 7:   # cresta
			var x := (k - 3) * 1.0
			var tip := Vector3(x * 7.4, 74 - absf(x) * 5.4, -9)
			_taper(n, [Vector3(x * 0.7, 46, 0), Vector3(x * 1.4, 56, 2), Vector3(x * 3.4, 65 - absf(x) * 3, -2), tip], 1.3, 0.25, _gold(), 14)
			_blob(n, tip, Vector3(1.7, 2.8, 0.9), f.slot(1), Basis(Vector3.BACK, -x * 0.4), false)
		for k in 7:   # cola: plumas largas con ojo
			var x := (k - 3) * 1.0
			var line := [Vector3(x * 1.2, -20, 0), Vector3(x * 6, -44, 3), Vector3(x * 7, -62 + absf(x) * 4, 3), Vector3(x * 14.5, -86 + absf(x) * 10, 0)]
			_taper(n, line, 2.2, 0.5, _teal(), 22)
			for j in 9:
				var c := curve(line[0], line[1], line[2], line[3], 0.34 + j * 0.07)
				var way := (curve(line[0], line[1], line[2], line[3], 0.38 + j * 0.07) - c).normalized()
				for s: float in [-1.0, 1.0]: _feather(n, c, way.angle_to(Vector3.RIGHT) * -1.0 + s * 0.6, 8.6 - 0.35 * j, 1.0, _gold() if j > 6 else _teal())
			_blob(n, line[3], Vector3(5.0, 7.4, 1.2), _gold(), Basis(Vector3.BACK, x * 0.22))
			_blob(n, line[3] + Vector3(0, 0, 0.7), Vector3(3.3, 5.0, 1.2), _deep(), Basis(Vector3.BACK, x * 0.22))
			_blob(n, line[3] + Vector3(0, 0.6, 1.5), Vector3(1.8, 2.7, 0.9), f.slot(1), Basis(Vector3.BACK, x * 0.22), false)


	func _build_wing(n: Node3D, s: float) -> void:
		var bone := [Vector3(0, 0, 0), Vector3(s * 16, 26, 0), Vector3(s * 34, 32, 0), Vector3(s * 50, 20, 0)]
		_taper(n, bone, 4.0, 1.4, _teal(), 20, 0.9)
		for layer in 4:
			var many: int = [13, 12, 11, 10][layer]
			for i in many:
				var u := i / float(many - 1)
				var root := curve(bone[0], bone[1], bone[2], bone[3], lerpf(0.10, 1.0, u))
				var a := lerpf(-1.55, 0.34, pow(u, 0.9))
				var l: float = [62.0, 40.0, 24.0, 12.0][layer] * lerpf(0.55, 1.0, u)
				_feather(n, root + Vector3(0, 0, layer * 1.0 - 0.13 * i), a if s > 0 else PI - a, l, [3.5, 3.3, 3.0, 2.6][layer], [_deep(), _teal(), _gold(), _teal()][layer], f.slot(1) if layer < 2 else null)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.60)
		var open := land(t, 0.16, 0.44, 0.7)
		var fold := smoothstep(0.58, 0.74, t)
		var dive := clampf((t - DIVES) / (HIT - DIVES), 0.0, 1.0)
		var past := clampf((t - HIT) / 0.16, 0.0, 1.0)
		var out := _stand(t, Vector3(0, 6, 22), 100.0, Basis(Vector3.BACK, 0.02 * sin(now * 3.0)), 0.52, 9.0)
		var perch := _body.transform
		# De frente con las alas abiertas; al lanzarse da el lomo y apunta a la carta.
		var line := (_end + Vector3(0, 6, 0) * S - (perch.origin + Vector3(0, 0.5, 0))).normalized()
		var beam := line.cross(Vector3.UP).normalized()
		var bird := Basis(beam, line, beam.cross(line))
		var turn := Basis(Quaternion(perch.basis.orthonormalized()).slerp(Quaternion(bird.orthonormalized()), smoothstep(0.60, 0.74, t)))
		var high := perch.origin + Vector3(0, 0.42, 0) - Vector3(line.x, 0, line.z) * 0.20
		var spot_ := perch.origin.lerp(high, smoothstep(0.56, DIVES, t)).lerp(_end + Vector3(0, 20, 0) * S - line * 34 * S, pow(dive, 1.7)) + line * 60 * S * past * float(struck or held)
		var melt := smoothstep(0.02, 0.16, t - HIT)
		_body.transform = Transform3D(turn.scaled_local(Vector3.ONE * maxf(lerpf(1.0, 0.92, fold) * (1.0 - melt), 0.01)), spot_)
		_body.visible = out > 0.02 and melt < 0.98
		for q: Array in _wings:
			var s: float = q[1]
			var ang := lerpf(-1.2, 0.05 + 0.07 * sin(now * 3.4), open) + 0.30 * swell(t, 0.50, 0.58, 0.60, 0.68) - 1.12 * fold
			(q[0] as Node3D).transform = Transform3D(Basis(Vector3.BACK, s * ang) * Basis(Vector3.UP, s * (lerpf(1.0, 0.14, open) - 0.36 * fold)) * Basis.from_scale(Vector3.ONE * lerpf(0.3, 1.0, open)), Vector3(s * 7, 14, -3) * S)
		_core.set_shader_parameter("power", 0.8 + 0.9 * fold)
		_white.light_energy *= lerpf(1.0, 0.22, fold)
		var nose := _body.transform * (Vector3(0, 50, 0) * S)
		for i in 2:
			stretch(_lance[i], nose - line * 120 * S * dive - line * 1.0 * S, nose)
			Forge.dial(_lance[i], [0.22, 0.42][i] * swell(t, DIVES, DIVES + 0.05, HIT + 0.02, HIT + 0.20) * left)
		for i in _trail.size():
			var u := fposmod(t * 3.4 - i / float(_trail.size()), 1.0)
			var on := swell(t, DIVES - 0.02, DIVES + 0.03, HIT, HIT + 0.10) * left
			_trail[i].visible = on > 0.05
			_trail[i].position = nose - line * (62 + 90 * u) * S + Vector3(sin(i * 2.4), cos(i * 3.1), sin(i * 1.7)) * 9 * S * (0.4 + u)
			_trail[i].scale = Vector3.ONE * (6.5 - 5.0 * u) * maxf(on, 0.01)
			(_trail[i].material_override as ShaderMaterial).set_shader_parameter("age", 0.22 + 0.5 * u)
		var b := t - HIT
		_pose_blaze(_flames, _end, b, 26.0, 70.0, 13.0, 0.012, 0.62)
		tune(_plumes, {"t": b})
		_boom(b, 0.26, 0.02)
