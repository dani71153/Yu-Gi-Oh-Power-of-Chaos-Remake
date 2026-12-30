extends RefCounted
## Ataques de Kaiba sin figura (Pen de Kaiba, K42): solo el arma o las garras de Vorse Raider, Battle Ox, Judge Man y
## Harpie Lady Sisters. Salen con `body_look` en «weapon» o sin campeones; con «figure» atacan ellos mismos. Van
## siempre derechas, tambien en el lado del rival (Book.BARE).

const Relics := preload("res://scenes/duel/duel_strikes_relics_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Lo que comparten los cuatro.
class Free extends Relics.Rite:
	const PLAQUE := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))   # chapa de pie, de cara al jugador


	func _mould(name_: String, make: Callable, parent: Node3D = null) -> Node3D:
		return f.model(["k42", name_], make, Transform3D.IDENTITY, parent, [_leds])


	## Chapa de pie; puntos [x, altura].
	func _plate(n: Node3D, points: Array, low: float, high: float, bevel: float, paint: Material, shadow := true) -> void:
		f.add(f.prism(poly(points.map(func(p: Array) -> Array: return [p[0], -p[1]])), low, high, bevel, true), paint, Transform3D(PLAQUE, Vector3.ZERO), n, shadow)


	## Arco de `a` a `b` con tirador `c`.
	static func bend_(a: Vector2, c: Vector2, b: Vector2, many := 26) -> Array:
		return range(many + 1).map(func(i: int) -> Vector2: return a.lerp(c, i / float(many)).lerp(c.lerp(b, i / float(many)), i / float(many)))


	## Piel entre dos arcos, por arriba y por abajo: el primero a la altura `ya` y el segundo a `yb`.
	func _sheet(n: Node3D, a: Array, ya: float, b: Array, yb: float, paint: Material, pose_ := Transform3D.IDENTITY) -> void:
		f.add(f._kept(["sheet", a, ya, b, yb], func() -> Mesh:
			var tool := Forge._start()
			for s: float in [1.0, -1.0]:
				for i in a.size() - 1:
					var q := [Vector3(a[i].x, s * ya, a[i].y), Vector3(a[i + 1].x, s * ya, a[i + 1].y), Vector3(b[i + 1].x, s * yb, b[i + 1].y), Vector3(b[i].x, s * yb, b[i].y)].map(func(v: Vector3) -> Vector3: return v * S)
					var up: Vector3 = (q[1] - q[0]).cross(q[3] - q[0]) + (q[2] - q[1]).cross(q[3] - q[2])
					if up.length() < 0.0000001: continue
					up = up.normalized() * (signf(up.y) * s if absf(up.y) > 0.0001 else 1.0)
					for k: int in ([0, 1, 2, 0, 2, 3] if (q[2] - q[0]).cross(q[1] - q[0]).dot(up) > 0.0 else [0, 2, 1, 0, 3, 2]):
						tool.set_normal(up)
						tool.set_uv(Vector2.ZERO)
						tool.add_vertex(q[k])
			return tool.commit()), paint, pose_, n)


	func _bright() -> ShaderMaterial: return f.metal(Color(0.90, 0.93, 0.98), 0.20, 0.12, 0.95)
	func _gold() -> ShaderMaterial: return f.metal(Color(0.86, 0.60, 0.20), 0.22, 0.35, 0.92)
	func _horn(rows: Array, sides := 18) -> Mesh: return loft(rows.map(func(r: Array) -> Array: return [r[0], r[1], r[1], r[1], r[2] if r.size() > 2 else 0.0]), sides)


	## Recorrido por horas: [[hora, punto], ...], con curva suave entre ellas.
	static func route(keys: Array, t: float) -> Vector3:
		var last := keys.size() - 1
		if t <= keys[0][0]: return keys[0][1]
		if t >= keys[last][0]: return keys[last][1]
		var i := 0
		while t > keys[i + 1][0]: i += 1
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		var p: Array = keys[maxi(i - 1, 0)]
		var q: Array = keys[mini(i + 2, last)]
		var h: float = b[0] - a[0]
		var u: float = (t - a[0]) / h
		var m0: Vector3 = (b[1] - p[1]) / maxf(b[0] - p[0], 0.001) * h
		var m1: Vector3 = (q[1] - a[1]) / maxf(q[0] - a[0], 0.001) * h
		return a[1] * (2 * u * u * u - 3 * u * u + 1) + m0 * (u * u * u - 2 * u * u + u) + b[1] * (3 * u * u - 2 * u * u * u) + m1 * (u * u * u - u * u)


