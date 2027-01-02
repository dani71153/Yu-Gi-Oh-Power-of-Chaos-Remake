extends Node2D
## Escenario 3D de los efectos de Kaiba (Pen de Kaiba, K15): piezas de metal con luces y sombras de
## verdad puestas sobre la mesa que se esta jugando, que sigue viva debajo.
##
## `_view` dibuja las piezas con fondo transparente; `_floor`, la luz y las sombras que reciben la
## mesa y las cartas. Este nodo junta las dos con lo que ya hay en pantalla y añade el resplandor.
## La camara sale de DuelCamera.style, asi que sirve con cualquiera, tambien con la mesa plana.
##
## Medidas en unidades de la mesa (800x600): place(x, y, altura). Las piezas las usa
## duel_machines_kaiba.gd.

const S := 0.01                    # unidades de la mesa -> mundo
const CENTER_X := 524.5
const TILT := 56.0                 # desde donde se ven las piezas altas; no cambia la mesa
const FRAME := Rect2(0, 0, 800, 600)
const TALLEST := 1440              # filas como mucho: en pantallas mayores se estira
const HOLES := 24
const SHADOW := 0.45               # luz que conserva la mesa donde una pieza le hace sombra
const SLOW := 1.0 / 38.0           # fotogramas mas lentos que esto: se dibuja con menos puntos

const STEEL := Color(0.44, 0.52, 0.62)
const DARK := Color(0.16, 0.20, 0.27)
const SHELL := Color(0.74, 0.79, 0.86)
const RUBBER := Color(0.035, 0.04, 0.05)
const CHROME := Color(0.9, 0.93, 0.97)

