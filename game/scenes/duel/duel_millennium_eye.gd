extends ColorRect
## Ojo del milenio en el centro de la mesa (LauncherSettings.millennium_eye; no existe en el original;
## solo Yugi, con la barra de fases separada). La forma es la de fie_eye, de los recursos instalados:
## se lee aqui y nunca va en el repositorio. Vive en la piedra del campo, debajo de las cartas.
##
## Azul en calma; brilla si atacas, se pone rojo si ataca el rival o pierdes LP y turquesa con una
## magia o trampa. En "short" solo cambia la gema en las peleas, sin resplandor.

const Shape := preload("res://scenes/duel/duel_millennium_eye.gdshader")
const ModernField := preload("res://scenes/duel/duel_modern_field.gd")
const CENTER := Vector2(295, 300)  # dentro del campo de 570x600
const WIDTH := 41.0                # de punta a punta; da 22 de alto y entre las casillas hay 24: no las toca
const PAD := 30
const CALM := Color("2a56a2")
const BLUE := Color("3f8cff")
const RED := Color("ff3d2a")
const TEAL := Color("35e0b4")
const RISE := 9.0                  # rapidez al encenderse y al volver a la calma
const FALL := 2.6
const SPELL_TAGS := ["spell_tag", "star_tag", "family_tag", "fan_tag"]  # duel_spell_fx.gd
const FLASH := 0.7                 # lo que dura el golpe de LP
const ECHO := 1.4                  # el turquesa sigue: al activarse, los ojos de Yugi tapan el centro

static var _shape: ImageTexture
static var _native := Vector2.ZERO

var visual: Node2D
var attack: Node2D                 # duel_attack_fx.gd o null
var short := false

var _lp := [-1, -1]
var _hit := 0.0
var _echo := 0.0
var _hit_tone := RED
var _tone := CALM
var _power := 0.0


static func available() -> bool:
	return LauncherSettings.game != "kaiba" and LauncherSettings.millennium_eye != "original" and LauncherSettings.centered_phase_bar and LauncherSettings.phase_split


func _init() -> void:
	name = "MillenniumEye"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Lo pone en la piedra de `field` y quita el tallado de la mesa; null si no toca.
static func place(field: Node2D) -> ColorRect:
	var eye: ColorRect = new() if available() else null
	if eye != null and not eye.build():
		eye.free()
		eye = null
	ModernField.bare = eye != null
	if eye != null:
		eye.short = LauncherSettings.millennium_eye == "short"
		field.add_child(eye)
	return eye


## Falso si los recursos no traen la imagen.
func build() -> bool:
	if _shape == null:
		var texture: Texture2D = Assets.texture("yugi/duel/field/fie_eye.png")
		if texture == null: return false
		_shape = _measure(texture.get_image())
	var zoom := WIDTH / _native.x
	size = _shape.get_size() * zoom
	position = CENTER - size / 2.0
	material = ShaderMaterial.new()
	material.shader = Shape
	material.set_shader_parameter("shape", _shape)
	material.set_shader_parameter("size", _shape.get_size())
	material.set_shader_parameter("middle", Vector2(PAD, PAD) + _native * Vector2(0.5, 0.504))
	_paint()
	return true


