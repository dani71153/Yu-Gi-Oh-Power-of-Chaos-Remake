extends RefCounted
## Maquinas de Kaiba que paran algo (Pen de Kaiba, K26): el cortafuegos de las trampas que anulan
## pagando un coste, y los escudos de los tres guardianes. El cortafuegos trabaja como las bobinas
## (Coils, duel_machines_rule_kaiba.gd) y los escudos como la cupula (Dome, duel_monsters_core_kaiba.gd):
## mismas horas y mismas entradas.

const Kit := preload("res://scenes/duel/duel_machine_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S
const RED := Kit.RED


# --- cortafuegos -------------------------------------------------------------------------------

## Solemn Judgment, Magic Jammer, Seven Tools of the Bandit y Horn of Heaven: la carta lanza su energia
## contra un muro de hexagonos; el muro se cierra encima, le pone el candado y la apaga.
class Firewall extends Kit:
	const HOLD := 1.36                 # cerrada y apagada; el motor la retira despues
	const FREE := 1.86
	const ENDS := 2.55
	const RADIUS := 60.0
	const STEP := 0.345                # angulo entre dos hexagonos
	const LID := 13.0                  # altura de la tapa

	var stays := false                 # la carta sigue en la mesa: el candado se abre
	var _roll: float
	var _face: float                   # hacia donde mira el muro: 0 al jugador, PI al rival
	var _source: Array
	var _leds: ShaderMaterial
	var _tiles := []
	var _foot: Node3D
	var _lock: Node3D
	var _card: MeshInstance3D
	var _bits: MultiMeshInstance3D
	var _shots := []
	var _spark: MultiMeshInstance3D
	var _halo: MeshInstance3D
	var _bang: MeshInstance3D
	var _mark: MeshInstance3D
	var _bolts := []
	var _lamp: OmniLight3D
	var _red: OmniLight3D


	func _init(forge: Forge, place: Vector2, texture: Texture2D, roll: float, tomb: Vector2, from: Vector2) -> void:
		super(forge, place, Color(0.20, 0.78, 1.0))
		_roll = roll
		_face = 0.0 if from.y >= place.y else PI
		_source = frame_light(from, Color(1.0, 0.25, 0.6))
		_leds = f.lamp_paint(tone, 1.5)
		_card = sick(texture, place, roll)
		_bits = shred(texture, place, roll, tomb, {"melt": 0.4, "trip": 0.8, "arch": 30.0, "power": 0.35})
		_foot = f.model(["firewall foot"], _build_foot, Transform3D(Basis(Vector3.UP, _face), spot()), null, [_leds])
		for row in 4:
			for col in 7 - row % 2:
				var node := f.model(["firewall tile"], _build_tile)
				var fill := f.add(f.prism(Forge.ngon(9.7, 6, PI / 6), -0.3, 0.3, 0.05, true), f.ray_paint(tone), Transform3D.IDENTITY, node, false)
				var edge := f.add(f.frame(Forge.ngon(10.2, 6, PI / 6), Forge.ngon(9.0, 6, PI / 6), -1.7, 1.7, 0.1), f.ray_paint(tone.lerp(Color.WHITE, 0.35)), Transform3D.IDENTITY, node, false)
				_tiles.append([node, fill, edge, (col - 3.0 + 0.5 * (row % 2)) * STEP, row])
		for i in 4: _shots.append(laser([4.6, 2.0, 1.0, 1.0][i], [RED, Color(1.0, 0.85, 0.7), RED, RED][i]))
		var wall := _on_wall(0.0, 30.0)
		_spark = sparks(200, wall, {"loops": true, "until": 99.0, "life": 0.42, "reach": 84.0, "fall": 50.0, "spread": 1.0, "wide": 0.4, "way": Basis(Vector3.UP, _face) * Vector3(0, 0.4, -0.9), "tone": Color(1.0, 0.5, 0.25)})
		_halo = f.halo(wall, 120, Color(1.0, 0.5, 0.3), 0.0)
		_bang = f.add(f.ring(16, 0.9), f.ray_paint(Color(1.0, 0.7, 0.5)), Transform3D.IDENTITY, null, false)
		_mark = outline(place, RED, Vector2(37, 48), 1.8)
		_lock = f.model(["padlock"], _build_lock, Transform3D.IDENTITY, null, [_leds])
		for i in 4: _bolts.append(bolt(spot((i % 2 * 2 - 1) * 24, (i / 2 * 2 - 1) * 34, 8), spot(0, 0, 26), 5.0, 2.2, tone))
		_lamp = f.lamp(spot(0, 20, 50), tone, 0.0, 2.6)
		_red = f.lamp(wall, RED, 0.0, 1.8)


	func _on_wall(angle: float, height: float) -> Vector3:
		return spot(sin(angle + _face) * RADIUS, cos(angle + _face) * RADIUS, height)


	func _build_tile(n: Node3D) -> void:
		f.add(f.frame(Forge.ngon(12.0, 6, PI / 6), Forge.ngon(10.1, 6, PI / 6), -1.4, 1.4, 0.7), shell(), Transform3D.IDENTITY, n)


	func _build_foot(n: Node3D) -> void:   # arco de proyectores
		for i in 7:
			var a := (i - 3) * STEP
			var b := Basis(Vector3.UP, a)
			f.add(f.box(19, 8, 10, 2.4), dark(), Transform3D(b, Vector3(sin(a) * RADIUS, 3, cos(a) * RADIUS) * S), n)
			f.add(f.box(15, 1.2, 3, 0.4), f.slot(0), Transform3D(b, Vector3(sin(a) * RADIUS, 7.4, cos(a) * RADIUS) * S), n, false)


	func _build_lock(n: Node3D) -> void:   # tumbado, mirando a +Y
		f.add(f.prism(Forge.octagon(15, 12, 4), -3, 3, 1.6, true), shell(), Transform3D(Basis.IDENTITY, Vector3(0, 0, 7) * S), n)
		var bow_ := [Vector3(9, 0, 2) * S]
		for k in 13: bow_.append(Vector3(cos(PI * k / 12.0) * 9.0, 0, -3.0 - sin(PI * k / 12.0) * 13.0) * S)
		bow_.append(Vector3(-9, 0, 2) * S)
		f.add(Forge.hose(bow_, 2.5, 12), chrome(), Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.ngon(3.6, 16), 2.8, 3.6, 0.1), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 0, 5) * S), n, false)
		put(n, f.box(2.6, 1.4, 8, 0.3), f.slot(0), 0, 3.0, 10, Basis.IDENTITY, false)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.18, 2.0, 2.35))
		dial_frame(_source, swell(t, 0.0, 0.12, 1.3, 1.7))
		var end := 1.0 - smoothstep(1.95, 2.35, t)
		var up := land(t, 0.02, 0.22, 0.5) * end
		_foot.position.y = lerpf(-10, 0, up) * S
		_foot.visible = up > 0.02
		var hit := swell(t, 0.62, 0.68, 0.90, 1.0)
		var shut := smoothstep(0.94, 1.16, t)
		for i in _tiles.size():
			var one: Array = _tiles[i]
			var a: float = one[3]
			var late: float = 0.05 * one[4] + 0.066 * absf(a)
			var born := land(t, 0.16 + late, 0.32 + late, 0.9) * end
			var y: float = 17.0 + one[4] * 17.6
			# Al cerrarse, los hexagonos se tumban y encajan en una tapa; los que sobran se pliegan.
			var line := i / 4
			var used := i < 24 and not (line % 2 == 1 and i % 4 == 3)
			var to := spot((i % 4 - 1.5 + (0.5 if line % 2 else 0.0)) * 19.4, (line - 2.5) * 16.8, LID)
			var turn := Quaternion((Basis(Vector3.UP, a + _face) * UPRIGHT).orthonormalized()).slerp(Quaternion.IDENTITY, shut)
			var size := maxf(born * (1.0 if used else 1.0 - shut), 0.01)
			one[0].transform = Transform3D(Basis(turn) * Basis.from_scale(Vector3.ONE * size), _on_wall(a, y).lerp(to, shut) + Vector3(0, 22.0 * sin(PI * shut), 0) * S)
			one[0].visible = size > 0.02
			var far := Vector2(a * RADIUS, y - 30.0).length()
			var near: float = exp(-pow(far / 22.0, 2.0)) * hit
			var wave: float = exp(-pow((far - (t - 0.64) * 260.0) / 12.0, 2.0)) if t > 0.64 and t < 1.1 else 0.0
			tune(one[1], {"tone": tone.lerp(Color(1.0, 0.35, 0.15), clampf(near * 1.4, 0.0, 1.0))})
			Forge.dial(one[1], (0.07 + 0.55 * near + 0.45 * wave + 0.03 * sin(now * 30.0 + i)) * born * lerpf(1.0, 1.8, shut))
			Forge.dial(one[2], (0.55 + 0.9 * wave) * born)
		var out := _on_wall(0.0, 30.0)
		for i in 4:
			stretch(_shots[i], spot(0, 0, 12) if i < 2 else spot((i * 2 - 5) * 14, 0, 6), out)
			Forge.dial(_shots[i], [0.7, 1.8, 1.0, 1.0][i] * hit)
		tune(_spark, {"t": now, "power": 1.0 * hit})
		Forge.dial(_halo, 0.28 * hit)
		var u := clampf((t - 0.62) / 0.36, 0.0, 1.0)
		_bang.transform = Transform3D(Basis(Vector3.UP, _face) * UPRIGHT * Basis.from_scale(Vector3(0.4 + 2.2 * u, 1, 0.4 + 2.2 * u)), out)
		Forge.dial(_bang, 1.6 * (1.0 - u) if t > 0.62 else 0.0)
		Forge.dial(_mark, 1.7 * swell(t, 0.1, 0.24, 0.9, 1.04))
		var gone := clampf((t - 1.44) / 0.40, 0.0, 1.0) if not stays else 0.0
		var dead := smoothstep(1.02, 1.18, t) * (1.0 - (smoothstep(1.50, 1.80, t) if stays else 0.0))
		tune(_card, {"dead": dead, "heat": 0.35 * swell(t, 0.3, 0.55, 0.9, 1.05), "dim": lerpf(f.shade(), 1.0, smoothstep(0.2, 0.4, t)) + 2.8 * dead, "gone": gone})
		_card.visible = gone < 1.0 and not (stays and t > FREE)
		tune(_bits, {"t": t - 1.44})
		_bits.visible = t > 1.44 and not stays
		var lock := land(t, 1.12, 1.28, 1.6) * (1.0 - smoothstep(1.60, 1.90, t))
		_lock.transform = Transform3D(toward(0.5) * Basis.from_scale(Vector3.ONE * maxf(1.25 * lock, 0.01)), spot(0, 6, lerpf(90, 40, lock)))
		_lock.visible = lock > 0.02
		for v: MeshInstance3D in _bolts: tune(v, {"t": now, "power": 1.6 * swell(t, 1.04, 1.12, 1.28, 1.5)})
		_leds.set_shader_parameter("power", 1.4 + 0.8 * lock)
		_lamp.light_energy = 0.16 * up
		_red.light_energy = 0.26 * hit


