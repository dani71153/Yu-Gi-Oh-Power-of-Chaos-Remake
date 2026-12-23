extends "res://scenes/duel/duel_attack_star.gd"
## Golpes por familias (amplia duel_attack_star.gd; es la capa que se crea). La carta embiste como
## siempre y el golpe cambia segun el tipo del monstruo; las estrellas de STARS van antes.
##
## Sombra (demonios y zombis): un charco y garras que aprietan la carta. Hechizo (lanzadores y
## hadas): un circulo y un orbe. Tajo (guerreros): un corte plateado. Garra (bestias, dinosaurios y
## reptiles): tres zarpazos. La carta destruida se rompe a la manera de cada uno.

## type_id de CardDB -> familia
const FAMILIES := {3: "som", 2: "som", 18: "hec", 17: "hec", 15: "taj", 12: "taj", 11: "gar", 9: "gar", 20: "gar"}
const TONES := {"som": Color(0.62, 0.3, 1.0), "hec": Color(0.42, 0.55, 1.0), "taj": Color(0.85, 0.9, 1.0), "gar": Color(1.0, 0.68, 0.3)}
const FAMILY_SPAN := 1.1            # segundos de la carta rota
const PACE := 1.4                   # los golpes por familias, mas lentos que el reloj del duelo
const SIZE := 1.5                   # y mas grandes que la casilla
const STEEL_TONES := [Color(0.55, 0.7, 1.0, 0.4), Color(0.85, 0.92, 1.0, 0.9), Color.WHITE]
const STEEL_PATH := Vector2(-118, 68)
const CLAW := Vector2(-40, 66)      # recorrido de cada zarpazo
const RANGED := ["som", "hec"]      # atacan desde su casilla
const MELEE := ["taj", "gar"]       # embisten y se paran antes del rival
const TRAVEL := 13                  # tics que tarda el golpe a distancia en llegar
const GLOOM := Color(0.06, 0.01, 0.1)


func _kind_of(card: int) -> String:
	var star := super(card)
	if star != "": return star
	return FAMILIES.get(int(CardDB.by_id(card).get("type_id", 0)), "")


func _tone_of(card: int) -> Color:
	return super(card) if STARS.has(card) else TONES[_kind_of(card)]


func ranged(card: int) -> bool:
	return style != "off" and _kind_of(card) in RANGED


func melee(card: int) -> bool:
	return style != "off" and _kind_of(card) in MELEE


func ticks(card: int, target: int) -> int:
	var own := super(card, target)
	return own if own > 0 or not ranged(card) else TRAVEL


func gritty(card: int) -> bool:
	return _kind_of(card) == "gar"


func sever(quad: PackedVector2Array, card: int, fallen: bool) -> void:
	super(quad, card, fallen)
	if _it["kind"] == "taj": _it["halves"] = _split(quad, STEEL_PATH)


func _span() -> float:
	return super() if _it["kind"] == "reap" else FAMILY_SPAN


func _ending() -> float:
	return super() if _it["kind"] == "reap" else (FAMILY_SPAN if _it.has("rest") else 0.6) * PACE


## Fuerza del golpe: 1 si rompe la carta, menos contra el escudo o si el atacante cae.
func _might() -> float:
	return SIZE * {"cut": 1.0, "direct": 1.1, "held": 0.6, "lost": 0.6}.get(_it["how"], 1.0)


## Segundos de golpe a su ritmo.
func _age() -> float:
	return float(_it["go"]) / PACE


# --- dibujo ------------------------------------------------------------------------------------

func _draw_light() -> void:
	if _it.is_empty() or _it["kind"] == "reap":
		super()
		return
	var tone: Color = _it["tone"]
	match str(_it["step"]):
		"lunge": _blob(_light, _it["prey"], Vector2(160, 130) * float(_it["near"]), Color(tone, 0.45 * float(_it["f"])))
		"blow": _blob(_light, _it["hit"], Vector2(220, 180) * float(_it["near"]) * _might(), Color(tone, 0.7 * _fade(_age(), 0.55)))


