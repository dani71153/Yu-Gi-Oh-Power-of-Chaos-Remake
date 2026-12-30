extends RefCounted
## Magias de Kaiba que traen monstruos (Pen de Kaiba, K31): las tumbas de The Shallow Grave y los espejos de Elegant
## Egotist. Premature Burial sigue con la impresora (duel_machines_trade_kaiba.gd). Las monta
## duel_spell_exclusive_kaiba.gd.

const Kit := preload("res://scenes/duel/duel_magic_kit_kaiba.gd")
const Dealer := preload("res://scenes/duel/duel_magic_dealer_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## The Shallow Grave: la carta viaja del cementerio a la tumba cerrada, golpea la losa desde dentro, la abre y cae.
class Shallow extends Kit:
	const FREE := 1.90
	const ENDS := 2.18
	const CUES := [[0.02, "equip"], [0.10, "card_move"], [0.72, "card_attacked_brake"], [0.88, "card_attacked_brake"], [1.02, "card_attacked_brake"], [1.16, "card_normal_brake"], [1.62, "card_move"]]
	const KNOCKS := [[0.72, 4.0, 1.0], [0.88, 6.0, -1.0], [1.02, 9.0, 1.0]]
	const BURST := 1.16
	const GHOST := Color(0.40, 1.0, 0.55)
	var _hole: Pit
	var _slab: Node3D
	var _rim: Node3D
	var _mark: Node3D
	var _card: Node3D                  # la que viaja a la tumba
	var _tall: Node3D                  # la que sale de ella
	var _mist: MultiMeshInstance3D
	var _glow: OmniLight3D
	var _motes: MultiMeshInstance3D
	var _wake: MeshInstance3D
	var _dusts := []
	var _chips: MultiMeshInstance3D
	var _flare: MeshInstance3D
	var _leds: ShaderMaterial
	var _source: Array
	var _tomb: Vector2
	var _roll := 0.0
	var _side := 1.0                   # la losa se aparta hacia fuera de la mesa de cada uno


	func _init(forge: Forge, place: Vector2, texture: Texture2D, roll: float, tomb: Vector2, from: Vector2, ground: Texture2D) -> void:
		super(forge, place, GHOST)
		_source = frame_light(from, tone)
		_tomb = tomb
		_roll = roll
		_side = -1.0 if place.y > 300.0 else 1.0
		_leds = f.lamp_paint(GHOST, 1.2)
		_hole = pit(place, 60.0, ground, Vector2(40, 32), 1.0)
		_slab = f.model(["grave slab"], _build_slab, Transform3D.IDENTITY, null, [_leds])
		_rim = f.model(["grave rim"], _build_rim, Transform3D.IDENTITY, null, [_leds])
		_mark = f.model(["grave mark"], _build_mark, Transform3D.IDENTITY, null, [_leds])
		_card = flying(texture)
		_mist = smoke(54, spot(0, 0, 2), {"tone": Color(0.30, 0.62, 0.40), "loops": true, "until": 1.1, "ring": 26.0, "life": 0.8, "climb": 40.0, "drift": 26.0, "size": 38.0, "power": 0.34})
		_glow = f.lamp(spot(0, 0, 20), GHOST, 0.0, 1.5)
		_motes = cubes(RISE, 60, shades(GHOST), {"shape": Vector3(34, 26, 90), "power": 0.9}, spot())
		_tall = flying(texture, texture)          # con las dos caras: al salir da una vuelta
		_wake = trail(range(32).map(func(k: int) -> Vector3: return _trip(k / 31.0)), 3.4, GHOST, 0.8)
		for q: Array in KNOCKS + [[BURST, 12.0, 0.0]]: _dusts.append(smoke(24, spot(0, 0, 6), {"tone": Color(0.42, 0.50, 0.44), "ring": 44.0, "until": 0.05, "life": 0.45, "climb": 10.0 + q[1], "drift": 20.0 + 2.0 * q[1], "size": 20.0 + q[1], "power": 0.30}))
		_chips = sparks(120, spot(0, 0, 10), {"until": 0.05, "life": 0.55, "reach": 120.0, "fall": 60.0, "spread": 0.9, "tone": GHOST, "power": 1.8})
		_flare = f.halo(spot(0, 0, 20), 240, GHOST, 0.0)
		key(0, 100, 220, 5.4)


	func _build_rim(n: Node3D) -> void:
		f.add(f.frame(Forge.octagon(51, 43, 13), Forge.octagon(41, 33, 10), 0, 7, 2.6), f.metal(Color(0.34, 0.38, 0.43), 0.5, 0.9, 0.7), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(42.6, 34.6, 10.4), Forge.octagon(41, 33, 10), 6.6, 7.8, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		for i in 26:   # cascotes alrededor
			var a := i * 0.2417
			var r := 1.0 + 0.10 * sin(i * 7.0)
			f.add(f.box(6 + 4 * absf(sin(i * 3.1)), 5 + 3 * absf(sin(i * 1.7)), 6 + 3 * absf(cos(i * 2.3)), 1.6), f.metal([Color(0.24, 0.27, 0.32), Color(0.34, 0.33, 0.31), Color(0.18, 0.20, 0.25)][i % 3], 0.75, 0.9, 0.35), Transform3D(Basis(Vector3(sin(i), 1, cos(i)).normalized(), i * 1.9), Vector3(cos(a) * 55 * r, 2, sin(a) * 47 * r) * S), n)


	## Losa de piedra mate: pulida, al ladearse reflejaba el foco y se quemaba.
	func _build_slab(n: Node3D) -> void:
		var stone := f.metal(Color(0.36, 0.40, 0.45), 0.85, 0.9, 0.12)
		f.add(f.prism(Forge.octagon(47, 38, 11), 0, 8, 2.6, true), stone, Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(40, 31, 8), Forge.octagon(37, 28, 7), 7.6, 9.2, 0.6), f.metal(Forge.DARK, 0.8, 0.6, 0.1), Transform3D.IDENTITY, n)
		put(n, f.box(48, 1.6, 4.4, 0.6), f.slot(0), 0, 8.6, 0, Basis.IDENTITY, false)
		put(n, f.box(4.4, 1.6, 28, 0.6), f.slot(0), -8, 8.6, 0, Basis.IDENTITY, false)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]: f.add(f.prism(Forge.ngon(3.0, 6), 0, 2.2, 0.4), f.metal(Color(0.22, 0.25, 0.30), 0.8, 0.6, 0.1), Transform3D(Basis.IDENTITY, Vector3(sx * 34, 8, sz * 26) * S), n)


	func _build_mark(n: Node3D) -> void:
		var arch := []
		for k in 11:
			var a := PI * k / 10.0
			arch.append([cos(a) * 15, 30 + sin(a) * 13])
		f.add(sheet([[-15, 0], [15, 0]] + arch, 8.0, 1.8), f.metal(Color(0.38, 0.43, 0.49), 0.5, 0.9, 0.7), Transform3D(UPRIGHT, Vector3.ZERO), n)
		put(n, f.box(40, 6, 16, 2.6), dark(), 0, 2, 0)
		for q: Array in [[26.0, 2.6, 20.0], [30.0, 12.0, 2.6]]:
			put(n, sheet([[-q[1] / 2, -q[2] / 2], [q[1] / 2, -q[2] / 2], [q[1] / 2, q[2] / 2], [-q[1] / 2, q[2] / 2]], 1.4, 0.3), f.slot(0), 0, q[0], 4.4, UPRIGHT, false)


	func _trip(u: float) -> Vector3: return Forge.place(_tomb.x, _tomb.y, 2).lerp(spot(0, 0, 34), u) + Vector3(0, 74 * sin(u * PI), 0) * S


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 1.8, 2.12))
		dial_frame(_source, swell(t, 0.0, 0.1, 0.5, 0.9))
		var up := land(t, 0.0, 0.20, 0.4) * (1.0 - smoothstep(1.66, 1.88, t))
		# La losa salta ladeada y vuelve a ras de mesa: la carta esta flotando encima.
		var thrown := smoothstep(BURST, BURST + 0.10, t)
		var back := smoothstep(1.46, 1.62, t)
		var open := thrown * (1.0 - back)
		_hole.pose(1.0 if t > BURST - 0.02 and t < 1.64 else 0.0)
		# Golpes desde dentro: la losa salta y se ladea, cada vez mas.
		var jump := 0.0
		var lean := 0.0
		var shake := 0.0
		for q: Array in KNOCKS:
			var hit := sin(PI * clampf((t - q[0]) / 0.11, 0.0, 1.0))
			jump += q[1] * hit
			lean += 0.018 * q[1] * q[2] * hit
			shake += hit
		_key.light_energy = 0.55 * swell(t, 0.0, 0.2, 1.75, 2.05) * (1.0 - 0.75 * minf(shake, 1.0))
		_rim.position = spot(0.8 * shake * sin(now * 90.0), 0, lerpf(-14, 0, up))
		_rim.visible = up > 0.02
		_slab.transform = Transform3D(Basis(Vector3.UP, 0.55 * _side * open) * Basis(Vector3.BACK, lean - 0.5 * _side * sin(thrown * PI)) * Basis(Vector3.RIGHT, 0.6 * lean), spot(70.0 * _side * open, 24 * open, lerpf(-14, 7.4, up) + jump + 26.0 * sin(thrown * PI) + 3.0 * sin(back * PI)))
		_slab.visible = up > 0.02
		_mark.transform = Transform3D(Basis(Vector3.RIGHT, -0.36) * Basis(Vector3.BACK, 0.05 * shake * sin(now * 70.0)), spot(-24 * _side, -44, lerpf(-60, 2, up)))
		_mark.visible = up > 0.05
		# Del cementerio a la tumba, que esta cerrada: la atraviesa.
		var go := smoothstep(0.06, 0.48, t)
		var sink := smoothstep(0.50, 0.64, t)
		_card.visible = t > 0.04 and sink < 1.0
		_card.transform = Transform3D(Basis(Vector3.UP, -_roll + (1.0 - go) * TAU * 0.75) * Basis(Vector3.RIGHT, 0.35 * sin(go * PI)), _trip(go) if sink <= 0.0 else spot(0, 0, lerpf(34, 2, sink)))
		bright(_card, 1.0, 0.95)
		tune(_wake, {"head": go, "power": 0.9 * swell(go, 0.02, 0.2, 0.92, 1.0)})
		# Sale dando una vuelta, se queda en alto mientras vuelve la losa y cae a la mesa.
		var leap := land(t, BURST, BURST + 0.24, 0.5)
		var fall := smoothstep(1.62, 1.88, t)
		_tall.visible = t > BURST and t < FREE + 0.05
		_tall.transform = Transform3D(Basis(Vector3.UP, -_roll) * Basis(Vector3.BACK, TAU * smoothstep(BURST, BURST + 0.32, t)), spot(0, 0, lerpf(lerpf(-20, 58, leap) + 2.0 * sin(now * 6.0) * (1.0 - fall), 0.8, fall * fall)))
		bright(_tall, 1.0, 0.95)
		tune(_mist, {"t": t - BURST})
		for i in 4: tune(_dusts[i], {"t": t - ([KNOCKS[0][0], KNOCKS[1][0], KNOCKS[2][0], BURST][i] as float)})
		tune(_chips, {"t": t - BURST})
		var trapped := sink * (1.0 - smoothstep(BURST, BURST + 0.1, t))
		_leds.set_shader_parameter("power", 0.5 + 0.5 * trapped + 0.9 * minf(shake, 1.0) + 1.0 * open)
		Forge.dial(_flare, 0.03 * trapped + 0.07 * minf(shake, 1.0) + 0.30 * swell(t, BURST - 0.01, BURST + 0.03, BURST + 0.08, BURST + 0.34))
		_glow.light_energy = 0.01 * trapped + 0.02 * minf(shake, 1.0) + 0.14 * open
		tune(_motes, {"t": now, "on": open})


