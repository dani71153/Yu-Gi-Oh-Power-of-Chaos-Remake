extends Node2D
## Base de las capas de animacion modernas (ataque, sacrificio y fusion): tres lienzos, luz bajo
## las cartas, cartas y brillo encima, y las cuentas para poner una carta en el aire.

const Art := preload("res://scenes/duel/duel_panel_art.gd")
const Paint := preload("res://scenes/duel/duel_card_paint.gd")
const GOLD := Color("ffd75e")
const CREAM := Color("f5edd9")
const BACK_TEXTURE := "common/card/card_ura.png"
const ATTRIBUTE_TONES := {
	"light": Color(1.0, 0.86, 0.45), "dark": Color(0.58, 0.2, 1.0), "water": Color(0.15, 0.55, 1.0),
	"fire": Color(1.0, 0.36, 0.08), "earth": Color(1.0, 0.58, 0.16), "wind": Color(0.2, 0.95, 0.5),
}

## Trazos de los jeroglificos de las magias, en una caja de -1 a 1.
const GLYPHS := [
	[[Vector2(0, 0.9), Vector2(0, -0.1), Vector2(-0.35, -0.5), Vector2(-0.2, -0.9), Vector2(0.2, -0.9), Vector2(0.35, -0.5), Vector2(0, -0.1)], [Vector2(-0.45, 0.1), Vector2(0.45, 0.1)]],
	[[Vector2(-0.9, 0), Vector2(-0.3, -0.45), Vector2(0.4, -0.4), Vector2(0.9, 0.05), Vector2(0.2, 0.35), Vector2(-0.4, 0.3), Vector2(-0.9, 0)], [Vector2(0.1, 0.35), Vector2(0.0, 0.8), Vector2(0.4, 0.75)]],
	[[Vector2(-0.8, -0.3), Vector2(-0.4, 0), Vector2(0, -0.3), Vector2(0.4, 0), Vector2(0.8, -0.3)], [Vector2(-0.8, 0.3), Vector2(-0.4, 0.6), Vector2(0, 0.3), Vector2(0.4, 0.6), Vector2(0.8, 0.3)]],
	[[Vector2(-0.75, 0.65), Vector2(0, -0.75), Vector2(0.75, 0.65), Vector2(-0.75, 0.65)], [Vector2(-0.35, 0), Vector2(0.35, 0)]],
	[[Vector2(-0.5, 0.8), Vector2(-0.5, -0.8), Vector2(0.5, -0.8), Vector2(0.5, 0.8)], [Vector2(0, -0.35), Vector2(0, 0.35)]],
]

var tempo := 1.0                    # ritmo de las magias (LauncherSettings.EFFECT_SPEEDS)
var _visual: Node2D
var _light: Node2D
var _face: Node2D
var _shine: Node2D
var _halo: GradientTexture2D
var _rng := RandomNumberGenerator.new()
var _drawn := false
var _spent: Array = []             # lo que esta capa ha retirado de la vista (ver _spend)


func _init() -> void:
	z_index = 49                   # sobre la mesa y bajo los efectos y las cifras
	texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_halo = GradientTexture2D.new()
	_halo.gradient = Gradient.new()
	_halo.gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.6, 1.0])
	_halo.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.12), Color(1, 1, 1, 0)])
	_halo.fill = GradientTexture2D.FILL_RADIAL
	_halo.fill_from = Vector2(0.5, 0.5)
	_halo.fill_to = Vector2(1.0, 0.5)
	_halo.width = 128
	_halo.height = 128
	_light = _layer(_draw_light, true)
	_face = _layer(_draw_face, false)
	_shine = _layer(_draw_shine, true)


func _layer(painter: Callable, add: bool) -> Node2D:
	var node := Node2D.new()
	if add:
		node.material = CanvasItemMaterial.new()
		node.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	node.draw.connect(painter)
	add_child(node)
	return node


func busy() -> bool:
	return false


func _draw_light() -> void:
	pass


func _draw_face() -> void:
	pass


func _draw_shine() -> void:
	pass


func _refresh() -> void:
	_drawn = busy()
	queue_redraw()
	for node: Node2D in [_light, _face, _shine]: node.queue_redraw()


## Una carta deja de verse, con sus cifras, hasta que el motor la retire de la casilla `z`
## (-1 = de la mano).
func _spend(p: int, z: int, object: Dictionary) -> void:
	var entry := [p, z, object]
	_spent.append(entry)
	_visual.spent.append(entry)


## Olvida las que ya salieron de su sitio; sin `wait`, todas.
func _forget(wait: bool) -> void:
	for i in range(_spent.size() - 1, -1, -1):
		var entry: Array = _spent[i]
		var places: Array = [_visual.table.field[entry[0]][entry[1]]] if entry[1] >= 0 else _visual.table.hand[entry[0]]
		if wait and places.any(func(object: Dictionary) -> bool: return is_same(object, entry[2])): continue
		_spent.remove_at(i)
		_visual.spent = _visual.spent.filter(func(other: Array) -> bool: return not is_same(other, entry))
		_visual.put_down(entry[2])


# --- cartas en el aire -------------------------------------------------------------------------

## Tamaño de la mesa en pantalla alrededor de un punto.
static func _near(at: Vector2) -> float:
	return (DuelCamera.project(at + Vector2(5, 0)) - DuelCamera.project(at - Vector2(5, 0))).length() / 10.0


static func _lift(at: Vector2, height: float) -> Vector2:
	return DuelCamera.project(at) - Vector2(0, height * _near(at))


