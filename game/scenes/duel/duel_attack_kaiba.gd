extends "res://scenes/duel/duel_attack_fx.gd"
## Ataque en el juego de Kaiba (Pen de Kaiba, K13): mira de objetivo fijado, golpe de luz fria que
## levanta la cuadricula del suelo y cartas que se rompen en cubos de datos. Los tramos y los golpes
## propios de cada monstruo son los de duel_attack_fx.gd.
##
## Ataque directo (LauncherSettings.direct_look; K24): con "table" el golpe del monstruo cae en la mitad
## de quien lo recibe, el suelo revienta y la onda corre hasta sus LP; "lens" agrieta ademas los bordes
## de la pantalla si te pegan a ti; con "glass" se rompe la pantalla, como en Yugi.

const Digital := preload("res://scenes/duel/duel_digital.gd")
const FLOOR := [Vector2(525, 388), Vector2(525, 215)]    # donde cae; SPOT de duel_damage_gash_kaiba.gd
const FLOOR_TIMES := {"rush": 14, "hit": 44, "final": 95}
const FULL := 2500.0              # daño que da el golpe mas grande
const LAG := 0.1                  # del golpe del monstruo a que revienta el suelo
const WAVE := 0.42                # la onda va del golpe al borde
const LAST := 0.6                 # el golpe final rompe la pantalla despues que la mesa

var look := "table"
var open_floor := Callable()      # (jugador, sitio, fuerza 0-1): el suelo de la mesa revienta
var ground := Callable()          # (sitio, fuerza 0-1): un golpe da en la mesa (duel_relief_alive_kaiba.gd)
var hop: Node2D                   # duel_card_hop.gd, o null
var _bare := false                # sin golpe propio del monstruo
var _ripple := {}                 # at, power, age
var _landed := {}                 # quad, texture: la carta recien posada, que la mesa dibuja al fotograma siguiente


func _init() -> void:
	super()
	arrow = preload("res://scenes/duel/duel_arrow_kaiba.gd").new()
	_warm = Digital.CYAN
	_fire = Digital.CYAN
	_blaze = Color(0.6, 0.92, 1.0)
	_ghost = Color(0.6, 0.88, 1.0)


# --- ataque directo en la mesa -----------------------------------------------------------------

func setup(visual: Node2D, stats: DuelCardStats) -> void:
	super(visual, stats)
	Digital.floor_tiles()   # listas antes del primer golpe
	if look != "glass": visual.direct_times = FLOOR_TIMES


func reset() -> void:
	_ripple = {}
	super()
	_landed = {}


func _process(delta: float) -> void:
	_landed = {}
	super(delta)
	if _mode == "strike" and _led and star.has_method("settle"): _ease_to(REST, DuelGeometry.zone(_p, _zone), delta * star.settle())


func _release() -> void:
	if _mode == "home" and _on_table(): _landed = {"quad": _quad(_pose), "texture": _texture}
	super()


func _draw_face() -> void:
	if not _landed.is_empty(): Paint.card(_face, _landed["quad"], _landed["texture"])
	super()


func busy() -> bool:
	return super() or not _ripple.is_empty()


func on_floor() -> bool:
	return _target < 0 and look != "glass"


func _declare(event: Dictionary) -> void:
	_measure(event)
	super(event)
	if on_floor(): _goal = FLOOR[_defender]


## Quien ataca, con cuanto: una carta potenciada saca a su campeon (duel_attack_machines_kaiba.gd).
func _measure(event: Dictionary) -> void:
	if star == null or not star.has_method("measure"): return
	var p := int(event["p"])
	var z := int(event["source_zone"])
	star.measure(p, z, int(_visual.table.field[p][z].get("card", -1)))


func _star_ticks(event: Dictionary) -> int:
	_measure(event)
	return super(event)


static func _might(damage: int) -> float:
	return clampf(damage / FULL, 0.0, 1.0)


## Sin carta delante, el golpe se agranda con el daño.
func _size_there(event: Dictionary) -> float:
	return super(event) * (lerpf(1.1, 1.35, _might(_gap(event))) if on_floor() else 1.0)


