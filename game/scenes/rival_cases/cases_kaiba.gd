extends Node2D
## «Los maletines»: los decks de la IA de Kaiba, que se abre desde Configuracion > Kaiba > Rival. Cada deck es un
## maletin de la estanteria; el elegido se abre a la derecha con sus cartas. Se pueden poner en juego o quitar, retar
## a uno en concreto y hacer otros para que Kaiba los juegue.
##   cases_data.gd    los decks: del juego, del jugador, en juego y ya vistos
##   cases_shelf.gd   la estanteria              cases_open.gd   el maletin abierto, su tapa y sus botones
##   cases_metal.gd   piezas de metal            cases_texts.gd  letreros y la frase de cada deck
## El editor es scenes/deck_editor/rival_deck_editor_kaiba.gd.

signal challenge_requested(key: String)

const Ink := preload("res://scenes/shop/shop_ink.gd")
const Brush := preload("res://scenes/shop/shop_brush.gd")
const Dialog := preload("res://scenes/shop/shop_dialog.gd")
const Metal := preload("res://scenes/rival_cases/cases_metal.gd")
const Data := preload("res://scenes/rival_cases/cases_data.gd")
const Texts := preload("res://scenes/rival_cases/cases_texts.gd")
const Shelf := preload("res://scenes/rival_cases/cases_shelf.gd")
const Open := preload("res://scenes/rival_cases/cases_open.gd")
const BOARD := Vector2(800, 600)
const TABS := ["all", "original", "mine"]
const HIDE := Rect2(6, 7, 268, 24)
const HIDE_SWITCH := Rect2(238, 12, 28, 14)
const SPOTS := {"close": Rect2(762, 9, 24, 22), "hide": HIDE, "all": Rect2(14, 44, 81, 18), "original": Rect2(99, 44, 81, 18), "mine": Rect2(184, 44, 81, 18),
	"create": Rect2(16, 560, 120, 26), "import": Rect2(144, 560, 120, 26)}

var selected := ""                       # el que se enseña al abrir; lo fija el editor al volver
var _filter := "all"
var _hovered := ""
var _focus := ""                         # boton con foco de teclado; "" = la estanteria
var _keyboard := false
var _pulling := false                    # se arrastra la barra de la estanteria
var _challenged := false
var _backdrop := ColorRect.new()
var _stage := Node2D.new()
var _room := Node2D.new()
var _clip := Control.new()
var _shelf := Shelf.new()
var _over := Node2D.new()
var _case := Open.new()
var _dialog: Dialog


func _ready() -> void:
	z_index = 5
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_backdrop.color = Color("070d18")
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)
	add_child(_stage)
	_room.draw.connect(_draw_room)
	_over.draw.connect(_draw_over)
	_clip.position = Shelf.HOLE.position
	_clip.size = Shelf.HOLE.size
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shelf.position = -Shelf.HOLE.position
	_clip.add_child(_shelf)
	for node: CanvasItem in [_room, _clip, _over, _case]: _stage.add_child(node)
	_case.closed.connect(_go)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_fill()
	if selected not in _shelf.keys: selected = _shelf.keys[0] if not _shelf.keys.is_empty() else ""
	_choose(selected, true)
	Audio.play_sfx("kaiba/voice/internal/card_open.wav")


func _exit_tree() -> void:
	Assets.cool()
	Ink.release()
	Brush.release()


func _layout() -> void:
	var screen := get_viewport_rect().size
	_backdrop.size = screen
	var factor := minf(screen.x / BOARD.x, screen.y / BOARD.y)
	_stage.scale = Vector2(factor, factor)
	_stage.position = (screen - BOARD * factor) / 2.0
	_case.fit(factor * get_viewport().get_final_transform().get_scale().x)


func _process(delta: float) -> void:
	if _dialog != null:
		_dialog.advance(delta)
		return
	_shelf.advance(delta)
	_over.queue_redraw()
	_case.advance(delta)


# --- que se enseña -----------------------------------------------------------------------------

func _group(filter: String) -> Array[String]:
	match filter:
		"original": return Data.originals()
		"mine": return Data.mine()
	return Data.all()


func _fill() -> void:
	_shelf.keys = _group(_filter)
	_shelf.enabled = Data.enabled()
	for key in _shelf.keys:
		if not _shelf.covers.has(key) or Data.is_mine(key): _shelf.covers[key] = Data.cover(key, Data.deck(key))
	_shelf.scroll(0)
	_room.queue_redraw()


func _choose(key: String, jump := false) -> void:
	selected = key
	_shelf.selected = key
	_shelf.reveal(jump)
	_case.show_deck(key)
	_ask()


## Pide primero las cartas del maletin elegido y las ventanas que se ven; luego, las demas ventanas.
func _ask() -> void:
	var paths: Array[String] = []
	for id: int in _shelf.visible_covers(): paths.append(CardDB.picture_of(id))
	if selected != "" and not Data.hidden(selected):
		for id in Data.sorted_cards(Data.deck(selected)): paths.append(CardDB.picture_of(id))
	for key in _shelf.keys:
		if not Data.hidden(key): paths.append(CardDB.picture_of(_shelf.covers[key]))
	_shelf.awaited = paths.filter(func(path: String) -> bool: return not Assets.in_memory(path)).size()
	if _shelf.awaited > 0:
		Assets.cool()
		Assets.warm(paths)


