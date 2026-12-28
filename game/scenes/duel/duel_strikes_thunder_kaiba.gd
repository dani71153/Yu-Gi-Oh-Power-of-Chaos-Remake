extends RefCounted
## Armas del trueno de Kaiba: torres Tesla (Pen K30), cañon de riel (K32) y nube de tormenta (K33).

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Torres Tesla: dos bobinas suben junto a la carta, cargan una bola de rayos y la descargan.
class Tesla extends Base.Blow:
	const HIT := 0.74
	const ENDS := 1.85
	const BREAKS := 0.10
	const TALL := 78.0
	var _towers := []
	var _ball: MeshInstance3D
	var _halos := []
	var _arcs := []                    # entre torres y bola
	var _strikes := []                 # al rival
	var _creep := []                   # por la mesa
	var _boom: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _smoke: MultiMeshInstance3D
	var _leds: ShaderMaterial


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.86, 0.22)))
		var pale := tone.lerp(Color.WHITE, 0.5)
		_leds = f.lamp_paint(tone, 1.4)
		for s: float in [-1.0, 1.0]:
			_towers.append([f.model(["k30 tesla"], _build_tower, Transform3D.IDENTITY, null, [_leds]), s])
			_halos.append(f.halo(Vector3.ZERO, 46, tone, 0.0))
		_ball = Base.Flow.new(fireball, 1, tone).balls[0]   # plasma que hierve
		_halos.append(f.halo(Vector3.ZERO, 120, tone, 0.0))
		for i in 8: _arcs.append(bolt(Vector3.ZERO, Vector3.UP, 6.0, 2.2, pale))
		for i in 6: _strikes.append(bolt(Vector3.ZERO, Vector3.UP, 10.0 + i * 2.0, 4.2 - i * 0.4, pale if i < 2 else tone))
		for i in 6: _creep.append(bolt(Vector3.ZERO, Vector3.UP, 5.0, 2.0, tone))
		_boom = f.halo(_end + Vector3(0, 14, 0) * S, 190, tone, 0.0)
		_spark = sparks(240, _end + Vector3(0, 6, 0) * S, {"until": 0.34, "life": 0.55, "reach": 120.0, "fall": 60.0, "spread": 1.2, "wide": 0.8, "tone": tone, "power": 1.1})
		_smoke = smoke(46, _end + Vector3(0, 6, 0) * S, {"tone": Color(0.36, 0.34, 0.30), "ring": 24.0, "until": 0.4, "life": 0.8, "climb": 60.0, "drift": 26.0, "size": 38.0, "power": 0.26})


	func _build_tower(n: Node3D) -> void:
		var copper := f.metal(Color(0.86, 0.42, 0.16), 0.24, 0.35, 0.95)
		f.add(f.prism(Forge.ngon(17, 8, PI / 8), 0, 7, 2.2, true), dark(), Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.ngon(13.4, 8, PI / 8), 6, 12, 1.8, true), shell(), Transform3D.IDENTITY, n)
		f.add(f.ring(12.0, 0.8, 32), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 12.4, 0) * S), n, false)
		for k in 4:
			var a := k * PI / 2 + PI / 4
			stud(Vector3(cos(a) * 13.6, 7, sin(a) * 13.6) * S, 1.8, n)
			f.add(f.prism(PackedVector2Array([Vector2(-1.4, 0), Vector2(1.4, 0), Vector2(1.0, 7), Vector2(-1.0, 7)]), 0, 22, 0.6, true), steel(), Transform3D(Basis(Vector3.UP, -a + PI / 2), Vector3(cos(a) * 7, 11, sin(a) * 7) * S), n)
		f.add(f.tube(6.4, 4.4, 58, 24), black(), Transform3D(Basis.IDENTITY, Vector3(0, 40, 0) * S), n)
		for k in 15:   # la bobina de cobre
			f.add(f.ring(lerpf(7.2, 5.4, k / 14.0), 1.35, 28), copper, Transform3D(Basis.IDENTITY, Vector3(0, 15 + k * 3.0, 0) * S), n)
		f.add(f.tube(3.0, 3.0, 12, 18), steel(), Transform3D(Basis.IDENTITY, Vector3(0, 64, 0) * S), n)
		f.add(f.ring(11.5, 4.2, 40), chrome(), Transform3D(Basis.IDENTITY, Vector3(0, 70, 0) * S), n)
		f.add(f.tube(10, 10, 2.0, 32), steel(), Transform3D(Basis.IDENTITY, Vector3(0, 70, 0) * S), n)
		f.add(ball(6.0, 22), chrome(), Transform3D(Basis.IDENTITY, Vector3(0, TALL, 0) * S), n)
		f.add(f.ring(6.4, 0.6, 28), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 74, 0) * S), n, false)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.55, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.04, 0.32, 0.4) * (1.0 - smoothstep(1.30, 1.58, t)) * left
		var load := smoothstep(0.34, 0.68, t) * left
		var fire := swell(t, HIT - 0.03, HIT, 1.06, 1.22) * left
		var core := spot(0, -20, lerpf(20, 88, up))
		var tops := []
		for i in 2:
			var s: float = _towers[i][1]
			var foot := spot(s * 27, 6, lerpf(-TALL - 6, 0, up))
			_towers[i][0].position = foot
			_towers[i][0].visible = up > 0.02
			tops.append(foot + Vector3(0, TALL, 0) * S)
			_halos[i].position = tops[i]
			Forge.dial(_halos[i], 0.30 * maxf(load * (1.0 - 0.4 * fire), 0.0) * (1.0 - smoothstep(1.1, 1.3, t)))
		var big := load * (1.0 - smoothstep(1.02, 1.20, t)) * (0.75 + 0.30 * fire + 0.06 * sin(now * 60))
		_ball.transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(big, 0.01) * 13.0), core)
		(_ball.material_override as ShaderMaterial).set_shader_parameter("age", 0.16 + 0.10 * sin(now * 7.0))
		_ball.visible = big > 0.02
		_halos[2].position = core
		Forge.dial(_halos[2], 0.20 * big)
		for i in 8:
			var from: Vector3 = tops[i % 2]
			var a := i * TAU / 8 + now * 4.0
			var to: Vector3 = core if i < 6 else core + Vector3(cos(a) * 24, sin(a) * 24, sin(a * 1.7) * 14) * S
			if i >= 6: from = core
			if i < 2 and t < 0.44:
				from = tops[0]   # primero salta el arco de una torre a otra
				to = tops[1]
			tune(_arcs[i], {"a": from / S, "b": to / S, "t": now + i, "power": 0.8 * swell(t, 0.30, 0.38, 1.02, 1.16) * left * float(i < 2 or t > 0.42)})
		var goal := _end + Vector3(0, 3 if _end.y <= 0.0 else 0, 0) * S
		for i in 6:
			var from: Vector3 = core if i < 4 else tops[i % 2]
			var blink := 1.0 if fposmod(now * 9.0 + i * 0.37, 1.0) < 0.75 else 0.25
			tune(_strikes[i], {"a": from / S, "b": (goal + Vector3(sin(i * 2.4) * 9, 0, cos(i * 2.4) * 13) * S * float(i > 0)) / S, "t": now + i * 3.0, "power": (1.3 if i < 2 else 0.8) * fire * blink})
			var a := i * TAU / 6 + floorf(now * 8.0) * 0.9
			var ends := _end + Vector3(cos(a) * 40, 2, sin(a) * 50) * S
			tune(_creep[i], {"a": goal / S, "b": ends / S, "t": now + i * 5.0, "power": 1.2 * swell(t, HIT, HIT + 0.03, 1.2, 1.4) * _alive() * float(_end.y <= 0.0)})
		Forge.dial(_boom, 0.16 * fire)
		tune(_spark, {"t": t - HIT})
		tune(_smoke, {"t": t - HIT - 0.08})
		_leds.set_shader_parameter("power", 0.6 + 1.3 * load)
		_shine.light_energy = 0.22 * fire
		_white.light_energy = 1.1 * up


