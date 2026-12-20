extends RefCounted
## Dibujo de Change of Heart (lo usa duel_spell_stars.gd). Todo sale de la ilustracion de la carta
## instalada: aqui solo hay contornos, en fracciones de su recuadro. Al activarse entran las dos
## mitades de la ilustracion y chocan; despues, sus alas se llevan al monstruo elegido.

const CARD := 1027
const NIGHT := Color(0.58, 0.16, 1.0)
const DAWN := Color(1.0, 0.6, 0.15)
const ROSE := Color(1.0, 0.25, 0.4)
const DEMON := [
	0.157, 0.000, 0.000, 0.000, 0.000, 0.629, 0.009, 0.637, 0.021, 0.717, 0.027, 0.785, 0.027, 0.921,
	0.033, 0.921, 0.049, 0.871, 0.084, 0.804, 0.114, 0.765, 0.180, 0.701, 0.232, 0.671, 0.259, 0.661,
	0.302, 0.655, 0.322, 0.575, 0.346, 0.535, 0.348, 0.505, 0.356, 0.494, 0.355, 0.485, 0.310, 0.422,
	0.283, 0.361, 0.272, 0.316, 0.269, 0.252, 0.282, 0.227, 0.288, 0.205, 0.303, 0.189, 0.306, 0.179,
	0.336, 0.167, 0.359, 0.166, 0.359, 0.159, 0.329, 0.146, 0.299, 0.144, 0.286, 0.133, 0.273, 0.133,
	0.242, 0.119, 0.187, 0.060, 0.172, 0.036,
]
const ANGEL := [
	0.821, 0.000, 0.817, 0.016, 0.801, 0.031, 0.798, 0.044, 0.778, 0.076, 0.753, 0.103, 0.750, 0.112,
	0.698, 0.163, 0.704, 0.210, 0.722, 0.252, 0.730, 0.299, 0.710, 0.381, 0.690, 0.415, 0.688, 0.429,
	0.680, 0.445, 0.660, 0.464, 0.651, 0.478, 0.654, 0.506, 0.667, 0.538, 0.677, 0.541, 0.675, 0.558,
	0.712, 0.634, 0.711, 0.657, 0.718, 0.685, 0.715, 0.720, 0.722, 0.720, 0.734, 0.734, 0.740, 0.734,
	0.741, 0.722, 0.750, 0.722, 0.757, 0.732, 0.764, 0.732, 0.765, 0.722, 0.774, 0.722, 0.791, 0.740,
	0.798, 0.740, 0.800, 0.727, 0.828, 0.735, 0.830, 0.720, 0.845, 0.724, 0.866, 0.722, 0.873, 0.728,
	0.890, 0.724, 0.917, 0.741, 0.933, 0.741, 0.947, 0.755, 0.976, 0.773, 1.000, 0.778, 1.000, 0.000,
]
## Articulacion de cada ala, centro del corazon y mitad de su ancho.
const JOINTS := [Vector2(0.352, 0.5), Vector2(0.655, 0.485)]
const HEART := Vector2(0.508, 0.715)
const HEART_WIDE := 0.06
const CELLS := 8
const ROWS := 14

static var _meshes: Array = []


