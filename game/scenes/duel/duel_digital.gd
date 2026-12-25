extends RefCounted
## Pinceles de las animaciones de Kaiba (Pen de Kaiba, K13): cubos de datos, escaner, visor,
## circuitos y suelo de cuadricula. Los comparten duel_*_kaiba.gd. Todo va en coordenadas de
## pantalla salvo donde dice "mesa".

const Paint := preload("res://scenes/duel/duel_card_paint.gd")
const Art := preload("res://scenes/duel/duel_panel_art.gd")
const Fx := preload("res://scenes/duel/duel_fx_layer.gd")
const Hologram := preload("res://scenes/duel/duel_hologram.gdshader")
const CYAN := Color(0.27, 0.84, 1.0)
const ICE := Color(0.75, 0.95, 1.0)
const ALERT := Color(1.0, 0.09, 0.31)
const COLUMNS := 18                # piezas en que se deshace una carta
const ROWS := 26
const TILE := 15.0                 # cuadricula del suelo, en la mesa
const TILES := Vector2i(26, 28)    # baldosas que caben en el campo
const TILE_FROM := Vector2(337.5, 97.5)   # centro de la primera
const TILE_HALF := 6.4             # media baldosa
const TILE_EDGE := 7.5             # y con su borde de luz

static var _palettes := {}         # colores de cada carta, por textura
static var _tiles := {}            # baldosas del suelo ya puestas en pantalla con una camara


## Triangulos de muchos cubos o baldosas en una sola orden de dibujo.
class Batch:
	var points := PackedVector2Array()
	var tones := PackedColorArray()
	var order := PackedInt32Array()

	func quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, color: Color) -> void:
		var n := points.size()
		points.append_array([a, b, c, d])
		tones.append_array([color, color, color, color])
		order.append_array([n, n + 1, n + 2, n, n + 2, n + 3])

	## Cubo de medio lado `s` con tres caras a la vista.
	func cube(at: Vector2, s: float, color: Color) -> void:
		if s < 0.3 or color.a <= 0.01: return
		var k := s * 0.5
		var a := at + Vector2(-s, -s)
		var b := at + Vector2(s, -s)
		var c := at + Vector2(s, s)
		var up := Vector2(k, -k)
		quad(a, b, c, at + Vector2(-s, s), Color(color * 0.85, color.a))
		quad(a, a + up, b + up, b, Color((color * 1.45).clamp(), color.a))
		quad(b, b + up, c + up, c, Color(color * 0.42, color.a))

	func flush(canvas: CanvasItem) -> void:
		if not order.is_empty(): RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), order, points, tones)


## Colores de la carta en una rejilla de COLUMNS x ROWS.
static func palette(texture: Texture2D) -> PackedColorArray:
	if texture == null: return PackedColorArray([CYAN])
	var key := texture.get_rid()
	if _palettes.has(key): return _palettes[key]
	var out := PackedColorArray()
	var image := texture.get_image()
	if image != null and not image.is_empty():
		image = image.duplicate()
		if image.is_compressed(): image.decompress()
		image.clear_mipmaps()
		image.resize(COLUMNS, ROWS, Image.INTERPOLATE_TRILINEAR if image.has_mipmaps() else Image.INTERPOLATE_BILINEAR)
		for y in ROWS:
			for x in COLUMNS: out.append(Color(image.get_pixel(x, y), 1.0))
	if out.is_empty(): out.append(CYAN)
	if _palettes.size() > 60: _palettes.clear()
	_palettes[key] = out
	return out


static func spot(q: PackedVector2Array, u: float, v: float) -> Vector2:
	return q[0].lerp(q[1], u).lerp(q[3].lerp(q[2], u), v)


static func closed(points: PackedVector2Array) -> PackedVector2Array:
	var out := points.duplicate()
	out.append(points[0])
	return out


