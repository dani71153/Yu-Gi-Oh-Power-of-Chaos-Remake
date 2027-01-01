extends Node
## Temblor de los combates (LauncherSettings.shake) y de los monstruos que caen en la mesa
## (duel_slam.gd, LauncherSettings.slam_force); no existe en el original; Yugi y Kaiba. Mueve
## unos pixeles lo que se ve de la mesa, o la escena entera en un ataque directo. La amplitud
## cae sola y al terminar todo vuelve a su sitio exacto.

const LEVELS := {"strong": 1.0, "soft": 0.45}
const TIME := 0.38               # choque entre monstruos
const LONG := 0.55               # ataque directo
## Pixeles logicos (800x600) del golpe mas flojo y del mas fuerte.
const REACH := Vector2(2.0, 11.0)
const FULL_GAP := 2000.0         # diferencia de ATK que da la sacudida completa
const HELD := 0.3                # la defensa aguanta: poco, como contra un muro

var table: Array = []            # nodos de la mesa
var scene: Node2D

var _reach := 0.0
var _push := Vector2.UP
var _time := 0.0
var _age := 0.0
var _slow := 1.0
var _rocks := false              # vaiven lento en vez de sacudida
var _targets: Array = []         # [nodo, posicion en reposo]


## `gap`: puntos de diferencia del choque. `push`: hacia donde va el golpe.
func clash(gap: int, held: bool, push: Vector2) -> void:
	var power := clampf(gap / FULL_GAP, 0.0, 1.0)
	_start(table, lerpf(REACH.x, REACH.y * 0.75, power) * (HELD + 0.2 if held else 1.0), TIME, push)


## Un monstruo cae en la mesa; `weight` de 0 a 1. Su fuerza es aparte de la del ataque.
func land(weight: float) -> void:
	_start(table, REACH.y * weight, lerpf(0.2, 0.6, weight), Vector2.DOWN, LauncherSettings.slam_force / 100.0)


## `slow`: veces mas lento, para el golpe final.
func direct(damage: int, push: Vector2, slow := 1.0) -> void:
	_start([scene], lerpf(REACH.y * 0.6, REACH.y, clampf(damage / FULL_GAP, 0.0, 1.0)), LONG, push)
	_slow = slow


## La mesa se mece una vez, como sobre el agua (duel_relief_alive_kaiba.gd). Solo si nada la sacude.
func rock(nodes: Array, reach: float, time: float) -> void:
	if not idle(): return
	_start(nodes, reach, time, Vector2.DOWN, LauncherSettings.slam_force / 100.0)
	_rocks = true


func idle() -> bool:
	return _targets.is_empty()


func level() -> float:
	return float(LEVELS.get(LauncherSettings.shake, 0.0))


func stop() -> void:
	for entry: Array in _targets:
		if is_instance_valid(entry[0]): entry[0].position = entry[1]
	_targets.clear()


func _start(nodes: Array, reach: float, time: float, push: Vector2, force := level()) -> void:
	stop()
	_rocks = false
	_reach = reach * force
	if _reach <= 0.0: return
	_time = time
	_slow = 1.0
	_age = 0.0
	_push = push.normalized()
	for node: Node in nodes:
		if is_instance_valid(node): _targets.append([node, node.position])


func _process(delta: float) -> void:
	if _targets.is_empty(): return
	_age += NativeClock.ticks(delta) / NativeClock.HZ / _slow
	if _age >= _time:
		stop()
		return
	var offset := _offset()
	for entry: Array in _targets:
		if is_instance_valid(entry[0]): entry[0].position = entry[1] + offset


## Primero un tiron en la direccion del golpe y luego vibracion que se apaga.
func _offset() -> Vector2:
	var left := 1.0 - _age / _time
	if _rocks: return (_push * sin(left * TAU) + _push.orthogonal() * sin(left * PI) * 0.35) * _reach * sin(left * PI)
	var along := cos(_age * 62.0) * left * left
	var across := sin(_age * 91.0) * left * left * 0.55
	return (_push * along + _push.orthogonal() * across) * _reach
