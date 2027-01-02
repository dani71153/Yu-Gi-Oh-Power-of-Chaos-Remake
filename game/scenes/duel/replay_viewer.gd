extends Node2D
## Visor de repeticiones del duelo ("Repeticion" y "Tutorial" del submenu de duelo).
##
## Ejecuta las .ydr originales con el nucleo portado (duel/core) y dibuja el estado despues de
## cada comando: campo, manos, LP, fase y los textos de los tutoriales. La cola de presentación
## reproduce los recursos originales y detiene el motor durante cada secuencia visual.
##
## 4379d0: modo4 cancela con la accion0; modo5 sale con entrada de teclado/raton.
## El motor y la presentacion avanzan a ritmo nativo (NativeClock.HZ); al terminar vuelven al titulo.

const FIELD_X := 230
## COLORREF de Joey41be80: nombre101010, tipo1e49b4, descripcion/ATK0b586e.
## Yugi y Kaiba conservan los colores claros de su panel oscuro.
const DETAIL_COLORS := {
	"yugi": {"name": "#ffff00", "type": "#00ff00", "body": "#ffffff", "stats": "#ffff00"},
	"kaiba": {"name": "#ffff00", "type": "#00ff00", "body": "#ffffff", "stats": "#ffff00"},
	"joey": {"name": "#101010", "type": "#b4491e", "body": "#6e580b", "stats": "#6e580b"},
}
const CARD_SIZE := DuelGeometry.FIELD_SIZE
const JoeyPile = preload("res://scenes/duel/joey_pile.gd")
const HAND_SIZE := DuelGeometry.HAND_SIZE
const PHASE_NAMES := ["dr", "st", "m1", "ba", "m2", "en"]
const PHASES := ["Robo", "Espera", "Principal 1", "Batalla", "Principal 2", "Final"]
const SPEEDS := [0.6, 0.3, 0.12, 0.04]
## Comandos del guion de los tutoriales que solo mueven el cursor o esperan: pasan rapido.
const FAST_OPS := [0xeb, 0xec, 0xee, 0xef, 0xf0, 0xf2, 0xf3, 0xf6, 0xf9, 0xfa, 0x12]
const MUSIC := {
	"yugi": ["yugi/voice/stream/stage1.wav", "yugi/voice/stream/tutorial.wav"],
	"kaiba": ["kaiba/voice/stream/m_duel1.wav", "kaiba/voice/stream/m_tuto.wav"],
	"joey": ["joey/voice/stream/m_duel2.wav", "joey/voice/stream/m_duel2.wav"],
}

static var _next_demo := {}

var game: String
var kind: String
var _lesson := 0
var _files: Array[String] = []
var _index := 0
var _duel: Duel
var _dialogs: Array = []
var _replay_clock := 0.0
var _wait := 0.0
var _text := ""
## Paginas pendientes del texto en curso (el original las separa con <HR>).
var _pages: PackedStringArray = []
var _finished := false
var _kaiba_demo := false
## Estado del objeto: +0x15c jugador, +0x160 fase mostrada, +0x164 fundido de la fase actual,
## +0x168 volteo de entrada, +0x16c ficha iluminada (0x4614b0: 0x15c = DAT_005af770,
## 0x160 = -1, 0x164 = 0x100, 0x168 = 0x200, 0x16c = -1).
var _ph_p := 0
var _ph_phase := -1
var _ph_fade := 0x100
var _ph_intro := 0x200
var _ph_drawn := []
var _phase_layer: Node2D
## Kaiba (Kaiba_Pc.exe, objeto 0x463600 con vtable 0x59f9a8, mismo estado +0x15c..+0x16c):
## phase.txt trae ph_b_* (jugador 0) y ph_r_* (jugador 1), tiras de 8 celdas de 29 x 65, en
## x=220, y=69+80k, y ph_mask (indice 12). Posiciones [x, y] leidas del .txt por indice.
var _ph_pos: Array[PackedInt32Array] = []

var _board := Node2D.new()
var _info: Label
var _log: Label
var _visual: Node2D
var _visual_event_pos := 0
var _preview := Sprite2D.new()
## Texto del panel de detalle (FUN_00412410): nombre, [tipo] y descripcion con sus colores.
var _description := RichTextLabel.new()
var _detail_reveal := preload("res://core/card_detail_reveal.gd").new()
## "ATK/%4d DEF/%4d" de los monstruos, aparte y abajo a la derecha (0x412410, tamano 0xd).
var _detail_stats := Label.new()
var _detail_icons: Node2D
## Panel moderno de Yugi (LauncherSettings.card_panel); null con el original.
var _card_panel: Node2D
## Monstruo del campo que enseña el panel moderno: [jugador, zona, indice de carta]; vacio si no lo es.
var _preview_zone := []
var _preview_card_id := -1
var _preview_from_rival_hand := false
const RIVAL_HAND_FLIP_TICKS := 8
const TABLE_3D := "res://scenes/duel/duel_table_kaiba.gd"   # las mesas de Kaiba con modelo
var _rival_hand_face_up := false
var _rival_hand_flip := RIVAL_HAND_FLIP_TICKS
var _rival_hand_flip_from := false
var _preview_hover_point := Vector2(-9999, -9999)
var _preview_hover_ticks := 0
var _preview_left_card := false
var _preview_last_target := -2
var _dialog_box: Node2D
## Joey 41b050 llegado del motor en este tick (normal_duel._collect_events).
var _detail_this_tick := false
var _oriented_hand_textures := {}
var _native_hand_textures := {}
var _hover_card: Dictionary = {}
var _hit_cards: Array[Dictionary] = []
var _joey_excluded_masks: Dictionary = {}
var _hand_positions: Dictionary = {}
## Índices de cartas por hueco: la compactación del núcleo no cambia su posición visual.
var _hand_cards := [[], []]
var _hand_clock := 0.0
## Carta de la mano propia que se esta arrastrando (objeto de la mesa) o {}: no se dibuja en la
## mano, y las demas ocupan su hueco salvo con `_drag_gap`, cuando vuelve.
var _drag_object: Dictionary = {}
var _drag_gap := false
var _classic_hand_steps := 0  # pasos de suavizado de la mano pendientes del fotograma (D49)
var _hand_flush_queued := false
## Las manos se recolocan 3/4 por tick: se dibujan mezcladas entre ticks (clave p * 256 + i).
var _hand_blend := NativeBlend.new()
var _hand_sprites: Array = []   # [clave, Sprite2D, posicion del tick]
var _field_visual: Node2D
var _relief: Node2D                # el paisaje de los campos de Kaiba (duel_relief_kaiba.gd)
var _alive: Node2D                 # lo que ese paisaje hace con las cartas (duel_relief_alive_kaiba.gd)
var _damage: Node2D                 # duel_field_damage.gd o su version de Kaiba
var _own_forge: Node2D              # solo si las magias van con la animacion original
var _eye: ColorRect                # duel_millennium_eye.gd
var _glow: Node2D                   # duel_attribute_glow.gd
var _slam: Node                    # duel_slam.gd: la mesa tiembla con los monstruos grandes
var _draw_fx: Node2D                # duel_draw_fx.gd
var _attack_fx: Node2D              # duel_attack_fx.gd
var _tribute_fx: Node2D             # duel_tribute_fx.gd
var _special_fx: Node2D            # duel_special_kaiba.gd
var _fusion_fx: Node2D              # duel_fusion_fx.gd
var _spell_fx: Node2D               # duel_spell_fx.gd
var _aids: Node2D                   # duel_aids.gd
var _piles: Node2D                  # duel_pile_kaiba.gd
var _damage_seen := {}              # golpes ya dibujados
var _blocked_zones: Node2D
var _card_stats: DuelCardStats
## Iconos de vinculo con el cursor sobre una carta (FUN_00408360, affect.txt).
var _affect: DuelAffect
## Cristal con agua y LP (FUN_0045d890).
var _life: DuelLifePoints
var _stats_clock := 0.0
var _cursor_visual: Node2D
var _pointer_pos := Vector2.ZERO
var _pointer_pressed := false
var _cursor_context: Array = []
var _tutorial: Node2D

