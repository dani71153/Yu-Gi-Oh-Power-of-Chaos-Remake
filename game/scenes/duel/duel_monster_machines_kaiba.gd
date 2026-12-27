extends "res://scenes/duel/duel_machine_crew_kaiba.gd"
## Monstruos con efecto de Kaiba (Pen de Kaiba, K23): a cada uno le toca una de dieciseis maquinas
## (duel_monsters_cards/arms/core_kaiba.gd). Aqui se decide cuando nace cada una, donde espera al motor
## y cuando sigue el duelo; el turno comun es duel_machine_crew_kaiba.gd.
##
## Van con lo que hace el motor, no con lo que dice la carta: si algo se niega o no hay a quien, no
## salen o se retiran. Las del rival se montan giradas media vuelta (ver _side).

const Cards := preload("res://scenes/duel/duel_monsters_cards_kaiba.gd")
const Arms := preload("res://scenes/duel/duel_monsters_arms_kaiba.gd")
const Core := preload("res://scenes/duel/duel_monsters_core_kaiba.gd")
const Guard := preload("res://scenes/duel/duel_machines_guard_kaiba.gd")
const Lab := preload("res://scenes/duel/duel_monsters_lab_kaiba.gd")

const HEAD := 20                   # Exodia the Forbidden One
const PIECES := [20, 18, 16, 17, 19]   # en el orden de las esquinas de la camara, desde arriba
const MONSTERS := {
	1123: "hangar", 1108: "hangar", 1119: "hangar", 1117: "hangar", 1120: "hangar", 1110: "hangar", 1114: "hangar", 1115: "hangar",
	47: "drum", 573: "drum", 424: "drum", 1109: "drum", 1122: "drum", 427: "drum", 101: "drum", 170: "drum",
	496: "shuffle", 198: "shuffle", 478: "shuffle", 161: "shuffle",
	540: "catapult", 1049: "catapult", 94: "catapult",
	500: "jaws", 119: "jaws", 499: "jaws",
	223: "saw", 468: "saw", 83: "saw", 582: "saw", 39: "saw",
	561: "shredder", 113: "shredder", 610: "shredder",
	640: "turntable", 552: "turntable",
	261: "booster", 82: "booster", 98: "booster",
	370: "dome", 371: "dome", 372: "dome", 609: "dome", 1332: "dome", 1044: "dome",
	742: "guns", 15: "coin", 428: "coin", 366: "coin",
	511: "rail", 88: "rail", 483: "rail", 533: "rail", 265: "rail",
	731: "bomb", 416: "bomb", 393: "bomb",
	1106: "core", 590: "core", 57: "mines", 1901: "mines"}
## Los que reparten fuerza mientras esten en la mesa: [atributo que sube, atributo que baja].
const AURAS := {627: ["dark", "light"], 523: ["water", "fire"], 608: ["wind", "earth"], 491: ["light", "dark"], 526: ["earth", "wind"], 597: ["fire", "water"]}
const LONERS := [515, 367, 234, 553, 11, 98]   # y los que solo se la dan a si mismos
const FILED := [47, 573, 424, 1109, 1122]   # las que buscan en el deck con la torre de datos; las demas, con el tambor
const CLONED := [1114, 1115]       # las que llaman a sus copias: tubos de clonacion en vez de hangar
const THUNDER := 424
const GERM := 1114
const CASTLE := 82
const WIZARD := 15
const JIGEN := 731
const JUGGLER := 416
const SCORPION := 393
const CYBER := 1106
const WORM := 561
const ZOMBIE := 2                  # tipo de monstruo en las tablas del motor
const SHIELDS := {370: Color(1.0, 0.72, 0.12), 371: Color(0.25, 1.0, 0.45), 372: Color(0.20, 0.55, 1.0), 609: Color(1.0, 0.86, 0.25), 1332: Color(0.70, 0.35, 1.0), 1044: Color(1.0, 0.35, 0.60)}
const CALL := [10, 5]              # tics en que se señala al monstruo, version entera y corta
const SIGN := 0.55                 # segundos que se ve esa señal
const TALLY := 1.25                # y la cifra de los LP
const DROP := 0.4                  # lo que tardan los LP en bajar
const COUNTER := 32                # tics que necesita el contador de la casilla
const STUCK := 3.0                 # una maquina que el motor no usa se retira
const LULL := [0.35, 0.6]          # segundos sin avisos para dar por acabado el reparto; Cyber Jar descubre el mazo entre carta y carta
const FEW := 3                     # cartas distintas que bastan para que un tambor no parezca vacio
const PAUSE := 0xf1                # orden del motor que solo cuenta tics
const FLIP := 0.40                 # segundos que tarda el motor en descubrir la carta del mazo
const SEEN := 0.30                 # y los que se deja ver la que acaba de salir del nucleo
const MOVED := ["move", "summon", "special", "set", "flip", "change_position", "offer", "sacrifice_release"]

var life: Node2D
var _sign := {}                    # el monstruo que usa su efecto: {at, tone, age}
var _tally := {}                   # LP que quita un cañon: {side, amount, lp, age}
var _landed: Array = []            # casillas a las que acaba de llegar o darse la vuelta un monstruo
var _seen: Array = []              # los que ya han repartido su fuerza
var _armed: Array = []             # los Jigen Bakudan con la bomba puesta
var _shown := {}                   # cartas continuas ya vistas en este duelo, para la version corta


func _init() -> void:
	super()
	name = "MonsterMachines"
	z_index = 0


func reset() -> void:
	super()
	_sign = {}
	_tally = {}
	_landed.clear()
	_seen.clear()
	_shown.clear()
	_armed.clear()
	_refresh()


static func monster_of(card: int) -> String:
	return MONSTERS.get(card, "")


# --- sitios ------------------------------------------------------------------------------------

## Giro con el que se monta la maquina de un jugador: la del rival, media vuelta sobre la mesa.
func _side(p: int) -> Array:
	return [HEART, PI] if p == 1 else []


## Un sitio de la mesa visto desde una maquina girada.
static func _seen_from(turned: Array, at: Vector2) -> Vector2:
	return at if turned.is_empty() else (at - turned[0]).rotated(-float(turned[1])) + turned[0]


## Lo mismo con un punto en el aire.
static func _air_from(turned: Array, at: Vector3) -> Vector3:
	if turned.is_empty(): return at
	var pivot := Forge.place(turned[0].x, turned[0].y)
	return Basis(Vector3.UP, float(turned[1])) * (at - pivot) + pivot


## Carta de la mano, en el aire.
func _in_hand(p: int, slot: int) -> Vector3:
	return families.forge.above(_hand_spot(p, slot), 12.0) if families.forge.active() else Vector3.ZERO


