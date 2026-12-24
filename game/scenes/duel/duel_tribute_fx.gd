extends "res://scenes/duel/duel_fx_layer.gd"
## Sacrificio moderno (LauncherSettings.tribute_style; no existe en el original; Yugi y Kaiba): las
## cartas elegidas se levantan sobre un sello, se deshacen en el color de su atributo y esa energia
## trae al monstruo nuevo. Con dos sacrificios la entrada es mayor; boca abajo todo va en dorado.
##
## La presentacion avisa con on_tribute (ver _notice) y marca con "tribute_tag" el vuelo desde la
## mano: aqui solo se dibuja, con los tics de ese evento.

const RISE := 0.22          # levantarse al elegirla
const DISSOLVE := 0.6
const LOST := 4.0           # energia que nadie recoge
const SETTLE := 0.75        # onda y sello tras la caida
const OFFER_TICKS := 12
const NEXT_TICKS := 2       # las demas ya se deshacen con la primera
## Con un sacrificio y con dos o mas, en tics: energia reunida, golpe y fin del vuelo.
const GATHER := [9.0, 12.0]
const IMPACT := [21.0, 34.0]
const FRAMES := [25, 38]
const DROP := 5.0
const COLUMN := [34.0, 62.0]

const TEXT := {"s": "Sacrificio", "e": "Tribute", "f": "Sacrifice", "g": "Tribut", "i": "Tributo", "j": "生け贄"}

var seal: Node2D                   # duel_ritual_seal.gd
var _marks: Array = []             # {p, z, object, texture, color, rise, leaving}
var _gone: Array = []              # {quad, texture, color, age, seed, pull, cell}
var _energy: Array = []            # {at, color, age}
var slam: Node                     # duel_slam.gd: el temblor al caer
var _landing := {}                 # vuelo en curso
var _after := {}                   # onda tras la caida
var _seen: Dictionary = {}
var _time := 0.0
var _total := 0


func _init() -> void:
	super()
	name = "TributeFx"


func setup(visual: Node2D) -> void:
	_visual = visual
	_visual.on_tribute = _notice
	reset()


func reset() -> void:
	_gone.clear()
	_energy.clear()
	_landing = {}
	_after = {}
	_seen = {}
	_total = 0
	if _visual != null:
		for mark: Dictionary in _marks: _visual.put_down(mark["object"])
		_forget(false)
	_marks.clear()
	if seal != null: seal.clear()
	_refresh()


func busy() -> bool:
	return not (_marks.is_empty() and _gone.is_empty() and _energy.is_empty() and _landing.is_empty() and _after.is_empty())


# --- avisos de la presentacion -----------------------------------------------------------------

## "total": el dialogo pide z sacrificios. "mark": carta elegida. "clear": se cancela la eleccion.
## "offer": el motor la sacrifica. "land": entra el monstruo con z sacrificios. Devuelve los tics
## que debe durar.
func _notice(what: String, p: int, z: int) -> int:
	match what:
		"total": _total = z
		"mark": _mark(p, z)
		"clear":
			_total = 0
			for mark: Dictionary in _marks: mark["leaving"] = true
		"offer":
			if _visual._taken_at(p, z): return NEXT_TICKS
			_mark(p, z)
			_offer(p)
			return OFFER_TICKS
		"land": return FRAMES[mini(z, 2) - 1]
	return 0


func _mark(p: int, z: int) -> void:
	var object: Dictionary = _visual.table.field[p][z]
	if object.is_empty() or int(object.get("card", -1)) < 0: return
	for mark: Dictionary in _marks:
		if is_same(mark["object"], object):
			mark["leaving"] = false
			return
	var face := bool(object.get("face", false))
	_marks.append({"p": p, "z": z, "object": object, "texture": _card_texture(int(object["card"]), face),
		"color": _tone(int(object["card"]), face), "rise": 0.0, "leaving": false})
	_visual.offered.append(object)
	_visual.table.revision += 1
	Audio.play_sfx(_visual.game + "/voice/internal/card_move.wav")


