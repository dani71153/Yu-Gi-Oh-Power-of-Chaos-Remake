extends RefCounted
## Dragones exclusivos de Kaiba (Pen de Kaiba, K39), diseños propios: el de malaquita, que escupe lava, y el de eco.

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Relics := preload("res://scenes/duel/duel_strikes_relics_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Dragon de escamas, sin metal: cuello corto, cabeza que se gira y mandibula que se abre. Diseño propio.
class Beast extends Relics.Rite:
	const TAIL := 9
	var _hull: Node3D
	var _head: Node3D
	var _jaw: Node3D
	var _wings := []
	var _tail := []
	var _maw: MeshInstance3D
	var _gust: MultiMeshInstance3D
	var _look := {}                       # name, hide, belly, web, horn (colores), wing (tamaño de alas); de medidas: arm, nape, skull, rump, link


	func _embody(look_: Dictionary) -> void:
		_look = look_
		var key: String = look_.name
		_hull = _mould(key + " hull", _build_hull)
		_head = _mould(key + " head", _build_head, _hull)
		_jaw = _mould(key + " jaw", _build_jaw, _head)
		_maw = f.add(ball(4.6, 20), f.lamp_paint(tone.lerp(Color.WHITE, 0.4), 1.6), Transform3D.IDENTITY, _head, false)
		for s: float in [-1.0, 1.0]:
			var arm := f.hub(Vector3.ZERO, _hull)
			_mould("%s wing %d" % [key, s], _build_inner.bind(s), arm)
			var hand := f.hub(Vector3.ZERO, arm)
			_mould("%s hand %d" % [key, s], _build_outer.bind(s), hand)
			_wings.append([arm, hand, s])
		for i in TAIL: _tail.append(_mould("%s tail %d" % [key, i], _build_tail.bind(i)))
		_gust = smoke(44, spot(0, 0, 3), {"tone": Color(0.50, 0.48, 0.46), "ring": 40.0, "until": 0.3, "life": 0.7, "climb": 6.0, "drift": 70.0, "size": 34.0, "power": 0.22})


	func _hide(key := "hide") -> ShaderMaterial: return f.metal(_look[key], 0.70, 0.55, 0.06)


	## Tronco y cuello, cabeza hacia +Z.
	func _build_hull(n: Node3D) -> void:
		f.add(loft([[-38, 4.6, 4.6, 4], [-26, 10, 9, 7], [-10, 16, 13, 11], [8, 18, 15, 12], [22, 15, 13, 11], [34, 10.5, 10, 9, 2], [46, 9, 9, 8, 5], [55, 8.6, 8.4, 7.4, 8]], 28), _hide(), Transform3D.IDENTITY, n)
		for k in 6: f.add(loft([[-5, 3, 1, 1], [0, 9.6 - absf(k - 2.4) * 1.3, 3, 3], [5, 3, 1, 1]], 18), _hide("belly"), Transform3D(Basis.IDENTITY, Vector3(0, -8.6 + 0.4 * absf(k - 2), -20 + k * 10) * S), n)
		for k in 8:   # escamas del lomo, en teja
			var z := 48.0 - k * 11.0
			var w := 9.0 - absf(k - 3.0) * 1.0
			var y := [15.6, 12.4, 13.6, 14.8, 14.6, 12.8, 10.0, 7.0][k] as float
			f.add(f.prism(poly([[-w, 4], [w, 4], [w * 0.72, -6], [0, -11], [-w * 0.72, -6]]), -1.4, 1.4, 1.0, true), _hide("horn"), Transform3D(Basis(Vector3.RIGHT, 0.26), Vector3(0, y, z) * S), n)
			if _look.has("seams"): f.add(f.prism(poly([[-w * 0.95, -1], [w * 0.95, -1], [w * 0.8, -7.6], [0, -13.4], [-w * 0.8, -7.6]]), -0.9, 0.2, 0.2, true), f.slot(0), Transform3D(Basis(Vector3.RIGHT, 0.26), Vector3(0, y - 0.6, z) * S), n, false)
		for s: float in [-1.0, 1.0]:
			f.add(loft([[-24, 1.6, 1.8, 1.8], [-16, 3.4, 3.6, 3.4], [-4, 7, 7.6, 6], [6, 4, 4, 4]], 18), _hide(), Transform3D(Basis(Vector3.UP, -s * 0.42), Vector3(s * 12, -5, -16) * S), n)
			f.add(loft([[-4, 4, 4, 4], [6, 4.6, 4.6, 4], [18, 2.6, 2.6, 2.4], [24, 3.4, 2.4, 2.4]], 18), _hide(), Transform3D(Basis(Vector3.UP, s * 0.62) * Basis(Vector3.RIGHT, 0.34), Vector3(s * 14, -4, 18) * S), n)
			for k in 3:
				f.add(f.tube(1.2, 0.1, 7, 8), _hide("horn"), Transform3D(Forge.span(Vector3.ZERO, Vector3(s * 0.4 + 0.3 * (k - 1), -0.2, -1)).basis, Vector3(s * 22 + (k - 1) * 2.4, -6, -40) * S), n)
				f.add(f.tube(1.2, 0.1, 7, 8), _hide("horn"), Transform3D(Forge.span(Vector3.ZERO, Vector3(s * 0.5 + 0.3 * (k - 1), -0.5, 1)).basis, Vector3(s * 28.6 + (k - 1) * 2.4, -13, 41) * S), n)


	## Craneo: la nuca en el origen, el morro hacia +Z.
	func _build_head(n: Node3D) -> void:
		f.add(loft([[-9, 5, 5, 4], [-2, 9.4, 8.6, 6], [7, 10.4, 8.4, 3.4], [16, 7.4, 5.6, 2.2], [26, 5.8, 4.6, 2.0], [33, 4.4, 3.6, 2.2], [37, 1.4, 1.2, 1.2]], 26), _hide(), Transform3D.IDENTITY, n)
		for s: float in [-1.0, 1.0]:
			f.add(loft([[-7, 0.6, 0.6, 0.6], [0, 2.4, 2, 2], [8, 0.8, 0.6, 0.6]], 14), _hide("horn"), Transform3D(Basis(Vector3.UP, -s * 0.24), Vector3(s * 7.4, 7.2, 9) * S), n)
			f.add(ball(1.9, 16), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(s * 7.8, 4.4, 10.4) * S), n, false)
			for k in 4: f.add(f.tube(0.9, 0.1, 3.6, 8), _hide("belly"), Transform3D(Basis(Vector3.RIGHT, PI), Vector3(s * (6.8 - k * 1.1), -3.4, 14 + k * 5.4) * S), n)
		_crown(n)


	## Lo que cambia de un dragon a otro: cuernos o abanicos.
	func _crown(_n: Node3D) -> void: pass


	func _build_jaw(n: Node3D) -> void:
		f.add(loft([[-4, 6, 1.4, 3], [6, 7.6, 1.2, 3.8], [18, 5.4, 1, 3], [28, 4, 0.9, 2.2], [33, 1.2, 0.6, 0.8]], 22), _hide(), Transform3D.IDENTITY, n)
		for s: float in [-1.0, 1.0]:
			for k in 3: f.add(f.tube(0.8, 0.1, 3.2, 8), _hide("belly"), Transform3D(Basis.IDENTITY, Vector3(s * (5.4 - k * 1.0), 2.2, 14 + k * 5.6) * S), n)


	func _build_inner(n: Node3D, s: float) -> void:
		f.add(f.prism(half([[0, 5], [22, 15], [42, 12], [53, -42], [37, -33], [22, -45], [10, -30], [0, -32]], s), -0.5, 0.5, 0.3, true), _hide("web"), Transform3D.IDENTITY, n)
		var elbow := Vector3(s * 22, 1, 14)
		var wrist := Vector3(s * 42, 1, 12)
		f.rod(Vector3.ZERO, elbow * S, 3.8, _hide(), n)
		f.rod(elbow * S, wrist * S, 3.0, _hide(), n)
		f.add(ball(4.2, 18), _hide(), Transform3D(Basis.IDENTITY, elbow * S), n)
		f.rod(elbow * S, Vector3(s * 22, 0.6, -44) * S, 1.2, _hide(), n)


	func _build_outer(n: Node3D, s: float) -> void:
		f.add(f.prism(half([[0, 0], [24, 3], [58, -18], [42, -20], [42, -44], [27, -34], [11, -54]], s), -0.5, 0.5, 0.3, true), _hide("web"), Transform3D.IDENTITY, n)
		f.add(ball(3.8, 18), _hide(), Transform3D.IDENTITY, n)
		for q: Array in [[58, -18, 2.0], [42, -44, 1.5], [11, -54, 1.4]]: f.rod(Vector3.ZERO, Vector3(q[0] * s, 0.6, q[1]) * S, q[2], _hide(), n)
		f.add(f.tube(2.0, 0.1, 11, 10), _hide("horn"), Transform3D(Forge.span(Vector3.ZERO, Vector3(s * 0.3, 0.3, 1)).basis, Vector3(s * 1.4, 1.4, 6) * S), n)


	## Tramo de cola a lo largo de Z, con su punta en el ultimo.
	func _build_tail(n: Node3D, i: int) -> void:
		var r := lerpf(5.2, 1.5, i / float(TAIL - 1))
		f.add(loft([[-7, r * 0.80, r * 0.8, r * 0.7], [0, r, r, r * 0.9], [7, r * 0.96, r, r * 0.9]], 18), _hide(), Transform3D.IDENTITY, n)
		f.add(f.prism(poly([[-r * 0.8, 4], [r * 0.8, 4], [0, -6]]), -0.8, 0.8, 0.5, true), _hide("horn"), Transform3D(Basis(Vector3.RIGHT, 0.24), Vector3(0, r + 0.2, 0) * S), n)
		if _look.has("seams"): f.add(f.prism(poly([[-r, 2], [r, 2], [0, -7.6]]), -0.6, 0.2, 0.1, true), f.slot(0), Transform3D(Basis(Vector3.RIGHT, 0.24), Vector3(0, r - 0.2, 0) * S), n, false)
		if i == TAIL - 1: _tip(n)


	func _tip(_n: Node3D) -> void: pass


	## Se alza de su carta y se queda batiendo las alas. `open_`, la boca 0-1; `goal_`, adonde mira. Devuelve la boca.
	func _fly(t: float, size: float, high: float, open_: float, goal_: Vector3, go: float) -> Vector3:
		var left := _left()
		var up := land(t, 0.02, 0.32, 0.2)
		var gone := smoothstep(go, go + 0.36, t)
		var show_ := smoothstep(0.02, 0.24, t) * left * (1.0 - smoothstep(go + 0.16, go + 0.36, t))
		var kick := swell(open_, 0.2, 1.0, 1.0, 1.1)
		var there := _path(-0.02 - 0.05 * kick, high * up + 3.0 * sin(now * 5.0) + 60.0 * gone)
		var turn := _ahead() * Basis(Vector3.RIGHT, -0.34 + 0.16 * open_ - 0.3 * gone) * Basis(Vector3.BACK, 0.05 * sin(now * 3.0))
		size *= maxf(show_, 0.01)
		_hull.visible = show_ > 0.03
		_hull.transform = Transform3D(turn.scaled_local(Vector3.ONE * size), there)
		var phase := t * 15.0
		var fold := 1.0 - smoothstep(0.08, 0.30, t)
		var w: float = _look.wing
		for one: Array in _wings:
			var s: float = one[2]
			one[0].transform = Transform3D((Basis(Vector3.UP, -s * 1.0 * fold) * Basis(Vector3.BACK, s * (0.22 + 0.40 * sin(phase)))).scaled_local(Vector3.ONE * w), _look.get("arm", Vector3(12, 9, 14)) * Vector3(s, 1, 1) * S)
			one[1].transform = Transform3D(Basis(Vector3.UP, -s * 0.8 * fold) * Basis(Vector3.BACK, s * (-0.12 + 0.42 * sin(phase - 0.9))), Vector3(s * 42, 1, 12) * S)
		# La cabeza gira hacia el rival, sin torcer el cuello mas de la cuenta.
		var seat: Vector3 = _look.get("nape", Vector3(0, 9, 54)) * S
		var want := (_hull.transform.affine_inverse() * goal_ - seat).normalized()
		want = Vector3(clampf(want.x, -0.5, 0.5), clampf(want.y, -0.75, 0.3), maxf(want.z, 0.5)).normalized()
		_head.transform = Transform3D(look(Vector3(0, 0, 1).lerp(want, smoothstep(0.24, 0.44, t)).normalized()).scaled_local(Vector3.ONE * float(_look.get("skull", 1.22))), seat)
		_jaw.transform = Transform3D(Basis(Vector3.RIGHT, 0.10 + 0.62 * open_), Vector3(0, -3.6, 2) * S)
		_maw.transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(open_, 0.01)), Vector3(0, -3.6, 15) * S)
		_maw.visible = open_ > 0.05
		var p := _hull.transform * (Vector3(0, 0.4, _look.get("rump", -40.0)) * S)
		var way := -turn.z
		for i in TAIL:
			var bend := Basis(turn.y, 0.16 * sin(now * 5.0 - i * 0.6)) * Basis(turn.x, 0.05)
			way = (bend * way).normalized()
			var q := p + way * float(_look.get("link", 11.0)) * size * S
			_tail[i].visible = _hull.visible
			_tail[i].transform = Transform3D(look(-way).scaled_local(Vector3.ONE * size), (p + q) / 2.0)
			p = q
		tune(_gust, {"t": t - 0.16 if left > 0.5 else -1.0})
		return _hull.transform * _head.transform * (Vector3(0, -3.0, 32) * S)


