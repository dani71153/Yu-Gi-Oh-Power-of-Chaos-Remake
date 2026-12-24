extends "res://scenes/duel/duel_spell_families.gd"
## Efectos de las nueve cartas con caracter propio (los reparte duel_spell_fx.gd): Fissure, Card
## Destruction, Graceful Charity, Dragon Capture Jar, Two-Pronged Attack, Anti Raigeki,
## Spellbinding Circle, Waboku y Reverse Trap.
##
## Usa las piezas de las familias. Al acabar no queda nada en la mesa: la cupula de Waboku solo
## vuelve un instante cuando para un ataque.

const EARTH := Color(1.0, 0.45, 0.12)
const VOID := Color(0.75, 0.35, 1.0)
const HOLY := Color(1.0, 0.93, 0.66)
const SEA := Color(0.25, 0.72, 1.0)
const SKY := Color(0.35, 0.75, 1.0)
const LILAC := Color(0.7, 0.45, 1.0)
const PEACE := Color(0.35, 0.95, 1.0)

const TRICKS := {
	1001: ["fissure", EARTH], 1221: ["wipe", VOID], 968: ["grace", HOLY],
	328: ["jar", SEA], 1005: ["prong", SUN], 1022: ["anti", SKY],
	348: ["circle", LILAC], 1055: ["waboku", PEACE], 688: ["reverse", VOID],
}
## Tics
const FAN := 14                 # cada carta de Graceful Charity; el robo original son 15
const MELT := 10
const SHATTER := 16             # la primera carta de Card Destruction; las demas ya estan rotas
const CAPTURE := 28             # el primer dragon; los siguientes, la mitad
## Segundos
const SPLIT := 1.1
const SCATTER := 1.0
const GATHER := 0.3
const MELTS := 0.6
const JAR_STAY := 0.5
const JAR_LEAVE := 0.3
const CRASH := 0.6              # momento del choque de Two-Pronged Attack
const PINCER := 1.25
const RETURN := 0.6
const SEAL := 1.1
const DOME := 1.0
const BLOCK := 0.7
const SWAP := 1.35

## Contorno de la tinaja dentro de la ilustracion, en fracciones de su recuadro: la figura se
## recorta de la carta instalada, aqui no hay ninguna imagen.
const JAR := [
	0.351, 0.264, 0.724, 0.259, 0.796, 0.295, 0.761, 0.353, 0.795, 0.393, 0.846, 0.456, 0.850, 0.574,
	0.834, 0.638, 0.777, 0.706, 0.724, 0.752, 0.701, 0.832, 0.709, 0.901, 0.697, 0.952, 0.642, 0.981,
	0.542, 0.992, 0.436, 0.981, 0.379, 0.947, 0.365, 0.901, 0.386, 0.861, 0.371, 0.787, 0.318, 0.735,
	0.265, 0.661, 0.230, 0.592, 0.226, 0.484, 0.273, 0.421, 0.318, 0.354, 0.283, 0.306,
]
const JAR_SIZE := Vector2(104, 104)

var _bolts: Array = []          # rayos que devuelve Anti Raigeki: {to, age, seed}
var _guard := {}                # Waboku en vigor: p, turn
var _block := {}                # ataque parado: at, from, age
var _owed: Array = []           # cartas ya rotas aqui que el motor aun no ha retirado: [objeto, respuesta]
var _seen: Dictionary = {}      # el golpe que ya se ha mirado


static func trick_of(card: int) -> String:
	return TRICKS[card][0] if TRICKS.has(card) else ""


func _init() -> void:
	super()
	name = "SpellTricks"


func reset() -> void:
	_bolts.clear()
	_owed.clear()
	_guard = {}
	_block = {}
	super()


func busy() -> bool:
	return not (_it.is_empty() and _bolts.is_empty() and _block.is_empty())


func begin(card: int, p: int, z: int, object: Dictionary, speed: float, _left: float) -> void:
	_drop()
	_owed.clear()
	_it = {"kind": trick_of(card), "tone": TRICKS[card][1], "texture": CardDB.card_texture(card), "p": p, "z": z, "at": DuelGeometry.zone(p, z),
		"object": object, "speed": speed, "age": 0.0, "idle": 0.0, "go": -1.0, "u": -1.0, "seed": randi(), "marks": [], "fan": [], "melts": [], "shards": [], "trails": []}
	if _it["kind"] == "reverse": _it["who"] = _altered()


func _drop() -> void:
	for it: Dictionary in _it.get("fan", []): _visual.put_down(it["object"])
	_put_down()
	_it = {}


# --- avisos de la presentacion -----------------------------------------------------------------

func notice(event: Dictionary) -> int:
	if _it.is_empty(): return 0
	var kind: String = _it["kind"]
	var speed: float = _it["speed"]
	var p := int(event.get("p", 0)) & 1
	var mine := p == int(_it["p"])
	match str(event["mode"]):
		"resolve":
			# El motor empieza a aplicar la carta.
			if not mine or int(event["zone"]) != int(_it["z"]) or float(_it["go"]) >= 0.0: return 0
			if kind == "circle" and not _it.has("to"): return 0
			if kind in ["jar", "circle", "waboku", "reverse"]:
				_it["go"] = 0.0
				Audio.play_sfx(_visual.game + "/voice/internal/equip.wav")
			if kind == "waboku": _guard = {"p": p, "turn": _turn()}
		"card_blink":
			if not event.has("zone") or event.get("hand", false) or int(event["zone"]) > 4: return 0
			if kind == "circle": _aim(p, int(event["zone"]))
			elif kind == "prong": _mark(p, int(event["zone"]))
		"change_position":
			if kind != "jar" or float(_it["go"]) < 0.0: return 0
			var z := clampi(int(event.get("zone", 0)), 0, 4)
			_aim(p, z)
			var object: Dictionary = _it["victim"]
			if int(object.get("card", -1)) < 0: return 0
			_it["front"] = CardDB.card_texture(int(object["card"]))
			_it["idle"] = 0.0
			var ticks := CAPTURE if not _it.has("caught") else CAPTURE / 2
			_it["caught"] = true
			return _claim(event, _paced(ticks, speed))
		"move":
			if not _resolving(): return 0
			if event.get("kind", "") == "draw":
				if kind == "wipe": _it["trails"].append({"p": p, "age": 0.0, "to": _slot(p, _visual.table.hand[p].size(), _visual.table.hand[p].size() + 1)})
				if kind != "grace" or not mine or _it["fan"].size() >= 3: return 0
				event.erase("draw_fx")
				event["fan_tag"] = {}
				_it["fan"].append({"tag": event["fan_tag"], "object": {}, "u": -1.0, "age": 0.0,
					"texture": _card_texture(int(event.get("card", -1)), p == 0 or not event.get("hidden", false))})
				return _paced(FAN, speed)
			if not event.has("from") or not event.has("to"): return 0
			var from := int(event["from"])
			if (from >> 1) & 15 != DuelMem.LOC_HAND or (int(event["to"]) >> 1) & 15 != DuelMem.LOC_GRAVE: return 0
			if kind == "wipe": return _shatter_hands(speed)
			if kind != "grace" or not mine: return 0
			var hand: Array = _visual.table.hand[p]
			var slot := (from >> 5) & 511
			if slot >= hand.size(): return 0
			_it["melts"].append({"p": p, "quad": _slot(p, slot, hand.size()), "age": 0.0, "texture": _hand_face(p, hand[slot])})
			_land_fan()
			return _paced(MELT, speed)
	return 0


func _turn() -> int:
	return _visual._duel_ref.m.u16(0xa133f0) if _visual._duel_ref != null else -1


## La carta activada sigue en su casilla.
func _resolving() -> bool:
	var object: Dictionary = _it["object"]
	return is_same(_visual.table.field[_it["p"]][_it["z"]], object) and not object.has("moving") and float(_it["age"]) < PATIENCE


