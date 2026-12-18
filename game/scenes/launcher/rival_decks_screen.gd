extends Node2D
## "Decks del Rival": lista de los decks de la IA de Yugi (RivalDecks), abierta sobre el panel de
## ajustes. Permite ver sus cartas, ponerlos en juego o fuera, retarlos y editar los propios con
## rival_deck_editor.gd.

signal challenge_requested(key: String)

const LauncherStyle = preload("res://scenes/launcher/launcher_style.gd")
const DialogTheme = preload("res://scenes/launcher/dialog_theme.gd")
const BOARD := Vector2(800, 600)
const GOLD := Color(1.0, 0.82, 0.3)
const GOLD_LIGHT := Color(1.0, 0.95, 0.7)
const INK := Color(0.96, 0.93, 0.85)
const MUTED := Color(0.73, 0.67, 0.8)
const WARNING := Color("f2a08c")
const LINE := Color("5a4630")
## Mismo orden que los textos: es, en, de, fr, it, ja.
const LANGUAGES := ["s", "e", "g", "f", "i", "j"]
const FILTERS := ["all", "new", "original", "mine"]
const ROWS := 8
const ROW_PITCH := 50.6
const LIST := Rect2(24, 116, 264, 400)
const CARDS := Rect2(316, 137, 460, 273)
const TEXT := {
	"title": ["Decks del Rival", "Opponent Decks", "Gegner-Decks", "Decks adverses", "Deck rivali", "相手のデッキ"],
	"cards": ["Cartas de Yugi", "Yugi's cards", "Yugis Karten", "Cartes de Yugi", "Carte di Yugi", "遊戯のカード"],
	"show": ["Ver todas", "Show all", "Alle zeigen", "Tout voir", "Mostra tutte", "すべて表示"],
	"hide": ["Ocultar hasta enfrentarlo", "Hide until faced", "Bis zum Duell verbergen", "Cacher avant le duel", "Nascondi fino al duello", "対戦するまで隠す"],
	"all": ["Todos", "All", "Alle", "Tous", "Tutti", "全部"],
	"new": ["Nuevos", "New", "Neu", "Nouveaux", "Nuovi", "新規"],
	"original": ["Originales", "Original", "Original", "Originaux", "Originali", "原作"],
	"mine": ["Tuyos", "Yours", "Deine", "À vous", "Tuoi", "自作"],
	"kind_new": ["Nuevo", "New", "Neu", "Nouveau", "Nuovo", "新規"],
	"kind_original": ["Original", "Original", "Original", "Original", "Originale", "原作"],
	"kind_mine": ["Tuyo", "Yours", "Deins", "À vous", "Tuo", "自作"],
	"missing": ["Faltan %d cartas", "%d cards missing", "%d Karten fehlen", "%d cartes manquantes", "Mancano %d carte", "あと%d枚必要"],
	"extra": ["Sobran %d cartas", "%d cards too many", "%d Karten zu viel", "%d cartes en trop", "%d carte di troppo", "%d枚多すぎます"],
	"on": ["En juego", "In play", "Im Spiel", "En jeu", "In gioco", "使用中"],
	"off": ["Fuera", "Out", "Draußen", "Retiré", "Fuori", "除外"],
	"create": ["Nuevo deck", "New deck", "Neues Deck", "Nouveau deck", "Nuovo deck", "新しいデッキ"],
	"import": ["Importar .ydc", "Import .ydc", ".ydc importieren", "Importer .ydc", "Importa .ydc", ".ydc読み込み"],
	"challenge": ["Retar a este deck", "Duel this deck", "Deck herausfordern", "Défier ce deck", "Sfida questo deck", "このデッキと対戦"],
	"copy_edit": ["Duplicar y editar", "Duplicate and edit", "Kopieren und bearbeiten", "Dupliquer et modifier", "Duplica e modifica", "複製して編集"],
	"edit": ["Editar", "Edit", "Bearbeiten", "Modifier", "Modifica", "編集"],
	"copy": ["Duplicar", "Duplicate", "Kopieren", "Dupliquer", "Duplica", "複製"],
	"delete": ["Borrar", "Delete", "Löschen", "Supprimer", "Elimina", "削除"],
	"delete_ask": ["¿Borrar el deck «%s»?\nNo se puede recuperar.", "Delete the deck “%s”?\nThis cannot be undone.", "Deck „%s“ löschen?\nDas lässt sich nicht rückgängig machen.", "Supprimer le deck « %s » ?\nCette action est définitive.", "Eliminare il deck «%s»?\nNon si può annullare.", "デッキ「%s」を削除しますか？\n元に戻せません。"],
	"cancel": ["Cancelar", "Cancel", "Abbrechen", "Annuler", "Annulla", "キャンセル"],
	"counts": ["%d cartas: %d monstruos, %d magias y %d trampas", "%d cards: %d monsters, %d spells and %d traps", "%d Karten: %d Monster, %d Zauber, %d Fallen", "%d cartes : %d monstres, %d magies et %d pièges", "%d carte: %d mostri, %d magie e %d trappole", "%d枚：モンスター%d、魔法%d、罠%d"],
	"only_total": ["%d cartas", "%d cards", "%d Karten", "%d cartes", "%d carte", "%d枚"],
	"note_hidden": ["Aún no te has enfrentado a este deck. Sus cartas se verán cuando termines un duelo contra él.", "You have not faced this deck yet. Its cards appear after you finish a duel against it.", "Du hast noch nicht gegen dieses Deck gespielt. Seine Karten erscheinen nach einem Duell.", "Vous n’avez pas encore affronté ce deck. Ses cartes apparaîtront après un duel.", "Non hai ancora affrontato questo deck. Le sue carte si vedranno dopo un duello.", "まだ対戦していないデッキです。対戦が終わるとカードが表示されます。"],
	"note_builtin": ["Los decks del juego no se modifican. Duplícalo para hacer tu propia versión.", "Built-in decks cannot be changed. Duplicate it to make your own version.", "Eingebaute Decks sind fest. Kopiere es für deine eigene Version.", "Les decks du jeu ne changent pas. Dupliquez-le pour créer votre version.", "I deck del gioco non si modificano. Duplicalo per farne una tua versione.", "内蔵デッキは変更できません。複製して自分用に編集できます。"],
	"note_mine": ["«Fuera» solo evita que te toque al azar; siempre puedes retarlo.", "“Out” only stops it from coming up at random; you can always challenge it.", "„Draußen“ verhindert nur die Zufallsauswahl; herausfordern geht immer.", "« Retiré » évite seulement le tirage au hasard ; vous pouvez toujours le défier.", "«Fuori» evita solo l'estrazione casuale; puoi sempre sfidarlo.", "「除外」はランダムで選ばれなくなるだけで、いつでも対戦できます。"],
	"note_incomplete": ["Necesita entre 40 y 80 cartas para poder jugarlo.", "It needs 40 to 80 cards before it can be played.", "Spielbar erst mit 40 bis 80 Karten.", "Il faut de 40 à 80 cartes pour y jouer.", "Servono da 40 a 80 carte per giocarlo.", "使用するには40～80枚必要です。"],
	"unused": ["Yugi no sabe usar: %s", "Yugi cannot use: %s", "Yugi kann nicht nutzen: %s", "Yugi ne sait pas utiliser : %s", "Yugi non sa usare: %s", "遊戯が使えないカード：%s"],
	"empty": ["Aún no has hecho ningún deck.", "You have not made any decks yet.", "Du hast noch keine Decks.", "Vous n’avez encore créé aucun deck.", "Non hai ancora creato deck.", "自作デッキはまだありません。"],
	"default_name": ["Mi deck", "My deck", "Mein Deck", "Mon deck", "Il mio deck", "マイデッキ"],
	"copy_name": ["%s (copia)", "%s (copy)", "%s (Kopie)", "%s (copie)", "%s (copia)", "%sのコピー"],
	"level_": ["Yugi normal %d", "Yugi normal %d", "Yugi normal %d", "Yugi normal %d", "Yugi normale %d", "遊戯 ノーマル%d"],
	"level_j": ["Yugi fácil %d", "Yugi easy %d", "Yugi leicht %d", "Yugi facile %d", "Yugi facile %d", "遊戯 イージー%d"],
	"level_k": ["Yugi difícil %d", "Yugi hard %d", "Yugi schwer %d", "Yugi difficile %d", "Yugi difficile %d", "遊戯 ハード%d"],
	"magos": ["Magos", "Spellcasters", "Hexer", "Magiciens", "Incantatori", "魔法使い"],
	"dragones": ["Dragones", "Dragons", "Drachen", "Dragons", "Draghi", "ドラゴン"],
	"demonios": ["Demonios", "Fiends", "Unterweltler", "Démons", "Demoni", "悪魔"],
	"guerreros": ["Guerreros", "Warriors", "Krieger", "Guerriers", "Guerrieri", "戦士"],
	"mar": ["Mar", "Sea", "Meer", "Mer", "Mare", "海"],
	"bosque": ["Bosque", "Forest", "Wald", "Forêt", "Foresta", "森"],
	"exodia": ["Exodia", "Exodia", "Exodia", "Exodia", "Exodia", "エクゾディア"],
	"quemadura": ["Quemadura", "Burn", "Verbrennung", "Brûlure", "Danno diretto", "バーン"],
}
const BUTTONS := {
	"close": Rect2(745, 22, 31, 31), "show": Rect2(478, 24, 88, 28), "hide": Rect2(572, 24, 160, 28),
	"all": Rect2(24, 80, 60, 26), "new": Rect2(88, 80, 62, 26), "original": Rect2(154, 80, 74, 26), "mine": Rect2(232, 80, 56, 26),
	"create": Rect2(24, 537, 129, 35), "import": Rect2(159, 537, 129, 35),
}
## Botones del deck elegido, segun sea del juego o del jugador.
const DECK_BUTTONS := {
	false: {"challenge": Rect2(316, 537, 220, 35), "copy_edit": Rect2(542, 537, 234, 35)},
	true: {"challenge": Rect2(316, 537, 167, 35), "edit": Rect2(489, 537, 87, 35), "copy": Rect2(582, 537, 94, 35), "delete": Rect2(682, 537, 94, 35)},
}

