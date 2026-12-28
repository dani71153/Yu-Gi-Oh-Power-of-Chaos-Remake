extends RefCounted
## Campeones de Kaiba (Pen K34): dios del trueno y rey no muerto.

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Body := preload("res://scenes/duel/duel_champions_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## El dios del trueno: los ocho tambores de su aro se encienden uno a uno, golpea y el cielo cae sobre la carta.
class Raijin extends Body.Champion:
	const HIT := 0.84
	const ENDS := 2.1
	const BREAKS := 0.02
	const DRUMS := 8
	var _drums := []
	var _skins := []
	var _sticks := []
	var _arcs := []
	var _sky := []
	var _forks := []
	var _ground_ := []
	var _burn: MeshInstance3D
	var _cloud: MultiMeshInstance3D
	var _column := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.40, 0.62, 1.0)))
		_summon(dress, 1.0, Color(1.0, 0.86, 0.30), {"reach": 180.0, "until": 0.2}, Color(0.20, 0.24, 0.36))
		_lit = 1.3
		_body = _part(["raijin"], _build_body)
		_give_arms("raijin", _build_arm, _build_cuff, _build_fist)
		for k: String in ["L", "R"]: _sticks.append(_part(["raijin stick"], _build_stick, _body))
		for i in DRUMS:
			var glow := f.lamp_paint(Color(1.0, 0.82, 0.25), 0.1)
			_skins.append(glow)
			_drums.append(f.model(["k34 raijin drum"], _build_drum, Transform3D.IDENTITY, _body, [glow, glow]))
			_arcs.append(bolt(Vector3.ZERO, Vector3.UP, 3.4, 1.4, tone.lerp(Color.WHITE, 0.5)))
		for i in 5: _sky.append(bolt(Vector3.ZERO, Vector3.UP, 13.0, [5.0, 3.6, 3.0, 2.2, 2.0][i], tone.lerp(Color.WHITE, 0.55)))
		for i in 6: _forks.append(bolt(Vector3.ZERO, Vector3.UP, 7.0, 1.5, tone.lerp(Color.WHITE, 0.4)))
		for i in 9: _ground_.append(bolt(Vector3.ZERO, Vector3.UP, 6.0, 1.7, tone.lerp(Color.WHITE, 0.4)))
		_burn = _floor(Vector2(190, 190), Base.CRACKS, {"tone": tone})
		_cloud = smoke(60, spot(0, 22, 4), {"tone": Color(0.22, 0.27, 0.42), "ring": 26.0, "loops": true, "until": 99.0, "life": 0.9, "climb": 12.0, "drift": 16.0, "size": 34.0, "power": 0.0})
		_column = [laser(20.0, tone), laser(7.0, Color.WHITE)]


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.2, 2.0], [0.9, -10.0], [2.0, 6.0], [2.7, -4.0]])


	func _hide_() -> ShaderMaterial: return f.metal(Color(0.13, 0.18, 0.36), 0.40, 0.15, 0.45)
	func _gold() -> ShaderMaterial: return f.metal(Color(0.96, 0.66, 0.22), 0.24, 0.3, 0.92)
	func _dark_() -> ShaderMaterial: return f.metal(Color(0.07, 0.08, 0.13), 0.28, 0.5, 0.88)
	func _mane() -> ShaderMaterial: return f.metal(Color(0.74, 0.80, 0.95), 0.36, 0.1, 0.45)


	func _build_body(n: Node3D) -> void:
		_turn(n, [[-22, 13, 9, 9], [-6, 11.4, 8, 8.4], [6, 11, 7.2, 8], [18, 13.6, 7.8, 9], [30, 18.8, 9, 11], [40, 20, 9.4, 11.4], [48, 16.6, 8.4, 8.6], [54, 9.6, 6.8, 6.6], [60, 6.8, 6, 5.8]], _hide_())
		for s: float in [-1.0, 1.0]:
			_plate(n, _both([[0.6, 6], [8, 8.4], [16.4, 5], [15, -3.4], [8, -7.4], [0.6, -5]], s), 2.6, _hide_(), Vector3(0, 38, 9.8), Basis(Vector3.UP, s * 0.20) * Basis(Vector3.RIGHT, -0.12), 1.5)
			for k in 3: _plate(n, _both([[0.5, 2.6], [6.6 - k * 0.5, 3.2], [6.0 - k * 0.5, -1.8], [0.5, -2.8]], s), 2.0, _hide_(), Vector3(0, 26 - k * 6.2, 9.4 - k * 0.8), Basis(Vector3.UP, s * 0.20), 0.9)
			for k in 3: _taper(n, [Vector3(s * 14.6, 30 - k * 5, 5.4), Vector3(s * 12.6, 28 - k * 5, 8.4), Vector3(s * 10.2, 25.6 - k * 5, 8.8), Vector3(s * 7.4, 23 - k * 5, 8.4)], 1.7, 0.3, _hide_(), 12)
			# Collar de cuentas.
			for k in 6:
				var a := k / 5.5
				_blob(n, Vector3(s * 13.0 * sin(a * 1.5), 34.6 + 15.0 * a * a, 13.4 - 6.0 * a * a), Vector3(1.9, 1.9, 1.9), _gold() if k % 2 == 0 else f.slot(1))
			# Rayo tatuado, hombreras y faldon de laminas.
			_plate(n, _both([[4, 7], [9, 7], [7.4, 2.6], [11, 2.6], [3, -7], [5.4, -0.6], [2, -0.6]], s), 1.0, f.slot(1), Vector3(s * 1.6, 38, 12.4), Basis(Vector3.UP, s * 0.20) * Basis(Vector3.RIGHT, -0.12), 0.1, false)
			for k in 3: _shell(n, [[-6, 6.6, 5.4, 2, 0], [2, 10.4 - k, 8.2 - k, 2, 0.4], [10, 9.2 - k, 6.0 - k, 1.6, 0.2], [17 - k, 5.6 - k, 2.4, 1, -0.6], [20 - k, 2.4, 0.6, 0.6, -1.4]], s, Vector3(s * (16.6 + k), 48 - k * 5, 0), 0.06 - 0.28 * k, _dark_(), _gold(), 0.8)
			for k in 3: _trimmed(n, _both([[-4.4, 5], [4.4, 5], [5, -7], [0, -10], [-5, -7]], s), 1.4, _dark_(), _gold(), Vector3(s * (3 + k * 6.2), -4 + k * 1.4, 9.8 - k * 2.2), Basis(Vector3.UP, s * 0.36 * k), 0.6)
			# Cuernos, orejas, cejas, colmillos.
			_taper(n, [Vector3(s * 3.8, 79, 4), Vector3(s * 6, 86, 7), Vector3(s * 9.4, 91, 6), Vector3(s * 8, 99, 3)], 2.3, 0.1, _gold(), 16)
			_plate(n, _both([[0.7, -0.6], [4.8, 2.0], [4.4, -0.2], [2.0, -1.5]], s), 0.8, f.slot(0), Vector3(0, 70.4, 6.8), Basis(Vector3.UP, s * 0.30), 0.1, false)
			_taper(n, [Vector3(s * 0.6, 71.4, 7.6), Vector3(s * 3.4, 73.4, 8.2), Vector3(s * 6, 76.4, 6.6), Vector3(s * 10, 81, 4)], 1.5, 0.15, _mane(), 12)
			_taper(n, [Vector3(s * 2.8, 63.6, 7.4), Vector3(s * 3.0, 66, 8.8), Vector3(s * 3.4, 68, 8.8), Vector3(s * 3.8, 70, 8)], 0.8, 0.06, chrome(), 8)
			_taper(n, [Vector3(s * 5.6, 70, 0), Vector3(s * 9, 72, -1), Vector3(s * 12, 75, -2), Vector3(s * 15, 80, -3)], 1.8, 0.1, _hide_(), 10, 0.9, 0.5)
			# Banda de seda que flota por detras, con el canto de oro.
			var silk := f.metal(Color(0.34, 0.02, 0.06), 0.55, 0.1, 0.30)
			for q: Array in [[Vector3(s * 13, 52, -9), Vector3(s * 34, 78, -14), Vector3(s * 54, 52, -12), Vector3(s * 47, 14, -8)], [Vector3(s * 47, 14, -8), Vector3(s * 42, -8, -4), Vector3(s * 62, -14, 0), Vector3(s * 52, -36, 12)]]:
				for i in 26:
					var c := curve(q[0], q[1], q[2], q[3], i / 26.0)
					var d := curve(q[0], q[1], q[2], q[3], (i + 1) / 26.0)
					var side := (d - c).normalized().cross(Vector3(0, 0, 1)) * (4.2 if i > 0 or q[0].y < 50 else 3.0)
					var fold := Vector3(0, 0, 2.0 * sin(i * 0.7 + s))
					_ribbon(n, [c - side + fold, c + side - fold, d + side - Vector3(0, 0, 2.0 * sin((i + 1) * 0.7 + s)), d - side + Vector3(0, 0, 2.0 * sin((i + 1) * 0.7 + s))], silk)
				for e: float in [-1.0, 1.0]:
					_wire(n, range(27).map(func(i: int) -> Vector3:
						var c := curve(q[0], q[1], q[2], q[3], i / 27.0)
						var d := curve(q[0], q[1], q[2], q[3], (i + 1) / 27.0)
						return c + (d - c).normalized().cross(Vector3(0, 0, 1)) * 4.2 * e - Vector3(0, 0, 2.0 * sin(i * 0.7 + s)) * e), 0.45, _gold())
		# Faja y soga trenzada con tiras de papel en zigzag.
		_turn(n, [[-5, 12.4, 9, 9.4], [0, 12.6, 9, 9.8], [8, 11.8, 8.4, 9.2], [10, 11.2, 8, 8.6]], f.metal(Color(0.34, 0.02, 0.06), 0.55, 0.1, 0.30))
		for y: float in [-4.6, 9.4]: _wire(n, range(41).map(func(i: int) -> Vector3: return Vector3(sin(i * TAU / 40) * 12.4, y, cos(i * TAU / 40) * 9.4)), 0.6, _gold())
		var rope := f.metal(Color(0.62, 0.55, 0.38), 0.62, 0.1, 0.25)
		for k in 34:
			var a := k * TAU / 34.0
			_blob(n, Vector3(sin(a) * 13.4, 2.4, cos(a) * 10.4), Vector3(1.2, 3.0, 1.9), rope, Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.75))
		for x: float in [-8.0, 0.0, 8.0]:
			for k in 4: _plate(n, [[-1.4, 1.8], [1.4, 1.2], [1.4, -1.8], [-1.4, -1.2]], 0.5, f.metal(Color(0.70, 0.72, 0.78), 0.6, 0.1, 0.2), Vector3(x + (0.9 if k % 2 == 0 else -0.9), -2.6 - k * 2.9, 13.2 - absf(x) * 0.34), Basis(Vector3.UP, x * 0.06), 0.1)
		_turn(n, [[58.6, 2.4, 3, 4.4, -2.6], [61, 4.6, 5, 6.0, -1.2], [66, 6.0, 6.6, 7.0, -0.2], [71, 6.4, 7, 6.8, 0], [76, 6.2, 6.8, 6, 0], [81, 4, 4.4, 3.6, 0]], _hide_())
		_taper(n, [Vector3(0, 71, 6.8), Vector3(0, 69, 8.6), Vector3(0, 67.8, 9.4), Vector3(0, 66.2, 7.6)], 0.8, 1.5, _hide_(), 8)
		_plate(n, [[-4.2, 1.0], [0, 0.2], [4.2, 1.0], [3.4, -2.2], [0, -3.0], [-3.4, -2.2]], 0.8, _dark_(), Vector3(0, 63.4, 7.0), Basis.IDENTITY, 0.2)
		for k in 6: _plate(n, [[-0.6, 0.7], [0.6, 0.7], [0.5, -0.9], [-0.5, -0.9]], 1.2, chrome(), Vector3((k - 2.5) * 1.3, 63.2, 7.0), Basis.IDENTITY, 0.1)
		_build_back(_rear(n))
		# Melena de punta y banda dorada.
		_hoop(n, Vector3(0, 76.6, 0.2), 6.9, 1.1, _gold(), Basis(Vector3.RIGHT, 0.14))
		_blob(n, Vector3(0, 78.4, 7.2), Vector3(1.8, 1.8, 1.0), f.slot(1), Basis.IDENTITY, false)
		for k in 15:
			var a := lerpf(-1.9, 1.9, k / 14.0)
			var l := 25.0 + 7.0 * sin(k * 2.7) - 3.4 * absf(a)
			var way := Vector3(sin(a), cos(a), -0.12)
			var root := Vector3(sin(a) * 5.0, 77 + cos(a) * 4.0, -1.0 - absf(a))
			_taper(n, [root, root + way * l * 0.35 + Vector3(sin(k * 1.3) * 3, 0, 2), root + way * l * 0.7 - Vector3(sin(k * 1.3) * 3, 0, 0), root + way * l], 2.9, 0.1, _mane(), 16, 0.8, 0.7)


	## Espalda ancha con los remolinos del trueno tatuados, lazo de seda y la melena que cae.
	func _build_back(n: Node3D) -> void:
		for s: float in [-1.0, 1.0]:
			_plate(n, _both([[1.0, 7], [9, 9.6], [16, 6], [15, -3], [8, -9], [1.0, -4]], s), 2.6, _hide_(), Vector3(0, 40, 7.6), Basis(Vector3.UP, s * 0.22) * Basis(Vector3.RIGHT, -0.10), 1.5)
			_plate(n, _both([[1.6, 9], [13, 10], [10.4, -2], [5, -12], [1.6, -12]], s), 2.0, _hide_(), Vector3(0, 23, 6.6), Basis(Vector3.UP, s * 0.26), 1.4)
			for k in 5: _blob(n, Vector3(s * 2.3, 32 - k * 5.0, 8.6 - 0.2 * k), Vector3(1.9, 2.8, 1.5), _hide_())
			for k in 3: _trimmed(n, _both([[-4.4, 5], [4.4, 5], [5, -7], [0, -10], [-5, -7]], s), 1.4, _dark_(), _gold(), Vector3(s * (3 + k * 6.2), -4 + k * 1.4, 9.4 - k * 2.2), Basis(Vector3.UP, s * 0.36 * k), 0.6)
			# Lazo de la faja.
			var silk := f.metal(Color(0.34, 0.02, 0.06), 0.55, 0.1, 0.30)
			_taper(n, [Vector3(s * 1.5, 4, 11), Vector3(s * 10, 15, 14), Vector3(s * 19, 9, 13), Vector3(s * 4, 3, 12)], 1.6, 3.4, silk, 22, 0.8, 0.45)
			_taper(n, [Vector3(s * 1.5, 3, 11.6), Vector3(s * 5, -6, 14), Vector3(s * 5, -16, 13), Vector3(s * 10, -26, 14)], 1.6, 3.2, silk, 18, 0.8, 0.35)
		_blob(n, Vector3(0, 3.6, 12.4), Vector3(3.0, 3.2, 2.2), _gold())
		for k in 3:
			var g := k * TAU / 3 + PI / 2
			var eye := Vector3(cos(g) * 5.2, 38 + sin(g) * 5.2, 11.4)
			_blob(n, eye, Vector3(3.0, 3.0, 0.9), f.slot(1), Basis.IDENTITY, false)
			_taper(n, [eye + Vector3(cos(g) - sin(g), sin(g) + cos(g), 0) * 0.7, Vector3(cos(g + 0.7) * 8.2, 38 + sin(g + 0.7) * 8.2, 11.4), Vector3(cos(g + 1.2) * 9.4, 38 + sin(g + 1.2) * 9.4, 11.2), Vector3(cos(g + 1.9) * 10.2, 38 + sin(g + 1.9) * 10.2, 10.8)], 2.2, 0.25, f.slot(1), 16, 0.9, 0.4)
		for k in 9:
			var x := (k - 4) * 1.5
			_taper(n, [Vector3(x, 78 - absf(x) * 0.5, 5.6 - absf(x) * 0.3), Vector3(x * 1.6, 74, 13.5), Vector3(x * 2.4, 64, 13.0), Vector3(x * 3.2, 52 + 2.4 * absf(k - 4) + 3 * sin(k * 2.3), 16.5)], 2.7, 0.1, _mane(), 16, 0.8, 0.8)


	## Trozo de cinta: cuadrilatero de dos caras.
	func _ribbon(n: Node3D, q: Array, skin: Material) -> void:
		var tool := Forge._start()
		var out: Vector3 = ((q[1] as Vector3) - (q[0] as Vector3)).cross((q[3] as Vector3) - (q[0] as Vector3)).normalized()
		for s: float in [1.0, -1.0]:
			for p: Vector3 in q:
				tool.set_uv(Vector2(p.x, p.y) * 0.01)
				tool.set_normal(out * s)
				tool.add_vertex((p + out * 0.1 * s) * S)
		for j: int in [0, 2, 1, 0, 3, 2, 4, 5, 6, 4, 6, 7]: tool.add_index(j)
		f.add(tool.commit(), skin, Transform3D.IDENTITY, n)


	func _build_arm(n: Node3D) -> void:
		_turn(n, [[-11, 5.8, 5.8, 5.8], [-3, 6.6, 6.4, 6.6], [5, 5.8, 5.6, 6], [11, 4.4, 4.4, 4.4]], _hide_())
		_hoop(n, Vector3(0, 1, 0), 6.7, 1.0, _gold())


	func _build_cuff(n: Node3D) -> void:
		_turn(n, [[-12, 4.4, 4.4, 4.4], [-5, 5.8, 5.6, 5.6], [6, 4.0, 4.0, 4.0], [11, 3.6, 3.6, 3.6]], _hide_())
		_turn(n, [[-3, 6.2, 6.2, 6.2], [9, 4.7, 4.7, 4.7]], _dark_())
		for q: Array in [[-3.0, 6.2], [3.0, 5.6], [9.0, 4.8]]: _hoop(n, Vector3(0, q[0], 0), q[1], 0.8, _gold())


	func _build_fist(n: Node3D) -> void:
		_knuckles(n, _hide_(), 1.25)


	## Baqueta a lo largo de +Z.
	func _build_stick(n: Node3D) -> void:
		f.rod(Vector3(0, 0, -9) * S, Vector3(0, 0, 20) * S, 1.5, _dark_(), n)
		for k in 3: _hoop(n, Vector3(0, 0, -4 + k * 9), 1.8, 0.5, _gold(), Basis(Vector3.RIGHT, PI / 2))
		f.add(loft([[17, 2, 2, 2], [20, 4.2, 4.2, 4.2], [27, 4.6, 4.6, 4.6], [30, 3, 3, 3], [32, 0.4, 0.4, 0.4]], 20), _gold(), Transform3D.IDENTITY, n)
		for k in 6: _taper(n, [Vector3(cos(k * TAU / 6) * 4, sin(k * TAU / 6) * 4, 24), Vector3(cos(k * TAU / 6) * 5, sin(k * TAU / 6) * 5, 24), Vector3(cos(k * TAU / 6) * 6, sin(k * TAU / 6) * 6, 24), Vector3(cos(k * TAU / 6) * 7, sin(k * TAU / 6) * 7, 24.5)], 1.1, 0.1, chrome(), 6)


	## Tambor de dos caras, con los tres remolinos del trueno en cada una.
	func _build_drum(n: Node3D) -> void:
		_build_skin(n)
		_build_skin(_rear(n))
		_hoop(n, Vector3(0, 0, 0), 10.8, 0.8, _gold(), Basis(Vector3.RIGHT, PI / 2))
		f.add(loft([[-6.4, 9.0, 9.0, 9.0], [-3, 10.6, 10.6, 10.6], [3, 10.6, 10.6, 10.6], [6.4, 9.0, 9.0, 9.0]], 32), _dark_(), Transform3D.IDENTITY, n)


	func _build_skin(n: Node3D) -> void:
		_hoop(n, Vector3(0, 0, 6.4), 9.0, 1.3, _gold(), Basis(Vector3.RIGHT, PI / 2))
		f.add(f.tube(8.6, 8.6, 1.2, 36), f.metal(Color(0.20, 0.17, 0.12), 0.6, 0.1, 0.2), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, 6.2) * S), n)
		for k in 10: _blob(n, Vector3(cos(k * TAU / 10) * 9.4, sin(k * TAU / 10) * 9.4, 7.2), Vector3(0.7, 0.7, 0.6), chrome())
		for k in 3:
			var g := k * TAU / 3 + PI / 2
			var at_ := Vector3(cos(g) * 3.7, sin(g) * 3.7, 7.0)
			_blob(n, at_, Vector3(2.3, 2.3, 0.7), f.slot(0), Basis.IDENTITY, false)
			_taper(n, [at_ + Vector3(-sin(g), cos(g), 0) * 0.6 + Vector3(cos(g), sin(g), 0) * 0.6, Vector3(cos(g + 0.7) * 6.0, sin(g + 0.7) * 6.0, 7.0), Vector3(cos(g + 1.2) * 6.8, sin(g + 1.2) * 6.8, 7.0), Vector3(cos(g + 1.9) * 7.2, sin(g + 1.9) * 7.2, 7.0)], 1.7, 0.2, f.slot(0), 14, 0.9, 0.4)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.76)
		var out := _stand(t, Vector3(0, 18, 4), 128.0, Basis(Vector3.BACK, -_m * 0.05 * swell(t, 0.76, HIT, 1.1, 1.4)), 0.68, 1.82)
		tune(_cloud, {"t": now, "power": 0.34 * swell(t, 0.06, 0.2, 1.50, 1.80) * left})
		var ring_ := land(t, 0.18, 0.44, 0.6) * (1.0 - smoothstep(1.40, 1.66, t))
		# Un tambor cada vez; al final, todos.
		var step := (t - 0.40) / 0.040
		for i in DRUMS:
			var g := PI / 2 + (i + 0.5) * TAU / DRUMS + 0.18 * now * 0.6
			var hot := smoothstep(0.0, 0.6, step - i) * (1.0 - smoothstep(1.10, 1.40, t))
			var bump := swell(step, i, i + 0.4, i + 0.7, i + 2.0) + 0.9 * swell(t, HIT - 0.03, HIT, HIT + 0.02, HIT + 0.16)
			_skins[i].set_shader_parameter("power", 0.10 + 1.5 * hot + 1.6 * bump)
			(_drums[i] as Node3D).transform = Transform3D(Basis(Vector3.RIGHT, 0.0).scaled_local(Vector3.ONE * maxf(ring_ * (1.0 + 0.14 * bump), 0.01)), Vector3(cos(g) * 60 * ring_, 56 + sin(g) * 56 * ring_, -13) * S)
			(_drums[i] as Node3D).visible = ring_ > 0.03
			var g2 := g + TAU / DRUMS
			tune(_arcs[i], {"a": _world(Vector3(cos(g) * 60, 56 + sin(g) * 56, -6)) / S, "b": _world(Vector3(cos(g2) * 60, 56 + sin(g2) * 56, -6)) / S, "t": now + i, "power": 0.75 * hot * ring_ * left})
		# Baquetas: tocan a los lados y golpean juntas al frente.
		var up := smoothstep(0.62, 0.74, t) * (1.0 - smoothstep(1.2, 1.44, t))
		var hit_ := pow(clampf((t - 0.76) / (HIT - 0.76), 0.0, 1.0), 2.0) * (1.0 - smoothstep(1.02, 1.24, t))
		var roll_ := swell(t, 0.36, 0.42, 0.62, 0.70)
		var k := 0
		for key: String in ["R", "L"]:
			var s := _m if key == "R" else -_m
			var play := sin(t * 58.0 + (0.0 if s > 0 else PI)) * roll_
			var wrist := Vector3(s * 34, 44 + 9 * play, 16).lerp(Vector3(s * 24, 92, 6), up).lerp(Vector3(s * 9 + _m * 8, 58, 40), hit_)
			var way := Vector3(s * 0.75, 0.5 + 0.35 * play, 0.10).lerp(Vector3(-s * 0.15, 1, -0.25), up).lerp(Vector3(_m * 0.30, 0.75, 0.55), hit_).normalized()
			wrist = _reach(key, Vector3(s * 19, 46, 0), wrist, Vector3(s, -0.7, -0.2), 23, 24, way, Vector3(0, 0, 1))
			_limbs["hand" + key].transform.basis = look(way, Vector3(0, 0, 1))
			(_sticks[k] as Node3D).transform = Transform3D(look(way, Vector3(0, 0, 1)), wrist * S)
			k += 1
		_core.set_shader_parameter("power", 0.5 + 1.6 * smoothstep(0.4, 0.74, t) * (1.0 - smoothstep(1.1, 1.4, t)))
		_eyes.set_shader_parameter("power", 1.6)
		# El cielo cae dos veces.
		var b := t - HIT
		var goal_ := _end / S
		var strike := swell(b, -0.012, 0.0, 0.10, 0.17) + 0.8 * swell(b, 0.19, 0.20, 0.26, 0.34)
		var jump := floorf(now * 22.0)
		for i in _sky.size():
			var a := sin(jump * 1.9 + i * 2.4)
			tune(_sky[i], {"a": goal_ + Vector3(34 * a + (i - 2) * 16, 230, -54 + 14 * i), "b": goal_ + Vector3(sin(i * 2.2 + jump) * 7 * i, 1, cos(i * 1.7 + jump) * 8 * i), "t": now * 1.5 + i * 3.1, "power": 1.0 * strike * _alive()})
		for i in _forks.size():
			var u := 0.25 + 0.12 * i
			var from := goal_ + Vector3(sin(jump + i) * 8, 230 * (1.0 - u), -40 * (1.0 - u))
			tune(_forks[i], {"a": from, "b": from + Vector3((1 if i % 2 == 0 else -1) * (30 + 8 * i), -44, 16 * sin(i * 2.0)), "t": now * 1.3 + i, "power": 0.8 * strike * _alive()})
		for i in _ground_.size():
			var g := i * TAU / 9 + jump * 0.7
			tune(_ground_[i], {"a": goal_ + Vector3(0, 2, 0), "b": goal_ + Vector3(cos(g) * 68, 2, sin(g) * 58), "t": now + i, "power": 0.8 * swell(b, 0.0, 0.03, 0.26, 0.42) * _alive() if _end.y <= 0.0 else 0.0})
		for i in 2:
			stretch(_column[i], _end, _end + Vector3(0, 230, -30) * S)
			Forge.dial(_column[i], [0.22, 0.30][i] * strike * _alive())
		tune(_burn, {"age": maxf(b, 0.0), "open": clampf(b / 0.06, 0.0, 1.0) * (1.0 - smoothstep(0.45, 0.85, b)) * _alive() if _end.y <= 0.0 else 0.0})
		_boom(b, 0.30, 0.06)


