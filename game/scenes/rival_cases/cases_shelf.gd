extends Node2D
## Los maletines de Kaiba: la estanteria. Dos por balda, con la ilustracion de su carta en la ventana, su nombre y el
## interruptor de «en juego». El elegido deja su hueco encendido: esta abierto a la derecha (cases_open.gd).
## Se dibuja dentro de un recorte (cases_kaiba.gd); las medidas son las de la pantalla de 800x600.

const Ink := preload("res://scenes/shop/shop_ink.gd")
const Metal := preload("res://scenes/rival_cases/cases_metal.gd")
const Data := preload("res://scenes/rival_cases/cases_data.gd")
const Texts := preload("res://scenes/rival_cases/cases_texts.gd")
const HOLE := Rect2(14, 66, 252, 486)
const TRACK := Rect2(268.6, 72, 2.6, 474)
const SLOT := Vector2(126, 97)
const ROWS := 5
const BACK := "common/card/card_ura.png"

var keys: Array[String] = []
var selected := ""
var hovered := ""                        # "case_N" o "switch_N"
var enabled: Array[String] = []
var covers := {}                         # clave -> id de la carta de su ventana
var focused := false                     # foco de teclado en la estanteria
var awaited := 0                         # imagenes que se estan leyendo del disco
var _top := 0                            # primera balda
var _at := 0.0                           # lo mismo, por donde va


func lines() -> int:
	return ceili(keys.size() / 2.0)


func scroll_to(line: int, jump := false) -> void:
	_top = clampi(line, 0, maxi(0, lines() - ROWS))
	if jump: _at = _top
	queue_redraw()


func scroll(step: int) -> void:
	scroll_to(_top + step)


## Que se vea el elegido.
func reveal(jump := false) -> void:
	var line := maxi(0, keys.find(selected)) / 2
	scroll_to(clampi(_top, line - ROWS + 1, line), jump)


func advance(delta: float) -> void:
	if awaited > 0:
		var left := covers.values().filter(func(id: int) -> bool: return not Assets.in_memory(CardDB.picture_of(id))).size()
		if left != awaited: queue_redraw()
		awaited = left
	if _at == _top: return
	_at = lerpf(_at, _top, 1.0 - exp(-delta * 18.0))
	if absf(_at - _top) < 0.004: _at = _top
	queue_redraw()


func slot(i: int) -> Vector2:
	return Vector2(16 + i % 2 * SLOT.x, 66 + (i / 2 - _at) * SLOT.y)


func hit(at: Vector2) -> String:
	if not HOLE.has_point(at): return ""
	for i in keys.size():
		var from := slot(i)
		if Rect2(from + Vector2(88, 76), Vector2(36, 18)).has_point(at): return "switch_%d" % i
		if Rect2(from, Vector2(122, 95)).has_point(at): return "case_%d" % i
	return ""


## Arrastrar la barra de luz: la balda que toca a esa altura.
func line_at(y: float) -> int:
	var shown := float(ROWS) / maxi(ROWS, lines())
	return roundi(((y - TRACK.position.y) / TRACK.size.y - shown / 2.0) * lines())


## Lo que se ve, para pedir sus imagenes.
func visible_covers() -> Array:
	return keys.slice(_top * 2, (_top + ROWS + 1) * 2).filter(func(key: String) -> bool: return not Data.hidden(key)).map(func(key: String) -> int: return covers[key])


