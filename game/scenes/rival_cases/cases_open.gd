extends Node2D
## Los maletines de Kaiba: el que esta abierto. En la espuma, sus cartas; en la tapa, su nombre y sus datos, o la carta
## que se señala, en grande. Al elegir otro la tapa se cierra y se vuelve a abrir; cambiar de idea a medias no espera.

const Ink := preload("res://scenes/shop/shop_ink.gd")
const Metal := preload("res://scenes/rival_cases/cases_metal.gd")
const Data := preload("res://scenes/rival_cases/cases_data.gd")
const Texts := preload("res://scenes/rival_cases/cases_texts.gd")
const Brush := preload("res://scenes/shop/shop_brush.gd")
const LID := preload("res://scenes/rival_cases/cases_lid.gdshader")
const LID_SIZE := Vector2(510, 190)
const HINGE := 206.0                     # donde se dobla, y hasta donde llega abierta y cerrada
const REACH := Vector2(166, 322)
const FOAM := Rect2(297.5, 217, 479, 296)
const POCKETS := Vector2i(10, 4)         # los huecos de un deck de 40
const RATIO := 1.451
const OPEN_SECONDS := 0.28
const CLOSE_SECONDS := 0.15
const REST_SECONDS := 1.0                # al retar se queda cerrado mientras la pantalla se va a negro
const BACK := "common/card/card_ura.png"
const SWITCH := Rect2(292, 567, 28, 14)
const CHALLENGE := Rect2(612, 561, 174, 26)
const BUTTONS := {false: {"copy_edit": Rect2(452, 562, 152, 24)}, true: {"edit": Rect2(452, 562, 73, 24), "delete": Rect2(531, 562, 73, 24)}}
const COLORS := {"monsters": Color("f0a03a"), "spells": Color("22d0a0"), "traps": Color("f0409a")}

signal closed                            # la tapa ha llegado abajo despues de shut()

var key := ""                            # el que se enseña; puede ir por detras del elegido
var hovered := ""                        # boton, o "card_N"
var focus := ""                          # boton con foco de teclado
var enabled := false
var _next := ""
var _shutting := false
var _rest := 0.0                         # cerrado del todo: cuanto espera antes de volver a abrirse
var _swing := 0.0                        # 0 cerrado, 1 abierto
var _deck := {}
var _cards: Array[int] = []
var _hero := -1
var _counts: Array[int] = [0, 0, 0]
var _hidden := false
var _valid := false
var _available := false              # Kaiba puede sacarlo al azar
var _grid := [10, 4, Vector2(43, 62.4), Vector2(47.9, 73)]
var _waiting: Array[String] = []
var _foam := Node2D.new()
var _shadow := Node2D.new()
var _lid := Node2D.new()
var _face := Node2D.new()                # lo escrito en la tapa, que se dibuja aparte y luego se inclina
var _paper := SubViewport.new()
var _bar := Node2D.new()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_paper.disable_3d = true
	_paper.gui_disable_input = true
	_paper.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_paper.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_face.draw.connect(_draw_face)
	_paper.add_child(_face)
	add_child(_paper)
	_lid.material = ShaderMaterial.new()
	_lid.material.shader = LID
	for pair: Array in [[_foam, _draw_foam], [_shadow, _draw_shadow], [_lid, _draw_lid], [_bar, _draw_bar]]:
		pair[0].draw.connect(pair[1])
		add_child(pair[0])
	fit(1.0)


## La tapa se escribe a la resolucion a la que se va a ver.
func fit(pixels: float) -> void:
	var k := clampf(pixels * 1.1, 1.0, 3.0)
	_paper.size = Vector2i((LID_SIZE * k).round())
	_face.scale = Vector2(_paper.size) / LID_SIZE
	_rewrite()


func show_deck(the_key: String, at_once := false) -> void:
	_shutting = false
	_next = the_key
	if at_once or key == "":
		_take()
		if at_once: _swing = 1.0
	_repaint()


## Cierra la tapa; al llegar abajo avisa con `closed`.
func shut() -> void:
	_shutting = true


func moving() -> bool:
	return _shutting or _swing < 1.0 or _next != key


func advance(delta: float) -> void:
	if not _waiting.is_empty():
		var left := _waiting.filter(func(path: String) -> bool: return not Assets.in_memory(path))
		if left.size() != _waiting.size():
			_waiting.assign(left)
			_foam.queue_redraw()
			_rewrite()
	if not moving(): return
	if _shutting or _next != key:
		_swing = maxf(0.0, _swing - delta / CLOSE_SECONDS)
		if _swing <= 0.0:
			if _shutting:
				_shutting = false
				_rest = REST_SECONDS
				closed.emit()
				return
			_take()
	elif _rest > 0.0:
		_rest -= delta
		return
	else: _swing = minf(1.0, _swing + delta / OPEN_SECONDS)
	_repaint()


