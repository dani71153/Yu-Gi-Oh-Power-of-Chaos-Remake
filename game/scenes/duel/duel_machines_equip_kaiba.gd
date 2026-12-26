extends "res://scenes/duel/duel_machine_kit_kaiba.gd"
## Maquinas de los equipos de Kaiba que no son armadura (Pen de Kaiba, K26): la forja laser imprime el arma
## de la carta, el inyector vacia cuatro jeringas y los anillos descargan un nucleo de energia. Los de
## maquinaria siguen con los brazos (Arms, duel_machines_board_kaiba.gd). Las reparte
## duel_spell_families_kaiba.gd, que les pasa el tramo del motor (`u`) y los segundos desde que llega (`go`).

const TICKS := 54                  # lo que dura el tramo entero
const ARRIVES := 0.9               # parte del tramo en que el equipo toca al monstruo
const ENDS := 1.45
## Maquina de cada carta; las que no estan, los brazos.
const GEARS := {300: "smithy", 301: "smithy", 303: "smithy", 307: "smithy", 311: "smithy", 312: "smithy", 313: "smithy", 315: "smithy", 327: "smithy", 1042: "smithy",
	309: "syringes", 325: "syringes", 1046: "syringes", 1047: "syringes", 1060: "syringes",
	302: "orbit", 310: "orbit", 314: "orbit", 318: "orbit", 320: "orbit", 321: "orbit", 322: "orbit", 326: "orbit", 1058: "orbit"}
## Sonidos de cada una: [parte del tramo, sonido].
const CUES := {"smithy": [[0.02, "card_move"], [0.18, "cursor"], [ARRIVES, "equip"]], "syringes": [[0.02, "card_move"], [0.50, "attack"], [ARRIVES, "equip"]], "orbit": [[0.02, "card_move"], [ARRIVES, "equip"]]}


static func make(card: int, forge: Forge, place: Vector2, color: Color, lying: bool, from: Vector2) -> Gear:
	match str(GEARS.get(card, "")):
		"smithy": return Smithy.new(forge, place, color, lying, from, card)
		"syringes": return Syringes.new(forge, place, color, lying, from)
		"orbit": return Orbit.new(forge, place, color, lying, from)
	return null


# --- lo comun ----------------------------------------------------------------------------------

