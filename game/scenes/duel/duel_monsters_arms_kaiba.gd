extends RefCounted
## Armas de los monstruos de Kaiba (Pen de Kaiba, K23): el cepo, la sierra, los tres revolveres, el cañon de
## railes y la bomba de tiempo.
## El taller comun es duel_machine_kit_kaiba.gd; quien les da la hora, duel_monster_machines_kaiba.gd.
## Todas se montan como si trabajaran para el jugador de abajo: las del rival son las mismas, giradas.

const Kit := preload("res://scenes/duel/duel_machine_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Digital := preload("res://scenes/duel/duel_digital.gd")
const S := Forge.S


## Cepo hidraulico (Man-Eater Bug, Dream Clown, Dragon Seeker): dos mandibulas de acero salen de los
## lados de la casilla, se cierran de golpe y parten la carta. Se monta girado como este la carta.
class Jaws extends Kit:
	const HOLD := 0.50                 # abierto; espera a que el motor destruya
	const FREE := 1.44
	const ENDS := 1.85
	const R := Vector2(44, 47)
	var _jaws := []
	var _halves := []
	var _paint: ShaderMaterial
	var _bits: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _dust: MultiMeshInstance3D
	var _leds: ShaderMaterial
	var _pistons := []
	var _mark: MeshInstance3D
	var _lamp: OmniLight3D
	var _flash: MeshInstance3D
	var _bed: Node3D


	func _init(forge: Forge, place: Vector2) -> void:
		super(forge, place, Color(0.55, 1.0, 0.22))
		_leds = f.lamp_paint(tone, 1.4)
		_bed = f.model(["k23 bed"], _build_bed, Transform3D(Basis.IDENTITY, spot()), null, [_leds])
		for s: float in [-1.0, 1.0]: _jaws.append(f.model(["k23 jaw"], _build_jaw, Transform3D.IDENTITY, null, [_leds]))
		for i in 4: _pistons.append([strut(2.5, dark()), strut(1.5, chrome())])
		_mark = outline(place, tone)
		_spark = sparks(170, spot(0, 0, 34), {"tone": AMBER, "until": 0.08, "life": 0.55, "reach": 120.0, "spread": 1.0, "wide": 0.55})
		_dust = smoke(30, spot(0, 0, 2), {"tone": Color(0.42, 0.44, 0.52), "ring": 26.0, "until": 0.12, "life": 0.7, "climb": 12.0, "drift": 40.0, "size": 24.0, "power": 0.3})
		_flash = f.halo(spot(0, 0, 36), 120, Color(1.0, 0.85, 0.5), 0.0)
		_lamp = f.lamp(spot(0, 0, 60), tone, 0.0, 1.6)


	## La carta que cae en la trampa.
	func take(texture: Texture2D, tomb: Vector2) -> void:
		_paint = f.paint(SLICE, {"art": texture, "cuts": PackedVector3Array([Vector3(1, 0, 0), Vector3(1, 0, 999), Vector3(1, 0, 999)]), "dim": f.shade()})
		for s: float in [-1.0, 1.0]:
			var hub := f.hub(spot())
			# Media carta; el roto del centro va en zigzag.
			var pts := PackedVector2Array([Vector2(25 * s, -36)])
			for k in 13: pts.append(Vector2((1.8 if k % 2 == 0 else -1.8), -36 + k * 6.0))
			pts.append(Vector2(25 * s, 36))
			piece(pts, _paint, hub)
			_halves.append(hub)
		_bits = shred(texture, at, 0.0, tomb, {"melt": 0.40, "trip": 0.75, "arch": 44.0})


	func _build_bed(n: Node3D) -> void:
		for s: float in [-1.0, 1.0]:
			# Bisagras en los dos extremos del eje.
			put(n, f.box(34, 8, 13, 3), shell(), 0, 3, s * 54)
			put(n, f.box(12, 11, 9, 2), dark(), 0, 6, s * 54)
			f.rod(Vector3(-15, 7, s * 54) * S, Vector3(15, 7, s * 54) * S, 3.0, chrome(), n)
			put(n, f.box(8, 1.0, 3, 0.4), f.slot(0), 0, 11.8, s * 54, Basis.IDENTITY, false)
			for x: float in [-13.0, 13.0]: stud(Vector3(x, 7, s * 58) * S, 1.5, n)


	func _build_jaw(n: Node3D) -> void:
		# Plana hacia +X, con el eje en Z. Arco de acero con dientes que miran a +Y.
		var many := 14
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in many + 1:
			var a := lerpf(-PI / 2, PI / 2, i / float(many))
			outer.append(Vector2(cos(a) * (R.x + 5.5) + 1.0, sin(a) * (R.y + 5.5)))
			inner.append(Vector2(cos(a) * (R.x - 3.5) + 1.0, sin(a) * (R.y - 3.5)))
		var ring := outer.duplicate()
		var back := inner.duplicate()
		back.reverse()
		ring.append_array(back)
		f.add(f.prism(ring, -3.4, 3.4, 1.2, true), steel(), Transform3D.IDENTITY, n)
		for i in many:
			var a := lerpf(-PI / 2, PI / 2, (i + 0.5) / many)
			var mid := Vector3(cos(a) * (R.x + 1.0) + 1.0, 0, sin(a) * (R.y + 1.0))
			var turn := Basis(Vector3.UP, -a)
			if i % 2 == 0: put(n, f.box(7.5, 8.4, 7.6, 1.2), shell(), mid.x + cos(a) * 2.6, 0, mid.z + sin(a) * 2.6, turn)
			# Diente: piramide de cuatro caras.
			var tooth := CylinderMesh.new()
			tooth.bottom_radius = 5.0 * S
			tooth.top_radius = 0.25 * S
			tooth.height = 17.0 * S
			tooth.radial_segments = 4
			tooth.rings = 1
			f.add(tooth, chrome(), Transform3D(turn * Basis(Vector3.UP, PI / 4), (mid + Vector3(-cos(a) * 1.5, 11, -sin(a) * 1.5)) * S), n)
		for i in range(1, many, 2):
			var a := lerpf(-PI / 2, PI / 2, (i + 0.5) / many)
			put(n, f.box(1.2, 2.6, 5.0, 0.3), f.slot(0), cos(a) * (R.x + 6.4) + 1.0, 0, sin(a) * (R.y + 6.4), Basis(Vector3.UP, -a), false)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.18, 1.55, 1.85))
		var up := land(t, 0.04, 0.34, 0.6) * (1.0 - smoothstep(1.45, 1.75, t))
		var cock := smoothstep(0.52, 0.66, t) * 0.12
		var shut := pow(clampf((t - 0.68) / 0.16, 0.0, 1.0), 2.2)
		if t > 0.84: shut = 1.0 - 0.035 * exp(-(t - 0.84) * 14.0) * absf(cos((t - 0.84) * 60.0))
		shut *= 1.0 - smoothstep(1.30, 1.55, t) * 0.5
		var angle := lerpf(0.10 - cock, PI / 2 - 0.10, shut)
		_bed.position = spot(0, 0, lerpf(-16, 0, up))
		_bed.visible = up > 0.01
		for i in 2:
			var s := -1.0 if i == 0 else 1.0
			var b := Basis(Vector3.UP, 0.0 if s > 0 else PI) * Basis(Vector3.BACK, angle)
			_jaws[i].transform = Transform3D(b, spot(s * 1.5, 0, lerpf(-18.0, 7.0, up)))
			_jaws[i].visible = up > 0.01
			for k in 2:
				var z := -54.0 if k == 0 else 54.0
				var a := spot(s * 40, z * 1.06, lerpf(-14, 3, up))
				var c: Vector3 = _jaws[i].transform * (Vector3(22, -2, (z if s > 0 else -z) * 0.86) * S)
				var p: Array = _pistons[i * 2 + k]
				stretch(p[0], a, a.lerp(c, 0.58))
				stretch(p[1], a.lerp(c, 0.5), c)
				for q: MeshInstance3D in p: q.visible = up > 0.05
		tune(_spark, {"t": t - 0.80})
		tune(_dust, {"t": t - 0.79})
		Forge.dial(_mark, 1.8 * swell(t, 0.05, 0.2, 0.75, 0.95))
		_leds.set_shader_parameter("power", 0.9 + 1.5 * swell(t, 0.3, 0.6, 1.2, 1.5))
		Forge.dial(_flash, 1.1 * swell(t, 0.77, 0.81, 0.83, 0.98))
		_lamp.light_energy = 0.07 * up + 0.25 * swell(t, 0.76, 0.82, 0.9, 1.2)
		if _halves.is_empty(): return
		var gone := clampf((t - 1.02) / 0.42, 0.0, 1.0)
		var fold := shut * 1.15
		for i in 2:
			var s := -1.0 if i == 0 else 1.0
			_halves[i].transform = Transform3D(Basis(Vector3.BACK, s * fold), spot(s * 0.8 * fold, 0, 0.6 + 6.0 * fold + 9.0 * smoothstep(0.84, 1.1, t)))
			_halves[i].visible = gone < 1.0
		_paint.set_shader_parameter("along", Vector3(60.0 if t > 0.74 else -50.0, -99, -99))
		_paint.set_shader_parameter("heat", swell(t, 0.74, 0.8, 1.2, 1.5))
		_paint.set_shader_parameter("gone", gone)
		_paint.set_shader_parameter("dim", lerpf(f.shade(), 0.95, smoothstep(0.7, 0.85, t)))
		tune(_bits, {"t": t - 1.02, "from": spot(0, 0, 20) / S})
		_bits.visible = t > 1.02


