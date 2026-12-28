extends RefCounted
## Cartas de Kaiba de la mano, el mazo y el cementerio (Pen de Kaiba, K31): el cruce de brazos de Exchange, el
## peine de Painful Choice, el dispensador de Upstart Goblin y la excavadora de Gravedigger Ghoul. Las otras
## siguen en duel_machines_trade_kaiba.gd y duel_machines_hand_kaiba.gd. Las monta duel_spell_exclusive_kaiba.gd.

const Kit := preload("res://scenes/duel/duel_magic_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Digital := preload("res://scenes/duel/duel_digital.gd")
const S := Forge.S


## Torre con dos brazos telescopicos: coge una carta de cada mano, gira media vuelta y las deja cambiadas.
class Exchange extends Kit:
	const FREE := 1.42                 # las dos cartas ya estan en la otra mano
	const LAID := 1.62                 # y aqui las dibuja la mesa: el motor las cambia de una en una
	const ENDS := 1.85
	const CUES := [[0.05, "equip"], [0.40, "cursor"], [0.56, "card_move"], [1.14, "card_move"]]
	const MINE := Color(0.25, 0.80, 1.0)
	const HIS := Color(1.0, 0.30, 0.22)
	const TALL := 54.0
	var _base: Node3D
	var _rotor: Node3D
	var _slides := []
	var _grips := []
	var _leds: ShaderMaterial
	var _sides := []
	var _cards := []
	var _arrows: Node3D
	var _trips := []                   # [de donde sale, donde cae] cada carta
	var _source: Array
	var _tails := []
	var _halo := []
	var _spark: MultiMeshInstance3D
	var _glow := []


	## `mine` y `his`: [textura, donde esta en su mano, donde cae en la otra], en el aire.
	func _init(forge: Forge, mine: Array, his: Array, from: Vector2) -> void:
		super(forge, Vector2(525, 300), Color(0.35, 0.85, 1.0))
		_source = frame_light(from, tone)
		_leds = f.lamp_paint(tone, 1.1)
		_sides = [f.lamp_paint(MINE, 1.2), f.lamp_paint(HIS, 1.2)]
		_base = f.model(["swap base"], _build_base, Transform3D(Basis.IDENTITY, spot()), null, [_leds])
		_rotor = f.hub(spot())
		f.model(["swap hub"], _build_hub, Transform3D.IDENTITY, _rotor, [_leds])
		for i in 2:
			var tint: Color = [MINE, HIS][i]
			var side := f.hub(Vector3.ZERO, _rotor)
			side.basis = Basis(Vector3.UP, 0.0 if i == 0 else PI)
			f.model(["swap arm"], _build_arm, Transform3D.IDENTITY, side, [_sides[i]])
			_slides.append(f.model(["swap slide"], _build_slide, Transform3D.IDENTITY, side, [_sides[i]]))
			_grips.append(f.model(["swap grip"], _build_grip, Transform3D.IDENTITY, null, [_sides[i]]))
			var info: Array = [mine, his][i]
			var c := flying(info[0], null, Vector2(54, 78))
			bright(c, 1.0, 0.95)
			_cards.append(c)
			_trips.append([info[1], info[2]])
			var pts := []
			for k in 50:
				var a := PI / 2 + i * PI - PI * k / 49.0
				pts.append(spot(cos(a) * 156, sin(a) * 156, TALL + 22))
			_tails.append(trail(pts, 2.4, tint, 0.45))
			_halo.append(f.halo(Vector3.ZERO, 150, tint, 0.0))
			_glow.append(f.lamp(Vector3.ZERO, tint, 0.0, 1.8))
		_arrows = f.hub(spot(0, 0, 1.0))
		for i in 2: f.add(_arrow_mesh(), f.ray_paint([MINE, HIS][i]), Transform3D(Basis(Vector3.UP, i * PI), Vector3.ZERO), _arrows, false)
		_spark = sparks(120, spot(0, 0, 40), {"until": 0.10, "life": 0.5, "reach": 90.0, "spread": 1.0, "tone": tone, "power": 1.4})
		key(0, 90, 220, 5.6)


	func _arrow_mesh() -> Mesh:
		var pts := PackedVector2Array()
		var back_ := []
		for k in 25:
			var a := lerpf(-0.25, 2.1, k / 24.0)
			pts.append(Vector2(cos(a), sin(a)) * 98)
			back_.append(Vector2(cos(a), sin(a)) * 90)
		pts.append(Vector2(cos(2.1), sin(2.1)) * 106)
		pts.append(Vector2(cos(2.34), sin(2.34)) * 94)
		pts.append(Vector2(cos(2.1), sin(2.1)) * 82)
		back_.reverse()
		for p: Vector2 in back_: pts.append(p)
		return f.prism(pts, 0, 0.8, 0.1, true)


	func _build_base(n: Node3D) -> void:
		f.add(f.prism(Forge.ngon(40, 8, PI / 8), 0, 9, 4.0, true), steel(), Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.ngon(30, 8, PI / 8), 8, 18, 4.0, true), shell(), Transform3D.IDENTITY, n)
		f.add(f.tube(17, 15, 24, 20), dark(), Transform3D(Basis.IDENTITY, Vector3(0, 28, 0) * S), n)
		f.add(f.ring(34, 0.9, 40), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 9.4, 0) * S), n, false)
		for i in 8:
			var a := i * PI / 4
			put(n, f.box(10, 13, 9, 2.4), dark(), cos(a) * 37, 6, sin(a) * 37, Basis(Vector3.UP, -a))
			stud(Vector3(cos(a + PI / 8) * 35, 8.6, sin(a + PI / 8) * 35) * S, 2.0, n)


	func _build_hub(n: Node3D) -> void:
		f.add(f.prism(Forge.ngon(24, 12), TALL - 13, TALL + 10, 5.0, true), shell(), Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.ngon(15, 12), TALL + 9, TALL + 18, 4.0, true), steel(), Transform3D.IDENTITY, n)
		f.add(f.ring(19.4, 1.1, 40), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, TALL + 10.6, 0) * S), n, false)
		f.add(ball(6.4, 20), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, TALL + 18, 0) * S), n, false)


	## Brazo hacia +Z: caja con costillas y la corredera dentro.
	func _build_arm(n: Node3D) -> void:
		put(n, f.box(22, 15, 74, 4), shell(), 0, TALL, 54)
		put(n, f.box(13, 3, 66, 1), dark(), 0, TALL + 7.6, 54)
		put(n, f.box(4, 1.4, 60, 0.4), f.slot(0), 0, TALL + 9.4, 54, Basis.IDENTITY, false)
		for i in 4: put(n, f.box(25, 18, 5, 2), steel(), 0, TALL, 26 + i * 20)
		for s: float in [-1.0, 1.0]: f.rod(Vector3(s * 15, TALL - 2, 14) * S, Vector3(s * 15, TALL - 2, 86) * S, 2.6, chrome(), n)


	func _build_slide(n: Node3D) -> void:
		put(n, f.box(14, 9, 80, 2.4), chrome(), 0, TALL, 44)
		for i in 6: put(n, f.box(14.6, 3, 4, 0.5), dark(), 0, TALL + 3.4, 26 + i * 10)
		put(n, f.box(24, 16, 12, 4), steel(), 0, TALL, 86)


	## Marco en C que sujeta la carta por los lados; su centro es el de la carta y mira como ella.
	func _build_grip(n: Node3D) -> void:
		for s: float in [-1.0, 1.0]:
			put(n, f.box(8, 9, 46, 3), shell(), s * 32, 0, 0)
			put(n, f.box(7, 4, 12, 1.4), dark(), s * 27.6, 3.6, -14)
			put(n, f.box(7, 4, 12, 1.4), dark(), s * 27.6, 3.6, 14)
			put(n, f.box(1.6, 1.4, 38, 0.4), f.slot(0), s * 33, 5.2, 0, Basis.IDENTITY, false)
			f.rod(Vector3(s * 32, -4, 0) * S, Vector3(0, -12, 0) * S, 3.4, chrome(), n)
		f.add(ball(6.4, 18), dark(), Transform3D(Basis.IDENTITY, Vector3(0, -12, 0) * S), n)


	func pose(t: float) -> void:
		var up := land(t, 0.0, 0.24, 0.4) * (1.0 - smoothstep(1.5, 1.8, t))
		power(swell(t, 0.0, 0.2, 1.55, 1.85))
		dial_frame(_source, swell(t, 0.0, 0.1, 0.5, 0.9))
		var drop := lerpf(-90, 0, up)
		_base.position = spot(0, 0, drop)
		_rotor.position = spot(0, 0, drop)
		_base.visible = up > 0.01
		_rotor.visible = up > 0.01
		var reach := smoothstep(0.16, 0.36, t) * (1.0 - smoothstep(1.34, 1.55, t))
		var turn := PI * smoothstep(0.56, 1.04, t)
		_rotor.basis = Basis(Vector3.UP, turn)
		for i in 2:
			_slides[i].position = Vector3(0, 0, lerpf(0, 52, reach)) * S
			var a := PI / 2 + i * PI - turn
			var r := 97.0 + lerpf(0, 52, reach)
			var end := spot(cos(a) * r, sin(a) * r, TALL + 16 + drop)
			var lean := Basis(Vector3.RIGHT, 0.50)
			var hold := smoothstep(0.38, 0.48, t) * (1.0 - smoothstep(1.12, 1.20, t))
			_grips[i].transform = Transform3D(lean, end)
			_grips[i].visible = up > 0.3
			var from: Vector3 = _trips[i][0]
			var to: Vector3 = _trips[i][1]
			var seat := end + lean * Vector3(0, 6, 0) * S
			var c: Node3D = _cards[i]
			var come := smoothstep(0.06, 0.44, t)
			var leave := smoothstep(1.14, FREE, t)
			c.position = from.lerp(seat, come).lerp(to, leave) + Vector3(0, 26 * sin(come * PI) + 30 * sin(leave * PI), 0) * S
			c.basis = lean
			c.visible = t < LAID
			var go := smoothstep(0.56, 1.04, t)
			tune(_tails[i], {"head": go, "power": 0.9 * swell(t, 0.58, 0.7, 1.0, 1.14)})
			_halo[i].position = seat
			Forge.dial(_halo[i], 0.14 * hold)
			_glow[i].position = seat + Vector3(0, 30, 20) * S
			_glow[i].light_energy = 0.12 * hold
		_arrows.basis = Basis(Vector3.UP, turn * 0.5 - 0.5 + 0.2 * now)
		for a: MeshInstance3D in _arrows.get_children(): Forge.dial(a, 1.1 * swell(t, 0.30, 0.5, 1.0, 1.25))
		tune(_spark, {"t": t - 1.02})
		_key.light_energy = 0.55 * up