func _draw_face() -> void:
	if _it.is_empty() or _it["kind"] == "reap":
		super()
		return
	var step := str(_it["step"])
	if step == "lunge":
		_draw_lunge()
		return
	if step != "blow": return
	match str(_it["kind"]):
		"som": _draw_gloom()
		"hec": _draw_spell()
		"taj": _draw_steel()
		"gar": _draw_claws()


func _draw_shine() -> void:
	if _it.is_empty() or _it["kind"] == "reap":
		super()
		return
	if _it["step"] != "blow": return
	var go := _age()
	var hit: Vector2 = _it["hit"]
	var near: float = _it["near"] * _might()
	match str(_it["kind"]):
		"som": _sparks_from(hit, Vector2(0, -1), go / 0.6, 18, 70.0 * near)
		"hec":
			_rays(hit, 14, 60.0 * near, 140.0 * near, go / 0.35)
			_motes_at(hit, 70.0 * near, 120.0 * near, 26, smoothstep(0.05, 0.2, go) * (1.0 - smoothstep(0.45, 0.8, go)))
		"taj":
			_draw_slash(hit, near, smoothstep(-0.02, 0.04, go), 1.0 - smoothstep(0.1, 0.28, go), STEEL_TONES, STEEL_PATH)
			_sparks_from(hit, STEEL_PATH.normalized(), go / 0.4, 26, 110.0 * near)
		"gar":
			for i in 3: _draw_rip(hit + Vector2((i - 1) * 24.0, absf(i - 1) * 6.0) * near, near, smoothstep(0.04 * i - 0.01, 0.04 * i + 0.05, go), 1.0 - smoothstep(0.2, 0.42, go))
			_sparks_from(hit, Vector2(-0.4, 1), go / 0.45, 24, 100.0 * near)


## Antes del choque, mientras la carta embiste.
func _draw_lunge() -> void:
	var f: float = _it["f"]
	var prey: Vector2 = _it["prey"]
	var near: float = _it["near"] * SIZE
	var tone: Color = _it["tone"]
	match str(_it["kind"]):
		"som":
			# La sombra sale de la carta, cruza la mesa y abre el charco al llegar.
			_draw_crawl(_spot(_it["at"]), prey, smoothstep(0.0, 0.75, f), near)
			if not _it["direct"]: _draw_pool(prey, near * smoothstep(0.55, 1.0, f), smoothstep(0.55, 1.0, f))
		"hec":
			# Se abre el circulo ante la carta y el orbe vuela hasta el rival.
			var front := _attacker_front()
			_draw_rune_ring(front, 34.0 * smoothstep(0.0, 0.3, f), 0.9 * (1.0 - smoothstep(0.7, 1.0, f)), f * 4.0)
			var go := ease(smoothstep(0.25, 1.0, f), 1.6)
			var at := front.lerp(prey, go)
			for k in 6: _blob(_face, front.lerp(prey, maxf(go - 0.05 * k, 0.0)), Vector2(30, 30) * near * (1.0 - k * 0.13), Color(tone, 0.5 * smoothstep(0.25, 0.4, f) * (1.0 - k / 6.0)))
			_blob(_face, at, Vector2(44, 44) * near, Color(tone.lightened(0.3), smoothstep(0.1, 0.3, f)))
			_blob(_face, at, Vector2(18, 18) * near, Color(1, 1, 1, smoothstep(0.1, 0.3, f)))
		"taj":
			var quad: PackedVector2Array = attack._quad(attack._pose) if attack != null and attack._mode != "" else PackedVector2Array()
			if quad.size() == 4:
				var gleam := quad[0].lerp(quad[1], f).lerp(quad[3].lerp(quad[2], f), f)
				_blob(_face, gleam, Vector2(40, 40), Color(1, 1, 1, sin(f * PI)))
		"gar": _dust(_attacker_front(), Vector2(40, 26), f, 12, 30, Color(0.62, 0.52, 0.4, 0.5))


