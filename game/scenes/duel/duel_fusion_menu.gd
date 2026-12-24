extends "res://scenes/duel/duel_pick_menu.gd"
## Elegir el monstruo de Fusion (duelo de Kaiba en PC; LauncherSettings.fusion_menu; no existe en el
## original). "console": la fusion proyectada, sus materiales conectados y abajo las demas posibles.
## "reactor": sin ventana, las fusiones giran como hologramas sobre un reactor con los materiales delante.
## Despues, duel_fusion_visor.gd acompaña la eleccion de los materiales.

const Holo := preload("res://scenes/duel/duel_card_holo.gdshader")
const CONSOLE := Rect2(285, 72, 480, 406)
const AXIS := 226.0                 # altura comun del monstruo, el nudo de la conexion y el grupo de materiales
const PROJECTED := Rect2(392 - 178 * RATIO / 2, AXIS - 89, 178 * RATIO, 178)
const SOCKETS := {2: [AXIS - 44, AXIS + 44], 3: [AXIS - 76, AXIS, AXIS + 76]}
## Conexion (kaiba_menu_bus): sitio de la pieza, nudo y extremos.
const BUS := Rect2(452, AXIS - 86, 78, 172)
const HUB := Vector2(491, AXIS)
const BUS_START := 459.0
const BUS_END := 523.0
const BUS_BEND := 9.0
const TRAY := Rect2(306, 380, 248, 80)
const BUTTON := Rect2(591, 403, 146, 34)
const REACTOR := Vector2(335, 112)  # esquina de sus aros; el rotulo va en HEADING
const HEADING := Vector2(335, 66)
const PORTS := {2: [485.0, 565.0], 3: [445.0, 525.0, 605.0]}
const ARROWS := [Vector2(300, 240), Vector2(750, 240)]
## Por distancia al centro del carrusel: separacion, alto y holograma.
const RING := [[0.0, 214.0, 0.0], [107.0, 142.0, 0.6], [173.0, 112.0, 0.75], [214.0, 90.0, 0.8], [240.0, 74.0, 0.85], [256.0, 62.0, 0.9], [268.0, 52.0, 0.9]]
const SCAN_SECONDS := 0.3

var style := "console"
## Fusiones distintas: {"i": entrada del motor, "id", "card", "count", "parts": materiales}
var _options: Array[Dictionary] = []
var _current := 0
var _turn := 0.0                    # carrusel: hacia donde mira, suavizado
var _scan := 0.0                    # la carta proyectada se dibuja de arriba abajo
var _spots: Array = []              # [Rect2, que es, indice o id]
var _over := ""
var _seen := -2
var _ghosts: Node2D
var _front: Node2D


func _prepare() -> void:
	for entry in _entries:
		var known := _options.filter(func(o: Dictionary) -> bool: return o["id"] == entry["id"])
		if known.is_empty(): _options.append({"i": entry["i"], "id": entry["id"], "card": entry["card"], "count": 1, "parts": materials(duel, duel.f4073f0(entry["i"]))})
		else: known[0]["count"] += 1
	_window = CONSOLE if style == "console" else Rect2(REACTOR, Vector2(380, 330))
	_title = _texts["fusion"]
	_hint = _texts["summon"]
	if style == "reactor":
		_ghosts = Node2D.new()
		_ghosts.material = ShaderMaterial.new()
		_ghosts.material.shader = Holo
		_ghosts.draw.connect(_draw_ghosts)
		add_child(_ghosts)
		_front = Node2D.new()
		_front.draw.connect(_draw_front)
		add_child(_front)
	_show_option(0)


