extends "res://scenes/duel/replay_viewer.gd"
## Partida humana: reutiliza el tablero del visor y responde al motor original.
## El mazo activo se lee; esta escena no guarda premios ni modifica la partida.

var _source := ""
var _event_pos := 0
## Peticion ui_request ya avisada (ninguna rutina portada la usa ya; 56a460 usa cursor y cuadros).
var _ui_reported := false
## Clics desde el ultimo fotograma del motor (0x200 izquierdo, 0x100 derecho; ver 0x5407f0).
var _press_bits := 0
## Ventana de la lista de seleccion (duel_list_window.gd) mientras existe.
var _list_window: Node2D = null
## Panel de fases (objeto DAT_005af874, 0x4614b0): phase.txt da las posiciones x*1000+y
## (207,49+82n) de las hojas pha_s_* (2x2 celdas de 40x90) y las tiras de volteo pha_b_*/pha_r_*
## (9 celdas de 40x90) usadas al cambiar de jugador.
const PHASE_ORIGIN := Vector2(207, 49)
const PHASE_STEP := 82
const PHASE_CELL := Vector2(40, 90)
var _ph_clock := 0.0
var _ph_blend := NativeBlend.new()   # fundido y pulso de la ficha de la fase entre ticks
## Ticks nativos pendientes para el motor (un paso de 53dbf0 por tick).
var _engine_clock := 0.0
## El motor compartido completa op14 al emitirlo; Kaiba aun debe consumir
## la vuelta de acuse405450 despues de retirarse el objeto.
var _start_banner_ack := false
var _phase_mask: Image
## Barra de fases horizontal dibujada por codigo (duel_phase_bar.gd); null = panel original.
var _phase_bar: Node2D = null
## Turno que muestra la barra; se fija al cambiar de fase para voltear a la vez. 0 = sin leer.
var _turn_shown := 0
## Teclas de las fichas BP, M2 y EP (F1-F4 ya mueven el cursor de teclado del original).
const PHASE_KEYS := {3: KEY_B, 4: KEY_2, 5: KEY_E}
const RivalDecksKaiba := preload("res://scenes/rival_cases/cases_data.gd")
const IDLE_RUSH := 8   # pasos del motor por tic mientras una maquina de Kaiba lo espera
## Ficha pedida por teclado, pendiente del siguiente paso del motor; -1 = ninguna.
var _phase_key := -1
const PhaseBar := preload("res://scenes/duel/duel_phase_bar.gd")
## Menu contextual de acciones (duel_card_menu.gd); null si esta desactivado.
const CardMenu := preload("res://scenes/duel/duel_card_menu.gd")
var _card_menu: Node2D = null
## Casillas elegibles al jugar una carta de la mano (duel_zone_picker.gd); null = automatica.
const ZonePicker := preload("res://scenes/duel/duel_zone_picker.gd")
## Arrastrar cartas de la mano al campo (duel_card_drag.gd); null = desactivado.
const CardDrag := preload("res://scenes/duel/duel_card_drag.gd")
const DRAG_START := 8.0   # lo que se mueve el raton con el boton pulsado para que sea un arrastre
var _drag: Node2D = null
## Carta de la mano con el boton pulsado, hasta que se suelta: clic normal o arrastre.
var _drag_card: Dictionary = {}
var _drag_from := Vector2.ZERO
var _drag_steps := 0
## Casilla donde se solto la carta que se esta jugando, o -1. Contesta a DuelBase.zone_pick.
var _drop_zone := -1
var _drop_steps := -1   # pasos del motor desde que se solto; -1 = nada pendiente
var _zone_picker: Node2D = null
## Vista de cementerio, excluidas y mazo de fusion (duel_card_viewer.gd).
const CardViewer := preload("res://scenes/duel/duel_card_viewer.gd")
## Kaiba en PC: ventana de elegir cartas y menu de fusion (con su visor de materiales).
const PickMenu := preload("res://scenes/duel/duel_pick_menu.gd")
const FusionMenu := preload("res://scenes/duel/duel_fusion_menu.gd")
const FUSION_NOTICES := [0x5b, 0x5c, 0x5d]   # avisos de 0x564250: elige la fusion, 2 o 3 materiales
var _fusion_visor: Node2D = null
var _list_notice := -1                       # aviso aceptado solo antes de una lista (PickMenu.NOTICES)
## Clic derecho pendiente de abrir el menu: {"card": carta, "seen": pasos del motor}.
var _menu_request: Dictionary = {}
## Carta que el motor ve bajo el cursor mientras el menu esta abierto o ejecuta su accion.
var _menu_lock: Dictionary = {}
## Accion elegida (como cursor_action: indice + 1) que falta alcanzar; 0 = ninguna.
var _menu_action := 0
var _menu_tries := 0
## El clic izquierdo final ya se envio: se suelta la carta en cuanto el motor lo lea.
var _menu_unlock_pending := false
var _usable: Node2D = null
## `start_options`: opciones de 0x5418a0 (bit 0 = quien empieza) que deja el piedra-papel-tijera
## en DAT_005af770; -1 = sin janken (empieza la CPU, como hasta ahora).
var _start_options := -1
var _replay_decks: Array[Dictionary] = []
var _replay_options := 0
var _replay_seed := 0
## Duelo LAN (Game.duel_mode 3 con sesion activa).
var _lan := false
## Cartel de espera del rival en red (Joey 456360).
var _wait_label: DuelWaitLabel = null
const Checkpoint := preload("res://scenes/duel/duel_checkpoint.gd")
var checkpoint_enabled := false
var checkpoint_to_resume := {}
var _checkpoint_image := PackedByteArray()
var _checkpoint_write_failed := false
var _checkpoint_signature := []


func _init(game_id: String, start_options := -1) -> void:
	super(game_id, "demo")
	if _modern_game() and not is_instance_valid(Game._mobile_pointer):
		DuelGeometry.hand_style = LauncherSettings.hand_layout()
		DuelCamera.style = LauncherSettings.camera_layout()
		if game == "kaiba" and load(TABLE_3D).wanted(game): load(TABLE_3D).request(LauncherSettings.field)
	_phase_layer = Node2D.new()
	_start_options = start_options


func _create_duel() -> Duel:
	if _strategist():
		return load("res://duel/mind/mind_duel.gd").create(Paths.data_dir, game)
	return Duel.create(Paths.data_dir, game)


## Kaiba «Estratega». Un duelo retomado sigue con la IA con la que se empezó.
func _strategist() -> bool:
	if game != "kaiba" or Game.duel_mode == 3:
		return false
	var options: int = LauncherSettings.fair_options() if checkpoint_to_resume.is_empty() else int(checkpoint_to_resume.get("options", 0))
	return (options & DuelBase.FAIR_MIND) != 0


func _prepare_duel_decks(decks: Array[Dictionary]) -> Array[Dictionary]:
	return decks

func _allows_modern_panel() -> bool:
	return true


func _split_phases() -> bool:
	return LauncherSettings.centered_phase_bar and LauncherSettings.phases_split()


func _phase_column() -> bool:
	return not LauncherSettings.centered_phase_bar


