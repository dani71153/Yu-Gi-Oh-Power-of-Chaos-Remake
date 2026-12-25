extends "res://scenes/duel/duel_fx_layer.gd"
## Las magias y trampas de Kaiba que no estan en estrellas, familias ni sueltas (Pen de Kaiba, K16):
## barrer filas, borrar, negar, controlar, la mano, volver del cementerio, posiciones, continuas y
## Destiny Board. Cada grupo tiene su maquina en duel_machines_break/rule/trade_kaiba.gd; aqui se
## decide cuando nace, donde espera y cuando sigue.
##
## Las maquinas van con lo que hace el motor, no con lo que dice la carta: si algo se niega o no hay a
## quien, no salen o se retiran. Trabajan en el escenario 3D de duel_spell_families_kaiba.gd.

const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Digital := preload("res://scenes/duel/duel_digital.gd")
const Break := preload("res://scenes/duel/duel_machines_break_kaiba.gd")
const Rule := preload("res://scenes/duel/duel_machines_rule_kaiba.gd")
const Trade := preload("res://scenes/duel/duel_machines_trade_kaiba.gd")

const CARDS := {
	1061: "sweep", 671: "sweep", 1080: "sweep", 1067: "sweep",
	1023: "cage", 1157: "cage", 1158: "cage", 1037: "cage", 655: "cage", 1211: "cage", 681: "cage", 680: "cage", 684: "cage", 686: "cage",
	939: "ring", 660: "crush",
	1028: "negate", 1029: "negate", 1030: "negate", 1031: "negate", 1019: "negate", 1021: "negate", 689: "negate", 1073: "negate",
	1068: "steal", 1220: "scan", 1074: "tailor",
	1070: "hand", 1071: "hand", 1077: "hand", 1081: "hand", 1205: "hand", 1025: "hand", 1045: "hand", 1065: "hand", 1011: "hand",
	1160: "print", 1159: "print", 317: "print", 1316: "recover",
	1064: "turn", 1177: "turn", 1072: "turn", 349: "turn", 970: "clamp",
	1154: "signal", 1033: "signal", 1180: "signal", 1066: "signal", 1078: "signal", 1063: "signal", 1069: "signal",
	1528: "letters", 1541: "letters", 1542: "letters", 1543: "letters", 1544: "letters"}
const DUSTER := 671
const DESTINY := 1067
const EXTERMINATION := 1158
const EXILE := 1037
const CONFISCATION := 1070
const DUO := 1071
const SENTRY := 1077
const EXCHANGE := 1205
const ROBBIN := 1045
const WINDSTORM := 1177
const CURSE := 1064
const LIGHT := 349
const DECREE := 1033
const TOLL := 1066
const ENERGY := 1078
const SERVANT := 1063
const CHORUS := 1069
const FOOLS := [689, 1073]         # Fake Trap y Fairy's Hand Mirror: el motor no avisa de que anulan
const WORD := [1528, 1541, 1542, 1543, 1544]
const DARK := 0.42                 # luz que queda en la mesa mientras trabajan
const GONE := 0.6                  # lo que se espera a una carta que ya dejo la mesa
const STUCK := 2.5                 # una carta apagada que el motor no retira: se enciende otra vez
const RUSH := 5.0                  # tras un clic
const PICKED := 1.25               # la carta elegida ya va de camino: el duelo sigue
const BACK := 2.1                  # barrido que devuelve a la mano: aparecen cuando llegan sus cubos
const CLOSED := 1.95               # impresora al reves: rodea la carta y espera
const STEP := 7.0                  # tics del motor entre dos cartas que destruye seguidas

var style := "auto"
var families: Node2D               # duel_spell_families_kaiba.gd: suyo es el escenario 3D
var attack: Node2D
var _live: Array = []              # cartas activadas que siguen en la mesa: {card, kind, p, z, at, object, speed, again, gone}
var _it := {}                      # la que esta resolviendo el motor
var _works: Array = []             # maquinas en marcha (ver _raise)
var _root: Node3D                  # el escenario que abrimos


func _init() -> void:
	super()
	name = "ExclusiveFx"
	z_index = 0


func reset() -> void:
	for work: Dictionary in _works.duplicate(): _end(work)
	_live.clear()
	_it = {}
	if _visual != null: _forget(false)


func busy() -> bool:
	return not _works.is_empty()


