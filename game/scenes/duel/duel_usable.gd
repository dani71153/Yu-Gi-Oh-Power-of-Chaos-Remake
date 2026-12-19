extends Node2D
## Marca las magias y trampas propias que se pueden activar ahora (LauncherSettings.usable_cards;
## no existe en el original; solo Yugi): un borde de luz, un sello en la esquina o los dos, en la
## mano y en las colocadas. Las magias en verde azulado y las trampas en rosa. Los monstruos de la
## mano que se pueden invocar llevan solo un sello azul (LauncherSettings.summon_marks): con borde
## brillaria casi toda la mano. Los que pueden atacar ya tienen la espada del original.
##
## Decide el motor, con la misma cuenta que ofrece "Activar" o "Invocar" en el menu de la carta. Solo se ven
## mientras se espera al jugador en su turno; la marca cuelga de la carta dibujada y va con ella.

const Art = preload("res://scenes/duel/duel_panel_art.gd")
const SPELL := Color(0.1, 1.0, 0.78)
const TRAP := Color(1.0, 0.35, 0.75)
const SUMMON := Color(0.35, 0.7, 1.0)
const ACTIVATE := 8                # bits de "Activar" y de las invocaciones en la mascara de acciones
const SUMMONS := 0xc01
const ARROW := [0.0, -0.68, 0.62, 0.02, 0.26, 0.02, 0.26, 0.62, -0.26, 0.62, -0.26, 0.02, -0.62, 0.02]
const APPEARS := 0.18
const ROOM := 4096
const LIST := 0xa11620             # lista de seleccion (FUN_00407580)
const LIST_END := 0xa11928
## Entre los tramos de un efecto el motor espera al jugador unos fotogramas: las marcas vuelven tras
## CALM segundos seguidos de espera, o LONGEST si una capa moderna aun dibuja.
const CALM := 0.35
const LONGEST := 2.5
const AGAIN := 0.25                # segundos entre consultas si nada ha cambiado

var style := "both"                # "both", "edge", "seal" u "off"
var monsters := true
var duel: Duel
var asking := Callable()           # () -> bool: el duelo espera a que el jugador elija una carta
var drawing := Callable()          # () -> bool: alguna animacion moderna sigue en pantalla
var hand := Callable()             # (puesto) -> Sprite2D o null
var board: Node2D

var _marks: Array = []             # {hand, at, tone, icon}
var _key := []
var _wait := 0.0
var _power := 0.0
var _calm := CALM                  # al empezar el duelo no hay nada que esperar
var _time := 0.0


func _init() -> void:
	name = "UsableCards"


func _process(delta: float) -> void:
	if duel == null or not asking.is_valid(): return
	_time += delta
	_wait -= delta
	_calm = _calm + delta if asking.call() else 0.0
	if _power > 0.0 and _calm > 0.0 or _calm >= (LONGEST if drawing.call() else CALM):
		var key := [duel.executed, duel.m.u16(0xa133f2), duel.m.u8(DuelMem.pl(0) + DuelMem.P_HAND_N)]
		if key != _key or _wait <= 0.0:
			_key = key
			_wait = AGAIN
			_marks = _scan()
		_power = move_toward(_power, 1.0, delta / APPEARS)
	else:
		_key = []
		_marks = []
		_power = 0.0
	dress()


## Pone las marcas en las cartas dibujadas. La escena lo repite al redibujar el tablero, que crea
## las cartas de nuevo: esperar al fotograma siguiente las haria parpadear.
func dress() -> void:
	var shown := {}
	for mark: Dictionary in _marks:
		var card: Sprite2D = hand.call(mark["at"]) if mark["hand"] else _on_board(mark["at"])
		if card != null: shown[_dress(card, mark)] = true
	var breath := 0.82 + 0.18 * sin(_time * 3.2)   # respira la luz; el borde y el sello, fijos
	for child: Node in get_tree().get_nodes_in_group("usable_mark"):
		if shown.has(child.get_parent()): child.modulate.a = _power * (breath if child.show_behind_parent else 1.0)
		else: child.queue_free()


## Cartas que se pueden activar ahora. La consulta solo toca la ayuda pendiente, la pila de
## variables locales y la lista de candidatos del motor, y todo se repone: el duelo queda igual.
func _scan() -> Array:
	var stack := duel.m._stack_top
	if stack > DuelMem.STACK_SIZE - ROOM: return _marks   # daria la vuelta y pisaria lo del fondo
	var out := []
	var help := duel.help_index
	var list := duel.m.bytes.slice(LIST - DuelMem.BASE, LIST_END - DuelMem.BASE)
	for i in duel.m.u8(DuelMem.pl(0) + DuelMem.P_HAND_N):
		var index := duel.m.u16(duel.f5419b0(0, DuelMem.LOC_HAND, i)) & 0xfff
		if index == 0 or not (style != "off" if _is_magic(index) else monsters): continue
		var actions := duel.f570450(0, i, index)
		if _is_magic(index):
			if (actions & ACTIVATE) != 0: out.append(_mark(true, i, index))
		elif (actions & SUMMONS) != 0: out.append({"hand": true, "at": i, "tone": SUMMON, "icon": ""})
	for z in range(5, 11 if style != "off" else 5):
		var index := duel.m.u16(DuelMem.zone(0, z)) & 0xfff
		if index != 0 and _is_magic(index) and (duel.f570e50(0, z - 5, index) & ACTIVATE) != 0: out.append(_mark(false, z, index))
	duel.help_index = help
	duel.m._stack_top = stack
	if duel.m.bytes.slice(LIST - DuelMem.BASE, LIST_END - DuelMem.BASE) != list:
		for i in list.size(): duel.m.set_u8(LIST + i, list[i])
	return out