const LINEAR := """
vec3 to_linear(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 to_srgb(vec3 c) { return mix(c * 12.92, 1.055 * pow(max(c, vec3(0.0001)), vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c)); }
"""
const NOISE := """
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
"""
## Junta la mesa, su luz, las piezas y el resplandor. `charge` 0-1 pone en verde las luces de `cap`.
const JOIN := "shader_type canvas_item;\nrender_mode blend_disabled;" + LINEAR + """
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D pieces : repeat_disable, filter_linear;
uniform sampler2D ground : repeat_disable, filter_linear;
uniform sampler2D near_glow : repeat_disable, filter_linear;
uniform sampler2D far_glow : repeat_disable, filter_linear;
uniform float power = 0.0;
uniform vec4 cap = vec4(0.0);
uniform float charge = 0.0;
void fragment() {
	vec4 piece = texture(pieces, UV);
	vec3 table = to_linear(texture(screen, SCREEN_UV).rgb);
	vec2 inside = (UV - cap.xy) / max(cap.zw, vec2(0.0001));
	if (charge > 0.0 && inside.x > 0.0 && inside.x < 1.0 && inside.y > 0.0 && inside.y < 1.0) {
		float cyan = smoothstep(0.02, 0.14, min(table.g, table.b) - table.r) * smoothstep(1.0 - charge - 0.02, 1.0 - charge + 0.02, inside.x);
		float light = max(table.g, table.b);
		table = mix(table, vec3(0.10, 1.05, 0.30) * light, cyan * power);
	}
	table *= mix(vec3(1.0), to_linear(texture(ground, UV).rgb), power);
	vec3 c = to_linear(to_srgb(table) * (1.0 - clamp(piece.a, 0.0, 1.0)) + piece.rgb);
	c += texture(near_glow, UV).rgb * 0.95 + texture(far_glow, UV).rgb * 0.5;
	c = mix(c, 0.8 + 0.2 * (1.0 - exp(-(max(c, vec3(0.8)) - 0.8) / 0.35)), step(vec3(0.8), c));
	COLOR = vec4(to_srgb(c), 1.0);
}
"""
## Con bend(): el codigo del efecto trae `vec2 bent(vec2 at)`, que dice que punto de la mesa (800x600) se ve en cada uno.
const STRAIGHT := "texture(screen, SCREEN_UV)"
const BENT := "textureLod(screen, SCREEN_UV + (bent(UV * vec2(800.0, 600.0)) / vec2(800.0, 600.0) - UV) * vec2(dFdx(SCREEN_UV.x) / dFdx(UV.x), dFdy(SCREEN_UV.y) / dFdy(UV.y)), 0.0)"
## Lo que pasa de blanco, y su desenfoque en dos pasadas.
const HOT := "shader_type canvas_item;\nrender_mode blend_disabled;" + LINEAR + """
uniform sampler2D source : repeat_disable, filter_linear;
uniform vec2 dot_size;
void fragment() {
	vec3 sum = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		vec4 c = texture(source, UV + dot_size * (vec2(float(i % 2), float(i / 2)) - 0.5));
		sum += clamp(to_linear(max(c.rgb, vec3(0.0))) - 0.95, 0.0, 5.0);
	}
	COLOR = vec4(sum * 0.25, 1.0);
}
"""
const BLUR := """
shader_type canvas_item;
render_mode blend_disabled;
uniform sampler2D source : repeat_disable, filter_linear;
uniform vec2 dot_size;
void fragment() {
	vec3 sum = vec3(0.0);
	float all = 0.0;
	for (int i = -7; i <= 7; i++) {
		float w = exp(-float(i * i) / 18.0);
		sum += texture(source, UV + dot_size * float(i) * 1.5).rgb * w;
		all += w;
	}
	COLOR = vec4(sum / all, 1.0);
}
"""
## La mesa dentro del 3D: no se ve, pero tapa lo que hay por debajo salvo en los huecos.
const COVER := """
shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_always, cull_disabled, shadows_disabled;
uniform vec4 holes[24];
uniform int count = 0;
varying vec3 at;
float octagon(vec2 d, vec2 size, float cut) { d = abs(d); return max(max(d.x - size.x, d.y - size.y), (d.x + d.y - size.x - size.y + cut) * 0.7071); }
void vertex() { at = VERTEX; }
void fragment() {
	vec2 spot = at.xz * 100.0;
	for (int i = 0; i < count; i++) if (octagon(spot - holes[i].xy, holes[i].zw, min(holes[i].z, holes[i].w) * 0.29) < 0.0) discard;
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
"""
const GROUND := """
shader_type spatial;
render_mode diffuse_lambert, specular_disabled, ambient_light_disabled;
uniform float base = 0.5;
void fragment() { ALBEDO = vec3(1.0); EMISSION = vec3(base); ROUGHNESS = 1.0; }
"""
## Reflejo de estudio: franjas de luz para que el metal tenga brillos.
const STUDIO := """
shader_type sky;
void sky() {
	float u = atan(EYEDIR.x, -EYEDIR.z) / TAU + 0.5;
	float v = acos(clamp(EYEDIR.y, -1.0, 1.0)) / PI;
	float strip = smoothstep(0.035, 0.0, abs(v - 0.22)) * (0.5 + 0.5 * sin(u * TAU * 3.0)) * 3.2 + smoothstep(0.10, 0.02, abs(v - 0.05)) * 1.6;
	strip += smoothstep(0.03, 0.0, abs(v - 0.40)) * smoothstep(0.1, 0.4, sin(u * TAU * 2.0 + 0.8)) * 1.4;
	COLOR = mix(vec3(0.05, 0.08, 0.13), vec3(0.16, 0.24, 0.36), clamp(1.0 - v * 1.6, 0.0, 1.0)) + vec3(0.95, 0.98, 1.05) * strip;
}
"""
## Metal con vetas, juntas y desgaste.
const METAL := """
shader_type spatial;
uniform vec3 tone : source_color = vec3(0.62, 0.70, 0.80);
uniform float rough = 0.34;
uniform float metal = 0.9;
uniform float wear = 0.5;
varying vec3 at;
float h(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float n3(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y), mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z); }
void vertex() { at = VERTEX; }
void fragment() {
	float streak = n3(at * vec3(6.0, 90.0, 90.0)) * 0.5 + n3(at * 30.0) * 0.5;
	float dirt = n3(at * 9.0) * 0.6 + n3(at * 23.0) * 0.4;
	ALBEDO = tone * mix(0.72, 1.1, streak) * mix(1.0, 0.62 + 0.5 * dirt, wear);
	METALLIC = metal;
	ROUGHNESS = clamp(rough + (streak - 0.5) * 0.18 + (dirt - 0.5) * 0.2 * wear, 0.08, 1.0);
	SPECULAR = 0.6;
}
"""
const GLOW := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform vec3 tone : source_color;
uniform float power = 1.0;
void fragment() { ALBEDO = tone * power; }
"""
## Volumen de luz: mas denso donde la superficie mira a la camara.
const SOFT := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_back, depth_draw_never, shadows_disabled;
uniform vec3 tone : source_color;
uniform float power = 1.0;
uniform float sharp = 2.0;
uniform vec2 shown = vec2(-1.0, 2.0);
void fragment() {
	float k = pow(clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), sharp);
	ALBEDO = tone * power * k * step(shown.x, UV.x) * step(UV.x, shown.y);
	ALPHA = 0.0;
}
"""
const HALO := """
shader_type spatial;
render_mode blend_premul_alpha, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tone : source_color;
uniform float power = 1.0;
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment() {
	float d = length(UV * 2.0 - 1.0);
	float g = d < 0.18 ? mix(1.0, 0.42, d / 0.18) : d < 0.45 ? mix(0.42, 0.10, (d - 0.18) / 0.27) : mix(0.10, 0.0, min((d - 0.45) / 0.55, 1.0));
	ALBEDO = tone * power * g * g * (2.0 - g);
	ALPHA = 0.0;
}
"""
## Turno en que se deshace cada una de las 18 x 26 casillas de una carta, de derecha a izquierda.
const ORDER := """
float order(vec2 tile) { return (1.0 - (tile.x + 0.5) / 18.0 + 0.12 * sin(tile.y * 0.31) + 0.30 * fract(sin(tile.x * 12.9 + tile.y * 78.2) * 437.5) + 0.12) / 1.54; }
"""
## Carta que se curva, se retuerce y se deshace por casillas (`gone` 0-1). `still` 1 = plana, como
## las de la mesa, con la luz `dim`.
const PAPER := "shader_type spatial;\nrender_mode cull_disabled;" + ORDER + """
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 tint : source_color = vec3(0.70);
uniform float emit = 0.3;
uniform float twist = 0.0;
uniform float bend = 0.0;
uniform float gone = 0.0;
uniform float still = 0.0;
uniform float dim = 1.0;
uniform vec3 edge : source_color = vec3(0.2, 0.8, 1.0);
void vertex() {
	float g = VERTEX.z * 100.0 * twist;
	float x = VERTEX.x;
	VERTEX.x = x * cos(g);
	VERTEX.y += x * sin(g) + bend * sin(UV.y * PI);
	NORMAL = vec3(-sin(g), cos(g), 0.0);
}
void fragment() {
	float limit = order(floor(UV * vec2(18.0, 26.0)));
	if (limit < gone) discard;
	vec3 c = texture(art, UV).rgb;
	ALBEDO = c * tint * (1.0 - still);
	EMISSION = c * mix(emit, dim, still) + edge * smoothstep(0.10, 0.0, limit - gone) * step(0.001, gone) * 1.6;
	SPECULAR = 0.5 * (1.0 - still);
	ROUGHNESS = 0.55;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
"""

