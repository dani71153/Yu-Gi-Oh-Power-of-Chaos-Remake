extends Node
## Preferencias del port, independientes de los recursos y de la partida.
##
## Las de GLOBAL_KEYS son del programa. Las demas son de cada juego: las de Yugi en [launcher],
## como siempre, y las de Kaiba y Joey en [game_kaiba] y [game_joey]; mientras un juego no tenga
## las suyas, usa las de Yugi. `game` dice de quien son las que hay cargadas (use_game).
const GLOBAL_KEYS := ["aspect", "fps", "simulation_speed", "fast_play", "improved_card_texts", "music_volume", "music_muted", "fullscreen_mode", "windowed_mode"]
var game := "yugi"
const ASPECTS := ["stretch", "original", "overlay"]
const FRAME_RATES := [30, 60, 0] # 0: frecuencia del monitor actual.
var aspect := "overlay"
var frame_rate := 0
var simulation_speed := 1.0
var fast_play := false
var improved_card_texts := false
## Duelo de Yugi: barra de fases horizontal en el centro (duel_phase_bar.gd) en vez del panel vertical.
var centered_phase_bar := true
## Esa barra, partida entre M1 y BP para dejar ver el ojo de la mesa.
var phase_split := true
## Duelo de Kaiba: barra de fases (duel_phase_kaiba.gd). "auto" va a juego con el panel; "split" y
## "joined" son las fichas sencillas, como en Yugi.
const PHASE_LOOKS := ["auto", "capsule", "rail", "track", "split", "joined"]
var phase_look := "auto"
## Con la barra separada, ojo del milenio en el centro de la mesa (duel_millennium_eye.gd).
const MILLENNIUM_EYES := ["full", "short", "original"]
var millennium_eye := "full"
## Duelo de Yugi en PC: clic derecho sobre una carta propia abre un menu con sus acciones.
var card_context_menu := true
## Duelo de Yugi en PC: vista con filtros y contadores para mirar el cementerio y el mazo de fusion.
var modern_card_viewer := true
## Duelo de Kaiba en PC: menu de fusion (duel_fusion_menu.gd). La ventana de elegir cartas va con modern_card_viewer.
const FUSION_MENUS := ["console", "reactor", "original"]
var fusion_menu := "console"
## Duelo de Yugi en PC: colocacion de la mano (DuelGeometry.HAND_STYLES).
const HAND_STYLES := ["master", "links", "custom", "original"]
var hand_style := "master"
## Mano "custom", ajustada en hand_editor.gd (DuelGeometry.custom_hand).
var hand_size: float = DuelGeometry.CUSTOM_PRESETS["master"]["size"]
var hand_tilt: float = DuelGeometry.CUSTOM_PRESETS["master"]["tilt"]
var hand_height: float = DuelGeometry.CUSTOM_PRESETS["master"]["height"]
## Duelo de Yugi en PC: inclinacion de la mesa (DuelCamera.STYLES).
const CAMERAS := ["master", "links", "custom", "original"]
var camera := "master"
## Camara "custom", ajustada en camera_editor.gd (DuelCamera.custom).
var camera_tilt: float = DuelCamera.CUSTOM_PRESETS["deep"]["tilt"]
var camera_turn: float = DuelCamera.CUSTOM_PRESETS["deep"]["turn"]
var camera_shadow := true   # sombra de la mano del rival de pie
## Duelo de Yugi en PC: el jugador elige la casilla de las cartas que juega desde la mano.
var manual_zones := true
## Arrastrar cartas de la mano al campo con el raton (duel_card_drag.gd; Yugi y Kaiba en PC).
var drag_cards := true
## Duelo de Yugi en PC: el robo de turno espera a que el jugador toque su mazo.
var manual_draw := false
## Duelo de Yugi: animacion al robar (duel_draw_fx.gd).
const DRAW_STYLES := ["arc", "destiny", "original"]
var draw_style := "arc"
## Duelo de Yugi: la carta se levanta y embiste (duel_attack_fx.gd) o la espada original.
const ATTACK_STYLES := ["modern", "original"]
var attack_style := "modern"
const ATTACK_ARROWS := ["lance", "chevrons", "beam"]
const KAIBA_ARROWS := ["digital", "chevrons", "beam"]   # duel_arrow_kaiba.gd
var attack_arrow := "lance"       # flecha del ataque moderno (duel_attack_arrow.gd)
## Golpe propio de algunos monstruos, con su figura (duel_attack_star.gd). "auto" = la figura sale la
## primera vez que ataca cada uno en el duelo.
const MONSTER_ATTACKS := ["auto", "full", "short", "off"]
var monster_attacks := "auto"
## Duelo de Kaiba: donde cae un ataque directo (duel_attack_kaiba.gd): en la mesa, en la mesa y en los
## bordes de la pantalla, o la pantalla rota de siempre.
const DIRECT_LOOKS := ["table", "lens", "glass"]
var direct_look := "table"
## Duelo de Kaiba: cuerpo de los dragones que atacan en 3D (duel_dragon_bodies_kaiba.gd).
const DRAGON_LOOKS := ["light", "gate"]
var dragon_look := "light"
## Campeones de Kaiba: quien sale en persona a atacar por una carta potenciada aparece mirando al jugador y se gira
## hacia la carta que ataca, se queda mirandole, o no sale y la carta usa su arma de siempre.
const CHAMPION_LOOKS := ["turn", "face", "off"]
var champion_look := "turn"
## Y si los que tienen figura propia y arma a la vez salen ellos o solo su arma (duel_strikes_bare_kaiba.gd).
const BODY_LOOKS := ["figure", "weapon"]
var body_look := "figure"
## Duelo de Kaiba con la camara inclinada: mazo, cementerio y fusion como un bloque, en una bandeja de
## acero (duel_pile_kaiba.gd) o con la pila original.
const DECK_LOOKS := ["block", "tray", "original"]
var deck_look := "block"
## Duelo de Kaiba: el terreno de una magia de campo, un paisaje en 3D bajo la mesa (duel_relief_kaiba.gd),
## natural o de hexagonos, o solo el suelo dibujado. field_ambient lo mueve o lo deja quieto.
const LAND_LOOKS := ["natural", "hex", "original"]
var land_look := "natural"
## Duelo de Kaiba con la camara inclinada: las mesas que tienen modelo (duel_table_kaiba.gd) se ven en 3D, con
## el campo hundido y los montones en la orilla; "flat" = la mesa dibujada.
const TABLE_DEPTHS := ["deep", "flat"]
var table_depth := "deep"
## Duelo de Kaiba, con ese relieve: lo que el campo hace con las cartas (duel_relief_alive_kaiba.gd).
## "soft" = solo rodea a los monstruos que ganan o pierden fuerza.
const LAND_LIVES := ["full", "soft", "off"]
var land_life := "full"
## Duelo de Kaiba con la camara inclinada y el aspecto "stretch", que ensancha un 33 %: parte del ancho
## que conserva la mesa, para que sus cartas no se vean tan aplastadas.
const TABLE_WIDTHS := {"full": 1.0, "snug": 0.9, "slim": 0.82}
var table_width := "full"
## Duelo de Yugi: sellos y energia de los sacrificios (duel_tribute_fx.gd) y remolino de la fusion
## (duel_fusion_fx.gd), o las animaciones originales.
const SHAKES := ["strong", "soft", "off"]
var shake := "strong"            # temblor de los combates modernos (duel_shake.gd)
## Fuerza del temblor al caer un monstruo, en % (duel_slam.gd); 0 = no tiembla.
const SLAM_FORCES := [0, 25, 50, 75, 100, 125, 150, 200]
var slam_force := 100
## Las demas cartas de la mesa saltan con ese temblor (duel_card_hop.gd).
var card_hop := true
const TRIBUTE_STYLES := ["modern", "original"]
const KAIBA_SUMMONS := ["modern", "short", "original"]  # sacrificio y fusion de Kaiba
var tribute_style := "modern"
## Duelo de Yugi: activacion de magias y trampas (duel_spell_fx.gd). "auto" = entera la primera vez
## y corta si se repite la carta.
const SPELL_STYLES := ["auto", "full", "short", "original"]
var spell_style := "auto"
## Duelo de Kaiba: como se activa una magia (duel_spell_kaiba.gd).
const SPELL_LOOKS := ["projector", "circuit"]
var spell_look := "projector"
## Y una trampa: en el centro de la pantalla o sin salir de su casilla.
const TRAP_LOOKS := ["center", "cell"]
var trap_look := "center"
## Y como se ve Dark Hole (duel_magic_hole_kaiba.gd).
const HOLE_LOOKS := ["well", "collider"]
var hole_look := "well"
## Duelo de Yugi: ritmo de esas animaciones.
const EFFECT_SPEEDS := {"fast": 1.4, "normal": 1.0, "slow": 0.65}
var effect_speed := "normal"
## Duelo de Yugi: hojas, niebla, burbujas... en los bordes segun el terreno (duel_ambient.gd).
var field_ambient := true
## Duelo de Yugi: al pasar el cursor, a quien afecta cada carta, y el sello de los equipos
## (duel_aids.gd); "original" = los iconos azules.
const HOVER_AIDS := ["modern", "original"]
var hover_aids := "modern"
## Duelo de Yugi: marca en las magias y trampas propias que se pueden activar (duel_usable.gd).
const USABLE_CARDS := ["both", "edge", "seal", "off"]
var usable_cards := "both"
## Enlace entre el equipo y su monstruo con el cursor encima: rayo, destellos, trenza o nada.
const EQUIP_LINKS := ["beam", "sparks", "braid", "off"]
const KAIBA_LINKS := ["cable", "code", "off"]
var equip_link := "beam"
var summon_marks := true         # y sello en los monstruos de la mano que se pueden invocar
const FUSION_STYLES := ["modern", "original"]
var fusion_style := "modern"
## Duelo de Yugi: dibujo de la mesa (duel_modern_field.gd).
const FIELDS := ["egyptian", "clean", "original"]
## Las de Kaiba (tools/modern_fields_kaiba.py).
const KAIBA_FIELDS := ["arena", "torre", "virtual", "orbital", "cubo", "steel", "original"]
var field := "egyptian"
## Duelo de Yugi: la mesa se agrieta segun los LP (duel_field_damage.gd).
var field_damage := true
## Lo mismo en los duelos de Kaiba, a elegir (duel_field_damage_kaiba.gd); "original" es la mesa sin daño.
const DAMAGE_LOOKS := ["armor", "system", "original"]
var damage_look := "armor"
## Duelo de Yugi: la casilla brilla con el atributo de su monstruo (duel_attribute_glow.gd).
var attribute_glow := true
## Duelo de Yugi: panel de la carta y los LP (duel_card_panel.gd), y retratos junto a los LP.
const CARD_PANELS := ["sheet", "large", "original"]
var card_panel := "sheet"
## Duelo de Kaiba: piel de ese panel y de los LP (duel_kaiba_skin.gd); "steel" son los recuadros sencillos.
const PANEL_STYLES := ["classic", "steel", "hologram", "quantum"]
var panel_style := "classic"
var portraits := true
const DEFAULT_PORTRAIT := "2034"   # Mago Oscuro
var player_portrait := DEFAULT_PORTRAIT   # id interno de una carta u "own" (imagen del jugador)
## Yugi: cartas que se ganan por victoria; 0 = las del original (1 por duelo, 3 por match).
const PRIZE_CARDS := [0, 1, 2, 3, 4, 5]
var prize_cards := 0
## Yugi: cartas que se reciben al perder; 0 = ninguna, como el original.
var loss_cards := 0
## Yugi: los premios salen antes de entre las cartas que faltan en la coleccion.
var prize_new_first := false
## Yugi: mazos de la IA. Los del juego, todos, los nuevos y los del jugador, o los marcados uno a
## uno en la lista (RivalDecks.enabled).
const RIVAL_DECKS := ["original", "mixed", "new", "custom"]
var rival_decks := "original"
## Kaiba: los mazos que usa la IA. Los del juego, con su regla de siempre; todos y los del jugador, sin repetir el
## ultimo; o los marcados uno a uno en su estanteria (scenes/rival_cases/cases_data.gd).
const KAIBA_DECKS := ["original", "mixed", "custom"]
var kaiba_decks := "original"
var rival_hidden := false   # la lista no enseña las cartas de un deck hasta enfrentarlo
## Yugi: ventajas de la CPU original que se quitan (docs/TRAMPAS_DE_LA_CPU.md).
var fair_shuffle := false   # no sube las piezas de Exodia al barajar
var fair_hand := false      # Kaiba: no mira la mano del jugador para colocar sus contratrampas
var fair_blind := false     # no conoce los monstruos boca abajo del jugador
var fair_discard := false   # usa Card Destruction segun su propia mano
## Yugi: la CPU sabe jugar las cartas que el original desaprovecha (duel_ai.gd).
var smart_cards := false
## Kaiba: «Juego de Kaiba» en Estratega (game/duel/mind). Manda sobre los cuatro ajustes de arriba.
var strategist := false
## Kaiba: tienda de cartas (scenes/shop). En No, todo queda como en el original.
var card_shop := true
## Lo que se elige en su pestaña: por cuanto se multiplica lo que paga un duelo y, de cada animacion de
## compra (shop_fx_*.gd), su version y su velocidad.
const SHOP_MOTIONS := ["full", "short", "off"]
const SHOP_SPEEDS := {"slow": 0.7, "normal": 1.0, "fast": 1.5, "turbo": 2.2}
const SHOP_CHOICES := {
	"shop_credits": [1, 2, 3],
	"shop_print": SHOP_MOTIONS, "shop_print_speed": ["slow", "normal", "fast", "turbo"],
	"shop_vault": SHOP_MOTIONS, "shop_vault_speed": ["slow", "normal", "fast", "turbo"],
	"shop_case": SHOP_MOTIONS, "shop_case_speed": ["slow", "normal", "fast", "turbo"],
	"shop_refuse": ["full", "off"], "shop_refuse_speed": ["slow", "normal", "fast", "turbo"],
}
var shop_credits := 1
var shop_print := "full"    # carta normal: impresion laser
var shop_print_speed := "normal"
var shop_vault := "full"    # carta de 2.000: puerta blindada
var shop_vault_speed := "normal"
var shop_case := "full"     # mazo entero: maletin
var shop_case_speed := "normal"
var shop_refuse := "full"   # aviso de que no alcanza
var shop_refuse_speed := "normal"
var fullscreen_mode := Window.MODE_WINDOWED
var windowed_mode := Window.MODE_MAXIMIZED
var _refresh_clock := 0.0

