extends RefCounted
## Cartas de Kaiba que barren la mesa (Pen de Kaiba, K31): el tornado de Heavy Storm, el plumero de acero de
## Harpie's Feather Duster y la turbina de Giant Trunade. Final Destiny sigue con el puente
## (duel_machines_break_kaiba.gd). Las monta duel_spell_exclusive_kaiba.gd.

const Kit := preload("res://scenes/duel/duel_magic_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


class Storm extends Kit:
	const FREE := 2.0
	const ENDS := 2.9
	const CUES := [[0.05, "card_move"], [0.42, "attack"], [0.60, "card_move"], [1.12, "attack"], [1.68, "card_normal_brake"]]
	const LIFE := 0.80                 # lo que da vueltas cada carta
	const MELTS := 0.56                # y cuando se deshace
	const FUNNEL := Kit.GLASSY + Kit.NOISE3 + """
uniform float t = 0.0;
uniform float on = 1.0;
uniform float fat = 1.0;
uniform float tall = 200.0;
uniform float turn = 7.0;
uniform float seed = 0.0;
uniform vec3 deep : source_color = vec3(0.05, 0.07, 0.12);
uniform vec3 pale : source_color = vec3(0.62, 0.76, 0.95);
void vertex() {
	float a = UV.x * 6.28318; float y = UV.y;
	float r = (9.0 + 104.0 * pow(y, 1.6)) * fat * (1.0 + 0.07 * sin(a * 3.0 + t * 8.0 + y * 9.0)) * smoothstep(0.0, 1.0, on);
	vec2 axis = vec2(sin(t * 3.1 + y * 3.4), cos(t * 2.3 + y * 2.7)) * 20.0 * y * (1.0 - 0.4 * y) + vec2(0.0, -70.0 * y);
	VERTEX = vec3(cos(a) * r + axis.x, y * tall * mix(0.5, 1.0, on), sin(a) * r + axis.y) * 0.01;
	NORMAL = normalize(vec3(cos(a), -0.35, sin(a)));
}
void fragment() {
	float a = UV.x * 6.28318 + t * turn + UV.y * 6.0; float y = UV.y;
	vec2 q = vec2(cos(a), sin(a));
	float n = n3(vec3(q * 1.5, y * 11.0 - t * 1.5 + seed)) * 0.5 + n3(vec3(q * 3.6, y * 30.0 + seed)) * 0.32 + n3(vec3(q * 9.0, y * 60.0 - seed)) * 0.18;
	float rim = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	float band = smoothstep(0.36, 0.66, n);
	float body = (0.30 + 0.70 * band) * (0.55 + 0.45 * rim) * smoothstep(0.0, 0.06, y) * smoothstep(1.0, 0.70, y) * on;
	vec3 c = mix(deep, pale, smoothstep(0.42, 0.74, n) * (0.55 + 0.45 * rim));
	c += vec3(0.35, 0.6, 1.0) * smoothstep(0.35, 0.0, y) * 0.35 * n;
	ALBEDO = c * body; ALPHA = body * 0.92;
}
"""
	var _skins := []
	var _dust: MultiMeshInstance3D
	var _roof: MultiMeshInstance3D
	var _junk: MultiMeshInstance3D
	var _bolts := []
	var _loose := []
	var _hub: Node3D
	var _flash: OmniLight3D
	var _halo: MeshInstance3D
	var _scars := []
	var _sparks := []
	var _source: Array


	## `cards`: [{texture, back, at, roll, tomb}]
	func _init(forge: Forge, _color: Color, cards: Array, from: Vector2) -> void:
		super(forge, Vector2(525, 300), Color(0.45, 0.72, 1.0))
		_source = frame_light(from, tone)
		for info: Dictionary in cards:
			var mine: bool = info["at"].y > 300.0
			var hour := (0.40 if mine else 1.08) + 0.0009 * absf(info["at"].x - (555.0 if mine else 480.0))
			var card := flying(info["texture"], info["back"])
			_loose.append({"card": card, "at": info["at"], "hour": hour, "roll": float(info["roll"]), "bits": shred(info["texture"], info["at"], info["roll"], info["tomb"], {"melt": 0.20, "trip": 0.55, "arch": 20.0})})
			if _bolts.size() < 6:
				_bolts.append(bolt(Vector3.ZERO, Vector3.UP, 13.0, 4.6, Color(0.62, 0.80, 1.0)))
				_scars.append(f.halo(Forge.place(info["at"].x, info["at"].y, 5), 120, tone, 0.0))
		_hub = f.hub()
		for i in 3:
			var item := skin(48, 44, FUNNEL, {"fat": [1.0, 0.72, 0.44][i], "turn": [6.0, 9.0, 13.0][i], "seed": i * 7.0, "tall": 235.0, "pale": [Color(0.50, 0.64, 0.84), Color(0.66, 0.80, 0.98), Color(0.85, 0.94, 1.0)][i]})
			item.reparent(_hub, false)
			_skins.append(item)
		_dust = smoke(80, Vector3.ZERO, {"tone": Color(0.62, 0.70, 0.82), "loops": true, "until": 99.0, "ring": 18.0, "life": 0.55, "climb": 18.0, "drift": 74.0, "size": 44.0, "power": 0.0}, _hub)
		_roof = smoke(90, Vector3(0, 205, -70) * S, {"tone": Color(0.34, 0.41, 0.54), "loops": true, "until": 99.0, "ring": 84.0, "life": 0.9, "climb": 14.0, "drift": 60.0, "size": 86.0, "power": 0.0}, _hub)
		_junk = cubes(WHIRL, 170, [Color(0.35, 0.42, 0.52), Color(0.7, 0.78, 0.9), Color(0.2, 0.5, 0.9)], {"shape": Vector3(14.0, 96.0, 186.0), "power": 0.7, "on": 0.0}, Vector3.ZERO, [], _hub)
		for i in 3: _sparks.append(bolt(Vector3.ZERO, Vector3.UP, 7.0, 2.6, Color(0.62, 0.80, 1.0)))
		_halo = f.halo(Vector3.ZERO, 260, tone, 0.0)
		_flash = f.lamp(Vector3.ZERO, Color(0.7, 0.85, 1.0), 0.0, 3.4)
		key()


	func _where(t: float) -> Vector2:
		var u := smoothstep(0.28, 1.44, t)
		return Vector2(525 + 64 * sin(u * 5.6 + 0.5), lerpf(474, 150, u))


	## Una carta que lleva `age` segundos en el aire: da vueltas por fuera del embudo mientras sube.
	func _aloft(i: int, age: float) -> Transform3D:
		var one: Dictionary = _loose[i]
		var home: Vector2 = one["at"]
		var p := _where(float(one["hour"]) + age)
		var u := clampf(age / LIFE, 0.0, 1.0)
		var a := 2.2 + i * 1.9 + age * 7.5
		var r := lerpf(30, 92, pow(u, 1.3))
		var orbit := Forge.place(p.x, p.y) + Vector3(cos(a) * r, 14 + 158 * u, sin(a) * r - 62 * u) * S
		var pull := smoothstep(0.0, 0.32, age)
		var turn := Basis(Vector3(sin(i * 2.0), 0.5, cos(i * 1.3)).normalized(), pull * (1.0 + age * 5.0)) * Basis(Vector3.UP, -float(one["roll"]))
		return Transform3D(turn, Forge.place(home.x, home.y, 0.4 + 40 * pull).lerp(orbit, pull))


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.25, 1.95, 2.4))
		dial_frame(_source, swell(t, 0.0, 0.1, 0.4, 0.7))
		var on := swell(t, 0.10, 0.50, 1.75, 2.15)
		var p := _where(t)
		_hub.position = Forge.place(p.x, p.y, 0.5)
		for s: MeshInstance3D in _skins: tune(s, {"t": now, "on": on})
		tune(_dust, {"t": now, "power": 0.55 * on})
		tune(_roof, {"t": now, "power": 0.62 * on})
		tune(_junk, {"t": now, "on": on})
		var beat := 0.0
		for i in _loose.size():
			var one: Dictionary = _loose[i]
			var age := t - float(one["hour"])
			var c: Node3D = one["card"]
			c.transform = _aloft(i, maxf(age, 0.0))
			var gone := smoothstep(MELTS, MELTS + 0.22, age)
			for m: MeshInstance3D in c.get_children(): tune(m, {"still": 1.0, "dim": lerpf(f.shade(), 0.95, smoothstep(0.0, 0.2, age)), "edge": tone, "gone": gone})
			c.visible = gone < 1.0
			melt(one["bits"], age - MELTS, _aloft(i, MELTS + 0.06))
			if i >= _bolts.size(): continue
			# De la nube a la carta que toca.
			var hour: float = one["hour"]
			var go := swell(t, hour, hour + 0.02, hour + 0.12, hour + 0.24)
			beat = maxf(beat, go)
			tune(_bolts[i], {"a": _hub.position / S + Vector3(58 * sin(i * 2.1), 190, -50), "b": Forge.place(one["at"].x, one["at"].y, 1) / S, "t": now, "power": 2.0 * go})
			Forge.dial(_scars[i], 0.9 * go)
		for i in 3:
			var a := now * 6.0 + i * 2.1
			tune(_sparks[i], {"a": _hub.position / S + Vector3(cos(a) * 12, 34 + 24 * i, sin(a) * 12), "b": _hub.position / S + Vector3(cos(a + 1.6) * 44, 116 + 18 * i, sin(a + 1.6) * 34), "t": now, "power": 0.9 * on * (0.4 + 0.6 * absf(sin(now * 17.0 + i * 2.0)))})
		_halo.position = _hub.position + Vector3(0, 60, 0) * S
		Forge.dial(_halo, 0.16 * on + 0.22 * beat)
		_flash.position = _hub.position + Vector3(0, 70, 40) * S
		_flash.light_energy = 0.16 * on + 0.35 * beat
		_key.light_energy = 0.20 * on


