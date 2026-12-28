extends RefCounted
## Cartas de Kaiba que castigan a un monstruo (Pen de Kaiba, K30 y K31): el aro de Exile of the Wicked, la lapida
## de Eternal Rest, el ventilador de Goblin Fan y el sarcofago de Tribute to The Doomed. Todas se montan igual
## (casilla, de donde sale y como esta puesta la carta), esperan en HOLD y siguen con take(). Las reparte
## duel_spell_exclusive_kaiba.gd, como a las de duel_machines_erase_kaiba.gd.

const Kit := preload("res://scenes/duel/duel_magic_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S


## Aro con runas sobre cada demonio: baja una columna de luz, lo levanta y lo deshace.
class Exile extends Kit:
	const HOLD := 0.40
	const FREE := 1.24
	const ENDS := 1.65
	const CUES := [[0.05, "card_move"], [0.34, "cursor"], [0.62, "attack"], [0.98, "card_normal_brake"]]
	const COLUMN := Kit.GLASSY + Kit.NOISE3 + """
uniform float t = 0.0; uniform float on = 0.0; uniform float fat = 30.0; uniform float tall = 190.0; uniform vec3 tone : source_color;
void vertex() { float a = UV.x * 6.28318; VERTEX = vec3(cos(a) * fat, UV.y * tall, sin(a) * fat) * 0.01; NORMAL = vec3(cos(a), 0.0, sin(a)); }
void fragment() { float a = UV.x * 6.28318; float ray = n3(vec3(cos(a) * 6.0, sin(a) * 6.0, t * 1.2)); float flow = n3(vec3(cos(a) * 3.0, sin(a) * 3.0, UV.y * 9.0 + t * 7.0)); float k = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = mix(tone, vec3(1.0), 0.45 * ray) * (0.12 + 0.62 * smoothstep(0.35, 0.8, ray) + 0.25 * flow) * (0.4 + 0.6 * k) * smoothstep(1.0, 0.55, UV.y) * on; ALPHA = 0.0; }
"""
	const SEAL := Kit.GLASSY + """
uniform float t = 0.0; uniform float on = 0.0; uniform vec3 tone : source_color;
float ring(float r, float at, float w) { return smoothstep(w, w * 0.4, abs(r - at)); }
void fragment() { vec2 p = (UV * 2.0 - 1.0) * 1.0; float r = length(p); float a = atan(p.y, p.x); float c = ring(r, 0.94, 0.02) + ring(r, 0.74, 0.012) + ring(r, 0.36, 0.012);
	float g = a + t * 0.8; float runes = step(0.78, r) * step(r, 0.90) * step(0.35, fract(g * 24.0 / 6.28318)) * step(0.3, fract(sin(floor(g * 24.0 / 6.28318) * 12.9) * 43.7 + floor((r - 0.78) * 25.0) * 0.37));
	float star = 0.0; for (int i = 0; i < 4; i++) { float b = float(i) * 0.785398 - t * 0.5; vec2 q = vec2(cos(b) * p.x + sin(b) * p.y, -sin(b) * p.x + cos(b) * p.y); star = max(star, smoothstep(0.022, 0.008, abs(abs(q.x) - 0.30 * (1.0 - abs(q.y) / 0.74))) * step(abs(q.y), 0.74)); }
	ALBEDO = mix(tone, vec3(1.0), 0.4) * (c + runes * 0.8 + star * 0.55 + 0.10 * smoothstep(0.95, 0.0, r)) * on; ALPHA = 0.0; }
"""
	const FEATHERS := """
void fly(vec4 r, out vec3 spot, out float size, inout vec3 c) { float y = fract(r.y + t * (0.5 + 0.4 * r.z)); float a = r.x * 6.2832 + t * 1.5; float w = 8.0 + 30.0 * r.w; spot = vec3(cos(a) * w, y * 170.0, sin(a) * w); size = mix(1.0, 3.2, r.z) * sin(y * 3.14) * on; c = mix(c, vec3(1.0, 0.9, 0.6), 0.5); }
"""
	var _hoop: Node3D
	var _seal: MeshInstance3D
	var _beams := []
	var _wisps: MultiMeshInstance3D
	var _glow: OmniLight3D
	var _shine: MeshInstance3D
	var _leds: ShaderMaterial
	var _source: Array
	var _card: Node3D
	var _turn := 0.0
	var _bits: MultiMeshInstance3D


	func _init(forge: Forge, place: Vector2, from: Vector2, _roll: float) -> void:
		super(forge, place, Color(1.0, 0.84, 0.42))
		_source = frame_light(from, tone)
		_leds = f.lamp_paint(tone, 0.65)
		_hoop = f.model(["exile halo"], _build_halo, Transform3D.IDENTITY, null, [_leds])
		_seal = pane(112, 112, SEAL, {"tone": tone}, Transform3D(Basis.IDENTITY, spot(0, 0, 1.0)))
		for i in 2:
			_beams.append(skin(40, 8, COLUMN, {"tone": tone.lerp(Color.WHITE, 0.4 * i), "fat": 40.0 - 20.0 * i}))
			_beams[i].position = spot()
		_wisps = cubes(FEATHERS, 90, shades(tone), {"power": 1.0}, spot(0, 0, 2))
		_glow = f.lamp(spot(0, 0, 60), tone, 0.0, 2.0)
		_shine = f.halo(spot(0, 0, 30), 200, tone, 0.0)
		key(0, 90, 220, 5.0)


	## El motor ya la destruye: la carta es suya.
	func take(texture: Texture2D, roll: float, tomb: Vector2) -> void:
		_card = flying(texture)
		_turn = roll
		_bits = shred(texture, at, roll, tomb, {"melt": 0.22, "trip": 0.5, "arch": 30.0})


	func _build_halo(n: Node3D) -> void:
		f.add(f.frame(Forge.ngon(48, 32), Forge.ngon(38, 32), -3, 3, 1.6), _metal_(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(44.4, 32), Forge.ngon(42.0, 32), 2.6, 3.8, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		f.add(f.frame(Forge.ngon(47, 32), Forge.ngon(39, 32), -3.6, -2.6, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		for i in 8:
			var a := i * PI / 4
			var b := Basis(Vector3.UP, -a)
			put(n, f.box(17, 8, 7, 2), shell(), cos(a) * 45, 0, sin(a) * 45, b)
			f.add(f.prism(PackedVector2Array([Vector2(0, -3.4), Vector2(15, 0), Vector2(0, 3.4)]), -1.4, 1.4, 0.7, true), _metal_(), Transform3D(b, Vector3(cos(a) * 52, 0, sin(a) * 52) * S), n)


	func _metal_() -> ShaderMaterial: return f.metal(Color(0.80, 0.58, 0.22), 0.34, 0.5, 0.85)


	func _raised(t: float) -> Transform3D:
		var lift := smoothstep(0.46, 1.10, t)
		return Transform3D(Basis(Vector3.UP, -_turn + 0.5 * lift) * Basis(Vector3.RIGHT, -0.35 * lift * facing), spot(0, 0, 0.6 + 78 * lift))


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 1.35, 1.65))
		dial_frame(_source, swell(t, 0.0, 0.1, 0.5, 0.8))
		var down := land(t, 0.0, 0.30, 0.3) * (1.0 - smoothstep(1.24, 1.55, t))
		var on := swell(t, 0.34, 0.52, 1.10, 1.34)
		_hoop.transform = Transform3D(Basis(Vector3.UP, now * 1.4), spot(0, 0, lerpf(300, 128, down) - 26 * sin(clampf(t - 0.3, 0, 1) * 2.0)))
		_hoop.visible = down > 0.02
		tune(_seal, {"t": now, "on": swell(t, 0.12, 0.34, 1.15, 1.45)})
		_seal.scale = Vector3.ONE * lerpf(0.6, 1.0, smoothstep(0.12, 0.40, t))
		for i in 2: tune(_beams[i], {"t": now, "on": [0.85, 0.70][i] * on})
		tune(_wisps, {"t": now, "on": on})
		_glow.light_energy = 0.16 * on
		Forge.dial(_shine, 0.12 * on)
		if _card != null:
			var gone := smoothstep(0.84, 1.14, t)
			_card.transform = _raised(t)
			_card.visible = gone < 1.0
			bright(_card, 1.0, lerpf(f.shade(), 1.35, smoothstep(0.36, 0.6, t)))
			for c: MeshInstance3D in _card.get_children(): tune(c, {"gone": gone})
			melt(_bits, t - 0.86, _raised(1.0))
		_key.light_energy = 0.42 * swell(t, 0.0, 0.2, 1.3, 1.6)


## Lapida de acero que cae de pie sobre cada monstruo equipado, lo aplasta y se hunde con el.
class Rest extends Kit:
	const HOLD := 0.10
	const FREE := 0.72
	const ENDS := 1.75
	const HIT := 0.44
	const CUES := [[0.05, "cursor"], [0.30, "card_move"], [HIT, "card_attacked_brake"], [1.12, "card_move"]]
	const CRACK := Kit.GLASSY + Kit.NOISE3 + """
uniform float on = 0.0; uniform float heat = 1.0; uniform vec3 tone : source_color; varying vec2 p;
void vertex() { p = VERTEX.xz * 100.0; }
float seg(float a, float r, float id) { float base = id * 0.8976 + 0.5 * sin(id * 5.3); float bend = 0.22 * sin(r * 0.10 + id * 3.0) + 0.10 * sin(r * 0.27 + id); float d = abs(mod(a - base - bend + 3.14159, 6.28318) - 3.14159) * r; return d; }
void fragment() { float r = length(p); float a = atan(p.y, p.x); float d = 99.0; for (int i = 0; i < 7; i++) { float reach = 92.0 + 24.0 * sin(float(i) * 7.7); d = min(d, seg(a, r, float(i)) + step(reach * on, r) * 99.0 + max(0.0, r - reach * on + 22.0) * 0.05); }
	float line = smoothstep(1.7, 0.7, d); float glow = exp(-d * 0.42) * 0.42 * smoothstep(118.0, 40.0, r); ALBEDO = (tone * glow + tone * line * 0.6) * heat * step(0.01, on); ALPHA = line * 0.9 * step(0.01, on); }
"""
	var _stone: Node3D
	var _crack: MeshInstance3D
	var _dust: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _wave: MeshInstance3D
	var _mark: MeshInstance3D
	var _glow: OmniLight3D
	var _leds: ShaderMaterial
	var _source: Array
	var _card: MeshInstance3D
	var _bits: MultiMeshInstance3D


	func _init(forge: Forge, place: Vector2, from: Vector2, roll: float) -> void:
		super(forge, place, Color(0.35, 0.95, 0.80))
		_source = frame_light(from, tone)
		_leds = f.lamp_paint(tone, 1.5)
		_stone = f.model(["rest stone"], _build_stone, Transform3D.IDENTITY, null, [_leds])
		_crack = pane(250, 250, CRACK, {"tone": tone}, Transform3D(Basis(Vector3.UP, place.x * 0.7), spot(0, 0, 0.6)))
		_dust = smoke(56, spot(0, 0, 2), {"tone": Color(0.58, 0.64, 0.68), "ring": 30.0, "until": 0.10, "life": 0.75, "climb": 14.0, "drift": 70.0, "size": 40.0, "power": 0.42})
		_spark = sparks(90, spot(0, 0, 4), {"until": 0.05, "life": 0.5, "reach": 110.0, "spread": 1.1, "tone": tone, "power": 1.6})
		_wave = outline(place, tone, Vector2(44, 44), 2.0)
		_mark = outline(place, Color(1.0, 0.3, 0.2), Vector2(45, 34) if absf(sin(roll)) > 0.5 else Vector2(34, 45), 1.6)
		_glow = f.lamp(spot(0, 34 * facing, 40), tone, 0.0, 1.6)
		key(-40, 130, 230, 5.4)


	## El motor ya la destruye: la carta es suya.
	func take(texture: Texture2D, roll: float, tomb: Vector2) -> void:
		_card = lie(texture, at, roll)
		_bits = shred(texture, at, roll, tomb, {"melt": 0.20, "trip": 0.7, "arch": 20.0})


	## Losa de pie: la cara mira a +Z. Arco arriba, cruz de luz, KC y placa.
	func _build_stone(n: Node3D) -> void:
		var arch := []
		var inner := []
		for k in 13:
			var a := PI * k / 12.0
			arch.append([cos(a) * 31, 70 + sin(a) * 27])
			inner.append([cos(a) * 24.4, 69 + sin(a) * 21])
		f.add(sheet([[-31, 6], [31, 6]] + arch, 15.0, 3.0), f.metal(Color(0.40, 0.46, 0.52), 0.46, 0.8, 0.75), Transform3D(UPRIGHT, Vector3.ZERO), n)
		f.add(sheet([[-24.4, 14], [24.4, 14]] + inner, 17.0, 1.4), f.metal(Color(0.17, 0.20, 0.25), 0.4, 0.6, 0.8), Transform3D(UPRIGHT, Vector3.ZERO), n)
		for q: Array in [[0.0, 62.0, 4.4, 40.0], [0.0, 68.0, 24.0, 4.4]]:
			put(n, sheet([[-q[2] / 2, -q[3] / 2], [q[2] / 2, -q[3] / 2], [q[2] / 2, q[3] / 2], [-q[2] / 2, q[3] / 2]], 2.0, 0.5), f.slot(0), q[0], q[1], 9.0, UPRIGHT, false)
		word(n, "KC", Vector3(0, 28, 9), 11, 2.4, chrome(), 11.0)
		put(n, f.box(78, 9, 34, 4), steel(), 0, 4.5, 0)
		put(n, f.box(66, 6, 26, 3), shell(), 0, 11, 0)
		put(n, f.box(60, 1.4, 1.6, 0.3), f.slot(0), 0, 7, 17.4, Basis.IDENTITY, false)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(8, 66, 19, 2.6), steel(), s * 31, 42, 0)
			put(n, f.box(1.6, 44, 1.4, 0.3), f.slot(0), s * 31, 42, 10, Basis.IDENTITY, false)
			put(n, f.box(12, 7, 22, 2.4), dark(), s * 31, 74, 0)
			stud(Vector3(s * 34, 8.4, 11) * S, 2.2, n)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 1.4, 1.7))
		dial_frame(_source, swell(t, 0.0, 0.1, 0.5, 0.8))
		_key.light_energy = 0.66 * swell(t, 0.0, 0.2, 1.4, 1.7)
		var fall := clampf(t / HIT, 0.0, 1.0)
		var sink := smoothstep(1.10, 1.46, t)
		var age := t - HIT
		Forge.dial(_mark, 1.6 * swell(t, 0.0, 0.10, 0.36, HIT))
		var shake := 2.0 * exp(-age * 14.0) * sin(age * 70.0) if age > 0.0 else 0.0
		_stone.transform = Transform3D(Basis(Vector3.RIGHT, -0.42) * Basis(Vector3.UP, 0.10 * (1.0 - fall)), spot(shake, 16, lerpf(420, 0, fall * fall) - 118 * sink))
		_stone.visible = t > 0.02 and sink < 0.99
		tune(_crack, {"on": smoothstep(0.0, 0.12, age) * (1.0 - smoothstep(0.75, 1.1, age)), "heat": lerpf(1.6, 0.5, smoothstep(0.0, 0.5, age))})
		tune(_dust, {"t": age})
		tune(_spark, {"t": age})
		if _card != null:
			_card.visible = age < 0.0
			tune(_card, {"dim": f.shade()})
			tune(_bits, {"t": age - 0.02})
		var ring_ := clampf(age / 0.35, 0.0, 1.0)
		_wave.scale = Vector3.ONE * (1.0 + 1.1 * ring_)
		Forge.dial(_wave, 1.8 * (1.0 - ring_) if age > 0.0 else 0.0)
		_glow.light_energy = 0.03 * swell(age, 0.0, 0.05, 0.6, 1.0)