## Las elegidas se deshacen a la vez, aunque el motor las retire una a una.
func _offer(p: int) -> void:
	var mine := _marks.filter(func(mark: Dictionary) -> bool: return mark["p"] == p and not mark["leaving"])
	var middle := 0.0
	for mark: Dictionary in mine: middle += DuelGeometry.zone(p, mark["z"]).x / mine.size()
	for mark: Dictionary in mine:
		var home := DuelGeometry.zone(p, mark["z"])
		_gone.append({"quad": _quad(_pose(mark)), "texture": mark["texture"], "color": mark["color"], "age": 0.0, "seed": randi(),
			"pull": signf(middle - home.x), "cell": seal.cell(p, mark["z"])})
		_energy.append({"at": home, "color": mark["color"], "age": 0.0})
		_spend(p, mark["z"], mark["object"])
		_marks.erase(mark)
	_total = 0
	Audio.play_sfx(_visual.game + "/voice/internal/ikenie.wav")


func _pose(mark: Dictionary) -> Dictionary:
	var k := smoothstep(0.0, 1.0, float(mark["rise"]))
	var roll := PI if mark["p"] == 1 else 0.0
	if mark["object"].get("defense", false): roll += PI / 2.0
	return {"at": DuelGeometry.zone(mark["p"], mark["z"]), "h": (24.0 + 1.5 * sin(_time * 3.0 + mark["z"])) * k, "pitch": 0.25 * k, "roll": roll}


# --- tiempo ------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _visual == null or seal == null: return
	# Al ritmo de la simulacion, como el resto del duelo.
	delta = NativeClock.ticks(delta) / NativeClock.HZ
	_time += delta
	_watch()
	for i in range(_marks.size() - 1, -1, -1):
		var mark: Dictionary = _marks[i]
		mark["rise"] = move_toward(mark["rise"], 0.0 if mark["leaving"] else 1.0, delta / RISE)
		# Tambien deja de estar elegida si se va por su cuenta.
		if (mark["leaving"] and mark["rise"] <= 0.0) or not is_same(_visual.table.field[mark["p"]][mark["z"]], mark["object"]):
			_marks.remove_at(i)
			_visual.put_down(mark["object"])
	for i in range(_gone.size() - 1, -1, -1):
		_gone[i]["age"] += delta
		if _gone[i]["age"] > DISSOLVE: _gone.remove_at(i)
	for i in range(_energy.size() - 1, -1, -1):
		_energy[i]["age"] += delta
		if _landing.is_empty() and _energy[i]["age"] > LOST: _energy.remove_at(i)
	# Si el motor no llega a retirar lo ofrecido, vuelve a verse.
	_forget(not _energy.is_empty() or not _landing.is_empty())
	if not _after.is_empty():
		_after["age"] += delta
		if _after["age"] > SETTLE: _after = {}
	if busy() or _drawn:
		_draw_on_stone()
		_refresh()


func _watch() -> void:
	var active: Dictionary = _visual.active
	if active.has("tribute_tag") and not is_same(active["tribute_tag"], _seen):
		_seen = active["tribute_tag"]
		_land(active, mini(int(_seen["count"]), 2) - 1)
	if _landing.is_empty(): return
	if not is_same(active.get("tribute_tag"), _landing["tag"]):
		if not _landing["hit"]: _hit()
		_landing = {}
		_energy.clear()
	elif not _landing["hit"] and _tick() >= IMPACT[_landing["kind"]]: _hit()


func _land(event: Dictionary, kind: int) -> void:
	var p: int = event["p"]
	var z := clampi(int(event.get("zone", 0)), 0, 4)
	var card := int(event.get("card", -1))
	var from_face := bool(event.get("face_from", p == 0))
	var face := bool(event.get("face_to", true))
	var roll := PI if p == 1 else 0.0
	_landing = {"tag": event["tribute_tag"], "z": z, "card": card, "face": face, "kind": kind, "p": p, "goal": DuelGeometry.zone(p, z), "cell": seal.cell(p, z),
		"color": _tone(card, face), "front": _card_texture(card, from_face), "back": _card_texture(card, face), "turns": from_face != face,
		"roll": roll, "rest": roll + (PI / 2.0 if event.get("dst_defense", false) else 0.0),
		"from": _hand_quad(event["from_pos"], event["from_size"], event.get("from_angle", roll)), "hit": false}


