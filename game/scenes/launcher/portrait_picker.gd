extends Node2D
## Elige el retrato del jugador en los LP del panel moderno (duel_panel_art.gd): la ilustracion de
## una carta destacada, la de cualquier otra o una imagen propia. Se abre sobre los ajustes.

const LauncherStyle = preload("res://scenes/launcher/launcher_style.gd")
const Art = preload("res://scenes/duel/duel_panel_art.gd")
const BOARD := Vector2(800, 600)
const FEATURED := [2034, 1901, 2000, 81, 21, 40, 1, 427, 37, 38, 5, 6]
const GRID := Rect2(316, 96, 460, 400)
const CLOSE := Rect2(745, 22, 31, 31)
const SEARCH := Rect2(316, 96, 460, 28)
const BUTTONS := {"browse": Rect2(316, 537, 226, 35), "own": Rect2(550, 537, 226, 35)}
const TEXT := {
	"title": ["Tu retrato", "Your portrait", "Dein Porträt", "Votre portrait", "Il tuo ritratto", "自分のアイコン"],
	"preview": ["Así se verá en el duelo", "How it looks in a duel", "So sieht es im Duell aus", "Aperçu en duel", "Come appare in duello", "デュエルでの表示"],
	"browse": ["Buscar otra carta", "Find another card", "Andere Karte suchen", "Chercher une carte", "Cerca un'altra carta", "他のカードを探す"],
	"featured": ["Ver las destacadas", "Show featured cards", "Vorschläge zeigen", "Voir la sélection", "Mostra le consigliate", "おすすめに戻る"],
	"own": ["Usar una imagen mía", "Use my own image", "Eigenes Bild nutzen", "Utiliser mon image", "Usa una mia immagine", "自分の画像を使う"],
	"own_name": ["Tu imagen", "Your image", "Dein Bild", "Votre image", "La tua immagine", "自分の画像"],
	"search": ["Escribe el nombre de una carta", "Type a card name", "Kartennamen eingeben", "Tapez le nom d’une carte", "Scrivi il nome di una carta", "カード名を入力"],
	"none": ["Ninguna carta se llama así.", "No card has that name.", "Keine Karte heißt so.", "Aucune carte de ce nom.", "Nessuna carta con questo nome.", "該当するカードがありません。"],
	"bad": ["No se pudo abrir esa imagen.", "That image could not be opened.", "Dieses Bild ließ sich nicht öffnen.", "Impossible d’ouvrir cette image.", "Impossibile aprire l'immagine.", "画像を開けませんでした。"],
}

var _browsing := false
var _query := ""
var _found: Array[int] = []
var _scroll := 0                 # filas
var _focus := 0                  # retrato con el foco del teclado
var _hover := ""
var _notice := ""
var _backdrop := ColorRect.new()
var _stage := Node2D.new()
var _canvas := Node2D.new()
var _title := Label.new()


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
	get_viewport().size_changed.connect(_layout)
	_layout()
	_search()
	var at := _found.find(int(LauncherSettings.player_portrait))
	if LauncherSettings.player_portrait != "own" and at >= 0: _focus = at


func _exit_tree() -> void:
	Art.release()


static func text(key: String) -> String:
	var language := Art.LANGUAGES.find(Assets.lang)
	return TEXT[key][1 if language < 0 else language]


func _layout() -> void:
	var screen := get_viewport_rect().size
	_backdrop.size = screen
	var factor := minf(screen.x / BOARD.x, screen.y / BOARD.y)
	_stage.scale = Vector2(factor, factor)
	_stage.position = (screen - BOARD * factor) / 2.0


## Cartas que se enseñan: las destacadas, o las que contienen lo escrito en cualquier idioma.
func _search() -> void:
	_found.clear()
	_scroll = 0
	_focus = 0
	if not _browsing:
		for id: int in FEATURED:
			if _has_art(CardDB.by_id(id)): _found.append(id)
	else:
		var query := _query.to_lower()
		for card: Dictionary in CardDB.cards:
			if not _has_art(card): continue
			if query != "" and not (card["names"] as Dictionary).values().any(func(name: Variant) -> bool: return query in str(name).to_lower()): continue
			_found.append(int(card["internal_id"]))
		_found.sort_custom(func(a: int, b: int) -> bool:
			return CardDB.name_of(a).strip_edges().naturalnocasecmp_to(CardDB.name_of(b).strip_edges()) < 0)
	_canvas.queue_redraw()


