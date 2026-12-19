extends "res://scenes/duel/duel_fx_layer.gd"
## Bordes de la mesa con vida mientras hay un terreno (LauncherSettings.field_ambient; no existe en
## el original; solo Yugi): hojas y briznas en Sogen y Forest, niebla en Yami, burbujas en Umi,
## nubes y viento en Mountain y arena en Wasteland. Va entre la mesa y las cartas, en la franja que
## queda fuera de las casillas, asi que nunca tapa nada.

const Nature := preload("res://scenes/duel/duel_nature.gd")
## Terrenos de duel_field_visual.gd (NAMES) con dibujo.
const FOREST := 1
const WASTELAND := 2
const MOUNTAIN := 3
const SOGEN := 4
const UMI := 5
const YAMI := 6
const CHANGE := 0.9                # lo que tarda en aparecer o irse
const LEFT := 252.0                # bordes de la mesa, en sus coordenadas
const RIGHT := 797.0
const TOP := 64.0
const BOTTOM := 546.0

var field: Node2D                  # duel_field_visual.gd
var _nature := Nature.new()
var _terrain := 0
var _power := 0.0
var _time := 0.0


func _init() -> void:
	super()
	name = "FieldAmbient"
	z_index = 0


func busy() -> bool:
	return _power > 0.0


func _process(delta: float) -> void:
	if field == null: return
	delta = NativeClock.ticks(delta) / NativeClock.HZ
	_time += delta
	var now: int = field.current_terrain
	# El de antes se va del todo y entra el nuevo.
	if now != _terrain and _power <= 0.0: _terrain = now
	_power = move_toward(_power, 1.0 if now == _terrain and _terrain in range(FOREST, YAMI + 1) else 0.0, delta / CHANGE)
	if busy() or _drawn: _refresh()


## Punto de la franja del lado `side`: `f` 0 = borde de la pantalla, 1 = junto a las casillas.
func _edge(side: int, f: float, y: float) -> Vector2:
	var x := 325.0 if side == 0 else 725.0
	var a := DuelCamera.project(Vector2(x, 60))
	var b := DuelCamera.project(Vector2(x, 540))
	return Vector2(lerpf(232.0 if side == 0 else 798.0, lerpf(a.x, b.x, (y - a.y) / (b.y - a.y)), f), y)


func _fog(count: int, deep: float, small: float, large: float, flat: float, tone: Color, seed_at: int) -> void:
	_rng.seed = seed_at
	for side in 2:
		for i in count:
			var size := _rng.randf_range(small, large)
			var turn := _rng.randf() * TAU
			var f := _rng.randf_range(-0.15, deep) + 0.1 * sin(_time * 0.35 + turn)
			var y := _rng.randf_range(20, 600) + 16.0 * sin(_time * 0.27 + turn * 2.0)
			_blob(_face, _edge(side, f, y), Vector2(size, size * flat), Color(tone, tone.a * _power * (0.75 + 0.25 * sin(_time * 0.6 + turn))))


## Motas que suben o bajan sin parar: `pace` pantallas por segundo, negativo = hacia arriba.
func _drift(count: int, deep: float, small: float, large: float, pace: float, seed_at: int, painter: Callable) -> void:
	_rng.seed = seed_at
	for side in 2:
		for i in count:
			var f := _rng.randf_range(0.02, deep)
			var size := _rng.randf_range(small, large)
			var turn := _rng.randf() * TAU
			var life := fposmod(_rng.randf() + _time * pace * _rng.randf_range(0.7, 1.35), 1.0)
			var y := lerpf(-12.0, 612.0, life)
			painter.call(_edge(side, f, y), size, turn, minf(minf(life, 1.0 - life) / 0.08, 1.0) * _power, i)


func _grass(tones: Array, tall: float) -> void:
	_rng.seed = 21
	for side in 2:
		for i in 70:
			var v := clampf((_rng.randi() % 9 + 0.5) / 9.0 + _rng.randfn(0.0, 0.016), 0.0, 1.0)
			var foot := DuelCamera.project(Vector2(LEFT if side == 0 else RIGHT, lerpf(TOP, BOTTOM, v))) + Vector2(_rng.randf_range(-3, 3), 3)
			var wind := sin(_time * 1.5 + foot.y * 0.02) * 4.0 + sin(_time * 3.1 + i) * 1.2
			_nature.blade(foot, _rng.randf_range(9, 26) * tall * _power, _rng.randf_range(4, 13) + wind, (tones[i % 3] as Color).lightened(_rng.randf_range(0.0, 0.25)), 0.9)


func _leaves(tones: Array) -> void:
	_drift(9, 0.85, 6.0, 11.0, 0.085, 22, func(at: Vector2, size: float, turn: float, alpha: float, i: int) -> void:
		var sway := sin(_time * 1.1 + turn)
		_nature.leaf(at + Vector2(sway * 13.0, 0), size, turn + sway * 0.9 + _time * 0.35, sin(_time * 1.7 + turn * 3.0), tones[i % 3], 0.95 * alpha))