func _hit() -> void:
	_landing["hit"] = true
	if slam != null: slam.hit(_landing["p"], _landing["z"], _landing["card"], _landing["face"])
	_after = {"goal": _landing["goal"], "cell": _landing["cell"], "color": _landing["color"], "kind": _landing["kind"], "p": _landing["p"], "age": 0.0, "seed": randi()}
	Audio.play_sfx(_visual.game + "/voice/internal/card_move.wav")


# --- dibujo en la piedra -----------------------------------------------------------------------

func _draw_on_stone() -> void:
	seal.marks = []
	seal.waves = []
	seal.rings = 0
	seal.link = 0.0
	seal.spin = _time * 0.5
	var dark := 0.0
	for mark: Dictionary in _marks:
		seal.marks.append([seal.cell(mark["p"], mark["z"]), mark["color"], mark["rise"]])
		dark = maxf(dark, 0.12 * _marks.size() * float(mark["rise"]))
	if _marks.size() > 1: seal.link = smoothstep(0.3, 1.0, float(_marks[-1]["rise"]))
	for piece: Dictionary in _gone: seal.marks.append([piece["cell"], piece["color"], _fade(piece["age"], DISSOLVE, 0.2)])
	if not _energy.is_empty(): dark = maxf(dark, 0.36 * minf(float(_energy[0]["age"]) / 0.3, 1.0) * _fade(_energy[0]["age"], LOST, 0.7))
	if not _landing.is_empty():
		var k := smoothstep(0.0, 1.0, _tick() / GATHER[_landing["kind"]])
		_show_seal(_landing, k)
		dark = maxf(dark, lerpf(0.36, [0.36, 0.6][_landing["kind"]], k))
		if _landing["hit"]: dark *= _fade(_after.get("age", 1.0), 0.3)
	if not _after.is_empty():
		var kind: int = _after["kind"]
		var t: float = _after["age"] / SETTLE
		var run := 1.0 - (1.0 - t) * (1.0 - t)
		var side := 1 if _after["p"] == 0 else -1
		_show_seal(_after, _fade(_after["age"], SETTLE, 0.15))
		seal.waves.append([_after["cell"], lerpf(30.0, [150.0, 330.0][kind], run), _after["color"], [0.6, 0.9][kind] * (1.0 - t), side])
		if kind > 0 and run > 0.27: seal.waves.append([_after["cell"], lerpf(30.0, 250.0, (run - 0.27) / 0.73), GOLD, 0.45 * (1.0 - t), side])
	seal.dark = dark
	seal.refresh()


func _show_seal(state: Dictionary, power: float) -> void:
	seal.rings = int(state["kind"]) + 1
	seal.center = state["cell"]
	seal.tone = state["color"]
	seal.power = power


# --- dibujo en el aire -------------------------------------------------------------------------

func _draw() -> void:
	for mark: Dictionary in _marks: _shadow(_pose(mark))
	if not _landing.is_empty() and _tick() > GATHER[_landing["kind"]]: _shadow(_fall())


func _shadow(pose: Dictionary) -> void:
	Paint.shade(self, _quad(pose.merged({"h": 0.0}, true)), Vector2(2, 4), 0.6 * clampf(float(pose["h"]) / 20.0, 0.0, 1.0))


func _draw_light() -> void:
	for mark: Dictionary in _marks: _blob(_light, _middle(_quad(_pose(mark))), Vector2(190, 200), Color(mark["color"], 0.6 * float(mark["rise"])))
	for piece: Dictionary in _gone: _blob(_light, _middle(piece["quad"]), Vector2(190, 210), Color(piece["color"], 0.6 * _fade(piece["age"], DISSOLVE)))
	if _landing.is_empty(): return
	var power := _column_power()
	if power > 0.0:
		_beam(_light, power)
		if _landing["kind"] > 0: _helix(_light, false, power)
	if _tick() > GATHER[_landing["kind"]] * 0.5: _blob(_light, _middle(_card_quad()), Vector2(200, 230), Color(_landing["color"], 0.5))


