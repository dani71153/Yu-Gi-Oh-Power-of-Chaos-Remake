extends "res://scenes/duel/duel_attack_families.gd"
## La familia Sombra repartida (amplia duel_attack_families.gd; es la capa que se crea). Las dos
## atacan desde su casilla:
## - demonios: el Reino de las Sombras. Un rio de sombra cruza la mesa, un remolino envuelve al
##   rival y el ojo de Udjat lo ilumina; la carta se agrieta en oro y el remolino se traga los trozos;
## - zombis: manos de la tumba. El suelo del rival se abre, dos manos espectrales agarran la carta
##   y la hunden en la grieta.
## El humo es ruido generado al empezar: no hay ninguna imagen.

const SHADES := {3: "dem", 2: "zom"}          # type_id de CardDB -> golpe
const SHADE_TONES := {"dem": Color(0.62, 0.3, 1.0), "zom": Color(0.43, 1.0, 0.75)}
const INK := Color(0.055, 0.016, 0.094)
const VEIL := Color(0.59, 0.24, 1.0)
const EYE_GOLD := Color(1.0, 0.77, 0.35)
const EYE_PALE := Color(1.0, 0.94, 0.8)
const SPIRIT := Color(0.43, 1.0, 0.75)
const SPIRIT_CORE := Color(0.88, 1.0, 0.94)

var _smoke: ImageTexture
var _pass := ""                   # capa que se esta pintando: "light", "face" o "shine"


func _init() -> void:
	super()
	_smoke = _make_smoke()


## Mancha de humo: ruido sin costuras con los bordes deshilachados.
static func _make_smoke() -> ImageTexture:
	const SIDE := 128
	var noise := FastNoiseLite.new()
	noise.seed = 7
	noise.frequency = 0.016
	noise.fractal_octaves = 5
	var source := noise.get_seamless_image(SIDE, SIDE)
	var out := Image.create(SIDE, SIDE, false, Image.FORMAT_RGBA8)
	for y in SIDE:
		for x in SIDE:
			var far := Vector2(x - SIDE / 2.0, y - SIDE / 2.0).length() / (SIDE / 2.0)
			var a := smoothstep(0.3, 0.7, source.get_pixel(x, y).r) * (1.0 - smoothstep(0.35, 1.0, far))
			out.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(out)


func _kind_of(card: int) -> String:
	var kind := super(card)
	if kind != "som": return kind
	return SHADES.get(int(CardDB.by_id(card).get("type_id", 0)), "dem")


func _tone_of(card: int) -> Color:
	var kind := _kind_of(card)
	return SHADE_TONES[kind] if SHADE_TONES.has(kind) else super(card)


func ranged(card: int) -> bool:
	return super(card) or (style != "off" and _kind_of(card) in SHADE_TONES)


func _shady() -> bool:
	return not _it.is_empty() and str(_it["kind"]) in SHADE_TONES


## Parte del golpe hecha, de 0 a 1.
func _done() -> float:
	return clampf(_age() / (_ending() / PACE), 0.0, 1.0)


# --- dibujo ------------------------------------------------------------------------------------

func _draw_light() -> void:
	if not _shady():
		super()
		return
	var step := str(_it["step"])
	if step == "lunge":
		if _it["kind"] == "dem":
			# Luz bajo el rio de sombra, para que se recorte.
			var from := _spot(_it["at"])
			var head := ease(float(_it["f"]), 0.6)
			var near0: float = _it["near"] * SIZE
			for k in 14:
				var t := head * k / 13.0
				_blob(_light, from.lerp(_it["prey"], t), Vector2(70, 60) * near0 * (1.0 - 0.4 * t), Color(VEIL, 0.55))
			_blob(_light, _it["prey"], Vector2(170, 150) * float(_it["near"]), Color(VEIL, 0.5 * float(_it["f"])))
		_pass = "light"
		if _it["kind"] == "zom": _draw_rift(_fissure_at(), _it["near"], smoothstep(0.2, 1.0, float(_it["f"])))
		return
	if step != "blow": return
	var near: float = _it["near"] * _might()
	var u := _done()
	if _it["kind"] == "dem": _blob(_light, _it["hit"], Vector2(250, 220) * near, Color(VEIL, 1.0 - smoothstep(0.7, 1.0, u)))
	else:
		_blob(_light, _fissure_at(), Vector2(220, 120) * near, Color(SPIRIT, 0.8 * (1.0 - smoothstep(0.75, 1.0, u))))
		_pass = "light"
		_draw_grave()


