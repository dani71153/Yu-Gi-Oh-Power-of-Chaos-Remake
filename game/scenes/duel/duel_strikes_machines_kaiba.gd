extends RefCounted
## Armas de las maquinas de Kaiba: lanzamisiles (Pen K32) y drones (K33). El taladro esta en
## duel_monsters_attack_kaiba.gd.

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Lanzamisiles: abre sus seis tubos y los misiles suben, se abren en abanico y caen sobre el rival.
class Volley extends Base.Arm:
	const HIT := 0.80
	const ENDS := 2.0
	const BREAKS := 0.10
	const MANY := 6
	const TRIP := 0.40
	const TIPS := 0.92                 # cuanto mira hacia arriba la caja
	var _base: Node3D
	var _box: Node3D
	var _doors := []
	var _shots := []                   # {node, from, path, plume, glow, halo}
	var _leds: ShaderMaterial
	var _hot: ShaderMaterial
	var _flames := []
	var _boom: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _bits: MultiMeshInstance3D
	var _smoke: MultiMeshInstance3D
	var _wave: MeshInstance3D
	var _mark := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.34, 0.08)))
		_leds = f.lamp_paint(Color(1.0, 0.20, 0.08), 1.4)
		_hot = f.lamp_paint(Color(1.0, 0.72, 0.30), 1.6)
		_base = f.model(["k32 turret"], _build_base, Transform3D.IDENTITY, null, [_leds])
		_box = f.model(["k32 pod"], _build_box, Transform3D.IDENTITY, null, [_leds])
		for i in MANY: _doors.append(f.model(["k32 door"], func(n: Node3D) -> void: put(n, f.box(13.4, 13.4, 1.8, 0.8), shell(), 0, 0, 0), Transform3D.IDENTITY, _box))
		var aim := _facing_box()
		for i in MANY:
			var from := spot(0, 0, 34) + aim * _tube(i, 34) * S
			var side := (i % 3 - 1.0) + (0.35 if i > 2 else -0.35)
			var across := Vector3(_way.y, 0, -_way.x) * -1.0
			var end := _end + Vector3([-14, 12, 2, 16, -10, 0][i], 6, [-18, 16, -4, -14, 20, 4][i]) * S * (0.4 if shield else 1.0)
			var b := from + (aim * Vector3(0, 0, 70) + across * side * 66) * S
			var c := end + (across * side * 84 + Vector3(0, 96, 0) - _way3() * 10) * S
			var points := []
			for k in 41: points.append(from.bezier_interpolate(b, c, end, k / 40.0))
			var plume := f.add(Forge.hose(points, 2.2, 12), f.paint(PLUME, {"seed": i * 7.0, "power": 0.0}), Transform3D.IDENTITY, null, false)
			_shots.append({"node": f.model(["k32 missile"], _build_missile, Transform3D.IDENTITY, null, [_leds, _hot]), "path": [from, b, c, end], "plume": plume, "tail": trail(points, 3.0, Color(1.0, 0.55, 0.16), 0.16), "halo": f.halo(Vector3.ZERO, 40, Color(1.0, 0.6, 0.2), 0.0)})
		_flames = _blaze(16)
		_boom = f.halo(_end + Vector3(0, 16, 0) * S, 230, tone, 0.0)
		_spark = sparks(280, _end + Vector3(0, 6, 0) * S, {"until": 0.26, "life": 0.6, "reach": 150.0, "spread": 1.2, "tone": Color(1.0, 0.55, 0.15), "power": 2.0})
		_bits = _chunks(f.box(4.6, 3.6, 4.0, 1.0), 60, {"size": 0.9, "spin": 10.0, "deep": Color(0.08, 0.08, 0.09), "bright": Color(0.45, 0.42, 0.40)})
		_smoke = smoke(70, _end + Vector3(0, 6, 0) * S, {"tone": Color(0.30, 0.28, 0.28), "ring": 24.0, "until": 0.4, "life": 0.9, "climb": 70.0, "drift": 44.0, "size": 46.0, "power": 0.34})
		_wave = f.add(f.ring(30, 1.8), f.ray_paint(Color(1.0, 0.7, 0.35)), Transform3D.IDENTITY, null, false)
		# Marca de blanco en la carta del rival.
		for q: Array in [[34, 32.6, 40], [24, 23.2, 40]]: _mark.append(f.add(f.frame(Forge.ngon(q[0], q[2]), Forge.ngon(q[1], q[2]), 0.2, 0.9, 0.1), f.ray_paint(Color(1.0, 0.16, 0.08)), Transform3D.IDENTITY, null, false))
		for k in 4: _mark.append(f.add(f.prism(PackedVector2Array([Vector2(-1.2, 20), Vector2(1.2, 20), Vector2(1.2, 40), Vector2(-1.2, 40)]), 0.2, 0.9, 0.1, true), f.ray_paint(Color(1.0, 0.16, 0.08)), Transform3D.IDENTITY, null, false))


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.4, -2.0], [1.7, 4.0], [2.5, 2.0]])


	func _facing_box() -> Basis:
		return _square(Vector3(_way.y, 0, -_way.x), _way3() * cos(TIPS) + Vector3.UP * sin(TIPS))


	static func _tube(i: int, z: float) -> Vector3:
		return Vector3((i % 3 - 1.0) * 15.0, 7.5 - 15.0 * (i / 3), z)


	func _build_base(n: Node3D) -> void:
		f.add(f.prism(Forge.octagon(29, 35, 11), 0, 7, 2.2, true), dark(), Transform3D.IDENTITY, n)
		f.add(f.tube(19, 16, 10, 36), steel(), Transform3D(Basis.IDENTITY, Vector3(0, 11, 0) * S), n)
		f.add(f.ring(18.0, 0.9, 40), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 16, 0) * S), n, false)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(7, 34, 20, 2.4), shell(), s * 28, 26, 0)
			f.add(f.tube(7, 7, 4, 20), chrome(), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * 33, 34, 0) * S), n)
			stripes(n, s * 25.6, 7.3, 0, 4, 30, Basis.IDENTITY)


	## La boca mira a +Z.
	func _build_box(n: Node3D) -> void:
		var olive := f.metal(Color(0.42, 0.44, 0.36), 0.40, 0.6, 0.7)
		put(n, f.box(50, 34, 54, 5), olive, 0, 0, 4)
		put(n, f.box(54, 12, 12, 2), dark(), 0, 0, -14)
		put(n, f.box(54, 38, 5, 2), shell(), 0, 0, 26)
		for i in MANY:
			var at_ := _tube(i, 31)
			f.add(f.frame(Forge.octagon(7.2, 7.2, 2.4), Forge.octagon(5.6, 5.6, 1.8), -1, 4, 0.8), dark(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(at_.x, at_.y, 28) * S), n)
			f.add(f.prism(Forge.octagon(5.6, 5.6, 1.8), 0, 0.6, 0.1, true), f.metal(Color(0.02, 0.02, 0.025), 0.9, 0, 0), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(at_.x, at_.y, 28.8) * S), n)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(1.2, 8, 34, 0.3), f.slot(0), s * 25.4, 6, 2, Basis.IDENTITY, false)
			stripes(n, s * 14, 17.2, 0, 14, 5, Basis.IDENTITY)
		put(n, f.box(30, 1.2, 2.4, 0.3), f.slot(0), 0, 17.4, 14, Basis.IDENTITY, false)


	## Vuela hacia +Z.
	func _build_missile(n: Node3D) -> void:
		var turn := Basis(Vector3.RIGHT, PI / 2)
		f.add(f.tube(3.6, 3.6, 20, 18), f.metal(Color(0.86, 0.87, 0.90), 0.3, 0.3, 0.5), Transform3D(turn, Vector3.ZERO), n)
		f.add(f.tube(3.7, 3.7, 3.0, 18), f.slot(0), Transform3D(turn, Vector3(0, 0, 5) * S), n, false)
		f.add(f.tube(3.6, 0.4, 9, 18), f.metal(Color(0.75, 0.10, 0.06), 0.3, 0.3, 0.6), Transform3D(turn, Vector3(0, 0, 14.4) * S), n)
		for k in 4: f.add(f.prism(PackedVector2Array([Vector2(3, -10), Vector2(9, -13), Vector2(9, -8), Vector2(3, -1)]), -0.5, 0.5, 0.3, true), dark(), Transform3D(Basis(Vector3.BACK, k * PI / 2 + PI / 4), Vector3.ZERO), n)
		f.add(f.tube(0.3, 2.8, 13, 14), f.slot(1), Transform3D(turn, Vector3(0, 0, -16) * S), n, false)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.03, 0.28, 0.5) * (1.0 - smoothstep(1.40, 1.72, t)) * left
		_base.transform = Transform3D(_ahead(), spot(0, 0, lerpf(-60, 0, up)))
		_base.visible = up > 0.02
		var aim := Basis(Quaternion(_ahead()).slerp(Quaternion(_facing_box()), smoothstep(0.16, 0.34, t) * (1.0 - smoothstep(1.24, 1.44, t))))
		var kick := 0.0
		for i in MANY: kick += swell(t, _born(i), _born(i) + 0.02, _born(i) + 0.03, _born(i) + 0.10)
		var here := spot(0, 0, lerpf(-40, 34, up)) - aim.z * 4 * kick * S
		_box.transform = Transform3D(aim, here)
		_box.visible = up > 0.02
		for i in MANY:
			var open := smoothstep(_born(i) - 0.10, _born(i) - 0.02, t) * (1.0 - smoothstep(1.2, 1.4, t))
			var hinge := _tube(i, 33) + Vector3(0, 7.0 if i < 3 else -7.0, 0)
			var swing := Basis(Vector3.RIGHT, (-1.0 if i < 3 else 1.0) * 1.9 * open)
			_doors[i].transform = Transform3D(swing, (hinge + swing * Vector3(0, -7.0 if i < 3 else 7.0, 0)) * S)
			var one: Dictionary = _shots[i]
			var u := clampf((t - _born(i)) / TRIP, 0.0, 1.0)
			var run := pow(u, 1.25)
			var p: Array = one["path"]
			var spot_: Vector3 = p[0].bezier_interpolate(p[1], p[2], p[3], run)
			var next: Vector3 = p[0].bezier_interpolate(p[1], p[2], p[3], minf(run + 0.02, 1.02))
			one["node"].visible = u > 0.0 and u < 1.0 and left > 0.02
			one["node"].transform = Transform3D(_aimed(spot_, next) * Basis(Vector3.BACK, now * 6.0), spot_).scaled_local(Vector3.ONE * 1.25)
			one["halo"].position = spot_ - (next - spot_).normalized() * 18 * S
			Forge.dial(one["halo"], 0.5 * swell(u, 0.0, 0.04, 0.98, 1.0) * left)
			var fade := clampf((t - _born(i) - TRIP) / 0.55, 0.0, 1.0)
			one["plume"].visible = u > 0.0 and fade < 1.0
			tune(one["plume"], {"head": run, "age": fade, "power": 0.62 * left})
			tune(one["tail"], {"head": run, "power": 1.3 * swell(u, 0.0, 0.05, 0.97, 1.0) * left})
		var lock := swell(t, 0.20, 0.34, HIT - 0.02, HIT + 0.05) * left * (1.0 if _end.y <= 0.0 else 0.0)
		for i in _mark.size():
			var turn := now * (0.9 if i != 1 else -1.4) + (i * PI / 2 if i > 1 else 0.0)
			_mark[i].transform = Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * lerpf(1.9, 1.0, lock)), Forge.place(_ground.x, _ground.y, 2.6))
			Forge.dial(_mark[i], 1.5 * lock * (0.7 + 0.3 * sin(now * 26.0)))
		var age := t - HIT if struck else -1.0
		_pose_blaze(_flames, _end, age, 26.0, 62.0, 15.0 if not held else 9.0, 0.026)
		Forge.dial(_boom, 0.34 * swell(t, HIT - 0.01, HIT + 0.02, 1.02, 1.34) * _alive())
		tune(_spark, {"t": age})
		tune(_bits, {"t": age})
		tune(_smoke, {"t": age - 0.08})
		_ripple(_wave, age / 0.36, 0.5, 2.3, 1.5)
		if not _parts.is_empty(): _scatter(t - HIT - BREAKS if struck else -1.0, 46.0, 44.0)
		_shine.light_energy = 0.30 * swell(t, HIT, HIT + 0.02, 1.0, 1.35) * _alive()
		_white.light_energy = 1.15 * up


	static func _born(i: int) -> float:
		return HIT - TRIP + 0.035 * [0, 3, 1, 4, 2, 5][i]


