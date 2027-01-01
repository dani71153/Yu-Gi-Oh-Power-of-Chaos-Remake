extends "res://scenes/duel/lands_kaiba/land.gd"
## Forest (Pen de Kaiba, K52): la entrada se queda. Los pinos holograficos y el circuito que trae la magia
## (duel_machines_land_kaiba.gd, Grove) rodean la mesa sobre la ciudad de Kaiba, teñida de verde. No lleva foto
## ni mapa: todo se dibuja aqui.
##
## Cada golpe manda un anillo de luz por el circuito que inclina los pinos; el monstruo que gana fuerza enciende
## el borde de su casilla, y la que se vacia vuelve a dibujar su circuito de fuera adentro.

const CITY := "res://assets/relief/city.webp"     # tools/modern_fields_kaiba.py city
const STEP := 70.0                 # de un pino al siguiente
const FAR := -460.0                # hasta donde llega el bosque por el fondo
const TREES := [78.0, 64.0, 92.0]  # lo que miden los tres pinos, como en la entrada
const CLEAR := 9.0                 # lo que se apartan de la mesa

## El circuito de la entrada, en el mismo sitio: x, sus lineas; y, sus nudos; z, lo que hay encendido.
const CIRCUIT := """
float hash_(vec2 v) { return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453); }
float patch_(vec2 v) { vec2 i = floor(v), f = fract(v); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash_(i), hash_(i + vec2(1, 0)), f.x), mix(hash_(i + vec2(0, 1)), hash_(i + vec2(1, 1)), f.x), f.y); }
vec3 circuit(vec2 p) {
	vec2 v = p - vec2(245.0, 60.0), g = abs(fract(v / 39.0) - 0.5) * 39.0;
	float soft_ = fwidth(v.y) * 0.5;
	float w = patch_(v * 0.022) * 0.7 + patch_(v * 0.05) * 0.3;
	return vec3(smoothstep(1.1 + soft_, 0.35, min(g.x, g.y)), smoothstep(3.4 + soft_, 2.2, max(g.x, g.y)), w);
}
"""
## El lienzo del relieve enseña ALBEDO tal cual y se come los tonos mas bajos: aqui se calcula con luz de verdad
## y `lit_` lo pasa a pantalla.
const LIT := """
vec3 lit_(vec3 c) {
	c = mix(c * 12.92, 1.055 * pow(max(c, vec3(0.0001)), vec3(1.0 / 2.4)) - 0.055, step(0.0031308, c));
	return c + 0.027 * exp(-c * 9.0);
}
"""
const FLOOR := """
shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled;
%s
uniform sampler2D city : filter_linear_mipmap, repeat_disable;
uniform vec3 gone = vec3(0.0, 0.0, -100000.0);
varying vec2 real;
void vertex() {
	real = VERTEX.xy;
	VERTEX = seen(vec3(real, 0.0)).xyz;
}
void fragment() {
	if (front.w * passed(real) < 0.0) discard;
	vec2 at = (real - vec2(230.0, 0.0)) / vec2(570.0, 600.0);
	float town = texture(city, 1.0 - abs(mod(at, 2.0) - 1.0)).r;
	float here = smoothstep(-20.0, 90.0, distance(real, gone.xy) - gone.z);
	// Donde el campo ya se ha ido, la ciudad recupera su azul y enlaza con la mesa que vuelve.
	vec3 c = mix(vec3(0.070, 0.100, 0.180), vec3(0.045, 0.30, 0.050), here) * (town * town * 0.9 + town * 0.022)
		+ mix(vec3(0.46, 0.36, 0.18), vec3(0.16, 0.36, 0.14), here) * pow(town, 5.0) + mix(vec3(0.0010, 0.0014, 0.0034), vec3(0.0010, 0.0042, 0.0006), here);
	vec3 k = circuit(real);
	float lit = smoothstep(0.42, 0.62, k.z);
	// La savia corre a tramos por las lineas encendidas.
	vec2 lane = floor((real - vec2(245.0, 60.0)) / 39.0);
	float sap = pow(0.5 + 0.5 * sin(real.x * 0.050 - t * 1.9 + hash_(vec2(lane.y, 3.0)) * 40.0), 14.0) + pow(0.5 + 0.5 * sin(real.y * 0.050 + t * 1.7 + hash_(vec2(7.0, lane.x)) * 40.0), 14.0);
	vec3 glow = tone * k.x * lit * (0.15 + 0.05 * sin(t * 2.0 + k.z * 30.0) + 0.42 * sap) + tone * k.y * smoothstep(0.50, 0.66, k.z) * 0.20;
	float ring = ringed(real).z;
	glow += (mix(tone, vec3(0.60, 1.0, 0.45), 0.35) * (k.x * 1.25 + k.y * 0.6) + vec3(0.030, 0.42, 0.022) * (0.16 + town * 0.9)) * ring;
	c += glow * here;
	c *= 1.0 - 0.75 * hazy(real) - 0.35 * smoothstep(30.0, 0.0, table_edge(real)) * step(0.0, table_edge(real));
	ALBEDO = lit_(c);
}
"""
## Lo que mueve a un pino entero: crece cuando llega la onda, se mece y se inclina con los golpes.
const STAND := """
uniform vec3 gone = vec3(0.0, 0.0, -100000.0);
float risen(vec2 foot) {
	float u = clamp((front.w < 0.0 ? -passed(foot) : passed(foot)) / 130.0, 0.0, 1.0);
	u = min(u, clamp((distance(foot, gone.xy) - gone.z) / 130.0, 0.0, 1.0)) - 1.0;
	return u * u * (2.2 * u + 1.2) + 1.0;
}
vec3 stand(vec2 foot, vec3 p, float own, float up_) {
	p *= vec3(vec2(mix(0.5, 1.0, clamp(up_, 0.0, 1.0)) * smoothstep(0.01, 0.16, up_)), max(up_, 0.0));
	vec2 lean = vec2(sin(t * 1.3 + own * 6.3), cos(t * 1.1 + own * 9.0) * 0.5) * 0.028;
	for (int i = 0; i < 4; i++) {
		vec2 o = foot - blows[i].xy;
		float r = length(o), late = blows[i].z - r / 360.0;
		if (blows[i].w > 0.0 && late > 0.0) lean += o / max(r, 1.0) * blows[i].w * 0.46 * exp(-r * 0.0011) * sin(min(late * 8.0, 40.0)) * exp(-late * 2.3);
	}
	lean += vec2(sin(t * 24.0 + own * 50.0), cos(t * 21.0 + own * 70.0)) * 0.05 * surge;
	return vec3(foot + p.xy + lean * p.z, p.z * (1.0 - 0.5 * dot(lean, lean)));
}
"""
## UV: x, 1 si es luz y 2 si es la punta; y, su altura. (En un MultiMesh sin colores, COLOR llega a cero.)
const PINE := """
shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled;
%s
varying vec4 ink;                      // luz, brillo, punta y altura
varying vec3 normal_;
varying vec3 place;
varying float flash;
void vertex() {
	vec2 foot = MODEL_MATRIX[3].xy;
	float a = INSTANCE_CUSTOM.y * TAU, up_ = risen(foot);
	mat2 spin = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	place = stand(foot, vec3(spin * VERTEX.xy, VERTEX.z) * INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.z, up_);
	normal_ = vec3(spin * NORMAL.xy, NORMAL.z);
	VERTEX = seen(place).xyz;
	flash = ringed(foot).z;
	float sap = pow(0.5 + 0.5 * sin(UV.y * 5.0 - t * 1.6 + INSTANCE_CUSTOM.z * 30.0), 6.0);
	ink = vec4(min(UV.x, 1.0), 0.78 + 0.50 * sap, step(1.5, UV.x), UV.y);
}
void fragment() {
	vec3 n_ = normalize(normal_), look = normalize(eye.z > 0.0 ? eye - place : vec3(0.0, 0.72, 1.0));
	if (dot(n_, look) < 0.0) n_ = -n_;
	// Metal verde oscuro: cepillado a lo alto y con una banda fria donde refleja el cielo.
	float sun = 0.5 + 0.5 * dot(n_, vec3(-0.62, 0.20, 0.76)), rim = pow(1.0 - max(dot(n_, look), 0.0), 3.0);
	float grain = 0.82 + 0.36 * patch_(vec2(atan(n_.y, n_.x) * 26.0, place.z * 0.35));
	float shine = pow(max(dot(normalize(n_.xy + 0.0001), normalize(vec2(0.42, 0.91))), 0.0), 26.0);
	vec3 body = vec3(0.008, 0.052, 0.007) * (0.22 + 1.5 * sun * sun) * grain * mix(0.62, 1.15, ink.w) + tone * 0.030 * rim + vec3(0.014, 0.062, 0.062) * shine * grain;
	vec3 light = mix(vec3(0.165, 0.86, 0.075) * ink.y, vec3(0.90, 1.0, 0.85), ink.z);
	vec3 c = mix(body, light, ink.x) * (1.0 + 0.9 * flash) + tone * flash * 0.10;
	ALBEDO = lit_(c * (1.0 - 0.72 * hazy(place.xy)));
}
"""
## La luz que cada pino deja en el suelo y el resplandor de su punta (INSTANCE_CUSTOM.w, 1).
const HALO := """
shader_type spatial;
render_mode blend_add, unshaded, skip_vertex_transform, cull_disabled, shadows_disabled, fog_disabled, depth_draw_never;
%s
varying vec2 at;
varying vec3 ink;
void vertex() {
	vec2 foot = MODEL_MATRIX[3].xy;
	float up_ = risen(foot), tip = INSTANCE_CUSTOM.w, tall = MODEL_MATRIX[3].z * INSTANCE_CUSTOM.x;
	at = UV * 2.0 - 1.0;
	if (tip > 0.5) {
		vec3 p = stand(foot, vec3(0.0, 0.0, tall * 1.02), INSTANCE_CUSTOM.z, up_);
		vec3 a = to_screen * vec3(p.xy, 1.0) + up * p.z, b = to_screen * vec3(p.xy + vec2(1.0, 0.0), 1.0) + up * p.z;
		vec4 base = seen(p);
		VERTEX = base.xyz + vec3(VERTEX.x / 285.0 * aspect, VERTEX.y / 300.0, 0.0) * distance(a.xy / a.z, b.xy / b.z) * 9.0 * -base.z;
		ink = vec3(0.50, 0.95, 0.42) * 0.55;
	} else {
		VERTEX = seen(vec3(foot + VERTEX.xy * tall * 0.95, 0.8)).xyz;
		ink = vec3(0.020, 0.085, 0.014);
	}
	ink *= (1.0 + 1.4 * ringed(foot).z) * clamp(up_, 0.0, 1.0) * (1.0 - hazy(foot));
}
void fragment() {
	float r = max(1.0 - length(at), 0.0);
	ALBEDO = ink * r * r;
	ALPHA = 1.0;
}
"""
## La casilla. Gana fuerza: su borde se enciende y una luz lo recorre. Se vacia: el circuito vuelve a dibujarse.
const RUG := CIRCUIT + """
float rug_high(vec2 p) { return 0.0; }
vec4 rug(vec2 p) {
	vec3 k = circuit(at + p), leaf = vec3(0.15, 0.86, 0.06), pale = vec3(0.62, 1.0, 0.50);
	float d = cell(p), in_ = smoothstep(0.5, -0.5, d);
	vec4 c = vec4(0.0);
	float on = max(shown, 0.0);
	if (on > 0.0) {
		float run = pow(fract(atan(p.y - mid.y, p.x - mid.x) / TAU * 2.0 - t * 0.32), 4.0);
		c = over(c, mix(leaf, pale, 0.25 + 0.75 * run), smoothstep(1.9, 0.9, abs(d + 1.5)) * on * (0.72 + 0.28 * run));
		c.rgb += leaf * (in_ * 0.34 * exp(d * 0.17) + (1.0 - in_) * 0.26 * exp(-d * 0.26)) * (0.75 + 0.6 * run) * on;
		c.rgb += leaf * k.x * in_ * (0.35 + 0.35 * sin(t * 2.6 - length(p) * 0.11)) * on;
	}
	if (gap >= 0.0) {
		float into = 50.0 * smoothstep(0.0, 0.70, gap), calm = 1.0 - smoothstep(0.75, 1.7, gap);
		float drawn = smoothstep(into + 1.0, into - 3.0, -d) * in_;
		c.rgb += (leaf * k.x * 1.1 + pale * k.y * 0.8 + leaf * 0.05) * drawn * calm;
		c.rgb += pale * exp(-pow((-d - into) / 2.2, 2.0)) * in_ * (1.0 - smoothstep(0.60, 0.74, gap)) * 0.9;
		c.rgb += pale * k.x * exp(-length(p - mid) * 0.07) * smoothstep(0.58, 0.72, gap) * exp(-max(gap - 0.72, 0.0) * 4.5);
	}
	return c;
}
"""

