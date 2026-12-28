extends RefCounted
## Gate Guardian, Relinquished y Cosmo Queen en persona (Pen de Kaiba, K36): atacan ellos mismos, potenciados o no.

const Self := preload("res://scenes/duel/duel_champions_own_kaiba.gd")
const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Gate Guardian: sus tres guardianes se ensamblan (Suijin, Kazejin y Sanga), sus emblemas se encienden y lanzan
## agua, viento y trueno trenzados en un solo rayo.
class Gate extends Self.Own:
	const HIT := 0.88
	const ENDS := 2.1
	const BREAKS := 0.16
	const LOCKS := [0.12, 0.27, 0.42]
	const LIGHTS := [0.52, 0.58, 0.64]
	const TINTS := [Color(0.10, 0.45, 1.0), Color(0.15, 1.0, 0.45), Color(1.0, 0.78, 0.12)]
	const HEARTS := [Vector3(0, 27, 17), Vector3(0, 56, 14), Vector3(0, 84, 16)]
	const BRAID := "shader_type spatial;\nrender_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;" + Forge.NOISE + """
uniform vec3 a;
uniform vec3 b;
uniform vec3 tone : source_color;
uniform float t = 0.0;
uniform float phase = 0.0;
uniform float front = 0.0;
uniform float back = 0.0;
uniform float power = 1.0;
uniform float thick = 5.6;
uniform float wide = 15.0;
varying float v;
vec3 way(float u, vec3 side, vec3 up) {
	float ph = u * 15.0 - t * 16.0 + phase;
	float r = wide * smoothstep(0.0, 0.22, u) * (1.0 - 0.75 * smoothstep(0.55, 1.0, u));
	return mix(a, b, u) + (side * cos(ph) + up * sin(ph)) * r;
}
void vertex() {
	v = UV.y;
	vec3 dir = normalize(b - a);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), dir));
	vec3 up = cross(dir, side);
	vec3 p = way(v, side, up);
	vec3 along = normalize(way(v + 0.01, side, up) - p);
	vec3 x = normalize(cross(vec3(0.13, 1.0, 0.07), along));
	vec3 y = cross(along, x);
	float g = UV.x * 6.2832;
	float fat = thick * smoothstep(0.0, 0.10, v) * (1.0 + 0.16 * sin(v * 40.0 - t * 30.0));
	NORMAL = x * cos(g) + y * sin(g);
	VERTEX = (p + NORMAL * fat) * 0.01;
}
void fragment() {
	if (v > front || v < back) discard;
	float n = noise(vec2(UV.x * 6.0 + v * 9.0, v * 26.0 - t * 14.0)) * 0.6 + noise(vec2(UV.x * 14.0, v * 60.0 - t * 30.0)) * 0.4;
	float face = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float hot = pow(face, 2.0) * smoothstep(0.35, 0.80, n);
	float tip = smoothstep(0.08, 0.0, front - v);
	vec3 c = tone * (0.30 + 0.9 * n) + vec3(1.0) * (hot * 0.95 + tip);
	ALBEDO = c * power;
	ALPHA = clamp(0.35 + 0.6 * n, 0.0, 1.0) * power;
}
"""
	var _pieces := []
	var _glows := []
	var _braid := []
	var _flash := []
	var _jolt := []
	var _drink: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.62, 0.10)))
		_summon(dress, 0.98, Color(1.0, 0.9, 0.4), {"reach": 180.0})
		aim *= 0.50                                    # de tres cuartos: se ven los emblemas y el rayo
		_body = f.hub()
		for k in 3:
			var glow := [f.lamp_paint(TINTS[k], 0.4), f.lamp_paint(TINTS[k].lerp(Color.WHITE, 0.45), 1.2)]
			_glows.append(glow)
			_pieces.append(f.model(["gate guardian", k], [_build_water, _build_wind, _build_thunder][k], Transform3D.IDENTITY, _body, glow))
			_braid.append(_skin(12, 110, BRAID, {"tone": TINTS[k], "phase": k * TAU / 3.0}))
			_flash.append(f.add(f.ring(30, 1.8), f.ray_paint(TINTS[k].lerp(Color.WHITE, 0.35)), Transform3D.IDENTITY, null, false))
		for k: String in ["L", "R"]:
			for q: Array in [["arm", _build_arm], ["cuff", _build_cuff], ["hand", _build_claw]]: _limbs[q[0] + k] = f.model(["gate guardian", q[0]], q[1], Transform3D.IDENTITY, _pieces[2], _glows[2])
		for i in 6: _jolt.append(bolt(Vector3.ZERO, Vector3.UP, 6.0, 1.7, TINTS[2].lerp(Color.WHITE, 0.4)))
		_drink = cubes(GATHER, 100, [TINTS[0], TINTS[1], TINTS[2], Color.WHITE], {"on": 0.0}, spot(0, 0, 60))


	func _blue() -> ShaderMaterial: return f.metal(Color(0.04, 0.12, 0.62), 0.22, 0.30, 0.72)
	func _navy2() -> ShaderMaterial: return f.metal(Color(0.02, 0.04, 0.20), 0.34, 0.35, 0.75)
	func _green() -> ShaderMaterial: return f.metal(Color(0.03, 0.30, 0.12), 0.22, 0.25, 0.70)
	func _brass() -> ShaderMaterial: return f.metal(Color(0.62, 0.50, 0.14), 0.24, 0.40, 0.90)
	func _rust() -> ShaderMaterial: return f.metal(Color(0.78, 0.13, 0.03), 0.26, 0.30, 0.62)
	func _bone_() -> ShaderMaterial: return f.metal(Color(0.80, 0.78, 0.66), 0.28, 0.2, 0.45)


	## Emblema redondo de su elemento: aro, cristal encendido y su signo.
	func _emblem(n: Node3D, at_: Vector3, r: float, rim: Material, kind: int) -> void:
		var face_ := Basis(Vector3.RIGHT, PI / 2)
		f.add(f.tube(r * 1.12, r * 1.12, 2.4, 32), rim, Transform3D(face_, at_ * S), n)
		_hoop(n, at_ + Vector3(0, 0, 2.2), r, r * 0.15, rim, face_)
		f.add(f.tube(r * 0.88, r * 0.88, 0.6, 32), f.slot(0), Transform3D(face_, (at_ + Vector3(0, 0, 2.5)) * S), n, false)
		var on := at_ + Vector3(0, 0, 3.4)
		if kind == 0:      # agua: tres olas
			for k in 3: _wire(n, range(9).map(func(i: int) -> Vector3: return on + Vector3((i - 4) * r * 0.15, (k - 1) * r * 0.36 + sin(i * 1.55) * r * 0.10, 0)), r * 0.06, f.slot(1))
		elif kind == 1:    # viento: remolino de tres brazos
			for k in 3: _wire(n, range(9).map(func(i: int) -> Vector3: return on + Basis(Vector3.BACK, k * TAU / 3 + i * 0.26) * Vector3(0, r * (0.10 + 0.075 * i), 0)), r * 0.075, f.slot(1))
		else:              # trueno: el rayo
			_plate(n, [[r * 0.22, r * 0.70], [-r * 0.36, -r * 0.06], [-r * 0.02, -r * 0.06], [-r * 0.22, -r * 0.70], [r * 0.38, r * 0.12], [r * 0.04, r * 0.12]], 0.8, f.slot(1), on - Vector3(0, 0, 0.4), Basis.IDENTITY, 0.1, false)


	## Suijin: las piernas azules y la mascara de agua.
	func _build_water(n: Node3D) -> void:
		_turn(n, [[6, 13, 9, 10], [12, 17, 12, 13.6], [22, 18, 12.6, 15], [32, 16, 12, 13.4], [40, 12.4, 10, 10.6], [44, 11, 9, 9]], _blue())
		for s: float in [-1.0, 1.0]:
			var leg := Transform3D(Basis(Vector3.BACK, s * 0.12), Vector3(s * 17.0, 0, 0) * S)
			_turn(n, [[0, 8.6, 7, 11], [4, 8.8, 7.4, 11], [9, 7.0, 6.4, 7.4], [16, 8.6, 8, 8.4], [26, 10.4, 9.4, 9.8], [35, 9.0, 8.4, 8.4], [41, 4, 4, 4]], _blue(), leg)
			for k in 3: _taper(n, [Vector3(s * (12.6 + k * 4.8), 3.4, 9), Vector3(s * (12.6 + k * 5.0), 4.2, 13), Vector3(s * (12.6 + k * 5.2), 2.4, 16), Vector3(s * (12.6 + k * 5.4), 0.6, 18)], 2.2, 0.2, _bone_(), 10)
			_trimmed(n, _both([[-6, 9], [6, 9], [7.4, -3], [0, -12], [-6.8, -3]], s), 1.6, _navy2(), _blue(), Vector3(s * 19.6, 25, 9.4), Basis(Vector3.UP, s * 0.30), 0.8)
			_shell(n, [[-4, 7, 6, 2, 0], [2, 9.6, 8, 2, 0.4], [9, 7.0, 5, 1.6, 0.6], [16, 0.5, 0.5, 0.4, 2.0]], s, Vector3(s * 16, 38, 0), 0.25, _blue(), _navy2(), 0.8)
			_plate(n, _both([[4.4, 0.4], [10.4, 3.6], [10.0, 0.6], [6.4, -1.2]], s), 0.8, f.slot(1), Vector3(0, 40.4 - 28, 14.4), Basis(Vector3.UP, s * 0.30), 0.1, false)
			for k in 3: _taper(n, [Vector3(s * (1.8 + k * 3.0), 9.0, 13.6 - k * 0.8), Vector3(s * (1.8 + k * 3.0), 7.0, 14.6 - k * 0.8), Vector3(s * (1.8 + k * 3.0), 5.4, 14.4 - k * 0.8), Vector3(s * (1.6 + k * 2.8), 2.6, 13.6 - k * 0.8)], 1.3, 0.1, _bone_(), 8)
		_emblem(n, HEARTS[0] + Vector3(0, 1, -3.4), 8.0, _bone_(), 0)


	## Kazejin: el tronco verde.
	func _build_wind(n: Node3D) -> void:
		_turn(n, [[42, 9, 8, 8], [45, 13, 10, 10.6], [51, 16.4, 11.4, 12.6], [57, 17.0, 11.6, 13], [62, 14.6, 10.6, 11], [66, 10, 8.6, 8.6]], _green())
		for y: float in [45.0, 64.0]: _hoop(n, Vector3(0, y, 0.6), 13.0, 1.6, _brass(), Basis.from_scale(Vector3(1, 1, 0.84)))
		for s: float in [-1.0, 1.0]:
			_taper(n, [Vector3(s * 15, 53, 2), Vector3(s * 24, 52, 4), Vector3(s * 28, 60, 5), Vector3(s * 22, 65, 6)], 4.0, 0.3, _green(), 20)
			for k in 3: _hoop(n, curve(Vector3(s * 15, 53, 2), Vector3(s * 24, 52, 4), Vector3(s * 28, 60, 5), Vector3(s * 22, 65, 6), 0.10 + 0.17 * k), 3.9 - k * 0.6, 0.6, _brass(), Basis(Vector3.BACK, PI / 2 + s * k * 0.55))
		_emblem(n, HEARTS[1] + Vector3(0, -0.6, -2.0), 8.0, _brass(), 1)


	## Sanga: peto de bronce, manto naranja y cabeza con cuernos.
	func _build_thunder(n: Node3D) -> void:
		_turn(n, [[65, 11, 8.6, 9], [70, 16, 10.4, 11.6], [78, 21, 11.6, 13.6], [87, 23, 12, 13.6], [94, 17, 10, 10.6], [98, 8, 7, 7]], _brass())
		for s: float in [-1.0, 1.0]:
			_shell(n, [[-12, 9, 9, 2, 0], [-2, 15.4, 13.4, 2, 0.4], [8, 16.4, 12.4, 2.2, 1.0], [18, 12.6, 8.4, 1.8, 2.2], [27, 6.0, 3.4, 1.2, 4.6], [33, 0.5, 0.5, 0.5, 7.4]], s, Vector3(s * 17, 93, 0), 0.02, _rust(), _brass(), 1.2)
			for k in 4: _blob(n, Vector3(s * (12.6 + k * 6.6), 91.4 + k * 0.6, 13.8 - k * 1.2), Vector3.ONE * 1.5, _brass())
			_trimmed(n, _both([[0, 6], [15, 9], [20, 3], [9, -5], [0, -12]], s), 2.0, _rust(), _brass(), Vector3(0, 95, 11.4), Basis(Vector3.UP, s * 0.20) * Basis(Vector3.RIGHT, -0.24), 0.9)
			_blob(n, Vector3(s * 28, 84, 0), Vector3(7.4, 7.4, 7.4), _brass())
			_taper(n, [Vector3(s * 5.4, 113, 0), Vector3(s * 12, 116, 1), Vector3(s * 15, 122, 0), Vector3(s * 12, 132, -4)], 2.7, 0.1, _brass(), 20)
			_plate(n, _both([[1.0, -0.6], [4.8, 1.2], [4.5, -0.8], [2.2, -1.5]], s), 0.8, f.slot(1), Vector3(0, 108.4, 6.9), Basis(Vector3.UP, s * 0.30), 0.1, false)
			_plate(n, _both([[0.8, 0], [5.6, 3], [5.4, -6], [2.4, -9]], s), 1.3, _brass(), Vector3(0, 106.4, 5.6), Basis(Vector3.UP, s * 0.34), 0.4)
		_turn(n, [[97, 4.4, 5, 6, 0], [101, 6.0, 6.4, 7, 0], [107, 6.8, 7.4, 7, 0], [113, 6.0, 6.8, 5.8, 0], [117, 3, 3.6, 2.6, 0], [119, 0.6, 0.6, 0.6, 0]], _brass())
		_plate(n, [[-2.0, 9], [2.0, 9], [2.6, 0], [1.2, -5], [-1.2, -5], [-2.6, 0]], 1.6, _rust(), Vector3(0, 113, 5.4), Basis(Vector3.RIGHT, -0.28), 0.5)
		_emblem(n, HEARTS[2] + Vector3(0, -5, -3.0), 8.6, _rust(), 2)


	func _build_arm(n: Node3D) -> void:
		_turn(n, [[-12, 5.4, 5.4, 5.4], [0, 6.4, 6.4, 6.4], [12, 5, 5, 5]], _brass())
		for y: float in [-6.0, 0.0, 6.0]: _hoop(n, Vector3(0, y, 0), 6.4, 0.7, _navy2())


	func _build_cuff(n: Node3D) -> void:
		_blob(n, Vector3(0, -12, 0), Vector3(6, 6, 6), _brass())
		_turn(n, [[-11, 7, 7, 7], [-4, 10.4, 9.4, 9.4], [8, 9.0, 8.4, 8.4], [12, 7.0, 6.6, 6.6]], _brass())
		for y: float in [-4.0, 8.0]: _hoop(n, Vector3(0, y, 0), 9.8 if y < 0 else 8.8, 0.9, _rust())


	func _build_claw(n: Node3D) -> void:
		_grab(n, _brass(), 1.45, 9.4, 0.34, 0.40, _bone_())


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.78)
		var charge := smoothstep(0.50, 0.70, t)
		var fire := swell(t, 0.72, 0.78, 1.10, 1.24)
		_stand(t, Vector3(0, 40, 4), 10.0, Basis(Vector3.RIGHT, -0.08 * charge * (1.0 - fire) + 0.10 * fire), 0.70, 1.82, 0.0)
		# Cada pieza llega por su lado, encaja y suelta su aro.
		for k in 3:
			var in_ := land(t, LOCKS[k] - 0.14, LOCKS[k], 0.35)
			var from: Vector3 = [Vector3(0, -60, 0), Vector3(-70, 24, 6), Vector3(0, 90, 0)][k]
			_pieces[k].transform = Transform3D(Basis(Vector3.UP, [0.0, 3.6, 0.0][k] * (1.0 - in_)).scaled_local(Vector3.ONE * lerpf(0.4, 1.0, clampf(in_, 0.0, 1.0))), from * (1.0 - in_) * S)
			_pieces[k].visible = in_ > 0.02
			var u := clampf((t - LOCKS[k]) / 0.26, 0.0, 1.0)
			_flash[k].transform = Transform3D(_body.transform.basis.orthonormalized().scaled_local(Vector3.ONE * lerpf(0.55, 1.7, sqrt(u))), _world(Vector3(0, [10, 43, 66][k], 0)))
			Forge.dial(_flash[k], 1.1 * (1.0 - u) * left if u > 0.0 and u < 1.0 else 0.0)
			var lit := smoothstep(LIGHTS[k], LIGHTS[k] + 0.04, t) * (1.0 - smoothstep(1.2, 1.5, t))
			_glows[k][0].set_shader_parameter("power", 0.12 + 1.0 * lit + 0.9 * swell(t, LIGHTS[k], LIGHTS[k] + 0.03, LIGHTS[k] + 0.05, LIGHTS[k] + 0.16))
			_glows[k][1].set_shader_parameter("power", 0.7 + 1.5 * lit)
		for key: String in ["R", "L"]:
			var s := 1.0 if key == "R" else -1.0
			var wrist := Vector3(s * 40, 46, 10).lerp(Vector3(s * 46, 88, 14), charge).lerp(Vector3(s * 22, 74, 38), fire)
			_reach(key, Vector3(s * 29, 84, 0), wrist, Vector3(s, -0.8, -0.3), 24, 25, Vector3(s * 0.2, -1, 0.2).lerp(Vector3(s * 0.3, 1, 0.2), charge).lerp(Vector3(-s * 0.1, 0.9, 0.6), fire), Vector3(-s * 0.4, 0, 1))
		var front := clampf((t - 0.72) / 0.16, 0.0, 1.0)
		var gone := smoothstep(1.08, 1.24, t)
		for k in 3:
			tune(_braid[k], {"a": _world(HEARTS[k]) / S, "b": (_end + Vector3(0, 8, 0) * S) / S, "t": now, "front": front * 1.01, "back": gone * 1.02, "power": 0.92 * (left if t < HIT else _alive())})
			_braid[k].visible = front > 0.0 and gone < 1.0
		_drink.position = _world(Vector3(0, 58, 24))
		tune(_drink, {"t": now, "on": 1.3 * swell(t, 0.50, 0.58, 0.68, 0.74) * left})
		for i in 6:
			var g := i * TAU / 6 + floorf(now * 15.0) * 1.3
			tune(_jolt[i], {"a": _end / S + Vector3(0, 8, 0), "b": _end / S + Vector3(cos(g) * 62, 4, sin(g) * 58), "t": now + i, "power": 0.9 * swell(t, HIT, HIT + 0.03, 1.10, 1.20) * _alive() * float((i + int(now * 15.0)) % 2)})
		_boom(t - HIT, 0.34)