func _place_of(p: int, loc: int) -> Vector2:
	return DuelGeometry.zone(p, loc) if loc < 11 else DuelGeometry.location(p, loc)


# --- avisos de la presentacion -----------------------------------------------------------------

## Un monstruo usa su efecto. Devuelve los tics de su aviso; 0 = el de siempre.
func call_up(event: Dictionary, full: bool) -> int:
	var card := int(event.get("card", -1))
	var p := int(event.get("p", 0)) & 1
	var loc := int(event.get("loc", -1))
	_settle()
	if loc < 0 or (loc == DuelMem.LOC_HAND) != (monster_of(card) == "mines"): return 0
	_it = {"card": card, "kind": monster_of(card), "p": p, "z": loc, "at": _place_of(p, loc), "speed": 1.0 if full else 2.0, "targets": []}
	if loc < 5: _it["object"] = _visual.table.field[p][loc]
	match str(_it["kind"]):
		"mines": return _claim(event, _float_mines(event, p))
		"dome": if card != 1332: return _claim(event, _shield(_attacker()))
		"booster":
			if card == CASTLE: return _claim(event, _share(p, loc, _zombies(), _tone(card)))
			if card in LONERS and loc < 5: return _claim(event, _share(p, loc, [[p, loc, 1]], _tone(card)))
		"bomb":
			# Jigen Bakudan la coloca al darse la vuelta; la segunda vez que avisa es que estalla.
			if card == JIGEN and loc < 5 and not _armed.any(func(other: Dictionary) -> bool: return is_same(other, _it["object"])):
				_armed.append(_it["object"])
				return _claim(event, _arm(_it["at"], 1))
	_sign = {"at": _it["at"], "tone": _tone(card), "age": 0.0}
	return _claim(event, _paced(CALL[0 if full else 1]))


## Tics que debe durar un tramo si lo dibuja una de estas maquinas; 0 = no es cosa suya.
func notice(event: Dictionary) -> int:
	var p := int(event.get("p", 0)) & 1
	var mode := str(event["mode"])
	if mode == "resolve" and not _it.is_empty() and [p, int(event["zone"])] != [_it["p"], _it["z"]]: _settle()
	if mode != "pile_flip" and (mode != "move" or event.get("kind", "") != "draw"): _send_dealt()
	_mind_arrival(event, p)
	if _it.is_empty(): return 0
	match mode:
		"card_blink": if event.has("zone") and not event.get("hand", false): return _aim(event, p, int(event["zone"]))
		"move": return _move(event, p)
		"special": return _call_other(event, p)
		"flip": return _reveal(p, clampi(int(event.get("zone", 0)), 0, 10))
		"coin": return _toss(event, p)
		"zone_swap": return _swap(event)
		"zone_counter": if _it["card"] == SCORPION: return _claim(event, maxi(_arm(DuelGeometry.zone(p, int(event["zone"])), 3), COUNTER))
		"offer": return _offer(event, p)
		"lp_hold": return _shoot(event, p)
		"shuffle":
			if _it["kind"] == "shuffle":
				var ticks := _ticks(_spin(p, [], DuelMem.LOC_DECK), Cards.Carousel.BACK)
				_it = {}
				return _claim(event, ticks)
	return 0


## El motor señala una carta de la mesa.
func _aim(event: Dictionary, p: int, z: int) -> int:
	if z > 10: return 0
	var at := DuelGeometry.zone(p, z)
	var object: Dictionary = _visual.table.field[p][z]
	var work := {}
	match str(_it["kind"]):
		"jaws": work = _raise_jaws(p, z, object)
		"saw": work = _raise_saw(at)
		"catapult": work = _raise_catapult(p, z, object)
		"guns":
			var turned := _side(int(_it["p"]))
			var from := _seen_from(turned, _it["at"])
			work = _raise("guns", func() -> RefCounted: return Arms.Revolver.new(families.forge, from, _seen_from(turned, at)), Arms.Revolver.HOLD, Arms.Revolver.ENDS, [[0.05, "card_move"], [0.30, "equip"]], 0.0, 1.0, turned)
		"rail": if p == int(_it["p"]): work = _raise_rail(1 - p, Arms.Railgun.HOLD)
		"dome": return _claim(event, _shield([p, z]))
		"bomb": _it["targets"].append([p, z])
	if not work.is_empty(): work["cell"] = [p, z]
	return 0


## Maquina que espera sobre esa casilla.
func _aimed(p: int, z: int) -> Dictionary:
	for work: Dictionary in _works:
		if work.get("cell", []) == [p, z] and not work["freed"]: return work
	return {}


func _of_kind(kind: String) -> Dictionary:
	for work: Dictionary in _works:
		if work["kind"] == kind and work["rate"] > 0.0: return work
	return {}


func _move(event: Dictionary, p: int) -> int:
	var kind := str(event.get("kind", ""))
	var src: Array = event.get("src", [])
	var from := int(src[1]) if src.size() > 2 else -1
	var to := int(event["dst"][1]) if event.has("dst") else -1
	match str(_it["kind"]):
		"catapult": if kind == "field_to_hand" and event.has("zone"): return _launch(event, p, int(event["zone"]))
		"drum": if from in [DuelMem.LOC_DECK, DuelMem.LOC_GRAVE] and to == DuelMem.LOC_HAND and kind != "draw": return _claim(event, _search(event, p, from))
		"shuffle":
			# La carta que vuelve la mueve el motor: el tambor baraja encima del mazo.
			if to == DuelMem.LOC_DECK and _of_kind("drum").is_empty(): _spin(p, [], DuelMem.LOC_DECK)
		"shredder": if from == (DuelMem.LOC_DECK if _it["card"] == WORM else DuelMem.LOC_HAND) and to == DuelMem.LOC_GRAVE: return _claim(event, _shred(event, src))
		"turntable": if kind == "zone_move": return _cross(event)
		"core":
			var core := _of_kind("core")
			# Un descarte de despues del reparto, o con Cyber Jar, es de otra carta (Thunder Dragon).
			if from == DuelMem.LOC_HAND and to == DuelMem.LOC_GRAVE: return _claim(event, _empty_hands()) if _it["card"] != CYBER and not core.has("last") else 0
			if kind == "draw":
				if not core.is_empty(): return _deal(event, p)
				_it = {}           # no habia manos que tragar
		"mines": if from == DuelMem.LOC_HAND and p == int(_it["p"]): return _guard_life(event, p, int(src[2]))
	return 0