## Plumero de acero: abanico de plumas que corre por un rail delante de la fila rival y se lleva las cartas.
class Duster extends Kit:
	const FREE := 1.45
	const ENDS := 2.1
	const CUES := [[0.05, "equip"], [0.36, "card_move"], [0.62, "card_normal_brake"], [0.92, "card_move"]]
	const MANY := 9
	const GUST := Kit.GLASSY + """
uniform vec3 tone : source_color;
uniform float power = 0.0;
void fragment() { float edge = pow(UV.x, 2.2); float line = 0.5 + 0.5 * sin(UV.y * 70.0 + sin(UV.x * 9.0) * 2.0); float side = smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.88, UV.y);
	ALBEDO = mix(tone, vec3(1.0), 0.35 * edge) * edge * (0.25 + 0.75 * line * line) * side * power; ALPHA = 0.0; }
"""
	var _fan := []
	var _grip: Node3D
	var _rail: Node3D
	var _leds: ShaderMaterial
	var _edge: ShaderMaterial
	var _loose := []
	var _bits := []
	var _down := []
	var _wind: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _glow: OmniLight3D
	var _halo: MeshInstance3D
	var _source: Array


	## `cards`: [{texture, at, roll, tomb}], vistas desde el lado de quien la usa: barre la fila de enfrente.
	func _init(forge: Forge, _color: Color, cards: Array, from: Vector2) -> void:
		super(forge, Vector2(525, 200), Color(1.0, 0.42, 0.86))
		_source = frame_light(from, tone)
		_leds = f.lamp_paint(tone, 0.75)
		_edge = f.lamp_paint(tone, 0.8)
		for info: Dictionary in cards:
			_loose.append([lie(info["texture"], info["at"], info["roll"]), info["at"]])
			_bits.append(shred(info["texture"], info["at"], info["roll"], info["tomb"], {"melt": 0.20, "trip": 0.62, "arch": 40.0}))
		_rail = f.model(["duster rail"], _build_rail, Transform3D(Basis.IDENTITY, spot(0, 0)), null, [_leds])
		_grip = f.model(["duster grip"], _build_grip, Transform3D.IDENTITY, null, [_leds])
		for i in MANY: _fan.append(f.model(["duster feather", i % 2], _build_feather.bind(i % 2 == 0), Transform3D.IDENTITY, null, [_edge]))
		for i in 13: _down.append(f.model(["duster down"], _build_down, Transform3D.IDENTITY, null, [_edge]))
		var gust: Mesh = f._kept(["duster gust"], func() -> Mesh:
			var tool := Forge._start()
			for i in 25:
				for k in 2:
					var a := lerpf(-0.95, 0.95, i / 24.0)
					tool.set_uv(Vector2(k, i / 24.0))
					tool.set_normal(Vector3.UP)
					tool.add_vertex(Vector3(sin(a) * 104 - (0 if k == 1 else 190), 10, -cos(a) * 104) * S)
			for i in 24:
				for j: int in [0, 1, 3, 0, 3, 2]: tool.add_index(i * 2 + j)
			return tool.commit())
		_wind = f.add(gust, f.paint(GUST, {"tone": tone}), Transform3D.IDENTITY, null, false)
		_spark = sparks(150, Vector3.ZERO, {"loops": true, "until": 1.15, "life": 0.45, "reach": 80.0, "spread": 0.8, "way": Vector3(1, 0.7, 0), "tone": tone, "power": 1.4})
		_glow = f.lamp(Vector3.ZERO, tone, 0.0, 2.2)
		_halo = f.halo(Vector3.ZERO, 190, tone, 0.0)
		key(0, 60, 200)


	func _build_rail(n: Node3D) -> void:
		put(n, f.box(430, 5, 11, 2), shell(), 0, 2.4, 0)
		put(n, f.box(424, 1.4, 2.2, 0.3), f.slot(0), 0, 5.2, 0, Basis.IDENTITY, false)
		for i in 19: put(n, f.box(5, 2.2, 12, 0.5), dark(), -207 + i * 23, 4.0, 0)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(20, 13, 24, 5), steel(), s * 214, 5, 0)
			stud(Vector3(s * 214, 11, 0) * S, 3.2, n)


	func _build_grip(n: Node3D) -> void:
		put(n, f.box(34, 12, 24, 5), steel(), 0, 9, 4)
		put(n, f.box(22, 7, 14, 3), shell(), 0, 17, 5)
		f.add(f.prism(Forge.ngon(13.5, 10), 0, 7, 2.4, true), shell(), Transform3D(Basis.IDENTITY, Vector3(0, 19, -2) * S), n)
		f.add(f.ring(10.4, 1.0, 28), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 26.6, -2) * S), n, false)
		f.add(ball(5.4, 20), chrome(), Transform3D(Basis.IDENTITY, Vector3(0, 27, -2) * S), n)
		for s: float in [-1.0, 1.0]: put(n, f.box(3, 5, 15, 0.8), f.slot(0), s * 17.4, 10, 4, Basis.IDENTITY, false)


	## Pluma: apunta a -Z, dos mitades en V con el raquis de luz y barbas partidas.
	func _build_feather(n: Node3D, even: bool) -> void:
		var hull := plate(Color(0.80, 0.76, 0.86) if even else Color(0.42, 0.24, 0.50), 0.34)
		for s: float in [-1.0, 1.0]:
			var half := PackedVector2Array([Vector2(0, -14), Vector2(s * 2.6, -18), Vector2(s * 9.6, -34), Vector2(s * 14.5, -58), Vector2(s * 15.0, -76), Vector2(s * 10.4, -73), Vector2(s * 13.0, -88), Vector2(s * 8.0, -85), Vector2(s * 8.6, -97), Vector2(0, -110)])
			if s < 0: half.reverse()
			f.add(f.prism(half, -0.7, 0.7, 0.5, true), hull, Transform3D(Basis(Vector3.BACK, s * 0.34), Vector3.ZERO), n)
			for k in 7:
				var z := -28.0 - k * 9.6
				f.rod(Vector3(s * 0.8, 1.0, z) * S, Vector3(s * [8.0, 11.0, 12.6, 13.0, 12.0, 9.6, 6.6][k], 1.2 + 0.34 * [8.0, 11.0, 12.6, 13.0, 12.0, 9.6, 6.6][k], z - 9.0) * S, 0.42, dark(), n)
		f.rod(Vector3(0, 1.0, 0) * S, Vector3(0, 1.0, -101) * S, 0.62, f.slot(0), n)
		f.rod(Vector3(0, 0.6, 4) * S, Vector3(0, 0.6, -20) * S, 2.0, chrome(), n)


	func _build_down(n: Node3D) -> void:
		for s: float in [-1.0, 1.0]:
			var half := PackedVector2Array([Vector2(0, 7), Vector2(s * 2.4, 3), Vector2(s * 2.8, -4), Vector2(0, -10)])
			if s < 0: half.reverse()
			f.add(f.prism(half, -0.2, 0.3, 0.1, true), plate(Color(0.85, 0.72, 0.92), 0.3), Transform3D(Basis(Vector3.BACK, s * 0.4), Vector3.ZERO), n)
		f.rod(Vector3(0, 0.4, 9) * S, Vector3(0, 0.4, -9) * S, 0.4, f.slot(0), n)


	func _x(t: float) -> float: return lerpf(-196, 200, smoothstep(0.34, 1.24, t))


	func pose(t: float) -> void:
		var up := land(t, 0.0, 0.24, 0.5) * (1.0 - smoothstep(1.4, 1.7, t))
		power(swell(t, 0.0, 0.2, 1.45, 1.75))
		_rail.position = spot(0, 0, lerpf(-14, 0, up))
		_rail.visible = up > 0.01
		var x := _x(t)
		var hub := spot(x, 0, lerpf(-34, 0, up))
		_grip.position = hub
		_grip.visible = up > 0.01
		var open := smoothstep(0.12, 0.42, t) * (1.0 - smoothstep(1.30, 1.55, t))
		var lean := 0.42 * swell(t, 0.36, 0.55, 1.1, 1.3)
		for i in MANY:
			var a := (i / float(MANY - 1) - 0.5) * 2.0 * lerpf(0.04, 1.02, open) + lean * 0.35 + 0.05 * sin(now * 16.0 + i)
			_fan[i].transform = Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, 0.26 - 0.10 * open) * Basis(Vector3.BACK, 0.22), hub + Vector3(0, 23.0 + 0.7 * absf(i - 4), -2) * S)
			_fan[i].visible = up > 0.05
		dial_frame(_source, swell(t, 0.0, 0.1, 0.4, 0.7))
		for i in _loose.size():
			var place: Vector2 = _loose[i][1]
			var hour := 0.36 + 0.86 * inverse_lerp(-196, 200, clampf(place.x - at.x, -196, 200))
			var age := t - hour
			_loose[i][0].visible = age < 0.0
			tune(_loose[i][0], {"dim": f.shade()})
			tune(_bits[i], {"t": age})
		_wind.position = spot(x, 0)
		tune(_wind, {"power": 0.62 * swell(t, 0.40, 0.6, 1.1, 1.3)})
		for i in _down.size():
			var born := 0.42 + i * 0.055
			var u := clampf((t - born) / 1.0, 0.0, 1.0)
			var from := spot(_x(born) + 10, -50.0 - 40.0 * sin(i * 2.4), 26)
			_down[i].visible = u > 0.0 and u < 1.0
			_down[i].position = from + Vector3(34 * u + 16 * sin(u * 7.0 + i), 46 * sin(u * 2.6), 26 * sin(i * 1.7) * u) * S
			_down[i].basis = (Basis(Vector3.UP, i * 1.3 + u * 3.0) * Basis(Vector3.RIGHT, 0.6 * sin(u * 8.0 + i))).scaled(Vector3.ONE * 1.25 * (1.0 - smoothstep(0.8, 1.0, u)))
		_spark.position = spot(x + 30, -60, 10)
		tune(_spark, {"t": t - 0.40})
		_halo.position = spot(x, -46, 30)
		Forge.dial(_halo, 0.07 * open)
		_glow.position = spot(x, -50, 50)
		_glow.light_energy = 0.10 * open
		_key.light_energy = 0.62 * up


