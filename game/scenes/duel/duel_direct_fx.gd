extends "res://scenes/duel/duel_fx_layer.gd"
## Ataque directo moderno (va con LauncherSettings.attack_style; no existe en el original; solo
## Yugi): la carta se viene encima, la pantalla se parte como un cristal y se sacude el recuadro
## de LP de quien lo recibe. El golpe que acaba el duelo rompe toda la pantalla, mas despacio.
##
## La postura de la carta la lleva duel_attack_fx.gd, que es su padre; aqui se dibuja por encima
## de los paneles, para que el cristal tambien los parta.

const RED := Color(1.0, 0.25, 0.1)
const AMBER := Color(1.0, 0.75, 0.3)
const SCREEN := Rect2(0, 0, 800, 600)
const FAR_SIDE := Rect2(230, 0, 570, 300)      # lado de Yugi en la mesa
const TIME := 1.0                # vida del cristal
const SLOW := 2.4                # veces mas lento en el golpe final
const OPEN := 0.09               # lo que tardan las grietas en llegar al borde
const SPOKES := 17
const RINGS := [0.0, 0.07, 0.16, 0.29, 0.47, 0.72, 1.0]
const NUMBER_AT := [Vector2(525, 505), Vector2(525, 165)]
## Cada trozo enseña la pantalla algo desplazada; COLOR lleva el desplazamiento y el brillo.
const GLASS := """shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float power = 1.0;
varying vec4 piece;
void vertex() { piece = COLOR; }
void fragment() {
	vec3 c = texture(screen, SCREEN_UV + (piece.rg - vec2(0.5)) * 0.10 * power).rgb;
	vec3 lit = c * (0.72 + piece.b * 0.5) + vec3(0.10, 0.13, 0.18) * piece.b * piece.b * piece.b;
	COLOR = vec4(mix(c, lit, power), 1.0);
}
"""

## Carta en pantalla: quad, texture, tone, trail, rush (0-1). Vacia si no hay.
var card := {}
var life: DuelLifePoints
var level := 1.0                   # fuerza del temblor elegida en los ajustes

var _hit := {}                     # p (quien lo recibe), final, at, reach, flat, shift, tone, clip, seed, age
var _rings: Array = []             # [anillo][radio] -> punto en pantalla
var _mesh := PackedVector2Array()
var _tones := PackedColorArray()
var _warn := 0.0                   # bordes de color, 0-1
var _warn_p := 0
var _number := {}                  # p, amount, power
var _pane: Node2D
var _cracks: Node2D
var _top: Node2D


func _init() -> void:
	super()
	name = "DirectFx"
	z_index = 95                   # sobre la mesa y los paneles; bajo los retratos (110)
	z_as_relative = false
	_pane = _layer(_draw_pane, false)
	var glass := Shader.new()
	glass.code = GLASS
	_pane.material = ShaderMaterial.new()
	_pane.material.shader = glass
	_cracks = _layer(_draw_cracks, true)
	_top = _layer(_draw_top, false)
	_pane.hide()


func setup(visual: Node2D, shown_life: DuelLifePoints) -> void:
	_visual = visual
	life = shown_life
	reset()


func reset() -> void:
	card = {}
	_hit = {}
	_number = {}
	_warn = 0.0
	_pane.hide()
	_refresh()


func busy() -> bool:
	return not card.is_empty() or not _hit.is_empty() or not _number.is_empty() or _warn > 0.0


func _refresh() -> void:
	super()
	_cracks.queue_redraw()
	_top.queue_redraw()


## Veces que se frena todo mientras dura el golpe final.
func pace() -> float:
	return SLOW if not _hit.is_empty() and _hit["final"] else 1.0


## `p`: quien recibe el golpe; `tint`: color de las grietas cuando golpea una familia de monstruos.
func strike(p: int, final: bool, tint := Color(0, 0, 0, 0)) -> void:
	_hit = {"p": p, "final": final, "age": 0.0, "seed": randi(), "flat": 1.0, "clip": SCREEN, "tone": tint if tint.a > 0.0 else RED if p == 0 else AMBER}
	if final: _hit.merge({"at": Vector2(505, 330 if p == 0 else 250), "reach": 760.0, "shift": 1.5})
	elif p == 0: _hit.merge({"at": Vector2(505, 372), "reach": 520.0, "shift": 1.0})
	else: _hit.merge({"at": Vector2(525, 92), "reach": 300.0, "shift": 0.9, "flat": 0.62, "clip": FAR_SIDE}, true)
	_shatter()
	_pane.show()
	_pane.queue_redraw()


