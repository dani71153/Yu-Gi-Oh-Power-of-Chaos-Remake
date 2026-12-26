extends "res://scenes/duel/duel_fx_layer.gd"
## Efectos de las magias y trampas que comparten dibujo por familias (los reparte
## duel_spell_fx.gd): equipos, campos, daño, curacion y las que tocan una sola carta.
##
## Nada se adivina: el objetivo, el golpe y la rotura los marca el motor, y las cifras de ATK y DEF
## son la diferencia real entre antes y despues de la carta.

const Nature := preload("res://scenes/duel/duel_nature.gd")
const FIRE := Color(1.0, 0.42, 0.08)
const LEAF := Color(0.35, 1.0, 0.45)
const RED := Color(1.0, 0.25, 0.18)
const BLUE := Color(0.35, 0.65, 1.0)
const SUN := Color(1.0, 0.8, 0.35)
const CENTER := Vector2(525, 300)

## Familia y color de cada carta, por id interno.
const CARDS := {
	300: ["equip", Color(1.0, 0.62, 0.2)], 301: ["equip", Color(0.6, 0.2, 1.0)],
	302: ["equip", Color(0.75, 0.2, 0.9)], 304: ["equip", Color(0.3, 1.0, 0.6)],
	307: ["equip", Color(1.0, 0.5, 0.2)], 309: ["equip", Color(0.6, 0.9, 0.2)],
	311: ["equip", Color(0.85, 0.9, 1.0)], 314: ["equip", Color(1.0, 0.8, 0.25)],
	315: ["equip", Color(1.0, 0.95, 0.35)], 318: ["equip", Color(0.55, 0.65, 1.0)],
	321: ["equip", Color(0.7, 0.4, 1.0)], 322: ["equip", Color(0.45, 0.45, 1.0)],
	324: ["equip", Color(0.6, 0.75, 0.85)], 325: ["equip", Color(1.0, 0.3, 0.12)],
	326: ["equip", Color(0.35, 1.0, 0.8)], 327: ["equip", Color(0.2, 0.6, 1.0)],
	329: ["field", Color(0.35, 0.95, 0.35)], 330: ["field", Color(0.95, 0.7, 0.35)],
	331: ["field", Color(0.65, 0.8, 0.95)], 332: ["field", Color(1.0, 0.82, 0.32)],
	333: ["field", Color(0.25, 0.65, 1.0)], 334: ["field", Color(0.62, 0.3, 1.0)],
	342: ["sparks", FIRE], 343: ["meteor", FIRE], 344: ["blaze", FIRE],
	338: ["heal", LEAF], 339: ["heal", LEAF], 341: ["heal", LEAF],
	1015: ["rein", RED], 1016: ["wall", BLUE], 319: ["stop", SUN],
	1009: ["despell", Color(0.3, 0.85, 1.0)], 1004: ["untrap", Color(1.0, 0.35, 0.7)],
	# Las que trajo Kaiba y se parecen a estas
	303: ["equip", Color(1.0, 0.42, 0.10)], 320: ["equip", Color(0.95, 0.25, 0.6)],
	313: ["equip", Color(0.75, 0.85, 1.0)], 310: ["equip", Color(0.5, 0.3, 0.75)],
	312: ["equip", Color(1.0, 0.92, 0.55)], 1042: ["equip", Color(0.55, 0.8, 1.0)],
	1060: ["equip", Color(0.25, 1.0, 0.35)], 1046: ["equip", Color(0.55, 0.85, 0.2)],
	1047: ["equip", Color(0.8, 0.75, 0.2)], 1058: ["equip", Color(0.95, 0.35, 0.35)],
	656: ["equip", Color(0.4, 0.75, 1.0)],
	657: ["equip", Color(0.7, 0.85, 1.0)], 1082: ["wall", Color(0.55, 0.9, 0.3)],
	1125: ["field", Color(0.75, 0.6, 0.25)], 1126: ["field", Color(0.2, 0.6, 1.0)],
	1127: ["field", Color(1.0, 0.4, 0.12)], 1128: ["field", Color(0.45, 1.0, 0.75)],
	1129: ["field", Color(1.0, 0.95, 0.6)], 1130: ["field", Color(0.6, 0.25, 1.0)],
	340: ["heal", LEAF], 346: ["blaze", FIRE], 1075: ["rein", RED], 1076: ["wall", BLUE],
	1043: ["stop", SUN], 1079: ["despell", Color(0.45, 0.9, 0.85)],
}
const LEAFY := {329: Nature.FOREST, 332: Nature.SOGEN}   # campos con hojas y briznas
const BURNS := ["sparks", "meteor", "blaze"]
const BREAKERS := ["despell", "untrap"]
## Recuadro de la ilustracion dentro de la carta: las originales y las modernas.
const ART := [Rect2(0.1452, 0.2118, 0.7078, 0.5042), Rect2(0.12, 0.1839, 0.7617, 0.5195)]

## Tics de los tramos que esta capa dibuja en lugar del original; la version corta, la mitad.
const EQUIP := 28
const FIELD := 42               # el cambio de campo original son 81
const TURN := 16
const HELD := 40                # lo que el duelo espera a De-Spell y Remove Trap
const LP_WAIT := 13.0           # del final de la activacion al aviso de los LP
const ARRIVES := 0.62           # momento del tramo en que el medallon toca al monstruo
const WAVE := 0.3               # y en que la onda sale de la carta de campo
const REACH := 680.0
## Segundos
const BOOST := 1.0
const TEXT := 0.95
const BLOW := 1.05
const ARROWS := 0.8
const BREAK := 1.6              # De-Spell y Remove Trap
const ERASE := 0.95             # la carta envuelta empieza a borrarse
const ERASED := 1.5
const TAUT := 0.42              # la cadena engancha la trampa
const TEAR := 0.75              # y la arranca
const SNAP := 1.05              # hasta que se rompe
const PATIENCE := 25.0
## Lo que otra capa puede alargar (duel_spell_families_kaiba.gd): tics de cada tramo, momentos de
## ese tramo y segundos que el dibujo se queda despues.
const SPANS := {"equip": EQUIP, "field": FIELD, "held": HELD, "arrives": ARRIVES, "wave": WAVE,
	"equipped": BOOST, "trapped": BOOST, "arrows": ARROWS, "blow": BLOW, "erase": ERASE, "snap": SNAP, "break": BREAK}

var stats: DuelCardStats           # ATK y DEF reales
var field: Node2D                  # duel_field_visual.gd: descubre la mesa nueva
var attack: Node2D                 # duel_attack_fx.gd: pone los cristales y la sacudida
var life: Node2D                   # duel_life_points.gd: caja de LP ancha o estrecha
var spans := SPANS
var _time := 0.0
var _nature := Nature.new()
var _it := {}                      # efecto en curso; "go" = segundos desde que el motor lo resuelve, -1 antes
var _held := {}                    # monstruo que la capa tiene levantado


static func kind_of(card: int) -> String:
	return CARDS[card][0] if CARDS.has(card) else ""


## Equipos y curaciones salen a menudo: su activacion siempre es la corta.
static func brief(kind: String) -> bool:
	return kind == "equip" or kind == "heal"


func _init() -> void:
	super()
	name = "SpellFamilies"
	z_index = 0                    # hereda el de la capa de magias


func reset() -> void:
	_drop()
	if _visual != null: _forget(false)
	_refresh()


func busy() -> bool:
	return not _it.is_empty()


## Empieza el efecto de `card`. `left`: tics que quedan de su activacion; `speed` 2 = version corta.
func begin(card: int, p: int, z: int, object: Dictionary, speed: float, left: float) -> void:
	_drop()
	_it = {"kind": kind_of(card), "tone": CARDS[card][1], "texture": CardDB.card_texture(card), "leaves": LEAFY.get(card, []), "p": p, "z": z, "at": DuelGeometry.zone(p, z),
		"object": object, "speed": speed, "age": 0.0, "idle": 0.0, "go": -1.0, "u": -1.0, "due": (left + LP_WAIT) / NativeClock.HZ, "before": _powers()}


## Un clic: lo que quede pasa deprisa.
func hurry() -> void:
	if not _it.is_empty(): _it["speed"] = 5.0


func _drop() -> void:
	_put_down()
	if field != null: field.end_sweep()
	_it = {}


# --- avisos de la presentacion -----------------------------------------------------------------