## Cañon de riel: dos railes se cargan de arcos y sueltan un disparo que atraviesa la carta.
class Rail extends Base.Arm:
	const HIT := 0.76
	const ENDS := 1.8
	const BREAKS := 0.14
	const SHOT := 0.73
	const LONG := 104.0
	var _base: Node3D
	var _gun: Node3D
	var _leds: ShaderMaterial
	var _hot: ShaderMaterial
	var _arcs := []
	var _beam := []
	var _coils := []
	var _hoops := []
	var _claws := []
	var _slug: MeshInstance3D
	var _flash: MeshInstance3D
	var _boom: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _muzzle: MultiMeshInstance3D
	var _steam: MultiMeshInstance3D
	var _wave: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.42, 0.52, 1.0)))
		_leds = f.lamp_paint(tone.lerp(Color.WHITE, 0.25), 1.2)
		_hot = f.lamp_paint(Color(1.0, 0.86, 0.30), 0.4)
		_base = f.model(["k32 mount"], _build_mount, Transform3D.IDENTITY, null, [_leds, _hot])
		_gun = f.model(["k32 rail"], _build_gun, Transform3D.IDENTITY, null, [_leds, _hot])
		for i in 6: _arcs.append(bolt(Vector3.ZERO, Vector3.UP, 2.4, 1.7, tone.lerp(Color.WHITE, 0.45)))
		for q: Array in [[8.0, tone], [3.6, tone.lerp(Color.WHITE, 0.4)], [1.5, Color.WHITE]]: _beam.append(laser(q[0], q[1]))
		for s: float in [0.0, 0.5]:
			var hub := f.hub()
			_coils.append([hub, coil(Vector4(9, 9, 0, 100), 5.0, 0.8, tone.lerp(Color.WHITE, 0.35), hub, 1.0), s])
		for i in 3: _hoops.append(f.add(f.ring(15, 1.0), f.ray_paint(tone.lerp(Color.WHITE, 0.3)), Transform3D.IDENTITY, null, false))
		for i in 7: _claws.append(bolt(Vector3.ZERO, Vector3.UP, 5.0, 2.2, tone.lerp(Color.WHITE, 0.4)))
		_slug = f.add(ball(5.0, 18), _hot, Transform3D.IDENTITY, null, false)
		_flash = f.halo(Vector3.ZERO, 190, tone, 0.0)
		_boom = f.halo(_end + Vector3(0, 14, 0) * S, 220, tone, 0.0)
		_spark = sparks(300, _end + Vector3(0, 6, 0) * S, {"until": 0.10, "life": 0.6, "reach": 170.0, "spread": 0.7, "way": Vector3(_way.x, 0.55, _way.y), "tone": tone, "power": 2.2})
		_muzzle = sparks(90, Vector3.ZERO, {"until": 0.05, "life": 0.4, "reach": 90.0, "fall": 20.0, "spread": 0.6, "way": _way3(), "tone": tone, "power": 1.8, "level": 40.0})
		_steam = smoke(40, Vector3.ZERO, {"tone": Color(0.62, 0.68, 0.80), "ring": 8.0, "until": 0.4, "life": 0.7, "climb": 36.0, "drift": 40.0, "size": 26.0, "power": 0.26})
		_wave = f.add(f.ring(30, 1.3), f.ray_paint(tone.lerp(Color.WHITE, 0.4)), Transform3D.IDENTITY, null, false)


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.9, 3.0], [2.3, 4.0], [0.05, -5.0]])


	func _build_mount(n: Node3D) -> void:
		f.add(f.prism(Forge.octagon(27, 33, 10), 0, 6, 2.0, true), dark(), Transform3D.IDENTITY, n)
		f.add(f.tube(18, 15, 9, 36), steel(), Transform3D(Basis.IDENTITY, Vector3(0, 10, 0) * S), n)
		f.add(f.ring(17.0, 0.9, 40), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 14.6, 0) * S), n, false)
		for s: float in [-1.0, 1.0]: put(n, f.box(6, 26, 16, 2), shell(), s * 17, 24, 0)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]: stud(Vector3(sx * 21, 6, sz * 26) * S, 2.0, n)


	## Los railes van hacia +Z desde la culata.
	func _build_gun(n: Node3D) -> void:
		var blue := f.metal(Color(0.30, 0.36, 0.56), 0.30, 0.4, 0.85)
		put(n, f.box(34, 20, 34, 5), shell(), 0, 0, -14)
		put(n, f.box(24, 24, 20, 4), blue, 0, 0, -16)
		put(n, f.box(16, 25, 3, 0.6), f.slot(1), 0, 0, -10, Basis.IDENTITY, false)
		put(n, f.box(16, 25, 3, 0.6), f.slot(1), 0, 0, -20, Basis.IDENTITY, false)
		# Condensadores detras.
		for sx: float in [-1.0, 1.0]:
			for k in 2:
				f.add(f.tube(4.6, 4.6, 24, 18), chrome(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(sx * (6 + k * 9.4), 3, -40) * S), n)
				f.add(f.ring(4.8, 0.7, 20), f.slot(0), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(sx * (6 + k * 9.4), 3, -34) * S), n, false)
				f.add(f.ring(4.8, 0.7, 20), f.slot(0), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(sx * (6 + k * 9.4), 3, -46) * S), n, false)
			var rail := PackedVector2Array([Vector2(sx * 6, 2), Vector2(sx * 15, 2), Vector2(sx * 15, LONG - 26), Vector2(sx * 11, LONG), Vector2(sx * 6, LONG)])
			f.add(f.prism(rail, -5, 5, 1.6, true), blue, Transform3D.IDENTITY, n)
			f.add(f.prism(PackedVector2Array([Vector2(sx * 5.2, 4), Vector2(sx * 6.6, 4), Vector2(sx * 6.6, LONG + 1), Vector2(sx * 5.2, LONG + 1)]), -4.2, 4.2, 0.3, true), f.slot(0), Transform3D.IDENTITY, n, false)
			f.add(f.prism(PackedVector2Array([Vector2(sx * 9, 8), Vector2(sx * 11, 8), Vector2(sx * 11, LONG - 22), Vector2(sx * 9, LONG - 22)]), -5.8, 5.8, 0.3, true), f.slot(0), Transform3D.IDENTITY, n, false)
			for k in 5:
				put(n, f.box(9, 15, 7, 1.8), shell(), sx * 13.5, 0, 18 + k * 15)
				put(n, f.box(4, 16, 2, 0.4), f.slot(1), sx * 13.5, 0, 18 + k * 15, Basis.IDENTITY, false)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.5, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.04, 0.34, 0.5) * (1.0 - smoothstep(1.22, 1.52, t)) * left
		var load := smoothstep(0.34, 0.70, t) * (1.0 - smoothstep(SHOT, SHOT + 0.10, t)) * left
		var kick := swell(t, SHOT, SHOT + 0.03, SHOT + 0.06, SHOT + 0.40)
		_base.transform = Transform3D(_ahead(), spot(0, 0, lerpf(-40, 0, up)))
		_base.visible = up > 0.02
		var pivot := spot(0, 0, lerpf(-34, 38, up))
		var goal := _end + Vector3(0, 6 if _end.y <= 0.0 else 0, 0) * S
		var aim := _aimed(pivot, goal)
		_gun.transform = Transform3D(aim.scaled_local(Vector3(1.05, 1.05, lerpf(0.4, 1.0, smoothstep(0.16, 0.40, t)))), pivot - aim.z * 17 * kick * S)
		_gun.visible = up > 0.02
		var at_ := func(x: float, y: float, z: float) -> Vector3: return _gun.transform * (Vector3(x, y, z) * S)
		for i in 6:
			var u := fposmod(now * 1.9 + i / 6.0, 1.0)
			tune(_arcs[i], {"a": at_.call(-6, 3, 10 + u * (LONG - 14)) / S, "b": at_.call(6, 3, 14 + u * (LONG - 14)) / S, "t": now + i, "power": (0.5 + 1.2 * load) * smoothstep(0.34, 0.46, t) * up * (1.0 - smoothstep(0.9, 1.1, t))})
		_slug.transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(load, 0.01)), at_.call(0, 0, lerpf(6, 20, load)))
		_slug.visible = load > 0.05
		var muzzle: Vector3 = at_.call(0, 0, LONG)
		var fire := swell(t, SHOT, SHOT + 0.02, 0.86, 1.06) * left
		for k in 3:
			stretch(_beam[k], at_.call(0, 0, 14), goal)
			Forge.dial(_beam[k], [0.34, 0.8, 1.7][k] * fire)
		var span := Forge.span(muzzle, goal)
		var far := (goal - muzzle).length() / S
		for c: Array in _coils:
			c[0].transform = Transform3D(span.basis * Basis(Vector3.UP, c[1].get_instance_id() * 0.0 + c[2] * TAU + now * 6.0), muzzle)
			var wide := lerpf(5, 15, smoothstep(SHOT, 1.1, t))
			tune(c[1], {"shape": Vector4(wide * 0.6, wide, 0, far), "power": 1.5 * swell(t, SHOT, SHOT + 0.03, 0.92, 1.16) * left})
			c[1].visible = t > SHOT and t < 1.2
		for i in 3:
			var u := clampf((t - SHOT - 0.02 * i) / 0.30, 0.0, 1.0)
			_hoops[i].transform = Transform3D(span.basis.scaled_local(Vector3.ONE * lerpf(0.5, 1.9 - 0.3 * i, sqrt(u))), muzzle.lerp(goal, 0.06 + 0.26 * i))
			Forge.dial(_hoops[i], 1.5 * (1.0 - u) * left if u > 0.0 else 0.0)
		_flash.position = muzzle
		Forge.dial(_flash, (0.16 * load + 0.55 * swell(t, SHOT, SHOT + 0.02, SHOT + 0.05, SHOT + 0.2)) * left)
		Forge.dial(_boom, 0.42 * swell(t, HIT - 0.02, HIT, 0.84, 1.1) * _alive())
		for i in 7:
			var a := i * 0.9 + floorf(now * 9.0 + i * 0.4) * 1.7
			var r := 44.0 if _end.y <= 0.0 else 30.0
			tune(_claws[i], {"a": (_end + Vector3(0, 6, 0) * S) / S, "b": (_end + Vector3(cos(a) * r, 3 + 10 * (i % 3), sin(a) * r * 1.1) * S) / S, "t": now + i, "power": 1.3 * swell(t, HIT, HIT + 0.03, 1.0, 1.22) * _alive()})
		tune(_spark, {"t": t - HIT})
		_muzzle.position = muzzle
		tune(_muzzle, {"t": t - SHOT})
		_steam.position = at_.call(0, 8, -14)
		tune(_steam, {"t": t - SHOT - 0.05})
		_ripple(_wave, (t - HIT) / 0.36, 0.4, 2.1, 1.5)
		_leds.set_shader_parameter("power", 0.4 + 1.5 * load + 0.9 * fire)
		_hot.set_shader_parameter("power", 0.4 + 1.8 * load)
		if not _parts.is_empty(): _scatter(t - HIT - BREAKS if struck else -1.0, 44.0, 26.0)
		_shine.light_energy = 0.36 * swell(t, HIT - 0.01, HIT + 0.01, 0.95, 1.25) * _alive()
		_white.light_energy = 1.2 * up