func _process(delta: float) -> void:
	if _visual == null: return
	delta = NativeClock.ticks(delta) / NativeClock.HZ
	if not _hit.is_empty():
		_hit["age"] += delta / pace()
		if _hit["age"] >= TIME:
			_hit = {}
			_pane.hide()
		else: _pane.material.set_shader_parameter("power", _power())
	var warn := 0.0
	if not _hit.is_empty():
		warn = _alarm()
		_warn_p = _hit["p"]
	elif not card.is_empty() and int(card["p"]) == 1:
		warn = 0.8 * float(card["rush"])
		_warn_p = 0
	_warn = move_toward(_warn, warn, delta * 5.0)
	_count(delta)
	if busy() or _drawn: _refresh()


## La cifra del golpe sale con el impacto y baja con los LP; sustituye a la original.
func _count(delta: float) -> void:
	var active: Dictionary = _visual.active
	if active.get("mode", "") == "lp_total" and active.get("modern_number", false) and int(active["remaining_amount"]) != 0:
		_number = {"p": int(active["p"]), "amount": int(active["remaining_amount"]), "power": 1.0, "age": 1.0}
		return
	for p: int in _visual._lp_number:
		var entry: Dictionary = _visual._lp_number[p]
		if not entry.get("modern", false): continue
		_number = {"p": p, "amount": int(entry["amount"]), "power": 1.0, "age": float(_number.get("age", 0.0)) + delta}
		return
	if _number.is_empty(): return
	_number["power"] -= delta * 5.0
	if _number["power"] <= 0.0: _number = {}


## Cristal entero al principio; se apaga en el ultimo tramo.
func _power() -> float:
	return _fade(_hit["age"], TIME, 0.45)


## Color de los bordes con el golpe.
func _alarm() -> float:
	return _power()


func _number_at(p: int) -> Vector2:
	return NUMBER_AT[p]


# --- cristal -----------------------------------------------------------------------------------

func _inside(at: Vector2) -> Vector2:
	var clip: Rect2 = _hit["clip"]
	return at.clamp(clip.position, clip.end)


func _web_point(angle: float, reach: float) -> Vector2:
	return _hit["at"] + Vector2.from_angle(angle) * Vector2(1.0, _hit["flat"]) * reach * float(_hit["reach"])


## Radios y anillos irregulares desde el golpe; el cristal se parte entre ellos.
func _shatter() -> void:
	_rng.seed = _hit["seed"]
	_rings.clear()
	_mesh.clear()
	_tones.clear()
	var base: Array = []
	for i in SPOKES: base.append(i * TAU / SPOKES + _rng.randf_range(-0.13, 0.13))
	for reach: float in RINGS:
		var ring: Array = []
		for i in SPOKES: ring.append(_web_point(base[i] + _rng.randf_range(-0.05, 0.05), reach * _rng.randf_range(0.82, 1.16)))
		_rings.append(ring)
	for r in RINGS.size() - 1:
		var power := float(_hit["shift"]) * (1.0 - float(r) / RINGS.size())
		for i in SPOKES:
			var j := (i + 1) % SPOKES
			var corners := [_rings[r][i], _rings[r + 1][i], _rings[r + 1][j], _rings[r][j]]
			for shard: Array in ([[0, 1, 2], [0, 2, 3]] if _rng.randf() < 0.5 else [[0, 1, 3], [1, 2, 3]]):
				var tone := Color(0.5 + _rng.randf_range(-0.5, 0.5) * power, 0.5 + _rng.randf_range(-0.5, 0.5) * power, lerpf(0.4, _rng.randf(), minf(power, 1.0)))
				if r > 3 and _rng.randf() < 0.25: continue
				var points := PackedVector2Array()
				for n: int in shard: points.append(_inside(corners[n]))
				if absf((points[1] - points[0]).cross(points[2] - points[0])) < 1.0: continue
				_mesh.append_array(points)
				_tones.append_array([tone, tone, tone])


