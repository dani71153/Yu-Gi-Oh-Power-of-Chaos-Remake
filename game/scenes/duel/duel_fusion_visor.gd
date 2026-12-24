extends Node2D
## Visor de los materiales de una fusion (duelo de Kaiba en PC, con LauncherSettings.fusion_menu moderno;
## no existe en el original). Solo dibuja: el clic lo lee el motor (0x564250, paso 0x7d), como siempre. La
## mesa se oscurece menos las cartas que sirven y arriba se llenan los huecos. La escena lo enciende con
## start() en vez de enseñar el aviso; se apaga solo cuando el motor acaba de elegir.

const Pick := preload("res://scenes/duel/duel_pick_menu.gd")
const Digital := preload("res://scenes/duel/duel_digital.gd")
const Art := preload("res://scenes/duel/duel_panel_art.gd")
const Mask := preload("res://scenes/duel/duel_fusion_mask.gdshader")
const STEP := 0xa15fe0              # paso del efecto en curso
const PICKING := 0x7d
const RESTART := 0x7e               # tras el clic derecho vuelve a pedir los materiales
const BOX := Rect2(322, 66, 406, 66)
const SLOTS := {2: [636.0, 686.0], 3: [586.0, 636.0, 686.0]}
const FADE_SECONDS := 0.16
const LINGER := 0.3                 # los huecos llenos se ven un momento antes de la animacion

var duel: Duel
var hand := Callable()              # (puesto) -> Sprite2D o null
var hovered := Callable()           # () -> Dictionary: carta bajo el cursor

var _on := false
var _power := 0.0
var _linger := 0.0
var _time := 0.0
var _need := 0
var _fusion := -1
var _taken: Array = []              # {"code", "id"} en el orden en que se eligen
var _usable: Array = []             # codigos (f563c20) de las cartas que sirven
var _shade: Node2D
var _glow: Node2D


func _init() -> void:
	name = "FusionVisor"
	z_index = 60                    # sobre las cartas y la barra de fases, bajo las ventanas y el cursor
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_shade = Node2D.new()
	_shade.material = ShaderMaterial.new()
	_shade.material.shader = Mask
	_shade.draw.connect(func() -> void: _shade.draw_rect(Rect2(230, 0, 570, 600), Color(0.0, 0.012, 0.03, 0.5)))
	_glow = Node2D.new()
	_glow.draw.connect(_draw_glow)
	for low: Node2D in [_shade, _glow]:   # bajo la animacion de fusion, que levanta el material ya elegido
		low.z_as_relative = false
		low.z_index = 48
		add_child(low)
	visible = false


func _exit_tree() -> void:
	Pick.release()


func start() -> void:
	_on = true
	_linger = 0.0
	_taken.clear()
	_usable.clear()


func busy() -> bool:
	return _on


func _process(delta: float) -> void:
	if duel == null or (not _on and _power <= 0.0): return
	_time += delta
	if _on:
		var step := duel.m.u8(STEP)
		if step == PICKING: _read()
		elif step != RESTART:       # ya estan todos: el motor pasa a consumirlos
			_finish()
	elif _linger > 0.0: _linger -= delta
	_power = move_toward(_power, 1.0 if _on or _linger > 0.0 else 0.0, delta / FADE_SECONDS)
	visible = _power > 0.0
	modulate.a = _power
	var corners := PackedVector2Array()
	for code: int in _usable + _taken.map(func(t: Dictionary) -> int: return t["code"]):
		if corners.size() < 64 and _on: corners.append_array(_quad(code))
	_shade.material.set_shader_parameter("count", corners.size() / 4)
	corners.resize(64)
	_shade.material.set_shader_parameter("corners", corners)
	queue_redraw()
	_glow.queue_redraw()


func _read() -> void:
	var state := duel.m.u32(0xa16104)
	_need = duel.m.u8(0xa16106) & 3
	_fusion = duel.f401a70(state & 0xfff)
	var cursor := (state >> 18) & 3 # baja de _need - 1 a 0 con cada material
	_taken.clear()
	for k in range(_need - 1, cursor, -1): _taken.append(_carry(duel.m.u16(0xa1610e + k * 2)))
	_usable.clear()
	for z in 5: _try(0x4000 | z, cursor)
	for i in duel.m.u8(DuelMem.pl(0) + DuelMem.P_HAND_N): _try(0x8000 | i, cursor)


## Las mismas condiciones que el motor al hacer clic (0x564250).
func _try(code: int, cursor: int) -> void:
	var index := duel.f563df0(0, code)
	if index == 0 or _taken.any(func(t: Dictionary) -> bool: return t["code"] == code): return
	var fits := duel.f5640f0(index) != 0
	if duel.f563b40(duel.f401a70(index)) != 0: fits = duel.m.u8(0xa16106) & 0xf0 == 0
	if code & 0x8000 and cursor == _need - 1 and duel.f543360(0) < 0: fits = false
	if fits: _usable.append(code)


