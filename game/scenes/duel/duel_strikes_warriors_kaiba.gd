extends RefCounted
## Armas de los guerreros de Kaiba: sable de luz (Pen K30), hacha (K32) y falange de lanzas (K33).

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Sable: sube de la carta, se enciende el filo y corta al rival de un tajo ancho.
class Sword extends Base.Blow:
	const HIT := 0.72
	const ENDS := 1.75
	const BREAKS := 0.0
	const LONG := 132.0
	const WINDS := 0.54                # empieza el tajo
	var _hilt: Node3D
	var _aura: MeshInstance3D
	var _sweep: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _leds: ShaderMaterial


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.30, 0.78, 1.0)))
		_leds = f.lamp_paint(tone.lerp(Color.WHITE, 0.25), 1.6)
		_hilt = f.model(["k30 sword"], _build_sword, Transform3D.IDENTITY, null, [_leds])
		_aura = f.add(f.prism(PackedVector2Array([Vector2(-11, 6), Vector2(11, 6), Vector2(12, 100), Vector2(0, LONG + 6), Vector2(-12, 100)]), -0.4, 0.4, 0.1, true), f.ray_paint(tone), Transform3D.IDENTITY, _hilt, false)
		_sweep = _fan(func(u: float) -> Array: return [_hand(1.0), _blade_way(u, 1.0)], 34, LONG, tone)
		_spark = sparks(260, _end + Vector3(0, 6, 0) * S, {"until": 0.12, "life": 0.6, "reach": 140.0, "spread": 0.7, "way": Vector3(_way.y, 0.7, -_way.x), "tone": tone, "power": 2.2})


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[atan2(-_way.y, -_way.x) + 0.35, 2.0]])


	## El filo va hacia +Z; la hoja, plana en Y.
	func _build_sword(n: Node3D) -> void:
		var blade := PackedVector2Array([Vector2(-7.5, 4), Vector2(7.5, 4), Vector2(8.5, 98), Vector2(0, LONG), Vector2(-8.5, 98)])
		f.add(f.prism(blade, -1.7, 1.7, 1.5, true), chrome(), Transform3D.IDENTITY, n)
		f.add(f.prism(PackedVector2Array([Vector2(-2.6, 4), Vector2(2.6, 4), Vector2(1.6, 94), Vector2(-1.6, 94)]), -2.5, 2.5, 0.6, true), dark(), Transform3D.IDENTITY, n)
		f.add(f.prism(PackedVector2Array([Vector2(-0.9, 8), Vector2(0.9, 8), Vector2(0.6, 88), Vector2(-0.6, 88)]), -3.0, 3.0, 0.2, true), f.slot(0), Transform3D.IDENTITY, n, false)
		for s: float in [-1.0, 1.0]:
			f.add(f.prism(PackedVector2Array([Vector2(s * 7.4, 6), Vector2(s * 8.8, 6), Vector2(s * 9.6, 97), Vector2(s * 0.4, LONG + 2), Vector2(s * 0.2, LONG - 2), Vector2(s * 8.2, 96)]), -0.7, 0.7, 0.1, true), f.slot(0), Transform3D.IDENTITY, n, false)
			f.add(f.prism(PackedVector2Array([Vector2(0, -7), Vector2(s * 16, -5), Vector2(s * 31, -15), Vector2(s * 27, 1), Vector2(s * 12, 8), Vector2(0, 9)]), -4.6, 4.6, 2.0, true), shell(), Transform3D.IDENTITY, n)
			f.add(f.prism(PackedVector2Array([Vector2(s * 9, -2), Vector2(s * 20, -3), Vector2(s * 24, -6), Vector2(s * 19, 2), Vector2(s * 9, 4)]), -5.4, 5.4, 0.4, true), f.slot(0), Transform3D.IDENTITY, n, false)
		f.add(f.prism(Forge.ngon(8.4, 8), -6.2, 6.2, 1.6, true), dark(), Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.ngon(5.0, 8), -7.2, 7.2, 0.6, true), f.slot(0), Transform3D.IDENTITY, n, false)
		f.rod(Vector3(0, 0, -8) * S, Vector3(0, 0, -36) * S, 3.7, black(), n)
		for k in 5: f.rod(Vector3(0, 0, -11 - k * 5.2) * S, Vector3(0, 0, -12.6 - k * 5.2) * S, 4.5, steel(), n)
		f.add(ball(6.2, 18), chrome(), Transform3D(Basis.IDENTITY, Vector3(0, 0, -39) * S), n)


	## Si el rival esta lejos, el sable se le acerca hasta que lo alcanza.
	func _hand(go: float) -> Vector3:
		return _path(lerpf(0.0, maxf(0.26, 1.0 - 96.0 / maxf(_far, 1.0)), go), 46, lerpf(0.0, -10.0, go))


	## Hacia donde apunta el filo: `cut` 0, armado a la derecha y en alto; 1, tumbado al otro lado.
	func _blade_way(cut: float, laid: float) -> Vector3:
		var turn := lerpf(-1.05, 0.95, cut)
		var high := lerpf(1.45, lerpf(0.62, -0.16, smoothstep(0.0, 0.5, cut)), laid)
		var flat := _way.rotated(-turn)
		return Vector3(flat.x * cos(high), sin(high), flat.y * cos(high)).normalized()


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.4, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.04, 0.32, 0.5) * (1.0 - smoothstep(1.24, 1.56, t)) * left
		var laid := smoothstep(0.34, 0.54, t) * (1.0 - smoothstep(1.02, 1.30, t))
		var cut := smoothstep(WINDS, WINDS + 0.30, t)
		if held: cut = minf(cut, 0.52)
		var way := _blade_way(cut, laid)
		var side := Vector3(0, 0.35, facing).lerp(Vector3.UP, laid)
		side = (side - way * side.dot(way)).normalized()
		_hilt.transform = Transform3D(Basis(side.cross(way), side, way).scaled_local(Vector3.ONE * maxf(up, 0.01)), _hand(laid) + Vector3(0, lerpf(-60, 0, up), 0) * S)
		_hilt.visible = up > 0.02
		var lit := smoothstep(0.22, 0.40, t) * up
		_leds.set_shader_parameter("power", 0.3 + 1.6 * lit)
		Forge.dial(_aura, 0.16 * lit)
		tune(_sweep, {"head": cut, "power": 1.5 * swell(t, WINDS, WINDS + 0.06, 0.88, 1.14) * left})
		tune(_spark, {"t": t - HIT})
		if not _parts.is_empty(): _scatter(t - HIT - BREAKS if struck else -1.0, 20.0, 12.0)
		_shine.light_energy = 0.30 * swell(t, HIT - 0.06, HIT, 0.85, 1.2) * _alive()
		_white.light_energy = 1.25 * up