static var _city: Texture2D
static var _meshes := []


func _init() -> void:
	tone = Color(0.42, 0.90, 0.24)
	motes = [{"many": 120, "speed": Vector3(3, 1, 15), "heights": Vector2(-4, 130), "size": 0.8, "swing": 9.0, "blink": 0.7, "one": Color(0.45, 1.0, 0.30), "two": Color(0.85, 1.0, 0.65), "power": 0.9, "add": true}]
	stain = Color(0.42, 1.0, 0.40, 0.85)
	lives = true
	rug = RUG
	ends = 1.75


func shaders(relief: Node2D) -> Array:
	return [FLOOR % (relief.COMMON + CIRCUIT + LIT), PINE % (relief.COMMON + CIRCUIT.replace("fwidth(v.y)", "0.0") + LIT + STAND), HALO % (relief.COMMON + STAND)]


func build(relief: Node2D, root: Node3D, common: Dictionary) -> Array:
	var codes_ := shaders(relief)
	var ground := MeshInstance3D.new()
	ground.mesh = relief._grid(120.0)
	var paints := [relief._paint(codes_[0], common.merged({"city": _town()}))]
	relief._put(ground, paints[0], root)
	var spots := _spots(relief._style)
	for k in 3:
		var some := spots.filter(func(spot: Dictionary) -> bool: return spot["kind"] == k)
		if some.is_empty(): continue
		paints.append(relief._paint(codes_[1], common))
		relief._put(_flock(_pine(k), some, 0.0, 0.0), paints[-1], root)
		paints.append(relief._paint(codes_[2], common))
		relief._put(_flock(_sheet(), some, TREES[k], 0.0), paints[-1], root)
		paints.append(relief._paint(codes_[2], common))
		relief._put(_flock(_sheet(), some, TREES[k], 1.0), paints[-1], root)
	return paints + relief.adrift(motes, root, common)


