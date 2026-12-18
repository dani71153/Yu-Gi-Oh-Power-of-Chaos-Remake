extends Node2D
## Menu contextual de acciones de carta para raton (no existe en el original). Lo abre el clic
## derecho sobre una carta propia en el duelo de Yugi (normal_duel.gd) cuando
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
const PAD := 12.0
const TOP := 34.0
const BOTTOM := 14.0
const FONT_SIZE := 12

var target: Dictionary = {}
var actions: Array[int] = []
var _frame: Panel = Frame.new()
var _title := Label.new()
var _buttons: Array[Button] = []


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


func is_open() -> bool:
	return visible


## `card_rect`: rectangulo de la carta en el tablero; el menu se coloca encima o debajo.
func open(card: Dictionary, list: Array[int], card_rect: Rect2, game: String) -> void:
	target = card
	actions = list.duplicate()
	var labels: Array = MENU_TEXT.get(Assets.lang, MENU_TEXT["e"])
	_frame.configure(game)
	_title.text = labels[0]
	_title.add_theme_color_override("font_color", _frame.ink())
	var columns := mini(actions.size(), 2)
	var rows := int(ceil(actions.size() / 2.0))
	var width := PAD * 2 + BUTTON.x * columns + GAP * (columns - 1)
	_frame.size = Vector2(width, TOP + rows * (BUTTON.y + GAP) - GAP + BOTTOM)
	_title.position = Vector2(4, 12)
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
		button.position = Vector2(PAD + (BUTTON.x + GAP) * (i % 2), TOP + (BUTTON.y + GAP) * (i / 2))
		button.size = Vector2(width - PAD * 2 if full_row else BUTTON.x, BUTTON.y)
		button.text = labels[actions[i]] if actions[i] < labels.size() else "?"
	var x := clampf(card_rect.get_center().x - _frame.size.x / 2.0, 2.0, 798.0 - _frame.size.x)
	var y := card_rect.position.y - _frame.size.y - 6.0
	if y < 2.0: y = card_rect.end.y + 6.0
	position = Vector2(x, clampf(y, 2.0, 598.0 - _frame.size.y))
	_frame.highlight(null)
	visible = true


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
