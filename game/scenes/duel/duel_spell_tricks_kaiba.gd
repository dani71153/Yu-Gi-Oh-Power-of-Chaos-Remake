extends "res://scenes/duel/duel_spell_tricks.gd"
## Las nueve cartas con caracter propio en el juego de Kaiba (Pen de Kaiba, K17): grieta guiada,
## reescribir la mano, tres luces, capsula para dragones, pinza, pararrayos, sello, cupula e
## inversion. Tiempos y reglas, los de Yugi.

const Digital := preload("res://scenes/duel/duel_digital.gd")
const Invert := preload("res://scenes/duel/duel_spell_invert.gdshader")
const EMBER := Color(1.0, 0.59, 0.24)
const ERASER := Color(0.67, 0.35, 1.0)
const GRACE := Color(1.0, 0.92, 0.71)
const AQUA := Color(0.27, 0.92, 0.86)
const PAIR := Color(1.0, 0.8, 0.3)
const VOLT := Color(0.59, 0.75, 1.0)
const SIGIL := Color(0.78, 0.59, 1.0)
const CALM := Color(0.59, 1.0, 0.84)
const FLIP := Color(1.0, 0.2, 0.62)
const YES := Color(0.35, 1.0, 0.55)
const NO := Color(1.0, 0.27, 0.35)
const TONES := {"fissure": EMBER, "wipe": ERASER, "grace": GRACE, "jar": AQUA, "prong": PAIR, "anti": VOLT, "circle": SIGIL, "waboku": CALM, "reverse": FLIP}
const DRAGON := 1                  # type_id de los dragones
const STRIPS := 9
const DOME_AT := Vector2(525, 405)
const DOME_SIZE := Vector3(206, 104, 104)
## A partir de aqui el final va mas despacio, para que de tiempo a leer el rotulo.
const LINGER := {"circle": [0.72, 0.42], "reverse": [0.8, 0.6]}
const HELD_BLOW := {"prong": 1.15, "anti": 0.85}   # segundos
const FOUND := {"s": "DRAGÓN DETECTADO", "e": "DRAGON DETECTED", "f": "DRAGON DÉTECTÉ", "g": "DRACHE ERKANNT", "i": "DRAGO RILEVATO", "j": "ドラゴン検出"}
const IGNORED := {"s": "IGNORADO", "e": "IGNORED", "f": "IGNORÉ", "g": "IGNORIERT", "i": "IGNORATO", "j": "対象外"}
const LOCKED := {"s": "DEF BLOQUEADA", "e": "DEF LOCKED", "f": "DEF BLOQUÉE", "g": "DEF GESPERRT", "i": "DEF BLOCCATA", "j": "守備固定"}
const NO_ATTACK := {"s": "NO ATACA", "e": "CANNOT ATTACK", "f": "N'ATTAQUE PAS", "g": "KEIN ANGRIFF", "i": "NON ATTACCA", "j": "攻撃不可"}
const NO_DAMAGE := {"s": "DAÑO 0", "e": "DAMAGE 0", "f": "DÉGÂTS 0", "g": "SCHADEN 0", "i": "DANNO 0", "j": "ダメージ 0"}

var _holo: Node2D
var _flip: Node2D                  # el circulo en negativo


func _init() -> void:
	super()
	_holo = _layer(_draw_holo, false)
	_holo.material = Digital.light_material()
	move_child(_holo, _shine.get_index())
	_flip = _layer(_draw_flip, false)
	_flip.material = ShaderMaterial.new()
	_flip.material.shader = Invert
	move_child(_flip, 0)


func _refresh() -> void:
	super()
	_holo.queue_redraw()
	_flip.queue_redraw()


func begin(card: int, p: int, z: int, object: Dictionary, speed: float, left: float) -> void:
	super(card, p, z, object, speed, left)
	_it["tone"] = TONES[_it["kind"]]
	_it["locks"] = []
	_it["kept"] = []
	match str(_it["kind"]):
		"fissure": _it["seen"] = _on_view(1 - p, 1 - p)
		"jar": _it["seen"] = _on_view(0, 1)


## Monstruos boca arriba de los jugadores `first` a `last`: {p, z, at, object, atk, dragon}.
func _on_view(first: int, last: int) -> Array:
	var out := []
	for p in range(first, last + 1):
		for z in 5:
			var object: Dictionary = _visual.table.field[p][z]
			if int(object.get("card", -1)) < 0 or not bool(object.get("face", true)): continue
			out.append({"p": p, "z": z, "at": DuelGeometry.zone(p, z), "object": object, "atk": int(stats._current(p, z)[0]) if stats != null else 0,
				"dragon": int(CardDB.by_id(int(object["card"])).get("type_id", 0)) == DRAGON})
	return out


func notice(event: Dictionary) -> int:
	var before: int = _it.get("trails", []).size()
	var ticks := super(event)
	if _it.is_empty(): return ticks
	if _it["trails"].size() > before:
		var p: int = _it["trails"][-1]["p"]
		_it["trails"][-1]["i"] = _visual.table.hand[p].size()
	if _it["kind"] == "jar" and ticks > 0: _it["locks"].append({"cell": _it["cell"], "at": _it["to"], "tag": _it["tag"]})
	return ticks


## El retrato del duelista espera a que se vea el golpe entero.
func fell(p: int, z: int) -> int:
	var waiting := not _it.is_empty() and float(_it["go"]) < 0.0
	var out := super(p, z)
	if waiting and out > 0 and HELD_BLOW.has(_it.get("kind", "")): _visual.wait_for(_paced(int(float(HELD_BLOW[_it["kind"]]) * NativeClock.HZ), _it["speed"]))
	return out


func _advance(delta: float, real: float) -> void:
	var slow: Array = LINGER.get(_it["kind"], [])
	if not slow.is_empty() and float(_it["go"]) > float(slow[0]) and float(_it["speed"]) < 3.0: delta *= float(slow[1])
	super(delta, real)


## Las cartas que se quedan de Graceful Charity, para marcarlas mientras se van las otras.
func _land_fan() -> void:
	for it: Dictionary in _it["fan"]: _it["kept"].append(it["object"])
	super()


## Aqui las cartas no se parten en trozos: se borran a tiras o se deshacen en cubos.
func _broken(quad: PackedVector2Array, texture: Texture2D, push: Vector2) -> Dictionary:
	return {"quad": quad, "texture": texture, "push": push.normalized(), "seed": randi()}


func _crash() -> void:
	super()
	for mark: Dictionary in _it["marks"]:
		if mark["p"] == _it["p"] and not mark["air"]: _it["shards"].append(_broken(_quad({"at": mark["at"], "roll": mark["roll"]}), mark["texture"], Vector2.ZERO))


func _throw(p: int, z: int) -> void:
	super(p, z)
	_bolts[-1]["from"] = _mast()


# --- piezas ------------------------------------------------------------------------------------

func _own_cell(tone: Color, power: float) -> void:
	Digital.lit_cell(_light, Digital.cell(_it["p"], _it["z"]), tone, power, 0.34)


