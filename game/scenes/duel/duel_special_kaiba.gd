extends "res://scenes/duel/duel_fx_layer.gd"
## Invocacion especial en el juego de Kaiba (Pen de Kaiba, K18; LauncherSettings.tribute_style): un
## portal de datos se abre en la casilla y el monstruo baja por el escaneado. Los monstruos de ritual
## rompen la simulacion: un sello violeta, la pantalla falla, se agrieta y se repara con ellos dentro.
## La presentacion avisa con on_special y marca el tramo con "special_tag"; las invocaciones con
## animacion propia (Monster Reborn, la fusion) no pasan por aqui.

const Digital := preload("res://scenes/duel/duel_digital.gd")
const Glitch := preload("res://scenes/duel/duel_glitch.gdshader")
const VIOLET := Color(0.62, 0.36, 1.0)
const MAGENTA := Color(1.0, 0.24, 0.78)
const GREEN := Color(0.35, 1.0, 0.67)
const QUICK := 1.8                 # version corta
const SETTLE := 0.6                # onda tras la caida
const DROP := 5.0
## Tics de cada paso: abrirse, empezar y acabar de formarse la carta, golpe y final.
const PORTAL := {"open": 9.0, "born": 9.0, "built": 30.0, "hit": 38.0, "end": 42.0}
const RITUAL := {"open": 14.0, "born": 27.0, "built": 40.0, "hit": 58.0, "end": 66.0}
const BREAK := 25.0                # el ritual: la simulacion se rompe y se repara
const MEND := 50.0
const CALLED := {"s": "INVOCACIÓN ESPECIAL", "e": "SPECIAL SUMMON", "f": "INVOCATION SPÉCIALE", "g": "SPEZIALBESCHWÖRUNG", "i": "EVOCAZIONE SPECIALE", "j": "特殊召喚"}
const FAULT := {"s": "ERROR 0x7F  REGLA DESCONOCIDA", "e": "ERROR 0x7F  UNKNOWN RULE", "f": "ERREUR 0x7F  RÈGLE INCONNUE", "g": "FEHLER 0x7F  UNBEKANNTE REGEL", "i": "ERRORE 0x7F  REGOLA IGNOTA", "j": "エラー 0x7F  未知のルール"}
const MENDED := {"s": "SIMULACIÓN RESTAURADA", "e": "SIMULATION RESTORED", "f": "SIMULATION RÉTABLIE", "g": "SIMULATION WIEDERHERGESTELLT", "i": "SIMULAZIONE RIPRISTINATA", "j": "シミュレーション復旧"}

var brief := false
var slam: Node                     # duel_slam.gd
var _it := {}                      # la invocacion en curso
var _after := {}                   # onda tras la caida
var _time := 0.0
var _holo: Node2D
var _top: Node2D
var _fault: ColorRect


func _init() -> void:
	super()
	name = "SpecialFx"
	_holo = _layer(_draw_holo, false)
	_holo.material = Digital.light_material()
	move_child(_holo, _shine.get_index())
	_fault = ColorRect.new()
	_fault.position = Vector2(230, 0)
	_fault.size = Vector2(570, 600)
	_fault.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fault.material = ShaderMaterial.new()
	_fault.material.shader = Glitch
	_fault.visible = false
	add_child(_fault)
	_top = _layer(_draw_top, false)


func setup(visual: Node2D) -> void:
	_visual = visual
	_visual.on_special = _notice
	_it = {}
	_after = {}
	_fault.visible = false
	_refresh()


func busy() -> bool:
	return not (_it.is_empty() and _after.is_empty())


func _refresh() -> void:
	super()
	_holo.queue_redraw()
	_top.queue_redraw()


## Los tics que dura la entrada de este monstruo.
func _notice(event: Dictionary) -> int:
	return ceili((RITUAL if _is_ritual(event) else PORTAL)["end"] / (QUICK if brief else 1.0))


static func _is_ritual(event: Dictionary) -> bool:
	var card := CardDB.by_id(int(event.get("card", -1)))
	return int(event.get("flags", 2)) & 2 != 0 and not card.is_empty() and CardDB.group_of(card) == CardDB.Group.RITUAL