## El motor destruye una carta. 0 = no es cosa suya, 1 = rota, 2 = la retira una maquina.
func fell(p: int, z: int) -> int:
	var object: Dictionary = _visual.table.field[p][z]
	if int(object.get("card", -1)) < 0: return 0
	if _spent.any(func(entry: Array) -> bool: return is_same(entry[2], object)): return 2
	if _it.is_empty(): return 0
	var work := _aimed(p, z)
	# Quien ataca espera en el aire: lo rompe su capa.
	if _visual.aloft(object) and not work.get("held", []).any(func(held: Dictionary) -> bool: return is_same(held, object)):
		if not work.is_empty(): _let_go(work)
		return 0
	var info := _info(p, z, object)
	match str(_it["kind"]):
		"jaws":
			if work.is_empty(): work = _raise_jaws(p, z, object, 0.0)
			var tomb := _seen_from([info["at"], info["roll"]], info["tomb"])
			_dress(work, func(rig: RefCounted) -> void: rig.take(info["texture"], tomb))
			_visual.wait_for(_go_on(work, Arms.Jaws.FREE))
		"saw":
			if z < 5: return 0
			if work.is_empty(): work = _raise_saw(info["at"])
			_dress(work, func(rig: RefCounted) -> void: rig.take(info["texture"], info["roll"], info["tomb"]))
			_visual.wait_for(_go_on(work, Arms.Saw.FREE))
		"guns":
			if work.is_empty(): return 0
			var turned := _side(int(_it["p"]))
			_dress(work, func(rig: RefCounted) -> void: rig.take(info["texture"], info["roll"] - (PI if not turned.is_empty() else 0.0), _seen_from(turned, info["tomb"])))
			work["shake"] = 1.36
			_visual.wait_for(_go_on(work, Arms.Revolver.FREE))
		"core":
			if _it["card"] != CYBER or z > 4: return 0
			_swallow()
			return 2
		"bomb": return _burst(p, z, info)
		_: return 0
	_spend(p, z, object)
	_visual.table.revision += 1
	return 2


# --- cepo, sierra y catapulta ------------------------------------------------------------------

func _raise_jaws(p: int, z: int, object: Dictionary, start := 0.0) -> Dictionary:
	var rest := _rest(p, z, object)
	return _raise("jaws", func() -> RefCounted: return Arms.Jaws.new(families.forge, rest["at"]), Arms.Jaws.HOLD, Arms.Jaws.ENDS, [[0.05, "card_move"], [0.28, "equip"], [0.80, "card_attacked_brake"]], start, 1.0, [rest["at"], rest["roll"]])


func _raise_saw(at: Vector2) -> Dictionary:
	return _raise("saw", func() -> RefCounted: return Arms.Saw.new(families.forge, at), Arms.Saw.HOLD, Arms.Saw.ENDS, [[0.05, "card_move"], [0.24, "equip"], [0.66, "attack"], [1.14, "card_normal_brake"]])


## La que se señalo se descubre. Si no era de su tipo el motor la vuelve a tapar: la sierra se guarda.
func _reveal(p: int, z: int) -> int:
	var work := _aimed(p, z)
	if work.get("kind", "") == "saw" and bool(_visual.table.field[p][z].get("face", true)): _let_go(work)
	return 0


## Apunta hacia la mano de su dueño.
func _raise_catapult(p: int, z: int, object: Dictionary) -> Dictionary:
	var info := _info(p, z, object)
	var turned := [info["at"], PI] if int(object.get("owner", p)) == 0 else []
	var roll: float = info["roll"] - (PI if not turned.is_empty() else 0.0)
	var work := _raise("catapult", func() -> RefCounted: return Cards.Catapult.new(families.forge, info["at"], info["texture"], Assets.texture(BACK_TEXTURE), roll), Cards.Catapult.HOLD, Cards.Catapult.ENDS, [[0.05, "card_move"], [0.42, "equip"], [0.92, "attack"]], 0.0, 1.0, turned)
	work["cell"] = [p, z]
	if not _visual.aloft(object): _hold(work, object)
	return work


func _launch(event: Dictionary, p: int, z: int) -> int:
	var object: Dictionary = _visual.table.field[p][z]
	if int(object.get("card", -1)) < 0: return 0
	var work := _aimed(p, z)
	if work.is_empty(): work = _raise_catapult(p, z, object)
	_spend(p, z, object)
	_visual.table.revision += 1
	event["hide"] = [DuelGeometry.zone(p, z)]
	return _claim(event, _go_on(work, Cards.Catapult.FREE))


# --- cartas que se buscan, se descartan o se llaman --------------------------------------------

## Cartas de un monton que se pueden enseñar; las del rival, por detras.
func _some_of(p: int, loc: int) -> Array:
	var out := []
	if p == 0:
		var duel: Duel = _visual._duel_ref
		var lists := {DuelMem.LOC_DECK: [DuelMem.P_DECK_N, DuelMem.P_DECK], DuelMem.LOC_GRAVE: [DuelMem.P_GRAVE_N, DuelMem.P_GRAVE]}
		for slot in duel.m.u8(DuelMem.pl(p) + int(lists[loc][0])): out.append(duel.cards.id_of(duel.m.u16(DuelMem.pl(p) + int(lists[loc][1]) + slot * 4) & 0xfff))
		out.shuffle()
		# Primero las que ya estan en memoria, y de las otras las justas: cada una se lee del disco.
		var near := out.filter(func(card: int) -> bool: return Assets.in_memory(CardDB.picture_of(card)))
		out = near if near.size() >= FEW else near + out.filter(func(card: int) -> bool: return card not in near).slice(0, FEW - near.size())
		out = out.slice(0, Cards.Carousel.MANY).map(func(card: int) -> Texture2D: return CardDB.card_texture(card))
	if out.is_empty(): out.append(Assets.texture(BACK_TEXTURE))
	return out


## El tambor gira junto al monton. `chosen`: [textura, sitio de la mano]; vacio, solo baraja.
func _spin(p: int, chosen: Array, loc: int) -> Dictionary:
	var turned := _side(p)
	var fronts := _some_of(p, loc)
	if not chosen.is_empty():
		while fronts.size() < 4: fronts.append(fronts[fronts.size() - 1])
		fronts[2] = chosen[0]
	var goal: Vector2 = _seen_from(turned, chosen[1]) if not chosen.is_empty() else Vector2.ZERO
	var pile := _seen_from(turned, DuelGeometry.location(p, loc))
	return _raise("drum", func() -> RefCounted: return Cards.Carousel.new(families.forge, Vector2(603, 384), fronts, Assets.texture(BACK_TEXTURE), pile, goal, not chosen.is_empty()), INF, Cards.Carousel.ENDS if not chosen.is_empty() else Cards.Carousel.RESTS, [[0.05, "card_move"], [0.34, "equip"], [1.34, "cursor"], [1.66, "card_move"]], 0.0, 1.0, turned)


