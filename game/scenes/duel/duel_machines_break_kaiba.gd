extends RefCounted
## Maquinas de Kaiba que destruyen (Pen de Kaiba, K16): el puente laser que barre filas, la jaula que
## corta una carta, el collar de Ring of Destruction y la capsula de Crush Card. El taller comun es
## duel_machine_kit_kaiba.gd; quien les da la hora, duel_spell_exclusive_kaiba.gd.

const Kit := preload("res://scenes/duel/duel_machine_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Digital := preload("res://scenes/duel/duel_digital.gd")
const S := Forge.S
const RED := Kit.RED
const HAZARD := Kit.HAZARD
const AMBER := Kit.AMBER


## Barrido (Heavy Storm, Harpie's Feather Duster, Giant Trunade, Final Destiny): un puente laser corre
## por dos railes de punta a punta de la mesa y su cortina de luz deshace las cartas de las filas que toca.
class Bridge extends Kit:
	const FREE := 1.66
	const ENDS := 2.42
	const HALF := 274.0
	const HIGH := 60.0
	const FROM := 66.0
	const TO := 520.0
	var _node: Node3D
	var _curtain: MeshInstance3D
	var _line: MeshInstance3D
	var _lens: ShaderMaterial
	var _lamps := []
	var _rails: Node3D
	var _cards := []
	var _marks := []
	var _source: Array


	## `cards`: [{texture, at, roll, tomb}]
	func _init(forge: Forge, color: Color, cards: Array, from: Vector2) -> void:
		super(forge, Vector2(525, 300), color)
		_source = frame_light(from, tone)
		_lens = f.lamp_paint(tone.lerp(Color.WHITE, 0.25), 1.0)
		_rails = f.model(["bridge rails"], _build_rails, Transform3D(Basis.IDENTITY, spot()))
		_node = f.model(["bridge"], _build, Transform3D.IDENTITY, null, [_lens])
		_curtain = curtain(404, HIGH - 9, tone)
		_line = f.add(f.box(404, 0.8, 1.6, 0.2), f.ray_paint(tone.lerp(Color.WHITE, 0.7)), Transform3D.IDENTITY, null, false)
		for i in 4: _lamps.append(f.lamp(Vector3.ZERO, tone, 0.0, 1.5))
		for c: Dictionary in cards:
			var item := {"info": c, "card": lie(c["texture"], c["at"], c["roll"], true), "bits": shred(c["texture"], c["at"], c["roll"], c["tomb"], {"melt": 72.0 / 380.0, "trip": 0.75, "arch": 46.0}, true)}
			_marks.append(f.add(f.frame(Forge.octagon(35, 46, 11), Forge.octagon(33.4, 44.4, 10.6), 0.2, 1.2, 0.1), f.ray_paint(RED), Transform3D(Basis.IDENTITY, Forge.place(c["at"].x, c["at"].y)), null, false))
			item["sparks"] = sparks(70, Forge.place(c["at"].x, c["at"].y, 2), {"tone": tone.lerp(Color.WHITE, 0.2), "reach": 80.0, "spread": 0.8, "life": 0.45, "until": 0.2, "wide": 0.45, "level": 2.0})
			_cards.append(item)


	func _build_rails(n: Node3D) -> void:
		for s: float in [-1.0, 1.0]:
			put(n, f.box(15, 3.0, 452, 1), f.metal(Forge.DARK, 0.4, 0.6), s * HALF, 1.0, -7)
			put(n, f.box(4.6, 4.0, 456, 0.8), f.metal(Forge.CHROME, 0.18, 0.3, 1.0), s * HALF, 4.0, -7)
			for k: float in [-1.0, 1.0]: put(n, f.box(0.8, 0.8, 440, 0.1), f.glow(tone, 1.5), s * HALF + k * 6.2, 2.6, -7, Basis.IDENTITY, false)
			for i in 12: stud(Vector3(s * HALF + 5.0 * (1 if i % 2 else -1), 2.4, -218 + i * 38.4) * S, 1.5, n)
			for z: float in [-233.0, 219.0]: put(n, f.box(20, 11, 9, 2), f.metal(Forge.SHELL, 0.25, 0.4, 0.8), s * HALF, 4, z)


	func _build(n: Node3D) -> void:
		var y := HIGH
		# Viga: alma oscura, cordones, celosia y chapas.
		put(n, f.box(HALF * 2 - 16, 11, 9, 1.6), f.metal(Forge.DARK, 0.35, 0.6), 0, y, 0)
		put(n, f.box(HALF * 2 - 10, 3.4, 12, 1), f.metal(Forge.STEEL, 0.25, 0.5), 0, y - 6.4, 0)
		for z: float in [-5.0, 5.0]: f.rod(Vector3(-HALF + 14, y + 15, z) * S, Vector3(HALF - 14, y + 15, z) * S, 1.9, f.metal(Forge.CHROME, 0.16, 0.2, 1.0), n)
		var steps := 22
		for i in steps:
			var a := lerpf(-HALF + 16, HALF - 16, i / float(steps))
			var b := lerpf(-HALF + 16, HALF - 16, (i + 1) / float(steps))
			var up := i % 2 == 0
			f.rod(Vector3(a, y + (5 if up else 15), 5) * S, Vector3(b, y + (15 if up else 5), 5) * S, 1.1, f.metal(Forge.STEEL, 0.25, 0.3), n)
		for i in 7:
			var x := (i - 3) * 72.0
			var w := 32.0
			put(n, sheet([[-w, -5.5], [w, -5.5], [w, 2.5], [w - 5, 6.5], [-w + 5, 6.5], [-w, 2.5]], 3.0, 1.0), f.metal(Forge.SHELL, 0.24, 0.45, 0.8), x, y, 6.2, UPRIGHT)
			put(n, sheet([[-w + 7, -3.0], [w - 7, -3.0], [w - 7, -1.0], [-w + 7, -1.0]], 1.0, 0.1), f.slot(0), x, y, 7.6, UPRIGHT, false)
			put(n, sheet([[-w + 7, 1.2], [w - 14, 1.2], [w - 17, 4.0], [-w + 7, 4.0]], 1.0, 0.3), f.metal(Forge.STEEL, 0.3, 0.6), x, y, 7.4, UPRIGHT)
			for s: float in [-1.0, 1.0]: stud(Vector3(x + s * (w - 3.5), y + 1.0, 7.4) * S, 1.2, n)
		# Cabezales sobre las cinco columnas.
		for i in 5:
			var x := (i - 2) * 78.0
			put(n, sheet([[-20, 0], [20, 0], [26, -9], [-26, -9]], 15, 1.4), f.metal(Forge.STEEL, 0.24, 0.4), x, y - 7, 0, UPRIGHT)
			put(n, f.box(54, 2.2, 6, 0.6), f.slot(0), x, y - 16.6, 0, Basis.IDENTITY, false)
			put(n, f.box(30, 5, 3, 0.6), f.metal(Forge.RUBBER, 0.5, 0.2, 0.2), x, y - 11.5, 7.8)
			for k in 5: put(n, f.box(2.4, 3.2, 1.2, 0.2), f.glow(tone, 2.0), x - 10 + k * 5, y - 11.5, 9.4, Basis.IDENTITY, false)
		stripes(n, -HALF + 32, y + 0.5, 9.4, 40, 6.5)
		stripes(n, HALF - 32, y + 0.5, 9.4, 40, 6.5)
		# Cubierta clara: chapas biseladas con rejilla, luz y tornillos (es lo que mas se ve desde la camara).
		for i in 7:
			var x := (i - 3) * 72.0
			put(n, f.prism(PackedVector2Array([Vector2(x - 33, -7), Vector2(x - 29, -11), Vector2(x + 29, -11), Vector2(x + 33, -7), Vector2(x + 33, 7), Vector2(x + 29, 11), Vector2(x - 29, 11), Vector2(x - 33, 7)]), 0, 4, 1.4, true), f.metal(Forge.SHELL, 0.24, 0.45, 0.9), 0, y + 15.5, 0)
			put(n, f.box(36, 1.2, 7, 0.4), f.metal(Forge.DARK, 0.4, 0.4), x, y + 19.8, -2)
			for k in 7: put(n, f.box(2.2, 1.6, 5.4, 0.3), f.metal(Forge.STEEL, 0.25, 0.3), x - 15 + k * 5, y + 20.3, -2)
			put(n, f.box(44, 1.0, 1.4, 0.2), f.slot(0), x, y + 19.9, 6, Basis.IDENTITY, false)
			for s: float in [-1.0, 1.0]: stud(Vector3(x + s * 27, y + 19.6, -5) * S, 1.5, n)
		# Manguera de alimentacion sobre la viga.
		var cable := []
		for i in 61: cable.append(Vector3(lerpf(-HALF + 20, HALF - 20, i / 60.0), y + 17 + 1.2 * sin(i * 0.9), -14) * S)
		f.add(Forge.hose(cable, 2.0), f.metal(Forge.RUBBER, 0.45, 0.1, 0.1), Transform3D.IDENTITY, n)
		# Placa central.
		put(n, sheet([[-24, -8], [24, -8], [30, 0], [24, 12], [-24, 12], [-30, 0]], 4.5, 1.4), f.metal(Forge.DARK, 0.25, 0.3), 0, y + 1, 8.2, UPRIGHT)
		word(n, "KC", Vector3(0, y + 2, 10.8), 13, 1.6, f.slot(0))
		# Patas en A con su carro.
		for s: float in [-1.0, 1.0]:
			var x := s * HALF
			put(n, f.box(24, 11, 50, 3), f.metal(Forge.STEEL, 0.26, 0.5), x, 11, 0)
			put(n, f.box(17, 4, 40, 2), f.metal(Forge.SHELL, 0.22, 0.4, 0.8), x, 18, 0)
			put(n, f.box(1.2, 3, 30, 0.2), f.slot(0), x - s * 12.4, 11, 0, Basis.IDENTITY, false)
			for z: float in [-18.0, 18.0]:
				f.rod(Vector3(x - 13.5, 8, z) * S, Vector3(x + 13.5, 8, z) * S, 6.5, f.metal(Forge.RUBBER, 0.5, 0.3, 0.3), n)
				f.rod(Vector3(x - 14.4, 8, z) * S, Vector3(x + 14.4, 8, z) * S, 3.2, f.metal(Forge.CHROME, 0.2, 0.2, 1.0), n)
				f.rod(Vector3(x, 18, z * 0.95) * S, Vector3(x, y + 2, z * 0.25) * S, 4.4, f.metal(Forge.SHELL, 0.24, 0.4, 0.8), n)
				f.rod(Vector3(x - s * 7, 20, z * 0.6) * S, Vector3(x - s * 34, y - 4, z * 0.2) * S, 2.0, f.metal(Forge.CHROME, 0.14, 0.1, 1.0), n)
			put(n, f.box(26, 22, 24, 4), f.metal(Forge.SHELL, 0.24, 0.45, 0.8), x, y + 3, 0)
			put(n, f.box(27, 3, 15, 1), f.slot(0), x, y + 5, 0, Basis.IDENTITY, false)
			f.rod(Vector3(x, y + 14, 0) * S, Vector3(x, y + 20, 0) * S, 5, f.metal(Forge.DARK, 0.3), n)
			f.rod(Vector3(x, y + 20, 0) * S, Vector3(x, y + 26, 0) * S, 3.6, f.glow(Color(1.0, 0.30, 0.05), 1.1), n)


	func front(t: float) -> float:
		return FROM + 380.0 * maxf(t - 0.42, 0.0)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 1.75, 2.0))
		dial_frame(_source, swell(t, 0.0, 0.12, 1.3, 1.7))
		var up := ramp(t, 0.02, 0.36) * (1.0 - ramp(t, 1.66, 1.95))
		var y := minf(front(t), TO)
		_rails.position.y = lerpf(-9.0, 0.0, up) * S
		_rails.visible = up > 0.01
		_node.position = Forge.place(525, y, lerpf(-92.0, 0.0, up))
		_node.visible = up > 0.01
		# La cortina solo se enciende sobre las filas con cartas.
		var lit := 0.0
		for item: Dictionary in _cards: lit = maxf(lit, swell(y, item["info"]["at"].y - 58, item["info"]["at"].y - 44, item["info"]["at"].y + 38, item["info"]["at"].y + 54))
		var live := 0.88 + 0.12 * sin(now * 47.0)
		_lens.set_shader_parameter("power", 0.9 + 2.2 * lit * live)
		_curtain.position = Forge.place(525, y, (HIGH - 9) / 2.0 - 8.0)
		tune(_curtain, {"t": now})
		Forge.dial(_curtain, 1.25 * lit * live)
		_line.position = Forge.place(525, y, 0.6)
		Forge.dial(_line, 3.0 * lit * live)
		for i in 4:
			_lamps[i].position = Forge.place(525 + (i - 1.5) * 118, y + 6, 15)
			_lamps[i].light_energy = 0.50 * lit
		for i in _cards.size():
			var item: Dictionary = _cards[i]
			var at: Vector2 = item["info"]["at"]
			var u := (y - (at.y - 36.0)) / 72.0
			tune(item["card"], {"dim": f.shade(), "gone": clampf(u, 0.0, 1.0)})
			item["card"].visible = u < 1.0
			var since := (t - 0.42) - (at.y - 36.0 - FROM) / 380.0
			tune(item["bits"], {"t": since})
			item["bits"].visible = since > 0.0
			tune(item["sparks"], {"t": since})
			Forge.dial(_marks[i], 2.2 * ramp(t, 0.10, 0.22) * (1.0 - ramp(u, -0.1, 0.4)) * (0.7 + 0.3 * sin(now * 26.0)))