## Si el campo se va y no viene otro paisaje, los pinos se hunden por delante de la onda que lo borra.
func stir(relief: Node2D, paints: Array, _delta: float) -> void:
	var gone: Vector3 = relief.leaving()
	for paint: ShaderMaterial in paints: paint.set_shader_parameter("gone", gone)


# --- donde van ---------------------------------------------------------------------------------

## Un pino por cada hueco de una rejilla al tresbolillo, si desde esta camara no pisa ni tapa la mesa.
func _spots(style: Dictionary) -> Array:
	var result := []
	for j in 26:
		for i in 34:
			var own := Vector2(fposmod(sin(i * 12.9 + j * 78.2) * 437.5, 1.0), fposmod(sin(i * 39.3 + j * 11.1) * 217.3, 1.0))
			var foot := Vector2(-520 + (i + 0.5 * (j % 2)) * STEP, FAR + j * STEP * 0.86) + (own - Vector2(0.5, 0.5)) * STEP * 0.5
			var size := (0.8 + 0.12 * ((i * 7 + j * 3) % 4)) * 1.35
			var kind := (i + 2 * j) % 3
			if _clear(style, foot, size * 21.0, size * TREES[kind]): result.append({"foot": foot, "size": size, "kind": kind, "spin": own.x, "own": own.y})
	return result


