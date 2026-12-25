extends "res://scenes/duel/duel_tribute_fx.gd"
## Sacrificio en el juego de Kaiba (Pen de Kaiba, K13): un escaner recorre a los elegidos, se
## deshacen en cubos de datos y con ellos se construye el monstruo nuevo, linea a linea. Al caer
## se levanta la cuadricula del suelo. Los avisos y el orden son los de duel_tribute_fx.gd.

const Digital := preload("res://scenes/duel/duel_digital.gd")
const PACE := [0.72, 0.85]         # con uno y con dos: algo mas pausado que el de Yugi
const QUICK := 1.7                 # version corta
const WIDTH := [104.0, 128.0]

const PARTING := 0.3               # lo que tarda en deshacerse antes de salir al cementerio

var brief := false
var light: Node2D                  # duel_grave_kaiba.gd; sin el ataque moderno no hay
var _holo: Node2D
var _parting := false              # lo ofrecido va al cementerio, no a una invocacion


func _init() -> void:
	super()
	_holo = _layer(_draw_holo, false)
	_holo.material = Digital.light_material()
	move_child(_holo, _shine.get_index())


func _refresh() -> void:
	super()
	_holo.queue_redraw()


func _pace(kind: int) -> float:
	return PACE[kind] * (QUICK if brief else 1.0)


## Los tics del dibujo; el evento dura mas o menos segun _pace.
func _tick() -> float:
	return super() * (_pace(_landing["kind"]) if not _landing.is_empty() else 1.0)


func _notice(what: String, p: int, z: int) -> int:
	# Para invocar, el motor marca antes la carta. Sin marca es el coste o el efecto de otra (Share
	# the Pain, los rituales) y ningun monstruo vendra a recoger sus cubos. Tampoco si es del otro
	# lado de la mesa (Soul Exchange): se apunta en la cuenta de su dueño, no en la de quien invoca.
	_parting = false
	if what == "offer":
		var foreign: bool = _visual._phase_player >= 0 and _visual._phase_player != p
		_parting = foreign or not (_visual.table.field[p][z].is_empty() or _visual._taken_at(p, z) or _chosen(p, z))
		if _parting: _visual._tributes[p] = 0       # ni cuentan para la siguiente invocacion
	var ticks := super(what, p, z)
	return ceili(ticks / _pace(mini(z, 2) - 1)) if what == "land" else ticks


func _chosen(p: int, z: int) -> bool:
	return _marks.any(func(mark: Dictionary) -> bool: return mark["p"] == p and mark["z"] == z and not mark["leaving"])


## Cada carta ofrecida se reconstruye en el cementerio de su dueño. Si ningun monstruo viene a
## recoger sus cubos, van todos alli; si no, se reparten entre los dos sitios.
func _to_grave(p: int, objects: Array) -> void:
	if _parting: _energy.resize(_energy.size() - objects.size())
	if light == null: return
	var first := _gone.size() - objects.size()
	for i in objects.size():
		light.send(int(objects[i].get("owner", p)), int(objects[i].get("card", -1)), _gone[first + i]["quad"], PARTING, Vector2(0, -46), 0 if brief else 1)


## La carta no vuelve a verse en su casilla mientras sus cubos van de camino.
func _forget(keep: bool) -> void:
	super(keep or not _gone.is_empty() or (light != null and light.busy()))


func _mark(p: int, z: int) -> void:
	super(p, z)
	for mark: Dictionary in _marks: mark["color"] = Digital.CYAN


func _offer(p: int) -> void:
	var before := _gone.size()
	var objects := _marks.filter(func(mark: Dictionary) -> bool: return mark["p"] == p and not mark["leaving"]).map(func(mark: Dictionary) -> Dictionary: return mark["object"])
	super(p)
	# Cada nube de cubos conserva los colores de su carta.
	for i in range(before, _gone.size()): _energy[_energy.size() - _gone.size() + i]["texture"] = _gone[i]["texture"]
	_to_grave(p, objects)


func _land(event: Dictionary, kind: int) -> void:
	super(event, kind)
	_landing["color"] = Digital.CYAN


# --- postura -----------------------------------------------------------------------------------

## La carta nueva, de cara y sobre su casilla mientras se construye.
func _built_quad() -> PackedVector2Array:
	var at := DuelCamera.project(_landing["goal"]) - Vector2(0, 74.0 if _landing["p"] == 0 else 10.0)
	var width: float = WIDTH[_landing["kind"]]
	at.y = maxf(at.y, width * 0.725 + 24.0)
	return Digital.facing(at, width, _landing["p"] == 1)


