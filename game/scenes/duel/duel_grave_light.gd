extends "res://scenes/duel/duel_fx_layer.gd"
## Ataque moderno (Yugi y Kaiba): la carta rota no aparece sin mas en el cementerio. Sus trozos se
## vuelven motas de luz que viajan en arco hasta el cementerio de su dueño, dibujan alli el
## borde de la carta y la rellenan de abajo arriba con un destello (boceto: Pen, marco 199).
##
## Mientras viaja la luz, el cementerio se sigue viendo como estaba (`veil`, lo lee
## replay_viewer.gd); al rellenarse la carta se quita el velo y queda la de verdad.
## Version corta: recto y rapido. Original: con attack_style "original" no se rompe nada.

const MOTES := 26
const FULL := {"gather": 0.22, "fly": 0.75, "trace": 0.26, "fill": 0.3, "flash": 0.3}
const SHORT := {"gather": 0.0, "fly": 0.28, "trace": 0.0, "fill": 0.12, "flash": 0.18}
const AUTO_FULL := 2               # en "auto", cuantas van enteras en cada duelo
const LATE := 4.0                  # espera maxima a que el motor la meta en el cementerio

var style := "auto"                # LauncherSettings.monster_attacks: "auto", "full", "short", "off"
var veil := [{}, {}]               # por dueño: {"count", "top"} del cementerio antes de la luz
var _trips: Array = []             # {p, card, quad, at, wait, age, full, seed, count}
var _tint := GOLD                  # Kaiba: duel_grave_kaiba.gd
var _warmth := Color(1.0, 0.92, 0.75)
var _whole := 0                    # luces enteras ya vistas en este duelo


func _init() -> void:
	super()
	name = "GraveLight"
	z_index = 52                   # sobre la mesa y las roturas, bajo las cifras


func attach(visual: Node2D) -> void:
	_visual = visual
	reset()


func reset() -> void:
	_trips.clear()
	veil = [{}, {}]
	_whole = 0
	_refresh()


func busy() -> bool:
	return not _trips.is_empty()


## Una carta rota en `quad` (pantalla) va al cementerio de `owner` tras `wait` segundos. La luz sale
## a `off` de su centro; `length` fuerza la version corta (0) o la entera (1). Devuelve el viaje.
func send(owner: int, card: int, quad: PackedVector2Array, wait: float, off := Vector2.ZERO, length := -1) -> Dictionary:
	if _visual == null or card < 0 or quad.size() != 4: return {}
	owner &= 1
	if veil[owner].is_empty():
		var grave: Dictionary = _visual.table.piles[owner][DuelMem.LOC_GRAVE]
		veil[owner] = {"count": int(grave["count"]), "top": int(grave["top"])}
		_visual.table.revision += 1
	var full := style == "full" or (style == "auto" and _whole < AUTO_FULL)
	if length >= 0: full = length == 1
	elif full and style == "auto": _whole += 1
	# Con cuantas cartas estara ya en el cementerio de verdad.
	var count: int = veil[owner]["count"] + 1 + _trips.filter(func(trip: Dictionary) -> bool: return trip["p"] == owner).size()
	var trip := {"p": owner, "card": card, "quad": quad, "at": _middle(quad) + off, "wait": wait, "age": 0.0,
		"full": full, "seed": randi(), "count": count}
	_trips.append(trip)
	_refresh()
	return trip


func _process(delta: float) -> void:
	if _visual == null or _trips.is_empty(): return
	delta = NativeClock.ticks(delta) / NativeClock.HZ
	for trip: Dictionary in _trips: trip["age"] += delta
	_trips = _trips.filter(_going)
	for p in 2:
		if veil[p].is_empty() or _trips.any(func(trip: Dictionary) -> bool: return trip["p"] == p and not _filled(trip)): continue
		veil[p] = {}
		_visual.table.revision += 1
	_refresh()


## Sigue mientras brilla y, despues, hasta que el motor la deja en el cementerio: si no, se veria
## vacio un momento.
func _going(trip: Dictionary) -> bool:
	var end: float = trip["wait"] + _total(trip)
	if trip["age"] < end: return true
	return trip["age"] < end + LATE and int(_visual.table.piles[trip["p"]][DuelMem.LOC_GRAVE]["count"]) < int(trip["count"])


