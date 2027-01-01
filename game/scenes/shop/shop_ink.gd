extends RefCounted
## Tienda de Kaiba: letra, fichas de credito, estrellas y laminas de assets/shop. Escribe sobre un RID de
## CanvasItem, para servir igual dentro de _draw que en los pinceles de las animaciones (shop_brush.gd).
## Medidas en unidades de la pantalla de 800x600.

const FILE := "res://assets/%s/%s.webp"
const SCALE := 3.0                       # pixeles por unidad de las laminas (tools/shop_kaiba.py)
const PAD := 14.0                        # margen de las ventanas panel_*
## Piezas de parts.webp, en unidades; las mismas de PARTS en tools/shop_kaiba.py.
const PARTS := {"cell_on": Rect2(4, 4, 71, 120), "tab_on": Rect2(90, 4, 84.4, 22),
	"buy_red": Rect2(200, 24, 228, 38), "buy_off": Rect2(470, 24, 228, 38), "mini": Rect2(740, 24, 24, 24),
	"steel": Rect2(200, 92, 168, 28), "blue": Rect2(400, 92, 168, 28), "entry": Rect2(600, 92, 170, 38),
	"slot": Rect2(20, 160, 106, 146), "slot_gold": Rect2(154, 160, 106, 146), "row": Rect2(290, 160, 488, 40),
	"tray": Rect2(290, 232, 314, 20), "wallet": Rect2(290, 282, 226, 92)}
const SHADE := 10.0                      # sombra que llevan las piezas sueltas a su alrededor
const WHITE := Color("ffffff")
const INK := Color("eaf4ff")
const SOFT := Color("b9d3ec")
const LINE := Color("dcecfb")
const SKY := Color("8fd4ff")
const PALE := Color("cfe6fb")
const GREEN := Color("7dffc0")
const GOLD := Color("ffc94a")
const RED := Color("ff7a6e")
const GLOW := Color("1f9dff")
const OVER := 2.0                        # la letra se pide al doble y se dibuja a la mitad: admite medidas con decimales

static var _faces := {}
static var _sheets := {}


static func face(weight := 600) -> Font:
	if not _faces.has(weight):
		var made := SystemFont.new()
		made.font_names = PackedStringArray(["Bahnschrift", "DIN Alternate", "Segoe UI", "Noto Sans", "sans-serif"])
		made.font_weight = weight
		made.hinting = TextServer.HINTING_NONE
		made.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_ONE_QUARTER
		made.generate_mipmaps = true
		_faces[weight] = made
	return _faces[weight]


static func sheet(name: String, folder := "shop") -> Texture2D:
	var path := FILE % [folder, name]
	if not _sheets.has(path):
		var image := Image.new()
		if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(path)) != OK:
			push_error("No se pudo cargar %s" % path)
			return null
		image.generate_mipmaps()
		_sheets[path] = ImageTexture.create_from_image(image)
	return _sheets[path]


static func release() -> void:
	_sheets.clear()


static func width(value: String, size: float, weight := 600) -> float:
	return face(weight).get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, roundi(size * OVER)).x / OVER * size * OVER / roundi(size * OVER)


## Texto centrado en vertical en `at`. `align`: 0 izquierda, .5 centro, 1 derecha. Con `room`, se encoge hasta
## caber. Devuelve su ancho.
static func words(rid: RID, value: String, at: Vector2, size: float, color := INK, align := 0.0, weight := 600, room := 0.0, glow := Color.TRANSPARENT, alpha := 1.0) -> float:
	if value == "": return 0.0
	var wide := width(value, size, weight)
	if room > 0.0 and wide > room:
		size *= room / wide
		wide = width(value, size, weight)
	var type := face(weight)
	var points := roundi(size * OVER)
	var k := size / points
	var at_line := Vector2(at.x - wide * align, at.y + (type.get_ascent(points) - type.get_descent(points)) / 2.0 * k)
	RenderingServer.canvas_item_add_set_transform(rid, Transform2D(0.0, Vector2(k, k), 0.0, at_line))
	if glow.a > 0.0:
		for ring: Array in [[14, 0.05], [10, 0.08], [6, 0.12], [3, 0.2]]:
			type.draw_string_outline(rid, Vector2.ZERO, value, HORIZONTAL_ALIGNMENT_LEFT, -1, points, roundi(ring[0] * size / 14.0 * OVER / 2.0), Color(glow, ring[1] * alpha))
	type.draw_string(rid, Vector2(0.7, 1.0) / k, value, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(0, 0.03, 0.08, alpha))
	type.draw_string(rid, Vector2.ZERO, value, HORIZONTAL_ALIGNMENT_LEFT, -1, points, Color(color, color.a * alpha))
	RenderingServer.canvas_item_add_set_transform(rid, Transform2D.IDENTITY)
	return wide