## Media luna: la hoja sale girando, abre la curva, corta la carta y vuelve a la suya como un bumeran.
class Moon extends Free:
	const HIT := 0.86
	const ENDS := 1.9
	const BREAKS := 0.03
	const HOME := 1.52
	var _blade: Node3D
	var _fans := []
	var _path_ := []
	var _wakes := []
	var _cut: MeshInstance3D
	var _along: Vector2


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.70, 0.28, 1.0)))
		_ready_(Color(0.30, 0.26, 0.36))
		_blade = _mould("moon blade", _build)
		for s: float in [0.0, PI]:
			_fans.append(_fan(func(u: float) -> Array:
				var g := s - (1.0 - u) * 2.5
				return [Vector3.ZERO, Vector3(sin(g), 0, cos(g))], 34, 82, tone if s == 0.0 else tone.lerp(Color(0.2, 0.9, 0.85), 0.55)))
		var way := _way3()
		var side := _side3() * (1.0 if _way.x <= 0.0 else -1.0)
		var home := spot(0, 0, 0)
		_path_ = [[0.30, home + Vector3(0, 74, 0) * S], [0.42, home + (side * 34 - way * 4 + Vector3(0, 74, 0)) * S], [0.60, home.lerp(_end, 0.42) + (side * 104 + Vector3(0, 52, 0)) * S],
			[0.76, _end + (side * 74 - way * 6 + Vector3(0, 26, 0)) * S], [HIT, _end + Vector3(0, 13, 0) * S], [0.96, _end + (-side * 74 + way * 4 + Vector3(0, 24, 0)) * S],
			[1.16, home.lerp(_end, 0.50) + (-side * 104 + Vector3(0, 46, 0)) * S], [1.36, home + (-side * 34 + way * 10 + Vector3(0, 62, 0)) * S], [HOME, home + Vector3(0, 54, 0) * S]]
		for span: Array in [[0.32, HIT], [HIT, 1.42]]:
			var points := []
			for i in 41: points.append(route(_path_, lerpf(span[0], span[1], i / 40.0)))
			_wakes.append([trail(points, 5.0, tone, 0.75), span])
		var d := route(_path_, HIT + 0.02) - route(_path_, HIT - 0.02)
		_along = Vector2(d.x, d.z).normalized()
		_cut = laser(1.8, tone.lerp(Color.WHITE, 0.6))


	func take(art: Texture2D, roll: float) -> void:
		var n := _along.orthogonal()
		_slice(art, roll, [[atan2(n.y, n.x) - roll, 0.0]])


	func _teal() -> ShaderMaterial: return f.metal(Color(0.07, 0.42, 0.42), 0.26, 0.4, 0.62)


	## Tumbada: el filo hacia +X, las puntas en Z, la empuñadura en el lado hueco.
	func _build(n: Node3D) -> void:
		var at_ := func(x := 0.0, y := 0.0, z := 0.0) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(x - 20, y, z) * S)
		var a := Vector2(-26, -84)
		var d := Vector2(-26, 84)
		var inner := bend_(a, Vector2(30, 0), d)
		var ridge := bend_(a, Vector2(92, -3), d)
		_sheet(n, inner, 1.8, ridge, 3.4, f.metal(Color(0.20, 0.21, 0.26), 0.24, 0.3, 0.92), at_.call())
		_sheet(n, ridge, 3.4, bend_(a, Vector2(138, -5), d), 0.2, f.metal(Color(0.40, 0.43, 0.50), 0.62, 0.12, 0.82), at_.call())
		_sheet(n, bend_(a, Vector2(70, -2), d), 2.95, bend_(a, Vector2(75, -2), d), 3.15, f.slot(0), at_.call())
		# Placa turquesa con remaches morados, y la empuñadura en D.
		f.add(f.prism(poly([[2, -24], [10, -31], [19, -22], [23, -9], [23, 9], [19, 22], [10, 31], [2, 24], [5, 12], [5, -12]]), -4.4, 5.6, 1.8, true), _teal(), at_.call(), n)
		var plum := f.metal(Color(0.44, 0.10, 0.62), 0.10, 0.1, 0.45)
		for z: float in [-19.0, 0.0, 19.0]:
			f.add(f.ring(4.3, 1.0, 24), _gold(), at_.call(13.5 if z == 0.0 else 11.0, 5.4, z), n)
			f.add(ball(4.1, 22), plum, at_.call(13.5 if z == 0.0 else 11.0, 5.4, z), n)
		f.add(Forge.hose([Vector3(4, 0, -23) * S, Vector3(-8, 0, -23) * S, Vector3(-16, 0, -14) * S, Vector3(-18, 0, 0) * S, Vector3(-16, 0, 14) * S, Vector3(-8, 0, 23) * S, Vector3(4, 0, 23) * S], 3.8, 14), f.metal(Color(0.10, 0.08, 0.10), 0.55, 0.6, 0.4), at_.call(), n)
		for z: float in [-9.0, -3.0, 3.0, 9.0]: f.add(f.ring(4.4, 0.9, 20), _gold(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-37.4 + absf(z) * 0.12, 0, z) * S), n)
		for s: float in [-1.0, 1.0]:   # garfios turquesa hacia las puntas
			f.add(f.prism(poly([[-4, s * 45], [6, s * 38], [9, s * 47], [0, s * 54], [-15, s * 57]]), -3.4, 4.2, 1.4, true), _teal(), at_.call(), n)
			f.add(ball(2.4, 18), plum, at_.call(3, 4.0, s * 47), n)

	func pose(t: float) -> void:
		var left := _left() if t < HIT else _alive()
		power(swell(t, 0.0, 0.2, 1.4, ENDS) * _alive())
		_opening(t)
		var b := t - HIT
		var out := land(t, 0.05, 0.32, 0.6)
		var sink := smoothstep(1.46, 1.74, t)
		var p := route(_path_, t) if t > 0.30 else spot(0, 0, lerpf(-70, 74, out))
		p += Vector3(0, -140, 0) * sink * S
		# Sale de canto, se tumba y coge vueltas.
		var flat := smoothstep(0.16, 0.36, t) * (1.0 - smoothstep(1.40, 1.60, t))
		var turn := 0.5 + 26.0 * maxf(t - 0.24, 0.0) * smoothstep(0.22, 0.46, t) if t < 1.40 else 0.5 + 26.0 * 1.16 + 7.0 * (t - 1.40)
		var bank := Basis(_way3(), 0.30 * sin(clampf((t - 0.4) / 1.0, 0.0, 1.0) * TAU) * (-1.0 if _way.x <= 0.0 else 1.0))
		var spin := bank * Basis(Vector3.UP, -turn)
		var stand := Basis(Vector3.RIGHT, -1.1) * Basis(Vector3.UP, -turn)
		_blade.visible = t > 0.05 and sink < 1.0 and left > 0.05
		_blade.transform = Transform3D(Basis(Quaternion(stand).slerp(Quaternion(spin), flat)).scaled_local(Vector3.ONE * 0.80 * maxf(left, 0.01)), p)
		_leds.set_shader_parameter("power", 0.6 + 1.3 * swell(t, 0.30, 0.60, 1.2, 1.5))
		var whirl := swell(t, 0.34, 0.50, 1.24, 1.44) * left
		for i in 2:
			_fans[i].transform = Transform3D((bank * Basis(Vector3.UP, -turn + (0.0 if i == 0 else 0.1))).scaled_local(Vector3(-0.80, 0.80, 0.80)), p)
			tune(_fans[i], {"head": 1.0, "long": 0.95, "power": (0.55 if i == 0 else 0.40) * whirl})
		for i in 2:
			var span: Array = _wakes[i][1]
			tune(_wakes[i][0], {"head": clampf((t - span[0]) / (span[1] - span[0]), 0.0, 1.0) + 2.2 * maxf(t - span[1], 0.0), "power": 0.75 * left * (1.0 if t > span[0] else 0.0) * (1.0 - smoothstep(1.50, 1.80, t))})
		var d := Vector3(_along.x, 0, _along.y)
		stretch(_cut, _end - d * 62 * S + Vector3(0, 4, 0) * S, _end + d * 62 * S + Vector3(0, 4, 0) * S)
		Forge.dial(_cut, 1.2 * swell(t, HIT - 0.01, HIT + 0.02, HIT + 0.10, HIT + 0.34) * _alive())
		_white.light_energy = 0.28 * out * (1.0 - sink) * left
		_blast(b, 40.0, 30.0, BREAKS)


