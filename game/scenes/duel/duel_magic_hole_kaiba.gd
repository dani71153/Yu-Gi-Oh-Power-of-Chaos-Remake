extends RefCounted
## Dark Hole de Kaiba (Pen de Kaiba, K41), segun LauncherSettings.hole_look. Well: la mesa se hunde en espiral y las
## cartas resbalan hasta el agujero del fondo. Collider: dos cañones suben a los lados y del choque de sus rayos nace
## el agujero en el aire. Comparten el agujero negro, trazado rayo a rayo, y los colores de la ilustracion.
##
## Esperan abiertas en READY; take() les da cada carta que rompe el motor y seal() las cierra. Las reparte
## duel_spell_exclusive_kaiba.gd. La mesa de verdad la dobla duel_forge_kaiba.gd (`bend`) con el codigo de BENDS.

const Kit := preload("res://scenes/duel/duel_magic_kit_kaiba.gd")
const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const S := Forge.S
const MIDDLE := Vector2(525, 300)
const SILVER := Color(0.80, 0.87, 1.0)
const TEAL := Color(0.10, 0.62, 0.60)
const BLUE := Color(0.55, 0.85, 1.0)
const ROOM := Vector2(206, 142)    # semiejes de lo que se hunde
const DEEP := 185.0
const SEAT := 62.0                 # lo que baja el agujero dentro del pozo