var root: Node3D                   # aqui cuelgan las piezas del efecto en curso
var camera: Camera3D
var charge := 0.0                  # luces de la capsula de LP en verde
var cap := Rect2()
var dim := 0.55                    # luz que le queda a la mesa
var guest: Node3D                  # piezas de un golpe en la mesa: ver join()
var alone := false                 # el invitado se ha quedado solo
var _view := SubViewport.new()
var _floor := SubViewport.new()
var _eye: Camera3D                 # la camara de _floor
var _ground: ShaderMaterial
var _cover: ShaderMaterial
var _lid: MeshInstance3D            # el plano de _cover
var _sun: DirectionalLight3D       # da en la mesa
var _back := BackBufferCopy.new()
var _join := ColorRect.new()
var _paint := ShaderMaterial.new()
var _bent := ""                    # el codigo de bend() en curso
var _glows: Array[SubViewport] = []
var _holes: Array = []             # {x, y, w, h}
var _shaders := {}
var _meshes := {}
var _paints := {}
var _models := {}                  # piezas fundidas: clave -> [[malla, material, sombra]]
var _power := 0.0
var _on := false
var _sharp := 1.0                  # parte de los puntos de la pantalla que se dibuja
var _slow := 0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	name = "Forge"
	var world := World3D.new()
	for port: SubViewport in [_view, _floor]:
		port.size = Vector2i(2, 2)
		port.world_3d = world
		port.transparent_bg = port == _view
		port.use_hdr_2d = true
		port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		port.positional_shadow_atlas_size = 0
		port.gui_disable_input = true
		add_child(port)
	_view.msaa_3d = Viewport.MSAA_4X
	_build_world()
	_build_glow()
	_back.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(_back)
	_join.position = FRAME.position
	_join.size = FRAME.size
	_join.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.shader = shader(JOIN)
	_paint.set_shader_parameter("pieces", _view.get_texture())
	_paint.set_shader_parameter("ground", _floor.get_texture())
	_paint.set_shader_parameter("near_glow", _glows[2].get_texture())
	_paint.set_shader_parameter("far_glow", _glows[4].get_texture())
	_join.material = _paint
	add_child(_join)
	_show(false)


func _build_world() -> void:
	var world := WorldEnvironment.new()
	var air := Environment.new()
	var sky := Sky.new()
	var studio := ShaderMaterial.new()
	studio.shader = shader(STUDIO)
	sky.sky_material = studio
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	air.background_mode = Environment.BG_CLEAR_COLOR
	air.sky = sky
	air.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	air.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	air.ambient_light_energy = 0.55
	air.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	world.environment = air
	_view.add_child(world)
	camera = Camera3D.new()
	camera.cull_mask = 1 | 4
	_view.add_child(camera)
	_eye = Camera3D.new()
	_eye.cull_mask = 2
	_floor.add_child(_eye)
	var plane := _sheet()
	for layer: int in [2, 4]:
		var sheet := MeshInstance3D.new()
		sheet.mesh = plane
		sheet.layers = layer
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheet.material_override = ShaderMaterial.new()
		sheet.material_override.shader = shader(GROUND if layer == 2 else COVER)
		if layer == 2: _ground = sheet.material_override
		else:
			_lid = sheet
			_cover = sheet.material_override
			_cover.render_priority = -128
		_view.add_child(sheet)
	_sun = _light(0.5, Vector3(0.45, -1.0, 0.30), Color.WHITE, 2, true)
	_light(0.95, Vector3(0.55, -1.0, 0.25), Color(0.94, 0.97, 1.0), 1, true)
	_light(0.35, Vector3(-0.7, -0.35, -0.6), Color(0.45, 0.75, 1.0), 1, false)   # contraluz frio desde el jugador


## La mesa en 3D: un plano, o con las orillas de los lados levantadas (duel_table_kaiba.gd).
static func _sheet() -> Mesh:
	var high: float = DuelCamera.style.get("ledge", 0.0) * S
	if high <= 0.0:
		var plane := PlaneMesh.new()
		plane.size = Vector2(60, 60)
		return plane
	var wall := DuelCamera.WALL_BODY * S
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var profile := [Vector2(-30, high), Vector2(-wall.y, high), Vector2(-wall.x, 0), Vector2(wall.x, 0), Vector2(wall.y, high), Vector2(30, high)]
	for i in 5:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[i + 1]
		for corner: Array in [[a, -30.0], [b, -30.0], [b, 30.0], [a, -30.0], [b, 30.0], [a, 30.0]]: tool.add_vertex(Vector3(corner[0].x, corner[0].y, corner[1]))
	return tool.commit()