## Sombra que repta por la mesa de `from` a `to`; `f` es lo recorrido.
func _draw_crawl(from: Vector2, to: Vector2, f: float, near: float) -> void:
	if f <= 0.01: return
	var way := to - from
	var side := way.orthogonal().normalized()
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for k in 21:
		var t := f * k / 20.0
		var at := from + way * t + side * 6.0 * near * sin(t * 9.0 + _time * 6.0)
		var wide := 13.0 * near * (0.45 + 0.55 * sin(clampf(k / 20.0, 0.0, 1.0) * PI * 0.5 + 0.5))
		left.append(at + side * wide)
		right.append(at - side * wide)
	right.reverse()
	var shape := left + right
	if Geometry2D.triangulate_polygon(shape).is_empty(): return
	_face.draw_colored_polygon(shape, Color(GLOOM, 0.8))
	_face.draw_polyline(left, Color(_it["tone"], 0.8), 1.6, true)
	right.reverse()
	_face.draw_polyline(right, Color(_it["tone"], 0.8), 1.6, true)


func _attacker_front() -> Vector2:
	if attack == null or attack._mode == "": return _it["prey"]
	var quad: PackedVector2Array = attack._quad(attack._pose)
	return (quad[0] + quad[1]) / 2.0


## Trozos de la carta: rejilla de `cols` x `rows` en fracciones.
static func _cells(cols: int, rows: int) -> Array:
	var out := []
	for y in rows:
		for x in cols:
			out.append([Vector2(x, y) / Vector2(cols, rows), Vector2(x + 1, y) / Vector2(cols, rows), Vector2(x + 1, y + 1) / Vector2(cols, rows), Vector2(x, y + 1) / Vector2(cols, rows)])
	return out


# --- Sombra ------------------------------------------------------------------------------------

func _draw_pool(at: Vector2, near: float, alpha: float) -> void:
	if alpha <= 0.0 or near <= 0.01: return
	var points := PackedVector2Array()
	for i in 40: points.append(at + Vector2(cos(i * TAU / 40) * 58.0, sin(i * TAU / 40) * 20.0) * near + Vector2(0, 8.0 * near))
	_face.draw_colored_polygon(points, Color(GLOOM, 0.5 * alpha))
	points.append(points[0])
	_face.draw_polyline(points, Color(_it["tone"], 0.7 * alpha), 2.0, true)


## Garra de humo: sale del charco, se dobla y clava la punta en `tip`.
func _talon(base: Vector2, tip: Vector2, wide: float, alpha: float) -> void:
	var out := signf(base.x - tip.x)
	var bend := Vector2(base.x + out * 4.0 * wide / 8.0, tip.y - 14.0 * wide / 8.0)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for k in 14:
		var t := k / 13.0
		var at := base.lerp(bend, t).lerp(bend.lerp(tip, t), t)
		var next := base.lerp(bend, minf(t + 0.05, 1.0)).lerp(bend.lerp(tip, minf(t + 0.05, 1.0)), minf(t + 0.05, 1.0))
		var side := (next - at).normalized().orthogonal() * wide * pow(1.0 - t, 0.7)
		left.append(at + side)
		right.append(at - side)
	right.reverse()
	var shape := left + right
	if Geometry2D.triangulate_polygon(shape).is_empty(): return
	var colors := PackedColorArray()
	for i in shape.size():
		var t := float(mini(i, shape.size() - 1 - i)) / (shape.size() / 2.0)
		colors.append(Color(Color(0.45, 0.18, 0.72).lerp(Color(0.1, 0.02, 0.16), t), alpha))
	var rim := shape.duplicate()
	rim.append(rim[0])
	_face.draw_polyline(rim, Color(_it["tone"], 0.3 * alpha), 6.0, true)
	_face.draw_polygon(shape, colors)
	shape.append(shape[0])
	_face.draw_polyline(shape, Color(Color(_it["tone"]).lightened(0.35), alpha), 1.4, true)


