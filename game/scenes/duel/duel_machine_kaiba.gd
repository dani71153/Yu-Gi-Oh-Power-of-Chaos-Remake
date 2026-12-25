extends RefCounted
## Taller de las maquinas 3D de Kaiba (Pen de Kaiba, K15): lo que comparten las de
## duel_machines_board_kaiba.gd y duel_machines_life_kaiba.gd. Pozos con compuerta que se abren en una
## casilla, enjambres de cubos, chispas, humo, rayos y espirales. Todo cuelga de duel_forge_kaiba.gd.
##
## Una maquina se monta una vez en _init y se coloca en cada fotograma con pose(): nada queda andando
## solo, asi que un clic o la version corta solo cambian la hora.

const Forge := preload("res://scenes/duel/duel_forge_kaiba.gd")
const Digital := preload("res://scenes/duel/duel_digital.gd")
const S := Forge.S
const ICE := Color(0.62, 0.92, 1.0)
const AMBER := Color(1.0, 0.45, 0.08)
const EVERYWHERE := AABB(Vector3(-40, -10, -30), Vector3(80, 60, 60))   # los shaders mueven los puntos

## Ejes de la camara vistos desde la pieza: las chispas y el humo la miran aunque la maquina este girada.
const EYE := """
mat3 eye(mat4 model, mat4 view) { return transpose(mat3(normalize(model[0].xyz), normalize(model[1].xyz), normalize(model[2].xyz))) * mat3(view); }
"""
## Hojas de la compuerta: llevan pintado el suelo de la casilla, asi que cerrada no se nota.
const LEAF := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 at;
uniform float slide = 0.0;
uniform float dim = 1.0;
uniform vec3 tone : source_color;
varying vec3 side;
varying vec2 spot;
void vertex() {
	side = COLOR.rgb;
	spot = at + (MODEL_MATRIX * vec4(VERTEX, 0.0)).xz * 100.0;
	vec2 p = VERTEX.xz + UV * slide;
	float a = 0.35 * slide;
	VERTEX.xz = vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
}
void fragment() {
	float rim = min(side.x, side.y);
	vec3 c = texture(art, (spot - vec2(230.0, 0.0)) / vec2(570.0, 600.0)).rgb * dim;
	float open = smoothstep(0.0, 0.06, slide);
	ALBEDO = c * mix(1.0, 0.75, open) + (vec3(0.10, 0.13, 0.17) * smoothstep(0.16, 0.10, rim) + tone * 0.9 * smoothstep(0.035, 0.015, rim)) * open;
}
"""
## Enjambre de cubos con aristas de luz. %s es fly(): donde esta cada uno en el momento `t`.
const CUBES := """
shader_type spatial;
render_mode shadows_disabled;
uniform float t = 0.0;
uniform float on = 1.0;
uniform float power = 1.0;
varying vec3 box;
varying vec3 tint;
vec3 turned(vec3 v, float a) {
	vec3 k = vec3(0.485, 0.825, 0.291);
	return v * cos(a) + cross(k, v) * sin(a) + k * dot(k, v) * (1.0 - cos(a));
}
%s
void vertex() {
	vec3 spot = vec3(0.0);
	float size = 0.0;
	vec3 c = COLOR.rgb;
	fly(INSTANCE_CUSTOM, spot, size, c);
	tint = c;
	box = VERTEX;
	float a = INSTANCE_CUSTOM.w * 6.28 + t * (2.0 + 5.0 * INSTANCE_CUSTOM.z);
	VERTEX = (turned(VERTEX, a) * size + spot) * 0.01;
	NORMAL = turned(NORMAL, a);
}
void fragment() {
	vec3 a = abs(box) * 2.0;
	float rim = smoothstep(0.78, 0.95, max(min(a.x, a.y), max(min(a.y, a.z), min(a.x, a.z))));
	ALBEDO = tint * 0.7;
	ROUGHNESS = 0.35;
	METALLIC = 0.2;
	EMISSION = (tint + (tint * 0.6 + vec3(0.2, 0.55, 0.8)) * rim) * power;
}
"""
## Restos que suben dando vueltas en el embudo.
const WHIRL := """
uniform vec3 shape = vec3(20.0, 90.0, 170.0);   // radio abajo, radio arriba, alto
void fly(vec4 r, out vec3 spot, out float size, inout vec3 c) {
	float y = fract(r.y + t * (0.35 + 0.35 * r.z));
	float a = r.x * 6.2832 + t * (4.0 + 3.0 * r.z) + y * 2.0;
	float w = mix(shape.x, shape.y, pow(y, 1.4)) * (0.8 + 0.35 * r.w);
	spot = vec3(cos(a) * w, y * shape.z, sin(a) * w);
	size = mix(1.0, 3.8, r.z * r.z) * sin(y * 3.1416) * on;
}
"""
## La carta hecha cubos que viaja en espiral hasta `goal`. r.xy es su casilla de la carta.
const VOYAGE := Forge.ORDER + """
uniform vec3 from;
uniform mat3 pose;
uniform vec3 goal;
uniform float melt = 0.5;
uniform float trip = 0.7;
uniform float arch = 58.0;
void fly(vec4 r, out vec3 spot, out float size, inout vec3 c) {
	vec2 tile = floor(r.xy * vec2(18.0, 26.0));
	float age = (t - order(tile) * melt) / (trip * (0.8 + 0.4 * r.z));
	size = 0.0;
	spot = vec3(0.0);
	if (age <= 0.0 || age >= 1.0) return;
	vec3 start = from + pose * vec3((r.x - 0.5) * 50.0, 0.0, (r.y - 0.5) * 72.0);
	float e = age * age * (3.0 - 2.0 * age);
	vec3 way = normalize(goal - from);
	vec3 a = normalize(cross(way, vec3(0.0, 1.0, 0.0)));
	vec3 b = cross(a, way);
	float g = r.w * 6.2832 + age * 11.0;
	float w = (26.0 * sin(age * 3.1416) * (1.0 - 0.6 * age)) * sqrt(r.z);
	spot = mix(start, goal, e) + vec3(0.0, arch * sin(e * 3.1416), 0.0) + (a * cos(g) + b * sin(g)) * w;
	size = mix(3.0, 1.7, age) * (0.7 + 0.6 * r.w) * smoothstep(1.0, 0.94, age);
	c = mix(c, vec3(0.06, 0.55, 1.0), 0.2 + 0.5 * age);
}
"""
## Cubos que suben desde el borde de un rectangulo de semilados shape.xy hasta shape.z.
const RISE := """
uniform vec3 shape = vec3(34.0, 45.0, 90.0);
void fly(vec4 r, out vec3 spot, out float size, inout vec3 c) {
	float y = fract(r.y + t * (0.5 + 0.5 * r.z));
	float a = r.x * 6.2832;
	vec2 p = vec2(cos(a), sin(a));
	p /= max(abs(p.x), abs(p.y));
	spot = vec3(p.x * shape.x, 0.0, p.y * shape.y) * mix(1.0, 1.25, r.w) + vec3(0.0, y * shape.z, 0.0);
	size = mix(0.8, 2.8, r.z) * (1.0 - y) * smoothstep(0.0, 0.1, y) * on;
}
"""
## Brasas en el frente de una onda de radio `front` que nace en el centro del nodo.
const FRONT := """
uniform float front = 0.0;
uniform vec4 room;                               // la mesa, vista desde el nodo
void fly(vec4 r, out vec3 spot, out float size, inout vec3 c) {
	float a = r.x * 6.2832;
	float w = front + (r.y - 0.75) * 80.0;
	float y = fract(r.z + t * (0.7 + 0.5 * r.w));
	spot = vec3(cos(a) * w, y * 62.0, sin(a) * w);
	bool inside = spot.x > room.x && spot.x < room.z && spot.z > room.y && spot.z < room.w && w > 0.0;
	size = inside ? mix(0.8, 2.6, r.w) * (1.0 - y) * on : 0.0;
}
"""
## Motas que caen hacia el centro del nodo, en el plano de la pantalla.
const GATHER := """
void fly(vec4 r, out vec3 spot, out float size, inout vec3 c) {
	float y = fract(r.y + t * (0.9 + 0.8 * r.z));
	float a = r.x * 6.2832 + y * 2.0;
	float w = 72.0 * (1.0 - y) * (0.4 + 0.6 * r.w);
	spot = vec3(cos(a) * w, sin(a) * w * 0.8 , sin(a) * w * 0.55);
	size = mix(0.8, 2.6, r.z) * smoothstep(0.0, 0.25, y) * on;
}
"""
## Rayitas con caida. Con `loops` salen sin parar entre 0 y `until`; sin el, todas de golpe.
const SPARKS := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float t = -1.0;
uniform float until = 0.05;
uniform bool loops = false;
uniform float life = 0.5;
uniform vec3 way = vec3(0.0, 1.0, 0.0);
uniform float spread = 0.7;
uniform float reach = 90.0;
uniform float fall = 60.0;
uniform float wide = 0.5;
uniform float level = 0.0;                       // altura del nodo sobre la mesa
uniform vec3 tone : source_color;
uniform float power = 3.0;
varying vec3 light;
float h(float n) { return fract(sin(n * 91.3458) * 47453.5453); }
vec3 path(vec3 d, float speed, float a) {
	vec3 p = d * speed * (1.0 - (1.0 - a) * (1.0 - a)) - vec3(0.0, fall * a * a, 0.0);
	if (p.y < -level) p.y = -level + (-level - p.y) * 0.35;
	return p;
}
""" + EYE + """void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	float n = t / life + r.x;
	float k = loops ? floor(n) : 0.0;
	float born = loops ? (k - r.x) * life : r.x * until;
	float age = (t - born) / life;
	light = vec3(0.0);
	if (t < 0.0 || born < 0.0 || born > until || age < 0.0 || age >= 1.0) VERTEX = vec3(0.0, -50.0, 0.0);
	else {
		float seed = r.y * 57.0 + k * 3.7;
		vec3 lean = vec3(h(seed) + h(seed + 1.0) - 1.0, h(seed + 2.0) + h(seed + 3.0) - 1.0, h(seed + 4.0) + h(seed + 5.0) - 1.0);
		vec3 d = normalize(normalize(way) + lean * 2.2 * spread);
		float speed = reach * (0.25 + 0.75 * h(seed + 6.0));
		vec3 head = path(d, speed, age);
		vec3 tail = path(d, speed, max(age - 0.10, 0.0));
		vec3 run = head - tail + vec3(0.0, 0.001, 0.0);
		vec3 across = normalize(cross(run, eye(MODEL_MATRIX, INV_VIEW_MATRIX)[2])) * wide * (0.5 + r.z);
		light = mix(mix(vec3(1.0), tone, clamp(0.2 + age * 1.4, 0.0, 1.0)), tone * 0.1, 0.5 - VERTEX.y) * power * (1.0 - age * age);
		VERTEX = (mix(tail, head, VERTEX.y + 0.5) + across * VERTEX.x * 2.0) * 0.01;
	}
}
void fragment() {
	ALBEDO = light;
	ALPHA = 0.0;
}
"""
## Humo o vapor. `ring` lo reparte en un circulo; si no, sale del centro.
const SMOKE := "shader_type spatial;\nrender_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;" + Forge.NOISE + EYE + """
uniform float t = -1.0;
uniform float until = 0.4;
uniform bool loops = false;
uniform float life = 1.0;
uniform float ring = 0.0;
uniform float climb = 40.0;
uniform float drift = 14.0;
uniform float size = 34.0;
uniform vec3 tone : source_color;
uniform float power = 0.2;
varying float fade;
varying vec2 seed;
void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	float n = t / life + r.x;
	float k = loops ? floor(n) : 0.0;
	float born = loops ? (k - r.x) * life : r.x * until;
	float age = (t - born) / life;
	fade = 0.0;
	seed = r.yz * 40.0 + k;
	if (t < 0.0 || born < 0.0 || born > until || age < 0.0 || age >= 1.0) VERTEX = vec3(0.0, -50.0, 0.0);
	else {
		float a = r.y * 6.2832;
		vec3 spot = vec3(cos(a), 0.0, sin(a) * 1.25) * (ring + drift * age * (0.4 + r.w)) + vec3(0.0, 4.0 + climb * age * (0.6 + 0.6 * r.z), 0.0);
		float turn = r.w * 6.28 + age * (r.z - 0.5) * 2.0;
		vec2 q = VERTEX.xy * size * (0.55 + 0.75 * age) * (0.7 + 0.6 * r.z);
		q = vec2(q.x * cos(turn) - q.y * sin(turn), q.x * sin(turn) + q.y * cos(turn));
		mat3 look = eye(MODEL_MATRIX, INV_VIEW_MATRIX);
		VERTEX = (spot + look[0] * q.x + look[1] * q.y) * 0.01;
		fade = smoothstep(0.0, 0.2, age) * (1.0 - age);
	}
}
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float n = noise(UV * 3.0 + seed) * 0.6 + noise(UV * 7.0 + seed) * 0.4;
	float a = smoothstep(0.0, 0.8, clamp((1.0 - d) * 1.5 - (1.0 - n) * 0.95, 0.0, 1.0));
	ALBEDO = tone * (0.55 + 0.6 * n);
	ALPHA = a * power * fade;
}
"""
## Rayo entre `a` y `b` que cambia de forma veinte veces por segundo.
const BOLT := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float t = 0.0;
uniform vec3 a;
uniform vec3 b;
uniform float amp = 6.0;
uniform float wide = 3.0;
uniform float seed = 0.0;
uniform vec3 tone : source_color;
uniform float power = 0.0;
varying float across;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453) - 0.5; }
vec3 point(float u) {
	float k = floor(u * 16.0 + 0.5);
	float now = floor(t * 20.0) + seed * 7.0;
	return mix(a, b, u) + vec3(h(vec2(k, now)), h(vec2(k + 31.0, now)), h(vec2(k + 67.0, now))) * 2.0 * amp * sin(u * 3.1416);
}
""" + EYE + """void vertex() {
	float u = UV.x;
	vec3 run = point(min(u + 0.0625, 1.0)) - point(max(u - 0.0625, 0.0));
	across = UV.y * 2.0 - 1.0;
	VERTEX = (point(u) + normalize(cross(run, eye(MODEL_MATRIX, INV_VIEW_MATRIX)[2])) * across * wide) * 0.01;
}
void fragment() {
	float d = abs(across);
	ALBEDO = (vec3(1.0) * smoothstep(0.22, 0.08, d) + tone * (1.0 - d) * (1.0 - d) * 0.8) * power;
	ALPHA = 0.0;
}
"""
## Hilo de luz en espiral alrededor del eje Y del nodo.
const COIL := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_back, depth_draw_never, shadows_disabled;
uniform vec4 shape = vec4(16.0, 80.0, 0.0, 170.0);   // radio al empezar y al acabar, altura al empezar y al acabar
uniform float turns = 1.0;
uniform float thick = 0.5;
uniform float bow = 1.5;
uniform vec3 tone : source_color;
uniform float power = 1.0;
varying float along;
void vertex() {
	along = VERTEX.y + 0.5;
	float g = along * turns * 6.2832;
	float r = mix(shape.x, shape.y, pow(along, bow));
	vec3 out_ = vec3(cos(g), 0.0, sin(g));
	vec3 run = normalize(vec3(-sin(g) * r * turns * 6.2832, shape.w - shape.z, cos(g) * r * turns * 6.2832));
	vec3 up = cross(out_, run);
	NORMAL = normalize(out_ * NORMAL.x + up * NORMAL.z);
	VERTEX = (out_ * r + vec3(0.0, mix(shape.z, shape.w, along), 0.0) + (out_ * VERTEX.x + up * VERTEX.z) * thick) * 0.01;
}
void fragment() {
	float k = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	ALBEDO = mix(tone, vec3(1.0), 0.5 * k) * power * k * smoothstep(0.0, 0.2, along) * smoothstep(1.0, 0.8, along);
	ALPHA = 0.0;
}
"""