## Elegant Egotist: el dispensador sale del mazo de quien la usa y dispara una carta a cada espejo; luego se juntan.
class Egotist extends Dealer:
	const SHOTS := [0.50, 0.61, 0.72]
	const TRIP := 0.25
	const FREE := 1.80
	const ENDS := 2.30
	const CUES := [[0.02, "equip"], [0.24, "card_move"], [0.50, "card_move"], [0.61, "card_move"], [0.72, "card_move"], [1.02, "cursor"], [1.48, "card_normal_brake"]]
	const MIRROR := "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled;\n" + """
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable; uniform float t = 0.0; uniform float on = 0.0; uniform float empty = 0.0; uniform vec3 tone : source_color;
void fragment() { vec2 p = UV; float wob = 0.012 * sin(p.y * 22.0 + t * 6.0) * on; vec2 q = (vec2(1.0 - p.x + wob, p.y) - 0.5) * 1.12 + 0.5; vec3 c = texture(art, clamp(q, 0.0, 1.0)).rgb; float in_ = step(0.0, q.x) * step(q.x, 1.0) * step(0.0, q.y) * step(q.y, 1.0); vec3 silver = mix(vec3(0.10, 0.12, 0.18), vec3(0.42, 0.48, 0.60), p.y * 0.5 + 0.25 * sin(p.x * 3.0 + p.y * 2.0));
	c = mix(silver, c * vec3(0.86, 0.90, 1.05) * 0.86 + silver * 0.12, in_ * (1.0 - empty)); float s = p.x * 0.8 + p.y - fract(t * 0.42) * 3.2 + 0.7; c += vec3(1.0) * (smoothstep(0.10, 0.0, abs(s)) * 0.55 + smoothstep(0.03, 0.0, abs(s - 0.18)) * 0.4); vec2 e = abs(p - 0.5) * 2.0; float edge = max(e.x, e.y); c += tone * smoothstep(0.86, 1.0, edge) * 0.55 * on; ALBEDO = c; }
"""
	const SHARDS := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float t = -1.0; uniform vec3 tone : source_color; varying float glint;