## Aro tumbado en la mesa, a una altura.
func _hoop(canvas: Node2D, at: Vector2, radius: float, height: float, color: Color, width: float, from := 0.0, to := TAU) -> void:
	if color.a <= 0.01 or radius < 0.5: return
	var points := PackedVector2Array()
	var steps := maxi(int((to - from) / TAU * 48.0), 4)
	for i in steps + 1: points.append(_lift(at + Vector2.from_angle(lerpf(from, to, float(i) / steps)) * radius, height))
	Digital.neon(canvas, points, color, width)


## Mira sobre una casilla: aro con cuatro rayas que se cierra.
func _scope(at: Vector2, grown: float, color: Color) -> void:
	var radius := 86.0 - 38.0 * grown
	_hoop(_shine, at, radius, 0.0, color, 1.4)
	for i in 4:
		var ray := Vector2.from_angle(i * PI / 2)
		Digital.neon(_shine, PackedVector2Array([_spot(at + ray * radius * 0.82), _spot(at + ray * radius * 1.22)]), color, 1.3)


## Galones pequeños, hacia arriba o hacia abajo.
func _chevrons(at: Vector2, up: bool, color: Color) -> void:
	var way := 1.0 if up else -1.0
	var beat := fposmod(_time * 2.2, 1.0)
	for i in 3:
		var y := (6.0 - 6.0 * i) * way
		var glow := color.a * (0.45 + 0.55 * maxf(0.0, 1.0 - absf(beat * 3.0 - i)))
		Digital.neon(_face, PackedVector2Array([at + Vector2(-6.5, y + 4.0 * way), at + Vector2(0, y), at + Vector2(6.5, y + 4.0 * way)]), Color(color, glow), 1.5)


func _tick_mark(at: Vector2, good: bool, alpha: float) -> void:
	if good:
		Digital.neon(_face, PackedVector2Array([at + Vector2(-7, 0), at + Vector2(-2, 6), at + Vector2(8, -6)]), Color(YES, alpha), 2.2)
		return
	for side: float in [-1.0, 1.0]: Digital.neon(_face, PackedVector2Array([at + Vector2(-6, -6 * side), at + Vector2(6, 6 * side)]), Color(NO, alpha), 2.2)


# --- Fissure -----------------------------------------------------------------------------------

## Camino de la grieta por los canales de la mesa: siempre recto, en escalones.
func _crack_path(to: Vector2) -> Array:
	var from: Vector2 = Digital.cell(_it["p"], _it["z"])
	var goal := Digital.cell(1 - int(_it["p"]), 0)
	goal.x = to.x
	var way := signf(goal.y - from.y)
	var start := from + Vector2(0, 46.0 * way)
	var out := [start]
	var x := start.x
	for i in 4:
		var y := lerpf(start.y, goal.y - 30.0 * way, (i + 1) / 5.0)
		out.append(Vector2(x, y))
		x = goal.x if i == 3 else lerpf(start.x, goal.x, (i + 1) / 4.0) + (9.0 if i % 2 == 0 else -9.0)
		out.append(Vector2(x, y))
	out.append(goal + Vector2(0, 34.0 * way))
	return out


func _draw_crack(to: Vector2, shown: float, alpha: float) -> void:
	if shown <= 0.0 or alpha <= 0.01: return
	var points := PackedVector2Array()
	var path := _crack_path(to)
	var total := 0.0
	for i in path.size() - 1: total += (path[i] as Vector2).distance_to(path[i + 1])
	points = _along(path, total * shown)
	# Losas que se levantan a los dos lados.
	var slabs := Digital.Batch.new()
	var edges := []
	_rng.seed = _it["seed"]
	for i in range(0, points.size(), 2):
		var fresh := 1.0 - clampf((float(points.size() - i) / 10.0 - 0.2) / 6.0, 0.0, 0.6)
		for side: float in [-1.0, 1.0]:
			var at := points[i] + Vector2(side * _rng.randf_range(10.0, 14.0), 0)
			var high := _rng.randf_range(2.0, 9.0) * fresh * alpha
			var q := PackedVector2Array()
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: q.append(_lift(at + corner * 4.6, high + side * corner.x * 1.4))
			slabs.quad(q[0], q[1], q[2], q[3], Color(0.15, 0.2, 0.28, 0.92 * alpha))
			edges.append(Digital.closed(q))
	slabs.flush(_face)
	for edge: PackedVector2Array in edges: _face.draw_polyline(edge, Color(EMBER, 0.75 * alpha), 0.8, true)
	var line := PackedVector2Array()
	for at in points: line.append(_spot(at))
	if line.size() < 2: return
	_face.draw_polyline(line, Color(0.01, 0.01, 0.01, alpha), 7.0, true)
	_face.draw_polyline(line, Color(EMBER, 0.75 * alpha), 3.4, true)
	_face.draw_polyline(line, Color(1.0, 0.95, 0.85, alpha), 1.3, true)
	if shown < 1.0: _blob(_face, line[-1], Vector2(70, 56), Color(EMBER, 0.9 * alpha))


## Puntos cada pocos pixeles por una linea quebrada, hasta `far`.
static func _along(path: Array, far: float) -> PackedVector2Array:
	var out := PackedVector2Array([path[0]])
	for i in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var long := a.distance_to(b)
		var steps := maxi(ceili(long / 5.0), 1)
		for k in range(1, steps + 1):
			var f := float(k) / steps
			if long * f > far:
				out.append(a.lerp(b, clampf(far / maxf(long, 0.01), 0.0, 1.0)))
				return out
			out.append(a.lerp(b, f))
		far -= long
	return out


func _draw_fissure() -> void:
	var go: float = _it["go"]
	var shown := _rise(0.2) * (1.0 - smoothstep(0.32, 0.5, go))
	var low := INF
	for it: Dictionary in _it["seen"]: low = minf(low, it["atk"])
	if not _it["marks"].is_empty():
		var mark: Dictionary = _it["marks"][0]
		_draw_crack(mark["at"], clampf(go / 0.25, 0.0, 1.0), _fade(go, SPLIT, 0.75))
		_draw_split(mark, go)
	for it: Dictionary in _it["seen"]:
		var chosen: bool = is_same(it["object"], _it["marks"][0]["object"]) if not _it["marks"].is_empty() else it["atk"] == low
		Digital.caption(_face, str(it["atk"]), _spot(it["at"]) - Vector2(0, 60), 17 if chosen else 14, Color(EMBER if chosen else Digital.CYAN, shown))


