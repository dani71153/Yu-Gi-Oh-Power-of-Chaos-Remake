extends RefCounted
## Vorse Raider, La Jinn y Battle Ox en persona (Pen de Kaiba, K36): atacan ellos mismos, potenciados o no.

const Self := preload("res://scenes/duel/duel_champions_own_kaiba.gd")
const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Vorse Raider: alza la media luna y da dos tajos; cada uno suelta una luna de luz que crece al cruzar la mesa
## y las dos se cruzan en X sobre la carta.
class Raider extends Self.Own:
	const HIT := 0.84
	const ENDS := 2.0
	const BREAKS := 0.14
	const FIRES := [0.68, 0.84]
	var _blade: Node3D
	var _moons := []
	var _cuts := []
	var _arc: MeshInstance3D
	var _drink: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.70, 0.28, 1.0)))
		_summon(dress, 0.90, Color(1.0, 0.16, 0.12), {"way": Vector3(_way.x, 0.8, _way.y)}, Color(0.16, 0.10, 0.24))
		_body = _part(["raider"], _build_body)
		_give_arms("raider", _build_arm, _build_cuff, _build_fist)
		_blade = _part(["raider blade"], _build_blade, _body)
		for k in 2:
			var one := []
			for q: Array in [[1.0, 0.0], [0.62, 0.7]]:
				var w: float = q[0]
				one.append(f.add(_crescent(Vector2(-46, -20), Vector2(0, 50), Vector2(46, -20), Vector2(-46, -20), Vector2(0, 50 - 22 * w), Vector2(46, -20), 0.4), f.ray_paint(tone.lerp(Color.WHITE, 0.15 + q[1])), Transform3D.IDENTITY, null, false))
			_moons.append(one)
			_cuts.append([laser(5.0, tone), laser(1.5, tone.lerp(Color.WHITE, 0.85))])
		_arc = _fan(func(u: float) -> Array:
			var g := (u - 1.0) * 2.7
			return [Vector3.ZERO, Vector3(sin(g), 0, cos(g))], 34, 92, tone)
		_drink = cubes(GATHER, 80, shades(tone), {"on": 0.0}, spot(0, 0, 60))


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.62, 0.0], [PI - 0.62, 0.0]])


	func _teal() -> ShaderMaterial: return f.metal(Color(0.06, 0.30, 0.36), 0.24, 0.35, 0.80)
	func _deep() -> ShaderMaterial: return f.metal(Color(0.03, 0.10, 0.14), 0.34, 0.4, 0.75)
	func _hide() -> ShaderMaterial: return f.metal(Color(0.52, 0.30, 0.09), 0.50, 0.30, 0.18)
	func _pearl() -> ShaderMaterial: return f.metal(Color(0.66, 0.26, 0.92), 0.12, 0.0, 0.62)
	func _ivory() -> ShaderMaterial: return f.metal(Color(0.80, 0.80, 0.78), 0.26, 0.15, 0.45)


	func _build_body(n: Node3D) -> void:
		for s: float in [-1.0, 1.0]:
			var leg := Transform3D(Basis(Vector3.BACK, s * 0.20), Vector3(s * 7.0, 0, 0) * S)
			_turn(n, [[1, 4.2, 4.4, 5.4], [9, 4.4, 5, 4.6], [18, 5.6, 6.4, 5.2], [26, 4.4, 4.4, 4.8], [34, 6.4, 5.8, 6.4], [46, 7.8, 7.0, 7.0], [54, 7.0, 6.6, 6.6]], _teal(), leg)
			for k in 3: _blob(n, leg.basis * Vector3(0, 11 + k * 7, 5.4) + Vector3(s * 7, 0, 0), Vector3(1.9, 1.9, 1.5), _pearl())
			_taper(n, [leg.basis * Vector3(s * 3, 24, 1) + Vector3(s * 7, 0, 0), leg.basis * Vector3(s * 8, 28, 0) + Vector3(s * 7, 0, 0), leg.basis * Vector3(s * 11, 34, -1) + Vector3(s * 7, 0, 0), leg.basis * Vector3(s * 11, 42, -2) + Vector3(s * 7, 0, 0)], 2.6, 0.1, _teal())
			_plate(n, _both([[-4.6, 4], [5.4, 4], [7.0, -7], [1.6, -15], [-3.8, -8]], s), 1.6, _deep(), Vector3(s * 7.4, 51, 6.8), Basis(Vector3.UP, s * 0.36) * Basis(Vector3.RIGHT, -0.10))
			# Costillas de la coraza abierta y sus perlas.
			_shell(n, [[-6, 6.4, 5.0, 2, 0], [2, 10.6, 8.6, 2, 0.4], [10, 10.0, 7.2, 1.8, 0.6], [18, 6.4, 4.0, 1.2, 1.0], [27, 0.4, 0.4, 0.4, 3.6]], s, Vector3(s * 14.0, 80, 0), 0.12, _teal(), _deep(), 0.8)
			for k in 3: _blob(n, Vector3(s * (15.5 + k * 5.2), 87.6 - k * 1.4, 4.6), Vector3(2.0 - k * 0.2, 2.0 - k * 0.2, 1.7), _pearl())
			_trimmed(n, _both([[2.2, 10], [10.6, 9], [11.4, -3], [7.4, -14], [3.2, -11], [4.6, -2]], s), 1.8, _teal(), _deep(), Vector3(0, 74, 6.6), Basis(Vector3.UP, s * 0.26) * Basis(Vector3.RIGHT, -0.08), 0.6)
			for k in 3: _blob(n, Vector3(s * (7.6 - k * 0.3), 80 - k * 6.4, 10.0 - k * 0.8), Vector3(1.8, 1.8, 1.3), _pearl())
			# Cuernos del yelmo: hacia atras y arriba, con colmillos que bajan junto a la cara.
			_taper(n, [Vector3(s * 4.0, 101, 1), Vector3(s * 14, 106, 2), Vector3(s * 22, 114, -4), Vector3(s * 19, 128, -12)], 4.2, 0.12, _teal(), 24, 0.85, 0.8)
			for k in 3:
				var c := curve(Vector3(s * 4.0, 101, 1), Vector3(s * 14, 106, 2), Vector3(s * 22, 114, -4), Vector3(s * 19, 128, -12), 0.16 + k * 0.17)
				_blob(n, c + Vector3(0, 0, 3.6 - k * 0.8), Vector3.ONE * (1.7 - k * 0.25), _pearl())
			_taper(n, [Vector3(s * 7.0, 98, 1), Vector3(s * 10.6, 92, 3), Vector3(s * 9.0, 85, 7), Vector3(s * 5.6, 81, 10)], 1.5, 0.1, _ivory(), 16)
			_plate(n, _both([[0.9, -0.5], [4.4, 1.3], [4.1, -0.5], [2.0, -1.2]], s), 0.8, f.slot(0), Vector3(0, 95.6, 6.6), Basis(Vector3.UP, s * 0.30), 0.1, false)
			for k in 3: _taper(n, [Vector3(s * (0.8 + k * 1.2), 90.2, 7.6 - k * 0.5), Vector3(s * (0.8 + k * 1.2), 89.2, 8.0 - k * 0.5), Vector3(s * (0.8 + k * 1.2), 88.4, 8.0 - k * 0.5), Vector3(s * (0.7 + k * 1.1), 87.2, 7.6 - k * 0.5)], 0.6, 0.05, _ivory(), 6)
		_turn(n, [[48, 10.4, 7.6, 7.8], [54, 9.2, 6.8, 7.2], [60, 10.2, 7.0, 7.6], [68, 15.4, 8.4, 9.2], [76, 18.0, 9.0, 9.8], [82, 15.0, 7.6, 7.6], [86, 7, 5.4, 5.4], [90, 5.2, 5.2, 5.2]], _hide())
		for k in 3:
			for s: float in [-1.0, 1.0]: _plate(n, _both([[0.4, 2.4], [4.8, 3.0], [4.4, -1.8], [0.4, -2.6]], s), 1.2, _hide(), Vector3(0, 66 - k * 5.4, 7.2 - k * 0.3), Basis(Vector3.UP, s * 0.16), 0.5)
		_hoop(n, Vector3(0, 54, 0), 8.6, 1.7, _deep(), Basis.from_scale(Vector3(1, 1, 0.80)))
		_blob(n, Vector3(0, 54, 7.6), Vector3(3.2, 3.2, 2.0), _pearl())
		_trimmed(n, [[-5.0, 2], [5.0, 2], [4.4, -18], [0, -25], [-4.4, -18]], 1.0, _deep(), _teal(), Vector3(0, 50.6, 7.6), Basis(Vector3.RIGHT, -0.06), 0.6)
		# Cabeza: hocico de fiera bajo un yelmo en punta.
		_turn(n, [[85, 3.2, 4, 6.0, 0], [89, 4.8, 5.4, 7.4, 0], [93, 5.4, 6.2, 6.6, 0], [97, 5.4, 6.2, 5.8, 0], [100, 4, 5, 4, 0]], _hide())
		_plate(n, [[-3.6, 0.6], [0, 1.3], [3.6, 0.6], [2.8, -1.6], [0, -2.2], [-2.8, -1.6]], 0.6, _deep(), Vector3(0, 89.0, 7.0), Basis.IDENTITY, 0.1, false)
		_turn(n, [[95.6, 6.4, 7.2, 6.8, 0], [99, 6.6, 7.6, 6.6, 0], [104, 4.8, 6, 4.4, 0], [109, 1.0, 1.6, 0.8, 1.0]], _teal())
		_taper(n, [Vector3(0, 98, 7), Vector3(0, 104, 9), Vector3(0, 111, 6), Vector3(0, 121, -4)], 2.6, 0.1, _teal(), 18, 0.9, 0.5)
		_blob(n, Vector3(0, 99.4, 7.4), Vector3(1.9, 1.9, 1.4), _pearl())
		# Melena.
		var mane := f.metal(Color(0.10, 0.05, 0.16), 0.6, 0.1, 0.25)
		for k in 9:
			var a := (k - 4) * 0.34
			_taper(n, [Vector3(sin(a) * 5, 100, -5), Vector3(sin(a) * 10, 98, -10), Vector3(sin(a) * 14, 88, -12), Vector3(sin(a) * (18 + (k % 2) * 4), 74 - (k % 3) * 5, -12)], 2.4, 0.1, mane, 14)


	func _build_arm(n: Node3D) -> void:
		_turn(n, [[-10, 5.0, 5.0, 5.0], [-1, 5.8, 5.6, 5.8], [10, 4.2, 4.2, 4.2]], _hide())


	func _build_cuff(n: Node3D) -> void:
		_blob(n, Vector3(0, -10, 0), Vector3(5.0, 5.0, 5.0), _deep())
		_turn(n, [[-9, 5.0, 5.0, 5.0], [0, 5.4, 5.4, 5.4], [9, 4.6, 4.6, 4.6]], _teal())
		for k in 3: _blob(n, Vector3(0, -6 + k * 6, 5.0), Vector3(1.6, 1.6, 1.3), _pearl())
		_taper(n, [Vector3(0, -4, -4), Vector3(0, -8, -9), Vector3(0, -14, -12), Vector3(0, -21, -12)], 2.6, 0.1, _teal(), 14, 0.9, 1.0, Vector3(1, 0, 0))


	func _build_fist(n: Node3D) -> void:
		_knuckles(n, _hide(), 1.12)


	## La media luna, a lo largo de +Z; la mano, en el origen.
	func _build_blade(n: Node3D) -> void:
		var steel_ := f.metal(Color(0.97, 0.98, 1.0), 0.16, 0.08, 0.72)
		f.add(_crescent(Vector2(0, 6), Vector2(56, 34), Vector2(2, 112), Vector2(-6, 13), Vector2(24, 48), Vector2(2, 112), 1.4), steel_, Transform3D.IDENTITY, n)
		f.add(_crescent(Vector2(0.4, 5), Vector2(57.6, 33.4), Vector2(2, 113), Vector2(0, 6), Vector2(55.4, 34), Vector2(2, 112), 0.6), f.slot(1), Transform3D.IDENTITY, n, false)
		f.add(_crescent(Vector2(-5, 12), Vector2(33, 46), Vector2(3, 104), Vector2(-7, 14), Vector2(23, 48), Vector2(3, 104), 2.2), _deep(), Transform3D.IDENTITY, n)
		for q: Array in [[Vector3(4.5, 1.6, 26), 1.9], [Vector3(10.4, 1.9, 40), 1.9], [Vector3(12.4, 1.9, 55), 1.7], [Vector3(10.6, 1.7, 70), 1.4]]:
			for y: float in [-1.0, 1.0]: _blob(n, q[0] * Vector3(1, y, 1), Vector3(q[1], 1.0, q[1]), f.slot(1), Basis.IDENTITY, false)
		f.rod(Vector3(-4, 0, 14) * S, Vector3(0, 0, -20) * S, 1.9, _deep(), n)
		_blob(n, Vector3(-3, 0, 11), Vector3(4.4, 3.2, 4.4), _teal())
		for y: float in [-1.0, 1.0]: _blob(n, Vector3(-3, y * 2.8, 11), Vector3(2.0, 1.4, 2.0), _pearl())
		_taper(n, [Vector3(0, 0, -18), Vector3(-2, 0, -26), Vector3(3, 0, -33), Vector3(10, 0, -35)], 2.2, 0.1, _teal(), 14, 0.9, 1.0, Vector3(0, 1, 0))


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.6, ENDS) * _alive())
		_opening(t)
		_round(t)
		var charge := smoothstep(0.34, 0.60, t)
		var one := pow(clampf((t - 0.62) / 0.12, 0.0, 1.0), 1.6)
		var two := pow(clampf((t - 0.79) / 0.12, 0.0, 1.0), 1.6)
		var rest := smoothstep(1.20, 1.44, t)
		_stand(t, Vector3(0, 36, 4), 124.0, Basis(Vector3.UP, _m * (-0.34 * charge + 0.74 * one - 0.70 * two + 0.30 * rest)) * Basis(Vector3.RIGHT, 0.12 * one * (1.0 - rest)))
		var grip := Vector3(20, 66, 16).lerp(Vector3(26, 98, -2), charge).lerp(Vector3(-16, 60, 26), one).lerp(Vector3(28, 86, 20), two).lerp(Vector3(22, 62, 16), rest)
		var way := Vector3(0.10, 1.0, 0.25).normalized().slerp(Vector3(0.75, 0.75, -0.45).normalized(), charge).slerp(Vector3(-0.80, 0.10, 0.75).normalized(), one).slerp(Vector3(0.85, 0.75, 0.45).normalized(), two).slerp(Vector3(0.10, 1.0, 0.25).normalized(), rest)
		_blade.transform = Transform3D(look(way, Vector3(0, 0, -1).lerp(Vector3(0, -1, 0), one * (1.0 - two) * 0.7)), grip * S)
		_reach("R", Vector3(16, 80, 2), grip, Vector3(1, -0.7, -0.2), 20, 21, way, Vector3(0, 0, 1))
		_limbs["handR"].transform.basis = look(way, Vector3(0, 0, 1))
		var off := Vector3(-30, 54, 12).lerp(Vector3(-24, 74, 22), charge).lerp(Vector3(-36, 62, -4), one).lerp(Vector3(-20, 60, 18), two)
		_reach("L", Vector3(-16, 80, 2), off, Vector3(-1, -0.7, -0.2), 20, 21, Vector3(-0.2, -0.5, 1), Vector3(0, 1, 0))
		_eyes.set_shader_parameter("power", 1.4 + 1.0 * charge)
		_core.set_shader_parameter("power", 0.5 + 2.4 * charge * (1.0 - smoothstep(1.0, 1.3, t)))
		_drink.position = _world(grip + way * 60)
		tune(_drink, {"t": now, "on": 1.2 * swell(t, 0.36, 0.44, 0.58, 0.64) * left})
		_arc.transform = Transform3D(_ahead(), _world(Vector3(0, 74, 10)))
		tune(_arc, {"power": 0.8 * (swell(t, 0.64, 0.70, 0.74, 0.84) + swell(t, 0.81, 0.87, 0.90, 1.0)) * left})
		for k in 2:
			var go: float = FIRES[k]
			var u := (t - go) / 0.16
			var place := _path(0.18 + 0.82 * clampf(u, 0.0, 1.0) + 0.20 * maxf(u - 1.0, 0.0), 14.0 + 5.0 * k)
			var tilt := [0.50, -0.50][k] as float
			var size := lerpf(0.55, 1.25, clampf(u, 0.0, 1.3))
			for i in 2:
				_moons[k][i].transform = Transform3D((_ahead() * Basis(Vector3.BACK, tilt)).scaled_local(Vector3(size, 1, size)), place)
				Forge.dial(_moons[k][i], [0.45, 0.9][i] * swell(u, 0.0, 0.12, 1.15, 1.7) * (_alive() if u > 1.0 else left))
			# La raja que deja sobre la carta.
			var a := t - go - 0.15
			var line_ := Vector3(cos([0.62, PI - 0.62][k]), 0, sin([0.62, PI - 0.62][k])).cross(Vector3.UP)
			for i in 2:
				stretch(_cuts[k][i], _end + (line_ * -62 + Vector3(0, 7, 0)) * S, _end + (line_ * lerpf(-60, 62, clampf(a / 0.06, 0.0, 1.0)) + Vector3(0, 7, 0)) * S)
				Forge.dial(_cuts[k][i], [0.45, 1.0][i] * swell(a, 0.0, 0.03, 0.14, 0.32) * _alive() if _end.y <= 0.0 else 0.0)
		_boom(t - HIT - 0.12, 0.24, 0.02, 46.0, 34.0)