func _card_quad() -> PackedVector2Array:
	var gather: float = GATHER[_landing["kind"]]
	var t: float = _tick() / gather
	if t < 1.0: return _between(_landing["from"], _built_quad(), 1.0 - (1.0 - t) * (1.0 - t))
	var k := clampf((_tick() - IMPACT[_landing["kind"]] + DROP) / DROP, 0.0, 1.0)
	return _between(_built_quad(), _quad({"at": _landing["goal"], "roll": _landing["rest"]}), k * k)


## 0-1: parte de arriba que aun es luz.
func _unbuilt() -> float:
	var gather: float = GATHER[_landing["kind"]]
	return 1.0 - smoothstep(gather * 0.7, IMPACT[_landing["kind"]] - DROP - 1.0, _tick())


func _texture_now() -> Texture2D:
	return _landing["front"] if _landing["turns"] and _tick() < GATHER[_landing["kind"]] * 0.5 else _landing["back"]


# --- dibujo ------------------------------------------------------------------------------------

func _draw() -> void:
	for mark: Dictionary in _marks: _shadow(_pose(mark))


func _draw_light() -> void:
	for mark: Dictionary in _marks: _blob(_light, _middle(_quad(_pose(mark))), Vector2(180, 190), Color(Digital.CYAN, 0.45 * float(mark["rise"])))
	if not _landing.is_empty():
		var power := _column_power()
		var gather := clampf(_tick() / GATHER[_landing["kind"]], 0.0, 1.0)
		var goal := Digital.cell(_landing["p"], _landing["z"])
		if not _landing["hit"]: Digital.lit_cell(_light, goal, Digital.CYAN, gather, 0.4)
		if power > 0.0: _cone(goal, _card_quad(), power)
	if not _after.is_empty():
		var t: float = _after["age"] / SETTLE
		var big: bool = _after["kind"] > 0
		Digital.wave(_light, Vector2(_after["goal"].x, 360.0 if _after["p"] == 0 else 240.0), lerpf(20.0, 175.0 if big else 115.0, 1.0 - pow(1.0 - t, 2.0)), 42.0 if big else 32.0, 26.0 if big else 15.0, Digital.CYAN, 1.0 - t)


func _cone(at: Vector2, q: PackedVector2Array, power: float) -> void:
	var low := [q[3], q[2]] if q[3].y > q[0].y else [q[1], q[0]]
	var left := DuelCamera.project(at + Vector2(-30, 0))
	var right := DuelCamera.project(at + Vector2(30, 0))
	var near := Color(Digital.CYAN, 0.36 * power)
	var far := Color(Digital.CYAN, 0.12 * power)
	_blend(_light, [low[0], low[1], right, left], [far, far, near, near])
	for i in 9: _light.draw_line((low[0] as Vector2).lerp(low[1], i / 8.0), left.lerp(right, i / 8.0), Color(Digital.CYAN, 0.3 * power), 0.9, true)


func _draw_face() -> void:
	for piece: Dictionary in _gone:
		Digital.crumble(_face, piece["quad"], piece["texture"], float(piece["age"]) / DISSOLVE, piece["seed"], _middle(piece["quad"]) - Vector2(0, 46), Digital.CYAN)
	for mark: Dictionary in _marks:
		var quad := _quad(_pose(mark))
		Paint.card(_face, quad, mark["texture"], Color(1, 1, 1).lerp(Color(0.6, 0.85, 1.0), 0.5 * float(mark["rise"])))
		Paint.glow(_face, quad, Digital.CYAN, 0.9 * float(mark["rise"]))
	var cubes := Digital.Batch.new()
	for energy: Dictionary in _energy: _add_energy(cubes, energy)
	if not _landing.is_empty():
		var quad := _card_quad()
		var s := _unbuilt()
		Digital.slice(_face, quad, _texture_now(), 0.0, s, Color(0.05, 0.12, 0.2, 0.5))
		Digital.slice(_face, quad, _texture_now(), s, 1.0)
		var shine := 1.0 if not _landing["hit"] else _fade(_after.get("age", 1.0), 0.2)
		Paint.glow(_face, quad, Digital.CYAN, shine)
		if s > 0.02 and _tick() > GATHER[_landing["kind"]] * 0.8: _add_builders(cubes, quad, s)
	cubes.flush(_face)
	var mine := _marks.filter(func(mark: Dictionary) -> bool: return mark["p"] == 0)
	if _total > 1 and not mine.is_empty():
		_draw_count(TEXT.get(Assets.lang, TEXT["e"]), mini(mine.size(), _total), _total, _above(DuelGeometry.zone(0, 2), 164.0), Digital.CYAN, mine[0]["rise"])