func _light(energy: float, way: Vector3, tone: Color, layer: int, shadow: bool) -> DirectionalLight3D:
	var sun := DirectionalLight3D.new()
	sun.light_energy = energy
	sun.light_color = tone
	sun.light_cull_mask = layer
	sun.layers = layer             # cada camara solo cuenta los soles que ve
	sun.shadow_enabled = shadow
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 45.0
	sun.shadow_blur = 1.4
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 0.6
	sun.transform = Transform3D(Basis.looking_at(way), Vector3.ZERO)
	_view.add_child(sun)
	return sun


func _build_glow() -> void:
	var source: SubViewport = _view
	for step: Array in [[HOT, Vector2(400, 300), Vector2(0.0025, 0.0033)], [BLUR, Vector2(400, 300), Vector2(0.0025, 0)], [BLUR, Vector2(400, 300), Vector2(0, 0.00333)],
			[BLUR, Vector2(100, 75), Vector2(0.01, 0)], [BLUR, Vector2(100, 75), Vector2(0, 0.01333)]]:
		var port := SubViewport.new()
		port.size = Vector2i(step[1])
		port.use_hdr_2d = true
		port.disable_3d = true
		port.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var rect := ColorRect.new()
		rect.size = step[1]
		rect.material = ShaderMaterial.new()
		rect.material.shader = shader(step[0])
		rect.material.set_shader_parameter("source", source.get_texture())
		rect.material.set_shader_parameter("dot_size", step[2])
		port.add_child(rect)
		add_child(port)
		_glows.append(port)
		source = port


# --- encender y apagar -------------------------------------------------------------------------

func active() -> bool:
	return _on


## Empieza un efecto: escenario vacio con la camara de ahora.
func open(dark := 0.55) -> void:
	var staying := _staying()
	if staying: root.remove_child(guest)
	_shut()
	if DisplayServer.get_name() == "headless": return
	root = Node3D.new()
	_view.add_child(root)
	if staying: root.add_child(guest)
	dim = dark
	_on = true
	_aim()
	set_power(0.0)
	_show(true)


func close() -> void:
	if not _staying(): return _shut()
	for piece: Node in root.get_children():
		if piece != guest: piece.queue_free()
	_holes.clear()
	_cut()
	charge = 0.0
	bend("")
	alone = true


## Sitio para un golpe en la mesa (duel_field_damage_kaiba.gd): se cuela en el escenario de la maquina que
## este trabajando y, si ella acaba antes, se queda con el. null si aqui no se dibuja.
func join(dark := 0.55) -> Node3D:
	if _staying(): return guest
	if root == null:
		open(dark)
		if root == null: return null
		alone = true
	guest = hub()
	return guest


func dismiss() -> void:
	if not _staying(): return
	guest.queue_free()
	guest = null
	if alone: _shut()


## Monta un efecto sin que se vea y lo dibuja en esos momentos: sus materiales se compilan ahora y no en mitad de
## un ataque.
func rehearse(make: Callable, times: Array) -> void:
	if _on or root != null or DisplayServer.get_name() == "headless": return
	var stage := Node3D.new()
	_view.add_child(stage)
	root = stage
	_aim()          # hay ataques que preguntan donde esta la camara
	_show(false)
	var middle := camera.frustum_offset * 3.0 / camera.near if camera.projection == Camera3D.PROJECTION_FRUSTUM else Vector2.ZERO
	stage.transform = camera.transform * Transform3D(Basis.from_scale(Vector3.ONE * 0.01), Vector3(middle.x, middle.y, -3))
	var rig: RefCounted = make.call()
	root = null
	for t: float in times:
		if _on: break
		rig.struck = true
		rig.pose(t)
		_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		if _bent != "" and t == times[0]: stage.add_child(_swatch())
		await RenderingServer.frame_post_draw
	stage.queue_free()
	if not _on: bend("")


## Un cuadro aparte con el material de la mesa doblada, para compilarlo sin que se vea.
func _swatch() -> SubViewport:
	var port := SubViewport.new()
	port.size = Vector2i(4, 4)
	port.disable_3d = true
	port.render_target_update_mode = SubViewport.UPDATE_ONCE
	var rect := ColorRect.new()
	rect.size = Vector2(4, 4)
	rect.material = _paint.duplicate()
	port.add_child(rect)
	return port


func _staying() -> bool:
	return root != null and is_instance_valid(guest) and guest.get_parent() == root


func _shut() -> void:
	alone = false
	if root != null:
		root.queue_free()
		root = null
	_holes.clear()
	_cut()
	charge = 0.0
	bend("")
	_on = false
	_show(false)


func _show(yes: bool) -> void:
	_back.visible = yes
	_join.visible = yes
	for port: SubViewport in [_view, _floor] + _glows: port.render_target_update_mode = SubViewport.UPDATE_ALWAYS if yes else SubViewport.UPDATE_DISABLED
	if not yes:
		_view.size = Vector2i(2, 2)
		_floor.size = Vector2i(2, 2)


