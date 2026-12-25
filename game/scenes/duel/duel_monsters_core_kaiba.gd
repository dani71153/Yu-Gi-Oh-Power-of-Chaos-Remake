extends RefCounted
## Maquinas de energia y estrellas de los monstruos de Kaiba (Pen de Kaiba, K23): el emisor de potencia, el
## escudo, la moneda, el nucleo giroscopico, las minas de Kuriboh y la camara de Exodia.
## El taller comun es duel_machine_kit_kaiba.gd; quien les da la hora, duel_monster_machines_kaiba.gd.
## Todas se montan como si trabajaran para el jugador de abajo: las del rival son las mismas, giradas.

const Kit := preload("res://scenes/duel/duel_machine_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Digital := preload("res://scenes/duel/duel_digital.gd")
const S := Forge.S


## Emisor de potencia (Witch's Apprentice, Star Boy, Bladefly, Hoshiningen, Milus Radiant, Little
## Chimera, Muka Muka, Castle of Dark Illusions...): el monstruo reparte energia por cables; los que ganan fuerza
## llenan sus barras y los que la pierden se vacian en rojo. `targets`: [[sitio, 1 o -1]]; puede ser el mismo.
class Booster extends Kit:
	const FREE := 1.35
	const ENDS := 2.05
	var _ring: Node3D
	var _fins := []
	var _leds: ShaderMaterial
	var _halos := []
	var _lines := []
	var _bars := []
	var _arrows := []
	var _lamp: OmniLight3D
	var _wisps: MultiMeshInstance3D
	var _core: MeshInstance3D
	var _tubes := []
	var _marks := []


	func _init(forge: Forge, place: Vector2, targets: Array, color: Color) -> void:
		super(forge, place, color)
		_leds = f.lamp_paint(tone.lerp(Color.WHITE, 0.2), 1.5)
		_ring = f.model(["k23 emitter"], _build_ring, Transform3D.IDENTITY, null, [_leds])
		for i in 4: _fins.append(f.model(["k23 fin"], _build_fin, Transform3D.IDENTITY, null, [_leds]))
		for i in 3: _halos.append(f.add(f.frame(Forge.octagon(38, 49, 12), Forge.octagon(36.4, 47.4, 11.4), 0, 1.0, 0.1), f.ray_paint(tone.lerp(Color.WHITE, 0.25)), Transform3D.IDENTITY, null, false))
		for one: Array in targets:
			var to: Vector2 = one[0]
			var good: bool = one[1] > 0
			var ray := tone if good else RED
			var own := to.is_equal_approx(place)
			if not own: _wire(to, good, ray)
			for s: float in [-1.0, 1.0]: _bars.append(gauge(to + Vector2(s * (48.0 if own else 32.5), 0), ray) + [good])
			for k in 3:
				var chevron := sheet([[-17, -5], [0, 7], [17, -5], [17, 1.5], [0, 13.5], [-17, 1.5]], 0.6, 0.1)
				_arrows.append([f.add(chevron, f.ray_paint(ray.lerp(Color.WHITE, 0.2)), Transform3D.IDENTITY, null, false), to, k, good])
			_marks.append(outline(to, ray, Vector2(37, 47)))
		_wisps = cubes(RISE, 110, shades(tone), {"shape": Vector3(36, 46, 90), "power": 0.8}, spot())
		_core = f.halo(spot(0, 0, 40), 170, tone, 0.0)
		_lamp = f.lamp(spot(0, 0, 60), tone, 0.0, 2.0)


	## Cable del emisor a una casilla, con la energia que corre por el.
	func _wire(to: Vector2, good: bool, ray: Color) -> void:
		var side := signf(to.x - at.x)
		var a := at + Vector2(side * 36, 20 if good else -34)
		var b := to + (Vector2(-side * 36, 20) if good else Vector2(-side * 14, 47))
		var points := []
		for k in 25:
			var spot_ := a.lerp(b, k / 24.0)
			points.append(Forge.place(spot_.x, spot_.y, 4.0 + 9.0 * sin(k / 24.0 * PI)))
		_tubes.append(f.add(Forge.hose(points, 2.6, 12), black()))
		_lines.append(trail(points, 4.4, ray.lerp(Color.WHITE, 0.15), 0.5))


	func _build_ring(n: Node3D) -> void:
		f.add(f.frame(Forge.octagon(40, 51, 13), Forge.octagon(31, 42, 9), 0, 6, 2.0), shell(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(36.4, 47.4, 11.6), Forge.octagon(34.8, 45.8, 11), 5, 7.2, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]: put(n, f.box(16, 9, 10, 3), dark(), sx * 32, 4, sy * 43, Basis(Vector3.UP, -sx * sy * 0.78))
			put(n, f.box(8, 7, 18, 2), steel(), sx * 39, 4, 20)


	func _build_fin(n: Node3D) -> void:
		# Aleta de pie en el origen, mirando a -Z (hacia la carta).
		put(n, sheet([[-7, 0], [7, 0], [5.6, 26], [2.6, 34], [-2.6, 34], [-5.6, 26]], 4.6, 1.2), shell(), 0, 0, 0, UPRIGHT)
		put(n, sheet([[-2.4, 4], [2.4, 4], [1.6, 28], [-1.6, 28]], 6.0, 0.4), f.slot(0), 0, 0, 0, UPRIGHT, false)
		f.rod(Vector3(-7, 1, 0) * S, Vector3(7, 1, 0) * S, 3.0, dark(), n)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 1.75, 2.05))
		var up := land(t, 0.02, 0.28, 0.5) * (1.0 - smoothstep(1.65, 1.95, t))
		_ring.position = spot(0, 0, lerpf(-10, 0, up))
		_ring.visible = up > 0.01
		var open := land(t, 0.20, 0.44, 1.2) * (1.0 - smoothstep(1.55, 1.75, t))
		for i in 4:
			var s := -1.0 if i % 2 == 0 else 1.0
			var end := -1.0 if i < 2 else 1.0
			_fins[i].transform = Transform3D(Basis(Vector3.UP, -s * end * 0.78 + (PI if end < 0 else 0.0)) * Basis(Vector3.RIGHT, lerpf(-1.4, 0.42, open)), spot(s * 33, end * 44, lerpf(-6, 7, up)))
			_fins[i].visible = up > 0.05
		for i in 3:
			var u := fposmod(t * 1.5 + i / 3.0, 1.0)
			_halos[i].transform = Transform3D(Basis.from_scale(Vector3(1 + 0.25 * u, 1, 1 + 0.25 * u)), spot(0, 0, 8 + 60 * u))
			Forge.dial(_halos[i], 1.5 * (1.0 - u) * swell(t, 0.36, 0.55, 1.35, 1.6))
		for i in _lines.size():
			_tubes[i].visible = up > 0.5
			tune(_lines[i], {"head": fposmod((t - 0.46) * 2.1, 1.5)})
			Forge.dial(_lines[i], 1.8 * swell(t, 0.46, 0.55, 1.3, 1.5))
		for mark: MeshInstance3D in _marks: Forge.dial(mark, 1.3 * swell(t, 0.55, 0.7, 1.4, 1.65))
		var fill := smoothstep(0.66, 1.20, t) * 7.0
		for i in _bars.size():
			var good: bool = _bars[i][2]
			var late := 0.03 * (i / 2)
			# El que gana se llena desde abajo; el que pierde se vacia desde arriba.
			pose_gauge(_bars[i], land(t, 0.10 + late, 0.34 + late, 0.5) * (1.0 - smoothstep(1.6, 1.85, t)), func(k: int) -> float: return clampf(fill - k, 0.0, 1.0) if good else 1.0 - 0.94 * clampf(fill * 0.72 - k, 0.0, 1.0))
		for one: Array in _arrows:
			var u := fposmod(t * 1.7 + one[2] / 3.0, 1.0)
			var dir := 1.0 if one[3] else -1.0
			var b := Basis.IDENTITY if one[3] else Basis(Vector3.UP, PI)
			one[0].transform = Transform3D(b, Forge.place(one[1].x, one[1].y + dir * lerpf(26, -26, u), 8.0))
			Forge.dial(one[0], 1.5 * sin(u * PI) * swell(t, 0.62, 0.76, 1.35, 1.55))
		tune(_wisps, {"t": t, "on": swell(t, 0.3, 0.5, 1.3, 1.6)})
		Forge.dial(_core, 0.26 * swell(t, 0.36, 0.6, 1.3, 1.6))
		_leds.set_shader_parameter("power", 1.0 + 0.9 * open)
		_lamp.light_energy = 0.24 * open