static func _has_art(card: Dictionary) -> bool:
	return not card.is_empty() and card.get("image") != null and Assets.exists("common/card/" + str(card["image"]))


# --- geometria ---------------------------------------------------------------------------------

func _columns() -> int:
	return 7 if _browsing else 4


func _rows() -> int:
	return 5 if _browsing else 3


func _cell(index: int) -> Rect2:
	var pitch := 64.8 if _browsing else 115.3
	var top := GRID.position + Vector2(0, 40 if _browsing else 0)
	return Rect2(top + Vector2(index % _columns(), index / _columns()) * pitch, Vector2(pitch - 8.0, pitch - 8.0))


func _last_scroll() -> int:
	return maxi(0, ceili(float(_found.size()) / _columns()) - _rows())


func _hit(at: Vector2) -> String:
	if CLOSE.has_point(at): return "close"
	for key: String in BUTTONS:
		if BUTTONS[key].has_point(at): return key
	for i in _columns() * _rows():
		if _scroll * _columns() + i < _found.size() and _cell(i).has_point(at): return "cell%d" % (_scroll * _columns() + i)
	return ""


# --- acciones ----------------------------------------------------------------------------------

func _press(key: String) -> void:
	_notice = ""
	match key:
		"":
			return
		"close":
			queue_free()
		"browse":
			_browsing = not _browsing
			_query = ""
			_search()
		"own":
			_choose_image()
		_:
			_focus = int(key.trim_prefix("cell"))
			_select(str(_found[_focus]))
	_canvas.queue_redraw()


func _select(key: String) -> void:
	LauncherSettings.player_portrait = key
	LauncherSettings.save_preferences()


func _choose_image() -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE): return
	DisplayServer.file_dialog_show(text("own"), OS.get_system_dir(OS.SYSTEM_DIR_PICTURES), "", false,
		DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, ["*.png, *.jpg, *.jpeg, *.webp, *.bmp;" + text("own_name")],
		func(accepted: bool, files: PackedStringArray, _filter: int) -> void:
			if accepted and not files.is_empty(): use_image.call_deferred(files[0]))


func use_image(file: String) -> void:
	if Art.save_own_portrait(file): _select("own")
	else: _notice = text("bad")
	_canvas.queue_redraw()


func _move_focus(step: int) -> void:
	if _found.is_empty(): return
	_focus = clampi(_focus + step, 0, _found.size() - 1)
	var row := _focus / _columns()
	_scroll = clampi(_scroll, row - _rows() + 1, row)
	_canvas.queue_redraw()


# --- entrada -----------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if is_queued_for_deletion(): return
	if event is InputEventMouse:
		_hover = _hit(_stage.get_global_transform_with_canvas().affine_inverse() * event.position)
		if event is InputEventMouseButton and event.pressed:
			match event.button_index:
				MOUSE_BUTTON_WHEEL_UP: _scroll = maxi(0, _scroll - 1)
				MOUSE_BUTTON_WHEEL_DOWN: _scroll = mini(_last_scroll(), _scroll + 1)
				MOUSE_BUTTON_LEFT: _press(_hover)
		_canvas.queue_redraw()
	elif event.is_action_pressed("ui_cancel"):
		if _browsing: _press("browse")
		else: queue_free()
	elif event.is_action_pressed("ui_left", true): _move_focus(-1)
	elif event.is_action_pressed("ui_right", true): _move_focus(1)
	elif event.is_action_pressed("ui_up", true): _move_focus(-_columns())
	elif event.is_action_pressed("ui_down", true): _move_focus(_columns())
	elif event is InputEventKey and event.pressed:
		if event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			if not _found.is_empty(): _press("cell%d" % _focus)
		elif _browsing and event.keycode == KEY_BACKSPACE:
			_query = _query.left(-1)
			_search()
		elif event.unicode >= 32 and not (event.ctrl_pressed and not event.alt_pressed):
			# Escribir en las destacadas abre la busqueda.
			_browsing = true
			_query = (_query + char(event.unicode)).left(40)
			_search()
	if is_inside_tree(): get_viewport().set_input_as_handled()


# --- dibujo ------------------------------------------------------------------------------------

func _button(key: String, value: String, usable := true) -> void:
	var hot := _hover == key and usable
	Art.box(_canvas, BUTTONS[key], Color("2a1c44") if hot else Color("130c22"), Color("ffd14d") if hot else (Art.GOLD if usable else Color("3a3040")))
	Art.label(_canvas, value, BUTTONS[key].get_center(), 13, Art.INK if usable else Color("6f6480"), 0.5, BUTTONS[key].size.x - 10, 9)


