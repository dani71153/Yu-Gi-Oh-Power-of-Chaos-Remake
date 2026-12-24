extends "res://scenes/duel/duel_spell_tricks.gd"
## Efectos de monstruos (los reparte duel_spell_fx.gd). Aqui, Man-Eater Bug, Hane-Hane, Wall of
## Illusion y Kuriboh; los demas de la tabla los dibuja duel_monster_flips.gd, que amplia esta capa.
##
## El objetivo lo marca el motor. Wall of Illusion actua despues del combate, con el atacante ya
## en su casilla, y Kuriboh solo quita el daño a los LP: el ataque no se detiene.

const ACID := Color(0.47, 1.0, 0.27)
const AMBER := Color(1.0, 0.6, 0.2)
const RIPPLE := Color(0.75, 0.35, 1.0)
const STEEL := Color(1.0, 0.7, 0.28)
const FROST := Color(0.35, 0.74, 1.0)

const MONSTERS := {500: ["bug", ACID], 540: ["hane", AMBER], 1049: ["mirage", RIPPLE], 57: ["kuriboh", AMBER],
	223: ["trap", STEEL], 468: ["ninja", FROST], 83: ["reap", RIPPLE], 1048: ["mystic", SUN]}
## Segundos: version completa y corta
const LONG := {"bug": [1.4, 0.5], "hane": [1.3, 0.55], "mirage": [1.1, 0.5], "kuriboh": [1.5, 0.65],
	"trap": [0.9, 0.4], "ninja": [0.95, 0.4], "reap": [1.15, 0.45], "mystic": [0.6, 0.25]}
const HOLD := {"bug": 0.86, "hane": 1.0, "mirage": 1.0, "kuriboh": 0.72, "trap": 0.85, "ninja": 0.85, "reap": 0.88}   # parte que el duelo espera
const CALL := [12, 7]           # tics del aviso de la carta
const TAKERS := ["bug", "trap", "ninja", "reap"]   # el motor destruye la carta que señalan
const LEAP := 0.45
const CLASH := 0.58             # momento en que el daño choca con los Kuriboh
const KNOCK := 0.24             # y en que el baston golpea

