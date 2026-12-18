class_name DuelGeometry
extends RefCounted
## Coordenadas absolutas del PE (59ba98..59bbb8), viewport original800x600.
const FIELD_X := 230
const FIELD_SIZE := Vector2(50, 72)
const HAND_SIZE := Vector2(100, 145)
const PREVIEW_RECT := Rect2(5, 72, 200, 290)
const COLUMNS := [369, 447, 525, 603, 681]
const DECK := [Vector2(760, 460), Vector2(290, 140)]
const GRAVE := [Vector2(760, 360), Vector2(290, 240)]

## Estilos de mano que no existen en el original (solo Yugi; LauncherSettings.hand_style).
## Cada lado: `scale` respecto a HAND_SIZE, `y` del centro de la mano, `step` entre cartas,
## `span` maximo entre la primera y la ultima, y `tilt` en grados de una carta en el extremo.
## La carta senalada va a `raised_y`, recta, con `raised_scale`.
const HAND_STYLES := {
	"links": [
		{"scale": 1.0, "y": 575.0, "step": 69.0, "span": 380.0, "tilt": 10.0, "raised_y": 521.0, "raised_scale": 1.1},
		{"scale": 0.75, "y": 7.0, "step": 52.0, "span": 267.0, "tilt": 10.0, "raised_y": 17.0, "raised_scale": 0.75}],
	"master": [
		{"scale": 0.73, "y": 551.0, "step": 69.0, "span": 400.0, "tilt": 4.0, "raised_y": 534.0, "raised_scale": 0.92},
		{"scale": 0.56, "y": 23.0, "step": 52.0, "span": 293.0, "tilt": 4.0, "raised_y": 33.0, "raised_scale": 0.56}],
}
const HAND_CENTER_X := 525.0
## Estilo activo, [propio, rival], o vacio para la mano original. Lo fija cada pantalla de duelo.
static var hand_style: Array = []

## Radio del arco sobre el que se abre la mano.
static func _hand_radius(side: Dictionary) -> float:
	return float(side["span"]) / 2.0 / sin(deg_to_rad(float(side["tilt"]))) if float(side["tilt"]) > 0.0 else 1e7

static func _fan_y(p: int, offset: float) -> float:
	var side: Dictionary = hand_style[p]
	var radius := _hand_radius(side)
	var x := clampf(offset, -radius, radius)
	return float(side["y"]) + (radius - sqrt(radius * radius - x * x)) * (1.0 if p == 0 else -1.0)

static func _fan_hand(p: int, i: int, count: int, raised: bool) -> Vector2:
	var side: Dictionary = hand_style[p]
	var span := minf(float(side["step"]) * (count - 1), float(side["span"]))
	var offset := (-span / 2.0 + span * i / (count - 1)) if count > 1 else 0.0
	if p == 1: offset = -offset
	return Vector2(HAND_CENTER_X + offset, float(side["raised_y"]) if raised else _fan_y(p, offset))

## Si `pos` es el centro de una carta de la mano (el original usa los bordes de la pantalla).
static func in_hand_area(pos: Vector2) -> bool:
	if hand_style.is_empty(): return pos.y > 525 or pos.y < 75
	return pos.y > 512 or pos.y < 88

## [escala respecto a HAND_SIZE, giro] de una carta de la mano segun donde este: de la
## inclinacion del abanico en reposo a recta y ampliada al levantarse. Original: [1, 0].
static func hand_pose(pos: Vector2) -> Array:
	if hand_style.is_empty() or not in_hand_area(pos): return [1.0, 0.0]
	var p := 0 if pos.y > 300 else 1
	var side: Dictionary = hand_style[p]
	var offset := pos.x - HAND_CENTER_X
	var rest := _fan_y(p, offset)
	var lift := clampf((pos.y - rest) / (float(side["raised_y"]) - rest), 0.0, 1.0)
	var angle := asin(clampf(offset / _hand_radius(side), -1.0, 1.0)) * (1.0 if p == 0 else -1.0)
	return [lerpf(side["scale"], side["raised_scale"], lift), angle * (1.0 - lift)]

## 540a90 usa200x290 antes de reducir la carta de mano a100x145.
static func hand_cursor_offset(p: int) -> Vector2:
	if not hand_style.is_empty():
		# Dentro de la franja visible de la carta, que la siguiente puede tapar en parte.
		return HAND_SIZE * float(hand_style[p]["scale"]) * 0.38 * (-1.0 if p == 0 else 1.0)
	return Vector2(-50, -72) if p == 0 else Vector2(49, 71)

## Joey 45c280 (tabla 5db5e0) coloca la zona de campo aparte; Yugi y Kaiba comparten la suya.
const JOEY_FIELD := [Vector2(286, 353), Vector2(766, 236)]
const JOEY_EXCLUDED := [Vector2(762, 308), Vector2(292, 292)] # 45c280, tabla 5db5f0.

static func zone(p: int, z: int, game := "") -> Vector2:
	if z == 10:
		if game == "joey": return JOEY_FIELD[p]
		return Vector2(290, 360) if p == 0 else Vector2(760, 240)
	var column := z if z < 5 else z - 5
	if p == 1: column = 4 - column
	return Vector2(COLUMNS[column], [352, 248][p] if z < 5 else [460, 140][p])

static func hand(p: int, i: int, count: int, raised: bool = false) -> Vector2:
	if not hand_style.is_empty(): return _fan_hand(p, i, count, raised)
	# 441de0: ancho original/2, centro525 y separación limitada a512.
	var span := mini((int(HAND_SIZE.x) + 8) * count, 512) - int(HAND_SIZE.x)
	var x := 525 - span / 2 * (1 if p == 0 else -1)
	if count > 1: x += (span * i / (count - 1)) * (1 if p == 0 else -1)
	return Vector2(x, (600 if p == 0 else 0) + (-32 if p == 0 else 32) * int(raised))

static func location(p: int, loc: int, i: int = 0, count: int = 1, game := "") -> Vector2:
	if loc < 11: return zone(p, loc + i if loc in [0, 5] else loc, game)
	if loc == 11: return hand(p, i, count)
	if loc == 12: return Vector2(290, 460) if p == 0 else Vector2(760, 140)
	if loc == 13: return DECK[p]
	if loc == 14: return GRAVE[p]
	if loc == 15: return Vector2(760, 298) if p == 0 else Vector2(290, 302)
	return Vector2(525, 300)

static func packed(value: int, duel: Duel, game := "") -> Vector2:
	var p := value & 1
	return location(p, (value >> 1) & 15, (value >> 5) & 511, duel.m.u8(DuelMem.pl(p) + 2), game)
