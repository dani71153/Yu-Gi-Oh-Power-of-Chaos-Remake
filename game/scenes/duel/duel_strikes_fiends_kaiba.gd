extends RefCounted
## Armas de los demonios de Kaiba: garra del portal (Pen K30), ojo del abismo (K32) y guadaña (K33).

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Mano: un brazo de acero negro sale del portal de su carta, agarra la del rival y la estruja.
class Grasp extends Base.Blow:
	const HIT := 0.76
	const ENDS := 1.9
	const BREAKS := 0.0
	const CRUSH := 0.26                # del agarre a que estalla
	const SIZE := 1.42
	var _arm: Node3D
	var _hand: Node3D
	var _fingers := []                 # por dedo, sus tres nudillos
	var _portal: Node3D
	var _hole: Array = []
	var _spot: Vector2
	var _leds: ShaderMaterial
	var _halo: MeshInstance3D
	var _pop: MeshInstance3D
	var _prey: Node3D
	var _spark: MultiMeshInstance3D
	var _fume: MultiMeshInstance3D
	var _swirl := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.62, 0.20, 1.0)))
		var here := f.root.transform * spot() / S
		_spot = Vector2(here.x + Forge.CENTER_X, here.z)
		_leds = f.lamp_paint(tone.lerp(Color(1.0, 0.4, 0.9), 0.25), 1.5)
		_portal = f.model(["k30 portal"], _build_portal, Transform3D(Basis.IDENTITY, spot()), null, [_leds])
		_arm = f.model(["k30 arm"], _build_arm, Transform3D.IDENTITY, null, [_leds])
		_hand = f.model(["k30 palm"], _build_palm, Transform3D.IDENTITY, null, [_leds])
		for q: Array in [[-13.5, 25, -0.12, 0.92], [-4.6, 28, -0.03, 1.06], [4.6, 28, 0.03, 1.04], [13.5, 25, 0.12, 0.90], [-17.5, 6, -0.95, 0.95]]:
			var joints := []
			var root := f.hub(Vector3(q[0], 0, q[1]) * S, _hand)
			var above := root
			for k in 3:
				var long: float = [17.0, 14.0, 15.0][k] * q[3]
				var joint := f.hub(Vector3.ZERO if k == 0 else Vector3(0, 0, [17.0, 14.0][k - 1] * q[3]) * S, above)
				f.model(["k30 finger", k, q[3]], _build_bone.bind(k, long), Transform3D.IDENTITY, joint, [_leds])
				joints.append(joint)
				above = joint
			_fingers.append([joints, q[2]])
		_halo = f.halo(spot(0, 0, 8), 150, tone, 0.0)
		_pop = f.halo(_end, 190, tone, 0.0)
		for i in 3: _swirl.append(coil(Vector4(6 + i * 5, 34, 2, 5), 1.4, 0.7, tone, _portal, 1.0))
		_spark = sparks(240, _end, {"until": 0.08, "life": 0.6, "reach": 130.0, "spread": 1.3, "tone": tone, "power": 2.2})
		_fume = smoke(50, spot(0, 0, 4), {"tone": Color(0.20, 0.10, 0.30), "loops": true, "until": 99.0, "ring": 24.0, "life": 0.9, "climb": 40.0, "drift": 14.0, "size": 34.0, "power": 0.0})


	func take(art: Texture2D, roll: float) -> void:
		_prey = f.hub()
		var c := f.card(art, _prey)
		c.basis = Basis(Vector3.UP, -roll)
		tune(c, {"still": 1.0, "dim": 0.8, "edge": tone})


	func _build_portal(n: Node3D) -> void:
		var edge := Forge.octagon(25, 35, 9)
		f.add(f.frame(Forge.octagon(34, 45, 12), edge, -2, 3.4, 1.4), black(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(28, 38.4, 10.2), Forge.octagon(26.6, 37, 9.7), 2.6, 4.2, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		f.add(f.well(edge, 46), black(), Transform3D.IDENTITY, n)
		f.add(f.prism(edge, -47, -46), f.slot(0), Transform3D.IDENTITY, n, false)
		for k in 8:   # colmillos hacia dentro
			var a := k * TAU / 8 + PI / 8
			var p := Vector3(cos(a) * 29, 3.4, sin(a) * 39)
			f.add(f.prism(PackedVector2Array([Vector2(-4, 5), Vector2(4, 5), Vector2(0, -9)]), 0, 2.6, 0.8, true), steel(), Transform3D(Basis(Vector3.UP, PI / 2 - a), p * S), n)


	## De la muñeca hacia atras (-Z): placas que se solapan.
	func _build_arm(n: Node3D) -> void:
		var skin := f.metal(Color(0.11, 0.10, 0.15), 0.34, 0.35, 0.8)
		var bone := f.metal(Color(0.26, 0.22, 0.34), 0.28, 0.4, 0.9)
		var lying := Basis(Vector3.RIGHT, PI / 2)
		f.rod(Vector3(0, 0, 4) * S, Vector3(0, 0, -190) * S, 7.5, skin, n)
		for k in 11:
			var z := -6.0 - k * 17.0
			var r := 11.0 + minf(k, 5) * 1.5
			f.add(f.tube(r, r - 2.8, 15, 8), bone if k % 2 == 0 else skin, Transform3D(lying * Basis(Vector3.UP, PI / 8), Vector3(0, 0, z) * S), n)
			f.add(f.tube(r - 2.0, r - 2.0, 1.6, 24), f.slot(0), Transform3D(lying, Vector3(0, 0, z - 8.6) * S), n, false)
			f.add(f.tube(3.2, 0.1, 15 + r * 0.3, 8), bone, Transform3D(Basis(Vector3.RIGHT, -0.75), Vector3(0, r + 3, z - 2) * S), n)
			for s: float in [-1.0, 1.0]: f.add(f.tube(2.2, 0.1, 11, 8), bone, Transform3D(Basis(Vector3.BACK, -s * 1.1) * Basis(Vector3.RIGHT, -0.6), Vector3(s * (r + 1), 3, z - 2) * S), n)


	func _build_palm(n: Node3D) -> void:
		var skin := f.metal(Color(0.11, 0.10, 0.15), 0.34, 0.35, 0.8)
		var bone := f.metal(Color(0.26, 0.22, 0.34), 0.28, 0.4, 0.9)
		f.add(f.prism(PackedVector2Array([Vector2(-12, -6), Vector2(12, -6), Vector2(18, 10), Vector2(18, 27), Vector2(-18, 27), Vector2(-20, 8)]), -5.5, 5, 2.5, true), skin, Transform3D.IDENTITY, n)
		f.add(f.prism(PackedVector2Array([Vector2(-9, -4), Vector2(9, -4), Vector2(14, 10), Vector2(12, 22), Vector2(-12, 22), Vector2(-14, 10)]), 4, 8.6, 1.8, true), bone, Transform3D.IDENTITY, n)
		f.add(f.prism(PackedVector2Array([Vector2(0, -1), Vector2(6, 9), Vector2(0, 19), Vector2(-6, 9)]), 8, 9.8, 0.5, true), f.slot(0), Transform3D.IDENTITY, n, false)
		for x: float in [-13.5, -4.6, 4.6, 13.5]: f.add(f.tube(3.2, 0.1, 11, 8), bone, Transform3D(Basis(Vector3.RIGHT, -0.5), Vector3(x, 9, 24) * S), n)


	func _build_bone(n: Node3D, k: int, long: float) -> void:
		var skin := f.metal(Color(0.11, 0.10, 0.15), 0.34, 0.35, 0.8)
		var bone := f.metal(Color(0.26, 0.22, 0.34), 0.28, 0.4, 0.9)
		var r: float = [4.6, 4.1, 3.6][k]
		f.add(ball(r + 0.5, 14), f.slot(0), Transform3D.IDENTITY, n, false)
		f.add(f.tube(r + 1.0, r + 1.0, 4, 14), bone, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO), n)
		if k < 2:
			put(n, f.box(r * 2, r * 1.8, long - 4, 2), skin, 0, 0, long / 2)
			put(n, f.box(r * 1.5, 2.4, long - 6, 1.2), bone, 0, r * 0.95, long / 2)
		else:   # garra
			f.add(f.tube(3.6, 2.2, long * 0.6, 10), skin, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, long * 0.3) * S), n)
			f.add(f.tube(2.8, 0.1, long * 0.95, 10), chrome(), Transform3D(Basis(Vector3.RIGHT, PI / 2 + 0.30), Vector3(0, -1.4, long * 0.92) * S), n)


	func _portal_hole(open: float) -> void:
		var want := open > 0.02
		if want and _hole.is_empty(): _hole = f.cut(_spot.x, _spot.y, 25, 35)
		elif not want and not _hole.is_empty():
			f.fill(_hole)
			_hole = []


	func close() -> void:
		super()
		_portal_hole(0.0)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.55, ENDS) * _alive())
		var open := swell(t, 0.03, 0.18, 1.52, 1.74) * left
		_portal_hole(open)
		_portal.visible = open > 0.02
		_portal.position = spot(0, 0, lerpf(-4, 0, open))
		_opening(t, 0.6)
		var out := land(t, 0.12, 0.42, 0.4) * (1.0 - smoothstep(1.26, 1.58, t)) * left
		var reach := smoothstep(0.36, 0.64, t) * (1.0 - smoothstep(1.16, 1.42, t))
		var drop := smoothstep(0.64, HIT, t)
		var hold := swell(t, HIT, HIT + 0.10, 1.10, 1.24)
		var lift := smoothstep(HIT + 0.06, HIT + CRUSH, t)
		var high := lerpf(lerpf(-70, 96, out), lerpf(74, 24, drop) + 40 * lift, reach)
		if held: high = maxf(high, _end.y / S + 14)
		var wrist := _path(lerpf(0.06, 0.80, reach) if not held else lerpf(0.06, 0.66, reach), high)
		var root := spot(0, 10 * facing, -34)
		var look := (wrist - root).normalized()
		_arm.transform = Transform3D(_aimed(wrist - look, wrist).scaled_local(Vector3.ONE * SIZE), wrist)
		_arm.visible = out > 0.02
		var pitch := lerpf(-0.9, lerpf(0.10, 0.42, drop), reach) - 0.35 * lift
		_hand.transform = Transform3D((_ahead() * Basis(Vector3.RIGHT, pitch)).scaled_local(Vector3.ONE * SIZE), wrist)
		_hand.visible = _arm.visible
		var shut := lerpf(0.10, 1.0, hold) if not held else 0.2
		shut = lerpf(0.75, shut, smoothstep(0.30, 0.56, t))
		var tremble := 0.03 * sin(now * 70) * swell(t, HIT + 0.05, HIT + 0.10, HIT + CRUSH, HIT + CRUSH + 0.05)
		for i in _fingers.size():
			var joints: Array = _fingers[i][0]
			var side: float = _fingers[i][1]
			var thumb := i == 4
			joints[0].basis = Basis(Vector3.UP, side * (1.0 - 0.5 * hold)) * Basis(Vector3.RIGHT, lerpf(-0.42, 1.05 if not thumb else 0.9, shut) + tremble)
			for k in [1, 2]: joints[k].basis = Basis(Vector3.RIGHT, lerpf(0.16, 1.10, shut) + tremble)
		var burst := t - HIT - CRUSH
		if _prey != null:
			_prey.visible = struck and burst < 0.0
			var squash := smoothstep(HIT + 0.02, HIT + CRUSH, t)
			var grip: Vector3 = _hand.transform * (Vector3(0, -17, 30) * S)
			_prey.transform = Transform3D(Basis(Vector3.UP, 0.5 * squash) * Basis(Vector3.RIGHT, 0.5 * squash) * Basis.from_scale(Vector3(lerpf(1, 0.42, squash), 1, lerpf(1, 0.48, squash))), Forge.place(_ground.x, _ground.y, 1).lerp(grip, squash))
		_pop.position = _end + Vector3(0, 46, 0) * S
		Forge.dial(_pop, 0.6 * swell(burst, 0.0, 0.03, 0.08, 0.32) * _alive())
		_spark.position = _pop.position
		tune(_spark, {"t": burst})
		tune(_fume, {"t": now, "power": 0.30 * open})
		for i in 3: tune(_swirl[i], {"power": 0.9 * open, "turns": 1.4 + 0.3 * sin(now * 3.0 + i)})
		_leds.set_shader_parameter("power", (0.7 + 0.9 * hold + 0.2 * sin(now * 30)) * maxf(open, 0.3))
		Forge.dial(_halo, 0.20 * open)
		_shine.light_energy = 0.30 * swell(t, HIT, HIT + CRUSH, HIT + CRUSH + 0.1, 1.4) * _alive()
		_white.light_energy = 1.0 * out


