extends RefCounted
## Barras de fases de Kaiba (LauncherSettings.phase_look): "capsule", "rail" y "track", con el turno en
## una placa a juego a la izquierda. Caben en el pasillo entre las dos filas de monstruos. La lamina
## (tools/duel_panel_kaiba.py) trae por jugador cuatro franjas: en reposo, recorrida, fase actual y fase
## a la que se puede pasar; duel_phase_bar.gd delega aqui cuando `style` no esta vacio.

const Coat = preload("res://scenes/duel/duel_kaiba_skin.gd")
const Art = preload("res://scenes/duel/duel_panel_art.gd")
const FIELD := 230.0                # x del campo en la mesa de 800
const AREA := Rect2(263, 283, 460, 34)
const TURN := Rect2(267, 287.5, 46, 25)
const TRACK_TURN := Rect2(491, 289, 68, 22)      # en la pista de datos el turno va en su centro
const ROWS := 8.0
enum Row { IDLE, DONE, NOW, NEXT }
## Centro de cada tecla (en el campo), medio ancho, y donde van la letra y el atajo respecto a el.
const STYLES := {
	"capsule": {"keys": [150.0, 208.0, 266.0, 324.0, 382.0, 440.0], "half": 28.0, "size": 12, "hint": Vector2(17, -2.6)},
	"rail": {"keys": [142.0, 192.0, 242.0, 348.0, 398.0, 448.0], "half": 25.0, "size": 12, "hint": Vector2(14.5, -2.6)},
	"track": {"keys": [130.25, 176.75, 223.25, 359.75, 406.25, 452.75], "half": 23.2, "size": 12, "hint": Vector2(14, -2.4)},
}
const INK := [Color("9cc6f2"), Color("f0aca6")]
const GLOW := [Color("2b8dff"), Color("ff4a44")]

static var style := ""


static func turn_rect() -> Rect2:
	return TRACK_TURN if style == "track" else TURN


static func key_rect(k: int) -> Rect2:
	var look: Dictionary = STYLES[style]
	return Rect2(FIELD + look["keys"][k] - look["half"] + (3.0 if style == "track" else 0.0), AREA.get_center().y - 12.0, look["half"] * 2.0, 24.0)


## `state` como en duel_phase_bar.set_state: jugador, fase, fundido, entrada, tecla señalada y turno.
static func paint(canvas: CanvasItem, state: Array, shortcuts: Dictionary) -> void:
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var player: int = state[0]
	var phase: int = state[1]
	var intro: float = state[3]
	if intro < 0x200:
		# Cambio de turno: una linea de luz recorre la barra y la deja con el color del otro jugador.
		var edge := lerpf(AREA.position.x, AREA.end.x, clampf((intro - 0x30) / 200.0, 0.0, 1.0))
		_cut(canvas, player, Row.IDLE, AREA.position.x, edge)
		_cut(canvas, 1 - player, Row.IDLE, edge, AREA.end.x)
		for k in 6: _letters(canvas, k, player if key_rect(k).get_center().x < edge else 1 - player, false, false, shortcuts)
		var mine := turn_rect().get_center().x < edge
		_turn(canvas, player if mine else 1 - player, state[5] if mine else maxi(state[5] - 1, 1))
		if edge > AREA.position.x and edge < AREA.end.x:
			for wide: Array in [[7.0, 0.16], [3.0, 0.35], [1.0, 0.95]]:
				canvas.draw_rect(Rect2(edge - wide[0] / 2.0, 288, wide[0], 24), Color(GLOW[player].lightened(0.6), wide[1]))
		return
	_cut(canvas, player, Row.IDLE, AREA.position.x, AREA.end.x)
	var shown := clampf(state[2] / 128.0, 0.0, 1.0)
	if phase >= 0:
		var key := key_rect(phase)
		# En la capsula los dientes de luz llegan hasta la fase actual; en las otras, las teclas ya pasadas.
		_cut(canvas, player, Row.DONE, AREA.position.x + 55.0, key.end.x - 2.0 if style == "capsule" else key.position.x)
	for k in 6:
		if k == phase: _key(canvas, player, Row.NOW, k, shown)
		elif k == state[4]: _key(canvas, player, Row.NEXT, k, 1.0)
		_letters(canvas, k, player, k == phase, k == state[4], shortcuts)
	_turn(canvas, player, state[5])