func _draw_face() -> void:
	if not _shady():
		super()
		return
	_pass = "face"
	match [str(_it["kind"]), str(_it["step"])]:
		["dem", "lunge"]: _draw_river(float(_it["f"]))
		["dem", "blow"]: _draw_realm()
		["zom", "lunge"]: _draw_rift(_fissure_at(), _it["near"], smoothstep(0.2, 1.0, float(_it["f"])))
		["zom", "blow"]: _draw_grave()


func _draw_shine() -> void:
	if not _shady():
		super()
		return
	var step := str(_it["step"])
	if _it["kind"] == "dem":
		if step == "lunge": _motes_at(_it["prey"], 60.0 * float(_it["near"]), 90.0, 16, float(_it["f"]))
		elif step == "blow": _draw_realm_shine()
	else:
		if step == "lunge": _draw_wisps(_fissure_at(), float(_it["near"]), float(_it["f"]) * 0.6, 7)
		elif step == "blow":
			_pass = "shine"
			_draw_grave()
			_draw_wisps(_fissure_at(), float(_it["near"]) * _might(), 1.0 - smoothstep(0.75, 1.0, _done()), 14)


## Humo oscuro en `at`: el halo violeta va por debajo, en la capa de luz.
func _puff(at: Vector2, size: float, turn: float, alpha: float, tint := INK) -> void:
	if alpha <= 0.0 or size < 2.0: return
	_face.draw_set_transform(at, turn, Vector2.ONE * size / 128.0)
	_face.draw_texture_rect(_smoke, Rect2(-64, -64, 128, 128), false, Color(tint, alpha))
	_face.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# --- demonios: el Reino de las Sombras ---------------------------------------------------------

func _draw_river(f: float) -> void:
	var from := _spot(_it["at"])
	var to: Vector2 = _it["prey"]
	var near: float = _it["near"] * SIZE
	var head := ease(f, 0.6)
	for k in 14:
		var t := head * k / 13.0
		var at := from.lerp(to, t) + Vector2(10.0 * near * sin(t * 7.0 + _time * 3.0), 0)
		_puff(at, 46.0 * near * (1.0 - 0.45 * t), _time * 1.5 + k, 0.92)
	if f > 0.6: _draw_vortex(to, 52.0 * near, smoothstep(0.6, 1.0, f) * 0.7)


## Remolino de humo con anillos de luz que giran.
func _draw_vortex(at: Vector2, radius: float, power: float) -> void:
	if power <= 0.0: return
	for k in 7:
		var a := k * TAU / 7.0 + _time * 1.8
		_puff(at + Vector2(cos(a), sin(a) * 0.8) * radius * 0.55, radius * 1.1, a * 1.3, 0.9 * power)
	_puff(at, radius * 1.3, -_time, 0.6 * power)


func _draw_realm() -> void:
	var u := _done()
	var hit: Vector2 = _it["hit"]
	var near: float = _it["near"] * _might()
	var radius := 62.0 * near
	var gone := 1.0 - smoothstep(0.72, 1.0, u)
	_draw_vortex(hit, radius * (1.0 - 0.35 * smoothstep(0.6, 1.0, u)), gone)
	if _it.has("rest"):
		var quad: PackedVector2Array = _it["rest"]
		if u < 0.32:
			Paint.card(_face, quad, _it["front"], Color(1, 1, 1, 0.92))
		else:
			# Los trozos giran hacia el centro del remolino y se apagan.
			var pull := smoothstep(0.32, 0.85, u)
			_rng.seed = _it["seed"]
			for cell: Array in _cells(4, 3):
				var hub: Vector2 = (cell[0] + cell[2]) / 2.0
				var from := _on_card(quad, hub) - _middle(quad)
				var spun := from.rotated(pull * 3.2) * (1.0 - pull)
				var tint := Color(Color.WHITE.lerp(Color(0.45, 0.2, 0.7), pull), 1.0 - smoothstep(0.65, 0.88, u))
				_piece(quad, cell, _it["front"], spun - from + Vector2(_rng.randf_range(-4, 4), _rng.randf_range(-4, 4)) * pull, pull * _rng.randf_range(2.0, 5.0), tint)
	_draw_udjat(_eye_at(), 34.0 * near / SIZE, smoothstep(0.04, 0.2, u) * (1.0 - smoothstep(0.78, 0.93, u)), gone)