## Collar de acero alrededor de la carta y barras que se llenan con lo que gana (o se vacian en rojo).
class Gear extends "res://scenes/duel/duel_machine_kit_kaiba.gd":
	const COLLAR := Vector2(15, 15)    # lo que sobresale de la carta
	const TOLD := 0.45                 # segundos que tardan las barras en llenarse

	var half: Vector2                  # semilados de la carta, segun este de pie o tumbada
	var hit := 1.2                     # hora de la maquina en que toca al monstruo
	var _leds: ShaderMaterial
	var _bed: Node3D
	var _bars := []
	var _source: Array
	var _white: OmniLight3D
	var _told := -1.0                  # `go` en que se supo el cambio de ATK y DEF
	var _bad := false


	func _init(forge: Forge, place: Vector2, color: Color, lying: bool, from: Vector2) -> void:
		super(forge, place, color)
		half = Vector2(36, 25) if lying else Vector2(25, 36)
		_leds = f.lamp_paint(tone, 1.4)
		_bed = f.model(["gear collar", lying], _build_collar, Transform3D(Basis.IDENTITY, spot()), null, [_leds])
		_source = frame_light(from, tone)
		_white = f.lamp(spot(0, 40, 130), Color(0.85, 0.92, 1.0), 0.0, 2.8)
		for s: float in [-1.0, 1.0]:
			var side := Vector2(s * (half.x + 21.0), 0) if not lying else Vector2(0, s * (half.y + 21.0))
			var good := gauge(place + side, tone)
			if lying: good[0].rotation.y = -PI / 2.0
			_bars.append(good)


	func _build_collar(n: Node3D) -> void:
		var out := half + COLLAR
		f.add(f.frame(Forge.octagon(out.x, out.y, 13), Forge.octagon(out.x - 9, out.y - 9, 9), 0, 6, 2.0), shell(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(out.x - 3.6, out.y - 3.6, 11.6), Forge.octagon(out.x - 5.2, out.y - 5.2, 11), 5, 7.2, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				put(n, f.box(16, 9, 10, 3), dark(), sx * (out.x - 8), 4, sy * (out.y - 8), Basis(Vector3.UP, -sx * sy * 0.78))
				stud(Vector3(sx * (out.x - 8), 8, sy * (out.y - 8)) * S, 2.0, n)


	## El motor ya sumo el equipo: `sum` es lo que cambian ATK y DEF.
	func tell(sum: int, go: float) -> void:
		if _told >= 0.0 or sum == 0: return
		_told = go
		_bad = sum < 0
		if _bad:
			for bar: Array in _bars:
				for cell: MeshInstance3D in bar[1]: tune(cell, {"tone": RED})


	func pose(u: float, go: float) -> void:
		var late := maxf(go, 0.0)
		var t := hit * minf(u / ARRIVES, 1.0) if go < 0.0 else hit + late
		var leave := 1.0 - ramp(late, 0.95, 1.35)
		now = t
		power(ramp(u, 0.0, 0.10) * (1.0 - ramp(late, 1.0, ENDS)))
		dial_frame(_source, ramp(u, 0.0, 0.08) * (1.0 - ramp(late, 0.3, 0.9)))
		var up := land(t, 0.02, 0.24, 0.5) * leave
		_bed.position.y = lerpf(-10.0, 0.0, up) * S
		_bed.visible = up > 0.01
		var since := late - _told
		for bar: Array in _bars:
			var rise := (land(late, _told, _told + 0.16, 0.4) if _told >= 0.0 else 0.0) * leave
			pose_gauge(bar, rise, func(k: int) -> float:
				var full := clampf(smoothstep(0.06, TOLD, since) * 8.0 - (6 - k if _bad else k), 0.0, 1.0)
				return 1.0 - full if _bad else full)
		_work(t, late, up)


	func _work(_t: float, _late: float, _up: float) -> void:
		pass


# --- forja laser -------------------------------------------------------------------------------

## Dos laseres imprimen el arma capa a capa sobre el monstruo; gira, cae y se funde con el.
class Smithy extends Gear:
	const LOW := -58.0
	const HIGH := 58.0
	const LAYERS := 34
	const PRINT := [0.20, 0.80]        # hora en que empieza y acaba de imprimirse
	const DROP := 1.04                 # y en que cae
	const STEEL_TONE := Color(0.93, 0.95, 1.0)

	var _shape: Array                  # piezas del arma: [contorno, medio grueso, material]
	var _posts := []
	var _beams := []
	var _arm: Node3D
	var _rows := []
	var _outline: Node3D
	var _full: Node3D
	var _hot: ShaderMaterial
	var _line: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _burst: MultiMeshInstance3D
	var _halo: MeshInstance3D
	var _wave: MeshInstance3D
	var _wisps: MultiMeshInstance3D
	var _glow: OmniLight3D


	func _init(forge: Forge, place: Vector2, color: Color, lying: bool, from: Vector2, card: int) -> void:
		super(forge, place, color, lying, from)
		hit = 1.18
		_shape = Weapons.of(card)
		_hot = f.lamp_paint(tone.lerp(Color(1.0, 0.55, 0.2), 0.6), 2.4)
		for s: float in [-1.0, 1.0]:
			_posts.append(f.model(["smithy post", s], _build_post.bind(s), Transform3D.IDENTITY, null, [_leds]))
			_beams.append([laser(1.5, tone), laser(0.6, Color(1.0, 0.95, 0.85))])
		_arm = f.hub()
		_outline = f.hub(Vector3.ZERO, _arm)
		for one: Array in _shape:
			if one[2] != 3: f.add(f.frame(Forge.shrink(one[0], -0.5), Forge.shrink(one[0], 0.5), -0.4, 0.4, 0.05), f.ray_paint(tone.lerp(Color.WHITE, 0.3)), Transform3D.IDENTITY, _outline, false)
		for i in LAYERS:
			var a := lerpf(LOW, HIGH, i / float(LAYERS))
			var b := lerpf(LOW, HIGH, (i + 1.0) / LAYERS)
			var band := PackedVector2Array([Vector2(-70, -b), Vector2(70, -b), Vector2(70, -a), Vector2(-70, -a)])
			var row := []
			for one: Array in _shape:
				for part: PackedVector2Array in Geometry2D.intersect_polygons(one[0], band):
					if absf(Forge._area(part)) > 0.6: row.append([f.add(f.prism(part, -one[1], one[1], 0.12, true), _metal(one[2]), Transform3D.IDENTITY, _arm), _metal(one[2])])
			_rows.append(row)
		_full = f.model(["weapon", card], _build_weapon, Transform3D.IDENTITY, _arm, [_hot])
		_line = laser(1.0, tone.lerp(Color.WHITE, 0.45))
		_spark = sparks(190, Vector3.ZERO, {"loops": true, "until": 99.0, "life": 0.4, "reach": 62.0, "fall": 60.0, "spread": 1.0, "wide": 0.42, "tone": tone})
		_halo = f.halo(Vector3.ZERO, 150, tone, 0.0)
		_burst = sparks(150, spot(0, 0, 10), {"until": 0.05, "life": 0.6, "reach": 150.0, "spread": 1.0, "wide": 0.36, "power": 1.7, "tone": tone.lerp(Color(1.0, 0.7, 0.35), 0.4)})
		_wave = outline(place, tone, half + COLLAR, 2.4)
		_wisps = cubes(RISE, 90, shades(tone), {"shape": Vector3(half.x + 9, half.y + 8, 80), "power": 0.8}, spot())
		_glow = f.lamp(spot(0, 0, 60), tone, 0.0, 2.2)


	func _metal(kind: int) -> ShaderMaterial:
		return [f.metal(STEEL_TONE, 0.16, 0.25, 0.55), dark(), steel(), _hot, f.metal(GILT, 0.24, 0.3, 0.8)][kind]


	func _build_weapon(n: Node3D) -> void:
		for one: Array in _shape:
			var lit: bool = one[2] == 3
			f.add(f.prism(one[0], -one[1], one[1], 0.2 if lit else minf(one[1] * 0.85, 2.0), true), f.slot(0) if lit else _metal(one[2]), Transform3D.IDENTITY, n, not lit)


	func _build_post(n: Node3D, s: float) -> void:
		put(n, f.box(17, 9, 20, 4), shell(), 0, 4, 0)
		put(n, f.box(11, 30, 12, 3), dark(), 0, 22, 0)
		put(n, f.box(3, 22, 1.2, 0.3), f.slot(0), 0, 23, 6.4, Basis.IDENTITY, false)
		put(n, f.box(15, 12, 16, 4), shell(), 0, 42, 0)
		f.rod(Vector3(-9, 42, 0) * S, Vector3(9, 42, 0) * S, 4.2, chrome(), n)
		f.rod(Vector3(0, 44, 0) * S, Vector3(-s * 17, 54, 2) * S, 4.4, dark(), n)
		f.rod(Vector3(-s * 13, 51.6, 1.5) * S, Vector3(-s * 21, 56.4, 2.5) * S, 3.0, f.slot(0), n)


	func _work(t: float, late: float, up: float) -> void:
		var printed := clampf((t - PRINT[0]) / (PRINT[1] - PRINT[0]), 0.0, 1.0)
		var on := printed > 0.0 and printed < 1.0
		var y := lerpf(LOW, HIGH, printed)
		var spin := smoothstep(0.80, DROP, t)
		var drop := pow(clampf((t - DROP) / (hit - DROP), 0.0, 1.0), 2.0)
		var melt := ramp(late, 0.70, 1.20)     # se funde con la carta
		_arm.transform = Transform3D(toward(lerpf(0.95, 0.42, drop)) * Basis(Vector3.UP, -spin * 0.52), spot(0, lerpf(-4, 0, drop), lerpf(72, 24, drop) - 34.0 * melt + 3.0 * sin(t * 5.0) * (1.0 - drop)))
		for i in LAYERS:
			var own := lerpf(LOW, HIGH, (i + 0.5) / LAYERS)
			for one: Array in _rows[i]:
				one[0].visible = own < y and printed < 1.0
				one[0].material_override = _hot if own > y - 9.0 else one[1]
		_full.visible = printed >= 1.0 and melt < 0.98
		for g: MeshInstance3D in _outline.get_children(): Forge.dial(g, 0.7 * swell(t, 0.12, 0.22, 0.78, 0.86))
		_hot.set_shader_parameter("power", 2.6 if printed < 1.0 else 1.3 + 1.6 * swell(late, 0.0, 0.05, 0.2, 0.6))
		var head: Vector3 = _arm.transform * (Vector3(0, 0, -y) * S)
		stretch(_line, _arm.transform * (Vector3(-40, 0, -y) * S), _arm.transform * (Vector3(40, 0, -y) * S))
		Forge.dial(_line, 1.4 if on else 0.0)
		var out := up * (1.0 - smoothstep(0.84, DROP, t))
		for i in 2:
			var s := -1.0 if i == 0 else 1.0
			_posts[i].position = spot(s * (half.x + 31.0), -half.y + 2.0, lerpf(-60, 0, out))
			_posts[i].visible = out > 0.02
			var tip: Vector3 = _posts[i].position + Vector3(-s * 21, 56.4, 2.5) * S
			var aim: Vector3 = _arm.transform * (Vector3(sin(t * 60.0 + i) * 24.0, 0, -y) * S)
			for k in 2:
				stretch(_beams[i][k], tip, aim)
				Forge.dial(_beams[i][k], [0.8, 2.0][k] if on else 0.0)
		_spark.position = head
		tune(_spark, {"t": t, "power": 3.0 if on else 0.0})
		_halo.position = head if on else _arm.position
		Forge.dial(_halo, 0.5 if on else 0.30 * swell(late, 0.0, 0.04, 0.10, 0.45))
		tune(_burst, {"t": late if late > 0.0 else -1.0})
		var ring_ := clampf(late / 0.42, 0.0, 1.0)
		_wave.transform = Transform3D(Basis.from_scale(Vector3(1 + 0.9 * ring_, 1, 1 + 0.9 * ring_)), spot(0, 0, 3))
		Forge.dial(_wave, 2.2 * (1.0 - ring_) if late > 0.0 else 0.0)
		tune(_wisps, {"t": t, "on": swell(late, 0.0, 0.06, 0.8, 1.2)})
		_leds.set_shader_parameter("power", 1.2 + 0.8 * swell(t, 0.2, 0.4, hit + 0.5, hit + 1.0))
		_glow.position = _arm.position + Vector3(0, 0.2, 0.1)
		_glow.light_energy = (0.22 if on else 0.08 + 0.10 * swell(late, 0.0, 0.05, 0.12, 0.6)) * up
		_white.light_energy = lerpf(0.42, 0.16, drop) * swell(t, 0.70, 0.86, hit + 0.8, hit + 1.2)


## Contornos de las armas, en X (derecha) e Y (arriba), de -58 a 58. Material: 0 hoja, 1 mango, 2 acero,
## 3 luz, 4 oro.
class Weapons:
	static func of(card: int) -> Array:
		match card:
			300: return _sword([[-7, -10], [7, -10], [6.4, 42], [0, 56], [-6.4, 42]], [[-20, -18], [-13, -10], [13, -10], [20, -18], [15, -20], [6, -16], [-6, -16], [-15, -20]], 4)
			301: return _sword([[-4.6, -8], [4.6, -8], [7.6, 4], [4.2, 12], [7.2, 22], [3.8, 30], [5.6, 40], [0, 58], [-5.6, 40], [-3.8, 30], [-7.2, 22], [-4.2, 12], [-7.6, 4]], [[-30, 6], [-22, -8], [-9, -16], [9, -16], [22, -8], [30, 6], [18, 0], [10, 4], [6, -7], [-6, -7], [-10, 4], [-18, 0]], 2)
			1042: return _sword([[-11, -8], [11, -8], [12.5, 8], [9.5, 34], [0, 54], [-9.5, 34], [-12.5, 8]], [[-24, -2], [-19, -15], [19, -15], [24, -2], [15, -8], [-15, -8]], 2)
			303:
				var axe := []
				for s: float in [1.0, -1.0]:
					axe.append(_poly([[2.4, 40], [12, 35], [27, 47], [35, 34], [38, 20], [35, 6], [27, -7], [12, 5], [2.4, 0]], 2.4, 0, s))
					axe.append(_poly([[8, 32], [24, 36], [29, 21], [24, 5], [8, 9]], 3.0, 2, s))
					axe.append(_poly([[12, 23.5], [21, 25], [23, 21], [21, 17], [12, 18.5]], 3.4, 3, s))
				return axe + [_poly([[-2.8, -50], [2.8, -50], [2.8, 46], [-2.8, 46]], 3.2, 1), _poly([[-3.4, 44], [3.4, 44], [0, 58]], 3.0, 0), _poly([[-5, -58], [5, -58], [5, -49], [-5, -49]], 4.2, 2)]
			307:
				var jaws := [_poly([[-32, 26], [-26, 40], [26, 40], [32, 26], [22, 29], [-22, 29]], 5.0, 2), _poly([[-32, -26], [-26, -40], [26, -40], [32, -26], [22, -29], [-22, -29]], 5.0, 2)]
				for one: Array in [[-24, 10, 40], [-11, 7, 22], [0, 6, 17], [11, 7, 22], [24, 10, 40]]:
					jaws.append(_poly([[one[0] - one[1] / 2.0, 30], [one[0] + one[1] / 2.0, 30], [one[0] * 0.86, 30 - one[2]]], 3.0, 0))
				for one: Array in [[-17, 9, 30], [-5.5, 6, 17], [5.5, 6, 17], [17, 9, 30]]:
					jaws.append(_poly([[one[0] - one[1] / 2.0, -30], [one[0] * 0.90, -30 + one[2]], [one[0] + one[1] / 2.0, -30]], 3.0, 0))
				return jaws + [_poly([[-20, 34], [20, 34], [18, 36.4], [-18, 36.4]], 5.6, 3), _poly([[-20, -34], [-18, -36.4], [18, -36.4], [20, -34]], 5.6, 3)]
			311:
				return [_arc(Vector2(0, -34), 54, 60, 24, 156, 3.4, 4), _arc(Vector2(0, -34), 55.6, 58.0, 40, 140, 4.0, 3), _poly([[-50, -10.4], [50, -10.4], [50, -9.4], [-50, -9.4]], 0.7, 0),
					_poly([[-1.6, -44], [1.6, -44], [1.6, 44], [-1.6, 44]], 1.6, 2), _poly([[-7, 40], [0, 44], [7, 40], [0, 58]], 2.0, 0), _poly([[-7, -56], [0, -50], [7, -56], [7, -42], [0, -34], [-7, -42]], 1.2, 1)]
			312:
				return [_poly([[-15, -50], [15, -50], [13, -20], [7, 18], [-10, 58], [-9, 20], [-15, -14]], 6.0, 0), _poly([[-14.4, -36], [14.2, -30], [13.6, -26], [-14.6, -32]], 6.8, 4), _poly([[-14.4, -12], [12, -5], [11.4, -1], [-14.4, -8]], 6.8, 4), _poly([[-10.4, 14], [8, 20], [7.2, 23.6], [-9.8, 18]], 6.4, 4), _poly([[-3, -46], [5, -46], [1, 14], [-6, 40]], 6.6, 3)]
			313:
				var horn := [_poly([[-13, -56], [13, -56], [2, 40], [0, 58], [-2, 40]], 6.0, 4)]
				for i in 6:
					var y := -50.0 + i * 15.5
					var w := lerpf(15.0, 4.6, i / 5.0)
					horn.append(_poly([[-w, y], [w, y + 5], [w - 0.6, y + 9.4], [-w + 0.6, y + 4.4]], 7.2 - 0.6 * i, 0 if i % 2 else 3))
				return horn
			315:
				return [_poly([[-4.6, -56], [4.6, -56], [3.4, -20], [-3.4, -20]], 4.2, 1), _poly([[-5.6, -22], [5.6, -22], [4.6, -15], [-4.6, -15]], 5.0, 4), _arc(Vector2(0, 14), 24, 32, -90, 150, 3.6, 2), _arc(Vector2(-2, 14), 11, 18, 40, 330, 3.2, 2), _arc(Vector2(0, 14), 27, 29, -80, 140, 4.4, 3), _arc(Vector2(-2, 14), 13.6, 15.4, 50, 320, 4.0, 3),
					_poly([[-24, 24], [-20, 29], [-34, 46], [-38, 42]], 2.0, 2), _poly([[-31, 38], [-27, 46], [-46, 57]], 2.6, 0)]
			327:
				return [_poly([[-2.8, -58], [2.8, -58], [2.8, 20], [-2.8, 20]], 3.2, 1), _poly([[-4, 16], [4, 16], [5.5, 34], [0, 58], [-5.5, 34]], 2.8, 0), _poly([[-26, 44], [-29, 26], [-18, 12], [-4, 12], [-4, 18], [-15, 19], [-21, 28]], 2.6, 0), _poly([[26, 44], [21, 28], [15, 19], [4, 18], [4, 12], [18, 12], [29, 26]], 2.6, 0),
					_poly([[-8, 8], [8, 8], [6, 16], [-6, 16]], 4.6, 4), _poly([[-3, 24], [3, 24], [0, 44]], 3.4, 3)]
		return []


	static func _sword(blade: Array, guard: Array, trim: int) -> Array:
		return [_poly(blade, 2.4, 0), _poly([[-1.5, -4], [1.5, -4], [0.8, 38], [-0.8, 38]], 3.0, 3), _poly(guard, 4.2, trim), _poly([[-3, -46], [3, -46], [3, -14], [-3, -14]], 3.2, 1), _poly([[-5.4, -56], [5.4, -56], [6.4, -50], [4, -45], [-4, -45], [-6.4, -50]], 4.4, trim)]


	## `side` -1 la refleja. Y hacia arriba es -Z en la mesa.
	static func _poly(points: Array, deep: float, kind: int, side := 1.0) -> Array:
		var out := PackedVector2Array()
		for p: Array in points: out.append(Vector2(p[0] * side, -p[1]))
		return [out, deep, kind]


	static func _arc(middle: Vector2, small: float, large: float, from: float, to: float, deep: float, kind: int) -> Array:
		var points := []
		for i in 25: points.append(_at(middle, large, lerpf(from, to, i / 24.0)))
		for i in 25: points.append(_at(middle, small, lerpf(to, from, i / 24.0)))
		return _poly(points, deep, kind)


	static func _at(middle: Vector2, radius: float, degrees: float) -> Array:
		return [middle.x + cos(deg_to_rad(degrees)) * radius, middle.y + sin(deg_to_rad(degrees)) * radius]


# --- inyector ----------------------------------------------------------------------------------

## Cuatro jeringas de cristal se clavan en la carta y se vacian dentro.
class Syringes extends Gear:
	const STAB := [0.42, 0.56]
	const DRAIN := [0.58, 0.96]

	var _needles := []
	var _veins := []
	var _marks := []
	var _wisps: MultiMeshInstance3D
	var _drops: MultiMeshInstance3D
	var _halo: MeshInstance3D
	var _glow: OmniLight3D


	func _init(forge: Forge, place: Vector2, color: Color, lying: bool, from: Vector2) -> void:
		super(forge, place, color, lying, from)
		hit = 0.96
		for i in 4:
			var arm := {"node": f.model(["syringe"], _build_syringe, Transform3D.IDENTITY, null, [_leds])}
			arm["fluid"] = f.add(f.tube(6.2, 6.2, 1.0), f.lamp_paint(tone, 1.0), Transform3D.IDENTITY, arm["node"], false)
			arm["plunger"] = f.model(["plunger"], _build_plunger, Transform3D.IDENTITY, arm["node"])
			arm["glass"] = f.add(f.tube(8.2, 8.2, 40), f.paint(GLASS, {"tone": tone.lerp(Color.WHITE, 0.5), "power": 1.5}), Transform3D(Basis.IDENTITY, Vector3(0, 36, 0) * S), arm["node"], false)
			arm["post"] = [strut(3.6, dark()), strut(2.4, chrome())]
			_needles.append(arm)
			var to := _prick(i)
			for k in 3: _veins.append(bolt(spot(to.x, to.y, 1.6), spot(to.x * (-0.5 + k), to.y * (0.1 + 0.8 * absf(k - 1.0)), 1.6), 3.4, 1.8, tone))
			_marks.append(f.add(f.ring(5.0, 0.6), f.ray_paint(tone), Transform3D(Basis.IDENTITY, spot(to.x, to.y, 2.0)), null, false))
		_wisps = cubes(RISE, 120, shades(tone), {"shape": Vector3(half.x + 2, half.y + 2, 96), "power": 0.9}, spot())
		_drops = sparks(110, spot(0, 0, 4), {"loops": true, "until": 99.0, "life": 0.5, "reach": 46.0, "fall": 80.0, "spread": 1.0, "wide": 0.4, "tone": tone})
		_halo = f.halo(spot(0, 0, 20), 170, tone, 0.0)
		_glow = f.lamp(spot(0, 0, 46), tone, 0.0, 1.9)


	static func _way(i: int) -> Vector2:
		return Vector2(-1.0 if i % 2 == 0 else 1.0, -1.0 if i < 2 else 1.0)


	func _prick(i: int) -> Vector2:
		return _way(i) * (half * 0.53)


	func _build_syringe(n: Node3D) -> void:   # punta en el origen, cuerpo hacia +Y
		var up := func(y: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0, y, 0) * S)
		f.add(f.tube(0.25, 1.1, 14, 12), chrome(), up.call(7.0), n)
		f.add(f.tube(2.6, 6.8, 5), chrome(), up.call(14.5), n)
		for y: float in [17.5, 55.0]:
			f.add(f.tube(10, 10, 4.4, 12), shell(), up.call(y), n)
			f.add(f.ring(10.0, 0.7), f.slot(0), up.call(y), n, false)
		for k in 3:
			var foot := Vector3(cos(k * TAU / 3) * 9.4, 17, sin(k * TAU / 3) * 9.4)
			f.rod(foot * S, (foot + Vector3(0, 38, 0)) * S, 1.1, dark(), n)
		put(n, f.box(15, 7, 15, 3), dark(), 0, 60, 0)


	func _build_plunger(n: Node3D) -> void:   # cara del embolo en el origen
		f.add(f.tube(7.0, 7.0, 3.0), rubber(), Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 0) * S), n)
		f.rod(Vector3(0, 2, 0) * S, Vector3(0, 40, 0) * S, 2.0, chrome(), n)
		f.add(f.tube(8.0, 8.0, 3.0, 8), shell(), Transform3D(Basis.IDENTITY, Vector3(0, 41, 0) * S), n)


	func _work(t: float, late: float, up: float) -> void:
		var stab := land(t, STAB[0], STAB[1], 1.0) * (1.0 - ramp(late, 0.20, 0.45))
		var empty := smoothstep(DRAIN[0], DRAIN[1], t)
		var gone := 1.0 - ramp(late, 0.40, 0.85)
		for i in 4:
			var arm: Dictionary = _needles[i]
			var s := _way(i)
			var to := _prick(i)
			var way := Vector3(s.x * 0.62, 1.0, s.y * 0.34 - 0.10).normalized()
			var tip := spot(to.x, to.y, 0.0) + way * lerpf(30.0, -1.5, stab) * S
			var node: Node3D = arm["node"]
			node.transform = Transform3D(Forge.span(tip, tip + way).basis, tip + Vector3(0, lerpf(-95.0, 0.0, up * gone), 0) * S)
			node.visible = up * gone > 0.02
			var long := lerpf(33.0, 3.0, empty)
			arm["fluid"].transform = Transform3D(Basis.from_scale(Vector3(1, long, 1)), Vector3(0, 19.5 + long / 2.0, 0) * S)
			arm["plunger"].position = Vector3(0, 19.5 + long, 0) * S
			var foot := spot(s.x * (half.x + 19.0), s.y * (half.y + 4.0), 0)
			var elbow: Vector3 = node.transform * (Vector3(0, 60, 0) * S)
			stretch(arm["post"][0], foot, foot.lerp(elbow, 0.62))
			stretch(arm["post"][1], foot.lerp(elbow, 0.5), elbow)
			for q: MeshInstance3D in arm["post"]: q.visible = up * gone > 0.6
			var u := fposmod(t * 2.4, 1.0)
			_marks[i].transform = Transform3D(Basis.from_scale(Vector3(1 + u, 1, 1 + u)), spot(to.x, to.y, 2.0))
			Forge.dial(_marks[i], 1.6 * (1.0 - u) * swell(t, 0.52, 0.60, 1.0, 1.15))
		for v: MeshInstance3D in _veins: tune(v, {"t": t, "power": 1.4 * swell(t, 0.60, 0.78, hit + 0.45, hit + 0.85)})
		tune(_wisps, {"t": t, "on": swell(t, 0.66, 0.86, hit + 0.7, hit + 1.1)})
		tune(_drops, {"t": t, "power": 1.8 * swell(t, 0.54, 0.58, 0.94, 1.08)})
		Forge.dial(_halo, 0.20 * swell(t, 0.62, 0.9, hit + 0.4, hit + 0.9))
		_leds.set_shader_parameter("power", 1.0 + 0.9 * swell(t, 0.45, 0.65, hit + 0.4, hit + 0.8))
		_glow.light_energy = (0.10 * up + 0.24 * swell(t, 0.56, 0.8, hit + 0.4, hit + 0.9))
		_white.light_energy = 0.12 * up


