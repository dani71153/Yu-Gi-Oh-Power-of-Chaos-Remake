extends RefCounted
## Magias continuas de Kaiba (Pen de Kaiba, K31): la barrera de peaje de Toll y el organo de Chorus of Sanctuary.
## Las otras siguen con la torre (duel_machines_rule_kaiba.gd). Las monta duel_spell_exclusive_kaiba.gd.

const Kit := preload("res://scenes/duel/duel_magic_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Digital := preload("res://scenes/duel/duel_digital.gd")
const S := Forge.S


## Dos casetas a los lados y una barrera entre los campos: para pasar, 500.
class Toll extends Kit:
	const FREE := 1.10
	const ENDS := 1.9
	const CUES := [[0.05, "equip"], [0.36, "card_attacked_brake"], [0.66, "cursor"], [0.92, "cursor"], [1.04, "card_open"]]
	const STOP := Color(1.0, 0.16, 0.10)
	const COIN := Color(1.0, 0.76, 0.20)
	const SEGS := {"0": "abcdef", "5": "afgcd"}
	var _booths := []
	var _arms := []
	var _leds: ShaderMaterial
	var _light: ShaderMaterial
	var _screen: ShaderMaterial
	var _lines := []
	var _coins := []
	var _glow := []
	var _halos := []
	var _path := []
	var _tail: MeshInstance3D
	var _spark: MultiMeshInstance3D
	var _source: Array


	func _init(forge: Forge, _spots: Array, from: Vector2) -> void:
		super(forge, Vector2(525, 300), Digital.CYAN)
		_source = frame_light(from, tone)
		_leds = f.lamp_paint(tone, 1.2)
		_light = f.lamp_paint(STOP, 1.6)
		_screen = f.lamp_paint(COIN, 1.6)
		for s: float in [-1.0, 1.0]:
			var here := spot(s * 214, 0)
			_booths.append(f.model(["toll booth", s], _build_booth.bind(s), Transform3D(Basis.IDENTITY, here), null, [_leds, _light, _screen]))
			_arms.append([f.model(["toll arm"], _build_arm, Transform3D.IDENTITY, null, [_light]), s])
			_glow.append(f.lamp(here + Vector3(0, 0.95, 0.3), STOP, 0.0, 1.8))
			_halos.append(f.halo(here + Vector3(0, 0.92, 0), 110, STOP, 0.0))
		for i in 3: _lines.append(laser(0.7, STOP))
		var slot := spot(-190, 22, 40)
		for k in 40:
			var u := k / 39.0
			_path.append(Forge.place(330, 470, 20).lerp(slot, u) + Vector3(0, 80 * sin(u * PI), 0) * S)
		_tail = trail(_path, 2.6, COIN, 0.5)
		for i in 5: _coins.append(f.model(["toll coin"], _build_coin, Transform3D.IDENTITY, null, [f.lamp_paint(COIN, 1.2)]))
		_spark = sparks(90, slot, {"loops": true, "until": 0.34, "life": 0.35, "reach": 60.0, "spread": 1.0, "tone": COIN, "power": 1.8})
		key(0, 120, 230, 5.8)


	func _build_booth(n: Node3D, s: float) -> void:
		put(n, f.box(58, 9, 66, 7), steel(), 0, 4.5, 0)
		put(n, f.box(46, 52, 48, 7), shell(), 0, 34, 0)
		put(n, f.box(47.4, 18, 36, 3), black(), 0, 44, 0)
		put(n, f.box(34, 18, 49.4, 3), black(), 0, 44, 0)
		put(n, f.box(56, 7, 58, 7), steel(), 0, 63, 0)
		put(n, f.box(40, 4, 42, 5), dark(), 0, 68, 0)
		stripes(n, 0, 15, 24.6, 40, 8)
		put(n, f.box(50, 1.4, 1.6, 0.3), f.slot(0), 0, 63, 29.4, Basis.IDENTITY, false)
		f.add(f.tube(7, 8.4, 5, 20), dark(), Transform3D(Basis.IDENTITY, Vector3(0, 72, 0) * S), n)
		f.add(ball(6.6, 20), f.slot(1), Transform3D(Basis.from_scale(Vector3(1, 1.15, 1)), Vector3(0, 79, 0) * S), n, false)
		# Pantalla del precio, inclinada hacia quien mira.
		var lean := Basis(Vector3.RIGHT, -0.75)
		put(n, f.box(46, 24, 5, 2), dark(), 0, 74, 28, lean)
		put(n, f.box(41, 19, 5.6, 1), black(), 0, 74, 28, lean)
		for i in 3: _digit(n, "500"[i], Vector3(0, 74, 28) + lean * Vector3((i - 1) * 12.4, 0, 3.4), 13.0, lean, f.slot(2))
		var side := -s
		put(n, f.box(13, 30, 17, 3), steel(), side * 31, 24, 0)
		f.add(f.tube(8.4, 8.4, 21, 20), chrome(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(side * 31, 40, 0) * S), n)
		put(n, f.box(12, 3, 3, 0.6), chrome(), side * 24, 33, 25.4)
		put(n, f.box(9, 1.2, 3.4, 0.2), f.slot(2), side * 24, 33, 25.8, Basis.IDENTITY, false)


	func _digit(n: Node3D, digit: String, at_: Vector3, tall: float, lean: Basis, material: Material) -> void:
		var h_ := tall / 2
		var w := tall * 0.29
		var spots := {"a": [0, h_, 0], "g": [0, 0, 0], "d": [0, -h_, 0], "f": [-w, h_ / 2, 1], "b": [w, h_ / 2, 1], "e": [-w, -h_ / 2, 1], "c": [w, -h_ / 2, 1]}
		for part: String in SEGS[digit]:
			var q: Array = spots[part]
			var here := at_ + lean * Vector3(q[0], q[1], 0)
			put(n, f.box(w * 1.75 if q[2] == 0 else 1.9, 1.9 if q[2] == 0 else h_ * 0.86, 0.8, 0.5), material, here.x, here.y, here.z, lean, false)


	## Barra desde el eje hacia +X.
	func _build_arm(n: Node3D) -> void:
		put(n, f.box(24, 14, 13, 3), dark(), -12, 0, 0)
		for i in 9:
			put(n, f.box(20.2, 8.0, 6.4, 1.2), f.metal(Color(0.80, 0.08, 0.06), 0.4, 0.4, 0.3) if i % 2 == 0 else f.metal(Color(0.88, 0.90, 0.92), 0.4, 0.4, 0.3), 9 + i * 19.6, 0, 0)
			put(n, f.box(3.4, 3.0, 7.4, 0.6), f.slot(0), 9 + i * 19.6, 0, 0, Basis.IDENTITY, false)
		put(n, f.box(4, 10, 8.4, 1.4), steel(), 178, 0, 0)


	func _build_coin(n: Node3D) -> void:
		f.add(f.prism(Forge.ngon(8.4, 6), -1.2, 1.2, 0.6, true), f.metal(Color(1.0, 0.70, 0.18), 0.25, 0.3, 0.85), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(6.6, 6), Forge.ngon(5.2, 6), 1.0, 1.7, 0.1), f.slot(0), Transform3D.IDENTITY, n, false)
		f.add(f.prism(Forge.ngon(2.6, 6), 1.0, 1.9, 0.3, true), f.slot(0), Transform3D.IDENTITY, n, false)


	func pose(t: float) -> void:
		var up := land(t, 0.0, 0.26, 0.4) * (1.0 - smoothstep(1.55, 1.85, t))
		power(swell(t, 0.0, 0.2, 1.6, 1.9))
		dial_frame(_source, swell(t, 0.0, 0.1, 0.5, 0.9))
		var drop := lerpf(-100, 0, up)
		var paid := smoothstep(1.02, 1.08, t)
		var shut := land(t, 0.26, 0.50, 0.12) * (1.0 - smoothstep(1.06, 1.34, t))
		var color := STOP.lerp(JADE, paid)
		for i in 2:
			var s: float = _arms[i][1]
			_booths[i].position = spot(s * 214, 0, drop)
			_booths[i].visible = up > 0.02
			var hinge := spot(s * (214 - 31), 0, 40 + drop)
			var face_ := Basis(Vector3.UP, PI if s > 0 else 0.0)
			_arms[i][0].transform = Transform3D(face_ * Basis(Vector3.BACK, lerpf(1.42, 0.0, shut)), hinge)
			_arms[i][0].visible = up > 0.02
			(_glow[i] as OmniLight3D).light_color = color
			_glow[i].light_energy = 0.12 * up
			tune(_halos[i], {"tone": color})
			Forge.dial(_halos[i], 0.55 * up * (0.7 + 0.3 * sin(now * 22.0)))
		_light.set_shader_parameter("tone", color)
		for i in 3:
			stretch(_lines[i], spot(-178, 0, 10 + i * 9), spot(178, 0, 10 + i * 9))
			Forge.dial(_lines[i], 0.9 * swell(t, 0.50, 0.58, 0.98, 1.06))
		for i in _coins.size():
			var u := clampf((t - 0.62 - 0.07 * i) / 0.34, 0.0, 1.0)
			var k := smoothstep(0.0, 1.0, u) * 39.0
			_coins[i].transform = Transform3D((Basis(Vector3.RIGHT, now * 9.0 + i) * Basis(Vector3.BACK, i)).scaled(Vector3.ONE * 1.35), _path[int(k)].lerp(_path[mini(int(k) + 1, 39)], k - int(k)))
			_coins[i].visible = u > 0.0 and u < 1.0
		tune(_tail, {"head": smoothstep(0.62, 1.10, t), "power": 0.5 * swell(t, 0.62, 0.74, 1.0, 1.1)})
		tune(_spark, {"t": t - 0.92})
		_key.light_energy = 0.62 * up