## Borrado (Tribute to The Doomed, Exile of the Wicked, Eternal Rest...): cuatro pilones cierran la
## casilla con una verja laser, alzan la carta y la cortan en trozos al rojo.
class Cage extends Kit:
	const HOLD := 0.45
	const FREE := 1.76
	const ENDS := 2.45
	const CORNER := Vector2(38, 49)
	const TALL := 52.0
	var _source: Array
	var _pylons := []
	var _hatches := []
	var _lens: ShaderMaterial
	var _bars := []
	var _walls := []
	var _hub: Node3D
	var _pieces := []
	var _paint: ShaderMaterial
	var _cuts := [Vector3(0.50, 0.866, -9), Vector3(-0.62, 0.785, 8), Vector3(0.94, -0.34, 2)]
	var _rays := []
	var _spark: MultiMeshInstance3D
	var _bits: MultiMeshInstance3D
	var _mark: MeshInstance3D
	var _lamp: OmniLight3D
	var _roll: float
	var _low: MeshInstance3D


	func _init(forge: Forge, place: Vector2, from: Vector2) -> void:
		super(forge, place, RED)
		_source = frame_light(from, Digital.CYAN)
		_lens = f.lamp_paint(tone, 1.0)
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				var here := spot(sx * CORNER.x, sy * CORNER.y)
				f.model(["cage foot"], _foot, Transform3D(Basis.IDENTITY, here))
				_pylons.append(f.model(["pylon"], _pylon, Transform3D(Basis.IDENTITY, here), null, [_lens]))
		for level in 4:
			var y := 13.0 + level * 10.5
			for sy: float in [-1.0, 1.0]: _bars.append(f.add(f.box(CORNER.x * 2 - 10, 0.9, 0.9, 0.1), f.ray_paint(tone.lerp(Color.WHITE, 0.25)), Transform3D(Basis.IDENTITY, spot(0, sy * CORNER.y, y)), null, false))
			for sx: float in [-1.0, 1.0]: _bars.append(f.add(f.box(0.9, 0.9, CORNER.y * 2 - 10, 0.1), f.ray_paint(tone.lerp(Color.WHITE, 0.25)), Transform3D(Basis.IDENTITY, spot(sx * CORNER.x, 0, y)), null, false))
		for sy: float in [-1.0, 1.0]:
			var w := curtain(CORNER.x * 2 - 10, 44, tone)
			w.position = spot(0, sy * CORNER.y, 26)
			_walls.append(w)
		for sx: float in [-1.0, 1.0]:
			var w := curtain(CORNER.y * 2 - 10, 44, tone)
			w.transform = Transform3D(Basis(Vector3.UP, PI / 2), spot(sx * CORNER.x, 0, 26))
			_walls.append(w)
		_low = f.add(f.frame(Forge.octagon(33, 44, 10), Forge.octagon(31.6, 42.6, 9.6), 0.2, 1.0, 0.1), f.ray_paint(tone), Transform3D(Basis.IDENTITY, spot()), null, false)
		_hub = f.hub(spot(0, 0, 0.6))
		_paint = f.paint(SLICE, {"cuts": PackedVector3Array(_cuts), "dim": f.shade()})
		var parts: Array = [PackedVector2Array([Vector2(-25, -36), Vector2(25, -36), Vector2(25, 36), Vector2(-25, 36)])]
		for c: Vector3 in _cuts:
			var next := []
			var n := Vector2(c.x, c.y)
			var side := Vector2(-n.y, n.x) * 200
			for part: PackedVector2Array in parts:
				for k: float in [-1.0, 1.0]:
					var base := n * c.z
					var half := PackedVector2Array([base - side, base + side, base + side + n * 200 * k, base - side + n * 200 * k])
					for bit in Geometry2D.intersect_polygons(part, half):
						if absf(Forge._area(bit)) > 6.0: next.append(bit)
			parts = next
		for part: PackedVector2Array in parts:
			var mid := Vector2.ZERO
			for p in part: mid += p / part.size()
			var local := PackedVector2Array()
			for p in part: local.append(p)
			var hub := f.hub(Vector3.ZERO, _hub)
			piece(local, _paint, hub)
			_pieces.append([hub, mid, f._rng.randf() - 0.5, f._rng.randf()])
		for i in 4: _rays.append(strut(0.55, f.ray_paint(tone.lerp(Color.WHITE, 0.35))))
		for r: MeshInstance3D in _rays: r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_spark = sparks(120, Vector3.ZERO, {"loops": true, "until": 1.05, "life": 0.35, "reach": 60.0, "spread": 0.9, "wide": 0.4, "level": 30.0, "tone": AMBER})
		_mark = f.halo(Vector3.ZERO, 26, AMBER, 1.0)
		_lamp = f.lamp(Vector3.ZERO, tone, 0.0, 1.0)


	## La carta que va a cortar: se sabe cuando el motor la destruye.
	func take(texture: Texture2D, roll: float, tomb: Vector2) -> void:
		_roll = roll
		_paint.set_shader_parameter("art", texture)
		_bits = shred(texture, at, roll, tomb, {"melt": 0.42, "trip": 0.75, "arch": 30.0})


	func _foot(n: Node3D) -> void:
		f.add(f.frame(Forge.ngon(11.5, 8, PI / 8), Forge.ngon(8.6, 8, PI / 8), 0, 2.6, 0.9), f.metal(Forge.SHELL, 0.25, 0.4, 0.8), Transform3D.IDENTITY, n)
		for i in 4: stud(Vector3(cos(PI / 4 + i * PI / 2) * 10.0, 2.4, sin(PI / 4 + i * PI / 2) * 10.0) * S, 1.1, n)


	func _pylon(n: Node3D) -> void:
		var q := func(r: float, c: float) -> PackedVector2Array: return Forge.octagon(r, r, c)
		f.add(f.prism(q.call(7.6, 2.4), -1, 9, 1.4), f.metal(Forge.STEEL, 0.3, 0.5), Transform3D.IDENTITY, n)
		f.add(f.prism(q.call(5.0, 1.6), 8, 41, 0.6), f.metal(Forge.STEEL, 0.25, 0.4), Transform3D.IDENTITY, n)
		for i in 4:
			var turn := Basis(Vector3.UP, i * PI / 2)
			# Luz en las cuatro caras y chapas en las esquinas.
			put(n, f.box(1.6, 27, 1.0, 0.1), f.slot(0), 0, 0, 0, turn, false).position = turn * Vector3(0, 24.5, 5.0) * S
			var edge := Basis(Vector3.UP, i * PI / 2 + PI / 4)
			put(n, f.box(5.6, 30, 2.4, 0.8), f.metal(Forge.SHELL, 0.22, 0.4, 0.85), 0, 0, 0, edge).position = edge * Vector3(0, 25, 5.6) * S
			put(n, f.box(4.2, 2.2, 3.2, 0.5), f.metal(HAZARD, 0.4, 0.5, 0.3), 0, 0, 0, edge).position = edge * Vector3(0, 12, 5.8) * S
		f.add(f.prism(q.call(8.4, 2.8), 40, TALL - 3, 2.4), f.metal(Forge.SHELL, 0.22, 0.35, 0.9), Transform3D.IDENTITY, n)
		f.add(f.prism(q.call(5.6, 1.8), TALL - 3, TALL - 0.5, 1.0), f.metal(Forge.DARK, 0.3, 0.3), Transform3D.IDENTITY, n)
		f.add(f.prism(q.call(3.4, 1.1), TALL - 1, TALL + 1.4, 0.8), f.slot(0), Transform3D.IDENTITY, n, false)
		for i in 4:
			var turn := Basis(Vector3.UP, i * PI / 2)
			put(n, f.box(7.5, 2.0, 1.0, 0.2), f.slot(0), 0, 0, 0, turn, false).position = turn * Vector3(0, 44.5, 8.2) * S


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 1.9, 2.15))
		dial_frame(_source, swell(t, 0.0, 0.12, 1.4, 1.8))
		for i in 4:
			var up := land(t, 0.02 + i * 0.025, 0.26 + i * 0.025, 0.8) * (1.0 - ramp(t, 1.72, 2.05))
			_pylons[i].position.y = lerpf(-(TALL + 4), 0.0, up) * S
			_pylons[i].visible = up > 0.01
		var on := swell(t, 0.24, 0.43, 1.5, 1.72)
		_lens.set_shader_parameter("power", 0.7 + 1.6 * on)
		for i in _bars.size(): Forge.dial(_bars[i], 1.35 * swell(t, 0.23 + (i / 4) * 0.05, 0.29 + (i / 4) * 0.05, 1.5, 1.7) * (0.85 + 0.15 * sin(now * 51.0 + i)))
		for w: MeshInstance3D in _walls:
			tune(w, {"t": now})
			Forge.dial(w, 0.26 * on)
		Forge.dial(_low, 2.2 * swell(t, 0.02, 0.15, 1.5, 1.7))
		var lift := smoothstep(0.46, 0.68, t)
		var basis := Basis(Vector3.RIGHT, 0.42 * lift) * Basis(Vector3.UP, -_roll)
		_hub.transform = Transform3D(basis, spot(0, 2.0 * lift, 0.6 + 27.0 * lift))
		# Tres cortes seguidos.
		var along := Vector3.ZERO
		var here := Vector3.ZERO
		var cutting := 0.0
		for i in 3:
			var u := clampf((t - 0.70 - i * 0.15) / 0.14, 0.0, 1.0)
			along[i] = lerpf(-46.0, 48.0, u)
			if u > 0.0 and u < 1.0:
				cutting = 1.0
				var c: Vector3 = _cuts[i]
				var p := Vector2(c.x, c.y) * c.z + Vector2(-c.y, c.x) * along[i]
				here = _hub.transform * (Vector3(clampf(p.x, -25, 25), 0.4, clampf(p.y, -36, 36)) * S)
		var gone := clampf((t - 1.34) / 0.42, 0.0, 1.0)
		_paint.set_shader_parameter("along", along)
		_paint.set_shader_parameter("heat", swell(t, 0.70, 0.74, 1.30, 1.75))
		_paint.set_shader_parameter("gone", gone)
		_paint.set_shader_parameter("dim", lerpf(f.shade(), 0.95, lift))
		_hub.visible = gone < 1.0 and _bits != null
		var open := smoothstep(1.12, 1.45, t)
		for one: Array in _pieces:
			var away: Vector2 = one[1].normalized() * (7.0 + 3.0 * one[3]) * open
			var turn := Basis(Vector3.UP, one[2] * 0.5 * open) * Basis(Vector3(one[1].y, 0, -one[1].x).normalized(), -0.28 * open)
			var mid := Vector3(one[1].x, 0, one[1].y) * S
			one[0].transform = Transform3D(turn, mid + Vector3(away.x, (one[3] - 0.3) * 9.0 * open, away.y) * S - turn * mid)
		for i in 4:
			var on_ray := cutting > 0.0
			Forge.dial(_rays[i], 2.4 * cutting)
			if on_ray: stretch(_rays[i], _pylons[i].position + Vector3(0, TALL, 0) * S, here)
		_mark.visible = cutting > 0.0
		_mark.position = here
		_spark.position = here if cutting > 0.0 else _hub.position
		tune(_spark, {"t": t - 0.70 if t > 0.70 and t < 1.2 else -1.0})
		if _bits != null:
			tune(_bits, {"t": t - 1.34, "from": _hub.position / S, "pose": basis})
			_bits.visible = t > 1.34
		_lamp.position = spot(0, 0, 46)
		_lamp.light_energy = 0.22 * on + 0.3 * cutting