## Relinquished: abre la boca del vientre, arranca la carta de la mesa y se la traga en espiral.
class Maw extends Self.Own:
	const HIT := 0.80
	const ENDS := 2.1
	const BREAKS := 0.0
	const MOUTH := Vector3(0, 49, 16)
	var _jaw: Node3D
	var _well: MeshInstance3D
	var _wings := []
	var _prey: MeshInstance3D
	var _roll := 0.0
	var _drink: MultiMeshInstance3D
	var _pull := []
	var _swirl2: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.36, 0.30, 1.0)))
		_summon(dress, 0.96, Color(0.75, 1.0, 0.25), {"reach": 60.0}, Color(0.10, 0.10, 0.22))
		aim *= 0.42                                    # de perfil: la boca se tiene que ver
		_body = _part(["maw"], _build_body)
		_jaw = _part(["maw jaw"], _build_jaw, _body)
		_well = pane(36, 36, SWIRL, {"tone": tone, "hole": 0.26}, Transform3D(Basis(Vector3.RIGHT, PI / 2), (MOUTH + Vector3(0, 0, 1)) * S), _body)
		for s: float in [-1.0, 1.0]: _wings.append([_part(["maw wing", s], _build_wing.bind(s), _body), s])
		_give_arms("maw", _build_arm, _build_cuff, _build_claw)
		_drink = cubes(GATHER, 130, shades(tone), {"on": 0.0}, spot(0, 0, 40))
		for i in 5: _pull.append(bolt(Vector3.ZERO, Vector3.UP, 7.0, 1.5, tone.lerp(Color.WHITE, 0.4)))
		_swirl2 = _floor(Vector2(150, 150), SWIRL, {"tone": tone, "hole": 0.12})


	func take(art: Texture2D, roll: float) -> void:
		_prey = f.card(art)
		_roll = roll
		tune(_prey, {"still": 1.0, "edge": tone})


	func _hide() -> ShaderMaterial: return f.metal(Color(0.04, 0.15, 0.24), 0.24, 0.30, 0.66)
	func _bone_() -> ShaderMaterial: return f.metal(Color(0.72, 0.74, 0.66), 0.30, 0.25, 0.42)
	func _black() -> ShaderMaterial: return f.metal(Color(0.02, 0.03, 0.05), 0.36, 0.3, 0.6)


	func _build_body(n: Node3D) -> void:
		_turn(n, [[30, 9, 8, 8], [38, 12.4, 10, 9], [50, 14.6, 11, 9.4], [62, 17, 11, 10], [72, 20, 11.4, 11.4], [80, 17, 10, 10], [86, 9, 8, 8]], _hide())
		# Tallo de hueso y taladro a franjas.
		_turn(n, [[14, 11, 10, 10], [16.4, 11.6, 10.6, 10.6], [18.4, 7.6, 7, 7], [24, 5, 5, 5], [32, 6.4, 6, 6]], f.metal(Color(0.34, 0.36, 0.33), 0.34, 0.3, 0.6))
		for k in 6: _turn(n, [[14 - k * 5.0, 8.4 - k * 1.35, 8.0 - k * 1.3, 8.0 - k * 1.3], [17 - k * 5.0, 8.8 - k * 1.3, 8.4 - k * 1.25, 8.4 - k * 1.25]], _black() if k % 2 == 0 else f.metal(Color(0.36, 0.22, 0.10), 0.34, 0.3, 0.6))
		_taper(n, [Vector3(0, -10, 0), Vector3(0, -14, 0), Vector3(0, -18, 0), Vector3(0, -23, 0)], 2.2, 0.1, _bone_(), 8)
		# Cuello, cabeza y su unico ojo.
		_taper(n, [Vector3(0, 80, 0), Vector3(0, 90, 2), Vector3(0, 95, 6), Vector3(0, 97, 9)], 8.0, 6.0, _hide(), 16)
		f.add(loft([[-10, 2, 2, 2, 3], [-4, 7.4, 8, 6.4], [4, 9.0, 9, 8], [12, 7.4, 6.6, 6.6], [19, 4.4, 3.4, 4], [25, 1.0, 0.8, 1.0, -1.4]], 26), _hide(), Transform3D(Basis(Vector3.RIGHT, 0.55), Vector3(0, 99, 6) * S), n)
		_blob(n, Vector3(0, 101.4, 14.6), Vector3(5.4, 5.0, 3.0), _bone_())
		_blob(n, Vector3(0, 101.4, 15.6), Vector3(4.2, 3.9, 2.8), f.slot(0), Basis.IDENTITY, false)
		_blob(n, Vector3(0, 101.4, 17.4), Vector3(1.3, 3.0, 1.4), _black(), Basis.IDENTITY, false)
		for s: float in [-1.0, 1.0]:
			_wire(n, [Vector3(s * 0.8, 108.6, 9), Vector3(s * 5.6, 107, 10), Vector3(s * 8.4, 101, 11), Vector3(s * 7, 95, 14), Vector3(s * 2.4, 91.6, 19)], 0.9, _bone_())
			_taper(n, [Vector3(s * 4, 107, 2), Vector3(s * 9, 113, -1), Vector3(s * 10, 119, -5), Vector3(s * 6, 127, -9)], 2.4, 0.1, _bone_(), 18)
			# Hombros con red de hueso.
			_blob(n, Vector3(s * 23, 78, 0), Vector3(12, 11, 11), _hide())
			for k in 3: _wire(n, range(8).map(func(i: int) -> Vector3: return Vector3(s * 23, 78, 0) + Vector3(sin(i * 0.42 - 1.45) * 12.4 * cos((k - 1) * 0.7), sin((k - 1) * 0.7) * 11.4, cos(i * 0.42 - 1.45) * 11.4 * cos((k - 1) * 0.7))), 0.8, _bone_())
			_wire(n, range(8).map(func(i: int) -> Vector3: return Vector3(s * 23, 78 + cos(i * 0.42) * 11.4, sin(i * 0.42) * 11.4)), 0.8, _bone_())
			for k in 3: _wire(n, [Vector3(s * 1.0, 84 - k * 6.4, 10.4 + k * 0.6), Vector3(s * 8, 82 - k * 6.0, 11.0), Vector3(s * 15, 76 - k * 6.4, 8.4), Vector3(s * 17, 68 - k * 6, 3)], 1.0, _bone_())
			_taper(n, [Vector3(s * 12, 46, 6), Vector3(s * 19, 44, 8), Vector3(s * 24, 46, 8), Vector3(s * 30, 51, 8)], 3.0, 0.3, _bone_(), 14)


	## Aro de la boca con sus dientes hacia dentro.
	func _build_jaw(n: Node3D) -> void:
		_hoop(n, Vector3.ZERO, 17.0, 3.6, _bone_(), Basis(Vector3.RIGHT, PI / 2))
		_hoop(n, Vector3(0, 0, -2), 19.6, 2.2, _black(), Basis(Vector3.RIGHT, PI / 2))
		for k in 14:
			var g := k * TAU / 14
			var out := Vector3(cos(g), sin(g), 0)
			_taper(n, [out * 16.4, out * 14.6 + Vector3(0, 0, 3.0), out * 12.4 + Vector3(0, 0, 3.2), out * 9.6 + Vector3(0, 0, 1.0)], 2.1, 0.1, _bone_(), 8)
			_blob(n, out * 18.6 + Vector3(0, 0, 1.6), Vector3.ONE * 1.6, _black())


	func _build_wing(n: Node3D, s: float) -> void:
		var film := f.metal(Color(0.05, 0.06, 0.12), 0.40, 0.2, 0.40)
		var edge := PackedVector2Array([Vector2(0, 0), Vector2(s * 9, 22), Vector2(s * 24, 38), Vector2(s * 43, 44), Vector2(s * 53, 36), Vector2(s * 52, 20), Vector2(s * 41, 4), Vector2(s * 24, -8), Vector2(s * 8, -10)])
		_sheet(n, edge, film)
		for i in edge.size(): f.rod(Vector3(edge[i].x, edge[i].y, 0) * S, Vector3(edge[(i + 1) % edge.size()].x, edge[(i + 1) % edge.size()].y, 0) * S, 1.3, _bone_(), n)
		for i: int in [2, 3, 5, 6]: _wire(n, [Vector3(0, 0, 0.6), Vector3(edge[i].x * 0.5, edge[i].y * 0.5 + 2, 1.4), Vector3(edge[i].x, edge[i].y, 0.4)], 0.8, _bone_())
		_wire(n, [Vector3(s * 14, 24, 1), Vector3(s * 24, 18, 1.4), Vector3(s * 25, 4, 1), Vector3(s * 20, -7, 0.6)], 0.6, _bone_())
		_wire(n, [Vector3(s * 30, 39, 1), Vector3(s * 38, 26, 1.4), Vector3(s * 37, 12, 1), Vector3(s * 34, 0, 0.6)], 0.6, _bone_())


	func _build_arm(n: Node3D) -> void:
		_turn(n, [[-14, 6.4, 6.4, 6.4], [-4, 7.0, 6.6, 6.6], [14, 5, 5, 5]], _hide())
		for y: float in [-6.0, 4.0]: _hoop(n, Vector3(0, y, 0), 6.7, 0.8, _bone_())


	func _build_cuff(n: Node3D) -> void:
		_blob(n, Vector3(0, -14, 0), Vector3(6, 6, 6), _hide())
		_blob(n, Vector3(0, -14, 4.6), Vector3(2.6, 2.6, 2.4), f.slot(0), Basis.IDENTITY, false)
		_turn(n, [[-14, 5.6, 5.6, 5.6], [-4, 7.4, 6.8, 6.8], [14, 4, 4, 4]], _hide())
		for s: float in [-1.0, 1.0]: _wire(n, [Vector3(s * 3, -12, 5), Vector3(s * 7.4, -4, 3), Vector3(s * 5.4, 5, 3.4), Vector3(s * 2, 13, 3.6)], 0.8, _bone_())
		_blob(n, Vector3(0, 2, 6.0), Vector3(2.0, 2.0, 1.6), f.slot(0), Basis.IDENTITY, false)


	func _build_claw(n: Node3D) -> void:
		_grab(n, _hide(), 1.2, 9.4, 0.36, 0.42, _bone_())


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.76)
		var open := land(t, 0.42, 0.62, 0.7) * (1.0 - smoothstep(1.16, 1.24, t))
		var gulp := swell(t, 1.18, 1.24, 1.28, 1.48)
		_stand(t, Vector3(0, 26, 12), 110.0, Basis(Vector3.RIGHT, -0.16 * open + 0.10 * gulp), 0.70, 1.80)
		for q: Array in _wings:
			var s: float = q[1]
			(q[0] as Node3D).transform = Transform3D(Basis(Vector3.BACK, s * (-0.30 + 0.34 * open + 0.06 * sin(now * 3.4))) * Basis(Vector3.UP, s * lerpf(0.9, 0.15, open)), Vector3(s * 9, 80, -9) * S)
		_jaw.transform = Transform3D(Basis(Vector3.BACK, now * 2.4 * open).scaled_local(Vector3(1, 1, 1) * (lerpf(0.72, 1.06, open) + 0.20 * gulp)), MOUTH * S)
		_well.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled_local(Vector3.ONE * lerpf(0.7, 1.04, open)), (MOUTH + Vector3(0, 0, 0.6)) * S)
		tune(_well, {"t": now, "power": 0.35 + 1.0 * open + 0.8 * gulp})
		for key: String in ["R", "L"]:
			var s := 1.0 if key == "R" else -1.0
			var wrist := Vector3(s * 40, 34, 14).lerp(Vector3(s * 54, 66, 26), open).lerp(Vector3(s * 22, 44, 34), gulp)
			_reach(key, Vector3(s * 26, 78, 0), wrist, Vector3(s, -0.6, -0.5), 28, 28, Vector3(s * 0.1, -1, 0.5).lerp(Vector3(s * 0.3, 0.5, 1), open).lerp(Vector3(-s * 0.8, 0, 0.5), gulp), Vector3(-s, 0.2, 0.6))
		_eyes.set_shader_parameter("power", 0.9 + 1.4 * open + 0.8 * gulp)
		var mouth := _world(MOUTH + Vector3(0, 0, 4))
		_drink.position = mouth
		tune(_drink, {"t": now, "on": 1.5 * swell(t, 0.50, 0.62, 1.10, 1.20) * left})
		tune(_swirl2, {"t": now, "power": 0.9 * swell(t, 0.62, 0.78, 0.96, 1.10) * left if _end.y <= 0.0 else 0.0})
		# La carta: tiembla, se despega y entra girando.
		var u := clampf((t - HIT) / 0.36, 0.0, 1.0)
		var e := u * u * (3.0 - 2.0 * u)
		var from := Forge.place(_ground.x, _ground.y, 5)
		var place := from.lerp(mouth, pow(u, 1.5)) + Vector3(0, 46 * sin(u * PI), 0) * S
		if _prey != null:
			_prey.visible = struck and u < 0.99 and not held
			var flat := Basis(Vector3.UP, -_roll + 7.0 * e * e)
			var stand := _body.transform.basis.orthonormalized() * Basis(Vector3.RIGHT, PI / 2)
			_prey.transform = Transform3D(flat.slerp(stand * Basis(Vector3.UP, 7.0 * e * e), clampf(e * 1.4, 0.0, 1.0)).orthonormalized().scaled_local(Vector3(lerpf(1.0, 0.12, pow(e, 1.6)), 1, lerpf(1.0, 0.22, pow(e, 1.6)))), place)
			tune(_prey, {"dim": 0.95})
		for i in 5:
			var goal_ := place / S + Vector3(cos(i * 1.3) * 18, 0, sin(i * 1.3) * 26) * (1.0 - e)
			tune(_pull[i], {"a": mouth / S, "b": goal_, "t": now + i * 1.7, "power": 0.75 * swell(t, 0.70, 0.78, 1.10, 1.16) * (left if t < HIT else _alive()) * float((i + int(now * 15.0)) % 3 != 0)})
		var b := t - 1.18
		_spark.position = mouth
		tune(_spark, {"t": b})
		tune(_smoke, {"t": t - HIT})
		_halo.position = mouth
		Forge.dial(_halo, 0.42 * swell(b, 0.0, 0.05, 0.10, 0.36) * _alive())
		_wave.transform = Transform3D(_body.transform.basis.orthonormalized() * Basis(Vector3.RIGHT, PI / 2) * Basis.from_scale(Vector3.ONE * lerpf(0.4, 2.0, clampf(b / 0.36, 0.0, 1.0))), mouth)
		Forge.dial(_wave, 1.3 * (1.0 - clampf(b / 0.36, 0.0, 1.0)) * _alive() if b > 0.0 and b < 0.36 else 0.0)


