extends Node2D
## Vista moderna para mirar el cementerio, las excluidas y el mazo de fusion (no existe en el
## original). Sustituye a duel_list_window.gd solo en el modo 0 (ver) de los duelos de Yugi y Kaiba en PC,
## cuando LauncherSettings.modern_card_viewer esta activo; las listas para elegir cartas siguen
## en la ventana original (en Kaiba, duel_pick_menu.gd). Lee las mismas entradas del motor (f4073e0 / f4073f0) y cierra con el
## mismo protocolo: list_close(0) al empezar a cerrarse y list_gone() al desaparecer.
## Coordenadas del tablero (800x600); el panel de detalle (x < 230) queda siempre a la vista.

const LOCATIONS := [DuelMem.LOC_FUSION, DuelMem.LOC_GRAVE, DuelMem.LOC_BANISH]
const COLUMNS := 7
const GRID_ROWS := 3
const LIST_ROWS := 8
const CARD := Vector2(62.5, 90.6)
const CARD_GAP := 8.0
const ROW_HEIGHT := 36.0
const LIST_HEAD := 20.0
const WINDOW_X := 240.0
const WINDOW_WIDTH := 550.0
const FULL_HEIGHT := 500.0
const CONTENT_X := 272.0
const CONTENT_WIDTH := 486.0
const CONTENT_TOP := 47.0      # desde el borde superior de la ventana
const CONTENT_BOTTOM := 30.0
const HEADER := 27.0
const DETAIL_EDGE := 230.0
const FADE_SECONDS := 0.12

## Madera y oro en Yugi; acero y cian en Kaiba (_wear_steel).
var GOLD := Color("ffdb93")
var INK := Color("f6ebd6")
var MUTED := Color("c9b594")
var WOOD := Color("21150d")
var RAISED := Color("3a2717")
var SELECTED := Color("5a3d22")
var LINE := Color("6e5230")
var TRACK := Color("120b06")
## Barra de cada filtro: todas, monstruos, magicas y trampas.
var SHARE_COLORS := [Color("ffdb93"), Color("d79b4b"), Color("3fae93"), Color("d066a0")]
const CATEGORIES := ["", "monster", "spell", "trap"]

enum Order { RECENT, NAME, TYPE }

