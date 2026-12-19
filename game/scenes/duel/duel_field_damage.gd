extends Node2D
## Daño del campo en los duelos de Yugi (LauncherSettings.field_damage): la mitad de cada jugador se
## agrieta segun sus LP, un golpe fuerte parte la piedra y recuperar LP sella las grietas con oro.
## Va encima de la mesa y debajo de las cartas, en las coordenadas del campo (570x600).

const Shade = preload("res://scenes/duel/duel_field_damage.gdshader")
const PATH := "res://assets/damage/%s.webp"
const MAPS := ["cracks", "slabs", "glow", "haze"]
## LP a partir de los que la mesa pasa a estar peor; por debajo del ultimo, nivel critico.
const LIMITS := [6000, 4000, 2000, 1000]
const CENTER := Vector2(294, 301.5)      # la mitad del rival es la misma girada aqui
const HALF := Rect2(0, 300, 570, 300)
const PILES := [[Vector2(530, 460), Vector2(530, 360), Vector2(60, 360), Vector2(60, 460)],
	[Vector2(60, 140), Vector2(60, 240), Vector2(530, 240), Vector2(530, 140)]]
const STRONG_HIT := 1000
const GROW := 0.8
const SEAL := 1.1                        # el oro entra, las grietas se cierran y el oro se apaga
const HIT_SIZE := Vector2(300, 300)
const HIT_TIME := 2.4                    # de la onda (medio segundo) a que se cierre la piedra

var _loader: Thread
var _textures := {}
var _letters := false
var _clock := 0.0
var _halves := []                        # por jugador: {node, material, level, from, to, time, kind}
var _hits := []                          # {node, material, time, seed, p}
var _puff: GradientTexture2D


## Nivel de daño (0-4) que corresponde a unos LP.
static func stage(lp: int) -> int:
	var result := 0
	for limit: int in LIMITS: result += int(lp <= limit)
	return result


func _init(letters := false) -> void:
	_letters = letters
	name = "FieldDamage"
	texture_filter = TEXTURE_FILTER_LINEAR


func _ready() -> void:
	_loader = Thread.new()
	if _loader.start(_read_all) != OK:
		_loader = null
		_receive(_read_all())


func _exit_tree() -> void:
	if _loader != null: _loader.wait_to_finish()
	_loader = null


static func _read_all() -> Dictionary:
	var images := {}
	var names := ["smoke", "marks_0", "marks_1"]
	for map: String in MAPS:
		for tag in ["0", "1", "hit"]: names.append("%s_%s" % [map, tag])
	for file: String in names:
		var image := Image.new()
		if image.load_webp_from_buffer(FileAccess.get_file_as_bytes(PATH % file)) == OK: images[file] = image
		else: push_error("No se pudo cargar %s" % (PATH % file))
	return images


func _receive(images: Dictionary) -> void:
	for file: String in images: _textures[file] = ImageTexture.create_from_image(images[file])
	for p in 2:
		var half := _sheet(str(p), HALF)
		half.material.set_shader_parameter("marks", _textures.get("marks_%d" % p))
		half.material.set_shader_parameter("letters", _letters)
		half.material.set_shader_parameter("facing", 1.0 if p == 0 else -1.0)
		var piles := PackedVector4Array()
		for pile: Vector2 in PILES[p]:
			var at := pile if p == 0 else CENTER * 2 - pile
			piles.append(Vector4(at.x, at.y, 1, 0))
		half.material.set_shader_parameter("piles", piles)
		if p == 1:
			half.node.rotation = PI
			half.node.position = CENTER * 2
		half.node.visible = false
		half.node.show_behind_parent = true
		add_child(half.node)
		half.merge({"level": 0.0, "from": 0.0, "to": -1, "time": 0.0, "kind": ""})
		_halves.append(half)


## Rectangulo con el shader y los mapas de `tag`.
func _sheet(tag: String, area: Rect2) -> Dictionary:
	var node := ColorRect.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.size = area.size
	var holder := Node2D.new()
	node.position = area.position
	holder.add_child(node)
	var sheet := ShaderMaterial.new()
	sheet.shader = Shade
	for map: String in MAPS: sheet.set_shader_parameter(map, _textures.get("%s_%s" % [map, tag]))
	sheet.set_shader_parameter("smoke", _textures.get("smoke"))
	sheet.set_shader_parameter("area", area.size)
	sheet.set_shader_parameter("origin", area.position if tag != "hit" else Vector2(0, -1))
	node.material = sheet
	return {"node": holder, "material": sheet}


