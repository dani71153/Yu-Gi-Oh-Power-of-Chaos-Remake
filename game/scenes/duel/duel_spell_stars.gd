extends "res://scenes/duel/duel_fx_layer.gd"
## Efectos propios de cinco magias (los reparte duel_spell_fx.gd): Raigeki, Monster Reborn, Swords
## of Revealing Light, Change of Heart y Pot of Greed. Ninguno deja nada en la mesa al acabar.

const Change := preload("res://scenes/duel/duel_change_art.gd")
const SKY := Color(0.35, 0.75, 1.0)
const ROSE := Color(1.0, 0.35, 0.6)
const DUSK := Color(0.5, 0.15, 0.9)
const JADE := Color(0.2, 0.85, 0.4)
const SUN := Color(1.0, 0.8, 0.35)
const CENTER := Vector2(525, 300)

## Tics que cada efecto suma a la activacion de su carta, y los del vuelo que sustituye.
const LEAD := {"raigeki": 4, "swords": 26, "pot": 14, "heart": 30}   # el de heart, solo en la version completa
const RISE := 42                # Monster Reborn; la invocacion especial original son 41
const CARRY := 44               # Change of Heart: las alas se cierran, cruzan y se abren
const SPIT := 18                # cada carta que suelta la olla
## Segundos
const STORM_IDLE := 0.45
const STRIKE := 0.5
const SWORD_FALL := 0.2
const SWORD_GAP := 0.07
const SWORD_STAY := 0.5
const SWORD_FADE := 0.35
const POT_RISE := 0.28
const LEAVE := 0.35
const CLASH := 0.28             # momento del choque, de 0 a 1
const SPLASH_AT := Vector2(525, 290)
const OPENS := 0.76             # momento del vuelo en que se abren las alas
const SPLASH := 1.25            # la ilustracion partida de Change of Heart
const SHED := 1.1               # lo que tardan en caer sus plumas
const PATIENCE := 25.0          # lo que espera a que se elija objetivo o casilla

## Contorno de la olla y de su mandibula en la ilustracion de la carta, en fracciones de su
## recuadro: la figura se recorta de la carta instalada, aqui no hay ninguna imagen.
const POT := [
	0.364, 0.022, 0.766, 0.019, 0.785, 0.039, 0.782, 0.072, 0.769, 0.086, 0.780, 0.124, 0.799, 0.207,
	0.804, 0.225, 0.832, 0.228, 0.836, 0.256, 0.826, 0.263, 0.851, 0.266, 0.859, 0.293, 0.865, 0.321,
	0.882, 0.346, 0.903, 0.346, 0.908, 0.371, 0.944, 0.429, 0.969, 0.484, 0.979, 0.533, 0.977, 0.564,
	0.990, 0.588, 0.997, 0.598, 0.988, 0.639, 0.999, 0.647, 0.996, 0.692, 0.982, 0.726, 0.944, 0.761,
	0.933, 0.775, 0.936, 0.809, 0.914, 0.838, 0.886, 0.851, 0.869, 0.874, 0.841, 0.896, 0.798, 0.906,
	0.799, 0.934, 0.780, 0.968, 0.369, 0.971, 0.350, 0.941, 0.350, 0.906, 0.342, 0.892, 0.294, 0.871,
	0.249, 0.846, 0.235, 0.816, 0.235, 0.781, 0.178, 0.747, 0.163, 0.712, 0.161, 0.661, 0.142, 0.622,
	0.145, 0.588, 0.175, 0.595, 0.172, 0.553, 0.185, 0.498, 0.212, 0.429, 0.244, 0.371, 0.235, 0.343,
	0.263, 0.349, 0.280, 0.307, 0.274, 0.266, 0.308, 0.263, 0.294, 0.252, 0.298, 0.228, 0.312, 0.214,
	0.294, 0.207, 0.205, 0.187, 0.175, 0.152, 0.130, 0.124, 0.096, 0.124, 0.062, 0.152, 0.041, 0.201,
	0.041, 0.249, 0.062, 0.297, 0.103, 0.332, 0.150, 0.349, 0.192, 0.360, 0.189, 0.415, 0.189, 0.443,
	0.186, 0.473, 0.178, 0.479, 0.171, 0.519, 0.150, 0.552, 0.123, 0.574, 0.082, 0.577, 0.052, 0.560,
	0.041, 0.537, 0.049, 0.515, 0.071, 0.509, 0.093, 0.523, 0.120, 0.533, 0.133, 0.505, 0.131, 0.473,
	0.120, 0.467, 0.123, 0.443, 0.142, 0.437, 0.145, 0.408, 0.116, 0.394, 0.055, 0.373, 0.021, 0.332,
	0.001, 0.297, 0.001, 0.097, 0.027, 0.062, 0.082, 0.030, 0.137, 0.028, 0.192, 0.048, 0.233, 0.090,
	0.246, 0.118, 0.264, 0.124, 0.263, 0.136, 0.335, 0.145, 0.353, 0.090, 0.364, 0.086, 0.350, 0.069,
	0.349, 0.039,
]
const JAW := [
	0.337, 0.574, 0.383, 0.595, 0.451, 0.609, 0.513, 0.614, 0.575, 0.611, 0.643, 0.609, 0.698, 0.600,
	0.750, 0.589, 0.796, 0.570, 0.773, 0.629, 0.725, 0.708, 0.657, 0.733, 0.561, 0.740, 0.465, 0.733,
	0.410, 0.712, 0.372, 0.664,
]
const BITE := 9                 # los primeros puntos de JAW son la linea entre los dientes
## Recuadro de la ilustracion dentro de la carta: las originales y las modernas.
const ART := [Rect2(0.1452, 0.2118, 0.7078, 0.5042), Rect2(0.12, 0.1839, 0.7617, 0.5195)]
const POT_CARD := 1010
const POT_SIZE := Vector2(150, 148)