## Triangulos de cada ala, troceada para que se doble y se apague donde la corta el recuadro.
static func _wing_mesh(side: int) -> Dictionary:
	if _meshes.is_empty():
		for shape: Array in [DEMON, ANGEL]:
			var edge := PackedVector2Array()
			for i in range(0, shape.size(), 2): edge.append(Vector2(shape[i], shape[i + 1]))
			var mesh := {"points": PackedVector2Array(), "index": PackedInt32Array(), "rim": PackedVector2Array()}
			for k in CELLS * CELLS:
				var corner := Vector2(k % CELLS, k / CELLS) / CELLS
				var cell := PackedVector2Array([corner, corner + Vector2(1.0 / CELLS, 0), corner + Vector2.ONE / CELLS, corner + Vector2(0, 1.0 / CELLS)])
				for part: PackedVector2Array in Geometry2D.intersect_polygons(edge, cell):
					var first: int = mesh["points"].size()
					var cut := Geometry2D.triangulate_polygon(part)
					if cut.is_empty(): continue
					mesh["points"].append_array(part)
					for n in cut: mesh["index"].append(first + n)
			# El borde de luz sigue el contorno, menos por donde lo corta el recuadro.
			var start := 0
			for i in edge.size():
				if _inner(edge[i]) and not _inner(edge[i - 1]): start = i
			for i in edge.size():
				var point := edge[(start + i) % edge.size()]
				if not _inner(point): break
				mesh["rim"].append(point)
			_meshes.append(mesh)
	return _meshes[side]


static func _inner(point: Vector2) -> bool:
	return point.x > 0.035 and point.x < 0.99 and point.y > 0.01


static func _faded(point: Vector2) -> float:
	return smoothstep(0.0, 0.2, point.x) * (1.0 - smoothstep(0.8, 1.0, point.x)) * smoothstep(0.0, 0.16, point.y)


## Punto del ala en pantalla. `turn` la cierra hacia delante como una puerta: 0 abierta, PI/2 de
## canto, mas alla abraza la carta. La punta va mas adelantada que el hombro.
static func _bent(point: Vector2, side: int, at: Vector2, size: float, turn: float) -> Vector2:
	var arm: Vector2 = (point - JOINTS[side]) * size
	var angle := turn * (0.72 + 0.8 * absf(arm.x) / size)
	var near := 1.0 + 0.3 * sin(angle) * absf(arm.x) / size * 2.0
	# Al cerrarse, los hombros se separan hasta los bordes de la carta: cada ala tapa su mitad.
	var shoulder := lerpf(0.035, 0.17, smoothstep(0.3, 1.8, turn)) * size
	return at + Vector2((-shoulder if side == 0 else shoulder) + arm.x * cos(angle), arm.y * near)


## Un ala: side 0 = demonio (izquierda), 1 = angel (derecha).
static func wing(canvas: CanvasItem, texture: Texture2D, art: Rect2, side: int, at: Vector2, size: float, turn: float, alpha: float) -> void:
	if alpha <= 0.01 or size < 2.0: return
	var mesh := _wing_mesh(side)
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var tones := PackedColorArray()
	var shade := 1.0 - 0.3 * sin(clampf(turn, 0.0, PI))
	var base := Color(1.25, 1.15, 1.35) if side == 0 else Color(1.0, 0.98, 0.94)
	for point: Vector2 in mesh["points"]:
		points.append(_bent(point, side, at, size, turn))
		uvs.append(art.position + point * art.size)
		tones.append(Color(base.r * shade, base.g * shade, base.b * shade, alpha * _faded(point)))
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), mesh["index"], points, tones, uvs, PackedInt32Array(), PackedFloat32Array(), texture.get_rid())
	var rim := PackedVector2Array()
	var light := PackedColorArray()
	var tone := NIGHT.lightened(0.25) if side == 0 else DAWN.lightened(0.45)
	for point: Vector2 in mesh["rim"]:
		rim.append(_bent(point, side, at, size, turn))
		light.append(Color(tone, 0.75 * alpha * _faded(point)))
	canvas.draw_polyline_colors(rim, light, 1.1, true)