func _ready() -> void:
	var dialogs: Variant = Assets.dialog_texts()
	_dialogs = dialogs if dialogs is Array else []
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.07, 0.1)
	bg.size = Vector2(800, 600)
	# Sin esto el ColorRect se queda el raton y no llega a las ventanas modales (PocDialog).
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_setup_detail()
	_setup_field()
	#481040: fases0xf0 (Kaiba/Yugi0xff), pilas0x100: las cartas tapan
	#el fondo opaco de las fichas que alcanza los primeros pixeles de las pilas.
	_setup_phase_panel()
	add_child(_board)
	if _modern_game() and LauncherSettings.centered_phase_bar:
		# Sobre las cartas (esta entre las filas de monstruos) y bajo animaciones y cursor.
		PhaseBar.configure()
		_phase_bar = PhaseBar.new()
		add_child(_phase_bar)
		if not is_instance_valid(Game._mobile_pointer):
			_phase_bar.shortcuts = _phase_shortcuts()
	var draggable: bool = _modern_game() and LauncherSettings.drag_cards and not is_instance_valid(Game._mobile_pointer)
	if _modern_game() and (LauncherSettings.manual_zones or draggable) and not is_instance_valid(Game._mobile_pointer):
		_zone_picker = ZonePicker.new()
		add_child(_zone_picker)
	if draggable:
		_drag = CardDrag.new()
		_drag.landed.connect(_drop_play)
		_drag.returned.connect(_drag_release)
		add_child(_drag)
	_setup_cursor()
	# En movil el menu tactil (mobile_pointer.gd) ya simula estos clics: no se duplica.
	if _modern_game() and LauncherSettings.card_context_menu and not is_instance_valid(Game._mobile_pointer):
		_card_menu = CardMenu.new()
		_card_menu.chosen.connect(_on_card_menu_chosen)
		_card_menu.dismissed.connect(_card_menu_release)
		add_child(_card_menu)
	_info = _label(Vector2(238, 66), Vector2(552, 22), 12)
	_log = _label(Vector2(240, 280), Vector2(300, 60), 12)
	_log.clip_text = true
	# El original no escribe turno, fase ni mensajes sobre el tablero: solo el panel de
	# fases, los cuadros y el panel de detalle. Estas etiquetas solo se usan si faltan datos.
	_info.visible = false
	_log.visible = false
	_duel = _create_duel()
	if _duel == null:
		if not checkpoint_to_resume.is_empty():
			_show_resume_error()
			return
		_log.text = "Faltan los datos del motor de duelo."
		_log.visible = true
		return
	_duel.manual_zones = _zone_picker != null and LauncherSettings.manual_zones
	_duel.manual_draw = _modern_game() and LauncherSettings.manual_draw and not is_instance_valid(Game._mobile_pointer)
	if checkpoint_enabled:
		_checkpoint_image = Checkpoint.image_id(_duel)
	if checkpoint_to_resume.is_empty():
		if not _start_duel():
			return
		if checkpoint_enabled:
			var err := Checkpoint.save(self, true)
			if err != OK:
				push_warning("Duel checkpoint: " + error_string(err))
	elif Checkpoint.restore_engine(_duel, checkpoint_to_resume, _checkpoint_image):
		_replay_decks.assign(checkpoint_to_resume.decks)
		_replay_options = checkpoint_to_resume.options
		_replay_seed = checkpoint_to_resume.seed
	else:
		_duel = null
		_show_resume_error()
		return
	if game == "kaiba" and not is_instance_valid(Game._mobile_pointer):
		preload("res://scenes/duel/duel_warmup_kaiba.gd").start(_duel, _replay_decks)
	_ph_p = _duel.options & 1
	# Hoja con la que se comprueba el raton: pha_s_dr en Yugi, ph_b_dr (indice 0) en Kaiba.
	var mask_tex := Assets.texture("kaiba/duel/phase/ph_b_dr.png" if game == "kaiba" else "%s/duel/phase/pha_s_dr.png" % game)
	_phase_mask = Assets.pixels(mask_tex) if mask_tex != null else null
	_duel.input_right_held_query = func() -> bool: return PlatformInput.mouse_pressed(MOUSE_BUTTON_RIGHT)
	_setup_presentation(true)
	if _drag != null: _visual.on_hand_play = _on_hand_play
	if _slam != null and _phase_bar != null: _slam.shake.table.append(_phase_bar)
	if _slam != null and _drag != null: _slam.shake.table.append(_drag)   # la carta recien soltada
	if _fusion_fx != null and _phase_bar != null: _fusion_fx.stage.append([_phase_bar, 0.0])
	if DuelCamera.enabled():
		var camera := DuelCamera.new()
		camera.board = _board
		camera.visual = _visual
		camera.phase_bar = _phase_bar
		add_child(camera)
	if _modern_game() and (LauncherSettings.usable_cards != "off" or LauncherSettings.summon_marks):
		_usable = preload("res://scenes/duel/duel_usable.gd").new()
		_usable.style = LauncherSettings.usable_cards
		_usable.monsters = LauncherSettings.summon_marks
		_usable.duel = _duel
		_usable.board = _board
		_usable.asking = _choosing_card
		_usable.drawing = _effect_showing
		_usable.hand = _hand_sprite
		add_child(_usable)
	if game == "kaiba" and LauncherSettings.fusion_menu != "original" and not is_instance_valid(Game._mobile_pointer):
		_fusion_visor = preload("res://scenes/duel/duel_fusion_visor.gd").new()
		_fusion_visor.duel = _duel
		_fusion_visor.hand = _hand_sprite
		_fusion_visor.hovered = func() -> Dictionary: return _hover_card
		add_child(_fusion_visor)
		if _fusion_fx != null: _fusion_fx.counted = true
	if not checkpoint_to_resume.is_empty():
		if not checkpoint_to_resume.initial:
			Checkpoint.restore_board(self, checkpoint_to_resume)
		checkpoint_to_resume = {}
	_help = DuelHelp.new()
	_help.setup(game)
	add_child(_help)
	Audio.play_music(preload("res://scenes/duel/duel_music.gd").path(game, Game.duel_mode, _shown_lp()))
	_redraw()


func _show_resume_error() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Continuar" if Assets.lang == "s" else "Continue"
	dialog.dialog_text = ("No se pudo cargar el duelo con los datos instalados." if Assets.lang == "s"
			else "The duel could not be loaded with the installed game data.")
	preload("res://scenes/launcher/dialog_theme.gd").apply(dialog)
	add_child(dialog)
	dialog.confirmed.connect(Game.open_launcher)
	dialog.canceled.connect(Game.open_launcher)
	dialog.popup_centered.call_deferred(Vector2i(480, 120))


func _read_deck_json(path: String) -> Variant:
	if RivalDecksKaiba.is_mine(path):
		var made := RivalDecksKaiba.deck(path)
		return null if made.is_empty() else made
	if RivalDecks.is_mine(path) or RivalDecks.is_new(path):
		var own := RivalDecks.deck(path)
		return null if own.is_empty() else own
	if path.is_absolute_path() and FileAccess.file_exists(path):
		return JSON.parse_string(FileAccess.get_file_as_string(path))
	return Assets.read_json(path)


func _start_duel() -> bool:
	# Deck.ydc y file/deck_y/k/j.txt convertidos por pocx; Joey no trae demos.ydr.
	var decks: Array[Dictionary] = []
	for name in ["starter_deck", "rival_deck"]:
		var original: Variant = Assets.read_json("%s/file/%s.json" % [game, name])
		if not original is Dictionary:
			push_error("Mazo original no encontrado: %s/file/%s.json" % [game, name])
			_log.text = "Falta el mazo original de " + game + "."
			_log.visible = true
			return false
		decks.append({"main": PackedInt32Array(original.get("main", [])), "side": PackedInt32Array(original.get("side", [])), "fusion": PackedInt32Array(original.get("fusion", []))})
	# Mazo de Yugi elegido por 0x437c60 al entrar desde el menu (cpu*.ydc convertido a json).
	var rival: Variant = _read_deck_json(Game.rival_deck) if Game.rival_deck != "" and Paths.cmdline_value("scenario") == "" else null
	if rival is Dictionary:
		decks[1] = {"main": PackedInt32Array(rival.get("main", [])), "side": PackedInt32Array(rival.get("side", [])),
				"fusion": PackedInt32Array(rival.get("fusion", []))}
	var active: Dictionary = SaveData.data.get("decks", {}).get(game, {})
	if active.get("main", []).size() >= 40 and active.get("main", []).size() <= 80:
		decks[0] = {"main": PackedInt32Array(active.get("main", [])), "side": PackedInt32Array(active.get("side", [])), "fusion": PackedInt32Array(active.get("fusion", []))}
		_source = "Tu mazo activo · rival: " + (Game.rival_deck.get_file() if rival is Dictionary else "mazo original")
	else:
		_source = "Mazos originales (sin mazo activo válido)"
	decks = _prepare_duel_decks(decks)
	if decks.size() != 2:
		_log.text = "No se pudieron preparar los dos mazos del duelo."
		_log.visible = true
		set_process(false)
		return false
	# Herramienta de desarrollo: --scenario=<nombre> prepara mano y campo (ver DuelScenario).
	var scenario: DuelScenario = null
	var scenario_name := Paths.cmdline_value("scenario")
	if scenario_name != "":
		scenario = DuelScenario.load_named(scenario_name)
		if scenario == null:
			printerr("Escenario no encontrado: ", scenario_name, " (disponibles: ", ", ".join(DuelScenario.list()), ")")
	var first := 1 if _start_options < 0 else _start_options
	# Con --ui-replay, la semilla del duel_start de la traza (la que el original pasa a 5418a0).
	var rand_seed := Debug.next_duel_seed()
	if rand_seed < 0:
		rand_seed = int(Time.get_unix_time_from_system()) & 0x7fffffff
	if scenario != null:
		decks = scenario.build_decks(decks)
		first = scenario.first
		if scenario.seed >= 0:
			rand_seed = scenario.seed
		_source = "Escenario: " + scenario_name
	# Duelo LAN de Joey (D17, modo 3): mazo del rival recibido con 0xf004 y semilla de la
	# sesion (0xf005); cada lado se ve como jugador 0 y el rival llega por la red.
	_lan = Game.duel_mode == 3 and Lan.active()
	if _lan:
		var remote: Dictionary = Game.lan_rival_deck
		decks[1] = {"main": PackedInt32Array(remote.get("main", [])), "side": PackedInt32Array(remote.get("side", [])),
				"fusion": PackedInt32Array(remote.get("fusion", []))}
		rand_seed = Game.lan_seed
		_source = "Duelo LAN contra " + Lan.remote_name
		if scenario != null:
			printerr("Escenario ignorado en el duelo LAN")
			scenario = null
		_duel.start_network(decks, first, rand_seed, Lan)
		_wait_label = DuelWaitLabel.new()
		_wait_label.setup(game)
		add_child(_wait_label)
	else:
		if game != "joey": first |= LauncherSettings.fair_options()
		_duel.start_normal(decks, first, rand_seed)
	_replay_decks = decks
	_replay_options = first
	_replay_seed = rand_seed
	if scenario != null:
		for warning in scenario.apply(_duel):
			printerr("Escenario: ", warning)
	return true


