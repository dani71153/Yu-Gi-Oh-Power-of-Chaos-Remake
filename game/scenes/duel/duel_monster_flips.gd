extends "res://scenes/duel/duel_monster_fx.gd"
## Mas monstruos con efecto: Trap Master, Armed Ninja, Reaper of the Cards, The Stern Mystic y la
## victoria con las cinco piezas de Exodia. Es la capa que crea duel_spell_fx.gd.
##
## Trap Master, Armed Ninja y Reaper voltean la carta elegida: si no era de su tipo el motor la
## vuelve a tapar y la figura se marcha sin romperla. The Stern Mystic abre las tapadas de una en
## una y las cierra al reves. Las imagenes salen de las cartas instaladas.

const HEAD := 20                # Exodia the Forbidden One
## Sitio de cada pieza en el sello, en grados
const PLACES := {20: -90.0, 18: -18.0, 19: 198.0, 16: 54.0, 17: 126.0}
const SEAL_AT := Vector2(525, 220)
const SEAL_SIZE := Vector2(137, 112)
const STAR := [-90.0, 54.0, 198.0, -18.0, 126.0, -90.0]
## Tics, version completa y corta
const POINT := [10, 4]          # la carta señalada
const REVEAL := [8, 4]          # y su volteo
const CLOSE := [6, 3]
const RISE := [46, 22]          # las piezas suben de la mano
## Segundos
const ARRIVE := [0.7, 0.36]      # lo que tarda la figura en llegar a la carta
const UNSEAL := [3.6, 1.8]
const LEAVE := 0.3
const SLASH := Vector2(-104, 62)  # recorrido del tajo de Reaper, desde el centro
const SLASH_TONES := [Color(0.5, 0.2, 1.0, 0.45), Color(0.8, 0.55, 1.0, 0.9), Color.WHITE]   # halo, hoja y filo
const LOST := 2.5
const RAY := 0.6                # parte en la que Exodia dispara
## Sierra de Trap Master en su ilustracion: centro y radio
const SAW := Vector2(0.7291, 0.4058)
const TEETH := Vector2(0.1501, 0.1453)
## Figuras que se desvanecen por abajo: de que altura a cual
const MELTING := {"ninja": [0.78, 0.98], "reap": [0.72, 0.98], "mystic": [0.62, 0.97]}

## Contornos de las figuras, como en duel_monster_fx.gd
const NINJA := [
	[0.666, 0.026, 0.438, 0.028, 0.445, 0.069, 0.487, 0.107, 0.480, 0.153, 0.496, 0.192, 0.538, 0.243, 0.549, 0.313, 0.461, 0.342, 0.438, 0.373, 0.425, 0.402, 0.424, 0.435, 0.409, 0.454, 0.420, 0.476, 0.406, 0.491, 0.411, 0.522, 0.402, 0.531, 0.397, 0.555, 0.364, 0.589, 0.341, 0.590, 0.326, 0.613, 0.312, 0.613, 0.238, 0.676, 0.217, 0.683, 0.166, 0.678, 0.148, 0.661, 0.190, 0.430, 0.208, 0.409, 0.259, 0.402, 0.305, 0.365, 0.309, 0.341, 0.325, 0.325, 0.323, 0.300, 0.365, 0.242, 0.388, 0.151, 0.388, 0.112, 0.378, 0.088, 0.356, 0.069, 0.312, 0.054, 0.272, 0.054, 0.226, 0.067, 0.120, 0.115, 0.084, 0.153, 0.100, 0.158, 0.146, 0.137, 0.199, 0.127, 0.265, 0.129, 0.302, 0.160, 0.303, 0.218, 0.291, 0.257, 0.270, 0.288, 0.235, 0.320, 0.199, 0.329, 0.208, 0.344, 0.208, 0.378, 0.183, 0.402, 0.159, 0.409, 0.115, 0.666, 0.136, 0.695, 0.137, 0.717, 0.125, 0.767, 0.115, 0.777, 0.088, 0.780, 0.051, 0.982, 0.083, 0.982, 0.102, 0.862, 0.109, 0.854, 0.109, 0.828, 0.122, 0.790, 0.185, 0.790, 0.217, 0.768, 0.307, 0.760, 0.346, 0.744, 0.369, 0.724, 0.404, 0.720, 0.415, 0.712, 0.424, 0.712, 0.438, 0.725, 0.447, 0.761, 0.427, 0.777, 0.420, 0.809, 0.409, 0.821, 0.404, 0.867, 0.362, 0.982, 0.803, 0.982, 0.803, 0.953, 0.816, 0.931, 0.807, 0.922, 0.807, 0.908, 0.796, 0.902, 0.794, 0.864, 0.771, 0.840, 0.766, 0.794, 0.743, 0.768, 0.745, 0.744, 0.796, 0.705, 0.835, 0.638, 0.840, 0.536, 0.918, 0.525, 0.943, 0.500, 0.943, 0.483, 0.971, 0.447, 0.969, 0.413, 0.948, 0.395, 0.950, 0.348, 0.939, 0.334, 0.867, 0.308, 0.830, 0.319, 0.800, 0.315, 0.694, 0.214, 0.680, 0.132, 0.667, 0.125, 0.674, 0.108],
]
const SICKLE := [
	[0.178, 0.411, 0.160, 0.413, 0.104, 0.683, 0.139, 0.683, 0.190, 0.416],
	[0.312, 0.054, 0.247, 0.059, 0.169, 0.086, 0.116, 0.112, 0.084, 0.153, 0.100, 0.158, 0.164, 0.132, 0.263, 0.122, 0.307, 0.158, 0.303, 0.218, 0.291, 0.257, 0.243, 0.313, 0.205, 0.337, 0.205, 0.384, 0.192, 0.399, 0.206, 0.409, 0.256, 0.404, 0.282, 0.389, 0.305, 0.361, 0.302, 0.348, 0.325, 0.325, 0.325, 0.315, 0.364, 0.281, 0.358, 0.259, 0.369, 0.245, 0.379, 0.201, 0.388, 0.119, 0.369, 0.081],
]
const REAPER := [
	[0.067, 0.054, 0.065, 0.059, 0.196, 0.059, 0.344, 0.125, 0.256, 0.310, 0.228, 0.414, 0.187, 0.443, 0.192, 0.493, 0.183, 0.522, 0.190, 0.536, 0.164, 0.597, 0.166, 0.611, 0.157, 0.619, 0.175, 0.655, 0.213, 0.686, 0.213, 0.731, 0.229, 0.777, 0.258, 0.833, 0.279, 0.855, 0.312, 0.867, 0.337, 0.862, 0.349, 0.850, 0.356, 0.821, 0.342, 0.782, 0.309, 0.743, 0.295, 0.707, 0.286, 0.662, 0.298, 0.657, 0.326, 0.667, 0.348, 0.780, 0.401, 0.896, 0.402, 0.792, 0.415, 0.785, 0.427, 0.840, 0.480, 0.902, 0.554, 0.949, 0.616, 0.973, 0.533, 0.890, 0.526, 0.873, 0.531, 0.842, 0.646, 0.883, 0.666, 0.864, 0.683, 0.862, 0.777, 0.770, 0.844, 0.746, 0.858, 0.725, 0.957, 0.683, 0.989, 0.657, 0.909, 0.628, 0.922, 0.596, 0.937, 0.585, 0.960, 0.546, 0.962, 0.531, 0.899, 0.517, 0.906, 0.491, 0.904, 0.443, 0.869, 0.354, 0.869, 0.395, 0.862, 0.413, 0.840, 0.425, 0.803, 0.479, 0.775, 0.483, 0.768, 0.440, 0.752, 0.411, 0.634, 0.334, 0.577, 0.276, 0.556, 0.243, 0.519, 0.218, 0.489, 0.225, 0.455, 0.266, 0.395, 0.281, 0.365, 0.365, 0.378, 0.390, 0.434, 0.452, 0.427, 0.488, 0.454, 0.512, 0.445, 0.532, 0.461, 0.543, 0.464, 0.575, 0.436, 0.599, 0.425, 0.599, 0.420, 0.584, 0.388, 0.590, 0.305, 0.537, 0.311, 0.515, 0.335, 0.483, 0.323, 0.421, 0.303, 0.411, 0.293, 0.418, 0.291, 0.430, 0.281, 0.428, 0.295, 0.354, 0.335, 0.248, 0.372, 0.182, 0.401, 0.154, 0.418, 0.151, 0.448, 0.127, 0.462, 0.107, 0.461, 0.093, 0.436, 0.072, 0.360, 0.045, 0.270, 0.030, 0.153, 0.030],
]
const MYSTIC := [
	[0.563, 0.031, 0.482, 0.095, 0.469, 0.189, 0.439, 0.182, 0.438, 0.216, 0.452, 0.243, 0.459, 0.312, 0.439, 0.337, 0.439, 0.373, 0.452, 0.395, 0.439, 0.431, 0.404, 0.467, 0.397, 0.522, 0.349, 0.597, 0.286, 0.662, 0.263, 0.678, 0.245, 0.678, 0.226, 0.700, 0.201, 0.751, 0.199, 0.864, 0.169, 0.890, 0.190, 0.926, 0.198, 0.982, 0.999, 0.982, 0.999, 0.103, 0.957, 0.136, 0.911, 0.136, 0.883, 0.095, 0.862, 0.095, 0.810, 0.050, 0.782, 0.038, 0.740, 0.036, 0.736, 0.026],
]