static func _uv(point: Vector2, player: int, row: int) -> Vector2:
	return Vector2((point.x - AREA.position.x) / AREA.size.x, ((point.y - AREA.position.y) / AREA.size.y + player * 4 + row) / ROWS)


static func _cut(canvas: CanvasItem, player: int, row: int, from: float, to: float) -> void:
	if to - from < 0.1: return
	_shape(canvas, [Vector2(from, 283.2), Vector2(to, 283.2), Vector2(to, 316.8), Vector2(from, 316.8)], player, row, 1.0)


## Una tecla; en la pista de datos es una flecha encajada en la siguiente.
static func _key(canvas: CanvasItem, player: int, row: int, k: int, alpha: float) -> void:
	var rect := key_rect(k)
	if style != "track":
		_shape(canvas, [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)], player, row, alpha)
		return
	var middle := rect.get_center().y
	var left := rect.position.x - 3.0
	var right := rect.end.x - 3.0
	_shape(canvas, [Vector2(left, middle - 8), Vector2(right, middle - 8), Vector2(right + 6, middle), Vector2(right, middle + 8), Vector2(left, middle + 8), Vector2(left + 6, middle)],
		player, row, alpha)


static func _shape(canvas: CanvasItem, points: Array, player: int, row: int, alpha: float) -> void:
	var uvs := PackedVector2Array()
	for point: Vector2 in points: uvs.append(_uv(point, player, row))
	canvas.draw_colored_polygon(PackedVector2Array(points), Color(1, 1, 1, alpha), uvs, Coat.texture("phase_" + style))


static func _letters(canvas: CanvasItem, k: int, player: int, now: bool, next: bool, shortcuts: Dictionary) -> void:
	var look: Dictionary = STYLES[style]
	var at := key_rect(k).get_center()
	var hint: bool = shortcuts.has(k)
	var middle := at + Vector2(3.0 if now and style == "capsule" else 0.0, 0.3) - Vector2(3.0 if hint else 0.0, 0)
	var size: int = look["size"]
	var font: Font = Art.font()
	var word: String = ["DP", "SP", "M1", "BP", "M2", "EP"][k]
	if now:
		var origin := middle + Vector2(-Art._width(font, word, size) / 2.0, (font.get_ascent(size) - font.get_descent(size)) / 2.0)
		canvas.draw_string_outline(font, origin, word, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 4, Color(GLOW[player].darkened(0.45), 0.55))
	Art.label(canvas, word, middle, size, Color.WHITE if now else Color("ffe2a0") if next else INK[player], 0.5)
	if hint: Art.label(canvas, shortcuts[k], at + look["hint"], 7, Color("d8e8f8", 1.0 if now or next else 0.75), 0.5)


static func _turn(canvas: CanvasItem, player: int, turn: int) -> void:
	var bar: GDScript = load("res://scenes/duel/duel_phase_bar.gd")
	var word: String = bar.TURN_TEXT.get(Assets.lang, bar.TURN_TEXT["e"])
	var middle := turn_rect().get_center()
	var digits := str(turn)
	if style == "track":
		var wide: float = Art._width(Art.font(), digits, 15)
		var left: float = Art.label(canvas, word.to_upper(), middle + Vector2(-24, 0.2), 9, INK[player].lightened(0.35), 0.0, 44.0 - wide, 6)
		Art.label(canvas, digits, middle + Vector2(-24.0 + left + 5.0 + (43.0 - left - wide) / 2.0, 0), 15, Color.WHITE)
		return
	var room := 22.0 if digits.length() < 2 else 18.0 if digits.length() < 3 else 14.0
	Art.label(canvas, word.to_upper(), middle + Vector2(-17.5, 0.2), 7, INK[player].lightened(0.35), 0.0, room, 5)
	Art.label(canvas, digits, middle + Vector2(17.5, 0), 14, Color.WHITE, 1.0)