## Esquinas en pantalla de una carta sobre la mesa. `pitch` la pone de pie (0 = tumbada), con el
## borde lejano hacia arriba; `roll` la gira sobre la mesa.
static func _quad(pose: Dictionary) -> PackedVector2Array:
	var height := float(pose.get("h", 0.0))
	var roll := float(pose.get("roll", 0.0))
	var pitch := float(pose.get("pitch", 0.0)) * cos(roll)
	var size: Vector2 = DuelGeometry.FIELD_SIZE * float(pose.get("scale", 1.0)) * (1.0 + height / 260.0)
	var out := PackedVector2Array()
	for corner: Vector2 in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
		var v := corner * size
		out.append(_lift(Vector2(pose["at"]) + Vector2(v.x, v.y * cos(pitch)).rotated(roll), height - v.y * sin(pitch)))
	return out


## Sitio de un cartel encima de una casilla, sin salirse de la mesa.
static func _above(at: Vector2, height: float) -> Vector2:
	var place := DuelCamera.project(at) - Vector2(0, height)
	return Vector2(clampf(place.x, 340.0, 690.0), maxf(place.y, 8.0))


## Carta plana de la mano vista por la camara.
static func _hand_quad(center: Vector2, size: Vector2, angle: float) -> PackedVector2Array:
	return DuelCamera.affine_at(center) * Paint.quad(center, size, angle)


static func _between(a: PackedVector2Array, b: PackedVector2Array, t: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 4: out.append(a[i].lerp(b[i], t))
	return out


## Estrecha la carta hacia su eje, como si girara sobre el.
static func _squeezed(q: PackedVector2Array, width: float) -> PackedVector2Array:
	var top := (q[0] + q[1]) / 2.0
	var low := (q[2] + q[3]) / 2.0
	return PackedVector2Array([top.lerp(q[0], width), top.lerp(q[1], width), low.lerp(q[2], width), low.lerp(q[3], width)])


static func _middle(q: PackedVector2Array) -> Vector2:
	return (q[0] + q[2]) / 2.0


static func _fade(age: float, total: float, hold := 0.0) -> float:
	return 1.0 - clampf((age - total * hold) / (total * (1.0 - hold)), 0.0, 1.0)


## Color del atributo de una carta; dorado si no lo tiene o no se debe saber.
static func _tone(card: int, known := true) -> Color:
	return ATTRIBUTE_TONES.get(str(CardDB.by_id(card).get("attribute", "")), GOLD) if known else GOLD


static func _card_texture(card: int, face: bool) -> Texture2D:
	return CardDB.card_texture(card) if face else Assets.texture(BACK_TEXTURE)


## Tic de la simulacion dentro del evento activo, con su fraccion.
func _tick() -> float:
	return float(_visual.frame) + _visual.between()


## Tics que dura un tramo con el ritmo elegido; `speed` 2 = version corta.
func _paced(ticks: int, speed := 1.0) -> int:
	return maxi(int(ticks / (tempo * minf(speed, 2.0))), 1)


# --- pinceles ----------------------------------------------------------------------------------

func _blob(canvas: CanvasItem, at: Vector2, size: Vector2, color: Color) -> void:
	canvas.draw_texture_rect(_halo, Rect2(at - size / 2.0, size), false, color)


static func _blend(canvas: CanvasItem, points: Array, colors: Array) -> void:
	canvas.draw_primitive(PackedVector2Array(points), PackedColorArray(colors), PackedVector2Array())


## Chispa: halo de color con el centro blanco.
func _spark(at: Vector2, size: float, color: Color) -> void:
	_blob(_shine, at, Vector2(size, size), color)
	_shine.draw_circle(at, size * 0.09, Color(1, 1, 1, color.a))


## Tubo de luz por una lista de [punto, ancho, fuerza].
func _tube(canvas: CanvasItem, path: Array, color: Color) -> void:
	for layer: Array in [[11.0, 0.5, color], [4.5, 0.9, color], [1.8, 1.0, color.lightened(0.8)]]:
		var tone: Color = layer[2]
		var clear := Color(tone, 0)
		for i in path.size() - 1:
			var a: Vector2 = path[i][0]
			var b: Vector2 = path[i + 1][0]
			var side_a: Vector2 = (b - Vector2(path[maxi(i - 1, 0)][0])).normalized().orthogonal() * float(layer[0]) * float(path[i][1])
			var side_b: Vector2 = (Vector2(path[mini(i + 2, path.size() - 1)][0]) - a).normalized().orthogonal() * float(layer[0]) * float(path[i + 1][1])
			var tone_a := Color(tone, float(layer[1]) * float(path[i][2]))
			var tone_b := Color(tone, float(layer[1]) * float(path[i + 1][2]))
			for k in [-1.0, 1.0]: _blend(canvas, [a, b, b + side_b * k, a + side_a * k], [tone_a, tone_b, clear, clear])


## Cartel de cuenta con un rombo por carta: "Sacrificio 1 / 2".
func _draw_count(title: String, done: int, total: int, at: Vector2, color: Color, power: float) -> void:
	var value := "%s  %d / %d" % [title, done, total]
	var width := maxf(Art._width(Art.font(), value, 16) + 32.0, 120.0)
	var box := Rect2(at - Vector2(width / 2.0, 0), Vector2(width, 48))
	Art.box(_face, box, Color(0.05, 0.02, 0.09, 0.94 * power), Color(color, power), 7, 1)
	Art.label(_face, value, box.position + Vector2(width / 2.0, 15), 16, Color(CREAM, power), 0.5)
	for i in total:
		var c := box.position + Vector2(width / 2.0 + (i - (total - 1) / 2.0) * 22.0, 35)
		var diamond := PackedVector2Array([c + Vector2(0, -6), c + Vector2(6, 0), c + Vector2(0, 6), c + Vector2(-6, 0)])
		if i < done: _face.draw_colored_polygon(diamond, Color(color, power))
		diamond.append(diamond[0])
		_face.draw_polyline(diamond, Color(color, power), 1.3, true)