## Un clic: lo que esta en marcha acaba enseguida.
func hurry() -> void:
	if _works.is_empty(): return
	for work: Dictionary in _works: work["speed"] = RUSH
	if not _it.is_empty(): _it["speed"] = RUSH
	for event: Dictionary in _visual.pending:
		if event.get("kind", "") == "spell_hold": event["frames"] = 1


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


## Un tramo del que se encarga una maquina: un clic lo acaba.
func _claim(event: Dictionary, ticks: int) -> int:
	event["family_tag"] = {}
	return ticks


## El motor señala una carta.
func _aim(event: Dictionary, p: int) -> int:
	if _it.is_empty(): return 0
	var z := int(event["zone"])
	if event.get("hand", false):
		if _it["kind"] == "hand": _pick(p, DuelMem.LOC_HAND, z, int(_visual.table.hand[p][z].get("card", -1)), Trade.Pick.HOLD)
		return 0
	if z > 10: return 0
	var at := DuelGeometry.zone(p, z)
	var from: Vector2 = _it["at"]
	var work := {}
	match str(_it["kind"]):
		"cage": work = _raise_cage(at)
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
		if coils.get("kind", "") == "coils": return _claim(event, _go_on(coils, Rule.Coils.FREE))
	if _it.is_empty(): return 0
	match str(_it["kind"]):
		"sweep":
			if kind == "field_to_hand": return _claim(event, _sweep(p, int(event["zone"]), false))
		"cage":
			if kind == "field_to_banish":
				event.erase("banish_after")
				var work := _cut(p, int(event["zone"]), DuelMem.LOC_BANISH)
				work["cues"].append([Break.Cage.FREE - 0.1, "ignore"])
				return _claim(event, _ticks(work, Break.Cage.FREE))
		"steal", "tailor":
			if kind == "cmd84": return _carry_equip(event)
			if kind == "zone_move": return _carry(event)
		"hand": return _move_picked(event, p)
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
		_visual.wait_for(_go_on(work, Rule.Coils.FREE))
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
			var last := _cut(p, z, DuelMem.LOC_GRAVE)
			if int(_it["card"]) == EXILE:
				for other: Array in _same_kind(object): last = _cut(other[0], other[1], DuelMem.LOC_GRAVE, -0.12 * other[2])
			_visual.wait_for(_ticks(last, Break.Cage.FREE))
		"ring":
			if work.get("kind", "") != "ring": return 0
			var info := _info(p, z, object)
			_dress(work, func(rig: RefCounted) -> void: rig.take(info["texture"], info["roll"], info["tomb"]))
			_spend(p, z, object)
			work["shake"] = 1.16
			_visual.wait_for(_go_on(work, Break.Collar.FREE))
		"crush":
			if p == int(_it["p"]) or z > 4 or not _infect(): return 0
		_: return 0
	_visual.table.revision += 1
	return 2


# --- maquinas ----------------------------------------------------------------------------------

## Monta una maquina. Llega hasta la hora `hold` y espera a _go_on o a _let_go; `ends` es su final.
## Con `rate` -1 trabaja al reves. Sin ventana no se dibuja, pero cuenta el mismo tiempo.
func _raise(kind: String, make: Callable, hold: float, ends: float, cues := [], start := 0.0, rate := 1.0) -> Dictionary:
	var work := {"kind": kind, "owner": _it, "rig": null, "hub": null, "t": start, "hold": hold, "ends": ends, "rate": rate, "speed": float(_it.get("speed", 2.0)),
		"cues": cues.duplicate(), "held": [], "lay": INF, "idle": 0.0, "freed": hold == INF, "shake": INF}
	if _stage():
		work["hub"] = families.forge.hub()
		work["rig"] = _inside(work, make)
		work["rig"].pose(start)
	_works.append(work)
	return work


## Lo que se monte ahi dentro cuelga de su propio nodo y se va con ella.
func _inside(work: Dictionary, make: Callable) -> RefCounted:
	var whole: Node3D = families.forge.root
	families.forge.root = work["hub"]
	var made: RefCounted = make.call()
	families.forge.root = whole
	return made


func _dress(work: Dictionary, with: Callable) -> void:
	if work["rig"] == null: return
	_inside(work, func() -> RefCounted:
		with.call(work["rig"])
		return null)


func _lost() -> bool:
	return _root != null and not is_same(families.forge.root, _root)


