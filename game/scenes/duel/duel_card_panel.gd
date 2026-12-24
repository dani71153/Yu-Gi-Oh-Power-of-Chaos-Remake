extends Node2D
## Panel de carta moderno de Yugi y Kaiba (LauncherSettings.card_panel): "sheet" pone la carta con nivel,
## ATK y DEF al lado; "large" enseña la carta grande con los valores debajo. Sustituye al recuadro
## detail.png; el texto sigue siendo el RichTextLabel de replay_viewer.gd, con su aparicion palabra
## por palabra.

const Art = preload("res://scenes/duel/duel_panel_art.gd")
const PANEL := Rect2(6.7, 65.3, 216.6, 469.4)
const INNER := 8.0
const HEADER := 32.0
const BAR := 40.0
const UP := Color("8be36b")
const DOWN := Color("ff7a6b")
const TINTS := {   # CardDB.Group -> [oscuro, claro, color de la placa]
	CardDB.Group.NORMAL: [Color("5e4312"), Color("94702a"), Color("ffce46")],
	CardDB.Group.EFFECT: [Color("6b3a1c"), Color("8a4b22"), Color("ff9a52")],
	CardDB.Group.FUSION: [Color("3f2166"), Color("643a96"), Color("cf9bff")],
	CardDB.Group.RITUAL: [Color("1f3f78"), Color("315fa8"), Color("82bcff")],
	CardDB.Group.SPELL: [Color("0f5c53"), Color("14796c"), Color("46dc82")],
	CardDB.Group.TRAP: [Color("6e1f52"), Color("8f2a6b"), Color("ff8cb0")],
}

var _panel := PANEL
var _large := false
var _width := 230.0      # ancho de la columna con una piel de Kaiba
var _id := -1
var _card := {}
var _live := []          # [ATK, DEF] en el campo; vacio = los de la carta
var _texture: Texture2D
var _area := Control.new()
var _scroll := ScrollContainer.new()
var _text: RichTextLabel


## `compact`: deja libre a la derecha la columna de fases original.
func setup(description: RichTextLabel, compact := false) -> void:
	if Art.Coat.style != "":
		# La ficha entera se encoge hasta el hueco de la piel.
		var well: Rect2 = Art.Coat.WELLS[Art.Coat.style].grow(-1.5)
		_width = Art.Coat.COLUMN.x * (Art.COMPACT if compact else 1.0)
		var fit := well.size.x / PANEL.size.x * (Art.COMPACT if compact else 1.0)
		scale = Vector2(fit, fit)
		position = Vector2(well.position.x * (Art.COMPACT if compact else 1.0), well.position.y) - PANEL.position * fit
		_panel.size.y = well.size.y / fit
	elif compact:
		scale = Vector2(Art.COMPACT, Art.COMPACT)
		position = PANEL.position * (1.0 - Art.COMPACT)
		_panel.size.y = PANEL.size.y / Art.COMPACT
	_large = LauncherSettings.card_panel == "large"
	_text = description
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_scroll)
	var bar := _scroll.get_v_scroll_bar()
	bar.custom_minimum_size.x = 4
	for part: Array in [["scroll", Art.TRACK], ["grabber", Art.GOLD], ["grabber_highlight", Art.YELLOW], ["grabber_pressed", Art.YELLOW]]:
		var style := StyleBoxFlat.new()
		style.bg_color = part[1]
		style.set_corner_radius_all(2)
		style.content_margin_left = 2
		style.content_margin_right = 2
		bar.add_theme_stylebox_override(part[0], style)
	_text.fit_content = true
	_text.bbcode_enabled = true
	_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_text.scroll_active = false
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("normal_font_size", 11 if _large else 12)
	_text.add_theme_constant_override("line_separation", 0 if _large else 1)
	_text.add_theme_color_override("default_color", Art.INK)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.add_child(_text)
	_layout()


func _exit_tree() -> void:
	Art.release()


func show_card(id: int, card: Dictionary) -> void:
	_id = id if not card.is_empty() else -1
	_card = card if _id >= 0 else {}
	_live = []
	_texture = CardDB.card_texture(_id) if _id >= 0 else Assets.texture("common/card/card_ura.png")
	_layout()
	_scroll.scroll_vertical = 0
	queue_redraw()


## ATK y DEF que la carta tiene ahora en el campo.
func set_live(values: Array) -> void:
	if values == _live: return
	_live = values.duplicate()
	queue_redraw()


func _is_monster() -> bool:
	return str(_card.get("category", "")) == "monster"


## Altura a la que empieza el recuadro del texto, dentro del panel.
func _text_top() -> float:
	if _large: return 373.0 if _is_monster() else 326.0
	return 248.0 if _is_monster() else 200.7