## La carta se abre por la mitad en zigzag y se deshace en cubos.
func _draw_split(mark: Dictionary, go: float) -> void:
	if go < 0.0: return
	var q := _quad({"at": mark["at"], "roll": mark["roll"]})
	if go < 0.22:
		Paint.card(_face, q, mark["texture"])
		return
	if go > 0.46:
		Digital.crumble(_face, q, mark["texture"], (go - 0.46) / (SPLIT - 0.5), _it["seed"], Vector2.INF, EMBER)
		return
	var open := ease((go - 0.22) / 0.24, 0.4)
	_rng.seed = _it["seed"]
	var cut := PackedVector2Array()
	for i in 10: cut.append(Vector2(0.5 + _rng.randf_range(-0.09, 0.09), i / 9.0))
	var rim := PackedVector2Array()
	for side in 2:
		var uvs := cut.duplicate()
		uvs.append_array([Vector2(1, 1), Vector2(1, 0)] if side == 1 else [Vector2(0, 1), Vector2(0, 0)])
		var push := (q[1] - q[0]) * (0.13 if side == 1 else -0.13) * open
		var points := PackedVector2Array()
		for uv in uvs: points.append(Digital.spot(q, uv.x, uv.y) + push)
		_face.draw_colored_polygon(points, Color.WHITE, uvs, mark["texture"])
		_face.draw_polyline(points.slice(0, 10), Color(EMBER, open), 1.4, true)
	for at in cut: rim.append(Digital.spot(q, at.x, at.y))
	Digital.neon(_face, rim, Color(1, 0.96, 0.88, open), 2.2)


func _draw_fissure_light() -> void:
	var go := maxf(float(_it["go"]), 0.0)
	var power := _rise(0.2) * _fade(go, SPLIT, 0.6)
	_own_cell(EMBER, power)
	if _it["marks"].is_empty(): return
	Digital.lit_cell(_light, _home(_it["marks"][0]["at"]), EMBER, power, 0.24)
	_blob(_light, _spot(_it["marks"][0]["at"]), Vector2(240, 170), Color(EMBER, 0.6 * power))


static func _home(at: Vector2) -> Vector2:
	return Vector2(at.x, 240.0 if at.y < 300.0 else 360.0)


func _draw_fissure_shine() -> void:
	if _it["marks"].is_empty(): return
	var go: float = _it["go"]
	var at: Vector2 = _it["marks"][0]["at"]
	_scope(at, ease(clampf(go / 0.18, 0.0, 1.0), 0.4), Color(EMBER, 1.0 - smoothstep(0.3, 0.45, go)))
	var flash := sin(clampf((go - 0.38) / 0.2, 0.0, 1.0) * PI)
	_blob(_shine, _spot(at), Vector2(170, 170), Color(EMBER, 0.9 * flash))


# --- Card Destruction --------------------------------------------------------------------------

func _draw_wipe() -> void:
	var go: float = _it["go"]
	if go < 0.0:
		var shown := clampf(float(_it["age"]) / 0.4, 0.0, 1.0)
		for p in 2:
			var hand: Array = _visual.table.hand[p]
			for i in hand.size():
				if not hand[i].has("moving"): Digital.neon(_face, Digital.closed(_slot(p, i, hand.size())), Color(ERASER.lightened(0.25), clampf(shown * 2.0 - absf(i - hand.size() / 2.0) * 0.15, 0.0, 1.0)), 1.5)
		return
	var t := go / SCATTER
	for it: Dictionary in _it["shards"]: _draw_strips(it, t)
	for it: Dictionary in _it["trails"]: _draw_print(it)


## La carta se rompe en tiras que resbalan arriba y abajo y sueltan cubos.
func _draw_strips(it: Dictionary, t: float) -> void:
	if t >= 1.0: return
	var q: PackedVector2Array = it["quad"]
	var texture: Texture2D = it["texture"]
	var run := ease(t, 0.5)
	var alpha := 1.0 - smoothstep(0.35, 0.8, t)
	var colors := Digital.palette(texture)
	_rng.seed = it["seed"]
	for i in STRIPS:
		var a := float(i) / STRIPS
		var b := float(i + 1) / STRIPS
		var slip := Vector2((i - 4) * 2.4 * run, (14.0 + _rng.randf() * 34.0) * run * (1.0 if i % 2 == 0 else -1.0))
		if alpha <= 0.01: continue
		var points := PackedVector2Array([q[0].lerp(q[1], a) + slip, q[0].lerp(q[1], b) + slip, q[3].lerp(q[2], b) + slip, q[3].lerp(q[2], a) + slip])
		var tint := Color(1, 1, 1, alpha)
		_face.draw_primitive(points, PackedColorArray([tint, tint, tint, tint]), PackedVector2Array([Vector2(a, 0), Vector2(b, 0), Vector2(b, 1), Vector2(a, 1)]), texture)
		_face.draw_polyline(Digital.closed(points), Color(ERASER.lightened(0.2), alpha), 0.9, true)
	var loose := Digital.Batch.new()
	for i in 46:
		var start := _rng.randf() * 0.4
		var life := clampf((t - start) / 0.6, 0.0, 1.0)
		var at := Digital.spot(q, _rng.randf(), _rng.randf())
		var drift := Vector2(_rng.randfn(0.0, 16.0), _rng.randf_range(20.0, 74.0) * signf((it["push"] as Vector2).y)) * ease(life, 0.5)
		var tone: Color = ERASER if i % 5 < 3 else colors[_rng.randi() % colors.size()]
		if life > 0.0 and life < 1.0: loose.cube(at + drift, _rng.randf_range(1.0, 2.6) * (1.0 - 0.5 * life), Color(tone, minf((1.0 - life) * 3.0, 1.0)))
	loose.flush(_face)


func _print_quad(it: Dictionary) -> PackedVector2Array:
	var count: int = _visual.table.hand[it["p"]].size()
	var i := int(it.get("i", 0))
	return _slot(it["p"], mini(i, maxi(count - 1, 0)) if count > i else i, maxi(count, i + 1))


## El hueco de la carta nueva: marco, escaner que baja y el fondo que se llena.
func _draw_print(it: Dictionary) -> void:
	var t: float = it["age"]
	var alpha := minf(t / 0.1, 1.0) * (1.0 - smoothstep(0.75, 1.0, t))
	var q := _print_quad(it)
	Digital.plate(_face, q, Color(Digital.CYAN, 0.2 * alpha))
	Digital.neon(_face, Digital.closed(q), Color(Digital.CYAN, alpha), 1.5)


func _draw_wipe_light() -> void:
	var go: float = _it["go"]
	var rise := _rise(0.3)
	var left := 1.0 - minf(float(_it["idle"]) / 0.3, 1.0)
	_own_cell(ERASER, rise * left)
	var burst := 0.35 * rise if go < 0.0 else 0.7 * _fade(go, SCATTER)
	for y: float in [38.0, 552.0]: _blob(_light, Vector2(CENTER.x, y), Vector2(620, 170), Color(ERASER, burst))


func _draw_wipe_shine() -> void:
	var go: float = _it["go"]
	var rise := _rise(0.3)
	# La raya que barre las dos manos, unida a la carta.
	var alpha := rise * (1.0 if go < 0.0 else 1.0 - smoothstep(0.0, 0.3, go))
	var from := _spot(_it["at"])
	for p in 2:
		var hand: Array = _visual.table.hand[p]
		var wide := 60.0 + 34.0 * maxi(hand.size(), 3)
		var y := 500.0 if p == 0 else 78.0
		if alpha > 0.01:
			Digital.neon(_shine, PackedVector2Array([from, Vector2(CENTER.x, lerpf(from.y, y, rise))]), Color(ERASER, 0.8 * alpha), 1.2)
			Digital.neon(_shine, PackedVector2Array([Vector2(CENTER.x - wide * rise, y), Vector2(CENTER.x + wide * rise, y)]), Color(ERASER.lightened(0.5), alpha), 3.0)
	for it: Dictionary in _it["trails"]:
		var t: float = it["age"]
		var s := smoothstep(0.1, 0.8, t)
		Digital.scanner(_shine, _print_quad(it), s if it["p"] == 0 else 1.0 - s, Digital.CYAN, sin(clampf(t / 0.9, 0.0, 1.0) * PI), 0.05)


