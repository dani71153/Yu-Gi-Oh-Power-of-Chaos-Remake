extends RefCounted
## Los dragones de Kaiba sin ataque propio: teñidos y Blue-Eyes White Dragon (Pen K30), serpiente (K32) y pasada en
## vuelo (K33). Los de Ultimate y Red-Eyes estan en duel_monsters_attack_kaiba.gd.

const Rigs := preload("res://scenes/duel/duel_monsters_attack_kaiba.gd")
const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Los demas dragones: el cuerpo de acero del color de su atributo, que barre al rival con su llama.
class Wyrm extends Rigs.Dragon:
	const HIT := 0.82
	const ENDS := 2.1
	const BREAKS := 0.12
	const RINGS := 12
	const BREATH := Vector2(0.66, 1.18)
	const FLAMES := 10
	var _rings: Array
	var _head: Node3D
	var _bend := 1.0
	var _throat: ShaderMaterial
	var _flow: Base.Flow
	var _boom := []
	var _halo: MeshInstance3D
	var _flash: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _smoke: MultiMeshInstance3D
	var _lamp: OmniLight3D
	var _white: OmniLight3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		var color: Color = dress.get("tone", Color(0.62, 0.22, 1.0))
		super(forge, card + Vector2(0, 24), color, goal, lift, shield)
		if goal.x > card.x + 1.0: _bend = -1.0
		var key := color.to_html()
		var leds := f.lamp_paint(color, 1.1)
		_throat = f.lamp_paint(color.lerp(Color.WHITE, 0.45), 0.3)
		# Chapas de acero tenidas de su atributo; el hueso, mas claro.
		var soft := Color.from_hsv(color.h, 0.55, 0.42)
		var pale := Color.from_hsv(color.h, 0.22, 0.86)
		var plates := [soft, 0.34, 0.35, 0.75]
		var bones := [pale, 0.26, 0.3, 0.6]
		var plate: Material = f.metal.callv(plates)
		var bone: Material = f.metal.callv(bones)
		var link := func() -> Node3D: return f.model(["k30 neck", key], _build_ring.bind(plate, bone), Transform3D.IDENTITY, null, [leds, _throat])
		_embody(card, dress, {"key": key, "necks": [0.0], "plate": plates, "bone": bones, "leds": color, "glow": 1.2, "beam": color}, ENDS, link)
		_rings = range(RINGS).map(func(_k: int) -> Node3D: return link.call())
		_head = f.model(["k30 dragon", key], _build_head.bind(plate, bone, 0.62), Transform3D.IDENTITY, null, [leds, _throat])
		_flow = Base.Flow.new(fireball, 22, color)
		var pool := Base.Flow.new(fireball, FLAMES, color)
		_boom = pool.balls
		_halo = f.halo(Vector3.ZERO, 100, tone, 0.0)
		_flash = f.halo(_end + Vector3(0, 16, 0) * S, 210, tone, 0.0)
		_spark = sparks(240, _end + Vector3(0, 6, 0) * S, {"until": 0.4, "life": 0.6, "reach": 120.0, "fall": 40.0, "spread": 1.2, "wide": 0.7, "tone": tone, "power": 1.6})
		_smoke = smoke(50, _end + Vector3(0, 8, 0) * S, {"tone": tone.lerp(Color(0.2, 0.2, 0.22), 0.8), "ring": 26.0, "until": 0.5, "life": 0.8, "climb": 70.0, "drift": 30.0, "size": 42.0, "power": 0.26})
		_lamp = f.lamp(Vector3.ZERO, tone, 0.0, 2.6)
		_white = f.lamp(spot(-60, 130 * facing, 190), Color(0.95, 0.95, 1.0), 0.0, 5.0)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.82, ENDS) * _alive())
		_move_body(t)
		var up := _body.up
		var load := smoothstep(0.40, 0.62, t) * (1.0 - smoothstep(0.66, 0.74, t)) * left
		var blow := swell(t, 0.64, 0.70, 1.16, 1.30) * left
		var foot: Vector3 = _body.base * (_body.socket(0.0) * S)
		var way := (_body.base.basis * _body.lean(0.0)).normalized()
		var head := spot(-16 * _bend, -40 + 14 * blow - 8 * load, lerpf(20, 98, up) + 8 * load)
		var sweep := 9.0 * sin((t - BREATH.x) * 9.0) * blow   # barre a un lado y a otro
		var goal := _end + Vector3(sweep, 8 if _end.y <= 0.0 else 0, 0) * S
		head = _pose_neck(_rings, foot, foot + (way * 62 + Vector3(14 * _bend, 0, 0)) * S, head + Vector3(40 * _bend, 10, 44) * S, head, up, 1.55)
		_head.transform = Transform3D((_aimed(head, goal) * Basis(Vector3.RIGHT, -0.35 * load)).scaled_local(Vector3.ONE * lerpf(0.5, 1.6, up)), head)
		_head.visible = up > 0.1
		var mouth := head + (goal - head).normalized() * 44 * S
		_flow.pose(mouth, goal, t, BREATH, 6.0, 21.0, left)
		var alive := _alive()
		for i in FLAMES:
			var age := clampf((t - HIT - 0.035 * i) / 0.70, 0.0, 1.0)
			var a := i * 2.4
			var size := 0.6 if held else 1.0
			_boom[i].visible = age > 0.0 and age < 1.0 and alive > 0.02
			_boom[i].position = _end + Vector3(cos(a) * 30 * (0.4 + age), 6 + 46 * age * (0.6 + 0.12 * (i % 5)), sin(a) * 38 * (0.4 + age)) * S
			_boom[i].scale = Vector3.ONE * (7 + 15 * sqrt(age)) * size * maxf(alive * (1.0 - smoothstep(0.55, 1.0, age)), 0.01)
			(_boom[i].material_override as ShaderMaterial).set_shader_parameter("age", 0.26 + 0.5 * age)
		_halo.position = mouth
		Forge.dial(_halo, 0.42 * maxf(load, 0.5 * blow))
		Forge.dial(_flash, 0.30 * swell(t, HIT - 0.02, HIT + 0.04, 1.16, 1.45) * alive)
		tune(_spark, {"t": t - HIT})
		tune(_smoke, {"t": t - HIT - 0.10})
		_throat.set_shader_parameter("power", 0.3 + 2.2 * maxf(load, blow))
		_lamp.position = mouth.lerp(goal, 0.6 * blow) + Vector3(0, 0.3, 0)
		_lamp.light_energy = 0.12 * load + 0.24 * blow
		_white.light_energy = (1.25 if facing > 0.0 else 0.7) * up


