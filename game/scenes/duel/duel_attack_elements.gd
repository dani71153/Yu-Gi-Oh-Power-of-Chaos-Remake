extends "res://scenes/duel/duel_attack_shadows.gd"
## Las otras seis familias (amplia duel_attack_shadows.gd; es la capa que se crea). Bocetos en el
## Pen, marcos 163-169. A distancia: la carta se levanta en su casilla y el golpe viaja.
## - Aliento (dragones): una llamarada del color del atributo; la carta arde de abajo arriba.
## - Chispa de fuego (piro): almas de fuego giran, una vuela como un cometa y estalla en columna.
## - Chispa de trueno: una nube de tormenta sobre el rival suelta un rayo; la carta salta en trozos.
## - Marea (peces, aqua y serpientes marinas): un chorro de agua rompe en lenguas que caen; queda
##   un charco.
## - Espinas (plantas e insectos): una raiz corre bajo la mesa y las enredaderas estrujan la carta.
## - Rafaga (bestias aladas): alas de viento, una media luna con plumas y un tornado.
## Cuerpo a cuerpo:
## - Aplastar (rocas y maquinas): cae delante del rival, la mesa se agrieta y el rival se hace piedra.
## El fuego y el agua son shaders (duel_fire.gdshader y duel_water.gdshader): ruido, sin imagenes.

const ELEMENTS := {1: "ali", 4: "chf", 19: "cht", 8: "mar", 14: "mar", 5: "mar", 13: "esp", 10: "esp", 16: "raf", 6: "apl", 7: "apl"}
const ELEMENT_TONES := {"ali": Color(1.0, 0.45, 0.12), "chf": Color(1.0, 0.45, 0.12), "cht": Color(0.47, 0.75, 1.0), "mar": Color(0.2, 0.6, 1.0),
	"esp": Color(0.45, 0.9, 0.35), "raf": Color(0.55, 1.0, 0.8), "apl": Color(1.0, 0.6, 0.25)}
const AFAR := ["ali", "chf", "cht", "mar", "esp", "raf"]
## Filas de la rampa del fuego, por atributo.
const ROWS := {"fire": 0, "dark": 1, "light": 2, "water": 3, "wind": 4, "earth": 5}
const RAMPS := [
	[Color(0, 0, 0), Color(0.47, 0.05, 0.01), Color(0.92, 0.24, 0.02), Color(1.0, 0.55, 0.12), Color(1.0, 0.84, 0.47), Color(1.0, 0.98, 0.92)],
	[Color(0, 0, 0), Color(0.22, 0.02, 0.33), Color(0.51, 0.14, 0.78), Color(0.75, 0.39, 1.0), Color(0.92, 0.75, 1.0), Color(1.0, 0.96, 1.0)],
	[Color(0, 0, 0), Color(0.35, 0.25, 0.05), Color(0.75, 0.6, 0.2), Color(1.0, 0.85, 0.45), Color(1.0, 0.95, 0.8), Color(1, 1, 1)],
	[Color(0, 0, 0), Color(0.02, 0.1, 0.35), Color(0.1, 0.35, 0.85), Color(0.3, 0.65, 1.0), Color(0.7, 0.9, 1.0), Color(1, 1, 1)],
	[Color(0, 0, 0), Color(0.03, 0.25, 0.12), Color(0.1, 0.6, 0.3), Color(0.35, 0.9, 0.55), Color(0.75, 1.0, 0.85), Color(1, 1, 1)],
	[Color(0, 0, 0), Color(0.4, 0.15, 0.02), Color(0.8, 0.4, 0.05), Color(1.0, 0.65, 0.2), Color(1.0, 0.88, 0.55), Color(1.0, 1.0, 0.92)],
]
const EMBER := Color(1.0, 0.55, 0.15)
const STORM := Color(0.15, 0.14, 0.2)
const BOLT := Color(0.55, 0.78, 1.0)
const FOAM := Color(0.85, 0.95, 1.0)
const VINE := Color(0.14, 0.32, 0.12)
const VINE_LIT := Color(0.5, 0.85, 0.35)
const WIND := Color(0.55, 1.0, 0.8)
const DIRT := Color(0.62, 0.52, 0.4)
const MAGMA := Color(1.0, 0.55, 0.18)
## Donde se parte el cristal segun quien recibe (como duel_direct_fx.gd) y el tamaño del golpe alli.
const GLASS_AT := [Vector2(505, 372), Vector2(525, 92)]
const GLASS_NEAR := 1.6
## Salpicadura de Marea: giro respecto al chorro, fuerza, retraso y ancho de cada lengua.
const SPLASH := [[-0.48, 0.78, 1.0, 9.0], [-0.13, 1.0, 0.85, 11.0], [0.25, 0.88, 0.95, 8.0], [0.57, 0.62, 0.75, 7.0], [-0.93, 0.5, 0.7, 6.0], [0.92, 0.44, 0.65, 5.0]]

var _fire: Node2D
var _water: Node2D
var _matter: Node2D               # cuerpos con volumen (duel_matter.gdshader), sobre la cara
var _matter_back: Node2D          # y lo que va detras de la carta
var _ether: Node2D                # espiritus que emiten luz (duel_ether.gdshader)
## Tajos, medias lunas y chispas que pide la pasada de brillo; los pintan la materia y la luz con
## cuerpo en el fotograma siguiente (cada capa solo puede pintar en su pasada).
var _glows: Array = []
static var _noise: ImageTexture
static var _ramps: ImageTexture


func _init() -> void:
	super()
	if _noise == null: _noise = _make_noise()
	if _ramps == null: _ramps = _make_ramps()
	_water = _shader_layer(_draw_water, preload("res://scenes/duel/duel_water.gdshader"))
	move_child(_water, _shine.get_index())
	_fire = _shader_layer(_draw_fire, preload("res://scenes/duel/duel_fire.gdshader"))
	var matter := preload("res://scenes/duel/duel_matter.gdshader")
	_matter_back = _shader_layer(_draw_matter_back, matter)
	move_child(_matter_back, _face.get_index())
	_matter = _shader_layer(_draw_matter, matter)
	move_child(_matter, _face.get_index() + 1)
	_ether = _shader_layer(_draw_ether, preload("res://scenes/duel/duel_ether.gdshader"))
	move_child(_ether, _matter.get_index() + 1)


func _shader_layer(painter: Callable, shader: Shader) -> Node2D:
	var node := _layer(painter, false)
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("noise", _noise)
	material.set_shader_parameter("ramps", _ramps)
	node.material = material
	return node


static func _make_noise() -> ImageTexture:
	var noise := FastNoiseLite.new()
	noise.seed = 21
	noise.frequency = 0.025
	noise.fractal_octaves = 4
	var image := noise.get_seamless_image(128, 128)
	image.convert(Image.FORMAT_RGBA8)
	return ImageTexture.create_from_image(image)


static func _make_ramps() -> ImageTexture:
	const WIDE := 64
	var image := Image.create(WIDE, RAMPS.size(), false, Image.FORMAT_RGBA8)
	for y in RAMPS.size():
		var stops: Array = RAMPS[y]
		for x in WIDE:
			var at := x / float(WIDE - 1) * (stops.size() - 1)
			var i := mini(int(at), stops.size() - 2)
			image.set_pixel(x, y, (stops[i] as Color).lerp(stops[i + 1], at - i))
	return ImageTexture.create_from_image(image)


func _refresh() -> void:
	super()
	for node: Node2D in [_fire, _water, _matter, _matter_back, _ether]:
		if node != null: node.queue_redraw()


func _advance_star(delta: float) -> void:
	super(delta)
	# En el ataque directo el golpe va al punto donde se rompe el cristal, y por encima de el.
	if _glassy() and attack.direct != null and not attack.direct._hit.is_empty(): _it["hit"] = attack.direct._hit["at"]
	for node: Node2D in [_fire, _water, _face, _matter, _matter_back, _ether]:
		node.z_as_relative = _shine.z_as_relative
		node.z_index = _shine.z_index


## Ataque directo con familia (marcos 174-184 del Pen): el golpe viaja al cristal y lo parte a su
## manera; la rotura de siempre sigue igual, con las grietas del color de la familia.
func lunge(p: int, z: int, card: int, prey: Vector2, near: float, direct: bool) -> void:
	super(p, z, card, prey, near, direct)
	if direct and _family(): _it["prey"] = GLASS_AT[1 - p]


func blow(how: String, p: int, z: int, card: int, prey: Vector2, near: float) -> void:
	super(how, p, z, card, prey, near)
	if _it["direct"] and _family():
		_it["hit"] = GLASS_AT[1 - p]
		_it["near"] = GLASS_NEAR


## Color de las grietas del cristal; transparente si el golpe no es de una familia.
func glass_tone() -> Color:
	return Color(_it["tone"]) if _glassy() else Color(0, 0, 0, 0)


func _family() -> bool:
	return not _it.is_empty() and str(_it["kind"]) not in ["", "reap"]


func _glassy() -> bool:
	return _family() and _it.get("direct", false) and _it.get("step", "") == "blow"


## Radios del cristal roto, del golpe al borde.
func _spokes() -> Array:
	var out := []
	if attack == null or attack.direct == null or attack.direct._hit.is_empty(): return out
	var rings: Array = attack.direct._rings
	if rings.is_empty(): return out
	for i in (rings[0] as Array).size():
		var line := PackedVector2Array()
		for ring: Array in rings: line.append(attack.direct._inside(ring[i]))
		out.append(line)
	return out


