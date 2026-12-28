extends RefCounted
## Armas de las aladas de Kaiba: halcon (Pen K30), alas de viento (K32) y disco de plumas (K33).

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Halcon: despliega las alas de cuchillas, despega y pasa rasante sobre el rival; el viento lo corta.
class Falcon extends Base.Blow:
	const HIT := 0.74
	const ENDS := 1.95
	const BREAKS := 0.02
	const FEATHERS := 7
	const CRESCENT := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tone : source_color;
uniform float power = 0.0;
void fragment() {
	float edge = sin(UV.x * 3.1416);
	float rim = smoothstep(0.62, 0.95, UV.y) * smoothstep(1.0, 0.97, UV.y);
	float haze = UV.y * UV.y * 0.30 * (0.6 + 0.4 * sin(UV.y * 40.0));
	ALBEDO = mix(tone, vec3(1.0), rim * 0.7) * (rim + haze) * edge * power;
	ALPHA = 0.0;
}
"""
	var _bird: Node3D
	var _wings := []
	var _tips := []
	var _winds := []
	var _leds: ShaderMaterial
	var _jet: ShaderMaterial
	var _spark: MultiMeshInstance3D
	var _dust: MultiMeshInstance3D
	var _down: MultiMeshInstance3D
	var _curve: Array


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.40, 1.0, 0.80)))
		_leds = f.lamp_paint(tone, 1.5)
		_jet = f.lamp_paint(Color(0.8, 1.0, 0.95), 1.6)
		_bird = f.model(["k30 falcon"], _build_bird, Transform3D.IDENTITY, null, [_leds, _jet])
		for s: float in [-1.0, 1.0]:
			var arm := f.hub(Vector3(s * 5, 3, 5) * S, _bird)
			f.model(["k30 wing", s], _build_wing.bind(s), Transform3D.IDENTITY, arm, [_leds])
			_wings.append([arm, s])
			var pts := []
			for k in 40:
				var u := k / 39.0 * 0.98 + 0.01
				var pose_ := _flight(u)
				pts.append(pose_ * (Vector3(s * 58, 6, -6) * S))
			_tips.append(trail(pts, 1.8, tone.lerp(Color.WHITE, 0.3), 0.30))
		for i in 3:
			var many := 26
			var tool := Forge._start()
			for k in many + 1:
				var a := (k / float(many) - 0.5) * 2.1
				for j in 2:
					tool.set_uv(Vector2(k / float(many), j))
					tool.set_normal(Vector3.UP)
					var r := lerpf(25.0, 46.0, j) if j == 1 else 46.0 - 23.0 * cos(a * 0.75)
					tool.add_vertex(Vector3(sin(a) * r, 0, cos(a) * r - 26) * S)
			for k in many:
				for j: int in [0, 1, 3, 0, 3, 2]: tool.add_index(k * 2 + j)
			_winds.append(f.add(tool.commit(), f.paint(CRESCENT, {"tone": tone}), Transform3D.IDENTITY, null, false))
		_spark = sparks(150, _end + Vector3(0, 6, 0) * S, {"until": 0.14, "life": 0.6, "reach": 140.0, "spread": 0.9, "way": Vector3(_way.x, 0.6, _way.y), "tone": tone, "power": 1.1})
		_dust = smoke(50, spot(0, 0, 2), {"tone": Color(0.55, 0.66, 0.68), "ring": 26.0, "until": 0.12, "life": 0.6, "climb": 10.0, "drift": 60.0, "size": 34.0, "power": 0.26})
		_down = cubes(RISE, 60, shades(tone), {"shape": Vector3(26, 37, 60), "on": 0.0}, spot(0, 0, 2))


	func take(art: Texture2D, roll: float) -> void:
		var a := atan2(_way.y, _way.x)
		_slice(art, roll, [[a + 0.10, -9.0], [a - 0.12, 9.0]])


	## +Z, hacia donde vuela.
	func _build_bird(n: Node3D) -> void:
		var hull := f.metal(Color(0.70, 0.77, 0.84), 0.44, 0.5, 0.8)
		var deep := f.metal(Color(0.16, 0.34, 0.42), 0.30, 0.35, 0.85)
		f.add(f.prism(PackedVector2Array([Vector2(-5, -20), Vector2(5, -20), Vector2(9, -4), Vector2(8, 10), Vector2(4.6, 20), Vector2(-4.6, 20), Vector2(-8, 10), Vector2(-9, -4)]), -5, 5.5, 3.2, true), hull, Transform3D.IDENTITY, n)
		f.add(f.prism(PackedVector2Array([Vector2(-3, -22), Vector2(3, -22), Vector2(5, -2), Vector2(3, 17), Vector2(-3, 17), Vector2(-5, -2)]), 4, 8.4, 2.0, true), deep, Transform3D.IDENTITY, n)
		put(n, f.box(1.2, 1.2, 24, 0.2), f.slot(0), 0, 8.4, -4, Basis.IDENTITY, false)
		# Cabeza, pico y ojos.
		f.add(f.prism(PackedVector2Array([Vector2(-5, 16), Vector2(5, 16), Vector2(6, 23), Vector2(3.4, 31), Vector2(-3.4, 31), Vector2(-6, 23)]), -1.5, 7.5, 2.6, true), hull, Transform3D.IDENTITY, n)
		f.add(f.prism(PackedVector2Array([Vector2(-2.6, 13), Vector2(2.6, 13), Vector2(2.8, 27), Vector2(0, 33), Vector2(-2.8, 27)]), 6, 9.6, 1.4, true), deep, Transform3D.IDENTITY, n)
		f.add(f.tube(3.6, 0.2, 14, 12), f.metal(Color(1.0, 0.70, 0.16), 0.25, 0.2, 0.7), Transform3D(Basis(Vector3.RIGHT, PI / 2 + 0.28).scaled_local(Vector3(0.8, 1, 1)), Vector3(0, 1.6, 36) * S), n)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(1.2, 1.8, 5, 0.4), f.slot(0), s * 4.9, 5.2, 26, Basis(Vector3.UP, -s * 0.34), false)
			# Turbinas y garras.
			f.add(f.tube(3.6, 3.0, 13, 18), dark(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(s * 8, -2.5, -12) * S), n)
			f.add(f.tube(2.5, 2.5, 1.0, 18), f.slot(1), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(s * 8, -2.5, -19) * S), n, false)
			for k in 3: f.add(f.tube(1.0, 0.1, 8, 8), chrome(), Transform3D(Basis(Vector3.RIGHT, 2.3), Vector3(s * 5 + (k - 1) * 1.9, -7, 3) * S), n)
		for k in 5:   # cola en abanico
			var a := (k - 2) * 0.24
			f.add(f.prism(PackedVector2Array([Vector2(-2.0, 0), Vector2(2.0, 0), Vector2(3.8, -21), Vector2(0, -30), Vector2(-3.8, -21)]), -0.6, 0.6, 0.4, true), deep if k % 2 == 0 else hull, Transform3D(Basis(Vector3.UP, -a), Vector3(0, 1.0 + 0.5 * absf(k - 2), -17) * S), n)
			f.add(f.prism(PackedVector2Array([Vector2(-0.4, -4), Vector2(0.4, -4), Vector2(0.3, -25), Vector2(-0.3, -25)]), 0.4, 1.2, 0.1, true), f.slot(0), Transform3D(Basis(Vector3.UP, -a), Vector3(0, 1.0 + 0.5 * absf(k - 2), -17) * S), n, false)


	func _build_wing(n: Node3D, s: float) -> void:
		var hull := f.metal(Color(0.70, 0.77, 0.84), 0.44, 0.5, 0.8)
		var deep := f.metal(Color(0.16, 0.34, 0.42), 0.30, 0.35, 0.85)
		var elbow := Vector3(s * 24, 5, 9)
		var wrist := Vector3(s * 42, 7, 5)
		f.rod(Vector3.ZERO, elbow * S, 3.0, steel(), n)
		f.rod(elbow * S, wrist * S, 2.5, steel(), n)
		f.add(ball(3.6, 14), dark(), Transform3D(Basis.IDENTITY, elbow * S), n)
		var up := Transform3D(Basis(Vector3.BACK, s * 0.17), Vector3.ZERO)
		f.add(f.prism(PackedVector2Array([Vector2(0, 6), Vector2(s * 24, 15), Vector2(s * 44, 9), Vector2(s * 42, 4.5), Vector2(s * 23, 8), Vector2(0, -1)]), 1.0, 6.0, 1.8, true), deep, up, n)
		f.add(f.prism(PackedVector2Array([Vector2(s * 3, 7.0), Vector2(s * 24, 15.6), Vector2(s * 44, 9.6), Vector2(s * 44, 8.8), Vector2(s * 24, 14.6), Vector2(s * 3, 6.0)]), 2.8, 4.6, 0.2, true), f.slot(0), up, n, false)
		for row in 2:
			for k in 9 - row:
				var u := (k + 0.5 * row) / 8.0
				var root := Vector3(s * lerpf(3, 41, u), lerpf(4.2, 9.0, u) - row * 1.3, lerpf(5, 8, sin(u * PI * 0.9)) + 1.5 * sin(u * PI) - row * 5.0)
				var turn := Basis(Vector3.UP, -s * lerpf(-0.05, 0.85, u * u)) * Basis(Vector3.RIGHT, 0.12)
				var long := lerpf(9, 13, u)
				f.add(f.prism(PackedVector2Array([Vector2(-2.9, 2), Vector2(2.9, 2), Vector2(2.7, -long * 0.7), Vector2(0, -long), Vector2(-2.7, -long * 0.7)]), -0.5, 0.7, 0.4, true), hull if (k + row) % 2 == 0 else steel(), Transform3D(turn, root * S), n)
		for k in FEATHERS:   # plumas: cuchillas en abanico
			var u := k / float(FEATHERS - 1)
			var root := Vector3(s * lerpf(5, 41, u), lerpf(1, 7, u), lerpf(-3, 3, u))
			var long := lerpf(21, 40, u)
			var turn := Basis(Vector3.UP, -s * lerpf(-0.05, 1.10, u * u))
			var wide := lerpf(4.2, 3.4, u)
			f.add(f.prism(PackedVector2Array([Vector2(-wide, 2), Vector2(wide, 2), Vector2(wide * 0.9, -long * 0.72), Vector2(s * wide * 0.3, -long), Vector2(-wide * 0.9, -long * 0.72)]), -0.6, 0.6, 0.45, true), deep if k % 2 == 0 else hull, Transform3D(turn, root * S), n)
			f.add(f.prism(PackedVector2Array([Vector2(-0.4, 0), Vector2(0.4, 0), Vector2(0.3, -long * 0.9), Vector2(-0.3, -long * 0.9)]), 0.4, 1.1, 0.1, true), f.slot(0), Transform3D(turn, root * S), n, false)


	## Vuelo entero, 0-1: sube de su carta, pasa sobre el rival en 0.5, se eleva, gira y vuelve.
	func _flight(u: float) -> Transform3D:
		var out := Vector3(_way.x, 0, _way.y)
		var home := spot(0, 0, 14)
		var hit := _end + Vector3(0, 22, 0) * S
		var side := out.cross(Vector3.UP) * (1.0 if _way.x <= 0.0 else -1.0)
		var points := [home, home + (Vector3(0, 58, 0) - out * 26) * S, hit, hit + (out * 62 + Vector3(0, 46, 0) + side * 26) * S, hit + (side * 84 + Vector3(0, 74, 0)) * S, home + (side * 26 + Vector3(0, 60, 0)) * S, home]
		var x := clampf(u, 0.0, 0.9999) * 6.0
		var i := int(x)
		var a: Vector3 = points[maxi(i - 1, 0)]
		var b: Vector3 = points[i]
		var c: Vector3 = points[i + 1]
		var d: Vector3 = points[mini(i + 2, 6)]
		var p := b.cubic_interpolate(c, a, d, x - i)
		var q := b.cubic_interpolate(c, a, d, x - i + 0.04)
		var run := q - p
		if run.length() < 0.001: run = out * 0.01
		var flat := Vector3(run.x, 0, run.z)
		var ahead := out.lerp(flat.normalized() if flat.length() > 0.02 else out, smoothstep(0.2, 0.34, u) * (1.0 - smoothstep(0.92, 1.0, u)))
		var way := (ahead.normalized() + Vector3(0, clampf(run.y / maxf(run.length(), 0.001), -1, 1) * 0.55 * smoothstep(0.02, 0.2, u) * (1.0 - smoothstep(0.85, 1.0, u)), 0)).normalized()
		var bank := 0.7 * swell(u, 0.42, 0.62, 0.76, 0.94) * (1.0 if _way.x <= 0.0 else -1.0)
		return Transform3D(_aimed(p, p + way) * Basis(Vector3.BACK, bank), p)


	## Parte del vuelo recorrida a la hora t: coge impulso, cae de golpe y vuelve con calma.
	static func _clock(t: float) -> float:
		if t < 0.34: return 0.0
		if t < 0.56: return smoothstep(0.34, 0.60, t) * 0.185
		if t < HIT: return lerpf(0.178, 1.0 / 3.0, pow((t - 0.56) / (HIT - 0.56), 1.5))
		return lerpf(1.0 / 3.0, 1.0, 1.0 - pow(1.0 - clampf((t - HIT) / 0.86, 0.0, 1.0), 1.7))


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.68, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.04, 0.28, 0.5) * (1.0 - smoothstep(1.56, 1.78, t)) * left
		var u := _clock(t)
		var pose_ := _flight(u)
		_bird.transform = Transform3D(pose_.basis.scaled_local(Vector3.ONE * maxf(up, 0.01) * 1.12), pose_.origin - Vector3(0, 16 * (1.0 - up), 0) * S)
		_bird.visible = up > 0.02
		var open := land(t, 0.18, 0.40, 0.8) * (1.0 - smoothstep(1.50, 1.66, t))
		var tuck := swell(t, 0.54, 0.66, 0.74, 0.92)   # las recoge un poco al caer
		var beat := sin(now * 16.0) * 0.22 * (1.0 - tuck) * smoothstep(0.34, 0.44, t)
		for wing: Array in _wings:
			var s: float = wing[1]
			wing[0].basis = Basis(Vector3.UP, s * (1.35 * (1.0 - open) + 0.38 * tuck)) * Basis(Vector3.BACK, s * (0.10 + beat + 0.5 * (1.0 - open)))
			wing[0].scale = Vector3.ONE * lerpf(0.6, 1.0, clampf(open, 0.0, 1.0))
		for tip: MeshInstance3D in _tips: tune(tip, {"head": u, "power": 1.3 * swell(t, 0.50, 0.60, 1.20, 1.45) * left})
		_jet.set_shader_parameter("power", 0.6 + 2.0 * swell(t, 0.40, 0.56, 0.9, 1.3))
		for i in 3:
			var go := clampf((t - HIT + 0.10 - i * 0.055) / 0.34, 0.0, 1.0)
			var here := _path(lerpf(0.62, 1.30, go), lerpf(20, 6, minf(go * 1.6, 1.0)) if _end.y <= 0.0 else _end.y / S, (i - 1.0) * 13)
			_winds[i].transform = Transform3D((_ahead() * Basis(Vector3.BACK, (i - 1.0) * 0.5)).scaled_local(Vector3.ONE * lerpf(0.55, 1.05, go)), here)
			Forge.dial(_winds[i], 1.7 * sin(go * PI) * left)
		tune(_spark, {"t": t - HIT})
		tune(_dust, {"t": t - 0.36})
		tune(_down, {"t": now, "on": 0.8 * swell(t, 0.1, 0.2, 0.4, 0.6) * left})
		if not _parts.is_empty(): _scatter(t - HIT - BREAKS if struck else -1.0, 30.0, 34.0)
		_shine.light_energy = 0.10 * swell(t, HIT - 0.05, HIT, 0.9, 1.2) * _alive()
		_white.light_energy = 0.7 * up


## Alas: dos alas de acero se abren sobre la carta y de un aletazo sueltan tres hojas de viento.
class Wings extends Base.Arm:
	const HIT := 0.76
	const ENDS := 1.75
	const BREAKS := 0.04
	const BEAT := 0.62
	const ROWS := [[9, 74.0, 34.0, 0.0], [8, 48.0, 27.0, 2.2], [7, 27.0, 19.0, 4.4]]   # plumas, largo por fuera, por dentro, altura
	const BLADE := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tone : source_color;
uniform float power = 0.0;
void fragment() {
	float ends = smoothstep(0.0, 0.30, UV.x) * smoothstep(1.0, 0.70, UV.x);
	float edge = smoothstep(0.80, 0.97, UV.y) * smoothstep(1.0, 0.985, UV.y);
	float body = pow(max(UV.y, 0.0), 1.7);
	float streak = 0.7 + 0.3 * sin(UV.x * 90.0 + UV.y * 7.0);
	ALBEDO = (mix(tone, vec3(1.0), 0.8) * edge * 1.5 + tone * body * 0.95 * streak) * ends * power;
	ALPHA = 0.45 * body * ends * min(power, 1.0);
}
"""
	var _feathers := []                # {node, s, row, k, u}
	var _arms := []
	var _gem: Node3D
	var _blades := []
	var _cuts := []
	var _leds: ShaderMaterial
	var _loose: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _gust := []
	var _puff: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.36, 0.86, 1.0)))
		_leds = f.lamp_paint(tone.lerp(Color.WHITE, 0.2), 1.2)
		for s: float in [-1.0, 1.0]:
			for row in 3:
				var q: Array = ROWS[row]
				for k: int in q[0]:
					var u := k / float(q[0] - 1)
					var long: float = lerpf(q[1], q[2], pow(u, 0.9))
					var item := f.model(["k32 plume", row, snappedf(long, 0.5)], _build_feather.bind(snappedf(long, 0.5), row), Transform3D.IDENTITY, null, [_leds])
					_feathers.append({"node": item, "s": s, "row": row, "u": u, "high": q[3] + 0.35 * k})
			var bones := []
			for r: float in [4.2, 3.4]: bones.append(f.add(f.tube(r, r * 0.72, 1.0, 14), chrome(), Transform3D.IDENTITY))
			for r: float in [5.6, 4.6]: bones.append(f.add(ball(r, 18), steel(), Transform3D.IDENTITY))
			_arms.append(bones)
		_gem = f.model(["k32 keel"], _build_keel, Transform3D.IDENTITY, null, [_leds])
		for i in 3: _blades.append(_moon([62.0, 48.0, 54.0][i]))
		for a: float in [0.62, -0.62, 0.02]:
			_cuts.append([f.add(f.prism(PackedVector2Array([Vector2(-62, 0), Vector2(0, -1.7), Vector2(62, 0), Vector2(0, 1.7)]), 0, 0.8, 0.1, true), f.ray_paint(tone.lerp(Color.WHITE, 0.6)), Transform3D(_ahead() * Basis(Vector3.UP, a), Forge.place(goal.x, goal.y, 5)), null, false), a])
		_loose = _swarm(f.prism(PackedVector2Array([Vector2(-1.8, -7), Vector2(1.8, -7), Vector2(2.4, 2), Vector2(0, 9), Vector2(-2.4, 2)]), -0.2, 0.2, 0.1, true), 26, f.paint(CHUNKS, {"size": 1.7, "spin": 5.0, "deep": Color(0.30, 0.52, 0.66), "bright": Color(0.62, 0.80, 0.94)}), [Color.WHITE], [], null, spot(0, 0, 40))
		_spark = sparks(240, _end + Vector3(0, 8, 0) * S, {"until": 0.16, "life": 0.6, "reach": 150.0, "spread": 0.7, "way": Vector3(_way.x, 0.5, _way.y), "tone": tone, "power": 0.9})
		for i in 6: _gust.append(trail(_gust_path(i), 1.0, tone.lerp(Color.WHITE, 0.4), 0.5))
		_puff = smoke(40, _end + Vector3(0, 6, 0) * S, {"tone": Color(0.66, 0.80, 0.88), "ring": 24.0, "until": 0.2, "life": 0.7, "climb": 18.0, "drift": 60.0, "size": 36.0, "power": 0.24})


	func take(art: Texture2D, roll: float) -> void:
		var a := atan2(-_way.y, -_way.x)
		_slice(art, roll, [[a + 0.62, 3.0], [a - 0.62, -3.0], [a + 0.02, 1.0]])


	func _gust_path(i: int) -> Array:
		var out := []
		var side: float = [-46, 40, -22, 20, -64, 60][i]
		for k in 31:
			var u := k / 30.0
			out.append(_path(lerpf(-0.05, 1.5, u), 22 + 16 * sin(u * 5.0 + i), side * (1.0 - 0.35 * u) + 9 * sin(u * 7.0 + i * 2.0)))
		return out


	## Media luna de viento, con el filo hacia +Z.
	func _moon(wide: float) -> MeshInstance3D:
		var tool := Forge._start()
		for i in 41:
			var g := lerpf(-1.15, 1.15, i / 40.0)
			for k in 2:
				var r := wide if k == 1 else wide * lerpf(1.0, 0.48, cos(g))
				tool.set_uv(Vector2(i / 40.0, k))
				tool.set_normal(Vector3.UP)
				tool.add_vertex(Vector3(sin(g) * r, 0, cos(g) * r - wide * 0.8) * S)
		for i in 40:
			for k: int in [0, 1, 3, 0, 3, 2]: tool.add_index(i * 2 + k)
		return f.add(tool.commit(), f.paint(BLADE, {"tone": tone}), Transform3D.IDENTITY, null, false)


	## Pluma de acero: el cañon en el origen, la punta hacia +Z.
	func _build_feather(n: Node3D, long: float, row: int) -> void:
		var paint: Material = [f.metal(Color(0.40, 0.58, 0.76), 0.40, 0.45, 0.75), f.metal(Color(0.24, 0.42, 0.64), 0.40, 0.45, 0.75), f.metal(Color(0.66, 0.78, 0.88), 0.42, 0.35, 0.60)][row]
		var w := 4.8 - row * 0.5
		f.add(f.prism(PackedVector2Array([Vector2(-w * 0.45, 0), Vector2(w * 0.45, 0), Vector2(w, long * 0.30), Vector2(w * 0.95, long * 0.78), Vector2(w * 0.1, long), Vector2(-w * 0.8, long * 0.82), Vector2(-w, long * 0.34)]), -0.9, 0.9, 0.8, true), paint, Transform3D.IDENTITY, n)
		f.add(f.prism(PackedVector2Array([Vector2(-0.45, 2), Vector2(0.45, 2), Vector2(0.2, long * 0.92)]), 0.7, 1.5, 0.2, true), f.slot(0) if row == 0 else chrome(), Transform3D.IDENTITY, n, false)
		for k in 3: f.add(f.prism(PackedVector2Array([Vector2(0, long * (0.34 + k * 0.17)), Vector2(w * 0.95, long * (0.44 + k * 0.17)), Vector2(w * 0.95, long * (0.455 + k * 0.17)), Vector2(0, long * (0.36 + k * 0.17))]), 0.6, 1.1, 0.1, true), dark(), Transform3D.IDENTITY, n, false)


	func _build_keel(n: Node3D) -> void:
		f.add(f.prism(PackedVector2Array([Vector2(0, -24), Vector2(9, -8), Vector2(7, 12), Vector2(0, 22), Vector2(-7, 12), Vector2(-9, -8)]), -4, 6, 3.0, true), steel(), Transform3D.IDENTITY, n)
		f.add(f.prism(PackedVector2Array([Vector2(0, -12), Vector2(4.4, 0), Vector2(0, 12), Vector2(-4.4, 0)]), 5.6, 9, 1.6, true), f.slot(0), Transform3D.IDENTITY, n, false)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.4, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.03, 0.26, 0.4) * (1.0 - smoothstep(1.16, 1.46, t)) * left
		var open := smoothstep(0.14, 0.44, t) * (1.0 - smoothstep(1.06, 1.32, t))
		# Se echan atras y dan el aletazo hacia el rival.
		var draw := swell(t, 0.44, BEAT - 0.02, BEAT, BEAT + 0.09)
		var beat := swell(t, BEAT, BEAT + 0.12, BEAT + 0.18, BEAT + 0.44)
		var here := spot(0, 8 * facing, lerpf(4, 46, up) + 5 * draw)
		var body := _ahead() * Basis(Vector3.RIGHT, 0.10 * draw - 0.16 * beat)
		if facing > 0.0: body = Basis(Quaternion(body).slerp(Quaternion(Basis(Vector3.RIGHT, 0.45) * body), 0.6))
		_gem.transform = Transform3D(body.scaled_local(Vector3.ONE * maxf(up, 0.01)), here)
		_gem.visible = up > 0.02
		for i in 2:
			var s := [-1.0, 1.0][i] as float
			var lift := 0.55 * draw - 0.55 * beat + 0.10 * sin(now * 5.0) * open * (1.0 - draw)
			var joints := _joints(s, open, draw, beat, lift)
			var world := joints.map(func(p: Vector3) -> Vector3: return here + body * p * S * maxf(up, 0.01))
			stretch(_arms[i][0], world[0], world[1])
			stretch(_arms[i][1], world[1], world[2])
			for k in 2: _arms[i][2 + k].position = world[k + 1]
			for item: Node3D in _arms[i]: item.visible = up > 0.06
		for one: Dictionary in _feathers:
			var s: float = one["s"]
			var u: float = one["u"]
			var row: int = one["row"]
			var lift := 0.55 * draw - 0.55 * beat + 0.10 * sin(now * 5.0) * open * (1.0 - draw)
			var joints := _joints(s, open, draw, beat, lift)
			# u 0 en la punta del ala, 1 en el hombro.
			var root: Vector3 = joints[2].lerp(joints[1], u / 0.55) if u < 0.55 else joints[1].lerp(joints[0], (u - 0.55) / 0.45)
			var fan := lerpf(1.55, 2.95, pow(u, 0.85))              # hacia donde apunta: de fuera hacia atras
			fan = lerpf(2.9, fan + 0.35 * draw - 0.75 * beat * (1.0 - 0.5 * u), open)
			var turn := Basis(Vector3.UP, s * fan) * Basis(Vector3.BACK, s * 0.12) * Basis(Vector3.RIGHT, -lift * 0.35)
			var node: Node3D = one["node"]
			node.transform = Transform3D((body * turn).scaled_local(Vector3.ONE * maxf(up * lerpf(0.55, 1.0, open), 0.01)), here + body * (root + Vector3(0, one["high"] - 3, 0)) * S * maxf(up, 0.01))
			node.visible = up > 0.03
		for i in 3:
			var born := BEAT + 0.045 + 0.035 * i
			var u := clampf((t - born) / 0.15, 0.0, 1.0)
			var past := clampf((t - born - 0.15) / 0.22, 0.0, 1.0)
			var go := u + 0.42 * past * (0.0 if held else 1.0)
			_blades[i].transform = Transform3D((_ahead() * Basis(Vector3.BACK, [0.45, -0.45, 0.0][i])).scaled_local(Vector3.ONE * lerpf(0.55, 1.12, u)), _path(go, lerpf(40, 14, u), [-9, 9, 0][i]))
			Forge.dial(_blades[i], 1.25 * smoothstep(0.0, 0.2, u) * (1.0 - past) * left)
			var cut := swell(t, HIT + 0.02 * i, HIT + 0.03 + 0.02 * i, 0.92, 1.18) * _alive() * (1.0 if _end.y <= 0.0 else 0.0)
			Forge.dial(_cuts[i][0], 0.95 * cut)
			_cuts[i][0].scale = Vector3(lerpf(0.3, 1.0, cut), 1, lerpf(0.4, 1.2, cut))
		for i in 6: tune(_gust[i], {"head": (t - BEAT - 0.02 * i) / 0.34 * 1.5, "power": 0.75 * swell(t, BEAT, BEAT + 0.05, 0.98, 1.2) * left})
		tune(_loose, {"t": t - BEAT})
		tune(_spark, {"t": t - HIT})
		tune(_puff, {"t": t - HIT})
		if not _parts.is_empty(): _blow_away(t - HIT - BREAKS if struck else -1.0)
		_leds.set_shader_parameter("power", 0.5 + 0.7 * open + 1.0 * maxf(draw, beat))
		_shine.light_energy = 0.22 * swell(t, HIT, HIT + 0.02, 0.92, 1.25) * _alive()
		_white.light_energy = 0.55 * up


	## Hombro, codo y muñeca del ala.
	func _joints(s: float, open: float, draw: float, beat: float, lift: float) -> Array:
		var a := lerpf(0.35, 1.25, open) + 0.30 * draw - 0.55 * beat
		var b := lerpf(2.7, 1.55, open) + 0.30 * draw - 0.85 * beat
		var one := Vector3(s * 7, 0, 2)
		var two := one + Vector3(s * sin(a) * cos(lift), sin(lift), cos(a) * cos(lift)) * lerpf(22.0, 32.0, open)
		var three := two + Vector3(s * sin(b) * cos(lift), sin(lift) * 1.2, cos(b) * cos(lift)) * lerpf(20.0, 36.0, open)
		return [one, two, three]


	## Los trozos se van volando hacia atras, como hojas.
	func _blow_away(age: float) -> void:
		var u := clampf(age / 0.70, 0.0, 1.0)
		var run := 1.0 - pow(1.0 - u, 1.8)
		for i in _parts.size():
			var part: Array = _parts[i]
			var from: Vector3 = part[1]
			var way := (_way3() * 1.0 + from.normalized() * 0.55).normalized()
			part[0].visible = age >= 0.0 and u < 1.0
			part[0].position = Forge.place(_ground.x + from.x, _ground.y + from.z, 2.0) + (way * 78 * run * (0.7 + 0.12 * (i % 4)) + Vector3(0, 38 * sin(u * PI * 0.75), 0)) * S
			part[0].basis = Basis(Vector3(from.z, 0.6, -from.x).normalized(), 2.6 * run * (1.0 if i % 2 == 0 else -1.0)) * (part[2] as Basis)
		_cards.set_shader_parameter("gone", smoothstep(0.35, 1.0, u))
		_cards.set_shader_parameter("heat", 0.7)