func _draw_screen() -> void:
	_canvas.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(BOARD.x, 0), BOARD, Vector2(0, BOARD.y)]),
		PackedColorArray([Color("1a1029"), Color("1a1029"), Color("0a0613"), Color("0a0613")]))
	_canvas.draw_rect(Rect2(24, 66, 752, 1), Color("c9962f88"))
	var close := CLOSE.get_center()
	_canvas.draw_circle(close, 15.5, Color("2a1c44") if _hover == "close" else Color("130c22"), true, -1.0, true)
	_canvas.draw_arc(close, 15.0, 0, TAU, 48, Art.YELLOW, 1.4, true)
	for side: float in [-1.0, 1.0]:
		_canvas.draw_line(close + Vector2(-5, -5 * side), close + Vector2(5, 5 * side), Art.YELLOW, 1.8, true)
	Art.label(_canvas, text("preview"), Vector2(40, 108), 13, Art.YELLOW, 0.0, 240, 9)
	Art.life_box(_canvas, Vector2(40, 124), 1, 8000, true)
	Art.life_box(_canvas, Vector2(40, 186), 0, 7600, true)
	var own := LauncherSettings.player_portrait == "own"
	var portrait := Art.portrait(LauncherSettings.player_portrait)
	Art.portrait_frame(_canvas, Rect2(40, 262, 216, 216), portrait, "?", Art.GOLD, 2)
	Art.label(_canvas, text("own_name") if own else CardDB.name_of(int(LauncherSettings.player_portrait)).strip_edges(),
		Vector2(148, 497), 14, Art.INK, 0.5, 240, 9)
	if _browsing: _draw_search()
	# Cada ilustracion se recorta al enseñarla por primera vez: unas pocas por fotograma.
	var budget := 4
	for i in _columns() * _rows():
		var index := _scroll * _columns() + i
		if index >= _found.size(): break
		var key := str(_found[index])
		var rect := _cell(i)
		if not Art.has_portrait(key):
			if budget == 0:
				_canvas.draw_rect(rect, Color("1c1230"))
				_canvas.queue_redraw.call_deferred()
				continue
			budget -= 1
		var chosen := not own and key == LauncherSettings.player_portrait
		var hot := _hover == "cell%d" % index or _focus == index
		Art.portrait_frame(_canvas, rect, Art.portrait(key), "?", Art.YELLOW if chosen else (Art.INK if hot else Art.LINE), 3 if chosen else (2 if hot else 1))
	if _browsing and _last_scroll() > 0:
		var track := Rect2(GRID.end.x - 3, GRID.position.y + 40, 4, 64.8 * 5 - 8)
		Art.box(_canvas, track, Color("2a1e40"), Color.TRANSPARENT, 2, 0)
		var size := track.size.y * _rows() / (_last_scroll() + _rows())
		Art.box(_canvas, Rect2(track.position + Vector2(0, (track.size.y - size) * _scroll / _last_scroll()), Vector2(4, size)), Art.GOLD, Color.TRANSPARENT, 2, 0)
	var caption := _notice
	var index := int(_hover.trim_prefix("cell")) if _hover.begins_with("cell") else _focus
	if caption == "" and index < _found.size(): caption = CardDB.name_of(_found[index]).strip_edges()
	Art.label(_canvas, caption, Vector2(316, 514), 15, Color("f2a08c") if _notice != "" else Art.YELLOW, 0.0, 460, 10)
	_button("browse", text("featured" if _browsing else "browse"))
	_button("own", text("own"), DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE))


func _draw_search() -> void:
	Art.box(_canvas, SEARCH, Color("0c0717"), Art.GOLD, 5)
	var mid := SEARCH.position + Vector2(10, SEARCH.size.y / 2.0)
	if _query == "":
		Art.label(_canvas, text("search"), mid, 12, Color("6f6480"), 0.0, -1.0, 0, Art.font(false))
	else:
		var width := Art.label(_canvas, _query, mid, 12, Art.INK, 0.0, 430, 9)
		_canvas.draw_rect(Rect2(mid + Vector2(width + 2, -7), Vector2(1, 14)), Art.YELLOW)
	if _found.is_empty(): Art.label(_canvas, text("none"), GRID.position + Vector2(2, 58), 12, Art.MUTED)