# --- Graceful Charity --------------------------------------------------------------------------

func _leaving() -> float:
	return smoothstep(0.0, 1.0, clampf(float(_it.get("gather", 0.0)) / GATHER, 0.0, 1.0))


func _draw_grace() -> void:
	var gather := _leaving()
	for i in _it["fan"].size():
		var it: Dictionary = _it["fan"][i]
		var u: float = it["u"]
		if u < 0.0: continue
		var come := ease(u, 0.4)
		var quad := _fan_quad(i)
		for k in 4: quad[k] -= Vector2(0, 260.0 * (1.0 - come))
		if gather > 0.0:
			var hand: Array = _visual.table.hand[_it["p"]]
			var slot := hand.size() - 1
			for k in hand.size():
				if is_same(hand[k], it["object"]): slot = k
			quad = _between(quad, _slot(_it["p"], maxi(slot, 0), maxi(hand.size(), 1)), gather)
		Paint.shade(_face, quad, Vector2(4, 10), 0.5 * come * (1.0 - gather))
		Paint.card(_face, quad, it["texture"], Color(1, 1, 1, minf(u / 0.15, 1.0)))
		Digital.neon(_face, Digital.closed(quad), Color(GRACE, 1.0 - gather), 1.5)
		Digital.brackets(_face, quad, Color(1, 1, 1, come * (1.0 - gather)), 1.5)
	for it: Dictionary in _it["melts"]: _draw_discard(it)
	if _it["melts"].is_empty(): return
	# Mientras se van las otras, la que se queda sale en verde.
	var age := 0.0
	for it: Dictionary in _it["melts"]: age = maxf(age, it["age"])
	var hand: Array = _visual.table.hand[_it["p"]]
	for k in hand.size():
		if not _it["kept"].any(func(object: Dictionary) -> bool: return is_same(object, hand[k])) or hand[k].has("moving"): continue
		var quad := _slot(_it["p"], k, hand.size())
		var alpha := sin(clampf(age, 0.0, 1.0) * PI)
		Digital.neon(_face, Digital.closed(quad), Color(YES, alpha), 1.7)
		_tick_mark(_middle(quad), true, alpha)


## La descartada: marco rojo, aspa y cubos hacia el cementerio.
func _draw_discard(it: Dictionary) -> void:
	var t: float = it["age"]
	var lift := Vector2(0, (-52.0 if it["p"] == 0 else 52.0) * ease(minf(t / 0.3, 1.0), 0.4))
	var quad: PackedVector2Array = it["quad"].duplicate()
	for i in 4: quad[i] += lift
	var k := (t - 0.25) / 0.75
	if k <= 0.0: Paint.card(_face, quad, it["texture"])
	else: Digital.crumble(_face, quad, it["texture"], k, int(quad[0].x), _spot(DuelGeometry.GRAVE[it["p"]]), NO)
	var alpha := minf(t / 0.1, 1.0) * (1.0 - smoothstep(0.35, 0.6, t))
	Digital.neon(_face, Digital.closed(quad), Color(NO, alpha), 1.6)
	_tick_mark(_middle(quad), false, alpha)


func _draw_grace_light() -> void:
	var rise := _rise(0.35)
	var left := 1.0 - minf(float(_it["idle"]) / 0.4, 1.0)
	_own_cell(GRACE, rise * left)
	if _it.has("served"): return
	# Tres haces desde lo alto; se apagan al recoger las cartas.
	var power := rise * left * (1.0 - _leaving())
	for i in 3:
		var foot := _middle(_fan_quad(i)) + Vector2(0, 60)
		var here := power * clampf(float(_it["age"]) / 0.12 - i * 0.8, 0.0, 1.0)
		var top := Color(GRACE, 0.34 * here)
		var low := Color(GRACE, 0.05 * here)
		_blend(_light, [Vector2(foot.x - 20, -4), Vector2(foot.x + 20, -4), foot + Vector2(44, 0), foot - Vector2(44, 0)], [top, top, low, low])
		for side: float in [-1.0, 1.0]: Digital.neon(_light, PackedVector2Array([Vector2(foot.x + 20 * side, -4), foot + Vector2(44 * side, 0)]), Color(GRACE, 0.6 * here), 0.9)


func _draw_grace_shine() -> void:
	# Rombos de luz que caen, en lugar de plumas.
	var power := _rise(0.35) * (1.0 - minf(float(_it["idle"]) / 0.4, 1.0)) * (0.25 if _it.has("served") else 1.0)
	if power <= 0.01: return
	_rng.seed = _it["seed"]
	for i in 26:
		var life := fposmod(_rng.randf() + _time * _rng.randf_range(0.2, 0.45), 1.0)
		var at := Vector2(CENTER.x + _rng.randf_range(-180, 180), lerpf(60, 470, life))
		var tall := _rng.randf_range(3.0, 6.0)
		_shine.draw_colored_polygon(PackedVector2Array([at - Vector2(0, tall), at + Vector2(tall * 0.35, 0), at + Vector2(0, tall), at - Vector2(tall * 0.35, 0)]), Color(GRACE, 0.8 * power * sin(life * PI)))


# --- Dragon Capture Jar ------------------------------------------------------------------------

## Fuerza del efecto entero: entra al resolver y se va con la espera final.
func _hunt() -> float:
	return _jar_size()


func _draw_capsule(at: Vector2, tall: float, power: float) -> void:
	if power <= 0.01: return
	const R := 47.0
	for h: float in [0.0, tall]:
		_hoop(_light, at, R, h, Color(AQUA, power), 1.8)
		_hoop(_light, at, R * 1.13, h, Color(AQUA, 0.7 * power), 0.9)
	if tall < 1.0: return
	for i in range(1, 5): _hoop(_light, at, R, tall * i / 5.0, Color(AQUA, 0.36 * power), 0.7)
	for i in 14:
		var foot := at + Vector2.from_angle(i * TAU / 14 + _time * 0.5) * R
		_light.draw_line(_spot(foot), _lift(foot, tall), Color(AQUA, 0.42 * power), 0.8, true)
	Digital.plate(_light, PackedVector2Array([_spot(at - Vector2(R, 0)), _spot(at + Vector2(R, 0)), _lift(at + Vector2(R, 0), tall), _lift(at - Vector2(R, 0), tall)]), Color(AQUA, 0.12 * power))
	_light.draw_line(_spot(at - Vector2(R - 7, 0)) - Vector2(0, 5), _lift(at - Vector2(R - 7, 0), tall) + Vector2(0, 5), Color(1, 1, 1, 0.8 * power), 2.0, true)


