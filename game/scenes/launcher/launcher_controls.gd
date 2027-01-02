extends Node2D
## Botones propios del selector: ajustes y sonido abajo a la izquierda, salir a la derecha.
## Medallones dorados. La
## configuracion: musica, aspecto, FPS y velocidad de simulacion.
## Audio en SaveData; aspecto, FPS y simulacion en LauncherSettings (content.cfg).

signal changed
signal exit_requested
signal update_requested
signal challenge_requested(key: String)
var update_available := false

const RADIUS := 24.0
const MARGIN := 18.0
const ICON_SIZE := 22.0
const GOLD := Color(1.0, 0.82, 0.3)
const GOLD_LIGHT := Color(1.0, 0.95, 0.7)
const GOLD_DARK := Color(0.42, 0.27, 0.06)
const BRONZE := Color(0.62, 0.43, 0.12)
const STONE := Color(0.07, 0.05, 0.04)
const OUTLINE := Color(0.35, 0.08, 0.02)
const PANEL_SIZE := Vector2(540, 520)
const TAB_TOP := 82.0             # pestañas, bajo la cabecera del panel
const TAB_HEIGHT := 32.0
const ROW_TOP := 130.0            # primera fila, bajo las pestañas
const ROW_PITCH := 41.0
const TIGHT_ROW_PITCH := 37.0       # pestañas con diez filas
const PACKED_ROW_PITCH := 34.0      # con once
const FULL_ROW_PITCH := 31.0        # y con doce
const ADJUST_WIDTH := 84.0          # boton "Ajustar" de la mano y la camara personalizadas
const CONTROL_X := 220.0          # columna de valores, alineada en todas las filas
const KEY_STEP := 0.05
const TABS := ["tab_general", "tab_duel", "tab_effects", "tab_table", "tab_prizes", "tab_rival"]
## El engranaje de abajo abre lo General; el de cada juego, sus pestañas (LauncherSettings.use_game).
const GAME_TABS := ["tab_duel", "tab_effects", "tab_table", "tab_prizes", "tab_rival"]
const KAIBA_TABS := ["tab_duel", "tab_effects", "tab_attack", "tab_table", "tab_prizes", "tab_shop", "tab_rival"]
const GAME_TITLES := {"yugi": "YUGI THE DESTINY", "kaiba": "KAIBA THE REVENGE", "joey": "JOEY THE PASSION"}
const GAME_NAMES := {"yugi": "Yugi", "kaiba": "Kaiba", "joey": "Joey"}
const GAME_RADIUS := 16.0
## Filas de cada pestaña; "slider" es la musica, "touch" solo sale en movil y "save" es Partida.
const TAB_ROWS := {
	"tab_general": ["slider", "aspect", "fps", "speed", "fast_play", "translations", "textures", "cards", "touch", "save"],
	"tab_duel": ["duel_ui", "card_viewer", "card_panel", "portraits", "zones", "drag_cards", "manual_draw", "usable_cards", "summon_marks", "equip_link"],
	"tab_effects": ["draw_style", "attack_style", "attack_arrow", "monster_attacks", "shake", "spell_style", "effect_speed", "hover_aids", "tribute_style", "fusion_style"],
	"tab_attack": ["attack_style", "attack_arrow", "monster_attacks", "champion_look", "body_look", "dragon_look", "direct_look", "slam_force", "card_hop", "shake"],   # solo Kaiba
	"tab_table": ["hand_style", "camera", "field", "field_ambient", "field_damage", "attribute_glow", "phase_split", "millennium_eye", "slam_force", "card_hop"],
	"tab_prizes": ["prizes", "loss_cards", "new_first"],
	"tab_shop": ["card_shop", "shop_credits", "shop_print", "shop_print_speed", "shop_vault", "shop_vault_speed", "shop_case", "shop_case_speed", "shop_refuse", "shop_refuse_speed"],   # solo Kaiba
	"tab_rival": ["rival_decks", "fair_shuffle", "fair_blind", "fair_discard", "smart_cards", "rival_list"],
}
## Fila "Interfaz de duelo" (solo Yugi): [barra de fases centrada, menu contextual de cartas].
const DUEL_UI_CHOICES := [[true, true], [true, false], [false, true], [false, false]]
const Tips = preload("res://scenes/launcher/tooltip_texts.gd")
const TOOLTIP_DELAY := 0.45

# Iconos de linea estilo Feather (viewBox 24), trazo blanco para tintarlos al dibujar.
const SVG_HEAD := "<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24' fill='none' stroke='#ffffff' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'>"
const SVG_SOUND := SVG_HEAD + "<polygon points='11 5 6 9 2 9 2 15 6 15 11 19 11 5'/><path d='M19.07 4.93a10 10 0 0 1 0 14.14M15.54 8.46a5 5 0 0 1 0 7.07'/></svg>"
const SVG_MUTED := SVG_HEAD + "<polygon points='11 5 6 9 2 9 2 15 6 15 11 19 11 5'/><line x1='23' y1='9' x2='17' y2='15'/><line x1='17' y1='9' x2='23' y2='15'/></svg>"
const SVG_GEAR := SVG_HEAD + "<circle cx='12' cy='12' r='3'/><path d='M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 0 1 0 2.83 2 2 0 0 1-2.83 0l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-2 2 2 2 0 0 1-2-2v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 0 1-2.83 0 2 2 0 0 1 0-2.83l.06-.06a1.65 1.65 0 0 0 .33-1.82 1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1-2-2 2 2 0 0 1 2-2h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 0 1 0-2.83 2 2 0 0 1 2.83 0l.06.06a1.65 1.65 0 0 0 1.82.33H9a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 2-2 2 2 0 0 1 2 2v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 0 1 2.83 0 2 2 0 0 1 0 2.83l-.06.06a1.65 1.65 0 0 0-.33 1.82V9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 2 2 2 2 0 0 1-2 2h-.09a1.65 1.65 0 0 0-1.51 1z'/></svg>"
const SVG_CLOSE := SVG_HEAD + "<line x1='18' y1='6' x2='6' y2='18'/><line x1='6' y1='6' x2='18' y2='18'/></svg>"
const SVG_EXIT := SVG_HEAD + "<path d='M18.36 6.64a9 9 0 1 1-12.73 0'/><line x1='12' y1='2' x2='12' y2='12'/></svg>"
const SVG_UPDATE := SVG_HEAD + "<path d='M20 7a9 9 0 1 0 1 9'/><polyline points='20 2 20 8 14 8'/></svg>"
const SVG_CLOUD := SVG_HEAD + "<path d='M18 10h-1.26A8 8 0 1 0 9 20h9a5 5 0 0 0 0-10z'/></svg>"

const DEFAULT_VOLUME := 0.5
var volume := DEFAULT_VOLUME
var muted := false
var pointer_mode := "menu"
var panel_open := false
var panel_game := ""         # juego cuyo menu esta abierto; "" = el General
## Juegos con engranaje propio: [juego, centro], los pone launcher.gd bajo cada logo.
var game_spots := Callable()

var _icons := {}             # nombre -> {tex, offset} (offset = centrado optico medido)
var _hover := ""             # "sound", "settings", "close", "slider", "mute"
var _dragging := false
var _tab := "tab_general"
var _focused_row := 0        # fila de la pestaña; -1 = las propias pestañas
var _time := 0.0
var _tip_key := ""
var _tip_point := Vector2.ZERO
var _tip_at := 0.0
var _tip_text := ""
var _tip_paragraph := TextParagraph.new()
var _font := ThemeDB.fallback_font
var _bold_font: Font
var _title_font: Font
var _panel_title := Label.new()
var _keyboard_focus := false
var _reset_dialog := ConfirmationDialog.new()
var _reset_result := AcceptDialog.new()
var _cloud_dialog: AcceptDialog = preload("res://scenes/launcher/cloud_dialog.gd").new()
const DialogTheme = preload("res://scenes/launcher/dialog_theme.gd")
const LauncherStyle = preload("res://scenes/launcher/launcher_style.gd")
## Filas con un editor propio: "Ajustar" con el valor "custom", o "Elegir" con los retratos puestos.
const EDITORS := {
	"hand_style": preload("res://scenes/launcher/hand_editor.gd"),
	"camera": preload("res://scenes/launcher/camera_editor.gd"),
	"portraits": preload("res://scenes/launcher/portrait_picker.gd"),
}
const AssetPacks = preload("res://core/asset_packs.gd")
var _textures := "missing"   # pack de menus HD: missing, off u on
var _cards := "missing"      # pack de cartas modernas: missing, off u on
const RivalDecksScreen = preload("res://scenes/launcher/rival_decks_screen.gd")
const KaibaCases = preload("res://scenes/rival_cases/cases_kaiba.gd")
const KaibaDecks = preload("res://scenes/rival_cases/cases_data.gd")
var _editor: Node2D = null   # el que este abierto
var _save_choice := "reset"  # fila Partida: "reset" o "pack" (Importar .pck, solo Android)


