extends Node2D
## Casillas libres donde puede ir la carta que se esta jugando (no existe en el original; solo
## Yugi y Kaiba en PC, LauncherSettings.manual_zones). El motor espera con DuelBase.zone_pick.

const HALF := Vector2(35, 46)
## El azul del jugador en la barra de fases: el dorado se pierde sobre los campos amarillos.
const COLOR := Color(0.16, 0.5, 1.0)

## Casilla senalada con el raton o el teclado, o -1.
var selected := -1

var _zones := []
var _pointer := Vector2.INF
var _time := 0.0


func set_zones(zones: Array) -> void:
	if zones == _zones:
		return
	_zones = zones.duplicate()
	selected = -1
	_pointer = Vector2.INF
	queue_redraw()


## Centro del recuadro dibujado en el campo: el de los monstruos queda algo bajo la carta.
static func _center(z: int) -> Vector2:
	return DuelGeometry.zone(0, z) + Vector2(0, 7 if z < 5 else 0)


## Casilla elegible bajo `at` (pantalla) o -1.
func hit(at: Vector2) -> int:
	var flat := DuelCamera.unproject(at)
	for z: int in _zones:
		if Rect2(_center(z) - HALF, HALF * 2).has_point(flat):
			return z
	return -1


## El raton solo manda cuando se mueve, para no pisar la seleccion del teclado.
func point(at: Vector2) -> void:
	if _zones.is_empty() or at == _pointer:
		return
	_pointer = at
	selected = hit(at)


func move(step: int) -> void:
	var at := _zones.find(selected)
	if at < 0: at = -1 if step > 0 else 0
	selected = _zones[wrapi(at + step, 0, _zones.size())]


func _process(delta: float) -> void:
	if _zones.is_empty():
		return
	_time += delta
	queue_redraw()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_time * 4.0)
	for z: int in _zones:
		var center := _center(z)
		var corners := PackedVector2Array()
		for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			corners.append(DuelCamera.project(center + HALF * corner))
		var hot := z == selected
		draw_colored_polygon(corners, Color(COLOR, 0.5 if hot else 0.2 + 0.12 * pulse))
		corners.append(corners[0])
		draw_polyline(corners, Color(COLOR, 0.45 if hot else 0.25), 7.0, true)
		draw_polyline(corners, Color(Color.WHITE if hot else COLOR.lightened(0.35), 1.0 if hot else 0.75 + 0.25 * pulse), 2.0, true)