## Guillotina: dos postes con cuernos se levantan a los lados de la carta; el hacha llega, se engancha arriba y cae.
## En tu ataque directo no caben encima del cristal: va el hacha sola, coge vuelo y lo parte de abajo arriba.
class Drop extends Free:
	const HIT := 0.94
	const ENDS := 2.0
	const BREAKS := 0.0
	const TALL := 114.0
	const TOP := 47.0                     # altura del filo, arriba
	const LEAN := Basis(Vector3(1, 0, 0), Vector3(0, 0.8253, -0.5646), Vector3(0, 0.5646, 0.8253))   # recostada: asi se le ve la cara
	const FORE := 11.0                    # el hacha corre por delante de los postes
	var _frame_: Node3D
	var _axe: Node3D
	var _line: MeshInstance3D
	var _mouth: MeshInstance3D
	var _fly: MeshInstance3D
	var _stone: MultiMeshInstance3D
	var _flash: MeshInstance3D
	var _feet := []
	var _loose := false                   # el hacha sola, sin postes


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.20, 0.07)))
		_loose = lift > 0.0 and not shield and _way.y < 0.0
		_ready_(Color(0.36, 0.30, 0.28))
		_frame_ = _mould("ox frame", _build_frame)
		_axe = _mould("ox axe", _build_axe)
		_line = laser(1.0, tone)
		_mouth = laser(2.6, Color(1.0, 0.62, 0.30))
		var points := []
		for i in 31: points.append(_carry(lerpf(0.30, 0.54, i / 30.0)))
		_fly = trail(points, 9.0, tone, 0.8)
		_stone = _chunks(f.box(6.0, 5.0, 5.0, 1.2), 54, {"size": 0.8, "spin": 8.0, "deep": Color(0.12, 0.09, 0.09), "bright": Color(0.62, 0.52, 0.46)})
		for s: float in [-1.0, 1.0]: _feet.append(smoke(20, _end + Vector3(s * 40, 3, 0) * S, {"tone": Color(0.42, 0.34, 0.32), "ring": 8.0, "until": 0.16, "life": 0.7, "climb": 16.0, "drift": 26.0, "size": 24.0, "power": 0.30}))


	func take(art: Texture2D, roll: float) -> void: _slice(art, roll, [[PI / 2, 0.0]])


	func _red() -> ShaderMaterial: return f.metal(Color(0.58, 0.035, 0.03), 0.20, 0.35, 0.55)


	func _build_frame(n: Node3D) -> void:
		var iron := f.metal(Color(0.16, 0.14, 0.15), 0.36, 0.7, 0.85)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(9.4, TALL, 10, 2.4), _red(), s * 40, TALL / 2, 0)
			put(n, f.box(3.0, TALL - 6, 5.0, 0.6), iron, s * 34.6, TALL / 2, 0)   # guia por la que baja el hacha
			for y: float in [16.0, 48.0, 80.0]:
				put(n, f.box(11.6, 5.0, 12.2, 1.4), _gold(), s * 40, y, 0)
				f.add(ball(1.8, 14), chrome(), Transform3D(Basis.IDENTITY, Vector3(s * 40, y, 6.4) * S), n)
			for y: float in [32.0, 64.0]: put(n, f.box(1.8, 22, 1.2, 0.3), f.slot(0), s * 40, y, 5.2, Basis.IDENTITY, false)
			put(n, f.box(20, 6, 26, 2.4), iron, s * 41, 3, 0)
			put(n, f.box(15, 4, 19, 1.8), _gold(), s * 41, 7.4, 0)
			# Cuerno, como los del yelmo.
			var out := look(Vector3(s, 0, 0))
			f.add(_horn([[-4, 6.6, 0], [6, 6.6, 0.4], [16, 5.6, 3], [26, 4.4, 9], [34, 3.0, 18], [39, 1.6, 28], [41, 0.2, 36]]), f.metal(Color(0.90, 0.78, 0.46), 0.26, 0.45, 0.60), Transform3D(out, Vector3(s * 44, TALL - 2, 0) * S), n)
			for x: float in [2.0, 9.0]: f.add(f.ring(6.9, 1.3, 26), _gold(), Transform3D(out * Basis(Vector3.RIGHT, PI / 2), Vector3(s * (44 + x), TALL - 1.6, 0) * S), n)
		put(n, f.box(98, 13, 13, 3.0), _red(), 0, TALL, 0)
		for y: float in [-6.0, 6.0]: put(n, f.box(94, 2.2, 14.4, 0.8), _gold(), 0, TALL + y, 0)
		# Mascara dorada en V, cresta y dos ojos.
		_plate(n, [[-24, TALL + 14], [-13, TALL + 12], [0, TALL - 1], [13, TALL + 12], [24, TALL + 14], [17, TALL + 1], [6, TALL - 11], [0, TALL - 19], [-6, TALL - 11], [-17, TALL + 1]], 6.4, 10.4, 1.6, _gold())
		_plate(n, [[-6, TALL + 6], [0, TALL + 30], [6, TALL + 6], [0, TALL - 4]], 6.6, 11.6, 2.0, _gold())
		for s: float in [-1.0, 1.0]: _plate(n, [[s * 5, TALL - 3], [s * 14, TALL + 4.4], [s * 13, TALL + 0.4], [s * 7, TALL - 6]], 10.0, 11.2, 0.2, f.slot(0), false)


	## El filo, abajo y en el origen; la contera, arriba.
	func _build_axe(n: Node3D) -> void:
		var up := Transform3D(PLAQUE, Vector3.ZERO)
		var a := Vector2(-42, -25)   # x, y altura hacia abajo
		var d := Vector2(42, -25)
		var steel_ := f.metal(Color(0.62, 0.67, 0.75), 0.26, 0.15, 0.95)
		_sheet(n, bend_(a, Vector2(0, -31), d), 2.6, bend_(a, Vector2(0, 13), d), 4.2, steel_, up)
		_sheet(n, bend_(a, Vector2(0, 13), d), 4.2, bend_(a, Vector2(0, 38), d), 4.6, _bright(), up)
		_sheet(n, bend_(a, Vector2(0, 38), d), 4.6, bend_(a, Vector2(0, 44), d), 0.2, chrome(), up)
		_sheet(n, bend_(a, Vector2(0, 3), d), 3.95, bend_(a, Vector2(0, 7), d), 4.15, f.slot(0), up)
		# La segunda hoja, mas corta y por delante.
		var a2 := Vector2(-29, -37)
		var d2 := Vector2(29, -37)
		_sheet(n, bend_(a2, Vector2(0, -22), d2), 4.6, bend_(a2, Vector2(0, -9), d2), 6.0, steel_, up)
		_sheet(n, bend_(a2, Vector2(0, -9), d2), 6.0, bend_(a2, Vector2(0, 7), d2), 3.4, _bright(), up)
		_plate(n, [[-14, 24], [-10, 38], [10, 38], [14, 24]], -3.6, 3.6, 1.2, steel_)
		# Guarda verde de dos puntas y el cubo que pesa.
		var jade := f.metal(Color(0.04, 0.36, 0.17), 0.18, 0.25, 0.55)
		for s: float in [-1.0, 1.0]: f.add(_horn([[0, 4.4], [14, 4.0], [24, 2.6], [38, 0.2]], 8), jade, Transform3D(look(Vector3(s, 0, 0)), Vector3(0, 37, 3) * S), n)
		f.add(ball(5.0, 22), jade, Transform3D(Basis.IDENTITY, Vector3(0, 37, 5) * S), n)
		f.add(f.ring(5.6, 1.2, 24), _gold(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 37, 6.4) * S), n)
		put(n, f.box(62, 9, 11, 2.6), f.metal(Color(0.13, 0.12, 0.14), 0.34, 0.5, 0.9), 0, 45, 0)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(5, 11, 13, 2.0), _gold(), s * 22, 45, 0)
			put(n, f.box(6, 7, 15, 1.4), _gold(), s * 32, 45, -5)
		put(n, f.box(24, 1.8, 1.0, 0.3), f.slot(0), 0, 45, 5.8, Basis.IDENTITY, false)


	## Del hueco de su carta a lo alto de la guillotina.
	func _carry(t: float) -> Vector3:
		var u := smoothstep(0.28, 0.54, t)
		var from := spot(0, 0, lerpf(-70, 44, smoothstep(0.05, 0.30, t)))
		return from.lerp(_end + (Vector3(0, 0, 92) if _loose else LEAN * Vector3(0, TOP, FORE)) * S, u) + Vector3(0, 46 * sin(u * PI), 0) * S


	func pose(t: float) -> void:
		var left := _left() if t < HIT else _alive()
		power(swell(t, 0.0, 0.2, 1.5, ENDS) * _alive())
		_opening(t)
		var b := t - HIT
		var away := smoothstep(1.44, 1.80, t)
		var up := land(t, 0.26, 0.50, 0.7) * (1.0 - away)
		var jolt := 2.4 * sin(b * 62.0) * exp(-b * 11.0) if b > 0.0 else 0.0
		_frame_.visible = up > 0.01 and left > 0.05 and not _loose
		_frame_.transform = Transform3D(LEAN * Basis(Vector3.BACK, 0.004 * jolt), _end + LEAN * Vector3(0, lerpf(-(TALL + 60), 0, up) + jolt * 0.5, 0) * S)
		# El hacha: vuela, encaja, coge un poco de altura y cae.
		var pull := 6.0 * smoothstep(0.58, 0.76, t)
		var fall := pow(clampf((t - 0.79) / (HIT - 0.79), 0.0, 1.0), 2.2)
		var p := _carry(t) if t < 0.54 else _end + LEAN * Vector3(0, lerpf(TOP + pull, 6.0, fall), lerpf(FORE, 5.0, fall)) * S
		if _loose and t >= 0.54: p = _carry(0.54).lerp(_end, fall) + Vector3(0, 0, pull * 3.0 * (1.0 - fall)) * S
		var turn := (1.0 - smoothstep(0.24, 0.52, t)) * TAU
		if t > HIT: p += LEAN * Vector3(0, absf(jolt) * 0.6 - (TALL + 60) * away, 0) * S
		_axe.visible = t > 0.05 and left > 0.05 and away < 1.0
		_axe.transform = Transform3D(LEAN * Basis(Vector3.BACK, PI * 3.0 * smoothstep(0.30, 0.74, t) if _loose else 0.0) * Basis(Vector3.UP, 0.0 if _loose else turn) * Basis(Vector3.BACK, 0.10 * sin(t * 40.0) * swell(t, 0.52, 0.54, 0.56, 0.66)).scaled_local(Vector3.ONE * 1.12), p)
		_leds.set_shader_parameter("power", 0.5 + 0.7 * swell(t, 0.52, 0.78, HIT + 0.1, HIT + 0.5))
		tune(_fly, {"head": clampf((t - 0.30) / 0.24, 0.0, 1.0) + 2.4 * maxf(t - 0.54, 0.0), "power": 0.55 * left * (1.0 - smoothstep(0.80, 1.10, t))})
		# La raya que marca donde va a caer, y la boca de luz del corte.
		var wide := 34.0 * smoothstep(0.50, 0.66, t)
		stretch(_line, _end + Vector3(-wide - 0.1, 3, 0) * S, _end + Vector3(wide + 0.1, 3, 0) * S)
		Forge.dial(_line, 1.0 * swell(t, 0.50, 0.60, HIT - 0.04, HIT) * left if not _loose else 0.0)
		stretch(_mouth, _end + Vector3(-62, 4, 0) * S, _end + Vector3(62, 4, 0) * S)
		Forge.dial(_mouth, 1.5 * swell(b, -0.01, 0.02, 0.12, 0.40) * _alive())
		for foot: MultiMeshInstance3D in _feet: tune(foot, {"t": t - 0.30 if left > 0.5 and not _loose else -1.0})
		tune(_stone, {"t": b})
		_white.light_energy = 1.5 * smoothstep(0.08, 0.3, t) * (1.0 - away) * left
		_blast(b, 46.0, 26.0, BREAKS)


