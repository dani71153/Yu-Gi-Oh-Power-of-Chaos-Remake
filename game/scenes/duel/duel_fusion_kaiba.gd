extends "res://scenes/duel/duel_fusion_fx.gd"
## Fusion en el juego de Kaiba (Pen de Kaiba, K13): los materiales se conectan a un reactor
## hexagonal, sus datos caen en espiral al nucleo, este estalla con la silueta del monstruo y la
## carta se completa. Espera en el nucleo hasta que se elige su postura. Mientras se deshacen, los
## materiales se reimprimen en el cementerio. Los avisos y los tramos son los de duel_fusion_fx.gd.

const Digital := preload("res://scenes/duel/duel_digital.gd")
const QUICK := 1.7                 # version corta
const HEART := Vector2(525, 312)
const REACH := 112.0
const SMALL := 76.0                # ancho de los materiales y de la carta final
const LARGE := 172.0
const BIRTH := Vector2(525, 296)
const PARTING := MELT * 0.55       # tic en que los materiales empiezan a deshacerse
const PRINTED := 70.0              # tic en que el primero esta entero en el cementerio
const NEXT := 5.0                  # y tics hasta el siguiente

var counted := false                # el visor de materiales (duel_fusion_visor.gd) ya lleva la cuenta
var brief := false
var light: Node2D                  # duel_grave_kaiba.gd; sin el ataque moderno no hay
var _holo: Node2D


func _init() -> void:
	super()
	_holo = _layer(_draw_holo, false)
	_holo.material = Digital.light_material()
	move_child(_holo, _shine.get_index())


func _refresh() -> void:
	super()
	_holo.queue_redraw()


func _pace() -> float:
	return QUICK if brief else 1.0


func _tick() -> float:
	return super() * _pace()


func _notice(what: String, p: int, object: Dictionary, count: int) -> int:
	if what == "move": _to_grave(object)
	return ceili(super(what, p, object, count) / (_pace() if what in ["fuse", "land"] else 1.0))


func _take(p: int, object: Dictionary) -> void:
	var before := _orbit.size()
	super(p, object)
	if _orbit.size() > before: _orbit.back()["card"] = int(object["card"])


## El motor ya mete el material en el cementerio (`event`), pero aun se ve entero en el reactor: su
## copia no sale hacia alli hasta que se deshace. Si otra carta lo saca del juego, no hay copia.
func _to_grave(event: Dictionary) -> void:
	if light == null or _orbit.is_empty() or not _orbit.back().has("card") or _orbit.back().has("trip"): return
	var goal: Array = event.get("dst", [])
	if goal.size() < 2 or int(goal[1]) != DuelMem.LOC_GRAVE: return
	_orbit.back()["trip"] = light.send(int(goal[0]), _orbit.back()["card"], _orbit.back()["from"], LOST, Vector2.ZERO, 0 if brief else 1)


## El rival presenta a su Dragon Definitivo antes de fundirlo, y a 2x su voz ocupa el doble de tics:
## mientras habla, ni los materiales ni sus copias se dan por perdidos.
func _watch() -> void:
	super()
	if _state != "spin" or _visual.active.get("mode", "") != "portrait_native": return
	_clock = minf(_clock, 1.0)
	for card: Dictionary in _orbit:
		if card.has("trip"): card["trip"]["wait"] = card["trip"]["age"] + LOST


## Con todos en su puesto ya se sabe de donde salen y cuando: acaban de imprimirse segun se deshacen.
func _fuse(event: Dictionary) -> void:
	super(event)
	for i in _orbit.size():
		var trip: Dictionary = _orbit[i].get("trip", {})
		if trip.is_empty(): continue
		trip["at"] = _post(i)
		trip["wait"] = trip["age"] + (PRINTED + NEXT * i) / NativeClock.HZ / _pace() - light.length(trip)


func _mark(p: int, object: Dictionary) -> Dictionary:
	var mark := super(p, object)
	if not mark.is_empty(): mark["color"] = Digital.CYAN
	return mark


# --- postura -----------------------------------------------------------------------------------

## Puesto de cada material: dos a los lados, tres en triangulo.
func _post(i: int) -> Vector2:
	if _orbit.size() <= 2: return HEART + Vector2(-138.0 if i == 0 else 138.0, -6)
	return HEART + Vector2.from_angle(-PI / 2.0 - i * TAU / _orbit.size()) * Vector2(1.14, 1.0) * REACH


func _orbit_quad(i: int, _back := 0.0) -> PackedVector2Array:
	var at := _post(i) + Vector2(0, 2.0 * sin(_time * 2.4 + i * 2.0))
	var quad := Digital.facing(at, SMALL if _orbit.size() > 2 else SMALL * 1.25)
	var join := clampf(float(_orbit[i]["age"]) / JOIN, 0.0, 1.0)
	return _between(_orbit[i]["from"], quad, smoothstep(0.0, 1.0, join)) if join < 1.0 else quad


