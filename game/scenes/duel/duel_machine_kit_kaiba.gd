extends "res://scenes/duel/duel_machine_kaiba.gd"
## Taller de las maquinas de K16 y K23 (Pen de Kaiba): lo que comparten duel_machines_*_kaiba.gd y
## duel_monsters_*_kaiba.gd. Cartas que se apagan, se pudren, se cortan o se deshacen por filas, letras
## de metal, cajas a mano, fuego, estelas, cortinas de luz, barras de fuerza y chapas de siempre.
##
## Cada maquina lleva las horas de su trabajo en constantes: HOLD, donde espera a que el motor resuelva;
## FREE, cuando el duelo puede seguir, y ENDS. `now` es el reloj de motores y parpadeos: no se para
## mientras la maquina espera.

const RED := Color(1.0, 0.12, 0.07)
const HAZARD := Color(0.85, 0.55, 0.05)
const JADE := Color(0.25, 1.0, 0.55)
const GILT := Color(1.0, 0.78, 0.25)
## Como Forge.ORDER, pero de arriba abajo (`flip` 1: de abajo arriba).
const ROWS_ORDER := """
uniform float flip = 0.0;
float order(vec2 tile) { float v = (tile.y + 0.5) / 26.0; return (mix(v, 1.0 - v, flip) + 0.14 * fract(sin(tile.x * 12.9 + tile.y * 78.2) * 437.5)) / 1.14; }
"""
const CURTAIN := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tone : source_color;
uniform float power = 1.0;
uniform float t = 0.0;
uniform vec2 wide = vec2(400.0, 60.0);
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 p = UV * wide;
	float low = UV.y;
	float ray = 0.35 + 0.65 * h(vec2(floor(p.x * 0.8), 3.0));
	float beat = 0.7 + 0.3 * sin(t * 40.0 + h(vec2(floor(p.x * 0.8), 9.0)) * 30.0);
	float scan = 0.75 + 0.25 * sin(p.y * 2.2 - t * 60.0);
	float side = smoothstep(0.0, 0.015, UV.x) * smoothstep(1.0, 0.985, UV.x);
	float foot = smoothstep(0.90, 1.0, low);
	ALBEDO = (tone * (0.10 + 0.34 * ray * beat) * scan * mix(0.55, 1.0, low * low) + mix(tone, vec3(1.0), 0.6) * foot * 1.6) * side * power;
	ALPHA = 0.0;
}
"""


var now := 0.0                     # reloj de motores y parpadeos
var calm := 1.0                    # con 0 la mesa se queda clara: el jugador esta eligiendo
var level := 0.0                   # luz que pide esta maquina
var others := 0.0                  # y la que piden las demas que trabajan a la vez


## Una carta en alto se inclina hacia quien mira, tambien en las maquinas del rival.
func toward(angle: float) -> Basis:
	return Basis(Vector3.RIGHT, angle * facing)


## La mesa se oscurece lo que pida la maquina que mas lo necesite.
func power(value: float) -> void:
	level = value * calm
	f.set_power(maxf(level, others))


# --- chapas ------------------------------------------------------------------------------------

func shell() -> ShaderMaterial: return f.metal(Forge.SHELL, 0.24, 0.45, 0.85)
func steel() -> ShaderMaterial: return f.metal(Forge.STEEL, 0.26, 0.45)
func dark() -> ShaderMaterial: return f.metal(Forge.DARK, 0.3, 0.4)
func chrome() -> ShaderMaterial: return f.metal(Forge.CHROME, 0.15, 0.2, 1.0)
func black() -> ShaderMaterial: return f.metal(Color(0.05, 0.06, 0.085), 0.55, 0.3, 0.35)
func hazard() -> ShaderMaterial: return f.metal(HAZARD, 0.42, 0.5, 0.25)
func rubber() -> ShaderMaterial: return f.metal(Forge.RUBBER, 0.8, 0.0, 0.1)


# --- cartas y piezas ---------------------------------------------------------------------------

func lie(texture: Texture2D, place: Vector2, roll := 0.0, rows := false) -> MeshInstance3D:
	var c := f.card(texture)
	if rows: c.material_override = f.paint(Forge.PAPER.replace(Forge.ORDER, ROWS_ORDER), {"art": texture, "flip": 1.0 if roll > 1.0 else 0.0})
	c.transform = Transform3D(Basis(Vector3.UP, -roll), Forge.place(place.x, place.y, 0.4))
	tune(c, {"still": 1.0, "dim": f.shade(), "edge": tone})
	return c


## Cubos de una carta que viajan a `goal`. Se mueven con tune({"t": segundos}).
func shred(texture: Texture2D, place: Vector2, roll: float, goal: Vector2, values := {}, rows := false) -> MultiMeshInstance3D:
	var tones := Array(Digital.palette(texture))
	var seeds := []
	f._rng.seed = int(place.x)
	for i in tones.size(): seeds.append(Color((i % Digital.COLUMNS + 0.5) / Digital.COLUMNS, (i / Digital.COLUMNS + 0.5) / Digital.ROWS, f._rng.randf(), f._rng.randf()))
	var pose := Basis(Vector3.UP, -roll)
	var all := {"power": 0.8, "melt": 0.4, "trip": 0.7, "goal": Forge.place(goal.x, goal.y, 3) / S, "from": Forge.place(place.x, place.y, 0.6) / S, "pose": pose}
	if rows: all["flip"] = 1.0 if roll > 1.0 else 0.0
	all.merge(values, true)
	return cubes(VOYAGE.replace(Forge.ORDER, ROWS_ORDER) if rows else VOYAGE, tones.size(), tones, all, Vector3.ZERO, seeds)


func put(n: Node3D, mesh: Mesh, material: Material, x: float, y: float, z: float, basis := Basis.IDENTITY, shadow := true) -> MeshInstance3D:
	return f.add(mesh, material, Transform3D(basis, Vector3(x, y, z) * S), n, shadow)


## Plancha: poligono en X (derecha) e Y (arriba), con el grueso hacia Z.
func sheet(points: Array, thick: float, bevel := 0.8) -> Mesh:
	var poly := PackedVector2Array()
	for p: Array in points: poly.append(Vector2(p[0], -p[1]))
	return f.prism(poly, -thick / 2.0, thick / 2.0, bevel, true)

const UPRIGHT := Basis(Vector3.RIGHT, Vector3(0, 0, 1), Vector3(0, -1, 0))   # plancha de sheet() puesta de pie, mirando a +Z


## Letras de chapa: trazos rectos con bisel, de pie y mirando a +Z. `size` es el alto.
const LETTERS := {
	"F": [[[-3, -5], [-0.6, -5], [-0.6, -1.2], [2.4, -1.2], [2.4, 1.0], [-0.6, 1.0], [-0.6, 2.8], [3.4, 2.8], [2.4, 5], [-3, 5]]],
	"I": [[[-1.2, -5], [1.2, -5], [1.2, 5], [-1.2, 5]]],
	"N": [[[-3.6, -5], [-1.3, -5], [-1.3, 1.2], [1.3, -5], [3.6, -5], [3.6, 5], [1.3, 5], [1.3, -1.2], [-1.3, 5], [-3.6, 5]]],
	"A": [[[-4.2, -5], [-1.8, -5], [-1.2, -3.0], [1.2, -3.0], [1.8, -5], [4.2, -5], [1.3, 5], [-1.3, 5]]],
	"L": [[[-2.8, -5], [3.2, -5], [2.2, -2.8], [-0.4, -2.8], [-0.4, 5], [-2.8, 5]]],
	"K": [[[-3.4, -5], [-1.0, -5], [-1.0, -1.2], [0.0, -0.2], [2.0, -5], [4.4, -5], [1.6, 1.0], [4.0, 5], [1.4, 5], [-1.0, 1.6], [-1.0, 5], [-3.4, 5]]],
	"C": [[[-3.4, -2.6], [-1.4, -5], [3.4, -5], [3.4, -2.6], [-0.2, -2.6], [-1.0, -1.7], [-1.0, 1.7], [-0.2, 2.6], [3.4, 2.6], [3.4, 5], [-1.4, 5], [-3.4, 2.6]]],
}


func word(n: Node3D, value: String, at: Vector3, size: float, depth: float, material: Material, gap := 9.4, basis := UPRIGHT) -> void:
	for i in value.length():
		var x := (i - (value.length() - 1) / 2.0) * gap * size / 10.0
		var points := []
		for p: Array in LETTERS[value[i]][0]: points.append([p[0] * size / 10.0, p[1] * size / 10.0])
		var spot_ := at + Vector3(x, 0, 0)
		f.add(sheet(points, depth, size * 0.035), material, Transform3D(basis, spot_ * S), n)


func curtain(wide: float, tall: float, color: Color) -> MeshInstance3D:
	var quad: Mesh = f._kept(["curtain", wide, tall], func() -> Mesh:
		var mesh := QuadMesh.new()
		mesh.size = Vector2(wide, tall) * S
		return mesh)
	return f.add(quad, f.paint(CURTAIN, {"tone": color, "wide": Vector2(wide, tall)}), Transform3D.IDENTITY, null, false)


## Franjas de aviso amarillas y negras en un rectangulo de pie.
func stripes(n: Node3D, x: float, y: float, z: float, wide: float, tall: float, basis := UPRIGHT) -> void:
	put(n, sheet([[-wide / 2, -tall / 2], [wide / 2, -tall / 2], [wide / 2, tall / 2], [-wide / 2, tall / 2]], 1.0, 0.2), f.metal(Forge.RUBBER, 0.6, 0.2, 0.2), x, y, z, basis)
	var step := tall * 1.1
	var many := int(wide / step)
	for i in many:
		var a := -wide / 2 + (i + 0.15) * wide / many
		put(n, sheet([[a, -tall * 0.42], [a + step * 0.42, -tall * 0.42], [a + step * 0.42 + tall * 0.4, tall * 0.42], [a + tall * 0.4, tall * 0.42]], 1.3, 0.1), f.metal(HAZARD, 0.45, 0.5, 0.2), x, y, z, basis)


## Carta como la de Forge.card, que ademas se apaga (`dead`) o se pudre desde los bordes (`rot`).
const SICK_ADD := """
uniform float dead = 0.0;
uniform float rot = 0.0;
uniform float heat = 0.0;
uniform vec3 mold : source_color = vec3(0.2, 1.0, 0.25);
void vertex() {"""
const SICK_ART := """vec3 c = texture(art, UV).rgb;
	float grey = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(c, vec3(0.34, 0.38, 0.46) * grey * (0.75 + 0.25 * step(0.5, fract(UV.y * 60.0))), dead);
	vec2 from = min(UV, 1.0 - UV) * vec2(50.0, 72.0);
	float n = noise(UV * vec2(7.0, 10.0)) * 0.6 + noise(UV * vec2(18.0, 26.0) + 7.0) * 0.4;
	float eat = rot * 46.0 - min(from.x, from.y) - n * 20.0;
	float bad = smoothstep(-1.0, 3.0, eat) * step(0.001, rot);
	float vein = smoothstep(0.10, 0.0, abs(noise(UV * vec2(12.0, 17.0) + 3.0) - 0.5));
	c = mix(c, vec3(0.02, 0.05, 0.02) + mold * vein * 0.55, bad);
	vec3 burn = mold * smoothstep(3.5, 0.0, abs(eat)) * step(0.001, rot) * 1.7 + vec3(1.0, 0.35, 0.08) * heat;"""


func sick(texture: Texture2D, place: Vector2, roll := 0.0) -> MeshInstance3D:
	var c := f.card(texture)
	var code := Forge.PAPER.replace("render_mode cull_disabled;", "render_mode cull_disabled;" + Forge.NOISE).replace("void vertex() {", SICK_ADD)
	code = code.replace("vec3 c = texture(art, UV).rgb;", SICK_ART).replace("EMISSION = c * mix(emit, dim, still) +", "EMISSION = c * mix(emit, dim, still) + burn +")
	c.material_override = f.paint(code, {"art": texture, "mold": tone})
	c.transform = Transform3D(Basis(Vector3.UP, -roll), Forge.place(place.x, place.y, 0.4))
	tune(c, {"still": 1.0, "dim": f.shade(), "edge": tone})
	return c


## Trozo de carta (poligono en unidades de carta, centro 0,0) con canto; los cortes brillan al rojo.
const SLICE := """
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
""" + Forge.ORDER + """
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 cuts[3];
uniform vec3 along = vec3(-99.0);
uniform float heat = 0.0;
uniform float gone = 0.0;
uniform float dim = 1.0;
varying vec2 spot;
void vertex() { spot = (UV - 0.5) * vec2(50.0, 72.0); }
void fragment() {
	float limit = order(floor(clamp(UV, 0.001, 0.999) * vec2(18.0, 26.0)));
	if (limit < gone) discard;
	vec3 c = texture(art, clamp(UV, 0.0, 1.0)).rgb * dim * (1.0 - 0.6 * COLOR.r);
	for (int i = 0; i < 3; i++) {
		float d = abs(dot(spot, cuts[i].xy) - cuts[i].z);
		float on = smoothstep(along[i], along[i] - 3.0, dot(spot, vec2(-cuts[i].y, cuts[i].x)));
		c += (vec3(1.0, 0.92, 0.75) * smoothstep(0.7, 0.2, d) * 1.6 + vec3(1.0, 0.25, 0.04) * exp(-d * 0.6) * 0.65 + vec3(1.0, 0.45, 0.10) * COLOR.r * exp(-d * 2.0) * 2.0) * on * heat;
	}
	ALBEDO = c + vec3(0.2, 0.8, 1.0) * smoothstep(0.10, 0.0, limit - gone) * step(0.001, gone) * 1.4;
}
"""


func piece(points: PackedVector2Array, paint: Material, parent: Node3D) -> MeshInstance3D:
	var tool := Forge._start()
	var lid := Geometry2D.triangulate_polygon(points)
	var put_ := func(p: Vector2, y: float, wall: float) -> void:
		tool.set_uv(p / Vector2(50, 72) + Vector2(0.5, 0.5))
		tool.set_color(Color(wall, 0, 0))
		tool.set_normal(Vector3.UP)
		tool.add_vertex(Vector3(p.x, y, p.y) * S)
	for i: int in lid: put_.call(points[i], 0.0, 0.0)
	for i in points.size():
		var a := points[i]
		var b := points[(i + 1) % points.size()]
		for q: Array in [[a, 0.0], [b, 0.0], [b, -1.6], [a, 0.0], [b, -1.6], [a, -1.6]]: put_.call(q[0], q[1], 1.0)
	return f.add(tool.commit(), paint, Transform3D.IDENTITY, parent, false)


## Bola de fuego: esfera que hierve, de blanco a rojo y a humo. `age` 0-1.
const FIRE := "shader_type spatial;\nrender_mode unshaded, cull_disabled, shadows_disabled;" + """
uniform float age = 0.0;
uniform float seed = 0.0;
varying vec3 way;
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float n3(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y), mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z); }
float cloud(vec3 p) { return n3(p) * 0.5 + n3(p * 2.1 + 5.0) * 0.27 + n3(p * 4.3 + 9.0) * 0.15 + n3(p * 8.7 + 2.0) * 0.08; }
void vertex() {
	way = normalize(VERTEX);
	float n = cloud(way * 1.9 + vec3(seed, -age * 1.6, 0.0));
	VERTEX *= 0.72 + 0.75 * n;
}
void fragment() {
	float n = cloud(way * 2.6 + vec3(seed + 3.0, -age * 2.4, 1.0));
	float edge = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float hot = clamp(1.30 - age * 1.35 - (n - 0.5) * 2.2 - (1.0 - edge) * 0.25, 0.0, 1.4);
	if (n * 1.15 < (age - 0.45) * 1.7) discard;
	vec3 c = mix(vec3(0.035, 0.03, 0.035), vec3(0.75, 0.07, 0.01), smoothstep(0.10, 0.45, hot));
	c = mix(c, vec3(1.7, 0.50, 0.05), smoothstep(0.40, 0.75, hot));
	c = mix(c, vec3(2.4, 1.7, 0.8), smoothstep(0.75, 1.15, hot));
	ALBEDO = c;
}
"""


func fireball(radius: float, seed_: float) -> MeshInstance3D:
	var ball: Mesh = f._kept(["fireball"], func() -> Mesh:
		var mesh := SphereMesh.new()
		mesh.radius = S
		mesh.height = 2 * S
		mesh.radial_segments = 72
		mesh.rings = 36
		return mesh)
	var item := f.add(ball, f.paint(FIRE, {"seed": seed_}), Transform3D(Basis.from_scale(Vector3.ONE * radius), Vector3.ZERO), null, false)
	item.visible = false
	return item


func ball(radius: float, sides := 32) -> Mesh:
	return f._kept(["ball", radius, sides], func() -> Mesh:
		var mesh := SphereMesh.new()
		mesh.radius = radius * S
		mesh.height = 2 * radius * S
		mesh.radial_segments = sides
		mesh.rings = sides / 2
		return mesh)

## Cristal: casi nada de frente, brillo en los bordes y dos reflejos.
const GLASS := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_back, depth_draw_never, shadows_disabled;
uniform vec3 tone : source_color;
uniform float power = 1.0;
void fragment() {
	vec3 n = normalize(NORMAL);
	float k = clamp(dot(n, normalize(VIEW)), 0.0, 1.0);
	float shine = smoothstep(0.10, 0.0, abs(n.x + 0.45)) * 0.55 + smoothstep(0.05, 0.0, abs(n.x - 0.62)) * 0.35;
	ALBEDO = (tone * (0.05 + 0.9 * pow(1.0 - k, 2.5)) + vec3(0.75, 0.9, 1.0) * shine * smoothstep(-0.2, 0.3, 1.0 - abs(n.y))) * power;
	ALPHA = 0.10 * power;
}
"""