## Veredicto: las dos mazas salen juntas, se abren a los lados de la carta y se cierran sobre ella.
class Verdict extends Free:
	const HIT := 0.92
	const ENDS := 1.95
	const BREAKS := 0.02
	const WIDE := 1.36
	var _clubs := []                      # [nudo, lado]
	var _bolts := []
	var _cross: MeshInstance3D
	var _ring: MeshInstance3D
	var _trails := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.28, 0.46, 1.0)))
		_ready_(Color(0.30, 0.32, 0.40))
		for s: float in [-1.0, 1.0]:
			_clubs.append([_mould("verdict club", _build), s])
			var points := []
			for i in 25: points.append(_tip(lerpf(0.78, HIT, i / 24.0), s))
			_trails.append(trail(points, 12.0, tone, 0.9))
		for k in 4: _bolts.append(bolt(Vector3.ZERO, Vector3.ONE, 9.0, 2.2, tone.lerp(Color.WHITE, 0.25)))
		var arms := poly([[-5, -50], [0, -60], [5, -50], [5, -17], [31, -21], [42, -11], [31, -1], [5, -5], [5, 46], [0, 56], [-5, 46], [-5, -5], [-31, -1], [-42, -11], [-31, -21], [-5, -17]])
		_cross = f.add(f.frame(arms, Forge.shrink(arms, 1.7) if Forge._area(arms) > 0.0 else Forge.shrink(arms, -1.7), 0, 0.8, 0.1), f.ray_paint(Color(1.0, 0.78, 0.30)), Transform3D(Basis.IDENTITY, Forge.place(goal.x, goal.y, 3)), null, false)
		_ring = f.add(f.ring(30, 2.2), f.ray_paint(Color(1.0, 0.78, 0.34)), Transform3D.IDENTITY, null, false)


	func take(art: Texture2D, roll: float) -> void:
		var a := -PI / 2 - roll
		_slice(art, roll, [[a, 6.0], [a + 1.1, -7.0], [a - 1.1, 7.0]])


	## La maza a lo largo de +Z; el puño, en el origen.
	func _build(n: Node3D) -> void:
		var navy := f.metal(Color(0.06, 0.09, 0.32), 0.24, 0.4, 0.75)
		var skin := f.metal(Color(0.20, 0.10, 0.06), 0.62, 0.6, 0.15)
		f.add(_horn([[-17, 0.4], [-15, 5.0], [-9, 6.6], [-4, 4.2]]), _gold(), Transform3D.IDENTITY, n)
		f.add(_horn([[-5, 3.8], [30, 4.2]]), skin, Transform3D.IDENTITY, n)
		for k in 6: f.add(f.ring(4.3, 0.8, 20), _gold() if k in [0, 5] else skin, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, -1 + k * 6) * S), n)
		f.add(_horn([[29, 4.2], [32, 9.0], [36, 9.4], [40, 7.0]], 24), _gold(), Transform3D.IDENTITY, n)
		f.add(_horn([[38, 7.0], [46, 12.6], [58, 16.6], [78, 18.2], [92, 17.0], [99, 13.0]], 28), navy, Transform3D.IDENTITY, n)
		for r: Array in [[47, 13.6], [68, 18.2], [89, 18.0]]: f.add(_horn([[r[0] - 2.6, r[1] - 0.6], [r[0] - 1.8, r[1] + 1.5], [r[0] + 1.8, r[1] + 1.5], [r[0] + 2.6, r[1] - 0.6]], 28), _gold(), Transform3D.IDENTITY, n)
		f.add(_horn([[98, 13.6], [101, 14.0], [105, 9.0], [107, 3.0], [115, 0.2]], 24), _gold(), Transform3D.IDENTITY, n)
		for row: Array in [[58, 15.4, 0.0], [78.5, 17.4, 0.5]]:
			for k in 8:
				var g: float = (k + row[2]) * TAU / 8
				var out := Vector3(cos(g), sin(g), 0)
				f.add(_horn([[0, 4.4], [3, 3.6], [15, 0.2]], 12), chrome(), Transform3D(look(out, Vector3.BACK), (out * row[1] + Vector3(0, 0, row[0])) * S), n)
				f.add(ball(1.5, 10), f.slot(0), Transform3D(Basis.IDENTITY, (Vector3(cos(g + 0.39), sin(g + 0.39), 0) * (row[1] + 1.3) + Vector3(0, 0, row[0])) * S), n, false)


	## [puño, direccion] de cada maza.
	func _hold(t: float, s: float) -> Array:
		var way := Vector3(0, 0, signf(_way.y))   # de frente a la carta, aunque el ataque venga en diagonal
		var side := Vector3(1, 0, 0)
		var b := t - HIT
		var out := land(t, 0.05, 0.32, 0.5)
		var go := smoothstep(0.30, 0.60, t)
		var shut := pow(clampf((t - 0.78) / (HIT - 0.78), 0.0, 1.0), 2.0)
		var back := smoothstep(0.36, 0.72, b)
		var rest := spot(0, 0, lerpf(-130, 26, out)) + side * s * 24 * S
		var hinge := _end - way * 84 * S + (side * s * lerpf(26, 15, shut) + Vector3(0, lerpf(44, 21, shut), 0)) * S
		var kick := 0.34 * swell(b, 0.01, 0.10, 0.12, 0.40)
		var g := lerpf(WIDE, 0.055, shut) + kick + 0.10 * smoothstep(0.62, 0.76, t) * (1.0 - shut)
		var open := (way * cos(g) + side * s * sin(g) + Vector3(0, 0.42 * (1.0 - shut), 0)).normalized()
		var stand := (Vector3.UP + side * s * 0.16).normalized()
		var p := rest.lerp(hinge, go) + Vector3(0, 34 * sin(go * PI), 0) * S
		var d := stand.slerp(open, go)
		p = p.lerp(spot(0, 0, 40) + side * s * 24 * S, smoothstep(0.30, 0.56, b)) + Vector3(0, -170, 0) * smoothstep(0.52, 0.86, b) * S
		return [p, d.slerp(stand, back)]


	func _tip(t: float, s: float) -> Vector3:
		var q := _hold(t, s)
		return q[0] + q[1] * 80 * S


	func pose(t: float) -> void:
		var left := _left() if t < HIT else _alive()
		power(swell(t, 0.0, 0.2, 1.5, ENDS) * _alive())
		_opening(t)
		var b := t - HIT
		for i in 2:
			var s: float = _clubs[i][1]
			var q := _hold(t, s)
			var roll := s * (3.4 * smoothstep(0.08, 0.60, t) + 1.2 * smoothstep(0.3, 0.8, b))
			_clubs[i][0].visible = t > 0.05 and b < 0.88 and left > 0.05
			_clubs[i][0].transform = Transform3D(look(q[1], Vector3.BACK if absf(q[1].y) > 0.9 else Vector3.UP) * Basis(Vector3.BACK, roll), q[0])
			tune(_trails[i], {"head": clampf((t - 0.78) / (HIT - 0.78), 0.0, 1.0) + 2.0 * maxf(b, 0.0), "power": 0.5 * swell(t, 0.79, 0.84, HIT + 0.02, HIT + 0.2) * left})
		_leds.set_shader_parameter("power", 0.5 + 2.2 * swell(t, 0.52, 0.80, HIT + 0.1, HIT + 0.5))
		var live := swell(t, 0.56, 0.66, HIT - 0.05, HIT) * left
		for k in _bolts.size():
			_bolts[k].visible = live > 0.02
			var wag := Vector3(sin(t * 31.0 + k * 2.0), cos(t * 27.0 + k), sin(t * 23.0 + k * 4.0)) * 8 * S
			tune(_bolts[k], {"a": (_tip(t, -1.0) + wag) / S, "b": (_tip(t, 1.0) - wag) / S, "power": 1.1 * live, "t": t, "wide": 2.6, "seed": floorf(t * 22.0) + k * 3.7})
		var sign_ := swell(t, 0.42, 0.62, HIT + 0.02, HIT + 0.30)
		_cross.scale = Vector3.ONE * lerpf(1.25, 1.0, smoothstep(0.42, 0.62, t))
		Forge.dial(_cross, 1.1 * sign_ * left if _end.y <= 0.0 else 0.0)
		_ripple(_ring, (b - 0.05) / 0.45, 0.6, 3.1, 1.2, 6.0)
		_white.light_energy = 1.6 * smoothstep(0.08, 0.3, t) * (1.0 - smoothstep(0.5, 0.8, b)) * left
		_blast(b, 62.0, 40.0, BREAKS)


