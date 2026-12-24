extends "res://scenes/duel/duel_fx_layer.gd"
## Mirror Force en el juego de Kaiba (Pen de Kaiba, K18): un sistema de defensa militar. Cuatro
## torretas suben del suelo en la linea central, el radar barre el campo rival, las miras fijan a
## sus monstruos y los cañones los destruyen; la version entera lanza ademas misiles de luz.
## duel_spell_kaiba.gd decide cuando se abre y se cierra, y avisa de cada disparo.

const Digital := preload("res://scenes/duel/duel_digital.gd")
const POSTS := [408.0, 486.0, 564.0, 642.0]
const LINE := 22.0                 # de la linea central a las torretas
const ORANGE := Color(1.0, 0.68, 0.22)
const GREEN := Color(0.4, 1.0, 0.7)
const STEEL := Color(0.42, 0.49, 0.58)
const PLATE := Color(0.55, 0.63, 0.73)
const SHOT := 0.55                 # lo que se ve un disparo
const ACTIVE := {"s": "SISTEMA DE DEFENSA ACTIVO", "e": "DEFENSE SYSTEM ONLINE", "f": "SYSTÈME DE DÉFENSE ACTIF", "g": "ABWEHRSYSTEM AKTIV", "i": "SISTEMA DI DIFESA ATTIVO", "j": "防衛システム起動"}
const STOPPED := {"s": "ATAQUE INTERCEPTADO", "e": "ATTACK INTERCEPTED", "f": "ATTAQUE INTERCEPTÉE", "g": "ANGRIFF ABGEFANGEN", "i": "ATTACCO INTERCETTATO", "j": "攻撃を迎撃"}
const CLEARED := {"s": "CAMPO DESPEJADO", "e": "FIELD CLEARED", "f": "TERRAIN DÉGAGÉ", "g": "FELD GERÄUMT", "i": "CAMPO LIBERATO", "j": "フィールド制圧"}

var wall := {}                     # el de duel_spell_fx.gd: p, open, age, closing
var _targets: Array = []           # {at, point, due, shot} de izquierda a derecha
var _shots: Array = []             # {at, point, age, posts, seed}
var _duty: Array = []              # blanco de cada torreta
var _first := 1.0                  # segundos hasta el primer disparo
var _brief := false
var _air := Vector2.INF            # el atacante, detenido en el aire
var _time := 0.0
var _top: Node2D                   # miras y rotulos: sin sumar luz, para que el rojo sea rojo


func _init() -> void:
	super()
	name = "TurretsFx"
	_top = _layer(_draw_top, false)
	move_child(_top, _shine.get_index())


func _refresh() -> void:
	super()
	_top.queue_redraw()


func reset() -> void:
	wall = {}
	_targets.clear()
	_shots.clear()
	_refresh()


func busy() -> bool:
	return not (wall.is_empty() and _shots.is_empty())


## Se alzan las torretas. `victims` son [casilla en la mesa, esta en el aire]; `first`, lo que falta
## para el primer disparo, y `gap`, lo que hay entre uno y otro, en segundos del muro.
func raise(state: Dictionary, victims: Array, first: float, gap: float, brief: bool) -> void:
	wall = state
	_brief = brief
	_first = maxf(first, 0.2)
	_air = Vector2.INF
	_targets.clear()
	_shots.clear()
	for i in victims.size():
		var at: Vector2 = victims[i][0]
		if victims[i][1]: _air = _point(at, true)
		_targets.append({"at": at, "point": _point(at, victims[i][1]), "due": _first + gap * i, "shot": false})
	_targets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["at"].x < b["at"].x)
	_duty = _share()


## Reparte los blancos: todos con su torreta y los tiros lo mas rectos posible.
func _share() -> Array:
	var count := _targets.size()
	if count == 0: return [-1, -1, -1, -1]
	var best: Array = []
	var least := INF
	for code in int(pow(count, POSTS.size())):
		var duty: Array = []
		var used := {}
		var cost := 0.0
		for i in POSTS.size():
			var k := code % count
			code = code / count
			duty.append(k)
			used[k] = true
			cost += pow(POSTS[i] - _targets[k]["at"].x, 2.0)
		if used.size() == mini(count, POSTS.size()) and cost < least:
			least = cost
			best = duty
	return best