## Escudo de celdas (Sanga, Kazejin, Suijin; Electric Lizard, Invitation to a Dark Sleep, The Unhappy
## Maiden): tres proyectores levantan un escudo de hexagonos; el ataque choca y el atacante se apaga.
## Trueno amarillo, viento verde, agua azul. Sin atacante (`foe` INF) solo cierra el paso.
class Dome extends Kit:
	const FREE := 1.30
	const ENDS := 2.0
	const RAD := 120.0
	const AXIS := Vector3(0, 0.90, -0.436)
	var _cells := []
	var _posts := []
	var _leds: ShaderMaterial
	var _bolts := []
	var _card: MeshInstance3D            # el atacante, si esta en la mesa
	var _bars := []
	var _lamp: OmniLight3D
	var _spark: MultiMeshInstance3D
	var _hit: MeshInstance3D
	var _rays := []
	var _mid: Vector3
	var _foe: Vector2
	var _wave: MeshInstance3D
	var _shot: MeshInstance3D
	const PANE := """
	shader_type spatial;
	render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
	uniform vec3 tone : source_color;
	uniform float power = 0.1;
	void fragment() { ALBEDO = tone * power; ALPHA = 0.55; }
	"""


	func _init(forge: Forge, place: Vector2, foe: Vector2, texture: Texture2D, roll: float, color: Color) -> void:
		super(forge, place, color)
		_foe = foe
		_leds = f.lamp_paint(tone, 1.5)
		if texture != null: _card = sick(texture, foe, roll)
		var axis := AXIS
		var u := Vector3.RIGHT
		var v := axis.cross(u).normalized()
		_mid = spot(0, 2, 40 - 108)
		for q in range(-4, 5):
			for r in range(-2, 3):
				var p := Vector2(q * 1.5, (r + (0.5 if absi(q) % 2 == 1 else 0.0)) * 1.732) * 12.6
				if pow(p.x / 80.0, 2) + pow(p.y / 34.0, 2) > 1.0: continue
				var d := (axis * RAD + u * p.x + v * p.y).normalized()
				var x := (Vector3.RIGHT - d * d.x).normalized()
				var hub := f.hub(_mid + d * RAD * S)
				hub.basis = Basis(x, d, x.cross(d))
				f.model(["k23 cell"], func(n: Node3D) -> void: f.add(f.frame(Forge.ngon(12.2, 6), Forge.ngon(10.2, 6), -1.2, 2.6, 0.7), shell(), Transform3D.IDENTITY, n), Transform3D.IDENTITY, hub)
				var rim := f.add(f.frame(Forge.ngon(10.3, 6), Forge.ngon(9.0, 6), 0.8, 2.2, 0.1), f.lamp_paint(tone, 0.6), Transform3D.IDENTITY, hub, false)
				var pane := f.add(f.prism(Forge.ngon(9.2, 6), 0, 0.8, 0.1, true), f.paint(PANE, {"tone": tone}), Transform3D.IDENTITY, hub, false)
				_cells.append([hub, rim, pane, p.length(), d])
		for i in 3:
			var x := (i - 1) * 100.0
			var h := f.model(["k23 projector"], _build_post, Transform3D(Basis(Vector3.UP, -x * 0.006), spot(x, -52.0)), null, [_leds])
			_posts.append(h)
			_rays.append(laser(0.8, tone.lerp(Color.WHITE, 0.3)))
		for i in 5: _bolts.append(bolt(Vector3.ZERO, Vector3.ONE, 8.0, 2.4, tone))
		if foe != Vector2.INF:
			for s: float in [-1.0, 1.0]: _bars.append(gauge(foe + Vector2(s * 34, 0), RED))
		_spark = sparks(160, _mid + axis * RAD * S, {"tone": tone, "until": 0.10, "life": 0.5, "way": axis, "spread": 0.9, "reach": 90.0, "wide": 0.5})
		_hit = f.halo(_mid + axis * (RAD + 4) * S, 110, tone, 0.0)
		_shot = laser(2.6, Color(0.45, 0.75, 1.0))
		_lamp = f.lamp(spot(0, -40, 80), tone, 0.0, 1.8)


	func _build_post(n: Node3D) -> void:
		f.add(f.prism(Forge.ngon(12, 8, PI / 8), 0, 6, 2.0), shell(), Transform3D.IDENTITY, n)
		f.add(f.tube(8, 6.5, 12, 24), dark(), Transform3D(Basis.IDENTITY, Vector3(0, 11, 0) * S), n)
		f.add(f.ring(8.0, 1.0, 28), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 9, 0) * S), n, false)
		f.add(f.frame(Forge.ngon(8.6, 8, PI / 8), Forge.ngon(5, 8, PI / 8), 16, 22, 1.4), shell(), Transform3D.IDENTITY, n)
		f.add(ball(5.0, 20), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 20, 0) * S), n, false)
		for i in 4:
			var a := i * PI / 2 + PI / 4
			put(n, f.box(3, 14, 4, 0.8), hazard() if i < 2 else steel(), cos(a) * 9, 9, sin(a) * 9, Basis(Vector3.UP, -a))


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.18, 1.7, 2.0))
		var up := land(t, 0.02, 0.26, 0.5) * (1.0 - smoothstep(1.62, 1.9, t))
		for i in 3:
			_posts[i].position.y = lerpf(-26, 0, up) * S
			_posts[i].visible = up > 0.01 and i != 1
		var hit := t - 0.78
		for one: Array in _cells:
			var grow := land(t, 0.26 + one[3] * 0.0042, 0.40 + one[3] * 0.0042, 1.6) * (1.0 - smoothstep(1.42 + one[3] * 0.002, 1.58 + one[3] * 0.002, t))
			one[0].scale = Vector3.ONE * maxf(grow, 0.001)
			one[0].visible = grow > 0.01
			var ring_ := exp(-pow((one[3] - hit * 190.0) / 11.0, 2.0)) if hit > 0.0 else 0.0
			var core := exp(-one[3] / 13.0) * exp(-maxf(hit, 0.0) * 3.0) * (1.0 if hit > 0.0 else 0.0)
			Forge.dial(one[1], 0.7 + 1.5 * ring_ + 1.2 * core)
			Forge.dial(one[2], 0.07 + 0.45 * ring_ + 0.5 * core)
		for i in 3:
			stretch(_rays[i], _posts[i].position + Vector3(0, 20, 0) * S, _mid + (AXIS * RAD + Vector3((i - 1) * 62.0, 0, 0)) * S)
			Forge.dial(_rays[i], 1.1 * swell(t, 0.24, 0.34, 1.3, 1.5) if i != 1 else 0.0)
		tune(_spark, {"t": hit})
		Forge.dial(_hit, 0.35 * swell(t, 0.76, 0.80, 0.86, 1.06))
		if _foe != Vector2.INF: _drain(t, up)
		_leds.set_shader_parameter("power", 1.0 + 0.9 * up)
		_lamp.light_energy = 0.10 * up + 0.16 * swell(t, 0.76, 0.82, 1.2, 1.45)


	## El ataque choca y el atacante se queda sin fuerza.
	func _drain(t: float, up: float) -> void:
		var wall := _mid + AXIS * (RAD + 3) * S
		stretch(_shot, Forge.place(_foe.x, _foe.y, 14), wall)
		Forge.dial(_shot, 1.4 * swell(t, 0.70, 0.76, 0.86, 0.96))
		for i in _bolts.size():
			var k := i - 2
			tune(_bolts[i], {"t": t, "a": wall / S + Vector3(k * 14, 4 - absi(k) * 3, 0), "b": Forge.place(_foe.x + k * 9, _foe.y - 6 + 12 * absi(k), 4) / S})
			Forge.dial(_bolts[i], 0.9 * swell(t, 0.80, 0.84, 1.30, 1.45))
		var dead := smoothstep(0.86, 1.22, t)
		if _card != null: tune(_card, {"dead": dead * 0.86, "dim": lerpf(f.shade(), 1.0, up)})
		for bar: Array in _bars: pose_gauge(bar, land(t, 0.12, 0.36, 0.5) * (1.0 - smoothstep(1.5, 1.78, t)), func(k: int) -> float: return 1.0 - clampf(dead * 7.0 - k, 0.0, 1.0))