## Abre el escenario, o sigue en el nuestro; false si aqui no se dibuja.
func _stage() -> bool:
	if _lost(): _drop_all()
	if _root != null: return true
	if families._rig != null: families._drop()
	families.forge.open(DARK)
	_root = families.forge.root
	return families.forge.active()


func _drop_all() -> void:
	_root = null
	for work: Dictionary in _works.duplicate(): _end(work)


## Tics del duelo hasta que la maquina llegue a esa hora.
func _ticks(work: Dictionary, until: float) -> int:
	return maxi(ceili(absf(until - float(work["t"])) * NativeClock.HZ / (tempo * float(work["speed"]))), 1)


## El motor ya dijo que hacer: la maquina deja de esperar. Devuelve los tics hasta la hora `until`.
func _go_on(work: Dictionary, until: float, last := INF) -> int:
	work["hold"] = last
	work["freed"] = true
	return _ticks(work, until)


## El motor siguio por otro lado: la maquina se retira.
func _let_go(work: Dictionary) -> void:
	if work["freed"]: return
	work["freed"] = true
	work["hold"] = INF
	match str(work["kind"]):
		"drone": work["t"] = maxf(float(work["t"]), Trade.Drone.LEAVES)
		"coils":
			work["lay"] = Rule.Coils.FREE
			if work["rig"] != null: work["rig"].stays = true
		"plates": pass
		"printer":
			work["rate"] = 1.0
			work["ends"] = Trade.Printer.ENDS
		_:
			work["rate"] = -2.0
			work["hold"] = 0.0
			work["ends"] = 0.0


## La mesa deja de dibujar una carta: la lleva la maquina.
func _hold(work: Dictionary, object: Dictionary) -> void:
	work["held"].append(object)
	_visual.offered.append(object)
	_visual.table.revision += 1


func _lay(work: Dictionary) -> void:
	for object: Dictionary in work["held"]: _visual.put_down(object)
	work["held"].clear()


func _end(work: Dictionary) -> void:
	_lay(work)
	_works.erase(work)
	if work["rig"] != null: work["rig"].close()
	if is_instance_valid(work["hub"]): work["hub"].queue_free()
	if _works.is_empty() and _root != null:
		if not _lost(): families.forge.close()
		_root = null


# --- tiempo ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _visual == null: return
	var real := NativeClock.ticks(delta) / NativeClock.HZ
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


func _advance(work: Dictionary, real: float) -> void:
	var was: float = work["t"]
	var rate: float = work["rate"]
	var now := was + real * tempo * float(work["speed"]) * rate
	now = minf(now, work["hold"]) if rate > 0.0 else maxf(now, work["hold"] if work["hold"] != INF else 0.0)
	work["t"] = now
	for cue: Array in work["cues"]:
		if rate > 0.0 and was <= float(cue[0]) and now > float(cue[0]): Audio.play_sfx("%s/voice/internal/%s.wav" % [_visual.game, cue[1]])
	if was <= float(work["shake"]) and now > float(work["shake"]) and attack != null and attack.shake != null: attack.shake.direct(2000, Vector2(0, 1), 1.0)
	if now >= float(work["lay"]) and not work["held"].is_empty(): _lay(work)
	work["idle"] = work["idle"] + real if is_equal_approx(now, was) else 0.0
	if work["kind"] == "coils" and work["idle"] > STUCK and _visual.active.is_empty(): _let_go(work)
	var rig: RefCounted = work["rig"]
	if rig != null:
		rig.now += real
		rig.others = 0.0
		for other: Dictionary in _works:
			if other["rig"] != null and not is_same(other, work): rig.others = maxf(rig.others, other["rig"].level)
		# Mientras el jugador elige casilla la mesa se queda clara.
		if work["kind"] == "drone": rig.calm = move_toward(rig.calm, 0.25 if work["idle"] > 0.4 else 1.0, real * 2.5)
		rig.pose(now)
	if now >= float(work["ends"]) if rate > 0.0 else now <= float(work["ends"]): _end(work)


# --- piezas comunes ----------------------------------------------------------------------------

static func _rest(p: int, z: int, object: Dictionary) -> Dictionary:
	return {"at": DuelGeometry.zone(p, z), "roll": (PI if p == 1 else 0.0) + (PI / 2.0 if z < 5 and bool(object.get("defense", false)) else 0.0)}