# --- los tres guardianes -----------------------------------------------------------------------

## Lo que comparten: el ataque choca en `_wall` y el atacante se queda sin fuerza.
class Ward extends Kit:
	const FREE := 1.30
	const ENDS := 2.0
	const SHOCK := 0.78                # choca el ataque

	var _foe: Vector2
	var _wall: Vector3
	var _leds: ShaderMaterial
	var _card: MeshInstance3D          # el atacante, si esta en la mesa
	var _bars := []
	var _beam := []
	var _drain := []
	var _spark: MultiMeshInstance3D
	var _halo: MeshInstance3D
	var _mark: MeshInstance3D
	var _lamp: OmniLight3D


	func _init(forge: Forge, place: Vector2, foe: Vector2, texture: Texture2D, roll: float, color: Color) -> void:
		super(forge, place, color)
		_foe = foe
		_wall = spot(0, -58, 28)
		_leds = f.lamp_paint(tone, 1.6)
		if texture != null: _card = sick(texture, foe, roll)
		_mark = outline(place, tone, Vector2(35, 46), 1.5)
		_beam = [laser(3.4, RED), laser(1.3, Color(1.0, 0.85, 0.75))]
		if foe != Vector2.INF:
			for s: float in [-1.0, 1.0]: _bars.append(gauge(foe + Vector2(s * 34, 0), RED))
			for i in 5: _drain.append(bolt(Vector3.ZERO, Vector3.ONE, 8.0, 2.4, tone))
		_spark = sparks(130, _wall, {"loops": true, "until": 99.0, "life": 0.36, "reach": 58.0, "fall": 40.0, "spread": 1.0, "wide": 0.45, "way": Vector3(0, 0.5, -0.8), "tone": tone})
		_halo = f.halo(_wall, 90, tone, 0.0)
		_lamp = f.lamp(spot(0, -20, 50), tone, 0.0, 1.7)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.18, 1.7, ENDS - 0.02))
		var up := land(t, 0.02, 0.28, 0.6) * (1.0 - smoothstep(1.60, 1.90, t))
		var on := swell(t, 0.26, 0.42, 1.45, 1.70)
		var hit := swell(t, SHOCK - 0.04, SHOCK, 1.02, 1.14) if _foe != Vector2.INF else 0.0
		_leds.set_shader_parameter("power", 1.0 + 1.0 * on)
		Forge.dial(_mark, 1.3 * on)
		tune(_spark, {"t": now, "power": 1.6 * hit})
		Forge.dial(_halo, 0.24 * hit + 0.05 * on)
		_lamp.light_energy = 0.10 * on + 0.10 * hit
		_guard(t, up, on, hit)
		if _foe == Vector2.INF: return
		for k in 2:
			stretch(_beam[k], Forge.place(_foe.x, _foe.y, 14), _wall)
			Forge.dial(_beam[k], [0.7, 1.7][k] * hit)
		for i in _drain.size():
			var k := i - 2
			tune(_drain[i], {"t": t, "a": _wall / S + Vector3(k * 14, 4 - absi(k) * 3, 0), "b": Forge.place(_foe.x + k * 9, _foe.y - 6 + 12 * absi(k), 4) / S})
			Forge.dial(_drain[i], 0.9 * swell(t, 0.86, 0.90, 1.30, 1.45))
		var dead := smoothstep(0.90, 1.24, t)
		if _card != null: tune(_card, {"dead": dead * 0.86, "dim": lerpf(f.shade(), 1.0, up)})
		for bar: Array in _bars: pose_gauge(bar, land(t, 0.12, 0.36, 0.5) * (1.0 - smoothstep(1.5, 1.78, t)), func(k: int) -> float: return 1.0 - clampf(dead * 7.0 - k, 0.0, 1.0))


	func _guard(_t: float, _up: float, _on: float, _hit: float) -> void:
		pass


