extends Node2D
## Ventana digital para elegir cartas (duelo de Kaiba en PC; no existe en el original): Monster Reborn,
## busquedas en el mazo, ordenar cartas... Todas se ven a la vez: el tamaño se ajusta a cuantas haya y
## crece la señalada. Sustituye a duel_list_window.gd y habla igual con el motor: la entrada elegida con
## f4073a0, las marcas con f407540 y el cierre con list_close() y list_gone(). duel_fusion_menu.gd hereda de ella.
## Coordenadas del tablero (800x600); el panel de detalle (x < 230) queda siempre a la vista.
## Las laminas salen de tools/duel_menu_kaiba.py, a SCALE pixeles por unidad y con PAD de margen.

const Art := preload("res://scenes/duel/duel_panel_art.gd")
const Digital := preload("res://scenes/duel/duel_digital.gd")
const FILE := "res://assets/panel/kaiba_menu_%s.webp"
const SCALE := 3.0
const PAD := 14.0
const PARTS := {"socket": Rect2(20, 20, 217, 68), "button": Rect2(270, 20, 146, 34), "arrow": Rect2(450, 20, 24, 24),
	"slot_on": Rect2(20, 120, 60, 80), "slot_off": Rect2(110, 120, 60, 80), "own": Rect2(200, 120, 60, 60), "rival": Rect2(290, 120, 60, 60)}
const DETAIL_EDGE := 230.0
const RATIO := 200.0 / 290.0        # ancho de una carta por unidad de alto
const WINDOW := Rect2(262, 64, 526, 420)
const HONEYCOMB := 12.0 * 1.7320508 # al acortar la ventana se quitan filas enteras del panal
const ROOM := Vector2(498, 368)     # sitio para las cartas dentro de la ventana mas alta
const FEW := 7                      # hasta aqui, una sola fila grande
const CYAN := Color("39c6ff")
const GREEN := Color("39ffa8")
const OWN := Color("5dc8ff")
const RIVAL := Color("ff7a8a")
const INK := Color("eafaff")
const SOFT := Color("9fd8ff")
const OPEN_SECONDS := 0.14
const FLASH_SECONDS := 0.26
const PEEK_SECONDS := 0.18          # clic derecho mantenido: se ve la mesa
## Bits de origen de f407440, en el orden de ORIGINS.
const ORIGINS := ["hand", "deck", "grave", "fusion", "banish"]
const FROM_RIVAL := 0x400

## Avisos del motor («Selecciona en la lista...») que siempre preceden a una de estas listas: con esta
## ventana se aceptan solos (normal_duel._show_dialog) y su encargo pasa a la cabecera. "" = la de siempre.
const NOTICES := {0x16: "to_hand", 0x19: "to_field", 0x1a: "to_field", 0x1b: "to_grave", 0x20: "", 0x21: "", 0x25: "to_banish", 0x2c: "to_banish",
	0x2b: "", 0x30: "to_field", 0x33: "to_hand", 0x37: "to_hand", 0x3c: "to_hand", 0x4c: "to_deck", 0x4d: "to_hand", 0x4e: "to_deck",
	0x51: "to_banish", 0x58: "to_hand", 0x5a: "to_grave", 0x5e: "", 0xa4: "", 0xd7: "to_banish", 0xd9: "to_banish",
	0xee: "to_field", 0xef: "to_set", 0xf0: "to_field", 0xf5: ""}

