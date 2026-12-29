extends RefCounted
## Judge Man y Rabid Horseman en persona (Pen de Kaiba, K37): atacan ellos mismos, potenciados o no.

const Self := preload("res://scenes/duel/duel_champions_own_kaiba.gd")
const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Judge Man: dicta sentencia. Sus dos mazas crecen al caer: golpe de una, golpe de la otra y las dos juntas.
class Judge extends Self.Own:
	const HIT := 0.74
	const ENDS := 2.1
	const BREAKS := 0.26
	const BLOWS := [0.74, 0.86, 1.00]
	const NEAR := 130.0                  # hasta donde llegan sus mazas sin moverse del sitio
	var _clubs := []
	var _cape: MeshInstance3D
	var _cracks := []
	var _rocks: MultiMeshInstance3D
	var _rings := []
	var _wind := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.28, 0.46, 1.0)))
		_summon(dress, 0.94, Color(1.0, 0.86, 0.30), {"reach": 170.0}, Color(0.20, 0.20, 0.30))
		_body = _part(["judge"], _build_body)
		_give_arms("judge", _build_arm, _build_cuff, _build_fist)
		_cape = _cloth(_body, {"deep": Color(0.07, 0.01, 0.13), "bright": Color(0.44, 0.09, 0.66), "edge": Color(1.0, 0.76, 0.22), "top": 86.0, "fall": 88.0, "w0": 20.0, "w1": 42.0, "bulge": -11.0, "notch": 0.06})
		for k in 2: _clubs.append(_part(["judge club"], _build_club, _body))
		for k in 3:
			_cracks.append(_floor(Vector2.ONE * [120, 140, 215][k], Base.CRACKS, {"tone": tone}, 1.8 + 0.1 * k))
			_cracks[k].transform.basis = Basis(Vector3.UP, k * 1.3)
			_rings.append(f.add(f.ring(30, 1.6), f.ray_paint(tone.lerp(Color.WHITE, 0.35)), Transform3D.IDENTITY, null, false))
			_wind.append(_fan(func(u: float) -> Array:
				var g := (u - 1.0) * 1.9
				return [Vector3.ZERO, Vector3(0, -sin(g), cos(g))], 34, 116, tone))
		_rocks = _chunks(f.box(6.0, 5.0, 5.0, 1.2), 80, {"size": 1.0, "spin": 9.0, "deep": Color(0.10, 0.11, 0.14), "bright": Color(0.55, 0.57, 0.62)})


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.35, 4.0], [1.5, -3.0], [2.5, 2.0]])


	func _steel_() -> ShaderMaterial: return f.metal(Color(0.09, 0.11, 0.34), 0.22, 0.30, 0.78)
	func _gold() -> ShaderMaterial: return f.metal(Color(0.96, 0.80, 0.20), 0.20, 0.20, 0.88)
	func _moss() -> ShaderMaterial: return f.metal(Color(0.50, 0.54, 0.10), 0.26, 0.25, 0.70)
	func _hide() -> ShaderMaterial: return f.metal(Color(0.62, 0.36, 0.14), 0.50, 0.25, 0.14)
	func _beard() -> ShaderMaterial: return f.metal(Color(0.66, 0.60, 0.82), 0.44, 0.05, 0.22)


	func _build_body(n: Node3D) -> void:
		for s: float in [-1.0, 1.0]:
			var leg := Transform3D(Basis(Vector3.BACK, s * 0.17), Vector3(s * 8.0, 0, 0) * S)
			_turn(n, [[0, 5.6, 5, 7.6], [5, 5.4, 5, 6], [12, 5.4, 5.8, 5.2], [24, 6.8, 7, 6.4], [30, 5.6, 5.6, 5.6], [42, 8.6, 7.8, 8], [53, 8.6, 7.6, 7.8]], _steel_(), leg)
			for q: Array in [[4.0, 6.0], [26.0, 6.9]]: _hoop(n, (leg.basis * Vector3(0, q[0], 0)) + Vector3(s * 8, 0, 0), q[1], 1.0, _gold(), Basis(Vector3.BACK, s * 0.17))
			_trimmed(n, _both([[-5.6, 5], [6.4, 5], [8.0, -9], [1.6, -17], [-4.6, -10]], s), 1.7, _steel_(), _gold(), Vector3(s * 8.6, 50, 8.4), Basis(Vector3.UP, s * 0.36) * Basis(Vector3.RIGHT, -0.12), 0.8)
			_shell(n, [[-8, 8, 6.6, 2, 0], [0, 12.6, 10.6, 2, 0.4], [9, 12.4, 9.4, 2, 0.8], [17, 8.6, 5.8, 1.4, 1.2], [23, 3.6, 2.0, 1.0, 1.6]], s, Vector3(s * 18.0, 80, 0), 0.04, _steel_(), _gold(), 1.1)
			for k in 3: _blob(n, Vector3(s * (16 + k * 6.4), 88.6 - k * 1.4, 6.6), Vector3.ONE * 1.8, _gold())
			_plate(n, _both([[0.6, 7], [9, 8.6], [16, 5], [15, -4.4], [8, -8], [0.6, -5.6]], s), 2.8, _steel_(), Vector3(0, 71, 9.8), Basis(Vector3.UP, s * 0.24) * Basis(Vector3.RIGHT, -0.14), 1.6)
			# Orejas en punta, colmillos y los picos azules del casco.
			_taper(n, [Vector3(s * 7.0, 96, 0), Vector3(s * 12, 98, -1), Vector3(s * 16, 100, -1), Vector3(s * 21, 104, -3)], 3.0, 0.1, _hide(), 14, 0.9, 0.5)
			_taper(n, [Vector3(s * 3.2, 90.4, 7.6), Vector3(s * 4.4, 91.6, 9), Vector3(s * 4.8, 94, 9.4), Vector3(s * 4.2, 97, 8.8)], 1.1, 0.1, f.metal(Color(0.9, 0.9, 0.84), 0.3, 0.1, 0.3), 10)
			_trimmed(n, _both([[1.0, -4], [8.4, -1], [10.6, 22], [5.0, 10]], s), 1.6, f.metal(Color(0.02, 0.26, 0.42), 0.24, 0.2, 0.7), _gold(), Vector3(0, 104, 0.4), Basis(Vector3.UP, s * 0.30), 0.6)
			_plate(n, _both([[1.4, -0.5], [5.0, 1.0], [4.6, -0.8], [2.4, -1.2]], s), 0.8, f.slot(0), Vector3(0, 97.4, 7.8), Basis(Vector3.UP, s * 0.30), 0.1, false)
			_plate(n, _both([[0.6, 0.0], [6.4, 2.6], [6.6, 0.8], [1.0, -1.4]], s), 1.6, _hide(), Vector3(0, 98.8, 7.4), Basis(Vector3.UP, s * 0.30), 0.4)
		_turn(n, [[46, 11.6, 8.8, 9.2], [53, 10.8, 8, 8.8], [60, 12.4, 8.2, 9.4], [68, 17.4, 9.2, 10.8], [76, 19.6, 9.8, 11], [83, 15.4, 8.8, 9], [87, 10, 8.4, 8.6]], _steel_())
		_hoop(n, Vector3(0, 53, 0), 11.2, 2.4, _gold(), Basis.from_scale(Vector3(1, 1, 0.84)))
		_blob(n, Vector3(0, 53, 9.4), Vector3(4.4, 4.4, 2.2), _moss())
		_trimmed(n, [[-6.0, 2], [6.0, 2], [5.4, -20], [0, -28], [-5.4, -20]], 1.2, f.metal(Color(0.30, 0.05, 0.46), 0.4, 0.1, 0.4), _gold(), Vector3(0, 48.6, 9.6), Basis(Vector3.RIGHT, -0.06), 0.8)
		# Gorguera con sus remaches.
		_turn(n, [[82, 15.4, 11, 13, 0], [85, 16, 11.6, 13.8, 0], [89, 13.0, 10, 11, 0], [90.4, 10.6, 9, 9.4, 0]], _moss())
		for k in 7: _blob(n, Vector3(sin((k - 3) * 0.42) * 15.4, 85.4, cos((k - 3) * 0.42) * 13.0), Vector3.ONE * 1.7, _gold())
		# Cabeza, barba, casco en cruz de flechas.
		_turn(n, [[86, 5, 6, 7, 0], [91, 6.8, 7.4, 8, 0], [97, 7.4, 8, 7.8, 0], [103, 7.2, 8, 7.2, 0], [108, 5, 6, 5, 0]], _hide())
		for k in 9:
			var x := (k - 4) * 1.45
			_taper(n, [Vector3(x, 92.6, 8.2 - absf(x) * 0.22), Vector3(x * 1.2, 88, 11 - absf(x) * 0.2), Vector3(x * 1.24, 80, 13.6), Vector3(x * 0.95, 70 + absf(x) * 0.9, 13.6)], 1.7, 0.3, _beard(), 16, 0.8)
		for k in 9:
			var g := (k - 4) * 0.28
			_taper(n, [Vector3(sin(g) * 6, 106, -1), Vector3(sin(g) * 8.4, 112, -2), Vector3(sin(g) * 9, 116, -6), Vector3(sin(g) * 9.6, 110, -11)], 2.1, 0.3, _beard(), 14)
		_trimmed(n, [[0, 15], [4.4, 9.4], [2.0, 9.4], [2.0, 5.4], [7.4, 6.4], [6.4, 4.0], [11.4, 1.4], [6.8, -1.4], [2.2, -0.6], [2.2, -6.4], [0, -9.4], [-2.2, -6.4], [-2.2, -0.6], [-6.8, -1.4], [-11.4, 1.4], [-6.4, 4.0], [-7.4, 6.4], [-2.0, 5.4], [-2.0, 9.4], [-4.4, 9.4]], 1.8, _steel_(), _gold(), Vector3(0, 101.4, 7.8), Basis(Vector3.RIGHT, -0.12), 0.65)
		for p: Array in [[0, 10], [0, 4], [0, -3], [-6.6, 1.3], [6.6, 1.3]]: _blob(n, Vector3(p[0], 101.4 + p[1], 10.2 - 0.12 * p[1]), Vector3(1.0, 1.0, 0.8), f.slot(0), Basis.IDENTITY, false)


	func _build_arm(n: Node3D) -> void:
		_turn(n, [[-12, 6.0, 6.0, 6.0], [-2, 7.0, 6.8, 7.0], [12, 5.0, 5.0, 5.0]], _hide())


	func _build_cuff(n: Node3D) -> void:
		_turn(n, [[-12, 5.2, 5.2, 5.2], [-8, 7.0, 6.8, 6.8], [0, 7.6, 7.2, 7.2], [9, 6.2, 6.0, 6.0], [11.4, 6.8, 6.6, 6.6]], _gold())
		for y: float in [-7.0, 1.0, 9.0]: _hoop(n, Vector3(0, y, 0), 7.2 if y < 8 else 6.4, 0.7, _steel_())


	func _build_fist(n: Node3D) -> void:
		_knuckles(n, _gold(), 1.36)


	## Maza claveteada, a lo largo de +Z.
	func _build_club(n: Node3D) -> void:
		f.rod(Vector3(0, 0, -12) * S, Vector3(0, 0, 16) * S, 2.0, f.metal(Color(0.16, 0.08, 0.04), 0.5, 0.2, 0.2), n)
		_blob(n, Vector3(0, 0, -13), Vector3(3.2, 3.2, 3.2), _gold())
		f.add(loft([[12, 3.2, 3.2, 3.2], [16, 4.6, 4.6, 4.6], [30, 6.8, 6.8, 6.8], [46, 9.0, 9.0, 9.0], [53, 8.6, 8.6, 8.6], [57, 5.4, 5.4, 5.4], [58.4, 1.0, 1.0, 1.0]], 24), _steel_(), Transform3D.IDENTITY, n)
		for q: Array in [[16.0, 4.9], [32.0, 7.3], [48.0, 9.3]]: f.add(f.ring(q[1], 1.0, 30), _gold(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, q[0]) * S), n)
		for r in 3:
			for k in 6:
				var g := (k + 0.5 * (r % 2)) * TAU / 6
				var out := Vector3(cos(g), sin(g), 0)
				var z: float = [24.0, 40.0, 52.0][r]
				var w: float = [5.6, 8.0, 8.6][r]
				_taper(n, [out * w + Vector3(0, 0, z), out * (w + 2) + Vector3(0, 0, z), out * (w + 4) + Vector3(0, 0, z), out * (w + 7) + Vector3(0, 0, z + 1)], 1.9, 0.1, _gold(), 8, 0.9, 1.0, Vector3(0, 0, 1))
		_blob(n, Vector3(0, 0, 58), Vector3(3.0, 3.0, 2.0), f.slot(1), Basis.IDENTITY, false)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.76)
		var up := smoothstep(0.34, 0.58, t)
		var back := smoothstep(1.24, 1.50, t)
		# Bajada de cada maza: 0 en alto, 1 en la carta.
		var one := pow(clampf((t - 0.63) / 0.11, 0.0, 1.0), 2.0) * (1.0 - smoothstep(0.80, 0.90, t))
		var two := pow(clampf((t - 0.76) / 0.10, 0.0, 1.0), 2.0) * (1.0 - smoothstep(0.90, 0.95, t))
		var both_ := pow(clampf((t - 0.93) / 0.07, 0.0, 1.0), 2.0) * (1.0 - back)
		var downs := [maxf(one, both_), maxf(two, both_)]
		var step := smoothstep(0.34, 0.60, t) * (1.0 - back)
		var ahead := maxf(_far - NEAR, 0.0) * step
		_stand(t, Vector3(_way.x * ahead, 36 + _way.y * ahead, 4 + 0.10 * ahead * sin(step * PI)), 126.0, Basis(Vector3.RIGHT, 0.16 * maxf(downs[0], downs[1]) - 0.10 * up * (1.0 - maxf(downs[0], downs[1]))) * Basis(Vector3.UP, 0.22 * (two - one)), 0.68, 1.80)
		tune(_cape, {"t": now, "gust": 0.12 * up + 0.5 * maxf(downs[0], downs[1])})
		for k in 2:
			var s := 1.0 if k == 0 else -1.0
			var key := "R" if k == 0 else "L"
			var d: float = downs[k]
			var grip := Vector3(s * 32, 48, 12).lerp(Vector3(s * 26, 112, -4), up * (1.0 - back)).lerp(Vector3(s * 12, 74, 32), d)
			var goal_ := _inside(_end + Vector3(0, 6, 0) * S - _world(grip))
			var way := Vector3(s * 0.12, -1.0, 0.20).normalized().slerp(Vector3(s * 0.55, 0.80, -0.30).normalized(), up * (1.0 - back)).slerp(goal_, d)
			# Al caer crece hasta alcanzar la carta.
			var need := (_end - _world(grip)).length() / S / _size
			var size := lerpf(0.92, maxf(need / 50.0, 1.0), d)
			_clubs[k].transform = Transform3D(look(way, Vector3(s, 0, 0.2)).scaled_local(Vector3(minf(size, 1.75), minf(size, 1.75), size)), grip * S)
			_reach(key, Vector3(s * 19, 80, 0), grip, Vector3(s * 1.0, -0.7, -0.2), 24, 24, way, Vector3(0, 0, 1))
			_limbs["hand" + key].transform.basis = look(way, Vector3(0, 0, 1))
		_eyes.set_shader_parameter("power", 1.3 + 0.9 * up)
		_core.set_shader_parameter("power", 0.6 + 2.0 * up * (1.0 - back))
		for k in 3:
			var b: float = t - BLOWS[k]
			tune(_cracks[k], {"age": maxf(b, 0.0), "open": clampf(b / 0.08, 0.0, 1.0) * (1.0 - smoothstep(1.34, 1.70, t)) * _alive() if _end.y <= 0.0 else 0.0})
			_ripple(_rings[k], (b - 0.01) / 0.34, 0.5, [1.7, 1.9, 3.2][k], [1.0, 1.0, 1.5][k], 5.0 + k)
			_wind[k].transform = Transform3D(_body.transform.basis.orthonormalized() * Basis(Vector3.UP, [-0.35, 0.35, 0.0][k]), _world(Vector3([14, -14, 0][k], 80, 6)))
			tune(_wind[k], {"power": 0.7 * swell(b, -0.07, -0.02, 0.02, 0.14) * left})
		tune(_rocks, {"t": t - BLOWS[2]})
		_boom(t - BLOWS[2], 0.34, 0.0, 52.0, 40.0)
		Forge.dial(_wave, 0.0)