func _draw_pane() -> void:
	if _hit.is_empty() or _mesh.is_empty(): return
	RenderingServer.canvas_item_add_triangle_array(_pane.get_canvas_item(), PackedInt32Array(range(_mesh.size())), _mesh, _tones)


func _crack(a: Vector2, b: Vector2, power: float, wide: float) -> void:
	a = _inside(a)
	b = _inside(b)
	if a.distance_to(b) < 1.0: return
	_cracks.draw_line(a, b, Color(_hit["tone"], 0.16 * power), wide * 4.0, true)
	_cracks.draw_line(a, b, Color(0.85, 0.93, 1.0, 0.75 * power), wide * 0.8, true)


func _draw_cracks() -> void:
	if _hit.is_empty(): return
	var power := _power()
	var age: float = _hit["age"]
	var front := clampf(age / OPEN, 0.0, 1.0) * RINGS.size()
	_rng.seed = int(_hit["seed"]) + 9
	for r in RINGS.size() - 1:
		var left := 1.0 - 0.75 * float(r) / RINGS.size()
		for i in SPOKES:
			var joined := r > 0 and _rng.randf() < 0.82 - 0.1 * r
			if r > front: continue
			_crack(_rings[r][i], _rings[r + 1][i], left * power, 1.5 * left + 0.3)
			if joined: _crack(_rings[r][i], _rings[r][(i + 1) % SPOKES], left * 0.9 * power, 1.1 * left + 0.3)
	# Esquirlas que se desprenden y caen.
	for i in 46:
		var at := _web_point(_rng.randf() * TAU, _rng.randf_range(0.2, 1.0) * (0.75 + 0.35 * ease(age / TIME, 0.4)))
		var size := _rng.randf_range(2, 8)
		var turn := _rng.randf() * TAU + age * _rng.randf_range(-6, 6)
		_sliver(_inside(at + Vector2(0, 150.0 * age * age)), size, turn, power)


func _sliver(spot: Vector2, size: float, turn: float, power: float) -> void:
	_blend(_cracks, [spot + Vector2.from_angle(turn) * size, spot + Vector2.from_angle(turn + 2.3) * size, spot + Vector2.from_angle(turn + 4.0) * size * 0.6],
		[Color(1, 1, 1, 0.9 * power), Color(0.7, 0.85, 1, 0.5 * power), Color(_hit["tone"], 0.4 * power)])


# --- carta, bordes, LP y cifra -----------------------------------------------------------------

func _draw() -> void:
	var dark := 0.35 * float(card.get("rush", 0.0))
	if not _hit.is_empty(): dark = maxf(dark, (0.62 if _hit["final"] else 0.2) * _power())
	if dark > 0.0: draw_rect(SCREEN.grow(20), Color(0.02, 0.0, 0.03, dark))


func _draw_light() -> void:
	if card.is_empty(): return
	var quad: PackedVector2Array = card["quad"]
	var tone: Color = card["tone"]
	var rush: float = card["rush"]
	var middle := _middle(quad)
	_blob(_light, middle, Vector2(420, 460) * quad[0].distance_to(quad[3]) / 330.0, Color(tone, 0.8 * rush))
	if int(card["p"]) == 0: return
	# Lineas de velocidad solo cuando viene hacia el jugador.
	_rng.seed = 3 + int(_visual.visual_tick / 2)
	for i in 46:
		var way := Vector2.from_angle(_rng.randf() * TAU)
		var near := _rng.randf_range(130, 260)
		var far := near + _rng.randf_range(90, 300)
		var side := way.orthogonal() * far * _rng.randf_range(0.004, 0.018)
		var end := middle + way * far
		if end.x < 225.0: continue
		_blend(_light, [middle + way * near, end + side, end - side], [Color(tone, 0), Color(1, 0.7, 0.5, 0.5 * rush * rush), Color(tone, 0.5 * rush * rush)])