func _ready() -> void:
	_title_font = LauncherStyle.title_font()
	_bold_font = LauncherStyle.bold_ui_font()
	_panel_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_panel_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel_title.add_theme_font_override("font", _title_font)
	_panel_title.add_theme_font_size_override("font_size", LauncherStyle.MODAL_TITLE_SIZE)
	_panel_title.add_theme_color_override("font_color", Color.WHITE)
	_panel_title.add_theme_constant_override("outline_size", 0)
	_panel_title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.78))
	_panel_title.add_theme_constant_override("shadow_offset_x", 0)
	_panel_title.add_theme_constant_override("shadow_offset_y", 2)
	_panel_title.add_theme_constant_override("shadow_outline_size", 2)
	_panel_title.material = LauncherStyle.gold_text_material(_title_font, LauncherStyle.MODAL_TITLE_SIZE)
	_panel_title.visible = false
	add_child(_panel_title)
	z_index = 10
	add_child(_reset_dialog)
	add_child(_reset_result)
	_reset_dialog.confirmed.connect(_confirm_reset)
	add_child(_cloud_dialog)
	DialogTheme.apply(_reset_dialog, true)
	DialogTheme.apply(_reset_result)
	DialogTheme.apply(_cloud_dialog)
	CloudSync.changed.connect(_cloud_changed)
	get_window().mouse_exited.connect(_clear_tooltip)
	get_viewport().size_changed.connect(_clear_tooltip)
	# Los iconos se rasterizan grandes y se dibujan reducidos: con mipmaps no se ven dentados.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var saved: Dictionary = SaveData.data.get("launcher", {})
	var config := ConfigFile.new()
	config.load(Paths.settings_path())
	volume = clampf(float(config.get_value("launcher", "music_volume", saved.get("music_volume", DEFAULT_VOLUME))), 0.0, 1.0)
	muted = bool(config.get_value("launcher", "music_muted", saved.get("music_muted", false)))
	pointer_mode = str(saved.get("pointer_mode", "menu"))
	for pair in [["sound", SVG_SOUND], ["muted", SVG_MUTED], ["gear", SVG_GEAR],
			["close", SVG_CLOSE], ["exit", SVG_EXIT], ["update", SVG_UPDATE], ["cloud", SVG_CLOUD]]:
		_icons[pair[0]] = _rasterize(pair[1])
	_icons["reimport"] = _rasterize(SVG_UPDATE.replace("stroke-width='2'", "stroke-width='3.4'"))
	if Game.rival_list_open:
		# Vuelta del editor: la lista otra vez, sobre el panel abierto en su pestaña.
		Game.rival_list_open = false
		_tab = "tab_rival"
		_open_game_panel.call_deferred(Game.rival_list_game)
		_open_rival_decks.call_deferred(Game.rival_list_key)


## Volumen efectivo de la musica (0..1).
func level() -> float:
	return 0.0 if muted else volume


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


# --- geometria -----------------------------------------------------------------------------

## Pantalla visible: el selector se estira al ancho del monitor (aspecto EXPAND), asi que los
## botones van a las esquinas reales y el panel al centro real.
func _screen() -> Vector2:
	return get_viewport_rect().size


func _sound_center() -> Vector2:
	return _settings_center() + Vector2(RADIUS * 2.0 + 14.0, 0)


func _exit_center() -> Vector2:
	return Vector2(_screen().x - MARGIN - RADIUS, _screen().y - MARGIN - RADIUS)


## Google Drive: medallon propio junto al de salir (antes en el panel de ajustes).
func _cloud_center() -> Vector2:
	return _exit_center() - Vector2(RADIUS * 2.0 + 14.0, 0)


func _update_center() -> Vector2:
	return _cloud_center() - Vector2(RADIUS * 2.0 + 14.0, 0)


func _settings_center() -> Vector2:
	return Vector2(MARGIN + RADIUS, _screen().y - MARGIN - RADIUS)


func _panel_rect() -> Rect2:
	return Rect2((_screen() - PANEL_SIZE) / 2.0, PANEL_SIZE)


func _rows() -> Array:
	var rows: Array = TAB_ROWS[_tab]
	# El ojo del milenio es de Yugi: las mesas de Kaiba llevan su emblema. Su hueco lo ocupan las
	# ayudas del cursor, que en Efectos dejan sitio a los estilos de magia, de trampa y de Dark Hole.
	if panel_game == "kaiba":
		rows = rows.map(func(key: String) -> String: return {"millennium_eye": "hover_aids", "hover_aids": "spell_look", "phase_split": "phase_look", "field_damage": "damage_look"}.get(key, key))
		# Ninguno de sus decks lleva piezas de Exodia; en cambio, mira la mano.
		if _tab == "tab_rival": rows = ["kaiba_decks", "fair_hand", "fair_blind", "fair_discard", "smart_cards", "rival_list"]
		if "card_panel" in rows: rows.insert(rows.find("card_panel") + 1, "panel_style")
		if "spell_look" in rows:
			rows.insert(rows.find("spell_look") + 1, "trap_look")
			rows.insert(rows.find("trap_look") + 1, "hole_look")
			rows.insert(rows.find("hole_look") + 1, "land_life")
		# El ataque tiene su propia pestaña.
		if _tab == "tab_effects": rows = rows.filter(func(key: String) -> bool: return key not in TAB_ROWS["tab_attack"])
		if "damage_look" in rows: rows.insert(rows.find("damage_look"), "deck_look")
		if "camera" in rows:
			rows.insert(rows.find("camera") + 1, "table_width")
			# La mesa en 3D y el relieve del campo ocupan el sitio de las caidas, que van con los ataques.
			rows.insert(rows.find("field") + 1, "table_depth")
			rows.insert(rows.find("table_depth") + 1, "land_look")
			rows.erase("slam_force")
			rows.erase("card_hop")
		if "card_viewer" in rows: rows.insert(rows.find("card_viewer") + 1, "fusion_menu")
	return rows.filter(func(key: String) -> bool: return (key != "touch" or _mobile_controls()))


func _focused_key() -> String:
	var rows := _rows()
	return rows[_focused_row] if _focused_row >= 0 and _focused_row < rows.size() else ""


func _is_option(key: String) -> bool:
	return key not in ["", "slider", "touch", "save", "rival_list"]


## Pestañas del menu abierto: el General no tiene.
func _tabs() -> Array:
	return [] if panel_game == "" else KAIBA_TABS if panel_game == "kaiba" else GAME_TABS


func _tab_rect(tab: String) -> Rect2:
	var r := _panel_rect()
	var tabs := _tabs()
	var slots := maxi(tabs.size(), TABS.size())
	var width := (r.size.x - 48.0 - 6.0 * (slots - 1)) / slots
	var left := r.get_center().x - (width * tabs.size() + 6.0 * (tabs.size() - 1)) / 2.0
	return Rect2(left + tabs.find(tab) * (width + 6.0), r.position.y + TAB_TOP, width, TAB_HEIGHT)


func _games() -> Array:
	return game_spots.call() if game_spots.is_valid() else []


func _select_tab(tab: String) -> void:
	_tab = tab
	_focused_row = -1
	queue_redraw()


func _mobile_controls() -> bool:
	return OS.has_feature("mobile") or Paths.cmdline_value("mobile-controls") == "true"


func _mode_rect(mode: String) -> Rect2:
	if "touch" not in _rows(): return Rect2()
	var box := _control_rect("touch")
	var width := (box.size.x - 8.0) / 2.0
	return Rect2(box.position + Vector2(width + 8.0 if mode == "menu" else 0.0, 0), Vector2(width, box.size.y))


## Android con recursos importados: Importar .pck sustituye el paquete (p. ej. para añadir Kaiba).
func _pack_available() -> bool:
	return Paths.android_platform() and FileAccess.file_exists(Paths.user_content_pack_path())


## Fila Partida: reiniciar; en Android con recursos, a la derecha Importar .pck.
func _save_rect(choice: String) -> Rect2:
	if "save" not in _rows(): return Rect2()
	var box := _control_rect("save")
	if not _pack_available():
		return box if choice == "reset" else Rect2()
	var width := (box.size.x - 8.0) / 2.0
	return Rect2(box.position + Vector2(width + 8.0 if choice == "pack" else 0.0, 0), Vector2(width, box.size.y))


func _close_center() -> Vector2:
	var r := _panel_rect()
	return Vector2(r.end.x - 34, r.position.y + 36)


## Fila completa del panel, en la pestaña abierta.
func _row_rect(row: int) -> Rect2:
	var r := _panel_rect()
	var count := _rows().size()
	var pitch := FULL_ROW_PITCH if count > 11 else PACKED_ROW_PITCH if count > 10 else TIGHT_ROW_PITCH if count > 9 else ROW_PITCH
	return Rect2(r.position.x + 18, r.position.y + ROW_TOP + row * pitch, r.size.x - 36, pitch - 6)


## Caja de valor de una fila, con la misma columna y anchura para musica y selectores.
func _control_rect(key: String) -> Rect2:
	var line := _row_rect(_rows().find(key))
	var x := _panel_rect().position.x + CONTROL_X
	return Rect2(x, line.position.y - 0.5, line.end.x - 14 - x, line.size.y + 1.0)


func _slider_rect() -> Rect2:
	if "slider" not in _rows(): return Rect2()
	var box := _control_rect("slider")
	return Rect2(box.position.x + 14, box.get_center().y - 4, box.size.x - 86, 8)


func _option_rect(key: String) -> Rect2:
	var box := _control_rect(key)
	if _adjustable(key): box.size.x -= ADJUST_WIDTH + 8.0
	return box


## Boton del editor de una fila: solo si su valor lo usa y estan los datos de Yugi.
func _adjustable(key: String) -> bool:
	if key not in EDITORS or key not in _rows() or not Paths.has_game("yugi"): return false
	return LauncherSettings.portraits and LauncherSettings.card_panel != "original" if key == "portraits" else LauncherSettings.get(key) == "custom"


func _adjust_rect(key: String) -> Rect2:
	var box := _control_rect(key)
	return Rect2(box.end.x - ADJUST_WIDTH, box.position.y, ADJUST_WIDTH, box.size.y)


## Lista de decks del Rival, la del juego cuyo menu esta abierto: necesita sus datos.
func _rival_game() -> String:
	return "kaiba" if panel_game == "kaiba" else "yugi"


func _open_rival_decks(selected := "") -> void:
	if is_instance_valid(_editor) or not Paths.has_game(_rival_game()): return
	_focused_row = _rows().find("rival_list")
	_hover = ""
	_editor = KaibaCases.new() if _rival_game() == "kaiba" else RivalDecksScreen.new()
	_editor.selected = selected
	_editor.challenge_requested.connect(func(key: String) -> void: challenge_requested.emit(key))
	add_child(_editor)