## La Jinn: sale en humo de la lampara; dos manos enormes brotan a los lados de la carta y la aplastan de una palmada.
class Genie extends Self.Own:
	const HIT := 0.84
	const ENDS := 2.0
	const BREAKS := 0.0
	var _lamp: Node3D
	var _tail_: Node3D
	var _hands := []
	var _puffs := []
	var _mist: MultiMeshInstance3D
	var _prey: MeshInstance3D
	var _roll := 0.0
	var _rings := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.20, 1.0, 0.42)))
		_summon(dress, 0.92, Color(1.0, 0.85, 0.20), {"reach": 170.0}, Color(0.10, 0.34, 0.16))
		_lamp = _part(["genie lamp"], _build_lamp)
		_body = _part(["genie"], _build_body)
		_give_arms("genie", _build_arm, _build_cuff, _build_palm)
		for k in 2:
			_hands.append(_part(["genie giant", k], _build_giant))
			_puffs.append(smoke(34, _end, {"tone": Color(0.12, 0.42, 0.20), "loops": true, "until": 99.0, "life": 0.7, "ring": 12.0, "climb": 26.0, "drift": 18.0, "size": 46.0, "power": 0.0}))
			_rings.append(f.add(f.ring(30, 1.6), f.ray_paint(tone.lerp(Color.WHITE, 0.4)), Transform3D.IDENTITY, null, false))
		_mist = smoke(46, spot(0, 20, 14), {"tone": Color(0.12, 0.42, 0.20), "loops": true, "until": 99.0, "life": 0.9, "ring": 10.0, "climb": 40.0, "drift": 16.0, "size": 30.0, "power": 0.0})


	func take(art: Texture2D, roll: float) -> void:
		_prey = f.card(art)
		_roll = roll
		tune(_prey, {"still": 1.0, "edge": tone})


	func _jade() -> ShaderMaterial: return f.metal(Color(0.05, 0.33, 0.10), 0.34, 0.12, 0.38)
	func _gold() -> ShaderMaterial: return f.metal(Color(1.0, 0.66, 0.16), 0.18, 0.15, 0.95)
	func _coal() -> ShaderMaterial: return f.metal(Color(0.02, 0.03, 0.03), 0.42, 0.1, 0.4)


	func _build_lamp(n: Node3D) -> void:
		_turn(n, [[0, 9, 9, 9], [2, 9.6, 9.6, 9.6], [4, 4, 4, 4], [7, 4.4, 4.4, 4.4], [10, 13, 10, 10], [15, 16.4, 12, 12], [19, 13.6, 10, 10], [21.6, 7, 6, 6], [23, 7.4, 6.4, 6.4]], _gold())
		_taper(n, [Vector3(12, 14, 0), Vector3(24, 13, 0), Vector3(27, 21, 0), Vector3(36, 25, 0)], 5.2, 2.2, _gold(), 18)
		_taper(n, [Vector3(-13, 18, 0), Vector3(-26, 26, 0), Vector3(-30, 10, 0), Vector3(-14, 11, 0)], 2.0, 1.6, _gold(), 20)
		for k in 10: _blob(n, Vector3(sin(k * TAU / 10) * 16, 14.6, cos(k * TAU / 10) * 11.8), Vector3.ONE * 1.4, f.slot(1), Basis.IDENTITY, false)


	func _build_body(n: Node3D) -> void:
		# Cola de humo que se afina hasta la lampara.
		_turn(n, [[-6, 1.2, 1.2, 1.2, 3], [4, 2.6, 2.6, 2.6, -4], [14, 4.4, 4.2, 4.2, -5], [24, 6.4, 5.6, 5.6, 0], [34, 8.6, 7.0, 7.0, 3], [44, 10.0, 7.2, 7.8, 1], [52, 11.4, 7.4, 8.6, 0], [62, 17.0, 9.0, 11.0, 0], [71, 21.4, 10.4, 13.0, 0], [79, 21.0, 10.0, 11.0, 0], [85, 13, 8, 8, 0], [90, 7.4, 6.8, 6.8, 0], [94, 6, 6, 6, 0]], _jade())
		for s: float in [-1.0, 1.0]:
			_plate(n, _both([[0.6, 7], [9, 9], [18, 5], [16, -4.6], [8, -8.4], [0.6, -6]], s), 3.4, _jade(), Vector3(0, 73, 10.6), Basis(Vector3.UP, s * 0.24) * Basis(Vector3.RIGHT, -0.16), 2.4)
			for k in 4: _plate(n, _both([[0.4, 3.0], [6.6, 3.8], [5.8, -1.8], [0.4, -3.4]], s), 1.8, _jade(), Vector3(0, 60 - k * 6.4, 8.8 - k * 0.7), Basis(Vector3.UP, s * 0.20), 0.9)
			_blob(n, Vector3(s * 21, 80, 0), Vector3(9.4, 9.0, 9.0), _jade())
			_hoop(n, Vector3(s * 23, 79, 0), 9.0, 1.3, _gold(), Basis(Vector3.BACK, s * 1.15))
			# Oreja en punta, ceja, ojo y bigote largo.
			_taper(n, [Vector3(s * 6.4, 101, 0), Vector3(s * 10, 103, -1), Vector3(s * 12, 106, -2), Vector3(s * 14.6, 112, -4)], 2.2, 0.1, _jade(), 12, 0.9, 0.5)
			_hoop(n, Vector3(s * 8.4, 97.6, 0.4), 1.9, 0.5, _gold(), Basis(Vector3.BACK, PI / 2))
			_plate(n, _both([[0.9, -0.5], [4.6, 0.9], [4.3, -0.7], [2.2, -1.2]], s), 0.8, f.slot(0), Vector3(0, 102.6, 7.2), Basis(Vector3.UP, s * 0.28), 0.1, false)
			_plate(n, _both([[0.4, -0.6], [5.8, 2.8], [6.4, 1.6], [0.6, -2.2]], s), 1.6, _coal(), Vector3(0, 104.8, 7.2), Basis(Vector3.UP, s * 0.28), 0.4)
			_taper(n, [Vector3(s * 1.0, 97.4, 8.4), Vector3(s * 7, 97.6, 10), Vector3(s * 9, 90, 10), Vector3(s * 10.4, 76, 13)], 1.1, 0.1, _coal(), 22)
		_hoop(n, Vector3(0, 86.6, 1.0), 12.6, 2.2, _gold(), Basis(Vector3.RIGHT, 0.16) * Basis.from_scale(Vector3(1, 1, 0.80)))
		_blob(n, Vector3(0, 84.4, 11.0), Vector3(3.2, 3.2, 2.0), f.slot(1), Basis.IDENTITY, false)
		_turn(n, [[90.6, 3.4, 4.6, 6.4, -0.6], [94, 5.6, 6.6, 7.6, 0], [99, 6.8, 7.8, 7.6, 0], [105, 7.0, 8, 7.0, 0], [110, 5.8, 6.6, 5.4, 0], [113, 2.4, 3, 2.4, 0]], _jade())
		_taper(n, [Vector3(0, 103, 7.0), Vector3(0, 100.6, 9.6), Vector3(0, 98.8, 10.8), Vector3(0, 97.6, 8.4)], 1.0, 1.7, _jade(), 10)
		_plate(n, [[-3.2, 0.3], [3.2, 0.3], [2.2, -0.8], [-2.2, -0.8]], 0.7, _coal(), Vector3(0, 95.4, 7.4), Basis.IDENTITY, 0.1, false)
		_taper(n, [Vector3(0, 91.6, 6.4), Vector3(0, 87.6, 9), Vector3(0, 82, 9.6), Vector3(0, 74, 13)], 2.0, 0.1, _coal(), 16)
		# Gorro con su remate.
		_turn(n, [[107.6, 7.2, 8.0, 7.2], [110, 7.4, 8.2, 7.2], [114, 5.8, 6.6, 5.8], [117, 2.6, 3, 2.6], [118, 0.6, 0.6, 0.6]], f.metal(Color(0.10, 0.20, 0.62), 0.28, 0.1, 0.6))
		_hoop(n, Vector3(0, 108.2, 0.4), 7.4, 0.9, f.metal(Color(0.86, 0.06, 0.08), 0.3, 0.1, 0.5), Basis.from_scale(Vector3(1, 1, 1.06)))
		_blob(n, Vector3(0, 119, 0), Vector3(1.9, 1.9, 1.9), _gold())


	func _build_arm(n: Node3D) -> void:
		_turn(n, [[-13, 6.6, 6.4, 6.6], [-3, 8.0, 7.6, 7.8], [6, 6.6, 6.4, 6.6], [13, 5.0, 5.0, 5.0]], _jade())


	func _build_cuff(n: Node3D) -> void:
		_turn(n, [[-13, 5.2, 5.2, 5.2], [-5, 7.0, 6.6, 6.8], [5, 5.2, 5.0, 5.0], [13, 3.9, 3.9, 3.9]], _jade())
		_turn(n, [[4, 6.0, 5.8, 5.8], [6, 6.4, 6.2, 6.2], [11, 5.4, 5.2, 5.2], [12.4, 5.8, 5.6, 5.6]], _gold())
		_blob(n, Vector3(0, 8.4, 5.8), Vector3(1.8, 1.8, 1.2), f.slot(1), Basis.IDENTITY, false)


	func _build_palm(n: Node3D) -> void:
		_grab(n, _jade(), 1.25, 9.6, 0.22, 0.30)


	## La mano gigante: los dedos a +Y, la palma a +Z y el brazo que se deshace en humo.
	func _build_giant(n: Node3D) -> void:
		_grab(n, _jade(), 1.30, 9.0, 0.17, 0.16)
		_turn(n, [[-12, 3.0, 2.4, 2.4], [-9, 4.6, 4.0, 4.0], [-6, 4.4, 3.4, 3.4], [0, 3.6, 2.6, 2.6]], _jade())
		_turn(n, [[-9.4, 5.2, 4.6, 4.6], [-8.6, 5.6, 5.0, 5.0], [-3.8, 5.0, 4.2, 4.2], [-3.0, 5.4, 4.6, 4.6]], _gold())
		for k in 3: _blob(n, Vector3((k - 1) * 2.6, 6, -1.9), Vector3(1.1, 1.1, 0.7), f.slot(1), Basis.IDENTITY, false)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.6, ENDS) * _alive())
		_opening(t)
		_round(t)
		var up := land(t, 0.02, 0.20, 0.8) * (1.0 - smoothstep(1.50, 1.74, t)) * left
		_lamp.transform = Transform3D(Basis(Vector3.RIGHT, 0.62) * Basis(Vector3.UP, 0.0 if _m > 0 else PI), spot(-_m * 4, 40, 3 + 4 * up))
		_lamp.scale = Vector3.ONE * maxf(up, 0.01) * 1.05
		_lamp.visible = up > 0.02
		var wide := smoothstep(0.36, 0.60, t)
		var clap := pow(clampf((t - 0.72) / 0.12, 0.0, 1.0), 2.0)
		var open := land(t, 1.02, 1.24, 0.4)
		var out := _stand(t, Vector3(0, 22, 14), 70.0, Basis(Vector3.BACK, 0.05 * sin(now * 1.7)) * Basis(Vector3.RIGHT, -0.10 * wide * (1.0 - clap) + 0.16 * clap * (1.0 - open)), 0.70, 1.70, 0.12)
		_body.scale = _body.scale * Vector3(lerpf(0.25, 1.0, minf(out, 1.0)), 1, lerpf(0.25, 1.0, minf(out, 1.0)))
		for key: String in ["R", "L"]:
			var s := 1.0 if key == "R" else -1.0
			var fold := Vector3(-s * 9, 66 + s * 2.4, 21)
			var wrist := fold.lerp(Vector3(s * 52, 84, 14), wide).lerp(Vector3(s * 5.5, 80, 40), clap).lerp(Vector3(s * 40, 64, 20), open)
			var fingers := Vector3(-s, 0.25, 0.1).lerp(Vector3(s * 0.35, 1, 0.2), wide).lerp(Vector3(0, 0.75, 1), clap).lerp(Vector3(s * 0.6, 0.7, 0.4), open)
			_reach(key, Vector3(s * 22, 80, 0), wrist, Vector3(s * 0.7, -1, 0.0), 27, 27, fingers, Vector3(0, 0.2, 1).lerp(Vector3(-s, 0, 0.4), wide))
		_eyes.set_shader_parameter("power", 1.3 + 1.2 * wide)
		_core.set_shader_parameter("power", 0.6 + 1.6 * wide * (1.0 - smoothstep(1.1, 1.4, t)))
		tune(_mist, {"t": now, "power": 0.55 * up})
		# Las dos manos de la mesa imitan las suyas.
		var born := land(t, 0.42, 0.64, 0.5)
		var gone := smoothstep(1.14, 1.36, t)
		for k in 2:
			var s := -1.0 if k == 0 else 1.0
			var side := lerpf(86.0, 98.0, smoothstep(0.62, 0.72, t))
			side = lerpf(side, 6.0, clap)
			side = lerpf(side, 60.0, open)
			var place := _end + Vector3(s * side, 26, 26) * S
			var size := 2.8 * maxf(born * (1.0 - gone), 0.01)
			_hands[k].transform = Transform3D(_fingers(Vector3(-s * 0.10, 0.35, -1).normalized(), Vector3(-s, 0.25 * (1.0 - clap), 0)).scaled_local(Vector3.ONE * size), place)
			_hands[k].visible = born > 0.02 and gone < 0.98 and (left if t < HIT else _alive()) > 0.02
			_puffs[k].position = place + Vector3(s * 6, -10, 40) * S
			tune(_puffs[k], {"t": now + k * 0.4, "power": 0.85 * swell(t, 0.40, 0.52, 1.1, 1.4) * _alive()})
		var b := t - HIT
		if _prey != null:
			var squeeze := clampf(b / 0.10, 0.0, 1.0)
			_prey.visible = struck and squeeze < 1.0 and not held
			_prey.transform = Transform3D(Basis.from_scale(Vector3(lerpf(1.0, 0.10, squeeze), 1, 1)) * Basis(Vector3.UP, -_roll), Forge.place(_ground.x, _ground.y, 5 + 18 * squeeze))
			tune(_prey, {"dim": 0.95})
		for k in 2:
			var u := clampf((b - 0.02 - 0.07 * k) / 0.40, 0.0, 1.0)
			_rings[k].transform = Transform3D(Basis(Vector3.RIGHT, 0.5).scaled_local(Vector3.ONE * lerpf(0.4, 2.6 + 0.8 * k, sqrt(u))), _end + Vector3(0, 40, 0) * S)
			Forge.dial(_rings[k], 1.1 * (1.0 - u) * _alive() if u > 0.0 and u < 1.0 else 0.0)
		_boom(b - 0.06, 0.30)