func _draw_face() -> void:
	for piece: Dictionary in _gone: _draw_dissolving(piece)
	for mark: Dictionary in _marks: _shining_card(_quad(_pose(mark)), mark["texture"], mark["rise"])
	if not _landing.is_empty():
		var t := clampf(_tick() / GATHER[_landing["kind"]], 0.0, 1.0)
		var quad := _card_quad()
		if _landing["turns"]: quad = _squeezed(quad, maxf(absf(cos(t * PI)), 0.03))
		var shine := smoothstep(0.0, 1.0, t) * (1.0 if not _landing["hit"] else _fade(_after.get("age", 1.0), 0.15))
		_shining_card(quad, _landing["front"] if t < 0.5 else _landing["back"], shine)
	var mine := _marks.filter(func(mark: Dictionary) -> bool: return mark["p"] == 0)
	if _total > 1 and not mine.is_empty():
		_draw_count(TEXT.get(Assets.lang, TEXT["e"]), mini(mine.size(), _total), _total, _above(DuelGeometry.zone(0, 2), 164.0), GOLD, mine[0]["rise"])


func _shining_card(quad: PackedVector2Array, texture: Texture2D, power: float) -> void:
	Paint.glow(_face, quad, GOLD, power)
	Paint.card(_face, quad, texture)
	Paint.glow(_face, quad, GOLD, 0.45 * power)


func _draw_shine() -> void:
	for piece: Dictionary in _gone: _draw_dust(piece)
	for energy: Dictionary in _energy: _draw_energy(energy)
	if not _landing.is_empty():
		var power := _column_power()
		if power > 0.0:
			_beam(_shine, 0.22 * power)
			if _landing["kind"] > 0: _helix(_shine, true, power)
			_draw_motes(power)
	if not _after.is_empty(): _draw_splash()


## La columna se enciende al llegar la energia y se apaga con el golpe.
func _column_power() -> float:
	var gather: float = GATHER[_landing["kind"]]
	var impact: float = IMPACT[_landing["kind"]]
	return smoothstep(gather - 3.0, gather + 3.0, _tick()) * (1.0 - smoothstep(impact - 1.0, impact + 4.0, _tick()))


## De la mano a lo alto de la columna, una pausa a la vista, y cae.
func _card_quad() -> PackedVector2Array:
	var t: float = _tick() / GATHER[_landing["kind"]]
	if t >= 1.0: return _quad(_fall())
	return _between(_landing["from"], _quad(_high(0.0)), 1.0 - (1.0 - t) * (1.0 - t))


func _high(t: float) -> Dictionary:
	var big: bool = _landing["kind"] > 0
	return {"at": _landing["goal"], "h": (96.0 if big else 68.0) - 14.0 * t, "pitch": 0.8 if big else 0.6, "scale": 1.12 if big else 1.06, "roll": _landing["roll"]}


func _fall() -> Dictionary:
	var gather: float = GATHER[_landing["kind"]]
	var start: float = IMPACT[_landing["kind"]] - DROP
	var pose := _high(clampf((_tick() - gather) / (start - gather), 0.0, 1.0))
	var t := clampf((_tick() - start) / DROP, 0.0, 1.0)
	var k := t * t
	pose["h"] = lerpf(pose["h"], 0.0, k)
	pose["pitch"] = lerpf(pose["pitch"], 0.0, k)
	pose["scale"] = lerpf(pose["scale"], 1.0, k)
	pose["roll"] = lerpf(_landing["roll"], _landing["rest"], k)
	return pose


func _beam(canvas: CanvasItem, power: float) -> void:
	var foot := DuelCamera.project(_landing["goal"])
	var tone: Color = _landing["color"]
	var width: float = COLUMN[_landing["kind"]] * (0.6 + 0.4 * power) * (1.0 + 0.04 * sin(_time * 22.0))
	for layer: Array in [[1.0, 0.30, tone], [0.62, 0.38, tone], [0.28, 0.55, Color(1, 0.97, 0.9)]]:
		var color := Color(layer[2], float(layer[1]) * power)
		var clear := Color(color, 0)
		for side: float in [-1.0, 1.0]:
			var half := width * float(layer[0]) * side
			_blend(canvas, [foot, foot + Vector2(half, 0), Vector2(foot.x + half * 0.8, -10), Vector2(foot.x, -10)], [color, clear, clear, Color(color, color.a * 0.35)])
	_blob(canvas, foot, Vector2(width * 4.2, width * 1.9), Color(tone, power))


