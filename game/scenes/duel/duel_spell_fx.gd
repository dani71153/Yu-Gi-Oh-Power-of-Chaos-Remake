extends "res://scenes/duel/duel_fx_layer.gd"
## Activacion moderna de magias y trampas (LauncherSettings.spell_style; no existe en el original;
## Yugi y Kaiba): la magia se levanta sobre un circulo de jeroglificos y la trampa salta rompiendo su
## sello. Algunas cartas tienen ademas su propio efecto (SIGNATURES).
##
## La presentacion avisa con on_spell al activarse (aqui se decide cuantos tics dura) y con
## on_spell_break cada vez que el motor destruye una carta: el efecto nunca adivina quien cae.

const TEAL := Color(0.08, 0.9, 0.72)
const PINK := Color(1.0, 0.16, 0.6)
const ICE := Color(0.4, 0.8, 1.0)
const VIOLET := Color(0.65, 0.25, 1.0)
const Hole := preload("res://scenes/duel/duel_spell_hole.gdshader")
const Stars := preload("res://scenes/duel/duel_spell_stars.gd")
const Families := preload("res://scenes/duel/duel_spell_families.gd")
const Tricks := preload("res://scenes/duel/duel_spell_tricks.gd")
const Monsters := preload("res://scenes/duel/duel_monster_flips.gd")

## Cartas con efecto propio, por id interno; las demas con dibujo estan en Families.CARDS y
## Tricks.TRICKS.
const SIGNATURES := {335: "hole", 1002: "pit", 1056: "mirror",
	336: "raigeki", 1008: "reborn", 347: "swords", 1027: "heart", 1010: "pot"}   # duel_spell_stars.gd
const FULL := 30            # tics de la activacion entera y de la corta; la original son 17
const SHORT := 12
const AGAIN := 1            # carta que ya se activo y sigue en la mesa: solo brilla
const FADE := 0.4           # lo que tarda en apagarse el circulo
const GLOW := 0.6
const EXPIRES := 0.5        # un efecto que el motor no uso, desde que la carta deja la mesa
const LONGEST := 12.0
## Agujero Oscuro
const CENTER := Vector2(525, 300)
const HOLE_OPEN := 0.6
const HOLE_IDLE := 0.45
const SWALLOW := 0.85
## Trap Hole
const PIT := 1.15
## Fuerza de Espejo
const WALL_RISE := 0.35
const WALL_IDLE := 0.55
const BEAM := 0.5
const PANELS := 8

var style := "auto"                # "auto", "full" o "short"
var attack: Node2D                 # duel_attack_fx.gd: rompe los monstruos de Fuerza de Espejo

var stars: Node2D                  # los efectos de las cinco magias grandes
var families: Node2D               # equipos, campos, daño, curacion y las de un solo objetivo
var tricks: Node2D                 # las nueve cartas con caracter propio
var monsters: Node2D               # monstruos con efecto y la victoria de Exodia
var _under: Node2D                 # el remolino, bajo todo lo demas
var _time := 0.0
var _act := {}                     # activacion en curso: p, z, at, object, texture, trap, full, tag, u, age, held
var _glows: Array = []             # {p, z, tone, age}
var _effect := {}                  # efecto a la espera de sus victimas: kind, p, z, object, speed, age, idle, begun
var _hole := {}                    # open, age, idle, speed, closing
var _falling: Array = []           # cartas tragadas: {pose, texture, age, turn, speed}
var _pits: Array = []              # {at, pose, texture, age, speed, seed}
var _wall := {}                    # p, open, age, idle, speed, closing, ghost, column
var _beams: Array = []             # {to, age}
var _seen := {}                    # cartas ya vistas en este duelo, por id
var _used: Array = []              # objetos de la mesa que ya se activaron


func _init() -> void:
	super()
	name = "SpellFx"
	_under = Node2D.new()
	_under.material = ShaderMaterial.new()
	_under.material.shader = Hole
	_under.draw.connect(_draw_under)
	add_child(_under)
	move_child(_under, 0)
	stars = _star_layer()
	add_child(stars)
	families = _family_layer()
	add_child(families)
	tricks = _trick_layer()
	add_child(tricks)
	monsters = _monster_layer()
	add_child(monsters)


## Capas de las cinco magias grandes, de las familias, de las nueve sueltas y de los monstruos; Kaiba pone las suyas.
func _star_layer() -> Node2D:
	return Stars.new()


func _family_layer() -> Node2D:
	return Families.new()


func _trick_layer() -> Node2D:
	return Tricks.new()


func _monster_layer() -> Node2D:
	return Monsters.new()


func setup(visual: Node2D) -> void:
	_visual = visual
	_visual.on_spell = _activate
	_visual.on_spell_break = _take_down
	_visual.on_spell_flight = _notice
	_visual.on_monster_effect = _call_monster
	for layer: Node2D in [stars, families, tricks, monsters]: layer.tempo = tempo
	stars._visual = visual
	families._visual = visual
	families.attack = attack
	tricks._visual = visual
	tricks.attack = attack
	monsters._visual = visual
	monsters.attack = attack
	reset()


func reset() -> void:
	_release()
	if _visual != null: _forget(false)
	stars.reset()
	families.reset()
	tricks.reset()
	monsters.reset()
	_glows.clear()
	_effect = {}
	_hole = {}
	_falling.clear()
	_pits.clear()
	_wall = {}
	_beams.clear()
	_seen.clear()
	_used.clear()
	_refresh()