func _text_rect() -> Rect2:
	var top := _text_top()
	return Rect2(_panel.position + Vector2(INNER, top), Vector2(_panel.size.x - INNER * 2, _panel.size.y - INNER - top))


func _layout() -> void:
	var inside := _text_rect().grow_individual(-8, -5, -4, -5)
	_scroll.position = inside.position
	_scroll.size = inside.size
	_text.custom_minimum_size.x = inside.size.x - 8.0


func _draw() -> void:
	if Art.Coat.style != "":
		draw_set_transform(-position / scale, 0.0, Vector2.ONE / scale)
		Art.Coat.column(self, _width)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_rect(Rect2(-position / scale, Vector2(230, 600) / scale), Art.BACK)
		Art.box(self, _panel, Art.FILL, Art.GOLD, 7)
	var at := _panel.position
	if _id < 0:
		_draw_header("", [Art.CELL, Art.RAISED])
		_draw_card_image(Rect2(at + Vector2(28, 39), Vector2(160.6, 232.9)))
		return
	var group := CardDB.group_of(_card)
	var tint: Array = TINTS[group]
	_draw_header(CardDB.text(_card, "names").strip_edges(), tint)
	var attribute := str(_card.get("attribute", "")) if _is_monster() else str(_card["category"])
	var orb := Art.icon("attr_" + attribute)
	if orb != null: draw_texture_rect(orb, Rect2(at + Vector2(188.5, 4.7), Vector2(22.7, 22.7)), false)
	if _large: _draw_large(at, group, tint)
	else: _draw_sheet(at, group, tint)
	Art.box(self, _text_rect(), Art.WELL, Art.WELL, 5)


func _draw_header(title: String, tint: Array) -> void:
	var rect := Rect2(_panel.position + Vector2.ONE, Vector2(_panel.size.x - 2, HEADER))
	_shade(rect, tint[0], tint[1], 6.0, 0.0)
	Art.label(self, title, rect.position + Vector2(8.5, HEADER / 2.0), 14, Color.WHITE, 0.0, 174.0, 9)


## Recuadro con degradado horizontal y las esquinas de arriba y de abajo redondeadas.
func _shade(rect: Rect2, left: Color, right: Color, top: float, bottom: float) -> void:
	var points := PackedVector2Array()
	for corner: Array in [[Vector2(rect.position.x + top, rect.position.y + top), top, PI], [Vector2(rect.end.x - top, rect.position.y + top), top, PI * 1.5],
			[Vector2(rect.end.x - bottom, rect.end.y - bottom), bottom, 0.0], [Vector2(rect.position.x + bottom, rect.end.y - bottom), bottom, PI * 0.5]]:
		for i in (7 if corner[1] > 0.0 else 1):
			points.append(corner[0] + Vector2.from_angle(corner[2] + i * PI / 12.0) * corner[1])
	var colors := PackedColorArray()
	for point in points: colors.append(left.lerp(right, (point.x - rect.position.x) / rect.size.x))
	draw_polygon(points, colors)


func _draw_card_image(rect: Rect2) -> void:
	if _texture != null: draw_texture_rect(_texture, rect, false)


func _draw_sheet(at: Vector2, group: int, tint: Array) -> void:
	_draw_card_image(Rect2(at + Vector2(INNER, 40), Vector2(105.3, 152.7)))
	var side := at + Vector2(121.3, 40)
	if not _is_monster():
		_draw_kind(Rect2(side, Vector2(87.3, 152.7)), 56.0, true)
		return
	var level := int(_card.get("level", 0))
	Art.label(self, Art.text("level") % level, side + Vector2(0, 5), 11, Art.MUTED, 0.0, -1.0, 0, Art.font(false))
	var step := minf(16.7, 87.3 / maxi(level, 1))
	var size := minf(15.3, step * 1.1)
	for i in level:
		draw_texture_rect(Art.icon("star"), Rect2(side + Vector2(i * step, 22.5 - size / 2.0), Vector2(size, size)), false)
	_draw_stat("atk", Rect2(side + Vector2(0, 37.3), Vector2(87.3, 54.6)), 25, 37.0)
	_draw_stat("def", Rect2(side + Vector2(0, 98), Vector2(87.3, 54.7)), 25, 37.0)
	_draw_type_bar(Rect2(at + Vector2(INNER, 200.7), Vector2(_panel.size.x - INNER * 2, BAR)), group, tint)