## Peine con cinco cartas de pie en abanico; la mira del rival salta entre ellas, elige una y las otras se van.
class Painful extends Kit:
	const FREE := 1.66                 # la elegida ya esta en la mano
	const ENDS := 2.05
	const CUES := [[0.05, "equip"], [0.30, "cursor"], [0.50, "cursor"], [0.72, "card_open"], [1.0, "card_normal_brake"], [1.34, "card_move"]]
	const CROSS := Kit.GLASSY + """
uniform vec3 tone : source_color; uniform float power = 0.0; uniform float shown = 1.0;
void fragment() { vec2 p = UV - 0.5; vec2 q = vec2(p.x + p.y * 0.72, p.x - p.y * 0.72); float a = abs(q.x) + step(shown * 2.0, p.y + 0.5) * 9.0; float b = abs(q.y) + step(shown * 2.0 - 1.0, p.y + 0.5) * 9.0; float d = min(a, b);
	float in_ = smoothstep(0.5, 0.46, max(abs(p.x), abs(p.y))); ALBEDO = (mix(tone, vec3(1.0), 0.6) * smoothstep(0.045, 0.03, d) + tone * exp(-d * 16.0) * 0.55) * in_ * power; ALPHA = 0.0; }
"""
	var _racks := []
	var _cards := []
	var _bits := []
	var _marks := []
	var _aim: Node3D
	var _aim_paint: ShaderMaterial
	var _beam: MeshInstance3D
	var _drone: Node3D
	var _halo: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _glow: OmniLight3D
	var _leds := []
	var _rise: MultiMeshInstance3D
	var _rail: Node3D
	var _pick := 0
	var _goal: Vector3
	var _source: Array


	## `faces`: las cinco cartas; `chosen`, cual se queda; `hand`, donde cae, en el aire; `tomb`, adonde van las otras.
	func _init(forge: Forge, faces: Array, chosen: int, hand: Vector3, tomb: Vector2, from: Vector2) -> void:
		super(forge, Vector2(525, 330), Color(1.0, 0.24, 0.16))
		_source = frame_light(from, tone)
		_pick = chosen
		_goal = hand
		_rail = f.model(["comb rail"], _build_rail, Transform3D(Basis.IDENTITY, spot()), null, [f.lamp_paint(Digital.CYAN, 0.9)])
		for i in 5:
			var led := f.lamp_paint(Digital.CYAN, 1.0)
			_leds.append(led)
			_racks.append(f.model(["comb rack"], _build_rack, Transform3D.IDENTITY, null, [led]))
			var c := flying(faces[i], null, Vector2(64, 92))
			bright(c, 1.0, 0.95)
			_cards.append(c)
			_marks.append(pane(62, 90, CROSS, {"tone": RED}))
			_bits.append(shred(faces[i], Vector2(525, 300), 0.0, tomb, {"melt": 0.24, "trip": 0.66, "arch": 30.0}))
		_aim_paint = f.ray_paint(tone)
		_aim = f.hub()
		f.add(f.frame(Forge.octagon(37, 51, 6), Forge.octagon(35.2, 49.2, 5.4), 0, 1.2, 0.1), _aim_paint, Transform3D.IDENTITY, _aim, false)
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				f.add(f.box(13, 1.6, 3.0, 0.2), _aim_paint, Transform3D(Basis.IDENTITY, Vector3(sx * 37, 1, sy * 54) * S), _aim, false)
				f.add(f.box(3.0, 1.6, 13, 0.2), _aim_paint, Transform3D(Basis.IDENTITY, Vector3(sx * 42, 1, sy * 49) * S), _aim, false)
		_drone = f.model(["comb eye"], _build_eye, Transform3D.IDENTITY, null, [f.lamp_paint(tone, 1.6)])
		_beam = laser(1.1, tone)
		_halo = f.halo(Vector3.ZERO, 200, JADE, 0.0)
		_glow = f.lamp(Vector3.ZERO, JADE, 0.0, 2.2)
		_spark = sparks(130, Vector3.ZERO, {"until": 0.06, "life": 0.55, "reach": 90.0, "spread": 1.0, "tone": JADE, "power": 1.6})
		_rise = cubes(RISE, 90, shades(JADE), {"shape": Vector3(34, 14, 110), "power": 0.9})
		key(0, 130, 230, 5.6)


	func _build_rail(n: Node3D) -> void:
		for i in 5:
			var a: Vector2 = _seat(i)
			var b: Vector2 = _seat(i + 1)
			if i < 4:
				f.rod(Vector3(a.x, 5, a.y) * S, Vector3(b.x, 5, b.y) * S, 4.2, chrome(), n)
				f.rod(Vector3(a.x, 9.4, a.y) * S, Vector3(b.x, 9.4, b.y) * S, 0.9, f.slot(0), n)


	func _build_rack(n: Node3D) -> void:
		put(n, f.box(68, 11, 22, 5), steel(), 0, 5.5, 2)
		put(n, f.box(56, 6, 13, 3), shell(), 0, 13, -1)
		put(n, f.box(50, 1.6, 2, 0.4), f.slot(0), 0, 9, 13.4, Basis.IDENTITY, false)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(8, 26, 12, 3), dark(), s * 34, 16, -2, Basis(Vector3.RIGHT, -0.35))
			put(n, f.box(2, 18, 2.4, 0.5), f.slot(0), s * 38.4, 17, 0, Basis(Vector3.RIGHT, -0.35), false)


	func _build_eye(n: Node3D) -> void:
		f.add(ball(11, 24), shell(), Transform3D(Basis.from_scale(Vector3(1.25, 0.8, 1)), Vector3.ZERO), n)
		f.add(f.ring(10.4, 2.0, 28), dark(), Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, -3, 5) * S), n)
		f.add(ball(6.2, 20), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, -4, 8) * S), n, false)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(17, 3, 9, 1.4), steel(), s * 19, 2, 0, Basis(Vector3.BACK, s * 0.2))
			f.add(f.ring(6.4, 1.4, 20), dark(), Transform3D(Basis.IDENTITY, Vector3(s * 31, 4.4, 0) * S), n)


	func _seat(i: int) -> Vector2: return Vector2((i - 2) * 75.0, -34.0 + 11.0 * (i - 2) * (i - 2) * 0.62)


	func _face(i: int) -> Basis: return Basis(Vector3.UP, -(i - 2) * 0.10) * Basis(Vector3.RIGHT, 0.86)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 1.65, 1.95))
		dial_frame(_source, swell(t, 0.0, 0.1, 0.5, 0.9))
		var gone := smoothstep(1.55, 1.85, t)
		var home := smoothstep(1.32, FREE, t)   # la elegida baja a la mano
		_rail.position = spot(0, 0, lerpf(-14, 0, smoothstep(0.0, 0.2, t) * (1.0 - gone)))
		_rail.visible = t > 0.02 and gone < 0.99
		var at_: float = 0.0
		for step: Array in [[0.30, (_pick + 3) % 5], [0.40, (_pick + 1) % 5], [0.50, (_pick + 4) % 5], [0.62, _pick]]: at_ = lerpf(at_, step[1], smoothstep(float(step[0]), float(step[0]) + 0.07, t))
		var locked := smoothstep(0.72, 0.78, t)
		for i in 5:
			var up := land(t, 0.03 * i, 0.20 + 0.03 * i, 0.5)
			var out := smoothstep(0.98, 1.16, t) if i != _pick else 0.0
			var p := _seat(i)
			var chosen := i == _pick
			_racks[i].transform = Transform3D(Basis(Vector3.UP, -(i - 2) * 0.10), spot(p.x, p.y, lerpf(-34, 0, up * (1.0 - gone))))
			_racks[i].visible = up > 0.02 and gone < 0.99
			var lift := smoothstep(1.0, 1.24, t) if chosen else 0.0
			var pose_ := Transform3D(_face(i).scaled(Vector3.ONE * lerpf(1.0, 1.22, lift)), spot(p.x, p.y - 6, lerpf(-60, 50, up) + 34 * lift))
			if chosen: pose_ = Transform3D(pose_.basis.scaled(Vector3.ONE * lerpf(1.0, 0.8, home)), pose_.origin.lerp(_goal, home) + Vector3(0, 26 * sin(home * PI), 0) * S)
			_cards[i].transform = pose_
			var age := t - 1.0 - 0.05 * absf(i - _pick)
			var melt := clampf(age / 0.26, 0.0, 1.0) if not chosen else 0.0
			for c: MeshInstance3D in _cards[i].get_children(): tune(c, {"gone": melt, "dim": 0.95 * (1.0 - (0.62 * locked if not chosen else 0.0))})
			_cards[i].visible = up > 0.02 and melt < 1.0 and home < 1.0
			tune(_bits[i], {"t": age if not chosen else -1.0, "from": pose_.origin / S, "pose": pose_.basis.scaled(Vector3.ONE * 1.28)})
			_marks[i].transform = pose_ * Transform3D(Basis.IDENTITY, Vector3(0, 1.4, 0) * S)
			tune(_marks[i], {"power": 1.0 * swell(t, 0.76, 0.80, 0.98, 1.06) if not chosen else 0.0, "shown": smoothstep(0.74, 0.82, t)})
			_leds[i].set_shader_parameter("tone", (JADE if chosen else RED) if locked > 0.5 else Digital.CYAN)
			_leds[i].set_shader_parameter("power", 1.0 + 0.4 * locked)
		var l := int(floor(at_))
		var h_ := mini(l + 1, 4)
		var w := at_ - l
		var pa: Transform3D = Transform3D(_face(l), spot(_seat(l).x, _seat(l).y - 6, 50)).interpolate_with(Transform3D(_face(h_), spot(_seat(h_).x, _seat(h_).y - 6, 50)), w)
		if t > 1.0: pa = _cards[_pick].transform
		_aim.transform = pa * Transform3D(Basis.from_scale(Vector3.ONE * (1.0 + 0.18 * swell(t, 0.66, 0.72, 0.74, 0.84))), Vector3(0, 1.6, 0) * S)
		var on := swell(t, 0.24, 0.34, 1.3, 1.5)
		_aim_paint.set_shader_parameter("power", 1.5 * on)
		_aim_paint.set_shader_parameter("tone", JADE if locked > 0.5 else tone)
		var fly := land(t, 0.10, 0.34, 0.4) * (1.0 - smoothstep(0.92, 1.12, t))
		_drone.position = pa.origin * Vector3(0.7, 0, 1) + Vector3(0, lerpf(330, 150, fly), -70) * S
		_drone.visible = fly > 0.02
		_drone.basis = Basis(Vector3.BACK, 0.10 * sin(now * 7.0))
		stretch(_beam, _drone.position + Vector3(0, -5, 8) * S, pa.origin)
		Forge.dial(_beam, 0.9 * on * fly * (1.0 - locked))
		var mine: Vector3 = _cards[_pick].position
		_halo.position = mine
		Forge.dial(_halo, 0.26 * swell(t, 0.74, 0.9, 1.5, 1.7))
		_glow.position = mine + Vector3(0, 20, 40) * S
		_glow.light_energy = 0.16 * swell(t, 0.74, 0.9, 1.5, 1.7)
		_spark.position = mine
		tune(_spark, {"t": t - 0.74})
		_rise.position = spot(_seat(_pick).x, _seat(_pick).y, 14)
		tune(_rise, {"t": now, "on": swell(t, 0.80, 1.0, 1.4, 1.6)})
		_key.light_energy = 0.55 * swell(t, 0.0, 0.2, 1.55, 1.85)


