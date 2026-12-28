extends RefCounted
## Equipos de Kaiba con su propio objeto (Pen de Kaiba, K31): los de los anillos llevan dentro lo que es la carta
## (mascara, iman, joya, libro, alas, colgante, luna, cristal o esfera); los gatos de Megamorph estiran o encogen
## al monstruo, y Metalmorph lo baña en metal. Los demas, en duel_machines_equip_kaiba.gd. Los monta
## duel_spell_families_kaiba.gd.

const Kit := preload("res://scenes/duel/duel_magic_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Equip := preload("res://scenes/duel/duel_machines_equip_kaiba.gd")
const S := Forge.S

## Objeto de cada equipo de los anillos.
const RELICS := {320: "mask", 1058: "magnet", 314: "jewel", 322: "book", 326: "wing", 310: "pendant", 318: "moon", 321: "crystal", 302: "orb"}
const MEGAMORPH := 656
const METALMORPH := 657
## Sonidos de las que no son anillos: [parte del tramo, sonido], como Equip.CUES.
const CUES := {656: [[0.02, "card_move"], [0.36, "card_normal_brake"], [0.88, "equip"]], 657: [[0.02, "card_move"], [0.42, "card_open"], [0.88, "equip"]]}


## La maquina de esa carta, o null si lleva otra. `victim`: [textura, giro] del monstruo.
static func make(card: int, forge: Forge, place: Vector2, color: Color, lying: bool, from: Vector2, victim: Array) -> Equip.Gear:
	match card:
		MEGAMORPH: return Mega.new(forge, place, color, lying, from, victim[0], victim[1])
		METALMORPH: return Metal.new(forge, place, color, lying, from, victim[0], victim[1])
	return Relic.new(forge, place, color, lying, from, RELICS[card]) if RELICS.has(card) else null


class Mega extends Equip.Gear:
	const GRID := Kit.GLASSY + """
uniform vec3 tone : source_color; uniform float on = 0.0; uniform float t = 0.0; uniform float way = 1.0; uniform vec2 half_ = vec2(25.0, 36.0); varying vec2 p;
void vertex() { p = VERTEX.xz * 100.0; }
void fragment() { vec2 g = abs(fract(p / 9.0 + 0.5) - 0.5) * 9.0; float grid = smoothstep(0.6, 0.15, min(g.x, g.y)); float r = max(abs(p.x) / half_.x, abs(p.y) / half_.y); float run = pow(fract(r * 2.2 - t * 1.6 * way), 4.0); float fade = smoothstep(84.0, 50.0, max(abs(p.x), abs(p.y) * 0.86)); ALBEDO = tone * (grid * 0.16 + run * 0.34 * step(1.0, r)) * fade * on; ALPHA = 0.35 * fade * on * step(1.0, r); }
"""
	const GROWN := 1.5
	const SHRUNK := 0.66
	var _card: Node3D
	var _jacks := []
	var _rails := []
	var _grid: MeshInstance3D
	var _frames := []
	var _arrows := []
	var _beams := []
	var _spark: MultiMeshInstance3D
	var _halo: MeshInstance3D
	var _glow: OmniLight3D
	var _rise: MultiMeshInstance3D
	var _roll := 0.0


	## `texture`: el monstruo, que los gatos estiran (o encogen, si la carta le quita).
	func _init(forge: Forge, place: Vector2, _color: Color, lying: bool, from: Vector2, texture: Texture2D, back: float) -> void:
		super(forge, place, Color(1.0, 0.74, 0.22), lying, from)
		hit = 0.42
		_roll = back
		_card = flying(texture)
		_grid = pane(200, 200, GRID, {"tone": tone}, Transform3D(Basis.IDENTITY, spot(0, 0, 0.5)))
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				var way := Vector2(sx * half.x, sz * half.y).normalized()
				var turn := Basis(Vector3.UP, atan2(way.x, way.y))
				_rails.append(f.model(["mega rail"], _build_rail, Transform3D(turn, spot(way.x * 40, way.y * 40, 0)), null, [_leds]))
				_jacks.append([f.model(["mega jack"], _build_jack, Transform3D.IDENTITY, null, [_leds]), Vector2(sx, sz), turn])
		for i in 3: _frames.append(outline(at, tone, half + Vector2(2, 2), 1.0))
		for i in 4:
			_arrows.append(f.add(f.prism(PackedVector2Array([Vector2(-10, 0), Vector2(0, 8), Vector2(10, 0), Vector2(10, 5), Vector2(0, 13), Vector2(-10, 5)]), 0, 1.0, 0.1, true), f.ray_paint(tone), Transform3D.IDENTITY, null, false))
			_beams.append(laser(0.8, tone))
		_spark = sparks(130, spot(0, 0, 8), {"until": 0.10, "life": 0.5, "reach": 110.0, "spread": 1.1, "tone": tone, "power": 1.5})
		_halo = f.halo(spot(0, 0, 10), 260, tone, 0.0)
		_glow = f.lamp(spot(0, 0, 70), tone, 0.0, 2.2)
		_rise = cubes(RISE, 100, shades(tone), {"shape": Vector3(half.x + 19, half.y + 24, 80), "power": 0.9}, spot())


	func tell(sum: int, go: float) -> void:
		if _told >= 0.0 or sum == 0: return
		super(sum, go)
		if not _bad: return
		for item: GeometryInstance3D in _frames + _arrows + _beams + [_grid, _spark, _halo]: tune(item, {"tone": RED})
		_leds.set_shader_parameter("tone", RED)
		_glow.light_color = RED


	func _build_rail(n: Node3D) -> void:
		put(n, f.box(15, 5, 62, 3), steel(), 0, 2.5, 26)
		put(n, f.box(5, 1.6, 54, 0.5), black(), 0, 5.4, 26)
		for i in 7: put(n, f.box(11, 1.4, 1.6, 0.3), f.slot(0), 0, 5.6, 2 + i * 8, Basis.IDENTITY, false)
		put(n, f.box(20, 9, 9, 3), dark(), 0, 4.5, 58)


	## Mordaza: agarra la esquina en el origen; el cuerpo, hacia +Z.
	func _build_jack(n: Node3D) -> void:
		put(n, f.box(22, 15, 22, 5), shell(), 0, 8, 17)
		put(n, f.box(15, 5, 14, 3), steel(), 0, 17, 17)
		put(n, f.box(19, 3, 13, 1.6), chrome(), 0, 8.4, 0)
		put(n, f.box(19, 3, 13, 1.6), dark(), 0, 1.6, 0)
		f.add(f.ring(5.2, 1.0, 22), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 20, 17) * S), n, false)
		for s: float in [-1.0, 1.0]:
			f.add(f.tube(2.4, 2.4, 16, 14), chrome(), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(s * 7, 5, 4) * S), n)
			put(n, f.box(1.6, 5, 12, 0.4), f.slot(0), s * 11.6, 9, 17, Basis.IDENTITY, false)


	func _work(t: float, late: float, up: float) -> void:
		var goal := SHRUNK if _bad else GROWN
		var since := late - _told if _told >= 0.0 else -1.0
		var size := lerpf(1.0, goal, land(since, 0.0, 0.34, 0.35)) if since < 0.62 else lerpf(goal, 1.0, smoothstep(0.62, 0.84, since))
		var on := swell(t, 0.24, hit, hit + 0.86, hit + 1.1)
		_card.transform = Transform3D(Basis(Vector3.UP, -_roll) * Basis.from_scale(Vector3(size, 1, size)), spot(0, 0, 0.7 + 7 * up))
		_card.visible = up > 0.02
		bright(_card, 1.0, lerpf(f.shade(), 1.0, on))
		var edge := half * size
		tune(_grid, {"on": on, "t": now, "half_": edge, "way": -1.0 if _bad else 1.0})
		for r: Node3D in _rails:
			r.position.y = lerpf(-10, 0, up) * S
			r.visible = up > 0.02
		var bite := smoothstep(0.18, 0.36, t)
		var q := []
		for i in 4:
			var s: Vector2 = _jacks[i][1]
			var corner := Vector2(s.x * (edge.x - 2), s.y * (edge.y - 2)) + Vector2(s.x * half.x, s.y * half.y).normalized() * lerpf(26, 0, bite)
			_jacks[i][0].transform = Transform3D(_jacks[i][2], spot(corner.x, corner.y, lerpf(-26, 1.6, up)))
			_jacks[i][0].visible = up > 0.02
			q.append(spot(s.x * edge.x, s.y * edge.y, 9))
		for i in 4:
			stretch(_beams[i], q[[0, 1, 3, 2][i]], q[[1, 3, 2, 0][i]])
			Forge.dial(_beams[i], 1.2 * on)
		var told := on * smoothstep(0.0, 0.1, since)
		for i in 3:
			var u := fposmod(t * 1.8 + i / 3.0, 1.0)
			var k := lerpf(1.7, 0.7, u) if _bad else lerpf(1.0, 1.75, u)
			_frames[i].scale = Vector3(k, 1, k)
			_frames[i].position = spot(0, 0, 9 + i)
			Forge.dial(_frames[i], 0.8 * told * sin(u * PI))
		for i in 4:
			var way: Vector2 = [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][i]
			var far := (edge.y if i % 2 == 0 else edge.x) + 9 + 5 * absf(sin(now * 6.0)) + (13 if _bad else 0)
			_arrows[i].transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.y) + (PI if _bad else 0.0)), spot(way.x * far, way.y * far, 8))
			Forge.dial(_arrows[i], 1.3 * told)
		tune(_spark, {"t": since - 0.28})
		tune(_rise, {"t": now, "on": on})
		Forge.dial(_halo, 0.12 * on)
		_glow.light_energy = 0.10 * on
		_leds.set_shader_parameter("power", 0.7 + 0.6 * on)
		_white.light_energy = 0.55 * up


