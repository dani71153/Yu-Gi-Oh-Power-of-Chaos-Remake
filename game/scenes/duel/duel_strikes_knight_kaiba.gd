extends RefCounted
## Skull Knight en Kaiba (Pen K33, punto 15): sus armas y, con la carta potenciada, el caballero en persona.

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Body := preload("res://scenes/duel/duel_champions_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


class Bones extends Body.Figure:
	func _ivory() -> ShaderMaterial: return f.metal(Color(0.50, 0.48, 0.50), 0.46, 0.85, 0.24)
	func _old() -> ShaderMaterial: return f.metal(Color(0.46, 0.22, 0.09), 0.42, 0.7, 0.35)      # hueso pardo del sable
	func _horn() -> ShaderMaterial: return f.metal(Color(0.80, 0.10, 0.12), 0.26, 0.25, 0.50)
	func _claw() -> ShaderMaterial: return f.metal(Color(0.05, 0.045, 0.08), 0.20, 0.1, 0.85)
	func _hide() -> ShaderMaterial: return f.metal(Color(0.07, 0.24, 0.13), 0.55, 0.5, 0.35)
	func _hollow() -> ShaderMaterial: return f.metal(Color(0.010, 0.006, 0.016), 0.9, 0.0, 0.1)
	func _blade_() -> ShaderMaterial: return f.metal(Color(0.62, 0.72, 0.86), 0.16, 0.20, 0.90)


	## Cimitarra: la mano en el origen, la hoja hacia +Z y el filo hacia -X; el lomo, de hueso con la punta en gancho.
	func _build_saber(n: Node3D) -> void:
		_blade_mesh(n)
		_taper(n, [Vector3(3.5, 0, 4), Vector3(5.0, 0, 34), Vector3(0.5, 0, 66), Vector3(5.0, 0, 98)], 3.1, 1.9, _old(), 26, 1.0, 1.0, Vector3(0, 1, 0))
		_taper(n, [Vector3(5.0, 0, 97), Vector3(7.5, 0, 105), Vector3(2, 0, 112), Vector3(-10, 0, 108)], 2.1, 0.1, _old(), 14, 0.8, 1.0, Vector3(0, 1, 0))
		for z: float in [26.0, 50.0, 74.0]: f.add(f.ring(3.3, 0.9, 20), _old(), Transform3D(Basis(Vector3.RIGHT, PI / 2), curve(Vector3(3.5, 0, 4), Vector3(5.0, 0, 34), Vector3(0.5, 0, 66), Vector3(5.0, 0, 98), (z - 4) / 94.0) * S), n)
		_taper(n, [Vector3(0, 0, 14), Vector3(0, 0, 4), Vector3(0.6, 0, -8), Vector3(0, 0, -17)], 2.6, 2.0, _old(), 14, 1.0, 1.0, Vector3(0, 1, 0))
		_taper(n, [Vector3(0, 0, 5), Vector3(-9, 0, 9), Vector3(-15, 0, 4), Vector3(-15, 0, -8)], 2.9, 0.9, _old(), 16, 1.0, 1.0, Vector3(0, 1, 0))   # guarda
		_taper(n, [Vector3(-14.6, 0, 2), Vector3(-20, 0, 5), Vector3(-22, 0, 12), Vector3(-20, 0, 19)], 1.7, 0.1, _ivory(), 12, 0.8, 1.0, Vector3(0, 1, 0))
		_taper(n, [Vector3(0, 0, -16), Vector3(0, 0, -23), Vector3(-4, 0, -27), Vector3(-11, 0, -26)], 2.3, 0.1, _old(), 12, 0.8, 1.0, Vector3(0, 1, 0))
		for k in 5: f.add(f.ring(2.7, 0.55, 18), _claw(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0.2, 0, -12 + k * 2.6) * S), n)


	## Hoja curva: el filo (vaciado, que coge la luz) a la izquierda y el recazo contra el lomo de hueso.
	func _blade_mesh(n: Node3D) -> void:
		var many := 30
		for part in 2:   # 0 cuerpo, 1 filo
			var tool := Forge._start()
			for face_: float in [1.0, -1.0]:
				for i in many + 1:
					var u := i / float(many)
					var z := lerpf(7, 97, u)
					var edge := lerpf(-4.0, 3.0, u) - 13.5 * sin(PI * pow(u, 0.85)) * (1.0 - 0.25 * u)
					var spine := curve(Vector3(3.5, 0, 4), Vector3(5.0, 0, 34), Vector3(0.5, 0, 66), Vector3(5.0, 0, 98), u).x
					var bevel := lerpf(edge, spine, 0.30)
					var a := Vector3(edge if part == 1 else bevel, 0.12 * face_ if part == 1 else 1.3 * face_, z)
					var b := Vector3(bevel if part == 1 else spine, 1.3 * face_, z)
					var up_ := (Vector3(-0.42, 1, 0) if part == 1 else Vector3(0.10, 1, 0)).normalized()
					for p: Array in [[a, 0.0], [b, 1.0]]:
						tool.set_uv(Vector2(p[1], u))
						tool.set_normal(Vector3(up_.x, up_.y * face_, 0))
						tool.add_vertex(p[0] * S)
			for side in 2:
				var base := side * (many + 1) * 2
				for i in many:
					var q := base + i * 2
					var order: Array = [q, q + 1, q + 3, q, q + 3, q + 2]
					if side == 1: order.reverse()
					for j: int in order: tool.add_index(j)
			f.add(tool.commit(), _blade_() if part == 0 else f.metal(Color(0.90, 0.94, 1.0), 0.10, 0.05, 0.75), Transform3D.IDENTITY, n)
		var line := []
		for i in 25:
			var u := i / 24.0
			line.append(Vector3(lerpf(-4.0, 3.0, u) - 13.5 * sin(PI * pow(u, 0.85)) * (1.0 - 0.25 * u) - 0.3, 0, lerpf(7, 97, u)))
		_wire(n, line, 0.42, f.slot(0))   # filo encendido


	## Cuenca de ojo furiosa: hueco oscuro y dentro una esquirla de luz. `at_`, su centro; mira a +Y.
	func _socket(n: Node3D, s: float, at_: Vector3, size: float, tilt: Basis, seat := Basis.IDENTITY) -> void:
		var hole := half([[-4.4, 1.8], [-3.0, -2.2], [1.6, -4.4], [5.6, -5.0], [5.2, -0.4], [2.6, 3.4], [-1.6, 4.0]], s)
		var gem := half([[-2.2, 0.9], [-1.4, -1.4], [1.6, -2.9], [4.3, -3.5], [3.8, -0.4], [1.8, 1.9], [-0.8, 2.3]], s)
		var turn := Transform3D(seat * tilt * Basis.from_scale(Vector3(size, 1, size)), at_ * S)
		f.add(f.prism(hole, -2.0, 0.5, 0.3, true), _hollow(), turn, n)
		f.add(f.prism(gem, 0.4, 0.9, 0.2, true), f.slot(1), turn, n, false)


	## Media luna de luz: ancha en el centro y en punta a los lados; el frente, a +Z.
	func _crescent(radius: float, thick: float, half_: float) -> Mesh:
		return f._kept(["crescent", radius, thick, half_], func() -> Mesh:
			var tool := Forge._start()
			for i in 41:
				var g := lerpf(-half_, half_, i / 40.0)
				var out := Vector3(sin(g), 0, cos(g))
				var deep := thick * pow(cos(g / half_ * PI / 2), 0.8)
				for k in 2:
					tool.set_uv(Vector2(i / 40.0, k))
					tool.set_normal(Vector3.UP)
					tool.add_vertex((out * (radius - deep * (1 - k)) - Vector3(0, 0, radius * 0.72)) * S)
			for i in 40:
				for j: int in [0, 1, 3, 0, 3, 2, 0, 3, 1, 0, 2, 3]: tool.add_index(i * 2 + j)
			return tool.commit())


	## Calavera: la cara hacia +Y, la frente hacia -Z y los colmillos hacia +Z. slot 1, ojos.
	func _build_skull(n: Node3D) -> void:
		f.add(loft([[-15, 0.5, 0.5, 0.5, 0], [-13.6, 6.5, 4.4, 5, 0], [-9, 11.6, 7.8, 8, 0], [-3, 13.0, 8.8, 8, 0], [2, 11.6, 7.6, 8, 0], [5, 11.0, 6.6, 7, 0], [8, 8.2, 6.6, 6, 0], [12, 6.6, 6.0, 5, 0.2], [15.5, 5.8, 4.8, 4, 0], [17, 4.6, 3.0, 3, 0]], 34, 0.88), _ivory(), Transform3D.IDENTITY, n)
		for s: float in [-1.0, 1.0]:
			var tilt := Basis(Vector3.BACK, -s * 0.34) * Basis(Vector3.UP, -s * 0.42)
			_socket(n, s, Vector3(s * 5.6, 7.2, 1.0), 0.92, Basis(Vector3.BACK, -s * 0.30))
			_taper(n, [Vector3(s * 1.7, 8.0, 0.6), Vector3(s * 4, 9.6, -3.0), Vector3(s * 8, 8.2, -5.4), Vector3(s * 12.4, 4.4, -5.4)], 1.5, 0.9, _ivory(), 12, 1.0, 1.0, Vector3(0, 1, 0))   # ceja
			_taper(n, [Vector3(s * 11, 1.8, 3), Vector3(s * 10.6, 4.4, 6), Vector3(s * 8.4, 5.4, 8), Vector3(s * 5.8, 5.6, 10)], 2.2, 1.0, _ivory(), 10, 1.0, 1.0, Vector3(0, 1, 0))   # pomulo
			f.add(f.prism(half([[0.3, 5.4], [1.8, 8.6], [0.3, 7.8]], s), 5.6, 6.9, 0.12, true), _hollow(), Transform3D.IDENTITY, n)
			for k in 2: _taper(n, [Vector3(s * (1.5 + k * 2.7), 3.6, 14.6), Vector3(s * (1.7 + k * 3.2), 4.6, 18), Vector3(s * (1.6 + k * 3.0), 3.4, 22), Vector3(s * (1.2 + k * 2.2), 0.6, 26 - k * 2)], 1.35, 0.1, _ivory(), 10, 0.8, 1.0, Vector3(0, 1, 0))


	## Dedo de hueso con garra: nace en el origen, sale hacia +Z y cae hacia -Y.
	func _build_finger(n: Node3D) -> void:
		f.add(ball(4.0, 18), _ivory(), Transform3D.IDENTITY, n)
		_taper(n, [Vector3(0, 0, 0), Vector3(0, 5, 7), Vector3(0, 7, 13), Vector3(0, 4.5, 19)], 3.5, 2.7, _ivory(), 12)
		f.add(ball(3.3, 18), _ivory(), Transform3D(Basis.IDENTITY, Vector3(0, 4.5, 19) * S), n)
		_taper(n, [Vector3(0, 4.5, 19), Vector3(0, 1.5, 27), Vector3(0, -7, 31), Vector3(0, -19, 27)], 2.9, 0.1, _claw(), 16, 0.85)