## Drones: cuatro despegan de la carta, rodean la del rival, tienden una red de laseres y la cortan en cuadros.
class Drones extends Base.Tool:
	const HIT := 0.86
	const ENDS := 1.95
	const BREAKS := 0.0
	const POSTS := [Vector2(-43, -53), Vector2(43, -53), Vector2(43, 53), Vector2(-43, 53)]
	const HIGH := 50.0
	## Red sobre la carta: las lineas ya cortadas brillan; las demas esperan al laser que las recorre.
	const NET := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tone : source_color;
uniform float power = 0.0;
uniform vec2 done = vec2(0.0);
uniform float t = 0.0;
float line(float d, float w) { return smoothstep(w, w * 0.2, d) + 0.35 * smoothstep(w * 6.0, 0.0, d); }
void fragment() {
	vec2 p = (UV - 0.5) * vec2(80.0, 100.0);
	vec2 q = abs(p) - vec2(26.0, 37.0);
	float inside = step(max(q.x, q.y), 0.0);
	float x = min(abs(p.x - 9.0), abs(p.x + 9.0));
	float y = min(abs(p.y), min(abs(p.y - 18.0), abs(p.y + 18.0)));
	float down = step(UV.y, done.y);
	float over = step(UV.x, done.x);
	float k = (line(x, 0.8) * down + line(y, 0.8) * over) * inside;
	float grid = max(line(abs(fract(p.x / 6.0) - 0.5) * 6.0, 0.35), line(abs(fract(p.y / 6.0) - 0.5) * 6.0, 0.35)) * 0.16;
	float box = max(abs(q.x + 0.0) < 0.6 && q.y < 0.6 ? 1.0 : 0.0, abs(q.y) < 0.6 && q.x < 0.6 ? 1.0 : 0.0);
	float scan = smoothstep(5.0, 0.0, abs(p.y - mix(-50.0, 50.0, fract(t * 1.3)))) * 0.4;
	ALBEDO = (mix(tone, vec3(1.0), 0.5) * k * 1.3 + tone * (grid + box * 0.8 + scan * grid * 6.0)) * power;
	ALPHA = 0.0;
}
"""
	const PROP := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tone : source_color;
uniform float turn = 0.0;
uniform float power = 1.0;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	if (r > 1.0) discard;
	float a = fract((atan(q.y, q.x) + turn) / 3.14159);
	float blade = pow(a, 3.0) * smoothstep(0.08, 0.2, r);
	float rim = smoothstep(0.86, 0.96, r) * smoothstep(1.0, 0.97, r);
	ALBEDO = (vec3(0.30, 0.33, 0.38) * blade + tone * rim * 0.55) * power;
	ALPHA = (0.45 * blade + 0.10) * power;
}
"""
	var _drones := []                  # {node, props, post}
	var _fence := []
	var _drops := []
	var _wires := []
	var _net: MeshInstance3D
	var _leds: ShaderMaterial
	var _eyes: ShaderMaterial
	var _hot := []
	var _spark: MultiMeshInstance3D
	var _wave: MeshInstance3D
	var _halo: MeshInstance3D
	var _wind: MultiMeshInstance3D
	var _dust: MultiMeshInstance3D
	var _light: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.22, 1.0, 0.42)))
		_leds = f.lamp_paint(tone, 1.3)
		_eyes = f.lamp_paint(tone.lerp(Color.WHITE, 0.3), 1.0)
		for i in 4:
			var node := f.model(["k33 drone"], _build_drone, Transform3D.IDENTITY, null, [_leds, _eyes])
			var props := []
			for q: Vector2 in [Vector2(-15, -13), Vector2(15, -13), Vector2(-15, 13), Vector2(15, 13)]:
				var mesh := PlaneMesh.new()
				mesh.size = Vector2.ONE * 19 * S
				props.append(f.add(mesh, f.paint(PROP, {"tone": tone}), Transform3D(Basis.IDENTITY, Vector3(q.x, 4.6, q.y) * S), node, false))
			_drones.append({"node": node, "props": props, "post": POSTS[i]})
			_fence.append([laser(0.9, tone), laser(0.35, Color.WHITE)])
			_drops.append(laser(0.6, tone))
		for i in 2: _wires.append([laser(1.5, tone), laser(0.6, Color.WHITE), sparks(60, Vector3.ZERO, {"loops": true, "until": 0.10, "life": 0.22, "reach": 46.0, "spread": 1.2, "tone": tone.lerp(Color.WHITE, 0.4), "power": 0.0})])
		var mesh := PlaneMesh.new()
		mesh.size = Vector2(80, 100) * S
		_net = f.add(mesh, f.paint(NET, {"tone": tone}), Transform3D(Basis.IDENTITY, Forge.place(goal.x, goal.y, 2.6)), null, false)
		_spark = sparks(130, _end + Vector3(0, 6, 0) * S, {"until": 0.08, "life": 0.55, "reach": 130.0, "spread": 1.3, "tone": tone, "power": 1.0})
		_wave = f.add(f.frame(Forge.octagon(36, 46, 8), Forge.octagon(34.4, 44.4, 7.5), 0, 0.8, 0.1), f.ray_paint(tone.lerp(Color.WHITE, 0.35)), Transform3D.IDENTITY, null, false)
		_halo = f.halo(_end + Vector3(0, 10, 0) * S, 150, tone, 0.0)
		_wind = smoke(40, spot(0, 0, 3), {"tone": Color(0.50, 0.55, 0.54), "ring": 30.0, "until": 0.25, "life": 0.6, "climb": 5.0, "drift": 60.0, "size": 30.0, "power": 0.22})
		_dust = smoke(34, _end + Vector3(0, 3, 0) * S, {"tone": Color(0.44, 0.50, 0.48), "ring": 28.0, "until": 0.2, "life": 0.7, "climb": 12.0, "drift": 40.0, "size": 30.0, "power": 0.22})
		_light = cubes(RISE, 90, shades(tone), {"shape": Vector3(26, 37, 70), "on": 0.0}, Forge.place(goal.x, goal.y, 2))


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.0, -9.0], [0.0, 9.0], [PI / 2, 0.0]])


	## Dron de cuatro helices: el morro, +Z.
	func _build_drone(n: Node3D) -> void:
		var olive := f.metal(Color(0.34, 0.38, 0.32), 0.40, 0.6, 0.6)
		var coal := f.metal(Color(0.13, 0.14, 0.16), 0.36, 0.5, 0.8)
		f.add(f.prism(poly([[-6, -11], [6, -11], [9, -4], [8, 8], [4, 15], [-4, 15], [-8, 8], [-9, -4]]), -3.4, 4.4, 2.4, true), olive, Transform3D.IDENTITY, n)
		f.add(f.prism(poly([[-3.4, -9], [3.4, -9], [5, 0], [2.6, 10], [-2.6, 10], [-5, 0]]), 3.6, 7.4, 1.6, true), coal, Transform3D.IDENTITY, n)
		f.add(f.prism(poly([[-0.8, -7], [0.8, -7], [0.8, 7], [0, 9], [-0.8, 7]]), 7.2, 8.0, 0.2, true), f.slot(0), Transform3D.IDENTITY, n, false)
		for x: float in [-1.0, 1.0]:
			for z: float in [-1.0, 1.0]:
				f.rod(Vector3(x * 5, 1, z * 4) * S, Vector3(x * 15, 2.4, z * 13) * S, 1.9, coal, n)
				f.add(f.ring(10.0, 1.3, 30), olive, Transform3D(Basis.IDENTITY, Vector3(x * 15, 3.4, z * 13) * S), n)
				f.add(f.ring(10.0, 0.45, 30), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(x * 15, 4.7, z * 13) * S), n, false)
				f.add(f.tube(2.6, 2.0, 5.0, 12), chrome(), Transform3D(Basis.IDENTITY, Vector3(x * 15, 3.4, z * 13) * S), n)
			put(n, f.box(2.0, 2.0, 11, 0.5), chrome(), x * 4.2, -5.0, 9)
			f.add(f.prism(half([[8.4, -4], [11.6, -7], [11.6, 3], [8.0, 6]], x), 0, 2.6, 0.6, true), hazard(), Transform3D.IDENTITY, n)
		f.add(ball(3.8, 18), coal, Transform3D(Basis.IDENTITY, Vector3(0, -2.4, 14) * S), n)
		f.add(ball(2.3, 16), f.slot(1), Transform3D(Basis.IDENTITY, Vector3(0, -2.4, 16.6) * S), n, false)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.6, ENDS) * _alive())
		_opening(t)
		var ground := 1.0 if _end.y <= 0.0 else 0.0
		var net := swell(t, 0.54, 0.60, HIT + 0.02, HIT + 0.10) * left
		var over := smoothstep(0.60, 0.74, t)
		var down := smoothstep(0.70, HIT, t)
		var spots := []
		for i in 4:
			var one: Dictionary = _drones[i]
			var post: Vector2 = one["post"]
			var up := land(t, 0.03 + 0.03 * i, 0.22 + 0.03 * i, 0.4)
			var fly := smoothstep(0.24 + 0.035 * i, 0.48 + 0.025 * i, t)
			var home := smoothstep(1.02 + 0.03 * i, 1.38 + 0.03 * i, t)
			var goal := Forge.place(_ground.x + post.x, _ground.y + post.y, HIGH) + Vector3(0, _end.y, 0)
			var start := spot(post.x * 0.42, post.y * 0.34, lerpf(-10, 42 + 6 * i, up) - 40.0 * home)
			var k := fly * (1.0 - home)
			var arc := (_side3() * (1.0 if i % 2 == 0 else -1.0) * 34.0 + Vector3(0, 26, 0)) * sin(k * PI) * S
			var here := start.lerp(goal, k) + arc + Vector3(sin(now * 5.0 + i), 1.6 * sin(now * 7.0 + i * 2.0), cos(now * 4.0 + i)) * 0.9 * S
			var flat := Vector3(-post.x, 0, -post.y).normalized()
			var nose := _way3().lerp(flat, smoothstep(0.5, 1.0, k)).normalized()
			var bank := 0.55 * sin(fly * PI) * (1.0 - home) + 0.30 * smoothstep(0.8, 1.0, k)
			var show_ := up * (1.0 - smoothstep(1.34, 1.5, t)) * left
			var kick := 0.10 * swell(t, HIT, HIT + 0.02, HIT + 0.04, HIT + 0.14)
			one["node"].transform = Transform3D((look(nose) * Basis(Vector3.RIGHT, bank - kick)).scaled_local(Vector3.ONE * maxf(show_, 0.01) * 1.02), here)
			one["node"].visible = show_ > 0.03
			for p in 4: tune(one["props"][p], {"turn": now * 60.0 * (1.0 if p % 2 == 0 else -1.0) + p})
			spots.append(one["node"].transform * (Vector3(0, -2.4, 17) * S))
		for i in 4:
			var a: Vector3 = spots[i]
			var b: Vector3 = spots[(i + 1) % 4]
			for k in 2:
				stretch(_fence[i][k], a, b)
				Forge.dial(_fence[i][k], [0.9, 1.4][k] * net)
			var post: Vector2 = POSTS[i]
			stretch(_drops[i], a, _end + Vector3(post.x * 0.62, 2, post.y * 0.71) * S * (Vector3.ONE if ground > 0.0 else Vector3(0.3, 0, 0.3)))
			Forge.dial(_drops[i], 0.9 * net)
		# Dos hilos que recorren la carta: uno de lado a lado y otro de arriba abajo.
		var x := lerpf(-40, 40, over)
		var z := lerpf(-50, 50, down)
		var lines := [[Vector3(x, 4, -46), Vector3(x, 4, 46), swell(t, 0.58, 0.61, 0.73, 0.76)], [Vector3(-37, 4, z), Vector3(37, 4, z), swell(t, 0.69, 0.72, HIT - 0.01, HIT + 0.03)]]
		for i in 2:
			var on: float = lines[i][2] * left * ground
			for k in 2:
				stretch(_wires[i][k], _end + lines[i][0] * S, _end + lines[i][1] * S)
				Forge.dial(_wires[i][k], [1.1, 2.0][k] * on)
			_wires[i][2].position = _end + ((lines[i][0] as Vector3).lerp(lines[i][1], 0.5 + 0.4 * sin(now * 37.0))) * S
			tune(_wires[i][2], {"t": now, "power": 1.0 * on})
		tune(_net, {"t": now, "done": Vector2(over, down), "power": 0.95 * swell(t, 0.52, 0.60, HIT + 0.03, HIT + 0.22) * _alive() * ground})
		tune(_spark, {"t": t - HIT})
		tune(_dust, {"t": t - HIT})
		tune(_wind, {"t": t - 0.12 if left > 0.5 else -1.0})
		tune(_light, {"t": now, "on": 1.2 * swell(t, HIT, HIT + 0.08, 1.1, 1.3) * _alive() * ground})
		_ripple(_wave, (t - HIT) / 0.34, 0.8, 1.9, 1.3)
		Forge.dial(_halo, 0.14 * swell(t, HIT - 0.01, HIT + 0.03, HIT + 0.06, HIT + 0.3) * _alive())
		if not _parts.is_empty(): _boxes(t - HIT - BREAKS if struck else -1.0)
		_eyes.set_shader_parameter("power", 0.8 + 1.6 * net)
		_shine.light_energy = 0.12 * swell(t, 0.6, HIT, 1.0, 1.4) * _alive()
		_white.light_energy = 1.25 * smoothstep(0.04, 0.24, t) * (1.0 - smoothstep(1.3, 1.6, t))


	## Los cuadros se separan flotando antes de deshacerse.
	func _boxes(age: float) -> void:
		var u := clampf(age / 0.70, 0.0, 1.0)
		var apart := 1.0 - pow(1.0 - minf(u * 1.6, 1.0), 2.0)
		for i in _parts.size():
			var part: Array = _parts[i]
			var from: Vector3 = part[1]
			part[0].visible = age >= 0.0 and u < 1.0
			part[0].position = Forge.place(_ground.x + from.x * (1.0 + 0.85 * apart), _ground.y + from.z * (1.0 + 0.62 * apart), 2.0 + (14.0 + 6.0 * (i % 3)) * apart)
			part[0].basis = Basis(Vector3(from.z, 0, -from.x).normalized(), -0.36 * apart) * Basis(Vector3.UP, 0.25 * apart * (1.0 if i % 2 == 0 else -1.0)) * (part[2] as Basis)
		_cards.set_shader_parameter("gone", smoothstep(0.42, 1.0, u))
		_cards.set_shader_parameter("heat", 1.0 - 0.5 * u)