const TEXTS := {
	"s": {"to_field": "Elige el monstruo que invocas", "to_set": "Elige el monstruo que colocas", "to_hand": "Elige la carta que va a tu mano", "to_deck": "Elige la carta que vuelve al mazo", "to_banish": "Elige la carta que retiras del juego", "to_grave": "Elige la carta que va al Cementerio",
		"one": "Haz clic en una carta", "monster": "Haz clic en un monstruo", "many": "Elige %d, en orden", "look": "Clic fuera para cerrar",
		"pick": "Elige una carta", "order": "Ordena las cartas", "deck": "Mazo del rival", "mine": "Tuyo", "his": "Rival", "cards": ["%d carta", "%d cartas"],
		"own": ["Tu mano", "Tu mazo", "Tu cementerio", "Tu mazo de fusión", "Tus excluidas"], "rival": ["Mano del rival", "Mazo del rival", "Cementerio del rival", "Fusiones del rival", "Excluidas del rival"],
		"short": ["Mano", "Mazo", "Cementerio", "Fusión", "Excluida"], "field": "Campo", "fusion": "FUSIÓN", "summon": "Elige el monstruo que quieres invocar",
		"reactor": "Elige el monstruo de Fusión", "fuse": "FUSIONAR", "ready": "Listo", "peek": "Mantén clic derecho para ver la mesa", "tap": "Clic en la carta para fusionar · Mantén clic derecho para ver la mesa",
		"materials": "Elige %d materiales", "again": "Clic derecho: empezar de nuevo"},
	"e": {"to_field": "Choose the monster to summon", "to_set": "Choose the monster to set", "to_hand": "Choose the card to add to your hand", "to_deck": "Choose the card to return to the Deck", "to_banish": "Choose the card to remove from play", "to_grave": "Choose the card to send to the Graveyard",
		"one": "Click a card", "monster": "Click a monster", "many": "Choose %d, in order", "look": "Click outside to close",
		"pick": "Choose a card", "order": "Order the cards", "deck": "Opponent's Deck", "mine": "Yours", "his": "Rival", "cards": ["%d card", "%d cards"],
		"own": ["Your hand", "Your Deck", "Your Graveyard", "Your Fusion Deck", "Your removed cards"], "rival": ["Opponent's hand", "Opponent's Deck", "Opponent's Graveyard", "Opponent's Fusion Deck", "Opponent's removed cards"],
		"short": ["Hand", "Deck", "Graveyard", "Fusion", "Removed"], "field": "Field", "fusion": "FUSION", "summon": "Choose the monster to summon",
		"reactor": "Choose the Fusion Monster", "fuse": "FUSE", "ready": "Ready", "peek": "Hold right click to see the field", "tap": "Click the card to fuse · Hold right click to see the field",
		"materials": "Choose %d materials", "again": "Right click: start over"},
	"g": {"to_field": "Wähle das Monster zum Beschwören", "to_set": "Wähle das Monster zum Setzen", "to_hand": "Wähle die Karte für deine Hand", "to_deck": "Wähle die Karte für dein Deck", "to_banish": "Wähle die Karte zum Entfernen", "to_grave": "Wähle die Karte für den Friedhof",
		"one": "Klicke auf eine Karte", "monster": "Klicke auf ein Monster", "many": "Wähle %d der Reihe nach", "look": "Außerhalb klicken zum Schließen",
		"pick": "Wähle eine Karte", "order": "Karten ordnen", "deck": "Gegnerisches Deck", "mine": "Deine", "his": "Gegner", "cards": ["%d Karte", "%d Karten"],
		"own": ["Deine Hand", "Dein Deck", "Dein Friedhof", "Dein Fusionsdeck", "Deine entfernten Karten"], "rival": ["Gegnerische Hand", "Gegnerisches Deck", "Gegnerischer Friedhof", "Gegnerisches Fusionsdeck", "Entfernte Karten (Gegner)"],
		"short": ["Hand", "Deck", "Friedhof", "Fusion", "Entfernt"], "field": "Feld", "fusion": "FUSION", "summon": "Wähle das Monster für die Beschwörung",
		"reactor": "Wähle das Fusionsmonster", "fuse": "FUSION", "ready": "Bereit", "peek": "Rechtsklick halten: Feld ansehen", "tap": "Karte anklicken zum Fusionieren · Rechtsklick halten: Feld ansehen",
		"materials": "Wähle %d Materialien", "again": "Rechtsklick: neu beginnen"},
	"f": {"to_field": "Choisissez le monstre à invoquer", "to_set": "Choisissez le monstre à poser", "to_hand": "Choisissez la carte à ajouter à votre main", "to_deck": "Choisissez la carte à remettre dans le Deck", "to_banish": "Choisissez la carte à retirer du jeu", "to_grave": "Choisissez la carte à envoyer au Cimetière",
		"one": "Cliquez sur une carte", "monster": "Cliquez sur un monstre", "many": "Choisissez-en %d, dans l’ordre", "look": "Cliquez à l’extérieur pour fermer",
		"pick": "Choisissez une carte", "order": "Classez les cartes", "deck": "Deck adverse", "mine": "À vous", "his": "Rival", "cards": ["%d carte", "%d cartes"],
		"own": ["Votre main", "Votre Deck", "Votre Cimetière", "Votre Deck Fusion", "Vos cartes retirées"], "rival": ["Main adverse", "Deck adverse", "Cimetière adverse", "Deck Fusion adverse", "Cartes adverses retirées"],
		"short": ["Main", "Deck", "Cimetière", "Fusion", "Retirée"], "field": "Terrain", "fusion": "FUSION", "summon": "Choisissez le monstre à invoquer",
		"reactor": "Choisissez le Monstre de Fusion", "fuse": "FUSIONNER", "ready": "Prêt", "peek": "Maintenez le clic droit pour voir le terrain", "tap": "Cliquez sur la carte pour fusionner · Clic droit maintenu : voir le terrain",
		"materials": "Choisissez %d matériaux", "again": "Clic droit : recommencer"},
	"i": {"to_field": "Scegli il mostro da evocare", "to_set": "Scegli il mostro da posizionare", "to_hand": "Scegli la carta da aggiungere alla mano", "to_deck": "Scegli la carta da rimettere nel Deck", "to_banish": "Scegli la carta da rimuovere dal gioco", "to_grave": "Scegli la carta da mandare al Cimitero",
		"one": "Fai clic su una carta", "monster": "Fai clic su un mostro", "many": "Scegline %d, in ordine", "look": "Clic all’esterno per chiudere",
		"pick": "Scegli una carta", "order": "Ordina le carte", "deck": "Deck avversario", "mine": "Tuo", "his": "Rivale", "cards": ["%d carta", "%d carte"],
		"own": ["La tua mano", "Il tuo Deck", "Il tuo Cimitero", "Il tuo Deck Fusione", "Le tue carte rimosse"], "rival": ["Mano avversaria", "Deck avversario", "Cimitero avversario", "Deck Fusione avversario", "Carte rimosse avversarie"],
		"short": ["Mano", "Deck", "Cimitero", "Fusione", "Rimossa"], "field": "Campo", "fusion": "FUSIONE", "summon": "Scegli il mostro da evocare",
		"reactor": "Scegli il Mostro Fusione", "fuse": "FONDI", "ready": "Pronto", "peek": "Tieni premuto il clic destro per vedere il campo", "tap": "Clic sulla carta per fondere · Clic destro premuto: vedi il campo",
		"materials": "Scegli %d materiali", "again": "Clic destro: ricomincia"},
	"j": {"to_field": "召喚するモンスターを選択", "to_set": "セットするモンスターを選択", "to_hand": "手札に加えるカードを選択", "to_deck": "デッキに戻すカードを選択", "to_banish": "除外するカードを選択", "to_grave": "墓地へ送るカードを選択",
		"one": "カードをクリック", "monster": "モンスターをクリック", "many": "順番に%d枚選択", "look": "外側をクリックで閉じる",
		"pick": "カードを選択", "order": "カードの並べ替え", "deck": "相手のデッキ", "mine": "自分", "his": "相手", "cards": ["%d枚", "%d枚"],
		"own": ["自分の手札", "自分のデッキ", "自分の墓地", "自分の融合デッキ", "自分の除外カード"], "rival": ["相手の手札", "相手のデッキ", "相手の墓地", "相手の融合デッキ", "相手の除外カード"],
		"short": ["手札", "デッキ", "墓地", "融合", "除外"], "field": "フィールド", "fusion": "融合", "summon": "召喚するモンスターを選択",
		"reactor": "融合モンスターを選択", "fuse": "融合する", "ready": "準備完了", "peek": "右クリック長押しでフィールドを表示", "tap": "カードをクリックで融合・右クリック長押しでフィールドを表示",
		"materials": "融合素材を%d体選択", "again": "右クリック：選び直す"},
}