func _mark(p: int, z: int) -> void:
	var object: Dictionary = _visual.table.field[p][z]
	if int(object.get("card", -1)) < 0 or _it["marks"].any(func(mark: Dictionary) -> bool: return is_same(mark["object"], object)): return
	_it["marks"].append({"p": p, "z": z, "at": DuelGeometry.zone(p, z), "object": object, "age": 0.0, "air": false,
		"roll": (PI if p == 1 else 0.0) + (PI / 2 if bool(object.get("defense", false)) else 0.0),
		"texture": _card_texture(int(object["card"]), bool(object.get("face", true)))})


## El motor destruye una carta. 0 = no es de aqui, 1 = rota, 2 = la retira esta capa.
func fell(p: int, z: int) -> int:
	if z > 4: return 0
	var object: Dictionary = _visual.table.field[p][z]
	# Entre una destruccion y la siguiente el motor puede tardar mas que el efecto entero.
	for owed: Array in _owed:
		if is_same(owed[0], object) and _visual._taken_at(p, z): return owed[1]
	if _it.is_empty(): return 0
	if int(object.get("card", -1)) < 0: return 0
	var foe := p != int(_it["p"])
	match str(_it["kind"]):
		"fissure":
			if not foe or float(_it["go"]) >= 0.0: return 0
			_mark(p, z)
			_spend(p, z, object)
			_visual.table.revision += 1
			_it["go"] = 0.0
			Audio.play_sfx(_visual.game + "/voice/internal/card_attacked_brake.wav")
			return 2
		"prong":
			_mark(p, z)
			if float(_it["go"]) < 0.0:
				_it["go"] = 0.0
				Audio.play_sfx(_visual.game + "/voice/internal/attack.wav")
			# Los tres salen a la vez; los demas avisos del motor ya los encuentran fuera.
			for mark: Dictionary in _it["marks"]:
				if _visual._taken_at(mark["p"], mark["z"]) or not is_same(_visual.table.field[mark["p"]][mark["z"]], mark["object"]): continue
				# El atacante que otra capa tiene en el aire lo rompe ella.
				if _visual.aloft(mark["object"]) and attack != null: mark["air"] = attack.break_card(mark["p"], mark["z"], Vector2(0, -0.4))
				_spend(mark["p"], mark["z"], mark["object"])
				_owed.append([mark["object"], 2])
			_visual.table.revision += 1
			return 2
		"anti":
			if not foe: return 0
			if _visual._taken_at(p, z): return 1
			if float(_it["go"]) < 0.0: _it["go"] = 0.0
			if attack == null or _visual.attack_style != "modern":
				_throw(p, z)
				return 0
			for other in 5:
				var victim: Dictionary = _visual.table.field[p][other]
				if int(victim.get("card", -1)) < 0 or _visual._taken_at(p, other): continue
				_throw(p, other)
				attack.break_card(p, other, Vector2(0, 1 if p == 0 else -1))
				_spend(p, other, victim)
				_owed.append([victim, 1])
			return 1
	return 0


func _throw(p: int, z: int) -> void:
	_bolts.append({"from": _it["at"], "to": DuelGeometry.zone(p, z), "age": 0.0, "seed": randi()})
	Audio.play_sfx(_visual.game + "/voice/internal/attack.wav")


# --- la mano -----------------------------------------------------------------------------------

## Sitio en pantalla de la carta `i` de una mano de `count`.
func _slot(p: int, i: int, count: int) -> PackedVector2Array:
	var at: Vector2 = _visual.hand_positions.get(p * 256 + i, DuelGeometry.hand(p, i, count)) if i < _visual.table.hand[p].size() else DuelGeometry.hand(p, i, count)
	var pose := DuelGeometry.hand_pose(at)
	var size: Vector2 = DuelGeometry.HAND_SIZE * float(pose[0])
	return Paint.quad(at, size, float(pose[1])) if p == 0 else _hand_quad(at, size, float(pose[1]) + PI)


func _hand_face(p: int, object: Dictionary) -> Texture2D:
	return _card_texture(int(object["card"]), p == 0 or not _visual.hidden_hand)


## Las dos manos estallan con el primer descarte; los demas ya solo retiran cartas rotas.
func _shatter_hands(speed: float) -> int:
	if float(_it["go"]) >= 0.0: return 1
	_it["go"] = 0.0
	for p in 2:
		var hand: Array = _visual.table.hand[p]
		for i in hand.size():
			_it["shards"].append(_broken(_slot(p, i, hand.size()), _hand_face(p, hand[i]), Vector2((CENTER.x - _middle(_slot(p, i, hand.size())).x) * 0.12, -46.0 if p == 0 else 46.0)))
			_spend(p, -1, hand[i])
			_visual.offered.append(hand[i])
	_visual.table.revision += 1
	Audio.play_sfx(_visual.game + "/voice/internal/card_attacked_brake.wav")
	return _paced(SHATTER, speed)


## Trozos triangulares de una carta, cada uno con su parte de la imagen.
func _broken(quad: PackedVector2Array, texture: Texture2D, push: Vector2) -> Dictionary:
	const COLUMNS := 3
	const ROWS := 4
	var grid := PackedVector2Array()
	for y in ROWS + 1:
		for x in COLUMNS + 1:
			var loose := Vector2(0.0 if x in [0, COLUMNS] else randf_range(-0.3, 0.3), 0.0 if y in [0, ROWS] else randf_range(-0.3, 0.3))
			grid.append((Vector2(x, y) + loose) / Vector2(COLUMNS, ROWS))
	var middle := _middle(quad)
	var pieces := []
	for y in ROWS:
		for x in COLUMNS:
			var a := y * (COLUMNS + 1) + x
			for corners: Array in [[a, a + 1, a + COLUMNS + 2], [a, a + COLUMNS + 2, a + COLUMNS + 1]]:
				var uvs := PackedVector2Array()
				var points := PackedVector2Array()
				for corner: int in corners:
					uvs.append(grid[corner])
					points.append(quad[0].lerp(quad[1], grid[corner].x).lerp(quad[3].lerp(quad[2], grid[corner].x), grid[corner].y))
				var hub := (points[0] + points[1] + points[2]) / 3.0
				for i in 3: points[i] -= hub
				var force := randf_range(0.5, 1.5)
				pieces.append([uvs, points, hub, (hub - middle) * force * 1.1 + push * force * randf_range(0.5, 1.5), randf_range(-5.0, 5.0)])
	return {"texture": texture, "pieces": pieces}


func _draw_broken(it: Dictionary, t: float, tone: Color) -> void:
	if t >= 1.0: return
	var out := ease(t, 0.35)
	var alpha := 1.0 - smoothstep(0.55, 1.0, t)
	for piece: Array in it["pieces"]:
		var points := PackedVector2Array()
		var hub: Vector2 = piece[2] + piece[3] * out + Vector2(0, 60.0 * t * t)
		for corner: Vector2 in piece[1]: points.append(hub + corner.rotated(float(piece[4]) * t) * (1.0 - 0.35 * t))
		_face.draw_colored_polygon(points, Color(1, 1, 1, alpha), piece[0], it["texture"])
		points.append(points[0])
		_face.draw_polyline(points, Color(tone.lightened(0.5), 0.7 * alpha), 1.0)


# --- tiempo ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _visual == null: return
	var real := NativeClock.ticks(delta) / NativeClock.HZ * tempo
	for i in range(_bolts.size() - 1, -1, -1):
		_bolts[i]["age"] += real / RETURN
		if _bolts[i]["age"] > 1.0: _bolts.remove_at(i)
	if not _block.is_empty():
		_block["age"] += real
		if _block["age"] > BLOCK: _block = {}
	if not _guard.is_empty(): _watch_attack()
	super(delta)


## Waboku en vigor: un ataque contra quien la jugo no hace daño.
func _watch_attack() -> void:
	if _turn() != int(_guard["turn"]):
		_guard = {}
		return
	var active: Dictionary = _visual.active
	if active.get("mode", "") != "battle_result" or is_same(active, _seen) or not active.has("damage"): return
	_seen = active
	var p := int(active.get("p", 0)) & 1
	if p == int(_guard["p"]) or int(active["damage"][0]) != 0 or int(active["damage"][1]) != 0: return
	var from := DuelGeometry.zone(p, clampi(int(active.get("source_zone", 2)), 0, 4))
	var target := int(active.get("target_zone", -1))
	var to := DuelGeometry.zone(1 - p, target) if target in range(5) else Vector2(from.x, 600.0 - from.y)
	_block = {"at": from.lerp(to, 0.55), "p": 1 - p, "age": 0.0}
	Audio.play_sfx(_visual.game + "/voice/internal/equip.wav")