## Forma del pozo: altura de la mesa en un punto, medido desde el centro. `turn` la retuerce hacia dentro.
const SHAPE := """
uniform vec2 room = vec2(206.0, 142.0);
uniform float deep = 0.0;
uniform float wave = 0.0;
uniform float phase = 0.0;
uniform float turn = 0.0;
float well(vec2 p) { vec2 q = p / room; float r2 = dot(q, q); if (r2 >= 1.0) return 0.0; float k = 1.0 - r2;
	return -deep * k * k / (1.0 + r2 / 0.16) + wave * k * k * sin(sqrt(r2) * 15.0 - phase); }
vec2 spun(vec2 p, float way) { vec2 q = p / room; float k = max(1.0 - length(q), 0.0); float a = way * turn * k * k;
	return vec2(cos(a) * q.x - sin(a) * q.y, sin(a) * q.x + cos(a) * q.y) * room; }
"""
## Luz que le queda a un punto de la pendiente.
const SLOPE := """
vec3 upward(vec2 p) { return normalize(vec3(well(p - vec2(1.5, 0.0)) - well(p + vec2(1.5, 0.0)), 3.0, well(p - vec2(0.0, 1.5)) - well(p + vec2(0.0, 1.5)))); }
float lit(vec2 p) { float light = max(dot(upward(p), normalize(vec3(0.45, 1.0, 0.55))), 0.0) / 0.815;
	return clamp(mix(1.0, pow(light, 1.6), 0.95) * mix(1.0, 0.05, smoothstep(0.04, 0.62, clamp(-well(p) / 170.0, 0.0, 1.0))), 0.0, 1.0); }
"""
## Que punto de la pantalla (800x600) se ve en cada uno: la vista baja hasta tocar la mesa hundida.
const SUNKEN := SHAPE + """
uniform mat3 to_screen;
uniform mat3 to_table;
uniform vec3 eye;                       // la camara sobre la mesa, desde el centro; con altura 0, mesa plana
vec2 bent(vec2 at) {
	vec3 g = to_table * vec3(at, 1.0);
	vec2 foot = g.xy / g.z - vec2(525.0, 300.0);
	if (length(foot / room) > 1.3) return at;
	vec2 slant = eye.y > 0.0 ? (eye.xz - foot) / eye.y : vec2(0.0, 0.72);
	float top = abs(wave) + 0.5;
	float step_ = (deep + top * 2.0) / 40.0;
	float high = top;
	for (int i = 0; i < 40; i++) { if (high <= well(foot + slant * high)) break; high -= step_; }
	float low = high; high += step_;
	for (int i = 0; i < 7; i++) { float half_ = (low + high) * 0.5; if (half_ > well(foot + slant * half_)) high = half_; else low = half_; }
	vec2 p = foot + slant * high;
	if (length(p / room) >= 1.0) return at;
	vec3 s = to_screen * vec3(spun(p, 1.0) + vec2(525.0, 300.0), 1.0);
	return s.xy / s.z;
}
"""
## El agujero en el aire curva la imagen de lo que tiene detras.
const LENS := """
uniform vec2 middle;
uniform float size = 1.0;
vec2 bent(vec2 at) {
	vec2 d = at - middle; float b = length(d) / max(size, 0.001);
	if (b > 6.6 || b < 0.01) return at;
	return middle + d * max(b - 9.8 / b * (1.0 - smoothstep(3.2, 6.6, b)), 0.0) / b;
}
"""
## Tapa lo que queda bajo la mesa hundida, como Forge.COVER bajo la lisa.
const LID := "shader_type spatial;\nrender_mode unshaded, blend_mul, depth_draw_always, cull_disabled, shadows_disabled;\n" + SHAPE + """
void vertex() { VERTEX.y += well(VERTEX.xz * 100.0) * 0.01 - 0.002; }
void fragment() { ALBEDO = vec3(0.0); ALPHA = 0.0; }
"""
## Sombra de la pendiente y las hebras de la ilustracion, que caen en espiral.
const STRANDS := Kit.GLASSY + Kit.NOISE3 + SHAPE + SLOPE + """
uniform float t = 0.0;
uniform float on = 0.0;
uniform vec3 pale : source_color;
uniform vec3 teal : source_color;
varying vec2 p;
void vertex() { p = VERTEX.xz * 100.0; VERTEX.y += well(p) * 0.01; }
void fragment() {
	float r = length(p / room);
	float k = clamp(1.0 - r, 0.0, 1.0);
	float down = clamp(-well(p) / 170.0, 0.0, 1.0);
	float ang = atan(p.y, p.x) + 2.6 * log(r + 0.05) + t * 1.5;
	vec2 ring = vec2(cos(ang), sin(ang));
	float hair = n3(vec3(ring * 9.0, r * 3.0 - t * 0.6)) * 0.6 + n3(vec3(ring * 26.0, r * 5.0)) * 0.4;
	float dark = lit(p) * (1.0 - 0.46 * smoothstep(0.35, 0.60, 1.0 - hair) * smoothstep(0.1, 0.6, k) * on);
	vec3 c = mix(teal, vec3(0.10, 0.22, 0.75), n3(vec3(ring * 3.0, 4.0))) * smoothstep(0.56, 0.80, hair) * smoothstep(0.0, 0.35, k) * smoothstep(1.0, 0.55, down * 1.1) * 0.85;
	c += pale * max(dot(upward(p), normalize(vec3(-p.x, 18.0 - well(p), -p.y))), 0.0) * exp(-length(p) / 46.0) * 0.42;
	ALBEDO = c * on; ALPHA = 1.0 - dark;
}
"""
## Carta que cae: cada punto sigue su propia caida, asi que lo que esta mas cerca se adelanta y la carta se estira.
const FALLER := "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled;\n" + SHAPE + SLOPE + """
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform mat4 home;                      // como esta puesta
uniform vec3 hole;                      // en unidades de mesa
uniform vec3 pole = vec3(0.0, 1.0, 0.0);
uniform float fall = 0.0;
uniform float whirl = 2.4;
uniform float throat = 24.0;
uniform bool slides = false;            // por la mesa hundida, o por el aire
uniform float dim = 1.0;
uniform vec3 pale : source_color;
uniform vec3 teal : source_color;
varying float near;
varying float heat;
varying float gloom;
float left(float r) { return pow(max(pow(r, 1.5) - fall * 1400.0, 0.0), 0.6667); }
float swirl(float k) { return whirl * (1.0 - k) * (1.8 - 0.8 * k); }
void vertex() {
	vec3 w = (home * vec4(VERTEX, 1.0)).xyz * 100.0;
	vec3 v; float r2; float k;
	gloom = 1.0;
	if (slides) {
		vec2 q = (w.xz - vec2(0.5, 300.0)) / room * 174.0;
		float r = max(length(q), 0.001);
		r2 = left(r); k = r2 / r;
		float a = -swirl(k);
		q = vec2(cos(a) * q.x - sin(a) * q.y, sin(a) * q.x + cos(a) * q.y) * k;
		vec2 p = spun(q / 174.0 * room, -1.0);
		gloom = lit(p);
		v = vec3(p.x + 0.5, mix(well(p) + 0.9, hole.y, smoothstep(78.0, 26.0, r2) * smoothstep(0.0, 0.25, fall)), p.y + 300.0);
	} else {
		w -= hole;
		float h = dot(w, pole);
		vec3 lying = w - pole * h;
		float r = max(length(lying), 0.001);
		r2 = left(r); k = r2 / r;
		float a = swirl(k);
		v = hole + (lying * cos(a) + cross(pole, lying) * sin(a)) * k + pole * h * k * k;
	}
	near = mix(999.0, r2, step(0.02, fall)); heat = 1.0 - k;
	VERTEX = v * 0.01;
}
void fragment() {
	if (near < throat) discard;
	vec3 c = texture(art, UV).rgb;
	ALBEDO = mix(c * mix(dim * gloom, 1.0, smoothstep(0.0, 0.3, heat)), mix(teal, pale, 0.65) * (0.35 + 1.1 * dot(c, vec3(0.33))), 0.75 * smoothstep(0.35, 0.95, heat)) + pale * smoothstep(throat + 26.0, throat, near) * 0.9;
}
"""
## Agujero negro: cada punto es un rayo de luz que se curva al pasar cerca y puede cruzar el disco varias veces. La
## pupila mide 2,6 veces `size`.
const HOLE := Kit.GLASSY + Kit.NOISE3 + """
uniform vec3 pole = vec3(0.0, 1.0, 0.0);
uniform float size = 0.09;
uniform float t = 0.0;
uniform float on = 1.0;
uniform float far = 8.6;                // donde acaba el disco
uniform vec3 pale : source_color;
uniform vec3 teal : source_color;
varying vec3 world;
void vertex() { world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec4 disc(vec3 x, float r, vec3 d, vec3 u, vec3 v) {
	float a = atan(dot(x, v), dot(x, u)) - t * 9.0 * pow(r, -1.5);
	vec2 c = vec2(cos(a), sin(a));
	float fine = n3(vec3(c * 5.0, r * 5.5)) * 0.55 + n3(vec3(c * 13.0, r * 13.0 + 4.0)) * 0.45;
	float arm = pow(0.5 + 0.5 * cos(a * 2.0 + 5.2 * log(r) + 1.8 * n3(vec3(c * 2.0, r))), 1.6);
	float dust = smoothstep(2.3, 2.9, r) * pow(smoothstep(far, 2.6, r), 0.8) * (0.34 + 0.80 * arm) * mix(0.35, 1.0, smoothstep(0.25, 0.70, fine));
	float beam = pow(1.0 / (1.0 + 0.36 * dot(normalize(cross(pole, x)), d)), 3.0);
	vec3 tone = mix(vec3(1.0, 0.97, 0.92), mix(pale * vec3(0.80, 0.90, 1.0), teal * vec3(0.9, 1.0, 1.25), smoothstep(3.8, far * 0.80, r)), smoothstep(2.5, 4.2, r));
	return vec4(tone * dust * beam * (1.7 * smoothstep(4.4, 2.4, r) + 0.62), clamp(dust * 1.05, 0.0, 0.94) * smoothstep(far * 0.9, 3.4, r));
}
void fragment() {
	vec3 d = -normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 p = (world - (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz) / size;
	p -= d * dot(p, d);
	float b = length(p);
	if (b > far + 0.4) discard;
	p -= d * 10.0;
	vec3 u = normalize(cross(pole, vec3(0.31, 0.2, 0.93)));
	vec3 v = cross(pole, u);
	vec3 m = cross(p, d);
	float h2 = dot(m, m);
	vec3 col = vec3(0.0); float a = 0.0; bool caught = false;
	for (int i = 0; i < 80; i++) {
		float r = length(p);
		if (r < 1.02) { caught = true; break; }
		if (a > 0.98 || (r > 10.5 && dot(p, d) > 0.0)) break;
		float dt = clamp(r * 0.12, 0.06, 1.1);
		vec3 q = p + d * dt;
		d += -1.5 * h2 * p / pow(r, 5.0) * dt;
		float s0 = dot(p, pole); float s1 = dot(q, pole);
		if (s0 * s1 < 0.0) { vec3 x = mix(p, q, s0 / (s0 - s1)); float rr = length(x); if (rr > 2.2 && rr < far) { vec4 k = disc(x, rr, normalize(d), u, v); col += k.rgb * (1.0 - a); a += k.a * (1.0 - a); } }
		p = q;
	}
	col += mix(pale, vec3(1.0), 0.6) * (1.0 - a) * 0.8 * smoothstep(0.10, 0.0, abs(b - 2.66));
	ALBEDO = 1.12 * (1.0 - exp(-1.25 * col)) * on; ALPHA = (caught ? 1.0 : a) * on;
}
"""
## Virutas de luz que bajan en espiral hasta el agujero, a la altura `lift`.
const MOTES := SHAPE + """
uniform float lift = 0.0;
uniform float low = 24.0;
void fly(vec4 r, out vec3 spot, out float size, inout vec3 c) {
	float y = fract(r.y + t * (0.35 + 0.35 * r.z));
	float w = mix(190.0 * (0.55 + 0.5 * r.w), low, pow(y, 0.65));
	float a = r.x * 6.2832 + 5.0 * log(190.0 / w) + t * 0.5;
	vec2 p = vec2(cos(a) * w, sin(a) * w * 0.72);
	spot = vec3(p.x, (lift < 0.0 ? mix(well(p) + 3.0, lift, smoothstep(80.0, 28.0, w)) : lift * y * y + 3.0) + 16.0 * r.z * (1.0 - y), p.y);
	size = mix(0.8, 2.6, r.z * r.z) * smoothstep(0.0, 0.15, y) * smoothstep(1.0, 0.9, y) * on;
}
"""
## Anillo de luz que corre por la mesa al cerrarse.
const RIPPLE := Kit.GLASSY + """
uniform float u = 0.0; uniform float on = 0.0; uniform vec3 tone : source_color;
void fragment() { float r = length(UV * 2.0 - 1.0); float d = r - u; float k = smoothstep(0.02, 0.0, abs(d)) + 0.35 * smoothstep(-0.30, 0.0, d) * step(d, 0.0); ALBEDO = mix(tone, vec3(1.0), 0.4 * smoothstep(0.015, 0.0, abs(d))) * k * on * smoothstep(1.0, 0.8, r); ALPHA = 0.0; }
"""
const BENDS := [SUNKEN, LENS]