## Blue-Eyes White Dragon: una sola cabeza, el mismo acero blanco que el Ultimate y un solo rayo.
class White extends Rigs.Dragon:
	const HIT := 0.80
	const ENDS := 2.0
	const BREAKS := 0.0
	const RINGS := 12
	var _rings: Array
	var _head: Node3D
	var _bend := 1.0
	var _throat: ShaderMaterial
	var _main := []
	var _bolts := []
	var _core: MeshInstance3D
	var _halo: MeshInstance3D
	var _boom: MeshInstance3D
	var _waves := []
	var _spark: MultiMeshInstance3D
	var _smoke: MultiMeshInstance3D
	var _lamp: OmniLight3D
	var _white: OmniLight3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card + Vector2(0, 24), Color(0.45, 0.80, 1.0), goal, lift, shield)
		if goal.x > card.x + 1.0: _bend = -1.0
		var leds := f.lamp_paint(Color(0.35, 0.75, 1.0), 1.8)
		_throat = f.lamp_paint(Color(0.8, 0.95, 1.0), 0.4)
		var white := f.metal(Color(0.88, 0.93, 1.0), 0.22, 0.35, 0.45)
		var blue := f.metal(Color(0.32, 0.50, 0.78), 0.25, 0.3, 0.8)
		var link := func() -> Node3D: return f.model(["k27 neck w"], _build_ring.bind(white, blue), Transform3D.IDENTITY, null, [leds, _throat])
		_embody(card, dress, {"key": "w1", "necks": [0.0], "plate": [Color(0.86, 0.91, 1.0), 0.23, 0.35, 0.45], "bone": [Color(0.31, 0.49, 0.78), 0.25, 0.3, 0.8],
			"leds": Color(0.35, 0.75, 1.0), "glow": 1.6, "beam": tone}, ENDS, link)
		_rings = range(RINGS).map(func(_k: int) -> Node3D: return link.call())
		_head = f.model(["k30 dragon w"], _build_head.bind(white, blue, 0.50), Transform3D.IDENTITY, null, [leds, _throat])
		for thick: float in [11.0, 6.0, 2.6]: _main.append(laser(thick, tone if thick > 5.0 else Color.WHITE))
		for i in 6: _bolts.append(bolt(Vector3.ZERO, Vector3.UP, 7.0, 2.6, Color(0.75, 0.92, 1.0)))
		_core = f.add(ball(12), f.lamp_paint(Color(0.55, 0.82, 1.0), 1.1), Transform3D.IDENTITY, null, false)
		_halo = f.halo(Vector3.ZERO, 120, tone, 0.0)
		_boom = f.halo(_end + Vector3(0, 16, 0) * S, 200, tone, 0.0)
		_spark = sparks(280, _end + Vector3(0, 8, 0) * S, {"until": 0.4, "life": 0.55, "reach": 130.0, "spread": 1.2, "tone": Color(0.7, 0.9, 1.0), "power": 1.8})
		_smoke = smoke(46, _end + Vector3(0, 6, 0) * S, {"tone": Color(0.45, 0.6, 0.8), "ring": 30.0, "until": 0.4, "life": 0.9, "climb": 40.0, "drift": 50.0, "size": 40.0, "power": 0.25})
		for i in 2: _waves.append(f.add(f.ring(30, 1.4), f.ray_paint(tone), Transform3D.IDENTITY, null, false))
		_lamp = f.lamp(_end + Vector3(0, 40, 0) * S, tone, 0.0, 2.8)
		_white = f.lamp(spot(-40, 120 * facing, 210), Color(0.95, 0.97, 1.0), 0.0, 5.0)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.72, ENDS) * _alive())
		_move_body(t)
		var up := _body.up
		var load := smoothstep(0.44, 0.74, t) * left
		var fire := swell(t, 0.75, 0.79, 1.14, 1.34) * left
		var foot: Vector3 = _body.base * (_body.socket(0.0) * S)
		var way := (_body.base.basis * _body.lean(0.0)).normalized()
		var head := spot(-18 * _bend, -38 + 10 * fire - 6 * load, lerpf(20, 104, up) + 5 * load)
		var goal := _end + Vector3(0, 6 if _end.y <= 0.0 else 0, 0) * S
		head = _pose_neck(_rings, foot, foot + (way * 66 + Vector3(12 * _bend, 0, 0)) * S, head + Vector3(38 * _bend, 10, 44) * S, head, up, 1.5)
		_head.transform = Transform3D((_aimed(head, goal) * Basis(Vector3.RIGHT, -0.22 * load * (1.0 - fire))).scaled_local(Vector3.ONE * lerpf(0.5, 1.65, up)), head)
		_head.visible = up > 0.1
		var mouth := head + (goal - head).normalized() * 52 * S
		for k in 3:
			stretch(_main[k], mouth, goal)
			Forge.dial(_main[k], [0.22, 0.42, 1.4][k] * fire)
		var swollen := load * (1.0 - smoothstep(1.14, 1.34, t)) * (0.70 + 0.35 * fire + 0.05 * sin(now * 50))
		_core.transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(swollen, 0.01)), mouth)
		_core.visible = swollen > 0.02
		_halo.position = mouth
		Forge.dial(_halo, 0.26 * load * (1.0 - smoothstep(1.14, 1.34, t)))
		for i in 6:
			var a := i * TAU / 6 + now * 3.0
			var near := mouth + Vector3(cos(a) * 26, sin(a) * 26, sin(a * 2.0) * 10) * S
			var far := goal + Vector3(cos(a) * 34, 2, sin(a) * 42) * S
			tune(_bolts[i], {"a": (mouth if t < 0.78 else goal) / S, "b": (near if t < 0.78 else far) / S, "t": now, "power": 1.3 * (swell(t, 0.46, 0.56, 0.72, 0.78) + swell(t, 0.79, 0.82, 1.1, 1.25) * float(_end.y <= 0.0)) * left})
		Forge.dial(_boom, 0.24 * fire)
		tune(_spark, {"t": t - HIT})
		tune(_smoke, {"t": t - HIT - 0.04})
		for i in 2:
			var gone := clampf((t - HIT - i * 0.12) / 0.42, 0.0, 1.0)
			_waves[i].transform = Transform3D(Basis.from_scale(Vector3(0.6 + 1.5 * gone, 1, 0.6 + 1.5 * gone)), Forge.place(_ground.x, _ground.y, 4))
			Forge.dial(_waves[i], 2.0 * (1.0 - gone) * _alive() if gone > 0.0 and _end.y <= 0.0 else 0.0)
		_throat.set_shader_parameter("power", 0.4 + 2.2 * load)
		_lamp.light_energy = 0.20 * fire
		_white.light_energy = (0.70 if facing > 0.0 else 0.5) * up


