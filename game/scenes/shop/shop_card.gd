extends Node2D
## Tienda de Kaiba: una carta en el aire (shop_card.gdshader). `at` y `tall` en las medidas de quien la dibuja.

const RATIO := 200.0 / 290.0
const SHADER := preload("res://scenes/shop/shop_card.gdshader")
const BACK := "common/card/card_ura.png"

var art: Texture2D
var _shadow: Node2D
var _dark := 0.0
var _half := Vector2.ZERO
var _drawn: Texture2D


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	material = ShaderMaterial.new()
	material.shader = SHADER
	_shadow = Node2D.new()
	_shadow.show_behind_parent = true
	_shadow.draw.connect(func() -> void:
		if _dark > 0.0: _shadow.draw_texture_rect(_soft(), Rect2(Vector2(6, 12) - _half * 1.25 - Vector2(18, 18), _half * 2.5 + Vector2(36, 36)), false, Color(0, 0, 0, _dark)))
	add_child(_shadow)


func set_art(texture: Texture2D) -> void:
	art = texture


func _draw() -> void:
	if _drawn != null: draw_texture_rect(_drawn, Rect2(-0.5, -0.5, 1, 1), false)


## Un fotograma. `look` puede llevar: turn, nod, fade, shade, shadow, hologram, clock, sweep, heat, window, tear,
## red y focus; lo que falte vuelve a su valor normal.
func pose(at: Vector2, tall: float, look := {}) -> void:
	visible = true
	position = at
	var turn: float = look.get("turn", 0.0)
	var front := cos(turn) >= 0.0
	var texture := art if front else Assets.texture(BACK)
	if texture != _drawn:
		_drawn = texture
		queue_redraw()
	var size := Vector2(tall * RATIO, tall)
	var window: Vector2 = look.get("window", Vector2(-9999, 9999))
	var paint: ShaderMaterial = material
	for pair: Array in [["size", size], ["turn", turn], ["nod", look.get("nod", 0.0)], ["focus", look.get("focus", 1500.0)], ["mirrored", not front], ["clock", look.get("clock", 0.0)],
			["hologram", look.get("hologram", 0.0) if front else 0.0], ["sweep", look.get("sweep", Vector3(-1, 0.1, 0))], ["heat", look.get("heat", Vector2(-1, 0))],
			["window", window - Vector2(at.y, at.y)], ["tear", look.get("tear", 0.0)], ["red", look.get("red", 0.0)], ["shade", look.get("shade", 1.0)], ["fade", look.get("fade", 1.0)]]:
		paint.set_shader_parameter(pair[0], pair[1])
	if look.has("cuts"):
		paint.set_shader_parameter("cuts", look["cuts"])
		paint.set_shader_parameter("slips", look["slips"])
	_dark = look.get("shadow", 0.0)
	_half = Vector2(size.x * absf(cos(turn)), size.y) / 2.0
	_shadow.queue_redraw()


## Tumbada sobre un cuadrilatero: esquinas desde arriba a la izquierda, en el sentido del reloj.
func lay(quad: PackedVector2Array, shade := 1.0) -> void:
	pose(Vector2.ZERO, 290.0, {"shade": shade})
	var middle: Variant = Geometry2D.segment_intersects_segment(quad[0], quad[2], quad[1], quad[3])
	if middle == null: return
	var depths := PackedFloat32Array()
	for i in 4: depths.append(1.0 + quad[i].distance_to(middle) / quad[(i + 2) % 4].distance_to(middle))
	material.set_shader_parameter("lying", true)
	material.set_shader_parameter("corners", quad)
	material.set_shader_parameter("depths", depths)


static func _soft() -> Texture2D:
	return preload("res://scenes/shop/shop_brush.gd")._box()
