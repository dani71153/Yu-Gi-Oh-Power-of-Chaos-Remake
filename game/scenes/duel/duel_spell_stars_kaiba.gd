extends "res://scenes/duel/duel_spell_stars.gd"
## Las cinco magias grandes en el juego de Kaiba (Pen de Kaiba, K17): descarga de circuito, doble
## helice, espadas de energia, cambio de señal y olla de datos. Tiempos y reglas, los de Yugi.

const Digital := preload("res://scenes/duel/duel_digital.gd")
const VOLT := Color(0.59, 0.75, 1.0)
const LIFE := Color(0.47, 1.0, 0.82)
const BLADE := Color(1.0, 0.94, 0.59)
const HOT := Color(1.0, 0.35, 0.51)
const COLD := Color(0.35, 0.75, 1.0)
const GREED := Color(0.47, 1.0, 0.51)
const FENCE := 262.0               # altura de la valla de espadas en la mesa
const POT_WIDE := 116.0
const TURNS := {"s": "3 TURNOS", "e": "3 TURNS", "f": "3 TOURS", "g": "3 ZÜGE", "i": "3 TURNI", "j": "3ターン"}
const UNTIL_END := {"s": "HASTA EL FINAL DEL TURNO", "e": "UNTIL END OF TURN", "f": "JUSQU'À LA FIN DU TOUR", "g": "BIS ZUM ZUGENDE", "i": "FINO A FINE TURNO", "j": "ターン終了まで"}
const TWO_CARDS := {"s": "2 CARTAS", "e": "2 CARDS", "f": "2 CARTES", "g": "2 KARTEN", "i": "2 CARTE", "j": "カード2枚"}
const YOU := {"s": "TÚ", "e": "YOU", "f": "VOUS", "g": "DU", "i": "TU", "j": "自分"}
const RIVAL := {"s": "RIVAL", "e": "RIVAL", "f": "RIVAL", "g": "RIVALE", "i": "RIVALE", "j": "相手"}

var _holo: Node2D


func _init() -> void:
	super()
	_holo = _layer(_draw_holo, false)
	_holo.material = Digital.light_material()
	move_child(_holo, _shine.get_index())


func _refresh() -> void:
	super()
	_holo.queue_redraw()


## Centro de la casilla de monstruo dibujada que corresponde a una carta de la mesa.
static func _home(at: Vector2) -> Vector2:
	return Vector2(at.x, 240.0 if at.y < 300.0 else 360.0)


# --- Raigeki -----------------------------------------------------------------------------------

## Casillas del rival que aun tienen monstruo.
func _marked() -> Array:
	var foe := 1 - int(_it["p"])
	return range(5).filter(func(z: int) -> bool: return int(_visual.table.field[foe][z].get("card", -1)) >= 0 and not _visual._taken_at(foe, z))


func _draw_aimed() -> void:
	var power := _storm()
	var p: int = _it["p"]
	var age: float = _it["age"]
	Digital.lit_cell(_light, Digital.cell(p, _it["z"]), VOLT, power, 0.4)
	if _it.has("struck"): return
	var from: Vector2 = Digital.cell(p, _it["z"])
	for z: int in _marked():
		var to := Digital.cell(1 - p, z)
		var way := 1.0 if p == 0 else -1.0
		Digital.trace(_light, [from - Vector2(0, 46 * way), Vector2(from.x, 300), Vector2(to.x, 300), to + Vector2(0, 46 * way)], 0.0, clampf(age / 0.28, 0.0, 1.0), VOLT, power)
		var ready := smoothstep(0.2, 0.34, age) * power
		Digital.lit_cell(_light, to, VOLT, ready, 0.2)
		for i in 3: Digital.neon(_light, Digital.closed(Digital.octagon(to, 0.92 - 0.08 * i, (i + 1) * 24.0 * ready)), Color(VOLT, (0.8 - 0.22 * i) * ready), 1.1)