## Cuanto se ha deshecho ya cada material, 0-1.
func _drained() -> float:
	return clampf((_tick() - PARTING) / (BLANK - PARTING), 0.0, 1.0) if _state == "fuse" else 0.0


func _final_quad() -> PackedVector2Array:
	var tick := _tick()
	var pop := clampf((tick - REVEAL) / 6.0, 0.0, 1.0)
	var away := smoothstep(SHRINK, FUSE_TICKS, tick)
	var width := LARGE * (0.86 if tick < REVEAL else 1.0 + 0.1 * (1.0 - pop) * (1.0 - pop)) * lerpf(1.0, 0.06, away)
	return Digital.facing(BIRTH.lerp(HEART, away), width)


func _fall_quad() -> PackedVector2Array:
	var start := IMPACT - DROP
	var t := clampf(_tick() / start, 0.0, 1.0)
	if t >= 1.0: return _quad(_fall())
	return _between(Digital.facing(HEART, 9.0, _born["roll"] != 0.0), _quad(_fall()), 1.0 - (1.0 - t) * (1.0 - t))


# --- dibujo ------------------------------------------------------------------------------------

func _draw_light() -> void:
	for mark: Dictionary in _marks: _blob(_light, _middle(mark["quad"]), Vector2(180, 200), Color(Digital.CYAN, 0.45 * float(mark["rise"])))
	if _spinning():
		var seen := minf(_clock / 0.3, 1.0) if _state == "spin" else 1.0
		_blob(_light, HEART, Vector2(420, 360), Color(Digital.CYAN, 0.4 * seen))
		_draw_links(seen * (1.0 - _drained()))
	if _state == "fuse":
		var tick := _tick()
		if tick >= BLANK - 8.0 and tick < SHRINK:
			var power := smoothstep(BLANK - 8.0, BLANK, tick) * (1.0 - smoothstep(REVEAL, SHRINK, tick))
			_blob(_light, BIRTH, Vector2(560, 560), Color(Digital.CYAN, 0.7 * power))
			_draw_streaks(tick, power)
		if tick >= REVEAL: _blob(_light, BIRTH, Vector2(560, 560), Color(Digital.CYAN, 0.55 * (1.0 - smoothstep(SHRINK, FUSE_TICKS, tick))))
	if _state == "fall" and _tick() > 2.0: _blob(_light, _middle(_fall_quad()), Vector2(190, 210), Color(Digital.CYAN, 0.5))
	if not _after.is_empty():
		var t: float = _after["age"] / SETTLE
		Digital.wave(_light, Vector2(_after["goal"].x, 360.0 if _after["p"] == 0 else 240.0), lerpf(20.0, 170.0, 1.0 - pow(1.0 - t, 2.0)), 42.0, 26.0, Digital.CYAN, 1.0 - t)


## Conexiones entre los materiales y con el nucleo, con pulsos que las recorren.
func _draw_links(power: float) -> void:
	if power <= 0.0: return
	for i in _orbit.size():
		var from := _middle(_orbit_quad(i))
		var links := [HEART]
		if _orbit.size() > 2 or i == 0: links.append(_middle(_orbit_quad((i + 1) % _orbit.size())))
		for to: Vector2 in links:
			if from.distance_to(to) < 30.0: continue
			Digital.neon(_light, PackedVector2Array([from, to]), Color(Digital.ICE if to != HEART else Digital.CYAN, 0.8 * power), 1.5)
			for k in 3:
				var run := fposmod(_time * 0.9 + k / 3.0, 1.0)
				_light.draw_line(from.lerp(to, run), from.lerp(to, minf(run + 0.07, 1.0)), Color(1, 1, 1, power * sin(run * PI)), 3.0, true)


## Rayas que salen del nucleo al estallar.
func _draw_streaks(tick: float, power: float) -> void:
	_rng.seed = 12
	var run := clampf((tick - BLANK + 8.0) / (REVEAL - BLANK + 8.0), 0.0, 1.0)
	for i in 80:
		var ray := Vector2.from_angle(_rng.randf() * TAU)
		var speed := _rng.randf_range(0.7, 1.6)
		var near := 70.0 + 190.0 * run * speed
		var tone := Color(Color.WHITE if i % 3 == 0 else Digital.CYAN, power * _rng.randf_range(0.35, 1.0))
		_light.draw_line(BIRTH + ray * near, BIRTH + ray * (near + _rng.randf_range(24, 130)), tone, _rng.randf_range(0.8, 2.4), true)