var _soft := {}                 # figuras partidas en franjas: [puntos, indices, fuerza de cada punto]


func busy() -> bool:
	return super() or str(_it.get("kind", "")) in ["mystic", "exodia"]


func _pick(pair: Array) -> Variant:
	return pair[0 if _it["full"] else 1]


# --- avisos de la presentacion -----------------------------------------------------------------

func call_up(event: Dictionary, full: bool) -> int:
	var ticks := super(event, full)
	if ticks > 0:
		_it["open"] = []
		_it["eye"] = 0.0
	return ticks


func notice(event: Dictionary) -> int:
	if _it.is_empty(): return 0
	var kind: String = _it["kind"]
	if kind not in ["trap", "ninja", "reap", "mystic"]: return super(event)
	if float(_it["go"]) >= 0.0 or not event.has("zone") or event.get("hand", false): return 0
	var p := int(event.get("p", 0)) & 1
	var z := clampi(int(event["zone"]), 0, 10)
	match str(event["mode"]):
		"card_blink":
			if _it.has("miss") or (kind != "mystic" and z < 5): return 0
			_aim(p, z)
			_it["calling"] = false
			_it["idle"] = 0.0
			return _claim(event, _paced(_pick(POINT)))
		"flip":
			if kind == "mystic": return _reveal(event, p, z)
			if _it.get("cell", []) != [p, z]: return 0
			if bool(_it["victim"].get("face", true)):
				# No era de su tipo: el motor la tapa otra vez.
				_it["miss"] = 0.0
				return 0
			if not _only_face(event, _it["victim"]): return 0
			return _claim(event, _paced(_pick(REVEAL)))
	return 0


## El volteo solo cambia la cara: puede dibujarlo esta capa con su propia duracion.
func _only_face(event: Dictionary, object: Dictionary) -> bool:
	if int(object.get("card", -1)) < 0: return false
	if event.has("native_target_flags"):
		var target := int(event["native_target_flags"])
		if (target & 1) != int(bool(object.get("defense", false))) or ((target >> 1) & 1) == int(bool(object.get("face", true))): return false
	event.erase("native_target_flags")
	return true


func _reveal(event: Dictionary, p: int, z: int) -> int:
	var object: Dictionary = _visual.table.field[p][z]
	var shown: Array = _it["open"].filter(func(it: Dictionary) -> bool: return it["cell"] == [p, z] and float(it["close"]) < 0.0)
	var opening := shown.is_empty()
	if opening == bool(object.get("face", true)) or not _only_face(event, object): return 0
	_it["idle"] = 0.0
	if not opening:
		shown[0]["close"] = 0.0
		return _claim(event, _paced(_pick(CLOSE)))
	_it["open"].append({"cell": [p, z], "lying": _lying([p, z], object), "front": _card_texture(int(object["card"]), true), "age": 0.0, "close": -1.0})
	return _claim(event, _paced(_pick(REVEAL)))


func fell(p: int, z: int) -> int:
	var answer := super(p, z)
	if answer == 2 and _it["kind"] == "reap": _it["grey"] = _drained(_it["front"])
	return answer


static func _drained(texture: Texture2D) -> Texture2D:
	var image := texture.get_image() if texture != null else null
	if image == null: return texture
	if image.is_compressed(): image.decompress()
	image.clear_mipmaps()
	image.convert(Image.FORMAT_LA8)
	return ImageTexture.create_from_image(image)


