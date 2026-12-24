extends Node2D
## Barra de fases horizontal en el centro del tablero (no existe en el original). Sustituye al
## panel vertical de fichas pha_s_* de Yugi cuando LauncherSettings.centered_phase_bar esta
## activo. Las fichas se dibujan por codigo y ocupan la franja libre entre las dos filas de
## monstruos (y 284..316). El motor solo recibe el indice de la ficha bajo el puntero (0-5), asi
## que cambiar el dibujo no afecta a las reglas.
##
## Reproduce los estados del panel original (normal_duel.gd, 0x461080):
## - `intro` < 0x200: volteo de entrada al cambiar de jugador; la ficha k espera hasta
##   24k + 64 con el color del jugador anterior y luego gira (se aplasta y se abre) al nuevo.
## - `fade` < 0x80: la fase actual aparece con un fundido.
## - `glow`: ficha a la que se puede pasar (BP, M2 o EP), iluminada al senalarla.

## Separada (LauncherSettings.phase_split): tres fichas a cada lado del ojo tallado en el centro de
## la mesa y el turno en la columna izquierda, entre el cementerio del rival y tu magia de campo.
static var split := false
## Barras propias de Kaiba (LauncherSettings.phase_look); con su `style` vacio se dibujan las fichas.
const Kaiba := preload("res://scenes/duel/duel_phase_kaiba.gd")
const MillenniumEye := preload("res://scenes/duel/duel_millennium_eye.gd")
const SPLIT_TILE := Vector2(38, 24)
const SPLIT_GAP := 3.0
const EYE_HALF := 69.0             # medio hueco para el ojo tallado de los campos modernos
const SMALL_EYE_HALF := 28.0       # para el ojo del milenio (duel_millennium_eye.gd)
const KAIBA_HALF := 36.0           # para el emblema de sus mesas
const SPLIT_TURN := Rect2(268, 285, 44, 30)

const LABELS := ["DP", "SP", "M1", "BP", "M2", "EP"]
const TILE := Vector2(44, 24)
const GAP := 4.0
## Centro de las columnas de monstruos (DuelGeometry.COLUMNS) y de la franja entre filas.
const CENTER := Vector2(525, 300)
const FONT_SIZE := 13
## Jugador 0 (tu) azul y jugador 1 (rival) rojo, como las tiras pha_b_* / pha_r_*.
const COLORS := [Color("2f6fe0"), Color("d23a3a")]
const IDLE := Color(0.05, 0.06, 0.1, 0.82)

## Atajo de teclado {ficha: letra}; la escena lo rellena (normal_duel.gd, _phase_shortcuts).
var shortcuts: Dictionary = {}:
	set(value):
		shortcuts = value
		queue_redraw()
const SHORTCUT_SIZE := 9

## Contador de turnos (de ambos jugadores) a la izquierda de DP; voltea con la primera ficha.
const TURN_TEXT := {"s": "Turno", "e": "Turn", "g": "Zug", "f": "Tour", "i": "Turno", "j": "ターン"}
const TURN_WIDTH := 52.0
const TURN_GAP := 6.0
const TURN_FONT_SIZE := 11

var _state := []


## Lee de los ajustes la forma de la barra: llamar antes de crearla.
static func configure() -> void:
	split = LauncherSettings.phases_split()
	Kaiba.style = LauncherSettings.phase_style()


static func tile_size() -> Vector2:
	return SPLIT_TILE if split else TILE


static func tile_rect(k: int) -> Rect2:
	if Kaiba.style != "": return Kaiba.key_rect(k)
	if split:
		var side := SPLIT_TILE.x * 3 + SPLIT_GAP * 2
		var half := KAIBA_HALF if LauncherSettings.game == "kaiba" else SMALL_EYE_HALF if MillenniumEye.available() else EYE_HALF
		var left := CENTER.x - half - side if k < 3 else CENTER.x + half
		return Rect2(Vector2(left + (k % 3) * (SPLIT_TILE.x + SPLIT_GAP), CENTER.y - SPLIT_TILE.y / 2.0), SPLIT_TILE)
	var width := TILE.x * 6 + GAP * 5
	var x := CENTER.x - width / 2.0 + k * (TILE.x + GAP)
	return Rect2(Vector2(x, CENTER.y - TILE.y / 2.0), TILE)


static func turn_rect() -> Rect2:
	if Kaiba.style != "": return Kaiba.turn_rect()
	if split: return SPLIT_TURN
	var first := tile_rect(0)
	return Rect2(first.position - Vector2(TURN_GAP + TURN_WIDTH, 0), Vector2(TURN_WIDTH, TILE.y))