## Sanga of the Thunder: dos bobinas de Tesla y una cortina de rayos entre ellas.
class Thunder extends Ward:
	var _coils := []
	var _arcs := []


	func _init(forge: Forge, place: Vector2, foe: Vector2, texture: Texture2D, roll: float, color: Color) -> void:
		super(forge, place, foe, texture, roll, color)
		for i in 2: _coils.append(f.model(["ward tesla"], _build, Transform3D.IDENTITY, null, [_leds]))
		for i in 9: _arcs.append(bolt(Vector3.ZERO, Vector3.UP, 7.0, 3.0, tone.lerp(Color.WHITE, 0.45)))


	func _build(n: Node3D) -> void:
		f.add(f.prism(Forge.ngon(12, 8, PI / 8), 0, 7, 2, true), shell(), Transform3D.IDENTITY, n)
		var up := func(y: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3(0, y, 0) * S)
		f.add(f.tube(5, 4, 44), dark(), up.call(27.0), n)
		for i in 7: f.add(f.ring(6.6 - i * 0.3, 1.5), f.metal(Color(0.85, 0.45, 0.16), 0.25, 0.2, 1.0), up.call(11.0 + i * 5.0), n)
		f.add(f.ring(8.0, 3.2), chrome(), up.call(50.0), n)
		f.add(ball(5.0), f.slot(0), up.call(53.0), n, false)


	func _guard(_t: float, up: float, on: float, hit: float) -> void:
		for i in 2:
			_coils[i].position = spot((i * 2 - 1) * 32, -50, lerpf(-62, 0, up))
			_coils[i].visible = up > 0.02
		var l: Vector3 = _coils[0].position + Vector3(0, 53, 0) * S
		var r: Vector3 = _coils[1].position + Vector3(0, 53, 0) * S
		var ends := [r, _wall, spot(10, -54, 8), l, _wall, spot(-12, -50, 4), r, _wall + Vector3(0, 10, 0) * S, l]
		for i in 9: tune(_arcs[i], {"a": (l if i % 2 == 0 else r) / S, "b": ends[i] / S, "t": now + i * 0.13, "power": (1.0 if i % 3 == 0 else 0.9 * hit + 0.25) * on})


