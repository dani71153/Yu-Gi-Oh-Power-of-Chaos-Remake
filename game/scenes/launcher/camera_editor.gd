extends "res://scenes/launcher/board_editor.gd"
## Editor de la camara "Personalizado" (DuelCamera.custom): seis angulos de partida, inclinacion y giro.

const THUMB := Vector2(94, 63)
const PRESETS := ["above", "soft", "deep", "low", "left", "right"]
const SLIDERS := {
	"tilt": [322.0, DuelCamera.CUSTOM_TILT.x, DuelCamera.CUSTOM_TILT.y, 1.0],
	"turn": [387.0, DuelCamera.CUSTOM_TURN.x, DuelCamera.CUSTOM_TURN.y, 1.0],
}
const BUTTONS := {
	"above": Rect2(18, 62, 94, 63), "soft": Rect2(118, 62, 94, 63),
	"deep": Rect2(18, 147, 94, 63), "low": Rect2(118, 147, 94, 63),
	"left": Rect2(18, 232, 94, 63), "right": Rect2(118, 232, 94, 63),
	"shadow": Rect2(14, 449, 202, 26),
	"save": Rect2(18, 488, 194, 32), "reset": Rect2(18, 526, 94, 30), "cancel": Rect2(118, 526, 94, 30),
}
const ORDER := PRESETS + ["tilt", "turn", "shadow", "save", "reset", "cancel"]
const TEXT := {
	"title": ["Tu cámara", "Your camera", "Deine Kamera", "Votre caméra", "La tua camera", "カメラ"],
	"above": ["Desde arriba", "From above", "Von oben", "De dessus", "Dall'alto", "真上"],
	"soft": ["Suave", "Gentle", "Sanft", "Douce", "Lieve", "緩やか"],
	"deep": ["Profunda", "Deep", "Tief", "Profonde", "Profonda", "深め"],
	"low": ["Rasante", "Low", "Flach", "Rasante", "Radente", "低め"],
	"left": ["Lateral izq.", "Left side", "Links", "Côté gauche", "Lato sinistro", "左から"],
	"right": ["Lateral der.", "Right side", "Rechts", "Côté droit", "Lato destro", "右から"],
	"tilt": ["Inclinación", "Tilt", "Neigung", "Inclinaison", "Inclinazione", "傾き"],
	"tilt_lo": ["Desde arriba", "From above", "Von oben", "De dessus", "Dall'alto", "真上"],
	"tilt_hi": ["A ras de mesa", "Table level", "Tischhöhe", "À ras de table", "A filo tavolo", "テーブルの高さ"],
	"turn": ["Giro", "Turn", "Drehung", "Rotation", "Rotazione", "回転"],
	"shadow": ["Sombra del rival", "Rival's shadow", "Schatten des Gegners", "Ombre du rival", "Ombra del rivale", "相手の手札の影"],
	"turn_lo": ["Izquierda", "Left", "Links", "Gauche", "Sinistra", "左"],
	"turn_hi": ["Derecha", "Right", "Rechts", "Droite", "Destra", "右"],
}
## Cartas de muestra: [jugador, casilla, en defensa].
const SAMPLE := [[0, 1, true], [0, 2, false], [0, 3, false], [0, 6, false], [0, 8, false], [1, 1, false], [1, 2, false], [1, 3, true]]

var _shadow := true   # sombra de la mano del rival


func _init() -> void:
	sliders = SLIDERS
	buttons = BUTTONS
	order = ORDER
	texts = TEXT.merged(COMMON_TEXT)


func _prepare() -> void:
	_values = {"tilt": LauncherSettings.camera_tilt, "turn": LauncherSettings.camera_turn}
	_shadow = LauncherSettings.camera_shadow
	DuelCamera.style = DuelCamera.custom(_values["tilt"], _values["turn"], _shadow)
	DuelGeometry.hand_style = LauncherSettings.hand_layout()


func _start() -> void:
	for i in SAMPLE.size():
		var spot: Array = SAMPLE[i]
		var shown: bool = int(spot[1]) < 5 and i != SAMPLE.size() - 1
		var sprite := _card(_faces[(i + 6) % _faces.size()] if shown and not _faces.is_empty() else -1)
		if sprite == null: continue
		sprite.scale = DuelGeometry.FIELD_SIZE / sprite.texture.get_size()
		sprite.position = DuelGeometry.zone(spot[0], spot[1])
		sprite.rotation = PI * int(spot[0]) + (PI / 2.0 if spot[2] else 0.0)
		_board.add_child(sprite)
	var screen: ColorRect = _field.get_node("Screen")
	for preset: String in PRESETS: _add_thumbnail(preset, screen.material.get_shader_parameter("field"))
	super()