## Moneda de Kaiba Corp (Time Wizard con su reloj; Goddess of Whim y Jirai Gumo sin el). La moneda
## sube dando vueltas, cae y se enciende la mitad que salio: arriba, azul, si se acierta; abajo, roja, si no.
class Coin extends Kit:
	const FALLS := 1.22                # la moneda se para
	const FREE := 1.50
	const ENDS := 2.3
	const RR := 96.0
	var _dial: Node3D
	var _coin: Node3D
	var _leds: ShaderMaterial
	var _hands := []
	var _half := []
	var _marks := []
	var _trail: MeshInstance3D
	var _lamp: OmniLight3D
	var _wave := []
	var _spark: MultiMeshInstance3D
	var _glow: MeshInstance3D
	var _from: Vector2
	var _win: bool
	var _rise: MultiMeshInstance3D
	var _near: OmniLight3D


	func _init(forge: Forge, place: Vector2, from: Vector2, dial: bool, win: bool) -> void:
		super(forge, place, GILT)
		_from = from
		_win = win
		var side := Digital.CYAN if win else RED
		_leds = f.lamp_paint(GILT, 1.3)
		_dial = f.model(["k23 dial", dial], _build_dial.bind(dial), Transform3D.IDENTITY, null, [_leds])
		_coin = f.model(["k23 coin"], _build_coin, Transform3D.IDENTITY)
		if dial: _build_face()
		_trail = trail(arc(Forge.place(from.x, from.y, 10), spot(0, 0, 20), 118), 5.0, GILT, 0.8)
		for i in 3: _wave.append(f.add(f.frame(Forge.ngon(100, 64), Forge.ngon(96, 64), 0, 1.4, 0.1), f.ray_paint(side.lerp(Color.WHITE, 0.3)), Transform3D(Basis.IDENTITY, spot(0, 0, 4)), null, false))
		_spark = sparks(120, spot(0, 0, 12), {"tone": GILT, "until": 0.05, "life": 0.5, "reach": 100.0, "spread": 1.0, "wide": 0.5})
		_glow = f.halo(spot(0, 0, 16), 170, GILT, 0.0)
		_rise = cubes(RISE, 110, shades(side), {"shape": Vector3(80, 44, 90) if dial else Vector3(40, 40, 90), "power": 0.8}, spot(0, (-52 if win else 52) if dial else 0, 4))
		_lamp = f.lamp(spot(0, 0, 90), GILT, 0.0, 2.2)
		_near = f.lamp(Vector3.ZERO, Color(1.0, 0.86, 0.6), 0.0, 1.0)


	## Agujas, esfera de barras y minutos.
	func _build_face() -> void:
		for i in 2: _hands.append(f.model(["k23 hand", i], _build_hand.bind(58.0 if i == 0 else 78.0, 5.0 if i == 0 else 3.2), Transform3D.IDENTITY, null, [_leds]))
		# Esfera de barras: media de cada color.
		for i in 40:
			var a := (i + 0.5) * TAU / 40
			var top_ := sin(a) < 0.0
			var bar := f.add(sheet([[-2.6, 0], [2.6, 0], [4.2, 24], [-4.2, 24]], 1.8, 0.5), f.lamp_paint(Digital.CYAN if top_ else RED, 0.2), Transform3D(Basis(Vector3.UP, -a - PI / 2) , spot(cos(a) * 47, sin(a) * 47, 7.0)), null, false)
			_half.append([bar, top_, a])
		for i in 60:
			var a := i * TAU / 60
			_marks.append(f.add(f.box(1.6 if i % 5 else 3.4, 1.0, 5.0 if i % 5 else 9.0, 0.4), f.lamp_paint(GILT, 0.2), Transform3D(Basis(Vector3.UP, -a + PI / 2), spot(cos(a) * 81, sin(a) * 81, 7.6)), null, false))


	func _build_dial(n: Node3D, whole: bool) -> void:
		f.add(f.frame(Forge.ngon(44, 40), Forge.ngon(39, 40), 5, 10, 1.6), steel(), Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.ngon(39, 40), 5, 7, 0.6), black(), Transform3D.IDENTITY, n)
		if not whole: return
		f.add(f.frame(Forge.ngon(RR + 6, 48), Forge.ngon(RR - 8, 48), 0, 9, 2.4), shell(), Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.ngon(RR - 7, 48), 0, 6, 0.6), dark(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(RR - 8.6, 48), Forge.ngon(RR - 10, 48), 6, 8, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		for i in 12:
			var a := i * TAU / 12
			var big := i % 3 == 0
			put(n, f.box(15 if big else 8, 6 if big else 4, 12 if big else 7, 2.4), (hazard() if big else steel()), cos(a) * (RR - 1), 9, sin(a) * (RR - 1), Basis(Vector3.UP, -a))
		for s: float in [-1.0, 1.0]: put(n, f.box(33, 1.6, 2.2, 0.6), chrome(), s * 60, 6.6, 0)


	func _build_hand(n: Node3D, long: float, wide: float) -> void:
		put(n, sheet([[-wide, -14], [wide, -14], [wide * 0.8, long * 0.7], [0, long], [-wide * 0.8, long * 0.7]], 2.4, 0.8), chrome(), 0, 0, 0)
		put(n, sheet([[-wide * 0.3, -6], [wide * 0.3, -6], [wide * 0.2, long * 0.7], [-wide * 0.2, long * 0.7]], 3.0, 0.2), f.slot(0), 0, 0, 0, Basis.IDENTITY, false)


	func _build_coin(n: Node3D) -> void:
		var gold := f.metal(Color(0.95, 0.66, 0.20), 0.20, 0.30, 1.0)
		var deep := f.metal(Color(0.80, 0.50, 0.14), 0.30, 0.45, 1.0)
		f.add(f.prism(Forge.ngon(31, 48), -2.6, 2.6, 0.6, true), deep, Transform3D.IDENTITY, n)
		for s: float in [-1.0, 1.0]:
			var side := Basis.IDENTITY if s > 0 else Basis(Vector3.BACK, PI)
			f.add(f.frame(Forge.ngon(33, 48), Forge.ngon(28, 48), 0, 4.6, 1.2), gold, Transform3D(side, Vector3.ZERO), n)
			f.add(f.frame(Forge.ngon(25.6, 48), Forge.ngon(24.4, 48), 0, 3.6, 0.3), gold, Transform3D(side, Vector3.ZERO), n)
		for i in 48:
			var a := i * TAU / 48
			put(n, f.box(1.0, 7.2, 2.0, 0.3), gold, cos(a) * 33, 0, sin(a) * 33, Basis(Vector3.UP, -a))
		word(n, "KC", Vector3(0, 3.6, 0), 24, 2.4, gold, 9.0, Basis.IDENTITY)
		for i in 2: put(n, f.box(36, 2.2, 7, 1.4), gold, 0, -3.4, 0, Basis(Vector3.UP, PI / 4 + i * PI / 2))


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 2.0, 2.3))
		var up := land(t, 0.02, 0.30, 0.4) * (1.0 - smoothstep(1.9, 2.2, t))
		var y := lerpf(-14, 0, up)
		_dial.position = spot(0, 0, y)
		_dial.visible = up > 0.01
		var fly_ := clampf((t - 0.30) / 0.92, 0.0, 1.0)
		var won := smoothstep(FALLS, 1.32, t)
		var hop := absf(sin((t - 1.22) * 22.0)) * exp(-(t - 1.22) * 16.0) * 10.0 if t > 1.22 else 0.0
		var at_ := bow(Forge.place(_from.x, _from.y, 10), spot(0, 0, 13), 118, fly_) + Vector3(0, hop, 0) * S
		var turns := fly_ * TAU * 4.0
		_coin.transform = Transform3D(Basis(Vector3.RIGHT, turns) * Basis.from_scale(Vector3.ONE * lerpf(0.55, 1.0, smoothstep(0.0, 0.2, fly_))), at_)
		_coin.visible = t > 0.28 and up > 0.3
		_near.position = at_ + Vector3(0.12, 0.55, 0.30)
		_near.light_energy = 1.0 if _coin.visible else 0.0
		tune(_trail, {"head": fly_ + 0.02})
		Forge.dial(_trail, 0.9 * swell(t, 0.32, 0.4, 1.05, 1.22))
		if not _hands.is_empty(): _pose_face(t, y, up, won)
		for i in 3:
			var u := clampf((t - 1.24 - i * 0.09) / 0.5, 0.0, 1.0)
			_wave[i].scale = Vector3(0.3 + 1.7 * u, 1, 0.3 + 1.7 * u)
			Forge.dial(_wave[i], 1.3 * (1.0 - u) if u > 0.0 else 0.0)
		tune(_spark, {"t": t - 1.22})
		tune(_rise, {"t": t, "on": swell(t, 1.24, 1.4, 1.8, 2.0)})
		Forge.dial(_glow, 0.55 * swell(t, 1.18, 1.26, 1.4, 1.8))
		_leds.set_shader_parameter("power", 1.3)
		_lamp.light_energy = 0.07 * up + 0.12 * swell(t, 1.2, 1.26, 1.5, 1.9)


	func _pose_face(t: float, y: float, up: float, won: float) -> void:
		var whirl := t * 9.0 if t < 1.22 else 1.22 * 9.0
		var stop := smoothstep(1.0, 1.30, t)
		for i in 2:
			var free_ := (-whirl if i == 0 else -whirl * 1.9)
			var b := Basis(Vector3.UP, lerp_angle(free_, 0.0 if _win else PI, stop))
			_hands[i].transform = Transform3D(b, spot(0, 0, y + 9 + i * 2))
			_hands[i].visible = up > 0.3
		for one: Array in _half:
			var near_ := pow(maxf(cos((one[2] + PI / 2 - fposmod(whirl, TAU)) / 2.0), 0.0), 14.0)
			one[0].position.y = (y + 7.0) * S
			one[0].visible = up > 0.1
			one[0].material_override.set_shader_parameter("power", lerpf(0.14 + 0.9 * near_, 1.25 if one[1] == _win else 0.05, won))
		for i in 60:
			var a := i * TAU / 60
			var m: MeshInstance3D = _marks[i]
			m.position.y = (y + 7.6) * S
			m.visible = up > 0.1
			var near_ := pow(maxf(cos((a + PI / 2 - fposmod(whirl * 1.9, TAU)) / 2.0), 0.0), 40.0)
			m.material_override.set_shader_parameter("power", 0.25 + 2.0 * near_ * (1.0 - won) + (1.5 * won if (sin(a) < 0.0) == _win else 0.0))