## Una maquina espera al motor y este solo cuenta tics (Kaiba: duel_spell_kaiba.gd).
func idles() -> bool:
	return false


func busy() -> bool:
	return not (_act.is_empty() and _glows.is_empty() and _hole.is_empty() and _falling.is_empty() and _pits.is_empty() and _wall.is_empty() and _beams.is_empty())


func _refresh() -> void:
	super()
	_under.queue_redraw()


## Un clic acaba la activacion que se esta viendo.
func skip() -> bool:
	if not ["spell_tag", "star_tag", "family_tag", "fan_tag"].any(func(tag: String) -> bool: return _visual.active.has(tag)): return false
	if _visual.frame >= int(_visual.active["frames"]) - 1: return false
	_visual.active["frames"] = _visual.frame + 1
	stars.hurry()
	families.hurry()
	tricks.hurry()
	monsters.hurry()
	return true


# --- avisos de la presentacion -----------------------------------------------------------------

## Un vuelo, un cambio de campo o unos LP: los dibuja el efecto al que pertenezcan.
func _notice(event: Dictionary) -> int:
	var ticks: int = stars.notice(event)
	if ticks <= 0: ticks = families.notice(event)
	if ticks <= 0: ticks = tricks.notice(event)
	return ticks if ticks > 0 else monsters.notice(event)


## Un monstruo usa su efecto. Devuelve los tics que debe durar; 0 = animacion original.
func _call_monster(event: Dictionary) -> int:
	var exodia: bool = event["mode"] == "exodia"
	var card: int = Monsters.HEAD if exodia else int(event.get("card", -1))
	if not exodia and monsters.monster_of(card) == "": return 0
	var full := style == "full" or (style == "auto" and not _seen.has(card))
	_seen[card] = true
	return monsters.unseal(event, full) if exodia else monsters.call_up(event, full)


## Se activa la carta de la casilla `z`. Devuelve los tics que debe durar; 0 = animacion original.
func _activate(event: Dictionary, z: int, trap: bool) -> int:
	var p := int(event.get("p", 0)) & 1
	var object: Dictionary = _visual.table.field[p][z]
	var card := int(event.get("card", -1))
	if object.is_empty() or int(object.get("card", -1)) != card: return 0
	var again := _used.any(func(other: Dictionary) -> bool: return is_same(other, object))
	if again and style != "full":
		_glows.append({"p": p, "z": z, "tone": _accent(trap), "age": 0.0})
		return AGAIN
	if not again: _used.append(object)
	var known := _seen.has(card)
	_seen[card] = true
	var family := Families.kind_of(card) + Tricks.trick_of(card)
	var full := style == "full" or (style == "auto" and not known and not Families.brief(family))
	var tag := {}
	event["spell_tag"] = tag
	_release()
	_act = {"p": p, "z": z, "at": DuelGeometry.zone(p, z), "object": object, "texture": CardDB.card_texture(card), "trap": trap,
		"full": full, "tag": tag, "u": -1.0, "age": 0.0, "held": false, "span": float(_paced(_span_of(full)))}
	_effect = {}
	if SIGNATURES.has(card) or family != "":
		_effect = {"kind": SIGNATURES.get(card, family), "card": card, "p": p, "z": z, "object": object, "age": 0.0, "idle": 0.0, "begun": false, "speed": 1.0 if style == "full" or (style == "auto" and not known) else 2.0}
	var extra := int(Stars.LEAD.get(_effect.get("kind", ""), 0)) if not _effect.is_empty() else 0
	if _effect.get("kind", "") == "heart" and float(_effect["speed"]) > 1.0: extra = 0   # sin ilustracion
	return int(_act["span"]) + (_paced(extra, _effect["speed"]) if extra > 0 else 0)


## Tics de la activacion. Kaiba (duel_spell_kaiba.gd) cambia estos tres y los _draw_act_*.
func _span_of(full: bool) -> int:
	return FULL if full else SHORT


## Momento de la activacion en que arranca el efecto propio de la carta.
func _cue() -> float:
	return 0.6


func _accent(trap: bool) -> Color:
	return PINK if trap else TEAL