## Una espiral por sacrificio alrededor de la columna; `front` elige la mitad cercana.
func _helix(canvas: CanvasItem, front: bool, power: float) -> void:
	const STEPS := 120
	var foot := DuelCamera.project(_landing["goal"])
	var grown := 1.2 * clampf((_tick() - GATHER[1] + 3.0) / 8.0, 0.0, 1.0)
	var count := maxi(_energy.size(), 1)
	for s in count:
		var run: Array = []
		for i in STEPS + 1:
			var t := i / float(STEPS)
			var angle := t * TAU * 2.6 + s * TAU / count - _time * 9.0
			var radius := lerpf(78.0, 30.0, t)
			var fade := smoothstep(0.0, 0.12, t) * (1.0 - t * 0.7) * power * (1.0 - smoothstep(grown - 0.2, grown, t))
			var here := (sin(angle) > 0.0) == front or (sin(angle - 0.15) > 0.0) == front
			if here: run.append([foot + Vector2(cos(angle) * radius, sin(angle) * radius * 0.32 - t * 330.0), lerpf(1.1, 0.4, t), fade])
			if (not here or i == STEPS) and not run.is_empty():
				if run.size() > 2: _tube(canvas, run, _energy[s]["color"] if s < _energy.size() else _landing["color"])
				run = []


## La carta se deshace de arriba abajo en trozos que suben y toman su color.
func _draw_dissolving(piece: Dictionary) -> void:
	const COLUMNS := 13
	const ROWS := 18
	_rng.seed = piece["seed"]
	var quad: PackedVector2Array = piece["quad"]
	var t: float = piece["age"] / DISSOLVE
	var tone := Color(piece["color"]).lightened(0.35)
	for y in ROWS:
		for x in COLUMNS:
			var early := _rng.randf()
			var drift := _rng.randf() - 0.5
			var rise := _rng.randf()
			var gone := maxf(t * 2.3 - float(y) / ROWS * 0.75 - early * 0.35, 0.0)
			var keep := 1.0 - gone * 1.15
			if keep <= 0.0: continue
			var points := PackedVector2Array()
			var uvs := PackedVector2Array()
			for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
				var uv := (Vector2(x, y) + corner) / Vector2(COLUMNS, ROWS)
				uvs.append(uv)
				points.append(quad[0].lerp(quad[1], uv.x).lerp(quad[3].lerp(quad[2], uv.x), uv.y))
			var tint := Color.WHITE
			if gone > 0.0:
				var mid := (points[0] + points[2]) / 2.0
				var away := Vector2(drift * 60.0 + float(piece["pull"]) * 40.0, -45.0 - 80.0 * rise) * gone
				for i in 4: points[i] = mid + away + (points[i] - mid).rotated(drift * 5.0 * gone) * keep
				tint = Color.WHITE.lerp(tone, clampf(gone * 2.2, 0.0, 1.0))
			_face.draw_primitive(points, PackedColorArray([tint, tint, tint, tint]), uvs, piece["texture"])


func _draw_dust(piece: Dictionary) -> void:
	_rng.seed = piece["seed"] + 1
	var quad: PackedVector2Array = piece["quad"]
	var t: float = piece["age"] / DISSOLVE
	var power := sin(minf(t * 1.15, 1.0) * PI)
	for i in 50:
		var start := quad[0].lerp(quad[1], _rng.randf()).lerp(quad[3].lerp(quad[2], _rng.randf()), _rng.randf())
		_spark(start + Vector2(_rng.randf_range(-22, 22), -_rng.randf() * 130.0) * t, _rng.randf_range(4, 13), Color(piece["color"], 0.85 * power))