static var _textures := {}

var duel: Duel
var scene: Node
var notice := -1                   # aviso que se salto al abrirla (NOTICES)
var mode := 1                       # 0 mirar, 1 elegir una, 2 y 3 marcar varias en orden
var limit := 1                      # cartas que hay que marcar en los modos 2 y 3
## {"i": entrada del motor, "id", "card", "rival", "origin": indice de ORIGINS o -1}
var _entries: Array[Dictionary] = []
var _cells: Array[Rect2] = []       # sitio de cada una de _entries
var _frames: Array[Dictionary] = [] # recuadros por dueño: {"rect", "title", "count", "rival"}
var _window := WINDOW
var _title := ""
var _hint := ""
var _hovered := -1
var _shown := -1                    # la ultima señalada, mientras encoge
var _grow := 0.0
var _marks := 0
var _pointer := Vector2(-1, -1)
var _fade := 0.0
var _time := 0.0
var _closing := false
var _answer := -1                   # respuesta decidida: destello y cierre
var _flash := 0.0
var _peek := -1.0                   # segundos con el clic derecho pulsado; -1 = suelto
var _veil := 0.0                    # 1 = ventana apartada para ver la mesa
var _texts: Dictionary


static func handles(info: Dictionary) -> bool:
	return int(info.get("loc", 0)) == -1 or (int(info.get("mode", 0)) == 0 and int(info.get("loc", 0)) == DuelMem.LOC_DECK)