func _advance(delta: float, real: float) -> void:
	var active: Dictionary = _visual.active
	_it["age"] += real
	if _it.has("aimed"): _it["aimed"] += real
	for mark: Dictionary in _it["marks"]: mark["age"] += real
	if float(_it["go"]) >= 0.0: _it["go"] += delta
	for list: String in ["melts", "trails"]:
		for i in range(_it[list].size() - 1, -1, -1):
			_it[list][i]["age"] += real * tempo / MELTS
			if _it[list][i]["age"] > 1.0: _it[list].remove_at(i)
	if _it.has("tag"):
		if is_same(active.get("family_tag"), _it["tag"]): _it["u"] = clampf(_tick() / maxf(float(active["frames"]), 1.0), 0.0, 1.0)
		elif float(_it["u"]) >= 0.0: _it["u"] = 1.0
	var go: float = _it["go"]
	var here := _resolving()
	match str(_it["kind"]):
		"fissure":
			if go > SPLIT: _drop()
		"prong":
			if go >= CRASH and not _it.has("crashed"): _crash()
			if go > PINCER: _drop()
		"anti":
			if go >= 0.0 and _bolts.is_empty(): _drop()
		"wipe":
			if here or (go >= 0.0 and go < SCATTER) or not _it["trails"].is_empty(): _it["idle"] = 0.0
			else: _it["idle"] += delta
			if float(_it["idle"]) > 0.3: _drop()
		"grace":
			_advance_fan(active, delta)
			if here or not _it["fan"].is_empty() or not _it["melts"].is_empty(): _it["idle"] = 0.0
			else: _it["idle"] += delta
			if float(_it["idle"]) > 0.4: _drop()
		"jar":
			if go >= 0.0:
				if not _it.has("tag") or float(_it["u"]) >= 1.0: _it["idle"] += delta
				if float(_it["idle"]) > JAR_STAY + JAR_LEAVE: _drop()
		"circle":
			if go >= 0.0: _lift_monster(go < 0.75)
			if go > SEAL: _drop()
		"waboku":
			if go > DOME: _drop()
		"reverse":
			if go > SWAP: _drop()
	if _it.is_empty() or go >= 0.0 or _it["kind"] in ["wipe", "grace"]: return
	# Sigue a la espera: si el duelo pasa a otra cosa, el motor no uso el efecto.
	if not here: _it["idle"] += real
	if float(_it["idle"]) > 0.6 or active.get("mode", "") in ["phase_native", "next_turn", "banner"]: _drop()


## Las tres cartas de Graceful Charity se quedan en el aire hasta que estan todas.
func _advance_fan(active: Dictionary, delta: float) -> void:
	var fan: Array = _it["fan"]
	var ready := 0
	for it: Dictionary in fan:
		if is_same(active.get("fan_tag"), it["tag"]):
			it["u"] = clampf(_tick() / maxf(float(active["frames"]), 1.0), 0.0, 1.0)
			if it["object"].is_empty() and active.has("placed"):
				it["object"] = active["placed"]
				_visual.offered.append(it["object"])
				_visual.table.revision += 1
		elif float(it["u"]) >= 0.0:
			it["u"] = 1.0
			it["age"] += delta
			ready += 1
	if ready == 0 or ready < fan.size(): return
	if fan.size() < 3 and float(fan[-1]["age"]) < 0.5: return
	_it["gather"] = float(_it.get("gather", 0.0)) + delta
	if float(_it["gather"]) > GATHER + 0.12: _land_fan()


func _land_fan() -> void:
	for it: Dictionary in _it["fan"]: _visual.put_down(it["object"])
	if not _it["fan"].is_empty(): _it["served"] = true
	_it["fan"] = []


func _crash() -> void:
	_it["crashed"] = true
	Audio.play_sfx(_visual.game + "/voice/internal/card_attacked_brake.wav")
	var target := _prey()
	if attack != null and attack.shake != null: attack.shake.direct(1500, Vector2(0, -1 if int(_it["p"]) == 0 else 1), 1.0)
	if not target.is_empty() and not target["air"]: _it["shards"].append(_broken(_quad({"at": target["at"], "h": 16.0, "scale": 1.1, "roll": target["roll"]}), target["texture"], Vector2(0, -24)))


## El monstruo contra el que se lanzan los otros dos.
func _prey() -> Dictionary:
	for mark: Dictionary in _it["marks"]:
		if mark["p"] != _it["p"]: return mark
	return {}


## Monstruos a la vista con las cifras cambiadas: {p, z, at, object, texture, was}.
func _altered() -> Array:
	var out := []
	if stats == null: return out
	for p in 2:
		for z in 5:
			var object: Dictionary = _visual.table.field[p][z]
			if int(object.get("card", -1)) < 0 or not bool(object.get("face", true)): continue
			var was := _change(p, z)
			if was != [0, 0]: out.append({"p": p, "z": z, "at": DuelGeometry.zone(p, z), "object": object, "was": was})
	return out


## Lo que el monstruo tiene de mas o de menos sobre los valores de su carta.
func _change(p: int, z: int) -> Array:
	var duel: Duel = stats._duel
	var index := duel.m.u16(DuelMem.zone(p, z)) & 0xfff
	if index == 0: return [0, 0]
	var now: Array = stats._current(p, z)
	return [int(now[0]) - (duel.f445810(index) & 0xffff), int(now[1]) - (duel.f445850(index) & 0xffff)]


# --- piezas ------------------------------------------------------------------------------------

## Medallon con otra imagen y otro color.
func _coin(texture: Texture2D, tone: Color, at: Vector2, radius: float, alpha: float, turn := 1.0) -> void:
	var own := [_it["texture"], _it["tone"]]
	_it["texture"] = texture
	_it["tone"] = tone
	_medal(at, radius, alpha, turn)
	_it["texture"] = own[0]
	_it["tone"] = own[1]


## Entrada de la carta: de 0 a 1 en `total`, frenando.
func _rise(total: float) -> float:
	return ease(clampf(float(_it["age"]) / total, 0.0, 1.0), 0.4)


func _shake_bolt(from: Vector2, to: Vector2, width: float, forks: int, power: float) -> void:
	if power <= 0.0: return
	var path := _zigzag(from, to)
	for layer: Array in [[9.0, 0.1, Color(0.15, 0.35, 1.0)], [4.5, 0.28, Color(0.3, 0.6, 1.0)], [2.0, 0.8, Color(0.6, 0.85, 1.0)], [0.9, 1.0, Color.WHITE]]:
		_shine.draw_polyline(path, Color(layer[2], float(layer[1]) * power), width * float(layer[0]), true)
	for i in forks:
		var start := path[_rng.randi_range(3, path.size() - 5)]
		var way := (to - from).normalized().rotated(_rng.randf_range(0.45, 1.0) * (1 if i % 2 == 0 else -1))
		_shake_bolt(start, start + way * from.distance_to(to) * _rng.randf_range(0.16, 0.32), width * 0.42, 0, power)


## Grietas sobre una carta, `shown` de su largo.
func _draw_cracks(quad: PackedVector2Array, count: int, shown: float, tone: Color, seed_at: int) -> void:
	_rng.seed = seed_at
	for i in count:
		var crack := _zigzag(_middle(quad), quad[i % 4].lerp(quad[(i + 1) % 4], _rng.randf()))
		crack = crack.slice(0, maxi(int(crack.size() * shown), 2))
		_face.draw_polyline(crack, Color(0.05, 0.0, 0.1, 0.9), 3.0, true)
		_face.draw_polyline(crack, tone.lightened(0.6), 1.4, true)


# --- Fissure -----------------------------------------------------------------------------------