## Ojo del abismo: ojos pequeños se abren por el camino, y bajo el rival, uno enorme que se traga su carta.
class Eye extends Base.Arm:
	const HIT := 0.56
	const ENDS := 1.85
	const BREAKS := 0.0
	const BIG := 45.0
	const BALL := "shader_type spatial;\nrender_mode unshaded, shadows_disabled;" + Forge.NOISE + """
uniform vec3 look = vec3(0.0, 1.0, 0.0);
uniform float pupil = 0.0;
uniform float t = 0.0;
uniform float power = 1.0;
uniform vec3 tone : source_color;
varying vec3 way;
void vertex() { way = normalize(VERTEX); }
void fragment() {
	vec3 up = abs(look.y) > 0.8 ? vec3(0.0, 0.0, -1.0) : vec3(0.0, 1.0, 0.0);
	vec3 x = normalize(cross(up, look));
	vec3 y = cross(look, x);
	vec2 q = vec2(dot(way, x), dot(way, y));
	float front = step(0.0, dot(way, look));
	float r = length(q) + (1.0 - front) * 2.0;
	float g = atan(q.y, q.x);
	float fiber = noise(vec2(g * 13.0, r * 5.0 - t * 1.4)) * 0.6 + noise(vec2(g * 31.0, r * 11.0 + t)) * 0.4;
	float edge = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	// Blanco del ojo: negro rojizo con venas encendidas.
	vec2 s = way.xz * 5.0 + way.y;
	float a = abs(noise(s * 1.3 + 2.0) * 2.0 - 1.0);
	float b = abs(noise(s * 3.1 + 9.0) * 2.0 - 1.0);
	float vein = smoothstep(0.16, 0.02, a) + 0.6 * smoothstep(0.14, 0.02, b) * smoothstep(1.0, 0.55, r);
	vec3 c = mix(vec3(0.16, 0.02, 0.05), vec3(0.34, 0.07, 0.10), noise(s * 4.0)) + tone * vein * 0.45;
	// Iris de fuego y pupila rasgada.
	float iris = smoothstep(0.68, 0.655, r);
	vec3 fire = mix(tone * 0.16, mix(tone, vec3(1.0, 0.80, 0.35), smoothstep(0.42, 0.10, r)), pow(fiber, 1.3) * 1.5);
	fire *= smoothstep(0.69, 0.50, r) * 0.9 + 0.35;
	c = mix(c, fire, iris);
	c += tone * smoothstep(0.035, 0.0, abs(r - 0.66)) * 0.9;
	float slit = length(q / mix(vec2(0.11, 0.56), vec2(0.50, 0.56), pupil)) + (1.0 - front) * 9.0;
	c += vec3(1.0, 0.75, 0.35) * smoothstep(1.35, 1.0, slit) * iris * 0.9;
	c = mix(c, vec3(0.004, 0.0, 0.006), smoothstep(1.02, 0.94, slit));
	vec2 glint = q - vec2(-0.30, 0.34);
	c += vec3(1.0) * smoothstep(0.11, 0.07, length(glint * vec2(1.0, 1.5))) * 0.85 * front;
	ALBEDO = c * (0.35 + 0.75 * edge) * power;
}
"""
	var _eyes := []                    # {hub, ball, lids: [arriba, abajo], place, size, born}
	var _socket: Node3D
	var _leds: ShaderMaterial
	var _prey: MeshInstance3D
	var _roll := 0.0
	var _rays := []
	var _rubble: MultiMeshInstance3D
	var _dust: MultiMeshInstance3D
	var _suck: MultiMeshInstance3D
	var _halo: MeshInstance3D
	var _wave: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.10, 0.22)))
		_leds = f.lamp_paint(tone.lerp(Color.WHITE, 0.10), 1.3)
		for q: Array in [[0.30, 11.0, 0.14, -13.0], [0.50, 13.5, 0.24, 12.0], [0.70, 15.5, 0.33, -10.0]]:
			_eyes.append(_grow_eye(q[1], q[2], _path(q[0] * (_far - 40.0) / _far, 0, q[3])))
		_eyes.append(_grow_eye(BIG, HIT, Forge.place(goal.x, goal.y)))
		_socket = f.model(["k32 socket"], _build_socket, Transform3D.IDENTITY, null, [_leds])
		_rubble = _chunks(f.box(6.0, 5.0, 5.0, 1.2), 90, {"size": 1.0, "spin": 8.0, "deep": Color(0.07, 0.04, 0.06), "bright": Color(0.38, 0.30, 0.36)})
		_dust = smoke(56, _end + Vector3(0, 2, 0) * S, {"tone": Color(0.30, 0.10, 0.16), "ring": 52.0, "until": 0.25, "life": 0.9, "climb": 26.0, "drift": 34.0, "size": 36.0, "power": 0.36})
		_suck = cubes(GATHER, 80, shades(tone), {"on": 0.0}, _end + Vector3(0, 40, 0) * S)
		_halo = f.halo(_end + Vector3(0, 40, 0) * S, 190, tone, 0.0)
		_wave = f.add(f.ring(30, 1.6), f.ray_paint(tone.lerp(Color.WHITE, 0.3)), Transform3D.IDENTITY, null, false)
		for i in 5: _rays.append(bolt(Vector3.ZERO, Vector3.UP, 3.0, 1.8, tone.lerp(Color.WHITE, 0.25)))


	func take(art: Texture2D, roll: float) -> void:
		_prey = f.card(art)
		_roll = roll
		tune(_prey, {"still": 1.0, "edge": tone})


	func _grow_eye(size: float, born: float, place: Vector3) -> Dictionary:
		var hub := f.hub(place)
		var skin := f.paint(BALL, {"tone": tone})
		var ball_ := f.add(ball(44, 64), skin, Transform3D.IDENTITY, hub, false)
		var lids := []
		for s: float in [-1.0, 1.0]: lids.append(f.model(["k32 lid", s], _build_lid.bind(s), Transform3D.IDENTITY, hub, [_leds]))
		return {"hub": hub, "ball": ball_, "lids": lids, "place": place, "size": size / 45.0, "born": born}


	## Casquete entre dos angulos alrededor del eje X. `s` -1, el de arriba en la pantalla.
	func _strip(radius: float, from: float, to: float, s: float, rim: float) -> Mesh:
		return f._kept(["k32 strip", radius, from, to, s, rim], func() -> Mesh:
			var tool := Forge._start()
			var at_ := func(i: int, k: int, r: float) -> Vector3:
				var g := lerpf(0.16, PI - 0.16, k / 28.0)
				var a := lerpf(from, to, i / 5.0)
				return Vector3(cos(g), sin(g) * sin(a), s * sin(g) * cos(a)) * r * S
			for i in 5:
				for k in 28:
					var q := [at_.call(i, k, radius), at_.call(i, k + 1, radius), at_.call(i + 1, k + 1, radius), at_.call(i + 1, k, radius)]
					var out: Vector3 = (q[0] + q[2]).normalized()
					Forge.face(tool, q, out)
			for k in 28:
				for e: int in [0, 5]:
					var q := [at_.call(e, k, radius), at_.call(e, k + 1, radius), at_.call(e, k + 1, radius - rim), at_.call(e, k, radius - rim)]
					var way: Vector3 = at_.call(1 if e == 0 else 4, k, radius) - at_.call(e, k, radius)
					Forge.face(tool, q, -way.normalized())
			return tool.commit())


	func _build_lid(n: Node3D, s: float) -> void:
		var hide_ := f.metal(Color(0.26, 0.17, 0.24), 0.36, 0.7, 0.85)
		var plum := f.metal(Color(0.40, 0.22, 0.32), 0.32, 0.6, 0.85)
		for i in 5:
			f.add(_strip(46.0 + i * 1.1, -0.12 + i * 0.34, 0.27 + i * 0.34, s, 2.4), hide_ if i % 2 == 0 else plum, Transform3D.IDENTITY, n)
			if i > 0: f.add(_strip(46.4 + i * 1.1, -0.135 + i * 0.34, -0.11 + i * 0.34, s, 1.0), f.slot(0), Transform3D.IDENTITY, n, false)
		# Garras en el borde, como pestañas.
		for k in 11:
			var g := lerpf(0.45, PI - 0.45, k / 10.0)
			var root := Vector3(cos(g), sin(g) * sin(PI / 2 - 0.10), s * sin(g) * cos(PI / 2 - 0.10)) * 51.0
			var out := (root.normalized() * 0.75 + Vector3(0, 0.0, -s * 0.9)).normalized()
			var long := 15.0 - absf(k - 5.0) * 1.0
			f.add(f.tube(2.8, 0.2, long, 8), chrome(), Transform3D(Forge.span(Vector3.ZERO, out).basis, (root + out * long * 0.35) * S), n)


	func _build_socket(n: Node3D) -> void:
		var hide_ := f.metal(Color(0.22, 0.15, 0.21), 0.38, 0.7, 0.85)
		f.add(f.frame(Forge.ngon(58, 24), Forge.ngon(47, 24), 0, 8, 3.0), hide_, Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(53.6, 24), Forge.ngon(52.0, 24), 7, 8.8, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		for k in 12:
			var a := k * TAU / 12
			var out := Vector3(cos(a), 0.42, sin(a)).normalized()
			var long := 24.0 if k % 2 == 0 else 15.0
			f.add(f.tube(5.0, 0.3, long, 10), hide_ if k % 2 == 1 else chrome(), Transform3D(Forge.span(Vector3.ZERO, out).basis, (Vector3(cos(a), 0, sin(a)) * 55 + out * long * 0.4 + Vector3(0, 3, 0)) * S), n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.5, ENDS) * _alive())
		_opening(t)
		var on_ground := 1.0 if _end.y <= 0.0 and not held else 0.0
		var ring := land(t, 0.36, 0.56, 0.6) * (1.0 - smoothstep(1.34, 1.62, t)) * _alive() * on_ground
		_socket.transform = Transform3D(Basis(Vector3.UP, 1.1 * (1.0 - ring)).scaled_local(Vector3.ONE * lerpf(0.72, 1.0, clampf(ring, 0.0, 1.2))), Forge.place(_ground.x, _ground.y, lerpf(-34, 0, ring)))
		_socket.visible = ring > 0.02
		var eat := smoothstep(0.86, 1.04, t) if struck else 0.0
		for i in _eyes.size():
			var one: Dictionary = _eyes[i]
			var big := i == _eyes.size() - 1
			var born: float = one["born"]
			var out := smoothstep(born, born + 0.16, t) * (1.0 - smoothstep(1.30 if big else 0.98 + 0.05 * i, 1.56 if big else 1.20 + 0.05 * i, t))
			out *= ((1.0 if struck else 0.0) * on_ground * _alive()) if big else left
			var open := smoothstep(born + (0.12 if big else 0.06), born + (0.26 if big else 0.18), t) * (1.0 - smoothstep(1.07 if big else 0.86 + 0.05 * i, 1.15 if big else 0.96 + 0.05 * i, t))
			if not big: open *= 1.0 - swell(t, 0.52 + 0.03 * i, 0.55 + 0.03 * i, 0.55 + 0.03 * i, 0.59 + 0.03 * i)
			var hub: Node3D = one["hub"]
			var size: float = one["size"]
			hub.visible = out > 0.01
			hub.transform = Transform3D(Basis.from_scale(Vector3.ONE * size), one["place"] + Vector3(0, lerpf(-60, -12, out) * size, 0) * S)
			for k in 2: one["lids"][k].basis = Basis(Vector3.RIGHT, [-1.0, 1.0][k] * (1.02 if big else 1.16) * open)
			# Miran a quien juega, buscan y se clavan en la carta.
			var look := Vector3(0, 0.90, 0.42 * facing)
			if not big: look = look.lerp(_way3() * 0.62 + Vector3(0, 0.78, 0), smoothstep(born + 0.16, born + 0.30, t))
			else: look += Vector3(0.24 * sin(now * 17.0), 0, 0.10 * cos(now * 21.0)) * (1.0 - smoothstep(0.74, 0.80, t))
			tune(one["ball"], {"look": look.normalized(), "t": now, "pupil": (swell(t, 0.80, 0.96, 1.02, 1.10) if big else 0.12), "power": 1.0})
		var top := _end + Vector3(0, 36, 0) * S
		if _prey != null:
			_prey.visible = struck and eat < 0.995 and not held
			var lift := smoothstep(HIT, HIT + 0.16, t)
			var e := eat * eat
			_prey.transform = Transform3D(toward(0.30 * lift * (1.0 - eat)) * Basis(Vector3.UP, -_roll + 0.06 * sin(now * 60.0) * lift * (1.0 - eat) - 2.6 * e) * Basis.from_scale(Vector3.ONE * lerpf(lerpf(1.0, 0.86, lift), 0.03, e)), Forge.place(_ground.x, _ground.y, lerpf(1.0, 58.0 + 26.0 * smoothstep(0.68, 0.84, t), lift)).lerp(top, e))
			tune(_prey, {"dim": lerpf(f.shade(), 0.95, lift) * (1.0 - 0.5 * e)})
		tune(_rubble, {"t": t - HIT if on_ground > 0.0 and struck else -1.0})
		tune(_dust, {"t": t - 0.40 if on_ground > 0.0 else -1.0})
		tune(_suck, {"t": now, "on": 1.3 * swell(t, 0.80, 0.90, 1.0, 1.10) * on_ground * _alive()})
		Forge.dial(_halo, 0.30 * swell(t, 0.70, 0.84, 1.02, 1.14) * on_ground * _alive())
		_ripple(_wave, (t - 1.07) / 0.34, 0.9, 2.4, 1.3)
		for i in 5:
			var a := i * TAU / 5 + now * 2.0
			var there: Vector3 = _prey.position if _prey != null else top
			tune(_rays[i], {"a": (top + Vector3(cos(a) * 24, -4, sin(a) * 24) * S) / S, "b": there / S, "t": now + i, "power": 1.0 * swell(t, 0.72, 0.78, 0.92, 1.0) * on_ground * _alive()})
		_leds.set_shader_parameter("power", 0.5 + 1.1 * smoothstep(0.3, 0.7, t))
		_shine.light_energy = 0.30 * ring
		_white.light_energy = 1.1 * smoothstep(0.10, 0.3, t) * (1.0 - smoothstep(1.3, 1.6, t))