static func neon(canvas: CanvasItem, points: PackedVector2Array, color: Color, width := 1.6) -> void:
	if points.size() < 2 or color.a <= 0.01: return
	canvas.draw_polyline(points, Color(color, color.a * 0.10), width * 6.0, true)
	canvas.draw_polyline(points, Color(color, color.a * 0.24), width * 2.8, true)
	canvas.draw_polyline(points, color, width, true)


static func plate(canvas: CanvasItem, points: PackedVector2Array, color: Color) -> void:
	if color.a > 0.01: canvas.draw_colored_polygon(points, color)


# --- mesa --------------------------------------------------------------------------------------

## Centro de la casilla dibujada, en la mesa.
static func cell(p: int, z: int) -> Vector2:
	var at := DuelGeometry.zone(p, z)
	return Vector2(at.x, 360 if p == 0 else 240) if z < 5 else at


## Contorno de la casilla (ocho lados), en pantalla.
static func octagon(at: Vector2, grow := 1.0, height := 0.0) -> PackedVector2Array:
	var a := 34.0 * grow
	var b := 45.0 * grow
	var out := PackedVector2Array()
	for v: Vector2 in [Vector2(10 - a, -b), Vector2(a - 10, -b), Vector2(a, 10 - b), Vector2(a, b - 10), Vector2(a - 10, b), Vector2(10 - a, b), Vector2(-a, b - 10), Vector2(-a, 10 - b)]:
		out.append(Fx._lift(at + v, height))
	return out


## La casilla encendida.
static func lit_cell(canvas: CanvasItem, at: Vector2, color: Color, power: float, fill := 0.3) -> void:
	if power <= 0.01: return
	var shape := octagon(at)
	plate(canvas, shape, Color(color, fill * power))
	neon(canvas, closed(shape), Color(color.lightened(0.45), 0.95 * power), 1.5)


## Onda que levanta las baldosas del suelo alrededor de `at` (mesa). Va en una sola orden de dibujo:
## con un trazo por baldosa el golpe se atascaba.
static func wave(canvas: CanvasItem, at: Vector2, radius: float, wide: float, tall: float, color: Color, power: float) -> void:
	if power <= 0.01: return
	var tiles := floor_tiles()
	var base: PackedVector2Array = tiles["base"]
	var rise: PackedVector2Array = tiles["rise"]
	var reach := Vector2.ONE * (radius + wide)
	var from := Vector2i(((at - reach - TILE_FROM) / TILE).ceil()).clamp(Vector2i.ZERO, TILES)
	var to := Vector2i(((at + reach - TILE_FROM) / TILE).ceil()).clamp(Vector2i.ZERO, TILES)
	var points := PackedVector2Array()
	var tones := PackedColorArray()
	for x in range(from.x, to.x):
		for y in range(from.y, to.y):
			var k := 1.0 - absf((TILE_FROM + Vector2(x, y) * TILE).distance_to(at) - radius) / wide
			if k <= 0.05: continue
			var light := Color(color, 0.26 * k * power)
			var edge := Color(color.lightened(0.5 * k), 0.85 * k * power)
			var n := (x * TILES.y + y) * 8
			for i in range(n, n + 8):
				points.append(base[i] - rise[i] * (tall * k * k))
				tones.append(light if i < n + 4 else edge)
	if points.is_empty(): return
	var order: PackedInt32Array = tiles["order"]
	var uvs: PackedVector2Array = tiles["uvs"]
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), order.slice(0, points.size() / 2 * 3), points, tones,
		uvs.slice(0, points.size()), PackedInt32Array(), PackedFloat32Array(), (tiles["skin"] as Texture2D).get_rid())