## Lo comun: el agujero, las cartas que caen y el cierre.
class Dark extends Kit:
	const NEVER := 1000.0              # mientras no se cierra
	var struck := false                # lo toca el ensayo de duel_forge_kaiba.gd
	var _shut := NEVER
	var _cards := []                   # {item, hour, at, roll}
	var _eye: MeshInstance3D
	var _bits: MultiMeshInstance3D
	var _ripple: MeshInstance3D
	var _flare: MeshInstance3D
	var _pole: Vector3


	func _init(forge: Forge, pole: Vector3, motes: int, high: float) -> void:
		super(forge, MIDDLE, SILVER)
		_pole = pole.normalized()
		var quad: Mesh = f._kept(["dark quad"], func() -> Mesh:
			var mesh := QuadMesh.new()
			mesh.size = Vector2.ONE * 18.2 * S
			return mesh)
		var leant := _pole.rotated(Vector3.RIGHT, -atan(0.72)) if f.camera.projection == Camera3D.PROJECTION_ORTHOGONAL else _pole
		_eye = f.add(quad, f.paint(HOLE, {"pale": SILVER, "teal": TEAL, "pole": leant}), Transform3D.IDENTITY, null, false)
		_eye.material_override.render_priority = 2
		_eye.custom_aabb = EVERYWHERE
		_bits = cubes(MOTES, motes, shades(Color(0.25, 0.75, 0.78), 0.9), {"power": 0.9, "lift": high, "low": 24.0 if high < 0.0 else 30.0}, spot())
		# En el pozo la ola de la mesa taparia el aro.
		_ripple = pane(460, 380, RIPPLE if high > 0.0 else RIPPLE.replace("depth_draw_never", "depth_draw_never, depth_test_disabled"), {"tone": SILVER}, Transform3D(Basis.IDENTITY, spot(0, 0, 1.2)))
		_flare = f.halo(spot(0, 0, maxf(high, 10.0)), 260, SILVER, 0.0)


	## Una carta que rompe el motor empieza a caer a la hora `hour`.
	func take(info: Dictionary, hour: float) -> void:
		var sheet: Mesh = f._kept(["faller"], func() -> Mesh:
			var mesh := PlaneMesh.new()
			mesh.size = Vector2(50, 72) * S
			mesh.subdivide_width = 26
			mesh.subdivide_depth = 38
			return mesh)
		var home: Vector2 = info["at"]
		var item := f.add(sheet, f.paint(FALLER, {"art": info["texture"], "pale": SILVER, "teal": TEAL, "pole": _pole,
			"home": Transform3D(Basis(Vector3.UP, -float(info["roll"])), Forge.place(home.x, home.y, 0.5))}), Transform3D.IDENTITY, null, false)
		item.custom_aabb = EVERYWHERE
		_cards.append({"item": item, "hour": hour, "at": home, "roll": info["roll"]})


	func seal(t: float) -> void:
		_shut = t


	## 0-1: cuanto acaba de comer el agujero, que engorda con cada carta.
	func _fed(t: float, falls: float) -> float:
		var sum := 0.0
		for c: Dictionary in _cards: sum += swell(t, c["hour"] + falls * 0.45, c["hour"] + falls * 0.85, c["hour"] + falls, c["hour"] + falls * 1.6)
		return minf(sum, 1.0)


	func _look(size: float, high: float, on: float, far: float) -> void:
		_eye.visible = on > 0.003
		_eye.transform = Transform3D(f.camera.transform.basis.orthonormalized().scaled(Vector3.ONE * maxf(size, 0.4)), spot(0, 0, high))
		tune(_eye, {"size": _eye.global_transform.basis.x.length() * S, "t": now, "on": on, "far": far})


	func close() -> void:
		f.bend("")
		super()


