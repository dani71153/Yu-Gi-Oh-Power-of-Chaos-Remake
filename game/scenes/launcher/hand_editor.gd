extends Node2D
## Editor de la mano "Personalizado" (solo Yugi en PC). La mesa, la camara y la colocacion de las
## cartas son las del duelo (DuelGeometry, DuelCamera); los controles ocupan el sitio del detalle.

const LauncherStyle = preload("res://scenes/launcher/launcher_style.gd")
const PhaseBar = preload("res://scenes/duel/duel_phase_bar.gd")
const BOARD := Vector2(800, 600)
const PANEL_WIDTH := 230.0
const GOLD := Color(1.0, 0.82, 0.3)
const GOLD_LIGHT := Color(1.0, 0.95, 0.7)
const GOLD_DARK := Color(0.42, 0.27, 0.06)
const INK := Color(0.96, 0.93, 0.85)
const MUTED := Color(0.73, 0.67, 0.8)
const COUNTS := [6, 10]
const RIVAL_COUNT := 5
## Deslizadores: {clave: [y, minimo, maximo, paso]}. La altura es la parte visible de la carta.
const SLIDERS := {
	"size": [149.0, DuelGeometry.CUSTOM_SIZE.x, DuelGeometry.CUSTOM_SIZE.y, 0.01],
	"tilt": [228.0, DuelGeometry.CUSTOM_TILT.x, DuelGeometry.CUSTOM_TILT.y, 1.0],
	"height": [307.0, DuelGeometry.CUSTOM_HEIGHT.x, DuelGeometry.CUSTOM_HEIGHT.y, 0.01],
}
const BUTTONS := {
	"master": Rect2(18, 92, 94, 30), "links": Rect2(118, 92, 94, 30),
	"few": Rect2(18, 412, 94, 30), "many": Rect2(118, 412, 94, 30),
	"save": Rect2(18, 488, 194, 32), "reset": Rect2(18, 526, 94, 30), "cancel": Rect2(118, 526, 94, 30),
}
const ORDER := ["master", "links", "size", "tilt", "height", "few", "many", "save", "reset", "cancel"]
## Mismo orden que los textos: es, en, de, fr, it, ja.
const LANGUAGES := ["s", "e", "g", "f", "i", "j"]
const TEXT := {
	"title": ["Tu mano", "Your hand", "Deine Hand", "Votre main", "La tua mano", "手札"],
	"from": ["Partir de", "Start from", "Vorlage", "Partir de", "Parti da", "元にする"],
	"size": ["Tamaño", "Size", "Größe", "Taille", "Dimensione", "大きさ"],
	"size_lo": ["Pequeñas", "Small", "Klein", "Petites", "Piccole", "小"],
	"size_hi": ["Grandes", "Large", "Groß", "Grandes", "Grandi", "大"],
	"tilt": ["Inclinación", "Tilt", "Neigung", "Inclinaison", "Inclinazione", "傾き"],
	"tilt_lo": ["Rectas", "Straight", "Gerade", "Droites", "Dritte", "まっすぐ"],
	"tilt_hi": ["Abanico", "Fan", "Fächer", "Éventail", "Ventaglio", "扇形"],
	"height": ["Altura", "Height", "Höhe", "Hauteur", "Altezza", "高さ"],
	"height_lo": ["Escondidas", "Hidden", "Verdeckt", "Cachées", "Nascoste", "隠す"],
	"height_hi": ["A la vista", "In view", "Sichtbar", "Visibles", "In vista", "見せる"],
	"preview": ["Ver con", "Preview with", "Vorschau mit", "Aperçu avec", "Anteprima con", "表示枚数"],
	"few": ["6 cartas", "6 cards", "6 Karten", "6 cartes", "6 carte", "6枚"],
	"many": ["10 cartas", "10 cards", "10 Karten", "10 cartes", "10 carte", "10枚"],
	"save": ["Guardar", "Save", "Speichern", "Enregistrer", "Salva", "保存"],
	"reset": ["Restablecer", "Reset", "Zurücksetzen", "Réinitialiser", "Ripristina", "リセット"],
	"cancel": ["Cancelar", "Cancel", "Abbrechen", "Annuler", "Annulla", "キャンセル"],
}