## Dispensador sobre mi mazo: los rodillos escupen una carta a la mano y al rival le sale una pila de vida.
class Upstart extends Kit:
	const FREE := 0.98                 # la carta ya esta en la mano
	const ENDS := 1.7
	const CUES := [[0.05, "equip"], [0.42, "card_move"], [0.62, "cursor"], [1.10, "equip"]]
	const LIFE := Color(0.30, 1.0, 0.42)
	var _body: Node3D
	var _rolls := []
	var _leds: ShaderMaterial
	var _life: ShaderMaterial
	var _card: Node3D
	var _tail: MeshInstance3D
	var _cell: Node3D
	var _glass: MeshInstance3D
	var _line: MeshInstance3D
	var _path := []
	var _trip := []
	var _spark: MultiMeshInstance3D
	var _puff: MultiMeshInstance3D
	var _halo: MeshInstance3D
	var _end: MeshInstance3D
	var _glow: OmniLight3D
	var _burst: MultiMeshInstance3D
	var _goal: Vector3
	var _source: Array


	## Se ve desde el lado de quien la usa. `texture`: la carta como la ve el jugador; `hand` y `life`, donde
	## acaban la carta y la pila, en el aire.
	func _init(forge: Forge, texture: Texture2D, back: Texture2D, hand: Vector3, life: Vector3, from: Vector2) -> void:
		super(forge, Vector2(742, 440), Color(1.0, 0.72, 0.18))
		_source = frame_light(from, tone)
		_goal = hand
		_leds = f.lamp_paint(tone, 1.1)
		_life = f.lamp_paint(LIFE, 1.3)
		_body = f.model(["dealer body"], _build_body, Transform3D.IDENTITY, null, [_leds, _life])
		for i in 2: _rolls.append(f.model(["dealer roll"], _build_roll, Transform3D.IDENTITY, null, [_leds]))
		_card = flying(texture, back, Vector2(54, 78))
		bright(_card, 1.0, 0.98)
		_cell = f.model(["dealer cell"], _build_cell, Transform3D.IDENTITY, null, [_life])
		_glass = f.add(f.tube(8.6, 8.6, 24, 24), f.paint(GLASS, {"tone": LIFE, "power": 1.6}), Transform3D.IDENTITY, null, false)
		for k in 40: _trip.append(_hand(k / 39.0))
		_tail = trail(_trip, 3.0, tone, 0.6)
		var top := spot(26, -30, 84)
		for k in 50: _path.append(top.lerp(life, k / 49.0) + Vector3(0, 90 * sin(k / 49.0 * PI), 0) * S)
		_line = trail(_path, 3.4, LIFE, 0.5)
		_spark = sparks(120, spot(-46, 0, 40), {"until": 0.10, "life": 0.45, "reach": 100.0, "spread": 0.6, "way": Vector3(-1, 0.6, 0.4), "power": 1.8})
		_puff = smoke(26, spot(26, -30, 60), {"tone": Color(0.62, 0.80, 0.66), "until": 0.12, "life": 0.6, "climb": 20.0, "drift": 34.0, "size": 34.0, "power": 0.30})
		_halo = f.halo(Vector3.ZERO, 120, LIFE, 0.0)
		_end = f.halo(life, 300, LIFE, 0.0)
		_burst = sparks(90, life, {"until": 0.1, "life": 0.6, "reach": 110.0, "spread": 1.0, "tone": LIFE, "power": 1.6})
		_glow = f.lamp(spot(0, 30, 90), tone, 0.0, 2.0)
		key(-40, 70, 170, 4.4)


	func _hand(u: float) -> Vector3: return spot(-34, 0, 40).lerp(_goal, u) + Vector3(0, 66 * sin(u * PI), 0) * S


	## Caja abierta por la izquierda, a caballo del mazo.
	func _build_body(n: Node3D) -> void:
		for z: float in [-46.0, 46.0]:
			put(n, f.box(78, 50, 12, 5), shell(), 6, 25, z)
			put(n, f.box(66, 8, 13.4, 2), dark(), 6, 14, z)
			put(n, f.box(54, 2.2, 1.6, 0.4), f.slot(0), 4, 36, z + 6.4 * signf(z), Basis.IDENTITY, false)
			for x: float in [-22.0, 34.0]: stud(Vector3(x, 49, z) * S, 2.4, n)
		put(n, f.box(46, 14, 104, 5), steel(), 22, 54, 0)
		put(n, f.box(30, 6, 84, 3), shell(), 24, 63, 0)
		put(n, f.box(3, 2, 74, 0.5), f.slot(0), 6.4, 62, 0, Basis.IDENTITY, false)
		put(n, f.box(14, 52, 92, 4), dark(), 42, 25, 0)
		# Boca y guia de salida.
		put(n, f.box(8, 5, 78, 2), steel(), -30, 27, 0, Basis(Vector3.BACK, -0.3))
		stripes(n, -36, 14, 0, 74, 11, Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)))
		# Silo de la pila de vida.
		f.add(f.tube(15, 14, 26, 24), dark(), Transform3D(Basis.IDENTITY, Vector3(26, 72, -30) * S), n)
		f.add(f.ring(13.4, 1.6, 30), f.slot(1), Transform3D(Basis.IDENTITY, Vector3(26, 85.4, -30) * S), n, false)
		for i in 3: f.add(f.tube(3.4, 3.4, 5, 16), f.slot(1) if i == 0 else chrome(), Transform3D(Basis.IDENTITY, Vector3(18, 67, 14 + i * 12) * S), n)


	func _build_roll(n: Node3D) -> void:
		f.add(f.tube(7, 7, 74, 20), rubber(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), n)
		for z: float in [-28.0, -9.0, 9.0, 28.0]: f.add(f.tube(7.6, 7.6, 6, 20), chrome(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, z) * S), n)
		for i in 5: put(n, f.box(1.2, 1.6, 72, 0.3), f.slot(0), cos(i * TAU / 5) * 7.2, sin(i * TAU / 5) * 7.2, 0, Basis(Vector3.BACK, i * TAU / 5), false)


	func _build_cell(n: Node3D) -> void:
		for y: float in [-13.0, 13.0]:
			f.add(f.tube(9.4, 9.4, 5, 24), chrome(), Transform3D(Basis.IDENTITY, Vector3(0, y, 0) * S), n)
			f.add(f.ring(9.4, 0.8, 28), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, y, 0) * S), n, false)
		f.add(f.tube(4, 4, 5, 18), steel(), Transform3D(Basis.IDENTITY, Vector3(0, 17.6, 0) * S), n)
		f.add(f.tube(4.6, 4.6, 23, 20), f.slot(0), Transform3D.IDENTITY, n, false)


	func pose(t: float) -> void:
		var up := land(t, 0.0, 0.24, 0.5) * (1.0 - smoothstep(1.35, 1.65, t))
		power(swell(t, 0.0, 0.2, 1.4, 1.7))
		dial_frame(_source, swell(t, 0.0, 0.1, 0.5, 0.9))
		var drop := lerpf(-96, 0, up)
		var kick := 5.0 * swell(t, 0.42, 0.45, 0.46, 0.58)
		_body.position = spot(kick, 0, drop)
		_body.visible = up > 0.02
		for i in 2:
			_rolls[i].transform = Transform3D(Basis(Vector3.BACK, (1 if i == 0 else -1) * t * 22.0), spot(-24 + kick, 0, 34 + i * 16 + drop))
			_rolls[i].visible = up > 0.02
		var out := smoothstep(0.26, 0.44, t)
		var u := smoothstep(0.42, 0.98, t)
		var start := spot(lerpf(22, -34, out), 0, 40 + drop)
		_card.position = start if t < 0.43 else _hand(u)
		var tilt := smoothstep(0.0, 0.5, u)
		_card.basis = toward(0.75 * tilt) * Basis(Vector3.BACK, PI * (1.0 - smoothstep(0.25, 0.75, u))) * Basis(Vector3.UP, -PI / 2 * (1.0 - tilt))
		_card.visible = t > 0.24 and u < 1.0
		tune(_tail, {"head": u, "power": 0.8 * swell(u, 0.02, 0.2, 0.9, 1.0)})
		var fly := smoothstep(0.62, 1.12, t)
		var pop := smoothstep(0.34, 0.60, t)
		var k := fly * 49.0
		var a: Vector3 = _path[int(k)]
		var b: Vector3 = _path[mini(int(k) + 1, 49)]
		var where := a.lerp(b, k - int(k)) if fly > 0.0 else spot(26, -30, lerpf(66, 92, pop) + drop)
		var lean := Basis(Vector3(-0.5, 0, -1).normalized(), -1.0 * smoothstep(0.0, 0.3, fly)) * Basis(Vector3.UP, now * 5.0)
		for q: Node3D in [_cell, _glass]:
			q.transform = Transform3D(lean.scaled(Vector3.ONE * lerpf(1.25, 1.7, fly)), where)
			q.visible = up > 0.02 and fly < 1.0
		tune(_line, {"head": fly, "power": 0.9 * swell(fly, 0.0, 0.1, 0.96, 1.0)})
		_halo.position = where
		Forge.dial(_halo, 0.35 * pop * (1.0 - smoothstep(0.97, 1.0, fly)))
		Forge.dial(_end, 0.8 * swell(t, 1.08, 1.14, 1.2, 1.5))
		tune(_burst, {"t": t - 1.10})
		tune(_spark, {"t": t - 0.42})
		tune(_puff, {"t": t - 0.62})
		_glow.light_energy = 0.10 * up
		_key.light_energy = 0.55 * up