## Ring of Destruction: un collar de acero con ocho cargas baja sobre el monstruo, se cierra, cuenta
## tres y estalla. La onda de fuego alcanza las dos capsulas de LP.
class Collar extends Kit:
	const HOLD := 0.56
	const FREE := 1.72                 # el fuego llega a las dos capsulas de LP
	const ENDS := 2.4
	const DIGITS := {3: [0, 1, 2, 3, 6], 2: [0, 1, 6, 4, 3], 1: [1, 2], 0: [0, 1, 2, 3, 4, 5]}
	var _source: Array
	var _collar: Node3D
	var _leds: ShaderMaterial
	var _claws := []
	var _segs := []
	var _card: MeshInstance3D
	var _bits: MultiMeshInstance3D
	var _fires := []
	var _smoke: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _shock: MeshInstance3D
	var _lamp: OmniLight3D
	var _halo: MeshInstance3D
	var _comets := []
	var _heads := []
	var _jets := []
	var _debris := []


	## `goals`: centro en pantalla de las dos capsulas de LP.
	func _init(forge: Forge, place: Vector2, from: Vector2, goals: Array) -> void:
		super(forge, place, RED)
		_source = frame_light(from, Color(1.0, 0.25, 0.6))
		_leds = f.lamp_paint(RED, 1.0)
		_collar = f.model(["collar"], _build, Transform3D(Basis.IDENTITY, spot()), null, [_leds])
		for i in 4: _claws.append(f.model(["collar claw"], _claw, Transform3D.IDENTITY, _collar))
		for i in 7:
			var flat := i in [0, 3, 6]
			var x := 0.0 if flat else (2.6 if i in [1, 2] else -2.6)
			var y: float = {0: 4.4, 1: 2.2, 2: -2.2, 3: -4.4, 4: -2.2, 5: 2.2, 6: 0.0}[i]
			_segs.append(f.add(f.box(4.4 if flat else 1.1, 1.1 if flat else 3.6, 0.8, 0.2), f.lamp_paint(RED.lerp(Color.WHITE, 0.15), 2.6), Transform3D(Basis.IDENTITY, Vector3(x, 8.5 + y, 57.2) * S), _collar, false))
		for i in 4:
			var jet := thread(arc(Vector3.ZERO, Vector3(0, -16, 0) * S, 0, 8), 1.7, Digital.CYAN)
			_jets.append(jet)
		for i in 6: _fires.append(fireball(20.0, i * 4.3))
		_smoke = smoke(46, spot(), {"tone": Color(0.16, 0.13, 0.13), "power": 0.75, "until": 0.35, "life": 0.95, "climb": 70.0, "drift": 60.0, "size": 46.0})
		_spark = sparks(260, spot(0, 0, 8), {"tone": AMBER, "reach": 190.0, "spread": 0.95, "life": 0.7, "until": 0.10, "wide": 0.7, "fall": 80.0})
		_shock = f.add(f.ring(1.0, 0.012, 96), f.ray_paint(Color(1.0, 0.45, 0.12)), Transform3D.IDENTITY, null, false)
		_lamp = f.lamp(spot(0, 0, 40), Color(1.0, 0.45, 0.15), 0.0, 4.0)
		_halo = f.halo(spot(0, 0, 24), 330, Color(1.0, 0.42, 0.12), 0.0)
		for i in 14:
			var bit := f.add(f.box(7 + i % 4 * 2, 3, 5 + i % 3 * 2, 1), f.metal(Forge.SHELL if i % 2 else Forge.DARK, 0.3, 0.8), Transform3D.IDENTITY)
			_debris.append([bit, f._rng.randf() * TAU, 60 + f._rng.randf() * 90, f._rng.randf()])
		for goal: Vector2 in goals:
			var a := spot(0, 0, 26)
			var b := f.above(goal, 20.0)
			_comets.append(trail(arc(a, b, 50.0, 60), 6.5, Color(1.0, 0.30, 0.04), 0.5))
			_heads.append([f.halo(a, 90, Color(1.0, 0.5, 0.15), 0.0), a, b, fireball(9.0, 3.0 + goal.y)])


	func take(texture: Texture2D, roll: float, tomb: Vector2) -> void:
		_card = sick(texture, at, roll)
		_bits = shred(texture, at, roll, tomb, {"melt": 0.2, "trip": 0.8, "arch": 30.0})


	func _build(n: Node3D) -> void:
		var out := Forge.octagon(42, 53, 14)
		var in_ := Forge.octagon(31, 42, 10.5)
		f.add(f.frame(out, in_, 2, 9, 1.6), f.metal(Forge.DARK, 0.28, 0.5), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(40, 51, 13.4), Forge.octagon(37.6, 48.6, 12.6), 8, 11.5, 1.0), f.metal(Forge.CHROME, 0.18, 0.3, 1.0), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(34.4, 45.4, 11.6), Forge.octagon(32.4, 43.4, 11.0), 8, 11.0, 0.8), f.metal(Forge.SHELL, 0.24, 0.4, 0.85), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(37.0, 48.0, 12.4), Forge.octagon(35.0, 46.0, 11.8), 8, 9.6, 0.1), f.slot(0), Transform3D.IDENTITY, n, false)
		# Ocho cargas: cartuchos rojos en su cuna.
		for at_: Array in [[-17, -48, 0.0], [17, -48, 0.0], [-17, 48, 0.0], [17, 48, 0.0], [-37, -22, 1.5708], [-37, 22, 1.5708], [37, -22, 1.5708], [37, 22, 1.5708]]:
			var basis := Basis(Vector3.UP, at_[2])
			var hub := f.hub(Vector3(at_[0], 11, at_[1]) * S, n)
			hub.basis = basis
			put(hub, f.box(23, 5, 11, 2), f.metal(Forge.STEEL, 0.26, 0.4), 0, 0, 0)
			for k: float in [-1.0, 1.0]:
				f.rod(Vector3(-9, 4, k * 2.8) * S, Vector3(9, 4, k * 2.8) * S, 2.9, f.metal(Color(0.62, 0.05, 0.04), 0.32, 0.4, 0.35), hub)
				f.rod(Vector3(-10.4, 4, k * 2.8) * S, Vector3(10.4, 4, k * 2.8) * S, 1.5, f.metal(Forge.CHROME, 0.2, 0.2, 1.0), hub)
			for x: float in [-5.5, 5.5]: put(hub, f.box(2.4, 7.4, 12.4, 0.6), f.metal(Forge.DARK, 0.3, 0.3), x, 3.6, 0)
			put(hub, f.box(3.4, 1.4, 3.4, 0.4), f.slot(0), 0, 7.4, 0, Basis.IDENTITY, false)
		# Pantalla de la cuenta atras, al frente.
		put(n, sheet([[-12, -9], [12, -9], [15, -4], [15, 7], [11, 11], [-11, 11], [-15, 7], [-15, -4]], 7, 1.6), f.metal(Forge.SHELL, 0.24, 0.4, 0.85), 0, 8.5, 53, UPRIGHT)
		put(n, sheet([[-7, -7], [7, -7], [7, 7], [-7, 7]], 1.4, 0.4), f.metal(Forge.RUBBER, 0.3, 0.1, 0.3), 0, 8.5, 56.4, UPRIGHT)
		for x: float in [-10.8, 10.8]:
			for y: float in [-3.0, 1.0, 5.0]: put(n, f.box(2.4, 1.6, 1, 0.2), f.slot(0), x, 8.5 + y, 56.8, Basis.IDENTITY, false)
		# Cables entre cargas.
		for s: float in [-1.0, 1.0]:
			var c := []
			for i in 21: c.append(Vector3(s * (40 + 3.2 * sin(i / 20.0 * PI)), 10 + 1.6 * sin(i * 1.3), lerpf(-12, 12, i / 20.0)) * S)
			f.add(Forge.hose(c, 0.9), f.metal(Color(0.7, 0.08, 0.05), 0.4, 0.1, 0.1), Transform3D.IDENTITY, n)


	func _claw(n: Node3D) -> void:
		put(n, sheet([[-5, 6], [5, 6], [5, -4], [2, -10], [-2, -10], [-5, -4]], 5, 1.2), f.metal(Forge.CHROME, 0.2, 0.3, 1.0), 0, 0, 0, UPRIGHT)
		f.rod(Vector3(-6.5, 4, 0) * S, Vector3(6.5, 4, 0) * S, 3, f.metal(Forge.DARK, 0.3), n)


	func pose(t: float) -> void:
		var boom := t - 1.16
		power(swell(t, 0.0, 0.2, 2.1, 2.4))
		dial_frame(_source, swell(t, 0.0, 0.12, 1.2, 1.5))
		var down := smoothstep(0.02, 0.40, t)
		var high := lerpf(150.0, 0.0, down) + 1.4 * sin(clampf((t - 0.40) / 0.10, 0.0, 1.0) * PI)
		_collar.visible = boom < 0.0 and t > 0.0
		_collar.transform = Transform3D(Basis(Vector3.UP, (1.0 - down) * 0.7), spot(0, 0, high))
		for i in 4:
			var side := Basis(Vector3.UP, i * PI / 2)
			var reach := 44.0 if i % 2 else 55.0
			var shut := land(t, 0.44, 0.58)
			_claws[i].transform = Transform3D(side * Basis(Vector3.RIGHT, lerpf(-1.1, 0.0, shut)), side * Vector3(0, 8, reach) * S)
			_claws[i].visible = i != 0 and i != 2 or i == 2
			var foot: Vector3 = _collar.transform * (Vector3((-1 if i % 2 else 1) * 37, 2, (-1 if i < 2 else 1) * 46) * S)
			_jets[i].position = foot
			tune(_jets[i], {"shown": Vector2(-1, 2)})
			Forge.dial(_jets[i], 1.8 * swell(t, 0.0, 0.05, 0.34, 0.42))
		var count := 3 - clampi(int((t - 0.56) / 0.2), 0, 3)
		var beat := 1.0 - fposmod(t - 0.56, 0.2) / 0.2 if t > 0.56 else 0.4
		_leds.set_shader_parameter("power", 0.8 + 2.4 * beat)
		for i in 7: _segs[i].visible = t > 0.5 and i in DIGITS[count]
		if _card != null: tune(_card, {"dim": f.shade(), "heat": 0.10 * beat * smoothstep(0.5, 0.6, t) + 1.2 * smoothstep(1.08, 1.16, t), "gone": clampf(boom / 0.12, 0.0, 1.0)})
		if _card != null: _card.visible = boom < 0.12
		var age := clampf(boom / 0.95, 0.0, 1.0)
		for i in _fires.size():
			var a := i * TAU / 5.0 + 0.4
			var way := Vector3.ZERO if i == 0 else Vector3(cos(a) * 24, 6 + 5 * (i % 3), sin(a) * 26)
			var own := clampf((boom - i * 0.012) / (0.72 + 0.05 * i), 0.0, 1.0)
			_fires[i].visible = own > 0.0 and own < 1.0
			_fires[i].transform = Transform3D(Basis.from_scale(Vector3.ONE * (44.0 if i == 0 else 29.0) * (1.0 - pow(1.0 - own, 4.0)) * (1.0 + 0.25 * own)), spot() + (Vector3(0, 20 + 26 * own, 0) + way * (0.5 + 0.8 * own)) * S)
			tune(_fires[i], {"age": own})
		tune(_smoke, {"t": boom - 0.14})
		tune(_spark, {"t": boom})
		var wide := 30.0 + 230.0 * (1.0 - pow(1.0 - clampf(boom / 0.55, 0.0, 1.0), 2.0))
		_shock.transform = Transform3D(Basis.from_scale(Vector3(wide, 5, wide)), spot(0, 0, 3))
		Forge.dial(_shock, 0.9 * swell(boom, 0.0, 0.03, 0.15, 0.5))
		_lamp.light_energy = 0.12 * beat * smoothstep(0.5, 0.6, t) + 2.2 * swell(boom, 0.0, 0.03, 0.2, 0.8)
		Forge.dial(_halo, 0.7 * swell(boom, 0.0, 0.03, 0.10, 0.5))
		for d: Array in _debris:
			var u := clampf(boom / 0.8, 0.0, 1.0)
			d[0].visible = u > 0.0 and u < 1.0
			d[0].transform = Transform3D(Basis(Vector3(d[3], 1, 0.4).normalized(), u * 12 + d[1]) * Basis.from_scale(Vector3.ONE * (1.0 - smoothstep(0.8, 1.0, u))), spot() + Vector3(cos(d[1]) * d[2] * u, 10 + (60 + 50 * d[3]) * 4 * u * (1 - u), sin(d[1]) * d[2] * u) * S)
		if _bits != null:
			tune(_bits, {"t": boom - 0.35})
			_bits.visible = boom > 0.35
		for i in 2:
			var u := clampf((boom - 0.10) / 0.45, 0.0, 1.0)
			var e := u * u * (3.0 - 2.0 * u)
			tune(_comets[i], {"head": e})
			Forge.dial(_comets[i], 2.2 * swell(boom, 0.10, 0.16, 0.6, 0.85))
			_heads[i][0].position = (_heads[i][1] as Vector3).lerp(_heads[i][2], e) + Vector3(0, 50 * S * sin(e * PI), 0)
			_heads[i][3].position = _heads[i][0].position
			_heads[i][3].visible = u > 0.0 and u < 1.0
			tune(_heads[i][3], {"age": 0.12 + 0.3 * u})
			Forge.dial(_heads[i][0], 1.4 * swell(boom, 0.10, 0.16, 0.58, 0.8))


