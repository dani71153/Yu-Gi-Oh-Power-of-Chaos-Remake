extends RefCounted
## Maquinas de los monstruos de Kaiba que mueven cartas (Pen de Kaiba, K23): el hangar que llama a otro, el
## carrusel que busca, la catapulta que devuelve, la trituradora que descarta y la plataforma que cambia.
## El taller comun es duel_machine_kit_kaiba.gd; quien les da la hora, duel_monster_machines_kaiba.gd.
## Todas se montan como si trabajaran para el jugador de abajo: las del rival son las mismas, giradas.

const Kit := preload("res://scenes/duel/duel_machine_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Digital := preload("res://scenes/duel/duel_digital.gd")
const S := Forge.S


## Hangar: ocho monstruos que al morir llaman a otro del deck. La casilla se abre y un elevador de
## tijera sube al sustituto. El color es el de su atributo.
class Hangar extends Kit:
	const FREE := 1.56
	const ENDS := 2.0
	const UP := 58.0
	var _pit
	var _deck: Node3D
	var _arms := []
	var _card: MeshInstance3D
	var _steam: MultiMeshInstance3D
	var _wisps: MultiMeshInstance3D
	var _leds: ShaderMaterial
	var _beacons := []
	var _posts := []
	var _wall := []
	var _lamp: OmniLight3D
	var _edge: MeshInstance3D
	var _pistons := []
	var _lying: bool


	func _init(forge: Forge, place: Vector2, texture: Texture2D, ground: Texture2D, color: Color, lying: bool) -> void:
		super(forge, place, color)
		_lying = lying
		_pit = pit(place, 74, ground, Vector2(32, 43), 1.6)
		_leds = f.lamp_paint(tone.lerp(Color.WHITE, 0.25), 1.6)
		_deck = f.model(["k23 deck"], _platform, Transform3D.IDENTITY, null, [_leds])
		for i in 8: _arms.append(f.model(["k23 arm"], _arm, Transform3D.IDENTITY))
		for i in 2: _pistons.append([strut(2.6, dark()), strut(1.6, chrome())])
		_card = f.card(texture)
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				var p := f.model(["k23 post"], _post, Transform3D(Basis.IDENTITY, spot(sx * 38, sy * 49)), null, [_leds])
				_posts.append(p)
				_beacons.append(f.halo(Vector3.ZERO, 30, AMBER, 0.0))
		_edge = outline(place, tone)
		_steam = smoke(46, spot(0, 0, -6), {"tone": Color(0.62, 0.66, 0.78), "ring": 26.0, "until": 0.55, "life": 0.8, "climb": 46.0, "drift": 30.0, "size": 30.0, "power": 0.26})
		_wisps = cubes(RISE, 90, shades(tone), {"shape": Vector3(33, 44, 96), "power": 0.8}, spot())
		_lamp = f.lamp(spot(0, 0, 70), tone, 0.0, 1.6)


	func _platform(n: Node3D) -> void:
		f.add(f.prism(Forge.octagon(30, 41, 8), -4, 0, 1.0, true), dark(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(30.5, 41.5, 8), Forge.octagon(26.5, 37.5, 7), -3, 2.2, 0.8), shell(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(31.4, 42.4, 8.3), Forge.octagon(30.6, 41.6, 8), -1.8, -0.4, 0.1), f.slot(0), Transform3D.IDENTITY, n, false)
		for s: float in [-1.0, 1.0]:
			stripes(n, 0, -2.0, s * 41.8, 36, 3.6, Basis(Vector3.RIGHT, Vector3(0, 0, 1), Vector3(0, -1, 0)))
			for z: float in [-26.0, 26.0]:
				put(n, f.box(5, 5, 9, 1.4), hazard(), s * 28.5, 1.5, z)
				put(n, f.box(1.4, 1.2, 6, 0.3), f.slot(0), s * 27.6, 4.4, z, Basis.IDENTITY, false)


	func _arm(n: Node3D) -> void:
		put(n, f.box(64, 4.2, 3.0, 1.0), steel(), 0, 0, 0)
		put(n, f.box(50, 1.4, 3.4, 0.2), black(), 0, 0.2, 0)
		for x: float in [-30.0, 0.0, 30.0]: f.add(f.tube(3.0, 3.0, 4.4, 18), chrome(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(x, 0, 0) * S), n)


	func _post(n: Node3D) -> void:
		f.add(f.prism(Forge.ngon(6.4, 8, PI / 8), 0, 5, 1.2), shell(), Transform3D.IDENTITY, n)
		f.add(f.tube(3.6, 3.2, 9, 18), dark(), Transform3D(Basis.IDENTITY, Vector3(0, 8, 0) * S), n)
		f.add(ball(3.6, 18), f.glow(Color(1.0, 0.5, 0.08), 1.5), Transform3D(Basis.IDENTITY, Vector3(0, 13, 0) * S), n, false)
		for i in 3: put(n, f.box(0.7, 6, 0.7), dark(), cos(i * TAU / 3) * 3.7, 13, sin(i * TAU / 3) * 3.7)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 1.7, 2.0))
		var open := swell(t, 0.05, 0.34, 1.55, 1.85)
		_pit.pose(open)
		var rise := land(t, 0.40, 0.98, 0.6) * (1.0 - smoothstep(1.22, 1.56, t))
		var y := lerpf(-60.0, UP, rise)
		if t > 1.22: y = lerpf(0.6, UP, rise)
		_deck.visible = open > 0.02 and t > 0.2
		_deck.position = spot(0, 0, y)
		# Tijera: dos pisos a cada lado.
		var span_ := (y + 58.0) / 2.0
		var lean := asin(clampf(span_ / 64.0, 0.03, 0.97))
		for i in 8:
			var floor_ := i / 4
			var side := -1.0 if (i / 2) % 2 == 0 else 1.0
			var way := -1.0 if i % 2 == 0 else 1.0
			var b := Basis(Vector3.UP, PI / 2) * Basis(Vector3.BACK, lean * way)
			_arms[i].transform = Transform3D(b, spot(side * (22.0 + (1.8 if i % 2 == 0 else -1.8)), 0, -60.0 + span_ * (floor_ + 0.5) ))
			_arms[i].visible = _deck.visible
		for i in 2:
			var s := -1.0 if i == 0 else 1.0
			var a := spot(s * 10, 22, -62)
			var b := spot(s * 10, 4, y - 4)
			stretch(_pistons[i][0], a, a.lerp(b, 0.55))
			stretch(_pistons[i][1], a.lerp(b, 0.5), b)
			for q: MeshInstance3D in _pistons[i]: q.visible = _deck.visible
		var tilt := 0.52 * swell(t, 0.55, 0.9, 1.15, 1.35)
		_card.visible = t > 0.25
		_card.transform = Transform3D(toward(tilt) * Basis(Vector3.UP, -PI / 2.0 * smoothstep(1.18, 1.46, t) if _lying else 0.0), spot(0, 0, y + 2.6 + 20 * sin(tilt)))
		tune(_card, {"still": 1.0, "dim": lerpf(lerpf(0.55, 1.0, smoothstep(-30, 30, y)), f.shade(), smoothstep(1.30, FREE, t)), "edge": tone})
		for i in 4:
			var up := land(t, 0.02 + 0.03 * i, 0.22 + 0.03 * i) * (1.0 - smoothstep(1.7, 1.95, t))
			_posts[i].position.y = lerpf(-20.0, 0.0, up) * S
			_posts[i].visible = up > 0.01
			var beat := pow(0.5 + 0.5 * sin(t * 16.0 + i * PI), 3.0)
			_beacons[i].position = _posts[i].position + Vector3(0, 13, 0) * S
			Forge.dial(_beacons[i], (0.35 + 0.75 * beat) * up)
		Forge.dial(_edge, 1.7 * open)
		_leds.set_shader_parameter("power", 1.1 + 0.9 * rise)
		tune(_steam, {"t": t - 0.3})
		tune(_wisps, {"t": t, "on": swell(t, 0.8, 1.0, 1.3, 1.5)})
		_lamp.light_energy = 0.30 * rise