const TEXTS := {
	"s": {"grave": ["Tu cementerio", "Cementerio del rival"], "fusion": ["Tu mazo de fusión", "Mazo de fusión del rival"],
		"banish": ["Tus cartas excluidas", "Excluidas del rival"], "filters": ["Todas", "Monstruos", "Mágicas", "Trampas"],
		"order": ["Más recientes", "Por nombre", "Por tipo"], "columns": ["Nombre", "Tipo", "Nivel", "ATK", "DEF"],
		"cards": ["%d carta", "%d cartas"], "empty": "No hay cartas de este tipo",
		"hint": "%d/%d = %d en el cementerio de los %d que lleva tu mazo"},
	"e": {"grave": ["Your Graveyard", "Opponent's Graveyard"], "fusion": ["Your Fusion Deck", "Opponent's Fusion Deck"],
		"banish": ["Your removed cards", "Opponent's removed cards"], "filters": ["All", "Monsters", "Spells", "Traps"],
		"order": ["Most recent", "By name", "By type"], "columns": ["Name", "Type", "Level", "ATK", "DEF"],
		"cards": ["%d card", "%d cards"], "empty": "No cards of this type",
		"hint": "%d/%d = %d in the Graveyard out of %d in your Deck"},
	"f": {"grave": ["Votre Cimetière", "Cimetière adverse"], "fusion": ["Votre Deck Fusion", "Deck Fusion adverse"],
		"banish": ["Vos cartes retirées", "Cartes adverses retirées"], "filters": ["Toutes", "Monstres", "Magies", "Pièges"],
		"order": ["Plus récentes", "Par nom", "Par type"], "columns": ["Nom", "Type", "Niveau", "ATK", "DEF"],
		"cards": ["%d carte", "%d cartes"], "empty": "Aucune carte de ce type",
		"hint": "%d/%d = %d au Cimetière sur les %d de votre Deck"},
	"g": {"grave": ["Dein Friedhof", "Gegnerischer Friedhof"], "fusion": ["Dein Fusionsdeck", "Gegnerisches Fusionsdeck"],
		"banish": ["Deine entfernten Karten", "Entfernte Karten (Gegner)"], "filters": ["Alle", "Monster", "Zauber", "Fallen"],
		"order": ["Neueste", "Nach Name", "Nach Typ"], "columns": ["Name", "Typ", "Stufe", "ATK", "DEF"],
		"cards": ["%d Karte", "%d Karten"], "empty": "Keine Karten dieses Typs",
		"hint": "%d/%d = %d im Friedhof von %d in deinem Deck"},
	"i": {"grave": ["Il tuo Cimitero", "Cimitero avversario"], "fusion": ["Il tuo Deck Fusione", "Deck Fusione avversario"],
		"banish": ["Le tue carte rimosse", "Carte rimosse avversarie"], "filters": ["Tutte", "Mostri", "Magie", "Trappole"],
		"order": ["Più recenti", "Per nome", "Per tipo"], "columns": ["Nome", "Tipo", "Livello", "ATK", "DEF"],
		"cards": ["%d carta", "%d carte"], "empty": "Nessuna carta di questo tipo",
		"hint": "%d/%d = %d nel Cimitero su %d nel tuo Deck"},
	"j": {"grave": ["自分の墓地", "相手の墓地"], "fusion": ["自分の融合デッキ", "相手の融合デッキ"],
		"banish": ["自分の除外カード", "相手の除外カード"], "filters": ["すべて", "モンスター", "魔法", "罠"],
		"order": ["新しい順", "名前順", "種類順"], "columns": ["名前", "種類", "レベル", "ATK", "DEF"],
		"cards": ["%d枚", "%d枚"], "empty": "この種類のカードはありません",
		"hint": "%d/%d = 墓地に%d枚 / デッキ全体で%d枚"},
}

## Vista elegida la ultima vez en esta sesion (false = cuadricula).
static var _as_list := false

var duel: Duel
var scene: Node
var game := "yugi"
var p := 0
var loc := -1
## Cartas en el orden del motor: {"id", "card", "arrival"}; id -1 = oculta.
var _entries: Array[Dictionary] = []
var _shown: Array[Dictionary] = []
var _filter := 0
var _order := Order.RECENT
var _orders: Array[int] = []
var _order_open := false
## Cartas del mazo por filtro; vacio si no se muestra "/total".
var _totals: Array[int] = []
var _row := 0
var _hovered := -1
var _pointer := Vector2(-1, -1)
var _dragging := false
var _drag_offset := 0.0
var _fade := 0.0
var _closing := false
var _texts: Dictionary
var _font: Font = ThemeDB.fallback_font
var _bold := FontVariation.new()


## La ventana se usa solo para mirar; elegir cartas (modos 1-3) sigue en la original.
static func handles(info: Dictionary) -> bool:
	return int(info.get("mode", 0)) == 0 and int(info.get("loc", -1)) in LOCATIONS