func _plan(trip: Dictionary) -> Dictionary:
	return FULL if trip["full"] else SHORT


func _total(trip: Dictionary) -> float:
	return length(trip) + _plan(trip)["flash"]


## Segundos desde que sale la luz hasta que la carta esta entera.
func length(trip: Dictionary) -> float:
	var plan := _plan(trip)
	return plan["gather"] + plan["fly"] + plan["trace"] + plan["fill"]


## Ya se ve la carta entera en el cementerio: el velo sobra.
func _filled(trip: Dictionary) -> bool:
	return trip["age"] - trip["wait"] >= length(trip)


## Carta en la cima del cementerio, en pantalla.
func _grave_quad(p: int) -> PackedVector2Array:
	var count := int(veil[p].get("count", _visual.table.piles[p][DuelMem.LOC_GRAVE]["count"])) + 1
	if _visual.piles != null: _visual.piles.expect(p, DuelMem.LOC_GRAVE)
	var at: Vector2 = _visual.pile_spot(p, DuelMem.LOC_GRAVE, count - 1, count)
	return _quad({"at": at, "roll": PI if p == 1 else 0.0})


# --- dibujo ------------------------------------------------------------------------------------

func _draw_face() -> void:
	for trip: Dictionary in _trips:
		var plan := _plan(trip)
		var t: float = trip["age"] - trip["wait"]
		var fill: float = t - plan["gather"] - plan["fly"] - plan["trace"]
		if fill <= 0.0: continue
		# Se rellena de abajo arriba; luego queda la del cementerio y se va el brillo.
		var k := clampf(fill / plan["fill"], 0.0, 1.0)
		var top := 1.0 - ease(k, 0.6)
		_part(_rows(_grave_quad(trip["p"]), top, 1.0), top, CardDB.card_texture(int(trip["card"])), _warmth)


func _draw_shine() -> void:
	for trip: Dictionary in _trips:
		var t: float = trip["age"] - trip["wait"]
		if t < 0.0: continue
		var plan := _plan(trip)
		var tone := _tint
		var quad := _grave_quad(trip["p"])
		var goal := _middle(quad)
		_rng.seed = trip["seed"]
		_draw_motes(trip, t, plan, goal, tone)
		var after: float = t - plan["gather"] - plan["fly"]
		if after < 0.0: continue
		# Borde de la carta trazado por la luz.
		var trace := 1.0 if plan["trace"] <= 0.0 else clampf(after / plan["trace"], 0.0, 1.0)
		var fill: float = after - plan["trace"]
		var fade := 1.0 - clampf((fill - plan["fill"]) / plan["flash"], 0.0, 1.0)
		if fade <= 0.0: continue
		_outline(quad, trace, Color(tone, 0.85 * fade))
		if fill > 0.0:
			var k := clampf(fill / plan["fill"], 0.0, 1.0)
			var edge := 1.0 - ease(k, 0.6)
			if k < 1.0:
				var a := quad[3].lerp(quad[0], 1.0 - edge)
				var b := quad[2].lerp(quad[1], 1.0 - edge)
				_shine.draw_line(a, b, Color(1, 0.95, 0.8, 0.9), 2.4, true)
				_blob(_shine, (a + b) / 2.0, Vector2(70, 26), Color(tone, 0.55))
			# Destello al completarse.
			var flash := clampf((fill - plan["fill"] * 0.7) / (plan["fill"] * 0.3 + plan["flash"]), 0.0, 1.0)
			if flash > 0.0:
				var glow := sin(flash * PI)
				Paint.glow(_shine, quad, tone, glow)
				_blob(_shine, goal, Vector2(150, 150) * _near(goal), Color(tone, 0.6 * glow))


