extends RefCounted
## Campeones de Kaiba (Pen K34): polilla imperial de los insectos y bestia titan de bestias, dinosaurios y reptiles.

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Body := preload("res://scenes/duel/duel_champions_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## La polilla emperatriz: abre cuatro alas con ojos de luz y bate polvo que deshace la carta.
class Moth extends Body.Champion:
	const HIT := 0.86
	const ENDS := 2.1
	const BREAKS := 0.0
	const FILM := "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled;" + Forge.NOISE + """
uniform vec3 tone : source_color;
uniform float t = 0.0;
uniform float heat = 0.0;
uniform vec2 root = vec2(0.0);
uniform vec3 eye_a = vec3(0.5, 0.5, 0.1);        // centro y radio, en UV
uniform vec3 eye_b = vec3(0.8, 0.2, 0.05);
void fragment() {
	float edge = COLOR.r;                            // 0 en el borde
	vec2 p = UV;
	vec2 d = p - root;
	float a = atan(d.y, d.x);
	float r = length(d);
	float n = noise(p * 11.0) * 0.55 + noise(p * 31.0) * 0.45;
	// Escamas de metal oscuro, mas claras hacia la raiz.
	float scale_ = 0.75 + 0.5 * noise(vec2(a * 60.0, r * 46.0));
	vec3 c = mix(vec3(0.10, 0.045, 0.012), vec3(0.012, 0.016, 0.030), smoothstep(0.05, 0.75, r + 0.25 * (n - 0.5))) * scale_ * 1.5;
	float wave = edge + 0.030 * sin(a * 21.0) + 0.02 * (n - 0.5);
	c += vec3(0.34, 0.15, 0.03) * smoothstep(0.05, 0.0, abs(wave - 0.30)) * scale_;
	c += vec3(0.20, 0.10, 0.03) * smoothstep(0.03, 0.0, abs(wave - 0.42)) * scale_;
	c += tone * smoothstep(0.012, 0.002, abs(wave - 0.215)) * (0.45 + 0.9 * heat);
	c += tone * smoothstep(0.030, 0.0, abs(edge - 0.030)) * (0.25 + 0.6 * heat);
	float dots = smoothstep(0.20, 0.10, length((fract(vec2(a * 9.0, edge * 8.0)) - 0.5) * vec2(0.7, 1.0))) * step(edge, 0.125) * step(0.03, edge);
	c += mix(tone, vec3(0.3, 1.0, 0.9), 0.35) * dots * (0.35 + 0.7 * heat);
	for (int i = 0; i < 2; i++) {
		vec3 e = i == 0 ? eye_a : eye_b;
		vec2 w = (p - e.xy) / e.z;
		float q = length(w);
		float in_ = smoothstep(1.02, 0.96, q);
		// Ojo de pavo real: pupila negra descentrada, luna turquesa y dos aros finos.
		float pupil = smoothstep(0.46, 0.40, length(w - vec2(0.0, 0.10)));
		float moon = smoothstep(0.74, 0.66, length(w)) * (1.0 - smoothstep(0.62, 0.50, length(w - vec2(0.0, 0.22))));
		vec3 iris = mix(vec3(0.02, 0.05, 0.08), vec3(0.32, 0.13, 0.02), smoothstep(0.55, 0.95, q)) * scale_ * 1.3;
		iris += vec3(0.05, 0.75, 0.78) * moon * (0.55 + 1.1 * heat);
		iris *= 1.0 - 0.96 * pupil;
		iris += tone * (smoothstep(0.045, 0.01, abs(q - 0.92)) + 0.7 * smoothstep(0.035, 0.01, abs(q - 0.76))) * (0.55 + 1.0 * heat);
		c = mix(c, iris, in_);
	}
	ALBEDO = c;
}
"""
	## Polvo de alas: rombos que salen de las dos alas y se enroscan camino de la carta.
	const DUST := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 tone : source_color;
uniform float t = 0.0;
uniform float on = 0.0;          // desde cuando salen
uniform float off = 9.0;
uniform vec3 from;
uniform vec3 to;
uniform vec3 side;
varying float lit;
float h(float p) { return fract(sin(p * 91.7) * 43758.5453); }
void vertex() {
	float id = float(INSTANCE_ID);
	float life = 0.26 + 0.16 * h(id + 1.0);
	float turn = (t - on) / life - h(id + 2.0) * 1.6;
	float lap = floor(turn);
	float u = fract(turn);
	float born = t - u * life;
	float w = h(id + 3.0) * 2.0 - 1.0;
	vec3 a = from + side * w * 0.62 + vec3(0.0, 0.10 * h(id + 4.0), 0.10 * h(id + 5.0));
	vec3 b = to + vec3((h(id + 6.0) - 0.5) * 0.46, 0.05 + 0.16 * h(id + 7.0), (h(id + 8.0) - 0.5) * 0.66);
	float g = u * 7.0 + h(id + 9.0) * 6.28;
	float r = 0.15 * sin(u * 3.1416);
	vec3 p = mix(a, b, pow(u, 1.25)) + vec3(cos(g), sin(g), 0.4 * sin(g * 1.3)) * r + vec3(0.0, 0.26 * sin(u * 3.1416), 0.0);
	float live = step(0.0, lap) * step(born, off) * smoothstep(0.0, 0.1, u) * smoothstep(1.0, 0.82, u);
	float spin = t * 14.0 + id;
	vec3 v = VERTEX * (0.5 + 1.1 * h(id + 10.0)) * live;
	v.xz = mat2(vec2(cos(spin), sin(spin)), vec2(-sin(spin), cos(spin))) * v.xz;
	v.xy = mat2(vec2(cos(spin * 0.7), sin(spin * 0.7)), vec2(-sin(spin * 0.7), cos(spin * 0.7))) * v.xy;
	lit = 0.35 + 0.9 * pow(abs(sin(spin * 1.3)), 3.0);
	VERTEX = v + p;
}
void fragment() { ALBEDO = mix(tone, vec3(1.0), 0.25 + 0.4 * lit) * lit * 1.1; }
"""
	var _wings := []
	var _film := []
	var _dust: MultiMeshInstance3D
	var _husk: MeshInstance3D
	var _gust := []
	var _ash: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.66, 0.14)))
		_summon(dress, 1.0, Color(0.55, 1.0, 0.30), {"until": 0.2, "reach": 90.0}, Color(0.42, 0.32, 0.16))
		_lit = 1.1
		_body = _part(["moth"], _build_body)
		for q: Array in [[true, -1.0], [true, 1.0], [false, -1.0], [false, 1.0]]:
			var skin := f.paint(FILM, {"tone": tone, "root": Vector2(0.02, 0.10) if q[0] else Vector2(0.02, 0.95),
				"eye_a": Vector3(0.60, 0.60, 0.125) if q[0] else Vector3(0.46, 0.48, 0.150), "eye_b": Vector3(0.87, 0.86, 0.045) if q[0] else Vector3(0.70, 0.17, 0.055)})
			_film.append(skin)
			_wings.append([f.add(_wing_mesh(q[0], q[1]), skin, Transform3D.IDENTITY, _body, false), q[1], q[0]])
			_part(["moth ribs", q[0], q[1]], _build_ribs.bind(q[0], q[1]), _wings[-1][0])
		_dust = _swarm(f.prism(PackedVector2Array([Vector2(0, -1.7), Vector2(1.1, 0), Vector2(0, 1.7), Vector2(-1.1, 0)]), -0.15, 0.15, 0.05, true), 420, f.paint(DUST, {"tone": tone}), [Color.WHITE], [])
		_dust.custom_aabb = EVERYWHERE
		for i in 3: _gust.append(f.add(f.ring(20, 0.9), f.ray_paint(tone.lerp(Color.WHITE, 0.4)), Transform3D.IDENTITY, null, false))
		_ash = cubes(RISE, 130, shades(tone), {"shape": Vector3(24, 34, 90), "on": 0.0}, _end + Vector3(0, 4, 0) * S)


	func take(art: Texture2D, roll: float) -> void:
		var flat := PlaneMesh.new()
		flat.size = Vector2(50, 72) * S
		_husk = f.add(flat, f.paint(Base.DECAY, {"art": art, "tone": tone}), Transform3D(Basis(Vector3.UP, -roll), Forge.place(_ground.x, _ground.y, 1.0)), null, false)


	## Ala hacia s*X. Rejilla entre el borde de delante y el de atras; COLOR.r, distancia al borde.
	const EDGES := [[[Vector2(0, 0), Vector2(16, 34), Vector2(58, 60), Vector2(94, 52)], [Vector2(0, -10), Vector2(28, -6), Vector2(66, -4), Vector2(94, 52)]],
		[[Vector2(0, 4), Vector2(30, 14), Vector2(58, 4), Vector2(66, -14)], [Vector2(0, -10), Vector2(6, -40), Vector2(36, -72), Vector2(66, -14)]]]


	## Nervios del ala, en relieve: el de delante, el mas grueso.
	func _build_ribs(n: Node3D, upper: bool, s: float) -> void:
		var steel_ := f.metal(Color(0.86, 0.52, 0.18), 0.24, 0.3, 0.92)
		var pair: Array = EDGES[0 if upper else 1]
		for k in 6:
			var v := k / 5.0
			var line := []
			for i in 25:
				var u := i / 24.0 * (1.0 if k == 0 else 0.97)
				var top: Vector2 = (pair[0][0] as Vector2).bezier_interpolate(pair[0][1], pair[0][2], pair[0][3], u)
				var low: Vector2 = (pair[1][0] as Vector2).bezier_interpolate(pair[1][1], pair[1][2], pair[1][3], u)
				var p := top.lerp(low, v)
				line.append(Vector3(p.x * s, p.y, 5.0 * sin(u * PI * 0.8) * sin(v * PI) + 0.3))
			_wire(n, line, 1.7 if k == 0 else 0.55, steel_)
			if k in [1, 2, 3, 4]:
				for i in range(6, 22, 4): _blob(n, line[i], Vector3(0.95, 0.95, 0.7), steel_)


	func _wing_mesh(upper: bool, s: float) -> Mesh:
		var a: Array = EDGES[0 if upper else 1][0]
		var b: Array = EDGES[0 if upper else 1][1]
		var tool := Forge._start()
		var many := 30
		var box_ := Rect2(0, -10, 96, 66) if upper else Rect2(0, -56, 68, 66)
		for i in many + 1:
			var u := i / float(many)
			var top: Vector2 = (a[0] as Vector2).bezier_interpolate(a[1], a[2], a[3], u)
			var low: Vector2 = (b[0] as Vector2).bezier_interpolate(b[1], b[2], b[3], u)
			low += (top - low).normalized() * (1.6 * absf(sin(u * 15.0))) * sin(u * PI)
			for k in 13:
				var v := k / 12.0
				var p := top.lerp(low, v)
				var side := minf(minf(v, 1.0 - v) * top.distance_to(low), (1.0 - u) * 60.0) / 40.0
				tool.set_uv((p - box_.position) / box_.size)
				tool.set_color(Color(clampf(side, 0.0, 1.0), 0, 0))
				tool.set_normal(Vector3(0, 0, 1))
				tool.add_vertex(Vector3(p.x * s, p.y, 5.0 * sin(u * PI * 0.8) * sin(v * PI)) * S)
		for i in many:
			for k in 12:
				var q := i * 13 + k
				for j: int in [q, q + 13, q + 14, q, q + 14, q + 1]: tool.add_index(j)
		return tool.commit()


	## Vista por el lomo: Y hacia la cabeza, +Z el dorso.
	func _build_body(n: Node3D) -> void:
		var fur := f.metal(Color(0.62, 0.38, 0.14), 0.62, 0.05, 0.20)
		var shell := f.metal(Color(0.10, 0.07, 0.06), 0.24, 0.4, 0.85)
		var gold := f.metal(Color(0.95, 0.62, 0.20), 0.26, 0.3, 0.9)
		_turn(n, [[-12, 6, 5, 6], [-4, 9, 6, 8], [4, 10.6, 7, 9], [12, 9.6, 6, 8], [18, 6.4, 5, 6], [21, 4, 4, 4]], shell)
		for k in 4: _trimmed(n, [[-8.6 + absf(k - 1.4), 3.4], [0, 6.2], [8.6 - absf(k - 1.4), 3.4], [6.6, -2.4], [0, -5.0], [-6.6, -2.4]], 1.5, shell, gold, Vector3(0, 14.5 - k * 6.6, [6.6, 8.6, 8.6, 6.8][k]), Basis(Vector3.RIGHT, [-0.35, -0.1, 0.1, 0.3][k]), 0.6)
		_plate(n, [[0, 4.6], [2.2, 0], [0, -5.6], [-2.2, 0]], 1.4, f.slot(1), Vector3(0, 6.6, 10.6), Basis.IDENTITY, 0.4, false)
		for s: float in [-1.0, 1.0]:
			for k in 7: _taper(n, [Vector3(s * (2 + k * 0.9), 19.6 - k * 1.2, 2), Vector3(s * (5 + k * 1.3), 21 - k * 2, 5), Vector3(s * (8 + k * 1.1), 18 - k * 3, 7), Vector3(s * (10.6 + k * 0.5), 14 - k * 3.4, 6)], 1.3, 0.12, fur, 10)
		for k in 8:   # abdomen
			var r := 7.8 - k * 0.72
			_blob(n, Vector3(0, -15 - k * 5.4, 0.6 - k * 0.3), Vector3(r, 4.2, r * 0.9), shell if k % 2 == 0 else gold)
			_hoop(n, Vector3(0, -17.7 - k * 5.4, 0.4 - k * 0.3), r * 0.86, 0.5, f.slot(1), Basis.IDENTITY, false)
		_taper(n, [Vector3(0, -54, -1.6), Vector3(0, -59, -1.6), Vector3(0, -63, -1), Vector3(0, -68, 1)], 1.9, 0.1, shell, 8)
		_blob(n, Vector3(0, 25, 1.6), Vector3(6.2, 5.2, 5.2), shell)
		_plate(n, [[-3, -4], [3, -4], [2, 3], [0, 5], [-2, 3]], 1.2, gold, Vector3(0, 25, 6.0), Basis.IDENTITY, 0.5)
		for s: float in [-1.0, 1.0]:
			_blob(n, Vector3(s * 5.0, 27, 2.8), Vector3(3.0, 3.8, 3.0), f.metal(Color(0.02, 0.16, 0.18), 0.08, 0.0, 0.95), Basis(Vector3.BACK, s * 0.3))
			_plate(n, _both([[0, 2.6], [1.2, 0], [0, -2.6], [-0.5, 0]], s), 0.8, f.slot(0), Vector3(s * 5.6, 27.4, 5.2), Basis(Vector3.UP, s * 0.5), 0.2, false)
			var horn := [Vector3(s * 2, 29.6, 2.4), Vector3(s * 4, 40, 4), Vector3(s * 14, 48, 4), Vector3(s * 25, 47, 2)]
			_taper(n, horn, 1.0, 0.25, gold, 20)
			for k in 11:   # antenas de pluma
				var c := curve(horn[0], horn[1], horn[2], horn[3], 0.22 + k * 0.07)
				var l := 8.4 * sin((k + 2.0) / 13.0 * PI) + 1.0
				for j: float in [-1.0, 1.0]: _taper(n, [c, c + Vector3(s * 1.2 * j, j * l * 0.4, 0), c + Vector3(s * 1.8, j * l * 0.8, 0), c + Vector3(s * 3.2, j * l, -0.4)], 0.42, 0.08, gold, 6)
			for k in 3:   # patas
				var root := Vector3(s * 7, 12 - k * 9, 0)
				var knee := root + Vector3(s * (15 + k * 1.5), 7 - k * 8, 3)
				_taper(n, [root, root.lerp(knee, 0.4), root.lerp(knee, 0.8), knee], 1.7, 1.1, shell, 8)
				_taper(n, [knee, knee + Vector3(s * 3, 2 - k * 4, -4), knee + Vector3(s * 5, 4 - k * 7, -9), knee + Vector3(s * 5, 7 - k * 10, -15)], 1.2, 0.12, shell, 10)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.72)
		var open := land(t, 0.16, 0.44, 0.5) * (1.0 - smoothstep(1.36, 1.62, t))
		var charge := smoothstep(0.42, 0.64, t)
		var beat := sin(maxf(t - 0.60, 0.0) * 34.0) * smoothstep(0.60, 0.66, t) * (1.0 - smoothstep(1.10, 1.22, t))
		var tilt_ := Basis(Vector3.BACK, -_m * 0.16 * charge) * Basis(Vector3.RIGHT, 0.10 * beat)
		_stand(t, Vector3(0, 4, 30), 60.0, tilt_, 0.30, 1.70)
		_body.transform = _body.transform.scaled_local(Vector3.ONE * lerpf(0.35, 1.0, clampf(open, 0.0, 1.0)))
		for i in _wings.size():
			var q: Array = _wings[i]
			var s: float = q[1]
			var flap := lerpf(1.35, 0.10 + 0.08 * sin(now * 4.0), open) + 0.55 * beat * (1.0 if q[2] else 0.75)
			(q[0] as Node3D).transform = Transform3D(Basis(Vector3.UP, -s * flap) * Basis(Vector3.BACK, -s * lerpf(0.5, 0.0, open)), Vector3(s * 6.5, 9 if q[2] else -4, 1.5 if q[2] else 0.0) * S)
			(_film[i] as ShaderMaterial).set_shader_parameter("heat", 0.75 * charge * (1.0 - smoothstep(1.1, 1.4, t)))
		_core.set_shader_parameter("power", 0.6 + 1.6 * charge)
		var side := _body.transform.basis.x.normalized()
		tune(_dust, {"t": t, "on": 0.62, "off": 1.10, "from": spot(0, -6, 34), "to": _end, "side": side})
		_dust.visible = t > 0.62 and t < 1.6 and _alive() > 0.02
		for i in 3:
			var u := clampf((t - 0.66 - 0.10 * i) / 0.20, 0.0, 1.0)
			var way := (_end + Vector3(0, 10, 0) * S - spot(0, -6, 34)).normalized()
			_gust[i].transform = Transform3D(Basis(side, way, side.cross(way)).orthonormalized().scaled_local(Vector3(0.7 + 1.0 * u, 1, 0.7 + 1.0 * u)), spot(0, -6, 34).lerp(_end + Vector3(0, 8, 0) * S, u))
			Forge.dial(_gust[i], 1.1 * sin(u * PI) * left)
		var b := t - HIT
		if _husk != null:
			_husk.visible = struck and b < 0.42 and not held
			tune(_husk, {"gone": smoothstep(0.0, 0.40, b), "t": now})
		tune(_ash, {"t": now, "on": 1.5 * swell(b, 0.0, 0.06, 0.34, 0.60) * _alive()})
		_boom(b - 0.10, 0.14)


## El tirano: sale entero, ruge a la cara, salta sobre la carta, la caza de un mordisco y la parte.
class Rex extends Body.Champion:
	const HIT := 0.82
	const ENDS := 2.1
	const BREAKS := 0.0
	const CRUSH := 0.30
	const RINGS := 6
	const BIG := 1.16                   # cabeza
	var _links := []
	var _skull: Node3D
	var _jaw: Node3D
	var _prey: MeshInstance3D
	var _roll := 0.0
	var _roar := []
	var _teeth: MultiMeshInstance3D
	var _crack: MeshInstance3D
	var _exit: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.40, 0.06)))
		_summon(dress, 0.86, Color(1.0, 0.72, 0.16), {"reach": 120.0}, Color(0.34, 0.24, 0.16))
		_lit = 1.2
		_body = _part(["rex", _m], _build_body)
		for i in RINGS: _links.append(_part(["rex link"], _build_link))
		_skull = _part(["rex skull"], _build_skull)
		_jaw = _part(["rex jaw"], _build_jaw)
		for i in 3: _roar.append(f.add(f.ring(16, 0.8), f.ray_paint(tone.lerp(Color.WHITE, 0.4)), Transform3D.IDENTITY, null, false))
		_teeth = _chunks(f.box(4.0, 5.0, 4.0, 1.0), 70, {"size": 0.95, "spin": 9.0, "deep": Color(0.10, 0.10, 0.13), "bright": Color(0.55, 0.52, 0.48)})
		_crack = _floor(Vector2(210, 210), Base.CRACKS, {"tone": tone})
		_exit = _floor(Vector2(120, 120), SWIRL, {"tone": tone, "hole": 0.34}, 2.4)


	func take(art: Texture2D, roll: float) -> void:
		_prey = f.card(art)
		_roll = roll
		tune(_prey, {"still": 1.0, "edge": tone})
		_slice(art, roll, [[0.1, 0.0], [1.4, 4.0], [1.9, -8.0], [2.8, 12.0]])


	func _hide_() -> ShaderMaterial: return f.metal(Color(0.34, 0.36, 0.38), 0.34, 0.7, 0.80)
	func _dark_() -> ShaderMaterial: return f.metal(Color(0.09, 0.10, 0.12), 0.34, 0.5, 0.85)
	func _rust() -> ShaderMaterial: return f.metal(Color(0.46, 0.13, 0.05), 0.34, 0.5, 0.80)
	func _ivory() -> ShaderMaterial: return f.metal(Color(0.82, 0.78, 0.68), 0.22, 0.1, 0.5)


	## Anillo del cuello a lo largo de +Z, de radio 10; +Y, el lomo.
	func _build_link(n: Node3D) -> void:
		f.add(loft([[-6, 8.8, 8.4, 8.0], [-3, 10, 9.6, 9.0], [3, 10, 9.6, 9.0], [6, 8.8, 8.4, 8.2]], 26, 0.86), _hide_(), Transform3D.IDENTITY, n)
		f.add(loft([[-8, 8.0, 7.6, 7.6], [8, 8.0, 7.6, 7.6]], 22), _dark_(), Transform3D.IDENTITY, n)
		f.add(f.prism(PackedVector2Array([Vector2(-6, -3.4), Vector2(6, -3.4), Vector2(4.6, 4.2), Vector2(-4.6, 4.2)]), 7.6, 9.8, 1.0, true), _rust(), Transform3D(Basis(Vector3.BACK, PI), Vector3.ZERO), n)
		for s: float in [-1.0, 1.0]: _taper(n, [Vector3(s * 4, 8, 1), Vector3(s * 5.4, 12, 0.6), Vector3(s * 6.4, 15, -1), Vector3(s * 7.6, 18, -5)], 2.0, 0.1, _rust(), 10, 0.9, 1.5, Vector3(1, 0, 0))


	## De pie, los pies en el origen, +Z el vientre.
	func _build_body(n: Node3D) -> void:
		_turn(n, [[22, 10, 10, 8], [30, 16.6, 14, 12.6], [40, 19, 14, 15], [52, 18.4, 13, 15.4], [63, 18, 12, 13.6], [72, 15, 10.6, 11], [80, 11, 9.4, 9.4], [86, 9, 8.6, 8.6]], _hide_())
		for k in 8:   # laminas del vientre
			var w := 11.4 - absf(k - 3.4) * 1.0
			_plate(n, [[-w, 3.4], [w, 3.4], [w * 0.86, -2.6], [0, -4.4], [-w * 0.86, -2.6]], 1.6, _rust() if k % 2 == 0 else _dark_(), Vector3(0, 77 - k * 6.6, [9.6, 11.4, 13.0, 14.2, 14.8, 14.6, 13.6, 11.6][k]), Basis(Vector3.RIGHT, [-0.30, -0.22, -0.14, -0.06, 0.0, 0.08, 0.18, 0.30][k]), 0.8)
		for s: float in [-1.0, 1.0]:
			# Muslo, espinilla y garra de tres dedos.
			_blob(n, Vector3(s * 18, 32, 3), Vector3(10.4, 16, 13), _hide_(), Basis(Vector3.BACK, s * 0.24) * Basis(Vector3.RIGHT, -0.2))
			_plate(n, _both([[-3, 10], [6, 8], [7.4, -4], [2, -11], [-4, -5]], s), 2.0, _dark_(), Vector3(s * 19, 33, 13.6), Basis(Vector3.UP, s * 0.36), 1.0)
			_taper(n, [Vector3(s * 22, 24, 8), Vector3(s * 25, 16, 10), Vector3(s * 25, 9, 4), Vector3(s * 24, 3, 2)], 7.4, 4.2, _hide_(), 16)
			for k in 3:
				var root := Vector3(s * 24, 3.6, 4)
				var out := (k - 1) * 0.52 + s * 0.10
				_taper(n, [root, root + Vector3(sin(out) * 7, 2.4, cos(out) * 7), root + Vector3(sin(out) * 12, 1.4, cos(out) * 12), root + Vector3(sin(out) * 17, -1.6, cos(out) * 17)], 3.8, 2.0, _hide_(), 12)
				_taper(n, [root + Vector3(sin(out) * 15, 0.4, cos(out) * 15), root + Vector3(sin(out) * 20, 1.6, cos(out) * 20), root + Vector3(sin(out) * 24, -0.4, cos(out) * 24), root + Vector3(sin(out) * 27, -4, cos(out) * 27)], 2.0, 0.08, _ivory(), 10)
			# Hombro, brazo corto y dos garras.
			_blob(n, Vector3(s * 14.6, 68, 5), Vector3(6.4, 7.6, 7.0), _hide_())
			_taper(n, [Vector3(s * 16, 66, 8), Vector3(s * 22, 61, 14), Vector3(s * 21, 55, 20), Vector3(s * 15, 56, 25)], 3.9, 1.9, _hide_(), 16)
			for k in 2: _taper(n, [Vector3(s * 15, 56, 24), Vector3(s * (13 + k * 4), 57 - k * 3, 28), Vector3(s * (11 + k * 5), 55 - k * 4, 31), Vector3(s * (9 + k * 6), 50 - k * 4, 32)], 1.5, 0.08, _ivory(), 10)
			# Placas del lomo: asoman a los dos lados del cuello, con el canto encendido.
			for k in 5:
				var h := [13.0, 17.0, 20.0, 17.0, 12.0][k] as float
				var place := Vector3(s * (9.0 + [1.0, 5.0, 7.6, 8.4, 8.0][k]), 88 - k * 11.0, -8.0)
				var leaf := [[-4.6, -4], [4.6, -4], [6.0, h * 0.4], [3.4, h * 0.55], [3.6, h * 0.8], [0, h], [-3.4, h * 0.8], [-3.0, h * 0.55], [-6.0, h * 0.4]]
				var tilt := Basis(Vector3.BACK, -s * (0.50 + 0.17 * k))
				_plate(n, leaf, 1.6, _dark_(), place, tilt, 0.6)
				_wire(n, leaf.slice(2, 9).map(func(p: Array) -> Vector3: return place + tilt * Vector3(p[0], p[1], 1.0)), 0.55, f.slot(1))
		# Cola: sale por un lado.
		var tail := [Vector3(-_m * 6, 30, -8), Vector3(-_m * 40, 22, -8), Vector3(-_m * 66, 6, 2), Vector3(-_m * 84, 24, 10)]
		_taper(n, tail, 12.0, 0.8, _hide_(), 34, 0.75)
		for k in 9:
			var c := curve(tail[0], tail[1], tail[2], tail[3], 0.22 + k * 0.085)
			var fat := lerpf(12.0, 0.8, pow(0.22 + k * 0.085, 0.75))
			_taper(n, [c + Vector3(0, fat * 0.7, 0), c + Vector3(-_m * 1, fat * 1.4, 0), c + Vector3(-_m * 3, fat * 2.0, 0), c + Vector3(-_m * 7, fat * 2.4, 0)], fat * 0.4, 0.08, _rust(), 8)


	## Craneo hacia +Z, con la bisagra en el origen.
	func _build_skull(n: Node3D) -> void:
		f.add(loft([[-9, 7.0, 7.0, 4, 3], [-3, 10.6, 9.6, 4, 3], [6, 11.6, 10.4, 3.6, 3], [15, 10.8, 9.6, 3.2, 3], [21, 8.4, 7.2, 3.0, 2.8], [32, 7.2, 6.4, 2.8, 2.6], [41, 6.2, 5.0, 2.6, 2.4], [46, 3.6, 3.0, 2.2, 2.2]], 28, 0.80), _hide_(), Transform3D.IDENTITY, n)
		for s: float in [-1.0, 1.0]:
			f.add(f.prism(PackedVector2Array([Vector2(s * 2.4, -2), Vector2(s * 9.8, 2), Vector2(s * 9.2, 17), Vector2(s * 5.4, 23), Vector2(s * 2.0, 12)]), 11.0, 13.6, 1.0, true), _rust(), Transform3D(Basis(Vector3.BACK, -s * 0.18), Vector3(0, 0.6, 0) * S), n)
			_blob(n, Vector3(s * 9.6, 9.0, 14), Vector3(1.6, 1.7, 2.8), f.slot(0), Basis(Vector3.UP, -s * 0.2), false)
			for k in 3: _taper(n, [Vector3(s * (5 + k * 2), 11.6 - k * 1.4, -4), Vector3(s * (6.4 + k * 3), 14 - k * 2, -9), Vector3(s * (8 + k * 3.6), 15 - k * 2.6, -14), Vector3(s * (10 + k * 4.4), 14 - k * 3, -21 + k)], 2.1, 0.1, _rust(), 10)
			_blob(n, Vector3(s * 2.8, 6.8, 42.6), Vector3(1.0, 0.9, 1.5), _dark_())
			for k in 8:
				var u := k / 7.0
				var long := [6.0, 8.6, 6.4, 9.4, 7.0, 8.8, 6.0, 5.0][k] as float
				var root := Vector3(s * lerpf(9.4, 3.8, pow(u, 1.2)), 0.8, lerpf(9, 45, u))
				_taper(n, [root, root + Vector3(0, -long * 0.4, 0.6), root + Vector3(0, -long * 0.75, 0.4), root + Vector3(-s * 0.6, -long, -0.8)], 1.55, 0.06, _ivory(), 8)
		f.add(f.prism(PackedVector2Array([Vector2(-2.6, 20), Vector2(2.6, 20), Vector2(1.6, 40), Vector2(-1.6, 40)]), 8.6, 10.2, 0.6, true), _dark_(), Transform3D(Basis(Vector3.RIGHT, 0.10), Vector3(0, 2.2, 0) * S), n)


	func _build_jaw(n: Node3D) -> void:
		f.add(loft([[-7, 6, 2, 4, 0], [0, 9.6, 1.6, 5, 0], [12, 9.0, 1.4, 4.6, 0], [28, 6.6, 1.4, 3.6, 0], [39, 5.2, 1.4, 3.4, 0], [43, 2.8, 1.2, 2, 0]], 24, 0.85), _hide_(), Transform3D.IDENTITY, n)
		f.add(f.prism(PackedVector2Array([Vector2(-4.4, 2), Vector2(4.4, 2), Vector2(3.4, 26), Vector2(0, 33), Vector2(-3.4, 26)]), 1.2, 2.6, 0.6, true), f.slot(1), Transform3D.IDENTITY, n, false)
		for s: float in [-1.0, 1.0]:
			for k in 7:
				var u := k / 6.0
				var long := [5.0, 6.6, 5.2, 7.4, 5.6, 7.0, 4.6][k] as float
				var root := Vector3(s * lerpf(8.0, 3.0, pow(u, 1.2)), 0.6, lerpf(8, 41, u))
				_taper(n, [root, root + Vector3(0, long * 0.4, 0.4), root + Vector3(0, long * 0.75, 0.2), root + Vector3(-s * 0.4, long, -0.8)], 1.35, 0.06, _ivory(), 8)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.40)
		var b := t - HIT
		var roar := swell(t, 0.30, 0.38, 0.50, 0.60)
		var crouch := swell(t, 0.52, 0.62, 0.64, 0.70) + 0.8 * swell(b, -0.02, 0.02, 0.05, 0.16)
		var leap := clampf((t - 0.65) / (HIT - 0.65), 0.0, 1.0)
		var again := swell(t, 1.24, 1.30, 1.42, 1.52)                              # ruge otra vez al acabar
		var shake := sin(b * 44.0) * swell(b, 0.10, 0.13, CRUSH - 0.06, CRUSH)
		# Salta desde su circulo hasta la carta del rival, siempre de cara.
		var hop := smoothstep(0.0, 1.0, leap)
		var gap := _ground - at
		var foot := Vector3(0, 40, 4).lerp(Vector3(gap.x, gap.y + 26, 3 + _end.y / S), hop)
		foot.z += 96.0 * sin(leap * PI) - 7.0 * crouch
		var out := _stand(t, foot, 118.0, Basis(Vector3.RIGHT, 0.16 * crouch + 0.10 * roar * -1.0) * Basis(Vector3.BACK, _m * 0.16 * sin(leap * PI) + 0.07 * shake), 0.66, 1.86)
		# Cuello y cabeza: ruge a quien mira y luego muerde hacia la mesa.
		var base := _world(Vector3(0, 80, 1))
		var hunt := smoothstep(0.62, 0.78, t) * (1.0 - smoothstep(HIT + CRUSH + 0.02, HIT + CRUSH + 0.18, t))
		var snap := smoothstep(0.02, 0.09, b) * (1.0 - smoothstep(0.12, 0.24, b))
		var face := Vector3(_m * 0.34, 0.46, 0.82).lerp(Vector3(_m * 0.12, -0.20, 0.96), hunt).lerp(Vector3(0, -0.62, 0.78), snap).normalized()
		face = (face + Vector3(1, 0.2, 0) * 0.5 * shake).normalized()
		var perch := base + (Vector3(0, 33, 4) + Vector3(_m * 6, 9, -4) * roar + Vector3(0, -10, 10) * hunt + Vector3(0, -12, 12) * snap) * _size * S
		for i in RINGS:
			var u := (i + 0.3) / RINGS
			var p1 := base + _body.transform.basis.y.normalized() * 15 * S
			var p2 := perch - face * 15 * S
			var p := base.bezier_interpolate(p1, p2, perch - face * 4 * S, u)
			var q := base.bezier_interpolate(p1, p2, perch - face * 4 * S, u + 0.05)
			_links[i].transform = Transform3D(look(q - p, Vector3(0, 0.4, -1)).scaled_local(Vector3.ONE * lerpf(1.02, 0.86, u)), p)
			_links[i].visible = out > 0.35
		var frame := look(face, Vector3(0, 1, -0.2))
		var gape := 0.10 + 0.80 * maxf(roar, 0.8 * again) + 0.80 * swell(t, 0.66, 0.78, HIT + 0.05, HIT + 0.09)
		if b > 0.09 and b < CRUSH: gape = 0.20
		_skull.transform = Transform3D((frame * Basis(Vector3.RIGHT, -0.30 * gape)).scaled_local(Vector3.ONE * BIG), perch)
		_jaw.transform = Transform3D((frame * Basis(Vector3.RIGHT, 0.70 * gape)).scaled_local(Vector3.ONE * BIG), perch - frame.y * 1.6 * S)
		for n: Node3D in [_skull, _jaw]: n.visible = out > 0.35
		_core.set_shader_parameter("power", 0.6 + 1.5 * maxf(roar, maxf(hunt, again)))
		_eyes.set_shader_parameter("power", 1.6 + roar)
		for i in 3:
			var u := clampf((t - 0.34 - 0.06 * i) / 0.22, 0.0, 1.0)
			_roar[i].transform = Transform3D((frame * Basis(Vector3.RIGHT, PI / 2)).scaled_local(Vector3(0.6 + 2.4 * u, 1, 0.6 + 2.4 * u)), perch + face * (44 + 40 * u) * S)
			Forge.dial(_roar[i], 0.8 * sin(u * PI) * left)
		# El pisoton hace saltar la carta; la caza al vuelo.
		if _prey != null:
			var fly := smoothstep(0.0, 0.07, b)
			var caught := smoothstep(0.06, 0.09, b)
			_prey.visible = struck and b < CRUSH and not held
			var free := Transform3D(Basis(Vector3.RIGHT, 0.5 * fly) * Basis(Vector3.UP, -_roll), Forge.place(_ground.x, _ground.y, 3 + 26 * fly))
			var bitten := Transform3D(frame * Basis(Vector3.RIGHT, 0.05) * Basis(Vector3.UP, 1.35 - _roll), perch + frame * Vector3(0, -3.6, 42) * S)
			_prey.transform = free.interpolate_with(bitten, caught)
			tune(_prey, {"dim": 0.95})
		tune(_crack, {"age": maxf(b, 0.0), "open": clampf(b / 0.08, 0.0, 1.0) * (1.0 - smoothstep(0.45, 0.85, b)) * _alive() if _end.y <= 0.0 else 0.0})
		tune(_exit, {"t": now, "power": 0.8 * swell(t, 1.40, 1.52, 1.76, 1.92) * _alive() if _end.y <= 0.0 else 0.0})
		tune(_teeth, {"t": b})
		_boom(b, 0.16, 99.0)
		tune(_spark, {"t": b - CRUSH})
		if not _parts.is_empty():
			_scatter(b - CRUSH if struck else -1.0, 60.0, 20.0)
			for part: Array in _parts: (part[0] as Node3D).position.y += 34 * S * (1.0 - smoothstep(CRUSH, CRUSH + 0.55, b))