## LP que se ven ahora. Los primeros (al empezar o continuar un duelo) salen sin animacion.
func show_lp(lp: Array) -> void:
	if _halves.is_empty(): return
	for p in 2:
		var half: Dictionary = _halves[p]
		# Hasta que el motor reparte los LP valen cero: eso no es una mesa rota.
		if int(lp[p]) <= 0 and half.to < 0: continue
		var target := stage(int(lp[p]))
		if target == half.to: continue
		if half.to < 0:
			half.level = float(target)
			half.kind = ""
		else:
			half.kind = "seal" if target < half.level else "grow"
		half.from = half.level
		half.to = target
		half.time = 0.0


## Golpe fuerte en la mitad de `p`: la piedra se parte en `at` (coordenadas del campo).
func hit(p: int, at: Vector2, damage: int) -> void:
	if _halves.is_empty(): return
	var sheet := _sheet("hit", Rect2(-HIT_SIZE / 2, HIT_SIZE))
	var power := clampf(1.0 + (damage - STRONG_HIT) / 6000.0, 1.0, 1.3)
	sheet.node.position = at
	sheet.node.rotation = randi() % 4 * PI / 2
	sheet.node.scale = Vector2.ONE * power
	sheet.material.set_shader_parameter("min_heat", 0.95)
	sheet.node.show_behind_parent = true
	add_child(sheet.node)
	sheet.merge({"time": 0.0, "seed": randi(), "p": p, "at": at, "power": power})
	_hits.append(sheet)


## Otro duelo en la misma mesa: los LP siguientes aparecen sin animacion.
func reset() -> void:
	for half: Dictionary in _halves: half.merge({"level": 0.0, "to": -1, "kind": ""}, true)
	for blow: Dictionary in _hits: blow.node.queue_free()
	_hits.clear()
	queue_redraw()


func _process(delta: float) -> void:
	if _halves.is_empty():
		if _loader == null or _loader.is_alive(): return
		var images: Dictionary = _loader.wait_to_finish()
		_loader = null
		_receive(images)
	_clock += delta
	for half: Dictionary in _halves: _animate(half, delta)
	if _hits.is_empty(): return
	for blow: Dictionary in _hits:
		blow.time += delta
		var t: float = blow.time
		blow.material.set_shader_parameter("level", 2.2 * ease(clampf(t / 0.22, 0, 1), 0.35))
		blow.material.set_shader_parameter("growing", clampf(1.0 - t / 0.35, 0, 1))
		blow.material.set_shader_parameter("beat", 1.6 * exp(-t * 5.0))
		blow.material.set_shader_parameter("fade", 1.0 - smoothstep(1.2, HIT_TIME, t))
		if t >= HIT_TIME: blow.node.queue_free()
	_hits = _hits.filter(func(blow: Dictionary) -> bool: return blow.time < HIT_TIME)
	queue_redraw()


func _animate(half: Dictionary, delta: float) -> void:
	var gold := 0.0
	var growing := 0.0
	var gold_out := 1.0
	if half.kind != "":
		half.time += delta
		if half.kind == "grow":
			var t: float = clampf(half.time / GROW, 0, 1)
			# Cada golpe las empuja: arrancan de prisa y se van frenando.
			half.level = lerpf(half.from, half.to, 1.0 - pow(1.0 - t, 3.0))
			growing = 1.0 - smoothstep(0.55, 1.0, t)
		else:
			var t: float = clampf(half.time / SEAL, 0, 1)
			gold = smoothstep(0.0, 0.36, t)
			half.level = lerpf(half.from, half.to, smoothstep(0.34, 0.8, t))
			gold_out = 1.0 - smoothstep(0.78, 1.0, t)
		if half.time >= (GROW if half.kind == "grow" else SEAL):
			half.level = float(half.to)
			half.kind = ""
	half.node.visible = half.level > 0.01
	if not half.node.visible: return
	var sheet: ShaderMaterial = half.material
	sheet.set_shader_parameter("level", half.level)
	sheet.set_shader_parameter("growing", growing)
	sheet.set_shader_parameter("gold", gold)
	sheet.set_shader_parameter("gold_strength", gold_out)
	sheet.set_shader_parameter("clock", _clock)
	sheet.set_shader_parameter("beat", _beat(half.level))