## Las cinco piezas estan en la mano. `event["gather"]` es el tramo en que salen de ella.
func unseal(event: Dictionary, full: bool) -> int:
	var gather: Dictionary = event["gather"]
	var p := int(event.get("p", 0)) & 1
	_drop()
	_it = {"kind": "exodia", "tone": SUN, "texture": CardDB.card_texture(HEAD), "p": p, "z": 0, "at": SEAL_AT, "object": {}, "full": full, "speed": 1.0,
		"age": 0.0, "idle": 0.0, "go": -1.0, "u": -1.0, "seed": randi(), "calling": false, "span": UNSEAL[0 if full else 1], "pieces": [],
		"marks": [], "fan": [], "melts": [], "shards": [], "trails": []}
	var hand: Array = _visual.table.hand[p]
	for ghost: Dictionary in gather["ghosts"]:
		var slot := int(ghost["slot"])
		if slot >= hand.size() or not PLACES.has(int(ghost["card"])): continue
		_it["pieces"].append({"object": hand[slot], "from": _slot(p, slot, int(gather["count"])), "texture": CardDB.card_texture(int(ghost["card"])), "place": deg_to_rad(PLACES[int(ghost["card"])])})
	for piece: Dictionary in _it["pieces"]:
		_spend(p, -1, piece["object"])
		_visual.offered.append(piece["object"])
	_visual.table.revision += 1
	var ticks := _paced(_pick(RISE))
	gather["by_layer"] = true
	gather["frames"] = ticks
	gather["sounds"] = []
	for i in 5: gather["sounds"].append([1 + int(ticks * 0.13 * i), _visual.game + "/voice/internal/exodia_a.wav"])
	_claim(gather, ticks)
	event.erase("opening_ticks")   # la cortina original taparia el dibujo: oscurece esta capa
	var total := _paced(int(float(_it["span"]) * NativeClock.HZ))
	event["family_tag"] = {}
	_it["finale"] = event["family_tag"]
	event["sounds"] = []
	for cue: Array in [[0.0, "b"], [0.2, "c"], [0.42, "d"], [RAY, "e"]]:
		event["sounds"].append([maxi(int(total * float(cue[0])), 1), _visual.game + "/voice/internal/exodia_%s.wav" % cue[1]])
	return total


# --- tiempo ------------------------------------------------------------------------------------

func _advance(delta: float, real: float) -> void:
	match str(_it["kind"]):
		"exodia":
			_advance_seal(delta, real)
			return
		"mystic":
			_advance_eye(delta)
			if _it.is_empty(): return
		"trap", "ninja", "reap":
			if float(_it.get("aimed", 0.0)) > LOST and float(_it["go"]) < 0.0 and not _it.has("miss"): _it["miss"] = 0.0
			if _it.has("miss"):
				_it["miss"] += real
				if float(_it["miss"]) > LEAVE:
					_drop()
					return
	super(delta, real)


func _advance_eye(delta: float) -> void:
	var open: Array = _it["open"]
	for i in range(open.size() - 1, -1, -1):
		open[i]["age"] += delta
		if float(open[i]["close"]) >= 0.0:
			open[i]["close"] += delta
			if float(open[i]["close"]) > _closing(): open.remove_at(i)
	if open.is_empty() and not _it["calling"]: _it["idle"] += delta
	_it["eye"] = move_toward(_it["eye"], 1.0 if float(_it["idle"]) < 0.6 else 0.0, delta * 4.0)
	_it["dim"] = move_toward(_it.get("dim", 0.95), 0.95 if not _it.has("to") else 0.6, delta * 1.5)
	if float(_it["idle"]) > 0.6 and float(_it["eye"]) <= 0.0: _drop()


func _closing() -> float:
	return 0.22 if _it["full"] else 0.12


func _advance_seal(delta: float, real: float) -> void:
	var active: Dictionary = _visual.active
	_it["age"] += real
	if is_same(active.get("family_tag"), _it["tag"]): _it["u"] = clampf(_tick() / maxf(float(active["frames"]), 1.0), 0.0, 1.0)
	elif float(_it["u"]) >= 0.0: _it["u"] = 1.0
	if float(_it["go"]) < 0.0:
		if is_same(active.get("family_tag"), _it["finale"]): _it["go"] = 0.0
		elif float(_it["age"]) > 30.0 or active.get("mode", "") == "banner": _drop()
		return
	_it["go"] += delta
	if not _it.has("hit") and _part() >= RAY:
		_it["hit"] = true
		if attack != null and attack.shake != null: attack.shake.direct(4000, Vector2(0, _ahead()), 1.0)
	if _part() >= 1.0: _drop()


func _hit_time() -> float:
	match str(_it["kind"]):
		"trap": return 0.1
		"ninja": return 0.04
		"reap": return 0.3
	return super()


## Hacia donde queda el rival de quien juega el efecto.
func _ahead() -> float:
	return -1.0 if int(_it["p"]) == 0 else 1.0


# --- figuras -----------------------------------------------------------------------------------

## Figura en franjas, para que se funda poco a poco por abajo.
func _bands(kind: String) -> Array:
	if not _soft.has(kind):
		var out := []
		var cuts: Array = [0.0]
		if MELTING.has(kind):
			for i in 9: cuts.append(lerpf(MELTING[kind][0], MELTING[kind][1], i / 8.0))
		cuts.append(1.0)
		for flat: Array in {"ninja": NINJA, "sickle": SICKLE, "reap": REAPER, "mystic": MYSTIC}[kind]:
			var shape := PackedVector2Array()
			for i in range(0, flat.size(), 2): shape.append(Vector2(flat[i], flat[i + 1]))
			for i in cuts.size() - 1:
				var band := PackedVector2Array([Vector2(-1, cuts[i]), Vector2(2, cuts[i]), Vector2(2, cuts[i + 1]), Vector2(-1, cuts[i + 1])])
				for part: PackedVector2Array in Geometry2D.intersect_polygons(shape, band):
					var faces := Geometry2D.triangulate_polygon(part)
					if faces.is_empty(): continue
					var force := PackedFloat32Array()
					for spot in part: force.append(1.0 - smoothstep(MELTING[kind][0], MELTING[kind][1], spot.y) if MELTING.has(kind) else 1.0)
					out.append([part, faces, force])
		_soft[kind] = out
	return _soft[kind]


## `pivot`: punto de la ilustracion que cae en `at` y sobre el que gira.
func _cutout(kind: String, at: Vector2, size: Vector2, turn: float, tint := Color.WHITE, pivot := Vector2(0.5, 0.5)) -> void:
	var texture: Texture2D = _it["texture"]
	if texture == null or minf(absf(size.x), size.y) < 2.0 or tint.a <= 0.0: return
	var art: Rect2 = ART[int(texture.has_meta("enlarged"))]
	var frame := Transform2D(Vector2(size.x, 0).rotated(turn), Vector2(0, size.y).rotated(turn), at) * Transform2D(0.0, -pivot)
	for piece: Array in _bands(kind):
		var uvs := PackedVector2Array()
		var tones := PackedColorArray()
		for i in piece[0].size():
			uvs.append(art.position + piece[0][i] * art.size)
			tones.append(Color(tint, tint.a * piece[2][i]))
		RenderingServer.canvas_item_add_triangle_array(_face.get_canvas_item(), piece[1], frame * piece[0], tones, uvs, PackedInt32Array(), PackedFloat32Array(), texture.get_rid())


