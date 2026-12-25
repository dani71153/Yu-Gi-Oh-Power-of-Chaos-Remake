extends RefCounted
## Maquinas de Kaiba que mandan sobre la mesa (Pen de Kaiba, K16): las bobinas que apagan una carta,
## los platos que cambian posiciones, la torre de las continuas y las letras de Destiny Board. El
## taller comun es duel_machine_kit_kaiba.gd; quien les da la hora, duel_spell_exclusive_kaiba.gd.

const Kit := preload("res://scenes/duel/duel_machine_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Digital := preload("res://scenes/duel/duel_digital.gd")
const S := Forge.S
const RED := Kit.RED
const HAZARD := Kit.HAZARD
const AMBER := Kit.AMBER


## Negacion (Solemn Judgment, Magic Jammer, Seven Tools, Horn of Heaven...): dos bobinas a los lados
## de la carta la frien con arcos, un pulso la apaga y cae gris.
class Coils extends Kit:
	const HOLD := 1.30                 # apagada; el motor la retira despues
	const FREE := 1.84
	const ENDS := 2.7
	const VOLT := Color(0.42, 0.52, 1.0)
	const COPPER := Color(1.0, 0.50, 0.24)
	const GAP := 48.0
	const TOP := 62.0
	var _source: Array
	var _coils := []
	var _leds: ShaderMaterial
	var _card: MeshInstance3D
	var _bits: MultiMeshInstance3D
	var _bolts := []
	var _long: Array = []
	var _pulses := []
	var _flash: MeshInstance3D
	var _balls := []
	var _spark: MultiMeshInstance3D
	var _lamps := []
	var _roll: float
	var _smoke: MultiMeshInstance3D
	var stays := false                 # la carta sigue en la mesa: se enciende otra vez
	var _went := -1.0                  # cuando salto el pulso: sus ondas no se paran a esperar


	func _init(forge: Forge, place: Vector2, texture: Texture2D, roll: float, tomb: Vector2, from: Vector2) -> void:
		super(forge, place, VOLT)
		_roll = roll
		_source = frame_light(from, Color(1.0, 0.25, 0.6))
		_leds = f.lamp_paint(VOLT.lerp(Color.WHITE, 0.2), 1.0)
		for s: float in [-1.0, 1.0]:
			hatch(spot(s * GAP), 14.8)
			_coils.append(f.model(["tesla"], _build, Transform3D(Basis(Vector3.UP, 0.0 if s < 0 else PI), spot(s * GAP)), null, [_leds]))
			_balls.append(f.halo(spot(s * GAP, 0, TOP), 74, VOLT.lerp(Color.WHITE, 0.3), 0.0))
			_lamps.append(f.lamp(spot(s * GAP * 0.7, 0, TOP - 4), VOLT, 0.0, 1.5))
		_card = sick(texture, place, roll)
		_bits = shred(texture, place, roll, tomb, {"melt": 0.4, "trip": 0.8, "arch": 30.0, "power": 0.35})
		for i in 10: _bolts.append(bolt(Vector3.ZERO, Vector3.ONE, 4.6, 2.6 if i < 4 else 1.7, VOLT.lerp(Color.WHITE, 0.25)))
		for i in 2: _long.append(bolt(spot(-GAP, 0, TOP + 3), spot(GAP, 0, TOP + 3), 9.0, 3.4, VOLT.lerp(Color.WHITE, 0.35)))
		for i in 2: _pulses.append(f.add(f.ring(1.0, 0.007 if i else 0.011, 96), f.ray_paint(VOLT.lerp(Color.WHITE, 0.35)), Transform3D.IDENTITY, null, false))
		_flash = f.halo(spot(0, 0, 20), 260, VOLT.lerp(Color.WHITE, 0.4), 0.0)
		_spark = sparks(110, spot(0, 0, 18), {"tone": VOLT.lerp(Color.WHITE, 0.3), "loops": true, "until": 1.1, "life": 0.4, "reach": 66.0, "spread": 1.0, "wide": 0.42})
		_smoke = smoke(16, spot(0, 0, 3), {"tone": Color(0.30, 0.34, 0.42), "until": 0.4, "life": 0.9, "climb": 40.0, "drift": 20.0, "size": 24.0, "power": 0.35})


	func _build(whole: Node3D) -> void:
		var n := f.hub(Vector3.ZERO, whole)
		n.scale = Vector3(1.22, 1.17, 1.22)
		var q := func(r: float) -> PackedVector2Array: return Forge.ngon(r, 8, PI / 8)
		f.add(f.prism(q.call(12.0), -4, 6, 1.4), f.metal(Forge.STEEL, 0.28, 0.4), Transform3D.IDENTITY, n)
		f.add(f.prism(q.call(9.6), 5, 9, 1.0), f.metal(Forge.SHELL, 0.24, 0.4, 0.85), Transform3D.IDENTITY, n)
		for i in 8:
			var a := i * PI / 4
			put(n, f.box(4.0, 1.6, 1.0, 0.2), f.slot(0), cos(a) * 11.2, 2.6, sin(a) * 11.2, Basis(Vector3.UP, -a + PI / 2), false)
		# Primario grueso, secundario fino y su nucleo.
		f.add(Forge.hose(helix(10.2, 10, 17, 3.0, 90), 1.25), f.metal(COPPER, 0.18, 0.25, 1.0), Transform3D.IDENTITY, n)
		f.add(f.tube(4.9, 4.9, 40, 24), f.metal(Color(0.55, 0.24, 0.12), 0.35, 0.4, 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 28, 0) * S), n)
		f.add(Forge.hose(helix(5.4, 10, 46, 17.0, 340), 0.82, 8), f.metal(COPPER, 0.16, 0.2, 1.0), Transform3D.IDENTITY, n)
		for i in 3:
			var a := i * TAU / 3
			f.rod(Vector3(cos(a) * 9.0, 8, sin(a) * 9.0) * S, Vector3(cos(a) * 7.4, 49, sin(a) * 7.4) * S, 0.75, f.metal(Forge.CHROME, 0.18, 0.2, 1.0), n)
		f.add(f.prism(q.call(8.4), 46, 48.5, 0.7, true), f.metal(Forge.SHELL, 0.24, 0.3, 0.85), Transform3D.IDENTITY, n)
		f.add(f.ring(8.6, 3.5, 44), f.metal(Forge.CHROME, 0.10, 0.12, 1.0), Transform3D(Basis.IDENTITY, Vector3(0, 52.5, 0) * S), n)
		f.add(f.tube(6.0, 6.0, 3.0, 28), f.metal(Forge.DARK, 0.3, 0.2), Transform3D(Basis.IDENTITY, Vector3(0, 52.5, 0) * S), n)
		f.add(ball(3.6, 20), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 55.6, 0) * S), n, false)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 2.0, 2.3))
		dial_frame(_source, swell(t, 0.0, 0.12, 1.3, 1.7))
		var on := swell(t, 0.34, 0.46, 1.02, 1.08)
		var pulse := t - 1.04
		if pulse > 0.0:
			if _went < 0.0: _went = now
			pulse = maxf(pulse, now - _went)
		for i in 2:
			var up := land(t, 0.02 + i * 0.05, 0.32 + i * 0.05, 0.7) * (1.0 - ramp(t, 1.7, 2.05))
			_coils[i].position.y = lerpf(-(TOP + 8), 0.0, up) * S
			_coils[i].visible = up > 0.01
			var flick := 0.75 + 0.25 * sin(now * 71.0 + i * 2.0)
			Forge.dial(_balls[i], 0.40 * on * flick)
			_lamps[i].light_energy = 0.30 * on * flick + 1.0 * swell(pulse, 0.0, 0.03, 0.08, 0.3)
		_leds.set_shader_parameter("power", 0.7 + 0.9 * on)
		var lift := smoothstep(0.40, 0.62, t) * (1.0 - pow(clampf((t - 1.10) / 0.16, 0.0, 1.0), 2.0))
		var shake := on * lift * 0.05
		var basis := Basis(Vector3.RIGHT, 0.30 * lift + shake * sin(now * 90.0)) * Basis(Vector3.BACK, shake * sin(now * 77.0)) * Basis(Vector3.UP, -_roll)
		var pose_ := Transform3D(basis, spot(0, 0, 0.5 + 20.0 * lift))
		_card.transform = pose_
		var gone := clampf((t - 1.42) / 0.42, 0.0, 1.0) if not stays else 0.0
		var dead := maxf(smoothstep(1.04, 1.10, t), 0.55 * on * float(sin(now * 63.0) > 0.35))
		if stays: dead *= 1.0 - smoothstep(1.42, 1.70, t)
		tune(_card, {"dim": lerpf(f.shade(), 0.9, lift) + 0.12 * on * float(sin(now * 63.0) < -0.2), "dead": dead, "gone": gone})
		_card.visible = gone < 1.0 and not (stays and t > FREE)
		tune(_bits, {"t": t - 1.42})
		_bits.visible = t > 1.42 and not stays
		for i in _bolts.size():
			var s := -1.0 if i % 2 == 0 else 1.0
			f._rng.seed = int(t * 20.0) * 13 + i
			var foot := pose_ * (Vector3((-s if _roll > 1.0 else s) * (25.0 if i < 6 else 25.0 * f._rng.randf()), 0.3, (f._rng.randf() - 0.5) * 70) * S)
			var a := f._rng.randf() * TAU
			tune(_bolts[i], {"t": t, "a": (spot(s * GAP, 0, TOP) + Vector3(cos(a) * 10, 0, sin(a) * 10) * S) / S, "b": foot / S})
			Forge.dial(_bolts[i], (1.1 if i < 6 else 0.6) * on)
		for i in 2:
			tune(_long[i], {"t": t + i * 0.31})
			Forge.dial(_long[i], 1.1 * swell(t, 0.62, 0.70, 1.02, 1.08))
		tune(_spark, {"t": t - 0.46 if pulse < 0.05 else -1.0})
		for i in 2:
			var u := clampf((pulse - i * 0.07) / 0.55, 0.0, 1.0)
			var wide := 26.0 + 260.0 * (1.0 - pow(1.0 - u, 2.0))
			_pulses[i].transform = Transform3D(Basis.from_scale(Vector3(wide, 8, wide)), spot(0, 0, 3 + 14 * i))
			Forge.dial(_pulses[i], 1.0 * swell(u, 0.0, 0.05, 0.2, 0.9))
		Forge.dial(_flash, 0.75 * swell(pulse, 0.0, 0.03, 0.06, 0.3))
		tune(_smoke, {"t": pulse - 0.18})