## Las Sombras respiran despacio; con los LP al limite, la mesa late como un corazon (dos golpes).
func _beat(level: float) -> float:
	var breath := 0.18 * sin(_clock * 1.9)
	var t := fmod(_clock, 1.35)
	var heart := exp(-pow((t - 0.12) / 0.075, 2.0)) + 0.65 * exp(-pow((t - 0.40) / 0.1, 2.0))
	return lerpf(breath, heart, smoothstep(3.0, 4.0, level))


# --- onda, esquirlas y polvo -------------------------------------------------------------------

func _draw() -> void:
	for blow: Dictionary in _hits: _draw_hit(blow)


func _draw_hit(blow: Dictionary) -> void:
	var t: float = blow.time
	var at: Vector2 = blow.at
	var power: float = blow.power
	if _puff == null:
		_puff = GradientTexture2D.new()
		_puff.gradient = Gradient.new()
		_puff.gradient.set_color(0, Color.WHITE)
		_puff.gradient.set_color(1, Color(1, 1, 1, 0))
		_puff.gradient.add_point(0.45, Color(1, 1, 1, 0.45))
		_puff.fill = GradientTexture2D.FILL_RADIAL
		_puff.fill_from = Vector2(0.5, 0.5)
		_puff.fill_to = Vector2(1.0, 0.5)
		_puff.width = 64
		_puff.height = 64
	var random := RandomNumberGenerator.new()
	random.seed = blow.seed
	# Destello bajo la carta.
	if t < 0.3:
		var flash := 1.0 - t / 0.3
		_blob(at, 95 * power * (0.6 + t * 2.0), Color(0.88, 0.72, 1.0, 0.75 * flash * flash))
	# Polvo que se abre y se posa.
	for i in 22:
		var angle := random.randf() * TAU
		var reach := random.randf_range(45, 112) * power
		var size := random.randf_range(20, 42)
		var start := random.randf_range(0.0, 0.08)
		var life := random.randf_range(0.7, 1.25)
		var k := (t - start) / life
		if k <= 0.0 or k >= 1.0: continue
		var away := reach * (1.0 - pow(1.0 - k, 3.0))
		_blob(at + Vector2.from_angle(angle) * away, size * (0.6 + k * 0.9), Color(0.76, 0.70, 0.68, 0.5 * (1.0 - k) * minf(k * 8.0, 1.0)))
	# Onda.
	if t < 0.5:
		var k := t / 0.5
		var radius := lerpf(22, 128, 1.0 - pow(1.0 - k, 2.4)) * power
		var strength := (1.0 - k) * (1.0 - k)
		draw_arc(at, radius, 0, TAU, 72, Color(0.75, 0.45, 1.0, 0.45 * strength), 9.0 * (1.0 - k * 0.5), true)
		draw_arc(at, radius, 0, TAU, 72, Color(1, 0.96, 1, 0.9 * strength), 2.2, true)
	# Esquirlas: saltan, giran, caen y se quedan un momento en la mesa.
	for i in 30:
		var angle := random.randf() * TAU
		var speed := random.randf_range(38, 118) * power
		var life := random.randf_range(0.38, 0.7)
		var height := random.randf_range(8, 30)
		var size := random.randf_range(1.6, 4.8)
		var spin := random.randf_range(-9, 9)
		var shape := [random.randf_range(0.6, 1.2), random.randf_range(0.6, 1.2), random.randf_range(0.6, 1.2), random.randf_range(0.6, 1.2)]
		var k := minf(t / life, 1.0)
		var ground := at + Vector2.from_angle(angle) * (14 + speed * (1.0 - pow(1.0 - k, 1.8)))
		var up := height * 4.0 * k * (1.0 - k)
		var alpha := 1.0 - smoothstep(1.0, 1.7, t)
		if alpha <= 0.0: continue
		var points := PackedVector2Array()
		var shadow := PackedVector2Array()
		for n in 4:
			var corner: Vector2 = Vector2.from_angle(n * TAU / 4 + angle + spin * k * life) * size * shape[n] * (1.0 + up / 60.0)
			points.append(ground + corner - Vector2(0, up))
			shadow.append(ground + corner * 0.9 + Vector2(1.5, 1.5) + Vector2(up, up) * 0.25)
		draw_colored_polygon(shadow, Color(0, 0, 0, 0.45 * alpha))
		draw_colored_polygon(points, Color(0.43, 0.37, 0.47, alpha))
		draw_line(points[2], points[3], Color(0.85, 0.79, 0.92, 0.85 * alpha), 0.9, true)


func _blob(at: Vector2, radius: float, color: Color) -> void:
	draw_texture_rect(_puff, Rect2(at - Vector2(radius, radius), Vector2(radius, radius) * 2), false, color)