## El motor destruye una carta. 0 = no es cosa de esta capa, 1 = rota, 2 = tragada (sin cristales).
func _take_down(p: int, z: int) -> int:
	if families.take_down(p, z): return 2
	var fallen: int = tricks.fell(p, z)
	if fallen <= 0: fallen = monsters.fell(p, z)
	if fallen > 0: return fallen
	if _effect.is_empty() or z > 4: return 0
	var object: Dictionary = _visual.table.field[p][z]
	if object.is_empty() or int(object.get("card", -1)) < 0: return 0
	var texture := _card_texture(int(object["card"]), bool(object.get("face", true)))
	match str(_effect["kind"]):
		"raigeki":
			if p == int(_effect["p"]): return 0
			# Con el primero caen todos: los demas los retira el motor despues, ya rotos.
			if _visual._taken_at(p, z): return 1
			if attack == null or _visual.attack_style != "modern":
				stars.strike(p, z)
				return 0
			for other in 5:
				var victim: Dictionary = _visual.table.field[p][other]
				if int(victim.get("card", -1)) < 0 or _visual._taken_at(p, other): continue
				stars.strike(p, other)
				attack.break_card(p, other, Vector2(0, 1 if p == 0 else -1))
				_spend(p, other, victim)
			return 1
		"hole":
			if _hole.is_empty(): _open_hole()
			_hole["idle"] = 0.0
			_falling.append({"pose": _rest(p, z, object), "texture": texture, "age": 0.0, "turn": 3.1 + 0.15 * z, "speed": _effect["speed"]})
			Audio.play_sfx(_visual.game + "/voice/internal/attack.wav")
		"pit":
			if p == int(_effect["p"]): return 0
			_pits.append({"at": DuelGeometry.zone(p, z), "pose": _rest(p, z, object), "texture": texture, "age": 0.0, "speed": _effect["speed"], "seed": randi(),
				"card": int(object["card"]), "from": [int(_effect["p"]), int(_effect["z"])]})
			_effect = {}
			Audio.play_sfx(_visual.game + "/voice/internal/card_attacked_brake.wav")
		"mirror":
			if p == int(_effect["p"]): return 0
			if _wall.is_empty(): _open_wall()
			_wall["idle"] = 0.0
			_beams.append({"to": DuelGeometry.zone(p, z), "age": 0.0})
			return 1 if attack != null and attack.break_card(p, z, Vector2(0, 1 if p == 0 else -1)) else 0
		_: return 0
	_spend(p, z, object)
	_visual.table.revision += 1
	return 2


func _rest(p: int, z: int, object: Dictionary) -> Dictionary:
	return {"at": DuelGeometry.zone(p, z), "roll": (PI if p == 1 else 0.0) + (PI / 2 if bool(object.get("defense", false)) else 0.0)}


func _open_hole() -> void:
	_hole = {"open": 0.0, "age": 0.0, "idle": 0.0, "speed": _effect["speed"], "closing": false}


func _open_wall() -> void:
	var battle: Dictionary = _visual._battle
	var ghost: Texture2D = null
	var column := CENTER.x
	var foe := 1 - int(_effect["p"])
	if int(battle["state"]) >= 3 and int(battle["p"]) == foe and int(battle["zone"]) in range(5):
		column = DuelGeometry.zone(foe, int(battle["zone"])).x
		var object: Dictionary = _visual.table.field[foe][int(battle["zone"])]
		if int(object.get("card", -1)) >= 0: ghost = CardDB.card_texture(int(object["card"]))
	_wall = {"p": int(_effect["p"]), "open": 0.0, "age": 0.0, "idle": 0.0, "speed": _effect["speed"], "closing": false, "ghost": ghost, "column": column}


## El motor aun no ha terminado con la carta: sigue en su casilla.
func _resolving() -> bool:
	if _effect.is_empty() or float(_effect["age"]) > LONGEST: return false
	var object: Dictionary = _effect["object"]
	return is_same(_visual.table.field[_effect["p"]][_effect["z"]], object) and not object.has("moving")


## La carta vuelve a dibujarse en su casilla.
func _release() -> void:
	if _act.get("held", false): _visual.put_down(_act["object"])
	_act = {}


# --- tiempo ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _visual == null: return
	var real := NativeClock.ticks(delta) / NativeClock.HZ
	delta = real * tempo
	_time += delta
	if not _act.is_empty(): _advance(delta)
	if not _effect.is_empty():
		_effect["age"] += real
		if not _resolving():
			_effect["idle"] += real
			if _effect["idle"] > EXPIRES:
				if _effect["kind"] == "raigeki": _forget(false)
				_effect = {}
	_grow(_glows, delta / GLOW)
	_grow(_falling, delta / SWALLOW)
	_grow(_pits, delta / PIT)
	_grow(_beams, delta / BEAM)
	if not _hole.is_empty(): _hole = _stay(_hole, delta, HOLE_OPEN, HOLE_IDLE, _falling.is_empty() and not _resolving())
	if not _wall.is_empty(): _wall = _stay(_wall, delta, WALL_RISE, WALL_IDLE, _beams.is_empty() and not _resolving())
	if not _spent.is_empty(): _forget(true)
	if busy() or _drawn: _refresh()