## Sierra de Trap Master. El brazo que la cruza se tapa con la parte opuesta del disco.
func _draw_saw(at: Vector2, radius: float, turn: float, wide: float, alpha: float) -> void:
	const SIDES := 112
	var texture: Texture2D = _it["texture"]
	if texture == null or radius < 2.0 or alpha <= 0.0: return
	var art: Rect2 = ART[int(texture.has_meta("enlarged"))]
	var lean := Transform2D(0.12, Vector2(maxf(wide, 0.12), 1.0), 0.0, at)
	var tint := Color(1, 1, 1, alpha)
	for i in SIDES:
		var a := i * TAU / SIDES
		var b := (i + 1) * TAU / SIDES
		var reach := 1.0 if i % 4 < 2 else 0.92
		var covered := rad_to_deg(a) > 58.0 and rad_to_deg(a) < 162.0
		var points := PackedVector2Array([at])
		var uvs := PackedVector2Array([art.position + SAW * art.size])
		for ray: float in [a, b]:
			points.append(lean * (Vector2.from_angle(ray + turn) * radius * reach))
			uvs.append(art.position + (SAW + Vector2.from_angle(ray + (PI if covered else 0.0)) * TEETH * reach) * art.size)
		_face.draw_primitive(points, PackedColorArray([tint, tint, tint]), uvs, texture)
	var hub := PackedVector2Array()
	for i in 20: hub.append(lean * (Vector2.from_angle(i * TAU / 20) * radius * 0.15))
	_face.draw_colored_polygon(hub, Color(0.2, 0.2, 0.22, alpha))
	for k in 3:
		var arc := PackedVector2Array()
		for i in 9: arc.append(lean * (Vector2.from_angle(turn * 1.3 + k * TAU / 3 + i * 0.14) * radius * 1.12))
		_face.draw_polyline(arc, Color(SUN, 0.6 * alpha), 1.4, true)


## Trozo de una carta: `shape` en fracciones de ella.
func _piece(quad: PackedVector2Array, shape: Array, texture: Texture2D, push: Vector2, turn: float, tint: Color) -> void:
	var points := PackedVector2Array()
	var hub := Vector2.ZERO
	for uv: Vector2 in shape: points.append(quad[0].lerp(quad[1], uv.x).lerp(quad[3].lerp(quad[2], uv.x), uv.y))
	for spot in points: hub += spot / points.size()
	for i in points.size(): points[i] = hub + push + (points[i] - hub).rotated(turn)
	if tint.a <= 0.0 or Geometry2D.triangulate_polygon(points).is_empty(): return
	_face.draw_colored_polygon(points, tint, PackedVector2Array(shape), texture)
	points.append(points[0])
	_face.draw_polyline(points, Color(Color(_it["tone"]).lightened(0.4), 0.7 * tint.a), 1.0, true)


## Presencia de la figura: entra con el aviso y se va si no hay objetivo o no era de su tipo.
func _presence() -> float:
	return _calling() * (1.0 - clampf(float(_it.get("miss", 0.0)) / LEAVE, 0.0, 1.0))


## Camino de la figura a la carta, de 0 a 1.
func _way() -> float:
	return clampf(float(_it.get("aimed", 0.0)) / float(_pick(ARRIVE)), 0.0, 1.0)


## La carta señalada mientras se da la vuelta; quieta la dibuja la mesa.
func _draw_turning() -> void:
	if not _it.has("to") or float(_it["go"]) >= 0.0 or _visual.active.get("mode", "") != "flip" or not is_same(_visual.active.get("family_tag"), _it["tag"]): return
	var f := clampf(_tick() / maxf(float(_visual.active["frames"]), 1.0), 0.0, 1.0)
	var pose := _lying(_it["cell"], _it["victim"])
	pose["h"] = 26.0 * sin(f * PI)
	var side := cos(f * PI)
	Paint.card(_face, _squeezed(_quad(pose), maxf(absf(side), 0.04)), _card_texture(int(_it["victim"]["card"]), side < 0.0))


# --- Trap Master -------------------------------------------------------------------------------

func _draw_trap() -> void:
	_draw_turning()
	var near := _near(_it.get("to", _it["at"]))
	var home := _spot(_it["at"]) - Vector2(0, 38)
	var spin := _time * 26.0
	if not _it.has("to"):
		var rise := clampf(float(_it["age"]) / 0.35, 0.0, 1.0)
		_draw_saw(home + Vector2(0, 30.0 * (1.0 - ease(rise, 0.4))), 37.0 * (0.3 + 0.7 * rise), spin, 1.0, _presence())
		return
	var prey := _spot(_it["to"])
	var stand := prey + Vector2(0, 58.0 * near)
	if float(_it["go"]) < 0.0:
		var f := smoothstep(0.0, 1.0, _way())
		for k in (3 if f < 1.0 else 1):
			_draw_saw(home.lerp(stand, maxf(f - 0.1 * (2 - k if f < 1.0 else 0), 0.0)), 36.0, spin, lerpf(1.0, 0.6, f), _presence() * (1.0 if k == 2 or f >= 1.0 else 0.22))
		return
	var t := _part()
	var cut := smoothstep(0.04, 0.34, t)
	var apart := ease(clampf((t - 0.26) / 0.74, 0.0, 1.0), 0.6)
	var quad: PackedVector2Array = _it["rest"]
	var gone := 1.0 - smoothstep(0.68, 1.0, t)
	for half: Array in [[Vector2(0, 0), Vector2(0.52, 0), Vector2(0.46, 1), Vector2(0, 1)], [Vector2(0.52, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0.46, 1)]]:
		# Cada mitad cae hacia su lado de la pantalla.
		var side := (1.0 if half[0].x > 0.0 else -1.0) * (1.0 if quad[1].x > quad[0].x else -1.0)
		_piece(quad, half, _it["front"], Vector2(side * (3.0 * cut + 34.0 * apart), 26.0 * apart * apart) * near, side * (0.06 * cut + 0.75 * apart), Color(1, 1, 1, gone))
	_draw_saw(stand.lerp(prey - Vector2(0, 86.0 * near), smoothstep(0.0, 0.5, t)), 36.0, spin, 0.28, 1.0 - smoothstep(0.42, 0.62, t))
	_dust(prey + Vector2(0, 8), Vector2(58, 30) * near, (t - 0.28) / 0.72, 16, 30, Color(0.6, 0.54, 0.46, 0.55))


func _draw_trap_shine() -> void:
	if not _it.has("to") or float(_it["go"]) < 0.0: return
	var t := _part()
	var near := _near(_it["to"])
	var prey := _spot(_it["to"])
	var left := 1.0 - smoothstep(0.34, 0.6, t)
	if left > 0.0:
		var low := prey + Vector2(0, 34.0 * near)
		var high := low - Vector2(0, 68.0 * near * smoothstep(0.04, 0.34, t))
		_shine.draw_line(low, high, Color(1.0, 0.75, 0.35, 0.5 * left), 6.0, true)
		_shine.draw_line(low, high, Color(1.0, 0.96, 0.8, left), 2.0, true)
	_sparks_from(prey + Vector2(0, 30.0 * near), Vector2(0, 1), t / 0.5, 30, 70.0 * near)