## Lo que una maquina necesita de una carta de la mesa: como se ve, como esta puesta y adonde va.
func _info(p: int, z: int, object: Dictionary, goes := DuelMem.LOC_GRAVE) -> Dictionary:
	var owner_ := int(object.get("owner", p))
	var tomb := DuelGeometry.location(owner_, goes)
	if goes == DuelMem.LOC_HAND: tomb = DuelCamera.unproject(Vector2(525, 585 if owner_ == 0 else 15))
	return _rest(p, z, object).merged({"texture": _card_texture(int(object["card"]), bool(object.get("face", true))), "tomb": tomb})


func _monsters(sides: Array, pass_: Callable) -> Array:
	var out := []
	for p: int in sides:
		for z in 5:
			var object: Dictionary = _visual.table.field[p][z]
			if int(object.get("card", -1)) >= 0 and not object.has("moving") and not _visual.aloft(object) and pass_.call(object): out.append([p, z, object])
	return out


## Centro en pantalla de la capsula de LP.
func _capsule(p: int) -> Vector2:
	return Art.LIFE_AT[p] + families._capsule() / 2.0


func _raise_cage(at: Vector2, start := 0.0) -> Dictionary:
	var from: Vector2 = _it["at"]
	return _raise("cage", func() -> RefCounted: return Break.Cage.new(families.forge, at, from), Break.Cage.HOLD, Break.Cage.ENDS, [[0.05, "card_move"], [0.26, "equip"], [0.70, "attack"], [1.30, "card_normal_brake"]], start)


func _raise_drone(at: Vector2) -> Dictionary:
	var from: Vector2 = _it["at"]
	return _raise("drone", func() -> RefCounted: return Trade.Drone.new(families.forge, at, from), Trade.Drone.HOLD, Trade.Drone.ENDS, [[0.02, "card_move"], [0.42, "cursor"], [0.90, "equip"], [1.72, "card_move"]])


# --- barrido -----------------------------------------------------------------------------------

## Con la primera carta sale el puente y se las lleva todas. Devuelve los tics de esta.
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
	var from: Vector2 = _it["at"]
	var cues := [[0.05, "equip"]]
	var rows := {}
	for one: Dictionary in cards: rows[one["at"].y] = true
	for y: float in rows: cues.append([0.42 + (y - 30.0 - Break.Bridge.FROM) / 380.0, "card_normal_brake" if broken else "card_move"])
	var work := _raise("bridge", func() -> RefCounted: return Break.Bridge.new(families.forge, Digital.CYAN, cards, from), INF, Break.Bridge.ENDS, cues)
	_visual.table.revision += 1
	# El motor aun las retira de una en una: mientras, el puente acaba.
	var whole := _ticks(work, Break.Bridge.FREE if broken else BACK)
	return maxi(whole - int(STEP * (cards.size() - 1)), int(whole * 0.6))


# --- borrado -----------------------------------------------------------------------------------

## La jaula corta la carta de esa casilla; si no habia ninguna esperando, sale ahora.
func _cut(p: int, z: int, goes: int, start := 0.0) -> Dictionary:
	var object: Dictionary = _visual.table.field[p][z]
	var info := _info(p, z, object, goes)
	var work := _aimed(p, z)
	if work.get("kind", "") != "cage": work = _raise_cage(info["at"], start)
	_dress(work, func(rig: RefCounted) -> void: rig.take(info["texture"], info["roll"], info["tomb"]))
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


# --- negacion ----------------------------------------------------------------------------------

## El motor anula la carta de esa casilla: las bobinas la apagan y esperan a que la retire.
func _negate(event: Dictionary, p: int, z: int) -> int:
	var object: Dictionary = _visual.table.field[p][z]
	if int(object.get("card", -1)) < 0 or _visual._taken_at(p, z): return 0
	var entry := _entry(p, z)
	if not entry.is_empty():
		for work: Dictionary in _works:
			if is_same(work["owner"], entry): _let_go(work)
	return _claim(event, _ticks(_fry(p, z, object), Rule.Coils.HOLD))