## Miniatura con la misma mesa y el mismo calculo que el duelo, centrada en el campo.
func _add_thumbnail(preset: String, field: Texture2D) -> void:
	var angle: Dictionary = DuelCamera.CUSTOM_PRESETS[preset]
	var camera := DuelCamera.custom(angle["tilt"], angle["turn"])
	var clip := Control.new()
	clip.clip_contents = true
	clip.position = BUTTONS[preset].position
	clip.size = THUMB
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(clip)
	var factor := THUMB.x / DuelCamera.FIELD.size.x
	var table := Node2D.new()
	table.scale = Vector2(factor, factor)
	table.position = Vector2(-DuelCamera.FIELD.position.x * factor, THUMB.y / 2.0 - 300.0 * factor)
	clip.add_child(table)
	var screen := ColorRect.new()
	screen.position = DuelCamera.FIELD.position
	screen.size = DuelCamera.FIELD.size
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	screen.material = DuelCamera.field_material(field, camera)
	table.add_child(screen)
	for spot: Array in SAMPLE:
		var half := DuelGeometry.FIELD_SIZE / 2.0
		if spot[2]: half = Vector2(half.y, half.x)
		var corners := PackedVector2Array()
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			corners.append(DuelCamera.map(camera["to_screen"], DuelGeometry.zone(spot[0], spot[1]) + half * corner))
		var card := Polygon2D.new()
		card.polygon = corners
		card.color = Color("b5793a") if int(spot[1]) < 5 else Color("4a2213")
		table.add_child(card)


func _apply() -> void:
	DuelCamera.style = DuelCamera.custom(_values["tilt"], _values["turn"], _shadow)
	if _values["tilt"] != 0.0 or _values["turn"] != 0.0: DuelCamera.style = LauncherSettings.fit_camera(DuelCamera.style)
	(_field.get_node("Screen") as ColorRect).material.set_shader_parameter("to_table", DuelCamera.style["to_table"])
	super()


func _matches(preset: String) -> bool:
	return _values == DuelCamera.CUSTOM_PRESETS[preset]


func _press(key: String) -> void:
	match key:
		"save":
			LauncherSettings.camera_tilt = _values["tilt"]
			LauncherSettings.camera_turn = _values["turn"]
			LauncherSettings.camera_shadow = _shadow
			LauncherSettings.save_preferences()
			_close()
		"cancel":
			_close()
		"shadow":
			_shadow = not _shadow
			_apply()
		_:
			if key == "reset": _shadow = true
			_values = DuelCamera.CUSTOM_PRESETS["deep" if key == "reset" else key].duplicate()
			_apply()


func _value_text(key: String, value: float) -> String:
	return "%+d°" % roundi(value) if key == "turn" and roundi(value) != 0 else "%d°" % roundi(value)


func _draw_panel() -> void:
	super()
	_draw_shadow_switch()
	for preset: String in PRESETS:
		var rect: Rect2 = BUTTONS[preset]
		var chosen := _matches(preset)
		var border := StyleBoxFlat.new()
		border.draw_center = false
		border.set_corner_radius_all(4)
		border.set_border_width_all(2)
		border.border_color = GOLD if chosen else (GOLD_LIGHT if _hot(preset) else Color("5a4630"))
		_panel.draw_style_box(border, rect.grow(2))
		var font: Font = LauncherStyle.bold_ui_font() if chosen else _font
		var text := _text(preset)
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		_label(text, Vector2(rect.get_center().x - width / 2.0, rect.end.y + 10), 11, GOLD if chosen else INK, font)


## Interruptor de la sombra; atenuado mientras la mano del rival no esta de pie.
func _draw_shadow_switch() -> void:
	var row: Rect2 = BUTTONS["shadow"]
	var y := row.get_center().y
	if _focus == "shadow": _bar(row, Color(GOLD, 0.1))
	var fade := 1.0 if DuelCamera.standing() else 0.45
	_label(_text("shadow"), Vector2(18, y), 13, Color(INK, fade), LauncherStyle.bold_ui_font())
	var track := StyleBoxFlat.new()
	track.set_corner_radius_all(9)
	track.set_border_width_all(1)
	track.bg_color = Color(GOLD if _shadow else Color("2a1e40"), fade)
	track.border_color = Color(GOLD_LIGHT if _hot("shadow") else (GOLD if _shadow else Color("5a4630")), fade)
	_panel.draw_style_box(track, Rect2(176, y - 9, 36, 18))
	_panel.draw_circle(Vector2(203 if _shadow else 185, y), 6.0, Color(GOLD_DARK if _shadow else MUTED, fade), true, -1.0, true)