## Contornos de las figuras dentro de la ilustracion, en fracciones de su recuadro: se recortan de
## la carta instalada, aqui no hay ninguna imagen.
const BUG := [
	[0.182, 0.105, 0.199, 0.153, 0.233, 0.194, 0.220, 0.240, 0.228, 0.295, 0.187, 0.336, 0.187, 0.346, 0.150, 0.395, 0.086, 0.457, 0.093, 0.493, 0.028, 0.608, 0.019, 0.640, 0.021, 0.683, 0.042, 0.725, 0.065, 0.743, 0.095, 0.849, 0.093, 0.890, 0.065, 0.944, 0.065, 0.967, 0.054, 0.982, 0.243, 0.982, 0.210, 0.951, 0.219, 0.915, 0.189, 0.862, 0.182, 0.830, 0.185, 0.778, 0.203, 0.732, 0.203, 0.707, 0.220, 0.686, 0.210, 0.645, 0.185, 0.649, 0.164, 0.642, 0.148, 0.630, 0.148, 0.616, 0.178, 0.532, 0.213, 0.501, 0.215, 0.457, 0.236, 0.394, 0.240, 0.356, 0.270, 0.329, 0.319, 0.329, 0.351, 0.317, 0.362, 0.320, 0.353, 0.452, 0.372, 0.447, 0.386, 0.452, 0.397, 0.496, 0.436, 0.459, 0.445, 0.459, 0.448, 0.513, 0.443, 0.519, 0.355, 0.512, 0.348, 0.529, 0.360, 0.544, 0.364, 0.578, 0.353, 0.589, 0.353, 0.609, 0.323, 0.625, 0.213, 0.640, 0.226, 0.684, 0.265, 0.678, 0.332, 0.678, 0.367, 0.684, 0.381, 0.667, 0.395, 0.669, 0.432, 0.655, 0.448, 0.674, 0.462, 0.725, 0.485, 0.744, 0.521, 0.744, 0.540, 0.722, 0.547, 0.676, 0.558, 0.662, 0.588, 0.672, 0.614, 0.671, 0.628, 0.684, 0.710, 0.681, 0.777, 0.690, 0.789, 0.702, 0.800, 0.768, 0.807, 0.777, 0.807, 0.845, 0.800, 0.855, 0.800, 0.886, 0.764, 0.943, 0.757, 0.972, 0.743, 0.982, 0.916, 0.982, 0.893, 0.924, 0.890, 0.862, 0.937, 0.729, 0.915, 0.664, 0.893, 0.626, 0.883, 0.619, 0.847, 0.652, 0.830, 0.642, 0.770, 0.649, 0.687, 0.633, 0.643, 0.608, 0.639, 0.594, 0.623, 0.580, 0.658, 0.531, 0.660, 0.513, 0.651, 0.505, 0.627, 0.505, 0.597, 0.517, 0.551, 0.517, 0.544, 0.510, 0.549, 0.455, 0.591, 0.490, 0.616, 0.450, 0.641, 0.454, 0.632, 0.331, 0.711, 0.332, 0.828, 0.397, 0.870, 0.442, 0.885, 0.442, 0.899, 0.469, 0.999, 0.558, 0.999, 0.440, 0.946, 0.409, 0.920, 0.416, 0.895, 0.389, 0.863, 0.382, 0.828, 0.361, 0.780, 0.319, 0.779, 0.307, 0.761, 0.289, 0.768, 0.240, 0.759, 0.201, 0.787, 0.158, 0.810, 0.103, 0.798, 0.101, 0.729, 0.134, 0.632, 0.161, 0.605, 0.107, 0.625, 0.088, 0.627, 0.074, 0.657, 0.026, 0.630, 0.026, 0.607, 0.047, 0.568, 0.060, 0.507, 0.026, 0.468, 0.026, 0.418, 0.060, 0.374, 0.048, 0.346, 0.026, 0.321, 0.026, 0.376, 0.107, 0.369, 0.144, 0.358, 0.160, 0.284, 0.149],
]
const FUR := [
	[0.339, 0.026, 0.379, 0.079, 0.376, 0.089, 0.250, 0.091, 0.148, 0.163, 0.106, 0.207, 0.118, 0.213, 0.162, 0.204, 0.166, 0.214, 0.070, 0.293, 0.012, 0.440, 0.017, 0.448, 0.056, 0.407, 0.065, 0.411, 0.033, 0.508, 0.047, 0.683, 0.067, 0.621, 0.077, 0.618, 0.083, 0.640, 0.070, 0.707, 0.097, 0.693, 0.109, 0.736, 0.146, 0.743, 0.180, 0.801, 0.196, 0.751, 0.213, 0.749, 0.240, 0.796, 0.288, 0.843, 0.288, 0.859, 0.259, 0.873, 0.261, 0.884, 0.231, 0.937, 0.273, 0.927, 0.266, 0.958, 0.312, 0.936, 0.332, 0.941, 0.321, 0.963, 0.397, 0.956, 0.457, 0.914, 0.466, 0.914, 0.478, 0.932, 0.522, 0.874, 0.533, 0.878, 0.535, 0.910, 0.583, 0.922, 0.614, 0.948, 0.646, 0.949, 0.694, 0.972, 0.692, 0.949, 0.749, 0.958, 0.743, 0.931, 0.780, 0.943, 0.786, 0.929, 0.757, 0.873, 0.727, 0.862, 0.724, 0.850, 0.770, 0.823, 0.791, 0.777, 0.801, 0.780, 0.809, 0.825, 0.870, 0.753, 0.888, 0.753, 0.902, 0.773, 0.930, 0.708, 0.955, 0.722, 0.952, 0.611, 0.939, 0.596, 0.939, 0.543, 0.952, 0.537, 0.999, 0.585, 0.999, 0.501, 0.978, 0.440, 0.909, 0.324, 0.930, 0.317, 0.990, 0.356, 0.990, 0.344, 0.934, 0.252, 0.812, 0.160, 0.816, 0.151, 0.895, 0.151, 0.847, 0.112, 0.786, 0.088, 0.731, 0.048, 0.607, 0.083, 0.604, 0.062, 0.632, 0.026, 0.549, 0.026, 0.549, 0.047, 0.503, 0.074, 0.480, 0.074, 0.376, 0.026],
]
const HANE := [
	[0.681, 0.609, 0.669, 0.608, 0.681, 0.633, 0.554, 0.767, 0.526, 0.770, 0.535, 0.775, 0.535, 0.790, 0.556, 0.813, 0.558, 0.831, 0.522, 0.830, 0.501, 0.804, 0.526, 0.847, 0.510, 0.852, 0.477, 0.830, 0.473, 0.833, 0.496, 0.854, 0.503, 0.874, 0.468, 0.871, 0.466, 0.861, 0.452, 0.855, 0.466, 0.876, 0.480, 0.876, 0.475, 0.884, 0.482, 0.891, 0.477, 0.900, 0.482, 0.907, 0.496, 0.907, 0.498, 0.886, 0.521, 0.886, 0.517, 0.867, 0.524, 0.864, 0.531, 0.874, 0.530, 0.861, 0.537, 0.850, 0.542, 0.852, 0.538, 0.873, 0.545, 0.878, 0.588, 0.854, 0.572, 0.857, 0.558, 0.871, 0.547, 0.866, 0.556, 0.843, 0.568, 0.837, 0.565, 0.811, 0.575, 0.816, 0.567, 0.799, 0.685, 0.667, 0.711, 0.650],
	[0.999, 0.298, 0.939, 0.346, 0.923, 0.377, 0.877, 0.425, 0.853, 0.440, 0.851, 0.454, 0.775, 0.534, 0.750, 0.522, 0.750, 0.532, 0.800, 0.582, 0.810, 0.580, 0.796, 0.556, 0.812, 0.531, 0.877, 0.471, 0.877, 0.462, 0.968, 0.368, 0.999, 0.344],
	[0.016, 0.708, 0.040, 0.712, 0.065, 0.700, 0.081, 0.703, 0.097, 0.688, 0.169, 0.674, 0.213, 0.640, 0.233, 0.649, 0.236, 0.657, 0.259, 0.664, 0.261, 0.678, 0.300, 0.683, 0.319, 0.693, 0.333, 0.693, 0.335, 0.686, 0.379, 0.696, 0.418, 0.690, 0.434, 0.696, 0.439, 0.690, 0.455, 0.693, 0.464, 0.684, 0.485, 0.690, 0.551, 0.671, 0.560, 0.652, 0.588, 0.637, 0.614, 0.633, 0.625, 0.614, 0.644, 0.596, 0.653, 0.596, 0.658, 0.584, 0.681, 0.580, 0.676, 0.599, 0.688, 0.608, 0.694, 0.577, 0.720, 0.580, 0.743, 0.601, 0.720, 0.568, 0.717, 0.541, 0.692, 0.548, 0.697, 0.536, 0.722, 0.524, 0.729, 0.501, 0.722, 0.486, 0.726, 0.481, 0.734, 0.484, 0.734, 0.462, 0.741, 0.457, 0.743, 0.433, 0.733, 0.431, 0.743, 0.419, 0.733, 0.317, 0.828, 0.236, 0.913, 0.185, 0.999, 0.146, 0.969, 0.142, 0.955, 0.153, 0.945, 0.149, 0.922, 0.170, 0.902, 0.173, 0.886, 0.170, 0.879, 0.156, 0.854, 0.156, 0.821, 0.168, 0.768, 0.209, 0.708, 0.236, 0.673, 0.180, 0.600, 0.120, 0.526, 0.084, 0.526, 0.074, 0.501, 0.074, 0.496, 0.067, 0.484, 0.072, 0.471, 0.064, 0.454, 0.067, 0.452, 0.055, 0.445, 0.055, 0.445, 0.066, 0.438, 0.066, 0.434, 0.055, 0.424, 0.057, 0.422, 0.064, 0.417, 0.057, 0.404, 0.064, 0.388, 0.059, 0.371, 0.062, 0.367, 0.069, 0.355, 0.066, 0.349, 0.072, 0.335, 0.067, 0.332, 0.076, 0.305, 0.079, 0.302, 0.086, 0.284, 0.081, 0.277, 0.095, 0.224, 0.026, 0.145, 0.026, 0.145, 0.035, 0.175, 0.067, 0.196, 0.112, 0.217, 0.129, 0.194, 0.148, 0.192, 0.160, 0.173, 0.175, 0.176, 0.185, 0.137, 0.225, 0.137, 0.247, 0.111, 0.283, 0.113, 0.298, 0.100, 0.332, 0.111, 0.346, 0.107, 0.366, 0.099, 0.375, 0.106, 0.401, 0.104, 0.450, 0.115, 0.457, 0.120, 0.498, 0.134, 0.524, 0.150, 0.536, 0.146, 0.553, 0.153, 0.556, 0.153, 0.568, 0.175, 0.578, 0.175, 0.590, 0.115, 0.626, 0.012, 0.669, 0.021, 0.698],
]