func _type(index: int) -> int:
	return (duel.f401a20(index) >> 20) & 31


func _is_magic(index: int) -> bool:
	return _type(index) in [0x15, 0x16]


func _mark(in_hand: bool, at: int, index: int) -> Dictionary:
	var trap := _type(index) == 0x15
	return {"hand": in_hand, "at": at, "tone": TRAP if trap else SPELL, "icon": "attr_trap" if trap else "attr_spell"}


func _on_board(z: int) -> Sprite2D:
	for card: Node in board.get_children():
		if card is Sprite2D and card.get_meta("own_zone", -1) == z and not card.is_queued_for_deletion(): return card
	return null


## Cuelga la marca de la carta, si aun no la lleva: la luz detras y el borde y el sello delante.
func _dress(card: Sprite2D, mark: Dictionary) -> Sprite2D:
	if card.has_node("UsableLight"): return card
	for front in [false, true]:
		var part := Node2D.new()
		part.name = "UsableFront" if front else "UsableLight"
		part.show_behind_parent = not front
		part.modulate.a = 0.0
		part.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		part.add_to_group("usable_mark")
		part.draw.connect(_paint.bind(part, card, mark, front))
		card.add_child(part)
	return card


func _paint(part: Node2D, card: Sprite2D, mark: Dictionary, front: bool) -> void:
	var size := card.scale.abs()
	var rect := card.get_rect()
	rect = Rect2(rect.position * size, rect.size * size)
	part.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE / size)
	var tone: Color = mark["tone"]
	var monster: bool = mark["icon"] == ""
	if style != "seal" and not monster: _draw_edge(part, rect, tone, front)
	if (style != "edge" or monster) and front: _draw_seal(part, rect, mark)


func _draw_edge(part: Node2D, rect: Rect2, tone: Color, front: bool) -> void:
	if not front:
		for i in 7: Art.box(part, rect.grow(2.0 + i * 1.7), Color(tone, 0.1), Color.TRANSPARENT, 4 + i * 2, 0)
		return
	part.draw_rect(rect.grow(1.0), Color(tone, 0.95), false, 2.4)
	part.draw_rect(rect.grow(1.0), Color(1, 1, 1, 0.75), false, 0.9)
	var low := rect.position + Vector2(0, 22)
	var across := Vector2(rect.size.x, 0)
	part.draw_polygon(PackedVector2Array([rect.position, rect.position + across, low + across, low]),
		PackedColorArray([Color(tone, 0.28), Color(tone, 0.28), Color(tone, 0), Color(tone, 0)]))


## En la mano asoma por encima de la carta para no tapar su nombre.
func _draw_seal(part: Node2D, rect: Rect2, mark: Dictionary) -> void:
	var at := rect.position + (Vector2(7, -5) if mark["hand"] else Vector2(6, 5))
	var radius := 11.0 if mark["hand"] else 8.5
	var tone: Color = mark["tone"]
	part.draw_circle(at, radius + 6.0, Color(tone, 0.16), true, -1.0, true)
	part.draw_circle(at, radius + 3.5, Color(tone, 0.28), true, -1.0, true)
	part.draw_circle(at, radius + 1.5, Color(0.06, 0.03, 0.1), true, -1.0, true)
	_draw_icon(part, at, radius, mark)
	part.draw_arc(at, radius + 0.8, 0, TAU, 32, Color(1.0, 0.82, 0.3), 1.8, true)


func _draw_icon(part: Node2D, at: Vector2, radius: float, mark: Dictionary) -> void:
	if mark["icon"] == "":
		part.draw_circle(at, radius, Color(0.1, 0.3, 0.75), true, -1.0, true)
		var arrow := PackedVector2Array()
		for i in range(0, ARROW.size(), 2): arrow.append(at + Vector2(ARROW[i], ARROW[i + 1]) * radius)
		part.draw_colored_polygon(arrow, Color(1.0, 0.97, 0.85))
		return
	var half := Vector2(radius, radius) * 0.95
	part.draw_texture_rect(Art.icon(mark["icon"]), Rect2(at - half, half * 2.0), false)
