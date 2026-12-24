extends "res://scenes/duel/duel_fx_layer.gd"
## Fusion moderna (LauncherSettings.fusion_style; no existe en el original; Yugi y Kaiba): los
## materiales se levantan, giran sobre un remolino con sus colores, se derriten en uno solo y la
## silueta se rompe para enseñar al monstruo nuevo, que espera en una esfera hasta saber su sitio.
##
## La presentacion avisa con on_fusion (ver _notice) y marca con "fusion_tag" la fusion y la
## entrada del monstruo: aqui solo se dibujan, con los tics de esos eventos.

const VIOLET := Color(0.72, 0.36, 1.0)
const CARD := Vector2(112, 161)
const RISE := 0.22
const JOIN := 0.3                  # de su sitio al remolino
const LOST := 6.0                  # material que nadie funde
const SETTLE := 0.75
const TAKE_TICKS := 9
## Tramos de la fusion, en tics: giran, se derriten, silueta, revelado (con fusion2.wav) y esfera.
const MELT := 45.0
const BLANK := 78.0
const REVEAL := 96.0
const SHRINK := 114.0
const FUSE_TICKS := 122
const DROP := 7.0                  # entrada: sale de la esfera y cae
const IMPACT := 13.0
const LAND_TICKS := 26

const TEXT := {"s": "Material", "e": "Material", "f": "Matériau", "g": "Material", "i": "Materiale", "j": "素材"}

var seal: Node2D                   # duel_ritual_seal.gd
## [nodo, opacidad] de lo que estorba mientras giran: barra de fases y cifras de la mesa.
var stage: Array = []

var _marks: Array = []             # {p, object, texture, color, rise, leaving, quad}
var _orbit: Array = []             # {texture, color, from, age}
var _state := ""                   # "", "spin", "fuse", "orb" o "fall"
var _tag: Dictionary = {}          # del evento que se esta dibujando
var _seen: Dictionary = {}
var _clock := 0.0                  # del tramo
var _time := 0.0
var _spin := 0.0
var _speed := 1.5
var _whirl := 0.0                  # fuerza del remolino
var _veil := 0.0                   # cuanto se aparta lo demas
var _total := 0
var slam: Node                     # duel_slam.gd: el temblor al caer
var _born := {}                    # {texture, color, p, at, cell, roll, rest, hit, event}
var _after := {}
var _tones: Array = [VIOLET, GOLD] # de los dos brazos del remolino


func _init() -> void:
	super()
	name = "FusionFx"


func setup(visual: Node2D) -> void:
	_visual = visual
	_visual.on_fusion = _notice
	reset()


func reset() -> void:
	if _visual != null:
		for mark: Dictionary in _marks: _visual.put_down(mark["object"])
		_forget(false)
	_marks.clear()
	_orbit.clear()
	_state = ""
	_tag = {}
	_seen = {}
	_whirl = 0.0
	_total = 0
	_born = {}
	_after = {}
	_set_veil(0.0)
	if seal != null: seal.clear()
	_refresh()


func busy() -> bool:
	return _state != "" or _whirl > 0.0 or _veil > 0.0 or not _marks.is_empty() or not _after.is_empty()


func _set_veil(value: float) -> void:
	if value == _veil and value == 0.0: return
	_veil = value
	for entry: Array in stage:
		if is_instance_valid(entry[0]): entry[0].modulate.a = lerpf(1.0, entry[1], value)


# --- avisos de la presentacion -----------------------------------------------------------------

## "total": el dialogo pide `count` materiales. "mark": material elegido. "clear": se cancela.
## "take": el motor lo retira. "fuse" y "land": tics de la fusion y de la entrada.
func _notice(what: String, p: int, object: Dictionary, count: int) -> int:
	match what:
		"total": _total = count
		"mark": _mark(p, object)
		"clear":
			_total = 0
			for mark: Dictionary in _marks: mark["leaving"] = true
		"take":
			_take(p, object)
			return TAKE_TICKS
		"fuse": return FUSE_TICKS
		"land": return LAND_TICKS
	return 0