## La mesa entera se hunde y rebota al cerrarse.
class Well extends Dark:
	const READY := 0.62                # abierto: ya puede tragar
	const FALLS := 0.95                # lo que tarda en caer cada carta
	const FREE := 0.35                 # desde que se cierra, cuando puede seguir el duelo
	const CLOSES := 0.75               # y cuando acaba
	const CUES := [[0.04, "card_normal_brake"]]
	const SHUTS := [[0.12, "direct_attack"]]
	const HIGH := -SEAT
	var _floor := []
	var _hole := []


	func _init(forge: Forge, _ground: Texture2D) -> void:
		super(forge, Vector3(-0.24, 0.90, -0.36), 260, HIGH)
		var mesh: Mesh = f._kept(["well floor"], func() -> Mesh:
			var m := PlaneMesh.new()
			m.size = ROOM * 2.0 * S
			m.subdivide_width = 150
			m.subdivide_depth = 110
			return m)
		for part: Array in [[LID, {}, -127], [STRANDS, {"pale": SILVER, "teal": TEAL}, -126]]:
			var item := f.add(mesh, f.paint(part[0], part[1]), Transform3D(Basis.IDENTITY, spot()), null, false)
			item.material_override.render_priority = part[2]
			item.custom_aabb = EVERYWHERE
			_floor.append(item)


	func pose(t: float) -> void:
		var after := t - _shut
		var open := smoothstep(0.0, 0.66, t) * (1.0 - smoothstep(0.0, 0.30, after))
		power(smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.15, 0.65, after)))
		if _hole.is_empty(): _hole = f.cut(MIDDLE.x, MIDDLE.y, ROOM.x - 1.0, ROOM.y - 1.0)
		var form := {"deep": DEEP * open, "turn": 1.5 * open, "wave": 9.0 * swell(after, 0.15, 0.27, 0.31, 0.70), "phase": (after - 0.15) * 26.0}
		f.bend(SUNKEN, form)
		tune(_floor[0], form)
		tune(_floor[1], form.merged({"t": now, "on": open}))
		for c: Dictionary in _cards:
			var u := (t - float(c["hour"])) / FALLS
			c["item"].visible = u < 1.0
			tune(c["item"], form.merged({"hole": spot(0, 0, HIGH * open) / S, "slides": true, "fall": pow(clampf(u, 0.0, 1.0), 1.7) * 1.95, "dim": f.shade(), "whirl": 2.2}))
		_look((8.0 + 1.4 * _fed(t, FALLS)) * smoothstep(0.18, 0.72, t) * (1.0 - smoothstep(-0.10, 0.15, after)), HIGH * open, smoothstep(0.18, 0.4, t) * (1.0 - smoothstep(0.07, 0.15, after)), 8.6)
		tune(_bits, form.merged({"t": now, "on": open, "lift": HIGH * open - 0.1}))
		Forge.dial(_flare, 0.10 * open + 1.1 * swell(after, 0.03, 0.13, 0.15, 0.40))
		tune(_ripple, {"u": 0.12 + 0.85 * smoothstep(0.11, 0.65, after), "on": 0.9 * swell(after, 0.11, 0.17, 0.30, 0.65)})


	func close() -> void:
		if not _hole.is_empty(): f.fill(_hole)
		_hole = []
		super()


