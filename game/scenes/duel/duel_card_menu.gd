extends Node2D
## Menu contextual de acciones de carta para raton (no existe en el original). Lo abre el clic
## derecho sobre una carta propia en los duelos de Yugi y Kaiba (normal_duel.gd) cuando
## LauncherSettings.card_context_menu esta activo. Solo es la vista: lista las acciones que el
## motor ya permite (mascara 0xa1340a, en el orden de 0x59df1c) y devuelve la elegida; la escena
## la ejecuta con los mismos clics que el original (derecho alterna, izquierdo ejecuta).
## Reutiliza el marco y los textos del menu tactil de Android (mobile_pointer.gd).

signal chosen(action: int)
signal dismissed

const Frame := preload("res://core/mobile_duel_menu_frame.gd")
const MENU_TEXT: Dictionary = preload("res://core/mobile_pointer.gd").MENU_TEXT
## Coordenadas del tablero (800x600).
const BUTTON := Vector2(96, 30)
const GAP := 4.0
## Margen lateral, inicio de los botones, pie y altura del titulo. El marco de Kaiba es curvo y
## lleva el emblema arriba: necesita mas aire.
const LAYOUT := {"yugi": [12.0, 34.0, 14.0, 12.0], "kaiba": [21.0, 41.0, 18.0, 23.0]}
const FONT_SIZE := 12
## Linea inferior que explica la estrella: la accion que ejecuta el clic izquierdo directo.
const CAPTION := 15.0
const CAPTION_SIZE := 10
const STAR := Vector2(10, 10)
const MARK := Vector2(15, 15)
const CAPTION_TEXT := {
	"s": "clic izquierdo", "e": "left click", "f": "clic gauche",
	"g": "Linksklick", "i": "clic sinistro", "j": "左クリック",
}

var target: Dictionary = {}
var actions: Array[int] = []
var _game := "yugi"
var _frame: Panel = Frame.new()
var _title := Label.new()
var _buttons: Array[Button] = []
var _caption := Label.new()
var _star := Control.new()           # junto a la accion por defecto
var _caption_star := Control.new()   # en la linea inferior


func _init() -> void:
	z_index = 3000   # sobre la presentacion (50); el cursor va en 4000
	visible = false
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 13)
	_title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	_title.add_theme_constant_override("shadow_offset_y", 1)
	_frame.add_child(_title)
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.add_theme_font_size_override("font_size", CAPTION_SIZE)
	_frame.add_child(_caption)
	for star: Control in [_star, _caption_star]:
		star.mouse_filter = Control.MOUSE_FILTER_IGNORE
		star.size = MARK if star == _star else STAR
		star.z_index = 1   # sobre los botones, que se crean despues
		star.draw.connect(_draw_star.bind(star))
		_frame.add_child(star)


## La estrella se dibuja: la fuente por defecto no garantiza el caracter.
func _draw_star(star: Control) -> void:
	var points := PackedVector2Array()
	for i in 10:
		var radius := star.size.x / 2.0 * (1.0 if i % 2 == 0 else 0.45)
		points.append(star.size / 2.0 + Vector2.UP.rotated(i * PI / 5.0) * radius)
	star.draw_colored_polygon(points, Color("#ffd75e"))
	points.append(points[0])
	star.draw_polyline(points, Color("#141213"), 1.0, true)


## Fondo del marco de Kaiba, que es de rejilla: sin el, la mesa asoma entre sus piezas.
func _draw() -> void:
	if _game != "kaiba": return
	var w := _frame.size.x
	var h := _frame.size.y
	draw_colored_polygon(PackedVector2Array([Vector2(6, 16), Vector2(w - 6, 16), Vector2(w - 6, h - 24),
		Vector2(w * 0.86, h - 14), Vector2(w * 0.7, h - 7), Vector2(w * 0.3, h - 7), Vector2(w * 0.14, h - 14), Vector2(6, h - 24)]),
		Frame.COLORS["kaiba"][0])


func is_open() -> bool:
	return visible


