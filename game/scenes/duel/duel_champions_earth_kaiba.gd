extends RefCounted
## Campeones de Kaiba (Pen K34): guardian del bosque y coloso de runas.

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Body := preload("res://scenes/duel/duel_champions_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## El guardian del bosque: hunde las manos, sus raices corren bajo la mesa y brotan en una jaula que estruja la carta.
class Ent extends Body.Champion:
	const HIT := 0.84
	const ENDS := 2.15
	const BREAKS := 0.0
	const CRUSH := 0.26
	var _runs := []                    # lomos de raiz por el camino
	var _cage := []
	var _leaves: MultiMeshInstance3D
	var _petals: MultiMeshInstance3D
	var _dirt: MultiMeshInstance3D
	var _crack: MeshInstance3D
	var _veins := []
	var _prey: MeshInstance3D
	var _roll := 0.0


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.42, 1.0, 0.20)))
		_summon(dress, 1.0, Color(0.85, 1.0, 0.40), {}, Color(0.24, 0.30, 0.16))
		_lit = 1.3
		_body = _part(["ent"], _build_body)
		_give_arms("ent", _build_arm, _build_cuff, _build_palm)
		_portal(84.0, 0.30)
		for i in 7: _runs.append(_part(["ent run", i % 3], _build_run.bind(i % 3)))
		for i in 11: _cage.append(_part(["ent cage", i % 3], _build_cage.bind(i % 3)))
		_crack = _floor(Vector2(170, 170), Base.CRACKS, {"tone": tone})
		_dirt = _chunks(f.box(5.0, 4.0, 4.4, 1.0), 70, {"size": 0.8, "spin": 8.0, "deep": Color(0.07, 0.05, 0.03), "bright": Color(0.40, 0.30, 0.18)})
		var leaf := f.prism(PackedVector2Array([Vector2(0, -5), Vector2(2.6, -1), Vector2(2.0, 3), Vector2(0, 6), Vector2(-2.0, 3), Vector2(-2.6, -1)]), -0.15, 0.15, 0.05, true)
		_leaves = _swarm(leaf, 120, f.paint(CHUNKS, {"size": 1.0, "spin": 7.0, "deep": Color(0.05, 0.26, 0.05), "bright": Color(0.62, 1.0, 0.30)}), [Color.WHITE], [], null, _end + Vector3(0, 12, 0) * S)
		_petals = _swarm(leaf, 50, f.paint(CHUNKS, {"size": 0.8, "spin": 5.0, "deep": Color(0.05, 0.26, 0.05), "bright": Color(0.55, 0.9, 0.28)}), [Color.WHITE], [], null, spot(0, -20, 40))
		for i in 3: _veins.append(bolt(Vector3.ZERO, Vector3.UP, 5.0, 2.2, tone.lerp(Color.WHITE, 0.25)))


	func take(art: Texture2D, roll: float) -> void:
		_prey = f.card(art)
		_roll = roll
		tune(_prey, {"still": 1.0, "edge": tone})
		_slice(art, roll, [[0.3, 0.0], [1.2, 5.0], [2.2, -6.0]])


	func _bark() -> ShaderMaterial: return f.metal(Color(0.30, 0.17, 0.075), 0.62, 0.55, 0.25)
	func _dark_() -> ShaderMaterial: return f.metal(Color(0.13, 0.075, 0.035), 0.66, 0.5, 0.25)
	func _leaf_() -> ShaderMaterial: return f.metal(Color(0.06, 0.24, 0.04), 0.44, 0.10, 0.40)
	func _leaf_2() -> ShaderMaterial: return f.metal(Color(0.20, 0.42, 0.06), 0.42, 0.10, 0.40)


	func _tuft(n: Node3D, place: Vector3, turn: float, size: float, bright: bool) -> void:
		for k in 3:
			var a := turn + (k - 1) * 0.75
			_plate(n, [[0, -1.0 * size], [2.5 * size, 1.5 * size], [1.9 * size, 4.6 * size], [0, 7.6 * size], [-1.9 * size, 4.6 * size], [-2.5 * size, 1.5 * size]], 0.5, _leaf_2() if bright == (k == 1) else _leaf_(), place + Vector3(0, 0, k * 0.4), Basis(Vector3.BACK, a) * Basis(Vector3.RIGHT, 0.25 * (k - 1)), 0.3)


	## Rama con sus ramitas y hojas.
	func _branch(n: Node3D, p: Array, thick: float, leaves: int, seed_: int) -> void:
		_taper(n, p, thick, 0.4, _bark(), 20, 0.85)
		for k in leaves:
			var u := lerpf(0.30, 1.0, k / float(maxi(leaves - 1, 1)))
			var c := curve(p[0], p[1], p[2], p[3], u)
			var a := sin(seed_ * 3.1 + k * 2.3) * 1.5
			var out := c + Vector3(-sin(a) * 6, 5.0 * cos(a) + 2, 1.5)
			_taper(n, [c, c.lerp(out, 0.4), c.lerp(out, 0.8), out], thick * 0.36 * (1.2 - u), 0.2, _dark_(), 6)
			_tuft(n, out, a, 1.0 + 0.35 * sin(k * 1.7 + seed_), k % 2 == 0)


	func _build_body(n: Node3D) -> void:
		_turn(n, [[-22, 17, 12, 12], [-10, 12.4, 9, 9], [4, 11.2, 8, 8.6], [18, 13.6, 8.6, 9.6], [32, 18.4, 9.4, 11.4], [42, 19.4, 9.4, 11.6], [50, 15, 8, 8.4], [57, 10.4, 7.4, 7.2], [66, 10.6, 8, 7.8], [76, 9.6, 7.4, 6.8], [84, 6.4, 5.4, 5]], _dark_())
		# Cordones de corteza que suben enroscados.
		for k in 15:
			var a := lerpf(-1.45, 1.45, k / 14.0)
			var w := 0.22 * sin(k * 2.4)
			var p := [Vector3(sin(a) * 22, -20, cos(a) * 14), Vector3(sin(a + w) * 9.6, 2, cos(a + w) * 9.6), Vector3(sin(a + w) * 13.6, 24, cos(a + w) * 11.4), Vector3(sin(a) * 20.4, 47 - 5 * absf(a) * 0.4, cos(a) * 11.0)]
			_taper(n, p, 2.7 + 0.8 * sin(k * 5.1), 1.9, _bark(), 22)
		for k in 9:
			var a := lerpf(-1.2, 1.2, k / 8.0)
			_taper(n, [Vector3(sin(a) * 15, 46, cos(a) * 9), Vector3(sin(a) * 8.6, 55, cos(a) * 7.4), Vector3(sin(a) * 10.8, 66, cos(a) * 8.0), Vector3(sin(a) * 8.4, 82 + 2 * sin(k * 3.0), cos(a) * 5.8)], 2.2, 1.5, _bark(), 20)
		for k in 11:
			var a := lerpf(-1.75, 1.75, k / 10.0)
			var l := 30.0 + 7.0 * sin(k * 2.7)
			_taper(n, [Vector3(sin(a) * 13, -6, cos(a) * 9), Vector3(sin(a) * 17, -15, cos(a) * 14 + 5), Vector3(sin(a) * (l * 0.8), -20 - 5 * cos(a), 18 + 4 * cos(a)), Vector3(sin(a) * (l + 7), -25 - 11 * cos(a) + 4 * sin(k * 1.9), 17 + 6 * cos(a))], 3.6, 0.3, _bark() if k % 2 == 0 else _dark_(), 20, 0.85)
		# El corazon, tras las costillas de rama.
		_blob(n, Vector3(0, 32, 9.6), Vector3(5.6, 7.4, 3.6), f.slot(1), Basis.IDENTITY, false)
		for s: float in [-1.0, 1.0]:
			for k in 3: _taper(n, [Vector3(s * 9, 41 - k * 6.4, 11), Vector3(s * 5, 39 - k * 6, 14.6), Vector3(s * 1.4, 36 - k * 5.4, 14.6), Vector3(-s * 1.4, 33.6 - k * 5, 13.6)], 1.5, 0.5, _bark(), 14)
			# Ceño de corteza, ojos hundidos, barba de raiz.
			_blob(n, Vector3(s * 4.0, 71.0, 7.4), Vector3(2.7, 1.7, 1.4), _dark_())
			_blob(n, Vector3(s * 4.0, 70.8, 8.4), Vector3(1.9, 0.95, 0.8), f.slot(0), Basis(Vector3.BACK, s * 0.30), false)
			_taper(n, [Vector3(s * 0.8, 71.6, 9.0), Vector3(s * 4, 73.8, 9.8), Vector3(s * 7.4, 75.6, 8.0), Vector3(s * 12, 80, 5)], 2.0, 0.5, _bark(), 12)
			for k in 4: _taper(n, [Vector3(s * (1.2 + k * 1.7), 64.6 + k * 0.5, 8.6 - k * 0.5), Vector3(s * (2 + k * 2.2), 58, 11 - k * 0.6), Vector3(s * (1 + k * 2.2), 50, 13 - k * 0.6), Vector3(s * (2.4 + k * 2.6), 41 + k * 2.4, 14.6 - k)], 1.7, 0.15, _bark(), 16)
			# Cornamenta con hojas.
			_branch(n, [Vector3(s * 4, 82, 0), Vector3(s * 10, 96, 1), Vector3(s * 24, 100, 1), Vector3(s * 34, 118, -3)], 3.4, 7, 1)
			_branch(n, [Vector3(s * 14, 96, 1), Vector3(s * 28, 96, 2), Vector3(s * 38, 94, 2), Vector3(s * 47, 101, 0)], 2.2, 6, 4)
			_branch(n, [Vector3(s * 2, 84, -1), Vector3(s * 4, 98, -1), Vector3(s * 10, 110, -2), Vector3(s * 11, 126, -5)], 2.8, 6, 7)
			# Hombros con musgo y ramas.
			_blob(n, Vector3(s * 19, 45, 1), Vector3(9.4, 7.4, 8.4), _bark())
			for k in 7: _tuft(n, Vector3(s * (12 + k * 2.6), 51.6 - absf(k - 2) * 1.4, 5.0 - 0.4 * k), -s * (0.1 + k * 0.24), 0.95, k % 2 == 1)
			_branch(n, [Vector3(s * 20, 49, -1), Vector3(s * 28, 58, -1), Vector3(s * 34, 60, -1), Vector3(s * 42, 68, -3)], 2.6, 4, 11)
		_taper(n, [Vector3(0, 74, 8.0), Vector3(0, 71, 10), Vector3(0, 68, 10.6), Vector3(0, 66, 8.4)], 1.1, 1.7, _bark(), 8)
		_plate(n, [[-3.6, 0.8], [0, 0.1], [3.6, 0.8], [2.4, -1.6], [0, -2.4], [-2.4, -1.6]], 0.7, f.slot(1), Vector3(0, 63.6, 8.0), Basis.IDENTITY, 0.1, false)
		_build_back(_rear(n))
		for k in 5: _branch(n, [Vector3((k - 2) * 2.0, 83, 1), Vector3((k - 2) * 3.4, 92, 3), Vector3((k - 2) * 5, 98, 3), Vector3((k - 2) * 7, 106 - absf(k - 2) * 2, 1)], 1.7, 3, k + 13)


	## Lomo de cordones, un nudo hueco con la savia dentro, setas de repisa y musgo.
	func _build_back(n: Node3D) -> void:
		for k in 15:
			var a := lerpf(-1.45, 1.45, k / 14.0)
			var w := 0.24 * sin(k * 2.9 + 1.0)
			var open_ := 5.0 * exp(-absf(k - 7) * 0.9) * (1.0 if k >= 7 else -1.0)
			_taper(n, [Vector3(sin(a) * 22, -20, cos(a) * 13), Vector3(sin(a + w) * 9.8, 2, cos(a + w) * 8.8), Vector3(sin(a + w) * 13.8 + open_, 26, cos(a + w) * 9.6), Vector3(sin(a) * 20.4, 48 - 2 * absf(a), cos(a) * 9.4)], 2.8 + 0.8 * sin(k * 4.3), 1.9, _bark(), 22)
		for k in 11:
			var a := lerpf(-1.3, 1.3, k / 10.0)
			_taper(n, [Vector3(sin(a) * 16, 46, cos(a) * 9), Vector3(sin(a) * 9, 55, cos(a) * 7.6), Vector3(sin(a) * 11, 66, cos(a) * 8.2), Vector3(sin(a) * 8.6, 83 + 2 * sin(k * 3.7), cos(a) * 6.4)], 2.3, 1.4, _bark() if k % 3 != 1 else _dark_(), 20)
		_blob(n, Vector3(0, 27, 9.0), Vector3(4.6, 6.4, 2.6), f.slot(1), Basis.IDENTITY, false)
		for k in 2: _hoop(n, Vector3(0, 27, 10.0 + 0.8 * k), 7.2 - 1.4 * k, 2.0 - 0.6 * k, _bark() if k == 0 else _dark_(), Basis.from_scale(Vector3(0.86, 1.25, 1.0)) * Basis(Vector3.RIGHT, PI / 2))
		_wire(n, [Vector3(0.6, 35, 12.0), Vector3(-1.4, 41, 11.8), Vector3(1.0, 48, 11.0), Vector3(-0.8, 56, 9.8), Vector3(0.8, 66, 10.4), Vector3(0, 76, 9.0)], 0.7, f.slot(1))
		for s: float in [-1.0, 1.0]:
			_wire(n, [Vector3(s * 0.4, 44, 11.8), Vector3(s * 5, 47, 11.6), Vector3(s * 10, 46, 10.6), Vector3(s * 15, 49, 8.4)], 0.55, f.slot(1))
			_wire(n, [Vector3(s * 4, 21, 11.2), Vector3(s * 7, 13, 10.4), Vector3(s * 6, 4, 10.0), Vector3(s * 10, -6, 10.6)], 0.55, f.slot(1))
			for k in 5: _tuft(n, Vector3(s * (5 + k * 3.4), 49.6 - 0.5 * k, 9.4 - 0.7 * k), -s * (0.2 + k * 0.22), 0.9, k % 2 == 0)
		var cap := f.metal(Color(0.58, 0.24, 0.07), 0.5, 0.1, 0.35)
		for q: Array in [[-9.0, 38.0, 4.6], [-12.0, 33.4, 3.6], [-9.4, 29.6, 2.8], [10.0, 20.0, 4.2], [7.6, 15.6, 3.2], [11.0, 41.0, 3.0]]:
			var z := 11.6 - absf(q[0]) * 0.20
			_blob(n, Vector3(q[0], q[1], z), Vector3(q[2], q[2] * 0.34, q[2] * 0.95), cap)
			_blob(n, Vector3(q[0], q[1] - q[2] * 0.22, z), Vector3(q[2] * 0.86, q[2] * 0.2, q[2] * 0.82), f.slot(0), Basis.IDENTITY, false)


	func _build_arm(n: Node3D) -> void:
		_turn(n, [[-12, 5.4, 5.4, 5.4], [0, 5.6, 5.4, 5.6], [12, 4.4, 4.4, 4.4]], _dark_())
		for k in 7:
			var g := k * TAU / 7
			_taper(n, [Vector3(cos(g) * 5.4, -13, sin(g) * 5.4), Vector3(cos(g + 0.7) * 6, -4, sin(g + 0.7) * 6), Vector3(cos(g + 1.4) * 5.6, 5, sin(g + 1.4) * 5.6), Vector3(cos(g + 2.0) * 4.2, 13, sin(g + 2.0) * 4.2)], 1.9, 1.4, _bark(), 14)


	func _build_cuff(n: Node3D) -> void:
		_turn(n, [[-13, 4.6, 4.6, 4.6], [-3, 5.2, 5.2, 5.2], [12, 4.0, 4.0, 4.0]], _dark_())
		for k in 6:
			var g := k * TAU / 6
			_taper(n, [Vector3(cos(g) * 4.4, -13, sin(g) * 4.4), Vector3(cos(g - 0.7) * 5.8, -4, sin(g - 0.7) * 5.8), Vector3(cos(g - 1.4) * 5.0, 6, sin(g - 1.4) * 5.0), Vector3(cos(g - 1.8) * 5.6, 15, sin(g - 1.8) * 5.6)], 1.9, 0.9, _bark(), 14)
		for k in 3: _tuft(n, Vector3((k - 1) * 3, -8 + k * 4, 5), (k - 1) * 0.8, 0.8, k == 1)


	func _build_palm(n: Node3D) -> void:
		_grab(n, _bark(), 1.35, 13.0, 0.36, 0.45)


	## Lomo de raiz que asoma: arco a lo largo de Z.
	func _build_run(n: Node3D, kind: int) -> void:
		for k in 3:
			var x := (k - 1) * 4.6 + kind
			_taper(n, [Vector3(x, -8, -15), Vector3(x * 0.4, 13 + 3 * kind, -8), Vector3(x * 1.4, 14 + 2 * k, 6), Vector3(x * 0.8, -8, 17)], 3.8 - 0.6 * absf(k - 1), 2.6, _bark(), 18)
		_taper(n, [Vector3(2, 4, 0), Vector3(6, 10, 2), Vector3(10, 13, 4), Vector3(13, 19, 6)], 1.5, 0.1, _dark_(), 10)
		_tuft(n, Vector3(3, 11, 2), 0.5, 0.8, true)


	## Raiz de la jaula: nace en el origen, sube y se cierra hacia -Z.
	func _build_cage(n: Node3D, kind: int) -> void:
		_taper(n, [Vector3(0, -12, 4), Vector3((kind - 1) * 6, 22, 14), Vector3((kind - 1) * -5, 50, 8), Vector3((kind - 1) * 9, 70 + 5 * kind, -20)], 4.4, 0.3, _bark(), 26, 0.85)
		_taper(n, [Vector3(2, -10, 2), Vector3((kind - 1) * -8, 16, 12), Vector3((kind - 1) * 8, 36, 12), Vector3((kind - 1) * -6, 58, -8)], 2.6, 0.3, _dark_(), 22, 0.85)
		for k in 5:
			var c := curve(Vector3(0, -12, 4), Vector3((kind - 1) * 6, 22, 14), Vector3((kind - 1) * -5, 50, 8), Vector3((kind - 1) * 9, 70 + 5 * kind, -20), 0.30 + k * 0.14)
			_taper(n, [c, c + Vector3((k % 2) * 6 - 3, 3, 2), c + Vector3((k % 2) * 12 - 6, 5, 3), c + Vector3((k % 2) * 16 - 8, 10, 3)], 1.4, 0.05, _bark(), 8)
			if k % 2 == kind % 2: _tuft(n, c + Vector3(0, 2, 3), (k - 2) * 0.6, 1.0, k > 2)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.76)
		var raise := smoothstep(0.30, 0.48, t)
		var plunge := land(t, 0.52, 0.64, 0.3) * (1.0 - smoothstep(1.32, 1.52, t))
		var clench := smoothstep(HIT + 0.06, HIT + CRUSH, t)
		_stand(t, Vector3(0, 18, 4), 128.0, Basis(Vector3.RIGHT, 0.18 * plunge) * Basis(Vector3.BACK, -_m * 0.05 * plunge), 0.70, 1.82)
		for key: String in ["R", "L"]:
			var s := _m if key == "R" else -_m
			var low := Vector3(s * 33, 22, 12)
			var high := Vector3(s * 44, 66, 16)
			var down := Vector3(s * 34, 4, 22)
			_reach(key, Vector3(s * 20, 44, 1), low.lerp(high, raise).lerp(down, plunge), Vector3(s, 0.1, -0.2).lerp(Vector3(s, 0.8, 0.2), plunge), 25, 28, Vector3(s * 0.3, 1, 0.2).lerp(Vector3(s * 0.1, -1, 0.15), plunge), Vector3(0, 0.1, 1))
		_core.set_shader_parameter("power", 0.7 + 0.25 * sin(now * 5.0) + 1.2 * maxf(raise * (1.0 - smoothstep(1.2, 1.5, t)), 0.0))
		_eyes.set_shader_parameter("power", 1.5 + 0.8 * plunge)
		# Los lomos asoman uno tras otro hacia la carta y se vuelven a hundir.
		for i in _runs.size():
			var u := (i + 1.0) / (_runs.size() + 0.6)
			var e := t - (0.60 + 0.20 * u)
			var up := land(e, 0.0, 0.08, 0.6) * (1.0 - smoothstep(1.20 + 0.04 * i, 1.40 + 0.04 * i, t)) * left
			_runs[i].visible = up > 0.02 and _end.y <= 0.0
			_runs[i].transform = Transform3D(_ahead() * Basis(Vector3.UP, 0.35 * sin(i * 2.6)).scaled(Vector3(0.9, maxf(up, 0.01), 1.0)), _path(u, -16.0 * (1.0 - up), 5.0 * sin(i * 2.1)))
		var goal_ := _end / S
		for i in 3:
			var hand: Vector3 = _body.transform * (_limbs["handR"] as Node3D).position / S
			tune(_veins[i], {"a": Vector3(hand.x, 3, hand.z), "b": Vector3(goal_.x + (i - 1) * 16, 3, goal_.z), "t": now + i, "power": 0.6 * swell(t, 0.62, 0.68, HIT, 1.0) * left})
		# La jaula: brota alrededor, se cierra y estruja.
		var b := t - HIT
		for i in _cage.size():
			var g := i * TAU / _cage.size() + 0.3
			var grow := land(b, -0.05 + 0.008 * (i * 5 % 11), 0.11 + 0.008 * (i * 5 % 11), 0.6) * (1.0 - smoothstep(1.36, 1.60, t))
			var out := Vector3(cos(g), 0, sin(g))
			var in_ := 0.10 + 0.42 * clench - 0.55 * swell(b, CRUSH, CRUSH + 0.05, CRUSH + 0.20, CRUSH + 0.5)
			_cage[i].visible = grow > 0.02 and _alive() > 0.02
			_cage[i].transform = Transform3D(look(out) * Basis(Vector3.RIGHT, -in_) * Basis(Vector3.UP, 0.5 * clench) * Basis.from_scale(Vector3(0.95, maxf(grow, 0.01), 0.95)), _end + Vector3(out.x * 32, 0, out.z * 40) * S * lerpf(1.0, 0.78, clench))
		if _prey != null:
			var ride := land(t, HIT, HIT + 0.14, 0.4)
			_prey.visible = struck and b < CRUSH and not held
			_prey.transform = Transform3D(Basis(Vector3.RIGHT, 0.35 * ride) * Basis(Vector3.BACK, 0.10 * sin(b * 50.0) * clench) * Basis(Vector3.UP, -_roll + 0.3 * ride) * Basis.from_scale(Vector3(lerpf(1.0, 0.72, clench), 1, lerpf(1.0, 0.84, clench))), Forge.place(_ground.x, _ground.y, 3 + 30 * ride))
			tune(_prey, {"dim": 0.95 - 0.25 * clench})
		tune(_crack, {"age": maxf(b, 0.0), "open": clampf(b / 0.10, 0.0, 1.0) * (1.0 - smoothstep(0.60, 0.9, b)) * _alive() if _end.y <= 0.0 else 0.0})
		tune(_dirt, {"t": b + 0.03})
		tune(_leaves, {"t": b - CRUSH})
		tune(_petals, {"t": t - 0.24})
		_boom(b - CRUSH, 0.24, 99.0)
		tune(_smoke, {"t": b})
		if not _parts.is_empty():
			_scatter(b - CRUSH if struck else -1.0, 58.0, 24.0)
			for part: Array in _parts: (part[0] as Node3D).position.y += 30 * S * (1.0 - smoothstep(CRUSH, CRUSH + 0.55, b))