## Nucleo giroscopico (Cyber Jar; Morphing Jar con las manos): tres aros giran alrededor de una esfera
## que se traga a todos los monstruos, o las dos manos. Luego se apaga y suelta las cartas nuevas.
class Reactor extends Kit:
	const HOLD := 1.33                 # ya se lo ha tragado todo; espera a la primera carta
	const BURST := 1.36
	const EACH := 0.13                 # entre una carta que suelta y la siguiente
	const SHOW := 0.45                 # lo que se ven todas juntas
	const LEAVE := 0.40                # y lo que tardan en irse a la mano
	var _rings := []
	var _core: MeshInstance3D
	var _glass: MeshInstance3D
	var _base: Node3D
	var _leds: ShaderMaterial
	var _cards := []
	var _bits := []
	var _halo: MeshInstance3D
	var _lamp: OmniLight3D
	var _hand := []                    # {card, frame, start, spot, goal, side}
	var _away := 1.0e6                 # hora a la que se van
	var spare := 0.0                   # segundos esperando al motor: los aros giran y los cubos acaban de entrar
	var _pulse := 1.0e6                # hora de la ultima que salio
	var _bolts := []
	var _waves := []
	var _whirl: MultiMeshInstance3D
	var _dark: MeshInstance3D
	const HIGH := 58.0


	func _init(forge: Forge, place: Vector2, on: Array) -> void:
		super(forge, place, Color(0.35, 0.62, 1.0))
		_leds = f.lamp_paint(tone, 1.5)
		_base = f.model(["k23 cradle"], _build_base, Transform3D.IDENTITY, null, [_leds])
		for i in 3: _rings.append(f.model(["k23 gimbal", i], _build_ring.bind(33.0 + i * 9.5), Transform3D.IDENTITY, null, [_leds]))
		_dark = f.add(ball(18, 36), f.glow(Color(0.002, 0.003, 0.01), 1.0), Transform3D.IDENTITY, null, false)
		_glass = f.add(ball(25, 40), f.paint(GLASS, {"tone": tone}), Transform3D.IDENTITY, null, false)
		_core = f.halo(Vector3.ZERO, 100, tone, 0.0)
		_halo = f.halo(Vector3.ZERO, 320, tone.lerp(Color.WHITE, 0.3), 0.0)
		# {texture, at (en el aire si esta en una mano), roll}
		for one: Dictionary in on:
			var home: Vector3 = one["at"]
			_cards.append([flying(one["texture"]), home, float(one["roll"])])
			_bits.append(shred(one["texture"], place, one["roll"], place, {"melt": 0.45, "trip": 0.6, "arch": 26.0, "from": home / S, "goal": spot(0, 0, HIGH) / S}))
			_bolts.append(bolt(Vector3.ZERO, Vector3.ONE, 7.0, 2.4, tone))
		for i in 3: _waves.append(f.add(f.frame(Forge.ngon(100, 64), Forge.ngon(96, 64), 0, 1.0, 0.1), f.ray_paint(tone.lerp(Color.WHITE, 0.3)), Transform3D(Basis.IDENTITY, spot(0, 0, 6)), null, false))
		_whirl = cubes(WHIRL, 160, shades(tone), {"shape": Vector3(100, 40, 60), "power": 0.8}, spot())
		_lamp = f.lamp(spot(0, 0, 100), tone, 0.0, 2.6)


	## Suelta una carta hacia la fila de su lado (`side` 1, abajo).
	func deal(front: Texture2D, back: Texture2D, k: int, side: float, start: float) -> void:
		var frame := f.add(f.frame(Forge.octagon(28, 39, 5), Forge.octagon(26, 37, 4.4), -0.4, 0.4, 0.1), f.ray_paint(JADE if side > 0.0 else tone), Transform3D.IDENTITY, null, false)
		_hand.append({"card": flying(front, back), "frame": frame, "start": start, "spot": spot((k - 2) * 66.0, side * 58.0, 26), "goal": spot((k - 2) * 66.0, side * 290.0, 26), "side": side})
		_pulse = start


	## Las que se ven se van a la mano a esa hora.
	func send(when: float, goals: Array) -> void:
		_away = when
		for i in mini(goals.size(), _hand.size()): _hand[i]["goal"] = goals[i]


	func _build_base(n: Node3D) -> void:
		f.add(f.frame(Forge.ngon(44, 32), Forge.ngon(33, 32), 0, 8, 2.4), shell(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(39.6, 32), Forge.ngon(37.6, 32), 7, 9.4, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		f.add(f.prism(Forge.ngon(33, 32), 0, 4, 1), dark(), Transform3D.IDENTITY, n)
		for i in 4:
			var a := i * PI / 2 + PI / 4
			var way := Vector3(cos(a), 0, sin(a))
			put(n, f.box(16, 12, 13, 3), dark(), way.x * 44, 6, way.z * 44, Basis(Vector3.UP, -a))
			put(n, f.box(7, 1.4, 8, 1), hazard(), way.x * 44, 12.6, way.z * 44, Basis(Vector3.UP, -a))
			f.rod((way * 46 + Vector3(0, 10, 0)) * S, (way * 55 + Vector3(0, 40, 0)) * S, 2.6, steel(), n)
			f.rod((way * 55 + Vector3(0, 40, 0)) * S, (way * 53 + Vector3(0, HIGH, 0)) * S, 3.4, chrome(), n)


	func _build_ring(n: Node3D, radius: float) -> void:
		f.add(f.frame(Forge.ngon(radius + 3.4, 56), Forge.ngon(radius - 1.6, 56), -2.8, 2.8, 1.0), shell(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(radius + 3.4, 56), Forge.ngon(radius - 1.6, 56), -2.8, 2.8, 1.0), shell(), Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO), n)
		for s: float in [-1.0, 1.0]: f.add(f.frame(Forge.ngon(radius + 1.6, 56), Forge.ngon(radius + 0.2, 56), 2.4, 3.4, 0.1), f.slot(0), Transform3D(Basis.IDENTITY if s > 0 else Basis(Vector3.RIGHT, PI), Vector3.ZERO), n, false)
		for i in 8:
			var a := i * TAU / 8
			put(n, f.box(8, 8, 9, 2), dark() if i % 2 else hazard(), cos(a) * (radius + 1), 0, sin(a) * (radius + 1), Basis(Vector3.UP, -a))


	func pose(t: float) -> void:
		power(smoothstep(0.0, 0.2, t) * (1.0 - 0.35 * smoothstep(1.4, 1.8, t)) * (1.0 - smoothstep(_away + 0.1, _away + LEAVE + 0.3, t)))
		var up := land(t, 0.02, 0.34, 0.5) * (1.0 - smoothstep(_away, _away + 0.3, t))
		var mid := spot(0, 0, lerpf(-50, HIGH, up))
		_base.position = spot(0, 0, lerpf(-64, 0, up))
		_base.visible = up > 0.01
		var spin := t * 3.0 + 5.0 * pow(clampf(t - 0.3, 0.0, BURST - 0.3), 2.0) + 9.0 * spare
		var run := t + spare
		for i in 3:
			var b := Basis(Vector3(1, 0, 0.0).rotated(Vector3.UP, i * 1.05), 0.35 + spin * (0.55 + 0.22 * i)) * Basis(Vector3.UP, spin * 0.4)
			_rings[i].transform = Transform3D(b, mid)
			_rings[i].visible = up > 0.05
		var eat := swell(t, 0.42, 0.7, 1.22, 1.36)
		for item: MeshInstance3D in [_dark, _glass, _core]: item.position = mid
		_dark.scale = Vector3.ONE * (0.7 + 0.45 * eat)
		_dark.visible = up > 0.1
		Forge.dial(_glass, 1.5 * up)
		Forge.dial(_core, (0.35 + 0.5 * eat) * up)
		var step := 0.30 / maxf(_cards.size(), 6.0)
		for i in _cards.size():
			var one: Array = _cards[i]
			var start := 0.34 + i * step
			var lift := smoothstep(start, start + 0.34, t)
			var gone := clampf((t - start - 0.22) / 0.45, 0.0, 1.0)
			var home: Vector3 = one[1]
			var tip := Vector3(spot().z - home.z, 0, home.x - spot().x).normalized()
			var pose_ := Basis(tip, -0.55 * lift) * Basis(Vector3.UP, 0.2 * lift - float(one[2]))
			var now_ := home.lerp(mid, 0.22 * lift) + Vector3(0, 20, 0) * S * lift
			one[0].transform = Transform3D(pose_, now_)
			one[0].visible = gone < 1.0
			for c: MeshInstance3D in one[0].get_children(): tune(c, {"still": 1.0, "dim": lerpf(f.shade(), 1.0, lift), "gone": gone, "edge": tone})
			tune(_bits[i], {"t": run - start - 0.22, "from": now_ / S, "pose": pose_, "goal": mid / S})
			_bits[i].visible = t > start + 0.22
			tune(_bolts[i], {"t": t, "a": mid / S, "b": now_ / S})
			Forge.dial(_bolts[i], 1.1 * swell(t, start, start + 0.1, start + 0.5, start + 0.65))
		tune(_whirl, {"t": -run, "on": eat})
		var burst := t - BURST
		Forge.dial(_halo, (0.9 * exp(-burst * 8.0) if burst > 0.0 else 0.0) + (0.3 * exp(-(t - _pulse) * 9.0) if t > _pulse else 0.0))
		for i in 3:
			var u := clampf((burst - 0.07 * i) / 0.5, 0.0, 1.0)
			_waves[i].scale = Vector3(0.2 + 2.0 * sqrt(u), 1, 0.2 + 2.0 * sqrt(u))
			Forge.dial(_waves[i], 1.2 * (1.0 - u) if u > 0.0 else 0.0)
		for one: Dictionary in _hand: _pose_dealt(one, t)
		_leds.set_shader_parameter("power", 1.0 + 1.0 * eat)
		_lamp.light_energy = 0.14 * up + 0.12 * eat + (0.5 * exp(-burst * 5.0) if burst > 0.0 else 0.0)


	func _pose_dealt(one: Dictionary, t: float) -> void:
		var start: float = one["start"]
		var side: float = one["side"]
		var u := land(t, start, start + 0.26, 0.7)
		var turn := smoothstep(start + 0.10, start + 0.28, t)
		var leave := smoothstep(_away, _away + LEAVE, t)
		var lean := Basis(Vector3.RIGHT, 0.12 * side)
		var c: Node3D = one["card"]
		c.transform = Transform3D((lean * Basis(Vector3.UP, 0.0 if side > 0.0 else PI) * Basis(Vector3.BACK, PI * (1.0 - turn))).scaled(Vector3.ONE * (0.2 + 0.9 * clampf(u, 0.0, 1.1))), bow(spot(0, 0, HIGH).lerp(one["spot"], u), one["goal"], 30.0, leave))
		c.visible = t > start and leave < 1.0
		bright(c, 1.0, 1.0)
		one["frame"].transform = Transform3D(lean.scaled(Vector3.ONE * 1.1), one["spot"] - Vector3(0, 1.5, 0) * S)
		Forge.dial(one["frame"], 1.5 * smoothstep(start + 0.28, start + 0.36, t) * (1.0 - smoothstep(_away - 0.1, _away + 0.05, t)))


## Kuriboh: la carta sale de la mano y se multiplica en un campo de minas que flota delante de tus
## LP. El ataque choca, las minas estallan en cadena y no te quita nada.
class Mines extends Kit:
	const HOLD := 0.72                 # las minas ya flotan; el golpe espera al motor
	const FREE := 1.25
	const ENDS := 2.0
	var _mines := []
	var _leds: ShaderMaterial
	var _shot: MeshInstance3D
	var _core: MeshInstance3D
	var _lamp: OmniLight3D
	var _balls := []
	var _spark: MultiMeshInstance3D
	var _smoke: MultiMeshInstance3D
	var _hit: MeshInstance3D
	var _card: Node3D
	var _links := []
	var _foe: Vector2
	var _from: Vector3
	var _trails := []


	func _init(forge: Forge, place: Vector2, foe: Vector2, texture: Texture2D) -> void:
		super(forge, place, Color(1.0, 0.52, 0.12))
		_foe = foe
		_from = Forge.place(525, 540, 40)
		_leds = f.lamp_paint(tone, 1.6)
		_card = flying(texture)
		var rows := [[-2, 7], [-1, 8], [0, 9], [1, 8]]
		f._rng.seed = 5
		for row: Array in rows:
			for k: int in row[1]:
				var x: float = (k - (row[1] - 1) / 2.0) * 27.0
				var z: float = row[0] * 25.0 + 6.0 * cos(x * 0.03)
				var h := 26.0 + 10.0 * cos(x * 0.022) + 4.0 * (f._rng.randf() - 0.5)
				var m := f.model(["k23 mine"], _build_mine, Transform3D.IDENTITY, null, [_leds])
				_mines.append([m, Vector3(x, h, z), f._rng.randf(), Vector2(x, z + 50).length()])
		for i in 12:
			var one: Array = _mines[(i * 5 + 2) % _mines.size()]
			_balls.append([fireball(13.0, i * 1.9), one])
		for i in _mines.size() - 1:
			if (_mines[i][1] - _mines[i + 1][1]).length() < 40: _links.append([i, i + 1, laser(0.45, tone)])
		for l: Array in _links: l[2].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for i in 5: _trails.append(trail(arc(_from, spot((i - 2) * 46.0, 0, 30), 46), 2.2, tone, 0.6))
		_shot = laser(5.0, Color(0.55, 0.85, 1.0))
		_core = f.halo(Vector3.ZERO, 90, Color(0.6, 0.85, 1.0), 0.0)
		_hit = f.halo(spot(0, -54, 34), 190, Color(1.0, 0.8, 0.5), 0.0)
		_spark = sparks(260, spot(0, -48, 30), {"tone": AMBER, "until": 0.22, "life": 0.6, "reach": 130.0, "spread": 1.1, "wide": 0.6})
		_smoke = smoke(46, spot(0, -20, 18), {"tone": Color(0.24, 0.22, 0.24), "ring": 44.0, "until": 0.35, "life": 0.9, "climb": 36.0, "drift": 40.0, "size": 40.0, "power": 0.42})
		_lamp = f.lamp(spot(0, -20, 90), tone, 0.0, 2.4)


	func _build_mine(n: Node3D) -> void:
		var skin := f.metal(Color(0.46, 0.30, 0.19), 0.32, 0.5, 0.8)
		f.add(ball(8.4, 24), skin, Transform3D.IDENTITY, n)
		f.add(f.tube(8.9, 8.9, 3.0, 28), dark(), Transform3D.IDENTITY, n)
		f.add(f.ring(8.9, 0.5, 28), f.slot(0), Transform3D.IDENTITY, n, false)
		for p: Vector3 in globe(14):
			if absf(p.y) < 0.24: continue
			f.add(f.tube(1.7, 1.2, 3.6, 10), chrome(), Transform3D(Forge.span(Vector3.ZERO, p).basis, p * 9.2 * S), n)
		f.add(f.frame(Forge.ngon(4.4, 12), Forge.ngon(2.8, 12), 7.0, 8.8, 0.5), shell(), Transform3D.IDENTITY, n)
		f.add(ball(2.6, 14), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 7.4, 0) * S), n, false)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.18, 1.7, 2.0))
		var hit := t - 0.86
		var up := smoothstep(0.02, 0.18, t)
		_card.transform = Transform3D(toward(0.6).scaled(Vector3.ONE * 1.1), Forge.place(525, lerpf(590, 540, up), 36))
		_card.visible = t < 0.42
		for c: MeshInstance3D in _card.get_children(): tune(c, {"still": 1.0, "dim": 1.0, "edge": tone, "gone": clampf((t - 0.18) / 0.22, 0.0, 1.0)})
		var nose := spot(0, -50, 34)
		for i in _mines.size():
			var one: Array = _mines[i]
			var start: float = 0.18 + 0.12 * one[2] + absf(one[1].x) * 0.0007
			var u := land(t, start, start + 0.26, 0.9)
			var burst: float = hit - 0.02 - one[3] * 0.0032
			var bob := Vector3(0, 1.6 * sin(t * 6.0 + one[2] * 9.0), 0)
			var at_ := bow(_from, spot() + (one[1] + bob) * S, 40.0 * (1.0 - clampf(u, 0, 1)), u)
			one[0].transform = Transform3D(Basis(Vector3(one[2], 1, 0.4).normalized(), t * 2.0 + one[2] * 6.0).scaled(Vector3.ONE * lerpf(0.3, 1.18, clampf(u, 0.0, 1.0))), at_)
			one[0].visible = u > 0.02 and burst < 0.0
		for l: Array in _links:
			var a: Node3D = _mines[l[0]][0]
			var b: Node3D = _mines[l[1]][0]
			stretch(l[2], a.position, b.position)
			Forge.dial(l[2], 0.8 * swell(t, 0.52, 0.66, 0.84, 0.9) if a.visible and b.visible else 0.0)
		for i in _balls.size():
			var one: Array = _balls[i][1]
			var age := clampf((hit - 0.02 - one[3] * 0.0032) / 0.5, 0.0, 1.0)
			var b: MeshInstance3D = _balls[i][0]
			b.position = spot() + (one[1] + Vector3(0, 14 * age, 0)) * S
			b.scale = Vector3.ONE * 15.0 * (0.5 + 0.9 * sqrt(age))
			tune(b, {"age": age})
			b.visible = age > 0.0 and age < 1.0
		for i in 5:
			tune(_trails[i], {"head": (t - 0.16) * 3.2})
			Forge.dial(_trails[i], 0.9 * swell(t, 0.16, 0.24, 0.46, 0.6))
		var mouth := Forge.place(_foe.x, _foe.y - 8, 14)
		stretch(_shot, mouth, mouth.lerp(nose, clampf((t - 0.74) / 0.1, 0.02, 1.0)))
		Forge.dial(_shot, 1.5 * swell(t, 0.74, 0.78, 1.02, 1.14))
		_core.position = mouth
		Forge.dial(_core, 0.8 * swell(t, 0.56, 0.76, 1.02, 1.14))
		Forge.dial(_hit, 0.55 * swell(hit, 0.0, 0.04, 0.14, 0.4))
		tune(_spark, {"t": hit})
		tune(_smoke, {"t": hit - 0.05})
		_lamp.light_energy = 0.10 * swell(t, 0.3, 0.6, 1.3, 1.7) + 0.4 * swell(hit, 0.0, 0.05, 0.2, 0.6)