# --- anillos orbitales -------------------------------------------------------------------------

## Tres aros de acero giran alrededor de un nucleo de energia que descarga sobre la carta.
class Orbit extends Gear:
	const SIZES := [[44.0, 4.4], [35.0, 3.8], [26.0, 3.2]]

	var _rings := []
	var _core: MeshInstance3D
	var _skin: MeshInstance3D
	var _halo: MeshInstance3D
	var _bolts := []
	var _spirals := []
	var _wisps: MultiMeshInstance3D
	var _wave: MeshInstance3D
	var _glow: OmniLight3D


	func _init(forge: Forge, place: Vector2, color: Color, lying: bool, from: Vector2) -> void:
		super(forge, place, color, lying, from)
		hit = 1.05
		for i in 3: _rings.append(f.model(["orbit ring", i], _build_ring.bind(SIZES[i][0], SIZES[i][1]), Transform3D.IDENTITY, null, [_leds]))
		_skin = f.add(ball(13), f.paint(GLASS, {"tone": tone.lerp(Color.WHITE, 0.3), "power": 2.2}), Transform3D.IDENTITY, null, false)
		_core = f.add(ball(8.5), f.lamp_paint(tone.lerp(Color.WHITE, 0.25), 1.3), Transform3D.IDENTITY, null, false)
		_halo = f.halo(Vector3.ZERO, 150, tone, 0.0)
		for i in 6: _bolts.append(bolt(Vector3.ZERO, Vector3.UP, 6.0, 2.4, tone.lerp(Color.WHITE, 0.4)))
		for i in 3: _spirals.append(coil(Vector4(33.0, 20.0, 3.0, 50.0), 1.6 + 0.3 * i, 0.4, tone.lerp(Color.WHITE, 0.2 * i)))
		_wisps = cubes(RISE, 130, shades(tone), {"shape": Vector3(half.x + 5, half.y + 6, 70), "power": 0.9}, spot())
		_wave = outline(place, tone, half + COLLAR, 2.0)
		_glow = f.lamp(spot(0, 0, 78), tone, 0.0, 2.4)


	## Aro plano: dos coronas de acero con luz entre medias y cuatro contrapesos.
	func _build_ring(n: Node3D, radius: float, wide: float) -> void:
		var many := 32
		f.add(f.frame(Forge.ngon(radius, many), Forge.ngon(radius - wide, many), -2.4, 2.4, 0.9), shell(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(radius - 0.1, many), Forge.ngon(radius - wide + 0.1, many), -2.4, 2.4, 0.9), steel(), Transform3D(Basis(Vector3.RIGHT, PI), Vector3.ZERO), n)
		f.add(f.ring(radius + 0.2, 0.7, many), f.slot(0), Transform3D.IDENTITY, n, false)
		for i in 4:
			var a := i * PI / 2
			put(n, f.box(wide + 5, 8, 9, 2.4), dark(), cos(a) * (radius - wide / 2), 0, sin(a) * (radius - wide / 2), Basis(Vector3.UP, -a))
			put(n, f.box(2.2, 9, 5, 0.4), f.slot(0), cos(a) * (radius + 1), 0, sin(a) * (radius + 1), Basis(Vector3.UP, -a), false)


	func _work(t: float, late: float, up: float) -> void:
		var gone := 1.0 - ramp(late, 0.55, 1.05)
		var on := swell(t, 0.24, 0.44, hit + 0.45, hit + 0.8)
		var mid := spot(0, -40, lerpf(4, 84, up * gone))
		var turn := t * 3.4
		_rings[0].transform = Transform3D(Basis(Vector3.RIGHT, 0.55 + 0.25 * sin(turn)) * Basis(Vector3.UP, turn * 0.6), mid)
		_rings[1].transform = Transform3D(Basis(Vector3.BACK, 0.9 + turn * 0.7) * Basis(Vector3.UP, turn), mid)
		_rings[2].transform = Transform3D(Basis(Vector3(1, 0.4, 0.6).normalized(), 1.7 + turn * 1.1), mid)
		for r: Node3D in _rings:
			r.visible = up * gone > 0.03
			r.scale = Vector3.ONE * lerpf(0.4, 1.0, clampf(up * gone, 0.0, 1.0))
		for q: MeshInstance3D in [_core, _skin]:
			q.transform = Transform3D(Basis.from_scale(Vector3.ONE * maxf(on, 0.01) * (1.0 + 0.08 * sin(t * 22.0))), mid)
			q.visible = on > 0.02
		_halo.position = mid
		Forge.dial(_halo, 0.22 * on)
		for i in 6:
			var a := i * TAU / 6 + t * 1.5
			var to := mid + Vector3(cos(a) * 33, sin(a * 2.0) * 16, sin(a) * 33) * S if i < 3 else spot((i - 4) * half.x * 0.9, -half.y * 0.7 + half.y * 0.66 * (i - 3), 1.5)
			tune(_bolts[i], {"a": mid / S, "b": to / S, "t": t, "power": (0.9 if i < 3 else 1.1 * smoothstep(0.5, 0.6, t) + 0.8 * swell(late, 0.0, 0.04, 0.14, 0.4)) * on})
		for i in 3:
			_spirals[i].transform = Transform3D(Basis(Vector3.UP, -t * 7.0 + i * TAU / 3), spot(0, 0, 0))
			tune(_spirals[i], {"power": 1.3 * swell(t, 0.5, 0.7, hit + 0.3, hit + 0.6)})
		tune(_wisps, {"t": t, "on": swell(t, 0.5, 0.7, hit + 0.7, hit + 1.1)})
		var ring_ := clampf(late / 0.4, 0.0, 1.0)
		_wave.transform = Transform3D(Basis.from_scale(Vector3(1 + 0.8 * ring_, 1, 1 + 0.8 * ring_)), spot(0, 0, 3))
		Forge.dial(_wave, 2.0 * (1.0 - ring_) if late > 0.0 else 0.0)
		_leds.set_shader_parameter("power", 0.8 + 1.2 * on)
		_glow.position = mid
		_glow.light_energy = 0.20 * on
		_white.light_energy = 0.34 * up * gone