## Rabid Horseman: cruza la mesa al galope, se alza de manos sobre la carta y la pisotea mientras descarga el hacha.
class Rabid extends Self.Own:
	const HIT := 0.86
	const ENDS := 2.1
	const BREAKS := 0.0
	var _legs := []
	var _tail_: Node3D
	var _arm_: Node3D
	var _dust := []
	var _crack: MeshInstance3D
	var _rocks: MultiMeshInstance3D
	var _rush := []
	var _shoes := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.34, 0.08)))
		_summon(dress, 0.84, Color(1.0, 0.25, 0.10), {"reach": 160.0}, Color(0.30, 0.25, 0.20))
		aim *= 0.60                                    # de perfil: es como mejor se ve correr
		_body = _part(["rabid"], _build_body)
		for k in 4: _legs.append(_part(["rabid", "leg", k / 2], _build_leg.bind(k / 2 == 1), _body))
		_tail_ = _part(["rabid", "tail"], _build_tail, _body)
		_give_arms("rabid", _build_arm, _build_cuff, _build_fist)
		_arm_ = _part(["rabid", "weapon"], _build_weapon, _body)
		for k in 2: _dust.append(smoke(60, spot(0, 0, 4), {"tone": Color(0.32, 0.27, 0.22), "ring": 12.0, "until": 0.26, "life": 0.7, "climb": 18.0, "drift": 50.0, "size": 30.0, "power": 0.5}))
		_crack = _floor(Vector2(190, 190), Base.CRACKS, {"tone": tone})
		_rocks = _chunks(f.box(6.0, 5.0, 5.0, 1.2), 60, {"size": 0.9, "spin": 9.0, "deep": Color(0.10, 0.11, 0.14), "bright": Color(0.55, 0.57, 0.62)})
		for i in 7: _rush.append(laser(1.4 + 0.8 * (i % 3), tone.lerp(Color.WHITE, 0.25 * (i % 3))))
		for i in 2: _shoes.append(f.add(f.ring(8, 1.3), f.ray_paint(tone.lerp(Color.WHITE, 0.4)), Transform3D.IDENTITY, null, false))


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.2, 0.0], [1.35, 6.0], [2.3, -5.0]])


	func _coat() -> ShaderMaterial: return f.metal(Color(0.12, 0.055, 0.03), 0.46, 0.25, 0.20)
	func _hide() -> ShaderMaterial: return f.metal(Color(0.26, 0.11, 0.05), 0.46, 0.15, 0.14)
	func _mane() -> ShaderMaterial: return f.metal(Color(0.90, 0.88, 0.82), 0.46, 0.05, 0.25)
	func _hoof() -> ShaderMaterial: return f.metal(Color(0.62, 0.52, 0.56), 0.28, 0.2, 0.5)
	func _gold() -> ShaderMaterial: return f.metal(Color(0.96, 0.72, 0.18), 0.22, 0.25, 0.92)
	func _red2() -> ShaderMaterial: return f.metal(Color(0.72, 0.06, 0.05), 0.24, 0.25, 0.60)
	func _steel_() -> ShaderMaterial: return f.metal(Color(0.97, 0.98, 1.0), 0.16, 0.08, 0.72)


	func _build_body(n: Node3D) -> void:
		# Cuerpo de caballo, hacia atras, y torso de hombre delante.
		f.add(loft([[-47, 4, 5, 6, 40], [-42, 10, 10.6, 12, 41], [-32, 12.4, 12, 13.4, 41], [-20, 11.2, 9.6, 12.6, 39], [-6, 11.0, 10, 12, 39], [6, 10.6, 13, 12, 41], [13, 8, 12, 9, 43], [16, 4, 7, 5, 45], [17.4, 0.2, 0.3, 0.3, 46]], 30), _coat(), Transform3D.IDENTITY, n)
		_turn(n, [[44, 9.0, 8, 8, -4], [52, 8.0, 6.4, 7, -4], [59, 8.6, 6, 7, -4], [67, 13.4, 7.4, 8.8, -4], [75, 16.0, 8, 9.4, -4], [81, 13, 7, 7.2, -4], [85, 6, 5, 5, -4], [89, 4.8, 4.8, 4.8, -4]], _hide())
		for s: float in [-1.0, 1.0]:
			_plate(n, _both([[0.5, 6], [7, 7.4], [13, 4.4], [12, -3.6], [6.6, -6.6], [0.5, -4.6]], s), 2.6, _hide(), Vector3(0, 72, 11.6), Basis(Vector3.UP, s * 0.24) * Basis(Vector3.RIGHT, -0.14), 1.6)
			for k in 3: _plate(n, _both([[0.4, 2.6], [5.0, 3.2], [4.6, -1.7], [0.4, -2.9]], s), 1.4, _hide(), Vector3(0, 62.6 - k * 5.4, 10.4 - k * 0.2), Basis(Vector3.UP, s * 0.18), 0.7)
			_blob(n, Vector3(s * 16.4, 78, 4), Vector3(6.2, 6.4, 6.2), _hide())
		for s: float in [-1.0, 1.0]:
			_shell(n, [[-7, 7, 5.8, 2, 0], [0, 11, 9.2, 2, 0.4], [7, 11, 8.4, 2, 0.6], [14, 7.4, 4.8, 1.4, 0.6], [18, 3.4, 2.0, 1, 0.4]], s, Vector3(s * 14.6, 80, 4), 0.04, _red2(), _gold(), 1.0)
			_taper(n, [Vector3(s * 21, 88, 4), Vector3(s * 24, 93, 4), Vector3(s * 26, 97, 3), Vector3(s * 27, 104, 2)], 2.3, 0.1, _gold(), 12)
			_taper(n, [Vector3(s * 5.6, 101, 4), Vector3(s * 17, 101, 5), Vector3(s * 24, 108, 7), Vector3(s * 19, 120, 9)], 3.6, 0.1, _gold(), 22)
			_taper(n, [Vector3(s * 7.0, 97, 3), Vector3(s * 11, 96.6, 3), Vector3(s * 15, 95, 3), Vector3(s * 18, 91, 2)], 2.4, 0.2, _red2(), 12, 0.9, 0.5)
			_plate(n, _both([[2.2, -0.8], [6.4, 1.6], [6.2, -0.4], [3.6, -1.6]], s), 1.0, f.slot(0), Vector3(0, 98.4, 10.6), Basis(Vector3.UP, s * 0.42), 0.1, false)
			_plate(n, _both([[1.0, 0.4], [7.4, 3.6], [7.6, 1.8], [1.4, -1.0]], s), 1.8, _gold(), Vector3(0, 99.8, 10.6), Basis(Vector3.UP, s * 0.42), 0.4)
			_blob(n, Vector3(s * 2.2, 90.6, 20.4), Vector3(1.1, 0.8, 0.8), f.metal(Color(0.03, 0.01, 0.01), 0.7, 0.0, 0.1))
		_trimmed(n, [[-12, 7], [0, 5], [12, 7], [10, -6], [0, -11], [-10, -6]], 1.8, f.metal(Color(0.24, 0.32, 0.78), 0.22, 0.2, 0.7), _gold(), Vector3(0, 74, 12.6), Basis(Vector3.RIGHT, -0.12), 0.9)
		_turn(n, [[85, 5.6, 6.4, 6.0, -4], [91, 7.4, 7.6, 7.4, -4], [98, 8.4, 8.2, 7.6, -4], [104, 7.0, 7, 6.0, -4], [108, 3.4, 4, 3, -4], [109.4, 0.2, 0.3, 0.2, -4]], _red2())
		f.add(loft([[0, 6.6, 6.0, 5.6], [6, 5.4, 4.6, 4.6], [11, 5.0, 3.8, 4.2], [14.6, 4.6, 3.6, 3.8], [16.4, 2.6, 2.2, 2.2], [17, 0.2, 0.2, 0.2]], 24), _red2(), Transform3D(Basis(Vector3.RIGHT, 0.40), Vector3(0, 95.4, 4.6) * S), n)
		_plate(n, [[-2.4, 8], [2.4, 8], [1.7, -7], [0, -9], [-1.7, -7]], 1.4, _gold(), Vector3(0, 98.6, 13.4), Basis(Vector3.RIGHT, -0.95), 0.5)
		_hoop(n, Vector3(0, 86.6, 20.6), 2.6, 0.55, _gold(), Basis(Vector3.RIGHT, PI / 2))
		# Correas del cuerpo.
		for z: float in [-30.0, -8.0]: _hoop(n, Vector3(0, 40, z), 12.6, 1.3, _gold(), Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(0.95, 1, 1.0)))


	## Pata: la cadera, en el origen; la trasera, con mas muslo.
	func _build_leg(n: Node3D, rear: bool) -> void:
		var w := 1.25 if rear else 1.0
		_taper(n, [Vector3(0, 3, 0), Vector3(0, -6, 2.4 if rear else 0.6), Vector3(0, -12, 2.0 if rear else 1.4), Vector3(0, -19, -2.0 if rear else 0.6)], 7.0 * w, 3.0, _coat(), 16, 0.8)
		_blob(n, Vector3(0, -19, -2.0 if rear else 0.6), Vector3(3.2, 3.4, 3.4), _coat())
		_taper(n, [Vector3(0, -19, -2.0 if rear else 0.6), Vector3(0, -25, -2.4 if rear else 0.4), Vector3(0, -30, -1.6 if rear else 0), Vector3(0, -34.6, 0)], 2.7, 2.1, _coat(), 12, 0.8)
		_turn(n, [[-40.4, 4.8, 4.4, 5.6], [-38, 4.4, 4, 4.8], [-34.6, 2.9, 2.9, 2.9]], _hoof())


	func _build_tail(n: Node3D) -> void:
		for k in 7: _taper(n, [Vector3((k - 3) * 0.5, 0, 0), Vector3((k - 3) * 1.0, 9, -9), Vector3((k - 3) * 1.7, 6, -20), Vector3((k - 3) * 2.6, -14 - (k % 3) * 3, -24)], 2.4, 0.2, _mane(), 18, 0.7)


	func _build_arm(n: Node3D) -> void:
		_turn(n, [[-10, 5.2, 5.2, 5.2], [-2, 6.0, 5.8, 6.0], [10, 4.2, 4.2, 4.2]], _hide())


	func _build_cuff(n: Node3D) -> void:
		_turn(n, [[-10, 4.4, 4.4, 4.4], [-3, 5.4, 5.2, 5.2], [10, 3.4, 3.4, 3.4]], _hide())
		_turn(n, [[2, 5.6, 5.4, 5.4], [4, 6.0, 5.8, 5.8], [9, 4.8, 4.8, 4.8]], _red2())


	func _build_fist(n: Node3D) -> void:
		_knuckles(n, _hide(), 1.12)


	## Hacha de hoja ancha, a lo largo de +Z.
	func _build_weapon(n: Node3D) -> void:
		f.rod(Vector3(0, 0, -28) * S, Vector3(0, 0, 40) * S, 1.9, f.metal(Color(0.42, 0.26, 0.10), 0.4, 0.2, 0.4), n)
		f.add(f.tube(2.8, 2.8, 14.0, 18), _gold(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, 36) * S), n)
		f.add(_crescent(Vector2(12, 8), Vector2(52, 40), Vector2(6, 78), Vector2(12, 8), Vector2(12, 42), Vector2(6, 78), 1.9), _steel_(), Transform3D.IDENTITY, n)
		f.add(f.prism(poly([[-3, 32], [14, 26], [15, 56], [-3, 48]]), -2.0, 2.0, 1.0, true), _steel_(), Transform3D.IDENTITY, n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.76)
		# Escarba, galopa, se alza y pisa.
		var ready := smoothstep(0.30, 0.46, t)
		var run := smoothstep(0.46, 0.72, t)
		var rear := smoothstep(0.62, 0.76, t) * (1.0 - pow(clampf((t - 0.78) / 0.08, 0.0, 1.0), 2.0))
		var stomp := smoothstep(0.80, HIT, t) * (1.0 - smoothstep(1.16, 1.36, t))
		var go := -10.0 * ready * (1.0 - run) + maxf(_far - 56.0, 20.0) * run     # se para delante de la carta
		var hop := absf(sin(t * 19.0)) * swell(t, 0.46, 0.50, 0.62, 0.70) * 5.0
		_stand(t, Vector3(_way.x * go + 10 * run, 38 * (1.0 - 0.5 * run) + _way.y * go, 6 + hop), 118.0, Basis(Vector3.UP, 0.80 * _m * (1.0 - smoothstep(0.30, 0.54, t))), 0.68, 1.80)
		# Gira sobre las patas de atras.
		var hip := Vector3(0, 6, -34)
		var tip := -0.72 * rear + 0.10 * stomp + 0.05 * sin(t * 19.0) * swell(t, 0.46, 0.50, 0.62, 0.70)
		var turn := Basis(Vector3.RIGHT, tip)
		_body.transform = _body.transform * Transform3D(turn, (hip - turn * hip) * S)
		for k in 4:
			var s := 1.0 if k % 2 == 0 else -1.0
			var back := k / 2 == 1
			var trot := sin(t * 38.0 + (0.0 if back else PI * 0.7) + 0.5 * s) * 0.75 * swell(t, 0.46, 0.52, 0.66, 0.74)
			var paw := 0.5 * maxf(sin(t * 40.0), 0.0) * swell(t, 0.32, 0.36, 0.42, 0.46) if k == 0 else 0.0
			var fold := -1.15 * rear * (1.0 - 0.25 * s) if not back else 0.55 * rear
			_legs[k].transform = Transform3D(Basis(Vector3.RIGHT, trot + fold - paw), Vector3(s * (6.4 if not back else 7.4), 41, 6 if not back else -36) * S)
		_tail_.transform = Transform3D(Basis(Vector3.UP, 0.3 * sin(now * 5.0)) * Basis(Vector3.RIGHT, 0.5 * run), Vector3(0, 46, -45) * S)
		var up := smoothstep(0.52, 0.74, t)
		var stab := pow(clampf((t - 0.77) / 0.09, 0.0, 1.0), 2.0) * (1.0 - smoothstep(1.16, 1.36, t))
		var grip := Vector3(33, 58, 8).lerp(Vector3(20, 96, 0), up).lerp(Vector3(12, 66, 28), stab)
		var goal_ := _inside(_end + Vector3(0, 4, 0) * S - _world(grip))
		var way := Vector3(0.62, 1.0, -0.30).normalized().slerp(Vector3(0.20, 0.75, -0.55).normalized(), up).slerp(goal_, stab)
		_arm_.transform = Transform3D(look(way, Vector3(0, 0, -1).lerp(Vector3(1, 0, 0), up)), grip * S)
		_reach("R", Vector3(16, 78, 4), grip, Vector3(1, -0.7, -0.2), 20, 20, way, Vector3(0, 0, 1))
		_limbs["handR"].transform.basis = look(way, Vector3(1, 0, 0))
		_reach("L", Vector3(-16, 78, 4), Vector3(-26, 54, 16).lerp(Vector3(-30, 84, 18), up).lerp(Vector3(-28, 60, 12), stab), Vector3(-1, -0.7, -0.2), 20, 20, Vector3(-0.2, -0.4, 1), Vector3(0, 1, 0))
		_eyes.set_shader_parameter("power", 1.3 + 1.0 * ready)
		tune(_dust[0], {"t": t - 0.46})
		_dust[1].position = _path(0.42, 4)
		tune(_dust[1], {"t": t - 0.58})
		for i in 7:
			var side := (i - 3) * 9.0
			stretch(_rush[i], _path(-0.15, 8 + 12 * (i % 3), side), _path(-0.15 + 0.75 * run, 8 + 12 * (i % 3), side))
			Forge.dial(_rush[i], 0.5 * swell(t, 0.50, 0.58, 0.70, 0.82) * left)
		var b := t - HIT
		for i in 2:
			_shoes[i].transform = Transform3D(Basis.from_scale(Vector3.ONE * lerpf(1.0, 1.5, clampf(b / 0.5, 0.0, 1.0))), _end + Vector3((i * 2 - 1) * 12, 6, (i * 2 - 1) * 8) * S)
			Forge.dial(_shoes[i], 1.4 * swell(b, 0.0, 0.03, 0.14, 0.46) * _alive() if _end.y <= 0.0 else 0.0)
		tune(_crack, {"age": maxf(b, 0.0), "open": clampf(b / 0.10, 0.0, 1.0) * (1.0 - smoothstep(0.50, 0.85, b)) * _alive() if _end.y <= 0.0 else 0.0})
		tune(_rocks, {"t": b})
		_boom(b, 0.26, 0.02, 48.0, 32.0)