## Chispas de un corte, abiertas alrededor de `way`.
func _sparks_from(at: Vector2, way: Vector2, t: float, count: int, reach: float) -> void:
	if t <= 0.0 or t >= 1.0: return
	_rng.seed = _it["seed"]
	for i in count:
		var ray := way.rotated(_rng.randf_range(-1.3, 1.3)) * reach * _rng.randf_range(0.3, 1.1)
		var f := clampf(t * 1.4 - _rng.randf() * 0.4, 0.0, 1.0)
		if f <= 0.0 or f >= 1.0: continue
		_shine.draw_line(at + ray * maxf(f - 0.16, 0.0), at + ray * f, Color(Color(_it["tone"]).lightened(0.45), 1.0 - f), 1.6, true)


# --- Armed Ninja -------------------------------------------------------------------------------

func _hook(f: float) -> Vector2:
	var a := _spot(_it["at"]) - Vector2(20, 70)
	var b := _spot(_it["to"])
	return a.lerp(b, f) + Vector2(-46.0 if b.x > 400.0 else 46.0, 0) * sin(f * PI)


func _draw_ninja() -> void:
	_draw_turning()
	var home := _spot(_it["at"])
	var stand := home - Vector2(0, 56)
	var smoke := Color(0.62, 0.68, 0.82, 0.8)
	if float(_it["go"]) < 0.0:
		var aimed := float(_it.get("aimed", 0.0))
		var shown := clampf((float(_it["age"]) - 0.08) / 0.14, 0.0, 1.0) * _presence()
		_cutout("ninja", stand, Vector2(140, 140), 0.0, Color(1, 1, 1, shown * (1.0 - smoothstep(0.16, 0.3, aimed))))
		_dust(home - Vector2(0, 8), Vector2(56, 34), float(_it["age"]) / 0.6, 18, 38, smoke)
		if not _it.has("to"): return
		_dust(stand + Vector2(0, 24), Vector2(48, 58), (aimed - 0.1) / 0.5, 19, 38, smoke)
		# La hoz vuela y espera dando vueltas a la carta.
		var f := ease(_way(), 0.7)
		var wait := maxf(aimed - float(_pick(ARRIVE)), 0.0)
		var loop := Vector2(sin(wait * 11.0), 1.0 - cos(wait * 11.0)) * Vector2(-34, -17) * minf(wait / 0.2, 1.0) * _near(_it["to"])
		for k in range(2 if f < 1.0 else 0, -1, -1):
			_cutout("sickle", _hook(maxf(f - 0.09 * k, 0.0)) + loop, Vector2(118, 118), _time * 21.0 - 0.5 * k, Color(1, 1, 1, _presence() * float([1.0, 0.35, 0.18][k])), Vector2(0.24, 0.3))
		return
	var t := _part()
	var near := _near(_it["to"])
	var prey := _spot(_it["to"])
	var beside := Vector2(prey.x + (104.0 if prey.x < 610.0 else -104.0) * near, maxf(prey.y - 16.0, 74.0))
	var quad: PackedVector2Array = _it["rest"]
	var fly := ease(clampf((t - 0.3) / 0.7, 0.0, 1.0), 0.45)
	if t < 0.3: Paint.card(_face, quad, _it["front"])
	else:
		for shape: Array in [[Vector2(0, 0), Vector2(0.95, 0), Vector2(0.5, 0.5), Vector2(0, 0.42)], [Vector2(0.95, 0), Vector2(1, 0), Vector2(1, 0.6), Vector2(0.5, 0.5)],
				[Vector2(1, 0.6), Vector2(1, 1), Vector2(0.1, 1), Vector2(0.5, 0.5)], [Vector2(0.1, 1), Vector2(0, 1), Vector2(0, 0.42), Vector2(0.5, 0.5)]]:
			var hub: Vector2 = (shape[0] + shape[1] + shape[2] + shape[3]) / 4.0
			var way := (quad[0].lerp(quad[1], hub.x).lerp(quad[3].lerp(quad[2], hub.x), hub.y) - _middle(quad)).normalized()
			_piece(quad, shape, _it["front"], way * 46.0 * near * fly + Vector2(0, 34.0 * fly * fly), way.x * 1.6 * fly, Color(1, 1, 1, 1.0 - smoothstep(0.6, 1.0, t)))
	if _it["full"]:
		_cutout("ninja", beside, Vector2(136, 136) * near, 0.0, Color(1, 1, 1, smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.55, 0.72, t))))
		_dust(beside + Vector2(0, 20), Vector2(44, 56), (t - 0.48) / 0.52, 16, 36, smoke)


func _draw_ninja_light() -> void:
	if not _it.has("to") or float(_it["go"]) >= 0.0 or _way() >= 1.0: return
	var f := ease(_way(), 0.7)
	if f < 0.03: return
	var path := []
	for k in 16: path.append([_hook(lerpf(maxf(f - 0.45, 0.0), f, k / 15.0)), 0.2 + 0.8 * k / 15.0, k / 15.0 * _presence()])
	_tube(_light, path, FROST)


func _draw_ninja_shine() -> void:
	if not _it.has("to") or float(_it["go"]) < 0.0: return
	var t := _part()
	var near := _near(_it["to"])
	var prey := _spot(_it["to"])
	var left := 1.0 - smoothstep(0.34, 0.6, t)
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		var shown := clampf((t - 0.02 - 0.12 * i) / 0.12, 0.0, 1.0)
		if shown <= 0.0 or left <= 0.0: continue
		var path := []
		for k in 18:
			var f := shown * k / 17.0
			path.append([prey + Vector2(lerpf(-60, 60, f) * side + 8.0 * sin(f * PI), lerpf(58, -58, f) - 8.0 * sin(f * PI)) * near, 0.25 + 0.9 * sin(f * PI), left])
		_tube(_shine, path, FROST)
	_sparks_from(prey, Vector2(0, -1), (t - 0.24) / 0.6, 26, 88.0 * near)
	_sparks_from(prey, Vector2(0, 1), (t - 0.24) / 0.6, 26, 80.0 * near)


# --- Reaper of the Cards -----------------------------------------------------------------------

func _draw_reaper() -> void:
	_draw_turning()
	var murk := Color(0.17, 0.1, 0.26, 0.6)
	var home := _spot(_it["at"])
	_dust(home, Vector2(48, 40), float(_it["age"]) / 0.9, 14, 40, murk)
	if not _it.has("to"): return
	var near := _near(_it["to"])
	var prey := _spot(_it["to"])
	var stand := Vector2(prey.x + 20.0 * near, maxf(prey.y - 54.0 * near, 70.0))
	var size := Vector2(167, 167) * near
	if float(_it["go"]) < 0.0:
		# Su sombra sale de la carta y se estira hasta la elegida.
		var way := _way()
		var long := home - prey
		var grown := ease(clampf(way / 0.55, 0.0, 1.0), 0.5)
		var shade := (1.0 - smoothstep(0.6, 1.0, way)) * _presence()
		if long.length() > 8.0: _cutout("reap", home, Vector2(100, long.length() * 1.05 * grown), long.angle() - PI / 2, Color(0.03, 0.01, 0.06, 0.85 * shade), Vector2(0.45, 0.95))
		var born := smoothstep(0.55, 1.0, way)
		_dust(prey, Vector2(62, 50) * near, float(_it["aimed"]) / 1.4, 20, 44, murk)
		_cutout("reap", stand + Vector2(0, 26.0 * (1.0 - born) + 3.0 * sin(_time * 5.0)), size, 0.0, Color(1, 1, 1, born * _presence()))
		return
	var t := _part()
	var wind := smoothstep(0.0, 0.2, t) * (1.0 - smoothstep(0.2, 0.34, t))
	var blow := smoothstep(0.2, 0.36, t)
	var quad: PackedVector2Array = _it["rest"]
	if t < 0.3: Paint.card(_face, quad, _it["front"])
	else: _draw_severed(quad, _split(quad, SLASH), t, near)
	_cutout("reap", stand + Vector2(62, 6) * near * blow - Vector2(0, 12) * wind, size, -0.35 * wind + 0.8 * blow, Color(1, 1, 1, 1.0 - smoothstep(0.56, 0.82, t)))
	_dust(prey, Vector2(70, 50) * near, (t - 0.3) / 0.7, 16, 40, murk)