## Tormenta: su carta carga el cielo con un rayo, un nubarron se cierra sobre el rival y le caen tres rayos.
class Storm extends Base.Tool:
	const HIT := 0.67
	const ENDS := 1.9
	const BREAKS := 0.24
	const STRIKES := [0.67, 0.78, 0.90]
	const PUFFS := 17
	var _puffs := []
	var _rods := []
	var _bolts := []
	var _crawl := []
	var _seed: Array = []
	var _haze: MultiMeshInstance3D
	var _rain: MultiMeshInstance3D
	var _inner := []
	var _burns := []
	var _halo: MeshInstance3D
	var _leds: ShaderMaterial
	var _spark: MultiMeshInstance3D
	var _wave := []
	var _bits: MultiMeshInstance3D
	var _smoke: MultiMeshInstance3D
	var _lamp: OmniLight3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.46, 0.66, 1.0)))
		_leds = f.lamp_paint(tone.lerp(Color.WHITE, 0.3), 1.0)
		for i in PUFFS:
			var puff := fireball(10, i * 3.1)
			var seed_: float = (puff.material_override as ShaderMaterial).get_shader_parameter("seed")
			puff.material_override = f.paint(FIRE.replace("vec3 c = mix(vec3(0.035, 0.03, 0.035), vec3(0.75, 0.07, 0.01)", "hot += 0.10 * way.y; vec3 c = mix(mix(vec3(0.020, 0.024, 0.038), vec3(0.17, 0.19, 0.25), clamp(0.5 + 0.55 * way.y + 0.7 * (n - 0.5), 0.0, 1.0)), vec3(0.16, 0.22, 0.42)") \
				.replace("vec3(1.7, 0.50, 0.05)", "vec3(0.42, 0.62, 1.25)").replace("vec3(2.4, 1.7, 0.8)", "vec3(1.5, 1.8, 2.4)"), {"seed": seed_})
			var a := i * 2.39996
			var r := 47.0 * sqrt((i + 0.4) / PUFFS)
			_puffs.append([puff, Vector3(cos(a) * r * 1.30, 6.0 * sin(i * 1.7) - 0.10 * r, sin(a) * r * 0.58), 20.0 - 0.17 * r + 3.0 * sin(i * 2.3)])
		# Cuatro pararrayos alrededor de la carta del rival: guian los rayos.
		if lift <= 0.0:
			for q: Vector2 in [Vector2(-37, -45), Vector2(37, -45), Vector2(-37, 45), Vector2(37, 45)]:
				_rods.append([f.model(["k33 rod"], _build_rod, Transform3D.IDENTITY, null, [_leds]), Forge.place(goal.x + q.x, goal.y + q.y)])
		for k in 3:
			var set_ := []
			for j in 4: set_.append(bolt(Vector3.ZERO, Vector3.UP, [9.0, 13.0, 17.0, 15.0][j], [5.4, 3.0, 2.0, 2.0][j], tone.lerp(Color.WHITE, 0.55 if j == 0 else 0.25)))
			_bolts.append(set_)
			_burns.append(sparks(80, Vector3.ZERO, {"until": 0.05, "life": 0.45, "reach": 110.0, "spread": 1.2, "tone": tone.lerp(Color.WHITE, 0.2), "power": 1.0}))
			_wave.append(f.add(f.ring(30, 1.5), f.ray_paint(tone.lerp(Color.WHITE, 0.45)), Transform3D.IDENTITY, null, false))
		for j in 3: _seed.append(bolt(Vector3.ZERO, Vector3.UP, [8.0, 12.0, 15.0][j], [4.4, 2.6, 2.0][j], tone.lerp(Color.WHITE, 0.4)))
		for j in 8: _crawl.append(bolt(Vector3.ZERO, Vector3.UP, 5.0, 1.8, tone.lerp(Color.WHITE, 0.2)))
		for j in 5: _inner.append(f.halo(Vector3.ZERO, 74, tone.lerp(Color.WHITE, 0.2), 0.0))
		_haze = smoke(46, Vector3.ZERO, {"tone": Color(0.16, 0.19, 0.28), "loops": true, "until": 99.0, "ring": 50.0, "life": 1.1, "climb": -10.0, "drift": 20.0, "size": 46.0, "power": 0.0})
		_rain = _swarm(f.box(0.35, 9.0, 0.35), 90, f.paint(RAIN, {"tone": tone.lerp(Color.WHITE, 0.4)}), [Color.WHITE], [], null, _end)
		_halo = f.halo(_end + Vector3(0, 10, 0) * S, 210, tone, 0.0)
		_bits = _chunks(f.box(5.4, 4.6, 4.6, 1.1), 60, {"size": 1.0, "spin": 9.0, "deep": Color(0.06, 0.07, 0.10), "bright": Color(0.46, 0.50, 0.58)})
		_smoke = smoke(44, _end + Vector3(0, 6, 0) * S, {"tone": Color(0.30, 0.32, 0.38), "ring": 24.0, "until": 0.4, "life": 0.9, "climb": 40.0, "drift": 26.0, "size": 34.0, "power": 0.26})
		_spark = sparks(120, _end + Vector3(0, 8, 0) * S, {"until": 0.08, "life": 0.6, "reach": 160.0, "spread": 1.2, "tone": tone.lerp(Color.WHITE, 0.2), "power": 1.1})
		_lamp = f.lamp(_end + Vector3(0, 70, 0) * S, tone.lerp(Color.WHITE, 0.4), 0.0, 3.4)


	const RAIN := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tone : source_color;
