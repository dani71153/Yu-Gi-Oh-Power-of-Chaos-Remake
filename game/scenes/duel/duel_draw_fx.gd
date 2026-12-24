extends Node2D
## Robo de cartas moderno (no existe en el original; Yugi y Kaiba):
## - las animaciones de LauncherSettings.draw_style. La presentacion marca el vuelo con "draw_fx"
##   y conserva su duracion en ticks; aqui se dibuja entre ticks, con la camara de la mesa:
##   "arc" (robo normal), "deal" (reparto inicial, mas sobrio) y "destiny" (robo de turno propio);
## - el aviso del robo manual (LauncherSettings.manual_draw) y la carta de la que tira el raton.
##   normal_duel.gd decide cuando se espera y avisa al motor.

const Art := preload("res://scenes/duel/duel_panel_art.gd")
const Paint := preload("res://scenes/duel/duel_card_paint.gd")
const TITLE := {"s": "¡Roba!", "e": "Draw!", "f": "Piochez !", "g": "Zieh!", "i": "Pesca!", "j": "ドロー！"}
const HINT := {"s": "Clic o tira de la carta", "e": "Click or pull the card", "f": "Cliquez ou tirez la carte",
	"g": "Klicken oder Karte ziehen", "i": "Clic o tira la carta", "j": "クリックか引き出す"}

const GOLD := Color("ffd75e")
const VIOLET := Color(0.68, 0.36, 1.0)   # robos del rival
const BLUE := Color(0.16, 0.5, 1.0)
const CENTER := Vector2(525, 286)
const SHOWN := Vector2(200, 290) * 0.95
const AFTER := 0.45                       # destello al llegar a la mano
const HELD := Vector2(50, 72) * 1.45      # carta de la que tira el raton
const PULL_START := 8.0

## Tramos de "destiny", en fraccion de su duracion.
const CHARGE := 0.2
const REACH := 0.36
const LEAVE := 0.76

var _visual: Node2D
var _flight: Dictionary = {}       # evento "move" con "draw_fx" que se esta dibujando
var _t := 0.0
var _start := PackedVector2Array()
var _card := PackedVector2Array()
var _face_up := false
var _front: Texture2D
var _back: Texture2D
var _trail: Array = []             # centros anteriores, del mas nuevo al mas viejo
var _heard := 0
var _after := -1.0                 # negativo: sin destello
var _after_quad := PackedVector2Array()
var _after_color := GOLD
var _time := 0.0
var _sparks: Array = []            # [posicion, velocidad, vida, total, tamaño, color]

var _waiting := false
var _wait_time := 0.0
var _hover := false
## "", "press" (boton pulsado), "pull" (la carta sigue al raton) u "hold" (suelta: espera al vuelo).
var _pull := ""
var _pull_from := Vector2.ZERO
var _pointer := Vector2.ZERO
var _held := Vector2.ZERO
var _held_time := 0.0
var _drawn := false                # queda algo pintado del fotograma anterior

var _light: Node2D                 # suma: rayos y halos, bajo la carta
var _face: Node2D                  # la carta y los textos
var _shine: Node2D                 # suma: brillos y chispas, sobre la carta
var _halo: GradientTexture2D


func _init() -> void:
	name = "DrawFx"
	z_index = 52
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_halo = GradientTexture2D.new()
	_halo.gradient = Gradient.new()
	_halo.gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	_halo.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0)])
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5)
	_halo.fill_to = Vector2(1.0, 0.5)
	_halo.width = 128
	_halo.height = 128
	_light = _layer(_draw_light, true)
	_face = _layer(_draw_face, false)
	_shine = _layer(_draw_shine, true)


func _layer(painter: Callable, add: bool) -> Node2D:
	var node := Node2D.new()
	if add:
		node.material = CanvasItemMaterial.new()
		node.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	node.draw.connect(painter)
	add_child(node)
	return node


func setup(visual: Node2D) -> void:
	_visual = visual
	_flight = {}
	_after = -1.0
	_sparks.clear()
	_pull = ""
	_waiting = false
	_refresh()


# --- robo manual -------------------------------------------------------------------------------