## Las dos mitades de una carta cortada por el centro en la direccion `way` de la pantalla:
## [trozo en fracciones de la carta, hacia donde se aparta].
func _split(quad: PackedVector2Array, way: Vector2) -> Array:
	var along := Transform2D(quad[1] - quad[0], quad[3] - quad[0], Vector2.ZERO).affine_inverse().basis_xform(way).normalized() * 9.0
	var middle := Vector2(0.5, 0.5)
	var out := []
	for side: Vector2 in [along.orthogonal(), -along.orthogonal()]:
		var half: PackedVector2Array = Geometry2D.intersect_polygons(PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2.ONE, Vector2(0, 1)]),
			PackedVector2Array([middle - along, middle + along, middle + along + side, middle - along + side]))[0]
		var hub := Vector2.ZERO
		for uv in half: hub += uv / half.size()
		var push := way.orthogonal().normalized()
		out.append([Array(half), push * signf(push.dot(_on_card(quad, hub) - _on_card(quad, middle)))])
	return out


## Carta cortada, con `t` desde el corte (0.3) hasta el final (1): se abre en dos, pierde el color
## y se hace ceniza mientras sale su alma.
func _draw_severed(quad: PackedVector2Array, halves: Array, t: float, near: float) -> void:
	var apart := ease(clampf((t - 0.3) / 0.4, 0.0, 1.0), 0.35)
	var ash := clampf((t - 0.54) / 0.42, 0.0, 1.0)
	for half: Array in halves:
		var push: Vector2 = half[1] * 20.6 * near * apart
		var turn := 0.16 * signf(half[1].y) * apart
		if ash > 0.0: _draw_ash(quad, half[0], push, turn, ash, near)
		else:
			_piece(quad, half[0], _it["grey"], push, turn, Color.WHITE)
			_piece(quad, half[0], _it["front"], push, turn, Color(1, 1, 1, 1.0 - smoothstep(0.4, 0.52, t)))
	var soul := clampf((t - 0.46) / 0.42, 0.0, 1.0)
	if soul <= 0.0: return
	var ghost := _turned(quad, -0.35 * soul, _middle(quad) - Vector2(16.0, 84.0) * near * ease(soul, 0.6), 1.0 + 0.15 * soul)
	var seen := smoothstep(0.0, 0.15, soul) * (1.0 - soul)
	Paint.glow(_face, ghost, RIPPLE, 0.8 * seen)
	Paint.card(_face, ghost, _it["front"], Color(0.9, 0.72, 1.0, 0.65 * seen))


## Media carta gris que se hace ceniza de derecha a izquierda.
func _draw_ash(quad: PackedVector2Array, half: Array, push: Vector2, turn: float, f: float, near: float) -> void:
	const COLUMNS := 12
	const ROWS := 17
	var shape := PackedVector2Array(half)
	var hub := Vector2.ZERO
	for uv in shape: hub += _on_card(quad, uv) / shape.size()
	_rng.seed = _it["seed"]
	for y in ROWS:
		for x in COLUMNS:
			var lag := _rng.randf()
			var drift := Vector2(_rng.randf_range(30, 90), _rng.randf_range(-46, 6)) * near
			var a := Vector2(x, y) / Vector2(COLUMNS, ROWS)
			var b := Vector2(x + 1, y + 1) / Vector2(COLUMNS, ROWS)
			for uvs: PackedVector2Array in Geometry2D.intersect_polygons(PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]), shape):
				var points := PackedVector2Array()
				for uv in uvs: points.append(hub + push + (_on_card(quad, uv) - hub).rotated(turn))
				var across := clampf((points[0].x - _middle(quad).x) / (44.0 * near) + 0.5, 0.0, 1.0)
				var since := (f * 1.35 - 0.5 * (1.0 - across) - 0.35 * lag) / 0.5
				if since <= 0.0:
					for k in range(1, points.size() - 1):
						_face.draw_primitive([points[0], points[k], points[k + 1]], [Color.WHITE, Color.WHITE, Color.WHITE], [uvs[0], uvs[k], uvs[k + 1]], _it["grey"])
				elif since < 1.0: _face.draw_circle(points[0] + drift * since, 2.1 * near * (1.0 - 0.7 * since), Color(0.68, 0.66, 0.7, 1.0 - since))


func _on_card(quad: PackedVector2Array, uv: Vector2) -> Vector2:
	return quad[0].lerp(quad[1], uv.x).lerp(quad[3].lerp(quad[2], uv.x), uv.y)


## Tajo que cruza la carta de lado a lado: halo violeta, hoja y filo blanco.
func _draw_slash(prey: Vector2, near: float, shown: float, left: float, tones := SLASH_TONES, path := SLASH) -> void:
	if shown <= 0.02 or left <= 0.0: return
	var way := path * near
	var normal := way.orthogonal().normalized() * near
	for i in 3:
		var wide: float = [17.0, 9.0, 3.6][i] * (0.35 + 0.65 * left)
		var tone: Color = tones[i]
		var last := []
		for k in 33:
			var f := shown * k / 32.0
			var swell := sin(f * PI) * (1.0 if shown >= 1.0 else smoothstep(0.0, 0.35, float(k) / 32.0))
			var at := prey + way * (f * 2.0 - 1.0) + normal * 9.0 * (sin(f * PI) - 1.0)
			var now := [at - normal * wide * swell, at + normal * wide * 0.55 * swell]
			var ink := Color(tone, tone.a * left)
			if k > 0: _blend(_shine, [last[0], now[0], now[1], last[1]], [ink, ink, ink, ink])
			last = now