## Baldosas del campo con la camara puesta: esquinas en pantalla (`base`), lo que se mueve cada una
## por unidad de altura (`rise`) y su dibujo (`skin`: el borde de luz). Cada una son dos piezas,
## relleno y borde; el relleno toma de `skin` un punto liso.
static func floor_tiles() -> Dictionary:
	var lens: Basis = DuelCamera.style.get("to_screen", Basis())
	if _tiles.get("lens") == lens: return _tiles
	var base := PackedVector2Array()
	var rise := PackedVector2Array()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	for x in TILES.x:
		for y in TILES.y:
			for half: float in [TILE_HALF, TILE_EDGE]:
				var n := base.size()
				order.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
				for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var at := TILE_FROM + Vector2(x, y) * TILE + corner * half
					base.append(DuelCamera.project(at))
					rise.append(Vector2(0, Fx._near(at)))
					uvs.append(Vector2(0.927, 0.5) if half == TILE_HALF else (corner + Vector2.ONE) / 2.0)
	var skin := GradientTexture2D.new()
	skin.width = 48
	skin.height = 48
	skin.fill = GradientTexture2D.FILL_SQUARE
	skin.fill_from = Vector2(0.5, 0.5)
	skin.fill_to = Vector2(1.0, 0.5)
	skin.gradient = Gradient.new()
	skin.gradient.offsets = PackedFloat32Array([0.0, 0.737, 0.797, 0.909, 0.969])
	var tones := PackedColorArray()
	for alpha: float in [0.0, 0.0, 1.0, 1.0, 0.0]: tones.append(Color(1, 1, 1, alpha))
	skin.gradient.colors = tones
	_tiles = {"lens": lens, "base": base, "rise": rise, "uvs": uvs, "order": order, "skin": ImageTexture.create_from_image(skin.get_image())}
	return _tiles


## Trazo de circuito por la mesa: se ve de `from` a `to` (0-1 del camino) con la cabeza encendida.
static func trace(canvas: CanvasItem, path: Array, from: float, to: float, color: Color, power: float) -> void:
	if power <= 0.01 or to <= from: return
	var total := 0.0
	for i in path.size() - 1: total += (path[i] as Vector2).distance_to(path[i + 1])
	var points := _cut(path, total * maxf(from, 0.0), total * minf(to, 1.0))
	neon(canvas, points, Color(color, 0.85 * power), 1.6)
	if to < 1.0:
		neon(canvas, _cut(path, total * maxf(to - 0.12, maxf(from, 0.0)), total * to), Color(1, 1, 1, power), 1.7)
		var head := points[points.size() - 1]
		canvas.draw_rect(Rect2(head - Vector2(2.6, 2.6), Vector2(5.2, 5.2)), Color(1, 1, 1, power))


