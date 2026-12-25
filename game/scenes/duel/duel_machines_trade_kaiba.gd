extends RefCounted
## Maquinas de Kaiba que mueven cartas (Pen de Kaiba, K16): el dron que se lleva un monstruo, el escaner
## de la mano y la impresora que reconstruye una carta. El taller comun es duel_machine_kit_kaiba.gd;
## quien les da la hora, duel_spell_exclusive_kaiba.gd.

const Kit := preload("res://scenes/duel/duel_machine_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Digital := preload("res://scenes/duel/duel_digital.gd")
const S := Forge.S
const RED := Kit.RED
const HAZARD := Kit.HAZARD
const AMBER := Kit.AMBER


## Control (Snatch Steal, Soul Exchange, Mesmeric Control, Monster Recovery...): un dron de carga
## escanea al monstruo rival, lo agarra por los lados y lo deja en tu campo.
class Drone extends Kit:
	const HOLD := 0.69                 # escaneado; espera a que el motor diga donde va
	const LEAVES := 1.86
	const FREE := 1.84
	const ENDS := 2.36
	const MIND := Color(0.72, 0.30, 1.0)
	const ROTORS := [Vector3(-31, 4, -21), Vector3(31, 4, -21), Vector3(-31, 4, 21), Vector3(31, 4, 21)]
	const DISC := """
	shader_type spatial;
	render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
	uniform float spin = 0.0;
	uniform vec3 tone : source_color;
	void fragment() {
		vec2 p = UV * 2.0 - 1.0;
		float d = length(p);
		float a = atan(p.y, p.x) - spin;
		float blade = pow(0.5 + 0.5 * cos(a * 3.0), 6.0);
		float in_ = smoothstep(1.0, 0.96, d) * smoothstep(0.16, 0.24, d);
		float tip = smoothstep(0.05, 0.0, abs(d - 0.92));
		ALBEDO = (vec3(0.30, 0.34, 0.40) * (0.10 + 0.55 * blade) + tone * tip * (0.35 + 0.8 * blade)) * in_;
		ALPHA = (0.10 + 0.50 * blade) * in_;
	}
	"""
	var _source: Array
	var _goal: Vector2
	var _drone: Node3D
	var _leds: ShaderMaterial
	var _discs := []
	var _hoist: Node3D
	var _cable: MeshInstance3D
	var _fingers := []
	var _card: MeshInstance3D
	var _scan: MeshInstance3D
	var _line: MeshInstance3D
	var _mark: MeshInstance3D
	var _pad: MeshInstance3D
	var _lamp: OmniLight3D
	var _dust: MultiMeshInstance3D
	var _roll := 0.0
	var _turns := 0.0


	func _init(forge: Forge, place: Vector2, from: Vector2) -> void:
		super(forge, place, MIND)
		_goal = place
		_source = frame_light(from, Digital.CYAN)
		_leds = f.lamp_paint(MIND.lerp(Color.WHITE, 0.15), 1.6)
		_drone = f.model(["drone"], _build, Transform3D.IDENTITY, null, [_leds])
		for r: Vector3 in ROTORS:
			var quad: Mesh = f._kept(["rotor disc"], func() -> Mesh:
				var mesh := PlaneMesh.new()
				mesh.size = Vector2(29, 29) * S
				return mesh)
			_discs.append(f.add(quad, f.paint(DISC, {"tone": MIND}), Transform3D(Basis.IDENTITY, (r + Vector3(0, 3.2, 0)) * S), _drone, false))
		_hoist = f.model(["drone hoist"], _build_hoist, Transform3D.IDENTITY, null, [_leds])
		for i in 4: _fingers.append(f.model(["drone finger"], _build_finger, Transform3D.IDENTITY, _hoist))
		_cable = strut(2.2, f.metal(Forge.CHROME, 0.14, 0.15, 1.0))
		_scan = curtain(58, 60, MIND)
		_line = f.add(f.box(58, 0.7, 1.4, 0.2), f.ray_paint(MIND.lerp(Color.WHITE, 0.6)), Transform3D.IDENTITY, null, false)
		_mark = f.add(f.frame(Forge.octagon(35, 46, 11), Forge.octagon(33.6, 44.6, 10.6), 0.2, 1.0, 0.1), f.ray_paint(MIND), Transform3D(Basis.IDENTITY, spot()), null, false)
		_pad = f.add(f.frame(Forge.octagon(35, 46, 11), Forge.octagon(33.6, 44.6, 10.6), 0.2, 1.0, 0.1), f.ray_paint(MIND), Transform3D(Basis.IDENTITY, spot()), null, false)
		_lamp = f.lamp(Vector3.ZERO, MIND, 0.0, 1.5)
		_dust = smoke(26, spot(0, 0, 1), {"tone": Color(0.36, 0.36, 0.46), "ring": 24.0, "until": 0.2, "life": 0.6, "climb": 10.0, "drift": 34.0, "size": 20.0, "power": 0.30})


	## Lo que se lleva y adonde. Sin carta, se va de vacio. `turns`: lo que gira por el camino.
	func take(texture: Texture2D, roll: float, goal: Vector2, turns: float) -> void:
		_roll = roll
		_turns = turns
		_goal = goal
		_card = lie(texture, at, roll)
		_pad.position = Forge.place(goal.x, goal.y)
		_dust.position = Forge.place(goal.x, goal.y, 1)


	func _build(n: Node3D) -> void:
		var shell := f.metal(Forge.SHELL, 0.24, 0.45, 0.85)
		var dark := f.metal(Forge.DARK, 0.28, 0.4)
		# Fuselaje: vientre oscuro, coraza clara en cuna y espina central.
		f.add(f.prism(Forge.octagon(15, 21, 6), -7, 2, 1.4, true), dark, Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.octagon(16.5, 22.5, 7), 0, 9, 4.0, true), shell, Transform3D.IDENTITY, n)
		var black := f.metal(Color(0.05, 0.06, 0.085), 0.55, 0.3, 0.35)
		f.add(f.prism(Forge.octagon(7.5, 18, 3.5), 8, 12.5, 1.6), black, Transform3D.IDENTITY, n)
		put(n, f.box(1.6, 1.0, 20, 0.2), f.slot(0), 0, 12.6, -1, Basis.IDENTITY, false)
		for z: float in [-13.0, 11.0]: put(n, f.box(9, 1.6, 3, 0.6), f.metal(Forge.CHROME, 0.2, 0.3, 1.0), 0, 12.4, z)
		for s: float in [-1.0, 1.0]:
			for z: float in [-17.0, 16.0]: stud(Vector3(s * 9.5, 8.8, z) * S, 1.3, n)
			put(n, f.box(3.4, 1.0, 5.0, 0.4), f.metal(HAZARD, 0.4, 0.5, 0.2), s * 11, 8.9, 10.5)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(4.6, 2.0, 15, 1), black, s * 10.6, 8.6, -4)
			for k in 4: put(n, f.box(3.4, 1.2, 1.2, 0.2), f.metal(Forge.STEEL, 0.25, 0.2), s * 10.6, 9.8, -9 + k * 3.3)
			put(n, f.box(1.0, 1.2, 9, 0.2), f.slot(0), s * 14.2, 6.6, 9, Basis(Vector3.UP, s * 0.25), false)
		# Ojo al frente.
		f.add(ball(5.6, 26), dark, Transform3D(Basis.IDENTITY, Vector3(0, 2.5, 21) * S), n)
		f.add(ball(3.8, 20), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 3.8, 23.4) * S), n, false)
		f.add(f.ring(5.4, 0.9, 28), f.metal(Forge.CHROME, 0.16, 0.2, 1.0), Transform3D(Basis(Vector3.RIGHT, 1.05), Vector3(0, 3.4, 22.6) * S), n)
		# Antenas y motores de cola.
		for s: float in [-1.0, 1.0]:
			f.rod(Vector3(s * 5, 6, -20) * S, Vector3(s * 9, 22, -31) * S, 0.5, f.metal(Forge.CHROME, 0.2, 0.1, 1.0), n)
			f.add(ball(1.2, 10), f.glow(Color(1.0, 0.2, 0.1), 1.4), Transform3D(Basis.IDENTITY, Vector3(s * 9, 22, -31) * S), n, false)
		# Brazos y toberas de los rotores.
		for r: Vector3 in ROTORS:
			var way := Vector3(r.x, 0, r.z).normalized()
			var root := Vector3(signf(r.x) * 12, 3, signf(r.z) * 13)
			f.rod(root * S, (r - way * 13.5) * S, 2.6, f.metal(Forge.STEEL, 0.24, 0.4), n)
			f.rod((root + Vector3(0, 3.4, 0)) * S, (r - way * 13.5 + Vector3(0, 2, 0)) * S, 1.0, f.metal(Forge.CHROME, 0.16, 0.2, 1.0), n)
			f.add(f.frame(Forge.ngon(17.4, 20), Forge.ngon(15.0, 20), -4, 4.4, 1.2), black, Transform3D(Basis.IDENTITY, r * S), n)
			for k in 4: put(n, f.box(7, 4, 4.4, 0.8), shell, r.x + cos(PI / 4 + k * PI / 2) * 16.6, r.y + 3.6, r.z + sin(PI / 4 + k * PI / 2) * 16.6, Basis(Vector3.UP, -PI / 4 - k * PI / 2 + PI / 2))
			f.add(f.frame(Forge.ngon(17.9, 20), Forge.ngon(17.2, 20), -1.4, 0.2, 0.1), f.slot(0), Transform3D(Basis.IDENTITY, r * S), n, false)
			f.add(f.tube(3.2, 2.4, 8, 18), dark, Transform3D(Basis.IDENTITY, (r + Vector3(0, 0.5, 0)) * S), n)
			for k in 3:
				var a := k * TAU / 3 + 0.5
				f.rod((r + Vector3(cos(a) * 3, -2.4, sin(a) * 3)) * S, (r + Vector3(cos(a) * 15.4, -2.4, sin(a) * 15.4)) * S, 0.8, dark, n)


	func _build_hoist(n: Node3D) -> void:
		put(n, f.box(16, 7, 16, 3), f.metal(Forge.SHELL, 0.24, 0.45, 0.85), 0, 8, 0)
		put(n, f.box(10, 1.0, 10, 2), f.metal(Forge.RUBBER, 0.5, 0.2, 0.2), 0, 11.6, 0)
		put(n, f.box(10, 1.2, 1.6, 0.2), f.slot(0), 0, 11.8, 5, Basis.IDENTITY, false)
		for z: float in [-15.0, 15.0]:
			put(n, f.box(55, 3.6, 5, 1), f.metal(Forge.STEEL, 0.24, 0.4), 0, 6.5, z)
			for s: float in [-1.0, 1.0]: put(n, f.box(6, 5, 7.5, 1.2), f.metal(HAZARD, 0.4, 0.5, 0.3), s * 25.5, 7, z)
		put(n, f.box(6, 3.6, 34, 1), f.metal(Forge.STEEL, 0.24, 0.4), 0, 6.5, 0)


	func _build_finger(n: Node3D) -> void:
		put(n, sheet([[-1.4, 1], [1.4, 1], [2.0, -7], [-1.2, -10], [-3.6, -8.6], [-1.0, -7]], 6, 0.8), f.metal(Forge.CHROME, 0.18, 0.25, 1.0), 0, 0, 0, UPRIGHT)
		f.rod(Vector3(0, 0, -4) * S, Vector3(0, 0, 4) * S, 2.0, f.metal(Forge.DARK, 0.3), n)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 2.2, 2.5))
		dial_frame(_source, swell(t, 0.0, 0.12, 1.5, 1.9))
		var here := spot()
		var there := Forge.place(_goal.x, _goal.y)
		var come := 1.0 - pow(1.0 - clampf(t / 0.44, 0.0, 1.0), 2.2)
		var loaded := _card != null
		var go := smoothstep(1.12, 1.62, t) if loaded else 0.0
		var away := pow(clampf((t - 1.86) / 0.5, 0.0, 1.0), 1.8)
		var sway := Vector3(sin(now * 5.0) * 1.2, sin(now * 7.0) * 1.0, 0) * S
		var from := here + Vector3(330, 210, -230) * S
		var at_ := from.lerp(here + Vector3(0, 88, 0) * S, come).lerp(there + Vector3(0, 88, 0) * S, go) + Vector3(0, 14 * sin(go * PI), 0) * S + Vector3(-360, 200, -40) * S * away + sway
		var lean := Basis(Vector3.BACK, 0.34 * (1.0 - come) * -1.0 + 0.30 * smoothstep(0.0, 0.2, away)) * Basis(Vector3.RIGHT, 0.20 * sin(go * PI) + 0.16 * (1.0 - come))
		_drone.transform = Transform3D(lean, at_)
		_drone.visible = away < 1.0 and t > 0.0
		for i in 4: tune(_discs[i], {"spin": now * 41.0 * (1 if i in [0, 3] else -1) + i})
		# Barrido.
		var scan := swell(t, 0.40, 0.44, 0.62, 0.68)
		var z := lerpf(-38.0, 38.0, 0.5 - 0.5 * cos(clampf((t - 0.42) / 0.24, 0.0, 1.0) * PI))
		_scan.position = here + Vector3(0, 30, z) * S
		tune(_scan, {"t": now})
		Forge.dial(_scan, 0.8 * scan)
		_line.position = here + Vector3(0, 1.4, z) * S
		Forge.dial(_line, 2.2 * scan)
		Forge.dial(_mark, 1.6 * swell(t, 0.36, 0.46, 1.05, 1.25))
		Forge.dial(_pad, 1.6 * swell(t, 1.05, 1.2, 1.9, 2.15) * float(loaded))
		# Cabrestante: baja, cierra, sube con la carta y la deja en tu campo.
		var low := 0.0 if not loaded else smoothstep(0.70, 0.86, t) * (1.0 - smoothstep(0.98, 1.14, t)) + smoothstep(1.58, 1.74, t) * (1.0 - smoothstep(1.86, 1.98, t))
		var drop := lerpf(20.0 if t < 0.7 or t > 1.9 else 50.0, 86.0, low)
		var grip := land(t, 0.86, 0.95) * (1.0 - smoothstep(1.76, 1.84, t))
		var turn := Basis(Vector3.UP, _turns * go)
		var foot := Vector3(at_.x, at_.y - drop * S, at_.z)
		_hoist.transform = Transform3D(turn, foot)
		_hoist.visible = _drone.visible
		for i in 4:
			var s := -1.0 if i % 2 == 0 else 1.0
			var open := lerpf(0.75, 0.0, grip)
			_fingers[i].transform = Transform3D(Basis(Vector3.UP, 0.0 if s > 0 else PI) * Basis(Vector3.BACK, open), Vector3(s * 27.5, 6, -15 if i < 2 else 15) * S)
		stretch(_cable, foot + Vector3(0, 10, 0) * S, at_ - Vector3(0, 6, 0) * S)
		_cable.visible = _drone.visible
		if loaded:
			var held := t > 0.9 and t < 1.8
			if held: _card.transform = Transform3D(turn * Basis(Vector3.UP, -_roll), foot + Vector3(0, -1.6, 0) * S)
			elif t >= 1.8: _card.transform = Transform3D(turn * Basis(Vector3.UP, -_roll), there + Vector3(0, 0.4, 0) * S)
			else: _card.transform = Transform3D(Basis(Vector3.UP, -_roll), here + Vector3(0, 0.4, 0) * S)
			tune(_card, {"dim": f.shade()})
			_card.visible = t < FREE
		_lamp.position = at_ - Vector3(0, 26, -10) * S
		_lamp.light_energy = 0.42 * swell(t, 0.3, 0.45, 1.9, 2.1)
		tune(_dust, {"t": t - 1.72 if loaded else -1.0})