func _mark(p: int, object: Dictionary) -> Dictionary:
	if object.is_empty() or int(object.get("card", -1)) < 0: return {}
	for mark: Dictionary in _marks:
		if is_same(mark["object"], object):
			mark["leaving"] = false
			return mark
	var slot := _slot(p, object)
	if slot.is_empty(): return {}
	var face := p == 0 or bool(_visual.hand_face_up(1)) if slot[0] else bool(object.get("face", false))
	var mark := {"p": p, "object": object, "texture": _card_texture(int(object["card"]), face), "color": _tone(int(object["card"]), face), "rise": 0.0, "leaving": false}
	mark["quad"] = _mark_quad(mark, slot)
	_marks.append(mark)
	_visual.offered.append(object)
	_visual.table.revision += 1
	Audio.play_sfx(_visual.game + "/voice/internal/card_move.wav")
	return mark


func _take(p: int, object: Dictionary) -> void:
	var mark := _mark(p, object)
	if mark.is_empty(): return
	var card := int(object["card"])
	_orbit.append({"texture": CardDB.card_texture(card), "color": _tone(card), "from": mark["quad"], "age": 0.0})
	_marks.erase(mark)
	var slot := _slot(p, object)
	_spend(p, -1 if slot[0] else int(slot[1]), object)
	_total = 0
	if _state in ["", "orb", "fall"]:
		_state = "spin"
		_clock = 0.0
		_spin = 0.0
		_speed = 1.5


## [en la mano, posicion] de una carta, o [].
func _slot(p: int, object: Dictionary) -> Array:
	for hand: bool in [true, false]:
		var cards: Array = _visual.table.hand[p] if hand else _visual.table.field[p]
		for i in cards.size():
			if is_same(cards[i], object): return [hand, i]
	return []


func _mark_quad(mark: Dictionary, slot: Array) -> PackedVector2Array:
	var k := smoothstep(0.0, 1.0, float(mark["rise"]))
	var p: int = mark["p"]
	var float_by := 1.5 * sin(_time * 3.0 + int(slot[1]))
	if slot[0]:
		var at: Vector2 = _visual.hand_positions.get(p * 256 + int(slot[1]), DuelGeometry.hand(p, slot[1], _visual.table.hand[p].size()))
		var pose := DuelGeometry.hand_pose(at) if not DuelGeometry.hand_style.is_empty() else [1.0, 0.0]
		at.y += (16.0 + float_by) * k * (1 if p == 1 else -1)
		return _hand_quad(at, DuelGeometry.HAND_SIZE * float(pose[0]), float(pose[1]) + (PI if p == 1 else 0.0))
	var roll := PI if p == 1 else 0.0
	if mark["object"].get("defense", false): roll += PI / 2.0
	return _quad({"at": DuelGeometry.zone(p, slot[1]), "h": (24.0 + float_by) * k, "pitch": 0.25 * k, "roll": roll})


# --- tiempo ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _visual == null or seal == null: return
	# Al ritmo de la simulacion, como el resto del duelo.
	delta = NativeClock.ticks(delta) / NativeClock.HZ
	_time += delta
	_clock += delta
	_watch()
	for i in range(_marks.size() - 1, -1, -1):
		var mark: Dictionary = _marks[i]
		var slot := _slot(mark["p"], mark["object"])
		mark["rise"] = move_toward(mark["rise"], 0.0 if mark["leaving"] else 1.0, delta / RISE)
		if slot.is_empty() or (mark["leaving"] and mark["rise"] <= 0.0):
			_marks.remove_at(i)
			_visual.put_down(mark["object"])
		else: mark["quad"] = _mark_quad(mark, slot)
	_forget(_state in ["spin", "fuse"])
	for card: Dictionary in _orbit: card["age"] += delta
	if _state == "spin" and _clock > LOST: _leave()
	var fast := 1.5
	match _state:
		"spin": fast = 3.5
		"fuse": fast = lerpf(4.0, 14.0, clampf(_tick() / BLANK, 0.0, 1.0)) if _tick() < REVEAL else 4.0
	_speed = move_toward(_speed, fast, delta * 12.0)
	_spin += _speed * delta
	_whirl = move_toward(_whirl, {"spin": 1.0, "fuse": 1.0 if _tick() < REVEAL else 0.55, "orb": 0.35}.get(_state, 0.0), delta * 2.5)
	_set_veil(move_toward(_veil, 1.0 if _state in ["spin", "fuse"] else 0.0, delta * 5.0))
	if not _after.is_empty():
		_after["age"] += delta
		if _after["age"] > SETTLE: _after = {}
	if busy() or _drawn:
		_draw_on_stone()
		_refresh()