func _fry(p: int, z: int, object: Dictionary) -> Dictionary:
	var info := _info(p, z, object)
	var from: Vector2 = _it.get("at", info["at"])
	var work := _raise("coils", func() -> RefCounted: return Rule.Coils.new(families.forge, info["at"], info["texture"], info["roll"], info["tomb"], from), Rule.Coils.HOLD, Rule.Coils.ENDS, [[0.05, "card_move"], [0.36, "attack"], [1.04, "card_attacked_brake"]])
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
		_visual.wait_for(_ticks(work, Rule.Coils.FREE))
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
	if int(_it["p"]) == 1 or int(_it["card"]) not in [CONFISCATION, SENTRY, EXCHANGE, DUO]: return
	var hand: Array = _visual.table.hand[1]
	if hand.is_empty(): return
	var spots := []
	var faces := []
	for i in hand.size():
		spots.append(_hand_spot(1, i))
		if int(_it["card"]) != DUO: faces.append(_card_texture(int(hand[i].get("card", 0)), true))
	var middle: Vector2 = _hand_spot(1, 0).lerp(_hand_spot(1, hand.size() - 1), 0.5)
	var from: Vector2 = _it["at"]
	var size: float = _hand_look(1, 0)[0]
	var work := _raise("rail", func() -> RefCounted: return Trade.Rail.new(families.forge, faces, spots, middle, size, from), INF, Trade.Rail.ENDS, [[0.05, "card_move"], [0.28, "equip"], [0.42, "card_open"]])
	_visual.wait_for(_ticks(work, Trade.Rail.FREE))


## Centro en pantalla de una carta de la mano.
func _hand_spot(p: int, i: int) -> Vector2:
	var at: Vector2 = _visual.hand(p, i, _visual.table.hand[p].size())
	return DuelCamera.project_rival_hand(at) if p == 1 else at


## [tamaño respecto a una carta de la mesa, giro] con que se ve una carta de la mano.
func _hand_look(p: int, i: int) -> Array:
	var at: Vector2 = _visual.hand(p, i, _visual.table.hand[p].size())
	var pose := DuelGeometry.hand_pose(at)
	var fit := DuelCamera.affine_at(at)
	return [float(pose[0]) * DuelGeometry.HAND_SIZE.x / 50.0 * fit.x.length(), float(pose[1])]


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
	var work := _raise("pick", func() -> RefCounted:
		var forge: Forge = families.forge
		var here := Transform3D(Basis(Vector3.UP, -turn) * Basis.from_scale(Vector3.ONE * size), forge.above(spot, 8.0))
		var up := spot + Vector2(0, 62.0 if spot.y < 300.0 else -96.0)
		return Trade.Pick.new(forge, texture, here, Transform3D(Basis.from_scale(Vector3.ONE * maxf(size, 1.24)), forge.above(up, 60.0)), goal), hold, Trade.Pick.ENDS, [[0.02, "cursor"], [0.52, "card_normal_brake"]])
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
	return _claim(event, _go_on(work, PICKED))


func _picked(p: int, slot: int) -> Dictionary:
	for work: Dictionary in _works:
		if work["kind"] == "pick" and not work["freed"] and work["cell"] == ["hand", p, slot]: return work
	return {}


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
	var work := _raise("printer", func() -> RefCounted: return Trade.Printer.new(families.forge, DuelGeometry.zone(p, z), texture, (PI if p == 1 else 0.0) + (PI / 2.0 if flags & 1 else 0.0), tomb, from), INF, Trade.Printer.ENDS, [[0.05, "equip"], [1.76, "card_move"]])
	return _claim(event, _ticks(work, Trade.Printer.FREE))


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
	return _claim(event, _ticks(_it["plates"], Rule.Plates.HOLD))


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
	var from: Vector2 = _it["at"]
	var source := Color(1.0, 0.25, 0.6) if int(_it["card"]) == WINDSTORM else Digital.CYAN
	var work := _raise("plates", func() -> RefCounted: return Rule.Plates.new(families.forge, cards, from, source), Rule.Plates.HOLD, Rule.Plates.ENDS, [[0.05, "card_move"], [0.36, "equip"], [0.55, "attack"] if turned or flipped else [0.55, "chain"]])
	work["lay"] = Rule.Plates.FREE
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
	var place: Vector2 = _it["at"]
	var work := _raise("tower", func() -> RefCounted: return Rule.Tower.new(families.forge, spots, place), INF, Rule.Tower.ENDS, [[0.05, "card_move"], [0.30, "equip"], [0.62, "chain"]] + ([[1.0, "equip"]] if not spots.is_empty() else []))
	_visual.wait_for(_ticks(work, Rule.Tower.FREE))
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