class Metal extends Equip.Gear:
	const ENV := """
vec3 env(vec3 r) { float y = r.y; vec3 sky = mix(vec3(0.42, 0.52, 0.68), vec3(1.0, 1.0, 1.05), smoothstep(0.10, 0.75, y)); vec3 low = mix(vec3(0.015, 0.02, 0.035), vec3(0.30, 0.36, 0.45), smoothstep(-0.9, -0.05, y)); return mix(low, sky, smoothstep(-0.03, 0.05, y)) + vec3(0.35) * smoothstep(0.05, 0.0, abs(r.x - 0.45)) + vec3(0.10, 0.16, 0.26) * smoothstep(0.3, 0.0, abs(r.x + 0.5)); }
"""
	const COAT := "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled;\n" + Kit.NOISE3 + ENV + """
uniform sampler2D art : source_color, filter_linear_mipmap, repeat_disable; uniform float front = 0.0; uniform float set_ = 0.0; uniform float t = 0.0; uniform float dim = 1.0;
float lum(vec2 u) { return dot(texture(art, u).rgb, vec3(0.3, 0.6, 0.1)); }
float skin(vec2 u) { return n3(vec3(u * vec2(5.0, 7.0), t * 0.9)) * 0.7 + n3(vec3(u * vec2(9.0, 13.0), t * 1.5)) * 0.2; }
void fragment() { vec2 u = UV; float edge = front * 1.35 - u.y + 0.16 * (n3(vec3(u.x * 6.0, 0.0, 1.0)) - 0.5) + 0.05 * sin(u.x * 30.0); vec3 paper = texture(art, u).rgb * dim; vec2 e = vec2(0.012, 0.009);
	float wet = 1.0 - set_; float hx = mix((lum(u + vec2(e.x, 0.0)) - lum(u - vec2(e.x, 0.0))) * 2.6, (skin(u + vec2(0.05, 0.0)) - skin(u - vec2(0.05, 0.0))) * 1.5, wet); float hy = mix((lum(u + vec2(0.0, e.y)) - lum(u - vec2(0.0, e.y))) * 2.6, (skin(u + vec2(0.0, 0.04)) - skin(u - vec2(0.0, 0.04))) * 1.5, wet);
	float lip = smoothstep(0.10, 0.0, edge) * wet; hy -= lip * 1.6; vec3 n = normalize(vec3(-hx, hy, 1.0)); vec3 r = reflect(vec3(0.0, 0.25, -0.97), n); vec3 c = env(normalize(r + vec3(0.0, (0.5 - u.y) * 0.7, 0.0))); c = mix(c, c * (0.45 + 0.75 * lum(u)), set_); float s = u.x * 0.7 + u.y - fract(t * 0.6) * 3.0 + 0.6; c += vec3(1.0) * smoothstep(0.08, 0.0, abs(s)) * 0.5 * set_;
	ALBEDO = mix(paper, c, smoothstep(0.0, 0.012, edge)); }
"""
	const POUR := "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled;\n" + Kit.NOISE3 + ENV + """
uniform float t = 0.0; uniform float head = 0.0; uniform float tail = 0.0; uniform float calm = 0.5; varying vec3 w;
void vertex() { VERTEX += NORMAL * 0.010 * (n3(vec3(UV.x * 9.0 - t * 14.0, UV.y * 6.0, 2.0)) - 0.4) * 2.0; }
void fragment() { if (UV.x > head || UV.x < tail) discard; vec3 n = normalize(NORMAL + calm * vec3(n3(vec3(UV.x * 16.0 - t * 18.0, UV.y * 9.0, 0.0)) - 0.5, n3(vec3(UV.x * 13.0 - t * 12.0, UV.y * 11.0, 5.0)) - 0.5, 0.0)); vec3 r = reflect(-normalize(VIEW), n); ALBEDO = env(normalize(r + vec3(0.0, 0.30 * step(calm, 0.6), 0.0))); }
"""
	const PUDDLE := Kit.GLASSY + Kit.NOISE3 + ENV + """
uniform float on = 0.0; uniform float t = 0.0; varying vec2 p;
void vertex() { p = VERTEX.xz * 100.0; }
float blob(vec2 q) { vec2 a = max(abs(q) - vec2(24.0, 35.0), 0.0); return 17.0 * on * (0.55 + 0.9 * n3(vec3(q * 0.06, 3.0))) - length(a); }
void fragment() { float d = blob(p); vec2 e = vec2(1.6, 0.0); vec2 g = vec2(blob(p + e.xy) - blob(p - e.xy), blob(p + e.yx) - blob(p - e.yx)); float rim = smoothstep(7.0, 0.0, d); vec3 n = normalize(vec3(-g.x * rim, g.y * rim * -1.0, 1.4)); vec3 c = env(reflect(vec3(0.0, 0.3, -0.95), normalize(n + vec3(0.12 * (n3(vec3(p * 0.09, t)) - 0.5))))); float a = smoothstep(0.0, 1.0, d) * step(0.01, on); ALBEDO = c * a * 0.8; ALPHA = a; }
"""
	var _ladle: Node3D
	var _stand: Node3D
	var _coat: MeshInstance3D
	var _pour: MeshInstance3D
	var _pool: MeshInstance3D
	var _surface: MeshInstance3D
	var _drops: MultiMeshInstance3D
	var _glow: OmniLight3D
	var _roll := 0.0
	var _ring: MeshInstance3D
	var _steam: MultiMeshInstance3D


	func _init(forge: Forge, place: Vector2, _color: Color, lying: bool, from: Vector2, texture: Texture2D, back: float) -> void:
		super(forge, place, Color(0.62, 0.86, 1.0), lying, from)
		hit = 0.84
		_roll = back
		_leds.set_shader_parameter("tone", Color(0.35, 0.80, 1.0))
		_coat = pane(51, 73, COAT, {"art": texture})
		_pool = pane(130, 130, PUDDLE, {}, Transform3D(Basis(Vector3.UP, -_roll), spot(0, 0, 0.9)))
		_stand = f.model(["ladle stand"], _build_stand, Transform3D.IDENTITY, null, [_leds])
		_ladle = f.model(["ladle"], _build_ladle, Transform3D.IDENTITY, null, [_leds])
		_surface = f.add(f.tube(25, 25, 0.8, 32), f.paint(POUR, {"head": 9.0, "calm": 1.3}), Transform3D.IDENTITY, null, false)
		var pts := []
		for k in 30:
			var u := k / 29.0
			pts.append(spot(0, lerpf(-66, -half.y * 0.8, sqrt(u)), lerpf(82, 2, u * u)))
		_pour = f.add(Forge.hose(pts, 6.0, 16), f.paint(POUR), Transform3D.IDENTITY, null, false)
		_drops = _swarm(ball(1.0, 10), 60, f.paint(DROPS), [Color.WHITE], [], null, spot(0, -half.y * 0.8, 3))
		_steam = smoke(40, spot(0, 0, 2), {"tone": Color(0.66, 0.76, 0.86), "loops": true, "until": 0.9, "ring": 34.0, "life": 0.7, "climb": 34.0, "drift": 20.0, "size": 34.0, "power": 0.20})
		_ring = outline(at, tone, half + Vector2(8, 8), 1.6)
		_glow = f.lamp(spot(0, 0, 60), tone, 0.0, 2.0)


	## Salpicaduras de metal.
	const DROPS := "shader_type spatial;\nrender_mode unshaded, shadows_disabled;\n" + ENV + """
uniform float t = -1.0;
float h(float p) { return fract(sin(p * 91.7) * 43758.5453); }
void vertex() { float id = float(INSTANCE_ID); float life = 0.34 + 0.2 * h(id); float n = t / life + h(id + 1.0); float u = fract(n); float k = floor(n) * 7.0; float a = h(id + 2.0 + k) * 6.2832; float far = (14.0 + 34.0 * h(id + 3.0 + k)) * u; VERTEX = (VERTEX * 100.0 * (0.8 + 1.7 * h(id + 4.0)) * step(0.0, t) * step(t, 0.62) + vec3(cos(a) * far, (26.0 + 40.0 * h(id + 5.0)) * 2.4 * u * (1.0 - u), sin(a) * far)) * 0.01; }
void fragment() { ALBEDO = env(reflect(-normalize(VIEW), normalize(NORMAL))); }
"""


	func _build_stand(n: Node3D) -> void:
		for s: float in [-1.0, 1.0]:
			put(n, f.box(20, 10, 34, 5), steel(), s * 48, 5, 0)
			f.add(sheet([[-9, 0], [9, 0], [5.4, 92], [-5.4, 92]], 9.0, 1.8), shell(), Transform3D(UPRIGHT.rotated(Vector3.UP, PI / 2), Vector3(s * 48, 8, 0) * S), n)
			f.add(f.tube(9.4, 9.4, 14, 22), dark(), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * 48, 98, 0) * S), n)
			f.add(f.ring(6.6, 1.0, 24), f.slot(0), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * 55.4, 98, 0) * S), n, false)
			put(n, f.box(2, 56, 3, 0.5), f.slot(0), s * 53.4, 46, 0, Basis.IDENTITY, false)


	## Cuchara: el eje pasa por el origen a lo ancho; vierte hacia +Z.
	func _build_ladle(n: Node3D) -> void:
		f.add(f.tube(22, 30, 38, 32), steel(), Transform3D(Basis.IDENTITY, Vector3(0, -12, 0) * S), n)
		f.add(f.ring(29.6, 2.6, 40), shell(), Transform3D(Basis.IDENTITY, Vector3(0, 7, 0) * S), n)
		f.add(f.ring(27.0, 2.2, 40), dark(), Transform3D(Basis.IDENTITY, Vector3(0, -8, 0) * S), n)
		f.add(f.ring(30.6, 0.8, 44), f.slot(0), Transform3D(Basis.IDENTITY, Vector3(0, 0, 0) * S), n, false)
		f.add(f.prism(PackedVector2Array([Vector2(-10, 24), Vector2(10, 24), Vector2(6, 38), Vector2(-6, 38)]), 1, 7, 1.4, true), shell(), Transform3D.IDENTITY, n)
		for s: float in [-1.0, 1.0]: f.add(f.tube(5.4, 5.4, 18, 18), chrome(), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(s * 36, 0, 0) * S), n)
		for i in 8:
			var a := i * PI / 4 + PI / 8
			put(n, f.box(4, 26, 6, 1.4), dark(), cos(a) * 27, -14, sin(a) * 27, Basis(Vector3.UP, -a) * Basis(Vector3.BACK, -0.2))


	func _work(t: float, late: float, up: float) -> void:
		var here := land(t, 0.0, 0.22, 0.3) * (1.0 - smoothstep(1.02, 1.24, t))
		var drop := lerpf(-130, 0, here)
		var tip := smoothstep(0.20, 0.36, t) * (1.0 - smoothstep(0.76, 0.92, t))
		_stand.position = spot(0, -92, drop)
		var lean := Basis(Vector3.RIGHT, 0.95 * tip)
		_ladle.transform = Transform3D(lean, spot(0, -92, 98 + drop))
		_surface.transform = Transform3D(lean, spot(0, -92, 98 + drop) + lean * Vector3(0, 8.4, 0) * S)
		for q: Node3D in [_stand, _ladle, _surface]: q.visible = here > 0.02
		tune(_surface, {"t": now, "tail": -1.0})
		tune(_pour, {"t": now, "head": smoothstep(0.30, 0.42, t) * 1.01, "tail": smoothstep(0.76, 0.92, t)})
		_pour.visible = t > 0.30 and t < 0.92
		# Lo que se queda cuajado es la carta; al final vuelve a verse la de la mesa.
		tune(_coat, {"front": smoothstep(0.40, 0.80, t), "set_": smoothstep(0.84, 1.02, t), "t": now, "dim": f.shade()})
		_coat.visible = t > 0.39 and late < 0.95
		_coat.transform = Transform3D(Basis(Vector3.UP, -_roll), spot(0, 0, 1.6 + 5 * sin(clampf((t - 0.9) / 0.4, 0, 1) * PI)))
		tune(_pool, {"on": smoothstep(0.42, 0.74, t) * (1.0 - smoothstep(0.84, 1.02, t)), "t": now})
		tune(_drops, {"t": t - 0.42 if t > 0.42 else -1.0})
		tune(_steam, {"t": t - 0.5})
		Forge.dial(_ring, 1.5 * swell(t, 0.94, 1.02, 1.2, 1.45))
		_ring.scale = Vector3.ONE * lerpf(0.95, 1.25, smoothstep(0.94, 1.4, t))
		_glow.light_energy = 0.10 * swell(t, 0.3, 0.5, 1.2, 1.5)
		_white.light_energy = 0.55 * up