func _eye_at() -> Vector2:
	var hit: Vector2 = _it["hit"]
	return Vector2(hit.x, maxf(hit.y - 74.0 * _it["near"] * _might() / SIZE, 40.0))


func _draw_realm_shine() -> void:
	var u := _done()
	var hit: Vector2 = _it["hit"]
	var near: float = _it["near"] * _might()
	var gone := 1.0 - smoothstep(0.72, 1.0, u)
	# Anillos de luz alrededor del remolino.
	for ring in 2:
		var points := PackedVector2Array()
		var start := _time * (2.4 if ring == 0 else -1.7)
		for k in 33: points.append(hit + Vector2(cos(start + k * 0.15), sin(start + k * 0.15) * 0.8) * 66.0 * near * (1.0 + 0.18 * ring))
		_shine.draw_polyline(points, Color(VEIL.lightened(0.3), 0.35 * gone), 9.0, true)
		_shine.draw_polyline(points, Color(0.86, 0.68, 1.0, 0.9 * gone), 2.2, true)
	# El ojo lanza su luz sobre la carta.
	var beam := smoothstep(0.22, 0.3, u) * (1.0 - smoothstep(0.42, 0.58, u))
	if beam > 0.0:
		var eye := _eye_at()
		var wide := 30.0 * near / SIZE
		_blend(_shine, [eye, hit + Vector2(-wide, 10), hit + Vector2(wide, 10)], [Color(EYE_PALE, beam), Color(EYE_GOLD, 0.5 * beam), Color(EYE_GOLD, 0.5 * beam)])
		_blob(_shine, hit, Vector2(140, 120) * near / SIZE, Color(EYE_GOLD, 0.8 * beam))
	# Grietas de oro antes de romperse.
	if _it.has("rest") and u > 0.18 and u < 0.4:
		var middle := _middle(_it["rest"])
		var shown := smoothstep(0.18, 0.3, u)
		_rng.seed = int(_it["seed"]) + 3
		for k in 8:
			var a := k * TAU / 8.0 + _rng.randf_range(-0.2, 0.2)
			var last := middle
			for s in 4:
				var next := middle + Vector2.from_angle(a + _rng.randf_range(-0.4, 0.4)) * (s + 1) * 11.0 * near / SIZE * shown
				_shine.draw_line(last, next, Color(EYE_GOLD, 1.0 - smoothstep(0.32, 0.4, u)), 2.0, true)
				last = next
	_draw_udjat(_eye_at(), 34.0 * near / SIZE, smoothstep(0.04, 0.2, u) * (1.0 - smoothstep(0.78, 0.93, u)), gone * (1.0 + beam), true)
	_motes_at(hit, 70.0 * near, 100.0, 30, gone)