## Hilo de luz por una lista de puntos; `shown` (uniforme) dice que tramo se ve.
func thread(points: Array, thick: float, color: Color) -> MeshInstance3D:
	return f.add(Forge.hose(points, thick, 8), f.paint(Forge.SOFT, {"tone": color, "power": 0.0, "sharp": 0.8}), Transform3D.IDENTITY, null, false)


func arc(a: Vector3, b: Vector3, high: float, many := 40) -> Array:
	var out := []
	for i in many + 1:
		var u := i / float(many)
		out.append(a.lerp(b, u) + Vector3(0, high * S * sin(u * PI), 0))
	return out


## Estela: hilo grueso con cabeza blanca y cola que se apaga. `head` es por donde va (0-1).
const TRAIL := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tone : source_color;
uniform float power = 1.0;
uniform float head = 1.0;
uniform float long = 0.35;
varying float u;
void vertex() { u = UV.x; VERTEX += NORMAL * 0.0; }
void fragment() {
	float k = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float back = (head - u) / long;
	if (back < 0.0 || back > 1.0) discard;
	float a = pow(1.0 - back, 1.6);
	ALBEDO = mix(tone, vec3(1.0), a * a * 0.7 * k) * k * a * power;
	ALPHA = 0.0;
}
"""


func trail(points: Array, thick: float, color: Color, long := 0.35) -> MeshInstance3D:
	return f.add(Forge.hose(points, thick, 10), f.paint(TRAIL, {"tone": color, "power": 0.0, "long": long}), Transform3D.IDENTITY, null, false)


## Puntos repartidos por igual en una esfera.
static func globe(many: int) -> Array:
	return range(many).map(func(i: int) -> Vector3:
		var y := 1.0 - 2.0 * (i + 0.5) / many
		var r := sqrt(1.0 - y * y)
		return Vector3(cos(i * 2.39996) * r, y, sin(i * 2.39996) * r))


## Muelle por el eje Y, para bobinas y cables.
static func helix(radius: float, low: float, high: float, turns: float, steps := 0) -> Array:
	var many := steps if steps > 0 else int(turns * 18)
	var out := []
	for i in many + 1:
		var u := i / float(many)
		out.append(Vector3(cos(u * turns * TAU) * radius, lerpf(low, high, u), sin(u * turns * TAU) * radius) * S)
	return out


## Escotilla del suelo por la que sale una pieza redonda.
func hatch(place: Vector3, radius: float) -> Node3D:
	return f.model(["hatch", radius], func(n: Node3D) -> void:
		f.add(f.frame(Forge.ngon(radius + 3.4, 8, PI / 8), Forge.ngon(radius, 8, PI / 8), 0, 2.6, 0.9), f.metal(Forge.SHELL, 0.25, 0.4, 0.8), Transform3D.IDENTITY, n)
		for i in 4: stud(Vector3(cos(PI / 4 + i * PI / 2) * (radius + 1.7), 2.4, sin(PI / 4 + i * PI / 2) * (radius + 1.7)) * S, 1.1, n),
		Transform3D(Basis.IDENTITY, place))


## Carta en el aire, con reverso propio si se da.
func flying(front: Texture2D, back: Texture2D = null, size := Vector2(50, 72)) -> Node3D:
	var hub := f.hub()
	f.card(front, hub, size)
	if back != null: f.card(back, hub, size).transform = Transform3D(Basis(Vector3.BACK, PI), Vector3(0, -0.5, 0) * S)
	return hub


## `still` 1: la carta no toma luz de la escena; `lit` es la suya.
func bright(hub: Node3D, still: float, lit := 0.95) -> void:
	for c: MeshInstance3D in hub.get_children(): tune(c, {"still": still, "dim": lit, "edge": tone})


static func bow(a: Vector3, b: Vector3, high: float, u: float) -> Vector3:
	return a.lerp(b, u) + Vector3(0, high * S * sin(u * PI), 0)


## Pieza plana de luz, tumbada.
func pane(wide: float, deep: float, code: String, values: Dictionary, pose_ := Transform3D.IDENTITY, n: Node3D = null) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(wide, deep) * S
	return f.add(mesh, f.paint(code, values), pose_, n, false)


## Marco de luz tumbado en una casilla.
func outline(place: Vector2, color: Color, size := Vector2(35, 46), thick := 1.4) -> MeshInstance3D:
	return f.add(f.frame(Forge.octagon(size.x, size.y, 11), Forge.octagon(size.x - thick, size.y - thick, 11 - thick * 0.3), 0.2, 1.0, 0.1), f.ray_paint(color), Transform3D(Basis.IDENTITY, Forge.place(place.x, place.y)), null, false)


## Haz de luz que se estira con stretch(); no da sombra.
func laser(thick: float, color: Color) -> MeshInstance3D:
	var item := strut(thick, f.ray_paint(color))
	item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return item


## Barra de fuerza de siete luces: [poste, luces]. La primera luz es la mas cercana al jugador.
func gauge(place: Vector2, color: Color) -> Array:
	var post := f.model(["gauge"], func(n: Node3D) -> void:
		put(n, f.box(9.4, 6.4, 76, 2.4), dark(), 0, 3, 0)
		for z: float in [-37.0, 37.0]: put(n, f.box(11, 8.4, 6, 1.8), shell(), 0, 3.6, z),
		Transform3D(Basis.IDENTITY, Forge.place(place.x, place.y)))
	var cells := []
	for k in 7: cells.append(f.add(f.box(5.0, 2.0, 7.4, 1.0), f.lamp_paint(color, 0.1), Transform3D(Basis.IDENTITY, Vector3(0, 7.4, 29.0 - k * 9.7) * S), post, false))
	return [post, cells]


## `up`: 0 guardada, 1 fuera. `full(k)`: luz de cada una, 0-1.
static func pose_gauge(bar: Array, up: float, full: Callable) -> void:
	bar[0].position.y = lerpf(-12, 0, up) * S
	bar[0].visible = up > 0.01
	for k in 7: (bar[1][k] as MeshInstance3D).material_override.set_shader_parameter("power", 0.08 + 1.7 * float(full.call(k)))