## El guantelete-calavera sale disparado y clava la carta a la mesa con sus garras; el sable la parte.
class Reaver extends Bones:
	const HIT := 0.80
	const ENDS := 1.95
	const BREAKS := 0.20               # la clava; el sable la corta despues
	const CUTS := 1.00
	var _saber: Node3D
	var _skull: Node3D
	var _fingers5 := []
	var _leds: ShaderMaterial
	var _eyes: ShaderMaterial
	var _trail: MeshInstance3D
	var _gash: MeshInstance3D
	var _chain := []
	var _crack: MeshInstance3D
	var _rocks: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _spark2: MultiMeshInstance3D
	var _wave: MeshInstance3D
	var _halo: MeshInstance3D
	var _mist: MultiMeshInstance3D
	var _reach_: float


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.10, 0.16)))
		_leds = f.lamp_paint(tone.lerp(Color.WHITE, 0.15), 1.2)
		_eyes = f.lamp_paint(Color(1.0, 0.16, 0.42), 1.0)
		_saber = f.model(["k33 saber"], _build_saber, Transform3D.IDENTITY, null, [_leds, _eyes])
		_skull = f.model(["k33 claw skull"], _build_skull, Transform3D.IDENTITY, null, [_leds, _eyes])
		for i in 5: _fingers5.append(f.model(["k33 claw"], _build_finger, Transform3D.IDENTITY, _skull, [_leds, _eyes]))
		for i in 12: _chain.append(f.model(["k33 spine"], _build_spine, Transform3D.IDENTITY, null, [_leds, _eyes]))
		_reach_ = _far * 0.78
		_trail = _fan(func(u: float) -> Array:
			var g := (1.0 - u) * 1.9
			return [Vector3.ZERO, Vector3(sin(g), 0, cos(g))], 40, 116, tone)
		_gash = f.add(f.prism(PackedVector2Array([Vector2(-70, 0), Vector2(0, -1.7), Vector2(70, 0), Vector2(0, 1.7)]), 0, 0.8, 0.1, true), f.ray_paint(tone.lerp(Color.WHITE, 0.45)), Transform3D(_ahead() * Basis(Vector3.UP, 0.12), Forge.place(goal.x, goal.y, 6)), null, false)
		_crack = _floor(Vector2(170, 170), Base.CRACKS, {"tone": tone})
		_rocks = _chunks(f.box(6.0, 5.0, 5.0, 1.2), 46, {"size": 0.7, "spin": 8.0, "deep": Color(0.08, 0.05, 0.06), "bright": Color(0.46, 0.42, 0.46)})
		_spark = sparks(110, _end + Vector3(0, 6, 0) * S, {"until": 0.06, "life": 0.45, "reach": 100.0, "spread": 1.2, "tone": tone, "power": 0.9})
		_spark2 = sparks(150, _end + Vector3(0, 8, 0) * S, {"until": 0.08, "life": 0.55, "reach": 150.0, "spread": 0.5, "way": Vector3(-_way.y, 0.4, _way.x), "tone": tone, "power": 1.1})
		_wave = f.add(f.ring(30, 1.5), f.ray_paint(tone.lerp(Color.WHITE, 0.3)), Transform3D.IDENTITY, null, false)
		_halo = f.halo(_end + Vector3(0, 14, 0) * S, 170, tone, 0.0)
		_mist = smoke(40, spot(0, 0, 4), {"tone": Color(0.30, 0.05, 0.08), "ring": 26.0, "until": 0.3, "life": 0.9, "climb": 26.0, "drift": 26.0, "size": 36.0, "power": 0.35})


	func _build_spine(n: Node3D) -> void:
		f.add(f.tube(2.6, 2.2, 5.0, 14), _ivory(), Transform3D.IDENTITY, n)
		f.add(f.ring(2.7, 0.9, 18), _ivory(), Transform3D(Basis.IDENTITY, Vector3(0, 2.2, 0) * S), n)
		_taper(n, [Vector3(0, 0, 1.6), Vector3(0, 0.5, 4), Vector3(0, -0.5, 6), Vector3(0, -2.5, 7.6)], 1.3, 0.1, _ivory(), 8, 0.9, 1.0, Vector3(1, 0, 0))


	func take(art: Texture2D, roll: float) -> void:
		var a := atan2(_way.x, _way.y) + 0.12
		_slice(art, roll, [[a - PI / 2 + PI, 3.0], [a - PI / 2 + PI + 0.5, -13.0]])


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.5, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.03, 0.24, 0.3) * left
		var gone := smoothstep(1.30, 1.56, t)
		# Guantelete: sale de la carta, se alza con las garras abiertas, salta y se clava.
		var leap := smoothstep(0.50, HIT, t)
		leap = leap * leap
		var back := smoothstep(1.06, 1.40, t)
		var u := lerpf(lerpf(0.06, 1.0, leap), 0.10, back)
		var hop := 26.0 * sin(leap * PI) * (1.0 - back) + 20.0 * sin(back * PI)
		var spot_ := _path(u, 0, lerpf(-16.0, 0.0, leap) - 16.0 * back) + Vector3(0, lerpf(lerpf(34.0, 14.0, leap), 34.0, back) + hop, 0) * S
		if held: spot_.y += _end.y * leap
		var size := 0.98 * maxf(up * (1.0 - gone), 0.01)
		var jolt := swell(t, HIT, HIT + 0.02, HIT + 0.04, HIT + 0.16)
		# La cara mira siempre arriba, con la frente hacia el fondo de la mesa.
		var pitch := 0.22 * (1.0 - leap) + 0.10 * sin(now * 3.0) * (1.0 - leap)
		_skull.transform = Transform3D((Basis(Vector3.RIGHT, pitch + 0.10) * Basis(Vector3.UP, 0.16 * _way.x * 2.0 * (1.0 - leap) + 0.03 * sin(now * 50.0) * jolt)).scaled_local(Vector3(1, 1.0 - 0.18 * jolt, 1) * size), spot_)
		_skull.visible = size > 0.03
		var open := lerpf(0.10, 0.92, swell(t, 0.30, 0.50, HIT - 0.07, HIT)) + 0.55 * smoothstep(1.02, 1.12, t) * (1.0 - smoothstep(1.2, 1.4, t))
		var seats := [[-2.15, 11.5], [2.15, 11.5], [-1.12, 12.5], [1.12, 12.5], [0.0, 15.5]]   # angulo desde +Z y a que distancia
		for i in 5:
			var g: float = seats[i][0]
			var out := Vector3(sin(g), 0, cos(g))
			var wag := 0.10 * sin(now * 7.0 + i * 1.3) * (1.0 - leap)
			_fingers5[i].transform = Transform3D(Basis(Vector3.UP, g) * Basis(Vector3.RIGHT, -open - wag + 0.12), (out * seats[i][1] + Vector3(0, -1.5, 0)) * S)
			_fingers5[i].scale = Vector3.ONE * (0.86 if i == 4 else 1.0)
		_eyes.set_shader_parameter("power", 0.6 + 0.6 * smoothstep(0.36, 0.52, t) - 0.6 * smoothstep(1.1, 1.4, t))
		# Espinazo que lo une a su carta.
		var root := spot(0, 0, 3)
		var there := spot_ + Vector3(0, 2, 0) * S
		for i in _chain.size():
			var k := (i + 0.7) / (_chain.size() + 0.4)
			var sag := Vector3(0, 16.0 * sin(k * PI), 0) * S
			var a := root.lerp(there, k) + sag
			var b := root.lerp(there, k + 0.03) + Vector3(0, 16.0 * sin((k + 0.03) * PI), 0) * S
			var seg := Forge.span(a, b)
			_chain[i].transform = Transform3D(Basis(Forge.span(a, b).basis.y.cross(Vector3.UP).normalized(), seg.basis.y, Forge.span(a, b).basis.y.cross(Vector3.UP).normalized().cross(seg.basis.y)).orthonormalized().scaled_local(Vector3.ONE * size), a)
			_chain[i].visible = size > 0.03 and root.distance_to(there) / S > 26.0
		# Sable: aparece al otro lado, se arma hacia atras y barre.
		var born := land(t, 0.10, 0.34, 0.2) * left
		var gone2 := smoothstep(1.28, 1.52, t)
		var arm_ := smoothstep(0.62, 0.90, t)
		var cut := smoothstep(0.92, 1.07, t)
		var angle := lerpf(lerpf(0.55, 1.95, arm_), -0.95, cut)
		var seat := _path(lerpf(0.02, maxf(0.22, 1.0 - 101.0 / maxf(_far, 1.0)), arm_), 0, lerpf(18.0, 6.0, arm_)) + Vector3(0, lerpf(30, 34, born) - 14.0 * swell(t, 0.94, 1.0, 1.04, 1.2), 0) * S
		var size2 := 1.02 * maxf(born * (1.0 - gone2), 0.01)
		_saber.transform = Transform3D((_ahead() * Basis(Vector3.UP, angle) * Basis(Vector3.BACK, PI + lerpf(0.0, 0.25, arm_ - cut)) * Basis(Vector3.RIGHT, 0.10 * (1.0 - cut))).scaled_local(Vector3.ONE * size2), seat)
		_saber.visible = size2 > 0.03
		_trail.transform = Transform3D(_ahead() * Basis(Vector3.UP, angle), seat)
		tune(_trail, {"power": 1.15 * swell(t, 0.93, 0.97, 1.06, 1.22) * _alive()})
		_leds.set_shader_parameter("power", 0.4 + 1.6 * smoothstep(0.6, 0.95, t) - 1.2 * smoothstep(1.1, 1.4, t))
		var s := t - CUTS
		Forge.dial(_gash, 1.5 * swell(s, 0.0, 0.03, 0.08, 0.34) * _alive() if struck else 0.0)
		tune(_crack, {"age": t - HIT, "t": t - HIT, "power": swell(t, HIT, HIT + 0.04, 1.2, 1.5) * _alive() if _end.y <= 0.0 else 0.0})
		tune(_rocks, {"t": t - HIT})
		tune(_spark, {"t": t - HIT})
		tune(_spark2, {"t": s})
		tune(_mist, {"t": t - 0.05})
		_ripple(_wave, (t - HIT) / 0.32, 0.8, 2.2, 1.3)
		Forge.dial(_halo, 0.22 * swell(s, 0.0, 0.03, 0.08, 0.32) * _alive())
		if not _parts.is_empty(): _scatter(s if struck else -1.0, 34.0, 26.0)
		_shine.light_energy = 0.12 * swell(t, HIT, HIT + 0.04, 1.1, 1.4) * _alive()
		_white.light_energy = 1.15 * up * (1.0 - gone)