## Sierra circular (Trap Master, Armed Ninja, Reaper of the Cards, Weather Report, Dragon Piper): se
## abre una ranura en la casilla, sale una hoja dentada y corta la trampa o la magia en dos.
class Saw extends Kit:
	const HOLD := 0.46                 # fuera y girando; espera a que el motor destruya
	const FREE := 1.56
	const ENDS := 1.85
	const RAD := 33.0
	var _blade: Node3D
	var _cart: Node3D
	var _rail: Node3D
	var _halves := []
	var _paint: ShaderMaterial
	var _bits: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _smoke: MultiMeshInstance3D
	var _leds: ShaderMaterial
	var _way := 1.0                    # -1: la carta esta del reves
	var _rim: ShaderMaterial
	var _mark: MeshInstance3D
	var _lamp: OmniLight3D
	var _hot: MeshInstance3D


	func _init(forge: Forge, place: Vector2) -> void:
		super(forge, place, Color(1.0, 0.42, 0.10))
		_leds = f.lamp_paint(tone, 1.6)
		_rim = f.lamp_paint(Color(1.0, 0.45, 0.10), 0.4)
		_rail = f.model(["k23 rail"], _build_rail, Transform3D(Basis.IDENTITY, spot()), null, [_leds])
		_cart = f.model(["k23 cart"], _build_cart, Transform3D.IDENTITY, null, [_leds])
		_blade = f.model(["k23 blade"], _build_blade, Transform3D.IDENTITY, null, [_rim])
		_mark = outline(place, tone)
		_spark = sparks(220, spot(), {"tone": AMBER, "loops": true, "until": 0.46, "life": 0.42, "way": Vector3(-0.55, 0.45, 0.75), "spread": 0.34, "reach": 120.0, "wide": 0.55})
		_smoke = smoke(26, spot(), {"tone": Color(0.42, 0.42, 0.46), "loops": true, "until": 0.5, "life": 0.6, "climb": 30.0, "drift": 16.0, "size": 18.0, "power": 0.22})
		_hot = f.halo(Vector3.ZERO, 60, Color(1.0, 0.7, 0.35), 0.0)
		_lamp = f.lamp(spot(0, 20, 50), tone, 0.0, 1.5)


	func take(texture: Texture2D, roll: float, tomb: Vector2) -> void:
		_way = 1.0 if cos(roll) > 0.0 else -1.0
		_paint = f.paint(SLICE, {"art": texture, "cuts": PackedVector3Array([Vector3(0, -_way, 0), Vector3(1, 0, 999), Vector3(1, 0, 999)]), "dim": f.shade()})
		for s: float in [-1.0, 1.0]:
			var hub := f.hub(spot())
			piece(PackedVector2Array([Vector2(-25, 0), Vector2(25, 0), Vector2(25, 36 * s), Vector2(-25, 36 * s)]), _paint, hub)
			_halves.append(hub)
		_bits = shred(texture, at, roll, tomb, {"melt": 0.40, "trip": 0.75, "arch": 40.0})


	func _build_rail(n: Node3D) -> void:
		put(n, f.box(150, 0.8, 9, 2), rubber(), 0, 0.5, 0)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(154, 3.2, 3.2, 0.8), steel(), 0, 1.4, s * 6.4)
			put(n, f.box(140, 0.8, 0.9, 0.2), f.slot(0), 0, 3.2, s * 6.4, Basis.IDENTITY, false)
			put(n, f.box(15, 8, 25, 3), shell(), s * 80, 3, 0)
			put(n, f.box(5, 1.2, 14, 0.8), hazard(), s * 80, 7.4, 0)
			for z: float in [-9.0, 9.0]: stud(Vector3(s * 85, 6.6, z) * S, 1.4, n)


	func _build_blade(n: Node3D) -> void:
		# En el plano XY, mirando a +Z.
		var pts := []
		var teeth := 26
		for i in teeth:
			var a := i * TAU / teeth
			pts.append([cos(a) * (RAD - 4.6), sin(a) * (RAD - 4.6)])
			pts.append([cos(a + 0.05) * RAD, sin(a + 0.05) * RAD])
			pts.append([cos(a + 0.13) * (RAD - 1.0), sin(a + 0.13) * (RAD - 1.0)])
		put(n, sheet(pts, 1.8, 0.4), chrome(), 0, 0, 0, UPRIGHT)
		var disc := Basis(Vector3.RIGHT, PI / 2)
		f.add(f.ring(RAD - 5.6, 0.7, 64), f.slot(0), Transform3D(disc, Vector3(0, 0, 0.9) * S), n, false)
		f.add(f.tube(17, 17, 2.8, 40), steel(), Transform3D(disc, Vector3.ZERO), n)
		for i in 6:
			var a := i * TAU / 6
			put(n, f.box(4.0, 2.6, 7.5, 1.6), black(), cos(a) * 21.6, sin(a) * 21.6, 0, Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, 0.5))
			stud(Vector3(cos(a + 0.5) * 11.5, sin(a + 0.5) * 11.5, 1.6) * S, 1.6, n)
		f.add(f.tube(7.5, 6.5, 6, 26), shell(), Transform3D(disc, Vector3(0, 0, 2) * S), n)
		f.add(f.tube(3.0, 3.0, 8.4, 18), dark(), Transform3D(disc, Vector3(0, 0, 2) * S), n)


	func _build_cart(n: Node3D) -> void:
		# Brazo y carenado detras de la hoja.
		var guard := []
		for i in 17: guard.append([cos(PI * 0.06 + i * PI * 0.88 / 16) * (RAD + 5), sin(PI * 0.06 + i * PI * 0.88 / 16) * (RAD + 5)])
		for i in 17: guard.append([cos(PI * 0.94 - i * PI * 0.88 / 16) * (RAD - 9), sin(PI * 0.94 - i * PI * 0.88 / 16) * (RAD - 9)])
		put(n, sheet(guard, 8, 1.6), shell(), 0, 0, -7.0, UPRIGHT)
		for i in 5:
			var a := PI * (0.18 + i * 0.16)
			put(n, f.box(6.5, 1.4, 3.0, 0.6), hazard() if i % 2 == 0 else black(), cos(a) * (RAD - 2), sin(a) * (RAD - 2), -2.6, Basis(Vector3.BACK, a - PI / 2) * Basis(Vector3.RIGHT, PI / 2))
		put(n, f.box(22, 14, 16, 4), dark(), 0, 0, -16)
		f.add(f.tube(9, 9, 16, 26), steel(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0, -10) * S), n)
		put(n, f.box(10, 1.2, 4, 0.8), f.slot(0), 0, 7.4, -17, Basis.IDENTITY, false)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.18, 1.55, 1.85))
		var up := land(t, 0.02, 0.24, 0.4) * (1.0 - smoothstep(1.5, 1.8, t))
		_rail.position = spot(0, 0, lerpf(-9, 0, up))
		_rail.visible = up > 0.01
		var out := land(t, 0.22, 0.46, 0.8) * (1.0 - smoothstep(1.12, 1.36, t))
		var go := smoothstep(0.50, 1.04, t)
		var x := lerpf(-62.0, 62.0, go)
		var lean := Basis(Vector3.RIGHT, -0.62)
		var at_ := spot(x, 1, lerpf(-RAD - 10, 13.0, out))
		_blade.transform = Transform3D(lean * Basis(Vector3.BACK, -t * 34.0), at_)
		_cart.transform = Transform3D(lean, at_)
		_blade.visible = out > 0.02
		_cart.visible = out > 0.02
		var bite := swell(x, -31, -25, 22, 30) if t < 1.1 else 0.0
		_rim.set_shader_parameter("power", 0.5 + 1.8 * bite)
		_spark.position = at_ + Vector3(0, -10, 14) * S
		tune(_spark, {"t": t - 0.62 if t > 0.62 and t < 1.15 else -1.0})
		_smoke.position = at_
		tune(_smoke, {"t": t - 0.62})
		_hot.position = spot(x, 6, 6)
		Forge.dial(_hot, 1.0 * bite)
		Forge.dial(_mark, 1.8 * swell(t, 0.02, 0.16, 1.1, 1.3))
		_lamp.light_energy = 0.12 * up + 0.32 * bite
		if _halves.is_empty(): return
		var gone := clampf((t - 1.14) / 0.42, 0.0, 1.0)
		var loose := smoothstep(0.92, 1.22, t)
		for i in 2:
			var s := (-1.0 if i == 0 else 1.0) * _way
			_halves[i].transform = Transform3D(Basis(Vector3.RIGHT, s * 0.34 * loose) * Basis(Vector3.UP, (0.0 if _way > 0.0 else PI) - s * 0.07 * loose), spot(-2.0 * s * loose, s * 11.0 * loose, 0.7 + 13.0 * loose))
			_halves[i].visible = gone < 1.0
		_paint.set_shader_parameter("along", Vector3(x if t < 1.1 else 80.0, -99, -99))
		_paint.set_shader_parameter("heat", swell(t, 0.5, 0.56, 1.25, 1.6))
		_paint.set_shader_parameter("gone", gone)
		_paint.set_shader_parameter("dim", lerpf(f.shade(), 0.95, smoothstep(0.45, 0.6, t)))
		tune(_bits, {"t": t - 1.14})
		_bits.visible = t > 1.14


