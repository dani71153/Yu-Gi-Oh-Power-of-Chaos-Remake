extends RefCounted
## Launcher Spider, Zoa, Metalzoa y Serpent Night Dragon en persona (Pen de Kaiba, K37): atacan ellos mismos,
## potenciados o no.

const Self := preload("res://scenes/duel/duel_champions_own_kaiba.gd")
const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Launcher Spider: sale andando, abre sus dos cajas y suelta 16 misiles que rodean la carta y caen todos a la vez.
class Spider extends Self.Own:
	const HIT := 0.92
	const ENDS := 2.2
	const BREAKS := 0.08
	const MANY := 16
	const RING := 66.0
	var _legs := []
	var _pods := []
	var _lids := []
	var _shots := []
	var _flames := []
	var _puffs := []
	var _face := Basis.IDENTITY


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.34, 0.08)))
		_summon(dress, 1.0, Color(0.10, 0.85, 1.0), {"reach": 170.0, "tone": Color(1.0, 0.55, 0.15), "power": 1.8}, Color(0.30, 0.28, 0.28))
		_body = _part(["launcher"], _build_body)
		for k in 8: _legs.append(_part(["launcher leg"], _build_leg, _body))
		for k in 2:
			_pods.append(_part(["launcher pod"], _build_pod, _body))
			_lids.append(_part(["launcher lid"], _build_lid, _pods[k]))
		for i in MANY: _shots.append([_part(["launcher missile"], _build_missile), laser(2.6, Color(1.0, 0.36, 0.06)), laser(1.0, Color(1.0, 0.78, 0.45))])
		_flames = _blaze(18)
		for k in 2: _puffs.append(smoke(46, spot(0, 0, 50), {"tone": Color(0.42, 0.42, 0.45), "ring": 14.0, "until": 0.26, "life": 0.8, "climb": 40.0, "drift": 40.0, "size": 30.0, "power": 0.34}))


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.3, 2.0], [1.4, -4.0], [2.4, 6.0]])


	func _rust() -> ShaderMaterial: return f.metal(Color(0.78, 0.24, 0.10), 0.24, 0.35, 0.62)
	func _brass() -> ShaderMaterial: return f.metal(Color(0.80, 0.60, 0.22), 0.24, 0.35, 0.85)
	func _green() -> ShaderMaterial: return f.metal(Color(0.05, 0.46, 0.30), 0.24, 0.30, 0.62)
	func _brown() -> ShaderMaterial: return f.metal(Color(0.26, 0.14, 0.10), 0.34, 0.5, 0.75)
	func _spike() -> ShaderMaterial: return f.metal(Color(0.44, 0.52, 0.66), 0.18, 0.2, 0.95)


	## Suelo en Y=0; el cuerpo flota a 34 y mira a +Z.
	func _build_body(n: Node3D) -> void:
		f.add(loft([[-26, 3, 3, 3, 36], [-22, 13, 8, 8, 36], [-8, 17, 10, 9, 36], [8, 15, 9, 8, 36], [16, 9, 6, 6, 35], [19, 3, 3, 3, 35]], 10), _green(), Transform3D.IDENTITY, n)
		put(n, f.box(26, 5, 22, 1.6), _brown(), 0, 46, -8)
		f.add(f.tube(11, 9, 6, 24), _rust(), Transform3D(Basis.IDENTITY, Vector3(0, 48, -8) * S), n)
		# Cabeza redonda con visor y tenazas.
		_blob(n, Vector3(0, 30, 27), Vector3(12.4, 11.6, 12.0), _rust())
		f.add(f.tube(4.0, 5.4, 12, 20), _brown(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 33, 14) * S), n)
		for q in 9:
			var g := (q - 4) * 0.26
			_blob(n, Vector3(sin(g) * 11.4, 27.0, 27 + cos(g) * 11.0), Vector3(1.9, 2.0, 1.4), f.slot(0), Basis(Vector3.UP, g), false)
		_hoop(n, Vector3(0, 30.6, 27), 12.2, 1.0, _brown(), Basis(Vector3.RIGHT, 0.10))
		_blob(n, Vector3(0, 38.4, 33.2), Vector3(3.6, 1.8, 3.6), _spike(), Basis(Vector3.RIGHT, 0.7))
		_blob(n, Vector3(0, 39.6, 34.0), Vector3(1.8, 1.2, 1.8), f.slot(0), Basis(Vector3.RIGHT, 0.7), false)
		for s: float in [-1.0, 1.0]:
			_taper(n, [Vector3(s * 6, 23, 35), Vector3(s * 10, 18, 42), Vector3(s * 7, 14, 46), Vector3(s * 1.6, 12, 44)], 2.6, 0.2, _spike(), 14)
			# Yugo que sube a las cajas, con sus puas.
			_taper(n, [Vector3(s * 8, 46, -6), Vector3(s * 16, 48, -6), Vector3(s * 20, 54, -8), Vector3(s * 19, 63, -10)], 5.0, 3.6, _brown(), 12)
			for q in 3: _taper(n, [Vector3(s * (12 + q * 3.4), 49 + q * 3, -2), Vector3(s * (13 + q * 3.4), 49 + q * 3, 2), Vector3(s * (14 + q * 3.4), 49 + q * 3, 5), Vector3(s * (15 + q * 3.4), 49 + q * 3, 9)], 1.8, 0.1, _spike(), 8)
			_blob(n, Vector3(s * 13, 38, 6), Vector3(6, 5, 7), _green())
			_blob(n, Vector3(s * 14, 38, -16), Vector3(6, 5, 7), _green())


	## Pata: cadera en el origen, hacia +X; la punta toca el suelo 36 por debajo.
	func _build_leg(n: Node3D) -> void:
		_blob(n, Vector3.ZERO, Vector3.ONE * 4.4, _brown())
		_taper(n, [Vector3.ZERO, Vector3(7, 7, 0), Vector3(14, 14, 0), Vector3(22, 17, 0)], 4.0, 3.2, _brown(), 12)
		_blob(n, Vector3(12, 14.4, 0), Vector3(10.4, 5.4, 6.2), _green(), Basis(Vector3.BACK, 0.62))
		_blob(n, Vector3(22, 17, 0), Vector3.ONE * 4.6, _spike())
		_taper(n, [Vector3(22, 17, 0), Vector3(29, 10, 0), Vector3(33, -8, 0), Vector3(36, -36, 0)], 4.2, 0.7, _brown(), 18)
		f.add(f.prism(poly([[-7, 11], [7, 11], [8.6, -2], [4.4, -15], [0, -20], [-4.4, -15], [-8.6, -2]]), -1.4, 1.4, 1.0), _green(), Transform3D(Basis(Vector3(0, 0, 1), Vector3(0.96, 0.28, 0), Vector3(0.28, -0.96, 0)).orthonormalized(), Vector3(36, 0, 0) * S), n)
		for q in 3: _taper(n, [Vector3(35 + q * 0.6, 8 - q * 8, 0), Vector3(38 + q * 0.6, 9 - q * 8, 0), Vector3(41 + q * 0.6, 10 - q * 8, 0), Vector3(45 + q * 0.6, 12 - q * 8, 0)], 2.0, 0.1, _spike(), 8)


	const TUBES := [Vector2(-5.4, 9.4), Vector2(5.4, 9.4), Vector2(-6.4, 1.4), Vector2(6.4, 1.4), Vector2(-6.4, -6.4), Vector2(6.4, -6.4), Vector2(0, 5.4), Vector2(0, -2.6)]


	## Caja de ocho tubos; la boca, a +Z.
	func _build_pod(n: Node3D) -> void:
		var out := poly([[-10, 16], [10, 16], [14, 8], [14, -11], [8, -16], [-8, -16], [-14, -11], [-14, 8]])
		var hole := poly([[-8.4, 13.6], [8.4, 13.6], [11.6, 7], [11.6, -9.8], [6.8, -13.6], [-6.8, -13.6], [-11.6, -9.8], [-11.6, 7]])
		var face_ := Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(1, 1, -1))
		var box_ := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
		f.add(f.prism(out, -16, 9, 1.6), _brass(), Transform3D(box_, Vector3.ZERO), n)
		f.add(f.frame(out, hole, 9, 15, 1.0), _brass(), Transform3D(box_, Vector3.ZERO), n)
		f.add(f.prism(hole, 9, 9.6, 0.1), f.metal(Color(0.10, 0.08, 0.05), 0.5, 0.4, 0.6), Transform3D(box_, Vector3.ZERO), n)
		for p: Vector2 in TUBES:
			_hoop(n, Vector3(p.x, p.y, 10.4), 3.0, 0.8, _spike(), face_)
			_blob(n, Vector3(p.x, p.y, 10.0), Vector3(2.4, 2.4, 3.8), f.metal(Color(0.84, 0.06, 0.10), 0.22, 0.1, 0.55))
		for z: float in [-10.0, 2.0]: f.add(f.frame(poly([[-10.8, 17], [10.8, 17], [15, 8.4], [15, -11.4], [8.6, -17], [-8.6, -17], [-15, -11.4], [-15, 8.4]]), poly([[-9.6, 15.4], [9.6, 15.4], [13.4, 7.7], [13.4, -10.6], [7.6, -15.4], [-7.6, -15.4], [-13.4, -10.6], [-13.4, 7.7]]), z, z + 2.4, 0.5), _brown(), Transform3D(box_, Vector3.ZERO), n)


	## Tapa, con la bisagra en el canto de arriba.
	func _build_lid(n: Node3D) -> void:
		f.add(f.prism(poly([[-10, 0], [10, 0], [14, -8], [14, -27], [8, -32], [-8, -32], [-14, -27], [-14, -8]]), 0, 2.4, 0.9), _brass(), Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), Vector3.ZERO), n)
		_plate(n, [[-5, -10], [5, -10], [5, -22], [-5, -22]], 1.0, _brown(), Vector3(0, 0, 3), Basis.IDENTITY, 0.5)


	## Misil a lo largo de +Z, con el centro en el origen.
	func _build_missile(n: Node3D) -> void:
		f.add(loft([[-9, 1.8, 1.8, 1.8], [-8, 2.5, 2.5, 2.5], [4, 2.5, 2.5, 2.5]], 16), f.metal(Color(0.82, 0.82, 0.80), 0.24, 0.3, 0.6), Transform3D.IDENTITY, n)
		f.add(loft([[4, 2.6, 2.6, 2.6], [8, 2.2, 2.2, 2.2], [11.4, 1.1, 1.1, 1.1], [13, 0.1, 0.1, 0.1]], 16), f.metal(Color(0.90, 0.06, 0.08), 0.20, 0.1, 0.6), Transform3D.IDENTITY, n)
		for q in 4: _plate(n, [[2.2, -9.4], [6.0, -11], [6.0, -7.4], [2.2, -3]], 0.7, _brass(), Vector3.ZERO, Basis(Vector3.BACK, q * PI / 2) * Basis(Vector3.RIGHT, PI / 2), 0.2)
		_blob(n, Vector3(0, 0, -9.4), Vector3(2.0, 2.0, 1.4), f.slot(1), Basis.IDENTITY, false)


	func _fired(i: int) -> float: return 0.46 + 0.022 * (i / 2)


	## Camino del misil: sale recto de la caja, entra en la ronda y al final se cierra sobre la carta.
	func _along(i: int, t: float) -> Vector3:
		var pod := i % 2
		var tube: Vector2 = TUBES[(i / 2) % 8]
		var from := _world(_pod_at(pod) + _pod_way() * Vector3(tube.x, tube.y, 14))
		var ahead_ := (_body.transform.basis.orthonormalized() * _pod_way()).z
		var u := clampf((t - _fired(i)) / 0.30, 0.0, 1.0)
		var close_ := pow(clampf((t - 0.80) / 0.12, 0.0, 1.0), 1.8)
		var g := i * TAU / MANY + 5.4 * (t - 0.46)
		var rad := RING * (1.0 - close_)
		var ring := _end + Vector3(cos(g) * rad, lerpf(40.0 + 9.0 * (i % 2), 4.0, close_), sin(g) * rad) * S
		return from.bezier_interpolate(from + ahead_ * 60 * S, ring + Vector3(sin(g) * 46, 34, -cos(g) * 46) * S, ring, u)


	func _pod_at(k: int) -> Vector3: return Vector3((k * 2 - 1) * 19.0, 72, -10)
	func _pod_way() -> Basis: return Basis(Vector3.RIGHT, -0.62)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.78)
		var out := land(t, 0.03, 0.26, 0.2) * (1.0 - smoothstep(1.46, 1.80, t)) * left
		_yaw = atan2(_way.x, _way.y) * aim * smoothstep(0.28, 0.46, t) * (1.0 - smoothstep(1.26, 1.46, t))
		var kick := 0.0
		for i in MANY / 2: kick += swell(t, _fired(i * 2), _fired(i * 2) + 0.015, _fired(i * 2) + 0.02, _fired(i * 2) + 0.12) * 0.25
		_body.transform = Transform3D((Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, 0.10 - 0.06 * kick)).scaled_local(Vector3.ONE * _size), spot(0, 14, -96.0 * (1.0 - out) + 1.0 * sin(now * 3.0)))
		_body.visible = out > 0.02
		_white.light_energy = _lit * 1.5 * out
		var walk := maxf(swell(t, 0.02, 0.06, 0.20, 0.30), swell(t, 0.26, 0.32, 0.42, 0.50))
		for k in 8:
			var s := 1.0 if k % 2 == 0 else -1.0
			var row := k / 2
			var step := sin(t * 44.0 + (row + k % 2) * PI)
			var yaw := [-0.80, -0.28, 0.28, 0.80][row] as float + 0.20 * step * walk
			var turn := Basis(Vector3.UP, yaw if s > 0 else PI - yaw) * Basis(Vector3.BACK, 0.16 * maxf(cos(t * 44.0 + (row + k % 2) * PI), 0.0) * walk)
			_legs[k].transform = Transform3D(turn, Vector3(s * 14, 36, [12.0, 2.0, -9.0, -19.0][row]) * S)
		for k in 2:
			_pods[k].transform = Transform3D(_pod_way(), (_pod_at(k) + Vector3(0, 0, -3.0 * kick)) * S)
			_lids[k].transform = Transform3D(Basis(Vector3.RIGHT, -2.5 * land(t, 0.26, 0.42, 0.3)), Vector3(0, 16, 15) * S)
			_puffs[k].position = _world(_pod_at(k))
			tune(_puffs[k], {"t": t - 0.46})
		_eyes.set_shader_parameter("power", 1.6)
		_core.set_shader_parameter("power", 2.2)
		for i in MANY:
			var shot: Array = _shots[i]
			var on := t > _fired(i) and t < HIT
			var p := _along(i, t)
			var q := _along(i, t - 0.004)
			shot[0].visible = on and left > 0.02
			if on and p.distance_to(q) > 0.0001: shot[0].transform = Transform3D(look((p - q).normalized(), Vector3.UP).scaled_local(Vector3.ONE * 1.5), p)
			var tail := _along(i, maxf(t - 0.055, _fired(i)))
			for j in 2:
				if on and p.distance_to(tail) > 0.001: stretch(shot[1 + j], tail, q)
				Forge.dial(shot[1 + j], [0.34, 0.9][j] * left if on else 0.0)
		var b := t - HIT
		_pose_blaze(_flames, _end, b, 46.0, 62.0, 13.0, 0.012, 0.60)
		_boom(b, 0.42, 0.08, 60.0, 44.0)