## Ficha bajo `point` (coordenadas del tablero 800x600) o -1.
static func hit(point: Vector2) -> int:
	for k in 6:
		if tile_rect(k).has_point(point):
			return k
	return -1


## `intro` y `fade` pueden llevar la fraccion del tick para un dibujo suave entre ticks.
func set_state(player: int, phase: int, fade: float, intro: float, glow: int, turn: int) -> void:
	var state := [player, phase, fade, intro, glow, turn]
	if state == _state:
		return
	_state = state
	queue_redraw()


func _draw() -> void:
	if _state.is_empty():
		return
	if Kaiba.style != "":
		Kaiba.paint(self, _state, shortcuts)
		return
	var player: int = _state[0]
	var phase: int = _state[1]
	var fade: float = _state[2]
	var intro: float = _state[3]
	var glow: int = _state[4]
	var font := ThemeDB.fallback_font
	var baseline := (font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) / 2.0
	_draw_turn(font, player, intro, _state[5])
	var tile := tile_size()
	for k in 6:
		var flip := _flip(k, player, intro)
		var owner: int = flip[0]
		var squash: float = flip[1]
		var base: Color = COLORS[owner]
		var active := intro >= 0x200 and k == phase
		var strength := 0.0
		if active:
			strength = 1.0 if fade >= 0x80 else clampf(fade / 128.0, 0.0, 1.0)
		var fill := IDLE.lerp(base, strength * 0.85)
		if k == glow and not active:
			fill = fill.lerp(base.lightened(0.2), 0.45)
		var box := _box(fill, base.lightened(0.35 if active else 0.1))
		var center := tile_rect(k).get_center()
		draw_set_transform(center, 0.0, Vector2(1.0, maxf(squash, 0.04)))
		draw_style_box(box, Rect2(-tile / 2.0, tile))
		if squash > 0.3:
			var ink := Color.WHITE if active or k == glow else base.lightened(0.6)
			draw_string(font, Vector2(-tile.x / 2.0, baseline), LABELS[k], HORIZONTAL_ALIGNMENT_CENTER, tile.x, FONT_SIZE, ink)
			if shortcuts.has(k):
				draw_string(font, Vector2(tile.x / 2.0 - (9.5 if split else 11.0), -2.0), shortcuts[k],
					HORIZONTAL_ALIGNMENT_CENTER, 9, SHORTCUT_SIZE, Color(ink, 0.75))
	draw_set_transform(Vector2.ZERO)


## Volteo de la ficha k: [jugador cuyo color muestra, altura relativa].
func _flip(k: int, player: int, intro: float) -> Array:
	if intro >= 0x200:
		return [player, 1.0]
	var t := intro - k * 24 - 0x40
	if t < 0:
		return [1 - player, 1.0]
	var f := minf(t, 64.0) / 64.0
	return [1 - player if f < 0.5 else player, absf(cos(f * PI))]


func _box(fill: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(4)
	box.set_border_width_all(1)
	box.border_color = border
	box.anti_aliasing = true
	return box


func _draw_turn(font: Font, player: int, intro: float, turn: int) -> void:
	var flip := _flip(0, player, intro)
	var owner: int = flip[0]
	var squash: float = flip[1]
	var base: Color = COLORS[owner]
	var rect := turn_rect()
	draw_set_transform(rect.get_center(), 0.0, Vector2(1.0, maxf(squash, 0.04)))
	draw_style_box(_box(Color(IDLE.lerp(base, 0.3), 0.95) if split else IDLE.lerp(base, 0.3), base.lightened(0.35)), Rect2(-rect.size / 2.0, rect.size))
	if squash <= 0.3:
		return
	# Hasta media vuelta se ve todavia el turno anterior.
	var number := str(turn if owner == player else maxi(turn - 1, 1))
	var word: String = TURN_TEXT.get(Assets.lang, TURN_TEXT["e"])
	if split:
		draw_string(font, Vector2(-rect.size.x / 2.0, -4.0), word.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, SHORTCUT_SIZE, base.lightened(0.6))
		draw_string(font, Vector2(-rect.size.x / 2.0, 10.5), number, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, FONT_SIZE + 2, Color.WHITE)
		return
	var gap := 3.0
	var word_size := TURN_FONT_SIZE
	var number_width := font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	while word_size > 7 and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, word_size).x + gap + number_width > TURN_WIDTH - 6.0:
		word_size -= 1
	var word_width := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, word_size).x
	var x := -(word_width + gap + number_width) / 2.0
	var baseline := (font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) / 2.0
	draw_string(font, Vector2(x, baseline), word, HORIZONTAL_ALIGNMENT_LEFT, -1, word_size, base.lightened(0.6))
	draw_string(font, Vector2(x + word_width + gap, baseline), number, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, Color.WHITE)