float h(float p) { return fract(sin(p * 91.7) * 43758.5453); }
void vertex() { float id = float(INSTANCE_ID); float u = clamp(t / (0.6 + 0.3 * h(id)), 0.0, 1.0); float a = h(id + 2.0) * 6.2832; float b = h(id + 3.0) * 3.14159; vec3 d = vec3(cos(a) * sin(b), cos(b) * 0.6 + 0.5, sin(a) * sin(b)); float g = u * 12.0 * h(id + 4.0) + a; mat2 m = mat2(vec2(cos(g), sin(g)), vec2(-sin(g), cos(g))); vec3 v = VERTEX * vec3(1.0, 0.1, 1.7) * (3.0 + 7.0 * h(id + 5.0)) * step(0.001, u) * (1.0 - u); v.xy = m * v.xy; v.yz = m * v.yz; glint = pow(abs(cos(g * 1.7)), 6.0); VERTEX = (v + d * (30.0 + 80.0 * h(id + 6.0)) * (1.0 - (1.0 - u) * (1.0 - u)) - vec3(0.0, 40.0 * u * u, 0.0)) * 0.01; }
void fragment() { ALBEDO = mix(tone * 0.35, vec3(1.2), glint); ALPHA = 0.35; }
"""
	var _mirrors := []
	var _ghosts := []
	var _shots := []
	var _streaks := []
	var _pops := []
	var _frames: ShaderMaterial
	var _new: Node3D
	var _source: Array
	var _roll := 0.0
	var _shards: MultiMeshInstance3D
	var _halo: MeshInstance3D
	var _light: OmniLight3D
	var _mark: MeshInstance3D
	var _tails := []
	var _goal: Vector2


	func _init(forge: Forge, place: Vector2, texture: Texture2D, roll: float, mirror: Vector2, art: Texture2D, from: Vector2, back: Texture2D, ground: Texture2D) -> void:
		super(forge, mirror, Color(1.0, 0.45, 0.80))
		_source = frame_light(from, tone)
		_goal = place
		_roll = roll
		_box(mirror.y < 300.0, ground)
		_frames = f.lamp_paint(tone, 1.0)
		for i in 3:
			var hub_ := f.model(["ego mirror", i == 1], _build_mirror.bind(i == 1), Transform3D.IDENTITY, null, [_frames])
			_mirrors.append([hub_, pane(56, 82, MIRROR, {"art": art, "tone": tone}, Transform3D(Basis.IDENTITY, Vector3(0, 3.4, 0) * S), hub_)])
			_ghosts.append(flying(art))
			_shots.append(flying(art, back))
			var goal_ := _glass_of(i)
			_streaks.append(trail(range(24).map(func(k: int) -> Vector3: return bow(_lip(), goal_, 44, k / 23.0)), 3.0, tone, 0.6))
			_pops.append([f.halo(goal_, 150, tone, 0.0), sparks(50, goal_, {"until": 0.05, "life": 0.4, "reach": 70.0, "spread": 1.1, "tone": tone, "power": 1.6})])
			var start := _seat(i).origin
			_tails.append(trail(range(24).map(func(k: int) -> Vector3: return start.lerp(Forge.place(_goal.x, _goal.y, 34), k / 23.0) + Vector3(0, 30 * sin(k / 23.0 * PI), 0) * S), 2.4, tone, 0.7))
		_new = flying(texture)
		_mark = outline(_goal, tone, Vector2(45, 34) if absf(sin(roll)) > 0.5 else Vector2(34, 45), 1.6)
		var die: Mesh = f._kept(["die"], func() -> Mesh: return BoxMesh.new())
		_shards = _swarm(die, 90, f.paint(SHARDS, {"tone": tone}), [Color.WHITE], [], null, Forge.place(_goal.x, _goal.y, 30))
		_halo = f.halo(Forge.place(_goal.x, _goal.y, 24), 220, tone, 0.0)
		_light = f.lamp(Forge.place(_goal.x, _goal.y, 60), tone, 0.0, 2.0)
		key(0, 90, 210, 5.0)


	func _seat(i: int) -> Transform3D:
		var s := i - 1
		return Transform3D(Basis(Vector3.UP, -0.42 * s) * Basis(Vector3.RIGHT, 0.62), spot(s * 78.0, -76.0 + 16.0 * absf(s), 52))


	func _glass_of(i: int) -> Vector3: return _seat(i) * (Vector3(0, 9, 0) * S)


	func _build_mirror(n: Node3D, tall: bool) -> void:
		var crest := f.metal(Color(0.86, 0.60, 0.74), 0.28, 0.4, 0.85)
		f.add(f.frame(Forge.octagon(36, 49, 8), Forge.octagon(28, 41, 4), -4, 5, 2.4), shell(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(33.4, 46.4, 7), Forge.octagon(31.8, 44.8, 6.4), 4.6, 5.8, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		f.add(f.prism(Forge.octagon(33, 46, 7), -6, -3, 0.6, true), dark(), Transform3D.IDENTITY, n)
		for s: float in [-1.0, 1.0]:
			for k in 3 if tall else 2:
				f.add(f.prism(PackedVector2Array([Vector2(0, 0), Vector2(s * (26 - k * 6), -13 - k * 5), Vector2(s * (17 - k * 4), 1)]) if s > 0 else PackedVector2Array([Vector2(s * (17 - k * 4), 1), Vector2(s * (26 - k * 6), -13 - k * 5), Vector2(0, 0)]), -1, 2.2 + k, 0.7, true), crest if k % 2 == 0 else steel(), Transform3D(Basis.IDENTITY, Vector3(s * 3, 0, -48) * S), n)
			for z: float in [-26.0, 26.0]: f.add(f.tube(3.4, 3.4, 15, 16), chrome(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(s * 38, 0, z) * S), n)
		f.add(f.prism(PackedVector2Array([Vector2(0, -9), Vector2(6, 0), Vector2(0, 9), Vector2(-6, 0)]), 2, 8, 2.4, true), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 0, -49) * S), n, false)
		put(n, f.box(46, 11, 13, 4), steel(), 0, 0, 52)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 2.0, ENDS))
		dial_frame(_source, swell(t, 0.0, 0.1, 0.5, 0.9))
		var kick := 0.0
		for k: float in SHOTS: kick = maxf(kick, 6.0 * swell(t, k, k + 0.02, k + 0.03, k + 0.10))
		_pose_box(t, 1.10, kick)
		var leave := smoothstep(1.76, 2.04, t)
		for i in 3:
			var hit: float = SHOTS[i] + TRIP
			var up := land(t, 0.05 * absf(i - 1), 0.24 + 0.05 * absf(i - 1), 0.35) * (1.0 - leave)
			var seat := _seat(i)
			seat.origin.y = lerpf(-0.9, seat.origin.y, up)
			# El espejo acusa el golpe: se echa atras y vuelve.
			seat.basis = seat.basis * Basis(Vector3.RIGHT, -0.16 * swell(t, hit, hit + 0.03, hit + 0.04, hit + 0.20))
			_mirrors[i][0].transform = seat
			_mirrors[i][0].visible = up > 0.02
			var out := smoothstep(1.02 + 0.04 * i, 1.28 + 0.04 * i, t)
			tune(_mirrors[i][1], {"t": now, "on": swell(t, hit - 0.02, hit + 0.04, 1.5, 1.7), "empty": 1.0 if t < hit else smoothstep(0.0, 0.4, out)})
			var u := clampf((t - SHOTS[i]) / TRIP, 0.0, 1.0)
			_shots[i].visible = u > 0.0 and u < 1.0
			var flat := Basis(Vector3.UP, _spin - PI / 2)
			_shots[i].transform = Transform3D(flat.slerp(_seat(i).basis, smoothstep(0.1, 0.9, u)) * Basis(Vector3.UP, TAU * 1.5 * (1.0 - u)), bow(_lip(), _glass_of(i), 44, u))
			bright(_shots[i], 1.0, 1.0)
			tune(_streaks[i], {"head": u, "power": 0.9 * swell(u, 0.02, 0.2, 0.9, 1.0)})
			Forge.dial(_pops[i][0], 0.55 * swell(t, hit - 0.01, hit + 0.02, hit + 0.05, hit + 0.24))
			tune(_pops[i][1], {"t": t - hit})
			var join := smoothstep(1.28, 1.50, t)
			var p := seat.origin.lerp(seat.origin + seat.basis * Vector3(0, 34, 12) * S, out).lerp(Forge.place(_goal.x, _goal.y, 34), join)
			_ghosts[i].transform = Transform3D((_seat(i).basis).slerp(Basis(Vector3.UP, -_roll), join).scaled(Vector3.ONE * lerpf(1.08, 1.0, join)), p + Vector3(0, 24 * sin(join * PI) + i * 0.4, 0) * S)
			_ghosts[i].visible = out > 0.02 and t < 1.50
			bright(_ghosts[i], 1.0, 1.0 + 0.5 * join)
			tune(_tails[i], {"head": join, "power": 0.7 * swell(t, 1.28, 1.36, 1.46, 1.54)})
		_new.visible = t >= 1.48 and t < FREE + 0.05
		_new.transform = Transform3D(Basis(Vector3.UP, -_roll), Forge.place(_goal.x, _goal.y, 0.8 + 32 * (1.0 - smoothstep(1.56, 1.78, t))))
		bright(_new, 1.0, lerpf(1.6, 0.95, smoothstep(1.48, 1.68, t)))
		tune(_shards, {"t": t - 1.48})
		Forge.dial(_halo, 0.26 * swell(t, 1.38, 1.50, 1.58, 1.88))
		_light.light_energy = 0.16 * swell(t, 1.28, 1.48, 1.58, 1.98)
		Forge.dial(_mark, 1.2 * swell(t, 0.4, 0.55, 1.68, 1.98))
		_key.light_energy = 0.55 * swell(t, 0.0, 0.2, 1.88, 2.18)