## Parte un texto en lineas de `room`; si no caben en `lines`, acaba en puntos suspensivos.
static func lines_of(value: String, size: float, room: float, lines: int, weight := 400) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	var spaced := " " in value.strip_edges()
	var pieces: PackedStringArray = value.replace("\n", " ").split(" ", false) if spaced else value.split("")
	for piece in pieces:
		var longer := piece if line == "" else line + (" " if spaced else "") + piece
		if line != "" and width(longer, size, weight) > room:
			out.append(line)
			line = piece
		else: line = longer
	if line != "": out.append(line)
	if out.size() > lines:
		out = out.slice(0, lines)
		out[lines - 1] = out[lines - 1].rstrip(" .,;") + "…"
	return out


static func paragraph(rid: RID, value: String, at: Vector2, size: float, room: float, lines: int, step: float, color := SOFT) -> void:
	var rows := lines_of(value, size, room, lines)
	for i in rows.size(): words(rid, rows[i], at + Vector2(0, step * i), size, color, 0.0, 400)


## El credito: una ficha de seis lados con su muesca.
static func coin(rid: RID, at: Vector2, radius: float, color := Color("7fe3ff"), alpha := 1.0) -> void:
	_hexagon(rid, at, radius, Color(color, alpha))
	_hexagon(rid, at, radius * 0.84, Color(Color("0d4f86"), alpha))
	_hexagon(rid, at, radius * 0.44, Color(color, alpha))


static func _hexagon(rid: RID, at: Vector2, radius: float, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 7: points.append(at + Vector2.from_angle(TAU * i / 6.0 + PI / 6.0) * radius)
	RenderingServer.canvas_item_add_polygon(rid, points.slice(0, 6), PackedColorArray([color]))
	RenderingServer.canvas_item_add_polyline(rid, points, PackedColorArray([color]), 0.4, true)


static func star(rid: RID, at: Vector2, radius: float, color := GOLD, alpha := 1.0) -> void:
	var points := PackedVector2Array()
	for i in 11: points.append(at + Vector2.UP.rotated(PI * i / 5.0) * radius * (1.0 if i % 2 == 0 else 0.45))
	RenderingServer.canvas_item_add_polygon(rid, points.slice(0, 10), PackedColorArray([Color(color, color.a * alpha)]))
	RenderingServer.canvas_item_add_polyline(rid, points, PackedColorArray([Color(0.23, 0.15, 0.0, color.a * alpha)]), 1.0, true)


## Ficha y cifra juntas, centradas en `at`.
static func price(rid: RID, value: String, at: Vector2, size: float, color := PALE, alpha := 1.0) -> void:
	var wide := width(value, size, 700) + size * 1.15
	coin(rid, at + Vector2(size * 0.38 - wide / 2.0, 0), size * 0.4, Color("7fe3ff"), alpha)
	words(rid, value, at + Vector2(size * 1.15 - wide / 2.0, 0), size, color, 0.0, 700, 0.0, Color.TRANSPARENT, alpha)


## Una pieza de parts.webp en `rect`. Si es mas ancha o mas baja que la original, se estira solo su centro.
static func part(rid: RID, name: String, rect: Rect2, tint := Color.WHITE) -> void:
	var source: Rect2 = PARTS[name]
	var shade := 0.0 if name in ["cell_on", "tab_on"] else SHADE
	var texture := sheet("parts").get_rid()
	if shade == 0.0:
		RenderingServer.canvas_item_add_texture_rect_region(rid, rect, texture, Rect2(source.position * SCALE, source.size * SCALE), tint)
		return
	var edge := (shade + minf(source.size.y * 0.42, 12.0)) * SCALE
	var from := source.grow(shade)
	RenderingServer.canvas_item_add_set_transform(rid, Transform2D(0.0, Vector2.ONE / SCALE, 0.0, rect.position - Vector2(shade, shade)))
	RenderingServer.canvas_item_add_nine_patch(rid, Rect2(Vector2.ZERO, rect.grow(shade).size * SCALE), Rect2(from.position * SCALE, from.size * SCALE), texture,
		Vector2(edge, edge), Vector2(edge, edge), RenderingServer.NINE_PATCH_STRETCH, RenderingServer.NINE_PATCH_STRETCH, true, tint)
	RenderingServer.canvas_item_add_set_transform(rid, Transform2D.IDENTITY)


## 12500 -> «12.500»; en ingles y japones, con coma.
static func number(value: int) -> String:
	var digits := str(absi(value))
	var mark := "," if Assets.lang in ["e", "j"] else "\u202f" if Assets.lang == "f" else "."
	var out := ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0: out += mark
		out += digits[i]
	return ("-" if value < 0 else "") + out