static func texts() -> Dictionary:
	return TEXTS.get(Assets.lang, TEXTS["e"])


static func sheet(name: String) -> Texture2D:
	if not _textures.has(name):
		var image := Image.new()
		if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(FILE % name)) != OK:
			push_error("No se pudo cargar %s" % (FILE % name))
			return null
		image.generate_mipmaps()
		_textures[name] = ImageTexture.create_from_image(image)
	return _textures[name]


static func release() -> void:
	_textures.clear()


func setup(scene_node: Node, the_duel: Duel) -> void:
	scene = scene_node
	duel = the_duel
	mode = int(duel.list_open.get("mode", 1))
	_texts = texts()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	z_index = 3000                  # sobre la presentacion; el cursor va en 4000
	modulate.a = 0.0
	for i in duel.f4073e0():
		var index := duel.f4073f0(i)
		var id: int = duel.cards.id_of(index) if index != 0 else -1
		var bits := duel.f407440(i)
		var origin := -1
		for k in ORIGINS.size():
			if bits & (1 << k): origin = k
		_entries.append({"i": i, "id": id, "card": CardDB.by_id(id) if id >= 0 else {}, "rival": bits & FROM_RIVAL != 0, "origin": origin})
	limit = mini(_entries.size(), int(duel.list_open.get("selection_limit", 5))) if mode >= 2 else 1
	if scene != null and "_pointer_pos" in scene: _pointer = scene._pointer_pos
	_prepare()


# --- colocacion ---------------------------------------------------------------------------------

func _prepare() -> void:
	var source := int(duel.list_open.get("card", -1))
	_title = _name_of(CardDB.by_id(source)).to_upper() if mode == 1 else ""
	if _title == "": _title = str(_texts[["deck", "pick", "order", "order"][clampi(mode, 0, 3)]]).to_upper()
	var monsters := not _entries.is_empty() and _entries.all(func(e: Dictionary) -> bool: return _is_monster(e))
	_hint = [_texts["look"], _texts["monster" if monsters else "one"], _texts["many"], _texts["many"]][clampi(mode, 0, 3)]
	if mode >= 2: _hint = _hint % limit
	elif mode == 1 and str(NOTICES.get(notice, "")) != "": _hint = _texts[NOTICES[notice]]
	# En los modos 2 y 3 el orden de las cartas es la respuesta: se quedan como estan.
	if mode < 2: _entries.sort_custom(_before)
	_arrange()


func _before(a: Dictionary, b: Dictionary) -> bool:
	if _group(a) != _group(b): return _group(a) < _group(b)
	if _entries.size() > FEW:
		var ka := _rank(a)
		var kb := _rank(b)
		if ka != kb: return ka < kb
	return a["i"] < b["i"]


static func _group(entry: Dictionary) -> int:
	return int(entry["rival"]) * 10 + int(entry["origin"])


## Monstruos de mas a menos ATK, magias, trampas y las ocultas.
static func _rank(entry: Dictionary) -> int:
	var card: Dictionary = entry["card"]
	var kind := ["monster", "spell", "trap"].find(str(card.get("category", "?")))
	if kind < 0: return 90000
	return kind * 10000 + (9999 - int(card.get("atk", 0)) if kind == 0 else 0)


static func _is_monster(entry: Dictionary) -> bool:
	return str(entry["card"].get("category", "")) == "monster"


static func _name_of(card: Dictionary) -> String:
	return CardDB.text(card, "names").strip_edges() if not card.is_empty() else ""