## Grieta que corre por la mesa de la carta al monstruo.
func _draw_trail(shown: float, alpha: float) -> void:
	if shown <= 0.0 or alpha <= 0.0: return
	var start := _spot(_it["at"])
	var end := _spot(_it["marks"][0]["at"])
	var way := (end - start).normalized()
	_rng.seed = _it["seed"]
	var path := _zigzag(start + way * 54.0, end - way * 40.0)
	path = path.slice(0, maxi(int(path.size() * shown), 2))
	for layer: Array in [[13.0, Color(EARTH, 0.1 * alpha)], [7.0, Color(EARTH, 0.3 * alpha)], [4.2, Color(0.04, 0, 0, 0.95 * alpha)], [1.5, Color(1.0, 0.75, 0.35, alpha)]]:
		_face.draw_polyline(path, layer[1], layer[0], true)


func _draw_fissure() -> void:
	var go: float = _it["go"]
	if go < 0.0: return
	var mark: Dictionary = _it["marks"][0]
	var alpha := _fade(go, SPLIT, 0.8)
	_draw_trail(clampf(go / 0.25, 0.0, 1.0), alpha)
	var rest := _quad({"at": mark["at"], "roll": mark["roll"]})
	if go < 0.25:
		for i in 4: rest[i] += Vector2(sin(_time * 90.0 + i), cos(_time * 83.0)) * 1.5
		Paint.card(_face, rest, mark["texture"])
		return
	var open := ease(clampf((go - 0.25) / 0.18, 0.0, 1.0), 0.4) * (1.0 - smoothstep(0.78, 0.95, go))
	var wide := 2.0 + 25.0 * open
	var at: Vector2 = mark["at"] + Vector2(0, 14)
	# Labios de la grieta: el de detras y el de delante.
	var back := PackedVector2Array()
	var front := PackedVector2Array()
	_rng.seed = _it["seed"]
	for i in 23:
		var f := i / 22.0
		var tall := wide * pow(sin(f * PI), 0.7)
		var x := at.x + (f - 0.5) * 208.0
		var y := at.y + _rng.randf_range(-5, 5)
		back.append(_spot(Vector2(x, y - tall * _rng.randf_range(0.8, 1.15) - 0.6)))
		front.append(_spot(Vector2(x, y + tall * _rng.randf_range(0.8, 1.15) + 0.6)))
	var black := Color(0.02, 0.0, 0.02, alpha)
	for i in 22:
		_blend(_face, [back[i], back[i + 1], front[i + 1], front[i]], [black, black, black, black])
		var shade := _rng.randf_range(0.55, 1.0)
		var deep := Color(0.3, 0.03, 0.0, alpha)
		_blend(_face, [back[i], back[i + 1], back[i + 1].lerp(front[i + 1], 0.72), back[i].lerp(front[i], 0.72)], [Color(0.5 * shade, 0.3 * shade, 0.2 * shade, alpha), Color(0.42 * shade, 0.24 * shade, 0.16 * shade, alpha), deep, deep])
	_lip(back, alpha)
	_draw_sinking(mark, front, rest)
	_lip(front, alpha)
	# Polvo que levanta.
	var rise := clampf((go - 0.25) / 0.8, 0.0, 1.0)
	for i in 14:
		var puff := _spot(at + Vector2(_rng.randf_range(-105, 105), _rng.randf_range(-6, 22))) - Vector2(0, 34.0 * rise * _rng.randf())
		_blob(_face, puff, Vector2(52, 36) * (0.5 + rise), Color(0.6, 0.48, 0.38, 0.4 * sin(rise * PI)))


func _lip(line: PackedVector2Array, alpha: float) -> void:
	for layer: Array in [[8.0, 0.15], [4.0, 0.4], [1.7, 1.0]]: _face.draw_polyline(line, Color(EARTH.lightened(0.3), float(layer[1]) * alpha), layer[0], true)


## El monstruo se pone de pie, se vence y se hunde; se corta contra el labio de delante.
func _draw_sinking(mark: Dictionary, front: PackedVector2Array, rest: PackedVector2Array) -> void:
	var fall := clampf((float(_it["go"]) - 0.3) / 0.5, 0.0, 1.0)
	if fall >= 1.0: return
	var foot := _spot(mark["at"]) + Vector2(4.0, 150.0 * fall * fall)
	var tilt := 0.42 * sin(minf(fall * 1.4, 1.0) * PI * 0.5)
	var stand := PackedVector2Array()
	for corner: Vector2 in [Vector2(-33, -48), Vector2(33, -48), Vector2(33, 48), Vector2(-33, 48)]: stand.append(foot + corner.rotated(tilt))
	# Se endereza: las del rival estaban del reves.
	var flat := rest if int(mark["p"]) == 0 else PackedVector2Array([rest[2], rest[3], rest[0], rest[1]])
	var quad := _between(flat, stand, smoothstep(0.0, 0.25, fall))
	var shade := Color.WHITE.lerp(Color(0.55, 0.3, 0.2), fall)
	for i in 16:
		var a := i / 16.0
		var b := (i + 1) / 16.0
		var tops := [quad[0].lerp(quad[1], a), quad[0].lerp(quad[1], b)]
		var lows := [quad[3].lerp(quad[2], a), quad[3].lerp(quad[2], b)]
		var keep := []
		for k in 2: keep.append(clampf((_lip_y(front, lows[k].x) - tops[k].y) / maxf(lows[k].y - tops[k].y, 1.0), 0.0, 1.0))
		if keep[0] < 0.02 or keep[1] < 0.02: continue
		_face.draw_colored_polygon(PackedVector2Array([tops[0], tops[1], tops[1].lerp(lows[1], keep[1]), tops[0].lerp(lows[0], keep[0])]), shade,
			PackedVector2Array([Vector2(a, 0), Vector2(b, 0), Vector2(b, keep[1]), Vector2(a, keep[0])]), mark["texture"])


static func _lip_y(line: PackedVector2Array, x: float) -> float:
	for i in line.size() - 1:
		if x >= line[i].x and x <= line[i + 1].x: return lerpf(line[i].y, line[i + 1].y, (x - line[i].x) / maxf(line[i + 1].x - line[i].x, 0.001))
	return 9999.0


# --- Card Destruction --------------------------------------------------------------------------

func _draw_wipe() -> void:
	var go: float = _it["go"]
	if go < 0.0:
		var shown := clampf(float(_it["age"]) / 0.45, 0.0, 1.0)
		for p in 2:
			var hand: Array = _visual.table.hand[p]
			for i in hand.size():
				if hand[i].has("moving"): continue
				var quad := _slot(p, i, hand.size())
				Paint.glow(_face, quad, VOID, 1.2 * shown)
				_draw_cracks(quad, 6, shown, VOID, int(_it["seed"]) + i * 7 + p)
		return
	for it: Dictionary in _it["shards"]: _draw_broken(it, go / SCATTER, VOID)


func _draw_wipe_light() -> void:
	var go: float = _it["go"]
	var rise := _rise(0.3)
	var left := 1.0 - minf(float(_it["idle"]) / 0.3, 1.0)
	_ring(_it["at"], 54.0, Color(VOID, rise * left), 1.7)
	_column(_it["at"], 44.0, 210.0 * rise, VOID, (1.0 if go < 0.0 else _fade(go, 0.4)) * rise)
	var burst := 0.5 * rise if go < 0.0 else 0.95 * _fade(go, SCATTER)
	for y: float in [38.0, 552.0]: _blob(_light, Vector2(CENTER.x, y), Vector2(660, 210), Color(VOID, burst))
	# Cada carta nueva llega con un hilo de oro desde su mazo.
	for it: Dictionary in _it["trails"]:
		var age: float = it["age"]
		_ribbon(_spot(DuelGeometry.DECK[it["p"]]), _middle(it["to"]), Vector2(0, -46 if it["p"] == 0 else 30), SUN, 0.7, smoothstep(0.35, 1.0, age), minf(age / 0.5, 1.0))


# --- Graceful Charity --------------------------------------------------------------------------

func _angel() -> Vector2:
	return _spot(_it["at"]) + Vector2(0, -122 if int(_it["p"]) == 0 else 122)