## Deck que se enseña al abrir; lo fija rival_deck_editor.gd al volver.
var selected := ""
var _filter := "all"
var _keys: Array[String] = []
var _info := {}               # clave -> {deck, star, counts, unused}
var _scroll := 0
var _hover := ""
var _focus := ""              # boton con foco de teclado; "" = la lista
var _keyboard := false
var _hover_card := -1
var _pointer := Vector2.INF
var _backdrop := ColorRect.new()
var _stage := Node2D.new()
var _canvas := Node2D.new()
var _title := Label.new()
var _delete := ConfirmationDialog.new()
var _font := ThemeDB.fallback_font


func _ready() -> void:
	z_index = 5
	_backdrop.color = Color(0.02, 0.012, 0.04)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)
	add_child(_stage)
	_stage.add_child(_canvas)
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_canvas.draw.connect(_draw_screen)
	_title.position = Vector2(24, 16)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_theme_font_override("font", LauncherStyle.title_font())
	_title.add_theme_font_size_override("font_size", 26)
	_title.material = LauncherStyle.gold_text_material(LauncherStyle.title_font(), 26)
	_title.text = text("title")
	_stage.add_child(_title)
	DialogTheme.apply(_delete, true)
	_delete.confirmed.connect(_confirm_delete)
	add_child(_delete)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_refresh()
	if selected not in _keys: selected = _keys[0] if not _keys.is_empty() else ""
	_show_selected()