func _open_editor(key: String) -> void:
	if is_instance_valid(_editor): return
	_focused_row = _rows().find(key)
	_hover = ""
	_editor = EDITORS[key].new()
	add_child(_editor)


func _hit(pos: Vector2) -> String:
	if panel_open:
		for choice in ["reset", "pack"]:
			if _save_rect(choice).has_point(pos):
				return choice
		if _mobile_controls():
			for mode in ["hold", "menu"]:
				if _mode_rect(mode).has_point(pos):
					return mode
		if pos.distance_to(_close_center()) <= 16:
			return "close"
		for tab: String in _tabs():
			if _tab_rect(tab).has_point(pos):
				return tab
		if "slider" in _rows() and _slider_rect().grow_individual(8, 12, 8, 12).has_point(pos):
			return "slider"
		for key: String in EDITORS:
			if _adjustable(key) and _adjust_rect(key).has_point(pos):
				return key + "_adjust"
		for key: String in _rows():
			if (_is_option(key) or key == "rival_list") and _option_rect(key).has_point(pos):
				return key
		return "panel" if _panel_rect().has_point(pos) else "outside"
	if pos.distance_to(_sound_center()) <= RADIUS:
		return "sound"
	if pos.distance_to(_settings_center()) <= RADIUS:
		return "settings"
	for spot: Array in _games():
		if pos.distance_to(spot[1]) <= GAME_RADIUS + 4.0:
			return "game_" + str(spot[0])
	if pos.distance_to(_exit_center()) <= RADIUS:
		return "exit"
	if pos.distance_to(_cloud_center()) <= RADIUS:
		return "cloud"
	if update_available and pos.distance_to(_update_center()) <= RADIUS:
		return "update"
	return ""


# --- entrada -------------------------------------------------------------------------------

## _input: va antes que el _unhandled_input del selector, que asi no mueve la seleccion
## ni abre un juego mientras se usan estos botones o el panel.
func _input(event: InputEvent) -> void:
	if _dialog_visible() or is_instance_valid(_editor):
		_clear_tooltip()
		return
	if event is InputEventMouseButton or event is InputEventKey or event is InputEventScreenTouch:
		_clear_tooltip()
	var local_pos := Vector2.ZERO
	if event is InputEventMouse:
		local_pos = get_global_transform_with_canvas().affine_inverse() * event.position
	if event is InputEventMouseMotion:
		_keyboard_focus = false
		_hover = _hit(local_pos)
		if event.device != InputEvent.DEVICE_ID_EMULATION and not _dragging and event.button_mask == 0:
			_track_tooltip(local_pos)
		else:
			_clear_tooltip()
		if _dragging:
			_set_volume_from(local_pos.x)
		if panel_open or _hover != "":
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if not event.pressed:
			if _dragging:
				_dragging = false
				_save()
			if panel_open:
				get_viewport().set_input_as_handled()
			return
		var hit := _hit(local_pos)
		match hit:
			"sound":
				_toggle_mute()
			"settings":
				_open_game_panel("")
			"game_yugi", "game_kaiba", "game_joey":
				_open_game_panel(hit.trim_prefix("game_"))
			"exit":
				exit_requested.emit()
			"update":
				update_requested.emit()
			"reset":
				_focused_row = _rows().find("save")
				_save_choice = "reset"
				_request_reset()
			"cloud":
				open_cloud_dialog()
			"pack":
				_focused_row = _rows().find("save")
				_save_choice = "pack"
				_import_pack()
			"hold", "menu":
				pointer_mode = hit
				_focused_row = _rows().find("touch")
				_save_pointer_mode()
			"hand_style_adjust", "camera_adjust", "portraits_adjust":
				_open_editor(hit.trim_suffix("_adjust"))
			"tab_general", "tab_duel", "tab_effects", "tab_attack", "tab_table", "tab_prizes", "tab_shop", "tab_rival":
				_select_tab(hit)
			"rival_list":
				_open_rival_decks()
			"close", "outside":
				_open_panel(false)
			"slider":
				_focused_row = 0
				_dragging = true
				_set_volume_from(local_pos.x)
			"panel":
				pass
			_:
				if not panel_open or not _is_option(hit): return
				_focused_row = _rows().find(hit)
				# La flecha izquierda retrocede; el resto del recuadro avanza.
				_cycle_option(hit, -1 if local_pos.x < _option_rect(hit).position.x + 34.0 else 1)
		get_viewport().set_input_as_handled()
		return
	if not panel_open:
		return
	# Arriba/abajo eligen fila (o las pestañas); izquierda/derecha cambian su valor.
	var key := _focused_key()
	if event.is_action_pressed("ui_cancel"):
		_open_panel(false)
	elif event.is_action_pressed("ui_up"):
		_keyboard_focus = true
		_focused_row = wrapi(_focused_row - 1, -1, _rows().size())
	elif event.is_action_pressed("ui_down"):
		_keyboard_focus = true
		_focused_row = wrapi(_focused_row + 1, -1, _rows().size())
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var step := -1 if event.is_action_pressed("ui_left") else 1
		if key == "" and not _tabs().is_empty():
			_keyboard_focus = true
			_select_tab(_tabs()[wrapi(_tabs().find(_tab) + step, 0, _tabs().size())])
		elif key == "slider":
			_set_volume(volume + KEY_STEP * step)
			_save()
		elif _is_option(key) or key == "touch":
			_cycle_option(key, step)
		elif key == "save" and _pack_available():
			_save_choice = "pack" if _save_choice == "reset" else "reset"
	elif event.is_action_pressed("ui_accept"):
		if key == "save":
			if _save_choice == "pack" and _pack_available():
				_import_pack()
			else:
				_request_reset()
		elif key == "rival_list":
			_open_rival_decks()
		elif _adjustable(key):
			_open_editor(key)
		elif key not in ["", "slider"]:
			_cycle_option(key, 1)
	get_viewport().set_input_as_handled()


func _import_pack() -> void:
	var setup: Control = load("res://scenes/launcher/android_content_setup.gd").new()
	setup.replace = true
	Game.goto(setup)


func _request_reset() -> void:
	var spanish := Assets.lang == "s"
	_reset_dialog.title = "Reiniciar juego" if spanish else "Reset game"
	_reset_dialog.dialog_text = ("¿Volver al estado inicial?\nSe reiniciarán cartas, barajas, resultados, progreso, repeticiones y ajustes.\nLas tres barajas iniciales quedarán listas. Tus recursos importados se conservan.\nSe guardará una copia de seguridad del estado anterior."
		if spanish else "Return to the initial state?\nCards, decks, results, progress, replays and settings will be reset.\nAll three starter decks will be ready. Imported resources are preserved.\nA backup of the previous state will be kept.")
	_reset_dialog.ok_button_text = "Reiniciar" if spanish else "Reset"
	_reset_dialog.cancel_button_text = "Cancelar" if spanish else "Cancel"
	_reset_dialog.popup_centered()
	_reset_dialog.get_cancel_button().grab_focus()


func _confirm_reset() -> void:
	var spanish := Assets.lang == "s"
	var result := SaveData.reset_game()
	if result.error == "":
		LauncherSettings.reload_preferences()
		LauncherSettings.apply_timing()
		Assets.set_language(Assets.preferred_language())
		volume = DEFAULT_VOLUME
		muted = false
		pointer_mode = "menu"
		if is_instance_valid(Game._mobile_pointer):
			Game._mobile_pointer.cancel()
		_dragging = false
		_focused_row = 0
		changed.emit()
	_reset_result.title = ("Juego reiniciado" if spanish else "Game reset") if result.error == "" else ("Error al reiniciar" if spanish else "Reset failed")
	_reset_result.dialog_text = (("Estado inicial restaurado.\nCopia de seguridad: " if spanish else "Initial state restored.\nBackup: ") + result.backup) if result.error == "" else str(result.error)
	_reset_result.popup_centered()


## Abre el diálogo de Drive desde el selector.
func open_cloud_dialog() -> void:
	if not _cloud_dialog.visible:
		_cloud_dialog.popup_centered()


func _cloud_changed() -> void:
	if (CloudSync.state == "conflict" or CloudSync.can_play_offline()) and not _cloud_dialog.visible and not _reset_dialog.visible and not _reset_result.visible:
		_cloud_dialog.popup_centered()