var _values := {}
var _count: int = COUNTS[0]
var _hover := ""
var _dragging := ""
var _focus := ""              # solo con teclado
var _pointer := Vector2.INF   # coordenadas de la mesa
var _backdrop := ColorRect.new()
var _stage := Node2D.new()
var _hands := Node2D.new()
var _panel := Node2D.new()
var _title := Label.new()
var _cards: Array = [[], []]  # sprites de [propia, rival]
var _faces: Array[int] = []
var _font := ThemeDB.fallback_font


func _ready() -> void:
	z_index = 5
	_values = {"size": LauncherSettings.hand_size, "tilt": LauncherSettings.hand_tilt, "height": LauncherSettings.hand_height}
	DuelCamera.style = DuelCamera.STYLES.get(LauncherSettings.camera, {})
	_backdrop.color = Color(0.02, 0.012, 0.04)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_backdrop)
	add_child(_stage)
	_build_board()
	_stage.add_child(_panel)
	_panel.z_index = 2
	_panel.draw.connect(_draw_panel)
	_title.position = Vector2(18, 16)
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title.add_theme_font_override("font", LauncherStyle.title_font())
	_title.add_theme_font_size_override("font_size", 23)
	_title.material = LauncherStyle.gold_text_material(LauncherStyle.title_font(), 23)
	_title.text = _text("title")
	_panel.add_child(_title)
	get_viewport().size_changed.connect(_layout)
	_layout()
	_apply()
	_deal()


func _exit_tree() -> void:
	DuelGeometry.hand_style = []
	DuelCamera.style = {}


func _text(key: String) -> String:
	var language := LANGUAGES.find(Assets.lang)
	return TEXT[key][1 if language < 0 else language]


func _layout() -> void:
	var screen := get_viewport_rect().size
	_backdrop.size = screen
	var factor := minf(screen.x / BOARD.x, screen.y / BOARD.y)
	_stage.scale = Vector2(factor, factor)
	_stage.position = (screen - BOARD * factor) / 2.0


func _build_board() -> void:
	var field := Sprite2D.new()
	field.texture = Assets.texture("yugi/duel/field/fie_normal.png")
	field.centered = false
	field.position = DuelCamera.FIELD.position
	_stage.add_child(DuelCamera.tilt_field(field) if DuelCamera.enabled() else field)
	var board := Node2D.new()
	_stage.add_child(board)
	for p in 2:
		var pile := _card(-1)
		if pile == null: continue
		pile.scale = DuelGeometry.FIELD_SIZE / pile.texture.get_size()
		pile.position = DuelGeometry.DECK[p]
		board.add_child(pile)
	var bar: Node2D = null
	if LauncherSettings.centered_phase_bar:
		bar = PhaseBar.new()
		bar.set_state(0, 2, 0x80, 0x200, -1, 1)
		_stage.add_child(bar)
	if DuelCamera.enabled():
		var camera := DuelCamera.new()
		camera.board = board
		camera.phase_bar = bar
		_stage.add_child(camera)
	# Las cartas de los bordes no asoman fuera de los 800x600 ni sobre los controles.
	var clip := Control.new()
	clip.clip_contents = true
	clip.position = Vector2(PANEL_WIDTH, 0)
	clip.size = BOARD - clip.position
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hands.position = -clip.position
	clip.add_child(_hands)
	_stage.add_child(clip)
	var deck: Variant = Assets.read_json("yugi/file/starter_deck.json")
	for id in (deck.get("main", []) if deck is Dictionary else []):
		if int(id) not in _faces: _faces.append(int(id))


func _card(id: int) -> Sprite2D:
	var texture: Texture2D = CardDB.card_texture(id) if id >= 0 else Assets.texture("common/card/card_ura.png")
	if texture == null: return null
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return sprite


## Reparte las manos de la vista previa ya en su sitio.
func _deal() -> void:
	for node in _hands.get_children(): node.free()
	_cards = [[], []]
	for p in [1, 0]:
		var count: int = _count if p == 0 else RIVAL_COUNT
		for i in count:
			var sprite := _card(_faces[i % _faces.size()] if p == 0 and not _faces.is_empty() else -1)
			if sprite == null: continue
			sprite.position = DuelGeometry.hand(p, i, count)
			_hands.add_child(sprite)
			_cards[p].append(sprite)
	_pose(1.0)


func _apply() -> void:
	DuelGeometry.hand_style = DuelGeometry.custom_hand(_values["size"], _values["tilt"], _values["height"])
	_panel.queue_redraw()


func _process(delta: float) -> void:
	_pose(1.0 - exp(-delta * 16.0))


