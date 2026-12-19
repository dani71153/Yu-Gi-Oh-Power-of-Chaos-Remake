extends RefCounted
## Piezas del panel izquierdo moderno de Yugi (LauncherSettings.card_panel): iconos dibujados por
## tools/panel_icons.py, retratos de los duelistas y recuadro de LP. Lo usan duel_card_panel.gd,
## DuelLifePoints y portrait_picker.gd.

const LauncherStyle = preload("res://scenes/launcher/launcher_style.gd")
const ICON := "res://assets/panel/%s.webp"
const GOLD := Color("c9962f")
const YELLOW := Color("ffd14d")
const INK := Color("f5edd9")
const MUTED := Color("b9aacb")
const FILL := Color("130c22")
const LINE := Color("5a4630")
const LIFE_SIZE := Vector2(216.7, 52)
const LIFE_AT := [Vector2(6.7, 541.3), Vector2(6.7, 6.7)]   # jugador y rival
## Por debajo de aqui el agua del original se vuelve roja (DuelLifePoints).
const LOW_LIFE := 2501
## Escala del panel y los LP cuando la columna de fases original ocupa su borde derecho.
const COMPACT := 0.905
const PORTRAIT_SIZE := 192
## Cara de Yugi en el dibujo del tutorial y recuadro de la ilustracion en una carta (fracciones).
const YUGI_FILE := "yugi/tutorial/bustup/yugi_t_r01.png"
const YUGI_FACE := Rect2(38.0 / 320.0, 48.0 / 525.0, 190.0 / 320.0, 190.0 / 525.0)
const CARD_ART := Rect2(0.15, 0.215, 0.70, 0.4828)
## Mismo orden que los textos: es, en, de, fr, it, ja.
const LANGUAGES := ["s", "e", "g", "f", "i", "j"]
const TEXT := {
	"you": ["Tú", "You", "Du", "Toi", "Tu", "あなた"],
	"rival": ["Yugi", "Yugi", "Yugi", "Yugi", "Yugi", "遊戯"],
	"level": ["Nivel %d", "Level %d", "Stufe %d", "Niveau %d", "Livello %d", "レベル%d"],
	"spell": ["Magia", "Spell", "Zauber", "Magie", "Magia", "魔法"],
	"trap": ["Trampa", "Trap", "Falle", "Piège", "Trappola", "罠"],
	"normal": ["Normal", "Normal", "Normal", "Normal", "Normale", "通常"],
}

static var _icons := {}
static var _portraits := {}
static var _serif: Font


static func text(key: String) -> String:
	var language := LANGUAGES.find(Assets.lang)
	return TEXT[key][1 if language < 0 else language]


static func icon(name: String) -> Texture2D:
	if not _icons.has(name):
		var image := Image.new()
		if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(ICON % name)) != OK:
			push_error("No se pudo cargar %s" % (ICON % name))
			return null
		image.generate_mipmaps()
		_icons[name] = ImageTexture.create_from_image(image)
	return _icons[name]


static func own_portrait_path() -> String:
	return Paths.settings_path().get_base_dir().path_join("portrait.webp")


## Retrato "yugi", "own" (imagen del jugador) o el id interno de una carta; null si no se puede.
static func portrait(key: String) -> Texture2D:
	if not _portraits.has(key): _portraits[key] = _load_portrait(key)
	return _portraits[key]


static func has_portrait(key: String) -> bool:
	return _portraits.has(key)


static func forget_portrait(key: String) -> void:
	_portraits.erase(key)


static func _load_portrait(key: String) -> Texture2D:
	var image: Image
	var area := Rect2(0, 0, 1, 1)
	if key == "own":
		if not FileAccess.file_exists(own_portrait_path()): return null
		image = Image.load_from_file(own_portrait_path())
	else:
		var source: Texture2D
		if key == "yugi":
			if Assets.exists(YUGI_FILE): source = Assets.texture(YUGI_FILE)
			area = YUGI_FACE
		else:
			if not CardDB.by_id(int(key)).is_empty(): source = CardDB.card_texture(int(key))
			area = CARD_ART
		if source != null: image = source.get_image()
	if image == null or image.is_empty(): return null
	if image.is_compressed(): image.decompress()
	var size := Vector2(image.get_size())
	image = image.get_region(Rect2i(area.position * size, area.size * size))
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(PORTRAIT_SIZE, PORTRAIT_SIZE, Image.INTERPOLATE_LANCZOS)
	if key == "yugi":
		# El dibujo viene recortado: lleva detras un fondo morado.
		var back := Image.create(PORTRAIT_SIZE, PORTRAIT_SIZE, false, Image.FORMAT_RGBA8)
		for y in PORTRAIT_SIZE:
			back.fill_rect(Rect2i(0, y, PORTRAIT_SIZE, 1), Color("1e1446").lerp(Color("641e82"), float(y) / PORTRAIT_SIZE))
		back.blend_rect(image, Rect2i(0, 0, PORTRAIT_SIZE, PORTRAIT_SIZE), Vector2i.ZERO)
		image = back
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## Guarda como retrato propio el centro cuadrado de una imagen del jugador.
static func save_own_portrait(file: String) -> bool:
	var image := Image.load_from_file(file)
	if image == null or image.is_empty(): return false
	if image.is_compressed(): image.decompress()
	var side := mini(image.get_width(), image.get_height())
	image = image.get_region(Rect2i((image.get_size() - Vector2i(side, side)) / 2, Vector2i(side, side)))
	image.resize(256, 256, Image.INTERPOLATE_LANCZOS)
	if image.save_webp(own_portrait_path()) != OK: return false
	_portraits.erase("own")
	return true