func _watch() -> void:
	var active: Dictionary = _visual.active
	if active.has("fusion_tag") and not is_same(active["fusion_tag"], _seen):
		_seen = active["fusion_tag"]
		_tag = _seen
		_clock = 0.0
		if active["mode"] == "fusion": _fuse(active)
		else: _fall_from_orb(active)
	match _state:
		"fuse":
			if not is_same(active.get("fusion_tag"), _tag):
				_state = "orb"
				_orbit.clear()
		"fall":
			if not is_same(active.get("fusion_tag"), _tag):
				if not _born["hit"]: _hit()
				_leave()
			elif not _born["hit"] and _tick() >= IMPACT: _hit()
		"orb":
			# La entrada llega tras elegir la postura; si empieza otra fase, ya no vendra.
			if active.get("mode", "") in ["phase_native", "next_turn", "banner"]: _leave()


func _leave() -> void:
	_state = ""
	_orbit.clear()
	_born = {}


func _fuse(event: Dictionary) -> void:
	_state = "fuse"
	var card := int(event.get("card", -1))
	_born = {"texture": CardDB.card_texture(card), "color": _tone(card)}
	if _orbit.is_empty():
		for id: Variant in event.get("materials", []):
			_orbit.append({"texture": CardDB.card_texture(int(id)), "color": _tone(int(id)), "from": Paint.quad(_heart(), CARD * 0.1, 0.0), "age": 0.0})


func _fall_from_orb(event: Dictionary) -> void:
	_state = "fall"
	var p: int = event["p"]
	var z := clampi(int(event.get("zone", 0)), 0, 4)
	var card := int(event.get("card", -1))
	var roll := PI if p == 1 else 0.0
	_born = {"texture": CardDB.card_texture(card), "color": _tone(card), "z": z, "card": card, "p": p, "goal": DuelGeometry.zone(p, z), "cell": seal.cell(p, z),
		"roll": roll, "rest": roll + (PI / 2.0 if (int(event.get("a", 0)) & 0x200) != 0 else 0.0), "event": event, "hit": false}


func _hit() -> void:
	_born["hit"] = true
	if slam != null: slam.hit(_born["p"], _born["z"], _born["card"], true)
	_born["event"].erase("hide")   # la carta de la mesa ya puede verse
	_visual.table.revision += 1
	_after = {"goal": _born["goal"], "cell": _born["cell"], "color": _born["color"], "p": _born["p"], "age": 0.0, "seed": randi()}
	Audio.play_sfx(_visual.game + "/voice/internal/card_move.wav")


# --- dibujo en la piedra -----------------------------------------------------------------------

func _draw_on_stone() -> void:
	seal.marks = []
	seal.waves = []
	seal.spin = _time * 0.5
	var dark := 0.55 * _whirl
	for mark: Dictionary in _marks:
		var slot := _slot(mark["p"], mark["object"])
		if not slot.is_empty() and not slot[0]: seal.marks.append([seal.cell(mark["p"], slot[1]), mark["color"], mark["rise"]])
		dark = maxf(dark, 0.12 * _marks.size() * float(mark["rise"]))
	if not _after.is_empty():
		var t: float = _after["age"] / SETTLE
		var run := 1.0 - (1.0 - t) * (1.0 - t)
		var side := 1 if _after["p"] == 0 else -1
		seal.waves.append([_after["cell"], lerpf(30.0, 215.0, run), _after["color"], 0.8 * (1.0 - t), side])
		if run > 0.2: seal.waves.append([_after["cell"], lerpf(30.0, 170.0, (run - 0.2) / 0.8), VIOLET, 0.5 * (1.0 - t), side])
	seal.dark = dark
	var tones := _orbit_tones()
	var close := smoothstep(MELT, BLANK, _tick()) if _state == "fuse" else 1.0 if _state in ["orb", "fall", ""] else 0.0
	seal.whirl(tones[0], tones[1], VIOLET, _spin * 0.45, lerpf(2.2, 4.2, close), lerpf(470.0, 520.0, close), _whirl)
	seal.refresh()


func _orbit_tones() -> Array:
	if not _orbit.is_empty(): _tones = [_orbit[0]["color"], _orbit[-1]["color"] if _orbit.size() > 1 else VIOLET]
	return _tones