## Ha cambiado el deck que se enseña: sus cartas, sus cuentas y los huecos de la espuma.
func _take() -> void:
	key = _next
	hovered = ""
	refresh()


func refresh() -> void:
	_deck = Data.deck(key) if key != "" else {}
	_cards = Data.sorted_cards(_deck)
	_hero = Data.hero(key, _deck)
	_counts = RivalDecks.counts(_deck)
	_hidden = key != "" and Data.hidden(key)
	_grid = _best_grid(_cards.size())
	enabled = key in Data.enabled()
	_valid = key != "" and Data.valid(key)
	_available = key != "" and Data.available(key)
	_waiting.clear()
	if not _hidden:
		for path in pictures():
			if not Assets.in_memory(path) and Assets.exists(path) and path not in _waiting: _waiting.append(path)
	_repaint()
	_rewrite()


## Las imagenes que necesita, en el orden en que se ven.
func pictures() -> Array[String]:
	var out: Array[String] = []
	if _hidden or key == "": return out
	for id: int in [_hero] + _cards:
		if id >= 0 and CardDB.picture_of(id) not in out: out.append(CardDB.picture_of(id))
	return out


func _repaint() -> void:
	for layer: Node2D in [_foam, _shadow, _lid, _bar]: layer.queue_redraw()


func _rewrite() -> void:
	_face.queue_redraw()
	_paper.render_target_update_mode = SubViewport.UPDATE_ONCE


# --- geometria ---------------------------------------------------------------------------------

## [columnas, filas, tamaño de la carta, paso]: hasta 40, los huecos de siempre; con mas, la cuadricula que las deja mas grandes.
static func _best_grid(count: int) -> Array:
	var best := []
	for rows in range(POCKETS.y, 10):
		var columns := POCKETS.x if count <= POCKETS.x * POCKETS.y else ceili(float(count) / rows)
		var pitch := Vector2(FOAM.size.x / columns, FOAM.size.y / rows)
		var wide := minf(pitch.x * 0.898, (pitch.y - 7.0) / RATIO)
		if best.is_empty() or wide > best[2].x: best = [columns, rows, Vector2(wide, wide * RATIO), pitch]
	return best


func card_rect(i: int) -> Rect2:
	var pitch: Vector2 = _grid[3]
	var cell := FOAM.position + Vector2(i % int(_grid[0]), i / int(_grid[0])) * pitch
	return Rect2(cell + (pitch - _grid[2]) / 2.0, _grid[2])


func spots() -> Dictionary:
	if key == "": return {}
	var out := {"toggle": Rect2(288, 560, 158, 28), "challenge": CHALLENGE}
	out.merge(BUTTONS[Data.is_mine(key)])
	return out


func usable(name: String) -> bool:
	match name:
		"challenge": return _valid
		"toggle": return _available
		"copy_edit": return not _hidden
	return true


func hit(at: Vector2) -> String:
	for name: String in spots():
		if spots()[name].has_point(at): return name
	if _hidden or moving(): return ""
	for i in _cards.size():
		if card_rect(i).grow(1.5).has_point(at): return "card_%d" % i
	return ""


func hover(name: String) -> void:
	if name == hovered: return
	var was_card := hovered.begins_with("card_")
	hovered = name
	_bar.queue_redraw()
	if was_card or name.begins_with("card_"):
		_foam.queue_redraw()
		_rewrite()


func set_focus(name: String) -> void:
	focus = name
	_bar.queue_redraw()


## Las esquinas de la tapa: la que va de la bisagra hacia el que mira, pasando por encima. Empieza por arriba a la
## izquierda de la lamina, en el sentido del reloj.
func _corners(swing: float) -> PackedVector2Array:
	var k := swing * swing * (3.0 - 2.0 * swing)
	var tilt := cos(PI * k)
	var far := HINGE + tilt * (REACH.y if tilt > 0.0 else REACH.x)
	var half := lerpf(254.0, 225.0, k) + sin(PI * k) * 36.0
	var near := [Vector2(288, HINGE), Vector2(786, HINGE)]
	if tilt > 0.0: return PackedVector2Array([near[0], near[1], Vector2(537 + half, far), Vector2(537 - half, far)])
	return PackedVector2Array([Vector2(537 - half, far), Vector2(537 + half, far), near[1], near[0]])


# --- dibujo ------------------------------------------------------------------------------------

