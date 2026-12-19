extends RefCounted
## Flecha recta del ataque moderno (LauncherSettings.attack_arrow; no existe en el original):
## "lance" es una lanza dorada, "chevrons" una fila de galones en marcha y "beam" un rayo del
## color del atributo. La usa duel_attack_fx.gd, que pone los dos extremos en pantalla.

const DARK := Color("1a0b06")
const LIT := [[0.0, Color("ffe9a8", 0.0)], [0.4, Color("f6cf6a")], [0.75, Color("fff0be")], [1.0, Color("fffbea")]]
const SHADED := [[0.0, Color("b8741c", 0.0)], [0.4, Color("b8741c")], [0.8, Color("e0a03a")], [1.0, Color("f5c45c")]]
const SLICES := 24
const PULSE := 1.1                 # segundos que tarda el destello en recorrerla
const SHORTEST := 26.0

var style := "lance"
var tone := Color.WHITE            # solo "beam"

var _canvas: CanvasItem
var _alpha := 1.0
var _from := Vector2.ZERO
var _ahead := Vector2.RIGHT
var _side := Vector2.DOWN
var _length := 0.0
var _size := 1.0
var _glint := 0.0


## `size` = 1 con la camara de serie; crece y mengua con la mesa.
func draw(canvas: CanvasItem, from: Vector2, to: Vector2, size: float, alpha: float, time: float) -> void:
	_length = from.distance_to(to)
	if _length < SHORTEST or alpha <= 0.0: return
	_canvas = canvas
	_alpha = alpha
	_from = from
	_ahead = (to - from) / _length
	_side = _ahead.orthogonal() * -1.0
	# De frente casi no hay sitio: la punta mengua para que aun se vea el asta.
	_size = size * clampf(_length / 70.0, 0.55, 1.0)
	# Sale de la carta, llega a la punta y descansa un poco.
	_glint = fposmod(time / PULSE, 1.0) * 1.5 - 0.2
	match style:
		"chevrons": _draw_chevrons(time)
		"beam": _draw_beam()
		_: _draw_lance()


## Punto a `along` de la carta y `off` del eje, en pantalla.
func _at(along: float, off: float) -> Vector2:
	return _from + _ahead * along + _side * off * _size


func _shade(stops: Array, along: float) -> Color:
	var t := clampf(along / _length, 0.0, 1.0)
	var color: Color = stops[-1][1]
	for i in stops.size() - 1:
		if t <= stops[i + 1][0]:
			color = (stops[i][1] as Color).lerp(stops[i + 1][1], (t - stops[i][0]) / (stops[i + 1][0] - stops[i][0]))
			break
	var lit := clampf(1.0 - absf(t - _glint) / 0.16, 0.0, 1.0)
	return Color(color.lerp(Color.WHITE, lit * 0.6), color.a * _alpha)


func _fill(points: Array, colors: Array) -> void:
	_canvas.draw_primitive(PackedVector2Array(points), PackedColorArray(colors), PackedVector2Array())


## Asta que se ensancha de `thin` a `wide`, solo hacia el lado `way`; `stops` son sus colores.
func _shaft(end: float, thin: float, wide: float, way: float, stops: Array, edge := 1.0) -> void:
	for i in SLICES:
		var a := end * i / SLICES
		var b := end * (i + 1) / SLICES
		var tone_a := _shade(stops, a)
		var tone_b := _shade(stops, b)
		_fill([_at(a, 0), _at(b, 0), _at(b, way * lerpf(thin, wide, b / end)), _at(a, way * lerpf(thin, wide, a / end))],
			[tone_a, tone_b, Color(tone_b, tone_b.a * edge), Color(tone_a, tone_a.a * edge)])


## Resplandor a los dos lados del asta y tras la punta.
func _halo(color: Color, neck: float, barb: float) -> void:
	var stops := [[0.0, Color(color, 0.0)], [0.45, Color(color, 0.42)], [1.0, Color(color, 0.5)]]
	for way: float in [-1.0, 1.0]:
		_shaft(neck, 8.0, 13.0, way, stops, 0.0)
		var heart := _shade(stops, _length)
		var clear := Color(heart, 0.0)
		var wide: Vector2 = _at(neck - 12.0 * _size, way * (barb + 10.0))
		_fill([_at(neck, 0), _at(_length, 0), wide], [heart, heart, clear])
		_fill([_at(_length, 0), _at(_length + 10.0 * _size, 0), wide], [heart, clear, clear])