var _pieces := {}               # contornos ya partidos en triangulos, por figura


static func monster_of(card: int) -> String:
	return MONSTERS[card][0] if MONSTERS.has(card) else ""


func _init() -> void:
	super()
	name = "MonsterFx"


func busy() -> bool:
	return not _it.is_empty() and (_it["calling"] or _it.has("aimed") or float(_it["go"]) >= 0.0 or float(_it["age"]) < 1.0)


func _drop() -> void:
	if _it.has("hand_card"): _visual.put_down(_it["hand_card"])
	super()


# --- avisos de la presentacion -----------------------------------------------------------------

## Un monstruo usa su efecto. Devuelve los tics del aviso; 0 = animacion original.
func call_up(event: Dictionary, full: bool) -> int:
	var card := int(event.get("card", -1))
	var kind := monster_of(card)
	var loc := int(event.get("loc", -1))
	var from_hand := loc == DuelMem.LOC_HAND
	if kind == "" or (kind == "kuriboh") != from_hand or not (from_hand or loc in range(5)): return 0
	var p := int(event.get("p", 0)) & 1
	_drop()
	_it = {"kind": kind, "tone": MONSTERS[card][1], "texture": CardDB.card_texture(card), "p": p, "z": loc, "at": DuelGeometry.zone(p, clampi(loc, 0, 4)),
		"object": {}, "full": full, "speed": 1.0, "age": 0.0, "idle": 0.0, "go": -1.0, "u": -1.0, "seed": randi(), "calling": true,
		"span": LONG[kind][0 if full else 1], "marks": [], "fan": [], "melts": [], "shards": [], "trails": []}
	if from_hand:
		var hand: Array = _visual.table.hand[p]
		var slot := int(event.get("hand_slot", 0))
		if slot < 0 or slot >= hand.size():
			_it = {}
			return 0
		_it["rest"] = _slot(p, slot, hand.size())
		_it["hand_card"] = hand[slot]
		_visual.offered.append(hand[slot])
		_visual.table.revision += 1
	else: _it["object"] = _visual.table.field[p][loc]
	_it["lost"] = not from_hand and (_visual._shattered_at(p, loc) or int(_it["object"].get("card", -1)) != card)
	return _claim(event, _paced(CALL[0 if full else 1]))


func notice(event: Dictionary) -> int:
	if _it.is_empty(): return 0
	var kind: String = _it["kind"]
	var p := int(event.get("p", 0)) & 1
	match str(event["mode"]):
		"card_blink":
			if kind in ["bug", "hane"] and event.has("zone") and not event.get("hand", false) and int(event["zone"]) in range(5) and float(_it["go"]) < 0.0: _aim(p, int(event["zone"]))
		"move":
			if float(_it["go"]) >= 0.0: return 0
			if kind == "kuriboh": return _guard_life(event) if p == int(_it["p"]) and event.get("kind", "") == "move" else 0
			if kind not in ["hane", "mirage"] or event.get("kind", "") != "field_to_hand": return 0
			var source: Array = event.get("src", [])
			if source.size() < 3 or int(source[2]) not in range(5): return 0
			_aim(int(source[0]) & 1, int(source[2]))
			return _send_home(event)
	return 0


## La carta señalada vuelve a la mano de su dueño.
func _send_home(event: Dictionary) -> int:
	var cell: Array = _it["cell"]
	var object: Dictionary = _it["victim"]
	if int(object.get("card", -1)) < 0: return 0
	var owner_side := int(event.get("dst", [cell[0]])[0]) & 1
	var count: int = _visual.table.hand[owner_side].size()
	_it["rest"] = _quad(_lying(cell, object))
	_it["end"] = _slot(owner_side, count, count + 1)
	_it["front"] = _card_texture(int(object["card"]), bool(object.get("face", true)))
	_it["back"] = _card_texture(int(object["card"]), bool(event.get("face_to", owner_side == 0)))
	_spend(cell[0], cell[1], object)
	event["hide"] = [_it["to"]]   # sus cifras tampoco se quedan
	return _start(event)


## El daño que esperaba sobre la carta sale hacia los LP y los Kuriboh corren a taparlos.
func _guard_life(event: Dictionary) -> int:
	var p: int = _it["p"]
	_it["side"] = p
	var number: Dictionary = _visual._lp_number.get(p, {})
	if number.is_empty(): _it["from"] = _spot(DuelGeometry.zone(p, 2))
	else:
		_it["amount"] = absi(int(number["amount"]))
		var z := int(number.get("zone", -1))
		_it["from"] = _spot(DuelGeometry.zone(p, z if z >= 0 else 7))
		_visual._lp_number.erase(p)
		if number.get("modern", false) and attack != null and attack.direct != null:
			# La cifra del ataque directo sale de donde estaba.
			_it["from"] = attack.direct.NUMBER_AT[p] - Vector2(0, 18)
			_it["tall"] = 54
			attack.direct._number = {}
	return _start(event)


func _start(event: Dictionary) -> int:
	_it["go"] = 0.0
	_it["calling"] = false
	return _claim(event, _waiting())


## Tics que el duelo espera al efecto.
func _waiting() -> int:
	return _paced(int(float(_it["span"]) * float(HOLD[_it["kind"]]) * NativeClock.HZ))