func _draw_storm() -> void:
	var power := _storm()
	if power > 0.0:
		var flick := 0.75 + 0.25 * sin(_time * 40.0)
		var sky := PackedVector2Array([Vector2(DuelGeometry.FIELD_X, 5), Vector2(800, 5)])
		_shine.draw_line(sky[0], sky[1], Color(VOLT, 0.35 * power * flick), 9.0, true)
		_shine.draw_line(sky[0], sky[1], Color(1, 1, 1, power * flick), 1.8, true)
	for hit: Dictionary in _strikes:
		var age: float = hit["age"]
		var left := _fade(age, 1.0, 0.45)
		var end := _spot(hit["to"])
		Digital.bolt(_shine, Vector2(lerpf(CENTER.x, end.x, 1.2), -6), end, VOLT, 3.6, int(hit["seed"]) + int(age * 8.0) * 31, left)
		_blob(_shine, end, Vector2(150, 115), Color(VOLT, 0.8 * left))
		Digital.rays(_shine, end, 16, 16.0, 62.0, VOLT, int(hit["seed"]), left)


# --- Swords of Revealing Light -----------------------------------------------------------------

func _sword_at(i: int) -> Vector2:
	return Vector2([408.0, 525.0, 642.0][i], FENCE if int(_it["p"]) == 0 else 600.0 - FENCE)


## Hoja de energia: rombo largo, nucleo blanco y guarda de placas. Al irse se deshace en cubos.
func _draw_sword(i: int) -> void:
	var age := _sword_age(i)
	if age <= 0.0: return
	var fall := minf(age / SWORD_FALL, 1.0)
	var gone := _sword_gone(i)
	var alpha := minf(age / 0.08, 1.0) * (1.0 - smoothstep(0.0, 0.7, gone))
	var foot := _spot(_sword_at(i)) - Vector2(0, 300.0 * (1.0 - fall * fall))
	var tall := 112.0
	var at := func(x: float, y: float) -> Vector2: return foot + Vector2(x, -tall * y)
	var blade := PackedVector2Array([at.call(0, 0), at.call(-8.5, 0.24), at.call(-6.8, 0.8), at.call(6.8, 0.8), at.call(8.5, 0.24)])
	if fall < 1.0: _blend(_face, [at.call(-7, 0.8), at.call(7, 0.8), at.call(4, 2.6), at.call(-4, 2.6)], [Color(BLADE, 0.5), Color(BLADE, 0.5), Color(BLADE, 0), Color(BLADE, 0)])
	_blob(_face, at.call(0, 0.45), Vector2(76, 190), Color(BLADE, 0.4 * alpha))
	Digital.plate(_face, blade, Color(BLADE, 0.5 * alpha))
	Digital.plate(_face, PackedVector2Array([at.call(0, 0.05), at.call(-2.8, 0.24), at.call(-2.2, 0.8), at.call(2.2, 0.8), at.call(2.8, 0.24)]), Color(1, 1, 1, 0.9 * alpha))
	Digital.neon(_face, Digital.closed(blade), Color(BLADE, alpha), 1.5)
	for side: float in [-1.0, 1.0]:
		var guard := PackedVector2Array()
		for v: Vector2 in [Vector2(0.7, 0.776), Vector2(10, 0.722), Vector2(17.5, 0.752), Vector2(11.5, 0.818), Vector2(0.7, 0.848)]: guard.append(at.call(v.x * side, v.y))
		Digital.plate(_face, guard, Color(BLADE.darkened(0.12), 0.85 * alpha))
		Digital.neon(_face, Digital.closed(guard), Color(1, 1, 0.92, alpha), 1.0)
	_face.draw_line(at.call(0, 0.84), at.call(0, 0.95), Color(BLADE, alpha), 5.0, true)
	_face.draw_line(at.call(0, 0.84), at.call(0, 0.95), Color(1, 1, 1, alpha), 1.8, true)
	Digital.plate(_face, PackedVector2Array([at.call(-4.5, 0.98), at.call(0, 0.94), at.call(4.5, 0.98), at.call(0, 1.02)]), Color(1, 1, 1, alpha))
	if gone <= 0.0: return
	var loose := Digital.Batch.new()
	_rng.seed = 50 + i
	for k in 42:
		var up := _rng.randf()
		var drift := _rng.randfn(0.0, 1.0)
		loose.cube(at.call(drift * (4.0 + 14.0 * gone), up) - Vector2(0, 26.0 * gone * _rng.randf()), _rng.randf_range(1.2, 2.8) * (1.0 - 0.6 * gone), Color(BLADE, sin(minf(gone * 1.2, 1.0) * PI)))
	loose.flush(_face)


