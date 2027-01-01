extends "res://scenes/duel/duel_machine_kit_kaiba.gd"
## Las magias de campo de Kaiba (Pen de Kaiba, K27): cada terreno llega a su manera. Un frente sale de la
## carta de campo, detras se ve el terreno en marcha y, debajo, la mesa ya es la nueva: la cambia
## duel_field_visual.gd con el mismo frente (`reveal`). Al final todo se hunde y no queda nada.
## Las reparte duel_spell_families_kaiba.gd, que les pasa el tramo del motor (`u`, 0-1).

const SECONDS := 2.6               # lo que dura el tramo entero, a velocidad normal
const WAVE := 0.14                 # `u` en que el frente sale de la carta
const ARRIVED := 0.62              # y en que ha cruzado la mesa
const LEAVES := 0.72               # empieza a retirarse
const REACH := 650.0
const FAR := 20000.0               # el agua avanza recta: su circulo tiene el centro muy lejos
const MIDDLE := Vector2(525, 300)
const HALF := Vector2(284, 240)    # semilados de la mesa que cubre el suelo

const LANDS := {333: "sea", 1126: "sea", 329: "pines", 332: "grass", 1125: "oaks", 1127: "lava", 330: "mesas", 331: "peaks",
	334: "night", 1130: "night", 1129: "glare", 1128: "gale"}

const PINE := Color(0.42, 0.90, 0.24)

const FLOOR := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float t = 0.0;
uniform float front = 0.0;
uniform float gone = 0.0;                        // 0-1: se deshace a manchas
uniform float way = 0.0;                         // el agua avanza recta: 1 a la derecha, -1 a la izquierda
uniform vec2 from;
uniform vec3 tone : source_color;
varying vec2 at;
float h(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 q) { vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { at = VERTEX.xz * 100.0; }
void fragment() {
	vec2 q = at + vec2(280.0, 240.0);
	float far = way == 0.0 ? distance(at, from) - 26.0 * n(q * 0.03) : at.x * way + 290.0 - 10.0 * n(q * 0.05 + t);
	float edge = front - far;
	vec2 d = abs(at);
	float rim = min(min(284.0 - d.x, 240.0 - d.y), (478.0 - d.x - d.y) * 0.7071);
	if (edge < 0.0 || rim < 0.0) discard;
	vec3 c = vec3(0.0);
	float a = 0.0;
%s
	float left = smoothstep(gone * 1.25 - 0.25, gone * 1.25, n(q * 0.028) * 0.7 + n(q * 0.09) * 0.3) * smoothstep(0.0, 9.0, rim);
	ALBEDO = c * left;
	ALPHA = a * left;
}
"""
const RIM := "\tc += mix(tone, vec3(1.0), 0.25) * smoothstep(26.0, 0.0, edge) * 1.1;"
const WATER := """	float w = n(q * 0.035 + vec2(-t * 2.4 * way, t * 0.5)) * 0.6 + n(q * 0.09 + vec2(-t * 3.0 * way, -t)) * 0.4;
	float foam = smoothstep(56.0, 0.0, edge) * (0.5 + 0.5 * n(q * 0.16 + t * 3.0));
	c = mix(vec3(0.0, 0.08, 0.26), mix(vec3(0.02, 0.34, 0.66), tone, 0.25), w) + vec3(0.35, 0.85, 1.0) * smoothstep(0.07, 0.0, abs(w - 0.5)) * 0.55 + vec3(0.9, 1.0, 1.0) * foam;
	a = 0.62 + 0.38 * foam;"""
const ROOTS := """	vec2 g = abs(fract(q / 39.0) - 0.5) * 39.0;
	float w = n(q * 0.022) * 0.7 + n(q * 0.05) * 0.3;
	float vein = smoothstep(1.3, 0.3, min(g.x, g.y)) * smoothstep(0.42, 0.62, w);
	c = tone * 0.09 + tone * vein * (0.56 + 0.19 * sin(t * 5.0 + w * 30.0));
	a = 0.45;
""" + RIM
const MAGMA := """	float w = n(q * 0.022) * 0.7 + n(q * 0.05) * 0.3;
	float vein = smoothstep(0.03, 0.0, abs(w - 0.5)) + 0.5 * smoothstep(0.09, 0.0, abs(w - 0.5));
	c = vec3(0.12, 0.02, 0.0) + vec3(0.55, 0.08, 0.0) * smoothstep(0.55, 0.75, w) + mix(vec3(1.0, 0.18, 0.02), vec3(1.0, 0.75, 0.2), vein) * vein * (0.82 + 0.28 * sin(t * 5.0 + w * 30.0));
	a = 0.45;
""" + RIM
## Placas de roca: la distancia a la junta entre las dos semillas mas cercanas.
const PLATES := """	vec2 k = q / 74.0;
	vec2 base = floor(k);
	float one = 9.0, two = 9.0;
	vec2 mine = vec2(0.0);
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 cell = base + vec2(float(x), float(y));
		float far_ = distance(k, cell + 0.15 + 0.7 * vec2(h(cell), h(cell + 7.3)));
		if (far_ < one) { two = one; one = far_; mine = cell; } else two = min(two, far_);
	}
	float crack = two - one;
	c = mix(vec3(0.05), tone * 0.30, 0.35 + 0.65 * h(mine)) * (0.7 + 0.5 * n(q * 0.12)) * smoothstep(0.0, 0.05, crack) + mix(tone, vec3(1.0), 0.2) * smoothstep(0.045, 0.0, crack) * (0.75 + 0.25 * sin(t * 6.0 + h(mine) * 6.0));
	a = 0.66;
