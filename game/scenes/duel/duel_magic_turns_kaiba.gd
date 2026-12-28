extends RefCounted
## Cartas de Kaiba que cambian de posicion a los monstruos (Pen de Kaiba, K31): la ventisca de Windstorm of
## Etaqua, el diafragma de Darkness Approaches y el reflector de Dark-Piercing Light. Curse of Fiend y Mesmeric
## Control siguen con los platos (duel_machines_rule_kaiba.gd). Las monta duel_spell_exclusive_kaiba.gd.

const Kit := preload("res://scenes/duel/duel_magic_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Digital := preload("res://scenes/duel/duel_digital.gd")
const S := Forge.S


class Etaqua extends Kit:
	const HOLD := 1.30                 # ya giradas; el motor cambia las cartas de verdad
	const FREE := 1.44
	const ENDS := 1.8
	const CUES := [[0.05, "card_move"], [0.22, "attack"], [0.60, "card_move"], [0.95, "card_move"]]
	const ROLL := Kit.GLASSY + Kit.NOISE3 + """
uniform float t = 0.0; uniform float on = 1.0; uniform float fat = 1.0; uniform float seed = 0.0; uniform vec3 tone : source_color;
void vertex() { float a = UV.x * 6.28318; float y = UV.y - 0.5; float r = (30.0 + 34.0 * y * y * 4.0) * fat * (1.0 + 0.08 * sin(a * 3.0 + t * 9.0 + y * 7.0)) * on;
	VERTEX = vec3(cos(a) * r, 34.0 + sin(a) * r * 0.9, y * 176.0) * 0.01; NORMAL = normalize(vec3(cos(a), sin(a), 0.0)); }
void fragment() { float a = UV.x * 6.28318 - t * 11.0 + UV.y * 5.0; vec2 q = vec2(cos(a), sin(a));
	float n = n3(vec3(q * 1.6, UV.y * 9.0 + seed)) * 0.5 + n3(vec3(q * 4.4, UV.y * 22.0 + seed)) * 0.32 + n3(vec3(q * 11.0, UV.y * 46.0)) * 0.18;
	float rim = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))); float line = smoothstep(0.46, 0.74, n); float side = smoothstep(0.0, 0.18, UV.y) * smoothstep(1.0, 0.82, UV.y);
	float body = (0.16 + 0.84 * line) * (0.35 + 0.65 * rim) * side * on; ALBEDO = mix(tone * 0.55, vec3(0.92, 0.98, 1.0), line * line) * body; ALPHA = body * 0.42; }
"""
	const GALE := Kit.GLASSY + Kit.NOISE3 + """
uniform float t = 0.0; uniform float on = 0.0; uniform float head = 0.0; uniform vec3 tone : source_color;
void fragment() { float x = UV.x; float n = n3(vec3(x * 7.0 - t * 5.0, UV.y * 15.0 + sin(x * 9.0 - t * 4.0) * 0.8, 1.0)) * 0.6 + n3(vec3(x * 16.0 - t * 12.0, UV.y * 44.0 + sin(x * 7.0) * 1.5, 4.0)) * 0.4;
	float line = smoothstep(0.52, 0.80, n); float side = smoothstep(0.0, 0.2, UV.y) * smoothstep(1.0, 0.8, UV.y) * smoothstep(head, head - 0.10, x) * smoothstep(head - 0.75, head - 0.1, x); ALBEDO = mix(tone, vec3(1.0), line * 0.4) * line * 0.85 * side * on; ALPHA = 0.0; }
"""
	const SNOW := """
void fly(vec4 r, out vec3 spot, out float size, inout vec3 c) { float y = fract(r.y + t * (0.5 + 0.5 * r.z)); float a = r.x * 6.2832 - t * (7.0 + 4.0 * r.w); float w = mix(30.0, 74.0, r.w) ;
	spot = vec3(cos(a) * w - y * 90.0 * r.z, 34.0 + sin(a) * w * 0.8, (r.z - 0.5) * 170.0); spot.y = max(spot.y, 2.0); size = mix(0.8, 3.0, r.w * r.w) * on; c = mix(c, vec3(1.0), 0.4); }
"""
	var _rolls := []
	var _gale := []
	var _snow: MultiMeshInstance3D
	var _cards := []
	var _frost := []
	var _flakes := []
	var _halo: MeshInstance3D
	var _glow: OmniLight3D
	var _mist: MultiMeshInstance3D
	var _shards := []
	var _source: Array


	## `cards`: [{texture, front, at, roll, way}], como en Rule.Plates.

	func _init(forge: Forge, cards: Array, from: Vector2, _color: Color) -> void:
		super(forge, Vector2(525, cards[0]["at"].y), Color(0.50, 0.86, 1.0))
		_source = frame_light(from, tone)
		for c: Dictionary in cards:
			var place: Vector2 = c["at"]
			_cards.append([lie(c["texture"], place, c["roll"]), place, float(c["roll"]), float(c["way"])])
			_frost.append(outline(place, Color(0.7, 0.95, 1.0), Vector2(41, 41), 1.2))
			for i in 12:
				var a := i * TAU / 12 + 0.2 * sin(i * 3.0)
				var long := 9.0 + 7.0 * absf(sin(i * 2.3))
				var spike := f.add(f.tube(2.6, 0.1, long, 5), f.paint(CRYSTAL, {"tone": Color(0.55, 0.88, 1.0)}), Transform3D.IDENTITY, null, false)
				_shards.append([spike, place + Vector2(cos(a), sin(a)) * 40.0, a, _cards.size() - 1, long])
		for i in 3: _rolls.append(skin(48, 26, ROLL, {"tone": tone, "fat": [1.25, 0.9, 0.55][i], "seed": i * 5.0}))
		for i in 2: _gale.append(pane(470, 118, GALE, {"tone": tone}, Transform3D(Basis.IDENTITY, spot(0, 0, 7 + 30 * i))))
		_snow = cubes(SNOW, 190, shades(tone, 0.9), {"power": 0.9})
		_mist = smoke(60, Vector3.ZERO, {"tone": Color(0.62, 0.78, 0.90), "loops": true, "until": 1.25, "life": 0.5, "ring": 34.0, "climb": 10.0, "drift": 44.0, "size": 40.0, "power": 0.30})
		for i in 14: _flakes.append(f.model(["etaqua flake", i % 2], _build_flake.bind(i % 2 == 0), Transform3D.IDENTITY, null, [f.lamp_paint(Color(0.75, 0.95, 1.0), 1.1)]))
		_halo = f.halo(Vector3.ZERO, 230, tone, 0.0)
		_glow = f.lamp(Vector3.ZERO, tone, 0.0, 2.4)
		key(0, 90, 200)


	func _build_flake(n: Node3D, big: bool) -> void:
		for i in 6:
			var b := Basis(Vector3.UP, i * PI / 3)
			f.add(f.box(0.9, 0.7, 9, 0.2), f.slot(0), Transform3D(b, b * Vector3(0, 0, 4.5) * S), n, false)
			for s: float in [-1.0, 1.0]:
				f.add(f.box(0.7, 0.6, 3.6, 0.2), f.slot(0), Transform3D(b * Basis(Vector3.UP, s * 0.9), b * Vector3(s * 1.4, 0, 6.6 if big else 4.6) * S), n, false)


	func pose(t: float) -> void:
		power(swell(t, 0.0, 0.2, 1.4, 1.7))
		var u := smoothstep(0.20, 1.12, t)
		var x := lerpf(-250, 262, u)
		var on := swell(t, 0.12, 0.3, 1.02, 1.2)
		for i in 3:
			_rolls[i].position = spot(x, 0)
			tune(_rolls[i], {"t": now + i * 0.3, "on": on})
		for g: MeshInstance3D in _gale: tune(g, {"t": now, "on": swell(t, 0.18, 0.34, 1.1, 1.4), "head": (x + 235.0) / 470.0})
		_snow.position = spot(x, 0)
		tune(_snow, {"t": now, "on": on})
		_mist.position = spot(x, 0, 2)
		tune(_mist, {"t": t - 0.1})
		dial_frame(_source, swell(t, 0.0, 0.12, 0.6, 1.0))
		for i in _cards.size():
			var one: Array = _cards[i]
			var place: Vector2 = one[1]
			var pass_ := t - _hour(place.x)
			var go := smoothstep(-0.02, 0.26, pass_)
			var c: MeshInstance3D = one[0]
			var lift := sin(go * PI)
			c.transform = Transform3D(Basis(Vector3(0, 0, 1), -0.45 * lift) * Basis(Vector3.UP, -float(one[2]) - PI / 2 * go * float(one[3])), Forge.place(place.x, place.y, 0.4 + 30 * lift))
			tune(c, {"dim": lerpf(f.shade(), 0.95, lift)})
			Forge.dial(_frost[i], 1.0 * swell(pass_, 0.10, 0.2, 0.5, 0.75))
		for s: Array in _shards:
			var age := t - _hour(_cards[s[3]][1].x)
			var grow := land(age, 0.10, 0.26, 0.6) * (1.0 - smoothstep(0.55, 0.78, age))
			var way := Vector3(cos(s[2]), 1.1, sin(s[2])).normalized()
			s[0].visible = grow > 0.02
			s[0].transform = Transform3D(Forge.span(Vector3.ZERO, way).basis.scaled(Vector3.ONE * maxf(grow, 0.01)), Forge.place(s[1].x, s[1].y, 0) + way * float(s[4]) * 0.5 * grow * S)
		for i in _flakes.size():
			var a := now * (3.0 + (i % 4)) + i * 1.3
			var back_ := (i % 5) * 26.0
			_flakes[i].transform = Transform3D((Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.5)).scaled(Vector3.ONE * (0.7 + 0.18 * (i % 4))), spot(x - back_ + 30 * cos(a), sin(i * 2.1) * 66, 30 + 30 * sin(a * 0.7 + i)))
			_flakes[i].visible = on > 0.1
		_halo.position = spot(x, 0, 34)
		Forge.dial(_halo, 0.13 * on)
		_glow.position = spot(x, 0, 70)
		_glow.light_energy = 0.16 * on
		_key.light_energy = 0.45 * on


	func _hour(place_x: float) -> float:
		var want := inverse_lerp(-250, 262, place_x - at.x)
		return lerpf(0.20, 1.12, 0.5 - sin(asin(1.0 - 2.0 * want) / 3.0))
	const CRYSTAL := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 tone : source_color;