func _draw_sword_light(i: int) -> void:
	var at := _sword_at(i)
	var age := _sword_age(i)
	if age <= 0.0: return
	var t := (age - SWORD_FALL) / (SWORD_STAY + SWORD_FADE)
	if t > 1.0: return
	var left := 1.0 - maxf(t, 0.0)
	_ring(at, 24.0, Color(BLADE, left), 1.3)
	_ring(at, 33.0, Color(BLADE, 0.6 * left), 0.8)
	if t < 0.0: return
	_ring(at, 24.0 + 40.0 * ease(t, 0.4), Color(BLADE, 0.8 * left), 1.2)
	_blob(_light, _spot(at), Vector2(150, 84), Color(BLADE, 0.7 * left))


## Valla de luz entre las tres hojas mientras estan clavadas.
func _draw_fence() -> void:
	var up := smoothstep(0.0, 0.12, _sword_age(2) - SWORD_FALL * 0.8) * (1.0 - smoothstep(0.0, 0.8, _sword_gone()))
	if up <= 0.0: return
	var y := _sword_at(0).y
	var tall := 66.0 * up
	Digital.plate(_light, PackedVector2Array([_spot(Vector2(334, y)), _spot(Vector2(716, y)), _lift(Vector2(716, y), tall), _lift(Vector2(334, y), tall)]), Color(BLADE, 0.14 * up))
	for i in 6: Digital.neon(_light, PackedVector2Array([_lift(Vector2(334, y), tall * i / 5.0), _lift(Vector2(716, y), tall * i / 5.0)]), Color(BLADE, (0.85 - 0.09 * i) * up), 0.9)
	for i in 21:
		var x := 334.0 + 19.1 * i
		_light.draw_line(_spot(Vector2(x, y)), _lift(Vector2(x, y), tall), Color(BLADE, 0.4 * up), 0.9, true)


# --- Monster Reborn ----------------------------------------------------------------------------

## La carta que se rehace sobre su casilla y al final se tumba en ella.
func _remade(u: float) -> PackedVector2Array:
	var down := smoothstep(0.78, 1.0, u)
	return _quad({"at": _flight["to"], "h": 48.0 * (1.0 - down), "pitch": 0.95 * (1.0 - down), "scale": 1.0 + 0.2 * (1.0 - down), "roll": float(_flight["rest"]) * down})


func _unmade(u: float) -> float:
	return 1.0 - smoothstep(0.4, 0.74, u)


func _around() -> float:
	var u: float = _flight["u"]
	return smoothstep(0.3, 0.42, u) * (1.0 - smoothstep(0.76, 0.92, u))


func _draw_helices(front: bool, canvas: Node2D) -> void:
	var u: float = _flight["u"]
	var there := smoothstep(0.02, 0.24, u) * (1.0 - smoothstep(0.38, 0.52, u))
	Digital.helix(canvas, _spot(_flight["from"]), 108.0 * smoothstep(0.02, 0.24, u), 17.0, _time * 4.0, front, LIFE, Digital.CYAN, there)
	var foot := _spot(_flight["to"])
	Digital.helix(canvas, foot + Vector2(0, 6), minf(128.0, foot.y - 8.0) * smoothstep(0.3, 0.5, u), 54.0, _time * 4.0, front, LIFE, Digital.CYAN, 0.85 * _around())