var f: Forge
var at: Vector2                    # casilla de la maquina
var tone := Digital.CYAN
var facing := 1.0                  # -1 si esta montada girada media vuelta (las del rival)
var _pits: Array[Pit] = []


func _init(forge: Forge, place: Vector2, color: Color) -> void:
	f = forge
	at = place
	tone = color
	if f.root != null and f.root.transform.basis.z.z < -0.5: facing = -1.0


## 0-1 entre `from` y `to`, suave.
static func ramp(x: float, from: float, to: float) -> float:
	return smoothstep(from, to, x)


## Sube entre a y b y baja entre c y d.
static func swell(x: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, x) * (1.0 - smoothstep(c, d, x))


## Llega pasandose un poco, como una pieza que encaja.
static func land(x: float, from: float, to: float, over := 1.4) -> float:
	var u := clampf((x - from) / (to - from), 0.0, 1.0) - 1.0
	return u * u * ((over + 1.0) * u + over) + 1.0


func spot(dx := 0.0, dy := 0.0, height := 0.0) -> Vector3:
	return Forge.place(at.x + dx, at.y + dy, height)


# --- pozos -------------------------------------------------------------------------------------

## Pozo bajo una casilla, con su compuerta de ocho hojas y un marco que sube al abrirse.
class Pit:
	var f: Forge
	var at: Vector2                    # sitio en la mesa, aunque la maquina este girada
	var node: Node3D
	var lamp: OmniLight3D
	var _hole: Array = []
	var _size: Vector2
	var _rim: Node3D
	var _leaves: MeshInstance3D
	var _bright: float


	func _init(forge: Forge, place: Vector2, depth: float, tone: Color, ground: Texture2D, size := Vector2(31, 42), bright := 1.2) -> void:
		f = forge
		_size = size
		_bright = bright
		node = f.hub(Forge.place(place.x, place.y))
		var here := f.root.transform * node.position / S
		at = Vector2(here.x + Forge.CENTER_X, here.z)
		var corner := minf(size.x, size.y) * 0.29
		var edge := Forge.octagon(size.x, size.y, corner)
		f.model(["pit", size, depth, tone], func(n: Node3D) -> void:
			f.add(f.well(edge, depth), f.metal(Color(0.20, 0.25, 0.33), 0.5, 0.8), Transform3D.IDENTITY, n)
			f.add(f.prism(edge, -depth - 2.0, -depth), f.metal(Color(0.12, 0.15, 0.20), 0.6, 1.0), Transform3D.IDENTITY, n)
			for k: float in [0.35, 0.7]: f.add(f.frame(Forge.octagon(size.x + 0.3, size.y + 0.3, corner), Forge.octagon(size.x - 0.7, size.y - 0.7, corner - 0.3), -depth * k - 0.8, -depth * k + 0.8, 0.1), f.glow(tone, 1.8), Transform3D.IDENTITY, n, false),
			Transform3D.IDENTITY, node)
		var rim := f.frame(Forge.octagon(size.x + 3.6, size.y + 3.6, corner + 1.5), edge, -1, 2.2, 0.9)
		_rim = f.hub(Vector3.ZERO, node)
		f.add(rim, f.metal(Forge.SHELL, 0.28, 0.4), Transform3D.IDENTITY, _rim)
		_leaves = f.add(_leaf_mesh(edge), f.paint(LEAF, {"art": ground, "at": at, "tone": tone}), Transform3D(Basis.IDENTITY, Vector3(0, -0.06 * S, 0)), node, false)
		lamp = f.lamp(Vector3(0, -6.0 * S, 0), tone, 0.0, 0.9, node)
		pose(0.0)


	## 0 = cerrado, como si no estuviera; 1 = abierto.
	func pose(open: float, flare := 1.0) -> void:
		node.visible = open > 0.002
		if node.visible and _hole.is_empty(): _hole = f.cut(at.x, at.y, _size.x, _size.y)
		elif not node.visible and not _hole.is_empty():
			f.fill(_hole)
			_hole = []
		if not node.visible: return
		_rim.position.y = -3.4 * S * (1.0 - smoothstep(0.0, 0.35, open))
		lamp.light_energy = 0.42 * _bright * open * flare
		_leaves.visible = open < 0.999
		var paint: ShaderMaterial = _leaves.material_override
		paint.set_shader_parameter("slide", open * 1.08)
		paint.set_shader_parameter("dim", f.shade())


	## Ocho triangulos hasta el centro; UV lleva hacia donde se aparta cada uno.
	func _leaf_mesh(edge: PackedVector2Array) -> Mesh:
		return f._kept(["leaves", edge], func() -> Mesh:
			var tool := Forge._start()
			for i in 8:
				var a := edge[i]
				var b := edge[(i + 1) % 8]
				var away := (a + b) / 2.0 * S
				for corner: Array in [[a, Color(1, 0, 0)], [b, Color(0, 1, 0)], [Vector2.ZERO, Color(0, 0, 1)]]:
					tool.set_color(corner[1])
					tool.set_uv(away)
					tool.set_normal(Vector3.UP)
					tool.add_vertex(Forge._flat(corner[0], 0.0))
			return tool.commit())


