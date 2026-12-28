extends RefCounted
## Campeones de Kaiba (Pen K34): paladin solar de los guerreros y serafin de magos y hadas.

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Body := preload("res://scenes/duel/duel_champions_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## El paladin: alza el espadon con las dos manos, la hoja se alarga en luz hasta cruzar la mesa y cae.
class Paladin extends Body.Champion:
	const HIT := 0.86
	const ENDS := 2.0
	const BREAKS := 0.02
	const FALLS := 0.72
	var _cape: MeshInstance3D
	var _sword: Node3D
	var _beam: MeshInstance3D
	var _ray := []
	var _arc: MeshInstance3D
	var _crack: MeshInstance3D
	var _rocks: MultiMeshInstance3D
	var _trail := []
	var _drink: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.42, 0.12)))
		_summon(dress, 0.88, Color(1.0, 0.72, 0.30), {"way": Vector3(_way.x, 0.9, _way.y)})
		_body = _part(["paladin"], _build_body)
		_give_arms("paladin", _build_arm, _build_cuff, _build_fist)
		_sword = _part(["paladin sword"], _build_sword, _body)
		_cape = _cloth(_body, {"deep": Color(0.10, 0.01, 0.02), "bright": Color(0.62, 0.05, 0.07), "edge": Color(1.0, 0.68, 0.25), "top": 77.0, "fall": 80.0, "w0": 12.0, "w1": 33.0, "bulge": -9.0, "notch": 0.10})
		_beam = f.add(f.prism(PackedVector2Array([Vector2(-5.5, 0), Vector2(5.5, 0), Vector2(6.5, 78), Vector2(0, 100), Vector2(-6.5, 78)]), -0.4, 0.4, 0.2, true), f.ray_paint(tone.lerp(Color.WHITE, 0.25)), Transform3D.IDENTITY, null, false)
		_ray = [laser(9.0, tone), laser(2.6, tone.lerp(Color.WHITE, 0.8))]
		_crack = _floor(Vector2(190, 190), Base.CRACKS, {"tone": tone})
		_rocks = _chunks(f.box(6.0, 5.0, 5.0, 1.2), 70, {"size": 0.95, "spin": 9.0, "deep": Color(0.10, 0.11, 0.14), "bright": Color(0.55, 0.57, 0.62)})
		for i in 6: _trail.append(f.add(f.prism(PackedVector2Array([Vector2(-3.4, -2), Vector2(0, -3.6), Vector2(3.4, -2), Vector2(1.4, 26), Vector2(0, 40), Vector2(-1.4, 26)]), -0.4, 0.4, 0.2, true), f.ray_paint(tone.lerp(Color.WHITE, 0.35)), Transform3D.IDENTITY, null, false))
		_drink = cubes(GATHER, 90, shades(tone), {"on": 0.0}, spot(0, 0, 60))


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[atan2(-_way.y, -_way.x) + PI / 2, 1.0]])


	func _iron() -> ShaderMaterial: return f.metal(Color(0.78, 0.82, 0.90), 0.24, 0.45, 0.70)
	func _gold() -> ShaderMaterial: return f.metal(Color(0.98, 0.62, 0.20), 0.24, 0.25, 0.92)
	func _dark() -> ShaderMaterial: return f.metal(Color(0.09, 0.10, 0.14), 0.40, 0.4, 0.8)


	func _build_body(n: Node3D) -> void:
		for s: float in [-1.0, 1.0]:
			var leg := Transform3D(Basis(Vector3.BACK, s * 0.12), Vector3(s * 6.0, 0, 0) * S)
			_turn(n, [[2, 3.4, 4, 4], [10, 4.6, 5.4, 4.4], [19, 5.4, 6, 5], [26, 4.2, 4, 4.8], [31, 5.4, 4.4, 5.8], [42, 7.2, 6.4, 6.4], [53, 7.4, 6.6, 6.6]], _iron(), leg)
			f.add(loft([[-5, 3, 4, 0.4], [2, 4.0, 4.6, 0.4], [8, 3.4, 3.2, 0.4], [16, 0.5, 1.2, 0.3]], 18), _iron(), leg, n)
			for q: Array in [[3.0, 4.4], [21.5, 5.9]]: _hoop(n, (leg.basis * Vector3(0, q[0], 0)) + Vector3(s * 6, 0, 0.3), q[1], 0.8, _gold(), Basis(Vector3.RIGHT, 0.14))
			_trimmed(n, [[0, 9], [5.2, 3], [3.6, -4], [0, -9], [-3.6, -4], [-5.2, 3]], 1.6, _iron(), _gold(), leg.basis * Vector3(0, 28, 5.0) + Vector3(s * 6, 0, 0), Basis(Vector3.RIGHT, -0.05), 0.6)
			_plate(n, [[-0.9, 9], [0.9, 9], [0.5, -9], [-0.5, -9]], 0.8, _gold(), leg.basis * Vector3(0, 13, 4.8) + Vector3(s * 6, 0, 0))
			# Escarcelas.
			for k in 3:
				_trimmed(n, _both([[-4.6, 4], [5.4, 4], [6.6 - k * 0.6, -6], [1.2, -10], [-3.8, -6]], s), 1.4, _iron(), _gold(), Vector3(s * (6.4 + k * 0.9), 50 - k * 5.4, 6.4 + 1.1 * (2 - k) * 0.6), Basis(Vector3.UP, s * 0.36) * Basis(Vector3.RIGHT, -0.10), 0.5)
			# Hombreras de tres laminas.
			for k in 3:
				_shell(n, [[-5, 5.6, 4.6, 2, 0], [2, 9.4 - k, 7.4 - k * 0.7, 2, 0.4], [9, 9.0 - k, 6.0 - k, 1.6, 0.2], [15 - k, 6.2 - k, 2.6, 1.0, -0.6], [18 - k, 3.4 - k * 0.7, 0.7, 0.6, -1.2]], s, Vector3(s * (12.0 + k * 1.2), 78 - k * 5.6, 0), 0.10 - 0.30 * k, _iron(), _gold(), 0.8)
			_taper(n, [Vector3(s * 20, 82, 0), Vector3(s * 25, 87, 0), Vector3(s * 27, 93, -1), Vector3(s * 25, 101, -2)], 2.2, 0.1, _gold())
			# Alas del yelmo.
			for k in 4: _feather(n, Vector3(s * 5.6, 93 + k * 2.2, 0.5 - k * 0.6), PI / 2 - s * (0.95 - 0.20 * k), 11 + k * 3.4, 2.0, _gold())
		# Coraza.
		_turn(n, [[47, 9.0, 6.6, 6.8], [53, 7.6, 5.4, 5.8], [58, 8.0, 5.6, 6.2], [66, 12.0, 6.8, 8.0], [73, 13.6, 7.2, 8.4], [79, 11.0, 6, 6.2], [83, 5, 4.2, 4.2], [87, 4, 4, 4]], _iron())
		_hoop(n, Vector3(0, 53.4, 0), 7.6, 1.4, _gold(), Basis.from_scale(Vector3(1, 1, 0.80)))
		_plate(n, [[-3.4, 3.2], [3.4, 3.2], [3.4, -3.2], [-3.4, -3.2]], 1.6, _gold(), Vector3(0, 53.4, 5.8))
		_trimmed(n, [[-9.4, 3], [0, 6.4], [9.4, 3], [8.0, -7], [0, -14], [-8.0, -7]], 1.4, _iron(), _gold(), Vector3(0, 72, 7.2), Basis(Vector3.RIGHT, -0.10), 0.7)
		# El sol del pecho.
		_blob(n, Vector3(0, 71, 9.2), Vector3(2.6, 2.6, 1.2), f.slot(1), Basis.IDENTITY, false)
		for k in 8:
			var g := k * TAU / 8
			_plate(n, [[-0.7, 3.4], [0.7, 3.4], [0, 7.4 if k % 2 == 0 else 5.4]], 0.7, f.slot(0), Vector3(0, 71, 8.7), Basis(Vector3.BACK, g), 0.1, false)
		_trimmed(n, [[-4.6, 2], [4.6, 2], [4.0, -20], [0, -27], [-4.0, -20]], 0.9, _dark(), _gold(), Vector3(0, 49.6, 7.6), Basis(Vector3.RIGHT, -0.06), 0.6)
		# Yelmo con cresta.
		_turn(n, [[83.5, 3.4, 4, 5.4, 0], [87, 5.0, 5.4, 6.4, 0], [92, 5.7, 6.2, 6.6, 0], [97, 5.2, 5.8, 5.6, 0], [101, 3.4, 4, 3.4, 0], [103, 0.6, 0.8, 0.6, 0]], _iron())
		_plate(n, [[-4.9, 1.1], [-0.7, 0.4], [0.7, 0.4], [4.9, 1.1], [4.4, -0.7], [0.7, -0.8], [0.7, -6], [0, -7], [-0.7, -6], [-0.7, -0.8], [-4.4, -0.7]], 0.8, f.slot(0), Vector3(0, 92.6, 6.2), Basis.IDENTITY, 0.1, false)
		_plate(n, [[-1.2, 12], [1.2, 12], [1.6, 2.4], [0.9, 0], [-0.9, 0], [-1.6, 2.4]], 1.4, _gold(), Vector3(0, 93.4, 5.0), Basis(Vector3.RIGHT, -0.34), 0.4)
		for s: float in [-1.0, 1.0]: _plate(n, _both([[0.9, -0.6], [5.0, 0.2], [4.6, -6], [2.2, -9.6]], s), 1.2, _iron(), Vector3(0, 91.4, 5.6), Basis(Vector3.UP, s * 0.36), 0.4)
		var plume := f.metal(Color(0.80, 0.04, 0.06), 0.62, 0.05, 0.15)
		for k in 7: _taper(n, [Vector3((k - 3) * 0.6, 101, 1), Vector3((k - 3) * 1.2, 112, 0), Vector3((k - 3) * 2.4 + 5 * _m, 115, -4), Vector3((k - 3) * 3.2 + 12 * _m, 106 - absf(k - 3) * 1.4, -8)], 1.8, 0.2, plume, 14, 0.7)


	func _build_arm(n: Node3D) -> void:
		_turn(n, [[-9.5, 3.8, 3.8, 3.8], [0, 4.4, 4.4, 4.4], [9.5, 3.6, 3.6, 3.6]], _dark())


	func _build_cuff(n: Node3D) -> void:
		_blob(n, Vector3(0, -9.6, 0), Vector3(4.6, 4.6, 4.6), _iron())
		_turn(n, [[-8, 4.4, 4.4, 4.4], [2, 4.2, 4.2, 4.2], [8, 4.8, 4.8, 4.8], [9.6, 5.4, 5.4, 5.4]], _iron())
		for q: Array in [[-6.6, 4.7], [9.2, 5.3]]: _hoop(n, Vector3(0, q[0], 0), q[1], 0.7, _gold())


	func _build_fist(n: Node3D) -> void:
		_knuckles(n, _iron(), 1.05)


	## La hoja va a lo largo de +Z; las manos, en el origen y en -8.
	func _build_sword(n: Node3D) -> void:
		var steel_ := f.metal(Color(0.86, 0.90, 1.0), 0.14, 0.25, 0.92)
		for q: Array in [[5.2, 0.0, 1.5, steel_], [2.0, -1.8, 1.8, _gold()], [0.8, -2.1, 2.1, f.slot(1)]]:
			var w: float = q[0]
			f.add(f.prism(PackedVector2Array([Vector2(-w, 12), Vector2(w, 12), Vector2(w * 0.86, 78), Vector2(0, 92), Vector2(-w * 0.86, 78)]) if w > 3 else PackedVector2Array([Vector2(-w, 12), Vector2(w, 12), Vector2(w * 0.7, 66), Vector2(0, 72), Vector2(-w * 0.7, 66)]), -1.5 if w > 3 else q[1], q[2], 1.2 if w > 3 else 0.3, true), q[3], Transform3D.IDENTITY, n)
		for s: float in [-1.0, 1.0]: _taper(n, [Vector3(0, 0, 9), Vector3(s * 8, 0, 9), Vector3(s * 15, 0, 11), Vector3(s * 19, 0, 19)], 2.6, 0.5, _gold(), 16, 0.9, 1.0, Vector3(0, 1, 0))
		_blob(n, Vector3(0, 0, 9.6), Vector3(4.0, 3.2, 3.6), _gold())
		_blob(n, Vector3(0, 2.6, 9.6), Vector3(1.8, 1.4, 1.8), f.slot(1), Basis.IDENTITY, false)
		f.rod(Vector3(0, 0, 7) * S, Vector3(0, 0, -14) * S, 1.7, _dark(), n)
		_blob(n, Vector3(0, 0, -16), Vector3(3, 3, 3), _gold())


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.6, ENDS) * _alive())
		_opening(t)
		_round(t)
		var charge := smoothstep(0.36, 0.66, t)
		var fall := pow(clampf((t - FALLS) / (HIT - FALLS), 0.0, 1.0), 2.2) * (1.0 - smoothstep(1.24, 1.44, t))
		var out := _stand(t, Vector3(0, 36, 4), 124.0, Basis(Vector3.UP, _m * (0.30 * fall - 0.18 * charge * (1.0 - fall))) * Basis(Vector3.BACK, -_m * 0.10 * fall))
		tune(_cape, {"t": now, "gust": 0.20 * charge + 0.75 * fall})
		# Del pecho a lo alto, y de ahi al rival.
		var grip := Vector3(_m * 4, 62, 19).lerp(Vector3(-_m * 2, 98, 12), charge).lerp(Vector3(_m * 13, 74, 24), fall)
		var goal_ := _inside(_end + Vector3(0, 6, 0) * S - _world(grip))
		var way := Vector3(_m * 0.10, 1.0, 0.10).normalized().slerp(Vector3(-_m * 0.42, 1.0, -0.10).normalized(), charge).slerp(goal_, fall)
		_sword.transform = Transform3D(look(way, Vector3(0, 0, 1)), grip * S)
		var k := 0
		for key: String in ["R", "L"]:
			var s := _m if key == "R" else -_m
			_reach(key, Vector3(s * 14, 74, 2), grip - way * (0.5 + 8.0 * k), Vector3(s * 1.0, -0.8, 0.3), 19, 19, way, Vector3(0, 0, 1))
			_limbs["hand" + key].transform.basis = look(way, Vector3(0, 0, 1))
			k += 1
		_eyes.set_shader_parameter("power", 1.2 + 0.8 * charge)
		_core.set_shader_parameter("power", 0.6 + 2.2 * charge * (1.0 - smoothstep(1.1, 1.4, t)))
		# Hoja de luz: crece en lo alto y al caer llega mas alla de la carta.
		var hand := _world(grip)
		var long := lerpf(92.0, 128.0, charge)
		var need := (_end - hand).length() / S + 46.0
		long = lerpf(long, need, fall)
		var glow_ := charge * (1.0 - smoothstep(1.02, 1.26, t)) * left
		var dir := (_body.transform.basis * way).normalized()
		_beam.transform = Transform3D(look(dir, Vector3(0, 0.7, 0.7)).scaled_local(Vector3(1.0 + 0.5 * fall, 1, long / 100.0)), hand)
		Forge.dial(_beam, 0.55 * glow_)
		for i in 2:
			stretch(_ray[i], hand + dir * 10 * S, hand + dir * long * 0.97 * S)
			Forge.dial(_ray[i], [0.30, 0.9][i] * glow_)
		_drink.position = hand + dir * 60 * S
		tune(_drink, {"t": now, "on": 1.2 * swell(t, 0.36, 0.46, 0.62, FALLS) * left})
		# El golpe: la mesa se raja y las llamas de luz corren por la linea.
		var b := t - HIT
		tune(_crack, {"age": maxf(b, 0.0), "open": clampf(b / 0.10, 0.0, 1.0) * (1.0 - smoothstep(0.45, 0.85, b)) * _alive() if _end.y <= 0.0 else 0.0})
		tune(_rocks, {"t": b})
		for i in _trail.size():
			var u := (i + 1.5) / _trail.size()
			var e := b - 0.03 * i
			_trail[i].transform = Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 0.9, -0.43)).scaled_local(Vector3(1, 1, 0.5 + 0.8 * swell(e, 0.0, 0.10, 0.12, 0.40))), _path(u, 1.0))
			Forge.dial(_trail[i], 0.8 * swell(e, 0.0, 0.04, 0.10, 0.36) * _alive() if _end.y <= 0.0 else 0.0)
		_boom(b, 0.26, 0.03, 34.0, 30.0)