## Carta propia bajo el puntero, por su sitio en reposo, como en el duelo.
func _raised_card() -> int:
	if _dragging != "" or _pointer.x < PANEL_WIDTH: return -1
	var count: int = _cards[0].size()
	for i in range(count - 1, -1, -1):
		var at := DuelGeometry.hand(0, i, count)
		var pose := DuelGeometry.hand_pose(at)
		var size := DuelGeometry.HAND_SIZE * float(pose[0])
		if Rect2(-size / 2.0, size).has_point((_pointer - at).rotated(-float(pose[1]))): return i
	return -1


func _pose(weight: float) -> void:
	var raised := _raised_card()
	for p in 2:
		var count: int = _cards[p].size()
		for i in count:
			var sprite: Sprite2D = _cards[p][i]
			var up: bool = p == 0 and i == raised
			sprite.z_index = int(up)
			sprite.position = sprite.position.lerp(DuelGeometry.hand(p, i, count, up), weight)
			var pose := DuelGeometry.hand_pose(sprite.position)
			sprite.scale = DuelGeometry.HAND_SIZE * float(pose[0]) / sprite.texture.get_size()
			sprite.rotation = float(pose[1]) + (PI if p == 1 else 0.0)


# --- controles ------------------------------------------------------------------------------

## Valores que se pueden usar; los de la altura dependen del tamaño y la inclinacion.
func _limits(key: String) -> Vector2:
	if key == "height": return DuelGeometry.custom_height_range(_values["size"], _values["tilt"])
	return Vector2(SLIDERS[key][1], SLIDERS[key][2])


func _shown(key: String) -> float:
	var limits := _limits(key)
	return clampf(_values[key], limits.x, limits.y)


func _set_value(key: String, value: float) -> void:
	var limits := _limits(key)
	_values[key] = clampf(snappedf(value, SLIDERS[key][3]), limits.x, limits.y)
	_apply()


func _track(key: String) -> Rect2:
	return Rect2(18, float(SLIDERS[key][0]) + 27.0, 194, 6)


func _set_from_pointer(key: String, x: float) -> void:
	var track := _track(key)
	_set_value(key, lerpf(SLIDERS[key][1], SLIDERS[key][2], clampf((x - track.position.x) / track.size.x, 0.0, 1.0)))


func _load_preset(preset: String) -> void:
	_values = DuelGeometry.CUSTOM_PRESETS[preset].duplicate()
	_apply()


func _matches(preset: String) -> bool:
	for key in _values:
		if not is_equal_approx(_values[key], DuelGeometry.CUSTOM_PRESETS[preset][key]): return false
	return true


func _hit(at: Vector2) -> String:
	for key: String in BUTTONS:
		if BUTTONS[key].has_point(at): return key
	for key: String in SLIDERS:
		if _track(key).grow_individual(9, 11, 9, 11).has_point(at): return key
	return ""


func _press(key: String) -> void:
	match key:
		"master", "links":
			_load_preset(key)
		"few", "many":
			_count = COUNTS[0 if key == "few" else 1]
			_deal()
		"reset":
			_load_preset("master")
		"save":
			LauncherSettings.hand_size = _values["size"]
			LauncherSettings.hand_tilt = _values["tilt"]
			LauncherSettings.hand_height = _shown("height")
			LauncherSettings.save_preferences()
			_close()
		"cancel":
			_close()


func _close() -> void:
	queue_free()


## Todo lo que ocurre mientras esta abierto es suyo: ni el panel ni el selector lo reciben.
func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_pointer = _stage.get_global_transform_with_canvas().affine_inverse() * event.position
		if event is InputEventMouseMotion:
			_focus = ""
			_hover = _hit(_pointer)
			if _dragging != "": _set_from_pointer(_dragging, _pointer.x)
		elif event.button_index == MOUSE_BUTTON_LEFT and not is_queued_for_deletion():
			_dragging = ""
			if event.pressed:
				var key := _hit(_pointer)
				if key in SLIDERS:
					_dragging = key
					_set_from_pointer(key, _pointer.x)
				elif key != "":
					_press(key)
		_panel.queue_redraw()
	elif is_queued_for_deletion():
		pass
	elif event.is_action_pressed("ui_cancel"):
		_close()
	elif event.is_action_pressed("ui_up", true) or event.is_action_pressed("ui_down", true):
		var step := 1 if event.is_action_pressed("ui_down", true) else -1
		_focus = ORDER[wrapi(ORDER.find(_focus) + step, 0, ORDER.size())] if _focus != "" else ORDER[0]
		_panel.queue_redraw()
	elif event.is_action_pressed("ui_left", true) or event.is_action_pressed("ui_right", true):
		var step := 1 if event.is_action_pressed("ui_right", true) else -1
		if _focus in SLIDERS:
			_set_value(_focus, _shown(_focus) + step * float(SLIDERS[_focus][3]))
	elif event.is_action_pressed("ui_accept") and _focus in BUTTONS:
		_press(_focus)
	get_viewport().set_input_as_handled()


