extends RefCounted
## Ataques exclusivos de Kaiba (Pen de Kaiba, K39), diseños propios: peonzas, engranajes, prisma y reloj roto; y
## `Rite`, lo que comparten los ocho de esa tanda.

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Lo que comparten: grieta, chispas, humo, onda y los trozos de la carta.
class Rite extends Base.Tool:
	const STAND := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))   # torneado de pie: su Z, hacia arriba
	var _leds: ShaderMaterial
	var _crack: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _dust: MultiMeshInstance3D
	var _wave: MeshInstance3D
	var _halo: MeshInstance3D


	func _ready_(fog := Color(0.34, 0.34, 0.38)) -> void:
		_leds = f.lamp_paint(tone.lerp(Color.WHITE, 0.15), 1.5)
		_crack = _floor(Vector2(190, 190), Base.CRACKS, {"tone": tone})
		_spark = sparks(150, _end + Vector3(0, 8, 0) * S, {"until": 0.08, "life": 0.7, "reach": 140.0, "spread": 1.1, "tone": tone, "power": 1.2})
		_dust = smoke(56, _end + Vector3(0, 4, 0) * S, {"tone": fog, "ring": 34.0, "until": 0.16, "life": 0.9, "climb": 28.0, "drift": 60.0, "size": 42.0, "power": 0.34})
		_wave = f.add(f.ring(30, 1.7), f.ray_paint(tone.lerp(Color.WHITE, 0.3)), Transform3D.IDENTITY, null, false)
		_halo = f.halo(_end + Vector3(0, 20, 0) * S, 180, tone, 0.0)


	func _mould(name_: String, make: Callable, parent: Node3D = null) -> Node3D:
		return f.model(["k39", name_], make, Transform3D.IDENTITY, parent, [_leds])


	## Torneado de pie; cada fila: [altura, radio].
	func _lathe(rows: Array, sides := 36) -> Mesh:
		return loft(rows.map(func(r: Array) -> Array: return [r[0], r[1], r[1], r[1]]), sides)


	func _up(place := Vector3.ZERO) -> Transform3D: return Transform3D(STAND, place * S)
	func _bronze() -> ShaderMaterial: return f.metal(Color(0.80, 0.52, 0.20), 0.24, 0.35, 0.92)
	func _glass(power_ := 1.6) -> ShaderMaterial: return f.paint(GLASS, {"tone": tone.lerp(Color.WHITE, 0.45), "power": power_})


	func _blast(b: float, push := 44.0, jump := 34.0, late := 0.04, cracked := true) -> void:
		tune(_spark, {"t": b})
		tune(_dust, {"t": b})
		_ripple(_wave, b / 0.40, 0.7, 2.7, 1.5)
		tune(_crack, {"age": maxf(b, 0.0), "open": clampf(b / 0.10, 0.0, 1.0) * (1.0 - smoothstep(0.50, 0.85, b)) * _alive() if _end.y <= 0.0 and cracked else 0.0})
		Forge.dial(_halo, 0.28 * swell(b, 0.0, 0.05, 0.14, 0.42) * _alive())
		_shine.light_energy = 0.45 * swell(b, 0.0, 0.05, 0.2, 0.5) * _alive()
		if not _parts.is_empty(): _scatter(b - late if struck else -1.0, push, jump)


