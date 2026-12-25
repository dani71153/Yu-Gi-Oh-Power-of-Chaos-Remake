extends Node2D
## Salto de las cartas de la mesa (LauncherSettings.card_hop; no existe en el original; Yugi y Kaiba):
## cuando un monstruo cae (duel_slam.gd), las demas se levantan y vuelven a su sitio; mas alto
## cuanto mas pesa el que cae y cuanto mas cerca estan. Solo cambia lo que se dibuja: igual que
## duel_camera.gd, escribe en el RenderingServer despues de ella y no toca los nodos de la mesa.
## Este nodo va debajo de las cartas y dibuja sus sombras.

const LOW := 2.0                   # pixeles logicos (800x600) del mas debil y del mas fuerte
const HIGH := 22.0
const TOP := 30.0                  # tope con la fuerza al 200 %
const WAVE := 0.07                 # lo que tarda el golpe en llegar a la mas lejana
const REACH := 330.0               # distancia de la mas lejana
const FAR_LOSS := 0.45             # altura que pierde
const RISE := Vector2(0.17, 0.28)  # duracion del salto: debil y fuerte
const BOUNCE := 0.42               # el rebote, respecto al salto
const BOUNCE_HEIGHT := 0.16
const LEAN := 0.05                 # radianes que se ladea en el salto mas alto
const GROW := 0.0065               # tamano que gana por pixel de altura

var board: Node2D

var _from := Vector2.ZERO
var _cell := Vector2i(-1, -1)      # casilla del que cae: ese no salta
var _height := 0.0
var _time := 0.0
var _age := 0.0
var _active := false


## `power` de 0 a 1 (duel_slam.gd, weight); `force`, la opcion del temblor.
func jump(p: int, z: int, power: float, force: float) -> void:
	_start(DuelGeometry.zone(p, z), Vector2i(p, z), power, force)


## Un golpe en la mesa que no es de ninguna casilla: saltan todas.
func wave(at: Vector2, power: float, force: float) -> void:
	_start(at, Vector2i(-1, -1), power, force)


func _start(at: Vector2, cell: Vector2i, power: float, force: float) -> void:
	if force <= 0.0: return
	_from = at
	_cell = cell
	_height = minf(lerpf(LOW, HIGH, power) * force, TOP)
	_time = lerpf(RISE.x, RISE.y, power)
	_age = 0.0
	if not _active:
		_active = true
		# Al conectarse ahora va detras de la camara, que escribe antes su transformacion.
		RenderingServer.frame_pre_draw.connect(_apply)


func stop() -> void:
	if not _active: return
	_active = false
	RenderingServer.frame_pre_draw.disconnect(_apply)
	_height = 0.0
	for sprite: Sprite2D in _cards(): _place(sprite, 0.0)
	queue_redraw()


func _exit_tree() -> void:
	if _active: RenderingServer.frame_pre_draw.disconnect(_apply)
	_active = false


func _process(delta: float) -> void:
	if not _active: return
	_age += NativeClock.ticks(delta) / NativeClock.HZ
	if _age >= WAVE + _time * (1.0 + BOUNCE): stop()
	queue_redraw()


func _cards() -> Array:
	if not is_instance_valid(board): return []
	return board.get_children().filter(func(node: Node) -> bool: return node is Sprite2D and node.has_meta("cell") and node.get_meta("cell") != _cell)


## Altura de la carta con centro en `at`: un salto y un rebote pequeno.
func _lift(at: Vector2) -> float:
	var far := clampf(at.distance_to(_from) / REACH, 0.0, 1.0)
	var t := (_age - WAVE * far) / _time
	var top := _height * (1.0 - FAR_LOSS * far)
	if t <= 0.0: return 0.0
	if t < 1.0: return top * 4.0 * t * (1.0 - t)
	t = (t - 1.0) / BOUNCE
	return top * BOUNCE_HEIGHT * 4.0 * t * (1.0 - t) if t < 1.0 else 0.0


func _apply() -> void:
	for sprite: Sprite2D in _cards(): _place(sprite, _lift(sprite.position))


func _place(sprite: Sprite2D, lift: float) -> void:
	var at := sprite.position
	var shown := DuelCamera.affine_at(at, true) * sprite.transform
	if lift > 0.0:
		var center := DuelCamera.project(at)
		var side := clampf((at.x - _from.x) / 80.0, -1.0, 1.0)
		var pose := Transform2D(LEAN * side * lift / HIGH, Vector2.ONE * (1.0 + GROW * lift), 0.0, center - Vector2(0, lift))
		shown = pose * Transform2D(0.0, -center) * shown
	RenderingServer.canvas_item_set_transform(sprite.get_canvas_item(), shown)


func _draw() -> void:
	if not _active: return
	for sprite: Sprite2D in _cards():
		var lift := _lift(sprite.position)
		if lift < 0.5: continue
		var rect := sprite.get_rect()
		for soft in 3:
			var edge := rect
			var corners := PackedVector2Array()
			for corner: Vector2 in [edge.position, Vector2(edge.end.x, edge.position.y), edge.end, Vector2(edge.position.x, edge.end.y)]:
				var flat := sprite.transform * corner
				flat += (flat - sprite.position).normalized() * (soft * (1.0 + lift * 0.12) - 1.0)
				corners.append(DuelCamera.project(flat))
			draw_colored_polygon(corners, Color(0.02, 0.01, 0.05, 0.3))