func _spots() -> Dictionary:
	var out := SPOTS.duplicate()
	out.merge(_case.spots())
	return out


func _hit(at: Vector2) -> String:
	for name: String in SPOTS:
		if SPOTS[name].has_point(at): return name
	if Shelf.TRACK.grow(4).has_point(at) and _shelf.lines() > Shelf.ROWS: return "track"
	var found: String = _shelf.hit(at)
	return found if found != "" else _case.hit(at)


func _hover(name: String) -> void:
	if name == _hovered: return
	_hovered = name
	var case_mine := name.begins_with("case_") or name.begins_with("switch_")
	if _shelf.hovered != (name if case_mine else ""):
		_shelf.hovered = name if case_mine else ""
		_shelf.queue_redraw()
	_case.hover(name if not case_mine and not SPOTS.has(name) else "")
	_room.queue_redraw()


# --- acciones ----------------------------------------------------------------------------------

func _press(name: String) -> void:
	if name.begins_with("card_") or name == "track" or _challenged: return
	if name.begins_with("case_"):
		var key := _shelf.keys[name.trim_prefix("case_").to_int()]
		if key == selected: return
		Audio.play_sfx("kaiba/voice/internal/decide.wav")
		_choose(key)
		return
	if name.begins_with("switch_"):
		_toggle(_shelf.keys[name.trim_prefix("switch_").to_int()])
		return
	if not SPOTS.has(name) and not _case.usable(name):
		Audio.play_sfx("kaiba/voice/internal/unable.wav")
		return
	match name:
		"close": _leave()
		"hide":
			LauncherSettings.rival_hidden = not LauncherSettings.rival_hidden
			LauncherSettings.save_preferences()
			Audio.play_sfx("kaiba/voice/internal/decide.wav")
			_case.refresh()
			_shelf.queue_redraw()
			_room.queue_redraw()
			_ask()
		"all", "original", "mine":
			_filter = name
			_fill()
			_shelf.scroll_to(0, true)
			Audio.play_sfx("kaiba/voice/internal/decide.wav")
			if selected not in _shelf.keys: _choose(_shelf.keys[0] if not _shelf.keys.is_empty() else "")
			else: _shelf.reveal(true)
		"create", "import": _open_editor("", Texts.text("default_name"), {}, name == "import")
		"edit": _open_editor(selected, Texts.name_of(selected), Data.deck(selected))
		"copy_edit": _open_editor("", Texts.text("copy_name") % Texts.name_of(selected), Data.deck(selected))
		"delete": _ask_delete()
		"toggle": _toggle(selected)
		"challenge":
			_challenged = true
			Audio.play_sfx("kaiba/voice/internal/decide.wav")
			_case.shut()


func _toggle(key: String) -> void:
	if key == "" or not Data.available(key):
		Audio.play_sfx("kaiba/voice/internal/unable.wav")
		return
	Data.set_enabled(key, key not in Data.enabled())
	Audio.play_sfx("kaiba/voice/internal/cursor.wav")
	_shelf.enabled = Data.enabled()
	_shelf.queue_redraw()
	if key == selected and _case.key == key: _case.refresh()


## La tapa ya esta cerrada: al duelo. Si queda uno a medias y se cancela, el maletin se vuelve a abrir.
func _go() -> void:
	_challenged = false
	challenge_requested.emit(selected)


## El deck nuevo no existe hasta que se guarda en el editor.
func _open_editor(key: String, deck_name: String, contents: Dictionary, importing := false) -> void:
	Audio.play_sfx("kaiba/voice/internal/decide.wav")
	Game.open_kaiba_rival_deck_editor(key, deck_name.left(Data.NAME_MAX), contents, importing)


func _ask_delete() -> void:
	_dialog = Dialog.new()
	_dialog.ask(Texts.text("delete").to_upper(), Texts.text("delete_ask") % Texts.name_of(selected), Texts.text("delete"), Texts.text("cancel"))
	_dialog.answered.connect(func(value: String) -> void:
		_dialog.queue_free()
		_dialog = null
		if value != "yes": return
		var at := _shelf.keys.find(selected)
		Data.remove(selected)
		_fill()
		_choose(_shelf.keys[mini(at, _shelf.keys.size() - 1)] if not _shelf.keys.is_empty() else ""))
	_stage.add_child(_dialog)


func _leave() -> void:
	Audio.play_sfx("kaiba/voice/internal/return.wav")
	queue_free()


# --- entrada -----------------------------------------------------------------------------------

## Todo lo que ocurre mientras esta abierta es suyo: ni el panel ni el selector lo reciben.
func _input(event: InputEvent) -> void:
	if is_queued_for_deletion(): return
	var at := Vector2(-1, -1)
	if event is InputEventMouse: at = _stage.get_global_transform_with_canvas().affine_inverse() * event.position
	if _dialog != null: _dialog.input(event, at)
	elif event is InputEventMouseMotion:
		_use_keyboard(false)
		if _pulling: _shelf.scroll_to(_shelf.line_at(at.y))
		_hover(_hit(at))
	elif event is InputEventMouseButton: _mouse(event, at)
	elif event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion: _key(event)
	if is_inside_tree(): get_viewport().set_input_as_handled()