var _time := 0.0
var _it := {}                   # efecto en curso: kind, p, z, at, object, speed, age, idle y lo propio de cada uno
var _strikes: Array = []        # rayos de Raigeki: {to, age, seed}
var _flight := {}               # el vuelo que dibuja esta capa: tag, texture, from, to, u, roll, rest


func _init() -> void:
	super()
	name = "SpellStars"
	z_index = 0                    # hereda el de la capa de magias


func reset() -> void:
	if _visual != null: _let_go()
	_it = {}
	_strikes.clear()
	_flight = {}
	_refresh()


func busy() -> bool:
	return not _it.is_empty() or not _strikes.is_empty()


## Empieza el efecto de la carta `object`; `speed` 2 = version corta.
func begin(kind: String, p: int, z: int, object: Dictionary, speed: float) -> void:
	_let_go()
	_flight = {}
	_it = {"kind": kind, "p": p, "z": z, "at": DuelGeometry.zone(p, z), "object": object, "speed": speed, "age": 0.0, "idle": 0.0, "spat": 1.0, "hits": 0}
	if kind == "heart": _it.merge({"splash": 0.0 if speed < 2.0 else 1.0, "shed": 0.0})


## Un clic: lo que quede pasa deprisa.
func hurry() -> void:
	if not _it.is_empty(): _it["speed"] = 5.0


## Raigeki alcanza un monstruo.
func strike(p: int, z: int) -> void:
	if _it.get("kind", "") == "raigeki": _it["struck"] = true
	_strikes.append({"to": DuelGeometry.zone(p, z), "age": 0.0, "seed": randi()})
	Audio.play_sfx(_visual.game + "/voice/internal/attack.wav")


## La presentacion prepara un tramo. Devuelve los tics que debe durar si lo dibuja esta capa.
func notice(event: Dictionary) -> int:
	if _it.is_empty(): return 0
	var owner_p: int = _it["p"]
	var kind: String = event.get("kind", "")
	match str(_it["kind"]):
		"pot":
			if kind != "draw" or int(event.get("p", 0)) != owner_p or not _resolving(): return 0
			var mouth := _mouth()
			event["start_quad"] = Paint.quad(mouth, Vector2(26, 38), 0.0)
			event["from_pos"] = DuelCamera.unproject(mouth)
			event["pot_tag"] = {}
			if event.has("draw_fx"): event["frames"] = _paced(SPIT)
		"heart":
			if event["mode"] == "card_blink" and int(event.get("p", owner_p)) != owner_p and int(event.get("zone", 9)) < 5 and not event.get("hand", false):
				_aim(event["p"], event["zone"])
			elif kind == "zone_move" and _flight.is_empty():
				var src: Array = event["src"]
				var dst: Array = event["dst"]
				if int(src[0]) == owner_p or int(dst[0]) != owner_p or int(src[1]) > 4 or int(dst[1]) > 4: return 0
				if not _it.has("target"): _aim(src[0], src[1])
				var object: Dictionary = _visual.table.field[src[0]][src[1]]
				if int(object.get("card", -1)) < 0: return 0
				_take_flight(event, _card_texture(int(object["card"]), bool(object.get("face", true))), DuelGeometry.zone(src[0], src[1]), DuelGeometry.zone(dst[0], dst[1]))
				var side := PI / 2 if bool(object.get("defense", false)) else 0.0
				_flight["roll"] = side + (PI if int(src[0]) == 1 else 0.0)
				_flight["rest"] = side + (PI if int(dst[0]) == 1 else 0.0)
				return _paced(CARRY, _it["speed"])
		"reborn":
			var a := int(event.get("a", 0))
			if kind != "special_summon" or not _flight.is_empty() or (a & 15) != DuelMem.LOC_GRAVE: return 0
			var p := int(event.get("p", 0)) & 1
			_take_flight(event, CardDB.card_texture(int(event["card"])), DuelGeometry.GRAVE[(a >> 4) & 1], DuelGeometry.zone(p, clampi(int(event.get("zone", 0)), 0, 4)))
			_flight["rest"] = (PI if p == 1 else 0.0) + (PI / 2 if (a & 0x200) != 0 else 0.0)
			return _paced(RISE, _it["speed"])
	return 0


func _aim(p: int, z: int) -> void:
	_it["target"] = DuelGeometry.zone(p, z)
	_it["cell"] = [p, z, _visual.table.field[p][z]]
	_it["age"] = 0.0


func _take_flight(event: Dictionary, texture: Texture2D, from: Vector2, to: Vector2) -> void:
	event["star_tag"] = {}
	_flight = {"tag": event["star_tag"], "texture": texture, "from": from, "to": to, "u": -1.0}


## El motor aun no ha retirado la magia de su casilla.
func _resolving() -> bool:
	var object: Dictionary = _it["object"]
	return is_same(_visual.table.field[_it["p"]][_it["z"]], object) and not object.has("moving") and float(_it["age"]) < PATIENCE


# --- tiempo ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _visual == null: return
	delta = NativeClock.ticks(delta) / NativeClock.HZ * tempo
	_time += delta
	for i in range(_strikes.size() - 1, -1, -1):
		_strikes[i]["age"] += delta / STRIKE
		if _strikes[i]["age"] > 1.0: _strikes.remove_at(i)
	if not _it.is_empty(): _advance(delta)
	if busy() or _drawn: _refresh()