func _draw_large(at: Vector2, group: int, tint: Array) -> void:
	_draw_card_image(Rect2(at + Vector2(28, 39), Vector2(160.6, 232.9)))
	var width := _panel.size.x - INNER * 2
	if not _is_monster():
		_draw_kind(Rect2(at + Vector2(INNER, 279), Vector2(width, BAR)), 30.0, false)
		return
	_draw_stat("atk", Rect2(at + Vector2(INNER, 278.7), Vector2(97.3, 41.3)), 20, 28.0)
	_draw_stat("def", Rect2(at + Vector2(INNER + width - 97.3, 278.7), Vector2(97.3, 41.3)), 20, 28.0)
	_draw_type_bar(Rect2(at + Vector2(INNER, 326), Vector2(width, BAR)), group, tint)


## ATK o DEF: en verde si en el campo vale mas que en la carta y en rojo si vale menos.
func _draw_stat(key: String, rect: Rect2, size: int, number_y: float) -> void:
	var base := int(_card.get("atk" if key == "atk" else "defense", 0))
	var value: int = base if _live.is_empty() else int(_live[0 if key == "atk" else 1])
	var change := value - base
	var accent := Art.LINE if change == 0 else (UP if change > 0 else DOWN)
	Art.box(self, rect, Art.CELL, accent, 5)
	draw_texture_rect(Art.icon(key), Rect2(rect.position + Vector2(4, 3.3), Vector2(20.7, 20.7)), false)
	var name_width := Art.label(self, key.to_upper(), rect.position + Vector2(28, 13), 10, Color("ff9a6b") if key == "atk" else Color("7fc4ff"))
	if change != 0:
		Art.label(self, "%+d" % change, rect.position + Vector2(rect.size.x - 6, 13) if not _large else rect.position + Vector2(rect.size.x - 6, 10),
			10 if not _large else 9, accent, 1.0, rect.size.x - 38 - name_width, 7)
	Art.label(self, str(value), rect.position + Vector2(rect.size.x - 7, number_y), size, Art.INK if change == 0 else accent, 1.0)


func _draw_type_bar(rect: Rect2, group: int, tint: Array) -> void:
	_draw_bar_back(rect, tint)
	var type := int(_card.get("type_id", 0))
	if type >= 1 and type <= 20:
		draw_texture_rect(Art.icon("type_%02d" % type), Rect2(rect.position + Vector2(4.5, 4), Vector2(32, 32)), false)
	Art.label(self, CardDB.type_name(type), rect.position + Vector2(43.5, 12), 12, Art.INK, 0.0, rect.size.x - 49, 8)
	var kind := Art.text("normal") if group == CardDB.Group.NORMAL else CardDB.kind_name(_card)
	Art.plate(self, rect.position + Vector2(43.5, 21), kind.to_upper(), tint[2])
	if not _large: return
	# La ficha ya enseña las estrellas una a una; aqui van contadas, a la derecha de la placa.
	var count := Art.label(self, "x%d" % int(_card.get("level", 0)), rect.position + Vector2(rect.size.x - 8, 28.5), 14, Art.INK, 1.0)
	draw_texture_rect(Art.icon("star"), Rect2(rect.position + Vector2(rect.size.x - 8 - count - 19, 20.5), Vector2(16, 16)), false)


func _draw_bar_back(rect: Rect2, tint: Array) -> void:
	Art.box(self, rect, tint[0], Art.GOLD, 5)
	_shade(rect.grow(-0.8), (tint[0] as Color).darkened(0.35), (tint[1] as Color).darkened(0.08), 4.0, 4.0)


## Magia o Trampa: orbe y nombre, en el sitio del nivel y los valores o como barra.
func _draw_kind(rect: Rect2, orb: float, tall: bool) -> void:
	var spell := str(_card["category"]) == "spell"
	var title := Art.text("spell" if spell else "trap")
	var texture := Art.icon("attr_spell" if spell else "attr_trap")
	if tall:
		Art.box(self, rect, Art.CELL, Art.LINE, 5)
		draw_texture_rect(texture, Rect2(rect.get_center() - Vector2(orb / 2.0, orb / 2.0 + 10), Vector2(orb, orb)), false)
		Art.label(self, title, rect.get_center() + Vector2(0, orb / 2.0 + 6), 13, Art.INK, 0.5, rect.size.x - 8, 8)
		return
	_draw_bar_back(rect, TINTS[CardDB.Group.SPELL if spell else CardDB.Group.TRAP])
	draw_texture_rect(texture, Rect2(rect.position + Vector2(5.5, (rect.size.y - orb) / 2.0), Vector2(orb, orb)), false)
	Art.label(self, title, rect.position + Vector2(43.5, rect.size.y / 2.0), 14, Art.INK, 0.0, rect.size.x - 49, 9)