class Relic extends Equip.Orbit:


	## Piedra tallada: luz por facetas, borde encendido y un brillo.
	const GEM := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 tone : source_color; uniform float power = 1.0; uniform float t = 0.0;
void fragment() { vec3 n = normalize(NORMAL); vec3 v = normalize(VIEW); float k = clamp(dot(n, v), 0.0, 1.0); vec3 r = reflect(-v, n);
	float a = pow(clamp(dot(r, normalize(vec3(-0.35, 0.8, 0.45))), 0.0, 1.0), 10.0); float b = pow(clamp(dot(r, normalize(vec3(0.7, 0.3, 0.6))), 0.0, 1.0), 16.0); float deep = 0.5 + 0.5 * sin(dot(n, vec3(5.0, 9.0, 3.0)) * 2.0 + t);
	ALBEDO = (tone * (0.10 + 0.30 * deep + 0.55 * pow(1.0 - k, 2.0)) + mix(tone, vec3(1.0), 0.75) * a * 1.1 + vec3(1.0) * b * 0.8) * power; }
"""
	const ORB := "shader_type spatial;\nrender_mode unshaded, shadows_disabled;\n" + """
uniform vec3 tone : source_color; uniform float t = 0.0; varying vec3 q;
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float n3(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y), mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z); }
void vertex() { q = normalize(VERTEX); }
void fragment() { float n = n3(q * 3.0 + vec3(t * 1.4, 0.0, t)) * 0.6 + n3(q * 7.0 - vec3(0.0, t * 2.0, 0.0)) * 0.4; float k = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	ALBEDO = vec3(0.012, 0.008, 0.03) + tone * (smoothstep(0.05, 0.0, abs(n - 0.5)) * 1.1 + pow(1.0 - k, 3.0) * 1.8) + vec3(1.0) * smoothstep(0.018, 0.0, abs(n - 0.5)) * 0.5; }
"""
	const FLAME := "shader_type spatial;\nrender_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;\n" + """