## Skull Knight se levanta de cuerpo entero; los ojos de su peto se encienden y de dos sablazos manda dos
## medias lunas rojas que cruzan la mesa y parten la carta en cruz.
class Knight extends Bones:
	const HIT := 0.84
	const ENDS := 2.0
	const BREAKS := 0.13
	const SIZE := 0.88
	const SWINGS := [[0.68, 0.84], [0.82, 0.97]]   # cada media luna: sale, llega
	var _body: Node3D
	var _robe: MeshInstance3D
	var _cape: MeshInstance3D
	var _saber: Node3D
	var _glove: Node3D
	var _digits := []
	var _leds: ShaderMaterial
	var _eyes: ShaderMaterial
	var _arcs := []
	var _wakes := []
	var _cuts := []
	var _trail: MeshInstance3D
	var _seal: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _spark2: MultiMeshInstance3D
	var _wave: MeshInstance3D
	var _halo: MeshInstance3D
	var _smoke: MultiMeshInstance3D
	var _rise: MultiMeshInstance3D
	var _m := 1.0


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.10, 0.16)))
		_m = -1.0 if _way.x <= 0.0 else 1.0
		_leds = f.lamp_paint(tone.lerp(Color.WHITE, 0.15), 1.2)
		_eyes = f.lamp_paint(Color(0.56, 0.30, 1.0), 0.8)
		_body = f.model(["k33 knight"], _build_body, Transform3D.IDENTITY, null, [_leds, _eyes])
		for k: String in ["arm", "arm2"]: _limbs[k] = f.model(["k33 knight arm"], _build_arm, Transform3D.IDENTITY, _body, [_leds, _eyes])
		for k: String in ["cuff", "cuff2"]: _limbs[k] = f.model(["k33 knight cuff"], _build_cuff, Transform3D.IDENTITY, _body, [_leds, _eyes])
		_saber = f.model(["k33 saber"], _build_saber, Transform3D.IDENTITY, _body, [_leds, _eyes])
		_limbs["fist"] = f.model(["k33 knight fist"], _build_fist, Transform3D.IDENTITY, _body, [_leds, _eyes])
		_glove = f.model(["k33 claw skull"], _build_skull, Transform3D.IDENTITY, _body, [_leds, _eyes])
		for i in 5: _digits.append(f.model(["k33 claw"], _build_finger, Transform3D.IDENTITY, _glove, [_leds, _eyes]))
		var night := {"deep": Color(0.008, 0.010, 0.022), "bright": Color(0.07, 0.10, 0.27), "edge": Color(0.02, 0.02, 0.05), "teeth": 0.07, "notch": 0.0}
		_robe = _cloth(_body, night.merged({"top": 48.0, "fall": 50.0, "w0": 9.0, "w1": 19.0, "bulge": 6.5, "folds": 13.0}))
		_cape = _cloth(_body, night.merged({"top": 76.0, "fall": 78.0, "w0": 11.0, "w1": 32.0, "bulge": -7.0, "folds": 12.0}))
		for i in 2:
			_arcs.append(f.add(_crescent(40, 13, 1.30), f.ray_paint(tone.lerp(Color.WHITE, 0.30)), Transform3D.IDENTITY, null, false))
			_wakes.append(f.add(_crescent(39, 32, 1.24), f.ray_paint(tone), Transform3D.IDENTITY, null, false))
			_cuts.append(f.add(f.prism(PackedVector2Array([Vector2(-62, 0), Vector2(0, -1.8), Vector2(62, 0), Vector2(0, 1.8)]), 0, 0.8, 0.1, true), f.ray_paint(tone.lerp(Color.WHITE, 0.5)), Transform3D(_ahead() * Basis(Vector3.UP, [0.62, -0.62][i]), Forge.place(goal.x, goal.y, 6 + i)), null, false))
		_trail = _fan(func(u: float) -> Array:
			var g := (1.0 - u) * 1.7
			return [Vector3.ZERO, Vector3(sin(g), 0, cos(g))], 34, 96, tone)
		_trail.reparent(_body, false)
		boost = dress.get("boost", 1.0)
		aim = dress.get("aim", 1.0)
		_seal = _circle()
		_spark = sparks(110, _end + Vector3(0, 8, 0) * S, {"until": 0.06, "life": 0.5, "reach": 120.0, "spread": 0.9, "way": _way3() + Vector3(0, 0.5, 0), "tone": tone, "power": 0.9})
		_spark2 = sparks(150, _end + Vector3(0, 8, 0) * S, {"until": 0.08, "life": 0.6, "reach": 150.0, "spread": 1.2, "tone": tone, "power": 1.0})
		_wave = f.add(f.ring(30, 1.5), f.ray_paint(tone.lerp(Color.WHITE, 0.3)), Transform3D.IDENTITY, null, false)
		_halo = f.halo(_end + Vector3(0, 14, 0) * S, 190, tone, 0.0)
		_smoke = smoke(50, _end + Vector3(0, 4, 0) * S, {"tone": Color(0.30, 0.05, 0.08), "ring": 34.0, "until": 0.20, "life": 0.9, "climb": 34.0, "drift": 50.0, "size": 40.0, "power": 0.35})
		_rise = cubes(RISE, 80, shades(tone), {"shape": Vector3(26 + 34 * dress.get("boost", 1.0), 30, 90), "on": 0.0}, spot(0, 0, 6))


	func take(art: Texture2D, roll: float) -> void:
		var a := atan2(_way.x, _way.y)
		_slice(art, roll, [[-a + 0.62 + PI / 2, 0.0], [-a - 0.62 + PI / 2, 0.0]])


	## De pie: Y hacia la cabeza, +Z el frente.
	func _build_body(n: Node3D) -> void:
		var chest := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))   # calavera: la cara a +Z y los colmillos abajo
		f.add(loft([[44, 8, 6, 5, 0], [54, 8.4, 5, 5, 0], [64, 11, 6, 5, 0], [72, 12.4, 6, 5, 0], [77, 9, 5, 4, 0], [81, 4.4, 4, 3.6, 0], [85, 3.8, 3.6, 3.4, 0]], 26), _hide(), Transform3D(TALL, Vector3.ZERO), n)
		# Peto: la gran calavera, mas ancha arriba, con sus cuencas moradas.
		f.add(loft([[-14, 9, 2.4, 3, 0], [-12, 14.4, 4.2, 4, 0], [-6, 16.4, 5.8, 4, 0], [0, 15.6, 6.6, 4, 0], [4, 13.6, 6.4, 4, 0], [7.5, 9.4, 6.2, 4, 0], [10.5, 7.0, 6.0, 4, 0], [14, 7.6, 5.8, 4, 0], [17.5, 9.8, 4.8, 3, 0], [22.6, 8.8, 3.2, 2, 0]], 36, 0.72), _ivory(), Transform3D(chest, Vector3(0, 66, 3.0) * S), n)
		for s: float in [-1.0, 1.0]:
			_socket(n, s, Vector3(s * 7.4, 67.4, 8.9), 1.28, Basis(Vector3.BACK, -s * 0.16), chest)
			f.add(ball(1.0, 18), _hollow(), Transform3D(chest * Basis.from_scale(Vector3(2.4, 1.2, 1.7)), Vector3(s * 5.4, 55.0, 7.8) * S), n)
			for k in 2: _taper(n, [Vector3(s * (1.9 + k * 3.7), 46.6, 6.8), Vector3(s * (2.2 + k * 4.4), 42, 8.6), Vector3(s * (2.0 + k * 4.2), 36, 8.2), Vector3(s * (1.2 + k * 2.8), 29 + k * 2, 6.6)], 1.9, 0.1, _ivory(), 14, 0.75)
			f.add(f.prism(half([[0.3, 0], [2.0, 3.4], [0.3, 2.4]], s), 0, 1.0, 0.12, true), _hollow(), Transform3D(chest, Vector3(0, 57.6, 9.0) * S), n)
			# Hombros: cuernos blancos que caen hacia fuera.
			f.add(ball(1.0, 22), _claw(), Transform3D(Basis.from_scale(Vector3(5.6, 5.0, 5.4)), Vector3(s * 14.4, 75, 0) * S), n)
			_taper(n, [Vector3(s * 14, 77, 0), Vector3(s * 24, 87, 0), Vector3(s * 39, 85, 0), Vector3(s * 42, 66, 2)], 4.8, 0.2, _ivory(), 24, 0.95, 0.85)
			# Yelmo y sus dos cuernos rojos.
			f.add(f.tube(4.3, 3.4, 5.4, 20), _ivory(), Transform3D(Basis(Vector3.BACK, -s * 1.42), Vector3(s * 7.0, 96.4, 0) * S), n)
			f.add(f.ring(3.9, 1.0, 22), _ivory(), Transform3D(Basis(Vector3.BACK, -s * 1.42), Vector3(s * 9.6, 96.8, 0) * S), n)
			_taper(n, [Vector3(s * 8.6, 96.6, 0), Vector3(s * 23, 97, 0), Vector3(s * 36, 107, -2), Vector3(s * 45, 128, -6)], 3.4, 0.15, _horn(), 28, 0.95)
			f.add(ball(1.0, 14), f.slot(0), Transform3D(Basis(Vector3.BACK, s * 0.36) * Basis.from_scale(Vector3(1.45, 0.62, 0.6)), Vector3(s * 2.3, 90.0, 5.9) * S), n, false)
			_plate(n, _both([[0.8, 5], [5.8, 7], [6.2, -1], [4.6, -6.5], [3.6, -1.4], [0.8, 0.2]], s), 1.6, _ivory(), Vector3(0, 91.6, 4.3), Basis(Vector3.UP, s * 0.30), 0.7)
		f.add(loft([[82, 1.4, 2, 2.6, -1.4], [84, 3.4, 4, 4.4, -0.4], [88, 5.0, 5, 5.4, 0], [92, 5.6, 5.4, 5.6, 0]], 26), _hide(), Transform3D(TALL, Vector3.ZERO), n)
		f.add(loft([[91, 6.4, 6.2, 6.4, 0], [95, 7.6, 7.2, 7.4, 0], [99, 7.0, 6.8, 6.8, 0], [102.4, 4.2, 4.4, 4.2, 0], [103.6, 0.6, 0.6, 0.6, 0]], 28), _ivory(), Transform3D(TALL, Vector3.ZERO), n)
		_taper(n, [Vector3(0, 103.4, 0), Vector3(0, 103, 4.4), Vector3(0, 99.4, 7.4), Vector3(0, 93.4, 7.4)], 1.3, 0.9, _ivory(), 12, 1.0, 1.0, Vector3(1, 0, 0))
		f.add(ball(1.0, 18), _glass(), Transform3D(Basis.from_scale(Vector3(1.6, 2.4, 1.1)), Vector3(0, 96.0, 8.4) * S), n)
		f.add(ball(2.6, 22), _horn(), Transform3D(Basis.IDENTITY, Vector3(0, 80.4, 6.4) * S), n)   # gema del cuello


	func _build_arm(n: Node3D) -> void:
		for k in 6: f.add(ball(1.0, 16), _hide(), Transform3D(Basis.from_scale(Vector3(3.7 - k * 0.1, 2.5, 3.7 - k * 0.1)), Vector3(0, -8 + k * 3.2, 0) * S), n)


	func _build_cuff(n: Node3D) -> void:
		for k in 6: f.add(ball(1.0, 16), _hide(), Transform3D(Basis.from_scale(Vector3(3.3 - k * 0.1, 2.5, 3.3 - k * 0.1)), Vector3(0, -8 + k * 3.2, 0) * S), n)
		_taper(n, [Vector3(0, -9, -2), Vector3(0, -11, -6), Vector3(0, -15, -8), Vector3(0, -20, -8)], 2.0, 0.1, _old(), 10)


	func _build_fist(n: Node3D) -> void:
		f.add(ball(1.0, 18), _hide(), Transform3D(Basis.from_scale(Vector3(3.8, 3.8, 4.4)), Vector3.ZERO), n)
		for k in 4: f.add(f.tube(1.25, 1.25, 6.0, 12), _hide(), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(0, 2.6, -3.3 + k * 2.2) * S), n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.6, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.04, 0.30, 0.25) * left
		var gone := smoothstep(1.42, 1.74, t)
		var out := up * (1.0 - gone)
		var lean := 0.68
		var head := Vector3(0, sin(lean), -cos(lean))
		var face := Vector3(0, cos(lean), sin(lean))
		var load := smoothstep(0.40, 0.62, t)
		var one := smoothstep(SWINGS[0][0] - 0.05, SWINGS[0][0] + 0.05, t)
		var two := smoothstep(SWINGS[1][0] - 0.05, SWINGS[1][0] + 0.05, t)
		var rest := smoothstep(1.10, 1.40, t)
		var turn := (-0.26 * load + 0.52 * one - 0.50 * two) * (1.0 - rest)
		var sway := Basis(Vector3.UP, _m * turn) * Basis(Vector3.BACK, -_m * 0.10 * turn + 0.012 * sin(now * 2.3))
		var stand := Basis(Vector3.RIGHT, head, face) * sway
		var foot := spot(0, 36, 4) + head * (-124.0 * (1.0 - out) + 1.0 * sin(now * 2.7)) * SIZE * S
		stand = stand * Basis(Vector3.UP, atan2(_way.x, _way.y) * aim * smoothstep(0.30, 0.54, t) * (1.0 - smoothstep(1.24, 1.46, t)))
		_body.transform = Transform3D(stand.scaled_local(Vector3.ONE * SIZE), foot)
		_body.visible = out > 0.02
		tune(_robe, {"t": now, "gust": 0.10 + 0.25 * swell(t, 0.6, 0.7, 1.0, 1.3)})
		tune(_cape, {"t": now + 2.0, "gust": 0.15 + 0.55 * swell(t, 0.6, 0.7, 1.0, 1.3)})
		_eyes.set_shader_parameter("power", 0.25 + 0.85 * smoothstep(0.34, 0.56, t) - 0.7 * smoothstep(1.15, 1.45, t))
		_leds.set_shader_parameter("power", 0.7 + 1.3 * load - 1.2 * rest)
		# Brazo del sable, del lado del rival: arriba, tajo cruzado y reves.
		var idle := Vector3(_m * 29, 52, 13)
		var high := Vector3(_m * 32, 92, 14)
		var low := Vector3(_m * 4, 66, 24)
		var wrist := idle.lerp(high, load).lerp(low, one).lerp(Vector3(_m * 34, 84, 16), two).lerp(idle, rest)
		wrist = _limb(["arm", "cuff"], Vector3(_m * 14.5, 73, 2), wrist, Vector3(_m * 0.8, -1, -0.2))
		var way := lerpf(lerpf(lerpf(lerpf(0.10, -0.45, load), 1.75, one), -0.60, two), 0.10, rest)   # angulo de la hoja, 0 = hacia arriba, + = hacia el rival
		var blade := Vector3(_m * sin(way), cos(way), 0.22).normalized()
		var grip := look(blade, Vector3(0, 0, 1))
		_saber.transform = Transform3D((grip * Basis(Vector3.BACK, PI if _m > 0.0 else 0.0)).scaled_local(Vector3.ONE * 0.66), wrist * S)
		_limbs["fist"].transform = Transform3D(grip, wrist * S)
		var spin := lerpf(-1.0, 1.0, one) if two <= 0.0 else -1.0
		_trail.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, 0.0), wrist * S)
		_trail.transform = Transform3D(Basis(Vector3(_m * cos(way), -sin(way), 0) * (-1.0 if spin > 0.0 else 1.0), Vector3(0, 0, 1), blade - Vector3(0, 0, blade.z)).orthonormalized(), wrist * S)
		tune(_trail, {"power": 1.0 * maxf(swell(t, 0.66, 0.69, 0.72, 0.80), swell(t, 0.80, 0.83, 0.86, 0.96)) * left})
		# El guantelete-calavera, en alto y con las garras abiertas.
		var paw := Vector3(-_m * 27, 60 + 8 * load - 4 * one, 15)
		paw = _limb(["arm2", "cuff2"], Vector3(-_m * 14.5, 73, 2), paw, Vector3(-_m * 0.9, -1, -0.3))
		var show_ := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))
		_glove.transform = Transform3D((Basis(Vector3.BACK, -_m * 0.30) * show_).scaled_local(Vector3.ONE * 0.54), (paw + Vector3(-_m * 3, -3, 3)) * S)
		var seats := [[-2.35, 11.0], [2.35, 11.0], [-1.0, 12.5], [1.0, 12.5], [0.0, 15.5]]
		for i in 5:
			var g: float = seats[i][0]
			_digits[i].transform = Transform3D(Basis(Vector3.UP, g) * Basis(Vector3.RIGHT, -0.55 - 0.25 * load - 0.08 * sin(now * 6.0 + i)), (Vector3(sin(g), 0, cos(g)) * seats[i][1] + Vector3(0, -1.5, 0)) * S)
			_digits[i].scale = Vector3.ONE * 0.9
		# Medias lunas.
		for i in 2:
			var a: float = SWINGS[i][0]
			var b: float = SWINGS[i][1]
			var k := clampf((t - a) / (b - a), 0.0, 1.0)
			var on := swell(t, a, a + 0.03, b, b + 0.10) * (_alive() if i == 1 else left)
			var from := spot(_way.x * 30, _way.y * 30, 34)
			var place := from.lerp(_end + Vector3(0, 10, 0) * S, pow(k, 1.2)) + _way3() * 26.0 * clampf((t - b) / 0.10, 0.0, 1.0) * S
			var flat := _ahead() * Basis(Vector3.UP, [0.62, -0.62][i])
			var big := lerpf(0.45, 1.0, k)
			_arcs[i].transform = Transform3D(flat.scaled_local(Vector3.ONE * big), place)
			_wakes[i].transform = Transform3D(flat.scaled_local(Vector3.ONE * big), place)
			Forge.dial(_arcs[i], 1.5 * on)
			Forge.dial(_wakes[i], 0.45 * on)
			Forge.dial(_cuts[i], 1.4 * swell(t - b, 0.0, 0.03, 0.10 if i == 1 else 0.14, 0.36) * _alive() if struck else 0.0)
		tune(_seal, {"t": -now, "open": lerpf(0.25, 1.0, land(t, 0.06, 0.30, 0.2)), "power": 0.75 * swell(t, 0.06, 0.2, 1.30, 1.66) * left})
		tune(_grand, {"t": now, "open": lerpf(0.4, 1.0, land(t, 0.16, 0.44, 0.35)), "power": 0.95 * swell(t, 0.16, 0.30, 1.30, 1.66) * left})
		tune(_rise, {"t": now, "on": 1.0 * maxf(swell(t, 0.06, 0.12, 0.60, 1.10) * (0.4 + 0.6 * boost), swell(t, 1.44, 1.52, 1.64, 1.76)) * left})
		tune(_spark, {"t": t - HIT})
		tune(_spark2, {"t": t - 0.97})
		tune(_smoke, {"t": t - 0.99})
		_ripple(_wave, (t - 0.98) / 0.36, 0.7, 2.5, 1.4)
		Forge.dial(_halo, 0.26 * swell(t, 0.96, 0.99, 1.04, 1.30) * _alive())
		if not _parts.is_empty(): _scatter(t - HIT - BREAKS if struck else -1.0, 46.0, 34.0)
		_shine.light_energy = 0.4 * swell(t, HIT, HIT + 0.04, 1.05, 1.35) * _alive()
		_white.light_energy = 1.15 * out