## Motas: salen de los trozos, se juntan un poco y vuelan en arco (recto en la corta).
func _draw_motes(trip: Dictionary, t: float, plan: Dictionary, goal: Vector2, tone: Color) -> void:
	var quad: PackedVector2Array = trip["quad"]
	var from: Vector2 = trip["at"]
	var lift := Vector2(0, -minf(150.0, 60.0 + from.distance_to(goal) * 0.35)) if trip["full"] else Vector2.ZERO
	var bend := from.lerp(goal, 0.5) + lift
	for i in MOTES:
		var uv := Vector2(_rng.randf(), _rng.randf())
		var start := quad[0].lerp(quad[1], uv.x).lerp(quad[3].lerp(quad[2], uv.x), uv.y)
		var lag := _rng.randf_range(0.0, 0.5)
		var size := _rng.randf_range(8.0, 20.0)
		var sway := _rng.randf_range(-1.0, 1.0) * (44.0 if trip["full"] else 14.0)
		var gather := 1.0 if plan["gather"] <= 0.0 else clampf(t / plan["gather"], 0.0, 1.0)
		var fly := clampf((t - plan["gather"]) / plan["fly"] * 1.3 - lag * 0.6, 0.0, 1.0)   # cada una a su paso, en hilera
		if fly >= 1.0: continue
		var alpha := gather * (1.0 - smoothstep(0.85, 1.0, fly))
		var here := _along(start.lerp(from, 0.35 * gather), bend, goal, ease(fly, 0.55), sway)
		if fly > 0.0:
			var back := _along(start.lerp(from, 0.35 * gather), bend, goal, ease(maxf(fly - 0.05, 0.0), 0.55), sway)
			_shine.draw_line(back, here, Color(tone, 0.45 * alpha), size * 0.22, true)
		_spark(here, size, Color(tone, alpha))


static func _along(a: Vector2, bend: Vector2, b: Vector2, k: float, sway: float) -> Vector2:
	var point := a.lerp(bend, k).lerp(bend.lerp(b, k), k)
	var side := (b - a).orthogonal().normalized()
	return point + side * sway * sin(k * PI)


## Borde de la carta trazado desde abajo por los dos lados a la vez, hasta cerrarse arriba.
func _outline(quad: PackedVector2Array, k: float, color: Color) -> void:
	var low := (quad[3] + quad[2]) / 2.0
	for side: Array in [[low, quad[3], quad[0], (quad[0] + quad[1]) / 2.0], [low, quad[2], quad[1], (quad[0] + quad[1]) / 2.0]]:
		var path := PackedVector2Array(side)
		var lengths := [path[0].distance_to(path[1]), path[1].distance_to(path[2]), path[2].distance_to(path[3])]
		var left: float = (lengths[0] + lengths[1] + lengths[2]) * k
		var points := PackedVector2Array([path[0]])
		for j in 3:
			if left <= 0.0: break
			var step := minf(left / maxf(lengths[j], 0.001), 1.0)
			points.append(path[j].lerp(path[j + 1], step))
			left -= lengths[j]
		if points.size() < 2: continue
		_shine.draw_polyline(points, Color(color, color.a * 0.35), 6.0, true)
		_shine.draw_polyline(points, color, 1.8, true)
		_spark(points[points.size() - 1], 18.0, Color(color, color.a))


## Franja de la carta de `top` a `low` (0 = borde de arriba, 1 = el de abajo).
static func _rows(quad: PackedVector2Array, top: float, low: float) -> PackedVector2Array:
	return PackedVector2Array([quad[0].lerp(quad[3], top), quad[1].lerp(quad[2], top), quad[1].lerp(quad[2], low), quad[0].lerp(quad[3], low)])


## La parte de abajo de la carta, desde `top`, con su textura en su sitio.
func _part(sub: PackedVector2Array, top: float, texture: Texture2D, tint: Color) -> void:
	if texture == null: return
	const CELLS := 6
	for y in CELLS:
		for x in CELLS:
			var points := PackedVector2Array()
			var uvs := PackedVector2Array()
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var cell := (Vector2(x, y) + corner) / CELLS
				uvs.append(Vector2(cell.x, lerpf(top, 1.0, cell.y)))
				points.append(sub[0].lerp(sub[1], cell.x).lerp(sub[3].lerp(sub[2], cell.x), cell.y))
			_face.draw_primitive(points, PackedColorArray([tint, tint, tint, tint]), uvs, texture)