## Posicion (Windstorm of Etaqua...): bajo cada monstruo sale un plato con corona dentada. Las
## coronas engranan entre si, un motor las mueve y cada monstruo gira 90 grados.
class Plates extends Kit:
	const HOLD := 1.45                 # ya girados; el motor cambia las cartas de verdad
	const FREE := 1.74                 # el plato ya se ha hundido: la carta de verdad sale limpia
	const ENDS := 1.97
	const WIND := Color(0.35, 1.0, 0.72)
	const TEETH := 33
	const IDLE := 6
	var _idlers := []
	var _source: Array
	var _plates := []
	var _motors := []
	var _leds: ShaderMaterial
	var _lamps := []


	## `cards`: [{texture, at, roll, way, front}]. `way`: hacia donde gira el plato (1 o -1; 0 = solo la
	## sujeta). `front`: la carta por el otro lado, si ademas se le da la vuelta.
	func _init(forge: Forge, cards: Array, from: Vector2, source: Color) -> void:
		super(forge, cards[0]["at"], WIND)
		_source = frame_light(from, source)
		_leds = f.lamp_paint(WIND, 1.2)
		for i in cards.size():
			var c: Dictionary = cards[i]
			var here := Forge.place(c["at"].x, c["at"].y)
			var gear := f.model(["turntable"], _build, Transform3D(Basis.IDENTITY, here), null, [_leds])
			var card := lie(c["texture"], c["at"], c["roll"])
			var claws := []
			for k in 4: claws.append(f.model(["turntable claw"], _build_claw, Transform3D.IDENTITY, gear))
			var winds := []
			if float(c["way"]) != 0.0 or c.get("front") != null:
				for k in 3:
					var path := []
					for q in 41:
						var a := (q / 40.0 * 2.6 + k * TAU / 3) * (-1.0 if float(c["way"]) >= 0.0 else 1.0)
						path.append(here + Vector3(cos(a) * (31 + 4 * k), 14 + 7 * k + 5 * q / 40.0, sin(a) * (31 + 4 * k)) * S)
					winds.append(trail(path, 1.3, WIND, 0.7))
			var mark := f.add(f.frame(Forge.octagon(35, 46, 11), Forge.octagon(33.6, 44.6, 10.6), 0.2, 1.0, 0.1), f.ray_paint(WIND), Transform3D(Basis.IDENTITY, here), null, false)
			_plates.append({"gear": gear, "card": card, "claws": claws, "winds": winds, "here": here, "roll": c["roll"], "mark": mark, "way": float(c["way"]), "tooth": 0.0, "art": c["texture"], "front": c.get("front")})
			if i < 4: _lamps.append(f.lamp(here + Vector3(0, 28, 20) * S, WIND, 0.0, 0.8))
			# Con el vecino de la derecha que gira igual engrana por un piñon; si no hay nadie, por un motor.
			if float(c["way"]) == 0.0: continue
			var next := -1
			for k in cards.size():
				if absf(cards[k]["at"].y - c["at"].y) < 1.0 and absf(cards[k]["at"].x - c["at"].x - 78.0) < 1.0: next = k
			if next >= 0 and float(cards[next]["way"]) == float(c["way"]):
				_plates[i]["tooth"] = PI / TEETH - _plates[next]["tooth"]
				_idlers.append([f.model(["idler"], _build_idler, Transform3D(Basis.IDENTITY, Forge.place(c["at"].x + 39.0, c["at"].y))), float(c["way"]), _plates[i]["tooth"]])
			elif next < 0:
				var side := Forge.place(c["at"].x + 34.5, c["at"].y + 23.5)
				_motors.append([f.model(["turntable motor"], _build_motor, Transform3D(Basis.IDENTITY, side), null, [_leds]), f.model(["pinion"], _build_pinion, Transform3D(Basis.IDENTITY, side)), float(c["way"])])


	func _build_idler(n: Node3D) -> void:
		f.add(f.prism(cog(7.7, 4.3, IDLE), -1, 5.4, 0.8, true), f.metal(Color(1.0, 0.52, 0.25), 0.2, 0.3, 1.0), Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.ngon(3.0, 6), 5, 7.6, 0.8), f.metal(Forge.CHROME, 0.2, 0.2, 1.0), Transform3D.IDENTITY, n)


	func _build_pinion(n: Node3D) -> void:
		f.add(f.prism(cog(9.8, 6.2, 8), 0, 6.4, 0.9, true), f.metal(Forge.CHROME, 0.18, 0.3, 1.0), Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.ngon(4.2, 6), 6, 9.4, 1.0), f.metal(Forge.DARK, 0.3, 0.3), Transform3D.IDENTITY, n)


	## Rueda dentada vista desde arriba.
	static func cog(outer: float, inner: float, teeth: int) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in teeth:
			for step: Array in [[-0.27, inner], [-0.15, outer], [0.15, outer], [0.27, inner]]:
				var a: float = (i + step[0]) * TAU / teeth
				out.append(Vector2(cos(a), sin(a)) * step[1])
		return out


	func _build(whole: Node3D) -> void:
		var n := f.hub(Vector3.ZERO, whole)
		n.scale = Vector3(0.852, 1, 0.852)
		f.add(f.prism(cog(40.6, 36.6, TEETH), -2, 3.4, 1.0, true), f.metal(Forge.STEEL, 0.24, 0.45, 0.95), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(34.6, 36), Forge.ngon(31.6, 36), 3, 6.4, 1.0), f.metal(Forge.SHELL, 0.24, 0.4, 0.85), Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.ngon(31.8, 36), 2, 4.4, 0.4), f.metal(Color(0.05, 0.06, 0.085), 0.55, 0.3, 0.35), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(30.6, 36), Forge.ngon(29.6, 36), 4, 5.4, 0.1), f.slot(0), Transform3D.IDENTITY, n, false)
		for i in 24:
			var a := i * TAU / 24
			put(n, f.box(1.0 if i % 6 else 2.0, 1.0, 3.4 if i % 6 else 5.4, 0.1), f.slot(0) if i % 6 == 0 else f.metal(Forge.CHROME, 0.2, 0.2, 1.0), cos(a) * 27.0, 4.8, sin(a) * 27.0, Basis(Vector3.UP, -a + PI / 2), false)
		for i in 8:
			var a := (i + 0.5) * TAU / 8
			stud(Vector3(cos(a) * 33.1, 6.0, sin(a) * 33.1) * S, 1.3, n)


	func _build_claw(n: Node3D) -> void:
		put(n, f.box(9, 5, 9, 1.8), f.metal(HAZARD, 0.4, 0.5, 0.3), 0, 0, 0)
		put(n, f.box(4, 4.4, 10, 1), f.metal(Forge.CHROME, 0.18, 0.25, 1.0), 0, 2.6, -4)


	func _build_motor(n: Node3D) -> void:
		f.add(f.prism(Forge.octagon(15, 15, 4.5), -2, 2.0, 1.0), f.metal(Forge.DARK, 0.28, 0.4), Transform3D.IDENTITY, n)
		put(n, f.box(24, 15, 30, 4), f.metal(Forge.SHELL, 0.24, 0.45, 0.85), 9, 6, 26)
		for k in 5: put(n, f.box(18, 1.4, 2.2, 0.4), f.metal(Forge.RUBBER, 0.5, 0.2, 0.2), 9, 14, 17 + k * 4.4)
		put(n, f.box(16, 3, 1, 0.2), f.slot(0), 9, 7, 41.2, Basis.IDENTITY, false)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 2.0, 2.3))
		dial_frame(_source, swell(t, 0.0, 0.12, 1.4, 1.8))
		var up := smoothstep(0.02, 0.34, t) * (1.0 - smoothstep(1.50, 1.72, t))
		var u := clampf((t - 0.52) / 0.66, 0.0, 1.0)
		var turn := u * u * (3.0 - 2.0 * u)
		turn += 0.03 * sin(clampf((t - 1.18) / 0.16, 0.0, 1.0) * PI)
		var grip := land(t, 0.32, 0.48) * (1.0 - smoothstep(1.46, 1.54, t))
		_leds.set_shader_parameter("power", 0.9 + 0.9 * swell(t, 0.4, 0.6, 1.2, 1.5))
		for p: Dictionary in _plates:
			var a: float = turn * PI / 2 * p["way"]
			var gear: Node3D = p["gear"]
			var here: Vector3 = p["here"]
			gear.visible = up > 0.01
			gear.transform = Transform3D(Basis(Vector3.UP, a + p["tooth"]), here + Vector3(0, lerpf(-9.0, 0.0, up), 0) * S)
			var card: MeshInstance3D = p["card"]
			card.visible = t < FREE
			# Dar la vuelta: sube, gira sobre su eje largo y cae por la otra cara.
			var over := turn if p["front"] != null else 0.0
			var lean := Basis(Vector3.BACK, PI * (over if over < 0.5 else over - 1.0))
			card.transform = Transform3D(Basis(Vector3.UP, a - p["roll"]) * lean, here + Vector3(0, 0.5 + 6.6 * up + 32.0 * sin(clampf(over, 0.0, 1.0) * PI), 0) * S)
			tune(card, {"dim": f.shade() + 0.12 * up, "art": p["front"] if over >= 0.5 else p["art"]})
			for k in 4:
				var out := lerpf(9.0, 0.0, grip)
				if p["front"] != null: out += 7.0 * swell(turn, 0.0, 0.15, 0.85, 1.0)
				var way: Vector3 = [Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(-1, 0, 0)][k]
				# Las garras cogen la carta: si empieza en defensa, van a sus lados cortos girados.
				var side := Basis(Vector3.UP, -float(p["roll"]) - float(p["tooth"]))
				var reach := (38.0 if k % 2 == 0 else 27.5) + out
				p["claws"][k].transform = Transform3D(side * Basis(Vector3.UP, k * PI / 2), side * way * reach * S + Vector3(0, 7.0, 0) * S)
				p["claws"][k].visible = grip > 0.01
			for k in p["winds"].size():
				tune(p["winds"][k], {"head": clampf((t - 0.50 - k * 0.08) / 0.55, 0.0, 1.0) * 1.7})
				Forge.dial(p["winds"][k], 0.85 * swell(t, 0.50, 0.6, 1.1, 1.3))
			Forge.dial(p["mark"], 1.6 * swell(t, 1.16, 1.22, 1.35, 1.65) + 0.5 * swell(t, 0.05, 0.2, 0.4, 0.6))
		for l: OmniLight3D in _lamps: l.light_energy = 0.30 * swell(t, 0.3, 0.6, 1.2, 1.6)
		for m: Array in _motors:
			m[0].visible = up > 0.01
			m[0].position.y = lerpf(-20.0, 0.0, up) * S
			m[1].visible = up > 0.01
			m[1].position.y = lerpf(-12.0, 0.0, up) * S
			m[1].basis = Basis(Vector3.UP, -turn * PI / 2 * TEETH / 8.0 * m[2] + 0.1)
		for m: Array in _idlers:
			m[0].visible = up > 0.01
			m[0].position.y = lerpf(-9.0, 0.0, up) * S
			m[0].basis = Basis(Vector3.UP, -turn * PI / 2 * TEETH / IDLE * m[1] + (PI / IDLE if m[2] == 0.0 else 0.0))


