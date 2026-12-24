extends "res://scenes/duel/duel_ritual_seal.gd"
## El dibujo en la mesa de los sacrificios y fusiones de Kaiba: casillas encendidas, hexagonos de
## visor y circuitos, sin jeroglificos ni remolino. Mismo estado y mismas llamadas que en Yugi.

const BLUE := Color(0.27, 0.84, 1.0)

var _core := 0.0                   # fuerza del reactor de la fusion
var _turn := 0.0


func clear() -> void:
	_core = 0.0
	super()


func whirl(_first: Color, _second: Color, _born: Color, turn: float, _tight: float, _size: float, strength: float) -> void:
	_core = strength
	_turn = turn


func _draw() -> void:
	for mark: Array in marks:
		_disc(mark[0], 74.0, Color(BLUE, 0.34 * mark[2]))
		_shape(_cell_line(mark[0]), Color(BLUE, 0.95 * mark[2]), 1.6)
	if link > 0.0 and marks.size() > 1: _bus(marks[0][0], marks[1][0], minf(marks[0][2], marks[1][2]))
	if rings > 0 and power > 0.0: _draw_seal()
	for wave: Array in waves: _shape(_hex(wave[0], wave[1], PI / 6.0), Color(BLUE, 0.4 * wave[3]), 1.6)
	if _core > 0.0: _draw_core()


func _draw_seal() -> void:
	var radius: float = SEAL_RADIUS[rings] * (0.75 + 0.25 * minf(power, 1.0))
	_disc(center, radius * 1.4, Color(BLUE, 0.4 * power))
	_shape(_cell_line(center), Color(BLUE, power), 1.8)
	_shape(_cell_line(center, 0.75 + 0.45 * minf(power, 1.0)), Color(BLUE, 0.8 * power), 1.4)
	for i in 3:
		var from := spin * (1.0 if rings == 1 else -1.0) + i * TAU / 3.0
		draw_arc(center, radius * 0.82, from, from + 1.2, 24, Color(BLUE.lightened(0.5), 0.9 * power), 3.0, true)
	if rings > 1: _shape(_cell_line(center, 0.8 + 0.65 * minf(power, 1.0)), Color(BLUE, 0.45 * power), 1.0)


## Reactor de la fusion: hexagonos en el centro de la mesa y canales hacia los bordes.
func _draw_core() -> void:
	var middle := Vector2(295, 300)
	_disc(middle, 230.0, Color(BLUE, 0.3 * _core))
	_shape(_hex(middle, 176.0, PI / 6.0), Color(BLUE, 0.55 * _core), 1.4)
	_shape(_hex(middle, 164.0, PI / 6.0), Color(BLUE, 0.3 * _core), 1.0)
	for i in 6:
		var ray := Vector2.from_angle(PI / 6.0 + i * TAU / 6.0)
		_line(middle + ray * 176.0, middle + ray * 200.0, Color(BLUE, 0.5 * _core), 1.2)
	for i in 3: draw_arc(middle, 120.0, _turn + i * TAU / 3.0, _turn + i * TAU / 3.0 + 1.1, 30, Color(BLUE.lightened(0.4), 0.6 * _core), 3.0, true)


## Dos sacrificios unidos por el canal que pasa bajo sus casillas.
func _bus(from: Vector2, to: Vector2, strength: float) -> void:
	var low := 46.0 if from.y > 300.0 else -46.0
	var path := [from + Vector2(0, low), from + Vector2(0, low * 1.12), Vector2(to.x, from.y + low * 1.12), to + Vector2(0, low)]
	var points := PackedVector2Array([path[0], path[1], (path[1] as Vector2).lerp(path[2], link)])
	if link >= 1.0: points.append(path[3])
	for stroke: Array in _strokes(1.6): draw_polyline(points, Color(BLUE, 0.9 * strength * float(stroke[1])), stroke[0], true)


static func _cell_line(at: Vector2, grow := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for v: Vector2 in [Vector2(-24, -45), Vector2(24, -45), Vector2(34, -35), Vector2(34, 35), Vector2(24, 45), Vector2(-24, 45), Vector2(-34, 35), Vector2(-34, -35), Vector2(-24, -45)]: out.append(at + v * grow)
	return out


static func _hex(at: Vector2, radius: float, turn: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 7: out.append(at + Vector2.from_angle(turn + i * TAU / 6.0) * radius)
	return out


func _shape(points: PackedVector2Array, color: Color, wide: float) -> void:
	for stroke: Array in _strokes(wide): draw_polyline(points, Color(color, color.a * float(stroke[1])), stroke[0], true)