func _notification(what: int) -> void:
	if what == NOTIFICATION_EXIT_TREE and _duel != null and _duel.has_method("stop_thinking"):
		_duel.stop_thinking()
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and _drag != null:
		_drag_cancel()
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST]:
		_save_checkpoint(true)
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE]:
		Checkpoint.Store.settle()


func _save_checkpoint(retry_failed := false) -> void:
	if not checkpoint_enabled or _finished or _visual == null or Game._screen != self:
		return
	if not _waiting_for_player() or not _duel.list_open.is_empty() or not _duel.dialog_open.is_empty() \
			or not _duel.ui_pending.is_empty() or _duel.animation_request_pending() \
			or not _visual.active.is_empty() or not _visual.pending.is_empty() \
			or _visual.card_objects_busy(true) or _visual._chains_busy() \
			or _visual._markers_busy() or _visual._battle["state"] != 0:
		return
	if _duel is JoeyPresentationAdapter:
		var jm := (_duel as JoeyPresentationAdapter).engine.m
		if (jm.u16(0xa55c86) & 1) != 0 or (jm.u32(0xa55c88) & 1) != 0 \
				or (jm.u32(0xa57810) & 2) != 0 or (jm.u16(0xa57804) & 4) != 0:
			return
	var lp := _shown_lp()
	if 0 in lp:
		return
	var signature := [_duel.executed, _duel.m.u16(0xa133f0), _duel.m.u16(0xa133f2), _ph_phase, lp]
	if signature != _checkpoint_signature or (retry_failed and _checkpoint_write_failed):
		var err := Checkpoint.save(self)
		_checkpoint_signature = signature
		_checkpoint_write_failed = err != OK
		if _checkpoint_write_failed:
			push_warning("Duel checkpoint: " + error_string(err))

func _process(_delta: float) -> void:
	if _duel == null:
		return
	if _card_menu_active():
		if _menu_unlock_pending and _press_bits == 0:
			_card_menu_release()
		elif _finished or not _duel.dialog_open.is_empty() or not _duel.list_open.is_empty():
			_card_menu_release()
	if _drag != null: _watch_drag()
	if _draw_fx != null: _draw_fx.set_waiting(_draw_waiting())
	if _zone_picker != null:
		_zone_picker.set_zones(_duel.zone_pick["zones"] if _zone_picking() else [])
		_zone_picker.point(_pointer_pos)
	# Ka437f80 / Jo44dd00: los objetos de mascara1 solo avanzan con
	# sombreado apagado y contador0. El tick que crea op14 ya paso por aqui;
	# el que termina de cerrarlo sigue congelado y se reanuda en el siguiente.
	var mask_one_active: bool = _visual == null or not _visual._start_banner_shade
	if mask_one_active:
		_tick_card_stats(_delta)
	if _visual != null:
		_visual.pointer = DuelCamera.unproject(_pointer_pos)
	if mask_one_active:
		_ph_clock += NativeClock.ticks(_delta)
		while _ph_clock >= 1.0:
			_ph_clock -= 1.0
			_ph_blend.tick()
			_phase_panel_tick()
			if _duel.dialog_open.is_empty() and _duel.list_open.is_empty():
				_step_pointer()
		_ph_blend.fraction = _ph_clock
		_draw_phase_panel()
	# El original llama a 53dbf0 una vez por vuelta del bucle principal (NativeClock.HZ): el
	# motor da un paso por tick nativo, aunque la pantalla se dibuje mas a menudo.
	_engine_clock = minf(_engine_clock + NativeClock.ticks(_delta), 4.0)
	var steps := int(_engine_clock)
	_engine_clock -= steps
	if _help != null: _help.show_between(_engine_clock)
	var start_shade: bool = _visual != null and _visual._start_banner_shade
	var presenting := _advance_visual(_delta)
	if game in ["yugi", "kaiba"] and start_shade and not _visual._start_banner_shade:
		_start_banner_ack = true
	if _wait_label != null:
		# 44ba10: sin cartel mientras hay objetos de presentacion activos.
		_wait_label.waiting = not presenting and _duel.net_waiting()
	if presenting:
		# El motor no lee el raton mientras la presentacion lo detiene: el clic se pierde.
		if steps > 0: _press_bits = 0
		_phase_key = -1
		return
	if _start_banner_ack:
		if steps > 0:
			_start_banner_ack = false
			_press_bits = 0
		return
	_save_checkpoint()
	if _finished:
		# 53eda0 sin sesion (bit 4 de a133f2): el rival se fue; vuelta al titulo (escena 4).
		if _lan and (_duel.m.u8(0xa133f2) & 0x10) != 0 and _duel.winner() == 0:
			set_process(false)
			Game.lan_lost(game)
			return
		_start_result()
		return
	if steps == 0:
		return
	# Una maquina de Kaiba espera al motor: las pausas que solo cuentan tics pasan deprisa.
	if _spell_fx != null and _spell_fx.idles(): steps *= IDLE_RUSH
	var before := _duel.executed
	var phase_key := _phase_key   # vale para un solo paso, aunque lo ocupe una ventana
	_phase_key = -1
	if not _duel.dialog_open.is_empty():
		_duel.set_frame_input(_press_bits, 0, _hover_input(), -1)
		_press_bits = 0
		# 53dbf0/Jo5bc700 ejecutan la cola antes del bloqueo de cuadro. Los selectores 8/9 y
		# efectos de Joey como Time Wizard (encola 0x94 al abrir tipo 7) vacian la cola aqui.
		if int(_duel.dialog_open.get("type", 0)) in [8, 9] \
				or (_duel is JoeyPresentationAdapter and ((_duel as JoeyPresentationAdapter).engine.m.u16(JoeyMem.QUEUE_COUNT) > 0 or _duel.is_running())):
			for _i in range(steps):
				_duel.frame()
			_collect_visual_events()
			_redraw()
		_show_dialog()
		return
	if not _duel.list_open.is_empty():
		_show_list()
		return
	_drive_card_drag()
	_drive_card_menu()
	var hover := _hover_input()
	var phase_hover := _phase_hover()
	if phase_key >= 0 and _phase_shortcut_allowed(phase_key):
		# El atajo equivale a un clic en la ficha sin ninguna carta bajo el puntero.
		hover = {}
		phase_hover = phase_key
		_press_bits = 0x200
		_duel.ui_key_cursor = false
	for _i in range(steps):
		if not _duel.ui_pending.is_empty():
			# No hay menus propios: una peticion asi seria un hueco del porte.
			if not _ui_reported:
				printerr("Peticion de interfaz sin ventana del original: ", _duel.ui_pending)
				_ui_reported = true
			break
		# 0x5407f0: los clics valen para un solo fotograma del motor.
		_duel.set_frame_input(_press_bits, 0, hover, phase_hover)
		var confirm_mask := 0x201 if game == "joey" else 0x200
		var clicked := (_press_bits & confirm_mask) != 0
		_press_bits = 0
		if not _duel.frame():
			_finished = true
		# FUN_004437b0: ayuda emergente con el indice que ha pedido el motor en este fotograma.
		if _help != null:
			var help_hover := {}
			var acknowledged := _duel is JoeyPresentationAdapter and (_duel as JoeyPresentationAdapter).cursor_acknowledged()
			if not acknowledged and not hover.is_empty():
				help_hover = hover.duplicate()
				help_hover["pos"] = _help_pos(hover)
			_help.step(_duel, help_hover, clicked)
		_duel.set_frame_input(0, 0, hover, phase_hover)
		if _collect_visual_events(): break
		if not _duel.unported_calls.is_empty():
			printerr("Rutinas pendientes: ", _duel.unported_calls.keys().map(func(a): return "0x%06x" % a))
			_text = "Esta acción todavía no está disponible en esta versión. Puedes volver al título con Esc."
			_finished = true
			break
		if not _duel.dialog_open.is_empty():
			_show_dialog()
			break
		if not _duel.list_open.is_empty():
			_show_list()
			break
		if _duel.executed != before or _finished or _waiting_for_player():
			break
	_refresh_cursor(true)
	_collect_events()
	if _finished:
		if _duel.unported_calls.is_empty():
			_text = "Fin del duelo: " + ("ganaste" if _duel.winner() == 1 else "ganó la CPU" if _duel.winner() == 2 else "empate")
		_redraw()
		return
	if before != _duel.executed:
		_redraw()
	_save_checkpoint()


