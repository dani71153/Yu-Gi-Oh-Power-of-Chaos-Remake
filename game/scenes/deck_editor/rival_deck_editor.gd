extends "res://scenes/deck_editor/deck_editor.gd"
## Constructor de decks para la IA de Yugi (RivalDecks): el del juego, con todas las cartas de
## Yugi disponibles y sin tocar la coleccion ni el deck del jugador. La CPU no usa Side Deck:
## su sitio lo ocupan el nombre, los avisos y los botones.

const LauncherStyle = preload("res://scenes/launcher/launcher_style.gd")
const Texts = preload("res://scenes/launcher/rival_decks_screen.gd")
const PANEL := Rect2(259, 387, 420, 106)
const TEXT := {
	"label": ["Deck del Rival", "Opponent deck", "Gegner-Deck", "Deck adverse", "Deck rivale", "相手のデッキ"],
	"save": ["Guardar", "Save", "Speichern", "Enregistrer", "Salva", "保存"],
	"discard": ["Descartar", "Discard", "Verwerfen", "Abandonner", "Scarta", "破棄"],
	"free": ["Tienes todas las cartas de Yugi. Tu colección no cambia.", "Every Yugi card is available. Your collection does not change.", "Alle Yugi-Karten sind verfügbar. Deine Sammlung bleibt gleich.", "Toutes les cartes de Yugi sont disponibles. Votre collection ne change pas.", "Hai tutte le carte di Yugi. La tua collezione non cambia.", "遊戯の全カードが使えます。あなたのコレクションは変わりません。"],
}

var _key := ""
var _initial := {}
var _import_first := false
var _panel := Panel.new()
var _name := LineEdit.new()
var _save := Button.new()
var _discard := Button.new()
var _warning := Label.new()


func _init(key: String, deck_name: String, contents: Dictionary, importing := false) -> void:
	super("yugi")
	_key = key
	_initial = contents
	_import_first = importing
	_name.text = deck_name


func _ready() -> void:
	super()
	_build_panel()
	_persist_edit(_deck)
	if _import_first: _open_file_dialog.call_deferred("import")


# --- datos -------------------------------------------------------------------------------------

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
	var main: int = deck["main"].size()
	var unused := RivalDecks.unused_cards(deck)
	var notes := PackedStringArray()
	if main < MAIN_MIN: notes.append(Texts.text("missing") % (MAIN_MIN - main) + ".")
	elif main > MAIN_MAX: notes.append(Texts.text("extra") % (main - MAIN_MAX) + ".")
	if not unused.is_empty():
		var names := PackedStringArray()
		for id in unused: names.append(CardDB.name_of(id).strip_edges())
		notes.append(Texts.text("unused") % ", ".join(names))
	_warning.text = _text("free") if notes.is_empty() else " ".join(notes)
	_warning.tooltip_text = _warning.text
	_warning.add_theme_color_override("font_color", Texts.MUTED if notes.is_empty() else Texts.WARNING)


## Atras guarda, como en el constructor del juego. Incompleto tambien se guarda: queda fuera
## de juego hasta completarlo.
func _leave() -> void:
	if _modal != null: return
	var deck_name := _name.text.strip_edges()
	if deck_name == "": deck_name = Texts.text("default_name")
	if _key == "": _key = RivalDecks.create(deck_name, _deck)
	if not RivalDecks.update(_key, deck_name, _deck):
		Audio.play_sfx("yugi/voice/internal/unable.wav")
		return
	_close()


func _close() -> void:
	Audio.play_sfx("yugi/voice/internal/return.wav")
	Game.return_to_rival_decks(_key)


# --- panel -------------------------------------------------------------------------------------

func _text(key: String) -> String:
	var language := Texts.LANGUAGES.find(Assets.lang)
	return TEXT[key][1 if language < 0 else language]


func _style(fill: Color, border: Color, padding := 0.0) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(1)
	box.set_corner_radius_all(6)
	box.content_margin_left = padding
	box.content_margin_right = padding
	return box


