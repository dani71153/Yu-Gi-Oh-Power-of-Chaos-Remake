extends RefCounted
## Maquinas de Kaiba que destruyen una carta (Pen de Kaiba, K26): el satelite que la borra, las mil
## cuchillas y la cuba de acido. Trabajan igual que la jaula (Cage, duel_machines_break_kaiba.gd):
## apuntan hasta HOLD, donde esperan al motor; `take` les da la carta y en FREE el duelo sigue.

const Kit := preload("res://scenes/duel/duel_machine_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Digital := preload("res://scenes/duel/duel_digital.gd")
const S := Forge.S
const RED := Kit.RED


## Lo comun: la carta entera en una sola pieza que se puede cortar, calentar y deshacer.
class Eraser extends Kit:
	func whole(texture: Texture2D, cuts: Array) -> Array:   # [nodo, pintura]
		var paint: ShaderMaterial = f.paint(SLICE, {"art": texture, "cuts": PackedVector3Array(cuts), "dim": f.shade()})
		var hub := f.hub()
		piece(PackedVector2Array([Vector2(-25, -36), Vector2(25, -36), Vector2(25, 36), Vector2(-25, 36)]), paint, hub)
		return [hub, paint]


# --- satelite ----------------------------------------------------------------------------------

## Nobleman of Crossout y Extermination, Exile of the Wicked y Eternal Rest: un satelite baja, marca la
## casilla y la borra con una columna de luz. Si la carta sale del juego, sus cubos no vuelven.
class Satellite extends Eraser:
	const HOLD := 0.52
	const FREE := 1.42
	const ENDS := 1.95
	const SHOT := 0.74                 # hora del disparo

	var lost := false                  # la carta sale del juego
	var _high := 168.0
	var _size := 1.0
	var _roll := 0.0
	var _source: Array
	var _sat: Node3D
	var _leds: ShaderMaterial
	var _eye: ShaderMaterial
	var _core := []
	var _rings := []
	var _aim := []
	var _chevs := []
	var _mark: MeshInstance3D
	var _card: Array = []              # [nodo, pintura], cuando se sabe cual es
	var _bits: MultiMeshInstance3D
	var _wisps: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _smoke: MultiMeshInstance3D
	var _halos := []
	var _lamp: OmniLight3D
	var _top: OmniLight3D


	## `crowd`: hay mas de uno a la vez y van mas pequeños.
	func _init(forge: Forge, place: Vector2, from: Vector2, roll: float, crowd := false) -> void:
		super(forge, place, Digital.CYAN.lerp(Color(0.30, 0.75, 1.0), 0.7))
		_roll = roll
		_size = 0.55 if crowd else 1.0
		# En la fila del fondo, mas bajo: si no, se saldria de la pantalla.
		_high = lerpf(112.0, 168.0, clampf((place.y - 140.0) / 108.0, 0.0, 1.0)) * (0.8 if crowd else 1.0)
		_source = frame_light(from, tone)
		_leds = f.lamp_paint(tone, 1.4)
		_eye = f.lamp_paint(tone.lerp(Color.WHITE, 0.4), 0.4)
		_sat = f.model(["satellite"], _build, Transform3D.IDENTITY, null, [_leds, _eye])
		for r: float in [17.0, 9.0, 3.6]: _core.append(laser(r * (0.8 if crowd else 1.0), tone if r > 5 else Color.WHITE))
		for i in 5: _rings.append(f.add(f.ring(24, 0.9), f.ray_paint(tone.lerp(Color.WHITE, 0.3)), Transform3D.IDENTITY, null, false))
		for i in 3: _aim.append(laser(0.5, RED))
		for i in 4: _chevs.append(f.add(f.prism(PackedVector2Array([Vector2(0, 0), Vector2(16, 0), Vector2(16, 3), Vector2(3, 3), Vector2(3, 16), Vector2(0, 16)]), 0, 1, 0.1), f.ray_paint(RED.lerp(Color(1, 0.6, 0.3), 0.3)), Transform3D.IDENTITY, null, false))
		_mark = outline(place, tone, Vector2(38, 49), 2.0)
		_spark = sparks(150, spot(0, 0, 4), {"loops": true, "until": 99.0, "life": 0.4, "reach": 86.0, "fall": 30.0, "spread": 1.0, "wide": 0.4, "tone": Color(0.7, 0.9, 1.0)})
		_smoke = smoke(30, spot(0, 0, 3), {"tone": Color(0.4, 0.55, 0.7), "ring": 26.0, "until": 0.3, "life": 0.8, "climb": 14.0, "drift": 60.0, "size": 28.0, "power": 0.25})
		_halos = [f.halo(spot(0, 0, 8), 230, tone, 0.0), f.halo(Vector3.ZERO, 120, tone, 0.0)]
		_lamp = f.lamp(spot(0, 0, 34), tone, 0.0, 2.6)
		_top = f.lamp(spot(0, 60, _high + 60), Color(0.9, 0.95, 1.0), 0.0, 3.4)


	func take(texture: Texture2D, roll: float, tomb: Vector2) -> void:
		_roll = roll
		_card = whole(texture, [Vector3(1, 0, 999), Vector3(1, 0, 999), Vector3(1, 0, 999)])
		_wisps = cubes(RISE, 220, Array(Digital.palette(texture)), {"shape": Vector3(20, 30, _high * 0.85), "power": 0.9}, spot())
		if not lost: _bits = shred(texture, at, roll, tomb, {"melt": 0.5, "trip": 0.75, "arch": 60.0})


	func _build(n: Node3D) -> void:   # cañon hacia -Y
		f.add(f.prism(Forge.ngon(17, 8, PI / 8), -12, 16, 4, true), shell(), Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.ngon(12, 8, PI / 8), 14, 24, 3, true), steel(), Transform3D.IDENTITY, n)
		var up := func(y: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0, y, 0) * S)
		f.add(f.tube(15, 11, 12), dark(), up.call(-17.0), n)
		f.add(f.ring(14, 1.8), chrome(), up.call(-23.0), n)
		f.add(f.tube(11, 11, 2.0), f.slot(1), up.call(-23.4), n, false)
		f.add(f.ring(17.6, 0.9, 32), f.slot(0), up.call(2.0), n, false)
		for i in 4:
			var a := PI / 4 + i * PI / 2
			f.rod(Vector3(cos(a) * 15, -6, sin(a) * 15) * S, Vector3(cos(a) * 20, -30, sin(a) * 20) * S, 1.6, steel(), n)
			f.add(ball(2.4, 14), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(cos(a) * 20, -31, sin(a) * 20) * S), n, false)
		f.rod(Vector3(0, 24, 0) * S, Vector3(0, 44, 0) * S, 1.0, chrome(), n)
		f.add(ball(2.2, 14), f.slot(0), up.call(45.0), n, false)
		for s: float in [-1.0, 1.0]:
			f.rod(Vector3(s * 15, 4, 0) * S, Vector3(s * 34, 4, 0) * S, 2.6, chrome(), n)
			# Paneles inclinados hacia quien mira.
			var b := Basis(Vector3.RIGHT, 0.75)
			var mid := Vector3(s * 66, 4, 0)
			f.add(f.box(66, 2.6, 34, 3), steel(), Transform3D(b, mid * S), n)
			for i in 6:
				for j in 2: f.add(f.box(9.2, 1.0, 14.2, 0.6), f.metal(Color(0.05, 0.16, 0.42), 0.18, 0.1, 0.8), Transform3D(b, (mid + b * Vector3(-26 + i * 10.4, 1.7, -7.7 + j * 15.4)) * S), n)
			f.add(f.box(66, 0.8, 1.0, 0.1), f.slot(0), Transform3D(b, (mid + b * Vector3(0, 1.9, 0)) * S), n, false)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 1.5, ENDS - 0.05))
		dial_frame(_source, swell(t, 0.0, 0.12, 1.2, 1.5))
		var down := land(t, 0.02, 0.36, 0.5) * (1.0 - smoothstep(1.45, 1.85, t))
		var mid := spot(0, -4, lerpf(_high + 165.0, _high, down))
		_sat.transform = Transform3D((Basis(Vector3.UP, 0.16 * sin(now * 1.4)) * Basis(Vector3.BACK, 0.03 * sin(now * 3.0))).scaled(Vector3.ONE * _size), mid)
		_sat.visible = down > 0.02
		var charge := smoothstep(0.42, SHOT, t)
		var fire := swell(t, SHOT, 0.80, 1.22, 1.42)
		_eye.set_shader_parameter("power", 0.4 + 2.6 * charge * (1.0 - smoothstep(1.35, 1.55, t)))
		var a := mid + Vector3(0, -24.0 * _size, 0) * S
		var b := spot(0, 0, 0.5)
		for i in 3:
			stretch(_core[i], a, b)
			var w := maxf(fire * (1.0 + 0.10 * sin(now * 70.0 + i)), 0.02)
			_core[i].transform.basis.x *= w
			_core[i].transform.basis.z *= w
			Forge.dial(_core[i], [0.22, 0.42, 1.2][i] * fire)
			var ang := now * 3.0 + i * TAU / 3
			stretch(_aim[i], a, spot(cos(ang) * 24, sin(ang) * 34, 1))
			Forge.dial(_aim[i], 0.9 * swell(t, 0.28, 0.40, 0.70, 0.78))
		for i in 5:
			var u := fposmod(now * 2.2 + i / 5.0, 1.0)
			_rings[i].transform = Transform3D(Basis.from_scale(Vector3(1.0 - 0.25 * u, 1, 1.0 - 0.25 * u)), a.lerp(b, u))
			Forge.dial(_rings[i], 1.2 * fire)
		var close_ := lerpf(1.8, 1.0, smoothstep(0.26, 0.50, t)) + 0.05 * sin(now * 7.0) * (1.0 - charge)
		var lying := absf(sin(_roll)) > 0.5
		for i in 4:
			var s := Vector2(-1.0 if i % 2 == 0 else 1.0, -1.0 if i < 2 else 1.0)
			var out := Vector2(47, 36) if lying else Vector2(36, 47)
			_chevs[i].transform = Transform3D(Basis(Vector3(-s.x, 0, 0), Vector3.UP, Vector3(0, 0, -s.y)), spot(s.x * out.x * close_, s.y * out.y * close_, 2))
			Forge.dial(_chevs[i], 1.8 * swell(t, 0.20, 0.30, 0.78, 0.9))
		Forge.dial(_mark, 2.0 * fire)
		tune(_spark, {"t": now, "power": 1.0 * fire})
		tune(_smoke, {"t": t - 0.78})
		Forge.dial(_halos[0], 0.24 * fire)
		_halos[1].position = a
		Forge.dial(_halos[1], 0.6 * charge * (1.0 - smoothstep(1.35, 1.55, t)))
		_lamp.light_energy = 0.24 * fire
		_top.light_energy = 0.75 * down
		if _card.is_empty(): return
		var gone := clampf((t - 0.90) / 0.46, 0.0, 1.0)
		_card[0].transform = Transform3D(Basis(Vector3.UP, -_roll), spot(0, 0, 0.6 + 10.0 * smoothstep(0.80, 1.2, t)))
		_card[0].visible = gone < 1.0
		_card[1].set_shader_parameter("gone", gone)
		_card[1].set_shader_parameter("dim", lerpf(f.shade(), 1.25, smoothstep(0.74, 0.9, t)))
		tune(_wisps, {"t": t, "on": swell(t, 0.88, 1.02, 1.30, 1.55)})
		if _bits != null:
			tune(_bits, {"t": t - 0.95})
			_bits.visible = t > 0.95