func _cycle_option(key: String, step: int) -> void:
	match key:
		"aspect":
			var choices := LauncherSettings.ASPECTS
			LauncherSettings.aspect = choices[wrapi(choices.find(LauncherSettings.aspect) + step, 0, choices.size())]
		"fps":
			var choices := LauncherSettings.FRAME_RATES
			LauncherSettings.frame_rate = choices[wrapi(choices.find(LauncherSettings.frame_rate) + step, 0, choices.size())]
		"speed":
			LauncherSettings.simulation_speed = 2.0 if LauncherSettings.simulation_speed == 1.0 else 1.0
		"fast_play":
			LauncherSettings.fast_play = not LauncherSettings.fast_play
		"translations":
			LauncherSettings.improved_card_texts = not LauncherSettings.improved_card_texts
		"duel_ui":
			var current := [LauncherSettings.centered_phase_bar, LauncherSettings.card_context_menu]
			var next: Array = DUEL_UI_CHOICES[wrapi(DUEL_UI_CHOICES.find(current) + step, 0, DUEL_UI_CHOICES.size())]
			LauncherSettings.centered_phase_bar = next[0]
			LauncherSettings.card_context_menu = next[1]
		"card_viewer":
			LauncherSettings.modern_card_viewer = not LauncherSettings.modern_card_viewer
		"hand_style":
			var styles := LauncherSettings.HAND_STYLES
			LauncherSettings.hand_style = styles[wrapi(styles.find(LauncherSettings.hand_style) + step, 0, styles.size())]
		"camera":
			var cameras := LauncherSettings.CAMERAS
			LauncherSettings.camera = cameras[wrapi(cameras.find(LauncherSettings.camera) + step, 0, cameras.size())]
		"field":
			var fields := LauncherSettings.fields()
			LauncherSettings.field = fields[wrapi(fields.find(LauncherSettings.field) + step, 0, fields.size())]
		"field_damage":
			LauncherSettings.field_damage = not LauncherSettings.field_damage
		"damage_look":
			var damages := LauncherSettings.DAMAGE_LOOKS
			LauncherSettings.damage_look = damages[wrapi(damages.find(LauncherSettings.damage_look) + step, 0, damages.size())]
		"attribute_glow":
			LauncherSettings.attribute_glow = not LauncherSettings.attribute_glow
		"card_panel":
			var panels := LauncherSettings.CARD_PANELS
			LauncherSettings.card_panel = panels[wrapi(panels.find(LauncherSettings.card_panel) + step, 0, panels.size())]
		"fusion_menu":
			var menus := LauncherSettings.FUSION_MENUS
			LauncherSettings.fusion_menu = menus[wrapi(menus.find(LauncherSettings.fusion_menu) + step, 0, menus.size())]
		"panel_style":
			var coats := LauncherSettings.PANEL_STYLES
			LauncherSettings.panel_style = coats[wrapi(coats.find(LauncherSettings.panel_style) + step, 0, coats.size())]
		"phase_look":
			var bars := LauncherSettings.PHASE_LOOKS
			LauncherSettings.phase_look = bars[wrapi(bars.find(LauncherSettings.phase_look) + step, 0, bars.size())]
		"portraits":
			LauncherSettings.portraits = not LauncherSettings.portraits
		"zones":
			LauncherSettings.manual_zones = not LauncherSettings.manual_zones
		"drag_cards":
			LauncherSettings.drag_cards = not LauncherSettings.drag_cards
		"manual_draw":
			LauncherSettings.manual_draw = not LauncherSettings.manual_draw
		"draw_style":
			var draws := LauncherSettings.DRAW_STYLES
			LauncherSettings.draw_style = draws[wrapi(draws.find(LauncherSettings.draw_style) + step, 0, draws.size())]
		"attack_style":
			LauncherSettings.attack_style = "original" if LauncherSettings.attack_style == "modern" else "modern"
		"attack_arrow":
			var arrows := LauncherSettings.attack_arrows()
			LauncherSettings.attack_arrow = arrows[wrapi(arrows.find(LauncherSettings.attack_arrow) + step, 0, arrows.size())]
		"monster_attacks":
			var blows := LauncherSettings.MONSTER_ATTACKS
			LauncherSettings.monster_attacks = blows[wrapi(blows.find(LauncherSettings.monster_attacks) + step, 0, blows.size())]
		"dragon_look":
			var bodies := LauncherSettings.DRAGON_LOOKS
			LauncherSettings.dragon_look = bodies[wrapi(bodies.find(LauncherSettings.dragon_look) + step, 0, bodies.size())]
		"champion_look":
			var poses := LauncherSettings.CHAMPION_LOOKS
			LauncherSettings.champion_look = poses[wrapi(poses.find(LauncherSettings.champion_look) + step, 0, poses.size())]
		"body_look":
			LauncherSettings.body_look = "weapon" if LauncherSettings.body_look == "figure" else "figure"
		"direct_look":
			var strikes := LauncherSettings.DIRECT_LOOKS
			LauncherSettings.direct_look = strikes[wrapi(strikes.find(LauncherSettings.direct_look) + step, 0, strikes.size())]
		"table_width":
			var widths := LauncherSettings.TABLE_WIDTHS.keys()
			LauncherSettings.table_width = widths[wrapi(widths.find(LauncherSettings.table_width) + step, 0, widths.size())]
		"table_depth":
			LauncherSettings.table_depth = "flat" if LauncherSettings.table_depth == "deep" else "deep"
		"land_look":
			var lands := LauncherSettings.LAND_LOOKS
			LauncherSettings.land_look = lands[wrapi(lands.find(LauncherSettings.land_look) + step, 0, lands.size())]
		"land_life":
			var lives := LauncherSettings.LAND_LIVES
			LauncherSettings.land_life = lives[wrapi(lives.find(LauncherSettings.land_life) + step, 0, lives.size())]
		"deck_look":
			var decks := LauncherSettings.DECK_LOOKS
			LauncherSettings.deck_look = decks[wrapi(decks.find(LauncherSettings.deck_look) + step, 0, decks.size())]
		"phase_split":
			LauncherSettings.phase_split = not LauncherSettings.phase_split
		"millennium_eye":
			var eyes := LauncherSettings.MILLENNIUM_EYES
			LauncherSettings.millennium_eye = eyes[wrapi(eyes.find(LauncherSettings.millennium_eye) + step, 0, eyes.size())]
		"card_hop":
			LauncherSettings.card_hop = not LauncherSettings.card_hop
		"slam_force":
			var forces := LauncherSettings.SLAM_FORCES
			LauncherSettings.slam_force = forces[wrapi(forces.find(LauncherSettings.slam_force) + step, 0, forces.size())]
		"shake":
			var shakes := LauncherSettings.SHAKES
			LauncherSettings.shake = shakes[wrapi(shakes.find(LauncherSettings.shake) + step, 0, shakes.size())]
		"spell_style":
			var spells := LauncherSettings.SPELL_STYLES
			LauncherSettings.spell_style = spells[wrapi(spells.find(LauncherSettings.spell_style) + step, 0, spells.size())]
		"spell_look":
			LauncherSettings.spell_look = "circuit" if LauncherSettings.spell_look == "projector" else "projector"
		"trap_look":
			LauncherSettings.trap_look = "cell" if LauncherSettings.trap_look == "center" else "center"
		"hole_look":
			LauncherSettings.hole_look = "collider" if LauncherSettings.hole_look == "well" else "well"
		"effect_speed":
			var speeds := LauncherSettings.EFFECT_SPEEDS.keys()
			LauncherSettings.effect_speed = speeds[wrapi(speeds.find(LauncherSettings.effect_speed) + step, 0, speeds.size())]
		"field_ambient":
			LauncherSettings.field_ambient = not LauncherSettings.field_ambient
		"hover_aids":
			LauncherSettings.hover_aids = "original" if LauncherSettings.hover_aids == "modern" else "modern"
		"usable_cards":
			var marks := LauncherSettings.USABLE_CARDS
			LauncherSettings.usable_cards = marks[wrapi(marks.find(LauncherSettings.usable_cards) + step, 0, marks.size())]
		"summon_marks":
			LauncherSettings.summon_marks = not LauncherSettings.summon_marks
		"equip_link":
			var links := LauncherSettings.equip_links()
			LauncherSettings.equip_link = links[wrapi(links.find(LauncherSettings.equip_link) + step, 0, links.size())]
		"tribute_style":
			var tributes := LauncherSettings.tribute_styles()
			LauncherSettings.tribute_style = tributes[wrapi(tributes.find(LauncherSettings.tribute_style) + step, 0, tributes.size())]
		"fusion_style":
			var fusions := LauncherSettings.fusion_styles()
			LauncherSettings.fusion_style = fusions[wrapi(fusions.find(LauncherSettings.fusion_style) + step, 0, fusions.size())]
		"prizes":
			var amounts := LauncherSettings.PRIZE_CARDS
			LauncherSettings.prize_cards = amounts[wrapi(amounts.find(LauncherSettings.prize_cards) + step, 0, amounts.size())]
		"loss_cards":
			var losses := LauncherSettings.PRIZE_CARDS
			LauncherSettings.loss_cards = losses[wrapi(losses.find(LauncherSettings.loss_cards) + step, 0, losses.size())]
		"card_shop":
			LauncherSettings.card_shop = not LauncherSettings.card_shop
		"shop_credits", "shop_print", "shop_print_speed", "shop_vault", "shop_vault_speed", "shop_case", "shop_case_speed", "shop_refuse", "shop_refuse_speed":
			var choices: Array = LauncherSettings.SHOP_CHOICES[key]
			LauncherSettings.set(key, choices[wrapi(choices.find(LauncherSettings.get(key)) + step, 0, choices.size())])
		"new_first":
			LauncherSettings.prize_new_first = not LauncherSettings.prize_new_first
		"rival_decks":
			# "custom" son los decks marcados en la lista: sin ninguno, se salta.
			var decks := LauncherSettings.RIVAL_DECKS.filter(func(mode: String) -> bool:
				return mode != "custom" or LauncherSettings.rival_decks == "custom" or not RivalDecks.data()["on"].is_empty())
			LauncherSettings.rival_decks = decks[wrapi(decks.find(LauncherSettings.rival_decks) + step, 0, decks.size())]
		"kaiba_decks":
			# "custom" son los maletines marcados en la estanteria: sin ninguno, se salta.
			var cases := LauncherSettings.KAIBA_DECKS.filter(func(mode: String) -> bool:
				return mode != "custom" or LauncherSettings.kaiba_decks == "custom" or not KaibaDecks.data()["on"].is_empty())
			LauncherSettings.kaiba_decks = cases[wrapi(cases.find(LauncherSettings.kaiba_decks) + step, 0, cases.size())]
		"fair_shuffle":
			LauncherSettings.fair_shuffle = not LauncherSettings.fair_shuffle
		"fair_hand":
			if _always_fair(): return
			LauncherSettings.fair_hand = not LauncherSettings.fair_hand
		"fair_blind":
			if _always_fair(): return
			LauncherSettings.fair_blind = not LauncherSettings.fair_blind
		"fair_discard":
			if _always_fair(): return
			LauncherSettings.fair_discard = not LauncherSettings.fair_discard
		"smart_cards":
			if panel_game == "kaiba":
				var plays := ["original", "smart", "strategist"]
				var play: String = plays[wrapi(plays.find(_kaiba_play()) + step, 0, plays.size())]
				LauncherSettings.smart_cards = play != "original"
				LauncherSettings.strategist = play == "strategist"
			else:
				LauncherSettings.smart_cards = not LauncherSettings.smart_cards
		"textures":
			if _textures == "missing": return
			AssetPacks.set_enabled(AssetPacks.HD_MENUS_ID, _textures == "off")
			_textures = AssetPacks.state(AssetPacks.HD_MENUS_ID)
			Assets.reindex()
		"cards":
			if _cards == "missing": return
			AssetPacks.set_enabled(AssetPacks.MODERN_CARDS_ID, _cards == "off")
			_cards = AssetPacks.state(AssetPacks.MODERN_CARDS_ID)
			Assets.reindex()
		"touch":
			pointer_mode = "hold" if pointer_mode == "menu" else "menu"
			_save_pointer_mode()
	LauncherSettings.save_preferences()
	if key == "translations" and LauncherSettings.improved_card_texts:
		CardTranslations.ensure_spanish_pack()
	queue_redraw()


