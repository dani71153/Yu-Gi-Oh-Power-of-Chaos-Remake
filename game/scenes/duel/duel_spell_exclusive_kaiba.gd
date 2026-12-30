extends "res://scenes/duel/duel_machine_crew_kaiba.gd"
## Las magias y trampas de Kaiba que no estan en estrellas, familias ni sueltas (Pen de Kaiba, K16):
## barrer filas, borrar, negar, controlar, la mano, volver del cementerio, posiciones, continuas y
## Destiny Board. Cada grupo tiene su maquina en duel_machines_break/rule/trade_kaiba.gd, y las cartas con
## una propia (K31), en duel_magic_*_kaiba.gd; aqui se decide cuando nace, donde espera y cuando sigue; el
## turno comun es duel_machine_crew_kaiba.gd.
##
## Las maquinas van con lo que hace el motor, no con lo que dice la carta: si algo se niega o no hay a
## quien, no salen o se retiran. Trabajan en el escenario 3D de duel_spell_families_kaiba.gd.

const Break := preload("res://scenes/duel/duel_machines_break_kaiba.gd")
const Rule := preload("res://scenes/duel/duel_machines_rule_kaiba.gd")
const Trade := preload("res://scenes/duel/duel_machines_trade_kaiba.gd")
const Erase := preload("res://scenes/duel/duel_machines_erase_kaiba.gd")
const Arms := preload("res://scenes/duel/duel_monsters_arms_kaiba.gd")
const Guard := preload("res://scenes/duel/duel_machines_guard_kaiba.gd")
const Hand := preload("res://scenes/duel/duel_machines_hand_kaiba.gd")
const Law := preload("res://scenes/duel/duel_machines_law_kaiba.gd")
const Sweeps := preload("res://scenes/duel/duel_magic_sweeps_kaiba.gd")
const Turns := preload("res://scenes/duel/duel_magic_turns_kaiba.gd")
const Dooms := preload("res://scenes/duel/duel_magic_dooms_kaiba.gd")
const Decks := preload("res://scenes/duel/duel_magic_decks_kaiba.gd")
const Laws := preload("res://scenes/duel/duel_magic_laws_kaiba.gd")
const Copies := preload("res://scenes/duel/duel_magic_copies_kaiba.gd")
const Hole := preload("res://scenes/duel/duel_magic_hole_kaiba.gd")
const Machines := preload("res://scenes/duel/duel_attack_machines_kaiba.gd")

const CARDS := {
	335: "hole", 1061: "sweep", 671: "sweep", 1080: "sweep", 1067: "sweep",
	1023: "cage", 1157: "cage", 1158: "cage", 1037: "cage", 655: "cage", 1211: "cage", 681: "cage", 680: "cage", 684: "cage", 686: "cage",
	939: "ring", 660: "crush",
	1028: "negate", 1029: "negate", 1030: "negate", 1031: "negate", 1019: "negate", 1021: "negate", 689: "negate", 1073: "negate",
	1068: "steal", 1220: "scan", 1074: "tailor",
	1070: "hand", 1071: "hand", 1077: "hand", 1081: "hand", 1205: "hand", 1025: "hand", 1045: "hand", 1065: "hand", 1011: "hand",
	1160: "print", 1159: "print", 317: "print", 1316: "recover",
	1064: "turn", 1177: "turn", 1072: "turn", 349: "turn", 970: "clamp",
	1154: "signal", 1033: "signal", 1180: "signal", 1066: "signal", 1078: "signal", 1063: "signal", 1069: "signal",
	1528: "letters", 1541: "letters", 1542: "letters", 1543: "letters", 1544: "letters"}
## Las que destruyen una carta y no usan la jaula: el satelite, las cuchillas, el acido o el cepo (K26), y las
## que tienen lo suyo en duel_magic_dooms_kaiba.gd (K30 y K31).
const CUTTERS := {1157: "satellite", 1158: "satellite", 1211: "knives", 684: "acid", 681: "jaws", 1037: "exile", 655: "rest", 686: "fan", 1023: "coffin"}
const CUTTER_CUES := {"cage": [[0.05, "card_move"], [0.26, "equip"], [0.70, "attack"], [1.30, "card_normal_brake"]],
	"satellite": [[0.05, "card_move"], [0.30, "cursor"], [0.74, "attack"], [0.98, "card_normal_brake"]],
	"knives": [[0.05, "card_move"], [0.32, "equip"], [0.78, "attack"], [1.14, "card_normal_brake"]],
	"acid": [[0.02, "cursor"], [0.18, "equip"], [0.56, "card_move"], [1.14, "card_normal_brake"]],
	"jaws": [[0.05, "card_move"], [0.28, "equip"], [0.80, "card_attacked_brake"]]}
const WALLED := [1028, 1029, 1030, 1031]   # las que anulan pagando un coste: cortafuegos en vez de bobinas
const STORM := 1061
const TRUNADE := 1080
const DUSTER := 671
const DESTINY := 1067
const EXTERMINATION := 1158
const EXILE := 1037
const CONFISCATION := 1070
const DUO := 1071
const SENTRY := 1077
const EXCHANGE := 1205
const ROBBIN := 1045
const PAINFUL := 1081
const UPSTART := 1065
const GHOUL := 1011
const SHALLOW := 1159
const EGOTIST := 317
const HARPIE := 61
const WINDSTORM := 1177
const DARKNESS := 1072
const CURSE := 1064
const LIGHT := 349
const DECREE := 1033
const LAWS := [1154, 1033, 1180]   # prohiben cartas: prensa de sello en vez de antena
const TOLL := 1066
const ENERGY := 1078
const SERVANT := 1063
const CHORUS := 1069
const FOOLS := [689, 1073]         # Fake Trap y Fairy's Hand Mirror: el motor no avisa de que anulan
## Lista de cartas que enseña el motor: cuantas, cuales y si estan marcadas.
const LIST_MANY := 0xa11924
const LIST_CARDS := 0xa11624
const LIST_MARKS := 0xa11825
const WORD := [1528, 1541, 1542, 1543, 1544]
const GONE := 0.6                  # lo que se espera a una carta que ya dejo la mesa
const STUCK := 2.5                 # una carta apagada que el motor no retira: se enciende otra vez
const GRABBED := [CONFISCATION, DUO, SENTRY, ROBBIN]   # quitan cartas de la mano con la grua; las demas, con la mira
const PICKED := 1.25               # la carta elegida ya va de camino: el duelo sigue
const BACK := 2.1                  # barrido que devuelve a la mano: aparecen cuando llegan sus cubos
const CLOSED := 1.95               # impresora al reves: rodea la carta y espera
const STEP := 7.0                  # tics del motor entre dos cartas que destruye seguidas
const DARK_HOLE := 335
const TURN := 0.2                  # segundos entre dos cartas que caen en Dark Hole, si no son muchas

