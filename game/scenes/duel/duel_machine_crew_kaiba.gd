extends "res://scenes/duel/duel_fx_layer.gd"
## Turno de las maquinas de Kaiba: las monta en el escenario 3D de duel_spell_families_kaiba.gd, les da
## la hora, las deja esperando al motor y las retira. Lo comparten las cartas de K16
## (duel_spell_exclusive_kaiba.gd) y los monstruos con efecto de K23 (duel_monster_machines_kaiba.gd).

const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Digital := preload("res://scenes/duel/duel_digital.gd")
const DARK := 0.42                 # luz que queda en la mesa mientras trabajan
const RUSH := 5.0                  # tras un clic
const HEART := Vector2(525, 300)   # centro de la mesa

var style := "auto"
var families: Node2D               # duel_spell_families_kaiba.gd: suyo es el escenario 3D
var attack: Node2D
var peers: Array = []              # las otras cuadrillas que usan el mismo escenario
var _it := {}                      # la carta que esta resolviendo el motor
var _works: Array = []             # maquinas en marcha (ver _raise)
var _root: Node3D                  # el escenario que abrimos


func reset() -> void:
	for work: Dictionary in _works.duplicate(): _end(work)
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


## Un tramo del que se encarga una maquina: un clic lo acaba.
func _claim(event: Dictionary, ticks: int) -> int:
	event["family_tag"] = {}
	return ticks


# --- maquinas ----------------------------------------------------------------------------------

## Monta una maquina. Llega hasta la hora `hold` y espera a _go_on o a _let_go; `ends` es su final.
## Con `rate` -1 trabaja al reves. Sin ventana no se dibuja, pero cuenta el mismo tiempo. `turned`
## gira todo lo que monte alrededor de un punto de la mesa: [punto, angulo].
func _raise(kind: String, make: Callable, hold: float, ends: float, cues := [], start := 0.0, rate := 1.0, turned := []) -> Dictionary:
	var work := {"kind": kind, "owner": _it, "rig": null, "hub": null, "t": start, "hold": hold, "ends": ends, "rate": rate, "speed": float(_it.get("speed", 2.0)),
		"cues": cues.duplicate(), "held": [], "lay": INF, "idle": 0.0, "freed": hold == INF, "shake": INF}
	if _stage():
		work["hub"] = families.forge.hub()
		if not turned.is_empty():
			var pivot := Forge.place(turned[0].x, turned[0].y)
			var turn := Basis(Vector3.UP, -float(turned[1]))
			work["hub"].transform = Transform3D(turn, pivot - turn * pivot)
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


## Abre el escenario, o sigue en el que ya esta abierto; false si aqui no se dibuja.
func _stage() -> bool:
	if _lost(): _drop_all()
	if _root != null: return true
	for peer: Node2D in peers:
		if peer._root == null or peer._lost(): continue
		_root = peer._root
		return true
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
	_retire(work)


## Como se va una maquina que se queda sin trabajo: deshace lo andado.
func _retire(work: Dictionary) -> void:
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
		if not _lost() and not peers.any(func(peer: Node2D) -> bool: return is_same(peer._root, _root)): families.forge.close()
		_root = null


## Un paso del reloj de una maquina.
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
	_waits(work, real)
	var rig: RefCounted = work["rig"]
	if rig != null:
		rig.now += real
		rig.others = _light_of(work)
		for peer: Node2D in peers: rig.others = maxf(rig.others, peer._light_of(work))
		rig.pose(now)
	if now >= float(work["ends"]) if rate > 0.0 else now <= float(work["ends"]): _end(work)


## Luz que piden las maquinas de esta cuadrilla, sin contar una.
func _light_of(but: Dictionary) -> float:
	var most := 0.0
	for work: Dictionary in _works:
		if work["rig"] != null and not is_same(work, but): most = maxf(most, work["rig"].level)
	return most


## Lo que cada cuadrilla vigila en una maquina antes de dibujarla.
func _waits(_work: Dictionary, _real: float) -> void:
	pass


# --- piezas comunes ----------------------------------------------------------------------------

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
