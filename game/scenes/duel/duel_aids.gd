extends "res://scenes/duel/duel_spell_families.gd"
## Ayudas del cursor (LauncherSettings.hover_aids; no existe en el original; Yugi y Kaiba). Con el
## cursor sobre un campo, un equipo o una carta continua se iluminan desde abajo los monstruos a los
## que afecta, con lo que gana o pierde cada uno por esa carta; sobre un monstruo, las cartas que lo
## afectan. Los monstruos equipados llevan en una esquina un sello con la ilustracion del equipo.
##
## A quien afecta cada carta lo dice duel_affect.gd, el mismo recorrido de vinculos del original,
## que deja de pintar sus iconos.

const DataLink := preload("res://scenes/duel/duel_data_link.gd")
const CORNER := Vector2(23, 33)    # sitio del sello, desde el centro de la casilla
const SEAL := 10.5
const SEEN := 15.0
const APPEARS := 0.16
const BITE := 3.0                  # lo que el enlace pisa cada carta

var affect: DuelAffect
var link := "beam"                 # LauncherSettings.equip_link
var _data := DataLink.new()        # los enlaces de Kaiba
var _power := 0.0
var _hover := {}                   # {at, tone, cell, object, marks: [{at, cell, object, up, tone, text, equip}]}
var _wanted := {}
var _badges: Array = []            # {p, z, at, cards: [id], cells}


func _init() -> void:
	super()
	name = "CursorAids"


func reset() -> void:
	_power = 0.0
	_hover = {}
	_wanted = {}
	_badges = []
	_refresh()


func busy() -> bool:
	return _power > 0.0 or not _badges.is_empty()


## Un tick nativo, con la carta bajo el cursor y los vinculos ya reunidos por duel_affect.gd.
func step(hover: Dictionary) -> void:
	_badges = _equipped()
	_wanted = {} if hover.is_empty() or _visual.busy() else _links(int(hover["p"]) & 1, int(hover["loc"]) + int(hover["i"]), int(hover["loc"]))


func _process(delta: float) -> void:
	if _visual == null: return
	delta = NativeClock.ticks(delta) / NativeClock.HZ
	_time += delta
	# Al pasar a otra carta se apaga lo anterior antes de encender lo nuevo.
	var same: bool = not _wanted.is_empty() and _hover.get("cell") == _wanted["cell"]
	if same or _power <= 0.0: _hover = _wanted
	_power = move_toward(_power, 1.0 if not _wanted.is_empty() and is_same(_hover, _wanted) else 0.0, delta / APPEARS)
	_data.style = link
	_data.step(delta, _power)
	if busy() or _drawn: _refresh()


func _address(p: int, z: int) -> int:
	return DuelMem.zone(p, z)


func _index(p: int, z: int) -> int:
	return stats._duel.m.u16(_address(p, z)) & 0xfff


## Casillas [p, z] de los equipos del monstruo.
func _equips(p: int, z: int) -> Array:
	var m = stats._duel.m
	var base := _address(p, z)
	var out := []
	for i in m.u16(base + 0x88):
		var link: int = m.u16(base + 8 + i * 2)
		if m.u8(base + 0x48 + i * 2) == 1 and (link >> 8) > 4 and _index(link & 1, link >> 8) != 0: out.append([link & 1, link >> 8])
	return out


## Monstruos a la vista con algun equipo ya puesto.
func _equipped() -> Array:
	var out := []
	for p in 2:
		for z in 5:
			var object: Dictionary = _visual.table.field[p][z]
			if _index(p, z) == 0 or not _settled(p, z): continue
			var cards := []
			var cells := _equips(p, z)
			for cell: Array in cells:
				var equip: Dictionary = _visual.table.field[cell[0]][cell[1]]
				if int(equip.get("card", -1)) >= 0 and not equip.has("moving") and not _visual.aloft(equip): cards.append(int(equip["card"]))
			if cards.is_empty(): continue
			var corner := Vector2(CORNER.y, CORNER.x) if bool(object.get("defense", false)) else CORNER
			out.append({"p": p, "z": z, "cells": cells, "cards": cards, "at": DuelGeometry.zone(p, z) + corner * Vector2(1, -1 if p == 0 else 1)})
	return out