func set_waiting(on: bool) -> void:
	if on == _waiting: return
	_waiting = on
	_wait_time = 0.0
	_hover = false
	if not on and _pull != "hold": _pull = ""
	_refresh()


func pulling() -> bool:
	return _pull == "pull"


func _deck_quad(p: int) -> PackedVector2Array:
	var at: Vector2 = _visual.pile_object_position(p, DuelMem.LOC_DECK, 0)
	var q := Paint.quad(at, DuelGeometry.FIELD_SIZE, PI if p == 1 else 0.0)
	for i in 4: q[i] = DuelCamera.project(q[i])
	return q


func _over_deck(at: Vector2) -> bool:
	var q := _deck_quad(0)
	var box := Rect2(q[0], Vector2.ZERO)
	for corner in q: box = box.expand(corner)
	return box.grow(10.0).has_point(at)


func point(at: Vector2) -> void:
	_pointer = at
	_hover = _over_deck(at)
	if _pull == "press" and at.distance_to(_pull_from) > PULL_START and _visual.draw_style != "original":
		_pull = "pull"
		_held = _middle(_deck_quad(0))
		Audio.play_sfx(_visual.game + "/voice/internal/card_move.wav")


func press(at: Vector2) -> bool:
	if not _over_deck(at): return false
	_pull = "press"
	_pull_from = at
	_pointer = at
	return true


## Al soltar el boton: true = robar.
func release() -> bool:
	if _pull not in ["press", "pull"]: return false
	_pull = "hold" if _pull == "pull" else ""
	_held_time = 0.0
	return true


# --- vuelo -------------------------------------------------------------------------------------

static func _middle(q: PackedVector2Array) -> Vector2:
	return (q[0] + q[1] + q[2] + q[3]) / 4.0


static func _size(q: PackedVector2Array) -> Vector2:
	return Vector2((q[0].distance_to(q[1]) + q[3].distance_to(q[2])) / 2.0, (q[0].distance_to(q[3]) + q[1].distance_to(q[2])) / 2.0)


## Sitio definitivo en la mano, tal como la dibujara el tablero.
func _hand_quad(p: int) -> PackedVector2Array:
	var cards: Array = _visual.table.hand[p]
	var i := cards.size() - 1
	for k in cards.size():
		if is_same(cards[k], _flight.get("placed")): i = k
	var at := DuelGeometry.hand(p, maxi(i, 0), maxi(cards.size(), 1))
	var pose := DuelGeometry.hand_pose(at)
	var q := Paint.quad(at, DuelGeometry.HAND_SIZE * float(pose[0]), float(pose[1]) + (PI if p == 1 else 0.0))
	if p == 1:
		var place := DuelCamera.affine_at(at)
		for k in 4: q[k] = place * q[k]
	return q


func _begin(event: Dictionary) -> void:
	# Copia: la presentacion vacia el suyo al terminar; "placed" sigue siendo el mismo objeto.
	_flight = event.duplicate()
	_t = 0.0
	_heard = 0
	_trail.clear()
	_after = -1.0
	var p := int(event["p"])
	_start = Paint.quad(_held, HELD, 0.0) if _pull == "hold" and p == 0 else _deck_quad(p)
	if event.has("start_quad"): _start = event["start_quad"]   # la suelta Pot of Greed
	if p == 0: _pull = ""
	_front = CardDB.card_texture(int(event["card"])) if int(event.get("card", -1)) >= 0 else null
	_back = Assets.texture("common/card/card_ura.png")


func _finish() -> void:
	var p := int(_flight["p"])
	_after_quad = _hand_quad(p)
	_after_color = _tone()
	if _flight["draw_fx"] != "deal":
		_after = 0.0
		var mid := _middle(_after_quad)
		var size := _size(_after_quad)
		var up := -1.0 if p == 0 else 1.0
		for i in 18 if p == 0 else 8:
			_spark(mid + Vector2(randf_range(-0.5, 0.5) * size.x, up * size.y / 2.0), Vector2(randf_range(-50, 50), up * randf_range(30, 130)), _after_color)
	_flight = {}