## Cosmo Queen: los planetas giran a su alrededor; alza el mayor, con sus anillos, y lo deja caer sobre la carta.
class Cosmos extends Self.Own:
	const HIT := 0.90
	const ENDS := 2.1
	const BREAKS := 0.0
	const PLANET := "shader_type spatial;\nrender_mode unshaded, shadows_disabled;" + Forge.NOISE + """
uniform vec3 tone : source_color;
uniform vec3 deep : source_color;
uniform float t = 0.0;
uniform float seed = 0.0;
uniform float bands = 6.0;
uniform float heat = 0.0;
varying vec3 d;
void vertex() { d = normalize(VERTEX); }
void fragment() {
	float g = atan(d.z, d.x) + t * 0.5;
	vec2 p = vec2(cos(g), sin(g)) * 1.6 + seed;
	float n = noise(p * 1.4 + d.y * 3.0) * 0.55 + noise(p * 3.6 + d.y * 8.0) * 0.30 + noise(p * 9.0 + d.y * 19.0) * 0.15;
	float band = 0.5 + 0.5 * sin((d.y + (n - 0.5) * 0.30) * bands * 3.14159);
	float storm = smoothstep(0.24, 0.0, length(vec2(sin((g - 1.0) * 0.5) * 2.0, (d.y + 0.25) * 2.4)));
	vec3 c = mix(deep, tone, clamp(band * 0.8 + (n - 0.5) * 0.9, 0.0, 1.0));
	c = mix(c, vec3(1.0, 0.92, 0.80), storm * 0.7 + 0.35 * smoothstep(0.62, 0.80, n));
	vec3 nn = normalize(NORMAL);
	float lit = clamp(dot(nn, normalize(vec3(-0.5, 0.65, 0.55))), 0.0, 1.0);
	float rim = 1.0 - clamp(dot(nn, normalize(VIEW)), 0.0, 1.0);
	c = c * (0.07 + 1.05 * lit) + tone * pow(rim, 3.0) * (0.35 + 0.9 * lit);
	c += vec3(1.0, 0.45, 0.12) * heat * (pow(rim, 1.6) * 1.8 + 0.5 * smoothstep(0.45, 0.75, n));
	ALBEDO = c;
}
"""
	const RINGS := "shader_type spatial;\nrender_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;" + Forge.NOISE + """
uniform vec3 tone : source_color;
uniform float power = 1.0;
uniform float inner = 0.56;
void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float in_ = smoothstep(inner, inner + 0.02, r) * smoothstep(1.0, 0.97, r);
	float n = noise(vec2(r * 46.0, 3.0)) * 0.6 + noise(vec2(r * 130.0, 9.0)) * 0.4;
	float gap = 1.0 - 0.85 * smoothstep(0.022, 0.0, abs(r - 0.80));
	float a = in_ * gap * (0.30 + 0.75 * n);
	ALBEDO = mix(tone, vec3(1.0, 0.94, 0.84), n) * a * power;
	ALPHA = clamp(a * 0.9, 0.0, 1.0) * power;
}
"""
	const GALAXY := "shader_type spatial;\nrender_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;" + Forge.NOISE + """
uniform float t = 0.0;
uniform float power = 0.0;
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float r = length(q);
	float g = atan(q.y, q.x) + 3.0 * log(max(r, 0.03)) + t * 0.9;
	float arm = pow(0.5 + 0.5 * cos(g * 2.0), 2.6);
	float n = noise(q * 7.0 + 3.0) * 0.6 + noise(q * 17.0 + t * 0.2) * 0.4;
	float glow = arm * n * smoothstep(1.0, 0.25, r) * 1.5 + exp(-r * r * 34.0) * 1.2;
	vec2 cell = floor(UV * 74.0);
	float star = step(0.955, fract(sin(dot(cell, vec2(12.98, 78.23))) * 43758.5)) * smoothstep(0.5, 0.1, length(fract(UV * 74.0) - 0.5)) * smoothstep(1.0, 0.6, r) * (0.5 + 0.5 * sin(t * 6.0 + cell.x));
	vec3 c = mix(vec3(0.10, 0.22, 1.0), vec3(1.0, 0.35, 0.85), smoothstep(0.8, 0.1, r)) * glow + vec3(1.0, 0.92, 0.75) * exp(-r * r * 60.0) + vec3(1.0) * star;
	ALBEDO = c * power;
	ALPHA = clamp(smoothstep(1.0, 0.5, r) * 0.62 + glow * 0.3, 0.0, 0.9) * power;
}
"""
	const TINTS := [[Color(1.0, 0.62, 0.24), Color(0.42, 0.10, 0.04), 6.0], [Color(0.30, 0.65, 1.0), Color(0.02, 0.08, 0.36), 3.0], [Color(0.95, 0.25, 0.14), Color(0.25, 0.02, 0.02), 2.0], [Color(0.50, 1.0, 0.72), Color(0.02, 0.24, 0.20), 4.0], [Color(0.86, 0.62, 1.0), Color(0.20, 0.05, 0.36), 8.0]]
	var _worlds := []
	var _belt: MeshInstance3D
	var _shock: MeshInstance3D
	var _sky: MeshInstance3D
	var _paths := []
	var _rocks: MultiMeshInstance3D
	var _crack: MeshInstance3D
	var _wake := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.42, 0.45, 1.0)))
		_summon(dress, 0.92, Color(1.0, 0.45, 0.85), {"reach": 190.0, "tone": Color(1.0, 0.62, 0.35)}, Color(0.22, 0.16, 0.30))
		_body = _part(["cosmo"], _build_body)
		_give_arms("cosmo", _build_arm, _build_cuff, _build_palm)
		for i in 5:
			_worlds.append(f.add(ball(1.0, 44), f.paint(PLANET, {"tone": TINTS[i][0], "deep": TINTS[i][1], "bands": TINTS[i][2], "seed": i * 3.1}), Transform3D.IDENTITY, null, false))
			if i > 0: _paths.append(f.add(f.ring(30, 0.45), f.ray_paint(tone.lerp(Color.WHITE, 0.4)), Transform3D.IDENTITY, null, false))
		_belt = pane(2, 2, RINGS, {"tone": Color(1.0, 0.72, 0.42)})
		_shock = pane(2, 2, RINGS, {"tone": Color(1.0, 0.62, 0.30), "inner": 0.70})
		_sky = pane(210, 210, GALAXY, {}, Transform3D(Basis.IDENTITY, spot(0, 0, 1.2)))
		_crack = _floor(Vector2(200, 200), Base.CRACKS, {"tone": Color(1.0, 0.45, 0.12)})
		_rocks = _chunks(f.box(7.0, 6.0, 6.0, 1.6), 90, {"size": 1.0, "spin": 9.0, "deep": Color(0.30, 0.08, 0.03), "bright": Color(1.0, 0.62, 0.28)})
		for i in 2: _wake.append(laser([20.0, 7.0][i], [Color(1.0, 0.45, 0.12), Color(1.0, 0.85, 0.6)][i]))


	func _gold() -> ShaderMaterial: return f.metal(Color(1.0, 0.68, 0.16), 0.16, 0.12, 0.95)
	func _gown() -> ShaderMaterial: return f.metal(Color(0.42, 0.01, 0.03), 0.34, 0.12, 0.40)
	func _leaf() -> ShaderMaterial: return f.metal(Color(0.02, 0.34, 0.14), 0.24, 0.1, 0.60)
	func _lilac() -> ShaderMaterial: return f.metal(Color(0.66, 0.50, 0.72), 0.50, 0.04, 0.08)


	func _build_body(n: Node3D) -> void:
		_turn(n, [[0, 25, 18, 20], [5, 22, 16.4, 18], [16, 16, 12.6, 13.4], [30, 11.4, 9.4, 10], [44, 9.0, 7.2, 7.8], [52, 7.6, 6.2, 6.8], [60, 9.4, 6.6, 8.2], [68, 11, 7, 8.6], [74, 9.6, 6.4, 6.6], [78, 4.4, 4, 4], [84, 3.6, 3.6, 3.6]], _gown())
		for k in 9:
			var g := (k - 4) * 0.36
			_wire(n, [Vector3(sin(g) * 25, 0.6, cos(g) * 20), Vector3(sin(g) * 16.4, 16, cos(g) * 13.8), Vector3(sin(g) * 11.4, 30, cos(g) * 10.2), Vector3(sin(g) * 8.6, 47, cos(g) * 7.8)], 0.7, _gown() if k % 2 == 0 else _gold())
		_hoop(n, Vector3(0, 1.4, 1), 24.6, 1.4, _gold(), Basis.from_scale(Vector3(1, 1, 0.78)))
		_hoop(n, Vector3(0, 52.6, 0.3), 8.0, 1.2, _gold(), Basis.from_scale(Vector3(1, 1, 0.84)))
		for s: float in [-1.0, 1.0]:
			# Cuello en uve con sus alas verdes y las volutas de los hombros.
			_trimmed(n, _both([[0, -13], [0, -3], [9, 9], [27, 12], [23, 3], [12, -3]], s), 2.0, _leaf(), _gold(), Vector3(0, 72, 7.0), Basis(Vector3.UP, s * 0.16) * Basis(Vector3.RIGHT, -0.18), 1.4)
			_wire(n, range(15).map(func(i: int) -> Vector3: return Vector3(s * 28, 84, 6) + Vector3(s * cos(i * 0.52 + 2.6), sin(i * 0.52 + 2.6), 0) * (6.4 - i * 0.38)), 1.3, _gold())
			_taper(n, [Vector3(s * 3.6, 78, 5), Vector3(s * 10, 84, 2), Vector3(s * 11, 91, -1), Vector3(s * 9, 99, -4)], 2.2, 0.3, _gold(), 16, 0.9, 0.5)
			_plate(n, _both([[0.8, -0.4], [3.6, 0.8], [3.3, -0.5], [1.7, -0.9]], s), 0.7, f.slot(0), Vector3(0, 91.8, 5.2), Basis(Vector3.UP, s * 0.28), 0.1, false)
			# Las dos trompetas del tocado, con su punta.
			var out := Transform3D(Basis(Vector3(0, 0, -s), Vector3.UP, Vector3(s, 0, 0)) * Basis(Vector3.RIGHT, 0.0), Vector3(s * 5, 101, 0) * S)
			f.add(loft([[0, 6, 6, 6], [6, 8, 9.6, 8], [13, 10, 13, 10.6], [20, 12, 15.6, 13], [24, 13, 17, 14.4], [25.4, 12.4, 16.2, 13.6], [22, 10.4, 13.4, 11.4], [14, 5, 6, 5]], 30), _gold(), out, n)
			f.add(loft([[13, 9.4, 12, 10], [21, 10.4, 13.6, 11.4], [21.4, 0.4, 0.4, 0.4]], 26), f.metal(Color(0.16, 0.02, 0.05), 0.4, 0.1, 0.5), out, n)
			_taper(n, [Vector3(s * 20, 101, 0), Vector3(s * 28, 101, 0), Vector3(s * 36, 101, 0), Vector3(s * 45, 101, 0)], 3.0, 0.1, _gold(), 12)
			_wire(n, range(13).map(func(i: int) -> Vector3: return Vector3(s * 10.4, 112, 9.6) + Vector3(s * cos(i * 0.55 - 1.6), sin(i * 0.55 - 1.6), 0) * (5.0 - i * 0.34)), 1.0, _gold())
		_plate(n, [[0, 4.4], [3.0, 0], [0, -4.4], [-3.0, 0]], 2.0, f.slot(1), Vector3(0, 63, 10.6), Basis(Vector3.RIGHT, -0.2), 1.2, false)
		# Cara y tocado.
		_turn(n, [[82.6, 1.6, 2.4, 4.0, -1.0], [86, 3.4, 4.2, 5.0, 0], [91, 4.8, 5.4, 5.4, 0], [96, 5.0, 5.6, 5.0, 0], [100, 4, 4.6, 4, 0]], _lilac())
		_plate(n, [[-1.5, 0.3], [0, 0.6], [1.5, 0.3], [0, -0.7]], 0.6, f.metal(Color(0.62, 0.05, 0.16), 0.3, 0, 0.3), Vector3(0, 86.6, 5.0), Basis.IDENTITY, 0.1, false)
		_turn(n, [[94.8, 7.2, 8, 7.4, 0], [98, 8.4, 9.2, 8.4, 0], [106, 8.0, 9, 7.6, 0], [113, 5.4, 6.4, 5, 0], [118, 2, 2.6, 2, 0], [120, 0.5, 0.5, 0.5, 0]], _gold())
		_taper(n, [Vector3(0, 114, 3), Vector3(0, 121, 4), Vector3(0, 128, 2), Vector3(0, 139, -3)], 3.0, 0.1, _gold(), 18, 0.9, 0.6)
		_plate(n, [[0, 5], [3.0, 0.4], [0, -5], [-3.0, 0.4]], 1.8, f.slot(1), Vector3(0, 102.4, 7.6), Basis(Vector3.RIGHT, -0.10), 1.0, false)
		for s: float in [-1.0, 1.0]: _plate(n, _both([[0, -2], [7.4, 4.4], [7.8, 1.4], [0, -7.0]], s), 1.3, _gold(), Vector3(0, 98.4, 7.6), Basis(Vector3.UP, s * 0.34), 0.4)


	func _build_arm(n: Node3D) -> void:
		_turn(n, [[-9.5, 3.8, 3.8, 3.8], [0, 4.0, 4.0, 4.0], [9.5, 3.4, 3.4, 3.4]], _gown())


	func _build_cuff(n: Node3D) -> void:
		_turn(n, [[-10, 3.4, 3.4, 3.4], [2, 5.2, 5.2, 5.2], [8, 7.4, 7.4, 7.4], [8.6, 6.4, 6.4, 6.4], [4, 3, 3, 3]], _gown())
		_hoop(n, Vector3(0, 8, 0), 7.2, 0.9, _gold())
		_turn(n, [[2, 2.2, 2.2, 2.2], [11, 1.9, 1.9, 1.9]], _lilac())


	func _build_palm(n: Node3D) -> void:
		_grab(n, _lilac(), 0.72, 9.4, 0.24, 0.30, f.metal(Color(0.36, 0.04, 0.20), 0.2, 0, 0.5))


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.76)
		var raise := smoothstep(0.38, 0.62, t)
		var drop := smoothstep(0.70, 0.84, t)
		var out := _stand(t, Vector3(0, 36, 6), 128.0, Basis(Vector3.RIGHT, -0.12 * raise * (1.0 - drop) + 0.10 * drop), 0.68, 1.80)
		for key: String in ["R", "L"]:
			var s := 1.0 if key == "R" else -1.0
			var wrist := Vector3(s * 24, 58, 22).lerp(Vector3(s * 22, 112, 12), raise).lerp(Vector3(s * 26, 66, 30), drop)
			_reach(key, Vector3(s * 11, 74, 0), wrist, Vector3(s, -0.8, -0.1), 20, 21, Vector3(s * 0.7, 0.9, 0.5).lerp(Vector3(-s * 0.2, 1, 0.1), raise).lerp(Vector3(s * 0.2, 0.2, 1), drop), Vector3(0, 0.5, 1).lerp(Vector3(-s * 0.4, 1, 0.4), raise).lerp(Vector3(0, -1, 0.2), drop))
		_eyes.set_shader_parameter("power", 1.1 + 1.2 * raise)
		_core.set_shader_parameter("power", 0.6 + 1.6 * raise * (1.0 - smoothstep(1.1, 1.4, t)))
		tune(_sky, {"t": now, "power": 0.95 * swell(t, 0.06, 0.30, 1.30, 1.64) * left})
		# Orbitas de los cuatro menores.
		var heart := _world(Vector3(0, 52, 0))
		var tilt := Basis(Vector3.RIGHT, 0.30) * Basis(Vector3.BACK, -0.18)
		for i in range(1, 5):
			var r: float = [0, 46, 58, 70, 82][i]
			var g: float = now * [0, 2.6, 2.0, 1.6, 1.25][i] + i * 2.1
			var on := land(t, 0.10 + 0.05 * i, 0.32 + 0.05 * i, 0.6) * (1.0 - smoothstep(1.24, 1.44, t)) * left
			_worlds[i].transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf([0, 4.6, 6.4, 5.2, 7.4][i] * on, 0.01)), heart + tilt * Vector3(cos(g) * r, 0, sin(g) * r) * S)
			_worlds[i].visible = on > 0.02
			tune(_worlds[i], {"t": now})
			_paths[i - 1].transform = Transform3D(tilt.scaled_local(Vector3(r / 30.0, 1, r / 30.0)), heart)
			Forge.dial(_paths[i - 1], 0.40 * minf(on, 1.0))
		# El mayor: nace entre las manos, crece en lo alto y cae.
		var grow := land(t, 0.34, 0.66, 0.4) * left
		var fall := pow(clampf((t - 0.72) / (HIT - 0.72), 0.0, 1.0), 2.0)
		var top := _world(Vector3(0, 146, 16))
		var place := _world(Vector3(0, 70, 30)).lerp(top, raise).lerp(_end + Vector3(0, 14, 0) * S, fall)
		var radius := lerpf(5.0, 21.0, raise) * grow * lerpf(1.0, 1.24, fall)
		var b := t - HIT
		var here := t < HIT + 0.02 and radius > 0.1
		_worlds[0].visible = here
		_worlds[0].transform = Transform3D((Basis(Vector3.BACK, 0.42) * Basis(Vector3.RIGHT, 0.3)).scaled_local(Vector3.ONE * maxf(radius, 0.01)), place)
		tune(_worlds[0], {"t": now * 2.4, "heat": fall})
		_belt.visible = here
		_belt.transform = Transform3D((Basis(Vector3.BACK, 0.42) * Basis(Vector3.RIGHT, 0.62)).scaled_local(Vector3.ONE * maxf(radius * 2.15, 0.01)), place)
		tune(_belt, {"power": minf(grow, 1.0)})
		for i in 2:
			stretch(_wake[i], place, place.lerp(top, 0.75))
			Forge.dial(_wake[i], [0.35, 0.7][i] * swell(t, 0.76, 0.84, HIT, HIT + 0.16) * left)
		# Choca: los anillos se abren en onda y saltan los pedazos.
		var u := clampf(b / 0.44, 0.0, 1.0)
		_shock.transform = Transform3D(Basis.from_scale(Vector3.ONE * lerpf(30.0, 118.0, 1.0 - pow(1.0 - u, 2.4))), _end + Vector3(0, 7, 0) * S)
		_shock.visible = b > 0.0 and u < 1.0
		tune(_shock, {"power": 1.2 * (1.0 - u) * _alive()})
		tune(_crack, {"age": maxf(b, 0.0), "open": clampf(b / 0.10, 0.0, 1.0) * (1.0 - smoothstep(0.45, 0.80, b)) * _alive() if _end.y <= 0.0 else 0.0})
		tune(_rocks, {"t": b})
		_boom(b, 0.40, 0.02)