func _draw_jar_light() -> void:
	var power := _hunt()
	_own_cell(AQUA, power)
	var u: float = _it["u"]
	for it: Dictionary in _it["seen"]:
		if not it["dragon"]: continue
		Digital.trace(_light, [Digital.cell(_it["p"], _it["z"]), Vector2(_it["at"].x, 300), Vector2(it["at"].x, 300), _home(it["at"])], 0.0, clampf(float(_it["go"]) / 0.22, 0.0, 1.0), AQUA, 0.8 * power * (1.0 - _caught()))
		Digital.lit_cell(_light, _home(it["at"]), AQUA, power * smoothstep(0.1, 0.25, float(_it["go"])), 0.2)
	for lock: Dictionary in _it["locks"]:
		var here := u if is_same(lock["tag"], _it.get("tag")) else 1.0
		if here < 0.0: continue
		if here < 1.0: _draw_capsule(lock["at"], 46.0 * smoothstep(0.02, 0.3, here) * (1.0 - smoothstep(0.75, 1.0, here)), minf(here / 0.08, 1.0) * power)
		else: _hoop(_light, lock["at"], 47.0, 0.0, Color(AQUA, power), 1.5)


## Cuanto se ha avanzado ya en el primer dragon.
func _caught() -> float:
	if not _it.has("tag"): return 0.0
	return smoothstep(0.0, 0.25, float(_it["u"])) if _it["locks"].size() < 2 else 1.0


func _draw_jar() -> void:
	var power := _hunt()
	var u: float = _it["u"]
	var told := power * smoothstep(0.08, 0.2, float(_it["go"])) * (1.0 - _caught())
	for it: Dictionary in _it["seen"]:
		Digital.caption(_face, Digital.word(FOUND if it["dragon"] else IGNORED), _spot(it["at"]) - Vector2(0, 64 if it["dragon"] else 0), 13 if it["dragon"] else 9, Color(AQUA if it["dragon"] else Color(0.62, 0.7, 0.8), told))
	if _it.has("tag") and u >= 0.0 and u < 1.0:
		var turn := smoothstep(0.3, 0.72, u)
		var base := PI if int(_it["cell"][0]) == 1 else 0.0
		var q := _quad({"at": _it["to"], "h": 18.0 * sin(u * PI), "roll": base + PI / 2 * turn})
		Paint.shade(_face, _quad({"at": _it["to"], "roll": base + PI / 2 * turn}), Vector2(3, 6), 0.4)
		var solid := 1.0 - 0.6 * sin(clampf((u - 0.1) / 0.75, 0.0, 1.0) * PI)
		Paint.card(_face, q, _it["front"], Color(solid, solid, solid, 0.55 + 0.45 * solid))
		Digital.neon(_face, Digital.closed(q), Color(AQUA, 1.0 - smoothstep(0.85, 1.0, u)), 1.3)
	for lock: Dictionary in _it["locks"]:
		var here := u if is_same(lock["tag"], _it["tag"]) else 1.0
		Digital.caption(_face, Digital.word(LOCKED), _spot(lock["at"]) - Vector2(0, 44), 13, Color(AQUA, smoothstep(0.7, 0.95, here) * power))


func _draw_jar_holo() -> void:
	var u: float = _it["u"]
	if not _it.has("tag") or u < 0.0 or u >= 1.0: return
	var base := PI if int(_it["cell"][0]) == 1 else 0.0
	Digital.slice(_holo, _quad({"at": _it["to"], "h": 18.0 * sin(u * PI), "roll": base + PI / 2 * smoothstep(0.3, 0.72, u)}), _it["front"], 0.0, 1.0, Color(AQUA, sin(clampf((u - 0.1) / 0.75, 0.0, 1.0) * PI)))


func _draw_jar_shine() -> void:
	var u: float = _it["u"]
	if not _it.has("tag") or u < 0.0 or u >= 1.0: return
	var loose := Digital.Batch.new()
	_rng.seed = _it["seed"]
	for i in 30:
		var at: Vector2 = (_it["to"] as Vector2) + Vector2.from_angle(_rng.randf() * TAU + _time * 3.0) * 42.0 * sqrt(_rng.randf())
		loose.cube(_lift(at, 46.0 * fposmod(_rng.randf() + _time, 1.0)), _rng.randf_range(0.8, 1.7), Color(AQUA, 0.8 * sin(u * PI)))
	loose.flush(_shine)


# --- Two-Pronged Attack ------------------------------------------------------------------------

func _draw_prong() -> void:
	var go: float = _it["go"]
	if go < 0.0: return
	if go >= CRASH:
		for it: Dictionary in _it["shards"]: Digital.crumble(_face, it["quad"], it["texture"], (go - CRASH) / (PINCER - CRASH), it["seed"], Vector2.INF, PAIR, it["push"])
		return
	for mark: Dictionary in _it["marks"]:
		if mark["air"]: continue
		var foe: bool = mark["p"] != _it["p"]
		var q := _quad({"at": mark["at"], "roll": mark["roll"]})
		if foe:
			for i in 4: q[i] += Vector2(sin(_time * 90.0 + i), cos(_time * 83.0)) * 1.2 * smoothstep(0.3, CRASH, go)
		var dim := 1.0 if foe else 1.0 - 0.45 * smoothstep(0.1, 0.3, go)
		Paint.card(_face, q, mark["texture"], Color(dim, dim, dim))


func _draw_prong_light() -> void:
	var go: float = _it["go"]
	_own_cell(PAIR, _rise(0.2) * _fade(maxf(go, 0.0), PINCER, 0.5))
	for mark: Dictionary in _it["marks"]:
		var foe: bool = mark["p"] != _it["p"]
		var grown := ease(minf(float(mark["age"]) / 0.2, 1.0), 0.4)
		Digital.lit_cell(_light, _home(mark["at"]), NO if foe else Digital.CYAN, grown * _fade(maxf(go, 0.0), PINCER, 0.4), 0.2)


func _draw_prong_shine() -> void:
	var go: float = _it["go"]
	var target := _prey()
	var own: Array = _it["marks"].filter(func(mark: Dictionary) -> bool: return mark["p"] == _it["p"])
	# Los enlaces: entre los dos tuyos y de cada uno al objetivo.
	var tied := 1.0 - smoothstep(0.15, 0.35, go)
	var links := []
	if own.size() > 1: links.append([own[0], own[1]])
	if not target.is_empty():
		for mark: Dictionary in own: links.append([mark, target])
		_scope(target["at"], ease(minf(float(target["age"]) / 0.2, 1.0), 0.4), Color(NO, 1.0 - smoothstep(CRASH - 0.1, CRASH, go)))
	for link: Array in links:
		var a := _spot(link[0]["at"])
		var b := _spot(link[1]["at"])
		var grown := minf(minf(float(link[0]["age"]), float(link[1]["age"])) / 0.18, 1.0)
		Digital.neon(_shine, PackedVector2Array([a, a.lerp(b, grown)]), Color(PAIR, 0.85 * tied), 1.2)
		for i in 5:
			var f := fposmod(i / 5.0 + _time * 0.6, 1.0)
			if f < grown: _shine.draw_circle(a.lerp(b, f), 2.0, Color(1, 1, 1, tied), true, -1.0, true)
	if go < 0.0 or target.is_empty(): return
	var end := _spot(target["at"])
	var alpha := 1.0 - smoothstep(CRASH, CRASH + 0.18, go)
	var head := pow(clampf((go - 0.22) / (CRASH - 0.22), 0.0, 1.0), 1.8)
	if head > 0.0 and alpha > 0.0:
		for mark: Dictionary in own: _draw_lance(_spot(mark["at"]), end, head, alpha)
	if go < CRASH: return
	var t := (go - CRASH) / (PINCER - CRASH)
	var flash := 1.0 - smoothstep(0.0, 0.5, t)
	_blob(_shine, end, Vector2(250, 210), Color(PAIR, 0.9 * flash))
	_blob(_shine, end, Vector2(80, 70), Color(1, 1, 1, flash))
	Digital.rays(_shine, end, 34, 18.0, 96.0 * (0.6 + 0.4 * ease(t, 0.3)), PAIR, _it["seed"], flash)


