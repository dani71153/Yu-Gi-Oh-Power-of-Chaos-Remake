extends Node2D
## Entrada a la tienda de Kaiba desde otra pantalla: su boton con el saldo. La usan el menu principal (title_screen.gd)
## y la construccion de mazo (deck_editor.gd); cada una dice cuando se puede pulsar y que hace al pulsarse.

const Ink := preload("res://scenes/shop/shop_ink.gd")
const Store := preload("res://scenes/shop/shop_store.gd")
const Texts := preload("res://scenes/shop/shop_texts.gd")
## "title": un boton en la placa de abajo a la izquierda. "deck": el saldo y la tienda a los lados de «Atras».
const PLACES := {"title": [Rect2(24, 510, 170, 38)], "deck": [Rect2(6, 554, 51, 30), Rect2(158, 554, 51, 30)]}

var place := "title"
var usable: Callable                     # () -> bool
var open: Callable
var shown := 1.0                         # opacidad que pide la pantalla (la entrada del menu)
var _hovered := false
var _glow := 0.0


## Null si la tienda no esta: la pantalla queda como en el original.
static func make(game: String, where: String, can_use: Callable, action: Callable) -> Node2D:
	if not Store.enabled(game): return null
	var entry: Node2D = new()
	entry.place = where
	entry.usable = can_use
	entry.open = action
	entry.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return entry


func _over(at: Vector2) -> bool:
	return PLACES[place].any(func(box: Rect2) -> bool: return box.has_point(at))


## El centro del boton, para llevar hasta el la manita con el teclado.
func target() -> Vector2:
	return PLACES[place][-1].get_center()


# Los hijos reciben la entrada antes que su pantalla: lo que se pulsa aqui no le llega.
func _unhandled_input(event: InputEvent) -> void:
	var at := Vector2(-1, -1)
	if event is InputEventMouse: at = get_global_transform_with_canvas().affine_inverse() * event.position
	if event is InputEventMouseMotion:
		_hovered = _over(at)
		return
	if not usable.call(): return
	var press: bool = event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and _over(at)
	if not press and not (event.is_action_pressed("ui_accept") and _hovered): return
	get_viewport().set_input_as_handled()
	if event.is_pressed(): open.call()


func _process(delta: float) -> void:
	if PointerGlide.active: _hovered = _over(PointerGlide.hover(get_local_mouse_position()))
	_glow = move_toward(_glow, float(_hovered and usable.call()), delta / 0.12)
	modulate.a = shown
	queue_redraw()


func _draw() -> void:
	var rid := get_canvas_item()
	var tint := Color.WHITE.lerp(Color(1.35, 1.35, 1.35), _glow)
	var boxes: Array = PLACES[place]
	var credits := Store.credits()
	if place == "title":
		var box: Rect2 = boxes[0]
		Ink.part(rid, "entry", box, tint)
		var middle := box.get_center().y + 0.5
		Ink.words(rid, Texts.text("shop"), Vector2(box.position.x + 16, middle), 15.0, Ink.WHITE, 0.0, 700, 74, Ink.GLOW)
		var wide := Ink.words(rid, Ink.number(credits), Vector2(box.end.x - 14, middle), 11.5, Ink.INK, 1.0, 700, 56)
		Ink.coin(rid, Vector2(box.end.x - 22 - wide, middle), 5.5)
		return
	for box: Rect2 in boxes: Ink.part(rid, "entry", box, tint)
	var left: Vector2 = boxes[0].get_center()
	Ink.coin(rid, left - Vector2(0, 5.5), 4.5)
	Ink.words(rid, Ink.number(credits), left + Vector2(0, 5.5), 8.5, Ink.INK, 0.5, 700, 38)
	Ink.words(rid, Texts.text("shop"), boxes[1].get_center() + Vector2(0, 0.5), 10.5, Ink.WHITE, 0.5, 700, 39, Ink.GLOW)