## Peonzas: tres salen de la carta, dan una ronda alrededor del rival y chocan las tres encima de el.
class Tops extends Rite:
	const HIT := 0.90
	const ENDS := 1.9
	const BREAKS := 0.03
	const RING := 66.0
	var _tops := []
	var _trails := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.20, 0.95, 0.85)))
		_ready_()
		for k in 3:
			_tops.append(_mould("top", _build))
			var points := []
			for i in 49: points.append(_track(k, lerpf(0.26, HIT, i / 48.0)) + Vector3(0, 3, 0) * S)
			_trails.append(trail(points, 2.6, tone.lerp(Color.WHITE, 0.2 * k), 0.42))


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.52, 0.0], [1.57, 0.0], [2.62, 0.0]])


	func _build(n: Node3D) -> void:
		f.add(_lathe([[0, 0.3], [5, 1.6], [9, 3.4], [15, 13], [18, 17.5], [21, 18], [23, 16], [26, 9], [29, 4], [39, 2.6], [41, 3.4], [43, 0.4]], 36), chrome(), _up(), n)
		f.add(f.ring(17.8, 0.7, 44), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 19.6, 0) * S), n, false)
		f.add(f.ring(10.4, 0.6, 36), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 26, 0) * S), n, false)
		for k in 6:
			var g := k * TAU / 6
			f.add(f.prism(poly([[14, -5], [27, -1], [23, 5], [14, 4]]), 17.6, 21.4, 0.8, true), dark(), Transform3D(Basis(Vector3.UP, -g), Vector3.ZERO), n)
			f.add(f.prism(poly([[24, -1.6], [28, -0.6], [24, 3.4]]), 18.4, 20.6, 0.3, true), _bronze(), Transform3D(Basis(Vector3.UP, -g), Vector3.ZERO), n)


	## De su carta a la ronda, vuelta y media, y al centro.
	func _track(k: int, t: float) -> Vector3:
		var start := atan2(-_way.y, -_way.x) + (k - 1) * 0.30
		var into := smoothstep(0.26, 0.50, t)
		var g := lerpf(start, atan2(-_way.y, -_way.x) + k * TAU / 3, into) + 7.4 * maxf(t - 0.40, 0.0)
		var close_ := pow(clampf((t - 0.76) / (HIT - 0.76), 0.0, 1.0), 2.0)
		var from := spot(0, 0, 3) + _side3() * (k - 1) * 22 * S
		var round_ := _end + Vector3(cos(g), 0, sin(g)) * lerpf(RING, 15.0, close_) * S + Vector3(0, 3, 0) * S
		return from.lerp(round_, into)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.3, ENDS) * _alive())
		_opening(t)
		var b := t - HIT
		for k in 3:
			var up := land(t, 0.04 + 0.04 * k, 0.24 + 0.04 * k, 0.4) * left * (1.0 - smoothstep(0.30, 0.62, b))
			var p := _track(k, minf(t, HIT))
			var g := atan2(p.z - _end.z, p.x - _end.x)
			# Al chocar salen rebotadas, cada una por su lado, y se tumban.
			var off := 1.0 - pow(1.0 - clampf(b / 0.60, 0.0, 1.0), 2.0)
			p += Vector3(cos(g) * 74 * off, 30 * sin(clampf(b / 0.60, 0.0, 1.0) * PI), sin(g) * 74 * off) * S
			var lean := Basis(Vector3(-sin(g), 0, cos(g)), 0.16 + 0.9 * off)
			_tops[k].visible = up > 0.02
			_tops[k].transform = Transform3D((toward(-0.55) * lean * Basis(Vector3.UP, now * 38.0 + k)).scaled_local(Vector3.ONE * maxf(up, 0.01) * 1.12), p)
			tune(_trails[k], {"head": clampf((t - 0.26) / (HIT - 0.26), 0.0, 1.0) + maxf(b, 0.0) * 1.2, "power": 1.5 * swell(t, 0.34, 0.50, HIT + 0.05, HIT + 0.35) * _alive()})
		_white.light_energy = 1.2 * left
		_blast(b, 52.0, 40.0, 0.03)