func _mouse(event: InputEventMouseButton, at: Vector2) -> void:
	if not event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and _pulling:
			_pulling = false
			_ask()
		return
	_hover(_hit(at))
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			_shelf.scroll(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
			_hover(_hit(at))
		MOUSE_BUTTON_RIGHT: _leave()
		MOUSE_BUTTON_LEFT:
			if _hovered == "track":
				_pulling = true
				_shelf.scroll_to(_shelf.line_at(at.y))
			elif _hovered != "": _press(_hovered)


## Flechas: la estanteria. Tab: los botones. Intro: pone en juego el elegido, o pulsa el boton con foco.
func _key(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"): _leave()
	elif event.is_action_pressed("ui_focus_next", true) or event.is_action_pressed("ui_focus_prev", true):
		var order: Array = [""] + _spots().keys().filter(func(name: String) -> bool: return SPOTS.has(name) or _case.usable(name))
		var step := -1 if event.is_action_pressed("ui_focus_prev", true) else 1
		_use_keyboard(true, order[wrapi(order.find(_focus) + step, 0, order.size())])
	elif event.is_action_pressed("ui_accept"):
		if _focus != "": _press(_focus)
		else: _toggle(selected)
	else:
		var step := 0
		for pair: Array in [["ui_left", -1], ["ui_right", 1], ["ui_up", -2], ["ui_down", 2]]:
			if event.is_action_pressed(pair[0], true): step = pair[1]
		if step == 0 or _shelf.keys.is_empty(): return
		_use_keyboard(true)
		var at := _shelf.keys.find(selected) + step
		if at >= 0 and at < _shelf.keys.size(): _choose(_shelf.keys[at])


func _use_keyboard(on: bool, name := "") -> void:
	if _keyboard == on and _focus == name: return
	_keyboard = on
	_focus = name
	_shelf.focused = on and name == ""
	_shelf.queue_redraw()
	_case.set_focus(name if name != "" and not SPOTS.has(name) else "")
	_room.queue_redraw()


# --- dibujo ------------------------------------------------------------------------------------

func _draw_room() -> void:
	var rid := _room.get_canvas_item()
	# En una pantalla ancha, la pared sigue a los lados: la misma, en espejo.
	var side := maxf(0.0, _stage.position.x / _stage.scale.x)
	if side > 0.5:
		for left in [true, false]:
			_room.draw_set_transform(Vector2(0 if left else 1600, 0), 0.0, Vector2(-1, 1))
			_room.draw_texture_rect_region(Metal.sheet("wall"), Rect2(0 if left else 800 - side, 0, side, 600),
				Rect2(0 if left else (800 - side) * Ink.SCALE, 0, side * Ink.SCALE, 600 * Ink.SCALE))
		_room.draw_set_transform(Vector2.ZERO)
	_room.draw_texture_rect(Metal.sheet("room"), Rect2(Vector2.ZERO, BOARD), false)
	Ink.words(rid, Texts.text("title").to_upper(), Vector2(500, 20.5), 13.5, Color("dff3ff"), 0.5, 700, 380, Ink.GLOW)
	var on := LauncherSettings.rival_hidden
	Ink.words(rid, Texts.text("hide"), Vector2(18, 19.4), 10.0, Ink.GREEN if on else Ink.SOFT, 0.0, 600, 210)
	Metal.part(rid, "switch_on" if on else "switch_off", HIDE_SWITCH, Color(1.3, 1.3, 1.3) if _hovered == "hide" else Color.WHITE)
	for tab: String in TABS:
		var box: Rect2 = SPOTS[tab]
		if _filter == tab: Metal.part(rid, "tab_on", box)
		var count := _group(tab).size()
		Ink.words(rid, "%s %d" % [Texts.text(tab), count] if count > 0 else Texts.text(tab), box.get_center() + Vector2(0, 0.4), 9.0, Ink.WHITE if _filter == tab else Color("9fc4e8"), 0.5, 600, 72)
	for name: String in ["create", "import"]: Ink.words(rid, Texts.text(name), SPOTS[name].get_center() + Vector2(0, 0.3), 10.0, Ink.INK, 0.5, 600, 106)
	for cross: Array in [[Vector2(769, 15), Vector2(779, 25)], [Vector2(779, 15), Vector2(769, 25)]]: _room.draw_line(cross[0], cross[1], Color("10233c"), 2.3, true)
	for name: String in [_hovered, _focus]:
		if SPOTS.has(name) and name != "hide": Metal.sheen(rid, SPOTS[name], 5.0 if name in TABS + ["close"] else 6.0, 0.0 if name == _focus else 0.16)
	if _focus == "hide": Metal.sheen(rid, HIDE_SWITCH.grow(3), 5.0, 0.0)


func _draw_over() -> void:
	_shelf.draw_track(_over.get_canvas_item())