func _draw_face() -> void:
	for mark: Dictionary in _marks:
		Paint.card(_face, mark["quad"], mark["texture"])
		Paint.glow(_face, mark["quad"], Digital.CYAN, 0.9 * float(mark["rise"]))
	var cubes := Digital.Batch.new()
	if _spinning():
		var k := _drained()
		for i in _orbit.size():
			var quad := _orbit_quad(i)
			if k <= 0.0:
				Paint.shade(_face, quad, Vector2(3, 6), 0.5)
				Paint.card(_face, quad, _orbit[i]["texture"])
				Paint.glow(_face, quad, Digital.CYAN, 0.9)
				continue
			_draw_draining(quad, _orbit[i]["texture"], k, i)
			var from := _middle(quad)
			var way := HEART - from
			var bend := from + way * 0.5 + way.orthogonal() * 0.62
			Digital.stream(cubes, _orbit[i]["texture"], from, bend, HEART, smoothstep(0.55, 1.0, k), smoothstep(0.0, 0.4, k), 110, 24.0, 4.8, 20 + i, Digital.CYAN)
	if _state == "fuse": _draw_birth_card(cubes)
	if _state in ["orb", "fuse", "fall"]: _add_waiting(cubes)
	cubes.flush(_face)
	if _state == "fall":
		var quad := _fall_quad()
		var power := 1.0 if not _born["hit"] else _fade(_after.get("age", 1.0), 0.2)
		Paint.card(_face, quad, _born["texture"])
		Paint.glow(_face, quad, Digital.CYAN, power)
	var mine := _marks.filter(func(mark: Dictionary) -> bool: return mark["p"] == 0 and not mark["leaving"])
	if _total > 1 and not mine.is_empty() and not counted:
		_draw_count(TEXT.get(Assets.lang, TEXT["e"]), mini(mine.size(), _total), _total, _above(Vector2(525, 300), 180.0), Digital.CYAN, mine[0]["rise"])


## Lo que queda de un material mientras sus datos se van: se borra por piezas de arriba abajo.
func _draw_draining(quad: PackedVector2Array, texture: Texture2D, k: float, i: int) -> void:
	_rng.seed = 70 + i
	var colors := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	var step := Vector2(1.0 / 14.0, 1.0 / 20.0)
	for y in 20:
		for x in 14:
			if _rng.randf() * 0.35 + y / 20.0 * 0.6 < k * 1.02: continue
			var points := PackedVector2Array()
			var uvs := PackedVector2Array()
			for corner: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2(0, 1)]:
				var uv := (Vector2(x, y) + corner) * step
				uvs.append(uv)
				points.append(Digital.spot(quad, uv.x, uv.y))
			_face.draw_primitive(points, colors, uvs, texture)


func _draw_birth_card(cubes: Digital.Batch) -> void:
	var tick := _tick()
	if tick < BLANK - 8.0: return
	var quad := _final_quad()
	var middle := _middle(quad)
	if tick < REVEAL:
		Digital.slice(_face, quad, _born["texture"], 0.0, 1.0, Color(0.10, 0.22, 0.32, 0.8 * smoothstep(BLANK - 8.0, BLANK, tick)))
	else:
		var away := smoothstep(SHRINK, FUSE_TICKS, tick)
		Paint.shade(_face, quad, Vector2(4, 8), 0.6 * (1.0 - away))
		Paint.card(_face, quad, _born["texture"], Color(1, 1, 1, 1.0 - smoothstep(0.75, 1.0, away)))
		Paint.glow(_face, quad, Digital.ICE, 1.0 - away)
	# Los cubos salen con el estallido y vuelven al nucleo con la carta.
	var out := 1.0 - pow(1.0 - clampf((tick - BLANK + 8.0) / 24.0, 0.0, 1.0), 2.0)
	var back := smoothstep(SHRINK, FUSE_TICKS, tick)
	var colors := Digital.palette(_born["texture"])
	_rng.seed = 5
	for i in 110:
		var ray := Vector2.from_angle(_rng.randf() * TAU + 0.12 * _time) * Vector2(1.08, 0.85)
		var reach := lerpf(60.0, _rng.randf_range(135, 270), out) * (1.0 - back)
		cubes.cube(middle + ray * reach, _rng.randf_range(1.0, 4.4), Color(colors[_rng.randi() % colors.size()].lerp(Digital.CYAN, 0.45), 0.95 * out * (1.0 - 0.5 * back)))


## Fuerza del nucleo en el que espera el monstruo.
func _waiting() -> float:
	match _state:
		"fuse": return smoothstep(SHRINK, FUSE_TICKS, _tick())
		"orb": return 1.0
		"fall": return 1.0 - clampf(_tick() / (IMPACT - DROP), 0.0, 1.0)
	return 0.0