## Alto de carta mas grande con el que caben todas, y con el sus casillas.
func _arrange() -> void:
	var groups: Array = []          # [clave, primera, cuantas]
	for i in _entries.size():
		var key := _group(_entries[i])
		if mode >= 2: key = 0
		if groups.is_empty() or groups[-1][0] != key: groups.append([key, i, 0])
		groups[-1][2] += 1
	var framed := groups.size() > 1 and _entries.size() > FEW
	var few := _entries.size() <= FEW
	var tagged := few and not _entries.is_empty() and _tag(_entries[0]) != ""
	if not framed: groups = [[0, 0, _entries.size()]]
	var wide := ROOM.x - (18.0 if framed else 0.0)
	var tall := 122.0
	var columns := 1
	var used := 0.0
	while true:
		var step := _step(tall, few, tagged)
		columns = maxi(int((wide + step.x - tall * RATIO) / step.x), 1)
		used = -7.0 if framed else 0.0
		for group: Array in groups: used += ceilf(group[2] / float(columns)) * step.y + (36.0 if framed else 0.0)
		if tall <= 30.0 or (used <= ROOM.y and (not few or columns >= _entries.size())): break
		tall -= 1.0
	var cut := floorf((WINDOW.size.y - 52.0 - used) / HONEYCOMB) * HONEYCOMB
	_window = Rect2(WINDOW.position + Vector2(0, roundf(maxf(cut, 0.0) * 0.45)), WINDOW.size - Vector2(0, maxf(cut, 0.0)))
	var y := _window.position.y + 34.0 + (_window.size.y - 43.0 - used) / 2.0
	var step := _step(tall, few, tagged)
	var middle := _window.get_center().x
	_cells.resize(_entries.size())
	_frames.clear()
	for group: Array in groups:
		if framed:
			var first: Dictionary = _entries[group[1]]
			var rows := ceilf(group[2] / float(columns))
			_frames.append({"rect": Rect2(_window.position.x + 15, y, _window.size.x - 30, rows * step.y + 29.0), "rival": first["rival"], "count": group[2],
				"title": _texts["rival" if first["rival"] else "own"][maxi(first["origin"], 0)]})
			y += 24.0
		for k: int in group[2]:
			var row := k / columns
			var line := columns if group[2] > columns else int(group[2])   # la ultima fila, alineada con las demas
			var at := Vector2(middle + (k % columns - (line - 1) / 2.0) * step.x, y + row * step.y + tall / 2.0 + (4.0 if few else 1.0))
			_cells[group[1] + k] = Rect2(at - Vector2(tall * RATIO, tall) / 2.0, Vector2(tall * RATIO, tall))
		y += ceilf(group[2] / float(columns)) * step.y + (12.0 if framed else 0.0)


## Separacion entre cartas de alto `tall`, con sitio para sus cifras debajo.
static func _step(tall: float, few: bool, tagged: bool) -> Vector2:
	return Vector2(tall * RATIO + (14.0 if few else clampf(tall * 0.1, 3.5, 9.0)), tall + ((42.0 if tagged else 26.0) if few else 15.0))


