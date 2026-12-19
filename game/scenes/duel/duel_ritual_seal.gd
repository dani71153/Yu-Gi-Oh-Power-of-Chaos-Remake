extends Node2D
## Dibujos en la piedra de las invocaciones modernas: sellos del sacrificio, onda de la caida y
## remolino de la fusion. Vive dentro del campo (570x600), debajo de las cartas, y se inclina con
## la camara. Cada capa escribe su estado y llama a refresh().

const Vortex := preload("res://scenes/duel/duel_fusion_vortex.gdshader")
const GOLD := Color("ffcf5a")
const MARK_RADIUS := 56.0
const SEAL_RADIUS := [0.0, 74.0, 104.0]
const SIGNS := [0, 18, 26]

var marks: Array = []          # [centro, color, fuerza] de cada carta elegida
var link := 0.0                # 0-1: linea entre las dos primeras
var rings := 0                 # 0 nada, 1 un sacrificio, 2 dos o mas
var center := Vector2.ZERO
var power := 0.0
var spin := 0.0
var tone := GOLD
var waves: Array = []          # [centro, radio, color, fuerza, lado]: 0 = todo, 1 / -1 = su mitad
var dark := 0.0

var _shade: Node2D
var _vortex: ColorRect


func _init() -> void:
	name = "RitualSeal"
	_shade = Node2D.new()
	_shade.show_behind_parent = true
	_shade.draw.connect(_draw_shade)
	add_child(_shade)
	_vortex = ColorRect.new()
	_vortex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_vortex.material = ShaderMaterial.new()
	_vortex.material.shader = Vortex
	_vortex.visible = false
	add_child(_vortex)
	material = CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD


## Centro de la casilla dibujada, en coordenadas del campo.
static func cell(p: int, z: int) -> Vector2:
	return Vector2(DuelGeometry.zone(p, z).x - DuelGeometry.FIELD_X, 360 if p == 0 else 240)


func refresh() -> void:
	queue_redraw()
	_shade.queue_redraw()


func clear() -> void:
	marks = []
	waves = []
	link = 0.0
	rings = 0
	power = 0.0
	dark = 0.0
	_vortex.visible = false
	refresh()


## `first` y `second`: colores de los materiales; `born`: el del corazon del remolino.
func whirl(first: Color, second: Color, born: Color, turn: float, tight: float, size: float, strength: float) -> void:
	_vortex.visible = strength > 0.0
	if not _vortex.visible: return
	_vortex.size = Vector2(size, size)
	_vortex.position = Vector2(295, 300) - _vortex.size / 2.0
	var shader: ShaderMaterial = _vortex.material
	for pair: Array in [["first", first], ["second", second], ["born", born]]:
		shader.set_shader_parameter(pair[0], Vector3(pair[1].r, pair[1].g, pair[1].b))
	shader.set_shader_parameter("turn", turn)
	shader.set_shader_parameter("tight", tight)
	shader.set_shader_parameter("power", strength)


func _draw_shade() -> void:
	if dark > 0.0: _shade.draw_rect(Rect2(0, 0, 570, 600), Color(0.01, 0, 0.04, dark))


func _draw() -> void:
	for mark: Array in marks:
		var gold := Color(GOLD, 0.9 * mark[2])
		var radius: float = MARK_RADIUS * (0.8 + 0.2 * mark[2])
		_disc(mark[0], radius * 1.3, Color(mark[1], 0.5 * mark[2]))
		_ring(mark[0], radius, gold, 1.6)
		_ring(mark[0], radius - 11.0, Color(mark[1], 0.95 * mark[2]), 1.2)
		_signs(mark[0], radius - 5.5, 14, spin, 0.75, gold)
	if link > 0.0 and marks.size() > 1:
		var from: Vector2 = marks[0][0]
		var to: Vector2 = marks[1][0]
		var ahead := (to - from).normalized()
		from += ahead * MARK_RADIUS
		to = from.lerp(to - ahead * MARK_RADIUS, link)
		var color := Color(GOLD, 0.9 * minf(marks[0][2], marks[1][2]))
		for k: float in [-3.0, 3.0]: _line(from + ahead.orthogonal() * k, to + ahead.orthogonal() * k, color, 1.3)
	if rings > 0 and power > 0.0: _draw_seal()
	for wave: Array in waves: _wave(wave[0], wave[1], wave[2], wave[3], wave[4])