func _carry(code: int) -> Dictionary:
	return {"code": code, "id": duel.f401a70(duel.f563df0(0, code))}


## El ultimo material no llega a leerse en el paso de eleccion: es el que estaba bajo el cursor.
func _finish() -> void:
	var last := _pointed()
	if _taken.size() == _need - 1 and last in _usable: _taken.append({"code": last, "id": int(hovered.call().get("id", -1))})
	_on = false
	_linger = LINGER
	_usable.clear()


## Codigo de la carta propia bajo el cursor, o -1.
func _pointed() -> int:
	var target: Dictionary = hovered.call()
	if target.is_empty() or int(target["p"]) != 0: return -1
	if int(target["loc"]) == DuelMem.LOC_HAND: return 0x8000 | int(target["i"])
	return 0x4000 | int(target["i"]) if int(target["loc"]) == 0 else -1


## Esquinas en pantalla de una carta de la mano o de su casilla.
func _quad(code: int) -> PackedVector2Array:
	var i := code & 0xff
	var out := PackedVector2Array()
	if code & 0x8000:
		var sprite: Sprite2D = hand.call(i)
		if sprite == null: return out
		var rect := sprite.get_rect()
		var pose := global_transform.affine_inverse() * sprite.global_transform
		for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]: out.append(pose * corner)
		return out
	var at := Digital.cell(0, i)
	for corner: Vector2 in [Vector2(-34, -45), Vector2(34, -45), Vector2(34, 45), Vector2(-34, 45)]: out.append(DuelCamera.project(at + corner))
	return out


func _draw() -> void:
	if _power <= 0.0 or _need < 2: return
	for i in _taken.size() if _on else 0:
		var q := _quad(_taken[i]["code"])
		if not q.is_empty(): Pick.badge(self, i + 1, q[1] + Vector2(-5, 6))
	_draw_box()


func _draw_glow() -> void:
	if not _on: return
	var pointed := _pointed()
	var breath := 0.75 + 0.25 * sin(_time * 4.0)
	for code: int in _usable: _outline(code, Pick.CYAN, 1.0 if code == pointed else 0.75 * breath, code == pointed)
	for taken: Dictionary in _taken: _outline(taken["code"], Pick.GREEN, 1.0, true)


func _outline(code: int, tone: Color, power: float, full: bool) -> void:
	var shape := _quad(code) if code & 0x8000 else Digital.octagon(Digital.cell(0, code & 0xff))
	if shape.is_empty(): return
	if full: Digital.plate(_glow, shape, Color(tone, 0.14))
	Digital.neon(_glow, Digital.closed(shape), Color(tone, power), 2.0 if full else 1.5)


func _draw_box() -> void:
	draw_texture_rect(Pick.sheet("visor"), BOX.grow(Pick.PAD), false)
	var words := Pick.texts()
	var middle := BOX.get_center().y
	var tall := 44.0
	Pick.card(self, _fusion, Rect2(Vector2(351, middle) - Vector2(tall * Pick.RATIO, tall) / 2.0, Vector2(tall * Pick.RATIO, tall)), Pick.CYAN, 1.0)
	var slots: Array = SLOTS.get(_need, [])
	var room: float = slots[0] - 26.0 - 374.0
	Art.label(self, words["materials"] % _need, Vector2(374, middle - 9), 13, Pick.INK, 0.0, room, 9)
	var name_line: String = words["again"] if _on and not _taken.is_empty() else CardDB.text(CardDB.by_id(_fusion), "names").strip_edges()
	Art.label(self, name_line, Vector2(374, middle + 8), 10, Color("8fc4ee"), 0.0, room, 8)
	for i in slots.size():
		var at := Vector2(slots[i], middle)
		var full := i < _taken.size()
		Digital.neon(self, PackedVector2Array([at + Vector2(-31 if i > 0 else -28, 0), at + Vector2(-19, 0)]), Color(Pick.GREEN if full else Color("1d6ab0"), 0.9), 1.4)
		Pick.part(self, "slot_on" if full else "slot_off", at, 0.6)
		if full: Pick.card(self, _taken[i]["id"], Rect2(at - Vector2(38 * Pick.RATIO, 38) / 2.0, Vector2(38 * Pick.RATIO, 38)), Pick.GREEN, 0.6)
		else: Art.label(self, str(i + 1), at, 16, Color("4f97d8") if i == _taken.size() else Color("2a5688"), 0.5)
