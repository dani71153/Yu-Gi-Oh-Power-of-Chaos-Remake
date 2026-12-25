extends "res://scenes/duel/duel_direct_fx.gd"
## Ataque directo de Kaiba cuando el golpe cae en la mesa (LauncherSettings.direct_look; Pen de Kaiba,
## K24). El golpe lo dibuja duel_attack_kaiba.gd; aqui queda lo que le pasa a la pantalla: la cifra, la
## sacudida de los LP cuando llega la onda y, con "lens", las grietas del borde si te pegan a ti. El que
## acaba el duelo rompe la pantalla entera, pero cuando la mesa ya ha reventado. Con "glass" es la de Yugi.

const LENS := 0.7                 # lo que duran las grietas del borde
const CLEAR := Vector2(330, 235)  # y el centro de la pantalla, que queda limpio
const TOP_NUMBER := Vector2(525, 74)   # cifra del rival, para no tapar el hueco

var _floor := false
var _wait_blow := false           # el golpe propio del monstruo aun no ha llegado: la cifra espera
var _copy := BackBufferCopy.new()


## El golpe del monstruo va debajo y tambien dobla la pantalla: el cristal necesita su propia copia, o se
## ve sin oscurecer hasta que ese golpe acaba.
func _init() -> void:
	super()
	_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_copy.hide()
	add_child(_copy)
	move_child(_copy, _pane.get_index())


func reset() -> void:
	_floor = false
	_wait_blow = false
	super()


## El golpe va de camino a la mesa. `own`: es el propio del monstruo, y tarda en llegar.
func expect(own: bool) -> void:
	_floor = true
	_wait_blow = own


## El golpe ha caido en la mesa de `p`; la onda tarda `wait` segundos en llegar a sus LP.
func strike_floor(p: int, final: bool, lens: bool, wait: float, tint: Color) -> void:
	_wait_blow = false
	if final:
		strike(p, true, tint)
		_hit["age"] = -wait / SLOW
		_pane.hide()
		return
	_hit = {"p": p, "final": false, "age": -wait, "seed": randi(), "flat": 1.0, "clip": SCREEN, "tone": tint if tint.a > 0.0 else RED if p == 0 else AMBER,
		"lens": lens and p == 0, "at": Vector2(400, 330), "reach": 560.0, "shift": 0.8}
	_pane.hide()
	if _hit["lens"]: _shatter()


func _process(delta: float) -> void:
	super(delta)
	if _hit.is_empty():
		if _number.is_empty() and not _wait_blow: _floor = false
	elif not _pane.visible and _broken():
		_pane.show()
		_pane.queue_redraw()
	_copy.visible = _pane.visible


## La pantalla esta rota ahora mismo: entera o solo los bordes.
func _broken() -> bool:
	return not _hit.is_empty() and _hit["age"] >= 0.0 and _hit.get("lens", true)


func _power() -> float:
	return _fade(_hit["age"], LENS, 0.35) if _hit.has("lens") else super()


func _alarm() -> float:
	return 0.0 if _hit["age"] < 0.0 else _power() * (0.45 if _hit.has("lens") else 1.0)


## Con las grietas del borde, el centro de la pantalla no se toca.
func _spared(at: Vector2) -> bool:
	return _hit.has("lens") and ((at - SCREEN.get_center()) / CLEAR).length() < 1.0


func _shatter() -> void:
	super()
	if not _hit.has("lens"): return
	var mesh := PackedVector2Array()
	var tones := PackedColorArray()
	for i in range(0, _mesh.size(), 3):
		if _spared((_mesh[i] + _mesh[i + 1] + _mesh[i + 2]) / 3.0): continue
		mesh.append_array(_mesh.slice(i, i + 3))
		tones.append_array(_tones.slice(i, i + 3))
	_mesh = mesh
	_tones = tones


func _crack(a: Vector2, b: Vector2, power: float, wide: float) -> void:
	if not _spared((_inside(a) + _inside(b)) / 2.0): super(a, b, power, wide)


func _sliver(spot: Vector2, size: float, turn: float, power: float) -> void:
	if not _spared(spot): super(spot, size, turn, power)


func _draw_cracks() -> void:
	if _broken(): super()


## En la mesa no se oscurece la pantalla ni hay destello: taparian el golpe.
func _draw() -> void:
	if _hit.is_empty() or _broken() and not _hit.has("lens"): super()


func _draw_shine() -> void:
	if _broken() and not _hit.has("lens"): super()


func _draw_life() -> void:
	if _hit["age"] >= 0.0: super()


func _number_at(p: int) -> Vector2:
	return TOP_NUMBER if _floor and p == 1 else super(p)


func _draw_number() -> void:
	if _wait_blow: _number["age"] = 0.0
	else: super()