## Excavadora junto al cementerio rival: clava el cazo, saca dos cartas y las borra del juego.
class Ghoul extends Kit:
	const FREE := 1.36                 # ya no existe
	const ENDS := 1.9
	const CUES := [[0.05, "equip"], [0.40, "card_normal_brake"], [0.62, "card_move"], [1.05, "ignore"]]
	const VOID := Color(0.62, 0.22, 1.0)
	const BOOM := 84.0
	const STICK := 70.0
	var _cab: Node3D
	var _tracks: Node3D
	var _boom: Node3D
	var _stick: Node3D
	var _scoop: Node3D
	var _rams := []
	var _leds: ShaderMaterial
	var _pit_: Pit
	var _card: Node3D
	var _source: Array
	var _junk: MultiMeshInstance3D
	var _dust: MultiMeshInstance3D
	var _ring: MeshInstance3D
	var _halo: MeshInstance3D
	var _wisps := []
	var _glow: OmniLight3D
	var _fall: MultiMeshInstance3D
	var _tomb: Vector2


	## Se ve con el cementerio a la izquierda: el del otro jugador, girada media vuelta.
	func _init(forge: Forge, texture: Texture2D, back: Texture2D, tomb: Vector2, ground: Texture2D, from: Vector2) -> void:
		super(forge, tomb + Vector2(152, 22), Color(1.0, 0.62, 0.12))
		_tomb = tomb
		_source = frame_light(from, tone)
		_leds = f.lamp_paint(tone, 1.3)
		_pit_ = pit(_tomb, 46.0, ground, Vector2(27, 38), 0.8)
		_tracks = f.model(["digger tracks"], _build_tracks, Transform3D(Basis.IDENTITY, spot()), null, [_leds])
		_cab = f.model(["digger cab"], _build_cab, Transform3D.IDENTITY, null, [_leds])
		_boom = f.model(["digger boom"], _build_boom, Transform3D.IDENTITY, null, [_leds])
		_stick = f.model(["digger stick"], _build_stick, Transform3D.IDENTITY, null, [_leds])
		_scoop = f.model(["digger scoop"], _build_scoop, Transform3D.IDENTITY, null, [_leds])
		for i in 4: _rams.append([strut(3.4, dark()), strut(2.0, chrome())])
		_card = flying(texture, back)
		bright(_card, 1.0, 0.95)
		_junk = _swarm(f._kept(["die"], func() -> Mesh: return BoxMesh.new()), 70, f.paint(CLODS, {}), [Color(0.30, 0.34, 0.42), Color(0.46, 0.40, 0.34), Color(0.20, 0.22, 0.28)])
		_dust = smoke(44, Forge.place(_tomb.x, _tomb.y, 2), {"tone": Color(0.55, 0.52, 0.50), "ring": 22.0, "until": 0.25, "life": 0.7, "climb": 24.0, "drift": 40.0, "size": 36.0, "power": 0.34})
		_ring = f.add(f.ring(30, 1.3, 48), f.ray_paint(VOID), Transform3D.IDENTITY, null, false)
		_halo = f.halo(Vector3.ZERO, 210, VOID, 0.0)
		_fall = cubes(GATHER, 130, shades(VOID, 0.4), {"power": 1.0})
		for i in 3: _wisps.append(coil(Vector4(52.0, 6.0, -26.0, 18.0), 1.3 + 0.3 * i, 0.9, VOID.lerp(Color.WHITE, 0.25)))
		_glow = f.lamp(Vector3.ZERO, VOID, 0.0, 2.2)
		key(-60, 110, 190, 5.0)


	## Terrones que salta el cazo.
	const CLODS := """
shader_type spatial;
render_mode shadows_disabled;
uniform float t = -1.0;
float h(float p) { return fract(sin(p * 91.7) * 43758.5453); }
void vertex() { float id = float(INSTANCE_ID); float u = clamp((t - 0.28 * h(id)) / (0.5 + 0.3 * h(id + 1.0)), 0.0, 1.0); float a = h(id + 2.0) * 6.2832; float far = (12.0 + 46.0 * h(id + 3.0)) * u;
	float g = u * 9.0 * h(id + 4.0); mat2 m = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))); vec3 v = VERTEX; v.xy = m * v.xy; v.yz = m * v.yz; float fat = (2.0 + 6.5 * h(id + 5.0)) * step(0.001, u) * (1.0 - smoothstep(0.8, 1.0, u));
	VERTEX = (v * fat + vec3(cos(a) * far, (40.0 + 70.0 * h(id + 6.0)) * 4.0 * u * (1.0 - u) * 0.6, sin(a) * far)) * 0.01; }
void fragment() { ALBEDO = COLOR.rgb; ROUGHNESS = 0.7; METALLIC = 0.3; }
"""


	func _paint() -> ShaderMaterial: return f.metal(Color(0.88, 0.56, 0.06), 0.42, 0.7, 0.35)


	func _build_tracks(n: Node3D) -> void:
		for z: float in [-31.0, 31.0]:
			put(n, f.box(92, 17, 18, 8), rubber(), 0, 9, z)
			put(n, f.box(74, 9, 19.4, 3), steel(), 0, 9, z)
			for i in 11: put(n, f.box(5, 3.4, 19, 0.8), dark(), -40 + i * 8, 18, z)
			for i in 5: f.add(f.tube(5.2, 5.2, 20.6, 18), chrome(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-30 + i * 15, 8, z) * S), n)
		put(n, f.box(58, 10, 50, 5), dark(), 0, 12, 0)
		f.add(f.tube(20, 20, 8, 28), chrome(), Transform3D(Basis.IDENTITY, Vector3(0, 20, 0) * S), n)


	## Mira a -X; el origen es el centro del giro.
	func _build_cab(n: Node3D) -> void:
		put(n, f.box(66, 20, 56, 7), _paint(), 12, 34, 0)
		put(n, f.box(26, 22, 52, 6), dark(), 38, 36, 0)
		put(n, f.box(18, 4, 40, 1), steel(), 38, 48.4, 0)
		stripes(n, 51.4, 34, 0, 46, 9, Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0)))
		put(n, f.box(30, 27, 24, 6), _paint(), 2, 54, 17)
		put(n, f.box(31, 13, 19, 3), black(), 0, 57, 17)
		put(n, f.box(24, 13, 25, 3), black(), 1, 57, 17)
		put(n, f.box(20, 2, 14, 1), steel(), 4, 68.4, 17)
		for z: float in [9.0, 25.0]: f.add(ball(2.8, 14), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(-13, 69, z) * S), n, false)
		for i in 5: put(n, f.box(2, 2.4, 34, 0.4), black(), 30 + i * 4, 50.6, 0)
		f.add(f.tube(3, 3, 18, 14), chrome(), Transform3D(Basis.IDENTITY, Vector3(32, 56, -19) * S), n)


	func _build_boom(n: Node3D) -> void: _beam_(n, BOOM, 10.0, 15.0)


	func _build_stick(n: Node3D) -> void: _beam_(n, STICK, 8.0, 11.0)


	## Viga de pie desde el origen a (0, long, 0).
	func _beam_(n: Node3D, long: float, thin: float, fat: float) -> void:
		var side := sheet([[-thin * 0.5, 0], [thin * 0.5, 0], [fat * 0.62, long * 0.45], [thin * 0.45, long], [-thin * 0.45, long], [-fat * 0.62, long * 0.45]], thin + 2.0, 1.4)
		f.add(side, _paint(), Transform3D(UPRIGHT, Vector3.ZERO), n)
		put(n, sheet([[-thin * 0.2, long * 0.14], [thin * 0.2, long * 0.14], [fat * 0.3, long * 0.45], [thin * 0.2, long * 0.84], [-thin * 0.2, long * 0.84], [-fat * 0.3, long * 0.45]], thin + 3.0, 0.3), black(), 0, 0, 0, UPRIGHT)
		for y: float in [0.0, long]: f.add(f.tube(6.4, 6.4, thin + 7, 20), chrome(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, y, 0) * S), n)


	## Cazo: bisagra en el origen, la boca hacia -X y los dientes abajo.
	func _build_scoop(n: Node3D) -> void:
		for z: float in [-23.0, 23.0]: put(n, sheet([[2, 4], [-5, 2], [-30, -13], [-31, -24], [-10, -36], [6, -31], [13, -13]], 3.0, 0.6), steel(), 0, 0, z, UPRIGHT)
		var wall := [[13, -13], [6, -31], [-10, -36], [-31, -24]]
		for i in 3:
			var a := Vector3(wall[i][0], wall[i][1], 0)
			var b := Vector3(wall[i + 1][0], wall[i + 1][1], 0)
			var d := b - a
			f.add(f.box(d.length() + 2.4, 3.4, 46, 1.0), _paint() if i == 0 else steel(), Transform3D(Basis(Vector3.BACK, atan2(d.y, d.x)), (a + b) / 2 * S), n)
		put(n, f.box(18, 3, 46, 1), _paint(), 7, -4, 0, Basis(Vector3.BACK, -1.1))
		for i in 5: f.add(f.tube(3.2, 0.5, 14, 8), chrome(), Transform3D(Basis(Vector3.BACK, 0.95), Vector3(-37, -20, -19 + i * 9.5) * S), n)
		f.add(f.tube(5.6, 5.6, 26, 18), chrome(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), n)


	static func _path(t: float) -> Vector2:   # bisagra del cazo respecto al centro de la maquina: x (hacia -X), altura
		var keys := [[0.0, -70.0, 96.0], [0.24, -128.0, 74.0], [0.40, -138.0, 22.0], [0.52, -124.0, 20.0], [0.80, -104.0, 98.0], [1.25, -104.0, 104.0], [1.6, -60.0, 96.0]]
		for i in keys.size() - 1:
			if t <= keys[i + 1][0]:
				return Vector2(keys[i][1], keys[i][2]).lerp(Vector2(keys[i + 1][1], keys[i + 1][2]), smoothstep(float(keys[i][0]), float(keys[i + 1][0]), t))
		return Vector2(-60, 96)


	func pose(t: float) -> void:
		var up := land(t, 0.0, 0.22, 0.3) * (1.0 - smoothstep(1.55, 1.85, t))
		power(swell(t, 0.0, 0.2, 1.6, 1.9))
		dial_frame(_source, swell(t, 0.0, 0.1, 0.5, 0.9))
		var drop := lerpf(-110, 0, up)
		var see := up > 0.02
		_pit_.pose(swell(t, 0.16, 0.34, 1.35, 1.6))
		_tracks.position = spot(0, 0, drop)
		_cab.position = spot(0, 0, drop)
		var yaw := 0.06 * sin(t * 3.0)
		_cab.basis = Basis(Vector3.UP, yaw)
		var p := _path(t)
		var turn := Basis(Vector3.UP, atan2(-(_tomb.y - at.y), -(_tomb.x - at.x)) * -1.0)
		var org := spot(-14, -10, 40 + drop)
		var hinge := org + turn * Vector3(p.x + 14, p.y - 40, 0) * S
		var gap := (hinge - org).length() / S
		gap = minf(gap, BOOM + STICK - 1.0)
		var dir := (hinge - org).normalized()
		hinge = org + dir * gap * S
		var c := (BOOM * BOOM + gap * gap - STICK * STICK) / (2.0 * BOOM * gap)
		var alpha := acos(clampf(c, -1.0, 1.0))
		var side := turn * Vector3(0, 0, 1)
		var knee := org + (dir * cos(alpha) + side.cross(dir) * -sin(alpha)) * BOOM * S
		_boom.transform = Transform3D(_along(knee - org, side), org)
		_stick.transform = Transform3D(_along(hinge - knee, side), knee)
		var curl := lerpf(-0.75, 0.55, smoothstep(0.38, 0.62, t))
		var bowl := turn * Basis(Vector3.BACK, -curl)
		_scoop.transform = Transform3D(bowl, hinge)
		for q: Node3D in [_tracks, _cab, _boom, _stick, _scoop]: q.visible = see
		var ends := [[org + Vector3(-10, -8, 11) * S, org.lerp(knee, 0.62) + side * 9 * S], [org + Vector3(-10, -8, -11) * S, org.lerp(knee, 0.62) - side * 9 * S], [org.lerp(knee, 0.55) + Vector3(0, 12, 0) * S, knee.lerp(hinge, -0.10) + Vector3(0, 6, 0) * S], [knee.lerp(hinge, 0.22) + bowl * Vector3(-10, 4, 0) * S, hinge + bowl * Vector3(-10, 1, 0) * S]]
		for i in 4:
			var a: Vector3 = ends[i][0]
			var b: Vector3 = ends[i][1]
			stretch(_rams[i][0], a, a.lerp(b, 0.58))
			stretch(_rams[i][1], a.lerp(b, 0.5), b)
			for q: Node3D in _rams[i]: q.visible = see
		var bite := smoothstep(0.42, 0.56, t)
		var gone := smoothstep(1.02, 1.42, t)
		var seat := hinge + bowl * Vector3(-17, -2, 0) * S
		var show_ := smoothstep(0.62, 0.92, t)
		_card.position = Forge.place(_tomb.x, _tomb.y, -24).lerp(seat, bite).lerp(hinge + Vector3(-44, 12, 44 * facing) * S, show_)
		_card.basis = (bowl * Basis(Vector3.BACK, 0.7) * Basis(Vector3.RIGHT, 0.3)).slerp(Basis(Vector3.UP, 0.0 if facing > 0.0 else PI) * Basis(Vector3.RIGHT, 0.80), show_)
		_card.visible = t > 0.40 and gone < 1.0
		for m: MeshInstance3D in _card.get_children(): tune(m, {"gone": gone, "edge": VOID})
		var mid := _card.position
		var on := swell(t, 0.92, 1.08, 1.36, 1.56)
		_ring.transform = Transform3D(toward(0.80).scaled(Vector3.ONE * lerpf(2.6, 1.5, smoothstep(0.92, 1.4, t))), mid)
		Forge.dial(_ring, 1.0 * on)
		_halo.position = mid
		Forge.dial(_halo, 0.16 * on)
		_fall.position = mid
		tune(_fall, {"t": now, "on": on})
		_glow.position = mid + Vector3(0, 10, 30) * S
		_glow.light_energy = 0.18 * on
		for i in 3:
			_wisps[i].transform = Transform3D(toward(0.80) * Basis(Vector3.UP, now * 7.0 + i * TAU / 3), mid)
			tune(_wisps[i], {"power": 0.45 * on})
		_junk.position = Forge.place(_tomb.x, _tomb.y, 4) if t < 0.62 else hinge + Vector3(-12, -26, 0) * S
		tune(_junk, {"t": t - 0.38 if t < 0.62 else t - 0.62})
		tune(_dust, {"t": t - 0.38})
		_key.light_energy = 0.62 * up


	static func _along(d: Vector3, side: Vector3) -> Basis:
		var y := d.normalized()
		return Basis(y.cross(side).normalized(), y, side)
