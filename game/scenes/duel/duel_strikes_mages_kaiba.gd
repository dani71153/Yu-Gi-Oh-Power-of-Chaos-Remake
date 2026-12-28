extends RefCounted
## Armas de magos y hadas de Kaiba: cañon de anillos (Pen K30), arco de luz (K32) y grimorio (K33).

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Anillos con runas de luz que giran sobre la carta, se alinean con el rival y sueltan un rayo.
class Astro extends Base.Blow:
	const HIT := 0.78
	const ENDS := 1.8
	const BREAKS := 0.05
	const RADII := [47.0, 36.0, 25.5]
	var _rings := []
	var _pulses := []
	var _seal := []
	var _beam := []
	var _bolts := []
	var _core: MeshInstance3D
	var _halo: MeshInstance3D
	var _boom: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _motes: MultiMeshInstance3D
	var _leds: ShaderMaterial
	var _hot: ShaderMaterial


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.72, 0.36, 1.0)))
		_leds = f.lamp_paint(tone.lerp(Color.WHITE, 0.2), 1.5)
		_hot = f.lamp_paint(tone.lerp(Color.WHITE, 0.45), 1.6)
		for i in 3:
			_rings.append(f.model(["k30 ring", i], _build_ring.bind(RADII[i], i), Transform3D.IDENTITY, null, [_leds]))
		_core = f.add(ball(9.5), _hot, Transform3D.IDENTITY, null, false)
		_halo = f.halo(Vector3.ZERO, 130, tone, 0.0)
		_boom = f.halo(_end + Vector3(0, 14, 0) * S, 200, tone, 0.0)
		for thick: float in [9.0, 4.6, 1.8]: _beam.append(laser(thick, tone if thick > 4.0 else Color.WHITE))
		for i in 4: _pulses.append(f.add(f.ring(15, 1.1), f.ray_paint(tone.lerp(Color.WHITE, 0.3)), Transform3D.IDENTITY, null, false))
		for i in 4: _bolts.append(bolt(Vector3.ZERO, Vector3.UP, 5.0, 2.0, tone.lerp(Color.WHITE, 0.4)))
		# Sello bajo el rival: dos circulos y una estrella de dos triangulos.
		for q: Array in [[44, 42.4, 40, 0.0], [34, 33.0, 40, 0.0], [40, 37.6, 3, 0.0], [40, 37.6, 3, PI], [20, 19.0, 6, 0.0]]:
			_seal.append(f.add(f.frame(Forge.ngon(q[0], q[2], q[3]), Forge.ngon(q[1], q[2], q[3]), 0.2, 0.9, 0.1), f.ray_paint(tone.lerp(Color.WHITE, 0.25)), Transform3D.IDENTITY, null, false))
		_spark = sparks(260, _end + Vector3(0, 6, 0) * S, {"until": 0.3, "life": 0.6, "reach": 120.0, "spread": 1.2, "tone": tone, "power": 2.0})
		_motes = cubes(RISE, 90, shades(tone), {"shape": Vector3(26, 37, 80), "on": 0.0}, spot(0, 0, 2))


	func _build_ring(n: Node3D, radius: float, i: int) -> void:
		var metal := f.metal([Color(0.82, 0.80, 0.92), Color(0.62, 0.56, 0.80), Color(0.86, 0.84, 0.95)][i], 0.34, 0.35, 0.45)
		f.add(f.frame(Forge.ngon(radius + 1.4, 40), Forge.ngon(radius - 5.8, 40), -2.8, 2.8, 1.3), metal, Transform3D.IDENTITY, n)
		for r: float in [radius + 0.2, radius - 4.0]: f.add(f.frame(Forge.ngon(r, 40), Forge.ngon(r - 0.8, 40), -3.3, 3.3, 0.1), f.slot(0), Transform3D.IDENTITY, n, false)
		var many: int = [12, 9, 6][i]
		for k in many:
			var a := k * TAU / many
			var turn := Basis(Vector3.UP, -a)
			var out := Vector3(cos(a), 0, sin(a))
			f.add(f.box(8.4, 7.4, 6.4, 1.4), f.metal(Color(0.30, 0.24, 0.44), 0.32, 0.3, 0.7), Transform3D(turn, out * (radius - 2.2) * S), n)
			# Runas: cada una con sus tres trazos.
			for j in 3:
				var tilt := [0.0, 0.7, -0.7][(j + k) % 3] as float
				f.add(f.box(4.4 - j * 0.7, 8.2, 0.9, 0.1), f.slot(0), Transform3D(turn * Basis(Vector3.UP, tilt), (out * (radius - 2.2) + turn * Vector3(0, 0, -1.4 + j * 1.4)) * S), n, false)
		for k in 4:
			var a := k * PI / 2 + PI / 4
			f.add(f.prism(PackedVector2Array([Vector2(0, -3), Vector2(7, 0), Vector2(0, 3)]), -1.6, 1.6, 0.6, true), chrome(), Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a), 0, sin(a)) * (radius - 0.6) * S), n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.5, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.04, 0.38, 0.5) * (1.0 - smoothstep(1.28, 1.60, t)) * left
		var load := smoothstep(0.36, 0.70, t) * left
		var fire := swell(t, 0.72, HIT, 1.04, 1.24) * left
		var here := spot(0, 6, lerpf(0, 74, up))
		var goal := _end + Vector3(0, 5 if _end.y <= 0.0 else 0, 0) * S
		var aim := Forge.span(here, goal).basis
		var lined := smoothstep(0.50, 0.72, t) * (1.0 - smoothstep(1.22, 1.45, t))
		var free := Quaternion(aim.orthonormalized())
		for i in 3:
			var speed: float = [2.6, -3.4, 4.6][i]
			var loose := Quaternion(Vector3(1, 0, [0.0, 0.6, -0.8][i]).normalized(), now * speed + i) * Quaternion(Vector3.UP, now * speed * 0.6)
			var straight := free * Quaternion(Vector3.UP, now * speed * 1.6)
			var ahead := lined * (i - 1.0) * -26.0   # alineados forman un cañon de tres aros
			_rings[i].transform = Transform3D(Basis(loose.slerp(straight, lined)).scaled_local(Vector3.ONE * maxf(up, 0.01)), here + aim.y * (ahead + 8.0 * lined) * S)
			_rings[i].visible = up > 0.02
		var big := (0.35 + 0.75 * load + 0.25 * fire) * up
		_core.transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(big, 0.01)), here)
		_core.visible = big > 0.02
		_halo.position = here
		Forge.dial(_halo, (0.24 * load + 0.16 * fire) * up)
		for k in 3:
			stretch(_beam[k], here, goal)
			Forge.dial(_beam[k], [0.30, 0.55, 1.5][k] * fire)
		for i in 4:
			var u := fract_((t - 0.72) * 2.2 + i * 0.25)
			_pulses[i].transform = Transform3D(aim.scaled_local(Vector3.ONE * lerpf(0.75, 1.5, u)), here.lerp(goal, u))
			Forge.dial(_pulses[i], 1.3 * fire * sin(u * PI))
			var a := now * 5.0 + i * TAU / 4
			tune(_bolts[i], {"a": here / S, "b": (here + aim * Vector3(cos(a), 0.0, sin(a)) * 34 * S) / S, "t": now, "power": 1.1 * swell(t, 0.40, 0.5, 0.74, 0.86) * left})
		var mark := swell(t, 0.46, 0.66, 1.16, 1.44) * _alive() * (1.0 if _end.y <= 0.0 else 0.0)
		for i in _seal.size():
			var turn: float = now * [0.8, -1.1, 1.3, 1.3, -1.6][i]
			_seal[i].transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3(lerpf(1.6, 1.0, mark), 1, lerpf(1.6, 1.0, mark))), Forge.place(_ground.x, _ground.y, 2.4))
			Forge.dial(_seal[i], (0.75 + 0.9 * fire) * mark)
		Forge.dial(_boom, 0.30 * fire)
		tune(_spark, {"t": t - HIT})
		tune(_motes, {"t": now, "on": up * (1.0 - fire)})
		_leds.set_shader_parameter("power", 0.6 + 1.2 * load)
		_shine.light_energy = 0.26 * fire
		_white.light_energy = 1.2 * up


	static func fract_(x: float) -> float:
		return x - floorf(x)