## Exodia: una camara acorazada de cinco lados. Cada pieza abre un cerrojo; con las cinco, las hojas
## se retiran y sale una columna de luz que ocupa la mesa.
class Vault extends Kit:
	const FED := 1.10                  # las cinco piezas estan en su sitio
	const OPENS := 1.34
	const SLOW := 0.55                 # el final va mas despacio
	const ENDS := 3.0
	const OUT := 142.0
	const HOLE := 56.0
	var _door: Node3D
	var _leaves := []
	var _bolts := []
	var _lights := []
	var _cards := []                   # [carta, de donde sale]; la primera es la cabeza
	var _leds: ShaderMaterial
	var _pool: MeshInstance3D
	var _column := []
	var _lamp: OmniLight3D
	var _rays := []
	var _hero: Node3D
	var _halo: MeshInstance3D
	var _rise: MultiMeshInstance3D
	var _frames := []
	var _steam: MultiMeshInstance3D
	var _sun: MeshInstance3D
	const SHAFT := """
	shader_type spatial;
	render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
	uniform vec3 tone : source_color;
	uniform float power = 1.0;
	varying float up;
	varying float round_;
	void vertex() { up = VERTEX.y / 3.0 + 0.5; round_ = atan(VERTEX.z, VERTEX.x); }
	void fragment() {
		float k = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.3);
		float ray = 0.75 + 0.25 * sin(round_ * 23.0) * sin(round_ * 9.0 + 1.0);
		ALBEDO = tone * power * k * ray * pow(1.0 - clamp(up, 0.0, 1.0), 1.5);
		ALPHA = 0.0;
	}
	"""


	func _pipe(low: float, top: float, high: float) -> Mesh:
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = low * S
		mesh.top_radius = top * S
		mesh.height = high * S
		mesh.radial_segments = 60
		mesh.rings = 12
		mesh.cap_top = false
		mesh.cap_bottom = false
		return mesh


	static func way(i: float) -> Vector2: return Vector2.from_angle(-PI / 2 + i * TAU / 5)


	func _init(forge: Forge, place: Vector2, pieces: Array) -> void:
		super(forge, place, GILT)
		_leds = f.lamp_paint(GILT, 0.9)
		_door = f.model(["k23 vault"], _build_door, Transform3D.IDENTITY, null, [_leds])
		_pool = f.add(f.prism(Forge.ngon(HOLE + 4, 5, -PI / 2), 0, 0.4, 0.1), f.lamp_paint(Color(1.0, 0.86, 0.5), 0.0), Transform3D(Basis.IDENTITY, spot(0, 0, 1.6)), null, false)
		for i in 5:
			_leaves.append(f.model(["k23 leaf", i], _build_leaf.bind(i), Transform3D.IDENTITY, null, [_leds]))
			var paint_ := f.lamp_paint(RED, 1.2)
			_lights.append(paint_)
			_bolts.append(f.model(["k23 bolt"], _build_bolt, Transform3D.IDENTITY, null, [paint_]))
			_cards.append([flying(pieces[i][0]), pieces[i][1]])
			_frames.append(f.add(f.frame(Forge.octagon(28.6, 39.6, 4), Forge.octagon(26.4, 37.4, 3.4), -0.4, 0.6, 0.1), f.ray_paint(GILT), Transform3D.IDENTITY, null, false))
			_rays.append(laser(1.5, GILT.lerp(Color.WHITE, 0.3)))
		for k in 3: _column.append(f.add(_pipe(HOLE * (0.80 - 0.24 * k), HOLE * (0.98 - 0.30 * k), 300), f.paint(SHAFT, {"tone": GILT.lerp(Color.WHITE, 0.25 * k)}), Transform3D(Basis.IDENTITY, spot(0, 0, 150)), null, false))
		_halo = f.halo(spot(0, 0, 20), 420, GILT, 0.0)
		_sun = f.halo(spot(0, 0, 60), 190, Color(1.0, 0.92, 0.7), 0.0)
		_hero = flying(pieces[0][0])
		_rise = cubes(RISE, 200, shades(GILT, 0.8), {"shape": Vector3(52, 52, 220), "power": 1.0}, spot())
		_steam = smoke(60, spot(0, 0, 6), {"tone": Color(0.6, 0.58, 0.55), "ring": 60.0, "until": 0.4, "life": 0.8, "climb": 30.0, "drift": 70.0, "size": 36.0, "power": 0.26})
		_lamp = f.lamp(spot(0, 0, 110), GILT, 0.0, 3.2)


	func _build_door(n: Node3D) -> void:
		f.add(f.frame(Forge.ngon(OUT, 5, -PI / 2), Forge.ngon(HOLE, 5, -PI / 2), 0, 11, 3.0), steel(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(OUT + 7, 5, -PI / 2), Forge.ngon(OUT - 5, 5, -PI / 2), 0, 15, 3.0), shell(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(HOLE + 9, 5, -PI / 2), Forge.ngon(HOLE, 5, -PI / 2), 8, 16, 2.6), shell(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(HOLE + 12, 5, -PI / 2), Forge.ngon(HOLE + 10.4, 5, -PI / 2), 10, 12.4, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		f.add(f.frame(Forge.ngon(OUT - 7, 5, -PI / 2), Forge.ngon(OUT - 9, 5, -PI / 2), 10, 12.4, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		for i in 5:
			var v := way(i)
			var m := way(i + 0.5)
			# Refuerzo en cada esquina y placa con franjas en cada lado.
			put(n, f.box(20, 10, 34, 6), shell(), v.x * (OUT - 4), 15, v.y * (OUT - 4), Basis(Vector3.UP, -(-PI / 2 + i * TAU / 5)))
			stud(Vector3(v.x * (OUT - 4), 20, v.y * (OUT - 4)) * S, 4.0, n)
			var turn := Basis(Vector3.UP, -(-PI / 2 + (i + 0.5) * TAU / 5) + PI / 2)
			var far := (OUT - 18) * cos(PI / 5)
			put(n, f.box(56, 4, 13, 3), dark(), m.x * far, 12, m.y * far, turn)
			put(n, f.box(34, 1.6, 5, 1.4), hazard(), m.x * far, 14.6, m.y * far, turn)


	func _build_leaf(n: Node3D, i: int) -> void:
		var a := way(i) * (HOLE + 2)
		var b := way(i + 1) * (HOLE + 2)
		f.add(f.prism(PackedVector2Array([Vector2.ZERO, a, b]), 2, 8, 1.6, true), dark(), Transform3D.IDENTITY, n)
		var m := (a + b) / 2.0
		var side := (b - a).normalized()
		for k in 3:
			var c := m * (0.36 + 0.22 * k)
			put(n, f.box(10 + 17 * k, 2.4, 4, 1), steel(), c.x, 8.4, c.y, Basis(Vector3.UP, -side.angle()))
		put(n, f.box(7, 1.6, 7, 2), f.slot(0), m.x * 0.18, 8.6, m.y * 0.18, Basis(Vector3.UP, -side.angle() + PI / 4), false)


	func _build_bolt(n: Node3D) -> void:
		# Mirando a +X (hacia fuera); el pasador entra hacia el centro.
		put(n, f.box(34, 8, 9, 2), chrome(), -6, 14, 0)
		put(n, f.box(17, 12, 22, 4), shell(), 14, 15, 0)
		put(n, f.box(9, 1.6, 13, 2), f.slot(0), 14, 21.4, 0, Basis.IDENTITY, false)
		put(n, f.box(5, 9, 13, 1.6), hazard(), 1, 14.4, 0)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.25, 2.6, 3.0))
		var up := land(t, 0.02, 0.40, 0.3)
		_door.position = spot(0, 0, lerpf(-26, 0, up))
		_door.visible = up > 0.01
		var open := smoothstep(1.24, 1.66, t)
		var blast := smoothstep(1.34, 1.80, t)
		for i in 5:
			var start := 0.44 + i * 0.14
			var done := smoothstep(start + 0.10, start + 0.20, t)
			var v := way(i)
			var m := way(i + 0.5)
			_lights[i].set_shader_parameter("tone", RED.lerp(JADE, done))
			_lights[i].set_shader_parameter("power", 1.4 + 1.0 * swell(t, start + 0.1, start + 0.18, start + 0.3, start + 0.5))
			_leaves[i].position = spot(m.x * open * 46, m.y * open * 46, lerpf(-26, 0, up) - 5.0 * smoothstep(0.0, 0.2, open))
			_leaves[i].visible = up > 0.01 and open < 0.98
			var pull := lerpf(HOLE - 6, HOLE + 13, done)
			_bolts[i].transform = Transform3D(Basis(Vector3.UP, -(-PI / 2 + i * TAU / 5)), spot(v.x * pull, v.y * pull, lerpf(-26, 0, up)))
			_bolts[i].visible = up > 0.01
			# Las cartas vienen de la mano y se quedan cada una en su esquina.
			var u := smoothstep(start - 0.22, start + 0.08, t)
			var goal := spot(v.x * 104, v.y * 104, 25)
			var tilt := Basis(Vector3.RIGHT, 0.16)
			_cards[i][0].transform = Transform3D((Basis(Vector3.RIGHT, 0.6 * (1.0 - u)) * tilt).scaled(Vector3.ONE * (0.92 + 0.14 * sin(u * PI))), bow(_cards[i][1], goal, 60, u))
			_cards[i][0].visible = u > 0.0
			bright(_cards[i][0], 1.0, 1.0)
			_frames[i].transform = Transform3D(tilt.scaled(Vector3.ONE * 0.92), goal + Vector3(0, 0.6, 0) * S)
			Forge.dial(_frames[i], 1.6 * done)
			stretch(_rays[i], goal, spot(0, 0, 30))
			Forge.dial(_rays[i], 1.0 * done * smoothstep(1.16, 1.26, t) * (1.0 - blast))
		_pool.material_override.set_shader_parameter("power", 1.7 * smoothstep(1.2, 1.4, t))
		_pool.visible = t > 1.2
		for k in 3: Forge.dial(_column[k], [0.55, 0.6, 0.7][k] * blast)
		Forge.dial(_halo, 0.42 * blast)
		Forge.dial(_sun, 0.6 * blast)
		tune(_rise, {"t": t, "on": blast})
		tune(_steam, {"t": t - 1.22})
		var rise := smoothstep(1.52, 1.92, t)
		_hero.transform = Transform3D(Basis(Vector3.RIGHT, 0.62).scaled(Vector3.ONE * lerpf(0.6, 1.7, rise)), spot(0, 6, lerpf(4, 104, rise)))
		_hero.visible = rise > 0.02
		bright(_hero, 1.0, 1.0)
		_leds.set_shader_parameter("power", 0.7 + 1.0 * blast)
		_lamp.light_energy = 0.12 * up + 0.30 * blast