void fragment() { vec3 n = normalize(NORMAL); float k = clamp(dot(n, normalize(VIEW)), 0.0, 1.0); float s = pow(clamp(dot(n, normalize(vec3(-0.4, 0.7, 0.5))), 0.0, 1.0), 6.0); ALBEDO = tone * (0.25 + 0.5 * k) + tone * pow(1.0 - k, 2.0) * 0.7 + vec3(1.0) * s * 0.7; }
"""


## Diafragma de acero negro que se cierra sobre la carta; al abrirse, esta boca abajo.
class Darkness extends Kit:
	const HOLD := 1.12                 # abierto otra vez, con la carta ya al reves
	const FREE := 1.30
	const ENDS := 1.75
	const CUES := [[0.05, "card_move"], [0.26, "equip"], [0.58, "card_normal_brake"], [0.86, "card_move"]]
	const MANY := 12
	const MURK := Kit.GLASSY + Kit.NOISE3 + """
uniform float t = 0.0; uniform float on = 0.0; uniform vec3 tone : source_color; varying vec2 p;
void vertex() { p = VERTEX.xz * 100.0; }
void fragment() { float r = length(p); float a = atan(p.y, p.x); float n = n3(vec3(cos(a) * 2.0, sin(a) * 2.0, r * 0.05 + t * 0.9)) * 0.6 + n3(vec3(cos(a) * 6.0, sin(a) * 6.0, r * 0.11 + t * 1.6)) * 0.4;
	float reach = 62.0 + 86.0 * on; float body = smoothstep(reach, 44.0, r + (n - 0.5) * 70.0) * on; float vein = smoothstep(0.06, 0.0, abs(n - 0.5)) * smoothstep(reach, 60.0, r) * on; ALBEDO = tone * vein * 0.42 + tone * 0.02 * body; ALPHA = body * 0.88; }