## Trozo de un radio hasta `f` (0-1) de su largo.
static func _stretch(line: PackedVector2Array, f: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var reach := f * (line.size() - 1)
	for k in line.size():
		if k <= reach: out.append(line[k])
		else:
			out.append(line[k - 1].lerp(line[k], reach - (k - 1)))
			break
	return out


func _kind_of(card: int) -> String:
	var kind := super(card)
	if kind != "": return kind
	return ELEMENTS.get(int(CardDB.by_id(card).get("type_id", 0)), "")


func _tone_of(card: int) -> Color:
	var kind := _kind_of(card)
	if kind == "ali": return _tone(card)
	return ELEMENT_TONES[kind] if ELEMENT_TONES.has(kind) else super(card)


func ranged(card: int) -> bool:
	return super(card) or (style != "off" and _kind_of(card) in AFAR)


func melee(card: int) -> bool:
	return super(card) or (style != "off" and _kind_of(card) == "apl")


func gritty(card: int) -> bool:
	return super(card) or _kind_of(card) == "apl"


func _element() -> bool:
	return not _it.is_empty() and str(_it["kind"]) in ELEMENT_TONES


func _row() -> float:
	var row := 0
	if _it["kind"] == "ali": row = ROWS.get(str(CardDB.by_id(int(_it["card"])).get("attribute", "")), 0)
	return (row + 0.5) / RAMPS.size()


## Fuerza del golpe al final: todo se apaga.
func _out() -> float:
	return 1.0 - smoothstep(0.75, 1.0, _done())


# --- pinceles ----------------------------------------------------------------------------------

## Chorro por `path` con anchos de `w0` a `w1`; `data`: color con los datos del shader.
## `shape`: si llega, multiplica el ancho en cada punto (pluma, hoja, zarpazo).
func _stream(canvas: CanvasItem, path: PackedVector2Array, w0: float, w1: float, data: Color, shape := PackedFloat32Array()) -> void:
	if path.size() < 2 or data.a <= 0.0: return
	var along := 0.0
	var wide := maxf((w0 + w1) * 0.5, 1.0)
	var last := []
	for k in path.size():
		var t := k / float(path.size() - 1)
		var way := (path[mini(k + 1, path.size() - 1)] - path[maxi(k - 1, 0)]).normalized()
		var side := way.orthogonal() * lerpf(w0, w1, t) * (shape[k] if k < shape.size() else 1.0)
		if k > 0: along += path[k].distance_to(path[k - 1]) / (wide * 2.0)
		var now := [path[k] + side, path[k] - side, along]
		if k > 0:
			canvas.draw_primitive(PackedVector2Array([last[0], now[0], now[1], last[1]]), PackedColorArray([data, data, data, data]),
				PackedVector2Array([Vector2(last[2], 0), Vector2(along, 0), Vector2(along, 1), Vector2(last[2], 1)]))
		last = now


## Rectangulo de pie con la base en `base` (llama o charco segun `data.g`).
func _patch(canvas: CanvasItem, base: Vector2, size: Vector2, data: Color, centered := false) -> void:
	if data.a <= 0.0 or size.x < 1.0: return
	var top := base - Vector2(size.x / 2.0, size.y / 2.0 if centered else size.y)
	canvas.draw_primitive(PackedVector2Array([top, top + Vector2(size.x, 0), top + size, top + Vector2(0, size.y)]), PackedColorArray([data, data, data, data]),
		PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]))