## 0 = la mesa como siempre; 1 = la luz del efecto entera.
func set_power(value: float) -> void:
	_power = value
	_ground.set_shader_parameter("base", _encoded(dim * SHADOW))
	_sun.light_energy = pow(_encoded(dim) - _encoded(dim * SHADOW), 2.2) / 0.879
	_paint.set_shader_parameter("power", value)
	_paint.set_shader_parameter("charge", charge)
	_paint.set_shader_parameter("cap", Vector4(cap.position.x / 800.0, cap.position.y / 600.0, cap.size.x / 800.0, cap.size.y / 600.0))


## Lo que queda de la luz de la mesa: con esto una pieza sin sombrear se ve igual que el suelo.
func shade() -> float:
	return _encoded(lerpf(1.0, dim, _power))


## El renderizador toma ALBEDO y EMISSION como colores de pantalla, y suma cada luz con sombra ya
## pasada a esa escala: por eso las cuentas de la luz de la mesa se hacen en ella.
static func _encoded(light: float) -> float:
	return pow(light, 1.0 / 2.2)


## Un equipo flojo dibuja el 3D con menos puntos en vez de ir a saltos.
func _process(delta: float) -> void:
	if not _on: return
	_slow = _slow + 1 if delta > SLOW else maxi(_slow - 1, 0)
	if _slow < 12 or _sharp < 0.5: return
	_slow = 0
	_sharp *= 0.7
	_fit()


func _fit() -> void:
	var tall := minf(600.0 * absf(get_viewport().get_screen_transform().get_scale().y * get_global_transform_with_canvas().get_scale().y), TALLEST) * _sharp if is_inside_tree() else 600.0
	var size := Vector2i(int(tall * 4.0 / 3.0), int(tall)).max(Vector2i(400, 300))
	if _view.size != size: _view.size = size
	var half := size / 2
	if _floor.size != half: _floor.size = half


## Camara que ve la mesa exactamente como la proyecta DuelCamera.
func _aim() -> void:
	_fit()
	var h: Basis = DuelCamera.style["to_screen"] if DuelCamera.enabled() else Basis.IDENTITY
	var slope := Vector2(h.x.z, h.y.z)
	root.transform = Transform3D.IDENTITY
	if slope.length() < 1e-6:
		# Mesa plana: camara recta y la altura se inclina hacia el fondo.
		var w := h.z.z
		root.transform = Transform3D(Basis(Vector3(h.x.x, 0, h.x.y) / w, Vector3(0, 1, -0.72), Vector3(h.y.x, 0, h.y.y) / w),
			Vector3((h.x.x * CENTER_X + h.z.x) / w - 400.0, 0, (h.x.y * CENTER_X + h.z.y) / w - 300.0) * S)
		for lens: Camera3D in [camera, _eye]:
			lens.projection = Camera3D.PROJECTION_ORTHOGONAL
			lens.size = 600.0 * S
			lens.near = 0.1
			lens.far = 40.0
			lens.transform = Transform3D(Basis(Vector3.RIGHT, Vector3(0, 0, -1), Vector3.UP), Vector3(0, 20, 0))
		_lid.transform = root.transform
		return
	_lid.transform = Transform3D.IDENTITY
	var r := slope.length()
	var length := r / sin(deg_to_rad(TILT))
	var one := Vector2(h.x.x, h.x.y)
	var two := Vector2(h.y.x, h.y.y)
	var across := one * slope.y - two * slope.x
	var focal := across.length() / (r * length)
	var up := across.orthogonal().normalized()
	if up.y > 0.0: up = -up
	var middle := (one * slope.x + two * slope.y) / (r * r) - up * focal / tan(deg_to_rad(TILT))
	var seen := func(column: Vector3) -> Vector3:   # columna de la homografia -> ejes de la camara
		return Vector3((column.x - middle.x * column.z) / focal, -(column.y - middle.y * column.z) / focal, -column.z) / length
	var x: Vector3 = seen.call(h.x)
	var z: Vector3 = seen.call(h.y)
	var at: Vector3 = seen.call(h.z) + x * CENTER_X
	var near := 0.5
	var k := near / focal
	for lens: Camera3D in [camera, _eye]:
		lens.transform = Transform3D(Basis(x, z.cross(x), z), at * S).affine_inverse()
		lens.projection = Camera3D.PROJECTION_FRUSTUM
		lens.size = 600.0 * k
		lens.near = near
		lens.far = 90.0
		lens.frustum_offset = Vector2(400.0 - middle.x, middle.y - 300.0) * k


## Punto a esa altura que se ve justo en `spot` (pantalla), en las medidas de place().
func above(spot: Vector2, height: float) -> Vector3:
	var flat := DuelCamera.unproject(spot)
	var foot := place(flat.x, flat.y)
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL: return foot + Vector3(0, height, 0.72 * height) * S
	var eye := camera.transform.origin
	return foot.lerp(eye, height * S / eye.y)


## Donde se ve en pantalla (800x600) un punto en las medidas de place().
func seen(point: Vector3) -> Vector2:
	return camera.unproject_position(root.transform * point if root != null else point) * 600.0 / _view.size.y


## Puntos de pantalla que mide alli una unidad de mesa.
func scale_at(point: Vector3) -> float:
	return seen(point).distance_to(seen(point + camera.transform.basis.x.normalized() * S))


