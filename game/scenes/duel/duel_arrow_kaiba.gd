extends "res://scenes/duel/duel_attack_arrow.gd"
## Flecha del ataque en el juego de Kaiba: "digital" son galones de luz entre dos railes;
## "chevrons", solo los galones, y "beam", el rayo del color del atributo.

const BLUE := Color(0.27, 0.84, 1.0)


func _draw_lance() -> void:
	_draw_digital()


func _draw_digital() -> void:
	var wide := 15.0
	for way: float in [-1.0, 1.0]:
		var from := _at(0, way * wide)
		var to := _at(_length - 15.0 * _size, way * wide)
		for stroke: Array in [[5.0, 0.16], [1.3, 0.85]]:
			_canvas.draw_polyline_colors(PackedVector2Array([from, from.lerp(to, 0.35), to]), PackedColorArray([Color(BLUE, 0), Color(BLUE, stroke[1] * _alpha), Color(BLUE, stroke[1] * _alpha)]), stroke[0] * _size, true)
		# Pulso que corre hacia el objetivo.
		var run := clampf(_glint, 0.0, 1.0)
		_canvas.draw_line(from.lerp(to, run), from.lerp(to, minf(run + 0.14, 1.0)), Color(1, 1, 1, _alpha * sin(run * PI)), 2.4 * _size, true)
	_draw_chevrons(_glint * PULSE)


func _chevron(along: float, power: float, color: Color) -> void:
	if power <= 0.0: return
	var last := color.b > 0.8          # el de la punta va en blanco
	var tone := Color.WHITE if last else BLUE
	var tall := 6.0 + 5.0 * along / _length
	var back := tall * 0.95 * _size
	var thick := 5.6 * _size
	var ink := Color(tone, power * _alpha * (1.0 if last else 0.85))
	var glow := Color(BLUE, 0.45 * power * _alpha)
	var clear := Color(BLUE, 0.0)
	for way: float in [-1.0, 1.0]:
		var nose := _at(along, 0)
		var wing := _at(along - back, way * tall)
		_fill([nose, _at(along + 6.0 * _size, 0), wing + _side * way * 6.0 * _size, wing], [glow, clear, clear, glow])
		_fill([nose, wing, wing - _ahead * thick, nose - _ahead * thick], [ink, ink, Color(BLUE, ink.a * 0.5), Color(BLUE, ink.a * 0.5)])
