extends RefCounted
## Hojas, briznas y rachas de viento de los campos (duel_spell_families.gd y duel_ambient.gd). Se
## juntan todas en una sola malla: pintar cientos cuesta una llamada.

const SOGEN := [Color(0.72, 0.8, 0.25), Color(0.95, 0.75, 0.28), Color(0.5, 0.68, 0.2)]
const FOREST := [Color(0.25, 0.62, 0.22), Color(0.4, 0.7, 0.25), Color(0.72, 0.6, 0.2)]

var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


## Pinta lo reunido dentro de la funcion de dibujo de `canvas` y empieza de nuevo.
func paint(canvas: CanvasItem) -> void:
	if not _indices.is_empty(): RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), _indices, _points, _colors)
	_points = PackedVector2Array()
	_colors = PackedColorArray()
	_indices = PackedInt32Array()


## Banda entre dos lineas con la misma cantidad de puntos.
func _strip(left: PackedVector2Array, right: PackedVector2Array, tones: PackedColorArray) -> void:
	var base := _points.size()
	for i in left.size():
		_points.append(left[i])
		_points.append(right[i])
		_colors.append(tones[i])
		_colors.append(tones[i])
		if i == 0: continue
		var k := base + i * 2
		_indices.append_array([k - 2, k - 1, k, k - 1, k + 1, k])


func blade(foot: Vector2, tall: float, bend: float, tone: Color, alpha: float) -> void:
	if tall < 1.0 or alpha <= 0.0: return
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var tones := PackedColorArray()
	var wide := tall * 0.075 + 0.7
	for i in 7:
		var f := i / 6.0
		var at := foot + Vector2(bend * f * f, -tall * (f - 0.18 * f * f * absf(bend) / tall))
		var side := Vector2(wide * (1.0 - f) + 0.15, 0)
		left.append(at - side)
		right.append(at + side)
		tones.append(Color(tone.darkened(0.5 - 0.5 * f), alpha))
	_strip(left, right, tones)


## `fold` de -1 a 1: cuanto se ve de la mitad que gira al caer.
func leaf(at: Vector2, size: float, turn: float, fold: float, tone: Color, alpha: float) -> void:
	if alpha <= 0.0: return
	for k: float in [-1.0, 1.0]:
		var axis := PackedVector2Array()
		var edge := PackedVector2Array()
		var tones := PackedColorArray()
		for i in 8:
			var f := i / 7.0
			axis.append(at + Vector2((f - 0.5) * 2.0, 0).rotated(turn) * size)
			edge.append(at + Vector2((f - 0.5) * 2.0, k * sin(pow(f, 0.8) * PI) * 0.42 * (1.0 if k > 0.0 else fold)).rotated(turn) * size)
			tones.append(Color(tone if k > 0.0 else tone.darkened(0.28), alpha))
		_strip(axis, edge, tones)
	var thick := Vector2(0, maxf(size * 0.05, 0.4)).rotated(turn)
	var from := at + Vector2(-1.35, 0.05).rotated(turn) * size
	var to := at + Vector2(0.9, 0).rotated(turn) * size
	var vein := Color(tone.lightened(0.45), 0.8 * alpha)
	_strip(PackedVector2Array([from - thick, to - thick]), PackedVector2Array([from + thick, to + thick]), PackedColorArray([vein, vein]))


## Linea de viento; `curl` la acaba en un rizo. Se ve entre `tail` y `head` de su largo.
func gust(at: Vector2, long: float, high: float, tone: Color, alpha: float, curl: bool, tail := 0.0, head := 1.0) -> void:
	var line := PackedVector2Array()
	for i in 26: line.append(at + Vector2(i / 25.0 * long, sin(i / 5.0) * high))
	if curl:
		var end := line[-1]
		for i in range(1, 16):
			var angle := PI / 2 - i / 15.0 * TAU * 0.85
			line.append(end + Vector2(cos(angle), sin(angle)) * high * 2.2 * (1.0 - i / 22.0) - Vector2(0, high * 2.2))
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	var tones := PackedColorArray()
	for i in line.size():
		var f := float(i) / (line.size() - 1)
		var side := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized().orthogonal()
		left.append(line[i] - side)
		right.append(line[i] + side)
		var shown := clampf((f - tail) / maxf(head - tail, 0.01), 0.0, 1.0)
		tones.append(Color(tone, alpha * sin(shown * PI)))
	_strip(left, right, tones)