## Barrel Dragon: tres revolveres de acero suben sobre la carta. Cada moneda enciende un cañon en
## verde o en rojo; con dos verdes, disparan a la vez los que acertaron. Si no, se guardan.
class Revolver extends Kit:
	const HOLD := 0.50                 # apunta; espera a las monedas
	const TOLD := 1.20                 # ya se sabe el resultado
	const AIMED := 1.34                # espera a que el motor destruya
	const FREE := 1.72
	const ENDS := 2.3
	var _guns := []
	var _drums := []
	var _lights := []
	var _mount: Node3D
	var _leds: ShaderMaterial
	var _goal: Vector2
	var _card: MeshInstance3D            # solo si disparan
	var _luck := [false, false, false]
	var _known := false
	var _bits: MultiMeshInstance3D
	var _flash := []
	var _tracer := []
	var _fire := []
	var _spark: MultiMeshInstance3D
	var _smoke: MultiMeshInstance3D
	var _lamp: OmniLight3D
	var _mark: MeshInstance3D
	var _aim := []
	var turn := 0.0                    # los tres girados a la vez hacia un lado, como una torreta
	const SEATS := [Vector3(-31, 30, 4), Vector3(0, 50, -6), Vector3(31, 30, 4)]


	func _init(forge: Forge, place: Vector2, goal: Vector2) -> void:
		super(forge, place, Color(1.0, 0.30, 0.14))
		_goal = goal
		_leds = f.lamp_paint(tone, 1.3)
		_mount = f.model(["k23 mount"], _build_mount, Transform3D.IDENTITY, null, [_leds])
		for i in 3:
			var l := f.lamp_paint(tone, 0.3)
			_lights.append(l)
			var g := f.model(["k23 gun"], _build_gun, Transform3D.IDENTITY, null, [l])
			_guns.append(g)
			_drums.append(f.model(["k23 cylinder"], _build_drum, Transform3D(Basis.IDENTITY, Vector3(0, -1, 17) * S), g, [l]))
			_flash.append(f.halo(Vector3.ZERO, 74, Color(1.0, 0.75, 0.35), 0.0))
			_tracer.append(laser(1.6, Color(1.0, 0.8, 0.45)))
			_aim.append(laser(0.35, Color(1.0, 0.15, 0.1)))
		for i in 5: _fire.append(fireball(17.0 + 4.0 * (i % 3), i * 3.1))
		_spark = sparks(200, Forge.place(goal.x, goal.y, 6), {"tone": AMBER, "until": 0.08, "life": 0.6, "reach": 130.0, "spread": 0.9, "wide": 0.6})
		_smoke = smoke(36, spot(0, -56, 36), {"tone": Color(0.5, 0.5, 0.55), "until": 0.25, "life": 0.9, "ring": 22.0, "climb": 26.0, "drift": 22.0, "size": 26.0, "power": 0.3})
		_mark = outline(goal, RED)
		_lamp = f.lamp(spot(0, -50, 60), Color(1.0, 0.6, 0.3), 0.0, 1.8)


	func tell(luck: Array) -> void:
		_luck = luck
		_known = true


	func take(texture: Texture2D, roll: float, tomb: Vector2) -> void:
		_card = lie(texture, _goal, roll)
		_bits = shred(texture, _goal, roll, tomb, {"melt": 0.3, "trip": 0.8, "arch": 60.0})


	func _build_mount(n: Node3D) -> void:
		f.add(f.frame(Forge.octagon(40, 50, 12), Forge.octagon(30, 41, 8), 0, 7, 2.2), shell(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(36.6, 46.6, 11), Forge.octagon(35.2, 45.2, 10.6), 6, 8.2, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(9, 26, 20, 3), dark(), s * 37, 14, 14)
			put(n, f.box(11, 6, 24, 3), hazard(), s * 37, 8, 14)
			f.rod(Vector3(s * 36, 24, 14) * S, Vector3(s * 8, 44, 10) * S, 3.4, steel(), n)
			f.rod(Vector3(s * 37, 10, 34) * S, Vector3(s * 32, 24, 20) * S, 2.4, chrome(), n)


	func _build_gun(n: Node3D) -> void:
		# Apunta a -Z. Origen en la recamara.
		var bar := Basis(Vector3.RIGHT, PI / 2)
		f.add(f.tube(7.6, 7.0, 62, 30), chrome(), Transform3D(bar, Vector3(0, 0, -34) * S), n)
		put(n, f.box(9, 6, 58, 2.0), steel(), 0, 7.6, -32)
		put(n, f.box(3.0, 1.6, 50, 0.6), f.slot(0), 0, 11.0, -31, Basis.IDENTITY, false)
		for k in 5: put(n, f.box(10.4, 2.4, 3.6, 0.6), black(), 0, 9.6, -12 - k * 10)
		f.add(f.tube(9.6, 9.6, 9, 30), dark(), Transform3D(bar, Vector3(0, 0, -63) * S), n)
		f.add(f.ring(7.8, 1.6, 36), shell(), Transform3D(bar, Vector3(0, 0, -67) * S), n)
		f.add(f.tube(5.4, 5.4, 1.2, 24), rubber(), Transform3D(bar, Vector3(0, 0, -67.8) * S), n, false)
		put(n, f.box(3, 7, 5, 1), hazard(), 0, 12, -62)
		# Armazon alrededor del tambor.
		for s: float in [-1.0, 1.0]: put(n, f.box(4.4, 13, 34, 1.4), shell(), s * 15.4, -1, 17)
		put(n, f.box(34, 16, 6, 3), shell(), 0, 0, -1)
		put(n, f.box(34, 18, 9, 4), shell(), 0, 0, 36)
		put(n, f.box(12, 3.4, 12, 2.6), f.slot(0), 0, 9.4, 37, Basis.IDENTITY, false)
		put(n, f.box(16, 3.0, 16, 3), dark(), 0, 8.4, 37)
		put(n, sheet([[-2, 0], [3, 0], [6, 9], [2.4, 10]], 5, 0.8), chrome(), 0, 7, 44, Basis(Vector3.UP, -PI / 2) * UPRIGHT)


	func _build_drum(n: Node3D) -> void:
		var star := PackedVector2Array()
		for i in 36:
			var a := i * TAU / 36
			star.append(Vector2.from_angle(a) * (13.4 - 2.8 * pow(maxf(cos(a * 6.0), 0.0), 2.0)))
		f.add(f.prism(star, -13, 13, 1.6, true), steel(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), n)
		for i in 6:
			var a := (i + 0.5) * TAU / 6
			put(n, f.box(1.6, 0.8, 15, 0.4), f.slot(0), cos(a) * 13.1, sin(a) * 13.1, 0, Basis(Vector3.BACK, a - PI / 2), false)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 2.0, 2.3))
		var up := land(t, 0.02, 0.36, 0.5) * (1.0 - smoothstep(1.9, 2.2, t))
		_mount.position = spot(0, 0, lerpf(-34, 0, up))
		_mount.visible = up > 0.01
		var fire := t - 1.36 if _card != null else -1.0
		var target := Forge.place(_goal.x, _goal.y, 4)
		for i in 3:
			var told := _known and t > 0.52 + i * 0.22
			var luck: bool = _luck[i]
			var paint_: ShaderMaterial = _lights[i]
			paint_.set_shader_parameter("tone", (Color(0.2, 1.0, 0.35) if luck else RED) if told else Color(1.0, 0.62, 0.2))
			paint_.set_shader_parameter("power", 1.7 if told else 0.5 + 0.4 * sin(t * 40))
			var sight := 0.9 * swell(t, 0.40, 0.5, 1.30, 1.36) if (not told or luck) else 0.0
			place_gun(i, up, fire if luck else -1.0, (t - 0.30 - i * 0.22) / 0.26, sight, target, 0.55)
		if _card != null:
			var gone := clampf((t - 1.42) / 0.30, 0.0, 1.0)
			tune(_card, {"gone": gone, "dim": 1.0})
			_card.visible = gone < 1.0
			tune(_bits, {"t": t - 1.42})
			_bits.visible = t > 1.42
		blast(fire, target)
		Forge.dial(_mark, 1.8 * swell(t, 0.3, 0.45, 1.4, 1.6))
		_leds.set_shader_parameter("power", 1.2)
		_lamp.light_energy = 0.12 * up + (0.6 * exp(-fire * 5.0) if fire > 0.0 else 0.0)


	# Lo de aqui abajo tambien lo usa su ataque (duel_monsters_attack_kaiba.gd).

	## Un revolver en su sitio. `fire`: segundos desde que disparo, negativo si no; `spun`: 0-1, lo que ha
	## girado el tambor; `sight`: luz de la mira; `ahead`: 0 apunta de lleno al blanco, 1 mira al frente.
	func place_gun(i: int, up: float, fire: float, spun: float, sight: float, target: Vector3, ahead: float) -> void:
		var kick := exp(-fire * 11.0) * 12.0 if fire > 0.0 else 0.0
		var whole := Basis(Vector3.UP, turn)
		var seat: Vector3 = spot() + whole * (SEATS[i] + Vector3(0, lerpf(-90, 0, up), kick)) * S
		var way := (target + whole * Vector3((i - 1) * 6, 0, 0) * S - seat).normalized()
		way = way.lerp(whole * Vector3(0, -0.12, -1), ahead).normalized()
		var x := way.cross(Vector3.UP).normalized()
		_guns[i].transform = Transform3D(Basis(x, x.cross(way), -way), seat)
		_guns[i].visible = up > 0.02
		_drums[i].basis = Basis(Vector3.BACK, (1.0 - pow(1.0 - clampf(spun, 0.0, 1.0), 3.0)) * TAU * 1.5)
		var nose: Vector3 = _guns[i].transform * (Vector3(0, 0, -70) * S)
		_flash[i].position = nose
		Forge.dial(_flash[i], 1.5 * exp(-fire * 9.0) if fire > 0.0 else 0.0)
		stretch(_tracer[i], nose, target)
		Forge.dial(_tracer[i], 2.6 * swell(fire, 0.0, 0.01, 0.10, 0.18))
		stretch(_aim[i], nose, target)
		Forge.dial(_aim[i], sight)


	## Donde dan las balas: llamas, chispas y el humo de las bocas.
	func blast(fire: float, target: Vector3, size := 1.0) -> void:
		for i in _fire.size():
			var a := i * 2.4
			var age := clampf((fire - 0.03 - 0.02 * i) / 0.55, 0.0, 1.0)
			_fire[i].position = target + Vector3(cos(a) * 15, 8 + age * 20, sin(a) * 19) * size * S
			_fire[i].scale = Vector3.ONE * (17.0 + 4.0 * (i % 3)) * (0.4 + 0.75 * sqrt(age)) * size
			tune(_fire[i], {"age": age})
			_fire[i].visible = age > 0.0 and age < 1.0
		tune(_spark, {"t": fire - 0.02})
		tune(_smoke, {"t": fire - 0.02})