"""
	const SEAM := Kit.GLASSY + """
uniform vec3 tone : source_color; uniform float power = 0.0; uniform float t = 0.0; varying vec2 p;
void vertex() { p = VERTEX.xz * 100.0; }
void fragment() { float r = length(p); float a = atan(p.y, p.x); float k = fract((a + r * 0.022) / 6.28318 * 12.0) - 0.5; float line = exp(-abs(k) * r * 0.9) ; ALBEDO = (mix(tone, vec3(1.0), line * 0.6) * line * smoothstep(48.0, 20.0, r) + tone * exp(-r * 0.16) * 1.6) * power; ALPHA = 0.0; }
"""
	var _ring: Node3D
	var _blades := []
	var _leds: ShaderMaterial
	var _murk: MeshInstance3D
	var _seam: MeshInstance3D
	var _card: Node3D
	var _fog: MultiMeshInstance3D
	var _halo: MeshInstance3D
	var _glow: OmniLight3D
	var _roll := 0.0
	var _source: Array


	## `cards`: [{texture, front, at, roll, way}], como en Rule.Plates.

	func _init(forge: Forge, cards: Array, from: Vector2, _color: Color) -> void:
		var info: Dictionary = cards[0]
		super(forge, info["at"], Color(0.58, 0.20, 1.0))
		_source = frame_light(from, tone)
		_roll = info["roll"]
		_leds = f.lamp_paint(tone, 1.2)
		_murk = pane(320, 320, MURK, {"tone": tone}, Transform3D(Basis.IDENTITY, spot(0, 0, 0.25)))
		_card = flying(info["texture"], info["front"])
		_ring = f.model(["iris ring"], _build_ring, Transform3D(Basis.IDENTITY, spot()), null, [_leds])
		for i in MANY: _blades.append(f.model(["iris blade", i % 2], _build_blade.bind(i % 2), Transform3D.IDENTITY, null, [_leds]))
		_seam = pane(104, 104, SEAM, {"tone": tone}, Transform3D(Basis.IDENTITY, spot(0, 0, 15.5)))
		_fog = smoke(70, spot(0, 0, 2), {"tone": Color(0.20, 0.10, 0.34), "loops": true, "until": 1.3, "ring": 62.0, "life": 0.8, "climb": 26.0, "drift": 44.0, "size": 52.0, "power": 0.60})
		_halo = f.halo(spot(0, 0, 24), 260, tone, 0.0)
		_glow = f.lamp(spot(0, 0, 50), tone, 0.0, 2.2)
		key(0, 80, 190, 4.6)


	func _build_ring(n: Node3D) -> void:
		f.add(f.frame(Forge.ngon(68, 24), Forge.ngon(51, 24), 0, 9, 3.0), black(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(66, 24), Forge.ngon(56.5, 24), 9, 19, 3.0), steel(), Transform3D.IDENTITY, n)
		f.add(f.frame(Forge.ngon(62.4, 24), Forge.ngon(60.6, 24), 18.7, 19.8, 0.2), f.slot(0), Transform3D.IDENTITY, n, false)
		for i in MANY:
			var a := i * TAU / MANY
			var b := Basis(Vector3.UP, -a)
			put(n, f.box(9, 5, 8, 2), dark(), cos(a) * 61.4, 20, sin(a) * 61.4, b)
			stud(Vector3(cos(a) * 61.4, 22.4, sin(a) * 61.4) * S, 2.2, n)
		for i in 4:
			var a := i * PI / 2 + PI / 4
			put(n, f.box(20, 16, 26, 5), shell(), cos(a) * 71, 8, sin(a) * 71, Basis(Vector3.UP, -a))
			put(n, f.box(1.8, 5, 14, 0.4), f.slot(0), cos(a) * 81.4, 9, sin(a) * 81.4, Basis(Vector3.UP, -a), false)


	## Hoja en media luna; el eje esta en el origen, en el borde del aro, y el centro del aro en -X.
	func _build_blade(n: Node3D, kind: int) -> void:
		var pts := PackedVector2Array()
		var inner := []
		for k in 13:
			var a := lerpf(-0.10, 1.75, k / 12.0)
			pts.append(Vector2(-59 + cos(a) * 59, sin(a) * 59))
			inner.append(Vector2(-59 + cos(a) * lerpf(51, 34, sin(clampf(k / 12.0, 0.0, 1.0) * PI * 0.62)), sin(a) * lerpf(51, 34, sin(clampf(k / 12.0, 0.0, 1.0) * PI * 0.62))))
		inner.reverse()
		for p: Vector2 in inner: pts.append(p)
		f.add(f.prism(pts, 0, 0.9, 0.35, true), f.metal(Color(0.13, 0.12, 0.18) if kind == 0 else Color(0.08, 0.075, 0.12), 0.26, 0.4, 0.9), Transform3D.IDENTITY, n)


	func pose(t: float) -> void:
		var up := land(t, 0.0, 0.22, 0.4) * (1.0 - smoothstep(1.35, 1.65, t))
		power(swell(t, 0.0, 0.2, 1.4, 1.7))
		var shut := smoothstep(0.24, 0.58, t) * (1.0 - smoothstep(0.84, 1.10, t))
		_ring.position = spot(0, 0, lerpf(-26, 0, up))
		_ring.visible = up > 0.01
		for i in MANY:
			var a := i * TAU / MANY
			var pivot := Vector3(cos(a) * 58, lerpf(-18, 9.6, up) + 0.34 * i, sin(a) * 58) * S
			_blades[i].transform = Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.UP, -1.06 * shut) * Basis(Vector3.RIGHT, 0.03), spot() + pivot)
			_blades[i].visible = up > 0.2
		var hidden := t > 0.70
		_card.transform = Transform3D(Basis(Vector3.UP, -_roll) * Basis(Vector3.BACK, PI if hidden else 0.0), spot(0, 0, 0.8))
		bright(_card, 1.0, f.shade())
		var dark_ := swell(t, 0.05, 0.45, 1.0, 1.45)
		tune(_murk, {"t": now, "on": dark_})
		tune(_fog, {"t": t, "power": 0.60 * dark_})
		tune(_seam, {"power": 0.85 * swell(t, 0.52, 0.64, 0.80, 0.95) + 0.5 * swell(t, 0.66, 0.70, 0.71, 0.80), "t": now})
		_leds.set_shader_parameter("power", 0.7 + 0.8 * shut)
		Forge.dial(_halo, 0.14 * dark_ + 0.12 * shut)
		_glow.light_energy = 0.14 * dark_
		_key.light_energy = 0.42 * up
		dial_frame(_source, swell(t, 0.0, 0.1, 0.5, 0.8))


## Reflector de mi lado: el haz recorre la fila rival y cada carta tapada se da la vuelta al alcanzarla.
class Light extends Kit:
	const HOLD := 1.40                 # todas boca arriba; el motor las cambia de verdad
	const FREE := 1.52
	const ENDS := 1.85
	const SWEEP := 205.0               # recorrido del haz a cada lado del centro
	const CUES := [[0.05, "equip"], [0.26, "cursor"], [0.55, "card_move"], [0.95, "card_move"]]
	const BEAM := Kit.GLASSY + Kit.NOISE3 + """