## 540af0/4600f0: un paso del objeto global por tick; el motor consulta el destino.
func _step_pointer() -> void:
	var at := PointerGlide.step(self, _pointer_pos)
	if at != _pointer_pos:
		_pointer_pos = at
		_hover_card = _hit_card(PointerGlide.hover(at))
		_refresh_cursor(true)

var _help: DuelHelp
var _result: DuelResult
var _checkpoint_warning: PocDialog


## Repeticion de este duelo (lo que graba 0x436f60): mazos, opciones, semilla y los comandos
## emitidos (DuelBase.recorded). La version del duelo es (DAT_005aed1c + 1) * 100.
func make_replay() -> Ydr:
	var r := Ydr.new()
	r.version = 1
	r.deck_mark = int(Time.get_unix_time_from_system()) & 0xffffffff
	r.duel_version = _duel.native_version if game == "joey" else {"yugi": 100, "kaiba": 200}.get(game, 100)
	r.options = _replay_options
	r.seed = _replay_seed
	r.decks = _replay_decks.duplicate(true)
	r.commands = _duel.recorded.duplicate()
	return r


## 0x4379d0 -> escena de resultado (0x435410) cuando el duelo termina y acaba el cartel.
func _start_result() -> void:
	if _result != null or _checkpoint_warning != null or not _duel.unported_calls.is_empty() or _duel.winner() == 0:
		return
	var winner := _duel.winner()
	# 0x53d9d0 -> 0x437440: resultado del duelo y, en match, el global.
	Game.record_duel_result(winner)
	_commit_result(winner)


func _commit_result(winner: int) -> void:
	if checkpoint_enabled:
		var err: Error
		if Game.duel_mode == 1 and Game.match_outcome == 0:
			err = Checkpoint.Store.write_match_stage(Paths.save_dir, game, "swap",
				[Game.duel_mode, Game.match_duel, Game.match_results.duplicate(), Game.match_outcome, Game.rival_deck])
		else:
			err = Checkpoint.Store.clear(Paths.save_dir)
		if err != OK:
			# No avanzar al Side ni dar premios con el duelo anterior todavía activo.
			_checkpoint_warning = preload("res://scenes/save_retry_dialog.gd").new(game)
			_checkpoint_warning.closed.connect(func(_id: String) -> void:
				_checkpoint_warning = null
				_commit_result(winner), CONNECT_ONE_SHOT)
			add_child(_checkpoint_warning)
			return
	# 0x435410: el cartel pasa a la escena de resultado (que lo encoge si gana; en match,
	# siempre, junto al tablero).
	if winner == 1 or Game.duel_mode == 1 or DuelResult.loss_cards(game, winner, _duel.m.u32(0xa114b4)) > 0 \
			or DuelResult.opens_reward(game, _duel.m.u32(0xa114b4)):
		_visual.end_banner = ""
		_visual._render()
	_result = DuelResult.new()
	var surrendered: bool = _duel is JoeyPresentationAdapter and (_duel.engine.m.u16(JoeyMem.MODE) & 0x40) != 0
	_result.setup(game, winner, _duel.m.u32(0xa114b4), surrendered, _duel.m.u16(DuelMem.pl(0) + DuelMem.P_LP) if game == "kaiba" else 0)
	# Estado 7 de 0x435410: match sin decidir -> escena 10 y siguiente duelo; si no, la salida
	# de Yugi con el resultado global. La musica la gestiona Game: en Yugi sigue sonando.
	_result.finished.connect(func() -> void:
		if Game.duel_mode == 1 and Game.match_outcome == 0:
			Game.continue_match(game)
		else:
			Game.finish_normal_duel(game, Game.match_outcome if Game.duel_mode in [0, 1, 3] else winner))
	add_child(_result)


## Posicion actual del objeto de la carta (0x410020): la mano usa su posicion animada.
func _help_pos(h: Dictionary) -> Vector2:
	var p: int = h["p"]
	var loc: int = h["loc"]
	var i: int = h["i"]
	if loc == 11:
		var n := _duel.m.u8(DuelMem.pl(p) + 2)
		var at: Vector2 = _hand_positions.get(p * 256 + i, DuelGeometry.hand(p, i, n))
		return DuelCamera.project_rival_hand(at) if p == 1 else at
	return DuelCamera.project(DuelGeometry.location(p, loc, i))


## El turno del humano espera su entrada: fase principal o de batalla sin comandos en curso.
func _waiting_for_player() -> bool:
	return (_duel.m.u16(0xa133f2) & 1) == 0 and not _duel.draw_wait_open() and not _duel.is_running() 			and _duel.m.u16(DuelMem.QUEUE_COUNT) == 0 and _duel.m.u8(0xa16180) >= 2 			and _duel.m.u8(0xa16180) < 8

## El jugador puede elegir una carta suya: nada en marcha, ni cuadros, ni objetivos pendientes.
func _choosing_card() -> bool:
	return not _finished and (_duel.m.u8(0xa13408) & 2) == 0 and _duel.dialog_open.is_empty() and _duel.list_open.is_empty() \
			and _waiting_for_player() and not _visual.busy() and (_fusion_visor == null or not _fusion_visor.busy())


## Alguna capa de animacion moderna sigue dibujando.
func _effect_showing() -> bool:
	for layer: Node2D in [_spell_fx, _attack_fx, _tribute_fx, _fusion_fx, _draw_fx]:
		if layer != null and layer.busy(): return true
	return _spell_fx != null and (_spell_fx.stars.busy() or _spell_fx.families.busy() or _spell_fx.tricks.busy() or _spell_fx.monsters.busy())


## Carta dibujada en ese puesto de la mano propia, o null.
func _hand_sprite(i: int) -> Sprite2D:
	for entry: Array in _hand_sprites:
		if entry[0] == i and is_instance_valid(entry[1]): return entry[1]
	return null


func _attackers_available() -> int:
	var available := 0
	var help := _duel.help_index
	for zone in 5:
		available += int(_duel.f571810(0, zone, 1) != 0)
	_duel.help_index = help
	return available


