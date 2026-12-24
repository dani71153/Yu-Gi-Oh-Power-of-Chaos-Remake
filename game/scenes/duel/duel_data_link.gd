extends RefCounted
## Enlace digital del equipo con su monstruo (Kaiba; opcion "Enlace de equipo"): va de casilla a
## casilla por el pasillo entre las dos filas y termina en un enchufe. "cable" = Conexión, un hilo
## con paquetes; "code" = Flujo de datos, una cinta con dos hileras de código. Con el equipo justo
## debajo se abre un carril por contacto. Lo dibuja duel_aids.gd, siempre debajo de las cartas.

const Art := preload("res://scenes/duel/duel_panel_art.gd")
const STYLES := ["cable", "code"]
const CYAN := Color(0.275, 0.843, 1.0)
const WHITE := Color(0.882, 0.98, 1.0)
const GREEN := Color(0.47, 1.0, 0.667)
const RED := Color(1.0, 0.42, 0.36)
const DARK := Color(0.016, 0.055, 0.102)
const FLOOR := Color(0.04, 0.37, 0.51)
const HALF := Vector2(34, 45)      # marco de la casilla, desde su centro
const CUT := 10.0                  # y sus esquinas cortadas
const LANES := [410.0, 190.0]      # pasillo entre las dos filas de cada jugador
const GUTTERS := [330.0, 720.0]    # por donde se cruza al otro lado: fuera de las columnas
const BEND := 4.0
const PLUGGED := 0.12              # la casilla del equipo se enciende
const SPEED := 90.0                # de los paquetes, por segundo
const APART := 33.0
const TAPE := 3.2                  # media cinta
const STEP := 2.35                 # entre cifras
const ROW := 1.45                  # de cada hilera al centro de la cinta
const HEX := "0123456789ABCDEF"

var style := "cable"
var _canvas: CanvasItem
var _age := 0.0
var _time := 0.0
var _power := 0.0
var _widths := {}


func step(delta: float, power: float) -> void:
	_time += delta
	_age = _age + delta if power > 0.0 else 0.0


## `links`: [[p, z] del equipo, [p, z] del monstruo], todos del mismo monstruo o del mismo equipo.
func draw(canvas: CanvasItem, links: Array, power: float) -> void:
	_canvas = canvas
	_power = power
	var lit := {}
	var routes := _routes(links)
	for link: Array in links:
		if not lit.has(link[0]): _draw_cell(link[0], _part(0.0, PLUGGED) * power, false, 0.0)
		lit[link[0]] = true
	for link: Array in links:
		if lit.has(link[1]): continue
		lit[link[1]] = true
		_draw_cell(link[1], _part(_lands(routes), 0.22) * power, true, _reach(routes))
	for route: Dictionary in routes: _draw_route(route)
	for link: Array in links:
		if int(link[0][1]) > 9: continue
		_plug(link[0], _part(0.0, PLUGGED), 0.0)
		_plug(link[1], _part(maxf(_lands(routes) - 0.08, 0.0), 0.08), _reach(routes))


## Momento en que el dato ya esta en el monstruo; entonces sale el cartel de lo que gana.
func shown() -> float:
	return _part(0.42, 0.14)


func _part(from: float, long: float) -> float:
	return clampf((_age - from) / long, 0.0, 1.0)


func _lands(routes: Array) -> float:
	return 0.34 if routes.any(func(route: Dictionary) -> bool: return not route["bus"]) else 0.24


func _reach(routes: Array) -> float:
	for route: Dictionary in routes:
		if route["lands"]: return route["long"]
	return 0.0


# --- recorrido ---------------------------------------------------------------------------------

static func _center(cell: Array) -> Vector2:
	var at := DuelGeometry.zone(cell[0], cell[1])
	if int(cell[1]) < 5: at.y += 8.0 if int(cell[0]) == 0 else -8.0
	return at


## Lado de la casilla que da al pasillo: 1 = abajo, -1 = arriba.
static func _side(cell: Array) -> float:
	return 1.0 if (int(cell[1]) < 5) == (int(cell[0]) == 0) else -1.0