static func text(key: String) -> String:
	var language := LANGUAGES.find(Assets.lang)
	return TEXT[key][1 if language < 0 else language]


static func name_of(key: String) -> String:
	if RivalDecks.is_mine(key): return RivalDecks.deck_name(key)
	if RivalDecks.is_new(key): return text(key.trim_prefix(RivalDeckChoice.YUGI_PREFIX))
	var suffix := key.get_file().get_basename().trim_prefix("cpu")
	if suffix[0] in ["j", "k"]: return text("level_" + suffix[0]) % suffix.length()
	return text("level_") % int(suffix)


func _layout() -> void:
	var screen := get_viewport_rect().size
	_backdrop.size = screen
	var factor := minf(screen.x / BOARD.x, screen.y / BOARD.y)
	_stage.scale = Vector2(factor, factor)
	_stage.position = (screen - BOARD * factor) / 2.0


func _group(filter: String) -> Array[String]:
	match filter:
		"new": return RivalDecks.news()
		"original": return RivalDecks.originals()
		"mine": return RivalDecks.mine()
	return RivalDecks.all()


func _refresh() -> void:
	_keys = _group(_filter)
	for key in RivalDecks.all():
		var deck := RivalDecks.deck(key)
		_info[key] = {"deck": deck, "star": RivalDecks.star(deck), "counts": RivalDecks.counts(deck), "unused": RivalDecks.unused_cards(deck)}
	_scroll = clampi(_scroll, 0, maxi(0, _keys.size() - ROWS))
	_canvas.queue_redraw()