## El motor destruye la carta señalada.
func fell(p: int, z: int) -> int:
	if _it.is_empty() or _it["kind"] not in TAKERS or not _it.has("cell") or _it["cell"] != [p, z] or float(_it["go"]) >= 0.0: return 0
	var object: Dictionary = _visual.table.field[p][z]
	if int(object.get("card", -1)) < 0: return 0
	_it["front"] = _card_texture(int(object["card"]), bool(object.get("face", true)))
	_it["rest"] = _quad(_lying([p, z], object))
	_it["go"] = 0.0
	_it["calling"] = false
	_spend(p, z, object)
	_visual.table.revision += 1
	_visual.wait_for(_waiting())
	Audio.play_sfx(_visual.game + "/voice/internal/card_attacked_brake.wav")
	return 2


# --- tiempo ------------------------------------------------------------------------------------

func _advance(delta: float, real: float) -> void:
	var active: Dictionary = _visual.active
	_it["age"] += real
	if _it.has("aimed"): _it["aimed"] += delta
	if _it["calling"]:
		if is_same(active.get("family_tag"), _it["tag"]): _it["u"] = clampf(_tick() / maxf(float(active["frames"]), 1.0), 0.0, 1.0)
		elif float(_it["u"]) >= 0.0:
			_it["u"] = 1.0
			if _it["kind"] != "kuriboh": _it["calling"] = false
	if float(_it["go"]) >= 0.0:
		_it["go"] += delta
		if _it.has("hand_card"):
			_visual.put_down(_it["hand_card"])
			_it.erase("hand_card")
		if not _it.has("hit") and _part() >= _hit_time(): _strike()
		if _part() >= 1.0: _drop()
		return
	# A la espera de que se elija objetivo; si el duelo sigue sin el, no hay nada que dibujar.
	if active.get("mode", "") in ["phase_native", "next_turn", "banner", "attack"] or (_it["kind"] == "kuriboh" and float(_it["age"]) > 4.0): _drop()


func _hit_time() -> float:
	match str(_it["kind"]):
		"bug": return 0.42 if _it["full"] else 2.0
		"hane": return KNOCK
		"kuriboh": return CLASH
	return 2.0


func _strike() -> void:
	_it["hit"] = true
	Audio.play_sfx(_visual.game + "/voice/internal/attack.wav")
	if _it["kind"] == "kuriboh" and attack != null and attack.shake != null: attack.shake.direct(600, Vector2(-1, 0), 1.0)


## Parte del efecto ya hecha, de 0 a 1.
func _part() -> float:
	return clampf(float(_it["go"]) / float(_it["span"]), 0.0, 1.0)


# --- figuras -----------------------------------------------------------------------------------

## Triangulos de una figura: [puntos en fracciones de la ilustracion, indices] por trozo.
func _figure_of(kind: String) -> Array:
	if not _pieces.has(kind):
		var out := []
		for flat: Array in {"bug": BUG, "kuriboh": FUR, "hane": HANE}[kind]:
			var points := PackedVector2Array()
			for i in range(0, flat.size(), 2): points.append(Vector2(flat[i], flat[i + 1]))
			out.append([points, Geometry2D.triangulate_polygon(points)])
		_pieces[kind] = out
	return _pieces[kind]


static func _frame_of(at: Vector2, size: Vector2, turn: float) -> Transform2D:
	return Transform2D(Vector2(size.x, 0).rotated(turn), Vector2(0, size.y).rotated(turn), at) * Transform2D(0.0, Vector2(-0.5, -0.5))


## Figura recortada de la carta. `clip`: solo se ve lo que cae dentro.
func _figure(at: Vector2, size: Vector2, turn: float, tint := Color.WHITE, clip := PackedVector2Array()) -> void:
	var texture: Texture2D = _it["texture"]
	if texture == null or minf(size.x, size.y) < 2.0 or tint.a <= 0.0: return
	var art: Rect2 = ART[int(texture.has_meta("enlarged"))]
	var frame := _frame_of(at, size, turn)
	for piece: Array in _figure_of(_it["kind"]):
		var shape: PackedVector2Array = piece[0]
		if not clip.is_empty():
			_clipped(shape, frame, art, texture, tint, clip)
			continue
		var points: PackedVector2Array = frame * shape
		var uvs := PackedVector2Array()
		for spot in shape: uvs.append(art.position + spot * art.size)
		var tones := PackedColorArray()
		tones.resize(points.size())
		tones.fill(tint)
		RenderingServer.canvas_item_add_triangle_array(_face.get_canvas_item(), piece[1], points, tones, uvs, PackedInt32Array(), PackedFloat32Array(), texture.get_rid())
		points.append(points[0])
		_face.draw_polyline(points, Color(0.06, 0.03, 0.03, 0.8 * tint.a), 1.2, true)


func _clipped(shape: PackedVector2Array, frame: Transform2D, art: Rect2, texture: Texture2D, tint: Color, clip: PackedVector2Array) -> void:
	var back := frame.affine_inverse()
	for part: PackedVector2Array in Geometry2D.intersect_polygons(frame * shape, clip):
		if part.size() < 3 or Geometry2D.triangulate_polygon(part).is_empty(): continue
		var uvs := PackedVector2Array()
		for spot in part: uvs.append(art.position + (back * spot) * art.size)
		_face.draw_colored_polygon(part, tint, uvs, texture)


static func _turned(quad: PackedVector2Array, angle: float, at: Vector2, scaled := 1.0) -> PackedVector2Array:
	var middle := _middle(quad)
	var out := PackedVector2Array()
	for corner in quad: out.append(at + (corner - middle).rotated(angle) * scaled)
	return out


## Hojas que saltan alrededor de un punto; `t` de 0 a 1.
func _leaves(at: Vector2, reach: float, t: float, count: int, seed_at: int) -> void:
	if t <= 0.0 or t >= 1.0: return
	_rng.seed = seed_at
	for i in count:
		var way := Vector2.from_angle(_rng.randf() * TAU) * Vector2(1.0, 0.75) * _rng.randf_range(0.35, 1.0) * reach
		var spot := at + way * ease(t, 0.35) + Vector2(sin(t * 9.0 + i) * 5.0, 46.0 * t * t)
		var turn := _rng.randf() * TAU + t * _rng.randf_range(-7, 7)
		var long := _rng.randf_range(4.0, 7.5)
		var wide := long * 0.4 * (0.35 + 0.65 * absf(cos(t * 11.0 + i)))
		var leaf := PackedVector2Array()
		for k in 8: leaf.append(spot + Vector2(cos(k * TAU / 8) * long, sin(k * TAU / 8) * wide).rotated(turn))
		_face.draw_colored_polygon(leaf, Color([Color(0.68, 0.3, 0.16), Color(0.74, 0.44, 0.18), Color(0.63, 0.28, 0.6)][i % 3], 1.0 - smoothstep(0.65, 1.0, t)))