# --- mil cuchillas -----------------------------------------------------------------------------

## Thousand Knives: dos railes sacan un abanico de cuchillas que se para en el aire, apunta y cae.
class Knives extends Eraser:
	const HOLD := 0.56
	const FREE := 1.55
	const ENDS := 1.95
	const MANY := 21

	var _roll := 0.0
	var _source: Array
	var _leds: ShaderMaterial
	var _rails := []
	var _knives := []
	var _trails := []
	var _mark: Array = []
	var _card: Array = []
	var _bits: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _flash: MeshInstance3D
	var _lamp: OmniLight3D
	var _white: OmniLight3D


	func _init(forge: Forge, place: Vector2, from: Vector2, roll: float) -> void:
		super(forge, place, Color(0.35, 0.80, 1.0))
		_roll = roll
		_source = frame_light(from, tone)
		_leds = f.lamp_paint(tone, 1.6)
		for i in 2: _rails.append(f.model(["knife rail"], _build_rail, Transform3D.IDENTITY, null, [_leds]))
		for i in MANY:
			_knives.append(f.model(["knife"], _build_knife, Transform3D.IDENTITY, null, [_leds]))
			_trails.append(laser(0.7, tone))
		_spark = sparks(240, spot(0, 0, 6), {"until": 0.22, "life": 0.5, "reach": 105.0, "spread": 1.0, "wide": 0.5})
		_mark = [outline(place, RED, Vector2(37, 48), 1.8), f.add(f.ring(20, 0.7), f.ray_paint(RED), Transform3D(Basis.IDENTITY, spot(0, 0, 3)), null, false)]
		_flash = f.halo(spot(0, 0, 20), 190, Color(0.8, 0.95, 1.0), 0.0)
		_lamp = f.lamp(spot(0, 0, 60), tone, 0.0, 2.2)
		_white = f.lamp(spot(0, 60, 170), Color(0.92, 0.96, 1.0), 0.0, 3.6)


	func take(texture: Texture2D, roll: float, tomb: Vector2) -> void:
		_roll = roll
		_card = whole(texture, [Vector3(0.94, 0.34, 2.0), Vector3(0.5, -0.87, 8.0), Vector3(0.98, -0.2, -10.0)])
		_bits = shred(texture, at, roll, tomb, {"melt": 0.40, "trip": 0.75, "arch": 46.0})


	func _build_knife(n: Node3D) -> void:   # punta hacia +Z
		f.add(f.prism(PackedVector2Array([Vector2(-2.6, -8), Vector2(2.6, -8), Vector2(3.0, 6), Vector2(0, 20), Vector2(-3.0, 6)]), -0.9, 0.9, 0.8, true), f.metal(Color(0.93, 0.95, 1.0), 0.16, 0.2, 0.5), Transform3D.IDENTITY, n)
		put(n, f.box(0.8, 2.2, 15, 0.2), f.slot(0), 0, 0, 0, Basis.IDENTITY, false)
		put(n, f.box(10, 2.6, 2.6, 0.9), steel(), 0, 0, -9)
		f.rod(Vector3(0, 0, -10) * S, Vector3(0, 0, -20) * S, 1.5, rubber(), n)
		put(n, f.box(4, 3, 3, 1), shell(), 0, 0, -21)


	func _build_rail(n: Node3D) -> void:
		put(n, f.box(18, 10, 66, 4), shell(), 0, 4, 0)
		put(n, f.box(11, 12, 58, 2), dark(), 0, 7, 0)
		for i in 6: put(n, f.box(7, 2, 5, 0.6), f.slot(0), 0, 13, -25 + i * 10, Basis.IDENTITY, false)
		for z: float in [-33.0, 33.0]: put(n, f.box(21, 13, 8, 3), steel(), 0, 6, z)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.18, 1.5, ENDS - 0.05))
		dial_frame(_source, swell(t, 0.0, 0.12, 1.2, 1.5))
		var up := land(t, 0.02, 0.20, 0.5) * (1.0 - smoothstep(0.66, 0.88, t))
		# Los railes, en la junta entre dos casillas.
		for i in 2:
			_rails[i].position = spot(-117 if i == 0 else 117, 104, lerpf(-18, 0, up))
			_rails[i].visible = up > 0.02
		var turn := Basis(Vector3.UP, -_roll)
		var away := smoothstep(1.20, 1.50, t)
		for i in MANY:
			var row := i / 7
			var u := (i % 7 - 3.0) / 3.0
			var side := -1.0 if (i * 7) % 2 == 0 else 1.0
			var home := spot(side * 117, 78 + (i % 6) * 10, 14)
			var fan := spot(u * (112.0 - row * 16.0), 30.0 - 26.0 * absf(u) - row * 8.0, 78.0 + row * 26.0 - 20.0 * u * u + 2.0 * sin(now * 3.0 + i))
			var goal := spot() + turn * (Vector3(-19.0 + (i * 13 % 39), 5.0, -28.0 + (i * 23 % 57)) * S)
			var born := land(t, 0.12 + 0.012 * i, 0.34 + 0.010 * i, 0.8)
			var go := pow(clampf((t - 0.66 - 0.011 * ((i * 11) % MANY)) / 0.13, 0.0, 1.0), 1.7)
			var here := home.lerp(fan, born).lerp(goal, go)
			var way := Vector3(0, 0.9, -0.4).normalized().slerp((goal - fan).normalized(), smoothstep(0.34, 0.54, t)).normalized()
			var x := way.cross(Vector3.UP).normalized()
			_knives[i].transform = Transform3D(Basis(x, -way.cross(x), way).orthonormalized().scaled_local(Vector3.ONE * 1.55), here - way * 25.0 * S * go - Vector3(0, 40.0 * away, 0) * S)
			_knives[i].visible = t > 0.12 + 0.012 * i and away < 0.98
			stretch(_trails[i], here - way * 20 * S, here - way * (20 + 62 * sin(PI * clampf(go, 0.02, 0.98))) * S)
			Forge.dial(_trails[i], 1.3 * sin(PI * go))
		for m in 2: Forge.dial(_mark[m], 1.6 * swell(t, 0.20, 0.32, 0.68, 0.8))
		_mark[1].transform = Transform3D(Basis.from_scale(Vector3.ONE * (lerpf(2.0, 1.0, smoothstep(0.2, 0.5, t)) + 0.05 * sin(now * 7.0))), spot(0, 0, 3))
		tune(_spark, {"t": t - 0.78})
		Forge.dial(_flash, 0.6 * swell(t, 0.76, 0.82, 0.92, 1.14))
		_lamp.light_energy = 0.12 * swell(t, 0.1, 0.4, 1.2, 1.5) + 0.3 * swell(t, 0.78, 0.86, 0.97, 1.2)
		_white.light_energy = 0.5 * swell(t, 0.1, 0.4, 1.3, 1.6)
		if _card.is_empty(): return
		var gone := clampf((t - 1.12) / 0.40, 0.0, 1.0)
		var cut := 60.0 if t > 0.88 else -90.0
		_card[0].transform = Transform3D(turn, spot(0, 0, 0.6 - 1.5 * swell(t, 0.78, 0.80, 0.84, 0.95)))
		_card[0].visible = gone < 1.0
		_card[1].set_shader_parameter("gone", gone)
		_card[1].set_shader_parameter("dim", lerpf(f.shade(), 0.95, smoothstep(0.62, 0.74, t)))
		_card[1].set_shader_parameter("along", Vector3.ONE * cut)
		_card[1].set_shader_parameter("heat", swell(t, 0.82, 0.96, 1.3, 1.5))
		tune(_bits, {"t": t - 1.12})
		_bits.visible = t > 1.12