## Objeto bajo el cursor tal como lo ve el original: jugador, ubicacion, posicion y la carta
## (indice) del objeto visual. El mazo tambien es un objeto (ubicacion 0xd).
func _hover_input() -> Dictionary:
	var target := _menu_lock if not _menu_lock.is_empty() else _hover_card
	if target.is_empty() and game == "joey":
		# Jo596d70 (Ground Collapse) y selectores de casillas vacias consultan 0xa55044..4c.
		target = _hit_zone(PointerGlide.hover(_pointer_pos))
	if target.is_empty():
		return {}
	var p: int = target["p"]
	var loc: int = target["loc"]
	var i: int = target["i"]
	var card := 0
	if loc != 13:
		card = _duel.m.u16(_duel.f5419b0(p, loc, i)) & 0xfff
	return {"p": p, "loc": loc, "i": i, "card": card}


## 0x460f80: ficha bajo el puntero o -1. No responde mientras el panel anima (vtable +4 =
## 0x460b80). x relativa a la columna (0 <= x < 40, mitad del ancho de la hoja); para cada
## ficha en orden, y relativa a su posicion < 90 (mitad del alto) y el pixel (x, y) de la
## hoja 0 (pha_s_dr) no transparente (vtable +0x6c). Las fichas se solapan 8 px: gana la
## primera con pixel opaco.
func _phase_hover() -> int:
	if _phase_busy() or _card_menu_active() or not _drag_card.is_empty():
		return -1
	if _phase_bar != null:
		return PhaseBar.hit(DuelCamera.affine_at(PhaseBar.CENTER).affine_inverse() * _pointer_pos)
	if _phase_mask == null:
		return -1
	var pos := Vector2i(_pointer_pos.floor())
	if game == "kaiba":
		return _phase_hover_kaiba(pos)
	if game == "joey":
		# Jo4812e0: rectangulo 29x54, y relativa en [3,57), sin mascara de pixeles.
		var x := pos.x - _ph_pos[0][0]
		if x < 0 or x >= 29: return -1
		for k in 6:
			var y := pos.y - _ph_pos[k][1]
			if y >= 3 and y < 57: return k
		return -1
	var x := pos.x - int(PHASE_ORIGIN.x)
	if x < 0 or x >= int(PHASE_CELL.x):
		return -1
	for k in 6:
		var y := pos.y - int(PHASE_ORIGIN.y) - PHASE_STEP * k
		if y < int(PHASE_CELL.y) and y >= 0 and _phase_mask.get_pixel(x, y).a > 0.5:
			return k
	return -1


## Kaiba 0x463100: x relativa a la ficha 0 dentro de la primera celda (ancho / 8) y el pixel
## (x, y - y de la ficha k) de ph_b_dr no transparente (vtable +0x6c); gana la primera ficha.
func _phase_hover_kaiba(pos: Vector2i) -> int:
	var cell_w := _phase_mask.get_width() / 8
	var x := pos.x - _ph_pos[0][0]
	if x < 0 or x >= cell_w:
		return -1
	for k in 6:
		var y := pos.y - _ph_pos[k][1]
		if y >= 0 and y < _phase_mask.get_height() and _phase_mask.get_pixel(x, y).a > 0.5:
			return k
	return -1


## 0x460b80: el panel esta animando (volteo de entrada o fundido de la fase actual).
func _phase_busy() -> bool:
	return _ph_intro < 0x200 or _ph_fade < 0x80


func _collect_visual_events() -> bool:
	for n in range(_visual_event_pos, _duel.events.size()):
		var e: Dictionary = _duel.events[n]
		if e.get("kind", "") == "phase":
			_phase_panel_set(int(e.get("p", 0)) & 1, int(e.get("phase", 0)))
			_turn_shown = _duel.m.u16(0xa133f0) + 1
	return super._collect_visual_events()


## Ventana de la lista de seleccion del original (FUN_0042e820) mientras el motor la tiene
## abierta (Duel.list_open); se crea al aparecer y se libera sola al cerrarse.
func _show_list() -> void:
	if _list_window != null and is_instance_valid(_list_window):
		return
	# Mirar el cementerio o el mazo de fusion: vista propia. En movil, la lista original, que es
	# la que sabe desplazar mobile_pointer.gd.
	if _modern_game() and LauncherSettings.modern_card_viewer and CardViewer.handles(_duel.list_open) \
			and not is_instance_valid(Game._mobile_pointer):
		_list_window = CardViewer.new()
		_list_window.setup(self, _duel, _replay_decks)
	elif _fusion_visor != null and _duel._dialog_msg == FUSION_NOTICES[0]:
		_list_window = FusionMenu.new()
		_list_window.style = LauncherSettings.fusion_menu
		_list_window.setup(self, _duel)
	elif _picks_cards() and PickMenu.handles(_duel.list_open) and _duel._dialog_msg != FUSION_NOTICES[0]:
		_list_window = PickMenu.new()
		_list_window.notice = _list_notice
		_list_window.setup(self, _duel)
	else:
		_list_window = preload("res://scenes/duel/duel_list_window.gd").new()
		_list_window.setup(self, _duel, game)
	_list_notice = -1
	add_child(_list_window)


## Las listas para elegir cartas salen en duel_pick_menu.gd.
func _picks_cards() -> bool:
	return game == "kaiba" and LauncherSettings.modern_card_viewer and not is_instance_valid(Game._mobile_pointer)


## Con la vista de cartas abierta, el detalle lo decide ella y no el tablero que tapa.
func _tick_preview_hover() -> void:
	if (is_instance_valid(_list_window) and (_list_window is CardViewer or _list_window is PickMenu)) or (_drag != null and _drag.active()):
		_detail_this_tick = false
		return
	super._tick_preview_hover()


func _cursor_action() -> int:
	if _duel == null or not _duel.dialog_open.is_empty() or not _duel.list_open.is_empty():
		return -1
	if (_card_menu != null and _card_menu.is_open()) or (_drag != null and _drag.active()):
		return -1
	return _duel.cursor_action if _duel.cursor_action > 0 else -1


func _input(event: InputEvent) -> void:
	if _draw_waiting() and _draw_input(event):
		return
	if _drag != null and _drag_input(event):
		return
	if _card_menu != null and (event is InputEventMouseButton or event is InputEventMouseMotion) and _card_menu_input(event):
		return
	super._input(event)
	if _zone_picking() and event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_duel.answer_zone(_zone_picker.hit(event.position))
		elif event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			_duel.cancel_zone()
		return
	if event is InputEventMouseButton and event.pressed and _duel != null:
		if event.button_index == MOUSE_BUTTON_LEFT and _spell_fx != null and _spell_fx.skip(): return
		if not _duel.dialog_open.is_empty() and int(_duel.dialog_open.get("type", 0)) not in [8, 9]:
			return  # la ventana del cuadro atiende sus propios clics
		if event.button_index == MOUSE_BUTTON_LEFT:
			_press_bits |= 0x200
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_press_bits |= 0x100


## Ventana del cuadro de dialogo del original (duel_dialog_window.gd; 431db0, 431ee0, 432050,
## 432240, 432400, 432570, 4326a0). El texto lo compone _dialog_text.
func _show_dialog() -> void:
	if _dialog_box != null:
		return
	# El menu de fusion y el visor de materiales ya lo dicen: esos avisos se aceptan solos.
	var notice := int(_duel.dialog_open.get("msg", -1))
	if _fusion_visor != null and notice in FUSION_NOTICES:
		if notice != FUSION_NOTICES[0]: _fusion_visor.start()
		_duel.answer_dialog(0)
		return
	if int(_duel.dialog_open.get("type", -1)) == 0 and PickMenu.NOTICES.has(notice) and _picks_cards() \
			and (notice != 0x2c or not _duel._l_field_material()):   # 0x2c, «quedan %d»: tambien al elegir en el campo
		_list_notice = notice
		_duel.answer_dialog(0)
		return
	var window: Node2D = preload("res://scenes/duel/duel_dialog_window.gd").new()
	window.setup(self, _duel, game, _dialog_text(_duel.dialog_open))
	add_child(window)
	_dialog_box = window


## Texto del cuadro con las sustituciones del motor (DuelBase._dialog_subs): el nombre de una
## carta o el texto de otro mensaje en el primer "%s" (0x53fac0), un numero en el primer "%d"
## (0x53fb40) y "<BR>" + otro mensaje al final (0x53f9f0).
func _dialog_text(d: Dictionary, keep_marks := true) -> String:
	return preload("res://scenes/duel/duel_dialog_text.gd").format(_dialogs, d, keep_marks, game)