func _process(delta: float) -> void:
	if _visual == null: return
	delta = NativeClock.ticks(delta) / NativeClock.HZ
	_time += delta
	var active: Dictionary = _visual.active
	if active.has("special_tag") and not is_same(active["special_tag"], _it.get("tag")): _start(active)
	if not _it.is_empty():
		if not is_same(active.get("special_tag"), _it["tag"]):
			if not _it["hit"]: _hit()
			_it = {}
		elif not _it["hit"] and _now() >= _it["steps"]["hit"]: _hit()
	if not _after.is_empty():
		_after["age"] += delta
		if _after["age"] > SETTLE: _after = {}
	_show_fault()
	if busy() or _drawn: _refresh()


func _start(event: Dictionary) -> void:
	var p := int(event["p"]) & 1
	var z := clampi(int(event.get("zone", 0)), 0, 4)
	var flags := int(event.get("flags", 2))
	var card := int(event.get("card", -1))
	var ritual := _is_ritual(event)
	_it = {"tag": event["special_tag"], "p": p, "z": z, "card": card, "face": flags & 2 != 0, "ritual": ritual, "steps": RITUAL if ritual else PORTAL, "hit": false,
		"goal": DuelGeometry.zone(p, z), "cell": Digital.cell(p, z), "roll": (PI if p == 1 else 0.0) + (PI / 2.0 if flags & 1 else 0.0),
		"texture": _card_texture(card, flags & 2 != 0), "color": VIOLET if ritual else Digital.CYAN, "seed": randi() % 1000}


func _hit() -> void:
	_it["hit"] = true
	if slam != null: slam.hit(_it["p"], _it["z"], _it["card"], _it["face"])
	_after = {"cell": _it["cell"], "goal": _it["goal"], "color": _it["color"], "age": 0.0}
	Audio.play_sfx(_visual.game + "/voice/internal/card_move.wav")


func _now() -> float:
	return _tick() * (QUICK if brief else 1.0)


## 0-1 entre dos momentos de la entrada.
func _span(from: float, to: float) -> float:
	return clampf((_now() - from) / (to - from), 0.0, 1.0)


# --- postura -----------------------------------------------------------------------------------

func _middle_of_card() -> Vector2:
	var at := DuelCamera.project(_it["goal"]) - Vector2(0, 74.0 if _it["p"] == 0 else 10.0)
	at.y = maxf(at.y, 106.0)
	return at


func _card_quad() -> PackedVector2Array:
	var steps: Dictionary = _it["steps"]
	var width := 122.0 if _it["ritual"] else 108.0
	var built := smoothstep(0.0, 1.0, _span(steps["born"], steps["built"]))
	var high := Digital.facing(_middle_of_card() - Vector2(0, 0.0 if _it["ritual"] else 34.0 * (1.0 - built)), width, _it["p"] == 1)
	var fall := _span(steps["hit"] - DROP, steps["hit"])
	return _between(high, _quad({"at": _it["goal"], "roll": _it["roll"]}), fall * fall)


## 0-1: parte de arriba que aun es luz.
func _unbuilt() -> float:
	return 1.0 - smoothstep(0.0, 1.0, _span(_it["steps"]["born"] + 4.0, _it["steps"]["built"]))


## Fuerza de lo que rodea a la carta; se apaga al caer.
func _power() -> float:
	var steps: Dictionary = _it["steps"]
	return smoothstep(0.0, 1.0, _span(0.0, steps["open"])) * (1.0 - _span(steps["hit"] - DROP, steps["end"]))


## Cuanto falla la simulacion.
func _broken() -> float:
	if _it.is_empty() or not _it["ritual"]: return 0.0
	var early := 0.35 * maxf(1.0 - absf(_now() - 6.0) / 3.0, 0.0) + 0.45 * maxf(1.0 - absf(_now() - 15.0) / 3.0, 0.0)
	var main := _span(BREAK - 4.0, BREAK + 2.0) * (1.0 - _span(MEND - 6.0, _it["steps"]["hit"]))
	return clampf(maxf(early, main), 0.0, 1.0)


func _show_fault() -> void:
	var amount := _broken()
	_fault.visible = amount > 0.01
	if not _fault.visible: return
	var shader: ShaderMaterial = _fault.material
	shader.set_shader_parameter("amount", amount)
	shader.set_shader_parameter("beat", floorf(_time * 13.0))
	shader.set_shader_parameter("focus", (_middle_of_card() - _fault.position) / _fault.size)
	shader.set_shader_parameter("reach", Vector2(0.62, 0.46) * (0.6 + 0.4 * amount))


# --- dibujo ------------------------------------------------------------------------------------