func _draw_face() -> void:
	if card.is_empty(): return
	var quad: PackedVector2Array = card["quad"]
	var tone: Color = card["tone"]
	var trail: Array = card["trail"]
	for i in trail.size(): Paint.card(_face, trail[i], card["texture"], Color(tone.lightened(0.3), 0.03 + 0.2 * float(i + 1) / trail.size()))
	Paint.shade(_face, quad, Vector2(6, 14), 0.7)
	Paint.glow(_face, quad, tone, 1.3)
	Paint.card(_face, quad, card["texture"])
	Paint.glow(_face, quad, tone, 0.3)


func _draw_shine() -> void:
	if _hit.is_empty(): return
	var flash := _fade(_hit["age"], 0.4) * (0.8 if _hit["final"] else 0.55)
	if flash <= 0.0: return
	_blob(_shine, _hit["at"], Vector2(420, 420) * flash, Color(1, 0.75, 0.6, 0.9))
	_blob(_shine, _hit["at"], Vector2(150, 150) * flash, Color.WHITE)


func _draw_top() -> void:
	if _warn > 0.0: _draw_edges()
	if not _hit.is_empty() and life != null and life.modern and life.visible: _draw_life()
	if not _number.is_empty(): _draw_number()


func _draw_edges() -> void:
	var tone := Color(0.95, 0.05, 0.03) if _warn_p == 0 else Color(1.0, 0.62, 0.15)
	var power := _warn * (0.55 if not _hit.is_empty() and _hit["final"] else 0.42)
	for band: Array in [[170.0, 0.28], [95.0, 0.36], [38.0, 0.45]]:
		var on := Color(tone, power * float(band[1]))
		var off := Color(tone, 0)
		var deep: float = band[0]
		var tones := [on, on, off, off]
		_blend(_top, [Vector2(0, 0), Vector2(800, 0), Vector2(800, deep), Vector2(0, deep)], tones)
		# El golpe a Yugi solo enciende su lado.
		if _warn_p == 1: continue
		_blend(_top, [Vector2(0, 600), Vector2(800, 600), Vector2(800, 600 - deep), Vector2(0, 600 - deep)], tones)
		_blend(_top, [Vector2(0, 0), Vector2(0, 600), Vector2(deep, 600), Vector2(deep, 0)], tones)
		_blend(_top, [Vector2(800, 0), Vector2(800, 600), Vector2(800 - deep, 600), Vector2(800 - deep, 0)], tones)


func _draw_life() -> void:
	var p: int = _hit["p"]
	var age: float = _hit["age"]
	var left := _fade(age, 0.75)
	if left <= 0.0: return
	var force := left * left * level * (1.6 if _hit["final"] else 1.0)
	var shift := Vector2(sin(age * 70.0) * 9.0, cos(age * 57.0) * 6.0) * force
	var size := Vector2.ONE * (Art.COMPACT if life.compact else 1.0)
	var middle: Vector2 = Art.LIFE_AT[p] + Vector2(Art.LIFE_SIZE.x * size.x, Art.LIFE_SIZE.y) / 2.0
	for way: float in [-1.6, 1.6]:
		_top.draw_set_transform(middle + shift * way * 1.6, 0.05 * force, size)
		_top.draw_rect(Rect2(-Art.LIFE_SIZE / 2.0, Art.LIFE_SIZE), Color(1, 0.2, 0.1, 0.22 * left))
	_top.draw_set_transform(middle + shift, 0.045 * sin(age * 48.0) * force, size)
	Art.life_box(_top, -Art.LIFE_SIZE / 2.0, p, life._lp[p], LauncherSettings.portraits, Color(1, 0.3, 0.2, 0.9 * left), life.marks_for(p))
	_top.draw_set_transform(Vector2.ZERO)


func _draw_number() -> void:
	var text := "−%d" % absi(int(_number["amount"]))
	var pop := 1.0 + 0.7 * _fade(_number["age"], 0.16)
	var power: float = _number["power"]
	var p: int = _number["p"]
	var font := Art.font()
	var width := Art._width(font, text, 54)
	_top.draw_set_transform(_number_at(p) - Vector2(0, 18), 0.0, Vector2(pop, pop))
	var at := Vector2(-width / 2.0, 18)
	_top.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 54, 12, Color(0.12, 0, 0.02, 0.95 * power))
	_top.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 54, Color(1, 0.36, 0.24, power) if p == 0 else Color(1, 0.82, 0.3, power))
	_top.draw_set_transform(Vector2.ZERO)