func setup(scene_node: Node, the_duel: Duel, decks: Array[Dictionary]) -> void:
	scene = scene_node
	duel = the_duel
	game = str(scene.game) if scene != null and "game" in scene else "yugi"
	if game == "kaiba": _wear_steel()
	p = int(duel.list_open.get("p", 0)) & 1
	loc = int(duel.list_open.get("loc", -1))
	_texts = TEXTS.get(Assets.lang, TEXTS["e"])
	_bold.base_font = _font
	_bold.variation_embolden = 0.7
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	z_index = 3000   # sobre la presentacion; el cursor va en 4000
	modulate.a = 0.0
	for i in duel.f4073e0():
		var index := duel.f4073f0(i)
		var id: int = duel.cards.id_of(index) if index != 0 else -1
		_entries.append({"id": id, "card": CardDB.by_id(id) if id >= 0 else {}, "arrival": i})
	_orders.assign([Order.NAME, Order.TYPE] if loc == DuelMem.LOC_FUSION else [Order.RECENT, Order.NAME, Order.TYPE])
	_order = _orders[0]
	if p == 0 and loc == DuelMem.LOC_GRAVE and not decks.is_empty():
		_count_deck(decks[0])
	if scene != null and "_pointer_pos" in scene:
		_pointer = scene._pointer_pos
	_refresh()


## Total del mazo principal por tipo. Las fusiones del cementerio no salen de el: se suman
## tambien al total para que la proporcion siga teniendo sentido. Al rival no se le calcula,
## porque revelaria la composicion de su mazo.
func _count_deck(deck: Dictionary) -> void:
	_totals.assign([0, 0, 0, 0])
	for id: int in deck.get("main", []):
		var kind := CATEGORIES.find(str(CardDB.by_id(id).get("category", "?")))
		_totals[0] += 1
		if kind > 0: _totals[kind] += 1
	for entry in _entries:
		if str(entry["card"].get("monster_kind", "")) == "fusion":
			_totals[0] += 1
			_totals[1] += 1


func _has_filters() -> bool:
	return loc != DuelMem.LOC_FUSION


func _count(filter: int) -> int:
	if filter == 0: return _entries.size()
	var n := 0
	for entry in _entries:
		n += int(str(entry["card"].get("category", "")) == CATEGORIES[filter])
	return n


func _refresh() -> void:
	_shown.clear()
	for entry in _entries:
		if _filter == 0 or str(entry["card"].get("category", "")) == CATEGORIES[_filter]:
			_shown.append(entry)
	_shown.sort_custom(_before)
	_row = 0
	_hovered = -1
	_point()
	queue_redraw()


func _before(a: Dictionary, b: Dictionary) -> bool:
	if _order == Order.TYPE:
		var ka := _type_key(a["card"])
		var kb := _type_key(b["card"])
		if ka != kb: return ka < kb
	if _order != Order.RECENT:
		var by_name := _name(a).naturalnocasecmp_to(_name(b))
		if by_name != 0: return by_name < 0
	return int(a["arrival"]) > int(b["arrival"])


## Monstruos (por tipo), magicas, trampas y, al final, las ocultas.
static func _type_key(card: Dictionary) -> int:
	var kind := CATEGORIES.find(str(card.get("category", "?")))
	if kind < 0: return 10000
	return kind * 100 + (int(card.get("type_id", 0)) if kind == 1 else 0)


static func _name(entry: Dictionary) -> String:
	return CardDB.text(entry["card"], "names").strip_edges() if int(entry["id"]) >= 0 else "?"


# --- Geometria -------------------------------------------------------------------------------

func _per_row() -> int:
	return 1 if _as_list else COLUMNS


func _rows() -> int:
	return ceili(_shown.size() / float(_per_row()))


func _visible_rows() -> int:
	return LIST_ROWS if _as_list else GRID_ROWS


func _max_row() -> int:
	return maxi(0, _rows() - _visible_rows())


func _area_height() -> float:
	var rows := clampi(_rows(), 1, _visible_rows())
	return LIST_HEAD + rows * ROW_HEIGHT if _as_list else rows * (CARD.y + CARD_GAP) - CARD_GAP


func _window() -> Rect2:
	var height := FULL_HEIGHT
	if not _has_filters():
		height = CONTENT_TOP + HEADER + 13 + _area_height() + CONTENT_BOTTOM + 6
	return Rect2(WINDOW_X, roundf(285 - height / 2.0), WINDOW_WIDTH, height)


func _header_y() -> float:
	return _window().position.y + CONTENT_TOP