func _fan_quad(i: int) -> PackedVector2Array:
	return Paint.quad(Vector2(CENTER.x + (i - 1) * 92.0, (330.0 if int(_it["p"]) == 0 else 262.0) + absi(i - 1) * 12.0 + 2.5 * sin(_time * 3.0 + i)), Vector2(78, 113), (i - 1) * 0.12)


func _draw_grace() -> void:
	var rise := _rise(0.35)
	var left := 1.0 - minf(float(_it["idle"]) / 0.4, 1.0)
	var leave := 1.0 - smoothstep(0.0, 1.0, clampf(float(_it.get("gather", 0.0)) / GATHER, 0.0, 1.0))
	# Al bajar las cartas, el angel sube para no taparlas.
	var up := 0.0
	if not _it["fan"].is_empty(): up = smoothstep(0.0, 0.6, float(_it["fan"][0]["u"]))
	var side := -1.0 if int(_it["p"]) == 0 else 1.0
	_coin(_it["texture"], HOLY, _spot(_it["at"]).lerp(_angel(), rise) + Vector2(0, side * 110.0 * up), lerpf(10.0, 50.0, rise) - 12.0 * up, rise * leave, absf(cos(rise * TAU)) * 0.9 + 0.1)
	_rng.seed = _it["seed"]
	for i in 14:
		var life := fposmod(_rng.randf() + _time * _rng.randf_range(0.18, 0.32), 1.0)
		var x := _rng.randf_range(-190, 190)
		_feather(Vector2(CENTER.x + x + 16.0 * sin(life * 9.0 + i), lerpf(150, 520, life)), _rng.randf_range(8, 15), _rng.randf_range(-2.0, 2.0) + 0.7 * sin(life * 8.0 + i), 0.9 * sin(life * PI) * rise * left)
	var gather := smoothstep(0.0, 1.0, clampf(float(_it.get("gather", 0.0)) / GATHER, 0.0, 1.0))
	for i in _it["fan"].size():
		var it: Dictionary = _it["fan"][i]
		var u: float = it["u"]
		if u < 0.0: continue
		var come := ease(u, 0.45)
		var quad := _between(Paint.quad(_angel(), Vector2(20, 29), 0.0), _fan_quad(i), come)
		if gather > 0.0:
			var hand: Array = _visual.table.hand[_it["p"]]
			var slot := hand.size() - 1
			for k in hand.size():
				if is_same(hand[k], it["object"]): slot = k
			quad = _between(quad, _slot(_it["p"], maxi(slot, 0), maxi(hand.size(), 1)), gather)
		Paint.shade(_face, quad, Vector2(4, 10), 0.5 * come * (1.0 - gather))
		Paint.glow(_face, quad, SUN, 1.6 * (1.0 - gather))
		Paint.card(_face, quad, it["texture"], Color(1, 1, 1, minf(u / 0.15, 1.0)))
	for it: Dictionary in _it["melts"]: _draw_melt(it)


## La carta se eleva y se deshace en luz de abajo arriba.
func _draw_melt(it: Dictionary) -> void:
	var t: float = it["age"]
	var lift := Vector2(0, (-64.0 if it["p"] == 0 else 64.0) * ease(minf(t / 0.5, 1.0), 0.4))
	var quad: PackedVector2Array = it["quad"].duplicate()
	for i in 4: quad[i] += lift
	var texture: Texture2D = it["texture"]
	Paint.glow(_face, quad, HOLY, 1.2 * (1.0 - t))
	for i in 12:
		var a := i / 12.0
		var b := (i + 1) / 12.0
		var tones := []
		for edge: float in [a, b]: tones.append(Color(1, 1, 1, clampf((1.0 - t * 1.35 - edge * 0.35) * 5.0, 0.0, 1.0) if t > 0.15 else 1.0))
		if tones[0].a <= 0.0 and tones[1].a <= 0.0: continue
		_face.draw_polygon(PackedVector2Array([quad[0].lerp(quad[3], a), quad[1].lerp(quad[2], a), quad[1].lerp(quad[2], b), quad[0].lerp(quad[3], b)]),
			PackedColorArray([tones[0], tones[0], tones[1], tones[1]]), PackedVector2Array([Vector2(0, a), Vector2(1, a), Vector2(1, b), Vector2(0, b)]), texture)


func _feather(at: Vector2, size: float, turn: float, alpha: float) -> void:
	if alpha <= 0.02: return
	var edge := PackedVector2Array()
	var spine := PackedVector2Array()
	for k in 11:
		var u := k / 10.0
		edge.append(at + Vector2(sin(u * PI) * 0.24 * (1.0 - 0.45 * u) + 0.12 * sin(u * 2.4) + 0.01, 1.0 - u * 2.0).rotated(turn) * size)
		spine.append(at + Vector2(0.12 * sin(u * 2.4), 1.25 - u * 2.1).rotated(turn) * size)
	for k in range(9, 0, -1):
		var u := k / 10.0
		edge.append(at + Vector2(-sin(u * PI) * 0.2 * (1.0 - 0.3 * u) + 0.12 * sin(u * 2.4), 1.0 - u * 2.0).rotated(turn) * size)
	_blob(_face, at, Vector2(size, size) * 3.0, Color(HOLY, 0.25 * alpha))
	_face.draw_colored_polygon(edge, Color(1.0, 0.98, 0.9, 0.92 * alpha))
	_face.draw_polyline(spine, Color(0.8, 0.66, 0.4, 0.8 * alpha), 1.0, true)


func _draw_grace_light() -> void:
	var rise := _rise(0.35)
	var left := 1.0 - minf(float(_it["idle"]) / 0.4, 1.0)
	_ring(_it["at"], 52.0, Color(HOLY, rise * left), 1.7)
	var calm := 0.35 if _it.has("served") else 1.0
	_column(_it["at"], 46.0, 330.0 * rise, HOLY, 1.1 * rise * left * calm)
	_blob(_light, _angel(), Vector2(360, 420), Color(HOLY, 0.4 * rise * left * calm))


# --- Dragon Capture Jar ------------------------------------------------------------------------

func _jar_size() -> float:
	var go: float = _it["go"]
	if go < 0.0: return 0.0
	return ease(minf(go / 0.25, 1.0), 0.35) * (1.0 - smoothstep(JAR_STAY, JAR_STAY + JAR_LEAVE, float(_it["idle"])))


func _jar_mouth() -> Vector2:
	return _spot(_it["at"]) + Vector2(0, -118)


func _draw_jar() -> void:
	var size := _jar_size()
	var texture: Texture2D = _it["texture"]
	var u: float = _it["u"]
	if _it.has("tag") and u >= 0.0 and u < 1.0: _draw_caught(u)
	if size <= 0.02 or texture == null: return
	var art: Rect2 = ART[int(texture.has_meta("enlarged"))]
	var foot := _spot(_it["at"]) + Vector2(0, -26.0 - 8.0 * size)
	# Tiembla mientras traga.
	var gulp := sin(clampf((u - 0.3) / 0.6, 0.0, 1.0) * PI) if u < 1.0 else 0.0
	foot += Vector2(sin(_time * 70.0), 0) * 2.4 * gulp
	var edge := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in range(0, JAR.size(), 2):
		var spot := Vector2(JAR[i], JAR[i + 1])
		edge.append(foot + (spot - Vector2(0.542, 0.992)) * JAR_SIZE * 1.35 * size * Vector2(1.0 + 0.06 * gulp, 1.0 - 0.05 * gulp))
		uvs.append(art.position + spot * art.size)
	_blob(_face, foot - Vector2(0, 48), Vector2(150, 160) * size, Color(SEA, 0.6 * size))
	_face.draw_colored_polygon(edge, Color(1, 1, 1, minf(size * 2.0, 1.0)), uvs, texture)
	edge.append(edge[0])
	_face.draw_polyline(edge, Color(SEA.lightened(0.55), 0.95 * size), 2.0, true)
	if _it.has("tag") and u > 0.2 and u < 0.8:
		var pull := smoothstep(0.2, 0.8, u)
		var at := _spot(_it["to"]).lerp(_jar_mouth(), pull) + Vector2(44.0 * sin(pull * PI * 2.0), 0)
		_coin(_it["front"], FIRE, at, 30.0 * (1.0 - 0.75 * pull * pull), 0.95, 1.0 - 0.4 * pull)