# --- dibujo en el aire -------------------------------------------------------------------------

## Centro del remolino en el aire.
static func _heart() -> Vector2:
	return DuelCamera.project(Vector2(525, 300)) - Vector2(0, 18)


## Cuanto se han derretido los materiales, 0-1.
func _melted() -> float:
	return clampf((_tick() - MELT) / (BLANK - MELT), 0.0, 1.0) if _state == "fuse" else 0.0


func _spot(i: int, back := 0.0) -> Vector2:
	var shrink := 1.0 - 0.6 * smoothstep(0.0, 1.0, _melted())
	return _heart() + Vector2.from_angle(_angle(i) - back) * Vector2(122, 74) * shrink


func _angle(i: int) -> float:
	return PI + _spin + i * TAU / maxi(_orbit.size(), 2)


func _orbit_quad(i: int, back := 0.0) -> PackedVector2Array:
	var angle := _angle(i) - back
	var quad := Paint.quad(_spot(i, back), CARD * (1.0 + 0.16 * sin(angle)), 0.34 * cos(angle))
	var join := clampf(float(_orbit[i]["age"]) / JOIN, 0.0, 1.0)
	return _between(_orbit[i]["from"], quad, smoothstep(0.0, 1.0, join)) if join < 1.0 else quad


func _sweep() -> float:
	return clampf((_speed - 1.5) * 0.5, 0.0, 2.3) * (1.0 - _melted())


func _spinning() -> bool:
	return _state in ["spin", "fuse"] and not _orbit.is_empty() and (_state == "spin" or _tick() < BLANK)


func _draw() -> void:
	if _state == "fall" and not _born.is_empty() and _tick() > IMPACT - DROP:
		var pose := _fall()
		Paint.shade(self, _quad(pose.merged({"h": 0.0}, true)), Vector2(2, 4), 0.6 * clampf(float(pose["h"]) / 20.0, 0.0, 1.0))


func _draw_light() -> void:
	var heart := _heart()
	for mark: Dictionary in _marks: _blob(_light, _middle(mark["quad"]), Vector2(190, 210), Color(mark["color"], 0.6 * float(mark["rise"])))
	if _spinning():
		var sweep := _sweep()
		for i in _orbit.size():
			var color: Color = _orbit[i]["color"]
			var seen := clampf(float(_orbit[i]["age"]) / JOIN, 0.0, 1.0)
			if sweep > 0.1 and seen >= 1.0:
				for thin: float in [1.0, 2.6]:
					var run: Array = []
					for k in 48:
						var u := k / 47.0
						run.append([_spot(i, sweep * (1.0 - u)), lerpf(1.1, 3.5, u * u) / thin, u * u * minf(sweep, 1.0)])
					_tube(_light, run, color)
			_blob(_light, _middle(_orbit_quad(i)), Vector2(210, 230), Color(color, 0.8 * seen * (1.0 - _melted())))
	if _state == "fuse":
		var tick := _tick()
		if tick >= BLANK - 8.0 and tick < REVEAL:
			_rays(heart, 20, 110, 230, Color(0.9, 0.7, 1.0, 0.8 * smoothstep(BLANK - 8.0, BLANK, tick)))
			_blob(_light, heart, Vector2(380, 420), Color(0.85, 0.6, 1.0, 0.9 * smoothstep(BLANK - 8.0, BLANK, tick)))
		elif tick >= REVEAL:
			var power := 1.0 - smoothstep(SHRINK, FUSE_TICKS, tick)
			_rays(heart, 34, 120, 300, Color(VIOLET.lightened(0.4), 0.8 * power))
			_blob(_light, heart, Vector2(420, 420), Color(VIOLET, 0.8 * power))
	if _state == "fall" and _tick() > 2.0: _blob(_light, _middle(_fall_quad()), Vector2(200, 230), Color(_born["color"], 0.6))


func _rays(heart: Vector2, count: int, near: float, far: float, color: Color) -> void:
	_rng.seed = 12
	var clear := Color(VIOLET, 0)
	for i in count:
		var angle := _rng.randf() * TAU + _time * 0.4
		var reach := _rng.randf_range(near, far)
		var wide := _rng.randf_range(0.015, 0.065)
		_blend(_light, [heart, heart + Vector2.from_angle(angle - wide) * reach, heart + Vector2.from_angle(angle + wide) * reach], [color, clear, clear])