func _setup_presentation(conceal_hand: bool = false) -> void:
	_duel.card_screen_position_query = _native_card_position
	# ATK/DEF de los monstruos (0x410890): sobre las cartas y bajo las animaciones.
	if _modern_game() and LauncherSettings.hover_aids == "modern" and _allows_modern_panel():
		_aids = preload("res://scenes/duel/duel_aids.gd").new()
		_aids.link = LauncherSettings.equip_link
		add_child(_aids)           # sobre las cartas y bajo sus cifras
	_card_stats = DuelCardStats.new()
	add_child(_card_stats)
	_affect = DuelAffect.new()
	add_child(_affect)
	if _life == null:
		_life = DuelLifePoints.new()
		add_child(_life)
	_life.modern = _card_panel != null
	_life.compact = _phase_column()
	_life.setup(game)
	_visual = preload("res://scenes/duel/duel_presentation.gd").new(game, conceal_hand)
	add_child(_visual)
	_card_stats.setup(_duel, game, _visual.table)
	_affect.setup(_duel, game)
	if _aids != null:
		_affect.hide()
		_aids.affect = _affect
		_aids.stats = _card_stats
		_aids._visual = _visual
	_card_stats.hides_at = func(pos: Vector2) -> bool: return _visual.hides(pos)
	if game == "kaiba" and LauncherSettings.deck_look != "original" and DuelCamera.enabled() and _allows_modern_panel():
		if _piles == null:
			_piles = load("res://scenes/duel/duel_pile_kaiba.gd").new(LauncherSettings.deck_look)
			add_child(_piles)
			move_child(_piles, _board.get_index())
		_visual.piles = _piles
	_visual_event_pos = 0
	_visual.reset(_duel)
	if _field_visual != null: _field_visual.reset(_duel, game)
	_visual.native_field_tick = func(tick: int) -> void:
		if _field_visual != null: _field_visual.native_tick(_duel, game, tick)
	_visual.hand_positions = _hand_positions
	if _modern_game() and _allows_modern_panel():
		_visual.draw_style = LauncherSettings.draw_style
		if _draw_fx == null:
			_draw_fx = preload("res://scenes/duel/duel_draw_fx.gd").new()
			add_child(_draw_fx)
		_draw_fx.setup(_visual)
		_visual.attack_style = LauncherSettings.attack_style
		if _visual.attack_style == "modern":
			if _attack_fx == null:
				_attack_fx = _layer_of("attack_fx", "attack_kaiba").new()
				_attack_fx.hovered = _hovered_rival_monster
				_attack_fx.shake = preload("res://scenes/duel/duel_shake.gd").new()
				_attack_fx.add_child(_attack_fx.shake)
				_attack_fx.direct = _layer_of("direct_fx", "direct_kaiba").new()
				_attack_fx.add_child(_attack_fx.direct)
				_attack_fx.star = _layer_of("attack_heroes", "attack_machines_kaiba").new()
				_attack_fx.star.attack = _attack_fx
				_attack_fx.add_child(_attack_fx.star)
				_attack_fx.move_child(_attack_fx.star, 0)   # la sombra, tras la carta
				_attack_fx.light = _layer_of("grave_light", "grave_kaiba").new()
				_attack_fx.add_child(_attack_fx.light)
				add_child(_attack_fx)
			_attack_fx.arrow.style = LauncherSettings.attack_arrow
			if game == "kaiba":
				_attack_fx.look = LauncherSettings.direct_look
				_attack_fx.open_floor = func(p: int, at: Vector2, might: float) -> void:
					if _damage != null: _damage.strike(p, at - Vector2(DuelGeometry.FIELD_X, 0), might)
			_attack_fx.star.style = LauncherSettings.monster_attacks
			_attack_fx.star.attach(_visual)
			_attack_fx.light.style = LauncherSettings.monster_attacks
			_attack_fx.light.attach(_visual)
			_attack_fx.setup(_visual, _card_stats)
			_attack_fx.direct.setup(_visual, _life)
			_attack_fx.shake.stop()
			_attack_fx.shake.scene = self
			_attack_fx.shake.table = _table_nodes()
		if _slam == null:
			_slam = preload("res://scenes/duel/duel_slam.gd").new()
			_slam.shake = _attack_fx.shake if _attack_fx != null else preload("res://scenes/duel/duel_shake.gd").new()
			if _attack_fx == null: _slam.add_child(_slam.shake)
			add_child(_slam)
			if LauncherSettings.card_hop:
				_slam.hop = preload("res://scenes/duel/duel_card_hop.gd").new()
				_slam.hop.board = _board
				add_child(_slam.hop)
				move_child(_slam.hop, _board.get_index())   # las sombras, bajo las cartas
			if game == "kaiba" and _attack_fx != null: _attack_fx.hop = _slam.hop
		if _attack_fx == null:
			_slam.shake.stop()
			_slam.shake.table = _table_nodes()
		_slam.reset()
		_visual.tribute_style = "original" if LauncherSettings.tribute_style == "original" else "modern"
		if _visual.tribute_style == "modern":
			if _tribute_fx == null:
				_tribute_fx = _layer_of("tribute_fx", "tribute_kaiba").new()
				_tribute_fx.seal = _ritual_seal()
				_tribute_fx.slam = _slam
				add_child(_tribute_fx)
			if "brief" in _tribute_fx: _tribute_fx.brief = LauncherSettings.tribute_style == "short"
			if "light" in _tribute_fx: _tribute_fx.light = _attack_fx.light if _attack_fx != null else null
			_tribute_fx.setup(_visual)
			if game == "kaiba":
				if _special_fx == null:
					_special_fx = preload("res://scenes/duel/duel_special_kaiba.gd").new()
					_special_fx.slam = _slam
					add_child(_special_fx)
				_special_fx.brief = LauncherSettings.tribute_style == "short"
				_special_fx.setup(_visual)
		_visual.fusion_style = "original" if LauncherSettings.fusion_style == "original" else "modern"
		if _visual.fusion_style == "modern":
			if _fusion_fx == null:
				_fusion_fx = _layer_of("fusion_fx", "fusion_kaiba").new()
				_fusion_fx.seal = _ritual_seal()
				_fusion_fx.slam = _slam
				_fusion_fx.stage = [[_card_stats, 0.35]]
				add_child(_fusion_fx)
			if "brief" in _fusion_fx: _fusion_fx.brief = LauncherSettings.fusion_style == "short"
			if "light" in _fusion_fx: _fusion_fx.light = _attack_fx.light if _attack_fx != null else null
			_fusion_fx.setup(_visual)
		_visual.spell_style = LauncherSettings.spell_style
		if _visual.spell_style != "original":
			if _spell_fx == null:
				_spell_fx = _layer_of("spell_fx", "spell_kaiba").new()
				add_child(_spell_fx)
			_spell_fx.style = _visual.spell_style
			if "look" in _spell_fx:
				_spell_fx.look = LauncherSettings.spell_look
				_spell_fx.trap_look = LauncherSettings.trap_look
				_spell_fx.exclusive.hole_look = LauncherSettings.hole_look
			_spell_fx.tempo = LauncherSettings.EFFECT_SPEEDS[LauncherSettings.effect_speed]
			_spell_fx.attack = _attack_fx
			_spell_fx.families.stats = _card_stats
			_spell_fx.families.field = _field_visual
			_spell_fx.families.life = _life
			_spell_fx.tricks.stats = _card_stats
			_spell_fx.monsters.life = _life
			_spell_fx.setup(_visual)
		if game == "kaiba" and _attack_fx != null:
			_attack_fx.star.dragon_look = LauncherSettings.dragon_look
			_attack_fx.star.champion_look = LauncherSettings.champion_look
			_attack_fx.star.body_look = LauncherSettings.body_look
			_attack_fx.star.share(_spell_fx if _visual.spell_style != "original" else null)
	if _relief != null: _relief.visual = _visual
	if _alive != null: _bring_to_life()
	if _eye != null:
		_eye.visual = _visual
		_eye.attack = _attack_fx


## Lo que tiembla con la mesa en un choque: el campo, las cartas y sus efectos.
func _table_nodes() -> Array:
	var field: Node = _field_visual
	while field.get_parent() != self: field = field.get_parent()
	return ([_relief] if _relief != null else []) + ([_alive] if _alive != null else []) + [field, _board, _visual, _card_stats, _attack_fx, _piles]


## El campo con relieve mira las cartas, sus cifras y los golpes.
func _bring_to_life() -> void:
	_alive.visual = _visual
	_alive.stats = _card_stats
	_alive.attack = _attack_fx
	_alive.magic = _spell_fx if _visual.spell_style != "original" else null
	_alive.board = _board
	_alive.damage = _damage
	_alive.shake = _slam.shake if _slam != null else null
	_alive.hop = _slam.hop if _slam != null else null
	_alive.rocking = _table_nodes().filter(func(node: Node) -> bool: return node != _relief)
	if _attack_fx != null: _attack_fx.ground = _alive.blow
	if _slam != null: _slam.landed = _alive.thud


## La capa de animacion de Yugi o su version de Kaiba (Pen de Kaiba, K13).
func _layer_of(yugi: String, kaiba: String) -> GDScript:
	return load("res://scenes/duel/duel_%s.gd" % (kaiba if game == "kaiba" else yugi))


## Dibujos de una capa en la piedra del campo, debajo de las cartas.
func _ritual_seal() -> Node2D:
	var seal: Node2D = _layer_of("ritual_seal", "ritual_seal_kaiba").new()
	_field_visual.add_child(seal)
	return seal


## Mesa que se rompe con los LP: piedra en Yugi; en Kaiba, cristal blindado o proyeccion.
func _setup_damage() -> void:
	if game == "kaiba":
		if LauncherSettings.damage_look == "original": return
		_damage = load("res://scenes/duel/duel_field_damage_kaiba.gd").new("pit" if LauncherSettings.damage_look == "armor" and _field_visual.ModernField.deep else LauncherSettings.damage_look)
		_damage.table = _field_visual.texture_for(game, 0)
		_damage.stage = _damage_stage
	elif LauncherSettings.field_damage: _damage = preload("res://scenes/duel/duel_field_damage.gd").new(LauncherSettings.field == "egyptian")
	if _damage != null: _field_visual.add_child(_damage)


## Escenario 3D del golpe fuerte de Kaiba: el de las magias o, si van con la original, uno propio.
func _damage_stage() -> Node2D:
	if _spell_fx != null: return _spell_fx.families.forge
	if _own_forge == null:
		_own_forge = load("res://scenes/duel/duel_forge_kaiba.gd").new()
		_own_forge.z_index = 49   # como las capas de animacion (duel_fx_layer.gd)
		add_child(_own_forge)
	return _own_forge


func _hovered_rival_monster() -> int:
	return int(_hover_card["i"]) if int(_hover_card.get("p", -1)) == 1 and int(_hover_card.get("loc", -1)) == 0 else -1

func _native_card_position(p: int, loc: int, i: int) -> Vector2:
	var count := _duel.m.u8(DuelMem.pl(p) + DuelMem.P_HAND_N)
	if loc == 11:
		if i >= count: return Vector2(525,600 if p == 0 else 0)
		return _hand_positions.get(p * 256 + i, DuelGeometry.hand(p,i,count))
	if loc in DuelCardTable.PILES and _visual != null:
		return _visual.pile_object_position(p, loc, i)
	return DuelGeometry.location(p,loc,i,count)

func _collect_visual_events() -> bool:
	if _visual == null: return false
	var revision: int = _visual.table.revision
	_sync_hand_layout()
	while _visual_event_pos < _duel.events.size():
		var event: Dictionary = _duel.events[_visual_event_pos]
		if _tutorial != null: _tutorial.event(event)
		if _tutorial != null and event.get("kind", "") == "tutorial_bubble": _log.hide()
		if _kaiba_demo and event.get("kind", "") == "phase":
			_phase_panel_set(int(event["p"]) & 1, int(event["phase"]))
		_visual.enqueue(event, _duel)
		if kind in ["demo", "replay"]: _detail_event(event)
		if _cursor_visual != null: _cursor_visual.event(event, _duel)
		_visual_event_pos += 1
	# Encolar un vuelo puede quitar su carta de la mesa entre ticks.
	if revision != _visual.table.revision:
		_table_revision = _visual.table.revision
		_redraw()
	return _visual.busy() or (_tutorial != null and _tutorial.busy())