var hole_look := "well"            # LauncherSettings.hole_look
var _dealt := false                # ya se miro si en este duelo hay un Dark Hole
var _live: Array = []              # cartas activadas que siguen en la mesa: {card, kind, p, z, at, object, speed, again, gone}


func _init() -> void:
	super()
	name = "ExclusiveFx"
	z_index = 0


func reset() -> void:
	super()
	_live.clear()
	_dealt = false


# --- cartas activadas --------------------------------------------------------------------------

## Se activa una carta de la fila de magias, sea o no de estas. `whole` false: ya estaba en la mesa.
func call_up(card: int, p: int, z: int, whole: bool, speed: float) -> void:
	var object: Dictionary = _visual.table.field[p][z]
	_live = _live.filter(func(entry: Dictionary) -> bool: return not is_same(entry["object"], object))
	_it = {"card": card, "kind": CARDS.get(card, ""), "p": p, "z": z, "at": DuelGeometry.zone(p, z), "object": object, "speed": speed, "again": not whole, "gone": 0.0, "mine": []}
	_live.append(_it)
	if _it["kind"] == "crush":
		for other in 5:
			var monster: Dictionary = _visual.table.field[p][other]
			if int(monster.get("card", -1)) >= 0: _it["mine"].append([other, monster])


func _entry(p: int, z: int) -> Dictionary:
	for entry: Dictionary in _live:
		if entry["p"] == p and entry["z"] == z and is_same(_visual.table.field[p][z], entry["object"]): return entry
	return {}


## El motor empieza a aplicar la carta de esa casilla.
func _resolve(p: int, z: int) -> void:
	_it = _entry(p, z)
	match str(_it.get("kind", "")):
		"crush": _feed()
		"negate": if int(_it["card"]) in FOOLS: _fool()
		"scan":
			for work: Dictionary in _works:
				if is_same(work["owner"], _it): _let_go(work)
		"hand": _scan_hand()
		"clamp": _clamp()
		"signal": if not _it["again"]: _broadcast()
		"hole": _open_hole()


# --- avisos de la presentacion -----------------------------------------------------------------

## Tics que debe durar un tramo si lo dibuja una de estas maquinas; 0 = no es cosa suya.
func notice(event: Dictionary) -> int:
	var p := int(event.get("p", 0)) & 1
	match str(event["mode"]):
		"resolve": _resolve(p, int(event["zone"]))
		"chain_disable": return _negate(event, p, clampi(int(event.get("zone", 0)), 0, 10))
		"destiny_letter": return _write(event, p)
		"destiny_board": return _finish_word(event, p)
		"card_blink": return _aim(event, p)
		"move": return _move(event, p)
		"special": return _print(event, p)
		"change_position", "flip":
			if _it.get("kind", "") == "turn": return _turn(event, p, clampi(int(event.get("zone", 0)), 0, 4))
	return 0


## El motor señala una carta.
func _aim(event: Dictionary, p: int) -> int:
	if _it.is_empty(): return 0
	var z := int(event["zone"])
	if event.get("hand", false):
		if _it["card"] == EXCHANGE: _it.get_or_add("picks", {})[p] = z
		elif _it["kind"] == "hand": _pick(p, DuelMem.LOC_HAND, z, int(_visual.table.hand[p][z].get("card", -1)), Trade.Pick.HOLD)
		return 0
	if z > 10: return 0
	var at := DuelGeometry.zone(p, z)
	var from: Vector2 = _it["at"]
	var work := {}
	match str(_it["kind"]):
		"cage": work = _raise_cage(at, _rest(p, z, _visual.table.field[p][z])["roll"])
		"ring": work = _raise("ring", func() -> RefCounted: return Break.Collar.new(families.forge, at, from, [_capsule(0), _capsule(1)]), Break.Collar.HOLD, Break.Collar.ENDS, [[0.05, "card_move"], [0.46, "equip"], [0.76, "cursor"], [0.96, "cursor"], [1.16, "card_attacked_brake"]])
		"steal", "scan": work = _raise_drone(at)
		"tailor":
			if z > 4: work = _raise_drone(at)
		"recover":
			var object: Dictionary = _visual.table.field[p][z]
			var texture := _card_texture(int(object.get("card", 0)), bool(object.get("face", true)))
			var roll: float = _rest(p, z, object)["roll"]
			work = _raise("printer", func() -> RefCounted: return Trade.Printer.new(families.forge, at, texture, roll, DuelGeometry.DECK[int(object.get("owner", p))], from), CLOSED, 0.0, [], Trade.Printer.ENDS + 0.1, -1.0)
	if not work.is_empty(): work["cell"] = [p, z]
	return 0


## Maquina que espera sobre esa casilla.
func _aimed(p: int, z: int) -> Dictionary:
	for work: Dictionary in _works:
		if work.get("cell", []) == [p, z] and not work["freed"]: return work
	return {}


func _move(event: Dictionary, p: int) -> int:
	var kind := str(event.get("kind", ""))
	if event.has("zone"):
		# La carta que apagaron las bobinas se va.
		var coils := _aimed(p, int(event["zone"]))
		if coils.get("kind", "") == "coils": return _claim(event, _go_on(coils, coils["free"]))
	if _it.is_empty(): return 0
	match str(_it["kind"]):
		"sweep":
			if kind == "field_to_hand": return _claim(event, _sweep(p, int(event["zone"]), false))
		"cage":
			if kind == "field_to_banish":
				event.erase("banish_after")
				var work := _cut(p, int(event["zone"]), DuelMem.LOC_BANISH)
				work["cues"].append([_cutter().FREE - 0.1, "ignore"])
				return _claim(event, _ticks(work, _cutter().FREE))
		"steal", "tailor":
			if kind == "cmd84": return _carry_equip(event)
			if kind == "zone_move": return _carry(event)
		"hand":
			match int(_it["card"]):
				EXCHANGE: if _it.get("picks", {}).size() == 2: return _swap(event)
				PAINFUL: return _comb(event, p)
				UPSTART: return _dispense(event, p) if kind == "draw" else 0
				GHOUL: return _dig(event, p)
			return _move_picked(event, p)
		"print":
			if kind == "cmd84":
				_it = {}
				return _claim(event, 2)
		"recover":
			if kind == "field_to_deck":
				var work := _aimed(p, int(event["zone"]))
				if not work.is_empty(): return _claim(event, _go_on(work, 0.35, 0.0))
	return 0