func _advance(delta: float) -> void:
	var active: Dictionary = _visual.active
	_it["age"] += delta * float(_it["speed"])
	match str(_it["kind"]):
		"raigeki":
			if (_it.has("struck") and _strikes.is_empty()) or not _resolving(): _it["idle"] += delta
			if float(_it["idle"]) > STORM_IDLE and _strikes.is_empty(): _it = {}
		"swords":
			var hits := 0
			for i in 3: hits += int(_sword_age(i) >= SWORD_FALL)
			if hits > int(_it["hits"]): Audio.play_sfx(_visual.game + "/voice/internal/attack.wav")
			_it["hits"] = hits
			if _sword_gone() >= 1.0: _it = {}
		"pot":
			_it["spat"] = minf(float(_it["spat"]) + delta / 0.3, 1.0)
			if active.has("pot_tag") and not is_same(active["pot_tag"], _it.get("seen")):
				_it["seen"] = active["pot_tag"]
				_it["spat"] = 0.0
			if not _resolving(): _it["idle"] += delta
			if float(_it["idle"]) > LEAVE: _it = {}
		"heart", "reborn":
			if _it["kind"] == "heart": _beat(delta * float(_it["speed"]))
			if _flight.is_empty():
				# A la espera de que se elija; si el duelo sigue sin ello, ya no vendra.
				var lost := false
				if _it.has("cell"): lost = not is_same(_visual.table.field[_it["cell"][0]][_it["cell"][1]], _it["cell"][2])
				if lost or active.get("mode", "") in ["phase_native", "next_turn", "banner", "attack"]: _it = {}
			elif is_same(active.get("star_tag"), _flight["tag"]):
				_flight["u"] = clampf(_tick() / maxf(float(active["frames"]), 1.0), 0.0, 1.0)
				if _it["kind"] == "reborn": _hold(active)
			elif float(_flight["u"]) >= 0.0:
				_let_go()
				_flight["u"] = 1.0
				_it["idle"] += delta
				if float(_it["idle"]) > (SHED if _it["kind"] == "heart" else LEAVE):
					_it = {}
					_flight = {}


## El motor coloca al monstruo a mitad de la animacion: no se ve en su casilla hasta que termina.
func _hold(event: Dictionary) -> void:
	if not event.get("object_placed", false) or _flight.has("held"): return
	var object: Dictionary = _visual.table.field[int(event["p"]) & 1][clampi(int(event.get("zone", 0)), 0, 4)]
	if object.is_empty(): return
	_flight["held"] = true
	_spend(int(event["p"]) & 1, clampi(int(event.get("zone", 0)), 0, 4), object)
	_visual.table.revision += 1


func _let_go() -> void:
	if _flight.erase("held"):
		_forget(false)
		_visual.table.revision += 1


func _flying() -> bool:
	return not _flight.is_empty() and float(_flight["u"]) >= 0.0


## Lo que queda del efecto mientras se apaga, 1-0.
func _left() -> float:
	return 1.0 - minf(float(_it.get("idle", 0.0)) / LEAVE, 1.0)


# --- piezas ------------------------------------------------------------------------------------

static func _spot(at: Vector2) -> Vector2:
	return DuelCamera.project(at)


func _ring(at: Vector2, radius: float, color: Color, width: float) -> void:
	if radius <= 0.5 or color.a <= 0.0: return
	var points := PackedVector2Array()
	for i in 57: points.append(_spot(at + Vector2.from_angle(i * TAU / 56) * radius))
	_light.draw_polyline(points, Color(color, color.a * 0.1), width * 9.0, true)
	_light.draw_polyline(points, Color(color, color.a * 0.22), width * 4.0, true)
	_light.draw_polyline(points, color, width, true)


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


func _motes(at: Vector2, radius: float, tall: float, color: Color, count: int, power: float, seed_at: int) -> void:
	if power <= 0.0: return
	_rng.seed = seed_at
	for i in count:
		var spot := _spot(at + Vector2.from_angle(_rng.randf() * TAU) * radius * sqrt(_rng.randf()))
		var life := fposmod(_rng.randf() + _time * _rng.randf_range(0.7, 1.5), 1.0)
		_spark(spot - Vector2(0, tall * life), _rng.randf_range(5, 17), Color(color, power * sin(life * PI)))


# --- Raigeki -----------------------------------------------------------------------------------

func _storm() -> float:
	if _it.get("kind", "") != "raigeki": return 0.0
	return minf(float(_it["age"]) / 0.2, 1.0) * (1.0 - smoothstep(STORM_IDLE * 0.4, STORM_IDLE, float(_it["idle"])))


func _zigzag(from: Vector2, to: Vector2) -> PackedVector2Array:
	var path := PackedVector2Array([from, to])
	for k in 5:
		var finer := PackedVector2Array()
		for i in path.size() - 1:
			var step := path[i + 1] - path[i]
			finer.append(path[i])
			finer.append(path[i].lerp(path[i + 1], _rng.randf_range(0.4, 0.6)) + step.orthogonal() * _rng.randf_range(-0.17, 0.17))
		finer.append(to)
		path = finer
	return path


func _bolt(from: Vector2, to: Vector2, width: float, forks: int, power: float) -> void:
	var path := _zigzag(from, to)
	for layer: Array in [[9.0, 0.1, Color(0.15, 0.35, 1.0)], [4.5, 0.28, Color(0.3, 0.6, 1.0)], [2.0, 0.8, Color(0.6, 0.85, 1.0)], [0.9, 1.0, Color.WHITE]]:
		_shine.draw_polyline(path, Color(layer[2], float(layer[1]) * power), width * float(layer[0]), true)
	for i in forks:
		var start := path[_rng.randi_range(6, path.size() - 8)]
		var way := (to - from).normalized().rotated(_rng.randf_range(0.45, 1.0) * (1 if i % 2 == 0 else -1))
		_bolt(start, start + way * from.distance_to(to) * _rng.randf_range(0.16, 0.32), width * 0.42, 0, power)