## `card_rect`: rectangulo de la carta en el tablero; el menu se coloca encima o debajo.
## `left_click`: accion que ejecutaria el clic izquierdo directo (se marca con la estrella).
func open(card: Dictionary, list: Array[int], card_rect: Rect2, game: String, left_click := 0) -> void:
	target = card
	actions = list.duplicate()
	var labels: Array = MENU_TEXT.get(Assets.lang, MENU_TEXT["e"])
	_game = game
	var layout: Array = LAYOUT.get(game, LAYOUT["yugi"])
	var pad: float = layout[0]
	var top_edge: float = layout[1]
	var bottom_edge: float = layout[2]
	_frame.configure(game)
	_title.text = labels[0]
	_title.add_theme_color_override("font_color", _frame.ink())
	var columns := mini(actions.size(), 2)
	var rows := int(ceil(actions.size() / 2.0))
	# Los textos largos ensanchan todos los botones; el marcado reserva el sitio de la estrella.
	var cell := BUTTON.x
	for action in actions:
		if action >= labels.size(): continue
		var text_size := _title.get_theme_font("font").get_string_size(labels[action], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
		cell = clampf(text_size + 12.0 + (MARK.x + 4.0 if action == left_click else 0.0), cell, 150.0)
	var width := pad * 2 + cell * columns + GAP * (columns - 1)
	_frame.size = Vector2(width, top_edge + rows * (BUTTON.y + GAP) - GAP + bottom_edge)
	var marked := actions.find(left_click)
	_star.visible = marked >= 0
	_caption.visible = marked >= 0
	_caption_star.visible = marked >= 0
	if marked >= 0:
		_caption.text = "= " + str(CAPTION_TEXT.get(Assets.lang, CAPTION_TEXT["e"]))
		_caption.add_theme_color_override("font_color", _frame.ink())
		var text_width := _caption.get_theme_font("font").get_string_size(
				_caption.text, HORIZONTAL_ALIGNMENT_LEFT, -1, CAPTION_SIZE).x
		var left := (width - STAR.x - 4.0 - text_width) / 2.0
		var top := _frame.size.y - bottom_edge - 2.0
		_caption_star.position = Vector2(left, top + (CAPTION - STAR.y) / 2.0)
		_caption.position = Vector2(left + STAR.x + 4.0, top)
		_caption.size = Vector2(text_width, CAPTION)
		_frame.size.y += CAPTION
	_title.position = Vector2(4, layout[3])
	_title.size = Vector2(width - 8, 18)
	while _buttons.size() < actions.size():
		var button := Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		button.add_theme_font_size_override("font_size", FONT_SIZE)
		button.add_theme_color_override("font_color", Color.WHITE)
		button.add_theme_color_override("font_outline_color", Color("#141213"))
		button.add_theme_constant_override("outline_size", 3)
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_frame.add_child(button)
		_buttons.append(button)
	for i in _buttons.size():
		var button := _buttons[i]
		button.visible = i < actions.size()
		if not button.visible: continue
		var full_row := columns == 2 and actions.size() % 2 == 1 and i == actions.size() - 1
		button.position = Vector2(pad + (cell + GAP) * (i % 2), top_edge + (BUTTON.y + GAP) * (i / 2))
		button.size = Vector2(width - pad * 2 if full_row else cell, BUTTON.y)
		button.text = labels[actions[i]] if actions[i] < labels.size() else "?"
		# El texto se centra a la derecha de la estrella.
		var blank := StyleBoxEmpty.new()
		if i == marked: blank.content_margin_left = MARK.x + 4.0
		button.add_theme_stylebox_override("normal", blank)
		if i == marked:
			_star.position = button.position + Vector2(2, (BUTTON.y - MARK.y) / 2.0)
	var x := clampf(card_rect.get_center().x - _frame.size.x / 2.0, 2.0, 798.0 - _frame.size.x)
	var y := card_rect.position.y - _frame.size.y - 6.0
	if y < 2.0: y = card_rect.end.y + 6.0
	position = Vector2(x, clampf(y, 2.0, 598.0 - _frame.size.y))
	_frame.highlight(null)
	visible = true
	queue_redraw()


func close() -> void:
	if not visible: return
	visible = false
	target = {}
	_frame.highlight(null)


func contains(point: Vector2) -> bool:
	return visible and Rect2(position, _frame.size).has_point(point)


func _button_at(point: Vector2) -> int:
	for i in actions.size():
		if Rect2(position + _buttons[i].position, _buttons[i].size).has_point(point):
			return i
	return -1


## Movimiento del puntero (coordenadas del tablero): ilumina la opcion senalada.
func hover(point: Vector2) -> void:
	if not visible: return
	var i := _button_at(point)
	_frame.highlight(_buttons[i] if i >= 0 else null)


## Clic izquierdo: elige la opcion o, fuera de ellas, cierra. Devuelve true si se consumio.
func click(point: Vector2) -> bool:
	if not visible: return false
	var i := _button_at(point)
	if i >= 0:
		var action := actions[i]
		close()
		chosen.emit(action)
	elif not contains(point):
		close()
		dismissed.emit()
	return true