## La carta elegida sale del tambor y va a la mano.
func _search(event: Dictionary, p: int, from: int) -> int:
	var shown := p == 0 or bool(event.get("face_to", false))
	var texture := _card_texture(int(event.get("card", 0)), shown)
	var goal: Vector2 = event["to_pos"]
	if DuelGeometry.in_hand_area(goal): goal = DuelCamera.unproject(goal)
	if int(_it["card"]) in FILED and from == DuelMem.LOC_DECK: return _file(p, texture, goal)
	return _ticks(_spin(p, [texture, goal], from), Cards.Carousel.FREE)


## La torre de datos la encuentra en un cajon. La segunda de Thunder Dragon sale de la misma torre.
func _file(p: int, texture: Texture2D, goal: Vector2) -> int:
	var turned := _side(p)
	var back := Assets.texture(BACK_TEXTURE)
	var work := _of_kind("archive")
	var start := Lab.Archive.OUT
	var more := work.is_empty() and int(_it["card"]) == THUNDER
	if not work.is_empty() and float(work["t"]) <= float(work["last"]) + Lab.Archive.CLOSES: start = float(work["t"]) + Lab.Archive.AGAIN
	else:
		var fronts := _some_of(p, DuelMem.LOC_DECK)
		var pile := _seen_from(turned, DuelGeometry.location(p, DuelMem.LOC_DECK))
		work = _raise("archive", func() -> RefCounted: return Lab.Archive.new(families.forge, Vector2(640, 392), fronts, back, pile), INF, INF, [[0.05, "card_move"], [0.34, "equip"], [0.52, "cursor"]], 0.0, 1.0, turned)
	work["last"] = start
	work["ends"] = start + Lab.Archive.LASTS
	# Thunder Dragon: abierta mientras el motor pregunta si quieres la otra.
	work["hold"] = start + Lab.Archive.CLOSES if more else INF
	work["freed"] = not more
	work["cues"].append([start, "card_move"])
	_dress(work, func(rig: RefCounted) -> void: rig.take(texture, back, _seen_from(turned, goal), start))
	return _ticks(work, start + Lab.Archive.FLIGHT)


## Las cartas que se descartan entran una detras de otra en la trituradora.
func _shred(event: Dictionary, src: Array) -> int:
	var p := int(src[0]) & 1
	var tomb: Vector2 = DuelGeometry.location(int(event["dst"][0]) & 1, DuelMem.LOC_GRAVE)
	var work := _of_kind("shredder")
	if work.is_empty():
		work = _raise("shredder", func() -> RefCounted: return Cards.Shredder.new(families.forge, Vector2(420, 190) if p == 1 else Vector2(630, 400), tomb), INF, INF, [[0.05, "card_move"], [0.30, "equip"]])
		work["next"] = Cards.Shredder.FIRST
	var start: float = maxf(work["next"], work["t"])
	work["next"] = start + Cards.Shredder.EACH
	work["ends"] = start + Cards.Shredder.LAST
	work["cues"].append([start + 0.40, "card_normal_brake"])
	if work["rig"] != null:
		var from := _in_hand(p, int(src[2])) if int(src[1]) == DuelMem.LOC_HAND else Forge.place(DuelGeometry.DECK[p].x, DuelGeometry.DECK[p].y, 26)
		_dress(work, func(rig: RefCounted) -> void: rig.feed(CardDB.card_texture(int(event.get("card", 0))), Assets.texture(BACK_TEXTURE), from, start))
	return _ticks(work, work["next"])


## El que cayo llama a otro: sube por el hueco de su casilla.
func _call_other(event: Dictionary, p: int) -> int:
	if _it["kind"] != "hangar" or event.get("kind", "") != "special_summon": return 0
	var z := clampi(int(event.get("zone", 0)), 0, 4)
	var flags := int(event.get("flags", 2))
	var turned := _side(p)
	var texture := _card_texture(int(event.get("card", 0)), flags & 2 != 0)
	if int(_it["card"]) in CLONED:
		# El cable sale del que cayo: su casilla o el cementerio, que esta en la misma fila.
		var source := _seen_from(turned, _it["at"])
		if absf(source.y - DuelGeometry.zone(0, z).y) > 20.0: source = DuelGeometry.zone(0, z)
		var vat := _raise("vat", func() -> RefCounted: return Lab.Vat.new(families.forge, DuelGeometry.zone(0, z), source, texture, flags & 1 != 0), INF, Lab.Vat.ENDS, [[0.05, "card_move"], [0.32, "equip"], [1.10, "card_open"], [1.42, "card_move"]], 0.0, 1.0, turned)
		return _claim(event, _ticks(vat, Lab.Vat.FREE))
	var work := _raise("hangar", func() -> RefCounted: return Cards.Hangar.new(families.forge, DuelGeometry.zone(0, z), texture, families._ground(), _tone(int(_it["card"])), flags & 1 != 0), INF, Cards.Hangar.ENDS, [[0.05, "equip"], [0.40, "card_move"], [1.50, "card_open"]], 0.0, 1.0, turned)
	return _claim(event, _ticks(work, Cards.Hangar.FREE))


# --- plataforma giratoria ----------------------------------------------------------------------

func _raise_turntable(cards: Array) -> int:
	var middle := Vector2((cards[0]["at"].x + cards[0]["to"].x) / 2.0, 300.0)
	var work := _raise("turntable", func() -> RefCounted: return Cards.Turntable.new(families.forge, middle, cards), INF, Cards.Turntable.ENDS, [[0.05, "card_move"], [0.34, "equip"], [0.52, "card_move"], [1.40, "card_open"]])
	_it = {}
	return _ticks(work, Cards.Turntable.FREE)


func _swap(event: Dictionary) -> int:
	if _it["kind"] != "turntable": return 0
	var cells := [int(event["a"]), int(event["b"])].map(func(word: int) -> Array: return [word & 1, (word >> 8) & 15])
	var cards := []
	for i in 2:
		var info := _info(cells[i][0], cells[i][1], _visual.table.field[cells[i][0]][cells[i][1]])
		cards.append(info.merged({"to": DuelGeometry.zone(cells[1 - i][0], cells[1 - i][1])}))
	return _claim(event, _raise_turntable(cards))


## Mushroom Man #2 se va el solo al campo del rival.
func _cross(event: Dictionary) -> int:
	var from := int(event["from"])
	var to := int(event["to"])
	var info := _info(from & 1, (from >> 8) & 15, _visual.table.field[from & 1][(from >> 8) & 15])
	event["hide"] = [info["at"]]
	return _claim(event, _raise_turntable([info.merged({"to": DuelGeometry.zone(to & 1, (to >> 8) & 15)})]))