## Lanza de luz: punta ancha y cuerpo que se afina hacia quien la lanza.
func _draw_lance(from: Vector2, to: Vector2, head: float, alpha: float) -> void:
	var way := (to - from).normalized()
	var side := way.orthogonal()
	var tip := from.lerp(to, head)
	var tail := from.lerp(to, maxf(head * 1.25 - 0.45, 0.0))
	var full := clampf(tip.distance_to(tail) / 60.0, 0.0, 1.0)
	if full < 0.1: return
	var neck := tip - way * 34.0 * full
	var shape := PackedVector2Array([tip, neck + side * 9.0 * full, tail + side * 2.6 * full, tail - side * 2.6 * full, neck - side * 9.0 * full])
	Digital.plate(_shine, shape, Color(PAIR, 0.55 * alpha))
	Digital.neon(_shine, Digital.closed(shape), Color(1.0, 0.95, 0.75, alpha), 1.2)
	Digital.neon(_shine, PackedVector2Array([tail, tip]), Color(1, 1, 1, alpha), 2.0)
	for s: float in [-1.0, 1.0]: Digital.neon(_shine, PackedVector2Array([tail + side * s * 7.0 * full, neck + side * s * 14.0 * full]), Color(PAIR, 0.8 * alpha), 1.1)


# --- Anti Raigeki ------------------------------------------------------------------------------

## Pie de la torre: el centro de tu campo o, si hay un monstruo, la propia trampa.
func _mast() -> Vector2:
	var p: int = _it["p"]
	return Digital.cell(p, 2) if int(_visual.table.field[p][2].get("card", -1)) < 0 else _it["at"]


func _draw_mast(foot: Vector2, power: float) -> Vector2:
	var tall := 96.0 * _rise(0.25)
	for i in 5: _hoop(_shine, foot, 27.0 - 4.4 * i, tall * 0.15 * i, Color(VOLT, power), 1.7)
	var top := _lift(foot, tall)
	Digital.neon(_shine, PackedVector2Array([_spot(foot), top]), Color(1, 1, 1, power), 2.4)
	_blob(_shine, top, Vector2(110, 100), Color(VOLT, 0.85 * power))
	return top


func _draw_anti_light() -> void:
	var go := maxf(float(_it["go"]), 0.0)
	var power := _rise(0.2) * _fade(go, RETURN, 0.4)
	_own_cell(VOLT, power)
	for i in 3:
		var beat := fposmod(_time * 0.9 + i / 3.0, 1.0)
		_hoop(_light, _mast(), 36.0 + 130.0 * beat, 0.0, Color(VOLT, 0.6 * power * (1.0 - beat)), 1.0)
	# Los tuyos siguen en pie.
	var safe := smoothstep(0.15, 0.3, go) * _fade(go, RETURN, 0.5)
	for z in 5:
		if int(_visual.table.field[_it["p"]][z].get("card", -1)) >= 0: Digital.lit_cell(_light, Digital.cell(_it["p"], z), VOLT, safe, 0.1)


func _draw_anti_shine() -> void:
	var go: float = _it["go"]
	var age: float = _it["age"]
	var top := _draw_mast(_mast(), _rise(0.2) * _fade(maxf(go, 0.0), RETURN, 0.4))
	if go >= 0.0: return
	var fall := sin(clampf((age - 0.1) / 0.5, 0.0, 1.0) * PI)
	var sky := -8.0 if int(_it["p"]) == 0 else 608.0
	for i in 4: Digital.bolt(_shine, Vector2(CENTER.x + (i - 1.5) * 64.0, sky), top, VOLT, 2.6, i + int(_time * 9.0) * 31, minf(fall * 1.5, 1.0))
	# Queda cargada hasta que el motor la suelta.
	Digital.rays(_shine, top, 10, 6.0, 30.0, VOLT, int(_time * 14.0), smoothstep(0.35, 0.6, age))


func _draw_bolts() -> void:
	for hit: Dictionary in _bolts:
		var age: float = hit["age"]
		var left := _fade(age, 1.0, 0.45)
		var top := _lift(hit["from"], 96.0)
		var end := _spot(hit["to"])
		var arc := PackedVector2Array([top, top.lerp(end, 0.5) - Vector2(0, 46), end - Vector2(0, 52), end])
		Digital.neon(_shine, arc, Color(VOLT, 0.8 * left), 3.2)
		_shine.draw_polyline(arc, Color(1, 1, 1, left), 1.7, true)
		Digital.bolt(_shine, top, end, VOLT, 1.8, int(hit["seed"]) + int(age * 8.0) * 31, left)
		_blob(_shine, end, Vector2(150, 115), Color(VOLT, 0.85 * left))
		Digital.rays(_shine, end, 18, 16.0, 62.0, VOLT, int(hit["seed"]), left)


# --- Spellbinding Circle -----------------------------------------------------------------------

## Los anillos del sello, a una altura de la mesa.
func _draw_rings(at: Vector2, height: float, grow: float, turn: float, power: float) -> void:
	if power <= 0.01: return
	for ring: Array in [[60.0, 1.5], [55.0, 0.8], [42.0, 1.3], [28.0, 1.0]]: _hoop(_shine, at, float(ring[0]) * grow, height, Color(SIGIL, power), ring[1])
	for i in 6:
		var a := _lift(at + Vector2.from_angle(i * TAU / 6 - turn) * 42.0 * grow, height)
		var b := _lift(at + Vector2.from_angle((i + 2) * TAU / 6 - turn) * 42.0 * grow, height)
		Digital.neon(_shine, PackedVector2Array([a, b]), Color(SIGIL, 0.85 * power), 0.9)
		_shine.draw_circle(_lift(at + Vector2.from_angle(i * TAU / 6 + turn) * 60.0 * grow, height), 2.2, Color(1, 1, 1, power), true, -1.0, true)
	# Unos y ceros entre los dos aros.
	var font := Art.font()
	for i in 28:
		var spot := _lift(at + Vector2.from_angle(i * TAU / 28 + turn) * 48.5 * grow, height)
		_shine.draw_string(font, spot + Vector2(-2, 2.5), "01"[(i * 7) % 5 % 2], HORIZONTAL_ALIGNMENT_LEFT, -1, 7, Color(1, 1, 1, power) if i % 3 == 0 else Color(SIGIL, power))