## La carta sin golpe propio choca ella misma contra el suelo.
func _stop_point() -> Vector2:
	if not on_floor() or star != null and star.marks(int(_object["card"])): return super()
	return _goal.lerp(DuelGeometry.zone(_p, _zone), 0.3)


func _impact(event: Dictionary) -> void:
	if _mode == "" or not on_floor():
		if _mode != "" and ground.is_valid(): ground.call(_goal, _might(_gap(event)))
		return super(event)
	var damage := _gap(event)
	var card := int(_object["card"])
	_bare = star == null or not star.marks(card)
	if damage > 0 and not _bare: star.blow("cut", _p, _zone, card, _lift(_goal, 8.0), _size_there(event))
	elif star != null: star.leave()
	if damage > 0:
		direct.expect(not _bare)
		var push := (DuelCamera.project(_goal) - DuelCamera.project(DuelGeometry.zone(_p, _zone))).normalized()
		_late = {"wait": 0.0 if _bare else star.hit_delay() + LAG, "args": [damage, bool(event.get("final_blow", false)), push, Color(0, 0, 0, 0) if _bare else Color(star._it["tone"])]}
	else: _burst = {"at": _middle(_card_quad(_pose)), "tone": CYAN, "size": 0.6, "angle": 1.1, "age": 0.0, "seed": randi()}
	_enter("hit")


## El golpe llega: revienta el suelo, saltan las cartas y la onda sale hacia los LP.
func _impact_direct(damage: int, final: bool, push: Vector2, tint := Color(0, 0, 0, 0)) -> void:
	if not on_floor(): return super(damage, final, push, tint)
	var might := _might(damage)
	var at: Vector2 = FLOOR[_defender]
	if open_floor.is_valid(): open_floor.call(_defender, at, might)
	if ground.is_valid(): ground.call(at, might)
	if shake != null:
		shake.clash(damage, false, push)
		direct.level = shake.level()
		if hop != null: hop.wave(at, lerpf(0.35, 1.0, might), shake.level())
	_ripple = {"at": at, "power": lerpf(0.55, 1.0, might), "age": 0.0}
	if _bare: _burst = {"at": _lift(at, 8.0), "tone": Digital.CYAN, "size": lerpf(0.7, 1.25, might), "angle": push.angle() + 1.1, "age": 0.0, "seed": randi()}
	_grit = {"at": at, "touch": _lift(at, 8.0), "push": push * 0.4, "power": lerpf(0.6, 1.0, might), "held": false, "seed": randi(), "age": 0.0}
	direct.strike_floor(_defender, final, look == "lens", LAST if final else WAVE * 0.7, tint)


func _age(delta: float) -> void:
	super(delta)
	if _ripple.is_empty(): return
	_ripple["age"] += delta
	if _ripple["age"] > WAVE * 1.6: _ripple = {}


## Dos aros de casillas encendidas que van del golpe al borde.
func _draw_ripple() -> void:
	var u: float = _ripple["age"] / WAVE
	var power: float = _ripple["power"]
	for k in 2:
		var reach := lerpf(20.0, 300.0, 1.0 - pow(1.0 - clampf(u - 0.12 * k, 0.0, 1.0), 1.6))
		Digital.wave(_light, _ripple["at"], reach, 40.0, 30.0 * power, Digital.CYAN if k == 0 else Color(0.7, 0.95, 1.0), power * (1.0 - smoothstep(0.7, 1.5, u)) * (1.0 - 0.45 * k))


# --- aspecto -----------------------------------------------------------------------------------

## Con maquina propia (duel_attack_machines_kaiba.gd), la carta brilla de su color y la luz la pone ella.
func _strike(event: Dictionary) -> void:
	super(event)
	if _mode != "": _warm = star._tone_of(int(_object["card"])) if star != null and star._rigged() else Digital.CYAN


func _gloom() -> float:
	return 0.0 if star != null and star._rigged() else super()


func _aura() -> Color:
	return _tone(int(_object["card"])) if arrow.style == "beam" else Digital.CYAN


func _ember(left: float) -> Color:
	return Digital.CYAN.lerp(Digital.ICE, left)