## Disco de plumas: las plumas de acero salen de la carta, se montan en una rueda y siegan de ida y de vuelta.
class Disc extends Base.Tool:
	const HIT := 0.70
	const ENDS := 1.85
	const BREAKS := 0.0
	const MANY := 15
	const AGAIN := 0.24                # de la ida a la vuelta
	const WHEEL := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tone : source_color;
uniform float power = 0.0;
uniform float turn = 0.0;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	if (r > 1.0) discard;
	float a = (atan(q.y, q.x) + turn) / 6.28318;
	float arc = 0.0;
	for (int i = 0; i < 6; i++) {
		float k = float(i);
		float at_ = 0.38 + 0.105 * k;
		float tail = fract(a * (1.0 + mod(k, 2.0)) + k * 0.37);
		arc += smoothstep(0.030, 0.0, abs(r - at_)) * pow(tail, 2.2) * (0.35 + 0.14 * k);
	}
	float edge = smoothstep(0.90, 0.965, r) * smoothstep(1.0, 0.975, r) * (0.55 + 0.45 * pow(fract(a * 3.0), 1.5));
	ALBEDO = (tone * arc + mix(tone, vec3(1.0), 0.6) * edge * 1.2 + tone * 0.05 * smoothstep(0.3, 0.9, r)) * power;
	ALPHA = 0.0;
}
"""
	var _plumes := []
	var _core: Node3D
	var _hub: Node3D
	var _blur: MeshInstance3D
	var _leds: ShaderMaterial
	var _trail_: MeshInstance3D
	var _stream: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _loose: MultiMeshInstance3D
	var _wave: MeshInstance3D
	var _halo: MeshInstance3D
	var _cut: Array = []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.50, 0.12)))
		_leds = f.lamp_paint(tone.lerp(Color.WHITE, 0.15), 1.2)
		_hub = f.hub()
		_core = f.model(["k33 disc"], _build_core, Transform3D.IDENTITY, _hub, [_leds])
		for i in MANY: _plumes.append(f.model(["k33 plume", i % 3], _build_plume.bind(i % 3), Transform3D.IDENTITY, null, [_leds]))
		var mesh := PlaneMesh.new()
		mesh.size = Vector2.ONE * 112 * S
		_blur = f.add(mesh, f.paint(WHEEL, {"tone": tone}), Transform3D(Basis.IDENTITY, Vector3(0, 3, 0) * S), _hub, false)
		var pts := []
		for k in 60: pts.append(_flight(k / 59.0))
		_trail_ = trail(pts, 2.0, tone, 0.26)
		_stream = sparks(120, Vector3.ZERO, {"loops": true, "until": 0.10, "life": 0.28, "reach": 120.0, "spread": 0.55, "way": Vector3(-_way.y, 0.35, _way.x), "tone": tone.lerp(Color.WHITE, 0.3), "power": 0.0})
		_spark = sparks(110, _end + Vector3(0, 8, 0) * S, {"until": 0.10, "life": 0.55, "reach": 140.0, "spread": 1.1, "tone": tone, "power": 1.0})
		_loose = _swarm(f.prism(poly([[-1.8, -7], [1.8, -7], [2.4, 2], [0, 9], [-2.4, 2]]), -0.2, 0.2, 0.1, true), 26, f.paint(CHUNKS, {"size": 1.4, "spin": 5.0, "deep": Color(0.50, 0.18, 0.06), "bright": Color(0.96, 0.66, 0.30)}), [Color.WHITE], [], null, _end + Vector3(0, 10, 0) * S)
		_wave = f.add(f.ring(30, 1.5), f.ray_paint(tone.lerp(Color.WHITE, 0.35)), Transform3D.IDENTITY, null, false)
		_halo = f.halo(_end + Vector3(0, 10, 0) * S, 150, tone, 0.0)
		for a: float in [0.42, -0.42]:
			_cut.append(f.add(f.prism(poly([[-60, 0], [0, -1.6], [60, 0], [0, 1.6]]), 0, 0.7, 0.1, true), f.ray_paint(tone.lerp(Color.WHITE, 0.65)), Transform3D(_ahead() * Basis(Vector3.UP, PI / 2 + a), Forge.place(goal.x, goal.y, 4)), null, false))


	func take(art: Texture2D, roll: float) -> void:
		var a := atan2(_way.y, _way.x) + PI / 2
		_slice(art, roll, [[a + 0.42, 0.0], [a - 0.42, 1.0]])


	## Pluma-cuchilla: la raiz en el origen, la punta hacia +Z y combada como en una rueda dentada.
	func _build_plume(n: Node3D, kind: int) -> void:
		var paint: Material = [f.metal(Color(0.80, 0.34, 0.12), 0.34, 0.45, 0.75), f.metal(Color(0.92, 0.66, 0.30), 0.32, 0.4, 0.8), f.metal(Color(0.52, 0.14, 0.10), 0.36, 0.5, 0.75)][kind]
		f.add(f.prism(poly([[-2.2, 0], [2.2, 0], [6.4, 11], [6.0, 26], [-1.0, 43], [-3.6, 28], [-4.8, 12]]), -0.9, 0.9, 0.7, true), paint, Transform3D.IDENTITY, n)
		f.add(f.prism(poly([[-0.5, 0], [0.5, 0], [0.9, 20], [-0.7, 40]]), 0.7, 1.5, 0.2, true), chrome(), Transform3D.IDENTITY, n, false)
		f.add(f.prism(poly([[6.5, 11], [6.1, 26], [-0.9, 43], [5.2, 26], [5.6, 12]]), 0.6, 1.3, 0.05, true), f.slot(0), Transform3D.IDENTITY, n, false)
		for k in 3: f.add(f.prism(poly([[0.6, 9 + k * 7.0], [5.6, 13 + k * 6.4], [5.6, 13.7 + k * 6.4], [0.6, 9.9 + k * 7.0]]), 0.6, 1.1, 0.1, true), dark(), Transform3D.IDENTITY, n, false)


	func _build_core(n: Node3D) -> void:
		f.add(f.frame(Forge.ngon(15, 24), Forge.ngon(9.5, 24), -2.4, 3.4, 1.4), steel(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(12.8, 24), Forge.ngon(11.6, 24), 3.0, 4.2, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		f.add(ball(6.4, 24), f.slot(0), Transform3D(Basis.from_scale(Vector3(1, 0.6, 1)), Vector3(0, 1.5, 0) * S), n, false)
		for k in 5:
			var a := k * TAU / 5
			f.rod(Vector3(cos(a) * 5, 1, sin(a) * 5) * S, Vector3(cos(a) * 11, 1, sin(a) * 11) * S, 1.3, chrome(), n)


	## Vuelo 0-1: de su carta al rival (0.36), se pasa, da la vuelta y vuelve por el rival (0.64) a casa.
	func _flight(u: float) -> Vector3:
		var high := 40.0 - 32.0 * swell(u, 0.10, 0.32, 0.68, 0.92)
		if u <= 0.36: return _path(u / 0.36, high, 10.0 * sin(u / 0.36 * PI))
		if u >= 0.64: return _path((1.0 - u) / 0.36, high, -10.0 * sin((1.0 - u) / 0.36 * PI))
		var a := (u - 0.36) / 0.28
		return _path(1.0 + 0.36 * sin(a * PI), high, -26.0 * sin(a * TAU))


	func _clock(t: float) -> float:
		if held: return 0.36 * pow(clampf((t - 0.46) / (HIT - 0.46), 0.0, 1.0), 1.5) - 0.36 * smoothstep(HIT + 0.02, HIT + 0.42, t)
		if t < HIT: return 0.36 * pow(clampf((t - 0.46) / (HIT - 0.46), 0.0, 1.0), 1.5)
		if t < HIT + AGAIN: return lerpf(0.36, 0.64, (t - HIT) / AGAIN)
		return lerpf(0.64, 1.0, 1.0 - pow(1.0 - clampf((t - HIT - AGAIN) / 0.30, 0.0, 1.0), 1.8))


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.5, ENDS) * _alive())
		_opening(t)
		var up := smoothstep(0.04, 0.20, t)
		var run := _clock(t)
		var here := _flight(clampf(run, 0.0, 1.0))
		if t < 0.46: here = spot(0, 0, 40.0 * land(t, 0.05, 0.32, 0.4))
		if held: here.y += _end.y * smoothstep(0.1, 0.36, run)
		var away := smoothstep(1.24, 1.48, t)
		var show_ := left * (1.0 - away)
		# Gira cada vez mas deprisa; en los bocetos el angulo cuenta.
		var turn := 60.0 * maxf(t - 0.30, 0.0) * smoothstep(0.30, 0.55, t) + 2.0 * t
		var lean := Basis(Vector3.RIGHT, 0.20 * facing * swell(t, 0.40, 0.55, 0.62, HIT)) * Basis(Vector3.BACK, 0.16 * sin(run * TAU))
		_hub.transform = Transform3D(lean.scaled_local(Vector3.ONE * maxf(up * show_, 0.01)), here)
		_hub.visible = up * show_ > 0.03
		_core.basis = Basis(Vector3.UP, -turn)
		tune(_blur, {"turn": turn * 1.0, "power": 1.0 * smoothstep(0.42, 0.58, t) * (1.0 - smoothstep(1.16, 1.3, t)) * left})
		for i in MANY:
			var a := i * TAU / MANY - turn
			var out := Vector3(sin(a), 0, cos(a))
			var seat := here + lean * (out * 11.0 + Vector3(0, 0.5 * (i % 3), 0)) * S
			var pose_ := lean * Basis(Vector3.UP, a + 0.62) * Basis(Vector3.BACK, 0.20)
			# Salen sueltas de la carta y cada una vuela a su sitio.
			var k := smoothstep(0.05 + 0.011 * i, 0.22 + 0.014 * i, t)
			var g := i * 2.39996
			var wild := spot(cos(g) * 62 * sin(k * PI), sin(g) * 50 * sin(k * PI), 6 + 70 * sin(k * PI * 0.8))
			var p := wild.lerp(seat, smoothstep(0.35, 1.0, k))
			var b := Quaternion((Basis(Vector3.UP, g + 5.0 * k) * Basis(Vector3.RIGHT, 1.4 * (1.0 - k))).orthonormalized()).slerp(Quaternion(pose_.orthonormalized()), smoothstep(0.4, 1.0, k))
			if away > 0.0: p += (out * 40.0 + Vector3(0, 20, 0)) * away * S
			_plumes[i].transform = Transform3D(Basis(b).scaled_local(Vector3.ONE * maxf(minf(k * 3.0, 1.0) * show_, 0.01)), p)
			_plumes[i].visible = k > 0.01 and show_ > 0.03
		tune(_trail_, {"head": clampf(run, 0.0, 1.0) * 1.0, "power": 0.9 * swell(t, 0.48, 0.54, 1.1, 1.3) * left})
		var saw := swell(t, HIT - 0.04, HIT, HIT + 0.05, HIT + 0.10) + swell(t, HIT + AGAIN - 0.04, HIT + AGAIN, HIT + AGAIN + 0.04, HIT + AGAIN + 0.10)
		_stream.position = here + Vector3(0, 3, 0) * S
		tune(_stream, {"t": now, "power": 0.7 * minf(saw, 1.0) * _alive()})
		tune(_spark, {"t": t - HIT - AGAIN if not held else t - HIT})
		tune(_loose, {"t": t - HIT - AGAIN + 0.03})
		_ripple(_wave, (t - HIT - AGAIN) / 0.34, 0.6, 2.3, 1.4)
		Forge.dial(_halo, 0.18 * minf(saw, 1.0) * _alive())
		for i in 2:
			var from := HIT + AGAIN * i
			_cut[i].scale = Vector3(lerpf(0.3, 1.1, smoothstep(from - 0.02, from + 0.05, t)), 1, 1)
			Forge.dial(_cut[i], 1.3 * swell(t, from - 0.01, from + 0.03, from + 0.10, from + 0.24) * _alive() if _end.y <= 0.0 else 0.0)
		if not _parts.is_empty(): _shear(t - HIT if struck else -1.0)
		_shine.light_energy = 0.16 * minf(saw, 1.0) * _alive()
		_white.light_energy = 1.1 * up * (1.0 - away)


	## A la ida la carta queda partida; a la vuelta, saltan los trozos.
	func _shear(age: float) -> void:
		var one := smoothstep(0.0, 0.14, age)
		var u := clampf((age - AGAIN) / 0.55, 0.0, 1.0)
		for i in _parts.size():
			var part: Array = _parts[i]
			var from: Vector3 = part[1]
			var out := from.normalized() * (5.0 * one + 44.0 * sqrt(u))
			part[0].visible = age >= 0.0 and u < 1.0
			part[0].position = Forge.place(_ground.x + from.x + out.x, _ground.y + from.z + out.z, 1.0 + 3.0 * one + 34.0 * sin(u * PI) * (0.6 + 0.3 * (i % 3)))
			part[0].basis = Basis(Vector3(from.z, 0, -from.x).normalized(), -0.10 * one - 0.9 * u) * (part[2] as Basis)
		_cards.set_shader_parameter("gone", smoothstep(0.35, 1.0, u))
		_cards.set_shader_parameter("heat", 1.0 - 0.6 * u)