func _show_selected() -> void:
	var at := _keys.find(selected)
	if at >= 0: _scroll = clampi(_scroll, maxi(0, at - ROWS + 1), at)
	_hover_card = -1
	_canvas.queue_redraw()


# --- geometria ---------------------------------------------------------------------------------

func _row_rect(row: int) -> Rect2:
	return Rect2(LIST.position.x, LIST.position.y + row * ROW_PITCH, LIST.size.x, 45)


func _toggle_rect(row: int) -> Rect2:
	var line := _row_rect(row)
	return Rect2(line.end.x - 77, line.position.y + 12, 68, 21)


func _buttons() -> Dictionary:
	var out := BUTTONS.duplicate()
	if selected != "": out.merge(DECK_BUTTONS[RivalDecks.is_mine(selected)])
	return out


func _enabled_button(key: String) -> bool:
	match key:
		"challenge": return RivalDecks.valid(selected)
		"copy_edit", "copy": return not RivalDecks.hidden(selected)
	return true


## [columnas, tamaño de la carta, paso] de la cuadricula: 4 filas con 40 cartas y 6 con mas.
func _grid(count: int) -> Array:
	var columns := 10 if count <= 40 else (14 if count <= 84 else 16)
	var rows := 4 if count <= 40 else 6
	var pitch := Vector2(CARDS.size.x / columns, CARDS.size.y / rows)
	var height := minf(pitch.y - 4.0, (pitch.x - 2.0) * 1.45)
	return [columns, Vector2(height / 1.45, height), pitch]


func _shown_cards() -> Array:
	if selected == "": return []
	var deck: Dictionary = _info[selected]["deck"]
	return deck.get("main", []) + deck.get("fusion", [])


func _card_rect(index: int, grid: Array) -> Rect2:
	return Rect2(CARDS.position + Vector2(index % int(grid[0]), index / int(grid[0])) * grid[2], grid[1])


func _hit(at: Vector2) -> String:
	var buttons := _buttons()
	for key: String in buttons:
		if buttons[key].has_point(at): return key
	for row in mini(ROWS, _keys.size() - _scroll):
		if _toggle_rect(row).has_point(at): return "toggle%d" % row
		if _row_rect(row).has_point(at): return "row%d" % row
	return ""


func _card_at(at: Vector2) -> int:
	if selected == "" or RivalDecks.hidden(selected): return -1
	var cards := _shown_cards()
	var grid := _grid(cards.size())
	for i in cards.size():
		if _card_rect(i, grid).has_point(at): return i
	return -1


# --- acciones ----------------------------------------------------------------------------------