func _draw_face() -> void:
	for mark: Dictionary in _marks:
		Paint.glow(_face, mark["quad"], GOLD, mark["rise"])
		Paint.card(_face, mark["quad"], mark["texture"])
		Paint.glow(_face, mark["quad"], GOLD, 0.45 * float(mark["rise"]))
	if _spinning(): _draw_orbit()
	if _state == "fuse": _draw_birth(_tick())
	if _state == "fall":
		var quad := _fall_quad()
		var power := 1.0 if not _born["hit"] else _fade(_after.get("age", 1.0), 0.2)
		Paint.glow(_face, quad, VIOLET, 1.2 * power)
		Paint.card(_face, quad, _born["texture"])
		Paint.glow(_face, quad, VIOLET, 0.5 * power)
	var mine := _marks.filter(func(mark: Dictionary) -> bool: return mark["p"] == 0 and not mark["leaving"])
	if _total > 1 and not mine.is_empty():
		_draw_count(TEXT.get(Assets.lang, TEXT["e"]), mini(mine.size(), _total), _total, _above(Vector2(525, 300), 180.0), VIOLET.lightened(0.2), mine[0]["rise"])


func _draw_orbit() -> void:
	var melted := _melted()
	var order := range(_orbit.size())
	order.sort_custom(func(a: int, b: int) -> bool: return sin(_angle(a)) < sin(_angle(b)))
	if melted > 0.0:
		for i: int in order: _draw_melting(i, melted)
		return
	var sweep := _sweep()
	for i: int in order:
		var color: Color = _orbit[i]["color"]
		if sweep > 0.3 and float(_orbit[i]["age"]) > JOIN:
			for k in 6: Paint.card(_face, _orbit_quad(i, sweep * 0.42 * (1.0 - k / 6.0)), _orbit[i]["texture"], Color(color.lightened(0.5), 0.07 + 0.05 * k))
	for i: int in order:
		var quad := _orbit_quad(i)
		var color: Color = _orbit[i]["color"]
		Paint.glow(_face, quad, color, 1.0)
		Paint.card(_face, quad, _orbit[i]["texture"])
		Paint.glow(_face, quad, color, 0.4)


## La carta se retuerce hacia el centro y termina en blanco.
func _draw_melting(i: int, melted: float) -> void:
	const COLUMNS := 16
	const ROWS := 22
	var heart := _heart()
	var quad := _orbit_quad(i)
	var color: Color = _orbit[i]["color"]
	var size := lerpf(1.0, 0.62, smoothstep(0.55, 1.0, melted))
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var tints := PackedColorArray()
	var indices := PackedInt32Array()
	var white := smoothstep(0.6, 1.0, melted)
	for y in ROWS + 1:
		for x in COLUMNS + 1:
			var uv := Vector2(float(x) / COLUMNS, float(y) / ROWS)
			var at := heart + (_warp(quad[0].lerp(quad[1], uv.x).lerp(quad[3].lerp(quad[2], uv.x), uv.y), heart, melted) - heart) * size
			points.append(at)
			uvs.append(uv)
			var inner := clampf(1.0 - at.distance_to(heart) / 105.0, 0.0, 1.0)
			tints.append(Color.WHITE.lerp(color.lightened(0.2), 0.35 * inner * melted))
			if x < COLUMNS and y < ROWS:
				var at_index := y * (COLUMNS + 1) + x
				indices.append_array([at_index, at_index + 1, at_index + COLUMNS + 2, at_index, at_index + COLUMNS + 2, at_index + COLUMNS + 1])
	RenderingServer.canvas_item_add_triangle_array(_face.get_canvas_item(), indices, points, tints, uvs, PackedInt32Array(), PackedFloat32Array(), _orbit[i]["texture"].get_rid())
	if white > 0.0:
		var pale := PackedColorArray()
		pale.resize(points.size())
		pale.fill(Color(0.95, 0.88, 1.0, white))
		RenderingServer.canvas_item_add_triangle_array(_face.get_canvas_item(), indices, points, pale)
	var rim: Array = []
	for k in 81:
		var t := k / 20.0
		var side := mini(int(t), 3)
		rim.append([heart + (_warp(quad[side].lerp(quad[(side + 1) % 4], t - side), heart, melted) - heart) * size, 1.0, 0.8])
	_tube(_face, rim, color.lightened(0.3))