## Materiales con los que el motor daria por posible la fusion `index`: {"id", "hand"}. Las mismas tablas
## que f563e50, que ademas escribe en la memoria del duelo.
static func materials(duel: Duel, index: int) -> Array:
	var id := duel.f401a70(index) & 0xffff
	if id >= 0x7d0: id -= 0x7d0
	var needs := []
	for at in range(0, 0x13e, 6):
		if needs.is_empty() and duel.m.u16(0x5aa890 + at) == id: needs = [duel.m.u16(0x5aa892 + at), duel.m.u16(0x5aa894 + at)]
	for at in range(0, 0x20, 8):
		if needs.is_empty() and duel.m.u16(0x5aa9d0 + at) == id: needs = [duel.m.u16(0x5aa9d2 + at), duel.m.u16(0x5aa9d4 + at), duel.m.u16(0x5aa9d6 + at)]
	var used := [0xffff, 0xffff]
	var out := []
	for need: int in needs:
		var code := duel.f563c20(0, need, used[0], used[1]) & 0xffff
		if code == 0xffff: return []
		used = [code, used[0]]
		out.append({"id": duel.f401a70(duel.f563df0(0, code)), "hand": code & 0x8000 != 0})
	return out


# --- entrada ------------------------------------------------------------------------------------

func _show_option(i: int) -> void:
	_current = wrapi(i, 0, _options.size())
	_scan = 0.0
	if style == "console": _turn = _current
	_show_card(_options[_current]["id"])


func _show_card(id: int) -> void:
	if id == _seen: return
	_seen = id
	_preview(id)


func _point() -> void:
	if _answer >= 0: return
	_over = ""
	for spot: Array in _spots:
		if not (spot[0] as Rect2).has_point(_pointer): continue
		_over = "%s%d" % [spot[1], spot[2]]
		if spot[3] >= 0: _show_card(spot[3])
		return


func _click() -> void:
	for spot: Array in _spots:
		if not (spot[0] as Rect2).has_point(_pointer): continue
		match spot[1]:
			"option":
				if spot[2] == _current and style == "reactor": _accept()
				else: _show_option(spot[2])
			"arrow": _show_option(_current + spot[2])
			"fuse": _accept()
		return


func _accept() -> void:
	_choose(_options[_current]["i"])


func _back() -> void:
	pass


func _move(way: Vector2) -> void:
	_show_option(_current + int(way.x + way.y))


func _wheel(step_by: int) -> void:
	_show_option(_current + step_by)


func _process(delta: float) -> void:
	_scan = minf(_scan + delta / SCAN_SECONDS, 1.0)
	var count := _options.size()
	var off := wrapf(_current - _turn, -count / 2.0, count / 2.0) if count > 2 else _current - _turn
	_turn += off * minf(delta * 11.0, 1.0)
	super._process(delta)
	if _ghosts != null and duel != null:
		_ghosts.queue_redraw()
		_front.queue_redraw()


# --- dibujo -------------------------------------------------------------------------------------

func _draw() -> void:
	if duel == null: return
	_shade(0.5 if style == "console" else 0.58)
	_zoom_in(self)
	_spots.clear()
	if style == "console": _draw_console()
	else: _draw_reactor()


func _spot(rect: Rect2, kind: String, value: int, id := -1) -> bool:
	_spots.append([rect, kind, value, id])
	return _over == "%s%d" % [kind, value]


func _chosen_light(rect: Rect2, canvas: CanvasItem) -> void:
	if _answer >= 0: canvas.draw_rect(rect, Color(0.75, 0.95, 1.0, 0.8 * absf(sin(_flash * TAU))))


func _values(option: Dictionary) -> String:
	return "%d / %d" % [int(option["card"].get("atk", 0)), int(option["card"].get("defense", 0))]