func _draw_reborn() -> void:
	var u: float = _flight["u"]
	if u >= 1.0: return
	var sent := smoothstep(0.18, 0.66, u)
	if sent > 0.0 and sent < 1.0:
		var loose := Digital.Batch.new()
		var from := _spot(_flight["from"]) - Vector2(0, 40)
		var goal := _lift(_flight["to"], 48.0)
		Digital.stream(loose, _flight["texture"], from, from.lerp(goal, 0.5) - Vector2(0, 90), goal, maxf(sent * 1.5 - 0.5, 0.0), minf(sent * 1.5, 1.0), 70, 16.0, 3.6, 9, LIFE)
		loose.flush(_face)
	if u < 0.34: return
	var q := _remade(u)
	var s := _unmade(u)
	var alpha := smoothstep(0.34, 0.42, u)
	Digital.slice(_face, q, _flight["texture"], 0.0, s, Color(0.05, 0.14, 0.16, 0.6 * alpha))
	Digital.slice(_face, q, _flight["texture"], s, 1.0, Color(1, 1, 1, alpha))
	Paint.glow(_face, q, LIFE, 0.8 * alpha * (1.0 - 0.6 * smoothstep(0.8, 1.0, u)))


func _draw_reborn_light() -> void:
	var u: float = _flight["u"]
	var from: Vector2 = _flight["from"]
	var to: Vector2 = _flight["to"]
	var here := minf(u / 0.1, 1.0) * (1.0 - smoothstep(0.4, 0.58, u))
	_blob(_light, _spot(from), Vector2(150, 150), Color(LIFE, 0.7 * here))
	Digital.brackets(_light, _quad({"at": from}), Color(LIFE, here), 1.4)
	var there := smoothstep(0.2, 0.36, u) * _left()
	Digital.lit_cell(_light, _home(to), LIFE, there, 0.4)
	_blob(_light, _spot(to), Vector2(210, 150), Color(LIFE, 0.45 * there))
	_draw_helices(false, _light)


# --- Change of Heart ---------------------------------------------------------------------------

## Las dos mitades de la ilustracion, separadas `gap`; `solid` = la imagen, si no su luz.
func _draw_halves(canvas: Node2D, solid: bool) -> void:
	var card := _change_art()
	if card.is_empty(): return
	var t: float = _it["splash"]
	var power := _splash_power()
	var art: Rect2 = card["art"]
	var wide := 146.0 * (0.92 + 0.08 * smoothstep(0.0, 0.2, t))
	var tall := wide * 1.03
	var gap := 3.0 * smoothstep(CLASH, CLASH + 0.05, t) + 7.0 * smoothstep(CLASH, 0.5, t) + 34.0 * smoothstep(0.8, 1.0, t)
	for side in 2:
		var tone := HOT if side == 0 else COLD
		var left := SPLASH_AT + Vector2(-wide / 2.0 - gap if side == 0 else gap, -tall / 2.0)
		var q := PackedVector2Array([left, left + Vector2(wide / 2.0, 0), left + Vector2(wide / 2.0, tall), left + Vector2(0, tall)])
		var uv := Rect2(art.position + Vector2(art.size.x / 2.0 * side, 0), Vector2(art.size.x / 2.0, art.size.y))
		if solid:
			Digital.part(canvas, q, card["texture"], uv, Color(tone.lerp(Color.WHITE, 0.25) * 0.5, 0.85 * power))
			Digital.neon(canvas, Digital.closed(q), Color(tone, power), 1.4)
		else: Digital.part(canvas, q, card["texture"], uv, Color(tone, power))


func _draw_splash() -> void:
	_draw_halves(_face, true)


func _draw_splash_shine() -> void:
	var t: float = _it["splash"]
	var power := _splash_power()
	var flash := (1.0 - smoothstep(CLASH, CLASH + 0.2, t)) if t >= CLASH else 0.0
	var cut := smoothstep(CLASH - 0.14, CLASH, t)
	var reach := 88.0
	if cut > 0.0: Digital.neon(_shine, PackedVector2Array([SPLASH_AT - Vector2(0, reach), SPLASH_AT + Vector2(0, lerpf(-reach, reach, cut))]), Color(1, 1, 1, power), 1.8)
	_blob(_shine, SPLASH_AT, Vector2(260, 200), Color(1.0, 0.85, 0.95, 0.7 * flash))


