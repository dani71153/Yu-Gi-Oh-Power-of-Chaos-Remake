extends RefCounted
## Armas de las rocas de Kaiba: bola de demolicion (Pen K30), picos (K32) y puño de golem (K33).

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Bola de demolicion: una pluma sale de la carta, la bola coge vuelo y aplasta la del rival.
class Wrecker extends Base.Blow:
	const HIT := 0.76
	const ENDS := 1.95
	const BREAKS := 0.0
	const LINKS := 11
	const CHAIN := 104.0
	var _base: Node3D
	var _boom: Node3D
	var _ball: Node3D
	var _links := []
	var _leds: ShaderMaterial
	var _crack: MeshInstance3D
	var _rocks: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _dust: MultiMeshInstance3D
	var _wave: MeshInstance3D
	var _cable: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.62, 0.18)))
		_leds = f.lamp_paint(tone, 1.3)
		_base = f.model(["k30 crane"], _build_base, Transform3D.IDENTITY, null, [_leds])
		_boom = f.model(["k30 jib"], _build_jib, Transform3D.IDENTITY, null, [_leds])
		_ball = f.model(["k30 wreck"], _build_ball, Transform3D.IDENTITY, null, [_leds])
		for i in LINKS: _links.append(f.model(["k30 link"], _build_link, Transform3D.IDENTITY))
		var floor_ := PlaneMesh.new()
		floor_.size = Vector2(200, 200) * S
		_crack = f.add(floor_, f.paint(Base.CRACKS, {"tone": tone}), Transform3D(Basis.IDENTITY, Forge.place(goal.x, goal.y, 1.8)), null, false)
		_rocks = _chunks(f.box(8.5, 7.5, 7.0, 1.6), 110, {"size": 0.7 if shield else 1.05, "spin": 9.0, "deep": Color(0.16, 0.14, 0.13), "bright": Color(0.72, 0.66, 0.58)})
		_spark = sparks(110, _end + Vector3(0, 5, 0) * S, {"until": 0.06, "life": 0.6, "reach": 140.0, "fall": 60.0, "spread": 1.0, "wide": 0.7, "tone": tone, "power": 1.0})
		_dust = smoke(70, _end + Vector3(0, 4, 0) * S, {"tone": Color(0.55, 0.49, 0.42), "ring": 30.0, "until": 0.12, "life": 0.95, "climb": 24.0, "drift": 74.0, "size": 46.0, "power": 0.34})
		_wave = f.add(f.ring(30, 1.8), f.ray_paint(tone.lerp(Color.WHITE, 0.3)), Transform3D.IDENTITY, null, false)
		_cable = strut(1.1, steel())


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.5, 3.0], [2.0, -2.0], [1.25, 6.0]])


	func _build_base(n: Node3D) -> void:
		f.add(f.prism(Forge.octagon(30, 36, 11), 0, 7, 2.2, true), dark(), Transform3D.IDENTITY, n)
		f.add(f.tube(19, 17, 9, 36), steel(), Transform3D(Basis.IDENTITY, Vector3(0, 11, 0) * S), n)
		f.add(f.ring(18.4, 0.9, 40), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 15.4, 0) * S), n, false)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]: stud(Vector3(sx * 23, 7, sz * 28) * S, 2.2, n)
			stripes(n, sx * 25.4, 7.3, 0, 4, 30, Basis.IDENTITY)


	## Pluma en celosia: del giro (origen) a la punta, 100 hacia +Z.
	func _build_jib(n: Node3D) -> void:
		var paint := hazard()
		put(n, f.box(24, 18, 26, 4), shell(), 0, 2, -8)
		put(n, f.box(18, 14, 16, 3), dark(), 0, 1, -24)
		put(n, f.box(14, 1.4, 2.4, 0.3), f.slot(0), 0, 11.4, -4, Basis.IDENTITY, false)
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]: f.rod(Vector3(sx * 7, sy * 6, 2) * S, Vector3(sx * 3.4, sy * 3, 98) * S, 1.5, paint, n)
			for k in 7:
				var a := 2.0 + k * 13.7
				var wide := func(z: float) -> float: return lerpf(7.0, 3.4, (z - 2) / 96.0)
				f.rod(Vector3(sx * wide.call(a), -6 * wide.call(a) / 7.0, a) * S, Vector3(sx * wide.call(a + 13.7), 6 * wide.call(a + 13.7) / 7.0, a + 13.7) * S, 0.9, paint, n)
				f.rod(Vector3(-sx * wide.call(a), 6 * wide.call(a) / 7.0, a) * S, Vector3(sx * wide.call(a + 13.7), 6 * wide.call(a + 13.7) / 7.0, a + 13.7) * S, 0.9, paint, n)
		f.add(f.tube(6.6, 6.6, 5, 24), steel(), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, 0, 100) * S), n)
		f.add(f.tube(3.0, 3.0, 9, 18), f.slot(0), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, 0, 100) * S), n, false)


	## Bola: roca de hierro con puas y argolla arriba (+Y).
	func _build_ball(n: Node3D) -> void:
		var iron := f.metal(Color(0.24, 0.23, 0.23), 0.46, 0.9, 0.85)
		f.add(ball(21, 40), iron, Transform3D.IDENTITY, n)
		f.add(f.ring(21.0, 2.0, 48), steel(), Transform3D.IDENTITY, n)
		f.add(f.ring(21.6, 0.7, 48), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 2.8, 0) * S), n, false)
		f.add(f.ring(21.6, 0.7, 48), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, -2.8, 0) * S), n, false)
		for p: Vector3 in globe(22):
			if p.y > 0.86 or absf(p.y) < 0.14: continue
			f.add(f.tube(4.4, 0.4, 9.5, 8), chrome(), Transform3D(Forge.span(Vector3.ZERO, p).basis, p * 24.5 * S), n)
		f.add(f.tube(7, 5, 6, 20), steel(), Transform3D(Basis.IDENTITY, Vector3(0, 21.5, 0) * S), n)
		f.add(f.ring(4.4, 1.5, 24), chrome(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 27, 0) * S), n)


	func _build_link(n: Node3D) -> void:
		f.add(f.frame(Forge.octagon(3.0, 5.6, 2.2), Forge.octagon(1.4, 4.0, 1.4), -0.9, 0.9, 0.5), chrome(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.66, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.04, 0.32, 0.4) * (1.0 - smoothstep(1.34, 1.64, t)) * left
		var out := Vector3(_way.x, 0, _way.y)
		_base.transform = Transform3D(Basis.IDENTITY, spot(0, 0, lerpf(-26, 0, up)))
		_base.visible = up > 0.02
		var pivot := spot(0, 0, lerpf(-30, 26, up))
		# La punta queda a media distancia: la bola, con la cadena tirante, llega justo a la carta.
		var hit := _end + Vector3(0, 18, 0) * S
		var tip := pivot + (out * 74 + Vector3(0, 100, 0)) * S * maxf(up, 0.05)
		_boom.transform = Transform3D(_aimed(pivot, tip).scaled_local(Vector3(1.05, 1.05, (tip - pivot).length() / S / 100.0)), pivot)
		_boom.visible = up > 0.02
		var chain := (hit - tip).length() / S
		var ends := atan2((hit - tip).dot(out), tip.y - hit.y)
		# Coge vuelo hacia atras, cae acelerando y rebota poco.
		var angle := lerpf(0.0, -1.15, smoothstep(0.24, 0.52, t))
		if t > 0.52: angle = lerpf(-1.15, ends, pow(clampf((t - 0.52) / (HIT - 0.52), 0.0, 1.0), 1.9))
		var after := maxf(t - HIT, 0.0)
		if after > 0.0: angle = ends - 0.24 * sin(minf(after * 4.2, PI)) * exp(-after * 1.2) - 0.45 * smoothstep(0.35, 0.8, after)
		var long := lerpf(20.0, chain, smoothstep(0.16, 0.48, t)) * (1.0 - 0.45 * smoothstep(1.16, 1.5, t))
		var down := (out * sin(angle) - Vector3.UP * cos(angle))
		var here := tip + down * long * S
		_ball.transform = Transform3D(Basis(Quaternion(Vector3.UP, -down) * Quaternion(Vector3.UP, 0.6)).scaled_local(Vector3.ONE * maxf(up, 0.01)), here)
		_ball.visible = up > 0.05
		var ring := here - down * 28 * S * up
		for i in LINKS:
			var u := (i + 0.5) / LINKS
			_links[i].transform = Transform3D(Basis(Quaternion(Vector3.UP, -down) * Quaternion(Vector3.UP, i % 2 * PI / 2)).scaled_local(Vector3.ONE * 1.1), tip.lerp(ring, u))
			_links[i].visible = up > 0.2
		stretch(_cable, tip, ring)
		_cable.visible = up > 0.2
		var gone := clampf(after / 1.0, 0.0, 1.0)
		_crack.visible = gone > 0.0 and gone < 1.0 and _end.y <= 0.0 and _alive() > 0.02
		tune(_crack, {"age": gone, "open": 1.0 - pow(1.0 - clampf(after / 0.16, 0.0, 1.0), 2.0)})
		tune(_rocks, {"t": t - HIT})
		tune(_spark, {"t": t - HIT})
		tune(_dust, {"t": t - HIT})
		var wide := clampf(after / 0.36, 0.0, 1.0)
		_wave.transform = Transform3D(Basis.from_scale(Vector3(0.6 + 1.7 * wide, 1, 0.6 + 1.7 * wide)), Forge.place(_ground.x, _ground.y, 4))
		Forge.dial(_wave, 1.6 * (1.0 - wide) * _alive() if wide > 0.0 and _end.y <= 0.0 else 0.0)
		if not _parts.is_empty(): _scatter(t - HIT - BREAKS if struck else -1.0, 38.0, 34.0)
		_shine.light_energy = 0.14 * swell(t, HIT, HIT + 0.03, 0.9, 1.2) * _alive()
		_white.light_energy = 1.0 * up


## Picos: un golpe en la mesa y una hilera de roca avanza cada vez mas grande hasta ensartar la carta.
class Spikes extends Base.Arm:
	const HIT := 0.76
	const ENDS := 1.9
	const BREAKS := 0.0
	var _teeth := []                   # {node, born, base, tall, lean, back}
	var _crack: MeshInstance3D
	var _stomp: MeshInstance3D
	var _leds: ShaderMaterial
	var _rocks: MultiMeshInstance3D
	var _row_rocks := []
	var _spark: MultiMeshInstance3D
	var _dust: MultiMeshInstance3D
	var _wave: MeshInstance3D
	var _seam: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.46, 0.10)))
		_leds = f.lamp_paint(tone, 1.2)
		var side := Vector3(_way.y, 0, -_way.x)
		for i in 6:
			var u := lerpf(0.30, 0.70, i / 5.0)
			for s: float in [-1.0, 1.0]:
				var big := lerpf(0.42, 0.84, i / 5.0) * (1.0 if (i + int(s > 0)) % 2 == 0 else 0.74)
				var lean := (_way3() * 0.42 + side * s * 0.42 + Vector3.UP).normalized()
				_teeth.append(_tooth((i * 2 + int(s > 0)) % 4, _path(u + 0.02 * s, 0, s * lerpf(8, 19, i / 5.0)), lean, big, lerpf(0.30, HIT - 0.06, i / 5.0) + 0.012 * s, 1.18 + 0.02 * i))
		# La corona de picos bajo el rival y el grande que la atraviesa.
		if not shield and lift <= 0.0:
			for k in 9:
				var a := k * TAU / 9 + 0.2
				var out := Vector3(cos(a), 0, sin(a))
				_teeth.append(_tooth(k % 4, Forge.place(goal.x, goal.y) + Vector3(out.x * 31, 0, out.z * 40) * S, (out * 0.62 + Vector3.UP).normalized(), [1.0, 0.76, 0.9][k % 3], HIT - 0.01 + 0.006 * k, 1.36))
			for q: Array in [[Vector3(-10, 0, 14), 1.25, Vector3(-0.22, 1, 0.16)], [Vector3(13, 0, 6), 1.1, Vector3(0.30, 1, 0.05)], [Vector3(-1, 0, -12), 1.35, Vector3(0.02, 1, -0.12)]]:
				_teeth.append(_tooth(3 if q[1] > 1.3 else 1, Forge.place(goal.x, goal.y) + q[0] * S, q[2].normalized(), q[1], HIT - 0.02, 1.40))
		_crack = _floor(Vector2(210, 210), Base.CRACKS, {"tone": tone})
		var small := PlaneMesh.new()
		small.size = Vector2(130, 130) * S
		_stomp = f.add(small, f.paint(Base.CRACKS, {"tone": tone}), Transform3D(Basis(Vector3.UP, 0.7), spot(0, 0, 1.6)), null, false)
		_seam = f.add(f.prism(PackedVector2Array([Vector2(-3, 0), Vector2(3, 0), Vector2(8, _far * 0.5), Vector2(4, _far), Vector2(-4, _far), Vector2(-8, _far * 0.5)]), 0, 0.6, 0.1, true), f.ray_paint(tone), Transform3D(_ahead(), spot(0, 0, 1.4)), null, false)
		var stone := {"spin": 9.0, "deep": Color(0.13, 0.11, 0.10), "bright": Color(0.66, 0.58, 0.50)}
		_rocks = _chunks(f.box(8.0, 7.0, 6.5, 1.6), 110, stone.merged({"size": 1.1}))
		for k in 4:
			var bits := _chunks(f.box(5.0, 4.4, 4.0, 1.0), 30, stone.merged({"size": 0.62}))
			bits.position = _path(0.34 + 0.13 * k, 2)
			_row_rocks.append([bits, 0.32 + 0.11 * k])
		_spark = sparks(140, _end + Vector3(0, 8, 0) * S, {"until": 0.08, "life": 0.6, "reach": 130.0, "spread": 1.0, "tone": tone, "power": 1.6})
		_dust = smoke(80, _end + Vector3(0, 4, 0) * S, {"tone": Color(0.50, 0.44, 0.38), "ring": 36.0, "until": 0.2, "life": 0.95, "climb": 30.0, "drift": 66.0, "size": 44.0, "power": 0.30})
		_wave = f.add(f.ring(30, 1.7), f.ray_paint(tone.lerp(Color.WHITE, 0.3)), Transform3D.IDENTITY, null, false)


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.15, 2.0], [1.35, -5.0], [2.35, 1.0]])


	func _tooth(kind: int, base: Vector3, way: Vector3, big: float, born: float, back: float) -> Dictionary:
		return {"node": f.model(["k32 tooth", kind], _build_tooth.bind(kind), Transform3D.IDENTITY, null, [_leds]), "base": base, "way": way, "big": big, "born": born, "back": back}


	## Pico de roca con facetas, de 62 de alto, y la veta de lava al pie.
	func _build_tooth(n: Node3D, kind: int) -> void:
		var rock := f.metal([Color(0.50, 0.42, 0.34), Color(0.40, 0.35, 0.31), Color(0.56, 0.45, 0.33), Color(0.46, 0.39, 0.33)][kind], 0.66, 1.0, 0.0)
		var dice := RandomNumberGenerator.new()
		dice.seed = kind * 17 + 5
		var sides := 6
		var levels := [[0.0, 13.0], [12.0, 11.6], [27.0, 8.6], [43.0, 5.0], [62.0, 0.0]]
		var loops := []
		for q: Array in levels:
			var ring_ := []
			for k in sides:
				var a := (k + 0.5 * dice.randf()) * TAU / sides
				var r: float = q[1] * dice.randf_range(0.78, 1.18)
				ring_.append(Vector3(cos(a) * r + q[0] * 0.05 * sin(kind), q[0] + (dice.randf_range(-3.5, 3.5) if q[0] > 0.0 and q[1] > 0.0 else 0.0), sin(a) * r) * S)
			loops.append(ring_)
		var tool := Forge._start()
		for i in levels.size() - 1:
			for k in sides:
				var j := (k + 1) % sides
				var a: Vector3 = loops[i][k]
				var b: Vector3 = loops[i][j]
				var c: Vector3 = loops[i + 1][j]
				var d: Vector3 = loops[i + 1][k]
				for tri: Array in [[a, b, c], [a, c, d]]:
					var out: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0])
					if out.length() < 0.0000001: continue
					var middle: Vector3 = (tri[0] + tri[1] + tri[2]) / 3.0
					out = out.normalized()
					if out.dot(Vector3(middle.x, 0.0, middle.z)) < 0.0:
						tri.reverse()
						out = -out
					for p: Vector3 in tri:
						tool.set_uv(Vector2.ZERO)
						tool.set_normal(out)
						tool.add_vertex(p)
		f.add(tool.commit(), rock, Transform3D.IDENTITY, n)
		for k in 3:
			var a := k * TAU / 3 + kind
			f.add(f.prism(PackedVector2Array([Vector2(-1.1, 0), Vector2(1.1, 0), Vector2(0.4, 11), Vector2(0, 21), Vector2(-0.8, 10)]), 0, 0.6, 0.1, true), f.slot(0), Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -PI / 2 - 0.16), Basis(Vector3.UP, a) * Vector3(0, 2, 11.6) * S), n, false)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.6, ENDS) * _alive())
		_opening(t)
		for one: Dictionary in _teeth:
			var mine: float = one["born"]
			var late := mine >= HIT - 0.03
			var live := (_alive() if struck else 0.0) if late else (left if t < HIT else _alive())
			var up := land(t, mine, mine + 0.11, 1.6) * (1.0 - smoothstep(one["back"], one["back"] + 0.30, t)) * live
			var big: float = one["big"]
			var node: Node3D = one["node"]
			var way: Vector3 = one["way"]
			node.visible = up > 0.02
			node.transform = Transform3D(Forge.span(Vector3.ZERO, way).basis.scaled_local(Vector3(big * minf(1.0, 0.6 + 0.4 * up), big * 1.25, big * minf(1.0, 0.6 + 0.4 * up))), one["base"] - way * 80 * big * (1.0 - up) * S)
		var hit := clampf((t - 0.18) / 0.9, 0.0, 1.0)
		_stomp.visible = hit > 0.0 and hit < 1.0 and left > 0.02
		tune(_stomp, {"age": hit, "open": smoothstep(0.18, 0.30, t)})
		var after := clampf((t - HIT) / 1.05, 0.0, 1.0)
		_crack.visible = after > 0.0 and after < 1.0 and _end.y <= 0.0 and _alive() > 0.02
		tune(_crack, {"age": after, "open": smoothstep(0.0, 0.12, after)})
		Forge.dial(_seam, 0.30 * swell(t, 0.26, 0.70, 0.95, 1.3) * left)
		for q: Array in _row_rocks: tune(q[0], {"t": t - q[1]})
		tune(_rocks, {"t": t - HIT})
		tune(_spark, {"t": t - HIT})
		tune(_dust, {"t": t - HIT + 0.04})
		_ripple(_wave, (t - HIT) / 0.36, 0.6, 2.3, 1.4)
		if not _parts.is_empty(): _impale(t - HIT - BREAKS if struck else -1.0)
		_leds.set_shader_parameter("power", 0.7 + 0.8 * swell(t, 0.4, HIT, 1.0, 1.4))
		_shine.light_energy = 0.22 * swell(t, HIT, HIT + 0.04, 1.0, 1.4) * _alive()
		_white.light_energy = 1.7 * smoothstep(0.2, 0.4, t) * (1.0 - smoothstep(1.4, 1.7, t))


	## La carta sube ensartada, rota, y se deshace arriba.
	func _impale(age: float) -> void:
		var up := 1.0 - pow(1.0 - clampf(age / 0.14, 0.0, 1.0), 2.0)
		var apart := smoothstep(0.02, 0.75, age)
		for i in _parts.size():
			var part: Array = _parts[i]
			var from: Vector3 = part[1]
			part[0].visible = age >= 0.0 and age < 0.80
			part[0].position = Forge.place(_ground.x + from.x * (1.1 + 1.5 * apart), _ground.y + from.z * (1.1 + 1.4 * apart), 2.0 + 50.0 * up + 16.0 * sin(apart * PI) - 20.0 * apart * apart)
			part[0].basis = Basis(Vector3(from.z, 0, -from.x).normalized() if from.length() > 0.1 else Vector3.RIGHT, -0.35 * up - 1.1 * apart) * (part[2] as Basis)
		_cards.set_shader_parameter("gone", smoothstep(0.34, 0.80, age))
		_cards.set_shader_parameter("heat", 1.0)