## Engranajes: un tren de ruedas crece desde la carta hasta la del rival; las dos ultimas la muerden y la trituran.
class Cogs extends Rite:
	const HIT := 0.90
	const ENDS := 2.1
	const BREAKS := 0.0
	const TEETH := 12
	const JAW := 33.0
	var _train := []                      # [nudo, distancia, radio]
	var _jaws := []
	var _filings: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.70, 0.16)))
		_ready_()
		var stretch_ := maxf(_far - 34.0, 30.0)
		var many := maxi(roundi(stretch_ / 32.0), 2)
		var r := stretch_ / (2.0 * many - 1.0)
		for i in many: _train.append([_mould("cog %d" % (i % 2), _build.bind(i % 2)), i * 2.0 * r, r])
		for k in 2: _jaws.append(_mould("jaw", _build.bind(2)))
		_filings = sparks(200, _end + Vector3(0, 12, 0) * S, {"until": 0.50, "life": 0.5, "reach": 120.0, "spread": 0.9, "tone": tone, "power": 1.4})


	func take(art: Texture2D, roll: float) -> void:
		var along := atan2(_way.y, _way.x) + roll + PI / 2
		_slice(art, roll, [[along, 0.0], [along + PI / 2, 9.0], [along + PI / 2, -9.0]])


	static func _rim(r: float, deep: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in TEETH:
			for q: Array in [[-0.29, -0.5], [-0.15, 0.5], [0.15, 0.5], [0.29, -0.5]]: out.append(Vector2.from_angle(TAU * (i + q[0]) / TEETH) * (r + deep * q[1]))
		return out


	## Rueda de radio 20, tumbada.
	func _build(n: Node3D, kind: int) -> void:
		var skin: ShaderMaterial = [_bronze(), steel(), shell()][kind]
		f.add(f.prism(_rim(20.0, 5.6), 3, 10, 0.8, true), skin, Transform3D.IDENTITY, n)
		f.add(f.ring(14.4, 0.55, 40), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 10.2, 0) * S), n, false)
		f.add(f.tube(10.8, 9.6, 4, 32), dark(), Transform3D(Basis.IDENTITY, Vector3(0, 11.4, 0) * S), n)
		f.add(f.tube(4.4, 3.4, 9, 6), chrome(), Transform3D(Basis.IDENTITY, Vector3(0, 14, 0) * S), n)
		for k in 6:
			var g := k * TAU / 6
			stud(Vector3(cos(g) * 7.4, 13.6, sin(g) * 7.4) * S, 1.2, n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.5, ENDS) * _alive())
		_opening(t)
		var b := t - HIT
		# Arranca despacio y coge velocidad.
		var spin := 1.6 * maxf(t - 0.30, 0.0) + 15.0 * pow(maxf(t - 0.42, 0.0), 2.0)
		if t > 1.2: spin = 1.6 * 0.9 + 15.0 * 0.6084 + 20.0 * (t - 1.2) * exp(-(t - 1.2) * 2.0)
		var line := atan2(_way.y, _way.x)
		var many := _train.size()
		var angle := spin
		for i in many:
			var u := i / float(maxi(many - 1, 1))
			var up := land(t, 0.06 + 0.24 * u, 0.24 + 0.24 * u, 0.5) * (1.0 - smoothstep(1.46 - 0.10 * u, 1.76 - 0.10 * u, t)) * left
			if i > 0: angle = 2.0 * line + PI - PI / TEETH - angle     # diente contra hueco
			_train[i][0].visible = up > 0.02
			_train[i][0].transform = Transform3D(Basis(Vector3.UP, -angle).scaled_local(Vector3.ONE * float(_train[i][2]) / 20.0 * maxf(up, 0.01)), spot(0, 0, -14.0 * (1.0 - up)) + _way3() * float(_train[i][1]) * S)
		# Las dos ultimas se cierran sobre la carta girando hacia dentro.
		var shut := smoothstep(0.70, HIT, t) * (1.0 - smoothstep(1.24, 1.50, t))
		for k in 2:
			var s := 1.0 if k == 0 else -1.0
			var up := land(t, 0.36, 0.58, 0.4) * (1.0 - smoothstep(1.34, 1.64, t)) * left
			var side := _side3() * s * lerpf(62.0, JAW + 1.0, shut)
			_jaws[k].visible = up > 0.02
			_jaws[k].transform = Transform3D(Basis(Vector3.UP, -(s * spin * 1.3 + (PI / TEETH if k == 1 else 0.0)) + line).scaled_local(Vector3.ONE * JAW / 20.0 * maxf(up, 0.01)), _end + (side + Vector3(0, 2.0 - 16.0 * (1.0 - up), 0)) * S)
		tune(_filings, {"t": t - 0.80})
		_white.light_energy = 1.2 * left
		_blast(b, 48.0, 30.0, 0.0, false)


