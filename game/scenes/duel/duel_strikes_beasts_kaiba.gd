extends RefCounted
## Armas de bestias, dinosaurios y reptiles de Kaiba: zarpas (Pen K30), carnero (K32) y coletazo (K33).

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Zarpas: dos brazos de bestia, con hombro y codo, se agazapan a los lados de la carta y arañan al
## rival en espejo: cada uno clava por su lado, lejos, y tira hacia dentro. Entre los dos dejan una X.
class Paw extends Base.Blow:
	const HIT := 0.70
	const ENDS := 1.9
	const BREAKS := 0.30               # con la segunda zarpa
	const SIZE := 1.16
	const SECOND := 0.26               # lo que tarda la otra
	const UPPER := 64.0
	const FORE := 66.0
	const TIP := Vector3(0, -23, 45)   # punta de las uñas, desde la muñeca
	var _chest: Node3D
	var _arms := []                    # {hand, fore, upper, side}
	var _claws := []                   # estelas de las uñas, por zarpa
	var _grooves := []
	var _leds: ShaderMaterial
	var _spark := []
	var _dust: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.52, 0.10)))
		_leds = f.lamp_paint(tone, 1.4)
		_chest = f.model(["k30 haunch"], _build_chest, Transform3D.IDENTITY, null, [_leds])
		for s: float in [1.0, -1.0]:
			_arms.append({"side": s, "hand": f.model(["k30 paw", s], _build_paw.bind(-s), Transform3D.IDENTITY, null, [_leds]),
				"fore": f.model(["k30 fore", s], _build_fore.bind(-s), Transform3D.IDENTITY, null, [_leds]),
				"upper": f.model(["k30 upper", s], _build_upper.bind(-s), Transform3D.IDENTITY, null, [_leds])})
			var marks := []
			var cuts := []
			for k in 4:
				var pts := []
				var floor_ := []
				for i in 22:
					var p := _rake(s, i / 21.0) * ((TIP + Vector3((k - 1.5) * 13.0, 0, -absf(k - 1.5) * 2.5)) * S)
					pts.append(p + Vector3(0, 4, 0) * S)
					floor_.append(Vector3(p.x, maxf(_end.y, 0.0) + 1.6 * S, p.z))
				marks.append(trail(pts, 1.5, tone.lerp(Color.WHITE, 0.45), 0.7))
				cuts.append(trail(floor_, 1.7, tone, 1.6))
			_claws.append(marks)
			_grooves.append(cuts)
			var back := _toward(-s * 0.7, -0.7)
			_spark.append(sparks(130, _end + Vector3(0, 4, 0) * S, {"until": 0.14, "life": 0.5, "reach": 100.0, "spread": 0.8, "way": Vector3(back.x, 0.7, back.z), "tone": tone, "power": 1.3}))
		_dust = smoke(40, _end + Vector3(0, 3, 0) * S, {"tone": Color(0.50, 0.42, 0.34), "ring": 28.0, "until": 0.4, "life": 0.7, "climb": 22.0, "drift": 40.0, "size": 34.0, "power": 0.22})


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.62, -13.0], [0.62, 1.0], [0.62, 14.0]])


	## Direccion en la mesa: `side` a la derecha del golpe, `ahead` hacia el rival.
	func _toward(side: float, ahead: float) -> Vector3:
		var p := _way * ahead - _way.orthogonal() * side
		return Vector3(p.x, 0, p.y)


	func _at(side: float, ahead: float, high: float) -> Vector3:
		return spot() + _toward(side, ahead) * S + Vector3(0, high, 0) * S


	## Zarpa: `yaw` hacia dentro, `pitch` uñas abajo, `roll` el canto de fuera arriba.
	func _held_at(s: float, yaw: float, pitch: float, roll: float, place: Vector3) -> Transform3D:
		var b := _ahead() * Basis(Vector3.UP, s * yaw) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, s * roll)
		return Transform3D(b.scaled_local(Vector3.ONE * SIZE), place)


	## Arañazo, `u` 0-1: clava por fuera y lejos, y tira hacia dentro y hacia si.
	func _rake(s: float, u: float) -> Transform3D:
		var out := _held_at(s, lerpf(0.10, 0.62, u), lerpf(0.02, 0.42, u), lerpf(0.30, -0.10, u), Vector3.ZERO)
		var tip := _at(s * lerpf(27, -25, u), _far + lerpf(33, -34, u), _end.y / S + 1.0 + 10.0 * smoothstep(0.85, 1.0, u))
		out.origin = tip - out.basis * (TIP * S)
		return out


	## Postura de una zarpa a su hora `t`, ya descontado lo que tarda.
	func _stance(s: float, t: float) -> Transform3D:
		var rest := _held_at(s, -0.16, 0.10, 0.0, _at(s * 37, 34, 30 + 1.5 * sin(now * 4.0 + s)))
		var wind := _held_at(s, 0.42, -0.62, 0.75, _at(s * 66, _far * 0.56, 84))
		var past := _held_at(s, 0.30, -0.10, 0.20, _at(s * 46, _far * 0.40, 72))
		if t < 0.52: return rest.interpolate_with(wind, smoothstep(0.32, 0.52, t))
		if t < 0.62:
			var u := (t - 0.52) / 0.10
			return wind.interpolate_with(_rake(s, 0.0), u * u)
		if t < 0.80: return _rake(s, minf(smoothstep(0.60, 0.80, t), 0.35 if held else 1.0))
		var last := _rake(s, 0.35 if held else 1.0)
		if t < 0.94: return last.interpolate_with(past, smoothstep(0.80, 0.94, t))
		return past.interpolate_with(rest, smoothstep(0.94, 1.18, t))


	func _hide() -> ShaderMaterial: return f.metal(Color(0.38, 0.41, 0.48), 0.54, 0.6, 0.8)


	## Lomo agazapado sobre la carta: placas, puas y los dos encajes de los hombros.
	func _build_chest(n: Node3D) -> void:
		f.add(f.prism(PackedVector2Array([Vector2(-20, -30), Vector2(20, -30), Vector2(27, -6), Vector2(25, 16), Vector2(12, 27), Vector2(-12, 27), Vector2(-25, 16), Vector2(-27, -6)]), 0, 13, 4.0, true), dark(), Transform3D.IDENTITY, n)
		for k in 4:
			var w := 17.0 - absf(k - 2.2) * 2.6
			var z := 17.0 - k * 13.0
			f.add(f.prism(PackedVector2Array([Vector2(-w, 8), Vector2(0, 13), Vector2(w, 8), Vector2(w * 0.8, -7), Vector2(0, -3), Vector2(-w * 0.8, -7)]), 12, 19 - k, 2.0, true), _hide(), Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0, 0, z) * S), n)
			f.add(f.tube(2.8, 0.1, 15 - k * 1.5, 8), chrome(), Transform3D(Basis(Vector3.RIGHT, -0.85), Vector3(0, 23 - k, z - 5) * S), n)
			for s: float in [-1.0, 1.0]: put(n, f.box(8, 1.2, 1.4, 0.2), f.slot(0), s * w * 0.52, 16.0 - k * 0.6, z - 7.6, Basis(Vector3.UP, s * 0.3), false)
		for s: float in [-1.0, 1.0]:
			f.add(f.tube(11, 10, 8, 26), steel(), Transform3D(Basis(Vector3.BACK, -s * 0.9), Vector3(s * 24, 10, 6) * S), n)
			f.add(f.ring(10.4, 0.8, 30), f.slot(0), Transform3D(Basis(Vector3.BACK, -s * 0.9), Vector3(s * 26.6, 12.2, 6) * S), n, false)


	## Brazo: del hombro (origen) al codo, hacia +Z.
	func _build_upper(n: Node3D, s: float) -> void:
		f.add(ball(11.5, 26), steel(), Transform3D.IDENTITY, n)
		f.rod(Vector3.ZERO, Vector3(0, 0, UPPER) * S, 5.6, dark(), n)
		f.add(f.prism(PackedVector2Array([Vector2(-10, -7), Vector2(10, -7), Vector2(12.5, 14), Vector2(8.5, 44), Vector2(-8.5, 44), Vector2(-12.5, 14)]), 1, 11, 3.2, true), _hide(), Transform3D.IDENTITY, n)
		f.add(f.prism(PackedVector2Array([Vector2(-6, -10), Vector2(6, -10), Vector2(8, 10), Vector2(0, 30), Vector2(-8, 10)]), 10, 15, 1.8, true), dark(), Transform3D.IDENTITY, n)
		put(n, f.box(1.4, 1.2, 20, 0.3), f.slot(0), s * 7.4, 11.0, 30, Basis.IDENTITY, false)
		for x: float in [-1.0, 1.0]:
			f.rod(Vector3(x * 7, -5, 6) * S, Vector3(x * 6, -5, 36) * S, 3.4, shell(), n)
			f.rod(Vector3(x * 6, -5, 34) * S, Vector3(x * 5, -4, UPPER - 4) * S, 1.8, chrome(), n)


	## Antebrazo: del codo (origen) a la muñeca, hacia +Z; mas ancho en el codo y con cuchillas atras.
	func _build_fore(n: Node3D, s: float) -> void:
		f.add(f.tube(8.6, 8.6, 17, 24), steel(), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO), n)
		f.add(f.tube(4.6, 4.6, 18.4, 20), f.slot(0), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO), n, false)
		f.rod(Vector3.ZERO, Vector3(0, 0, FORE) * S, 5.0, dark(), n)
		f.add(f.prism(PackedVector2Array([Vector2(-9, 4), Vector2(9, 4), Vector2(13.5, 20), Vector2(10, 46), Vector2(7.5, 60), Vector2(-7.5, 60), Vector2(-10, 46), Vector2(-13.5, 20)]), -4, 9, 3.4, true), _hide(), Transform3D.IDENTITY, n)
		f.add(f.prism(PackedVector2Array([Vector2(0, 0), Vector2(8, 14), Vector2(5.5, 40), Vector2(0, 54), Vector2(-5.5, 40), Vector2(-8, 14)]), 8, 13, 2.0, true), dark(), Transform3D.IDENTITY, n)
		put(n, f.box(1.6, 1.2, 26, 0.3), f.slot(0), 0, 13.2, 28, Basis.IDENTITY, false)
		for k in 3:   # cuchillas del antebrazo, hacia fuera y atras
			var root := Vector3(s * (11.5 - k * 1.2), 3, 18 + k * 13)
			f.add(f.prism(PackedVector2Array([Vector2(0, 6), Vector2(s * 4, 2), Vector2(s * (17 - k * 3), -17 + k * 2), Vector2(s * 1, -5)]), -1.3, 1.3, 0.7, true), chrome(), Transform3D(Basis(Vector3.BACK, s * 0.35), root * S), n)
		f.add(f.tube(2.6, 0.1, 17, 8), chrome(), Transform3D(Basis(Vector3.RIGHT, -PI / 2 + 0.35), Vector3(0, 5, -13) * S), n)


	func _build_paw(n: Node3D, s: float) -> void:
		f.add(ball(7.6, 22), steel(), Transform3D(Basis.IDENTITY, Vector3(0, 0, -7) * S), n)
		f.add(f.prism(PackedVector2Array([Vector2(-10, -7), Vector2(10, -7), Vector2(18, 7), Vector2(17, 19), Vector2(-17, 19), Vector2(-18, 7)]), -6, 5, 2.8, true), dark(), Transform3D.IDENTITY, n)
		f.add(f.prism(PackedVector2Array([Vector2(-8, -8), Vector2(8, -8), Vector2(14.5, 5), Vector2(12, 15), Vector2(-12, 15), Vector2(-14.5, 5)]), 4, 10, 2.6, true), _hide(), Transform3D.IDENTITY, n)
		put(n, f.box(18, 1.2, 1.6, 0.2), f.slot(0), 0, 9.6, 13.2, Basis.IDENTITY, false)
		for k in 4:   # dedos en abanico: nudillo, falange y uña
			var x := (k - 1.5) * 9.8
			var z := 18.0 - absf(k - 1.5) * 2.6
			var turn := Basis(Vector3.UP, (k - 1.5) * 0.13)
			f.add(ball(5.4, 18), steel(), Transform3D(Basis.IDENTITY, Vector3(x, 2, z) * S), n)
			var finger := Transform3D(turn * Basis(Vector3.RIGHT, 0.35), Vector3(x, 1.5, z) * S)
			f.add(f.prism(PackedVector2Array([Vector2(-3.8, 1), Vector2(3.8, 1), Vector2(4.4, 9), Vector2(3.0, 15), Vector2(-3.0, 15), Vector2(-4.4, 9)]), -3.4, 4.4, 1.8, true), _hide(), finger, n)
			put(n, f.box(1.2, 1.2, 7, 0.3), f.slot(0), 0, 0, 0, Basis.IDENTITY, false).transform = finger * Transform3D(Basis.IDENTITY, Vector3(0, 4.6, 7) * S)
			var a := finger * (Vector3(0, 0, 13) * S)
			for q: Array in [[0.45, 9.0, 3.3, 2.7], [0.85, 9.0, 2.7, 1.7], [1.25, 11.0, 1.7, 0.05]]:
				var way := (turn * Vector3(0, -sin(q[0]), cos(q[0]))).normalized()
				var b: Vector3 = a + way * q[1] * S
				f.add(f.tube(q[2], q[3], q[1] + 0.6, 12), chrome(), Forge.span(a, b), n)
				a = b
		var thumb := Transform3D(Basis(Vector3.UP, -s * 0.8) * Basis(Vector3.RIGHT, 0.7), Vector3(-s * 14, 0, 2) * S)
		f.add(f.prism(PackedVector2Array([Vector2(-3.2, 0), Vector2(3.2, 0), Vector2(2.6, 10), Vector2(-2.6, 10)]), -3, 3, 1.2, true), _hide(), thumb, n)
		f.add(f.tube(2.4, 0.05, 12, 12), chrome(), thumb * Transform3D(Basis(Vector3.RIGHT, PI / 2 + 0.3), Vector3(0, -1.5, 14) * S), n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.62, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.03, 0.30, 0.4) * (1.0 - smoothstep(1.34, 1.62, t)) * left
		# El lomo se gira solo a medias hacia el rival, para no salirse de su carta.
		var straight := Basis(Vector3.UP, 0.0 if facing < 0.0 and _way.y > 0.0 else PI)
		var body := Transform3D(straight.slerp(_ahead(), 0.45), spot(0, 0, lerpf(-34, 0, up)))
		_chest.transform = Transform3D(body.basis.scaled_local(Vector3(0.96, 1.05, 1.0)), body.origin)
		_chest.visible = up > 0.02
		for i in 2:
			var arm: Dictionary = _arms[i]
			var s: float = arm["side"]
			var late := i * SECOND
			var hand := _stance(s, t - late)
			hand.origin -= Vector3(0, 74 * (1.0 - up), 0) * S
			var shoulder := body * (Vector3(-s * 27, 12 - 30 * (1.0 - up), 6) * S)
			var wrist: Vector3 = hand * (Vector3(0, 0, -8) * S)
			# Codo hacia fuera y arriba, como el de un animal agazapado.
			var span := wrist - shoulder
			var long := minf(span.length(), (UPPER + FORE) * 0.995 * S)
			var near := (UPPER * UPPER - FORE * FORE) * S * S / (2.0 * long) + long / 2.0
			var way := span.normalized()
			var pole := _toward(s * 1.0, -0.35) + Vector3(0, 0.55, 0)
			pole = (pole - way * pole.dot(way)).normalized()
			var elbow := shoulder + way * near + pole * sqrt(maxf(UPPER * UPPER * S * S - near * near, 0.0))
			(arm["upper"] as Node3D).transform = Transform3D(_aimed(shoulder, elbow), shoulder)
			(arm["fore"] as Node3D).transform = Transform3D(_aimed(elbow, wrist).scaled_local(Vector3(1, 1, (wrist - elbow).length() / (FORE * S))), elbow)
			(arm["hand"] as Node3D).transform = hand
			for part: String in ["upper", "fore", "hand"]: (arm[part] as Node3D).visible = up > 0.02
			var rake := smoothstep(0.60 + late, 0.80 + late, t)
			for k in 4:
				tune(_claws[i][k], {"head": rake * 1.05 + 0.9 * smoothstep(0.80 + late, 1.05 + late, t), "power": 1.3 * swell(t, 0.62 + late, 0.65 + late, 0.86 + late, 1.05 + late) * left})
				tune(_grooves[i][k], {"head": rake * 1.05, "power": 1.1 * swell(t, 0.62 + late, 0.66 + late, 1.14, 1.48) * _alive()})
			tune(_spark[i], {"t": t - HIT - late})
		tune(_dust, {"t": t - HIT})
		if not _parts.is_empty(): _scatter(t - HIT - BREAKS if struck else -1.0, 24.0, 20.0)
		_shine.light_energy = 0.10 * (swell(t, HIT - 0.04, HIT, 0.76, 0.92) + swell(t, HIT + SECOND - 0.04, HIT + SECOND, 1.02, 1.2)) * _alive()
		_white.light_energy = 0.6 * up