## El dragon gira a defensa.
func _draw_caught(u: float) -> void:
	var base := PI if int(_it["cell"][0]) == 1 else 0.0
	var pose := func(then: float) -> Dictionary: return {"at": _it["to"], "h": 18.0 * sin(then * PI), "scale": 1.0 + 0.08 * sin(then * PI), "roll": base + PI / 2 * smoothstep(0.3, 0.9, then)}
	Paint.shade(_face, _quad({"at": _it["to"], "roll": pose.call(u)["roll"]}), Vector2(3, 6), 0.5)
	for k in range(4, -1, -1):
		var quad := _quad(pose.call(maxf(u - 0.05 * k, 0.0)))
		if k == 0: Paint.glow(_face, quad, SEA, 1.5)
		Paint.card(_face, quad, _it["front"], Color.WHITE if k == 0 else Color(0.6, 0.85, 1.0, 0.2 - 0.035 * k))


func _draw_jar_light() -> void:
	var size := _jar_size()
	if size <= 0.0: return
	_ring(_it["at"], 52.0, Color(SEA, size), 1.6)
	_blob(_light, _spot(_it["at"]) - Vector2(0, 40), Vector2(320, 300), Color(SEA, 0.5 * size))
	var u: float = _it["u"]
	if not _it.has("tag") or u < 0.0: return
	_ring(_it["to"], 56.0, Color(SEA, minf(u / 0.15, 1.0) * size), 1.7)
	_blob(_light, _spot(_it["to"]), Vector2(230, 160), Color(SEA, 0.5 * size))
	for k in 3: _ribbon(_spot(_it["to"]), _jar_mouth(), Vector2([-60, 12, 74][k], [0, -8, 4][k]), [FIRE, SEA, FIRE][k], [1.0, 1.4, 0.8][k], smoothstep(0.5, 0.95, u), smoothstep(0.1, 0.5, u))
	# Sello de dos triangulos al quedar atrapado.
	var lock := smoothstep(0.75, 1.0, u) * size
	for k in 2:
		var points := PackedVector2Array()
		for i in 4: points.append(_spot((_it["to"] as Vector2) + Vector2.from_angle(PI / 2 + k * PI + i * TAU / 3) * (90.0 - 24.0 * lock)))
		_line(points, Color(SEA, 0.9 * lock), 1.5)


# --- Two-Pronged Attack ------------------------------------------------------------------------

func _flight(mark: Dictionary, target: Dictionary, f: float) -> Vector2:
	var from := _spot(mark["at"])
	var to := _spot(target["at"])
	var side := signf(mark["at"].x - target["at"].x)
	if side == 0.0: side = -1.0 if mark["z"] < 2 else 1.0
	return from.lerp(to, f) + Vector2(96.0 * side, 10.0) * sin(f * PI)


func _draw_prong() -> void:
	var go: float = _it["go"]
	if go < 0.0: return
	var target := _prey()
	for it: Dictionary in _it["shards"]: _draw_broken(it, (go - CRASH) / (PINCER - CRASH), SUN)
	if go >= CRASH: return
	var up := ease(minf(go / 0.2, 1.0), 0.4)
	for mark: Dictionary in _it["marks"]:
		if mark["air"]: continue
		var foe: bool = mark["p"] != _it["p"]
		if foe or target.is_empty() or go < 0.25:
			var quad := _quad({"at": mark["at"], "h": 18.0 * up, "scale": 1.0 + 0.1 * up, "roll": mark["roll"]})
			Paint.shade(_face, _quad({"at": mark["at"], "roll": mark["roll"]}), Vector2(3, 6), 0.5)
			Paint.glow(_face, quad, RED if foe else SKY, 1.6)
			Paint.card(_face, quad, mark["texture"])
		else:
			var f := pow((go - 0.25) / (CRASH - 0.25), 1.6)
			_coin(mark["texture"], SKY, _flight(mark, target, f), 32.0, 1.0)


func _draw_prong_light() -> void:
	var go: float = _it["go"]
	var target := _prey()
	_ring(_it["at"], 48.0, Color(SUN, _rise(0.2) * _fade(maxf(go, 0.0), PINCER, 0.5)), 1.4)
	for mark: Dictionary in _it["marks"]:
		var foe: bool = mark["p"] != _it["p"]
		var tone := RED if foe else SKY
		var alpha := 1.0 if go < 0.0 else (_fade(go, CRASH, 0.7) if foe else _fade(go, 0.4))
		var grown := ease(minf(float(mark["age"]) / 0.2, 1.0), 0.4)
		_ring(mark["at"], 90.0 - 36.0 * grown, Color(tone, alpha * grown), 1.7)
		_blob(_light, _spot(mark["at"]), Vector2(220, 150), Color(tone, 0.5 * alpha * grown))
		if foe or target.is_empty() or go < 0.25 or go > CRASH + 0.15: continue
		var path := []
		var head := pow(minf((go - 0.25) / (CRASH - 0.25), 1.0), 1.6)
		var tail := smoothstep(0.35, CRASH + 0.15, go)
		for k in 16: path.append([_flight(mark, target, lerpf(tail * head, head, k / 15.0)), 0.5 + 1.2 * k / 15.0, k / 15.0])
		_tube(_light, path, SKY)
	if go < CRASH or target.is_empty(): return
	var t := (go - CRASH) / (PINCER - CRASH)
	_blob(_light, _spot(target["at"]), Vector2(460, 320), Color(SUN, 0.7 * (1.0 - t)))
	for k in 2: _ring(target["at"], 30.0 + (110.0 + 50.0 * k) * ease(t, 0.4), Color(SUN, (1.0 - t) * (0.9 - 0.4 * k)), 2.0)


func _draw_prong_shine() -> void:
	var go: float = _it["go"]
	var target := _prey()
	if go < CRASH or target.is_empty(): return
	var t := (go - CRASH) / (PINCER - CRASH)
	var flash := _fade(t, 0.6, 0.15)
	var at := _spot(target["at"]) - Vector2(0, 12)
	_blob(_shine, at, Vector2(330, 260) * (0.7 + 0.5 * t), Color(SUN, 0.9 * flash))
	_blob(_shine, at, Vector2(96, 80), Color(1, 1, 1, flash))
	_rng.seed = _it["seed"]
	for i in 26:
		var ray := Vector2.from_angle(_rng.randf() * TAU)
		var side := ray.orthogonal() * _rng.randf_range(2, 7) * flash
		var tone := Color(SUN, 0.75 * flash)
		_blend(_shine, [at + side, at + ray * _rng.randf_range(80, 190) * (0.5 + 0.7 * ease(t, 0.3)), at - side], [tone, Color(SUN, 0), tone])
	_embers(at, 70.0, t, 40)


# --- Anti Raigeki ------------------------------------------------------------------------------

func _rod() -> Vector2:
	return _spot(_it["at"]) + Vector2(0, -78.0 * _rise(0.25))


func _draw_anti_light() -> void:
	var power := _rise(0.2) * _fade(maxf(float(_it["go"]), 0.0), RETURN)
	_ring(_it["at"], 52.0, Color(SKY, power), 1.8)
	_blob(_light, _spot(_it["at"]), Vector2(330, 240), Color(SKY, 0.8 * power))
	_column(_it["at"], 40.0, 190.0, SKY, 0.9 * power)


func _draw_anti_shine() -> void:
	var go: float = _it["go"]
	var age: float = _it["age"]
	var rod := _rod()
	_rng.seed = int(_time * 20.0) * 7919
	if go < 0.0:
		# El rayo del rival se desvia hacia la trampa, que se queda cargada.
		var fall := sin(clampf((age - 0.1) / 0.45, 0.0, 1.0) * PI)
		for x: float in [560.0, 395.0, 690.0]: _shake_bolt(Vector2(x, -10 if int(_it["p"]) == 0 else 610), rod, 2.4 if x == 560.0 else 1.5, 3, minf(fall * 1.5, 1.0))
		var charge := smoothstep(0.35, 0.6, age)
		_blob(_shine, rod, Vector2(250, 230), Color(SKY, (0.5 + 0.12 * sin(_time * 14.0)) * maxf(charge, fall)))
		for i in 9:
			var ray := Vector2.from_angle(i * TAU / 9 + _rng.randf_range(-0.3, 0.3))
			_shake_bolt(rod + ray * 42.0, rod + ray * _rng.randf_range(66, 116), 1.0, 0, 0.9 * charge)