## Dobla la mesa de verdad, con sus cartas: `code` trae `bent` (ver BENT) y `values`, sus datos. Se llama en cada
## fotograma; "" la deja lisa. De camara recibe `to_screen`, `to_table` y `eye`, medido desde `middle`.
func bend(code: String, values := {}, middle := Vector2(525, 300)) -> void:
	if code != _bent:
		_bent = code
		_paint.shader = shader(JOIN if code == "" else JOIN.replace("repeat_disable, filter_nearest", "repeat_disable, filter_linear").replace("void fragment()", code + "void fragment()").replace(STRAIGHT, BENT))
	if code == "": return
	var h: Basis = DuelCamera.style["to_screen"] if DuelCamera.enabled() else Basis.IDENTITY
	var eye := Vector3.ZERO
	if camera.projection == Camera3D.PROJECTION_FRUSTUM: eye = camera.transform.origin / S - Vector3(middle.x - CENTER_X, 0, middle.y)
	for key: String in values: _paint.set_shader_parameter(key, values[key])
	_paint.set_shader_parameter("to_screen", h)
	_paint.set_shader_parameter("to_table", h.inverse())
	_paint.set_shader_parameter("eye", eye)


# --- huecos de la mesa -------------------------------------------------------------------------

## Abre un hueco octogonal; `wide` y `tall` son semilados. Devuelve su sitio para cerrarlo.
func cut(x: float, y: float, wide: float, tall: float) -> Array:
	var hole := [x, y, wide, tall]
	_holes.append(hole)
	_cut()
	return hole


func fill(hole: Array) -> void:
	_holes = _holes.filter(func(other: Array) -> bool: return not is_same(other, hole))
	_cut()


func _cut() -> void:
	var list := PackedVector4Array()
	for hole: Array in _holes: list.append(Vector4(hole[0] - CENTER_X, hole[1], hole[2], hole[3]))
	_cover.set_shader_parameter("count", mini(list.size(), HOLES))
	list.resize(HOLES)
	_cover.set_shader_parameter("holes", list)


# --- materiales --------------------------------------------------------------------------------

func shader(code: String) -> Shader:
	if not _shaders.has(code):
		_shaders[code] = Shader.new()
		_shaders[code].code = code
	return _shaders[code]


func paint(code: String, values := {}) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = shader(code)
	for key: String in values: out.set_shader_parameter(key, values[key])
	return out


## Los metales y luces fijos se comparten: menos cambios de material al dibujar.
func _shared(key: Array, code: String, values: Dictionary) -> ShaderMaterial:
	if not _paints.has(key): _paints[key] = paint(code, values)
	return _paints[key]


func metal(tone := STEEL, rough := 0.28, wear := 0.45, shine := 0.9) -> ShaderMaterial:
	return _shared([tone, rough, wear, shine], METAL, {"tone": tone, "rough": rough, "wear": wear, "metal": shine})


func glow(tone: Color, power := 2.0) -> ShaderMaterial:
	return _shared([tone, power], GLOW, {"tone": tone, "power": power})


## Luz cuyo brillo cambia durante el efecto.
func lamp_paint(tone: Color, power := 2.0) -> ShaderMaterial:
	return paint(GLOW, {"tone": tone, "power": power})


## Linea de luz que se suma a lo de detras: se apaga sin pasar por negro.
func ray_paint(tone: Color, power := 0.0) -> ShaderMaterial:
	return paint(SOFT, {"tone": tone, "power": power, "sharp": 0.01})


## Hueco para un material propio dentro de un modelo guardado (ver model).
func slot(index: int) -> ShaderMaterial:
	return _shared(["slot", index], GLOW, {"tone": Color.WHITE})


# --- colocar -----------------------------------------------------------------------------------

static func place(x: float, y: float, height := 0.0) -> Vector3:
	return Vector3((x - CENTER_X) * S, (height + DuelCamera.lift(Vector2(x, y), DuelCamera.WALL_BODY)) * S, y * S)


func add(mesh: Mesh, material: Material, at := Transform3D.IDENTITY, parent: Node3D = null, shadow := true) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.material_override = material
	item.transform = at
	if not shadow: item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else root).add_child(item)
	return item


func hub(at := Vector3.ZERO, parent: Node3D = null) -> Node3D:
	var node := Node3D.new()
	node.position = at
	(parent if parent != null else root).add_child(node)
	return node


## Lampara. El renderizador admite ocho a la vez sobre la mesa.
func lamp(at: Vector3, tone: Color, energy: float, reach: float, parent: Node3D = null) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = tone
	light.light_energy = energy * 0.42
	light.omni_range = reach
	light.omni_attenuation = 1.3
	(parent if parent != null else root).add_child(light)
	return light


func halo(at: Vector3, size: float, tone: Color, power := 1.0, parent: Node3D = null) -> MeshInstance3D:
	var quad: QuadMesh = _kept(["halo", size], func() -> Mesh:
		var mesh := QuadMesh.new()
		mesh.size = Vector2.ONE * size * S
		return mesh)
	return add(quad, paint(HALO, {"tone": tone, "power": power}), Transform3D(Basis.IDENTITY, at), parent, false)