## Ventilador industrial: arranca detras de la trampa y se lleva volando al monstruo que se volteo.
class Goblin extends Kit:
	const HOLD := 0.40
	const FREE := 1.12
	const ENDS := 1.9
	const CUES := [[0.05, "equip"], [0.30, "card_move"], [0.60, "attack"], [0.94, "card_normal_brake"]]
	const WIND := Kit.GLASSY + Kit.NOISE3 + """
uniform float t = 0.0; uniform float on = 0.0; uniform vec3 tone : source_color; uniform vec3 a; uniform vec3 b; uniform float fat = 1.0; uniform float seed = 0.0;
void vertex() { vec3 d = normalize(b - a); vec3 x = normalize(cross(d, vec3(0.0, 1.0, 0.0))); vec3 y = cross(x, d); float g = UV.x * 6.28318; float r = mix(30.0, 58.0, UV.y) * fat; vec3 o = x * cos(g) + y * sin(g); VERTEX = (mix(a, b, UV.y) + o * r) * 0.01; VERTEX.y = max(VERTEX.y, 0.02); NORMAL = o; }
void fragment() { float g = UV.x * 6.28318 + UV.y * 5.0 - t * 9.0; vec2 q = vec2(cos(g), sin(g)); float n = n3(vec3(q * 2.2, UV.y * 3.0 - t * 8.0 + seed)) * 0.55 + n3(vec3(q * 7.0, UV.y * 5.0 - t * 14.0 + seed)) * 0.45; float line = smoothstep(0.54, 0.80, n);
	ALBEDO = mix(tone, vec3(1.0), line * 0.5) * line * smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.55, UV.y) * on; ALPHA = 0.0; }
"""
	var _body: Node3D
	var _rotor: Node3D
	var _leds: ShaderMaterial
	var _winds := []
	var _card: Node3D
	var _bits: MultiMeshInstance3D
	var _spark: MultiMeshInstance3D
	var _dust: MultiMeshInstance3D
	var _tail := []
	var _glow: OmniLight3D
	var _mark: MeshInstance3D
	var _path := []
	var _foe: Vector2
	var _turn := 0.0
	var _way: Vector3
	var _tilt: Basis


	func _init(forge: Forge, place: Vector2, from: Vector2, roll: float) -> void:
		# Delante de la trampa; si el monstruo es de ese mismo campo, encima de ella, para no taparlo.
		var ahead := 68.0 if (place.y > 300.0) != (from.y > 300.0) else -6.0
		super(forge, from + Vector2(0, -ahead if from.y > 300.0 else ahead), Color(0.40, 1.0, 0.50))
		_foe = place
		_leds = f.lamp_paint(tone, 1.3)
		var mouth := spot(0, 0, 58)
		_way = (Forge.place(_foe.x, _foe.y, 24) - mouth).normalized()
		var side := Vector3.UP.cross(-_way).normalized()
		_tilt = Basis(side, (-_way).cross(side), -_way)
		_body = f.model(["goblin body"], _build_body, Transform3D.IDENTITY, null, [_leds])
		_rotor = f.model(["goblin rotor"], _build_rotor, Transform3D.IDENTITY, null, [_leds])
		_mark = outline(_foe, tone, Vector2(44, 34) if absf(sin(roll)) > 0.5 else Vector2(33, 44), 1.6)
		var long := maxf(mouth.distance_to(Forge.place(_foe.x, _foe.y, 24)) * 1.5, 3.1)
		for i in 3: _winds.append(skin(48, 20, WIND, {"tone": tone.lerp(Color.WHITE, 0.45), "a": mouth / S, "b": (mouth + _way * long) / S, "fat": [1.1, 0.8, 0.5][i], "seed": i * 4.0}))
		var off := (_foe - at).normalized() * 134.0
		for k in 40:
			var u := k / 39.0
			_path.append(Forge.place(_foe.x, _foe.y, 1).lerp(Forge.place(_foe.x + off.x, _foe.y + off.y, 70), u) + Vector3(0, 40 * sin(u * PI), 0) * S)
		_tail.append(trail(_path, 2.6, tone, 0.6))
		_spark = sparks(140, mouth + _way * 0.4, {"loops": true, "until": 1.1, "life": 0.4, "reach": 190.0, "fall": 10.0, "spread": 0.28, "way": _way, "tone": tone.lerp(Color.WHITE, 0.3), "power": 1.1})
		_dust = smoke(60, Forge.place(_foe.x, _foe.y, 2), {"tone": Color(0.55, 0.66, 0.60), "loops": true, "until": 0.9, "ring": 26.0, "life": 0.5, "climb": 16.0, "drift": 56.0, "size": 34.0, "power": 0.26})
		_glow = f.lamp(mouth - _way * 0.5 + Vector3(0, 0.5, 0.2), Color(0.85, 1.0, 0.9), 0.0, 1.6)
		key(-20, 90, 210, 5.0)


	## El motor ya la destruye: la carta es suya.
	func take(texture: Texture2D, roll: float, tomb: Vector2) -> void:
		_card = flying(texture)
		_turn = roll
		_bits = shred(texture, _foe, roll, tomb, {"melt": 0.22, "trip": 0.6})


	## El eje del ventilador es +Z (hacia atras); sopla a -Z.
	func _build_body(n: Node3D) -> void:
		var q := Basis(Vector3.RIGHT, PI / 2)
		f.add(f.frame(Forge.ngon(54, 28), Forge.ngon(47, 28), -13, 13, 3.0), f.metal(Color(0.20, 0.40, 0.24), 0.4, 0.7, 0.7), Transform3D(q, Vector3.ZERO), n)
		f.add(f.frame(Forge.ngon(56, 28), Forge.ngon(49, 28), 8, 13, 1.4), steel(), Transform3D(q, Vector3.ZERO), n)
		f.add(f.frame(Forge.ngon(56, 28), Forge.ngon(49, 28), -13, -8, 1.4), steel(), Transform3D(q, Vector3.ZERO), n)
		f.add(f.ring(51.5, 1.0, 56), f.slot(0), Transform3D(q, Vector3(0, 0, 13.4) * S), n, false)
		for z: float in [-14.0, 14.6]:
			for r: float in [44.0, 32.0, 20.0]: f.add(f.ring(r, 0.8, 40), chrome(), Transform3D(q, Vector3(0, 0, z) * S), n)
			for i in 8:
				var a := i * PI / 4
				f.rod(Vector3(cos(a) * 10, sin(a) * 10, z) * S, Vector3(cos(a) * 50, sin(a) * 50, z) * S, 1.0, chrome(), n)
			f.add(f.tube(11, 11, 3, 24), shell(), Transform3D(q, Vector3(0, 0, z) * S), n)
		f.add(f.tube(12, 9, 20, 20), dark(), Transform3D(q, Vector3(0, 0, 25) * S), n)
		for s: float in [-1.0, 1.0]:
			put(n, f.box(8, 40, 16, 3), steel(), s * 57, -14, 0)
			put(n, f.box(13, 13, 20, 4), dark(), s * 57, 2, 0)
			put(n, f.box(26, 8, 52, 4), shell(), s * 56, -36, 0)
		put(n, f.box(112, 7, 12, 2.6), dark(), 0, -36, 10)
		stripes(n, 0, -36, 17, 92, 6.4)


	func _build_rotor(n: Node3D) -> void:
		for i in 5:
			var a := i * TAU / 5
			f.add(f.prism(PackedVector2Array([Vector2(7, -5), Vector2(24, -12), Vector2(42, -13), Vector2(45, 1), Vector2(38, 10), Vector2(20, 7), Vector2(7, 4)]), -0.9, 0.9, 0.7, true), plate(Color(0.74, 0.82, 0.76), 0.3), Transform3D(Basis(Vector3.RIGHT, PI / 2) * Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, 0.5), Vector3.ZERO), n)
		f.add(f.tube(10, 10, 16, 24), dark(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO), n)


	func pose(t: float) -> void:
		var up := land(t, 0.0, 0.22, 0.4) * (1.0 - smoothstep(1.25, 1.55, t))
		power(swell(t, 0.0, 0.2, 1.3, 1.6))
		var on := swell(t, 0.24, 0.44, 0.95, 1.15)
		var here := spot(0, 0, lerpf(-70, 58, up)) + (_tilt.z * 0.02 * sin(now * 60.0) * on)
		for q: Node3D in [_body, _rotor]:
			q.transform = Transform3D(_tilt, here)
			q.visible = up > 0.02
		_rotor.basis = _tilt * Basis(Vector3.BACK, t * t * 26.0)
		for w: MeshInstance3D in _winds: tune(w, {"t": now, "on": 0.75 * on})
		tune(_spark, {"t": t - 0.28})
		tune(_dust, {"t": t - 0.34})
		_glow.light_energy = 0.42 * up
		_key.light_energy = 0.62 * up
		Forge.dial(_mark, 1.4 * swell(t, 0.0, 0.1, 0.4, 0.5))
		if _card == null: return
		var u := clampf((t - 0.46) / 0.56, 0.0, 1.0)
		var go := u * u * (1.6 - 0.6 * u)
		_card.transform = _thrown(u, 0.07 * sin(now * 50.0) * smoothstep(0.30, 0.46, t) * (1.0 - u) - 0.25 * smoothstep(0.34, 0.46, t))
		_card.visible = u < 0.86
		bright(_card, 1.0, lerpf(f.shade(), 0.98, smoothstep(0.0, 0.3, go)))
		tune(_tail[0], {"head": go, "power": 0.7 * swell(u, 0.02, 0.15, 0.8, 0.95)})
		melt(_bits, t - 0.46 - 0.56 * 0.80, _thrown(0.84, 0.0))


	## La carta por los aires: `u` 0-1 de su vuelo, `shiver` lo que tiembla antes de soltarse.
	func _thrown(u: float, shiver: float) -> Transform3D:
		var go := u * u * (1.6 - 0.6 * u)
		var k := go * 39.0
		return Transform3D(Basis(Vector3(0.8, 0.2, -0.6).normalized(), -7.0 * go + shiver) * Basis(Vector3.UP, -_turn + 3.0 * go), _path[int(k)].lerp(_path[mini(int(k) + 1, 39)], k - int(k)))