## Del lado de quien juega la carta: su color y su rotulo.
func _side_tone(p: int) -> Color:
	return COLD if p == 0 else HOT


## Interruptor RIVAL / TÚ; `t` lleva la luz de un bando al otro.
func _draw_switch(at: Vector2, t: float, power: float) -> void:
	if power <= 0.01: return
	var to_you := int(_it["p"]) == 0
	var knob := t if to_you else 1.0 - t
	var half := Vector2(34, 8.5)
	Art.box(_face, Rect2(at - half, half * 2.0), Color(0.04, 0.055, 0.095, 0.94 * power), Color(1, 1, 1, 0.9 * power), 3, 1)
	var tone := HOT.lerp(COLD, knob)
	Art.box(_face, Rect2(at + Vector2(lerpf(-32.0, 1.0, knob), -6.5), Vector2(31, 13)), Color(tone, 0.9 * power), Color(tone, 0), 2, 0)
	Art.label(_face, Digital.word(RIVAL), at + Vector2(-16.5, 0), 9, Color(1, 1, 1, power * (1.0 - 0.45 * knob)), 0.5, 30.0, 6)
	Art.label(_face, Digital.word(YOU), at + Vector2(16.5, 0), 9, Color(1, 1, 1, power * (0.55 + 0.45 * knob)), 0.5, 30.0, 6)


func _draw_change() -> void:
	if _splashing(): _draw_splash()
	if not _it.has("target"): return
	var taker: int = _it["p"]
	var alpha := _left()
	if not _flying():
		var object: Dictionary = _it["cell"][2]
		var p: int = _it["cell"][0]
		if int(object.get("card", -1)) < 0: return
		_draw_tuned(_quad(_rest_of(p, object)), _card_texture(int(object["card"]), bool(object.get("face", true))), 0.0, minf(float(_it["age"]) / 0.25, 1.0))
		return
	var u: float = _flight["u"]
	var pose := _carried(u)
	if u < 1.0:
		var f := smoothstep(0.2, 0.74, u)
		for i in 4:
			var back := f - 0.13 * (i + 1)
			if back <= 0.02 or f >= 0.999: continue
			var ghost := pose.duplicate()
			ghost["at"] = (_flight["from"] as Vector2).lerp(_flight["to"], back)
			Digital.neon(_face, Digital.closed(_quad(ghost)), Color(_side_tone(1 - taker).lerp(_side_tone(taker), back), 0.65 - 0.14 * i), 1.1)
		Paint.shade(_face, _quad({"at": pose["at"], "roll": pose["roll"]}), Vector2(3, 6), 0.5)
	if u < 1.0 or alpha > 0.01:
		var q := _quad(pose)
		Paint.card(_face, q, _flight["texture"])
		Digital.neon(_face, Digital.closed(q), Color(_side_tone(1 - taker).lerp(_side_tone(taker), smoothstep(0.1, 0.4, u)), alpha), 1.5)
	if u < 0.4: _draw_tuned(_quad(pose), _flight["texture"], smoothstep(0.02, 0.2, u), 1.0 - smoothstep(0.24, 0.4, u))


func _rest_of(p: int, object: Dictionary) -> Dictionary:
	return {"at": _it["target"], "roll": (PI if p == 1 else 0.0) + (PI / 2 if bool(object.get("defense", false)) else 0.0)}