func _draw_foam() -> void:
	var rid := _foam.get_canvas_item()
	var pitch: Vector2 = _grid[3]
	for i in int(_grid[0]) * int(_grid[1]):
		Metal.part(rid, "pocket", card_rect(i).grow(minf(1.6, pitch.x * 0.035)), Color(1, 1, 1, 0.92))
	var pointed := hovered.trim_prefix("card_").to_int() if hovered.begins_with("card_") else -1
	for i in _cards.size():
		if i != pointed: _draw_card(rid, i, card_rect(i))
	if pointed >= 0:
		var box := card_rect(pointed).grow(2.6)
		_draw_card(rid, pointed, box)
		_foam.draw_rect(box.grow(0.8), Color("7fe9ff"), false, 1.3)
	# Con la tapa bajando, el interior se queda a oscuras.
	if _swing < 1.0: _foam.draw_rect(Rect2(294, 214, 486, 306), Color(0, 0.01, 0.03, 0.8 * (1.0 - _swing)))


func _draw_card(rid: RID, i: int, box: Rect2) -> void:
	var path := BACK if _hidden else CardDB.picture_of(_cards[i])
	if path != BACK and not Assets.in_memory(path): return
	RenderingServer.canvas_item_add_rect(rid, Rect2(box.position + Vector2(0.9, 1.3), box.size), Color(0, 0, 0, 0.6))
	RenderingServer.canvas_item_add_texture_rect(rid, box, Assets.texture(path).get_rid())


func _draw_shadow() -> void:
	var quad := _corners(_swing)
	var box := Rect2(quad[0], Vector2.ZERO)
	for corner in quad: box = box.expand(corner)
	if absf(box.size.y) < 2.0: return
	_shadow.draw_texture_rect(Brush._box(), Rect2(box.position - Vector2(6, 2), box.size + Vector2(22, 8)), false, Color(0, 0.01, 0.03, 0.55))


func _draw_lid() -> void:
	var quad := _corners(_swing)
	var inside := quad[0].y < quad[3].y - 2.0 and quad[3].y <= HINGE + 0.1
	if absf(quad[0].y - quad[3].y) < 2.0: return
	var middle: Variant = Geometry2D.segment_intersects_segment(quad[0], quad[2], quad[1], quad[3])
	if middle == null: return
	var depths := PackedFloat32Array()
	for i in 4: depths.append(1.0 + quad[i].distance_to(middle) / quad[(i + 2) % 4].distance_to(middle))
	var metal := Metal.sheet("lid" if inside else "lid_out")
	var paint: ShaderMaterial = _lid.material
	paint.set_shader_parameter("metal", metal)
	paint.set_shader_parameter("written", inside)
	paint.set_shader_parameter("corners", quad)
	paint.set_shader_parameter("depths", depths)
	paint.set_shader_parameter("shade", lerpf(0.55, 1.0, _swing) if inside else 0.95 - 0.35 * sin(PI * _swing))
	_lid.draw_texture_rect(_paper.get_texture() if inside else metal, Rect2(0, 0, 1, 1), false)
	# Las bisagras van encima: las dibuja la barra, que no lleva este material.


func _draw_face() -> void:
	var rid := _face.get_canvas_item()
	_face.draw_rect(Rect2(Vector2.ZERO, LID_SIZE), Color.BLACK)
	_face.draw_texture_rect(Metal.sheet("lid"), Rect2(Vector2.ZERO, LID_SIZE), false)
	if key == "": return
	if hovered.begins_with("card_"): _write_card(rid, _cards[hovered.trim_prefix("card_").to_int()])
	else: _write_deck(rid)


func _portrait(id: int, center: Vector2, tall: float, turn: float) -> void:
	var size := Vector2(tall / RATIO, tall)
	var path := BACK if _hidden or id < 0 else CardDB.picture_of(id)
	if path != BACK and not Assets.in_memory(path): return
	_face.draw_set_transform(center, turn)
	_face.draw_texture_rect(Brush._box(), Rect2(-size / 2.0 - Vector2(4, 2), size + Vector2(13, 13)), false, Color(0, 0.01, 0.04, 0.8))
	_face.draw_texture_rect(Assets.texture(path), Rect2(-size / 2.0, size), false)
	_face.draw_set_transform(Vector2.ZERO)