## La carta esta quieta en su casilla y ninguna animacion la tiene.
func _settled(p: int, z: int) -> bool:
	var object: Dictionary = _visual.table.field[p][z]
	return int(object.get("card", -1)) >= 0 and not object.has("moving") and not _visual.aloft(object) and not _visual.hides(DuelGeometry.zone(p, z))


func _links(p: int, z: int, group: int) -> Dictionary:
	if group not in [0, 5, 10] or z > 10 or not _settled(p, z): return {}
	var found := {}
	for mark: Array in affect._marks:
		if [mark[0], mark[1]] != [p, z]: found[[mark[0], mark[1]]] = true
	var mine := _equips(p, z) if z < 5 else []
	var marks := []
	for cell: Array in found:
		if not _settled(cell[0], cell[1]): continue
		var mark := {"cell": cell, "at": DuelGeometry.zone(cell[0], cell[1]), "object": _visual.table.field[cell[0]][cell[1]], "text": "", "up": true}
		var monster: Array = cell if int(cell[1]) < 5 else [p, z]
		var source: Array = [p, z] if int(cell[1]) < 5 else cell
		mark["equip"] = source in (mine if z < 5 else _equips(monster[0], monster[1]))
		mark["tone"] = _card_tone(source)
		if int(monster[1]) < 5 and int(source[1]) > 4:
			var gain := _given(monster, source)
			if gain != [0, 0]:
				mark["text"] = _written(gain)
				mark["up"] = int(gain[0]) + int(gain[1]) > 0
				if int(cell[1]) < 5 and not mark["equip"]: mark["tone"] = LEAF if mark["up"] else RED
		marks.append(mark)
	if marks.is_empty(): return {}
	return {"cell": [p, z], "at": DuelGeometry.zone(p, z), "object": _visual.table.field[p][z], "tone": _card_tone([p, z]) if z > 4 else marks[0]["tone"], "marks": marks}


func _card_tone(cell: Array) -> Color:
	var card := int(_visual.table.field[cell[0]][cell[1]].get("card", -1))
	return CARDS[card][1] if CARDS.has(card) else GOLD


## [ATK, DEF] que da al monstruo solo esa carta: lo que cambia si el motor la da por anulada.
func _given(monster: Array, source: Array) -> Array:
	var m = stats._duel.m
	var flags := _address(source[0], source[1]) + 0x8f
	var kept: int = m.u8(flags)
	var now: Array = stats._current(monster[0], monster[1])
	m.set_u8(flags, kept | 4)
	var without: Array = stats._current(monster[0], monster[1])
	m.set_u8(flags, kept)
	return [int(now[0]) - int(without[0]), int(now[1]) - int(without[1])]


static func _written(gain: Array) -> String:
	var text := "%+d" % gain[0]
	if int(gain[0]) != int(gain[1]):
		if int(gain[1]) == 0: text = "ATK %+d" % gain[0]
		elif int(gain[0]) == 0: text = "DEF %+d" % gain[1]
		else: text = "%+d / %+d" % gain
	return text.replace("-", "−")


# --- dibujo ------------------------------------------------------------------------------------

## Parejas [equipo, monstruo] que se unen con el enlace digital.
func _wires() -> Array:
	if link not in DataLink.STYLES or _hover.is_empty(): return []
	var mine: Array = _hover["cell"]
	return _hover["marks"].filter(_digital).map(func(mark: Dictionary) -> Array: return [mine, mark["cell"]] if int(mine[1]) > 4 else [mark["cell"], mine])


func _digital(mark: Dictionary) -> bool:
	return mark["equip"] and link in DataLink.STYLES


func _wired() -> bool:
	return link in DataLink.STYLES and not _hover.is_empty() and _hover["marks"].any(_digital)


func _draw() -> void:
	if _power > 0.0: draw_rect(Rect2(DuelGeometry.FIELD_X, 0, 570, 600), Color(0.0, 0.0, 0.05, (0.42 if _wired() else 0.2) * _power))


func _draw_light() -> void:
	if _power <= 0.0: return
	var breath := _power * (0.88 + 0.12 * sin(_time * 4.0))
	if not _wired(): _under(_hover["at"], _hover["tone"], 0.7 * breath)
	for mark: Dictionary in _hover["marks"]:
		if not _digital(mark): _under(mark["at"], mark["tone"], breath)