func _tone() -> Color:
	return GOLD if int(_flight.get("p", 0)) == 0 else VIOLET


func _spark(at: Vector2, speed: Vector2, color: Color) -> void:
	var life := randf_range(0.3, 0.7)
	_sparks.append([at, speed, life, life, randf_range(0.8, 2.0), color])


static func _part(t: float, from: float, to: float) -> float:
	return clampf((t - from) / (to - from), 0.0, 1.0)


static func _smooth(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)


## Carta entre dos cuadrilateros: avanza por un arco, crece en el aire y se asienta en el final.
static func _between(a: PackedVector2Array, b: PackedVector2Array, t: float, arc: Vector2, grow: float, swing: float) -> PackedVector2Array:
	var lift := sin(t * PI)
	var center := _middle(a).lerp(_middle(b), t) + arc * lift
	var size := _size(a).lerp(_size(b), t) * (1.0 + grow * lift)
	var angle := lerp_angle((a[1] - a[0]).angle(), (b[1] - b[0]).angle(), t) + swing * lift
	var out := Paint.quad(center, size, angle)
	# Cerca de los extremos adopta su perspectiva.
	var near_a := 1.0 - _smooth(_part(t, 0.0, 0.3))
	var near_b := _smooth(_part(t, 0.75, 1.0))
	for i in 4:
		if near_a > 0.0: out[i] = out[i].lerp(a[i] + center - _middle(a), near_a)
		if near_b > 0.0: out[i] = out[i].lerp(b[i] + center - _middle(b), near_b)
	return out


static func _squeeze(q: PackedVector2Array, width: float) -> PackedVector2Array:
	var out := q.duplicate()
	for pair: Array in [[0, 1], [3, 2]]:
		var mid := (q[pair[0]] + q[pair[1]]) / 2.0
		out[pair[0]] = mid + (q[pair[0]] - mid) * width
		out[pair[1]] = mid + (q[pair[1]] - mid) * width
	return out


func _move(delta: float) -> void:
	var p := int(_flight["p"])
	var goal := _hand_quad(p)
	var shown := bool(_flight.get("face_to", p == 0))
	var flip := 0.0
	match String(_flight["draw_fx"]):
		"destiny":
			var middle := Paint.quad(CENTER + Vector2(0, 3.0 * sin(_time * 3.0)), SHOWN, 0.0)
			if _t < CHARGE:
				_card = _start.duplicate()
				var shift := Vector2(randf_range(-0.7, 0.7), -5.0 * _smooth(_t / CHARGE))
				for i in 4: _card[i] += shift
			elif _t < LEAVE:
				_card = _between(_start, middle, ease(_part(_t, CHARGE, REACH), 0.3), Vector2(0, -50), 0.0, -0.35)
			else:
				_card = _between(middle, goal, _smooth(_part(_t, LEAVE, 1.0)), Vector2(0, -20), -0.1, 0.12)
			flip = _smooth(_part(_t, 0.29, 0.46))
			if _heard == 0 and _t >= CHARGE: _hear("card_move")
			elif _heard == 1 and _t >= 0.34: _hear("card_open")
			elif _heard == 2 and _t >= LEAVE: _hear("card_move")
		"deal":
			_card = _between(_start, goal, _smooth(_t), Vector2(0, -30 if p == 0 else 20), 0.0, 0.0)
			flip = _part(_t, 0.35, 0.8)
		_:
			if p == 0: _card = _between(_start, goal, _smooth(_t), Vector2(-16, -96), 0.3, -0.42)
			else: _card = _between(_start, goal, _smooth(_t), Vector2(10, 46), 0.15, 0.3)
			flip = _smooth(_part(_t, 0.25, 0.7))
	_face_up = shown and flip >= 0.5
	if shown: _card = _squeeze(_card, maxf(absf(cos(flip * PI)), 0.02))
	if _trail.size() > 1 and _trail[1].distance_to(_middle(_card)) < 6.0: _trail[0] = _middle(_card)
	else: _trail.push_front(_middle(_card))
	while _trail.size() > 2 and _trail_length() > 190.0: _trail.pop_back()
	if _trail.size() > 40: _trail.pop_back()
	if _flight["draw_fx"] != "deal" and _trail[0].distance_to(_trail[1] if _trail.size() > 1 else _trail[0]) > 40.0 * delta and randf() < delta * 60.0:
		var size := _size(_card)
		_spark(_trail[0] + Vector2(randf_range(-0.5, 0.5) * size.x, randf_range(-0.5, 0.5) * size.y), Vector2(randf_range(-20, 20), randf_range(-10, 40)), _tone())
	if _destiny() and _t < CHARGE and randf() < delta * 70.0:
		# Chispas que acuden al mazo.
		var away := Vector2.from_angle(randf() * TAU) * randf_range(50, 85)
		_spark(_middle(_start) + away, -away * 2.2, GOLD)