## Pieza hecha de muchas: `make` la monta una vez, se funde por materiales y se guarda. `own` son los
## materiales de esta copia, en el orden de slot().
func model(key: Array, make: Callable, at := Transform3D.IDENTITY, parent: Node3D = null, own := []) -> Node3D:
	var node := hub(Vector3.ZERO, parent)
	node.transform = at
	if not _models.has(key):
		var draft := Node3D.new()
		make.call(draft)
		_models[key] = _fuse(draft)
		draft.free()
	for part: Array in _models[key]:
		var material: Material = part[1]
		for i in own.size():
			if is_same(material, slot(i)): material = own[i]
		add(part[0], material, Transform3D.IDENTITY, node, part[2])
	return node


static func _fuse(draft: Node3D) -> Array:
	var groups := {}
	_gather(draft, Transform3D.IDENTITY, groups)
	var out := []
	for key: Array in groups:
		var tool := SurfaceTool.new()
		for piece: Array in groups[key]: tool.append_from(_indexed(piece[0]), 0, piece[1])
		out.append([tool.commit(), key[0], key[1]])
	return out


## SurfaceTool pierde las mallas sin indice (prism, frame, well) si se juntan con una que lo tiene (tubo, bola).
static func _indexed(mesh: Mesh) -> Mesh:
	if not mesh is ArrayMesh: return mesh
	var index: Variant = mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
	if index != null and not (index as PackedInt32Array).is_empty(): return mesh
	var tool := SurfaceTool.new()
	tool.create_from(mesh, 0)
	tool.index()
	return tool.commit()


static func _gather(node: Node3D, at: Transform3D, groups: Dictionary) -> void:
	for child: Node3D in node.get_children():
		var here := at * child.transform
		if child is MeshInstance3D:
			var key := [child.material_override, child.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF]
			if not groups.has(key): groups[key] = []
			groups[key].append([child.mesh, here])
		_gather(child, here, groups)


static func dial(item: MeshInstance3D, power: float) -> void:
	item.visible = power > 0.004
	(item.material_override as ShaderMaterial).set_shader_parameter("power", power)


## Carta en el aire: Y es su cara y Z baja hacia su pie.
func card(texture: Texture2D, parent: Node3D = null, size := Vector2(50, 72)) -> MeshInstance3D:
	var sheet: PlaneMesh = _kept(["card", size], func() -> Mesh:
		var mesh := PlaneMesh.new()
		mesh.size = size * S
		mesh.subdivide_width = 14
		mesh.subdivide_depth = 22
		return mesh)
	return add(sheet, paint(PAPER, {"art": texture}), Transform3D.IDENTITY, parent)


# --- formas ------------------------------------------------------------------------------------

func _kept(key: Array, make: Callable) -> Mesh:
	if not _meshes.has(key): _meshes[key] = make.call()
	return _meshes[key]


static func octagon(wide: float, tall: float, cut_: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(cut_ - wide, -tall), Vector2(wide - cut_, -tall), Vector2(wide, cut_ - tall), Vector2(wide, tall - cut_),
		Vector2(wide - cut_, tall), Vector2(cut_ - wide, tall), Vector2(-wide, tall - cut_), Vector2(-wide, cut_ - tall)])