func _draw_reaper_shine() -> void:
	if not _it.has("to") or float(_it["go"]) < 0.0: return
	var t := _part()
	var near := _near(_it["to"])
	var prey := _spot(_it["to"])
	var shown := smoothstep(0.2, 0.32, t)
	var left := 1.0 - smoothstep(0.42, 0.64, t)
	_draw_slash(prey, near, shown, left)
	# Destello del golpe y chispas hacia donde va la hoja.
	var flash := smoothstep(0.24, 0.3, t) * (1.0 - smoothstep(0.3, 0.46, t))
	if flash > 0.0: _blob(_shine, prey, Vector2(150, 120) * near, Color(0.86, 0.7, 1.0, 0.75 * flash))
	_sparks_from(prey, SLASH.normalized(), (t - 0.27) / 0.45, 34, 120.0 * near)
	_motes(_it["to"], 46.0, 90.0, RIPPLE, 22, 0.8 * sin(clampf((t - 0.25) / 0.75, 0.0, 1.0) * PI), 8)


# --- The Stern Mystic --------------------------------------------------------------------------

func _eye_at() -> Vector2:
	return _spot(_it["at"]) + Vector2(8, -79)


func _draw_mystic_light() -> void:
	var eye: float = _it["eye"]
	for k in (3 if _it["full"] else 1):
		var f := fposmod(float(_it["age"]) * 0.8 + k / 3.0, 1.0)
		if float(_it["age"]) < 1.6: _ring(_it["at"], 40.0 + 105.0 * f, Color(SUN, 0.8 * eye * (1.0 - f)), 1.4)
	var from := _eye_at()
	for it: Dictionary in _it["open"]:
		var power := minf(float(it["age"]) / 0.15, 1.0) * (1.0 - clampf(float(it["close"]) / _closing(), 0.0, 1.0)) * (0.5 if float(it["age"]) < 0.8 else 0.22)
		var to := _spot(it["lying"]["at"])
		var side := (to - from).normalized().orthogonal() * 26.0 * _near(it["lying"]["at"])
		_light.draw_primitive(PackedVector2Array([from, to - side, to + side]), PackedColorArray([Color(SUN, power), Color(SUN, power * 0.35), Color(SUN, power * 0.35)]), PackedVector2Array())
	if _it.has("to") and float(_it["aimed"]) < 0.5: _blob(_light, _spot(_it["to"]), Vector2(120, 110), Color(SUN, 0.8 * (1.0 - float(_it["aimed"]) / 0.5)))


func _draw_mystic() -> void:
	_cutout("mystic", _spot(_it["at"]) - Vector2(12, 55), Vector2(167, 167), 0.0, Color(1, 1, 1, float(_it["eye"]) * (float(_it.get("dim", 0.95)) if _it["full"] else 0.4)))
	for it: Dictionary in _it["open"]:
		var pose: Dictionary = it["lying"]
		var at: Vector2 = pose["at"]
		var f := clampf(float(it["age"]) / (0.3 if _it["full"] else 0.16), 0.0, 1.0)
		if float(it["close"]) >= 0.0: f = 1.0 - clampf(float(it["close"]) / _closing(), 0.0, 1.0)
		var up := smoothstep(0.0, 1.0, f)
		var side := cos(up * PI)
		# De tumbada en su casilla a grande y derecha.
		var quad := Paint.quad(_spot(at) - Vector2(0, 4.0 * up), DuelGeometry.FIELD_SIZE * _near(at) * lerpf(1.0, 1.38 if _it["full"] else 1.2, up), wrapf(float(pose["roll"]), -PI, PI) * (1.0 - up))
		quad = _squeezed(quad, maxf(absf(side), 0.04))
		Paint.shade(_face, quad, Vector2(4, 7) * up, 0.4 * up)
		if side < 0.0: Paint.glow(_face, quad, SUN, 0.9 * up)
		Paint.card(_face, quad, it["front"] if side < 0.0 else Assets.texture(BACK_TEXTURE))


func _draw_mystic_shine() -> void:
	if _it["full"] or not _it["open"].is_empty(): _blob(_shine, _eye_at(), Vector2(54, 24) * (0.75 + 0.25 * sin(_time * 12.0)), Color(1.0, 0.9, 0.55, _it["eye"]))


# --- Exodia ------------------------------------------------------------------------------------

func _place_of(angle: float, scaled := 1.0) -> Vector2:
	return SEAL_AT + Vector2.from_angle(angle) * SEAL_SIZE * scaled


## Fuerza de todo el conjunto; se apaga al final.
func _remain() -> float:
	return 1.0 - smoothstep(0.9, 1.0, _part()) if float(_it["go"]) >= 0.0 else 1.0


func _draw_seal_light() -> void:
	var t := _part()
	var rise := maxf(float(_it["u"]), 0.0)
	var power := (0.2 * rise + 0.8 * smoothstep(0.0, 0.12, t)) * _remain()
	var shown := clampf(rise * 0.9 + t / 0.1, 0.0, 1.0)
	if power <= 0.0: return
	var star := PackedVector2Array()
	for i in STAR.size() - 1:
		var f := clampf(shown * 5.0 - i, 0.0, 1.0)
		if f <= 0.0: break
		var a := _place_of(deg_to_rad(STAR[i]))
		if star.is_empty(): star.append(a)
		star.append(a.lerp(_place_of(deg_to_rad(STAR[i + 1])), f))
	_line(star, Color(SUN, power), 1.6)
	for scaled: float in [1.0, 1.15]:
		var ring := PackedVector2Array()
		for i in int(80 * shown) + 1: ring.append(_place_of(-PI / 2 + i * TAU / 80, scaled))
		_line(ring, Color(SUN, power), 1.5)
	for i in 48:
		var a := i * TAU / 48 + _time * 0.35
		_light.draw_line(_place_of(a, 1.03), _place_of(a, 1.11), Color(SUN, 0.6 * power * shown), 1.2, true)
	_blob(_light, SEAL_AT, Vector2(420, 340), Color(SUN, 0.5 * power * smoothstep(0.02, 0.15, t)))
	_blob(_light, SEAL_AT - Vector2(0, 30), Vector2(330, 420), Color(1.0, 0.6, 0.2, 0.6 * smoothstep(0.16, 0.3, t) * _remain()))


## Exodia sale de su ilustracion, con los bordes fundidos.
func _draw_titan(at: Vector2, size: float, alpha: float) -> void:
	const CELLS := 18
	var texture: Texture2D = _it["texture"]
	if texture == null or alpha <= 0.0: return
	var art: Rect2 = ART[int(texture.has_meta("enlarged"))]
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var tones := PackedColorArray()
	var faces := PackedInt32Array()
	for y in CELLS + 1:
		for x in CELLS + 1:
			var uv := Vector2(x, y) / CELLS
			var edge := clampf((1.0 - ((uv - Vector2(0.5, 0.44)) / Vector2(0.56, 0.58)).length()) * 4.2, 0.0, 1.0)
			edge *= clampf((minf(uv.x, 1.0 - uv.x) - 0.015) / 0.09, 0.0, 1.0) * clampf((uv.y - 0.012) / 0.05, 0.0, 1.0) * (1.0 - smoothstep(0.8, 1.0, uv.y))
			points.append(at + (uv - Vector2(0.5, 0.5)) * size)
			uvs.append(art.position + uv * art.size)
			tones.append(Color(1, 1, 1, edge * alpha))
			if x < CELLS and y < CELLS:
				var i := y * (CELLS + 1) + x
				faces.append_array(PackedInt32Array([i, i + 1, i + CELLS + 2, i, i + CELLS + 2, i + CELLS + 1]))
	RenderingServer.canvas_item_add_triangle_array(_face.get_canvas_item(), faces, points, tones, uvs, PackedInt32Array(), PackedFloat32Array(), texture.get_rid())