func _build_panel() -> void:
	# Debajo de la bolsa y de lo que se arrastra, que se dibujan en el nodo principal.
	_panel.show_behind_parent = true
	_panel.position = PANEL.position
	_panel.size = PANEL.size
	_panel.clip_contents = true
	_panel.add_theme_stylebox_override("panel", _style(Color("150c24"), Color("c9962f")))
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var title := _line(_text("label"), Vector2(12, 6), 10, Texts.MUTED)
	title.size = Vector2(200, 14)
	_name.position = Vector2(12, 23)
	_name.max_length = RivalDecks.NAME_MAX
	_name.context_menu_enabled = false
	_name.add_theme_font_override("font", LauncherStyle.bold_ui_font())
	_name.add_theme_font_size_override("font_size", 13)
	_name.add_theme_color_override("font_color", Texts.INK)
	_name.add_theme_stylebox_override("normal", _style(Color("0c0717"), Texts.LINE, 8))
	_name.add_theme_stylebox_override("focus", _style(Color("0c0717"), Texts.GOLD, 8))
	_name.text_submitted.connect(func(_value: String) -> void: _name.release_focus())
	_panel.add_child(_name)
	_button(_save, _text("save"), true, _leave)
	_button(_discard, _text("discard"), false, func() -> void:
		if _modal == null: _close())
	_line("", Vector2(12, 59), 10, Texts.MUTED, _warning)
	_warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warning.max_lines_visible = 3
	_warning.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_panel)
	# Entre el fondo y la bolsa, como las cartas del mazo.
	move_child(_panel, _deck_layer.get_index() + 1)
	_place_panel()


func _line(value: String, at: Vector2, size: int, color: Color, label := Label.new()) -> Label:
	label.text = value
	label.position = at
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	_panel.add_child(label)
	return label


func _button(button: Button, label: String, primary: bool, action: Callable) -> void:
	button.text = label
	button.focus_mode = Control.FOCUS_NONE
	button.clip_text = true
	button.add_theme_font_override("font", LauncherStyle.bold_ui_font())
	button.add_theme_font_size_override("font_size", 11)
	var ink := Color(0.14, 0.086, 0.04) if primary else Texts.INK
	for state in ["font_color", "font_hover_color", "font_pressed_color"]: button.add_theme_color_override(state, ink)
	var fill := Texts.GOLD if primary else Color("130c22")
	button.add_theme_stylebox_override("normal", _style(fill, Texts.GOLD_LIGHT if primary else Texts.LINE))
	var hover := _style(Texts.GOLD.lightened(0.25) if primary else Color("2a1c44"), Texts.GOLD_LIGHT)
	for state in ["hover", "pressed"]: button.add_theme_stylebox_override(state, hover)
	button.pressed.connect(action)
	_panel.add_child(button)


## La bolsa desplegada ocupa 100 px mas: el panel se encoge con las filas del mazo.
func _place_panel() -> void:
	var width := PANEL.size.x + _bag_shift()
	_panel.size = Vector2(width, PANEL.size.y)
	var side := (width - 36.0) * 0.21
	_name.size = Vector2(width - 36.0 - side * 2.0, 28)
	_save.position = Vector2(_name.position.x + _name.size.x + 6, 23)
	_save.size = Vector2(side, 28)
	_discard.position = Vector2(_save.position.x + side + 6, 23)
	_discard.size = Vector2(side, 28)
	_warning.size = Vector2(width - 24.0, 44)


func _process(delta: float) -> void:
	super(delta)
	_place_panel()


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
	# El panel se queda los clics que caen en el: soltar ahi una carta tambien termina el arrastre.
	if event is InputEventMouseButton and not event.pressed and (_dragging or _rect_state != 0) and _modal == null:
		_on_mouse_button(event)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and _name.has_focus(): return
	super(event)