func _draw() -> void:
	var rid := get_canvas_item()
	if keys.is_empty():
		var rows := Ink.lines_of(Texts.text("empty"), 11.0, 200, 3, 600)
		for i in rows.size(): Ink.words(rid, rows[i], Vector2(140, 104 + i * 16), 11.0, Ink.SOFT, 0.5)
	# Las baldas vacias siguen hasta abajo.
	for i in range(keys.size(), maxi(ROWS, lines()) * 2):
		if slot(i).y < HOLE.end.y: _draw_board(rid, slot(i), "shelf", Color(0.62, 0.66, 0.72))
	for i in keys.size():
		var from := slot(i)
		if from.y > HOLE.end.y or from.y < HOLE.position.y - SLOT.y: continue
		_draw_slot(rid, keys[i], from, i)
	# El borde del hueco hace sombra sobre lo que se desliza por debajo.
	Metal.fade(rid, Rect2(HOLE.position, Vector2(HOLE.size.x, 9)), Color(0, 0.01, 0.04, 0.75), Color(0, 0.01, 0.04, 0.0))
	Metal.fade(rid, Rect2(HOLE.position.x, HOLE.end.y - 4, HOLE.size.x, 4), Color(0, 0.01, 0.04, 0.0), Color(0, 0.01, 0.04, 0.6))


func _draw_slot(rid: RID, key: String, from: Vector2, i: int) -> void:
	var open := key == selected
	var on := key in enabled
	var hot := hovered == "case_%d" % i
	_draw_board(rid, from, "shelf_on" if open else "shelf")
	var window := Rect2(from + Vector2(24.5, 26.5), Vector2(71, 41))
	var texture: Texture2D
	var path := BACK if Data.hidden(key) else CardDB.picture_of(covers[key])
	if Assets.in_memory(path) or path == BACK: texture = Assets.texture(path)
	if open:
		Metal.part(rid, "gap", Rect2(from + Vector2(6, 12), Vector2(108, 62)), Color(1.15, 1.15, 1.15) if focused else Color.WHITE)
		if texture != null: Metal.picture(rid, texture, window.grow(-1), Color(1, 1, 1, 0.38))
	else:
		Metal.part(rid, "case", Rect2(from + Vector2(6, 12), Vector2(108, 63)), Color(1.22, 1.22, 1.22) if hot else Color.WHITE)
		if texture != null:
			Metal.picture(rid, texture, window, Color.WHITE if on else Color(0.34, 0.36, 0.42))
			Metal.fade(rid, window, Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.32))
			# El cristal: una banda de luz en diagonal, blanda por los dos lados.
			for band: Array in [[18.0, 32.0, 0.0, 0.15], [32.0, 50.0, 0.15, 0.0]]:
				var points := PackedVector2Array()
				for corner: Vector2 in [Vector2(band[0], 0), Vector2(band[1], 0), Vector2(band[1] - 17.0, 41), Vector2(band[0] - 17.0, 41)]: points.append(window.position + corner)
				var sides := [Color(1, 1, 1, band[2]), Color(1, 1, 1, band[3])]
				RenderingServer.canvas_item_add_polygon(rid, points, PackedColorArray([sides[0], sides[1], sides[1], sides[0]]))
	Ink.words(rid, Texts.name_of(key), from + Vector2(5, 85.4), 9.5, Ink.WHITE if open or hot else Color("dcebfa") if on else Color("7f95ae"), 0.0, 600, 79)
	Metal.part(rid, "switch_on" if on else "switch_off", Rect2(from + Vector2(90.5, 78), Vector2(28, 14)), Color(1.3, 1.3, 1.3) if hovered == "switch_%d" % i else Color.WHITE)


func _draw_board(rid: RID, from: Vector2, piece: String, tint := Color.WHITE) -> void:
	Metal.fade(rid, Rect2(from + Vector2(-2, 0), Vector2(126, 20)), Color(0.08, 0.4, 0.85, 0.42), Color(0.08, 0.4, 0.85, 0.0))
	Metal.part(rid, piece, Rect2(from + Vector2(-2, 76), Vector2(124, 18)), tint)


## La barra de luz del marco, que va por fuera del recorte.
func draw_track(canvas: RID) -> void:
	if lines() <= ROWS: return
	RenderingServer.canvas_item_add_rect(canvas, TRACK, Color(0.05, 0.12, 0.22, 0.85))
	RenderingServer.canvas_item_add_rect(canvas, Rect2(TRACK.position + Vector2(0, TRACK.size.y * _at / lines()), Vector2(TRACK.size.x, TRACK.size.y * ROWS / lines())), Color("5fdcff"))