static func _grow(list: Array, step: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		list[i]["age"] += step * float(list[i].get("speed", 1.0))
		if list[i]["age"] > 1.0: list.remove_at(i)


func _advance(delta: float) -> void:
	var active: Dictionary = _visual.active
	if is_same(active.get("spell_tag"), _act["tag"]) and _tick() < float(_act["span"]):
		if not _act["held"]:
			_act["held"] = true
			_visual.offered.append(_act["object"])
			_visual.table.revision += 1
		_act["u"] = clampf(_tick() / float(_act["span"]), 0.0, 1.0)
		if float(_act["u"]) > _cue(): _begin_effect()
	elif float(_act["u"]) >= 0.0:
		# Termino el tramo: la carta ya esta en su casilla y el circulo se apaga.
		if _act["held"]:
			_act["held"] = false
			_visual.put_down(_act["object"])
			_begin_effect()
		_act["u"] = 1.0
		_act["age"] += delta
		if _act["age"] > FADE: _act = {}


func _begin_effect() -> void:
	if _effect.is_empty() or _effect["begun"]: return
	_effect["begun"] = true
	match str(_effect["kind"]):
		"hole": _open_hole()
		"mirror": _open_wall()
		"raigeki", "reborn", "swords", "heart", "pot": stars.begin(_effect["kind"], _effect["p"], _effect["z"], _effect["object"], _effect["speed"])
		_ when Families.CARDS.has(_effect["card"]): families.begin(_effect["card"], _effect["p"], _effect["z"], _effect["object"], _effect["speed"], (1.0 - float(_act["u"])) * float(_act["span"]))
		_ when Tricks.TRICKS.has(_effect["card"]):
			if _effect["kind"] == "anti": stars.reset()   # la tormenta del rival pasa a la trampa
			tricks.begin(_effect["card"], _effect["p"], _effect["z"], _effect["object"], _effect["speed"], 0.0)


## Abre, espera mientras haya victimas y se cierra. Devuelve {} al terminar.
static func _stay(it: Dictionary, delta: float, opening: float, patience: float, free: bool) -> Dictionary:
	delta *= float(it["speed"])
	it["age"] += delta
	if free: it["idle"] += delta
	it["closing"] = float(it["idle"]) > patience
	if it["closing"]:
		it["open"] -= delta / 0.35
		return {} if float(it["open"]) <= 0.0 else it
	it["open"] = minf(float(it["open"]) + delta / opening, 1.0)
	return it


# --- dibujo: piezas ----------------------------------------------------------------------------

static func _spot(at: Vector2) -> Vector2:
	return DuelCamera.project(at)


func _neon(canvas: CanvasItem, points: PackedVector2Array, color: Color, width: float) -> void:
	canvas.draw_polyline(points, Color(color, color.a * 0.1), width * 9.0, true)
	canvas.draw_polyline(points, Color(color, color.a * 0.22), width * 4.0, true)
	canvas.draw_polyline(points, color, width, true)


## Poligono o estrella tumbada en la mesa.
func _ring(canvas: CanvasItem, at: Vector2, radius: float, color: Color, width: float, sides := 64, turn := 0.0, jump := 1) -> void:
	var points := PackedVector2Array()
	for i in sides + 1: points.append(_spot(at + Vector2.from_angle(turn + i * jump * TAU / sides) * radius))
	_neon(canvas, points, color, width)


func _glyphs(at: Vector2, radius: float, size: float, color: Color, turn: float) -> void:
	for i in 14:
		for line: Array in GLYPHS[i % GLYPHS.size()]:
			var points := PackedVector2Array()
			for p: Vector2 in line: points.append(_spot(at + (Vector2(0, -radius) + p * size).rotated(turn + i * TAU / 14)))
			_light.draw_polyline(points, Color(color, color.a * 0.25), 4.5, true)
			_light.draw_polyline(points, color, 1.4, true)


## Columna de luz que sube de un circulo de la mesa.
func _column(at: Vector2, radius: float, tall: float, color: Color, power: float) -> void:
	var foot := _spot(at)
	var wide := (_spot(at + Vector2(radius, 0)) - foot).length()
	var deep := (_spot(at + Vector2(0, radius)) - foot).length()
	var up := Vector2(0, -tall)
	var clear := Color(color, 0)
	for i in 30:
		var a := -1.0 + i / 15.0
		var b := a + 1.0 / 15.0
		var from := foot + Vector2(a * wide, sqrt(maxf(1.0 - a * a, 0.0)) * deep)
		var to := foot + Vector2(b * wide, sqrt(maxf(1.0 - b * b, 0.0)) * deep)
		var tone := Color(color, 0.5 * power * (0.35 + 0.65 * pow(absf(a), 3.0)))
		_blend(_light, [from, to, to + up, from + up], [tone, tone, clear, clear])
	_rng.seed = 8
	for i in 16:
		var a := _rng.randf_range(-0.95, 0.95)
		var height := tall * _rng.randf_range(0.5, 1.25)
		var width := _rng.randf_range(0.8, 3.0)
		var from := foot + Vector2(a * wide, sqrt(1.0 - a * a) * deep * _rng.randf_range(-1, 1))
		var tone := Color(color.lightened(0.6), minf(0.6 * power, 1.0))
		_blend(_light, [from - Vector2(width, 0), from + Vector2(width, 0), from - Vector2(0, height)], [tone, tone, clear])


## Motas que suben sin parar.
func _motes(at: Vector2, radius: float, tall: float, color: Color, count: int, power: float, seed_at: int) -> void:
	_rng.seed = seed_at
	for i in count:
		var spot := _spot(at + Vector2.from_angle(_rng.randf() * TAU) * radius * sqrt(_rng.randf()))
		var life := fposmod(_rng.randf() + _time * _rng.randf_range(0.7, 1.5), 1.0)
		_spark(spot - Vector2(0, tall * life), _rng.randf_range(5, 17), Color(color, power * sin(life * PI)))


# --- dibujo: activacion ------------------------------------------------------------------------

## Postura de la carta: se levanta, aguanta y vuelve a su casilla. La trampa salta de golpe.
func _lifted() -> PackedVector2Array:
	var u: float = _act["u"]
	var up := 0.0
	var sway := 0.0
	if _act["trap"]:
		up = ease(minf(u / 0.16, 1.0), 0.3) * (1.0 + 0.16 * sin(clampf((u - 0.1) / 0.3, 0.0, 1.0) * PI)) * (1.0 - smoothstep(0.76, 1.0, u))
		sway = 0.1 * sin(clampf(u / 0.45, 0.0, 1.0) * TAU) * (1.0 - u)
	else: up = smoothstep(0.0, 0.32, u) * (1.0 - smoothstep(0.78, 1.0, u))
	if not _act["full"]: up *= 0.55
	var rest := _rest(_act["p"], _act["z"], {})
	return _quad({"at": rest["at"], "h": 58.0 * up, "pitch": up, "scale": 1.0 + 0.32 * up, "roll": float(rest["roll"]) + sway})


func _power() -> float:
	if _act.is_empty() or float(_act["u"]) < 0.0: return 0.0
	return minf(float(_act["u"]) / 0.12, 1.0) * _fade(_act["age"], FADE)


func _draw_magic(power: float) -> void:
	var at: Vector2 = _act["at"]
	var u: float = _act["u"]
	var full: bool = _act["full"]
	var radius := (78.0 if full else 58.0) * ease(minf(u / 0.45, 1.0), 0.35) * (1.0 + 0.25 * float(_act["age"]) / FADE)
	var tone := Color(TEAL, power)
	_blob(_light, _spot(at), Vector2(330, 210), Color(TEAL, 0.55 * power))
	_ring(_light, at, radius, tone, 1.8)
	_ring(_light, at, radius * 0.76, tone, 1.3)
	_ring(_light, at, radius * 0.74, Color(TEAL.lightened(0.3), 0.75 * power), 1.1, 8, _time * 1.2, 3)
	if not full: return
	_ring(_light, at, radius * 0.32, tone, 1.1)
	_glyphs(at, radius * 0.88, 6.6, Color(TEAL.lightened(0.55), power), _time * 0.7)
	if u > 0.35: _column(at, radius * 0.72, 330.0 * minf((u - 0.35) / 0.25, 1.0), TEAL, 1.5 * power)


## El sello hexagonal se parte en seis y sus trozos salen despedidos: la trampa ha saltado.
func _draw_trap(power: float) -> void:
	var at: Vector2 = _act["at"]
	var u: float = _act["u"]
	var full: bool = _act["full"]
	var size := 66.0 if full else 50.0
	var burst := ease(clampf((u - 0.1) / 0.75, 0.0, 1.0), 0.35)
	_blob(_light, _spot(at), Vector2(330, 210), Color(PINK, 0.6 * power))
	var wave := size * (0.5 + 1.5 * burst)
	_ring(_light, at, wave, Color(PINK, power * (1.0 - burst * 0.85)), 2.4)
	if full: _ring(_light, at, wave * 0.72, Color(PINK.lightened(0.4), power * (1.0 - burst)), 1.4)
	for i in 6:
		var angle := PI / 6 + i * TAU / 6
		var out := Vector2.from_angle(angle + TAU / 12) * size
		var points := PackedVector2Array()
		for corner: Vector2 in [Vector2.ZERO, Vector2.from_angle(angle) * size, Vector2.from_angle(angle + TAU / 6) * size]:
			points.append(_spot(at + out * (0.62 * burst + 0.58) + (corner - out * 0.58).rotated(0.55 * burst * (1 if i % 2 == 0 else -1)) * 0.9))
		var glow := Color(PINK, 0.34 * power * (1.0 - burst * 0.5))
		_blend(_light, [points[0], points[1], points[2]], [Color(PINK.lightened(0.5), glow.a), glow, glow])
		points.append(points[0])
		_neon(_light, points, Color(PINK.lightened(0.25), power * (1.0 - burst * 0.35)), 1.4)
	# Agujas de luz que saltan con la carta.
	_rng.seed = 6
	var jump := sin(clampf(u / 0.7, 0.0, 1.0) * PI)
	for i in (18 if full else 10):
		var foot := _spot(at + Vector2.from_angle(_rng.randf() * TAU) * size * _rng.randf_range(0.25, 0.95))
		var lean := Vector2((foot.x - _spot(at).x) * 0.5, -_rng.randf_range(60, 170) * (1.0 if full else 0.6)) * jump
		var thick := _rng.randf_range(1.4, 4.0)
		var tone := Color(PINK.lightened(0.45), 0.8 * power)
		_blend(_light, [foot - Vector2(thick, 0), foot + Vector2(thick, 0), foot + lean], [tone, tone, Color(PINK, 0)])


# --- dibujo: Agujero Oscuro --------------------------------------------------------------------

func _draw_under() -> void:
	if _hole.is_empty(): return
	var open := smoothstep(0.0, 1.0, float(_hole["open"]))
	_under.material.set_shader_parameter("turn", _time * 2.6)
	_under.material.set_shader_parameter("power", minf(open * 2.0, 1.0))
	var corners := PackedVector2Array()
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]: corners.append(_spot(CENTER + corner * Vector2(230, 195) * open))
	Paint.card(_under, corners, _halo)