func _advance_visual(delta: float) -> bool:
	if _cursor_visual != null: _cursor_visual.advance(delta)
	var hands_changed := _advance_hands(delta)
	if _visual == null: return false
	var was_busy: bool = _visual.busy()
	var had_overlays: bool = not _visual.overlays.is_empty()
	var previous_tick: int = _visual.visual_tick
	_visual.advance(delta)
	if _classic_hand_steps > 0 and not _hand_flush_queued:
		# Yu4378a0/Ka437e50: el motor despacha el robo y después se actualizan todos los objetos
		# del tick. Aquí el motor corre después de la presentación y la carta entra en la mano
		# al encolarse; el paso de la mano espera al final del fotograma, antes del dibujo (D49).
		_hand_flush_queued = true
		_flush_hand_steps.call_deferred()
	var native_advanced: bool = _visual.visual_tick != previous_tick
	if _blocked_zones != null and native_advanced: _blocked_zones.refresh(_duel, _visual.visual_tick)
	var table_changed: bool = _visual.table.revision != _table_revision
	_table_revision = _visual.table.revision
	if native_advanced and _rival_hand_flip < RIVAL_HAND_FLIP_TICKS:
		_rival_hand_flip = mini(RIVAL_HAND_FLIP_TICKS, _rival_hand_flip + maxi(1, _visual.visual_tick - previous_tick))
		table_changed = true
	if game == "joey" and native_advanced and not table_changed:
		for p in 2:
			var pile: Dictionary = _visual.table.piles[p][DuelMem.LOC_BANISH]
			if JoeyPile.excluded_flash(pile, previous_tick) != JoeyPile.excluded_flash(pile, _visual.visual_tick):
				table_changed = true
	var visibility_changed: bool = _visual.hand_face_up(1) != _rival_hand_face_up
	if hands_changed or table_changed or visibility_changed or _rival_hand_flip < RIVAL_HAND_FLIP_TICKS \
			or (native_advanced and (was_busy or had_overlays or not _hover_card.is_empty())):
		_redraw()
	_show_hands(_hand_clock)
	if _field_visual != null: _field_visual.show_between(_visual.between())
	# El despacho precede a la cola incluso con otro efecto dibujándose.
	return was_busy and not _duel.animation_request_pending()


## Cartas de la mano entre dos ticks de su recolocacion.
func _show_hands(fraction: float) -> void:
	_hand_blend.fraction = fraction
	var flip_scale := -1.0
	if _rival_hand_flip < RIVAL_HAND_FLIP_TICKS and _visual != null and _visual.hidden_hand:
		var flip_frac := clampf((float(_rival_hand_flip) + _visual.between()) / float(RIVAL_HAND_FLIP_TICKS), 0.0, 1.0)
		flip_scale = maxf(absf(cos(flip_frac * PI)), 0.02)
	for entry: Array in _hand_sprites:
		if is_instance_valid(entry[1]):
			entry[1].position = _hand_blend.at(entry[0], entry[2])
			var fan := not DuelGeometry.hand_style.is_empty()
			if fan: _pose_hand_card(entry[1])
			if flip_scale >= 0.0 and int(entry[0]) >= 256 and entry[1].has_meta("base_scale_x"):
				# En abanico la base es la pose de este instante: la carta puede estar moviendose.
				entry[1].scale.x = (entry[1].scale.x if fan else float(entry[1].get_meta("base_scale_x"))) * flip_scale


## Giro y tamano de una carta de la mano en abanico segun su posicion actual.
func _pose_hand_card(sprite: Sprite2D) -> void:
	var pose := DuelGeometry.hand_pose(sprite.position)
	sprite.scale = HAND_SIZE * float(pose[0]) / sprite.texture.get_size()
	sprite.rotation = float(pose[1]) + (PI if sprite.position.y < 300 else 0.0)


## Repeticiones y lecciones avanzan manos, presentacion y puntero por ticks enteros; entre
## ticks se dibujan con el reloj de la escena.
func _show_between(fraction: float) -> void:
	if not NativeClock.interpolate: return
	_show_hands(fraction)
	_show_stats(fraction)
	if _visual != null: _visual.show_between(fraction)
	if _field_visual != null: _field_visual.show_between(fraction)
	if _cursor_visual != null: _cursor_visual.show_between(fraction)
	if _tutorial != null: _tutorial.show_between(fraction)

func _setup_cursor() -> void:
	_cursor_visual = preload("res://scenes/duel/duel_cursor_visual.gd").new()
	add_child(_cursor_visual)
	_pointer_pos = get_local_mouse_position() if _kaiba_demo else get_viewport().get_mouse_position()
	if _kaiba_demo and not Rect2(0, 0, 800, 600).has_point(_pointer_pos):
		# La demo empieza con el puntero del campo aun si el raton quedo fuera al entrar.
		_pointer_pos = Vector2(400, 300)
	_pointer_pos = Debug.replay_pointer_position(_pointer_pos)
	_refresh_cursor(true)

func _cursor_action() -> int:
	return -1

func _refresh_cursor(force: bool = false) -> void:
	if _cursor_visual == null: return
	var action := _cursor_action()
	var context: Array = [not _hover_card.is_empty() or action >= 1, action, _pointer_pressed]
	if force or context != _cursor_context:
		_cursor_context = context
		_cursor_visual.update(_pointer_pos, context[0], action, _pointer_pressed)

func _setup_phase_panel() -> void:
	if _phase_layer == null: _phase_layer = Node2D.new()
	add_child(_phase_layer)
	if game in ["kaiba", "joey"]:
		for item in Assets.layout("%s/duel/phase/phase.txt" % game).items:
			_ph_pos.append(Layout.groups(item["value"]))


## 0x460b00 (desde el comando de fase 0x402840): mismo jugador -> fundido de la nueva fase;
## otro jugador -> volteo de todas las fichas.
func _phase_panel_set(p: int, phase: int) -> void:
	if _ph_p != p:
		_ph_intro = 0
	_ph_p = p
	_ph_phase = phase
	if phase == -1:
		return
	_ph_fade = 0


## 0x460bb0, una vez por tick nativo.
func _phase_panel_tick() -> void:
	if _ph_intro < 0x200:
		_ph_intro += 8
	elif _ph_fade < 0x100:
		_ph_fade += 4 if _ph_phase == 3 and _ph_fade >= 0x40 and _ph_fade < 0x80 else 8
	elif game == "joey":
		_ph_fade += 8
		if _ph_fade > 0x3ff: _ph_fade = 0x100


## Kaiba 0x4631e0. Tras el volteo cada ficha k es una celda de ph_b_k (jugador 0) o ph_r_k
## (jugador 1): la fase actual recorre las celdas 1-7 con (DAT_005b1d38 >> 2) & 15 < 7 y si no
## se queda en la 1; la ficha iluminada (+0x16c) es la celda 1; el resto, la 0. No hay
## fundido (+0x164 solo retrasa el fin de la animacion). Durante el volteo (+0x168 < 0x200) la
## ficha k, con t = +0x168 - 24k - 64, muestra la tira del jugador anterior hasta t = 0x80 y
## despues la del nuevo; con 0 < t < 0x100 la celda 0 se dibuja recortada por la izquierda
## (0x80 - max(|t - 0x80|, 0x40)) * 17 / 64 px sin moverla y encima va ph_mask una linea
## mas arriba.
func _draw_phase_panel_kaiba(glow: int = -1) -> void:
	if _ph_pos.size() < 12:
		return
	var tick: int = _visual.visual_tick if _visual != null else 0
	var state := [_ph_p, _ph_phase, _ph_intro, glow, (tick >> 2) & 0xf if _ph_intro >= 0x200 else 0]
	if state == _ph_drawn:
		return
	_ph_drawn = state
	for c in _phase_layer.get_children():
		c.free()
	for k in 6:
		if _ph_intro < 0x200:
			var t := _ph_intro - k * 24 - 0x40
			var index := k + 6 * (int(t < 0x80) ^ _ph_p)
			var at := Vector2(_ph_pos[index][0], _ph_pos[index][1])
			if t > 0 and t < 0x100:
				var left := ((0x80 - maxi(absi(t - 0x80), 0x40)) * 0x11) / 64
				_phase_strip(index, at, 0, left)
				var mask := Assets.texture("kaiba/duel/phase/ph_mask.png")
				if mask != null:
					var s := Sprite2D.new()
					s.texture = mask
					s.centered = false
					s.position = at - Vector2(0, 1)
					_phase_layer.add_child(s)
			else:
				_phase_strip(index, at, 0)
			continue
		var index := k + 6 * _ph_p
		var cell := 0
		if k == _ph_phase:
			var c := (tick >> 2) & 0xf
			cell = c + 1 if c < 7 else 1
		elif k == glow:
			cell = 1
		_phase_strip(index, Vector2(_ph_pos[index][0], _ph_pos[index][1]), cell)


## Celda `cell` (de 8) de la tira ph_* de indice `index`, sin sus `left` primeros px.
func _phase_strip(index: int, at: Vector2, cell: int, left := 0) -> void:
	var tex := Assets.texture("kaiba/duel/phase/ph_%s_%s.png" % ["b" if index < 6 else "r", PHASE_NAMES[index % 6]])
	if tex == null:
		return
	var w := tex.get_width() / 8
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.region_enabled = true
	s.region_rect = Rect2(cell * w + left, 0, w - left, tex.get_height())
	s.position = at
	_phase_layer.add_child(s)


func _setup_field() -> void:
	_field_visual = preload("res://scenes/duel/duel_field_visual.gd").new()
	_field_visual.ModernField.decked = game == "kaiba" and not DuelCamera.enabled()
	_setup_relief()
	var deep: bool = _allows_modern_panel() and game == "kaiba" and load(TABLE_3D).wanted(game)
	_field_visual.ModernField.deep = deep
	var table: Node = DuelCamera.tilt_field(_field_visual, _relief != null or deep) if DuelCamera.enabled() else _field_visual
	add_child(table)
	if deep and load(TABLE_3D).dress(table, _field_visual) == null: _field_visual.ModernField.deep = false
	if _relief != null and DuelCamera.enabled(): _relief.table = table.get_child(1).material
	if _relief != null and LauncherSettings.field_ambient and LauncherSettings.land_life != "off":
		_alive = load("res://scenes/duel/duel_relief_alive_kaiba.gd").new(LauncherSettings.land_life)
		_alive.relief = _relief
		_alive.field = _field_visual
		_relief.also(_alive.codes())
		add_child(_alive)
	if _modern_game() and LauncherSettings.field_ambient and _allows_modern_panel() and _relief == null:
		var ambient := preload("res://scenes/duel/duel_ambient.gd").new()
		ambient.field = _field_visual
		add_child(ambient)
	if _modern_game() and LauncherSettings.attribute_glow and _allows_modern_panel():
		_glow = preload("res://scenes/duel/duel_attribute_glow.gd").new()
		_field_visual.add_child(_glow)
	if _modern_game() and _allows_modern_panel(): _setup_damage()
	if game == "yugi":   # sobre el brillo de las casillas y las grietas
		var eye_script := preload("res://scenes/duel/duel_millennium_eye.gd")
		if _split_phases(): _eye = eye_script.place(_field_visual)
		else: eye_script.ModernField.bare = false
	if game == "joey":
		_blocked_zones = preload("res://scenes/duel/duel_blocked_zones.gd").new()
		add_child(_blocked_zones)


## Debajo de la mesa, el paisaje de cada magia de campo de Kaiba.
func _setup_relief() -> void:
	var hollow := []
	if game == "kaiba" and LauncherSettings.land_look != "original" and _allows_modern_panel() and LauncherSettings.field in _field_visual.ModernField.FRAMED:
		_relief = load("res://scenes/duel/duel_relief_kaiba.gd").new(LauncherSettings.land_look, LauncherSettings.field_ambient)
		_relief.field = _field_visual
		hollow = _relief.LANDS.keys()
		add_child(_relief)
	_field_visual.ModernField.hollow = hollow