## Mientras nadie la reclama flota sobre su casilla; despues vuela en arco a la de destino.
func _draw_energy(energy: Dictionary) -> void:
	var born := clampf((float(energy["age"]) - 0.12) / 0.35, 0.0, 1.0)
	if born <= 0.0: return
	var tone: Color = energy["color"]
	var start := _lift(energy["at"], 62.0) + Vector2(0, 4.0 * sin(_time * 4.0 + float(energy["at"].x)))
	_rng.seed = int(energy["at"].x) + 31
	if _landing.is_empty():
		var power := born * _fade(energy["age"], LOST, 0.7)
		_blob(_shine, start, Vector2(160, 160) * power, Color(tone, 0.8 * power))
		_blob(_shine, start, Vector2(58, 58) * power, Color(1, 1, 1, 0.8 * power))
		for i in 26:
			var angle := _rng.randf() * TAU + _time * _rng.randf_range(2.0, 5.0)
			_spark(start + Vector2(cos(angle), sin(angle) * 0.6) * _rng.randf_range(14, 56) * (2.0 - born), _rng.randf_range(5, 14), Color(tone, 0.8 * power))
		return
	var run: float = _tick() / GATHER[_landing["kind"]] * 1.35
	var head := smoothstep(0.0, 1.0, run)
	var tail := smoothstep(0.5, 1.5, run)
	if run >= 1.5: return
	var target: Color = _landing["color"]
	for k in 7:
		var lane := (k - 3) / 3.0
		var last := _stream(start, tail, lane)
		for i in range(1, 17):
			var u := i / 16.0
			var t := lerpf(tail, head, u)
			var next := _stream(start, t, lane)
			_shine.draw_line(last, next, Color(tone.lerp(target, smoothstep(0.55, 1.0, t)), 0.5 * u * (1.0 - 0.5 * absf(lane))), 1.0 + 4.0 * u * (1.0 - 0.6 * absf(lane)), true)
			last = next
	for i in 60:
		var t := lerpf(tail, head, sqrt(_rng.randf()))
		_spark(_stream(start, t, _rng.randf_range(-1.4, 1.4)), _rng.randf_range(5, 16), Color(tone.lerp(target, smoothstep(0.55, 1.0, t)), 0.8))
	_blob(_shine, _stream(start, head, 0.0), Vector2(66, 66), Color(tone, 0.9 * _fade(run, 1.5, 0.7)))


func _stream(start: Vector2, t: float, lane: float) -> Vector2:
	var goal := _lift(_landing["goal"], 18.0)
	var top := (start + goal) / 2.0 - Vector2(0, 80.0 + 24.0 * absf(lane))
	return start.lerp(top, t).lerp(top.lerp(goal, t), t) + (goal - start).normalized().orthogonal() * lane * 24.0 * sin(t * PI)


func _draw_motes(power: float) -> void:
	_rng.seed = 77
	var big: bool = _landing["kind"] > 0
	var foot := DuelCamera.project(_landing["goal"])
	var tones: Array = [_landing["color"]]
	for energy: Dictionary in _energy: tones.append(energy["color"])
	for i in 110 if big else 50:
		var x := _rng.randf_range(-1, 1) * (95.0 if big else 46.0)
		var up := fposmod(_rng.randf() + _time * _rng.randf_range(0.5, 1.3), 1.0)
		_spark(foot + Vector2(x, 14.0 - up * (300.0 if big else 190.0)), _rng.randf_range(4, 12), Color(tones[i % tones.size()], 0.85 * power * (1.0 - up)))


func _draw_splash() -> void:
	_rng.seed = _after["seed"]
	var t: float = _after["age"] / SETTLE
	var big: bool = _after["kind"] > 0
	var foot := DuelCamera.project(_after["goal"])
	var flash := _fade(_after["age"], 0.25)
	if flash > 0.0: _blob(_shine, foot, Vector2(300, 220) * (1.0 if big else 0.7), Color(_after["color"], flash))
	var run := 1.0 - (1.0 - t) * (1.0 - t)
	for i in 70 if big else 36:
		var away := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(30, 150 if big else 95)
		_spark(foot + Vector2(away.x, away.y * 0.55) * run - Vector2(0, _rng.randf_range(10, 50) * sin(t * PI)), _rng.randf_range(4, 12), Color(_after["color"] if i % 3 else GOLD, 0.9 * (1.0 - t)))