func _draw_hole_light() -> void:
	var open: float = _hole["open"]
	_blob(_light, _spot(CENTER), Vector2(700, 540) * open, Color(0.45, 0.12, 1.0, 0.16))
	_rng.seed = 15
	for i in 40:
		var life := fposmod(_rng.randf() + _time * _rng.randf_range(0.6, 1.1), 1.0)
		var angle := _rng.randf() * TAU + life * 2.6
		var far := lerpf(_rng.randf_range(190, 275), 75.0, life) * open
		var points := PackedVector2Array()
		var tones := PackedColorArray()
		for k in 10:
			points.append(_spot(CENTER + Vector2.from_angle(angle + 0.5 * k / 9.0) * lerpf(far, far * 0.78, k / 9.0) * Vector2(1.1, 0.95)))
			tones.append(Color(0.8, 0.55, 1.0, 0.65 * open * sin(life * PI) * k / 9.0))
		_light.draw_polyline_colors(points, tones, _rng.randf_range(0.8, 2.2), true)


## La carta gira hacia el centro, se estira por la esquina mas cercana y desaparece.
func _swirled(it: Dictionary, age: float) -> PackedVector2Array:
	var f := clampf(age, 0.0, 1.0)
	var pull := f * f
	var rest: Dictionary = it["pose"]
	var away: Vector2 = rest["at"] - CENTER
	var quad := _quad({"at": CENTER + away.rotated(float(it["turn"]) * pull) * lerpf(1.0, 0.06, pull), "h": 34.0 * sin(minf(f * 1.6, 1.0) * PI * 0.5) * (1.0 - pull),
		"scale": lerpf(1.0, 0.12, pull), "roll": float(rest["roll"]) + float(it["turn"]) * pull * 1.4})
	var hub := _spot(CENTER)
	var near := 0
	for i in 4:
		if quad[i].distance_to(hub) < quad[near].distance_to(hub): near = i
	var stretch := sin(f * PI)
	quad[near] = quad[near].lerp(hub, 0.42 * stretch)
	for side: int in [1, 3]: quad[(near + side) % 4] = quad[(near + side) % 4].lerp(hub, 0.16 * stretch)
	return quad