## Ariete: una bestia de acero de cuernos enroscados escarba, embiste y manda la carta por los aires.
class Ram extends Base.Arm:
	const HIT := 0.76
	const ENDS := 1.85
	const BREAKS := 0.0
	var _head: Node3D
	var _back := []
	var _hoofs := []
	var _shins := []
	var _leds: ShaderMaterial
	var _hot: ShaderMaterial
	var _streaks := []
	var _dust: MultiMeshInstance3D
	var _kick: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _bits: MultiMeshInstance3D
	var _hoops := []
	var _breath: MultiMeshInstance3D
	var _boom: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.62, 0.16)))
		_leds = f.lamp_paint(tone, 1.3)
		_hot = f.lamp_paint(Color(1.0, 0.30, 0.06), 1.6)
		_head = f.model(["k32 ram"], _build_head, Transform3D.IDENTITY, null, [_leds, _hot])
		for i in 5: _back.append(f.model(["k32 back", i], _build_back.bind(i), Transform3D.IDENTITY, null, [_leds]))
		for i in 4:
			_hoofs.append(f.model(["k32 hoof"], _build_hoof, Transform3D.IDENTITY, null, [_leds]))
			_shins.append(strut(3.2, steel()))
		for i in 6: _streaks.append(laser([1.0, 0.7, 1.3, 0.8, 1.1, 0.7][i], tone.lerp(Color.WHITE, 0.3)))
		_dust = smoke(60, Vector3.ZERO, {"tone": Color(0.52, 0.45, 0.36), "ring": 12.0, "loops": true, "until": 99.0, "life": 0.55, "climb": 16.0, "drift": 34.0, "size": 32.0, "power": 0.0})
		_kick = smoke(56, _end + Vector3(0, 4, 0) * S, {"tone": Color(0.55, 0.48, 0.38), "ring": 26.0, "until": 0.12, "life": 0.85, "climb": 24.0, "drift": 70.0, "size": 42.0, "power": 0.34})
		_spark = sparks(190, _end + Vector3(0, 12, 0) * S, {"until": 0.08, "life": 0.6, "reach": 170.0, "spread": 0.75, "way": Vector3(_way.x, 0.6, _way.y), "tone": tone, "power": 1.3})
		_bits = _chunks(f.box(6.0, 5.0, 5.0, 1.2), 70, {"size": 1.0, "spin": 9.0, "deep": Color(0.12, 0.10, 0.09), "bright": Color(0.60, 0.52, 0.42)})
		for i in 3: _hoops.append(f.add(f.ring(20, 1.3), f.ray_paint(tone.lerp(Color.WHITE, 0.35)), Transform3D.IDENTITY, null, false))
		_breath = smoke(24, Vector3.ZERO, {"tone": Color(0.80, 0.78, 0.74), "loops": true, "until": 99.0, "ring": 6.0, "life": 0.4, "climb": 8.0, "drift": 26.0, "size": 14.0, "power": 0.0})
		_boom = f.halo(_end + Vector3(0, 14, 0) * S, 190, tone, 0.0)


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.3, 4.0], [1.4, -6.0], [2.4, 2.0]])


	## Mira a +Z; la frente es lo que golpea.
	func _build_head(n: Node3D) -> void:
		var hide_ := f.metal(Color(0.36, 0.22, 0.13), 0.42, 0.5, 0.7)
		var iron := f.metal(Color(0.20, 0.19, 0.21), 0.34, 0.7, 0.9)
		var plate := f.metal(Color(0.46, 0.44, 0.44), 0.28, 0.8, 0.9)
		var bone := f.metal(Color(0.40, 0.29, 0.18), 0.46, 0.25, 0.4)
		var ring_ := f.metal(Color(0.20, 0.13, 0.08), 0.50, 0.25, 0.4)
		var tilt := Transform3D(Basis(Vector3.RIGHT, 0.30), Vector3.ZERO)
		# Craneo ancho, hocico que se estrecha y morro con ollares.
		f.add(f.prism(PackedVector2Array([Vector2(-12, -18), Vector2(12, -18), Vector2(18, -8), Vector2(17, 4), Vector2(11, 14), Vector2(9, 32), Vector2(-9, 32), Vector2(-11, 14), Vector2(-17, 4), Vector2(-18, -8)]), -9, 9, 6.0, true), hide_, tilt, n)
		f.add(f.prism(PackedVector2Array([Vector2(-9, 28), Vector2(9, 28), Vector2(10.5, 35), Vector2(7, 42), Vector2(-7, 42), Vector2(-10.5, 35)]), -8, 7.5, 4.0, true), iron, tilt, n)
		# Testuz: la plancha con la que embiste, y su cresta hasta el morro.
		f.add(f.prism(PackedVector2Array([Vector2(-12, -15), Vector2(12, -15), Vector2(13, -5), Vector2(7.5, 6), Vector2(4.5, 25), Vector2(-4.5, 25), Vector2(-7.5, 6), Vector2(-13, -5)]), 7, 14.5, 4.4, true), plate, tilt, n)
		f.add(f.prism(PackedVector2Array([Vector2(0, -12), Vector2(3.4, -4), Vector2(0, 8), Vector2(-3.4, -4)]), 14.0, 16.2, 0.8, true), f.slot(0), tilt, n, false)
		for s: float in [-1.0, 1.0]:
			# Ojo rasgado bajo una ceja, ollar y oreja.
			f.add(f.prism(PackedVector2Array([Vector2(s * 8.2, 7.5), Vector2(s * 15.6, 1.0), Vector2(s * 15.0, 6.5), Vector2(s * 10.4, 12.5)]), 6, 10.8, 0.8, true), f.slot(1), tilt, n, false)
			f.add(f.prism(PackedVector2Array([Vector2(s * 6.6, 5.6), Vector2(s * 16.6, -3.4), Vector2(s * 18.4, 0.0), Vector2(s * 8.0, 9.0)]), 8, 14, 1.6, true), iron, tilt, n)
			f.add(ball(2.1, 10), f.slot(1), Transform3D(Basis.IDENTITY, Vector3(s * 5.2, -4.0, 40) * S), n, false)
			f.add(f.prism(PackedVector2Array([Vector2(s * 15, -14), Vector2(s * 34, -21), Vector2(s * 31, -14), Vector2(s * 16, -7)]), -2, 2, 1.2, true), hide_, tilt, n)
			# Cuerno: sale del testuz, va hacia atras y se enrosca hacia delante junto al ojo.
			var hub := Vector3(s * 29, 6, -7)
			var side := Vector3(s * 0.92, 0.30, 0)
			var lift := Vector3(-s * 0.30, 0.92, 0)
			var last := Vector3.ZERO
			for k in 43:
				var v := k / 42.0
				var g := lerpf(2.55, -4.1, v)
				var r := lerpf(21.0, 8.0, pow(v, 0.9))
				var p := hub + side * cos(g) * r + Vector3(0, 0, -sin(g) * r) + lift * lerpf(7.0, 5.0, v)
				if k == 0: p = Vector3(s * 7, 11, -11)
				if k > 0:
					var thick := lerpf(8.4, 1.2, pow(v, 1.25))
					var notch := k % 3 == 0
					f.add(f.tube(thick * (0.90 if notch else 1.06), thick * (0.90 if notch else 1.0), last.distance_to(p) + 1.4, 14), ring_ if notch else bone, Transform3D(Forge.span(last, p).basis, (last + p) / 2.0 * S), n)
				last = p


	## Lomo visto desde arriba: hombros anchos, cintura, cadera y cola, en placas que se montan unas sobre otras.
	func _build_back(n: Node3D, i: int) -> void:
		var hide_ := f.metal(Color(0.36, 0.22, 0.13), 0.42, 0.5, 0.7)
		var iron := f.metal(Color(0.20, 0.19, 0.21), 0.34, 0.7, 0.9)
		var plate := f.metal(Color(0.46, 0.44, 0.44), 0.28, 0.8, 0.9)
		if i == 4:
			f.add(f.tube(4.2, 1.2, 20, 10), hide_, Transform3D(Basis(Vector3.RIGHT, -1.2), Vector3(0, 6, 0) * S), n)
			f.add(ball(4.6, 14), iron, Transform3D(Basis.IDENTITY, Vector3(0, 10, -11) * S), n)
			return
		var w: float = [25.0, 22.0, 17.0, 20.0][i]
		var h: float = [20.0, 17.0, 13.0, 14.0][i]
		var lomo := func(k: float) -> PackedVector2Array: return PackedVector2Array([Vector2(-w * k, 5), Vector2(-w * 0.94 * k, -h * 0.35 * k), Vector2(-w * 0.66 * k, -h * 0.80 * k), Vector2(-w * 0.26 * k, -h * k), Vector2(w * 0.26 * k, -h * k), Vector2(w * 0.66 * k, -h * 0.80 * k), Vector2(w * 0.94 * k, -h * 0.35 * k), Vector2(w * k, 5)])
		var lie := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
		f.add(f.prism(lomo.call(0.90), -12, 12, 5.0, true), hide_, lie, n)
		f.add(f.prism(lomo.call(1.04), -7, 4, 3.0, true), iron, lie, n)
		# Escudo del lomo con su nervio de luz.
		f.add(f.prism(PackedVector2Array([Vector2(-w * 0.46, 8), Vector2(w * 0.46, 8), Vector2(w * 0.56, -1), Vector2(0, -13), Vector2(-w * 0.56, -1)]), h * 0.92, h * 1.10 + 3, 2.4, true), plate, Transform3D.IDENTITY, n)
		f.add(f.prism(PackedVector2Array([Vector2(-1.3, 6), Vector2(1.3, 6), Vector2(0, -9)]), h * 1.10 + 2.6, h * 1.10 + 4.0, 0.3, true), f.slot(0), Transform3D.IDENTITY, n, false)
		if i == 0 or i == 3:
			for s: float in [-1.0, 1.0]:
				f.add(f.prism(PackedVector2Array([Vector2(s * w * 0.62, 11), Vector2(s * w * 1.12, 5), Vector2(s * w * 1.16, -7), Vector2(s * w * 0.66, -12)]), 1, h * 0.66, 3.4, true), plate if i == 0 else iron, Transform3D(Basis(Vector3.BACK, -s * 0.34), Vector3(0, 2, 0) * S), n)


	func _build_hoof(n: Node3D) -> void:
		f.add(f.tube(6.8, 4.6, 10, 10), dark(), Transform3D(Basis.IDENTITY, Vector3(0, 5, 0) * S), n)
		f.add(f.ring(5.6, 0.7, 20), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 9, 0) * S), n, false)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.5, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.04, 0.32, 0.4) * (1.0 - smoothstep(1.24, 1.56, t)) * left
		var run := pow(clampf((t - 0.50) / (HIT - 0.50), 0.0, 1.0), 1.7)
		var back := 0.15 * swell(t, 0.30, 0.48, 0.50, 0.58)
		var push := 14.0 * smoothstep(HIT, HIT + 0.10, t) * (0.0 if held else 1.0)
		var stop := (_far - 40.0) / _far
		var u := run * stop - back + push / _far
		var gallop := run * 26.0
		var bob := 5.0 * absf(sin(gallop * 0.5)) * (1.0 - smoothstep(HIT, HIT + 0.05, t))
		var low := 0.42 * swell(t, 0.34, 0.60, 0.92, 1.2)
		var fwd := _ahead()
		var size := 0.92 * maxf(up, 0.01)
		var at_ := func(z: float, x: float, high: float) -> Vector3: return _path(u, 0) + fwd * Vector3(x, 0, z) * S * 0.92 + Vector3(0, high * lerpf(0.1, 0.92, up), 0) * S
		_head.transform = Transform3D((fwd * Basis(Vector3.RIGHT, low * 0.55)).scaled_local(Vector3.ONE * size * 1.22), at_.call(0, 0, 31 + bob - 10 * low))
		_head.visible = up > 0.02
		for i in 5:
			var z: float = [-25.0, -41.0, -57.0, -73.0, -88.0][i]
			var wave := 2.4 * sin(gallop * 0.5 - i * 0.9) * run
			_back[i].transform = Transform3D((fwd * Basis(Vector3.RIGHT, 0.10 - 0.08 * i)).scaled_local(Vector3.ONE * size), at_.call(z, 0, [27, 27, 25, 25, 27][i] + bob * 0.8 + wave))
			_back[i].visible = up > 0.02
		for i in 4:
			var s := -1.0 if i % 2 == 0 else 1.0
			var root := -30.0 if i < 2 else -66.0
			var g := gallop + (0.0 if i < 2 else 2.4) + (0.5 if s > 0 else 0.0)
			var dig := 14.0 * sin(t * 40.0) * swell(t, 0.30, 0.36, 0.44, 0.50) if i == 1 else 0.0
			var step := 20.0 * sin(g) * smoothstep(0.0, 0.1, run) * (1.0 - smoothstep(HIT, HIT + 0.05, t)) + dig
			var foot: Vector3 = at_.call(root + step, s * 21, 1.0 + 9.0 * maxf(cos(g), 0.0) * smoothstep(0.0, 0.1, run))
			_hoofs[i].transform = Transform3D(fwd.scaled_local(Vector3.ONE * size), foot)
			stretch(_shins[i], foot + Vector3(0, 8, 0) * S * up, at_.call(root - 4, s * 17, 26))
			_hoofs[i].visible = up > 0.05
			_shins[i].visible = up > 0.05
		var fast := swell(t, 0.54, 0.64, HIT, HIT + 0.12) * left
		for i in 6:
			var x: float = [-34, 36, -24, 25, -42, 44][i]
			var h: float = [18, 24, 44, 40, 34, 14][i]
			var z: float = -30.0 - fposmod(now * 260.0 + i * 37.0, 60.0)
			stretch(_streaks[i], at_.call(z, x, h), at_.call(z - 46, x * 1.1, h))
			Forge.dial(_streaks[i], 0.9 * fast)
		_dust.position = at_.call(-58, 0, 2)
		tune(_dust, {"t": now, "power": 0.34 * maxf(fast, swell(t, 0.30, 0.36, 0.46, 0.54)) * up})
		_breath.position = at_.call(36, 0, 16)
		tune(_breath, {"t": now, "power": 0.4 * swell(t, 0.26, 0.34, 0.46, 0.56) * up})
		var age := t - HIT if struck else -1.0
		tune(_kick, {"t": t - HIT})
		tune(_spark, {"t": t - HIT})
		tune(_bits, {"t": t - HIT})
		var hoop := Forge.span(Vector3.ZERO, _way3() + Vector3(0, 0.35, 0)).basis
		for i in 3:
			var v := clampf((t - HIT - 0.035 * i) / 0.34, 0.0, 1.0)
			_hoops[i].transform = Transform3D(hoop.scaled_local(Vector3.ONE * lerpf(0.6, 2.5 - 0.4 * i, sqrt(v))), _end + Vector3(0, 16, 0) * S + _way3() * (6 + 24 * i) * S)
			Forge.dial(_hoops[i], 1.5 * (1.0 - v) * _alive() if v > 0.0 else 0.0)
		Forge.dial(_boom, 0.32 * swell(t, HIT - 0.01, HIT + 0.02, 0.84, 1.1) * _alive())
		if not _parts.is_empty(): _hurl(age - BREAKS)
		_leds.set_shader_parameter("power", 0.5 + 0.7 * smoothstep(0.3, 0.6, t))
		_shine.light_energy = 0.20 * swell(t, HIT, HIT + 0.02, 0.92, 1.25) * _alive()
		_white.light_energy = 0.95 * up


	## La carta sale despedida hacia atras, girando entera, y se abre en pedazos en el aire.
	func _hurl(age: float) -> void:
		var u := clampf(age / 0.70, 0.0, 1.0)
		var run := 1.0 - pow(1.0 - u, 2.0)
		var apart := smoothstep(0.16, 1.0, u)
		var spin := toward(0.9 * sin(u * PI)) * Basis(Vector3.UP, 2.4 * run)
		var middle := Forge.place(_ground.x + _way.x * 92 * run, _ground.y + _way.y * 92 * run, 6 + 66 * sin(u * PI * 0.8))
		for i in _parts.size():
			var part: Array = _parts[i]
			var from: Vector3 = part[1]
			part[0].visible = age >= 0.0 and u < 1.0
			part[0].position = middle + spin * (from * (1.0 + 1.5 * apart)) * S
			part[0].basis = spin * Basis(Vector3(from.z, 0.4, -from.x).normalized(), 1.7 * apart * (1.0 + 0.3 * (i % 3))) * (part[2] as Basis)
		_cards.set_shader_parameter("gone", smoothstep(0.55, 1.0, u))
		_cards.set_shader_parameter("heat", 0.9)