## Carrusel (Sangan, Witch of the Black Forest, Thunder Dragon, Senju, Sonic Bird, Magician of Faith,
## Mask of Darkness, Big Eye...): las cartas salen del deck (o del cementerio), giran en un tambor de
## metal y la elegida se adelanta y va a la mano. Sin elegida (Yado Karu, Penguin Knight...) solo baraja:
## giran y vuelven por donde vinieron.
class Carousel extends Kit:
	const FREE := 1.95                 # la elegida llega a la mano
	const BACK := 1.75                 # sin elegida: todas han vuelto
	const RESTS := 2.1
	const ENDS := 2.3
	const MANY := 12
	const W := 84.0
	var _cards := []
	var _drum: Node3D
	var _roof: Node3D
	var _leds: ShaderMaterial
	var _pick := 2                     # la que se elige; -1, ninguna
	var _glow: MeshInstance3D
	var _lamp: OmniLight3D
	var _wisps: MultiMeshInstance3D
	var _deck: Vector2
	var _goal: Vector2
	var _trail: MeshInstance3D
	var _gate: Node3D
	var _frame: MeshInstance3D


	func _init(forge: Forge, place: Vector2, textures: Array, back: Texture2D, deck: Vector2, goal: Vector2, picks: bool) -> void:
		super(forge, place, GILT)
		_deck = deck
		_goal = goal
		if not picks: _pick = -1
		_leds = f.lamp_paint(Digital.CYAN, 1.5)
		_drum = f.model(["k23 drum"], _build_drum, Transform3D.IDENTITY, null, [_leds])
		_gate = f.model(["k23 gate"], _build_gate, Transform3D(Basis.IDENTITY, Forge.place(deck.x, deck.y)), null, [_leds])
		for i in MANY: _cards.append(flying(textures[i % textures.size()], back, Vector2(40, 57.6)))
		_frame = f.add(f.frame(Forge.octagon(24, 33, 4), Forge.octagon(22, 31, 3.6), -0.6, 0.6, 0.2), f.ray_paint(GILT), Transform3D.IDENTITY, null, false)
		_glow = f.halo(Vector3.ZERO, 130, GILT, 0.0)
		_wisps = cubes(RISE, 80, shades(Digital.CYAN), {"shape": Vector3(60, 60, 80), "power": 0.7}, spot(0, 0, 6))
		_trail = trail(arc(spot(0, 78, 40), Forge.place(goal.x, goal.y, 30), 20), 3.0, GILT, 0.6)
		_lamp = f.lamp(spot(0, 60, 90), GILT, 0.0, 1.8)


	func _build_drum(n: Node3D) -> void:
		f.add(f.prism(Forge.ngon(W + 6, 36), 0, 6, 1.6), dark(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(W + 9, 36), Forge.ngon(W - 1, 36), 0, 9, 1.8), shell(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(W - 6, 36), Forge.ngon(W - 8.4, 36), 5, 7, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		f.add(f.frame(Forge.ngon(46, 24), Forge.ngon(40, 24), 5, 9, 1), steel(), Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.ngon(30, 12), 5, 14, 3), shell(), Transform3D.IDENTITY, n)
		f.add(f.tube(15, 12, 30, 28), black(), Transform3D(Basis.IDENTITY, Vector3(0, 28, 0) * S), n)
		for y: float in [20.0, 28.0, 36.0]: f.add(f.ring(14.4, 1.0, 36), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, y, 0) * S), n, false)
		f.add(f.prism(Forge.ngon(18, 12), 42, 50, 3), shell(), Transform3D.IDENTITY, n)
		f.add(ball(7, 24), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 52, 0) * S), n, false)
		for i in MANY:
			var a := (i + 0.5) * TAU / MANY
			var way := Vector3(cos(a), 0, sin(a))
			put(n, f.box(34, 2.4, 3.6, 0.8), steel(), way.x * 60, 7.0, way.z * 60, Basis(Vector3.UP, -a))
			put(n, f.box(7, 5, 11, 1.4), hazard() if i % 3 == 0 else shell(), way.x * (W + 5), 8.6, way.z * (W + 5), Basis(Vector3.UP, -a))
			var b := i * TAU / MANY
			# Pinza que sujeta el pie de cada carta.
			put(n, f.box(5, 7, 20, 1.2), dark(), cos(b) * (W - 3), 9, sin(b) * (W - 3), Basis(Vector3.UP, -b))
			put(n, f.box(1.2, 2.0, 14, 0.3), f.slot(0), cos(b) * (W + 0.2), 11.6, sin(b) * (W + 0.2), Basis(Vector3.UP, -b), false)


	func _build_gate(n: Node3D) -> void:
		f.add(f.frame(Forge.octagon(35, 46, 8), Forge.octagon(29, 40, 6), 0, 14, 2.0), shell(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(30.4, 41.4, 6.4), Forge.octagon(29.2, 40.2, 6), 12.6, 14.6, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		for s: float in [-1.0, 1.0]:
			for z: float in [-30.0, 30.0]: put(n, f.box(5, 4, 12, 1), hazard(), s * 33, 14, z)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 2.0, 2.3))
		var up := land(t, 0.02, 0.32, 0.5) * (1.0 - smoothstep(1.95, 2.25, t))
		var spin := 7.5 * (1.0 - pow(1.0 - clampf((t - 0.25) / 1.0, 0.0, 1.0), 2.2))
		var stop := PI / 2 - maxi(_pick, 0) * TAU / MANY
		var turn := stop + 7.5 - spin
		_drum.transform = Transform3D(Basis(Vector3.UP, -turn), spot(0, 0, lerpf(-60, 0, up)))
		_drum.visible = up > 0.01
		_gate.position.y = lerpf(-18, 0, up) * S
		_gate.visible = up > 0.01
		var out := smoothstep(1.32, 1.56, t) if _pick >= 0 else 0.0
		var leave := smoothstep(1.66, FREE, t) if _pick >= 0 else 0.0
		for i in MANY:
			var a := turn + i * TAU / MANY
			var way := Vector3(cos(a), 0, sin(a))
			var x := Vector3(-sin(a), 0, cos(a)) * -1.0
			var face_ := (way * 0.80 + Vector3.UP * 0.60).normalized()
			var foot := x.cross(face_).normalized()
			if foot.y > 0:
				x = -x
				foot = -foot
			var b := Basis(x, face_, foot)
			var at_ := spot() + (way * (W - 14) + Vector3(0, 34, 0)) * S
			var in_ := smoothstep(0.24 + i * 0.035, 0.52 + i * 0.035, t)
			if _pick < 0: in_ *= 1.0 - smoothstep(1.16 + i * 0.028, 1.42 + i * 0.028, t)
			var from := Transform3D(Basis(Vector3.BACK, PI), Forge.place(_deck.x, _deck.y, 26))
			var pose_ := Transform3D(b, at_)
			if in_ < 1.0:
				var q := from.basis.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), in_)
				pose_ = Transform3D(Basis(q), bow(from.origin, at_, 46, in_))
			var c: Node3D = _cards[i]
			c.visible = in_ > 0.0 and up > 0.05
			var lit := lerpf(0.42, 0.95, 0.5 + 0.5 * way.z)
			if i == _pick:
				var hold := Transform3D(toward(0.86).scaled(Vector3.ONE * 1.32), spot(0, 66, 84))
				pose_ = pose_.interpolate_with(hold, out)
				pose_ = pose_.interpolate_with(Transform3D(toward(0.7), Forge.place(_goal.x, _goal.y, 40)), leave)
				lit = lerpf(lit, 1.0, out)
				_frame.transform = Transform3D(pose_.basis, pose_.origin + pose_.basis.y * 0.8 * S)
				_glow.position = pose_.origin - pose_.basis.y * 4 * S
				c.visible = c.visible and leave < 1.0
			else: lit *= 1.0 - 0.45 * out
			c.transform = pose_
			bright(c, 1.0, lit)
		Forge.dial(_frame, 2.0 * out * (1.0 - leave))
		Forge.dial(_glow, 0.55 * out * (1.0 - leave))
		tune(_wisps, {"t": t, "on": swell(t, 0.3, 0.6, 1.5, 1.8)})
		tune(_trail, {"head": leave * 1.4})
		Forge.dial(_trail, 1.2 * swell(t, 1.68, 1.76, 1.95, 2.1) if _pick >= 0 else 0.0)
		_leds.set_shader_parameter("power", 1.5 * up)
		_lamp.light_energy = 0.12 * up + 0.22 * out