## Los juegos con mesa, panel y barra de fases modernos. Lo demas sigue tras game == "yugi".
func _modern_game() -> bool:
	return game in ["yugi", "kaiba"]


## El tutorial y la demo conservan el panel original: señalan sitios de el.
func _allows_modern_panel() -> bool:
	return kind == "replay"


## Si la barra de fases deja libre el centro de la mesa.
func _split_phases() -> bool:
	return false


## Si la columna de fases original pisa el borde derecho del panel.
func _phase_column() -> bool:
	return false


func _setup_detail() -> void:
	if _modern_game() and LauncherSettings.card_panel != "original" and _allows_modern_panel():
		preload("res://scenes/duel/duel_panel_art.gd").use_skin(game)
		_card_panel = preload("res://scenes/duel/duel_card_panel.gd").new()
		add_child(_card_panel)
		_card_panel.setup(_description, _phase_column())
		# Los controles del panel original quedan ocultos, como hijos para que se liberen con el.
		for unused: CanvasItem in [_preview, _detail_stats]:
			unused.visible = false
			_card_panel.add_child(unused)
		_card_panel.show_card(-1, {})
		return
	var detail := Sprite2D.new()
	detail.texture = Assets.texture("%s/duel/detail/detail.png" % game)
	detail.centered = false
	add_child(detail)
	_preview.centered = false
	#41c6d0 blit directo(2,74) Joey; Kaiba412130/Yugi412280 usan(5,72).
	_preview.position = Vector2(2,74) if game == "joey" else DuelGeometry.PREVIEW_RECT.position
	_preview.texture = Assets.texture("common/card/card_ura.png")
	if _preview.texture: _preview.scale = DuelGeometry.PREVIEW_RECT.size / _preview.texture.get_size()
	_preview.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_preview)
	var description_scroll := ScrollContainer.new()
	description_scroll.position = Vector2(8, 365)
	# La ultima linea queda para "ATK/%4d DEF/%4d" (se dibuja aparte).
	description_scroll.size = Vector2(176, 161) if game == "joey" else Vector2(184, 161 - 18)
	description_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	description_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	add_child(description_scroll)
	var native_scroll := preload("res://scenes/duel/duel_detail_scroll.gd").new()
	native_scroll.setup(game, description_scroll)
	add_child(native_scroll)
	_description.custom_minimum_size.x = 176 if game == "joey" else 174
	_description.fit_content = true
	_description.bbcode_enabled = true
	# Componer el parrafo completo evita que las palabras cambien de linea al revelarse.
	_description.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	_description.scroll_active = false
	_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_description.add_theme_font_size_override("normal_font_size", 12)
	_description.add_theme_font_size_override("bold_font_size", 12)
	_description.mouse_filter = Control.MOUSE_FILTER_IGNORE
	description_scroll.add_child(_description)
	# Medido en el original: el texto acaba en x = 179 (7 px antes de la columna derecha del
	# recuadro) y sus letras ocupan las filas 517-525.
	_detail_stats.position = Vector2(8, 513)
	_detail_stats.size = Vector2(171, 14)
	_detail_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_detail_stats.add_theme_font_size_override("font_size", 11)
	_detail_stats.add_theme_color_override("font_color", Color(DETAIL_COLORS[game]["stats"]))
	_detail_stats.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_detail_stats)
	if game == "joey":
		if Assets.lang != "j":
			_set_joey_detail_fonts()
		_detail_icons = load("res://scenes/duel/duel_detail_icons.gd").new()
		_detail_icons.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_detail_icons)


func _set_joey_detail_fonts() -> void:
	# 41b3e0 usa Arial para el texto latino y Courier New para el renglón de cifras.
	var body := SystemFont.new()
	body.font_names = PackedStringArray(["Arial", "Liberation Sans", "Roboto", "sans-serif"])
	var title := SystemFont.new()
	title.font_names = body.font_names
	title.font_weight = 700
	_description.add_theme_font_override("normal_font", body)
	_description.add_theme_font_override("bold_font", title)
	_description.add_theme_font_size_override("normal_font_size", 11)
	_description.add_theme_constant_override("line_separation", 19 - ceili(body.get_height(11)))
	var stats := SystemFont.new()
	stats.font_names = PackedStringArray(["Courier New", "Liberation Mono", "monospace"])
	stats.font_weight = 700
	_detail_stats.add_theme_font_override("font", stats)
	_detail_stats.add_theme_font_size_override("font_size", 12)


## Eventos del motor que fijan la carta del panel de detalle (duelo normal y demo).
func _detail_event(data: Dictionary) -> void:
	var event_kind: String = data.get("kind", "")
	var card_id: int
	if event_kind == "detail":
		# Joey 41b050: los comandos que ponen o activan una carta la muestran en el panel.
		card_id = int(data["card"])
		_detail_this_tick = game == "joey"
	# Yugi/Kaiba: 4029d0 (0x6e, 0x75, 0x76) y 405c10 (0x6f) ponen su carta en el panel con el metodo
	# +0x24 del objeto de detalle (5af76c+0x38), como Joey 41b050; el nucleo los emite como "cmd".
	# Los manejadores portados (0x1e, 0x71, 0x72, 0xa5, 0xdf) emiten "detail" ellos mismos.
	elif game in ["yugi", "kaiba"] and event_kind == "cmd" and int(data.get("op", 0)) & 0x7fff in [0x6e, 0x6f, 0x75, 0x76]:
		var args: Array = data.get("args", [])
		if args.is_empty() or int(args[0]) <= 0:
			return
		card_id = int(args[0])
	else:
		return
	# Ka437e50 solo dispara al pasar de 3 a 4. Si la orden 72 escribe
	# el panel ese mismo tick, el puntero quieto no debe taparla después.
	# Yugi conserva la segunda consulta de la tanda 7-9.
	if game == "yugi" and _preview_hover_ticks == 4:
		_preview_hover_ticks = 3
	_set_preview(card_id)

func _set_preview(id: int, from_rival_hand := false) -> void:
	_preview_from_rival_hand = from_rival_hand and id >= 0
	_preview_zone = []
	if _card_panel != null: _card_panel.set_live([])
	if id == _preview_card_id: return
	_preview_card_id = id
	_preview.texture = CardDB.card_texture(id) if id >= 0 else Assets.texture("common/card/card_ura.png")
	if _preview.texture: _preview.scale = DuelGeometry.PREVIEW_RECT.size / _preview.texture.get_size()
	var card := CardDB.by_id(id)
	var has_stats: bool = id >= 0 and card.get("category", "") == "monster"
	if _detail_icons != null: _detail_icons.show_card(card if id >= 0 else {})
	if _card_panel != null:
		_card_panel.show_card(id, card)
		_description.text = _bb(CardDB.text(card, "descriptions").strip_edges()) if id >= 0 and not card.is_empty() else ""
		_detail_reveal.reset(_description.get_parsed_text(), Assets.lang == "j")
		_description.visible_characters = 0
		return
	_description.text = _detail_text(card) if id >= 0 and not card.is_empty() else ""
	_detail_reveal.reset(_description.get_parsed_text(), Assets.lang == "j")
	_description.visible_characters = 0
	if _description.get_parent() is ScrollContainer:
		var scroll := _description.get_parent() as ScrollContainer
		if game == "joey":
			# 41bb40 reserva el renglón de estadísticas solo para monstruos.
			scroll.size.y = 142 if has_stats else 161
		scroll.scroll_vertical = 0
	_detail_stats.text = ""
	if has_stats:
		_detail_stats.text = "ATK/%4d DEF/%4d" % [int(card.get("atk", 0)), int(card.get("defense", 0))]


## FUN_00412410: nombre, tipo de monstruo y descripcion con los colores del panel nativo.
func _detail_text(card: Dictionary) -> String:
	var colors: Dictionary = DETAIL_COLORS[game]
	var text := "[color=%s][b]%s[/b][/color]\n" % [colors.name, _bb(CardDB.text(card, "names"))]
	if card.get("category", "") == "monster":
		text += "[color=%s][lb]%s[rb][/color]\n" % [colors.type, _bb(CardDB.type_name(int(card.get("type_id", 0))))]
	return text + "[color=%s]%s[/color]" % [colors.body, _bb(CardDB.text(card, "descriptions"))]


static func _bb(text: String) -> String:
	return text.replace("[", "[lb]")

## Tabla de objetos de la mesa (DAT_005af738) que dibuja la presentacion; sin presentacion, una
## copia sincronizada con la memoria.
var _plain_table: DuelCardTable
var _plain_table_duel: Duel
## Objetos de la mano en el ultimo reparto (para recolocar cada uno desde donde estaba).
var _hand_objects := [[], []]
var _table_revision := -1

func _table() -> DuelCardTable:
	if _visual != null: return _visual.table
	if _plain_table == null or _plain_table_duel != _duel:
		_plain_table = DuelCardTable.new()
		_plain_table_duel = _duel
	_plain_table.sync(_duel)
	return _plain_table


func _sync_hand_layout() -> bool:
	if _duel == null: return false
	var changed := false
	var table := _table()
	for p in 2:
		var cards: Array[int] = []
		for obj: Dictionary in table.hand[p]: cards.append(int(obj["card"]))
		var count := cards.size()
		var previous: Array = _hand_cards[p]
		var previous_objects: Array = _hand_objects[p]
		var same_objects: bool = previous_objects.size() == count
		for i in mini(count, previous_objects.size()):
			same_objects = same_objects and is_same(previous_objects[i], table.hand[p][i])
		if cards == previous and same_objects: continue
		changed = true
		# 4422e0 / 4426f0: al quitar o insertar un objeto las demas cartas se recolocan desde
		# donde estaban; las copias identicas mantienen el orden.
		var positions := {}
		var old_hover: int = int(_hover_card.get("i", -1)) if _hover_card.get("p", -1) == p and _hover_card.get("loc", -1) == 11 else -1
		var new_hover := -1
		var used := {}
		var renamed := {}
		var fresh := []
		for i in count:
			var old_slot := -1
			# Mismo objeto; si la tabla se rehizo, la primera copia libre del mismo id.
			for j in previous_objects.size():
				if is_same(previous_objects[j], table.hand[p][i]) and not used.has(j):
					old_slot = j
					break
			if old_slot < 0:
				for j in previous.size():
					if previous[j] == cards[i] and not used.has(j):
						old_slot = j
						break
			if old_slot >= 0: used[old_slot] = true
			var target := DuelGeometry.hand(p, i, count)
			positions[p * 256 + i] = _hand_positions.get(p * 256 + old_slot, target) if old_slot >= 0 else target
			if old_slot >= 0: renamed[p * 256 + old_slot] = p * 256 + i
			else: fresh.append(p * 256 + i)
			if old_slot >= 0 and old_slot == old_hover: new_hover = i
		_hand_blend.rename(renamed)
		for key in fresh: _hand_blend.cut(key)
		for key in _hand_positions.keys():
			if int(key) / 256 == p: _hand_positions.erase(key)
		_hand_positions.merge(positions)
		_hand_cards[p] = cards
		_hand_objects[p] = table.hand[p].duplicate()
		if old_hover >= 0:
			if new_hover < 0: _hover_card.clear()
			else: _hover_card["i"] = new_hover
	return changed