static func _port(cell: Array) -> Vector2:
	return _center(cell) + Vector2(0, HALF.y * _side(cell))


## Un tramo por equipo. El mas largo lleva el tronco y los que quedan de camino se le unen; con uno
## justo debajo, o si llegan por los dos lados, el final es un bus de un carril por contacto.
func _routes(links: Array) -> Array:
	var paths := []
	var bus := {}
	var sides := {}
	for link: Array in links:
		if int(link[0][1]) > 9 or int(link[1][1]) > 4: continue
		var from := _port(link[0])
		var to := _port(link[1])
		var start: float = LANES[link[0][0]]
		var end: float = LANES[link[1][0]]
		if start == end and from.x == to.x:
			bus = {"a": from, "b": to}
			continue
		var path := [from, Vector2(from.x, start)]
		if start != end:
			var gutter: float = GUTTERS[0]
			if absf(from.x - GUTTERS[1]) + absf(to.x - GUTTERS[1]) < absf(from.x - gutter) + absf(to.x - gutter): gutter = GUTTERS[1]
			path += [Vector2(gutter, start), Vector2(gutter, end)]
		path += [Vector2(to.x, end), to]
		sides[signf(path[-3].x - to.x)] = true
		paths.append(path)
	paths.sort_custom(func(a: Array, b: Array) -> bool: return _length(PackedVector2Array(a)) > _length(PackedVector2Array(b)))
	if bus.is_empty() and sides.size() > 1:
		var last: Array = paths[0]
		bus = {"a": last[-2] + (last[-2] - last[-1]).normalized() * TAPE, "b": last[-1]}
	var out := []
	var trunks := []
	for path: Array in paths:
		var joined := trunks.any(func(trunk: Array) -> bool: return _passes(trunk, path[1]))
		if joined: path = [path[0], path[1] + (path[0] - path[1]).normalized() * (TAPE if style == "code" else 0.5)]
		else:
			trunks.append(path)
			if not bus.is_empty():
				path = path.slice(0, -1)
				path[-1] = path[-1] + Vector2(signf(path[-2].x - path[-1].x) * _bus_half(), 0)
		var line := _screen(path)
		out.append({"bus": false, "line": line, "long": _length(line), "lands": not joined and bus.is_empty()})
	if not bus.is_empty():
		var line := PackedVector2Array([DuelCamera.project(bus["a"]), DuelCamera.project(bus["b"])])
		out.append({"bus": true, "line": line, "long": _length(line), "lands": true})
	return out


static func _passes(path: Array, at: Vector2) -> bool:
	for i in path.size() - 1:
		if Geometry2D.get_closest_point_to_segment(at, path[i], path[i + 1]).distance_to(at) < 0.1: return true
	return false


static func _length(line: PackedVector2Array) -> float:
	var sum := 0.0
	for i in line.size() - 1: sum += line[i].distance_to(line[i + 1])
	return sum


## Recorrido de la mesa en pantalla, con las esquinas redondeadas y puntos seguidos.
static func _screen(path: Array) -> PackedVector2Array:
	var out := PackedVector2Array([path[0]])
	for i in range(1, path.size() - 1):
		var at: Vector2 = path[i]
		var a := at.move_toward(path[i - 1], minf(BEND, at.distance_to(path[i - 1]) * 0.9))
		var b := at.move_toward(path[i + 1], minf(BEND, at.distance_to(path[i + 1]) * 0.9))
		for k in 9: out.append(a.lerp(at, k / 8.0).lerp(at.lerp(b, k / 8.0), k / 8.0))
	out.append(path[-1])
	for i in out.size(): out[i] = DuelCamera.project(out[i])
	return out