func _draw_swallowed(it: Dictionary) -> void:
	for k in 5: Paint.card(_face, _swirled(it, float(it["age"]) - 0.035 * (5 - k)), it["texture"], Color(0.75, 0.5, 1.0, 0.08 + 0.05 * k))
	var quad := _swirled(it, it["age"])
	var left := 1.0 - smoothstep(0.85, 1.0, float(it["age"]))
	Paint.glow(_face, quad, VIOLET, 0.9 * left)
	Paint.card(_face, quad, it["texture"], Color(0.86, 0.76, 1.0, left))


# --- dibujo: Trap Hole -------------------------------------------------------------------------

## El suelo se agrieta, se abre bajo el monstruo, este cae y el agujero se cierra.
func _draw_pit(it: Dictionary) -> void:
	var age: float = it["age"]
	var at: Vector2 = it["at"]
	var middle := _spot(at)
	var open := ease(clampf((age - 0.1) / 0.18, 0.0, 1.0), 0.4) * (1.0 - smoothstep(0.8, 1.0, age))
	var crack := clampf(age / 0.14, 0.0, 1.0) * (1.0 - smoothstep(0.85, 1.0, age))
	_rng.seed = it["seed"]
	var rim := PackedVector2Array()
	var lip := PackedVector2Array()
	for i in 22:
		var ray := Vector2.from_angle(i * TAU / 22) * _rng.randf_range(0.86, 1.1) * maxf(open, 0.01)
		rim.append(_spot(at + ray * Vector2(45, 50)))
		lip.append(_spot(at + ray * Vector2(52, 57)))
	for i in 11:
		var angle := i * TAU / 11 + _rng.randf_range(-0.2, 0.2)
		var line := PackedVector2Array()
		for k in 5: line.append(_spot(at + Vector2.from_angle(angle + _rng.randf_range(-0.12, 0.12)) * (8.0 + (k + 1) * 13.0 * crack)))
		_face.draw_polyline(line, Color(0.02, 0.0, 0.02, 0.85 * crack), 3.4, true)
		_face.draw_polyline(line, Color(PINK.lightened(0.2), 0.75 * crack), 1.1, true)
	if open > 0.05:
		_face.draw_colored_polygon(lip, Color(0.34, 0.24, 0.17))
		_face.draw_colored_polygon(rim, Color(0.17, 0.1, 0.08))
		# Paredes: cada capa mas honda baja y se oscurece, sin salirse del borde cercano.
		for k in 5:
			var down := PackedVector2Array()
			for point in rim: down.append(middle + (point - middle) * (1.0 - 0.05 * k) + Vector2(0, 5.0 + 5.5 * k) * open)
			for part: PackedVector2Array in Geometry2D.intersect_polygons(rim, down): _face.draw_colored_polygon(part, Color(0.12, 0.06, 0.07).lerp(Color(0.005, 0.0, 0.01), k / 4.0))
		var edge := lip.duplicate()
		edge.append(lip[0])
		_face.draw_polyline(edge, Color(0.62, 0.46, 0.32, 0.9), 1.4, true)
	_draw_fallen(it)
	# Piedras que caen dentro y polvo que sale.
	for i in 14:
		var angle := _rng.randf() * TAU
		var go := clampf((age - _rng.randf_range(0.12, 0.45)) / 0.35, 0.0, 1.0)
		var size := _rng.randf_range(1.6, 4.2) * (1.0 - 0.6 * go)
		if go <= 0.0 or go >= 1.0: continue
		var spot := _spot(at + Vector2.from_angle(angle) * Vector2(46, 51) * lerpf(1.0, 0.35, go)) + Vector2(0, 18.0 * go * go - 14.0 * sin(go * PI))
		var stone := PackedVector2Array()
		for k in 5: stone.append(spot + Vector2.from_angle(k * TAU / 5 + angle + go * 5.0) * size)
		_face.draw_colored_polygon(stone, Color(0.55, 0.42, 0.31).darkened(go * 0.8))
	var rise := clampf((age - 0.1) / 0.55, 0.0, 1.0)
	for i in 12:
		var puff := _spot(at + Vector2.from_angle(i * TAU / 12 + _rng.randf()) * Vector2(52, 57) * (1.0 + 0.35 * rise)) - Vector2(0, 12.0 * rise)
		_blob(_face, puff, Vector2(46, 32) * (0.5 + rise), Color(0.62, 0.52, 0.42, 0.42 * sin(rise * PI)))