func _ready() -> void:
	reload_preferences()
	apply_timing()

## Carga los ajustes de `name` ("" = Yugi).
func use_game(name: String) -> void:
	if name == "": name = "yugi"
	if name == game: return
	game = name
	reload_preferences()


## Seccion de content.cfg con los ajustes de un juego.
static func section_of(name: String) -> String:
	return "launcher" if name == "yugi" else "game_" + name


## El juego aun no tiene ajustes propios: usa una copia de los de Yugi.
func copied(name: String) -> bool:
	if name == "yugi": return false
	var config := ConfigFile.new()
	config.load(Paths.settings_path())
	return not config.has_section(section_of(name))


func reload_preferences() -> void:
	var config := ConfigFile.new()
	config.load(Paths.settings_path())
	if game != "yugi" and config.has_section(section_of(game)):
		# Los del juego tapan a los de Yugi solo en memoria; el resto del codigo lee [launcher].
		for key: String in config.get_section_keys(section_of(game)): config.set_value("launcher", key, config.get_value(section_of(game), key))
	aspect = str(config.get_value("launcher", "aspect", "overlay"))
	if aspect not in ASPECTS: aspect = "overlay"
	frame_rate = int(config.get_value("launcher", "fps", 0))
	if frame_rate not in FRAME_RATES: frame_rate = 0
	simulation_speed = float(config.get_value("launcher", "simulation_speed", 1.0))
	if simulation_speed not in [1.0, 2.0]: simulation_speed = 1.0
	fast_play = bool(config.get_value("launcher", "fast_play", false))
	improved_card_texts = bool(config.get_value("launcher", "improved_card_texts", false))
	centered_phase_bar = bool(config.get_value("launcher", "centered_phase_bar", true))
	card_context_menu = bool(config.get_value("launcher", "card_context_menu", true))
	modern_card_viewer = bool(config.get_value("launcher", "modern_card_viewer", true))
	fusion_menu = str(config.get_value("launcher", "fusion_menu", "console"))
	if fusion_menu not in FUSION_MENUS: fusion_menu = "console"
	hand_style = str(config.get_value("launcher", "hand_style", "master"))
	if hand_style not in HAND_STYLES: hand_style = "master"
	var preset: Dictionary = DuelGeometry.CUSTOM_PRESETS["master"]
	hand_size = float(config.get_value("launcher", "hand_size", preset["size"]))
	hand_tilt = float(config.get_value("launcher", "hand_tilt", preset["tilt"]))
	hand_height = float(config.get_value("launcher", "hand_height", preset["height"]))
	camera = str(config.get_value("launcher", "camera", "master"))
	if camera not in CAMERAS: camera = "master"
	camera_tilt = float(config.get_value("launcher", "camera_tilt", DuelCamera.CUSTOM_PRESETS["deep"]["tilt"]))
	camera_turn = float(config.get_value("launcher", "camera_turn", DuelCamera.CUSTOM_PRESETS["deep"]["turn"]))
	camera_shadow = bool(config.get_value("launcher", "camera_shadow", true))
	manual_zones = bool(config.get_value("launcher", "manual_zones", true))
	field_damage = bool(config.get_value("launcher", "field_damage", true))
	damage_look = str(config.get_value("launcher", "damage_look", "armor" if field_damage else "original"))
	if damage_look not in DAMAGE_LOOKS: damage_look = "armor"
	attribute_glow = bool(config.get_value("launcher", "attribute_glow", true))
	drag_cards = bool(config.get_value("launcher", "drag_cards", true))
	manual_draw = bool(config.get_value("launcher", "manual_draw", false))
	draw_style = str(config.get_value("launcher", "draw_style", "arc"))
	if draw_style not in DRAW_STYLES: draw_style = "arc"
	attack_style = str(config.get_value("launcher", "attack_style", "modern"))
	if attack_style not in ATTACK_STYLES: attack_style = "modern"
	attack_arrow = str(config.get_value("launcher", "attack_arrow", "lance"))
	if attack_arrow not in attack_arrows(): attack_arrow = attack_arrows()[0]
	monster_attacks = str(config.get_value("launcher", "monster_attacks", "auto"))
	if monster_attacks not in MONSTER_ATTACKS: monster_attacks = "auto"
	direct_look = str(config.get_value("launcher", "direct_look", "table"))
	if direct_look not in DIRECT_LOOKS: direct_look = "table"
	dragon_look = str(config.get_value("launcher", "dragon_look", "light"))
	if dragon_look not in DRAGON_LOOKS: dragon_look = "light"
	champion_look = str(config.get_value("launcher", "champion_look", "turn"))
	if champion_look not in CHAMPION_LOOKS: champion_look = "turn"
	body_look = str(config.get_value("launcher", "body_look", "figure"))
	if body_look not in BODY_LOOKS: body_look = "figure"
	deck_look = str(config.get_value("launcher", "deck_look", "block"))
	if deck_look not in DECK_LOOKS: deck_look = "block"
	land_look = str(config.get_value("launcher", "land_look", "natural"))
	if land_look not in LAND_LOOKS: land_look = "natural"
	table_depth = str(config.get_value("launcher", "table_depth", "deep"))
	if table_depth not in TABLE_DEPTHS: table_depth = "deep"
	land_life = str(config.get_value("launcher", "land_life", "full"))
	if land_life not in LAND_LIVES: land_life = "full"
	table_width = str(config.get_value("launcher", "table_width", "full"))
	if table_width not in TABLE_WIDTHS: table_width = "full"
	shake = str(config.get_value("launcher", "shake", "strong"))
	if shake not in SHAKES: shake = "strong"
	slam_force = int(config.get_value("launcher", "slam_force", 100))
	if slam_force not in SLAM_FORCES: slam_force = 100
	card_hop = bool(config.get_value("launcher", "card_hop", true))
	phase_split = bool(config.get_value("launcher", "phase_split", true))
	phase_look = str(config.get_value("launcher", "phase_look", "auto"))
	if phase_look not in PHASE_LOOKS: phase_look = "auto"
	millennium_eye = str(config.get_value("launcher", "millennium_eye", "full"))
	if millennium_eye not in MILLENNIUM_EYES: millennium_eye = "full"
	spell_style = str(config.get_value("launcher", "spell_style", "auto"))
	if spell_style not in SPELL_STYLES: spell_style = "auto"
	spell_look = str(config.get_value("launcher", "spell_look", "projector"))
	if spell_look not in SPELL_LOOKS: spell_look = "projector"
	trap_look = str(config.get_value("launcher", "trap_look", "center"))
	if trap_look not in TRAP_LOOKS: trap_look = "center"
	hole_look = str(config.get_value("launcher", "hole_look", "well"))
	if hole_look not in HOLE_LOOKS: hole_look = "well"
	effect_speed = str(config.get_value("launcher", "effect_speed", "normal"))
	if not EFFECT_SPEEDS.has(effect_speed): effect_speed = "normal"
	field_ambient = bool(config.get_value("launcher", "field_ambient", true))
	hover_aids = str(config.get_value("launcher", "hover_aids", "modern"))
	if hover_aids not in HOVER_AIDS: hover_aids = "modern"
	usable_cards = str(config.get_value("launcher", "usable_cards", "both"))
	if usable_cards not in USABLE_CARDS: usable_cards = "both"
	equip_link = str(config.get_value("launcher", "equip_link", "beam"))
	if equip_link not in equip_links(): equip_link = equip_links()[0]
	summon_marks = bool(config.get_value("launcher", "summon_marks", true))
	tribute_style = str(config.get_value("launcher", "tribute_style", "modern"))
	if tribute_style not in tribute_styles(): tribute_style = "modern"
	fusion_style = str(config.get_value("launcher", "fusion_style", "modern"))
	if fusion_style not in fusion_styles(): fusion_style = "modern"
	field = str(config.get_value("launcher", "field", "egyptian"))
	if field not in fields(): field = fields()[0]
	if Paths.cmdline_value("table") in fields(): field = Paths.cmdline_value("table")   # pruebas: --table=arena, sin cambiar la elegida
	card_panel = str(config.get_value("launcher", "card_panel", "sheet"))
	if card_panel not in CARD_PANELS: card_panel = "sheet"
	panel_style = str(config.get_value("launcher", "panel_style", "classic"))
	if panel_style not in PANEL_STYLES: panel_style = "classic"
	portraits = bool(config.get_value("launcher", "portraits", true))
	player_portrait = str(config.get_value("launcher", "player_portrait", DEFAULT_PORTRAIT))
	if player_portrait != "own" and not player_portrait.is_valid_int(): player_portrait = DEFAULT_PORTRAIT
	prize_cards = int(config.get_value("launcher", "prize_cards", 0))
	if prize_cards not in PRIZE_CARDS: prize_cards = 0
	loss_cards = int(config.get_value("launcher", "loss_cards", 0))
	if loss_cards not in PRIZE_CARDS: loss_cards = 0
	prize_new_first = bool(config.get_value("launcher", "prize_new_first", false))
	rival_decks = str(config.get_value("launcher", "rival_decks", "original"))
	if rival_decks not in RIVAL_DECKS: rival_decks = "original"
	kaiba_decks = str(config.get_value("launcher", "kaiba_decks", "original"))
	if kaiba_decks not in KAIBA_DECKS: kaiba_decks = "original"
	fair_shuffle = bool(config.get_value("launcher", "fair_shuffle", false))
	fair_hand = bool(config.get_value("launcher", "fair_hand", false))
	fair_blind = bool(config.get_value("launcher", "fair_blind", false))
	fair_discard = bool(config.get_value("launcher", "fair_discard", false))
	smart_cards = bool(config.get_value("launcher", "smart_cards", false))
	strategist = bool(config.get_value("launcher", "strategist", false))
	rival_hidden = bool(config.get_value("launcher", "rival_hidden", false))
	card_shop = bool(config.get_value("launcher", "card_shop", true))
	for key: String in SHOP_CHOICES:
		var fallback: Variant = 1 if key == "shop_credits" else "normal" if key.ends_with("_speed") else "full"
		var chosen: Variant = config.get_value("launcher", key, fallback)
		set(key, chosen if chosen in SHOP_CHOICES[key] else fallback)
	fullscreen_mode = int(config.get_value("launcher", "fullscreen_mode", Window.MODE_WINDOWED)) as Window.Mode
	if fullscreen_mode not in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]:
		fullscreen_mode = Window.MODE_WINDOWED
	windowed_mode = Window.MODE_WINDOWED if config.get_value("launcher", "windowed_mode", Window.MODE_MAXIMIZED) == Window.MODE_WINDOWED else Window.MODE_MAXIMIZED