""" + RIM
const PLASMA := """	float w = n(q * 0.016 + vec2(t * 0.5, -t * 0.3)) * 0.6 + n(q * 0.05 - vec2(t * 0.6, t * 0.2)) * 0.4;
	c = mix(vec3(0.010, 0.002, 0.025), tone * 0.28, smoothstep(0.30, 0.75, w)) + tone * smoothstep(0.022, 0.0, abs(w - 0.52)) * 0.95;
	a = 0.80;
""" + RIM
const RAYS := """	vec2 o = at - vec2(0.0, -38.0);
	vec2 g = abs(fract(q / 78.0 + 0.5) - 0.5) * 78.0;
	float ray = pow(0.5 + 0.5 * sin(atan(o.y, o.x) * 24.0 + t * 1.4), 6.0);
	c = tone * (smoothstep(1.4, 0.2, min(g.x, g.y)) * 0.75 + ray * 0.22 * smoothstep(380.0, 0.0, length(o))) + tone * 0.26 * smoothstep(270.0, 0.0, length(o));
	a = 0.10;
""" + RIM
const WINDS := """	vec2 o = at - vec2(0.0, -38.0);
	float far_ = length(o) / 520.0;
	float turn = atan(o.y, o.x);
	vec2 loop_ = vec2(cos(turn + far_ * 5.0 - t * 1.6), sin(turn + far_ * 5.0 - t * 1.6)) * 2.2;
	float sw = n(loop_ + vec2(far_ * 20.0, 3.0));
	c = tone * smoothstep(0.60, 0.92, sw) * 0.60 + tone * 0.05;
	a = 0.30;