static func _point(at: Vector2, air: bool) -> Vector2:
	return DuelCamera.project(at) - Vector2(0, 34.0 if air else 6.0)


## Cae el monstruo de `at`: dispara quien le apunta.
func fire(at: Vector2) -> void:
	var found := -1
	for i in _targets.size():
		if _targets[i]["at"].is_equal_approx(at): found = i
	if found < 0:
		_targets.append({"at": at, "point": _point(at, false), "due": 0.0, "shot": false})
		found = _targets.size() - 1
	_targets[found]["shot"] = true
	var posts: Array = []
	for i in POSTS.size():
		if _duty[i] == found: posts.append(i)
	if posts.is_empty():
		var near := 0
		for i in POSTS.size():
			if absf(POSTS[i] - at.x) < absf(POSTS[near] - at.x): near = i
		posts.append(near)
		_duty[near] = found
	_shots.append({"at": at, "point": _targets[found]["point"], "age": 0.0, "posts": posts, "seed": randi() % 1000})


func advance(delta: float, state: Dictionary) -> void:
	_time += delta
	wall = state
	for i in range(_shots.size() - 1, -1, -1):
		_shots[i]["age"] += delta / SHOT
		if _shots[i]["age"] > 1.0: _shots.remove_at(i)
	if wall.is_empty() and _shots.is_empty(): _targets.clear()
	if busy() or _drawn: _refresh()


# --- tiempos -----------------------------------------------------------------------------------

## 0-1 entre dos fracciones de la espera al primer disparo.
func _span(from: float, to: float) -> float:
	return smoothstep(from, to, float(wall["age"]) / _first) if not wall.is_empty() else 0.0


func _shutting() -> float:
	return clampf(float(wall["open"]), 0.0, 1.0) if not wall.is_empty() and wall["closing"] else 1.0


func _shot_down() -> int:
	return _targets.filter(func(it: Dictionary) -> bool: return it["shot"]).size()


# --- torretas ----------------------------------------------------------------------------------

func _side() -> float:
	return -1.0 if int(wall["p"]) == 1 else 1.0


func _post(i: int) -> Vector2:
	return Vector2(POSTS[i], 300.0 + LINE * _side())


## Cuanto ha salido del suelo.
func _raised(i: int) -> float:
	return _span(0.04 + 0.05 * i, 0.34 + 0.05 * i) * _shutting()


## Hacia donde apunta, en la mesa.
func _aim(i: int) -> Vector2:
	var ahead := Vector2(0, -_side())
	if _duty[i] < 0 or _duty[i] >= _targets.size(): return ahead
	return ahead.slerp((_targets[_duty[i]]["at"] - _post(i)).normalized(), _span(0.4, 0.62))


## Retroceso del cañon tras disparar.
func _kick(i: int) -> float:
	var out := 0.0
	for it: Dictionary in _shots:
		if i in it["posts"]: out = maxf(out, _fade(it["age"], 0.5))
	return out


func _muzzle(i: int) -> Vector2:
	return _lift(_post(i) + _aim(i) * (31.0 - 7.0 * _kick(i)), 25.0 * _raised(i))