uniform vec3 tone : source_color; uniform float t = 0.0; uniform float power = 1.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment() { vec2 p = UV * 2.0 - 1.0; float r = length(p); float a = atan(p.y, p.x); float w = n(vec2(cos(a) * 3.0 + 9.0, sin(a) * 3.0 + r * 5.0 - t * 5.0)) * 0.6 + n(vec2(cos(a) * 8.0, sin(a) * 8.0 + r * 9.0 - t * 9.0)) * 0.4;
	float f = smoothstep(0.42 + w * 0.62, 0.40, r) * smoothstep(0.30, 0.42, r); ALBEDO = mix(tone, vec3(1.0), f * f * 0.35) * f * power; ALPHA = f * 0.35; }
"""
	var _thing: Node3D
	var _lean := -1.0
	var _big := 1.22
	var _extra := []


	func _init(forge: Forge, place: Vector2, color: Color, lying: bool, from: Vector2, shape: String) -> void:
		super(forge, place, color, lying, from)
		_thing = f.hub()
		match shape:
			"mask": _mask(_thing)
			"magnet": _magnet(_thing)
			"jewel": _jewel(_thing)
			"book": _book(_thing)
			"wing": _wing(_thing)
			"pendant": _pendant(_thing)
			"moon": _moon(_thing)
			"crystal": _crystal(_thing)
			"orb": _orb(_thing)
		if shape == "book": _lean = 0.30


	func _work(t: float, late: float, up: float) -> void:
		super(t, late, up)
		_core.visible = false
		_skin.visible = false
		_thing.position = _rings[0].position
		_thing.basis = Basis(Vector3.RIGHT, _lean).scaled(Vector3.ONE * _big) * Basis(Vector3.UP, 0.30 * sin(t * 2.0))
		_rings[2].visible = false
		_leds.set_shader_parameter("power", 0.75)
		_rings[1].transform = Transform3D((Basis(Vector3.BACK, 0.55 + 0.3 * sin(t * 2.0)) * Basis(Vector3.RIGHT, 0.75) * Basis(Vector3.UP, t * 3.4)).scaled(Vector3.ONE * 1.12), _thing.position)
		_thing.visible = up > 0.03
		for e: MeshInstance3D in _extra: tune(e, {"t": t * 2.0})
		for i in 3: tune(_bolts[i], {"power": 0.0})
		for i in range(3, 6): tune(_bolts[i], {"power": 0.45 * smoothstep(0.6, 0.7, t)})
		Forge.dial(_halo, 0.13 * up)
		_glow.position += Vector3(-0.2, 0.3, 0.5)
		_glow.light_energy = 0.05 * up
		_white.position = spot(-20, 40, 170)
		_white.light_energy = 0.52 * up


	func _metal(color: Color, rough := 0.24) -> ShaderMaterial: return f.metal(color, rough, 0.35, 0.85)


	func _gold() -> ShaderMaterial: return _metal(Color(1.0, 0.72, 0.22), 0.22)


	func _gem(color: Color, power_ := 1.0) -> ShaderMaterial: return f.paint(GEM, {"tone": color, "power": power_})


	## Tallado de caras planas: perfil [[radio, altura]...] de abajo arriba y `sides` caras por vuelta.
	func _cut(sides: int, profile: Array, twist := 0.0, flat := 1.0) -> Mesh:
		var tool := Forge._start()
		var loops := []
		for i in profile.size():
			var loop := []
			for k in sides:
				var a := TAU * (k + (i % 2) * twist) / sides
				loop.append(Vector3(cos(a) * float(profile[i][0]), float(profile[i][1]), sin(a) * float(profile[i][0]) * flat) * S)
			loops.append(loop)
		for i in profile.size() - 1:
			for k in sides:
				var j := (k + 1) % sides
				var a: Vector3 = loops[i][k]
				var b: Vector3 = loops[i][j]
				var c: Vector3 = loops[i + 1][k]
				var d: Vector3 = loops[i + 1][j]
				for q: Array in ([[a, b, c], [b, d, c]] if twist > 0.0 else [[a, b, d, c]]):
					var own: Vector3 = (q[2] - q[0]).cross(q[1] - q[0])
					if own.length() < 0.0000001: own = (q[-1] - q[0]).cross(q[2] - q[1])
					var way: Vector3 = (a + b + c + d) * Vector3(1, 0, 1) + Vector3(0, (float(profile[i][1]) + float(profile[i + 1][1])) * 0.02 * S, 0)
					if own.dot(way) < 0.0: own = -own
					Forge.face(tool, q, own.normalized())
		return tool.commit()


	## Mascara de demonio: cuernos, ojos encendidos y colmillos.
	func _mask(n: Node3D) -> void:
		var skin_ := f.metal(Color(0.30, 0.20, 0.36), 0.55, 0.6, 0.6)
		var bone := _metal(Color(0.86, 0.82, 0.76), 0.4)
		var eyes := f.glow(Color(1.0, 0.20, 0.50), 2.2)
		for s: float in [-1.0, 1.0]:
			f.add(sheet([[0, -24], [s * 7, -19], [s * 13, -6], [s * 17, 6], [s * 15, 16], [s * 6, 19], [0, 15]] if s > 0 else [[0, 15], [-6, 19], [-15, 16], [-17, 6], [-13, -6], [-7, -19], [0, -24]], 7.0, 2.6), skin_, Transform3D(Basis(Vector3.UP, s * 0.42) * UPRIGHT, Vector3(0, 0, 2) * S), n)
			f.add(sheet([[s * 1, 9], [s * 16, 17], [s * 18, 12], [s * 3, 3]] if s > 0 else [[-3, 3], [-18, 12], [-16, 17], [-1, 9]], 4.0, 1.0), dark(), Transform3D(Basis(Vector3.UP, s * 0.42) * UPRIGHT, Vector3(0, 0, 6.4) * S), n)
			f.add(sheet([[s * 4, 2], [s * 12.6, 7], [s * 10, 1.4]] if s > 0 else [[-10, 1.4], [-12.6, 7], [-4, 2]], 1.6, 0.2), eyes, Transform3D(Basis(Vector3.UP, s * 0.42) * UPRIGHT, Vector3(0, 0, 6.6) * S), n, false)
			var horn := []
			for k in 15:
				var u := k / 14.0
				horn.append(Vector3(s * (11 + 17 * sin(u * 2.0)), 14 + 25 * u, 1 - 9 * sin(u * 1.6)) * S)
			for k in 13:
				f.add(f.tube(4.6 * (1.0 - k / 13.5), 4.6 * (1.0 - (k + 1) / 13.5), (horn[k + 1] - horn[k]).length() / S + 0.4, 12), bone if k % 2 == 0 else dark(), Forge.span(horn[k], horn[k + 1]), n)
			f.add(f.tube(0.2, 2.0, 12, 10), bone, Transform3D(Basis(Vector3.BACK, s * 0.10), Vector3(s * 6, -18, 8) * S), n)
		f.add(sheet([[-8, -10], [8, -10], [5, -13], [-5, -13]], 3.0, 0.6), black(), Transform3D(UPRIGHT, Vector3(0, 0, 7) * S), n)
		f.add(_cut(6, [[0.1, -5], [3.4, 0], [0.1, 6]], 0.0, 0.6), _gem(tone, 1.4), Transform3D(Basis.IDENTITY, Vector3(0, 15, 7) * S), n)


	func _magnet(n: Node3D) -> void:
		var curve := func(from: float, to: float) -> Array:
			var out := []
			for k in 25:
				var u := lerpf(from, to, k / 24.0)
				if absf(u) <= 1.0: out.append(Vector3(sin(u * PI / 2) * 14, 6 + cos(u * PI / 2) * 14, 0) * S)
				else: out.append(Vector3(signf(u) * 14, 6 - (absf(u) - 1.0) * 24, 0) * S)
			return out
		for part: Array in [[-1.55, 0.0, _metal(Color(0.85, 0.07, 0.07), 0.3)], [0.0, 1.55, _metal(Color(0.10, 0.26, 0.90), 0.3)], [-1.98, -1.55, chrome()], [1.55, 1.98, chrome()]]:
			f.add(Forge.hose(curve.call(part[0], part[1]), 6.6, 18), part[2], Transform3D.IDENTITY, n)
		for s: float in [-1.0, 1.0]:
			f.add(f.tube(6.6, 6.6, 0.8, 24), chrome(), Transform3D(Basis.IDENTITY, Vector3(s * 14, -17.6, 0) * S), n)
			f.add(f.ring(6.8, 0.7, 28), f.glow(tone if s < 0 else Color(0.35, 0.6, 1.0), 1.6), Transform3D(Basis.IDENTITY, Vector3(s * 14, -7.4, 0) * S), n, false)
		for i in 3:
			var pts := []
			for k in 25:
				var u := k / 24.0
				pts.append(Vector3(lerpf(-14, 14, u), -19 - (8 + 7 * i) * sin(u * PI), 0) * S)
			var line := f.add(Forge.hose(pts, 0.55, 8), f.ray_paint(tone.lerp(Color(0.5, 0.7, 1.0), 0.3 * i), 1.3), Transform3D.IDENTITY, n, false)
			line.name = "campo%d" % i


	func _jewel(n: Node3D) -> void:
		f.add(_cut(8, [[0.1, -20], [9, -11], [16.5, 2], [15.5, 7], [9, 12], [0.1, 12.6]], 0.5, 0.8), _gem(Color(1.0, 0.10, 0.12), 1.3), Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, 4, 0) * S), n)
		for i in 4:   # garra de dragon que la sujeta
			var a := i * PI / 2 + PI / 4
			var way := Vector3(cos(a), 0, sin(a) * 0.85)
			var pts := [Vector3(0, -27, 0) * S, (way * 13 + Vector3(0, -21, 0)) * S, (way * 20 + Vector3(0, -7, 0)) * S, (way * 18.4 + Vector3(0, 6, 0)) * S]
			for k in 3:
				f.rod(pts[k], pts[k + 1], 3.0 - 0.5 * k, _gold(), n)
				f.add(ball(3.4 - 0.4 * k, 14), _gold(), Transform3D(Basis.IDENTITY, pts[k + 1]), n)
			f.add(f.tube(2.4, 0.1, 12, 10), _metal(Color(0.95, 0.90, 0.78), 0.3), Transform3D(Forge.span(pts[3], pts[3] + (Vector3(-way.x * 0.55, 1, -way.z * 0.55)) * S).basis, pts[3] + (Vector3(-way.x * 3, 5.4, -way.z * 3)) * S), n)
		f.add(f.tube(7, 4, 8, 18), _gold(), Transform3D(Basis.IDENTITY, Vector3(0, -29, 0) * S), n)
		f.add(f.ring(6.6, 1.2, 24), _gold(), Transform3D(Basis.IDENTITY, Vector3(0, -25.4, 0) * S), n)
		for i in 7:
			var a := i * 0.9 + 0.4
			f.add(f.tube(4.6, 4.6, 1.5, 20), _gold(), Transform3D(Basis(Vector3(cos(a), 0.4, sin(a)).normalized(), 0.9 + i), Vector3(cos(a) * 25, -24 + 5 * (i % 3), sin(a) * 14 + 4) * S), n)


	func _book(n: Node3D) -> void:
		var hide := _metal(Color(0.26, 0.09, 0.42), 0.45)
		var paper := f.metal(Color(0.40, 0.35, 0.27), 0.95, 0.3, 0.0)
		var ink := f.glow(tone, 1.7)
		var tilt := Basis(Vector3.RIGHT, 0.35)
		for s: float in [-1.0, 1.0]:
			var b := tilt * Basis(Vector3.BACK, s * 0.30)
			put(n, f.box(27, 2.6, 38, 1.4), hide, s * 13.4, -4 + 3.6, 0, b)
			for sy: float in [-1.0, 1.0]: put(n, f.box(6, 3.6, 6, 1.6), _gold(), s * 24, -4 + 6.8 - sy * 5.4, sy * 14.6, b)
			for k in 4:
				put(n, f.box(24.6 - k * 0.5, 1.3, 34, 0.2), paper, s * (12.6 - k * 0.5), -1.8 + 3.4 + k * 1.3, 0, tilt * Basis(Vector3.BACK, s * (0.28 - k * 0.055)))
			var page := tilt * Basis(Vector3.BACK, s * 0.10)
			var top := Vector3(s * 11.4, 7.0, 0)
			if s < 0:
				f.add(f.ring(7.4, 0.5, 36), ink, Transform3D(page, top * S), n, false)
				f.add(f.ring(5.0, 0.35, 30), ink, Transform3D(page, top * S), n, false)
				for i in 3: f.add(f.box(0.6, 0.5, 12.4, 0.1), ink, Transform3D(page * Basis(Vector3.UP, i * PI / 3), top * S), n, false)
			else:
				for i in 7:
					f.add(f.box([16.0, 13.0, 16.0, 10.0, 15.0, 16.0, 8.0][i], 0.5, 0.9, 0.1), ink, Transform3D(page, (top + page * Vector3(-(16.0 - [16.0, 13.0, 16.0, 10.0, 15.0, 16.0, 8.0][i]) / 2, 0, -12 + i * 4)) * S), n, false)
		f.add(f.tube(2.6, 2.6, 38, 14), _gold(), Transform3D(tilt * Basis(Vector3.RIGHT, PI / 2), Vector3(0, -3.4, 0) * S), n)
		for i in 9:
			var a := i * 2.4
			f.add(f.box(2.4, 2.4, 0.5, 0.2), ink, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, a), Vector3(cos(a) * (5 + i), 14 + i * 2.6, sin(a) * 6) * S), n, false)


	func _wing(n: Node3D) -> void:
		var hull := f.metal(Color(0.62, 0.74, 0.72), 0.5, 0.5, 0.7)
		var deep := f.metal(Color(0.07, 0.34, 0.30), 0.45, 0.4, 0.7)
		var line := f.glow(tone, 1.4)
		for s: float in [-1.0, 1.0]:
			for i in 6:
				var a := s * lerpf(0.42, 1.95, i / 5.0)
				var long := lerpf(38.0, 19.0, i / 5.0)
				var b := Basis(Vector3.BACK, -a) * Basis(Vector3.UP, s * 0.35)
				f.add(sheet([[0, 0], [4.0, 5], [6.4, long * 0.60], [0, long], [-6.4, long * 0.60], [-4.0, 5]], 1.4, 0.6), hull if i % 2 == 0 else deep, Transform3D(b * UPRIGHT, Vector3(s * 3.5, -4, i * 0.8) * S), n)
				f.rod(Vector3(s * 3.5, -4, i * 0.8 + 1.2) * S + b * Vector3(0, 3, 0) * S, Vector3(s * 3.5, -4, i * 0.8 + 1.2) * S + b * Vector3(0, long - 4, 0) * S, 0.5, line, n)
			f.add(ball(5.0, 18), hull, Transform3D(Basis.IDENTITY, Vector3(s * 5, -4, 4) * S), n)
		f.add(_cut(6, [[0.1, -10], [6.4, 0], [0.1, 11]], 0.0, 0.7), _gem(tone, 1.4), Transform3D(Basis.IDENTITY, Vector3(0, -3, 8) * S), n)


	func _pendant(n: Node3D) -> void:
		f.add(_cut(8, [[0.1, -25], [8, -15], [13, -3], [11.5, 6], [6, 11], [0.1, 12]], 0.5, 0.62), _gem(Color(0.16, 0.08, 0.30), 1.8), Transform3D.IDENTITY, n)
		var rim := []
		for k in 41:
			var a := k / 40.0 * TAU
			rim.append(Vector3(sin(a) * 15.4 * (1.0 if cos(a) > 0 else 1.0 - 0.22 * absf(cos(a))), -4 + cos(a) * (17 if cos(a) > 0 else 24), 0) * S)
		f.add(Forge.hose(rim, 1.9, 12), _gold(), Transform3D.IDENTITY, n)
		for i in 5:
			var a := (i - 2) * 0.62
			f.add(ball(2.5 if i != 2 else 3.4, 14), _gold() if i != 2 else f.glow(tone.lerp(Color.WHITE, 0.3), 1.5), Transform3D(Basis.IDENTITY, Vector3(sin(a) * 16.6, -4 + cos(a) * 18, 1.4) * S), n)
		for s: float in [-1.0, 1.0]:
			for k in 8:   # eslabones: uno de frente, otro de canto
				var u := k / 7.0
				var p := Vector3(s * (3 + 22 * u), 18 + 24 * u - 5 * sin(u * PI), -2 * u) * S
				f.add(f.ring(2.9, 0.75, 18), _gold(), Transform3D(Basis(Vector3.BACK, -s * 0.8) * (Basis(Vector3.RIGHT, PI / 2) if k % 2 == 0 else Basis.IDENTITY), p), n)


	func _moon(n: Node3D) -> void:
		var pts := []
		var inner := []
		for k in 31:
			var a := lerpf(-2.35, 2.35, k / 30.0) + PI
			pts.append([cos(a) * 25, sin(a) * 25])
		for k in 31:
			var a := lerpf(-1.80, 1.80, k / 30.0) + PI
			inner.append([cos(a) * 18.4 + 12.5, sin(a) * 18.4])
		inner.reverse()
		f.add(sheet(pts + inner, 9.0, 3.0), f.metal(Color(0.95, 0.88, 0.62), 0.8, 0.5, 0.05), Transform3D(Basis(Vector3.BACK, -0.35) * UPRIGHT, Vector3.ZERO), n)
		for c: Array in [[-17.0, 8.0, 3.6], [-19.0, -5.0, 2.6], [-11.0, -15.0, 3.2], [-12.0, 17.0, 2.2], [-15.6, 1.6, 1.6]]:
			f.add(f.ring(c[2], 0.6, 20), f.metal(Color(0.55, 0.48, 0.34), 0.8, 0.5, 0.1), Transform3D(Basis(Vector3.BACK, -0.35) * Basis(Vector3.RIGHT, PI / 2), Basis(Vector3.BACK, -0.35) * Vector3(c[0], c[1], 4.4) * S), n)
			f.add(f.tube(c[2] * 0.9, c[2] * 0.9, 0.5, 18), f.metal(Color(0.66, 0.60, 0.44), 0.8, 0.5, 0.05), Transform3D(Basis(Vector3.BACK, -0.35) * Basis(Vector3.RIGHT, PI / 2), Basis(Vector3.BACK, -0.35) * Vector3(c[0], c[1], 4.3) * S), n)
		f.add(_cut(8, [[0.1, -7], [1.8, -1.6], [1.8, 1.6], [0.1, 7]], 0.0, 1.0), f.glow(Color(0.85, 0.92, 1.0), 1.6), Transform3D(Basis.IDENTITY, Vector3(9, 5, 0) * S), n, false)
		f.add(_cut(8, [[0.1, -7], [1.8, -1.6], [1.8, 1.6], [0.1, 7]], 0.0, 1.0), f.glow(Color(0.85, 0.92, 1.0), 1.6), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(9, 5, 0) * S), n, false)
		for i in 5:
			f.add(ball(0.9 + 0.3 * (i % 2), 10), f.glow(Color(0.8, 0.88, 1.0), 1.4), Transform3D(Basis.IDENTITY, Vector3(cos(i * 2.2) * 15 + 7, sin(i * 2.2) * 18, 3) * S), n, false)


	func _crystal(n: Node3D) -> void:
		for c: Array in [[0.0, 0.0, 40.0, 8.0, 0.0], [-9.0, 3.0, 27.0, 6.0, 0.42], [10.0, 2.0, 30.0, 6.4, -0.40], [-3.0, 8.0, 19.0, 5.0, 0.16], [6.0, 8.0, 16.0, 4.4, -0.20], [-15.0, 0.0, 16.0, 4.6, 0.80], [16.0, -1.0, 18.0, 4.6, -0.76]]:
			var b := Basis(Vector3.BACK, c[4]) * Basis(Vector3.RIGHT, float(c[1]) * 0.05)
			f.add(_cut(6, [[c[3] * 0.72, 0], [c[3], float(c[2]) * 0.3], [c[3] * 0.92, float(c[2]) * 0.72], [0.1, c[2]]], 0.0, 1.0), _gem(tone.lerp(Color(0.95, 0.45, 1.0), 0.25), 1.35), Transform3D(b, Vector3(c[0], -20, c[1]) * S), n)
		f.add(f.prism(PackedVector2Array([Vector2(-22, -5), Vector2(-10, -12), Vector2(12, -11), Vector2(23, -3), Vector2(17, 10), Vector2(-3, 14), Vector2(-19, 8)]), -27, -17, 3.4, true), _metal(Color(0.20, 0.17, 0.28), 0.6), Transform3D.IDENTITY, n)


	func _orb(n: Node3D) -> void:
		var skin_ := f.add(ball(15, 40), f.paint(ORB, {"tone": tone}), Transform3D.IDENTITY, n, false)
		_extra.append(skin_)
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE * 84 * S
		_extra.append(f.add(quad, f.paint(FLAME, {"tone": tone, "power": 1.0}), Transform3D.IDENTITY, n, false))
		for i in 6:
			var a := i * TAU / 6
			var way := Vector3(cos(a), 0.35 * sin(a * 2.0), sin(a)).normalized()
			f.add(f.tube(2.6, 0.1, 13, 8), black(), Transform3D(Forge.span(Vector3.ZERO, way).basis, way * 20 * S), n)
			f.add(f.ring(2.8, 0.6, 16), f.glow(tone, 1.6), Transform3D(Forge.span(Vector3.ZERO, way).basis, way * 14.6 * S), n, false)
		for s: float in [-1.0, 1.0]:
			f.add(f.ring(19, 0.7, 48), f.glow(tone.lerp(Color.WHITE, 0.3), 1.2), Transform3D(Basis(Vector3.BACK, s * 0.5), Vector3.ZERO), n, false)
