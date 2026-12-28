extends RefCounted
## Magias de Kaiba que traen monstruos (Pen de Kaiba, K31): las tumbas de The Shallow Grave y los espejos de Elegant
## Egotist. Premature Burial sigue con la impresora (duel_machines_trade_kaiba.gd). Las monta
## duel_spell_exclusive_kaiba.gd.

const Kit := preload("res://scenes/duel/duel_magic_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## En cada campo se corre una losa, sube una plataforma con la carta boca abajo y la losa vuelve.
class Shallow extends Kit:
	const FREE := 1.56
	const ENDS := 1.9
	const CUES := [[0.05, "equip"], [0.26, "card_move"], [0.56, "card_move"], [1.10, "card_attacked_brake"]]
	const GHOST := Color(0.40, 1.0, 0.55)
	var _hole: Pit
	var _slab: Node3D
	var _rim: Node3D
	var _lift: Node3D
	var _mark: Node3D
	var _card: Node3D
	var _mist: MultiMeshInstance3D
	var _glow: OmniLight3D
	var _bits: MultiMeshInstance3D
	var _motes: MultiMeshInstance3D
	var _leds: ShaderMaterial
	var _source: Array
	var _roll := 0.0
	var _side := 1.0                   # la losa se aparta hacia fuera de la mesa de cada uno


	func _init(forge: Forge, place: Vector2, texture: Texture2D, roll: float, tomb: Vector2, from: Vector2, ground: Texture2D) -> void:
		super(forge, place, GHOST)
		_source = frame_light(from, tone)
		_roll = roll
		_side = -1.0 if place.y > 300.0 else 1.0
		_leds = f.lamp_paint(GHOST, 1.2)
		_hole = pit(place, 60.0, ground, Vector2(40, 32), 1.0)
		_slab = f.model(["grave slab"], _build_slab, Transform3D.IDENTITY, null, [_leds])
		_rim = f.model(["grave rim"], _build_rim, Transform3D.IDENTITY, null, [_leds])
		_lift = f.model(["grave lift"], _build_lift, Transform3D.IDENTITY, null, [_leds])
		_mark = f.model(["grave mark"], _build_mark, Transform3D.IDENTITY, null, [_leds])
		_card = flying(texture)
		_mist = smoke(54, spot(0, 0, 2), {"tone": Color(0.30, 0.62, 0.40), "loops": true, "until": 1.1, "ring": 26.0, "life": 0.8, "climb": 40.0, "drift": 26.0, "size": 38.0, "power": 0.34})
		_glow = f.lamp(spot(0, 0, 20), GHOST, 0.0, 1.5)
		_bits = shred(texture, tomb, 0.0, place, {"melt": 0.24, "trip": 0.46, "arch": 50.0})
		_motes = cubes(RISE, 60, shades(GHOST), {"shape": Vector3(34, 26, 90), "power": 0.9}, spot())
		key(0, 100, 220, 5.4)


	func _build_rim(n: Node3D) -> void:
		f.add(f.frame(Forge.octagon(51, 43, 13), Forge.octagon(41, 33, 10), 0, 7, 2.6), f.metal(Color(0.34, 0.38, 0.43), 0.5, 0.9, 0.7), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(42.6, 34.6, 10.4), Forge.octagon(41, 33, 10), 6.6, 7.8, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		for i in 26:   # cascotes alrededor
			var a := i * 0.2417
			var r := 1.0 + 0.10 * sin(i * 7.0)
			f.add(f.box(6 + 4 * absf(sin(i * 3.1)), 5 + 3 * absf(sin(i * 1.7)), 6 + 3 * absf(cos(i * 2.3)), 1.6), f.metal([Color(0.24, 0.27, 0.32), Color(0.34, 0.33, 0.31), Color(0.18, 0.20, 0.25)][i % 3], 0.75, 0.9, 0.35), Transform3D(Basis(Vector3(sin(i), 1, cos(i)).normalized(), i * 1.9), Vector3(cos(a) * 55 * r, 2, sin(a) * 47 * r) * S), n)


	func _build_slab(n: Node3D) -> void:
		f.add(f.prism(Forge.octagon(47, 38, 11), 0, 8, 2.6, true), f.metal(Color(0.42, 0.47, 0.53), 0.45, 0.8, 0.75), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(40, 31, 8), Forge.octagon(37, 28, 7), 7.6, 9.2, 0.6), dark(), Transform3D.IDENTITY, n)
		put(n, f.box(48, 1.6, 4.4, 0.6), f.slot(0), 0, 8.6, 0, Basis.IDENTITY, false)
		put(n, f.box(4.4, 1.6, 28, 0.6), f.slot(0), -8, 8.6, 0, Basis.IDENTITY, false)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]: stud(Vector3(sx * 34, 8, sz * 26) * S, 2.6, n)


	func _build_lift(n: Node3D) -> void:
		put(n, f.box(76, 5, 58, 5), steel(), 0, 0, 0)
		f.add(f.frame(Forge.octagon(37, 28, 6), Forge.octagon(35.4, 26.4, 5.6), 2, 3.2, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		f.add(f.tube(9, 9, 60, 20), chrome(), Transform3D(Basis.IDENTITY, Vector3(0, -32, 0) * S), n)


	func _build_mark(n: Node3D) -> void:
		var arch := []
		for k in 11:
			var a := PI * k / 10.0
			arch.append([cos(a) * 15, 30 + sin(a) * 13])
		f.add(sheet([[-15, 0], [15, 0]] + arch, 8.0, 1.8), f.metal(Color(0.38, 0.43, 0.49), 0.5, 0.9, 0.7), Transform3D(UPRIGHT, Vector3.ZERO), n)
		put(n, f.box(40, 6, 16, 2.6), dark(), 0, 2, 0)
		for q: Array in [[26.0, 2.6, 20.0], [30.0, 12.0, 2.6]]:
			put(n, sheet([[-q[1] / 2, -q[2] / 2], [q[1] / 2, -q[2] / 2], [q[1] / 2, q[2] / 2], [-q[1] / 2, q[2] / 2]], 1.4, 0.3), f.slot(0), 0, q[0], 4.4, UPRIGHT, false)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 1.5, 1.85))
		dial_frame(_source, swell(t, 0.0, 0.1, 0.5, 0.9))
		_key.light_energy = 0.60 * swell(t, 0.0, 0.2, 1.4, 1.75)
		var up := land(t, 0.0, 0.20, 0.4) * (1.0 - smoothstep(1.30, 1.54, t))
		var open := smoothstep(0.24, 0.46, t) * (1.0 - smoothstep(1.02, 1.22, t))
		_hole.pose(1.0 if t > 0.18 and t < 1.24 else 0.0)
		_rim.position = spot(0, 0, lerpf(-14, 0, up))
		_rim.visible = up > 0.02
		_slab.transform = Transform3D(Basis(Vector3.UP, 0.32 * _side * open), spot(66.0 * _side * open, 22 * open, lerpf(-14, 7.4, up) + 3.0 * sin(open * PI)))
		_slab.visible = up > 0.02
		_mark.transform = Transform3D(Basis(Vector3.RIGHT, -0.36), spot(-24 * _side, -44, lerpf(-60, 2, up)))
		_mark.visible = up > 0.05
		var settle := smoothstep(0.98, 1.10, t)
		var high := lerpf(-52, 14, smoothstep(0.52, 0.92, t))
		_lift.position = spot(0, 0, high - 4 - 70 * settle)
		_lift.visible = t > 0.24 and t < 1.24
		# Con la losa otra vez en su sitio, la tumba se hunde y deja la carta en la mesa.
		_card.transform = Transform3D(Basis(Vector3.UP, -_roll), spot(0, 0, lerpf(high + 10.0 * sin(settle * PI) + 6.0 * settle, 0.8, smoothstep(1.30, 1.54, t))))
		_card.visible = t > 0.50 and t < FREE + 0.05
		bright(_card, 1.0, 0.95)
		tune(_bits, {"t": t - 0.10})
		tune(_mist, {"t": t - 0.26})
		_glow.light_energy = 0.14 * open
		tune(_motes, {"t": now, "on": open})