## El motor destruye una carta. 0 = no es cosa suya, 1 = rota, 2 = la retira una maquina.
func fell(p: int, z: int) -> int:
	var object: Dictionary = _visual.table.field[p][z]
	if int(object.get("card", -1)) < 0: return 0
	if _spent.any(func(entry: Array) -> bool: return is_same(entry[2], object)): return 2
	var work := _aimed(p, z)
	if work.get("kind", "") == "coils":
		_spend(p, z, object)
		_visual.wait_for(_go_on(work, work["free"]))
		return 2
	if _it.is_empty(): return 0
	# Quien ataca espera en el aire: lo rompe su capa.
	if _visual.aloft(object):
		if not work.is_empty(): _let_go(work)
		return 0
	match str(_it["kind"]):
		"sweep": _visual.wait_for(_sweep(p, z, true))
		"cage":
			if z > 4 and int(_it["card"]) != EXTERMINATION: return 0
			var more := _same_kind(object) if int(_it["card"]) == EXILE else []
			var last := _cut(p, z, DuelMem.LOC_GRAVE, 0.0 if more.is_empty() else -0.01)
			if not more.is_empty():
				for other: Array in more: last = _cut(other[0], other[1], DuelMem.LOC_GRAVE, -0.12 * other[2])
			_visual.wait_for(_ticks(last, _cutter().FREE))
		"ring":
			if work.get("kind", "") != "ring": return 0
			var info := _info(p, z, object)
			_dress(work, func(rig: RefCounted) -> void: rig.take(info["texture"], info["roll"], info["tomb"]))
			_spend(p, z, object)
			work["shake"] = 1.16
			_visual.wait_for(_go_on(work, Break.Collar.FREE))
		"crush":
			if p == int(_it["p"]) or z > 4 or not _infect(): return 0
		"hole":
			var hole := _hungry()
			if z > 4 or hole.is_empty(): return 0
			_visual.wait_for(_devour(hole))
		_: return 0
	_visual.table.revision += 1
	return 2


# --- maquinas ----------------------------------------------------------------------------------

func _retire(work: Dictionary) -> void:
	match str(work["kind"]):
		"drone": work["t"] = maxf(float(work["t"]), Trade.Drone.LEAVES)
		"coils":
			work["lay"] = work["free"]
			if work["rig"] != null: work["rig"].stays = true
		"plates": pass
		"printer":
			work["rate"] = 1.0
			work["ends"] = Trade.Printer.ENDS
		"hole": _seal(work, maxf(work["t"], work["type"].READY))
		_: super(work)


# --- tiempo ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _visual == null: return
	var real := NativeClock.ticks(delta) / NativeClock.HZ
	if not _dealt and _visual._duel_ref != null: _rehearse()
	if not _spent.is_empty(): _forget(true)
	if not _live.is_empty(): _watch(real)
	if _lost(): _drop_all()
	for work: Dictionary in _works.duplicate(): _advance(work, real)
	# Lo que una maquina retiro y el motor al final no: vuelve a verse.
	if _works.is_empty() and _it.is_empty() and not _spent.is_empty(): _forget(false)


## Las cartas activadas que dejan la mesa se olvidan, con lo que estuviera esperandolas.
func _watch(real: float) -> void:
	var mode := str(_visual.active.get("mode", ""))
	if mode in ["phase_native", "next_turn"]: _settle(_it)
	# Robbin' Goblin roba cada vez que hiere: el motor lo destaca y luego elige la carta.
	if int(_visual.active.get("card", 0)) == ROBBIN and str(_visual.active.get("kind", "")) == "highlight_card":
		for entry: Dictionary in _live:
			if entry["card"] == ROBBIN and entry["p"] == int(_visual.active.get("p", 0)) & 1: _it = entry
	for entry: Dictionary in _live.duplicate():
		if is_same(_visual.table.field[entry["p"]][entry["z"]], entry["object"]) and not entry["object"].has("moving"): continue
		entry["gone"] += real
		if entry["gone"] < GONE: continue
		_live.erase(entry)
		_settle(entry)
	if mode == "hand_reveal":
		for work: Dictionary in _works:
			if work["kind"] == "virus": _let_go(work)


func _settle(entry: Dictionary) -> void:
	if entry.is_empty(): return
	for work: Dictionary in _works:
		if is_same(work["owner"], entry) and work["kind"] != "coils": _let_go(work)
	if is_same(_it, entry): _it = {}


func _waits(work: Dictionary, real: float) -> void:
	if work["kind"] == "hole": _tend(work)
	if work["kind"] == "coils" and work["idle"] > STUCK and _visual.active.is_empty(): _let_go(work)
	# Mientras el jugador elige casilla la mesa se queda clara.
	if work["kind"] == "drone" and work["rig"] != null: work["rig"].calm = move_toward(work["rig"].calm, 0.25 if work["idle"] > 0.4 else 1.0, real * 2.5)


## La maquina que destruye con esta carta. Todas tienen HOLD, FREE y ENDS.
func _cutter() -> GDScript:
	match str(CUTTERS.get(int(_it["card"]), "")):
		"satellite": return Erase.Satellite
		"knives": return Erase.Knives
		"acid": return Erase.Acid
		"jaws": return Arms.Jaws
		"exile": return Dooms.Exile
		"rest": return Dooms.Rest
		"fan": return Dooms.Goblin
		"coffin": return Dooms.Coffin
	return Break.Cage


## Señala una casilla; `roll` es como esta puesta la carta. `start` negativo: sale mas tarde, con otras.
func _raise_cage(at: Vector2, roll: float, start := 0.0) -> Dictionary:
	var from: Vector2 = _it["at"]
	var which: String = CUTTERS.get(int(_it["card"]), "cage")
	var type := _cutter()
	var forge: Forge = families.forge
	var make := func() -> RefCounted:
		match which:
			"satellite": return Erase.Satellite.new(forge, at, from, roll, start < 0.0)
			"knives": return Erase.Knives.new(forge, at, from, roll)
			"acid": return Erase.Acid.new(forge, at, from, roll, families._ground())
			"jaws": return Arms.Jaws.new(forge, at)
			"cage": return Break.Cage.new(forge, at, from)
		return type.new(forge, at, from, roll)
	# El cepo cierra a lo ancho de la carta: gira con ella.
	var work := _raise("cage", make, type.HOLD, type.ENDS, CUTTER_CUES[which] if CUTTER_CUES.has(which) else type.CUES, start, 1.0, [at, roll] if which == "jaws" else [])
	if type == Dooms.Rest: work["shake"] = Dooms.Rest.HIT
	return work


func _raise_drone(at: Vector2) -> Dictionary:
	var from: Vector2 = _it["at"]
	return _raise("drone", func() -> RefCounted: return Trade.Drone.new(families.forge, at, from), Trade.Drone.HOLD, Trade.Drone.ENDS, [[0.02, "card_move"], [0.42, "cursor"], [0.90, "equip"], [1.72, "card_move"]])


# --- barrido -----------------------------------------------------------------------------------

## La maquina que barre con esta carta. Todas tienen FREE y ENDS.
func _sweeper() -> GDScript:
	match int(_it["card"]):
		STORM: return Sweeps.Storm
		DUSTER: return Sweeps.Duster
		TRUNADE: return Sweeps.Trunade
	return Break.Bridge