## Bandada: tres aves de cuchillas, una por hermana, dejan tres zarpazos que cierran un triangulo; al final llueven plumas.
class Flock extends Free:
	const HIT := 0.94
	const ENDS := 2.1
	const BREAKS := 0.0
	const NEAR := 11.0                    # del centro de la carta a cada zarpazo
	const DYES := [Color(0.16, 0.80, 0.34), Color(0.20, 0.28, 1.0), Color(1.0, 0.16, 0.56)]
	var _birds := []                      # [nudo, alas, recorrido, estela, empieza]
	var _slashes := []
	var _rain := []
	var _core: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.24, 0.80, 1.0)))
		_ready_(Color(0.30, 0.36, 0.40))
		var home := spot(0, 0, 0)
		var first := PI / 2
		for k in 3:
			var g := first + k * TAU / 3
			var n := Vector3(cos(g), 0, sin(g))
			var d := Vector3(-n.z, 0, n.x)
			var from: float = 0.62 + k * 0.095
			var low := _end + (n * NEAR + Vector3(0, 17, 0)) * S
			var turn := TAU * k / 3 + 0.4
			var ring := Vector3(cos(turn), 0, sin(turn))
			var keys := [[0.05 + k * 0.03, home + Vector3(0, -30, 0) * S], [0.22 + k * 0.03, home + (ring * 26 + Vector3(0, 52, 0)) * S],
				[0.36 + k * 0.03, home + (ring.rotated(Vector3.UP, -1.6) * 56 + Vector3(0, 84, 0)) * S], [from - 0.07, low + (-d * 150 + n * 24 + Vector3(0, 56, 0)) * S], [from, low + (-d * 92 + Vector3(0, 6, 0)) * S],
				[from + 0.05, low], [from + 0.10, low + (d * 92 + Vector3(0, 6, 0)) * S], [from + 0.22, low + (d * 128 - n * 40 + Vector3(0, 70, 0)) * S],
				[1.42 + k * 0.05, home + (ring * 50 + Vector3(0, 70, 0)) * S], [1.66 + k * 0.05, home + Vector3(0, -30, 0) * S]]
			var glow_ := f.lamp_paint(DYES[k].lerp(Color.WHITE, 0.45), 1.5)
			var bird := f.model(["k42", "bird claw", k], _build_claw, Transform3D.IDENTITY, null, [glow_])
			var wings := []
			for s: float in [-1.0, 1.0]: wings.append([f.model(["k42", "bird wing", k, s], _build_wing.bind(DYES[k], s), Transform3D.IDENTITY, bird, [glow_]), s])
			var points := []
			for i in 41: points.append(route(keys, lerpf(0.30, from + 0.20, i / 40.0)))
			_birds.append([bird, wings, keys, trail(points, 4.2, DYES[k].lerp(Color.WHITE, 0.15), 0.5), from])
			for j in 3:   # tres uñas
				var off := (j - 1) * 6.0
				_slashes.append([laser(1.15 if j == 1 else 0.6, DYES[k].lerp(Color.WHITE, 0.5 if j == 1 else 0.25)), low + (n * off - Vector3(0, 12, 0)) * S, d, from, 84.0 - absf(off) * 2.2])
			_rain.append(_chunks(f.prism(_feather(0.62), -0.4, 0.4, 0.2, true), 18, {"size": 1.7 - 0.15 * k, "spin": 5.0 + k, "deep": DYES[k].darkened(0.55), "bright": DYES[k].lerp(Color.WHITE, 0.45)}))
		var tri := PackedVector2Array()
		for k in 3: tri.append(Vector2.from_angle(first + PI + k * TAU / 3) * NEAR * 2.0)
		_core = f.add(f.prism(tri, 0, 0.8, 0.1, true), f.ray_paint(tone.lerp(Color.WHITE, 0.5)), Transform3D(Basis.IDENTITY, Forge.place(goal.x, goal.y, 4)), null, false)


	func take(art: Texture2D, roll: float) -> void:
		var first := PI / 2 - roll
		_slice(art, roll, range(3).map(func(k: int) -> Array: return [first + k * TAU / 3, NEAR]))


	static func _feather(k: float) -> PackedVector2Array:
		return poly([[-1.0, 0], [1.0, 0], [2.6, 7], [3.9, 18], [3.6, 30], [2.0, 39], [0, 45], [-2.6, 36], [-3.4, 27], [-1.9, 25], [-3.5, 17], [-2.4, 7]].map(func(p: Array) -> Array: return [p[0] * k, p[1] * k]))


	## Ala abierta hacia `s`; el ave vuela hacia +Z.
	func _build_wing(n: Node3D, dye: Color, s: float) -> void:
		var blade_ := f.metal(dye.darkened(0.25), 0.46, 0.35, 0.62)
		var pale := f.metal(dye.lerp(Color(0.85, 0.92, 1.0), 0.62), 0.42, 0.25, 0.78)
		var last := Vector3(s * 4, 0, 5)
		for k in 11:
			var u := k / 10.0
			var root := Vector3(s * (4 + 36 * u), 0.4 * k * 0.3, 5 + 10 * sin(u * 2.2))
			var g := s * lerpf(PI - 0.16, PI / 2 + 0.10, pow(u, 1.35))
			f.add(f.prism(_feather(lerpf(0.70, 1.18, u)), -0.4, 0.7, 0.5, true), blade_, Transform3D(Basis(Vector3.UP, g), root * S), n)
			f.add(f.prism(_feather(lerpf(0.38, 0.62, u)), 0.9, 1.9, 0.5, true), pale, Transform3D(Basis(Vector3.UP, g), (root + Vector3(0, 0.4, 0)) * S), n)
			f.add(f.box(0.7, 0.5, lerpf(20, 34, u), 0.1), f.slot(0), Transform3D(Basis(Vector3.UP, g), (root + Vector3(sin(g), 0, cos(g)) * lerpf(17, 30, u) + Vector3(0, 1.0, 0)) * S), n, false)
			if k > 0: f.rod(last * S, root * S, lerpf(3.0, 1.5, u), chrome(), n)
			last = root


	## Tres uñas de harpia, el nudo que las sujeta y la cola.
	func _build_claw(n: Node3D) -> void:
		var scale_ := f.metal(Color(0.52, 0.60, 0.16), 0.30, 0.45, 0.60)
		f.add(loft([[-13, 1.4, 1.4, 1.4], [-6, 5.0, 4.4, 4.0], [4, 6.6, 5.4, 4.6], [12, 4.2, 3.6, 3.4]], 20), scale_, Transform3D.IDENTITY, n)
		for k in 3:
			var turn := Transform3D(Basis(Vector3.UP, (k - 1) * 0.42), Vector3((k - 1) * 3.0, 0, 8) * S)
			f.add(loft([[-2, 2.6, 2.6, 2.6], [7, 2.9, 2.9, 2.5, 1.2], [14, 2.2, 2.4, 2.2, 1.0]], 14), scale_, turn, n)
			f.add(loft([[13, 2.2, 2.3, 2.1, 1.0], [20, 1.9, 2.2, 2.0, -0.8], [27, 1.2, 1.7, 1.8, -4.6], [32, 0.2, 0.4, 1.2, -9.4]], 14), _gold(), turn, n)
			f.add(f.prism(_feather(0.62), -0.4, 0.8, 0.5, true), chrome(), Transform3D(Basis(Vector3.UP, PI + (k - 1) * 0.24), Vector3(0, 0, -8) * S), n)
		f.add(ball(2.6, 16), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 4.6, 3) * S), n, false)


	func pose(t: float) -> void:
		var left := _left() if t < HIT else _alive()
		power(swell(t, 0.0, 0.2, 1.5, ENDS) * _alive())
		_opening(t)
		var b := t - HIT
		for k in 3:
			var one: Array = _birds[k]
			var keys: Array = one[2]
			var from: float = one[4]
			var p := route(keys, t)
			var v := route(keys, t + 0.012) - route(keys, t - 0.012)
			var next := route(keys, t + 0.05) - route(keys, t + 0.026)
			if v.length() < 0.0001: v = Vector3.UP * 0.01
			var lean := clampf((v.normalized().cross(next.normalized())).y * 5.0, -0.8, 0.8)
			var there: bool = t > keys[0][0] and t < keys[-1][0] and left > 0.05
			one[0].visible = there
			var big := 0.74 * smoothstep(keys[0][0], keys[0][0] + 0.2, t) * (1.0 - 0.5 * smoothstep(1.5, 1.7, t))
			one[0].transform = Transform3D((look(v, Vector3.UP if absf(v.normalized().y) < 0.95 else -_way3()) * Basis(Vector3.BACK, -lean)).scaled_local(Vector3.ONE * maxf(big, 0.01)), p)
			var dive := swell(t, from - 0.06, from, from + 0.10, from + 0.16)
			var flap := lerpf(0.55 * sin(t * 19.0 + k), -0.10, dive)
			for w: Array in one[1]: w[0].transform = Transform3D(Basis(Vector3.BACK, w[1] * flap) * Basis(Vector3.UP, w[1] * 0.42 * dive), Vector3.ZERO)
			tune(one[3], {"head": clampf((t - 0.30) / (from - 0.10), 0.0, 1.0) + 1.6 * maxf(t - from - 0.20, 0.0), "power": 0.8 * left * smoothstep(0.30, 0.40, t) * (1.0 - smoothstep(1.50, 1.90, t))})
		for cut: Array in _slashes:
			var u := clampf((t - cut[3]) / 0.10, 0.0, 1.0)
			var d: Vector3 = cut[2]
			var tail := smoothstep(0.10, 0.50, b)
			stretch(cut[0], cut[1] + d * lerpf(-cut[4], cut[4] - 1.0, tail) * S, cut[1] + d * lerpf(-cut[4] + 0.5, cut[4], u) * S)
			Forge.dial(cut[0], 1.0 * (1.0 if t > cut[3] else 0.0) * (1.0 - smoothstep(0.12, 0.50, b)) * left)
		Forge.dial(_core, 0.6 * swell(t, HIT - 0.07, HIT, HIT + 0.02, HIT + 0.24) * left if _end.y <= 0.0 else 0.0)
		for cloud: MultiMeshInstance3D in _rain: tune(cloud, {"t": b * 0.80 if b > 0.0 else -1.0})
		_white.light_energy = lerpf(1.5, 0.35, smoothstep(HIT, HIT + 0.24, t)) * smoothstep(0.08, 0.3, t) * (1.0 - smoothstep(1.4, 1.8, t)) * left
		_blast(b, 50.0, 36.0, BREAKS)