func _dust(at: Vector2, reach: Vector2, t: float, count: int, size: float, color: Color) -> void:
	if t <= 0.0 or t >= 1.0: return
	_rng.seed = int(_it["seed"]) + count
	for i in count:
		var spot := at + Vector2.from_angle(_rng.randf() * TAU) * reach * sqrt(_rng.randf()) * (0.5 + 0.8 * ease(t, 0.4)) - Vector2(0, 16.0 * t)
		_blob(_face, spot, Vector2(1.3, 1.0) * size * _rng.randf_range(0.7, 1.3) * (0.6 + t), Color(color, color.a * sin(t * PI)))


## Fuerza del aro de la carta que habla; se apaga al resolver o mientras se elige objetivo.
func _calling() -> float:
	var power := smoothstep(0.0, 0.35, maxf(float(_it["u"]), 0.0)) if float(_it["go"]) < 0.0 and _it["calling"] else 1.0
	if float(_it["go"]) >= 0.0: return power * _fade(float(_it["go"]), 0.3)
	return power if _it["calling"] or _it.has("aimed") else power * (1.0 - smoothstep(0.55, 1.0, float(_it["age"])))


## La carta que habla. Si el combate ya la rompio, vuelve solo como un reflejo.
func _draw_caller() -> void:
	var power := _calling()
	if not _it["lost"]:
		_over([_it["p"], _it["z"]], _it["object"], _it["tone"], power)
		return
	var quad := _quad({"at": _it["at"], "roll": PI if int(_it["p"]) == 1 else 0.0, "h": 8.0})
	Paint.glow(_face, quad, _it["tone"], 0.9 * power)
	Paint.card(_face, quad, _it["texture"], Color(Color(_it["tone"]).lightened(0.55), 0.5 * power))


# --- Man-Eater Bug -----------------------------------------------------------------------------

## Grieta de la carta a su presa: corre mientras el motor la señala.
func _draw_tunnel() -> void:
	if not _it.has("aimed") or is_same(_it["victim"], _it["object"]): return
	var shown := 1.0 if float(_it["go"]) >= 0.0 else clampf(float(_it["aimed"]) / 0.4, 0.0, 1.0)
	var alpha := _fade(maxf(float(_it["go"]), 0.0), float(_it["span"]), 0.65)
	var a := _spot(_it["at"])
	var b := _spot(_it["to"])
	var way := (b - a).normalized()
	_rng.seed = _it["seed"]
	var path := _zigzag(a + way * minf(44.0, a.distance_to(b) * 0.3), b - way * 22.0)
	path = path.slice(0, maxi(int(path.size() * shown), 2))
	for layer: Array in [[12.0, Color(ACID, 0.1 * alpha)], [6.5, Color(ACID, 0.3 * alpha)], [3.8, Color(0.01, 0.04, 0, 0.95 * alpha)], [1.4, Color(0.75, 1.0, 0.55, alpha)]]:
		_face.draw_polyline(path, layer[1], layer[0], true)
	for i in 7:
		var fork := PackedVector2Array([path[_rng.randi_range(0, path.size() - 1)]])
		var side := way.rotated(_rng.randf_range(0.5, 1.4) * (1 if i % 2 else -1))
		for k in 3: fork.append(fork[-1] + side.rotated(_rng.randf_range(-0.5, 0.5)) * 6.0 * maxf(shown, 0.1))
		_face.draw_polyline(fork, Color(ACID, 0.75 * alpha), 1.1, true)


func _draw_bug() -> void:
	_draw_tunnel()
	if float(_it["go"]) < 0.0: return
	var full: bool = _it["full"]
	var t := _part()
	var open := ease(clampf(t / (0.16 if full else 0.24), 0.0, 1.0), 0.4) * (1.0 - smoothstep(0.84, 0.98, t))
	var near := _near(_it["to"])
	var at := _spot(_it["to"]) + Vector2(0, 10)
	# Boca de tierra, con el borde encendido.
	_rng.seed = _it["seed"]
	var rim := PackedVector2Array()
	var lip := PackedVector2Array()
	for i in 24:
		var ray := Vector2.from_angle(i * TAU / 24) * Vector2(46, 24) * near * _rng.randf_range(0.86, 1.12) * maxf(open, 0.01)
		rim.append(at + ray)
		lip.append(at + ray * 1.1 + ray.normalized() * 1.5)
	# Lo que esta dentro no asoma por debajo del borde cercano.
	var clip := PackedVector2Array([Vector2(at.x - 300, -200), Vector2(at.x + 300, -200), Vector2(at.x + 300, at.y), Vector2(rim[0].x, at.y)])
	for i in range(1, 12): clip.append(rim[i])
	clip.append_array([Vector2(rim[12].x, at.y), Vector2(at.x - 300, at.y)])
	if open > 0.06:
		_face.draw_colored_polygon(lip, Color(0.3, 0.24, 0.15))
		_face.draw_colored_polygon(rim, Color(0.05, 0.06, 0.03))
		for k in 3:
			var ring := PackedVector2Array()
			for spot in rim: ring.append(at + (spot - at) * (1.0 - 0.07 * k))
			ring.append(ring[0])
			_face.draw_polyline(ring, Color(ACID, [0.95, 0.4, 0.18][k] * open), [1.5, 4.0, 6.0][k], true)
	var fall := pow(clampf((t - (0.56 if full else 0.2)) / (0.32 if full else 0.6), 0.0, 1.0), 1.7)
	var rise := ease(clampf((t - 0.12) / 0.24, 0.0, 1.0), 0.4)
	var bite := sin(clampf((t - 0.36) / 0.16, 0.0, 1.0) * PI) if full else 0.0
	var drop := Vector2(0, 128.0 * near * fall)
	var size := Vector2(112, 112) * near
	var lunge := smoothstep(0.34, 0.42, t)
	var body := at + Vector2(0, (105.0 * (1.0 - rise) - 34.0 + 20.0 * lunge) * near) + drop
	var sway := 0.04 * sin(_time * 30.0) * rise
	if full: _figure(body, size * (0.9 + 0.1 * rise), sway, Color.WHITE.darkened(0.5 * fall), clip)
	# La carta tiembla, salta con el mordisco y cae con el.
	var quad: PackedVector2Array = _it["rest"]
	var jolt := Vector2(sin(_time * 90.0), cos(_time * 83.0)) * 1.6 * (1.0 - fall) * float(t < 0.6)
	quad = _turned(quad, 0.12 * bite + 0.4 * fall, _middle(quad) + jolt - Vector2(0, 10.0 * bite * near) + drop, 1.0 - 0.12 * fall)
	if fall <= 0.0: Paint.card(_face, quad, _it["front"])
	elif fall < 1.0:
		var frame := Transform2D((quad[1] - quad[0] + quad[2] - quad[3]) / 2.0, (quad[3] - quad[0] + quad[2] - quad[1]) / 2.0, Vector2.ZERO)
		frame.origin = _middle(quad) - (frame.x + frame.y) / 2.0
		_clipped(PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2(0, 1)]), frame, Rect2(0, 0, 1, 1), _it["front"], Color.WHITE.darkened(0.55 * fall), clip)
	if fall < 0.2 and t > (0.42 if full else 0.0): _draw_cracks(quad, 5, 1.0, ACID, _it["seed"])
	# La cabeza muerde por delante de la carta.
	if full and lunge > 0.5 and body.y - 22.0 * near < at.y:
		var jaw := body.y - 22.0 * near
		_figure(body, size, sway, Color.WHITE.darkened(0.5 * fall), PackedVector2Array([Vector2(at.x - 26.0 * near, jaw - 120.0 * near), Vector2(at.x + 26.0 * near, jaw - 120.0 * near), Vector2(at.x + 26.0 * near, jaw - 5.0 * near), Vector2(at.x, jaw), Vector2(at.x - 26.0 * near, jaw - 5.0 * near)]))
	_dust(at + Vector2(0, 6), Vector2(62, 28) * near, t / 0.45, 14, 34, Color(0.5, 0.44, 0.34, 0.55))
	_dust(at + Vector2(0, 2), Vector2(56, 24) * near, (t - 0.62) / 0.38, 18, 40, Color(0.5, 0.44, 0.34, 0.75))