func _draw_light() -> void:
	if not _it.is_empty():
		if _it["ritual"]: _draw_seal()
		else: _draw_gate()
	if not _after.is_empty():
		var t: float = _after["age"] / SETTLE
		Digital.wave(_light, _after["cell"], lerpf(20.0, 130.0, 1.0 - pow(1.0 - t, 2.0)), 34.0, 18.0, _after["color"], 1.0 - t)


## Portal: marcos de la casilla, pistas que lo alimentan y la columna por la que baja.
func _draw_gate() -> void:
	var at: Vector2 = _it["cell"]
	var power := _power()
	var open := smoothstep(0.0, 1.0, _span(0.0, _it["steps"]["open"]))
	var foot := DuelCamera.project(at)
	_blob(_light, foot, Vector2(250, 190), Color(Digital.CYAN, 0.32 * power))
	if open > 0.3: Digital.plate(_light, Digital.octagon(at, 1.24 * open), Color(0.05, 0.25, 0.7, 0.26 * power))
	for ring: Array in [[1.5, 1.2, 0.6], [1.24, 1.6, 0.9], [1.0, 1.0, 0.6]]:
		Digital.neon(_light, Digital.closed(Digital.octagon(at, float(ring[0]) * open)), Color(Digital.CYAN.lightened(0.3), float(ring[2]) * power), ring[1])
	for i in 8:
		var way := Vector2.from_angle(TAU / 16.0 + i * TAU / 8.0)
		var from := at + way * Vector2(116, 98)
		Digital.trace(_light, [from, Vector2(from.x, at.y + way.y * 66.0), at + way * Vector2(50, 60)], _span(6.0, 16.0), _span(0.0, 9.0), Digital.CYAN, power * (1.0 - _span(12.0, 18.0)))
	Digital.rising(_light, at, Digital.CYAN, fposmod(_now() / 26.0, 1.3), 60.0, 0.8 * power, 3)
	_column(at, 40.0, power * _span(5.0, 12.0), Digital.CYAN)
	_blob(_light, _middle(_card_quad()), Vector2(220, 250), Color(Digital.CYAN, 0.35 * power * _span(_it["steps"]["born"], _it["steps"]["built"])))


func _column(at: Vector2, half: float, power: float, color: Color) -> void:
	if power <= 0.01: return
	var left := DuelCamera.project(at - Vector2(half, 0))
	var right := DuelCamera.project(at + Vector2(half, 0))
	var high := minf(left.y, 330.0)
	var top := [left + Vector2(-8, -high), right + Vector2(8, -high)]
	var near := Color(color, 0.15 * power)
	var far := Color(color, 0.0)
	_blend(_light, [top[0], top[1], right, left], [far, far, near, near])
	for side: Array in [[left, top[0]], [right, top[1]]]:
		_light.draw_primitive(PackedVector2Array([side[0] - Vector2(1, 0), side[0] + Vector2(1, 0), side[1]]), PackedColorArray([Color(color, 0.9 * power), Color(color, 0.9 * power), far]), PackedVector2Array())
	_rng.seed = 11
	for i in 22:
		var run := fposmod(_rng.randf() - _time * _rng.randf_range(0.7, 1.6), 1.0)
		var place := left.lerp(right, _rng.randf_range(-0.1, 1.1)) - Vector2(0, high * (1.0 - run))
		_light.draw_line(place, place - Vector2(0, _rng.randf_range(8, 30)), Color(color.lightened(0.4), 0.7 * power * run), 1.1, true)


## Sello del ritual: anillos, triangulos y signos de circuito que giran sobre la mesa.
func _draw_seal() -> void:
	var at: Vector2 = _it["cell"]
	var power := 0.7 * _power()
	var big := 78.0 * (0.4 + 0.6 * smoothstep(0.0, 1.0, _span(0.0, _it["steps"]["open"])))
	var turn := _time * 0.7
	_blob(_light, DuelCamera.project(at), Vector2(330, 250), Color(VIOLET, 0.42 * power))
	for ring: Array in [[1.0, 2.2, 1.0], [1.1, 1.0, 0.7], [0.8, 1.2, 0.9], [0.44, 1.2, 0.9]]: Digital.neon(_light, _loop(at, big * float(ring[0]), 0.0, 48), Color(VIOLET.lightened(0.2), float(ring[2]) * power), ring[1])
	for way: float in [1.0, -1.0]: Digital.neon(_light, _loop(at, big * 0.8, turn * way + (0.0 if way > 0.0 else PI), 3), Color(VIOLET.lightened(0.3), 0.9 * power), 1.5)
	_rng.seed = 5
	for i in 18:
		var out := Vector2.from_angle(i * TAU / 18.0 - turn * 0.6)
		var sign := PackedVector2Array()
		for k in 4: sign.append(DuelCamera.project(at + out * big * (0.9 + 0.05 * _rng.randi_range(-1, 1)) + out.orthogonal() * big * 0.05 * _rng.randi_range(-1, 1)))
		_light.draw_polyline(sign, Color(Digital.ICE, power), 1.2, true)
	for i in 8:
		var out := Vector2.from_angle(i * TAU / 8.0 + 0.39)
		var from := at + out * big * 1.1
		var bend := from + out * 14.0
		Digital.trace(_light, [from, bend, bend + Vector2(26.0 * signf(out.x), 0)], 0.0, _span(6.0, 18.0), Digital.CYAN, 0.8 * power)
	_column(at, 26.0, power * _span(12.0, 20.0), VIOLET)
	_blob(_light, _middle_of_card(), Vector2(430, 430), Color(VIOLET, 0.5 * _span(BREAK - 3.0, BREAK) * power))