## El coloso: bloques que flotan unidos por runas; sus manos sueltas vuelan a los lados de la carta y dan una palmada.
class Colossus extends Body.Champion:
	const HIT := 0.84
	const ENDS := 2.05
	const BREAKS := 0.0
	const CLAY := "shader_type spatial;\nrender_mode cull_back;" + Forge.NOISE + """
uniform vec3 tint : source_color = vec3(0.42, 0.36, 0.29);
varying vec3 p;
varying vec3 w;
void vertex() { p = VERTEX * 100.0; w = abs(NORMAL); }
float rock(vec2 q) { return noise(q * 0.16) * 0.5 + noise(q * 0.47 + 7.0) * 0.3 + noise(q * 1.4 + 3.0) * 0.2; }
void fragment() {
	vec3 k = pow(w, vec3(4.0)); k /= (k.x + k.y + k.z);
	float n = rock(p.zy + 11.0) * k.x + rock(p.xz + 23.0) * k.y + rock(p.xy) * k.z;
	float vein = smoothstep(0.035, 0.0, abs(n - 0.47)) * 0.75;
	vec3 c = tint * (0.45 + 1.0 * n) * (1.0 - 0.6 * vein);
	c = mix(c, vec3(0.20, 0.24, 0.13), smoothstep(0.62, 0.78, n) * 0.35 * w.y);
	ALBEDO = c;
	ROUGHNESS = 0.88;
	SPECULAR = 0.25;
}
"""
	var _hands := []
	var _bits := []
	var _head_: Node3D
	var _links := []
	var _rocks: MultiMeshInstance3D
	var _grit: MultiMeshInstance3D
	var _crack: MeshInstance3D
	var _prey: MeshInstance3D
	var _flash := []
	var _roll := 0.0


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.70, 0.18)))
		_summon(dress, 1.0, Color(1.0, 0.82, 0.32), {"reach": 160.0}, Color(0.42, 0.36, 0.28))
		_lit = 1.25
		_body = _part(["colossus"], _build_body)
		_head_ = _part(["colossus head"], _build_head, _body)
		for s: float in [-1.0, 1.0]:
			_bits.append([_part(["colossus shoulder", s], _build_shoulder.bind(s), _body), s, Vector3(s * 33, 62, 0), 0.0])
			_bits.append([_part(["colossus arm", s], _build_block, _body), s, Vector3(s * 41, 40, 3), 1.3])
			_hands.append([_part(["colossus hand", s], _build_hand_.bind(s)), s])
			_links.append(bolt(Vector3.ZERO, Vector3.UP, 3.0, 1.4, tone.lerp(Color.WHITE, 0.3)))
			_links.append(bolt(Vector3.ZERO, Vector3.UP, 3.0, 1.4, tone.lerp(Color.WHITE, 0.3)))
		_rocks = _chunks(f.box(6.4, 5.4, 5.4, 1.4), 90, {"size": 1.15, "spin": 8.0, "deep": Color(0.13, 0.11, 0.09), "bright": Color(0.62, 0.54, 0.44)})
		_grit = _swarm(f.box(5.0, 4.0, 4.4, 1.0), 40, f.paint(CHUNKS, {"size": 0.7, "spin": 8.0, "deep": Color(0.13, 0.11, 0.09), "bright": Color(0.62, 0.54, 0.44)}), [Color.WHITE], [], null, spot(0, 10, 4))
		_crack = _floor(Vector2(210, 210), Base.CRACKS, {"tone": tone})
		for i in 2: _flash.append(f.add(f.ring(24, 1.6), f.ray_paint(tone.lerp(Color.WHITE, 0.4)), Transform3D.IDENTITY, null, false))


	func take(art: Texture2D, roll: float) -> void:
		_prey = f.card(art)
		_roll = roll
		tune(_prey, {"still": 1.0, "edge": tone})
		_slice(art, roll, [[0.0, 0.0], [0.8, 9.0], [2.3, -9.0], [1.57, 2.0]])


	func _rock_(shade_ := 1.0) -> ShaderMaterial: return f._shared(["k34 clay", shade_], CLAY, {"tint": Color(0.27 * shade_, 0.225 * shade_, 0.185 * shade_)})
	func _iron() -> ShaderMaterial: return f.metal(Color(0.60, 0.40, 0.16), 0.36, 0.5, 0.85)


	## Bloque tallado, con aristas matadas.
	func _slab(n: Node3D, points: Array, thick: float, place: Vector3, tilt := Basis.IDENTITY, shade_ := 1.0, bevel := 2.0) -> void:
		_plate(n, points, thick, _rock_(shade_), place, tilt, bevel)


	func _rune(n: Node3D, place: Vector3, size: float, kind: int, tilt := Basis.IDENTITY) -> void:
		var strokes: Array = [[[-3, 5, -3, -2], [3, 5, 3, -2], [-3, -2, 0, -5], [3, -2, 0, -5], [0, 4, 0, 0]], [[0, 5, 0, -5], [-3, 2, 0, 5], [3, 2, 0, 5], [-3, -2, 3, -2]], [[-3, 1, 0, 5], [3, 1, 0, 5], [-3, 1, -3, -4], [3, 1, 3, -4], [-1.2, -1.5, 1.2, -1.5]]][kind % 3]
		for q: Array in strokes:
			var a := Vector2(q[0], q[1]) * size
			var b := Vector2(q[2], q[3]) * size
			var d := (b - a).normalized().orthogonal() * 0.55 * size
			_plate(n, [[a.x - d.x, a.y - d.y], [a.x + d.x, a.y + d.y], [b.x + d.x, b.y + d.y], [b.x - d.x, b.y - d.y]], 0.8, f.slot(0), place, tilt, 0.05, false)


	func _build_body(n: Node3D) -> void:
		# Pecho en cuña, abdomen de dos losas y cadera.
		_slab(n, [[-28, 26], [-12, 31], [12, 31], [28, 26], [31, 8], [19, -10], [-19, -10], [-31, 8]], 22, Vector3(0, 46, -11), Basis.IDENTITY, 1.0, 4.0)
		for s: float in [-1.0, 1.0]:
			_slab(n, _both([[2, 11], [22, 9], [25, -2], [15, -12], [2, -9]], s), 6, Vector3(0, 60, 9.4), Basis(Vector3.UP, s * 0.12) * Basis(Vector3.RIGHT, -0.10), 1.18, 2.0)
			_slab(n, _both([[4, 8], [16, 6], [18, -4], [10, -9], [4, -6]], s), 18, Vector3(s * 5, -2, -8), Basis.IDENTITY, 0.9, 2.6)
			_rune(n, Vector3(s * 14, 59.6, 15.4), 1.05, 0 if s > 0 else 1, Basis(Vector3.UP, s * 0.12) * Basis(Vector3.RIGHT, -0.10))
		_slab(n, [[-15, 6], [15, 6], [13, -5], [0, -8], [-13, -5]], 18, Vector3(0, 26, -8), Basis.IDENTITY, 0.92, 2.4)
		_slab(n, [[-13, 5], [13, 5], [11, -5], [-11, -5]], 16, Vector3(0, 12, -7), Basis.IDENTITY, 1.05, 2.2)
		_rune(n, Vector3(0, 25.4, 10.2), 0.9, 2)
		# Nucleo octogonal con marco de bronce.
		var frame_ := Forge.ngon(8.4, 8, 0.39)
		f.add(f.frame(frame_, Forge.ngon(5.6, 8, 0.39), 0, 4.2, 1.0), _iron(), Transform3D(FACED, Vector3(0, 47.5, 12.4) * S), n)
		f.add(f.prism(Forge.ngon(5.6, 8, 0.39), 0, 1.8, 0.5, true), f.slot(1), Transform3D(FACED, Vector3(0, 47.5, 12.4) * S), n, false)
		_wire(n, [Vector3(0, 41.6, 12), Vector3(0, 36, 11.6), Vector3(0, 32, 10.6)], 0.7, f.slot(1))
		for s: float in [-1.0, 1.0]: _wire(n, [Vector3(s * 6, 51, 13), Vector3(s * 12, 54, 16.0), Vector3(s * 20, 52, 13), Vector3(s * 26, 56, 11.6)], 0.7, f.slot(1))


		# Espalda: dos losas talladas, sello de bronce con su runa y una columna de piedras.
		var back := _rear(n)
		for s: float in [-1.0, 1.0]:
			_slab(back, _both([[5, 12], [21, 10], [26, -1], [16, -15], [6, -11]], s), 6, Vector3(0, 60, 9.0), Basis(Vector3.UP, s * 0.12) * Basis(Vector3.RIGHT, -0.08), 1.18, 2.0)
			_rune(back, Vector3(s * 17, 59, 13.4), 1.15, 1 if s > 0 else 2, Basis(Vector3.UP, s * 0.12) * Basis(Vector3.RIGHT, -0.08))
			_slab(back, _both([[5, 5], [14, 4], [12, -5], [5, -5]], s), 4, Vector3(0, 26, 7.4), Basis(Vector3.UP, s * 0.10), 1.12, 1.4)
			_wire(back, [Vector3(s * 9, 62, 13.6), Vector3(s * 13, 68, 14.4), Vector3(s * 21, 68, 12.6), Vector3(s * 27, 62, 11.2)], 0.6, f.slot(1))
			_wire(back, [Vector3(s * 7, 50, 14.0), Vector3(s * 13, 46, 13.6), Vector3(s * 18, 48, 12.6)], 0.6, f.slot(1))
		f.add(f.frame(Forge.ngon(11.0, 8, 0.39), Forge.ngon(8.2, 8, 0.39), 0, 4.6, 1.0), _iron(), Transform3D(FACED, Vector3(0, 58, 13.0) * S), back)
		_slab(back, [[-7.4, 3], [-3, 7.4], [3, 7.4], [7.4, 3], [7.4, -3], [3, -7.4], [-3, -7.4], [-7.4, -3]], 3, Vector3(0, 58, 12.6), Basis.IDENTITY, 0.8, 0.6)
		_rune(back, Vector3(0, 58, 15.8), 1.05, 0)
		for k in 5:
			var y := 41.0 - k * 8.4
			_slab(back, [[-4.6, 3.6], [4.6, 3.6], [3.4, -3.6], [-3.4, -3.6]], 6, Vector3(0, y, 9.4 - 0.5 * k), Basis.IDENTITY, 1.0 + 0.14 * (k % 2), 1.4)
			_plate(back, [[-2.2, 0.6], [2.2, 0.6], [1.6, -0.6], [-1.6, -0.6]], 0.8, f.slot(0), Vector3(0, y, 15.4 - 0.5 * k), Basis.IDENTITY, 0.05, false)


	func _build_head(n: Node3D) -> void:
		var back := _rear(n)
		_slab(back, [[-6, 13], [6, 13], [7, 1], [4, -7], [-4, -7], [-7, 1]], 3, Vector3(0, 0, 7.4), Basis.IDENTITY, 1.15, 1.2)
		_plate(back, [[-0.7, 9], [0.7, 9], [0.7, -4], [-0.7, -4]], 0.8, f.slot(0), Vector3(0, 1, 10.4), Basis.IDENTITY, 0.05, false)
		_slab(n, [[-10, 8], [-6, 17], [6, 17], [10, 8], [9, -5], [4, -9], [-4, -9], [-9, -5]], 17, Vector3(0, 0, -8), Basis.IDENTITY, 1.05, 2.4)
		_slab(n, [[-11, 4], [0, 7], [11, 4], [10, 0], [0, 2], [-10, 0]], 5, Vector3(0, 5, 7), Basis(Vector3.RIGHT, -0.2), 0.8, 1.2)
		_plate(n, [[-7.6, 1.5], [-1.0, 0.3], [1.0, 0.3], [7.6, 1.5], [6.8, -1.2], [1.0, -1.7], [0.9, -7], [-0.9, -7], [-1.0, -1.7], [-6.8, -1.2]], 1.0, f.slot(0), Vector3(0, 3.6, 8.8), Basis.IDENTITY, 0.1, false)
		for s: float in [-1.0, 1.0]:
			_slab(n, _both([[0, 14], [3, 12], [3.4, -7], [0, -10]], s), 13, Vector3(s * 9, 1, -7), Basis(Vector3.BACK, -s * 0.10), 0.85, 1.4)
			_slab(n, _both([[1.6, 0], [8, 2], [6.4, -7], [1.6, -8]], s), 3.4, Vector3(0, -1.4, 7.4), Basis.IDENTITY, 1.15, 1.0)
		_slab(n, [[-3, 10], [3, 10], [2, -4], [-2, -4]], 3, Vector3(0, 9, 7.6), Basis(Vector3.RIGHT, -0.2), 1.2, 0.9)


	func _build_shoulder(n: Node3D, s: float) -> void:
		_slab(n, _both([[-13, 6], [-6, 14], [8, 12], [15, 3], [12, -10], [-8, -11]], s), 24, Vector3(0, 0, -12), Basis.IDENTITY, 1.0, 4.0)
		_slab(n, _both([[-9, 8], [6, 9], [11, 1], [7, -7], [-7, -6]], s), 4.4, Vector3(0, 0, 10), Basis.IDENTITY, 1.18, 1.5)
		_rune(n, Vector3(s * 0.6, 1, 14.6), 1.05, 2 if s > 0 else 0)
		_slab(_rear(n), _both([[-9, 7], [6, 8], [10, 0], [6, -7], [-7, -6]], -s), 4, Vector3(0, 0, 10.4), Basis.IDENTITY, 1.18, 1.5)
		_rune(_rear(n), Vector3(0, 1, 14.6), 1.0, 1)
		for k in 3: _slab(n, _both([[-3.6, 0], [3.6, 0], [2, 8 - k], [-1.2, 10 - k]], s), 6, Vector3(s * (-4 + k * 6), 11 - k * 2.4, -6 + k), Basis(Vector3.BACK, -s * (0.05 + 0.24 * k)), 0.86, 1.2)


	func _build_block(n: Node3D) -> void:
		_slab(n, [[-8, 8], [7, 9], [9, -2], [6, -9], [-7, -8], [-9, 1]], 16, Vector3(0, 0, -8), Basis.IDENTITY, 0.95, 3.0)
		_plate(n, [[-6, 1], [6, 1], [6, -1], [-6, -1]], 0.8, f.slot(0), Vector3(0, 0, 7.8), Basis.IDENTITY, 0.05, false)


	## Mano enorme: los dedos a +Y, la palma a +Z.
	func _build_hand_(n: Node3D, s: float) -> void:
		_slab(n, [[-11, 9], [11, 9], [12.4, -4], [8, -13], [-8, -13], [-12.4, -4]], 9, Vector3(0, 0, -5), Basis.IDENTITY, 1.0, 2.4)
		f.add(f.frame(Forge.ngon(7.0, 8, 0.39), Forge.ngon(4.8, 8, 0.39), 0, 1.6, 0.4), _iron(), Transform3D(FACED, Vector3(0, -2, 3.6) * S), n)
		f.add(f.prism(Forge.ngon(4.8, 8, 0.39), 0, 0.8, 0.2, true), f.slot(1), Transform3D(FACED, Vector3(0, -2, 3.8) * S), n, false)
		for k in 4:
			var x := (k - 1.5) * 5.9
			var l := [8.0, 9.4, 9.0, 7.4][k] as float
			_slab(n, [[-2.6, 0], [-2.6, l], [2.6, l], [2.6, 0]], 6.4, Vector3(x, 10.4, -3.4), Basis(Vector3.BACK, -(k - 1.5) * 0.05), 1.12, 1.0)
			_slab(n, [[-2.4, 0], [-2.0, l * 0.9], [2.0, l * 0.9], [2.4, 0]], 5.6, Vector3(x + (k - 1.5) * 0.5, 11.4 + l, -3.0), Basis(Vector3.BACK, -(k - 1.5) * 0.07) * Basis(Vector3.RIGHT, 0.22), 0.95, 1.0)
		_slab(n, _both([[-2.8, 0], [-2.8, 9], [2.8, 9], [2.8, 0]], s), 6.4, Vector3(s * 11.6, -3, -2.6), Basis(Vector3.BACK, -s * 0.75), 1.1, 1.0)
		_slab(n, _both([[-2.4, 0], [-2.0, 8], [2.0, 8], [2.4, 0]], s), 5.6, Vector3(s * 18.4, 4, -2.0), Basis(Vector3.BACK, -s * 0.35), 0.95, 1.0)
		_rune(n, Vector3(0, -2, -5.4), 1.2, 1, Basis(Vector3.UP, PI))
		_slab(n, [[-8, 4], [8, 4], [6.6, -5], [-6.6, -5]], 11, Vector3(0, -19, -6), Basis.IDENTITY, 0.85, 2.0)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		_round(t, 1.72)
		var out := _stand(t, Vector3(0, 14, 10), 116.0, Basis(Vector3.BACK, 0.0), 0.64, 1.80)
		var b := t - HIT
		var join := land(t, 0.10, 0.40, 0.5)
		var charge := smoothstep(0.36, 0.56, t)
		for i in _bits.size():
			var q: Array = _bits[i]
			var bob := Vector3(0, 1.4 * sin(now * 2.6 + q[3] + i), 0)
			(q[0] as Node3D).transform = Transform3D(Basis(Vector3.BACK, q[1] * 0.05 * sin(now * 2.0 + i)), ((q[2] as Vector3) * Vector3(lerpf(1.7, 1.0, join), 1, 1) + Vector3(0, -26 * (1.0 - join), 0) + bob + Vector3(q[1] * 3, 6, 0) * charge * (1.0 - smoothstep(1.2, 1.4, t))) * S)
		_head_.transform = Transform3D(Basis(Vector3.UP, 0.10 * sin(now * 1.7)), Vector3(0, 90 + 1.2 * sin(now * 2.6) - 18 * (1.0 - join), 1) * S)
		_core.set_shader_parameter("power", 0.6 + 1.3 * charge * (1.0 - smoothstep(1.0, 1.4, t)))
		# Las manos: junto al cuerpo, a los lados de la carta y palmada.
		var go := smoothstep(0.50, 0.70, t) * (1.0 - smoothstep(1.24, 1.52, t))
		var part_ := swell(t, 0.62, 0.76, 0.78, HIT)
		var clap := pow(clampf((t - 0.77) / (HIT - 0.77), 0.0, 1.0), 2.0) * (1.0 - smoothstep(1.02, 1.20, t))
		for i in 2:
			var s: float = _hands[i][1]
			var home := _body.transform * Transform3D(Basis(Vector3.BACK, -s * 0.10) * Basis(Vector3.UP, -s * 0.25), Vector3(s * 46, 18 + 34 * charge + 1.5 * sin(now * 2.2 + i), 12) * S * Vector3(1, 1, 1))
			var gap := lerpf(56.0 + 16.0 * part_, 6.4, clap)
			var lay := Basis(Vector3(0, 0, -s), Vector3(0, 0.80, -0.60), Vector3(-s, 0, 0))
			lay = Basis(lay.y.cross(Vector3(-s, 0, 0)), Vector3(0, 0.80, -0.60), Vector3(-s, 0, 0))
			var over := Transform3D(lay * Basis(Vector3.UP, s * 0.42 * (1.0 - clap)), _end + Vector3(s * gap, 34, 6) * S)
			var place := home.origin.lerp(over.origin, go) + Vector3(0, 0.34 * sin(go * PI), 0)
			var turn := Quaternion(home.basis.orthonormalized()).slerp(Quaternion(over.basis.orthonormalized()), go)
			var size := maxf(join, 0.01) * lerpf(0.86, 1.18, go) * clampf(out, 0.01, 1.0)
			(_hands[i][0] as Node3D).visible = out > 0.03
			(_hands[i][0] as Node3D).transform = Transform3D(Basis(turn).scaled_local(Vector3.ONE * size), place)
			# Hilos de runa: del pecho al hombro y a la mano mientras esta cerca.
			var arm_: Vector3 = _world(Vector3(s * 41, 42, 4)) / S
			tune(_links[i * 2], {"a": _world(Vector3(s * 20, 60, 4)) / S, "b": arm_, "t": now, "power": 0.55 * clampf(out, 0.0, 1.0) * join * left})
			tune(_links[i * 2 + 1], {"a": arm_, "b": place / S, "t": now + 3, "power": 0.55 * clampf(out, 0.0, 1.0) * join * left * (1.0 - 0.65 * go)})
		if _prey != null:
			var lift := smoothstep(0.0, 1.0, clampf((b + 0.02) / 0.05, 0.0, 1.0))
			_prey.visible = struck and b < 0.05 and not held
			_prey.transform = Transform3D(Basis(Vector3.BACK, 1.2 * lift) * Basis(Vector3.UP, -_roll), Forge.place(_ground.x, _ground.y, 3 + 30 * lift))
			tune(_prey, {"dim": 0.95})
		for i in 2:
			var u := clampf((b - 0.05 * i) / 0.30, 0.0, 1.0)
			_flash[i].transform = Transform3D(Basis(Vector3.BACK, PI / 2).scaled(Vector3(1, 1, 1)) * Basis.from_scale(Vector3(0.5 + 3.4 * u, 1, 0.5 + 3.4 * u)), _end + Vector3(0, 32, 0) * S)
			Forge.dial(_flash[i], 1.5 * (1.0 - u) * float(b > 0.05 * i) * _alive())
		tune(_crack, {"age": maxf(b, 0.0), "open": clampf(b / 0.08, 0.0, 1.0) * (1.0 - smoothstep(0.45, 0.85, b)) * _alive() if _end.y <= 0.0 else 0.0})
		tune(_rocks, {"t": b})
		tune(_grit, {"t": t - 0.10})
		_boom(b, 0.28, 0.05, 70.0, 26.0)
		if not _parts.is_empty():
			for part: Array in _parts: (part[0] as Node3D).position.y += 28 * S * (1.0 - smoothstep(0.05, 0.6, b))