# --- dibujo ---------------------------------------------------------------------------------

func _draw_panel() -> void:
	_panel.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(PANEL_WIDTH, 0), Vector2(PANEL_WIDTH, 600), Vector2(0, 600)]),
		PackedColorArray([Color("1a1029"), Color("1a1029"), Color("0c0717"), Color("0c0717")]))
	_panel.draw_rect(Rect2(PANEL_WIDTH - 2, 0, 2, 600), Color("c9962f"))
	_label(_text("from"), Vector2(18, 80), 11, MUTED)
	_button("master", "Master Duel", _matches("master"))
	_button("links", "Duel Links", _matches("links"))
	for key: String in SLIDERS: _draw_slider(key)
	_label(_text("preview"), Vector2(18, 400), 11, MUTED)
	for key: String in ["few", "many"]: _button(key, _text(key), _count == COUNTS[0 if key == "few" else 1])
	for key: String in ["save", "reset", "cancel"]: _button(key, _text(key), false)


func _hot(key: String) -> bool:
	return _hover == key or _focus == key or _dragging == key


func _label(text: String, left_mid: Vector2, size: int, color: Color, font: Font = null) -> void:
	if font == null: font = _font
	_panel.draw_string(font, left_mid + Vector2(0, (font.get_ascent(size) - font.get_descent(size)) / 2.0), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _label_right(text: String, right_mid: Vector2, size: int, color: Color, font: Font = null) -> void:
	var width := (font if font != null else _font).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_label(text, right_mid - Vector2(width, 0), size, color, font)


func _button(key: String, text: String, selected: bool) -> void:
	var rect: Rect2 = BUTTONS[key]
	var box := StyleBoxFlat.new()
	box.set_corner_radius_all(6)
	box.set_border_width_all(2 if _focus == key else 1)
	var ink := INK
	if key == "save":
		box.bg_color = GOLD.lightened(0.25) if _hot(key) else GOLD
		box.border_color = Color.WHITE if _focus == key else GOLD_LIGHT
		ink = Color(0.14, 0.086, 0.04)
	else:
		box.bg_color = Color("2a1c44") if _hot(key) else Color("130c22")
		box.border_color = GOLD if selected or _hot(key) else Color("5a4630")
		if selected: ink = GOLD
	_panel.draw_style_box(box, rect)
	var font := LauncherStyle.bold_ui_font()
	var size := 12
	while size > 8 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > rect.size.x - 8.0: size -= 1
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_label(text, rect.get_center() - Vector2(width / 2.0, 0), size, ink, font)


func _draw_slider(key: String) -> void:
	var y: float = SLIDERS[key][0]
	var value := _shown(key)
	var bold := LauncherStyle.bold_ui_font()
	_label(_text(key), Vector2(18, y + 8), 13, INK, bold)
	_label_right("%d°" % roundi(value) if key == "tilt" else "%d %%" % roundi(value * 100.0), Vector2(212, y + 8), 13, GOLD, bold)
	var track := _track(key)
	var knob := Vector2(track.position.x + track.size.x * inverse_lerp(SLIDERS[key][1], SLIDERS[key][2], value), track.get_center().y)
	_bar(track, Color("2a1e40"))
	_bar(Rect2(track.position, Vector2(maxf(knob.x - track.position.x, 6.0), track.size.y)), GOLD)
	var radius := 9.0 if _hot(key) else 8.0
	_panel.draw_circle(knob, radius, GOLD_LIGHT if _hot(key) else GOLD, true, -1.0, true)
	_panel.draw_circle(knob, radius - 2.5, GOLD_DARK, true, -1.0, true)
	_label(_text(key + "_lo"), Vector2(18, y + 47), 10, MUTED)
	_label_right(_text(key + "_hi"), Vector2(212, y + 47), 10, MUTED)


func _bar(rect: Rect2, color: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(3)
	_panel.draw_style_box(box, rect)