func _draw_console() -> void:
	var option := _options[_current]
	draw_texture_rect(sheet("console"), CONSOLE.grow(PAD), false)
	_draw_heading(self, _title, _hint)
	var parts: Array = option["parts"]
	var heights: Array = SOCKETS.get(parts.size(), [])
	for i in heights.size():
		var y: float = heights[i]
		part(self, "socket", Vector2(636.5, y))
		var box := Rect2(Vector2(551, y) - Vector2(57 * RATIO, 57) / 2.0, Vector2(57 * RATIO, 57))
		card(self, parts[i]["id"], box, CYAN, 1.0 if _spot(Rect2(528, y - 34, 217, 68), "part", i, parts[i]["id"]) else 0.0)
		Art.label(self, _name_of(CardDB.by_id(parts[i]["id"])), Vector2(580, y - 13), 11, INK, 0.0, 158, 8)
		var place: String = _texts["short"][0] if parts[i]["hand"] else _texts["field"]
		chip(self, place, Vector2(586.0 + Art._width(Art.font(), place, 9) / 2.0, y + 11), Color("5dffb8"), 9)
		Art.label(self, _texts["ready"], Vector2(735, y + 11), 10, Color("5dffb8"), 1.0)
	_draw_projected(self, option, PROJECTED)
	_draw_bus(heights)
	_spot(PROJECTED, "big", 0, option["id"])
	chip(self, _values(option), Vector2(392, 352), Color("9fe4ff"), 12)
	_draw_tray()
	var hot := _spot(BUTTON, "fuse", 0) or _answer >= 0
	part(self, "button", BUTTON.get_center(), 1.0, Color(1.18, 1.18, 1.18) if hot else Color(0.92, 0.92, 0.92))
	if hot: draw_rect(BUTTON.grow(-3), Color(0.6, 0.9, 1.0, 0.16))
	Art.label(self, _texts["fuse"], BUTTON.get_center(), 15, Color.WHITE, 0.5, 134, 9)
	Art.label(self, _texts["peek"], Vector2(664, 452), 9, Color("7fa8cf"), 0.5, 186, 7)


## La luz sale del monstruo hacia los materiales al cambiar de fusion; despues los pulsos vuelven de todos
## a la vez, se juntan en el nudo y entran como uno solo.
func _draw_bus(heights: Array) -> void:
	if heights.is_empty(): return
	var size := BUS.size + Vector2(PAD, PAD) * 2.0
	draw_texture_rect_region(sheet("bus"), Rect2(BUS.position - Vector2(PAD, PAD), size), Rect2(Vector2(0.0 if heights.size() == 3 else size.x, 0) * SCALE, size * SCALE))
	var start := Vector2(BUS_START, AXIS)
	var out := clampf(_scan * 3.0, 0.0, 1.0)
	var spread := clampf(_scan * 1.5 - 0.5, 0.0, 1.0)
	var beat := fposmod(_time * 0.55, 1.0)
	Digital.neon(self, PackedVector2Array([start, start.lerp(HUB - Vector2(9, 0), out)]), CYAN, 1.5)
	for y: float in heights:
		var way := signf(y - AXIS)
		var path := PackedVector2Array([HUB + Vector2(9, 0), Vector2(BUS_END, y)]) if way == 0.0 else \
			PackedVector2Array([HUB + Vector2(0, 9 * way), Vector2(HUB.x, y - BUS_BEND * way), Vector2(HUB.x + BUS_BEND, y), Vector2(BUS_END, y)])
		if spread > 0.0: Digital.neon(self, _upto(path, spread), CYAN, 1.5)
		if _scan >= 1.0 and beat < 0.65: _pulse(_along(path, 1.0 - beat / 0.65))
		var ready := Color(GREEN, 0.95 if _scan >= 1.0 else 0.25)
		draw_circle(Vector2(BUS_END + 2.0, y), 4.6, Color(ready, ready.a * 0.25), true, -1.0, true)
		draw_circle(Vector2(BUS_END + 2.0, y), 2.4, ready, true, -1.0, true)
	if _scan >= 1.0 and beat >= 0.7: _pulse((HUB - Vector2(9, 0)).lerp(start, (beat - 0.7) / 0.3))
	var flare := maxf(0.0, 1.0 - absf(beat - 0.68) * 7.0) if _scan >= 1.0 else 0.0
	draw_circle(HUB, 4.4 + 2.0 * flare, Color(CYAN, 0.3 + 0.3 * flare), true, -1.0, true)
	draw_circle(HUB, 2.6, CYAN.lerp(Color.WHITE, 0.45 + 0.55 * flare), true, -1.0, true)


func _pulse(at: Vector2) -> void:
	draw_circle(at, 3.8, Color(CYAN, 0.35), true, -1.0, true)
	draw_circle(at, 1.7, Color.WHITE, true, -1.0, true)