func _hear(sound: String) -> void:
	_heard += 1
	Audio.play_sfx(_visual.game + "/voice/internal/%s.wav" % sound)


func _trail_length() -> float:
	var total := 0.0
	for i in range(1, _trail.size()): total += (_trail[i] as Vector2).distance_to(_trail[i - 1])
	return total


func _process(delta: float) -> void:
	if _visual == null: return
	_time += delta
	var active: Dictionary = _visual.active
	var mine := active.has("draw_fx") and active.has("placed")
	if not _flight.is_empty() and not (mine and is_same(active["placed"], _flight["placed"])): _finish()
	if mine and _flight.is_empty(): _begin(active)
	if not _flight.is_empty():
		_t = clampf((float(_visual.frame) + _visual.between()) / maxf(float(_flight["frames"]), 1.0), _t, 1.0)
		_move(delta)
	if _waiting: _wait_time += delta
	if _pull in ["pull", "hold"]:
		_held = _held.lerp(_pointer, 1.0 - exp(-delta * 20.0))
		if _pull == "hold":
			_held_time += delta
			if _held_time > 2.0: _pull = ""   # el motor no llego a robar
	if _after >= 0.0:
		_after += delta
		if _after > AFTER: _after = -1.0
	for i in range(_sparks.size() - 1, -1, -1):
		var spark: Array = _sparks[i]
		spark[2] -= delta
		spark[0] += spark[1] * delta
		if spark[2] <= 0.0: _sparks.remove_at(i)
	if busy() or _drawn: _refresh()


func busy() -> bool:
	return not _flight.is_empty() or _waiting or _pull != "" or _after >= 0.0 or not _sparks.is_empty()


func _refresh() -> void:
	_drawn = busy()
	queue_redraw()
	for node: Node2D in [_light, _face, _shine]: node.queue_redraw()


# --- dibujo ------------------------------------------------------------------------------------

func _destiny() -> bool:
	return _flight.get("draw_fx", "") == "destiny"


func _draw() -> void:
	if not _destiny(): return
	var dark := _smooth(_part(_t, 0.0, CHARGE)) * (1.0 - _smooth(_part(_t, LEAVE, 0.96)))
	draw_rect(Rect2(DuelGeometry.FIELD_X, 0, 570, 600), Color(0.02, 0.01, 0.06, 0.62 * dark))


func _blob(canvas: CanvasItem, at: Vector2, size: Vector2, color: Color) -> void:
	canvas.draw_texture_rect(_halo, Rect2(at - size / 2.0, size), false, color)


## Cuadrilatero o triangulo con un color por esquina.
static func _blend(canvas: CanvasItem, points: Array, colors: Array) -> void:
	canvas.draw_primitive(PackedVector2Array(points), PackedColorArray(colors), PackedVector2Array())


func _draw_light() -> void:
	if _waiting and _pull == "": _draw_call_light()
	if _flight.is_empty(): return
	if _destiny(): _draw_destiny_light()
	if _flight["draw_fx"] != "deal": _draw_trail(_tone())