func _draw_storm() -> void:
	var power := _storm()
	# Los rayos cambian de forma varias veces por segundo.
	_rng.seed = int(_time * 20.0) * 7919
	if power > 0.0:
		for i in 4:
			if _rng.randf() < 0.5: continue
			var x := _rng.randf_range(340, 710)
			_bolt(Vector2(x, 4), Vector2(x + _rng.randf_range(-40, 40), _rng.randf_range(45, 85)), 0.9, 1, power)
		var leap := clampf((float(_it["age"]) - 0.1) / 0.36, 0.0, 1.0)
		if leap > 0.0 and leap < 1.0:
			var glow := sin(leap * PI)
			var sky := Vector2(CENTER.x, 14.0)
			_bolt(_lift(_it["at"], 8.0), sky, 2.0, 4, minf(glow * 1.6, 1.0))
			_blob(_shine, sky, Vector2(420, 130), Color(SKY, 0.8 * glow))
			_blob(_shine, _spot(_it["at"]), Vector2(150, 120), Color(SKY, 0.8 * glow))
	for hit: Dictionary in _strikes:
		var left := _fade(hit["age"], 1.0, 0.45)
		var end := _spot(hit["to"])
		_rng.seed = int(hit["seed"]) + int(float(hit["age"]) * 9.0) * 31
		_bolt(Vector2(lerpf(CENTER.x, end.x, 1.25), -12), end, 3.0, 5, left)
		_blob(_shine, end, Vector2(190, 145), Color(SKY, 0.9 * left))
		_blob(_shine, end, Vector2(64, 48), Color(1, 1, 1, left))


# --- Swords of Revealing Light -----------------------------------------------------------------

func _sword_age(i: int) -> float:
	return float(_it["age"]) - i * SWORD_GAP


func _sword_gone(i := 2) -> float:
	return clampf((_sword_age(i) - SWORD_FALL - SWORD_STAY) / SWORD_FADE, 0.0, 1.0)


func _sword_at(i: int) -> Vector2:
	var y := 198.0 if i == 1 else 202.0
	return Vector2([408.0, 525.0, 642.0][i], y if int(_it["p"]) == 0 else 600.0 - y)


func _draw_sword(i: int) -> void:
	var age := _sword_age(i)
	if age <= 0.0: return
	var fall := minf(age / SWORD_FALL, 1.0)
	var gone := _sword_gone(i)
	var alpha := minf(age / 0.08, 1.0) * (1.0 - gone)
	var foot := _spot(_sword_at(i)) + Vector2(0, 4.0 - 420.0 * (1.0 - fall * fall) - 26.0 * gone * gone)
	var point := func(x: float, y: float) -> Vector2: return foot + Vector2(x, -y) * 1.1
	var solid := alpha * 0.78
	var white := Color(1, 1, 1, alpha)
	var pale := Color(1, 0.95, 0.72, solid)
	var amber := Color(1.0, 0.76, 0.3, solid * 0.85)
	var gold := Color(1.0, 0.72, 0.25, alpha)
	var glow := Color(SUN, 0.5 * alpha)
	if fall < 1.0: _blend(_face, [point.call(-9, 30), point.call(9, 30), point.call(5, 360), point.call(-5, 360)], [glow, glow, Color(SUN, 0), Color(SUN, 0)])
	_blob(_face, point.call(0, 75), Vector2(105, 264), Color(SUN, 0.6 * alpha))
	_blend(_face, [point.call(0, 0), point.call(-9, 24), point.call(-7, 124), point.call(0, 124)], [white, pale, amber, white])
	_blend(_face, [point.call(0, 0), point.call(9, 24), point.call(7, 124), point.call(0, 124)], [white, amber, gold, pale])
	_face.draw_polyline(PackedVector2Array([point.call(-7, 124), point.call(-9, 24), point.call(0, 0), point.call(9, 24), point.call(7, 124)]), Color(1, 0.85, 0.45, alpha), 1.4, true)
	_face.draw_line(point.call(0, 10), point.call(0, 122), white, 2.4, true)
	for side: float in [-1.0, 1.0]:
		var guard := PackedVector2Array()
		for k in 9: guard.append(point.call(side * 30.0 * k / 8.0, 126.0 + 11.0 * k * k / 64.0))
		_face.draw_polyline(guard, gold, 9.0, true)
		_face.draw_polyline(guard, pale, 4.8, true)
		_face.draw_circle(guard[8], 5.0, gold, true, -1.0, true)
	_face.draw_line(point.call(0, 130), point.call(0, 152), gold, 6.6, true)
	for gem: Array in [[127.0, 7.0, gold], [127.0, 4.4, Color(0.45, 0.8, 1.0, alpha)], [156.0, 6.0, gold], [156.0, 3.2, white]]:
		_face.draw_circle(point.call(0, gem[0]), gem[1], gem[2], true, -1.0, true)


func _draw_sword_light(i: int) -> void:
	var t := (_sword_age(i) - SWORD_FALL) / (SWORD_STAY + SWORD_FADE)
	if t < 0.0 or t > 1.0: return
	var at := _sword_at(i)
	_ring(at, 24.0 + 60.0 * (1.0 - (1.0 - t) * (1.0 - t)), Color(SUN, 1.0 - t), 1.8)
	_ring(at, 34.0, Color(SUN, 0.8 * (1.0 - t)), 1.4)
	_blob(_light, _spot(at), Vector2(190, 110), Color(SUN, 0.8 * (1.0 - t)))


# --- Monster Reborn ----------------------------------------------------------------------------

