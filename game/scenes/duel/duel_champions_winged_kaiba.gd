extends RefCounted
## Great Moth y Harpie Lady Sisters en persona (Pen de Kaiba, K37): atacan ellos mismos, potenciados o no.

const Self := preload("res://scenes/duel/duel_champions_own_kaiba.gd")
const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Great Moth: vuela hasta la carta del rival, la levanta con sus seis patas y la parte en el aire.
class Wing extends Self.Own:
	const HIT := 0.76
	const ENDS := 2.2
	const BREAKS := 0.0
	const RIP := 1.08
	const WING := "shader_type spatial;\nrender_mode cull_disabled, specular_schlick_ggx;" + Forge.NOISE + """
uniform vec4 eyes[2];
uniform vec2 root = vec2(0.0);
varying vec2 at;
void vertex() { at = UV * 100.0; }
void fragment() {
	float far = length(at - root);
	float ang = atan(at.y - root.y, at.x - root.x);
	float n = noise(at * 0.25) * 0.6 + noise(at * 0.8) * 0.4;
	vec3 c = mix(vec3(0.02, 0.22, 0.05), vec3(0.16, 0.60, 0.10), smoothstep(6.0, 58.0, far) * 0.7 + 0.45 * n);
	float vein = smoothstep(0.10, 0.02, abs(fract(ang * 3.4 + 0.5) - 0.5) * far * 0.10);
	c = mix(c, vec3(0.01, 0.07, 0.02), vein * 0.8);
	vec3 lit = vec3(0.0);
	for (int i = 0; i < 2; i++) {
		if (eyes[i].z < 0.5) continue;
		float r = length((at - eyes[i].xy) * vec2(1.0, eyes[i].w)) / eyes[i].z;
		c = mix(c, vec3(0.02, 0.02, 0.0), smoothstep(1.14, 1.08, r));
		c = mix(c, vec3(0.80, 0.08, 0.02), smoothstep(1.0, 0.95, r));
		c = mix(c, vec3(1.0, 0.72, 0.05), smoothstep(0.76, 0.70, r));
		c = mix(c, vec3(0.05, 0.42, 0.10), smoothstep(0.52, 0.46, r));
		c = mix(c, vec3(0.0), smoothstep(0.28, 0.22, r));
		lit += vec3(0.9, 0.45, 0.05) * smoothstep(1.0, 0.7, r) * smoothstep(0.30, 0.5, r) * 0.30;
	}
	ALBEDO = c;
	ROUGHNESS = 0.42;
	METALLIC = 0.25;
	EMISSION = lit + c * 0.16;
}
"""
	var _wings := []
	var _legs := []
	var _drip: MultiMeshInstance3D
	var _powder: MultiMeshInstance3D
	var _tear: MeshInstance3D
	var _gusts := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.62, 1.0, 0.12)))
		_summon(dress, 0.90, Color(1.0, 0.30, 0.10), {"reach": 130.0}, Color(0.20, 0.32, 0.10))
		aim *= 0.05                                    # casi de frente: la carta se ve entre las patas
		_body = _part(["great moth"], _build_body)
		for k in 4: _wings.append(_part(["great moth wing", k], _build_wing.bind(k < 2, 1.0 if k % 2 == 0 else -1.0), _body))
		for k in 6: _legs.append(_part(["great moth leg", k], _build_leg.bind(k / 2, 1.0 if k % 2 == 0 else -1.0), _body))
		_powder = cubes(RISE, 90, shades(tone), {"shape": Vector3(70, 40, 60), "on": 0.0}, spot(0, 0, 40))
		_drip = sparks(160, _end, {"until": 0.16, "life": 0.7, "reach": 90.0, "spread": 1.4, "tone": tone, "power": 1.4})
		_tear = laser(2.2, tone.lerp(Color.WHITE, 0.6))
		for k in 3: _gusts.append(f.add(f.ring(30, 1.4), f.ray_paint(tone.lerp(Color.WHITE, 0.35)), Transform3D.IDENTITY, null, false))


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.12, 0.0]])


	func _shell_() -> ShaderMaterial: return f.metal(Color(0.34, 0.46, 0.06), 0.34, 0.25, 0.45)
	func _pale() -> ShaderMaterial: return f.metal(Color(0.80, 0.72, 0.20), 0.40, 0.2, 0.35)
	func _horn() -> ShaderMaterial: return f.metal(Color(1.0, 0.38, 0.04), 0.26, 0.2, 0.55)
	func _limb_() -> ShaderMaterial: return f.metal(Color(0.12, 0.26, 0.05), 0.30, 0.3, 0.55)


	func _build_body(n: Node3D) -> void:
		# Abdomen de anillos, torax velludo y cabeza.
		for k in 8:
			var y := 50.0 - k * 6.2
			var w := lerpf(12.0, 3.0, pow(k / 7.0, 1.4))
			_turn(n, [[y - 5.4, w * 0.80, w * 0.8, w * 0.8, -k * 0.9], [y - 2.6, w * 1.06, w, w * 1.06, -k * 0.8], [y + 1.6, w * 0.96, w * 0.9, w * 0.96, -k * 0.6], [y + 3.6, w * 0.7, w * 0.7, w * 0.7, -k * 0.5]], _pale() if k % 2 == 1 else _shell_())
		_taper(n, [Vector3(0, 2, -7), Vector3(0, -3, -7), Vector3(0, -8, -4), Vector3(0, -13, 3)], 2.6, 0.1, _horn(), 14)
		_turn(n, [[48, 9, 9, 9], [55, 14, 12, 12], [64, 16.4, 13.4, 13.4], [73, 14.4, 12, 11.4], [80, 8, 8, 7]], _shell_())
		for k in 16:
			var g := k * TAU / 16
			_taper(n, [Vector3(sin(g) * 8, 79, cos(g) * 7), Vector3(sin(g) * 14, 79, cos(g) * 12), Vector3(sin(g) * 16, 75, cos(g) * 14), Vector3(sin(g) * 17, 69, cos(g) * 15)], 3.2, 0.2, _pale(), 10)
		_turn(n, [[78, 6, 6, 6.6], [84, 9.6, 8.6, 10], [91, 10, 9, 9.4], [97, 7.4, 7, 6.4], [101, 2, 2, 2]], _shell_())
		for s: float in [-1.0, 1.0]:
			_blob(n, Vector3(s * 7.4, 89.6, 6.0), Vector3(4.2, 5.2, 4.2), f.slot(0), Basis(Vector3.BACK, s * -0.3), false)
			_hoop(n, Vector3(s * 7.2, 89.6, 5.4), 4.9, 0.9, _limb_(), Basis(Vector3.UP, s * 0.75) * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3(0.9, 1, 1.12)))
			_taper(n, [Vector3(s * 4.0, 97, 3), Vector3(s * 11, 108, 7), Vector3(s * 24, 117, 12), Vector3(s * 19, 134, 15)], 4.4, 0.1, _horn(), 28)
			for q in 4: _hoop(n, curve(Vector3(s * 4.0, 97, 3), Vector3(s * 11, 108, 7), Vector3(s * 24, 117, 12), Vector3(s * 19, 134, 15), 0.12 + 0.13 * q), 4.3 - q * 0.55, 0.6, _pale(), Basis(Vector3.BACK, s * (-0.6 - 0.12 * q)))
			_taper(n, [Vector3(s * 3.6, 82, 8), Vector3(s * 7.4, 79, 12), Vector3(s * 5.4, 75, 15), Vector3(s * 0.8, 74, 16)], 1.9, 0.1, _horn(), 14)


	## Ala en el plano XY con la raiz en el origen; las de arriba llevan dos ojos.
	func _build_wing(n: Node3D, upper: bool, s: float) -> void:
		var edge: Array = [[0, -5], [16, -10], [44, -8], [66, 6], [80, 30], [78, 48], [60, 50], [34, 36], [12, 14], [0, 5]] if upper else [[0, 5], [18, 6], [42, 0], [56, -16], [54, -38], [40, -56], [28, -48], [20, -32], [8, -14], [0, -5]]
		var eyes := [Vector4(54 * s, 24, 14.5, 1.0), Vector4(28 * s, 8, 7.0, 1.0)] if upper else [Vector4(38 * s, -22, 12.5, 1.0), Vector4(0, 0, 0, 1)]
		var skin := f.paint(WING, {"eyes": eyes})
		_sheet(n, smooth_(edge.map(func(p: Array) -> Array: return [p[0] * s, p[1]])), skin, Vector3.ZERO, Basis.IDENTITY, 2.0)
		var rim: Array = Array(smooth_(edge.map(func(p: Array) -> Array: return [p[0] * s, p[1]]))).map(func(p: Vector2) -> Vector3: return Vector3(p.x, p.y, 2.0 * sin(p.x * 0.09)))
		rim.append(rim[0])
		_wire(n, rim, 1.0, _limb_())
		for q: Array in ([[74, 36], [62, 42], [50, 0]] if upper else [[50, -30], [36, -46], [46, -6]]): _wire(n, range(12).map(func(i: int) -> Vector3:
			var u := i / 11.0
			return Vector3(q[0] * s * u, q[1] * u + 4.0 * sin(u * PI), 2.0 * sin(q[0] * s * u * 0.09) + 0.3)), 0.7, _limb_())


	func _build_leg(n: Node3D, row: int, s: float) -> void:
		var y: float = [70.0, 62.0, 53.0][row]
		var to := Vector3(s * [30.5, 32, 30.5][row], [76, 54, 30][row], 25)
		var knee := Vector3(s * [36, 42, 38][row], [84, 62, 42][row], 11)
		var hip := Vector3(s * 11, y, 7)
		_taper(n, [hip, hip.lerp(knee, 0.4) + Vector3(0, 3, 2), hip.lerp(knee, 0.8) + Vector3(0, 2, 2), knee], 2.9, 2.0, _limb_(), 12)
		_blob(n, knee, Vector3.ONE * 2.5, _horn())
		_taper(n, [knee, knee.lerp(to, 0.4) + Vector3(s * 3, 0, 4), knee.lerp(to, 0.8) + Vector3(s * 2, 0, 4), to], 2.1, 1.1, _limb_(), 12)
		_taper(n, [to, to + Vector3(-s * 1.0, -0.6, 4.6), to + Vector3(-s * 6, -1, 6.6), to + Vector3(-s * 11, -1.4, 3.4)], 1.9, 0.1, _horn(), 10)
		for q in 3: _taper(n, [knee.lerp(to, 0.2 + 0.25 * q), knee.lerp(to, 0.2 + 0.25 * q) + Vector3(s * 2, 0.4, 0), knee.lerp(to, 0.2 + 0.25 * q) + Vector3(s * 3, 0.6, 0), knee.lerp(to, 0.2 + 0.25 * q) + Vector3(s * 4.6, 1.4, 0)], 0.8, 0.05, _horn(), 6)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.80)
		var fly := smoothstep(0.42, 0.68, t)
		var low := smoothstep(0.60, HIT, t) * (1.0 - smoothstep(HIT + 0.02, HIT + 0.24, t))
		var hold := smoothstep(HIT + 0.02, HIT + 0.24, t)
		var rip := smoothstep(RIP - 0.02, RIP + 0.10, t)
		var air := 46.0 * smoothstep(0.36, 0.52, t) * (1.0 - low) * (1.0 - 0.45 * hold)
		var beat := sin(now * 26.0)
		var go := _way * _far * fly
		# Sobre la carta: el pecho queda justo encima de ella.
		_stand(t, Vector3(go.x, lerpf(30, 34, fly) + go.y, 6 + air + 3.0 * beat * fly), 116.0, Basis(Vector3.RIGHT, 0.30 * low - 0.10 * hold), 0.68, 1.84)
		for k in 4:
			var s := 1.0 if k % 2 == 0 else -1.0
			var spread := land(t, 0.10, 0.36, 0.3)
			var flap := lerpf(1.25, 0.16 + 0.10 * sin(now * 2.2), spread) + (0.42 + 0.40 * (beat if k < 2 else sin(now * 26.0 - 0.7))) * smoothstep(0.38, 0.46, t) * (1.0 - smoothstep(1.40, 1.60, t))
			_wings[k].transform = Transform3D(Basis(Vector3.UP, s * flap * (1.0 if k < 2 else 0.8)), Vector3(s * 9, 70 if k < 2 else 60, -6) * S)
		for k in 6:
			var s := 1.0 if k % 2 == 0 else -1.0
			var open := lerpf(0.34 + 0.10 * sin(now * 9.0 + k * 1.3), 0.0, smoothstep(HIT - 0.06, HIT + 0.02, t)) + 0.36 * rip
			var hip := Vector3(s * 11, [70.0, 62.0, 53.0][k / 2], 7)
			var turn := Basis(Vector3.UP, s * open)
			_legs[k].transform = Transform3D(turn, (hip - turn * hip) * S)
		_eyes.set_shader_parameter("power", 1.2 + 1.0 * hold)
		tune(_powder, {"t": now, "on": 0.8 * swell(t, 0.36, 0.44, 0.60, 0.80) * left})
		for k in 3: _ripple(_gusts[k], (t - 0.64 - 0.06 * k) / 0.34, 0.6, 2.2, 0.6)
		# La carta: en la mesa, entre las patas y partida en dos.
		var frame := _body.transform.basis.orthonormalized() * Basis(Vector3.RIGHT, PI / 2)
		var held := _world(Vector3(0, 54, 26))
		var up := smoothstep(HIT, HIT + 0.20, t)
		var rot := Basis(Quaternion(Basis.IDENTITY).slerp(Quaternion(frame), up))
		var mid := Forge.place(_ground.x, _ground.y, 1.0).lerp(held, up)
		var gone := smoothstep(RIP + 0.10, RIP + 0.62, t)
		for i in _parts.size():
			var part: Array = _parts[i]
			var side: float = signf(part[1].x)
			var fall := maxf(t - RIP - 0.12, 0.0)
			var open_ := Basis(Vector3.BACK, -side * 0.55 * rip) * Basis(Vector3.UP, -side * 0.22 * rip)
			part[0].visible = struck and gone < 1.0 and _alive() > 0.02
			part[0].transform = Transform3D(rot * open_ * (part[2] as Basis), mid + rot * (part[1] as Vector3 + Vector3(side * 13.0 * rip, 0, 0)) * S + Vector3(side * 30.0 * fall, -120.0 * fall * fall, 40.0 * fall) * S)
		if _cards != null:
			_cards.set_shader_parameter("gone", gone)
			_cards.set_shader_parameter("heat", swell(t, RIP - 0.16, RIP, RIP + 0.2, RIP + 0.5))
		stretch(_tear, mid + rot * Vector3(0, 2, -44) * S, mid + rot * Vector3(0, 2, 44) * S)
		# Sin carta que partir (la defensa aguanta o es directo), el golpe acaba al agarrar.
		var split := RIP if not _parts.is_empty() else HIT
		Forge.dial(_tear, 1.6 * swell(t, RIP - 0.10, RIP - 0.01, RIP + 0.02, RIP + 0.14) * _alive() if not _parts.is_empty() else 0.0)
		_drip.position = held
		tune(_drip, {"t": t - split})
		var b := t - HIT
		tune(_smoke, {"t": b})
		Forge.dial(_wave, 0.0)
		_halo.position = held
		Forge.dial(_halo, 0.30 * swell(t, split - 0.04, split + 0.02, split + 0.12, split + 0.40) * _alive())
		_shine.light_energy = 0.4 * swell(t, split - 0.04, split + 0.02, split + 0.16, split + 0.4) * _alive()