## Catapulta de portaaviones (Hane-Hane, Wall of Illusion, Crass Clown): dos railes, un
## carro que engancha la carta y la lanza de vuelta a la mano de su dueño.
class Catapult extends Kit:
	const HOLD := 0.60                 # la carta ya esta enganchada; espera al motor
	const FREE := 1.28
	const ENDS := 2.0
	const LONG := 206.0
	var _card: Node3D
	var _track: Node3D
	var _shuttle: Node3D
	var _shield: Node3D
	var _marks := []
	var _leds: ShaderMaterial
	var _hot: ShaderMaterial
	var _steam: MultiMeshInstance3D
	var _jet: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _trails := []
	var _lamp: OmniLight3D
	var _roll: float


	func _init(forge: Forge, place: Vector2, texture: Texture2D, back: Texture2D, roll: float) -> void:
		super(forge, place, Color(1.0, 0.62, 0.18))
		_roll = roll
		_leds = f.lamp_paint(tone, 1.5)
		_hot = f.lamp_paint(Color(1.0, 0.35, 0.08), 0.0)
		_track = f.model(["k23 track"], _build_track, Transform3D(Basis.IDENTITY, spot()), null, [_leds])
		_shuttle = f.model(["k23 shuttle"], _build_shuttle, Transform3D.IDENTITY, null, [_leds])
		_shield = f.model(["k23 deflector"], _build_shield, Transform3D.IDENTITY, null, [_leds, _hot])
		for i in 9:
			var m := f.add(sheet([[-9, -3], [0, 4], [9, -3], [9, 0.6], [0, 7.6], [-9, 0.6]], 0.8, 0.2), f.ray_paint(tone), Transform3D(Basis.IDENTITY, spot(0, 30 - i * 22.0, 3.0)), null, false)
			_marks.append(m)
		_card = flying(texture, back)
		_steam = smoke(60, spot(0, 30, 2), {"tone": Color(0.70, 0.74, 0.84), "until": 0.5, "life": 0.7, "climb": 40.0, "drift": 60.0, "size": 34.0, "power": 0.30})
		_jet = smoke(40, spot(0, -90, 2), {"tone": Color(0.62, 0.68, 0.8), "ring": 14.0, "until": 0.4, "life": 0.7, "climb": 24.0, "drift": 34.0, "size": 24.0, "power": 0.22})
		_spark = sparks(110, spot(), {"tone": AMBER, "until": 0.16, "life": 0.45, "way": Vector3(0, 0.35, 1.0), "spread": 0.35, "reach": 110.0, "wide": 0.5})
		for s: float in [-17.0, 0.0, 17.0]:
			var a := spot(s, 20, 8)
			var b := spot(s * 0.8, -248, 60)
			_trails.append(trail(range(41).map(func(i): return a.lerp(b, i / 40.0)), 2.4 if s != 0.0 else 6.0, tone, 0.55))
		_lamp = f.lamp(spot(0, 0, 40), tone, 0.0, 1.8)


	func _build_track(n: Node3D) -> void:
		var middle := 38.0 - LONG / 2.0
		put(n, f.box(20, 1.2, LONG, 2), black(), 0, 0.6, middle)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(5.4, 5.0, LONG, 1.2), steel(), s * 14, 2.0, middle)
			put(n, f.box(2.2, 1.6, LONG - 4, 0.4), chrome(), s * 14, 5.0, middle)
			put(n, f.box(1.0, 1.0, LONG - 14, 0.2), f.slot(0), s * 10.4, 2.4, middle, Basis.IDENTITY, false)
			for k in 8:
				put(n, f.box(8.5, 3.2, 6.0, 1.2), shell(), s * 18.6, 1.6, 30.0 - k * 26.4)
				stud(Vector3(s * 20.4, 3.1, 30.0 - k * 26.4) * S, 1.3, n)
		for z: float in [40.0, 38.0 - LONG]:
			put(n, f.box(46, 7, 9, 2.4), shell(), 0, 2.6, z)
			put(n, f.box(26, 1.0, 3.4, 0.4), hazard(), 0, 6.3, z)


	func _build_shuttle(n: Node3D) -> void:
		put(n, f.box(38, 5, 13, 2), shell(), 0, 0, 0)
		put(n, f.box(24, 1.2, 4, 0.6), f.slot(0), 0, 2.9, 0, Basis.IDENTITY, false)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(6, 9, 8, 1.4), hazard(), s * 22, 2.4, -3)
			put(n, sheet([[-3, -3], [3, -3], [3, 5], [-1, 9], [-3, 6]], 7, 0.8), chrome(), s * 22, 5, -3, Basis(Vector3.UP, PI if s > 0 else 0.0) * UPRIGHT)
			f.add(f.tube(3.4, 3.4, 4.6, 18), dark(), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * 14, -1, 4) * S), n)


	func _build_shield(n: Node3D) -> void:
		# Bisagra en el origen; la placa sube hacia +Y mirando a -Z.
		f.rod(Vector3(-36, 0, 0) * S, Vector3(36, 0, 0) * S, 2.4, dark(), n)
		for i in 3:
			var x := (i - 1) * 24.6
			put(n, sheet([[-11.4, 1], [11.4, 1], [11.4, 34], [8.4, 38], [-8.4, 38], [-11.4, 34]], 3.2, 0.9), shell(), x, 0, 0, UPRIGHT)
			for k in 4: put(n, sheet([[-8.6, 0], [8.6, 0], [8.6, 2.6], [-8.6, 2.6]], 3.8, 0.4), f.slot(1), x, 6 + k * 7.4, 0, UPRIGHT, false)
		for s: float in [-1.0, 1.0]:
			f.rod(Vector3(s * 24, 24, 2) * S, Vector3(s * 24, 0, 24) * S, 1.8, chrome(), n)
			put(n, f.box(7, 4, 7, 1), dark(), s * 24, 0.5, 24)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.18, 1.7, 2.0))
		var show_ := land(t, 0.02, 0.30, 0.4) * (1.0 - smoothstep(1.62, 1.9, t))
		_track.position = spot(0, 0, lerpf(-9.0, 0.0, show_))
		_track.visible = show_ > 0.01
		var fly_ := pow(clampf((t - 0.92) / 0.36, 0.0, 1.0), 2.0)
		var grab := land(t, 0.42, 0.56)
		var pull := smoothstep(0.62, 0.86, t) * (1.0 if t < 0.92 else 0.0)
		var run_ := minf(fly_, 0.80)
		var z := lerpf(34.0, 28.0, grab) + 4.0 * pull - run_ / 0.80 * 176.0
		_shuttle.position = spot(0, z, lerpf(-6.0, 6.0, show_))
		_shuttle.visible = show_ > 0.01
		var stand := land(t, 0.36, 0.58, 0.8) * (1.0 - smoothstep(1.45, 1.68, t))
		_shield.transform = Transform3D(Basis(Vector3.RIGHT, lerpf(1.5, 0.75, stand)), spot(0, 52, 5.0))
		_shield.visible = stand > 0.01
		_hot.set_shader_parameter("power", 0.25 + 1.2 * swell(t, 0.80, 0.95, 1.15, 1.6))
		for i in _marks.size():
			var run := fposmod(t * 2.6 - i * 0.11, 1.0)
			Forge.dial(_marks[i], (1.8 * pow(1.0 - run, 2.0) + 0.25) * swell(t, 0.3, 0.45, 1.25, 1.5))
		_leds.set_shader_parameter("power", 1.0 + 1.2 * grab)
		var nose := 0.16 * grab + 0.34 * pull
		var up := 8.0 * grab
		var at_ := spot(0, z - 28.0, up)
		if fly_ > 0.80:
			var u := (fly_ - 0.80) / 0.20
			at_ = spot(0, -176, 8).lerp(spot(0, -236, 66), u)
			nose = lerpf(nose, 0.75, u)
		elif t > 0.5: at_ = _shuttle.position + Vector3(0, 3 + 36 * sin(nose), -39) * S
		else: at_ = spot(0, lerpf(0.0, 3.0, grab), 0.6 + 7.0 * show_ + up)
		_card.transform = Transform3D((Basis(Vector3.RIGHT, -nose) if fly_ < 0.8 else toward(0.5)) * Basis(Vector3.UP, -_roll), at_)
		_card.visible = fly_ < 1.0
		bright(_card, 1.0, lerpf(f.shade(), 1.0, grab))
		tune(_steam, {"t": t - 0.66})
		tune(_jet, {"t": t - 0.95})
		_spark.position = _shuttle.position + Vector3(0, 2, 8) * S
		tune(_spark, {"t": t - 0.93})
		for i in _trails.size():
			tune(_trails[i], {"head": fly_ * 1.35 + 0.02})
			Forge.dial(_trails[i], (1.1 if i != 1 else 0.7) * swell(t, 0.95, 1.05, 1.28, 1.6))
		_lamp.position = _shuttle.position + Vector3(0, 40, 0) * S
		_lamp.light_energy = 0.12 * grab + 0.35 * swell(t, 0.9, 1.0, 1.2, 1.5)