static func _warp(at: Vector2, heart: Vector2, melted: float) -> Vector2:
	var away := at - heart
	var far := away.length()
	var k := clampf(1.0 - far / 190.0, 0.0, 1.0)
	return heart + away.rotated(3.4 * melted * melted * k * k) * lerpf(1.0, lerpf(1.0, 0.3 + 0.5 * far / 190.0, k), melted)


## Silueta en blanco que se agrieta, y el monstruo que sale de ella.
func _draw_birth(tick: float) -> void:
	var heart := _heart()
	if tick >= BLANK - 8.0 and tick < REVEAL:
		var shown := smoothstep(BLANK - 8.0, BLANK + 2.0, tick)
		var crack := clampf((tick - BLANK) / (REVEAL - BLANK), 0.0, 1.0)
		var shake := Vector2(sin(_time * 71.0), cos(_time * 83.0)) * 2.5 * crack
		_draw_blank(heart + shake, CARD * lerpf(0.5, 1.15, shown), shown, crack)
	elif tick >= REVEAL:
		var pop := clampf((tick - REVEAL) / 6.0, 0.0, 1.0)
		var away := smoothstep(SHRINK, FUSE_TICKS, tick)
		var quad := Paint.quad(heart, CARD * (1.35 + 0.22 * (1.0 - pop) * (1.0 - pop)) * lerpf(1.0, 0.08, away), 0.0)
		Paint.glow(_face, quad, VIOLET, 1.6 * (1.0 - away))
		Paint.card(_face, quad, _born["texture"], Color(1, 1, 1, 1.0 - smoothstep(0.7, 1.0, away)))
		Paint.glow(_face, quad, VIOLET, 0.6 * (1.0 - away))


func _draw_blank(at: Vector2, size: Vector2, shown: float, crack: float) -> void:
	var quad := Paint.quad(at, size, 0.0)
	Paint.glow(_face, quad, VIOLET, 1.5 * shown)
	var edge := Color(0.80, 0.62, 1.0, shown)
	for i in 4: _blend(_face, [at, quad[i], quad[(i + 1) % 4]], [Color(1, 0.99, 1, shown), edge, edge])
	_rng.seed = 14
	var half := size / 2.0
	for i in 11:
		var angle := i * TAU / 11.0 + _rng.randf_range(-0.2, 0.2)
		var point := Vector2(8, -14)
		var line := PackedVector2Array([at + point])
		var branch := PackedVector2Array()
		for k in 5:
			angle += _rng.randf_range(-0.55, 0.55)
			point = (point + Vector2.from_angle(angle) * _rng.randf_range(14, 27)).clamp(-half, half)
			if crack * 5.0 > k: line.append(at + point)
			if k == 2 and crack > 0.6: branch = PackedVector2Array([at + point, at + (point + Vector2.from_angle(angle + 0.9) * 20.0).clamp(-half, half), at + (point + Vector2.from_angle(angle + 0.6) * 36.0).clamp(-half, half)])
		for path: PackedVector2Array in [line, branch]:
			if path.size() < 2: continue
			for stroke: Array in [[Color(0.62, 0.22, 1.0, 0.22), 7.0], [Color(0.58, 0.18, 0.98, 0.9), 2.2], [Color(1.0, 0.8, 0.45), 0.8]]: _face.draw_polyline(path, stroke[0], stroke[1], true)


## Sale de la esfera hacia lo alto de su casilla y cae.
func _fall_quad() -> PackedVector2Array:
	var start := IMPACT - DROP
	var t := clampf(_tick() / start, 0.0, 1.0)
	if t >= 1.0: return _quad(_fall())
	return _between(Paint.quad(_heart(), CARD * 0.08, _born["roll"]), _quad(_fall()), 1.0 - (1.0 - t) * (1.0 - t))


func _fall() -> Dictionary:
	var t := clampf((_tick() - IMPACT + DROP) / DROP, 0.0, 1.0)
	var k := t * t
	return {"at": _born["goal"], "h": 84.0 * (1.0 - k), "pitch": 0.7 * (1.0 - k), "scale": lerpf(1.1, 1.0, k), "roll": lerpf(_born["roll"], _born["rest"], k)}