func _ankh(foot: Vector2, size: float, alpha: float) -> void:
	if alpha <= 0.0 or size <= 0.05: return
	var loop := PackedVector2Array()
	for i in 41:
		var f := i / 40.0 * TAU
		loop.append(foot + Vector2(-sin(f) * 24.0 * pow(absf(sin(f / 2.0)), 0.6), -104.0 - 30.0 * (1.0 - cos(f))) * size)
	_blob(_face, foot - Vector2(0, 100) * size, Vector2(300, 330) * size, Color(SUN, 0.45 * alpha))
	for layer: Array in [[15.0, Color(0.35, 0.16, 0.02)], [11.5, Color(0.95, 0.62, 0.16)], [6.5, Color(1.0, 0.86, 0.45)], [2.0, Color(1, 1, 0.9)]]:
		var width := float(layer[0]) * size
		var tone := Color(layer[1], alpha)
		_face.draw_polyline(loop, tone, width, true)
		for arm: Array in [[Vector2(0, -104), Vector2.ZERO], [Vector2(0, -97), Vector2(-46, -97)], [Vector2(0, -97), Vector2(46, -97)]]:
			var a: Vector2 = foot + arm[0] * size
			var b: Vector2 = foot + arm[1] * size
			var way := (b - a).normalized()
			var side := way.orthogonal() * width / 2.0
			b += way * (width - 11.5 * size) * 0.3
			_face.draw_colored_polygon(PackedVector2Array([a + side * 0.75, b + side * 1.35, b - side * 1.35, a - side * 0.75]), tone)


func _soul(f: float) -> Vector2:
	return _spot(_flight["from"]).lerp(_lift(_flight["to"], 45.0), f) + Vector2(10, -85) * sin(f * PI)


func _draw_reborn() -> void:
	var u: float = _flight["u"]
	var to: Vector2 = _flight["to"]
	# El ankh del cementerio se apaga cuando el de la casilla ya ha crecido.
	_ankh(_spot(_flight["from"]) + Vector2(0, 10), 0.95 * ease(minf(u / 0.14, 1.0), 0.4), 1.0 - smoothstep(0.3, 0.42, u))
	var grown := smoothstep(0.5, 0.65, u)
	var foot := _spot(to) + Vector2(0, 8.0 - 42.0 * grown)
	_ankh(foot, minf(1.1 + 0.4 * grown, (foot.y - 6.0) / 170.0), smoothstep(0.32, 0.45, u) * (1.0 - smoothstep(0.8, 0.95, u)))
	if u > 0.16 and u < 0.52:
		var fly := smoothstep(0.18, 0.5, u)
		var quad := Paint.quad(_soul(fly), Vector2(34, 49) * (0.5 + 0.5 * minf((u - 0.16) / 0.08, 1.0)), -0.5 * (1.0 - fly))
		Paint.glow(_face, quad, SUN, 1.5)
		Paint.card(_face, quad, _flight["texture"], Color(1, 0.95, 0.75, 0.7))
	elif u >= 0.52 and u < 1.0:
		var down := smoothstep(0.8, 1.0, u)
		var up := ease(minf((u - 0.52) / 0.14, 1.0), 0.4) * (1.0 - down)
		var quad := _quad({"at": to, "h": 46.0 * up, "pitch": 0.95 * up, "scale": 0.8 + 0.2 * maxf(up, down) + 0.25 * up, "roll": float(_flight["rest"]) * down})
		Paint.glow(_face, quad, SUN, 1.6 * (1.0 - 0.7 * down))
		Paint.card(_face, quad, _flight["texture"], Color(1.0, 0.97, 0.88))


func _draw_reborn_light() -> void:
	var u: float = _flight["u"]
	var from: Vector2 = _flight["from"]
	var to: Vector2 = _flight["to"]
	var here := minf(u / 0.1, 1.0) * (1.0 - smoothstep(0.45, 0.65, u))
	_blob(_light, _spot(from), Vector2(200, 190), Color(SUN, 0.8 * here))
	_ring(from, 46.0, Color(SUN, here), 1.5)
	_column(from, 34.0, 150.0, SUN, 1.2 * here)
	var there := smoothstep(0.35, 0.5, u) * _left()
	_blob(_light, _spot(to), Vector2(260, 170), Color(SUN, 0.6 * there))
	_ring(to, 60.0 + 20.0 * (1.0 - _left()), Color(SUN, there), 1.8)
	_ring(to, 46.0, Color(SUN, there), 1.1)
	_column(to, 50.0, 320.0, SUN, 1.5 * smoothstep(0.48, 0.58, u) * (1.0 - smoothstep(0.82, 1.0, u)))
	var head := smoothstep(0.18, 0.5, u)
	var tail := smoothstep(0.3, 0.62, u)
	if head - tail > 0.02:
		var path := []
		for k in 20: path.append([_soul(lerpf(tail, head, k / 19.0)), 0.3 + 0.7 * k / 19.0, k / 19.0])
		_tube(_light, path, SUN)


# --- Change of Heart ---------------------------------------------------------------------------

## Reloj de la ilustracion partida y de las plumas.
func _beat(step: float) -> void:
	var before: float = _it["splash"]
	if before < 1.0:
		# El duelo espera a la ilustracion, y ella a que se vaya el retrato de Yugi.
		var active: Dictionary = _visual.active
		if active.get("mode", "") == "card_effect" and active.has("spell_tag"):
			active["frames"] = maxi(int(active["frames"]), int(_tick()) + _paced(int(ceil((1.0 - before) * SPLASH * 30.0 * 0.9)), _it["speed"]))
		elif before <= 0.0:
			_it["splash"] = 1.0    # se salto con un clic: ya no entra
			return
		else: step *= 4.0          # el duelo sigue: lo que quede se apaga deprisa
		if before <= 0.0 and float(_it["age"]) < 3.0 and _visual.overlays.any(func(over): return over.event.get("mode", "") == "portrait_native"): return
	_it["splash"] = minf(before + step / SPLASH, 1.0)
	if before < CLASH and float(_it["splash"]) >= CLASH: Audio.play_sfx(_visual.game + "/voice/internal/attack.wav")
	if _flying() and float(_flight["u"]) > OPENS: _it["shed"] = minf(float(_it["shed"]) + step / SHED, 1.0)


func _splashing() -> bool:
	return _it.get("kind", "") == "heart" and float(_it["splash"]) > 0.0 and float(_it["splash"]) < 1.0