## Mano (Confiscation, The Forceful Sentry, Exchange...): un rail con cabezal recorre la mano del rival
## y descubre sus cartas al pasar.
class Rail extends Kit:
	const FREE := 1.30
	const ENDS := 1.62
	const WIDE := 176.0
	var _source: Array
	var _rig: Node3D
	var _head: Node3D
	var _leds: ShaderMaterial
	var _cards := []
	var _beam: MeshInstance3D
	var _edge: MeshInstance3D
	var _lamp: OmniLight3D
	var _base: Transform3D


	## `faces`: caras de las cartas, o vacio si no se deben ver. `screen`: su centro en pantalla.
	func _init(forge: Forge, faces: Array, screen: Array, middle: Vector2, size: float, from: Vector2) -> void:
		super(forge, Vector2(525, 60), Digital.CYAN)
		_source = frame_light(from, tone)
		_leds = f.lamp_paint(tone, 1.4)
		_base = Transform3D(Basis.IDENTITY, f.above(middle, 40.0))
		for i in faces.size():
			var card := f.card(faces[i])
			var here := f.above(screen[i], 40.0)
			card.transform = Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * size), here)
			tune(card, {"still": 1.0, "dim": 0.95, "edge": tone})
			_cards.append([card, here])
		_rig = f.model(["hand rail"], _build, _base, null, [_leds])
		_head = f.model(["hand head"], _build_head, Transform3D.IDENTITY, null, [_leds])
		_beam = curtain(74, 26, tone)
		_edge = f.add(f.box(1.3, 0.8, 74, 0.2), f.ray_paint(tone.lerp(Color.WHITE, 0.6)), Transform3D.IDENTITY, null, false)
		_lamp = f.lamp(Vector3.ZERO, tone, 0.0, 1.6)


	func _build(n: Node3D) -> void:
		# Dos railes, uno por encima y otro por debajo de las cartas, con sus topes.
		for z: float in [-46.0, 47.0]:
			put(n, f.box(WIDE * 2, 6, 11, 2), f.metal(Forge.STEEL, 0.26, 0.45), 0, 0, z)
			put(n, f.box(WIDE * 2 - 8, 3, 3.4, 0.6), f.metal(Forge.CHROME, 0.16, 0.2, 1.0), 0, 4, z)
			for i in 9:
				put(n, f.box(22, 2.0, 2.0, 0.4), f.metal(Forge.RUBBER, 0.5, 0.2, 0.2), (i - 4) * 38, 3.4, z - 4.0)
				put(n, f.box(14, 1.2, 1.2, 0.2), f.slot(0), (i - 4) * 38, 3.4, z + 4.4, Basis.IDENTITY, false)
				stud(Vector3((i - 4) * 38 + 19, 3, z + 3.6) * S, 1.2, n)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(17, 10, 112, 4), f.metal(Forge.SHELL, 0.24, 0.45, 0.85), s * (WIDE + 4), 1, 0)
			put(n, f.box(9, 1.4, 62, 2), f.metal(Color(0.05, 0.06, 0.085), 0.55, 0.3, 0.35), s * (WIDE + 4), 6.2, 0)
			for k in 7: put(n, f.box(5.4, 1.2, 4, 0.4), f.slot(0), s * (WIDE + 4), 7.0, (k - 3) * 8.0, Basis.IDENTITY, false)
			for z: float in [-46.0, 46.0]: put(n, f.box(12, 4, 9, 1.4), f.metal(HAZARD, 0.4, 0.5, 0.3), s * (WIDE + 4), 5.2, z)


	func _build_head(n: Node3D) -> void:
		# Puente que cruza las cartas.
		put(n, f.box(17, 9, 116, 4), f.metal(Forge.SHELL, 0.24, 0.45, 0.85), 0, 14, 0)
		put(n, f.box(8, 1.6, 74, 1.4), f.metal(Color(0.05, 0.06, 0.085), 0.55, 0.3, 0.35), 0, 18.8, 0)
		put(n, f.box(2.0, 1.4, 64, 0.4), f.slot(0), 0, 19.8, 0, Basis.IDENTITY, false)
		for z: float in [-47.0, 48.0]:
			put(n, f.box(27, 11, 17, 3), f.metal(Forge.DARK, 0.28, 0.4), 0, 9, z)
			for s: float in [-1.0, 1.0]: f.rod(Vector3(s * 8, 15.6, z) * S, Vector3(s * 8, 18, z) * S, 3.4, f.metal(Forge.CHROME, 0.18, 0.2, 1.0), n)
			put(n, f.box(16, 1.2, 2, 0.4), f.slot(0), 0, 14.8, z + 6.4, Basis.IDENTITY, false)
		for s: float in [-1.0, 1.0]:
			for k in 5: put(n, f.box(1.6, 5, 9, 0.4), f.metal(Forge.STEEL, 0.25, 0.4), s * 8.8, 14, (k - 2) * 15)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 1.3, 1.6))
		dial_frame(_source, swell(t, 0.0, 0.12, 1.1, 1.5))
		var down := land(t, 0.02, 0.32, 0.5) * (1.0 - smoothstep(1.24, 1.58, t))
		_rig.position = _base.origin + Vector3(0, 0.3, -2.6) * (1.0 - down)
		var u := smoothstep(0.40, 1.10, t)
		_head.position = _rig.position + Vector3(lerpf(-WIDE + 6, WIDE - 6, u), 0, 0) * S
		_rig.visible = down > 0.01
		_head.visible = down > 0.01
		var lit := swell(t, 0.34, 0.42, 1.08, 1.16)
		_leds.set_shader_parameter("power", 1.0 + 0.9 * lit)
		_beam.transform = Transform3D(Basis(Vector3.UP, PI / 2), _head.position + Vector3(12.0, 4, 0) * S)
		tune(_beam, {"t": now})
		Forge.dial(_beam, 1.2 * lit)
		_edge.position = _head.position + Vector3(12.0, 1.0, 0) * S
		Forge.dial(_edge, 2.4 * lit)
		_lamp.position = _head.position + Vector3(10, 20, 0) * S
		_lamp.light_energy = 0.7 * lit
		for one: Array in _cards:
			# La cara aparece por donde ya paso el cabezal.
			var seen := clampf((_head.position.x + 0.12 - one[1].x) / (57 * S) + 0.5, 0.0, 1.0) if t < 1.12 else 1.0 - smoothstep(1.26, 1.42, t)
			one[0].visible = seen > 0.0
			tune(one[0], {"gone": 1.0 - seen})


