extends RefCounted
## Los que tienen figura de Blender (guias/modelos.md). Mystic Horseman (Pen de Kaiba, K37) escarba,
## coge carrerilla, carga al galope de perfil, se alza y cae sobre la carta con los cascos y el hacha doble por delante.
## Rabid Horseman resopla como un toro, se alza como en su carta, salta y cae clavando la media luna. Battle Ox (Pen K36)
## embiste a la carrera, lanza la carta de una cornada y la parte de un hachazo.

const Body := preload("res://scenes/duel/duel_champions_kit_kaiba.gd")
const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Sculpts := preload("res://scenes/duel/duel_sculpts_kaiba.gd")
const S := Forge.S


## Lo comun de las figuras de Blender: colgarla, posarla en un sitio y saber donde caen sus puntos.
class Sculpted extends Body.Champion:
	const METRE := 60.0                  # unidades de la mesa por metro del modelo
	const FLOOR := 0.222                # suelo del modelo de los centauros
	var _figure := {}


	func _carve(model: String, ground := FLOOR) -> void:
		aim = 0.0                          # el rumbo lo lleva cada una
		_body = f.hub()
		var stand := f.hub(Vector3(0, -ground * METRE, 0) * S, _body)
		stand.scale = Vector3.ONE * METRE * S
		_figure = Sculpts.body(f, model, stand)


	func _set_at(t: float, foot: Vector3, sway: Basis, until: float, ends: float) -> void:
		_stand(t, foot, 118.0, sway, 0.68, until)
		if not _figure.is_empty(): _figure["play"].seek(clampf(t, 0.0, ends - 0.02), true)


	## Lo que hay que correr la figura, tal como esta posada, para que ese punto suyo se vea sobre el blanco.
	func _gap(bone: String, inside: Vector3) -> Vector2:
		var p := Sculpts.spot_of(_figure, bone, inside, _body)
		var eye := f.camera.transform.origin
		var goal := _end + Vector3(0, 0, 0.72) * (p.y - _end.y) if f.camera.projection == Camera3D.PROJECTION_ORTHOGONAL else _end.lerp(eye, (p.y - _end.y) / (eye.y - _end.y))
		return Vector2(goal.x - p.x, goal.z - p.z) / S


	## Lo que hay que subirla para que esos puntos [hueso, dentro] no queden bajo la mesa, que los taparia.
	func _sunk(points: Array) -> float:
		var low := INF
		for p: Array in points: low = minf(low, Sculpts.spot_of(_figure, p[0], p[1], _body).y)
		return maxf(5.0 - low / S, 0.0)


	## Punto de la figura, llevado por la vista de la camara hasta la altura de `level`.
	func _seen_at(bone: String, inside: Vector3, level: Vector3) -> Vector3:
		if _figure.is_empty(): return spot(0, 38, level.y / S)
		var p := Sculpts.spot_of(_figure, bone, inside, _body)
		if f.camera.projection == Camera3D.PROJECTION_ORTHOGONAL: return Vector3(p.x, level.y, p.z - 0.72 * (p.y - level.y))
		var eye := f.camera.transform.origin
		return eye.lerp(p, (eye.y - level.y) / maxf(eye.y - p.y, 0.01))


class Rider extends Sculpted:
	const HIT := 1.30
	const ENDS := 2.5
	const BREAKS := 0.0
	const MODEL := "mystic_horseman"
	const BLADE := Vector3(0, 0.56, 0)  # centro de la hoja, en el hueso del arma
	# El galope, igual que en modelos/mystic_horseman/movimiento.py.
	const LEAVES := 0.40                 # empieza la primera zancada
	const STRIDE := 0.22                 # lo que dura cada una; son tres
	const LANDS := 0.42                  # en que punto de la zancada caen las manos (los pies, en 0)
	const CHARGE := 175.0                # carrera de perfil que quiere tener antes de la carta
	const EDGES := Vector2(322, 728)     # de donde a donde puede correr, a lo ancho
	const STEPS := 28
	# La version corta: escarba deprisa, galopa al doble y se frena al alzarse, para que se vea caer el hacha.
	const BRIEF := [[0.20, 2.4], [0.40, 3.4], [1.00, 2.0], [1.19, 1.3], [1.30, 1.0], [1.42, 0.7], [1.70, 1.2], [2.5, 2.2]]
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
		_carve(MODEL)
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
		_set_at(t, Vector3(foot.x, foot.y, 6), sway, HIT + 0.94, ENDS)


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
		return _gap("arma", BLADE)


