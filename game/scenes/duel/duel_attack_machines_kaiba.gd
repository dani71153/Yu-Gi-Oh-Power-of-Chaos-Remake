extends "res://scenes/duel/duel_attack_heroes.gd"
## Ataques con maquina 3D en el juego de Kaiba (Pen de Kaiba, K27, 14 a 16). Es la capa que se crea alli
## (replay_viewer.gd): Blue-Eyes Ultimate Dragon, Red-Eyes, Barrel Dragon y los monstruos maquina atacan con una de
## duel_monsters_attack_kaiba.gd; los demas, como en duel_attack_heroes.gd.
##
## La carta se queda en su casilla y la maquina sale de ella durante la embestida ("strike"), cuando el
## resultado ya es firme: llega a su hora HIT justo con "battle_result". La version corta es la misma, al
## doble. Usan el escenario 3D de las magias: con las magias originales, estos monstruos atacan con el
## golpe de su familia.

const Rigs := preload("res://scenes/duel/duel_monsters_attack_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const MACHINE := 7                   # type_id de CardDB
## internal_id de CardDB -> maquina. Red-Eyes Black Metal Dragon tambien es un Red-Eyes.
const RIGGED := {379: "hydra", 81: "ember", 741: "ember", 742: "guns"}
const RIGS := {"hydra": Rigs.Hydra, "ember": Rigs.Ember, "guns": Rigs.Guns, "drill": Rigs.Drill}
const RIG_TONES := {"hydra": Color(0.45, 0.80, 1.0), "ember": Color(1.0, 0.36, 0.06), "guns": Color(1.0, 0.30, 0.14), "drill": Color(1.0, 0.70, 0.15)}
const BODIED := ["hydra", "ember"]    # llevan cuerpo entero (duel_dragon_bodies_kaiba.gd)
const SPEEDS := [1.0, 2.0]           # completo y corto
const SHIELD := [0.34, 30.0]         # sitio del escudo entre la defensa y quien ataca, y su altura
const IN_GLASS := 60.0               # altura del golpe que rompe la pantalla

var crew := Crew.new()
var dragon_look := "light"          # LauncherSettings.DRAGON_LOOKS


## La maquina que ataca, en el escenario 3D de las magias.
class Crew extends "res://scenes/duel/duel_machine_crew_kaiba.gd":
	const AWAY := 0.25                 # lo que tarda en irse una que se queda sin trabajo
	const LOST := 1.5                  # el resultado no llega: se va


	func _process(delta: float) -> void:
		if _visual == null: return
		if _lost(): _drop_all()
		var real: float = NativeClock.ticks(delta) / NativeClock.HZ / (attack.direct.pace() if attack != null and attack.direct != null else 1.0)
		for work: Dictionary in _works.duplicate(): _advance(work, real)


	func launch(kind: String, make: Callable, speed: float, turned: Array) -> void:
		for work: Dictionary in _works.duplicate(): _end(work)
		_it = {"speed": speed}
		_raise(kind, make, RIGS[kind].HIT, RIGS[kind].ENDS, [], 0.0, 1.0, turned)["quit"] = 0.0
		_it = {}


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
	super()


func busy() -> bool:
	return super() or crew.busy()


# --- que maquina ataca -------------------------------------------------------------------------

func _rig_of(card: int) -> String:
	if crew.families == null or card < 0: return ""
	if RIGGED.has(card): return RIGGED[card]
	return "drill" if int(CardDB.by_id(card).get("type_id", 0)) == MACHINE else ""


func _kind_of(card: int) -> String:
	var rig := _rig_of(card)
	return rig if rig != "" else super(card)


func _tone_of(card: int) -> Color:
	var rig := _rig_of(card)
	return RIG_TONES[rig] if rig != "" else super(card)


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
	return ceili(RIGS[rig].HIT * NativeClock.HZ / _speed_of(card)) if style != "off" else 0


func _rigged() -> bool:
	return not _it.is_empty() and RIGS.has(str(_it["kind"]))


func hit_delay() -> float:
	return RIGS[_it["kind"]].BREAKS / float(_it["speed"]) if _rigged() else super()


func glass_tone() -> Color:
	return Color(_it["tone"]) if _rigged() else super()


# --- pasos -------------------------------------------------------------------------------------

## Prisa extra con que la carta que ataca vuelve a la mesa: con la compuerta es ella la que se abre.
func settle() -> float:
	return 18.0 * float(_it["speed"]) if _rigged() and dragon_look == "gate" and _it["kind"] in BODIED else 0.0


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
	# Las del rival se montan giradas media vuelta: todo se le dice como si atacara desde abajo.
	var turned := [crew.HEART, PI] if p == 1 else []
	var from := _facing_up(turned, home)
	var dress := [{"look": dragon_look, "art": crew._card_texture(card, true)}] if rig in BODIED else []
	crew.launch(rig, func() -> RefCounted:
		var at := goal
		var high: float = SHIELD[1] if held else 0.0
		if direct and rig != "drill":
			var air: Vector3 = crew.families.forge.above(GLASS_AT[1 - p], IN_GLASS) / Forge.S
			at = Vector2(air.x + Forge.CENTER_X, air.z)
			high = air.y
		return RIGS[rig].callv("new", [crew.families.forge, from, _facing_up(turned, at), high, held] + dress),
		speed, turned)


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
