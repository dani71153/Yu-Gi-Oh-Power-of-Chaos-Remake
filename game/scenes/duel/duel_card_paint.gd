extends RefCounted
## Cartas en el aire: piezas que comparten duel_card_drag.gd y duel_draw_fx.gd. Cada carta es un
## cuadrilatero [arriba izquierda, arriba derecha, abajo derecha, abajo izquierda] en pantalla.


static func quad(center: Vector2, size: Vector2, angle: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		out.append(center + (corner * size).rotated(angle))
	return out


## Textura deformada a cuatro esquinas, en rejilla para que la perspectiva no la parta.
static func card(canvas: CanvasItem, q: PackedVector2Array, texture: Texture2D, tint := Color.WHITE) -> void:
	if texture == null: return
	const CELLS := 6
	for y in CELLS:
		for x in CELLS:
			var points := PackedVector2Array()
			var uvs := PackedVector2Array()
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var uv := (Vector2(x, y) + corner) / CELLS
				uvs.append(uv)
				points.append(q[0].lerp(q[1], uv.x).lerp(q[3].lerp(q[2], uv.x), uv.y))
			canvas.draw_primitive(points, PackedColorArray([tint, tint, tint, tint]), uvs, texture)


static func glow(canvas: CanvasItem, q: PackedVector2Array, color: Color, power: float) -> void:
	var line := q.duplicate()
	line.append(q[0])
	for k in 5: canvas.draw_polyline(line, Color(color, 0.1 * power), 3.0 + 4.0 * k, true)
	canvas.draw_polyline(line, Color(color.lightened(0.4), power), 2.0, true)


static func shade(canvas: CanvasItem, q: PackedVector2Array, offset: Vector2, alpha: float) -> void:
	var mid := (q[0] + q[2]) / 2.0
	for k in 5:
		var out := PackedVector2Array()
		for point_at in q: out.append(mid + (point_at - mid) * (1.0 + 0.03 * k) + offset)
		fill(canvas, out, Color(0, 0, 0, alpha / 5.0))


## Cuadrilatero relleno; de canto no se puede triangular y tampoco se veria.
static func fill(canvas: CanvasItem, q: PackedVector2Array, color: Color) -> void:
	canvas.draw_primitive(q, PackedColorArray([color, color, color, color]), PackedVector2Array())