## Dragon de lava: despega de su carta, abre la boca y vomita un rio de lava que corre por la mesa y anega al rival.
class Magma extends Beast:
	const HIT := 0.90
	const ENDS := 2.1
	const BREAKS := 0.10
	var _river := []
	var _pour := []
	var _lake: MeshInstance3D
	var _steam: MultiMeshInstance3D
	var _balls := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.42, 0.06)))
		_ready_(Color(0.16, 0.13, 0.12))
		_embody({"name": "magma", "hide": Color(0.0, 0.40, 0.19), "belly": Color(0.40, 0.16, 0.06), "web": Color(0.30, 0.040, 0.020), "horn": Color(0.035, 0.075, 0.060), "wing": 0.86, "seams": true})
		var points := []
		for i in 33:
			var u := i / 32.0
			points.append(_path(lerpf(0.44, 1.0, u), 2.2, 11.0 * sin(u * 7.0) * sin(u * PI)))
		for q: Array in [[11.0, tone], [6.5, tone.lerp(Color(1.0, 0.85, 0.35), 0.6)]]: _river.append(trail(points, q[0], q[1], 1.4))
		for q: Array in [[6.0, tone], [3.0, tone.lerp(Color(1.0, 0.85, 0.40), 0.6)]]: _pour.append(laser(q[0], q[1]))
		_lake = _floor(Vector2(128, 140), Base.POOL, {"tone": tone}, 2.4)
		_steam = smoke(60, _path(0.70, 4), {"tone": Color(0.30, 0.27, 0.26), "ring": 40.0, "until": 0.5, "life": 0.9, "climb": 46.0, "drift": 24.0, "size": 34.0, "power": 0.26})
		_balls = _blaze(14)


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.2, 8.0], [1.5, 0.0], [0.3, -12.0]])


	## Cresta de lascas de basalto, echadas hacia atras.
	func _crown(n: Node3D) -> void:
		for q: Array in [[0.0, 7.6, 20.0, 3.0], [-5.6, 6.0, 15.0, 2.5], [5.6, 6.0, 15.0, 2.5], [-9.0, 1.6, 11.0, 2.1], [9.0, 1.6, 11.0, 2.1]]:
			f.add(f.tube(q[3], 0.2, q[2], 5), _hide("horn"), Transform3D(Forge.span(Vector3.ZERO, Vector3(q[0] * 0.05, 0.34, -1)).basis, Vector3(q[0] * 1.2, q[1] + 2.4, -4 - q[2] * 0.42) * S), n)


	func _tip(n: Node3D) -> void:
		for k in 4: f.add(f.tube(2.6, 0.2, 10, 5), _hide("horn"), Transform3D(Forge.span(Vector3.ZERO, Vector3(cos(k * PI / 2 + 0.7), sin(k * PI / 2 + 0.7), -0.7)).basis, Vector3(cos(k * PI / 2 + 0.7) * 3, sin(k * PI / 2 + 0.7) * 3, -8) * S), n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.5, ENDS) * _alive())
		_opening(t)
		var b := t - HIT
		var spit := swell(t, 0.40, 0.50, 1.06, 1.18)
		var start := _path(0.45, 2)
		var mouth := _fly(t, 0.92, 58.0, spit, start, 1.34)
		var cool := smoothstep(1.14, 1.64, t)
		for k in 2:
			stretch(_pour[k], mouth, mouth.lerp(start, maxf(smoothstep(0.46, 0.54, t), 0.02)))
			Forge.dial(_pour[k], [1.0, 1.5][k] * swell(t, 0.46, 0.50, 1.04, 1.14) * left)
			tune(_river[k], {"head": smoothstep(0.52, HIT, t) * 1.02, "power": [1.4, 1.9][k] * (1.0 - cool) * _alive() if t > 0.52 else 0.0})
		tune(_lake, {"t": now, "open": smoothstep(-0.06, 0.22, b) * (1.0 - 0.3 * cool), "power": 1.5 * (1.0 - cool) * _alive() if _end.y <= 0.0 and b > -0.06 else 0.0})
		_lake.visible = _end.y <= 0.0 and b > -0.06 and cool < 1.0
		tune(_steam, {"t": t - 0.60})
		_pose_blaze(_balls, _end, b, 30.0, 52.0, 10.0, 0.02, 0.62)
		_white.light_energy = 0.45 * left
		_blast(b, 26.0, 16.0, 0.10, false)