## Con la primera carta sale la maquina y se las lleva todas. Devuelve los tics de esta.
func _sweep(p: int, z: int, broken: bool) -> int:
	var first: Dictionary = _visual.table.field[p][z]
	if _spent.any(func(entry: Array) -> bool: return is_same(entry[2], first)): return 2
	var card: int = _it["card"]
	var cards := []
	for side: int in [1, 0]:
		if card == DUSTER and side == int(_it["p"]): continue
		for spot in 11:
			var object: Dictionary = _visual.table.field[side][spot]
			if int(object.get("card", -1)) < 0 or is_same(object, _it["object"]) or object.has("moving") or _visual.aloft(object): continue
			if spot < 5 and card != DESTINY: continue
			cards.append(_info(side, spot, object, DuelMem.LOC_GRAVE if broken else DuelMem.LOC_HAND))
			_spend(side, spot, object)
	if cards.is_empty(): return 2
	var type := _sweeper()
	# El plumero barre siempre la fila de enfrente.
	var turned := _side(int(_it["p"])) if card == DUSTER else []
	for one: Dictionary in cards: _seat_of(turned, one)["back"] = Assets.texture(BACK_TEXTURE)
	var from := _seen_from(turned, _it["at"])
	var cues: Array
	if type != Break.Bridge: cues = type.CUES
	else:
		cues = [[0.05, "equip"]]
		var rows := {}
		for one: Dictionary in cards: rows[one["at"].y] = true
		for y: float in rows: cues.append([0.42 + (y - 30.0 - Break.Bridge.FROM) / 380.0, "card_normal_brake" if broken else "card_move"])
	var work := _raise("bridge", func() -> RefCounted: return type.new(families.forge, Digital.CYAN, cards, from), INF, type.ENDS, cues, 0.0, 1.0, turned)
	_visual.table.revision += 1
	# El motor aun las retira de una en una: mientras, la maquina acaba.
	var whole := _ticks(work, BACK if type == Break.Bridge and not broken else type.FREE)
	# Las que vuelven a la mano aparecen en ella al llegar; las rotas, cuando el motor quiera.
	return maxi(whole - int(STEP * (cards.size() - 1) * (1.0 if broken else 0.5)), int(whole * 0.6))


## Los datos de una carta (_info) vistos desde una maquina girada; los cambia y los devuelve.
func _seat_of(turned: Array, one: Dictionary) -> Dictionary:
	if turned.is_empty(): return one
	one["at"] = _seen_from(turned, one["at"])
	one["tomb"] = _seen_from(turned, one["tomb"])
	one["roll"] = float(one["roll"]) - float(turned[1])
	return one


# --- borrado -----------------------------------------------------------------------------------

## La jaula corta la carta de esa casilla; si no habia ninguna esperando, sale ahora.
func _cut(p: int, z: int, goes: int, start := 0.0) -> Dictionary:
	var object: Dictionary = _visual.table.field[p][z]
	var info := _info(p, z, object, goes)
	var work := _aimed(p, z)
	if work.get("kind", "") != "cage": work = _raise_cage(info["at"], info["roll"], start)
	_dress(work, func(rig: RefCounted) -> void:
		if rig is Arms.Jaws:
			rig.take(info["texture"], (info["tomb"] - info["at"]).rotated(-float(info["roll"])) + info["at"])
			return
		if "lost" in rig: rig.lost = goes == DuelMem.LOC_BANISH
		rig.take(info["texture"], info["roll"], info["tomb"]))
	_go_on(work, 0.0)
	_spend(p, z, object)
	_visual.table.revision += 1
	return work


## Exile of the Wicked: los demas de su tipo caen a la vez. [[p, z, turno]]
func _same_kind(object: Dictionary) -> Array:
	var tables = _visual._duel_ref.cards
	var kind: int = tables.type_of(tables.index_of(int(object["card"])))
	var out := []
	for other: Array in _monsters([0, 1], func(o: Dictionary) -> bool: return bool(o.get("face", true)) and tables.type_of(tables.index_of(int(o["card"]))) == kind):
		if not is_same(other[2], object) and not _visual._taken_at(other[0], other[1]): out.append([other[0], other[1], out.size() + 1])
	return out


# --- Crush Card --------------------------------------------------------------------------------

## El sacrificio alimenta la capsula, que sale de su casilla.
func _feed() -> void:
	var p: int = _it["p"]
	var place: Vector2 = _it["at"]
	for one: Array in _it["mine"]:
		if not is_same(_visual.table.field[p][one[0]], one[1]): place = DuelGeometry.zone(p, one[0])
	var from: Vector2 = _it["at"]
	var work := _raise("virus", func() -> RefCounted: return Break.Virus.new(families.forge, place, from, families._ground()), Break.Virus.HOLD, Break.Virus.ENDS, [[0.40, "equip"], [0.92, "card_open"], [1.10, "attack"], [1.96, "card_normal_brake"]], Break.Virus.STARTS)
	_visual.wait_for(_ticks(work, Break.Virus.HOLD))


## Se pudren todos los que el virus alcanza: los rivales de 1500 ATK o mas.
func _infect() -> bool:
	var works := _works.filter(func(w: Dictionary) -> bool: return w["kind"] == "virus" and not w["freed"])
	if works.is_empty(): return false
	var foe := 1 - int(_it["p"])
	var victims := []
	for one: Array in _monsters([foe], func(_o: Dictionary) -> bool: return true):
		if families.stats != null and int(families.stats._current(foe, one[1])[0]) < 1500: continue
		victims.append(_info(foe, one[1], one[2]))
		_spend(foe, one[1], one[2])
	if victims.is_empty(): return false
	_dress(works[0], func(rig: RefCounted) -> void: rig.take(victims))
	_visual.wait_for(_go_on(works[0], Break.Virus.FREE))
	return true


# --- Dark Hole ---------------------------------------------------------------------------------

func _digger() -> GDScript:
	return Hole.Collider if hole_look == "collider" else Hole.Well


## Se abre y espera a que el motor rompa el primer monstruo.
func _open_hole() -> void:
	if _monsters([0, 1], _standing).is_empty(): return
	var type := _digger()
	var work := _raise("hole", func() -> RefCounted: return type.new(families.forge, families._ground()), INF, INF, type.CUES)
	work.merge({"freed": false, "type": type, "trips": []}, true)


func _standing(object: Dictionary) -> bool:
	return not _spent.any(func(entry: Array) -> bool: return is_same(entry[2], object))


func _hungry() -> Dictionary:
	for work: Dictionary in _works:
		if work["kind"] == "hole" and not work["freed"]: return work
	return {}