func _wavy(from: Vector2, to: Vector2, amp: float, waves: float, f: float, count := 24, phase := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	var side := (to - from).orthogonal().normalized()
	for k in count:
		var t := f * k / float(count - 1)
		out.append(from.lerp(to, t) + side * amp * sin(t * PI * waves * 2.0 + phase + _time * 5.0) * sin(t * PI))
	return out


## Trozo de carta sin borde, de `a` a `b` en fracciones.
func _cell(quad: PackedVector2Array, a: Vector2, b: Vector2, texture: Texture2D, push: Vector2, turn: float, tint: Color) -> void:
	if tint.a <= 0.0: return
	var uvs := [a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]
	var points := PackedVector2Array()
	for uv: Vector2 in uvs: points.append(_on_card(quad, uv))
	var hub := (points[0] + points[2]) / 2.0
	for i in 4: points[i] = hub + push + (points[i] - hub).rotated(turn)
	_face.draw_primitive(points, PackedColorArray([tint, tint, tint, tint]), PackedVector2Array(uvs), texture)


## Brasas que suben: puntos que brillan con una cola corta.
func _cinders(at: Vector2, radius: float, tall: float, count: int, power: float, tint := EMBER) -> void:
	if power <= 0.0: return
	_rng.seed = int(_it["seed"]) + 13
	for i in count:
		var x := _rng.randf_range(-1.0, 1.0) * radius
		var life := fposmod(_rng.randf() + _time * _rng.randf_range(0.5, 1.1), 1.0)
		var spot := at + Vector2(x + 8.0 * sin(life * 6.0 + i), -tall * life)
		var alpha := power * sin(life * PI)
		_shine.draw_line(spot, spot + Vector2(-2.0 * sin(i + life * 4.0), 5.0), Color(tint, 0.6 * alpha), 1.4, true)
		_blob(_shine, spot, Vector2(9, 9) * _rng.randf_range(0.6, 1.4), Color(tint, alpha))
		_shine.draw_circle(spot, 0.9, Color(1, 0.95, 0.8, alpha))


## Carta que arde de abajo arriba; `f` de 0 a 1. La linea de quemado es curva y continua: en la
## capa de cara lo que queda de la carta con el borde chamuscado; en la de brillo, la brasa del borde.
func _draw_burning(quad: PackedVector2Array, f: float, near: float) -> void:
	const COLUMNS := 18
	var seed := float(int(_it["seed"]) % 97)
	var line := func(x: float) -> float:
		return 1.15 - f * 1.45 + 0.07 * sin(x * 7.0 + seed) + 0.04 * sin(x * 17.0 + seed * 1.7 + _time * 3.0)
	# Arde de abajo arriba en la pantalla, este la carta de pie o tumbada: `x` cruza, `y` baja.
	var down := quad[3] - quad[0]
	var across := quad[1] - quad[0]
	var tall := absf(down.y) >= absf(across.y)
	var flip := (down.y if tall else across.y) < 0.0
	var on := func(x: float, y: float) -> Vector2:
		var b := 1.0 - y if flip else y
		return Vector2(x, b) if tall else Vector2(b, x)
	var edge := PackedVector2Array()
	for c in COLUMNS + 1:
		var x := c / float(COLUMNS)
		var y: float = line.call(x)
		if y > 0.0 and y < 1.0: edge.append(_on_card(quad, on.call(x, y)))
	if _pass == "shine":
		if edge.size() > 1:
			_shine.draw_polyline(edge, Color(EMBER, 0.45), 6.0 * near, true)
			_shine.draw_polyline(edge, Color(1.0, 0.85, 0.5, 0.95), 1.8 * near, true)
			for k in range(0, edge.size(), 3): _blob(_shine, edge[k], Vector2(18, 14) * near, Color(EMBER, 0.6))
		return
	if _pass != "face": return
	var texture: Texture2D = _it["front"]
	var char_ := Color(0.22, 0.08, 0.03)
	for c in COLUMNS:
		var x0 := c / float(COLUMNS)
		var x1 := (c + 1) / float(COLUMNS)
		var y0 := clampf(line.call(x0), 0.0, 1.0)
		var y1 := clampf(line.call(x1), 0.0, 1.0)
		if y0 <= 0.0 and y1 <= 0.0: continue
		var b0 := clampf(y0 - 0.12, 0.0, 1.0)
		var b1 := clampf(y1 - 0.12, 0.0, 1.0)
		var white := Color.WHITE
		var top := [on.call(x0, 0.0), on.call(x1, 0.0), on.call(x1, b1), on.call(x0, b0)]
		var band := [on.call(x0, b0), on.call(x1, b1), on.call(x1, y1), on.call(x0, y0)]
		for part: Array in [[top, [white, white, white, white]], [band, [white, white, char_, char_]]]:
			var uvs := PackedVector2Array(part[0])
			var points := PackedVector2Array()
			for uv in uvs: points.append(_on_card(quad, uv))
			_face.draw_primitive(points, PackedColorArray(part[1]), uvs, texture)
	# Humo que sube de lo quemado.
	for k in edge.size():
		var life := fposmod(_time * 1.3 + k * 0.37, 1.0)
		_face.draw_circle(edge[k] + Vector2(0, -26.0 * near * life), 1.8 * near, Color(0.3, 0.28, 0.3, 0.7 * (1.0 - life)))


## Trozos que saltan desde el centro; `f` de 0 a 1.
func _draw_shards(quad: PackedVector2Array, f: float, near: float, tint: Color, drop: float, spin: float) -> void:
	_rng.seed = _it["seed"]
	for cell: Array in _cells(3, 4):
		var hub: Vector2 = (cell[0] + cell[2]) / 2.0
		var away := (_on_card(quad, hub) - _middle(quad)).normalized()
		var push := (away * _rng.randf_range(30, 70) * ease(f, 0.4) + Vector2(0, drop * f * f)) * near
		_cell(quad, cell[0], cell[2], _it["front"], push, _rng.randf_range(-spin, spin) * f, Color(Color.WHITE.lerp(tint, smoothstep(0.0, 0.4, f)), 1.0 - smoothstep(0.55, 1.0, f)))


## La carta rival entera hasta que se rompe.
func _draw_whole(quad: PackedVector2Array, tint := Color.WHITE, push := Vector2.ZERO) -> void:
	if push == Vector2.ZERO:
		Paint.card(_face, quad, _it["front"], tint)
		return
	_cell(quad, Vector2.ZERO, Vector2.ONE, _it["front"], push, 0.0, tint)


func _bolt(from: Vector2, to: Vector2, seed: int, wide: float, alpha: float, twigs := 3) -> void:
	if alpha <= 0.0: return
	_rng.seed = seed
	var side := (to - from).orthogonal().normalized()
	var line := PackedVector2Array([from])
	for k in range(1, 10): line.append(from.lerp(to, k / 10.0) + side * _rng.randf_range(-1.0, 1.0) * from.distance_to(to) * 0.08)
	line.append(to)
	_shine.draw_polyline(line, Color(BOLT, 0.25 * alpha), wide * 5.0, true)
	_shine.draw_polyline(line, Color(BOLT, 0.7 * alpha), wide * 1.8, true)
	_shine.draw_polyline(line, Color(1, 1, 1, alpha), wide * 0.7, true)
	for i in twigs:
		var start := line[_rng.randi_range(2, 7)]
		var way := (to - from).normalized().rotated(_rng.randf_range(0.5, 1.1) * (1.0 if _rng.randf() < 0.5 else -1.0))
		var twig := PackedVector2Array([start])
		for k in 3: twig.append(twig[-1] + way.rotated(_rng.randf_range(-0.5, 0.5)) * from.distance_to(to) * 0.1)
		_shine.draw_polyline(twig, Color(BOLT, 0.6 * alpha), wide * 0.9, true)
		_shine.draw_polyline(twig, Color(1, 1, 1, 0.8 * alpha), wide * 0.35, true)


## Pluma con barbas y raquis (pasada de materia).
func _feather(at: Vector2, size: float, turn: float, alpha: float) -> void:
	if _pass != "matter" or alpha <= 0.0: return
	var way := Vector2.from_angle(turn)
	var side := way.orthogonal()
	var path := PackedVector2Array()
	var shape := PackedFloat32Array()
	for k in 10:
		var t := k / 9.0
		path.append(at + way * size * (t - 0.5) + side * size * 0.08 * sin(t * PI))
		shape.append(pow(sin(clampf(t * 1.08, 0.0, 1.0) * PI * 0.92 + 0.12), 0.6) if t > 0.06 else 0.15)
	_stream(_matter, path, size * 0.24, size * 0.24, Color(0, 0.5, 1.15, alpha), shape)


## Media luna de viento: la pide el brillo y la pinta la luz con cuerpo (_crescent_body).
func _crescent(at: Vector2, radius: float, turn: float, wide: float, alpha: float) -> void:
	if alpha > 0.0: _glows.append(["crescent", [at, radius, turn, wide, alpha]])


func _crescent_body(args: Array) -> void:
	var at: Vector2 = args[0]
	var radius: float = args[1]
	var turn: float = args[2]
	var wide: float = args[3]
	var alpha: float = args[4]
	var path := PackedVector2Array()
	var shape := PackedFloat32Array()
	for k in 21:
		var t := k / 20.0
		var a := turn - 1.1 + 2.2 * t
		path.append(at + Vector2(cos(a), sin(a) * 0.55) * radius)
		shape.append(maxf(sin(t * PI), 0.04))
	_stream(_ether, path, wide * 2.4, wide * 2.4, Color(WIND, 0.85 * alpha), shape)
	_stream(_ether, path, wide * 0.55, wide * 0.55, Color(0.9, 1.0, 0.96, alpha), shape)


func _crack(from: Vector2, to: Vector2, seed: int, jag: float) -> PackedVector2Array:
	_rng.seed = seed
	var side := (to - from).orthogonal().normalized()
	var line := PackedVector2Array([from])
	for k in range(1, 7): line.append(from.lerp(to, k / 7.0) + side * _rng.randf_range(-jag, jag))
	line.append(to)
	return line


# --- capas -------------------------------------------------------------------------------------

func _draw_light() -> void:
	_pass = "light"
	if not _element():
		super()
		return
	var step := str(_it["step"])
	var near: float = _it["near"]
	var tone: Color = _it["tone"]
	if step == "lunge":
		var f: float = _it["f"]
		_blob(_light, _it["prey"], Vector2(170, 140) * near, Color(tone, 0.35 * f))
		if _it["kind"] == "esp": _blob(_light, _it["prey"] + Vector2(0, 30) * near, Vector2(200, 60) * near, Color(VINE_LIT, 0.4 * f))
		if _it["kind"] == "chf":
			for k in 3: _blob(_light, _soul_at(k, f, 0.0), Vector2(90, 90) * near * (1.5 if k == 0 and f > 0.35 else 1.0), Color(EMBER, 0.55 * _soul_shown(k, f)))
		if _it["kind"] == "raf":
			_pass = "light"
			_wings(f, near)
		return
	if step != "blow": return
	var u := _done()
	var hit: Vector2 = _it["hit"]
	var flash := smoothstep(0.0, 0.08, u) * _out()
	match str(_it["kind"]):
		"cht":
			var strike := (1.0 - smoothstep(0.08, 0.35, u)) * (0.6 + 0.4 * sin(_time * 60.0))
			_blob(_light, hit, Vector2(300, 240) * near * _might() / SIZE, Color(BOLT, 0.9 * strike))
		"apl": _blob(_light, _impact(), Vector2(260, 120) * near * _might() / SIZE, Color(MAGMA, 0.7 * (1.0 - smoothstep(0.1, 0.6, u))))
		"chf": _blob(_light, hit + Vector2(0, -30) * near, Vector2(2.2, 2.4) * _zone_wide(), Color(EMBER, 0.7 * flash))
		_: _blob(_light, hit, Vector2(240, 200) * near * _might() / SIZE, Color(tone, 0.7 * flash))


func _draw_face() -> void:
	_pass = "face"
	if _glassy(): _glass_face()
	if not _element():
		super()
		return
	_pass = "face"
	var step := str(_it["step"])
	if step == "lunge": _lunge_face()
	elif step == "blow": _blow_face()


func _draw_shine() -> void:
	_pass = "shine"
	_glows.clear()
	if _glassy(): _glass_shine()
	if not _element():
		super()
		return
	_pass = "shine"
	var step := str(_it["step"])
	if step == "lunge": _lunge_shine()
	elif step == "blow": _blow_shine()


func _draw_fire() -> void:
	if not _element() or str(_it["kind"]) not in ["ali", "chf"]: return
	var near: float = _it["near"]
	var row := _row()
	var front := _attacker_front()
	if _it["step"] == "lunge":
		var f: float = _it["f"]
		if _it["kind"] == "ali":
			_patch(_fire, front + Vector2(0, 12) * near, Vector2(90, 140) * near * smoothstep(0.0, 0.3, f) * (1.0 - smoothstep(0.35, 0.6, f)), Color(row, 1, 0, 1))
			var head := ease(smoothstep(0.25, 1.0, f), 0.7)
			for k in 3:
				var off := (k - 1) * 9.0 * near
				_stream(_fire, _wavy(front, Vector2(_it["prey"]) + Vector2(off, 0), (6.0 + 4.0 * k) * near, 1.3, head, 22, k * 2.0), 4.0 * near, [26.0, 15.0, 15.0][k] * near * SIZE, Color(row, 0, 0, 1.2))
		else:
			_souls(front, f)
		return
	if _it["step"] != "blow": return
	var u := _done()
	var hit: Vector2 = _it["hit"]
	var power := _out()
	var m := _might() / SIZE
	if u < 0.3 and not _it["direct"] and _it["kind"] == "ali":
		for k in 3:
			_stream(_fire, _wavy(front, hit + Vector2((k - 1) * 8.0, 0) * near, 6.0 * near, 1.3, 1.0, 22, k * 2.0), 4.0 * near, [22.0, 13.0, 13.0][k] * near * SIZE, Color(row, 0, 0, 1.2 * (1.0 - smoothstep(0.1, 0.3, u))))
	var rise := smoothstep(0.0, 0.12, u)
	var low := smoothstep(0.55, 0.8, u)
	# Solo en la casilla del rival: la columna toma el ancho de su carta y las lenguas no salen de ella.
	var wide := _zone_wide()
	var base := hit + Vector2(0, 30) * near * m
	_patch(_fire, base, Vector2(wide * 1.1, wide * 1.75) * rise * (1.0 - 0.55 * low), Color(row, 1, 0, power))
	for k in 2:
		var lick := 0.75 + 0.25 * sin(_time * (7.0 + k) + k * 1.7)
		_patch(_fire, base + Vector2((k * 2 - 1) * wide * 0.3, 4.0 * near), Vector2(wide * 0.5, wide * 1.1) * rise * lick * (1.0 - low), Color(row, 1, 0, 0.85 * power))


## Ancho en pantalla de la casilla golpeada: el de la carta rota o, si no la hay, uno de casilla.
func _zone_wide() -> float:
	if _it.has("rest"):
		var quad: PackedVector2Array = _it["rest"]
		return maxf(quad[0].distance_to(quad[1]), quad[0].distance_to(quad[3]))
	return 62.0 * float(_it["near"]) * _might() / SIZE

func _draw_water() -> void:
	if not _element() or _it["kind"] != "mar": return
	var near: float = _it["near"]
	var front := _attacker_front()
	if _it["step"] == "lunge":
		var f: float = _it["f"]
		var swirl := PackedVector2Array()
		var coil := smoothstep(0.0, 0.3, f) * (1.0 - smoothstep(0.45, 0.65, f))
		var home := _spot(_it["at"])
		for k in 40:
			var a := k / 39.0 * 7.5 + _time * 4.0
			swirl.append(home + Vector2(cos(a) * (46.0 - 2.0 * k / 39.0 * 7.5), sin(a) * 13.0 - k / 39.0 * 34.0) * near * SIZE * 0.7)
		_stream(_water, swirl, 5.0 * near, 9.0 * near, Color(0, 0, 0, coil))
		var head := ease(smoothstep(0.3, 1.0, f), 0.7)
		_stream(_water, _wavy(front, _it["prey"], 8.0 * near, 1.2, head, 26), 9.0 * near, 26.0 * near * SIZE, Color(0, 0, 0, smoothstep(0.3, 0.4, f)))
		return
	if _it["step"] != "blow": return
	var u := _done()
	var hit: Vector2 = _it["hit"]
	var m := _might() / SIZE
	if u < 0.35 and not _it["direct"]:
		_stream(_water, _wavy(front, hit, 6.0 * near, 1.2, 1.0, 26), 8.0 * near, 22.0 * near * SIZE, Color(0, 0, 0, 1.0 - smoothstep(0.15, 0.35, u)))
	# Salpicadura natural (Pen 190): pocas lenguas desiguales hacia donde iba el chorro; solo se ve
	# el tramo que vuela y la punta acaba en gotas (las gotas, en la capa de brillo).
	for k in SPLASH.size():
		var tip := _splash_at(k, u, 0.0)
		var shown := 1.0 - smoothstep(0.35, 0.6, tip[1])
		if shown <= 0.0 or tip[1] <= 0.0: continue
		var line := PackedVector2Array()
		for i in 12: line.append(_splash_at(k, u, 0.22 * i / 11.0)[0])
		_stream(_water, line, float(SPLASH[k][3]) * near * m * shown, 1.5, Color(0, 0, 0, shown))
	# Charco que queda.
	var pool := smoothstep(0.3, 0.55, u) * _out() * (0.0 if _it["direct"] else 1.0)
	_patch(_water, hit + Vector2(0, 14) * near * m, Vector2(170, 52) * near * m, Color(0, 1, 0, 0.8 * pool), true)


# --- antes del choque --------------------------------------------------------------------------

## Sitio del alma `k` hace `back` (0-1 de vuelta); la primera sale volando hacia el rival.
func _soul_at(k: int, f: float, back: float) -> Vector2:
	var home := _spot(_it["at"])
	var near: float = _it["near"]
	var go := ease(smoothstep(0.35, 1.0, f), 1.4) if k == 0 else 0.0
	var a := _time * 3.0 + k * TAU / 3.0 - back * (1.0 - go)
	var point := home + Vector2(cos(a) * 60.0, sin(a) * 28.0 - 24.0) * near
	return point.lerp(_it["prey"], maxf(go - back * 0.35, 0.0)) if go > 0.0 else point


func _soul_shown(k: int, f: float) -> float:
	return smoothstep(0.0, 0.2, f) * (1.0 if k == 0 else 1.0 - smoothstep(0.4, 0.6, f))


## Almas de fuego: bolas con una estela larga; la que vuela es un cometa.
func _souls(_front: Vector2, f: float) -> void:
	var near: float = _it["near"]
	for k in 3:
		var flying := k == 0 and f > 0.35
		var trail := PackedVector2Array()
		for i in 14: trail.append(_soul_at(k, f, i * (0.075 if not flying else 0.05)))
		var shown := _soul_shown(k, f)
		var head := (40.0 if flying else 26.0) * near
		_stream(_fire, trail, head, 3.0 * near, Color(0.5 / RAMPS.size(), 0, 0, 1.5 * shown))
		_patch(_fire, trail[0] + Vector2(0, head * 0.7), Vector2(head * 1.5, head * 2.0), Color(0.5 / RAMPS.size(), 1, 0, shown), false)


func _lunge_face() -> void:
	var f: float = _it["f"]
	var near: float = _it["near"]
	var prey: Vector2 = _it["prey"]
	match str(_it["kind"]):
		"cht":
			# La nube se forma sobre el rival.
			var grow := smoothstep(0.0, 0.8, f)
			_storm(prey, near, grow)
		"raf":
			_wings(f, near)
		"apl": _dust(_attacker_front(), Vector2(46, 26), f, 12, 32, Color(DIRT, 0.5))


func _lunge_shine() -> void:
	var f: float = _it["f"]
	var near: float = _it["near"]
	var prey: Vector2 = _it["prey"]
	var front := _attacker_front()
	match str(_it["kind"]):
		"ali", "chf": _cinders(front, 30.0 * near, 70.0 * near, 18, smoothstep(0.0, 0.3, f), _ember_tone())
		"cht":
			# Chispas sobre la carta y destellos dentro de la nube.
			var home := _spot(_it["at"])
			var flick := int(_time * 14.0)
			for i in 4:
				_rng.seed = flick * 7 + i
				var a := _rng.randf() * TAU
				var spot := home + Vector2(cos(a) * 40.0, sin(a) * 50.0 - 30.0) * near
				_bolt(spot, spot + Vector2(_rng.randf_range(-18, 18), _rng.randf_range(-18, 18)) * near, flick * 3 + i, 1.0, 0.8 * smoothstep(0.0, 0.2, f), 0)
			if f > 0.5:
				for i in 3:
					var x := (i - 1) * 50.0 * near
					_bolt(_cloud_at(prey, near) + Vector2(x, 10.0 * near), _cloud_at(prey, near) + Vector2(x + 10.0 * near, 40.0 * near), flick * 5 + i, 1.0, 0.6 * smoothstep(0.5, 0.9, f), 1)
		"mar":
			var head := ease(smoothstep(0.3, 1.0, f), 0.7)
			_spray(front.lerp(prey, head), 40.0 * near, 18, smoothstep(0.3, 0.5, f), Vector2(0, -1))
		"raf":
			if f > 0.55:
				var t := ease(smoothstep(0.55, 1.0, f), 0.8)
				_crescent(front.lerp(prey, t), 60.0 * near, -PI / 2, 6.0 * near, smoothstep(0.55, 0.65, f))


# --- golpe -------------------------------------------------------------------------------------

func _blow_face() -> void:
	var u := _done()
	var near: float = _it["near"]
	var m := _might() / SIZE
	var hit: Vector2 = _it["hit"]
	var quad: PackedVector2Array = _it["rest"] if _it.has("rest") else PackedVector2Array()
	match str(_it["kind"]):
		"ali", "chf":
			if quad.size() == 4: _draw_burning(quad, smoothstep(0.1, 0.75, u), near)
		"cht":
			_storm(hit, near * m, _out())
			if quad.size() == 4:
				if u < 0.3: _draw_whole(quad, Color(0.75, 0.85, 1.0))
				else: _draw_shards(quad, smoothstep(0.3, 0.9, u), near, Color(0.6, 0.75, 1.0), 40.0, 1.6)
		"mar":
			if quad.size() == 4:
				if u < 0.22: _draw_whole(quad, Color(0.8, 0.9, 1.0))
				else:
					# Trozos empapados que caen al charco.
					var fall := smoothstep(0.22, 0.85, u)
					_rng.seed = _it["seed"]
					for cell: Array in _cells(3, 3):
						var hub: Vector2 = (cell[0] + cell[2]) / 2.0
						var away := (_on_card(quad, hub) - _middle(quad)) * 0.4 * fall
						_cell(quad, cell[0], cell[2], _it["front"], away + Vector2(_rng.randf_range(-8, 8), 34.0 * fall * fall) * near, _rng.randf_range(-0.8, 0.8) * fall,
							Color(Color.WHITE.lerp(Color(0.45, 0.65, 0.95), fall), 1.0 - smoothstep(0.6, 0.95, u)))
			_foam(hit, near * m, (1.0 - smoothstep(0.4, 0.8, u)) * smoothstep(0.0, 0.1, u))
		"esp":
			if quad.size() == 4:
				if u < 0.38: _draw_whole(quad, Color.WHITE.lerp(Color(0.75, 1.0, 0.7), smoothstep(0.1, 0.38, u)), Vector2(sin(_time * 50.0), 0) * smoothstep(0.15, 0.3, u) * 1.5)
				else: _draw_shards(quad, smoothstep(0.38, 0.95, u), near, Color(0.55, 0.75, 0.45), 60.0, 1.2)
		"raf":
			if quad.size() == 4:
				if u < 0.25: _draw_whole(quad)
				else:
					var fly := smoothstep(0.25, 0.95, u)
					var strips := [[Vector2(0, 0), Vector2(1, 0.25)], [Vector2(0, 0.25), Vector2(1, 0.5)], [Vector2(0, 0.5), Vector2(1, 0.75)], [Vector2(0, 0.75), Vector2(1, 1)]]
					for i in 4:
						var a := _time * 2.0 + i * 1.6
						var push := Vector2(cos(a) * 50.0 * fly, -90.0 * fly * (1.0 - i * 0.15) + sin(a) * 14.0 * fly) * near
						_cell(quad, strips[i][0], strips[i][1], _it["front"], push, sin(a) * 1.2 * fly, Color(1, 1, 1, 1.0 - smoothstep(0.6, 1.0, u)))
		"apl":
			var at := _impact()
			_hot_cracks(at, near * m, 1.0 - smoothstep(0.5, 1.0, u), false)
			if quad.size() == 4:
				var kick := sin(clampf(u / 0.22, 0.0, 1.0) * PI) * 8.0 * near
				if u < 0.25: _draw_whole(quad, Color.WHITE.lerp(Color(0.7, 0.7, 0.72), smoothstep(0.08, 0.25, u)), Vector2(0, -kick))
				else: _draw_shards(quad, smoothstep(0.25, 0.9, u), near, Color(0.55, 0.55, 0.58), 110.0, 0.9)
			_rocks(at, near * m, smoothstep(0.0, 0.7, u))
			_dust(at, Vector2(130, 46) * near * m, u / 0.9, 22, 34.0 * near * m, Color(DIRT, 0.55))


func _blow_shine() -> void:
	var u := _done()
	var near: float = _it["near"]
	var m := _might() / SIZE
	var hit: Vector2 = _it["hit"]
	var quad: PackedVector2Array = _it["rest"] if _it.has("rest") else PackedVector2Array()
	match str(_it["kind"]):
		"ali", "chf":
			if quad.size() == 4: _draw_burning(quad, smoothstep(0.1, 0.75, u), near)
			_cinders(hit, _zone_wide() * 0.5, 100.0 * near * m, 30, smoothstep(0.0, 0.1, u) * _out(), _ember_tone())
		"cht":
			var strike := 1.0 - smoothstep(0.1, 0.35, u)
			var cloud := _cloud_at(hit, near * m)
			var flick := int(_time * 20.0)
			_bolt(cloud + Vector2(14, 16) * near, hit + Vector2(0, -8) * near, flick, 3.0 * near * m, strike, 5)
			if quad.size() == 4 and u > 0.08 and u < 0.34:
				var middle := _middle(quad)
				for i in 3: _bolt(middle, middle + Vector2.from_angle(i * 2.1 + 0.4) * 40.0 * near, flick * 3 + i, 1.2, 1.0 - smoothstep(0.25, 0.34, u), 1)
			_motes_at(hit, 70.0 * near * m, 100.0, 24, smoothstep(0.1, 0.3, u) * _out())
		"mar":
			_spray(hit, 90.0 * near * m, 40, (1.0 - smoothstep(0.2, 0.5, u)) * smoothstep(0.0, 0.08, u), Vector2(0, -1))
			_splash_drops(u)
			var ring := smoothstep(0.35, 1.0, u)
			for k in 2:
				var r := fposmod(ring + k * 0.5, 1.0)
				var points := PackedVector2Array()
				for i in 41: points.append(hit + Vector2(cos(i * TAU / 40.0), sin(i * TAU / 40.0) * 0.3) * (30.0 + 60.0 * r) * near * m + Vector2(0, 14) * near * m)
				_shine.draw_polyline(points, Color(FOAM, 0.35 * (1.0 - r) * smoothstep(0.35, 0.5, u) * _out()), 1.4, true)
		"esp":
			pass
		"raf":
			for i in 3:
				var t := smoothstep(0.03 * i, 0.03 * i + 0.12, u)
				_crescent(hit + Vector2(-50 + 50 * i, -20 + 25 * i) * near * m * 0.6, 50.0 * near * m, -PI / 2 + 0.6 * (i - 1) + t * 1.5, 5.0 * near, sin(t * PI))
			var spin := _out() * smoothstep(0.05, 0.2, u)
			for k in 4:
				var points := PackedVector2Array()
				var r := (40.0 + 18.0 * k) * near * m
				var start := _time * (5.0 - k * 0.6) + k
				for i in 22: points.append(hit + Vector2(cos(start + i * 0.13) * r, sin(start + i * 0.13) * r * 0.26 - (k * 26.0 - 20.0) * near * m))
				_shine.draw_polyline(points, Color(WIND, 0.3 * spin), 6.0, true)
				_shine.draw_polyline(points, Color(0.9, 1.0, 0.95, 0.8 * spin), 1.6, true)
		"apl":
			var at := _impact()
			_hot_cracks(at, near * m, 1.0 - smoothstep(0.25, 0.75, u), true)
			var ring := smoothstep(0.0, 0.35, u)
			var points := PackedVector2Array()
			for i in 41: points.append(at + Vector2(cos(i * TAU / 40.0), sin(i * TAU / 40.0) * 0.32) * 130.0 * near * m * ring)
			_shine.draw_polyline(points, Color(1.0, 0.85, 0.6, 0.5 * (1.0 - ring)), 3.0, true)
			_sparks_from(at, Vector2(0, -1), u / 0.5, 10, 70.0 * near * m)


# --- piezas de cada familia --------------------------------------------------------------------

func _ember_tone() -> Color:
	return EMBER if _it["kind"] == "chf" else Color(_it["tone"]).lightened(0.25)


func _cloud_at(prey: Vector2, near: float) -> Vector2:
	return Vector2(prey.x, maxf(prey.y - 120.0 * near, 30.0))


## Nube de tormenta: bolas de humo oscuro.
func _storm(prey: Vector2, near: float, power: float) -> void:
	if power <= 0.0: return
	var at := _cloud_at(prey, near)
	_rng.seed = int(_it["seed"]) + 2
	for i in 14:
		var spot := at + Vector2(_rng.randf_range(-1.0, 1.0) * 110.0, _rng.randf_range(-1.0, 1.0) * 22.0) * near * (0.6 + 0.4 * power)
		var size := _rng.randf_range(50, 80) * near * power
		_puff(spot + Vector2(4.0 * sin(_time + i), 0), size, _time * 0.3 + i, 0.9 * power, STORM)
		_puff(spot + Vector2(4.0 * sin(_time + i), -size * 0.18), size * 0.7, -_time * 0.2 + i, 0.55 * power, Color(0.42, 0.44, 0.55))


func _spray(at: Vector2, reach: float, count: int, power: float, up: Vector2) -> void:
	if power <= 0.0: return
	_rng.seed = int(_it["seed"]) + 8
	for i in count:
		var way := up.rotated(_rng.randf_range(-1.5, 1.5))
		var life := fposmod(_rng.randf() + _time * _rng.randf_range(1.2, 2.0), 1.0)
		var spot := at + way * reach * life + Vector2(0, 40.0 * life * life)
		_shine.draw_line(spot, spot - way * 8.0, Color(FOAM, power * (1.0 - life)), 1.2, true)


func _foam(at: Vector2, near: float, power: float) -> void:
	if power <= 0.0: return
	_rng.seed = int(_it["seed"]) + 9
	for i in 8:
		_puff(at + Vector2(_rng.randf_range(-60, 60), _rng.randf_range(-14, 18)) * near, _rng.randf_range(30, 50) * near, i + _time * 0.5, 0.5 * power, FOAM)


## Tubo de enredadera o rama con volumen; `bright` oscurece lo que va detras.
func _vine(canvas: CanvasItem, line: PackedVector2Array, w0: float, w1: float, alpha: float, bright := 1.0) -> void:
	_stream(canvas, line, w0, w1, Color(0, 0, bright, alpha))


## Cono con volumen: pinchos y espinas.
func _cone(canvas: CanvasItem, base: Vector2, tall: float, lean: float, wide: float, alpha: float) -> void:
	if tall <= 1.0 or alpha <= 0.0: return
	var tip := base + Vector2(sin(lean), -cos(lean)) * tall
	var bend := (tip - base).orthogonal() * 0.07 * (1.0 if lean >= 0.0 else -1.0)
	_vine(canvas, _smooth(PackedVector2Array([base, base.lerp(tip, 0.45) + bend, tip])), wide, wide * 0.04, alpha)


## Pincho que sale del suelo (solo en la pasada de materia).
func _spike(base: Vector2, tall: float, lean: float, wide: float, alpha: float) -> void:
	if _pass == "matter": _cone(_matter, base, tall, lean, wide * 0.95, alpha)


## Enredadera en espiral alrededor de la carta; `front` dibuja la mitad delantera, con espinas.
func _coil(at: Vector2, near: float, grow: float, alpha: float, front: bool) -> void:
	if grow <= 0.0 or alpha <= 0.0: return
	var segments := []
	var current := PackedVector2Array()
	for k in 80:
		var t := grow * k / 79.0
		var a := t * 2.4 * TAU
		var point := at + Vector2(cos(a) * 44.0, 52.0 - 104.0 * t + sin(a) * 12.0) * near
		if (sin(a) > 0.0) == front: current.append(point)
		else:
			if current.size() > 1: segments.append(current)
			current = PackedVector2Array()
	if current.size() > 1: segments.append(current)
	for line: PackedVector2Array in segments:
		if not front:
			_vine(_matter_back, line, 4.5 * near, 4.5 * near, alpha, 0.55)
			continue
		_vine(_matter, line, 5.0 * near, 5.0 * near, alpha)
		for i in range(2, line.size() - 1, 4):
			var way := (line[i + 1] - line[i - 1]).normalized()
			_cone(_matter, line[i], 9.0 * near, way.angle() + (PI if i % 8 < 4 else 0.0), 2.4 * near, alpha)


## Pasada de materia: enredaderas, raices y pinchos.
func _draw_matter() -> void:
	if _it.is_empty(): return
	_pass = "matter"
	for glow: Array in _glows:
		if glow[0] == "slash": _slash_body(glow[1], true)
	var kind := str(_it["kind"])
	var step := str(_it["step"])
	var near: float = _it.get("near", 1.0)
	match [kind, step]:
		["dem", "lunge"]: _draw_river(float(_it["f"]))
		["gar", "blow"]: _claw_rips()
		["raf", "lunge"]:
			var f: float = _it["f"]
			if f > 0.5:
				_rng.seed = int(_it["seed"]) + 4
				for i in 5:
					var t := smoothstep(0.5, 1.0, f)
					_feather(_attacker_front().lerp(_it["prey"], t) + Vector2(_rng.randf_range(-40, 40), _rng.randf_range(-10, 20)) * near, 20.0 * near, -PI / 2 + _rng.randf_range(-0.5, 0.5) + _time * 2.0, 1.0 - smoothstep(0.85, 1.0, f))
		["raf", "blow"]:
			var u := _done()
			var m := _might() / SIZE
			_rng.seed = int(_it["seed"]) + 6
			for i in 10:
				var a := _time * 2.5 + i * TAU / 10.0
				var lift := smoothstep(0.1, 1.0, u) * _rng.randf_range(40, 120)
				_feather(Vector2(_it["hit"]) + Vector2(cos(a) * _rng.randf_range(50, 110), sin(a) * 34.0 - lift) * near * m, 22.0 * near, a + 1.6, _out() * smoothstep(0.05, 0.2, u))
	if kind != "esp": return
	if step == "lunge":
		var f: float = _it["f"]
		var prey: Vector2 = _it["prey"]
		var root := _crack(_attacker_front(), prey + Vector2(0, 30) * near, int(_it["seed"]) + 1, 10.0 * near)
		_vine(_matter, _stretch(_smooth(root), f), 2.5 * near, 4.0 * near, 1.0)
		if f > 0.6:
			for i in 4:
				var x: float = [-46.0, 46.0, -24.0, 26.0][i] * near
				_spike(prey + Vector2(x, 44.0 * near), [42.0, 46.0, 30.0, 34.0][i] * near * smoothstep(0.6, 1.0, f), signf(x) * 0.25, 5.0 * near, 1.0)
		return
	if step != "blow": return
	var u := _done()
	var m := _might() / SIZE
	var hit: Vector2 = _it["hit"]
	if not _it["direct"]: _coil(hit, near * m, ease(smoothstep(0.0, 0.25, u), 0.5), _out(), true)
	for i in (0 if _it["direct"] else 4):
		var x: float = [-46.0, 46.0, -24.0, 26.0][i] * near * m
		_spike(hit + Vector2(x, 44.0 * near * m), [42.0, 46.0, 30.0, 34.0][i] * near * m * (1.0 - smoothstep(0.6, 0.9, u)), signf(x) * 0.25, 5.0 * near, _out())
	if _glassy():
		_glass_vines(u)
		_leaf_burst(hit, 1.6, smoothstep(0.25, 1.0, u))
	else: _leaf_burst(hit, near * m, smoothstep(0.3, 1.0, u))
	# Zarcillos que trepan por la carta antes de romperla.
	if _it.has("rest") and u > 0.15 and u < 0.45:
		var middle := _middle(_it["rest"])
		for k in 7:
			var line := _smooth(_crack(middle, middle + Vector2.from_angle(k * TAU / 7.0) * 40.0 * near, int(_it["seed"]) + k, 5.0 * near))
			_vine(_matter, _stretch(line, smoothstep(0.15, 0.3, u)), 1.8 * near, 0.5 * near, 1.0 - smoothstep(0.38, 0.45, u))


## Pasada de espiritu: las manos y los jirones de los zombis.
func _draw_ether() -> void:
	if _it.is_empty():
		_glows.clear()
		return
	_pass = "ether"
	for glow: Array in _glows:
		match glow[0]:
			"slash": _slash_body(glow[1], false)
			"crescent": _crescent_body(glow[1])
	if _it["kind"] == "gar" and _it["step"] == "blow": _claw_rips()
	if _it["kind"] != "zom": return
	var near: float = _it["near"]
	if _it["step"] == "blow":
		_draw_grave()
		_draw_wisps(_fissure_at(), near * _might(), 1.0 - smoothstep(0.75, 1.0, _done()), 14)
	elif _it["step"] == "lunge":
		_draw_rift(_fissure_at(), near, smoothstep(0.2, 1.0, float(_it["f"])))
		_draw_wisps(_fissure_at(), near, float(_it["f"]) * 0.6, 7)


## Grieta de la tumba: el hueco oscuro, con el fondo que se ve a traves y los labios que brillan.
func _draw_rift(at: Vector2, near: float, open: float) -> void:
	if open <= 0.01: return
	if _pass == "light":
		super(at, near, open)
		return
	near *= SIZE
	var wide := 52.0 * near
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	_rng.seed = int(_it["seed"]) + 7
	for k in 17:
		var t := lerpf(-1.0, 1.0, k / 16.0)
		var jag := _rng.randf_range(-1.5, 1.5) * near
		top.append(at + Vector2(wide * t, -6.0 * near * open * (1.0 - t * t) + jag))
		low.append(at + Vector2(wide * t, 4.5 * near * open * (1.0 - t * t) + jag))
	if _pass == "face":
		# Hueco: del borde negro al verde del fondo.
		var colors := PackedColorArray()
		var shape := PackedVector2Array()
		for k in 17:
			shape.append(top[k])
			colors.append(Color(0.0, 0.02, 0.015, open))
		for k in range(16, -1, -1):
			shape.append(low[k])
			colors.append(Color(0.05, 0.22, 0.15, open))
		if not Geometry2D.triangulate_polygon(shape).is_empty(): _face.draw_polygon(shape, colors)
	elif _pass == "ether":
		var mid := PackedVector2Array()
		for k in 17: mid.append(top[k].lerp(low[k], 0.6))
		_stream(_ether, _smooth(mid), 1.5 * near * open, 1.5 * near * open, Color(SPIRIT, 0.9 * open))
		_stream(_ether, _smooth(top), 1.2, 1.2, Color(SPIRIT, 0.8 * open))


## Linea suavizada (Chaikin), para que dedos y jirones no se vean a trozos.
static func _smooth(line: PackedVector2Array, rounds := 2) -> PackedVector2Array:
	for r in rounds:
		var out := PackedVector2Array([line[0]])
		for k in line.size() - 1:
			out.append(line[k].lerp(line[k + 1], 0.25))
			out.append(line[k].lerp(line[k + 1], 0.75))
		out.append(line[-1])
		line = out
	return line


func _draw_matter_back() -> void:
	if not _element() or _it["kind"] != "esp" or _it["step"] != "blow" or _it["direct"]: return
	_pass = "matter_back"
	var u := _done()
	_coil(_it["hit"], float(_it["near"]) * _might() / SIZE, ease(smoothstep(0.0, 0.25, u), 0.5), _out(), false)


## Enredaderas que crecen por los radios del cristal roto.
func _glass_vines(u: float) -> void:
	var spokes := _spokes()
	var grow := ease(smoothstep(0.0, 0.35, u), 0.5)
	var alpha := _out()
	for i in range(0, spokes.size(), 3):
		var line := _stretch(spokes[i], grow * 0.85)
		if line.size() < 2: continue
		_vine(_matter, line, 4.5, 2.5, alpha)
		for k in range(1, line.size()):
			var way := (line[k] - line[k - 1]).normalized()
			_cone(_matter, line[k - 1].lerp(line[k], 0.5), 11.0, way.angle() + (PI if k % 2 == 0 else 0.0), 2.6, alpha)


## Mano de espiritu que emite luz: antebrazo, palma, dedos curvos y pulgar, con un halo detras.
func _draw_spirit_hand(floor: Vector2, lean: float, s: float, rise: float, grip: float, alpha: float) -> void:
	if alpha <= 0.0 or rise <= 0.0: return
	var wrist := floor + Vector2(sin(lean), -cos(lean)) * s * 1.1 * rise
	if floor.y < wrist.y: return
	var turn := func(v: Vector2) -> Vector2: return wrist + v.rotated(lean)
	if _pass == "light":
		# Halo suave detras de la mano.
		_blob(_light, floor.lerp(wrist, 0.5), Vector2(0.9, 1.6) * s, Color(SPIRIT, 0.35 * alpha))
		_blob(_light, turn.call(Vector2(0, -0.6) * s), Vector2(1.8, 1.8) * s, Color(SPIRIT, 0.4 * alpha))
		return
	if _pass != "ether": return
	var data := Color(SPIRIT, alpha)
	_stream(_ether, _smooth(PackedVector2Array([floor + Vector2(0, 6), floor.lerp(wrist, 0.5), wrist])), s * 0.26, s * 0.17, data)
	_stream(_ether, _smooth(PackedVector2Array([turn.call(Vector2(0, 0.06) * s), turn.call(Vector2(0, -0.25) * s), turn.call(Vector2(0, -0.5) * s)])), s * 0.18, s * 0.37, data)
	for i in 4:
		var dx: float = [-0.28, -0.095, 0.095, 0.28][i]
		var long: float = [0.8, 0.95, 0.92, 0.74][i] * s
		var at := Vector2(dx * s, -0.42 * s)
		var a := dx * 0.6
		var finger := PackedVector2Array([turn.call(at)])
		for k in 3:
			if k > 0: a += -signf(dx) * grip * 0.62
			at += Vector2(sin(a), -cos(a)) * long * [0.42, 0.32, 0.26][k]
			finger.append(turn.call(at))
		_stream(_ether, _smooth(finger), s * 0.09, s * 0.035, data)
	_stream(_ether, _smooth(PackedVector2Array([turn.call(Vector2(-0.24, -0.14) * s), turn.call(Vector2(-0.58, -0.4) * s), turn.call(Vector2(-0.66 + 0.32 * grip, -0.68 + 0.1 * grip) * s)])), s * 0.1, s * 0.04, data)


## Jirones de espiritu que suben de la grieta (solo en la pasada de materia).
func _draw_wisps(at: Vector2, near: float, power: float, count: int) -> void:
	if _pass != "ether" or power <= 0.0: return
	_rng.seed = int(_it["seed"]) + 11
	for i in count:
		var x := _rng.randf_range(-48.0, 48.0) * near
		var life := fposmod(_rng.randf() + _time * _rng.randf_range(0.5, 0.9), 1.0)
		var tall := _rng.randf_range(40.0, 90.0) * near
		var line := PackedVector2Array()
		for k in 10:
			var t := life * k / 9.0
			line.append(at + Vector2(x + 7.0 * near * sin(t * 6.0 + i + _time * 2.0), -tall * t))
		line.reverse()
		_stream(_ether, line, 0.6, 7.0 * near, Color(SPIRIT, power * sin(life * PI)))


## Hojas que vuelan, con nervios (pasada de materia).
func _leaf_burst(at: Vector2, near: float, t: float) -> void:
	if _pass != "matter" or t <= 0.0 or t >= 1.0: return
	_rng.seed = int(_it["seed"]) + 10
	var shape := PackedFloat32Array()
	for k in 8: shape.append(pow(sin(k / 7.0 * PI), 0.8))
	for i in 14:
		var way := Vector2.from_angle(_rng.randf() * TAU)
		var spot := at + way * _rng.randf_range(30, 110) * near * ease(t, 0.5) + Vector2(0, 30.0 * t * t * near)
		var turn := _rng.randf() * TAU + t * 6.0
		var long := _rng.randf_range(12, 18) * near
		var dir := Vector2.from_angle(turn)
		var path := PackedVector2Array()
		for k in 8: path.append(spot + dir * long * (k / 7.0 - 0.5) + dir.orthogonal() * long * 0.12 * sin(k / 7.0 * PI))
		_stream(_matter, path, long * 0.24, long * 0.24, Color(_rng.randf() * 0.7, 0.75, 1, 1.0 - t), shape)


## Alas de viento: borde que sube desde el hombro y plumas largas que cuelgan hacia fuera.
func _wings(f: float, near: float) -> void:
	var home := _spot(_it["at"])
	var open := smoothstep(0.0, 0.35, f) * (1.0 - 1.25 * smoothstep(0.4, 0.6, f))
	var alpha := smoothstep(0.0, 0.2, f) * (1.0 - smoothstep(0.75, 0.95, f))
	if alpha <= 0.0: return
	var s := 110.0 * near * SIZE * 0.6
	for side: float in [-1.0, 1.0]:
		var root := home + Vector2(side * 20.0, -40.0) * near
		var edge := func(t: float) -> Vector2: return root + Vector2(side * s * 0.9 * t, -s * open * (t - 0.45 * t * t))
		for k in range(10, -1, -1):
			var t := 0.08 + 0.92 * k / 10.0
			var p: Vector2 = edge.call(t)
			var a := PI / 2 - side * (0.15 + 0.75 * t) if open >= 0.0 else PI / 2 - side * (0.9 + 0.5 * t)
			var tip := p + Vector2.from_angle(a) * s * (0.3 + 0.55 * pow(t, 1.2))
			var side_way := (tip - p).orthogonal().normalized() * (2.5 + 2.0 * t) * near
			if _pass == "light": _blend(_light, [p + side_way, tip, p - side_way], [Color(WIND, 0.5 * alpha), Color(WIND, 0.0), Color(WIND, 0.5 * alpha)])
			else: _face.draw_line(p, tip, Color(0.85, 1.0, 0.95, 0.35 * alpha), 2.0 * near, true)
		if _pass == "light": continue
		var rim := PackedVector2Array()
		for k in 21: rim.append(edge.call(k / 20.0))
		_face.draw_polyline(rim, Color(0.9, 1.0, 0.97, 0.8 * alpha), 2.6 * near, true)


## Donde cae la carta que aplasta: delante del rival.
func _impact() -> Vector2:
	if _it.has("impact"): return _it["impact"]
	if _it.get("direct", false): return _it["hit"]
	var at := Vector2(_it["hit"]) + Vector2(0, 60.0 * float(_it["near"]))
	if attack != null and attack._mode != "":
		var quad: PackedVector2Array = attack._quad(attack._pose)
		if quad.size() == 4: at = _middle(quad)
	_it["impact"] = at
	return at


## Grietas con brillo de magma: en la cara el surco, en el brillo la luz.
func _hot_cracks(at: Vector2, near: float, heat: float, glow: bool) -> void:
	if heat <= 0.0: return
	var lines := []
	for k in 7:
		var a := k * TAU / 7.0 + 0.2
		lines.append(_crack(at, at + Vector2(cos(a) * 90.0, sin(a) * 34.0) * near, int(_it["seed"]) + k, 6.0 * near))
	if _it.has("rest"):
		for k in 2: lines.append(_crack(at, Vector2(_it["hit"]) + Vector2((k - 0.5) * 30.0, -10.0) * near, int(_it["seed"]) + 20 + k, 7.0 * near))
	for line: PackedVector2Array in lines:
		if glow:
			_shine.draw_polyline(line, Color(MAGMA, 0.22 * heat), 3.5 * near, true)
			_shine.draw_polyline(line, Color(1.0, 0.62, 0.25, 0.85 * heat), 1.0 * near, true)
		else: _face.draw_polyline(line, Color(0.06, 0.04, 0.03, 0.9 * minf(heat * 3.0, 1.0)), 3.5 * near, true)


## Rocas con caras: cada cara se aclara u oscurece segun mire a la luz (arriba a la izquierda).
func _rocks(at: Vector2, near: float, t: float) -> void:
	if t <= 0.0 or t >= 1.0: return
	_rng.seed = int(_it["seed"]) + 12
	var sun := Vector2(-0.6, -0.8)
	for i in 14:
		var way := Vector2(_rng.randf_range(-1.0, 1.0), -_rng.randf_range(0.6, 1.4))
		var speed := _rng.randf_range(60, 130) * near
		var spot := at + Vector2(way.x * speed * t, way.y * speed * t + 180.0 * near * t * t)
		var size := _rng.randf_range(4, 9) * near
		var spin := _rng.randf() * TAU + t * _rng.randf_range(3, 7)
		var base := Color(0.45, 0.38, 0.3).lerp(Color(0.62, 0.55, 0.45), _rng.randf())
		var alpha := 1.0 - smoothstep(0.7, 1.0, t)
		var corners := PackedVector2Array()
		for k in 6: corners.append(spot + Vector2.from_angle(k * TAU / 6.0 + spin + _rng.randf() * 0.5) * size * _rng.randf_range(0.7, 1.15))
		var top := spot + Vector2.from_angle(spin * 0.7) * size * 0.2
		_face.draw_colored_polygon(corners, Color(0.08, 0.06, 0.05, 0.6 * alpha))
		for k in 6:
			var a := corners[k]
			var b := corners[(k + 1) % 6]
			var facing := ((a + b) / 2.0 - top).normalized().dot(sun)
			var tone := base * (0.55 + 0.6 * clampf(facing * 0.5 + 0.5, 0.0, 1.0))
			_face.draw_colored_polygon(PackedVector2Array([top, a, b]), Color(tone, alpha))
		_face.draw_line(top, corners[3], Color(base.lightened(0.4), 0.5 * alpha), 1.0, true)


# --- sobre el cristal (ataque directo) ---------------------------------------------------------

## Lo que se pinta en la cara sobre las grietas: surcos y rocas de Aplastar (las enredaderas van en
## la pasada de materia, _glass_vines).
func _glass_face() -> void:
	var u := _done()
	var spokes := _spokes()
	if spokes.is_empty(): return
	match str(_it["kind"]):
		"apl":
			for line: PackedVector2Array in spokes:
				_face.draw_polyline(_stretch(line, 0.6), Color(0.06, 0.03, 0.02, 0.8 * (1.0 - smoothstep(0.5, 0.9, u))), 4.0, true)
			_rocks(_it["hit"], 1.4, smoothstep(0.0, 0.7, u))


## Luz que corre por las grietas: magma, rayos o agua que gotea.
func _glass_shine() -> void:
	var u := _done()
	var spokes := _spokes()
	if spokes.is_empty(): return
	match str(_it["kind"]):
		"apl":
			var heat := 1.0 - smoothstep(0.3, 0.85, u)
			for line: PackedVector2Array in spokes:
				var part := _stretch(line, 0.6 * smoothstep(0.0, 0.15, u))
				if part.size() < 2: continue
				_shine.draw_polyline(part, Color(MAGMA, 0.3 * heat), 5.0, true)
				_shine.draw_polyline(part, Color(1.0, 0.75, 0.4, heat), 1.4, true)
		"cht":
			var flick := int(_time * 18.0)
			var power := 1.0 - smoothstep(0.15, 0.55, u)
			for k in 5:
				_rng.seed = flick * 11 + k
				var line: PackedVector2Array = spokes[_rng.randi() % spokes.size()]
				_bolt(line[0], line[mini(3, line.size() - 1)], flick * 7 + k, 1.4, power, 1)
		"mar":
			var run := smoothstep(0.05, 0.8, u)
			_rng.seed = int(_it["seed"]) + 31
			for i in 14:
				var line: PackedVector2Array = spokes[_rng.randi() % spokes.size()]
				var top := line[mini(1 + _rng.randi() % 2, line.size() - 1)]
				var drop := top + Vector2(_rng.randf_range(-3, 3), _rng.randf_range(40, 110) * run)
				var alpha := smoothstep(0.05, 0.2, u) * _out()
				_shine.draw_line(top, drop, Color(FOAM, 0.35 * alpha), 2.6, true)
				_shine.draw_circle(drop, 2.2, Color(FOAM, 0.8 * alpha))
		"zom", "dem", "som":
			var power := smoothstep(0.0, 0.1, u) * _out()
			for line: PackedVector2Array in spokes:
				_shine.draw_polyline(_stretch(line, 0.5), Color(_it["tone"], 0.45 * power), 3.0, true)


## Los tres zarpazos de Garra: desgarro en la materia y su brillo en la luz.
func _claw_rips() -> void:
	var go := _age()
	var hit: Vector2 = _it["hit"]
	var near: float = _it["near"] * _might()
	for i in 3: _draw_rip(hit + Vector2((i - 1) * 24.0, absf(i - 1) * 6.0) * near, near, smoothstep(0.04 * i - 0.01, 0.04 * i + 0.05, go), 1.0 - smoothstep(0.2, 0.42, go))


## Un zarpazo curvo que se abre de arriba abajo: hueco al rojo (materia) y su luz (espiritu).
func _draw_rip(at: Vector2, near: float, shown: float, left: float) -> void:
	if shown <= 0.02 or left <= 0.0 or _pass not in ["matter", "ether"]: return
	var way := CLAW * near
	var side := way.orthogonal().normalized()
	var path := PackedVector2Array()
	var shape := PackedFloat32Array()
	for k in 17:
		var f := shown * k / 16.0
		path.append(at - way * 0.5 + way * f + side * 10.0 * near * sin(f * PI))
		shape.append(maxf(sin(k / 16.0 * PI), 0.05))
	if _pass == "matter": _stream(_matter, path, 6.5 * near * (0.4 + 0.6 * left), 6.5 * near * (0.4 + 0.6 * left), Color(0, 0.25, 1, left), shape)
	else: _stream(_ether, path, 11.0 * near, 11.0 * near, Color(Color(1.0, 0.5, 0.15), 0.8 * left), shape)


## Rio de sombra: tinta que corre por la mesa (materia), con humo encima y el remolino al llegar.
func _draw_river(f: float) -> void:
	var from := _spot(_it["at"])
	var to: Vector2 = _it["prey"]
	var near: float = _it["near"] * SIZE
	var head := ease(f, 0.6)
	if _pass == "matter":
		var path := PackedVector2Array()
		var shape := PackedFloat32Array()
		for k in 24:
			var t := head * k / 23.0
			path.append(from.lerp(to, t) + Vector2(10.0 * near * sin(t * 7.0 + _time * 3.0), 0))
			shape.append(sqrt(clampf((1.0 - k / 23.0) * 4.0, 0.08, 1.0)) * (0.25 + 0.75 * smoothstep(0.0, 0.3, k / 23.0)))
		_stream(_matter, path, 15.0 * near, 9.0 * near, Color(0, 1, 1, 1), shape)
		return
	if _pass != "face": return
	for k in 7:
		var t := head * k / 6.0
		_puff(from.lerp(to, t) + Vector2(10.0 * near * sin(t * 7.0 + _time * 3.0), -8.0 * near), 34.0 * near * (1.0 - 0.45 * t), _time * 1.5 + k, 0.35)
	if f > 0.6: _draw_vortex(to, 52.0 * near, smoothstep(0.6, 1.0, f) * 0.7)


## Tajo (Tajo y Reaper): lo pide el brillo y se pinta como hoja de acero con su halo.
func _draw_slash(prey: Vector2, near: float, shown: float, left: float, tones := SLASH_TONES, path := SLASH) -> void:
	if shown > 0.02 and left > 0.0: _glows.append(["slash", [prey, near, shown, left, tones, path]])


## `steel`: la hoja (materia); si no, el halo y el filo (luz).
func _slash_body(args: Array, steel: bool) -> void:
	var prey: Vector2 = args[0]
	var near: float = args[1]
	var shown: float = args[2]
	var left: float = args[3]
	var tones: Array = args[4]
	var way: Vector2 = args[5] * near
	var normal := way.orthogonal().normalized() * near
	var line := PackedVector2Array()
	var shape := PackedFloat32Array()
	for k in 33:
		var f := shown * k / 32.0
		line.append(prey + way * (f * 2.0 - 1.0) + normal * 9.0 * (sin(f * PI) - 1.0))
		shape.append(maxf(sin(f * PI) * (1.0 if shown >= 1.0 else smoothstep(0.0, 0.35, k / 32.0)), 0.03))
	var thick := 0.35 + 0.65 * left
	if steel:
		_stream(_matter, line, 6.5 * near * thick, 6.5 * near * thick, Color(1, 0.5, 1, left), shape)
		return
	var halo: Color = tones[0]
	_stream(_ether, line, 19.0 * near * thick, 19.0 * near * thick, Color(halo.r, halo.g, halo.b, 0.9 * left), shape)
	_stream(_ether, line, 1.8 * near, 1.8 * near, Color(1, 1, 1, left), shape)


## Chispas de un golpe: brasas con la cabeza encendida, su halo y una estela que se afina y cae.
func _sparks_from(at: Vector2, way: Vector2, t: float, count: int, reach: float) -> void:
	if t <= 0.0 or t >= 1.0 or _pass != "shine": return
	var tone: Color = Color(_it["tone"]).lightened(0.35)
	_rng.seed = _it["seed"]
	for i in count:
		var ray := way.rotated(_rng.randf_range(-1.3, 1.3)) * reach * _rng.randf_range(0.3, 1.1)
		var f := clampf(t * 1.4 - _rng.randf() * 0.4, 0.0, 1.0)
		var size := _rng.randf_range(1.4, 2.8)
		if f <= 0.0 or f >= 1.0: continue
		var life := 1.0 - f
		var spot := func(g: float) -> Vector2: return at + ray * g + Vector2(0, reach * 0.3 * g * g)
		var head: Vector2 = spot.call(f)
		var back: Vector2 = spot.call(maxf(f - 0.2, 0.0))
		var side := (head - back).orthogonal().normalized() * size
		_blend(_shine, [head + side, back, head - side], [Color(tone, 0.8 * life), Color(tone, 0.0), Color(tone, 0.8 * life)])
		_blob(_shine, head, Vector2(14, 14) * size, Color(tone, 0.6 * life))
		_shine.draw_circle(head, size * 0.7, Color(1.0, 0.97, 0.88, life))


## Punto de la lengua `k` de la salpicadura `back` (en tiempo) detras de su punta; [sitio, tiempo].
func _splash_at(k: int, u: float, back: float) -> Array:
	var near: float = float(_it["near"]) * _might() / SIZE
	var row: Array = SPLASH[k]
	var t := maxf(u * 0.95 * float(row[2]) - back, 0.0)
	var way := (Vector2(_it["hit"]) - _attacker_front()).normalized() if not _it["direct"] else Vector2(0, -1)
	if way == Vector2.ZERO: way = Vector2(0, -1)
	var speed := 230.0 * float(row[1]) * near * (0.6 if _it["direct"] else 1.0)
	return [Vector2(_it["hit"]) + way.rotated(float(row[0])) * speed * t + Vector2(0, 300.0 * near * t * t), t]


## Gotas en que se rompen las puntas: trazos finos estirados por la velocidad, con un punto de brillo.
func _splash_drops(u: float) -> void:
	var near: float = float(_it["near"]) * _might() / SIZE
	var floor := Vector2(_it["hit"]).y + 16.0 * near
	for k in SPLASH.size():
		_rng.seed = int(_it["seed"]) + 50 + k
		for i in 8:
			var lag := _rng.randf() * 0.12
			var push := Vector2(_rng.randf_range(-10, 10), _rng.randf_range(-6, 6)) * near
			var size := _rng.randf_range(0.8, 2.0) * near
			var now: Array = _splash_at(k, u, lag)
			var t: float = now[1]
			var alpha := smoothstep(0.25, 0.42, t) * (1.0 - smoothstep(0.85, 1.0, u))
			var spot: Vector2 = now[0] + push
			if alpha <= 0.0 or (t > 0.5 and spot.y > floor): continue
			var before: Vector2 = _splash_at(k, u, lag + 0.025)[0] + push
			_shine.draw_line(before, spot, Color(FOAM, 0.55 * alpha), size, true)
			_shine.draw_circle(spot, size * 0.55, Color(1, 1, 1, 0.9 * alpha))