## La Estratega de Kaiba nunca mira cartas ocultas: sus otros ajustes se quedan en limpio.
func _always_fair() -> bool:
	return panel_game == "kaiba" and LauncherSettings.strategist


func _kaiba_play() -> String:
	return "strategist" if LauncherSettings.strategist else ("smart" if LauncherSettings.smart_cards else "original")


## `game`: "" abre el General; si no, los ajustes de ese juego.
func _open_game_panel(game: String) -> void:
	panel_game = game
	LauncherSettings.use_game(game)
	_tab = "tab_general" if game == "" else (_tab if _tab in (KAIBA_TABS if game == "kaiba" else GAME_TABS) else "tab_duel")
	_focused_row = 0
	_open_panel(true)


func _open_panel(open: bool) -> void:
	panel_open = open
	if not open: LauncherSettings.use_game("yugi")
	if open:
		_textures = AssetPacks.state(AssetPacks.HD_MENUS_ID)
		_cards = AssetPacks.state(AssetPacks.MODERN_CARDS_ID)
	_panel_title.visible = open
	_keyboard_focus = false
	_dragging = false
	_hover = ""
	_clear_tooltip()


func _toggle_mute() -> void:
	muted = not muted
	_save()


func _set_volume_from(x: float) -> void:
	var r := _slider_rect()
	_set_volume((x - r.position.x) / r.size.x)


func _set_volume(v: float) -> void:
	volume = snappedf(clampf(v, 0.0, 1.0), 0.01)
	# Subir el volumen desde el panel quita el silencio, como en cualquier mezclador.
	if volume > 0.0 and muted:
		muted = false
	changed.emit()


func _save() -> void:
	var config := ConfigFile.new()
	config.load(Paths.settings_path())
	config.set_value("launcher", "music_volume", volume)
	config.set_value("launcher", "music_muted", muted)
	var error := config.save(Paths.settings_path())
	if error != OK:
		push_error("No se pudo guardar el sonido del launcher: " + error_string(error))
	changed.emit()


func _save_pointer_mode() -> void:
	SaveData.data.get_or_add("launcher", {})["pointer_mode"] = pointer_mode
	if Paths.has_data():
		SaveData.save()
	changed.emit()


# --- dibujo --------------------------------------------------------------------------------

func _draw() -> void:
	_medallion(_settings_center(), RADIUS, "gear", _hover == "settings" or (panel_open and panel_game == ""))
	for spot: Array in _games():
		var game := str(spot[0])
		_medallion(spot[1], GAME_RADIUS, "gear", _hover == "game_" + game or (panel_open and panel_game == game))
		var label := ("Ajustes de " if Assets.lang == "s" else "Settings: ") + str(GAME_NAMES[game])
		_label_mid(label, spot[1] + Vector2(GAME_RADIUS + 9.0, 0), 15, GOLD_LIGHT if _hover == "game_" + game else Color(GOLD_LIGHT, 0.85), true)
	_medallion(_sound_center(), RADIUS, "muted" if muted else "sound", _hover == "sound")
	_medallion(_exit_center(), RADIUS, "exit", _hover == "exit")
	_medallion(_cloud_center(), RADIUS, "cloud", _hover == "cloud")
	draw_circle(_cloud_center() + Vector2(17, -17), 5, _cloud_dot())
	if update_available:
		_medallion(_update_center(), RADIUS, "update", _hover == "update")
		draw_circle(_update_center() + Vector2(17, -17), 5, GOLD_LIGHT)
	if panel_open:
		_draw_panel()
	_draw_tooltip()


func _dialog_visible() -> bool:
	return _reset_dialog.visible or _reset_result.visible or _cloud_dialog.visible


func _clear_tooltip() -> void:
	_tip_key = ""


func _track_tooltip(point: Vector2) -> void:
	var key := _hover
	if key == "panel":
		# Los rótulos explican el mismo ajuste sin ampliar su área de clic.
		key = ""
		var rows := _rows()
		for row in rows.size():
			if _row_rect(row).has_point(point) and rows[row] not in ["touch", "save"]:
				key = rows[row]
				break
	elif key == "outside":
		key = ""
	if key != _tip_key:
		_tip_key = key
		_tip_at = _time
	_tip_point = point


func _tooltip_text() -> String:
	if _tip_key.is_empty() or _time - _tip_at < TOOLTIP_DELAY or _dialog_visible():
		return ""
	match _tip_key:
		"sound": return Tips.text("unmute" if muted else "mute", Assets.lang)
		"update": return Tips.text("update", Assets.lang) % Updates.available if update_available else ""
	if panel_game == "kaiba":
		if Tips.has(_tip_key + "_kaiba"): return Tips.text(_tip_key + "_kaiba", Assets.lang)
		# Los que solo nombran a Yugi dicen lo mismo de Kaiba.
		if _tip_key in ["prizes", "loss_cards", "new_first", "tab_prizes", "fair_discard"]:
			return Tips.text(_tip_key, Assets.lang).replace("Yugi", "Kaiba").replace("遊戯", "海馬")
	return Tips.text(_tip_key, Assets.lang)


func _draw_tooltip() -> void:
	var text := _tooltip_text()
	if text.is_empty():
		return
	if text != _tip_text:
		_tip_text = text
		_tip_paragraph.clear()
		_tip_paragraph.width = minf(290, ceilf(_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x))
		_tip_paragraph.add_string(text, _font, 15)
	var size := _tip_paragraph.get_size().ceil() + Vector2(20, 14)
	var point := _tip_point + Vector2(14, 20)
	var screen := _screen()
	if point.y + size.y > screen.y - 8:
		point.y = _tip_point.y - size.y - 12
	point = point.clamp(Vector2(8, 8), (screen - size - Vector2(8, 8)).max(Vector2(8, 8)))
	_round_rect(Rect2(point, size), Color(0.04, 0.03, 0.05, 0.98), 6, Color(GOLD, 0.55))
	_tip_paragraph.draw(get_canvas_item(), (point + Vector2(10, 7)).round(), GOLD_LIGHT)


## Punto de estado de Drive: gris sin vincular, verde al dia, oro trabajando, rojo error o conflicto.
func _cloud_dot() -> Color:
	var status := "off" if CloudSync.offline_for_session else CloudSync.state
	return {"off": Color(0.45, 0.42, 0.38), "idle": Color(0.35, 0.8, 0.4), "syncing": GOLD,
		"linking": GOLD}.get(status, Color(0.9, 0.3, 0.25))


## Medallon dorado forjado con SDF + mipmaps e icono vectorizado suave.
func _medallion(c: Vector2, r: float, icon: String, hot: bool) -> void:
	var s := r * (1.07 if hot else 1.0)
	if hot:
		for k in 4:
			draw_circle(c, s + 9 - k * 2.2, Color(GOLD, 0.05 + k * 0.035), true, -1.0, true)
	draw_circle(c + Vector2(0.0, 2.5), s + 0.5, Color(0, 0, 0, 0.55), true, -1.0, true)
	var tex := LauncherStyle.medallion_texture(hot)
	var d := s / 0.46
	draw_texture_rect(tex, Rect2(c - Vector2(d, d) * 0.5, Vector2(d, d)), false)
	var icon_scale := ICON_SIZE * (s / RADIUS)
	draw_icon_on(self, icon, c, icon_scale, GOLD_LIGHT if hot else GOLD)


func draw_icon_on(surface: CanvasItem, name: String, center: Vector2, size: float, color: Color) -> void:
	var icon: Dictionary = _icons[name]
	var tex: Texture2D = icon["tex"]
	var k := size / tex.get_width()
	var rect := Rect2(center - tex.get_size() * k / 2.0 + icon["offset"] * size, tex.get_size() * k)
	surface.draw_texture_rect(tex, rect, false, color)