## Cuanto se ve la ilustracion: entra, aguanta y se deshace en luz.
func _splash_power() -> float:
	var t: float = _it["splash"]
	return smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.8, 1.0, t))


## Latido, 0-1: dos golpes despues del choque.
func _pulse() -> float:
	var t: float = _it["splash"]
	return maxf(sin(clampf((t - 0.36) / 0.16, 0.0, 1.0) * PI), sin(clampf((t - 0.56) / 0.16, 0.0, 1.0) * PI))


func _splash_size() -> float:
	var t: float = _it["splash"]
	return 318.0 * (1.0 + 0.04 * _pulse() + 0.2 * smoothstep(0.78, 1.0, t))


func _change_art() -> Dictionary:
	var texture := CardDB.card_texture(Change.CARD)
	return {} if texture == null else {"texture": texture, "art": ART[int(texture.has_meta("enlarged"))]}


func _draw_splash() -> void:
	var card := _change_art()
	if card.is_empty(): return
	var t: float = _it["splash"]
	var power := _splash_power()
	var size := _splash_size()
	var gap := 118.0 * (1.0 - ease(clampf(t / CLASH, 0.0, 1.0), 2.2))
	for side in 2:
		_blob(_face, SPLASH_AT + Vector2(-1.0 if side == 0 else 1.0, 0) * (gap + size * 0.2), Vector2(size * 0.95, size * 1.15), Color(Change.NIGHT if side == 0 else Change.DAWN, 0.5 * power))
	Change.splash(_face, card["texture"], card["art"], SPLASH_AT, size, gap, power, _time)
	if t > CLASH: Change.heart(_face, card["texture"], card["art"], SPLASH_AT + (Change.HEART - Vector2(0.5, 0.5)) * size, size, 1.0 + 0.45 * _pulse(), power)


## Destello del choque y onda del latido.
func _draw_splash_shine() -> void:
	var t: float = _it["splash"]
	var size := _splash_size()
	var flash := (1.0 - smoothstep(CLASH, CLASH + 0.2, t)) if t >= CLASH else 0.0
	if flash > 0.0:
		_tube(_shine, [[SPLASH_AT - Vector2(0, size * 0.62), 0.1, 0.0], [SPLASH_AT - Vector2(0, size * 0.3), 1.3 * flash, flash], [SPLASH_AT + Vector2(0, size * 0.3), 1.3 * flash, flash], [SPLASH_AT + Vector2(0, size * 0.62), 0.1, 0.0]], Color(1.0, 0.88, 0.75))
		_blob(_shine, SPLASH_AT, Vector2(size * 1.3, size * 0.5), Color(1.0, 0.8, 0.7, 0.6 * flash))
	var heart := SPLASH_AT + (Change.HEART - Vector2(0.5, 0.5)) * size
	var power := _splash_power()
	_blob(_shine, heart, Vector2(80, 70) * (1.0 + 0.7 * _pulse()), Color(Change.ROSE, power * (0.2 + 0.5 * _pulse())))
	for start: float in [0.38, 0.58]:
		var wave := clampf((t - start) / 0.28, 0.0, 1.0)
		if wave > 0.0 and wave < 1.0: _shine.draw_arc(heart, 16.0 + 110.0 * ease(wave, 0.5), 0, TAU, 64, Color(1.0, 0.55, 0.6, 0.7 * (1.0 - wave) * power), 2.0, true)


## Postura del monstruo arrastrado en el momento `u` del vuelo.
func _carried(u: float) -> Dictionary:
	var f := smoothstep(0.2, 0.74, u)
	return {"at": (_flight["from"] as Vector2).lerp(_flight["to"], f), "h": 52.0 * smoothstep(0.02, 0.24, u) * (1.0 - smoothstep(0.7, 0.92, u)), "scale": 1.0,
		"roll": lerpf(float(_flight["roll"]), float(_flight["rest"]), f)}


## Cuanto estan cerradas las alas: 0 abiertas, 1 abrazan la carta.
func _hug(u: float) -> float:
	return smoothstep(0.02, 0.26, u) * (1.0 - smoothstep(0.68, 0.9, u))


func _draw_wings(card: Dictionary, quad: PackedVector2Array, grown: float, hug: float, alpha: float) -> void:
	var size := lerpf(210.0, 176.0, hug) * (0.35 + 0.65 * grown)
	var turn := lerpf(0.12 + 0.13 * sin(_time * 3.2), 2.5, hug) + 1.1 * (1.0 - grown)
	for side in 2: Change.wing(_face, card["texture"], card["art"], side, _middle(quad) + Vector2(0, 4), size, turn, alpha)


func _draw_change() -> void:
	if _splashing(): _draw_splash()
	var card := _change_art()
	if card.is_empty() or not _it.has("target"): return
	var quad: PackedVector2Array
	var face: Texture2D
	var grown := ease(clampf(float(_it["age"]) / 0.35, 0.0, 1.0), 0.35)
	var hug := 0.0
	if _flying():
		var u: float = _flight["u"]
		quad = _quad(_carried(u))
		face = _flight["texture"]
		hug = _hug(u)
		if u < 1.0: Paint.shade(_face, _quad({"at": _carried(u)["at"], "roll": _carried(u)["roll"]}), Vector2(3, 6), 0.5)
	else:
		var object: Dictionary = _it["cell"][2]
		var p: int = _it["cell"][0]
		if int(object.get("card", -1)) < 0: return
		quad = _quad({"at": _it["target"], "roll": (PI if p == 1 else 0.0) + (PI / 2 if bool(object.get("defense", false)) else 0.0)})
		face = _card_texture(int(object["card"]), bool(object.get("face", true)))
	var alpha := _left() * minf(grown * 1.4, 1.0)
	var heart := _middle(quad)
	for side in 2: _blob(_face, heart + Vector2(-46 if side == 0 else 46, -14) * (1.0 - 0.6 * hug), Vector2(170, 180), Color(Change.NIGHT if side == 0 else Change.DAWN, (0.6 if side == 0 else 0.34) * alpha))
	# Detras de la carta mientras estan abiertas; por delante cuando la abrazan.
	if hug < 0.5: _draw_wings(card, quad, grown, hug, alpha)
	if not _flying() or float(_flight["u"]) < 1.0:
		Paint.glow(_face, quad, ROSE, 1.2 * alpha)
		Paint.card(_face, quad, face)
	else:
		# Ya esta en su casilla: se repinta para que las alas queden detras mientras se apagan.
		if alpha > 0.01: Paint.card(_face, quad, face)
	if hug >= 0.5: _draw_wings(card, quad, grown, hug, alpha)
	_draw_feathers()