## Rabid Horseman: agacha los cuernos y escarba resoplando, se alza como en su carta, salta por encima de la mesa y cae
## sobre el blanco con las manos por delante mientras la media luna baja y se clava.
class Rabid extends Sculpted:
	const HIT := 1.20
	const ENDS := 2.4
	const BREAKS := 0.0
	const MODEL := "rabid_horseman"
	const LEAP := 0.86                   # deja el suelo, igual que en modelos/rabid_horseman/movimiento.py
	const BLADE := Vector3(-0.22, 0.42, -0.11)       # lo mas bajo de la media luna al caer, en el hueso del arma
	const TIP := Vector3(-0.16, 0.66, -0.08)         # lo mas alto de su arco
	const NOSE := Vector3(0, 0.073, 0.245)           # los ollares, en el hueso de la cabeza
	const SNORTS := [0.30, 0.52, 1.52]
	const SCRAPES := [0.33, 0.50]                    # la mano barre el suelo
	# La version corta: escarba deprisa y se frena en el salto, para que se vea bajar la media luna.
	const BRIEF := [[0.24, 2.6], [0.56, 3.2], [0.86, 1.9], [1.07, 1.4], [1.20, 1.0], [1.32, 0.7], [1.62, 1.2], [2.4, 2.1]]
	var _heading := 1.0                  # hacia que lado queda de perfil: 1, derecha
	var _turn_to := 1.5                  # rumbo del salto
	var _stop := Vector2(0, 38)
	var _dust := []                      # [humo, cuando]
	var _arc: MeshInstance3D
	var _crack: MeshInstance3D
	var _rocks: MultiMeshInstance3D
	var _rush := []
	var _shoes := []


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.34, 0.08)))
		_summon(dress, 0.84, Color(1.0, 0.25, 0.10), {"reach": 170.0}, Color(0.30, 0.25, 0.20))
		_carve(MODEL)
		if not _figure.is_empty():          # su pelaje es pardo, no gris
			_figure["skin"].set_shader_parameter("wake", 1.10)
			_figure["skin"].set_shader_parameter("warm", Vector3(1.10, 0.88, 0.68))
			_figure["hair"].set_shader_parameter("lift", 1.25)
		_plan()
		var earth := {"tone": Color(0.36, 0.29, 0.23), "ring": 8.0, "until": 0.12, "life": 0.55, "climb": 16.0, "drift": 34.0, "size": 24.0, "power": 0.55}
		for when: float in SCRAPES:
			_ride(when)
			_dust.append([smoke(26, _seen_at("dpL", Vector3(0, 0.12, 0), Forge.place(at.x, at.y, 4)), earth), when])
		_ride(LEAP)
		_dust.append([smoke(60, _seen_at("tkL", Vector3(0, 0.12, 0), Forge.place(at.x, at.y, 4)), earth.merged({"ring": 14.0, "until": 0.2, "life": 0.7, "drift": 56.0, "size": 32.0}, true)), LEAP])
		for when: float in SNORTS:
			_ride(when)
			_dust.append([smoke(22, _nose(), {"tone": Color(0.72, 0.62, 0.58), "ring": 3.0, "until": 0.10, "life": 0.50, "climb": 14.0, "drift": 34.0, "size": 20.0, "power": 0.85}), when])
		if not _figure.is_empty():
			_arc = _fan(func(u: float) -> Array:
				_ride(lerpf(HIT - 0.13, HIT + 0.01, u))
				var hand := Sculpts.spot_of(_figure, "arma", Vector3(0, 0.10, 0), _body)
				return [hand, (Sculpts.spot_of(_figure, "arma", TIP, _body) - hand).normalized()], 8.0, 31.0, tone.lerp(Color.WHITE, 0.25))
		_crack = _floor(Vector2(210, 210), Base.CRACKS, {"tone": tone})
		_rocks = _chunks(f.box(6.0, 5.0, 5.0, 1.2), 70, {"size": 1.0, "spin": 9.0, "deep": Color(0.10, 0.11, 0.14), "bright": Color(0.55, 0.57, 0.62)})
		for i in 5: _rush.append(laser(0.45 + 0.25 * (i % 3), tone.lerp(Color.WHITE, 0.25 * (i % 3))))
		for i in 2: _shoes.append(f.add(f.ring(8, 1.3), f.ray_paint(tone.lerp(Color.WHITE, 0.4)), Transform3D.IDENTITY, null, false))


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.5, 0.0], [1.6, 6.0], [2.6, -5.0]])


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, HIT + 0.80, ENDS) * _alive())
		_opening(t, HIT + 0.04)
		_round(t, HIT + 0.90)
		_ride(t)
		for puff: Array in _dust: tune(puff[0], {"t": t - puff[1]})
		if not _figure.is_empty(): _figure["skin"].set_shader_parameter("glow", 0.8 + 1.8 * swell(t, 0.18, 0.34, HIT + 0.1, HIT + 0.6))
		if _arc != null: tune(_arc, {"head": clampf((t - HIT + 0.13) / 0.14, 0.0, 1.0) + 2.4 * maxf(t - HIT - 0.01, 0.0), "power": 0.75 * swell(t, HIT - 0.12, HIT - 0.07, HIT + 0.04, HIT + 0.22) * left})
		var u := _flown(t)
		for i in 5:
			var side := (i - 2) * 9.0
			stretch(_rush[i], _air(maxf(u - 0.42, 0.0), 14.0 + 9.0 * (i * 3 % 5), side), _air(maxf(u - 0.10, 0.0), 14.0 + 9.0 * (i * 3 % 5), side))
			Forge.dial(_rush[i], 0.5 * swell(t, LEAP + 0.06, LEAP + 0.14, HIT - 0.04, HIT + 0.08) * left)
		var b := t - HIT
		var low := _end.y <= 0.0            # solo pisa la mesa si el golpe es en la mesa
		for i in 2:
			_shoes[i].transform = Transform3D(Basis.from_scale(Vector3.ONE * lerpf(1.0, 1.5, clampf(b / 0.5, 0.0, 1.0))), _end + Vector3((i * 2 - 1) * 12, 6, (i * 2 - 1) * 8) * S)
			Forge.dial(_shoes[i], 1.4 * swell(b, 0.0, 0.03, 0.14, 0.46) * _alive() if low else 0.0)
		tune(_crack, {"age": maxf(b, 0.0), "open": clampf(b / 0.08, 0.0, 1.0) * (1.0 - smoothstep(0.50, 0.85, b)) * _alive() if low else 0.0})
		tune(_rocks, {"t": b})
		_boom(b, 0.30, 0.02, 54.0, 38.0)


	func _nose() -> Vector3:
		return spot(0, 38, 60) if _figure.is_empty() else Sculpts.spot_of(_figure, "cabeza", NOSE, _body)


	## Parte del salto hecha.
	func _flown(t: float) -> float: return clampf((t - LEAP) / (HIT - LEAP), 0.0, 1.0)


	func _high(u: float) -> float: return 4.0 * u * (1.0 - u) * (26.0 + 0.16 * _far)


	func _air(u: float, height: float, side: float) -> Vector3:
		var p := Vector2(0, 38).lerp(_stop, u) + _way.orthogonal() * side
		return spot(p.x, p.y, height + _high(u))


	func _ride(t: float) -> void:
		var from := Vector2(0, 38)
		var back := (from - _stop).normalized() * 9.0 * swell(t, 0.66, 0.82, LEAP, LEAP + 0.10)        # coge impulso
		var u := _flown(t)
		var foot := from.lerp(_stop, u) + back
		var yaw := lerp_angle(_heading * 0.55, _turn_to, smoothstep(0.16, 0.54, t))
		_set_at(t, Vector3(foot.x, foot.y, 6 + _high(u)), Basis(Vector3.UP, yaw), HIT + 0.94, ENDS)


	## Rumbo y sitio donde cae. Salta hacia el blanco, pero sin darle nunca la espalda ni la cara del todo a quien mira:
	## de perfil es como se entiende el salto. Cae donde haga falta para que la media luna se clave en el blanco.
	func _plan() -> void:
		_heading = signf(_way.x) if absf(_way.x) > 0.2 else (1.0 if at.x > 525.0 else -1.0)      # recto: el cuerpo, hacia el centro
		_turn_to = _heading * clampf(absf(atan2(_way.x, _way.y)), 1.15, 2.0)
		if _figure.is_empty(): return
		for k in 2:
			_set_at(HIT, Vector3(_stop.x, _stop.y, 6), Basis(Vector3.UP, _turn_to), HIT + 0.94, ENDS)
			_stop += _gap("arma", BLADE)