## Mazo iluminado mientras se espera el robo: halo y marcos que se abren.
func _draw_call_light() -> void:
	var q := _deck_quad(0)
	var mid := _middle(q)
	var shown := minf(_wait_time / 0.25, 1.0)
	var pulse := (0.5 + 0.5 * sin(_wait_time * 4.5)) * 0.6 + (0.4 if _hover else 0.0)
	_blob(_light, mid, Vector2(170, 190), Color(BLUE, (0.35 + 0.4 * pulse) * shown))
	for k in 3:
		var wave := fmod(_wait_time * 0.7 + k / 3.0, 1.0)
		var out := PackedVector2Array()
		for corner in q: out.append(mid + (corner - mid) * (1.0 + 0.55 * wave))
		out.append(out[0])
		_light.draw_polyline(out, Color(BLUE.lightened(0.25), (1.0 - wave) * 0.75 * shown), 2.5, true)


func _draw_trail(tone: Color) -> void:
	if _trail.size() < 3: return
	var half := _size(_card).y * (0.3 if _destiny() else 0.2)
	var fade := 1.0 - _part(_t, 0.85, 1.0)
	# Cinta continua: cada punto tiene un solo ancho, perpendicular a la direccion entre sus vecinos.
	var last := _trail.size() - 1
	var sides: Array[Vector2] = []
	for i in _trail.size():
		var along: Vector2 = _trail[maxi(i - 1, 0)] - _trail[mini(i + 1, last)]
		var side := along.normalized().orthogonal() if along.length() > 0.5 else sides[-1] if i > 0 else Vector2.ZERO
		sides.append(side * half * (1.0 - float(i) / last))
	for i in last:
		var head := (1.0 - float(i) / last) * fade
		var tail := (1.0 - float(i + 1) / last) * fade
		for layer: Array in [[1.0, 0.16], [0.5, 0.3], [0.14, 0.8]]:
			var w: float = layer[0]
			_blend(_light, [_trail[i] + sides[i] * w, _trail[i] - sides[i] * w, _trail[i + 1] - sides[i + 1] * w, _trail[i + 1] + sides[i + 1] * w],
					[Color(tone, layer[1] * head), Color(tone, layer[1] * head), Color(tone, layer[1] * tail), Color(tone, layer[1] * tail)])


func _draw_destiny_light() -> void:
	var deck := _middle(_start)
	var clear := Color(GOLD, 0)
	var charge := _smooth(_part(_t, 0.0, CHARGE)) * (1.0 - _part(_t, CHARGE, REACH + 0.06))
	if charge > 0.0:
		_blob(_light, deck, Vector2(210, 230) * charge, Color(GOLD, 0.9 * charge))
		# Haz que sale del mazo hacia arriba.
		var tip := deck - Vector2(0, 330.0 * charge)
		for layer: Array in [[26.0, 0.25], [11.0, 0.55]]:
			var w := Vector2(float(layer[0]) * charge, 0)
			_blend(_light, [deck - w, deck + w, tip + w * 0.4, tip - w * 0.4], [Color(GOLD, layer[1]), Color(GOLD, layer[1]), clear, clear])
	var open := _smooth(_part(_t, REACH - 0.06, REACH + 0.08)) * (1.0 - _smooth(_part(_t, LEAVE, LEAVE + 0.12)))
	if open > 0.0:
		_blob(_light, CENTER, Vector2(520, 560) * open, Color(1.0, 0.72, 0.25, 0.55 * open))
		for i in 14:
			var even := i % 2 == 0
			var angle := i * TAU / 14.0 + _time * (0.35 if even else -0.22)
			var reach := (300.0 if even else 225.0) * open
			var spread := 0.07 if even else 0.11
			_blend(_light, [CENTER, CENTER + Vector2.from_angle(angle - spread) * reach, CENTER + Vector2.from_angle(angle + spread) * reach],
					[Color(GOLD, 0.42 * open), clear, clear])
	# Anillo de la llegada.
	var ring := _part(_t, REACH - 0.02, REACH + 0.16)
	if ring > 0.0 and ring < 1.0:
		var radius := 70.0 + 230.0 * ease(ring, 0.4)
		for k in 4: _light.draw_arc(CENTER, radius, 0, TAU, 72, Color(GOLD, 0.2 * (1.0 - ring)), 2.0 + 5.0 * k, true)