func _draw_seal_down() -> void:
	var go: float = _it["go"]
	if go < 0.0: return
	var at: Vector2 = _it["to"]
	var down := smoothstep(0.08, 0.42, go)
	var power := minf(go / 0.1, 1.0) * (1.0 - 0.72 * smoothstep(0.66, 0.8, go)) * _fade(go, SEAL, 0.8)
	var height := lerpf(66.0, 3.0, down)
	_draw_rings(at, height, lerpf(1.16, 1.0, down), (1.0 - smoothstep(0.0, 0.6, go)) * 3.0 + go * 0.4, power)
	if down < 1.0:
		_draw_rings(at, 0.0, 1.0, 0.4, 0.22 * power)
		for i in 6:
			var ray := Vector2.from_angle(i * TAU / 6)
			_shine.draw_line(_lift(at + ray * 66.0, height), _spot(at + ray * 60.0), Color(SIGIL, 0.45 * power * (1.0 - down)), 1.0, true)
	# Cuatro puntas que se cierran sobre la carta.
	var shut := smoothstep(0.38, 0.54, go) * (1.0 - smoothstep(0.62, 0.74, go))
	if shut <= 0.01: return
	for i in 4:
		var ray := Vector2.from_angle(i * PI / 2 + PI / 4)
		var tip := _lift(at + ray * lerpf(58.0, 15.0, shut), 4.0)
		var root := _lift(at + ray * 60.0, 4.0)
		var way := (tip - root).normalized()
		Digital.neon(_shine, PackedVector2Array([root, tip]), Color(1, 1, 1, shut), 2.0)
		Digital.plate(_shine, PackedVector2Array([tip + way * 5.0, tip - way * 4.0 + way.orthogonal() * 5.5, tip - way * 4.0 - way.orthogonal() * 5.5]), Color(1, 1, 1, shut))


func _draw_circle_light() -> void:
	var go: float = _it["go"]
	if go < 0.0:
		_own_cell(SIGIL, 0.8 * _rise(0.2))
		return
	var alpha := minf(go / 0.1, 1.0) * _fade(go, SEAL, 0.7)
	_own_cell(SIGIL, alpha)
	Digital.trace(_light, [Digital.cell(_it["p"], _it["z"]), Vector2(_it["at"].x, 300), Vector2(_it["to"].x, 300), _home(_it["to"])], smoothstep(0.4, 0.6, go), clampf(go / 0.25, 0.0, 1.0), SIGIL, alpha)
	Digital.lit_cell(_light, _home(_it["to"]), SIGIL, smoothstep(0.2, 0.35, go) * alpha, 0.24)


func _draw_padlock() -> void:
	var go: float = _it["go"]
	var alpha := smoothstep(0.64, 0.72, go) * _fade(go, SEAL, 0.85)
	if alpha <= 0.01: return
	var c := _spot(_it["to"]) + Vector2(0, 3)
	var shut := smoothstep(0.68, 0.76, go)
	var arch := PackedVector2Array()
	for i in 15: arch.append(c + Vector2(-8.0 * cos(i * PI / 14), -1.0 - 13.0 * sin(i * PI / 14) - 4.0 * (1.0 - shut)))
	_face.draw_polyline(arch, Color(0.1, 0.05, 0.17, 0.92 * alpha), 7.0, true)
	Digital.neon(_face, arch, Color(SIGIL.lightened(0.2), alpha), 2.0)
	var body := PackedVector2Array([c + Vector2(-13, -1), c + Vector2(13, -1), c + Vector2(13, 17), c + Vector2(-13, 17)])
	Digital.plate(_face, body, Color(0.1, 0.05, 0.17, 0.92 * alpha))
	Digital.neon(_face, Digital.closed(body), Color(SIGIL.lightened(0.2), alpha), 1.5)
	_face.draw_circle(c + Vector2(0, 8), 2.6, Color(1, 1, 1, alpha), true, -1.0, true)
	Digital.caption(_face, Digital.word(NO_ATTACK), _spot(_it["to"]) - Vector2(0, 55), 14, Color(SIGIL.lightened(0.2), alpha))


# --- Waboku ------------------------------------------------------------------------------------

func _draw_dome(p: int, power: float, grown: float) -> void:
	if power <= 0.01: return
	var mid := Vector2(DOME_AT.x, DOME_AT.y if p == 0 else 600.0 - DOME_AT.y)
	var at := func(tilt: float, round: float) -> Vector2:
		return _lift(mid + Vector2(cos(round) * DOME_SIZE.x, sin(round) * DOME_SIZE.y) * cos(tilt) * grown, DOME_SIZE.z * sin(tilt) * grown)
	for j in 6:
		var line := PackedVector2Array()
		for i in 65: line.append(at.call(j / 6.0 * PI / 2, i * TAU / 64))
		if j == 0:
			Digital.plate(_light, line, Color(CALM, 0.07 * power))
			Digital.neon(_light, line, Color(CALM, power), 1.7)
		else: _light.draw_polyline(line, Color(CALM, 0.42 * power), 0.9, true)
	for i in 12:
		var line := PackedVector2Array()
		for k in 25: line.append(at.call(k / 24.0 * PI, i * PI / 12))
		_light.draw_polyline(line, Color(CALM, 0.42 * power), 0.9, true)


func _draw_waboku_light() -> void:
	var go: float = _it["go"]
	if go < 0.0: return
	var p: int = _it["p"]
	_own_cell(CALM, _fade(go, DOME, 0.5) * minf(go / 0.1, 1.0))
	# Tres emisores delante de tu campo; despues, la cupula.
	var lit := minf(go / 0.15, 1.0) * (1.0 - smoothstep(0.5, 0.75, go))
	var tall := 84.0 * ease(minf(go / 0.25, 1.0), 0.4)
	var y := 330.0 if p == 0 else 270.0
	for x: float in [420.0, 525.0, 630.0]:
		var at := Vector2(x, y)
		_hoop(_light, at, 17.0, 0.0, Color(CALM, lit), 1.4)
		_hoop(_light, at, 25.0, 0.0, Color(CALM, 0.6 * lit), 0.8)
		Digital.neon(_light, PackedVector2Array([_spot(at), _lift(at, tall)]), Color(1, 1, 1, lit), 1.9)
		Digital.neon(_light, PackedVector2Array([_spot(at), _lift(at, tall)]), Color(CALM, 0.4 * lit), 6.0)
	for i in 3: Digital.neon(_light, PackedVector2Array([_lift(Vector2(420, y), tall * (0.7 + 0.15 * i)), _lift(Vector2(630, y), tall * (0.7 + 0.15 * i))]), Color(CALM, 0.6 * lit * smoothstep(0.12, 0.25, go)), 0.9)
	_draw_dome(p, smoothstep(0.25, 0.45, go) * _fade(go, DOME, 0.65), ease(clampf((go - 0.22) / 0.4, 0.0, 1.0), 0.4))