## Plumas: unas pocas por el camino y una rafaga al abrirse las alas.
func _draw_feathers() -> void:
	if not _flying(): return
	var u: float = _flight["u"]
	_rng.seed = 23
	for i in 10:
		var born := 0.26 + 0.045 * i
		var drop := _rng.randf_range(-26, 26)
		var turn := _rng.randf() * TAU
		var size := _rng.randf_range(6.0, 9.0)
		var life := clampf((u - born) / 0.34, 0.0, 1.0)
		if life <= 0.0 or life >= 1.0: continue
		var from := _middle(_quad(_carried(born)))
		Change.feather(_face, from + Vector2(drop + 10.0 * sin(life * 7.0 + i), 46.0 * life + drop * 0.4), size, turn + life * 2.5, i % 2 == 0, sin(life * PI) * _out())
	var shed: float = _it["shed"]
	if shed <= 0.0 or shed >= 1.0: return
	var middle := _spot(_flight["to"])
	for i in 22:
		var way := Vector2.from_angle(_rng.randf() * TAU) * Vector2(1.0, 0.72)
		var reach := _rng.randf_range(45.0, 125.0)
		var turn := _rng.randf() * TAU
		var size := _rng.randf_range(6.5, 11.0)
		var sway := _rng.randf() * TAU
		var place := middle + way * reach * ease(shed, 0.28) + Vector2(9.0 * sin(shed * 6.0 + sway), 46.0 * shed * shed - 8.0)
		Change.feather(_face, place, size, turn + shed * 2.2 * (1 if i % 2 == 0 else -1), i % 2 == 0, smoothstep(0.0, 0.08, shed) * (1.0 - smoothstep(0.5, 1.0, shed)))


func _out() -> float:
	return 1.0 - smoothstep(0.9, 1.0, float(_flight["u"]))


func _draw_change_light() -> void:
	if not _it.has("target"): return
	var u := maxf(float(_flight.get("u", 0.0)), 0.0)
	var from := (1.0 - smoothstep(0.3, 0.6, u)) * minf(float(_it["age"]) / 0.25, 1.0)
	_ring(_it["target"], 56.0, Color(ROSE, from), 1.5)
	if not _flying(): return
	var to: Vector2 = _flight["to"]
	var there := smoothstep(0.3, 0.6, u) * _left()
	_ring(to, 56.0 + 30.0 * (1.0 - _left()), Color(SUN.lerp(DUSK.lightened(0.3), 0.4), there), 1.7)
	_blob(_light, _spot(to) - Vector2(50, 0), Vector2(200, 170), Color(Change.NIGHT, 0.7 * there))
	_blob(_light, _spot(to) + Vector2(50, 0), Vector2(200, 170), Color(Change.DAWN, 0.5 * there))
	_column(to, 46.0, 190.0, SUN, 0.9 * smoothstep(0.74, 0.92, u) * _left())


# --- Pot of Greed ------------------------------------------------------------------------------

func _laughing() -> float:
	return smoothstep(POT_RISE, POT_RISE + 0.1, float(_it["age"]))


## Cuanto se eleva la olla sobre su carta; del lado de Yugi, sin salirse por arriba.
func _height() -> float:
	return minf(96.0, _spot(_it["at"]).y - 92.0)


func _pot_place() -> Vector2:
	var rise := ease(clampf(float(_it["age"]) / POT_RISE, 0.0, 1.0), 0.4)
	return _spot(_it["at"]) - Vector2(0, _height() * rise + absf(sin(_time * 13.0)) * 5.0 * _laughing() - 9.0 * sin(float(_it["spat"]) * PI))


func _mouth() -> Vector2:
	return _spot(_it["at"]) - Vector2(0, _height() + POT_SIZE.y * 0.45)


func _pot_points(shape: Array, size: Vector2, shift := 0.0) -> PackedVector2Array:
	var at := _pot_place()
	var tilt := 0.07 * sin(_time * 13.0) * _laughing()
	var out := PackedVector2Array()
	for i in range(0, shape.size(), 2): out.append(at + ((Vector2(shape[i], shape[i + 1] + shift) - Vector2(0.5, 0.5)) * size).rotated(tilt))
	return out


