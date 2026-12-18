extends "res://scenes/launcher/board_editor.gd"
## Editor de la mano "Personalizado" (DuelGeometry.custom_hand).

const COUNTS := [6, 10]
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
}


func _init() -> void:
	sliders = SLIDERS
	buttons = BUTTONS
	order = ORDER
	texts = TEXT.merged(COMMON_TEXT)


func _prepare() -> void:
	_values = {"size": LauncherSettings.hand_size, "tilt": LauncherSettings.hand_tilt, "height": LauncherSettings.hand_height}
	DuelCamera.style = LauncherSettings.camera_layout()


func _apply() -> void:
	DuelGeometry.hand_style = DuelGeometry.custom_hand(_values["size"], _values["tilt"], _values["height"])
	_panel.queue_redraw()


## Valores que se pueden usar; los de la altura dependen del tamaño y la inclinacion.
func _limits(key: String) -> Vector2:
	if key == "height": return DuelGeometry.custom_height_range(_values["size"], _values["tilt"])
	return Vector2(SLIDERS[key][1], SLIDERS[key][2])


func _load_preset(preset: String) -> void:
	_values = DuelGeometry.CUSTOM_PRESETS[preset].duplicate()
	_apply()


func _matches(preset: String) -> bool:
	for key in _values:
		if not is_equal_approx(_values[key], DuelGeometry.CUSTOM_PRESETS[preset][key]): return false
	return true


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


func _value_text(key: String, value: float) -> String:
	return "%d°" % roundi(value) if key == "tilt" else "%d %%" % roundi(value * 100.0)


func _draw_panel() -> void:
	super()
	_label(_text("from"), Vector2(18, 80), 11, MUTED)
	_button("master", "Master Duel", _matches("master"))
	_button("links", "Duel Links", _matches("links"))
	_label(_text("preview"), Vector2(18, 400), 11, MUTED)
	for key: String in ["few", "many"]: _button(key, _text(key), _count == COUNTS[0 if key == "few" else 1])