func _draw_panel() -> void:
	draw_rect(Rect2(Vector2.ZERO, _screen()), Color(0.01, 0.0, 0.02, 0.72))
	var r := _panel_rect()
	var shadow := StyleBoxFlat.new()
	shadow.bg_color = Color(0, 0, 0, 0)
	shadow.set_corner_radius_all(14)
	shadow.shadow_color = Color(0, 0, 0, 0.65)
	shadow.shadow_size = 20
	shadow.shadow_offset = Vector2(0, 8)
	draw_style_box(shadow, r)
	draw_style_box(LauncherStyle.forged_style("panel"), r)
	# Cabecera: titulo y filete con rombo, igual que el titulo de la biblioteca.
	var title: String = "GENERAL" if panel_game == "" else GAME_TITLES[panel_game]
	_title_text(title, Vector2(r.get_center().x, r.position.y + 49), LauncherStyle.MODAL_TITLE_SIZE if panel_game == "" else int(LauncherStyle.MODAL_TITLE_SIZE * 0.78))
	var note := ""
	if panel_game == "": note = "Para los tres juegos" if Assets.lang == "s" else "For all three games"
	elif LauncherSettings.copied(panel_game): note = "Copiados de Yugi al estrenarlo · cámbialos cuando quieras" if Assets.lang == "s" else "Copied from Yugi · change them any time"
	if panel_game == "" or note == "": _rule(r.get_center().x, r.position.y + 68, r.size.x / 2.0 - 40)
	if note != "":
		var font := _bold_font if _bold_font != null else _font
		var size := 15 if panel_game == "" else 13
		var y := r.position.y + (TAB_TOP + TAB_HEIGHT / 2.0 if panel_game == "" else 69.0)
		_label_mid(note, Vector2(r.get_center().x - font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x / 2.0, y), size, Color(0.84, 0.77, 0.6) if panel_game == "" else Color(0.59, 0.8, 1.0), true)
	_medallion(_close_center(), 15.0, "close", _hover == "close")
	var spanish := Assets.lang == "s"
	for tab: String in _tabs():
		_draw_tab(tab, {"tab_general": "General", "tab_duel": "Duelo" if spanish else "Duel", "tab_effects": "Efectos" if spanish else "Effects", "tab_attack": "Ataque" if spanish else "Attack", "tab_table": "Mesa" if spanish else "Table", "tab_prizes": "Premios" if spanish else "Prizes", "tab_shop": "Tienda" if spanish else "Shop", "tab_rival": "Rival"}[tab])
	var names := {"slider": Assets.port_label(2)}
	names.merge({"aspect": "Aspecto", "fps": "FPS", "speed": "Simulación", "fast_play": "Juego rápido", "translations": "Traducciones", "textures": "Texturas", "cards": "Cartas",
		"duel_ui": "Interfaz de duelo", "card_viewer": "Cementerio", "hand_style": "Mano", "camera": "Cámara", "field": "Campo", "field_damage": "Daño en el campo", "damage_look": "Daño en el campo", "attribute_glow": "Color de atributo", "card_panel": "Panel de carta", "panel_style": "Estilo del panel", "portraits": "Retratos en los LP", "zones": "Casillas", "drag_cards": "Arrastrar cartas", "manual_draw": "Robo de turno", "draw_style": "Animación de robo", "attack_style": "Ataque", "attack_arrow": "Flecha de ataque", "monster_attacks": "Ataques de monstruo", "direct_look": "Ataque directo", "dragon_look": "Dragones", "champion_look": "Campeones", "body_look": "Figuras propias", "table_depth": "Mesa en 3D", "land_look": "Relieve del campo", "land_life": "Efectos del campo", "deck_look": "Mazo", "table_width": "Ancho de la mesa", "shake": "Temblor del ataque", "phase_split": "Barra de fases", "phase_look": "Barra de fases", "fusion_menu": "Menú de fusión", "millennium_eye": "Ojo del milenio", "slam_force": "Temblor al invocar", "card_hop": "Salto de las cartas", "spell_style": "Magias y trampas", "spell_look": "Estilo de magia", "trap_look": "Estilo de trampa", "hole_look": "Agujero Oscuro", "effect_speed": "Velocidad de efectos", "field_ambient": "Ambiente del campo", "hover_aids": "Ayudas del cursor", "usable_cards": "Cartas activables", "summon_marks": "Monstruos invocables", "equip_link": "Enlace de equipo", "tribute_style": "Sacrificio", "fusion_style": "Fusión", "rival_decks": "Decks de Yugi", "kaiba_decks": "Decks de Kaiba",
		"fair_shuffle": "Piezas de Exodia", "fair_hand": "Tu mano", "fair_blind": "Cartas boca abajo", "fair_discard": "Card Destruction", "smart_cards": "Juego de Yugi", "rival_list": "Sus decks",
		"prizes": "Cartas por victoria", "loss_cards": "Cartas por derrota", "new_first": "Premios", "card_shop": "Tienda de cartas", "shop_credits": "Créditos por duelo", "shop_print": "Impresión láser", "shop_print_speed": "Velocidad: impresión", "shop_vault": "Puerta blindada", "shop_vault_speed": "Velocidad: puerta", "shop_case": "Maletín de Kaiba", "shop_case_speed": "Velocidad: maletín", "shop_refuse": "Aviso sin créditos", "shop_refuse_speed": "Velocidad: aviso", "touch": "Control táctil", "save": "Partida"} if spanish else
		{"aspect": "Aspect", "fps": "FPS", "speed": "Simulation", "fast_play": "Quick play", "translations": "Translations", "textures": "Textures", "cards": "Cards",
		"duel_ui": "Duel interface", "card_viewer": "Graveyard", "hand_style": "Hand", "camera": "Camera", "field": "Field", "field_damage": "Field damage", "damage_look": "Field damage", "attribute_glow": "Attribute color", "card_panel": "Card panel", "panel_style": "Panel style", "portraits": "LP portraits", "zones": "Card zones", "drag_cards": "Drag cards", "manual_draw": "Turn draw", "draw_style": "Draw animation", "attack_style": "Attack", "attack_arrow": "Attack arrow", "monster_attacks": "Monster attacks", "direct_look": "Direct attack", "dragon_look": "Dragons", "champion_look": "Champions", "body_look": "Own figures", "table_depth": "3D table", "land_look": "Field relief", "land_life": "Field effects", "deck_look": "Deck", "table_width": "Table width", "shake": "Attack shake", "phase_split": "Phase bar", "phase_look": "Phase bar", "fusion_menu": "Fusion menu", "millennium_eye": "Millennium eye", "slam_force": "Summon shake", "card_hop": "Card hop", "spell_style": "Spells and traps", "spell_look": "Spell style", "trap_look": "Trap style", "hole_look": "Dark Hole", "effect_speed": "Effect speed", "field_ambient": "Field ambience", "hover_aids": "Cursor hints", "usable_cards": "Usable cards", "summon_marks": "Summonable monsters", "equip_link": "Equip link", "tribute_style": "Tribute", "fusion_style": "Fusion", "rival_decks": "Yugi's decks", "kaiba_decks": "Kaiba's decks",
		"fair_shuffle": "Exodia pieces", "fair_hand": "Your hand", "fair_blind": "Face-down cards", "fair_discard": "Card Destruction", "smart_cards": "Yugi's play", "rival_list": "Deck list",
		"prizes": "Cards per win", "loss_cards": "Cards per loss", "new_first": "Prizes", "card_shop": "Card shop", "shop_credits": "Credits per duel", "shop_print": "Laser printing", "shop_print_speed": "Speed: printing", "shop_vault": "Vault door", "shop_vault_speed": "Speed: vault door", "shop_case": "Kaiba's briefcase", "shop_case_speed": "Speed: briefcase", "shop_refuse": "Not enough credits", "shop_refuse_speed": "Speed: notice", "touch": "Touch controls", "save": "Save data"})
	if panel_game == "kaiba":
		names["card_viewer"] = "Listas de cartas" if spanish else "Card lists"
		names["smart_cards"] = "Juego de Kaiba" if spanish else "Kaiba's play"
	var duel_ui := DUEL_UI_CHOICES.find([LauncherSettings.centered_phase_bar, LauncherSettings.card_context_menu])
	var duel_ui_names := ["Barra + menú", "Barra de fases", "Menú de cartas", "Original"] if spanish \
			else ["Bar + menu", "Phase bar", "Card menu", "Original"]
	var aspects := ["Estirado", "Original sin fondo", "Overlay"] if spanish else ["Stretched", "Original, no background", "Overlay"]
	var values := {"aspect": str(aspects[LauncherSettings.ASPECTS.find(LauncherSettings.aspect)]),
		"fps": ("Display (%d Hz)" % LauncherSettings.display_fps()) if LauncherSettings.frame_rate == 0 else str(LauncherSettings.frame_rate),
		"speed": "Normal" if LauncherSettings.simulation_speed == 1.0 else "2×",
		"fast_play": ("Activado" if LauncherSettings.fast_play else "Desactivado") if spanish else ("On" if LauncherSettings.fast_play else "Off"),
		"translations": ("Mejoradas (ES)" if spanish else "Enhanced (ES)") if LauncherSettings.improved_card_texts else ("Originales" if spanish else "Original"),
		"duel_ui": duel_ui_names[maxi(duel_ui, 0)],
		"card_viewer": ("Vista nueva" if spanish else "New view") if LauncherSettings.modern_card_viewer else "Original",
		"hand_style": {"master": "Master Duel", "links": "Duel Links", "original": "Original", "custom": "Personalizado" if spanish else "Custom"}[LauncherSettings.hand_style],
		"camera": {"master": "Master Duel", "links": "Duel Links", "original": "Original", "custom": "Personalizada" if spanish else "Custom"}[LauncherSettings.camera],
		"field": {"egyptian": "Egipcio" if spanish else "Egyptian", "clean": "Limpio" if spanish else "Clean", "original": "Original",
			"arena": "Arena KC" if spanish else "KC Arena", "torre": "Torre KC" if spanish else "KC Tower", "virtual": "Mundo virtual" if spanish else "Virtual world",
			"orbital": "Estación orbital" if spanish else "Orbital station", "cubo": "Cubo cuántico" if spanish else "Quantum cube", "steel": "Limpio" if spanish else "Clean"}[LauncherSettings.field],
		"field_damage": ("Sí" if spanish else "On") if LauncherSettings.field_damage else "No" if spanish else "Off",
		"damage_look": {"armor": "Blindaje roto" if spanish else "Broken armor", "system": "Fallo del sistema" if spanish else "System failure", "original": "Original"}[LauncherSettings.damage_look],
		"attribute_glow": ("Sí" if spanish else "On") if LauncherSettings.attribute_glow else "No" if spanish else "Off",
		"card_panel": {"sheet": "Ficha" if spanish else "Card sheet", "large": "Carta grande" if spanish else "Large card", "original": "Original"}[LauncherSettings.card_panel],
		"fusion_menu": {"console": "Consola" if spanish else "Console", "reactor": "Reactor", "original": "Original"}[LauncherSettings.fusion_menu],
		"panel_style": {"classic": "Clásico" if spanish else "Classic", "steel": "Acero" if spanish else "Steel", "hologram": "Holograma" if spanish else "Hologram", "quantum": "Cuántico" if spanish else "Quantum"}[LauncherSettings.panel_style],
		"phase_look": {"auto": "A juego con el panel" if spanish else "Matches the panel", "capsule": "Cápsula" if spanish else "Capsule", "rail": "Raíl" if spanish else "Rail", "track": "Pista de datos" if spanish else "Data track", "split": "Sencilla separada" if spanish else "Plain, split", "joined": "Sencilla junta" if spanish else "Plain, joined"}[LauncherSettings.phase_look],
		"portraits": ("Sí" if spanish else "On") if LauncherSettings.portraits else "No" if spanish else "Off",
		"zones": ("Elegir" if spanish else "Choose") if LauncherSettings.manual_zones else ("Automáticas" if spanish else "Automatic"),
		"drag_cards": ("Sí" if spanish else "On") if LauncherSettings.drag_cards else "No" if spanish else "Off",
		"manual_draw": "Manual" if LauncherSettings.manual_draw else "Automático" if spanish else "Automatic",
		"draw_style": {"arc": "Giro" if spanish else "Spin", "destiny": "Destino" if spanish else "Destiny", "original": "Original"}[LauncherSettings.draw_style],
		"attack_style": "Original" if LauncherSettings.attack_style == "original" else "Moderno" if spanish else "Modern",
		"attack_arrow": {"digital": "Digital", "lance": "Lanza" if spanish else "Lance", "chevrons": "Galones" if spanish else "Chevrons", "beam": "Rayo" if spanish else "Beam"}[LauncherSettings.attack_arrow],
		"monster_attacks": {"auto": "Automático" if spanish else "Automatic", "full": "Completo" if spanish else "Full", "short": "Corto" if spanish else "Short", "off": "No" if spanish else "Off"}[LauncherSettings.monster_attacks],
		"direct_look": {"table": "En la mesa" if spanish else "On the table", "lens": "Mesa y pantalla" if spanish else "Table and screen", "glass": "Pantalla rota" if spanish else "Broken screen"}[LauncherSettings.direct_look],
		"dragon_look": {"light": "Cuerpo de luz" if spanish else "Body of light", "gate": "Compuerta" if spanish else "Hatch"}[LauncherSettings.dragon_look],
		"champion_look": {"turn": "Se giran" if spanish else "Turn around", "face": "Te miran" if spanish else "Face you", "off": "No" if spanish else "Off"}[LauncherSettings.champion_look],
		"body_look": {"figure": "Figura" if spanish else "Figure", "weapon": "Solo el arma" if spanish else "Weapon only"}[LauncherSettings.body_look],
		"table_width": {"full": "Completo" if spanish else "Full", "snug": "10 % menos" if spanish else "10% less", "slim": "18 % menos" if spanish else "18% less"}[LauncherSettings.table_width],
		"table_depth": ("Sí" if spanish else "On") if LauncherSettings.table_depth == "deep" else "No" if spanish else "Off",
		"land_look": {"natural": "Natural", "hex": "Hexágonos" if spanish else "Hexagons", "original": "Original"}[LauncherSettings.land_look],
		"land_life": {"full": "Completo" if spanish else "Full", "soft": "Suave" if spanish else "Soft", "off": "No" if spanish else "Off"}[LauncherSettings.land_life],
		"deck_look": {"block": "Bloque" if spanish else "Block", "tray": "Bandeja" if spanish else "Tray", "original": "Original"}[LauncherSettings.deck_look],
		"phase_split": ("Separada" if spanish else "Split") if LauncherSettings.phase_split else "Junta" if spanish else "Joined",
		"millennium_eye": {"full": "Completo" if spanish else "Full", "short": "Corto" if spanish else "Short", "original": "Original"}[LauncherSettings.millennium_eye],
		"card_hop": ("Sí" if spanish else "On") if LauncherSettings.card_hop else "No" if spanish else "Off",
		"slam_force": "%d %%" % LauncherSettings.slam_force if LauncherSettings.slam_force > 0 else "No" if spanish else "Off",
		"shake": {"strong": "Fuerte" if spanish else "Strong", "soft": "Suave" if spanish else "Soft", "off": "No" if spanish else "Off"}[LauncherSettings.shake],
		"spell_style": {"auto": "Automático" if spanish else "Automatic", "full": "Completo" if spanish else "Full", "short": "Corto" if spanish else "Short", "original": "Original"}[LauncherSettings.spell_style],
		"spell_look": {"projector": "Proyector" if spanish else "Projector", "circuit": "Circuito" if spanish else "Circuit"}[LauncherSettings.spell_look],
		"trap_look": {"center": "Centro" if spanish else "Center", "cell": "Casilla" if spanish else "Zone"}[LauncherSettings.trap_look],
		"hole_look": {"well": "Pozo" if spanish else "Well", "collider": "Colisionador" if spanish else "Collider"}[LauncherSettings.hole_look],
		"effect_speed": {"fast": "Rápida" if spanish else "Fast", "normal": "Normal", "slow": "Pausada" if spanish else "Slow"}[LauncherSettings.effect_speed],
		"field_ambient": ("Sí" if spanish else "On") if LauncherSettings.field_ambient else "No" if spanish else "Off",
		"usable_cards": {"both": "Borde y sello" if spanish else "Edge and seal", "edge": "Borde" if spanish else "Edge", "seal": "Sello" if spanish else "Seal", "off": "No" if spanish else "Off"}[LauncherSettings.usable_cards],
		"equip_link": {"cable": "Conexión" if spanish else "Connection", "code": "Flujo de datos" if spanish else "Data stream", "beam": "Rayo" if spanish else "Beam", "sparks": "Destellos" if spanish else "Sparks", "braid": "Trenza" if spanish else "Braid", "off": "No" if spanish else "Off"}[LauncherSettings.equip_link],
		"summon_marks": ("Sello" if spanish else "Seal") if LauncherSettings.summon_marks else "No" if spanish else "Off",
		"hover_aids": "Originales" if LauncherSettings.hover_aids == "original" and spanish else "Original" if LauncherSettings.hover_aids == "original" else "Modernas" if spanish else "Modern",
		"tribute_style": {"modern": "Moderno" if spanish else "Modern", "short": "Corto" if spanish else "Short", "original": "Original"}[LauncherSettings.tribute_style],
		"fusion_style": {"modern": "Moderno" if spanish else "Modern", "short": "Corto" if spanish else "Short", "original": "Original"}[LauncherSettings.fusion_style],
		"rival_decks": {"original": "Originales" if spanish else "Original", "mixed": "Variados" if spanish else "Mixed",
			"new": "Nuevos y tuyos" if spanish else "New and yours", "custom": "Elegidos" if spanish else "Hand-picked"}[LauncherSettings.rival_decks],
		"kaiba_decks": {"original": "Originales" if spanish else "Original", "mixed": "Variados" if spanish else "Mixed", "custom": "Elegidos" if spanish else "Hand-picked"}[LauncherSettings.kaiba_decks],
		"fair_shuffle": ("Baraja justa" if spanish else "Fair shuffle") if LauncherSettings.fair_shuffle else "Original",
		"fair_hand": ("No la mira" if spanish else "Can't see it") if LauncherSettings.fair_hand or _always_fair() else ("La mira (original)" if spanish else "Peeks at it (original)"),
		"fair_blind": ("No las ve" if spanish else "Can't see them") if LauncherSettings.fair_blind or _always_fair() else ("Las ve (original)" if spanish else "Sees them (original)"),
		"fair_discard": ("Con criterio" if spanish else "Sensible") if LauncherSettings.fair_discard or _always_fair() else "Original",
		"smart_cards": ("Estratega" if spanish else "Strategist") if panel_game == "kaiba" and LauncherSettings.strategist else ("Usa bien sus cartas" if spanish else "Plays its cards well") if LauncherSettings.smart_cards else "Original",
		"prizes": "Original" if LauncherSettings.prize_cards == 0 else str(LauncherSettings.prize_cards),
		"loss_cards": ("Ninguna" if spanish else "None") if LauncherSettings.loss_cards == 0 else str(LauncherSettings.loss_cards),
		"new_first": ("Nuevas primero" if spanish else "New cards first") if LauncherSettings.prize_new_first else ("Al azar" if spanish else "Random"),
		"textures": {"on": "Mejoradas" if spanish else "Enhanced", "off": "Originales" if spanish else "Original",
			"missing": "No instaladas" if spanish else "Not installed"}[_textures],
		"cards": {"on": "Modernas" if spanish else "Modern", "off": "Originales" if spanish else "Original",
			"missing": "No instaladas" if spanish else "Not installed"}[_cards]}
	values["card_shop"] = ("Sí" if spanish else "On") if LauncherSettings.card_shop else "No" if spanish else "Off"
	values["shop_credits"] = [["Normales", "Dobles", "Triples"], ["Normal", "Double", "Triple"]][int(not spanish)][LauncherSettings.shop_credits - 1]
	for key: String in ["shop_print", "shop_vault", "shop_case", "shop_refuse"]:
		values[key] = {"full": "Completa" if spanish else "Full", "short": "Corta" if spanish else "Short", "off": "Sin animación" if spanish else "No animation"}[LauncherSettings.get(key)]
		values[key + "_speed"] = {"slow": "Lenta" if spanish else "Slow", "normal": "Normal", "fast": "Rápida" if spanish else "Fast", "turbo": "Muy rápida" if spanish else "Very fast"}[LauncherSettings.get(key + "_speed")]
	var rows := _rows()
	for row in rows.size():
		var key: String = rows[row]
		var line := _row_rect(row)
		var focused := _keyboard_focus and _focused_row == row
		if focused:
			_round_rect(line, Color(GOLD, 0.07), 8)
		_label_mid(names[key], Vector2(r.position.x + 36, line.get_center().y), 16, Color(0.96, 0.93, 0.85), true)
		if key in ["touch", "save", "rival_list"]: continue
		var hot: bool = focused or _hover == key or (key == "slider" and _dragging)
		var box := _control_rect(key) if key == "slider" else _option_rect(key)
		draw_style_box(LauncherStyle.forged_style("control_hot" if hot else "control"), box)
		if key == "slider":
			_draw_slider()
		else:
			_draw_selector(box, values[key], hot)
	if "rival_list" in rows: _draw_rival_list(spanish)
	for key: String in EDITORS:
		if not _adjustable(key): continue
		var adjust := _adjust_rect(key)
		_round_rect(adjust, GOLD.lightened(0.25) if _hover == key + "_adjust" else GOLD, 9, GOLD_LIGHT)
		var adjust_text := ("Elegir" if spanish else "Choose") if key == "portraits" else ("Ajustar" if spanish else "Adjust")
		var adjust_font := _bold_font if _bold_font != null else _font
		var adjust_width := adjust_font.get_string_size(adjust_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(adjust_font, adjust.get_center() + Vector2(-adjust_width / 2.0, _baseline(15)), adjust_text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.14, 0.086, 0.04))
	if "touch" in rows:
		for mode in ["hold", "menu"]:
			var box := _mode_rect(mode)
			var selected: bool = pointer_mode == mode
			draw_style_box(LauncherStyle.forged_style("accent" if selected else "control"), box)
			var label := ("Mantener" if spanish else "Hold") if mode == "hold" else ("Menú" if spanish else "Menu")
			var lbl_font := _bold_font if (selected and _bold_font != null) else _font
			var width := lbl_font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			_label_mid(label, box.get_center() - Vector2(width / 2.0, 0), 15, Color.WHITE if selected else Color(GOLD_LIGHT, 0.72), selected)
	if "save" not in rows: return
	var reset_box := _save_rect("reset")
	var reset_hot := _hover == "reset" or (_keyboard_focus and _focused_key() == "save" and _save_choice == "reset")
	draw_style_box(LauncherStyle.forged_style("danger_hover" if reset_hot else "danger"), reset_box)
	var reset_label := "Reiniciar…" if spanish else "Reset…"
	var reset_font := _bold_font if _bold_font != null else _font
	_label_mid(reset_label, reset_box.get_center() - Vector2(reset_font.get_string_size(reset_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x / 2.0, 0), 15, Color(0.98, 0.96, 0.92), true)
	if _pack_available():
		var pack_box := _save_rect("pack")
		var pack_hot := _hover == "pack" or (_keyboard_focus and _focused_key() == "save" and _save_choice == "pack")
		draw_style_box(LauncherStyle.forged_style("control_hot" if pack_hot else "control"), pack_box)
		var pack_label := "Importar .pck…" if spanish else "Import .pck…"
		_label_mid(pack_label, pack_box.get_center() - Vector2(reset_font.get_string_size(pack_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x / 2.0, 0), 15, Color(0.98, 0.96, 0.92), true)


func _draw_rival_list(spanish: bool) -> void:
	var box := _control_rect("rival_list")
	var usable := Paths.has_game(_rival_game())
	var hot := usable and (_hover == "rival_list" or (_keyboard_focus and _focused_key() == "rival_list"))
	_round_rect(box, GOLD.lightened(0.25) if hot else (GOLD if usable else Color(0.2, 0.17, 0.24)), 9, GOLD_LIGHT if usable else Color(0.3, 0.26, 0.35))
	var label := "Ver y editar" if spanish else "View and edit"
	var font := _bold_font if _bold_font != null else _font
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	draw_string(font, box.get_center() + Vector2(-width / 2.0, _baseline(15)), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
		Color(0.14, 0.086, 0.04) if usable else Color(0.6, 0.55, 0.65))


func _draw_tab(tab: String, label: String) -> void:
	var box := _tab_rect(tab)
	var selected := _tab == tab
	draw_style_box(LauncherStyle.forged_style("accent" if selected else ("control_hot" if _hover == tab else "control")), box)
	if selected and _keyboard_focus and _focused_row == -1:
		_round_rect(box.grow(3), Color(GOLD, 0.0), 10, GOLD_LIGHT)
	var font := _bold_font if _bold_font != null else _font
	var size := 15
	while size > 11 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > box.size.x - 8.0: size -= 1
	var width := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	_label_mid(label, box.get_center() - Vector2(width / 2.0, 0), size, Color.WHITE if selected else Color(GOLD_LIGHT, 0.8), true)


## Selector: valor centrado entre dos chevrones que indican que se puede cambiar.
func _draw_selector(box: Rect2, value: String, hot: bool) -> void:
	var color := GOLD_LIGHT if hot else GOLD
	var y := box.get_center().y
	for side: float in [-1.0, 1.0]:
		var x := box.get_center().x + side * (box.size.x / 2.0 - 16)
		draw_polyline(PackedVector2Array([Vector2(x - side * 3.5, y - 6), Vector2(x + side * 2.5, y), Vector2(x - side * 3.5, y + 6)]),
				Color(color, 0.9 if hot else 0.55), 2.0, true)
	var width := _font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_label_mid(value, Vector2(box.get_center().x - width / 2.0, y), 16, Color.WHITE if hot else GOLD_LIGHT)


func _draw_slider() -> void:
	var t := _slider_rect()
	var on := not muted
	_round_rect(t, Color(0.0, 0.0, 0.0, 0.6), 4, Color(GOLD, 0.3))
	if volume > 0.0:
		_round_rect(Rect2(t.position, Vector2(maxf(t.size.x * volume, 8.0), t.size.y)), GOLD if on else Color(0.4, 0.35, 0.3), 4)
	var knob := Vector2(t.position.x + t.size.x * volume, t.get_center().y)
	var hot := _hover == "slider" or _dragging
	var radius := 9.0 if hot else 8.0
	draw_circle(knob + Vector2(1, 2), radius, Color(0, 0, 0, 0.5), true, -1.0, true)
	draw_circle(knob, radius, GOLD_DARK, true, -1.0, true)
	draw_circle(knob, radius - 1.5, GOLD_LIGHT if hot else GOLD, true, -1.0, true)
	draw_circle(knob, 3, GOLD_DARK, true, -1.0, true)
	var text := "%d%%" % roundi(volume * 100)
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_label_mid(text, Vector2(_control_rect("slider").end.x - 16 - width, t.get_center().y), 16, GOLD_LIGHT)


## Texto centrado verticalmente en `left_mid.y` (por altura de letra, no por linea base).
func _label_mid(text: String, left_mid: Vector2, size: int, color: Color, bold := false) -> void:
	var font := _bold_font if (bold and _bold_font != null) else _font
	var pos := Vector2(left_mid.x, left_mid.y + _baseline(size))
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 3, Color(0, 0, 0, 0.65))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


func _baseline(size: int) -> float:
	return (_font.get_ascent(size) - _font.get_descent(size)) / 2.0


func _round_rect(rect: Rect2, fill: Color, radius: int, border := Color.TRANSPARENT) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(radius)
	if border.a > 0.0:
		box.border_color = border
		box.set_border_width_all(1)
	draw_style_box(box, rect)


## Filete: dos lineas que se desvanecen hacia fuera y un rombo en el centro.
func _rule(mid: float, y: float, half: float) -> void:
	for dir: float in [-1.0, 1.0]:
		draw_polyline_colors(PackedVector2Array([Vector2(mid + dir * 10.0, y), Vector2(mid + dir * half, y)]),
				PackedColorArray([Color(GOLD, 0.8), Color(GOLD, 0.0)]), 1.5, true)
	_diamond(Vector2(mid, y), 5.0, GOLD_LIGHT)


func _title_text(text: String, center: Vector2, size: int) -> void:
	var font := _title_font if _title_font != null else _font
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var ascent := font.get_ascent(size)
	var line_h := font.get_height(size)
	_panel_title.text = text
	_panel_title.add_theme_font_size_override("font_size", size)
	_panel_title.position = Vector2(center.x - w / 2.0 - 16.0, center.y - ascent)
	_panel_title.size = Vector2(w + 32.0, line_h + 8.0)
	if _panel_title.material is ShaderMaterial:
		LauncherStyle.update_gold_text_material(_panel_title.material as ShaderMaterial, font, size)


func _diamond(c: Vector2, d: float, color: Color) -> void:
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -d), c + Vector2(d, 0),
			c + Vector2(0, d), c + Vector2(-d, 0)]), color)


## Rasteriza el SVG a 4x y mide su centroide de alfa: `offset` (en fracciones del tamano)
## desplaza el icono para que su centro visual, no su caja, quede en el centro del medallon.
static func _rasterize(svg: String) -> Dictionary:
	var image := Image.new()
	image.load_svg_from_string(svg, 4.0)
	var sum := Vector2.ZERO
	var total := 0.0
	for y in image.get_height():
		for x in image.get_width():
			var a := image.get_pixel(x, y).a
			if a > 0.0:
				sum += Vector2(x + 0.5, y + 0.5) * a
				total += a
	var size := Vector2(image.get_size())
	var centroid := sum / total if total > 0.0 else size / 2.0
	image.generate_mipmaps()
	return {"tex": ImageTexture.create_from_image(image), "offset": (size / 2.0 - centroid) / size.x}