## Con golpe propio la carta tambien acaba en cubos, cuando ese golpe llega; si la rompe la maquina, aqui solo
## se ve entera hasta entonces.
func _sever(lying: PackedVector2Array, foe: Dictionary, _fallen: bool, push: Vector2) -> void:
	if star.has_method("takes") and star.takes():
		if star.hit_delay() > 0.0: _breaks.append({"quad": lying, "texture": CardDB.card_texture(int(foe["card"])), "dir": push, "age": -star.hit_delay(), "seed": 0, "taken": true})
		return _gone(_defender, _target, foe, lying, star.frees())
	_shatter(lying, foe, push, _defender, _target)
	_breaks.back()["age"] = -maxf(star.hit_delay(), 0.12)


## Aro que se cierra sobre el objetivo, con sus cuatro marcas.
func _draw_reticle(p: int, z: int, alpha: float) -> void:
	var quad := _foe_quad(p, z, 1.06)
	var at := _middle(quad)
	var near := _near(DuelGeometry.zone(p, z))
	var radius := lerpf(76.0, 49.0, ease(alpha, 0.5)) * near * (1.0 + 0.02 * sin(_time * 6.0))
	Paint.glow(_face, quad, RED, 0.8 * alpha)
	for ring: Array in [[1.0, 1.2, 2.2, 1.0], [1.15, 0.8, 1.1, -0.7]]:
		for i in 4:
			var from: float = i * TAU / 4.0 + 0.2 + _time * 0.9 * float(ring[3])
			_face.draw_arc(at, radius * ring[0], from, from + ring[1], 22, Color(RED, 0.2 * alpha), float(ring[2]) * 3.4, true)
			_face.draw_arc(at, radius * ring[0], from, from + ring[1], 22, Color(1.0, 0.36, 0.34, alpha), ring[2], true)
	for i in 4:
		var ray := Vector2.from_angle(i * TAU / 4.0)
		Digital.neon(_face, PackedVector2Array([at + ray * radius * 0.82, at + ray * radius * 1.32]), Color(1.0, 0.36, 0.34, alpha), 1.9)


func _draw_break(piece: Dictionary) -> void:
	var quad: PackedVector2Array = piece["quad"]
	var k := float(piece["age"]) / BREAK
	if k < 0.0: Paint.card(_face, quad, piece["texture"])
	elif not piece.has("taken"): Digital.crumble(_face, quad, piece["texture"], 0.02 + 0.98 * k, piece["seed"], Vector2.INF, Digital.CYAN, piece["dir"])


## En vez de polvo, la cuadricula del suelo se levanta desde el choque.
func _draw_dust() -> void:
	pass


func _draw_light() -> void:
	super()
	if not _ripple.is_empty(): _draw_ripple()
	if _grit.is_empty(): return
	var t: float = float(_grit["age"]) / GRIT
	var power: float = _grit["power"]
	Digital.wave(_light, _grit["at"], lerpf(14.0, lerpf(70.0, 150.0, power), 1.0 - pow(1.0 - t, 3.0)), lerpf(22.0, 36.0, power), lerpf(8.0, 22.0, power), Digital.CYAN, pow(1.0 - t, 1.5))


## En vez de lascas de piedra, cubos de luz que saltan y botan.
func _draw_chips() -> void:
	_rng.seed = int(_grit["seed"]) + 2
	var cubes := Digital.Batch.new()
	var power: float = _grit["power"]
	var age: float = _grit["age"]
	var alpha := _fade(age, GRIT, 0.5)
	var near := _near(_grit["at"])
	for i in int(lerpf(6, 26, power)):
		var way: Vector2 = (Vector2.from_angle(_rng.randf() * TAU) + _grit["push"] * 0.7) * _rng.randf_range(60, 170) * lerpf(0.5, 1.0, power)
		var jump := _rng.randf_range(80, 210) * lerpf(0.6, 1.0, power)
		var land := 2.0 * jump / 760.0
		var fly := minf(age, land)
		var small := _rng.randf_range(1.4, 3.6) * near
		cubes.cube(_lift(_grit["at"] + way * fly, maxf(jump * fly - 380.0 * fly * fly, 0.0)), small, Color(Digital.CYAN.lerp(Color.WHITE, _rng.randf_range(0.0, 0.7)), alpha))
	cubes.flush(_face)