## Trituradora (Needle Worm, White Magical Hat, Hiro's Shadow Scout): las cartas que
## se descartan entran de una en una entre dos rodillos dentados y salen en tiras hacia el cementerio.
class Shredder extends Kit:
	const FIRST := 0.34                # hora a la que ya puede tragar
	const EACH := 0.24                 # entre una carta y la siguiente
	const LAST := 1.25                 # lo que tarda en irse despues de la ultima
	var _body: Node3D
	var _rolls := []
	var _leds: ShaderMaterial
	var _lights := []
	var _eaten := []                   # {start, from, card, strips, paint, bits}
	var _last := FIRST
	var _tomb: Vector2
	var _spark: MultiMeshInstance3D
	var _lamp: OmniLight3D
	var _dust: MultiMeshInstance3D


	func _init(forge: Forge, place: Vector2, tomb: Vector2) -> void:
		super(forge, place, Color(1.0, 0.25, 0.12))
		_tomb = tomb
		_leds = f.lamp_paint(tone, 1.4)
		_body = f.model(["k23 shredder"], _build, Transform3D.IDENTITY, null, [_leds])
		for i in 2: _rolls.append(f.model(["k23 roller"], _roller))
		for i in 5: _lights.append(f.add(f.box(8, 1.4, 4.4, 1.2), f.lamp_paint(tone, 0.3), Transform3D.IDENTITY, null, false))
		_spark = sparks(90, spot(0, 0, 46), {"tone": AMBER, "loops": true, "until": 1.3, "life": 0.35, "reach": 60.0, "spread": 0.8, "wide": 0.45})
		_dust = smoke(22, spot(0, 44, 6), {"tone": Color(0.5, 0.5, 0.55), "loops": true, "until": 1.4, "life": 0.6, "ring": 18.0, "climb": 18.0, "drift": 22.0, "size": 18.0, "power": 0.2})
		_lamp = f.lamp(spot(0, 20, 70), tone, 0.0, 1.5)


	## Entra otra carta a esa hora, desde `from` (mazo o mano).
	func feed(texture: Texture2D, back: Texture2D, from: Vector3, start: float) -> void:
		var one := {"start": start, "from": from, "card": flying(texture, back), "strips": []}
		one["paint"] = f.paint(SLICE, {"art": texture, "cuts": PackedVector3Array([Vector3(1, 0, 999), Vector3(1, 0, 999), Vector3(1, 0, 999)]), "dim": 0.9})
		for k in 8:
			var a := -25.0 + k * 6.25
			var hub := f.hub()
			piece(PackedVector2Array([Vector2(a + 0.35, -36), Vector2(a + 5.9, -36), Vector2(a + 5.9, 36), Vector2(a + 0.35, 36)]), one["paint"], hub)
			one["strips"].append(hub)
		one["bits"] = shred(texture, at + Vector2(0, 74), 0.0, _tomb, {"melt": 0.25, "trip": 0.5, "arch": 26.0})
		_eaten.append(one)
		_last = start


	func _build(n: Node3D) -> void:
		var rim := Forge.octagon(50, 34, 9)
		var mouth := Forge.octagon(36, 21, 3)
		f.add(f.frame(rim, mouth, 0, 38, 3.4), shell(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(53, 37, 10), Forge.octagon(49, 33, 9), 0, 8, 1.6), dark(), Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.octagon(36, 21, 3), 0, 3), rubber(), Transform3D.IDENTITY, n)
		# Tolva inclinada hacia los rodillos.
		f.add(f.frame(Forge.octagon(38, 23, 4), Forge.octagon(35.4, 20.4, 3), 34, 41, 1.0), chrome(), Transform3D.IDENTITY, n)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(5, 20, 34, 1.4), black(), s * 50.4, 21, 0)
			put(n, f.box(1.2, 3, 24, 0.4), f.slot(0), s * 53.2, 26, 0, Basis.IDENTITY, false)
			f.add(f.tube(10.5, 10.5, 5, 26), steel(), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * 53, 27, 11) * S), n)
			f.add(f.tube(10.5, 10.5, 5, 26), steel(), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * 53, 27, -11) * S), n)
			for z: float in [-27.0, 27.0]: stud(Vector3(s * 43, 37.4, z) * S, 1.8, n)
		stripes(n, 0, 38.2, -28, 58, 7, Basis.IDENTITY)
		# Salida delantera.
		put(n, f.box(66, 16, 6, 2), dark(), 0, 12, 34)
		put(n, f.box(56, 9, 2, 1), rubber(), 0, 9, 37.4)
		put(n, sheet([[-31, 0], [31, 0], [36, -26], [-36, -26]], 1.6, 0.4), steel(), 0, 7, 37, Basis(Vector3.RIGHT, 0.22))


	func _roller(n: Node3D) -> void:
		var side := Basis(Vector3.BACK, PI / 2)
		f.add(f.tube(6.0, 6.0, 70, 24), dark(), Transform3D(side, Vector3.ZERO), n)
		for k in 11:
			var star := PackedVector2Array()
			for i in 8:
				var a := i * TAU / 8 + k * 0.20
				star.append(Vector2.from_angle(a) * 8.6)
				star.append(Vector2.from_angle(a + 0.16) * 13.4)
				star.append(Vector2.from_angle(a + 0.42) * 8.6)
			f.add(f.prism(star, -1.8, 1.8, 0.5, true), chrome() if k % 2 == 0 else steel(), Transform3D(side, Vector3(-32.5 + k * 6.5, 0, 0) * S), n)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.18, _last + 0.95, _last + LAST))
		var up := land(t, 0.02, 0.30, 0.4) * (1.0 - smoothstep(_last + 0.85, _last + 1.15, t))
		_body.position = spot(0, 0, lerpf(-46, 0, up))
		_body.visible = up > 0.01
		for i in 2:
			var s := -1.0 if i == 0 else 1.0
			_rolls[i].transform = Transform3D(Basis(Vector3.RIGHT, s * t * 9.0), spot(1.6 * s, s * 11.4, lerpf(-20, 27, up)))
			_rolls[i].visible = up > 0.05
		for i in _eaten.size():
			var one: Dictionary = _eaten[i]
			var start: float = one["start"]
			var u := clampf((t - start) / 0.34, 0.0, 1.0)
			var sink := clampf((t - start - 0.34) / 0.26, 0.0, 1.0)
			var c: Node3D = one["card"]
			var dive := Basis(Vector3.RIGHT, 1.32 * smoothstep(0.35, 1.0, u))
			c.transform = Transform3D(dive * Basis(Vector3.BACK, PI * (1.0 - smoothstep(0.1, 0.75, u))), bow(one["from"], spot(0, 0, 82), 34, u * u * (3.0 - 2.0 * u)) - Vector3(0, 74, 0) * S * sink)
			c.visible = u > 0.0 and sink < 1.0
			bright(c, 1.0, 0.95)
			var done := clampf((t - start - 0.44) / 0.5, 0.0, 1.0)
			var melt := clampf((t - start - 0.72) / 0.25, 0.0, 1.0)
			for k in 8:
				var hub: Node3D = one["strips"][k]
				var j := fposmod(k * 0.618 + i * 0.37, 1.0)
				var slide := clampf(done * (1.15 + 0.35 * j), 0.0, 1.4)
				hub.transform = Transform3D(Basis(Vector3.UP, (j - 0.5) * 0.7 * slide) * Basis(Vector3.RIGHT, lerpf(0.4, 0.05, slide)) * Basis(Vector3.BACK, (j - 0.5) * 1.1 * slide), spot((j - 0.5) * 16 * slide, 8.0 + 66.0 * slide, lerpf(14, 3.0 + 3 * j, minf(slide, 1.0))))
				hub.visible = done > 0.02 and melt < 1.0
			one["paint"].set_shader_parameter("gone", melt)
			tune(one["bits"], {"t": t - start - 0.72})
			one["bits"].visible = t > start + 0.72
		for i in 5:
			var l: MeshInstance3D = _lights[i]
			l.position = spot(-26 + i * 13.0, 28, 38.4) - Vector3(0, lerpf(46, 0, up), 0) * S
			l.visible = up > 0.01
			l.material_override.set_shader_parameter("power", 2.0 if i < _eaten.size() and t > float(_eaten[i]["start"]) + 0.36 else 0.16)
		tune(_spark, {"t": t - 0.68, "until": _last})
		tune(_dust, {"t": t - 0.75, "until": _last + 0.1})
		_leds.set_shader_parameter("power", 1.2 + 0.5 * sin(t * 40.0))
		_lamp.light_energy = 0.22 * up