## Ojo de Udjat: almendra, iris, ceja, lagrima y espiral. `open` lo abre; `alpha` lo apaga.
## `glow`: solo el resplandor, en la capa de brillo; si no, el dibujo.
func _draw_udjat(at: Vector2, s: float, open: float, alpha: float, glow := false) -> void:
	if alpha <= 0.0: return
	if not glow: _blob(_face, at, Vector2(s * 4.2, s * 3.2), Color(0.04, 0.0, 0.07, 0.75 * alpha))
	var top := PackedVector2Array()
	var low := PackedVector2Array()
	for k in 25:
		var t := lerpf(-1.0, 1.0, k / 24.0)
		top.append(at + Vector2(s * t, -s * 0.4 * open * pow(1.0 - t * t, 0.8)))
		low.append(at + Vector2(s * t, s * 0.26 * open * pow(1.0 - t * t, 0.9)))
	if open > 0.1 and not glow:
		var almond := top.duplicate()
		var under := low.duplicate()
		under.reverse()
		almond.append_array(under)
		if not Geometry2D.triangulate_polygon(almond).is_empty(): _face.draw_colored_polygon(almond, Color(1.0, 0.92, 0.8, 0.95 * alpha))
		_face.draw_circle(at + Vector2(0, -s * 0.03), s * 0.25 * minf(open * 1.4, 1.0), Color(0.1, 0.02, 0.16, alpha))
		_face.draw_circle(at + Vector2(s * 0.07, -s * 0.1), s * 0.06, Color(1, 1, 1, alpha))
	var curl := PackedVector2Array([at + Vector2(s * 0.25, s * 0.24 * open)])
	for k in 8: curl.append(at + Vector2(s * (0.25 + 0.55 * k / 7.0), s * (0.3 + 0.62 * k / 7.0)))
	for k in 22:
		var a := lerpf(-2.4, 3.4, k / 21.0)
		curl.append(at + Vector2(s * 0.95, s * 0.92) + Vector2(cos(a), sin(a)) * s * 0.2)
	var marks := [top, low, PackedVector2Array([at + Vector2(-s * 1.05, -s * 0.56), at + Vector2(-s * 0.3, -s * 0.66), at + Vector2(s * 0.95, -s * 0.62)]),
		PackedVector2Array([at + Vector2(s, 0), at + Vector2(s * 1.85, -s * 0.04)]),
		PackedVector2Array([at + Vector2(-s * 0.1, s * 0.26 * open), at + Vector2(-s * 0.12, s * 1.05), at + Vector2(-s * 0.3, s * 1.18)]), curl]
	for line: PackedVector2Array in marks:
		if glow:
			_shine.draw_polyline(line, Color(EYE_GOLD, 0.35 * alpha), s * 0.36, true)
			continue
		_face.draw_polyline(line, Color(0.17, 0.06, 0.0, alpha), s * 0.2, true)
		_face.draw_polyline(line, Color(EYE_GOLD, alpha), s * 0.11, true)


# --- zombis: manos de la tumba -----------------------------------------------------------------

## La grieta se abre al pie de la carta rival.
func _fissure_at() -> Vector2:
	var base: Vector2 = _it["hit"] if _it.has("hit") else _it["prey"]
	return base + Vector2(0, 40.0 * float(_it["near"]))


func _draw_rift(at: Vector2, near: float, open: float) -> void:
	if open <= 0.01: return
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
	var shape := top.duplicate()
	var under := low.duplicate()
	under.reverse()
	shape.append_array(under)
	if _pass == "light":
		_blob(_light, at, Vector2(wide * 2.6, 46.0 * near), Color(SPIRIT, 0.7 * open))
		return
	if _pass != "face": return
	if not Geometry2D.triangulate_polygon(shape).is_empty(): _face.draw_colored_polygon(shape, Color(0.03, 0.12, 0.08, open))
	_face.draw_polyline(top, Color(SPIRIT_CORE, 0.9 * open), 1.6, true)
	for k in 6:
		var x := lerpf(-0.85, 0.85, k / 5.0) * wide
		var crack := PackedVector2Array([at + Vector2(x, 0)])
		for s in 3: crack.append(crack[-1] + Vector2(x * 0.18 + _rng.randf_range(-6, 6), _rng.randf_range(-9, 9)) * near * 0.5)
		_face.draw_polyline(crack, Color(SPIRIT, 0.7 * open), 1.3, true)


## Jirones verdes que suben de la grieta.
func _draw_wisps(at: Vector2, near: float, power: float, count: int) -> void:
	if power <= 0.0: return
	_rng.seed = int(_it["seed"]) + 11
	for i in count:
		var x := _rng.randf_range(-48.0, 48.0) * near
		var life := fposmod(_rng.randf() + _time * _rng.randf_range(0.5, 0.9), 1.0)
		var tall := _rng.randf_range(40.0, 90.0) * near
		var line := PackedVector2Array()
		for k in 8:
			var t := life * k / 7.0
			line.append(at + Vector2(x + 6.0 * near * sin(t * 6.0 + i), -tall * t))
		var alpha := power * sin(life * PI)
		_shine.draw_polyline(line, Color(SPIRIT, 0.3 * alpha), 6.0 * near, true)
		_shine.draw_polyline(line, Color(SPIRIT_CORE, 0.6 * alpha), 1.4, true)