## Distancias a partir de las lineas del dibujo: los parpados son las dos zonas cerradas de arriba y
## de abajo; el hueco, lo que queda entre ellas.
static func _measure(image: Image) -> ImageTexture:
	image = image.duplicate()
	if image.is_compressed(): image.decompress()
	image.convert(Image.FORMAT_RGBA8)
	_native = Vector2(image.get_size())
	var w := image.get_width() + PAD * 2
	var h := image.get_height() + PAD * 2
	var data := image.get_data()
	var line := PackedByteArray()
	line.resize(w * h)
	for y in image.get_height():
		for x in image.get_width():
			if data[(y * image.get_width() + x) * 4 + 3] > 90: line[(y + PAD) * w + x + PAD] = 1
	var lids := PackedByteArray()
	lids.resize(w * h)
	for seed_y: float in [0.11, 0.89]:
		var stack := PackedInt32Array([(PAD + int(_native.y * seed_y)) * w + w / 2])
		while not stack.is_empty():
			var i := stack[-1]
			stack.resize(stack.size() - 1)
			if lids[i] or line[i]: continue
			lids[i] = 1
			for step: int in [1, -1, w, -w]: stack.append(i + step)
	var inner := _distance(lids, w, h, 0)
	var outer := _distance(lids, w, h, 1)
	var out := PackedFloat32Array()
	out.resize(w * h * 2)
	for x in w:
		var top := -1
		var bottom := h
		for y in h:
			if lids[y * w + x] == 0: continue
			if y < h / 2: top = maxi(top, y)
			else: bottom = mini(bottom, y)
		for y in h:
			var i := y * w + x
			out[i * 2] = (inner[i] if lids[i] else -outer[i]) + 0.7
			# Sin parpado en esa columna, fuera del ojo.
			out[i * 2 + 1] = minf(y - top, bottom - y) if top >= 0 and bottom < h else -maxf(outer[i], 2.0)
			if top >= 0 and (y <= top or y >= bottom): out[i * 2 + 1] = -outer[i] if lids[i] == 0 else -1.0
	return ImageTexture.create_from_image(Image.create_from_data(w, h, false, Image.FORMAT_RGF, out.to_byte_array()))


## Distancia de cada pixel al mas cercano con `value`, en dos pasadas.
static func _distance(mask: PackedByteArray, w: int, h: int, value: int) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	d.resize(w * h)
	for i in w * h: d[i] = 0.0 if mask[i] == value else 999.0
	for y in range(1, h - 1):
		for x in range(1, w - 1):
			var i := y * w + x
			if d[i] > 0.0: d[i] = minf(minf(d[i], d[i - 1] + 1.0), minf(d[i - w] + 1.0, minf(d[i - w - 1], d[i - w + 1]) + 1.4142))
	for y in range(h - 2, 0, -1):
		for x in range(w - 2, 0, -1):
			var i := y * w + x
			if d[i] > 0.0: d[i] = minf(minf(d[i], d[i + 1] + 1.0), minf(d[i + w] + 1.0, minf(d[i + w - 1], d[i + w + 1]) + 1.4142))
	return d


func reset() -> void:
	_lp = [-1, -1]
	_hit = 0.0
	_echo = 0.0
	_tone = CALM
	_power = 0.0
	_paint()


func _process(delta: float) -> void:
	if not is_instance_valid(visual): return
	delta = NativeClock.ticks(delta) / NativeClock.HZ
	_hit = maxf(0.0, _hit - delta)
	_echo = ECHO if not short and _casting() else maxf(0.0, _echo - delta)
	var mood := _mood()
	var lit := mood != CALM
	var goal := 0.0 if not lit or short else 1.0
	var pace := 1.0 - exp(-delta * (RISE if lit else FALL))
	if _tone.is_equal_approx(mood) and is_equal_approx(_power, goal): return
	_tone = _tone.lerp(mood, pace)
	_power = lerpf(_power, goal, pace)
	_paint()


## Los LP que se ven en pantalla, para que el rojo llegue con la cifra y no antes.
func show_lp(lp: Array) -> void:
	for p in 2:
		var now: int = lp[p]
		if int(_lp[p]) > now:
			_hit = FLASH
			_hit_tone = RED if p == 0 else BLUE
		_lp[p] = now


func _mood() -> Color:
	if _hit > 0.0: return _hit_tone
	if is_instance_valid(attack) and attack._mode != "": return BLUE if attack._p == 0 else RED
	var active: Dictionary = visual.active
	var mode: String = active.get("mode", "")
	if mode in ["attack", "strike", "battle_result"]: return BLUE if int(active.get("p", 0)) == 0 else RED
	return TEAL if _echo > 0.0 else CALM


func _casting() -> bool:
	var active: Dictionary = visual.active
	return active.get("mode", "") == "card_effect" or SPELL_TAGS.any(func(tag: String) -> bool: return active.has(tag))


func _paint() -> void:
	if material == null: return
	material.set_shader_parameter("tone", _tone)
	material.set_shader_parameter("power", _power)
