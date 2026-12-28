extends RefCounted
## Armas del fuego de Kaiba: lanzallamas (Pen K30) y meteoro (K32).

const Base := preload("res://scenes/duel/duel_strikes_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Lanzallamas: torreta de dos bombonas que riega al rival con un chorro de fuego.
class Flamer extends Base.Blow:
	const HIT := 0.74
	const ENDS := 1.95
	const BREAKS := 0.16
	const JET := Vector2(0.52, 1.16)
	const FLAMES := 10
	var _base: Node3D
	var _gun: Node3D
	var _flow: Base.Flow
	var _boom: Array
	var _pilot: Base.Flow
	var _halo: MeshInstance3D
	var _flash: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _smoke: MultiMeshInstance3D
	var _lamp: OmniLight3D
	var _leds: ShaderMaterial


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.40, 0.08)))
		_leds = f.lamp_paint(tone, 1.3)
		_base = f.model(["k30 flame base"], _build_base, Transform3D.IDENTITY, null, [_leds])
		_gun = f.model(["k30 flame gun"], _build_gun, Transform3D.IDENTITY, null, [_leds])
		_flow = Base.Flow.new(fireball, 26, tone)
		_pilot = Base.Flow.new(fireball, 3, tone)
		_boom = Base.Flow.new(fireball, FLAMES, tone).balls
		_halo = f.halo(Vector3.ZERO, 70, tone, 0.0)
		_flash = f.halo(_end + Vector3(0, 16, 0) * S, 210, tone, 0.0)
		_spark = sparks(220, _end + Vector3(0, 6, 0) * S, {"until": 0.4, "life": 0.7, "reach": 120.0, "fall": 50.0, "spread": 1.2, "wide": 0.6, "tone": Color(1.0, 0.5, 0.15), "power": 1.6})
		_smoke = smoke(60, _end + Vector3(0, 10, 0) * S, {"tone": Color(0.20, 0.17, 0.16), "ring": 26.0, "until": 0.5, "life": 0.9, "climb": 90.0, "drift": 30.0, "size": 44.0, "power": 0.34})
		_lamp = f.lamp(Vector3.ZERO, tone, 0.0, 2.6)


	func _build_base(n: Node3D) -> void:
		f.add(f.prism(Forge.octagon(30, 36, 11), 0, 6, 2.0, true), dark(), Transform3D.IDENTITY, n)
		f.add(f.tube(20, 17, 9, 36), steel(), Transform3D(Basis.IDENTITY, Vector3(0, 9, 0) * S), n)
		f.add(f.ring(18.6, 0.9, 40), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 13.4, 0) * S), n, false)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]: stud(Vector3(sx * 23, 6, sz * 28) * S, 2.2, n)
			stripes(n, sx * 25.4, 6.3, 0, 4, 30, Basis.IDENTITY)


	## Mira a +Z, con el giro en el origen.
	func _build_gun(n: Node3D) -> void:
		var red := f.metal(Color(0.72, 0.09, 0.05), 0.30, 0.55, 0.65)
		var lying := Basis(Vector3.RIGHT, PI / 2)
		for s: float in [-1.0, 1.0]:   # bombonas
			f.add(f.tube(8.4, 8.4, 34, 26), red, Transform3D(lying, Vector3(s * 9.4, 3, -20) * S), n)
			for z: float in [-37.0, -3.0]: f.add(ball(8.4, 24), red, Transform3D(Basis.from_scale(Vector3(1, 1, 0.7)), Vector3(s * 9.4, 3, z) * S), n)
			for z: float in [-31.0, -9.0]: f.add(f.tube(9.0, 9.0, 2.6, 26), chrome(), Transform3D(lying, Vector3(s * 9.4, 3, z) * S), n)
			f.add(f.tube(2.6, 2.6, 5, 14), steel(), Transform3D(lying, Vector3(s * 9.4, 3, -43.5) * S), n)
			put(n, f.box(1.6, 1.4, 14, 0.3), f.slot(0), s * 9.4, 11.4, -20, Basis.IDENTITY, false)
			var pipe := []
			for k in 13:
				var u := k / 12.0
				pipe.append(Vector3(s * lerpf(9.4, 4.5, u * u), 6 + 9 * sin(u * PI), lerpf(1, 24, u)) * S)
			f.add(Forge.hose(pipe, 1.7, 12), rubber(), Transform3D.IDENTITY, n)
		put(n, f.box(17, 12, 22, 3), shell(), 0, 1, 8)
		f.add(f.tube(6.4, 5.6, 30, 24), steel(), Transform3D(lying, Vector3(0, 2, 32) * S), n)
		for k in 5: f.add(f.tube(7.4, 7.4, 1.8, 24), dark(), Transform3D(lying, Vector3(0, 2, 23 + k * 4.4) * S), n)
		f.add(f.tube(6.0, 10.0, 13, 26), dark(), Transform3D(lying, Vector3(0, 2, 51) * S), n)   # boquilla
		f.add(f.ring(9.8, 1.2, 30), chrome(), Transform3D(lying, Vector3(0, 2, 57.4) * S), n)
		f.add(f.ring(7.0, 1.0, 26), f.slot(0), Transform3D(lying, Vector3(0, 2, 56.4) * S), n, false)
		f.rod(Vector3(0, -7, 28) * S, Vector3(0, -8, 60) * S, 1.4, chrome(), n)   # mechero
		for s: float in [-1.0, 1.0]: put(n, f.box(4, 20, 16, 2), dark(), s * 11.5, -5, 6)


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.66, ENDS) * _alive())
		_opening(t)
		var up := land(t, 0.04, 0.32, 0.4) * (1.0 - smoothstep(1.36, 1.64, t)) * left
		var blow := swell(t, 0.50, 0.58, 1.12, 1.26) * left
		_base.transform = Transform3D(Basis.IDENTITY, spot(0, 0, lerpf(-26, 0, up)))
		_base.visible = up > 0.02
		var pivot := spot(0, 0, lerpf(-30, 26, up)) - Vector3(_way.x, 0, _way.y) * (3.0 + 1.2 * sin(now * 60)) * blow * S
		var sweep := 10.0 * sin((t - JET.x) * 10.0) * blow
		var goal := _end + Vector3(sweep, 7 if _end.y <= 0.0 else 0, 0) * S
		var aim := _aimed(pivot, goal)
		if up < 1.0: aim = _ahead().slerp(aim.orthonormalized(), clampf(up, 0.0, 1.0))
		_gun.transform = Transform3D(aim.scaled_local(Vector3.ONE * 1.08), pivot)
		_gun.visible = up > 0.02
		var mouth := _gun.transform * (Vector3(0, 2, 60) * S)
		_flow.pose(mouth, goal, t, JET, 7.0, 23.0, left)
		_pilot.pose(_gun.transform * (Vector3(0, -8, 60) * S), _gun.transform * (Vector3(0, -6, 74) * S), t, Vector2(0.30, 1.24), 2.4, 3.4, left)
		var alive := _alive()
		for i in FLAMES:
			var age := clampf((t - HIT - 0.04 * i) / 0.74, 0.0, 1.0)
			var a := i * 2.4
			var size := 0.6 if held else 1.0
			_boom[i].visible = age > 0.0 and age < 1.0 and alive > 0.02
			_boom[i].position = _end + Vector3(cos(a) * 32 * (0.4 + age), 6 + 52 * age * (0.6 + 0.12 * (i % 5)), sin(a) * 40 * (0.4 + age)) * S
			_boom[i].scale = Vector3.ONE * (8 + 16 * sqrt(age)) * size * maxf(alive * (1.0 - smoothstep(0.55, 1.0, age)), 0.01)
			(_boom[i].material_override as ShaderMaterial).set_shader_parameter("age", 0.26 + 0.5 * age)
		_halo.position = mouth
		Forge.dial(_halo, 0.40 * blow)
		Forge.dial(_flash, 0.34 * swell(t, HIT - 0.04, HIT + 0.04, 1.14, 1.45) * alive)
		tune(_spark, {"t": t - HIT})
		tune(_smoke, {"t": t - HIT - 0.10})
		_lamp.position = mouth.lerp(goal, 0.6) + Vector3(0, 0.35, 0)
		_lamp.light_energy = 0.26 * blow
		_white.light_energy = 1.0 * up