static func release() -> void:
	_icons.clear()
	_portraits.clear()


# --- dibujo ------------------------------------------------------------------------------------

static func font(bold := true) -> Font:
	return LauncherStyle.bold_ui_font() if bold else ThemeDB.fallback_font


static func box(canvas: CanvasItem, rect: Rect2, fill: Color, border := LINE, radius := 6, width := 1) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	canvas.draw_style_box(style, rect)


## Texto centrado en vertical en `mid`; se encoge hasta `smallest` para caber y luego se corta.
## `align`: 0 izquierda, 0.5 centro, 1 derecha.
static func label(canvas: CanvasItem, value: String, mid: Vector2, size: int, color: Color, align := 0.0,
		room := -1.0, smallest := 0, face: Font = null) -> float:
	if face == null: face = font()
	if room > 0.0:
		while size > maxi(smallest, 1) and smallest > 0 and _width(face, value, size) > room: size -= 1
		if _width(face, value, size) > room:
			while value.length() > 1 and _width(face, value + "…", size) > room: value = value.left(-1)
			value += "…"
	var width := _width(face, value, size)
	canvas.draw_string(face, mid + Vector2(-width * align, (face.get_ascent(size) - face.get_descent(size)) / 2.0),
		value, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
	return width


static func _width(face: Font, value: String, size: int) -> float:
	return face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


## Placa dorada de la clase de carta (EFECTO, FUSION...), como las del constructor de mazos.
static func plate(canvas: CanvasItem, at: Vector2, value: String, color: Color) -> void:
	if _serif == null:
		var face := SystemFont.new()
		face.font_names = PackedStringArray(["Georgia", "Noto Serif", "Times New Roman", "serif"])
		face.font_weight = 700
		_serif = face
	var width := _width(_serif, value, 10)
	box(canvas, Rect2(at, Vector2(width + 14.0, 15)), Color("140c10"), Color("e0aa3c"), 4)
	label(canvas, value, at + Vector2(7, 7.7), 10, color, 0.0, -1.0, 0, _serif)


static func portrait_frame(canvas: CanvasItem, rect: Rect2, texture: Texture2D, initial := "", border := GOLD, width := 1) -> void:
	if texture != null:
		canvas.draw_texture_rect(texture, rect, false)
	else:
		canvas.draw_rect(rect, Color("2a1a45"))
		label(canvas, initial, rect.get_center(), int(rect.size.y * 0.6), YELLOW, 0.5)
	var style := StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(2)
	canvas.draw_style_box(style, rect.grow(0.5))


## Retrato de un jugador: el rival es Yugi salvo en LAN, donde solo se sabe su nombre.
static func duelist_portrait(p: int) -> Texture2D:
	if p == 0:
		var own := portrait(LauncherSettings.player_portrait)
		return own if own != null else portrait("34")   # el Mago Oscuro del mazo inicial
	return null if Game.duel_mode == 3 and Lan.active() else portrait("yugi")


static func duelist_name(p: int) -> String:
	if Game.duel_mode == 3 and Lan.active():
		var value: String = Lan.local_name if p == 0 else Lan.remote_name
		if value.strip_edges() != "": return value
	return text("you" if p == 0 else "rival")


## Recuadro de LP. `tint` tiñe la cifra mientras cambia y `marks` son los 3 duelos del match:
## 0 sin jugar, 1 ganado, 2 perdido, 3 empate y 4 el que se esta jugando.
static func life_box(canvas: CanvasItem, at: Vector2, p: int, lp: int, with_portrait: bool, tint := Color.TRANSPARENT, marks := []) -> void:
	box(canvas, Rect2(at, LIFE_SIZE), FILL, LINE)
	var name := duelist_name(p)
	var left := 10.7
	if with_portrait:
		left = 54.7
		portrait_frame(canvas, Rect2(at + Vector2(5.3, 5.3), Vector2(41.4, 41.4)), duelist_portrait(p), name.left(1).to_upper())
	var right := LIFE_SIZE.x - 8.7
	var low := lp < LOW_LIFE
	var color := Color("ff8a76") if low else INK
	if tint.a > 0.0: color = color.lerp(Color(tint, 1.0), tint.a)
	var number := label(canvas, str(lp), at + Vector2(right, 21.5), 27, color, 1.0)
	label(canvas, name, at + Vector2(left, 14), 12, MUTED, 0.0, right - number - left - 6.0, 9)
	label(canvas, "LP", at + Vector2(left, 29.5), 10, YELLOW)
	for i in marks.size():
		var dot := at + Vector2(left + 21.0 + i * 10.0, 30)
		var fill: Color = [Color("2a1e40"), Color("59c35b"), Color("c8433c"), Color("9a93a6"), YELLOW][marks[i]]
		canvas.draw_circle(dot, 3.6, fill, true, -1.0, true)
		canvas.draw_arc(dot, 3.6, 0, TAU, 24, LINE if marks[i] == 0 else GOLD, 0.8, true)
	var track := Rect2(at + Vector2(left, 41.3), Vector2(right - left, 4.7))
	box(canvas, track, Color("2a1e40"), Color.TRANSPARENT, 2, 0)
	var part := clampf(lp / 8000.0, 0.0, 1.0)
	if lp > 0: box(canvas, Rect2(track.position, Vector2(maxf(4.0, track.size.x * part), track.size.y)),
		Color("e2483c") if low else Color("5aa8ff"), Color.TRANSPARENT, 2, 0)