func _add_waiting(cubes: Digital.Batch) -> void:
	var power := _waiting()
	if power <= 0.0 or not _born.has("texture"): return
	var colors := Digital.palette(_born["texture"])
	_rng.seed = 21
	for i in 40:
		var angle := _rng.randf() * TAU + _time * _rng.randf_range(0.8, 2.4)
		var reach := _rng.randf_range(30, 62) * power
		cubes.cube(HEART + Vector2(cos(angle) * reach, sin(angle) * reach * 0.7), _rng.randf_range(1.2, 3.4), Color(colors[_rng.randi() % colors.size()].lerp(Digital.CYAN, 0.45), power))


func _draw_holo() -> void:
	if _state != "fuse": return
	var tick := _tick()
	if tick < BLANK - 8.0 or tick >= REVEAL + 8.0: return
	var power := smoothstep(BLANK - 8.0, BLANK, tick) * (1.0 - smoothstep(REVEAL, REVEAL + 8.0, tick))
	Digital.slice(_holo, _final_quad(), _born["texture"], 0.0, 1.0, Color(Digital.ICE * 1.5, power))


func _draw_shine() -> void:
	for mark: Dictionary in _marks: Digital.brackets(_shine, mark["quad"], Color(1, 1, 1, 0.9 * float(mark["rise"])), 1.4, 0.2, 0.1)
	if _spinning():
		var k := _drained()
		var seen := minf(_clock / 0.3, 1.0) if _state == "spin" else 1.0
		_draw_core(HEART, (26.0 + 12.0 * k) * seen, seen)
		for i in _orbit.size():
			var quad := _orbit_quad(i)
			if k <= 0.0: Digital.brackets(_shine, quad, Color(1, 1, 1, 0.9 * seen), 1.6, 0.18, 0.08)
			else: Digital.neon(_shine, Digital.closed(quad), Color(Digital.CYAN, 0.7 * (1.0 - k)), 1.3)
	if _state == "fuse":
		var tick := _tick()
		if tick >= BLANK - 8.0 and tick < REVEAL: _draw_grid(_final_quad(), smoothstep(BLANK - 8.0, BLANK, tick))
		var flash := 1.0 - clampf(absf(tick - REVEAL) / 7.0, 0.0, 1.0)
		if flash > 0.0: _blob(_shine, BIRTH, Vector2(600, 600), Color(0.8, 0.95, 1.0, 0.8 * flash))
		if tick >= REVEAL:
			var power := smoothstep(REVEAL, REVEAL + 5.0, tick) * (1.0 - smoothstep(SHRINK - 2.0, SHRINK + 5.0, tick))
			Digital.neon(_shine, Digital.hexagon(BIRTH, 166.0), Color(Digital.CYAN, power), 2.2)
			Digital.neon(_shine, Digital.hexagon(BIRTH, 181.0), Color(Digital.CYAN, 0.6 * power), 1.0)
			for at in Digital.hexagon(BIRTH, 166.0).slice(0, 6): _shine.draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), Color(1, 1, 1, power))
			Digital.brackets(_shine, _final_quad(), Color(1, 1, 1, power), 2.2, 0.16, 0.05)
	var waiting := _waiting()
	if waiting > 0.0: _draw_core(HEART, 24.0 * waiting, waiting)
	if not _after.is_empty(): _blob(_shine, DuelCamera.project(_after["goal"]), Vector2(280, 200), Color(Digital.CYAN, 0.8 * _fade(_after["age"], 0.25)))


## Nucleo del reactor: hexagonos y arcos que giran con una luz blanca en medio.
func _draw_core(at: Vector2, radius: float, power: float) -> void:
	if radius < 1.0: return
	_blob(_shine, at, Vector2.ONE * radius * 4.4, Color(Digital.CYAN, 0.8 * power))
	_blob(_shine, at, Vector2.ONE * radius * 1.7, Color(1, 1, 1, power))
	for ring: Array in [[1.0, 1.8, 0.5], [0.74, 1.0, 0.5], [1.3, 0.9, -0.3]]: Digital.neon(_shine, Digital.hexagon(at, radius * ring[0], _spin * ring[2]), Color(Digital.CYAN, power), ring[1])
	for i in 3: _shine.draw_arc(at, radius * 1.65, _spin + i * TAU / 3.0, _spin + i * TAU / 3.0 + 1.2, 24, Color(Digital.ICE, 0.95 * power), 2.6, true)


## Cuadricula de la silueta antes de completarse.
func _draw_grid(quad: PackedVector2Array, power: float) -> void:
	for i in 11: _shine.draw_line(Digital.spot(quad, i / 10.0, 0), Digital.spot(quad, i / 10.0, 1), Color(Digital.CYAN, 0.28 * power), 0.9, true)
	for i in 16: _shine.draw_line(Digital.spot(quad, 0, i / 15.0), Digital.spot(quad, 1, i / 15.0), Color(Digital.CYAN, 0.28 * power), 0.9, true)
	Digital.neon(_shine, Digital.closed(quad), Color(1, 1, 1, power), 2.6)