## Meteoro: su carta lanza una llamarada al cielo y de arriba cae una roca ardiendo sobre el rival.
class Meteor extends Base.Arm:
	const HIT := 0.78
	const ENDS := 2.0
	const BREAKS := 0.0
	const LAVA := "shader_type spatial;\nrender_mode unshaded, shadows_disabled;" + """
uniform float t = 0.0;
uniform float heat = 1.0;
varying vec3 way;
varying float lump;
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float n3(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y), mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z); }
float shape(vec3 w) { return n3(w * 2.3) * 0.6 + n3(w * 4.9 + 3.0) * 0.4; }
void vertex() {
	way = normalize(VERTEX);
	lump = shape(way);
	VERTEX *= 0.70 + 0.55 * lump;
}
void fragment() {
	vec3 w = normalize(way);
	float e = 0.03;
	float base = shape(w);
	vec3 slope = vec3(shape(w + vec3(e, 0, 0)), shape(w + vec3(0, e, 0)), shape(w + vec3(0, 0, e))) - base;
	vec3 n = normalize(w - slope * 7.0);
	float lit = clamp(dot(n, normalize(vec3(-0.4, 0.8, 0.5))), 0.0, 1.0);
	float grain = n3(w * 17.0) * 0.6 + n3(w * 34.0) * 0.4;
	float a = abs(n3(w * 4.2 + 8.0) * 2.0 - 1.0);
	float b = abs(n3(w * 9.0 + 1.0) * 2.0 - 1.0);
	float crack = max(smoothstep(0.20, 0.02, a), 0.75 * smoothstep(0.17, 0.02, b));
	vec3 rock = mix(vec3(0.07, 0.055, 0.05), vec3(0.42, 0.34, 0.29), lit) * (0.55 + 0.7 * grain);
	float pulse = 0.8 + 0.2 * sin(t * 14.0 + base * 30.0);
	vec3 fire = mix(vec3(1.0, 0.16, 0.01), vec3(1.6, 1.0, 0.35), smoothstep(0.4, 1.0, crack)) * crack * pulse;
	float rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	ALBEDO = rock + fire * heat + vec3(1.0, 0.35, 0.05) * pow(rim, 2.5) * 0.9 * heat;
}
"""
	var _rock: MeshInstance3D
	var _tail := []
	var _pillar := []
	var _runes := []
	var _flames := []
	var _crack: MeshInstance3D
	var _bits: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _smoke: MultiMeshInstance3D
	var _fume: MeshInstance3D
	var _wave := []
	var _boom: MeshInstance3D
	var _halo: MeshInstance3D
	var _embers: MultiMeshInstance3D
	var _from: Vector3
	var _shadow: MeshInstance3D


	func _init(forge: Forge, card: Vector2, goal: Vector2, lift := 0.0, shield := false, dress := {}) -> void:
		super(forge, card, goal, lift, shield, dress.get("tone", Color(1.0, 0.38, 0.06)))
		_from = _end + Vector3(200 * facing, 230, -70 * facing) * S
		_rock = f.add(ball(26, 72), f.paint(LAVA, {}), Transform3D.IDENTITY, null, false)
		_tail = _blaze(26)
		for ball_ in _blaze(12): _pillar.append(ball_)
		for q: Array in [[38, 36.4, 40], [29, 28.0, 40], [34, 31.4, 5], [20, 19.0, 10]]:
			_runes.append(f.add(f.frame(Forge.ngon(q[0], q[2]), Forge.ngon(q[1], q[2]), 0.2, 0.9, 0.1), f.ray_paint(tone.lerp(Color.WHITE, 0.2)), Transform3D.IDENTITY, null, false))
		_flames = _blaze(20)
		_crack = _floor(Vector2(230, 230), Base.CRACKS, {"tone": Color(1.0, 0.42, 0.06)})
		_bits = _chunks(f.box(7.5, 6.5, 6.0, 1.6), 120, {"size": 1.25, "spin": 9.0, "deep": Color(0.12, 0.06, 0.04), "bright": Color(0.72, 0.44, 0.28)})
		_spark = sparks(320, _end + Vector3(0, 6, 0) * S, {"until": 0.12, "life": 0.75, "reach": 180.0, "spread": 1.1, "tone": tone, "power": 2.0})
		_smoke = smoke(80, _end + Vector3(0, 6, 0) * S, {"tone": Color(0.24, 0.21, 0.20), "ring": 30.0, "until": 0.5, "life": 1.0, "climb": 90.0, "drift": 50.0, "size": 52.0, "power": 0.36})
		var points := []
		for i in 31: points.append(_from.lerp(_end, i / 30.0))
		_fume = f.add(Forge.hose(points, 9.0, 14), f.paint(PLUME, {"tone": Color(0.34, 0.30, 0.29), "seed": 3.0, "power": 0.0}), Transform3D.IDENTITY, null, false)
		for i in 2: _wave.append(f.add(f.ring(30, [2.0, 1.2][i]), f.ray_paint(Color(1.0, 0.72, 0.36)), Transform3D.IDENTITY, null, false))
		_boom = f.halo(_end + Vector3(0, 16, 0) * S, 270, tone, 0.0)
		_halo = f.halo(Vector3.ZERO, 150, tone, 0.0)
		_embers = cubes(RISE, 70, shades(tone, 0.5), {"shape": Vector3(24, 34, 130), "on": 0.0}, spot(0, 0, 2))
		_shadow = f.add(f.prism(Forge.ngon(40, 32), 0, 0.5, 0.1, true), f.paint("shader_type spatial;\nrender_mode unshaded, depth_draw_never, shadows_disabled;\nuniform float power = 0.0;\nvoid fragment() { ALBEDO = vec3(0.0); ALPHA = power; }"), Transform3D(Basis.IDENTITY, Forge.place(goal.x, goal.y, 1.2)), null, false)


	func take(art: Texture2D, roll: float) -> void:
		_slice(art, roll, [[0.25, 2.0], [1.25, -4.0], [2.25, 3.0]])


	func pose(t: float) -> void:
		var left := _left()
		power(swell(t, 0.0, 0.2, 1.7, ENDS) * _alive())
		_opening(t)
		# La llamada: runas en su carta y una columna de fuego que se va al cielo.
		var call_ := swell(t, 0.05, 0.22, 0.60, 0.86) * left
		for i in _runes.size():
			_runes[i].transform = Transform3D(Basis(Vector3.UP, now * [1.0, -1.3, 1.6, -2.0][i]).scaled(Vector3(1, 1, 1) * lerpf(0.5, 1.0, call_)), spot(0, 0, 2.4 + i * 0.4))
			Forge.dial(_runes[i], 1.3 * call_)
		for i in _pillar.size():
			var u := clampf((t - 0.14 - 0.018 * i) / 0.40, 0.0, 1.0)
			var a := i * 2.4 + 5.0 * u
			_pillar[i].visible = u > 0.0 and u < 1.0 and left > 0.02
			_pillar[i].position = spot(cos(a) * 11 * (1.0 - 0.5 * u), sin(a) * 11 * (1.0 - 0.5 * u), 6 + 215 * pow(u, 1.5))
			_pillar[i].scale = Vector3.ONE * (13.0 + 5.0 * sin(u * PI)) * maxf(1.0 - smoothstep(0.75, 1.0, u), 0.01)
			(_pillar[i].material_override as ShaderMaterial).set_shader_parameter("age", 0.18 + 0.4 * u)
		tune(_embers, {"t": now, "on": call_})
		# La roca cae de lado, cada vez mas rapida.
		var u := pow(clampf((t - 0.46) / (HIT - 0.46), 0.0, 1.0), 1.5)
		var goal := _end + Vector3(0, 10, 0) * S
		var here := _from.lerp(goal, u)
		var way := (goal - _from).normalized()
		var on := t > 0.46 and t < HIT + 0.03 and left > 0.02
		_rock.visible = on
		_rock.transform = Transform3D(Basis(Vector3(0.4, 0.3, 0.8).normalized(), now * 5.0).scaled_local(Vector3.ONE * 1.45), here)
		tune(_rock, {"t": now})
		for i in _tail.size():
			var k := i / float(_tail.size())
			var side := Vector3(sin(i * 2.4 + now * 9.0), cos(i * 1.7), sin(i * 3.7)) * (15.0 - 7.0 * k)
			_tail[i].visible = on or (t >= HIT and t < HIT + 0.10 and i > 8)
			_tail[i].position = here - way * (30 + 120 * k * smoothstep(0.0, 0.35, u)) * S + side * S
			_tail[i].scale = Vector3.ONE * lerpf(27.0, 7.0, k)
			(_tail[i].material_override as ShaderMaterial).set_shader_parameter("age", 0.24 + 0.40 * k + 0.04 * sin(now * 20.0 + i))
		_halo.position = here
		Forge.dial(_halo, 0.34 if on else 0.0)
		tune(_fume, {"head": u, "age": clampf((t - HIT) / 0.6, 0.0, 1.0), "power": 0.5 * left if t > 0.48 else 0.0})
		tune(_shadow, {"power": 0.45 * swell(t, 0.48, HIT - 0.04, HIT, HIT + 0.05) * (1.0 if _end.y <= 0.0 else 0.0) * left})
		var age := t - HIT if struck else -1.0
		_pose_blaze(_flames, _end, t - HIT, 46.0, 92.0, 24.0 if not held else 11.0, 0.018, 0.75)
		_crack.visible = t > HIT and t < HIT + 1.1 and _end.y <= 0.0 and _alive() > 0.02
		tune(_crack, {"age": clampf((t - HIT) / 1.1, 0.0, 1.0), "open": smoothstep(HIT, HIT + 0.14, t)})
		Forge.dial(_boom, 0.48 * swell(t, HIT - 0.02, HIT + 0.02, 0.94, 1.36) * _alive())
		tune(_bits, {"t": t - HIT})
		tune(_spark, {"t": t - HIT})
		tune(_smoke, {"t": t - HIT - 0.12})
		for i in 2: _ripple(_wave[i], (t - HIT - 0.07 * i) / 0.42, 0.5, 2.9 - 0.7 * i, 1.7)
		if not _parts.is_empty(): _scatter(age - BREAKS if struck else -1.0, 58.0, 56.0)
		_shine.light_energy = 0.42 * swell(t, HIT - 0.02, HIT + 0.02, 1.1, 1.55) * _alive()
		_white.light_energy = 0.9 * swell(t, 0.1, 0.3, 1.4, 1.7)