## Dragon de eco: alas pequeñas y dos abanicos en la cabeza que se abren al gritar; tres ondas crecen hasta partir la carta.
class Howl extends Beast:
	const HIT := 0.92
	const ENDS := 2.0
	const BREAKS := 0.02
	const SENDS := [0.44, 0.55, 0.66]
	const TRIP := 0.26
	var _rings := []
	var _fans := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.35, 1.0, 0.30)))
		_ready_()
		_embody({"name": "howl", "hide": Color(0.075, 0.065, 0.24), "belly": Color(0.42, 0.40, 0.56), "web": Color(0.17, 0.13, 0.42), "horn": Color(0.34, 0.33, 0.50), "wing": 0.50})
		for s: float in [-1.0, 1.0]: _fans.append([_mould("howl fan %d" % s, _build_fan.bind(s), _head), s])
		for k in 3:
			var pair := []
			for q in 4: pair.append(f.add(f.ring(13, 1.7 - 0.28 * q, 48), f.ray_paint(tone.lerp(Color.WHITE, 0.45 - 0.14 * q)), Transform3D.IDENTITY, null, false))
			_rings.append(pair)


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.0, 0.0], [0.05, 13.0], [0.02, -13.0]])


	## Abanico de cuatro varillas detras de la mandibula; su bisagra, en el origen.
	func _build_fan(n: Node3D, s: float) -> void:
		var points := [[0, 3]]
		for k in 4:
			var g := 0.15 + 0.42 * k
			points.append([cos(g) * 27, 3 - sin(g) * 27])
			if k < 3: points.append([cos(g + 0.21) * 21, 3 - sin(g + 0.21) * 21])
			f.rod(Vector3.ZERO, Vector3(s * cos(g) * 28, 0.4, 3 - sin(g) * 28) * S, 1.0, _hide("horn"), n)
		points.append([0, -3])
		f.add(f.prism(half(points, s), -0.5, 0.5, 0.3, true), _hide("web"), Transform3D.IDENTITY, n)
		f.add(ball(2.6, 14), _hide(), Transform3D.IDENTITY, n)


	func _crown(n: Node3D) -> void:
		for k in 3: f.add(f.prism(poly([[-1.8, 3], [1.8, 3], [0, -9 + k]]), -0.8, 0.8, 0.5, true), _hide("horn"), Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 9.4 - k * 1.1, -4 + k * 7) * S), n)


	func _tip(n: Node3D) -> void:
		f.add(f.prism(poly([[-1.2, 4], [-11, -12], [-4, -9], [0, -18], [4, -9], [11, -12], [1.2, 4]]), -0.6, 0.6, 0.4, true), _hide("web"), Transform3D(Basis.IDENTITY, Vector3(0, 0, -8) * S), n)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.4, ENDS) * _alive())
		_opening(t)
		var b := t - HIT
		var cry := 0.0
		for k in 3: cry = maxf(cry, swell(t, SENDS[k] - 0.07, SENDS[k] - 0.01, SENDS[k] + 0.03, SENDS[k] + 0.09))
		var goal_ := _end + Vector3(0, 8, 0) * S
		var mouth := _fly(t, 0.92, 52.0, cry, goal_, 1.24)
		var wide := smoothstep(0.30, 0.42, t) * (0.72 + 0.28 * cry) * (1.0 - smoothstep(1.0, 1.2, t))
		for one: Array in _fans: one[0].transform = Transform3D(Basis(Vector3.UP, one[1] * lerpf(1.25, 0.0, wide)) * Basis(Vector3.BACK, one[1] * 0.30), Vector3(one[1] * 8.4, 1, -1) * S)
		var way := (goal_ - mouth).normalized()
		var turn := look(way) * Basis(Vector3.RIGHT, PI / 2)
		for k in 3:
			var u := clampf((t - SENDS[k]) / TRIP, 0.0, 1.0)
			var fat := lerpf(0.5, 2.3, u)
			for q in 4:
				_rings[k][q].transform = Transform3D(turn.scaled_local(Vector3(fat * (1.0 - 0.10 * q), 1, fat * (1.0 - 0.10 * q))), mouth.lerp(goal_, u) - way * q * 6.5 * S * minf(u * 4.0, 1.0))
				Forge.dial(_rings[k][q], [1.2, 0.75, 0.45, 0.25][q] * swell(t, SENDS[k], SENDS[k] + 0.03, SENDS[k] + TRIP - 0.02, SENDS[k] + TRIP + 0.08) * _alive())
		_white.light_energy = 0.50 * left
		_blast(b, 56.0, 30.0, 0.02)