func _draw_fallen(it: Dictionary) -> void:
	var age: float = it["age"]
	var fall := clampf((age - 0.26) / 0.5, 0.0, 1.0)
	if fall >= 1.0: return
	var deep := fall * fall
	var pose: Dictionary = (it["pose"] as Dictionary).duplicate()
	pose["scale"] = 1.0 / (1.0 + 4.5 * deep)
	pose["roll"] = float(pose["roll"]) + sin(_time * 70.0) * 0.05 * (1.0 - clampf((age - 0.2) / 0.1, 0.0, 1.0)) + 1.5 * deep
	pose["h"] = 7.0 * sin(clampf((age - 0.08) / 0.2, 0.0, 1.0) * PI)
	var quad := _quad(pose)
	# Se vence hacia el fondo: un lado cede antes que el otro.
	var tip := sin(minf(fall * 2.2, 1.0) * PI * 0.5) * (1.0 - deep)
	quad[0] = quad[0].lerp(quad[3], 0.26 * tip)
	quad[1] = quad[1].lerp(quad[2], 0.38 * tip)
	for i in 4: quad[i] += Vector2(0, 24.0 * deep)
	var shade := 1.0 - 0.9 * deep
	Paint.card(_face, quad, it["texture"], Color(shade, shade * 0.95, shade, 1.0 - smoothstep(0.85, 1.0, fall)))


# --- dibujo: Fuerza de Espejo ------------------------------------------------------------------

## Pie del panel `i` del muro; se curva hacia quien lo levanta.
func _foot(i: int) -> Vector2:
	var f := float(i) / PANELS
	var toward := -1.0 if int(_wall["p"]) == 1 else 1.0
	return Vector2(lerpf(345, 705, f), CENTER.y + toward * (16.0 * sin(f * PI) - 8.0))


func _height(i: int) -> float:
	var late := clampf(float(_wall["open"]) * 1.8 - absf(i - PANELS / 2.0) / PANELS * 1.6, 0.0, 1.0)
	return (92.0 + 34.0 * sin(float(i) / PANELS * PI)) * ease(late, 0.35)


func _draw_wall() -> void:
	var open: float = _wall["open"]
	var alpha := minf(open * 2.0, 1.0)
	_rng.seed = 5
	for i in PANELS:
		var a := _foot(i)
		var b := _foot(i + 1)
		var quad := PackedVector2Array([_lift(a, _height(i)), _lift(b, _height(i + 1)), _spot(b), _spot(a)])
		var tint := Color.from_hsv(0.52 + 0.04 * sin(i * 1.7), 0.5, 1.0)
		var k := (0.3 + 0.16 * (i % 2)) * alpha
		_blend(_face, [quad[0], quad[1], quad[2], quad[3]], [Color(tint.lightened(0.6), k + 0.25 * alpha), Color(tint, k), Color(tint, k + 0.1 * alpha), Color(tint, k * 0.7)])
		for s in 2:
			var f := fposmod(_rng.randf_range(0.05, 0.6) + _time * 0.12, 0.6)
			var wide := _rng.randf_range(0.08, 0.2)
			var bright := Color(1, 1, 1, 0.5 * alpha)
			var faint := Color(1, 1, 1, 0.06 * alpha)
			_blend(_face, [quad[0].lerp(quad[1], f + 0.2), quad[0].lerp(quad[1], f + 0.2 + wide), quad[3].lerp(quad[2], f + wide), quad[3].lerp(quad[2], f)], [bright, bright, faint, faint])
	if _wall["ghost"] != null and open > 0.6:
		# El atacante se ve reflejado, del reves.
		var at := Vector2(clampf(float(_wall["column"]), 385.0, 665.0), CENTER.y - 4.0)
		var half := Vector2(36, 0) if int(_wall["p"]) == 1 else Vector2(-36, 0)
		Paint.card(_face, PackedVector2Array([_lift(at + half, 92), _lift(at - half, 92), _lift(at - half, 6), _lift(at + half, 6)]), _wall["ghost"], Color(0.75, 0.92, 1.0, 0.6 * (open - 0.6) / 0.4))
	for i in PANELS + 1:
		var low := _spot(_foot(i))
		var high := _lift(_foot(i), _height(i) + 4.0 * alpha)
		_neon(_face, PackedVector2Array([low, high]), Color(0.85, 0.97, 1.0, 0.95 * alpha), 1.5)
		if i < PANELS:
			_neon(_face, PackedVector2Array([high, _lift(_foot(i + 1), _height(i + 1) + 4.0 * alpha)]), Color(0.9, 0.98, 1.0, alpha), 1.6)
			_face.draw_line(low, _spot(_foot(i + 1)), Color(0.8, 0.95, 1.0, 0.8 * alpha), 1.3, true)