## Colocacion de la mano del estilo elegido; vacia = original.
func hand_layout() -> Array:
	if hand_style == "custom": return DuelGeometry.custom_hand(hand_size, hand_tilt, hand_height)
	return DuelGeometry.HAND_STYLES.get(hand_style, [])

## Camara elegida para el duelo; vacia = mesa plana.
func camera_layout() -> Dictionary:
	var layout := {}
	if camera != "custom": layout = DuelCamera.fixed(camera)
	elif camera_tilt != 0.0 or camera_turn != 0.0: layout = DuelCamera.custom(camera_tilt, camera_turn, camera_shadow)
	return layout if layout.is_empty() else fit_camera(layout)

## Lo que Kaiba añade a una camara inclinada: la perspectiva exacta de las cartas y el ancho de la mesa.
func fit_camera(layout: Dictionary) -> Dictionary:
	if game == "kaiba" and aspect == "stretch" and table_width != "full": layout = DuelCamera.narrowed(layout, TABLE_WIDTHS[table_width])
	layout["exact"] = game == "kaiba"
	return layout

## Mesas entre las que elige el juego cargado.
func fields() -> Array:
	return KAIBA_FIELDS if game == "kaiba" else FIELDS

## Flechas de ataque y estilos de sacrificio y fusion del juego cargado.
func attack_arrows() -> Array:
	return KAIBA_ARROWS if game == "kaiba" else ATTACK_ARROWS