# --- entrada ------------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if duel == null: return
	if event is InputEventMouseMotion:
		_track(event.position)
		_point()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		_track(event.position)
		var wheel: bool = event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]
		# La rueda sobre el panel de detalle sigue desplazando la descripcion de la carta.
		if wheel and _pointer.x < DETAIL_EDGE: return
		get_viewport().set_input_as_handled()
		if event.button_index == MOUSE_BUTTON_RIGHT:
			var brief := _peek >= 0.0 and _peek < PEEK_SECONDS
			_peek = 0.0 if event.pressed else -1.0
			if not event.pressed and brief and _ready_to_answer(): _back()
		elif event.pressed and _ready_to_answer() and _veil == 0.0:
			_point()
			if event.button_index == MOUSE_BUTTON_LEFT: _click()
			elif wheel: _wheel(-1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
	elif event is InputEventKey and event.pressed:
		var input := preload("res://core/duel_input.gd")
		var groups: int = input.slots(event, "kaiba")
		if groups == 0: return
		get_viewport().set_input_as_handled()
		if not _ready_to_answer(): return
		# Grupos de FUN_00538770: 1-4 direcciones, 6 decidir y cancelar.
		if groups & (1 << input.cancel_slot("kaiba")):
			if not event.echo: _back()
		elif groups & (1 << 6):
			if not event.echo: _accept()
		elif groups & (1 << 1): _move(Vector2.UP)
		elif groups & (1 << 2): _move(Vector2.DOWN)
		elif groups & (1 << 3): _move(Vector2.LEFT)
		elif groups & (1 << 4): _move(Vector2.RIGHT)


func _ready_to_answer() -> bool:
	return not _closing and _answer < 0 and _fade >= 1.0


## El cursor del juego lo dibuja la escena, que no recibe el raton mientras la ventana esta abierta.
func _track(at: Vector2) -> void:
	_pointer = at
	if scene != null and "_pointer_pos" in scene:
		scene._pointer_pos = at
		scene._refresh_cursor(true)


func _point() -> void:
	if _answer >= 0: return
	var found := -1
	for i in _cells.size():
		if _cells[i].grow(1.5).has_point(_pointer): found = i
	_select(found)


func _select(i: int) -> void:
	if i == _hovered: return
	_hovered = i
	if i < 0: return
	_shown = i
	_grow = 0.0
	_preview(int(_entries[i]["id"]))


func _preview(id: int) -> void:
	if scene != null: scene._set_preview(id)


## La mas cercana en esa direccion.
func _move(way: Vector2) -> void:
	if _cells.is_empty(): return
	if _hovered < 0: return _select(0)
	var from := _cells[_hovered].get_center()
	var best := -1
	var least := INF
	for i in _cells.size():
		var off := _cells[i].get_center() - from
		var ahead := off.dot(way)
		if ahead < 2.0: continue
		var cost := ahead + absf(off.dot(way.orthogonal())) * 3.0
		if cost < least:
			least = cost
			best = i
	if best >= 0: _select(best)


func _wheel(_step_by: int) -> void:
	pass


func _click() -> void:
	if _hovered >= 0: _accept()
	elif mode == 0 and _pointer.x >= DETAIL_EDGE and not _window.has_point(_pointer): _close(0)


func _accept() -> void:
	if _hovered < 0 or mode == 0: return
	var i: int = _entries[_hovered]["i"]
	if mode == 1: return _choose(i)
	if duel.f407570(i) != 0: return
	_marks += 1
	duel.f407540(i, _marks)
	if _marks >= limit: _settle(1)


## Clic derecho corto o cancelar: cierra si solo se mira, o quita la ultima marca. Elegir una carta es
## obligatorio, como en el original.
func _back() -> void:
	if mode == 0: return _close(0)
	if _marks == 0: return
	for k in duel.f4073e0():
		if duel.f407570(k) == _marks:
			duel.f407540(k, 0)
			_marks -= 1
			return


func _choose(i: int) -> void:
	duel.f4073a0(i)
	_settle(i)


func _settle(value: int) -> void:
	_answer = value
	_flash = 0.0


func _close(value: int) -> void:
	if _closing: return
	_closing = true
	duel.list_close(value)


func _process(delta: float) -> void:
	if duel == null: return
	_time += delta
	_fade = move_toward(_fade, 0.0 if _closing else 1.0, delta / OPEN_SECONDS)
	if _peek >= 0.0: _peek += delta
	_veil = move_toward(_veil, 1.0 if _peek >= PEEK_SECONDS and _answer < 0 else 0.0, delta / 0.12)
	modulate.a = _fade * (1.0 - _veil)
	_grow = move_toward(_grow, 1.0 if _hovered >= 0 else 0.0, delta / 0.09)
	if _answer >= 0 and not _closing:
		_flash += delta / FLASH_SECONDS
		if _flash >= 1.0: _close(_answer)
	queue_redraw()
	if _closing and _fade <= 0.0:
		duel.list_gone()
		duel = null
		if scene != null:
			scene._hover_card = scene._hit_card(_pointer)
			scene._refresh_cursor(true)
		queue_free()


# --- dibujo -------------------------------------------------------------------------------------

func _draw() -> void:
	if duel == null: return
	_shade(0.5)
	_zoom_in(self)
	_draw_window()
	for frame: Dictionary in _frames: _draw_frame(frame)
	for i in _entries.size():
		if i != _shown or _grow <= 0.0: _draw_entry(i, _cells[i], 0.0)
	if _shown >= 0 and _grow > 0.0: _draw_entry(_shown, _grown(_shown), _grow)


func _shade(power: float) -> void:
	draw_rect(Rect2(DETAIL_EDGE, 0, 800 - DETAIL_EDGE, 600), Color(0.0, 0.012, 0.03, power))


## Al abrirse la ventana llega desde un poco mas atras.
func _zoom_in(canvas: CanvasItem) -> void:
	var k := 1.0 - 0.05 * (1.0 - _fade) * (1.0 - _fade)
	canvas.draw_set_transform(_window.get_center() * (1.0 - k), 0.0, Vector2(k, k))


## La lamina se corta por la mitad y el trozo de arriba se funde sobre el de abajo.
func _draw_window() -> void:
	var texture := sheet("window")
	var full := WINDOW.size.y + PAD * 2.0
	var box := _window.grow(PAD)
	var low := roundf(box.size.y / 2.0)
	draw_texture_rect_region(texture, Rect2(box.position.x, box.end.y - low, box.size.x, low), Rect2(0, (full - low) * SCALE, box.size.x * SCALE, low * SCALE))
	var top := box.size.y - low
	var blend := 16.0 if box.size.y < full - 1.0 else 0.0
	draw_texture_rect_region(texture, Rect2(box.position, Vector2(box.size.x, top)), Rect2(0, 0, box.size.x * SCALE, top * SCALE))
	if blend > 0.0:
		var a := Vector2(box.position.x, box.position.y + top)
		var u := top / full
		var v := (top + blend) / full
		draw_primitive(PackedVector2Array([a, a + Vector2(box.size.x, 0), a + Vector2(box.size.x, blend), a + Vector2(0, blend)]),
			PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0), Color(1, 1, 1, 0)]),
			PackedVector2Array([Vector2(0, u), Vector2(1, u), Vector2(1, v), Vector2(0, v)]), texture)
	_draw_heading(self, _title, _hint)