func _answer_dialog(value: int) -> void:
	if _dialog_box != null:
		_dialog_box.begin_close()
		_duel.dialog_close(value)
	else:
		_duel.answer_dialog(value)
	_refresh_cursor(true)


func _dialog_gone(window: Node2D) -> void:
	if _dialog_box != window:
		return
	_dialog_box = null
	_duel.dialog_gone()
	_refresh_cursor(true)


func _collect_events() -> void:
	while _event_pos < _duel.events.size():
		var e: Dictionary = _duel.events[_event_pos]
		_event_pos += 1
		var data: Dictionary = e
		_detail_event(data)
		if data.get("kind", "") == "cursor" and _duel.ui_key_cursor:
			# FUN_0053f7e0 -> FUN_00540bd0/00540af0: el teclado desliza el puntero.
			var at := DuelGeometry.location(int(data["p"]) & 1, int(data["loc"]), int(data["i"]), _duel.m.u8(DuelMem.pl(int(data["p"]) & 1) + 2))
			if game == "joey" and int(data["loc"]) == DuelMem.LOC_BANISH:
				at = DuelGeometry.JOEY_EXCLUDED[int(data["p"]) & 1]
			if int(data["loc"]) == 11:
				at += DuelGeometry.hand_cursor_offset(int(data["p"]) & 1)
				if int(data["p"]) & 1 == 1: at = DuelCamera.project_rival_hand(at)
			else: at = DuelCamera.project(at)
			PointerGlide.request(_pointer_pos, at, game)
			_hover_card = _hit_card(PointerGlide.hover(_pointer_pos))
			if not _hover_card.is_empty():
				_set_preview(_hover_card["id"] if _hover_card["known"] else -1, _is_rival_hand_card(_hover_card))
				_preview_zone = _monster_zone(_hover_card)
		var message: int = int(data.get("message", data.get("msg", -1)))
		if message >= 0:
			var pages := _dialog(message)
			if not pages.is_empty():
				_text = "\n".join(pages)

func _redraw() -> void:
	if _duel == null:
		return
	super._redraw()
	if _usable != null: _usable.dress()
	for p in 2:
		if _duel.m.u8(0xa11947 + p * DuelMem.PLAYER_SIZE) > 0:
			_register_card(DuelGeometry.DECK[p], CARD_SIZE, p, 13, 0, 0, false)
	_draw_phase_panel()
	var turn := _duel.m.u16(0xa133f2)
	var phase := (turn >> 1) & 7
	_info.text = "Turno: %s · %s" % ["CPU" if turn & 1 else "tuyo", PHASES[phase] if phase < 6 else "-"]
	_refresh_cursor()

## 0x461350 (+0x16c): ficha que el motor ilumina al consultar el panel. Solo lo consulta en
## la espera de la fase principal o de batalla del humano cuando no hay ningun objeto bajo el
## cursor (0x571530 devuelve 0); entonces vale BP desde principal 1 si se puede atacar
## (0x571d30), principal 2 desde batalla y EP. 0x461080 la borra tras dibujarla.
func _phase_glow() -> int:
	if _duel == null or _finished or not _duel.dialog_open.is_empty() or not _hover_card.is_empty():
		return -1
	if (_duel.m.u16(0xa133f2) & 1) != 0 or not _waiting_for_player() or (_visual != null and _visual.busy()):
		return -1
	if (_duel.m.u8(0xa13408) & 2) != 0:
		return -1
	var hover := _phase_hover()
	return hover if _phase_reachable(hover) else -1


## 0x461350: fichas a las que se puede pasar desde la fase actual.
func _phase_reachable(k: int) -> bool:
	return (k == 3 and _ph_phase == 2 and _duel.f571d30(0) != 0) or (k == 4 and _ph_phase == 3) or k == 5


# --- Atajos de teclado de fase (solo con la barra centrada; no existen en el original) --------

## {ficha: letra} sin las teclas que el jugador haya asignado a otra accion del duelo.
func _phase_shortcuts() -> Dictionary:
	var result := {}
	for k: int in PHASE_KEYS:
		var event := InputEventKey.new()
		event.keycode = PHASE_KEYS[k]
		if preload("res://core/duel_input.gd").bits(event, game) == 0:
			result[k] = OS.get_keycode_string(PHASE_KEYS[k])
	return result


## Ficha del atajo pulsado o -1. `physical_keycode` cubre el 2 en teclados AZERTY.
func _phase_shortcut(event: InputEventKey) -> int:
	if _phase_bar == null or event.ctrl_pressed or event.alt_pressed or event.meta_pressed:
		return -1
	for k: int in _phase_bar.shortcuts:
		if event.keycode == PHASE_KEYS[k] or (k == 4 and event.physical_keycode == PHASE_KEYS[k]):
			return k
	return -1


## Mismas condiciones que iluminar la ficha con el raton, salvo la carta bajo el puntero.
func _phase_shortcut_allowed(k: int) -> bool:
	if _duel == null or _finished or not _duel.dialog_open.is_empty() or not _duel.list_open.is_empty():
		return false
	if _phase_busy() or _card_menu_active() or (_visual != null and _visual.busy()):
		return false
	if (_duel.m.u16(0xa133f2) & 1) != 0 or not _waiting_for_player() or (_duel.m.u8(0xa13408) & 2) != 0:
		return false
	return _phase_reachable(k)


## 0x461080. Tras el volteo (+0x168 >= 0x200) cada ficha es la celda (columna, fila) de su hoja
## pha_s_*: fila 1 si el jugador +0x15c no es 0; columna 1 para la fase actual, que aparece
## con un fundido sobre la columna 0 (alfa +0x164*2) hasta +0x164 = 0x80. La ficha iluminada
## repite la columna 0 sumada con 0x40 (vtable +0xb0). Durante el volteo la ficha k espera
## hasta +0x168 = 24k+64 con la celda de la fila del jugador anterior y despues muestra la
## columna 8 - min(t,64)/8 de su tira (pha_b_* para el jugador 0, pha_r_* para el 1), 3 px
## mas abajo.
func _draw_phase_panel() -> void:
	if _phase_bar != null:
		# Mismo estado que el panel original; la fraccion del tick suaviza volteo y fundido.
		var intro := float(_ph_intro) + (8.0 * _ph_clock if _ph_intro < 0x200 else 0.0)
		var fade := float(_ph_fade) + (8.0 * _ph_clock if _ph_intro >= 0x200 and _ph_fade < 0x100 else 0.0)
		if _turn_shown == 0 and _duel != null: _turn_shown = _duel.m.u16(0xa133f0) + 1
		_phase_bar.set_state(_ph_p, _ph_phase, fade, intro, _phase_glow(), _turn_shown)
		return
	if game == "kaiba":
		_draw_phase_panel_kaiba(_phase_glow())
		return
	var glow := _phase_glow()
	var fade_alpha: float = _ph_blend.at(["fade", _ph_p, _ph_phase], (_ph_fade << 1) & 0xff) if _ph_fade < 0x80 else 0.0
	# Jo4817e2: pulsa desde256 hasta768, alfa255 hasta reiniciar1024.
	var pulse_alpha: float = 255.0
	if game == "joey" and _ph_fade >= 0x100 and _ph_fade < 0x300:
		pulse_alpha = _ph_blend.at(["pulse", _ph_p, _ph_phase], 127 + absi(DuelVisualMath.cos_fx((_ph_fade - 256) / 2) >> 9))
	var state := [_ph_p, _ph_phase, _ph_fade if game == "joey" or _ph_fade < 0x80 else 0x80, _ph_intro, glow, fade_alpha, pulse_alpha]
	if state == _ph_drawn:
		return
	_ph_drawn = state
	for c in _phase_layer.get_children():
		c.free()
	var row := 1 if _ph_p != 0 else 0
	for k in 6:
		var at := Vector2(_ph_pos[k][0], _ph_pos[k][1]) if game == "joey" else PHASE_ORIGIN + Vector2(0, PHASE_STEP * k)
		var sheet := "%s/duel/phase/pha_s_%s.png" % [game, PHASE_NAMES[k]]
		if _ph_intro < 0x200:
			var t := _ph_intro - k * 24 - 0x40
			if t < 0:
				_phase_cell(sheet, at, Vector2(0, 1 - row), 1.0)
			else:
				var strip := "%s/duel/phase/pha_%s_%s.png" % [game, "b" if _ph_p == 0 else "r", PHASE_NAMES[k]]
				var offset := Vector2.ZERO if game == "joey" else Vector2(0, 3)
				_phase_cell(strip, at + offset, Vector2(8 - (mini(t, 0x40) >> 3), 0), 1.0)
			continue
		if k == _ph_phase:
			if _ph_fade < 0x80:
				_phase_cell(sheet, at, Vector2(0, row), 1.0)
				_phase_cell(sheet, at, Vector2(1, row), fade_alpha / 255.0)
			elif game == "joey" and _ph_fade >= 0x100:
				_phase_cell(sheet, at, Vector2(0, row), 1.0)
				_phase_cell(sheet, at, Vector2(1, row), pulse_alpha / 255.0)
			else:
				_phase_cell(sheet, at, Vector2(1, row), 1.0)
			continue
		_phase_cell(sheet, at, Vector2(0, row), 1.0)
		if k == glow:
			_phase_cell(sheet, at, Vector2(0, row), 64.0 / 255.0, true)