## Las dos mitades de la ilustracion. `gap` = lo que les falta para juntarse; `time` mueve la llama
## de los bordes.
static func splash(canvas: CanvasItem, texture: Texture2D, art: Rect2, at: Vector2, size: float, gap: float, alpha: float, time: float) -> void:
	if alpha <= 0.01: return
	for side in 2:
		var way := -1.0 if side == 0 else 1.0
		var shift := at + Vector2(way * gap, way * gap * 0.3)
		var points := PackedVector2Array()
		var uvs := PackedVector2Array()
		var tones := PackedColorArray()
		var index := PackedInt32Array()
		for row in ROWS + 1:
			for column in CELLS + 1:
				var point := Vector2(0.5 * column / CELLS + 0.5 * side, float(row) / ROWS)
				var outer := point.x if side == 0 else 1.0 - point.x
				var lick := 0.05 * sin(point.y * 17.0 + time * 7.0 * way) + 0.03 * sin(point.y * 31.0 - time * 11.0)
				var drift := 0.04 * sin(point.x * 23.0 + time * 8.0)
				var shown := smoothstep(0.02, 0.22, outer + lick) * smoothstep(0.02, 0.17, point.y + drift) * (1.0 - smoothstep(0.82, 0.98, point.y + drift))
				# El borde exterior se apaga del todo: nunca se ve el recuadro.
				shown *= smoothstep(0.0, 0.06, outer) * smoothstep(0.0, 0.06, minf(point.y, 1.0 - point.y))
				points.append(shift + (point - Vector2(0.5, 0.5)) * size)
				uvs.append(art.position + point * art.size)
				tones.append(Color(1, 1, 1, alpha * shown))
				if row < ROWS and column < CELLS:
					var n := row * (CELLS + 1) + column
					index.append_array([n, n + 1, n + CELLS + 2, n, n + CELLS + 2, n + CELLS + 1])
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), index, points, tones, uvs, PackedInt32Array(), PackedFloat32Array(), texture.get_rid())


## El corazon de la ilustracion, recortado y ampliado sobre si mismo.
static func heart(canvas: CanvasItem, texture: Texture2D, art: Rect2, at: Vector2, size: float, grow: float, alpha: float) -> void:
	if alpha <= 0.01: return
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 40:
		var f := i / 40.0 * TAU
		var arm := Vector2(16.0 * pow(sin(f), 3), -(13.0 * cos(f) - 5.0 * cos(2.0 * f) - 2.0 * cos(3.0 * f) - cos(4.0 * f)) - 2.0) / 16.0 * HEART_WIDE
		points.append(at + arm * size * grow)
		uvs.append(art.position + (HEART + arm) * art.size)
	canvas.draw_polygon(points, PackedColorArray([Color(1, 1, 1, alpha)]), uvs, texture)


## Pluma suelta, blanca o negra.
static func feather(canvas: CanvasItem, at: Vector2, size: float, angle: float, white: bool, alpha: float) -> void:
	if alpha <= 0.01: return
	var way := Vector2.from_angle(angle)
	var side := way.orthogonal()
	var vane := PackedVector2Array()
	for k in 9: vane.append(at + way * size * (k / 4.0 - 1.0) + side * size * 0.26 * pow(sin(k * PI / 8.0), 0.7))
	for k in range(7, 0, -1): vane.append(at + way * size * (k / 4.0 - 1.0) - side * size * 0.17 * pow(sin(k * PI / 8.0), 0.7))
	var tip := Color(1.0, 0.97, 0.9, alpha) if white else Color(0.2, 0.07, 0.32, alpha)
	var root := Color(0.86, 0.76, 0.6, alpha) if white else Color(0.06, 0.02, 0.12, alpha)
	var tones := PackedColorArray()
	for point in vane: tones.append(root.lerp(tip, clampf((point - at).dot(way) / size * 0.5 + 0.5, 0.0, 1.0)))
	canvas.draw_polygon(vane, tones)
	vane.append(vane[0])
	canvas.draw_polyline(vane, Color(DAWN.lightened(0.6) if white else NIGHT.lightened(0.2), 0.7 * alpha), 0.8, true)
	canvas.draw_line(at - way * size * 1.25, at + way * size * 0.8, Color(0.7, 0.55, 0.35, alpha) if white else Color(0.65, 0.35, 0.95, alpha), 0.9, true)