func _advance_hands(delta: float) -> bool:
	if _duel == null: return false
	var changed := _sync_hand_layout()
	_hand_clock += NativeClock.ticks(delta)
	while _hand_clock >= 1:
		_hand_clock -= 1
		_description.visible_characters = _detail_reveal.step()
		_tick_preview_hover()
		# Joey levanta la carta que queda bajo el puntero quieto cuando la mano se recoloca
		# (cotejo del duelo completo, 25-10-2026: tras invocar, la siguiente sube sin mover el raton).
		if game == "joey" and not _hit_cards.is_empty():
			var hover := _hit_card(_pointer_pos)
			if hover != _hover_card:
				_hover_card = hover
				changed = true
		_hand_blend.tick()
		# Yugi y Kaiba suavizan la mano después de avanzar la presentación (_advance_visual).
		if game in ["yugi", "kaiba"] and _visual != null: _classic_hand_steps += 1
		else: changed = _smooth_hands() or changed
	return changed


func _flush_hand_steps(redraw := true) -> void:
	_hand_flush_queued = false
	if _duel == null or _classic_hand_steps == 0: return
	var changed := _sync_hand_layout()
	for step in _classic_hand_steps:
		changed = _smooth_hands() or changed
	_classic_hand_steps = 0
	if changed and redraw: _redraw()


## 441fa0: cada carta de la mano recorre 1/4 de lo que le falta hasta su sitio.
func _smooth_hands() -> bool:
	var changed := false
	for p in 2:
		var count: int = _hand_cards[p].size()
		var up: int = _hover_card.get("i", -1) if _hover_card.get("p", -1) == p and _hover_card.get("loc", -1) == 11 else -1
		var dragged := _dragged_index() if p == 0 and not _drag_gap else -1
		for i in count:
			var key := p * 256 + i
			var target := DuelGeometry.hand_target(p, i, count, up)
			if dragged >= 0 and i != dragged: target = DuelGeometry.hand(p, i - int(i > dragged), count - 1)
			var previous: Vector2 = _hand_positions.get(key, target)
			var next := target + Vector2(int((previous.x - target.x) * 3) / 4, int((previous.y - target.y) * 3) / 4)
			changed = changed or previous != next
			_hand_positions[key] = next
	return changed

## Posicion en la mano de la carta que se arrastra, o -1.
func _dragged_index() -> int:
	if _drag_object.is_empty() or _visual == null: return -1
	var cards: Array = _visual.table.hand[0]
	for i in cards.size():
		if is_same(cards[i], _drag_object): return i
	return -1


##Jo44dbc0/Ka437e50/Yu4378a0: cuatro consultas inmoviles; el reparto no selecciona.
func _tick_preview_hover() -> void:
	var detail := _detail_this_tick
	_detail_this_tick = false
	if _visual != null and (_visual._shade_on or _visual._shade_c != 0): return
	var classic := game in ["yugi", "kaiba"]
	var preview := -2
	var from_rival_hand := false
	var zone := []
	# Yu4378a0/Ka437e50 consultan primero el cuadro y después el tablero.
	if is_instance_valid(_dialog_box) and (classic or (game == "joey" and _dialog_box.type == 6)):
		if game == "joey" and _dialog_box._t > 0: return
		preview = _dialog_box.position_preview(_pointer_pos)
		if preview == -2 and _dialog_box.captures_board_hover(_pointer_pos): return
	if preview == -2:
		var hover := _hit_card(_pointer_pos)
		if not hover.is_empty():
			preview = int(hover.id) if hover.known else -1
			from_rival_hand = _is_rival_hand_card(hover)
			zone = _monster_zone(hover)
	# Yu4378a0, Ka437e50 y Jo44dbc0 solo actualizan posición y contador
	# sobre una carta. Pasar por una zona vacía no rearma el mismo objetivo.
	if preview == -2:
		if game == "joey" and _pointer_pos != _preview_hover_point: _preview_left_card = true
		return
	# La mano se recoloca. Al regresar a la misma coordenada, una carta
	# distinta requiere sus cuatro consultas aunque la posición coincida.
	var replaced := _preview_left_card and preview != _preview_last_target
	_preview_left_card = false
	_preview_last_target = preview
	if _pointer_pos != _preview_hover_point or replaced:
		_preview_hover_point = _pointer_pos
		_preview_hover_ticks = 0
	else:
		_preview_hover_ticks += 1
	if _preview_hover_ticks != 4: return
	# Jo44dd00 consulta el puntero antes de 5c0000. El duelo normal de Joey recorre el motor
	# primero y conserva su carta (Red Medicine). Yu/Ka ya consultan en orden nativo.
	if detail: return
	_set_preview(preview, from_rival_hand)
	_preview_zone = zone


## Zona de monstruo de una carta a la vista, para seguir sus ATK y DEF en el panel moderno.
func _monster_zone(card: Dictionary) -> Array:
	if _card_panel == null or int(card.get("loc", -1)) != 0 or not card.get("known", false): return []
	var p := int(card["p"])
	var z := int(card["i"])
	return [p, z, _duel.m.u16(DuelMem.zone(p, z)) & 0xfff]


func _show_live_stats() -> void:
	if _card_panel == null or _preview_zone.is_empty(): return
	var values: Array = _card_stats.shown(_preview_zone[0], _preview_zone[1])
	if values.is_empty() or values[0] != _preview_zone[2]:
		_preview_zone = []
		_card_panel.set_live([])
	else: _card_panel.set_live([values[1], values[2]])


static func _is_rival_hand_card(card: Dictionary) -> bool:
	return card.get("p", -1) == 1 and card.get("loc", -1) == DuelMem.LOC_HAND

func _hit_card(point: Vector2) -> Dictionary:
	var on_table := DuelCamera.unproject(point)
	var on_rival_hand := DuelCamera.unproject_rival_hand(point)
	for i in range(_hit_cards.size() - 1, -1, -1):
		var card := _hit_cards[i]
		var rect: Rect2 = card.get("hit", card["rect"])
		var at := on_table
		if int(card["loc"]) == DuelMem.LOC_HAND: at = on_rival_hand if int(card["p"]) == 1 else point
		if card.has("angle"): at = rect.get_center() + (at - rect.get_center()).rotated(-float(card["angle"]))
		if not rect.has_point(at): continue
		var mask: Image = card.get("mask")
		if mask == null or mask.get_pixelv(Vector2i((at - rect.position).floor())).a > 0:
			return card
	return {}

func _hit_zone(point: Vector2) -> Dictionary:
	point = DuelCamera.unproject(point)
	# Selección sobre zonas vacías: mismos centros que el dibujo y el motor.
	for p in 2:
		for z in 11:
			if Rect2(DuelGeometry.zone(p, z, game) - Vector2(39, 48), Vector2(78, 96)).has_point(point):
				return {"p": p, "loc": 0 if z < 5 else 5 if z < 10 else 10, "i": z if z < 5 else z - 5 if z < 10 else 0, "id": 0, "known": false}
	return {}

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		_pointer_pos = event.position
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			_pointer_pressed = event.pressed
			if event.pressed and _cursor_visual != null: _cursor_visual.click(_pointer_pos, true)
	if event is InputEventMouseMotion and _duel != null:
		var hover := _hit_card(event.position)
		if hover != _hover_card:
			_hover_card = hover
			_redraw()
	if event is InputEventMouseMotion or event is InputEventMouseButton: _refresh_cursor(true)


func _init(game_id: String, what: String) -> void:
	DuelGeometry.hand_style = []   # normal_duel.gd pone los suyos
	DuelCamera.style = {}
	game = game_id
	kind = what


func _ready() -> void:
	var dialogs: Variant = Assets.dialog_texts()
	_dialogs = dialogs if dialogs is Array else []
	if kind.begins_with("lesson:"):
		_lesson = kind.substr(7).to_int()
		_files.append(Paths.data_dir.path_join(game + "/file/tutorial%d.ydr" % _lesson))
		kind = "tutorial"
	if kind.begins_with("file:"):
		# Repeticion guardada elegida en la lista de carga (0x4587d0(3)).
		_files.append(kind.substr(5))
		kind = "replay"
	for g in ([] if kind == "replay" or _lesson > 0 else [game]):
		var dir := Paths.data_dir.path_join(g).path_join("file")
		var names := Array(DirAccess.get_files_at(dir)).filter(
				func(f: String) -> bool: return f.begins_with(kind) and f.ends_with(".ydr"))
		names.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
		for f in names:
			_files.append(dir.path_join(f))
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.07, 0.1)
	bg.size = Vector2(800, 600)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_setup_detail()
	_setup_field()
	_kaiba_demo = game == "kaiba" and kind in ["demo", "replay"]
	if _kaiba_demo: _setup_phase_panel()
	add_child(_board)
	_setup_cursor()
	_info = _label(Vector2(238, 66), Vector2(552, 26), 12)
	_log = _label(Vector2(238, 276), Vector2(552, 68), 12)
	_log.clip_text = true
	_info.hide()
	_log.hide()
	if kind == "tutorial" and game in ["yugi", "kaiba"]:
		_tutorial = (preload("res://scenes/duel/tutorial_overlay.gd") if game == "yugi" else preload("res://scenes/duel/tutorial_overlay_kaiba.gd")).new()
		add_child(_tutorial)
		_cursor_visual.z_index = 30
		_info.hide()
		_log.hide()
	if _files.is_empty():
		_log.text = "No hay repeticiones de este tipo en data/."
		_log.show()
		return
	_index = (int(_next_demo.get(game, 0)) % _files.size()) if kind == "demo" else 0
	if kind == "demo":
		# Demostracion (modo 5): rotulo "DEMOSTRACION" del comando 0x14 (0x43dbe0).
		var label := DuelDemoLabel.new()
		label.setup(game)
		add_child(label)
		_next_demo[game] = _index + 1
	var music: Array = MUSIC.get(game, MUSIC["yugi"])
	Audio.play_music(music[1] if kind == "tutorial" else music[0])
	_start(_index)