## Continuas (Imperial Order, Royal Decree, Anti-Spell Fragrance, Chain Energy...): detras de la
## carta sube una torre de senal; su onda cruza la mesa y unas persianas blindadas echan el cierre un
## momento sobre las casillas que manda. Se repite en pequeno cada vez que bloquea algo.
class Tower extends Kit:
	const FREE := 1.55
	const ENDS := 2.5
	var _source: Array
	var _mast := []
	var _dish: Node3D
	var _leds: ShaderMaterial
	var _hatch: Node3D
	var _waves := []
	var _doors := []
	var _top: MeshInstance3D
	var _lamp: OmniLight3D
	var _tower: Vector2


	## `targets`: centros de las casillas que manda; se cierran sin decir que carta hay debajo.
	func _init(forge: Forge, targets: Array, place: Vector2) -> void:
		super(forge, place, Color(1.0, 0.28, 0.12))
		_tower = place - Vector2(0, 53)
		_source = frame_light(place, tone)
		_leds = f.lamp_paint(tone, 1.4)
		var foot := Forge.place(_tower.x, _tower.y)
		_hatch = f.model(["mast base"], _build_base, Transform3D(Basis.IDENTITY, foot), null, [_leds])
		for i in 3: _mast.append(f.model(["mast", i], _build_mast.bind(i), Transform3D.IDENTITY, null, [_leds]))
		_dish = f.model(["mast head"], _build_dish, Transform3D.IDENTITY, null, [_leds])
		for i in 4: _waves.append(f.add(f.ring(1.0, 0.007, 96), f.ray_paint(tone), Transform3D.IDENTITY, null, false))
		_top = f.halo(Vector3.ZERO, 120, tone, 0.0)
		_lamp = f.lamp(Vector3.ZERO, tone, 0.0, 2.2)
		for one: Vector2 in targets:
			var hub := f.hub(Forge.place(one.x, one.y))
			var frame_ := f.model(["shutter frame"], _build_frame, Transform3D.IDENTITY, hub, [_leds])
			var red := f.lamp_paint(RED, 1.0)
			var a := f.model(["shutter"], _build_shutter, Transform3D.IDENTITY, hub, [_leds])
			var b := f.model(["shutter"], _build_shutter, Transform3D.IDENTITY, hub, [_leds])
			var lock := f.model(["shutter lock"], _build_lock, Transform3D.IDENTITY, hub, [red])
			_doors.append([hub, frame_, a, b, lock, red, _tower.distance_to(one)])


	func _build_base(n: Node3D) -> void:
		f.add(f.prism(Forge.octagon(17, 13, 5), -2, 7, 1.8), f.metal(Forge.DARK, 0.28, 0.4), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(18.5, 14.5, 5.6), Forge.octagon(15.5, 11.5, 4.6), 0, 4.4, 1.0), f.metal(Forge.SHELL, 0.24, 0.4, 0.85), Transform3D.IDENTITY, n)
		for s: float in [-1.0, 1.0]:
			f.rod(Vector3(s * 15, 4, 0) * S, Vector3(s * 5, 26, 0) * S, 1.2, f.metal(Forge.CHROME, 0.16, 0.2, 1.0), n)
			put(n, f.box(4, 1.2, 9, 0.4), f.slot(0), s * 12, 7.2, 0, Basis.IDENTITY, false)


	func _build_mast(n: Node3D, level: int) -> void:
		var r: float = [6.4, 4.8, 3.3][level]
		f.add(f.prism(Forge.ngon(r, 8, PI / 8), 0, 34, 0.6), f.metal(Forge.STEEL if level != 1 else Forge.SHELL, 0.24, 0.4, 0.9), Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.ngon(r + 1.4, 8, PI / 8), 30, 34.6, 0.9), f.metal(Forge.DARK, 0.28, 0.3), Transform3D.IDENTITY, n)
		put(n, f.box(1.3, 24, 0.8, 0.1), f.slot(0), 0, 15, r * 0.94, Basis.IDENTITY, false)


	func _build_dish(whole: Node3D) -> void:
		# Seis paneles emisores abiertos como una flor, que miran arriba y afuera, y la punta.
		var n := f.hub(Vector3.ZERO, whole)
		n.scale = Vector3.ONE * 1.25
		f.add(f.prism(Forge.ngon(8.0, 8, PI / 8), -3, 5, 1.4, true), f.metal(Forge.DARK, 0.28, 0.3), Transform3D.IDENTITY, n)
		f.add(f.ring(9.0, 1.1, 32), f.metal(Forge.CHROME, 0.16, 0.2, 1.0), Transform3D(Basis.IDENTITY, Vector3(0, 4, 0) * S), n)
		for i in 6:
			var a := i * TAU / 6 + PI / 6
			var leaf := f.hub(Vector3.ZERO, n)
			leaf.basis = Basis(Vector3.UP, -a + PI / 2)
			var tip := f.hub(Vector3(0, 4, 9.5) * S, leaf)
			tip.basis = Basis(Vector3.RIGHT, 0.42)
			f.add(f.prism(PackedVector2Array([Vector2(-5, 0), Vector2(5, 0), Vector2(9.5, 11), Vector2(6.5, 20), Vector2(-6.5, 20), Vector2(-9.5, 11)]), -1.6, 1.6, 0.9, true), f.metal(Forge.SHELL, 0.26, 0.4, 0.75), Transform3D.IDENTITY, tip)
			f.add(f.prism(PackedVector2Array([Vector2(-3.2, 2.4), Vector2(3.2, 2.4), Vector2(6.8, 11), Vector2(4.8, 17.4), Vector2(-4.8, 17.4), Vector2(-6.8, 11)]), 1.4, 2.0, 0.1), f.metal(Color(0.05, 0.06, 0.085), 0.55, 0.3, 0.35), Transform3D.IDENTITY, tip)
			for k in 4:
				var w: float = [5.0, 8.4, 10.0, 7.6][k]
				put(tip, f.box(w, 1.6, 1.7, 0.3), f.slot(0), 0, 2.6, 4.6 + k * 3.6, Basis.IDENTITY, false)
		f.rod(Vector3(0, 4, 0) * S, Vector3(0, 22, 0) * S, 1.4, f.metal(Forge.CHROME, 0.16, 0.2, 1.0), n)
		for y: float in [10.0, 15.0]: f.add(f.ring(4.6 - y * 0.1, 0.7, 24), f.metal(Forge.CHROME, 0.16, 0.2, 1.0), Transform3D(Basis.IDENTITY, Vector3(0, y, 0) * S), n)
		f.add(ball(2.8, 18), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 23, 0) * S), n, false)


	func _build_frame(n: Node3D) -> void:
		f.add(f.frame(Forge.octagon(35.5, 46.5, 11.4), Forge.octagon(30.5, 41.5, 9.8), 0, 5.4, 1.2), f.metal(Forge.DARK, 0.28, 0.4), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(34.4, 45.4, 11.0), Forge.octagon(33.4, 44.4, 10.8), 5, 6.0, 0.1), f.slot(0), Transform3D.IDENTITY, n, false)


	## Media persiana: cierra de arriba hacia el centro (Z negativo). La otra es la misma girada.
	func _build_shutter(n: Node3D) -> void:
		var out := PackedVector2Array([Vector2(-21, -42), Vector2(21, -42), Vector2(31, -32), Vector2(31, -4), Vector2(18, -4), Vector2(12, 2), Vector2(-12, 2), Vector2(-18, -4), Vector2(-31, -4), Vector2(-31, -32)])
		f.add(f.prism(out, 3.0, 6.4, 1.2, true), f.metal(Forge.STEEL, 0.25, 0.5, 0.9), Transform3D.IDENTITY, n)
		for z: float in [-35.0, -26.0, -17.0]: put(n, f.box(40 if z < -30 else 50, 2.0, 5.0, 1), f.metal(Forge.SHELL, 0.24, 0.45, 0.85), 0, 6.8, z)
		for i in 6:
			var x := -25.0 + i * 9.6
			f.add(f.prism(PackedVector2Array([Vector2(x, -12.6), Vector2(x + 4.6, -12.6), Vector2(x + 1.6, -6.4), Vector2(x - 3.0, -6.4)]), 5.6, 7.0, 0.2), f.metal(HAZARD, 0.42, 0.5, 0.2), Transform3D.IDENTITY, n)
		for s: float in [-1.0, 1.0]: stud(Vector3(s * 27, 6.2, -26) * S, 1.6, n)


	func _build_lock(n: Node3D) -> void:
		f.add(f.prism(Forge.octagon(12.5, 9.5, 3.6), 5, 11, 1.8), f.metal(Forge.DARK, 0.26, 0.3), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(10.4, 7.4, 3.0), Forge.octagon(9.0, 6.0, 2.6), 10.6, 11.8, 0.1), f.slot(0), Transform3D.IDENTITY, n, false)
		# Candado.
		put(n, f.box(7.4, 1.4, 5.6, 0.8), f.slot(0), 0, 11.6, 1.6, Basis.IDENTITY, false)
		var bow := []
		for i in 13: bow.append(Vector3(-2.1 * cos(i * PI / 12), 11.6, -0.8 - 3.0 * sin(i * PI / 12)) * S)
		f.add(Forge.hose(bow, 0.55, 8), f.slot(0), Transform3D.IDENTITY, n, false)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 2.2, 2.5))
		dial_frame(_source, swell(t, 0.0, 0.12, 2.0, 2.4))
		var foot := Forge.place(_tower.x, _tower.y)
		var up := smoothstep(0.02, 0.24, t) * (1.0 - smoothstep(2.05, 2.3, t))
		_hatch.position = foot + Vector3(0, lerpf(-30.0, 0.0, up), 0) * S
		_hatch.visible = up > 0.01
		var y := lerpf(-34.0, 4.0, up)
		for i in 3:
			var reach := land(t, 0.16 + i * 0.09, 0.36 + i * 0.09, 0.6) * (1.0 - smoothstep(1.80, 2.05, t))
			_mast[i].position = foot + Vector3(0, y, 0) * S
			_mast[i].visible = up > 0.01
			y += 31.0 * (reach if i < 2 else 1.0) if i < 2 else 34.0 * maxf(reach, 0.1)
		_dish.transform = Transform3D(Basis(Vector3.UP, t * 2.4), foot + Vector3(0, y, 0) * S)
		_dish.visible = up > 0.01
		var on := swell(t, 0.55, 0.68, 1.7, 1.9)
		_leds.set_shader_parameter("power", 0.8 + 1.0 * on * (0.8 + 0.2 * sin(now * 30.0)))
		_top.position = _dish.position + Vector3(0, 12, 0) * S
		Forge.dial(_top, 0.35 * on)
		_lamp.position = _dish.position + Vector3(0, 10, 0) * S
		_lamp.light_energy = 0.55 * on
		for i in _waves.size():
			var u := clampf((t - 0.62 - i * 0.12) / 0.75, 0.0, 1.0)
			var wide := 20.0 + 420.0 * u
			_waves[i].transform = Transform3D(Basis.from_scale(Vector3(wide, 10, wide)), foot + Vector3(0, 3, 0) * S)
			Forge.dial(_waves[i], 1.0 * swell(u, 0.0, 0.05, 0.4, 1.0))
		for d: Array in _doors:
			var start: float = 0.66 + d[6] / 560.0
			var rise := smoothstep(start - 0.05, start + 0.10, t) * (1.0 - smoothstep(1.86, 2.0, t))
			var shut := land(t, start + 0.06, start + 0.24, 0.0) * (1.0 - smoothstep(1.66, 1.86, t))
			d[0].visible = rise > 0.01
			d[0].position.y = lerpf(-8.0, 0.0, rise) * S
			d[2].transform = Transform3D(Basis.from_scale(Vector3(1, 1, lerpf(0.14, 1.0, shut))), Vector3(0, 0, lerpf(-36.0, 0.0, shut)) * S)
			d[3].transform = Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(1, 1, lerpf(0.14, 1.0, shut))), Vector3(0, -0.4, lerpf(36.0, 0.0, shut)) * S)
			var bolt_ := land(t, start + 0.24, start + 0.34) * (1.0 - smoothstep(1.58, 1.68, t))
			d[4].visible = bolt_ > 0.01
			d[4].transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(bolt_, 0.01)), Vector3.ZERO)
			d[5].set_shader_parameter("power", 1.3 + 1.2 * swell(t, start + 0.24, start + 0.30, start + 0.34, start + 0.6))