## Crush Card: el monstruo sacrificado alimenta una capsula de laboratorio que sale de su casilla. Se
## abre y el virus salta a los monstruos de 1500 ATK o mas, que se pudren.
class Virus extends Kit:
	const STARTS := 0.16
	const HOLD := 1.06
	const FREE := 2.30
	const ENDS := 3.1
	const GREEN := Color(0.16, 1.0, 0.22)
	var _source: Array
	var _pit: Pit
	var _tank: Node3D
	var _lid: Node3D
	var _leds: ShaderMaterial
	var _glass: MeshInstance3D
	var _broth: MeshInstance3D
	var _germ: Node3D
	var _small := []
	var _sick := []
	var _steam: MultiMeshInstance3D
	var _bubbles: MultiMeshInstance3D
	var _lamp: OmniLight3D
	var _shine: MeshInstance3D


	func _init(forge: Forge, place: Vector2, from: Vector2, ground: Texture2D) -> void:
		super(forge, place, GREEN)
		_source = frame_light(from, Color(1.0, 0.25, 0.6))
		_pit = pit(place, 60, ground, Vector2(31, 42), 0.7)
		_leds = f.lamp_paint(GREEN, 1.0)
		_tank = f.model(["tank"], _build, Transform3D(Basis.IDENTITY, spot()), null, [_leds])
		_lid = f.model(["tank lid"], _build_lid, Transform3D.IDENTITY, _tank, [_leds])
		_glass = f.add(f.tube(19.4, 19.4, 44, 40), f.paint(GLASS, {"tone": Color(0.5, 1.0, 0.6)}), Transform3D(Basis.IDENTITY, Vector3(0, 33, 0) * S), _tank, false)
		_broth = f.add(f.tube(17, 17, 40, 32), f.paint(Forge.SOFT, {"tone": GREEN, "power": 0.0, "sharp": 1.6}), Transform3D(Basis.IDENTITY, Vector3(0, 32, 0) * S), _tank, false)
		_bubbles = cubes(RISE, 40, shades(GREEN, 0.7), {"shape": Vector3(9, 9, 40), "power": 1.2}, Vector3(0, 11, 0) * S, [], _tank)
		_germ = f.model(["germ"], _build_germ, Transform3D.IDENTITY)
		_shine = f.halo(Vector3.ZERO, 90, GREEN, 0.0)
		_lamp = f.lamp(Vector3.ZERO, GREEN, 0.0, 1.9)
		_steam = smoke(26, spot(0, 0, 40), {"tone": Color(0.25, 0.6, 0.3), "until": 0.5, "life": 0.9, "climb": 34.0, "drift": 34.0, "size": 26.0, "power": 0.4})


	## `victims`: [{texture, at, roll, tomb}], los monstruos que se pudren.
	func take(victims: Array) -> void:
		var n := 0
		for v: Dictionary in victims:
			var card := sick(v["texture"], v["at"], v["roll"])
			var bits := shred(v["texture"], v["at"], v["roll"], v["tomb"], {"melt": 0.45, "trip": 0.8, "arch": 34.0})
			var lamp := f.lamp(Forge.place(v["at"].x, v["at"].y, 24), GREEN, 0.0, 0.9)
			var gas := smoke(14, Forge.place(v["at"].x, v["at"].y, 2), {"tone": Color(0.16, 0.5, 0.2), "until": 0.7, "life": 0.9, "climb": 30.0, "drift": 24.0, "size": 24.0, "power": 0.35})
			_sick.append([v, card, bits, lamp, gas])
			for i in 7:
				f._rng.seed = n * 31 + 5
				n += 1
				var goal := Forge.place(v["at"].x + (f._rng.randf() - 0.5) * 40, v["at"].y + (f._rng.randf() - 0.5) * 60, 3)
				var way := arc(spot(0, 0, 52), goal, 34.0 + 40.0 * f._rng.randf(), 40)
				var bend := Vector3(f._rng.randf() - 0.5, 0, f._rng.randf() - 0.5) * 70 * S
				for k in way.size(): way[k] += bend * sin(k / 40.0 * PI)
				var size := 0.26 + 0.20 * f._rng.randf()
				_small.append([f.model(["germ"], _build_germ, Transform3D.IDENTITY), trail(way, 1.5 * size / 0.3, GREEN, 0.34), way, f._rng.randf() * 0.26, size, f._rng.randf() * TAU])


	func _build(n: Node3D) -> void:
		var q := func(r: float) -> PackedVector2Array: return Forge.ngon(r, 12, PI / 12)
		f.add(f.prism(q.call(26), -6, 7, 1.8), f.metal(Forge.DARK, 0.3, 0.5), Transform3D.IDENTITY, n)
		f.add(f.frame(q.call(26.8), q.call(22.4), 5, 10, 1.4), f.metal(Forge.SHELL, 0.24, 0.4, 0.85), Transform3D.IDENTITY, n)
		f.add(f.prism(q.call(20.5), 6, 11, 1.0), f.metal(Forge.STEEL, 0.3, 0.4), Transform3D.IDENTITY, n)
		f.add(f.frame(q.call(26.6), q.call(25.0), 0.5, 2.5, 0.1), f.slot(0), Transform3D.IDENTITY, n, false)
		for i in 4:
			var a := PI / 4 + i * PI / 2
			var way := Vector3(cos(a), 0, sin(a))
			f.rod((way * 21.6 + Vector3(0, 8, 0)) * S, (way * 21.6 + Vector3(0, 55, 0)) * S, 1.9, f.metal(Forge.CHROME, 0.16, 0.2, 1.0), n)
			var turn := Basis(Vector3.UP, -a + PI / 2)
			put(n, f.box(9, 9, 6, 1.4), f.metal(Forge.SHELL, 0.24, 0.4, 0.85), way.x * 22.6, 9, way.z * 22.6, turn)
			put(n, f.box(4.6, 1.4, 1, 0.2), f.slot(0), way.x * 25.8, 10, way.z * 25.8, turn, false)
		for y: float in [22.0, 33.0, 44.0]: f.add(f.ring(20.2, 0.55, 40), f.metal(Forge.STEEL, 0.2, 0.3, 1.0), Transform3D(Basis.IDENTITY, Vector3(0, y, 0) * S), n)
		for s: float in [-1.0, 1.0]:
			var c := []
			for i in 25: c.append(Vector3(s * (26 + 5.0 * sin(i / 24.0 * PI)), lerpf(4, 52, i / 24.0), 4.0 * sin(i * 0.4)) * S)
			f.add(Forge.hose(c, 1.7), f.metal(Forge.RUBBER, 0.4, 0.1, 0.1), Transform3D.IDENTITY, n)


	func _build_lid(n: Node3D) -> void:
		var q := func(r: float) -> PackedVector2Array: return Forge.ngon(r, 12, PI / 12)
		f.add(f.prism(q.call(23.4), 0, 5, 1.0, true), f.metal(Forge.DARK, 0.3, 0.4), Transform3D.IDENTITY, n)
		f.add(f.prism(q.call(26), 4, 12, 3.4), f.metal(Forge.SHELL, 0.22, 0.4, 0.88), Transform3D.IDENTITY, n)
		f.add(f.prism(q.call(17.5), 11.5, 13.4, 0.8), f.metal(Forge.DARK, 0.26, 0.3), Transform3D.IDENTITY, n)
		# Simbolo de riesgo biologico.
		for i in 3:
			var a := -PI / 2 + i * TAU / 3
			f.add(f.ring(5.4, 1.0, 30), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(cos(a) * 6.4, 13.8, sin(a) * 6.4) * S), n, false)
		f.add(f.ring(5.0, 0.7, 30), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 13.8, 0) * S), n, false)
		for i in 4:
			var a := PI / 4 + i * PI / 2
			put(n, f.box(8, 5, 7, 1.4), f.metal(HAZARD, 0.4, 0.5, 0.3), cos(a) * 23.6, 8, sin(a) * 23.6, Basis(Vector3.UP, -a + PI / 2))
			stud(Vector3(cos(a + PI / 4) * 20.8, 12.0, sin(a + PI / 4) * 20.8) * S, 1.5, n)


	func _build_germ(n: Node3D) -> void:
		f.add(ball(10.5, 36), f.metal(Color(0.10, 0.42, 0.12), 0.38, 0.8, 0.25), Transform3D.IDENTITY, n)
		for p: Vector3 in globe(14): f.add(ball(3.6, 14), f.metal(Color(0.20, 0.70, 0.20), 0.35, 0.5, 0.2), Transform3D(Basis.IDENTITY, p * 8.6 * S), n)
		for p: Vector3 in globe(30):
			f.rod(p * 9.5 * S, p * 15.0 * S, 0.75, f.metal(Color(0.22, 0.55, 0.18), 0.35, 0.3, 0.4), n)
			f.add(ball(2.0, 12), f.glow(Color(0.25, 1.0, 0.18), 0.9), Transform3D(Basis.IDENTITY, p * 15.4 * S), n, false)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 2.6, 2.9))
		dial_frame(_source, swell(t, 0.0, 0.12, 1.5, 1.9))
		var up := smoothstep(0.42, 0.80, t) * (1.0 - smoothstep(2.0, 2.35, t))
		_pit.pose(swell(t, 0.16, 0.36, 2.3, 2.55))
		_tank.visible = up > 0.01
		_tank.position = spot(0, 0, lerpf(-82.0, 0.0, up))
		var open := smoothstep(0.90, 1.06, t) * (1.0 - smoothstep(1.8, 1.98, t))
		_lid.transform = Transform3D(Basis(Vector3.RIGHT, -0.95 * open) * Basis(Vector3.UP, 0.5 * open), Vector3(0, 55 + 14 * open, -22 * open) * S)
		_leds.set_shader_parameter("power", 0.7 + 0.5 * up + 0.3 * sin(now * 18.0) * up)
		Forge.dial(_broth, 0.10 * up * (1.0 - 0.6 * open))
		tune(_bubbles, {"t": t, "on": up})
		var beat := 1.0 + 0.05 * sin(now * 22.0)
		var out := smoothstep(0.98, 1.12, t)
		var here := _tank.position + Vector3(0, 33 + 26 * out, 0) * S
		_germ.visible = up > 0.01 and t < 1.42
		_germ.transform = Transform3D(Basis(Vector3(0.3, 1, 0.2).normalized(), t * 2.6) * Basis.from_scale(Vector3.ONE * (1.05 + 0.45 * out) * beat * (1.0 - smoothstep(1.22, 1.42, t))), here)
		_shine.position = here
		Forge.dial(_shine, 0.22 * swell(t, 0.6, 0.8, 1.2, 1.5))
		_lamp.position = spot(0, 0, 58)
		_lamp.light_energy = 0.36 * up * (0.8 + 0.2 * sin(now * 18.0))
		tune(_steam, {"t": t - 0.92})
		for one: Array in _small:
			var u := clampf((t - 1.08 - one[3]) / 0.42, 0.0, 1.0)
			var e := 1.0 - pow(1.0 - u, 1.7)
			var k := e * 40.0
			var spot_: Vector3 = (one[2][int(k)] as Vector3).lerp(one[2][mini(int(k) + 1, 40)], k - int(k))
			var rest := 1.0 - smoothstep(0.0, 0.35, t - 1.5 - one[3])
			one[0].visible = u > 0.0 and rest > 0.02
			one[0].transform = Transform3D(Basis(Vector3(0.4, 1, 0.3).normalized(), t * 9.0 + one[5]) * Basis.from_scale(Vector3.ONE * one[4] * rest), spot_)
			tune(one[1], {"head": e})
			Forge.dial(one[1], 1.1 * swell(u, 0.0, 0.1, 0.8, 1.0))
		for one: Array in _sick:
			var rot := clampf((t - 1.34) / 0.62, 0.0, 1.0)
			var away := clampf((t - 1.96) / 0.45, 0.0, 1.0)
			tune(one[1], {"dim": f.shade(), "rot": rot, "gone": away})
			one[1].visible = away < 1.0
			tune(one[2], {"t": t - 1.96})
			one[2].visible = t > 1.96
			one[3].light_energy = 0.34 * swell(t, 1.35, 1.6, 2.1, 2.4)
			tune(one[4], {"t": t - 1.45})