## Arco con alas: tensa una flecha de luz y la clava en el rival; de la herida sube una columna de luz.
class Bow extends Base.Arm:
	const HIT := 0.76
	const ENDS := 1.75
	const BREAKS := 0.10
	const SHOT := 0.69
	const HEIGHT := 60.0
	const PILLAR := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_back, depth_draw_never, shadows_disabled;
uniform vec3 tone : source_color;
uniform float power = 0.0;
varying float high;
varying float cap;
void vertex() { high = VERTEX.y / 1.5 + 0.5; cap = abs(NORMAL.y); }
void fragment() {
	if (cap > 0.8) discard;
	float k = pow(clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.4);
	ALBEDO = tone * power * k * pow(clamp(1.0 - high, 0.0, 1.0), 1.3) * 1.5;
	ALPHA = 0.0;
}
"""
	var _bow: Node3D
	var _limbs := []
	var _string := []
	var _arrow: Node3D
	var _glow_: MeshInstance3D
	var _rings := []
	var _wake: MeshInstance3D
	var _helix := []
	var _pillar := []
	var _seal := []
	var _spark: MultiMeshInstance3D
	var _motes: MultiMeshInstance3D
	var _halo: MeshInstance3D
	var _leds: ShaderMaterial
	var _shaft: ShaderMaterial


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.80, 0.34)))
		_leds = f.lamp_paint(tone.lerp(Color.WHITE, 0.2), 1.2)
		_shaft = f.lamp_paint(tone.lerp(Color.WHITE, 0.55), 1.5)
		_bow = f.model(["k32 grip"], _build_grip, Transform3D.IDENTITY, null, [_leds])
		for s: float in [-1.0, 1.0]: _limbs.append(f.model(["k32 limb", s], _build_limb.bind(s), Transform3D.IDENTITY, _bow, [_leds]))
		for k in 2: _string.append(laser(0.7, tone.lerp(Color.WHITE, 0.6)))
		_arrow = f.model(["k32 arrow"], _build_arrow, Transform3D.IDENTITY, null, [_shaft])
		_glow_ = f.add(f.prism(PackedVector2Array([Vector2(-6, -44), Vector2(6, -44), Vector2(7, 36), Vector2(0, 62), Vector2(-7, 36)]), -0.4, 0.4, 0.1, true), f.ray_paint(tone), Transform3D.IDENTITY, _arrow, false)
		for i in 3: _rings.append(f.add(f.ring([17.0, 12.5, 8.5][i], 0.9), f.ray_paint(tone.lerp(Color.WHITE, 0.3)), Transform3D.IDENTITY, null, false))
		var from := spot(0, 0, HEIGHT)
		_wake = laser(3.4, tone)
		for s: float in [0.0, PI]:
			var points := []
			var line := Forge.span(from, _end)
			for i in 61:
				var u := i / 60.0
				var g := s + u * 15.0
				points.append(from.lerp(_end, u) + (line.basis.x * cos(g) + line.basis.z * sin(g)) * 7.0 * S * sin(u * PI))
			_helix.append(trail(points, 1.3, tone.lerp(Color.WHITE, 0.25), 0.8))
		for q: Array in [[30.0, 0.34], [18.0, 0.55], [7.0, 1.1]]:
			_pillar.append([f.add(f.tube(q[0], q[0] * 0.55, 150, 24), f.paint(PILLAR, {"tone": tone if q[0] > 5.0 else Color(1.0, 0.95, 0.8), "power": 0.0}), Transform3D.IDENTITY, null, false), q[1]])
		for q: Array in [[46, 44.4, 48], [36, 35.0, 48], [42, 39.6, 4], [27, 25.8, 8]]:
			_seal.append(f.add(f.frame(Forge.ngon(q[0], q[2]), Forge.ngon(q[1], q[2]), 0.2, 0.9, 0.1), f.ray_paint(tone.lerp(Color.WHITE, 0.25)), Transform3D.IDENTITY, null, false))
		_spark = sparks(260, _end + Vector3(0, 8, 0) * S, {"until": 0.25, "life": 0.7, "reach": 130.0, "spread": 1.0, "tone": tone, "power": 1.9})
		_motes = cubes(RISE, 80, shades(tone), {"shape": Vector3(30, 40, 110), "on": 0.0}, Forge.place(goal.x, goal.y, 2))
		_halo = f.halo(Vector3.ZERO, 120, tone, 0.0)


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.35, 2.0], [1.55, -3.0], [2.6, 1.0]])


	## Centro del brazo del arco a `v` 0-1.
	static func _curve(v: float, s: float) -> Vector2:
		return Vector2(s * (7.0 + 60.0 * v), 8.0 + 17.0 * sin(v * 2.5) - 40.0 * v * v + 15.0 * smoothstep(0.78, 1.0, v))


	func _build_limb(n: Node3D, s: float) -> void:
		var pearl := f.metal(Color(0.92, 0.91, 0.94), 0.26, 0.15, 0.55)
		var gold := f.metal(Color(1.0, 0.76, 0.34), 0.24, 0.3, 0.95)
		var band := func(from: float, to: float, wide: float, shift: float, thick: float, paint: Material, lit := false) -> void:
			var one := []
			var two := []
			for i in 15:
				var v := lerpf(from, to, i / 14.0)
				var way := (_curve(v + 0.02, s) - _curve(v - 0.02, s)).normalized().orthogonal() * s
				var w := wide * lerpf(1.0, 0.25, v)
				one.append(_curve(v, s) + way * (shift + w))
				two.push_front(_curve(v, s) + way * (shift - w))
			f.add(f.prism(PackedVector2Array(one + two), -thick, thick, minf(1.4, thick * 0.5), true), paint, Transform3D.IDENTITY, n, not lit)
		band.call(0.0, 1.0, 6.4, 0.0, 3.4, gold)
		band.call(0.04, 0.94, 3.6, 0.0, 4.4, pearl)
		band.call(0.08, 0.90, 0.9, 0.0, 5.0, f.slot(0), true)
		# Plumas de acero blanco por delante del brazo.
		for k in 6:
			var v := 0.16 + k * 0.145
			var root := _curve(v, s)
			var long := lerpf(38, 17, k / 5.0)
			var lean := s * lerpf(0.25, 1.05, k / 5.0)
			var turn := Basis(Vector3.UP, lean)
			var feather := PackedVector2Array([Vector2(-3.6, 0), Vector2(3.6, 0), Vector2(4.4, long * 0.55), Vector2(s * 1.6, long), Vector2(-4.4, long * 0.55)])
			f.add(f.prism(feather, -1.3, 1.3, 0.9, true), pearl, Transform3D(turn, Vector3(root.x, -1.8 + k * 0.3, root.y) * S), n)
			f.add(f.prism(PackedVector2Array([Vector2(-0.5, 4), Vector2(0.5, 4), Vector2(s * 1.1, long * 0.86)]), -1.7, 1.7, 0.1, true), f.slot(0), Transform3D(turn, Vector3(root.x, -1.8 + k * 0.3, root.y) * S), n, false)
		var tip := _curve(1.0, s)
		f.add(ball(3.0, 14), gold, Transform3D(Basis.IDENTITY, Vector3(tip.x, 0, tip.y) * S), n)


	func _build_grip(n: Node3D) -> void:
		var gold := f.metal(Color(1.0, 0.76, 0.34), 0.24, 0.3, 0.95)
		f.add(f.prism(PackedVector2Array([Vector2(-12, 3), Vector2(-7, -2), Vector2(7, -2), Vector2(12, 3), Vector2(9, 15), Vector2(0, 22), Vector2(-9, 15)]), -5.4, 5.4, 2.0, true), gold, Transform3D.IDENTITY, n)
		f.add(f.prism(PackedVector2Array([Vector2(0, 2), Vector2(4.4, 9), Vector2(0, 17), Vector2(-4.4, 9)]), -6.6, 6.6, 1.2, true), f.slot(0), Transform3D.IDENTITY, n, false)


	func _build_arrow(n: Node3D) -> void:
		var gold := f.metal(Color(1.0, 0.76, 0.34), 0.2, 0.2, 0.95)
		f.rod(Vector3(0, 0, -44) * S, Vector3(0, 0, 40) * S, 1.3, f.slot(0), n)
		f.add(f.prism(PackedVector2Array([Vector2(0, 62), Vector2(7.5, 36), Vector2(2.4, 41), Vector2(0, 36), Vector2(-2.4, 41), Vector2(-7.5, 36)]), -1.6, 1.6, 1.2, true), gold, Transform3D.IDENTITY, n)
		f.add(f.prism(PackedVector2Array([Vector2(0, 58), Vector2(2.4, 43), Vector2(-2.4, 43)]), -2.2, 2.2, 0.3, true), f.slot(0), Transform3D.IDENTITY, n, false)
		for s: float in [-1.0, 1.0]:
			for k in 3: f.add(f.prism(PackedVector2Array([Vector2(0, -28 - k * 5), Vector2(s * 7, -35 - k * 5), Vector2(s * 7, -39 - k * 5), Vector2(0, -32 - k * 5)]), -0.6, 0.6, 0.2, true), f.slot(0), Transform3D.IDENTITY, n, false)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.4, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.04, 0.34, 0.5) * (1.0 - smoothstep(1.10, 1.42, t)) * left
		var pull := smoothstep(0.32, 0.62, t) * (1.0 - smoothstep(SHOT - 0.01, SHOT + 0.02, t))
		var ring := 3.0 * sin((t - SHOT) * 70.0) * exp(-(t - SHOT) * 10.0) if t > SHOT else 0.0
		var here := spot(0, 0, lerpf(6, HEIGHT, up)) - _way3() * (4 * pull) * S
		var aim := _aimed(here, _end + Vector3(0, 6, 0) * S)
		var big := maxf(1.18 * up, 0.01)
		_bow.transform = Transform3D(aim.scaled_local(Vector3(big, big, big)), here)
		_bow.visible = up > 0.02
		for i in 2: _limbs[i].basis = Basis(Vector3.UP, [-1.0, 1.0][i] * (0.30 * pull + 0.02 * ring + 1.1 * (1.0 - smoothstep(0.10, 0.36, t))))
		var nock := Vector3(0, 0, lerpf(-22.0, -62.0, pull) + ring)
		for i in 2:
			var tip := _curve(1.0, [-1.0, 1.0][i])
			stretch(_string[i], _bow.transform * (_limbs[i].basis * Vector3(tip.x, 0, tip.y) * S), _bow.transform * (nock * S))
			Forge.dial(_string[i], 1.5 * smoothstep(0.24, 0.34, t) * up)
		# La flecha: en la cuerda, en el aire y clavada.
		var lit := swell(t, 0.26, 0.42, 1.04, 1.26) * (left if t < HIT else _alive())
		var go := clampf((t - SHOT) / (HIT - SHOT), 0.0, 1.0)
		var tail := _bow.transform * ((nock + Vector3(0, 0, 40)) * S)
		var nailed := _end + Vector3(0, 4, 0) * S - aim.z * 40 * S
		_arrow.transform = Transform3D(aim.scaled_local(Vector3.ONE * maxf(1.15 * lit, 0.01)), tail.lerp(nailed, go))
		_arrow.visible = lit > 0.03
		_shaft.set_shader_parameter("power", 0.5 + 1.3 * pull + 0.9 * go)
		Forge.dial(_glow_, 0.42 * lit * maxf(pull, go))
		for i in 3:
			var on := swell(t, 0.38 + 0.07 * i, 0.50 + 0.07 * i, SHOT + 0.02 * i, SHOT + 0.10 + 0.03 * i) * left
			_rings[i].transform = Transform3D(aim * Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, now * 3.0).scaled(Vector3.ONE * (1.0 + 0.8 * smoothstep(SHOT, SHOT + 0.1, t))), here + aim.z * (52 + 17 * i) * S)
			Forge.dial(_rings[i], 1.2 * on)
		var streak := swell(t, SHOT, SHOT + 0.03, 0.82, 1.0) * left
		stretch(_wake, here + aim.z * 30 * S, tail.lerp(nailed, go))
		Forge.dial(_wake, 0.55 * streak)
		for h in _helix: tune(h, {"head": go * 1.02 + smoothstep(HIT, 1.1, t) * 0.8, "power": 1.0 * swell(t, SHOT, SHOT + 0.02, 0.92, 1.15) * left})
		_halo.position = _bow.transform * ((nock + Vector3(0, 0, 60)) * S)
		Forge.dial(_halo, 0.26 * pull * up)
		var burst := swell(t, HIT, HIT + 0.07, 1.10, 1.45) * _alive() * (1.0 if _end.y <= 0.0 else 0.0)
		for p: Array in _pillar:
			p[0].transform = Transform3D(Basis.from_scale(Vector3(0.6 + 0.6 * burst, 0.1 + burst, 0.6 + 0.6 * burst)), Forge.place(_ground.x, _ground.y, 76 * (0.1 + burst)))
			Forge.dial(p[0], p[1] * burst)
		for i in _seal.size():
			_seal[i].transform = Transform3D(Basis(Vector3.UP, now * [0.7, -1.0, 1.2, -1.5][i]).scaled(Vector3(lerpf(0.4, 1.0, burst), 1, lerpf(0.4, 1.0, burst))), Forge.place(_ground.x, _ground.y, 2.6))
			Forge.dial(_seal[i], 1.1 * burst)
		tune(_spark, {"t": t - HIT})
		tune(_motes, {"t": now, "on": burst})
		_leds.set_shader_parameter("power", 0.5 + 1.0 * maxf(pull, smoothstep(0.2, 0.4, t) * 0.5))
		if not _parts.is_empty(): _scatter(t - HIT - BREAKS if struck else -1.0, 30.0, 40.0)
		_shine.light_energy = 0.30 * burst
		_white.light_energy = 1.15 * up


## Grimorio: el libro se abre, pasa sus hojas solo, y las paginas vuelan, envuelven la carta y se cierran.
class Tome extends Base.Tool:
	const HIT := 0.82
	const ENDS := 1.95
	const BREAKS := 0.02
	const SHEETS := 16
	## Pagina de conjuros: pergamino con renglones de runas y un sello, que se encienden.
	const RUNES := "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled;" + Forge.NOISE + """