## Zoa: hunde las garras en la mesa; el suelo se raja hasta el rival y seis garras gigantes se cierran sobre la carta.
class Zoa extends Self.Own:
	const HIT := 0.92
	const ENDS := 2.2
	const BREAKS := 0.05
	var _metal := false
	var _crack: MeshInstance3D
	var _mine := []
	var _claws := []
	var _dirt := []
	var _rocks: MultiMeshInstance3D
	var _burn := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.30, 0.06)))
		_metal = dress.get("metal", false)
		_summon(dress, 0.94, Color(1.0, 0.80, 0.20) if not _metal else Color(1.0, 0.22, 0.10), {"reach": 150.0}, Color(0.26, 0.20, 0.18))
		var who := "metalzoa" if _metal else "zoa"
		aim *= 0.42                                    # de tres cuartos
		_body = _part([who], _build_body)
		_give_arms(who, _build_arm, _build_cuff, _build_claw)
		_crack = _floor(Vector2(170, 190), Base.CRACKS, {"tone": tone})
		for k in 2:
			var item := _floor(Vector2(74, 74), Base.CRACKS, {"tone": tone})
			_mine.append(item)
		for k in 6: _claws.append(_part([who, "giant"], _build_giant))
		for k in 7: _burn.append([laser(3.0, tone), laser(1.2, tone.lerp(Color.WHITE, 0.6))])
		for k in 3: _dirt.append(smoke(40, _path(0.3 + 0.25 * k, 3), {"tone": Color(0.30, 0.25, 0.22), "ring": 12.0, "until": 0.14, "life": 0.7, "climb": 34.0, "drift": 30.0, "size": 26.0, "power": 0.45}))
		_rocks = _chunks(f.box(6.0, 5.0, 5.0, 1.2), 80, {"size": 1.0, "spin": 9.0, "deep": Color(0.10, 0.11, 0.14), "bright": Color(0.55, 0.57, 0.62)})


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.1, 7.0], [0.2, -8.0], [1.5, 1.0]])


	func _flesh() -> ShaderMaterial: return f.metal(Color(0.03, 0.40, 0.66), 0.30, 0.15, 0.40) if not _metal else f.metal(Color(0.30, 0.52, 0.56), 0.18, 0.35, 0.82)
	func _under() -> ShaderMaterial: return f.metal(Color(0.72, 0.08, 0.05), 0.34, 0.15, 0.25) if not _metal else f.metal(Color(0.42, 0.22, 0.80), 0.22, 0.25, 0.70)
	func _nail_() -> ShaderMaterial: return f.metal(Color(1.0, 0.46, 0.08), 0.24, 0.15, 0.55) if not _metal else f.metal(Color(0.95, 0.60, 0.28), 0.18, 0.25, 0.88)
	func _blade() -> ShaderMaterial: return f.metal(Color(0.04, 0.32, 0.60), 0.24, 0.15, 0.55) if not _metal else f.metal(Color(0.36, 0.22, 0.86), 0.16, 0.20, 0.90)
	func _spine() -> ShaderMaterial: return f.metal(Color(0.34, 0.20, 0.66), 0.28, 0.15, 0.50) if not _metal else f.metal(Color(0.62, 0.52, 0.95), 0.18, 0.15, 0.85)


	func _build_body(n: Node3D) -> void:
		for s: float in [-1.0, 1.0]:
			var leg := Transform3D(Basis(Vector3.BACK, s * 0.26), Vector3(s * 9.0, 0, 0) * S)
			_turn(n, [[0, 5.4, 5, 7.4], [5, 5.0, 5, 5.6], [13, 5.0, 6, 4.8], [24, 6.4, 6.6, 6.4], [29, 5.8, 5.6, 6.6], [40, 9.8, 8.6, 9.4], [52, 9.4, 8, 8.4]], _flesh(), leg)
			for q in 3: _taper(n, [Vector3(s * (9 + (q - 1) * 3.4), 3, 5), Vector3(s * (9.6 + (q - 1) * 4.6), 4, 11), Vector3(s * (10 + (q - 1) * 5.4), 3, 15), Vector3(s * (10.4 + (q - 1) * 6.2), 0, 18)], 2.4, 0.1, _nail_(), 10)
			_taper(n, [Vector3(s * 16, 29, 5), Vector3(s * 18, 31, 9), Vector3(s * 19, 33, 12), Vector3(s * 20, 37, 15)], 3.4, 0.1, _spine(), 12)
			# Pecho, hombros, puas y costillas a la vista.
			_plate(n, _both([[0.6, 7], [9, 9.4], [18, 5.6], [17, -4.6], [9, -9], [0.6, -5.4]], s), 3.4, _flesh(), Vector3(0, 74, 11.4), Basis(Vector3.UP, s * 0.26) * Basis(Vector3.RIGHT, -0.14), 1.9)
			for q in 4: _taper(n, [Vector3(s * 1.2, 63.4 - q * 4.4, 11.4 - q * 0.4), Vector3(s * 7, 64.6 - q * 4.4, 11.0 - q * 0.4), Vector3(s * 11, 63.4 - q * 4.4, 8), Vector3(s * 12.6, 61 - q * 4.4, 4)], 1.9, 0.9, _under(), 12)
			_blob(n, Vector3(s * 23, 81, 0), Vector3(10.4, 9.6, 9.6), _flesh())
			for q in 3: _taper(n, [Vector3(s * (18 + q * 5), 89 - q * 1.6, -2), Vector3(s * (19 + q * 6), 94 - q * 1.6, -3), Vector3(s * (21 + q * 7), 98 - q * 2, -4), Vector3(s * (24 + q * 8.4), 104 - q * 3.4, -5)], 3.4, 0.1, _nail_(), 12)
			# Cuernos-hoja largos, como en la carta.
			var way := Basis(Vector3.UP, s * 0.30) * Basis(Vector3.RIGHT, -PI / 2 - 0.12)
			f.add(_crescent(Vector2(s * 3, 0), Vector2(s * 44, 20), Vector2(s * 26, 62), Vector2(s * 1, 9), Vector2(s * 24, 28), Vector2(s * 26, 62), 2.2), _blade(), Transform3D(way, Vector3(0, 100, 0) * S), n)
			f.add(_crescent(Vector2(s * 4, 0), Vector2(s * 40, 0), Vector2(s * 46, 34), Vector2(s * 4, 8), Vector2(s * 28, 10), Vector2(s * 46, 34), 1.8), _spine() if _metal else _flesh(), Transform3D(way, Vector3(0, 95, 1) * S), n)
			f.add(_crescent(Vector2(s * 4, 0), Vector2(s * 20, -4), Vector2(s * 15, -26), Vector2(s * 3, -5), Vector2(s * 11, -9), Vector2(s * 15, -26), 1.5), _blade(), Transform3D(way, Vector3(0, 90, 8) * S), n)
			_taper(n, [Vector3(s * 6.6, 95, 4), Vector3(s * 11, 95, 8), Vector3(s * 14, 98, 10), Vector3(s * 15, 104, 11)], 2.5, 0.1, _nail_(), 14)
			_plate(n, _both([[1.7, -0.6], [6.4, 2.0], [6.0, -0.4], [3.2, -1.6]], s), 1.0, f.slot(0), Vector3(0, 96.4, 9.0), Basis(Vector3.UP, s * 0.40), 0.1, false)
			_plate(n, _both([[0.8, 0.6], [7.6, 4.2], [7.8, 2.0], [1.4, -0.6]], s), 1.8, _flesh(), Vector3(0, 97.6, 9.0), Basis(Vector3.UP, s * 0.40), 0.5)
			for q in 4: _taper(n, [Vector3(s * (1.2 + q * 1.6), 90.2, 13.4 - q * 1.5), Vector3(s * (1.2 + q * 1.6), 89, 14.0 - q * 1.5), Vector3(s * (1.2 + q * 1.6), 88, 13.8 - q * 1.5), Vector3(s * (1.1 + q * 1.5), 86.6, 13.0 - q * 1.5)], 0.8, 0.05, f.metal(Color(0.94, 0.90, 0.78), 0.3, 0.1, 0.3), 6)
		_turn(n, [[44, 9.6, 8, 8], [51, 10.4, 7.4, 8], [58, 10.8, 7.6, 8.6], [66, 15.6, 9, 10], [75, 21, 10.6, 11.6], [83, 17, 10, 9.4], [88, 9, 8, 7]], _flesh())
		_turn(n, [[84, 6, 7, 7], [88, 5.6, 7, 9.6], [92, 7.2, 8, 11.6], [97, 7.8, 8.4, 9.4], [103, 5.8, 7, 5.6], [107, 0.4, 1, 0.5]], _flesh())
		_taper(n, [Vector3(0, 86.4, 9), Vector3(0, 83, 12), Vector3(0, 79, 13), Vector3(0, 73, 16)], 3.4, 0.1, _blade(), 12)
		_taper(n, [Vector3(0, 103, 4), Vector3(0, 110, 4), Vector3(0, 116, 1), Vector3(0, 124, -6)], 3.0, 0.1, _spine(), 14)


	func _build_arm(n: Node3D) -> void:
		_turn(n, [[-13, 7.0, 7.0, 7.0], [-3, 8.4, 8.0, 8.0], [12, 5.8, 5.8, 5.8]], _flesh())
		_blob(n, Vector3(0, 12, 0), Vector3.ONE * 6.0, _under())


	func _build_cuff(n: Node3D) -> void:
		_turn(n, [[-13, 5.6, 5.6, 5.6], [-5, 8.0, 7.6, 7.6], [6, 6.0, 5.8, 5.8], [13, 4.6, 4.6, 4.6]], _flesh())
		_trimmed(n, [[0, -10], [5, -14], [13, -24], [11, -8], [6, 6], [0, 10]], 1.8, _blade(), _spine() if _metal else _nail_(), Vector3(5.6, 0, 0), Basis.IDENTITY, 0.6)


	func _build_claw(n: Node3D) -> void:
		_turn(n, [[-3, 4.4, 3.4, 3.4], [3, 6.4, 3.8, 3.8], [9, 6.6, 3.0, 3.2], [11.4, 4.0, 1.6, 1.6]], _flesh())
		for q in 4:
			var thumb := q == 3
			var g: float = 1.05 if thumb else (q - 1) * 0.34
			var out := Vector3(sin(g), cos(g), 0.10)
			var root := Vector3(4.6, 2.0, 0.6) if thumb else Vector3((q - 1) * 4.2, 9.0, 0)
			var mid := root + out * (8.0 if thumb else 10.0)
			_taper(n, [root, root.lerp(mid, 0.4), root.lerp(mid, 0.8), mid], 2.6, 2.1, _flesh(), 8)
			_taper(n, [mid - out, mid + out * 7 + Vector3(0, 0, 1), mid + out * 14 + Vector3(0, 0, 5), mid + out * 18 + Vector3(0, 0, 13)], 2.5, 0.1, _nail_(), 16)


	## Garra gigante: sale de Y=0 hacia arriba y se curva hacia +Z.
	func _build_giant(n: Node3D) -> void:
		_taper(n, [Vector3(0, -26, 0), Vector3(0, -6, -7), Vector3(0, 14, -10), Vector3(0, 32, -5)], 10.4, 7.6, _flesh(), 18, 0.8, 1.1)
		for y: float in [2.0, 12.0, 22.0]: _hoop(n, Vector3(0, y, -8.4), 9.0 - y * 0.05, 1.5, _blade(), Basis(Vector3.RIGHT, 0.12))
		_blob(n, Vector3(0, 32, -5), Vector3(8.8, 8.8, 8.8), _flesh())
		_taper(n, [Vector3(0, 32, -5), Vector3(0, 52, -3), Vector3(0, 66, 12), Vector3(0, 62, 38)], 7.4, 0.2, _nail_(), 26, 0.85, 1.15)
		_taper(n, [Vector3(0, 34, -11), Vector3(0, 40, -16), Vector3(0, 46, -18), Vector3(0, 56, -20)], 3.4, 0.1, _spine(), 12)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.80)
		var up := smoothstep(0.34, 0.52, t)
		var sink := pow(clampf((t - 0.52) / 0.09, 0.0, 1.0), 2.0) * (1.0 - smoothstep(1.24, 1.46, t))
		_stand(t, Vector3(0, 34, 5 + 3 * up - 8 * sink), 124.0, Basis(Vector3.RIGHT, -0.10 * up + 0.52 * sink), 0.68, 1.82)
		var tremble := 0.8 * sin(now * 70.0) * swell(t, 0.60, 0.64, 0.86, 0.96)
		for k: String in ["L", "R"]:
			var s := 1.0 if k == "R" else -1.0
			var hand := Vector3(s * 34, 46, 12).lerp(Vector3(s * 38, 112, 8), up).lerp(Vector3(s * 24 + tremble, 20, 44), sink)
			var way := Vector3(s * 0.25, -1.0, 0.35).slerp(Vector3(s * 0.35, 1.0, 0.2).normalized(), up).slerp(Vector3(0, -1, 0.45).normalized(), sink)
			_reach(k, Vector3(s * 25, 80, 0), hand, Vector3(s * 1.0, 0.1, -0.5), 27, 27, way, Vector3(0, 0.3, 1) if sink < 0.5 else Vector3(0, -0.4, -1))
			var spot_ := _world(hand + Vector3(0, -14, 8))
			var place := Vector3(spot_.x, 1.9 * S, spot_.z)
			_mine[0 if s < 0 else 1].position = place
		for k in 2: tune(_mine[k], {"age": maxf(t - 0.60, 0.0), "open": clampf((t - 0.60) / 0.06, 0.0, 1.0) * (1.0 - smoothstep(1.24, 1.50, t)) * _alive()})
		_eyes.set_shader_parameter("power", 1.4 + 1.2 * sink)
		# Grieta que corre hasta el rival.
		var run := smoothstep(0.60, 0.76, t)
		for i in 7:
			var a := i / 7.0
			var b_ := (i + 1) / 7.0
			var p := _path(lerpf(0.10, 0.92, a), 2.2, 9.0 * sin(a * 23.0) * sin(a * PI))
			var q := _path(lerpf(0.10, 0.92, b_), 2.2, 9.0 * sin(b_ * 23.0) * sin(b_ * PI))
			var u := clampf(run * 7.0 - i, 0.0, 1.0)
			for j in 2:
				stretch(_burn[i][j], p, p.lerp(q, maxf(u, 0.02)))
				Forge.dial(_burn[i][j], [0.7, 1.5][j] * (1.0 if u > 0.0 else 0.0) * (1.0 - smoothstep(1.0, 1.30, t)) * left if _end.y <= 0.0 else 0.0)
		for k in 3: tune(_dirt[k], {"t": t - 0.63 - 0.045 * k})
		# Las garras: brotan abiertas, se cierran y se hunden.
		var close_ := pow(clampf((t - 0.84) / 0.08, 0.0, 1.0), 2.0)
		for k in 6:
			var g := (k + 0.5) * TAU / 6.0
			var rise := land(t, 0.70 + 0.012 * k, 0.84 + 0.008 * k, 0.25) * (1.0 - smoothstep(1.22, 1.50, t)) * left
			# Salen siempre de la mesa, aunque el golpe sea en alto (el escudo o la pantalla).
			var root := Vector3(_end.x, 0, _end.z) + Vector3(cos(g) * 46, -86.0 * (1.0 - rise), sin(g) * 54) * S
			var inward := Vector3(-cos(g) * 46, 0, -sin(g) * 54).normalized()
			_claws[k].visible = rise > 0.02
			_claws[k].transform = Transform3D((Basis(Vector3.UP, atan2(inward.x, inward.z)) * Basis(Vector3.RIGHT, lerpf(-0.34, 0.34, close_))).scaled_local(Vector3.ONE * 0.92), root)
		var b := t - HIT
		tune(_crack, {"age": maxf(t - 0.70, 0.0), "open": clampf((t - 0.70) / 0.10, 0.0, 1.0) * (1.0 - smoothstep(1.24, 1.52, t)) * _alive() if _end.y <= 0.0 else 0.0})
		tune(_rocks, {"t": t - 0.72})
		_boom(b, 0.24, 0.05, 40.0, 46.0)