## Hacha de dos filos: gira sobre la carta, cruza la mesa dando vueltas y se clava en la del rival.
class Axe extends Base.Arm:
	const HIT := 0.76
	const ENDS := 1.75
	const BREAKS := 0.0
	const FLIES := 0.48
	var _axe: Node3D
	var _trails := []
	var _leds: ShaderMaterial
	var _crack: MeshInstance3D
	var _rocks: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _wave: MeshInstance3D
	var _gash: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.26, 0.10)))
		_leds = f.lamp_paint(tone.lerp(Color.WHITE, 0.12), 1.4)
		_axe = f.model(["k32 axe"], _build, Transform3D.IDENTITY, null, [_leds])
		for s: float in [0.0, PI]:
			_trails.append(_fan(func(u: float) -> Array:
				var g := s - (1.0 - u) * 2.9
				return [Vector3.ZERO, Vector3(sin(g), 0, cos(g))], 24, 74 if s == 0.0 else 58, tone))
		_crack = _floor(Vector2(170, 170), Base.CRACKS, {"tone": tone})
		_rocks = _chunks(f.box(6.0, 5.0, 5.0, 1.2), 60, {"size": 0.8, "spin": 9.0, "deep": Color(0.10, 0.11, 0.14), "bright": Color(0.52, 0.57, 0.64)})
		_spark = sparks(150, _end + Vector3(0, 6, 0) * S, {"until": 0.08, "life": 0.5, "reach": 130.0, "spread": 0.8, "way": Vector3(_way.x, 0.9, _way.y), "tone": tone, "power": 1.3})
		_wave = f.add(f.ring(30, 1.4), f.ray_paint(tone.lerp(Color.WHITE, 0.35)), Transform3D.IDENTITY, null, false)
		# El tajo sigue por la mesa mas alla de la carta.
		_gash = f.add(f.prism(PackedVector2Array([Vector2(-1.6, -46), Vector2(1.6, -46), Vector2(2.6, 10), Vector2(0, 92), Vector2(-2.6, 10)]), 0, 0.8, 0.1, true), f.ray_paint(tone.lerp(Color.WHITE, 0.4)), Transform3D(_ahead(), Forge.place(goal.x, goal.y, 3)), null, false)


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[atan2(-_way.y, -_way.x) + PI / 2, 1.0]])


	## La cabeza esta en el origen, los filos van a los lados (X) y el mango baja por -Z.
	func _build(n: Node3D) -> void:
		var iron := f.metal(Color(0.30, 0.31, 0.36), 0.34, 0.8, 0.9)
		var bronze := f.metal(Color(0.72, 0.46, 0.24), 0.30, 0.5, 0.9)
		for s: float in [-1.0, 1.0]:
			var body := PackedVector2Array([Vector2(s * 5, -9), Vector2(s * 15, -12), Vector2(s * 29, -31), Vector2(s * 36, -17), Vector2(s * 38.5, 0), Vector2(s * 36, 17), Vector2(s * 29, 31), Vector2(s * 15, 12), Vector2(s * 5, 9)])
			var edge := PackedVector2Array([Vector2(s * 27, -29), Vector2(s * 31, -43), Vector2(s * 41, -24), Vector2(s * 45, 0), Vector2(s * 41, 24), Vector2(s * 31, 43), Vector2(s * 27, 29), Vector2(s * 33, 15), Vector2(s * 35, 0), Vector2(s * 33, -15)])
			f.add(f.prism(body, -4.2, 4.2, 2.2, true), iron, Transform3D.IDENTITY, n)
			f.add(f.prism(edge, -2.2, 2.2, 2.0, true), chrome(), Transform3D.IDENTITY, n)
			# Runas de fuego en la hoja y la linea del filo.
			f.add(f.prism(PackedVector2Array([Vector2(s * 11, -4), Vector2(s * 21, -14), Vector2(s * 24, -12), Vector2(s * 16, 0), Vector2(s * 24, 12), Vector2(s * 21, 14), Vector2(s * 11, 4)]), -5.0, 5.0, 0.4, true), f.slot(0), Transform3D.IDENTITY, n, false)
			f.add(f.prism(PackedVector2Array([Vector2(s * 29.5, -10), Vector2(s * 31, -10), Vector2(s * 32.4, 0), Vector2(s * 31, 10), Vector2(s * 29.5, 10), Vector2(s * 30.6, 0)]), -4.9, 4.9, 0.2, true), f.slot(0), Transform3D.IDENTITY, n, false)
		put(n, f.box(15, 12, 24, 3.4), bronze, 0, 0, 0)
		put(n, f.box(6, 14, 8, 2), f.slot(0), 0, 0, 0, Basis.IDENTITY, false)
		f.add(f.tube(5.0, 0.3, 20, 8), chrome(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, 22) * S), n)
		f.rod(Vector3(0, 0, -10) * S, Vector3(0, 0, -80) * S, 3.6, black(), n)
		for k in 7: f.rod(Vector3(0, 0, -44 - k * 5.0) * S, Vector3(0, 0, -46.4 - k * 5.0) * S, 4.5, bronze, n)
		f.rod(Vector3(0, 0, -14) * S, Vector3(0, 0, -38) * S, 4.4, steel(), n)
		for s: float in [-1.0, 1.0]: put(n, f.box(1.2, 5.4, 20, 0.3), f.slot(0), s * 2.6, 2.0, -26, Basis.IDENTITY, false)
		f.add(f.tube(5.2, 3.0, 8, 8), bronze, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, -83) * S), n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.4, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.04, 0.32, 0.5) * (1.0 - smoothstep(1.26, 1.58, t)) * left
		var fly := pow(clampf((t - FLIES) / (HIT - FLIES), 0.0, 1.0), 1.2)
		var back := 0.13 * swell(t, 0.30, FLIES, FLIES, FLIES + 0.08)
		var stick := smoothstep(HIT - 0.05, HIT, t)
		var pivot := _path(fly - back, lerpf(lerpf(8, 64, up), 22, fly) + 30 * sin(fly * PI), 22 * sin(fly * PI))
		# Coge vueltas y llega con el filo por delante.
		var turn := -1.2 + 5.5 * t + 34.0 * maxf(t - 0.28, 0.0) * smoothstep(0.28, 0.6, t)
		var spin := toward(0.42) * Basis(Vector3.UP, turn)
		var side := Vector3(_way.y, 0, -_way.x)
		var stuck := _square(side * 0.62 - Vector3.UP * 0.72, _way3() * 0.95 - Vector3.UP * 0.30)
		if stuck.y.y < 0.0: stuck = _square(side * -0.62 - Vector3.UP * 0.72, _way3() * 0.95 - Vector3.UP * 0.30)
		var shake := 0.05 * sin((t - HIT) * 60.0) * exp(-(t - HIT) * 9.0) if t > HIT else 0.0
		var base := Basis(Quaternion(spin).slerp(Quaternion(stuck), stick)) * Basis(Vector3.RIGHT, shake)
		var place := pivot + base.z * lerpf(20, 0, stick) * S
		if held: place += Vector3(0, 14 * stick, 0) * S
		_axe.transform = Transform3D(base.scaled_local(Vector3.ONE * maxf(1.12 * up, 0.01)), place)
		_axe.visible = up > 0.02
		var whirl := smoothstep(0.30, 0.46, t) * (1.0 - smoothstep(HIT - 0.02, HIT + 0.05, t)) * left
		for i in 2:
			_trails[i].transform = Transform3D(spin.scaled_local(Vector3.ONE * 1.05), pivot)
			tune(_trails[i], {"head": 1.0, "long": 0.95, "power": (1.15 if i == 0 else 0.55) * whirl})
		_leds.set_shader_parameter("power", 0.5 + 1.2 * smoothstep(0.24, 0.44, t))
		var after := maxf(t - HIT, 0.0)
		_crack.visible = after > 0.0 and after < 0.9 and _end.y <= 0.0 and _alive() > 0.02
		tune(_crack, {"age": after / 0.9, "open": 0.8 * (1.0 - pow(1.0 - clampf(after / 0.14, 0.0, 1.0), 2.0))})
		tune(_rocks, {"t": t - HIT})
		tune(_spark, {"t": t - HIT})
		_ripple(_wave, after / 0.34, 0.5, 2.0, 1.3)
		Forge.dial(_gash, 1.2 * swell(t, HIT - 0.01, HIT + 0.02, 0.86, 1.15) * _alive() if _end.y <= 0.0 else 0.0)
		if not _parts.is_empty(): _scatter(t - HIT - BREAKS if struck else -1.0, 30.0, 18.0)
		_shine.light_energy = 0.26 * swell(t, HIT - 0.02, HIT + 0.02, 0.9, 1.25) * _alive()
		_white.light_energy = 1.25 * up