func _write_deck(rid: RID) -> void:
	_portrait(_hero, Vector2(88, 95), 150.0, deg_to_rad(-4.0))
	Ink.words(rid, Texts.name_of(key).to_upper(), Vector2(200, 31), 27.0, Ink.WHITE, 0.0, 700, 288, Ink.GLOW)
	var mine := Data.is_mine(key)
	var main: int = _deck.get("main", []).size()
	var kind := Texts.text("yours") % main if mine else "%s · %s" % [Texts.text("with_yugi" if Data.short_name(key).begins_with("yk_") else "from_game"), Texts.text(Data.LEVELS[Data.level(key)])]
	Ink.words(rid, kind, Vector2(200, 56), 12.5, Ink.SKY, 0.0, 600, 288)
	var note := ""
	var tone := Color("c5dcf2")
	if mine and not _valid: note = Texts.amiss(main)
	elif not _available: note = Texts.text("waiting")
	elif _hidden: note = Texts.text("unseen")
	elif mine: note = Texts.text("own_note" if enabled else "out_note")
	else: note = Texts.about(key, _deck)
	if mine and not _valid: tone = Ink.GOLD
	Ink.words(rid, note, Vector2(200, 75), 11.0, tone, 0.0, 400, 288)
	for i in 3:
		var name: String = ["monsters", "spells", "traps"][i]
		var y := 102.3 + i * 26.0
		Ink.part(rid, "tray", Rect2(200, y - 9.3, 286, 18))
		Ink.words(rid, Texts.Shop.text(name), Vector2(208, y), 11.0, Ink.LINE, 0.0, 600, 62)
		Ink.words(rid, "?" if _hidden else str(_counts[i]), Vector2(480, y), 12.5, Ink.WHITE, 1.0, 700)
		for j in 20:
			var lit := not _hidden and j < roundi(_counts[i] / 2.0)
			_cell(rid, Rect2(276 + j * 9, y - 5.3, 7, 10), COLORS[name] if lit else Color("17304d"))


static func _cell(rid: RID, box: Rect2, color: Color) -> void:
	var a := box.position
	var b := box.end
	RenderingServer.canvas_item_add_polygon(rid, PackedVector2Array([a + Vector2(1.5, 0), Vector2(b.x - 1.5, a.y), Vector2(b.x, a.y + 1.5), b - Vector2(0, 1.5), b - Vector2(1.5, 0), Vector2(a.x + 1.5, b.y), Vector2(a.x, b.y - 1.5), a + Vector2(0, 1.5)]), PackedColorArray([color]))


func _write_card(rid: RID, id: int) -> void:
	var card := CardDB.by_id(id)
	_portrait(id, Vector2(75, 95), 166.0, 0.0)
	Ink.words(rid, CardDB.text(card, "names").strip_edges(), Vector2(146, 26), 17.0, Ink.WHITE, 0.0, 700, 342, Ink.GLOW)
	var monster: bool = card["category"] == "monster"
	var kind := CardDB.type_text(card).trim_prefix("[").trim_suffix("]")
	if monster: kind = " · ".join([str(Texts.Shop.text("level")) % int(card["level"]), kind, str(Texts.Shop.text("attributes").get(str(card["attribute"]), ""))])
	Ink.words(rid, kind, Vector2(146, 47), 11.0, Ink.SKY, 0.0, 600, 262 if monster else 342)
	if monster: Ink.words(rid, "%d / %d" % [card["atk"], card["defense"]], Vector2(488, 47), 12.5, Ink.WHITE, 1.0, 700)
	Ink.paragraph(rid, CardDB.text(card, "descriptions"), Vector2(146, 70), 10.8, 342.0, 8, 14.2, Color("cfe2f5"))


func _draw_bar() -> void:
	var rid := _bar.get_canvas_item()
	for x in [370.0, 704.0]: Metal.part(rid, "hinge", Rect2(x - 26, 199, 52, 10))
	if key == "": return
	var hot := func(name: String) -> bool: return (hovered == name or focus == name) and usable(name)
	var light := Color(1.3, 1.3, 1.3)
	Metal.part(rid, "switch_on" if enabled else "switch_off", SWITCH, light if hot.call("toggle") else Color.WHITE if usable("toggle") else Color(0.6, 0.6, 0.6))
	Ink.words(rid, Texts.text("on" if enabled else "off"), Vector2(328, 574.3), 11.0, Ink.GREEN if enabled else Color("8ea4bc"), 0.0, 600, 116)
	var buttons: Dictionary = BUTTONS[Data.is_mine(key)]
	for name: String in buttons:
		Ink.part(rid, "steel" if usable(name) else "buy_off", buttons[name], light if hot.call(name) else Color.WHITE)
		Ink.words(rid, Texts.text(name), buttons[name].get_center() + Vector2(0, 0.3), 10.5, Ink.INK if usable(name) else Color(Ink.SOFT, 0.5), 0.5, 600, buttons[name].size.x - 12)
	Ink.part(rid, "blue" if usable("challenge") else "buy_off", CHALLENGE, light if hot.call("challenge") else Color.WHITE)
	Ink.words(rid, Texts.text("challenge").to_upper(), CHALLENGE.get_center() + Vector2(0, 0.3), 12.5, Ink.WHITE if usable("challenge") else Ink.SOFT, 0.5, 700, CHALLENGE.size.x - 14)
	if focus != "": Metal.sheen(rid, spots()[focus] if focus != "toggle" else SWITCH.grow(4), 5.0, 0.0)