func tribute_styles() -> Array:
	return KAIBA_SUMMONS if game == "kaiba" else TRIBUTE_STYLES

func fusion_styles() -> Array:
	return KAIBA_SUMMONS if game == "kaiba" else FUSION_STYLES

## Barra de fases propia de Kaiba, o "" si van las fichas sencillas.
func phase_style() -> String:
	if game != "kaiba" or phase_look in ["split", "joined"]: return ""
	if phase_look != "auto": return phase_look
	return "capsule" if panel_style == "classic" or card_panel == "original" else "rail"

## Fichas a los lados del centro de la mesa y turno a la izquierda.
func phases_split() -> bool:
	return phase_look != "joined" if game == "kaiba" else phase_split

## Enlaces del equipo con su monstruo del juego cargado.
func equip_links() -> Array:
	return KAIBA_LINKS if game == "kaiba" else EQUIP_LINKS

## Bits de las opciones del duelo para los cambios de la CPU (DuelBase.FAIR_*). Kaiba no lleva
## las piezas de Exodia; a cambio, mira la mano del jugador para colocar sus contratrampas.
## La Estratega de Kaiba juega siempre limpio: lleva todos.
func fair_options() -> int:
	if game == "kaiba" and strategist:
		return DuelBase.FAIR_HAND | DuelBase.FAIR_BLIND | DuelBase.FAIR_DISCARD | DuelBase.FAIR_SMART | DuelBase.FAIR_MIND
	var own := (DuelBase.FAIR_HAND if fair_hand else 0) if game == "kaiba" else (DuelBase.FAIR_SHUFFLE if fair_shuffle else 0)
	return own | (DuelBase.FAIR_BLIND if fair_blind else 0) \
			| (DuelBase.FAIR_DISCARD if fair_discard else 0) | (DuelBase.FAIR_SMART if smart_cards else 0)

