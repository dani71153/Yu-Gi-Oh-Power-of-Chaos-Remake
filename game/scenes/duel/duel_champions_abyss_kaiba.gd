extends RefCounted
## Campeones de Kaiba (Pen K34): rey del mar y archidemonio.

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Body := preload("res://scenes/duel/duel_champions_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## El rey del mar: su torso sale de un remolino, arroja el tridente y donde se clava sube una tromba.
class Triton extends Body.Champion:
	const HIT := 0.86
	const ENDS := 2.1
	const BREAKS := 0.0
	const THROWS := 0.74
	const SPOUT := "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;" + Forge.NOISE + """
uniform vec3 tone : source_color;
uniform float t = 0.0;
uniform float grow = 0.0;
uniform float power = 1.0;
uniform float seed = 0.0;
void vertex() {
	float v = UV.y;
	float g = UV.x * 6.28318;
	VERTEX.xz *= 1.0 + 0.10 * sin(v * 9.0 - t * 13.0 + g + seed) + 0.05 * sin(g * 3.0 + t * 9.0);
	VERTEX.x += 0.07 * v * sin(v * 5.0 - t * 6.0 + seed);
	VERTEX.y *= grow;
}
void fragment() {
	float g = UV.x * 6.28318;
	float w = g + UV.y * 5.5 - t * 9.0;
	vec2 p = vec2(cos(w), sin(w)) * 1.9;
	float n = noise(p + vec2(seed, UV.y * 3.0 - t * 2.6)) * 0.6 + noise(p * 2.7 + vec2(3.0, UV.y * 8.0 - t * 5.0)) * 0.4;
	float ridge = 1.0 - abs(n * 2.0 - 1.0);
	float foam = smoothstep(0.80, 0.97, ridge) + smoothstep(0.80, 1.0, UV.y + 0.3 * (n - 0.5)) + smoothstep(0.14, 0.0, UV.y) * n;
	float k = abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec3 c = mix(vec3(0.004, 0.05, 0.16), tone * 0.85, 0.25 + 0.7 * n * n + 0.35 * (1.0 - k));
	c = mix(c, vec3(0.88, 0.96, 1.0), clamp(foam * 0.85, 0.0, 1.0));
	ALBEDO = c;
	ALPHA = clamp(0.70 + 0.4 * foam, 0.0, 1.0) * power * smoothstep(1.06, 0.86, UV.y + 0.2 * (n - 0.5));
}
"""
	var _pool: MeshInstance3D
	var _lake: MeshInstance3D
	var _fork: Node3D
	var _spouts := []
	var _drops: MultiMeshInstance3D
	var _wash: MultiMeshInstance3D
	var _wake := []
	var _prey: MeshInstance3D
	var _roll := 0.0


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.16, 0.60, 1.0)))
		_summon(dress, 1.02, Color(0.55, 0.95, 1.0), {"reach": 120.0}, Color(0.45, 0.62, 0.74))
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(118, 118) * S
		_pool = f.add(mesh, f.paint(Base.POOL, {"tone": tone}), Transform3D(Basis.IDENTITY, spot(0, 0, 2.6)), null, false)
		_lake = _floor(Vector2(150, 150), Base.POOL, {"tone": tone}, 2.2)
		_body = _part(["triton"], _build_body)
		_give_arms("triton", _build_arm, _build_cuff, _build_palm)
		_fork = _part(["triton fork"], _build_fork)
		for q: Array in [[17.0, 30.0, 118.0], [11.0, 19.0, 128.0]]:
			_spouts.append(f.add(_column(q[0], q[1], q[2]), f.paint(SPOUT, {"tone": tone, "seed": q[0]}), Transform3D.IDENTITY, null, false))
			(_spouts[-1].material_override as ShaderMaterial).render_priority = 4
			_spouts[-1].extra_cull_margin = 2.0
		_drops = _chunks(ball(2.6, 10), 130, {"size": 1.25})
		_wash = _swarm(ball(2.2, 10), 70, f.paint(CHUNKS, {"size": 0.7}), [Color.WHITE], [], null, spot(0, 0, 4))
		_wake = [laser(3.4, tone), laser(1.2, Color(0.85, 0.97, 1.0))]


	func take(art: Texture2D, roll: float) -> void:
		_prey = f.card(art)
		_roll = roll
		tune(_prey, {"still": 1.0, "edge": tone})
		_slice(art, roll, [[0.7, 2.0], [2.1, -3.0], [2.9, 9.0]])


	func _column(low: float, top: float, high: float) -> Mesh:
		return f._kept(["k34 spout", low, top, high], func() -> Mesh:
			var tool := Forge._start()
			for i in 31:
				var v := i / 30.0
				var r := lerpf(low, top, pow(v, 1.6)) + low * 0.55 * pow(1.0 - v, 6.0)
				for k in 41:
					var g := TAU * k / 40.0
					tool.set_uv(Vector2(k / 40.0, v))
					tool.set_normal(Vector3(cos(g), 0, sin(g)))
					tool.add_vertex(Vector3(cos(g) * r, v * high, sin(g) * r) * S)
			for i in 30:
				for k in 40:
					var q := i * 41 + k
					for j: int in [q, q + 41, q + 42, q, q + 42, q + 1]: tool.add_index(j)
			return tool.commit())


	func _hide_() -> ShaderMaterial: return f.metal(Color(0.24, 0.46, 0.44), 0.46, 0.08, 0.25)
	func _scale_() -> ShaderMaterial: return f.metal(Color(0.05, 0.12, 0.30), 0.22, 0.4, 0.90)
	func _gold() -> ShaderMaterial: return f.metal(Color(0.95, 0.72, 0.30), 0.24, 0.35, 0.92)
	func _foam() -> ShaderMaterial: return f.metal(Color(0.50, 0.62, 0.70), 0.46, 0.05, 0.30)


	## Coraza por detras, aleta de dorso con sus varillas y la melena de espuma que cae.
	func _build_back(n: Node3D) -> void:
		for s: float in [-1.0, 1.0]:
			_trimmed(n, _both([[0.4, 9], [9, 10.4], [16, 5], [14, -6], [6, -10], [0.4, -8]], s), 1.6, _scale_(), _gold(), Vector3(0, 39, 9.2), Basis(Vector3.UP, s * 0.20) * Basis(Vector3.RIGHT, -0.08), 0.7)
			for k in 4: _trimmed(n, _both([[0.3, 3.2], [10.6 - k * 0.4, 4.6], [9.8 - k * 0.4, -1.2], [0.3, -3.8]], s), 1.3, _scale_(), _gold(), Vector3(0, 26 - k * 6.0, 8.4 - 0.2 * k), Basis(Vector3.UP, s * 0.26), 0.45)
			for k in 3: _plate(n, _both([[-3.2, 3], [3.2, 3], [3.4, -3], [0, -7], [-3.4, -3]], s), 1.3, _scale_(), Vector3(s * (3.4 + 5.4 * k), 0.8 * k, 9.0 - 1.9 * k), Basis(Vector3.UP, s * 0.42 * k), 0.5)
			_wire(n, [Vector3(s * 3, 45, 11.4), Vector3(s * 8, 43, 11.2), Vector3(s * 12, 36, 9.6), Vector3(s * 9, 31, 10)], 0.5, f.slot(1))
		var sail := f.metal(Color(0.04, 0.22, 0.42), 0.26, 0.2, 0.75)
		_sheet(n, poly([[0, -8], [7, -6], [9, 0], [15, 3], [15, 11], [21, 17], [18, 24], [21, 33], [14, 38], [10, 46], [0, 44]]), sail, Vector3(0, 0, 8.6), Basis(Vector3.UP, -PI / 2))
		for q: Array in [[-5, 8, -7], [2, 12, 1], [10, 17, 9], [18, 23, 17], [26, 22, 27], [34, 18, 37], [41, 12, 46]]:
			_taper(n, [Vector3(0, q[0], 8), Vector3(0, lerpf(q[0], q[2], 0.2) + 1.5, 8 + q[1] * 0.4), Vector3(0, lerpf(q[0], q[2], 0.6) + 1.5, 8 + q[1] * 0.75), Vector3(0, q[2], 9.5 + q[1])], 1.2, 0.1, _gold(), 12)
		for k in 11:
			var x := (k - 5) * 1.15
			_taper(n, [Vector3(x, 80 - absf(x) * 0.6, 4.6 - absf(x) * 0.25), Vector3(x * 1.5, 77, 11.0), Vector3(x * 1.9, 64, 9.0), Vector3(x * 2.9, 50 + 1.6 * absf(k - 5) + 2.6 * sin(k * 2.1), 13.4)], 2.2, 0.15, _foam(), 18, 0.85)


	## Medio cuerpo: la cintura en el origen.
	func _build_body(n: Node3D) -> void:
		_turn(n, [[-24, 13, 9, 9], [-6, 11.4, 8, 8.4], [6, 11.0, 7.2, 8.0], [18, 13.4, 7.6, 8.8], [30, 18.4, 9, 11.0], [40, 20.0, 9.4, 11.4], [48, 16.6, 8.4, 8.4], [54, 9.4, 6.6, 6.2], [60, 6.2, 6, 5.6]], _hide_())
		for s: float in [-1.0, 1.0]:
			# Pectorales, abdominales y hombros.
			# Coraza de laminas con ribete de oro.
			_trimmed(n, _both([[0.4, 8], [9, 9.4], [15.6, 4], [13.4, -6.4], [6, -9.6], [0.4, -7]], s), 1.6, _scale_(), _gold(), Vector3(0, 38, 11.2), Basis(Vector3.UP, s * 0.20) * Basis(Vector3.RIGHT, -0.10), 0.7)
			for k in 4: _trimmed(n, _both([[0.3, 3.2], [10.4 - k * 0.5, 4.6], [9.6 - k * 0.5, -1.2], [0.3, -3.8]], s), 1.3, _scale_(), _gold(), Vector3(0, 25.4 - k * 6.0, 9.4 - 0.25 * k), Basis(Vector3.UP, s * 0.26), 0.45)
			# Hombreras de concha con aletas.
			_shell(n, [[-7, 7, 5.6, 2, 0], [2, 11.0, 8.6, 2, 0.4], [11, 9.6, 6.4, 1.6, 0.4], [18, 5.4, 2.8, 1, -0.4], [21, 1.0, 0.8, 0.6, -1.2]], s, Vector3(s * 17, 47, 0), 0.02, _scale_(), _gold(), 0.9)
			for k in 4: _taper(n, [Vector3(s * (15 + k * 5.4), 53 - k * 1.8, -1), Vector3(s * (18 + k * 6.6), 59 - k * 2, -2), Vector3(s * (22 + k * 7.4), 63 - k * 3, -3), Vector3(s * (28 + k * 7.6), 66 - k * 4.4, -5)], 1.7, 0.1, _gold(), 12, 0.9, 0.6)
			# Cinturon de escamas.
			for k in 3: _plate(n, _both([[-3.2, 3], [3.2, 3], [3.4, -3], [0, -7], [-3.4, -3]], s), 1.3, _scale_(), Vector3(s * (3.4 + 5.4 * k), 0 + 0.8 * k, 9.0 - 1.9 * k), Basis(Vector3.UP, s * 0.42 * k), 0.5)
			# Cejas, ojos, orejas de aleta y bigote.
			_blob(n, Vector3(s * 2.7, 71.6, 7.2), Vector3(1.6, 0.62, 0.7), f.slot(0), Basis(Vector3.BACK, s * 0.26), false)
			_plate(n, _both([[0.8, -0.3], [5.2, 1.8], [5.4, 0.8], [0.8, -1.3]], s), 1.1, _foam(), Vector3(0, 73.3, 6.9), Basis(Vector3.UP, s * 0.24), 0.2)
			for k in 3: _feather(n, Vector3(s * 6.6, 71 - k * 1.8, -0.5), (0.7 - 0.5 * k) if s > 0 else PI - (0.7 - 0.5 * k), 12 - k * 1.5, 1.8, _scale_(), f.slot(0))
			_taper(n, [Vector3(s * 0.8, 67.2, 8.4), Vector3(s * 4.2, 67.6, 9.2), Vector3(s * 7.0, 63, 8.8), Vector3(s * 9.4, 56, 9.6)], 1.5, 0.1, _foam(), 14)
		_turn(n, [[59, 2.6, 3, 4.0, -2.4], [62, 4.6, 5, 6.0, -1.0], [67, 6.0, 6.6, 7.2, 0], [73, 6.4, 7, 7.0, 0], [78, 5.6, 6.2, 5.8, 0], [82, 3, 3.4, 3, 0]], _hide_())
		_taper(n, [Vector3(0, 72.6, 6.8), Vector3(0, 70.4, 8.6), Vector3(0, 69, 9.2), Vector3(0, 67.6, 7.6)], 0.8, 1.15, _hide_(), 8)
		# Barba y melena de espuma.
		for k in 9:
			var x := (k - 4) * 1.35
			_taper(n, [Vector3(x, 64.6 + absf(x) * 0.5, 7.4 - absf(x) * 0.3), Vector3(x * 1.5, 56, 11.4), Vector3(x * 1.3, 46, 12.0), Vector3(x * 0.8 + sin(k * 2.1) * 2.6, 35 + absf(k - 4) * 2.4, 14.2)], 2.0, 0.15, _foam(), 18, 0.8)
		for s: float in [-1.0, 1.0]:
			for k in 6: _taper(n, [Vector3(s * (1.5 + k), 81 - k * 0.8, 2 - k * 1.4), Vector3(s * (7 + k), 78 - k, 1.4 - k * 1.4), Vector3(s * (7.6 + k * 1.3), 66 - k, -k), Vector3(s * (12 + k * 2.6), 54 - k * 3.4, -1 - k)], 2.1, 0.2, _foam(), 18, 0.85)
		_build_back(_rear(n))
		# Corona.
		_hoop(n, Vector3(0, 78.4, 0), 6.7, 1.3, _gold(), Basis(Vector3.RIGHT, 0.10))
		for k in 7:
			var g := (k - 3) * 0.44
			var up_ := 17.0 - 3.2 * absf(k - 3)
			var root := Vector3(sin(g) * 6.7, 79, cos(g) * 6.7)
			_taper(n, [root, root + Vector3(sin(g) * 0.6, up_ * 0.4, 0.4), root + Vector3(sin(g) * 1.6, up_ * 0.75, 0.2), root + Vector3(sin(g) * 3.4, up_, -0.6)], 1.5, 0.1, _gold(), 10)
		_blob(n, Vector3(0, 80.6, 7.0), Vector3(1.6, 2.0, 1.0), f.slot(1), Basis.IDENTITY, false)
		_blob(n, Vector3(0, 0, 10.4), Vector3(3.2, 3.2, 1.6), f.slot(1), Basis.IDENTITY, false)


	func _build_arm(n: Node3D) -> void:
		_turn(n, [[-11, 5.6, 5.6, 5.6], [-3, 6.4, 6.2, 6.4], [5, 5.6, 5.4, 5.8], [11, 4.4, 4.4, 4.4]], _hide_())


	func _build_cuff(n: Node3D) -> void:
		_turn(n, [[-12, 4.4, 4.4, 4.4], [-5, 5.6, 5.4, 5.4], [6, 3.8, 3.8, 3.8], [11, 3.4, 3.4, 3.4]], _hide_())
		_turn(n, [[-4, 6.4, 6.4, 6.4], [9, 4.4, 4.4, 4.4]], _scale_())
		for q: Array in [[-4.0, 6.4], [9.0, 4.5]]: _hoop(n, Vector3(0, q[0], 0), q[1], 0.9, _gold())
		for k in 3: _taper(n, [Vector3(0, 6 - k * 5, -4), Vector3(0, 5 - k * 5, -8), Vector3(0, 2 - k * 5, -11), Vector3(0, -3 - k * 5, -13 + k)], 1.6, 0.1, _gold(), 10, 0.9, 0.5, Vector3(1, 0, 0))


	func _build_palm(n: Node3D) -> void:
		_grab(n, _hide_(), 1.30, 9.6, 0.24, 0.55)


	## Tridente a lo largo de +Z; la mano, en el origen.
	func _build_fork(n: Node3D) -> void:
		f.rod(Vector3(0, 0, -62) * S, Vector3(0, 0, 40) * S, 1.9, _gold(), n)
		for k in 6: _hoop(n, Vector3(0, 0, -50 + k * 17), 2.4, 0.8, _scale_(), Basis(Vector3.RIGHT, PI / 2))
		_taper(n, [Vector3(0, 0, -60), Vector3(0, 0, -66), Vector3(0, 0, -70), Vector3(0, 0, -78)], 2.4, 0.1, _gold(), 8, 0.9, 1.0, Vector3(0, 1, 0))
		_blob(n, Vector3(0, 0, 41), Vector3(5.0, 3.6, 4.6), _scale_())
		_blob(n, Vector3(0, 3.0, 41), Vector3(2.4, 1.6, 2.4), f.slot(1), Basis.IDENTITY, false)
		for s: float in [-1.0, 0.0, 1.0]:
			var tip := Vector3(s * 11.5, 0, 88 if s == 0.0 else 80)
			_taper(n, [Vector3(0, 0, 42), Vector3(s * 15, 0, 44), Vector3(s * 13, 0, 58), tip], 2.2, 1.2, _gold(), 18, 0.8, 1.0, Vector3(0, 1, 0))
			f.add(f.prism(PackedVector2Array([Vector2(tip.x - 1.2, tip.z - 4), Vector2(tip.x - 4.2, tip.z - 7), Vector2(tip.x, tip.z + 14), Vector2(tip.x + 4.2, tip.z - 7), Vector2(tip.x + 1.2, tip.z - 4)]), -1.2, 1.2, 0.5, true), f.metal(Color(0.80, 0.94, 1.0), 0.14, 0.1, 0.9), Transform3D.IDENTITY, n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.76)
		tune(_pool, {"t": now, "open": land(t, 0.06, 0.30, 0.4) * (1.0 - smoothstep(1.48, 1.80, t)) * left, "power": 0.92})
		var cock := smoothstep(0.38, 0.60, t)
		var hurl := pow(clampf((t - 0.67) / (THROWS - 0.67), 0.0, 1.0), 1.5) * (1.0 - smoothstep(1.14, 1.44, t))
		_stand(t, Vector3(0, 20, 2), 104.0, Basis(Vector3.UP, _m * (0.34 * hurl - 0.36 * cock * (1.0 - hurl))) * Basis(Vector3.BACK, -_m * (0.13 * hurl - 0.08 * cock * (1.0 - hurl))), 0.70, 1.80)
		var arm := Vector3(_m * 19, 46, 0)
		var goal_ := _inside(_end - _world(arm))
		var wrist := Vector3(_m * 33, 34, 14).lerp(Vector3(_m * 34, 66, 4), cock).lerp(arm + goal_ * 44, hurl)
		wrist = _reach("R", arm, wrist, Vector3(_m, -1, -0.1), 23, 24, Vector3(_m * 0.25, 1, 0.5).lerp(goal_, hurl), Vector3(0, 0, 1))
		var brace := Vector3(-_m * 34, 24, 14).lerp(Vector3(-_m * 38, 40, 18), cock).lerp(Vector3(-_m * 32, 14, 14), hurl)
		_reach("L", Vector3(-_m * 19, 46, 0), brace, Vector3(-_m, -0.6, -0.4), 23, 24, Vector3(-_m * 0.5, 0.7, 0.6), Vector3(_m * 0.3, 0, 1))
		_core.set_shader_parameter("power", 0.7 + 2.0 * cock * (1.0 - smoothstep(1.2, 1.5, t)))
		# Tridente: en la mano, en vuelo recto y clavado.
		var palm := _world(wrist + Vector3(_m * 1.0, 5, 2.4))
		var from := _world(arm + goal_ * 48)
		var rest := _end + Vector3(0, 34, 0) * S
		var fly := clampf((t - THROWS) / (HIT - THROWS), 0.0, 1.0)
		var held_ := _body.transform.basis.orthonormalized() * look(Vector3(_m * 0.10, 1, 0.16).lerp(goal_ + Vector3(0, 0.10, 0), maxf(cock * 0.8, hurl)).normalized(), Vector3(0, 0, 1))
		var aim := look((rest - from).normalized(), Vector3(0, 0.75, 0.65))
		var stuck := look(Vector3(_way.x * 0.45, -0.85, _way.y * 0.45), Vector3(0, 0.6, 0.8))
		var gone := smoothstep(1.02, 1.16, t)
		var b := t - HIT
		_fork.visible = _body.visible and gone < 0.99 and (fly > 0.0 or left > 0.5)
		if fly <= 0.0: _fork.transform = Transform3D(held_.scaled_local(Vector3.ONE * _size * maxf(land(t, 0.10, 0.34, 0.2), 0.01)), palm)
		else:
			var q := Quaternion(aim.orthonormalized()).slerp(Quaternion(stuck.orthonormalized()), smoothstep(0.55, 1.0, fly))
			_fork.transform = Transform3D(Basis(q).scaled_local(Vector3.ONE * _size * (1.0 - gone)), from.lerp(rest, fly) + Vector3(0, 14 * maxf(b, 0.0) * 6.0, 0) * S)
		for i in 2:
			stretch(_wake[i], from, from.lerp(rest, fly))
			Forge.dial(_wake[i], [0.4, 0.9][i] * swell(t, THROWS, THROWS + 0.03, HIT, HIT + 0.16) * left)
		# Tromba: levanta la carta, la hace girar arriba y la rompe.
		var grow := land(t, HIT, HIT + 0.16, 0.5) * (1.0 - smoothstep(1.24, 1.52, t))
		for i in 2:
			_spouts[i].visible = b > 0.0 and grow > 0.01 and _alive() > 0.02
			_spouts[i].transform = Transform3D(Basis(Vector3.RIGHT, -0.10) * Basis(Vector3.UP, now * [3.0, -4.0][i]), _end)
			tune(_spouts[i], {"t": now, "grow": maxf(grow, 0.01), "power": _alive() * (1.0 - smoothstep(1.34, 1.54, t))})
		tune(_lake, {"t": now, "open": land(t, HIT - 0.01, HIT + 0.18, 0.3) * (1.0 - smoothstep(1.36, 1.66, t)) if _end.y <= 0.0 else 0.0, "power": 0.92 * _alive()})
		tune(_drops, {"t": b})
		tune(_wash, {"t": t - 0.14})
		if _prey != null:
			var ride := land(t, HIT, HIT + 0.17, 0.3)
			_prey.visible = struck and b < 0.24 and not held
			_prey.transform = Transform3D(Basis(Vector3.RIGHT, 0.30 * ride) * Basis(Vector3.UP, -_roll + 9.0 * maxf(b, 0.0) * ride), Forge.place(_ground.x, _ground.y, 3 + 116 * ride))
			tune(_prey, {"dim": 0.95})
		_boom(b, 0.22, 99.0)
		if not _parts.is_empty():
			_scatter(b - 0.24 if struck else -1.0, 58.0, 26.0)
			for part: Array in _parts: (part[0] as Node3D).position.y += 108 * S * (1.0 - smoothstep(0.24, 0.86, b))