uniform float t = 0.0;
uniform float power = 0.0;
varying float fade;
void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	float u = fract(t * (1.9 + 0.8 * r.x) + r.y);
	float a = r.z * 6.2832; float far = 0.50 * sqrt(r.w);
	VERTEX += vec3(cos(a) * far * 1.1, 0.95 * (1.0 - u), sin(a) * far * 0.95);
	fade = smoothstep(0.0, 0.12, u) * smoothstep(1.0, 0.92, u);
}
void fragment() { ALBEDO = tone * 0.38 * fade * power; ALPHA = 0.0; }
"""


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.7, 2.0], [1.7, -3.0], [2.7, 1.0]])


	func _build_rod(n: Node3D) -> void:
		f.add(f.tube(6.6, 5.0, 5, 8), steel(), Transform3D(Basis.IDENTITY, Vector3(0, 2.5, 0) * S), n)
		f.add(f.tube(2.6, 1.8, 26, 12), dark(), Transform3D(Basis.IDENTITY, Vector3(0, 17, 0) * S), n)
		for k in 4: f.add(f.ring(4.6 - k * 0.6, 0.9, 20), chrome() if k % 2 == 0 else f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 9 + k * 5, 0) * S), n, k % 2 == 0)
		f.add(ball(4.0, 18), chrome(), Transform3D(Basis.IDENTITY, Vector3(0, 32, 0) * S), n)
		f.add(f.tube(1.0, 0.1, 9, 8), chrome(), Transform3D(Basis.IDENTITY, Vector3(0, 39, 0) * S), n)


	func pose(t: float) -> void:
		var left := _left()
		power(1.15 * swell(t, 0.0, 0.3, 1.45, ENDS) * _alive())
		_opening(t)
		var ground := 1.0 if _end.y <= 0.0 else 0.0
		var born := smoothstep(0.14, 0.50, t)
		var away := smoothstep(1.12, 1.50, t)
		var show_ := (left if t < HIT else _alive())
		var middle := _path(lerpf(0.55, 1.0, smoothstep(0.14, 0.46, t)), 142) + Vector3(0, _end.y, 0)
		var flash := 0.0
		for s: float in STRIKES: flash = maxf(flash, swell(t, s - 0.05, s - 0.01, s + 0.03, s + 0.10))
		var flick := 0.5 + 0.5 * sin(now * 47.0) * sin(now * 31.0)
		for i in PUFFS:
			var one: Array = _puffs[i]
			var there: Vector3 = one[1]
			var k := smoothstep(0.12 + 0.008 * i, 0.36 + 0.008 * i, t)
			var swirl := Basis(Vector3.UP, 0.5 * sin(now * 0.9) + 2.2 * (1.0 - k))
			one[0].position = middle + swirl * (there * lerpf(1.7, 1.0, k) * (1.0 + 0.7 * away)) * S
			one[0].scale = Vector3.ONE * float(one[2]) * maxf(k * (1.0 - 0.75 * away) * show_, 0.01)
			one[0].visible = k * show_ > 0.03 and away < 0.98
			var lit := flash * (0.55 + 0.45 * sin(i * 5.1)) + 0.22 * flick * float(i % 4 == int(now * 9.0) % 4) * born
			tune(one[0], {"age": clampf(0.80 - 0.23 * lit + 0.17 * away, 0.0, 0.98)})
		_haze.position = middle
		tune(_haze, {"t": now, "power": 0.62 * born * (1.0 - away) * show_})
		tune(_rain, {"t": now, "power": swell(t, 0.40, 0.56, 1.05, 1.3) * show_ * ground})
		for i in 5:
			var a := i * 2.4 + floorf(now * 11.0) * 1.7
			_inner[i].position = middle + Vector3(cos(a) * 30, -8, sin(a) * 26) * S
			Forge.dial(_inner[i], (0.10 * flick * born + 0.22 * flash) * (1.0 - away) * show_ * float((i + int(now * 13.0)) % 2 == 0))
		for i in _rods.size():
			var up := land(t, 0.30 + 0.025 * i, 0.50 + 0.025 * i, 0.7) * (1.0 - smoothstep(1.16, 1.42, t)) * show_
			_rods[i][0].transform = Transform3D(Basis.IDENTITY, _rods[i][1] + Vector3(0, -44.0 * (1.0 - up), 0) * S)
			_rods[i][0].visible = up > 0.02
		# De su carta al cielo.
		var spout := swell(t, 0.10, 0.15, 0.36, 0.50) * left
		for j in 3: tune(_seed[j], {"a": spot(sin(j * 2.0) * 8, cos(j * 2.0) * 8, 2) / S, "b": (middle + Vector3(sin(now * 9.0 + j) * 16, -6, cos(now * 7.0 + j) * 12) * S) / S, "t": now + j * 0.7, "power": [1.7, 1.0, 0.8][j] * spout * (0.75 + 0.25 * sin(now * 70.0 + j))})
		# Los tres rayos.
		var marks := [Vector3(-9, 0, 12), Vector3(11, 0, -10), Vector3(0, 0, 0)]
		for k in 3:
			var s: float = STRIKES[k]
			var on := swell(t, s - 0.02, s, s + 0.06, s + 0.14) * (left if k == 0 else (_alive() if struck and not held else 0.0))
			var hit: Vector3 = _end + (marks[k] * ground + Vector3(0, 1, 0)) * S
			var from := middle + Vector3([-16, 18, 0][k], -4, [6, -4, 2][k]) * S
			for j in 4:
				var to := hit
				if j >= 2:   # ramas: a los pararrayos
					to = hit + Vector3([-30, 34][j - 2], 0, [26, -30][j - 2]) * S if _rods.is_empty() else (_rods[(k + j) % 4][1] as Vector3) + Vector3(0, 40, 0) * S
				tune(_bolts[k][j], {"a": from / S, "b": to / S, "t": now * 0.6 + k + j * 0.37, "power": [2.6, 1.5, 1.0, 1.0][j] * on})
			_burns[k].position = hit + Vector3(0, 3, 0) * S
			tune(_burns[k], {"t": t - s if (left > 0.5 if k == 0 else struck) else -1.0})
			_ripple(_wave[k], (t - s) / 0.30, 0.4, 1.5 + 0.5 * k, 1.2 + 0.3 * k)
		for j in 8:
			var a := j * TAU / 8 + floorf(now * 15.0) * 0.9
			var r := 34.0 + 20.0 * sin(j * 3.0 + floorf(now * 15.0))
			tune(_crawl[j], {"a": Vector3(_end.x / S + cos(a) * 9, 3, _end.z / S + sin(a) * 12), "b": Vector3(_end.x / S + cos(a) * r, 2.4, _end.z / S + sin(a) * r * 1.15), "t": now + j, "power": 0.8 * swell(t, HIT, HIT + 0.02, 1.02, 1.2) * _alive() * ground * float((j + int(now * 20.0)) % 3 != 0)})
		var last := t - HIT - BREAKS
		tune(_bits, {"t": last})
		tune(_spark, {"t": last})
		tune(_smoke, {"t": t - HIT})
		Forge.dial(_halo, 0.18 * flash * show_)
		if not _parts.is_empty(): _scorched(last if struck else -1.0)
		_leds.set_shader_parameter("power", 0.6 + 1.6 * flash)
		_lamp.light_energy = 0.34 * flash * show_
		_shine.light_energy = 0.16 * flash * show_
		_white.light_energy = 0.55 * swell(t, 0.1, 0.4, 1.2, 1.5)


	func _scorched(age: float) -> void:
		_scatter(age, 52.0, 44.0)