func save_preferences() -> void:
	var config := ConfigFile.new()
	config.load(Paths.settings_path())
	config.set_value("launcher", "aspect", aspect)
	config.set_value("launcher", "fps", frame_rate)
	config.set_value("launcher", "simulation_speed", simulation_speed)
	config.set_value("launcher", "fast_play", fast_play)
	config.set_value("launcher", "improved_card_texts", improved_card_texts)
	config.set_value("launcher", "centered_phase_bar", centered_phase_bar)
	config.set_value("launcher", "phase_split", phase_split)
	config.set_value("launcher", "phase_look", phase_look)
	config.set_value("launcher", "millennium_eye", millennium_eye)
	config.set_value("launcher", "card_context_menu", card_context_menu)
	config.set_value("launcher", "modern_card_viewer", modern_card_viewer)
	config.set_value("launcher", "fusion_menu", fusion_menu)
	config.set_value("launcher", "hand_style", hand_style)
	config.set_value("launcher", "hand_size", hand_size)
	config.set_value("launcher", "hand_tilt", hand_tilt)
	config.set_value("launcher", "hand_height", hand_height)
	config.set_value("launcher", "camera", camera)
	config.set_value("launcher", "camera_tilt", camera_tilt)
	config.set_value("launcher", "camera_turn", camera_turn)
	config.set_value("launcher", "camera_shadow", camera_shadow)
	config.set_value("launcher", "manual_zones", manual_zones)
	config.set_value("launcher", "field_damage", field_damage)
	config.set_value("launcher", "damage_look", damage_look)
	config.set_value("launcher", "attribute_glow", attribute_glow)
	config.set_value("launcher", "drag_cards", drag_cards)
	config.set_value("launcher", "manual_draw", manual_draw)
	config.set_value("launcher", "draw_style", draw_style)
	config.set_value("launcher", "attack_style", attack_style)
	config.set_value("launcher", "attack_arrow", attack_arrow)
	config.set_value("launcher", "monster_attacks", monster_attacks)
	config.set_value("launcher", "direct_look", direct_look)
	config.set_value("launcher", "dragon_look", dragon_look)
	config.set_value("launcher", "champion_look", champion_look)
	config.set_value("launcher", "body_look", body_look)
	config.set_value("launcher", "deck_look", deck_look)
	config.set_value("launcher", "land_look", land_look)
	config.set_value("launcher", "table_depth", table_depth)
	config.set_value("launcher", "land_life", land_life)
	config.set_value("launcher", "table_width", table_width)
	config.set_value("launcher", "shake", shake)
	config.set_value("launcher", "slam_force", slam_force)
	config.set_value("launcher", "card_hop", card_hop)
	config.set_value("launcher", "spell_style", spell_style)
	config.set_value("launcher", "spell_look", spell_look)
	config.set_value("launcher", "trap_look", trap_look)
	config.set_value("launcher", "hole_look", hole_look)
	config.set_value("launcher", "effect_speed", effect_speed)
	config.set_value("launcher", "field_ambient", field_ambient)
	config.set_value("launcher", "hover_aids", hover_aids)
	config.set_value("launcher", "usable_cards", usable_cards)
	config.set_value("launcher", "equip_link", equip_link)
	config.set_value("launcher", "summon_marks", summon_marks)
	config.set_value("launcher", "tribute_style", tribute_style)
	config.set_value("launcher", "fusion_style", fusion_style)
	if field != Paths.cmdline_value("table"): config.set_value("launcher", "field", field)
	config.set_value("launcher", "card_panel", card_panel)
	config.set_value("launcher", "panel_style", panel_style)
	config.set_value("launcher", "portraits", portraits)
	config.set_value("launcher", "player_portrait", player_portrait)
	config.set_value("launcher", "prize_cards", prize_cards)
	config.set_value("launcher", "loss_cards", loss_cards)
	config.set_value("launcher", "prize_new_first", prize_new_first)
	config.set_value("launcher", "rival_decks", rival_decks)
	config.set_value("launcher", "kaiba_decks", kaiba_decks)
	config.set_value("launcher", "fair_shuffle", fair_shuffle)
	config.set_value("launcher", "fair_hand", fair_hand)
	config.set_value("launcher", "fair_blind", fair_blind)
	config.set_value("launcher", "fair_discard", fair_discard)
	config.set_value("launcher", "smart_cards", smart_cards)
	config.set_value("launcher", "strategist", strategist)
	config.set_value("launcher", "rival_hidden", rival_hidden)
	config.set_value("launcher", "card_shop", card_shop)
	for key: String in SHOP_CHOICES: config.set_value("launcher", key, get(key))
	if game != "yugi":
		# Los de este juego van a su seccion; los de Yugi se quedan como estaban en disco.
		var disk := ConfigFile.new()
		disk.load(Paths.settings_path())
		for key: String in config.get_section_keys("launcher"):
			if key in GLOBAL_KEYS: continue
			config.set_value(section_of(game), key, config.get_value("launcher", key))
			if disk.has_section_key("launcher", key): config.set_value("launcher", key, disk.get_value("launcher", key))
			else: config.erase_section_key("launcher", key)
	var error := config.save(Paths.settings_path())
	if error != OK: push_error("No se pudieron guardar los ajustes: " + error_string(error))
	apply_timing()