## Metalzoa: el mismo ataque, con el cuerpo de metal.
class Metal extends Zoa:
	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.merged({"metal": true, "tone": Color(0.52, 0.28, 1.0)}))


## Serpent Night Dragon: vuela en eses hasta la carta, se enrosca a su alrededor y la aprieta hasta partirla.
class Coil extends Self.Own:
	const HIT := 0.98
	const ENDS := 2.3
	const BREAKS := 0.04
	const KNOTS := 40
	const LONG := 330.0
	const HIDE := "shader_type spatial;\nrender_mode cull_disabled, specular_schlick_ggx;" + Forge.NOISE + """
uniform vec3 knots[40];
uniform float thick = 11.0;
varying float v;
varying vec3 pos;
vec3 at(float u) {
	float x = clamp(u, 0.0, 1.0) * 39.0;
	int i = int(min(floor(x), 38.0));
	float f = x - float(i);
	vec3 a = knots[max(i - 1, 0)], b = knots[i], c = knots[i + 1], d = knots[min(i + 2, 39)];
	return 0.5 * (2.0 * b + (c - a) * f + (2.0 * a - 5.0 * b + 4.0 * c - d) * f * f + (3.0 * b - a - 3.0 * c + d) * f * f * f);
}
void vertex() {
	v = UV.y;
	vec3 p = at(v);
	vec3 along = normalize(at(v + 0.012) - at(v - 0.012));
	vec3 x = normalize(cross(vec3(0.02, 1.0, 0.03), along));
	vec3 y = cross(along, x);
	float g = UV.x * 6.2832;
	float fat = thick * smoothstep(1.02, 0.55, v) * mix(0.62, 1.0, smoothstep(0.0, 0.16, v));
	fat *= 1.0 + 0.035 * sin(v * 260.0);
	NORMAL = normalize(x * cos(g) + y * sin(g));
	TANGENT = along;
	VERTEX = p + NORMAL * fat * 0.01;
	pos = vec3(cos(g), sin(g), v);
}
void fragment() {
	if (dot(NORMAL, VIEW) < 0.0) NORMAL = -NORMAL;
	vec2 q = vec2(UV.x * 16.0, v * 120.0);
	q.x += 0.5 * mod(floor(q.y), 2.0);
	vec2 c = fract(q) - 0.5;
	float scale = smoothstep(0.62, 0.30, length(c * vec2(1.0, 0.9)));
	float belly = smoothstep(-0.30, -0.46, pos.y);
	float ridge = smoothstep(0.93, 0.985, pos.y);
	vec3 blue = mix(vec3(0.015, 0.03, 0.16), vec3(0.13, 0.27, 0.84), 0.15 + 0.85 * scale);
	vec3 gold = mix(vec3(0.35, 0.10, 0.02), vec3(0.95, 0.48, 0.14), smoothstep(0.1, 0.4, abs(fract(v * 90.0) - 0.5) + 0.12));
	ALBEDO = mix(mix(blue, gold, belly), vec3(0.34, 0.62, 0.86), ridge * 0.42);
	ROUGHNESS = 0.28;
	METALLIC = 0.30;
	EMISSION = ALBEDO * 0.22 + vec3(0.10, 0.20, 0.75) * pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.5) * 0.35;
}
"""
	var _skin_mesh: MeshInstance3D
	var _curve := Curve3D.new()
	var _whole := 0.0
	var _starts := 0.0                    # donde empieza la rosca
	var _head: Node3D
	var _fins := []
	var _feet := []
	var _tail_: Node3D
	var _jaw: Node3D
	var _dust: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.36, 0.34, 1.0)))
		_summon(dress, 1.0, Color(1.0, 0.16, 0.42), {"reach": 140.0}, Color(0.16, 0.14, 0.30))
		_body = f.hub()
		_skin_mesh = _skin(28, 260, HIDE, {})
		_head = _part(["night head"], _build_head)
		_jaw = _part(["night jaw"], _build_jaw, _head)
		_tail_ = _part(["night tail"], _build_tail)
		for k in 2: _fins.append(_part(["night wing", k], _build_wing.bind(1.0 if k == 0 else -1.0)))
		for k in 4: _feet.append(_part(["night foot", k % 2], _build_foot.bind(1.0 if k % 2 == 0 else -1.0)))
		_dust = cubes(GATHER, 90, shades(tone), {"on": 0.0}, _end + Vector3(0, 20, 0) * S)
		# Camino: sube de su carta, eses por el aire y dos vueltas a la del rival.
		var way := _way3()
		var side := Vector3(-way.z, 0, way.x)
		var one := spot(0, 10, 0)
		_curve.bake_interval = 0.02
		var points := [one + Vector3(0, -340, 0) * S, one + Vector3(0, -170, 0) * S, one + Vector3(0, -40, 0) * S, one + Vector3(0, 40, 4) * S, one + (Vector3(0, 84, 0) + way * 22 + side * 26) * S, one + (Vector3(0, 74, 0) + way * 62 + side * 6) * S]
		for i in 30:
			var u := i / 29.0
			var g := atan2(-way.z, -way.x) - 0.9 + u * TAU * 2.05
			points.append(_end + Vector3(cos(g) * lerpf(58, 43, u), lerpf(52, 14, minf(u * 2.6, 1.0)) + 34.0 * smoothstep(0.40, 1.0, u), sin(g) * lerpf(64, 52, u)) * S)
		for i in points.size():
			var pull: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]) / 6.0
			_curve.add_point(points[i], -pull, pull)
		_whole = _curve.get_baked_length()
		_starts = _curve.get_closest_offset(points[6])


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.05, 1.0], [1.4, 9.0], [1.7, -8.0]])


	func _blue() -> ShaderMaterial: return f.metal(Color(0.10, 0.18, 0.66), 0.26, 0.15, 0.50)
	func _pale() -> ShaderMaterial: return f.metal(Color(0.42, 0.80, 0.86), 0.24, 0.10, 0.45)
	func _gold() -> ShaderMaterial: return f.metal(Color(0.90, 0.70, 0.26), 0.22, 0.20, 0.85)
	func _belly() -> ShaderMaterial: return f.metal(Color(0.94, 0.46, 0.14), 0.34, 0.1, 0.35)


	## Cabeza a lo largo de +Z, lomo a +Y; el cuello, en el origen.
	func _build_head(n: Node3D) -> void:
		f.add(loft([[-8, 6.6, 6.4, 6.4, 0], [0, 8.4, 7.4, 6.0, 0.6], [9, 9.4, 7.6, 4.6, 1.4], [16, 7.6, 6.0, 3.2, 1.2], [25, 5.0, 3.9, 2.4, 0.2], [34, 3.4, 2.6, 2.2, -1.0], [38, 1.8, 1.2, 1.8, -1.6], [39.4, 0.2, 0.2, 0.2, -2]], 26), _blue(), Transform3D.IDENTITY, n)
		for s: float in [-1.0, 1.0]:
			_blob(n, Vector3(s * 7.2, 5.2, 13.4), Vector3(2.0, 1.7, 3.6), f.slot(0), Basis(Vector3.UP, s * 0.34), false)
			_taper(n, [Vector3(s * 4.4, 7.6, 20), Vector3(s * 7.6, 9.8, 15), Vector3(s * 9.4, 9.6, 9), Vector3(s * 11.6, 10, 0)], 1.7, 0.4, _blue(), 12)
			# Cornamenta que se abre en ramas.
			_taper(n, [Vector3(s * 5, 7, 2), Vector3(s * 11, 18, -8), Vector3(s * 14, 26, -24), Vector3(s * 25, 38, -38)], 2.9, 0.2, _blue(), 24)
			_taper(n, [Vector3(s * 10, 17, -8), Vector3(s * 18, 22, -8), Vector3(s * 24, 28, -10), Vector3(s * 28, 38, -14)], 2.0, 0.1, _pale(), 16)
			_taper(n, [Vector3(s * 13, 24, -20), Vector3(s * 12, 34, -20), Vector3(s * 11, 42, -24), Vector3(s * 14, 52, -32)], 1.8, 0.1, _pale(), 16)
			_taper(n, [Vector3(s * 7.4, 1, 3), Vector3(s * 14, 2, -4), Vector3(s * 18, 3, -12), Vector3(s * 24, 6, -24)], 2.5, 0.1, _pale(), 16, 0.9, 0.4)
			_blob(n, Vector3(s * 2.0, 1.4, 36.4), Vector3(0.7, 0.6, 1.1), f.metal(Color(0.01, 0.01, 0.03), 0.6, 0.0, 0.1))
			for q in 6: _taper(n, [Vector3(s * (5.2 - q * 0.52), -2.0, 17 + q * 3.5), Vector3(s * (5.2 - q * 0.52), -3.2, 17.2 + q * 3.5), Vector3(s * (5.1 - q * 0.52), -4.2, 17.2 + q * 3.5), Vector3(s * (4.9 - q * 0.5), -6.0 - (1.4 if q == 5 else 0.0), 16.8 + q * 3.5)], 0.95, 0.05, f.metal(Color(0.95, 0.94, 0.86), 0.3, 0.1, 0.3), 6)


	func _build_jaw(n: Node3D) -> void:
		f.add(loft([[-4, 5.6, 1.4, 3.4, 0], [6, 5.4, 1.2, 2.8, 0], [18, 3.6, 0.9, 2.0, 0], [28, 2.4, 0.8, 1.6, 0.2], [31, 0.3, 0.2, 0.3, 0.6]], 20), _blue(), Transform3D.IDENTITY, n)
		for s: float in [-1.0, 1.0]:
			for q in 5: _taper(n, [Vector3(s * (4.0 - q * 0.42), 0.4, 11 + q * 3.8), Vector3(s * (4.0 - q * 0.42), 1.6, 11 + q * 3.8), Vector3(s * (3.9 - q * 0.42), 2.6, 11 + q * 3.8), Vector3(s * (3.8 - q * 0.42), 4.2, 10.6 + q * 3.8)], 0.8, 0.05, f.metal(Color(0.95, 0.94, 0.86), 0.3, 0.1, 0.3), 6)
		_taper(n, [Vector3(0, -2, 14), Vector3(0, -6, 12), Vector3(0, -10, 8), Vector3(0, -16, 2)], 1.9, 0.1, _pale(), 12)


	## Alita: tres varillas y la membrana; hacia +X * s.
	func _build_wing(n: Node3D, s: float) -> void:
		var tips := [Vector3(s * 60, 30, -6), Vector3(s * 62, 8, -20), Vector3(s * 46, -4, -34), Vector3(s * 24, -4, -38)]
		for p: Vector3 in tips: _taper(n, [Vector3.ZERO, p * 0.33 + Vector3(0, 9, 0), p * 0.7 + Vector3(0, 9, 0), p], 2.8, 0.1, _blue(), 18)
		var tool := Forge._start()
		var skin := f.metal(Color(0.10, 0.12, 0.50), 0.34, 0.1, 0.35)
		for i in 3:
			for j in 10:
				for h in 6:
					var quad := []
					for q: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
						var u := (h + q.x) / 6.0
						var v := (j + q.y) / 10.0
						var a: Vector3 = curve(Vector3.ZERO, tips[i] * 0.33 + Vector3(0, 9, 0), tips[i] * 0.7 + Vector3(0, 9, 0), tips[i], v)
						var b: Vector3 = curve(Vector3.ZERO, tips[i + 1] * 0.33 + Vector3(0, 9, 0), tips[i + 1] * 0.7 + Vector3(0, 9, 0), tips[i + 1], v)
						quad.append(a.lerp(b, u) * (1.0 - 0.20 * v * sin(u * PI)) * S)
					Forge.face(tool, quad, Forge._toward(quad, Vector3.UP))
					Forge.face(tool, quad, Forge._toward(quad, Vector3.DOWN))
		f.add(tool.commit(), skin, Transform3D.IDENTITY, n)


	func _build_foot(n: Node3D, s: float) -> void:
		_taper(n, [Vector3(0, 0, 0), Vector3(s * 8, 2, 2), Vector3(s * 14, -2, 5), Vector3(s * 16, -10, 6)], 4.8, 2.8, _blue(), 14)
		for q in 4:
			var g := (q - 1.5) * 0.42
			var out := Vector3(sin(g) * 0.9 + s * 0.2, 0, cos(g))
			_taper(n, [Vector3(s * 16, -10, 6), Vector3(s * 16, -10, 6) + out * 6, Vector3(s * 16, -13, 6) + out * 10, Vector3(s * 16, -20, 6) + out * 10.6], 2.1, 0.1, _gold(), 12)


	func _build_tail(n: Node3D) -> void:
		for q in 5:
			var g := (q - 2) * 0.55
			_taper(n, [Vector3(0, 0, 2), Vector3(sin(g) * 6, 3, -8), Vector3(sin(g) * 13, 4, -16), Vector3(sin(g) * 20, 2 + 4 * absf(g), -30 * cos(g * 0.6))], 2.4, 0.1, _blue() if q % 2 == 0 else _pale(), 14)


	func _spot(far: float) -> Vector3: return _curve.sample_baked(clampf(far, 0.0, _whole), true)


	func _frame(far: float) -> Basis:
		var z := (_spot(far + 0.03) - _spot(far - 0.03)).normalized()
		if z.length() < 0.5: z = Vector3.UP
		return look(z, Vector3.UP if absf(z.y) < 0.95 else Vector3(0, 0, -1))


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.86)
		var out := smoothstep(1.44, 1.86, t)
		var tight := pow(clampf((t - 0.86) / 0.12, 0.0, 1.0), 2.0) * (1.0 - out)
		# Asoma, mira, y corre por el camino; al irse sigue de largo y se deshace hacia arriba.
		var peek := _curve.get_closest_offset(spot(0, 10, 92))
		var front := lerpf(peek - 1.7, peek, land(t, 0.03, 0.28, 0.15))
		front = lerpf(front, _whole, smoothstep(0.38, 0.90, t))
		var size := (1.0 - smoothstep(0.55, 1.0, out)) * left
		var knots := PackedVector3Array()
		var middle := _end + Vector3(0, 24, 0) * S
		var squeeze := func(p: Vector3, far: float) -> Vector3:
			var on := smoothstep(_starts - 0.1, _starts + 0.5, far) * tight
			var flat := Vector3(p.x - middle.x, 0, p.z - middle.z)
			return p - flat * 0.24 * on + Vector3(0, 3.0 * sin(far * 9.0 - now * 6.0), 0) * S * (1.0 - tight) * smoothstep(peek, peek + 0.6, far) + Vector3(0, 130.0 * out * out, 0) * S
		for i in KNOTS:
			var far := front - i / float(KNOTS - 1) * LONG * S * 1.25
			var p := _spot(far)
			if far < 0.0: p += Vector3(0, far, 0)
			knots.append(squeeze.call(p, far))
		tune(_skin_mesh, {"knots": knots, "thick": 11.0 * size * (1.0 + 0.10 * tight)})
		_skin_mesh.visible = size > 0.02 and left > 0.02
		var ends := [knots[0], knots[KNOTS - 1]]
		var face_ := _frame(front - 0.04)
		# Al principio mira a quien juega; enroscado, mira a su presa y ruge.
		var stare := smoothstep(0.10, 0.28, t) * (1.0 - smoothstep(0.40, 0.52, t))
		var prey := smoothstep(0.86, 0.96, t) * (1.0 - out)
		var q := Quaternion(face_).slerp(Quaternion(look(Vector3(0, 0.10, 1.0).normalized(), Vector3(0, 1, -0.2))), stare)
		q = q.slerp(Quaternion(look((_end + Vector3(0, 6, 34) * S - ends[0]).normalized(), Vector3.UP)), prey * 0.8)
		_head.visible = _skin_mesh.visible
		_head.transform = Transform3D(Basis(q).scaled_local(Vector3.ONE * maxf(1.10 * size, 0.01)), ends[0])
		var bite := maxf(swell(t, 0.20, 0.28, 0.32, 0.42), swell(t, 0.88, 0.98, 1.20, 1.40))
		_jaw.transform = Transform3D(Basis(Vector3.RIGHT, 0.10 + 0.50 * bite), Vector3(0, -3.4, 4) * S)
		_tail_.transform = Transform3D(look((knots[KNOTS - 2] - knots[KNOTS - 1]).normalized(), Vector3.UP).scaled_local(Vector3.ONE * maxf(size, 0.01)), ends[1])
		_tail_.visible = _skin_mesh.visible
		for k in 2:
			var far := front - 0.80
			var s := 1.0 if k == 0 else -1.0
			var fr := _frame(far)
			_fins[k].visible = _skin_mesh.visible
			_fins[k].transform = Transform3D((fr * Basis(Vector3.BACK, s * (0.35 + 0.35 * sin(now * 9.0) * (1.0 - tight)))).scaled_local(Vector3.ONE * maxf(size, 0.01)), squeeze.call(_spot(far), far) + fr.y * 6 * S)
		for k in 4:
			var far := front - (0.62 if k < 2 else 2.0)
			var s := 1.0 if k % 2 == 0 else -1.0
			var fr := _frame(far)
			_feet[k].visible = _skin_mesh.visible
			_feet[k].transform = Transform3D(fr.scaled_local(Vector3.ONE * maxf(size, 0.01)), squeeze.call(_spot(far), far) + (fr.x * s * 7 - fr.y * 3) * S)
		_white.light_energy = _lit * 0.8 * swell(t, 0.05, 0.2, 1.4, 1.8) * left
		_eyes.set_shader_parameter("power", 1.6 + 1.2 * prey)
		tune(_dust, {"t": now, "on": 0.9 * swell(t, 0.70, 0.80, 0.94, 1.00) * left})
		_boom(t - HIT, 0.26, 0.04, 44.0, 40.0)