func _draw_heading(canvas: CanvasItem, title: String, hint: String) -> void:
	var y := _window.position.y + 17.0
	var room := _window.size.x - 116.0
	var used: float = Art.label(canvas, hint, Vector2(_window.end.x - 56, y), 10, SOFT, 1.0)
	Art.label(canvas, title, Vector2(_window.position.x + 58, y), 14, INK, 0.0, room - used - 12.0, 9)


func _draw_frame(frame: Dictionary) -> void:
	var rect: Rect2 = frame["rect"]
	var tone := RIVAL if frame["rival"] else OWN
	patch(self, "rival" if frame["rival"] else "own", rect)
	Art.label(self, frame["title"], rect.position + Vector2(12, 12), 11, tone)
	Art.label(self, _texts["cards"][int(frame["count"] != 1)] % frame["count"], Vector2(rect.end.x - 12, rect.position.y + 12), 9, Color("8fb8dc"), 1.0)


## Pieza de la lamina con esquinas fijas y centro estirado.
static func patch(canvas: CanvasItem, name: String, rect: Rect2) -> void:
	var from: Rect2 = PARTS[name]
	var corner := 12.0
	var edge := corner + PAD
	var source := Rect2(from.position, from.size + Vector2(PAD, PAD) * 2.0)
	var place := rect.grow(PAD)
	var ax := [0.0, edge, source.size.x - edge, source.size.x]
	var ay := [0.0, edge, source.size.y - edge, source.size.y]
	var bx := [0.0, edge, place.size.x - edge, place.size.x]
	var by := [0.0, edge, place.size.y - edge, place.size.y]
	for y in 3:
		for x in 3:
			canvas.draw_texture_rect_region(sheet("parts"), Rect2(place.position + Vector2(bx[x], by[y]), Vector2(bx[x + 1] - bx[x], by[y + 1] - by[y])),
				Rect2((source.position + Vector2(ax[x], ay[y])) * SCALE, Vector2(ax[x + 1] - ax[x], ay[y + 1] - ay[y]) * SCALE))


## Pieza entera con su centro en `at`.
static func part(canvas: CanvasItem, name: String, at: Vector2, size := 1.0, tint := Color.WHITE, flip := false) -> void:
	var from: Rect2 = PARTS[name]
	var whole := from.size + Vector2(PAD, PAD) * 2.0
	canvas.draw_texture_rect_region(sheet("parts"), Rect2(at - whole * size / 2.0, whole * size * Vector2(-1.0 if flip else 1.0, 1)), Rect2(from.position * SCALE, whole * SCALE), tint)


## Sitio de la carta señalada, crecida y sin salirse de la ventana.
func _grown(i: int) -> Rect2:
	var cell := _cells[i]
	var few := _entries.size() <= FEW
	var tall := lerpf(cell.size.y, maxf(cell.size.y * 1.18, 130.0), smoothstep(0.0, 1.0, _grow))
	var size := Vector2(tall * RATIO, tall)
	var at := cell.get_center()
	if few: at.y = cell.end.y - size.y / 2.0 + 2.0 * _grow
	else: at.y = clampf(at.y, _window.position.y + 30.0 + size.y / 2.0, _window.end.y - 40.0 - size.y / 2.0) if _grow > 0.0 else at.y
	at.x = clampf(at.x, _window.position.x + 12.0 + size.x / 2.0, _window.end.x - 12.0 - size.x / 2.0)
	return Rect2(cell.get_center().lerp(at, smoothstep(0.0, 1.0, _grow)) - size / 2.0, size)