## La carta partida en dos señales, con sus ondas y el interruptor debajo. `t` = cambio de bando.
func _draw_tuned(q: PackedVector2Array, texture: Texture2D, t: float, power: float) -> void:
	if power <= 0.01: return
	Paint.card(_face, q, texture, Color(1, 1, 1, power))
	for side in 2:
		var a := 0.5 * side
		var tone := HOT if Digital.spot(q, a + 0.25, 0.5).x < _middle(q).x else COLD   # la del rival esta del reves
		Digital.plate(_face, PackedVector2Array([Digital.spot(q, a, 0), Digital.spot(q, a + 0.5, 0), Digital.spot(q, a + 0.5, 1), Digital.spot(q, a, 1)]), Color(tone, 0.4 * power))
	Digital.neon(_face, PackedVector2Array([Digital.spot(q, 0.5, -0.1), Digital.spot(q, 0.5, 1.1)]), Color(1, 1, 1, power), 1.6)
	var middle := _middle(q)
	for i in 3:
		var beat := 0.5 + 0.5 * sin(_time * 9.0 - i * 1.4)
		for side: float in [-1.0, 1.0]:
			var arc := PackedVector2Array()
			for k in 17:
				var angle := lerpf(-1.05, 1.05, k / 16.0)
				arc.append(middle + Vector2(side * (30.0 + i * 7.0 + 6.0 * cos(angle)), (26.0 + i * 5.0) * sin(angle)))
			Digital.neon(_face, arc, Color(HOT if side < 0.0 else COLD, power * (0.35 + 0.65 * beat)), 1.5)
	var low := maxf(maxf(q[0].y, q[1].y), maxf(q[2].y, q[3].y))
	_draw_switch(Vector2(middle.x, low + 15.0), t, power)


func _draw_change_light() -> void:
	if not _it.has("target"): return
	var taker: int = _it["p"]
	var u := maxf(float(_flight.get("u", 0.0)), 0.0)
	var from: Vector2 = _it["target"]
	var mark := (1.0 - smoothstep(0.3, 0.6, u)) * minf(float(_it["age"]) / 0.25, 1.0)
	Digital.lit_cell(_light, _home(from), _side_tone(1 - taker), mark, 0.25)
	if not _flying(): return
	var to: Vector2 = _flight["to"]
	Digital.lit_cell(_light, _home(to), _side_tone(taker), smoothstep(0.3, 0.6, u) * _left(), 0.4)


func _draw_change_shine() -> void:
	if not _flying() or float(_flight["u"]) < 1.0: return
	var to: Vector2 = _flight["to"]
	var t := float(_it["idle"]) / SHED
	var tone := _side_tone(int(_it["p"]))
	Digital.rising(_shine, _home(to), tone, t * 1.5, 90.0, 0.9)


# --- Pot of Greed ------------------------------------------------------------------------------

func _pot_place() -> Vector2:
	return _spot(_it["at"]) - Vector2(0, _height() * ease(clampf(float(_it["age"]) / POT_RISE, 0.0, 1.0), 0.4) + 2.0 * sin(_time * 3.0))


func _mouth() -> Vector2:
	return _spot(_it["at"]) - Vector2(0, _height() + POT_WIDE * 0.45)


func _pot_shape() -> PackedVector2Array:
	var spit := sin(float(_it["spat"]) * PI)
	var size := Vector2(POT_WIDE, POT_WIDE) * (0.4 + 0.6 * ease(clampf(float(_it["age"]) / POT_RISE, 0.0, 1.0), 0.4)) * Vector2(1.0 + 0.1 * spit, 1.0 - 0.1 * spit)
	var out := PackedVector2Array()
	for i in range(0, POT.size(), 2): out.append(_pot_place() + (Vector2(POT[i], POT[i + 1]) - Vector2(0.5, 0.5)) * size)
	return out


func _draw_pot_skin(canvas: Node2D, tint: Color) -> void:
	var texture := CardDB.card_texture(POT_CARD)
	if texture == null: return
	canvas.draw_polygon(_pot_shape(), PackedColorArray([tint]), _pot_uvs(POT, ART[int(texture.has_meta("enlarged"))]), texture)


func _draw_pot() -> void:
	var alpha := _left() * minf(float(_it["age"]) / 0.12, 1.0)
	_draw_pot_skin(_face, Color(0.42, 0.72, 0.5, 0.86 * alpha))
	Digital.neon(_face, Digital.closed(_pot_shape()), Color(GREED, 0.85 * alpha), 1.2)