func _label(pos: Vector2, size: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.size = size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", font_size)
	add_child(l)
	return l


func _start(i: int) -> void:
	if _tutorial != null: _tutorial.reset()
	_pages.clear()
	_duel = Duel.create(Paths.data_dir, game)
	if _duel == null:
		_log.text = "Faltan datos del duelo. Ejecuta: poetry run python -m pocx duelimage --src ../extracted --data ../data"
		_files.clear()
		return
	# Las preguntas de los tutoriales se responden solas siguiendo el guion
	_duel.auto_answer = Duel.AUTO_SCRIPT
	_duel.game_mode = 6 if kind == "tutorial" else 5 if kind == "demo" else 4
	_duel.start_replay(Ydr.load_file(_files[i]))
	_duel.game_mode = 6 if kind == "tutorial" else 5 if kind == "demo" else 4
	_duel.begin_replay_flow()
	if _kaiba_demo:
		_ph_p = _duel.options & 1
		_draw_phase_panel_kaiba()
	if _visual == null: _setup_presentation()
	else:
		_visual_event_pos = 0
		_visual.reset(_duel)
		if _field_visual != null: _field_visual.reset(_duel, game)
		if _glow != null: _glow.reset()
		if _eye != null: _eye.reset()
		if _slam != null: _slam.reset()
		if _damage != null: _damage.reset()
		if _alive != null: _alive.reset()
		_damage_seen.clear()
		for layer: Node2D in [_attack_fx, _tribute_fx, _fusion_fx, _spell_fx, _aids]:
			if layer != null: layer.reset()
		_card_stats.setup(_duel, game, _visual.table)
		_affect.setup(_duel, game)
	if _duel is JoeyPresentationAdapter:
		var adapter := _duel as JoeyPresentationAdapter
		adapter.presentation_visual = _visual
		adapter.engine.visual_busy_query = Callable(adapter, "query_visual_busy")
		adapter.engine.visual_object_query = Callable(adapter, "query_visual_object").bind(_visual)
	_finished = false
	_hand_positions.clear()
	_hand_cards = [[], []]
	_hand_objects = [[], []]
	_hover_card.clear()
	_set_preview(-1)
	_text = ""
	_wait = 0.0
	_replay_clock = 0.0
	_redraw()


## LP que muestra cada jugador: los de la animacion del cambio de LP mientras dura.
func _shown_lp() -> Array:
	var out := []
	for p in 2:
		var value := _duel.m.u16(DuelMem.pl(p))
		# Inicio Kaiba: op14 precede a op10. El objeto45fa40 ya tiene8000,
		# pero el motor aun conserva cero. Tras op10 vuelven a mandar sus LP,
		# incluidos los escenarios que escriben el valor sin evento visual.
		var initial_kaiba := game == "kaiba" and value == 0 and _duel.executed <= 1 and (_duel.cmd_op() & 0xfff) != 0x10
		if _visual != null and (initial_kaiba or (_visual.active.get("mode", "") == "lp_total" and _visual.active.get("p", -1) == p)):
			value = _visual.displayed_lp[p]
		elif _visual != null and _visual.paid_lp.has(p): value = _visual.paid_lp[p]
		out.append(value)
	return out


## Avanza a ritmo nativo (NativeClock.HZ) los valores de ATK/DEF que se muestran (DAT_005aed18 = visual_tick).
func _tick_card_stats(delta: float) -> void:
	if _card_stats == null:
		return
	_stats_clock += NativeClock.ticks(delta)
	while _stats_clock >= 1.0:
		_stats_clock -= 1.0
		_card_stats.step(_visual.visual_tick if _visual != null else 0)
		_show_live_stats()
		if _affect != null:
			_affect.step(_hover_card)
			if _aids != null and _duel != null: _aids.step(_hover_card)
		if _life != null and _duel != null:
			_life.Art.Coat.turn = _ph_p
			_life.step(_shown_lp())
		if _eye != null and _duel != null: _eye.show_lp(_shown_lp())
		if _damage != null and _duel != null: _watch_damage()
		if _glow != null and _duel != null and _visual != null: _glow.watch(_duel, _visual)
		if _slam != null and _visual != null: _slam.watch(_visual)
	_show_stats(_stats_clock)


## Las grietas siguen a los LP que se ven; una perdida de 1000 o mas parte ademas la piedra.
func _watch_damage() -> void:
	_damage.show_lp(_shown_lp())
	if _visual == null: return
	var total: Dictionary = _visual.active
	match str(total.get("mode", "")):
		"card_effect": _damage_seen["card"] = [int(total.get("p", -1)), int(total.get("card", -1))]
		"attack", "strike", "phase_native", "next_turn": _damage_seen.erase("card")
	for p in 2:
		# Cifra del combate: sale con el impacto y trae la casilla del monstruo (-1 = ataque directo).
		var blow: Dictionary = _visual._lp_number.get(p, {})
		if blow.is_empty() or is_same(blow, _damage_seen.get(p)) or _visual.visual_tick < int(blow.start): continue
		_damage_seen[p] = blow
		# Un ataque directo en la mesa la revienta el mismo cuando llega el golpe (duel_attack_kaiba.gd).
		if int(blow.zone) < 0 and _attack_fx != null and _attack_fx.on_floor() and _attack_fx.busy(): continue
		if not _paying(p): _field_hit(p, int(blow.zone), -int(blow.amount))
	if total.get("mode", "") != "lp_total" or is_same(total, _damage_seen.get("total")): return
	_damage_seen["total"] = total
	if not total.get("settled", false) and not _paying(int(total.p)): _field_hit(int(total.p), -1, int(total.from) - int(total.to))


## En Kaiba, lo que un jugador paga por su propia carta no es un golpe.
func _paying(p: int) -> bool:
	var paid: Array = _damage_seen.get("card", [-1, -1])
	return game == "kaiba" and paid[0] == p and paid[1] in _damage.COSTS


func _field_hit(p: int, zone: int, amount: int) -> void:
	if amount < _damage.STRONG_HIT: return
	var at: Vector2 = DuelGeometry.zone(p, zone, game) if zone >= 0 else Vector2(525, [405, 198][p])
	_damage.hit(p, at - Vector2(DuelGeometry.FIELD_X, 0), amount)


func _show_stats(fraction: float) -> void:
	if _affect != null: _affect.show_between(fraction)
	if _life != null: _life.show_between(fraction)


func _process(delta: float) -> void:
	if _duel == null or _files.is_empty(): return
	# El dibujo inicial del barrido llama a _process con la escena deshabilitada.
	# En la demo de Yugi el primer comando espera a que el barrido libere la escena.
	if game == "yugi" and kind == "demo" and not can_process(): return
	if kind != "tutorial":
		_replay_clock += NativeClock.ticks(delta)
		while _replay_clock >= 1.0:
			_replay_clock -= 1.0
			_tick_card_stats(1.0 / NativeClock.HZ)
			var presenting := _advance_visual(1.0 / NativeClock.HZ)
			if _kaiba_demo:
				_phase_panel_tick()
				_draw_phase_panel_kaiba()
				# 437f80 habilita el primer paso del motor tras los 16 ticks del barrido.
				if _visual.visual_tick <= 16: continue
			if presenting: continue
			if _finished:
				_leave_replay()
				return
			if not _duel.frame(): _finished = true
			_collect_visual_events()
			_redraw()
		_show_between(_replay_clock)
		return
	_tick_card_stats(delta)
	if _tutorial != null:
		_tutorial.advance(delta)
		if _tutorial.busy():
			if _cursor_visual != null: _cursor_visual.advance(delta)
			return
	if _advance_visual(delta): return
	_wait -= delta
	if _wait > 0.0:
		return
	if not _pages.is_empty():
		_show_page()
		return
	if _finished:
		if _lesson > 0:
			Audio.stop_music()
			Game.open_tutorial(game)
			_files.clear()
			return
		if kind == "replay":
			# Repeticion guardada: al acabar se vuelve al menu de duelo.
			Audio.stop_music()
			Game.open_title(game, "duel")
			_files.clear()
			return
		# como en el original, al terminar pasa a la siguiente
		_index = (_index + 1) % _files.size()
		_start(_index)
	else:
		_step()


## Ejecuta hasta que termina el siguiente comando y redibuja.
func _step() -> void:
	if _tutorial != null and _tutorial.busy(): return
	var before := _duel.executed
	for i in 20000:
		var busy := _duel.frame()
		if _collect_visual_events():
			_redraw()
			return
		if _duel.executed != before and not _duel.is_running():
			break
		if not busy:
			_finished = true
			break
	var op := _duel.cmd_op() & 0xfff
	_wait = SPEEDS[1]
	if op in FAST_OPS:
		_wait *= 0.2
	match op:
		0xed:
			if _tutorial == null:
				_pages = _dialog(_duel.cmd_a())
				_show_page()
		0xf5:
			_log.show() # Diálogo genérico aún provisional, separado de los globos ed.
			_pages = _dialog(_duel.cmd_b())
			_show_page()
		0xf1:
			_wait = _duel.cmd_a() / NativeClock.HZ
		0x04:
			_finished = true
	if _finished:
		_wait = 4.0
		_text += "\n\nFin del duelo."
	_redraw()


## Texto de dlg_text en paginas, sin las marcas de color (@N) ni de formato.
func _dialog(id: int) -> PackedStringArray:
	var pages: PackedStringArray = []
	if id < 0 or id >= _dialogs.size():
		return pages
	var re := RegEx.create_from_string("@[0-9]")
	for page in String(_dialogs[id]).split("<HR>", false):
		page = re.sub(page.replace("<BR>", "\n").replace("\r", ""), "", true).strip_edges()
		if page != "":
			pages.append(page)
	return pages


func _show_page() -> void:
	if _pages.is_empty():
		return
	_text = _pages[0]
	_pages.remove_at(0)
	_wait = 1.0 + _text.length() * 0.04
	_log.text = _text


func _redraw() -> void:
	_sync_hand_layout()
	_refresh_cursor()
	if _field_visual != null and _duel != null:
		_field_visual.refresh(_duel, game, _visual.visual_tick if _visual != null else 0)
	if _blocked_zones != null and _duel != null:
		_blocked_zones.refresh(_duel, _visual.visual_tick if _visual != null else 0)
	_hit_cards.clear()
	for c in _board.get_children():
		# Son nodos de dibujo sin callbacks. Liberarlos aquí evita acumular un tablero
		# por tick en pruebas manuales y al avanzar varias animaciones por fotograma.
		c.free()
	_hand_sprites.clear()
	if _piles != null: _piles.begin()
	var m := _duel.m
	var table := _table()
	var rival_face_up: bool = _visual == null or _visual.hand_face_up(1)
	var rival_visibility_changed := _rival_hand_face_up != rival_face_up
	if rival_visibility_changed:
		_rival_hand_flip_from = _rival_hand_face_up
		_rival_hand_face_up = rival_face_up
		if _visual != null and _visual.hidden_hand:
			_rival_hand_flip = 0
	for p in 2:
		# 410ca0: cada objeto en reposo; los que se mueven los dibuja la presentacion.
		for z in 11:
			var obj: Dictionary = table.field[p][z]
			if obj.is_empty() or obj.has("moving") or int(obj["card"]) < 0:
				continue
			var pos := DuelGeometry.zone(p, z, game)
			var face_up := bool(obj["face"])
			# bit 14 de la palabra: posicion de defensa (va tumbada)
			var defense := z < 5 and bool(obj["defense"])
			var aloft: bool = _visual != null and _visual.aloft(obj)
			var card := _card(int(obj["card"]), pos, CARD_SIZE, face_up, defense, p == 1) if not aloft else null
			if card != null and p == 0: card.set_meta("own_zone", z)
			if card != null: card.set_meta("cell", Vector2i(p, z))
			if card != null and face_up and game == "joey" and _duel is JoeyPresentationAdapter and int(obj["card"]) in [0x479, 0x47a]:
				_draw_joey_trap_type(p, z, pos)
			_register_card(pos, Vector2(CARD_SIZE.y, CARD_SIZE.x) if defense else CARD_SIZE, p, 0 if z < 5 else 5 if z < 10 else 10, z if z < 5 else z - 5 if z < 10 else 0, int(obj["card"]), face_up or p == 0)
			# Los contadores de la carta los dibuja DuelCardStats (0x4103e0 / 0x410640).
		# 42f0e0: una pila vacia no se dibuja; durante un vuelo sigue la imagen anterior.
		var fusion: Dictionary = table.piles[p][DuelMem.LOC_FUSION]
		if int(fusion["count"]) > 0:
			# Jo44c3e0 ->43c550(p,12,0): existe desde la construccion de la mesa.
			var fusion_top := _pile(p, DuelMem.LOC_FUSION, fusion, int(fusion["count"]))
			_register_card(fusion_top, CARD_SIZE, p, 12, int(fusion["count"]) - 1, int(fusion["top"]), p == 0)
		var deck: Dictionary = table.piles[p][DuelMem.LOC_DECK]
		var deck_height := DuelCardTable.ClassicPile.visible_count(deck)
		if _piles != null and deck_height <= 0 and int(deck["count"]) > 0: _pile(p, DuelMem.LOC_DECK, deck, 0)
		if deck_height > 0:
			_pile(p, DuelMem.LOC_DECK, deck, deck_height)
			# El brillo giratorio del cementerio rival alcanza los dígitos del mazo.
			var counter_layer := 0
			if _visual != null and _visual.active.get("mode") == "card_effect" \
					and _visual.active.get("loc") == DuelMem.LOC_GRAVE and _visual.active.get("p") == p:
				counter_layer = _visual.z_index + 1
			_count(DuelGeometry.DECK[p], int(deck["count"]), false, counter_layer)
		var grave: Dictionary = table.piles[p][DuelMem.LOC_GRAVE]
		# Mientras la luz de una carta rota viaja, el cementerio se ve como estaba (duel_grave_light.gd).
		if _attack_fx != null and _attack_fx.light != null and not _attack_fx.light.veil[p].is_empty():
			grave = grave.merged(_attack_fx.light.veil[p], true)
		if int(grave["count"]) > 0:
			var grave_top := _pile(p, DuelMem.LOC_GRAVE, grave, int(grave["count"]))
			_register_card(grave_top, CARD_SIZE, p, 14, int(grave["count"]) - 1, int(grave["top"]), true)
			_count(JoeyPile.base_position(p, 14) if game == "joey" else DuelGeometry.GRAVE[p], int(grave["count"]))
		if game == "kaiba" and int(table.piles[p][DuelMem.LOC_BANISH]["count"]) > 0:
			_excluded_pile(p, int(table.piles[p][DuelMem.LOC_BANISH]["count"]))
		if game == "joey" and int(table.piles[p][DuelMem.LOC_BANISH]["count"]) > 0:
			_draw_joey_excluded_pile(p, table.piles[p][DuelMem.LOC_BANISH])
		# 441d90: ambas manos centradas525, parcialmente fuera de los bordes600/0.
		var hand_n: int = table.hand[p].size()
		var known := p == 0 or rival_face_up
		# El duelo normal reutiliza kind "demo", con la visibilidad decidida por su motor.
		var face_up: bool = known and (p == 0 or kind != "demo" or (_visual != null and _visual.hidden_hand))
		var order := range(hand_n)
		var fan := not DuelGeometry.hand_style.is_empty()
		if fan and _hover_card.get("p", -1) == p and _hover_card.get("loc", -1) == DuelMem.LOC_HAND and int(_hover_card["i"]) < hand_n:
			# La carta levantada se dibuja sobre las demas; para el puntero queda debajo, y asi
			# se puede pasar a la vecina que tapa (ver _register_hand_card).
			var raised: int = _hover_card["i"]
			order.erase(raised)
			order.append(raised)
			if not table.hand[p][raised].has("moving"):
				_register_hand_card(p, raised, hand_n, int(table.hand[p][raised]["card"]), known, true)
		var flip_active: bool = p == 1 and _rival_hand_flip < RIVAL_HAND_FLIP_TICKS and (_visual != null and _visual.hidden_hand)
		var flip_frac: float = clampf(float(_rival_hand_flip) / float(RIVAL_HAND_FLIP_TICKS), 0.0, 1.0) if flip_active else 1.0
		var card_face_up: bool = (_rival_hand_flip_from if flip_frac < 0.5 else face_up) if flip_active else face_up
		for i: int in order:
			var obj: Dictionary = table.hand[p][i]
			if obj.has("moving") or (p == 0 and not _drag_object.is_empty() and is_same(obj, _drag_object)): continue
			var hid := int(obj["card"])
			var pos: Vector2 = _hand_positions.get(p * 256 + i, DuelGeometry.hand(p, i, hand_n))
			var sprite := _card(hid, pos, HAND_SIZE, card_face_up, false, p == 1) if _visual == null or not _visual.aloft(obj) else null
			if sprite != null:
				sprite.position = _hand_blend.at(p * 256 + i, pos)
				if fan: _pose_hand_card(sprite)
				if flip_active:
					sprite.set_meta("base_scale_x", sprite.scale.x)
					sprite.scale.x *= maxf(absf(cos(flip_frac * PI)), 0.02)
				# La camara inclinada no toca la mano propia; la del rival puede ponerla de pie.
				sprite.set_meta("rival_hand" if p == 1 else "flat", true)
				_hand_sprites.append([p * 256 + i, sprite, pos])
				# Joey rodea la carta levantada con card_waku#l (108x153, 4 px por lado): visible
				# en todas las capturas del original con el puntero sobre la mano (25-10-2026).
				if game == "joey" and _hover_card.get("p", -1) == p and _hover_card.get("loc", -1) == 11 and _hover_card.get("i", -1) == i:
					var frame := Sprite2D.new()
					frame.texture = Assets.texture("joey/duel/card/card_waku#l.png")
					if frame.texture != null:
						frame.centered = false
						frame.offset = Vector2(-54, -76)
						frame.position = sprite.position
						_board.add_child(frame)
						_hand_sprites.append([p * 256 + i, frame, pos])
			if not fan: _register_card(pos, HAND_SIZE, p, DuelMem.LOC_HAND, i, hid, known)
		if fan:
			for i in hand_n:
				if not table.hand[p][i].has("moving"):
					_register_hand_card(p, i, hand_n, int(table.hand[p][i]["card"]), known, false)
	if _piles != null: _piles.finish()
	if rival_visibility_changed:
		if not rival_face_up and _preview_from_rival_hand: _set_preview(-1)
		var hover := _hit_card(_pointer_pos)
		if _is_rival_hand_card(hover):
			_hover_card = hover
			_preview_hover_ticks = 0
	var turn := m.u16(0xa133f2)
	var phase := (turn >> 1) & 7
	if _info.visible and not _files.is_empty():
		_info.text = "%s  %d/%d · Turno: %s · %s" % [
			_files[_index].get_file().get_basename(), _index + 1, _files.size(),
			"rival" if (turn & 1) != 0 else "jugador",
			PHASES[phase] if phase < PHASES.size() else "-"]
	_log.text = _text

## Joey 419b70: 1-based type from the active trap, at the owner's upper corner.
func _draw_joey_trap_type(p: int, z: int, center: Vector2) -> void:
	var adapter := _duel as JoeyPresentationAdapter
	var race: int = adapter.joey_zone_counters[p * 12 + z]
	if race < 1 or race > 20: return
	var atlas := Assets.texture("joey/duel/card/icon_syuzoku.png")
	if atlas == null: return
	var cell := Vector2(int(atlas.get_width()) / 20, atlas.get_height())
	var icon := Sprite2D.new()
	icon.texture = atlas
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.region_enabled = true
	icon.region_rect = Rect2((race - 1) * cell.x, 0, cell.x, cell.y)
	icon.position = center - CARD_SIZE * (0.5 if p == 0 else -0.5)
	_board.add_child(icon)


## Un monton con `count` cartas a la vista. Devuelve el centro de la de encima.
func _pile(p: int, loc: int, pile: Dictionary, count: int) -> Vector2:
	if _piles == null:
		var center := _pile_position(p, loc, count)
		_pile_top_card(p, loc, pile, center)
		return center
	var top: Vector2 = _piles.spot(p, loc, 0 if loc == DuelMem.LOC_DECK else 1, count)
	_piles.put(p, loc, pile, count, _visual.hides(top))
	return top


func _pile_top_card(p: int, loc: int, pile: Dictionary, center: Vector2) -> void:
	var face := bool(pile.get("face", loc == DuelMem.LOC_GRAVE))
	var flip := int(pile.get("animation_state", 0)) == 7
	var counter := int(pile.get("animation_counter", 0))
	var sprite := _card(int(pile["top"]), center, CARD_SIZE, face != (flip and counter >= 128), false, p == 1)
	if sprite != null and flip:
		sprite.scale.x *= absf(DuelVisualMath.cos_fx(counter) / 65536.0)


func _label_on_board(pos: Vector2, font_size: int) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", font_size)
	_board.add_child(l)
	return l


## FUN_0042f0e0 (solo mazo 0xd y cementerio 0xe): FUN_004604f0 escribe el numero de cartas con
## duel_fonts (cuadro 0 de duel/font/number.txt: 11 glifos de 6 x 8) de derecha a izquierda con
## paso 7, desde x = centro + 7 y con la parte de arriba en el borde inferior de la carta.
func _pile_position(p: int, loc: int, count: int) -> Vector2:
	var textures := [Assets.texture("%s/duel/card/deck.png" % game), Assets.texture("%s/duel/card/deck_shadow.png" % game), Assets.texture("%s/duel/card/grave.png" % game)]
	if game == "joey": return JoeyPile.draw(_board, textures, p, loc, count)
	return preload("res://scenes/duel/classic_pile.gd").draw(_board, textures, p, loc, count)

func _count(center: Vector2, n: int, centered := false, layer := 0) -> void:
	var font := Assets.texture("%s/duel/font/duel_fonts.png" % game)
	if font == null:
		return
	var glyph := int(font.get_width() / 11)
	var x := int(center.x) + 7
	var y := int(center.y) + 36
	if centered:
		x = int(center.x) + str(absi(n)).length() * 7 / 2
		y = int(center.y) - 1 - font.get_height() / 2
	var v := absi(n)
	while true:
		x -= 7
		var s := Sprite2D.new()
		s.texture = font
		s.z_index = layer
		s.centered = false
		s.region_enabled = true
		s.region_rect = Rect2((v % 10) * glyph, 0, glyph, font.get_height())
		s.position = Vector2(x, y)
		_board.add_child(s)
		v /= 10
		if v == 0:
			break


## Kaiba 42f950: boton de excluidas, sin rotacion, contador centrado (4628b0).
func _excluded_pile(p: int, count: int) -> void:
	var center := DuelGeometry.location(p, 15)
	var hover: bool = _hover_card.get("p", -1) == p and _hover_card.get("loc", -1) == 15
	var tex := Assets.texture("kaiba/duel/card/jyogai_%s%d.png" % ["ji" if p == 0 else "ai", 3 if hover and _pointer_pressed else 1])
	if tex == null: return
	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.position = center
	_board.add_child(sprite)
	if hover:
		var add := Sprite2D.new()
		add.texture = tex
		add.position = center
		add.modulate = Color(1, 1, 1, 0.25)
		var material := CanvasItemMaterial.new()
		material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		add.material = material
		_board.add_child(add)
	_count(center, count, true)
	_register_card(center, tex.get_size(), p, 15, 0, 0, false)


## Joey 43d670/43d4d0: deck.txt da el punto activo de cada imagen de excluidas.
func _draw_joey_excluded_pile(p: int, pile: Dictionary) -> void:
	var center: Vector2 = DuelGeometry.JOEY_EXCLUDED[p]
	var layout := Assets.layout("joey/duel/card/deck.txt")
	var normal := 3 + 2 * p
	var acknowledged: bool = (
		_duel is JoeyPresentationAdapter
		and (_duel as JoeyPresentationAdapter).focused_excluded_player == p
		and _hover_card.get("p", -1) == p and _hover_card.get("loc", -1) == DuelMem.LOC_BANISH
	)
	var flashing := _visual != null and JoeyPile.excluded_flash(pile, _visual.visual_tick)
	var index := normal + int(acknowledged or flashing)
	var texture := Assets.texture("joey/duel/card/" + layout.resource(index))
	if texture == null: return
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.position = center - Vector2(layout.position(index))
	_board.add_child(sprite)
	_count(center, int(pile["count"]), true)
	var hit_index := 3 + 3 * p
	if not _joey_excluded_masks.has(p):
		var base := Assets.texture("joey/duel/card/" + layout.resource(hit_index))
		if base != null: _joey_excluded_masks[p] = base.get_image()
		else: return
	var mask: Image = _joey_excluded_masks[p]
	var half := Vector2(mask.get_size()) / 2
	_register_card(center - Vector2(layout.position(hit_index)) + half, half * 2, p, DuelMem.LOC_BANISH, 0, 0, false, mask)


func _register_card(pos: Vector2, size: Vector2, p: int, loc: int, i: int, id: int, known: bool, mask: Image = null) -> void:
	if _visual != null and _visual.hides(pos):
		# 413420 sigue localizando la carta ya colocada mientras 43e280 dibuja su destello.
		if _visual.active.get("kind", "") != "hand_set" or _visual.active.get("center") != pos: return
	var card := {"rect": Rect2(pos - size / 2, size), "p": p, "loc": loc, "i": i, "id": id, "known": known}
	if mask != null: card["mask"] = mask
	_hit_cards.append(card)

## Mano en abanico: el puntero elige por el sitio en reposo de cada carta. La levantada responde
## ademas donde se ve (`raised`), con menos prioridad que las cartas en reposo.
func _register_hand_card(p: int, i: int, count: int, id: int, known: bool, raised: bool) -> void:
	var shown: Vector2 = _hand_positions.get(p * 256 + i, DuelGeometry.hand(p, i, count))
	var registered := _hit_cards.size()
	_register_card(shown, HAND_SIZE * float(DuelGeometry.hand_pose(shown)[0]), p, DuelMem.LOC_HAND, i, id, known)
	if _hit_cards.size() == registered: return
	var at := DuelGeometry.hand(p, i, count, raised)
	var pose := DuelGeometry.hand_pose(at)
	var size := HAND_SIZE * float(pose[0])
	_hit_cards[registered]["hit"] = Rect2(at - size / 2, size)
	_hit_cards[registered]["angle"] = pose[1]


## Todas las posiciones de cartas son absolutas, compartidas con hitboxes y animaciones.
func _card(card_id: int, center: Vector2, size: Vector2, face_up: bool, sideways: bool,
		flipped: bool) -> Sprite2D:
	if _visual != null and _visual.hides(center): return null
	if size == HAND_SIZE and not DuelGeometry.hand_style.is_empty():
		return _fan_card(card_id, center, face_up)
	# A escala 1 (800x600) se dibuja como el original: minis nativas y cache de mano de
	# 41f130. Reducir el arte completo con filtro lineal y sin mipmaps produce aliasing en
	# reversos y pilas (cotejo de inicio de duelo de Joey, 25-10-2026). Con la ventana
	# ampliada se conserva el arte completo para no perder detalle.
	if (Engine.get_main_loop() as SceneTree).root.get_stretch_transform().get_scale().y <= 1.0:
		return _native_card(card_id, center, size, face_up, sideways, flipped)
	var tex: Texture2D = CardDB.card_texture(card_id) if face_up and card_id >= 0 \
			else Assets.texture("common/card/card_ura.png")
	if tex == null:
		return null
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # las de un pack HD se reducen mucho
	s.scale = size / tex.get_size()
	s.position = center
	s.rotation = (PI / 2 if sideways else 0.0) + (PI if flipped else 0.0)
	if size == HAND_SIZE and not sideways:
		# Mantener la orientacion y el anclaje nativos, sin reducir la imagen.
		if flipped:
			var key := tex.get_instance_id()
			if not _oriented_hand_textures.has(key):
				var image: Image = tex.get_image().duplicate()
				image.flip_x()
				image.flip_y()
				var turned := ImageTexture.create_from_image(image)
				turned.set_size_override(tex.get_size())   # una carta ampliada conserva sus medidas
				_oriented_hand_textures[key] = turned
			s.texture = _oriented_hand_textures[key]
		s.rotation = 0
		s.centered = false
		s.offset = Vector2(-50,-72) / s.scale
	_board.add_child(s)
	return s


## Carta de la mano en abanico: arte completo, girado y escalado por _pose_hand_card.
func _fan_card(card_id: int, center: Vector2, face_up: bool) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = CardDB.card_texture(card_id) if face_up and card_id >= 0 else Assets.texture("common/card/card_ura.png")
	if s.texture == null:
		s.free()
		return null
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS   # las de un pack HD se reducen mucho
	s.position = center
	_pose_hand_card(s)
	_board.add_child(s)
	return s


## Ruta nativa a escala 1: mini de 50x72 en el campo y cache de mano de 41f130.
func _native_card(card_id: int, center: Vector2, size: Vector2, face_up: bool, sideways: bool,
		flipped: bool) -> Sprite2D:
	var mini := size == CARD_SIZE
	var tex: Texture2D = CardDB.card_texture(card_id, mini) if face_up and card_id >= 0 \
			else Assets.texture("common/mini/card_ura.png" if mini else "common/card/card_ura.png")
	if tex == null:
		return null
	var s := Sprite2D.new()
	s.texture = tex
	# La cache de mano es una textura propia: el id permite reconocer la carta dibujada.
	s.set_meta("card", card_id if face_up else -1)
	#41f130 cachea la carta grande a escala0x8000 con muestreo discreto.
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if tex.has_meta("enlarged") else CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = size / tex.get_size()
	s.position = center
	s.rotation = (PI / 2 if sideways else 0.0) + (PI if flipped else 0.0)
	if size == HAND_SIZE and not sideways:
		#41f130 crea primero la orientacion0/180 y despues la cache a0x8000.
		var key := "%s:%s" % [tex.get_instance_id(), flipped]
		if not _native_hand_textures.has(key):
			var image: Image = tex.get_image().duplicate()
			if tex.has_meta("enlarged"): image.resize(tex.get_width(), tex.get_height(), Image.INTERPOLATE_LANCZOS)
			if game == "joey":
				# Joey toma el pixel par (2x, 2y) del arte en su orientacion y gira despues la mano
				# rival: asi coinciden las dos manos con las capturas del duelo completo
				# (25-10-2026). Con Image.resize(NEAREST), pixel impar, ~12 % de la mano era distinto.
				# Kaiba (D24) ya coincide con el muestreo anterior; Yugi no tiene cotejo de la mano.
				var cache := Image.create(100, 145, false, image.get_format())
				for y in 145:
					for x in 100:
						cache.set_pixel(x, y, image.get_pixel(mini(x * 2, image.get_width() - 1), mini(y * 2, image.get_height() - 1)))
				image = cache
			if flipped:
				image.flip_x()
				image.flip_y()
			if game != "joey": image.resize(100, 145, Image.INTERPOLATE_NEAREST)
			_native_hand_textures[key] = ImageTexture.create_from_image(image)
		s.texture = _native_hand_textures[key]
		s.scale = Vector2.ONE
		s.rotation = 0
		s.centered = false
		s.offset = Vector2(-50, -72)
	_board.add_child(s)
	return s


func _leave_replay() -> void:
	_files.clear()
	Audio.stop_music()
	Game.open_title(game, "duel")


func _unhandled_input(event: InputEvent) -> void:
	var key_pressed: bool = event is InputEventKey and event.pressed and not event.echo
	var button_pressed: bool = event is InputEventMouseButton and event.pressed
	if kind == "demo" and (key_pressed or button_pressed):
		_leave_replay()
		get_viewport().set_input_as_handled()
		return
	if kind == "replay":
		if event.is_action_pressed("ui_cancel"):
			_leave_replay()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_cancel") or (button_pressed and event.button_index == MOUSE_BUTTON_RIGHT):
		Audio.stop_music()
		if _lesson > 0: Game.open_tutorial(game)
		else: Game.open_title(game, "duel")
	elif _tutorial != null and ((event is InputEventMouseButton and event.pressed
			and event.button_index == MOUSE_BUTTON_LEFT) or (event is InputEventKey
			and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_KP_ENTER])):
		_tutorial.accept()
		get_viewport().set_input_as_handled()