## Puño de golem: un brazo de piedra con runas rompe la mesa, se alza y cae sobre la carta.
class Fist extends Base.Tool:
	const HIT := 0.78
	const ENDS := 1.95
	const BREAKS := 0.0
	const LONG := [82.0, 88.0]
	var _upper: Node3D
	var _fore: Node3D
	var _hand: Node3D
	var _elbow: Node3D
	var _stump: Node3D
	var _orbs := []
	var _leds: ShaderMaterial
	var _hole: MeshInstance3D
	var _smash: MeshInstance3D
	var _soil: MultiMeshInstance3D
	var _rocks: MultiMeshInstance3D
	var _dust: MultiMeshInstance3D
	var _puff: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _waves := []
	var _shade: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.20, 0.86, 1.0)))
		_leds = f.lamp_paint(tone, 1.2)
		_upper = f.model([_mark(), "a"], _build_upper, Transform3D.IDENTITY, null, [_leds])
		_fore = f.model([_mark(), "b"], _build_fore, Transform3D.IDENTITY, null, [_leds])
		_hand = f.model([_mark(), "c"], _build_hand, Transform3D.IDENTITY, null, [_leds])
		_elbow = f.model([_mark(), "d"], _build_elbow, Transform3D.IDENTITY, null, [_leds])
		_stump = f.model([_mark(), "e"], _build_stump, Transform3D.IDENTITY, null, [_leds])
		for i in 7: _orbs.append(f.add(_stone(6.0, 5.0, 5.5, 40 + i), _grit(i % 3), Transform3D.IDENTITY))
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(150, 150) * S
		_hole = f.add(mesh, f.paint(Base.CRACKS, {"tone": tone}), Transform3D(Basis(Vector3.UP, 0.9), spot(0, 0, 1.6)), null, false)
		_smash = _floor(Vector2(240, 240), Base.CRACKS, {"tone": tone})
		var stone := {"spin": 8.0, "deep": Color(0.13, 0.13, 0.14), "bright": Color(0.64, 0.61, 0.57)}
		_soil = _chunks(f.box(7.0, 6.0, 5.6, 1.4), 50, stone.merged({"size": 0.85}))
		_soil.position = spot(0, 0, 3)
		_rocks = _chunks(f.box(8.0, 7.0, 6.4, 1.6), 120, stone.merged({"size": 1.25}))
		_dust = smoke(90, _end + Vector3(0, 4, 0) * S, {"tone": Color(0.52, 0.50, 0.47), "ring": 40.0, "until": 0.14, "life": 0.9, "climb": 18.0, "drift": 96.0, "size": 46.0, "power": 0.34})
		_puff = smoke(50, spot(0, 0, 3), {"tone": Color(0.50, 0.48, 0.45), "ring": 32.0, "until": 0.25, "life": 0.8, "climb": 22.0, "drift": 36.0, "size": 36.0, "power": 0.28})
		_spark = sparks(90, _end + Vector3(0, 8, 0) * S, {"until": 0.06, "life": 0.55, "reach": 190.0, "spread": 1.5, "fall": 90.0, "tone": tone, "power": 0.7})
		for i in 2: _waves.append(f.add(f.ring(30, 1.8), f.ray_paint(tone.lerp(Color.WHITE, 0.35)), Transform3D.IDENTITY, null, false))


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.3, 2.0], [1.3, -4.0], [2.3, 3.0]])


	## Nombre con el que se guardan sus piezas; quien herede de el con otras, el suyo.
	func _mark() -> String: return "k33 golem"


	func _grit(k: int) -> ShaderMaterial: return f.metal([Color(0.50, 0.48, 0.45), Color(0.40, 0.39, 0.38), Color(0.58, 0.55, 0.50)][k], 0.78, 1.0, 0.0)


	## Bloque de piedra con esquinas movidas y caras planas.
	func _stone(w: float, h: float, d: float, seed_: int) -> Mesh:
		return f._kept(["k33 stone", w, h, d, seed_], func() -> Mesh:
			var dice := RandomNumberGenerator.new()
			dice.seed = seed_ * 31 + 7
			var tool := Forge._start()
			var cut := 0.26
			var rings := []
			for q: Array in [[-1.0, 0.80], [-0.72, 1.0], [0.68, 1.0], [1.0, 0.76]]:
				var loop := []
				for p: Array in [[-1, -1 + cut], [-1 + cut, -1], [1 - cut, -1], [1, -1 + cut], [1, 1 - cut], [1 - cut, 1], [-1 + cut, 1], [-1, 1 - cut]]:
					loop.append(Vector3(p[0] * w * q[1] * dice.randf_range(0.92, 1.05), q[0] * h * dice.randf_range(0.92, 1.05), p[1] * d * q[1] * dice.randf_range(0.92, 1.05)) * S)
				rings.append(loop)
			var tris := []
			for i in 3:
				for k in 8:
					var j := (k + 1) % 8
					tris.append([rings[i][k], rings[i][j], rings[i + 1][j]])
					tris.append([rings[i][k], rings[i + 1][j], rings[i + 1][k]])
			for i: int in [0, 3]:
				for k in range(1, 7): tris.append([rings[i][0], rings[i][k], rings[i][k + 1]])
			for tri: Array in tris:
				var out: Vector3 = (tri[2] - tri[0]).cross(tri[1] - tri[0])
				if out.length() < 0.00000001: continue
				out = out.normalized()
				if out.dot((tri[0] + tri[1] + tri[2]) / 3.0) < 0.0:
					tri.reverse()
					out = -out
				for p: Vector3 in tri:
					tool.set_uv(Vector2.ZERO)
					tool.set_normal(out)
					tool.add_vertex(p)
			return tool.commit())


	func _block(n: Node3D, w: float, h: float, d: float, seed_: int, at_: Vector3, turn := Basis.IDENTITY, k := 0) -> void:
		f.add(_stone(w, h, d, seed_), _grit(k), Transform3D(turn, at_ * S), n)


	## Runa: trazos de luz sobre una cara que mira hacia +Y.
	func _rune(n: Node3D, at_: Vector3, size: float, kind: int, turn := Basis.IDENTITY) -> void:
		var strokes: Array = [
			[[0, -1, 0, 1], [0, 1, 0.7, 0.3], [0, 0.2, 0.7, -0.5]], [[-0.6, -1, -0.6, 1], [0.6, -1, 0.6, 1], [-0.6, 0.6, 0.6, -0.6]],
			[[0, 1, 0.7, 0], [0.7, 0, 0, -1], [0, -1, -0.7, 0], [-0.7, 0, 0, 1]], [[-0.7, 1, 0, 0.1], [0.7, 1, 0, 0.1], [0, 0.1, 0, -1]]][kind % 4]
		for q: Array in strokes:
			var a := Vector3(q[0], 0, -q[1]) * size
			var b := Vector3(q[2], 0, -q[3]) * size
			f.add(f.box(1.7, 1.2, a.distance_to(b) + 1.4, 0.3), f.slot(0), Transform3D(turn * look(b - a), (at_ + turn * (a + b) / 2.0) * S), n, false)


	## Huesos de piedra: eje en Y, de la articulacion de abajo (y=0) a la de arriba; el dorso mira a +Z.
	func _build_upper(n: Node3D) -> void:
		_block(n, 17, 20, 16, 1, Vector3(0, 20, 0))
		_block(n, 14, 15, 14, 2, Vector3(1, 50, 0), Basis(Vector3.UP, 0.2), 1)
		_block(n, 11, 9, 11, 3, Vector3(0, 70, 0), Basis(Vector3.UP, -0.2), 2)
		_rune(n, Vector3(0, 22, 16.4), 9, 0, Basis(Vector3.RIGHT, PI / 2))


	func _build_fore(n: Node3D) -> void:
		_block(n, 15, 14, 14, 5, Vector3(0, 14, 0), Basis(Vector3.UP, 0.15), 1)
		_block(n, 20, 21, 17, 6, Vector3(0, 46, 0))
		_block(n, 15, 7, 13, 7, Vector3(0, 74, 0), Basis(Vector3.UP, -0.1), 2)
		_rune(n, Vector3(0, 48, 17.4), 11, 1, Basis(Vector3.RIGHT, PI / 2))
		for s: float in [-1.0, 1.0]: f.add(f.box(1.4, 24, 1.6, 0.3), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(s * 19.6, 46, 6) * S), n, false)


	func _build_elbow(n: Node3D) -> void:
		_block(n, 13, 13, 13, 9, Vector3.ZERO, Basis(Vector3.UP, 0.5), 1)
		f.add(f.ring(13.6, 1.0, 26), f.slot(0), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO), n, false)


	func _build_stump(n: Node3D) -> void:
		for k in 7:
			var a := k * TAU / 7
			_block(n, 9, 7, 8, 20 + k, Vector3(cos(a) * 22, 2, sin(a) * 22), Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -0.4), k % 3)


	## Puño cerrado: la muñeca en el origen, los nudillos hacia +Z, el dorso hacia +Y.
	func _build_hand(n: Node3D) -> void:
		_block(n, 25, 13, 19, 11, Vector3(0, 2, 18))
		_block(n, 20, 5, 13, 12, Vector3(0, 15, 15), Basis(Vector3.RIGHT, 0.08), 2)
		_rune(n, Vector3(0, 20.6, 15), 9.5, 2, Basis(Vector3.RIGHT, 0.08))
		for k in 4:
			var x := -19.0 + k * 12.6
			_block(n, 6.4, 8.2, 8.6, 13 + k, Vector3(x, 6 - absf(k - 1.4) * 0.8, 40), Basis(Vector3.RIGHT, 0.25), k % 3)      # nudillo
			_block(n, 6.0, 9.0, 6.2, 17 + k, Vector3(x, -9, 43), Basis(Vector3.RIGHT, 0.05), (k + 1) % 3)   # falange hacia abajo
			f.add(f.box(8.0, 1.2, 1.5, 0.3), f.slot(0), Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(x, 14.2 - absf(k - 1.4) * 0.8, 34) * S), n, false)
		_block(n, 7, 7, 13, 30, Vector3(-27, -4, 26), Basis(Vector3.UP, 0.35), 1)   # pulgar
		_block(n, 11, 6, 6.4, 31, Vector3(-17, -12, 42), Basis(Vector3.UP, 0.2), 0)


	func _bone_at(item: Node3D, a: Vector3, b: Vector3, long: float, size: float) -> void:
		var y := (b - a).normalized()
		var z := (Vector3.UP - y * y.y)
		z = z.normalized() if z.length() > 0.15 else -_way3()
		item.transform = Transform3D(Basis(y.cross(z), y, z).scaled_local(Vector3(size, a.distance_to(b) / (long * S), size)), a)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.6, ENDS) * _alive())
		_opening(t)
		var out := smoothstep(0.08, 0.38, t) * (1.0 - smoothstep(1.24, 1.60, t))
		var wind := smoothstep(0.36, 0.60, t)
		var drop := pow(clampf((t - 0.63) / (HIT - 0.63), 0.0, 1.0), 2.2)
		var lift_ := 26.0 * smoothstep(1.02, 1.28, t)
		var land_ := _end + Vector3(0, 12, 0) * S - _way3() * 30.0 * S
		var wrist := spot(0, 0, lerpf(-70, 96, out)) + _way3() * 16.0 * S
		wrist = wrist.lerp(_path(0.52, 158), wind).lerp(land_, drop) + Vector3(0, lift_, 0) * S
		if t > 1.24: wrist = wrist.lerp(spot(0, 0, -70), smoothstep(1.24, 1.60, t))
		var root := spot(0, 0, lerpf(-90, -14, out)) - _way3() * 8.0 * S
		# Codo por dos circulos, siempre por arriba.
		var a: float = LONG[0] * S
		var b: float = LONG[1] * S
		var way := wrist - root
		var d := clampf(way.length(), 0.3, a + b - 0.01)
		var x := (a * a - b * b + d * d) / (2.0 * d)
		var h := sqrt(maxf(a * a - x * x, 0.0))
		var bend := (Vector3.UP + _side3() * 0.55 * (1.0 if _way.x < 0.0 else -1.0))
		bend = (bend - way.normalized() * bend.dot(way.normalized())).normalized()
		var elbow := root + way.normalized() * x + bend * h
		var show_ := (left if t < HIT else _alive()) > 0.05 and out > 0.02
		_bone_at(_upper, root, elbow, 82.0, 1.0)
		_bone_at(_fore, elbow, wrist, 88.0, 1.0)
		_elbow.position = elbow
		var tilt := -0.70 * wind * (1.0 - drop) + 0.12 * drop
		_hand.transform = Transform3D((_ahead() * Basis(Vector3.RIGHT, tilt)).scaled_local(Vector3.ONE * 1.12), wrist)
		_stump.position = spot(0, 0, lerpf(-20, 0, smoothstep(0.06, 0.24, t)) - 30.0 * smoothstep(1.36, 1.62, t))
		for item: Node3D in [_upper, _fore, _hand, _elbow]: item.visible = show_
		_stump.visible = t > 0.06 and t < 1.6 and left > 0.05
		for i in 7:   # piedras que flotan alrededor del brazo
			var g := i * TAU / 7 + now * 1.8
			var u := 0.25 + 0.11 * i
			var p := root.lerp(elbow, u * 1.4) if u < 0.7 else elbow.lerp(wrist, (u - 0.5) * 1.4)
			_orbs[i].transform = Transform3D(Basis(Vector3(0.4, 1, 0.2).normalized(), g * 1.6).scaled_local(Vector3.ONE * (0.5 + 0.12 * (i % 4))), p + Vector3(cos(g), 0.5 * sin(g * 1.3), sin(g)) * 31 * S)
			_orbs[i].visible = show_ and p.y > 0.05
		tune(_hole, {"open": 0.95 * smoothstep(0.03, 0.2, t) * left, "age": smoothstep(1.3, 1.7, t)})
		tune(_smash, {"open": smoothstep(HIT - 0.01, HIT + 0.09, t) * _alive(), "age": smoothstep(HIT + 0.35, 1.7, t)})
		_smash.visible = _end.y <= 0.0
		tune(_soil, {"t": t - 0.09 if left > 0.5 else -1.0})
		tune(_puff, {"t": t - 0.08 if left > 0.5 else -1.0})
		tune(_rocks, {"t": t - HIT})
		tune(_dust, {"t": t - HIT})
		tune(_spark, {"t": t - HIT})
		for i in 2: _ripple(_waves[i], (t - HIT - 0.06 * i) / 0.42, 0.9, 3.2 - 0.8 * i, 1.5)
		if not _parts.is_empty(): _scatter(t - HIT - BREAKS if struck else -1.0, 62.0, 30.0)
		_leds.set_shader_parameter("power", 0.6 + 1.2 * swell(t, 0.40, 0.62, 0.9, 1.3))
		_shine.light_energy = 0.09 * swell(t, HIT, HIT + 0.02, 1.0, 1.4) * _alive()
		_white.light_energy = 1.15 * out