static func _cut(path: Array, from: float, to: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var run := 0.0
	for i in path.size() - 1:
		var a: Vector2 = path[i]
		var b: Vector2 = path[i + 1]
		var step := maxf(a.distance_to(b), 0.001)
		if run + step >= from and run <= to:
			if out.is_empty(): out.append(DuelCamera.project(a.lerp(b, clampf((from - run) / step, 0.0, 1.0))))
			out.append(DuelCamera.project(a.lerp(b, clampf((to - run) / step, 0.0, 1.0))))
		run += step
	return out


# --- carta -------------------------------------------------------------------------------------

## Carta grande de cara al jugador, algo inclinada. `upside` = como la ve el rival.
static func facing(at: Vector2, width: float, upside := false) -> PackedVector2Array:
	var w := width / 2.0
	var h := w * 1.45
	var q := PackedVector2Array([at + Vector2(-w * 0.96, -h), at + Vector2(w * 0.96, -h), at + Vector2(w * 1.04, h), at + Vector2(-w * 1.04, h)])
	return PackedVector2Array([q[2], q[3], q[0], q[1]]) if upside else q


## Franja de la carta entre las alturas `top` y `low` (0-1), corrida `push`.
static func slice(canvas: CanvasItem, q: PackedVector2Array, texture: Texture2D, top: float, low: float, tint := Color.WHITE, push := Vector2.ZERO) -> void:
	if texture == null or low - top < 0.002 or tint.a <= 0.01: return
	var rows := maxi(ceili((low - top) * 6.0), 1)
	var colors := PackedColorArray([tint, tint, tint, tint])
	for y in rows:
		for x in 4:
			var points := PackedVector2Array()
			var uvs := PackedVector2Array()
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var uv := Vector2((x + corner.x) / 4.0, lerpf(top, low, (y + corner.y) / rows))
				uvs.append(uv)
				points.append(spot(q, uv.x, uv.y) + push)
			canvas.draw_primitive(points, colors, uvs, texture)


## Escaner a la altura `s`: raya blanca que sobresale por los lados.
static func scanner(canvas: CanvasItem, q: PackedVector2Array, s: float, color: Color, power: float, out := 0.09) -> void:
	if power <= 0.01: return
	var line := PackedVector2Array([spot(q, -out, s), spot(q, 1.0 + out, s)])
	canvas.draw_line(line[0], line[1], Color(color, 0.3 * power), 9.0, true)
	neon(canvas, line, Color(1, 1, 1, power), 1.8)
	for tip in line: canvas.draw_rect(Rect2(tip - Vector2(2.4, 2.4), Vector2(4.8, 4.8)), Color(1, 1, 1, power))


## Esquinas de visor alrededor de la carta.
static func brackets(canvas: CanvasItem, q: PackedVector2Array, color: Color, width := 2.0, part := 0.17, gap := 0.06) -> void:
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var su := 1.0 if corner.x == 0.0 else -1.0
		var sv := 1.0 if corner.y == 0.0 else -1.0
		var u := corner.x - gap * su
		var v := corner.y - gap * 0.7 * sv
		neon(canvas, PackedVector2Array([spot(q, u + part * su, v), spot(q, u, v), spot(q, u, v + part * 0.7 * sv)]), color, width)


## Aro de visor con marcas y arcos que giran.
static func dial(canvas: CanvasItem, at: Vector2, radius: float, turn: float, color: Color) -> void:
	canvas.draw_arc(at, radius, 0, TAU, 96, Color(color, 0.16 * color.a), 6.0, true)
	canvas.draw_arc(at, radius, 0, TAU, 96, color, 1.3, true)
	for arc: Array in [[1.07, 0.2, 1.1, 3.0, 1.0], [1.07, 2.27, 2.6, 3.0, 1.0], [1.07, 3.3, 4.2, 3.0, 1.0], [1.07, 5.4, 5.8, 3.0, 1.0], [1.14, 0.7, 2.1, 1.0, -0.6], [1.14, 3.8, 5.2, 1.0, -0.6]]:
		canvas.draw_arc(at, radius * arc[0], arc[1] + turn * arc[4], arc[2] + turn * arc[4], 28, Color(color, 0.22 * color.a), float(arc[3]) * 3.0, true)
		canvas.draw_arc(at, radius * arc[0], arc[1] + turn * arc[4], arc[2] + turn * arc[4], 28, color, arc[3], true)
	for i in 60:
		var ray := Vector2.from_angle(turn * 0.4 + i * TAU / 60.0)
		canvas.draw_line(at + ray * radius * 0.965, at + ray * radius * (0.90 if i % 5 == 0 else 0.935), Color(color, 0.7 * color.a), 0.9, true)


static func hexagon(at: Vector2, radius: float, turn := PI / 6.0, stretch := Vector2.ONE) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 7: out.append(at + Vector2.from_angle(turn + i * TAU / 6.0) * radius * stretch)
	return out


## Patillas de chip a los dos lados de la carta.
static func pins(canvas: CanvasItem, q: PackedVector2Array, color: Color, count: int, length: float) -> void:
	neon(canvas, closed(PackedVector2Array([spot(q, -0.03, -0.02), spot(q, 1.03, -0.02), spot(q, 1.03, 1.02), spot(q, -0.03, 1.02)])), color, 1.4)
	for i in count:
		var v := 0.08 + 0.84 * i / (count - 1.0)
		for side: Array in [[-0.03, -1.0], [1.03, 1.0]]:
			var at := spot(q, side[0], v)
			var end := at + Vector2(length * float(side[1]), 0)
			neon(canvas, PackedVector2Array([at, end]), color, 2.0)
			canvas.draw_rect(Rect2(end - Vector2(1.8, 1.8), Vector2(3.6, 3.6)), Color(1, 1, 1, color.a))


## La carta se deshace de arriba abajo (`k` 0-1): lo que queda, con su dibujo, y lo demas en cubos.
## Con `goal` los cubos se curvan hacia alli; sin el (Vector2.INF) saltan hacia fuera.
static func crumble(canvas: CanvasItem, q: PackedVector2Array, texture: Texture2D, k: float, seed_at: int, goal: Vector2, tone: Color, push := Vector2.ZERO) -> void:
	if texture == null: return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_at
	var colors := palette(texture)
	var middle := (q[0] + q[2]) / 2.0
	var size := q[0].distance_to(q[1]) / COLUMNS * 0.5
	var burst := goal == Vector2.INF
	var loose := Batch.new()
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	var tints := PackedColorArray()
	var step := Vector2(1.0 / COLUMNS, 1.0 / ROWS)
	for y in ROWS:
		for x in COLUMNS:
			var early := rng.randf()
			var wild := rng.randf()
			var lift := rng.randf()
			var start := early * 0.18 if burst else early * 0.25 + float(y) / ROWS * 0.35
			var uv := Vector2(x, y) * step
			if k <= start:
				var n := points.size()
				for corner: Vector2 in [Vector2.ZERO, Vector2(step.x, 0), step, Vector2(0, step.y)]:
					uvs.append(uv + corner)
					points.append(spot(q, uv.x + corner.x, uv.y + corner.y))
					tints.append(Color.WHITE)
				order.append_array([n, n + 1, n + 2, n, n + 2, n + 3])
				continue
			if not burst and wild > 0.72: continue   # menos cubos en vuelo: no se tapa la mesa
			var t := clampf((k - start) / (1.0 - start) * (1.0 + 0.35 * early), 0.0, 1.0)
			if t >= 1.0: continue
			var from := spot(q, uv.x + step.x / 2.0, uv.y + step.y / 2.0)
			var at := from
			var small := size * (0.55 + 0.5 * wild)
			if burst:
				var run := 1.0 - (1.0 - t) * (1.0 - t)
				at += (from - middle) * run * (0.4 + 1.6 * early) + push * run * (12.0 + 46.0 * wild) + Vector2(0, -52.0 * lift * run + 40.0 * t * t)
				small *= 1.0 - 0.75 * t
			else:
				var run := t * t * (3.0 - 2.0 * t)
				at = from.lerp(goal, run) + Vector2((70.0 if x * 2 >= COLUMNS else -70.0) * (0.4 + 0.8 * wild), -26.0 * lift) * sin(run * PI)
				small *= 1.0 - 0.55 * t
			var color := (colors[(y * COLUMNS + x) % colors.size()] as Color).lerp(tone, 0.12 + 0.45 * t)
			loose.cube(at, small, Color(color, minf((1.0 - t) * 3.0, 1.0)))
	if not order.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), order, points, tints, uvs, PackedInt32Array(), PackedFloat32Array(), texture.get_rid())
	loose.flush(canvas)