static func _pot_uvs(shape: Array, art: Rect2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in range(0, shape.size(), 2): out.append(art.position + Vector2(shape[i], shape[i + 1]) * art.size)
	return out


func _draw_pot() -> void:
	var texture := CardDB.card_texture(POT_CARD)
	if texture == null: return
	var alpha := _left()
	var spit := sin(float(_it["spat"]) * PI)
	var size := POT_SIZE * (0.15 + 0.85 * ease(clampf(float(_it["age"]) / POT_RISE, 0.0, 1.0), 0.4)) * Vector2(1.0 + 0.16 * spit, 1.0 - 0.16 * spit)
	var art: Rect2 = ART[int(texture.has_meta("enlarged"))]
	var tint := PackedColorArray([Color(1, 1, 1, alpha)])
	var body := _pot_points(POT, size)
	var edge := body.duplicate()
	edge.append(body[0])
	_face.draw_polyline(edge, Color(SUN, 0.3 * alpha), 9.0, true)
	_face.draw_polygon(body, tint, _pot_uvs(POT, art), texture)
	_face.draw_polyline(edge, Color(0.03, 0.04, 0.1, alpha), 3.0, true)
	# La mandibula baja y sube: se rie.
	var open := 0.055 * maxf(sin(_time * 26.0), 0.0) * _laughing() + 0.05 * spit
	if open < 0.004: return
	var bite := JAW.slice(0, BITE * 2)
	var top := _pot_points(bite, size)
	var low := _pot_points(bite, size, open)
	for i in BITE - 1: Paint.fill(_face, PackedVector2Array([top[i], top[i + 1], low[i + 1], low[i]]), Color(0.1, 0.0, 0.02, alpha))
	_face.draw_polygon(_pot_points(JAW, size, open), tint, _pot_uvs(JAW, art), texture)


func _draw_pot_light() -> void:
	var alpha := _left()
	var at: Vector2 = _it["at"]
	_ring(at, 62.0, Color(JADE, alpha), 1.8)
	_ring(at, 46.0, Color(JADE, 0.7 * alpha), 1.2)
	_blob(_light, _spot(at), Vector2(300, 190), Color(JADE, 0.55 * alpha))
	var open := _laughing() * alpha
	if open <= 0.0: return
	var mouth := _mouth()
	_blob(_light, mouth, Vector2(340, 300), Color(SUN, (0.45 + 0.35 * sin(float(_it["spat"]) * PI)) * open))
	_rng.seed = 3
	for i in 16:
		var way := Vector2.from_angle(-PI / 2 + _rng.randf_range(-1.1, 1.1) + 0.06 * sin(_time * 3.0 + i))
		var side := way.orthogonal() * _rng.randf_range(3, 11)
		var far := _rng.randf_range(110, 240)
		_blend(_light, [mouth, mouth + way * far + side, mouth + way * far - side], [Color(SUN, 0.5 * open), Color(SUN, 0), Color(SUN, 0)])


# --- dibujo ------------------------------------------------------------------------------------

## Cuanto oscurece la mesa el efecto en curso.
func _dark() -> float:
	match str(_it.get("kind", "")):
		"raigeki": return 0.5 * _storm()
		"swords": return 0.34 * minf(float(_it["age"]) / 0.2, 1.0) * (1.0 - _sword_gone())
		"pot": return 0.3 * minf(float(_it["age"]) / POT_RISE, 1.0) * _left()
		"heart":
			if _splashing(): return 0.62 * _splash_power()
			return 0.36 * minf(float(_flight["u"]) / 0.15, 1.0) * _left() if _flying() else 0.0
		"reborn": return 0.42 * minf(float(_flight["u"]) / 0.15, 1.0) * (1.0 - smoothstep(0.85, 1.0, float(_flight["u"]))) if _flying() else 0.0
	return 0.0


func _draw() -> void:
	var dark := _dark()
	if dark > 0.0: draw_rect(Rect2(DuelGeometry.FIELD_X, 0, 570, 600), Color(0.0, 0.0, 0.05, dark))


func _draw_light() -> void:
	for hit: Dictionary in _strikes: _ring(hit["to"], 30.0 + 75.0 * ease(float(hit["age"]), 0.4), Color(SKY, 1.0 - float(hit["age"])), 1.8)
	match str(_it.get("kind", "")):
		"raigeki":
			_blob(_light, _spot(Vector2(CENTER.x, 190.0 if int(_it["p"]) == 0 else 410.0)), Vector2(720, 300), Color(0.15, 0.35, 1.0, 0.4 * _storm()))
			_ring(_it["at"], 52.0, Color(SKY, _storm()), 1.6)
		"swords":
			for i in 3: _draw_sword_light(i)
		"reborn":
			if _flying(): _draw_reborn_light()
		"heart": _draw_change_light()
		"pot": _draw_pot_light()


func _draw_face() -> void:
	match str(_it.get("kind", "")):
		"swords":
			for i in 3: _draw_sword(i)
		"reborn":
			if _flying(): _draw_reborn()
		"heart": _draw_change()
		"pot": _draw_pot()


func _draw_shine() -> void:
	_draw_storm()
	match str(_it.get("kind", "")):
		"raigeki": _motes(Vector2(CENTER.x, 210.0 if int(_it["p"]) == 0 else 390.0), 190.0, 60.0, SKY, 30, _storm(), 31)
		"swords":
			for i in 3:
				var t := (_sword_age(i) - SWORD_FALL) / 0.25
				if t > 0.0 and t < 1.0: _blob(_shine, _spot(_sword_at(i)), Vector2(150, 80), Color(1, 1, 0.85, 1.0 - t))
			_motes(Vector2(CENTER.x, _sword_at(0).y), 160.0, 90.0, SUN, 36, smoothstep(0.1, 0.3, float(_it["age"])) * (1.0 - _sword_gone()), 5)
		"reborn":
			if _flying(): _motes(_flight["to"], 56.0, 190.0, SUN, 40, smoothstep(0.4, 0.5, float(_flight["u"])) * _left(), 9)
		"heart":
			if _splashing(): _draw_splash_shine()
			if _flying():
				var at: Vector2 = _carried(_flight["u"])["at"]
				_motes(at, 76.0, 110.0, SUN, 14, 0.9 * _left(), 5)
				_motes(at, 76.0, 110.0, DUSK.lightened(0.25), 14, 0.9 * _left(), 6)
		"pot":
			_motes(_it["at"], 70.0, 110.0, JADE, 18, 0.8 * _left(), 4)
			_motes((_it["at"] as Vector2) - Vector2(0, 60), 90.0, 130.0, SUN, 24, _laughing() * _left(), 14)