## Dos cañones de particulas, uno contra otro.
class Collider extends Dark:
	const READY := 0.86
	const FALLS := 1.0
	const FREE := 0.45
	const CLOSES := 0.95
	const CUES := [[0.04, "card_move"], [0.40, "attack"], [0.52, "card_normal_brake"]]
	const SHUTS := [[0.10, "direct_attack"], [0.45, "card_move"]]
	const HIGH := 62.0
	const AWAY := 206.0
	var _guns := []
	var _coils := []
	var _beams := []
	var _cores := []
	var _slits := []
	var _tips := []
	var _spray := []
	var _glow: OmniLight3D


	func _init(forge: Forge, ground: Texture2D) -> void:
		super(forge, Vector3(-0.32, 0.80, -0.50), 200, HIGH)
		tone = BLUE
		for s: float in [-1.0, 1.0]:
			_slits.append(pit(MIDDLE + Vector2(AWAY * s, 0), 74.0, ground, Vector2(26, 27), 1.1))
			var rings := []
			for i in 4: rings.append(f.lamp_paint(BLUE, 0.2))
			_coils.append(rings)
			_guns.append(f.model(["collider gun"], _build_gun, Transform3D.IDENTITY, null, rings))
			_beams.append(laser(5.5, Color(0.25, 0.75, 0.95)))
			_cores.append(laser(1.9, Color(0.85, 0.96, 1.0)))
			for item: MeshInstance3D in [_beams[-1], _cores[-1]]: item.material_override.render_priority = 3
			_tips.append(f.halo(Vector3.ZERO, 74, BLUE, 0.0))
			_spray.append(sparks(60, spot(0, 0, HIGH), {"tone": Color(0.4, 0.8, 1.0), "loops": true, "until": 99.0, "life": 0.35, "spread": 1.0, "reach": 80.0, "fall": 20.0, "wide": 0.5, "power": 0.0, "way": Vector3(-s, 0.4, 0)}))
		_glow = f.lamp(spot(0, 0, HIGH), SILVER, 0.0, 2.6)
		key(0, 150, 210, 5.5)


	## Cañon que mira a +X: pie, horquilla, tubo con cuatro bobinas y boca.
	func _build_gun(n: Node3D) -> void:
		var lying := Basis(Vector3.BACK, -PI / 2)
		put(n, f.box(40, 9, 42, 6), shell(), 0, 4, 0)
		put(n, f.box(30, 6, 32, 4), dark(), 0, 11, 0)
		put(n, f.tube(12, 9, 26), steel(), 0, 24, 0)
		for z: float in [-19.0, 19.0]:
			put(n, f.box(20, 46, 5, 3), shell(), -2, 42, z)
			put(n, f.tube(7, 7, 7), chrome(), -2, HIGH, z, Basis(Vector3.RIGHT, PI / 2))
			put(n, f.box(8, 22, 6.4, 1.5), dark(), -2, 38, z)
		put(n, f.tube(14, 14, 58), steel(), -4, HIGH, 0, lying)
		put(n, f.tube(10, 15, 12), dark(), -38, HIGH, 0, lying)
		put(n, f.tube(6, 10, 8), shell(), -47, HIGH, 0, lying)
		for i in 4:
			var x := -24.0 + 14.0 * i
			put(n, f.tube(18.5, 18.5, 7.4), shell(), x, HIGH, 0, lying)
			put(n, f.tube(19.0, 19.0, 2.2), f.slot(i), x, HIGH, 0, lying, false)
		put(n, f.tube(15, 9.5, 15), shell(), 32, HIGH, 0, lying)
		put(n, f.ring(9.0, 1.7), f.slot(3), 40, HIGH, 0, lying, false)
		put(n, f.tube(7.4, 7.4, 2), black(), 39.4, HIGH, 0, lying)
		for z: float in [-9.0, 9.0]:
			var points := []
			for k in 15:
				var u := k / 14.0
				points.append(Vector3(lerpf(-44, -16, u) - 10 * sin(u * PI), lerpf(HIGH - 4, 10, u), z + signf(z) * 6 * sin(u * PI)) * S)
			f.add(Forge.hose(points, 2.4), rubber(), Transform3D.IDENTITY, n)


	func pose(t: float) -> void:
		var after := t - _shut
		var up := land(t, 0.06, 0.38, 0.9) * (1.0 - smoothstep(0.45, 0.82, after))
		var gate := smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(0.76, 0.93, after))
		var fire := smoothstep(0.40, 0.47, t) * (1.0 - smoothstep(-0.05, 0.08, after))
		var on := smoothstep(0.48, 0.74, t) * (1.0 - smoothstep(0.08, 0.20, after))
		power(smoothstep(0.0, 0.3, t) * (1.0 - smoothstep(0.35, 0.85, after)))
		var middle := spot(0, 0, HIGH)
		var size := (8.2 + 1.8 * _fed(t, FALLS)) * smoothstep(0.48, 0.84, t) * (1.0 - smoothstep(0.0, 0.20, after))
		for i in 2:
			var s := -1.0 if i == 0 else 1.0
			var kick := 3.0 * swell(t, 0.42, 0.46, 0.48, 0.75)
			_slits[i].pose(gate)
			_guns[i].transform = Transform3D(Basis(Vector3.UP, 0.0 if i == 0 else PI), spot((AWAY + kick) * s, 0, -92.0 * (1.0 - up)))
			_guns[i].visible = up > 0.01
			for k in 4: _coils[i][k].set_shader_parameter("power", 0.15 + 1.5 * maxf(swell(t, 0.26 + 0.04 * k, 0.31 + 0.04 * k, 0.38 + 0.04 * k, 0.6), fire * (0.55 + 0.45 * sin(now * 26.0 - k * 1.4))))
			var tip := spot((AWAY - 42.0) * s, 0, HIGH)
			for item: MeshInstance3D in [_beams[i], _cores[i]]: stretch(item, tip, middle + Vector3(s * maxf(size * 2.4, 1.0), 0, 0) * S)
			Forge.dial(_beams[i], 0.50 * fire * (0.85 + 0.15 * sin(now * 60.0)))
			Forge.dial(_cores[i], 1.35 * fire)
			_tips[i].position = tip
			Forge.dial(_tips[i], 0.40 * fire)
			tune(_spray[i], {"t": now, "power": 2.2 * swell(t, 0.42, 0.48, 0.64, 0.9)})
		for c: Dictionary in _cards:
			var age := t - float(c["hour"])
			var home: Vector2 = c["at"]
			var out := (home - MIDDLE).normalized()
			var lift := smoothstep(0.0, 0.45, age)
			c["item"].visible = age < FALLS
			tune(c["item"], {"home": Transform3D(Basis(Vector3(out.y, 0, -out.x), 0.75 * lift) * Basis(Vector3.UP, -float(c["roll"])), Forge.place(home.x, home.y, 0.5 + 36.0 * lift)), "hole": middle / S, "slides": false, "fall": pow(clampf(age / FALLS, 0.0, 1.0), 2.1) * 1.95, "dim": lerpf(f.shade(), 1.0, lift), "whirl": 2.6, "throat": 25.0})
		_look(size, HIGH, on, 8.4)
		f.bend(LENS, {"middle": f.seen(middle), "size": size * on * f.scale_at(middle)})
		tune(_bits, {"t": now, "on": 0.8 * on})
		_glow.light_energy = 0.30 * on
		_key.light_energy = 0.24 * up
		Forge.dial(_flare, 1.3 * swell(t, 0.42, 0.48, 0.52, 0.8) + 0.08 * on + 1.3 * swell(after, 0.06, 0.16, 0.20, 0.46))
		tune(_ripple, {"u": 0.12 + 0.85 * smoothstep(0.16, 0.72, after), "on": 0.9 * swell(after, 0.16, 0.22, 0.36, 0.72)})