uniform vec3 tone : source_color;
uniform float lit = 0.5;
uniform float seed = 0.0;
uniform float bend = 0.0;
uniform float gone = 0.0;
uniform float t = 0.0;
varying float shade;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() {
	VERTEX.y += bend * sin(UV.x * 3.14159) * 0.10;
	shade = 0.80 + 0.35 * cos(UV.x * 3.14159) * bend + 0.10 * NORMAL.y;
}
float glyph(vec2 p, vec2 id) {
	float d = 9.0;
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		vec2 a = floor(vec2(h(id + k), h(id + k + 7.3)) * 3.0) / 2.0;
		vec2 b = floor(vec2(h(id + k + 3.1), h(id + k + 5.7)) * 3.0) / 2.0;
		vec2 w = b - a; vec2 q = p - a;
		d = min(d, length(q - w * clamp(dot(q, w) / max(dot(w, w), 0.001), 0.0, 1.0)));
	}
	return smoothstep(0.17, 0.09, d);
}
void fragment() {
	vec2 p = UV * vec2(9.0, 13.0);
	vec2 cell = floor(p);
	vec2 q = (fract(p) - 0.18) / 0.64;
	float edge = step(1.0, cell.x) * step(cell.x, 7.0) * step(1.0, cell.y) * step(cell.y, 11.0);
	vec2 m = (UV - vec2(0.5, 0.40)) * vec2(0.72, 1.0);
	float r = length(m);
	float a = atan(m.y, m.x);
	float seal = smoothstep(0.012, 0.004, abs(r - 0.21)) + smoothstep(0.010, 0.003, abs(r - 0.175));
	float star = 9.0;
	for (int i = 0; i < 3; i++) { float g = float(i) * 2.0944 + 0.5236; star = min(star, abs(dot(m, vec2(cos(g), sin(g))) + 0.0) + step(0.175, r)); star = min(star, abs(dot(m, vec2(cos(g), sin(g))) - 0.087) + step(0.175, r)); }
	seal += smoothstep(0.009, 0.003, star);
	float ink = step(0.24, r) * edge * glyph(q, cell + seed * 13.0) * step(0.10, h(cell + seed));
	ink = max(ink, clamp(seal, 0.0, 1.0));
	float rough = noise(UV * 9.0 + seed);
	vec3 paper = mix(vec3(0.55, 0.45, 0.28), vec3(0.86, 0.77, 0.56), 0.35 + 0.65 * rough) * shade * 0.72;
	paper *= 1.0 - 0.45 * smoothstep(0.44, 0.5, max(abs(UV.x - 0.5), abs(UV.y - 0.5)));
	float eat = noise(UV * 7.0 + seed * 3.0) * 0.7 + 0.3 * h(floor(UV * 30.0));
	if (eat < gone) discard;
	float beat = 0.75 + 0.25 * sin(t * 9.0 + UV.y * 14.0 + seed);
	vec3 c = mix(paper * mix(1.0, 0.72, lit), vec3(0.10, 0.06, 0.03), ink * (1.0 - lit));
	c += (tone * 1.5 + 0.35) * ink * lit * beat + tone * 0.05 * lit;
	c += tone * 2.0 * smoothstep(0.10, 0.0, eat - gone) * step(0.001, gone);
	ALBEDO = c;
}
"""
	var _book: Node3D
	var _halves := []
	var _turning := []                 # hojas que pasan
	var _sheets := []
	var _seal: MeshInstance3D
	var _under: MeshInstance3D
	var _leds: ShaderMaterial
	var _spark: MultiMeshInstance3D
	var _wave: MeshInstance3D
	var _boom: MeshInstance3D
	var _motes: MultiMeshInstance3D
	var _pillar: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.18, 1.0, 0.62)))
		_leds = f.lamp_paint(tone, 1.2)
		_book = f.hub()
		for s: float in [-1.0, 1.0]:
			var hub := f.hub(Vector3.ZERO, _book)
			f.model(["k33 cover", s], _build_cover.bind(s), Transform3D.IDENTITY, hub, [_leds])
			var page := _page(Vector2(33, 47), 1.0 + s)
			page.reparent(hub, false)
			page.transform = Transform3D(Basis.IDENTITY, Vector3(s * 17.8, 6.2, 0) * S)
			_halves.append([hub, page])
		f.add(f.tube(3.4, 3.4, 54, 16), f.metal(Color(0.16, 0.10, 0.20), 0.45, 0.6, 0.5), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, -1.6, 0) * S), _book)
		for i in 5:
			var hub := f.hub(Vector3.ZERO, _book)
			var page := _page(Vector2(33, 47), 4.0 + i)
			page.reparent(hub, false)
			page.position = Vector3(17.4, 0, 0) * S
			_turning.append([hub, page])
		for i in SHEETS: _sheets.append(_page(Vector2(25, 36), 10.0 + i))
		_seal = _floor(Vector2(140, 140), Base.SEAL, {"tone": tone})
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(112, 112) * S
		_under = f.add(mesh, f.paint(Base.SEAL, {"tone": tone}), Transform3D(Basis.IDENTITY, spot(0, 0, 2.2)), null, false)
		_spark = sparks(240, _end + Vector3(0, 14, 0) * S, {"until": 0.08, "life": 0.7, "reach": 140.0, "spread": 1.2, "fall": 20.0, "tone": tone, "power": 1.5})
		_wave = f.add(f.ring(30, 1.5), f.ray_paint(tone.lerp(Color.WHITE, 0.35)), Transform3D.IDENTITY, null, false)
		_boom = f.halo(_end + Vector3(0, 18, 0) * S, 200, tone, 0.0)
		_motes = cubes(RISE, 70, shades(tone), {"shape": Vector3(30, 26, 70), "on": 0.0}, spot(0, 0, 14))


	func _page(size: Vector2, seed_: float) -> MeshInstance3D:
		var mesh: Mesh = f._kept(["k33 page", size], func() -> Mesh:
			var plane := PlaneMesh.new()
			plane.size = size * S
			plane.subdivide_width = 10
			return plane)
		return f.add(mesh, f.paint(RUNES, {"tone": tone, "seed": seed_}), Transform3D.IDENTITY, null, false)


	## Media tapa con su taco de hojas; el lomo, en el origen.
	func _build_cover(n: Node3D, s: float) -> void:
		var hide_ := f.metal(Color(0.20, 0.09, 0.26), 0.50, 0.9, 0.35)
		var gold := f.metal(Color(0.90, 0.66, 0.26), 0.26, 0.4, 0.95)
		var paper := f.metal(Color(0.62, 0.52, 0.34), 0.85, 0.8, 0.0)
		f.add(f.prism(half([[0, -28], [37, -28], [40, -25], [40, 25], [37, 28], [0, 28]], s), -2.6, 0.6, 1.0, true), hide_, Transform3D.IDENTITY, n)
		f.add(f.frame(half([[34, -30], [42, -30], [42, 30], [34, 30]], s), half([[36.5, -26.5], [39.5, -26.5], [39.5, 26.5], [36.5, 26.5]], s), -3, 1.3, 0.4), gold, Transform3D.IDENTITY, n)
		for z: float in [-1.0, 1.0]:
			f.add(f.prism(PackedVector2Array([Vector2(s * 42.5, z * 30.5), Vector2(s * 27, z * 30.5), Vector2(s * 31, z * 24), Vector2(s * 36, z * 19), Vector2(s * 42.5, z * 15)]), -3.2, 2.0, 0.8, true), gold, Transform3D.IDENTITY, n)
			f.add(ball(1.9, 14), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(s * 37.4, 2.2, z * 25.6) * S), n, false)
		for k in 3: f.add(f.prism(half([[1, -24.0], [34.6 - k * 0.5, -24.0], [34.6 - k * 0.5, 24.0], [1, 24.0]], s), 0.6 + k * 1.8, 2.3 + k * 1.8, 0.3, true), paper, Transform3D.IDENTITY, n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.55, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.03, 0.28, 0.4) * (1.0 - smoothstep(1.34, 1.62, t)) * left
		var open := smoothstep(0.12, 0.32, t) * (1.0 - smoothstep(1.16, 1.36, t))
		var base := spot(0, 2 * facing, lerpf(-6, 34, up) + 2.0 * sin(now * 4.0))
		_book.transform = Transform3D((toward(0.30) * Basis(Vector3.UP, 0.10 * sin(now * 1.7))).scaled_local(Vector3.ONE * maxf(up, 0.01) * 0.98), base)
		_book.visible = up > 0.02
		for i in 2:
			var s := [-1.0, 1.0][i] as float
			_halves[i][0].basis = Basis(Vector3.BACK, s * lerpf(PI / 2, 0.13, open))
			tune(_halves[i][1], {"lit": smoothstep(0.24, 0.40, t) * open, "bend": 0.5, "t": now})
		for i in 5:
			var go := fposmod(now * 2.6 + i / 5.0, 1.0)
			var on := swell(t, 0.24, 0.32, 0.78, 0.92)
			_turning[i][0].transform = Transform3D(Basis(Vector3.BACK, lerpf(0.16, PI - 0.16, smoothstep(0.0, 1.0, go))), Vector3(0, 4.6, 0) * S)
			_turning[i][0].visible = on > 0.4 and open > 0.6
			tune(_turning[i][1], {"lit": 0.8, "bend": 1.2 * cos(go * PI), "t": now})
		# Las hojas sueltas: salen del libro, cruzan en espiral, giran alrededor de la carta y se cierran sobre ella.
		var top := _end + Vector3(0, 20 if _end.y <= 0.0 else 0, 0) * S
		var shut := smoothstep(HIT - 0.11, HIT, t)
		for i in SHEETS:
			var born := 0.28 + 0.016 * i
			var u := clampf((t - born) / 0.27, 0.0, 1.0)
			var tier := i % 2
			var a := (i / 2) * TAU / (SHEETS / 2) + tier * 0.39 + now * (5.0 + 4.0 * shut)
			var wide := lerpf(47.0, 15.0, shut)
			var orbit := top + Vector3(cos(a) * wide, lerpf(-6.0 + 30.0 * tier, 6.0 * tier, shut), sin(a) * wide * 1.06) * S
			var out := Vector3(cos(a), 0, sin(a))
			var tilt := lerpf(0.70, 0.12, shut)
			var face_ := Basis(out.cross(Vector3.UP), (out * -sin(tilt) * -1.0 + Vector3.UP * cos(tilt)).normalized(), Vector3.ZERO)
			face_.z = face_.x.cross(face_.y)
			var from := base + Vector3(0, 10, 0) * S
			var swirl := (_side3() * sin(u * 6.0 + i) * 26.0 + Vector3(0, 46.0 * sin(u * PI), 0)) * S
			var here := from.lerp(orbit, smoothstep(0.0, 1.0, u)) + swirl * (1.0 - u)
			var spin := Quaternion(Basis(Vector3(1, 0.4, 0.2).normalized(), (1.0 - u) * 7.0 + i)).slerp(face_.orthonormalized().get_rotation_quaternion(), smoothstep(0.45, 1.0, u))
			var burn := smoothstep(HIT + 0.02 + 0.006 * i, HIT + 0.30 + 0.006 * i, t)
			var blow := 58.0 * sqrt(clampf((t - HIT) / 0.4, 0.0, 1.0))
			_sheets[i].transform = Transform3D(Basis(spin).scaled_local(Vector3.ONE * lerpf(0.5, 1.0, minf(u * 2.0, 1.0))), here + (out * blow + Vector3(0, blow * 0.5, 0)) * S)
			_sheets[i].visible = u > 0.0 and burn < 1.0 and (left if t < HIT else _alive()) > 0.02
			tune(_sheets[i], {"lit": 0.55 + 0.45 * shut, "bend": 0.5 * sin(now * 14.0 + i) * (1.0 - shut), "gone": burn, "t": now})
		var ground := 1.0 if _end.y <= 0.0 else 0.0
		tune(_seal, {"t": now, "open": smoothstep(0.40, 0.66, t), "power": 0.85 * swell(t, 0.40, 0.56, 1.0, 1.3) * _alive() * ground})
		tune(_under, {"t": -now, "open": smoothstep(0.06, 0.26, t), "power": 0.45 * swell(t, 0.06, 0.2, 0.9, 1.3) * left})
		tune(_spark, {"t": t - HIT})
		tune(_motes, {"t": now, "on": 0.9 * swell(t, 0.2, 0.34, 0.9, 1.2) * left})
		_ripple(_wave, (t - HIT) / 0.38, 0.5, 2.5, 1.6)
		Forge.dial(_boom, 0.34 * swell(t, HIT - 0.06, HIT + 0.02, HIT + 0.08, HIT + 0.36) * _alive())
		_leds.set_shader_parameter("power", 0.6 + 0.9 * open)
		_shine.light_energy = 0.26 * swell(t, 0.5, HIT, 1.0, 1.4) * _alive()
		_white.light_energy = 0.9 * up