func _draw_beams() -> void:
	var hit := _lift(Vector2(clampf(float(_wall.get("column", CENTER.x)), 360.0, 690.0) + 10.0, CENTER.y), 24.0)
	var power := 0.0
	for it: Dictionary in _beams:
		var left := _fade(it["age"], 1.0, 0.35)
		power = maxf(power, left)
		var reach := hit.lerp(_spot(it["to"]), minf(float(it["age"]) / 0.12, 1.0))
		_tube(_shine, [[hit, 0.5, left], [hit.lerp(reach, 0.5), 1.0, left], [reach, 1.5, left]], ICE)
		_blob(_shine, reach, Vector2(120, 92), Color(ICE, 0.7 * left))
		_blob(_shine, reach, Vector2(34, 28), Color(1, 1, 1, left))
	_blob(_shine, hit, Vector2(140, 140), Color(ICE, 0.75 * power))
	_blob(_shine, hit, Vector2(46, 46), Color(1, 1, 1, power))
	var white := Color(1, 1, 1, power)
	for i in 8:
		var ray := Vector2.from_angle(i * TAU / 8 + 0.2)
		var side := ray.orthogonal() * 3.5
		_blend(_shine, [hit + side, hit - side, hit + ray * (95.0 if i % 2 == 0 else 48.0) * (0.6 + 0.4 * power)], [white, white, Color(ICE, 0)])


# --- dibujo ------------------------------------------------------------------------------------

## Cuanto se oscurece la mesa durante la activacion.
func _veil() -> float:
	return 1.0 if _act.get("full", false) else 0.4


func _draw() -> void:
	var dark := 0.3 * _power() * _veil()
	if not _hole.is_empty(): dark = maxf(dark, 0.42 * float(_hole["open"]))
	if not _wall.is_empty(): dark = maxf(dark, 0.32 * float(_wall["open"]))
	if dark > 0.0: draw_rect(Rect2(DuelGeometry.FIELD_X, 0, 570, 600), Color(0.01, 0.0, 0.04, dark))


func _draw_light() -> void:
	if not _hole.is_empty(): _draw_hole_light()
	if not _wall.is_empty(): _blob(_light, _spot(CENTER) - Vector2(0, 40), Vector2(640, 330), Color(0.3, 0.65, 1.0, 0.28 * float(_wall["open"])))
	var power := _power()
	if power <= 0.0: return
	_draw_act_light(power)


func _draw_act_light(power: float) -> void:
	if _act["trap"]: _draw_trap(power)
	else: _draw_magic(power)


func _draw_act_face(power: float) -> void:
	var quad := _lifted()
	var tone := PINK if _act["trap"] else TEAL
	Paint.shade(_face, _quad(_rest(_act["p"], _act["z"], {})), Vector2(3, 6), 0.5)
	Paint.glow(_face, quad, tone, 1.3 * power)
	Paint.card(_face, quad, _act["texture"])
	Paint.glow(_face, quad, tone, 0.35 * power)


func _draw_act_shine(power: float) -> void:
	_motes(_act["at"], 74.0, 190.0 if _act["full"] else 110.0, PINK if _act["trap"] else TEAL, 34 if _act["full"] else 16, 0.9 * power, 4)
	if _act["trap"]:
		var flash := 1.0 - clampf(absf(float(_act["u"]) - 0.12) / 0.14, 0.0, 1.0)
		_blob(_shine, _spot(_act["at"]), Vector2(300, 230) * (0.6 + flash), Color(PINK.lightened(0.4), 0.8 * flash))


func _draw_face() -> void:
	for it: Dictionary in _pits: _draw_pit(it)
	for it: Dictionary in _falling: _draw_swallowed(it)
	if not _wall.is_empty(): _draw_wall()
	for it: Dictionary in _glows: Paint.glow(_face, _quad(_rest(it["p"], it["z"], {})), it["tone"], 1.3 * sin(float(it["age"]) * PI))
	if _act.get("held", false): _draw_act_face(_power())


func _draw_shine() -> void:
	var power := _power()
	if power > 0.0: _draw_act_shine(power)
	if not _hole.is_empty():
		_motes(CENTER, 190.0, 24.0, Color(0.75, 0.4, 1.0), 36, 0.9 * float(_hole["open"]), 21)
		if _hole["closing"]:
			var shut := sin(clampf(float(_hole["open"]), 0.0, 1.0) * PI)
			_blob(_shine, _spot(CENTER), Vector2(420, 260) * shut, Color(0.8, 0.5, 1.0, 0.9 * shut))
			_blob(_shine, _spot(CENTER), Vector2(130, 90) * shut, Color(1, 1, 1, shut))
	if not _wall.is_empty(): _motes(CENTER + Vector2(0, 10), 170.0, 120.0, ICE, 34, 0.9 * float(_wall["open"]), 9)
	if not _beams.is_empty(): _draw_beams()
