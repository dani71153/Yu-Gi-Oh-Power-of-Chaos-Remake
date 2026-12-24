extends "res://scenes/duel/duel_spell_families.gd"
## Magias y trampas por familias en el juego de Kaiba (Pen de Kaiba). De momento, Stop Defense y
## Block Attack (K17): romper la guardia o levantarla. Las demas se dibujan como en Yugi.

const Digital := preload("res://scenes/duel/duel_digital.gd")
const RAISE := 1043                # Block Attack: de ataque a defensa
const PACE := 0.42                 # el rotulo final va mas despacio para que se lea
const TO_ATTACK := {"s": "ATAQUE", "e": "ATTACK", "f": "ATTAQUE", "g": "ANGRIFF", "i": "ATTACCO", "j": "攻撃表示"}
const TO_DEFENSE := {"s": "DEFENSA", "e": "DEFENSE", "f": "DÉFENSE", "g": "VERTEIDIGUNG", "i": "DIFESA", "j": "守備表示"}


func begin(card: int, p: int, z: int, object: Dictionary, speed: float, left: float) -> void:
	super(card, p, z, object, speed, left)
	_it["raise"] = card == RAISE


func _advance(delta: float, real: float) -> void:
	if _it["kind"] == "stop" and float(_it["go"]) >= 0.0 and float(_it["speed"]) < 3.0: delta *= PACE
	super(delta, real)


func _spin_pose(u: float) -> Dictionary:
	return super(1.0 - u if _it.get("raise", false) else u)


## Escudo de seis placas delante del monstruo; `loose` 0-1 las separa.
func _draw_shield(at: Vector2, loose: float, alpha: float) -> void:
	if alpha <= 0.01: return
	var middle := _lift(at, 6.0)
	var rim := []
	for corner: Vector2 in [Vector2(-1, -1), Vector2(0, -1.18), Vector2(1, -1), Vector2(1, 0.1), Vector2(0, 1), Vector2(-1, 0.1)]: rim.append(middle + corner * Vector2(37, 29))
	_rng.seed = 4
	for i in 6:
		var plate := PackedVector2Array([middle, rim[i], rim[(i + 1) % 6]])
		var push := ((plate[0] + plate[1] + plate[2]) / 3.0 - middle) * loose * 2.6 + Vector2(0, 26.0 * loose * loose * _rng.randf())
		var turn := _rng.randf_range(-1.2, 1.2) * loose
		var hub := (plate[0] + plate[1] + plate[2]) / 3.0
		for k in 3: plate[k] = hub + push + (plate[k] - hub).rotated(turn) * (1.0 - 0.35 * loose)
		Digital.plate(_shine, plate, Color(Digital.CYAN, (0.12 + 0.1 * (i % 2)) * alpha))
		Digital.neon(_shine, Digital.closed(plate), Color(Digital.CYAN, 0.95 * alpha), 1.3)


## El escudo: entero al apuntar y roto en el giro. Con Block Attack, al reves.
func _draw_guard() -> void:
	if not _it.has("to"): return
	var u := maxf(float(_it["u"]), 0.0)
	var go := maxf(float(_it["go"]), 0.0)
	if _it["raise"]:
		var made := smoothstep(0.1, 1.0, u)
		_draw_shield(_it["to"], 1.0 - made, made * _fade(go, 0.35, 0.5))
	else:
		var grown := ease(clampf(float(_it["aimed"]) / 0.2, 0.0, 1.0), 0.4)
		_draw_shield(_it["to"], ease(u, 0.5), 0.8 * grown * (1.0 - smoothstep(0.5, 1.0, u)))
	var hit := sin(clampf(u * 1.6, 0.0, 1.0) * PI) if not _it["raise"] else sin(clampf((u - 0.7) / 0.3 + go * 4.0, 0.0, 1.0) * PI)
	var at := _spot(_it["to"])
	Digital.rays(_shine, at, 22, 16.0, 74.0, SUN if not _it["raise"] else Digital.CYAN, 3, hit)
	_blob(_shine, at, Vector2(120, 110), Color(SUN if not _it["raise"] else Digital.CYAN, 0.6 * hit))


func _draw_spin() -> void:
	var u: float = _it["u"]
	if u >= 0.0 and u < 1.0:
		var hidden := not is_same(_it["back"], _it["front"])
		Paint.shade(_face, _quad({"at": _it["to"], "roll": _spin_pose(u)["roll"]}), Vector2(3, 6), 0.5)
		var quad := _quad(_spin_pose(u))
		if hidden: quad = _squeezed(quad, maxf(absf(cos(smoothstep(0.2, 0.8, u) * PI)), 0.03))
		Paint.card(_face, quad, _it["front"] if u >= 0.5 else _it["back"])
		Digital.neon(_face, Digital.closed(quad), Color(SUN, 1.0), 1.5)
	var go: float = _it["go"]
	if go < 0.0: return
	var alpha := minf(go / 0.05, 1.0) * _fade(go, 0.35, 0.6)
	var at: Vector2 = _it["to"]
	var rest := _quad({"at": at, "roll": _spin_pose(1.0)["roll"]})
	var tone: Color = Digital.CYAN if _it["raise"] else SUN
	Digital.brackets(_face, rest, Color(1, 1, 1, alpha), 1.6)
	Digital.caption(_face, Digital.word(TO_DEFENSE if _it["raise"] else TO_ATTACK), _spot(at) - Vector2(0, 47 if _it["raise"] else 57), 15, Color(tone.lightened(0.2), alpha))


func _draw_spin_light() -> void:
	var u := maxf(float(_it["u"]), 0.0)
	var alpha := minf(float(_it["age"]) / 0.15, 1.0) * _fade(maxf(float(_it["go"]), 0.0), 0.35, 0.4)
	var from := Digital.cell(_it["p"], _it["z"])
	Digital.lit_cell(_light, from, SUN, alpha, 0.34)
	if not _it.has("to"): return
	var home := Vector2(_it["to"].x, 240.0 if int(_it["cell"][0]) == 1 else 360.0)
	var tone: Color = SUN.lerp(Digital.CYAN, smoothstep(0.4, 1.0, u)) if _it["raise"] else Digital.CYAN.lerp(SUN, smoothstep(0.0, 0.5, u))
	Digital.trace(_light, [from, Vector2(from.x, 300), Vector2(home.x, 300), home], smoothstep(0.3, 1.0, u), clampf(float(_it["aimed"]) / 0.2, 0.0, 1.0), SUN, alpha)
	Digital.lit_cell(_light, home, tone, alpha, 0.24)


func _draw_light() -> void:
	if str(_it.get("kind", "")) == "stop": _draw_spin_light()
	else: super()


func _draw_shine() -> void:
	if str(_it.get("kind", "")) == "stop": _draw_guard()
	else: super()