## Con el primero caen todos, antes los mas cercanos: los demas los retira el motor despues, ya tragados. Devuelve los
## tics que faltan para que el duelo pueda seguir.
func _devour(work: Dictionary) -> int:
	var type: GDScript = work["type"]
	var cards := _monsters([0, 1], _standing)
	cards.sort_custom(func(a: Array, b: Array) -> bool: return absi(a[1] - 2) * 2 + a[0] < absi(b[1] - 2) * 2 + b[0])
	var step := minf(TURN, 1.0 / maxi(cards.size() - 1, 1))
	var hour := maxf(work["t"], type.READY)
	# Del agujero solo sale la luz de cada carta, camino del cementerio.
	var at := _lift(HEART, type.HIGH)
	var quad := PackedVector2Array([at + Vector2(-9, -9), at + Vector2(9, -9), at + Vector2(9, 9), at + Vector2(-9, 9)])
	for one: Array in cards:
		var info := _info(one[0], one[1], one[2])
		var falls := hour
		_dress(work, func(rig: RefCounted) -> void: rig.take(info, falls))
		_spend(one[0], one[1], one[2])
		if attack != null and attack.light != null:
			work["trips"].append([hour + type.FALLS, attack.light.send(int(one[2].get("owner", one[0])), int(one[2]["card"]), quad, _ticks(work, hour + type.FALLS) / NativeClock.HZ, Vector2.ZERO, 0)])
		hour += step
	var shut: float = hour - step + type.FALLS - 0.1
	_seal(work, shut)
	work["free"] = shut + type.FREE
	return maxi(_ticks(work, work["free"]) - int(STEP * (cards.size() - 1)), 1)


## El retrato de quien pierde un monstruo no tapa el agujero: tics que espera.
func before_portrait() -> int:
	var work := _hungry()
	if not work.is_empty(): _devour(work)
	for other: Dictionary in _works:
		if other["kind"] == "hole" and other["t"] < other.get("free", 0.0): return _ticks(other, other["free"])
	return 0


## A esa hora empieza a cerrarse.
func _seal(work: Dictionary, hour: float) -> void:
	var type: GDScript = work["type"]
	work["freed"] = true
	work["ends"] = hour + type.CLOSES
	for cue: Array in type.SHUTS: work["cues"].append([hour + cue[0], cue[1]])
	if work["rig"] != null: work["rig"].seal(hour)


## La luz de cada carta sale cuando el agujero la traga, aunque un clic lo acelere. Si el motor no rompe mas, se cierra.
func _tend(work: Dictionary) -> void:
	for trip: Array in work["trips"]:
		if work["t"] >= trip[0] and not trip[1].is_empty(): trip[1]["wait"] = minf(trip[1]["wait"], trip[1]["age"])
	if not work["freed"] and work["t"] > work["type"].READY + STUCK: _let_go(work)


## Si alguien lleva Dark Hole, sus materiales se compilan al empezar el duelo y no al activarlo.
func _rehearse() -> void:
	var cards := Machines._cards_of(_visual._duel_ref)
	if cards.is_empty(): return
	_dealt = true
	if not cards.has(DARK_HOLE) or families.forge.active(): return
	var type := _digger()
	families.forge.rehearse(func() -> RefCounted:
		var rig: RefCounted = type.new(families.forge, families._ground())
		rig.take({"at": Vector2(447, 247), "roll": 0.0, "texture": _card_texture(DARK_HOLE, true)}, type.READY)
		rig.seal(type.READY + type.FALLS)
		return rig, [type.READY * 0.6, type.READY + 0.6, type.READY + type.FALLS + 0.2])


# --- negacion ----------------------------------------------------------------------------------

## El motor anula la carta de esa casilla: las bobinas la apagan y esperan a que la retire.
func _negate(event: Dictionary, p: int, z: int) -> int:
	var object: Dictionary = _visual.table.field[p][z]
	if int(object.get("card", -1)) < 0 or _visual._taken_at(p, z): return 0
	var entry := _entry(p, z)
	if not entry.is_empty():
		for work: Dictionary in _works:
			if is_same(work["owner"], entry): _let_go(work)
	var work := _fry(p, z, object)
	return _claim(event, _ticks(work, work["hold"]))


func _fry(p: int, z: int, object: Dictionary) -> Dictionary:
	var info := _info(p, z, object)
	var from: Vector2 = _it.get("at", info["at"])
	var walled := int(_it.get("card", -1)) in WALLED
	var type: GDScript = Guard.Firewall if walled else Rule.Coils
	var cues := [[0.05, "card_move"], [0.30, "equip"], [0.64, "attack"], [1.14, "card_attacked_brake"]] if walled else [[0.05, "card_move"], [0.36, "attack"], [1.04, "card_attacked_brake"]]
	var work := _raise("coils", func() -> RefCounted: return type.new(families.forge, info["at"], info["texture"], info["roll"], info["tomb"], from), type.HOLD, type.ENDS, cues)
	work["free"] = type.FREE
	work["cell"] = [p, z]
	_hold(work, object)
	# El rotulo de la cadena taparia la carta.
	for link: Dictionary in _visual._chain.values():
		if int(link["p"]) == p and int(link["location"]) == z: link["covered"] = true
	return work


## Fake Trap y Fairy's Hand Mirror: la carta del rival no hace lo que decia, pero no se va.
func _fool() -> void:
	for i in range(_live.size() - 1, -1, -1):
		var other: Dictionary = _live[i]
		if other["p"] == _it["p"] or not is_same(_visual.table.field[other["p"]][other["z"]], other["object"]): continue
		var work := _fry(other["p"], other["z"], other["object"])
		_visual.wait_for(_ticks(work, work["free"]))
		_let_go(work)
		return


# --- control -----------------------------------------------------------------------------------

## Snatch Steal: el dron se lo lleva a la casilla que se eligio.
func _carry(event: Dictionary) -> int:
	var from := int(event["from"])
	var to := int(event["to"])
	var work := _aimed(from & 1, (from >> 8) & 15)
	if work.is_empty(): return 0
	var object: Dictionary = _visual.table.field[from & 1][(from >> 8) & 15]
	var info := _info(from & 1, (from >> 8) & 15, object)
	var goal := DuelGeometry.zone(to & 1, (to >> 8) & 15)
	_dress(work, func(rig: RefCounted) -> void: rig.take(info["texture"], info["roll"], goal, 0.0 if (from & 1) == (to & 1) else PI))
	var ticks := _go_on(work, Trade.Drone.FREE)
	_it = {}
	return _claim(event, ticks)


## El equipo pasa a su monstruo. Con Snatch Steal ya se ve en el dron; el de Tailor lo lleva el.
func _carry_equip(event: Dictionary) -> int:
	if _it["kind"] == "steal": return _claim(event, 2)
	var b := int(event["b"])
	var goal := DuelGeometry.zone(b & 1, (b >> 8) & 15)
	for work: Dictionary in _works:
		if work["kind"] != "drone" or work["freed"]: continue
		var cell: Array = work["cell"]
		var object: Dictionary = _visual.table.field[cell[0]][cell[1]]
		if int(object.get("card", -1)) < 0: continue
		var info := _info(cell[0], cell[1], object)
		_dress(work, func(rig: RefCounted) -> void: rig.take(info["texture"], info["roll"], goal, 0.0 if int(cell[0]) == (b & 1) else PI))
		return _claim(event, _go_on(work, Trade.Drone.FREE))
	return 0