func pit(place: Vector2, depth: float, ground: Texture2D, size := Vector2(31, 42), bright := 1.2) -> Pit:
	var out := Pit.new(f, place, depth, tone, ground, size, bright)
	_pits.append(out)
	return out


## Al soltar la maquina, sus huecos se tapan.
func close() -> void:
	for one: Pit in _pits: one.pose(0.0)


# --- enjambres ---------------------------------------------------------------------------------

func _swarm(mesh: Mesh, count: int, paint: ShaderMaterial, tones: Array, seeds := [], parent: Node3D = null, place := Vector3.ZERO) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = count
	f._rng.seed = count * 7 + 1
	for i in count:
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_color(i, (tones[i % tones.size()] as Color).srgb_to_linear() if not tones.is_empty() else Color.WHITE)
		many.set_instance_custom_data(i, seeds[i] if not seeds.is_empty() else Color(f._rng.randf(), f._rng.randf(), f._rng.randf(), f._rng.randf()))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = paint
	node.custom_aabb = EVERYWHERE
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = place
	(parent if parent != null else f.root).add_child(node)
	return node


func _quad() -> Mesh:
	return f._kept(["quad"], func() -> Mesh: return QuadMesh.new())


func cubes(code: String, count: int, tones: Array, values := {}, place := Vector3.ZERO, seeds := [], parent: Node3D = null) -> MultiMeshInstance3D:
	return _swarm(f._kept(["die"], func() -> Mesh: return BoxMesh.new()), count, f.paint(CUBES % code, values), tones, seeds, parent, place)