# --- energia -----------------------------------------------------------------------------------

## [p, z] de quien ataca, o vacio.
func _attacker() -> Array:
	var battle: Dictionary = _visual._battle
	return [int(battle["p"]), int(battle["zone"])] if int(battle["zone"]) in range(5) and int(battle["p"]) != int(_it["p"]) else []


## El escudo se levanta delante del monstruo y deja sin fuerza al de esa casilla.
func _shield(foe: Array) -> int:
	var turned := _side(int(_it["p"]))
	var place := _seen_from(turned, _it["at"]) if int(_it["z"]) < 5 else DuelGeometry.zone(0, 2)
	var to := Vector2.INF
	var texture: Texture2D = null
	var roll := 0.0
	if not foe.is_empty():
		var object: Dictionary = _visual.table.field[foe[0]][foe[1]]
		var rest := _rest(foe[0], foe[1], object)
		to = _seen_from(turned, rest["at"])
		# Quien ataca espera en el aire: lo dibuja su capa.
		if int(object.get("card", -1)) >= 0 and not _visual.aloft(object):
			texture = _card_texture(int(object["card"]), bool(object.get("face", true)))
			roll = rest["roll"] - (PI if not turned.is_empty() else 0.0)
	var tone: Color = SHIELDS[int(_it["card"])]
	# Cada guardian tiene el suyo (K26); los demas, la cupula.
	var type: GDScript = {370: Guard.Thunder, 371: Guard.Cyclone, 372: Guard.Tide}.get(int(_it["card"]), Core.Dome)
	var work := _raise("dome", func() -> RefCounted: return type.new(families.forge, place, to, texture, roll, tone), INF, type.ENDS, [[0.05, "card_move"], [0.26, "equip"]] + ([[0.76, "attack"]] if to != Vector2.INF else []), 0.0, 1.0, turned)
	return _ticks(work, type.FREE)


## El monstruo de esa casilla reparte fuerza: `cells` son [p, z, 1 o -1].
func _share(p: int, z: int, cells: Array, tone: Color) -> int:
	if cells.is_empty(): return _paced(CALL[1])
	var turned := _side(p)
	var targets := cells.map(func(cell: Array) -> Array: return [_seen_from(turned, DuelGeometry.zone(cell[0], cell[1])), cell[2]])
	var work := _raise("booster", func() -> RefCounted: return Core.Booster.new(families.forge, DuelGeometry.zone(0, z), targets, tone), INF, Core.Booster.ENDS, [[0.05, "card_move"], [0.30, "equip"], [0.66, "life_up"]], 0.0, 1.0, turned)
	return _ticks(work, Core.Booster.FREE)


func _zombies() -> Array:
	var tables = _visual._duel_ref.cards
	return _monsters([0, 1], func(o: Dictionary) -> bool: return bool(o.get("face", true)) and tables.type_of(tables.index_of(int(o["card"]))) == ZOMBIE).map(func(one: Array) -> Array: return [one[0], one[1], 1])


## Un monstruo llega a la mesa o se da la vuelta: puede que reparta fuerza en cuanto se pose.
func _mind_arrival(event: Dictionary, p: int) -> void:
	var z := -1
	match str(event["mode"]):
		"special", "flip", "change_position": z = int(event.get("zone", -1))
		"move": if event.has("dst") and int(event["dst"][1]) < 5: z = int(event["dst"][1]) + int(event["dst"][2])
	if z in range(5) and not _landed.has([p, z]): _landed.append([p, z])


func _greet_landed() -> void:
	if str(_visual.active.get("mode", "")) in MOVED: return
	for cell: Array in _landed.duplicate():
		var object: Dictionary = _visual.table.field[cell[0]][cell[1]]
		if object.has("moving") or _visual.aloft(object): continue
		# La mesa la enseña antes de que el motor la apunte: sin eso aun no hay fuerza que comparar.
		if int(object.get("card", -1)) >= 0 and _visual._duel_ref.m.u16(DuelMem.zone(cell[0], cell[1])) & 0xfff == 0: continue
		_landed.erase(cell)
		var card := int(object.get("card", -1))
		if card < 0 or not bool(object.get("face", true)) or not (AURAS.has(card) or card in LONERS): continue
		if _seen.any(func(other: Dictionary) -> bool: return is_same(other, object)): continue
		var cells := _helped(cell, card)
		if cells.is_empty(): continue
		_seen.append(object)
		var kept := _it
		_it = {"kind": "aura", "card": card, "speed": 1.0 if style == "full" or (style == "auto" and not _shown.has(card)) else 2.0}
		_shown[card] = true
		_visual.wait_for(_share(cell[0], cell[1], cells, _tone(card) if card in LONERS else ATTRIBUTE_TONES[AURAS[card][0]]))
		_it = kept


## A quien cambia de fuerza un monstruo de esa casilla.
func _helped(cell: Array, card: int) -> Array:
	if card in LONERS:
		var gained: bool = families.stats != null and int(families.stats._current(cell[0], cell[1])[0]) > int(CardDB.by_id(card).get("atk", 0))
		return [[cell[0], cell[1], 1]] if gained else []
	var out := []
	for one: Array in _monsters([0, 1], func(o: Dictionary) -> bool: return bool(o.get("face", true))):
		var way: int = AURAS[card].find(str(CardDB.by_id(int(one[2]["card"])).get("attribute", "")))
		if way >= 0: out.append([one[0], one[1], 1 if way == 0 else -1])
	return out


# --- monedas -----------------------------------------------------------------------------------

## El motor lanza una moneda, o las tres de Barrel Dragon.
func _toss(event: Dictionary, _p: int) -> int:
	var args: Array = event.get("args", [])
	if args.size() < 2: return 0
	var called := int(int(args[0]) == 0)
	if _it["kind"] == "guns":
		var work := _of_kind("guns")
		if work.is_empty(): return 0
		var luck := range(3).map(func(i: int) -> bool: return (~int(args[1]) >> i) & 1 == called)
		_dress(work, func(rig: RefCounted) -> void: rig.tell(luck))
		for i in 3: work["cues"].append([0.52 + 0.22 * i, "coin"])
		event["mute"] = true
		if luck.count(true) < 2: return _claim(event, _go_on(work, Arms.Revolver.TOLD))
		work["hold"] = Arms.Revolver.AIMED
		return _claim(event, _ticks(work, Arms.Revolver.TOLD))
	if _it["kind"] != "coin": return 0
	var win := int(int(args[1]) == 0) == called
	var from: Vector2 = _it["at"]
	var dial: bool = _it["card"] == WIZARD
	event["mute"] = true
	var tossed := _raise("coin", func() -> RefCounted: return Core.Coin.new(families.forge, HEART, from, dial, win), INF, Core.Coin.ENDS, [[0.05, "card_move"], [0.30, "coin"], [Core.Coin.FALLS, "equip" if win else "card_attacked_brake"]])
	return _claim(event, _ticks(tossed, Core.Coin.FREE))


