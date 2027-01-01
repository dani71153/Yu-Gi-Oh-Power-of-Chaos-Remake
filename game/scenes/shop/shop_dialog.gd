extends Node2D
## Tienda de Kaiba: las ventanas que salen encima. «decks», elegir un mazo; «ask», vender las repetidas.

signal answered(value: String)           # "" = cerrada sin elegir

const Ink := preload("res://scenes/shop/shop_ink.gd")
const Store := preload("res://scenes/shop/shop_store.gd")
const Texts := preload("res://scenes/shop/shop_texts.gd")
const SIZES := {"decks": Vector2(540, 452), "ask": Vector2(400, 172)}
const ROWS := 8
const ROW := 46.0
const OPEN_SECONDS := 0.16

var kind := "decks"
var _rect := Rect2()
var _title := ""
var _text := ""
var _rows: Array[Dictionary] = []        # {"key", "name", "have", "all", "cost"}
var _buttons := {}                       # respuesta -> [letrero, rectangulo, pieza]
var _top := 0
var _hovered := ""
var _age := 0.0
var _closing := ""


## Lista de mazos. `rows`: {"key", "name", "have", "all", "cost"}; vacia, solo se lee `note`.
func list(title: String, rows: Array[Dictionary], note: String) -> void:
	kind = "decks"
	_title = title
	_rows = rows
	_text = note
	_lay()


func ask(title: String, text: String, yes: String, no: String) -> void:
	kind = "ask"
	_title = title
	_text = text
	_lay()
	var y := _rect.end.y - 50.0
	if yes == "": _buttons["no"] = [no, Rect2(_rect.get_center().x - 80, y, 160, 26), "steel"]
	else:
		_buttons["no"] = [no, Rect2(_rect.position.x + 28, y, 130, 26), "steel"]
		_buttons["yes"] = [yes, Rect2(_rect.end.x - 218, y, 190, 26), "blue"]


func _lay() -> void:
	_rect = Rect2((Vector2(800, 600) - SIZES[kind]) / 2.0, SIZES[kind])
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func advance(delta: float) -> void:
	_age += delta
	queue_redraw()
	if _closing != "" and _age >= OPEN_SECONDS * 0.7: answered.emit("" if _closing == "-" else _closing)


func _close(value: String) -> void:
	if _closing != "": return
	_closing = value if value != "" else "-"
	_age = 0.0
	Audio.play_sfx("kaiba/voice/internal/%s.wav" % ("return" if value in ["", "no"] else "decide"))


func _row_rect(i: int) -> Rect2:
	return Rect2(_rect.position + Vector2(26, 52 + i * ROW), Vector2(488, 40))


func _hit(at: Vector2) -> String:
	for name: String in _buttons:
		if _buttons[name][1].has_point(at): return name
	for i in mini(ROWS, _rows.size() - _top):
		if _row_rect(i).has_point(at): return "row_%d" % (i + _top)
	return "" if _rect.has_point(at) else "out"


func input(event: InputEvent, at: Vector2) -> void:
	if _closing != "": return
	if event is InputEventMouseMotion: _hovered = _hit(at)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_WHEEL_UP: _top = maxi(0, _top - 1)
			MOUSE_BUTTON_WHEEL_DOWN: _top = clampi(_top + 1, 0, maxi(0, _rows.size() - ROWS))
			MOUSE_BUTTON_RIGHT: _close("")
			MOUSE_BUTTON_LEFT:
				var name := _hit(at)
				if name.begins_with("row_"): _close(_rows[name.trim_prefix("row_").to_int()]["key"])
				elif name == "out": _close("")
				elif name != "": _close(name)
	elif event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE: _close("")
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER] and _buttons.has("yes"): _close("yes")
		elif event.keycode == KEY_UP: _top = maxi(0, _top - 1)
		elif event.keycode == KEY_DOWN: _top = clampi(_top + 1, 0, maxi(0, _rows.size() - ROWS))


func _draw() -> void:
	var k := clampf(_age / OPEN_SECONDS, 0.0, 1.0)
	k = 1.0 - k if _closing != "" else 1.0 - pow(1.0 - k, 3.0)
	modulate.a = k
	draw_rect(Rect2(0, 0, 800, 600), Color(0.0, 0.01, 0.03, 0.72))
	var rid := get_canvas_item()
	draw_texture_rect(Ink.sheet("panel_" + kind), _rect.grow(Ink.PAD), false)
	Ink.words(rid, _title, Vector2(400, _rect.position.y + 20.5), 13.5, Color("dff3ff"), 0.5, 700, _rect.size.x * 0.5, Ink.GLOW)
	for name: String in _buttons:
		var button: Array = _buttons[name]
		Ink.part(rid, button[2], button[1], Color(1.25, 1.25, 1.25) if _hovered == name else Color.WHITE)
		Ink.words(rid, button[0], button[1].get_center() + Vector2(0, 0.3), 11.5, Ink.WHITE, 0.5, 700, button[1].size.x - 14)
	if kind == "ask" or _rows.is_empty():
		var lines := Ink.lines_of(_text, 11.0, _rect.size.x - 76, 4, 600)
		var y := _rect.position.y + 83.0 if kind == "ask" else _rect.get_center().y + 20.0
		for i in lines.size(): Ink.words(rid, lines[i], Vector2(400, y + (i - (lines.size() - 1) / 2.0) * 16.0), 11.0, Ink.LINE, 0.5)
	for i in mini(ROWS, _rows.size() - _top):
		var row := _rows[i + _top]
		var box := _row_rect(i)
		var hot := _hovered == "row_%d" % (i + _top)
		Ink.part(rid, "row", box, Color(1.5, 1.5, 1.5) if hot else Color.WHITE)
		var done: bool = row["have"] >= row["all"]
		Ink.words(rid, row["name"], box.position + Vector2(16, 20.3), 13.0, Ink.WHITE, 0.0, 700, 250)
		Ink.words(rid, str(Texts.text("of")) % [row["have"], row["all"]], box.position + Vector2(352, 20.3), 11.5, Ink.GREEN if done else Ink.SOFT, 1.0, 700)
		if done: Ink.words(rid, Texts.text("deck_done"), box.position + Vector2(472, 20.3), 9.5, Ink.GREEN, 1.0, 700, 105)
		else:
			var wide := Ink.words(rid, Ink.number(row["cost"]), box.position + Vector2(472, 20.3), 12.5, Ink.WHITE, 1.0, 700)
			Ink.coin(rid, box.position + Vector2(472 - wide - 11, 20), 5.4)
	if _rows.size() > ROWS:              # por donde va la lista
		var track := Rect2(_rect.end.x - 21, _rect.position.y + 54, 3, ROWS * ROW - 10)
		draw_rect(track, Color(0.2, 0.5, 0.8, 0.35))
		draw_rect(Rect2(track.position + Vector2(0, track.size.y * _top / _rows.size()), Vector2(3, track.size.y * ROWS / _rows.size())), Color("7fe3ff"))
