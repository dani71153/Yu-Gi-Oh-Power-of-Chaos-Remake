extends RefCounted
## Pieles del panel izquierdo de Kaiba (LauncherSettings.panel_style): "classic" con la capsula de vida
## del original, "hologram" y "quantum". Las laminas salen de tools/duel_panel_kaiba.py; aqui se recorta
## la parte encendida segun los LP y se ponen encima el retrato, el nombre y la cifra. Sin piel
## (`style` vacio) duel_panel_art.gd dibuja los recuadros de siempre.

const FILE := "res://assets/panel/kaiba_%s.webp"
const COLUMN := Vector2(230, 600)
const STRIP := 66.0                 # alto de la franja de LP en la lamina de vida
const STRIPS := 6.0
## Hueco de la carta en cada piel, en coordenadas de la columna.
const WELLS := {"classic": Rect2(9, 69, 205, 462), "hologram": Rect2(9.5, 69.5, 211, 461), "quantum": Rect2(11, 71, 208, 458)}
const CENTER := [567.0, 33.0]       # altura de los LP: jugador y rival
const TEETH := 38
const STRAIGHT := 119.0             # tramo recto de la pista de vida; la curva es media vuelta de radio 24
const RADIUS := 24.0

static var style := ""
static var turn := -1               # de quien es el turno: enciende su flecha
static var _textures := {}


static func use(name: String) -> void:
	style = name if WELLS.has(name) else ""


static func release() -> void:
	style = ""
	turn = -1
	_textures.clear()


static func texture(name: String) -> Texture2D:
	if not _textures.has(name):
		var image := Image.new()
		if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(FILE % name)) != OK:
			push_error("No se pudo cargar %s" % (FILE % name))
			return null
		image.generate_mipmaps()
		_textures[name] = ImageTexture.create_from_image(image)
	return _textures[name]


## La columna entera con la vida apagada; `width` es menor si la columna de fases original ocupa su borde.
static func column(canvas: CanvasItem, width: float) -> void:
	canvas.draw_texture_rect(texture(style), Rect2(0, 0, width, COLUMN.y), false)


## LP de un jugador con su esquina en `at` (duel_panel_art.LIFE_AT si no se mueve). Ver Art.life_box.
static func life(canvas: CanvasItem, art: GDScript, at: Vector2, p: int, lp: int, with_portrait: bool, tint: Color, marks: Array) -> void:
	var shift: Vector2 = at - art.LIFE_AT[p]
	var low: bool = lp < art.LOW_LIFE
	var box := Rect2(art.LIFE_AT[p], art.LIFE_SIZE).grow_individual(4, 4, 6, 4)
	if low: _region(canvas, _corners(box), shift, p, 1)
	else: canvas.draw_texture_rect_region(texture(style), Rect2(box.position + shift, box.size), Rect2(box.position * 3.0, box.size * 3.0))
	var lit := 2 if low else 0
	var part := clampf(lp / 8000.0, 0.0, 1.0)
	var middle: float = CENTER[p]
	var name: String = art.duelist_name(p)
	var face: Texture2D = art.duelist_portrait(p) if with_portrait else null
	var letter := name.left(1).to_upper() if with_portrait else "LP"
	match style:
		"classic":
			_teeth(canvas, shift, p, lit, part)
			if turn == p: _region(canvas, _corners(Rect2(152, middle - 11, 24, 22)), shift, p, lit)
			_portrait(canvas, art, Vector2(31, middle) + shift, 14.2, 32, 0.0, face, letter, Color("8fa8c4"))
			var color := Color("ff6a5a") if low else Color("7fe9ff")
			if tint.a > 0.0: color = color.lerp(Color(tint, 1.0), tint.a)
			_screen_digits(canvas, str(lp), Vector2(146, middle) + shift, color)
			var side := -1.0 if p == 1 else 1.0
			art.label(canvas, name, Vector2(201, middle + 18 * side) + shift, 11, Color("cfeaff"), 0.5, 42.0, 7)
			_marks(canvas, art, marks, Vector2(191, middle - 17 * side) + shift)
		"hologram":
			if part > 0.0:
				var right := 64.0 + 6.3 * (ceilf(24.0 * part) - 1.0) + 3.15
				_region(canvas, [Vector2(58 + 4.4, middle + 9), Vector2(right + 4.4, middle + 9), Vector2(right - 4.4, middle + 25), Vector2(58 - 4.4, middle + 25)], shift, p, lit)
			_portrait(canvas, art, Vector2(34, middle) + shift, 17.0, 6, PI / 2.0, face, letter, Color("39c6ff"))
			_legend(canvas, art, shift + Vector2(62, middle - 9), Vector2(215, middle - 5) + shift, name, lp, low, tint, marks, Color("9fdcff"), Color("39c6ff"), Color("eafaff"))
		"quantum":
			if part > 0.0:
				_region(canvas, _corners(Rect2(57, middle + 7, 2.2 + 7.7 * ceilf(20.0 * part), 11)), shift, p, lit)
			var frame := Rect2(Vector2(17.5, middle - 16.5) + shift, Vector2(33, 33))
			if face != null: canvas.draw_texture_rect(face, frame, false)
			else: art.label(canvas, letter, frame.get_center(), 14, Color("ffcf7a"), 0.5)
			_legend(canvas, art, shift + Vector2(60, middle - 12), Vector2(213, middle - 7) + shift, name, lp, low, tint, marks, Color("d9c4ff"), Color("ffcf7a"), Color("fff3dc"))