## Prisma: un cristal se alza, un rayo blanco lo cruza y sale partido en siete colores; siete espejos los juntan en la carta.
class Prism extends Rite:
	const HIT := 0.88
	const ENDS := 2.0
	const BREAKS := 0.06
	const HUES := [Color(1.0, 0.10, 0.10), Color(1.0, 0.45, 0.05), Color(1.0, 0.88, 0.10), Color(0.20, 1.0, 0.25), Color(0.10, 0.85, 1.0), Color(0.20, 0.35, 1.0), Color(0.75, 0.20, 1.0)]
	var _gem: Node3D
	var _base_: Node3D
	var _white_ray := []
	var _rays := []                       # [ida, vuelta, espejo]
	var _pillar := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.86, 0.45)))
		_ready_(Color(0.40, 0.38, 0.34))
		_base_ = _mould("plinth", _build_base)
		_gem = f.hub()
		f.add(f.prism(poly([[0, -19], [17, 11], [-17, 11]]), -26, 26, 2.4, true), _glass(3.0), Transform3D.IDENTITY, _gem, false)
		f.add(f.prism(poly([[0, -10], [9, 6], [-9, 6]]), -18, 18, 1.2, true), f.lamp_paint(tone.lerp(Color.WHITE, 0.5), 0.45), Transform3D.IDENTITY, _gem, false)
		_mould("caps", _build_caps, _gem)
		for q: Array in [[4.6, tone], [1.8, Color.WHITE]]:
			_white_ray.append(laser(q[0], q[1]))
			_pillar.append(laser(q[0] * 2.4, q[1]))
		for k in 7:
			var one := []
			for i in 2: one.append([laser(3.4, HUES[k]), laser(0.9, HUES[k].lerp(Color.WHITE, 0.45))])
			var glass_ := _mould("mirror", _build_mirror)
			f.add(f.frame(poly([[0, 13], [9, 5.6], [9, -5.6], [0, -13], [-9, -5.6], [-9, 5.6]]), poly([[0, 10], [6.6, 4.2], [6.6, -4.2], [0, -10], [-6.6, -4.2], [-6.6, 4.2]]), -1.4, 1.6, 0.4), f.lamp_paint(HUES[k], 0.9), Transform3D(UPRIGHT, Vector3(0, 0, 1.0) * S), glass_, false)
			one.append(glass_)
			_rays.append(one)


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.26, 3.0], [1.31, -3.0], [2.36, 3.0]])


	func _build_base(n: Node3D) -> void:
		f.add(f.prism(Forge.octagon(27, 27, 9), 0, 5, 1.8, true), dark(), Transform3D.IDENTITY, n)
		f.add(f.ring(21, 0.6, 44), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 5.4, 0) * S), n, false)
		for k in 3:
			var g := k * TAU / 3 + PI / 2
			f.add(Forge.hose([Vector3(cos(g) * 19, 4, sin(g) * 19) * S, Vector3(cos(g) * 24, 16, sin(g) * 24) * S, Vector3(cos(g) * 21, 27, sin(g) * 21) * S, Vector3(cos(g) * 14, 34, sin(g) * 14) * S], 1.9, 12), _bronze(), Transform3D.IDENTITY, n)


	func _build_caps(n: Node3D) -> void:
		for s: float in [-1.0, 1.0]:
			f.add(f.prism(poly([[0, -22], [20, 13], [-20, 13]]), s * 27 - 2, s * 27 + 2, 1.0, true), _bronze(), Transform3D.IDENTITY, n)
			f.add(ball(3.4, 20), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, s * 32, 0) * S), n, false)


	## Espejito: su cara mira a +Z.
	func _build_mirror(n: Node3D) -> void:
		f.add(sheet([[0, 12], [8, 5], [8, -5], [0, -12], [-8, -5], [-8, 5]], 2.0, 0.7), _bronze(), Transform3D(UPRIGHT, Vector3.ZERO), n)
		f.add(sheet([[0, 9.6], [6.2, 4], [6.2, -4], [0, -9.6], [-6.2, -4], [-6.2, 4]], 0.8, 0.2), chrome(), Transform3D(UPRIGHT, Vector3(0, 0, 1.4) * S), n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.4, ENDS) * _alive())
		_opening(t)
		var b := t - HIT
		var up := land(t, 0.04, 0.32, 0.3) * (1.0 - smoothstep(1.26, 1.56, t)) * left
		_base_.visible = up > 0.02
		_base_.transform = Transform3D(Basis.IDENTITY, spot(0, 0, -36.0 * (1.0 - up)))
		var heart := spot(0, 0, lerpf(-34, 62, up) + 1.6 * sin(now * 3.0))
		_gem.visible = up > 0.02
		_gem.transform = Transform3D((toward(0.30) * Basis(Vector3.UP, now * 1.6)).scaled_local(Vector3.ONE * maxf(up, 0.01)), heart)
		var sky := heart + (Vector3(0, 190, 0) - _way3() * 60) * S
		var on := swell(t, 0.38, 0.44, HIT + 0.16, HIT + 0.34) * left
		for q in 2:
			stretch(_white_ray[q], sky, sky.lerp(heart, smoothstep(0.38, 0.46, t)))
			Forge.dial(_white_ray[q], [0.35, 0.9][q] * on)
		for k in 7:
			var s := k - 3.0
			var glass_ := _path(0.56, 34.0 + 5.0 * (3.0 - absf(s)), s * 27.0)
			var out := land(t, 0.26 + 0.02 * k, 0.46 + 0.02 * k, 0.4) * (1.0 - smoothstep(1.16 + 0.02 * k, 1.40 + 0.02 * k, t)) * left
			var go := smoothstep(0.48 + 0.022 * k, 0.60 + 0.022 * k, t)
			var back := pow(clampf((t - 0.68 - 0.012 * k) / (HIT - 0.68 - 0.012 * k), 0.0, 1.0), 1.4)
			var shine_ := swell(t, 0.48 + 0.022 * k, 0.52 + 0.022 * k, HIT + 0.12, HIT + 0.30) * left
			for q in 2:
				stretch(_rays[k][0][q], heart, heart.lerp(glass_, maxf(go, 0.02)))
				Forge.dial(_rays[k][0][q], [0.8, 0.9][q] * shine_)
				stretch(_rays[k][1][q], glass_, glass_.lerp(_end + Vector3(0, 3, 0) * S, maxf(back, 0.02)))
				Forge.dial(_rays[k][1][q], [0.9, 1.0][q] * shine_ * (1.0 if back > 0.0 else 0.0))
			# Cada espejo mira a medio camino entre el cristal y la carta.
			var face_ := ((heart - glass_).normalized() + (_end - glass_).normalized() + Vector3(0, 0.55, 0)).normalized()
			_rays[k][2].visible = out > 0.02
			_rays[k][2].transform = Transform3D(look(face_).scaled_local(Vector3.ONE * maxf(out, 0.01)), glass_)
		for q in 2:
			stretch(_pillar[q], _end, _end + Vector3(0, 150.0 * clampf(b / 0.10, 0.01, 1.0), 0) * S)
			Forge.dial(_pillar[q], [0.25, 0.6][q] * swell(b, 0.0, 0.05, 0.12, 0.34) * _alive())
		_white.light_energy = 1.0 * up
		_blast(b, 48.0, 40.0, 0.06)