static func ngon(radius: float, sides: int, turn := 0.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in sides: out.append(Vector2.from_angle(TAU * i / sides + turn) * radius)
	return out


static func _flat(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x * S, y * S, p.y * S)


## Cara plana; `normal` obliga a que mire hacia ese lado.
static func face(tool: SurfaceTool, q: Array, normal := Vector3.ZERO) -> void:
	var own: Vector3 = (q[2] - q[0]).cross(q[1] - q[0])
	var out := normal if normal != Vector3.ZERO else own.normalized()
	var order := [0, 1, 2] if q.size() == 3 else [0, 1, 2, 0, 2, 3]
	if own.dot(out) < 0.0: order.reverse()   # Godot dibuja el lado horario
	for i: int in order:
		tool.set_normal(out)
		tool.add_vertex(q[i])


static func _area(poly: PackedVector2Array) -> float:
	var sum := 0.0
	for i in poly.size(): sum += poly[i].cross(poly[(i + 1) % poly.size()])
	return sum


static func shrink(poly: PackedVector2Array, by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var side := 1.0 if _area(poly) > 0.0 else -1.0
	for i in poly.size():
		var a := (poly[i] - poly[i - 1]).normalized().orthogonal() * -side
		var b := (poly[(i + 1) % poly.size()] - poly[i]).normalized().orthogonal() * -side
		out.append(poly[i] + (a + b) / maxf(1.0 + a.dot(b), 0.35) * by)
	return out


static func _start() -> SurfaceTool:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	return tool


## Prisma de pie con el borde de arriba biselado; `closed` le pone tambien suelo.
func prism(poly: PackedVector2Array, low: float, high: float, bevel := 1.2, closed := false) -> Mesh:
	return _kept([poly, low, high, bevel, closed], func() -> Mesh:
		var tool := _start()
		var out := poly.duplicate()
		if _area(out) < 0.0: out.reverse()
		var top := shrink(out, bevel)
		var n := out.size()
		for i in n:
			var j := (i + 1) % n
			face(tool, [_flat(out[i], low), _flat(out[j], low), _flat(out[j], high - bevel), _flat(out[i], high - bevel)])
			face(tool, [_flat(out[i], high - bevel), _flat(out[j], high - bevel), _flat(top[j], high), _flat(top[i], high)])
		var lid := Geometry2D.triangulate_polygon(top)
		for k in range(0, lid.size(), 3):
			face(tool, [_flat(top[lid[k]], high), _flat(top[lid[k + 1]], high), _flat(top[lid[k + 2]], high)], Vector3.UP)
			if closed: face(tool, [_flat(out[lid[k]], low), _flat(out[lid[k + 1]], low), _flat(out[lid[k + 2]], low)], Vector3.DOWN)
		return tool.commit())


## Marco: prisma con hueco del mismo numero de lados.
func frame(outer: PackedVector2Array, inner: PackedVector2Array, low: float, high: float, bevel := 1.0) -> Mesh:
	return _kept(["frame", outer, inner, low, high, bevel], func() -> Mesh:
		var tool := _start()
		var n := outer.size()
		var rim := shrink(outer, bevel)
		var lip := shrink(inner, -bevel)
		for i in n:
			var j := (i + 1) % n
			var out := _flat(outer[i] + outer[j], 0.0)
			for q: Array in [[_flat(outer[i], low), _flat(outer[j], low), _flat(outer[j], high - bevel), _flat(outer[i], high - bevel)], [_flat(outer[i], high - bevel), _flat(outer[j], high - bevel), _flat(rim[j], high), _flat(rim[i], high)]]: face(tool, q, _toward(q, out))
			face(tool, [_flat(rim[i], high), _flat(rim[j], high), _flat(lip[j], high), _flat(lip[i], high)], Vector3.UP)
			for q: Array in [[_flat(lip[i], high), _flat(lip[j], high), _flat(inner[j], high - bevel), _flat(inner[i], high - bevel)], [_flat(inner[i], high - bevel), _flat(inner[j], high - bevel), _flat(inner[j], low), _flat(inner[i], low)]]: face(tool, q, _toward(q, -out))
		return tool.commit())


static func _toward(q: Array, way: Vector3) -> Vector3:
	var out: Vector3 = (q[2] - q[0]).cross(q[1] - q[0]).normalized()
	return out if out.dot(way) > 0.0 else -out


## Paredes de un pozo, vistas por dentro.
func well(poly: PackedVector2Array, depth: float) -> Mesh:
	return _kept(["well", poly, depth], func() -> Mesh:
		var tool := _start()
		for i in poly.size():
			var j := (i + 1) % poly.size()
			var q := [_flat(poly[i], 0.0), _flat(poly[j], 0.0), _flat(poly[j], -depth), _flat(poly[i], -depth)]
			face(tool, q, _toward(q, -_flat(poly[i] + poly[j], 0.0)))
		return tool.commit())


## Caja centrada con las esquinas cortadas.
func box(wide: float, high: float, deep: float, cut_ := 0.0) -> Mesh:
	cut_ = clampf(cut_, 0.01, minf(wide, deep) * 0.45)
	return prism(octagon(wide / 2.0, deep / 2.0, cut_), -high / 2.0, high / 2.0, minf(cut_, high * 0.3), true)


func tube(low: float, top: float, high: float, sides := 28) -> Mesh:
	return _kept(["tube", low, top, high, sides], func() -> Mesh:
		var mesh := CylinderMesh.new()
		mesh.bottom_radius = low * S
		mesh.top_radius = top * S
		mesh.height = high * S
		mesh.radial_segments = sides
		mesh.rings = 1
		return mesh)


func ring(radius: float, thick: float, sides := 48) -> Mesh:
	return _kept(["ring", radius, thick, sides], func() -> Mesh:
		var mesh := TorusMesh.new()
		mesh.inner_radius = (radius - thick) * S
		mesh.outer_radius = (radius + thick) * S
		mesh.rings = sides
		mesh.ring_segments = 12
		return mesh)


## Manguera por una lista de puntos del mundo; UV.x va de 0 a 1 a lo largo.
static func hose(points: Array, thick: float, sides := 10) -> Mesh:
	var tool := _start()
	var up := Vector3.UP
	var loops := []
	for i in points.size():
		var way: Vector3 = (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var a := way.cross(up)
		if a.length() < 0.05: a = way.cross(Vector3.RIGHT)
		a = a.normalized()
		var b := a.cross(way).normalized()
		up = b
		for k in sides:
			var out := a * cos(TAU * k / sides) + b * sin(TAU * k / sides)
			tool.set_uv(Vector2(i / float(points.size() - 1), k / float(sides)))
			tool.set_normal(out)
			tool.add_vertex(points[i] + out * thick * S)
	for i in points.size() - 1:
		for k in sides:
			var j := (k + 1) % sides
			for at: int in [i * sides + k, (i + 1) * sides + j, (i + 1) * sides + k, i * sides + k, i * sides + j, (i + 1) * sides + j]: tool.add_index(at)
	return tool.commit()


## Postura de una pieza de pie estirada entre dos puntos.
static func span(a: Vector3, b: Vector3) -> Transform3D:
	var y := (b - a).normalized()
	var x := y.cross(Vector3(0.3, 0.2, 1)).normalized()
	return Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0)


func rod(a: Vector3, b: Vector3, thick: float, material: Material, parent: Node3D = null) -> MeshInstance3D:
	return add(tube(thick, thick, snappedf((b - a).length() / S, 0.05), 20), material, span(a, b), parent)