## Battle Ox: agacha los cuernos, embiste a traves de la mesa, lanza la carta por el aire y la parte de un hachazo al caer.
class Ox extends Self.Own:
	const HIT := 0.84
	const ENDS := 2.0
	const BREAKS := 0.0
	const CHOP := 1.08
	var _axe: Node3D
	var _dust: MultiMeshInstance3D
	var _crack: MeshInstance3D
	var _rocks: MultiMeshInstance3D
	var _prey: MeshInstance3D
	var _roll := 0.0
	var _rush := []
	var _cut := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.20, 0.07)))
		_summon(dress, 0.92, Color(1.0, 0.30, 0.10), {"reach": 160.0}, Color(0.26, 0.20, 0.16))
		_body = _part(["ox"], _build_body)
		_give_arms("ox", _build_arm, _build_cuff, _build_fist)
		_axe = _part(["ox axe"], _build_axe, _body)
		_dust = smoke(70, spot(0, 0, 4), {"tone": Color(0.30, 0.25, 0.22), "ring": 14.0, "until": 0.22, "life": 0.8, "climb": 22.0, "drift": 60.0, "size": 34.0, "power": 0.45})
		_crack = _floor(Vector2(190, 190), Base.CRACKS, {"tone": tone})
		_rocks = _chunks(f.box(6.0, 5.0, 5.0, 1.2), 60, {"size": 0.9, "spin": 9.0, "deep": Color(0.10, 0.11, 0.14), "bright": Color(0.55, 0.57, 0.62)})
		for i in 6: _rush.append(laser(1.6 + 0.8 * (i % 3), tone.lerp(Color.WHITE, 0.25 * (i % 3))))
		_cut = [laser(5.0, tone), laser(1.5, tone.lerp(Color.WHITE, 0.85))]


	func take(art: Texture2D, roll: float) -> void:
		_prey = f.card(art)
		_roll = roll
		tune(_prey, {"still": 1.0, "edge": tone})
		_slice(art, roll, [[atan2(-_way.y, -_way.x) + PI / 2, 0.0]])


	func _crimson() -> ShaderMaterial: return f.metal(Color(0.84, 0.05, 0.05), 0.22, 0.25, 0.60)
	func _gold() -> ShaderMaterial: return f.metal(Color(0.96, 0.74, 0.16), 0.22, 0.25, 0.92)
	func _hide() -> ShaderMaterial: return f.metal(Color(0.20, 0.085, 0.045), 0.42, 0.25, 0.25)
	func _horn() -> ShaderMaterial: return f.metal(Color(0.72, 0.62, 0.30), 0.26, 0.3, 0.6)


	func _build_body(n: Node3D) -> void:
		for s: float in [-1.0, 1.0]:
			var leg := Transform3D(Basis(Vector3.BACK, s * 0.18), Vector3(s * 8.0, 0, 0) * S)
			_turn(n, [[0, 5.4, 4.6, 6.6], [4, 5.0, 4.6, 5.6], [7, 3.8, 4, 4]], f.metal(Color(0.05, 0.04, 0.04), 0.4, 0.2, 0.4), leg)
			_turn(n, [[6, 4.4, 4.8, 4.6], [15, 5.6, 6.2, 5.4], [24, 5.2, 5.4, 5.2], [32, 7.4, 6.8, 7.2], [44, 9.6, 8.6, 8.8], [54, 9.0, 8, 8]], _hide(), leg)
			_turn(n, [[8, 5.6, 5.8, 5.8], [10, 6.0, 6.2, 6.2], [22, 6.6, 6.8, 6.8], [24, 7.0, 7.2, 7.2]], _crimson(), leg)
			for q: Array in [[9.0, 6.1], [23.4, 7.0]]: _hoop(n, (leg.basis * Vector3(0, q[0], 0)) + Vector3(s * 8, 0, 0), q[1], 0.9, _gold(), Basis(Vector3.BACK, s * 0.18))
			_trimmed(n, _both([[-5.4, 4], [6.2, 4], [7.4, -9], [1.0, -14], [-4.4, -9]], s), 1.6, _crimson(), _gold(), Vector3(s * 8.4, 51, 8.6), Basis(Vector3.UP, s * 0.36) * Basis(Vector3.RIGHT, -0.12), 0.7)
			# Hombreras rojas con pincho.
			_shell(n, [[-8, 8, 6.4, 2, 0], [0, 12.4, 10.4, 2, 0.4], [8, 12.6, 9.6, 2, 0.6], [15, 9.4, 6.4, 1.4, 0.4], [20, 5.0, 2.4, 1.0, -0.4]], s, Vector3(s * 17.0, 82, 0), 0.02, _crimson(), _gold(), 1.1)
			for k in 4: _blob(n, Vector3(s * (12 + k * 5.6), 77.4 - k * 1.0, 10.6 - k * 0.7), Vector3.ONE * 1.3, _gold())
			_taper(n, [Vector3(s * 24, 92, 0), Vector3(s * 28, 98, 0), Vector3(s * 31, 104, -1), Vector3(s * 32, 113, -2)], 2.8, 0.1, _gold(), 14)
			_plate(n, _both([[0.6, 7], [8, 8.6], [15, 5], [14, -4], [7, -7.6], [0.6, -5.4]], s), 2.8, _hide(), Vector3(0, 74, 9.6), Basis(Vector3.UP, s * 0.24) * Basis(Vector3.RIGHT, -0.14), 1.8)
			for k in 3: _plate(n, _both([[0.4, 2.8], [5.8, 3.6], [5.2, -1.8], [0.4, -3.2]], s), 1.5, _hide(), Vector3(0, 63.4 - k * 5.8, 8.2 - k * 0.3), Basis(Vector3.UP, s * 0.18), 0.8)
			# Los cuernos, largos y casi horizontales.
			_hoop(n, Vector3(s * 8.4, 101.6, 0.6), 3.6, 1.2, _gold(), Basis(Vector3.BACK, PI / 2 - s * 0.10))
			_taper(n, [Vector3(s * 7.0, 101.4, 0.6), Vector3(s * 22, 100, 3), Vector3(s * 36, 102, 5), Vector3(s * 41, 117, 3)], 3.6, 0.12, _horn(), 28, 0.8)
			_plate(n, _both([[1.2, -0.6], [5.0, 1.3], [4.6, -0.6], [2.4, -1.4]], s), 0.8, f.slot(0), Vector3(0, 99.0, 7.2), Basis(Vector3.UP, s * 0.36), 0.1, false)
			_blob(n, Vector3(s * 1.7, 89.4, 13.6), Vector3(0.9, 0.8, 0.6), f.slot(1), Basis.IDENTITY, false)
			_taper(n, [Vector3(s * 6.4, 97, -1), Vector3(s * 11, 96, -2), Vector3(s * 14, 94, -2), Vector3(s * 17, 91, -3)], 2.2, 0.3, _hide(), 10, 0.9, 0.5)
		_turn(n, [[46, 11.6, 8.6, 9.0], [53, 10.4, 7.4, 8.2], [60, 11.6, 7.6, 8.8], [69, 17.0, 9.0, 11.0], [77, 19.6, 9.8, 11.4], [84, 15.6, 8.8, 9.0], [89, 8.6, 7.4, 7.6], [94, 6.4, 6.8, 6.8]], _hide())
		for k in 2: f.rod(Vector3((k * 2 - 1) * 15, 86, 8.6) * S, Vector3((1 - k * 2) * 10, 55, 9.6) * S, 1.5, _crimson(), n)
		_hoop(n, Vector3(0, 53, 0), 10.8, 2.2, _gold(), Basis.from_scale(Vector3(1, 1, 0.82)))
		_plate(n, [[-4.6, 3.6], [0, 5.4], [4.6, 3.6], [4.6, -3.6], [0, -5.4], [-4.6, -3.6]], 2.0, _crimson(), Vector3(0, 53, 8.4))
		_trimmed(n, [[-5.6, 2], [5.6, 2], [5.0, -20], [0, -27], [-5.0, -20]], 1.1, _crimson(), _gold(), Vector3(0, 48.6, 9.4), Basis(Vector3.RIGHT, -0.06), 0.8)
		# Cabeza de toro: hocico largo, aro y yelmo rojo con su uve de oro.
		_turn(n, [[90, 5.0, 6.4, 5.4, 0], [95, 6.6, 7.4, 6.8, 0], [100, 7.0, 7.8, 6.8, 0], [105, 6, 6.6, 5.6, 0], [109, 2.4, 3, 2.4, 0]], _hide())
		f.add(loft([[0, 5.6, 4.8, 4.6], [5, 4.6, 3.8, 3.8], [9, 4.2, 3.2, 3.4], [11.6, 3.6, 2.6, 2.8], [12.6, 1.6, 1.2, 1.2]], 22), _hide(), Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0, 94.6, 3) * S), n)
		_hoop(n, Vector3(0, 86.8, 13.4), 2.6, 0.55, _gold(), Basis(Vector3.RIGHT, PI / 2 + 0.2))
		_turn(n, [[99.6, 7.8, 8.4, 7.4, 0], [103, 7.6, 8.2, 7.0, 0], [108, 5.8, 6.4, 5.0, 0], [112, 2.4, 3, 2.0, 0], [114, 0.6, 0.6, 0.6, 0]], _crimson())
		for s: float in [-1.0, 1.0]: _plate(n, _both([[0, -3.0], [7.0, 5.6], [7.6, 3.0], [0, -7.0]], s), 1.4, _gold(), Vector3(0, 103.4, 7.0), Basis(Vector3.UP, s * 0.34) * Basis(Vector3.RIGHT, -0.16), 0.4)
		_plate(n, [[-2.2, 2], [0, 5], [2.2, 2], [1.4, -5], [0, -8], [-1.4, -5]], 1.4, _crimson(), Vector3(0, 98.6, 7.6), Basis(Vector3.RIGHT, 0.16), 0.5)
		_taper(n, [Vector3(0, 106, 6), Vector3(0, 113, 8), Vector3(0, 119, 6), Vector3(0, 128, 0)], 2.8, 0.1, _gold(), 18, 0.9, 0.5)


	func _build_arm(n: Node3D) -> void:
		_turn(n, [[-12, 6.2, 6.0, 6.2], [-3, 7.4, 7.0, 7.2], [12, 5.0, 5.0, 5.0]], _hide())


	func _build_cuff(n: Node3D) -> void:
		_turn(n, [[-12, 5.2, 5.2, 5.2], [-4, 6.6, 6.2, 6.4], [12, 4.0, 4.0, 4.0]], _hide())
		_turn(n, [[0, 7.0, 6.8, 6.8], [2, 7.4, 7.2, 7.2], [10, 5.6, 5.6, 5.6], [11.6, 6.0, 6.0, 6.0]], _crimson())
		for y: float in [1.0, 11.0]: _hoop(n, Vector3(0, y, 0), 7.2 if y < 5 else 5.9, 0.8, _gold())


	func _build_fist(n: Node3D) -> void:
		_knuckles(n, _hide(), 1.30)


	## El hacha a lo largo de +Z: el mango pasa por la mano y la hoja blanca, enorme, hacia +X.
	func _build_axe(n: Node3D) -> void:
		var steel_ := f.metal(Color(0.97, 0.98, 1.0), 0.16, 0.08, 0.72)
		f.rod(Vector3(0, 0, -34) * S, Vector3(0, 0, 62) * S, 2.0, f.metal(Color(0.06, 0.20, 0.13), 0.35, 0.3, 0.7), n)
		f.add(_crescent(Vector2(14, 2), Vector2(66, 44), Vector2(10, 92), Vector2(14, 2), Vector2(14, 44), Vector2(10, 92), 1.9), steel_, Transform3D.IDENTITY, n)
		f.add(_crescent(Vector2(14.4, 1), Vector2(67.6, 44), Vector2(10.4, 93), Vector2(14, 2), Vector2(65.2, 44), Vector2(10, 92), 0.6), f.slot(1), Transform3D.IDENTITY, n, false)
		f.add(f.prism(poly([[-3, 33], [16, 26], [18, 62], [-3, 55]]), -2.0, 2.0, 1.0, true), steel_, Transform3D.IDENTITY, n)
		f.add(f.prism(poly([[-5, 36], [-22, 43], [-5, 50]]), -1.8, 1.8, 0.9, true), steel_, Transform3D.IDENTITY, n)
		for z: float in [32.0, 54.0]: f.add(f.tube(3.4, 3.4, 4.0, 18), _gold(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, z) * S), n)
		_blob(n, Vector3(0, 0, 43), Vector3(4.4, 3.6, 4.4), _crimson())
		_blob(n, Vector3(0, 0, -36), Vector3(3.2, 3.2, 3.2), _gold())
		_taper(n, [Vector3(0, 0, 60), Vector3(0, 0, 66), Vector3(0, 0, 72), Vector3(0, 0, 80)], 2.4, 0.1, _gold(), 12)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.6, ENDS) * _alive())
		_opening(t)
		_round(t)
		var low := smoothstep(0.36, 0.58, t)                       # agacha y retrocede
		var dash := pow(clampf((t - 0.66) / 0.18, 0.0, 1.0), 1.7)
		var toss := land(t, HIT, HIT + 0.12, 1.0)
		var chop := pow(clampf((t - 0.98) / 0.10, 0.0, 1.0), 2.0)
		var back := smoothstep(1.24, 1.50, t)
		var run := (-14.0 * low * (1.0 - dash) + 48.0 * dash - 30.0 * smoothstep(0.90, 1.04, t)) * (1.0 - back)
		var paw := swell(t, 0.40, 0.46, 0.60, 0.66) * sin(now * 22.0)
		var bow_ := 0.62 * low * (1.0 - toss) - 0.16 * toss * (1.0 - chop) + 0.34 * chop * (1.0 - back)
		_stand(t, Vector3(_way.x * run, 36 + _way.y * run, 4), 124.0, Basis(Vector3.RIGHT, bow_) * Basis(Vector3.BACK, 0.03 * paw))
		var lift := smoothstep(0.88, 0.98, t)
		var grip := Vector3(24, 58, 14).lerp(Vector3(32, 62, -10), low).lerp(Vector3(12, 112, -2), lift).lerp(Vector3(3, 62, 34), chop).lerp(Vector3(24, 58, 14), back)
		var way := Vector3(0.12, 1.0, 0.12).normalized().slerp(Vector3(0.45, 0.65, -0.70).normalized(), low).slerp(Vector3(0.05, 0.75, -0.75).normalized(), lift).slerp(Vector3(0, -0.10, 1.0).normalized(), chop).slerp(Vector3(0.12, 1.0, 0.12).normalized(), back)
		var face_ := Vector3(0, 0, -1).lerp(Vector3(1, 0.01, 0), maxf(lift, 0.0) * (1.0 - back))
		_axe.transform = Transform3D(look(way, face_), grip * S)
		_reach("R", Vector3(19, 82, 0), grip, Vector3(1, -0.7, -0.2), 24, 24, way, Vector3(0, 0, 1))
		_limbs["handR"].transform.basis = look(way, face_)
		var two := lift * (1.0 - back)
		_reach("L", Vector3(-19, 82, 0), Vector3(-34, 56, 12).lerp(Vector3(-32, 46, 18), low).lerp(grip - way * 14.0, two), Vector3(-1, -0.7, -0.2), 24, 24, Vector3(-0.1, -0.7, 1), Vector3(0, 1, 0))
		_eyes.set_shader_parameter("power", 1.3 + 1.6 * low)
		_core.set_shader_parameter("power", 0.4 + 2.2 * low * (1.0 - toss))
		tune(_dust, {"t": t - 0.64})
		for i in 6:
			var side := (i - 2.5) * 11.0
			stretch(_rush[i], _path(-0.12, 10 + 13 * (i % 3), side), _path(-0.12 + 0.9 * dash, 10 + 13 * (i % 3), side))
			Forge.dial(_rush[i], 0.55 * swell(t, 0.70, 0.76, 0.84, 0.96) * left)
		var b := t - HIT
		if _prey != null:
			var fly := clampf(b / (CHOP - HIT), 0.0, 1.0)
			_prey.visible = struck and fly < 1.0 and not held
			_prey.transform = Transform3D(Basis(Vector3(_way.y, 0, -_way.x), -TAU * fly) * Basis(Vector3.UP, -_roll), Forge.place(_ground.x, _ground.y, 5 + 66 * sin(fly * PI)))
			tune(_prey, {"dim": 0.95})
		var c := t - CHOP
		tune(_crack, {"age": maxf(c, 0.0), "open": clampf(c / 0.10, 0.0, 1.0) * (1.0 - smoothstep(0.40, 0.75, c)) * _alive() if _end.y <= 0.0 else 0.0})
		tune(_rocks, {"t": c})
		for i in 2:
			stretch(_cut[i], _path(0.55, 7), _path(1.42, 7))
			Forge.dial(_cut[i], [0.5, 1.0][i] * swell(c, -0.01, 0.02, 0.12, 0.30) * _alive() if _end.y <= 0.0 else 0.0)
		_boom(c, 0.26, 0.0, 44.0, 30.0)