func _draw_entry(i: int, rect: Rect2, hot: float) -> void:
	var entry := _entries[i]
	var order := duel.f407570(entry["i"]) if mode >= 2 else 0
	var lit: bool = _answer >= 0 and (order > 0 or (mode == 1 and _answer == entry["i"]))
	card(self, entry["id"], rect, GREEN if order > 0 else CYAN, maxf(hot, 1.0 if order > 0 else 0.0), 0.92 + 0.08 * hot)
	if lit: draw_rect(rect, Color(0.75, 0.95, 1.0, 0.75 * absf(sin(_flash * TAU))))
	var middle := rect.get_center().x
	var few := _entries.size() <= FEW
	var monster := _is_monster(entry)
	var values := "%d / %d" % [int(entry["card"].get("atk", 0)), int(entry["card"].get("defense", 0))] if monster else ""
	if few:
		var cell := _cells[i]
		if monster: Art.label(self, values, Vector2(middle, cell.end.y + 11), 10, INK if hot > 0.0 else Color("cfe6fb"), 0.5)
		var tag := _tag(entry)
		if tag != "": chip(self, tag, Vector2(middle, cell.end.y + (27 if monster else 13)), RIVAL if entry["rival"] else OWN, 9)
	elif hot > 0.5:
		chip(self, _name_of(entry["card"]) if entry["id"] >= 0 else "?", Vector2(middle, rect.end.y + 11), Color("bfefff"), 10)
		if monster: chip(self, values, Vector2(middle, rect.end.y + 27), Color("7fe0ff"), 9)
	elif monster:
		Art.label(self, str(int(entry["card"].get("atk", 0))), Vector2(middle, rect.end.y + 6.5), 9 if rect.size.y > 52 else 8, Color("cfe6fb"), 0.5)
	if order > 0: badge(self, order, Vector2(rect.end.x - 4, rect.position.y + 4))


## Con pocas cartas: de quien es cada una, o de donde sale si todas son tuyas.
func _tag(entry: Dictionary) -> String:
	if _entries.any(func(other: Dictionary) -> bool: return other["rival"] != entry["rival"]): return _texts["his" if entry["rival"] else "mine"]
	if entry["origin"] >= 0 and _entries.any(func(other: Dictionary) -> bool: return other["origin"] != entry["origin"]): return _texts["short"][entry["origin"]]
	return ""


## Carta con su sombra; `hot` 0-1 enciende el borde.
static func card(canvas: CanvasItem, id: int, rect: Rect2, tone := CYAN, hot := 0.0, bright := 1.0) -> void:
	for i in 4: canvas.draw_rect(Rect2(rect.position + Vector2(1, 3), rect.size).grow(1.0 + i), Color(0, 0.01, 0.04, 0.16))
	if hot > 0.0:
		for i in 6: canvas.draw_rect(rect.grow(1.5 + i * 1.3), Color(tone, 0.13 * hot), false, 2.6)
	var texture: Texture2D = CardDB.card_texture(id) if id >= 0 else Assets.texture("common/card/card_ura.png")
	if texture != null: canvas.draw_texture_rect(texture, rect, false, Color(bright, bright, bright))
	if hot > 0.0: canvas.draw_rect(rect.grow(0.6), Color(tone.lightened(0.25), hot), false, 1.4)


## Etiqueta con borde de luz, centrada.
static func chip(canvas: CanvasItem, value: String, at: Vector2, tone: Color, size: int) -> void:
	var wide: float = Art._width(Art.font(), value, size) + 12.0
	Art.box(canvas, Rect2(at - Vector2(wide / 2.0, 7), Vector2(wide, 14)), Color(0.024, 0.094, 0.18, 0.95 * tone.a), tone, 3, 1)
	Art.label(canvas, value, at, size, tone, 0.5)


static func badge(canvas: CanvasItem, value: int, at: Vector2) -> void:
	canvas.draw_circle(at, 8.0, Color("0a3a2a"), true, -1.0, true)
	canvas.draw_arc(at, 8.0, 0, TAU, 32, GREEN, 1.4, true)
	Art.label(canvas, str(value), at, 11, Color("d6ffec"), 0.5)