## Exodia en este momento: [centro, tamaño, presencia].
func _titan() -> Array:
	var t := _part()
	var born := smoothstep(0.17, 0.34, t)
	var near := smoothstep(0.42, RAY - 0.03, t)
	var recoil := sin(clampf((t - RAY) / 0.12, 0.0, 1.0) * PI) * 6.0
	return [Vector2(525, 205.0 - 48.0 * born + 120.0 * near - recoil * _ahead()), lerpf(287.0, 366.0, near), born * _remain()]


func _mouth() -> Vector2:
	var titan := _titan()
	return Vector2(titan[0]) + Vector2(0, -0.075 * float(titan[1]))


func _draw_exodia() -> void:
	var t := _part()
	var rise := maxf(float(_it["u"]), 0.0)
	if float(_it["go"]) >= 0.0:
		var titan := _titan()
		_draw_titan(titan[0], titan[1], titan[2])
	var pieces: Array = _it["pieces"]
	# Las piezas se quedan en el sello hasta que Exodia crece y las absorbe.
	var taken := smoothstep(0.4, 0.55, t)
	for i in pieces.size():
		var piece: Dictionary = pieces[i]
		var f := smoothstep(0.0, 1.0, clampf((rise - 0.12 * i) / 0.5, 0.0, 1.0))
		var from: PackedVector2Array = piece["from"]
		var at := _middle(from).lerp(_place_of(float(piece["place"]), 1.0 - 0.75 * taken), f) + Vector2(0, _ahead() * 26.0 * sin(f * PI) + 2.0 * sin(_time * 3.0 + i) * f)
		var size := Vector2(from[0].distance_to(from[1]), from[1].distance_to(from[2])).lerp(Vector2(52, 75) * (1.0 - 0.6 * taken), f)
		var quad := Paint.quad(at, size, (from[1] - from[0]).angle() * (1.0 - f) + 0.16 * sin(f * PI) * (1 if i % 2 else -1))
		# La cabeza deja su sitio a Exodia.
		var alpha := (1.0 - taken) * (1.0 - smoothstep(0.24, 0.34, t) * float(is_equal_approx(piece["place"], -PI / 2)))
		if alpha <= 0.0: continue
		Paint.glow(_face, quad, SUN, (0.4 + 0.6 * f) * alpha)
		Paint.card(_face, quad, piece["texture"], Color(1, 1, 1, alpha))


func _draw_exodia_shine() -> void:
	var rise := maxf(float(_it["u"]), 0.0)
	_rng.seed = 21
	for i in 46:
		var spot := _place_of(_rng.randf() * TAU, 1.3 * sqrt(_rng.randf()))
		var life := fposmod(_rng.randf() + _time * _rng.randf_range(0.5, 1.1), 1.0)
		_spark(spot - Vector2(0, 60.0 * life), _rng.randf_range(4, 13), Color(SUN, 0.9 * rise * _remain() * sin(life * PI)))
	if float(_it["go"]) < 0.0: return
	var t := _part()
	var mouth := _mouth()
	var charge := smoothstep(0.42, RAY, t) * (1.0 - smoothstep(0.86, 0.96, t))
	if charge > 0.0: _blob(_shine, mouth, Vector2(90, 70) * (0.4 + 0.9 * charge) * (1.0 + 0.12 * sin(_time * 40.0)), Color(1.0, 0.85, 0.5, charge))
	var ray := (t - RAY) / (1.0 - RAY)
	if ray <= 0.0: return
	# Rayo hacia el rival, mas ancho cuanto mas lejos.
	var far := smoothstep(0.0, 0.14, ray)
	var left := 1.0 - smoothstep(0.7, 0.92, ray)
	var end := Vector2(mouth.x, lerpf(mouth.y, -30.0 if _ahead() < 0.0 else 630.0, far))
	if left > 0.0 and far > 0.0:
		for layer: Array in [[1.5, Color(1.0, 0.45, 0.12, 0.45)], [0.95, Color(1.0, 0.75, 0.3, 0.7)], [0.5, Color(1.0, 0.97, 0.85, 1.0)]]:
			var wide: float = float(layer[0]) * left * (1.0 + 0.06 * sin(_time * 50.0))
			var tone := Color(layer[1], float(layer[1].a) * left)
			var clear := Color(tone, 0)
			for k: float in [-1.0, 1.0]: _blend(_shine, [mouth, end, end + Vector2(94.0 * wide * k * far, 0), mouth + Vector2(15.0 * wide * k, 0)], [tone, tone, clear, clear])
	_flash(mouth, Color(1.0, 0.85, 0.5), ray / 0.4)
	_blob(_shine, end, Vector2(520, 260), Color(1.0, 0.8, 0.45, 0.9 * far * left))


# --- dibujo ------------------------------------------------------------------------------------

func _dark() -> float:
	var depth: float = 0.34 if _it.get("full", true) else 0.18
	match str(_it.get("kind", "")):
		"mystic": return depth * float(_it["eye"])
		"exodia": return 0.6 * maxf(float(_it["u"]), 0.0) * _remain()
		"trap", "ninja", "reap":
			if float(_it["go"]) >= 0.0: return depth * (1.0 - smoothstep(0.7, 1.0, _part()))
			return depth * _way() * _presence()
	return super()


func _draw_light() -> void:
	var kind := str(_it.get("kind", ""))
	if kind == "exodia":
		_draw_seal_light()
		return
	super()
	if kind == "mystic": _draw_mystic_light()
	if kind == "ninja": _draw_ninja_light()
	if _it.has("to") and kind in ["trap", "ninja", "reap"]: _blob(_light, _spot(_it["to"]), Vector2(190, 160), Color(_it["tone"], 0.55 * _way() * _presence() * (1.0 - smoothstep(0.6, 1.0, _part()))))


func _draw_face() -> void:
	var kind := str(_it.get("kind", ""))
	if kind == "exodia":
		_draw_exodia()
		return
	super()
	match kind:
		"trap": _draw_trap()
		"ninja": _draw_ninja()
		"reap": _draw_reaper()
		"mystic": _draw_mystic()


func _draw_shine() -> void:
	var kind := str(_it.get("kind", ""))
	if kind == "exodia":
		_draw_exodia_shine()
		return
	super()
	match kind:
		"trap": _draw_trap_shine()
		"ninja": _draw_ninja_shine()
		"reap": _draw_reaper_shine()
		"mystic": _draw_mystic_shine()