## Falange: cinco lanzas se alinean en abanico sobre la carta y salen una tras otra a clavarse en el rival.
class Pikes extends Base.Tool:
	const HIT := 0.72
	const ENDS := 1.95
	const BREAKS := 0.36
	const ORDER_ := [2, 1, 3, 0, 4]
	const MARKS := [Vector2(-15, -20), Vector2(14, -13), Vector2(0, 3), Vector2(-14, 17), Vector2(16, 21)]
	var _pikes := []
	var _tails := []
	var _rings := []
	var _pricks := []
	var _leds: ShaderMaterial
	var _spark: MultiMeshInstance3D
	var _wave: MeshInstance3D
	var _boom: MeshInstance3D
	var _dust: MultiMeshInstance3D
	var _bits: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.74, 0.24)))
		_leds = f.lamp_paint(tone, 1.4)
		for i in 5:
			_pikes.append(f.model(["k33 pike"], _build_pike, Transform3D.IDENTITY, null, [_leds]))
			_tails.append(laser(1.5, tone))
			_rings.append(f.add(f.ring(11, 0.8), f.ray_paint(tone.lerp(Color.WHITE, 0.3)), Transform3D.IDENTITY, null, false))
			_pricks.append(sparks(46, Vector3.ZERO, {"until": 0.05, "life": 0.42, "reach": 70.0, "spread": 1.0, "tone": tone, "power": 1.4}))
		_spark = sparks(220, _end + Vector3(0, 8, 0) * S, {"until": 0.06, "life": 0.6, "reach": 150.0, "spread": 1.1, "tone": tone, "power": 1.5})
		_wave = f.add(f.ring(30, 1.6), f.ray_paint(tone.lerp(Color.WHITE, 0.35)), Transform3D.IDENTITY, null, false)
		_boom = f.halo(_end + Vector3(0, 12, 0) * S, 190, tone, 0.0)
		_dust = smoke(44, _end + Vector3(0, 3, 0) * S, {"tone": Color(0.52, 0.50, 0.46), "ring": 30.0, "until": 0.3, "life": 0.8, "climb": 18.0, "drift": 50.0, "size": 36.0, "power": 0.24})
		_bits = _chunks(f.box(5.0, 4.0, 4.4, 1.0), 60, {"size": 0.9, "spin": 9.0, "deep": Color(0.12, 0.11, 0.10), "bright": Color(0.62, 0.58, 0.52)})


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.55, 1.0], [1.75, -3.0], [2.65, 2.0]])


	## Lanza de justa: 104 de largo, con la punta en +Z y el centro de la hoja en el origen.
	func _build_pike(n: Node3D) -> void:
		var blade := f.metal(Color(0.80, 0.84, 0.90), 0.18, 0.25, 0.95)
		var gold := f.metal(Color(0.88, 0.62, 0.24), 0.26, 0.4, 0.95)
		var wood := f.metal(Color(0.18, 0.22, 0.34), 0.34, 0.4, 0.8)
		# Hoja en dos vertientes, con nervio.
		f.add(f.prism(poly([[-2.4, -14], [2.4, -14], [7.4, -5], [4.0, 14], [0, 36], [-4.0, 14], [-7.4, -5]]), -1.8, 1.8, 1.6, true), blade, Transform3D.IDENTITY, n)
		f.add(f.prism(poly([[-1.0, -12], [1.0, -12], [0.7, 14], [0, 29], [-0.7, 14]]), 1.2, 2.7, 0.3, true), f.slot(0), Transform3D.IDENTITY, n, false)
		for s: float in [-1.0, 1.0]:   # alas de la hoja
			f.add(f.prism(half([[2, -17], [13.5, -9], [15, -1], [9.5, -7], [3, -9]], s), -1.4, 1.4, 1.0, true), gold, Transform3D.IDENTITY, n)
		var lie := Basis(Vector3.RIGHT, PI / 2)
		f.add(f.tube(4.6, 3.4, 9, 18), gold, Transform3D(lie, Vector3(0, 0, -19) * S), n)
		f.add(f.tube(2.5, 2.5, 44, 16), wood, Transform3D(lie, Vector3(0, 0, -43) * S), n)
		for z: float in [-30.0, -46.0, -62.0]: f.add(f.ring(2.9, 0.75, 20), gold, Transform3D(lie, Vector3(0, 0, z) * S), n)
		f.add(f.ring(3.0, 0.6, 20), f.slot(0), Transform3D(lie, Vector3(0, 0, -26) * S), n, false)
		# Guarda conica, como en las justas.
		f.add(f.tube(9.0, 3.0, 11, 22), blade, Transform3D(lie, Vector3(0, 0, -53) * S), n)
		f.add(f.ring(9.0, 0.7, 26), gold, Transform3D(lie, Vector3(0, 0, -58.5) * S), n)
		f.add(f.tube(0.4, 3.0, 8, 14), gold, Transform3D(lie, Vector3(0, 0, -69) * S), n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.55, ENDS) * _alive())
		_opening(t)
		var side := _side3()
		var burst := t - HIT - BREAKS
		var gone := smoothstep(1.24, 1.52, t)
		for k in 5:
			var i: int = ORDER_[k]           # la k-esima en salir
			var x := i - 2.0
			var up := land(t, 0.05 + 0.035 * absf(x), 0.32 + 0.035 * absf(x), 0.6)
			var from := spot() + (side * x * 27.0 + _way3() * (4.0 - 9.0 * absf(x)) + Vector3(0, lerpf(-20, 74 - 5 * absf(x), up) + 2.0 * sin(now * 5.0 + i), 0)) * S
			var mark: Vector2 = MARKS[i]
			var goal := _end + (Vector3(mark.x, 0, mark.y) if not held else side * x * 9.0 + Vector3(0, x * 4.0, 0)) * S
			var way := (goal - from).normalized()
			var fly := clampf((t - (HIT - 0.13 + 0.055 * k)) / 0.13, 0.0, 1.0)
			var pull := 13.0 * swell(t, HIT - 0.30 + 0.055 * k, HIT - 0.16 + 0.055 * k, HIT - 0.14 + 0.055 * k, HIT - 0.12 + 0.055 * k)
			var tip := goal - way * (24.0 if not held else 38.0) * S
			var here := (from - way * pull * S).lerp(tip, pow(fly, 1.4))
			var since := t - (HIT + 0.055 * k)
			var shake := 0.05 * sin(since * 90.0) * exp(-since * 14.0) if since > 0.0 else 0.0
			var show_ := (left if fly < 1.0 else _alive()) * (1.0 - gone)
			_pikes[k].transform = Transform3D((look(way) * Basis(Vector3.UP, shake)).scaled_local(Vector3.ONE * maxf(up * show_, 0.01) * 1.04), here - Vector3(0, 40, 0) * S * gone)
			_pikes[k].visible = up * show_ > 0.03
			stretch(_tails[k], here - way * 60 * S, (here - way * 60 * S).lerp(from - way * 40 * S, 1.0 - 0.6 * fly))
			Forge.dial(_tails[k], 1.1 * (swell(fly, 0.05, 0.4, 0.95, 1.01) if fly < 1.0 else 0.8 * exp(-since * 16.0)) * show_)
			var hoop := clampf(since / 0.26, 0.0, 1.0)
			_rings[k].transform = Transform3D(Basis.from_scale(Vector3.ONE * lerpf(0.4, 1.7, sqrt(hoop))), goal + Vector3(0, 2.6, 0) * S)
			Forge.dial(_rings[k], 1.5 * (1.0 - hoop) * _alive() if hoop > 0.0 and hoop < 1.0 else 0.0)
			_pricks[k].position = goal + Vector3(0, 3, 0) * S
			tune(_pricks[k], {"t": since})
		_leds.set_shader_parameter("power", 0.7 + 0.5 * smoothstep(0.3, 0.6, t) + 0.9 * swell(t, HIT + 0.20, HIT + BREAKS, HIT + BREAKS + 0.05, HIT + BREAKS + 0.3))
		tune(_spark, {"t": burst if struck else -1.0})
		tune(_bits, {"t": burst if struck else -1.0})
		tune(_dust, {"t": t - HIT})
		_ripple(_wave, burst / 0.36, 0.7, 2.4, 1.7)
		Forge.dial(_boom, 0.24 * swell(burst, -0.02, 0.02, 0.06, 0.28) * _alive() if struck else 0.0)
		if not _parts.is_empty(): _scatter(burst if struck else -1.0, 46.0, 40.0)
		_shine.light_energy = 0.13 * swell(t, HIT, HIT + BREAKS, HIT + BREAKS + 0.1, 1.5) * _alive()
		_white.light_energy = 1.0 * smoothstep(0.05, 0.3, t) * (1.0 - gone)