## Coletazo: una cola acorazada rompe la mesa, se enrosca atras y barre la carta con su maza de puas.
class Lash extends Base.Tool:
	const HIT := 0.76
	const ENDS := 1.9
	const BREAKS := 0.0
	const LINKS := 19
	var _links := []
	var _mace: Node3D
	var _hole: MeshInstance3D
	var _stomp: MeshInstance3D
	var _leds: ShaderMaterial
	var _sweep: MeshInstance3D
	var _side := 1.0
	var _rocks: MultiMeshInstance3D
	var _bits: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _dust: MultiMeshInstance3D
	var _gust: MultiMeshInstance3D
	var _wave: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.36, 0.08)))
		_side = 1.0 if _way.x * _way.y >= 0.0 else -1.0
		_leds = f.lamp_paint(tone, 1.1)
		for i in LINKS: _links.append(f.model(["k33 tail", i], _build_link.bind(i), Transform3D.IDENTITY, null, [_leds]))
		_mace = f.model(["k33 mace"], _build_mace, Transform3D.IDENTITY, null, [_leds])
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(120, 120) * S
		_hole = f.add(mesh, f.paint(Base.CRACKS, {"tone": tone}), Transform3D(Basis(Vector3.UP, 0.4), spot(0, 0, 1.6)), null, false)
		_stomp = _floor(Vector2(170, 170), Base.CRACKS, {"tone": tone})
		_sweep = _fan(func(u: float) -> Array:
			var a := lerpf(1.75, -0.95, u) * _side
			return [spot(0, 0, 16), _ahead() * Vector3(sin(a), 0, cos(a))], _far - 58.0, _far + 14.0, tone, 60)
		var stone := {"spin": 9.0, "deep": Color(0.11, 0.10, 0.10), "bright": Color(0.58, 0.54, 0.50)}
		_rocks = _chunks(f.box(6.0, 5.4, 5.0, 1.2), 44, stone.merged({"size": 0.75}))
		_rocks.position = spot(0, 0, 3)
		_bits = _chunks(f.box(6.0, 5.4, 5.0, 1.2), 70, stone.merged({"size": 1.05}))
		_spark = sparks(120, _end + Vector3(0, 10, 0) * S, {"until": 0.06, "life": 0.5, "reach": 180.0, "spread": 0.8, "way": Vector3(-_way.y * _side, 0.5, _way.x * _side) * -1.0, "tone": tone, "power": 1.0})
		_dust = smoke(44, spot(0, 0, 3), {"tone": Color(0.46, 0.42, 0.38), "ring": 28.0, "until": 0.2, "life": 0.8, "climb": 20.0, "drift": 40.0, "size": 34.0, "power": 0.28})
		_gust = smoke(56, _end + Vector3(0, 4, 0) * S, {"tone": Color(0.50, 0.46, 0.40), "ring": 34.0, "until": 0.12, "life": 0.8, "climb": 16.0, "drift": 74.0, "size": 40.0, "power": 0.30})
		_wave = f.add(f.ring(30, 1.7), f.ray_paint(tone.lerp(Color.WHITE, 0.35)), Transform3D.IDENTITY, null, false)


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.5, 3.0], [1.5, -5.0], [2.6, 1.0]])


	func _hide_() -> ShaderMaterial: return f.metal(Color(0.34, 0.40, 0.22), 0.46, 0.7, 0.55)
	func _belly() -> ShaderMaterial: return f.metal(Color(0.20, 0.17, 0.13), 0.42, 0.6, 0.7)
	func _horn() -> ShaderMaterial: return f.metal(Color(0.74, 0.64, 0.46), 0.40, 0.6, 0.35)


	## Anillo de la cola con el eje en Y y el lomo hacia +Z.
	func _build_link(n: Node3D, i: int) -> void:
		var u := i / float(LINKS - 1)
		var r := lerpf(16.5, 6.6, pow(u, 0.75))
		f.add(f.tube(r, r * 0.86, 9.6, 16), _hide_(), Transform3D.IDENTITY, n)
		f.add(f.tube(r * 0.84, r * 0.80, 12.4, 14), _belly(), Transform3D.IDENTITY, n)
		if i % 3 == 0: f.add(f.ring(r * 0.93, 0.7, 24), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 5.0, 0) * S), n, false)
		# Escudo del lomo y dos filas de puas.
		f.add(f.prism(poly([[-r * 0.62, -4.6], [r * 0.62, -4.6], [r * 0.5, 5], [-r * 0.5, 5]]), r * 0.72, r * 1.08, 1.6, true), steel() if i % 2 == 0 else _hide_(), Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, PI), Vector3.ZERO), n)
		for s: float in [-1.0, 1.0]:
			var out := Vector3(s * 0.74, -0.35, 0.66).normalized()
			f.add(f.tube(r * 0.22, 0.2, r * 1.0, 8), _horn(), Transform3D(Forge.span(Vector3.ZERO, out).basis, Vector3(s * 0.66, 0, 0.70) * r * S + out * r * 0.35 * S), n)


	func _build_mace(n: Node3D) -> void:
		f.add(ball(15.5, 32), f.metal(Color(0.30, 0.31, 0.34), 0.34, 0.7, 0.9), Transform3D(Basis.from_scale(Vector3(1.0, 1.12, 0.92)), Vector3(0, 8, 0) * S), n)
		for y: float in [1.0, 15.0]: f.add(f.ring(14.4, 1.2, 30), f.slot(0), Transform3D(Basis.from_scale(Vector3(1, 1, 0.92)), Vector3(0, y, 0) * S), n, false)
		for p: Vector3 in globe(20):
			if p.y < -0.75: continue
			f.add(f.tube(3.9, 0.2, 14, 10), chrome(), Transform3D(Forge.span(Vector3.ZERO, p).basis, (Vector3(0, 8, 0) + p * 20) * S), n)
			f.add(f.tube(4.8, 4.2, 2.4, 10), _belly(), Transform3D(Forge.span(Vector3.ZERO, p).basis, (Vector3(0, 8, 0) + p * 14.6) * S), n)


	## Angulo de la punta: enroscada atras, y el barrido que pasa por el rival (0) en HIT.
	func _angle(t: float) -> float:
		var back := 1.75 * smoothstep(0.20, 0.50, t) + 0.12 * swell(t, 0.44, 0.52, 0.54, 0.60)
		if t < 0.56: return back
		if t < HIT: return lerpf(1.87, 0.0, pow((t - 0.56) / (HIT - 0.56), 1.9))
		if held: return -0.05
		return -0.95 * (1.0 - pow(1.0 - clampf((t - HIT) / 0.30, 0.0, 1.0), 2.4))


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.55, ENDS) * _alive())
		_opening(t)
		var out := smoothstep(0.06, 0.34, t) * (1.0 - smoothstep(1.22, 1.54, t)) * left
		var tip := _angle(t) * _side
		var lag := _angle(t - 0.05) * _side
		var root := _angle(t - 0.10) * _side
		var aim := _ahead()
		var foot := spot(0, 0, -34)
		var high := lerpf(96.0, 15.0, smoothstep(0.54, HIT - 0.02, t)) + 26.0 * smoothstep(HIT, HIT + 0.34, t)
		if held: high = lerpf(high, 15.0 + _end.y / S, smoothstep(0.54, HIT - 0.02, t))
		var reach := lerpf(74.0, _far - 6.0, smoothstep(0.52, HIT - 0.03, t))
		var d := spot() + aim * Vector3(sin(tip), 0, cos(tip)) * reach * S + Vector3(0, high, 0) * S
		var b := foot + Vector3(0, 74, 0) * S + aim * Vector3(sin(root), 0, cos(root)) * 10 * S
		var c := spot() + aim * Vector3(sin(lag), 0, cos(lag)) * reach * 0.62 * S + Vector3(0, high * 0.9 + 22.0, 0) * S
		var pts := []
		for i in LINKS + 2: pts.append(curve(foot, b, c, d, (i / float(LINKS + 1)) * maxf(out, 0.02)))
		for i in LINKS:
			var y: Vector3 = ((pts[i + 1] as Vector3) - pts[i]).normalized()
			var z := Vector3.UP - y * y.y
			if z.length() < 0.2: z = -_way3() - y * y.dot(-_way3())
			z = z.normalized()
			_links[i].transform = Transform3D(Basis(y.cross(z), y, z), pts[i])
			_links[i].visible = out > 0.04 and pts[i].y > -0.16
		var last: Vector3 = pts[LINKS]
		var y2: Vector3 = (last - pts[LINKS - 1]).normalized()
		var z2 := (Vector3.UP - y2 * y2.y)
		if z2.length() < 0.2: z2 = Vector3.RIGHT
		z2 = z2.normalized()
		_mace.transform = Transform3D(Basis(y2.cross(z2), y2, z2), last)
		_mace.visible = out > 0.12 and last.y > -0.2
		tune(_hole, {"open": 0.95 * smoothstep(0.03, 0.18, t) * left, "age": smoothstep(1.2, 1.6, t)})
		tune(_stomp, {"open": smoothstep(HIT - 0.01, HIT + 0.08, t) * _alive(), "age": smoothstep(HIT + 0.25, 1.5, t)})
		_stomp.visible = _end.y <= 0.0
		var swept := (1.75 - tip * _side) / 2.70
		tune(_sweep, {"head": swept, "long": 0.55, "power": 0.6 * swell(t, 0.62, 0.70, HIT + 0.06, HIT + 0.30) * left})
		tune(_rocks, {"t": t - 0.08 if left > 0.5 else -1.0})
		tune(_dust, {"t": t - 0.06 if left > 0.5 else -1.0})
		tune(_bits, {"t": t - HIT})
		tune(_spark, {"t": t - HIT})
		tune(_gust, {"t": t - HIT})
		_ripple(_wave, (t - HIT) / 0.36, 0.7, 2.4, 1.5)
		if not _parts.is_empty(): _knock(t - HIT - BREAKS if struck else -1.0)
		_leds.set_shader_parameter("power", 0.6 + 0.8 * smoothstep(0.4, 0.7, t))
		_shine.light_energy = 0.20 * swell(t, HIT, HIT + 0.02, 0.95, 1.3) * _alive()
		_white.light_energy = 1.2 * out


	## La carta sale despedida hacia donde va la maza y se deshace girando.
	func _knock(age: float) -> void:
		var u := clampf(age / 0.72, 0.0, 1.0)
		var run := 1.0 - pow(1.0 - u, 2.2)
		var push := (_ahead() * Vector3(-_side, 0, 0.25)).normalized()
		var spin := toward(0.8 * sin(u * PI)) * Basis(Vector3.UP, _side * 3.4 * run)
		var middle := Forge.place(_ground.x + push.x * 96 * run, _ground.y + push.z * 96 * run, 5 + 58 * sin(u * PI * 0.8))
		var apart := smoothstep(0.10, 1.0, u)
		for i in _parts.size():
			var part: Array = _parts[i]
			var from: Vector3 = part[1]
			part[0].visible = age >= 0.0 and u < 1.0
			part[0].position = middle + spin * (from * (1.0 + 1.4 * apart)) * S
			part[0].basis = spin * Basis(Vector3(from.z, 0.4, -from.x).normalized(), 1.6 * apart * (1.0 + 0.3 * (i % 3))) * (part[2] as Basis)
		_cards.set_shader_parameter("gone", smoothstep(0.50, 1.0, u))
		_cards.set_shader_parameter("heat", 0.9)
