extends RefCounted
## Mystic Horseman en persona (Pen de Kaiba, K37; figura de Blender, guias/modelos.md): escarba, coge carrerilla,
## carga al galope de perfil contra la carta, se alza y cae sobre ella con los cascos y el hacha doble por delante.

const Body := preload("res://scenes/duel/duel_champions_kit_kaiba.gd")
const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Sculpts := preload("res://scenes/duel/duel_sculpts_kaiba.gd")
const S := Forge.S


class Rider extends Body.Champion:
	const HIT := 1.30
	const ENDS := 2.5
	const BREAKS := 0.0
	const MODEL := "mystic_horseman"
	const METRE := 60.0                  # unidades de la mesa por metro del modelo
	const FLOOR := 0.222                # suelo del modelo
	const BLADE := Vector3(0, 0.56, 0)  # centro de la hoja, en el hueso del arma
	# El galope, igual que en modelos/mystic_horseman/movimiento.py.
	const LEAVES := 0.40                 # empieza la primera zancada
	const STRIDE := 0.22                 # lo que dura cada una; son tres
	const LANDS := 0.42                  # en que punto de la zancada caen las manos (los pies, en 0)
	const CHARGE := 175.0                # carrera de perfil que quiere tener antes de la carta
	const EDGES := Vector2(322, 728)     # de donde a donde puede correr, a lo ancho
	const STEPS := 28
	var _figure := {}
	var _route := PackedVector2Array()   # por donde pasa, desde su carta, a trozos iguales
	var _heading := 1.0                  # hacia donde carga: 1, derecha
	var _first := 1.0                    # hacia donde sale
	var _dust := []
	var _hoofs := []                     # [aro, polvo, cuando pisa]
	var _crack: MeshInstance3D
	var _rocks: MultiMeshInstance3D
	var _rush := []
	var _shoes := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(0.62, 1.0, 0.30)))
		_summon(dress, 0.84, Color(1.0, 0.86, 0.35), {"reach": 160.0}, Color(0.30, 0.25, 0.20))
		aim = 0.0                          # el rumbo lo lleva `_turned`
		_body = f.hub()
		var stand := f.hub(Vector3(0, -FLOOR * METRE, 0) * S, _body)
		stand.scale = Vector3.ONE * METRE * S
		_figure = Sculpts.body(f, MODEL, stand)
		_plan()
		for k in 2: _dust.append(smoke(60, spot(0, 0, 4), {"tone": Color(0.32, 0.27, 0.22), "ring": 12.0, "until": 0.26, "life": 0.7, "climb": 18.0, "drift": 50.0, "size": 30.0, "power": 0.5}))
		for k in 6:
			var when := LEAVES + STRIDE * (k / 2 + LANDS * (k % 2))
			_ride(when)
			var place := _seen_at("dpL" if k % 2 else "tkL", Vector3(0, 0.12, 0), Forge.place(at.x, at.y, 4))
			var print_ := f.add(f.ring(7, 1.0), f.ray_paint(tone.lerp(Color.WHITE, 0.3)), Transform3D(Basis.IDENTITY, place), null, false)
			_hoofs.append([print_, smoke(26, place, {"tone": Color(0.36, 0.31, 0.25), "ring": 7.0, "until": 0.10, "life": 0.5, "climb": 14.0, "drift": 26.0, "size": 20.0, "power": 0.55}), when])
		_crack = _floor(Vector2(190, 190), Base.CRACKS, {"tone": tone})
		_rocks = _chunks(f.box(6.0, 5.0, 5.0, 1.2), 60, {"size": 0.9, "spin": 9.0, "deep": Color(0.10, 0.11, 0.14), "bright": Color(0.55, 0.57, 0.62)})
		for i in 7: _rush.append(laser(0.45 + 0.25 * (i % 3), tone.lerp(Color.WHITE, 0.25 * (i % 3))))
		for i in 2: _shoes.append(f.add(f.ring(8, 1.3), f.ray_paint(tone.lerp(Color.WHITE, 0.4)), Transform3D.IDENTITY, null, false))


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.2, 0.0], [1.35, 6.0], [2.3, -5.0]])


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, HIT + 0.84, ENDS) * _alive())
		_opening(t, HIT + 0.04)
		_round(t, HIT + 0.90)
		_ride(t)
		tune(_dust[0], {"t": t - 0.20})
		tune(_dust[1], {"t": t - LEAVES})
		for hoof: Array in _hoofs:
			var since: float = t - hoof[2]
			Forge.dial(hoof[0], 0.9 * swell(since, 0.0, 0.02, 0.08, 0.34) * left)
			tune(hoof[1], {"t": since})
		var rump := _along(_ran(t)) - Vector2(_heading * 34.0, 0)
		for i in 7:
			var high := rump.y - 8.0 - 9.0 * i
			var long := (34.0 + 22.0 * (i * 3 % 4)) * _heading
			stretch(_rush[i], spot(rump.x - long, high, 8), spot(rump.x, high, 8))
			Forge.dial(_rush[i], 0.55 * swell(t, HIT - 0.42, HIT - 0.34, HIT - 0.26, HIT - 0.14) * left)
		var b := t - HIT
		var low := _end.y <= 0.0            # solo pisa la mesa si el golpe es en la mesa
		for i in 2:
			_shoes[i].transform = Transform3D(Basis.from_scale(Vector3.ONE * lerpf(1.0, 1.5, clampf(b / 0.5, 0.0, 1.0))), _end + Vector3((i * 2 - 1) * 12, 6, (i * 2 - 1) * 8) * S)
			Forge.dial(_shoes[i], 1.4 * swell(b, 0.0, 0.03, 0.14, 0.46) * _alive() if low else 0.0)
		tune(_crack, {"age": maxf(b, 0.0), "open": clampf(b / 0.10, 0.0, 1.0) * (1.0 - smoothstep(0.50, 0.85, b)) * _alive() if low else 0.0})
		tune(_rocks, {"t": b})
		_boom(b, 0.26, 0.02, 48.0, 32.0)


	func _ride(t: float) -> void:
		_put(t, _along(_ran(t)), _turned(t))


	func _put(t: float, foot: Vector2, sway: Basis) -> void:
		_stand(t, Vector3(foot.x, foot.y, 6), 118.0, sway, 0.68, HIT + 0.94)
		if not _figure.is_empty(): _figure["play"].seek(clampf(t, 0.0, ENDS - 0.02), true)


	## Parte del camino hecha: arranca, galopa parejo y se frena al alzarse.
	func _ran(t: float) -> float:
		var a := LEAVES - 0.06
		var b := a + 0.16
		var c := HIT - 0.24
		var d := HIT - 0.02
		var done := pow(clampf(t, a, b) - a, 2.0) / (b - a) * 0.5 + clampf(t, b, c) - b + (d - c) * 0.5 - pow(d - clampf(t, c, d), 2.0) / (d - c) * 0.5
		return done / ((b - a) * 0.5 + c - b + (d - c) * 0.5)


	func _along(u: float) -> Vector2:
		if _route.is_empty(): return Vector2.ZERO
		var k := clampf(u, 0.0, 1.0) * (_route.size() - 1)
		var i := mini(int(k), _route.size() - 2)
		return _route[i].lerp(_route[i + 1], k - i)


	## Rumbo en ese punto del camino; casi siempre de perfil, que es como mejor se ve correr.
	func _facing(u: float) -> float:
		var way := _along(minf(u + 0.05, 1.0)) - _along(maxf(u - 0.05, 0.0))
		return atan2(way.x, way.y * 0.45) if way.length() > 0.5 else _heading * PI / 2


	func _turned(t: float) -> Basis:
		var u := _ran(t)
		var yaw := lerp_angle(_first * 0.85, _facing(u), smoothstep(LEAVES - 0.14, LEAVES + 0.04, t))
		yaw = lerp_angle(yaw, _heading * 1.45, smoothstep(HIT - 0.24, HIT - 0.10, t))
		var bend := clampf(angle_difference(_facing(maxf(u - 0.06, 0.0)), _facing(minf(u + 0.06, 1.0))) * 0.22, -0.26, 0.26) * swell(t, LEAVES, LEAVES + 0.10, HIT - 0.34, HIT - 0.20)
		return Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, -bend)      # se tumba hacia dentro de la curva


	## Elige por que lado carga y traza el camino. La hoja, en el momento del golpe, tiene que verse sobre el blanco.
	func _plan() -> void:
		var from := Vector2(0, 38)
		var best := -INF
		var stop := from
		for h: float in [1.0, -1.0]:
			var place := from + _to_goal(from, h)
			var wall := (EDGES.x if h > 0.0 else EDGES.y) - at.x
			var room := clampf((place.x - wall) * h, 0.0, CHARGE) + (45.0 if h == _m else 0.0)
			if room <= best: continue
			best = room
			_heading = h
			stop = place
		var wall := (EDGES.x if _heading > 0.0 else EDGES.y) - at.x
		var turn := stop.x - _heading * clampf((stop.x - wall) * _heading, 0.0, CHARGE)      # hasta donde se aleja
		_first = _heading if (turn - from.x) * _heading > -30.0 else -_heading
		var pull := (turn - 0.125 * (from.x + stop.x)) / 0.75
		var out := Vector2(pull, from.y) if _first != _heading else from + Vector2(_heading * 60.0, 0)
		var home := Vector2(pull if _first != _heading else stop.x - _heading * 90.0, stop.y)
		var fine := PackedVector2Array()
		var miles := PackedFloat32Array([0.0])
		for i in STEPS * 2 + 1:
			fine.append(from.bezier_interpolate(out, home, stop, i / float(STEPS * 2)))
			if i > 0: miles.append(miles[-1] + fine[i].distance_to(fine[i - 1]))
		var j := 0
		for i in STEPS + 1:
			var want := miles[-1] * i / STEPS
			while j < fine.size() - 2 and miles[j + 1] < want: j += 1
			_route.append(fine[j].lerp(fine[j + 1], clampf((want - miles[j]) / maxf(miles[j + 1] - miles[j], 0.001), 0.0, 1.0)))


	## Lo que hay que correrse desde `foot` para que la hoja caiga en el blanco, cargando hacia `h`.
	func _to_goal(foot: Vector2, h: float) -> Vector2:
		if _figure.is_empty(): return Vector2(_ground - at) - Vector2(h * 60.0, 0)
		_put(HIT, foot, Basis(Vector3.UP, h * 1.45))
		var blade := Sculpts.spot_of(_figure, "arma", BLADE, _body)
		var eye := f.camera.transform.origin
		var goal := _end + Vector3(0, 0, 0.72) * (blade.y - _end.y) if f.camera.projection == Camera3D.PROJECTION_ORTHOGONAL else _end.lerp(eye, (blade.y - _end.y) / (eye.y - _end.y))
		return Vector2(goal.x - blade.x, goal.z - blade.z) / S


	## Punto de la figura, llevado por la vista de la camara hasta la altura de `level`.
	func _seen_at(bone: String, inside: Vector3, level: Vector3) -> Vector3:
		if _figure.is_empty(): return spot(0, 38, level.y / S)
		var p := Sculpts.spot_of(_figure, bone, inside, _body)
		if f.camera.projection == Camera3D.PROJECTION_ORTHOGONAL: return Vector3(p.x, level.y, p.z - 0.72 * (p.y - level.y))
		var eye := f.camera.transform.origin
		return eye.lerp(p, (eye.y - level.y) / maxf(eye.y - p.y, 0.01))