## Tres espejos de cuerpo entero detras de Harpie Lady: sale un reflejo de cada uno y se juntan en las Hermanas.
class Egotist extends Kit:
	const FREE := 1.42
	const ENDS := 1.95
	const CUES := [[0.05, "equip"], [0.36, "cursor"], [0.60, "card_move"], [1.10, "card_normal_brake"]]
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
	var _leds: ShaderMaterial
	var _new: Node3D
	var _source: Array
	var _roll := 0.0
	var _shards: MultiMeshInstance3D
	var _halo: MeshInstance3D
	var _glow: OmniLight3D
	var _mark: MeshInstance3D
	var _tails := []
	var _goal: Vector2


	## Los espejos salen detras de `mirror`, la casilla de quien se mira; `art` es su carta.
	func _init(forge: Forge, place: Vector2, texture: Texture2D, roll: float, mirror: Vector2, art: Texture2D, from: Vector2) -> void:
		super(forge, mirror, Color(1.0, 0.45, 0.80))
		_source = frame_light(from, tone)
		_goal = place
		_roll = roll
		_leds = f.lamp_paint(tone, 1.0)
		for i in 3:
			var hub_ := f.model(["ego mirror", i == 1], _build_mirror.bind(i == 1), Transform3D.IDENTITY, null, [_leds])
			_mirrors.append([hub_, pane(56, 82, MIRROR, {"art": art, "tone": tone}, Transform3D(Basis.IDENTITY, Vector3(0, 3.4, 0) * S), hub_)])
			_ghosts.append(flying(art))
			var start := _seat(i).origin
			var pts := []
			for k in 24:
				var u := k / 23.0
				pts.append(start.lerp(Forge.place(_goal.x, _goal.y, 34), u) + Vector3(0, 30 * sin(u * PI), 0) * S)
			_tails.append(trail(pts, 2.4, tone, 0.7))
		_new = flying(texture)
		_mark = outline(_goal, tone, Vector2(45, 34) if absf(sin(roll)) > 0.5 else Vector2(34, 45), 1.6)
		var die: Mesh = f._kept(["die"], func() -> Mesh: return BoxMesh.new())
		_shards = _swarm(die, 90, f.paint(SHARDS, {"tone": tone}), [Color.WHITE], [], null, Forge.place(_goal.x, _goal.y, 30))
		_halo = f.halo(Forge.place(_goal.x, _goal.y, 24), 220, tone, 0.0)
		_glow = f.lamp(Forge.place(_goal.x, _goal.y, 60), tone, 0.0, 2.0)
		key(0, 90, 210, 5.0)


	func _seat(i: int) -> Transform3D:
		var s := i - 1
		return Transform3D(Basis(Vector3.UP, -0.42 * s) * Basis(Vector3.RIGHT, 0.62), spot(s * 78.0, -76.0 + 16.0 * absf(s), 52))


	## Marco tumbado como una carta: la cara mira a +Y y el pie va a +Z.
	func _build_mirror(n: Node3D, tall: bool) -> void:
		var crest := f.metal(Color(0.86, 0.60, 0.74), 0.28, 0.4, 0.85)
		f.add(f.frame(Forge.octagon(36, 49, 8), Forge.octagon(28, 41, 4), -4, 5, 2.4), shell(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(33.4, 46.4, 7), Forge.octagon(31.8, 44.8, 6.4), 4.6, 5.8, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		f.add(f.prism(Forge.octagon(33, 46, 7), -6, -3, 0.6, true), dark(), Transform3D.IDENTITY, n)
		for s: float in [-1.0, 1.0]:   # alas en la coronacion y bisagras
			for k in 3 if tall else 2:
				f.add(f.prism(PackedVector2Array([Vector2(0, 0), Vector2(s * (26 - k * 6), -13 - k * 5), Vector2(s * (17 - k * 4), 1)]) if s > 0 else PackedVector2Array([Vector2(s * (17 - k * 4), 1), Vector2(s * (26 - k * 6), -13 - k * 5), Vector2(0, 0)]), -1, 2.2 + k, 0.7, true), crest if k % 2 == 0 else steel(), Transform3D(Basis.IDENTITY, Vector3(s * 3, 0, -48) * S), n)
			for z: float in [-26.0, 26.0]: f.add(f.tube(3.4, 3.4, 15, 16), chrome(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(s * 38, 0, z) * S), n)
		f.add(f.prism(PackedVector2Array([Vector2(0, -9), Vector2(6, 0), Vector2(0, 9), Vector2(-6, 0)]), 2, 8, 2.4, true), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 0, -49) * S), n, false)
		put(n, f.box(46, 11, 13, 4), steel(), 0, 0, 52)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 1.65, 1.95))
		dial_frame(_source, swell(t, 0.0, 0.1, 0.5, 0.9))
		var leave := smoothstep(1.40, 1.68, t)
		var on := swell(t, 0.26, 0.42, 1.2, 1.4)
		for i in 3:
			var up := land(t, 0.05 * absf(i - 1), 0.24 + 0.05 * absf(i - 1), 0.35) * (1.0 - leave)
			var seat := _seat(i)
			seat.origin.y = lerpf(-0.9, seat.origin.y, up)
			_mirrors[i][0].transform = seat
			_mirrors[i][0].visible = up > 0.02
			var out := smoothstep(0.52 + 0.05 * i, 0.86 + 0.05 * i, t)
			tune(_mirrors[i][1], {"t": now, "on": on, "empty": smoothstep(0.0, 0.4, out)})
			var join := smoothstep(0.90, 1.12, t)
			var ahead := seat.origin + seat.basis * Vector3(0, 34, 12) * S
			var p := seat.origin.lerp(ahead, out).lerp(Forge.place(_goal.x, _goal.y, 34), join)
			_ghosts[i].transform = Transform3D((_seat(i).basis).slerp(Basis(Vector3.UP, -_roll), join).scaled(Vector3.ONE * lerpf(1.08, 1.0, join)), p + Vector3(0, 24 * sin(join * PI) + i * 0.4, 0) * S)
			_ghosts[i].visible = out > 0.02 and t < 1.12
			bright(_ghosts[i], 1.0, 1.0 + 0.5 * join)
			tune(_tails[i], {"head": join, "power": 0.7 * swell(t, 0.90, 0.98, 1.08, 1.16)})
		_new.visible = t >= 1.10 and t < FREE + 0.05
		_new.transform = Transform3D(Basis(Vector3.UP, -_roll), Forge.place(_goal.x, _goal.y, 0.8 + 32 * (1.0 - smoothstep(1.18, 1.40, t))))
		bright(_new, 1.0, lerpf(1.6, 0.95, smoothstep(1.10, 1.30, t)))
		tune(_shards, {"t": t - 1.10})
		Forge.dial(_halo, 0.26 * swell(t, 1.0, 1.12, 1.2, 1.5))
		_glow.light_energy = 0.16 * swell(t, 0.9, 1.1, 1.2, 1.6)
		Forge.dial(_mark, 1.2 * swell(t, 0.4, 0.55, 1.3, 1.6))
		_key.light_energy = 0.55 * swell(t, 0.0, 0.2, 1.5, 1.8)