func _clear(style: Dictionary, foot: Vector2, wide: float, tall: float) -> bool:
	var h: Basis = style["to_screen"]
	var back := h.inverse()
	if foot.y > 560.0 and absf(foot.x - 524.5) < 300.0: return false      # bajo la mano
	var seen := false
	for p: Vector3 in [Vector3(-wide, 0, 0.25 * tall), Vector3(wide, 0, 0.25 * tall), Vector3(0, wide, 0), Vector3(0, -wide, 0.25 * tall), Vector3(0, 0, tall)]:
		var q: Vector3 = h * Vector3(foot.x + p.x, foot.y + p.y, 1.0) + style["up"] * p.z
		if q.z <= 0.0001: return false
		var on := Vector2(q.x, q.y) / q.z
		seen = seen or DuelCamera.FIELD.has_point(on)
		var under := back * Vector3(on.x, on.y, 1.0)
		var d := (Vector2(under.x, under.y) / under.z - Vector2(524.5, 301.5)).abs()
		if maxf(maxf(d.x - 272.0, d.y - 249.0), (d.x + d.y - 480.0) * 0.707) < CLEAR: return false
	return seen


# --- piezas ------------------------------------------------------------------------------------

static func _town() -> Texture2D:
	if _city == null:
		var image := Image.new()
		image.load_webp_from_buffer(FileAccess.get_file_as_bytes(CITY))
		image.convert(Image.FORMAT_L8)
		image.generate_mipmaps()
		_city = ImageTexture.create_from_image(image)
	return _city