## Plataforma giratoria (Invader of the Throne, Mushroom Man #2): un disco con engranajes
## sale entre los dos campos y cambia de lado a los monstruos. Si no estan en la misma columna, resbalan hasta el disco y despues a su casilla.
class Turntable extends Kit:
	const FREE := 1.60
	const ENDS := 2.05
	const RR := 104.0
	var _disc: Node3D
	var _base: Node3D
	var _gears := []
	var _cards := []
	var _leds: ShaderMaterial
	var _arcs := []
	var _lamp: OmniLight3D
	var _steam: MultiMeshInstance3D
	var _core: MeshInstance3D


	func _init(forge: Forge, place: Vector2, cards: Array) -> void:
		super(forge, place, Digital.CYAN)
		_leds = f.lamp_paint(tone, 1.5)
		_base = f.model(["k23 base"], _build_base, Transform3D.IDENTITY, null, [_leds])
		_disc = f.model(["k23 disc"], _build_disc, Transform3D.IDENTITY, null, [_leds])
		for i in 2: _gears.append(f.model(["k23 pinion"], _build_pinion, Transform3D.IDENTITY, null, [_leds]))
		# {texture, at, to, roll}
		for one: Dictionary in cards: _cards.append([lie(one["texture"], one["at"], one["roll"]), one])
		for i in 4:
			var pts := []
			for k in 33:
				var a := lerpf(0.0, 1.25, k / 32.0) + i * PI / 2
				pts.append(Vector3(cos(a) * (RR - 5), 16, sin(a) * (RR - 5)) * S)
			_arcs.append(trail(pts, 2.6, tone.lerp(Color.WHITE, 0.2), 0.9))
		_steam = smoke(54, spot(0, 0, 2), {"tone": Color(0.55, 0.62, 0.74), "ring": 104.0, "until": 0.35, "life": 0.7, "climb": 14.0, "drift": 26.0, "size": 24.0, "power": 0.24})
		_core = f.halo(spot(0, 0, 22), 90, tone, 0.0)
		_lamp = f.lamp(spot(0, 0, 70), tone, 0.0, 2.2)


	func _gear(radius: float, teeth: int, deep: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		var step := TAU / teeth
		for i in teeth:
			var a := i * step
			out.append(Vector2.from_angle(a) * (radius - deep))
			out.append(Vector2.from_angle(a + step * 0.45) * (radius - deep))
			out.append(Vector2.from_angle(a + step * 0.55) * radius)
			out.append(Vector2.from_angle(a + step * 0.90) * radius)
		return out


	func _build_base(n: Node3D) -> void:
		f.add(f.frame(Forge.ngon(RR + 13, 40), Forge.ngon(RR + 7, 40), 0, 6, 1.6), dark(), Transform3D.IDENTITY, n)
		for i in 8:
			var a := (i + 0.5) * TAU / 8
			if absf(sin(a)) < 0.3: continue
			put(n, f.box(12, 8, 30, 3), shell(), cos(a) * (RR + 11), 4, sin(a) * (RR + 11), Basis(Vector3.UP, -a))
			put(n, f.box(2, 1.2, 20, 0.6), f.slot(0), cos(a) * (RR + 11), 8.4, sin(a) * (RR + 11), Basis(Vector3.UP, -a), false)


	func _build_disc(n: Node3D) -> void:
		f.add(f.prism(_gear(RR + 5, 60, 5), 0, 5, 1.0), steel(), Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.ngon(RR - 6, 48), 4, 8, 1.4), dark(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(RR - 4, 48), Forge.ngon(RR - 11, 48), 4, 10, 1.6), shell(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(RR - 12.4, 48), Forge.ngon(RR - 14, 48), 7, 9, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		for s: float in [-1.0, 1.0]:
			f.add(f.frame(Forge.octagon(32, 41, 8), Forge.octagon(27, 37.6, 6), 7, 11.4, 1.2), shell(), Transform3D(Basis.IDENTITY, Vector3(0, 0, s * 49) * S), n)
			f.add(f.frame(Forge.octagon(33.6, 42.6, 8.6), Forge.octagon(32.4, 41.4, 8.2), 7, 9.4, 0.2), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 0, s * 49) * S), n, false)
			for x: float in [-1.0, 1.0]:
				put(n, f.box(7, 4, 13, 1.6), hazard(), x * 30, 12, s * 49)
				# Rejillas y tapas a los lados.
				put(n, f.box(24, 3, 30, 5), steel(), x * 62, 9, s * 24, Basis(Vector3.UP, x * s * 0.35))
				for k in 4: put(n, f.box(16, 1.2, 2.4, 0.6), black(), x * 62 + (k - 1.5) * x * s * 2.0, 11, s * (14 + k * 6.5), Basis(Vector3.UP, x * s * 0.35))
				stud(Vector3(x * 74, 8, s * 44) * S, 2.4, n)
			put(n, f.box(34, 5, 14, 5), shell(), s * 72, 10, 0)
			put(n, sheet([[-7, -4], [0, 4], [7, -4], [7, -0.5], [0, 7.5], [-7, -0.5]], 1.4, 0.3), f.slot(0), s * 72, 13, 0, Basis(Vector3.UP, 0.0 if s > 0 else PI), false)


	func _build_pinion(n: Node3D) -> void:
		f.add(f.prism(_gear(19, 11, 5), 0, 9, 1.2), chrome(), Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.ngon(9, 6), 8, 14, 1.6), dark(), Transform3D.IDENTITY, n)
		f.add(ball(3.6, 16), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 14, 0) * S), n, false)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 1.75, 2.05))
		var up := land(t, 0.04, 0.36, 0.3) * (1.0 - smoothstep(1.62, 1.92, t))
		var y := lerpf(-20.0, 0.0, up)
		var turn := PI * smoothstep(0.50, 1.34, t)
		_base.position = spot(0, 0, y)
		_base.visible = up > 0.01
		_disc.transform = Transform3D(Basis(Vector3.UP, turn), spot(0, 0, y + 1))
		_disc.visible = up > 0.01
		for i in 2:
			var s := -1.0 if i == 0 else 1.0
			_gears[i].transform = Transform3D(Basis(Vector3.UP, -turn * 60.0 / 11.0 + 0.2), spot(s * (RR + 18.5), 0, y))
			_gears[i].visible = up > 0.01
		for pair: Array in _cards:
			var one: Dictionary = pair[1]
			var c: MeshInstance3D = pair[0]
			var b := Basis(Vector3.UP, turn)
			var slot := b * Vector3(0, 0, 52.0 if one["at"].y > at.y else -52.0)
			var place := Vector2(slot.x, slot.z) + at
			place = (one["at"] as Vector2).lerp(place, smoothstep(0.24, 0.46, t)).lerp(one["to"], smoothstep(1.36, 1.56, t))
			c.transform = Transform3D(b * Basis(Vector3.UP, -float(one["roll"])), Forge.place(place.x, place.y, maxf(maxf(y + 1, -8) + 9.4, 0.6)))
			tune(c, {"still": 1.0, "dim": lerpf(f.shade(), 1.0, up)})
		for i in 4:
			_arcs[i].transform = Transform3D(Basis(Vector3.UP, turn * 1.0 + PI), spot())
			tune(_arcs[i], {"head": 1.0})
			Forge.dial(_arcs[i], 1.0 * swell(t, 0.55, 0.75, 1.1, 1.32))
		_leds.set_shader_parameter("power", 1.0 + 1.0 * swell(t, 0.4, 0.6, 1.3, 1.5))
		tune(_steam, {"t": t - 0.08})
		Forge.dial(_core, 0.35 * swell(t, 0.4, 0.8, 1.0, 1.4))
		_lamp.light_energy = 0.16 * up
