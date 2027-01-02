extends RefCounted
## Barras de fases de Kaiba (LauncherSettings.phase_look): "capsule", "rail" y "track". Caben en el pasillo
## entre las dos filas de monstruos. La lamina (tools/duel_panel_kaiba.py) trae por jugador cuatro franjas:
## en reposo, recorrida, fase actual y fase a la que se puede pasar; duel_phase_bar.gd delega aqui cuando
## `style` no esta vacio. El turno va en una placa a juego en la esquina de abajo a la izquierda, bajo el
## deck de fusion (CORNER); en la pista de datos, dentro de la barra.

const Coat = preload("res://scenes/duel/duel_kaiba_skin.gd")
const Art = preload("res://scenes/duel/duel_panel_art.gd")
const FIELD := 230.0                # x del campo en la mesa de 800
const AREA := Rect2(263, 283, 460, 34)
const PLATE := Rect2(263, 283.2, 54, 33.6)       # la placa del turno en la lamina, antes de la barra...
const CORNER := Vector2(294, 522)                # ...y donde se pone, en la mesa
const TRACK_TURN := Vector2(525, 300)            # en la pista de datos el turno va en su centro
const FLIP := [0x30, 0x80]                       # de cuando a cuando cambia de color la placa (`intro`)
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
		var from := _start()
		var edge := lerpf(from, AREA.end.x, clampf((intro - 0x30) / 200.0, 0.0, 1.0))
		_cut(canvas, player, Row.IDLE, from, edge)
		_cut(canvas, 1 - player, Row.IDLE, edge, AREA.end.x)
		for k in 6: _letters(canvas, k, player if key_rect(k).get_center().x < edge else 1 - player, false, false, shortcuts)
		if edge > from and edge < AREA.end.x: _line(canvas, edge, player)
		_turn(canvas, player, state[5], clampf((intro - FLIP[0]) / (FLIP[1] - FLIP[0]), 0.0, 1.0), edge)
		return
	_cut(canvas, player, Row.IDLE, _start(), AREA.end.x)
	var shown := clampf(state[2] / 128.0, 0.0, 1.0)
	if phase >= 0:
		var key := key_rect(phase)
		# En la capsula los dientes de luz llegan hasta la fase actual; en las otras, las teclas ya pasadas.
		_cut(canvas, player, Row.DONE, AREA.position.x + 55.0, key.end.x - 2.0 if style == "capsule" else key.position.x)
	for k in 6:
		if k == phase: _key(canvas, player, Row.NOW, k, shown)
		elif k == state[4]: _key(canvas, player, Row.NEXT, k, 1.0)
		_letters(canvas, k, player, k == phase, k == state[4], shortcuts)
	_turn(canvas, player, state[5], 1.0, AREA.end.x)


## Donde empieza la barra en la lamina: la placa del turno se dibuja aparte.
static func _start() -> float:
	return AREA.position.x if style == "track" else PLATE.end.x


static func _line(canvas: CanvasItem, x: float, player: int) -> void:
	for wide: Array in [[7.0, 0.16], [3.0, 0.35], [1.0, 0.95]]:
		canvas.draw_rect(Rect2(x - wide[0] / 2.0, 288, wide[0], 24), Color(GLOW[player].lightened(0.6), wide[1]))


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


## `swept`: cuanto ha cambiado ya la placa al color del nuevo jugador (0-1); `edge`: por donde va la luz en la barra.
static func _turn(canvas: CanvasItem, player: int, turn: int, swept: float, edge: float) -> void:
	var bar: GDScript = load("res://scenes/duel/duel_phase_bar.gd")
	var word: String = bar.TURN_TEXT.get(Assets.lang, bar.TURN_TEXT["e"])
	if style == "track":
		var on := edge > TRACK_TURN.x
		var digits := str(turn if on else maxi(turn - 1, 1))
		var wide: float = Art._width(Art.font(), digits, 15)
		var left: float = Art.label(canvas, word.to_upper(), TRACK_TURN + Vector2(-24, 0.2), 9, INK[player if on else 1 - player].lightened(0.35), 0.0, 44.0 - wide, 6)
		Art.label(canvas, digits, TRACK_TURN + Vector2(-24.0 + left + 5.0 + (43.0 - left - wide) / 2.0, 0), 15, Color.WHITE)
		return
	var middle := PLATE.get_center()
	# La barra entera lleva la inclinacion del centro de la mesa: aqui se cambia por la de su esquina.
	canvas.draw_set_transform_matrix(DuelCamera.affine_at(bar.CENTER).affine_inverse() * DuelCamera.affine_at(CORNER, true) * Transform2D(0.0, CORNER - middle))
	var x := lerpf(PLATE.position.x, PLATE.end.x, swept)
	_cut(canvas, player, Row.IDLE, PLATE.position.x, x)
	_cut(canvas, 1 - player, Row.IDLE, x, PLATE.end.x)
	var mine := swept >= 0.5
	var number := str(turn if mine else maxi(turn - 1, 1))
	var room := 22.0 if number.length() < 2 else 18.0 if number.length() < 3 else 14.0
	Art.label(canvas, word.to_upper(), middle + Vector2(-17.5, 0.2), 7, INK[player if mine else 1 - player].lightened(0.35), 0.0, room, 5)
	Art.label(canvas, number, middle + Vector2(17.5, 0), 14, Color.WHITE, 1.0)
	if swept > 0.0 and swept < 1.0: _line(canvas, x, player)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)