## Cañon de railes (Cannon Soldier, Catapult Turtle; Ameba, Minar, Princess of Tsurugi, Giant Germ):
## el monstruo ofrecido, si lo hay, entra hecho cubos en la recamara; las bobinas se cargan y dispara a los LP.
class Railgun extends Kit:
	const HOLD := 0.40                 # espera a que el motor ofrezca al monstruo
	const LOADED := 1.18                # cargado; espera a que el motor quite los LP
	const SHOT := 1.24
	const HIT := 1.32
	const ENDS := 2.2
	const COILS := 7
	var _gun: Node3D
	var _base: Node3D
	var _leds: ShaderMaterial
	var _coils := []
	var _ammo: MeshInstance3D
	var _bits: MultiMeshInstance3D
	var _ally: MeshInstance3D
	var _shot: MeshInstance3D
	var _trail: MeshInstance3D
	var _rings := []
	var _flash: MeshInstance3D
	var _hit: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _smoke: MultiMeshInstance3D
	var _lamp: OmniLight3D
	var _aim: Vector3
	var _arcs := []
	var _boom: MultiMeshInstance3D


	func _init(forge: Forge, place: Vector2, target: Vector3) -> void:
		super(forge, place, Digital.CYAN)
		_leds = f.lamp_paint(tone, 1.4)
		_aim = target
		_base = f.model(["k23 turret"], _build_base, Transform3D.IDENTITY, null, [_leds])
		_gun = f.model(["k23 railgun"], _build_gun, Transform3D.IDENTITY, null, [_leds])
		for i in COILS:
			var paint_ := f.lamp_paint(tone, 0.2)
			_coils.append([f.model(["k23 coil"], _build_coil, Transform3D(Basis.IDENTITY, Vector3(0, 0, -14 - i * 14.5) * S), _gun, [paint_]), paint_])
		_ammo = f.halo(Vector3.ZERO, 46, tone, 0.0)
		_shot = laser(2.4, tone.lerp(Color.WHITE, 0.45))
		for i in 5: _rings.append(f.add(f.ring(20, 0.9, 40), f.ray_paint(tone.lerp(Color.WHITE, 0.3)), Transform3D.IDENTITY, null, false))
		for i in 4: _arcs.append(bolt(Vector3.ZERO, Vector3.ONE, 3.4, 1.8, tone))
		_flash = f.halo(Vector3.ZERO, 130, tone.lerp(Color.WHITE, 0.4), 0.0)
		_hit = f.halo(_aim, 150, tone.lerp(Color.WHITE, 0.3), 0.0)
		_boom = sparks(150, _aim, {"tone": tone, "until": 0.1, "life": 0.6, "reach": 110.0, "spread": 1.0, "wide": 0.6, "fall": 30.0})
		_smoke = smoke(30, spot(0, 0, 40), {"tone": Color(0.55, 0.62, 0.72), "until": 0.3, "life": 0.8, "ring": 20.0, "climb": 30.0, "drift": 26.0, "size": 26.0, "power": 0.26})
		_lamp = f.lamp(spot(0, 0, 90), tone, 0.0, 2.0)


	## El monstruo ofrecido.
	func take(texture: Texture2D, ally: Vector2, roll: float) -> void:
		_ally = lie(texture, ally, roll)
		_bits = shred(texture, ally, roll, at, {"melt": 0.42, "trip": 0.45, "arch": 40.0, "goal": spot(0, 0, 46) / S})


	func _build_base(n: Node3D) -> void:
		f.add(f.prism(Forge.ngon(40, 24), 0, 7, 2.4), shell(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(34, 24), Forge.ngon(32, 24), 6, 8.4, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		f.add(f.prism(Forge.ngon(27, 24), 6, 15, 3), dark(), Transform3D.IDENTITY, n)
		for i in 8:
			var a := i * TAU / 8 + PI / 8
			put(n, f.box(8, 4, 9, 2), hazard() if i % 2 == 0 else steel(), cos(a) * 36, 7, sin(a) * 36, Basis(Vector3.UP, -a))


	func _build_gun(n: Node3D) -> void:
		# Apunta a -Z, con el eje en el origen.
		for s: float in [-1.0, 1.0]:
			put(n, f.box(6.5, 11, 124, 2), steel(), s * 8.6, 0, -56)
			put(n, f.box(1.4, 6, 118, 0.3), chrome(), s * 5.0, 1, -56)
			put(n, f.box(5, 3.0, 40, 1.4), shell(), s * 9.4, 6.4, -98)
			put(n, f.box(7, 26, 24, 3), shell(), s * 21, -12, 6)
			f.add(f.tube(9, 9, 5, 26), dark(), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * 26, 0, 6) * S), n)
			f.add(f.tube(4, 4, 6, 20), f.slot(0), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * 26.4, 0, 6) * S), n, false)
			for k in 3: f.add(f.tube(4.6, 4.6, 26, 22), black() if k == 1 else chrome(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(s * (6 + k * 5.6), 11 - k * 4.0, 22) * S), n)
		put(n, f.box(2.0, 1.0, 116, 0.2), f.slot(0), 0, -3, -56, Basis.IDENTITY, false)
		put(n, f.box(34, 22, 30, 5), shell(), 0, 0, 18)
		put(n, f.box(16, 2, 18, 3), f.slot(0), 0, 11.6, 18, Basis.IDENTITY, false)
		put(n, f.box(22, 3, 24, 4), dark(), 0, 10.8, 18)
		put(n, f.box(30, 14, 8, 3), dark(), 0, 0, 38)
		for s: float in [-1.0, 1.0]: put(n, f.box(8, 5, 5, 1.4), hazard(), s * 9, 4, 42)


	func _build_coil(n: Node3D) -> void:
		for s: float in [-1.0, 1.0]:
			put(n, f.box(5, 19, 6.4, 1.2), dark(), s * 14, 0, 0)
			put(n, f.box(1.6, 14, 3.0, 0.5), f.slot(0), s * 17.0, 0, 0, Basis.IDENTITY, false)
		put(n, f.box(33, 4.4, 6.4, 1.6), dark(), 0, 9.6, 0)
		put(n, f.box(24, 1.4, 3.0, 0.8), f.slot(0), 0, 12.2, 0, Basis.IDENTITY, false)
		put(n, f.box(33, 4.4, 6.4, 1.6), dark(), 0, -9.6, 0)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 1.9, 2.2))
		var up := land(t, 0.02, 0.36, 0.4) * (1.0 - smoothstep(1.8, 2.1, t))
		_base.position = spot(0, 0, lerpf(-18, 0, up))
		_base.visible = up > 0.01
		var fire := t - SHOT
		var kick := exp(-fire * 8.0) * 15.0 if fire > 0.0 else 0.0
		var hold := spot(0, 0, lerpf(-40, 40, up))
		var way := (_aim - hold)
		way.y = 0.0
		way = way.normalized()
		var idle := Vector3(0, 0, -1)
		var turn := smoothstep(0.30, 0.62, t)
		way = idle.slerp(way, turn)
		way = (way + Vector3(0, 0.10, 0)).normalized()
		var x := way.cross(Vector3.UP).normalized()
		var b := Basis(x, x.cross(way), -way)
		_gun.transform = Transform3D(b, hold - way * kick * S)
		_gun.visible = up > 0.01
		if _ally != null:
			var gone := clampf((t - 0.42) / 0.42, 0.0, 1.0)
			tune(_ally, {"gone": gone, "dim": lerpf(f.shade(), 1.0, up)})
			_ally.visible = gone < 1.0
			tune(_bits, {"t": t - 0.42, "goal": (hold + (b * Vector3(0, 12, 18)) * S) / S})
		var loaded := smoothstep(0.62, 0.95, t) * (1.0 - smoothstep(1.24, 1.27, t))
		for i in COILS:
			var on := clampf((t - 0.78 - i * 0.055) / 0.05, 0.0, 1.0) * (1.0 - smoothstep(1.3, 1.55, t))
			_coils[i][1].set_shader_parameter("power", 0.18 + 1.9 * on)
		var nose: Vector3 = _gun.transform * (Vector3(0, 1, -122) * S)
		_ammo.position = _gun.transform * (Vector3(0, 6, lerpf(16.0, 0.0, loaded)) * S)
		Forge.dial(_ammo, 0.7 * loaded)
		for i in 4:
			var z := -20.0 - i * 26.0
			tune(_arcs[i], {"t": t + i, "a": (_gun.transform * (Vector3(-5, 7, z) * S)) / S, "b": (_gun.transform * (Vector3(5, 7, z - 16) * S)) / S})
			Forge.dial(_arcs[i], 1.6 * swell(t, 0.9, 1.0, 1.24, 1.4))
		var run := clampf(fire / 0.09, 0.0, 1.0)
		stretch(_shot, nose.lerp(_aim, clampf((fire - 0.10) / 0.2, 0.0, 0.98)), nose.lerp(_aim, run))
		Forge.dial(_shot, 1.8 * swell(fire, 0.0, 0.01, 0.14, 0.3))
		for i in 5:
			var u := clampf((fire - 0.01 - 0.02 * i) / 0.42, 0.0, 1.0)
			_rings[i].transform = Transform3D(Basis(x, -way, x.cross(way)).scaled(Vector3.ONE * (0.35 + 0.9 * sqrt(u)) * (1.15 - 0.12 * i)), nose.lerp(_aim, 0.03 + 0.105 * i))
			Forge.dial(_rings[i], 1.7 * pow(1.0 - u, 1.4) if u > 0.0 else 0.0)
		_flash.position = nose
		Forge.dial(_flash, 1.4 * exp(-maxf(fire, 0.0) * 9.0) if fire > 0.0 else 0.0)
		Forge.dial(_hit, 1.4 * exp(-maxf(fire - 0.08, 0.0) * 5.0) if fire > 0.08 else 0.0)
		tune(_boom, {"t": fire - 0.08})
		tune(_smoke, {"t": fire})
		_leds.set_shader_parameter("power", 1.0 + 0.9 * loaded)
		_lamp.light_energy = 0.14 * up + (0.5 * exp(-fire * 5.0) if fire > 0.0 else 0.0)