# --- mano --------------------------------------------------------------------------------------

## El rail recorre la mano del rival. La mia no hace falta descubrirla.
func _scan_hand() -> void:
	if int(_it["p"]) == 1 or int(_it["card"]) not in [CONFISCATION, SENTRY, EXCHANGE]: return
	var hand: Array = _visual.table.hand[1]
	if hand.is_empty(): return
	var spots := []
	var faces := []
	for i in hand.size():
		spots.append(_hand_spot(1, i))
		faces.append(_card_texture(int(hand[i].get("card", 0)), true))
	var middle: Vector2 = _hand_spot(1, 0).lerp(_hand_spot(1, hand.size() - 1), 0.5)
	var from: Vector2 = _it["at"]
	var size: float = _hand_look(1, 0)[0]
	var work := _raise("rail", func() -> RefCounted: return Trade.Rail.new(families.forge, faces, spots, middle, size, from), INF, Trade.Rail.ENDS, [[0.05, "card_move"], [0.28, "equip"], [0.42, "card_open"]])
	_visual.wait_for(_ticks(work, Trade.Rail.FREE))


## La carta elegida sube con la mira encima. `hold`: hasta donde llega sin que el motor la mueva.
func _pick(p: int, loc: int, slot: int, card: int, hold: float, goal := Vector2.INF, known := true) -> Dictionary:
	var texture := _card_texture(card, known and card > 0)
	var object := {}
	var spot: Vector2
	var size := 1.0
	var turn := PI if p == 1 else 0.0
	if loc == DuelMem.LOC_HAND:
		spot = _hand_spot(p, slot)
		var look := _hand_look(p, slot)
		size = look[0]
		turn += float(look[1])
		if slot < _visual.table.hand[p].size(): object = _visual.table.hand[p][slot]
	else: spot = DuelCamera.project(DuelGeometry.location(p, loc))
	if goal == Vector2.INF: goal = DuelGeometry.GRAVE[p]
	if loc == DuelMem.LOC_HAND and int(_it["card"]) in GRABBED: return _grab(p, slot, object, texture, [spot, size, turn], hold, goal)
	var work := _raise("pick", func() -> RefCounted:
		var forge: Forge = families.forge
		var here := Transform3D(Basis(Vector3.UP, -turn) * Basis.from_scale(Vector3.ONE * size), forge.above(spot, 8.0))
		var up := spot + Vector2(0, 62.0 if spot.y < 300.0 else -96.0)
		return Trade.Pick.new(forge, texture, here, Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 1.24)), forge.above(up, 60.0)), goal), hold, Trade.Pick.ENDS, [[0.02, "cursor"], [0.52, "card_normal_brake"]])
	work["cell"] = ["hand", p, slot]
	if not object.is_empty(): _hold(work, object)
	return work


## La grua viene por ella. Si la anterior aun no se ha ido, sigue la misma.
func _grab(p: int, slot: int, object: Dictionary, texture: Texture2D, look: Array, hold: float, goal: Vector2) -> Dictionary:
	var before: RefCounted = null
	for other: Dictionary in _works:
		if other["kind"] == "crane" and other["rig"] != null and float(other["t"]) > Hand.Crane.HOLD: before = other["rig"]
	var back: Texture2D = _card_texture(0, false) if p == 1 else null
	var work := _raise("crane", func() -> RefCounted:
		var forge: Forge = families.forge
		var here := Transform3D(Basis(Vector3.UP, -float(look[2])) * Basis.from_scale(Vector3.ONE * float(look[1])), forge.above(look[0], 8.0))
		var high := 26.0 if p == 1 else 424.0   # donde se ve el puente, en la pantalla
		return Hand.Crane.new(forge, texture, back, here, forge.above(Vector2(525, high), Hand.Crane.ROOF), forge.above(Vector2(look[0].x, high), Hand.Crane.ROOF).x, 1.0 if p == 1 else -1.0, goal, before),
		Hand.Crane.HOLD if hold != INF else INF, Hand.Crane.ENDS, [[0.02, "card_move"], [0.18, "cursor"], [0.56, "equip"], [Hand.Crane.DROP, "card_normal_brake"]])
	work["cell"] = ["hand", p, slot]
	if not object.is_empty(): _hold(work, object)
	return work


## El motor manda a su sitio una carta de la mano o de una pila.
func _move_picked(event: Dictionary, p: int) -> int:
	var card := int(event.get("card", 0))
	# Lo que se roba (Upstart Goblin) ya tiene su animacion de robo.
	if str(event.get("kind", "")) == "draw" or not event.has("src"): return 0
	var src: Array = event["src"]
	if int(src[1]) not in [DuelMem.LOC_HAND, DuelMem.LOC_DECK, DuelMem.LOC_GRAVE]: return 0
	var goal: Vector2 = event["to_pos"]
	if DuelGeometry.in_hand_area(goal): goal = DuelCamera.unproject(goal)
	var work := {}
	if int(src[1]) == DuelMem.LOC_HAND: work = _picked(int(src[0]), int(src[2]))
	var into_mine: bool = event.has("dst") and int(event["dst"][0]) == 1 and int(event["dst"][1]) in [DuelMem.LOC_HAND, DuelMem.LOC_DECK] and int(src[0]) == 1
	if work.is_empty(): work = _pick(int(src[0]), int(src[1]), int(src[2]), card, INF, goal, not into_mine)
	elif work["rig"] != null: work["rig"].send(goal)
	if _it["card"] == ROBBIN: _it = {}   # hasta el golpe siguiente
	return _claim(event, _go_on(work, Hand.Crane.FREE if work["kind"] == "crane" else PICKED))


func _picked(p: int, slot: int) -> Dictionary:
	for work: Dictionary in _works:
		if work["kind"] in ["pick", "crane"] and not work["freed"] and work["cell"] == ["hand", p, slot]: return work
	return {}


## Un sitio de la mano, en el aire, cuando tenga `many` cartas. Con el escenario ya abierto (dentro de _raise).
func _hand_place(p: int, i: int, many: int) -> Vector3:
	if not families.forge.active(): return Vector3.ZERO
	var at: Vector2 = _visual.hand(p, i, many)
	return families.forge.above(DuelCamera.project_rival_hand(at) if p == 1 else at, 12.0)


## Exchange: la torre se lleva una carta de cada mano y las deja cambiadas. La otra ya va con esta.
func _swap(event: Dictionary) -> int:
	if _it.has("swapped"): return _claim(event, 1)
	_it["swapped"] = true
	var held := []
	for p in 2:
		var slot: int = _it["picks"][p]
		if slot >= _visual.table.hand[p].size(): return 0
		held.append(_visual.table.hand[p][slot])
	var from: Vector2 = _it["at"]
	var work := _raise("swap", func() -> RefCounted:
		var trips := [0, 1].map(func(p: int) -> Array:
			var many: int = _visual.table.hand[1 - p].size()
			# Lo que elige el rival se enseña al dejar su mano.
			return [CardDB.card_texture(int(held[p].get("card", 0))), _hand_place(p, _it["picks"][p], _visual.table.hand[p].size()), _hand_place(1 - p, many - 1, many)])
		return Decks.Exchange.new(families.forge, trips[0], trips[1], from), INF, Decks.Exchange.ENDS, Decks.Exchange.CUES)
	for object: Dictionary in held: _hold(work, object)
	work["lay"] = Decks.Exchange.LAID
	return _claim(event, _ticks(work, Decks.Exchange.FREE))