## Organo de tubos detras de la carta: su onda recorre la mesa y levanta una cupula sobre cada monstruo en defensa.
class Chorus extends Kit:
	const FREE := 1.10
	const ENDS := 1.9
	const CUES := [[0.05, "equip"], [0.28, "chain"], [0.62, "chain"]]
	const GOLD := Color(1.0, 0.80, 0.36)
	const DOME := Kit.GLASSY + """
uniform float t = 0.0; uniform float on = 0.0; uniform vec3 tone : source_color; uniform vec2 fat = vec2(47.0, 40.0);
void vertex() { float a = UV.x * 6.28318; float b = UV.y * 1.5708; float beat = 1.0 + 0.018 * sin(t * 26.0 - UV.y * 14.0); vec3 n = vec3(cos(a) * cos(b), sin(b), sin(a) * cos(b)); VERTEX = vec3(n.x * fat.x, n.y * 44.0 * on, n.z * fat.y) * beat * 0.01; NORMAL = normalize(vec3(n.x / fat.x, n.y / 44.0, n.z / fat.y)); }
void fragment() { float k = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))); float wave = pow(0.5 + 0.5 * sin(UV.y * 34.0 - t * 16.0), 6.0); float foot = smoothstep(0.10, 0.0, UV.y); float amp = 0.5 + 0.5 * sin(UV.x * 6.28318 * 24.0 + sin(t * 9.0 + UV.x * 40.0) * 2.0);
	ALBEDO = (tone * (0.05 + 0.55 * k * k) + mix(tone, vec3(1.0), 0.4) * wave * (0.10 + 0.30 * k) * (0.6 + 0.4 * amp) + vec3(1.0) * foot * 0.7) * on; ALPHA = 0.03 * on; }
"""
	const WAVE := Kit.GLASSY + """
uniform float front = 0.0; uniform float power = 0.0; uniform float t = 0.0; uniform vec3 tone : source_color; varying vec2 p;
void vertex() { p = VERTEX.xz * 100.0; }
void fragment() { float r = length(p); float a = atan(p.y, p.x); float c = 0.0; for (int i = 0; i < 4; i++) { float at_ = front - float(i) * 26.0; float wig = 5.0 * sin(a * 40.0 + t * 20.0 + float(i)) * sin(a * 7.0 + t * 3.0); c += smoothstep(3.2, 0.6, abs(r - at_ - wig)) * step(6.0, at_) * (1.0 - 0.22 * float(i)); }
	vec2 e = smoothstep(vec2(0.5), vec2(0.42), abs(UV - 0.5)); ALBEDO = mix(tone, vec3(1.0), 0.25) * c * power * e.x * e.y; ALPHA = 0.0; }
"""
	var _organ: Node3D
	var _leds: ShaderMaterial
	var _domes := []
	var _wave: MeshInstance3D
	var _bars: Array = []
	var _glow: OmniLight3D
	var _halo: MeshInstance3D
	var _notes: MultiMeshInstance3D
	var _source: Array


	## Sale entre los dos campos. `spots`: las casillas de los monstruos en defensa.
	func _init(forge: Forge, spots: Array, from: Vector2) -> void:
		super(forge, Vector2(525, 286), Color(0.45, 0.88, 1.0))
		_source = frame_light(from, GOLD)
		_leds = f.lamp_paint(GOLD, 1.1)
		_organ = f.model(["chorus organ"], _build_organ, Transform3D.IDENTITY, null, [_leds])
		_wave = pane(430, 420, WAVE, {"tone": GOLD}, Transform3D(Basis.IDENTITY, spot(0, 14, 1.2)))
		for place: Vector2 in spots:
			var dome := skin(56, 22, DOME, {"tone": tone})
			dome.position = Forge.place(place.x, place.y, 0.6)
			_domes.append([dome, place])
			for i in 28: _bars.append([f.add(f.box(2.2, 1.0, 2.2, 0.3), f.lamp_paint(tone.lerp(GOLD, 0.35), 1.1), Transform3D.IDENTITY, null, false), place, i * TAU / 28, _domes.size() - 1])
		_glow = f.lamp(spot(0, 10, 90), GOLD, 0.0, 2.2)
		_halo = f.halo(spot(0, 0, 40), 230, GOLD, 0.0)
		_notes = cubes(RISE, 70, shades(GOLD), {"shape": Vector3(52, 16, 110), "power": 0.9}, spot(0, -4, 20))
		key(0, 100, 220, 5.2)


	func _build_organ(n: Node3D) -> void:
		var brass := f.metal(Color(0.92, 0.66, 0.26), 0.26, 0.4, 0.85)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(82, 10, 28, 7), steel(), s * 78, 5, 14)
			put(n, f.box(72, 9, 18, 5), shell(), s * 78, 13, 14)
			put(n, f.box(64, 1.5, 1.8, 0.4), f.slot(0), s * 78, 11, 28.4, Basis.IDENTITY, false)
		for i in 12:
			var k := i % 6
			var u := k / 5.0
			var x := (46 + k * 12.6) * (1.0 if i < 6 else -1.0)
			var tall := lerpf(66, 26, u)
			var z := 14.0
			var fat := lerpf(6.0, 4.4, u)
			f.add(f.tube(fat, fat, tall, 20), brass if i % 2 == 0 else chrome(), Transform3D(Basis.IDENTITY, Vector3(x, 17 + tall / 2, z) * S), n)
			f.add(f.tube(fat * 0.86, fat * 0.86, 0.8, 18), black(), Transform3D(Basis.IDENTITY, Vector3(x, 17.2 + tall, z) * S), n)
			f.add(f.ring(fat, 0.7, 20), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(x, 17 + tall, z) * S), n, false)
			f.add(f.ring(fat + 0.6, 0.9, 20), dark(), Transform3D(Basis.IDENTITY, Vector3(x, 17 + tall * 0.6, z) * S), n)
			put(n, f.box(fat * 1.1, 5, 1.6, 0.4), black(), x, 24, z + fat)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(10, 30, 18, 4), steel(), s * 122, 17, 14)
			put(n, f.box(1.8, 20, 2, 0.4), f.slot(0), s * 127.4, 18, 18, Basis.IDENTITY, false)
			f.add(ball(4.4, 16), brass, Transform3D(Basis.IDENTITY, Vector3(s * 122, 35, 14) * S), n)


	func pose(t: float) -> void:
		var up := land(t, 0.0, 0.26, 0.35) * (1.0 - smoothstep(1.55, 1.85, t))
		power(swell(t, 0.0, 0.2, 1.6, 1.9))
		dial_frame(_source, swell(t, 0.0, 0.1, 0.5, 0.9))
		_organ.position = spot(0, 0, lerpf(-110, 0, up))
		_organ.visible = up > 0.02
		var on := swell(t, 0.26, 0.42, 1.3, 1.6)
		_leds.set_shader_parameter("power", 0.5 + 0.9 * on * (0.6 + 0.4 * absf(sin(now * 13.0))))
		tune(_wave, {"front": lerpf(20.0, 330.0, clampf((t - 0.28) / 0.85, 0.0, 1.0)), "power": 0.8 * swell(t, 0.28, 0.36, 0.95, 1.2), "t": now})
		tune(_notes, {"t": now, "on": on})
		Forge.dial(_halo, 0.14 * on)
		_glow.light_energy = 0.12 * on
		_key.light_energy = 0.52 * up
		for i in _domes.size():
			var place: Vector2 = _domes[i][1]
			var hour := 0.30 + 0.85 * place.distance_to(at) / 330.0
			tune(_domes[i][0], {"t": now, "on": land(t, hour, hour + 0.22, 0.5) * (1.0 - smoothstep(1.45, 1.7, t))})
		for b: Array in _bars:
			var place: Vector2 = b[1]
			var hour := 0.36 + 0.85 * place.distance_to(at) / 330.0
			var h_ := (2.0 + 13.0 * absf(sin(b[2] * 5.0 + now * 11.0) * sin(b[2] * 3.0 - now * 7.0))) * swell(t, hour, hour + 0.15, 1.4, 1.6)
			b[0].transform = Transform3D(Basis(Vector3.UP, -float(b[2])) * Basis.from_scale(Vector3(1, maxf(h_, 0.01), 1)), Forge.place(place.x + cos(b[2]) * 50, place.y + sin(b[2]) * 43, h_ / 2))
			b[0].visible = h_ > 0.05