## La carta elegida de una mano o de una pila: sube, una mira roja se cierra sobre ella y se va hecha
## cubos a donde la mande el motor.
class Pick extends Kit:
	const HOLD := 0.42
	const FREE := 0.95
	const ENDS := 1.85
	var _card: MeshInstance3D
	var _bits: MultiMeshInstance3D
	var _reticle: Node3D
	var _hot: ShaderMaterial
	var _here: Transform3D
	var _there: Transform3D


	## `here` y `there`: postura de la carta en su sitio y ya levantada.
	func _init(forge: Forge, texture: Texture2D, here: Transform3D, there: Transform3D, goal: Vector2) -> void:
		super(forge, Vector2(525, 300), Digital.CYAN)
		_here = here
		_there = there
		_hot = f.lamp_paint(RED.lerp(Color.WHITE, 0.1), 2.0)
		_card = f.card(texture)
		tune(_card, {"still": 1.0, "edge": tone})
		_reticle = f.model(["hand reticle"], _build_reticle, Transform3D.IDENTITY, null, [_hot])
		_bits = shred(texture, Vector2(525, 300), 0.0, goal, {"melt": 0.4, "trip": 0.8, "arch": 10.0})


	## Adonde va, si el motor lo dice cuando la mira ya esta puesta.
	func send(goal: Vector2) -> void:
		tune(_bits, {"goal": Forge.place(goal.x, goal.y, 3) / S})


	func _build_reticle(n: Node3D) -> void:
		for i in 4:
			var turn := Basis(Vector3.UP, 0.0)
			var sx := -1.0 if i % 2 == 0 else 1.0
			var sz := -1.0 if i < 2 else 1.0
			put(n, f.box(15, 2.4, 3.0, 0.5), f.slot(0), sx * 21.5, 0, sz * 40, turn, false)
			put(n, f.box(3.0, 2.4, 17, 0.5), f.slot(0), sx * 28.8, 0, sz * 33, turn, false)
			put(n, f.box(19, 4, 6, 1.4), f.metal(Forge.DARK, 0.3, 0.3), sx * 23.5, -1.6, sz * 42.5)
			put(n, f.box(6, 4, 20, 1.4), f.metal(Forge.DARK, 0.3, 0.3), sx * 31.5, -1.6, sz * 35)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.15, 0.95, 1.3))
		var up := smoothstep(0.0, 0.24, t)
		var pose_ := _here.interpolate_with(_there, up)
		_card.transform = pose_
		var gone := clampf((t - 0.50) / 0.42, 0.0, 1.0)
		tune(_card, {"gone": gone, "dim": 1.0})
		_card.visible = gone < 1.0
		_reticle.visible = t > 0.02 and t < 0.68
		_reticle.transform = pose_ * Transform3D(Basis.from_scale(Vector3.ONE * lerpf(1.55, 0.87, land(t, 0.02, 0.30))), Vector3(0, 2.0, 0) * S)
		_hot.set_shader_parameter("power", 1.5 + 0.8 * sin(now * 30.0))
		tune(_bits, {"t": t - 0.50, "from": pose_.origin / S, "pose": pose_.basis})
		_bits.visible = t > 0.50