# --- cañones -----------------------------------------------------------------------------------

## Cañon del monstruo `_it` contra los LP de un jugador.
func _raise_rail(side: int, hold: float) -> Dictionary:
	var turned := _side(int(_it["p"]))
	var from := _seen_from(turned, _it["at"])
	return _raise("rail", func() -> RefCounted: return Arms.Railgun.new(families.forge, from, _air_from(turned, families.forge.above(_capsule(side), 10.0))), hold, Arms.Railgun.ENDS, [[0.05, "card_move"], [0.34, "equip"], [0.80, "chain"], [Arms.Railgun.SHOT, "attack"]], 0.0, 1.0, turned)


## El monstruo ofrecido entra en la recamara, o le da su fuerza a Little Swordsman of Aile.
func _offer(event: Dictionary, p: int) -> int:
	var z := int(event["zone"])
	var object: Dictionary = _visual.table.field[p][z]
	if _it["kind"] == "booster": _it["fed"] = true
	if _it["kind"] != "rail" or p != int(_it["p"]) or int(object.get("card", -1)) < 0 or _visual.aloft(object): return 0
	var work := _of_kind("rail")
	if work.is_empty(): return 0
	var info := _info(p, z, object)
	var turned := _side(p)
	_dress(work, func(rig: RefCounted) -> void: rig.take(info["texture"], _seen_from(turned, info["at"]), info["roll"] - (PI if not turned.is_empty() else 0.0)))
	_spend(p, z, object)
	_visual.table.revision += 1
	work["hold"] = Arms.Railgun.LOADED
	return _claim(event, _ticks(work, 0.85))


## El motor va a quitar LP: dispara el cañon y los LP bajan con el impacto.
func _shoot(event: Dictionary, p: int) -> int:
	if int(event.get("amount", 0)) >= 0 or not (_it["kind"] == "rail" or _it["card"] == GERM): return 0
	var work := _of_kind("rail")
	if work.is_empty(): work = _raise_rail(p, INF)
	_tally = {"side": p, "amount": int(event["amount"]), "lp": _visual._duel_ref.m.u16(DuelMem.pl(p)), "age": -1.0, "work": work}
	var ticks := _go_on(work, Arms.Railgun.HIT + DROP * float(work["speed"]))
	event["frames"] = ticks
	return _claim(event, ticks)


func _advance_tally(real: float) -> void:
	if float(_tally["age"]) < 0.0:
		var work: Dictionary = _tally["work"]
		if float(work["t"]) < Arms.Railgun.HIT and _works.has(work): return
		_tally["age"] = 0.0
		if attack != null and attack.shake != null: attack.shake.direct(absi(int(_tally["amount"])), Vector2(0, 1 if int(_tally["side"]) == 0 else -1), 1.0)
		Audio.play_sfx(_visual.game + "/voice/internal/damage.wav")
	_tally["age"] += real
	if _visual.active.get("mode", "") == "lp_total": _tally["paid"] = true
	if not _tally.has("paid"):
		var part := clampf(float(_tally["age"]) * tempo / DROP, 0.0, 1.0)
		_visual.paid_lp[_tally["side"]] = maxi(0, int(_tally["lp"]) + (int(_tally["amount"]) if part >= 1.0 else int(_tally["amount"] * part / 10.0) * 10))
	if float(_tally["age"]) > TALLY: _tally = {}


# --- bombas ------------------------------------------------------------------------------------

## Coloca la bomba: enseña los turnos que le quedan y se guarda.
func _arm(at: Vector2, left: int) -> int:
	var work := _raise("bomb", func() -> RefCounted: return Arms.Bomb.new(families.forge, at, 0.0, left), Arms.Bomb.ARMED, INF, [[0.05, "card_move"], [0.36, "cursor"], [0.68, "cursor"]])
	work["armed"] = true
	return _ticks(work, Arms.Bomb.ARMED)


## Revienta: con la primera carta que cae se van todas las que el motor señalo, o todo el campo.
func _burst(p: int, z: int, info: Dictionary) -> int:
	if z > 4 or (_it["card"] == SCORPION and p == int(_it["p"])): return 0
	var falling := [[p, z, info]]
	var others: Array = _monsters([p], func(o: Dictionary) -> bool: return not is_same(o, _visual.table.field[p][z])) if _it["card"] == JIGEN else _it["targets"]
	for one: Array in others:
		var object: Dictionary = _visual.table.field[one[0]][one[1]]
		if [one[0], one[1]] != [p, z] and int(object.get("card", -1)) >= 0 and not _visual.aloft(object): falling.append([one[0], one[1], _info(one[0], one[1], object)])
	for one: Array in falling: _spend(one[0], one[1], _visual.table.field[one[0]][one[1]])
	_visual.table.revision += 1
	if _it["card"] == JIGEN: _visual.wait_for(_blow(_it["at"], 178.0, falling.map(func(one: Array) -> Dictionary: return one[2]), 0.0))
	else:
		var ticks := 0
		for i in falling.size(): ticks = _blow(falling[i][2]["at"], 0.0, [falling[i][2]], -0.16 * i)
		_visual.wait_for(ticks)
	return 2


func _blow(at: Vector2, wide: float, cards: Array, start: float) -> int:
	var work := _raise("bomb", func() -> RefCounted: return Arms.Bomb.new(families.forge, at, wide), INF, Arms.Bomb.ENDS, [[0.05, "card_move"], [0.36, "cursor"], [0.68, "cursor"], [1.0, "cursor"], [Arms.Bomb.BOOM, "card_attacked_brake"]], start)
	_dress(work, func(rig: RefCounted) -> void: rig.take(cards))
	work["shake"] = Arms.Bomb.BOOM
	return _ticks(work, Arms.Bomb.FREE)


# --- nucleo giroscopico ------------------------------------------------------------------------

func _raise_core(cards: Array) -> Dictionary:
	var work := _raise("core", func() -> RefCounted: return Core.Reactor.new(families.forge, HEART, cards.map(func(one: Dictionary) -> Dictionary: return one.merged({"at": Forge.place(one["at"].x, one["at"].y, 0.6)}, true) if one["at"] is Vector2 else one)), Core.Reactor.HOLD, INF, [[0.05, "card_move"], [0.34, "equip"], [0.60, "attack"], [Core.Reactor.BURST, "reborn"]])
	work["dealt"] = [0, 0]
	work["objects"] = []
	return work