## Guadaña: sale del humo girando, engancha la carta del rival por detras y la siega de un tiron.
class Scythe extends Base.Tool:
	const HIT := 0.76
	const ENDS := 1.85
	const BREAKS := 0.0
	const REACH := 33.0                # del mango al medio de la hoja
	## Fuego fatuo pegado al filo.
	const WISP := "shader_type spatial;\nrender_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;" + Forge.NOISE + """
uniform vec3 tone : source_color;
uniform float power = 0.0;
uniform float t = 0.0;
void fragment() {
	float n = noise(vec2(UV.x * 9.0 + t * 1.4, UV.y * 4.0 - t * 5.0)) * 0.6 + noise(vec2(UV.x * 22.0, UV.y * 9.0 - t * 8.0)) * 0.4;
	float a = smoothstep(0.25, 0.85, n + 0.75 - 1.15 * UV.y) * smoothstep(0.0, 0.12, UV.x) * smoothstep(1.0, 0.85, UV.x);
	ALBEDO = mix(tone, vec3(1.0), 0.55 * smoothstep(0.35, 0.0, UV.y)) * a * power;
	ALPHA = 0.0;
}
"""
	var _tool: Node3D
	var _side := 1.0
	var _wisp: MeshInstance3D
	var _swing: MeshInstance3D
	var _reap: MeshInstance3D
	var _leds: ShaderMaterial
	var _fume: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _souls: MultiMeshInstance3D
	var _halo: MeshInstance3D
	var _crack: MeshInstance3D
	var _cut: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.62, 0.50, 1.0)))
		_leds = f.lamp_paint(tone.lerp(Color.WHITE, 0.15), 1.3)
		_tool = f.model(["k33 scythe"], _build_scythe, Transform3D.IDENTITY, null, [_leds])
		_wisp = _flame_edge()
		# Abanico del giro al salir, y rastro ancho del tiron.
		_swing = _fan(func(u: float) -> Array:
			var a := lerpf(-3.9, 0.0, u)
			return [spot(0, 0, 40), _ahead() * Vector3(sin(a), 0, cos(a))], 26.0, 74.0, tone, 48)
		_reap = _tail_of_light()
		_fume = smoke(56, spot(0, 0, 6), {"tone": Color(0.13, 0.10, 0.20), "loops": true, "until": 99.0, "ring": 26.0, "life": 0.9, "climb": 34.0, "drift": 22.0, "size": 40.0, "power": 0.0})
		_spark = sparks(110, _end + Vector3(0, 6, 0) * S, {"until": 0.12, "life": 0.5, "reach": 150.0, "spread": 0.9, "way": Vector3(-_way.x, 0.55, -_way.y), "tone": tone, "power": 0.9})
		_souls = cubes(RISE, 90, shades(tone), {"shape": Vector3(26, 37, 90), "on": 0.0}, Forge.place(goal.x, goal.y, 2))
		_halo = f.halo(_end + Vector3(0, 10, 0) * S, 160, tone, 0.0)
		_crack = _floor(Vector2(150, 150), Base.CRACKS, {"tone": tone})
		_cut = f.add(f.prism(poly([[-58, 0], [0, -1.7], [58, 0], [0, 1.7]]), 0, 0.7, 0.1, true), f.ray_paint(tone.lerp(Color.WHITE, 0.7)), Transform3D(_ahead(), Forge.place(goal.x, goal.y, 4)), null, false)


	func take(art: Texture2D, roll: float) -> void:
		var a := atan2(_way.y, _way.x)
		_slice(art, roll, [[a, 1.0], [a + 0.34, -13.0], [a - 0.30, 13.0]])


	## Hoja y mango tumbados en XZ: el mango por Z, la hoja sale en z=+44 hacia -X y se curva hacia atras.
	func _build_scythe(n: Node3D) -> void:
		var blade := f.metal(Color(0.86, 0.87, 0.98), 0.26, 0.3, 0.75)
		var black_ := f.metal(Color(0.10, 0.09, 0.14), 0.32, 0.5, 0.85)
		var bone := f.metal(Color(0.56, 0.52, 0.48), 0.44, 0.7, 0.35)
		# Hoja: filo claro por dentro, lomo negro con dientes por fuera.
		f.add(f.prism(moon(Vector2(6, 52), Vector2(-46, 62), Vector2(-88, 2), Vector2(-52, 36), Vector2(4, 32)), -1.0, 1.0, 0.7, true), blade, Transform3D.IDENTITY, n)
		f.add(f.prism(moon(Vector2(8, 55), Vector2(-46, 66), Vector2(-86, 8), Vector2(-49, 52), Vector2(6, 45)), -2.2, 2.2, 0.8, true), black_, Transform3D.IDENTITY, n)
		f.add(f.prism(moon(Vector2(2, 46.5), Vector2(-47, 53.5), Vector2(-82, 8), Vector2(-49, 51), Vector2(2, 45.2)), 1.4, 2.9, 0.1, true), f.slot(0), Transform3D.IDENTITY, n, false)
		for k in 5:
			var u := 0.12 + k * 0.17
			var p := Vector2(8, 55).lerp(Vector2(-46, 66), u).lerp(Vector2(-46, 66).lerp(Vector2(-86, 8), u), u)
			var out := Vector2(-0.35 - 0.6 * u, 1.0 - 0.7 * u).normalized()
			f.add(f.tube(3.2, 0.2, 12 - k, 8), chrome(), Transform3D(Forge.span(Vector3.ZERO, Vector3(out.x, 0, out.y)).basis, Vector3(p.x + out.x * 3, 0, p.y + out.y * 3) * S), n)
		# Cabeza: craneo de cabra con cuernos y ojos encendidos.
		f.add(f.prism(poly([[-9, 58], [9, 58], [12, 48], [7, 36], [4.6, 26], [-4.6, 26], [-7, 36], [-12, 48]]), -5, 7, 3.6, true), bone, Transform3D.IDENTITY, n)
		for s: float in [-1.0, 1.0]:
			f.add(f.prism(half([[2.2, 45], [8.6, 49], [8.0, 43], [4, 40]], s), 6.0, 7.8, 0.3, true), f.slot(0), Transform3D.IDENTITY, n, false)
			f.add(f.prism(moon(Vector2(s * 5, 57), Vector2(s * 10, 74), Vector2(s * 27, 78), Vector2(s * 17, 68), Vector2(s * 11, 53)), 0, 5, 2.0, true), black_, Transform3D.IDENTITY, n)
		# Mango: hueso y acero, con vueltas de cuero y contera en punta.
		var pts := []
		for k in 25: pts.append(Vector3(4.0 * sin(k / 24.0 * PI * 1.6), 0, lerpf(34, -78, k / 24.0)) * S)
		f.add(Forge.hose(pts, 2.9, 14), black_, Transform3D.IDENTITY, n)
		for k in 12:
			var p: Vector3 = pts[2 + k * 2 if k < 11 else 23]
			f.add(f.ring(3.2, 0.9, 18), bone if k % 3 != 0 else chrome(), Transform3D(Basis(Vector3.RIGHT, PI / 2), p), n)
		for k: int in [5, 11, 17]: f.add(f.ring(3.6, 0.6, 18), f.slot(0), Transform3D(Basis(Vector3.RIGHT, PI / 2), pts[k]), n, false)
		f.add(f.tube(0.2, 3.4, 16, 12), chrome(), Transform3D(Basis(Vector3.RIGHT, PI / 2), (pts[24] as Vector3) + Vector3(0, 0, -7) * S), n)


	func _flame_edge() -> MeshInstance3D:
		var tool := Forge._start()
		for i in 31:
			var u := i / 30.0
			var in_ := Vector2(4, 32).lerp(Vector2(-52, 36), u).lerp(Vector2(-52, 36).lerp(Vector2(-88, 2), u), u)
			for k in 2:
				tool.set_uv(Vector2(u, k))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(Vector3(in_.x, 1.4 + 2.0 * k, in_.y - k * (20.0 - 7.0 * u)) * S)
		for i in 30:
			for j: int in [0, 1, 3, 0, 3, 2]: tool.add_index(i * 2 + j)
		return f.add(tool.commit(), f.paint(WISP, {"tone": tone}), Transform3D.IDENTITY, _tool, false)


	## Barrido del tiron: de detras de la carta hacia su dueño, tan ancho como la hoja.
	func _tail_of_light() -> MeshInstance3D:
		var tool := Forge._start()
		for i in 25:
			var u := i / 24.0
			for k in 13:
				var x := k / 12.0
				tool.set_uv(Vector2(u, x))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(Vector3(lerpf(-46, 40, x), 0, lerpf(34, -46, u) + 14.0 * sin(x * PI)) * S)
		for i in 24:
			for k in 12:
				var q := i * 13 + k
				for j: int in [q, q + 1, q + 14, q, q + 14, q + 13]: tool.add_index(j)
		return f.add(tool.commit(), f.paint(FAN.replace("float tip = smoothstep(0.55, 0.97, UV.y) * smoothstep(1.0, 0.985, UV.y);", "float tip = smoothstep(0.16, 0.0, back) * smoothstep(0.0, 0.1, UV.y) * smoothstep(1.0, 0.9, UV.y); a *= smoothstep(0.0, 0.2, UV.y) * smoothstep(1.0, 0.8, UV.y);"), {"tone": tone, "long": 0.85}), Transform3D(_ahead(), Forge.place(_ground.x, _ground.y, 5)), null, false)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.5, ENDS) * _alive())
		_opening(t)
		var up := smoothstep(0.05, 0.26, t) * (1.0 - smoothstep(1.24, 1.54, t)) * left
		var spin := -3.9 * (1.0 - smoothstep(0.05, 0.40, t)) + 0.35 * swell(t, 0.36, 0.46, 0.48, 0.60)
		var go := smoothstep(0.42, 0.64, t)
		var pull := 1.0 - pow(1.0 - clampf((t - HIT + 0.05) / 0.22, 0.0, 1.0), 2.4) if t > HIT - 0.05 else 0.0
		if held: pull *= 0.25
		var home := smoothstep(1.06, 1.44, t)
		# La hoja (z=+44 en la herramienta) acaba detras de la carta y vuelve cruzandola.
		var along := lerpf(-8.0, _far - 44.0 + 34.0, go) - 62.0 * pull - 34.0 * home
		var high := lerpf(lerpf(4, 52, up), 62.0, sin(go * PI)) * (1.0 - smoothstep(0.60, 0.71, t)) + 7.0 * smoothstep(0.60, 0.71, t) + 34.0 * smoothstep(0.98, 1.2, t)
		var mid := _path(along / _far, high) + _side3() * REACH * S * smoothstep(0.30, 0.60, t)
		if held: mid.y += _end.y
		var dip := 0.26 * swell(t, 0.52, 0.64, 0.68, HIT) - 0.10 * pull
		_tool.transform = Transform3D((_ahead() * Basis(Vector3.UP, spin) * Basis(Vector3.RIGHT, dip) * Basis(Vector3.BACK, 0.16)).scaled_local(Vector3.ONE * maxf(up, 0.01) * 0.98), mid)
		_tool.visible = up > 0.02
		tune(_wisp, {"t": now, "power": 0.9 * swell(t, 0.22, 0.40, 1.0, 1.4) * left})
		tune(_swing, {"head": smoothstep(0.05, 0.40, t), "long": 0.75, "power": 1.0 * swell(t, 0.08, 0.16, 0.34, 0.50) * left})
		tune(_reap, {"head": pull * 1.02, "power": 1.5 * swell(t, HIT - 0.05, HIT, HIT + 0.10, HIT + 0.32) * _alive() * (1.0 if _end.y <= 0.0 else 0.0)})
		_fume.position = mid
		tune(_fume, {"t": now, "power": 0.50 * swell(t, 0.02, 0.14, 0.52, 0.9) * left})
		tune(_spark, {"t": t - HIT})
		tune(_souls, {"t": now, "on": 1.2 * swell(t, HIT, HIT + 0.08, 1.05, 1.3) * _alive()})
		Forge.dial(_halo, 0.20 * swell(t, HIT - 0.03, HIT + 0.03, HIT + 0.08, HIT + 0.35) * _alive())
		tune(_crack, {"open": 0.8 * smoothstep(0.66, 0.78, t) * _alive(), "age": smoothstep(0.9, 1.45, t)})
		_crack.visible = _end.y <= 0.0
		var shine := swell(t, HIT - 0.01, HIT + 0.03, HIT + 0.08, HIT + 0.24)
		_cut.scale = Vector3(lerpf(0.4, 1.1, smoothstep(HIT - 0.01, HIT + 0.06, t)), 1, 1.0)
		Forge.dial(_cut, 1.4 * shine * _alive() if _end.y <= 0.0 else 0.0)
		if not _parts.is_empty(): _reaped(t - HIT - BREAKS if struck else -1.0)
		_shine.light_energy = 0.18 * swell(t, HIT, HIT + 0.03, 1.0, 1.4) * _alive()
		_white.light_energy = 1.0 * up


	## Los trozos se van con el tiron, hacia quien siega.
	func _reaped(age: float) -> void:
		var u := clampf(age / 0.66, 0.0, 1.0)
		var run := 1.0 - pow(1.0 - u, 2.0)
		for i in _parts.size():
			var part: Array = _parts[i]
			var from: Vector3 = part[1]
			var near := 1.0 if from.dot(_way3()) < 0.0 else 0.35
			var out := from.normalized() * 16.0 * run - _way3() * 40.0 * run * near
			part[0].visible = age >= 0.0 and u < 1.0
			part[0].position = Forge.place(_ground.x + from.x + out.x, _ground.y + from.z + out.z, 1.0 + 34.0 * sin(u * PI) * near)
			part[0].basis = Basis(Vector3(from.z, 0.2, -from.x).normalized(), -1.0 * run * near) * (part[2] as Basis)
		_cards.set_shader_parameter("gone", smoothstep(0.40, 1.0, u))
		_cards.set_shader_parameter("heat", 1.0 - 0.5 * u)