func _draw_face() -> void:
	if _power > 0.0:
		if _wired(): _data.draw(_face, _wires(), _power)
		_over(_hover["cell"], _hover["object"], _hover["tone"], _power, not _wired())
		for mark: Dictionary in _hover["marks"]: _over(mark["cell"], mark["object"], mark["tone"], _power, not _digital(mark))
	for badge: Dictionary in _badges: _draw_badge(badge)
	if _power <= 0.0: return
	# El valor va sobre el monstruo; con el cursor en el, sobre cada carta que se lo da.
	for mark: Dictionary in _hover["marks"]:
		if _digital(mark): _data.chip(_face, _spot(mark["at"]) + Vector2(0, 17), mark["text"], mark["up"], _power)
		else: _draw_chip(_spot(mark["at"]) + Vector2(0, 10), mark)


## Enlace recto del equipo al monstruo, este donde este el cursor: luz por encima de las cartas, de
## borde a borde. `link` elige rayo, destellos o trenza.
func _draw_tie(mark: Dictionary) -> void:
	var ends := [_hover, mark] if int(_hover["cell"][1]) > 4 else [mark, _hover]
	var from := _rim(ends[0], ends[1])
	var to := _rim(ends[1], ends[0])
	var way := (to - from).normalized()
	from -= way * BITE
	to += way * BITE
	var head := smoothstep(0.0, 1.0, _power)
	var tone := Color(mark["tone"], _power)
	if link == "beam":
		_tube(_shine, _strand(from, to, 0.0, head, 0.0, 0.0, 0.85, 0.9), tone)
		for i in 2: _comet(from, to, fposmod(_time * 0.8 + i * 0.5, 1.0) * head, 0.3, 0.75, tone)
	elif link == "sparks":
		for i in 3: _comet(from, to, fposmod(_time * 0.75 + i / 3.0, 1.0) * head, 0.42, 0.85, tone)
	else:
		for k in 2: _tube(_shine, _strand(from, to, 0.0, head, 4.5, k * PI, 0.42, 0.9), tone)
	_flare(from, 0.6, tone)
	_flare(to, (0.85 + 0.15 * sin(_time * 5.0)) * head, tone)


## Hebra de luz afinada en las puntas; con `swing` ondula y avanza.
func _strand(from: Vector2, to: Vector2, tail: float, head: float, swing: float, phase: float, width: float, alpha: float) -> Array:
	var side := (to - from).normalized().orthogonal()
	var path := []
	for k in 25:
		var f := lerpf(tail, head, k / 24.0)
		var swell := sin(f * PI)
		path.append([from.lerp(to, f) + side * swing * swell * sin(f * TAU * 1.5 - _time * 5.0 + phase), width * (0.35 + 0.65 * swell), alpha])
	return path


## Destello que corre del equipo al monstruo, con su estela.
func _comet(from: Vector2, to: Vector2, go: float, long: float, width: float, tone: Color) -> void:
	var tail := maxf(go - long, 0.0)
	if go - tail < 0.02: return
	var alive := smoothstep(0.0, 0.15, go) * (1.0 - smoothstep(0.85, 1.0, go))
	var path := []
	for k in 9: path.append([from.lerp(to, lerpf(tail, go, k / 8.0)), width * k / 8.0, tone.a * alive * k / 8.0])
	_tube(_shine, path, tone)
	_blob(_shine, from.lerp(to, go), Vector2(20, 20), Color(tone.lightened(0.6), tone.a * alive))


## Brillo de cuatro puntas donde la luz toca la carta.
func _flare(at: Vector2, size: float, tone: Color) -> void:
	_blob(_shine, at, Vector2(44, 44) * size, tone)
	_blob(_shine, at, Vector2(15, 15) * size, Color(1, 1, 1, tone.a))
	var white := Color(tone.lightened(0.7), tone.a)
	for i in 4:
		var ray := Vector2.from_angle(i * PI / 2) * size
		_blend(_shine, [at + ray.orthogonal() * 1.5, at - ray.orthogonal() * 1.5, at + ray * 15.0], [white, white, Color(tone, 0)])