## Destiny Board: detras de cada carta sube un monolito de chapa con su letra en relieve y un arco lo une
## con el anterior. Cada letra que llega levanta tambien las que ya estaban; con la quinta, el
## duelo se acaba: saltan al centro y forman FINAL.
class Letters extends Kit:
	const WORD := "FINAL"
	const FREE := 1.35                 # una letra
	const ENDS := 1.75
	const LEAP := 0.95                 # con las cinco: saltan
	const LAST := 2.55                 # y se apagan
	const DOOM := Color(0.95, 0.10, 0.32)
	const PLATE := Color(0.90, 0.92, 0.97)
	var _slabs := {}                   # letra -> {spot, start, node, led, frame, dust}
	var _arcs := []                    # [rayo, letra, letra siguiente]
	var _final := []
	var _end := 99.0
	var _burst: MeshInstance3D
	var _shock: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _lamps := []


	## `spots`: casilla de cada letra que hay en la mesa (letra 0-4 -> Vector2). `fresh`: la que acaba
	## de llegar, o -1 cuando estan las cinco y toca el final.
	func _init(forge: Forge, spots: Dictionary, fresh: int) -> void:
		super(forge, spots.values()[0], DOOM)
		var order := spots.keys()
		order.sort()
		for i: int in order:
			var here: Vector2 = spots[i]
			var led := f.lamp_paint(DOOM.lerp(Color.WHITE, 0.10), 1.5)
			_slabs[i] = {"spot": here, "led": led, "node": f.model(["slab", i], _build.bind(WORD[i]), Transform3D.IDENTITY, null, [led]),
				"start": 0.04 + 0.12 * i if fresh < 0 else (0.02 + 0.05 * i if i != fresh else (0.32 if order.size() > 1 else 0.04)),
				"frame": frame_light(here, DOOM)[0], "dust": smoke(12, Forge.place(here.x, here.y - 45, 2), {"tone": Color(0.42, 0.30, 0.38), "until": 0.25, "life": 0.6, "climb": 14.0, "drift": 26.0, "size": 20.0, "power": 0.3})}
		for k in order.size() - 1:
			for wide: float in [2.6, 1.6]: _arcs.append([bolt(Vector3.ZERO, Vector3.ONE, 5.0, wide, DOOM.lerp(Color.WHITE, 0.25)), order[k], order[k + 1]])
		for i in 3: _lamps.append(f.lamp(Vector3.ZERO, DOOM, 0.0, 1.8))
		if fresh >= 0: return
		_end = LEAP
		for i: int in order:
			var big := f.model(["final", i], _build_letter.bind(WORD[i]), Transform3D.IDENTITY)
			var rim := f.model(["final rim", i], _build_rim.bind(WORD[i]), Transform3D.IDENTITY, null, [f.lamp_paint(DOOM.lerp(Color.WHITE, 0.15), 1.8)])
			_final.append([i, big, rim])
		_burst = f.halo(Vector3.ZERO, 560, DOOM, 0.0)
		_shock = f.add(f.ring(1.0, 0.008, 96), f.ray_paint(DOOM.lerp(Color.WHITE, 0.2)), Transform3D.IDENTITY, null, false)
		_spark = sparks(220, Vector3.ZERO, {"tone": DOOM.lerp(Color.WHITE, 0.15), "reach": 200.0, "spread": 1.0, "life": 0.55, "until": 0.08, "wide": 0.45, "level": 70.0})


	func _build(n: Node3D, letter: String) -> void:
		# Pie en el suelo y losa con marco, chaflanes y tornillos.
		put(n, f.box(58, 8, 16, 3), f.metal(Forge.DARK, 0.28, 0.4), 0, 3, 0)
		put(n, f.box(44, 1.4, 2, 0.4), f.slot(0), 0, 5, 8.2, Basis.IDENTITY, false)
		put(n, sheet([[-26, 4], [26, 4], [26, 60], [18, 68], [-18, 68], [-26, 60]], 8, 1.8), f.metal(Forge.STEEL, 0.25, 0.5, 0.9), 0, 0, 0, UPRIGHT)
		put(n, sheet([[-21.5, 9], [21.5, 9], [21.5, 57.5], [15.5, 63.5], [-15.5, 63.5], [-21.5, 57.5]], 3, 0.8), f.metal(Color(0.05, 0.06, 0.085), 0.5, 0.35, 0.4), 0, 0, 4.4, UPRIGHT)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(1.2, 40, 1.0, 0.1), f.slot(0), s * 23.8, 33, 4.6, Basis.IDENTITY, false)
			put(n, f.box(7, 40, 12, 2), f.metal(Forge.SHELL, 0.24, 0.45, 0.85), s * 27.5, 30, -1)
		word(n, letter, Vector3(0, 36, 8.2), 40, 6, f.metal(PLATE, 0.32, 0.35, 0.25))
		word(n, letter, Vector3(0, 36, 6.0), 45.5, 1.4, f.slot(0))


	func _build_letter(n: Node3D, letter: String) -> void:
		word(n, letter, Vector3.ZERO, 74, 15, f.metal(PLATE, 0.30, 0.40, 0.30))


	func _build_rim(n: Node3D, letter: String) -> void:
		word(n, letter, Vector3(0, 0, -6.5), 81, 4, f.slot(0))


	func pose(t: float) -> void:
		var last := LAST if not _final.is_empty() else ENDS
		power(swell(t, 0.0, 0.2, last - 0.3, last))
		var end := t - _end
		var lean := Basis(Vector3.RIGHT, -0.62)
		var tops := {}
		for i: int in _slabs:
			var it: Dictionary = _slabs[i]
			var start: float = it["start"]
			var down := smoothstep(0.10, 0.36, end) if not _final.is_empty() else smoothstep(FREE, ENDS - 0.05, t)
			var up := land(t, start, start + 0.26, 0.5) * (1.0 - down)
			var here: Vector2 = it["spot"]
			it["node"].transform = Transform3D(lean, Forge.place(here.x, here.y - 46) + lean * Vector3(0, lerpf(-78.0, 0.0, up), 0) * S)
			it["node"].visible = up > 0.01
			it["led"].set_shader_parameter("power", 0.9 + 1.5 * swell(t, start + 0.15, start + 0.25, start + 0.3, start + 0.7) + 1.4 * smoothstep(-0.18, 0.0, end))
			Forge.dial(it["frame"], 1.7 * swell(t, start - 0.04, start + 0.06, last - 0.4, last))
			tune(it["dust"], {"t": t - start - 0.05})
			tops[i] = it["node"].transform * (Vector3(0, 60, 6) * S)
		for k in _arcs.size():
			var one: Array = _arcs[k]
			var from: int = one[1]
			var to: int = one[2]
			var side := Vector3(24.0 * signf(_slabs[to]["spot"].x - _slabs[from]["spot"].x), 0, 0) * S
			var born: float = maxf(_slabs[from]["start"], _slabs[to]["start"]) + 0.2
			var on := smoothstep(born, born + 0.06, t) * (1.0 - (smoothstep(0.0, 0.12, end) if not _final.is_empty() else smoothstep(FREE - 0.15, FREE, t)))
			var low := Vector3(0, -10 if k % 2 else 0, 0) * S
			tune(one[0], {"t": now + k * 0.17, "a": (tops[from] + side + low) / S, "b": (tops[to] - side + low) / S})
			Forge.dial(one[0], 1.5 * on)
		var fly := smoothstep(0.04, 0.42, end) if not _final.is_empty() else 0.0
		var out := smoothstep(LAST - LEAP - 0.35, LAST - LEAP, end)
		for i in 3:
			_lamps[i].position = Forge.place(525 + (i - 1) * 130, lerpf(at.y - 20, 330, fly), 60)
			_lamps[i].light_energy = 0.30 * swell(t, 0.1 + i * 0.1, 0.4 + i * 0.1, last - 0.4, last) + 0.35 * fly * (1.0 - out)
		if not _final.is_empty(): _pose_final(end, fly, out, lean)


	func _pose_final(end: float, fly: float, out: float, lean: Basis) -> void:
		var middle := f.above(Vector2(525, 292), 80.0)
		var face := Basis(Vector3.RIGHT, -0.86)
		for one: Array in _final:
			var i: int = one[0]
			var goal := middle + face * Vector3((i - 2) * 72.0, 0, 0) * S
			var own := smoothstep(0.02 + i * 0.03, 0.34 + i * 0.03, end)
			var here: Vector2 = _slabs[i]["spot"]
			var from: Vector3 = Forge.place(here.x, here.y - 46) + lean * Vector3(0, 36, 8) * S
			var where := from.lerp(goal, own) + Vector3(0, 40 * sin(own * PI), 0) * S
			var spin := Basis(Vector3.UP, (1.0 - own) * PI * float(own > 0.0 and own < 1.0))
			var size := lerpf(0.52, 1.0, own) * (1.0 - out)
			for k in 2:
				one[k + 1].visible = end > 0.0 and size > 0.01
				one[k + 1].transform = Transform3D(face * spin * Basis.from_scale(Vector3.ONE * maxf(size, 0.01)), where)
		var hit := end - 0.46
		_burst.position = middle + Vector3(0, -50, -20) * S
		Forge.dial(_burst, 0.22 * fly * (1.0 - out) + 0.6 * swell(hit, 0.0, 0.03, 0.08, 0.4))
		_shock.transform = Transform3D(Basis.from_scale(Vector3.ONE * (60.0 + 330.0 * (1.0 - pow(1.0 - clampf(hit / 0.6, 0.0, 1.0), 2.0)))), Forge.place(525, 300, 6))
		Forge.dial(_shock, 1.2 * swell(hit, 0.0, 0.03, 0.2, 0.6))
		_spark.position = middle + Vector3(0, -30, -10) * S
		tune(_spark, {"t": hit})