func _phase_cell(path: String, at: Vector2, cell: Vector2, alpha: float, add := false) -> void:
	var tex := Assets.texture(path)
	if tex == null:
		return
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.region_enabled = true
	var cell_size := Vector2(40, 75) if game == "joey" else PHASE_CELL
	s.region_rect = Rect2(cell * cell_size, cell_size)
	s.position = at
	s.modulate.a = alpha
	if add:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		s.material = mat
	_phase_layer.add_child(s)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _duel == null:
		Audio.stop_music()
		Game.open_title(game, "duel")
	elif _drag != null and not _drag_card.is_empty():
		pass   # con una carta en la mano del raton, el teclado espera
	elif event is InputEventKey and event.pressed and not event.echo and _duel != null:
		var bit: int = preload("res://core/duel_input.gd").bits(event, game)
		if _draw_waiting() and bit & 1:
			_duel.answer_draw()
		elif _zone_picking():
			_zone_key(bit)
		elif bit != 0:
			_press_bits |= bit
			if bit & 0xfff00f0:
				_duel.ui_key_cursor = true
		else:
			var tile := _phase_shortcut(event)
			if tile >= 0 and _phase_shortcut_allowed(tile):
				_phase_key = tile
	elif event is InputEventMouseMotion and _duel != null:
		if not PointerGlide.drove(event.position):
			PointerGlide.cancel()
			_duel.ui_key_cursor = false


# --- Robo manual (Yugi y Kaiba en PC; no existe en el original) ---------------------------------

## El motor espera que el jugador robe la carta de su turno.
func _draw_waiting() -> bool:
	return _draw_fx != null and _duel != null and not _finished and _duel.draw_wait_open() \
			and _duel.dialog_open.is_empty() and _duel.list_open.is_empty()


## Clic en el mazo, o tirar de la carta y soltarla. Devuelve true si el evento se queda aqui.
func _draw_input(event: InputEvent) -> bool:
	if event is InputEventMouseMotion:
		_draw_fx.point(event.position)
		if not _draw_fx.pulling(): return false
		_pointer_pos = event.position
		_refresh_cursor(true)
		return true
	if event is not InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT: return false
	if event.pressed: return _draw_fx.press(event.position)
	if _draw_fx.release(): _duel.answer_draw()
	return false


# --- Eleccion de casilla (Yugi y Kaiba en PC; no existe en el original) -------------------------

## El motor espera que el jugador elija donde colocar la carta que esta jugando.
func _zone_picking() -> bool:
	return _zone_picker != null and _duel != null and not _finished and _duel.zone_pick_open()


## Izquierda y derecha recorren las casillas, Intro elige y Esc anula.
func _zone_key(bit: int) -> void:
	if bit & 0x102:
		_duel.cancel_zone()
	elif bit & 1:
		_duel.answer_zone(_zone_picker.selected)
	elif bit & 0x30:
		_zone_picker.move(1 if bit & 0x10 else -1)


# --- Menu contextual de acciones (Yugi y Kaiba en PC; no existe en el original) -----------------

func _card_menu_active() -> bool:
	return (_card_menu != null or _drag != null) and ((_card_menu != null and _card_menu.is_open()) or not _menu_request.is_empty() \
			or _menu_action != 0 or _menu_unlock_pending)


## Carta propia (mano, monstruo, magia/trampa) cuyas acciones se pueden elegir ahora, o {}.
## Fuera de esos casos el clic derecho conserva su uso original: cancelar un ataque o una
## cadena y elegir objetivos o materiales.
func _card_menu_target(point: Vector2) -> Dictionary:
	if _duel == null or _finished or not _duel.dialog_open.is_empty() or not _duel.list_open.is_empty():
		return {}
	if not _waiting_for_player() or (_visual != null and _visual.busy()):
		return {}
	if (_duel.m.u8(0xa13408) & 2) != 0 or _duel.m.u8(0xa1340c) >= 2:
		return {}
	if _visual != null and int(_visual._battle.get("state", 0)) == 3:
		return {}
	if _duel.chain_prompt_selecting():
		return {}
	var hit := _hit_card(point)
	if hit.is_empty() or int(hit.get("p", -1)) != 0 or int(hit.get("loc", -1)) not in [0, 5, 11]:
		return {}
	return hit


## Raton mientras el menu existe. Devuelve true si el evento no debe llegar al duelo.
func _card_menu_input(event: InputEvent) -> bool:
	if not _card_menu_active():
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			var hit := _card_menu_target(event.position)
			if hit.is_empty():
				return false
			_menu_request = {"card": hit, "seen": 0}
			_menu_lock = hit
			return true
		return false
	# Abierto o ejecutando: el puntero se mueve, pero el motor sigue viendo la carta elegida.
	_pointer_pos = event.position
	if event is InputEventMouseMotion:
		_card_menu.hover(event.position)
	elif event.pressed:
		if _card_menu.is_open():
			if event.button_index == MOUSE_BUTTON_LEFT:
				_card_menu.click(event.position)
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				_card_menu_release()
	_refresh_cursor(true)
	return true


## Un paso por fotograma del motor, antes de enviarle la entrada.
func _drive_card_menu() -> void:
	if _card_menu == null and _drag == null:
		return
	if not _menu_request.is_empty():
		# La mascara 0xa1340a se calcula al senalar la carta: se espera un paso con la carta fijada.
		_menu_request["seen"] = int(_menu_request["seen"]) + 1
		var mask := _duel.m.u16(0xa1340a)
		if int(_menu_request["seen"]) > 1 and (_duel.m.u8(0xa13408) & 1) != 0 and mask != 0:
			_open_card_menu(mask)
		elif int(_menu_request["seen"]) > 8:
			_card_menu_release()
		return
	if _menu_action == 0 or _menu_unlock_pending or _press_bits != 0:
		return
	if _duel.cursor_action == _menu_action:
		_press_bits = 0x200   # el izquierdo ejecuta la accion mostrada
		_menu_action = 0
		_menu_unlock_pending = true
	elif _menu_tries > 0:
		_menu_tries -= 1
		_press_bits = 0x100   # el derecho pasa a la siguiente accion
	else:
		_card_menu_release()


## Acciones (como cursor_action: indice + 1) de la mascara 0xa1340a, en el orden del original.
func _card_actions(mask: int) -> Array[int]:
	var ordered: Array[int] = []
	for i in 12:
		var action := _duel.m.u8(0x59df1c + i * 4)
		if (mask & (1 << action)) != 0 and action + 1 < CardMenu.MENU_TEXT["e"].size():
			ordered.append(action + 1)
	return ordered


func _open_card_menu(mask: int) -> void:
	var card: Dictionary = _menu_request["card"]
	_menu_request = {}
	var ordered := _card_actions(mask)
	if ordered.is_empty():
		_card_menu_release()
		return
	var shown: Rect2 = card["rect"]
	if int(card["loc"]) != DuelMem.LOC_HAND: shown = DuelCamera.affine_at(shown.get_center()) * shown
	_card_menu.open(card, ordered, shown, game, _duel.cursor_action)
	_card_menu.hover(_pointer_pos)
	_refresh_cursor(true)


func _on_card_menu_chosen(action: int) -> void:
	_menu_action = action
	_menu_tries = 12