## Parte de la linea entre dos distancias.
static func _span(line: PackedVector2Array, from: float, to: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var gone := 0.0
	for i in line.size() - 1:
		var long := line[i].distance_to(line[i + 1])
		if long <= 0.0: continue
		if gone + long > from and gone < to:
			if out.is_empty(): out.append(line[i].lerp(line[i + 1], clampf((from - gone) / long, 0.0, 1.0)))
			out.append(line[i].lerp(line[i + 1], clampf((to - gone) / long, 0.0, 1.0)))
		gone += long
	return out


## La misma linea corrida hacia un lado.
static func _beside(line: PackedVector2Array, gap: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in line.size():
		var way := line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
		out.append(line[i] + way.normalized().orthogonal() * gap)
	return out


## Distancias, desde el equipo, de los paquetes que hay en un tramo que empieza en `from`.
func _packets(from: float, long: float) -> Array:
	var out := []
	var at := fposmod(_time * SPEED - from, APART)
	while at < long:
		out.append(at)
		at += APART
	return out


## Destello del contacto al pasar un paquete por esa distancia.
func _blink(at: float) -> float:
	return exp(-fposmod(_time * SPEED - at, APART) / SPEED * 9.0)


# --- dibujo ------------------------------------------------------------------------------------

func _stroke(line: PackedVector2Array, color: Color, width: float) -> void:
	if line.size() > 1 and color.a > 0.0: _canvas.draw_polyline(line, color, width, true)


func _dot(at: Vector2, half: float, color: Color) -> void:
	_canvas.draw_rect(Rect2(at - Vector2(half, half), Vector2(half, half) * 2.0), color)


## Medio marco de la casilla, desde el enchufe hasta el lado contrario.
static func _edge(cell: Array, hand: float, size := 1.0) -> PackedVector2Array:
	var heart := _center(cell)
	var y := _side(cell)
	var out := PackedVector2Array()
	for v: Vector2 in [Vector2(0, HALF.y), Vector2(HALF.x - CUT, HALF.y), Vector2(HALF.x, HALF.y - CUT), Vector2(HALF.x, CUT - HALF.y), Vector2(HALF.x - CUT, -HALF.y), Vector2(0, -HALF.y)]:
		out.append(DuelCamera.project(heart + v * Vector2(hand, y) * size))
	return out


## Casilla encendida. En la del monstruo el dato da la vuelta al marco por los dos lados.
func _draw_cell(cell: Array, go: float, target: bool, reached: float) -> void:
	if go <= 0.0 or int(cell[1]) > 9: return
	var right := _edge(cell, 1.0)
	var left := _edge(cell, -1.0)
	var whole := right.duplicate()
	for i in range(left.size() - 2, 0, -1): whole.append(left[i])
	_canvas.draw_colored_polygon(whole, Color(FLOOR, (0.42 if target else 0.24) * go))
	for line: PackedVector2Array in [right, left]:
		var long := _length(line)
		_stroke(_span(line, 0.0, long * go), Color(CYAN, 0.14 * _power), 4.0 if target else 3.0)
		for i in 24:
			if i / 24.0 >= go: break
			_stroke(_span(line, long * i / 24.0, long * minf((i + 1.1) / 24.0, go)), Color(CYAN, (1.0 - 0.55 * i / 24.0) * _power), 1.0 if target else 0.7)
	if not target: return
	for hand in [1.0, -1.0]:
		var inner := _edge(cell, hand, 0.93)
		var long := _length(inner) * go
		var at := 0.0
		while at < long:
			_stroke(_span(inner, at, minf(at + 2.0, long)), Color(CYAN, 0.42 * _power), 0.4)
			at += 3.4
		var line := right if hand > 0.0 else left
		var full := _length(line)
		for spot: float in _packets(reached, full * go):
			_dot(_span(line, spot, spot + 0.5)[0], 1.25, Color(WHITE, (1.0 - 0.5 * spot / full) * _power))


func _draw_route(route: Dictionary) -> void:
	# Al irse el cursor el enlace se recoge hacia el equipo.
	var head := smoothstep(0.0, 1.0, _part(PLUGGED * 0.6, 0.12 if route["bus"] else 0.25)) * _power
	if head <= 0.02: return
	if route["bus"]: _draw_bus(route["line"], head)
	elif style == "code": _draw_tape(route["line"], route["long"], head)
	else: _draw_cable(route["line"], route["long"], head)


func _draw_cable(line: PackedVector2Array, long: float, head: float) -> void:
	var path := _span(line, 0.0, long * head)
	_stroke(path, Color(DARK, 0.85), 3.8)
	for gap in [-1.5, 1.5]: _stroke(_beside(path, gap), Color(CYAN, 0.4), 0.45)
	_stroke(path, CYAN, 0.75)
	for at: float in _packets(0.0, long * head):
		for k in range(4, 0, -1):
			var tail := at - 1.6 - k * 2.2
			if tail > 0.0: _stroke(_span(line, tail, tail + 1.1), Color(CYAN, 1.0 - k * 0.19), 1.7)
		_stroke(_span(line, maxf(at - 1.7, 0.0), minf(at + 1.7, long * head)), WHITE, 2.2)


func _draw_tape(line: PackedVector2Array, long: float, head: float) -> void:
	var path := _span(line, 0.0, long * head)
	_stroke(path, Color(DARK, 0.93), TAPE * 2.0)
	for gap in [-TAPE, TAPE]: _stroke(_beside(path, gap), Color(CYAN, 0.9), 0.45)
	for row in 2:
		var track := _beside(line, ROW * (1 if row == 1 else -1))
		var full := _length(track)
		var rolled := _time * (13.0 if row == 0 else 17.0)
		var at := fposmod(rolled, STEP)
		var gone := 0.0
		# Se recorre la hilera una sola vez, dejando una cifra cada STEP.
		for i in track.size() - 1:
			var part := track[i].distance_to(track[i + 1])
			while part > 0.0 and at < gone + part:
				var f := at / full
				if at > 2.0 and at < full - 2.0 and f <= head:
					var wave := 1.0 - fposmod(_time * SPEED - at - row * 9.0, APART) / APART
					var glow := 0.5 + 0.5 * pow(wave, 1.3)
					var angle := (track[i + 1] - track[i]).angle()
					if cos(angle) < -0.3: angle += PI
					_digit(track[i].lerp(track[i + 1], (at - gone) / part), angle, 4, roundi((at - rolled) / STEP), row, Color(WHITE if glow > 0.84 else CYAN, glow))
				at += STEP
			gone += part


## Un carril por contacto: tres hilos o siete columnas de codigo, cada una a su paso.
func _draw_bus(line: PackedVector2Array, head: float) -> void:
	var a := line[0]
	var b := a.lerp(line[1], head)
	var half := _bus_half()
	_canvas.draw_colored_polygon(PackedVector2Array([a - Vector2(half, 0), a + Vector2(half, 0), b + Vector2(half, 0), b - Vector2(half, 0)]), Color(DARK, 0.93))
	for side in [-half, half]: _stroke(PackedVector2Array([a + Vector2(side, 0), b + Vector2(side, 0)]), CYAN, 0.45)
	for i in _pins():
		var shift := Vector2((i - (_pins() - 1) / 2.0) * _gap(), 0)
		if style == "code":
			for j in 3:
				var beat := _time * _pace(i) + j / 3.0 + i * 0.37
				var f := fposmod(beat, 1.0)
				if f > head: continue
				var glow: float = [1.0, 0.75, 0.55][(j + i * 2) % 3]
				_digit(a.lerp(line[1], f) + shift, 0.0, 3, int(beat) * 3 + j, i % 2, Color(WHITE if glow == 1.0 else CYAN, glow * smoothstep(0.0, 0.2, f) * (1.0 - smoothstep(0.8, 1.0, f))))
		else:
			_stroke(PackedVector2Array([a + shift, b + shift]), CYAN, 0.55)
			var f := fposmod(_time * _pace(i) + i * 0.37, 1.0)
			if f > head: continue
			for k in range(3, -1, -1):
				var g := f - k * 0.15
				if g > 0.0: _dot(a.lerp(line[1], g) + shift, 0.95 if k == 0 else 0.5, WHITE if k == 0 else Color(CYAN, 1.0 - k * 0.22))


func _pins() -> int:
	return 7 if style == "code" else 3


func _gap() -> float:
	return 2.17 if style == "code" else 2.83


func _bus_half() -> float:
	return _pins() * _gap() / 2.0 + 0.5


func _pace(lane: int) -> float:
	return 1.5 + 0.35 * ((lane * 5) % 4)


## Conector en el borde de la casilla, con la boca hacia el pasillo.
func _plug(cell: Array, go: float, at: float) -> void:
	if go <= 0.0 or int(cell[1]) > 9: return
	var heart := DuelCamera.project(_port(cell))
	var way := _side(cell)
	var wide := (10.3 if style == "code" else 5.7) * smoothstep(0.0, 1.0, go)
	var cut := minf(2.5, wide)
	var body := PackedVector2Array()
	for v: Vector2 in [Vector2(-wide, -1.5), Vector2(-wide, 0.8), Vector2(cut - wide, 2.2), Vector2(wide - cut, 2.2), Vector2(wide, 0.8), Vector2(wide, -1.5)]:
		body.append(heart + v * Vector2(1, way))
	_canvas.draw_colored_polygon(body, Color(DARK, 0.97 * _power))
	body.append(body[0])
	_stroke(body, Color(CYAN, _power), 0.6)
	var pin := 0.67 if style == "code" else 0.85
	for i in _pins():
		var x := (i - (_pins() - 1) / 2.0) * _gap()
		if absf(x) > wide - 1.0: continue
		var bright := 0.45 + 0.55 * _blink(at + i * 4.0)
		_canvas.draw_rect(Rect2(heart + Vector2(x - pin, -0.6 if way > 0.0 else -1.2), Vector2(pin * 2.0, 1.8)), Color(CYAN.lerp(WHITE, bright), _power * (0.55 + 0.45 * bright)))


func _digit(at: Vector2, angle: float, size: int, seed_at: int, kind: int, color: Color) -> void:
	var value := absi(hash(Vector2i(seed_at, kind)))
	var letter := HEX[value % (16 if kind == 1 else 2)]
	var font := Art.font()
	var key := letter + str(size)
	if not _widths.has(key): _widths[key] = Art._width(font, letter, size)
	_canvas.draw_set_transform(at, angle)
	_canvas.draw_string(font, Vector2(-float(_widths[key]) / 2.0, size * 0.36), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	_canvas.draw_set_transform(Vector2.ZERO)


## Lo que da la carta, sobre el recuadro de texto de quien lo recibe: "+1000 ATK".
func chip(canvas: CanvasItem, at: Vector2, text: String, up: bool, power: float) -> void:
	var alpha := power * shown()
	if text == "" or alpha <= 0.0: return
	_canvas = canvas
	var font := Art.font()
	var words := []                # el nombre del valor, pequeño y detras de la cifra
	var label := ""
	for word: String in text.split(" "):
		if word in ["ATK", "DEF"]: label = word
		else: words.append(word)
	var value := " ".join(words)
	var wide := Art._width(font, value, 9)
	var small := Art._width(font, label, 5) + 2.5 if label != "" else 0.0
	var half := Vector2((wide + small) / 2.0 + 4.0, 6.5)
	var box := PackedVector2Array()
	for v: Vector2 in [Vector2(2.5 - half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y - 2.5), Vector2(half.x - 2.5, half.y), Vector2(-half.x, half.y), Vector2(-half.x, 2.5 - half.y)]: box.append(at + v)
	canvas.draw_colored_polygon(box, Color(DARK, 0.95 * alpha))
	box.append(box[0])
	_stroke(box, Color(CYAN if up else RED, alpha), 0.7)
	canvas.draw_string(font, at + Vector2(4.0 - half.x, 3.3), value, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(GREEN if up else RED, alpha))
	if label != "": canvas.draw_string(font, at + Vector2(6.5 - half.x + wide, 3.3), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 5, Color(WHITE, alpha))
