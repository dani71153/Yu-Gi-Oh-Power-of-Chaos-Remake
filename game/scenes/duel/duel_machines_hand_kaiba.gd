extends "res://scenes/duel/duel_machine_kit_kaiba.gd"
## La grua de gancho de Kaiba (Pen de Kaiba, K27), para las cartas que quitan cartas de la mano: un puente
## corre sobre la mano, saca la carta con un haz, la garra la agarra, le da la vuelta para enseñarla y la
## suelta hecha cubos hacia donde la mande el motor. La reparte duel_spell_exclusive_kaiba.gd.

class Crane extends "res://scenes/duel/duel_machine_kit_kaiba.gd":
	const HOLD := 0.34                 # sobre la carta; espera a que el motor diga adonde va
	const DROP := 1.32                 # la suelta
	const FREE := 1.78                 # el duelo sigue
	const ENDS := 2.35
	const HOT := Color(1.0, 0.72, 0.15)
	const ROOF := 118.0                # altura del puente
	const BIG := 1.5                   # tamaño de la carta colgada

	var _bridge: Node3D
	var _cart: Node3D
	var _head: Node3D
	var _cables := []
	var _fingers := []
	var _leds: ShaderMaterial
	var _card: Node3D
	var _beam: MeshInstance3D
	var _scan: MeshInstance3D
	var _halo: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _bits: MultiMeshInstance3D
	var _lamp: OmniLight3D
	var _white: OmniLight3D
	var _here: Transform3D
	var _roof: Vector3                 # centro del puente en su sitio
	var _column := 0.0                 # x de la carta
	var _long := 1.0                   # el puente se alarga hasta cubrir toda la mano
	var _way := 1.0                    # hacia el centro de la mesa: 1 desde la mano del rival, -1 desde la mia
	var _hidden := false               # la carta sale boca abajo y se descubre
	var _was := []                     # [z, x, bajada] como la dejo la grua anterior, si sigue ahi
	var _up := 0.0
	var _handed := false               # ya trabaja otra grua: esta solo acaba de soltar la carta


	## `here`: postura de la carta en la mano. `back`: su reverso, o null si ya se ve de frente.
	func _init(forge: Forge, front: Texture2D, back: Texture2D, here: Transform3D, roof: Vector3, column: float, way: float, goal: Vector2, before: Crane = null) -> void:
		super(forge, Vector2(525, 300), HOT)
		_here = here
		_roof = roof
		_column = column
		_long = maxf(1.0, (absf(column - roof.x) / S + 34.0) / 150.0)
		_way = way
		_hidden = back != null
		if before != null:
			_was = [before._bridge.position.z, before._cart.position.x, before._up]
			before._handed = true
		_leds = f.lamp_paint(tone, 1.6)
		_bridge = f.model(["crane bridge"], _build_bridge, Transform3D.IDENTITY, null, [_leds])
		_cart = f.model(["crane cart"], _build_cart, Transform3D.IDENTITY, null, [_leds])
		_head = f.model(["crane head"], _build_head, Transform3D.IDENTITY, null, [_leds])
		for i in 2: _cables.append(strut(0.9, black()))
		for i in 4: _fingers.append(f.model(["crane finger"], _build_finger, Transform3D.IDENTITY, null, [_leds]))
		_card = flying(front, back)
		bright(_card, 1.0, 1.0)
		_beam = laser(1.0, tone)
		_scan = f.add(f.frame(Forge.octagon(28, 39, 5), Forge.octagon(26, 37, 4.4), 0, 0.6, 0.1), f.ray_paint(tone), Transform3D.IDENTITY, null, false)
		_spark = sparks(110, Vector3.ZERO, {"until": 0.05, "life": 0.45, "reach": 60.0, "spread": 1.0, "wide": 0.4})
		_halo = f.halo(Vector3.ZERO, 110, tone, 0.0)
		_bits = shred(front, Vector2(525, 300), 0.0, goal, {"melt": 0.26, "trip": 0.58, "arch": 14.0})
		_lamp = f.lamp(Vector3.ZERO, tone, 0.0, 1.8)
		_white = f.lamp(roof + Vector3(0, 0.6, 1.1), Color(0.95, 0.96, 1.0), 0.0, 5.0)


	## Adonde va, si el motor lo dice cuando la grua ya esta encima.
	func send(goal: Vector2) -> void:
		tune(_bits, {"goal": Forge.place(goal.x, goal.y, 3) / S})


	func _build_bridge(n: Node3D) -> void:
		for z: float in [-13.0, 13.0]:
			put(n, f.box(330, 9, 7, 2), shell(), 0, 0, z)
			for i in 15: put(n, f.box(9, 3, 7.6, 0.5), dark(), -154 + i * 22, 1, z)
			put(n, f.box(320, 1.2, 1.4, 0.2), f.slot(0), 0, -1, z + 3.8 * signf(z), Basis.IDENTITY, false)
		for x: float in [-166.0, 166.0]:
			put(n, f.box(18, 20, 46, 5), steel(), x, -2, 0)
			stripes(n, x, -2, 23.6, 17, 8)


	func _build_cart(n: Node3D) -> void:
		put(n, f.box(40, 13, 44, 5), steel(), 0, 8, 0)
		put(n, f.box(28, 8, 30, 4), shell(), 0, 17, 0)
		f.rod(Vector3(-15, 4, 0) * S, Vector3(15, 4, 0) * S, 6.0, chrome(), n)
		for x: float in [-20.6, 20.6]: put(n, f.box(3, 4, 30, 0.6), f.slot(0), x, 9, 0, Basis.IDENTITY, false)
		f.add(ball(4), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 23, 0) * S), n, false)


	func _build_head(n: Node3D) -> void:
		f.add(f.prism(Forge.ngon(15, 8, PI / 8), 0, 13, 4, true), shell(), Transform3D.IDENTITY, n)
		f.add(f.tube(11, 15, 7), dark(), Transform3D(Basis.IDENTITY, Vector3(0, -3, 0) * S), n)
		f.add(f.ring(15.4, 0.9, 24), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 6, 0) * S), n, false)
		f.add(f.tube(4, 5, 10), chrome(), Transform3D(Basis.IDENTITY, Vector3(0, 17, 0) * S), n)


	## La bisagra es el origen; cuelga hacia -Y y cierra hacia -X.
	func _build_finger(n: Node3D) -> void:
		f.rod(Vector3(0, 0, -5) * S, Vector3(0, 0, 5) * S, 3.4, chrome(), n)
		f.rod(Vector3.ZERO, Vector3(11, -20, 0) * S, 3.2, steel(), n)
		f.rod(Vector3(3, -5, 0) * S, Vector3(8.6, -15.4, 0) * S, 4.4, shell(), n)
		f.add(ball(3.8, 14), dark(), Transform3D(Basis.IDENTITY, Vector3(11, -20, 0) * S), n)
		f.rod(Vector3(11, -20, 0) * S, Vector3(1, -41, 0) * S, 2.8, steel(), n)
		f.rod(Vector3(9, -24, 0) * S, Vector3(4, -35, 0) * S, 1.2, f.slot(0), n)
		f.add(f.tube(0.3, 2.8, 12, 10), chrome(), Transform3D(Basis(Vector3.BACK, -0.6), Vector3(-1.6, -45, 0) * S), n)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.15, 1.85, 2.25))
		var away := smoothstep(1.82, 2.18, t)
		var up := (lerpf(float(_was[2]), 1.0, smoothstep(0.0, 0.15, t)) if not _was.is_empty() else land(t, 0.0, 0.22, 0.4)) * (1.0 - away)
		_up = up
		var works := up > 0.02 and not _handed
		# El puente baja del techo, el carro busca la carta y, con ella, van los dos hacia la mesa.
		var trip := smoothstep(0.68, 1.12, t)
		var run := smoothstep(0.04, 0.30, t)
		var home: Array = _was if not _was.is_empty() else [_roof.z, _roof.x - 1.2 * signf(_column - _roof.x + 0.001)]
		var high := 2.4 * (1.0 - up)
		_bridge.position = Vector3(_roof.x, _roof.y + high, lerpf(float(home[0]), _roof.z, run) + 0.84 * _way * trip)
		_bridge.scale.x = _long
		_cart.position = Vector3(lerpf(float(home[1]), _column, run), _bridge.position.y, _bridge.position.z)
		var down := smoothstep(0.30, 0.52, t) * (1.0 - smoothstep(0.64, 0.92, t))
		var hook := _cart.position + Vector3(0, -lerpf(20, 40, down), 0) * S
		_head.position = hook
		for piece: Node3D in [_bridge, _cart, _head] + _cables + _fingers: piece.visible = works
		for i in 2: stretch(_cables[i], _cart.position + Vector3(i * 14 - 7, 4, 0) * S, hook + Vector3(i * 8 - 4, 18, 0) * S)
		var grip := smoothstep(0.54, 0.62, t) * (1.0 - smoothstep(DROP, DROP + 0.10, t))
		for i in 4:
			var turn := Basis(Vector3.UP, PI / 4 + i * PI / 2)
			_fingers[i].transform = Transform3D(turn * Basis(Vector3.BACK, lerpf(0.55, -0.10, grip)), hook + turn * Vector3(11, 0, 0) * S)
		# La carta sale de la mano hacia la garra y, ya colgada, se descubre.
		var swing := sin(t * 11.0) * 0.12 * smoothstep(0.62, 0.8, t)
		var held := Transform3D(Basis(Vector3.UP, swing) * Basis(Vector3.RIGHT, 1.05) * Basis.from_scale(Vector3.ONE * BIG), hook + Vector3(0, -68, 2 + 40 * trip) * S - Vector3(0, high * away, 0))
		var pull := smoothstep(0.36, 0.58, t)
		var at_ := _here.interpolate_with(held, pull) if pull < 1.0 else held
		var side := PI * (1.0 - smoothstep(0.66, 0.96, t)) if _hidden else 0.0
		_card.transform = at_ * Transform3D(Basis(Vector3.BACK, side), Vector3.ZERO)
		var gone := clampf((t - DROP) / 0.29, 0.0, 1.0)
		_card.visible = gone < 1.0
		for c: MeshInstance3D in _card.get_children(): tune(c, {"gone": gone})
		tune(_bits, {"t": t - DROP, "from": at_.origin / S, "pose": at_.basis})
		_bits.visible = t > DROP
		# El haz la señala y tira de ella.
		var scan := swell(t, 0.16, 0.28, 0.50, 0.60) * (0.8 + 0.2 * sin(now * 26.0))
		stretch(_beam, hook, at_.origin)
		Forge.dial(_beam, 1.4 * scan if works else 0.0)
		_scan.transform = at_ * Transform3D(Basis.from_scale(Vector3.ONE * lerpf(1.5, 1.0, smoothstep(0.16, 0.34, t))), Vector3(0, 0.01, 0))
		Forge.dial(_scan, 1.8 * scan)
		_spark.position = held.origin + Vector3(0, 34, 0) * S
		tune(_spark, {"t": t - 0.60})
		_halo.position = held.origin
		Forge.dial(_halo, 0.22 * swell(t, 0.56, 0.66, 1.2, 1.4))
		_lamp.position = hook + Vector3(0, -20, 20) * S
		_lamp.light_energy = 0.14 * up
		_white.position = _bridge.position + Vector3(0, 0.6, 1.1)
		_white.light_energy = 0.45 * up