## La altura del pino va en el sitio de cada pieza para las laminas de luz; el propio pino la lleva en su malla.
func _flock(mesh: Mesh, spots: Array, tall: float, tip: float) -> MultiMeshInstance3D:
	var flock := MultiMesh.new()
	flock.transform_format = MultiMesh.TRANSFORM_3D
	flock.use_custom_data = true
	flock.mesh = mesh
	flock.instance_count = spots.size()
	for i in spots.size():
		var spot: Dictionary = spots[i]
		flock.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(spot["foot"].x, spot["foot"].y, tall)))
		flock.set_instance_custom_data(i, Color(spot["size"], spot["spin"], spot["own"], tip))
	var result := MultiMeshInstance3D.new()
	result.multimesh = flock
	return result


static func _sheet() -> QuadMesh:
	var sheet := QuadMesh.new()
	sheet.size = Vector2(2, 2)
	return sheet


## El pino de la entrada (Grove._build_pine), en medidas de la mesa y con la altura en Z.
static func _pine(k: int) -> ArrayMesh:
	if _meshes.is_empty(): _meshes = [null, null, null]
	if _meshes[k] != null: return _meshes[k]
	var tall: float = TREES[k]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tube := func(low: float, top: float, high: float, sides: int) -> Mesh:
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = low
		mesh.top_radius = top
		mesh.height = high
		mesh.radial_segments = sides
		mesh.rings = 1
		return mesh
	_add(tool, tube.call(8.0, 7.0, 4.0, 6), 2.0, 0.0, 0.0, tall)
	_add(tool, tube.call(2.4, 2.4, tall * 0.5, 8), tall * 0.25, 0.0, 0.0, tall)
	for i in 4:
		var r := lerpf(21.0, 8.0, i / 3.0)
		var y := tall * (0.28 + 0.19 * i)
		_add(tool, tube.call(r, r * 0.12, tall * 0.30, 7), y, i * 0.5 + k, 0.0, tall)
		var ring := TorusMesh.new()
		ring.inner_radius = r - 0.95
		ring.outer_radius = r + 0.95
		ring.rings = 7
		ring.ring_segments = 8
		_add(tool, ring, y - tall * 0.15, i * 0.5 + k, 1.0, tall)
	var ball := SphereMesh.new()
	ball.radius = 2.3
	ball.height = 4.6
	ball.radial_segments = 10
	ball.rings = 5
	_add(tool, ball, tall * 1.02, 0.0, 2.0, tall)
	_meshes[k] = tool.commit()
	return _meshes[k]


static func _add(tool: SurfaceTool, mesh: Mesh, high: float, turn: float, light: float, tall: float) -> void:
	var parts: Array = mesh.surface_get_arrays(0)
	var spin := Basis(Vector3.UP, turn)
	for i: int in parts[Mesh.ARRAY_INDEX]:
		var p: Vector3 = spin * parts[Mesh.ARRAY_VERTEX][i] + Vector3(0, high, 0)
		var out: Vector3 = spin * parts[Mesh.ARRAY_NORMAL][i]
		tool.set_uv(Vector2(light, clampf(p.y / tall, 0.0, 1.0)))
		tool.set_normal(Vector3(out.x, out.z, out.y))
		tool.add_vertex(Vector3(p.x, p.z, p.y))