## Turbina en el centro: su corriente levanta magias y trampas, y las devuelve a la mano de cada quien.
class Trunade extends Kit:
	const FREE := 1.50
	const ENDS := 2.0
	const CUES := [[0.05, "equip"], [0.34, "card_move"], [0.70, "card_move"], [1.10, "card_move"]]
	const RIBBON := Kit.GLASSY + Kit.NOISE3 + """
uniform float t = 0.0;
uniform float on = 1.0;
uniform vec3 tone : source_color;
void vertex() { float a = UV.x * 6.28318; float y = UV.y; float r = mix(58.0, 104.0, pow(y, 1.5)) * (0.4 + 0.6 * on); VERTEX = vec3(cos(a) * r, 16.0 + y * 150.0, sin(a) * r) * 0.01; NORMAL = vec3(cos(a), 0.0, sin(a)); }
void fragment() {
	float a = UV.x * 6.28318 + t * 5.0 - UV.y * 3.4; vec2 q = vec2(cos(a), sin(a));
	float n = n3(vec3(q * 1.4, UV.y * 16.0 - t * 3.0)) * 0.6 + n3(vec3(q * 5.0, UV.y * 40.0 - t * 7.0)) * 0.4;
	float line = smoothstep(0.60, 0.80, n); float rim = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = mix(tone, vec3(1.0), line * 0.5) * (line * 0.75 + 0.10 * n) * (0.25 + 0.75 * rim) * smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.45, UV.y) * on; ALPHA = 0.0; }
"""
	var _shell: Node3D
	var _rotor: Node3D
	var _leds: ShaderMaterial
	var _heat: ShaderMaterial
	var _air: MeshInstance3D
	var _spirals := []
	var _motes: MultiMeshInstance3D
	var _loose := []
	var _tails := []
	var _glow: OmniLight3D
	var _halo: MeshInstance3D
	var _dust: MultiMeshInstance3D
	var _source: Array


	## `cards`: [{texture, back, at, roll, tomb}]; `tomb` es la mano a la que vuelve cada una.
	func _init(forge: Forge, _color: Color, cards: Array, from: Vector2) -> void:
		super(forge, Vector2(525, 300), Color(0.25, 0.85, 1.0))
		_source = frame_light(from, tone)
		_leds = f.lamp_paint(tone, 1.6)
		_heat = f.lamp_paint(tone.lerp(Color.WHITE, 0.3), 1.2)
		_shell = f.model(["trunade shell"], _build_shell, Transform3D(Basis.IDENTITY, spot()), null, [_leds, _heat])
		_rotor = f.model(["trunade rotor"], _build_rotor, Transform3D(Basis.IDENTITY, spot()), null, [_leds])
		_air = skin(64, 30, RIBBON, {"tone": tone})
		_air.position = spot()
		for i in 3: _spirals.append(coil(Vector4(70.0, 104.0, 24.0, 168.0), 0.9 + 0.16 * i, 0.8, tone.lerp(Color.WHITE, 0.5), null, 1.0, 90))
		_motes = cubes(RISE, 160, shades(tone), {"shape": Vector3(56, 56, 150), "power": 0.9}, spot(0, 0, 14))
		_dust = smoke(60, spot(0, 0, 2), {"tone": Color(0.45, 0.60, 0.72), "loops": true, "until": 1.2, "ring": 84.0, "life": 0.6, "climb": 8.0, "drift": 60.0, "size": 34.0, "power": 0.22})
		var count := [0, 0]
		for info: Dictionary in cards:
			var c := flying(info["texture"], info["back"])
			var side := 0 if info["tomb"].y > 300.0 else 1
			var goal: Vector2 = info["tomb"] + Vector2((count[side] - 2) * (62 if side == 0 else 48), 0)
			_loose.append([c, info["at"], 0.0 if side == 0 else PI, goal, _loose.size(), float(info["roll"])])
			count[side] += 1
			var pts := []
			for j in 40: pts.append(_way(_loose[-1], j / 39.0))
			_tails.append(trail(pts, 2.2, tone.lerp(Color.WHITE, 0.3), 0.55))
		_glow = f.lamp(spot(0, 0, 60), tone, 0.0, 3.2)
		_halo = f.halo(spot(0, 0, 20), 260, tone, 0.0)
		key(0, 90, 200)


	func _build_shell(n: Node3D) -> void:
		f.add(f.prism(Forge.ngon(66, 24), 0.4, 2.0, 0.2, true), black(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(78, 24), Forge.ngon(66, 24), 0, 20, 5.0), shell(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(66.4, 24), Forge.ngon(62.5, 24), 1, 14, 1.2), dark(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(72.6, 24), Forge.ngon(70.4, 24), 19.6, 20.9, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		f.add(f.frame(Forge.ngon(64, 24), Forge.ngon(58, 24), 2.0, 2.6, 0.1), f.slot(1), Transform3D.IDENTITY, n, false)
		for i in 8:
			var a := i * PI / 4 + PI / 8
			var b := Basis(Vector3.UP, -a)
			put(n, f.box(16, 24, 22, 5), steel(), cos(a) * 80, 11, sin(a) * 80, b)
			put(n, f.box(9, 3, 12, 1), dark(), cos(a) * 79, 24, sin(a) * 79, b)
			put(n, f.box(1.6, 8, 12, 0.4), f.slot(0), cos(a) * 88.4, 12, sin(a) * 88.4, b, false)
			for s: float in [-1.0, 1.0]: stud(Vector3(cos(a + s * 0.2) * 73, 19, sin(a + s * 0.2) * 73) * S, 1.9, n)


	func _build_rotor(n: Node3D) -> void:
		for i in 18:
			var a := i * TAU / 18
			f.add(f.prism(PackedVector2Array([Vector2(12, -4.6), Vector2(36, -7.4), Vector2(61, -8.8), Vector2(61, 7.0), Vector2(36, 5.0), Vector2(12, 3.4)]), -0.8, 0.8, 0.6, true), chrome() if i % 2 == 0 else plate(Color(0.50, 0.60, 0.72), 0.25), Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, 0.62), Vector3(0, 9, 0) * S), n)
		f.add(f.tube(15, 13, 10, 24), dark(), Transform3D(Basis.IDENTITY, Vector3(0, 9, 0) * S), n)
		f.add(f.tube(13, 1.5, 15, 24), shell(), Transform3D(Basis.IDENTITY, Vector3(0, 21, 0) * S), n)
		f.add(f.ring(13.4, 0.9, 32), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 14, 0) * S), n, false)


	## Camino de la carta: sube en espiral (0-0.6) y sale hacia su mano (0.6-1).
	func _way(one: Array, u: float) -> Vector3:
		var home: Vector2 = one[1]
		var k: int = one[4]
		var a := atan2(home.y - at.y, home.x - at.x)
		var r := home.distance_to(at)
		var out := (PI / 2 if one[2] == 0.0 else -PI / 2) + (1 - k % 3) * (0.5 if one[2] == 0.0 else -0.5) - a
		var turn := fposmod(out, TAU)
		if turn < 2.4: turn += TAU
		var spin := func(v: float) -> Vector3:
			var b := a + v * turn
			var q := lerpf(r, 88 + 5 * (k % 3), smoothstep(0.0, 0.7, v))
			return spot(cos(b) * q, sin(b) * q, 2 + (92 + 18 * (k % 3)) * smoothstep(0.0, 0.9, v))
		if u < 0.62: return spin.call(u / 0.62)
		var v := (u - 0.62) / 0.38
		var goal: Vector2 = one[3]
		return (spin.call(1.0) as Vector3).lerp(Forge.place(goal.x, goal.y, 30), smoothstep(0.0, 1.0, v))


	func pose(t: float) -> void:
		var up := land(t, 0.0, 0.26, 0.5) * (1.0 - smoothstep(1.55, 1.85, t))
		power(swell(t, 0.0, 0.2, 1.6, 1.9))
		var on := swell(t, 0.22, 0.5, 1.3, 1.65)
		dial_frame(_source, swell(t, 0.0, 0.1, 0.4, 0.7))
		for q: Node3D in [_shell, _rotor]:
			q.position = spot(0, 0, lerpf(-30, 0, up))
			q.visible = up > 0.01
		_rotor.rotation.y = -t * t * 9.0
		tune(_air, {"t": now, "on": on})
		tune(_motes, {"t": now, "on": on})
		tune(_dust, {"t": t - 0.2})
		for i in 3:
			_spirals[i].transform = Transform3D(Basis(Vector3.UP, -now * 6.0 + i * TAU / 3), spot())
			tune(_spirals[i], {"power": 0.7 * on})
		for i in _loose.size():
			var one: Array = _loose[i]
			var c: Node3D = one[0]
			var u := clampf((t - 0.34 - 0.03 * i) / 1.12, 0.0, 1.0)
			c.position = _way(one, u) + Vector3(0, 0.4, 0) * S
			var fly := smoothstep(0.0, 0.25, u)
			c.basis = Basis(Vector3(cos(i * 1.7), 0.3, sin(i * 1.7)).normalized(), fly * (0.35 + 5.0 * u)) * Basis(Vector3.UP, -float(one[5]) + 4.0 * u)
			bright(c, 1.0, lerpf(f.shade(), 0.98, fly))
			c.visible = u < 1.0
			tune(_tails[i], {"head": u, "power": 0.75 * swell(u, 0.05, 0.2, 0.9, 1.0)})
		_leds.set_shader_parameter("power", 0.6 + 0.6 * on)
		_heat.set_shader_parameter("power", 0.2 + 0.7 * on)
		Forge.dial(_halo, 0.07 * on)
		_glow.light_energy = 0.12 * on
		_key.light_energy = 0.60 * up