func _filter_rect(i: int) -> Rect2:
	var width := (CONTENT_WIDTH - 15) / 4.0
	return Rect2(CONTENT_X + i * (width + 5), _header_y() + HEADER + 9, width, 46 if not _totals.is_empty() else 35)


func _area() -> Rect2:
	var top := _filter_rect(0).end.y + 10 if _has_filters() else _header_y() + HEADER + 13
	var full := LIST_HEAD + LIST_ROWS * ROW_HEIGHT if _as_list else GRID_ROWS * (CARD.y + CARD_GAP) - CARD_GAP
	return Rect2(CONTENT_X, top, CONTENT_WIDTH, full if _has_filters() else _area_height())


func _close_rect() -> Rect2:
	return Rect2(CONTENT_X + CONTENT_WIDTH - HEADER, _header_y(), HEADER, HEADER)


func _view_rect(as_list: bool) -> Rect2:
	return Rect2(_close_rect().position.x - 66 + (30 if as_list else 0), _header_y(), 30, HEADER)


func _order_rect() -> Rect2:
	return Rect2(_view_rect(false).position.x - 115, _header_y(), 108, HEADER)


func _order_item(i: int) -> Rect2:
	var box := _order_rect()
	return Rect2(box.position + Vector2(0, box.size.y + 2 + i * 24), Vector2(box.size.x, 24))


## Rectangulo de la carta (o fila) `i` de _shown; vacio si esta fuera de las filas visibles.
func _item_rect(i: int) -> Rect2:
	var line := i / _per_row() - _row
	if line < 0 or line >= _visible_rows(): return Rect2()
	var at := _area().position
	if _as_list:
		return Rect2(at.x, at.y + LIST_HEAD + line * ROW_HEIGHT, CONTENT_WIDTH - (8 if _max_row() > 0 else 0), ROW_HEIGHT)
	return Rect2(at + Vector2((i % COLUMNS) * (CARD.x + CARD_GAP), line * (CARD.y + CARD_GAP)), CARD)


func _track() -> Rect2:
	var area := _area()
	return Rect2(CONTENT_X + CONTENT_WIDTH - (5 if _as_list else -3), area.position.y, 5, area.size.y)


func _thumb() -> Rect2:
	var track := _track()
	var height := maxf(24, track.size.y * _visible_rows() / maxi(1, _rows()))
	return Rect2(track.position.x, track.position.y + (track.size.y - height) * _row / maxi(1, _max_row()), track.size.x, height)


# --- Entrada ---------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if duel == null: return
	if event is InputEventMouseMotion:
		_track_pointer(event.position)
		if _dragging: _drag_scroll()
		else: _point()
		queue_redraw()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		_track_pointer(event.position)
		var wheel: bool = event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]
		# La rueda sobre el panel de detalle sigue desplazando la descripcion de la carta.
		if wheel and _pointer.x < DETAIL_EDGE: return
		get_viewport().set_input_as_handled()
		if not event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT: _dragging = false
			return
		if _closing or _fade < 1.0: return
		match event.button_index:
			MOUSE_BUTTON_LEFT: _click()
			MOUSE_BUTTON_RIGHT: close()
			MOUSE_BUTTON_WHEEL_UP: _scroll(_row - 1)
			MOUSE_BUTTON_WHEEL_DOWN: _scroll(_row + 1)
	elif event is InputEventKey and event.pressed:
		_key(event)


## El cursor del juego lo dibuja la escena, que no recibe el raton mientras la vista esta abierta.
func _track_pointer(at: Vector2) -> void:
	_pointer = at
	if scene != null and "_pointer_pos" in scene:
		scene._pointer_pos = at
		scene._refresh_cursor(true)