static func _upto(path: PackedVector2Array, t: float) -> PackedVector2Array:
	var out := PackedVector2Array([path[0]])
	var left := 0.0
	for i in path.size() - 1: left += path[i].distance_to(path[i + 1]) * t
	for i in path.size() - 1:
		var step := path[i].distance_to(path[i + 1])
		out.append(path[i].lerp(path[i + 1], minf(left / maxf(step, 0.001), 1.0)))
		left -= step
		if left <= 0.0: break
	return out


static func _along(path: PackedVector2Array, t: float) -> Vector2:
	var total := 0.0
	for i in path.size() - 1: total += path[i].distance_to(path[i + 1])
	var left := total * t
	for i in path.size() - 1:
		var step := path[i].distance_to(path[i + 1])
		if left <= step: return path[i].lerp(path[i + 1], left / maxf(step, 0.001))
		left -= step
	return path[path.size() - 1]


## La carta se escanea de arriba abajo al cambiar de fusion.
func _draw_projected(canvas: CanvasItem, option: Dictionary, rect: Rect2) -> void:
	if _scan >= 1.0:
		card(canvas, option["id"], rect, CYAN, 1.0)
	else:
		var q := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
		var texture := CardDB.card_texture(option["id"])
		Digital.slice(canvas, q, texture, 0.0, _scan)
		Digital.slice(canvas, q, texture, _scan, 1.0, Color(0.25, 0.7, 1.0, 0.22))
		canvas.draw_rect(rect.grow(0.6), Color(CYAN, 0.7), false, 1.4)
		Digital.scanner(canvas, q, _scan, CYAN, 0.9, 0.05)
	_chosen_light(rect, canvas)


## Todas las fusiones posibles a la vista: una fila que mengua y, si no basta, dos.
func _draw_tray() -> void:
	var count := _options.size()
	var rows := 1
	var tall := minf(62.0, (TRAY.size.x / count - 5.0) / RATIO)
	if tall < 36.0:
		rows = 2
		tall = minf(36.0, (TRAY.size.x / ceilf(count / 2.0) - 3.0) / RATIO)
	var line := ceili(count / float(rows))
	var step := minf(tall * RATIO + 9.0, TRAY.size.x / line)
	for i in count:
		var in_row := mini(line, count - (i / line) * line)
		var at := Vector2(TRAY.get_center().x + (i % line - (in_row - 1) / 2.0) * step, TRAY.get_center().y + (i / line - (rows - 1) / 2.0) * (tall + 4.0))
		var size := Vector2(tall * RATIO, tall) * (1.06 if i == _current else 0.96)
		var rect := Rect2(at - size / 2.0, size)
		var hot := _spot(rect.grow(1.5), "option", i, _options[i]["id"])
		card(self, _options[i]["id"], rect, CYAN, 1.0 if i == _current else 0.55 if hot else 0.0, 1.0 if i == _current or hot else 0.6)
		if _options[i]["count"] > 1: chip(self, "×%d" % _options[i]["count"], Vector2(at.x, rect.end.y - 4), Color("bfefff"), 8)


# --- reactor ------------------------------------------------------------------------------------