## Cyber Jar: con el primero que cae se van todos los monstruos. El motor sigue rompiendolos mientras
## el nucleo traga: si esperase, la maquina se quedaria parada despues.
func _swallow() -> void:
	var cards := []
	for one: Array in _monsters([0, 1], func(_o: Dictionary) -> bool: return true):
		cards.append(_info(one[0], one[1], one[2]))
		_spend(one[0], one[1], one[2])
	_visual.table.revision += 1
	_raise_core(cards)


## Morphing Jar: con la primera carta se van las dos manos.
func _empty_hands() -> int:
	if not _of_kind("core").is_empty(): return 1
	var cards := []
	for p in 2:
		var hand: Array = _visual.table.hand[p]
		for slot in hand.size():
			var card := int(hand[slot].get("card", 0))
			_stage()
			cards.append({"texture": _card_texture(card, p == 0), "at": _in_hand(p, slot), "roll": PI if p == 1 else 0.0})
			_spend(p, -1, hand[slot])
			_visual.offered.append(hand[slot])
	_visual.table.revision += 1
	_raise_core(cards)
	return 1


## El nucleo ya acabo lo suyo y el motor solo cuenta tics: que pasen deprisa (normal_duel.gd).
func idles() -> bool:
	var work := _of_kind("core")
	if work.is_empty() or work.has("sent") or not _visual.active.is_empty() or not _visual.pending.is_empty() or _asked(): return false
	var t := float(work["t"])
	if work.has("last"): return _engine_op() == PAUSE and t >= float(work["last"]) + SEEN
	return t >= Core.Reactor.HOLD or (_engine_op() == PAUSE and t >= Core.Reactor.HOLD - FLIP * float(work["speed"]))


## El retrato de quien pierde un monstruo sale cuando el nucleo ya ha tragado.
func before_portrait() -> int:
	var work := _of_kind("core")
	return 0 if work.is_empty() or work.has("last") or float(work["t"]) >= Core.Reactor.HOLD else _ticks(work, Core.Reactor.HOLD)


func _engine_op() -> int:
	return _visual._duel_ref.cmd_op() & 0xfff if _visual._duel_ref != null else -1


## El motor espera una respuesta del jugador.
func _asked() -> bool:
	return _visual._duel_ref != null and not (_visual._duel_ref.dialog_open.is_empty() and _visual._duel_ref.list_open.is_empty())


## Una carta nueva sale del nucleo y se queda a la vista hasta que esten todas.
func _deal(event: Dictionary, p: int) -> int:
	var work := _of_kind("core")
	if work.has("sent"): return 0
	work["hold"] = INF
	work["freed"] = true
	var start := maxf(work["t"], Core.Reactor.BURST + 0.02)
	var k: int = work["dealt"][p]
	work["dealt"][p] += 1
	work["last"] = start
	var shown: bool = p == 0 or _it["card"] == CYBER
	_dress(work, func(rig: RefCounted) -> void: rig.deal(_card_texture(int(event.get("card", 0)), shown), Assets.texture(BACK_TEXTURE), k, 1.0 if p == 0 else -1.0, start))
	event["core_tag"] = work
	event.erase("draw_fx")         # sin el brillo del robo de siempre: sale del nucleo, no del mazo
	return _claim(event, _ticks(work, start + Core.Reactor.EACH))


## Ya no salen mas: se van todas a la mano.
func _send_dealt() -> void:
	var work := _of_kind("core")
	if work.is_empty() or not work.has("last") or work.has("sent"): return
	var when := maxf(work["t"], float(work["last"]) + 0.28 + Core.Reactor.SHOW)
	work["sent"] = true
	work["lay"] = when + Core.Reactor.LEAVE
	work["ends"] = when + Core.Reactor.LEAVE + 0.35
	work["cues"].append([when, "card_move"])
	if work["rig"] != null:
		var goals := []
		for pair: Array in work["objects"]:
			var slot: int = _visual.table.hand[pair[0]].find_custom(func(o: Dictionary) -> bool: return is_same(o, pair[1]))
			goals.append(_in_hand(pair[0], maxi(slot, 0)))
		work["rig"].send(when, goals)
	_visual.wait_for(_ticks(work, work["lay"]))


# --- Kuriboh y Exodia --------------------------------------------------------------------------

## Sale de la mano y se multiplica: las minas flotan hasta que el motor quita el daño.
func _float_mines(event: Dictionary, p: int) -> int:
	var hand: Array = _visual.table.hand[p]
	var slot := int(event.get("hand_slot", 0))
	if slot < 0 or slot >= hand.size():
		_it = {}
		return 0
	var turned := _side(p)
	var foe := _attacker()
	var to := _seen_from(turned, DuelGeometry.zone(foe[0], foe[1])) if not foe.is_empty() else DuelGeometry.zone(1, 2)
	var texture := CardDB.card_texture(int(_it["card"]))
	var work := _raise("mines", func() -> RefCounted: return Core.Mines.new(families.forge, DuelGeometry.zone(0, 2), to, texture), Core.Mines.HOLD, Core.Mines.ENDS, [[0.04, "card_move"], [0.30, "equip"], [0.76, "attack"], [0.88, "card_attacked_brake"]], 0.0, 1.0, turned)
	work["shake"] = 0.88
	_hold(work, hand[slot])
	return _ticks(work, Core.Mines.HOLD)


## El daño choca con las minas en vez de con los LP.
func _guard_life(event: Dictionary, p: int, slot: int) -> int:
	var work := _of_kind("mines")
	if work.is_empty(): return 0
	var number: Dictionary = _visual._lp_number.get(p, {})
	_visual._lp_number.erase(p)
	if number.get("modern", false) and attack != null and attack.direct != null: attack.direct._number = {}
	var hand: Array = _visual.table.hand[p]
	if slot < hand.size(): _spend(p, -1, hand[slot])
	var ticks := _go_on(work, Core.Mines.FREE)
	_it = {}
	return _claim(event, ticks)