## Nombre, LP y cifra grande con resplandor: holograma y cuantico.
static func _legend(canvas: CanvasItem, art: GDScript, at: Vector2, end: Vector2, name: String, lp: int, low: bool, tint: Color, marks: Array,
		ink: Color, accent: Color, bright: Color) -> void:
	var color := Color("ff9a88") if low else bright
	if tint.a > 0.0: color = color.lerp(Color(tint, 1.0), tint.a)
	var font: Font = art.font()
	var width: float = art._width(font, str(lp), 27)
	var origin := end + Vector2(-width, (font.get_ascent(27) - font.get_descent(27)) / 2.0)
	var glow := Color("ff5a4a") if low else accent
	for ring: Array in [[9, 0.10], [5, 0.16]]:
		canvas.draw_string_outline(font, origin, str(lp), HORIZONTAL_ALIGNMENT_LEFT, -1, 27, ring[0], Color(glow, ring[1]))
	canvas.draw_string(font, origin, str(lp), HORIZONTAL_ALIGNMENT_LEFT, -1, 27, color)
	art.label(canvas, name, at, 12, ink, 0.0, end.x - width - at.x - 6.0, 8)
	art.label(canvas, "LP", at + Vector2(0, 13), 9, accent)
	_marks(canvas, art, marks, at + Vector2(20, 13))


## Los tres duelos del match (Art.life_box).
static func _marks(canvas: CanvasItem, art: GDScript, marks: Array, at: Vector2) -> void:
	for i in marks.size():
		var dot := at + Vector2(i * 10.0, 0)
		canvas.draw_circle(dot, 3.0, [Color("1b2c44"), Color("59c35b"), Color("c8433c"), Color("9a93a6"), art.YELLOW][marks[i]], true, -1.0, true)
		canvas.draw_arc(dot, 3.0, 0, TAU, 20, Color("8fb4d6"), 0.8, true)


## Retrato recortado en circulo o en hexagono, o una letra si no lo hay.
static func _portrait(canvas: CanvasItem, art: GDScript, at: Vector2, radius: float, sides: int, start: float, face: Texture2D, letter: String, edge: Color) -> void:
	if face == null:
		art.label(canvas, letter, at, int(radius), Color("9fdcff"), 0.5)
		return
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in sides:
		var way := Vector2.from_angle(start + i * TAU / sides)
		points.append(at + way * radius)
		uvs.append(Vector2(0.5, 0.5) + way * 0.5)
	canvas.draw_colored_polygon(points, Color.WHITE, uvs, face)
	points.append(points[0])
	canvas.draw_polyline(points, edge, 1.0, true)


## Cifras de pantalla con su borde derecho en `end.x`; con cinco o mas se estrechan para caber.
static func _screen_digits(canvas: CanvasItem, value: String, end: Vector2, color: Color) -> void:
	var sheet := texture("digits")
	var k := minf(1.0, 4.0 / value.length())
	for i in value.length():
		var right := end.x - (value.length() - 1 - i) * 23.0 * k
		var cell := Rect2(right - 19.0 * k, end.y - 13.0 * k, 24.0 * k, 26.0 * k)
		var digit := value.unicode_at(i) - 48
		canvas.draw_texture_rect_region(sheet, cell, Rect2(digit * 72, 78, 72, 78), Color(color, 0.55))
		canvas.draw_texture_rect_region(sheet, cell, Rect2(digit * 72, 0, 72, 78), color)


## Dientes encendidos de la capsula: se apagan desde arriba y los ultimos son los del final de abajo.
static func _teeth(canvas: CanvasItem, shift: Vector2, p: int, row: int, part: float) -> void:
	if part <= 0.0: return
	var curve := RADIUS * PI
	var total := STRAIGHT * 2.0 + curve
	var from := (TEETH - ceilf(TEETH * part) - 0.36) * total / TEETH      # hueco antes del primer diente encendido
	var gap := 0.34 * total / TEETH
	var stops: Array[float] = [maxf(from, -3.0), from + gap]
	for i in 17:
		var stop := STRAIGHT + curve * i / 16.0
		if stop > from + gap: stops.append(stop)
	stops.append(total + 2.0)
	for i in stops.size() - 1:
		_region(canvas, [_on_track(stops[i], 17.0, p), _on_track(stops[i], 32.5, p), _on_track(stops[i + 1], 32.5, p), _on_track(stops[i + 1], 17.0, p)], shift, p, row, 0.0 if i == 0 and from > 0.0 else 1.0)


static func _on_track(path: float, radius: float, p: int) -> Vector2:
	var middle: float = CENTER[p]
	if path <= STRAIGHT: return Vector2(150.0 - path, middle - radius)
	if path >= STRAIGHT + RADIUS * PI: return Vector2(31.0 + path - STRAIGHT - RADIUS * PI, middle + radius)
	var turned := (path - STRAIGHT) / RADIUS - PI / 2.0
	return Vector2(31.0 - cos(turned) * radius, middle + sin(turned) * radius)


static func _corners(rect: Rect2) -> Array:
	return [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]


## Trozo de la lamina de vida: `row` 0 encendida, 1 baja apagada y 2 baja encendida. `start` es la
## opacidad de las dos primeras esquinas.
static func _region(canvas: CanvasItem, points: Array, shift: Vector2, p: int, row: int, start := 1.0) -> void:
	var top := 0.0 if p == 1 else COLUMN.y - STRIP
	var place := PackedVector2Array()
	var uvs := PackedVector2Array()
	for point: Vector2 in points:
		point.y = clampf(point.y, top, top + STRIP)
		place.append(point + shift)
		uvs.append(Vector2(point.x / COLUMN.x, (point.y - top + STRIP * (row * 2 + (0 if p == 1 else 1))) / (STRIP * STRIPS)))
	var fade := Color(1, 1, 1, start)
	canvas.draw_polygon(place, PackedColorArray([fade, fade, Color.WHITE, Color.WHITE]), uvs, texture(style + "_life"))