## Dragon serpiente: salta de su carta, se zambulle en un portal y sale por debajo de la del rival.
class Serpent extends Base.Arm:
	const HIT := 0.78
	const ENDS := 2.05
	const BREAKS := 0.0
	const RINGS := 34
	const GAP := 6.4                   # separacion de los anillos
	const GATE := "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;" + Forge.NOISE + """
uniform float t = 0.0;
uniform float open = 0.0;
uniform vec3 tone : source_color;
vec2 rot(vec2 v, float a) { return vec2(v.x * cos(a) - v.y * sin(a), v.x * sin(a) + v.y * cos(a)); }
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q) / max(open, 0.01);
	if (r > 1.0) discard;
	vec2 w = rot(q / max(open, 0.01), -t * 3.0 - 1.6 / (r + 0.25)) * 4.0;
	float n = noise(w * 1.4) * 0.6 + noise(w * 3.3 + 5.0) * 0.4;
	float arm = smoothstep(0.50, 0.85, n);
	vec3 c = mix(vec3(0.008, 0.0, 0.02), tone * 0.75, arm * smoothstep(0.15, 0.85, r));
	c += mix(tone, vec3(1.0), 0.55) * (smoothstep(0.10, 0.0, abs(r - 0.88)) * (0.7 + 0.6 * n));
	ALBEDO = c;
	ALPHA = smoothstep(1.0, 0.93, r) * step(0.02, open);
}
"""
	var _rings := []
	var _head: Node3D
	var _gates := []                   # [disco, cuando abre, cuando cierra, sitio]
	var _curve := Curve3D.new()
	var _reach := 0.0
	var _at_rival := 0.0
	var _throat: ShaderMaterial
	var _spark: MultiMeshInstance3D
	var _rubble: MultiMeshInstance3D
	var _wave: MeshInstance3D
	var _mist: MultiMeshInstance3D
	var _mould: RefCounted


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.60, 0.22, 1.0)))
		var leds := f.lamp_paint(tone, 1.3)
		_throat = f.lamp_paint(tone.lerp(Color.WHITE, 0.45), 1.0)
		var plate := f.metal(Color.from_hsv(tone.h, 0.62, 0.72), 0.32, 0.4, 0.70)
		var bone := f.metal(Color.from_hsv(tone.h, 0.20, 0.80), 0.30, 0.4, 0.55)
		_mould = Rigs.Dragon.new(f, card, tone, goal, lift, shield)
		var key := tone.to_html()
		for i in RINGS: _rings.append(f.model(["k32 scale", key], _build_scale.bind(plate, bone), Transform3D.IDENTITY, null, [leds]))
		_head = f.model(["k32 serpent", key], _mould._build_head.bind(plate, bone, 0.55), Transform3D.IDENTITY, null, [leds, _throat])
		# Camino: sale de su carta, arco, portal a un lado, por debajo, y arriba por la del rival.
		var side := Vector3(_way.y, 0, -_way.x) * (1.0 if _way.x < 0.0 else -1.0)
		var way := _way3()
		var one := spot(0, 0, 0)
		var two := one + (way * 63 - side * 4) * S
		var rival := Forge.place(goal.x, goal.y)
		for q: Array in [[one + Vector3(0, -60, 0) * S, Vector3.ZERO, Vector3(0, 30, 0)], [one, Vector3(0, -24, 0), Vector3(0, 60, 0)],
				[one.lerp(two, 0.5) + (Vector3(0, 92, 0) + side * 10) * S, (one - two) / S * 0.30, (two - one) / S * 0.30], [two, Vector3(0, 60, 0), Vector3(0, -40, 0)],
				[two.lerp(rival, 0.5) + Vector3(0, -70, 0) * S, (two - rival) / S * 0.3, (rival - two) / S * 0.3], [rival, Vector3(0, -50, 0), Vector3(0, 50, 0)],
				[rival + (Vector3(0, 80, 0) - side * 16) * S, Vector3(0, -34, 0) - side * 6, Vector3(0, 30, 0) + side * 8],
				[rival + (Vector3(0, 88, 0) + side * 46 - way * 6) * S, Vector3(0, 14, 0) - side * 34, Vector3(0, -10, 0) + side * 20]]:
			_curve.add_point(q[0], q[1] * S, q[2] * S)
		_curve.bake_interval = 0.02
		_reach = _curve.get_baked_length()
		_at_rival = _curve.get_closest_offset(rival)
		for q: Array in [[46.0, 0.02, 1.02, one, 60.0], [54.0, 0.34, 1.02, two, 58.0], [66.0, 0.58, 1.70, rival, 84.0]]:
			var mesh := PlaneMesh.new()
			mesh.size = Vector2.ONE * q[4] * S * 1.1
			_gates.append([f.add(mesh, f.paint(GATE, {"tone": tone}), Transform3D(Basis.IDENTITY, q[3] + Vector3(0, 1.7, 0) * S), null, false), q[1], q[2]])
		_spark = sparks(260, _end + Vector3(0, 8, 0) * S, {"until": 0.2, "life": 0.65, "reach": 130.0, "spread": 0.9, "tone": tone, "power": 2.0})
		_rubble = _chunks(f.box(6.0, 5.0, 5.0, 1.2), 80, {"size": 1.0, "spin": 9.0, "deep": Color(0.08, 0.06, 0.12), "bright": Color(0.44, 0.40, 0.54)})
		_wave = f.add(f.ring(30, 1.6), f.ray_paint(tone.lerp(Color.WHITE, 0.35)), Transform3D.IDENTITY, null, false)
		_mist = smoke(50, _end + Vector3(0, 3, 0) * S, {"tone": tone.lerp(Color(0.2, 0.2, 0.24), 0.65), "ring": 34.0, "until": 0.4, "life": 0.8, "climb": 40.0, "drift": 30.0, "size": 36.0, "power": 0.28})


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.2, 1.0], [1.7, -3.0], [2.5, 5.0]])


	## Anillo con escamas y aleta; el eje, en Y, y el lomo hacia +Z.
	func _build_scale(n: Node3D, plate: Material, bone: Material) -> void:
		f.add(f.tube(10.4, 8.4, 7.4, 12), plate, Transform3D.IDENTITY, n)
		f.add(f.tube(8.0, 8.0, 10.0, 12), dark(), Transform3D.IDENTITY, n)
		f.add(f.ring(8.6, 0.55, 20), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 4.4, 0) * S), n, false)
		f.add(f.prism(PackedVector2Array([Vector2(-2.0, 0), Vector2(2.0, 0), Vector2(0, 14)]), -4, 3, 0.8, true), bone, Transform3D(Basis(Vector3.RIGHT, 0.45), Vector3(0, -1, 8) * S), n)
		for s: float in [-1.0, 1.0]: f.add(f.prism(PackedVector2Array([Vector2(s * 8, -1), Vector2(s * 9, 3), Vector2(s * 13.5, 4)]), -2.4, 0.6, 0.5, true), bone, Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0, 1) * S), n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.72, ENDS) * _alive())
		_opening(t)
		# La cabeza llega a la carta del rival justo en HIT.
		var s := lerpf(0.30, _at_rival - 0.10, pow(clampf((t - 0.10) / (HIT - 0.10), 0.0, 1.0), 1.05))
		if t > HIT: s = _at_rival - 0.10 + (_reach - _at_rival + 0.10) * (1.0 - pow(1.0 - clampf((t - HIT) / 0.42, 0.0, 1.0), 2.0))
		if held: s = minf(s, _at_rival - 0.10)
		var sink := smoothstep(1.28, 1.72, t)
		var tail := s - GAP * RINGS * S
		if sink > 0.0: s -= (_reach - _at_rival + 0.5) * sink * sink
		var show_ := left * (1.0 if not held else 1.0 - smoothstep(1.0, 1.3, t))
		for i in RINGS:
			var here := s - 0.10 - i * GAP * S
			if sink > 0.0: here = maxf(here, 0.0)
			var p := _curve.sample_baked(clampf(here, 0.0, _reach), true)
			var q := _curve.sample_baked(clampf(here + 0.03, 0.02, _reach), true)
			var y := (q - p).normalized() if q != p else Vector3.UP
			var ref := Vector3(0, 1, 0) if absf(y.y) < 0.8 else -_way3()
			var z := (ref - y * ref.dot(y)).normalized()
			var fat := lerpf(1.45, 0.40, pow(i / float(RINGS - 1), 1.7))
			_rings[i].transform = Transform3D(Basis(y.cross(z), y, z).scaled_local(Vector3(fat, 1.0, fat)), p)
			_rings[i].visible = here > 0.02 and p.y > -0.12 and show_ > 0.02
		var head := _curve.sample_baked(clampf(s, 0.0, _reach), true)
		var next := _curve.sample_baked(clampf(s + 0.06, 0.05, _reach), true)
		var fwd := (next - head).normalized() if next.distance_to(head) > 0.01 else (_curve.sample_baked(_reach) - _curve.sample_baked(_reach - 0.05)).normalized()
		var top := Vector3.UP if absf(fwd.y) < 0.85 else -_way3()
		var right := top.cross(fwd).normalized()
		_head.transform = Transform3D(Basis(right, fwd.cross(right), fwd).scaled_local(Vector3.ONE * 1.75), head)
		_head.visible = head.y > -0.25 and show_ > 0.02
		_throat.set_shader_parameter("power", 0.6 + 1.6 * swell(t, 0.6, HIT, 1.0, 1.3))
		for g: Array in _gates:
			tune(g[0], {"t": now, "open": smoothstep(g[1], g[1] + 0.14, t) * (1.0 - smoothstep(g[2], g[2] + 0.18, t)) * (left if t < HIT else _alive()) * (1.0 if _end.y <= 0.0 or g != _gates[2] else 0.0)})
		tune(_spark, {"t": t - HIT})
		tune(_rubble, {"t": t - HIT})
		tune(_mist, {"t": t - HIT + 0.05})
		_ripple(_wave, (t - HIT) / 0.36, 0.7, 2.3, 1.5)
		if not _parts.is_empty(): _scatter(t - HIT - BREAKS if struck else -1.0, 44.0, 66.0)
		_shine.light_energy = 0.30 * swell(t, HIT - 0.1, HIT, 1.2, 1.6) * _alive()
		_white.light_energy = 1.2 * smoothstep(0.1, 0.3, t) * (1.0 - smoothstep(1.5, 1.8, t))