## Punto del borde de la carta `one` por donde sale la recta hacia la carta `other`.
func _rim(one: Dictionary, other: Dictionary) -> Vector2:
	var quad := _quad(_lying(one["cell"], one["object"]))
	var heart := (quad[0] + quad[1] + quad[2] + quad[3]) / 4.0
	var far := _quad(_lying(other["cell"], other["object"]))
	var goal := (far[0] + far[1] + far[2] + far[3]) / 4.0
	for i in 4:
		var hit: Variant = Geometry2D.segment_intersects_segment(heart, goal, quad[i], quad[(i + 1) % 4])
		if hit != null: return hit
	return heart


func _draw_shine() -> void:
	if _power <= 0.0: return
	for mark: Dictionary in _hover["marks"]:
		if mark["equip"] and link != "off" and not _digital(mark): _draw_tie(mark)
	for mark: Dictionary in _hover["marks"]:
		if not _digital(mark): _motes(mark["at"], 40.0, 60.0, mark["tone"], 12, 0.8 * _power, int(mark["at"].x + mark["at"].y))


func _draw_badge(badge: Dictionary) -> void:
	var at := _spot(badge["at"])
	var here: Array = [badge["p"], badge["z"]]
	var card: int = badge["cards"][-1]
	var grown := 0.0
	if _power > 0.0:
		if _hover["cell"] == here: grown = _power
		for mark: Dictionary in _hover["marks"]:
			if not mark["equip"] or mark["cell"] != here: continue
			grown = _power
			card = int(_hover["object"]["card"])
	var radius := lerpf(SEAL, SEEN, grown)
	_seal(CardDB.card_texture(card), CARDS[card][1] if CARDS.has(card) else GOLD, at, radius)
	if badge["cards"].size() < 2: return
	var spot := at + Vector2(0.95, 0.86) * radius
	_face.draw_circle(spot, 8.0, Color(0.06, 0.03, 0.1), true, -1.0, true)
	_face.draw_arc(spot, 8.0, 0, TAU, 24, GOLD, 1.2, true)
	var text := "×%d" % badge["cards"].size()
	_face.draw_string(Art.font(), spot + Vector2(-Art._width(Art.font(), text, 11) / 2.0, 4), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, CREAM)


func _seal(texture: Texture2D, tone: Color, at: Vector2, radius: float) -> void:
	if texture == null: return
	var art: Rect2 = ART[int(texture.has_meta("enlarged"))]
	var size := texture.get_size()
	var cut := 0.49 * minf(art.size.x * size.x, art.size.y * size.y)
	var edge := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 32:
		var ray := Vector2.from_angle(i * TAU / 32)
		edge.append(at + ray * radius)
		uvs.append(art.get_center() + ray * cut / size)
	_face.draw_circle(at + Vector2(1, 2), radius + 3.0, Color(0, 0, 0, 0.6), true, -1.0, true)
	_face.draw_circle(at, radius + 2.6, Color(0.06, 0.03, 0.1), true, -1.0, true)
	_face.draw_colored_polygon(edge, Color.WHITE, uvs, texture)
	edge.append(edge[0])
	_face.draw_polyline(edge, tone, 2.4, true)
	_face.draw_polyline(edge, Color(1, 1, 0.94, 0.9), 0.8, true)


func _draw_chip(at: Vector2, mark: Dictionary) -> void:
	if mark["text"] == "": return
	var up: bool = mark["up"]
	var tone := Color(LEAF if up else RED, _power)
	var font := Art.font()
	var width := Art._width(font, mark["text"], 15) + 27.0
	var box := Rect2(at - Vector2(width / 2.0, 11), Vector2(width, 22))
	Art.box(_face, box, Color(0.03, 0.02, 0.07, 0.94 * _power), tone, 11, 1)
	var tip := box.position + Vector2(12, 11)
	var way := -1.0 if up else 1.0
	_face.draw_colored_polygon(PackedVector2Array([tip + Vector2(-5, -4 * way), tip + Vector2(5, -4 * way), tip + Vector2(0, 5 * way)]), tone)
	_face.draw_string(font, box.position + Vector2(20, 16.5), mark["text"], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, tone.lightened(0.65))