func _draw_gloom() -> void:
	var go := _age()
	var hit: Vector2 = _it["hit"]
	var near: float = _it["near"] * _might()
	var rise := smoothstep(0.0, 0.12, go)
	var grip := smoothstep(0.1, 0.22, go)
	var gone := 1.0 - smoothstep(0.45, 0.7, go)
	_draw_pool(hit, near * (1.0 - 0.6 * smoothstep(0.5, 0.8, go)), 1.0 - smoothstep(0.55, 0.8, go))
	if _it.has("rest"):
		# Los trozos se hunden hacia el centro del charco y se apagan.
		var quad: PackedVector2Array = _it["rest"]
		var sink := smoothstep(0.22, 0.7, go)
		_rng.seed = _it["seed"]
		for cell: Array in _cells(4, 3):
			var hub: Vector2 = (cell[0] + cell[2]) / 2.0
			var toward: Vector2 = (_middle(quad) - _on_card(quad, hub)) * sink * 0.8 + Vector2(0, 18.0 * near * sink)
			var tint := Color(Color.WHITE.lerp(Color(0.35, 0.15, 0.5), sink), 1.0 - smoothstep(0.5, 0.75, go))
			_piece(quad, cell, _it["front"], toward + Vector2(_rng.randf_range(-3, 3), _rng.randf_range(-3, 3)) * sink * near, _rng.randf_range(-0.6, 0.6) * sink, tint)
	# Seis garras alrededor; las de fuera son las mas altas.
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		var row := i / 2
		var base := hit + Vector2(side * (46.0 - row * 8.0), 14.0 - row * 2.0) * near
		var tip := hit + Vector2(side * lerpf(30.0, 12.0 - row * 3.0, grip), lerpf(-6.0, -(34.0 - row * 13.0), rise)) * near
		_talon(base, base.lerp(tip, rise), 9.0 * near, rise * gone)


# --- Hechizo -----------------------------------------------------------------------------------

func _rays(at: Vector2, count: int, start: float, reach: float, t: float) -> void:
	if t <= 0.0 or t >= 1.0: return
	_rng.seed = int(_it["seed"]) + 5
	for i in count:
		var way := Vector2.from_angle(i * TAU / count + _rng.randf_range(-0.15, 0.15))
		var long := lerpf(start, reach, _rng.randf()) * ease(t, 0.4)
		_shine.draw_line(at + way * start * 0.5, at + way * long, Color(Color(_it["tone"]).lightened(0.5), 1.0 - t), 1.6, true)


func _motes_at(at: Vector2, radius: float, tall: float, count: int, power: float) -> void:
	if power <= 0.0: return
	_rng.seed = int(_it["seed"]) + 9
	for i in count:
		var spot := at + Vector2.from_angle(_rng.randf() * TAU) * radius * sqrt(_rng.randf())
		var life := fposmod(_rng.randf() + _time * _rng.randf_range(0.7, 1.5), 1.0)
		_spark(spot - Vector2(0, tall * life * 0.5), _rng.randf_range(5, 14), Color(_it["tone"], power * sin(life * PI)))


## Circulo de runas de pie ante el objetivo.
func _draw_rune_ring(at: Vector2, radius: float, alpha: float, turn: float) -> void:
	if alpha <= 0.0 or radius < 2.0: return
	var tone := Color(Color(_it["tone"]).lightened(0.25), alpha)
	for k: float in [1.0, 0.8]:
		var points := PackedVector2Array()
		for i in 49: points.append(at + Vector2(cos(i * TAU / 48), sin(i * TAU / 48) * 0.92) * radius * k)
		_face.draw_polyline(points, Color(tone, alpha * 0.2), 7.0, true)
		_face.draw_polyline(points, tone, 1.6, true)
	for start: float in [-PI / 2, PI / 2]:
		var star := PackedVector2Array()
		for i in 4: star.append(at + Vector2.from_angle(start + turn + i * TAU / 3) * radius * 0.8 * Vector2(1, 0.92))
		_face.draw_polyline(star, tone, 1.3, true)
	for i in 24:
		var a := turn * 0.5 + i * TAU / 24
		_face.draw_line(at + Vector2.from_angle(a) * radius * 0.84 * Vector2(1, 0.92), at + Vector2.from_angle(a + 0.05) * radius * 0.96 * Vector2(1, 0.92), tone, 1.4, true)