func _press(key: String) -> void:
	if not _enabled_button(key): return
	if key.begins_with("toggle"):
		_toggle(_keys[_scroll + int(key.trim_prefix("toggle"))])
		return
	if key.begins_with("row"):
		selected = _keys[_scroll + int(key.trim_prefix("row"))]
		_show_selected()
		return
	match key:
		"close":
			queue_free()
		"show", "hide":
			LauncherSettings.rival_hidden = key == "hide"
			LauncherSettings.save_preferences()
		"all", "new", "original", "mine":
			_filter = key
			_scroll = 0
			_refresh()
			if selected not in _keys: selected = _keys[0] if not _keys.is_empty() else ""
			_show_selected()
		"create", "import":
			_open_editor("", text("default_name"), {}, key == "import")
		"challenge":
			challenge_requested.emit(selected)
		"edit":
			_open_editor(selected, name_of(selected), _info[selected]["deck"])
		"copy", "copy_edit":
			_open_editor("", text("copy_name") % name_of(selected), _info[selected]["deck"])
		"delete":
			_delete.title = text("delete")
			_delete.dialog_text = text("delete_ask") % name_of(selected)
			_delete.ok_button_text = text("delete")
			_delete.cancel_button_text = text("cancel")
			_delete.popup_centered()
			_delete.get_cancel_button().grab_focus()
	_canvas.queue_redraw()


func _toggle(key: String) -> void:
	if not RivalDecks.valid(key): return
	RivalDecks.set_enabled(key, key not in RivalDecks.enabled())
	_canvas.queue_redraw()


func _confirm_delete() -> void:
	var at := _keys.find(selected)
	RivalDecks.remove(selected)
	_refresh()
	selected = _keys[mini(at, _keys.size() - 1)] if not _keys.is_empty() else ""
	_show_selected()


## El deck nuevo no existe hasta que se guarda en el editor.
func _open_editor(key: String, deck_name: String, contents: Dictionary, importing := false) -> void:
	Game.open_rival_deck_editor(key, deck_name.left(RivalDecks.NAME_MAX), contents, importing)


# --- entrada -----------------------------------------------------------------------------------

## Todo lo que ocurre mientras esta abierta es suyo: ni el panel ni el selector lo reciben.
func _input(event: InputEvent) -> void:
	if _delete.visible or is_queued_for_deletion(): return
	if event is InputEventMouse:
		_pointer = _stage.get_global_transform_with_canvas().affine_inverse() * event.position
		_keyboard = false
		_hover = _hit(_pointer)
		_hover_card = _card_at(_pointer)
		if event is InputEventMouseButton and event.pressed:
			match event.button_index:
				MOUSE_BUTTON_WHEEL_UP: _scroll_by(-1)
				MOUSE_BUTTON_WHEEL_DOWN: _scroll_by(1)
				MOUSE_BUTTON_LEFT:
					if _hover != "": _press(_hover)
		_canvas.queue_redraw()
	elif event.is_action_pressed("ui_cancel"):
		queue_free()
	elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("ui_down", true):
		_keyboard = true
		_focus = ""
		var step := 1 if event.is_action_pressed("ui_down", true) else -1
		if not _keys.is_empty():
			selected = _keys[clampi(_keys.find(selected) + step, 0, _keys.size() - 1)]
			_show_selected()
	elif event.is_action_pressed("ui_left", true) or event.is_action_pressed("ui_right", true):
		_keyboard = true
		var order: Array = [""] + _buttons().keys().filter(_enabled_button)
		_focus = order[wrapi(order.find(_focus) + (1 if event.is_action_pressed("ui_right", true) else -1), 0, order.size())]
		_canvas.queue_redraw()
	elif event.is_action_pressed("ui_accept"):
		# En la lista, Enter lo pone en juego o lo quita.
		if _focus != "": _press(_focus)
		elif selected != "": _toggle(selected)
	if is_inside_tree(): get_viewport().set_input_as_handled()


func _scroll_by(step: int) -> void:
	_scroll = clampi(_scroll + step, 0, maxi(0, _keys.size() - ROWS))
	_hover = _hit(_pointer)


# --- dibujo ------------------------------------------------------------------------------------

func _hot(key: String) -> bool:
	return _hover == key or (_keyboard and _focus == key)