## Reconstruccion (Premature Burial, The Shallow Grave...): una impresora 3D sale alrededor de la
## casilla y levanta la carta capa a capa con los cubos que llegan del cementerio.
class Printer extends Kit:
	const FREE := 1.84
	const ENDS := 2.4
	const LEAN := 0.62                   # inclinacion hacia quien mira
	const POST := 82.0
	var _source: Array
	var _bed: Node3D
	var _tower: Node3D
	var _bar: Node3D
	var _leds: ShaderMaterial
	var _card: MeshInstance3D
	var _ghost: MeshInstance3D
	var _bits: MultiMeshInstance3D
	var _line: MeshInstance3D
	var _shine: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _lamp: OmniLight3D
	var _mark: MeshInstance3D
	var _roll: float
	const PRINT := """
	shader_type spatial;
	render_mode unshaded, cull_disabled, shadows_disabled;
	uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
	uniform float level = 0.0;
	uniform float dim = 1.0;
	uniform vec3 tone : source_color;
	void fragment() {
		float y = 1.0 - UV.y;
		vec2 tile = floor(UV * vec2(36.0, 52.0));
		float jag = (fract(sin(dot(tile, vec2(12.9, 78.2))) * 437.5) - 0.5) * 0.035;
		float over = y - level + jag * step(0.001, level) * step(level, 0.999);
		vec3 c = texture(art, UV).rgb;
		if (over > 0.0) {
			vec2 g = abs(fract(UV * vec2(10.0, 14.4)) - 0.5);
			float net = smoothstep(0.455, 0.49, max(g.x, g.y));
			vec2 e = min(UV, 1.0 - UV) * vec2(50.0, 72.0);
			float rim = smoothstep(1.3, 0.6, min(e.x, e.y));
			if (net + rim < 0.02 && step(0.5, fract(UV.y * 72.0)) < 0.5) discard;
			ALBEDO = tone * (0.25 * net + 0.9 * rim + 0.10) + c * tone * 0.25;
		} else ALBEDO = c * dim + (tone * 0.6 + 0.5) * smoothstep(-0.05, 0.0, over) * 1.6 * step(level, 0.999);
	}
	"""


	## `roll`: como queda la carta en su casilla. `tomb`: de donde vienen los cubos (o adonde van, si
	## la hora corre al reves).
	func _init(forge: Forge, place: Vector2, texture: Texture2D, roll: float, tomb: Vector2, from: Vector2) -> void:
		super(forge, place, Color(0.25, 1.0, 0.82))
		_roll = roll
		_source = frame_light(from, Digital.CYAN)
		_leds = f.lamp_paint(tone, 1.3)
		_bed = f.model(["printer bed"], _build_bed, Transform3D(Basis.IDENTITY, spot()), null, [_leds])
		_tower = f.model(["printer tower"], _build_tower, Transform3D.IDENTITY, null, [_leds])
		_bar = f.model(["printer bar"], _build_bar, Transform3D.IDENTITY, null, [_leds])
		_card = f.card(texture)
		_card.material_override = f.paint(PRINT, {"art": texture, "tone": tone})
		_card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_line = f.add(f.box(52, 1.2, 1.2, 0.2), f.ray_paint(tone.lerp(Color.WHITE, 0.7)), Transform3D.IDENTITY, null, false)
		_shine = f.halo(Vector3.ZERO, 90, tone, 0.0)
		_spark = sparks(120, Vector3.ZERO, {"tone": tone.lerp(Color.WHITE, 0.3), "loops": true, "until": 1.0, "life": 0.35, "reach": 34.0, "spread": 1.0, "wide": 0.35, "level": 30.0})
		_lamp = f.lamp(Vector3.ZERO, tone, 0.0, 1.5)
		_mark = f.add(f.frame(Forge.octagon(35, 46, 11), Forge.octagon(33.6, 44.6, 10.6), 0.2, 1.0, 0.1), f.ray_paint(tone), Transform3D(Basis.IDENTITY, spot()), null, false)
		var tones := Array(Digital.palette(texture))
		tones.reverse()
		_bits = cubes(STREAM, 620, tones, {"from": Forge.place(tomb.x, tomb.y, 2) / S, "power": 0.9})

	## Chorro de cubos del cementerio a la barra, que va por `line` (centro) con ancho 50.
	const STREAM := """
	uniform vec3 from;
	uniform vec3 line;
	uniform float until = 1.0;
	void fly(vec4 r, out vec3 spot, out float size, inout vec3 c) {
		float life = 0.55 + 0.25 * r.z;
		float n = t / life + r.x;
		float k = floor(n);
		float age = n - k;
		float born = (k - r.x) * life;
		size = 0.0;
		spot = vec3(0.0);
		if (t < 0.0 || born < 0.0 || born > until) return;
		float e = age * age * (3.0 - 2.0 * age);
		vec3 goal = line + vec3((r.y - 0.5) * 48.0, 0.0, 0.0);
		float g = r.w * 6.2832 + age * 7.0;
		spot = mix(from, goal, e) + vec3(0.0, 46.0 * sin(e * 3.1416), 0.0) + vec3(cos(g) * 0.6, sin(g), cos(g) * 0.8) * 15.0 * sin(age * 3.1416) * sqrt(r.z);
		size = mix(1.4, 2.6, r.w) * smoothstep(0.0, 0.12, age) * smoothstep(1.0, 0.95, age);
		c = mix(vec3(0.08, 0.85, 0.70), c, smoothstep(0.35, 0.95, age));
	}
	"""


	func _build_bed(n: Node3D) -> void:
		f.add(f.frame(Forge.octagon(38, 49, 12), Forge.octagon(30, 41, 9.5), 0, 6, 1.8), f.metal(Forge.DARK, 0.28, 0.45), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(36, 47, 11.4), Forge.octagon(33.4, 44.4, 10.6), 5, 8, 0.9), f.metal(Forge.SHELL, 0.24, 0.4, 0.85), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(31.8, 42.8, 10.0), Forge.octagon(30.4, 41.4, 9.6), 5, 6.6, 0.1), f.slot(0), Transform3D.IDENTITY, n, false)
		for s: float in [-1.0, 1.0]: put(n, f.box(17, 11, 26, 3), f.metal(Forge.SHELL, 0.24, 0.45, 0.85), s * 37, 5, 14)


	## Torre: el origen esta en el pie de la carta y Y sube por ella.
	func _build_tower(n: Node3D) -> void:
		for s: float in [-1.0, 1.0]:
			put(n, f.box(9, POST, 9, 2), f.metal(Forge.STEEL, 0.25, 0.45), s * 35, POST / 2 - 2, 0)
			put(n, f.box(4.0, POST - 6, 2.0, 0.4), f.metal(Forge.RUBBER, 0.5, 0.2, 0.2), s * 35, POST / 2 - 2, 4.6)
			f.rod(Vector3(s * 35, 0, 6.2) * S, Vector3(s * 35, POST - 6, 6.2) * S, 1.1, f.metal(Forge.CHROME, 0.14, 0.15, 1.0), n)
			put(n, f.box(1.0, POST - 12, 1.0, 0.1), f.slot(0), s * 38.6, POST / 2 - 2, 4.8, Basis.IDENTITY, false)
			put(n, f.box(14, 8, 14, 2.4), f.metal(Forge.SHELL, 0.24, 0.4, 0.85), s * 35, POST - 2, 0)
			for k in 5: put(n, f.box(10.5, 1.6, 10.5, 1), f.metal(Forge.DARK, 0.3, 0.3), s * 35, 8 + k * 15, 0)
		put(n, f.box(84, 6, 9, 2), f.metal(Forge.SHELL, 0.24, 0.45, 0.85), 0, POST + 3, 0)
		put(n, f.box(48, 2.0, 1.2, 0.2), f.slot(0), 0, POST + 3, 5.0, Basis.IDENTITY, false)


	func _build_bar(n: Node3D) -> void:
		put(n, f.box(62, 6, 8, 1.6), f.metal(Forge.DARK, 0.26, 0.35), 0, 5.4, 2)
		put(n, f.box(34, 9, 11, 2.4), f.metal(Forge.SHELL, 0.24, 0.45, 0.85), 0, 7, 2.6)
		put(n, f.box(22, 1.6, 1.2, 0.2), f.slot(0), 0, 7.4, 8.6, Basis.IDENTITY, false)
		for k in 9: put(n, f.box(2.4, 3.4, 3.4, 0.6), f.metal(Color(1.0, 0.5, 0.24), 0.2, 0.2, 1.0), (k - 4) * 5.6, 1.6, 1)
		for s: float in [-1.0, 1.0]: put(n, f.box(15, 11, 16, 2.4), f.metal(HAZARD, 0.4, 0.5, 0.3), s * 35, 5.4, 1)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 2.2, 2.5))
		dial_frame(_source, swell(t, 0.0, 0.12, 1.5, 1.9))
		var up := land(t, 0.02, 0.36, 0.5) * (1.0 - smoothstep(1.95, 2.3, t))
		var level := smoothstep(0.46, 1.36, t) * 0.35 + clampf((t - 0.46) / 0.90, 0.0, 1.0) * 0.65
		var fall := smoothstep(1.52, 1.82, t)
		_bed.position = spot(0, 0, lerpf(-14.0, 0.0, up))
		_bed.visible = up > 0.01
		# De pie, echada hacia atras; al acabar baja a la casilla.
		var stand := Basis(Vector3.RIGHT, -LEAN)
		var foot := spot(0, 20, 7)
		var sunk := smoothstep(1.42, 1.72, t)
		_tower.transform = Transform3D(stand, foot + stand.y * lerpf(0.0, -(POST + 22) * S, maxf(1.0 - up, sunk)))
		_tower.visible = maxf(1.0 - up, sunk) < 0.99
		var line := foot + stand * (Vector3(0, 2.0 + 72.0 * level, 1.4) * S)
		_bar.transform = Transform3D(stand, _tower.position + stand * (Vector3(0, 2.0 + 72.0 * level, 1.4) * S))
		_bar.visible = _tower.visible
		var made := t > 0.40
		# La carta es horizontal en origen: Z baja hacia su pie.
		var upright := stand * Basis(Vector3.RIGHT, PI / 2)
		var flat := Basis(Vector3.UP, -_roll)
		var turn := Basis(upright.get_rotation_quaternion().slerp(flat.get_rotation_quaternion(), fall))
		var mid := foot + stand * (Vector3(0, 38, 0.6) * S)
		_card.transform = Transform3D(turn, mid.lerp(spot(0, 0, 0.4), fall))
		_card.visible = made and t < FREE
		tune(_card, {"level": level if t < 1.36 else 1.0, "dim": lerpf(0.95, f.shade(), fall)})
		var hot := swell(t, 0.42, 0.50, 1.32, 1.42)
		_line.transform = Transform3D(stand, line)
		Forge.dial(_line, 3.0 * hot)
		_shine.position = line
		Forge.dial(_shine, 0.38 * hot)
		_spark.position = line
		tune(_spark, {"t": t - 0.44 if t < 1.45 else -1.0, "level": (line.y / S)})
		tune(_bits, {"t": t - 0.16, "until": 0.86, "line": line / S})
		_lamp.position = line + Vector3(0, 10, 16) * S
		_lamp.light_energy = 0.5 * hot
		_leds.set_shader_parameter("power", 0.8 + 0.8 * hot)
		Forge.dial(_mark, 1.8 * swell(t, 1.70, 1.80, 1.95, 2.3))