static func _hexagon(at: Vector2, radius: float, height: float, turn: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 6: out.append(_lift(at + Vector2.from_angle(turn + i * TAU / 6.0) * radius, height))
	return out


## Prisma con luz desde arriba a la izquierda: solo las caras que miran a la camara.
func _prism(low: PackedVector2Array, high: PackedVector2Array, tone: Color, edge: Color, power: float) -> void:
	var middle := (low[0] + low[3]) / 2.0
	var batch := Digital.Batch.new()
	for i in 6:
		var j := (i + 1) % 6
		var way := (low[i] + low[j]) / 2.0 - middle
		if way.y < -0.5: continue
		var lit := clampf(0.62 - way.normalized().x * 0.32, 0.2, 1.0)
		batch.quad(low[i], low[j], high[j], high[i], Color(tone * lit, power))
	batch.flush(_face)
	_face.draw_colored_polygon(high, Color(tone * 1.2, power))
	_face.draw_polyline(Digital.closed(high), Color(edge, 0.9 * power), 1.0, true)


func _draw_post(i: int) -> void:
	var up := _raised(i)
	if up <= 0.02: return
	var at := _post(i)
	var power := minf(up * 3.0, 1.0)
	var aim := _aim(i)
	var side := aim.orthogonal()
	var near := _near(at)
	_blob(_face, DuelCamera.project(at) + Vector2(3, 5), Vector2(66, 42) * near, Color(0, 0, 0, 0.75 * power))
	_prism(_hexagon(at, 20.0, 0.0, PI / 6.0), _hexagon(at, 17.0, 7.0 * up, PI / 6.0), STEEL, Digital.CYAN, power)
	for k in 3: _face.draw_circle(_lift(at + Vector2.from_angle(TAU * k / 3.0 + PI / 2.0) * 14.5, 7.0 * up), 1.3 * near, Color(ORANGE, power))
	_prism(_hexagon(at, 11.5, 7.0 * up, 0.0), _hexagon(at, 9.0, 20.0 * up, 0.0), PLATE, Digital.CYAN, power)
	var back := 7.0 * _kick(i)
	var pair := [-1.0, 1.0] if side.y < 0.0 else [1.0, -1.0]
	for s: float in pair:
		var root := at + side * s * 5.4
		var tail := _lift(root - aim * (5.0 + back), 20.0 * up)
		var neck := _lift(root + aim * (16.0 - back), 23.0 * up)
		var tip := _lift(root + aim * (31.0 - back), 25.0 * up)
		_face.draw_line(tail, neck, Color(0.05, 0.08, 0.13, power), 7.4 * near, true)
		_face.draw_line(neck, tip, Color(0.05, 0.08, 0.13, power), 5.0 * near, true)
		_face.draw_line(tail, neck, Color(PLATE * 0.85, power), 5.2 * near, true)
		_face.draw_line(neck, tip, Color(PLATE * 1.2, power), 3.0 * near, true)
		var high := Vector2(-0.8, -0.8) * near
		_face.draw_line(tail + high, tip + high, Color(1, 1, 1, 0.45 * power), 0.9, true)
		_face.draw_line(tail.lerp(neck, 0.4), tail.lerp(neck, 0.8), Color(Digital.CYAN, power), 1.7 * near, true)
	_face.draw_circle(_lift(at, 21.0 * up), 2.6 * near, Color(Digital.ICE, power))


# --- dibujo ------------------------------------------------------------------------------------

func _draw_light() -> void:
	if wall.is_empty(): return
	var line := _span(0.0, 0.2) * _shutting()
	var y := 300.0 + (LINE + 15.0) * _side()
	Digital.neon(_light, PackedVector2Array([DuelCamera.project(Vector2(lerpf(525.0, 345.0, line), y)), DuelCamera.project(Vector2(lerpf(525.0, 705.0, line), y))]), Color(ORANGE, 0.8 * line), 1.3)
	for i in POSTS.size():
		var up := _raised(i)
		if up <= 0.02: continue
		_blob(_light, DuelCamera.project(_post(i)), Vector2(110, 80), Color(Digital.CYAN, 0.4 * up))
	if not _brief: _draw_radar(_span(0.0, 0.18) * (1.0 - _span(0.62, 0.85)))


## Barrido del radar sobre el campo rival.
func _draw_radar(power: float) -> void:
	if power <= 0.01: return
	var at := Vector2(525, 300.0 - 86.0 * _side())
	var big := Vector2(172, 98)
	for part: float in [1.0, 0.68, 0.36]: Digital.neon(_light, _oval(at, big * part), Color(GREEN, 0.6 * power), 1.0)
	_light.draw_line(DuelCamera.project(at - Vector2(big.x, 0)), DuelCamera.project(at + Vector2(big.x, 0)), Color(GREEN, 0.3 * power), 0.9, true)
	_light.draw_line(DuelCamera.project(at - Vector2(0, big.y)), DuelCamera.project(at + Vector2(0, big.y)), Color(GREEN, 0.3 * power), 0.9, true)
	var turn := float(wall["age"]) / _first * TAU * 1.6 - PI
	var middle := DuelCamera.project(at)
	for i in 18:
		var a := DuelCamera.project(at + Vector2.from_angle(turn - i * 0.07) * big)
		var b := DuelCamera.project(at + Vector2.from_angle(turn - (i + 1) * 0.07) * big)
		var tone := Color(GREEN, 0.34 * power * (1.0 - i / 18.0))
		_blend(_light, [middle, a, b], [tone, tone, tone])
	_light.draw_line(middle, DuelCamera.project(at + Vector2.from_angle(turn) * big), Color(1, 1, 1, 0.8 * power), 1.3, true)
	for it: Dictionary in _targets:
		var blip := 0.5 + 0.5 * sin(_time * 14.0)
		_blob(_light, DuelCamera.project(it["at"]), Vector2(60, 46), Color(Digital.ALERT, 0.6 * power * blip))


static func _oval(at: Vector2, size: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 49: out.append(DuelCamera.project(at + Vector2.from_angle(i * TAU / 48.0) * size))
	return out


func _draw_face() -> void:
	if wall.is_empty(): return
	for i in POSTS.size(): _draw_post(i)


func _draw_shine() -> void:
	if not wall.is_empty() and not _brief:
		for i in _targets.size(): _draw_missile(i)
		_draw_guard()
	for it: Dictionary in _shots: _draw_shot(it)


func _draw_top() -> void:
	if wall.is_empty(): return
	for i in _targets.size():
		if not _targets[i]["shot"]: _draw_lock(i)
	_draw_captions()


## Mira sobre un monstruo: se cierra sobre el y queda fija; una linea fina la une a su torreta.
func _draw_lock(i: int) -> void:
	var it: Dictionary = _targets[i]
	var from := 0.36 + 0.07 * i
	var lock := _span(from, from + 0.2)
	if lock <= 0.0: return
	var alpha := lock * _shutting()
	var at: Vector2 = it["point"]
	var near := _near(it["at"])
	var half := Vector2(33, 40) * near * lerpf(1.9, 1.0, lock)
	var box := PackedVector2Array([at - half, at + Vector2(half.x, -half.y), at + half, at + Vector2(-half.x, half.y)])
	Digital.brackets(_top, box, Color(Digital.ALERT.lightened(0.15), alpha), 2.0, 0.24, 0.02)
	var turn := (1.0 - lock) * 2.0
	for k in 4:
		var way := Vector2.from_angle(turn + k * TAU / 4.0)
		_top.draw_line(at + way * 10.0 * near, at + way * 21.0 * near, Color(Digital.ALERT.lightened(0.2), alpha), 1.4, true)
	_top.draw_arc(at, 15.0 * near, 0.0, TAU, 40, Color(Digital.ALERT.lightened(0.2), 0.9 * alpha), 1.2, true)
	if lock > 0.95: _top.draw_circle(at, 1.7, Color(1, 1, 1, alpha))
	if not _brief: Digital.caption(_top, "%02d" % (i + 1), at - half + Vector2(10, 9), 10, Color(Digital.ALERT.lightened(0.35), alpha))
	for k in POSTS.size():
		if _duty[k] != i: continue
		var reach := _span(from + 0.16, from + 0.3)
		if reach > 0.0: _top.draw_line(_muzzle(k), _muzzle(k).lerp(at, reach), Color(Digital.ALERT, 0.55 * alpha), 0.9, true)


## El escudo corta el paso al atacante.
func _draw_guard() -> void:
	if _air == Vector2.INF: return
	var age := _span(0.42, 0.95)
	if age <= 0.0 or age >= 1.0: return
	var at := _air + Vector2(0, 40.0 * _side())
	Digital.comb(_shine, at, 0.5, age, Digital.CYAN)


## Misil de luz: sale de una torreta, sube y cae sobre el blanco justo cuando se rompe.
func _draw_missile(i: int) -> void:
	var it: Dictionary = _targets[i]
	if it["shot"]: return
	var start := _first * 0.6
	var run := clampf((float(wall["age"]) - start) / maxf(float(it["due"]) - start, 0.1), 0.0, 0.97)
	if run <= 0.0: return
	run *= run
	var post := _duty.find(i)
	if post < 0: post = clampi(i, 0, POSTS.size() - 1)
	var from := _lift(_post(post), 24.0)
	var goal: Vector2 = it["point"]
	var bend := (from + goal) / 2.0 + Vector2(46.0 * (-1.0 if i % 2 == 0 else 1.0), -84.0)
	var trail := PackedVector2Array()
	var tones := PackedColorArray()
	for k in 19:
		var t := run * (0.35 + 0.65 * k / 18.0)
		trail.append(from.lerp(bend, t).lerp(bend.lerp(goal, t), t))
		tones.append(Color(ORANGE.lerp(Color.WHITE, k / 40.0), pow(k / 18.0, 1.6) * _shutting()))
	if trail[0].distance_to(trail[18]) < 2.0: return
	_shine.draw_polyline_colors(trail, tones, 2.4, true)
	_rng.seed = 40 + i
	for k in range(2, 18, 2): _blob(_shine, trail[k] + Vector2(_rng.randf_range(-3, 3), _rng.randf_range(-3, 3)), Vector2.ONE * lerpf(24, 9, k / 18.0), Color(0.75, 0.85, 1.0, 0.2 * tones[k].a))
	var tip := trail[18]
	var way := (tip - trail[17]).normalized()
	var wing := way.orthogonal() * 3.0
	_shine.draw_colored_polygon(PackedVector2Array([tip + way * 9.0, tip + wing, tip - way * 5.0 + wing, tip - way * 5.0 - wing, tip - wing]), Color(1, 1, 1, _shutting()))
	_blob(_shine, tip - way * 7.0, Vector2(26, 26), Color(ORANGE, 0.95 * _shutting()))


## Disparo de rail y su estallido.
func _draw_shot(it: Dictionary) -> void:
	var goal: Vector2 = it["point"]
	var age: float = it["age"]
	var left := _fade(age, 0.75, 0.3)
	if not wall.is_empty() and left > 0.0:
		for post: int in it["posts"]:
			var from := _muzzle(post)
			for layer: Array in [[8.0, 0.16], [3.6, 0.5]]: _shine.draw_line(from, goal, Color(Digital.CYAN, layer[1] * left), layer[0] * (0.5 + 0.5 * left), true)
			_shine.draw_line(from, goal, Color(1, 1, 1, left), 1.5, true)
			var way := (goal - from).normalized()
			for k in 3:
				var at := from.lerp(goal, fposmod(0.2 + k / 3.0 + age * 0.9, 1.0))
				_shine.draw_polyline(PackedVector2Array([at - way * 5.0 + way.orthogonal() * 6.0, at, at - way * 5.0 - way.orthogonal() * 6.0]), Color(1, 1, 1, 0.8 * left), 1.1, true)
			_blob(_shine, from, Vector2(46, 46) * (0.6 + 0.4 * left), Color(Digital.CYAN, 0.9 * left))
			_blob(_shine, from, Vector2(16, 16), Color(1, 1, 1, left))
	var burst := _fade(age, 0.8)
	_blob(_shine, goal, Vector2(130, 110) * (0.7 + 0.5 * age), Color(Digital.CYAN, 0.65 * burst))
	_blob(_shine, goal, Vector2(46, 42), Color(1, 1, 1, _fade(age, 0.45)))
	Digital.rays(_shine, goal, 9 if _brief else 16, 12.0, 34.0 + 46.0 * age, Digital.CYAN, it["seed"], burst)
	var cell := Digital.octagon(it["at"], 1.0 + 0.5 * age)
	Digital.neon(_shine, Digital.closed(cell), Color(Digital.CYAN, 0.8 * _fade(age, 1.0)), 1.4)


func _draw_captions() -> void:
	if _brief: return
	var at := DuelCamera.project(Vector2(525, 300.0 - 200.0 * _side()))
	at.y = clampf(at.y, 40.0, 540.0)
	var down := _shot_down()
	var done := down > 0 and down >= _targets.size()
	if done:
		Digital.caption(_top, "%s  %d / %d" % [Digital.word(CLEARED), down, _targets.size()], at, 13, Color(GREEN, _shutting()))
		return
	var second := _span(0.46, 0.54)
	Digital.caption(_top, Digital.word(ACTIVE), at, 13, Color(ORANGE, _span(0.05, 0.14) * (1.0 - _span(0.4, 0.46)) * _shutting()))
	Digital.caption(_top, Digital.word(STOPPED), at, 13, Color(Digital.ALERT.lightened(0.3), second * _shutting()))