## El rey no muerto: abre las costillas, suelta las almas que guarda y estas rodean la carta y la pudren.
class Lich extends Body.Champion:
	const HIT := 0.84
	const ENDS := 2.15
	const BREAKS := 0.0
	const CRUSH := 0.34
	const MANY := 7
	var _ribs := []
	var _ghosts := []
	var _robe := []
	var _jaw_: Node3D
	var _fires := []
	var _husk: MeshInstance3D
	var _pit: MeshInstance3D
	var _mist: MultiMeshInstance3D
	var _ash: MultiMeshInstance3D
	var _wraith: MeshInstance3D
	var _facing: Basis


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.16, 1.0, 0.56)))
		_summon(dress, 1.0, Color(0.45, 1.0, 0.72), {"fall": -20.0}, Color(0.14, 0.32, 0.24))
		_lit = 1.25
		_body = _part(["lich"], _build_body)
		_portal(92.0, 0.30)
		_jaw_ = _part(["lich jaw"], _build_jaw_, _body)
		for s: float in [-1.0, 1.0]: _ribs.append([_part(["lich ribs", s], _build_ribs.bind(s), _body), s])
		_give_arms("lich", _build_arm, _build_cuff, _build_palm)
		_robe = [_cloth(_body, {"deep": Color(0.005, 0.02, 0.022), "bright": Color(0.05, 0.17, 0.17), "edge": Color(0.75, 0.55, 0.18), "top": 56.0, "fall": 84.0, "w0": 21.0, "w1": 40.0, "bulge": -8.0, "notch": 0.0, "teeth": 0.20, "folds": 13.0}), _cloth(_body, {"deep": Color(0.005, 0.02, 0.022), "bright": Color(0.06, 0.20, 0.19), "edge": Color(0.75, 0.55, 0.18), "top": 2.0, "fall": 40.0, "w0": 5.4, "w1": 11.0, "bulge": 7.0, "notch": 0.0, "teeth": 0.24, "folds": 7.0})]
		_facing = Basis(Vector3.RIGHT, Vector3(0, sin(0.60), -cos(0.60)), Vector3(0, cos(0.60), sin(0.60)))
		for i in 4:
			var fire := fireball(1.0, i * 2.1)
			fire.material_override = Base.Flow._tinted(fire.material_override, tone)
			_fires.append(fire)
		var quad := QuadMesh.new()
		quad.size = Vector2(40, 80) * S
		for i in MANY:
			var node := f.add(quad, f.paint(Base.GHOST, {"tone": tone, "seed": i * 4.0, "power": 0.0}), Transform3D.IDENTITY, null, false)
			(node.material_override as ShaderMaterial).render_priority = 3
			_ghosts.append(node)
		var big := QuadMesh.new()
		big.size = Vector2(96, 192) * S
		_wraith = f.add(big, f.paint(Base.GHOST, {"tone": tone, "seed": 2.0, "power": 0.0}), Transform3D.IDENTITY, null, false)
		(_wraith.material_override as ShaderMaterial).render_priority = 4
		_pit = _floor(Vector2(150, 150), SWIRL, {"tone": tone, "hole": 0.30}, 1.6)
		_mist = smoke(56, _end + Vector3(0, 2, 0) * S, {"tone": Color(0.16, 0.46, 0.34), "ring": 40.0, "loops": true, "until": 99.0, "life": 0.9, "climb": 14.0, "drift": 24.0, "size": 34.0, "power": 0.0})
		_ash = _chunks(f.box(2.4, 2.0, 2.0, 0.4), 110, {"size": 0.8, "spin": 6.0, "deep": Color(0.05, 0.08, 0.06), "bright": Color(0.40, 0.52, 0.42)})


	func take(art: Texture2D, roll: float) -> void:
		var flat := PlaneMesh.new()
		flat.size = Vector2(50, 72) * S
		_husk = f.add(flat, f.paint(Base.BITTEN, {"art": art, "tone": tone, "radius": 0.0, "from": Vector2(0, 0)}), Transform3D(Basis(Vector3.UP, -roll), Forge.place(_ground.x, _ground.y, 1.8)), null, false)


	func _bone_() -> ShaderMaterial: return f.metal(Color(0.56, 0.53, 0.42), 0.42, 0.45, 0.30)
	func _hollow_() -> ShaderMaterial: return f.metal(Color(0.012, 0.016, 0.016), 0.7, 0.1, 0.1)
	func _gold() -> ShaderMaterial: return f.metal(Color(0.80, 0.56, 0.18), 0.28, 0.5, 0.92)
	func _cloth_() -> ShaderMaterial: return f.metal(Color(0.03, 0.10, 0.11), 0.62, 0.1, 0.2)


	func _build_body(n: Node3D) -> void:
		# Columna, pelvis y clavículas.
		for k in 13:
			var y := -14 + k * 5.4
			_blob(n, Vector3(0, y, 0 - 1.6 * sin(k * 0.3)), Vector3(3.6 - k * 0.08, 2.3, 3.4), _bone_())
			for s: float in [-1.0, 1.0]: _taper(n, [Vector3(s * 2, y, 0), Vector3(s * 4, y + 0.6, 0), Vector3(s * 5.4, y + 0.2, 0), Vector3(s * 7, y - 1.4, 0)], 1.3, 0.3, _bone_(), 6)
		for s: float in [-1.0, 1.0]:
			_taper(n, [Vector3(0, 3.6, 5), Vector3(s * 9, 7, 5), Vector3(s * 15, 8, 0), Vector3(s * 17, 4, -5)], 2.7, 1.8, _gold(), 16)
			for k in 3: _trimmed(n, _both([[-3.6, 4], [3.6, 4], [3.2, -8], [0, -12], [-3.2, -8]], s), 1.0, _cloth_(), _gold(), Vector3(s * (5.4 + k * 5.0), 3 + k, 6 - k * 2.6), Basis(Vector3.UP, s * 0.34 * (k + 1)), 0.5)
			_taper(n, [Vector3(s * 1, 47, 7.6), Vector3(s * 8, 50, 9), Vector3(s * 14, 50, 6), Vector3(s * 21, 49, 0)], 1.8, 1.6, _bone_(), 16)
			# Hombreras de rey: calavera de oro y puas.
			_shell(n, [[-7, 7, 5.6, 2, 0], [2, 11, 8.8, 2, 0.4], [11, 9.8, 6.6, 1.6, 0.4], [18, 6, 3, 1, 0], [23, 1.4, 1, 0.6, -0.6]], s, Vector3(s * 17, 49, 0), 0.04, _cloth_(), _gold(), 1.0)
			for k in 4: _taper(n, [Vector3(s * (14 + k * 5), 55.4 - k * 1.6, 0), Vector3(s * (16 + k * 6), 62 - k, 0), Vector3(s * (19 + k * 6.4), 67 - k * 2, -1), Vector3(s * (24 + k * 6.6), 74 - k * 5, -3)], 1.7, 0.08, _gold(), 12)
			_blob(n, Vector3(s * 22, 50, 7.4), Vector3(4.2, 4.0, 2.4), _gold())
			for j: float in [-1.0, 1.0]: _blob(n, Vector3(s * 22 + j * 1.6, 50.4, 9.4), Vector3(1.1, 1.1, 0.6), f.slot(0), Basis.IDENTITY, false)
			_plate(n, [[-2, 0], [2, 0], [1.4, -3], [-1.4, -3]], 1.6, _gold(), Vector3(s * 22, 46.8, 7.4), Basis.IDENTITY, 0.3)
			# Cuello alto de la capa.
			_trimmed(n, _both([[2, -2], [13, 2], [20, 20], [15, 23], [7, 14], [2, 10]], s), 1.4, _cloth_(), _gold(), Vector3(s * 2.0, 50, -8), Basis(Vector3.UP, s * 0.42) * Basis(Vector3.RIGHT, -0.16), 0.8)
		_blob(n, Vector3(0, 3.4, 6.4), Vector3(4.6, 4.8, 2.4), _gold())
		_blob(n, Vector3(0, 3.4, 8.4), Vector3(2.4, 2.6, 1.0), f.slot(1), Basis.IDENTITY, false)
		# Craneo.
		_turn(n, [[63.6, 3.4, 4, 5.6, -0.8], [66, 4.8, 5, 6.6, -0.4], [69, 6.4, 7, 7.0, 0], [74, 8.0, 9, 7.8, 0], [80, 8.4, 9.4, 7.8, 0], [85, 7.0, 7.6, 6, 0], [88.6, 3.6, 4, 3, 0], [89.6, 0.6, 0.6, 0.6, 0]], _bone_(), Transform3D.IDENTITY, 32, 0.94)
		for s: float in [-1.0, 1.0]:
			_blob(n, Vector3(s * 3.5, 74.6, 6.6), Vector3(2.5, 2.3, 1.8), _hollow_(), Basis(Vector3.BACK, s * 0.26))
			_blob(n, Vector3(s * 3.3, 74.6, 8.1), Vector3(0.95, 0.95, 0.6), f.slot(0), Basis.IDENTITY, false)
			_taper(n, [Vector3(s * 0.9, 76.2, 8.4), Vector3(s * 3.4, 78, 8.8), Vector3(s * 6, 78.0, 7.4), Vector3(s * 8, 76, 4.4)], 1.1, 0.7, _bone_(), 10)
			_taper(n, [Vector3(s * 7.4, 73.6, 3), Vector3(s * 7.2, 71, 6), Vector3(s * 5.6, 69.8, 7.6), Vector3(s * 3.4, 69.6, 8)], 1.5, 0.8, _bone_(), 10)
			_plate(n, _both([[0.15, 1.8], [1.3, -1.0], [0.15, -0.4]], s), 0.9, _hollow_(), Vector3(0, 70.8, 7.2), Basis.IDENTITY, 0.05)
		for k in 8: _plate(n, [[-0.62, 1.4], [0.62, 1.4], [0.5, -1.4], [-0.5, -1.4]], 1.2, _bone_(), Vector3((k - 3.5) * 1.22, 66.2, 6.6 - 0.20 * absf(k - 3.5) * absf(k - 3.5) * 0.5), Basis(Vector3.UP, (k - 3.5) * 0.14), 0.25)
		# Corona de puas con gema.
		_hoop(n, Vector3(0, 81.6, 0), 9.2, 1.5, _gold(), Basis(Vector3.RIGHT, 0.10))
		_hoop(n, Vector3(0, 84.0, -0.2), 9.0, 0.7, _gold(), Basis(Vector3.RIGHT, 0.10))
		for k in 9:
			var g := (k - 4) * 0.40
			var h := 20.0 - 2.6 * absf(k - 4) + (4.0 if k == 4 else 0.0) - (4.0 if k % 2 == 1 else 0.0)
			var root := Vector3(sin(g) * 9.2, 82.6, cos(g) * 9.2)
			_taper(n, [root, root + Vector3(sin(g) * 1.5, h * 0.35, cos(g) * 0.6), root + Vector3(sin(g) * 2.0, h * 0.7, 0), root + Vector3(sin(g) * 5.4, h, -1.4)], 1.9, 0.08, _gold(), 12)
		_plate(n, [[0, 4], [2.4, 0], [0, -4], [-2.4, 0]], 1.8, f.slot(1), Vector3(0, 82.6, 9.4), Basis(Vector3.RIGHT, -0.1), 0.6, false)


	func _build_jaw_(n: Node3D) -> void:
		for s: float in [-1.0, 1.0]: _taper(n, [Vector3(s * 6.6, 4.6, -4), Vector3(s * 6.6, 0, -2), Vector3(s * 5, -2.4, 3), Vector3(s * 0.4, -3.6, 6.4)], 1.5, 1.7, _bone_(), 14)
		for k in 8: _plate(n, [[-0.56, 1.3], [0.56, 1.3], [0.5, -1.2], [-0.5, -1.2]], 1.1, _bone_(), Vector3((k - 3.5) * 1.14, -0.6, 4.8 - 0.10 * absf(k - 3.5) * absf(k - 3.5)), Basis(Vector3.UP, (k - 3.5) * 0.14), 0.25)


	## Costillas de un lado: la bisagra, en la columna.
	func _build_ribs(n: Node3D, s: float) -> void:
		for k in 7:
			var w := [13.0, 16.0, 17.4, 17.4, 16.4, 14.4, 11.6][k] as float
			var y := 46.0 - k * 5.0
			_taper(n, [Vector3(s * 1.6, y, -2.6), Vector3(s * w * 1.05, y + 2.4, -7), Vector3(s * w * 1.12, y - 4.4, 10), Vector3(s * 1.6, y - 5.6 + (1.0 if k < 5 else 3.0), 12.6 - 0.5 * absf(k - 3))], 1.7, 1.1, _bone_(), 24, 1.0, 1.0, Vector3(0, 1, 0))
		_plate(n, _both([[0.1, 14], [2.4, 13], [1.8, -8], [0.1, -13]], s), 1.6, _bone_(), Vector3(0, 28.5, 12.2), Basis.IDENTITY, 0.6)


	func _build_arm(n: Node3D) -> void:
		f.add(f.tube(1.9, 1.7, 22, 14), _bone_(), Transform3D.IDENTITY, n)
		for q: Array in [[-11.4, 3.2], [11.2, 2.9]]: _blob(n, Vector3(0, q[0], 0), Vector3(q[1], q[1] * 0.8, q[1]), _bone_())


	func _build_cuff(n: Node3D) -> void:
		for s: float in [-1.0, 1.0]: _taper(n, [Vector3(s * 1.2, -11, 0), Vector3(s * 3.0, -4, 0), Vector3(s * 2.6, 5, 0), Vector3(s * 1.4, 12, 0)], 1.5, 1.2, _bone_(), 14)
		_turn(n, [[1, 5.4, 5.4, 5.4], [10, 4.0, 4.0, 4.0]], _gold())
		_hoop(n, Vector3(0, 1.4, 0), 5.4, 0.8, _gold())


	func _build_palm(n: Node3D) -> void:
		for k in 5:
			var thumb := k == 4
			var a := 0.95 if thumb else (k - 1.5) * 0.24
			var way := Vector3(sin(a), cos(a), 0.12).normalized()
			var root := Vector3(1.6 if thumb else (k - 1.5) * 1.5, 0.6, 0)
			var l := [9.0, 10.4, 10.0, 8.4, 6.6][k] as float
			var knuckle := root + way * (5.0 if thumb else 9.4)
			_taper(n, [root, root.lerp(knuckle, 0.3), root.lerp(knuckle, 0.7), knuckle], 1.0, 0.9, _bone_(), 8)
			var last := knuckle
			for j in 3:
				_blob(n, last, Vector3(1.35, 1.35, 1.35) * (1.0 - 0.12 * j), _bone_())
				way = (way + Vector3(0, 0, 0.20)).normalized()
				var next: Vector3 = last + way * l * [0.46, 0.34, 0.36][j]
				_taper(n, [last, last.lerp(next, 0.3), last.lerp(next, 0.7), next], 0.95 - 0.1 * j, 0.7 if j < 2 else 0.06, _bone_(), 8)
				last = next
		_blob(n, Vector3(0, 0.4, 0), Vector3(3.0, 2.0, 1.8), _bone_())


	## Vuelo de cada alma: del pecho a la carta, vuelta y media alrededor y adentro.
	func _soul_at(i: int, u: float) -> Vector3:
		var from := _world(Vector3(0, 30, 10))
		var g := i * TAU / MANY + 5.4 * u
		var wide := lerpf(58.0, 44.0, smoothstep(0.4, 1.0, u)) * (1.0 - 0.88 * smoothstep(0.80, 1.0, u))
		var round_ := _end + Vector3(cos(g) * wide, 34 + 12 * sin(g * 1.5 + i) - 22 * smoothstep(0.80, 1.0, u), sin(g) * wide * 0.8) * S
		return from.lerp(round_, smoothstep(0.0, 0.40, u)) + Vector3(0, 34 * S * sin(clampf(u / 0.40, 0.0, 1.0) * PI), 0)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.76)
		var gape := land(t, 0.40, 0.58, 0.5) * (1.0 - smoothstep(1.22, 1.44, t))
		var cast := smoothstep(0.50, 0.66, t) * (1.0 - smoothstep(1.24, 1.46, t))
		_stand(t, Vector3(0, 18, 4), 118.0, Basis(Vector3.RIGHT, -0.10 * gape) * Basis(Vector3.BACK, -_m * 0.04 * cast), 0.68, 1.82)
		for r: MeshInstance3D in _robe: tune(r, {"t": now, "gust": 0.18 + 0.35 * gape})
		for q: Array in _ribs: (q[0] as Node3D).transform = Transform3D(Basis(Vector3.UP, q[1] * 0.78 * gape), Vector3(q[1] * 1.0 * gape, 0, 0) * S)
		_jaw_.transform = Transform3D(Basis(Vector3.RIGHT, 0.12 + 0.55 * gape), Vector3(0, 63.6 - 1.6 * gape, 1.6) * S)
		for key: String in ["R", "L"]:
			var s := _m if key == "R" else -_m
			var goal_ := _inside(_end - _world(Vector3(s * 20, 46, 0)))
			var wrist := Vector3(s * 34, 20, 14).lerp(Vector3(s * 45, 52, 14), gape)
			if key == "R": wrist = wrist.lerp(Vector3(s * 20, 48, 2) + goal_ * 42, cast)
			_reach(key, Vector3(s * 20, 47, 0), wrist, Vector3(s, -0.8, -0.1), 24, 24, Vector3(s * 0.4, 1, 0.2).lerp(goal_, cast if key == "R" else 0.0), Vector3(0, 0, 1))
		_core.set_shader_parameter("power", 0.9 + 1.0 * gape)
		_eyes.set_shader_parameter("power", 1.6 + 0.8 * gape)
		# El fuego de almas entre las costillas.
		for i in _fires.size():
			_fires[i].visible = _body.visible and left > 0.02
			_fires[i].position = _world(Vector3(sin(now * 5.0 + i * 1.7) * 2.4, 25 + 5.4 * i + sin(now * 7.0 + i) * 1.2, 3))
			_fires[i].scale = Vector3.ONE * (0.42 - 0.05 * i) * (0.9 + 0.5 * gape) * clampf(_body.transform.basis.x.length(), 0.0, 1.2)
			(_fires[i].material_override as ShaderMaterial).set_shader_parameter("age", 0.26 + 0.08 * sin(now * 9.0 + i * 2.0))
		# Almas.
		for i in MANY:
			var u := clampf((t - 0.54 - 0.022 * i) / 0.56, 0.0, 1.0)
			var p := _soul_at(i, u)
			var ahead_ := _soul_at(i, minf(u + 0.03, 1.0)) - p
			var seen := swell(u, 0.02, 0.12, 0.90, 0.99) * left * (1.0 if u < 1.0 else 0.0)
			var tilt := clampf(ahead_.x / S * 0.05, -0.8, 0.8)
			_ghosts[i].visible = seen > 0.01
			_ghosts[i].transform = Transform3D((_facing * Basis(Vector3.BACK, -tilt)).scaled_local(Vector3.ONE * lerpf(0.35, 1.0, smoothstep(0.0, 0.3, u))), p)
			tune(_ghosts[i], {"t": now + i, "power": 0.92 * seen, "bend": -tilt})
		# La carta se pudre y al final sale de ella un espectro enorme.
		var b := t - HIT
		tune(_pit, {"t": now, "power": 0.85 * swell(t, 0.74, 0.88, 1.22, 1.46) * _alive() if _end.y <= 0.0 else 0.0})
		tune(_mist, {"t": now, "power": 0.30 * swell(t, 0.72, 0.9, 1.20, 1.5) * _alive()})
		if _husk != null:
			_husk.visible = struck and b < CRUSH + 0.16 and not held
			tune(_husk, {"sick": smoothstep(0.0, 0.20, b), "gone": smoothstep(CRUSH - 0.12, CRUSH + 0.14, b), "dim": 0.95 - 0.3 * smoothstep(0.0, 0.3, b), "t": now})
		var rise := clampf((b - CRUSH + 0.04) / 0.50, 0.0, 1.0)
		_wraith.transform = Transform3D(_facing.scaled_local(Vector3.ONE * lerpf(0.55, 1.05, sqrt(rise))), _end + Vector3(0, 18 + 44 * rise, -8 - 20 * rise) * S)
		tune(_wraith, {"t": now, "power": 0.85 * swell(rise, 0.02, 0.18, 0.45, 1.0) * _alive()})
		_wraith.visible = rise > 0.0 and rise < 1.0
		tune(_ash, {"t": b - CRUSH})
		_boom(b - CRUSH, 0.20, 99.0)