func toggle_fullscreen(window: Window) -> void:
	if window.mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]:
		set_display_mode(window, windowed_mode)
	else:
		set_display_mode(window, Window.MODE_FULLSCREEN)

func set_display_mode(window: Window, mode: Window.Mode) -> void:
	var fullscreen := mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	if fullscreen and window.mode in [Window.MODE_WINDOWED, Window.MODE_MAXIMIZED]:
		windowed_mode = window.mode
	window.mode = mode
	if OS.has_feature("mobile") or DisplayServer.get_name() == "headless":
		return
	fullscreen_mode = mode if fullscreen else Window.MODE_WINDOWED
	var config := ConfigFile.new()
	config.load(Paths.settings_path())
	config.set_value("launcher", "fullscreen_mode", fullscreen_mode)
	config.set_value("launcher", "windowed_mode", windowed_mode)
	var error := config.save(Paths.settings_path())
	if error != OK: push_error("No se pudo guardar el modo de pantalla: " + error_string(error))

func gameplay_aspect() -> int:
	return Window.CONTENT_SCALE_ASPECT_IGNORE if aspect == "stretch" else Window.CONTENT_SCALE_ASPECT_KEEP

func display_fps() -> int:
	if DisplayServer.get_name() == "headless": return 60
	var rate := DisplayServer.screen_get_refresh_rate(get_window().current_screen)
	return roundi(rate) if rate > 0.0 else 60