## Mano espectral que sale de la grieta: antebrazo, palma, cuatro dedos y pulgar.
func _draw_spirit_hand(floor: Vector2, lean: float, s: float, rise: float, grip: float, alpha: float) -> void:
	if alpha <= 0.0 or rise <= 0.0: return
	var wrist := floor + Vector2(sin(lean), -cos(lean)) * s * 1.1 * rise
	var turn := func(v: Vector2) -> Vector2: return wrist + v.rotated(lean)
	var bones: Array = [[floor, wrist]]
	var palm := PackedVector2Array([turn.call(Vector2(-0.3, 0) * s), turn.call(Vector2(0.32, 0) * s), turn.call(Vector2(0.38, -0.5) * s), turn.call(Vector2(-0.36, -0.52) * s)])
	for i in 4:
		var dx: float = [-0.29, -0.1, 0.1, 0.29][i]
		var long: float = [0.8, 0.95, 0.92, 0.74][i] * s
		var at := Vector2(dx * s, -0.5 * s)
		var a := dx * 0.6
		var finger := [turn.call(at)]
		for k in 3:
			if k > 0: a += -signf(dx) * grip * 0.62
			at += Vector2(sin(a), -cos(a)) * long * [0.42, 0.32, 0.26][k]
			finger.append(turn.call(at))
		bones.append(finger)
	bones.append([turn.call(Vector2(-0.32, -0.2) * s), turn.call(Vector2(-0.6, -0.42) * s), turn.call(Vector2(-0.66 + 0.32 * grip, -0.68 + 0.1 * grip) * s)])
	if floor.y < wrist.y: return
	if _pass == "face": _face.draw_colored_polygon(palm, Color(0.25, 0.75, 0.55, 0.3 * alpha))
	for bone: Array in bones:
		var line := PackedVector2Array(bone)
		var thick := s * (0.22 if bone.size() == 2 else 0.095)
		match _pass:
			"light": _light.draw_polyline(line, Color(SPIRIT, 0.3 * alpha), thick * 2.2, true)
			"face": _face.draw_polyline(line, Color(0.3, 0.85, 0.65, 0.5 * alpha), thick, true)
			"shine": _shine.draw_polyline(line, Color(SPIRIT_CORE, 0.85 * alpha), maxf(thick * 0.28, 1.2), true)


func _draw_grave() -> void:
	var u := _done()
	var near: float = _it["near"] * _might()
	var at := _fissure_at()
	var open := 1.0 - smoothstep(0.78, 0.96, u)
	var rise := ease(smoothstep(0.0, 0.18, u), 0.4)
	var grip := smoothstep(0.14, 0.24, u)
	var sink := smoothstep(0.3, 0.72, u) if _it.has("rest") else 0.0
	var leave := 1.0 - smoothstep(0.7, 0.9, u)
	_draw_rift(at, float(_it["near"]) * _might() / SIZE, open)
	if _it.has("rest") and _pass == "face":
		# La carta se hunde en la grieta: solo se ve lo que queda por encima.
		var quad: PackedVector2Array = _it["rest"]
		var top := minf(minf(quad[0].y, quad[1].y), minf(quad[2].y, quad[3].y))
		var low := maxf(maxf(quad[0].y, quad[1].y), maxf(quad[2].y, quad[3].y))
		var push := Vector2(0, (low - top) * 1.05 * sink)
		var moved := PackedVector2Array()
		for corner in quad: moved.append(corner + push)
		var frame := Transform2D(moved[1] - moved[0], moved[3] - moved[0], moved[0]).affine_inverse()
		var above := PackedVector2Array([Vector2(-2000, -2000), Vector2(4000, -2000), Vector2(4000, at.y), Vector2(-2000, at.y)])
		var tint := Color(Color.WHITE.lerp(Color(0.6, 1.0, 0.8), sink), 1.0)
		for part: PackedVector2Array in Geometry2D.intersect_polygons(moved, above):
			if part.size() < 3 or Geometry2D.triangulate_polygon(part).is_empty(): continue
			var uvs := PackedVector2Array()
			for spot in part: uvs.append(frame * spot)
			_face.draw_colored_polygon(part, tint, uvs, _it["front"])
	var down := Vector2(0, 40.0 * near / SIZE * sink)
	var held := 0.0 if _it.has("rest") else smoothstep(0.35, 0.55, u)
	for side: float in [-1.0, 1.0]:
		var floor := at + Vector2(side * 26.0 * near / SIZE, 0)
		_draw_spirit_hand(floor, side * (0.3 - 0.12 * grip), 38.0 * near / SIZE, rise * (1.0 - 0.7 * smoothstep(0.3, 0.78, u)) * (1.0 - held * 0.5), grip * (1.0 - held), leave)