func _key(event: InputEventKey) -> void:
	var input := preload("res://core/duel_input.gd")
	var groups: int = input.slots(event, game)
	# Grupos de FUN_00538770: 1-4 direcciones y cancelar; el resto no hace nada aqui.
	if groups & (1 << input.cancel_slot(game)):
		if not event.echo: close()
	elif groups & (1 << 1): _move(-_per_row())
	elif groups & (1 << 2): _move(_per_row())
	elif groups & (1 << 3): _move(-1)
	elif groups & (1 << 4): _move(1)
	elif groups == 0: return
	get_viewport().set_input_as_handled()


func _move(step: int) -> void:
	if _closing or _shown.is_empty(): return
	var next := 0 if _hovered < 0 else _hovered + step
	if next < 0 or next >= _shown.size(): return
	var line := next / _per_row()
	_row = clampi(_row, line - _visible_rows() + 1, line)
	_select(next)


func _click() -> void:
	if _order_open:
		_order_open = false
		for i in _orders.size():
			if _order_item(i).has_point(_pointer):
				_order = _orders[i]
				_refresh()
		queue_redraw()
		return
	if _close_rect().has_point(_pointer):
		close()
		return
	if _order_rect().has_point(_pointer):
		_order_open = true
		queue_redraw()
		return
	for as_list: bool in [false, true]:
		if _view_rect(as_list).has_point(_pointer):
			if _as_list != as_list:
				_as_list = as_list
				_refresh()
			return
	if _has_filters():
		for i in 4:
			if _filter_rect(i).has_point(_pointer):
				_filter = i
				_refresh()
				return
	if _max_row() > 0 and _track().grow(4).has_point(_pointer):
		var thumb := _thumb()
		_dragging = true
		_drag_offset = _pointer.y - thumb.position.y if thumb.grow(4).has_point(_pointer) else thumb.size.y / 2.0
		_drag_scroll()
		return
	if _pointer.x >= DETAIL_EDGE and not _window().has_point(_pointer):
		close()


func _drag_scroll() -> void:
	var travel := _track().size.y - _thumb().size.y
	_scroll(roundi((_pointer.y - _drag_offset - _track().position.y) / maxf(1, travel) * _max_row()))


func _scroll(row: int) -> void:
	row = clampi(row, 0, _max_row())
	if row == _row: return
	_row = row
	_point()
	queue_redraw()


## Carta bajo el puntero. Fuera de las cartas el detalle conserva la ultima senalada.
func _point() -> void:
	var found := -1
	if not _order_open:
		for i in _shown.size():
			if _item_rect(i).has_point(_pointer):
				found = i
				break
	_select(found)


func _select(i: int) -> void:
	if i == _hovered: return
	_hovered = i
	if i >= 0 and scene != null: scene._set_preview(int(_shown[i]["id"]))
	queue_redraw()


func close() -> void:
	if _closing: return
	_closing = true
	_order_open = false
	duel.list_close(0)


func _process(delta: float) -> void:
	if duel == null: return
	_fade = move_toward(_fade, 0.0 if _closing else 1.0, delta / FADE_SECONDS)
	modulate.a = _fade
	if _closing and _fade <= 0.0:
		duel.list_gone()
		duel = null
		if scene != null:
			scene._hover_card = scene._hit_card(_pointer)
			scene._refresh_cursor(true)
		queue_free()


# --- Dibujo ----------------------------------------------------------------------------------

static func _box(fill: Color, border: Color, width := 1) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(width)
	box.set_corner_radius_all(2)
	return box


## Texto de una linea centrado en vertical en `rect`.
func _text(rect: Rect2, text: String, size: int, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT, bold := false) -> void:
	var font: Font = _bold if bold else _font
	var y := rect.get_center().y + (font.get_ascent(size) - font.get_descent(size)) / 2.0
	draw_string(font, Vector2(rect.position.x, y), text, align, rect.size.x, size, color)