func _draw_spell() -> void:
	var go := _age()
	var hit: Vector2 = _it["hit"]
	var near: float = _it["near"] * _might()
	var tone: Color = _it["tone"]
	_draw_rune_ring(hit, 64.0 * near * ease(smoothstep(0.0, 0.12, go), 0.4), 1.0 - smoothstep(0.35, 0.6, go), go * 2.4)
	if _it.has("rest"):
		# Se deshace en trozos de luz que flotan hacia fuera.
		var quad: PackedVector2Array = _it["rest"]
		var drift := ease(smoothstep(0.14, 0.75, go), 0.5)
		_rng.seed = _it["seed"]
		for cell: Array in _cells(4, 3):
			var hub: Vector2 = (cell[0] + cell[2]) / 2.0
			var away := (_on_card(quad, hub) - _middle(quad)).normalized()
			var tint := Color(Color.WHITE.lerp(tone.lightened(0.5), smoothstep(0.05, 0.3, go)), 1.0 - smoothstep(0.4, 0.75, go))
			_piece(quad, cell, _it["front"], (away * _rng.randf_range(40, 80) + Vector2(0, -22)) * near * drift, _rng.randf_range(-1.2, 1.2) * drift, tint)
	var orb := 1.0 - smoothstep(0.04, 0.3, go)
	if orb > 0.0:
		_blob(_face, hit, Vector2(110, 110) * near * (1.4 - orb * 0.4), Color(tone, 0.8 * orb))
		_blob(_face, hit, Vector2(46, 46) * near, Color(1, 1, 1, orb))


# --- Tajo --------------------------------------------------------------------------------------

func _draw_steel() -> void:
	if not _it.has("rest"): return
	var go := _age()
	var near: float = _it["near"] * SIZE
	var quad: PackedVector2Array = _it["rest"]
	var apart := ease(smoothstep(0.12, 0.6, go), 0.4)
	for half: Array in _it["halves"]:
		var push: Vector2 = half[1] * 34.0 * near * apart + Vector2(0, 24.0 * near * apart * apart)
		_piece(quad, half[0], _it["front"], push, 0.5 * signf(half[1].y) * apart, Color(1, 1, 1, 1.0 - smoothstep(0.4, 0.75, go)))


# --- Garra -------------------------------------------------------------------------------------

## Un zarpazo: cuña de luz curvada que se abre de arriba abajo.
func _draw_rip(at: Vector2, near: float, shown: float, left: float) -> void:
	if shown <= 0.02 or left <= 0.0: return
	var way := CLAW * near
	var side := way.orthogonal().normalized()
	for layer: Array in [[7.0, Color(1.0, 0.45, 0.1, 0.45)], [3.6, Color(1.0, 0.85, 0.5, 0.95)], [1.4, Color.WHITE]]:
		var wide: float = layer[0] * near * (0.4 + 0.6 * left)
		var last := []
		for k in 17:
			var f := shown * k / 16.0
			var point := at - way * 0.5 + way * f + side * 10.0 * near * sin(f * PI)
			var now := [point + side * wide * sin(f * PI), point - side * wide * 0.4 * sin(f * PI)]
			var ink := Color(layer[1], float(layer[1].a) * left)
			if k > 0: _blend(_shine, [last[0], now[0], now[1], last[1]], [ink, ink, ink, ink])
			last = now


func _draw_claws() -> void:
	if not _it.has("rest"): return
	var go := _age()
	var near: float = _it["near"] * SIZE
	var quad: PackedVector2Array = _it["rest"]
	var fall := ease(smoothstep(0.16, 0.7, go), 0.5)
	# Tres cortes en diagonal: cuatro tiras que caen abriendose.
	var strips := [[Vector2(0, 0), Vector2(0.5, 0), Vector2(0, 0.55)], [Vector2(0.5, 0), Vector2(0.9, 0), Vector2(0, 0.95), Vector2(0, 0.55)],
		[Vector2(0.9, 0), Vector2(1, 0), Vector2(1, 0.35), Vector2(0.36, 1), Vector2(0, 1), Vector2(0, 0.95)], [Vector2(1, 0.35), Vector2(1, 1), Vector2(0.36, 1)]]
	for i in 4:
		var spread := (i - 1.5) * 15.0
		_piece(quad, strips[i], _it["front"], Vector2(spread, spread * 0.6 + 30.0 * fall) * near * fall, spread * 0.03 * fall, Color(1, 1, 1, 1.0 - smoothstep(0.45, 0.75, go)))