## Reloj invocado: aparece en el aire sobre el rival, se agrieta, estalla y sus restos caen y aplastan la carta.
class Ruin extends Rite:
	const HIT := 0.92
	const ENDS := 2.1
	const BREAKS := 0.02
	const CRACK := 0.66
	const HIGH := 92.0
	var _bulb: MeshInstance3D
	var _above: MeshInstance3D
	var _below: MeshInstance3D
	var _stream: MeshInstance3D
	var _mound: MeshInstance3D
	var _body: Node3D
	var _bits := []                       # [nudo, sitio en el reloj, giro en el reloj, caida, giro al caer, retraso]
	var _shards := []
	var _seals := []
	var _pop: MultiMeshInstance3D
	var _rain: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.62, 0.40, 1.0)))
		_ready_(Color(0.36, 0.30, 0.44))
		_body = f.hub()
		_bulb = f.add(_lathe([[-42, 27], [-28, 27], [-15, 19], [-5, 5], [-1, 3.4], [3, 5], [13, 19], [26, 27], [40, 27]], 44), _glass(2.0), _up(), _body, false)
		var grain := f.lamp_paint(tone.lerp(Color(1.0, 0.80, 0.45), 0.55), 1.0)
		_above = f.add(_lathe([[0, 2.6], [5, 5], [15, 17], [26, 24], [27, 23]], 36), grain, _up(), _body, false)
		_below = f.add(_lathe([[0, 25], [6, 24], [17, 13], [27, 2], [28, 0.3]], 36), grain, _up(), _body, false)
		_stream = f.add(f.tube(1.7, 1.7, 1.0, 12), grain, Transform3D.IDENTITY, _body, false)
		_mound = f.add(_lathe([[0, 38], [2, 33], [7, 20], [12, 9], [15, 2], [15.4, 0.2]], 36), f.lamp_paint(tone.lerp(Color(1.0, 0.80, 0.45), 0.55), 0.7), _up(), null, false)
		var dice := RandomNumberGenerator.new()
		dice.seed = 39
		for s: float in [1.0, -1.0]:
			_bits.append([_mould("ruin cap", _build_cap), Vector3(0, 44 * s, 0), Basis(Vector3.RIGHT, 0.0 if s > 0 else PI), Vector3(-9, 8, -8) if s > 0 else Vector3(13, 15, 13), Basis(Vector3(0.6, 0, 1).normalized(), 0.12 if s > 0 else -0.34), 0.0 if s > 0 else 0.03])
		for k in 4:
			var g := (k + 0.5) * PI / 2
			_bits.append([_mould("ruin post", _build_post), Vector3(cos(g) * 33, 0, sin(g) * 33), Basis.IDENTITY, Vector3([-20, 22, 4, -6][k], 14 + 3 * k, [10, -14, 24, -26][k]), Basis(Vector3.UP, 0.5 + 0.86 * k) * Basis(Vector3.BACK, PI / 2 - 0.12 * k), 0.02 + 0.025 * k])
		for k in 16:
			var item := f.add(f.prism(poly([[-7, -5], [6, -7], [2 + k % 4, 8]]), -0.6, 0.6, 0.3, true), _glass(2.4), Transform3D.IDENTITY, null, false)
			var a := dice.randf() * TAU
			_shards.append([item, Vector3(cos(a) * 24, dice.randf_range(-36, 36), sin(a) * 24), Vector3(cos(a), 0, sin(a)) * dice.randf_range(8, 48), Vector3(dice.randf_range(-1, 1), 1, dice.randf_range(-1, 1)).normalized(), dice.randf_range(0.0, 0.10)])
		for k in 3: _seals.append(f.add(f.ring([42, 34, 24][k], [1.5, 0.9, 1.2][k], [64, 6, 4][k]), f.ray_paint(tone.lerp(Color.WHITE, 0.25)), Transform3D.IDENTITY, null, false))
		_pop = sparks(120, _end + Vector3(0, HIGH, 0) * S, {"until": 0.05, "life": 0.5, "reach": 120.0, "spread": 1.5, "tone": tone, "power": 1.1})
		_rain = _chunks(f.box(4.0, 4.0, 4.0, 1.0), 80, {"size": 0.8, "spin": 8.0, "deep": Color(0.40, 0.28, 0.42), "bright": Color(1.0, 0.86, 0.72)})


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.4, 5.0], [1.3, -6.0], [2.4, 2.0]])


	func _build_cap(n: Node3D) -> void:
		f.add(f.prism(Forge.octagon(37, 37, 13), -2.5, 2.5, 1.6, true), dark(), Transform3D.IDENTITY, n)
		f.add(f.ring(33.4, 1.6, 48), _bronze(), Transform3D(Basis.IDENTITY, Vector3(0, 2.4, 0) * S), n)
		f.add(f.ring(20, 1.6, 40), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 2.8, 0) * S), n, false)


	func _build_post(n: Node3D) -> void:
		f.add(_lathe([[-42, 3.4], [-37, 2.0], [-24, 2.0], [-6, 2.8], [0, 4.4], [6, 2.8], [24, 2.0], [37, 2.0], [42, 3.4]], 14), _bronze(), _up(), n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.5, ENDS) * _alive())
		_opening(t)
		var b := t - HIT
		var high := HIGH if _end.y <= 0.0 else 34.0
		# El circulo de invocacion se abre en el aire y el reloj baja por el.
		var come := land(t, 0.16, 0.40, 0.2)
		var full := clampf((t - 0.34) / (CRACK - 0.34), 0.0, 1.0)
		var shake := 2.2 * smoothstep(0.50, CRACK, t) * sin(now * 90.0) if t < CRACK else 0.0
		var lean := toward(-0.92)
		var frame := Transform3D(lean.scaled_local(Vector3.ONE * maxf(come, 0.01)), _end + Vector3(shake, high + 40.0 * (1.0 - come), 0) * S)
		var whole := t < CRACK and come > 0.02 and left > 0.05
		_body.visible = whole
		_body.transform = frame
		_above.transform = Transform3D(STAND.scaled_local(Vector3.ONE * maxf(1.0 - 0.7 * full, 0.02)), Vector3.ZERO)
		_below.transform = Transform3D(STAND.scaled_local(Vector3(lerpf(0.35, 1.0, sqrt(full)), lerpf(0.35, 1.0, sqrt(full)), maxf(full, 0.02) * 0.9)), Vector3(0, -42, 0) * S)
		stretch(_stream, Vector3(0, -40, 0) * S, Vector3(0, 2, 0) * S)
		for k in 3:
			var spin := Basis(Vector3.UP, now * [0.6, -1.3, 1.9][k])
			_seals[k].transform = Transform3D(lean * spin, _end + (lean * Vector3(0, 50, 0) + Vector3(0, high, 0)) * S)
			Forge.dial(_seals[k], [1.1, 0.8, 0.9][k] * swell(t, 0.06 + 0.04 * k, 0.18 + 0.04 * k, 0.50, CRACK) * left)
		# Los restos: saltan un poco hacia fuera y caen de golpe sobre la carta.
		var fade := smoothstep(0.52, 0.84, b)
		for one: Array in _bits:
			var from: Vector3 = frame * (one[1] * S)
			var q := clampf((t - CRACK) / (HIT + one[5] - CRACK), 0.0, 1.0)
			var to_: Vector3 = _end + (one[3] if _end.y <= 0.0 else one[3] * 1.5 - Vector3(0, 60, 0)) * S
			var out_: Vector3 = (lean * one[1]).normalized() * 26.0 * sin(q * PI) * S
			var bounce := 5.0 * absf(sin(clampf((t - HIT - one[5]) / 0.16, 0.0, 1.0) * PI))
			var turn: Basis = (lean * one[2]).orthonormalized().slerp(one[4].orthonormalized(), smoothstep(0.0, 1.0, q))
			one[0].visible = come > 0.02 and fade < 1.0 and (whole or t >= CRACK) and (left > 0.05 or t >= CRACK) and _alive() > 0.05
			one[0].transform = Transform3D(turn.scaled_local(Vector3.ONE * maxf(come * (1.0 - fade), 0.01)), from.lerp(to_, pow(q, 2.4)) + out_ + Vector3(0, bounce, 0) * S)
		for one: Array in _shards:
			var q := clampf((t - CRACK) / (HIT + 0.02 + one[4] - CRACK), 0.0, 1.0)
			var from: Vector3 = frame * (one[1] * S)
			var to_: Vector3 = _end + (one[2] + Vector3(0, 4 if _end.y <= 0.0 else -70, 0)) * S
			one[0].visible = t >= CRACK and fade < 1.0 and _alive() > 0.05
			one[0].transform = Transform3D(Basis(one[3], (1.0 - q) * 9.0 + 0.3).scaled_local(Vector3.ONE * maxf(1.0 - fade, 0.01)), from.lerp(to_, pow(q, 2.2)) + (lean * one[1]).normalized() * 40.0 * sin(q * PI) * S)
		_mound.visible = b > -0.10 and fade < 1.0 and _end.y <= 0.0 and _alive() > 0.05
		_mound.transform = Transform3D(STAND.scaled_local(Vector3.ONE * maxf(smoothstep(-0.10, 0.12, b) * (1.0 - fade), 0.01)), _end)
		tune(_pop, {"t": t - CRACK})
		tune(_rain, {"t": b})
		_white.light_energy = 1.2 * left
		_blast(b, 50.0, 26.0, 0.02)