## Las cinco piezas estan en la mano. `event["gather"]` es el tramo en que salen de ella.
func unseal(event: Dictionary, full: bool) -> int:
	var gather: Dictionary = event["gather"]
	var p := int(event.get("p", 0)) & 1
	_settle()
	_it = {"card": HEAD, "kind": "vault", "p": p, "z": 0, "at": HEART, "speed": 1.0 if full else 1.7, "targets": []}
	var hand: Array = _visual.table.hand[p]
	var drawn := _stage()
	var pieces := []
	for card: int in PIECES:
		var from := Vector3.ZERO
		for ghost: Dictionary in gather["ghosts"]:
			var slot := int(ghost["slot"])
			if int(ghost["card"]) != card or slot >= hand.size(): continue
			if drawn: from = _in_hand(p, slot)
			_spend(p, -1, hand[slot])
			_visual.offered.append(hand[slot])
		pieces.append([CardDB.card_texture(card), from])
	_visual.table.revision += 1
	var work := _raise("vault", func() -> RefCounted: return Core.Vault.new(families.forge, HEART, pieces), INF, Core.Vault.ENDS)
	work["shake"] = Core.Vault.OPENS
	var ticks := _ticks(work, Core.Vault.FED)
	gather["by_layer"] = true
	gather["frames"] = ticks
	gather["sounds"] = []
	for i in 5: gather["sounds"].append([1 + int(ticks * 0.17 * i), _visual.game + "/voice/internal/exodia_a.wav"])
	_claim(gather, ticks)
	event.erase("opening_ticks")   # la cortina original taparia el dibujo: ya oscurece el escenario
	var slow := Core.Vault.SLOW * float(_it["speed"])
	var total := maxi(ceili((Core.Vault.ENDS - Core.Vault.FED) * NativeClock.HZ / (tempo * slow)), 1)
	event["family_tag"] = {}
	event["sounds"] = []
	for cue: Array in [[0.0, "b"], [0.16, "c"], [0.36, "d"], [0.56, "e"]]:
		event["sounds"].append([maxi(int(total * float(cue[0])), 1), _visual.game + "/voice/internal/exodia_%s.wav" % cue[1]])
	return total


# --- tiempo ------------------------------------------------------------------------------------

## Se acabo el efecto en curso: lo que siguiera esperando se retira.
func _settle() -> void:
	for work: Dictionary in _works: _let_go(work)
	_it = {}


## El nucleo y la trituradora solo trabajan una vez: al irse, su monstruo ya acabo, y lo que se descarte
## o se rompa luego no es suyo.
func _end(work: Dictionary) -> void:
	super(work)
	if work["kind"] in ["core", "shredder"] and is_same(work["owner"], _it): _it = {}


func _retire(work: Dictionary) -> void:
	if work["kind"] == "archive": return   # se cierra sola: la carta ya esta en la mano
	if work["kind"] == "core":
		work["ends"] = work["t"] + 0.4
		if work["rig"] != null: work["rig"].send(work["t"], [])
	else: super(work)


func _process(delta: float) -> void:
	if _visual == null: return
	var real := NativeClock.ticks(delta) / NativeClock.HZ
	if not _spent.is_empty(): _forget(true)
	if _lost(): _drop_all()
	var mode := str(_visual.active.get("mode", ""))
	if not _it.is_empty() and (mode in ["phase_native", "next_turn", "attack", "banner"] or (mode == "card_effect" and not _visual.active.get("monster", false))): _settle()
	if not _landed.is_empty(): _greet_landed()
	# Little Swordsman of Aile: ya se llevaron al ofrecido y la fuerza es suya.
	if _it.get("fed", false) and mode != "offer":
		_it.erase("fed")
		_visual.wait_for(_share(_it["p"], _it["z"], [[_it["p"], _it["z"], 1]], _tone(int(_it["card"]))))
	for work: Dictionary in _works.duplicate(): _advance(work, real)
	if not _tally.is_empty(): _advance_tally(real)
	if not _sign.is_empty():
		_sign["age"] += real * tempo
		if float(_sign["age"]) > SIGN: _sign = {}
	# Lo que una maquina retiro y el motor al final no: vuelve a verse.
	if _works.is_empty() and _it.is_empty() and not _spent.is_empty(): _forget(false)
	if _drawn or not _sign.is_empty() or not _tally.is_empty():
		_refresh()
		_drawn = not _sign.is_empty() or not _tally.is_empty()


func _waits(work: Dictionary, real: float) -> void:
	var active: Dictionary = _visual.active
	match str(work["kind"]):
		"bomb": if work.has("armed") and float(work["t"]) >= Arms.Bomb.ARMED: _let_go(work)
		"archive":
			# Mientras enseña la carta o pregunta por la otra, abierta; si baraja, ya no hay mas.
			var calm: bool = active.is_empty() and _visual.pending.is_empty() and not _asked()
			work["quiet"] = float(work.get("quiet", 0.0)) + real if calm else 0.0
			if work["idle"] > 0.0 and (work["quiet"] > LULL[0] or active.get("kind", "") == "shuffle"): _let_go(work)
		"vault": if float(work["t"]) >= Core.Vault.FED and not work.has("slowed"):
			work["slowed"] = true
			work["speed"] = Core.Vault.SLOW * float(work["speed"])
		"core":
			# La carta que se acaba de robar la enseña el nucleo: la mano aun no.
			if is_same(active.get("core_tag"), work) and active.has("placed") and not work["held"].any(func(o: Dictionary) -> bool: return is_same(o, active["placed"])):
				work["objects"].append([int(active.get("p", 0)) & 1, active["placed"]])
				_hold(work, active["placed"])
			work["quiet"] = float(work.get("quiet", 0.0)) + real if active.is_empty() and _visual.pending.is_empty() else 0.0
			if work["rig"] != null and float(work["idle"]) > 0.0: work["rig"].spare += real * tempo * float(work["speed"])
			var ready := float(work["t"]) >= Core.Reactor.HOLD
			if work.has("last"):
				if _asked() or float(work["quiet"]) > LULL[int(_it.get("card", -1) == CYBER)]: _send_dealt()
			elif ready and (_asked() or float(work["quiet"]) > STUCK): _let_go(work)
	if work["idle"] > STUCK and work["kind"] not in ["core", "archive"] and active.is_empty() and _visual.pending.is_empty(): _let_go(work)


# --- luces y cifras 2D -------------------------------------------------------------------------

## La casilla o el monton del monstruo que usa su efecto.
func _draw_light() -> void:
	if _sign.is_empty(): return
	var u := float(_sign["age"]) / SIGN
	Digital.lit_cell(_light, _sign["at"], _sign["tone"], sin(clampf(u, 0.0, 1.0) * PI), 0.36)


func _draw_face() -> void:
	if not _sign.is_empty():
		var u := float(_sign["age"]) / SIGN
		var open := 1.0 + 0.5 * (1.0 - ease(minf(u * 2.5, 1.0), 0.3))
		Digital.brackets(_face, _quad({"at": _sign["at"], "scale": 1.12 * open}), Color((_sign["tone"] as Color).lerp(Color.WHITE, 0.5), sin(clampf(u, 0.0, 1.0) * PI)), 2.0)
	if not _tally.is_empty() and float(_tally["age"]) > 0.0: Digital.tally(_face, int(_tally["amount"]), int(_tally["side"]), families._capsule(), _tally["age"], _fade(_tally["age"], TALLY, 0.72))