## Hilera de cubos por un arco, con los colores de la carta: ocupa de `tail` a `head`.
static func stream(batch: Batch, texture: Texture2D, from: Vector2, bend: Vector2, goal: Vector2, tail: float, head: float, count: int, wide: float, size: float, seed_at: int, tone: Color) -> void:
	if head <= tail: return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_at
	var colors := palette(texture)
	var side := (goal - from).normalized().orthogonal()
	for i in count:
		var t := lerpf(tail, head, (i + rng.randf()) / count)
		var off := rng.randfn(0.0, 0.5) * wide * sin(PI * clampf(t, 0.1, 0.95))
		var small := size * rng.randf_range(0.35, 1.0) * (1.0 - 0.35 * t)
		var color := (colors[rng.randi() % colors.size()] as Color).lerp(tone, 0.35)
		var fade := minf((head - t) * 12.0, 1.0) * minf((t - tail) * 12.0 + 0.3, 1.0)
		if t <= 0.0 or t >= 1.0: continue
		batch.cube(from.lerp(bend, t).lerp(bend.lerp(goal, t), t) + side * off, small, Color(color, fade))


## Panal de luz: se enciende desde el centro (`age` 0-1).
static func comb(canvas: CanvasItem, middle: Vector2, near: float, age: float, color: Color) -> void:
	var radius := 13.0 * near
	var alpha := 1.0 - smoothstep(0.6, 1.0, age)
	var front := age * 2.6 + 0.15
	for row in range(-4, 5):
		for column in range(-5, 6):
			var off := Vector2(column * radius * 1.5, (row + 0.5 * (absi(column) % 2)) * radius * 1.732 * 0.8)
			var far := Vector2(off.x / (78.0 * near), off.y / (58.0 * near)).length()
			if far > 1.0 or far > front: continue
			var power := clampf(1.2 - absf(far - front * 0.5) * 1.3, 0.2, 1.0) * (1.0 - far * 0.5) * alpha
			var shape := hexagon(middle + off, radius * 0.94, 0.0, Vector2(1, 0.8))
			canvas.draw_colored_polygon(shape.slice(0, 6), Color(color, 0.3 * power))
			neon(canvas, shape, Color(color.lightened(0.35), power), 1.2)