## Circulo o poligono de la mesa, en pantalla y cerrado.
static func _loop(at: Vector2, radius: float, turn: float, sides: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in sides + 1: out.append(DuelCamera.project(at + Vector2.from_angle(turn - PI / 2.0 + i * TAU / sides) * radius))
	return out


func _draw_face() -> void:
	if _it.is_empty(): return
	if _it["ritual"]: _draw_cracks()
	var steps: Dictionary = _it["steps"]
	var cubes := Digital.Batch.new()
	if _it["ritual"] and not brief: _pull_tributes(cubes)
	if _now() >= steps["born"]:
		var quad := _card_quad()
		var s := _unbuilt()
		Digital.slice(_face, quad, _it["texture"], 0.0, s, Color(0.05, 0.12, 0.2, 0.5 * _span(steps["born"], steps["born"] + 4.0)))
		Digital.slice(_face, quad, _it["texture"], s, 1.0)
		if s < 0.98: Paint.glow(_face, quad, _it["color"], (1.0 - s) * (1.0 if not _it["hit"] else _fade(_after.get("age", 1.0), 0.25)))
		if s > 0.02:
			var colors := Digital.palette(_it["texture"])
			_rng.seed = 61
			for i in 26 if brief else 54:
				var fall := fposmod(_rng.randf() + _time * _rng.randf_range(1.2, 2.4), 1.0)
				cubes.cube(Digital.spot(quad, _rng.randf_range(-0.14, 1.14), lerpf(-0.35, s, fall)), _rng.randf_range(1.2, 3.4),
					Color(colors[_rng.randi() % colors.size()].lerp(_it["color"], 0.45), sin(fall * PI) * minf(s * 4.0, 1.0)))
	cubes.flush(_face)


## Los datos de los sacrificios vuelven del cementerio al sello.
func _pull_tributes(cubes: Digital.Batch) -> void:
	var run := _span(3.0, 24.0)
	if run <= 0.0 or run >= 1.0: return
	var from := DuelCamera.project(DuelGeometry.location(_it["p"], DuelMem.LOC_GRAVE, 0))
	var goal := _middle_of_card()
	for i in 2:
		Digital.stream(cubes, _it["texture"], from, (from + goal) / 2.0 - Vector2(20.0 - 60.0 * i, 90.0), goal, smoothstep(0.35, 1.3, run), smoothstep(0.0, 0.75, run), 60, 26.0, 4.6, 31 + i, VIOLET)


## Grietas en la simulacion: detras asoma la malla con su codigo.
func _draw_cracks() -> void:
	var grown := _span(BREAK, BREAK + 6.0) * (1.0 - smoothstep(0.0, 1.0, _span(MEND - 8.0, MEND + 2.0)))
	if grown <= 0.01: return
	var at := _middle_of_card()
	_rng.seed = 3
	var ways: Array[float] = []
	for i in 11: ways.append((i + _rng.randf_range(0.1, 0.9)) * TAU / 11.0)
	var rays: Array[PackedVector2Array] = []
	for way in ways:
		var ray := PackedVector2Array([at])
		for i in range(1, 6): ray.append(_kept(at + Vector2.from_angle(way + _rng.randf_range(-0.16, 0.16)) * Vector2(1.0, 0.86) * 176.0 * grown * i / 5.0 * _rng.randf_range(0.82, 1.14)))
		rays.append(ray)
	var hole := 1.0 if brief else 2.0
	for i in rays.size():
		if i % 5 in [1, 3] or (hole > 1.0 and i % 5 == 4):
			var a := rays[i]
			var b := rays[(i + 1) % rays.size()]
			_draw_hole(PackedVector2Array([a[2], a[4], b[4], b[2]]), grown, i)
	for ray in rays:
		for tint: Array in [[Vector2(1.4, 0), MAGENTA], [Vector2(-1.4, 0), Digital.CYAN]]: _face.draw_polyline(Transform2D(0.0, tint[0]) * ray, Color(tint[1], 0.9 * grown), 1.5, true)
		_face.draw_polyline(ray, Color(1, 1, 1, grown), 1.1, true)
	for i in rays.size():
		for j: int in [2, 4]:
			if (i + j) % 3 != 0: _face.draw_line(rays[i][j], rays[(i + 1) % rays.size()][j], Color(1, 1, 1, 0.7 * grown), 0.9, true)


static func _kept(point: Vector2) -> Vector2:
	return Vector2(clampf(point.x, 234.0, 798.0), clampf(point.y, 2.0, 598.0))


func _draw_hole(shape: PackedVector2Array, power: float, seed_at: int) -> void:
	if Geometry2D.triangulate_polygon(shape).is_empty(): return
	_face.draw_colored_polygon(shape, Color(0.02, 0.005, 0.07, 0.94 * power))
	Digital.neon(_face, Digital.closed(shape), Color(Digital.CYAN, 0.8 * power), 1.1)
	var middle := (shape[0] + shape[1] + shape[2] + shape[3]) / 4.0
	for row in range(-3, 4):
		var code := ""
		for i in 5: code += str((hash([seed_at, row, i, int(_time * 9.0) if (row + i) % 3 == 0 else 0]) >> 3) & 1)
		var place := middle + Vector2(0, row * 7.5)
		if Geometry2D.is_point_in_polygon(place + Vector2(11, 0), shape) and Geometry2D.is_point_in_polygon(place - Vector2(11, 0), shape):
			Art.label(_face, code, place, 7, Color(GREEN, 0.85 * power), 0.5)


func _draw_holo() -> void:
	if _it.is_empty() or _now() < _it["steps"]["born"]: return
	Digital.slice(_holo, _card_quad(), _it["texture"], 0.0, _unbuilt(), Color(_it["color"], _span(_it["steps"]["born"], _it["steps"]["born"] + 5.0)))


func _draw_shine() -> void:
	if not _it.is_empty() and not _it["hit"] and _now() >= _it["steps"]["born"]:
		var quad := _card_quad()
		var s := _unbuilt()
		var seen := _span(_it["steps"]["born"], _it["steps"]["born"] + 4.0) * (1.0 - _span(_it["steps"]["hit"] - DROP, _it["steps"]["hit"]))
		if s > 0.0 and s < 1.0: Digital.scanner(_shine, quad, s, _it["color"], seen)
		Digital.brackets(_shine, quad, Color(1, 1, 1, 0.9 * seen), 1.8, 0.16, 0.06)
	if not _after.is_empty():
		var flash := _fade(_after["age"], 0.25)
		var at := DuelCamera.project(_after["goal"])
		_blob(_shine, at, Vector2(240, 180), Color(_after["color"], 0.75 * flash))
		if not brief: Digital.rays(_shine, at, 22, 30.0, 95.0, _after["color"], 5, 0.8 * flash)


func _draw_top() -> void:
	if _it.is_empty() or brief: return
	var at := _middle_of_card() - Vector2(0, 96)
	at = Vector2(clampf(at.x, 350.0, 680.0), maxf(at.y, 14.0))
	var steps: Dictionary = _it["steps"]
	if not _it["ritual"]:
		Digital.caption(_top, Digital.word(CALLED), at, 13, Color(Digital.ICE, _span(2.0, 7.0) * (1.0 - _span(steps["hit"] - DROP, steps["hit"]))))
		return
	Digital.caption(_top, Digital.word(FAULT), at, 13, Color(MAGENTA.lightened(0.25), _span(13.0, 16.0) * (1.0 - _span(MEND - 6.0, MEND - 3.0)) * (0.65 + 0.35 * signf(sin(_time * 40.0)))))
	Digital.caption(_top, Digital.word(MENDED), at, 13, Color(GREEN, _span(MEND - 1.0, MEND + 2.0) * (1.0 - _span(steps["end"] - 4.0, steps["end"]))))