## Tonos de un enjambre: del color a casi blanco.
static func shades(color: Color, white := 0.6) -> Array:
	return range(9).map(func(i: int) -> Color: return color.lerp(Color.WHITE, white * i / 8.0))


func sparks(count: int, place: Vector3, values := {}, parent: Node3D = null) -> MultiMeshInstance3D:
	return _swarm(_quad(), count, f.paint(SPARKS, {"tone": AMBER, "level": place.y / S}.merged(values, true)), [], [], parent, place)


func smoke(count: int, place: Vector3, values := {}, parent: Node3D = null) -> MultiMeshInstance3D:
	return _swarm(_quad(), count, f.paint(SMOKE, {"tone": Color(0.36, 0.46, 0.58)}.merged(values, true)), [], [], parent, place)


static func tune(node: GeometryInstance3D, values: Dictionary) -> void:
	for key: String in values: (node.material_override as ShaderMaterial).set_shader_parameter(key, values[key])


# --- rayos y espirales -------------------------------------------------------------------------

func bolt(from: Vector3, to: Vector3, amp := 5.0, wide := 2.6, color := ICE) -> MeshInstance3D:
	var strip: Mesh = f._kept(["strip"], func() -> Mesh:
		var mesh := PlaneMesh.new()
		mesh.subdivide_width = 15
		return mesh)
	var item := f.add(strip, f.paint(BOLT, {"a": from / S, "b": to / S, "amp": amp, "wide": wide, "tone": color, "seed": f._rng.randf() * 9.0}), Transform3D.IDENTITY, null, false)
	item.custom_aabb = EVERYWHERE
	return item