func _draw_shine() -> void:
	var heart := _heart()
	if _spinning():
		var melted := _melted()
		_blob(_shine, heart, Vector2(120, 100) * (1.0 + melted), Color(VIOLET, 0.9 * _whirl))
		_blob(_shine, heart, Vector2(46, 40) * (1.0 + 1.6 * melted), Color(1, 1, 1, _whirl))
	if _whirl > 0.0 and _state in ["spin", "fuse"]: _draw_motes(heart)
	if _state == "fuse" and _tick() >= REVEAL: _draw_bits(heart)
	_draw_orb(heart)
	if not _after.is_empty(): _draw_splash()


func _draw_motes(heart: Vector2) -> void:
	_rng.seed = 9
	var tones := _orbit_tones() + [Color(0.8, 0.6, 1.0)]
	for i in 110:
		var reach := fposmod(_rng.randf() - _time * _rng.randf_range(0.25, 0.6), 1.0)
		var at := heart + Vector2.from_angle(_rng.randf() * TAU + _spin * 0.5) * Vector2(1.15, 0.85) * lerpf(15.0, 215.0, reach)
		_spark(at, _rng.randf_range(4, 12), Color(tones[i % 3], 0.85 * _whirl * sin(reach * PI)))


## Trozos de la silueta rota.
func _draw_bits(heart: Vector2) -> void:
	var age := (_tick() - REVEAL) / 16.0
	var flash := 1.0 - clampf(age * 2.5, 0.0, 1.0)
	if flash > 0.0: _blob(_shine, heart, Vector2(620, 620), Color(1.0, 0.92, 1.0, flash))
	if age >= 1.0: return
	_rng.seed = 4
	var reach := 1.0 - (1.0 - age) * (1.0 - age)
	for i in 34:
		var at := heart + Vector2.from_angle(_rng.randf() * TAU) * lerpf(50.0, _rng.randf_range(130, 270), reach)
		var size := _rng.randf_range(4, 13)
		var turn := _rng.randf() * TAU + age * 6.0
		_blend(_shine, [at + Vector2.from_angle(turn) * size, at + Vector2.from_angle(turn + 2.2) * size * 0.8, at + Vector2.from_angle(turn + 3.9) * size],
			[Color(1, 0.95, 1, 0.95 * (1.0 - age)), Color(VIOLET.lightened(0.5), 0.8 * (1.0 - age)), Color(VIOLET, 0.6 * (1.0 - age))])


## El monstruo espera aqui mientras se elige su postura.
func _draw_orb(heart: Vector2) -> void:
	var power := 0.0
	match _state:
		"fuse": power = smoothstep(SHRINK, FUSE_TICKS, _tick())
		"orb": power = 1.0
		"fall": power = 1.0 - clampf(_tick() / (IMPACT - DROP), 0.0, 1.0)
	if power <= 0.0: return
	var beat := 1.0 + 0.08 * sin(_time * 5.0)
	_blob(_shine, heart, Vector2(150, 150) * power * beat, Color(VIOLET, power))
	_blob(_shine, heart, Vector2(92, 92) * power, Color(_born.get("color", VIOLET), 0.8 * power))
	_blob(_shine, heart, Vector2(44, 44) * power * beat, Color(1, 1, 1, power))
	_rng.seed = 21
	for i in 26:
		var angle := _rng.randf() * TAU + _time * _rng.randf_range(1.5, 4.0)
		_spark(heart + Vector2(cos(angle), sin(angle) * 0.7) * _rng.randf_range(24, 62) * power, _rng.randf_range(4, 11), Color(VIOLET.lightened(0.2), 0.85 * power))


func _draw_splash() -> void:
	_rng.seed = _after["seed"]
	var t: float = _after["age"] / SETTLE
	var foot := DuelCamera.project(_after["goal"])
	var flash := _fade(_after["age"], 0.25)
	if flash > 0.0: _blob(_shine, foot, Vector2(260, 190), Color(_after["color"], flash))
	var run := 1.0 - (1.0 - t) * (1.0 - t)
	for i in 54:
		var away := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(30, 125)
		_spark(foot + Vector2(away.x, away.y * 0.55) * run - Vector2(0, _rng.randf_range(10, 50) * sin(t * PI)), _rng.randf_range(4, 12), Color(_after["color"] if i % 2 else VIOLET, 0.9 * (1.0 - t)))