func _card_menu_release() -> void:
	_menu_request = {}
	_menu_action = 0
	_menu_unlock_pending = false
	_menu_lock = {}
	if _card_menu != null:
		_card_menu.close()
	var hover := _hit_card(_pointer_pos)
	if hover != _hover_card:
		_hover_card = hover
		_redraw()
	_refresh_cursor(true)


# --- Arrastrar cartas de la mano (Yugi y Kaiba en PC; no existe en el original) -----------------

## Raton y Esc mientras hay una carta pulsada o en el aire. Devuelve true si el evento se queda aqui.
func _drag_input(event: InputEvent) -> bool:
	if _drag_card.is_empty():
		# Mientras la carta cae, vuelve o la coloca el juego, los clics se pierden, como en las
		# demas animaciones.
		if _drag.active() and event is InputEventMouseButton:
			return true
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT \
				and not _card_menu_active() and not _zone_picking():
			var card := _card_menu_target(event.position)
			if int(card.get("loc", -1)) == DuelMem.LOC_HAND:
				super._input(event)
				_duel.ui_key_cursor = false
				_drag_card = card
				_drag_from = event.position
				_drag_steps = 0
				_menu_lock = card   # el motor sigue viendo esta carta bajo el puntero
				return true
		return false
	if event.is_action_pressed("ui_cancel"):
		_drag_cancel()
		get_viewport().set_input_as_handled()
		return true
	if event is InputEventMouseMotion:
		_pointer_pos = event.position
		if not _drag.active() and event.position.distance_to(_drag_from) > DRAG_START:
			_drag_begin()
		if _drag.active(): _drag.point(event.position)
		_refresh_cursor(true)
		return true
	if event is not InputEventMouseButton:
		return false
	_pointer_pos = event.position
	if event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_pointer_pressed = false
		if _drag.active():
			_drag.point(event.position)
			_drag_drop()
		else:
			# Sin moverla es el clic de siempre: ejecuta la accion que muestra el cursor.
			_hover_card = _drag_card
			_drag_card = {}
			_menu_lock = {}
			_press_bits |= 0x200
		_refresh_cursor(true)
	elif event.button_index == MOUSE_BUTTON_RIGHT and event.pressed and _drag.active():
		_drag.next_action()
		_drag.zones = _drop_zones(_drag.action)
		_drag.point(event.position)
	return true


func _drag_begin() -> void:
	var i := int(_drag_card["i"])
	var cards: Array = _visual.table.hand[0]
	if i >= cards.size():
		_drag_cancel()
		return
	var id := int(_drag_card["id"])
	var at: Vector2 = _hand_positions.get(i, DuelGeometry.hand(0, i, cards.size()))
	_drag_object = cards[i]
	_drag_gap = false
	_drag.start(id, at, float(DuelGeometry.hand_pose(DuelGeometry.hand(0, i, cards.size()))[0]), _pointer_pos, _card_type(i) < 21)
	_hover_card = {}
	_set_preview(id)
	_redraw()


func _hand_prop(i: int) -> int:
	return _duel.f401a20(_duel.m.u16(_duel.f5419b0(0, DuelMem.LOC_HAND, i)) & 0xfff)


func _card_type(i: int) -> int:
	return (_hand_prop(i) >> 20) & 0x1f


## Casillas donde se puede soltar la carta para hacer `action`. Las ocupadas tambien valen para un
## monstruo con sacrificio: pueden quedar libres antes de colocarlo.
func _drop_zones(action: int) -> Array[int]:
	var zones: Array[int] = []
	if action == 0: return zones
	var i := int(_drag_card["i"])
	if _card_type(i) < 21:
		var tribute: bool = int(CardDB.by_id(int(_drag_card["id"])).get("level", 0)) > 4 or action > 10
		for z in 5:
			if _duel.f543260(0, z) != 0 or (tribute and (_duel.m.u16(DuelMem.zone(0, z)) & 0xfff) != 0): zones.append(z)
	elif _card_type(i) == 0x16 and ((_hand_prop(i) >> 17) & 7) == 2:
		zones.append(10)
	else:
		for z in range(5, 10):
			if _duel.f543520(0, z) != 0: zones.append(z)
	return zones


## Un paso por fotograma del motor: la mascara de acciones se calcula al senalar la carta.
func _drive_card_drag() -> void:
	if _drag == null: return
	if _drop_steps >= 0: _drop_steps += 1
	if _drag_card.is_empty() or not _drag.active() or _drag.known: return
	_drag_steps += 1
	var ready := (_duel.m.u8(0xa13408) & 1) != 0 and _duel.m.u16(0xa1340a) != 0 and _duel.cursor_action > 0
	if _drag_steps < 3 or (not ready and _drag_steps < 10): return
	var actions := _card_actions(_duel.m.u16(0xa1340a) if ready else 0)
	_drag.set_actions(actions, _duel.cursor_action if _duel.cursor_action in actions else 0 if actions.is_empty() else actions[0])
	_drag.zones = _drop_zones(_drag.action)
	_drag.point(_pointer_pos)


func _drag_drop() -> void:
	var z: int = _drag.hot
	if z < 0:
		_drag_cancel()
		return
	_drop_zone = z
	_duel.manual_zones = true
	var free: bool = z == 10 or (_duel.f543520(0, z) if z > 4 else _duel.f543260(0, z)) != 0
	if _drag.monster and (int(CardDB.by_id(int(_drag_card["id"])).get("level", 0)) > 4 or not free):
		# Antes hay que elegir los sacrificios: la carta espera en la mano.
		_drop_play()
		_drag_return()
	else:
		_drag.fall(z)


## Ejecuta la accion elegida, igual que el menu contextual.
func _drop_play() -> void:
	if _drag.state == "hold":
		_visual.dropped = {"object": _drag_object}
		# Boca abajo no tiembla, para no delatarla.
		if _slam != null and _drag.monster and not _drag._turned: _slam.drop(_drop_zone, int(_drag_card["id"]))
	_drop_steps = 0
	_menu_lock = _drag_card
	_on_card_menu_chosen(_drag.action)
	_drag_card = {}


func _drag_return() -> void:
	if _slam != null: _slam.undrop()
	_visual.dropped = {}
	_drag_gap = true
	var i := _dragged_index()
	if i < 0 or not _drag.active():
		_drag.finish()
		_drag_release()
		return
	_drag.go_back(DuelGeometry.hand(0, i, _visual.table.hand[0].size()))


## La carta vuelve a la mano sin jugarse.
func _drag_cancel() -> void:
	if _drag_card.is_empty(): return
	_drag_card = {}
	_menu_lock = {}
	_drag_return()


## La mano vuelve a dibujar la carta, o ya no la tiene.
func _drag_release() -> void:
	_drag_object = {}
	_drag_gap = false
	_hover_card = _hit_card(_pointer_pos)
	_redraw()
	_refresh_cursor(true)


## La presentacion empieza a colocar una carta de la mano.
func _on_hand_play(z: int, face_down: bool, from_drop: bool) -> void:
	if from_drop:
		_visual.dropped = {}
		_drag.finish()
		_drag_release.call_deferred()
	elif _drop_steps >= 0:
		_drag.impact(z, face_down, 8.0 / NativeClock.HZ)   # tras el vuelo original (410030)
	_drop_end()


func _drop_end() -> void:
	_drop_zone = -1
	_drop_steps = -1
	_duel.manual_zones = LauncherSettings.manual_zones


func _watch_drag() -> void:
	if not _drag_card.is_empty() and (_finished or not _waiting_for_player() or not _duel.dialog_open.is_empty() or not _duel.list_open.is_empty()):
		if _drag.state != "fall": _drag_cancel()
	if _drop_steps < 0: return
	if _drop_zone >= 0 and _duel.zone_pick_open():
		# Si la casilla soltada ya no vale (no se sacrifico ese monstruo), se elige a mano.
		_duel.answer_zone(_drop_zone)
		_drop_zone = -1
	# Una pregunta, una lista o un objetivo van antes de colocarla: la carta espera en la mano.
	var asking := not _duel.dialog_open.is_empty() or not _duel.list_open.is_empty() or _zone_picking()
	if _drag.state == "hold" and (asking or _drag._time > 1.0): _drag_return()
	if _drop_steps > 20 and _menu_action == 0 and not asking and _waiting_for_player() and (_duel.m.u8(0xa13408) & 2) == 0:
		_drop_end()   # se anulo sin jugarla