## `shape`: radio al empezar y al acabar, altura al empezar y al acabar.
func coil(shape: Vector4, turns: float, thick: float, color: Color, parent: Node3D = null, bow := 1.5, long := 60) -> MeshInstance3D:
	var thread: Mesh = f._kept(["thread", long], func() -> Mesh:
		var mesh := CylinderMesh.new()
		mesh.top_radius = 1.0
		mesh.bottom_radius = 1.0
		mesh.height = 1.0
		mesh.radial_segments = 6
		mesh.rings = long
		mesh.cap_top = false
		mesh.cap_bottom = false
		return mesh)
	var item := f.add(thread, f.paint(COIL, {"shape": shape, "turns": turns, "thick": thick, "tone": color, "bow": bow}), Transform3D.IDENTITY, parent, false)
	item.custom_aabb = EVERYWHERE
	return item


# --- piezas sueltas ----------------------------------------------------------------------------

## Tornillo hexagonal.
func stud(place: Vector3, radius: float, parent: Node3D) -> void:
	f.add(f.prism(Forge.ngon(radius, 6), 0, radius * 0.8, 0.3), f.metal(Color(0.75, 0.80, 0.86), 0.25, 0.2), Transform3D(Basis.IDENTITY, place), parent)


## Tubo que se estira entre dos puntos en cada fotograma.
func strut(radius: float, material: Material, parent: Node3D = null) -> MeshInstance3D:
	return f.add(f.tube(radius, radius, 1.0, 16), material, Transform3D.IDENTITY, parent)


static func stretch(item: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var pose := Forge.span(a, b)
	pose.basis.y *= maxf((b - a).length() / S, 0.01)
	item.transform = pose


## Marco de luz alrededor de una casilla.
func frame_light(place: Vector2, color: Color, size := Vector2(35, 46)) -> Array:
	var item := f.add(f.frame(Forge.octagon(size.x, size.y, 11), Forge.octagon(size.x - 1.4, size.y - 1.4, 10.6), 0.2, 1.0, 0.1), f.ray_paint(color), Transform3D(Basis.IDENTITY, Forge.place(place.x, place.y)), null, false)
	return [item, f.lamp(Forge.place(place.x, place.y, 26), color, 0.0, 0.9)]


static func dial_frame(pair: Array, power: float) -> void:
	Forge.dial(pair[0], 1.7 * power)
	(pair[1] as OmniLight3D).light_energy = 0.1 * power