## Tope del modo Display. En moviles solo manda VSync: las pantallas adaptativas (90/120 Hz)
## informan la frecuencia del momento, a menudo 60 al arrancar, y fijar ese tope impedia que el
## sistema subiera a 120 Hz. El renderer GL de Android no vota frecuencia (Swappy es solo Vulkan).
func monitor_fps_cap() -> int:
	return 0 if OS.has_feature("mobile") else display_fps()

## --max-fps en la linea de comandos (cotejos con el original a 30 Hz) manda sobre la
## preferencia del launcher. Godot consume ese argumento (no sale en get_cmdline_args) y el
## proyecto no fija max_fps: si ya vale algo al arrancar, viene de la linea de comandos.
var _cmdline_max_fps := Engine.max_fps

func _cmdline_timing() -> bool:
	return _cmdline_max_fps > 0

func apply_timing() -> void:
	if _cmdline_timing(): return
	Engine.max_fps = monitor_fps_cap() if frame_rate == 0 else frame_rate
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if frame_rate == 0 else DisplayServer.VSYNC_DISABLED)

func _process(delta: float) -> void:
	# Cambiar de monitor tambien actualiza el limite del modo Display.
	_refresh_clock += delta
	if _refresh_clock >= 1.0:
		_refresh_clock = 0.0
		if frame_rate == 0 and not _cmdline_timing(): Engine.max_fps = monitor_fps_cap()