## Painful Choice: con la primera carta que se mueve, que es la elegida, sale el peine con las cinco.
func _comb(event: Dictionary, p: int) -> int:
	if not event.has("src") or int(event["src"][1]) != DuelMem.LOC_DECK: return 0
	if _it.has("comb"): return _claim(event, 1)
	var five := _shown_five()
	var chosen := five.find(int(event.get("card", 0)))
	if chosen < 0 or not event.has("dst") or int(event["dst"][1]) != DuelMem.LOC_HAND: return _move_picked(event, p)
	_it["comb"] = true
	var many: int = _visual.table.hand[p].size() + 1
	var from: Vector2 = _it["at"]
	var work := _raise("comb", func() -> RefCounted: return Decks.Painful.new(families.forge, five.map(func(card: int) -> Texture2D: return CardDB.card_texture(card)), chosen, _hand_place(p, many - 1, many), DuelGeometry.GRAVE[p], from), INF, Decks.Painful.ENDS, Decks.Painful.CUES)
	return _claim(event, _ticks(work, Decks.Painful.FREE))


## Las cinco cartas del mazo que se enseñaron: las que quedan en la lista del motor, o las marcadas en ella.
func _shown_five() -> Array:
	var duel = _visual._duel_ref
	var many: int = duel.m.u16(LIST_MANY)
	var all := []
	var marked := []
	for i in mini(many, 80):
		var card: int = duel.f401a70(duel.m.u32(LIST_CARDS + i * 4) & 0xfff)
		all.append(card)
		if duel.m.u8(LIST_MARKS + i * 2) != 0: marked.append(card)
	return all if all.size() == 5 else marked if marked.size() == 5 else []


## Upstart Goblin: el dispensador sale de debajo del mazo de quien la usa; la pila de vida va al otro.
func _dispense(event: Dictionary, p: int) -> int:
	if _it.has("dealt"): return 0
	_it["dealt"] = true
	event.erase("draw_fx")         # sin el robo de siempre: la carta sale del dispensador
	var turned := _side(p)
	var many: int = _visual.table.hand[p].size() + 1
	var from := _seen_from(turned, _it["at"])
	var work := _raise("dealer", func() -> RefCounted:
		var life: Vector3 = families.forge.above(_capsule(1 - p), 12.0)
		return Decks.Upstart.new(families.forge, _card_texture(int(event.get("card", 0)), p == 0), Assets.texture(BACK_TEXTURE), _air_from(turned, _hand_place(p, many - 1, many)), _air_from(turned, life), from, families._ground()),
		INF, Decks.Upstart.ENDS, Decks.Upstart.CUES, 0.0, 1.0, turned)
	return _claim(event, _ticks(work, Decks.Upstart.FREE))


## Gravedigger Ghoul: la excavadora saca del cementerio la carta que se elimina.
func _dig(event: Dictionary, p: int) -> int:
	if not event.has("src") or int(event["src"][1]) != DuelMem.LOC_GRAVE: return 0
	var turned := _side(1 - p)     # se ve con el cementerio a la izquierda: el mio, girada
	var tomb := _seen_from(turned, DuelGeometry.GRAVE[p])
	var from := _seen_from(turned, _it["at"])
	var work := _raise("digger", func() -> RefCounted: return Decks.Ghoul.new(families.forge, CardDB.card_texture(int(event.get("card", 0))), Assets.texture(BACK_TEXTURE), tomb, families._ground(), from), INF, Decks.Ghoul.ENDS, Decks.Ghoul.CUES, 0.0, 1.0, turned)
	return _claim(event, _ticks(work, Decks.Ghoul.FREE))


# --- impresora ---------------------------------------------------------------------------------

func _print(event: Dictionary, p: int) -> int:
	if _it.get("kind", "") != "print" or event.get("kind", "") != "special_summon": return 0
	var z := clampi(int(event.get("zone", 0)), 0, 4)
	var flags := int(event.get("flags", 2))
	var source := int(event.get("from", DuelMem.LOC_GRAVE))
	var tomb := DuelGeometry.location(p, source if source in [DuelMem.LOC_DECK, DuelMem.LOC_GRAVE, DuelMem.LOC_FUSION] else DuelMem.LOC_GRAVE)
	if source == DuelMem.LOC_HAND: tomb = DuelCamera.unproject(Vector2(525, 585 if p == 0 else 15))
	var texture := _card_texture(int(event.get("card", 0)), flags & 2 != 0)
	var from: Vector2 = _it["at"]
	var place := DuelGeometry.zone(p, z)
	var roll := (PI if p == 1 else 0.0) + (PI / 2.0 if flags & 1 else 0.0)
	var mirror := _harpie(p)
	var type: GDScript = Copies.Shallow if _it["card"] == SHALLOW else Copies.Egotist if _it["card"] == EGOTIST and mirror != Vector2.INF else Trade.Printer
	var make := func() -> RefCounted:
		match type:
			Copies.Shallow: return Copies.Shallow.new(families.forge, place, texture, roll, tomb, from, families._ground())
			Copies.Egotist: return Copies.Egotist.new(families.forge, place, texture, roll, mirror, CardDB.card_texture(HARPIE), from, Assets.texture(BACK_TEXTURE), families._ground())
		return Trade.Printer.new(families.forge, place, texture, roll, tomb, from)
	var work := _raise("printer", make, INF, type.ENDS, type.CUES if type != Trade.Printer else [[0.05, "equip"], [1.76, "card_move"]])
	return _claim(event, _ticks(work, type.FREE))


## Casilla de la Harpie Lady que se mira en los espejos.
func _harpie(p: int) -> Vector2:
	for one: Array in _monsters([p], func(o: Dictionary) -> bool: return int(o["card"]) == HARPIE and bool(o.get("face", true))): return DuelGeometry.zone(p, one[1])
	return Vector2.INF


# --- posiciones --------------------------------------------------------------------------------