## La presentacion prepara un tramo. Devuelve los tics que debe durar si lo dibuja esta capa.
func notice(event: Dictionary) -> int:
	if _it.is_empty(): return 0
	var kind: String = _it["kind"]
	var p := int(event.get("p", 0)) & 1
	match str(event["mode"]):
		"card_blink":
			if kind in ["rein", "wall", "stop", "despell", "untrap"] and event.has("zone") and not event.get("hand", false): _aim(p, clampi(int(event["zone"]), 0, 10))
		"move":
			if kind != "equip" or event.get("kind", "") != "cmd84" or int(event.get("card", -1)) != int(_it["object"].get("card", -2)): return 0
			var b := int(event["b"])
			if (b >> 8) & 15 > 4: return 0
			_aim(b & 1, (b >> 8) & 15)
			var ticks := _paced(spans["equip"], _it["speed"])
			event["sounds"] = [[int(ticks * float(spans["arrives"])), _visual.game + "/voice/internal/equip.wav"]]
			return _claim(event, ticks)
		"field_change":
			if kind != "field" or int(event.get("terrain", 0)) == 0 or field == null: return 0
			field.begin_sweep(_it["at"])
			return _claim(event, _paced(spans["field"], _it["speed"]))
		"change_position":
			if kind != "stop": return 0
			var z := clampi(int(event.get("zone", 0)), 0, 4)
			_aim(p, z)
			var object: Dictionary = _it["victim"]
			if int(object.get("card", -1)) < 0: return 0
			_it["back"] = _card_texture(int(object["card"]), bool(object.get("face", true)))
			_it["front"] = CardDB.card_texture(int(object["card"]))
			return _claim(event, _paced(TURN, _it["speed"]))
		"lp_hold":
			var hurt := int(event.get("amount", 0)) < 0
			if float(_it["go"]) >= 0.0 or (kind in BURNS) != hurt or (kind != "heal" and not hurt): return 0
			_it["go"] = 0.0
			_it["side"] = p
			_it["amount"] = int(event["amount"])
			if hurt and attack != null and attack.shake != null: attack.shake.direct(absi(int(event["amount"])), _heading(), 1.0)
			return int(event["frames"])
	return 0


func _claim(event: Dictionary, ticks: int) -> int:
	event["family_tag"] = {}
	_it["tag"] = event["family_tag"]
	_it["u"] = -1.0
	return ticks


func _aim(p: int, z: int) -> void:
	if _it.get("cell", []) != [p, z]: _it["aimed"] = 0.0
	_it["cell"] = [p, z]
	_it["to"] = DuelGeometry.zone(p, z)
	_it["victim"] = _visual.table.field[p][z]


## El motor destruye la carta señalada: se agrieta aqui. true = la retira esta capa.
func take_down(p: int, z: int) -> bool:
	if str(_it.get("kind", "")) not in BREAKERS or float(_it["go"]) >= 0.0: return false
	var object: Dictionary = _visual.table.field[p][z]
	if int(object.get("card", -1)) < 0 or is_same(object, _it["object"]): return false
	_aim(p, z)
	_it["go"] = 0.0
	_it["front"] = CardDB.card_texture(int(object["card"]))
	_it["seed"] = randi()
	_spend(p, z, object)
	_visual.table.revision += 1
	_visual.wait_for(_paced(spans["held"], _it["speed"]))
	Audio.play_sfx(_visual.game + "/voice/internal/attack.wav")
	return true


# --- ATK y DEF ---------------------------------------------------------------------------------

func _powers() -> Dictionary:
	var out := {}
	if stats == null or _visual == null: return out
	for p in 2:
		for z in 5:
			var object: Dictionary = _visual.table.field[p][z]
			if int(object.get("card", -1)) >= 0: out[p * 5 + z] = [object, stats._current(p, z)]
	return out


## [ATK, DEF] que ha ganado o perdido un monstruo desde que se activo la carta.
func _gain(p: int, z: int) -> Array:
	var old: Array = _it["before"].get(p * 5 + z, [])
	if old.is_empty() or not is_same(_visual.table.field[p][z], old[0]): return [0, 0]
	var now: Array = stats._current(p, z)
	return [int(now[0]) - int(old[1][0]), int(now[1]) - int(old[1][1])]


# --- tiempo ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _visual == null: return
	delta = NativeClock.ticks(delta) / NativeClock.HZ
	_time += delta
	if not _spent.is_empty(): _forget(true)
	if not _it.is_empty(): _advance(delta * float(_it["speed"]) * tempo, delta)
	if busy() or _drawn: _refresh()


func _advance(delta: float, real: float) -> void:
	var active: Dictionary = _visual.active
	_it["age"] += real
	if _it.has("aimed"): _it["aimed"] += real
	if float(_it["go"]) >= 0.0: _it["go"] += delta
	if _it.has("tag"):
		if is_same(active.get("family_tag"), _it["tag"]): _it["u"] = clampf(_tick() / maxf(float(active["frames"]), 1.0), 0.0, 1.0)
		elif float(_it["u"]) >= 0.0: _it["u"] = 1.0
	var go: float = _it["go"]
	var u: float = _it["u"]
	var limit: float = spans["blow"]
	match str(_it["kind"]):
		"equip":
			if go < 0.0 and u >= float(spans["arrives"]): _it["go"] = 0.0
			if go >= 0.0:
				_lift_monster(go < 0.45)
				# El motor suma el equipo un poco despues de que llegue.
				if not _it.has("told") and _gain(_it["cell"][0], _it["cell"][1]) != [0, 0]: _it["told"] = go
			limit = maxf(spans["equipped"], float(_it.get("told", 0.0)) + TEXT)
		"field":
			if go < 0.0 and u >= float(spans["wave"]):
				_it["go"] = 0.0
				_it["arrows"] = _helped()
			if u >= float(spans["wave"]) and not _it.has("open"):
				field.sweep(_radius())
				if u >= 1.0:
					_it["open"] = true
					field.end_sweep()
			limit = float(spans["arrows"]) + int(spans["field"]) * (1.0 - float(spans["wave"])) / NativeClock.HZ
		"rein", "wall":
			if go < 0.0: _watch_gain()
			else: _lift_monster(go < 0.55)
			limit = spans["trapped"]
		"stop":
			if go < 0.0 and u >= 1.0: _it["go"] = 0.0
			limit = 0.35
		"despell", "untrap":
			if go >= float(spans["snap" if _it["kind"] == "untrap" else "erase"]) and not _it.has("snapped"): _snap()
			limit = spans["break"]
	if go > limit:
		_drop()
		return
	if go >= 0.0 or (_it.has("tag") and is_same(active.get("family_tag"), _it["tag"])): return
	# Sigue a la espera: si el duelo pasa a otra cosa, el motor no uso el efecto.
	var object: Dictionary = _it["object"]
	if not is_same(_visual.table.field[_it["p"]][_it["z"]], object) or object.has("moving"): _it["idle"] += real
	if float(_it["idle"]) > 0.6 or float(_it["age"]) > PATIENCE or active.get("mode", "") in ["phase_native", "next_turn", "banner"]: _drop()


## Reinforcements y Castle Walls no traen aviso propio: se ven cuando las cifras cambian.
func _watch_gain() -> void:
	if int(_it.get("looked", -1)) == _visual.visual_tick: return
	_it["looked"] = _visual.visual_tick
	for key: int in _it["before"]:
		if _gain(key / 5, key % 5) == [0, 0]: continue
		_aim(key / 5, key % 5)
		_it["go"] = 0.0
		Audio.play_sfx(_visual.game + "/voice/internal/equip.wav")
		_gained()
		return


## Una trampa de ATK o DEF acaba de cambiar las cifras de su monstruo.
func _gained() -> void:
	pass


## Monstruos a la vista a los que el terreno cambia las cifras: {at, up}.
func _helped() -> Array:
	var out := []
	for key: int in _it["before"]:
		var gain := _gain(key / 5, key % 5)
		if gain == [0, 0] or not bool(_it["before"][key][0].get("face", true)): continue
		out.append({"at": DuelGeometry.zone(key / 5, key % 5), "up": int(gain[0]) + int(gain[1]) > 0, "cell": [key / 5, key % 5], "object": _it["before"][key][0]})
	return out


func _lift_monster(up: bool) -> void:
	if not up or _visual.active.get("mode", "") in ["attack", "strike", "battle_result", "explosion"]:
		_put_down()
		return
	if not _held.is_empty() or _it.has("lowered"): return
	var object: Dictionary = _visual.table.field[_it["cell"][0]][_it["cell"][1]]
	# Otra capa ya lo tiene en el aire, o se fue.
	if int(object.get("card", -1)) < 0 or _visual.aloft(object): return
	_held = object
	_visual.offered.append(object)
	_visual.table.revision += 1


func _put_down() -> void:
	if _held.is_empty(): return
	_visual.put_down(_held)
	_held = {}
	_it["lowered"] = true


## Los trozos son los mismos que deja un monstruo al romperse en combate.
func _snap() -> void:
	_it["snapped"] = true
	Audio.play_sfx(_visual.game + "/voice/internal/card_attacked_brake.wav")
	if _it["kind"] != "untrap" or attack == null or _visual.attack_style != "modern": return
	attack._breaks.append({"quad": _quad(_torn_pose(SNAP)), "texture": _it["front"], "dir": Vector2(0, -0.4), "age": 0.0, "seed": _it["seed"]})


# --- piezas ------------------------------------------------------------------------------------

static func _spot(at: Vector2) -> Vector2:
	return DuelCamera.project(at)


func _line(points: PackedVector2Array, color: Color, width: float) -> void:
	if points.size() < 2: return
	_light.draw_polyline(points, Color(color, color.a * 0.1), width * 9.0, true)
	_light.draw_polyline(points, Color(color, color.a * 0.22), width * 4.0, true)
	_light.draw_polyline(points, color, width, true)


func _ring(at: Vector2, radius: float, color: Color, width: float) -> void:
	if radius <= 0.5 or color.a <= 0.0: return
	var points := PackedVector2Array()
	for i in 57: points.append(_spot(at + Vector2.from_angle(i * TAU / 56) * radius))
	_line(points, color, width)