## El archidemonio: despliega las alas, desgarra el aire con las garras y se abre una grieta que se traga la carta.
class Archfiend extends Body.Champion:
	const HIT := 0.88
	const ENDS := 2.1
	const BREAKS := 0.0
	const RIFT := "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;" + Forge.NOISE + """
uniform vec3 tone : source_color;
uniform float t = 0.0;
uniform float open = 0.0;
uniform float long = 0.0;
uniform float power = 1.0;
void fragment() {
	vec2 q = (UV * 2.0 - 1.0) * vec2(1.0, 1.25);
	float y = q.y / max(long, 0.01);
	if (abs(y) > 1.0) discard;
	float jag = (noise(vec2(q.y * 5.0, 3.0)) - 0.5) * 0.34 + (noise(vec2(q.y * 17.0, 9.0)) - 0.5) * 0.10;
	float w = open * 0.40 * pow(max(1.0 - y * y, 0.0), 0.8) * (0.55 + 0.9 * noise(vec2(q.y * 6.0, q.x > jag * 0.7 ? 21.0 : 5.0)));
	float d = abs(q.x - jag * 0.7) - w;
	float in_ = smoothstep(0.012, -0.012, d);
	float a = atan(q.y, q.x);
	float r = length(q);
	float g = a + 2.2 * log(max(r, 0.05)) - t * 1.6;
	float n = noise(vec2(cos(g), sin(g)) * 2.4 + r * 3.0) * 0.6 + noise(q * 7.0 - t * 0.6) * 0.4;
	float star = step(0.985, noise(floor(q * 60.0) * 7.31)) ;
	vec3 deep = vec3(0.012, 0.0, 0.014) + tone * pow(max(n, 0.0), 3.0) * 1.3 * smoothstep(-0.36, -0.02, d) + vec3(1.0, 0.7, 0.8) * star * 0.7;
	float rim = smoothstep(0.035, 0.0, abs(d));
	float heat = smoothstep(0.22, 0.0, d) * (1.0 - in_);
	vec3 c = deep * in_ + mix(tone, vec3(1.0), 0.65) * rim * 1.5 + tone * heat * heat * 0.7;
	ALBEDO = c * power;
	ALPHA = clamp(in_ + rim + heat * 0.55, 0.0, 1.0) * power;
}
"""
	var _wings := []
	var _rift: MeshInstance3D
	var _claws := []
	var _bolts := []
	var _prey: MeshInstance3D
	var _roll := 0.0
	var _drink: MultiMeshInstance3D
	var _tail_: Node3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.08, 0.36)))
		_summon(dress, 1.0, Color(1.0, 0.75, 0.25), {"until": 0.16}, Color(0.26, 0.06, 0.14))
		_body = _part(["fiend"], _build_body)
		_portal()
		for s: float in [-1.0, 1.0]: _wings.append([_part(["fiend wing", s], _build_wing.bind(s), _body), s])
		_give_arms("fiend", _build_arm, _build_cuff, _build_palm)
		_rift = _floor(Vector2(190, 210), RIFT, {"tone": tone}, 2.6)
		_rift.transform.basis = Basis(Vector3.UP, 0.42)
		for i in 10: _claws.append(bolt(Vector3.ZERO, Vector3.UP, 5.0, 1.5, tone.lerp(Color.WHITE, 0.35)))
		_drink = cubes(GATHER, 110, shades(tone), {"on": 0.0}, _end + Vector3(0, 6, 0) * S)


	func take(art: Texture2D, roll: float) -> void:
		_prey = f.card(art)
		_roll = roll
		tune(_prey, {"still": 1.0, "edge": tone})


	func _hide_() -> ShaderMaterial: return f.metal(Color(0.34, 0.05, 0.10), 0.36, 0.15, 0.50)
	func _plate_() -> ShaderMaterial: return f.metal(Color(0.07, 0.05, 0.08), 0.24, 0.5, 0.85)
	func _bone_() -> ShaderMaterial: return f.metal(Color(0.70, 0.62, 0.52), 0.30, 0.25, 0.45)


	func _build_body(n: Node3D) -> void:
		_turn(n, [[-24, 12, 9, 9], [-4, 9.6, 7, 7.4], [8, 10.2, 7, 7.8], [20, 14, 8, 9.2], [31, 19.4, 9.4, 11.4], [40, 20.6, 9.6, 11.6], [48, 17, 8.8, 9], [54, 10, 7, 7], [60, 7, 6.4, 6.2]], _hide_())
		for s: float in [-1.0, 1.0]:
			_plate(n, _both([[0.6, 6], [8, 8.4], [16.4, 5], [15, -3.4], [8, -7.4], [0.6, -5]], s), 2.6, _hide_(), Vector3(0, 38, 10.0), Basis(Vector3.UP, s * 0.20) * Basis(Vector3.RIGHT, -0.12), 1.5)
			for k in 4: _plate(n, _both([[0.4, 2.8], [6.2, 3.6], [5.4, -1.6], [0.4, -3.2]], s), 1.4, _hide_(), Vector3(0, 25 - k * 6.2, 7.8 - k * 0.3), Basis(Vector3.UP, s * 0.18), 0.6)
			# Costillar de placas negras.
			for k in 4: _taper(n, [Vector3(s * 17.5, 36 - k * 6.6, 1), Vector3(s * 16.8, 33 - k * 6.4, 8.6), Vector3(s * 11.5, 30 - k * 6.2, 11.6 - k * 0.7), Vector3(s * 7.0, 29.4 - k * 6.2, 11.6 - k * 0.8)], 1.7, 0.15, _plate_(), 14, 0.9)
			_shell(n, [[-7, 7, 5.6, 2, 0], [2, 11, 8.8, 2, 0.4], [11, 9.6, 6.6, 1.6, 0.4], [19, 5.4, 3.4, 1, 1.2], [30, 0.3, 0.3, 0.3, 5.0]], s, Vector3(s * 16.5, 47, 0), 0.16, _plate_(), _bone_(), 0.7)
			for k in 2: _taper(n, [Vector3(s * (18 + k * 7), 54 - k * 2, 0), Vector3(s * (20 + k * 9), 62, 0), Vector3(s * (24 + k * 10), 68 - k * 2, -1), Vector3(s * (24 + k * 10), 78 - k * 5, -2)], 2.4, 0.1, _bone_(), 14)
			# Cuernos de carnero hacia arriba y ojos.
			_taper(n, [Vector3(s * 4.6, 77, 1.5), Vector3(s * 17, 86, 3), Vector3(s * 23, 97, -1), Vector3(s * 14.5, 113, -5)], 3.8, 0.12, _bone_(), 26, 0.8)
			for k in 5:
				var c := curve(Vector3(s * 4.6, 77, 1.5), Vector3(s * 17, 86, 3), Vector3(s * 23, 97, -1), Vector3(s * 14.5, 113, -5), 0.08 + k * 0.10)
				_hoop(n, c, 3.7 - k * 0.38, 0.5, _plate_(), Forge.span(c, c + Vector3(s * (1.0 - k * 0.2), 0.8 + k * 0.1, 0)).basis.orthonormalized())
			_taper(n, [Vector3(s * 5.2, 72, 0), Vector3(s * 9, 74, -1), Vector3(s * 12, 76.5, -2), Vector3(s * 16, 81, -4)], 1.8, 0.1, _hide_(), 10, 0.9, 0.5)
			_plate(n, _both([[0.7, -0.7], [4.7, 1.9], [4.3, -0.3], [2.0, -1.5]], s), 0.8, f.slot(0), Vector3(0, 70.8, 6.7), Basis(Vector3.UP, s * 0.30), 0.1, false)
			_plate(n, _both([[0.3, -0.4], [5.6, 3.6], [5.8, 2.0], [0.4, -1.9]], s), 1.5, _plate_(), Vector3(0, 72.0, 6.8), Basis(Vector3.UP, s * 0.28), 0.3)
			for k in 3: _taper(n, [Vector3(s * (0.9 + k * 1.3), 65.6, 7.6 - k * 0.6), Vector3(s * (0.9 + k * 1.3), 64.4, 8.2 - k * 0.6), Vector3(s * (0.9 + k * 1.3), 63.4, 8.2 - k * 0.6), Vector3(s * (0.8 + k * 1.2), 61.6 + (0.0 if k == 1 else 1.0), 7.8 - k * 0.6)], 0.62, 0.05, chrome(), 6)
		_turn(n, [[58.6, 2.0, 3, 4.0, -3.0], [61, 4.0, 5, 5.6, -1.4], [65, 5.4, 6.4, 6.8, -0.4], [70, 6.0, 7, 6.6, 0], [75, 6.2, 7, 6.0, 0], [79, 5.0, 5.6, 4.6, 0], [82, 1.6, 2, 1.6, 0]], _hide_())
		_plate(n, [[-4.0, 0.6], [0, 1.5], [4.0, 0.6], [3.0, -2.0], [0, -2.7], [-3.0, -2.0]], 0.7, f.slot(1), Vector3(0, 64.2, 6.6), Basis.IDENTITY, 0.1, false)
		_taper(n, [Vector3(0, 71, 6.6), Vector3(0, 69.4, 8.2), Vector3(0, 68, 8.6), Vector3(0, 66.8, 7.2)], 0.7, 1.05, _hide_(), 8)
		_taper(n, [Vector3(0, 60.4, 6.4), Vector3(0, 57, 8.6), Vector3(0, 53, 8.8), Vector3(0, 48, 11)], 1.6, 0.1, _plate_(), 12)
		# La brasa del pecho y sus venas.
		_plate(n, [[0, 7], [3.6, 1], [0, -8], [-3.6, 1]], 1.2, f.slot(1), Vector3(0, 38, 11.6), Basis.IDENTITY, 0.6, false)
		for s: float in [-1.0, 1.0]:
			_wire(n, [Vector3(s * 3.4, 39, 12.6), Vector3(s * 8, 42.6, 13.2), Vector3(s * 13, 41, 11.8), Vector3(s * 16, 45, 9)], 0.4, f.slot(1))
			_wire(n, [Vector3(s * 1.6, 31, 11.0), Vector3(s * 4.6, 26, 9.8), Vector3(s * 2.0, 18, 9.6), Vector3(s * 5.6, 8, 8.4)], 0.4, f.slot(1))


	func _build_arm(n: Node3D) -> void:
		_turn(n, [[-12, 5.8, 5.8, 5.8], [-3, 6.6, 6.4, 6.6], [5, 5.6, 5.4, 5.8], [12, 4.4, 4.4, 4.4]], _hide_())


	func _build_cuff(n: Node3D) -> void:
		_turn(n, [[-13, 4.4, 4.4, 4.4], [-5, 5.8, 5.6, 5.6], [6, 3.9, 3.9, 3.9], [12, 3.4, 3.4, 3.4]], _hide_())
		_turn(n, [[-6, 6.3, 6.3, 6.3], [8, 4.3, 4.3, 4.3]], _plate_())
		for k in 3: _taper(n, [Vector3(0, 5 - k * 6, -4), Vector3(0, 3 - k * 6, -8), Vector3(0, -1 - k * 6, -11), Vector3(0, -7 - k * 6, -13)], 1.8, 0.1, _bone_(), 10, 0.9, 1.0, Vector3(1, 0, 0))


	func _build_palm(n: Node3D) -> void:
		_grab(n, _hide_(), 1.35, 10.6, 0.34, 0.45, _bone_())


	## Ala de murcielago hacia s*X.
	func _build_wing(n: Node3D, s: float) -> void:
		var film := f.metal(Color(0.30, 0.02, 0.07), 0.42, 0.10, 0.35)
		var wrist := Vector3(s * 38, 34, 0)
		var tips := [Vector3(s * 88, 40, 0), Vector3(s * 84, 0, 0), Vector3(s * 62, -30, 0), Vector3(s * 32, -42, 0)]
		var edge := PackedVector2Array([Vector2(0, 2), Vector2(s * 18, 26), Vector2(wrist.x, wrist.y)])
		for i in 4:
			var tip: Vector3 = tips[i]
			edge.append(Vector2(tip.x, tip.y))
			var next: Vector3 = tips[i + 1] if i < 3 else Vector3(s * 4, -26, 0)
			for u: float in [0.25, 0.5, 0.75]:
				var p := tip.lerp(next, u)
				var pull := 0.24 * sin(u * PI)
				p = p.lerp(wrist * 0.6, pull)
				edge.append(Vector2(p.x, p.y))
		edge.append(Vector2(s * 4, -26))
		_sheet(n, edge, film, Vector3(0, 0, -1.0))
		_taper(n, [Vector3(0, 0, 0), Vector3(s * 10, 18, 1), Vector3(s * 22, 32, 1), wrist], 3.0, 2.0, _hide_(), 16)
		for tip: Vector3 in tips:
			_taper(n, [wrist, wrist.lerp(tip, 0.3) + Vector3(0, 5, 1), wrist.lerp(tip, 0.7) + Vector3(0, 4, 1), tip], 1.7, 0.25, _plate_(), 18)
			_wire(n, [wrist.lerp(tip, 0.10) + Vector3(0, 0.6, 1.7), wrist.lerp(tip, 0.45) + Vector3(0, 3.6, 2.0), wrist.lerp(tip, 0.86) + Vector3(0, 1.6, 0.8)], 0.30, f.slot(1))
		_taper(n, [wrist, wrist + Vector3(s * 1, 6, 1), wrist + Vector3(s * 3, 11, 2), wrist + Vector3(s * 9, 15, 3)], 2.0, 0.1, _bone_(), 10)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.76)
		var open := land(t, 0.22, 0.52, 0.7) * (1.0 - smoothstep(1.36, 1.66, t))
		var dig := smoothstep(0.52, 0.70, t)                                     # junta las garras
		var tear := land(t, 0.76, 0.92, 0.5) * (1.0 - smoothstep(1.30, 1.52, t))  # y desgarra
		_stand(t, Vector3(0, 20, 4), 122.0, Basis(Vector3.RIGHT, 0.10 * dig * (1.0 - tear) - 0.10 * tear) * Basis(Vector3.BACK, -_m * 0.06 * tear), 0.70, 1.80)
		for q: Array in _wings:
			var s: float = q[1]
			(q[0] as Node3D).transform = Transform3D(Basis(Vector3.BACK, s * (lerpf(-0.9, 0.16, open) + 0.05 * sin(now * 3.0) + 0.10 * tear - 0.12 * dig * (1.0 - tear))) * Basis(Vector3.UP, s * lerpf(1.2, 0.10, open)) * Basis.from_scale(Vector3.ONE * lerpf(0.3, 1.0, open)), Vector3(s * 8, 44, -9) * S)
		for key: String in ["R", "L"]:
			var s := _m if key == "R" else -_m
			var low := Vector3(s * 33, 22, 12)
			var close_ := Vector3(s * 7 + _m * 6, 62, 32)
			var wide := Vector3(s * 47, 58, 16)
			var wrist := low.lerp(close_, dig).lerp(wide, tear)
			_reach(key, Vector3(s * 19, 46, 0), wrist, Vector3(s, -1, -0.2), 25, 25, Vector3(s * 0.3, 1, 0.3).lerp(Vector3(-s * 0.25, 1, 0.2), dig).lerp(Vector3(s * 0.55, 1, 0.1), tear), Vector3(0, 0.1, 1).lerp(Vector3(-s, 0, 0.35), dig * (1.0 - 0.5 * tear)))
		_eyes.set_shader_parameter("power", 1.2 + 1.2 * dig)
		_core.set_shader_parameter("power", 0.5 + 0.2 * sin(now * 7.0) + 1.0 * dig * (1.0 - smoothstep(1.2, 1.5, t)))
		# La grieta y los rayos que la abren.
		var b := t - HIT
		var slit := smoothstep(0.66, 0.84, t)
		var gape := land(t, 0.80, 0.96, 0.6) * (1.0 - smoothstep(1.22, 1.36, t))
		tune(_rift, {"t": now, "long": slit * (1.0 - 0.7 * smoothstep(1.26, 1.40, t)), "open": 0.05 + gape, "power": (1.0 - smoothstep(1.32, 1.44, t)) * (_alive() if t > HIT else left) if _end.y <= 0.0 else 0.0})
		_rift.visible = slit > 0.0 and t < 1.46
		var up := Basis(Vector3.UP, 0.42)
		for i in _claws.size():
			var s := -1.0 if i % 2 == 0 else 1.0
			var hand: Vector3 = _body.transform * (_limbs["handR" if s == _m else "handL"] as Node3D).position
			var goal_ := _end + up * Vector3(s * 26 * gape, 4, lerpf(-70, 70, (i / 2) / 4.0)) * S
			tune(_claws[i], {"a": hand / S, "b": goal_ / S, "t": now + i * 1.7, "power": 0.75 * swell(t, 0.62, 0.72, 1.00, 1.12) * left * float((i + int(now * 16.0)) % 3 != 0)})
		tune(_drink, {"t": now, "on": 1.4 * swell(t, HIT, HIT + 0.04, 1.18, 1.28) * _alive()})
		if _prey != null:
			var sink := clampf((b - 0.02) / 0.30, 0.0, 1.0)
			var e := sink * sink
			_prey.visible = struck and sink < 0.99 and not held
			_prey.transform = Transform3D(Basis(Vector3.UP, -_roll - 2.6 * e) * Basis(Vector3(1, 0, 0.5).normalized(), 1.1 * sink) * Basis.from_scale(Vector3.ONE * lerpf(1.0, 0.06, e)), Forge.place(_ground.x, _ground.y, 5 + 16 * sin(sink * PI) * (1.0 - sink)))
			tune(_prey, {"dim": 0.95 * (1.0 - 0.75 * e)})
		var shut := t - 1.32
		tune(_spark, {"t": shut})
		tune(_smoke, {"t": b - 0.02})
		_ripple(_wave, (shut - 0.0) / 0.40, 0.3, 2.8, 1.5)
		Forge.dial(_halo, 0.24 * (swell(t, 0.80, 0.86, 0.90, 1.1) + swell(shut, -0.02, 0.03, 0.06, 0.26)) * _alive())
		_shine.light_energy = 0.4 * swell(t, 0.78, 0.86, 1.3, 1.5) * _alive()