## Con el primer cambio giran todos los platos; los demas los hace el motor bajo las cartas.
func _turn(event: Dictionary, p: int, z: int) -> int:
	# Sin su giro de siempre, que dura lo suyo aunque aqui se pidan otros tics.
	event.erase("native_target_flags")
	if _it.has("plates"):
		var work: Dictionary = _it["plates"]
		_it["left"] -= 1
		if _it["left"] <= 0 and not work["freed"]: _go_on(work, 0.0)
		return _claim(event, 1)
	var flipped := str(event["mode"]) == "flip"
	var foe := 1 - int(_it["p"])
	var cells: Array
	match int(_it["card"]):
		CURSE: cells = _monsters([1, 0], func(o: Dictionary) -> bool: return bool(o.get("face", true)))
		WINDSTORM: cells = _monsters([foe], func(o: Dictionary) -> bool: return bool(o.get("face", true)))
		LIGHT: cells = _monsters([foe], func(o: Dictionary) -> bool: return not bool(o.get("face", true)))
		_: cells = [[p, z, _visual.table.field[p][z]]]
	if not cells.any(func(cell: Array) -> bool: return cell[0] == p and cell[1] == z): return 0
	_it["left"] = cells.size() - 1
	_it["plates"] = _raise_plates(cells, flipped, not flipped)
	if _it["left"] == 0: _go_on(_it["plates"], 0.0)
	return _claim(event, _ticks(_it["plates"], _turner().HOLD))


## La maquina que cambia las posiciones con esta carta. Todas tienen HOLD, FREE y ENDS.
func _turner() -> GDScript:
	match int(_it["card"]):
		WINDSTORM: return Turns.Etaqua
		DARKNESS: return Turns.Darkness
		LIGHT: return Turns.Light
	return Rule.Plates


func _raise_plates(cells: Array, flipped: bool, turned: bool) -> Dictionary:
	var cards := []
	for cell: Array in cells:
		var object: Dictionary = cell[2]
		var info := _info(cell[0], cell[1], object)
		info["way"] = (1.0 if bool(object.get("defense", false)) else -1.0) if turned else 0.0
		info["front"] = _card_texture(int(object["card"]), not bool(object.get("face", true))) if flipped else null
		cards.append(info)
	# De derecha a izquierda: cada plato engrana con el que ya esta.
	cards.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["at"].x > b["at"].x if a["at"].y == b["at"].y else a["at"].y < b["at"].y)
	var type := _turner()
	# El reflector alumbra desde el lado de quien la usa.
	var side := _side(int(_it["p"])) if type == Turns.Light else []
	for info: Dictionary in cards: _seat_of(side, info)
	var from := _seen_from(side, _it["at"])
	var work := _raise("plates", func() -> RefCounted: return type.new(families.forge, cards, from, Digital.CYAN), type.HOLD, type.ENDS,
		type.CUES if type != Rule.Plates else [[0.05, "card_move"], [0.36, "equip"], [0.55, "attack"] if turned or flipped else [0.55, "chain"]], 0.0, 1.0, side)
	work["lay"] = type.FREE
	for cell: Array in cells: _hold(work, cell[2])
	return work


## Mesmeric Control: los platos sujetan a los rivales sin girarlos.
func _clamp() -> void:
	var cells := _monsters([1 - int(_it["p"])], func(_o: Dictionary) -> bool: return true)
	if cells.is_empty(): return
	var work := _raise_plates(cells, false, false)
	_go_on(work, 0.0)
	_visual.wait_for(_ticks(work, 1.2))


# --- continuas ---------------------------------------------------------------------------------

## La torre echa el cierre sobre las casillas que manda la carta. De las tapadas no se dice nada: se
## cierran todas, sean de lo que sean.
func _broadcast() -> void:
	var card: int = _it["card"]
	var spots := []
	var banned := []
	if card in [TOLL, SERVANT, CHORUS]:
		var sides := [1 - int(_it["p"])] if card == SERVANT else [0, 1]
		for one: Array in _monsters(sides, func(o: Dictionary) -> bool: return card != CHORUS or (bool(o.get("face", true)) and bool(o.get("defense", false)))): spots.append(DuelGeometry.zone(one[0], one[1]))
	elif card != ENERGY:
		var trap := card == DECREE
		for p in 2:
			for z in range(5, 10):
				var object: Dictionary = _visual.table.field[p][z]
				if int(object.get("card", -1)) < 0 or is_same(object, _it["object"]): continue
				if bool(object.get("face", true)) and (_visual._duel_ref.cards.type_of(_visual._duel_ref.cards.index_of(int(object["card"]))) == 21) != trap: continue
				spots.append(DuelGeometry.zone(p, z))
				banned.append(_info(p, z, object))
	var place: Vector2 = _it["at"]
	if card in LAWS:
		# Los martillos caen primero junto a la carta.
		banned.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return place.distance_to(a["at"]) < place.distance_to(b["at"]))
		var many := banned.size()
		var hits := range(mini(many, 4)).map(func(i: int) -> Array: return [Law.Press.HIT + Law.Press.LAG * i, "card_attacked_brake"])
		var press := _raise("press", func() -> RefCounted: return Law.Press.new(families.forge, banned, place), INF, Law.Press.ends_at(many), [[0.05, "card_move"], [0.24, "equip"]] + hits)
		if many > 0: press["shake"] = Law.Press.HIT
		_visual.wait_for(_ticks(press, Law.Press.free_at(many)))
		_it = {}
		return
	var type: GDScript = Laws.Toll if card == TOLL else Laws.Chorus if card == CHORUS else Rule.Tower
	var work := _raise("tower", func() -> RefCounted: return type.new(families.forge, spots, place), INF, type.ENDS, type.CUES if type != Rule.Tower else [[0.05, "card_move"], [0.30, "equip"], [0.62, "chain"]] + ([[1.0, "equip"]] if not spots.is_empty() else []))
	_visual.wait_for(_ticks(work, type.FREE))
	_it = {}


# --- Destiny Board -----------------------------------------------------------------------------

## Casilla de cada letra de FINAL que hay en la mesa.
func _letters(p: int) -> Dictionary:
	var out := {}
	for z in range(5, 10):
		var letter := WORD.find(int(_visual.table.field[p][z].get("card", -1)))
		if letter >= 0 and not out.has(letter): out[letter] = DuelGeometry.zone(p, z)
	return out


func _raise_letters(spots: Dictionary, fresh: int, ends: float) -> Dictionary:
	var work := _raise("letters", func() -> RefCounted: return Rule.Letters.new(families.forge, spots, fresh), INF, ends)
	work["speed"] = 2.0 if style == "short" else 1.0
	return work


## Llega una letra.
func _write(event: Dictionary, p: int) -> int:
	var letter := int(event["letter"])
	var spots := _letters(p)
	spots[letter] = event["source_pos"]
	return _claim(event, _ticks(_raise_letters(spots, letter, Rule.Letters.ENDS), Rule.Letters.FREE))


## Las cinco: el duelo se acaba.
func _finish_word(event: Dictionary, p: int) -> int:
	var spots := _letters(p)
	if spots.is_empty(): return 0
	event.erase("opening_ticks")   # la cortina original taparia las letras: ya oscurece el escenario
	return _claim(event, _ticks(_raise_letters(spots, -1, Rule.Letters.LAST), Rule.Letters.LAST))