# --- vuelta a la mano --------------------------------------------------------------------------

## Una carta en vuelo hacia la mano, con sus vueltas y girando a la cara que toque.
func _draw_flown(f: float, turns: float, bend: Vector2) -> void:
	var a: PackedVector2Array = _it["rest"]
	var b: PackedVector2Array = _it["end"]
	var side := cos(smoothstep(0.55, 0.9, f) * PI) if _it["front"] != _it["back"] else 1.0
	for k in range(3, -1, -1):
		var then := maxf(f - 0.05 * k, 0.0)
		var at := _middle(a).lerp(_middle(b), then) + bend * sin(then * PI)
		var quad := _turned(_between(a, b, then), turns * TAU * then, at, 1.0 + 0.25 * sin(then * PI))
		if absf(side) < 0.999: quad = _squeezed(quad, maxf(absf(side), 0.03))
		if k == 0: Paint.glow(_face, quad, _it["tone"], 0.9 * sin(f * PI))
		Paint.card(_face, quad, _it["front"] if side >= 0.0 else _it["back"], Color.WHITE if k == 0 else Color(1, 0.85, 0.6, 0.24 - 0.05 * k))


# --- Hane-Hane ---------------------------------------------------------------------------------

func _draw_hane() -> void:
	if not _it.has("to"): return
	var full: bool = _it["full"]
	var go: float = _it["go"]
	var t := _part() if go >= 0.0 else 0.0
	var home := _spot(_it["at"])
	var near := _near(_it["to"])
	var prey := _spot(_it["to"])
	var over := prey + Vector2(-34, -62) * near
	var leap := clampf(float(_it["aimed"]) / LEAP, 0.0, 1.0) if full else 1.0
	var size := Vector2(104, 104) * near
	if go >= 0.0:
		var away := clampf((t - KNOCK) / 0.68, 0.0, 1.0)
		if away <= 0.0: Paint.card(_face, _it["rest"], _it["front"])
		else: _draw_flown(1.0 - pow(1.0 - away, 1.6), 2.0 if full else 1.0, Vector2(70 if prey.x >= 400 else -70, -20))
	elif not full: return
	if leap < 1.0:
		for k in range(2, -1, -1):
			var f := maxf(leap - 0.12 * k, 0.0)
			_figure(home.lerp(over, f) - Vector2(0, 95.0 * sin(f * PI)), size * (0.6 + 0.4 * f), -f * TAU, Color(1, 1, 1, [1.0, 0.35, 0.18][k]))
	else:
		# Coge impulso, baja con el baston y se va entre las hojas.
		var wind := smoothstep(0.0, KNOCK * 0.55, t)
		var blow := smoothstep(KNOCK * 0.55, KNOCK, t)
		var gone := smoothstep(0.52, 0.72, t)
		var shown := 1.0 if full else smoothstep(0.0, 0.1, t)
		var spot := over + Vector2(0, 3.0 * sin(_time * 6.0)) * (1.0 - wind) + Vector2(-14, -16) * wind * (1.0 - blow) + Vector2(6, 34) * blow * near - Vector2(26, 46) * gone
		_figure(spot, size * (1.0 + 0.12 * blow * (1.0 - gone)), -0.55 * wind * (1.0 - blow) + 0.75 * blow * (1.0 - gone), Color(1, 1, 1, shown * (1.0 - gone)))
	if full: _leaves(home, 58, float(_it["aimed"]) / 0.7, 12, 5)
	if go < 0.0: return
	_leaves(prey, 88, (t - KNOCK) / 0.6, 18, 9)
	_leaves(_middle(_it["end"]), 60, (t - 0.8) / 0.2, 8, 14)


# --- Wall of Illusion --------------------------------------------------------------------------