## Sarcofago: bajo la carta del rival se abre una tumba de acero, se la traga y la tapa cae.
class Coffin extends Kit:
	const HOLD := 0.64                 # abierto, esperando a que el motor la destruya
	const FREE := 1.10
	const ENDS := 2.0
	const HIT := 0.74
	const CUES := [[0.05, "cursor"], [0.26, "card_move"], [0.40, "card_open"], [HIT, "card_move"], [1.04, "card_attacked_brake"]]
	const DEEP := 70.0
	var _hole: Array = []
	var _spot: Vector2
	var _box: Node3D
	var _lid: Node3D
	var _leds: ShaderMaterial
	var _fog: MultiMeshInstance3D
	var _dust: MultiMeshInstance3D
	var _source: Array
	var _turn := 0.0
	var _prey: MeshInstance3D
	var _pit: OmniLight3D
	var _halo: MeshInstance3D
	var _souls := []


	func _init(forge: Forge, place: Vector2, from: Vector2, _roll: float) -> void:
		super(forge, place, Color(0.30, 1.0, 0.45))
		_source = frame_light(from, tone)
		var here := f.root.transform * spot() / S
		_spot = Vector2(here.x + Forge.CENTER_X, here.z)
		_leds = f.lamp_paint(tone, 1.3)
		_box = f.model(["tomb coffin"], _build_box, Transform3D.IDENTITY, null, [_leds])
		_lid = f.model(["tomb lid"], _build_lid, Transform3D.IDENTITY, null, [_leds])
		_fog = smoke(70, spot(), {"tone": Color(0.30, 0.75, 0.38), "loops": true, "until": 99.0, "ring": 26.0, "life": 1.1, "climb": 34.0, "drift": 34.0, "size": 40.0, "power": 0.0})
		_dust = smoke(50, spot(0, 0, 2), {"tone": Color(0.42, 0.50, 0.44), "ring": 32.0, "until": 0.08, "life": 0.7, "climb": 12.0, "drift": 60.0, "size": 36.0, "power": 0.34})
		_pit = f.lamp(spot(0, 0, -14), tone, 0.0, 1.2)
		_halo = f.halo(spot(0, 0, 10), 170, tone, 0.0)
		for i in 5:
			var a := i * TAU / 5
			var pts := []
			for k in 26:
				var u := k / 25.0
				pts.append(spot(cos(a + u * 3.4) * (8 + 22 * u), sin(a + u * 3.4) * (10 + 26 * u), -30 + 130 * u))
			_souls.append(trail(pts, 2.6, tone.lerp(Color.WHITE, 0.3), 0.45))
		key(-20, 90, 210)


	## El motor ya la destruye: cae dentro.
	func take(texture: Texture2D, roll: float, _tomb: Vector2) -> void:
		_turn = roll
		_prey = lie(texture, at, roll)


	static func _shape(by: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		for p: Vector2 in [Vector2(-17, 47), Vector2(-32, 18), Vector2(-20, -47), Vector2(20, -47), Vector2(32, 18), Vector2(17, 47)]:
			out.append(p + p.normalized() * by)
		out.reverse()
		return out


	func _build_box(n: Node3D) -> void:
		var edge := Forge.octagon(28, 40, 8)
		var outer := Forge.octagon(38, 50, 14)
		f.add(f.frame(outer, edge, -3, 6, 2.0), f.metal(Color(0.24, 0.30, 0.30), 0.34, 0.6, 0.85), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.octagon(31, 43, 9.4), Forge.octagon(29.6, 41.6, 8.8), 5, 7, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		f.add(f.well(edge, DEEP), f.metal(Color(0.12, 0.17, 0.16), 0.5, 0.8), Transform3D.IDENTITY, n)
		f.add(f.prism(edge, -DEEP - 1, -DEEP), f.metal(Color(0.05, 0.08, 0.07), 0.7, 0.6), Transform3D.IDENTITY, n)
		for k: float in [0.2, 0.5, 0.8]:
			f.add(f.frame(Forge.octagon(28.4, 40.4, 8.2), Forge.octagon(27, 39, 7.8), -DEEP * k - 0.8, -DEEP * k + 0.8, 0.1), f.slot(0), Transform3D.IDENTITY, n, false)
		for sx: float in [-1.0, 1.0]:
			for z: float in [-30.0, 30.0]:
				put(n, f.box(9, 10, 14, 3), dark(), sx * 34, 5, z)
				stud(Vector3(sx * 34, 10, z) * S, 2.2, n)
			f.rod(Vector3(34, 8, sx * 8) * S, Vector3(34, 8, sx * 20) * S, 3.4, chrome(), n)


	## Tapa con forma de ataud, desde su bisagra de la derecha (x = 0).
	func _build_lid(n: Node3D) -> void:
		var move := Transform3D(Basis.IDENTITY, Vector3(-32, 0, 0) * S)
		f.add(f.prism(_shape(2.0), 0, 6, 2.2, true), f.metal(Color(0.20, 0.25, 0.26), 0.32, 0.6, 0.85), move, n)
		f.add(f.prism(_shape(-5.0), 5, 9.5, 1.8, true), f.metal(Color(0.34, 0.41, 0.42), 0.28, 0.6, 0.9), move, n)
		f.add(f.frame(_shape(-9.0), _shape(-10.6), 9, 10.6, 0.1), f.slot(0), move, n, false)
		put(n, f.box(4.6, 2.6, 52, 0.5), f.slot(0), -32, 9.9, 3, Basis.IDENTITY, false)
		put(n, f.box(25, 2.6, 4.6, 0.5), f.slot(0), -32, 9.9, -9, Basis.IDENTITY, false)
		for p: Vector2 in _shape(-3.4): stud(Vector3(p.x - 32, 8.4, p.y) * S, 1.9, n)


	func _dig(open: bool) -> void:
		if open and _hole.is_empty(): _hole = f.cut(_spot.x, _spot.y, 28, 40)
		elif not open and not _hole.is_empty():
			f.fill(_hole)
			_hole = []


	func close() -> void:
		super()
		_dig(false)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 1.65, ENDS))
		dial_frame(_source, swell(t, 0.0, 0.1, 0.6, 1.0))
		var up := smoothstep(0.06, 0.30, t) * (1.0 - smoothstep(1.40, 1.72, t))
		var fall := smoothstep(HIT, HIT + 0.20, t)
		var shut := smoothstep(HIT + 0.12, HIT + 0.30, t)
		shut *= shut
		# Hasta que la carta empieza a caer no hay hueco: se abre debajo de ella.
		_dig(_prey != null and t > HOLD and shut < 0.98)
		_box.position = spot(0, 0, lerpf(-9, 0, up))
		_box.visible = up > 0.02
		var lifted := smoothstep(0.24, 0.52, t)
		_lid.transform = Transform3D(Basis(Vector3.BACK, -lerpf(0.0, 1.95, lifted) * (1.0 - shut)), spot(34, 0, lerpf(-12, 7, up)))
		_lid.visible = up > 0.02 and lifted > 0.02
		if _prey != null:
			_prey.visible = fall < 1.0
			_prey.transform = Transform3D(Basis(Vector3.RIGHT, 0.25 * fall) * Basis(Vector3.UP, -_turn), spot(0, 0, 0.6 - 62 * fall * fall))
			tune(_prey, {"dim": f.shade()})
		tune(_fog, {"t": now, "power": 0.42 * swell(t, 0.34, 0.60, 0.98, 1.3)})
		tune(_dust, {"t": t - HIT - 0.30})
		for i in 5: tune(_souls[i], {"head": clampf((t - 0.52 - i * 0.05) / 0.5, 0.0, 1.0) * 1.45, "power": 1.1 * swell(t, 0.5, 0.6, 0.95, 1.1)})
		_pit.light_energy = 0.5 * swell(t, 0.4, 0.6, 1.0, 1.1)
		Forge.dial(_halo, 0.22 * swell(t, 0.42, 0.62, 0.96, 1.08))
		_leds.set_shader_parameter("power", 0.7 + 0.8 * maxf(lifted - shut, 0.0) + 1.2 * exp(-maxf(t - HIT - 0.30, 0.0) * 6.0) * shut)
		_key.light_energy = 0.8 * up
