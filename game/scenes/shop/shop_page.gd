extends Node2D
## Tienda de Kaiba: lo comun de sus dos paginas (shop_list_page.gd y shop_deck_page.gd): el fondo, la cabecera, los
## botones y que cosa hay bajo el puntero. La pantalla (shop_kaiba.gd) le pasa la entrada.

const Ink := preload("res://scenes/shop/shop_ink.gd")
const Store := preload("res://scenes/shop/shop_store.gd")
const Texts := preload("res://scenes/shop/shop_texts.gd")
const Card := preload("res://scenes/shop/shop_card.gd")
const BACK := Rect2(24, 11, 94, 22)

var shop: Node2D
var hovered := ""
var _sheet := "list"
var _refusal := Vector2.ZERO             # rojo del boton de comprar y cuanto se mueve (shop_fx_refuse.gd)
var _waiting: Array[String] = []         # cartas que aun se estan leyendo del disco


func setup(the_shop: Node2D) -> void:
	shop = the_shop
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


## Lo que se puede pulsar: nombre -> rectangulo.
func spots() -> Dictionary:
	return {"back": BACK}


func act(_name: String) -> void:
	pass


func turn(_step: int) -> void:
	pass


func key(_event: InputEventKey) -> bool:
	return false


## Ha cambiado lo que se tiene o el saldo.
func refresh() -> void:
	queue_redraw()


func hit(at: Vector2) -> String:
	var all := spots()
	for name: String in all:
		if all[name].has_point(at): return name
	return ""


func hover(at: Vector2) -> void:
	var found := hit(at)
	if found == hovered: return
	hovered = found
	queue_redraw()


func refuse(red: float, slide: float) -> void:
	_refusal = Vector2(red, slide)
	queue_redraw()


func _process(_delta: float) -> void:
	if _waiting.is_empty(): return
	var left := _waiting.filter(func(path: String) -> bool: return not Assets.in_memory(path))
	if left.size() == _waiting.size(): return
	_waiting.assign(left)
	queue_redraw()


## Pide las imagenes que faltan: primero las que se ven, luego las de al lado.
func _ask(seen: Array, near: Array = []) -> void:
	if not _waiting.is_empty(): Assets.cool()
	var paths: Array[String] = []
	for id: int in seen + near: paths.append(CardDB.picture_of(id))
	_waiting.clear()
	for path in paths.slice(0, seen.size()):
		if not Assets.in_memory(path) and Assets.exists(path): _waiting.append(path)
	Assets.warm(paths)


# --- dibujo ------------------------------------------------------------------------------------------

func _draw() -> void:
	draw_texture_rect(Ink.sheet(_sheet), Rect2(0, 0, 800, 600), false)
	var rid := get_canvas_item()
	_sheen("back", BACK)
	Ink.words(rid, "‹  " + str(Texts.text("back")), BACK.get_center(), 10.5, Ink.INK, 0.5, 600, 84)
	Ink.coin(rid, Vector2(622, 22), 7.5)
	Ink.words(rid, Texts.text("credits"), Vector2(778, 22.8), 9.5, Ink.SKY, 1.0)


func _title(value: String) -> void:
	Ink.words(get_canvas_item(), value, Vector2(380, 22.5), 13.5, Color("dff3ff"), 0.5, 700, 340, Ink.GLOW)


## Brillo del boton que esta bajo el puntero.
func _sheen(name: String, rect: Rect2, cut := 6.0) -> void:
	if hovered != name: return
	var points := PackedVector2Array()
	for corner: Array in [[rect.position, Vector2(1, 0), Vector2(0, 1)], [Vector2(rect.end.x, rect.position.y), Vector2(0, 1), Vector2(-1, 0)], [rect.end, Vector2(-1, 0), Vector2(0, -1)], [Vector2(rect.position.x, rect.end.y), Vector2(0, -1), Vector2(1, 0)]]:
		points.append(corner[0] + corner[2] * cut)
		points.append(corner[0] + corner[1] * cut)
	draw_colored_polygon(points, Color(0.55, 0.85, 1.0, 0.16))
	points.append(points[0])
	draw_polyline(points, Color(0.75, 0.95, 1.0, 0.85), 1.2, true)


## Boton grande de comprar: azul; gris si no hay nada que comprar; en rojo mientras se niega.
func _buy_button(rect: Rect2, label: String, usable: bool, refusal: String, size: float) -> void:
	var rid := get_canvas_item()
	if not usable: Ink.part(rid, "buy_off", rect)
	elif _refusal.x > 0.0: Ink.part(rid, "buy_red", Rect2(rect.position + Vector2(_refusal.y, 0), rect.size), Color(1, 1, 1, _refusal.x))
	else: _sheen("buy", rect)
	var at := rect.get_center() + Vector2(_refusal.y, 0.4)
	var room := rect.size.x - 12.0
	Ink.words(rid, label, at, size, Ink.WHITE if usable else Ink.SOFT, 0.5, 700, room, Color.TRANSPARENT, 1.0 - _refusal.x)
	if _refusal.x > 0.0: Ink.words(rid, refusal, at, size, Ink.WHITE, 0.5, 700, room, Color.TRANSPARENT, _refusal.x)


## Una carta plana con su sombra; si su imagen aun no ha llegado, el dorso a media luz.
func _flat(id: int, rect: Rect2, alpha := 1.0) -> void:
	draw_texture_rect(Card._soft(), Rect2(rect.position - Vector2(3.0, 2.0), rect.size + Vector2(9.0, 9.0)), false, Color(0, 0.01, 0.04, 0.75))
	var path := CardDB.picture_of(id)
	if Assets.in_memory(path): draw_texture_rect(Assets.texture(path), rect, false, Color(alpha, alpha, alpha))
	else: draw_texture_rect(Assets.texture(Card.BACK), rect, false, Color(0.3, 0.4, 0.55) * alpha)