## Pasada en vuelo: el dragon entero despega, cruza la mesa y va dejando un reguero de fuego hasta el rival.
class Drake extends Base.Tool:
	const HIT := 0.80
	const ENDS := 2.05
	const BREAKS := 0.02
	const SIZE := 0.86
	const TAIL := 11
	var _hull: Node3D
	var _head: Node3D
	var _wings := []
	var _tail := []
	var _neck := []
	var _mould: RefCounted
	var _throat: ShaderMaterial
	var _leds: ShaderMaterial
	var _jet: RefCounted
	var _blasts := []                  # [bolas, sitio, hora]
	var _main := []
	var _scorch: MeshInstance3D
	var _halo: MeshInstance3D
	var _boom: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _smoke: MultiMeshInstance3D
	var _gust: MultiMeshInstance3D
	var _wave: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.34, 0.06)))
		_leds = f.lamp_paint(tone, 1.2)
		_throat = f.lamp_paint(tone.lerp(Color.WHITE, 0.4), 0.6)
		var key := tone.to_html()
		var plate := f.metal(Color.from_hsv(tone.h, 0.72, 0.62), 0.34, 0.45, 0.65)
		var bone := f.metal(Color.from_hsv(tone.h, 0.42, 0.50), 0.44, 0.5, 0.4)
		_mould = Rigs.Dragon.new(f, card, tone, goal, lift, shield)
		_hull = f.model(["k33 drake", key], _build_hull.bind(plate, bone), Transform3D.IDENTITY, null, [_leds])
		_head = f.model(["k33 drake head", key], _mould._build_head.bind(plate, bone, 0.50), Transform3D.IDENTITY, null, [_leds, _throat])
		for s: float in [-1.0, 1.0]:
			var arm := f.hub(Vector3.ZERO, _hull)
			f.model(["k33 drake wing", key, s], _build_inner.bind(s, plate, bone), Transform3D.IDENTITY, arm, [_leds])
			var hand := f.hub(Vector3.ZERO, arm)
			f.model(["k33 drake hand", key, s], _build_outer.bind(s, plate, bone), Transform3D.IDENTITY, hand, [_leds])
			_wings.append([arm, hand, s])
		for i in TAIL: _tail.append(f.model(["k33 drake tail", key, i], _build_bead.bind(i, plate, bone), Transform3D.IDENTITY, null, [_leds]))
		for i in 5: _neck.append(f.model(["k33 drake neck", key], _build_bead.bind(-1, plate, bone), Transform3D.IDENTITY, null, [_leds]))
		_jet = Base.Flow.new(fireball, 13, tone)
		for u: float in [0.40, 0.60, 0.80]: _blasts.append([_blaze(5, tone), _path(u, 2), 0.56 + (u - 0.30) / 0.70 * (HIT - 0.56)])
		_main = _blaze(10, tone)
		var strip := PlaneMesh.new()
		strip.size = Vector2(40, _far * 0.92) * S
		_scorch = f.add(strip, f.paint(Base.SCORCH, {"tone": tone}), Transform3D(_ahead(), _path(0.62, 1.7)), null, false)
		_halo = f.halo(Vector3.ZERO, 90, tone, 0.0)
		_boom = f.halo(_end + Vector3(0, 16, 0) * S, 200, tone, 0.0)
		_spark = sparks(170, _end + Vector3(0, 8, 0) * S, {"until": 0.15, "life": 0.7, "reach": 160.0, "spread": 1.1, "tone": tone, "power": 1.3})
		_smoke = smoke(60, _end + Vector3(0, 8, 0) * S, {"tone": Color(0.24, 0.20, 0.19), "ring": 26.0, "until": 0.4, "life": 0.9, "climb": 70.0, "drift": 34.0, "size": 42.0, "power": 0.30})
		_gust = smoke(50, spot(0, 0, 3), {"tone": Color(0.52, 0.50, 0.48), "ring": 40.0, "until": 0.25, "life": 0.7, "climb": 6.0, "drift": 80.0, "size": 36.0, "power": 0.26})
		_wave = f.add(f.ring(30, 1.6), f.ray_paint(tone.lerp(Color.WHITE, 0.4)), Transform3D.IDENTITY, null, false)


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.4, 4.0], [1.5, -4.0], [2.5, 2.0]])


	## Tronco, cabeza hacia +Z.
	func _build_hull(n: Node3D, plate: Material, bone: Material) -> void:
		f.add(loft([[-34, 5.0, 5, 4], [-22, 9.5, 8, 6], [-6, 12, 10, 8], [10, 15, 12, 9], [22, 13, 11, 8], [32, 8.0, 7.6, 6]], 22, 0.85), plate, Transform3D.IDENTITY, n)
		for k in 5:   # placas del lomo y espinas
			var z := 22.0 - k * 12.0
			f.add(f.prism(poly([[-6 + k * 0.7, -7], [6 - k * 0.7, -7], [4.6 - k * 0.5, 5], [0, 9], [-4.6 + k * 0.5, 5]]), 9.0 - k * 0.9, 13.4 - k * 1.2, 1.6, true), bone if k % 2 == 0 else steel(), Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, z) * S), n)
			f.add(f.tube(2.4, 0.2, 14 - k * 1.4, 8), bone, Transform3D(Basis(Vector3.RIGHT, -0.95), Vector3(0, 15.4 - k * 1.5, z - 5) * S), n)
		for s: float in [-1.0, 1.0]:
			f.add(loft([[-4, 2, 2, 2], [4, 5, 5, 4], [14, 4.6, 5, 4], [22, 2, 2, 2]]), plate, Transform3D(Basis(Vector3.UP, s * 2.75), Vector3(s * 9, -3, -10) * S), n)   # patas recogidas
			for k in 3: f.add(f.tube(1.2, 0.1, 9, 6), chrome(), Transform3D(Forge.span(Vector3.ZERO, Vector3(s * (0.1 + 0.25 * (k - 1)), -0.2, -1)).basis, Vector3(s * (16 + (k - 1) * 2.4), -4, -34) * S), n)
			put(n, f.box(1.2, 1.2, 26, 0.2), f.slot(0), s * 10.6, 8.6, 4, Basis(Vector3.BACK, -s * 0.8), false)


	func _skin_() -> ShaderMaterial: return f.metal(Color.from_hsv(fposmod(tone.h - 0.03, 1.0), 0.92, 0.46), 0.58, 1.0, 0.85)


	## Brazo y membrana de dentro; el hombro, en el origen.
	func _build_inner(n: Node3D, s: float, plate: Material, bone: Material) -> void:
		f.add(f.prism(half([[0, 6], [26, 17], [48, 15], [66, -61], [48, -44], [31, -58], [17, -38], [0, -40]], s), -0.6, 0.6, 0.4, true), _skin_(), Transform3D.IDENTITY, n)
		var elbow := Vector3(s * 26, 2, 17)
		var wrist := Vector3(s * 48, 3, 15)
		f.rod(Vector3.ZERO, elbow * S, 4.0, plate, n)
		f.rod(elbow * S, wrist * S, 3.3, plate, n)
		f.add(ball(4.8, 16), bone, Transform3D(Basis.IDENTITY, elbow * S), n)
		f.add(f.prism(half([[0, 11], [26, 22], [49, 19], [49, 14], [26, 16], [0, 3]], s), 2, 5.4, 1.4, true), plate, Transform3D.IDENTITY, n)
		for q: Array in [[Vector3(s * 31, 0, -57), 1.6], [Vector3(s * 66, 0, -60), 1.8]]:
			f.add(f.tube(q[1], 0.5, (q[0] - (elbow if q[1] < 1.7 else wrist)).length(), 10), bone, Transform3D(Forge.span(elbow * S if q[1] < 1.7 else wrist * S, q[0] * S).basis, ((elbow if q[1] < 1.7 else wrist) + q[0]) / 2.0 * S + Vector3(0, 1.0, 0) * S), n)
		f.add(f.prism(half([[3, 8.6], [26, 19.4], [47, 17], [47, 16.2], [26, 18.2], [3, 7.2]], s), 5.0, 6.2, 0.1, true), f.slot(0), Transform3D.IDENTITY, n, false)


	## Mano y dedos; la muñeca, en el origen.
	func _build_outer(n: Node3D, s: float, plate: Material, bone: Material) -> void:
		f.add(f.prism(half([[0, 0], [30, 3], [74, -16], [55, -24], [56, -52], [36, -46], [18, -76]], s), -0.6, 0.6, 0.4, true), _skin_(), Transform3D.IDENTITY, n)
		for q: Array in [[Vector3(74, 0, -16), 2.6], [Vector3(56, 0, -52), 2.1], [Vector3(18, 0, -76), 1.8]]:
			var tip := Vector3(q[0].x * s, 0, q[0].z)
			f.add(f.tube(q[1], 0.4, tip.length(), 10), bone, Transform3D(Forge.span(Vector3.ZERO, tip * S).basis, tip / 2.0 * S + Vector3(0, 1.0, 0) * S), n)
		f.add(ball(4.6, 16), plate, Transform3D.IDENTITY, n)
		f.add(f.tube(2.6, 0.2, 17, 10), chrome(), Transform3D(Forge.span(Vector3.ZERO, Vector3(s * 0.25, 0.25, 1)).basis, Vector3(s * 2, 2, 8) * S), n)


	## Cuenta de la cola (la ultima, en punta de lanza) o del cuello (`i` -1); el eje, en Y.
	func _build_bead(n: Node3D, i: int, plate: Material, bone: Material) -> void:
		var r := 7.4 if i < 0 else lerpf(6.6, 1.8, i / float(TAIL - 1))
		f.add(f.tube(r, r * 0.88, 9.4, 14), plate, Transform3D.IDENTITY, n)
		f.add(f.tube(r * 0.8, r * 0.8, 11.0, 12), dark(), Transform3D.IDENTITY, n)
		f.add(f.prism(poly([[-1.6, 0], [1.6, 0], [0, r * 1.3]]), -4, 2, 0.6, true), bone, Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0, 0, r * 0.7) * S), n)
		if i == TAIL - 1: f.add(f.prism(poly([[-2, 0], [-11, -8], [0, -30], [11, -8], [2, 0]]), -1.2, 1.2, 0.9, true), bone, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.6, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.02, 0.34, 0.3)
		var aim_at := lerpf(0.30, 1.0, clampf((t - 0.56) / (HIT - 0.56), 0.0, 1.0)) + 0.16 * smoothstep(HIT, 1.0, t)
		var u := lerpf(-0.06, 0.40, smoothstep(0.40, HIT, t)) if t < HIT else 0.40 + 3.0 * pow((t - HIT) / 0.62, 1.55)
		if t < 0.40: u = -0.06 * smoothstep(0.2, 0.40, t)
		var high := lerpf(0.0, 88.0, up) + 22.0 * swell(t, 0.30, 0.42, 0.44, 0.58) + 30.0 * smoothstep(0.9, 1.4, t)
		var there := _path(u, high)
		var pitch := 0.16 * swell(t, 0.42, 0.56, 0.74, 0.92) - 0.24 * swell(t, 0.10, 0.24, 0.30, 0.44) - 0.10 * smoothstep(0.9, 1.1, t)
		var show_ := left * (1.0 if u < 3.1 else 0.0)
		var size := SIZE * lerpf(0.30, 1.0, smoothstep(0.02, 0.30, t))
		var turn := _ahead() * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, 0.07 * sin(now * 3.0))
		_hull.transform = Transform3D(turn.scaled_local(Vector3.ONE * size), there)
		_hull.visible = t > 0.03 and show_ > 0.05
		# Aleteo: fuerte al despegar, planeo en la pasada.
		var beat := lerpf(1.0, 0.30, swell(t, 0.42, 0.52, 0.86, 0.98))
		var phase := t * 17.0
		var fold := 1.0 - smoothstep(0.08, 0.30, t)
		for one: Array in _wings:
			var s: float = one[2]
			one[0].transform = Transform3D(Basis(Vector3.UP, -s * 1.05 * fold) * Basis(Vector3.BACK, s * (0.12 + 0.46 * beat * sin(phase))), Vector3(s * 11, 7, 17) * S)
			one[1].transform = Transform3D(Basis(Vector3.UP, -s * 0.9 * fold) * Basis(Vector3.BACK, s * (-0.10 + 0.50 * beat * sin(phase - 0.9))), Vector3(s * 48, 3, 15) * S)
		var nape: Vector3 = _hull.transform * (Vector3(0, 2, 28) * S)
		var target := _path(aim_at, 4) if not held else _end
		var ahead := there + turn * Vector3(0, 12, 72) * size * S
		var spit := swell(t, 0.52, 0.57, 0.88, 0.98) * left
		var gaze := (target - ahead).normalized().lerp(turn.z, 0.45 if spit > 0.02 else 1.0).normalized()
		_head.transform = Transform3D(look(gaze).scaled_local(Vector3.ONE * 1.12 * size), ahead)
		_head.visible = _hull.visible
		for i in 5:
			var v := (i + 0.5) / 5.0
			var p := curve(nape, nape + turn * Vector3(0, 6, 14) * size * S, ahead - gaze * 20 * size * S, ahead, v)
			var q := curve(nape, nape + turn * Vector3(0, 6, 14) * size * S, ahead - gaze * 20 * size * S, ahead, v + 0.05)
			_seat(_neck[i], p, q, size * lerpf(1.15, 0.85, v))
			_neck[i].visible = _hull.visible
		var back := there + turn * Vector3(0, 2, -34) * size * S
		for i in TAIL:
			var p := back + turn * Vector3(9.0 * sin(now * 7.0 - i * 0.55) * i / 8.0, -0.5 * i, -7.8 * i) * size * S
			var q := back + turn * Vector3(9.0 * sin(now * 7.0 - (i + 1) * 0.55) * (i + 1) / 8.0, -0.5 * (i + 1), -7.8 * (i + 1)) * size * S
			_seat(_tail[i], q, p, size)
			_tail[i].visible = _hull.visible
		var mouth := ahead + gaze * 34 * size * S
		_jet.pose(mouth, target, t, Vector2(0.54, 0.90), 3.0, 14.0, left)
		_halo.position = mouth
		Forge.dial(_halo, 0.30 * spit)
		tune(_scorch, {"head": clampf((aim_at - 0.16) / 0.92, 0.0, 1.0) * smoothstep(0.55, 0.57, t), "cool": smoothstep(0.92, 1.5, t), "t": now})
		_scorch.visible = t > 0.55 and left > 0.05
		for one: Array in _blasts: _pose_blaze(one[0], one[1], t - one[2] if left > 0.5 else -1.0, 16, 34, 13, 0.015, 0.46)
		_pose_blaze(_main, _end, t - HIT, 34, 58, 23, 0.02, 0.66)
		tune(_spark, {"t": t - HIT})
		tune(_smoke, {"t": t - HIT - 0.05})
		tune(_gust, {"t": t - 0.20 if left > 0.5 else -1.0})
		_ripple(_wave, (t - HIT) / 0.36, 0.7, 2.5, 1.6)
		Forge.dial(_boom, 0.30 * swell(t, HIT - 0.01, HIT + 0.04, HIT + 0.2, HIT + 0.5) * _alive())
		if not _parts.is_empty(): _scatter(t - HIT - BREAKS if struck else -1.0, 46.0, 40.0)
		_throat.set_shader_parameter("power", 0.5 + 1.8 * swell(t, 0.44, 0.54, 0.9, 1.0))
		_shine.light_energy = 0.28 * swell(t, HIT - 0.02, HIT + 0.04, 1.05, 1.5) * _alive()
		_white.light_energy = 0.95 * swell(t, 0.05, 0.3, 1.1, 1.5)


	func _seat(item: Node3D, p: Vector3, q: Vector3, size: float) -> void:
		var y := (q - p).normalized()
		var z := (Vector3.UP - y * y.y).normalized() if absf(y.y) < 0.95 else -_way3()
		item.transform = Transform3D(Basis(y.cross(z), y, z).scaled_local(Vector3.ONE * size), p)