# --- cuba de acido -----------------------------------------------------------------------------

## Acid Trap Hole: el suelo se abre bajo la carta, dos tuberias llenan el foso y la carta se hunde de un
## lado mientras el acido se la come.
class Acid extends Kit:
	const HOLD := 0.13                 # solo la señala: el motor aun puede voltearla
	const FREE := 1.55
	const ENDS := 2.05
	const DEEP := 40.0
	const LIQUID := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 tone : source_color;
uniform float t = 0.0;
varying vec2 p;
float h(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 q) { vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { p = VERTEX.xz * 60.0; }
void fragment() {
	float flow = n(p * 0.09 + vec2(t * 0.9, -t * 0.6)) * 0.6 + n(p * 0.21 - vec2(t * 0.7, t * 1.1)) * 0.4;
	float vein = smoothstep(0.09, 0.0, abs(flow - 0.52));
	vec2 cell = floor(p * 0.11);
	vec2 at = fract(p * 0.11) - 0.5 - (vec2(h(cell), h(cell + 7.0)) - 0.5) * 0.5;
	float beat = fract(t * 1.3 + h(cell + 3.0));
	float bubble = smoothstep(0.05, 0.0, abs(length(at) - beat * 0.42)) * (1.0 - beat) * step(0.35, h(cell + 11.0));
	ALBEDO = mix(tone * 0.10, tone * 0.85, smoothstep(0.25, 0.8, flow)) + mix(tone, vec3(1.0), 0.45) * (vein * 0.75 + bubble * 1.2);
}
"""

	var _roll := 0.0
	var _size: Vector2                 # semilados del foso
	var _source: Array
	var _leds: ShaderMaterial
	var _pit: Pit
	var _pool: MeshInstance3D
	var _card: MeshInstance3D
	var _pipes := []
	var _jets := []
	var _splash := []
	var _balls := []
	var _fumes: MultiMeshInstance3D
	var _bits: MultiMeshInstance3D
	var _glow: MeshInstance3D
	var _mark: MeshInstance3D
	var _lamp: OmniLight3D


	func _init(forge: Forge, place: Vector2, from: Vector2, roll: float, ground: Texture2D) -> void:
		super(forge, place, Color(0.55, 1.0, 0.10))
		_roll = roll
		_size = Vector2(44, 33) if absf(sin(roll)) > 0.5 else Vector2(33, 44)
		_source = frame_light(from, tone)
		_leds = f.lamp_paint(tone, 1.4)
		_pit = pit(place, DEEP, ground, _size, 1.6)
		var corner := minf(_size.x, _size.y) * 0.29 - 0.2
		_pool = f.add(f.prism(Forge.octagon(_size.x - 0.4, _size.y - 0.4, corner), -1, 0, 0.02), f.paint(LIQUID, {"tone": tone}), Transform3D.IDENTITY, null, false)
		for s: float in [-1.0, 1.0]:
			# De las juntas de atras a la boca, en diagonal sobre el borde del foso.
			var foot := Vector2(s * 39.0, -53.0)
			var mouth := Vector2(s * minf(_size.x - 8.0, 27.0), -_size.y + 6.0)
			_pipes.append(f.model(["acid pipe", s, _size], _build_pipe.bind(foot, mouth), Transform3D.IDENTITY, null, [_leds]))
			var pts := []
			for k in 15:
				var u := k / 14.0
				var p := mouth.lerp(mouth * 0.45, sqrt(u))
				pts.append(spot(p.x, p.y, lerpf(22, -20, u * u)))
			_jets.append(f.add(Forge.hose(pts, 4.0, 12), f.lamp_paint(tone.lerp(Color(1, 1, 0.5), 0.2), 0.9), Transform3D.IDENTITY, null, false))
			_splash.append(sparks(90, spot(mouth.x * 0.45, mouth.y * 0.45, -4), {"loops": true, "until": 99.0, "life": 0.45, "reach": 44.0, "fall": 90.0, "spread": 0.9, "wide": 0.5, "tone": tone}))
		for i in 16: _balls.append(f.add(ball(1.0, 16), f.paint(GLASS, {"tone": tone.lerp(Color.WHITE, 0.3), "power": 2.4}), Transform3D.IDENTITY, null, false))
		_fumes = smoke(40, spot(), {"tone": Color(0.42, 0.75, 0.12), "loops": true, "until": 99.0, "ring": 24.0, "life": 1.1, "climb": 66.0, "drift": 14.0, "size": 34.0, "power": 0.20})
		_glow = f.halo(spot(0, 0, 4), 190, tone, 0.0)
		_mark = outline(place, tone, _size + Vector2(5, 5), 1.6)
		_lamp = f.lamp(spot(0, 0, 20), tone, 0.0, 2.2)


	func take(texture: Texture2D, roll: float, tomb: Vector2) -> void:
		_roll = roll
		_card = sick(texture, at, roll)
		_bits = shred(texture, at, roll, tomb, {"melt": 0.40, "trip": 0.75, "arch": 60.0, "from": spot(0, 0, -6) / S})


	func _build_pipe(n: Node3D, foot: Vector2, mouth: Vector2) -> void:
		var base := Vector3(foot.x, 0, foot.y)
		var way := Vector3(mouth.x - foot.x, 0, mouth.y - foot.y).normalized()
		var top := base + Vector3(0, 25, 0)
		var end := Vector3(mouth.x, 25, mouth.y)
		f.rod((base + Vector3(0, -8, 0)) * S, (top - Vector3(0, 3, 0)) * S, 6.4, steel(), n)
		f.add(ball(7.8), shell(), Transform3D(Basis.IDENTITY, top * S), n)
		f.rod(top * S, end * S, 6.0, steel(), n)
		f.rod((end - way * 5.0) * S, (end - way * 1.6) * S, 7.8, shell(), n)
		f.rod((end - way * 1.4) * S, end * S, 6.8, f.slot(0), n)
		put(n, f.box(19, 5, 19, 4), shell(), base.x, 1, base.z)
		put(n, f.tube(2.6, 2.6, 15, 14), hazard(), top.x, 38, top.z)
		f.add(f.ring(7, 1.3), hazard(), Transform3D(Basis.IDENTITY, (top + Vector3(0, 20, 0)) * S), n)
		for i in 4: stud((base + Vector3((i % 2 * 2 - 1) * 7, 3.4, (i / 2 * 2 - 1) * 7)) * S, 1.4, n)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.18, 1.6, ENDS - 0.05))
		dial_frame(_source, swell(t, 0.0, 0.12, 1.2, 1.5))
		var shut := 1.0 - smoothstep(1.58, 1.88, t)
		var up := land(t, 0.14, 0.38, 0.6) * shut
		var open := smoothstep(0.16, 0.38, t) * shut
		_pit.pose(open)
		var fill := smoothstep(0.36, 0.86, t)
		var high := lerpf(-DEEP + 1.0, -7.0, fill)
		_pool.position = spot(0, 0, high)
		_pool.visible = open > 0.3
		tune(_pool, {"t": now})
		var flow := swell(t, 0.32, 0.42, 0.98, 1.12)
		for i in 2:
			_pipes[i].position = spot(0, 0, lerpf(-64, 0, up))
			_pipes[i].visible = up > 0.02
			_jets[i].visible = flow > 0.55
			tune(_jets[i], {"power": 0.95 * flow})
			tune(_splash[i], {"t": now, "power": 1.8 * flow})
			_splash[i].position.y = (high + 1.0) * S
		for i in 16:
			var u := fposmod(now * (1.1 + 0.13 * (i % 5)) + i * 0.37, 1.0)
			var p := Vector2(-0.75 + (i * 17 % 49) / 32.0, -0.78 + (i * 29 % 69) / 44.0) * _size
			_balls[i].transform = Transform3D(Basis.from_scale(Vector3.ONE * (1.0 + 3.6 * u) * (0.6 + 0.1 * (i % 5))), spot(p.x, p.y, high + 1.0 + 16.0 * u * u))
			_balls[i].visible = fill > 0.5 and u < 0.92 and open > 0.7
		tune(_fumes, {"t": now, "power": 0.20 * swell(t, 0.5, 0.8, 1.4, 1.7)})
		Forge.dial(_glow, 0.30 * swell(t, 0.4, 0.8, 1.35, 1.65))
		Forge.dial(_mark, (1.4 + 0.3 * sin(now * 8.0)) * swell(t, 0.02, 0.12, 0.26, 0.40))
		_leds.set_shader_parameter("power", 1.0 + 1.0 * flow)
		_lamp.light_energy = 0.30 * swell(t, 0.34, 0.7, 1.35, 1.65)
		if _card == null: return
		# Primero cuelga sobre el foso; luego se hunde por el lado de atras.
		var sink := smoothstep(0.50, 1.26, t)
		_card.transform = Transform3D(Basis(Vector3.RIGHT, -0.62 * sink - 0.06 * sin(t * 20.0) * sink * (1.0 - sink)) * Basis(Vector3.BACK, 0.16 * sink) * Basis(Vector3.UP, -_roll), spot(0, 2.0 * sink, lerpf(0.6, high - 7.0, sink)))
		tune(_card, {"rot": smoothstep(0.62, 1.32, t) * 0.8, "dim": lerpf(f.shade(), 1.0, smoothstep(0.2, 0.4, t)), "still": 1.0})
		_card.visible = t < 1.40
		tune(_bits, {"t": t - 1.16})
		_bits.visible = t > 1.16