## Bomba de tiempo (Jigen Bakudan, Blast Juggler, Steel Scorpion): tres cargas con un reloj de
## segmentos. Al colocarla enseña lo que falta; en el cero revienta con todo lo que haya cerca.
class Bomb extends Kit:
	const ARMED := 1.0                 # al colocarla: enseña el numero y se guarda
	const FREE := 1.62
	const ENDS := 2.5
	const BOOM := 1.32
	## Segmentos: arriba, arriba dcha, abajo dcha, abajo, abajo izda, arriba izda, medio.
	const DIGITS := {0: [1, 1, 1, 1, 1, 1, 0], 1: [0, 1, 1, 0, 0, 0, 0], 2: [1, 1, 0, 1, 1, 0, 1], 3: [1, 1, 1, 1, 0, 0, 1]}
	var _bomb: Node3D
	var _cards := []                   # lo que se lleva: [carta, cubos]
	var _left := -1                    # numero que enseña al colocarla; -1, cuenta atras hasta reventar
	var _wide: float                   # hasta donde llega la explosion a los lados
	var _leds: ShaderMaterial
	var _segments := []
	var _ticks := []
	var _balls := []
	var _spark: MultiMeshInstance3D
	var _smoke: MultiMeshInstance3D
	var _waves := []
	var _lamp: OmniLight3D
	var _flash: MeshInstance3D
	var _strobe: MeshInstance3D


	func _init(forge: Forge, place: Vector2, wide: float, left := -1) -> void:
		super(forge, place, Color(1.0, 0.16, 0.08))
		_leds = f.lamp_paint(tone, 1.4)
		_wide = wide
		_left = left
		_bomb = f.model(["k23 bomb"], _build, Transform3D.IDENTITY, null, [_leds])
		for d in 2:
			var ring_ := []
			for k in 7:
				var flat_ := k in [0, 3, 6]
				var at_ := Vector3([0, 4.6, 4.6, 0, -4.6, -4.6, 0][k], 0, [-9.4, -4.7, 4.7, 9.4, 4.7, -4.7, 0][k])
				ring_.append(f.add(f.box(7.6 if flat_ else 2.2, 1.0, 2.2 if flat_ else 7.8, 1.0), f.lamp_paint(Color(1.0, 0.42, 0.30), 0.1), Transform3D(Basis.IDENTITY, (at_ + Vector3(-7.6 + d * 15.2, 31.6, 1.0)) * S), _bomb, false))
			_segments.append(ring_)
		for i in 36:
			var a := i * TAU / 36
			_ticks.append(f.add(f.box(2.4, 0.8, 7.0, 0.6), f.lamp_paint(tone, 0.2), Transform3D(Basis(Vector3.UP, -a + PI / 2), spot(cos(a) * 46, sin(a) * 50, 1.2)), null, false))
		for i in 41: _balls.append(fireball(20.0, i * 2.7))
		_spark = sparks(320, spot(0, 0, 12), {"tone": AMBER, "until": 0.10, "life": 0.7, "reach": 210.0, "spread": 1.2, "wide": 0.7})
		_smoke = smoke(60, spot(0, 0, 8), {"tone": Color(0.17, 0.15, 0.16), "ring": 30.0, "until": 0.25, "life": 1.0, "climb": 60.0, "drift": 80.0, "size": 60.0, "power": 0.55})
		for i in 2: _waves.append(f.add(f.frame(Forge.ngon(100, 64), Forge.ngon(97.6, 64), 0, 1.4, 0.1), f.ray_paint(Color(1.0, 0.62, 0.3)), Transform3D(Basis.IDENTITY, spot(0, 0, 3)), null, false))
		_flash = f.halo(spot(0, 0, 30), 300, Color(1.0, 0.75, 0.4), 0.0)
		_strobe = f.halo(spot(0, 0, 40), 150, tone, 0.0)
		_lamp = f.lamp(spot(0, 0, 70), tone, 0.0, 2.2)


	## Las cartas que revientan con ella.
	func take(cards: Array) -> void:
		for one: Dictionary in cards: _cards.append([lie(one["texture"], one["at"], one["roll"]), shred(one["texture"], one["at"], one["roll"], one["tomb"], {"melt": 0.1, "trip": 0.9, "arch": 90.0})])


	func _build(n: Node3D) -> void:
		var red := f.metal(Color(0.62, 0.06, 0.05), 0.34, 0.45, 0.55)
		var side := Basis(Vector3.BACK, PI / 2)
		for z: float in [-17.0, 0.0, 17.0]:
			f.add(f.tube(8.6, 8.6, 58, 28), red, Transform3D(side, Vector3(0, 9.4, z) * S), n)
			for s: float in [-1.0, 1.0]:
				f.add(f.tube(9.2, 9.2, 5, 28), shell(), Transform3D(side, Vector3(s * 28.5, 9.4, z) * S), n)
				f.add(f.tube(3.4, 3.4, 8, 16), chrome(), Transform3D(side, Vector3(s * 32, 9.4, z) * S), n)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(6, 20, 58, 2), dark(), s * 21.5, 10, 0)
			put(n, f.box(3, 1.2, 40, 0.8), hazard(), s * 21.5, 20.6, 0)
			for z: float in [-26.0, 26.0]: stud(Vector3(s * 21.5, 20, z) * S, 2.0, n)
		put(n, f.box(37, 13, 40, 4), shell(), 0, 21, 0)
		put(n, f.box(32, 2, 27, 2.4), f.metal(Forge.RUBBER, 0.6, 0.1, 0.2), 0, 29.4, 1)
		put(n, f.box(20, 1.6, 3.4, 1), f.slot(0), 0, 27.8, -16.4, Basis.IDENTITY, false)
		for x: float in [-10.0, 0.0, 10.0]: f.add(ball(1.9, 12), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(x, 27.6, 17.4) * S), n, false)
		# Cables de tres colores.
		var tones := [Color(0.75, 0.08, 0.06), Color(0.85, 0.66, 0.08), Color(0.08, 0.30, 0.75)]
		for i in 3:
			for s: float in [-1.0, 1.0]:
				var a := Vector3(s * 16, 23 - i * 2, -8 + i * 8) * S
				var b := Vector3(s * 34.5, 10, -17 + i * 17) * S
				f.add(Forge.hose(range(15).map(func(k): return bow(a, b, 13.0, k / 14.0) + Vector3(s * 5.0 * sin(k / 14.0 * PI), 0, 0) * S), 1.25, 8), f.metal(tones[i], 0.45, 0.1, 0.2), Transform3D.IDENTITY, n)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 2.1, 2.5))
		var up := land(t, 0.04, 0.32, 0.6)
		var live := t < BOOM
		var left := _left if _left >= 0 else clampi(3 - int(floorf((t - 0.36) / 0.32)), 0, 3)
		var beat := exp(-fposmod(t - 0.36, 0.32) * 12.0) if t > 0.36 else 0.0
		_bomb.transform = Transform3D(Basis.from_scale(Vector3.ONE * (1.0 + 0.03 * beat)), spot(0, 0, lerpf(-40, 1, up)))
		_bomb.visible = live and up > 0.02
		for one: Array in _cards:
			one[0].visible = live
			tune(one[0], {"dim": f.shade()})
			tune(one[1], {"t": t - BOOM})
			one[1].visible = not live
		for d in 2:
			var show_: Array = DIGITS[0 if d == 0 else left]
			for k in 7: _segments[d][k].material_override.set_shader_parameter("power", 2.6 if show_[k] else 0.03)
		var spent := clampf((t - 0.36) / 0.96, 0.0, 1.0) * 36 if _left < 0 else 36.0 - 12.0 * _left
		for i in 36:
			(_ticks[(i + 27) % 36] as MeshInstance3D).material_override.set_shader_parameter("power", 0.08 if i < spent else 1.6)
			_ticks[i].visible = live and up > 0.5
		_leds.set_shader_parameter("power", 0.5 + 1.8 * beat)
		Forge.dial(_strobe, 0.45 * beat if live else 0.0)
		var age := t - BOOM
		for i in _balls.size():
			if i >= 11 and _wide <= 0.0: break
			var a := i * 2.4
			var r := 11.0 * sqrt(float(i))
			var far := i >= 11
			var place_ := Vector2(cos(a) * r, sin(a) * r)
			var size := 34.0 - r * 0.42
			var late := 0.012 * i
			if far:
				var n := i - 11
				var x := (fposmod(n * 0.618, 1.0) * 2.0 - 1.0) * _wide
				var h := fposmod(sin(n * 12.99) * 43758.5, 1.0)
				var g := fposmod(sin(n * 78.23) * 9631.7, 1.0)
				place_ = Vector2(x, (h * 2.0 - 1.0) * 34.0)
				size = lerpf(13.0, 27.0, g * g) * (1.0 - 0.22 * absf(x) / _wide)
				late = 0.11 * absf(x) / _wide + 0.05 * h
			var k := clampf((age - late) / 0.75, 0.0, 1.0)
			var grow_ := 0.0 if far else k
			_balls[i].position = spot(place_.x * (1 + grow_), place_.y * (1 + grow_), 14 + (46 * k * (1.0 - r / 60.0) if not far else 20.0 * k + size * 0.4))
			_balls[i].scale = Vector3.ONE * size * (0.35 + 0.95 * sqrt(k))
			tune(_balls[i], {"age": k * 0.92})
			_balls[i].visible = k > 0.0 and k < 1.0
		tune(_spark, {"t": age})
		tune(_smoke, {"t": age - 0.06})
		for i in 2:
			var u := clampf((age - 0.05 * i) / 0.45, 0.0, 1.0)
			_waves[i].scale = Vector3(0.2 + 2.3 * sqrt(u), 1, 0.2 + 2.3 * sqrt(u))
			Forge.dial(_waves[i], 0.9 * (1.0 - u) if u > 0.0 and i == 0 else 0.0)
		Forge.dial(_flash, 0.9 * exp(-maxf(age, 0.0) * 9.0) if age > 0.0 else 0.0)
		_lamp.light_color = tone if live else Color(1.0, 0.6, 0.3)
		_lamp.light_energy = 0.10 * up + 0.30 * beat if live else 0.8 * exp(-age * 3.5)