func _draw_bolts() -> void:
	for hit: Dictionary in _bolts:
		var left := _fade(hit["age"], 1.0, 0.45)
		var end := _lift(hit["to"], 10.0)
		_rng.seed = int(hit["seed"]) + int(float(hit["age"]) * 9.0) * 31
		_shake_bolt(_spot(hit["from"]) + Vector2(0, -50), end, 2.6, 4, left)
		_blob(_shine, end, Vector2(190, 145), Color(SKY, 0.9 * left))
		_blob(_shine, end, Vector2(64, 48), Color(1, 1, 1, left))


# --- Spellbinding Circle -----------------------------------------------------------------------

## El circulo de la ilustracion, de frente o tumbado en la mesa.
func _draw_seal(points: PackedVector2Array, alpha: float) -> void:
	var texture: Texture2D = _it["texture"]
	if texture == null or alpha <= 0.0: return
	var art: Rect2 = ART[int(texture.has_meta("enlarged"))]
	var uvs := PackedVector2Array()
	var tones := PackedColorArray()
	for i in points.size():
		uvs.append(art.position + (Vector2(0.5, 0.5) + Vector2.from_angle(i * TAU / points.size()) * Vector2(0.5, 0.485)) * art.size)
		tones.append(Color(alpha, alpha, alpha))
	_shine.draw_polygon(points, tones, uvs, texture)
	var edge := points.duplicate()
	edge.append(points[0])
	for layer: Array in [[15.0, 0.1], [7.0, 0.24], [1.8, 1.0]]: _shine.draw_polyline(edge, Color(LILAC.lightened(0.3), float(layer[1]) * minf(alpha * 2.0, 1.0)), layer[0], true)


## Vuela girando, rodea al monstruo y se cierra tumbandose sobre el.
func _draw_circle() -> void:
	var go: float = _it["go"]
	if go < 0.0: return
	var fly := smoothstep(0.0, 0.35, go)
	var shut := smoothstep(0.5, 0.75, go)
	var alpha := minf(go / 0.1, 1.0) * _fade(go, SEAL, 0.75)
	var hub := _spot(_it["at"]).lerp(_lift(_it["to"], 18.0), fly)
	var radius := lerpf(16.0, 84.0, ease(fly, 0.7))
	var turn := (1.0 - smoothstep(0.0, 0.75, go)) * 5.0
	var points := PackedVector2Array()
	for i in 64:
		var ray := Vector2.from_angle(i * TAU / 64 + turn)
		points.append((hub + ray * radius).lerp(_spot((_it["to"] as Vector2) + ray * 62.0), shut))
	_draw_seal(points, 0.55 * alpha)


func _draw_circle_light() -> void:
	var go: float = _it["go"]
	if go < 0.0: return
	var alpha := minf(go / 0.1, 1.0) * _fade(go, SEAL, 0.6)
	_ring(_it["at"], 48.0, Color(LILAC, alpha), 1.4)
	_ribbon(_spot(_it["at"]), _lift(_it["to"], 18.0), Vector2(-36, 0), LILAC, 1.1, smoothstep(0.1, 0.5, go), smoothstep(0.0, 0.35, go))
	var held := smoothstep(0.25, 0.4, go) * alpha
	_blob(_light, _spot(_it["to"]), Vector2(300, 200), Color(LILAC, 0.6 * held))
	_column(_it["to"], 72.0, 130.0, LILAC, held * (1.0 - smoothstep(0.5, 0.8, go)))
	var lock := clampf((go - 0.7) / 0.35, 0.0, 1.0)
	if lock > 0.0: _ring(_it["to"], 62.0 + 34.0 * ease(lock, 0.4), Color(LILAC, 1.0 - lock), 2.0)


# --- Waboku ------------------------------------------------------------------------------------

func _draw_dome(p: int, power: float, grown: float) -> void:
	if power <= 0.01: return
	const SIDES := 48
	const ROWS := 7
	var mid := Vector2(CENTER.x, 405.0 if p == 0 else 195.0)
	var rows := []
	for j in ROWS + 1:
		var tilt := j * PI / 2.0 / ROWS
		var line := PackedVector2Array()
		for i in SIDES + 1: line.append(_lift(mid + Vector2.from_angle(i * TAU / SIDES) * Vector2(232, 108) * cos(tilt) * grown, 150.0 * sin(tilt) * grown))
		rows.append(line)
	for j in ROWS:
		var low := 0.06 + 0.2 * pow(1.0 - float(j) / ROWS, 2.0)
		var high := 0.06 + 0.2 * pow(1.0 - float(j + 1) / ROWS, 2.0)
		for i in SIDES:
			var tones := []
			for edge: Array in [[low, i], [low, i + 1], [high, i + 1], [high, i]]: tones.append(Color(PEACE, power * (float(edge[0]) + 0.14 * pow(absf(cos(int(edge[1]) * TAU / SIDES)), 6.0))))
			_blend(_light, [rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i]], tones)
	_line(rows[0], Color(PEACE.lightened(0.3), power), 2.0)
	for j: int in [2, 4]: _light.draw_polyline(rows[j], Color(PEACE.lightened(0.3), 0.28 * power), 1.2, true)


func _draw_waboku() -> void:
	var go: float = _it["go"]
	if go < 0.0: return
	var rise := ease(minf(go / 0.3, 1.0), 0.4)
	_medal(_spot(_it["at"]).lerp(_spot(_it["at"]) - Vector2(0, 80), rise), lerpf(8.0, 42.0, rise), _fade(go, 0.75, 0.6), absf(cos(rise * TAU)) * 0.9 + 0.1)


func _draw_waboku_light() -> void:
	var go: float = _it["go"]
	if go < 0.0: return
	_ring(_it["at"], 50.0, Color(PEACE, _fade(go, DOME, 0.5)), 1.6)
	for k in 4:
		var t := clampf((go - 0.07 * k) / 0.5, 0.0, 1.0)
		_wave_ring(_it["at"], 50.0 + 190.0 * ease(t, 0.5), Color(PEACE, 0.8 * (1.0 - t)), 2.0)
	_draw_dome(_it["p"], minf(go / 0.35, 1.0) * _fade(go, DOME, 0.55), ease(minf(go / 0.4, 1.0), 0.4))


func _draw_block() -> void:
	var t := float(_block["age"]) / BLOCK
	var left := _fade(t, 1.0, 0.3)
	var at := _spot(_block["at"])
	_draw_dome(_block["p"], 0.9 * left, 1.0)
	for k in 4:
		var wave := clampf(t * 1.6 - k * 0.12, 0.0, 1.0)
		if wave <= 0.0: continue
		var points := PackedVector2Array()
		for i in 41: points.append(at + Vector2.from_angle(i * TAU / 40) * Vector2(1.0, 0.82) * (12.0 + 90.0 * ease(wave, 0.5)))
		_line(points, Color(PEACE.lightened(0.3), 1.0 - wave), 2.0)


# --- Reverse Trap ------------------------------------------------------------------------------