func _label(value: String, left_mid: Vector2, size: int, color: Color, bold := false, max_width := -1.0) -> void:
	var font := LauncherStyle.bold_ui_font() if bold else _font
	var at := left_mid + Vector2(0, (font.get_ascent(size) - font.get_descent(size)) / 2.0)
	if max_width > 0.0 and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_width:
		while value.length() > 1 and font.get_string_size(value + "…", HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > max_width:
			value = value.left(-1)
		value += "…"
	_canvas.draw_string(font, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _box(rect: Rect2, fill: Color, border: Color, radius := 6, width := 1) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	_canvas.draw_style_box(style, rect)


func _button(key: String, rect: Rect2, label: String, active := false) -> void:
	var hot := _hot(key)
	var usable := _enabled_button(key)
	var fill := Color("2a1c44") if hot else Color("130c22")
	var border := GOLD if active or hot else LINE
	var ink := GOLD if active else INK
	if not usable:
		fill = Color("0f0a1a")
		border = Color("3a3040")
		ink = Color("6f6480")
	elif key == "challenge":
		fill = GOLD.lightened(0.25) if hot else GOLD
		border = GOLD_LIGHT
		ink = Color(0.14, 0.086, 0.04)
	elif key == "delete":
		fill = Color("5a151c") if hot else Color("3a0d12")
		border = Color("a8423a")
	_box(rect, fill, border, 6, 2 if _keyboard and _focus == key else 1)
	var font := LauncherStyle.bold_ui_font()
	var size := 12
	while size > 8 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > rect.size.x - 8.0: size -= 1
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_label(label, rect.get_center() - Vector2(width / 2.0, 0), size, ink, true)


func _draw_screen() -> void:
	_canvas.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(BOARD.x, 0), BOARD, Vector2(0, BOARD.y)]),
		PackedColorArray([Color("1a1029"), Color("1a1029"), Color("0a0613"), Color("0a0613")]))
	_canvas.draw_rect(Rect2(24, 66, 752, 1), Color("c9962f88"))
	var cards_width := _font.get_string_size(text("cards"), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	_label(text("cards"), Vector2(470 - cards_width, 38), 11, MUTED)
	_button("show", BUTTONS["show"], text("show"), not LauncherSettings.rival_hidden)
	_button("hide", BUTTONS["hide"], text("hide"), LauncherSettings.rival_hidden)
	var close: Vector2 = BUTTONS["close"].get_center()
	_canvas.draw_circle(close, 15.5, Color("2a1c44") if _hot("close") else Color("130c22"), true, -1.0, true)
	_canvas.draw_arc(close, 15.0, 0, TAU, 48, GOLD, 1.4, true)
	for side: float in [-1.0, 1.0]:
		_canvas.draw_line(close + Vector2(-5, -5 * side), close + Vector2(5, 5 * side), GOLD, 1.8, true)
	for filter: String in FILTERS:
		_button(filter, BUTTONS[filter], "%s %d" % [text(filter), _group(filter).size()], _filter == filter)
	for key in ["create", "import"]: _button(key, BUTTONS[key], text(key))
	_draw_list()
	if selected != "": _draw_deck()


func _draw_list() -> void:
	if _keys.is_empty():
		_label(text("empty"), LIST.position + Vector2(8, 22), 12, MUTED)
		return
	var enabled := RivalDecks.enabled()
	for row in mini(ROWS, _keys.size() - _scroll):
		var key := _keys[_scroll + row]
		var line := _row_rect(row)
		var current := key == selected
		_box(line, Color("33214f") if current else (Color("1f1433") if _hot("row%d" % row) else Color("130c22")),
			GOLD if current else Color("3a2c4e"), 5, 2 if current and _keyboard and _focus == "" else 1)
		var star := -1 if RivalDecks.hidden(key) else int(_info[key]["star"])
		_draw_card(star, Rect2(line.position + Vector2(7, 4), Vector2(25.5, 37)))
		_label(name_of(key), line.position + Vector2(42, 15), 12, INK, true, 136)
		var total: int = _info[key]["deck"].get("main", []).size()
		var usable := total >= RivalDecks.MAIN_MIN and total <= RivalDecks.MAIN_MAX
		var detail := text("kind_mine" if RivalDecks.is_mine(key) else ("kind_new" if RivalDecks.is_new(key) else "kind_original"))
		if total < RivalDecks.MAIN_MIN: detail = text("missing") % (RivalDecks.MAIN_MIN - total)
		elif total > RivalDecks.MAIN_MAX: detail = text("extra") % (total - RivalDecks.MAIN_MAX)
		_label(detail, line.position + Vector2(42, 31), 10, MUTED if usable else WARNING, false, 136)
		var on := key in enabled
		var pill := _toggle_rect(row)
		var pill_hot := usable and _hover == "toggle%d" % row
		_box(pill, Color("2e4a22") if on else Color("231a33"), GOLD if pill_hot else (Color("2e4a22") if on else Color("3a2c4e")), 10)
		var state := text("on" if on else "off")
		var width := LauncherStyle.bold_ui_font().get_string_size(state, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		_label(state, pill.get_center() - Vector2(width / 2.0, 0), 10, Color("d6f2b8") if on else (MUTED if usable else Color("6f6480")), true)
	if _keys.size() > ROWS:
		var track := Rect2(LIST.end.x + 5, LIST.position.y, 4, LIST.size.y)
		_box(track, Color("2a1e40"), Color("2a1e40"), 2)
		var size := track.size.y * ROWS / _keys.size()
		_box(Rect2(track.position + Vector2(0, (track.size.y - size) * _scroll / (_keys.size() - ROWS)), Vector2(4, size)), GOLD, GOLD, 2)


func _draw_card(id: int, rect: Rect2) -> void:
	var texture: Texture2D = CardDB.card_texture(id) if id >= 0 else Assets.texture("common/card/card_ura.png")
	if texture != null: _canvas.draw_texture_rect(texture, rect, false)


func _draw_deck() -> void:
	var info: Dictionary = _info[selected]
	var hidden := RivalDecks.hidden(selected)
	var mine := RivalDecks.is_mine(selected)
	var total: int = info["deck"].get("main", []).size()
	_label(name_of(selected), Vector2(316, 90), 19, INK, true, 460)
	_label(text("only_total") % total if hidden else text("counts") % ([total] + info["counts"]), Vector2(316, 113), 11, MUTED)
	var cards := _shown_cards()
	var grid := _grid(cards.size())
	for i in cards.size():
		_draw_card(-1 if hidden else int(cards[i]), _card_rect(i, grid))
	if _hover_card >= 0 and _hover_card < cards.size():
		_canvas.draw_rect(_card_rect(_hover_card, grid).grow(1), GOLD, false, 2)
		_draw_card_info(CardDB.by_id(int(cards[_hover_card])))
	else:
		_draw_notes(info, hidden, mine)
	var buttons: Dictionary = DECK_BUTTONS[mine]
	for key: String in buttons: _button(key, buttons[key], text(key))


func _draw_notes(info: Dictionary, hidden: bool, mine: bool) -> void:
	var note := "note_hidden" if hidden else ("note_builtin" if not mine else ("note_mine" if RivalDecks.valid(selected) else "note_incomplete"))
	var y := 420.0
	y += _paragraph(text(note), y, 11, MUTED, 2) + 5.0
	if not hidden and not info["unused"].is_empty():
		var names := PackedStringArray()
		for id: int in info["unused"]: names.append(CardDB.name_of(id).strip_edges())
		_paragraph(text("unused") % ", ".join(names), y, 11, WARNING, 3)


func _paragraph(value: String, y: float, size: int, color: Color, lines: int) -> float:
	_canvas.draw_multiline_string(_font, Vector2(CARDS.position.x, y + _font.get_ascent(size)), value,
		HORIZONTAL_ALIGNMENT_LEFT, CARDS.size.x, size, lines, color)
	return minf(_font.get_multiline_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, CARDS.size.x, size).y, _font.get_height(size) * lines)


func _draw_card_info(card: Dictionary) -> void:
	if card.is_empty(): return
	var head := CardDB.text(card, "names").strip_edges()
	if str(card["category"]) == "monster": head += "   ATK %d / DEF %d" % [int(card["atk"]), int(card["defense"])]
	_label(head, Vector2(316, 428), 13, GOLD, true, 460)
	_paragraph(CardDB.text(card, "descriptions").strip_edges(), 441, 10, INK, 6)