## Harpie Lady Sisters: las tres cierran un triangulo alrededor de la carta y la cruzan en picado con las garras.
class Sisters extends Self.Own:
	const HIT := 0.82
	const ENDS := 2.1
	const BREAKS := 0.10
	const HAIRS := [Color(0.96, 0.10, 0.56), Color(1.0, 0.36, 0.06), Color(0.10, 0.30, 1.0)]
	const DIVES := [0.68, 0.75, 0.82]     # cuando cruza cada una el centro
	const WIDE := 84.0
	var _girls := []                      # [cuerpo, ala izquierda, ala derecha]
	var _rakes := []
	var _sides := []
	var _plumes: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.24, 0.80, 1.0)))
		_summon(dress, 0.60, Color(0.30, 1.0, 0.50), {"reach": 150.0}, Color(0.20, 0.26, 0.34))
		_body = f.hub()
		for k in 3:
			var girl := _part(["harpy", k], _build_body.bind(k))
			_girls.append([girl, _part(["harpy wing", k, 0], _build_wing.bind(-1.0, k), girl), _part(["harpy wing", k, 1], _build_wing.bind(1.0, k), girl)])
			var a := _corner(k)
			var b := _across(k)
			var out := (b - a).cross(Vector3.UP).normalized()
			for q in 3:
				var points := []
				for i in 25:
					var u := i / 24.0
					points.append(a.lerp(b, u) + out * (q - 1) * 7.0 * S + Vector3(0, 3.0 - 66.0 * sin(u * PI) + 66.0, 0) * S)
				_rakes.append([trail(points, 1.7, HAIRS[k].lerp(Color.WHITE, 0.25), 0.62), k])
			_sides.append([laser(1.8, tone.lerp(Color.WHITE, 0.25)), laser(6.0, tone)])
		_plumes = _chunks(f.box(9.0, 0.7, 2.4, 0.3), 46, {"size": 1.0, "spin": 6.0, "deep": Color(0.10, 0.30, 0.55), "bright": Color(0.70, 0.92, 1.0)})


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, range(3).map(func(k: int) -> Array:
			var d := _across(k) - _corner(k)
			return [atan2(d.z, d.x) + PI / 2 + roll, [2.0, -3.0, 3.0][k]]))


	## Vertice del triangulo y punto por donde sale tras cruzar la carta.
	func _corner(k: int) -> Vector3:
		var g := atan2(_way.y, _way.x) + PI + (k * TAU / 3)
		return _end + Vector3(cos(g) * WIDE, 6, sin(g) * WIDE) * S
	func _across(k: int) -> Vector3: return _end * 2.0 - _corner(k) + Vector3(0, 12, 0) * S


	func _flesh() -> ShaderMaterial: return f.metal(Color(0.92, 0.64, 0.50), 0.50, 0.05, 0.12)
	func _suit() -> ShaderMaterial: return f.metal(Color(0.34, 0.12, 0.62), 0.28, 0.15, 0.55)
	func _claw_() -> ShaderMaterial: return f.metal(Color(0.96, 0.76, 0.28), 0.22, 0.2, 0.85)
	func _hair_(k: int) -> ShaderMaterial: return f.metal(HAIRS[k], 0.34, 0.05, 0.30)


	func _build_body(n: Node3D, k: int) -> void:
		_turn(n, [[40, 3, 3, 3], [45, 9.4, 7.4, 6.6], [51, 9.8, 7.8, 6.4], [58, 7.0, 5.4, 5.4], [63, 6.4, 5, 5], [70, 9.6, 6.4, 7.6], [76, 10.4, 6.6, 7.4], [81, 8, 5.6, 5]], _suit())
		_turn(n, [[79, 6.6, 4.8, 4.6], [82, 3.6, 3.4, 3.4], [87, 2.8, 2.8, 2.8]], _flesh())
		_hoop(n, Vector3(0, 63, 0), 6.6, 0.9, _claw_(), Basis.from_scale(Vector3(1, 1, 0.82)))
		for s: float in [-1.0, 1.0]:
			_blob(n, Vector3(s * 4.4, 73.4, 5.2), Vector3(4.2, 4.0, 3.8), _suit())
			_turn(n, [[-3, 5.8, 5.8, 5.6], [-10, 5.2, 5.2, 5.0], [-19, 3.6, 3.8, 3.6]], _flesh(), Transform3D(Basis(Vector3.BACK, s * 0.10), Vector3(s * 4.8, 47, 0) * S))
			_turn(n, [[-18, 3.8, 3.9, 3.8], [-23, 4.0, 4.4, 3.6], [-31, 2.4, 2.6, 2.4], [-37, 2.2, 2.2, 2.2]], _claw_(), Transform3D(Basis(Vector3.BACK, s * 0.10), Vector3(s * 4.8, 47, 0) * S))
			var foot := Vector3(s * 8.4, 10, 0)
			for q: Vector2 in [Vector2(-0.5, 1.0), Vector2(0.0, 1.0), Vector2(0.5, 1.0), Vector2(PI, 0.7)]:
				var out := Vector3(sin(q.x), 0, cos(q.x)) * q.y
				_taper(n, [foot, foot + out * 5 + Vector3(0, 0.6, 0), foot + out * 9 + Vector3(0, -2, 0), foot + out * 10 + Vector3(0, -7, 0)], 1.7, 0.1, _claw_(), 10)
			_plate(n, _both([[1.0, -0.4], [4.3, 1.1], [4.0, -0.6], [2.0, -1.1]], s), 0.7, f.slot(0), Vector3(0, 93.4, 5.9), Basis(Vector3.UP, s * 0.34), 0.1, false)
			_taper(n, [Vector3(s * 5.4, 92, 0), Vector3(s * 8, 94, -1), Vector3(s * 10, 96, -2), Vector3(s * 13, 101, -4)], 1.7, 0.1, _flesh(), 10, 0.9, 0.5)
		_turn(n, [[84.6, 1.6, 2.4, 3.6], [87, 3.6, 4, 5.2], [91.4, 5.4, 5.6, 5.6], [96.6, 5.8, 6.2, 5.4], [101, 4.4, 5, 3.8], [104, 0.4, 0.4, 0.4]], _flesh())
		_plate(n, [[-1.5, 0.3], [1.5, 0.3], [0.9, -0.5], [-0.9, -0.5]], 0.5, f.metal(Color(0.80, 0.08, 0.14), 0.4, 0.0, 0.2), Vector3(0, 88.6, 5.2), Basis.IDENTITY, 0.1)
		# Melena: larga la primera, corta la segunda y de puntas la tercera.
		for j in 15:
			var g := (j - 7) * 0.40
			var side := Vector3(sin(g), 0, cos(g))
			var face_ := maxf(cos(g), 0.0)
			var top := Vector3(side.x * 2, 103.4, side.z * 1.6)
			var low: Vector3
			var out: Vector3
			if k == 2:
				out = side * 9 + Vector3(0, 112 - 3 * face_, 0)
				low = side * (17 - 6 * face_) + Vector3(0, 118 - 12 * absf(sin(g * 0.5)) - 6 * face_, -2)
			else:
				out = side * 8.6 + Vector3(0, 104, 0)
				low = side * (9.0 + (4.0 if k == 0 else 1.0) * (1 - face_)) + Vector3(0, (56.0 if k == 0 else 84.0) + (42.0 if k == 0 else 14.0) * pow(face_, 0.6), -4 * (1 - face_))
			_taper(n, [top, top.lerp(out, 0.7) + Vector3(0, 2.4, 0), out + (Vector3(0, -6, 0) if k != 2 else Vector3.ZERO), low], 2.7, 0.15, _hair_(k), 18)


	## Brazo que es ala: plumas hacia abajo y garras de oro en la punta; raiz en el hombro.
	func _build_wing(n: Node3D, s: float, k: int) -> void:
		var light := f.metal(Color(0.40, 0.78, 1.0) if k != 1 else Color(0.62, 0.90, 0.60), 0.34, 0.1, 0.35)
		var deep := f.metal(Color(0.10, 0.34, 0.80) if k != 1 else Color(0.14, 0.50, 0.30), 0.34, 0.1, 0.45)
		_taper(n, [Vector3.ZERO, Vector3(s * 12, 5, 0), Vector3(s * 24, 12, 0), Vector3(s * 34, 20, 2)], 3.1, 2.0, _flesh(), 18)
		for j in 11:
			var u := j / 10.0
			var root := curve(Vector3.ZERO, Vector3(s * 12, 5, 0), Vector3(s * 24, 12, 0), Vector3(s * 34, 20, 2), u)
			var g := lerpf(-1.45, 0.30, pow(u, 1.15))
			_feather(n, root + Vector3(0, 0, -1.4 - 0.2 * j), g if s > 0 else PI - g, lerpf(24, 58, u), 3.8, deep)
			_feather(n, root + Vector3(0, 0, 0.6 - 0.15 * j), (g + 0.05) if s > 0 else PI - g - 0.05, lerpf(13, 32, u), 3.4, light)
		for q in 4:
			var a := (q - 1.5) * 0.30
			var way := Vector3(s * (0.75 + 0.1 * q), 0.65 - a, 0.45).normalized()
			var hand := Vector3(s * 34, 20, 2) + Vector3(0, -a * 6, 1)
			_taper(n, [hand, hand + way * 5, hand + way * 9 + Vector3(0, 0, 1), hand + way * 13 + Vector3(0, -1, 5)], 1.7, 0.1, _claw_(), 10)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.70)
		var out := land(t, 0.04, 0.30, 0.25) * left
		_white.light_energy = _lit * minf(out, 1.0) * (1.0 - smoothstep(1.2, 1.5, t))
		_eyes.set_shader_parameter("power", 1.4)
		var head := Vector3(0, sin(0.68), -cos(0.68))
		var stand := Basis(Vector3.RIGHT, head, Vector3(0, cos(0.68), sin(0.68)))
		for k in 3:
			var a := _corner(k) + Vector3(0, 63, 0) * S
			var b := _across(k) + Vector3(0, 51, 0) * S
			var dash := clampf((t - DIVES[k] + 0.11) / 0.22, 0.0, 1.0)
			var goes := smoothstep(0.40 + 0.02 * k, 0.58 + 0.02 * k, t)
			var away := smoothstep(DIVES[k] + 0.11, DIVES[k] + 0.42, t)
			var home := spot([0.0, -50.0, 50.0][k], [18.0, 40.0, 40.0][k], 6) + head * (-90.0 * (1.0 - out) + 1.6 * sin(now * 3.0 + k)) * _size * S
			var way := (b - a).normalized()
			var fly := Vector3(way.x, 0, way.z).normalized()
			# Cabeza por delante y la espalda hacia arriba.
			var tilt := cos(dash * PI) * -0.7 * swell(dash, 0.0, 0.1, 0.9, 1.0)
			var nose := (fly + Vector3(0, tilt, 0)).normalized()
			var dive := Basis(nose.cross(Vector3(0, -1, 0)).normalized(), nose, Vector3.ZERO)
			dive.z = dive.x.cross(dive.y)
			var look_in := (Vector3(_end.x - a.x, 0, _end.z - a.z)).normalized()
			var wait := Basis(head.cross(look_in).normalized(), head, Vector3.ZERO)
			wait.z = wait.x.cross(wait.y)
			wait = wait.orthonormalized()
			var pose_ := Quaternion(stand).slerp(Quaternion(wait), goes * 0.6).slerp(Quaternion(dive.orthonormalized()), smoothstep(DIVES[k] - 0.16, DIVES[k] - 0.08, t))
			var place := home.lerp(a - head * 40.0 * _size * S, goes) + Vector3(0, 40.0 * sin(goes * PI), 0) * S
			var line := a.lerp(b, dash) + Vector3(0, -58.0 * sin(dash * PI), 0) * S - nose * 60.0 * _size * S
			place = place.lerp(line, smoothstep(DIVES[k] - 0.15, DIVES[k] - 0.10, t)) + fly * 70.0 * away * S + Vector3(0, 60, 0) * away * S
			var girl: Array = _girls[k]
			var big := _size * minf(out, 1.1) * (1.0 - smoothstep(0.55, 1.0, away))
			girl[0].visible = big > 0.02
			girl[0].transform = Transform3D(Basis(pose_).scaled_local(Vector3.ONE * maxf(big, 0.01)), place)
			var beat := 0.30 * sin(now * (5.0 + 17.0 * goes) + k) * (1.0 - swell(dash, 0.0, 0.1, 0.9, 1.0)) - 0.25 * swell(dash, 0.0, 0.2, 0.8, 1.0)
			for w in 2:
				var s := -1.0 if w == 0 else 1.0
				girl[1 + w].transform = Transform3D(Basis(Vector3.UP, s * (0.10 + beat)) * Basis(Vector3.BACK, s * (0.12 * sin(now * 3.0))), Vector3(s * 9.0, 78, 0) * S)
			var next := _corner((k + 1) % 3) + Vector3(0, 20, 0) * S
			for q in 2:
				stretch(_sides[k][q], _corner(k) + Vector3(0, 20, 0) * S, (_corner(k) + Vector3(0, 20, 0) * S).lerp(next, smoothstep(0.54, 0.64, t)))
				Forge.dial(_sides[k][q], [1.3, 0.35][q] * swell(t, 0.54, 0.60, 0.72, 0.96) * left)
		for r: Array in _rakes:
			var u: float = (t - DIVES[r[1]] + 0.11) / 0.22
			tune(r[0], {"head": clampf(u, 0.0, 1.0) + maxf(u - 1.0, 0.0) * 0.42, "power": 1.5 * swell(u, 0.05, 0.3, 1.2, 2.4) * _alive()})
		var b_ := t - HIT
		tune(_plumes, {"t": b_ - 0.04})
		_boom(b_, 0.24, 0.10, 50.0, 34.0)
