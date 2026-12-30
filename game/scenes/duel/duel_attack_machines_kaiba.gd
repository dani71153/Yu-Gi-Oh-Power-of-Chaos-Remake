extends "res://scenes/duel/duel_attack_heroes.gd"
## Ataques en 3D en el juego de Kaiba (Pen de Kaiba, K27, 14 a 16, K30, K32, K33 y K34). Es la capa que se crea
## alli (replay_viewer.gd). Que ataque lleva cada carta lo dice duel_strikes_cards_kaiba.gd: su arma o, si su ataque
## supera al original y `champion_look` lo permite, el campeon de su familia en persona. Las que tienen ataque
## propio (Book.SELF) atacan siempre ellas mismas, salvo las que `body_look` deja en solo su arma (Book.BARE).
##
## La carta se queda en su casilla y la maquina sale de ella durante la embestida ("strike"), cuando el
## resultado ya es firme: llega a su hora HIT justo con "battle_result". La version corta es la misma, al
## doble, o con el ritmo que diga su BRIEF. Usan el escenario 3D de las magias: con las magias originales, estos monstruos atacan con el
## golpe de su familia (duel_attack_heroes.gd).

const Book := preload("res://scenes/duel/duel_strikes_cards_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Sculpts := preload("res://scenes/duel/duel_sculpts_kaiba.gd")
const RIGS := Book.RIGS
const FULL_BOOST := 1000.0           # puntos ganados con los que el circulo del campeon sale entero
const SPEEDS := [1.0, 2.0]           # completo y corto; en corto, el que tenga BRIEF lleva su propio ritmo
const SHIELD := [0.34, 30.0]         # sitio del escudo entre la defensa y quien ataca, y su altura
const IN_GLASS := 60.0               # altura del golpe que rompe la pantalla

var crew := Crew.new()
var dragon_look := "light"          # LauncherSettings.DRAGON_LOOKS
var champion_look := "turn"         # LauncherSettings.CHAMPION_LOOKS
var body_look := "figure"           # LauncherSettings.BODY_LOOKS
var _cast := []                     # ataques que faltan por ensayar: [tipo, carta]
var _dealt := false                 # ya se ha mirado que cartas hay en los mazos
var _known := {}                    # tipos ya ensayados o apuntados en `_cast`
var _trying := false                # hay un ensayo a medias: van de uno en uno
var _looked := -1                   # revision de la mesa que ya se ha mirado
var _risen := {}                   # internal_id de quien ataca -> puntos ganados sobre su ataque original


## La maquina que ataca, en el escenario 3D de las magias.
class Crew extends "res://scenes/duel/duel_machine_crew_kaiba.gd":
	const AWAY := 0.25                 # lo que tarda en irse una que se queda sin trabajo
	const LOST := 1.5                  # el resultado no llega: se va


	func _process(delta: float) -> void:
		if _visual == null: return
		if _lost(): _drop_all()
		var real: float = NativeClock.ticks(delta) / NativeClock.HZ / (attack.direct.pace() if attack != null and attack.direct != null else 1.0)
		for work: Dictionary in _works.duplicate():
			if work.has("brief") and float(work["speed"]) != RUSH: work["speed"] = Book.pace(work["brief"], float(work["t"]))
			_advance(work, real)


	func launch(kind: String, make: Callable, speed: float, turned: Array) -> void:
		for work: Dictionary in _works.duplicate(): _end(work)
		_it = {"speed": speed}
		var work := _raise(kind, make, RIGS[kind].HIT, RIGS[kind].ENDS, [], 0.0, 1.0, turned)
		work["quit"] = 0.0
		var brief := Book.brief_of(kind, speed == SPEEDS[1])
		if not brief.is_empty(): work["brief"] = brief
		_it = {}


	## La carta del rival la rompe el propio ataque.
	func takes() -> bool:
		return not _works.is_empty() and _works.back()["rig"] != null and _works.back()["rig"].has_method("take")


	## Llega el resultado: `stays` si el atacante sigue en pie.
	func strike(stays: bool) -> void:
		for work: Dictionary in _works:
			work["t"] = maxf(work["t"], RIGS[work["kind"]].HIT)
			work["hold"] = INF
			if work["rig"] != null: work["rig"].struck = true
			if not stays: work["gone"] = true


	func dismiss() -> void:
		for work: Dictionary in _works:
			if work["hold"] != INF: work["gone"] = true


	func _waits(work: Dictionary, real: float) -> void:
		if float(work["idle"]) > LOST: work["gone"] = true
		if not work.has("gone"): return
		work["quit"] = minf(float(work["quit"]) + real / AWAY, 1.0)
		if work["rig"] != null: work["rig"].quit = work["quit"]
		if float(work["quit"]) >= 1.0 and work["hold"] != INF: work["ends"] = 0.0


func _init() -> void:
	super()
	add_child(crew)


## `spells`: la capa de las magias (duel_spell_kaiba.gd), dueña del escenario 3D; null si no la hay.
func share(spells: Node2D) -> void:
	crew.reset()
	crew._visual = _visual
	crew.attack = attack
	crew.families = null if spells == null else spells.families
	crew.peers = []
	if spells == null: return
	crew.peers = [spells.exclusive, spells.monsters]
	for other: Node2D in crew.peers: other.peers.append(crew)


func reset() -> void:
	crew.reset()
	_risen = {}
	_cast = []
	_known = {}
	_trying = false
	_dealt = false
	super()


func busy() -> bool:
	return super() or crew.busy()


func _exit_tree() -> void:
	Sculpts.forget()


func _process(delta: float) -> void:
	super(delta)
	if crew.families != null and _visual != null and _visual._duel_ref != null: _rehearse()


## Los ataques propios de los dos mazos se montan una vez sin que se vean al empezar el duelo; si su figura es de
## Blender (MODEL), antes se lee en un hilo. Asi la primera vez no hay que esperar ni a compilar materiales. Tambien
## se miran las cartas que salen al campo: un duelo reanudado o de prueba las pone sin pasar por el mazo.
func _rehearse() -> void:
	if champion_look == "off" or style == "off" or _trying: return
	if not _dealt:
		var cards := _cards_of(_visual._duel_ref)
		if cards.is_empty(): return
		_dealt = true
		_looked = -1
		var kinds := {}
		for card: int in cards: kinds[_person_of(card, false)] = card
		kinds.erase("")
		Sculpts.ready_for(kinds.keys().map(func(kind: String) -> String: return RIGS[kind].MODEL).filter(func(name: String) -> bool: return name != ""))
		for kind: String in kinds: _enlist(kind, kinds[kind])
	elif _looked != _visual.table.revision:
		_looked = _visual.table.revision
		for side: Array in _visual.table.field:
			for z in 5:
				var card := int(side[z].get("card", -1))
				var kind := _person_of(card, false) if card >= 0 else ""
				if kind != "": _enlist(kind, card)
	elif not _cast.is_empty() and _is_read(_cast[0][0]) and not crew.families.forge.active():
		var next: Array = _cast.pop_front()
		_trying = true
		await crew.families.forge.rehearse(func() -> RefCounted:
			var rig: RefCounted = RIGS[next[0]].new(crew.families.forge, Vector2(603, 352), Vector2(525, 248), 0.0, false, {"tone": Book.tone(next[0], next[1])})
			if rig.has_method("take"): rig.take(crew._card_texture(next[1], true), 0.0)
			return rig,
			[RIGS[next[0]].HIT * 0.5, RIGS[next[0]].HIT + 0.05, RIGS[next[0]].HIT + 0.3])
		_trying = false


## Apunta un ataque propio para ensayarlo; si su figura es de Blender, empieza a leerla.
func _enlist(kind: String, card: int) -> void:
	if _known.has(kind): return
	_known[kind] = true
	if RIGS[kind].MODEL != "": Sculpts.warm(RIGS[kind].MODEL)
	_cast.append([kind, card])


func _is_read(kind: String) -> bool:
	return RIGS[kind].MODEL == "" or Sculpts.loaded(RIGS[kind].MODEL)


static func _cards_of(duel: Duel) -> Dictionary:
	var out := {}
	for p in 2:
		for pile: Array in [[DuelMem.P_DECK_N, DuelMem.P_DECK], [DuelMem.P_HAND_N, DuelMem.P_HAND]]:
			for i in duel.m.u8(DuelMem.pl(p) + pile[0]): out[duel.cards.id_of(duel.m.u16(DuelMem.pl(p) + pile[1] + i * 4) & 0xfff)] = true
	return out


# --- que maquina ataca -------------------------------------------------------------------------

## Quien ataca en persona por esa carta; "" si lo hace su arma.
func _person_of(card: int, risen: bool) -> String:
	if champion_look == "off" or (body_look == "weapon" and Book.weapon(card) in Book.BARE): return ""
	return Book.person(card, risen)


func _rig_of(card: int) -> String:
	if crew.families == null or card < 0: return ""
	var person := _person_of(card, int(_risen.get(card, 0)) > 0)
	return person if person != "" else Book.weapon(card)


## Cuanto supera ahora a su ataque original la carta de esa casilla. Se mira al declarar el ataque y al
## embestir, por si una trampa la cambia; despues su casilla puede quedar vacia.
func measure(p: int, z: int, card: int) -> void:
	var power: int = attack._power(p, z, false)
	if power >= 0 and card >= 0: _risen = {card: power - int(CardDB.by_id(card).get("atk", 0))}


func _kind_of(card: int) -> String:
	var rig := _rig_of(card)
	return rig if rig != "" else super(card)


func _tone_of(card: int) -> Color:
	var rig := _rig_of(card)
	return Book.tone(rig, card) if rig != "" else super(card)


func leads(card: int) -> bool:
	return style != "off" if _rig_of(card) != "" else super(card)


func ranged(card: int) -> bool:
	return _rig_of(card) == "" and super(card)


func melee(card: int) -> bool:
	return _rig_of(card) == "" and super(card)


func gritty(card: int) -> bool:
	return _rig_of(card) == "" and super(card)


func _speed_of(card: int) -> float:
	return SPEEDS[0 if style == "full" or (style == "auto" and not _shown.has(card)) else 1]


func ticks(card: int, target: int) -> int:
	var rig := _rig_of(card)
	if rig == "": return super(card, target)
	return ceili(Book.lasts(rig, 0.0, RIGS[rig].HIT, _speed_of(card)) * NativeClock.HZ) if style != "off" else 0


func _rigged() -> bool:
	return not _it.is_empty() and RIGS.has(str(_it["kind"]))


func hit_delay() -> float:
	return _after(RIGS[_it["kind"]].BREAKS) if _rigged() else super()


## Segundos de verdad desde el golpe hasta que han pasado `late` del ataque.
func _after(late: float) -> float:
	var hit: float = RIGS[_it["kind"]].HIT
	return Book.lasts(_it["kind"], hit, hit + late, float(_it["speed"]))


## La carta del rival la rompe la maquina, y no los cubos de siempre.
func takes() -> bool:
	return _rigged() and crew.takes()


## Segundos desde el golpe a que la carta rota sale hacia el cementerio como luz.
func frees() -> float:
	return _after(float(Book.FREES.get(_it["kind"], float(RIGS[_it["kind"]].BREAKS) + 0.30)))


func glass_tone() -> Color:
	return Color(_it["tone"]) if _rigged() else super()


# --- pasos -------------------------------------------------------------------------------------

## Prisa extra con que la carta que ataca vuelve a la mesa: con la compuerta es ella la que se abre.
func settle() -> float:
	return 18.0 * float(_it["speed"]) if _rigged() and dragon_look == "gate" and _it["kind"] in Book.BODIED else 0.0


## Mientras se apunta no asoma nada: la maquina sale con el resultado firme.
func shade(p: int, z: int, card: int) -> void:
	if _rig_of(card) == "": super(p, z, card)


func fly(p: int, z: int, card: int, prey: Vector2, near: float, direct: bool) -> void:
	var rig := _rig_of(card)
	if rig == "": return super(p, z, card, prey, near, direct)
	var speed := _speed_of(card)
	_call(p, z, card, speed == SPEEDS[0])
	_it.merge({"step": "rig", "prey": prey, "near": near, "direct": direct, "speed": speed}, true)
	_shown[card] = true
	var home := DuelGeometry.zone(p, z)
	var goal: Vector2 = attack._goal
	var held: bool = attack._target >= 0 and not _falls(p) and not _falls(1 - p)
	if held: goal = goal.lerp(home, SHIELD[0])
	# Las del rival se montan giradas media vuelta: todo se le dice como si atacara desde abajo. Los que salen
	# en persona y las armas sin figura, no: siempre van derechos.
	var turned := [crew.HEART, PI] if p == 1 and rig not in Book.PERSONS and rig not in Book.BARE else []
	var from := _facing_up(turned, home)
	var dress := [] if rig in Book.PLAIN else [{"look": dragon_look, "art": crew._card_texture(card, true), "tone": _tone_of(card),
		"boost": clampf(float(_risen.get(card, 0)) / FULL_BOOST, 0.1, 1.0), "aim": 1.0 if champion_look == "turn" else 0.0}]
	var victim := _victim(p, turned)
	crew.launch(rig, func() -> RefCounted:
		var at := goal
		var high: float = SHIELD[1] if held else 0.0
		if direct and rig != "drill":
			var air: Vector3 = crew.families.forge.above(GLASS_AT[1 - p], IN_GLASS) / Forge.S
			at = Vector2(air.x + Forge.CENTER_X, air.z)
			high = air.y
		var made: RefCounted = RIGS[rig].callv("new", [crew.families.forge, from, _facing_up(turned, at), high, held] + dress)
		if not victim.is_empty() and made.has_method("take"): made.take(victim["art"], victim["roll"])
		return made,
		speed, turned)


## La carta que va a caer con este golpe: su dibujo y como esta puesta, vista desde donde se monta la maquina.
func _victim(p: int, turned: Array) -> Dictionary:
	if attack._target < 0 or not _falls(1 - p): return {}
	var foe: Dictionary = _visual.table.field[1 - p][attack._target]
	if int(foe.get("card", -1)) < 0: return {}
	return {"art": crew._card_texture(int(foe["card"]), true), "roll": float(crew._rest(1 - p, attack._target, foe)["roll"]) - (0.0 if turned.is_empty() else float(turned[1]))}


static func _facing_up(turned: Array, at: Vector2) -> Vector2:
	return at if turned.is_empty() else (at - turned[0]).rotated(-float(turned[1])) + turned[0]


## La carta de ese lado cae en este combate.
func _falls(p: int) -> bool:
	return int(_visual.active.get("result_flags", [0, 0])[p]) & 2 != 0


func blow(how: String, p: int, z: int, card: int, prey: Vector2, near: float) -> void:
	if not _rigged(): return super(how, p, z, card, prey, near)
	_it["how"] = how
	crew.strike(how != "lost" and not _falls(p))


func leave() -> void:
	if _rigged(): crew.dismiss()
	else: super()


func _advance_star(delta: float) -> void:
	super(delta)
	if _rigged() and not crew.busy(): _it = {}


# --- dibujo ------------------------------------------------------------------------------------

func _draw_light() -> void:
	if not _rigged(): super()


func _draw_face() -> void:
	if not _rigged(): super()


func _draw_shine() -> void:
	if not _rigged(): super()