func _draw_mirage() -> void:
	if float(_it["go"]) < 0.0: return
	const STRIPS := 26
	var t := _part()
	var a: PackedVector2Array = _it["rest"]
	var b: PackedVector2Array = _it["end"]
	var melt: float = 0.36 if _it["full"] else 0.14
	var shake := smoothstep(0.0, melt * 0.6, t)
	# Se va primero la franja mas cercana a la mano.
	var first := ((a[0] + a[1]) / 2.0).distance_to(_middle(b)) < ((a[2] + a[3]) / 2.0).distance_to(_middle(b))
	for ghost: Array in [[-1.0, Color(1.0, 0.45, 1.0)], [1.0, Color(0.5, 0.6, 1.0)], [0.0, Color.WHITE]]:
		for i in STRIPS:
			var v := float(i) / STRIPS
			var w := float(i + 1) / STRIPS
			var late := (v if first else 1.0 - v) * 0.2
			var f := smoothstep(0.0, 1.0, clampf((t - melt - late * (1.0 - melt)) / ((1.0 - melt) * 0.78), 0.0, 1.0))
			if f >= 1.0 and ghost[0] != 0.0: continue
			var loose := sin(f * PI)
			var waves := sin(v * 13.0 + _time * 15.0) * (4.5 * shake * (1.0 - f) + 13.0 * loose)
			var shift := Vector2(waves + float(ghost[0]) * (13.0 * shake * (1.0 - f) + 9.0 * loose), 0)
			var tint: Color = ghost[1]
			tint.a = 0.4 * shake * (1.0 - f * 0.4) if ghost[0] != 0.0 else 1.0 - 0.45 * loose
			var texture: Texture2D = _it["front"] if f < 0.6 else _it["back"]
			for k in 4:
				var h := k / 4.0
				var j := (k + 1) / 4.0
				var points := PackedVector2Array()
				var uvs := PackedVector2Array([Vector2(h, v), Vector2(j, v), Vector2(j, w), Vector2(h, w)])
				for uv in uvs: points.append(a[0].lerp(a[1], uv.x).lerp(a[3].lerp(a[2], uv.x), uv.y).lerp(b[0].lerp(b[1], uv.x).lerp(b[3].lerp(b[2], uv.x), uv.y), f) + shift)
				_face.draw_primitive(points, PackedColorArray([tint, tint, tint, tint]), uvs, texture)


func _draw_mirage_light() -> void:
	var total: float = 0.9 if _it["full"] else 0.5
	for k in (3 if _it["full"] else 1):
		var f := clampf((float(_it["age"]) - 0.16 * k) / total, 0.0, 1.0)
		if f > 0.0: _ring(_it["at"], 40.0 + 105.0 * f, Color(RIPPLE, 0.95 * (1.0 - f)), 1.8)
	if float(_it["go"]) < 0.0: return
	var t := _part()
	# Ondas que llegan hasta el atacante.
	var a := _spot(_it["at"])
	var b := _spot(_it["to"])
	var way := (b - a).normalized()
	for k in 3:
		var f := clampf(t / 0.4 - 0.18 * k, 0.0, 1.0)
		if f <= 0.0 or f >= 1.0: continue
		var arc := PackedVector2Array()
		for i in 13: arc.append(a.lerp(b, f) + way.rotated((i - 6) * 0.2) * (22.0 + 16.0 * f))
		_line(arc, Color(RIPPLE, sin(f * PI)), 1.8)
	_blob(_light, b, Vector2(230, 170), Color(RIPPLE, 0.75 * sin(clampf(t / 0.8, 0.0, 1.0) * PI)))
	_blob(_light, _middle(_it["end"]), Vector2(200, 180), Color(RIPPLE, smoothstep(0.75, 0.9, t) * (1.0 - smoothstep(0.9, 1.0, t))))


# --- Kuriboh -----------------------------------------------------------------------------------

## Hacia donde queda la mesa vista desde los LP de quien se defiende.
func _inward() -> float:
	return -1.0 if int(_it["p"]) == 0 else 1.0


## Sitio de cada Kuriboh delante de los LP: [centro, tamaño, giro].
func _crowd() -> Array:
	var out := []
	_rng.seed = 4
	var rows: Array = [[5, 30.0, 40.0], [6, 8.0, 45.0], [5, -14.0, 50.0]] if _it["full"] else [[5, 4.0, 50.0]]
	for row: Array in rows:
		for i in int(row[0]):
			var place := Vector2(((i + 0.5) / float(row[0]) - 0.5) * 206.0 + _rng.randf_range(-4, 4), _inward() * float(row[1]) + _rng.randf_range(-4, 4))
			out.append([_life_at() + place, float(row[2]) * _rng.randf_range(0.92, 1.12), _rng.randf_range(-0.26, 0.26)])
	return out


## Donde choca el daño: el borde de los LP que mira a la mesa.
func _impact() -> Vector2:
	return _life_at() + Vector2(62, 16.0 * _inward())


func _comet(f: float) -> Vector2:
	var a: Vector2 = _it["from"]
	var b := _impact()
	var bend := Vector2(lerpf(a.x, b.x, 0.45), lerpf(a.y, b.y, 0.4))
	return a.lerp(bend, f).lerp(bend.lerp(b, f), f)


