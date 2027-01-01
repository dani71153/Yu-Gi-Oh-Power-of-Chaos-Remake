extends "res://scenes/deck_editor/deck_editor.gd"
## Constructor de decks para la IA de Kaiba (scenes/rival_cases): el del juego, con todas las cartas de Kaiba
## disponibles y sin tocar la coleccion ni el deck del jugador. La CPU no usa Side Deck: su sitio lo ocupa una placa de
## metal con el nombre, los avisos y los botones. El de Yugi es rival_deck_editor.gd.

const Ink := preload("res://scenes/shop/shop_ink.gd")
const Data := preload("res://scenes/rival_cases/cases_data.gd")
const Texts := preload("res://scenes/rival_cases/cases_texts.gd")
const PANEL := Rect2(262, 396, 414, 98)
const DARK := Color("061225")

var _key := ""
var _initial := {}
var _import_first := false
var _panel := Panel.new()
var _metal := Node2D.new()
var _name := LineEdit.new()
var _keep := Rect2()
var _drop_it := Rect2()
var _pointed := ""
var _note := ""
var _alarm := false


func _init(key: String, deck_name: String, contents: Dictionary, importing := false) -> void:
	super("kaiba")
	_key = key
	_initial = contents
	_import_first = importing
	_name.text = deck_name


func _ready() -> void:
	super()
	_build_panel()
	_persist_edit(_deck)
	if _import_first: _open_file_dialog.call_deferred("import")


func _exit_tree() -> void:
	Ink.release()


# --- datos -------------------------------------------------------------------------------------

func _has_shop() -> bool:
	return false


func _load_deck() -> void:
	for zone: String in ZONES:
		_deck[zone] = [] if zone == "side" else _initial.get(zone, []).duplicate()
		_deck_criteria[zone] = "default"
	_sort_deck()


func _owned(id: int) -> int:
	return _copy_limit(id) if CardDB.is_usable(id, game) else 0


func _collection() -> Dictionary:
	var all := {}
	for card in CardDB.usable_in(game): all[str(int(card["internal_id"]))] = MAX_COPIES
	return all


func _is_seen(_id: int) -> bool:
	return true


func _mark_seen(_id: int) -> void:
	pass


func _rule_ok(id: int, src: int, dest: int) -> bool:
	return dest != 1 and super(id, src, dest)


## Solo se guarda al salir: aqui se actualizan los avisos.
func _persist_edit(deck: Dictionary) -> void:
	deck["side"] = []
	var amiss := Texts.amiss(deck["main"].size())
	_alarm = amiss != ""
	_note = amiss if _alarm else Texts.text("free")
	_metal.queue_redraw()


## Atras guarda, como en el constructor del juego. Incompleto tambien se guarda: queda fuera de juego hasta completarlo.
func _leave() -> void:
	if _modal != null: return
	var deck_name := _name.text.strip_edges()
	if deck_name == "": deck_name = Texts.text("default_name")
	if _key == "": _key = Data.create(deck_name, _deck)
	if not Data.update(_key, deck_name, _deck):
		Audio.play_sfx("kaiba/voice/internal/unable.wav")
		return
	_close()


func _close() -> void:
	Audio.play_sfx("kaiba/voice/internal/return.wav")
	Game.return_to_rival_decks(_key, "kaiba")


# --- placa -------------------------------------------------------------------------------------

func _build_panel() -> void:
	# Debajo de la bolsa y de lo que se arrastra, que se dibujan en el nodo principal.
	_panel.show_behind_parent = true
	_panel.position = PANEL.position
	_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_metal.draw.connect(_draw_panel)
	_panel.add_child(_metal)
	_name.max_length = Data.NAME_MAX
	_name.context_menu_enabled = false
	_name.add_theme_font_override("font", Ink.face(700))
	_name.add_theme_font_size_override("font_size", 14)
	_name.add_theme_color_override("font_color", Ink.WHITE)
	_name.add_theme_color_override("caret_color", Color("7fe3ff"))
	_name.add_theme_color_override("selection_color", Color("1467c8"))
	for state: String in ["normal", "focus"]:
		var box := StyleBoxFlat.new()
		box.bg_color = DARK
		box.border_color = Color("39e0ff") if state == "focus" else Color("2a78c0")
		box.set_border_width_all(1)
		box.set_corner_radius_all(4)
		box.corner_detail = 1
		box.content_margin_left = 9
		box.content_margin_right = 9
		_name.add_theme_stylebox_override(state, box)
	_name.text_submitted.connect(func(_value: String) -> void: _name.release_focus())
	_panel.add_child(_name)
	add_child(_panel)
	# Entre el fondo y la bolsa, como las cartas del mazo.
	move_child(_panel, _deck_layer.get_index() + 1)
	_place_panel()