## Rachas que cruzan la franja de vez en cuando.
func _winds(count: int, high: float, tone: Color, alpha: float, curls: bool) -> void:
	for side in 2:
		for i in count:
			var beat := _time * 0.22 + i * 0.37 + side * 0.5
			var life := fposmod(beat, 1.0) / 0.55
			if life >= 1.0: continue
			_rng.seed = int(beat) * 31 + i * 7 + side
			var at := _edge(side, 0.04, _rng.randf_range(50, 560))
			if side == 1: at.x -= 70.0
			_nature.gust(at + Vector2(14.0 * life, 0), 60.0, high, tone, alpha * _power, curls and i % 2 == 0, maxf(life * 1.5 - 0.5, 0.0), minf(life * 1.5, 1.0))


func _draw_face() -> void:
	if _power <= 0.0: return
	match _terrain:
		SOGEN:
			_grass(Nature.SOGEN, 1.0)
			_winds(3, 3.0, Color(1.0, 1.0, 0.8), 0.4, true)
			_leaves(Nature.SOGEN)
		FOREST:
			_grass(Nature.FOREST, 0.6)
			_leaves(Nature.FOREST)
			# Luciernagas.
			_rng.seed = 23
			for side in 2:
				for i in 10:
					var turn := _rng.randf() * TAU
					var at := _edge(side, _rng.randf_range(0.0, 0.9), _rng.randf_range(20, 580)) + Vector2(sin(_time * 0.7 + turn), cos(_time * 0.5 + turn * 2.0)) * 12.0
					var size := _rng.randf_range(9, 22)
					var glow := pow(maxf(sin(_time * 1.3 + turn * 3.0), 0.0), 2.0) * _power
					_blob(_face, at, Vector2(size, size), Color(0.8, 1.0, 0.35, glow))
					_face.draw_circle(at, size * 0.09, Color(1, 1, 0.9, glow))
		YAMI:
			_fog(44, 0.6, 70.0, 170.0, 0.7, Color(0.34, 0.1, 0.62, 0.15), 24)
			_fog(12, 0.6, 40.0, 100.0, 0.6, Color(0.6, 0.25, 1.0, 0.15), 25)
			_drift(15, 0.9, 5.0, 14.0, -0.05, 26, func(at: Vector2, size: float, turn: float, alpha: float, _i: int) -> void:
				var glow := alpha * (0.55 + 0.45 * sin(_time * 2.0 + turn))
				_blob(_face, at + Vector2(sin(_time + turn) * 5.0, 0), Vector2(size, size), Color(0.78, 0.45, 1.0, glow))
				_face.draw_circle(at + Vector2(sin(_time + turn) * 5.0, 0), size * 0.09, Color(1, 0.95, 1, glow)))
		UMI:
			_fog(24, 0.6, 70.0, 160.0, 0.5, Color(0.1, 0.5, 0.8, 0.12), 27)
			_drift(16, 0.85, 2.0, 7.5, -0.07, 28, func(at: Vector2, size: float, turn: float, alpha: float, _i: int) -> void:
				at.x += sin(_time * 1.8 + turn) * 4.0
				_blob(_face, at, Vector2(size, size) * 4.0, Color(0.2, 0.7, 1.0, 0.2 * alpha))
				_face.draw_circle(at, size, Color(0.5, 0.9, 1.0, 0.16 * alpha))
				_face.draw_arc(at, size, 0, TAU, 20, Color(0.75, 0.96, 1.0, 0.85 * alpha), 1.1, true)
				_face.draw_circle(at - Vector2(0.35, 0.4) * size, size * 0.2, Color(1, 1, 1, 0.95 * alpha)))
		MOUNTAIN:
			_fog(48, 0.65, 90.0, 190.0, 0.35, Color(0.78, 0.86, 0.95, 0.11), 29)
			_winds(5, 4.0, Color(0.85, 0.95, 1.0), 0.65, true)
			_drift(12, 0.9, 0.8, 2.0, 0.1, 30, func(at: Vector2, size: float, turn: float, alpha: float, _i: int) -> void:
				_face.draw_circle(at + Vector2(sin(_time * 1.2 + turn) * 14.0, 0), size, Color(0.9, 0.96, 1.0, 0.8 * alpha)))
		WASTELAND:
			_fog(28, 0.55, 80.0, 170.0, 0.3, Color(0.85, 0.6, 0.3, 0.13), 31)
			_rng.seed = 32
			for side in 2:
				for i in 90:
					var life := fposmod(_rng.randf() + _time * _rng.randf_range(0.12, 0.4), 1.0)
					var at := _edge(side, life * 0.92, _rng.randf_range(10, 595) - 14.0 * life)
					var long := _rng.randf_range(2, 11)
					_face.draw_line(at, at + Vector2(long, -long * 0.18), Color(1.0, 0.82, 0.5, _rng.randf_range(0.25, 0.85) * sin(life * PI) * _power), _rng.randf_range(0.7, 1.5))
			_winds(4, 3.0, Color(1.0, 0.8, 0.5), 0.5, false)
	_nature.paint(_face)