func _draw_pot_light() -> void:
	var alpha := _left()
	var at: Vector2 = _it["at"]
	var place := _pot_place()
	Digital.lit_cell(_light, Digital.cell(_it["p"], _it["z"]), GREED, alpha, 0.34)
	_ring(at, 40.0, Color(GREED, alpha), 1.3)
	_blend(_light, [place + Vector2(-42, 26), place + Vector2(42, 26), _spot(at + Vector2(26, 0)), _spot(at + Vector2(-26, 0))], [Color(GREED, 0.08 * alpha), Color(GREED, 0.08 * alpha), Color(GREED, 0.4 * alpha), Color(GREED, 0.4 * alpha)])
	_blob(_light, place, Vector2(230, 210), Color(GREED, 0.4 * alpha))


func _draw_pot_shine() -> void:
	var alpha := _left()
	var spit := sin(float(_it["spat"]) * PI)
	var mouth := _mouth()
	_blob(_shine, mouth, Vector2(120, 60), Color(GREED, (0.25 + 0.7 * spit) * alpha * _laughing()))
	Digital.rays(_shine, mouth, 12, 10.0, 46.0, GREED, 5, spit * alpha)


# --- dibujo ------------------------------------------------------------------------------------

func _draw_light() -> void:
	match str(_it.get("kind", "")):
		"raigeki": _draw_aimed()
		"swords":
			for i in 3: _draw_sword_light(i)
			_draw_fence()
		"reborn":
			if _flying(): _draw_reborn_light()
		"heart": _draw_change_light()
		"pot": _draw_pot_light()


func _draw_face() -> void:
	super()
	match str(_it.get("kind", "")):
		"swords":
			var shown := _sword_age(2) - SWORD_FALL
			Digital.caption(_face, Digital.word(TURNS), _spot(Vector2(525, _sword_at(0).y)) - Vector2(0, 128), 22, Color(BLADE, smoothstep(0.06, 0.2, shown) * (1.0 - smoothstep(0.7, 1.0, _sword_gone()))))
		"heart":
			if not _flying() or float(_flight["u"]) < 1.0: return
			var t := float(_it["idle"]) / SHED
			Digital.caption(_face, Digital.word(UNTIL_END), _spot(_flight["to"]) - Vector2(0, 56), 14, Color(_side_tone(int(_it["p"])).lightened(0.3), smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.75, 1.0, t))))
		"pot":
			var mouth := _mouth()
			Digital.caption(_face, Digital.word(TWO_CARDS), Vector2(mouth.x, maxf(mouth.y - 24.0, 14.0)), 18, Color(GREED, _laughing() * _left()))


## Lo que solo es luz: la carta a medio rehacer, las dos mitades y la olla.
func _draw_holo() -> void:
	match str(_it.get("kind", "")):
		"reborn":
			if _flying() and float(_flight["u"]) > 0.34: Digital.slice(_holo, _remade(_flight["u"]), _flight["texture"], 0.0, _unmade(_flight["u"]), Color(LIFE, 1.0))
		"heart":
			if _splashing(): _draw_halves(_holo, false)
		"pot": _draw_pot_skin(_holo, Color(GREED, 0.9 * _left()))


func _draw_shine() -> void:
	_draw_storm()
	match str(_it.get("kind", "")):
		"swords":
			for i in 3:
				var t := (_sword_age(i) - SWORD_FALL) / 0.25
				if t > 0.0 and t < 1.0: Digital.rays(_shine, _spot(_sword_at(i)), 14, 8.0, 44.0, BLADE, i, 1.0 - t)
		"reborn":
			if _flying():
				var u: float = _flight["u"]
				_draw_helices(true, _shine)
				var s := _unmade(u)
				if s > 0.0 and s < 1.0: Digital.scanner(_shine, _remade(u), s, LIFE, smoothstep(0.36, 0.42, u))
				if u > 0.42 and u < 1.0: Digital.brackets(_shine, _remade(u), Color(1, 1, 1, 0.9 * (1.0 - smoothstep(0.74, 0.86, u))), 1.6)
				var to: Vector2 = _flight["to"]
				if u >= 1.0: Digital.rising(_shine, _home(to), LIFE, 0.25 + 0.75 * (1.0 - _left()), 90.0, 1.0)
		"heart":
			if _splashing(): _draw_splash_shine()
			_draw_change_shine()
		"pot": _draw_pot_shine()