## Lienzo de las cartas de luz.
static func light_material() -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = Hologram
	return out


# --- efectos de cada carta (Pen de Kaiba, K17) ---------------------------------------------------

## Rayo en angulos rectos y diagonales, como una pista de circuito.
static func bolt(canvas: CanvasItem, from: Vector2, to: Vector2, color: Color, width: float, seed_at: int, power: float) -> void:
	if power <= 0.01: return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_at
	var path := PackedVector2Array([from])
	var bend := minf(from.distance_to(to) * 0.05, 13.0)
	for i in range(1, 7):
		var at := from.lerp(to, i / 7.0)
		var last := path[path.size() - 1]
		path.append(Vector2(last.x, lerpf(last.y, at.y, 0.72)))
		path.append(Vector2(at.x + (1.0 if rng.randf() < 0.5 else -1.0) * bend * rng.randf_range(0.5, 1.4), at.y))
	path.append(Vector2(to.x, lerpf(path[path.size() - 1].y, to.y, 0.6)))
	path.append(to)
	neon(canvas, path, Color(color, 0.9 * power), width)
	canvas.draw_polyline(path, Color(1, 1, 1, power), width * 0.45, true)
	for i: int in [4, 8]:
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var end := path[i] + Vector2(side * bend * rng.randf_range(1.2, 2.2), bend * 1.5)
		neon(canvas, PackedVector2Array([path[i], Vector2(end.x, path[i].y + bend * 0.7), end]), Color(color, 0.7 * power), maxf(width * 0.35, 0.8))
		canvas.draw_rect(Rect2(end - Vector2(1.6, 1.6), Vector2(3.2, 3.2)), Color(1, 1, 1, power))


## Doble helice en pantalla. `front` elige la mitad que pasa por delante o la de detras.
static func helix(canvas: CanvasItem, foot: Vector2, tall: float, radius: float, turn: float, front: bool, a_tone: Color, b_tone: Color, power: float) -> void:
	if power <= 0.01 or tall < 2.0: return
	for strand in 2:
		var tone := a_tone if strand == 0 else b_tone
		var run := PackedVector2Array()
		for i in 65:
			var angle := i / 64.0 * 3.2 * PI + turn + strand * PI
			var here := (sin(angle) >= 0.0) == front
			if here: run.append(foot + Vector2(cos(angle) * radius, -tall * i / 64.0 + sin(angle) * radius * 0.16))
			if (not here or i == 64) and run.size() > 1: neon(canvas, run, Color(tone, power * (1.0 if front else 0.5)), 2.0 if front else 1.4)
			if not here: run.clear()
	for i in range(1, 16):
		var angle := i / 16.0 * 3.2 * PI + turn
		var side := Vector2(cos(angle) * radius, sin(angle) * radius * 0.16)
		var middle := foot - Vector2(0, tall * i / 16.0)
		if not front:
			canvas.draw_line(middle - side, middle, Color(b_tone, 0.55 * power), 1.0, true)
			canvas.draw_line(middle, middle + side, Color(a_tone, 0.55 * power), 1.0, true)
		for way: float in [-1.0, 1.0]:
			if (sin(angle) * way >= 0.0) == front: canvas.draw_circle(middle + side * way, 2.0 if front else 1.4, Color(1, 1, 1, power), true, -1.0, true)