func _draw() -> void:
	if _texts.is_empty(): return
	draw_rect(Rect2(DETAIL_EDGE, 0, 800 - DETAIL_EDGE, 600), Color(0.04, 0.03, 0.02, 0.65))
	_draw_frame()
	_draw_header()
	if _has_filters(): _draw_filters()
	if _shown.is_empty():
		_text(_area(), _texts["empty"], 13, MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	elif _as_list: _draw_list()
	else: _draw_grid()
	if _max_row() > 0:
		draw_style_box(_box(TRACK, TRACK, 0), _track())
		draw_style_box(_box(GOLD if _dragging else LINE, LINE, 0), _thumb())
	if not _totals.is_empty():
		var kind := _filter if _filter > 0 else 1
		var n := _count(kind)
		var total := maxi(_totals[kind], n)
		var hint: String = _texts["hint"] % [n, total, n, total]
		_text(Rect2(CONTENT_X, _window().end.y - 46, CONTENT_WIDTH, 18), hint, 11, MUTED)
	if _order_open: _draw_orders()


## Marco de los cuadros de dialogo de Yugi, el mismo del menu de acciones.
func _draw_frame() -> void:
	var r := _window()
	if game == "kaiba": return _draw_steel_frame(r)
	var body := Rect2(r.position + Vector2(11, 27), Vector2(r.size.x - 22, r.size.y - 41))
	draw_rect(body, WOOD)
	var back := Assets.texture("yugi/duel/dialog/back.png")
	if back != null: draw_texture_rect(back, body, false, Color(1, 1, 1, 0.16))
	var pillar := Assets.texture("yugi/duel/dialog/tate.png")
	for x: float in [body.position.x, body.end.x - 12]:
		var side := Rect2(x, r.position.y + 33, 12, r.size.y - 47)
		if pillar != null: draw_texture_rect(pillar, side, false)
		else: draw_rect(side, LINE)
	var top := Assets.texture("yugi/duel/dialog/yoko_u.png")
	if top != null: draw_texture_rect(top, Rect2(r.position, Vector2(r.size.x, 40)), false)
	var bottom := Assets.texture("yugi/duel/dialog/yoko_d.png")
	if bottom != null: draw_texture_rect(bottom, Rect2(r.position.x, r.end.y - 24, r.size.x, 24), false)


func _wear_steel() -> void:
	GOLD = Color("8fe0ff")
	INK = Color("eef5fc")
	MUTED = Color("9db4cc")
	WOOD = Color("0b1524")
	RAISED = Color("1b3049")
	SELECTED = Color("28527a")
	LINE = Color("42688c")
	TRACK = Color("060b13")
	SHARE_COLORS[0] = GOLD


## Marco de la lista del cementerio de Kaiba (418x170): verde azulado el propio, magenta el del
## rival. Las esquinas y el arco del centro no cambian; solo se estiran los tramos rectos.
func _draw_steel_frame(r: Rect2) -> void:
	var inner := PackedVector2Array()
	for at: Vector2 in [Vector2(27, 17), Vector2(17, 45)]: inner.append(r.position + at)
	inner.append_array([Vector2(r.position.x + 17, r.end.y - 45), Vector2(r.position.x + 27, r.end.y - 17),
		Vector2(r.end.x - 27, r.end.y - 17), Vector2(r.end.x - 17, r.end.y - 45),
		Vector2(r.end.x - 17, r.position.y + 45), Vector2(r.end.x - 27, r.position.y + 17)])
	draw_colored_polygon(inner, WOOD)
	for side: float in [1.0, -1.0]:   # el arco del centro, arriba y abajo
		var arc := PackedVector2Array()
		for i in 13:
			var turn := i / 6.0 - 1.0
			arc.append(Vector2(r.get_center().x + 40.0 * turn, (r.position.y if side > 0 else r.end.y) + side * (18.0 - 11.0 * (1.0 - turn * turn))))
		draw_colored_polygon(arc, WOOD)
	for y in range(int(r.position.y) + 20, int(r.end.y) - 18, 4):
		draw_line(Vector2(r.position.x + 24, y), Vector2(r.end.x - 24, y), Color(LINE, 0.1), 1.0)
	var frame := Assets.texture("kaiba/duel/list/waku_boti_%s.png" % ("jibu" if p == 0 else "aite"))
	if frame == null:
		inner.append(inner[0])
		draw_polyline(inner, LINE, 3.0, true)
		return
	var grow_x := (r.size.x - 418.0) / 2.0
	var grow_y := r.size.y - 170.0
	var across := [[0, 130, 0.0], [130, 30, grow_x], [160, 98, 0.0], [258, 30, grow_x], [288, 130, 0.0]]
	var down := [[0, 82, 0.0], [82, 2, grow_y], [84, 86, 0.0]]
	var y := r.position.y
	for row: Array in down:
		var x := r.position.x
		var height: float = row[1] + row[2]
		for column: Array in across:
			var width: float = column[1] + column[2]
			draw_texture_rect_region(frame, Rect2(x, y, width, height), Rect2(column[0], row[0], column[1], row[1]))
			x += width
		y += height


func _draw_header() -> void:
	var titles: Array = _texts[{DuelMem.LOC_FUSION: "fusion", DuelMem.LOC_GRAVE: "grave"}.get(loc, "banish")]
	var title: String = titles[p]
	var line := Rect2(CONTENT_X, _header_y(), _order_rect().position.x - CONTENT_X - 6, HEADER)
	_text(line, title, 17, GOLD, HORIZONTAL_ALIGNMENT_LEFT, true)
	var used := _bold.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 8
	var count: String = _texts["cards"][int(_shown.size() != 1)] % _shown.size()
	if used + _font.get_string_size(count, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x <= line.size.x:
		_text(Rect2(line.position + Vector2(used, 2), Vector2(line.size.x - used, HEADER)), count, 12, MUTED)
	var order := _order_rect()
	draw_style_box(_box(RAISED, GOLD if order.has_point(_pointer) or _order_open else LINE), order)
	_text(order.grow_individual(-9, 0, -20, 0), _texts["order"][_order], 11, INK)
	var tip := Vector2(order.end.x - 13, order.get_center().y + 2)
	draw_polyline(PackedVector2Array([tip + Vector2(-4, -4), tip, tip + Vector2(4, -4)]), MUTED, 1.4, true)
	for as_list: bool in [false, true]:
		var box := _view_rect(as_list)
		var on := _as_list == as_list
		draw_style_box(_box(GOLD if on else RAISED, GOLD if box.has_point(_pointer) else LINE), box)
		var ink := WOOD if on else MUTED
		var c := box.get_center()
		if as_list:
			for y: float in [-4.5, 0.0, 4.5]:
				draw_line(c + Vector2(-3, y), c + Vector2(7, y), ink, 1.5)
				draw_line(c + Vector2(-7, y), c + Vector2(-5, y), ink, 1.5)
		else:
			for at: Vector2 in [Vector2(-6, -6), Vector2(1, -6), Vector2(-6, 1), Vector2(1, 1)]:
				draw_rect(Rect2(c + at, Vector2(5, 5)), ink, false, 1.3)
	var x := _close_rect()
	var color := GOLD if x.has_point(_pointer) else INK
	for d: Vector2 in [Vector2(5, 5), Vector2(5, -5)]:
		draw_line(x.get_center() - d, x.get_center() + d, color, 1.6, true)


func _draw_filters() -> void:
	for i in 4:
		var r := _filter_rect(i)
		var on := i == _filter
		draw_style_box(_box(SELECTED if on else RAISED, GOLD if on or r.has_point(_pointer) else LINE, 2 if on else 1), r)
		var n := _count(i)
		var total := maxi(_totals[i], n) if not _totals.is_empty() else 0
		var line := r.grow_individual(-8, 0, -8, -8 if not _totals.is_empty() else 0)
		_text(line, _texts["filters"][i], 11, GOLD if on else INK, HORIZONTAL_ALIGNMENT_LEFT, on)
		_text(line, "%d/%d" % [n, total] if not _totals.is_empty() else str(n), 12, INK, HORIZONTAL_ALIGNMENT_RIGHT, true)
		if not _totals.is_empty():
			var bar := Rect2(r.position.x + 8, r.end.y - 13, r.size.x - 16, 3.5)
			draw_rect(bar, TRACK)
			draw_rect(Rect2(bar.position, Vector2(bar.size.x * n / maxi(1, total), bar.size.y)), SHARE_COLORS[i])


func _draw_grid() -> void:
	for i in _shown.size():
		var r := _item_rect(i)
		if not r.has_area(): continue
		if i == _hovered:
			for glow in 4: draw_rect(r.grow(6 - glow), Color(GOLD, 0.10 + 0.08 * glow))
			draw_rect(r.grow(2.5), GOLD)
		_draw_card(i, r)


func _draw_card(i: int, r: Rect2) -> void:
	var tex := CardDB.card_texture(int(_shown[i]["id"]))
	if tex != null: draw_texture_rect(tex, r, false)


func _draw_list() -> void:
	var columns: Array = _texts["columns"]
	var head := _item_rect(_row * _per_row())
	head.position.y -= LIST_HEAD
	head.size.y = LIST_HEAD
	_draw_cells(head, columns, 11, MUTED, MUTED, false)
	for i in _shown.size():
		var r := _item_rect(i)
		if not r.has_area(): continue
		if i == _hovered: draw_style_box(_box(SELECTED, GOLD, 2), r)
		else: draw_line(Vector2(r.position.x, r.end.y), r.end, Color(LINE, 0.7))
		_draw_card(i, Rect2(r.position + Vector2(7, 2.5), Vector2(21.4, 31)))
		var card: Dictionary = _shown[i]["card"]
		var cells := [_name(_shown[i]), "", "", "", ""]
		if not card.is_empty():
			var kind := str(card["category"])
			cells[1] = CardDB.type_name({"spell": 22, "trap": 21}.get(kind, int(card["type_id"])))
			if kind == "monster":
				cells[2] = str(int(card["level"]))
				cells[3] = str(int(card["atk"]))
				cells[4] = str(int(card["defense"]))
		_draw_cells(r, cells, 12, INK, MUTED, true)


func _draw_cells(r: Rect2, cells: Array, size: int, ink: Color, soft: Color, wrap: bool) -> void:
	var left := r.position.x + 35
	var type_x := r.end.x - 226
	var name_box := Rect2(left, r.position.y, type_x - left - 6, r.size.y)
	var name := str(cells[0])
	# Los nombres largos bajan un punto y, si aun no caben, ocupan dos lineas.
	if wrap and _font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, size - 1).x > name_box.size.x:
		var line_height := _font.get_height(size - 1)
		draw_multiline_string(_font, Vector2(left, r.get_center().y - line_height + _font.get_ascent(size - 1)), name,
			HORIZONTAL_ALIGNMENT_LEFT, name_box.size.x, size - 1, 2, ink)
	else:
		var fits := _font.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x <= name_box.size.x
		_text(name_box, name, size if fits else size - 1, ink)
	_text(Rect2(type_x, r.position.y, 92, r.size.y), str(cells[1]), size - int(wrap), soft)
	for k in 3:
		_text(Rect2(r.end.x - 132 + k * 42, r.position.y, 41, r.size.y), str(cells[2 + k]), size, ink, HORIZONTAL_ALIGNMENT_RIGHT, wrap and k == 1)


func _draw_orders() -> void:
	var box := _order_item(0)
	box.size.y *= _orders.size()
	draw_style_box(_box(RAISED, GOLD), box.grow(1))
	for i in _orders.size():
		var r := _order_item(i)
		if r.has_point(_pointer): draw_rect(r.grow(-1), SELECTED)
		_text(r.grow_individual(-9, 0, -4, 0), _texts["order"][_orders[i]], 11, GOLD if _orders[i] == _order else INK)