## Battle Ox: agacha los cuernos, escarba y embiste a la carrera; lanza la carta por el aire de una cornada, salta atras
## alzando el hacha y la parte en dos al caer. Los tiempos van igual en modelos/battle_ox/movimiento.py.
class Ox extends Sculpted:
	const HIT := 1.12
	const ENDS := 2.5
	const BREAKS := 0.0
	const MODEL := "battle_ox"
	const RUNS := 0.60                   # echa a correr
	const STEP := 0.13                   # cada paso; son cuatro y el ultimo cae en HIT
	const CHOP := 1.50                   # cae el hacha
	const HORNS := Vector3(0, 0.388, 0.085)          # entre las puntas de los cuernos, en el hueso de la cabeza
	const NOSE := Vector3(0, 0.115, 0.239)
	const EDGE := Vector3(-0.274, 1.0, 0.271)        # mitad del filo, en el hueso del arma
	const SOLE := Vector3(0, 0.12, 0)
	const TIPS := [["cabeza", Vector3(-0.40, 0.36, 0.07)], ["cabeza", Vector3(0.40, 0.36, 0.07)], ["cabeza", Vector3(0, 0.40, 0.09)]]
	const BLADE := [["arma", Vector3(-0.274, 1.0, 0.271)], ["arma", Vector3(-0.05, 1.50, 0.05)], ["arma", Vector3(0, 1.25, 0)]]
	const SCRAPES := [0.36, 0.50]        # el pie barre el suelo
	const SNORTS := [0.32, 0.54, 1.68]
	const LEAVES := 2.28                 # ya se ha ido
	## Version corta, [hasta, velocidad]: pasa deprisa lo de prepararse y se para en lo que importa. Todo al doble,
	## el hacha bajaba en dos fotogramas y no se veia el corte.
	const BRIEF := [[0.30, 2.6], [0.56, 3.4], [1.12, 1.8], [1.42, 1.1], [1.52, 0.8], [1.66, 0.7], [1.95, 1.2], [2.5, 2.0]]
	var _heading := 1.0
	var _turn_to := 1.5
	var _stop := Vector2(0, 38)          # donde da la cornada
	var _land := Vector2(0, 38)          # donde cae al dar el hachazo
	var _up := Vector2(6, 6)             # altura en la cornada y en el hachazo
	var _dust := []                      # [humo, cuando]
	var _arc: MeshInstance3D
	var _crack: MeshInstance3D
	var _rocks: MultiMeshInstance3D
	var _prey: MeshInstance3D
	var _roll := 0.0
	var _rush := []
	var _cut := []
	var _butt: MeshInstance3D            # onda de la cornada
	var _chips: MultiMeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.20, 0.07)))
		_summon(dress, 0.86, Color(1.0, 0.30, 0.10), {"reach": 170.0}, Color(0.28, 0.22, 0.18))
		_carve(MODEL, 0.0)
		if not _figure.is_empty():          # piel parda y armadura roja
			_figure["skin"].set_shader_parameter("wake", 1.45)
			_figure["skin"].set_shader_parameter("warm", Vector3(1.06, 0.92, 0.82))
			_figure["skin"].set_shader_parameter("enamel", 0.40)
			_figure["skin"].set_shader_parameter("gloss", 0.45)
		_plan()
		var earth := {"tone": Color(0.34, 0.28, 0.23), "ring": 8.0, "until": 0.12, "life": 0.55, "climb": 16.0, "drift": 34.0, "size": 24.0, "power": 0.55}
		for when: float in SCRAPES: _puff(26, "pieR", when, earth)
		for k in 4: _puff(24, "pieL" if k % 2 == 0 else "pieR", RUNS + STEP * (k + 1), earth.merged({"life": 0.45, "size": 22.0, "power": 0.45}, true))
		_puff(50, "pieR", RUNS + 0.04, earth.merged({"ring": 14.0, "until": 0.2, "life": 0.7, "drift": 56.0, "size": 32.0}, true))
		for when: float in SNORTS:
			_ride(when)
			_dust.append([smoke(22, _nose(), {"tone": Color(0.72, 0.62, 0.58), "ring": 3.0, "until": 0.10, "life": 0.50, "climb": 14.0, "drift": 34.0, "size": 20.0, "power": 0.85}), when])
		if not _figure.is_empty():
			_arc = _fan(func(u: float) -> Array:
				_ride(lerpf(CHOP - 0.09, CHOP, u))
				var hand := Sculpts.spot_of(_figure, "arma", Vector3(0, 0.10, 0), _body)
				return [hand, (Sculpts.spot_of(_figure, "arma", EDGE, _body) - hand).normalized()], 24.0, 53.0, tone.lerp(Color.WHITE, 0.25))
		_crack = _floor(Vector2(200, 200), Base.CRACKS, {"tone": tone})
		_rocks = _chunks(f.box(6.0, 5.0, 5.0, 1.2), 64, {"size": 0.95, "spin": 9.0, "deep": Color(0.10, 0.11, 0.14), "bright": Color(0.55, 0.57, 0.62)})
		for i in 6: _rush.append(laser(0.5 + 0.25 * (i % 3), tone.lerp(Color.WHITE, 0.25 * (i % 3))))
		_cut = [laser(4.0, tone), laser(1.3, tone.lerp(Color.WHITE, 0.85))]
		_butt = f.add(f.ring(20, 1.4), f.ray_paint(tone.lerp(Color.WHITE, 0.4)), Transform3D.IDENTITY, null, false)
		_chips = sparks(80, _end + Vector3(0, 12, 0) * S, {"until": 0.06, "life": 0.45, "reach": 90.0, "spread": 1.0, "tone": tone, "power": 0.9})


	func _puff(many: int, foot: String, when: float, look: Dictionary) -> void:
		_ride(when)
		_dust.append([smoke(many, _seen_at(foot, SOLE, Forge.place(at.x, at.y, 4)), look), when])


	## La parte por donde pasa el filo: a lo largo de hacia donde mira.
	func take(art: Texture2D, roll: float) -> void:
		_prey = f.card(art)
		_roll = roll
		tune(_prey, {"still": 1.0, "edge": tone})
		var ahead := _ahead_()
		_slice(art, roll, [[atan2(ahead.y, ahead.x) - roll + PI / 2, 0.0]])


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, CHOP + 0.50, ENDS) * _alive())
		_opening(t, HIT + 0.04)
		_round(t, CHOP + 0.60)
		_ride(t)
		for puff: Array in _dust: tune(puff[0], {"t": t - puff[1]})
		if not _figure.is_empty(): _figure["skin"].set_shader_parameter("glow", 0.8 + 1.8 * swell(t, 0.22, 0.40, CHOP, CHOP + 0.5))
		if _arc != null: tune(_arc, {"head": clampf((t - CHOP + 0.09) / 0.10, 0.0, 1.0) + 2.4 * maxf(t - CHOP - 0.01, 0.0), "power": 0.80 * swell(t, CHOP - 0.08, CHOP - 0.05, CHOP + 0.05, CHOP + 0.22) * left})
		var u := _ran(t)
		for i in 6:
			var side := (i - 2.5) * 10.0
			stretch(_rush[i], _trail(maxf(u - 0.50, 0.0), 12.0 + 11.0 * (i * 3 % 5), side), _trail(maxf(u - 0.12, 0.0), 12.0 + 11.0 * (i * 3 % 5), side))
			Forge.dial(_rush[i], 0.5 * swell(t, RUNS + 0.12, RUNS + 0.22, HIT - 0.04, HIT + 0.08) * left)
		var b := t - HIT
		_butt.transform = Transform3D(Basis.from_scale(Vector3.ONE * lerpf(0.5, 1.9, sqrt(clampf(b / 0.30, 0.0, 1.0)))), _end + Vector3(0, 9, 0) * S)
		Forge.dial(_butt, 1.2 * swell(b, 0.0, 0.03, 0.10, 0.30) * _alive())
		tune(_chips, {"t": b})
		if _prey != null:                    # da una vuelta entera en el aire y cae justo bajo el hacha
			var fly := clampf(b / (CHOP - HIT), 0.0, 1.0)
			var ahead := _ahead_()
			_prey.visible = struck and fly < 1.0 and not held
			_prey.transform = Transform3D(Basis(Vector3(ahead.y, 0, -ahead.x), -TAU * fly) * Basis(Vector3.UP, -_roll), Forge.place(_ground.x, _ground.y, 5 + 74 * sin(fly * PI)))
			tune(_prey, {"dim": 0.95})
		var c := t - CHOP
		var low := _end.y <= 0.0            # solo raja la mesa si el golpe es en la mesa
		tune(_crack, {"age": maxf(c, 0.0), "open": clampf(c / 0.08, 0.0, 1.0) * (1.0 - smoothstep(0.46, 0.80, c)) * _alive() if low else 0.0})
		tune(_rocks, {"t": c})
		for i in 2:
			stretch(_cut[i], _along(-46.0), _along(62.0))
			Forge.dial(_cut[i], [0.5, 1.0][i] * swell(c, -0.01, 0.02, 0.12, 0.30) * _alive() if low else 0.0)
		_boom(c, 0.28, 0.0, 44.0, 32.0)


	func _nose() -> Vector3:
		return spot(0, 38, 60) if _figure.is_empty() else Sculpts.spot_of(_figure, "cabeza", NOSE, _body)


	## Hacia donde mira al golpear, en la mesa.
	func _ahead_() -> Vector2: return Vector2(sin(_turn_to), cos(_turn_to))


	## Punto de la linea del tajo, a `far` del centro de la carta.
	func _along(far: float) -> Vector3:
		var p := _ground + _ahead_() * far
		return Forge.place(p.x, p.y, 7)


	## Parte de la carrera hecha.
	func _ran(t: float) -> float: return pow(clampf((t - RUNS) / (HIT - RUNS), 0.0, 1.0), 1.12)


	func _trail(u: float, height: float, side: float) -> Vector3:
		var p := Vector2(0, 38).lerp(_stop, u) + (_stop - Vector2(0, 38)).normalized().orthogonal() * side
		return spot(p.x, p.y, height)


	func _ride(t: float) -> void:
		var from := Vector2(0, 38)
		var back := (from - _stop).normalized() * 9.0 * swell(t, 0.24, 0.44, RUNS, RUNS + 0.14)        # recula al agacharse
		var hop := smoothstep(HIT + 0.03, CHOP - 0.10, t)
		var foot := from.lerp(_stop, _ran(t)).lerp(_land, hop) + back
		var yaw := lerp_angle(_heading * 0.55, _turn_to, smoothstep(0.14, 0.46, t))
		_set_at(t, Vector3(foot.x, foot.y, lerpf(lerpf(6.0, _up.x, _ran(t)), _up.y, hop)), Basis(Vector3.UP, yaw), LEAVES, ENDS)


	## Rumbo y los dos sitios: donde los cuernos tocan el blanco y donde el filo cae sobre el. Corre en linea recta, y
	## nunca del todo de frente ni de espaldas a quien mira: asi se entiende la embestida.
	func _plan() -> void:
		_heading = signf(_way.x) if absf(_way.x) > 0.2 else (1.0 if at.x > 525.0 else -1.0)
		_turn_to = _heading * clampf(absf(atan2(_way.x, _way.y)), 1.15, 2.0)
		if _figure.is_empty(): return
		for k in 3:
			_set_at(HIT, Vector3(_stop.x, _stop.y, _up.x), Basis(Vector3.UP, _turn_to), LEAVES, ENDS)
			_up.x += _sunk(TIPS)
			_set_at(HIT, Vector3(_stop.x, _stop.y, _up.x), Basis(Vector3.UP, _turn_to), LEAVES, ENDS)
			_stop += _gap("cabeza", HORNS)
		_land = _stop
		for k in 3:
			_set_at(CHOP, Vector3(_land.x, _land.y, _up.y), Basis(Vector3.UP, _turn_to), LEAVES, ENDS)
			_up.y += _sunk(BLADE)
			_set_at(CHOP, Vector3(_land.x, _land.y, _up.y), Basis(Vector3.UP, _turn_to), LEAVES, ENDS)
			_land += _gap("arma", EDGE)