func _draw_face() -> void:
	if _waiting and _pull == "": _draw_call()
	if _pull in ["pull", "hold"]:
		var held := Paint.quad(_held, HELD, 0.0)
		Paint.shade(_face, held, Vector2(8, 12), 0.45)
		Paint.card(_face, held, Assets.texture("common/card/card_ura.png"))
		Paint.glow(_face, held, GOLD, 0.8)
	if _flight.is_empty(): return
	Paint.shade(_face, _card, Vector2(7, 11), 0.4)
	Paint.card(_face, _card, _front if _face_up else _back)
	var edge := 1.0 - _part(_t, 0.9, 1.0) if _destiny() else sin(_t * PI)
	if _flight["draw_fx"] != "deal": Paint.glow(_face, _card, _tone(), 0.85 * edge)


func _draw_call() -> void:
	var q := _deck_quad(0)
	var shown := minf(_wait_time / 0.25, 1.0)
	Paint.glow(_face, q, Color.WHITE if _hover else BLUE, shown * (1.0 if _hover else 0.7 + 0.3 * sin(_wait_time * 4.5)))
	var title: String = TITLE.get(Assets.lang, TITLE["e"])
	var hint: String = HINT.get(Assets.lang, HINT["e"])
	var width := maxf(Art._width(Art.font(), title, 16), Art._width(Art.font(), hint, 11)) + 22.0
	var x := _middle(q).x
	var rect := Rect2(minf(x - width / 2.0, 795.0 - width), minf(maxf(q[2].y, q[3].y) + 12.0, 552.0), width, 42)
	var gold := Color(GOLD, shown)
	x = clampf(x, rect.position.x + 14, rect.end.x - 14)
	var tip := Vector2(x, rect.position.y - 7.0 - 2.0 * absf(sin(_wait_time * 3.0)))
	_blend(_face, [tip, Vector2(x + 7, rect.position.y + 1), Vector2(x - 7, rect.position.y + 1)], [gold, gold, gold])
	Art.box(_face, rect, Color(0.05, 0.03, 0.1, 0.94 * shown), gold, 7, 1)
	Art.label(_face, title, rect.position + Vector2(width / 2.0, 14), 16, gold, 0.5)
	Art.label(_face, hint, rect.position + Vector2(width / 2.0, 31), 11, Color(Color("f5edd9"), shown), 0.5)


func _draw_shine() -> void:
	if _destiny():
		# Fogonazo al darse la vuelta y brillo que cruza la carta.
		var flash := 1.0 - absf(_part(_t, 0.33, 0.45) * 2.0 - 1.0)
		if flash > 0.0: Paint.fill(_shine, _card, Color(1.0, 0.9, 0.6, 0.75 * flash))
		var sweep := _part(_t, 0.5, 0.68)
		if sweep > 0.0 and sweep < 1.0: _draw_sweep(_card, sweep)
	if _after >= 0.0:
		var left := 1.0 - _after / AFTER
		Paint.fill(_shine, _after_quad, Color(_after_color, 0.35 * left * left))
		Paint.glow(_shine, _after_quad, _after_color, left * left)
	for spark: Array in _sparks:
		var alive: float = spark[2] / spark[3]
		_blob(_shine, spark[0], Vector2.ONE * float(spark[4]) * 9.0, Color(spark[5], 0.7 * alive))
		_shine.draw_circle(spark[0], float(spark[4]) * alive, Color(1, 0.97, 0.85, alive))


func _draw_sweep(q: PackedVector2Array, t: float) -> void:
	const BAND := 0.16
	const SLANT := 0.35
	var at := lerpf(-BAND - SLANT, 1.0 + BAND, t)
	for side: Array in [[at - BAND, at, 0.0, 0.5], [at, at + BAND, 0.5, 0.0]]:
		var points := []
		for spot: Array in [[side[0] + SLANT, 0.0], [side[1] + SLANT, 0.0], [side[1], 1.0], [side[0], 1.0]]:
			var x := clampf(spot[0], 0.0, 1.0)
			points.append(q[0].lerp(q[1], x).lerp(q[3].lerp(q[2], x), spot[1]))
		var from := Color(1, 1, 1, side[2])
		var to := Color(1, 1, 1, side[3])
		_blend(_shine, points, [from, to, to, from])