## Anillo grande: solo lo que cae dentro de la mesa.
func _wave_ring(at: Vector2, radius: float, color: Color, width: float) -> void:
	if radius <= 1.0: return
	var table := Rect2(DuelGeometry.FIELD_X, 0, 570, 600)
	var points := PackedVector2Array()
	for i in 145:
		var spot := at + Vector2.from_angle(i * TAU / 144) * radius
		if table.has_point(spot): points.append(_spot(spot))
		else:
			_line(points, color, width)
			points = PackedVector2Array()
	_line(points, color, width)


func _column(at: Vector2, radius: float, tall: float, color: Color, power: float) -> void:
	if power <= 0.0: return
	var foot := _spot(at)
	var wide := (_spot(at + Vector2(radius, 0)) - foot).length()
	var deep := (_spot(at + Vector2(0, radius)) - foot).length()
	var up := Vector2(0, -tall)
	var clear := Color(color, 0)
	for i in 24:
		var a := -1.0 + i / 12.0
		var b := a + 1.0 / 12.0
		var from := foot + Vector2(a * wide, sqrt(maxf(1.0 - a * a, 0.0)) * deep)
		var to := foot + Vector2(b * wide, sqrt(maxf(1.0 - b * b, 0.0)) * deep)
		var tone := Color(color, 0.55 * power * (0.35 + 0.65 * pow(absf(a), 3.0)))
		_blend(_light, [from, to, to + up, from + up], [tone, tone, clear, clear])


## Resplandor que sube desde debajo de una carta; _over la vuelve a poner encima.
func _under(at: Vector2, tone: Color, power: float) -> void:
	if power <= 0.0: return
	_blob(_light, _spot(at) + Vector2(0, 6), Vector2(170, 120), Color(tone, 0.75 * power))
	_ring(at, 47.0, Color(tone, power), 1.5)
	_column(at, 44.0, 74.0, tone, 0.9 * power)


func _over(cell: Array, object: Dictionary, tone: Color, power: float, glow := true) -> void:
	if power <= 0.0 or not is_same(_visual.table.field[cell[0]][cell[1]], object) or int(object.get("card", -1)) < 0: return
	if _visual.aloft(object) or object.has("moving") or _visual._taken_at(cell[0], cell[1]): return
	var quad := _quad(_lying(cell, object))
	if glow: Paint.glow(_face, quad, tone, 1.1 * power)
	Paint.card(_face, quad, _card_texture(int(object["card"]), bool(object.get("face", true))))


## Postura de una carta de la mesa: su casilla, su lado y su posicion.
static func _lying(cell: Array, object: Dictionary) -> Dictionary:
	return {"at": DuelGeometry.zone(cell[0], cell[1]), "roll": (PI if int(cell[0]) == 1 else 0.0) + (PI / 2 if bool(object.get("defense", false)) else 0.0)}


func _motes(at: Vector2, radius: float, tall: float, color: Color, count: int, power: float, seed_at: int) -> void:
	if power <= 0.0: return
	_rng.seed = seed_at
	for i in count:
		var spot := _spot(at + Vector2.from_angle(_rng.randf() * TAU) * radius * sqrt(_rng.randf()))
		var life := fposmod(_rng.randf() + _time * _rng.randf_range(0.7, 1.5), 1.0)
		_spark(spot - Vector2(0, tall * life), _rng.randf_range(5, 17), Color(color, power * sin(life * PI)))


## Cinta de luz en arco, entre `tail` y `head` de su recorrido.
func _ribbon(a: Vector2, b: Vector2, bend: Vector2, color: Color, width: float, tail: float, head: float) -> void:
	if head - tail < 0.02: return
	var path := []
	for k in 22:
		var f := lerpf(tail, head, k / 21.0)
		path.append([a.lerp(b, f) + bend * sin(f * PI), width * (0.3 + 0.7 * k / 21.0), 0.1 + 0.9 * k / 21.0])
	_tube(_light, path, color)