## El serafin: abre sus seis alas, ocho espadas de luz se forman a su alrededor y caen en circulo sobre la carta.
class Seraph extends Body.Champion:
	const HIT := 0.90
	const ENDS := 2.05
	const BREAKS := 0.06
	const MANY := 8
	var _wings := []
	var _gown := []
	var _ring: MeshInstance3D
	var _blades := []
	var _streaks := []
	var _star: MeshInstance3D
	var _tower := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.80, 0.42)))
		_summon(dress, 0.84, Color(1.0, 0.82, 0.45), {}, Color(0.42, 0.36, 0.26))
		_lit = 0.85
		_body = _part(["seraph"], _build_body)
		for q: Array in [[1.02, 62.0, 9], [0.28, 58.0, 8], [-0.52, 48.0, 7]]:
			for s: float in [-1.0, 1.0]:
				_wings.append([_part(["seraph wing", s, q[1]], _build_wing.bind(s, q[1], q[2]), _body), s, q[0]])
		_give_arms("seraph", _build_arm, _build_cuff, _build_palm)
		var white := {"deep": Color(0.36, 0.32, 0.40), "bright": Color(0.98, 0.95, 0.90), "edge": Color(1.0, 0.68, 0.22), "notch": 0.0, "folds": 13.0}
		_gown = [_cloth(_body, white.merged({"top": 55.0, "fall": 60.0, "w0": 7.4, "w1": 21.0, "bulge": 7.0})), _cloth(_body, white.merged({"top": 56.0, "fall": 62.0, "w0": 8.0, "w1": 26.0, "bulge": -7.0}))]
		_ring = f.add(f.ring(13.5, 0.9, 60), f.ray_paint(tone.lerp(Color.WHITE, 0.4)), Transform3D.IDENTITY, _body, false)
		for i in MANY:
			_blades.append(_part(["seraph blade"], _build_blade))
			_streaks.append(laser(1.6, tone))
		var small := PlaneMesh.new()
		small.size = Vector2(150, 150) * S
		_star = f.add(small, f.paint(Base.SEAL, {"tone": tone.lerp(Color.WHITE, 0.15)}), Transform3D(Basis.IDENTITY, Forge.place(goal.x, goal.y, 2.4)), null, false)
		_tower = [laser(24.0, tone), laser(11.0, tone.lerp(Color.WHITE, 0.6))]


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.4, 0.0], [1.45, 2.0], [2.5, -1.0]])


	func _ivory() -> ShaderMaterial: return f.metal(Color(0.60, 0.61, 0.70), 0.40, 0.15, 0.35)
	func _gold() -> ShaderMaterial: return f.metal(Color(0.86, 0.52, 0.16), 0.26, 0.25, 0.92)
	func _face_() -> ShaderMaterial: return f.metal(Color(0.70, 0.52, 0.44), 0.55, 0.03, 0.06)


	func _build_body(n: Node3D) -> void:
		_turn(n, [[46, 7.6, 5.4, 5.6], [54, 5.6, 4.2, 4.6], [60, 6.4, 4.6, 5.2], [67, 9.2, 5.4, 7.2], [72, 9.6, 5.4, 6.4], [77, 8.4, 4.8, 4.6], [80, 4.0, 3.2, 3.2], [85, 2.7, 2.7, 2.7]], _ivory())
		# Peto dorado y ceñidor.
		_trimmed(n, [[-7.6, 5], [-3.2, 2.0], [0, 4.4], [3.2, 2.0], [7.6, 5], [7.0, -5], [0, -13], [-7.0, -5]], 1.3, _gold(), _ivory(), Vector3(0, 68.4, 6.0), Basis(Vector3.RIGHT, -0.10), 0.5)
		_blob(n, Vector3(0, 66.4, 8.4), Vector3(1.7, 2.6, 1.0), f.slot(1), Basis.IDENTITY, false)
		for k in 2: _hoop(n, Vector3(0, 54.6 - k * 2.6, 0.3), 5.9 + k * 0.6, 0.9, _gold(), Basis.from_scale(Vector3(1, 1, 0.86)))
		_trimmed(n, [[-3.0, 2], [3.0, 2], [2.4, -30], [0, -37], [-2.4, -30]], 0.7, _ivory(), _gold(), Vector3(0, 52, 7.0), Basis(Vector3.RIGHT, -0.12), 0.55)
		# Cara y pelo.
		_turn(n, [[83.6, 0.9, 1, 2.2, -2.4], [85, 2.2, 3, 3.2, -1.7], [87.4, 3.6, 4, 4.7, -0.5], [90.5, 4.3, 4.8, 5.2, 0], [94.5, 4.5, 5, 5.2, 0], [98, 3.2, 3.6, 3.6, 0], [99.6, 0.8, 1, 1, 0]], _face_())
		_taper(n, [Vector3(0, 91.4, 4.9), Vector3(0, 90, 5.7), Vector3(0, 89, 6.0), Vector3(0, 88, 5.2)], 0.3, 0.5, _face_(), 6)
		_plate(n, [[-1.2, 0.2], [0, 0.35], [1.2, 0.2], [0, -0.4]], 0.3, f.metal(Color(0.80, 0.35, 0.34), 0.5, 0.0, 0.1), Vector3(0, 86.4, 4.5), Basis.IDENTITY, 0.05)
		var hair := f.metal(Color(0.80, 0.55, 0.18), 0.42, 0.05, 0.40)
		_blob(n, Vector3(0, 95.0, -1.0), Vector3(5.5, 5.6, 5.4), hair)
		for s: float in [-1.0, 1.0]:
			_blob(n, Vector3(s * 1.7, 90.4, 4.7), Vector3(1.0, 0.36, 0.45), f.slot(0), Basis(Vector3.BACK, s * 0.12), false)
			for k in 5:
				var x := s * (3.4 + k * 1.0)
				_taper(n, [Vector3(s * (1.0 + k * 0.5), 99.6 - k * 0.5, 3.6 - k * 1.4), Vector3(x * 1.25, 95 - k, 4.4 - k * 1.4), Vector3(x * 1.05, 84, 3.6 - k * 1.2), Vector3(x * 1.7 + s * k, 66 - k * 5, 3.0 - k * 1.6)], 1.7, 0.2, hair, 18, 0.9, 0.7)
			# Hombreras de pluma y cinta de la diadema.
			for k in 4: _feather(n, Vector3(s * 8.6, 77.4 - k * 1.7, 2.6), (0.55 - 0.34 * k) if s > 0 else PI - (0.55 - 0.34 * k), 13 - k, 2.0, _gold() if k % 2 == 0 else _ivory())
			_wire(n, [Vector3(0, 95.6, 5.5), Vector3(s * 2.6, 96.4, 4.9), Vector3(s * 5.4, 96.6, 1.0)], 0.5, _gold())
		_plate(n, [[0, 5.4], [1.2, 1.2], [0, -1.6], [-1.2, 1.2]], 0.8, _gold(), Vector3(0, 95.8, 5.2), Basis(Vector3.RIGHT, -0.18), 0.2)


	func _build_arm(n: Node3D) -> void:
		_turn(n, [[-9, 2.7, 2.7, 2.7], [0, 2.8, 2.8, 2.8], [9, 2.3, 2.3, 2.3]], _face_())
		_hoop(n, Vector3(0, 1, 0), 3.0, 0.8, _gold())


	func _build_cuff(n: Node3D) -> void:
		_turn(n, [[-10, 2.3, 2.3, 2.3], [-4, 2.7, 2.7, 2.7], [9, 1.7, 1.7, 1.7]], _face_())
		_turn(n, [[-2, 3.4, 3.4, 3.4], [8, 2.6, 2.6, 2.6]], _gold())


	func _build_palm(n: Node3D) -> void:
		_grab(n, _face_(), 0.72, 6.6, 0.20, 0.25)


	## Ala hacia s*X: hueso dorado, plumas largas de marfil y dos capas cortas encima.
	func _build_wing(n: Node3D, s: float, long: float, many: int) -> void:
		var bone := [Vector3(0, 0, 0), Vector3(s * long * 0.22, long * 0.20, 0), Vector3(s * long * 0.42, long * 0.20, 0), Vector3(s * long * 0.62, long * 0.06, 0)]
		_taper(n, bone, 2.4, 0.9, _gold(), 18, 0.9)
		for layer in 3:
			for i in many:
				var u := i / float(many - 1)
				var root := curve(bone[0], bone[1], bone[2], bone[3], lerpf(0.14, 1.0, u))
				var a := lerpf(-1.35, -0.08, pow(u, 0.85))
				var l: float = long * [0.66, 0.40, 0.20][layer] * lerpf(0.62, 1.0, u)
				_feather(n, root + Vector3(0, 0, layer * 0.9 - 0.12 * i), a if s > 0 else PI - a, l, 2.9 - layer * 0.3, [_ivory(), _ivory(), _gold()][layer], f.slot(0) if layer == 0 else null)


	## Espada de luz con la punta en -Y.
	func _build_blade(n: Node3D) -> void:
		var glass := f.metal(Color(1.0, 0.93, 0.74), 0.10, 0.0, 0.85)
		_plate(n, [[0, -44], [2.6, -34], [2.0, 0], [-2.0, 0], [-2.6, -34]], 1.0, glass, Vector3(0, 0, -0.5), Basis.IDENTITY, 0.6)
		_plate(n, [[0, -40], [0.7, -32], [0.6, -2], [-0.6, -2], [-0.7, -32]], 1.7, f.slot(1), Vector3(0, 0, -0.85), Basis.IDENTITY, 0.1, false)
		for s: float in [-1.0, 1.0]: _taper(n, [Vector3(0, 1, 0), Vector3(s * 3, 1, 0), Vector3(s * 6, 2, 0), Vector3(s * 8, 5, 0)], 1.3, 0.2, _gold(), 10)
		f.rod(Vector3(0, 0, 0) * S, Vector3(0, 10, 0) * S, 0.9, _gold(), n)
		_blob(n, Vector3(0, 11, 0), Vector3(1.6, 1.6, 1.6), f.slot(1), Basis.IDENTITY, false)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.6, ENDS) * _alive())
		_opening(t)
		_round(t)
		var open := land(t, 0.20, 0.50, 0.7) * (1.0 - smoothstep(1.30, 1.60, t))
		var call_ := smoothstep(0.28, 0.50, t)
		var send := smoothstep(0.66, 0.76, t) * (1.0 - smoothstep(1.24, 1.44, t))
		_stand(t, Vector3(0, 32, 10), 122.0, Basis(Vector3.BACK, -_m * 0.07 * send) * Basis(Vector3.UP, _m * 0.16 * send))
		for q: Array in _wings:
			var beat := 0.05 * sin(now * 3.6 + q[2]) - 0.16 * send
			var wide := lerpf(0.10, 1.0, open)
			(q[0] as Node3D).transform = Transform3D(Basis(Vector3.BACK, q[1] * (lerpf(-1.15, q[2], open) + beat)) * Basis(Vector3.UP, q[1] * 0.12) * Basis.from_scale(Vector3(lerpf(0.4, 1.0, wide), lerpf(0.6, 1.0, wide), 1)), Vector3(q[1] * 3.6, 70 + 3.0 * signf(q[2]), -5.0 - absf(q[2])) * S)
		for g: MeshInstance3D in _gown: tune(g, {"t": now, "gust": 0.12 + 0.2 * send})
		_ring.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2 - 0.12) * Basis(Vector3.UP, now), Vector3(0, 98, -6) * S)
		Forge.dial(_ring, 1.5 * open)
		var goal_ := _inside(_end - _world(Vector3(_m * 11, 74, 2)))
		var wrist := Vector3(_m * 16, 50, 9).lerp(Vector3(_m * 21, 103, 9), call_).lerp(Vector3(_m * 11, 74, 2) + goal_ * 32, send)
		_reach("R", Vector3(_m * 11, 74, 1), wrist, Vector3(_m, -0.8, 0.1), 18, 17, Vector3(_m * 0.2, 1, 0.1).lerp(goal_, send), Vector3(0, 0, 1))
		_reach("L", Vector3(-_m * 11, 74, 1), Vector3(-_m * 16, 50, 9).lerp(Vector3(-_m * 27, 66, 14), call_), Vector3(-_m, -0.8, -0.1), 18, 17, Vector3(-_m * 0.9, 0.5, 0.3), Vector3(0, 0.3, 1))
		_eyes.set_shader_parameter("power", 0.75)
		_core.set_shader_parameter("power", 0.6 + 0.8 * call_)
		# Espadas: en abanico tras el serafin, vuelan en alto y caen una tras otra alrededor de la carta.
		for i in MANY:
			var u := i / float(MANY)
			var born := land(t, 0.36 + 0.02 * i, 0.50 + 0.02 * i, 0.8) * left
			var fan := lerpf(-1.9, 1.9, i / float(MANY - 1))
			var home := _world(Vector3(sin(fan) * 74, 70 + cos(fan) * 62, -16))
			var g := u * TAU + 0.2
			var ground_ := Forge.place(_ground.x + cos(g) * 37, _ground.y + sin(g) * 43, 0) + Vector3(0, _end.y, 0)
			var high := ground_ + Vector3(cos(g) * 8, 104, sin(g) * 8) * S
			var go := smoothstep(0.64 + 0.008 * i, 0.77 + 0.008 * i, t)
			var drop := pow(clampf((t - 0.79 - 0.011 * i) / 0.055, 0.0, 1.0), 1.6)
			var spot_ := home.lerp(high, go).lerp(ground_ + Vector3(0, 40, 0) * S, drop)
			var gone := smoothstep(1.02, 1.14, t)
			var lay := Basis(Vector3.RIGHT, -0.9) * Basis(Vector3.BACK, fan * -0.9 + PI)
			var down := Basis(Vector3.BACK, -cos(g) * 0.16) * Basis(Vector3.RIGHT, -0.30 + sin(g) * 0.16)
			(_blades[i] as Node3D).visible = born > 0.02 and gone < 0.98
			(_blades[i] as Node3D).transform = Transform3D(Basis(Quaternion(lay.orthonormalized()).slerp(Quaternion(down.orthonormalized()), go)).scaled_local(Vector3.ONE * maxf(born * (1.0 - gone), 0.01)), spot_)
			stretch(_streaks[i], spot_, spot_ + Vector3(0, 90, 0) * S)
			Forge.dial(_streaks[i], 0.7 * swell(drop, 0.02, 0.3, 0.9, 1.0) * left + 0.6 * swell(t, HIT, HIT + 0.02, HIT + 0.05, HIT + 0.2) * _alive())
		var b := t - HIT
		tune(_star, {"t": now * 2.0, "open": lerpf(0.3, 1.0, land(t, 0.72, 0.88, 0.3)), "power": (1.0 * swell(t, 0.70, 0.82, 1.10, 1.40)) * _alive() if _end.y <= 0.0 else 0.0})
		for i in 2:
			stretch(_tower[i], _end + Vector3(0, 0, 0) * S, _end + Vector3(0, 190, -10) * S)
			Forge.dial(_tower[i], [0.30, 0.60][i] * swell(b, 0.02, 0.07, 0.12, 0.34) * _alive())
		_boom(b, 0.24, 0.07)