func _draw_kuriboh() -> void:
	var quad: PackedVector2Array = _it["rest"]
	var t := _part() if float(_it["go"]) >= 0.0 else 0.0
	var lift := ease(clampf(float(_it["u"]), 0.0, 1.0), 0.4) if _it["calling"] else 1.0
	var card := _turned(quad, 0.0, _middle(quad) + Vector2(0, _inward() * 34.0 * lift), 1.0 + 0.08 * lift)
	var left := 1.0 - smoothstep(0.12, 0.38, t)
	if left > 0.0:
		Paint.shade(_face, card, Vector2(4, 8), 0.4 * left)
		Paint.glow(_face, card, AMBER, 1.3 * lift * left)
		Paint.card(_face, card, _it["texture"], Color(1, 1, 1, left))
	if float(_it["go"]) < 0.0: return
	var from := _middle(card)
	_dust(from, Vector2(50, 60), t / 0.45, 14, 30, Color(0.84, 0.66, 0.42, 0.6))
	var after := (t - CLASH) / (1.0 - CLASH)
	var hit := _impact()
	var crowd := _crowd()
	_rng.seed = 9
	for place: Array in crowd:
		var start := _rng.randf_range(0.0, 0.2)
		var force := _rng.randf_range(0.7, 1.3)
		var spot: Vector2 = place[0]
		var size: float = place[1]
		var turn: float = place[2]
		if after < 0.0:
			# Saltan de la carta y se aprietan en su sitio.
			var f := clampf((t - start) / 0.3, 0.0, 1.0)
			if f <= 0.0: continue
			var land := sin(clampf((t - start - 0.3) / 0.08, 0.0, 1.0) * PI)
			_figure(from.lerp(spot, f) + Vector2(0, _inward() * 74.0 * sin(f * PI) * force), Vector2(1.0 + 0.16 * land, 1.0 - 0.18 * land) * size * (0.35 + 0.65 * f), turn * f - (1.0 - f) * TAU * 0.6)
		else:
			# El golpe los lanza; cada uno acaba en una nubecilla.
			var way := (spot - hit + Vector2(0, _inward() * 24.0)).normalized()
			var gone := smoothstep(0.35, 0.8, after)
			_figure(spot + way * 92.0 * force * ease(after, 0.4) + Vector2(0, 30.0 * after * after), Vector2(size, size) * (1.0 + 0.2 * gone), turn + way.x * 3.2 * after * force, Color(1, 1, 1, 1.0 - gone))
	if after < 0.0:
		var fly := clampf((t - 0.1) / (CLASH - 0.1), 0.0, 1.0)
		if _it.has("amount"): _say("−%d" % int(_it["amount"]), _comet(fly * fly) + Vector2(0, 10), int(lerpf(_it.get("tall", 32), 24, fly)), Color(1.0, 0.55, 0.42))
		return
	_dust(hit, Vector2(110, 52), after, 26, 34, Color(0.86, 0.68, 0.44, 0.85))
	var pop := 1.0 + 0.6 * (1.0 - ease(clampf(after / 0.25, 0.0, 1.0), 0.4))
	_say("0", _life_at() + Vector2(0, -36 if int(_it["p"]) == 0 else 62), int(34 * pop), Color(1.0, 0.86, 0.45, smoothstep(0.02, 0.15, after) * (1.0 - smoothstep(0.8, 1.0, after))))


func _draw_kuriboh_light() -> void:
	if float(_it["go"]) < 0.0: return
	var t := _part()
	if t >= CLASH:
		_blob(_light, _life_at(), Vector2(330, 130), Color(SUN, 0.7 * (1.0 - smoothstep(0.7, 1.0, (t - CLASH) / (1.0 - CLASH)))))
		return
	var fly := pow(clampf((t - 0.1) / (CLASH - 0.1), 0.0, 1.0), 2.0)
	if fly > 0.02:
		var path := []
		for k in 16: path.append([_comet(lerpf(maxf(fly - 0.4, 0.0), fly, k / 15.0)), 0.2 + 1.1 * k / 15.0, k / 15.0])
		_tube(_light, path, Color(1.0, 0.27, 0.16))
	_blob(_light, _comet(fly), Vector2(120, 100), Color(1.0, 0.3, 0.15, 0.85))


# --- dibujo ------------------------------------------------------------------------------------

func _dark() -> float:
	if _it.is_empty() or float(_it["go"]) < 0.0: return 0.0
	return (0.32 if _it["full"] else 0.18) * minf(float(_it["go"]) / 0.15, 1.0) * (1.0 - smoothstep(0.75, 1.0, _part()))


func _draw_light() -> void:
	if _it.is_empty(): return
	if _it["kind"] != "kuriboh": _under(_it["at"], _it["tone"], 0.8 * _calling())
	match str(_it["kind"]):
		"bug":
			if float(_it["go"]) >= 0.0: _blob(_light, _spot(_it["to"]), Vector2(280, 180), Color(ACID, 0.6 * sin(_part() * PI)))
		"mirage": _draw_mirage_light()
		"kuriboh": _draw_kuriboh_light()


func _draw_face() -> void:
	if _it.is_empty(): return
	if _it["kind"] != "kuriboh": _draw_caller()
	match str(_it["kind"]):
		"bug": _draw_bug()
		"hane": _draw_hane()
		"mirage": _draw_mirage()
		"kuriboh": _draw_kuriboh()


func _draw_shine() -> void:
	if _it.is_empty(): return
	if _it["kind"] != "kuriboh": _motes(_it["at"], 50.0, 80.0, _it["tone"], 16, 0.8 * _calling(), 5)
	if float(_it["go"]) < 0.0: return
	var t := _part()
	var since := t - _hit_time()
	match str(_it["kind"]):
		"bug":
			_motes(_it["to"], 60.0, 70.0, ACID, 20, 0.8 * sin(t * PI), 7)
			_flash(_spot(_it["to"]), ACID, since / 0.2)
		"hane": _flash(_spot(_it["to"]) - Vector2(0, 8), Color(1.0, 0.85, 0.5), since / 0.22)
		"mirage": _sprinkle(t)
		"kuriboh": _flash(_impact(), Color(1.0, 0.8, 0.4), since / 0.24)


## Destello de un golpe, con rayos.
func _flash(at: Vector2, color: Color, t: float) -> void:
	if t <= 0.0 or t >= 1.0: return
	_blob(_shine, at, Vector2(150, 120) * (0.6 + 0.5 * t), Color(color, 1.0 - t))
	_rng.seed = 3
	for i in 12:
		var ray := Vector2.from_angle(i * TAU / 12 + _rng.randf_range(-0.15, 0.15)) * Vector2(1.0, 0.8) * _rng.randf_range(38, 78) * ease(t, 0.4)
		_shine.draw_line(at + ray * 0.6, at + ray, Color(color.lightened(0.4), 1.0 - t), 2.0, true)


## Chispas que suben con las franjas.
func _sprinkle(t: float) -> void:
	_rng.seed = 6
	var a := _middle(_it["rest"])
	var b := _middle(_it["end"])
	for i in 26:
		var f := clampf(t * 1.6 - 0.35 - _rng.randf() * 0.35, 0.0, 1.0)
		var loose := Vector2(_rng.randf_range(-36, 36), _rng.randf_range(-30, 30))
		var size := _rng.randf_range(4, 11)
		if f > 0.0 and f < 1.0: _spark(a.lerp(b, f) + loose, size, Color(RIPPLE, 0.9 * sin(f * PI)))