func _draw_block() -> void:
	_draw_dome(_block["p"], 0.95 * _fade(float(_block["age"]) / BLOCK, 1.0, 0.45), 1.0)


func _draw_block_shine() -> void:
	var t := float(_block["age"]) / BLOCK
	var at := _lift(_block["at"], 26.0)
	var flash := 1.0 - smoothstep(0.0, 0.5, t)
	_blob(_shine, at, Vector2(130, 120), Color(CALM, 0.9 * flash))
	Digital.rays(_shine, at, 24, 14.0, 66.0, CALM, 3, flash)
	for i in 3:
		var radius := (14.0 + 16.0 * i) * (0.6 + 0.8 * ease(t, 0.4))
		for k in 6: Digital.neon(_shine, _bow(at, radius, k * TAU / 6 + i * 0.4), Color(CALM.lightened(0.2), (1.0 - t) * (1.0 - 0.22 * i)), 1.6)


static func _bow(at: Vector2, radius: float, from: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 7: out.append(at + Vector2.from_angle(from + i * 0.11) * radius * Vector2(1, 0.75))
	return out


# --- Reverse Trap ------------------------------------------------------------------------------

func _flip_power() -> float:
	var go: float = _it.get("go", -1.0)
	return smoothstep(0.28, 0.42, go) * (1.0 - smoothstep(0.72, 0.86, go))


## Circulo que abarca a los dos campos.
func _flip_shape(grow: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 72: out.append(_spot(CENTER) + Vector2.from_angle(i * TAU / 72) * Vector2(222, 158) * grow)
	return out


func _draw_flip() -> void:
	if str(_it.get("kind", "")) != "reverse": return
	var power := _flip_power()
	if power > 0.01: _flip.draw_colored_polygon(_flip_shape(maxf(power, 0.05)), Color.WHITE)


func _draw_reverse() -> void:
	var go: float = _it["go"]
	if go < 0.0: return
	var turn := smoothstep(0.35, 0.8, go)
	var alpha := minf(go / 0.12, 1.0) * _fade(go, SWAP, 0.85) * (1.0 - _flip_power())
	for who: Dictionary in _it["who"]:
		if not is_same(_visual.table.field[who["p"]][who["z"]], who["object"]): continue
		var now := _change(who["p"], who["z"])
		var gain: Array = who["was"] if turn < 0.5 else now
		# Solo se enseña lo que cambia de verdad.
		if gain == [0, 0] or (turn >= 0.5 and now == who["was"]): continue
		var i := 0 if int(gain[0]) != 0 else 1
		var up := int(gain[i]) > 0
		var tone := YES if up else NO
		var at := _spot(who["at"]) - Vector2(0, 54)
		Digital.caption(_face, ("%s %+d" % [["ATK", "DEF"][i], int(gain[i])]).replace("-", "−"), at - Vector2(7, 0), 13, Color(tone.lightened(0.2), alpha))
		_chevrons(at + Vector2(37, 0), up, Color(tone, alpha))


func _draw_reverse_light() -> void:
	var go: float = _it["go"]
	if go < 0.0: return
	var alpha := minf(go / 0.12, 1.0) * _fade(go, SWAP, 0.8)
	_own_cell(FLIP, alpha)
	for k in 3:
		var t := clampf((go - 0.06 * k) / 0.45, 0.0, 1.0)
		_hoop(_light, _it["at"], 40.0 + 170.0 * ease(t, 0.5), 0.0, Color(FLIP, 0.8 * (1.0 - t)), 1.4)
	var turned := go > 0.58
	for who: Dictionary in _it["who"]:
		var up := int(who["was"][0]) + int(who["was"][1]) > 0
		Digital.lit_cell(_light, _home(who["at"]), YES if up != turned else NO, alpha, 0.28)


func _draw_reverse_shine() -> void:
	var power := _flip_power()
	if power <= 0.01: return
	Digital.neon(_shine, Digital.closed(_flip_shape(power)), Color(1, 1, 1, power), 2.0)
	for grow: float in [1.05, 1.11]: Digital.neon(_shine, Digital.closed(_flip_shape(power * grow)), Color(FLIP, 0.8 * power), 1.1)
	# Dos flechas que giran por dentro.
	var spin := smoothstep(0.35, 0.8, float(_it["go"])) * PI
	for side in 2:
		var arc := PackedVector2Array()
		for i in 25: arc.append(_spot(CENTER) + Vector2.from_angle(side * PI + spin - 0.8 + i / 24.0 * 1.6) * Vector2(140, 100))
		Digital.neon(_shine, arc, Color(FLIP, power), 2.2)
		var way := (arc[24] - arc[21]).normalized()
		Digital.plate(_shine, PackedVector2Array([arc[24] + way * 14.0, arc[24] + way.orthogonal() * 9.0, arc[24] - way.orthogonal() * 9.0]), Color(FLIP.lightened(0.2), power))


# --- dibujo ------------------------------------------------------------------------------------

func _draw_light() -> void:
	if not _block.is_empty(): _draw_block()
	match str(_it.get("kind", "")):
		"fissure": _draw_fissure_light()
		"wipe": _draw_wipe_light()
		"grace": _draw_grace_light()
		"jar": _draw_jar_light()
		"prong": _draw_prong_light()
		"anti": _draw_anti_light()
		"circle": _draw_circle_light()
		"waboku": _draw_waboku_light()
		"reverse": _draw_reverse_light()


func _draw_face() -> void:
	if not _block.is_empty():
		var age: float = _block["age"]
		Digital.caption(_face, Digital.word(NO_DAMAGE), _spot(Vector2(DOME_AT.x, DOME_AT.y if int(_block["p"]) == 0 else 600.0 - DOME_AT.y)), 26, Color(CALM, smoothstep(0.0, 0.1, age) * _fade(age, BLOCK, 0.7)))
	match str(_it.get("kind", "")):
		"fissure": _draw_fissure()
		"wipe": _draw_wipe()
		"grace": _draw_grace()
		"jar": _draw_jar()
		"prong": _draw_prong()
		"circle":
			_draw_held(5.0, 0.75)
			_draw_padlock()
		"reverse": _draw_reverse()


func _draw_holo() -> void:
	if str(_it.get("kind", "")) == "jar": _draw_jar_holo()


func _draw_shine() -> void:
	_draw_bolts()
	if not _block.is_empty(): _draw_block_shine()
	match str(_it.get("kind", "")):
		"fissure": _draw_fissure_shine()
		"wipe": _draw_wipe_shine()
		"grace": _draw_grace_shine()
		"jar": _draw_jar_shine()
		"prong": _draw_prong_shine()
		"anti": _draw_anti_shine()
		"circle":
			if _it.has("to") and float(_it["go"]) < 0.0: _scope(_it["to"], ease(clampf(float(_it["aimed"]) / 0.2, 0.0, 1.0), 0.4), Color(SIGIL, 0.9))
			_draw_seal_down()
		"reverse": _draw_reverse_shine()
