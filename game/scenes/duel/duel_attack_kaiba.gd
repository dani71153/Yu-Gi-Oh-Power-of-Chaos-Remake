extends "res://scenes/duel/duel_attack_fx.gd"
## Ataque en el juego de Kaiba (Pen de Kaiba, K13): mira de objetivo fijado, golpe de luz fria que
## levanta la cuadricula del suelo y cartas que se rompen en cubos de datos. Los tramos, los golpes
## propios de cada monstruo y el ataque directo son los de duel_attack_fx.gd.

const Digital := preload("res://scenes/duel/duel_digital.gd")


func _init() -> void:
	super()
	arrow = preload("res://scenes/duel/duel_arrow_kaiba.gd").new()
	_warm = Digital.CYAN
	_fire = Digital.CYAN
	_blaze = Color(0.6, 0.92, 1.0)
	_ghost = Color(0.6, 0.88, 1.0)


func _aura() -> Color:
	return _tone(int(_object["card"])) if arrow.style == "beam" else Digital.CYAN


func _ember(left: float) -> Color:
	return Digital.CYAN.lerp(Digital.ICE, left)


## Con golpe propio la carta tambien acaba en cubos, cuando ese golpe llega.
func _sever(lying: PackedVector2Array, foe: Dictionary, _fallen: bool, push: Vector2) -> void:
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
	else: Digital.crumble(_face, quad, piece["texture"], 0.02 + 0.98 * k, piece["seed"], Vector2.INF, Digital.CYAN, piece["dir"])


## En vez de polvo, la cuadricula del suelo se levanta desde el choque.
func _draw_dust() -> void:
	pass


func _draw_light() -> void:
	super()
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