""" + RIM
const CREST := """
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_opaque, shadows_disabled;
uniform float t = 0.0;
float h(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 q) { vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float w = n(vec2(UV.x * 26.0, UV.y * 5.0 - t * 7.0)) * 0.6 + n(vec2(UV.x * 60.0, UV.y * 9.0 - t * 11.0)) * 0.4;
	float lip = 0.10 + 0.13 * n(vec2(UV.x * 34.0, t * 4.0));
	if (UV.y < lip * 0.6) discard;
	float foam = smoothstep(lip + 0.12, lip * 0.6, UV.y) + smoothstep(0.62, 0.80, w) * 0.6;
	ALBEDO = mix(mix(vec3(0.01, 0.12, 0.36), vec3(0.10, 0.58, 0.95), w * (1.2 - UV.y * 0.6)), vec3(0.92, 1.0, 1.0), clamp(foam, 0.0, 1.0));
	ALPHA = clamp(0.72 + foam, 0.0, 1.0);
}
"""


## `cards`: [{at, roll, texture, hop}] de las casillas ocupadas; `hop` se llama con true al despegar y
## con false al posarse.
static func make(card: int, forge: Forge, place: Vector2, color: Color, cards: Array) -> Land:
	var what: String = LANDS.get(card, "grass")
	if what == "pines": color = PINE   # el verde de la carta y del relieve; el otro es comun con Yugi
	match what:
		"sea": return Sea.new(forge, place, color, cards)
		"lava": return Lava.new(forge, place, color)
		"night": return Night.new(forge, place, color)
		"glare": return Glare.new(forge, place, color)
		"gale": return Gale.new(forge, place, color, cards)
	return Grove.new(forge, place, color, what)


# --- lo comun ----------------------------------------------------------------------------------

class Land extends "res://scenes/duel/duel_machine_kit_kaiba.gd":
	const HOP := 62.0
	const WIDE := 170.0                # lo que ocupa la ola de cartas que saltan
	const LEAD := 40.0

	var front := 0.0
	var way := 0.0
	var _floor: MeshInstance3D
	var _cards := []
	var _home: Array
	var _lamps := []
	var _white: OmniLight3D


	func _init(forge: Forge, place: Vector2, color: Color, body: String, cards := []) -> void:
		super(forge, place, color)
		_home = frame_light(place, tone)
		var sheet: Mesh = f._kept(["land floor"], func() -> Mesh:
			var mesh := PlaneMesh.new()
			mesh.size = HALF * 2.0 * S
			return mesh)
		_floor = f.add(sheet, f.paint(FLOOR % body, {"tone": tone, "from": place - MIDDLE}), Transform3D(Basis.IDENTITY, Forge.place(MIDDLE.x, MIDDLE.y, 1.2)), null, false)
		for one: Dictionary in cards:
			var sheet_ := f.card(one["texture"])
			sheet_.visible = false
			_cards.append({"node": sheet_, "info": one, "up": false})
		for i in 3: _lamps.append(f.lamp(Forge.place(400 + 125 * i, 300, 70), tone, 0.0, 3.0))
		_white = f.lamp(Forge.place(525, 380, 190), Color(0.9, 0.95, 1.0), 0.0, 6.0)


	## Lo que lleva andado el frente cuando pasa por ese punto de la mesa.
	func reaches(place: Vector2) -> float:
		return place.distance_to(at) if way == 0.0 else (place.x - MIDDLE.x) * way + 290.0


	## Radio del circulo con que duel_field_visual.gd descubre la mesa nueva, y su centro.
	func reveal() -> float: return front if way == 0.0 else FAR + front - 10.0
	func origin() -> Vector2: return at if way == 0.0 else Vector2(MIDDLE.x - way * (290.0 + FAR), MIDDLE.y)


	## 0-1: lo crecida que esta una pieza de ese punto; se pasa un poco y luego encaja.
	func _grown(place: Vector2, long := 130.0) -> float:
		return land(front - reaches(place), 0.0, long, 1.2)


	func pose(u: float) -> void:
		var t := u * SECONDS
		var f_ := clampf((u - WAVE) / (ARRIVED - WAVE), 0.0, 1.0)
		var gone := smoothstep(LEAVES, 0.96, u)
		front = REACH * f_ * (0.55 + 0.45 * f_)
		power(smoothstep(0.0, 0.08, u) * (1.0 - smoothstep(0.84, 1.0, u)))
		dial_frame(_home, smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.5, 0.7, u)))
		_floor.visible = front > 0.5 and gone < 1.0
		tune(_floor, {"t": t, "front": front, "gone": gone, "way": way})
		for card: Dictionary in _cards: _pose_card(card, clampf((front + LEAD - reaches(card["info"]["at"])) / WIDE, 0.0, 1.0))
		_work(t, 1.0 - gone)


	## Las piezas de cada terreno. `stay` baja de 1 a 0 al retirarse.
	func _work(_t: float, _stay: float) -> void: pass


	## Luces de color repartidas por la mesa, encendidas segun pasa el frente, y la blanca que da relieve.
	func _shine(colored: float, white: float, stay: float) -> void:
		for i in 3: _lamps[i].light_energy = colored * stay * smoothstep(0.0, 120.0, front - reaches(Vector2(400 + 125 * i, 300)))
		_white.light_energy = white * stay * smoothstep(0.0, 200.0, front)


	func _pose_card(card: Dictionary, u: float) -> void:
		var node: MeshInstance3D = card["node"]
		var busy := u > 0.0 and u < 1.0
		if busy != card["up"]:
			card["up"] = busy
			(card["info"]["hop"] as Callable).call(busy)
		node.visible = busy
		if not busy: return
		var high := sin(PI * u)
		node.transform = Transform3D(_lean(u, high) * Basis(Vector3.UP, -float(card["info"]["roll"])), Forge.place(card["info"]["at"].x, card["info"]["at"].y, 1.6 + HOP * high))
		tune(node, {"still": 1.0 - 0.75 * high, "dim": f.shade()})


	func _lean(u: float, _high: float) -> Basis: return Basis(Vector3.BACK, 0.22 * way * sin(TAU * u))


	func close() -> void:
		for card: Dictionary in _cards:
			if card["up"]: (card["info"]["hop"] as Callable).call(false)
		_cards.clear()
		super()


# --- agua --------------------------------------------------------------------------------------

## Se abren las esclusas del lado de la carta y una ola cruza la mesa; las cartas la montan.
class Sea extends Land:
	const LONG := 590.0
	var _crest: MeshInstance3D
	var _sprays := []
	var _gates := []


	func _init(forge: Forge, place: Vector2, color: Color, cards: Array) -> void:
		super(forge, place, color, WATER, cards)
		way = 1.0 if place.x < MIDDLE.x else -1.0
		_crest = f.add(f._kept(["land wave"], _wave), f.paint(CREST), Transform3D.IDENTITY, null, false)
		for i in 9: _sprays.append(sparks(44, Vector3.ZERO, {"loops": true, "until": 99.0, "life": 0.55, "reach": 62.0, "fall": 90.0, "spread": 1.0, "wide": 0.8, "tone": Color(0.65, 0.9, 1.0), "way": Vector3(0.6 * way, 0.8, 0)}))
		for i in 5: _gates.append(f.model(["land gate", tone], _build_gate))
		pose(0.0)


	## La cresta va a lo largo de la mesa y rompe hacia +X.
	func _wave() -> Mesh:
		var tool := Forge._start()
		for i in 48:
			for j in 12:
				for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
					var u := (i + q.x) / 48.0
					var v := (j + q.y) / 12.0
					var a := lerpf(2.5, -0.5, v)
					var r := 27.0 * (1.0 + 0.16 * sin(u * 23.0) + 0.09 * sin(u * 57.0))
					tool.set_uv(Vector2(u, v))
					tool.set_normal(Vector3(-cos(a), sin(a), 0))
					tool.add_vertex(Vector3(-cos(a) * r + 6.0 * sin(u * 9.0), maxf(sin(a) * r * 1.45, -2.0) + 6.0 * (1.0 - v), (u - 0.5) * 474.0) * S)
		return tool.commit()


	func _build_gate(n: Node3D) -> void:
		put(n, f.box(18, 34, 78, 4), shell(), 0, 15, 0)
		put(n, f.box(20, 20, 60, 3), dark(), 2, 14, 0)
		for i in 5: put(n, f.box(1.4, 15, 7, 0.4), f.glow(tone, 1.8), 12.4, 14, -24 + i * 12, Basis.IDENTITY, false)
		f.rod(Vector3(0, 34, -36) * S, Vector3(0, 34, 36) * S, 3.0, chrome(), n)


	func _work(t: float, stay: float) -> void:
		var x := MIDDLE.x + way * (front - 290.0)
		var tall := smoothstep(0.0, 80.0, front) * (1.0 - smoothstep(LONG - 90.0, LONG - 15.0, front))
		var turn := Basis(Vector3.UP, 0.0 if way > 0.0 else PI)
		_crest.visible = tall > 0.02
		_crest.transform = Transform3D(turn * Basis.from_scale(Vector3(1.0, maxf(1.15 * tall, 0.01), 1.0)), Forge.place(x - 6.0 * way, 300))
		tune(_crest, {"t": t})
		for i in _sprays.size():
			_sprays[i].visible = tall > 0.02
			_sprays[i].position = Forge.place(x + (16.0 + 7.0 * sin(i * 2.3)) * way, 300 + (i - 4) * 54, 40.0 * tall)
			tune(_sprays[i], {"t": t + i * 0.13, "power": 0.9 * tall})
		var open := smoothstep(0.0, 0.32, t) * (1.0 - smoothstep(1.15, 1.6, t))
		for i in 5:
			_gates[i].visible = open > 0.0
			_gates[i].transform = Transform3D(turn, Forge.place(MIDDLE.x - 287.0 * way, 100 + i * 100, lerpf(-42.0, 0.0, open)))
		for i in 3:
			_lamps[i].position = Forge.place(x - 40.0 * way, 170 + 130 * i, 60)
			_lamps[i].light_energy = 0.17 * tall
		_white.light_energy = 0.5 * open


# --- lo que brota del suelo: bosque, pradera y roca ----------------------------------------------

class Grove extends Land:
	var _plants := []
	var _motes: MultiMeshInstance3D
	var _dust: MultiMeshInstance3D
	var _rocky := false


	func _init(forge: Forge, place: Vector2, color: Color, what: String) -> void:
		_rocky = what in ["mesas", "peaks"]
		super(forge, place, color, PLATES if _rocky else ROOTS)
		# Entre las casillas, para que no tapen las cartas.
		var many: int = {"pines": 20, "grass": 44, "oaks": 10, "mesas": 14, "peaks": 14}[what]
		for i in many:
			var row := i % 4
			var column := i / 4
			var here := Vector2(330 + column * 78 + (39 if row % 2 else 0), [92, 196, 408, 512][row])
			var size := (0.8 + 0.12 * (i * 7 % 4)) * 1.35
			match what:
				"grass": here = Vector2(286 + column * 48 + (24 if row % 2 else 0), [84, 196, 304, 412][row] + 9 * (i * 5 % 3))
				"oaks": here = [Vector2(330, 92), Vector2(486, 92), Vector2(642, 92), Vector2(720, 196), Vector2(408, 196), Vector2(564, 196), Vector2(330, 408), Vector2(642, 408), Vector2(486, 512), Vector2(720, 512)][i]
				"mesas", "peaks":
					here = Vector2([330, 369, 330, 369][row] + column * 117 + 39 * (row / 2), [92, 196, 408, 512][row])
					if what == "peaks": size *= 1.25
			var build: Callable = {"pines": _build_pine, "grass": _build_grass, "oaks": _build_oak, "mesas": _build_mesa, "peaks": _build_peak}[what]
			_plants.append([f.model(["land", what, tone, i % 3], build.bind(i % 3)), here, size, i * 2.4])
		if _rocky: _dust = smoke(80, Forge.place(MIDDLE.x, MIDDLE.y, 6), {"tone": tone.lerp(Color(0.5, 0.45, 0.4), 0.6) * 0.75, "loops": true, "until": 99.0, "ring": 190.0, "life": 1.2, "climb": 46.0, "drift": 40.0, "size": 74.0, "power": 0.0})
		else: _motes = cubes(RISE, 260, shades(tone, 0.4), {"shape": Vector3(250, 200, 70), "power": 0.8}, Forge.place(MIDDLE.x, MIDDLE.y))
		pose(0.0)


	func _build_pine(n: Node3D, k: int) -> void:
		var tall: float = [78.0, 64.0, 92.0][k]
		var leaf := Color(0.42, 1.0, 0.26)
		f.add(f.prism(Forge.ngon(8, 6), 0, 4, 1.2), dark(), Transform3D.IDENTITY, n)
		f.rod(Vector3.ZERO, Vector3(0, tall * 0.5, 0) * S, 2.4, steel(), n)
		for i in 4:
			var r := lerpf(21.0, 8.0, i / 3.0)
			var y := tall * (0.28 + 0.19 * i)
			var turn := Basis(Vector3.UP, i * 0.5 + k)
			f.add(f.tube(r, r * 0.12, tall * 0.30, 7), f.metal(Color(0.11, 0.40, 0.07), 0.35, 0.2, 0.35), Transform3D(turn, Vector3(0, y, 0) * S), n)
			f.add(f.ring(r * 0.98, 0.7, 7), f.glow(leaf, 1.3), Transform3D(turn, Vector3(0, y - tall * 0.15, 0) * S), n, false)
		f.add(ball(2.0, 10), f.glow(Color(0.8, 1.0, 0.7), 2.0), Transform3D(Basis.IDENTITY, Vector3(0, tall * 1.02, 0) * S), n, false)


	func _build_grass(n: Node3D, k: int) -> void:
		for i in 16:
			var a := i * 2.4 + k
			var foot := Vector3(cos(a), 0, -sin(a)) * (2.0 + 1.0 * i)
			var tall := 40.0 - 1.1 * i + 5.0 * (i % 3)
			var lean := Basis(Vector3.UP, a) * Basis(Vector3.BACK, -0.10 - 0.028 * i)
			var blade := [[-2.7, 0], [2.7, 0], [2.1, tall * 0.55], [0, tall], [-2.1, tall * 0.55]]
			f.add(sheet(blade, 0.9, 0.3), f.metal([Color(0.62, 0.55, 0.12), Color(0.22, 0.58, 0.12), Color(0.36, 0.68, 0.14)][i % 3], 0.35, 0.1, 0.35), Transform3D(lean * UPRIGHT, foot * S), n)
			if i % 3 == 0: f.add(ball(1.2, 8), f.glow(tone, 1.7), Transform3D(Basis.IDENTITY, (foot + lean * Vector3(0, tall, 0)) * S), n, false)


	## Tronco con raices y copa en racimos con facetas, cada uno en su rama.
	func _build_oak(n: Node3D, k: int) -> void:
		var bark := f.metal(Color(0.34, 0.22, 0.12), 0.7, 0.5, 0.2)
		f.add(f.tube(8.0, 4.6, 44, 7), bark, Transform3D(Basis.IDENTITY, Vector3(0, 22, 0) * S), n)
		for i in 6:
			var a := i * TAU / 6 + k
			f.rod(Vector3(cos(a), 0, sin(a)) * 5 * S, Vector3(cos(a) * 22, -1, sin(a) * 22) * S, 2.6, bark, n)
		for i in 8:
			var a := i * TAU / 5 + k * 0.7
			var hub := Vector3(cos(a) * 18, 45 + 5 * (i % 2), sin(a) * 18) if i < 5 else (Vector3(cos(a + 0.6) * 9, 60, sin(a + 0.6) * 9) if i < 7 else Vector3(0, 70, 0))
			var r := 12.5 + 1.5 * (i % 3)
			var turn := Basis(Vector3.UP, i * 1.3)
			var leaf := f.metal([Color(0.05, 0.30, 0.10), Color(0.09, 0.42, 0.14), Color(0.16, 0.50, 0.14)][i % 3], 0.4, 0.25, 0.35)
			if i < 5: f.rod(Vector3(0, 30, 0) * S, hub * S, 2.2, bark, n)
			f.add(f.tube(r, r * 0.30, 11, 6), leaf, Transform3D(turn, (hub + Vector3(0, 8.5, 0)) * S), n)
			f.add(f.tube(r * 0.55, r, 6, 6), leaf, Transform3D(turn, hub * S), n)
			f.add(f.ring(r * 0.99, 0.55, 6), f.glow(Color(0.55, 1.0, 0.35), 1.3), Transform3D(turn, (hub + Vector3(0, 3, 0)) * S), n, false)
		f.add(f.ring(23, 0.8, 24), f.glow(tone, 1.4), Transform3D(Basis.IDENTITY, Vector3(0, 1.2, 0) * S), n, false)


	func _build_mesa(n: Node3D, k: int) -> void:
		var stone := f.metal(Color(0.36, 0.22, 0.12), 0.8, 0.7, 0.2)
		var pale := f.metal(Color(0.50, 0.32, 0.17), 0.8, 0.7, 0.2)
		for i in 4:
			var r: float = [22.0, 18.5, 19.5, 15.0][i] - 2.0 * k
			f.add(f.prism(Forge.ngon(r, 7, i * 0.4 + k), 0, 13 + 2 * k, 2.2), pale if i % 2 else stone, Transform3D(Basis.IDENTITY, Vector3(1.5 * (i % 2), i * (13 + 2 * k), 0) * S), n)
		for i in 3: f.add(f.tube(6.5, 0.6, 16, 5), stone, Transform3D(Basis(Vector3.UP, i), Vector3(cos(i * 2.1 + k) * 23, 7, sin(i * 2.1 + k) * 21) * S), n)
		for i in 2: f.add(f.ring([20.2, 15.4][i] - 2.0 * k, 0.8, 7), f.glow(tone, 1.6), Transform3D(Basis(Vector3.UP, (i + 1) * 0.8 + k), Vector3(0, (i * 2 + 1) * (13 + 2 * k), 0) * S), n, false)


	func _build_peak(n: Node3D, k: int) -> void:
		var stone := f.metal(Color(0.30, 0.35, 0.44), 0.6, 0.6, 0.35)
		var snow := f.metal(Color(0.92, 0.96, 1.0), 0.4, 0.15, 0.6)
		for i in 3:
			var here := Vector3([0.0, 13.0, -12.0][i], 0, [0.0, 6.0, 4.0][i])
			var tall: float = [82.0, 52.0, 44.0][i] + 8.0 * k
			var r: float = [20.0, 14.0, 13.0][i]
			var turn := Basis(Vector3.UP, i * 0.9 + k)
			f.add(f.tube(r, 0.3, tall, 5), stone, Transform3D(turn, (here + Vector3(0, tall * 0.5, 0)) * S), n)
			f.add(f.tube(r * 0.40, 0.3, tall * 0.36, 5), snow, Transform3D(turn, (here + Vector3(0, tall * 0.835, 0)) * S), n)
			f.add(f.ring(r * 0.39, 0.6, 5), f.glow(tone, 1.5), Transform3D(turn, (here + Vector3(0, tall * 0.655, 0)) * S), n, false)


	func _work(t: float, stay: float) -> void:
		for one: Array in _plants:
			var up := _grown(one[1]) * stay
			one[0].visible = up > 0.02
			var wide: float = lerpf(0.5, 1.0, clampf(up, 0.0, 1.0))
			var sway := Basis.IDENTITY if _rocky else Basis(Vector3.BACK, 0.07 * sin(t * 4.0 + one[3]))
			# La roca sale entera del suelo; lo vivo crece.
			if _rocky: one[0].transform = Transform3D(Basis.from_scale(Vector3.ONE * one[2]).rotated(Vector3.UP, one[3]), Forge.place(one[1].x, one[1].y, 1.0 - 130.0 * (1.0 - up)))
			else: one[0].transform = Transform3D(sway * Basis.from_scale(Vector3(wide, maxf(up, 0.01), wide) * one[2]), Forge.place(one[1].x, one[1].y, 1))
		var spread_ := smoothstep(120.0, 420.0, front)
		if _rocky:
			_dust.visible = spread_ > 0.0
			tune(_dust, {"t": t, "power": 0.30 * spread_ * stay})
			_shine(0.10, 0.75, stay)
		else:
			_motes.visible = spread_ > 0.0
			tune(_motes, {"t": t, "on": spread_ * stay})
			_shine(0.10, 0.6, stay)


# --- volcan ------------------------------------------------------------------------------------

class Lava extends Land:
	var _vents := []
	var _balls := []
	var _ash: MultiMeshInstance3D


	func _init(forge: Forge, place: Vector2, color: Color) -> void:
		super(forge, place, color, MAGMA)
		for i in 6:
			var here := Vector2([330, 486, 642, 720, 408, 564][i], [196, 408, 196, 408, 512, 92][i])
			_vents.append([f.model(["land vent"], _build_vent), here, sparks(120, Forge.place(here.x, here.y, 16), {"loops": true, "until": 99.0, "life": 0.9, "reach": 170.0, "fall": 90.0, "spread": 0.5, "wide": 0.8, "tone": Color(1.0, 0.45, 0.1), "power": 0.0})])
			for k in 4: _balls.append([fireball(10.0, i * 3.0 + k), here, k])
		_ash = smoke(60, Forge.place(MIDDLE.x, MIDDLE.y, 20), {"tone": Color(0.30, 0.20, 0.16), "loops": true, "until": 99.0, "ring": 190.0, "life": 1.4, "climb": 60.0, "drift": 20.0, "size": 60.0, "power": 0.0})
		pose(0.0)


	func _build_vent(n: Node3D) -> void:
		var stone := f.metal(Color(0.18, 0.13, 0.12), 0.8, 0.6, 0.2)
		f.add(f.frame(Forge.ngon(17, 9), Forge.ngon(9, 9), 0, 15, 5), stone, Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.ngon(9.2, 9), 0, 10, 0.1), f.glow(Color(1.0, 0.42, 0.08), 2.2), Transform3D.IDENTITY, n, false)
		for i in 7: f.add(f.prism(PackedVector2Array([Vector2(-2, 0), Vector2(2, 0), Vector2(0, 16)]), 0, 6, 1.0), stone, Transform3D(Basis(Vector3.UP, i * TAU / 7), Vector3(sin(i * TAU / 7), 0, cos(i * TAU / 7)) * 13 * S), n)


	func _work(t: float, stay: float) -> void:
		for one: Array in _vents:
			var up := _grown(one[1]) * stay
			one[0].visible = up > 0.02
			one[0].transform = Transform3D(Basis.from_scale(Vector3.ONE * 1.7), Forge.place(one[1].x, one[1].y, -28.0 * (1.0 - up)))
			one[2].visible = up > 0.3
			tune(one[2], {"t": t, "power": 2.4 * clampf(up * 2.0 - 1.0, 0.0, 1.0)})
		for one: Array in _balls:
			var lit := smoothstep(0.55, 1.0, _grown(one[1])) * stay
			var age := fposmod(t * 1.1 + one[2] / 4.0, 1.0)
			one[0].visible = lit > 0.02
			one[0].position = Forge.place(one[1].x, one[1].y, 18 + 120 * age * lit)
			one[0].scale = Vector3.ONE * maxf((12.0 + 22.0 * sin(PI * minf(age * 1.2, 1.0))) * lit, 0.01)
			tune(one[0], {"age": age})
		var spread_ := smoothstep(120.0, 420.0, front)
		_ash.visible = spread_ > 0.0
		tune(_ash, {"t": t, "power": 0.20 * spread_ * stay})
		_shine(0.26 + 0.05 * sin(t * 21.0), 0.15, stay)


# --- sombra y luz ------------------------------------------------------------------------------

## Piezas alrededor de la mesa, en el orden en que las une el rayo.
const PLACES := [Vector2(330, 92), Vector2(486, 92), Vector2(564, 92), Vector2(720, 92), Vector2(720, 196), Vector2(720, 408), Vector2(642, 512), Vector2(408, 512), Vector2(330, 408), Vector2(330, 196)]

## Suben obeliscos y un arco de plasma cierra la mesa.
class Night extends Land:
	var _stones := []
	var _bolts := []
	var _fog: MultiMeshInstance3D


	func _init(forge: Forge, place: Vector2, color: Color) -> void:
		super(forge, place, color, PLASMA)
		for i in PLACES.size():
			_stones.append(f.model(["land obelisk", tone], _build_obelisk))
			_bolts.append(bolt(Vector3.ZERO, Vector3.UP, 9.0, 3.4, tone.lerp(Color.WHITE, 0.35)))
		_fog = smoke(90, Forge.place(MIDDLE.x, MIDDLE.y, 8), {"tone": tone * 0.5, "loops": true, "until": 99.0, "ring": 210.0, "life": 1.6, "climb": 26.0, "drift": 24.0, "size": 78.0, "power": 0.0})
		pose(0.0)


	func _build_obelisk(n: Node3D) -> void:
		var stone := f.metal(Color(0.30, 0.25, 0.42), 0.32, 0.35, 0.45)
		var turn := Basis(Vector3.UP, PI / 4)
		f.add(f.prism(Forge.octagon(15, 15, 4), 0, 7, 2), stone, Transform3D.IDENTITY, n)
		f.add(f.tube(10.5, 7.0, 78, 4), stone, Transform3D(turn, Vector3(0, 45, 0) * S), n)
		f.add(f.tube(7.0, 0.2, 13, 4), f.glow(tone, 1.6), Transform3D(turn, Vector3(0, 90, 0) * S), n)
		for k in 5: put(n, f.box(6.6 - k * 0.5, 2.0, 1.2, 0.3), f.glow(tone, 2.0), 0, 18 + k * 13, 7.2 - k * 0.42, Basis(Vector3.BACK, 0.5 if k % 2 else -0.5), false)


	func _work(t: float, stay: float) -> void:
		for i in PLACES.size():
			var here: Vector2 = PLACES[i]
			var next: Vector2 = PLACES[(i + 1) % PLACES.size()]
			var up := _grown(here) * stay
			var both := minf(up, _grown(next) * stay)
			_stones[i].visible = up > 0.02
			_stones[i].position = Forge.place(here.x, here.y, -100.0 * (1.0 - up))
			_bolts[i].visible = both > 0.7
			tune(_bolts[i], {"a": Forge.place(here.x, here.y, 92) / S, "b": Forge.place(next.x, next.y, 92) / S, "t": t, "power": 1.4 * smoothstep(0.7, 0.95, both)})
		var spread_ := smoothstep(120.0, 420.0, front)
		_fog.visible = spread_ > 0.0
		tune(_fog, {"t": t, "power": 0.16 * spread_ * stay})
		_shine(0.22, 0.7, stay)


## Diez prismas se pasan un rayo y dibujan una estrella.
class Glare extends Land:
	const STAR := [[0, 6], [3, 7], [1, 7], [2, 6], [9, 2], [4, 1], [9, 6], [4, 7], [0, 5], [3, 8]]
	var _prisms := []
	var _halos := []
	var _shafts := []
	var _beams := []
	var _motes: MultiMeshInstance3D


	func _init(forge: Forge, place: Vector2, color: Color) -> void:
		super(forge, place, color.lerp(Color(1.0, 0.86, 0.45), 0.7), RAYS)
		for i in PLACES.size():
			_prisms.append(f.model(["land prism", tone], _build_prism))
			_halos.append(f.halo(Vector3.ZERO, 70, tone, 0.0))
			_shafts.append(laser(8.0, tone))
			_beams.append([laser(2.2, tone), laser(0.8, Color.WHITE)])
		_motes = cubes(RISE, 260, shades(tone), {"shape": Vector3(240, 190, 110), "power": 0.9}, Forge.place(MIDDLE.x, MIDDLE.y))
		pose(0.0)


	func _build_prism(n: Node3D) -> void:
		var glass := f.metal(Color(1.0, 0.93, 0.72), 0.08, 0.05, 0.35)
		f.add(f.prism(Forge.ngon(12, 8), 0, 6, 2), shell(), Transform3D.IDENTITY, n)
		f.rod(Vector3.ZERO, Vector3(0, 34, 0) * S, 2.4, chrome(), n)
		f.add(f.tube(10, 0.3, 17, 6), glass, Transform3D(Basis.IDENTITY, Vector3(0, 57, 0) * S), n)
		f.add(f.tube(0.3, 10, 17, 6), glass, Transform3D(Basis.IDENTITY, Vector3(0, 40, 0) * S), n)
		f.add(f.ring(10.4, 0.8, 6), f.glow(tone, 2.2), Transform3D(Basis.IDENTITY, Vector3(0, 48.5, 0) * S), n, false)


	func _work(t: float, stay: float) -> void:
		var ups := PLACES.map(func(here: Vector2) -> float: return _grown(here) * stay)
		for i in PLACES.size():
			var here: Vector2 = PLACES[i]
			var lit := smoothstep(0.6, 1.0, ups[i])
			_prisms[i].visible = ups[i] > 0.02
			_prisms[i].transform = Transform3D(Basis(Vector3.UP, t * 2.0 + i), Forge.place(here.x, here.y, -68.0 * (1.0 - ups[i])))
			_halos[i].position = Forge.place(here.x, here.y, 48)
			Forge.dial(_halos[i], 0.35 * lit)
			stretch(_shafts[i], Forge.place(here.x, here.y), Forge.place(here.x, here.y, 230))
			Forge.dial(_shafts[i], 0.13 * lit)
			var a: Vector2 = PLACES[STAR[i][0]]
			var b: Vector2 = PLACES[STAR[i][1]]
			var both := smoothstep(0.75, 1.0, minf(ups[STAR[i][0]], ups[STAR[i][1]]))
			for k in 2:
				# El rayo sale de un prisma y llega al otro.
				stretch(_beams[i][k], Forge.place(a.x, a.y, 48), Forge.place(a.x, a.y, 48).lerp(Forge.place(b.x, b.y, 48), maxf(both, 0.01)))
				Forge.dial(_beams[i][k], [0.35, 1.0][k] * minf(both * 3.0, 1.0))
		var spread_ := smoothstep(120.0, 420.0, front)
		_motes.visible = spread_ > 0.0
		tune(_motes, {"t": t, "on": spread_ * stay})
		_shine(0.16, 0.4, stay)


# --- viento ------------------------------------------------------------------------------------

## Cuatro turbinas del suelo levantan tornados y las cartas flotan al paso del aire.
class Gale extends Land:
	const FANS := [Vector2(408, 300), Vector2(642, 300), Vector2(408, 512), Vector2(642, 512)]
	var _fans := []
	var _blades := []
	var _winds := []
	var _whirls := []


	func _init(forge: Forge, place: Vector2, color: Color, cards: Array) -> void:
		super(forge, place, color, WINDS, cards)
		for i in 4:
			_fans.append(f.model(["land fan", tone], _build_fan))
			_blades.append(f.model(["land blades"], _build_blades))
			var threads := []
			for k in 5: threads.append(coil(Vector4(12.0 + k * 1.5, 40.0 + k * 2, 6.0, 116.0), 1.9 + 0.12 * k, 1.1 if k < 2 else 0.6, tone.lerp(Color.WHITE, 0.15 * k)))
			_winds.append(threads)
			_whirls.append(cubes(WHIRL, 110, shades(tone), {"shape": Vector3(14.0, 46.0, 120.0), "power": 0.7}, Forge.place(FANS[i].x, FANS[i].y)))
		pose(0.0)


	func _build_fan(n: Node3D) -> void:
		f.add(f.frame(Forge.ngon(30, 24), Forge.ngon(24, 24), 0, 10, 2.4), shell(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(25, 24), Forge.ngon(24, 24), 5, 11, 0.2), f.glow(tone, 1.8), Transform3D.IDENTITY, n, false)
		f.add(f.prism(Forge.ngon(24, 24), -1, 0.4, 0.1), black(), Transform3D.IDENTITY, n)


	func _build_blades(n: Node3D) -> void:
		for i in 7: f.add(f.prism(PackedVector2Array([Vector2(4, -2), Vector2(21, -5), Vector2(23, 3), Vector2(5, 3)]), 2, 3.6, 0.4, true), steel(), Transform3D(Basis(Vector3.UP, i * TAU / 7) * Basis(Vector3.RIGHT, 0.35), Vector3.ZERO), n)
		f.add(f.tube(6, 4, 8), chrome(), Transform3D(Basis.IDENTITY, Vector3(0, 5, 0) * S), n)


	func _lean(u: float, high: float) -> Basis: return Basis(Vector3.UP, 0.35 * sin(TAU * u)) * Basis(Vector3.BACK, 0.25 * high * sin(TAU * 1.5 * u))


	func _work(t: float, stay: float) -> void:
		for i in 4:
			var here: Vector2 = FANS[i]
			var up := _grown(here) * stay
			var blow := smoothstep(0.5, 1.0, up)
			_fans[i].visible = up > 0.02
			_fans[i].position = Forge.place(here.x, here.y, -13.0 * (1.0 - up))
			_blades[i].visible = up > 0.02
			_blades[i].transform = Transform3D(Basis(Vector3.UP, -t * 26.0), Forge.place(here.x, here.y, 5.0 - 13.0 * (1.0 - up)))
			for k in 5:
				var thread: MeshInstance3D = _winds[i][k]
				thread.visible = blow > 0.02
				thread.transform = Transform3D(Basis(Vector3.UP, -t * (8.0 + k) + k * TAU / 5) * Basis.from_scale(Vector3(1, maxf(blow, 0.01), 1)), Forge.place(here.x, here.y))
				tune(thread, {"power": (0.8 - 0.08 * k) * blow})
			_whirls[i].visible = blow > 0.02
			tune(_whirls[i], {"t": t, "on": blow})
		_shine(0.10, 0.5, stay)