func _draw_reactor() -> void:
	var texture := sheet("reactor")
	var rings := Vector2(380, 330) + Vector2(PAD, PAD) * 2.0
	draw_texture_rect_region(texture, Rect2(REACTOR - Vector2(PAD, PAD), rings), Rect2(Vector2.ZERO, rings * SCALE))
	var plate := Vector2(380, 30) + Vector2(PAD, PAD) * 2.0
	draw_texture_rect_region(texture, Rect2(HEADING - Vector2(PAD, PAD), plate), Rect2(Vector2(0, rings.y * SCALE), plate * SCALE))
	Art.label(self, _texts["reactor"], HEADING + Vector2(190, 15), 14, INK, 0.5, 316, 10)
	var core := Vector2(525, 372)
	for i in 3:                     # luces que dan vueltas por el aro
		var turn := _time * 0.9 + i * TAU / 3.0
		var at := core + Vector2(cos(turn) * 163.0, sin(turn) * 163.0 / 3.2)
		draw_circle(at, 6.0, Color(CYAN, 0.25), true, -1.0, true)
		draw_circle(at, 2.2, Color.WHITE, true, -1.0, true)
	var parts: Array = _options[_current]["parts"]
	var ports: Array = PORTS.get(parts.size(), [])
	for i in ports.size():
		var x: float = ports[i]
		var power := 0.8 if _scan >= 0.25 * i else 0.2
		Digital.neon(self, PackedVector2Array([Vector2(x, 401), Vector2(lerpf(x, core.x, 0.35), 388), Vector2(lerpf(core.x, x, 0.35), 380)]), Color(GREEN, power), 1.5)
		part(self, "slot_on", Vector2(x, 432), 0.75)
		var box := Rect2(Vector2(x, 432) - Vector2(50 * RATIO, 50) / 2.0, Vector2(50 * RATIO, 50))
		card(self, parts[i]["id"], box, GREEN, 1.0 if _spot(box.grow(4), "part", i, parts[i]["id"]) else 0.0)
		chip(self, _texts["short"][0] if parts[i]["hand"] else _texts["field"], Vector2(x, 470), Color("5dffb8"), 8)
	for pose: Array in _carousel():
		if pose[0] != _current: _spot(pose[1], "option", pose[0], _options[pose[0]]["id"])
	var front := _carousel().filter(func(pose: Array) -> bool: return pose[0] == _current)
	if not front.is_empty(): _spots.push_front([front[0][1], "option", _current, _options[_current]["id"]])
	if _options.size() > 1:
		for i in 2:
			var hot := _spot(Rect2(ARROWS[i] - Vector2(16, 20), Vector2(32, 40)), "arrow", i * 2 - 1)
			part(self, "arrow", ARROWS[i], 1.25 if hot else 1.0, Color.WHITE, i == 0)


## [fusion, sitio, holograma], de la mas lejana a la del centro.
func _carousel() -> Array:
	var count := _options.size()
	var out := []
	for i in count:
		var off := float(i) - _turn
		if count > 2: off = wrapf(off, -count / 2.0, count / 2.0)
		var far := minf(absf(off), RING.size() - 1.001)
		var a: Array = RING[int(far)]
		var b: Array = RING[int(far) + 1]
		var k := far - int(far)
		var tall := lerpf(a[1], b[1], k)
		var at := Vector2(525.0 + signf(off) * lerpf(a[0], b[0], k), 232.0 + 6.0 * minf(far, 1.0))
		out.append([i, Rect2(at - Vector2(tall * RATIO, tall) / 2.0, Vector2(tall * RATIO, tall)), lerpf(a[2], b[2], k), far])
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[3] > b[3])
	return out


## Las de los lados, en luz.
func _draw_ghosts() -> void:
	if duel == null: return
	_zoom_in(_ghosts)
	for pose: Array in _carousel():
		if pose[0] == _current: continue
		var rect: Rect2 = pose[1]
		var hot := _over == "option%d" % pose[0]
		var texture := CardDB.card_texture(_options[pose[0]]["id"])
		if texture != null: _ghosts.draw_texture_rect(texture, rect, false, Color(pose[2], 1.15 if hot else 0.85, 0.0, 0.95))


func _draw_front() -> void:
	if duel == null: return
	_zoom_in(_front)
	for pose: Array in _carousel():
		var rect: Rect2 = pose[1]
		if pose[0] != _current:
			_front.draw_rect(rect.grow(0.6), Color(CYAN, 0.9 if _over == "option%d" % pose[0] else 0.5), false, 1.1)
			continue
		var option := _options[_current]
		_draw_projected(_front, option, rect)
		var title := _name_of(option["card"])
		if option["count"] > 1: title += "  ×%d" % option["count"]
		chip(_front, title, Vector2(525, 350), Color("bfefff"), 11)
		chip(_front, _values(option), Vector2(525, 367), Color("7fe0ff"), 10)
	Art.label(_front, _texts["tap"], Vector2(525, 490), 9, SOFT, 0.5, 430, 7)