func _draw_lance() -> void:
	var neck := _length - 25.0 * _size
	var barb := neck - 8.0 * _size
	_halo(Color("ffb52e"), neck, 13.0)
	for way: float in [-1.0, 1.0]:
		# La cara clara queda siempre arriba, apunte a donde apunte.
		var up: bool = _side.y * way < 0.0 if absf(_side.y) > 0.05 else way < 0.0
		var stops: Array = LIT if up else SHADED
		_shaft(neck, 1.0, 4.0, way, stops)
		var tip := _shade(stops, _length)
		var base := _shade(stops, neck)
		_fill([_at(neck, 0), _at(neck, way * 4.0), _at(_length, 0)], [base, base, tip])
		_fill([_at(neck, way * 4.0), _at(barb, way * 12.7), _at(_length, 0)], [base, base, tip])
		if _length > 80.0 * _size:
			var plume := neck - 12.0 * _size
			var color := _shade(stops, plume)
			_fill([_at(plume - 6.0 * _size, way * 9.3), _at(plume - 1.0 * _size, way * 9.3), _at(plume + 6.0 * _size, way * 3.4), _at(plume + 1.0 * _size, way * 3.4)], [color, color, color, color])
	var rim := PackedVector2Array([_at(0, -1), _at(neck, -4), _at(barb, -12.7), _at(_length, 0), _at(barb, 12.7), _at(neck, 4), _at(0, 1)])
	var ink := Color(DARK, 0.9 * _alpha)
	_canvas.draw_polyline_colors(rim, PackedColorArray([Color(DARK, 0), ink, ink, ink, ink, ink, Color(DARK, 0)]), 1.6 * _size, true)


func _draw_chevrons(time: float) -> void:
	var count := maxi(roundi(_length / (17.0 * _size)), 2)
	var step := _length / count
	var march := fposmod(time / 0.45, 1.0)
	for i in count:
		var along := (i + march) * step
		# Nace junto a la carta y se funde con el ultimo, que no se mueve.
		_chevron(along, (0.15 + 0.85 * along / _length) * clampf((_length - along) / step - 0.35, 0.0, 1.0), Color("ffcf62"))
	_chevron(_length, 1.0, Color("fff6d8"))


func _chevron(along: float, power: float, color: Color) -> void:
	if power <= 0.0: return
	var tall := 6.0 + 6.0 * along / _length
	var back := tall * 0.95 * _size
	var thick := 7.4 * _size
	var ink := Color(color, power * _alpha)
	var glow := Color(1.0, 0.71, 0.18, 0.4 * power * _alpha)
	var clear := Color(glow, 0.0)
	for way: float in [-1.0, 1.0]:
		var nose := _at(along, 0)
		var wing := _at(along - back, way * tall)
		_fill([nose, _at(along + 5.0 * _size, 0), wing + _side * way * 5.0 * _size, wing], [glow, clear, clear, glow])
		_fill([nose, wing, wing - _ahead * thick, nose - _ahead * thick], [ink, ink, ink, ink])
	var rim := PackedVector2Array([_at(along, 0), _at(along - back, -tall), _at(along - back - thick, -tall), _at(along - thick, 0), _at(along - back - thick, tall), _at(along - back, tall), _at(along, 0)])
	_canvas.draw_polyline(rim, Color(DARK, 0.85 * power * _alpha), 1.1 * _size, true)


func _draw_beam() -> void:
	var neck := _length - 14.0 * _size
	var barb := _length - 25.0 * _size
	_halo(tone, barb, 12.0)
	var core := [[0.0, Color(1, 1, 1, 0)], [0.4, Color(1, 1, 1, 0.9)], [1.0, Color.WHITE]]
	var body := [[0.0, Color(tone, 0)], [0.4, tone], [1.0, tone.lightened(0.45)]]
	for way: float in [-1.0, 1.0]:
		_shaft(neck, 0.8, 3.4, way, body)
		_shaft(neck, 0.4, 1.4, way, core)
		var white := Color(1, 1, 1, _alpha)
		_fill([_at(neck, 0), _at(barb, way * 12.0), _at(_length, 0)], [white, white, white])
	var rim := PackedVector2Array([_at(_length, 0), _at(barb, -12), _at(neck, 0), _at(barb, 12), _at(_length, 0)])
	_canvas.draw_polyline(rim, Color(tone.darkened(0.1), _alpha), 2.0 * _size, true)