## Contornos de la casilla que suben: `t` 0-1.
static func rising(canvas: CanvasItem, at: Vector2, color: Color, t: float, tall: float, power: float, count := 5) -> void:
	for i in count:
		var f := t - i * 0.12
		if f > 0.0 and f < 1.0: neon(canvas, closed(octagon(at, 1.0 + 0.05 * i, tall * f)), Color(color, power * (1.0 - f)), 1.4)


## Trozo `uv` de una textura en un cuadrilatero.
static func part(canvas: CanvasItem, q: PackedVector2Array, texture: Texture2D, uv: Rect2, tint: Color) -> void:
	if texture == null or tint.a <= 0.01: return
	var colors := PackedColorArray([tint, tint, tint, tint])
	for y in 4:
		for x in 4:
			var points := PackedVector2Array()
			var uvs := PackedVector2Array()
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var f := (Vector2(x, y) + corner) / 4.0
				uvs.append(uv.position + f * uv.size)
				points.append(spot(q, f.x, f.y))
			canvas.draw_primitive(points, colors, uvs, texture)


## Rotulo luminoso centrado, con sombra para que se lea sobre las cartas.
static func caption(canvas: CanvasItem, value: String, at: Vector2, size: int, color: Color) -> void:
	if color.a <= 0.01: return
	var face := Art.font()
	var place := at + Vector2(-Art._width(face, value, size) / 2.0, (face.get_ascent(size) - face.get_descent(size)) / 2.0)
	canvas.draw_string_outline(face, place, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(0, 0.01, 0.04, 0.8 * color.a))
	canvas.draw_string(face, place, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Cifra junto a la capsula de LP de un jugador, que salta y sube un poco.
static func tally(canvas: CanvasItem, amount: int, side: int, capsule: Vector2, age: float, alpha: float) -> void:
	var at: Vector2 = Art.LIFE_AT[side] + (Vector2(capsule.x + 74.0, capsule.y * 0.75) if side == 1 else Vector2(capsule.x * 0.70, -24.0))
	var pop := 1.0 + 0.5 * (1.0 - ease(minf(age / 0.16, 1.0), 0.4))
	caption(canvas, ("%+d" % amount).replace("-", "−"), at - Vector2(0, 7.0 * minf(age, 1.0)), int(27 * pop), Color(Color(0.72, 1.0, 0.80) if amount > 0 else Color(1.0, 0.72, 0.62), alpha))


## Puas de luz alrededor de un punto.
static func rays(canvas: CanvasItem, at: Vector2, count: int, near: float, far: float, color: Color, seed_at: int, power: float) -> void:
	if power <= 0.01: return
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_at
	for i in count:
		var way := Vector2.from_angle(rng.randf() * TAU)
		var from := near * rng.randf_range(0.7, 1.3)
		canvas.draw_line(at + way * from, at + way * (from + (far - near) * rng.randf()), Color(color if i % 3 > 0 else Color.WHITE, power * rng.randf_range(0.4, 1.0)), rng.randf_range(0.8, 2.0), true)


## Texto de estos efectos en el idioma del juego.
static func word(texts: Dictionary) -> String:
	return texts.get(Assets.lang, texts["e"])