uniform vec3 tone : source_color; uniform float power = 0.0; uniform float t = 0.0; uniform vec3 a; uniform vec3 b; uniform vec2 fat = vec2(13.0, 46.0); varying vec3 way;
void vertex() { vec3 d = normalize(b - a); vec3 x = normalize(cross(d, vec3(0.0, 1.0, 0.0))); vec3 y = cross(x, d); float g = UV.x * 6.28318; float r = mix(fat.x, fat.y, UV.y); vec3 o = x * cos(g) + y * sin(g); VERTEX = (mix(a, b, UV.y) + o * r) * 0.01; NORMAL = o; }
void fragment() { float k = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6); float dust = n3(vec3(FRAGCOORD.xy * 0.02 + t, t * 2.0)); ALBEDO = tone * k * mix(1.0, 0.50, UV.y) * (0.7 + 0.5 * dust) * smoothstep(1.0, 0.82, UV.y) * power; ALPHA = 0.0; }
"""
	const POOL := Kit.GLASSY + """
uniform vec3 tone : source_color; uniform float power = 0.0; varying vec2 p;
void vertex() { p = VERTEX.xz; }
void fragment() { float r = length(UV * 2.0 - 1.0); ALBEDO = tone * (smoothstep(1.0, 0.86, r) * 0.55 + smoothstep(0.05, 0.0, abs(r - 0.93)) * 0.5) * power; ALPHA = 0.0; }
"""
	var _foot: Node3D
	var _yoke: Node3D
	var _head: Node3D
	var _leds: ShaderMaterial
	var _lens: ShaderMaterial
	var _beams := []
	var _pool: MeshInstance3D
	var _cards := []
	var _flare: MeshInstance3D
	var _spot_: OmniLight3D
	var _motes := []
	var _rims := []
	var _source: Array


	## `cards`: [{texture, front, at, roll, way}], como en Rule.Plates.
	## Se ven desde el lado de quien la usa: el foco sale delante de sus magias.
	func _init(forge: Forge, cards: Array, from: Vector2, _color: Color) -> void:
		super(forge, Vector2(525, 408), Color(1.0, 0.90, 0.58))
		_source = frame_light(from, tone)
		_leds = f.lamp_paint(Digital.CYAN, 1.1)
		_lens = f.lamp_paint(tone, 1.0)
		for c: Dictionary in cards:
			var place: Vector2 = c["at"]
			_cards.append([flying(c["front"], c["texture"]), place, float(c["roll"])])
			_rims.append(outline(place, tone, Vector2(40, 30) if absf(sin(float(c["roll"]))) > 0.5 else Vector2(30, 41), 1.2))
			_motes.append(sparks(70, Forge.place(place.x, place.y, 6), {"until": 0.10, "life": 0.55, "reach": 70.0, "spread": 1.0, "tone": tone, "power": 1.3}))
		_foot = f.model(["beacon foot"], _build_foot, Transform3D.IDENTITY, null, [_leds])
		_yoke = f.model(["beacon yoke"], _build_yoke, Transform3D.IDENTITY, null, [_leds])
		_head = f.model(["beacon head"], _build_head, Transform3D.IDENTITY, null, [_leds, _lens])
		for i in 2: _beams.append(skin(40, 12, BEAM, {"tone": tone, "fat": Vector2(16, 47) if i == 0 else Vector2(9, 24)}))
		_pool = pane(104, 104, POOL, {"tone": tone})
		_flare = f.halo(Vector3.ZERO, 120, tone, 0.0)
		_spot_ = f.lamp(Vector3.ZERO, tone, 0.0, 1.8)
		key(0, 90, 200, 4.6)


	func _build_foot(n: Node3D) -> void:
		f.add(f.prism(Forge.ngon(44, 8, PI / 8), 0, 9, 4, true), steel(), Transform3D.IDENTITY, n)
		f.add(f.prism(Forge.ngon(33, 8, PI / 8), 8, 17, 4, true), shell(), Transform3D.IDENTITY, n)
		f.add(f.ring(37, 0.9, 40), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 9.2, 0) * S), n, false)
		f.add(f.tube(22, 22, 5, 28), dark(), Transform3D(Basis.IDENTITY, Vector3(0, 19, 0) * S), n)
		for i in 8:
			var a := i * PI / 4
			put(n, f.box(12, 12, 9, 3), dark(), cos(a) * 41, 6, sin(a) * 41, Basis(Vector3.UP, -a))


	func _build_yoke(n: Node3D) -> void:
		put(n, f.box(84, 9, 26, 4), steel(), 0, 25, 0)
		for s: float in [-1.0, 1.0]:
			put(n, sheet([[-11, 0], [11, 0], [8, 48], [-8, 48]], 8.0, 1.6), shell(), s * 40, 22, 0, UPRIGHT.rotated(Vector3.UP, PI / 2))
			f.add(f.tube(9, 9, 12, 20), dark(), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * 41, 62, 0) * S), n)
			f.add(f.ring(7.4, 0.8, 24), f.slot(0), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * 47.4, 62, 0) * S), n, false)


	## Cañon de luz: la lente mira a -Z.
	func _build_head(n: Node3D) -> void:
		var q := Basis(Vector3.RIGHT, -PI / 2)
		f.add(f.tube(25, 32, 46, 32), shell(), Transform3D(q, Vector3(0, 0, -6) * S), n)
		f.add(f.tube(33.6, 33.6, 9, 32), steel(), Transform3D(q, Vector3(0, 0, -29) * S), n)
		f.add(f.ring(31, 2.6, 40), dark(), Transform3D(q, Vector3(0, 0, -34) * S), n)
		f.add(f.tube(29, 29, 1.2, 36), f.slot(1), Transform3D(q, Vector3(0, 0, -34) * S), n, false)
		f.add(f.tube(14, 25, 14, 28), dark(), Transform3D(q, Vector3(0, 0, 23) * S), n)
		for i in 5: f.add(f.ring(26.4 - i * 0.4, 1.5, 36), dark(), Transform3D(q, Vector3(0, 0, 16 - i * 5) * S), n)
		for i in 4:
			var a := i * PI / 2 + PI / 4
			put(n, f.box(8, 8, 42, 2), steel(), cos(a) * 30, sin(a) * 30, -8, Basis(Vector3.BACK, a))
			put(n, f.box(1.6, 3, 30, 0.4), f.slot(0), cos(a) * 34.6, sin(a) * 34.6, -8, Basis(Vector3.BACK, a), false)


	func pose(t: float) -> void:
		var up := land(t, 0.0, 0.24, 0.4) * (1.0 - smoothstep(1.45, 1.75, t))
		power(swell(t, 0.0, 0.2, 1.5, 1.8))
		var drop := lerpf(-110, 0, up)
		var see := up > 0.02
		var x := lerpf(-SWEEP, SWEEP, smoothstep(0.30, 1.22, t))
		var target := spot(x, -160, 0)
		_foot.position = spot(0, 0, drop)
		var pivot := spot(0, 0, 62 + drop)
		var d := target - pivot
		var yaw := atan2(-d.x, -d.z)
		var tilt := atan2(d.y, Vector2(d.x, d.z).length())
		_yoke.transform = Transform3D(Basis(Vector3.UP, yaw), spot(0, 0, drop))
		_head.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt), pivot)
		for q: Node3D in [_foot, _yoke, _head]: q.visible = see
		var on := swell(t, 0.24, 0.30, 1.30, 1.45)
		var lens := pivot + _head.basis * Vector3(0, 0, -36) * S
		for i in 2: tune(_beams[i], {"a": lens / S, "b": target / S, "t": now, "power": [0.62, 0.80][i] * on})
		_pool.transform = Transform3D(Basis.from_scale(Vector3(1.0, 1, 0.92)), target + Vector3(0, 1.2, 0) * S)
		tune(_pool, {"power": 0.50 * on})
		_flare.position = lens
		Forge.dial(_flare, 0.8 * on)
		_lens.set_shader_parameter("power", 0.3 + 2.2 * on)
		_spot_.position = target + Vector3(0, 50, 20) * S
		_spot_.light_energy = 0.30 * on
		dial_frame(_source, swell(t, 0.0, 0.12, 0.6, 1.0))
		for i in _cards.size():
			var place: Vector2 = _cards[i][1]
			var hour := lerpf(0.30, 1.22, 0.5 - sin(asin(1.0 - 2.0 * inverse_lerp(-SWEEP, SWEEP, place.x - at.x)) / 3.0))
			var go := smoothstep(-0.06, 0.20, t - hour)
			var c: Node3D = _cards[i][0]
			c.transform = Transform3D(Basis(Vector3.RIGHT, -PI * (1.0 - go)) * Basis(Vector3.UP, -float(_cards[i][2])), Forge.place(place.x, place.y, 0.8 + 34 * sin(go * PI)))
			var lit := swell(absf(place.x - at.x - x), -1.0, 0.0, 26.0, 62.0) * on
			bright(c, 1.0, lerpf(f.shade(), 1.15, lit))
			Forge.dial(_rims[i], 1.0 * swell(t - hour, 0.0, 0.1, 0.4, 0.8))
			tune(_motes[i], {"t": t - hour - 0.04})
		_key.light_energy = 0.42 * up