func _say(text: String, at: Vector2, size: int, color: Color) -> void:
	if color.a <= 0.0: return
	var font := Art.font()
	var place := at - Vector2(Art._width(font, text, size) / 2.0, 0)
	_face.draw_string_outline(font, place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 9, Color(0.02, 0.0, 0.05, 0.95 * color.a))
	_face.draw_string(font, place, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Medallon: la ilustracion de la carta instalada, recortada en circulo. `turn` lo estrecha al girar.
func _medal(at: Vector2, radius: float, alpha: float, turn := 1.0) -> void:
	var texture: Texture2D = _it["texture"]
	if texture == null or alpha <= 0.0 or radius < 1.0 or turn < 0.05: return
	var tone: Color = _it["tone"]
	var art: Rect2 = ART[int(texture.has_meta("enlarged"))]
	var size := texture.get_size()
	var cut := 0.49 * minf(art.size.x * size.x, art.size.y * size.y)
	var squash := Vector2(turn, 1)
	var edge := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 48:
		var ray := Vector2.from_angle(i * TAU / 48)
		edge.append(at + ray * radius * squash)
		uvs.append(art.get_center() + ray * cut / size)
	_blob(_face, at, Vector2(radius, radius) * 4.2 * squash, Color(tone, 0.75 * alpha))
	_face.draw_colored_polygon(edge, Color(1, 1, 1, alpha), uvs, texture)
	edge.append(edge[0])
	for layer: Array in [[0.22, Color(0.05, 0.02, 0.08, 0.9 * alpha)], [0.14, Color(tone.lerp(SUN, 0.35), alpha)], [0.045, Color(1, 1, 0.94, alpha)]]:
		_face.draw_polyline(edge, layer[1], radius * float(layer[0]), true)
	for i in 8:
		var ray := Vector2.from_angle(i * TAU / 8 + PI / 8) * squash
		var foot := at + ray * radius * 1.1
		var side := ray.orthogonal() * radius * 0.09
		var tint := Color(tone.lightened(0.45), alpha)
		_blend(_face, [foot - side, foot + ray * radius * 0.22, foot + side], [tint, tint, tint])


## Lengua de fuego viva desde `at`, con la cola hacia el lado contrario de `way`.
func _flame(at: Vector2, way: Vector2, radius: float, long: float, seed_at: int, power: float, dense := 1.0) -> void:
	if power <= 0.0 or radius < 0.5: return
	_rng.seed = seed_at
	var side := way.orthogonal()
	_blob(_shine, at, Vector2(radius, radius) * 7.0, Color(FIRE, 0.4 * power))
	for layer: Array in [[1.0, Color(0.9, 0.12, 0.02, 0.3), 26], [0.75, Color(1.0, 0.4, 0.05, 0.34), 24], [0.48, Color(1.0, 0.75, 0.2, 0.4), 18], [0.26, Color(1, 1, 0.8, 0.5), 11]]:
		var width: float = layer[0]
		var tone: Color = layer[1]
		for i in int(float(layer[2]) * dense):
			var u := pow(fposmod(_rng.randf() + _time * _rng.randf_range(1.6, 2.6), 1.0), 1.3)
			var sway := sin(u * 9.0 + seed_at - _time * 14.0) * radius * 0.28 * u + _rng.randf_range(-1, 1) * radius * (0.75 - 0.6 * u) * width
			var size := radius * 2.3 * (1.0 - 0.72 * u) * width * _rng.randf_range(0.7, 1.2)
			_blob(_shine, at - way * long * u * (0.55 + 0.45 * width) + side * sway, Vector2(size, size), Color(tone, tone.a * power * (1.0 - u * u * 0.6) / sqrt(dense)))
	for i in int(14 * dense):
		var u := fposmod(_rng.randf() + _time * 1.4, 1.0)
		_spark(at - way * long * u * 1.25 + side * _rng.randf_range(-1, 1) * radius * 1.5, _rng.randf_range(4, 10), Color(1.0, 0.6, 0.2, 0.9 * power * (1.0 - u)))


## Hoguera a lo ancho de la mesa: nueve lenguas, las del centro mas altas.
func _burst(at: Vector2, radius: float, grown: float, power: float) -> void:
	for i in 9:
		var f := (i - 4) / 4.0
		var tall := radius * (1.75 - 0.95 * absf(f)) * (1.0 if i % 2 == 0 else 0.72) * grown
		_flame(at + Vector2(f * radius * 1.25, 4.0 + 8.0 * (1.0 - f * f)), Vector2(-0.12 * f, 1).normalized(), radius * (0.34 - 0.08 * absf(f)), tall, 5 + i, power, 0.5)
	_blob(_shine, at + Vector2(0, 8), Vector2(radius * 3.4, radius), Color(1, 0.85, 0.5, 0.9 * power))


## Brasas que saltan una vez con el golpe.
func _embers(at: Vector2, radius: float, t: float, count: int) -> void:
	if t <= 0.0 or t >= 1.0: return
	_rng.seed = 12
	for i in count:
		var ray := Vector2.from_angle(_rng.randf_range(PI * 1.05, PI * 1.95))
		_spark(at + ray * radius * _rng.randf_range(0.5, 2.3) * ease(t, 0.4) + Vector2(0, 60.0 * t * t), _rng.randf_range(4, 13), Color(1.0, 0.6, 0.2, 1.0 - t))


func _draw_arrow(at: Vector2, up: bool, alpha: float) -> void:
	if alpha <= 0.0: return
	var way := -1.0 if up else 1.0
	for layer: Array in [[1.35, Color(0.02, 0.02, 0.05, 0.9 * alpha)], [1.0, Color(LEAF if up else RED, alpha)]]:
		var shape := PackedVector2Array()
		for corner: Vector2 in [Vector2(0, 13), Vector2(12, -1), Vector2(5, -1), Vector2(5, -12), Vector2(-5, -12), Vector2(-5, -1), Vector2(-12, -1)]:
			shape.append(at + corner * Vector2(1, way) * float(layer[0]))
		_face.draw_colored_polygon(shape, layer[1])


## Brillo de un efecto que entra rapido y se apaga en el ultimo tercio de `total`.
func _glow(total: float) -> float:
	var go: float = _it["go"]
	return 0.0 if go < 0.0 else minf(go / 0.1, 1.0) * _fade(go, total, 0.6)


func _marked_pose() -> Dictionary:
	return _lying(_it["cell"], _it["victim"])


## El monstruo levantado, con su halo.
func _draw_held(height: float, stay: float) -> void:
	if _held.is_empty(): return
	var up := sin(clampf(float(_it["go"]) / stay, 0.0, 1.0) * PI)
	var pose := _marked_pose()
	Paint.shade(_face, _quad(pose), Vector2(3, 6), 0.5 * up)
	pose["h"] = height * up
	pose["scale"] = 1.0 + 0.1 * up
	var quad := _quad(pose)
	Paint.glow(_face, quad, _it["tone"], 1.6 * up)
	Paint.card(_face, quad, _card_texture(int(_held["card"]), bool(_held.get("face", true))))


func _draw_gain() -> void:
	var gain := _gain(_it["cell"][0], _it["cell"][1])
	var parts := PackedStringArray()
	for i in 2:
		if int(gain[i]) != 0: parts.append("%s %+d" % [["ATK", "DEF"][i], gain[i]])
	if parts.is_empty(): return
	var age := float(_it["go"]) - float(_it.get("told", 0.0))
	var tone := Color(0.65, 1.0, 0.65) if int(gain[0]) + int(gain[1]) > 0 else Color(1.0, 0.6, 0.5)
	_say("   ".join(parts).replace("-", "−"), _spot(_it["to"]) + Vector2(0, 78.0 - 8.0 * ease(minf(age / 0.3, 1.0), 0.4)), 18, Color(tone, minf(age / 0.1, 1.0) * _fade(age, TEXT, 0.75)))


# --- equipos -----------------------------------------------------------------------------------

func _medal_rest() -> Vector2:
	return _lift(_it["at"], 10.0) - Vector2(0, 74)


func _medal_fly(f: float) -> Vector2:
	return _medal_rest().lerp(_spot(_it["to"]) - Vector2(0, 40), f) + Vector2(0, -46) * sin(f * PI)


func _draw_equip() -> void:
	var u: float = _it["u"]
	if u < 0.0: return
	var go: float = _it["go"]
	if go < 0.0:
		var rise := ease(clampf(u / 0.26, 0.0, 1.0), 0.4)
		var fly := smoothstep(0.3, ARRIVES, u)
		_medal(_spot(_it["at"]).lerp(_medal_rest(), rise) if fly <= 0.0 else _medal_fly(fly), lerpf(8.0, 36.0, rise) - 6.0 * sin(fly * PI), minf(u / 0.08, 1.0), absf(cos(rise * TAU + fly * PI)) * 0.9 + 0.1)
		return
	# Queda flotando detras del monstruo mientras este se alza.
	_medal(_spot(_it["to"]) - Vector2(0, 40.0 + 40.0 * ease(minf(go / 0.25, 1.0), 0.4)), 36.0 + 10.0 * go, _fade(go, 0.7, 0.5))
	_draw_held(14.0, 0.45)
	_draw_gain()


func _draw_equip_light() -> void:
	var u: float = _it["u"]
	if u < 0.0: return
	var tone: Color = _it["tone"]
	_ring(_it["at"], 50.0, Color(tone, minf(u / 0.1, 1.0) * (1.0 - smoothstep(0.6, 0.9, u))), 1.5)
	var head := smoothstep(0.3, ARRIVES, u)
	var tail := smoothstep(0.42, 0.85, u)
	if head - tail > 0.02:
		var path := []
		for k in 18: path.append([_medal_fly(lerpf(tail, head, k / 17.0)), 0.3 + 0.8 * k / 17.0, k / 17.0])
		_tube(_light, path, tone)
	_draw_boost_light(230.0)


func _draw_boost_light(tall: float) -> void:
	var power := _glow(BOOST)
	if power <= 0.0: return
	var tone: Color = _it["tone"]
	var to: Vector2 = _it["to"]
	var spread := minf(float(_it["go"]) / 0.6, 1.0)
	_ring(to, 54.0, Color(tone, power), 1.7)
	_ring(to, 54.0 + 46.0 * ease(spread, 0.4), Color(tone, 1.0 - spread), 1.6)
	_blob(_light, _spot(to), Vector2(240, 160), Color(tone, 0.6 * power))
	_column(to, 47.0, tall * ease(minf(float(_it["go"]) / 0.2, 1.0), 0.4), tone, 1.2 * power)


# --- campos ------------------------------------------------------------------------------------

func _radius() -> float:
	var from: float = spans["wave"]
	var f := clampf((float(_it["u"]) - from) / (1.0 - from), 0.0, 1.0)
	return REACH * (0.35 * f + 0.65 * f * f)


## Segundos desde que sale la onda hasta que llega a esa distancia (la inversa de _radius).
func _passes(distance: float) -> float:
	return (sqrt(0.1225 + 2.6 * distance / REACH) - 0.35) / 1.3 * FIELD * (1.0 - WAVE) / NativeClock.HZ


func _draw_field() -> void:
	var u: float = _it["u"]
	if u >= 0.0 and u < WAVE + 0.15:
		var rise := ease(clampf(u / (WAVE * 0.7), 0.0, 1.0), 0.4)
		var out := smoothstep(WAVE, WAVE + 0.15, u)
		_medal(_spot(_it["at"]) - Vector2(0, 84.0 * rise), lerpf(8.0, 42.0, rise) * (1.0 + 0.5 * out), minf(u / 0.06, 1.0) * (1.0 - out), absf(cos(rise * TAU)) * 0.9 + 0.1)
	if not _it["leaves"].is_empty(): _draw_meadow()
	for mark: Dictionary in _it.get("arrows", []):
		# Cada flecha sale cuando la onda pasa por su monstruo.
		if not mark.has("since"):
			if _radius() < (_it["at"] as Vector2).distance_to(mark["at"]): continue
			mark["since"] = float(_it["go"])
		var age := float(_it["go"]) - float(mark["since"])
		var way := -1.0 if mark["up"] else 1.0
		if age < ARROWS: _over(mark["cell"], mark["object"], LEAF if mark["up"] else RED, _fade(age, ARROWS, 0.6))
		_draw_arrow(_spot(mark["at"]) + Vector2(0, -52.0 + way * 10.0 * ease(minf(age / 0.35, 1.0), 0.4)), mark["up"], minf(age / 0.08, 1.0) * _fade(age, ARROWS, 0.6))


func _draw_field_light() -> void:
	var u: float = _it["u"]
	if u < 0.0: return
	var tone: Color = _it["tone"]
	var here := minf(u / 0.1, 1.0) * (1.0 - smoothstep(WAVE, 0.75, u))
	_ring(_it["at"], 50.0, Color(tone, here), 1.6)
	_ring(_it["at"], 34.0, Color(tone, 0.6 * here), 1.1)
	_blob(_light, _spot(_it["at"]), Vector2(300, 220), Color(tone, 0.6 * here))
	if u > WAVE and u < 1.0:
		for k in 4: _wave_ring(_it["at"], _radius() - k * 22.0, Color(tone.lightened(0.15), 0.95 - 0.24 * k), 2.6 - k * 0.5)
	for mark: Dictionary in _it.get("arrows", []):
		if not mark.has("since"): continue
		var alpha := _fade(float(_it["go"]) - float(mark["since"]), ARROWS, 0.5)
		_under(mark["at"], LEAF if mark["up"] else RED, alpha)


## Sogen y Forest: hojas alrededor del medallon y, al paso de la onda, briznas que se inclinan y
## mas hojas arrastradas.
func _draw_meadow() -> void:
	var u: float = _it["u"]
	if u < 0.0: return
	var tones: Array = _it["leaves"]
	var at: Vector2 = _it["at"]
	var here := minf(u / 0.1, 1.0) * (1.0 - smoothstep(WAVE, WAVE + 0.2, u))
	for i in 18:
		var angle := i * TAU / 18 + u * 9.0
		var high := fposmod(i * 0.381 + u * 1.6, 1.0)
		var spot := _spot(at) + Vector2(cos(angle) * (34.0 + 46.0 * high), 10.0 - 150.0 * high + sin(angle) * 16.0)
		_nature.leaf(spot, 5.0 + (i * 7 % 5), angle + 1.2, sin(angle * 2.0), tones[i % 3], 0.95 * here * sin(high * PI))
	var go: float = _it["go"]
	if go >= 0.0:
		_rng.seed = 33
		for i in 420:
			var spot := Vector2(_rng.randf_range(325, 725), 45.0 + 500.0 * i / 420.0)
			var tall := _rng.randf_range(20, 36)
			var tint := (tones[i % 3] as Color).lerp(Color(1.0, 0.97, 0.5), _rng.randf_range(0.45, 0.85))
			var age := (go - _passes(spot.distance_to(at))) / 0.6
			if age <= 0.0 or age >= 1.0: continue
			var up := sin(sqrt(age) * PI)
			_nature.blade(_spot(spot), tall * up, (16.0 * sin(age * 9.0) + 13.0) * signf(spot.x - at.x + 0.01) * up, tint, 0.95 * minf(up * 2.0, 1.0))
		# Las hojas saltan con la onda y caen flotando.
		for i in 90:
			var spot := Vector2(_rng.randf_range(240, 790), _rng.randf_range(30, 560))
			var size := _rng.randf_range(5, 10)
			var turn := _rng.randf() * TAU
			var age := (go - _passes(spot.distance_to(at))) / 0.95
			if age <= 0.0 or age >= 1.0: continue
			var blown := (spot - at).normalized() * 70.0 * ease(age, 0.45) + Vector2(sin(age * 7.0 + turn) * 9.0, 0)
			_nature.leaf(_spot(spot + blown) - Vector2(0, 85.0 * sin(pow(age, 0.6) * PI)), size, turn + age * 5.0, sin(age * 13.0 + turn), tones[i % 3], minf(age / 0.1, 1.0) * _fade(age, 1.0, 0.7))
	_nature.paint(_face)


func _draw_field_shine() -> void:
	var u: float = _it["u"]
	if u < 0.0: return
	var tone: Color = _it["tone"]
	_motes(_it["at"], 60.0, 150.0, tone, 30, 0.9 * (1.0 - smoothstep(WAVE, 0.6, u)), 5)
	if u <= WAVE or u >= 1.0: return
	_rng.seed = 9
	var table := Rect2(DuelGeometry.FIELD_X + 5, 5, 560, 590)
	for i in 90:
		var spot := (_it["at"] as Vector2) + Vector2.from_angle(_rng.randf() * TAU) * _radius() * _rng.randf_range(0.9, 1.02)
		if table.has_point(spot): _spark(_spot(spot) - Vector2(0, _rng.randf_range(0, 40)), _rng.randf_range(5, 15), Color(tone.lightened(0.2), 0.8))


# --- daño --------------------------------------------------------------------------------------

## Centro del lado que recibe el fuego.
func _hit_at() -> Vector2:
	return _spot(Vector2(CENTER.x, 196.0 if int(_it["p"]) == 0 else 412.0))


func _heading() -> Vector2:
	return (_hit_at() - _spot(_it["at"])).normalized()


## 0-1 hasta el aviso de los LP; acelera y nunca llega antes que el.
func _flown() -> float:
	return 1.0 if float(_it["go"]) >= 0.0 else minf(pow(float(_it["age"]) / maxf(float(_it["due"]), 0.1), 1.5), 0.97)


static func _arc(from: Vector2, to: Vector2, f: float) -> Vector2:
	return from.lerp(to, f) - Vector2(0, 80.0 * sin(f * PI))


func _draw_burn() -> void:
	var from := _spot(_it["at"])
	var hit := _hit_at()
	var flown := _flown()
	var go: float = _it["go"]
	var power := _glow(BLOW * 0.75)
	match str(_it["kind"]):
		"sparks":
			for i in 6:
				var to := hit + Vector2((i - 2.5) * 38.0, 0)
				if go >= 0.0:
					_flame(to + Vector2(0, 4), Vector2(0, 1), 10.0, 46.0, i + 2, power, 0.5)
					continue
				var f := clampf(flown * 1.35 - (5 - i) * 0.07, 0.0, 1.0)
				if f <= 0.0: continue
				var at := _arc(from, to, f)
				_flame(at, (_arc(from, to, f + 0.02) - at).normalized(), 9.0, 54.0, i + 2, 1.0, 0.5)
			_embers(hit, 55.0, go / 0.6, 40)
		"meteor":
			if go < 0.0:
				var at := _arc(from, hit, flown)
				var way := (_arc(from, hit, flown + 0.02) - at).normalized()
				var grown := minf(float(_it["age"]) / 0.2, 1.0)
				_flame(at, way, 42.0 * grown, 190.0 * minf(flown * 2.5, 1.0) + 20.0, 3, 1.0)
				_flame(at, way, 29.0 * grown, 110.0 * minf(flown * 2.5, 1.0) + 10.0, 7, 1.0)
			else:
				_burst(hit + Vector2(0, 6), 56.0, ease(minf(go / 0.12, 1.0), 0.4), power)
				_embers(hit, 80.0, go / 0.7, 60)
		"blaze":
			# Una llama corre por la mesa y al llegar levanta el muro.
			if go < 0.0: _flame(from.lerp(hit, flown), _heading(), 26.0, 150.0 * minf(flown * 2.0, 1.0) + 10.0, 3, 1.0)
			else:
				_burst(hit + Vector2(0, 6), 94.0, ease(minf(go / 0.2, 1.0), 0.4), power)
				_embers(hit, 110.0, go / 0.8, 60)
	if go >= 0.0 and go < 0.2: _blob(_shine, hit, Vector2(420, 260) * (0.6 + go * 3.0), Color(1, 0.9, 0.7, 1.0 - go / 0.2))


func _draw_burn_light() -> void:
	var here := minf(float(_it["age"]) / 0.12, 1.0) * (1.0 - smoothstep(0.0, 0.3, float(_it["go"])))
	_ring(_it["at"], 50.0, Color(FIRE, here), 1.6)
	_blob(_light, _spot(_it["at"]), Vector2(240, 160), Color(FIRE, 0.6 * here))
	var power := _glow(BLOW * 0.75)
	if power <= 0.0: return
	var spread := ease(minf(float(_it["go"]) / 0.5, 1.0), 0.4)
	_blob(_light, _hit_at(), Vector2(560, 360), Color(FIRE, 0.7 * power))
	_ring(Vector2(CENTER.x, 196.0 if int(_it["p"]) == 0 else 412.0), 60.0 + 110.0 * spread, Color(FIRE, 1.0 - spread), 2.2)


## La cifra de los LP, en lugar de la pequeña del original.
func _draw_amount(at: Vector2, size: int, color: Color) -> void:
	var go: float = _it["go"]
	if go < 0.0: return
	var pop := 1.0 + 0.5 * (1.0 - ease(minf(go / 0.16, 1.0), 0.4))
	_say(("%+d" % int(_it["amount"])).replace("-", "−"), at - Vector2(0, 14.0 * minf(go / BLOW, 1.0)), int(size * pop), Color(color, minf(go / 0.06, 1.0) * _fade(go, BLOW, 0.75)))


# --- curacion ----------------------------------------------------------------------------------

func _life_at() -> Vector2:
	var narrow: bool = life != null and life.compact
	return Art.LIFE_AT[int(_it.get("side", _it["p"]))] + Vector2(Art.LIFE_SIZE.x * (Art.COMPACT if narrow else 1.0), Art.LIFE_SIZE.y) / 2.0


func _draw_heal_light() -> void:
	var go: float = _it["go"]
	var here := minf(float(_it["age"]) / 0.12, 1.0) * (1.0 - smoothstep(0.1, 0.5, go))
	var at: Vector2 = _it["at"]
	_ring(at, 50.0, Color(LEAF, here), 1.6)
	_blob(_light, _spot(at), Vector2(260, 170), Color(LEAF, 0.5 * here))
	_column(at, 40.0, 190.0, LEAF, 1.1 * here)
	var head := _flown()
	var tail := clampf(head - 0.55, 0.0, 1.0) if go < 0.0 else clampf(0.45 + go / 0.3, 0.0, 1.0)
	for k in 3: _ribbon(_spot(at) - Vector2(0, 40), _life_at() + Vector2(60 - 30 * k, 0), Vector2(10 * k, -70 + 46 * k), [LEAF, SUN, LEAF][k], 0.85, tail, head)
	_blob(_light, _life_at(), Vector2(330, 130), Color(LEAF, 0.95 * _glow(BLOW)))


func _draw_heal_shine() -> void:
	var here := minf(float(_it["age"]) / 0.12, 1.0) * (1.0 - smoothstep(0.1, 0.5, float(_it["go"])))
	_motes(_it["at"], 60.0, 190.0, LEAF, 30, 0.95 * here, 5)
	_motes(_it["at"], 60.0, 190.0, SUN, 12, 0.9 * here, 8)
	var power := _glow(BLOW)
	if power <= 0.0: return
	_rng.seed = 4
	for i in 40:
		var life := fposmod(_rng.randf() + _time * _rng.randf_range(0.6, 1.2), 1.0)
		_spark(_life_at() + Vector2(_rng.randf_range(-110, 110), 26.0 - 80.0 * life), _rng.randf_range(5, 15), Color(LEAF if i % 3 else SUN, power * sin(life * PI)))


# --- cartas que tocan a otra -------------------------------------------------------------------

## Aro sobre la carta elegida, mientras el motor resuelve.
func _draw_mark() -> void:
	if not _it.has("to") or float(_it["go"]) >= 0.0: return
	var grown := ease(clampf(float(_it["aimed"]) / 0.2, 0.0, 1.0), 0.4)
	var tone := Color(_it["tone"], grown * (0.8 + 0.2 * sin(_time * 8.0)))
	_ring(_it["to"], 90.0 - 36.0 * grown, tone, 1.6)
	_blob(_light, _spot(_it["to"]), Vector2(230, 150), Color(tone, 0.4 * tone.a))


## Tres galones que suben por detras del monstruo.
func _draw_chevrons() -> void:
	var go: float = _it["go"]
	for k in 3:
		var age := go - k * 0.07
		if age <= 0.0: continue
		var at := _spot(_it["to"]) - Vector2(0, 50.0 + k * 24.0 + 26.0 * ease(minf(age / 0.35, 1.0), 0.4))
		var alpha := minf(age / 0.08, 1.0) * _fade(go, BOOST, 0.6) * (1.0 - k * 0.2)
		var wide := 34.0 - k * 4.0
		for layer: Array in [[13.0, Color(0.25, 0.02, 0.0, alpha)], [8.0, Color(RED, alpha)], [2.6, Color(1, 0.92, 0.7, alpha)]]:
			_face.draw_polyline(PackedVector2Array([at + Vector2(-wide, 15), at, at + Vector2(wide, 15)]), layer[1], layer[0], true)


## Muralla alrededor de la casilla: el fondo primero y el lienzo de delante, mas bajo y translucido.
func _draw_castle(front: bool) -> void:
	var go: float = _it["go"]
	var alpha := _fade(go, BOOST, 0.7)
	if alpha <= 0.0: return
	var rise := maxf(ease(minf(go / 0.22, 1.0), 0.35), 0.05)
	var to: Vector2 = _it["to"]
	var corners := [to + Vector2(-50, -42), to + Vector2(50, -42), to + Vector2(50, 42), to + Vector2(-50, 42)]
	for side: Array in ([[3, 2]] if front else [[0, 1], [3, 0], [1, 2]]):
		var a: Vector2 = corners[side[0]]
		var b: Vector2 = corners[side[1]]
		var tall := (24.0 if front else 70.0) * rise
		var solid := (0.62 if front else 0.9) * alpha
		var rows := 2 if front else 5
		for y in rows:
			var shift := 0.5 if y % 2 else 0.0
			for x in range(-1 if y % 2 else 0, 5):
				var from := clampf((x + shift) / 5.0, 0.0, 1.0)
				var until := clampf((x + 1 + shift) / 5.0, 0.0, 1.0)
				if until - from < 0.02: continue
				_rng.seed = y * 17 + x * 5 + int(side[0])
				var grain := _rng.randf_range(0.0, 0.16)
				_stone(a.lerp(b, from + 0.008), a.lerp(b, until - 0.008), tall * y / rows + 1.0, tall * (y + 1) / rows - 1.0,
					Color(0.62 + grain, 0.75 + grain, 0.95, solid), Color(0.25 + grain, 0.36 + grain, 0.62 + grain, solid))
		for x in 4: _stone(a.lerp(b, (x + 0.12) / 4.0), a.lerp(b, (x + 0.72) / 4.0), tall, tall + 13.0 * rise, Color(0.85, 0.93, 1, solid), Color(0.4, 0.52, 0.8, solid))
		_face.draw_line(_lift(a, tall), _lift(b, tall), Color(0.9, 0.97, 1.0, 0.9 * alpha), 1.6, true)


func _stone(a: Vector2, b: Vector2, low: float, high: float, light: Color, dark: Color) -> void:
	_blend(_face, [_lift(a, high), _lift(b, high), _lift(b, low), _lift(a, low)], [light, light, dark, dark])


## Stop Defense: el monstruo gira a ataque; si estaba boca abajo, se destapa a mitad del giro.
func _spin_pose(u: float) -> Dictionary:
	var base := PI if int(_it["cell"][0]) == 1 else 0.0
	return {"at": _it["to"], "h": 22.0 * sin(u * PI), "scale": 1.0 + 0.1 * sin(u * PI), "roll": base + PI / 2 * (1.0 - smoothstep(0.1, 0.9, u))}


func _draw_spin() -> void:
	var u: float = _it["u"]
	if u < 0.0 or u >= 1.0: return
	var hidden := not is_same(_it["back"], _it["front"])
	Paint.shade(_face, _quad({"at": _it["to"], "roll": _spin_pose(u)["roll"]}), Vector2(3, 6), 0.5)
	for k in range(5, -1, -1):
		var then := maxf(u - 0.05 * k, 0.0)
		var quad := _quad(_spin_pose(then))
		if hidden: quad = _squeezed(quad, maxf(absf(cos(smoothstep(0.2, 0.8, then) * PI)), 0.03))
		var texture: Texture2D = _it["front"] if then >= 0.5 else _it["back"]
		if k == 0: Paint.glow(_face, quad, SUN, 1.5)
		Paint.card(_face, quad, texture, Color.WHITE if k == 0 else Color(1.0, 0.85, 0.5, 0.22 - 0.035 * k))


## Dos flechas curvas que giran con el.
func _draw_spin_light() -> void:
	var u: float = _it["u"]
	if u < 0.0: return
	var alpha := minf(u / 0.15, 1.0) * _fade(maxf(float(_it["go"]), 0.0), 0.35)
	_ring(_it["at"], 50.0, Color(SUN, alpha), 1.5)
	_blob(_light, _spot(_it["to"]), Vector2(260, 170), Color(SUN, 0.55 * alpha))
	var tone := Color(SUN.lightened(0.2), alpha)
	for k in 2:
		var points := PackedVector2Array()
		for i in 25: points.append(_spot((_it["to"] as Vector2) + Vector2.from_angle(k * PI + 0.35 - PI * 0.75 * u - i / 24.0 * 2.2) * 62.0))
		_line(points, tone, 2.4)
		var way := (points[24] - points[21]).normalized()
		_blend(_light, [points[24] + way * 15.0, points[24] + way.orthogonal() * 10.0, points[24] - way.orthogonal() * 10.0], [tone, tone, tone])


func _zigzag(from: Vector2, to: Vector2) -> PackedVector2Array:
	var path := PackedVector2Array([from, to])
	for k in 4:
		var finer := PackedVector2Array()
		for i in path.size() - 1:
			var step := path[i + 1] - path[i]
			finer.append(path[i])
			finer.append(path[i].lerp(path[i + 1], _rng.randf_range(0.4, 0.6)) + step.orthogonal() * _rng.randf_range(-0.16, 0.16))
		finer.append(to)
		path = finer
	return path


## Luz de las dos cartas: de donde sale el efecto y a quien alcanza.
func _draw_breaker_light() -> void:
	var go: float = _it["go"]
	if go < 0.0: return
	var tone: Color = _it["tone"]
	var here := minf(go / 0.1, 1.0) * _fade(go, 1.3, 0.6)
	_ring(_it["at"], 50.0, Color(tone, here), 1.5)
	_blob(_light, _spot(_it["at"]), Vector2(220, 170), Color(tone, 0.5 * here))
	var there := smoothstep(0.25, 0.6, go) * _fade(go, BREAK, 0.7)
	_ring(_it["to"], 54.0 + (60.0 * smoothstep(SNAP, BREAK, go) if _it["kind"] == "untrap" else 0.0), Color(tone, there), 1.5)
	_blob(_light, _spot(_it["to"]), Vector2(290, 205), Color(tone, 0.75 * there))


func _draw_breaker_shine() -> void:
	var go: float = _it["go"]
	if go < 0.0: return
	var tone: Color = _it["tone"]
	_motes(_it["at"], 46.0, 90.0, tone, 20, 0.8 * _fade(go, 1.2, 0.5), 4)
	if _it["kind"] == "untrap":
		_motes(_it["to"], 52.0, 90.0, tone, 30, 0.9 * smoothstep(0.3, 0.6, go) * _fade(go, BREAK, 0.6), 8)
		var flash := 1.0 - clampf(absf(go - SNAP) / 0.16, 0.0, 1.0)
		_blob(_shine, _middle(_quad(_torn_pose(SNAP))), Vector2(260, 210), Color(tone.lightened(0.4), flash))
		return
	_motes(_it["to"], 50.0, 150.0, tone, 36, 0.9 * smoothstep(0.6, 1.0, go) * _fade(go, BREAK, 0.75), 8)
	# Las letras de la carta salen volando segun se borra.
	var quad := _quad(_wrapped_pose())
	var turned := 2 if quad[0].y > quad[3].y else 0
	_rng.seed = 12
	for i in 36:
		var row := i / 36.0
		var across := _rng.randf()
		var lean := _rng.randf_range(-0.7, 0.7)
		var age := (go - ERASE - row * (ERASED - ERASE) * 0.85) / 0.42
		if age <= 0.0 or age >= 1.0: continue
		var from := quad[turned].lerp(quad[turned + 1], across).lerp(quad[(turned + 3) % 4].lerp(quad[(turned + 2) % 4], across), row)
		var swing := Vector2(sin(age * 5.0 + i) * 26.0 * age, -105.0 * ease(age, 0.6))
		_glyph(_shine, from + swing, 8.5 - 3.5 * age, lean + age, i, Color(tone.lightened(0.5) if i % 3 else SUN, minf(age / 0.12, 1.0) * (1.0 - age)), 1.4)


func _glyph(canvas: CanvasItem, at: Vector2, size: float, turn: float, index: int, color: Color, width: float) -> void:
	if color.a <= 0.0: return
	for stroke: Array in GLYPHS[posmod(index, GLYPHS.size())]:
		var points := PackedVector2Array()
		for corner: Vector2 in stroke: points.append(at + corner.rotated(turn) * size)
		canvas.draw_polyline(points, Color(color, color.a * 0.25), width * 3.4, true)
		canvas.draw_polyline(points, color, width, true)


# --- De-Spell: una cinta escrita envuelve la carta y la borra ---

func _wrapped_pose() -> Dictionary:
	var pose := _marked_pose()
	var up := smoothstep(0.25, 0.65, float(_it["go"]))
	pose["h"] = 26.0 * up + 2.0 * up * sin(_time * 5.0)
	pose["scale"] = 1.0 + 0.15 * up
	return pose


func _draw_erased() -> void:
	var go: float = _it["go"]
	if go < 0.0: return
	var tone: Color = _it["tone"]
	var quad := _quad(_wrapped_pose())
	var mid := _middle(quad)
	var wrapped := smoothstep(0.4, 0.95, go)
	var erased := clampf((go - ERASE) / (ERASED - ERASE), 0.0, 1.0)
	var tall := absf(quad[0].y - quad[3].y) * 0.86
	var wide := absf(quad[0].x - quad[1].x) * 0.62
	# Vueltas alrededor de la carta: al borrarse se aflojan y se apagan.
	var coil := PackedVector2Array()
	var last := int(129 * wrapped)
	for i in last + 1:
		var f := i / 129.0
		var angle := f * 3.0 * TAU + 0.6 - 1.2 * erased
		coil.append(mid + Vector2(cos(angle) * wide * (1.0 + 0.7 * erased), tall * (0.5 - f) + sin(angle) * 12.0))
	var loose := 1.0 - smoothstep(0.0, 0.45, erased)
	# Y la cinta que llega ondeando desde la carta que la lanza.
	var head := smoothstep(0.0, 0.42, go)
	var tail := smoothstep(0.5, 0.95, go)
	if head - tail > 0.02:
		var from := _spot(_it["at"]) - Vector2(0, 10)
		var to := mid + Vector2(cos(0.6) * wide, tall * 0.5 + sin(0.6) * 12.0)
		var side := (to - from).normalized().orthogonal()
		var path := PackedVector2Array()
		var sizes := PackedFloat32Array()
		for i in 60:
			var f := lerpf(tail, head, i / 59.0)
			path.append(from.lerp(to, f) + side * sin(f * TAU * 1.35 + 0.4 - go * 5.0) * 46.0 * sin(f * PI) - Vector2(0, 50.0 * sin(f * PI)))
			# Ancha en el medio, en punta por delante hasta que alcanza la carta y por detras al irse.
			var tip := minf(minf((1.0 - i / 59.0) / 0.12 + wrapped * 6.0, 1.0), minf(i / 59.0 / 0.15, 1.0))
			sizes.append(1.0 + 9.0 * maxf(tip, 0.0) * (0.75 + 0.25 * cos(f * 14.0 - go * 6.0)))
		_band(path, sizes, 0, 1.0, tone)
	var loops := PackedFloat32Array()
	for i in coil.size(): loops.append(8.5 * minf((coil.size() - 1 - i) / 10.0 + 0.1, 1.0))
	_band(coil, loops, -1, loose, tone)
	Paint.shade(_face, _quad(_marked_pose()), Vector2(3, 6), 0.5 * (1.0 - erased))
	if erased < 1.0:
		if erased <= 0.0:
			Paint.glow(_face, quad, tone, 1.8 * wrapped)
			Paint.card(_face, quad, _it["front"], Color.WHITE.lerp(Color(0.72, 0.9, 1.0), wrapped))
		else: _draw_partial(quad, erased, tone)
	_band(coil, loops, 1, loose, tone)


## Banda de papiro luminoso con jeroglificos. `half`: 0 = entera y perpendicular a su recorrido;
## vertical, 1 = solo lo que va hacia la derecha (delante de la carta), -1 = lo de detras.
func _band(path: PackedVector2Array, sizes: PackedFloat32Array, half: int, alpha: float, tone: Color) -> void:
	if path.size() < 3 or alpha <= 0.0: return
	var behind := half < 0
	var dark := Color(0.02, 0.1, 0.18, 0.9 * alpha) if behind else Color(0.05, 0.24, 0.36, 0.9 * alpha)
	var mild := Color(0.04, 0.2, 0.3, 0.9 * alpha) if behind else Color(0.13, 0.5, 0.66, 0.92 * alpha)
	var rim := Color(GOLD.darkened(0.5) if behind else GOLD, alpha)
	var last := path.size() - 1
	var run := 0.0
	var count := 0
	for i in last:
		var way := (path[mini(i + 2, last)] - path[maxi(i - 1, 0)]).normalized()
		run += path[i].distance_to(path[i + 1])
		if half != 0 and signf(way.x) != half: continue
		var side := Vector2(0, 1) if half != 0 else way.orthogonal()
		var next := Vector2(0, 1) if half != 0 else (path[mini(i + 3, last)] - path[i]).normalized().orthogonal()
		var a := path[i]
		var b := path[i + 1]
		side *= sizes[i]
		next *= sizes[i + 1]
		_blend(_face, [a + side, b + next, b, a], [dark, dark, mild, mild])
		_blend(_face, [a, b, b - next, a - side], [mild, mild, dark, dark])
		for k: float in [-1.0, 1.0]:
			_face.draw_line(a + side * k, b + next * k, rim, 1.8, true)
			_face.draw_line(a + side * k * 0.8, b + next * k * 0.8, Color(tone, 0.6 * alpha), 0.8, true)
	if behind: return
	run = 0.0
	for i in range(1, last + 1):
		run += path[i].distance_to(path[i - 1])
		if run < 19.0: continue
		run = 0.0
		count += 1
		var way := (path[i] - path[i - 1]).normalized()
		if half != 0 and signf(way.x) != half: continue
		_glyph(_face, path[i], sizes[i] * 0.55, way.angle() if half == 0 else 0.0, count, Color(0.75, 0.97, 1.0, 0.95 * alpha), 1.3)


## La carta borrada hasta `cut` de su alto, desde arriba de la pantalla sea de quien sea.
func _draw_partial(quad: PackedVector2Array, cut: float, tone: Color) -> void:
	var upside := quad[0].y > quad[3].y
	var ice := Color(0.75, 0.95, 1.0)
	var corner := PackedVector2Array([quad[2], quad[3], quad[0], quad[1]]) if upside else quad
	_rng.seed = 6
	for i in 30:
		var a := i / 30.0
		var b := (i + 1) / 30.0
		var top := clampf(cut * 1.1 - 0.05 + sin(i * 0.9 + _time * 6.0) * 0.03 + _rng.randf_range(-0.05, 0.05), 0.0, 1.0)
		if top >= 0.995: continue
		var left := corner[0].lerp(corner[3], top).lerp(corner[1].lerp(corner[2], top), a)
		var right := corner[0].lerp(corner[3], top).lerp(corner[1].lerp(corner[2], top), b)
		var uv := PackedVector2Array([Vector2(a, top), Vector2(b, top), Vector2(b, 1), Vector2(a, 1)])
		if upside:
			for k in 4: uv[k] = Vector2.ONE - uv[k]
		_face.draw_primitive(PackedVector2Array([left, right, corner[3].lerp(corner[2], b), corner[3].lerp(corner[2], a)]),
			PackedColorArray([ice, ice, ice, ice]), uv, _it["front"])
		_face.draw_line(left, right, tone.lightened(0.5), 2.6, true)


# --- Remove Trap: una cadena con garfio arranca la trampa ---

## Levantada por el garfio y, desde TEAR, arrastrada hacia la carta que la lanza.
func _torn_pose(go: float) -> Dictionary:
	var pose := _marked_pose()
	var up := smoothstep(0.45, 0.7, go)
	var torn := clampf((go - TEAR) / (SNAP - TEAR), 0.0, 1.0)
	torn *= torn
	pose["at"] = (pose["at"] as Vector2).lerp(_it["at"], 0.42 * torn)
	pose["h"] = 20.0 * up + 42.0 * torn
	pose["pitch"] = 0.75 * up - 0.25 * torn
	pose["roll"] = float(pose["roll"]) + 0.12 * up + 0.4 * torn
	pose["scale"] = 1.0 + 0.1 * up + 0.1 * torn
	return pose


## Borde de la trampa en el que se clava el garfio: el mas cercano a quien tira.
func _grip(quad: PackedVector2Array, flat: PackedVector2Array) -> Vector2:
	var from := _spot(_it["at"])
	var near := 0 if ((flat[0] + flat[1]) / 2.0).distance_to(from) < ((flat[2] + flat[3]) / 2.0).distance_to(from) else 2
	return ((quad[near] + quad[near + 1]) / 2.0).lerp(_middle(quad), 0.16)


## Recorrido de la cadena: de latigo, por encima de la trampa, a tirante.
func _chain_path(go: float, grip: Vector2) -> PackedVector2Array:
	var from := _spot(_it["at"]) - Vector2(0, 8)
	var to := _spot(_it["to"])
	var way := (to - from).normalized()
	var side := way.orthogonal()
	if absf(way.x) > absf(way.y) and side.y > 0.0: side = -side
	var taut := smoothstep(TAUT, TAUT + 0.14, go)
	var sag := 0.12 * (1.0 - smoothstep(TAUT, 0.7, go)) + 0.03 * sin(go * 60.0) * (1.0 - smoothstep(0.55, 0.85, go))
	var points := [from, from + side * 150.0 + way * 60.0, to + side * 120.0 + way * 130.0, to + side * 22.0 + way * 64.0]
	var length := from.distance_to(grip)
	var tight := [from, from.lerp(grip, 0.33) + side * length * sag, from.lerp(grip, 0.66) + side * length * sag, grip]
	for k in 4: points[k] = (points[k] as Vector2).lerp(tight[k], taut)
	var head := ease(clampf(go / TAUT, 0.0, 1.0), 0.65)
	if go > SNAP: head = 1.0 - smoothstep(SNAP, SNAP + 0.3, go)
	var path := PackedVector2Array()
	for i in 200: path.append((points[0] as Vector2).bezier_interpolate(points[1], points[2], points[3], head * i / 199.0))
	return path


func _draw_torn() -> void:
	var go: float = _it["go"]
	if go < 0.0: return
	var tone: Color = _it["tone"]
	var flat := _quad(_marked_pose())
	var pose := _torn_pose(minf(go, SNAP))
	var quad := _quad(pose)
	var mid := _middle(quad)
	var up := smoothstep(0.45, 0.7, go)
	if go < SNAP:
		if up > 0.0: Paint.shade(_face, flat, Vector2(3, 6), 0.55 * up)
		var torn := smoothstep(TEAR, SNAP, go)
		for k in 3:
			if torn > 0.0: Paint.card(_face, _quad(_torn_pose(maxf(go - 0.05 * (3 - k), TEAR))), _it["front"], Color(1.0, 0.6, 0.85, (0.12 + 0.07 * k) * torn))
		# Aguanta un momento antes de soltarse.
		for i in 4: quad[i] += Vector2(sin(_time * 90.0 + i), cos(_time * 83.0 + i * 2)) * 1.6 * up * (1.0 - torn)
		Paint.glow(_face, quad, tone, 1.8 * up + 0.4 * torn)
		Paint.card(_face, quad, _it["front"], Color.WHITE.lerp(Color(1.0, 0.9, 0.96), torn))
		if torn > 0.0:
			_rng.seed = _it["seed"]
			for i in 9:
				var crack := _zigzag(mid, quad[i % 4].lerp(quad[(i + 1) % 4], _rng.randf()))
				crack = crack.slice(0, maxi(int(crack.size() * torn), 2))
				_face.draw_polyline(crack, Color(0.1, 0.0, 0.05, 0.9), 3.0, true)
				_face.draw_polyline(crack, tone.lightened(0.7), 1.5, true)
	elif attack == null or _visual.attack_style != "modern":
		# Sin ataque moderno no hay cristales: la carta se deshace en luz.
		Paint.card(_face, quad, _it["front"], Color(tone.lightened(0.6), _fade(go - SNAP, 0.3)))
	var path := _chain_path(go, _grip(quad, flat))
	var run := 0.0
	var count := 0
	for i in range(1, path.size()):
		run += path[i].distance_to(path[i - 1])
		if run < 11.6: continue
		run = 0.0
		count += 1
		_draw_link(path[i], (path[i] - path[i - 1]).normalized(), 8.0, count % 2 == 0, 1.0)
	if path[0].distance_to(path[-1]) > 12.0: _draw_hook(path[-1], (path[-1] - path[-4]).normalized(), 11.0)
	# Al romperse, los eslabones mas cercanos saltan.
	var gone := (go - SNAP) / (BREAK - SNAP)
	if gone <= 0.0 or gone >= 1.0: return
	_rng.seed = 5
	for i in 14:
		var ray := Vector2.from_angle(_rng.randf() * TAU)
		var spot := mid + ray * Vector2(1.2, 0.8) * (10.0 + _rng.randf_range(40, 120) * ease(gone, 0.4)) + Vector2(0, 80.0 * gone * gone)
		_draw_link(spot, ray.rotated(_rng.randf_range(-5.0, 5.0) * gone), 6.5, i % 2 == 0, 1.0 - gone)


## Eslabon de frente o de canto (`flat`).
func _draw_link(at: Vector2, way: Vector2, size: float, flat: bool, alpha: float) -> void:
	var side := way.orthogonal() * (0.22 if flat else 0.62) * size
	var link := PackedVector2Array()
	for n in 15: link.append(at + way * cos(n * TAU / 14) * size + side * sin(n * TAU / 14))
	_blob(_face, at, Vector2(size, size) * 5.0, Color(1.0, 0.4, 0.72, 0.3 * alpha))
	_face.draw_polyline(link, Color(0.14, 0.0, 0.07, alpha), size * 0.62, true)
	_face.draw_polyline(link, Color(0.9, 0.3, 0.6, alpha), size * 0.38, true)
	_face.draw_polyline(link.slice(6, 12), Color(1.0, 0.9, 0.97, alpha), size * 0.14, true)


func _draw_hook(at: Vector2, way: Vector2, size: float) -> void:
	var side := way.orthogonal()
	var line := PackedVector2Array([at - way * size * 1.2])
	for i in 15:
		var angle := -PI / 2 + i / 14.0 * PI * 1.35
		line.append(at + way * (size * 0.5 + cos(angle) * size) + side * sin(angle) * size)
	_face.draw_polyline(line, Color(0.14, 0.0, 0.07), 8.0, true)
	_face.draw_polyline(line, Color(1.0, 0.55, 0.78), 5.0, true)
	_face.draw_polyline(line, Color(1.0, 0.95, 1.0), 1.6, true)
	var tip := (line[-1] - line[-2]).normalized()
	_face.draw_colored_polygon(PackedVector2Array([line[-1] + tip * 10.0, line[-1] + tip.orthogonal() * 6.0, line[-1] - tip.orthogonal() * 6.0]), Color(1.0, 0.8, 0.9))


# --- dibujo ------------------------------------------------------------------------------------

## Cuanto oscurece la mesa el efecto en curso.
func _dark() -> float:
	if _it.is_empty(): return 0.0
	var go := maxf(float(_it["go"]), 0.0)
	var u := maxf(float(_it["u"]), 0.0)
	var start := minf(float(_it["age"]) / 0.15, 1.0)
	match str(_it["kind"]):
		"equip": return 0.26 * minf(u / 0.2, 1.0) * _fade(go, BOOST, 0.4)
		"field": return 0.2 * minf(u / 0.1, 1.0) * (1.0 - smoothstep(0.6, 1.0, u))
		"sparks", "meteor", "blaze": return 0.4 * start * _fade(go, BLOW, 0.4)
		"heal": return 0.3 * start * _fade(go, BLOW, 0.4)
		"rein", "wall": return 0.34 * _glow(BOOST)
		"stop": return 0.34 * minf(u / 0.2, 1.0) * _fade(go, 0.35)
		"despell", "untrap": return 0.36 * _glow(BREAK)
	return 0.0


func _draw() -> void:
	var dark := _dark()
	if dark > 0.0: draw_rect(Rect2(DuelGeometry.FIELD_X, 0, 570, 600), Color(0.0, 0.0, 0.05, dark))


func _draw_light() -> void:
	match str(_it.get("kind", "")):
		"equip": _draw_equip_light()
		"field": _draw_field_light()
		"sparks", "meteor", "blaze": _draw_burn_light()
		"heal": _draw_heal_light()
		"rein", "wall":
			_draw_mark()
			_draw_boost_light(260.0 if _it["kind"] == "rein" else 110.0)
		"stop":
			if float(_it["u"]) < 0.0: _draw_mark()
			_draw_spin_light()
		"despell", "untrap":
			_draw_mark()
			_draw_breaker_light()


func _draw_face() -> void:
	var go: float = _it.get("go", -1.0)
	match str(_it.get("kind", "")):
		"equip": _draw_equip()
		"field": _draw_field()
		"sparks", "meteor", "blaze": _draw_amount(_hit_at() - Vector2(0, 46), 38, Color(1.0, 0.86, 0.5))
		"heal": _draw_amount(_life_at() + (Vector2(0, -40) if int(_it["p"]) == 0 else Vector2(165, 18)), 30, Color(0.65, 1.0, 0.65))
		"rein":
			if go < 0.0: return
			_draw_chevrons()
			_draw_held(16.0, 0.55)
			_draw_gain()
		"wall":
			if go < 0.0: return
			_draw_castle(false)
			_draw_held(5.0, 0.55)
			_draw_castle(true)
			_draw_gain()
		"stop": _draw_spin()
		"despell": _draw_erased()
		"untrap": _draw_torn()


func _draw_shine() -> void:
	if _it.is_empty(): return
	var tone: Color = _it["tone"]
	var go: float = _it["go"]
	var u: float = _it["u"]
	match str(_it["kind"]):
		"equip":
			if u >= 0.0: _motes(_it["at"], 60.0, 130.0, tone, 22, 0.9 * (1.0 - smoothstep(0.4, 0.7, u)), 5)
			if go >= 0.0: _motes(_it["to"], 60.0, 130.0, tone, 40, 0.9 * _glow(BOOST), 6)
		"field": _draw_field_shine()
		"sparks", "meteor", "blaze": _draw_burn()
		"heal": _draw_heal_shine()
		"rein":
			if go >= 0.0: _motes(_it["to"], 56.0, 200.0, tone.lightened(0.15), 40, _glow(BOOST), 5)
		"wall":
			if go >= 0.0: _motes(_it["to"], 80.0, 100.0, tone.lightened(0.2), 34, 0.9 * _glow(BOOST), 5)
		"stop":
			if u >= 0.0: _motes(_it["to"], 80.0, 60.0, SUN, 30, 0.9 * _fade(maxf(go, 0.0), 0.35), 5)
		"despell", "untrap": _draw_breaker_shine()