func _draw_seal() -> void:
	var radius: float = SEAL_RADIUS[rings] * (0.75 + 0.25 * minf(power, 1.0))
	var gold := Color(GOLD, 0.95 * power)
	var color := Color(tone, 0.9 * power)
	_disc(center, radius * 1.45, Color(tone, 0.6 * power))
	_ring(center, radius, gold, 2.2)
	_ring(center, radius - 14.0, gold, 1.3)
	_signs(center, radius - 7.0, SIGNS[rings], spin, 0.95, gold)
	if rings == 1:
		_ring(center, radius - 20.0, color, 1.0)
		return
	_ring(center, radius - 34.0, color, 1.8)
	_ring(center, radius - 46.0, color, 1.2)
	_signs(center, radius - 40.0, 16, -spin * 1.7, 0.8, Color(tone.lightened(0.4), power))
	for i in 8:
		var spoke := Vector2.from_angle(spin + i * TAU / 8.0)
		_line(center + spoke * (radius - 14.0), center + spoke * (radius - 34.0), gold, 1.4)


## Trazo con halo: [ancho, fuerza] de cada pasada.
static func _strokes(wide: float) -> Array:
	return [[9.0, 0.10], [5.0, 0.18], [wide, 1.0]]


func _ring(at: Vector2, radius: float, color: Color, wide: float) -> void:
	for stroke: Array in _strokes(wide): draw_arc(at, radius, 0.0, TAU, 96, Color(color, color.a * stroke[1]), stroke[0], true)


func _line(a: Vector2, b: Vector2, color: Color, wide: float) -> void:
	for stroke: Array in _strokes(wide): draw_line(a, b, Color(color, color.a * stroke[1]), stroke[0], true)


func _disc(at: Vector2, radius: float, color: Color) -> void:
	const STEPS := 48
	var clear_tone := Color(color, 0)
	for i in STEPS:
		draw_primitive(PackedVector2Array([at, at + Vector2.from_angle(i * TAU / STEPS) * radius, at + Vector2.from_angle((i + 1) * TAU / STEPS) * radius]),
			PackedColorArray([color, clear_tone, clear_tone]), PackedVector2Array())


## Signos sencillos alrededor de un circulo: pluma, agua, sol, anj y escalon.
func _signs(at: Vector2, radius: float, count: int, turn: float, size: float, color: Color) -> void:
	for i in count:
		var angle := turn + i * TAU / count
		draw_set_transform(at + Vector2.from_angle(angle) * radius, angle + PI / 2.0, Vector2.ONE * size)
		match i % 5:
			0: draw_polyline(PackedVector2Array([Vector2(0, 5), Vector2(0, -5), Vector2(3, -2), Vector2(0, 1)]), color, 1.2, true)
			1: draw_polyline(PackedVector2Array([Vector2(-5, 1), Vector2(-3, -2), Vector2(-1, 1), Vector2(1, -2), Vector2(3, 1), Vector2(5, -2)]), color, 1.2, true)
			2:
				draw_arc(Vector2.ZERO, 3.6, 0, TAU, 20, color, 1.2, true)
				draw_circle(Vector2.ZERO, 1.0, color)
			3:
				draw_arc(Vector2(0, -3), 2.4, 0, TAU, 16, color, 1.2, true)
				draw_line(Vector2(0, -0.6), Vector2(0, 5.5), color, 1.2, true)
				draw_line(Vector2(-3, 1.3), Vector2(3, 1.3), color, 1.2, true)
			4: draw_polyline(PackedVector2Array([Vector2(-4, 4), Vector2(-4, 0), Vector2(0, 0), Vector2(0, -4), Vector2(4, -4), Vector2(4, 4), Vector2(-4, 4)]), color, 1.2, true)
	draw_set_transform(Vector2.ZERO)


func _wave(at: Vector2, radius: float, color: Color, strength: float, side: int) -> void:
	const STEPS := 120
	# [radio interior, exterior, fuerza interior, exterior]: cola, filo y halo.
	var bands := [[maxf(radius - 60.0, 0.0), radius, 0.0, 0.7], [radius, radius + 7.0, 1.0, 0.0], [maxf(radius - 6.0, 0.0), radius, 0.0, 1.0]]
	for i in STEPS:
		var a := Vector2.from_angle(i * TAU / STEPS)
		var b := Vector2.from_angle((i + 1) * TAU / STEPS)
		# Con lado, se apaga en la linea central.
		var fade_a := strength
		var fade_b := strength
		if side != 0:
			fade_a *= smoothstep(0.0, 35.0, (at.y + a.y * radius - 300.0) * side)
			fade_b *= smoothstep(0.0, 35.0, (at.y + b.y * radius - 300.0) * side)
		if fade_a <= 0.0 and fade_b <= 0.0: continue
		for band: Array in bands:
			draw_primitive(PackedVector2Array([at + a * band[0], at + a * band[1], at + b * band[1], at + b * band[0]]),
				PackedColorArray([Color(color, fade_a * band[2]), Color(color, fade_a * band[3]), Color(color, fade_b * band[3]), Color(color, fade_b * band[2])]), PackedVector2Array())
