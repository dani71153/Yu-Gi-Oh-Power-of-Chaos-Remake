extends Node2D
## Tienda de Kaiba: un pincel. Cada animacion (shop_fx_*.gd) tiene dos o tres, unos de pintura y otros de luz;
## se borra y se vuelve a pintar en cada fotograma. Medidas del dibujo aprobado: 1200x900.

const Ink := preload("res://scenes/shop/shop_ink.gd")
const LIGHT := preload("res://scenes/shop/shop_light.gdshader")
const BLUE := Color(0.10, 0.50, 1.0)
const CYAN := Color(0.45, 0.85, 1.0)
const PALE := Color(0.85, 0.96, 1.0)
const RED := Color(1.0, 0.13, 0.10)
const GREEN := Color(0.25, 1.0, 0.60)
const COINS := Vector2i(8, 3)            # chips.webp: 24 pasos del giro de la ficha
const COIN := 104.0

static var _round := {}                  # halos ya hechos: exponente de su caida -> textura
static var _profile: GradientTexture2D   # corte de un rayo: blando por los bordes
static var _shadow: ImageTexture         # caja de bordes blandos para las sombras


func _init(light := false) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if light:
		material = ShaderMaterial.new()
		material.shader = LIGHT


static func release() -> void:
	_round.clear()
	_profile = null
	_shadow = null


func clear() -> void:
	RenderingServer.canvas_item_clear(get_canvas_item())


static func _gradient(stops: int, curve: Callable) -> Gradient:
	var made := Gradient.new()
	var at := PackedFloat32Array()
	var colors := PackedColorArray()
	for i in stops + 1:
		at.append(float(i) / stops)
		colors.append(Color(1, 1, 1, curve.call(float(i) / stops)))
	made.offsets = at
	made.colors = colors
	return made


static func _disc(power: float) -> Texture2D:
	if not _round.has(power):
		var made := GradientTexture2D.new()
		made.width = 160
		made.height = 160
		made.fill = GradientTexture2D.FILL_RADIAL
		made.fill_from = Vector2(0.5, 0.5)
		made.fill_to = Vector2(1.0, 0.5)
		made.gradient = _gradient(14, func(x: float) -> float: return pow(1.0 - x, power))
		_round[power] = made
	return _round[power]


## Resplandor redondo u ovalado.
func halo(x: float, y: float, rx: float, ry: float, color: Color, k: float, power := 2.0) -> void:
	if k <= 0.0: return
	RenderingServer.canvas_item_add_texture_rect(get_canvas_item(), Rect2(x - rx, y - ry, rx * 2.0, ry * 2.0), _disc(power).get_rid(), false, Color(color, k))


## Raya de luz con su resplandor.
func ray(a: Vector2, b: Vector2, color: Color, wide: float, k := 1.0, glow := true) -> void:
	if k <= 0.0 or a.is_equal_approx(b): return
	if _profile == null:
		_profile = GradientTexture2D.new()
		_profile.width = 4
		_profile.height = 64
		_profile.fill_to = Vector2(0.0, 1.0)
		_profile.gradient = _gradient(16, func(x: float) -> float: return pow(1.0 - absf(x * 2.0 - 1.0), 1.5))
	if glow: _strip(a, b, 46.0 + wide, Color(color, minf(wide * 0.045, 0.5) * k), _profile.get_rid())
	_strip(a, b, wide * 1.6 + 1.0, Color(color, k), _profile.get_rid())


func _strip(a: Vector2, b: Vector2, wide: float, color: Color, texture: RID) -> void:
	var side := (b - a).orthogonal().normalized() * wide / 2.0
	RenderingServer.canvas_item_add_polygon(get_canvas_item(), PackedVector2Array([a + side, b + side, b - side, a - side]), PackedColorArray([color]),
		PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]), texture)


func ring(x: float, y: float, rx: float, ry: float, color: Color, wide := 2.0, k := 1.0) -> void:
	if k <= 0.0: return
	var points := PackedVector2Array()
	for i in 73: points.append(Vector2(x + cos(TAU * i / 72.0) * rx, y + sin(TAU * i / 72.0) * ry))
	RenderingServer.canvas_item_add_polyline(get_canvas_item(), points, PackedColorArray([Color(color, k * 0.28)]), wide * 4.0, true)
	RenderingServer.canvas_item_add_polyline(get_canvas_item(), points, PackedColorArray([Color(color, k)]), wide, true)


## Una imagen centrada en x, y.
func picture(texture: Texture2D, x: float, y: float, size: Vector2, tint := Color.WHITE) -> void:
	if texture == null or tint.a <= 0.0: return
	RenderingServer.canvas_item_add_texture_rect(get_canvas_item(), Rect2(Vector2(x, y) - size / 2.0, size), texture.get_rid(), false, tint)


static func _box() -> Texture2D:
	if _shadow == null:
		var image := Image.create(48, 48, false, Image.FORMAT_LA8)
		for y in 48:
			for x in 48:
				var edge := Vector2(minf(x, 47 - x), minf(y, 47 - y)) / 11.0
				image.set_pixel(x, y, Color(1, 1, 1, smoothstep(0.0, 1.0, minf(edge.x, 1.0)) * smoothstep(0.0, 1.0, minf(edge.y, 1.0))))
		_shadow = ImageTexture.create_from_image(image)
	return _shadow


## Sombra blanda bajo una caja de medio ancho `w` y medio alto `h`.
func shade(x: float, y: float, w: float, h: float, k: float) -> void:
	picture(_box(), x, y, Vector2(w, h) * 2.5 + Vector2(36, 36), Color(0, 0, 0, k))


## Ficha girando; `step`, su paso de 0 a 23.
func coin(x: float, y: float, size: float, step: int, tint := Color.WHITE) -> void:
	step = posmod(step, COINS.x * COINS.y)
	RenderingServer.canvas_item_add_texture_rect_region(get_canvas_item(), Rect2(Vector2(x, y) - Vector2(size, size) / 2.0, Vector2(size, size)), Ink.sheet("chips").get_rid(),
		Rect2(Vector2(step % COINS.x, step / COINS.x) * COIN, Vector2(COIN, COIN)), tint)