## Kazejin: una turbina en el suelo levanta un ciclon que se traga el ataque.
class Cyclone extends Ward:
	var _fan: Node3D
	var _blades: Node3D
	var _winds := []
	var _whirl: MultiMeshInstance3D


	func _init(forge: Forge, place: Vector2, foe: Vector2, texture: Texture2D, roll: float, color: Color) -> void:
		super(forge, place, foe, texture, roll, color)
		_fan = f.model(["ward fan"], _build, Transform3D.IDENTITY, null, [_leds])
		_blades = f.model(["ward blades"], _build_blades)
		for i in 7: _winds.append(coil(Vector4(12.0 + i, 27.0, 6.0, 50.0), 1.5 + 0.12 * i, 0.9 if i < 3 else 0.5, tone.lerp(Color.WHITE, 0.12 * i)))
		_whirl = cubes(WHIRL, 150, shades(tone), {"shape": Vector3(14.0, 30.0, 60.0), "power": 0.6}, spot(0, -46))


	func _build(n: Node3D) -> void:
		f.add(f.frame(Forge.ngon(30, 24), Forge.ngon(25, 24), 0, 9, 2.0), shell(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(26.2, 24), Forge.ngon(25, 24), 4, 10, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		f.add(f.prism(Forge.ngon(25, 24), -2, 0, 0.1), black(), Transform3D.IDENTITY, n)
		for i in 8: stud(Vector3(cos(i * TAU / 8) * 27.6, 8.6, sin(i * TAU / 8) * 27.6) * S, 1.5, n)


	func _build_blades(n: Node3D) -> void:
		for i in 7: f.add(f.prism(PackedVector2Array([Vector2(4, -2), Vector2(22, -5), Vector2(24, 3), Vector2(5, 3)]), 2, 3.6, 0.4, true), steel(), Transform3D(Basis(Vector3.UP, i * TAU / 7) * Basis(Vector3.RIGHT, 0.35), Vector3.ZERO), n)
		f.add(f.tube(6, 4, 8), chrome(), Transform3D(Basis.IDENTITY, Vector3(0, 5, 0) * S), n)


	func _guard(_t: float, up: float, on: float, hit: float) -> void:
		_fan.position = spot(0, -46, lerpf(-12, 0, up))
		_blades.transform = Transform3D(Basis(Vector3.UP, -now * 26.0), _fan.position + Vector3(0, 4, 0) * S)
		for q: Node3D in [_fan, _blades]: q.visible = up > 0.02
		for i in 7:
			_winds[i].transform = Transform3D(Basis(Vector3.UP, -now * (9.0 + i) + i * TAU / 7).scaled(Vector3.ONE * (1.0 + 0.15 * hit)), spot(0, -46))
			tune(_winds[i], {"power": (0.75 - 0.05 * i + 0.3 * hit) * on})
		tune(_whirl, {"t": now, "on": on})


## Suijin: ocho surtidores levantan una muralla de agua que rompe el ataque.
class Tide extends Ward:
	const WATER := """
shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float t = 0.0;
uniform float up = 1.0;
uniform float hit = 0.0;
float h(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 q) { vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = vec2(UV.x * 9.0, UV.y * 4.0);
	float flow = n(p * vec2(2.2, 0.9) + vec2(0.0, t * 5.0)) * 0.6 + n(p * vec2(5.0, 2.0) + vec2(t, t * 8.0)) * 0.4;
	float top = 0.10 + 0.10 * n(vec2(UV.x * 14.0, t * 3.0)) + (1.0 - up);
	if (UV.y < top) discard;
	float foam = smoothstep(0.10, 0.0, UV.y - top) + smoothstep(0.90, 1.0, UV.y) * 0.8 + smoothstep(0.62, 0.78, flow) * 0.55;
	float d = length((UV - vec2(0.5, 0.45)) * vec2(3.0, 1.2));
	float wave = smoothstep(0.10, 0.0, abs(d - hit * 1.3)) * step(0.01, hit) * (1.0 - hit);
	ALBEDO = mix(mix(vec3(0.01, 0.10, 0.34), vec3(0.08, 0.50, 0.95), flow), vec3(0.85, 0.97, 1.0), clamp(foam + wave, 0.0, 1.0));
	ALPHA = clamp(0.50 + 0.25 * flow + foam * 0.5, 0.0, 0.95) * smoothstep(0.0, 0.04, UV.x) * smoothstep(1.0, 0.96, UV.x);
}
"""
	const ARC := 1.25                  # medio angulo de la muralla
	var _pump: Node3D
	var _sheet: MeshInstance3D
	var _spray: MultiMeshInstance3D


	func _init(forge: Forge, place: Vector2, foe: Vector2, texture: Texture2D, roll: float, color: Color) -> void:
		super(forge, place, foe, texture, roll, color)
		_pump = f.model(["ward pump"], _build, Transform3D.IDENTITY, null, [_leds])
		_sheet = f.add(f._kept(["ward water"], _curve), f.paint(WATER), Transform3D(Basis.IDENTITY, spot(0, -16, 3)), null, false)
		_spray = sparks(150, spot(0, -52, 54), {"loops": true, "until": 99.0, "life": 0.5, "reach": 30.0, "fall": 90.0, "spread": 1.0, "wide": 0.6, "tone": tone.lerp(Color.WHITE, 0.5)})


	## Media caña delante de la carta, algo abierta por arriba.
	func _curve() -> Mesh:
		var tool := Forge._start()
		var many := 28
		for i in many:
			for j in 8:
				for q: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
					var at_ := Vector2((i + q.x) / many, (j + q.y) / 8.0)
					var a := lerpf(-ARC, ARC, at_.x)
					var lean := pow(1.0 - at_.y, 2.0)
					tool.set_uv(at_)
					tool.set_normal(Vector3(sin(a), 0, -cos(a)))
					tool.add_vertex(Vector3(sin(a) * (36 + 7 * lean), 62.0 * (1.0 - at_.y), 16.0 - cos(a) * (38 + 9 * lean)) * S)
		return tool.commit()


	func _build(n: Node3D) -> void:
		for i in 9:
			var a := lerpf(-ARC, ARC, i / 8.0)
			var b := Basis(Vector3.UP, -a)
			f.add(f.box(14, 8, 10, 2.4), shell() if i % 2 == 0 else dark(), Transform3D(b, Vector3(sin(a) * 38, 3, 16 - cos(a) * 40) * S), n)
			f.add(f.box(8, 1.2, 3, 0.4), f.slot(0), Transform3D(b, Vector3(sin(a) * 38, 7.4, 16 - cos(a) * 40) * S), n, false)


	func _guard(t: float, up: float, on: float, _hit: float) -> void:
		_pump.position = spot(0, -16, lerpf(-10, 0, up))
		_pump.visible = up > 0.02
		_sheet.visible = on > 0.02
		tune(_sheet, {"t": now, "up": on, "hit": clampf((t - SHOCK) / 0.45, 0.0, 1.0) if _foe != Vector2.INF else 0.0})
		tune(_spray, {"t": now, "power": 1.0 * on})