func _draw_panel() -> void:
	var rid := _metal.get_canvas_item()
	Ink.part(rid, "wallet", Rect2(Vector2.ZERO, _panel.size))
	Ink.words(rid, Texts.text("label"), Vector2(16, 15.5), 9.5, Ink.SKY, 0.0, 700, 240)
	for button: Array in [["save", _keep, "blue"], ["discard", _drop_it, "steel"]]:
		Ink.part(rid, button[2], button[1], Color(1.3, 1.3, 1.3) if _pointed == button[0] else Color.WHITE)
		Ink.words(rid, Texts.text(button[0]), button[1].get_center() + Vector2(0, 0.3), 10.5, Ink.WHITE, 0.5, 700, button[1].size.x - 12)
	var lines := Ink.lines_of(_note, 10.5, _panel.size.x - 34, 2, 600)
	for i in lines.size(): Ink.words(rid, lines[i], Vector2(16, 74.5 + (i - (lines.size() - 1) / 2.0) * 14.0), 10.5, Ink.GOLD if _alarm else Ink.LINE)


## La bolsa desplegada ocupa 100 px mas: la placa se encoge con las filas del mazo.
func _place_panel() -> void:
	var wide := PANEL.size.x + _bag_shift()
	if _panel.size == Vector2(wide, PANEL.size.y) and _keep.size.x > 0.0: return
	_panel.size = Vector2(wide, PANEL.size.y)
	var side := (wide - 40.0) * 0.21
	_name.position = Vector2(14, 27)
	_name.size = Vector2(wide - 40.0 - side * 2.0, 28)
	_keep = Rect2(_name.position.x + _name.size.x + 6, 28, side, 26)
	_drop_it = Rect2(_keep.end.x + 6, 28, side, 26)
	_metal.queue_redraw()


func _button_under(at: Vector2) -> String:
	var spot := at - _panel.position
	return "save" if _keep.has_point(spot) else "discard" if _drop_it.has_point(spot) else ""


func _process(delta: float) -> void:
	super(delta)
	_place_panel()
	var pointed := _button_under(_mouse) if _modal == null and not _dragging else ""
	if pointed == _pointed: return
	_pointed = pointed
	_metal.queue_redraw()


# --- entrada -----------------------------------------------------------------------------------

## Mientras se escribe el nombre, el teclado no mueve el cursor ni las cartas del mazo.
func _key_held(key: Key) -> bool:
	return not _name.has_focus() and super(key)


func _input(event: InputEvent) -> void:
	if _name.has_focus():
		if event is InputEventMouseButton and event.pressed and not _name.get_global_rect().has_point(event.position):
			_name.release_focus()
		elif event is InputEventKey:
			if event.pressed and event.keycode == KEY_ESCAPE:
				_name.release_focus()
				get_viewport().set_input_as_handled()
			return
	super(event)
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT or _modal != null: return
	# La placa se queda los clics que caen en ella: soltar ahi una carta tambien termina el arrastre.
	if not event.pressed and (_dragging or _rect_state != 0):
		_on_mouse_button(event)
		get_viewport().set_input_as_handled()
	elif event.pressed and not _dragging:
		match _button_under(event.position):
			"save": _take_click(_leave)
			"discard": _take_click(_close)


func _take_click(action: Callable) -> void:
	get_viewport().set_input_as_handled()
	action.call()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and _name.has_focus(): return
	super(event)