## Cria de ambar, diseño propio: cabeza redonda con aletas por orejas, ojos grandes, barriga y alas redondeadas. Sale de su
## carta mirando al jugador, le sonrie, se gira y estornuda tres bolas de fuego que van botando; la mayor rompe la carta.
class Cub extends Beast:
	const HIT := 1.16
	const ENDS := 2.3
	const BREAKS := 0.06
	const SPITS := [[0.64, 0.38, 5.0], [0.75, 0.35, 6.0], [0.88, 0.28, 10.0]]   # sale, tarda, tamaño
	const LINKS := 7
	const SKIN := Color(0.88, 0.34, 0.020)
	const CREAM := Color(0.90, 0.66, 0.36)
	const PLUM := Color(0.55, 0.10, 0.25)
	const NIGHT := Color(0.045, 0.060, 0.16)
	const GOLD := Color(0.80, 0.55, 0.16)
	var _eyes := []
	var _balls := []
	var _wakes := []
	var _blazes := []
	var _burns := []
	var _puffs: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.55, 0.12)))
		_ready_()
		_hull = _mould("cub body", _build_hull)
		_head = _mould("cub skull", _build_head, _hull)
		_jaw = _mould("cub chin", _build_jaw, _head)
		for s: float in [-1.0, 1.0]:
			_eyes.append([_mould("cub eye %d" % s, _build_eye.bind(s), _head), s, _mould("cub lid %d" % s, _build_lid.bind(s), _head)])
			_wings.append([_mould("cub fin %d" % s, _build_wing.bind(s), _hull), s])
		for i in LINKS: _tail.append(_mould("cub link %d" % i, _build_tail.bind(i)))
		_gust = smoke(30, spot(0, 0, 3), {"tone": Color(0.55, 0.50, 0.46), "ring": 30.0, "until": 0.2, "life": 0.6, "climb": 6.0, "drift": 46.0, "size": 26.0, "power": 0.22})
		_puffs = smoke(14, Vector3.ZERO, {"tone": Color(0.62, 0.58, 0.55), "until": 0.10, "life": 0.6, "climb": 26.0, "drift": 10.0, "size": 15.0, "power": 0.40})
		for q: Array in SPITS:
			_balls.append(fireball(q[2], q[2]))
			_burns.append(sparks(40 + int(q[2]) * 6, _end + Vector3(0, 6, 0) * S, {"until": 0.05, "life": 0.45, "reach": 60.0 + 5.0 * q[2], "spread": 1.0, "tone": tone, "power": 1.6}))
		for q in 3: _wakes.append(range(4).map(func(k: int) -> MeshInstance3D: return fireball(1.0, 3.0 * q + k)))
		_blazes = _blaze(10)


	func take(art: Texture2D, roll: float) -> void: _slice(art, roll, [[0.5, 0.0], [1.7, 6.0]])


	func _soft(color: Color, rough := 0.62) -> ShaderMaterial: return f.metal(color, rough, 0.06, 0.05)
	func _egg(n: Node3D, x: float, y: float, z: float, a: float, b: float, c: float, color: Color, turn := Basis.IDENTITY) -> void:
		f.add(ball(1.0, 28), _soft(color), Transform3D(turn * Basis.from_scale(Vector3(a, b, c)), Vector3(x, y, z) * S), n)


	## Cuerpo de pera hacia +Z, con barriga clara, patas cortas y un chaleco liso con ribete.
	func _build_hull(n: Node3D) -> void:
		f.add(loft([[-19, 0.6, 0.6, 0.6], [-18, 5, 5, 4.6], [-15, 9.4, 8.8, 8.4], [-9, 13.4, 12.4, 12], [-2, 14.6, 13.2, 13], [5, 12.8, 11.8, 11], [11, 9.6, 9.2, 8, 1], [16, 7, 7, 6, 2.4], [19, 5, 5, 4, 3]], 36), _soft(SKIN), Transform3D.IDENTITY, n)
		_egg(n, 0, -4.6, -1, 11.2, 10.0, 14.4, CREAM)
		f.add(loft([[-7.0, 14.3, 13.3, 0.4], [-6.4, 14.9, 13.9, 0.4], [-2, 15.7, 14.3, 0.4], [3, 14.6, 13.4, 0.4], [7.0, 12.9, 12.2, 0.4, 0.4], [7.6, 12.2, 11.6, 0.4, 0.4]], 36), _soft(NIGHT, 0.4), Transform3D.IDENTITY, n)
		for q: Array in [[-7.0, 15.1, 14.1, 0.0], [7.4, 13.3, 12.6, 0.4]]: f.add(loft([[-0.9, q[1] - 0.8, q[2] - 0.8, 0.6, q[3]], [-0.5, q[1], q[2], 0.8, q[3]], [0.5, q[1], q[2], 0.8, q[3]], [0.9, q[1] - 0.8, q[2] - 0.8, 0.6, q[3]]], 36), _soft(GOLD, 0.35), Transform3D(Basis.IDENTITY, Vector3(0, 0, q[0]) * S), n)
		_egg(n, 0, 14.4, 0.5, 2.6, 1.2, 2.6, GOLD)
		for s: float in [-1.0, 1.0]:
			_egg(n, s * 11.4, -5.4, -11, 5.6, 6.2, 7.0, SKIN)
			_egg(n, s * 13.4, -9.0, -16.4, 4.3, 3.4, 5.8, SKIN)
			_egg(n, s * 11.6, -3.4, 8.4, 3.5, 3.5, 6.0, SKIN, Basis(Vector3.UP, s * 0.55) * Basis(Vector3.RIGHT, 0.4))
			_egg(n, s * 14.4, -5.8, 13, 3.0, 2.6, 3.4, SKIN)
			for k in 3: _egg(n, s * 13.4 + (k - 1) * 2.7, -9.6, -21.6, 1.1, 1.1, 1.6, CREAM)


	## Cabeza casi redonda: morro corto, aletas de tres puntas por orejas, cuernos de leche hacia atras y pecas.
	func _build_head(n: Node3D) -> void:
		f.add(ball(1.0, 40), _soft(SKIN), Transform3D(Basis.from_scale(Vector3(15.6, 13.6, 14.0)), Vector3(0, 4, 4) * S), n)
		_egg(n, 0, 0.4, 13.0, 8.4, 5.6, 8.0, SKIN)
		for s: float in [-1.0, 1.0]:
			_egg(n, s * 9.4, -1.2, 10.4, 5.2, 4.6, 4.8, SKIN)
			_egg(n, s * 2.2, 4.0, 19.0, 0.75, 0.6, 0.7, NIGHT)
			_egg(n, s * 12.3, 0.2, 13.8, 3.0, 2.0, 0.9, Color(0.95, 0.20, 0.09), look(Vector3(s * 0.62, 0.24, 0.75)))
			f.add(loft([[0, 0.3, 0.3, 0.3], [0.6, 0.9, 0.9, 0.9], [2.8, 1.1, 1.1, 1.1], [3.2, 0.9, 0.9, 0.9]], 12), _soft(Color(0.92, 0.90, 0.84), 0.3), Transform3D(look(Vector3(0, 1, 0.1)), Vector3(s * 4.6, -5.6, 17.0) * S), n)
			f.add(loft([[-1, 3.1, 3.1, 3.1], [3, 2.8, 2.8, 2.8, 0.4], [7, 2.2, 2.2, 2.2, 1.6], [10.5, 1.4, 1.4, 1.4, 3.6], [12.6, 0.4, 0.4, 0.4, 5.2]], 20), _soft(CREAM), Transform3D(look(Vector3(s * 0.30, 0.86, -0.42), Vector3(0, -0.4, -0.9)), Vector3(s * 6.2, 14.6, -2.0) * S), n)
			_build_ear(n, s)
		for q: Array in [[17.4, 3.0, 1.9], [17.3, -1.6, 2.3], [15.6, -6.0, 2.1]]: _egg(n, 0, q[0], q[1], q[2] * 0.8, q[2], q[2], CREAM)
		for q: Array in [[-3.8, 15.6, 8.4], [3.8, 15.6, 8.4], [-6.4, 14.0, 7.6], [6.4, 14.0, 7.6]]: _egg(n, q[0], q[1], q[2], 0.9, 0.6, 0.9, CREAM)


	## Oreja de aleta: abanico de tres puntas redondas con sus varillas, echado hacia atras.
	func _build_ear(n: Node3D, s: float) -> void:
		var points := [[-2, -4]]
		for k in 33:
			var g := deg_to_rad(lerpf(-24.0, 60.0, k / 32.0))
			var far := 11.5 + 5.5 * absf(cos(k / 32.0 * PI * 2.0))
			points.append([cos(g) * far, sin(g) * far])
		points.append([-2, 5])
		var way := Transform3D(Basis(Vector3.UP, s * 0.42) * Basis(Vector3.RIGHT, Vector3(0, 0, -1), Vector3.UP), Vector3(s * 13.0, 5.6, 0) * S)
		f.add(f.prism(half(points, s), -0.7, 0.7, 0.5, true), _soft(PLUM), way, n)
		for g: float in [-24.0, 18.0, 60.0]:
			var tip := Vector3(cos(deg_to_rad(g)) * 15.6 * s, 0, sin(deg_to_rad(g)) * 15.6)
			f.rod(way * Vector3.ZERO, way * (tip * S), 1.0, _soft(SKIN), n)
			_egg(n, (way * (tip * S)).x / S, (way * (tip * S)).y / S, (way * (tip * S)).z / S, 1.5, 1.5, 1.5, SKIN)


	func _build_jaw(n: Node3D) -> void:
		_egg(n, 0, -1.0, 7.6, 6.8, 2.6, 6.8, CREAM)
		_egg(n, 0, 0.7, 7.8, 5.6, 1.3, 5.5, Color(0.55, 0.06, 0.06))


	## Ojo: blanco, iris oscuro muy grande y dos brillos. Mira hacia +Z; pose() lo aplasta al parpadear.
	func _build_eye(n: Node3D, s: float) -> void:
		_egg(n, 0, 0, 0, 5.0, 6.0, 2.2, Color(0.92, 0.90, 0.86))
		f.add(ball(1.0, 28), f.metal(Color(0.030, 0.018, 0.022), 0.12, 0.0, 0.5), Transform3D(Basis.from_scale(Vector3(4.1, 5.1, 2.0)), Vector3(-s * 0.4, -0.1, 0.8) * S), n)
		f.add(ball(1.0, 16), f.glow(Color.WHITE, 1.1), Transform3D(Basis.from_scale(Vector3(1.45, 1.7, 0.5)), Vector3(-1.2, 2.0, 2.7) * S), n, false)
		f.add(ball(1.0, 12), f.glow(Color.WHITE, 0.8), Transform3D(Basis.from_scale(Vector3(0.7, 0.7, 0.4)), Vector3(1.5, -1.9, 2.6) * S), n, false)


	func _build_lid(n: Node3D, s: float) -> void:
		var last := Vector3.INF
		for k in 9:
			var g := lerpf(PI * 0.94, PI * 0.06, k / 8.0)
			var q := Vector3(cos(g) * 4.6, sin(g) * 4.2 - 1.6 - s * cos(g) * 1.6, 1.6) * S
			if k > 0: f.rod(last, q, 1.1, _soft(NIGHT, 0.4), n)
			last = q


	## Ala redondeada de tres lobulos con sus varillas; la bisagra, en el origen.
	func _build_wing(n: Node3D, s: float) -> void:
		var points := [[0, 3]]
		for k in 9: points.append([2 + 27 * sin(k / 8.0 * PI / 2), 3 + 9 * sin(k / 8.0 * PI * 0.72)])
		for lobe: Array in [[27.5, 3.0, 5.6], [20.0, -7.0, 6.4], [9.6, -9.0, 6.0]]:
			for k in 7:
				var g := lerpf(0.35, -2.5, k / 6.0)
				points.append([lobe[0] + cos(g) * lobe[2], lobe[1] + sin(g) * lobe[2]])
		points.append([0, -6])
		f.add(f.prism(half(points, s), -0.7, 0.7, 0.5, true), _soft(PLUM), Transform3D.IDENTITY, n)
		for q: Array in [[29, 7], [24, -9], [11, -13]]: f.rod(Vector3.ZERO, Vector3(q[0] * s, 0.5, q[1]) * S, 1.25, _soft(SKIN), n)
		_egg(n, 0, 0, 0, 3.0, 2.6, 3.0, SKIN)


	func _build_tail(n: Node3D, i: int) -> void:
		var r := lerpf(5.6, 2.0, i / float(LINKS - 1))
		_egg(n, 0, 0, 0, r, r * 0.94, 4.8, SKIN)
		if i < LINKS - 1: _egg(n, 0, r * 0.82, 0, r * 0.34, r * 0.34, r * 0.42, CREAM)
		else: f.add(loft([[-13, 0.3, 0.3, 0.3], [-10, 3.2, 0.9, 0.9], [-5, 5.4, 1.2, 1.2], [-1, 3.4, 1.3, 1.3], [2, 1.2, 1.0, 1.0]], 24), _soft(PLUM), Transform3D.IDENTITY, n)


	## Dos botes en la mesa y al rival.
	func _hop(from: Vector3, u: float, high: float) -> Vector3:
		var p := from.lerp(_end + Vector3(0, 6, 0) * S, u)
		var floor_ := (6.0 if _end.y <= 0.0 else _end.y / S * u + 6.0) * S
		p.y = lerpf(from.y, floor_, minf(u / 0.40, 1.0) ** 2.0) if u < 0.40 else floor_ + absf(sin((u - 0.40) / 0.60 * PI * 2.0)) * high * (1.15 - 0.55 * u) * S
		return p


	## Coloca el cuerpo entero y devuelve la boca. `face`: 1 mira al jugador, 0 al rival.
	func _soar(t: float, spit: float, puff: float) -> Vector3:
		var left := _left()
		var size := 1.22 * maxf(land(t, 0.0, 0.24, 1.6) * (1.0 - smoothstep(1.98, 2.22, t)) * left, 0.01)
		var face := (1.0 - smoothstep(0.40, 0.56, t)) + smoothstep(1.52, 1.68, t)
		var aim := (_end - spot()) * Vector3(1, 0, 1)
		var yaw := atan2(aim.x, aim.z)
		var mine := 0.0 if facing > 0.0 else PI
		var turn_ := yaw + wrapf(mine - yaw, -PI, PI) * face
		var hop := absf(sin(clampf((t - 1.68) / 0.30, 0.0, 1.0) * PI * 2.0)) * 9.0
		var high := lerpf(4.0, 34.0, land(t, 0.0, 0.26, 1.2)) + 2.4 * sin(now * 6.0) + hop
		var body := Basis(Vector3.UP, turn_) * Basis(Vector3.RIGHT, lerpf(-0.42 + 0.30 * spit - 0.16 * puff, -1.95, face)) * Basis(Vector3.BACK, 0.06 * sin(now * 4.0))
		var there := spot(0, 0, high) - Basis(Vector3.UP, turn_).z * (5.0 * spit) * S
		_hull.visible = size > 0.03
		_hull.transform = Transform3D(body.scaled_local(Vector3(1.0 + 0.10 * puff, 1.0 + 0.10 * puff, 1.0) * size), there)
		# Cabeza: ladeada y curiosa al mirar al jugador; hacia el rival, sigue a su blanco.
		var tilt := 0.24 * sin(clampf((t - 0.16) / 0.30, 0.0, 1.0) * PI) + 0.20 * sin(clampf((t - 1.66) / 0.40, 0.0, 1.0) * PI)
		_head.transform = Transform3D((Basis(Vector3.RIGHT, lerpf(0.30 - 0.34 * puff + 0.26 * spit, 1.16, face)) * Basis(Vector3.BACK, tilt)).scaled_local(Vector3.ONE * 1.16), Vector3(0, lerpf(9.5, 3.0, face), lerpf(17.5, 23.0, face)) * S)
		_jaw.transform = Transform3D(Basis(Vector3.RIGHT, 0.04 + 0.62 * spit), Vector3(0, -4.6, 7) * S)
		var blink := maxf(maxf(swell(t, 0.25, 0.28, 0.29, 0.33), swell(t, 1.74, 1.78, 1.86, 1.90)), smoothstep(0.35, 0.8, spit))
		for one: Array in _eyes:
			var s: float = one[1]
			one[0].transform = Transform3D(look(Vector3(s * 0.52, 0.30, 0.80)).scaled_local(Vector3(1.0, lerpf(1.0, 0.10, blink), 1.0)), Vector3(s * 7.9, 7.0, 14.4) * S)
			one[2].transform = Transform3D(look(Vector3(s * 0.52, 0.30, 0.80)), Vector3(s * 7.9, 7.0, 14.0) * S)
			one[0].visible = blink < 0.6
			one[2].visible = blink >= 0.6
		for one: Array in _wings:
			var s: float = one[1]
			one[0].transform = Transform3D(Basis(Vector3.UP, s * 0.18) * Basis(Vector3.BACK, s * (0.42 + 0.44 * sin(t * 24.0))), Vector3(s * 8.5, 11, -2) * S)
		var p := _hull.transform * (Vector3(0, -1.0, -16) * S)
		var way := (-body.z + Vector3(0, 0.1, 0)).normalized()
		for i in LINKS:
			way = (Basis(body.y, 0.20 * sin(now * 7.0 - i * 0.5)) * Basis(body.x, 0.13) * way).normalized()
			var q := p + way * 5.6 * size * S
			_tail[i].visible = _hull.visible
			_tail[i].transform = Transform3D(look(-way, body.y).scaled_local(Vector3.ONE * size), (p + q) / 2.0)
			p = q
		tune(_gust, {"t": t - 0.04 if left > 0.5 else -1.0})
		return _hull.transform * _head.transform * (Vector3(0, -2.0, 22) * S)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.8, ENDS) * _alive())
		_opening(t)
		var b := t - HIT
		var spit := 0.0
		var puff := 0.0
		for q: Array in SPITS:
			spit = maxf(spit, swell(t, q[0] - 0.03, q[0], q[0] + 0.04, q[0] + 0.10) * (0.55 + q[2] * 0.045))
			puff = maxf(puff, swell(t, q[0] - 0.10, q[0] - 0.03, q[0] - 0.02, q[0] + 0.01) * q[2] * 0.10)
		var mouth := _soar(t, spit, puff)
		for k in 3:
			var q: Array = SPITS[k]
			var u := clampf((t - q[0]) / q[1], 0.0, 1.0)
			var on: float = swell(t, q[0], q[0] + 0.04, q[0] + q[1], q[0] + q[1] + 0.02) * _alive()
			for w in 5:
				var one: MeshInstance3D = _balls[k] if w == 0 else _wakes[k][w - 1]
				var v := u - 0.055 * w
				one.visible = on > 0.02 and v > 0.0
				one.position = _hop(mouth, maxf(v, 0.0), 30.0)
				one.scale = Vector3.ONE * maxf(q[2] * on * (1.0 - 0.17 * w), 0.01)
				(one.material_override as ShaderMaterial).set_shader_parameter("age", 0.12 + 0.12 * w + 0.1 * u)
			tune(_burns[k], {"t": t - q[0] - q[1]})
		# Humillo de la nariz al volver a mirar al jugador.
		_puffs.position = mouth
		tune(_puffs, {"t": t - 1.74 if left > 0.5 else -1.0})
		_pose_blaze(_blazes, _end, b, 24.0, 44.0, 11.0, 0.02, 0.60)
		_white.light_energy = 0.62 * left
		_blast(b, 30.0, 18.0, 0.06, false)
