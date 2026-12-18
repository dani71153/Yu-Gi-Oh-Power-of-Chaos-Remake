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

var _state := []


static func tile_rect(k: int) -> Rect2:
	var width := TILE.x * 6 + GAP * 5
	var x := CENTER.x - width / 2.0 + k * (TILE.x + GAP)
	return Rect2(Vector2(x, CENTER.y - TILE.y / 2.0), TILE)


## Ficha bajo `point` (coordenadas del tablero 800x600) o -1.
static func hit(point: Vector2) -> int:
	for k in 6:
		if tile_rect(k).has_point(point):
			return k
	return -1


## `intro` y `fade` pueden llevar la fraccion del tick para un dibujo suave entre ticks.
func set_state(player: int, phase: int, fade: float, intro: float, glow: int) -> void:
	var state := [player, phase, fade, intro, glow]
	if state == _state:
		return
	_state = state
	queue_redraw()


func _draw() -> void:
	if _state.is_empty():
		return
	var player: int = _state[0]
	var phase: int = _state[1]
	var fade: float = _state[2]
	var intro: float = _state[3]
	var glow: int = _state[4]
	var font := ThemeDB.fallback_font
	var baseline := (font.get_ascent(FONT_SIZE) - font.get_descent(FONT_SIZE)) / 2.0
	for k in 6:
		var owner := player
		var squash := 1.0
		if intro < 0x200:
			var t := intro - k * 24 - 0x40
			if t < 0:
				owner = 1 - player
			else:
				var f := minf(t, 64.0) / 64.0
				squash = absf(cos(f * PI))
				if f < 0.5:
					owner = 1 - player
		var base: Color = COLORS[owner]
		var active := intro >= 0x200 and k == phase
		var strength := 0.0
		if active:
			strength = 1.0 if fade >= 0x80 else clampf(fade / 128.0, 0.0, 1.0)
		var fill := IDLE.lerp(base, strength * 0.85)
		if k == glow and not active:
			fill = fill.lerp(base.lightened(0.2), 0.45)
		var box := StyleBoxFlat.new()
		box.bg_color = fill
		box.set_corner_radius_all(4)
		box.set_border_width_all(1)
		box.border_color = base.lightened(0.35 if active else 0.1)
		box.anti_aliasing = true
		var center := tile_rect(k).get_center()
		draw_set_transform(center, 0.0, Vector2(1.0, maxf(squash, 0.04)))
		draw_style_box(box, Rect2(-TILE / 2.0, TILE))
		if squash > 0.3:
			var ink := Color.WHITE if active or k == glow else base.lightened(0.6)
			draw_string(font, Vector2(-TILE.x / 2.0, baseline), LABELS[k], HORIZONTAL_ALIGNMENT_CENTER, TILE.x, FONT_SIZE, ink)
			if shortcuts.has(k):
				draw_string(font, Vector2(TILE.x / 2.0 - 11.0, -2.0), shortcuts[k],
					HORIZONTAL_ALIGNMENT_CENTER, 9, SHORTCUT_SIZE, Color(ink, 0.75))
	draw_set_transform(Vector2.ZERO)