func _draw_reverse() -> void:
	var go: float = _it["go"]
	if go < 0.0: return
	var rise := ease(minf(go / 0.25, 1.0), 0.4)
	_medal(_spot(_it["at"]) - Vector2(0, 80.0 * rise), lerpf(8.0, 40.0, rise), _fade(go, SWAP, 0.75), cos(smoothstep(0.35, 0.8, go) * TAU))
	var turn := smoothstep(0.35, 0.8, go)
	var alpha := minf(go / 0.12, 1.0) * _fade(go, SWAP, 0.8)
	for who: Dictionary in _it["who"]:
		if not is_same(_visual.table.field[who["p"]][who["z"]], who["object"]): continue
		var now := _change(who["p"], who["z"])
		var gain: Array = who["was"] if turn < 0.5 else now
		# Solo se enseña lo que cambia de verdad.
		if gain == [0, 0] or (turn >= 0.5 and now == who["was"]): continue
		var i := 0 if int(gain[0]) != 0 else 1
		var up := int(gain[i]) > 0
		var at := _spot(who["at"])
		# La flecha se estrecha y sale por el otro lado, ya del reves.
		_draw_arrow(at + Vector2(0, -8), up, alpha * absf(cos(turn * PI)))
		_say(("%s %+d" % [["ATK", "DEF"][i], int(gain[i])]).replace("-", "−"), at + Vector2(0, 58), 17, Color((LEAF if up else RED).lightened(0.45), alpha * absf(cos(turn * PI))))


func _draw_reverse_light() -> void:
	var go: float = _it["go"]
	if go < 0.0: return
	var alpha := minf(go / 0.12, 1.0) * _fade(go, SWAP, 0.75)
	_ring(_it["at"], 50.0, Color(VOID, alpha), 1.5)
	var turn := smoothstep(0.35, 0.8, go)
	for who: Dictionary in _it["who"]:
		var up := int(who["was"][0]) + int(who["was"][1]) > 0
		var first := LEAF if up else RED
		var tone := first.lerp(RED if up else LEAF, turn)
		_ring(who["at"], 54.0, Color(tone, alpha), 1.7)
		_blob(_light, _spot(who["at"]), Vector2(220, 150), Color(tone, 0.5 * alpha))
		if turn <= 0.0 or turn >= 1.0: continue
		for k in 2:
			var points := PackedVector2Array()
			for i in 21: points.append(_lift(who["at"], 14.0) + Vector2.from_angle(turn * TAU + k * PI + i / 20.0 * 2.4) * Vector2(46, 42))
			var glow := Color([LEAF, RED][k].lightened(0.15), sin(turn * PI))
			_line(points, glow, 2.8)
			var way := (points[20] - points[17]).normalized()
			_blend(_light, [points[20] + way * 16.0, points[20] + way.orthogonal() * 10.0, points[20] - way.orthogonal() * 10.0], [glow, glow, glow])


# --- dibujo ------------------------------------------------------------------------------------

func _dark() -> float:
	if _it.is_empty(): return 0.2 * _fade(float(_block["age"]), BLOCK, 0.4) if not _block.is_empty() else 0.0
	var go := maxf(float(_it["go"]), 0.0)
	var start := _rise(0.2)
	var left := 1.0 - minf(float(_it["idle"]) / 0.3, 1.0)
	var waiting := float(_it["go"]) < 0.0
	match str(_it["kind"]):
		"fissure": return 0.0 if waiting else 0.34 * _glow(SPLIT)
		"wipe": return 0.44 * start * left * (1.0 if waiting else lerpf(0.3, 1.0, _fade(go, SCATTER)))
		"grace": return (0.1 if _it.has("served") else 0.36) * start * left
		"jar": return 0.34 * _jar_size()
		"prong": return 0.4 * (minf(_it["marks"].size() / 3.0, 1.0) * 0.5 if waiting else _glow(PINCER))
		"anti": return 0.46 * start * _fade(go, RETURN)
		"circle": return 0.0 if waiting else 0.34 * _glow(SEAL)
		"waboku": return 0.0 if waiting else 0.26 * _glow(DOME)
		"reverse": return 0.0 if waiting else 0.34 * _glow(SWAP)
	return 0.0


func _draw_light() -> void:
	if not _block.is_empty(): _draw_block()
	match str(_it.get("kind", "")):
		"fissure":
			var power := _rise(0.2) * _fade(maxf(float(_it["go"]), 0.0), SPLIT, 0.6)
			_ring(_it["at"], 50.0, Color(EARTH, power), 1.6)
			if not _it["marks"].is_empty(): _blob(_light, _spot(_it["marks"][0]["at"]), Vector2(330, 190), Color(EARTH, 0.7 * power))
		"wipe": _draw_wipe_light()
		"grace": _draw_grace_light()
		"jar": _draw_jar_light()
		"prong": _draw_prong_light()
		"anti": _draw_anti_light()
		"circle":
			_draw_mark()
			_draw_circle_light()
		"waboku": _draw_waboku_light()
		"reverse": _draw_reverse_light()


func _draw_face() -> void:
	if not _block.is_empty(): _say("0", _spot(_block["at"]) + Vector2(0, 13), 38, Color(0.85, 1.0, 1.0, _fade(float(_block["age"]), BLOCK, 0.6)))
	match str(_it.get("kind", "")):
		"fissure": _draw_fissure()
		"wipe": _draw_wipe()
		"grace": _draw_grace()
		"jar": _draw_jar()
		"prong": _draw_prong()
		"anti": _coin(_it["texture"], SKY, _rod(), 40.0 * _rise(0.25), _fade(maxf(float(_it["go"]), 0.0), 0.35))
		"circle": _draw_held(18.0, 0.75)
		"waboku": _draw_waboku()
		"reverse": _draw_reverse()


func _draw_shine() -> void:
	_draw_bolts()
	if not _block.is_empty():
		var flash := _fade(float(_block["age"]), 0.35)
		_blob(_shine, _spot(_block["at"]), Vector2(200, 170), Color(PEACE, 0.85 * flash))
	if _it.is_empty(): return
	var go: float = _it["go"]
	match str(_it["kind"]):
		"fissure":
			if go >= 0.0: _motes(_it["marks"][0]["at"], 110.0, 110.0, EARTH, 40, _glow(SPLIT), 5)
		"wipe":
			_motes(_it["at"], 60.0, 160.0, VOID, 24, 0.9 * _rise(0.2) * _fade(maxf(go, 0.0), SCATTER), 5)
		"grace":
			_motes(_it["at"], 120.0, 320.0 if int(_it["p"]) == 0 else 60.0, SUN, 40, (0.3 if _it.has("served") else 0.9) * _rise(0.3) * (1.0 - minf(float(_it["idle"]) / 0.4, 1.0)), 5)
			_draw_melt_dust()
		"jar":
			if go >= 0.0: _motes(_it["at"], 30.0, 150.0, SEA, 20, 0.9 * _jar_size(), 3)
			if _it.has("tag") and float(_it["u"]) < 1.0: _blob(_shine, _jar_mouth(), Vector2(110, 46), Color(FIRE, sin(clampf(float(_it["u"]), 0.0, 1.0) * PI)))
		"prong": _draw_prong_shine()
		"anti": _draw_anti_shine()
		"circle":
			_draw_circle()
			if go >= 0.0: _motes(_it["to"], 70.0, 50.0, LILAC, 26, 0.9 * _glow(SEAL), 5)
		"waboku":
			if go >= 0.0: _motes(Vector2(CENTER.x, 400.0 if int(_it["p"]) == 0 else 200.0), 210.0, 130.0, PEACE, 46, 0.7 * _glow(DOME), 5)
		"reverse":
			if go >= 0.0:
				for who: Dictionary in _it["who"]: _motes(who["at"], 56.0, 70.0, VOID, 16, 0.8 * _glow(SWAP), int(who["at"].x))


## Polvo de luz de cada carta descartada, hacia el cementerio.
func _draw_melt_dust() -> void:
	for it: Dictionary in _it["melts"]:
		var t: float = it["age"]
		var from := _middle(it["quad"]) + Vector2(0, -50 if it["p"] == 0 else 50)
		var to := _spot(DuelGeometry.GRAVE[it["p"]])
		_rng.seed = int(from.x)
		for i in 34:
			var f := clampf(t * 1.7 - _rng.randf() * 0.7, 0.0, 1.0)
			var loose := Vector2(_rng.randf_range(-34, 34), _rng.randf_range(-44, 44)) * (1.0 - f)
			if f > 0.0 and f < 1.0: _spark(from.lerp(to, f * f) + loose, _rng.randf_range(5, 13), Color(HOLY, 0.9 * sin(f * PI)))
