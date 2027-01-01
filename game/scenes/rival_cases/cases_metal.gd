extends RefCounted
## Los maletines de Kaiba: las piezas sueltas de metal (assets/cases) y el brillo de lo que esta bajo el puntero.
## Las letras, los botones y las bandejas son los de la tienda (shop_ink.gd).

const Ink := preload("res://scenes/shop/shop_ink.gd")
const FOLDER := "cases"
## Piezas de parts.webp, en unidades: las mismas de PARTS en tools/rival_cases_kaiba.py.
const PARTS := {"case": Rect2(20, 30, 108, 63), "gap": Rect2(160, 30, 108, 62), "shelf": Rect2(20, 120, 124, 18), "shelf_on": Rect2(170, 120, 124, 18),
	"switch_on": Rect2(320, 120, 28, 14), "switch_off": Rect2(370, 120, 28, 14), "tab_on": Rect2(420, 120, 81, 18),
	"pocket": Rect2(300, 30, 46, 65.5), "hinge": Rect2(530, 124, 52, 10)}
## Sitio de la ilustracion dentro de la carta, en partes de su ancho y su alto.
const PICTURE := Rect2(0.15, 0.215, 0.70, 0.4828)   # como CARD_ART en duel_panel_art.gd


static func sheet(name: String) -> Texture2D:
	return Ink.sheet(name, FOLDER)


static func part(rid: RID, name: String, rect: Rect2, tint := Color.WHITE) -> void:
	var source: Rect2 = PARTS[name]
	# Con su sombra y su resplandor alrededor; el hueco de la espuma, sin nada.
	var shade := 0.0 if name == "pocket" else Ink.SHADE
	var stretch := rect.size / source.size
	RenderingServer.canvas_item_add_texture_rect_region(rid, rect.grow_individual(shade * stretch.x, shade * stretch.y, shade * stretch.x, shade * stretch.y),
		sheet("parts").get_rid(), Rect2(source.grow(shade).position * Ink.SCALE, source.grow(shade).size * Ink.SCALE), tint)


## La ilustracion de una carta, recortada a la forma de `rect`.
static func picture(rid: RID, texture: Texture2D, rect: Rect2, tint := Color.WHITE) -> void:
	var size := texture.get_size()
	var whole := Rect2(PICTURE.position * size, PICTURE.size * size)
	var tall := minf(whole.size.y, whole.size.x * rect.size.y / rect.size.x)
	RenderingServer.canvas_item_add_texture_rect_region(rid, rect, texture.get_rid(),
		Rect2(whole.position + Vector2(0, (whole.size.y - tall) * 0.35), Vector2(whole.size.x, tall)), tint)


## Brillo con las esquinas cortadas.
static func sheen(rid: RID, rect: Rect2, cut := 6.0, fill := 0.16) -> void:
	var points := PackedVector2Array()
	for corner: Array in [[rect.position, Vector2(1, 0), Vector2(0, 1)], [Vector2(rect.end.x, rect.position.y), Vector2(0, 1), Vector2(-1, 0)], [rect.end, Vector2(-1, 0), Vector2(0, -1)], [Vector2(rect.position.x, rect.end.y), Vector2(0, -1), Vector2(1, 0)]]:
		points.append(corner[0] + corner[2] * cut)
		points.append(corner[0] + corner[1] * cut)
	RenderingServer.canvas_item_add_polygon(rid, points, PackedColorArray([Color(0.55, 0.85, 1.0, fill)]))
	points.append(points[0])
	RenderingServer.canvas_item_add_polyline(rid, points, PackedColorArray([Color(0.75, 0.95, 1.0, 0.85)]), 1.2, true)


## Rectangulo con un color en cada lado: arriba y abajo.
static func fade(rid: RID, rect: Rect2, above: Color, below: Color) -> void:
	RenderingServer.canvas_item_add_polygon(rid, PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]), PackedColorArray([above, above, below, below]))