## Los cubos esperan sobre su casilla y despues viajan en arco a la del monstruo nuevo.
func _add_energy(cubes: Digital.Batch, energy: Dictionary) -> void:
	var born := clampf((float(energy["age"]) - 0.1) / 0.3, 0.0, 1.0)
	if born <= 0.0: return
	var start := _lift(energy["at"], 46.0) + Vector2(0, 3.0 * sin(_time * 4.0 + float(energy["at"].x)))
	var seed_at := int(energy["at"].x) + 31
	if not _landing.is_empty():
		var goal := _middle(_built_quad())
		var bend := (start + goal) / 2.0 - Vector2(0, 84)
		var run: float = _tick() / (GATHER[_landing["kind"]] * 1.25)
		Digital.stream(cubes, energy["texture"], start, bend, goal, smoothstep(0.35, 1.35, run), smoothstep(0.0, 1.0, run), 80, 34.0, 5.4, seed_at, Digital.CYAN)
		return
	var colors := Digital.palette(energy["texture"])
	var power := born * _fade(energy["age"], LOST, 0.7)
	_rng.seed = seed_at
	for i in 46:
		var angle := _rng.randf() * TAU + _time * _rng.randf_range(1.0, 2.6)
		var reach := _rng.randf_range(4, 34) * (1.8 - 0.8 * born)
		cubes.cube(start + Vector2(cos(angle) * reach, sin(angle) * reach * 0.55 + _rng.randf_range(-12, 12)), _rng.randf_range(1.4, 4.0), Color(colors[_rng.randi() % colors.size()].lerp(Digital.CYAN, 0.35), power))


## Piezas que bajan a su sitio por encima de la raya del escaner.
func _add_builders(cubes: Digital.Batch, quad: PackedVector2Array, s: float) -> void:
	var colors := Digital.palette(_landing["back"])
	_rng.seed = 61
	for i in 74 if _landing["kind"] > 0 else 44:
		var fall := fposmod(_rng.randf() + _time * _rng.randf_range(1.4, 2.6), 1.0)
		var u := _rng.randf_range(-0.12, 1.12)
		cubes.cube(Digital.spot(quad, u, lerpf(-0.18, s, fall)), _rng.randf_range(1.2, 3.6), Color(colors[_rng.randi() % colors.size()].lerp(Digital.CYAN, 0.5), sin(fall * PI) * minf(s * 4.0, 1.0)))


func _draw_holo() -> void:
	for mark: Dictionary in _marks:
		var quad := _quad(_pose(mark))
		Digital.slice(_holo, quad, mark["texture"], 0.0, _swept(mark), Color(Digital.CYAN, 0.8 * float(mark["rise"])))
	if not _landing.is_empty(): Digital.slice(_holo, _card_quad(), _texture_now(), 0.0, _unbuilt(), Color(Digital.CYAN, 1.0))


## Altura del escaner sobre una carta elegida: baja y sube sin parar.
func _swept(mark: Dictionary) -> float:
	return 0.5 - 0.44 * cos(_time * 2.4 + float(mark["z"]))


func _draw_shine() -> void:
	for mark: Dictionary in _marks:
		var quad := _quad(_pose(mark))
		var power: float = mark["rise"]
		Digital.scanner(_shine, quad, _swept(mark), Digital.CYAN, power, 0.18)
		Digital.brackets(_shine, quad, Color(1, 1, 1, 0.9 * power), 1.4, 0.22, 0.12)
	if not _landing.is_empty() and not _landing["hit"]:
		var s := _unbuilt()
		var quad := _card_quad()
		var built := smoothstep(0.7, 1.0, _tick() / GATHER[_landing["kind"]])
		if s > 0.0 and s < 1.0: Digital.scanner(_shine, quad, s, Digital.CYAN, built)
		Digital.brackets(_shine, quad, Color(1, 1, 1, 0.9 * built * _column_power()), 1.9, 0.15, 0.06)
	if not _after.is_empty():
		var flash := _fade(_after["age"], 0.25)
		_blob(_shine, DuelCamera.project(_after["goal"]), Vector2(280, 200) * (1.0 if _after["kind"] > 0 else 0.7), Color(Digital.CYAN, 0.8 * flash))
